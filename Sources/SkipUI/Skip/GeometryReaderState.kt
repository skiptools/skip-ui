// Copyright 2026 Skip
package skip.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.structuralEqualityPolicy
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.unit.IntSize

/**
 * Geometry dependencies belong to the property being read, not to proxy construction.
 * A moving parent changes the global frame without necessarily changing the measured size.
 * Keep one atomic layout sample, then use equality-checked projections so size-only content
 * does not subscribe to that movement. Never suppress the actual coordinate updates.
 */
@Stable
internal class GeometryReaderState {
    private data class Layout(val size: IntSize, val frame: Rect)
    private val layout = mutableStateOf<Layout?>(null)
    private val positioned = derivedStateOf(structuralEqualityPolicy()) { layout.value != null }
    private val size = derivedStateOf(structuralEqualityPolicy()) { layout.value?.size ?: IntSize.Zero }
    private val frame = derivedStateOf(structuralEqualityPolicy()) { layout.value?.frame ?: Rect.Zero }
    private val insets = mutableStateOf(GeometryReaderInsets())

    val isPositioned: Boolean get() = positioned.value
    val sizePx: IntSize get() = size.value
    val globalFramePx: Rect get() = frame.value
    val insetsPx: GeometryReaderInsets get() = insets.value

    /** Measured size remains valid even when an ancestor clips the global bounding rectangle. */
    fun update(size: IntSize, frame: Rect) {
        layout.value = Layout(size, frame)
    }

    private val navigationArea = mutableStateOf<SafeArea?>(null)
    val navigationSafeArea: SafeArea? get() = navigationArea.value

    // Sample the slide and the frame in the same layout pass. Keep the scroll
    // container's original padding intact while reporting the moving safe edge.
    fun updateNavigation(coordinates: LayoutCoordinates, area: SafeArea?, bar: FloatingBar?) {
        update(coordinates.size, coordinates.boundsInRoot())
        if (bar == null || area == null) return
        val frame = coordinates.boundsInWindow()
        val safe = area.safeBoundsPx
        val bounds = area.presentationBoundsPx
        val current = area.currentSafeBoundsPx(bar)
        val local = SafeArea(bounds, safe.copy(
            top = if (frame.top <= current.top + .5f) safe.top - bar.slidePx else bounds.top,
            bottom = if (frame.bottom >= current.bottom - .5f) safe.bottom else bounds.bottom
        ))
        navigationArea.value = local
        updateSafeArea(local)
    }

    /** Compare inset distances, while other safe-area consumers retain their absolute bounds. */
    fun updateSafeArea(area: SafeArea?) {
        insets.value = if (area == null) GeometryReaderInsets() else GeometryReaderInsets(
            top = area.safeBoundsPx.top - area.presentationBoundsPx.top,
            left = area.safeBoundsPx.left - area.presentationBoundsPx.left,
            bottom = area.presentationBoundsPx.bottom - area.safeBoundsPx.bottom,
            right = area.presentationBoundsPx.right - area.safeBoundsPx.right
        )
    }
}

/** Physical inset distances; preserve the existing proxy's leading/left and trailing/right mapping. */
internal data class GeometryReaderInsets(
    val top: Float = 0f,
    val left: Float = 0f,
    val bottom: Float = 0f,
    val right: Float = 0f
)

/**
 * This Unit-returning composable owns the environment subscription independently of the reader
 * content. Like rememberUpdatedState, publish the current value before composing consumers,
 * including on the first pass. An absolute-bounds update with equal insets causes no state write
 * notification, and a real inset change invalidates only content that read safeAreaInsets.
 */
@Composable
internal fun UpdateGeometryReaderSafeArea(geometry: GeometryReaderState) {
    if (geometryBar() == null) geometry.updateSafeArea(geometrySafeArea())
}

// A scrolling row crosses the viewport edges without acquiring their insets.
// Only change the geometry proxy. The scroll container still needs the actual
// safe bounds to position content and draw under the bars.
@Composable internal fun geometryBar(): FloatingBar? {
    val env = EnvironmentValues.shared
    return if (env._layoutImplementationVersion >= 3 && !env._isVerticalScrollContent) env._floatingTopBar else null
}

@Composable internal fun geometrySafeArea(): SafeArea? {
    val env = EnvironmentValues.shared
    val area = env._safeArea ?: return null
    if (env._layoutImplementationVersion < 3 || !env._isVerticalScrollContent) return area
    val bounds = area.presentationBoundsPx
    return SafeArea(bounds, area.safeBoundsPx.copy(top = bounds.top, bottom = bounds.bottom))
}
