package com.rchdliang.copymanga_neo.multiplatform.ui.reader

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import com.rchdliang.copymanga_neo.multiplatform.ui.components.LocalIosImageEnhancementEnabled

internal actual fun platformReaderSharpnessDefault(): Float = 0f

@Composable
internal actual fun Modifier.readerSharpen(strength: Float, pageKey: String): Modifier {
    if (!LocalIosImageEnhancementEnabled.current) return this
    return skiaReaderSharpen(strength, pageKey)
}

@Composable
internal actual fun readerSharpnessAvailable(): Boolean = LocalIosImageEnhancementEnabled.current
