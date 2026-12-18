@file:OptIn(kotlinx.cinterop.ExperimentalForeignApi::class, kotlinx.cinterop.BetaInteropApi::class, kotlinx.coroutines.ExperimentalCoroutinesApi::class)

package com.rchdliang.copymanga_neo.multiplatform.ui.reader

import androidx.compose.runtime.*
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.toComposeImageBitmap
import coil3.BitmapImage
import coil3.Image
import com.rchdliang.copymanga_neo.multiplatform.ui.components.LocalIosImageEnhancementEnabled
import kotlinx.cinterop.ByteVar
import kotlinx.cinterop.addressOf
import kotlinx.cinterop.plus
import kotlinx.cinterop.reinterpret
import kotlinx.cinterop.usePinned
import kotlinx.coroutines.*
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import org.jetbrains.skia.ColorAlphaType
import org.jetbrains.skia.ColorSpace
import org.jetbrains.skia.ColorType
import org.jetbrains.skia.ImageInfo
import platform.Foundation.NSData
import platform.Foundation.create
import platform.posix.memcpy
import kotlin.concurrent.Volatile
import kotlin.math.min
import kotlin.time.TimeSource

/** Swift Metal backend registered at app startup. */
interface IosMetalRestoreBridge {
    fun availabilityError(): String?
    fun loadModel(modelId: Int): Boolean
    fun beginImage(rgba: NSData, width: Int, height: Int): Boolean
    fun renderTile(modelId: Int, width: Int, height: Int, tileX: Int, tileY: Int): NSData?
    fun endImage()
    fun clear()
}

object IosMetalRestore {
    @Volatile
    private var bridge: IosMetalRestoreBridge? = null

    fun install(bridge: IosMetalRestoreBridge) {
        this.bridge = bridge
    }

    internal fun current(): IosMetalRestoreBridge? = bridge
}

@Composable
internal actual fun rememberReaderRestoreEngine(): ReaderRestoreEngine {
    val enabled = LocalIosImageEnhancementEnabled.current
    val engine = remember(enabled) {
        if (enabled) IosMetalReaderRestoreEngine()
        else UnsupportedReaderRestoreEngine("未开启 iOS 图片增强，可在设置或下方按钮按需开启")
    }
    DisposableEffect(engine) {
        onDispose { engine.close() }
    }
    return engine
}

internal class IosMetalReaderRestoreEngine : ReaderRestoreEngine {
    private val dispatcher = Dispatchers.Default.limitedParallelism(1)
    private val mutex = Mutex()
    private val loaded = LinkedHashSet<Int>()
    private val cache = LinkedHashMap<Key, ReaderRestoreOutput>()
    @Volatile private var closed = false
    @Volatile private var epoch = 0L
    @Volatile private var failure: String? = null
    override val unavailableReason: String? get() = failure

    private class Key(val source: Image, val generation: Int, val selection: ReaderRestoreSelection, val page: String) {
        override fun equals(other: Any?) = other is Key && source === other.source && generation == other.generation &&
            selection == other.selection && page == other.page
        override fun hashCode() = 31 * (31 * (31 * source.hashCode() + generation) + selection.hashCode()) + page.hashCode()
    }

