// Copyright 2026 Skip
package skip.ui

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.plus
import androidx.compose.runtime.Composable
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.IntrinsicMeasurable
import androidx.compose.ui.layout.IntrinsicMeasureScope
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.layout.MeasureResult
import androidx.compose.ui.layout.MeasureScope
import androidx.compose.ui.layout.layout
import androidx.compose.ui.node.LayoutModifierNode
import androidx.compose.ui.node.ModifierNodeElement
import androidx.compose.ui.node.TraversableNode
import androidx.compose.ui.node.TraversableNode.Companion.TraverseDescendantsAction
import androidx.compose.ui.node.invalidateMeasurement
import androidx.compose.ui.node.traverseDescendants
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp

internal class LazyScrollLayout(
    private val horizontal: Boolean,
    private val vertical: Boolean,
    private val windowSize: State<IntSize>,
) {
    private val horizontalChildren = mutableSetOf<LayoutModifierNode>()
    private val verticalChildren = mutableSetOf<LayoutModifierNode>()
    private var viewportNode: ViewportNode? = null

    // Both modifiers run synchronously in the same Column's measure chain.
    // These are measurement data, never snapshot state or composition inputs.
    private var viewportWidth = 0
    private var viewportHeight = 0

    fun accepts(vertical: Boolean) = if (vertical) this.vertical else horizontal

    fun updateLazyContent(child: LayoutModifierNode, vertical: Boolean, attached: Boolean) {
        val children = if (vertical) verticalChildren else horizontalChildren
        val hadLazyContent = children.isNotEmpty()
        if (attached) children.add(child) else children.remove(child)
        viewportNode?.takeIf { it.isAttached }?.invalidateMeasurement()

        // Conditional padding depends on whether each axis has a lazy child.
        // Remeasure existing lazy layouts even when their constraints stay the same.
        if (hadLazyContent != children.isNotEmpty()) {
            for (lazyChild in horizontalChildren + verticalChildren) {
                if (lazyChild.node.isAttached) lazyChild.invalidateMeasurement()
            }
        }
    }

    private fun hasLazyContent(vertical: Boolean) =
        if (vertical) verticalChildren.isNotEmpty() else horizontalChildren.isNotEmpty()

    private fun delegatesAll(scrollsHorizontal: Boolean, scrollsVertical: Boolean) =
        (!scrollsHorizontal || hasLazyContent(false)) &&
            (!scrollsVertical || hasLazyContent(true))

    private fun windowExtent(vertical: Boolean): Int =
        (if (vertical) windowSize.value.height else windowSize.value.width).coerceAtLeast(1)

    private val contentLimit = Modifier.layout { measurable, constraints ->
        val maxWidth = if (hasLazyContent(false)) {
            minOf(constraints.maxWidth, maxOf(constraints.minWidth, viewportWidth))
        } else constraints.maxWidth
        val maxHeight = if (hasLazyContent(true)) {
            minOf(constraints.maxHeight, maxOf(constraints.minHeight, viewportHeight))
        } else constraints.maxHeight
        val placeable = measurable.measure(constraints.copy(maxWidth = maxWidth, maxHeight = maxHeight))
        layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
    }

    @Composable
    fun apply(
        modifier: Modifier,
        state: ScrollState,
        scrollsHorizontal: Boolean,
        scrollsVertical: Boolean,
        enabled: Boolean,
    ): Modifier {
        val chain = remember(this, state, scrollsHorizontal, scrollsVertical, enabled) {
            var result: Modifier = ViewportElement(this, scrollsHorizontal, scrollsVertical)
            if (scrollsVertical) result = result.fillMaxHeight().verticalScroll(state, enabled = enabled)
            if (scrollsHorizontal) result = result.horizontalScroll(state, enabled = enabled)
            if (scrollsHorizontal || scrollsVertical) result = result.then(contentLimit)
            result
        }
        return modifier.then(chain)
    }

    @Composable
    fun parentPadding(padding: PaddingValues, scrollsHorizontal: Boolean, scrollsVertical: Boolean): PaddingValues =
        remember(this, padding, scrollsHorizontal, scrollsVertical) {
            ConditionalPadding(padding) { !delegatesAll(scrollsHorizontal, scrollsVertical) }
        }

    @Composable
    fun childPadding(
        padding: PaddingValues,
        insets: PaddingValues,
        scrollsHorizontal: Boolean,
        scrollsVertical: Boolean,
    ): PaddingValues = remember(this, padding, insets, scrollsHorizontal, scrollsVertical) {
        padding + ConditionalPadding(insets) {
            delegatesAll(scrollsHorizontal, scrollsVertical)
        }
    }

    // A vertical lazy container provides its own search row.
    val searchFieldModifier = Modifier.layout { measurable, constraints ->
        if (hasLazyContent(true)) {
            layout(constraints.minWidth, constraints.minHeight) {}
        } else {
            val placeable = measurable.measure(constraints)
            layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
        }
    }

    private data class ViewportElement(
        val owner: LazyScrollLayout,
        val scrollsHorizontal: Boolean,
        val scrollsVertical: Boolean,
    ) : ModifierNodeElement<ViewportNode>() {
        override fun create() = ViewportNode(owner, scrollsHorizontal, scrollsVertical)
        override fun update(node: ViewportNode) = node.update(owner, scrollsHorizontal, scrollsVertical)
    }

    private class ViewportNode(
        private var owner: LazyScrollLayout,
        private var scrollsHorizontal: Boolean,
        private var scrollsVertical: Boolean,
    ) : Modifier.Node(), LayoutModifierNode {
        override fun onAttach() { owner.viewportNode = this }
        override fun onDetach() {
            if (owner.viewportNode === this) owner.viewportNode = null
        }

        fun update(owner: LazyScrollLayout, scrollsHorizontal: Boolean, scrollsVertical: Boolean) {
            if (this.owner !== owner) {
                if (isAttached && this.owner.viewportNode === this) this.owner.viewportNode = null
                this.owner = owner
                if (isAttached) owner.viewportNode = this
            }
            this.scrollsHorizontal = scrollsHorizontal
            this.scrollsVertical = scrollsVertical
        }

        private fun containsLazyContent(): Boolean {
            if (owner.hasLazyContent(false) || owner.hasLazyContent(true)) return true
            // A nested or orthogonal lazy container can also reject intrinsic queries.
            var found = false
            traverseDescendants(LazyContentKey) {
                found = true
                TraverseDescendantsAction.CancelTraversal
            }
            return found
        }

        override fun MeasureScope.measure(measurable: Measurable, constraints: Constraints): MeasureResult {
            val needsHeight = owner.vertical && !constraints.hasBoundedHeight
            val needsWidth = owner.horizontal && !constraints.hasBoundedWidth
            val containsLazy = (needsHeight || needsWidth) && containsLazyContent()

            val maxHeight = if (!needsHeight) constraints.maxHeight else when {
                containsLazy -> maxOf(constraints.minHeight, owner.windowExtent(true))
                scrollsVertical -> maxOf(constraints.minHeight, measurable.maxIntrinsicHeight(constraints.maxWidth))
                else -> constraints.maxHeight
            }
            val maxWidth = if (!needsWidth) constraints.maxWidth else when {
                containsLazy -> maxOf(constraints.minWidth, owner.windowExtent(false))
                scrollsHorizontal -> maxOf(constraints.minWidth, measurable.maxIntrinsicWidth(maxHeight))
                else -> constraints.maxWidth
            }
            owner.viewportWidth = maxWidth
            owner.viewportHeight = maxHeight
            val placeable = measurable.measure(constraints.copy(maxWidth = maxWidth, maxHeight = maxHeight))
            return layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
        }

        // Intrinsic-sized parents intentionally receive the window extent for lazy content,
        // which cannot answer intrinsic queries.
        override fun IntrinsicMeasureScope.minIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int): Int =
            if (containsLazyContent()) owner.windowExtent(false) else measurable.minIntrinsicWidth(height)

        override fun IntrinsicMeasureScope.maxIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int): Int =
            if (containsLazyContent()) owner.windowExtent(false) else measurable.maxIntrinsicWidth(height)

        override fun IntrinsicMeasureScope.minIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int): Int =
            if (containsLazyContent()) owner.windowExtent(true) else measurable.minIntrinsicHeight(width)

        override fun IntrinsicMeasureScope.maxIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int): Int =
            if (containsLazyContent()) owner.windowExtent(true) else measurable.maxIntrinsicHeight(width)
    }
}

