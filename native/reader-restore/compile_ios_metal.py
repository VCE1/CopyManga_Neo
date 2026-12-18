#!/usr/bin/env python3
"""Generate Metal compute kernels and Swift graph metadata from the pinned Anime4K models."""
from pathlib import Path
import argparse
import hashlib
import json
import re

from compile_models import LEVELS, stages

HEADER = """#include <metal_stdlib>
using namespace metal;

struct AkBounds {
    int2 extent;
    int2 origin;
    int2 full;
};

inline int2 ak_bound(int2 p, constant AkBounds& pc) {
    return clamp(clamp(p + pc.origin, int2(0), pc.full - 1) - pc.origin, int2(0), pc.extent - 1);
}

inline float4 ak_tex_off(texture2d<float, access::read> tex, int2 pixel, float2 off, constant AkBounds& pc) {
    return tex.read(uint2(ak_bound(pixel + int2(off), pc)));
}

inline float4 ak_tex_at(texture2d<float, access::read> tex, int2 pixel, constant AkBounds& pc) {
    return tex.read(uint2(ak_bound(pixel, pc)));
}

kernel void ak_crop_tile(
    texture2d<float, access::read> fullTex [[texture(0)]],
    texture2d<float, access::write> tileTex [[texture(1)]],
    constant AkBounds& pc [[buffer(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    int2 pixel = int2(gid);
    if (pixel.x >= pc.extent.x || pixel.y >= pc.extent.y) return;
    int2 src = clamp(pixel + pc.origin, int2(0), pc.full - 1);
    tileTex.write(fullTex.read(uint2(src)), gid);
}
"""

DEFINE_RE = re.compile(r"^#define\s+(go_\d+|g_\d+)(?:\([^)]*\))?\s+(.+)$")
TERM_RE = re.compile(r"mat4\(([^)]+)\)\s*\*\s*(go_\d+|g_\d+)(?:\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\))?")
BIAS_RE = re.compile(r"result\s*\+=\s*vec4\(([^)]+)\)\s*;")


def format_float4x4(coeffs: str) -> str:
    vals = [v.strip() for v in coeffs.split(",")]
    if len(vals) != 16:
        raise ValueError(f"Expected 16 mat4 coefficients, got {len(vals)}")
    cols = [f"float4({', '.join(vals[i:i + 4])})" for i in range(0, 16, 4)]
    return f"float4x4({', '.join(cols)})"


def parse_aliases(body: str, input_names: list[str]) -> dict[str, tuple[int, str]]:
    """Map alias -> (binding_index, activation: 'none' | 'pos' | 'neg')."""
    aliases: dict[str, tuple[int, str]] = {}
    name_to_binding = {name: idx for idx, name in enumerate(input_names)}
    for line in body.splitlines():
        s = line.strip()
        m = DEFINE_RE.match(s)
        if not m:
            continue
        alias, expr = m.group(1), m.group(2)
        tex_m = re.search(r"(\w+)_tex(?:Off)?\(", expr)
        if not tex_m or tex_m.group(1) not in name_to_binding:
            raise ValueError(f"Unknown texture binding in define: {s}")
        binding = name_to_binding[tex_m.group(1)]
        compact = expr.replace(" ", "")
        if "max(-" in compact:
            act = "neg"
        elif "max(" in compact:
            act = "pos"
        else:
            act = "none"
        aliases[alias] = (binding, act)
    return aliases


def alias_expr(binding: int, act: str, dx: str | None, dy: str | None) -> str:
    if dx is not None and dy is not None:
        raw = f"ak_tex_off(tex{binding}, pixel, float2({dx}, {dy}), pc)"
    else:
        raw = f"ak_tex_at(tex{binding}, pixel, pc)"
    if act == "pos":
        return f"max({raw}, float4(0.0f))"
    if act == "neg":
        return f"max(-({raw}), float4(0.0f))"
    return raw


