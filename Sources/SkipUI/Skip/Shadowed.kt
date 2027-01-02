// Copyright 2023–2026 Skip
package skip.ui

import android.os.Build
import androidx.compose.runtime.Composable
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.BlurEffect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.TileMode
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import kotlin.math.ceil

/// Compose the given content with a drop shadow on all non-transparent pixels.
///
/// The content is composed once and its drawing recorded into a layer; the shadow replays that
/// recording through the shadow color and blur. Composing the content a second time for the shadow
/// would give every control inside a live twin, with its own state and its own focus target.
@Composable fun Shadowed(context: ComposeContext, color: Color, offsetX: Dp, offsetY: Dp, blurRadius: Dp, content: @Composable (ComposeContext) -> Unit) {
    val density = LocalDensity.current
    val offsetXPx = with(density) { offsetX.toPx() }.toInt()
    val offsetYPx = with(density) { offsetY.toPx() }.toInt()
    val blurRadiusPx = with(density) { blurRadius.toPx() }
    val paddingPx = ceil(blurRadiusPx).toInt()
    val contentLayer = rememberGraphicsLayer()
    val shadowLayer = rememberGraphicsLayer()

    val modifier = context.modifier.drawWithContent {
        contentLayer.record { this@drawWithContent.drawContent() }
        // Padded by the blur radius so the blur is not clipped at the content's edges.
        shadowLayer.record(size = IntSize(size.width.toInt() + paddingPx * 2, size.height.toInt() + paddingPx * 2)) {
            translate(left = paddingPx.toFloat(), top = paddingPx.toFloat()) {
                drawLayer(contentLayer)
            }
        }
        shadowLayer.colorFilter = ColorFilter.colorMatrix(shadowColorMatrix(color))
        // RenderEffect blur needs API 31; below it the shadow is drawn sharp.
        shadowLayer.renderEffect = if (blurRadiusPx > 0f && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) BlurEffect(blurRadiusPx, blurRadiusPx, TileMode.Decal) else null
        // The x offset follows the layout direction, as the placement of the content does.
        val shadowOffsetX = if (layoutDirection == LayoutDirection.Rtl) -offsetXPx else offsetXPx
        shadowLayer.topLeft = IntOffset(shadowOffsetX - paddingPx, offsetYPx - paddingPx)
        drawLayer(shadowLayer)
        drawLayer(contentLayer)
    }

    Layout(modifier = modifier, content = {
        content(context.content())
    }) { measurables, constraints ->
        val contentPlaceable = measurables.firstOrNull()?.measure(constraints)
        layout(width = contentPlaceable?.width ?: 0, height = contentPlaceable?.height ?: 0) {
            contentPlaceable?.placeRelative(x = 0, y = 0)
        }
    }
}

/// Return a color matrix with which to paint our content as a shadow of the given color.
private fun shadowColorMatrix(color: Color): ColorMatrix {
    return ColorMatrix().apply {
        set(0, 0, 0f) // Do not preserve original R
        set(1, 1, 0f) // Do not preserve original G
        set(2, 2, 0f) // Do not preserve original B

        set(0, 4, color.red * 255) // Use given color's R
        set(1, 4, color.green * 255) // Use given color's G
        set(2, 4, color.blue * 255) // Use given color's B
        set(3, 3, color.alpha) // Multiply original alpha by shadow color alpha
    }
}
