// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.IntrinsicMeasurable
import androidx.compose.ui.layout.IntrinsicMeasureScope
import androidx.compose.ui.layout.LayoutModifier
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.layout.MeasureResult
import androidx.compose.ui.layout.MeasureScope
import androidx.compose.ui.layout.SubcomposeLayout
import androidx.compose.ui.layout.SubcomposeLayoutState
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInWindow
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.WindowInfo
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.constrainHeight
import androidx.compose.ui.unit.constrainWidth

// Observe the container outside NavDisplay's animated entries. A banner can move
// a bar away from the presentation edge without changing the bar's measured size.
internal class NavigationBounds {
    private val frame = mutableStateOf<Rect?>(null)
    val value get() = frame.value

    private var coordinates: LayoutCoordinates? = null
    val live: Rect? get() = coordinates?.takeIf { it.isAttached }?.frameInWindow()

    fun observe(modifier: Modifier) = modifier.onGloballyPositioned {
        coordinates = it
        it.frameInWindow()?.let { current -> frame.value = current }
    }

    private fun LayoutCoordinates.frameInWindow(): Rect? {
        val coordinates = this
        val origin = coordinates.positionInWindow()
        // Predictive back scales the surface without changing its layout.
        val corner = coordinates.localToWindow(Offset(coordinates.size.width.toFloat(), coordinates.size.height.toFloat()))
        if (kotlin.math.abs(corner.y - origin.y - coordinates.size.height) > .5f ||
            kotlin.math.abs(corner.x - origin.x - coordinates.size.width) > .5f) return null
        return Rect(origin.x, origin.y, origin.x + coordinates.size.width, origin.y + coordinates.size.height)
    }
}

// Pair the position used in composition with the live position used by layout.
internal data class NavigationAnchor(val container: NavigationBounds, val origin: Float) {
    val topDelta get() = (container.live?.top ?: origin) - origin
    val bottomDelta get() = (container.live?.bottom ?: origin) - origin
}

private val LocalNavigationPreparation = compositionLocalOf<NavigationPreparation?> { null }

private enum class NavigationSlot { Top, Navigation, Content }

/**
 * Measure the bars before measuring the body. The body owns its padding so it can draw
 * under either bar, and receives the same pixel measurements for its children's safe area.
 * The navigation slot stays in the composition when it moves from bottom to leading.
 */
@Composable
internal fun NavigationLayout(
    modifier: Modifier,
    keyboard: WindowInsets,
    rail: Boolean = false,
    prepareTabs: Boolean = false,
    top: @Composable () -> Unit = {},
    navigation: @Composable () -> Unit,
    content: @Composable (Int, Int, Int) -> Unit
) {
    val state = remember { SubcomposeLayoutState() }
    val parent = LocalNavigationPreparation.current
    val own = remember { if (prepareTabs && parent?.complete != false) NavigationPreparation() else null }
    val pending = own ?: parent
    // Use one call site for both passes so Compose retains the same subtree.
    fun body(top: Int, bottom: Int, leading: Int): @Composable () -> Unit = {
        CompositionLocalProvider(LocalNavigationPreparation provides pending) {
            Box(propagateMinConstraints = true) { content(top, bottom, leading) }
        }
    }
    if (parent != null && !parent.complete) SideEffect {
        parent.enqueue { state.precompose(NavigationSlot.Content, body(0, 0, 0)) }
    }
    SubcomposeLayout(state, modifier.then(NavigationIntrinsics(LocalWindowInfo.current))) { constraints ->
        // A standalone tab can hide its own bar, including from a nested stack.
        if (own != null && !own.complete) {
            state.precompose(NavigationSlot.Content, body(0, 0, 0))
            own.prepare()
        }
        val loose = constraints.copy(minWidth = 0, minHeight = 0)
        val header = subcompose(NavigationSlot.Top, top).singleOrNull()?.measure(loose)
        val bar = subcompose(NavigationSlot.Navigation, navigation).singleOrNull()?.measure(loose)
        val topPx = header?.height ?: 0
        val leadingPx = if (rail) bar?.width ?: 0 else 0
        // The presentation root already shortened the viewport by the IME height.
        val bottomPx = if (rail) 0 else ((bar?.height ?: 0) - keyboard.getBottom(this)).coerceAtLeast(0)
        val body = subcompose(NavigationSlot.Content, body(topPx, bottomPx, leadingPx)).single().measure(constraints)
        val width = constraints.constrainWidth(maxOf(body.width, header?.width ?: 0, bar?.width ?: 0))
        val height = constraints.constrainHeight(maxOf(body.height, topPx + bottomPx, if (rail) bar?.height ?: 0 else 0))
        layout(width, height) {
            body.placeRelative(0, 0)
            header?.placeRelative((width - header.width) / 2, 0)
            bar?.placeRelative(if (rail) 0 else (width - bar.width) / 2, if (rail) 0 else height - bottomPx)
        }
    }
}

