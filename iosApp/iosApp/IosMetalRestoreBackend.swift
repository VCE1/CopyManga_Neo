import Foundation
import Metal
import CopyMangaShared

private struct AkBounds {
    var extent: SIMD2<Int32>
    var origin: SIMD2<Int32>
    var full: SIMD2<Int32>
}

final class IosMetalRestoreBackend: NSObject, IosMetalRestoreBridge {
    private static let tileSize = 256
    private let lock = NSLock()
    private var device: MTLDevice?
    private var commandQueue: MTLCommandQueue?
    private var library: MTLLibrary?
    private var initError: String?
    private var initialized = false
    private var pipelines: [String: MTLComputePipelineState] = [:]
    private var fullTexture: MTLTexture?
    private var clock: UInt64 = 0

    private final class LoadedModel {
        let graph: Anime4KRestoreGraphs.ModelGraph
        let textures: [MTLTexture]
        var usedAt: UInt64 = 0

        init(graph: Anime4KRestoreGraphs.ModelGraph, textures: [MTLTexture]) {
            self.graph = graph
            self.textures = textures
        }
    }

    private var models: [Int: LoadedModel] = [:]

    private func ensureInitialized() {
        if initialized { return }
        initialized = true
        guard let dev = MTLCreateSystemDefaultDevice() else {
            initError = "当前设备不支持 Metal，显示原图"
            return
        }
        guard let queue = dev.makeCommandQueue() else {
            initError = "无法创建 Metal 命令队列，显示原图"
            return
        }
        guard let lib = dev.makeDefaultLibrary() else {
            initError = "Metal 着色器库不可用，显示原图"
            return
        }
        self.device = dev
        self.commandQueue = queue
        self.library = lib
    }

    private func pipeline(named name: String) throws -> MTLComputePipelineState {
        if let existing = pipelines[name] { return existing }
        guard let dev = device, let lib = library, let fn = lib.makeFunction(name: name) else {
            throw NSError(domain: "Anime4KMetal", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing kernel \(name)"])
        }
        let state = try dev.makeComputePipelineState(function: fn)
        pipelines[name] = state
        return state
    }

    func availabilityError() -> String? {
        lock.lock()
        defer { lock.unlock() }
        ensureInitialized()
        return initError
    }

    func loadModel(modelId: Int32) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        ensureInitialized()
        guard initError == nil, let dev = device else { return false }
        let id = Int(modelId)
        if let existing = models[id] {
            clock += 1
            existing.usedAt = clock
            return true
        }
        guard let graph = Anime4KRestoreGraphs.models[id] else { return false }

        if models.count >= 2, let oldest = models.min(by: { $0.value.usedAt < $1.value.usedAt })?.key {
            models.removeValue(forKey: oldest)
        }

        let edge = Self.tileSize + graph.halo * 2
        var textures: [MTLTexture] = []
        textures.reserveCapacity(graph.nodeCount)
        for i in 0..<graph.nodeCount {
            let isInput = (i == 0)
            let isOutput = (i == graph.nodeCount - 1)
            let desc = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: (isInput || isOutput) ? .rgba8Unorm : .rgba16Float,
                width: edge,
                height: edge,
                mipmapped: false
            )
            desc.storageMode = isOutput ? .shared : .private
            desc.usage = isOutput ? [.shaderWrite] : [.shaderRead, .shaderWrite]
            guard let tex = dev.makeTexture(descriptor: desc) else { return false }
            textures.append(tex)
        }

        do {
            _ = try pipeline(named: "ak_crop_tile")
            for pass in graph.passes {
                _ = try pipeline(named: pass.kernel)
            }
        } catch {
            return false
        }

