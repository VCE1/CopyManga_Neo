import importlib.util
import re
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "native/reader-restore"))
SPEC = importlib.util.spec_from_file_location("compile_ios_metal", ROOT / "native/reader-restore/compile_ios_metal.py")
codegen = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(codegen)


class IosMetalCodegenTests(unittest.TestCase):
    def test_checked_in_metal_and_swift_match_upstream_glsl_models(self):
        with tempfile.TemporaryDirectory() as tmp:
            metal_tmp = Path(tmp) / "Anime4KRestore.metal"
            swift_tmp = Path(tmp) / "Anime4KRestoreGraphs.swift"
            codegen.generate(ROOT / "native/reader-restore/models", metal_tmp, swift_tmp)
            checked_metal = (ROOT / "iosApp/iosApp/Anime4KRestore.metal").read_text(encoding="utf-8")
            checked_swift = (ROOT / "iosApp/iosApp/Anime4KRestoreGraphs.swift").read_text(encoding="utf-8")
            self.assertEqual(metal_tmp.read_text(encoding="utf-8"), checked_metal)
            self.assertEqual(swift_tmp.read_text(encoding="utf-8"), checked_swift)

            kernels = set(re.findall(r"kernel void (\w+)\(", checked_metal))
            self.assertIn("ak_crop_tile", kernels)
            referenced = re.findall(r'kernel:\s*"([^"]+)"', checked_swift)
            self.assertEqual(len(referenced), sum(4 + 8 + 9 + 17 + 25 for _ in range(2)))
            for name in referenced:
                self.assertIn(name, kernels)

            for forbidden in ("mat4(", "vec4(", "vec2(", "MAIN_tex", "go_0", "g_0"):
                self.assertNotIn(forbidden, checked_metal)


if __name__ == "__main__":
    unittest.main()
