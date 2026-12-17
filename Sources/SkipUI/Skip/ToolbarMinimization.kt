// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.animation.core.animate
import androidx.compose.animation.core.tween
import androidx.compose.foundation.gestures.ScrollableState
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.TopAppBarState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.Velocity
import kotlin.math.roundToInt

/** Observe actual child movement. Never consume a drag or steal a fling from the scroll view. */
internal class ToolbarMinimization(
    private val down: Boolean,
    private val atEdge: Boolean,
    private val scroll: ScrollableState?,
    val reverseTitle: ReverseTitle? = null,
    private val height: () -> Float
) : NestedScrollConnection {
    val visible = mutableFloatStateOf(1f)
    val hidden = derivedStateOf { visible.floatValue == 0f }

    // Keep the current displacement through an explicit hide. Only restore
    // the controls when the bar is shown again.
    @Composable
    fun RestoreOnShow(hidden: Boolean) {
        LaunchedEffect(this, hidden) { if (!hidden) settle(1f) }
    }

    // ScrollViewReader and scroll-to-top actions can reach the edge without a
    // nested-scroll event. Observe only edge transitions, never the pixel offset.
    @Composable
    fun RestoreAtTop() {
        if (down && scroll != null && !scroll.canScrollBackward) {
            LaunchedEffect(this) { settle(1f) }
        }
    }

    override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource): Offset {
        val distance = reverseTitle?.controlsPx ?: height()
        if (distance <= 0f) return Offset.Zero
        val dy = consumed.y
        if (down && scroll == null && available.y > 0f) {
            visible.floatValue = 1f
        } else if (!(down && atEdge && dy > 0f)) {
            val delta = if (down) dy else -dy
            visible.floatValue = (visible.floatValue + delta / distance).coerceIn(0f, 1f)
        }
        return Offset.Zero
    }

    override suspend fun onPostFling(consumed: Velocity, available: Velocity): Velocity {
        if (!(down && scroll?.canScrollBackward == false)) {
            settle(if (visible.floatValue >= 0.5f) 1f else 0f)
        }
        return Velocity.Zero
    }

    private suspend fun settle(target: Float) {
        val start = visible.floatValue
        if (start == target) return
        animate(start, target, animationSpec = tween(150)) { value, _ ->
            visible.floatValue = value
        }
    }
}

// Material's second row expands independently of the inline controls.
// Divide the same displacement between measured padding (expanded title)
// and the layout-only slide (collapsed title), without switching subtrees.
@OptIn(ExperimentalMaterial3Api::class)
internal class ReverseTitle(private val state: TopAppBarState) {
    private val controls = mutableFloatStateOf(0f)
    val controlsPx get() = controls.floatValue
    val expanded = derivedStateOf { state.collapsedFraction < 1f }

    fun displacement(visible: Float) = controlsPx * (1f - visible)
    fun slide(visible: Float) = displacement(visible) * state.collapsedFraction

    // The measured underlay has already lost this much height.
    fun removed(bar: FloatingBar) = if (bar.adjusts) {
        displacement(bar.controlFraction) * (1f - state.collapsedFraction)
    } else 0f

    fun modifier(statusPx: Int, bar: FloatingBar): Modifier = Modifier.drawWithContent {
        clipRect(top = minOf(statusPx.toFloat(), displacement(bar.controlFraction))) { this@drawWithContent.drawContent() }
    }.layout { measurable, constraints ->
        val child = measurable.measure(constraints)
        val available = (child.height - statusPx).coerceAtLeast(0)
        val title = (state.heightOffset - state.heightOffsetLimit).coerceIn(0f, available.toFloat())
        controls.floatValue = (available - title).roundToInt().toFloat()
        layout(child.width, child.height - removed(bar).roundToInt()) { child.place(0, 0) }
    }
}