// A frame or stack can constrain the cross axis during an ideal-size query.
// Only the caller knows whether we're choosing a candidate or sizing a scroll
// viewport. Scope this to the synchronous query, never the candidate's layout.
private val queryingIdealSize = ThreadLocal<Boolean>()

internal fun idealSizeForFit(candidate: IntrinsicMeasurable, horizontal: Boolean): Int {
    val nested = queryingIdealSize.get() == true
    if (!nested) queryingIdealSize.set(true)
    try {
        return if (horizontal) candidate.maxIntrinsicWidth(Constraints.Infinity)
            else candidate.maxIntrinsicHeight(Constraints.Infinity)
    } finally {
        if (!nested) queryingIdealSize.remove()
    }
}

// SubcomposeLayout cannot answer intrinsic queries. SwiftUI navigation
// containers have zero ideal size, but an expanding child in a ScrollView
// needs a finite viewport when Compose asks for its maximum size.
private data class NavigationIntrinsics(val window: WindowInfo) : LayoutModifier {
    override fun IntrinsicMeasureScope.minIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int) = 0
    override fun IntrinsicMeasureScope.minIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int) = 0
    override fun IntrinsicMeasureScope.maxIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int) =
        if (queryingIdealSize.get() == true) 0 else window.containerSize.width
    override fun IntrinsicMeasureScope.maxIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int) =
        if (queryingIdealSize.get() == true) 0 else window.containerSize.height

    override fun MeasureScope.measure(measurable: Measurable, constraints: Constraints): MeasureResult {
        // A scroll view may also measure the screen unbounded before asking for
        // intrinsics. Material's short tab bar requires a finite width even then.
        val viewport = if (constraints.hasBoundedWidth && constraints.hasBoundedHeight) constraints else {
            val size = window.containerSize
            constraints.copy(
                maxWidth = if (constraints.hasBoundedWidth) constraints.maxWidth else maxOf(constraints.minWidth, size.width),
                maxHeight = if (constraints.hasBoundedHeight) constraints.maxHeight else maxOf(constraints.minHeight, size.height)
            )
        }
        val child = measurable.measure(viewport)
        return layout(child.width, child.height) { child.place(0, 0) }
    }
}

internal class NavigationPreparation {
    var complete = false
        private set
    private val bodies = ArrayDeque<() -> Unit>()

    fun enqueue(body: () -> Unit) { bodies.addLast(body) }

    fun prepare() {
        // Preparing the stack body can discover more layouts, e.g. a TabView
        // whose selected tab supplies the enclosing navigation title.
        while (bodies.isNotEmpty()) bodies.removeFirst().invoke()
        complete = true
    }
}

// On first use, compose the entry and its body without measuring either. Committing
// the body publishes its preferences. Reuse both slots with those preferences before
// the first measurement, keeping remembered state and effects in the same composition.
@Composable internal fun NavigationEntryLayout(content: @Composable (NavigationPreparation?) -> Unit) {
    if (EnvironmentValues.shared._layoutImplementationVersion < 3) {
        content(null)
        return
    }
    val state = remember { SubcomposeLayoutState() }
    val preparation = remember { NavigationPreparation() }
    fun entry(pass: NavigationPreparation?): @Composable () -> Unit = {
        CompositionLocalProvider(LocalNavigationPreparation provides preparation) { content(pass) }
    }
    fun prepare() {
        if (!preparation.complete) {
            state.precompose(Unit, entry(preparation))
            preparation.prepare()
        }
    }
    val parent = LocalNavigationPreparation.current
    if (parent != null && !parent.complete) SideEffect { parent.enqueue { prepare() } }
    SubcomposeLayout(state, NavigationIntrinsics(LocalWindowInfo.current)) { constraints ->
        prepare()
        val body = subcompose(Unit, entry(null)).single().measure(constraints)
        layout(body.width, body.height) { body.place(0, 0) }
    }
}
