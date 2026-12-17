// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.runtime.State
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp

/** Add the live bar expansion after content margins, retaining the base layout direction. */
internal data class ListScrollPadding(
    private val base: PaddingValues,
    private val expansion: State<EdgeInsets>
) : PaddingValues by base {
    override fun calculateTopPadding() = base.calculateTopPadding() + expansion.value.top.dp
    override fun calculateBottomPadding() = base.calculateBottomPadding() + expansion.value.bottom.dp
}

// Compose sticks headers at the viewport start, including the part underneath
// the floating bar. Follow its visible edge until the next section pushes us off.
internal object PlainSectionHeader

internal fun Modifier.pinBelowBar(
    list: LazyListState, index: Int, expansion: State<EdgeInsets>?, expandedTop: State<Float>, bar: FloatingBar?
): Modifier {
    if (bar == null || expansion == null) return this
    return offset {
        val inset = expansion.value.top.dp.roundToPx()
        if (inset <= 0) return@offset IntOffset.Zero
        val layout = list.layoutInfo
        val items = layout.visibleItemsInfo
        val header = items.firstOrNull { it.index == index } ?: return@offset IntOffset.Zero
        // Match IgnoresSafeAreaLayout. A local safeAreaInset can expand
        // the list without extending it beneath the navigation bar.
        val slide = bar.slideForExpansion(expandedTop.value)
        val edge = layout.viewportStartOffset + (inset - slide).coerceAtLeast(0)
        if (header.offset >= edge) return@offset IntOffset.Zero
        val next = items.firstOrNull { it.index > index && it.contentType === PlainSectionHeader }
        val top = if (next == null) edge else minOf(edge, next.offset - header.size)
        IntOffset(0, (top - header.offset).coerceAtLeast(0))
    }
}
