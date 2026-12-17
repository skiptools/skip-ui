// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.animation.core.animate
import androidx.compose.animation.core.tween
import androidx.compose.foundation.gestures.ScrollableState
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.TopAppBarState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.Velocity
import kotlin.math.roundToInt
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.collectLatest

/** Observe actual child movement. Never consume a drag or steal a fling from the scroll view. */
internal class ToolbarMinimization(
    private val down: Boolean,
    private val atEdge: Boolean,
    val reverseTitle: ReverseTitle? = null,
    private val height: () -> Float
) : NestedScrollConnection {
    val visible = mutableFloatStateOf(1f)
    val hidden = derivedStateOf { visible.floatValue == 0f }

    // Post-scroll travels from the innermost child out. The first scroller
    // owns the gesture, while its parents can consume the remaining distance.
    private var inner: ScrollableState? = null
    private var outer: ScrollableState? = null
    private var childY = 0f

    private class Scroll(val inner: ScrollableState?, val outer: ScrollableState?) {
        val moving get() = inner?.isScrollInProgress == true || outer?.isScrollInProgress == true
        val atTop get() = outer != null && !outer.canScrollBackward && inner?.canScrollBackward != true
        val fits get() = atTop && outer?.canScrollForward != true && inner?.canScrollForward != true
    }

    private val active = mutableStateOf<Scroll?>(null)
    private val event = mutableIntStateOf(0)
    private var awaitingFling = false
    private var showPending = false

    @Composable
    fun observe(modifier: Modifier, state: ScrollableState): Modifier {
        DisposableEffect(this, state) {
            onDispose {
                if (active.value?.inner === state || active.value?.outer === state) active.value = null
            }
        }
        val connection = remember(this, state) {
            object : NestedScrollConnection {
                override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource): Offset {
                    if (inner == null) inner = state
                    outer = state
                    // Capture cumulative movement before pullRefresh can add overscroll.
                    childY = consumed.y
                    return Offset.Zero
                }
            }
        }
        return modifier.nestedScroll(connection)
    }

    // One animation owner. A new gesture cancels a pending settle, and
    // programmatic returns to the edge don't need a nested-scroll callback.
    @Composable
    fun ObserveScroll(hidden: Boolean) {
        LaunchedEffect(this, hidden) {
            if (hidden) return@LaunchedEffect
            showPending = true
            awaitingFling = false
            snapshotFlow {
                val scroll = active.value
                when {
                    scroll == null -> true to 0
                    // A nested editor can move while the registered parent stays at the edge.
                    (down && scroll.atTop) || scroll.fits -> true to event.intValue
                    scroll.moving -> null
                    // Wheel and page-key scrolling can start and stop in one frame.
                    else -> false to event.intValue
                }
            }.collectLatest { idle ->
                if (idle == null) return@collectLatest
                // A custom child can dispatch a drag through an idle parent.
                // Give it time to release, even if no fling follows.
                if (awaitingFling) {
                    delay(150)
                    awaitingFling = false
                }
                val restore = showPending || idle.first
                settle(if (restore || visible.floatValue >= .5f) 1f else 0f)
                // A cancelled settle must leave the explicit show pending.
                showPending = false
            }
        }
    }

    override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource): Offset {
        val dy = if (outer != null) childY else consumed.y
        val previous = active.value
        if (dy != 0f && (previous == null || previous.inner !== inner || previous.outer !== outer)) {
            active.value = Scroll(inner, outer)
        }
        val custom = outer == null
        inner = null
        outer = null
        val distance = reverseTitle?.controlsPx ?: height()
        if (distance <= 0f) return Offset.Zero
        if (custom && down && available.y > 0f) {
            visible.floatValue = 1f
        } else if (dy == 0f) {
            return Offset.Zero
        } else if (!(down && atEdge && dy > 0f)) {
            val delta = if (down) dy else -dy
            // Only a user drag in the hiding direction supersedes an explicit show.
            if (source == NestedScrollSource.UserInput && delta < 0f) showPending = false
            visible.floatValue = (visible.floatValue + delta / distance).coerceIn(0f, 1f)
        }
        // Fling frames also need the idle delay when no registered state tracks the fling.
        awaitingFling = active.value?.moving != true
        event.intValue++
        return Offset.Zero
    }

    override suspend fun onPostFling(consumed: Velocity, available: Velocity): Velocity {
        awaitingFling = false
        event.intValue++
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
