package com.rchdliang.copymanga_neo.multiplatform.ui.reader

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

internal actual fun platformReaderSharpnessDefault(): Float = normalizedReaderSharpness(
    System.getProperty("copymanga.reader.sharpness")?.toFloatOrNull() ?: 0f
)

@Composable
internal actual fun Modifier.readerSharpen(strength: Float, pageKey: String): Modifier =
    skiaReaderSharpen(strength, pageKey)

@Composable
internal actual fun readerSharpnessAvailable(): Boolean = true