private class ConditionalPadding(
    private val padding: PaddingValues,
    private val enabled: () -> Boolean,
) : PaddingValues {
    override fun calculateLeftPadding(layoutDirection: LayoutDirection) =
        if (enabled()) padding.calculateLeftPadding(layoutDirection) else 0.dp
    override fun calculateTopPadding() =
        if (enabled()) padding.calculateTopPadding() else 0.dp
    override fun calculateRightPadding(layoutDirection: LayoutDirection) =
        if (enabled()) padding.calculateRightPadding(layoutDirection) else 0.dp
    override fun calculateBottomPadding() =
        if (enabled()) padding.calculateBottomPadding() else 0.dp
}

internal fun Modifier.markLazyScrollContent(owner: LazyScrollLayout?, vertical: Boolean): Modifier =
    then(LazyContentElement(owner, vertical))

/// Gives a lazy container the room for all of its items, if it has to lay out all of them.
internal fun Modifier.measureAllLazyItems(isAll: Boolean, vertical: Boolean): Modifier =
    if (isAll) then(AllLazyItemsElement(vertical)) else this

private data class AllLazyItemsElement(val vertical: Boolean) : ModifierNodeElement<AllLazyItemsNode>() {
    override fun create() = AllLazyItemsNode(vertical)
    override fun update(node: AllLazyItemsNode) { node.vertical = vertical }
}

