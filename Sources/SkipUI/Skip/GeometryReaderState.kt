// Copyright 2026 Skip
package skip.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.snapshots.Snapshot
import androidx.compose.runtime.structuralEqualityPolicy
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize

internal interface GeometryValues {
    val sizePx: IntSize
    val globalFramePx: Rect
    val insetsPx: GeometryReaderInsets
}

/**
 * Geometry dependencies belong to the property being read, not to proxy construction.
 * A moving parent changes the global frame without necessarily changing the measured size.
 * Keep one atomic layout sample, then use equality-checked projections so size-only content
 * does not subscribe to that movement. Never suppress the actual coordinate updates.
 */
@Stable
internal class GeometryReaderState : GeometryValues {
    private data class Layout(val size: IntSize, val frame: Rect)
    private val layout = mutableStateOf<Layout?>(null)
    private val positioned = derivedStateOf(structuralEqualityPolicy()) { layout.value != null }
    private val size = derivedStateOf(structuralEqualityPolicy()) { layout.value?.size ?: IntSize.Zero }
    private val frame = derivedStateOf(structuralEqualityPolicy()) { layout.value?.frame ?: Rect.Zero }
    private val insets = mutableStateOf(GeometryReaderInsets())

    val isPositioned: Boolean get() = positioned.value
    override val sizePx: IntSize get() = size.value
    override val globalFramePx: Rect get() = frame.value
    override val insetsPx: GeometryReaderInsets get() = insets.value

    /** Measured size remains valid even when an ancestor clips the global bounding rectangle. */
    fun update(size: IntSize, frame: Rect) {
        layout.value = Layout(size, frame)
    }

    // During a transform, observe only the properties it accesses. A proxy retained by the
    // result must still describe that layout, even after the next change is delivered.
    private class Sample(
        var source: GeometryReaderState?,
        val layout: Layout,
        val insets: GeometryReaderInsets
    ) : GeometryValues {
        override val sizePx get() = source?.sizePx ?: layout.size
        override val globalFramePx get() = source?.globalFramePx ?: layout.frame
        override val insetsPx get() = source?.insetsPx ?: insets
    }

    fun <T> transform(density: Density, transform: (GeometryProxy) -> T): T {
        val sample = Snapshot.withoutReadObservation { Sample(this, checkNotNull(layout.value), insets.value) }
        try {
            return transform(GeometryProxy(sample, density))
        } finally {
            sample.source = null
        }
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

private class GeometryChangeValue<T>(var value: T, var delivered: Boolean = false)

// Own a restart scope separate from Render. Real frame changes and state read by the
// transform must be observable without composing the entire modified view again.
@Composable
internal fun <T> ObserveGeometryChange(geometry: GeometryReaderState, transform: (GeometryProxy) -> T, action: (T, T) -> Unit) {
    if (!geometry.isPositioned) return
    val value = geometry.transform(LocalDensity.current, transform)
    val previous = remember { GeometryChangeValue(value) }
    if (!previous.delivered || previous.value != value) {
        SideEffect {
            val old = if (previous.delivered) previous.value else value
            previous.value = value
            previous.delivered = true
            action(old, value)
        }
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
    geometry.updateSafeArea(EnvironmentValues.shared._safeArea)
}