        clock += 1
        let loaded = LoadedModel(graph: graph, textures: textures)
        loaded.usedAt = clock
        models[id] = loaded
        return true
    }

    func beginImage(rgba: Data, width: Int32, height: Int32) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        ensureInitialized()
        guard initError == nil, let dev = device else { return false }
        let w = Int(width), h = Int(height)
        guard w > 0, h > 0, rgba.count >= w * h * 4 else { return false }
        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: w,
            height: h,
            mipmapped: false
        )
        desc.storageMode = .shared
        desc.usage = [.shaderRead]
        guard let tex = dev.makeTexture(descriptor: desc) else { return false }
        rgba.withUnsafeBytes { raw in
            if let base = raw.baseAddress {
                tex.replace(
                    region: MTLRegionMake2D(0, 0, w, h),
                    mipmapLevel: 0,
                    withBytes: base,
                    bytesPerRow: w * 4
                )
            }
        }
        fullTexture = tex
        return true
    }

    func renderTile(modelId: Int32, width: Int32, height: Int32, tileX: Int32, tileY: Int32) -> Data? {
        lock.lock()
        defer { lock.unlock() }
        guard let queue = commandQueue,
              let fullTex = fullTexture,
              let loaded = models[Int(modelId)],
              let cropPipe = try? pipeline(named: "ak_crop_tile") else {
            return nil
        }

        let w = Int(width), h = Int(height), x = Int(tileX), y = Int(tileY)
        guard w > 0, h > 0, x >= 0, x < w, y >= 0, y < h else { return nil }
        clock += 1
        loaded.usedAt = clock

        let halo = loaded.graph.halo
        let coreW = min(Self.tileSize, w - x)
        let coreH = min(Self.tileSize, h - y)
        let tw = coreW + halo * 2
        let th = coreH + halo * 2
        var bounds = AkBounds(
            extent: SIMD2(Int32(tw), Int32(th)),
            origin: SIMD2(Int32(x - halo), Int32(y - halo)),
            full: SIMD2(width, height)
        )

        guard let cmd = queue.makeCommandBuffer() else { return nil }
        let tgSize = MTLSize(width: 8, height: 8, depth: 1)
        let tgCount = MTLSize(width: (tw + 7) / 8, height: (th + 7) / 8, depth: 1)

        guard let cropEncoder = cmd.makeComputeCommandEncoder() else { return nil }
        cropEncoder.setComputePipelineState(cropPipe)
        cropEncoder.setTexture(fullTex, index: 0)
        cropEncoder.setTexture(loaded.textures[0], index: 1)
        cropEncoder.setBytes(&bounds, length: MemoryLayout<AkBounds>.size, index: 0)
        cropEncoder.dispatchThreadgroups(tgCount, threadsPerThreadgroup: tgSize)
        cropEncoder.endEncoding()

        for pass in loaded.graph.passes {
            guard let pipe = try? pipeline(named: pass.kernel),
                  let enc = cmd.makeComputeCommandEncoder() else {
                return nil
            }
            enc.setComputePipelineState(pipe)
            for (slot, nodeIndex) in pass.inputs.enumerated() {
                enc.setTexture(loaded.textures[nodeIndex], index: slot)
            }
            enc.setTexture(loaded.textures[pass.target], index: pass.inputs.count)
            enc.setBytes(&bounds, length: MemoryLayout<AkBounds>.size, index: 0)
            enc.dispatchThreadgroups(tgCount, threadsPerThreadgroup: tgSize)
            enc.endEncoding()
        }

        cmd.commit()
        cmd.waitUntilCompleted()
        guard cmd.status == .completed, let outputTex = loaded.textures.last else { return nil }

        var outData = Data(count: coreW * coreH * 4)
        outData.withUnsafeMutableBytes { raw in
            if let base = raw.baseAddress {
                outputTex.getBytes(
                    base,
                    bytesPerRow: coreW * 4,
                    from: MTLRegionMake2D(halo, halo, coreW, coreH),
                    mipmapLevel: 0
                )
            }
        }
        return outData
    }

    func endImage() {
        lock.lock()
        defer { lock.unlock() }
        fullTexture = nil
    }

    func clear() {
        lock.lock()
        defer { lock.unlock() }
        fullTexture = nil
        models.removeAll()
    }
}
