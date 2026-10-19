package com.tududi.tududi.widget

import android.os.Build
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceTheme
import androidx.glance.color.ColorProvider
import androidx.glance.material3.ColorProviders
import androidx.glance.unit.ColorProvider

/**
 * Material You on Android 12+ (`GlanceTheme.colors` follows the wallpaper-derived system palette
 * and the light/dark mode when the views are inflated); on older versions a teal palette seeded
 * like the app (0D9488), light and dark.
 */
private val FallbackColors = ColorProviders(
    light = lightColorScheme(
        primary = Color(0xFF006A62),
        onPrimary = Color(0xFFFFFFFF),
        primaryContainer = Color(0xFF9EF2E6),
        onPrimaryContainer = Color(0xFF00201D),
        surface = Color(0xFFF4FBF9),
        onSurface = Color(0xFF161D1C),
        surfaceVariant = Color(0xFFDAE5E2),
        onSurfaceVariant = Color(0xFF3F4947),
        outline = Color(0xFF6F7977),
        secondaryContainer = Color(0xFFCCE8E3),
        onSecondaryContainer = Color(0xFF051F1C),
        inverseSurface = Color(0xFF2B3230),
        inverseOnSurface = Color(0xFFECF2EF),
        inversePrimary = Color(0xFF82D5CB),
        error = Color(0xFFBA1A1A),
    ),
    dark = darkColorScheme(
        primary = Color(0xFF82D5CB),
        onPrimary = Color(0xFF003732),
        primaryContainer = Color(0xFF005049),
        onPrimaryContainer = Color(0xFF9EF2E6),
        surface = Color(0xFF0E1514),
        onSurface = Color(0xFFDDE4E2),
        surfaceVariant = Color(0xFF3F4947),
        onSurfaceVariant = Color(0xFFBEC9C6),
        outline = Color(0xFF899390),
        secondaryContainer = Color(0xFF334B47),
        onSecondaryContainer = Color(0xFFCCE8E3),
        inverseSurface = Color(0xFFDDE4E2),
        inverseOnSurface = Color(0xFF2B3230),
        inversePrimary = Color(0xFF006A62),
        error = Color(0xFFFFB4AB),
    ),
)

/** Wraps [content] in the widget theme. */
@Composable
internal fun WidgetTheme(content: @Composable () -> Unit) {
    val colors = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) GlanceTheme.colors else FallbackColors
    GlanceTheme(colors = colors, content = content)
}

/** Semantic colors for the widget; read inside [WidgetTheme]. */
internal object WidgetColors {
    val surface: ColorProvider @Composable get() = GlanceTheme.colors.surface
    val surfaceVariant: ColorProvider @Composable get() = GlanceTheme.colors.surfaceVariant
    val onSurface: ColorProvider @Composable get() = GlanceTheme.colors.onSurface
    val onSurfaceVariant: ColorProvider @Composable get() = GlanceTheme.colors.onSurfaceVariant
    val primary: ColorProvider @Composable get() = GlanceTheme.colors.primary
    val onPrimary: ColorProvider @Composable get() = GlanceTheme.colors.onPrimary
    val primaryContainer: ColorProvider @Composable get() = GlanceTheme.colors.primaryContainer
    val onPrimaryContainer: ColorProvider @Composable get() = GlanceTheme.colors.onPrimaryContainer
    val error: ColorProvider @Composable get() = GlanceTheme.colors.error
    val outline: ColorProvider @Composable get() = GlanceTheme.colors.outline
    val secondaryContainer: ColorProvider @Composable get() = GlanceTheme.colors.secondaryContainer
    val onSecondaryContainer: ColorProvider @Composable get() = GlanceTheme.colors.onSecondaryContainer
    val inverseSurface: ColorProvider @Composable get() = GlanceTheme.colors.inverseSurface
    val inverseOnSurface: ColorProvider @Composable get() = GlanceTheme.colors.inverseOnSurface
    val inversePrimary: ColorProvider @Composable get() = GlanceTheme.colors.inversePrimary

    /** Amber for offline/error notices (not part of the Material scheme). Matches the app's warning token. */
    val warning: ColorProvider = ColorProvider(day = Color(0xFF8A5A00), night = Color(0xFFF2B35B))
}

internal object WidgetDimens {
    val header = 40.dp
    val row = 44.dp
    val rowDense = 40.dp
    /** Full-height touch column for the checkbox. */
    val checkTarget = 46.dp
    val checkbox = 20.dp
    val fab = 52.dp
    val fabMargin = 12.dp
}

/** Sizes the widget lays itself out for (SizeMode.Responsive picks the biggest that fits). */
internal object WidgetSizes {
    val compact = DpSize(100.dp, 100.dp)
    val medium = DpSize(180.dp, 110.dp)
    val large = DpSize(180.dp, 200.dp)
    val all = setOf(compact, medium, large)

}
