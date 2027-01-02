// Copyright 2026 Skip
package skip.ui

import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.IntrinsicMeasurable
import androidx.compose.ui.layout.IntrinsicMeasureScope
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.layout.MeasureResult
import androidx.compose.ui.layout.MeasureScope
import androidx.compose.ui.node.LayoutModifierNode
import androidx.compose.ui.node.ModifierNodeElement
import androidx.compose.ui.platform.InspectorInfo
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp

/// Like `requiredWidthIn(min, max)` (`requiredHeightIn` when `vertical`), but `max` never exceeds the incoming
/// max constraint unless `min` requires it. SwiftUI's `frame(maxWidth:)` never grows past its proposal, while
/// `requiredWidthIn` measures a filling child at `max` and overflows a narrower parent on both sides.
internal fun Modifier.cappedSizeIn(min: Float?, max: Float, vertical: Boolean): Modifier =
    this then CappedSizeElement(min, max, vertical)

internal class CappedSizeElement(val min: Float?, val max: Float, val vertical: Boolean) :
    ModifierNodeElement<CappedSizeNode>() {
    override fun create(): CappedSizeNode = CappedSizeNode(min, max, vertical)

    override fun update(node: CappedSizeNode) {
        node.min = min
        node.max = max
        node.vertical = vertical
    }

    override fun InspectorInfo.inspectableProperties() {
        name = "cappedSizeIn"
        properties["min"] = min
        properties["max"] = max
        properties["vertical"] = vertical
    }

    override fun hashCode(): Int {
        var result = min.hashCode()
        result = 31 * result + max.hashCode()
        result = 31 * result + vertical.hashCode()
        return result
    }

    override fun equals(other: Any?): Boolean {
        if (this === other) return true
        val otherElement = other as? CappedSizeElement ?: return false
        return min == otherElement.min && max == otherElement.max && vertical == otherElement.vertical
    }
}

internal class CappedSizeNode(var min: Float?, var max: Float, var vertical: Boolean) :
    LayoutModifierNode, Modifier.Node() {
    override fun MeasureScope.measure(measurable: Measurable, constraints: Constraints): MeasureResult {
        val minPx = min?.dp?.roundToPx()
        val incomingMin = if (vertical) constraints.minHeight else constraints.minWidth
        val incomingMax = if (vertical) constraints.maxHeight else constraints.maxWidth
        val upper = maxOf(minOf(incomingMax, max.dp.roundToPx()), minPx ?: 0)
        val lower = minPx ?: minOf(incomingMin, upper)
        val childConstraints = if (vertical) {
            constraints.copy(minHeight = lower, maxHeight = upper)
        } else {
            constraints.copy(minWidth = lower, maxWidth = upper)
        }
        val placeable = measurable.measure(childConstraints)
        return layout(placeable.width, placeable.height) {
            placeable.place(0, 0)
        }
    }

    // Clamped to min...max as `requiredWidthIn`'s are. Queries on the other axis use the capped size, at which
    // the child is measured, so that e.g. wrapping text reports its height at the width it will actually get.
    override fun IntrinsicMeasureScope.minIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int): Int =
        if (vertical) measurable.minIntrinsicWidth(clamp(height)) else clamp(measurable.minIntrinsicWidth(height))

    override fun IntrinsicMeasureScope.maxIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int): Int =
        if (vertical) measurable.maxIntrinsicWidth(clamp(height)) else clamp(measurable.maxIntrinsicWidth(height))

    override fun IntrinsicMeasureScope.minIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int): Int =
        if (vertical) clamp(measurable.minIntrinsicHeight(width)) else measurable.minIntrinsicHeight(clamp(width))

    override fun IntrinsicMeasureScope.maxIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int): Int =
        if (vertical) clamp(measurable.maxIntrinsicHeight(width)) else measurable.maxIntrinsicHeight(clamp(width))

    private fun Density.clamp(size: Int): Int {
        val minPx = min?.dp?.roundToPx() ?: 0
        return size.coerceIn(minPx, maxOf(minPx, max.dp.roundToPx()))
    }
}
