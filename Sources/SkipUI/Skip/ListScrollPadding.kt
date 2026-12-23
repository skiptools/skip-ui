// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.runtime.State
import androidx.compose.ui.unit.dp

/** Add the live bar expansion after content margins, retaining the base layout direction. */
internal data class ListScrollPadding(
    private val base: PaddingValues,
    private val expansion: State<EdgeInsets>
) : PaddingValues by base {
    override fun calculateTopPadding() = base.calculateTopPadding() + expansion.value.top.dp
    override fun calculateBottomPadding() = base.calculateBottomPadding() + expansion.value.bottom.dp
}
