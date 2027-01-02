// Copyright 2026 Skip
package skip.ui

import android.graphics.Paint
import android.graphics.Typeface
import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalFontFamilyResolver
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontSynthesis
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.isUnspecified
import androidx.compose.ui.unit.sp
import kotlin.math.max

/** Converts the points between lines to Compose's total line height using the resolved font. */
internal object TextLineSpacing {
    /**
     * As in SwiftUI, the font's own line plus the spacing. A line height set by the text style is kept as the minimum, and
     * a negative spacing reduces it to no less than the font's line. In em, so that it follows an auto-sized font.
     */
    @Composable
    fun lineHeight(style: TextStyle, lineSpacing: Double): TextUnit {
        if (lineSpacing == 0.0 || (lineSpacing < 0.0 && style.lineHeight.isUnspecified)) {
            return style.lineHeight
        }
        val density = LocalDensity.current
        val typeface = LocalFontFamilyResolver.current.resolve(
            style.fontFamily,
            style.fontWeight ?: FontWeight.Normal,
            style.fontStyle ?: FontStyle.Normal,
            style.fontSynthesis ?: FontSynthesis.All
        ).value as Typeface
        val fontSize = if (style.fontSize.isSp) style.fontSize else 14.sp
        val fontSizePx = with(density) { fontSize.toPx() }
        val metrics = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.typeface = typeface
            textSize = fontSizePx
        }.fontMetricsInt
        val fontLine = (metrics.descent - metrics.ascent) / fontSizePx
        // A ratio of sp values, as Compose resolves it under nonlinear font scaling.
        val styleLine = when {
            style.lineHeight.isSp -> style.lineHeight.value / fontSize.value
            style.lineHeight.isEm -> style.lineHeight.value
            else -> 0f
        }
        val spacing = with(density) { lineSpacing.dp.toPx() } / fontSizePx
        val lineHeight = if (spacing > 0f) max(styleLine, fontLine + spacing) else max(fontLine, styleLine + spacing)
        return if (lineHeight == styleLine) style.lineHeight else lineHeight.em
    }
}
