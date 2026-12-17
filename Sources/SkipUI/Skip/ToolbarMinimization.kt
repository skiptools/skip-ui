// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.animation.core.animate
import androidx.compose.animation.core.tween
import androidx.compose.foundation.gestures.ScrollableState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.unit.Velocity

/** Observe actual child movement. Never consume a drag or steal a fling from the scroll view. */
internal class ToolbarMinimization(
    private val down: Boolean,
    private val atEdge: Boolean,
    private val scroll: ScrollableState?,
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
        val distance = height()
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