/// Lazy containers can't tell their ideal size, and crash when a stack with a `Spacer` asks for it.
/// This answers with the size of the last measurement. A new size makes the stack ask again.
private class AllLazyItemsNode(var vertical: Boolean) : Modifier.Node(), LayoutModifierNode {
    private var size by mutableStateOf(IntSize.Zero)

    override fun MeasureScope.measure(measurable: Measurable, constraints: Constraints): MeasureResult {
        val placeable = measurable.measure(
            if (vertical) constraints.copy(minHeight = 0, maxHeight = MAX_LAZY_EXTENT) else constraints.copy(minWidth = 0, maxWidth = MAX_LAZY_EXTENT)
        )
        size = IntSize(placeable.width, placeable.height)
        return layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
    }

    override fun IntrinsicMeasureScope.minIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int) = size.width
    override fun IntrinsicMeasureScope.maxIntrinsicWidth(measurable: IntrinsicMeasurable, height: Int) = size.width
    override fun IntrinsicMeasureScope.minIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int) = size.height
    override fun IntrinsicMeasureScope.maxIntrinsicHeight(measurable: IntrinsicMeasurable, width: Int) = size.height
}

/// Compose can't express much larger constraints.
private const val MAX_LAZY_EXTENT = 200_000

private object LazyContentKey

private data class LazyContentElement(
    val owner: LazyScrollLayout?,
    val vertical: Boolean,
) : ModifierNodeElement<LazyContentNode>() {
    override fun create() = LazyContentNode(owner, vertical)
    override fun update(node: LazyContentNode) = node.update(owner, vertical)
}

private class LazyContentNode(
    private var owner: LazyScrollLayout?,
    private var vertical: Boolean,
) : Modifier.Node(), TraversableNode, LayoutModifierNode {
    override val traverseKey: Any = LazyContentKey

    override fun onAttach() { owner?.updateLazyContent(this, vertical, attached = true) }
    override fun onDetach() { owner?.updateLazyContent(this, vertical, attached = false) }

    fun update(owner: LazyScrollLayout?, vertical: Boolean) {
        if (this.owner === owner && this.vertical == vertical) return
        if (isAttached) this.owner?.updateLazyContent(this, this.vertical, attached = false)
        this.owner = owner
        this.vertical = vertical
        if (isAttached) owner?.updateLazyContent(this, vertical, attached = true)
    }

    override fun MeasureScope.measure(measurable: Measurable, constraints: Constraints): MeasureResult {
        val placeable = measurable.measure(constraints)
        return layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
    }
}