def translate_pass(kernel_name: str, part: str, input_names: list[str], final: bool) -> str:
    aliases = parse_aliases(part, input_names)
    body = "\n".join(l for l in part.splitlines() if not l.startswith("//!"))
    terms = TERM_RE.findall(body)
    if not terms:
        raise ValueError(f"No convolution terms found in {kernel_name}")
    biases = BIAS_RE.findall(body)
    if len(biases) != 1:
        raise ValueError(f"Expected single bias in {kernel_name}, found {len(biases)}")
    has_residual = "MAIN_tex(MAIN_pos)" in body
    if has_residual and "MAIN" not in input_names:
        raise ValueError(f"Residual MAIN_tex used without MAIN binding in {kernel_name}")

    params = [
        f"    texture2d<float, access::read> tex{i} [[texture({i})]]"
        for i in range(len(input_names))
    ]
    params.append(f"    texture2d<float, access::write> target [[texture({len(input_names)})]]")
    params.append("    constant AkBounds& pc [[buffer(0)]]")
    params.append("    uint2 gid [[thread_position_in_grid]]")

    lines = [
        f"kernel void {kernel_name}(",
        ",\n".join(params),
        ") {",
        "    int2 pixel = int2(gid);",
        "    if (pixel.x >= pc.extent.x || pixel.y >= pc.extent.y) return;",
    ]
    for idx, (coeffs, alias, dx, dy) in enumerate(terms):
        binding, act = aliases[alias]
        mat = format_float4x4(coeffs)
        sample = alias_expr(binding, act, dx or None, dy or None)
        prefix = "    float4 result = " if idx == 0 else "    result += "
        lines.append(f"{prefix}{mat} * {sample};")
    lines.append(f"    result += float4({biases[0]});")
    if has_residual:
        main_idx = input_names.index("MAIN")
        lines.append(f"    result += ak_tex_at(tex{main_idx}, pixel, pc);")
    if final:
        lines.append("    target.write(float4(clamp(result.rgb, 0.0f, 1.0f), 1.0f), gid);")
    else:
        lines.append("    target.write(result, gid);")
    lines.append("}")
    return "\n".join(lines)


def generate(models_dir: Path, metal_out: Path, swift_out: Path) -> None:
    upstream = json.loads((models_dir / "UPSTREAM.json").read_text(encoding="utf-8"))
    metal_chunks = [
        "// Auto-generated from native/reader-restore/models by compile_ios_metal.py.",
        "// Upstream Anime4K MIT License applies (see native/reader-restore/models/LICENSE.txt).",
        HEADER,
    ]
    swift_models = []
    model_id = 0
    for mode, middle in (("restore", ""), ("soft", "Soft_")):
        for level in LEVELS:
            path = models_dir / f"Anime4K_Restore_CNN_{middle}{level}.glsl"
            text = path.read_text(encoding="utf-8")
            digest = hashlib.sha256(text.encode("utf-8")).hexdigest()
            if digest != upstream["files"].get(path.name):
                raise ValueError(f"Unreviewed model change: {path.name}")
            graph, halo = stages(text)
            parts = re.split(r"(?m)^//!DESC[^\n]*", text)[1:]
            key = f"{mode}_{level.lower()}"
            swift_passes = []
            for idx, (part, (target_id, input_ids, _)) in enumerate(zip(parts, graph)):
                input_names = re.findall(r"(?m)^//!BIND (\w+)\s*$", part)
                final = idx == len(parts) - 1
                kernel_name = f"ak_{key}_{idx}"
                metal_chunks.append(translate_pass(kernel_name, part, input_names, final))
                inputs_literal = ", ".join(str(i) for i in input_ids)
                swift_passes.append(
                    f'            Pass(kernel: "{kernel_name}", inputs: [{inputs_literal}], target: {target_id})'
                )
            swift_models.append(
                f"        {model_id}: ModelGraph(\n"
                f'            key: "{key}",\n'
                f"            halo: {halo},\n"
                f"            nodeCount: {len(graph) + 1},\n"
                f"            passes: [\n" + ",\n".join(swift_passes) + "\n            ]\n"
                f"        )"
            )
            model_id += 1

    metal_out.parent.mkdir(parents=True, exist_ok=True)
    metal_out.write_text("\n\n".join(metal_chunks) + "\n", encoding="utf-8")

    swift_content = (
        "// Auto-generated from native/reader-restore/models by compile_ios_metal.py.\n"
        "import Foundation\n\n"
        "enum Anime4KRestoreGraphs {\n"
        "    struct Pass {\n"
        "        let kernel: String\n"
        "        let inputs: [Int]\n"
        "        let target: Int\n"
        "    }\n\n"
        "    struct ModelGraph {\n"
        "        let key: String\n"
        "        let halo: Int\n"
        "        let nodeCount: Int\n"
        "        let passes: [Pass]\n"
        "    }\n\n"
        "    static let models: [Int: ModelGraph] = [\n"
        + ",\n".join(swift_models)
        + "\n    ]\n"
        "}\n"
    )
    swift_out.parent.mkdir(parents=True, exist_ok=True)
    swift_out.write_text(swift_content, encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--models", type=Path, default=Path("native/reader-restore/models"))
    parser.add_argument("--metal", type=Path, default=Path("iosApp/iosApp/Anime4KRestore.metal"))
    parser.add_argument("--swift", type=Path, default=Path("iosApp/iosApp/Anime4KRestoreGraphs.swift"))
    args = parser.parse_args()
    generate(args.models, args.metal, args.swift)
    print(f"Generated {args.metal} and {args.swift}")


if __name__ == "__main__":
    main()
