// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.*
import androidx.compose.ui.unit.*
import androidx.compose.ui.semantics.clearAndSetSemantics

// Material asks for the ideal dimensions of each slot before measuring the
// bar. Keep real text metrics (including wrapping and font scaling) whenever
// possible. Subcomposed content can only be measured with actual constraints.
@Composable internal fun TabItemContent(icon: Boolean, hidden: Boolean = false, content: @Composable () -> Unit) {
    val semantics = if (hidden) Modifier.clearAndSetSemantics {} else Modifier
    val sizing = remember(icon) { TabItemIntrinsics(icon) }
    Box(semantics.then(sizing), propagateMinConstraints = true) { content() }
}

private class TabItemIntrinsics(val icon: Boolean) : LayoutModifier {
    // Allocate and observe a measured fallback only for slots without intrinsics.
    private var natural: MutableState<IntSize>? = null

    private inline fun IntrinsicMeasureScope.estimate(horizontal: Boolean, query: () -> Int): Int = try {
        query()
    } catch (e: IllegalStateException) {
        if (e.message?.contains("intrinsic measurements of SubcomposeLayout") != true) throw e
        val size = (natural ?: mutableStateOf(IntSize.Zero).also { natural = it }).value
        val known = if (horizontal) size.width else size.height
        maxOf(known, if (icon) 24.dp.roundToPx() else 16.sp.roundToPx())
    }

    override fun IntrinsicMeasureScope.maxIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int) =
        estimate(horizontal = true) { measurable.maxIntrinsicWidth(height) }
    override fun IntrinsicMeasureScope.maxIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int) =
        estimate(horizontal = false) { measurable.maxIntrinsicHeight(width) }
    override fun MeasureScope.measure(measurable: Measurable, constraints: Constraints): MeasureResult {
        // The estimated bar height must not clip wrapped labels during discovery.
        val fallback = natural
        val child = measurable.measure(if (fallback == null) constraints else constraints.copy(maxHeight = Constraints.Infinity))
        fallback?.value = IntSize(child.width, child.height)
        return layout(child.width, child.height) { child.place(0, 0) }
    }
}