    override suspend fun restore(source: Image, selection: ReaderRestoreSelection, pageKey: String): ReaderRestoreOutput {
        if (closed) throw CancellationException("Reader closed")
        val requestEpoch = epoch
        return withContext(dispatcher) {
            mutex.withLock {
                val jobContext = currentCoroutineContext()
                fun checkCurrent() {
                    jobContext.ensureActive()
                    if (closed || requestEpoch != epoch) throw CancellationException("Reader changed")
                }
                checkCurrent()
                failure?.let { throw ReaderRestoreUnavailable(it) }
                if (selection.mode == ReaderRestoreMode.OFF) throw ReaderRestoreUnavailable("修复已关闭")
                if (!source.shareable) throw ReaderRestoreUnavailable("动态图片暂用原图")
                val width = source.width
                val height = source.height
                if (!readerRestoreSizeAllowed(width, height)) throw ReaderRestoreUnavailable("图片超出处理预算，显示原图")

                val bitmap = (source as? BitmapImage)?.bitmap ?: throw ReaderRestoreUnavailable("此图片类型暂不支持修复")
                val generation = bitmap.generationId
                val key = Key(source, generation, selection, pageKey)
                cache[key]?.let {
                    cache.remove(key)
                    cache[key] = it
                    return@withLock it.copy(cacheHit = true)
                }

                val bridge = IosMetalRestore.current() ?: run {
                    failure = "Metal 修复后端未初始化，显示原图"
                    throw ReaderRestoreUnavailable(failure!!)
                }
                bridge.availabilityError()?.let { reason ->
                    failure = reason
                    throw ReaderRestoreUnavailable(reason)
                }

                val started = TimeSource.Monotonic.markNow()
                try {
                    val info = ImageInfo(width, height, ColorType.RGBA_8888, ColorAlphaType.UNPREMUL, ColorSpace.sRGB)
                    val inputBytes = bitmap.readPixels(info, width * 4)
                        ?: throw ReaderRestoreUnavailable("无法读取图片像素")
                    for (i in 3 until inputBytes.size step 4) {
                        if ((inputBytes[i].toInt() and 255) != 255) {
                            throw ReaderRestoreUnavailable("透明图片暂用原图")
                        }
                    }
                    checkCurrent()
                    if (selection.modelId !in loaded) {
                        if (!bridge.loadModel(selection.modelId)) {
                            failure = "Metal 模型加载失败，显示原图"
                            throw ReaderRestoreUnavailable(failure!!)
                        }
                    }
                    loaded.remove(selection.modelId)
                    loaded.add(selection.modelId)
                    while (loaded.size > 2) loaded.remove(loaded.first())

                    val inputData = inputBytes.usePinned { pinned ->
                        NSData.create(bytes = pinned.addressOf(0), length = inputBytes.size.toULong())
                    }
                    if (!bridge.beginImage(inputData, width, height)) {
                        throw ReaderRestoreUnavailable("Metal 纹理上传失败，显示原图")
                    }
                    val outputBytes = ByteArray(width * height * 4)
                    try {
                        for (y in 0 until height step 256) {
                            for (x in 0 until width step 256) {
                                checkCurrent()
                                val tileData = bridge.renderTile(selection.modelId, width, height, x, y)
                                    ?: throw ReaderRestoreUnavailable("Metal 推理失败，显示原图")
                                val coreW = min(256, width - x)
                                val coreH = min(256, height - y)
                                val expectedBytes = coreW * coreH * 4
                                if (tileData.length.toInt() < expectedBytes) {
                                    throw ReaderRestoreUnavailable("Metal 输出尺寸异常，显示原图")
                                }
                                val srcPtr = tileData.bytes?.reinterpret<ByteVar>()
                                    ?: throw ReaderRestoreUnavailable("Metal 输出为空")
                                outputBytes.usePinned { dstPinned ->
                                    for (row in 0 until coreH) {
                                        val dstOffset = ((y + row) * width + x) * 4
                                        val srcOffset = row * coreW * 4
                                        memcpy(
                                            dstPinned.addressOf(dstOffset),
                                            srcPtr + srcOffset,
                                            (coreW * 4).toULong()
                                        )
                                    }
                                }
                            }
                        }
                    } finally {
                        bridge.endImage()
                    }
                    checkCurrent()
                    if (bitmap.generationId != generation) throw CancellationException("Image changed")
                    val outInfo = ImageInfo(width, height, ColorType.RGBA_8888, ColorAlphaType.OPAQUE, ColorSpace.sRGB)
                    val outBitmap = org.jetbrains.skia.Image.makeRaster(outInfo, outputBytes, width * 4).toComposeImageBitmap()
                    val result = ReaderRestoreOutput(outBitmap, started.elapsedNow().inWholeMilliseconds, false)
                    cache[key] = result
                    while (cache.size > 2 || cache.values.sumOf { it.image.width.toLong() * it.image.height * 4 } > 32L * 1024 * 1024) {
                        cache.remove(cache.keys.first())
                    }
                    result
                } catch (cancelled: CancellationException) {
                    throw cancelled
                } catch (unavailable: ReaderRestoreUnavailable) {
                    throw unavailable
                } catch (error: Exception) {
                    throw ReaderRestoreUnavailable(error.message ?: "Metal 处理失败，显示原图")
                }
            }
        }
    }

    override fun clear() {
        epoch++
        cache.clear()
        loaded.clear()
        IosMetalRestore.current()?.clear()
    }

    override fun close() {
        closed = true
        clear()
    }
}
