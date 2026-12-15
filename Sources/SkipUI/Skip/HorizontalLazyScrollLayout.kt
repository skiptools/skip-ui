// Copyright 2026 Skip
package skip.ui

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp

internal class HorizontalLazyScrollLayout(
    private val windowWidth: Int,
    private val hasLazyContent: () -> Boolean,
) {
    fun apply(modifier: Modifier, state: ScrollState, scrolls: Boolean, enabled: Boolean): Modifier {
        val viewportWidth = mutableIntStateOf(0)
        val withViewport = modifier.layout { measurable, constraints ->
            val maxWidth = when {
                constraints.hasBoundedWidth -> constraints.maxWidth
                hasLazyContent() -> maxOf(constraints.minWidth, windowWidth)
                scrolls -> maxOf(constraints.minWidth, measurable.maxIntrinsicWidth(constraints.maxHeight))
                else -> constraints.maxWidth
            }
            viewportWidth.intValue = maxWidth
            val placeable = measurable.measure(constraints.copy(maxWidth = maxWidth))
            layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
        }
        if (!scrolls) return withViewport

        // The preference can be committed before the parent updates its scroll modifier.
        return withViewport.horizontalScroll(state, enabled = enabled).layout { measurable, constraints ->
            val childConstraints = if (hasLazyContent()) {
                constraints.copy(maxWidth = maxOf(constraints.minWidth, viewportWidth.intValue))
            } else {
                constraints
            }
            val placeable = measurable.measure(childConstraints)
            layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
        }
    }

    fun parentPadding(padding: PaddingValues): PaddingValues = object : PaddingValues {
        private fun current() = if (hasLazyContent()) EmptyPadding else padding

        override fun calculateLeftPadding(layoutDirection: LayoutDirection) =
            current().calculateLeftPadding(layoutDirection)

        override fun calculateTopPadding() = current().calculateTopPadding()

        override fun calculateRightPadding(layoutDirection: LayoutDirection) =
            current().calculateRightPadding(layoutDirection)

        override fun calculateBottomPadding() = current().calculateBottomPadding()
    }
}

private val EmptyPadding = PaddingValues(0.dp)
