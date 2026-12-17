// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.EnterTransition
import androidx.compose.animation.ExitTransition
import androidx.compose.animation.expandVertically
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.snap
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.animate
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.AnchoredDraggableState
import androidx.compose.foundation.gestures.DraggableAnchors
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.MutatePriority
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.gestures.animateTo
import androidx.compose.animation.core.tween
import androidx.compose.animation.core.exponentialDecay
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsDraggedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredHeightIn
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material.ExperimentalMaterialApi
import androidx.compose.material.pullrefresh.PullRefreshIndicator
import androidx.compose.material.pullrefresh.PullRefreshState
import androidx.compose.material.pullrefresh.pullRefresh
import androidx.compose.material.pullrefresh.rememberPullRefreshState
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.KeyboardArrowLeft
import androidx.compose.material.icons.outlined.KeyboardArrowRight
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SwipeToDismissBox
import androidx.compose.material3.SwipeToDismissBoxValue
import androidx.compose.material3.SwipeToDismissBoxDefaults
import androidx.compose.material3.SwipeToDismissBoxState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.layout.AlignmentLine
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.onPlaced
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.zIndex
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch
import org.burnoutcrew.reorderable.ReorderableItem
import org.burnoutcrew.reorderable.ReorderableLazyListState
import org.burnoutcrew.reorderable.detectReorderAfterLongPress
import org.burnoutcrew.reorderable.rememberReorderableLazyListState
import org.burnoutcrew.reorderable.reorderable
#elseif canImport(CoreGraphics)
import struct CoreGraphics.CGFloat
#endif

#if SKIP
/// Discrete rest positions for a row's swipe gesture. Used as the value
/// type for the row's AnchoredDraggableState.
enum SwipeAnchor {
    case closed
    case leadingOpen
    case leadingFull
    case trailingOpen
    case trailingFull
}
#endif

// SKIP @bridge
// SKIP INSERT: @Stable // Otherwise Compose recomposes all internal @Composable funcs because 'this' is unstable
public final class List : View, Renderable {
    let fixedContent: ComposeBuilder?
    let forEach: ForEach?
    let itemTransformer: ((any Renderable) -> any Renderable)?

    init(fixedContent: (any View)? = nil, identifier: ((Any) -> AnyHashable?)? = nil, itemTransformer: ((any Renderable) -> any Renderable)? = nil, indexRange: Range<Int>? = nil, indexedContent: ((Int) -> any View)? = nil, objects: (any RandomAccessCollection<Any>)? = nil, objectContent: ((Any) -> any View)? = nil, objectsBinding: Binding<any RandomAccessCollection<Any>>? = nil, objectsBindingContent: ((Binding<any RandomAccessCollection<Any>>, Int) -> any View)? = nil, editActions: EditActions = []) {
        if let fixedContent {
            self.fixedContent = fixedContent as? ComposeBuilder ?? ComposeBuilder(view: fixedContent)
        } else {
            self.fixedContent = nil
        }
        if let indexRange {
            self.forEach = ForEach(identifier: identifier, indexRange: { indexRange }, indexedContent: indexedContent)
        } else if let objects {
            self.forEach = ForEach(identifier: identifier, objects: objects, objectContent: objectContent)
        } else if let objectsBinding {
            self.forEach = ForEach(identifier: identifier, objectsBinding: objectsBinding, objectsBindingContent: objectsBindingContent, editActions: editActions)
        } else {
            self.forEach = nil
        }
        self.itemTransformer = itemTransformer
    }

    public convenience init(@ViewBuilder content: () -> any View) {
        self.init(fixedContent: content())
    }

    @available(*, unavailable)
    public convenience init(selection: Binding<Any>, @ViewBuilder content: () -> any View) {
        self.init(fixedContent: content())
    }

    // SKIP @bridge
    public init(bridgedContent: any View) {
        if let forEach = bridgedContent as? ForEach {
            self.fixedContent = nil
            self.forEach = forEach
        } else {
            self.fixedContent = ComposeBuilder.from { bridgedContent }
            self.forEach = nil
        }
        self.itemTransformer = nil
    }

    #if SKIP
    // SKIP INSERT: @OptIn(ExperimentalMaterialApi::class)
    @Composable public override func Render(context: ComposeContext) {
        let style = EnvironmentValues.shared._listStyle ?? ListStyle.automatic
        let backgroundVisibility = EnvironmentValues.shared._scrollContentBackground ?? Visibility.visible
        let styling = ListStyling(style: style, backgroundVisibility: backgroundVisibility, cornerRadius: EnvironmentValues.shared._listSectionCornerRadius)
        let itemContext = context.content()
        // The list acts on the scroll position and reports its geometry and phase, so scroll views in its rows must not
        let scrollPosition = EnvironmentValues.shared._scrollPosition
        let onScrollGeometryChange = EnvironmentValues.shared._onScrollGeometryChange
        let onScrollPhaseChange = EnvironmentValues.shared._onScrollPhaseChange

        // When we layout, extend into safe areas that are due to system bars or that content scrolls beneath, such as
        // safeAreaInset views, but not into any app chrome
        let safeArea = EnvironmentValues.shared._safeArea
        var ignoresSafeAreaEdges: Edge.Set = [.top, .bottom]
        ignoresSafeAreaEdges.formIntersection(safeArea?.absoluteSystemBarEdges ?? [])
        // With edge effects, also extend beneath the bars of our navigation stack
        let scrollEdgeEffects = EnvironmentValues.shared._scrollEdgeEffects
        let scrollEdgeEffectBars = scrollEdgeEffectBarEdges(scrollEdgeEffects)
        // Apply the background inside the safe area layout, which covers any expansion. The safe area layout's own node is
        // centered over its expansion, so a background there could spill over neighboring views
        ComposeContainer(scrollAxes: .vertical, modifier: context.modifier, fillWidth: true, fillHeight: true) { modifier in
            IgnoresSafeAreaLayout(expandInto: ignoresSafeAreaEdges.union(scrollEdgeEffectBars), checkEdges: scrollEdgeEffectCheckEdges(scrollEdgeEffects, bars: scrollEdgeEffectBars), scrollInto: [.top, .bottom], modifier: modifier, logTag: "List") { safeAreaExpansion, safeAreaEdges in
                let barsBeneath = scrollEdgeEffectBarsBeneath(scrollEdgeEffectBars, expansion: safeAreaExpansion)
                // A state, so that only the list's bottom bar preferences read it
                let isBottomAdjacent = rememberUpdatedState(safeAreaEdges.contains(Edge.Set.bottom))
                contributeScrollEdgeEffectBars(context: context, effects: scrollEdgeEffects, adjacentEdges: safeAreaEdges)
                var containerModifier: Modifier
                let refreshing = remember { mutableStateOf(false) }
                let refreshAction = EnvironmentValues.shared.refresh
                let refreshState: PullRefreshState?
                if let refreshAction {
                    let refreshScope = rememberCoroutineScope()
                    let updatedAction = rememberUpdatedState(refreshAction)
                    refreshState = rememberPullRefreshState(refreshing.value, {
                        refreshScope.launch {
                            refreshing.value = true
                            updatedAction.value()
                            refreshing.value = false
                        }
                    })
                    containerModifier = modifier.pullRefresh(refreshState!)
                } else {
                    refreshState = nil
                    containerModifier = modifier
                }
                containerModifier = containerModifier.scrollDismissesKeyboardMode(EnvironmentValues.shared.scrollDismissesKeyboardMode)
                    .background(BackgroundColor(styling: styling, isItem: false))

                Box(modifier: containerModifier) {
                    let density = LocalDensity.current
                    // System bar expansion uses header and footer items. Expansion beneath bars and safe areas that content
                    // scrolls beneath uses content padding, which can arrive after first layout without shifting the scroll position
                    let topExpansion = with(density) { safeAreaExpansion.top.toDp() }
                    let bottomExpansion = with(density) { safeAreaExpansion.bottom.toDp() }
                    let headerSafeAreaHeight = ignoresSafeAreaEdges.contains(.top) ? topExpansion : 0.dp
                    let footerSafeAreaHeight = ignoresSafeAreaEdges.contains(.bottom) ? bottomExpansion : 0.dp
                    let scrollTopPadding = ignoresSafeAreaEdges.contains(.top) ? 0.0 : Double(topExpansion.value)
                    let scrollBottomPadding = ignoresSafeAreaEdges.contains(.bottom) ? 0.0 : Double(bottomExpansion.value)
                    // A collapsing large title changes the expansion every frame. Let LazyColumn
                    // read it during measurement without rebuilding the visible rows.
                    let measured = EnvironmentValues.shared._layoutImplementationVersion >= 3
                    let expandedTop = rememberUpdatedState((safeArea?.safeBoundsPx.top ?? Float(0.0)) - Float(safeAreaExpansion.top))
                    let scrollPadding = measured ? rememberUpdatedState(EdgeInsets(top: scrollTopPadding, leading: 0.0, bottom: scrollBottomPadding, trailing: 0.0)) : nil
                    EnvironmentValues.shared.setValues {
                        $0.clearScrollContainerValues()
                        $0.set_isVerticalScrollContent(true)
                        // The edge effects belong to the list, not to scroll containers in its rows
                        $0.set_scrollEdgeEffects(nil)
                        if !measured && (scrollTopPadding > 0.0 || scrollBottomPadding > 0.0) {
                            let padding = $0._contentPadding
                            $0.set_contentPadding(EdgeInsets(top: padding.top + scrollTopPadding, leading: padding.leading, bottom: padding.bottom + scrollBottomPadding, trailing: padding.trailing))
                        }
                        return ComposeResult.ok
                    } in: {
                        RenderList(context: itemContext, styling: styling, arguments: ListArguments(scrollPadding: scrollPadding, expandedTop: expandedTop, headerSafeAreaHeight: rememberUpdatedState(headerSafeAreaHeight), footerSafeAreaHeight: rememberUpdatedState(footerSafeAreaHeight), isBottomAdjacent: isBottomAdjacent, scrollEdgeEffects: scrollEdgeEffects, scrollEdgeEffectBars: barsBeneath), scrollPosition: scrollPosition, onScrollGeometryChange: onScrollGeometryChange, onScrollPhaseChange: onScrollPhaseChange)
                    }
                    if let refreshState {
                        PullRefreshIndicator(refreshing.value, refreshState, Modifier.align(androidx.compose.ui.Alignment.TopCenter).padding(top: with(density) { (barsBeneath.contains(Edge.Set.top) ? safeAreaExpansion.top : 0).toDp() }))
                    }
                }
            }
        }
    }

    @Composable private func RenderList(context: ComposeContext, styling: ListStyling, arguments: ListArguments, scrollPosition: Binding<ScrollPosition>?, onScrollGeometryChange: ((ScrollGeometry) -> Void)?, onScrollPhaseChange: ((ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void)?) {
        let renderables: kotlin.collections.List<Renderable>
        if let forEach {
            renderables = forEach.EvaluateLazyItems(level: 0, context: context)
        } else if let fixedContent {
            renderables = fixedContent.EvaluateLazyItems(level: 0, context: context)
        } else {
            renderables = listOf()
        }

        var modifier = context.modifier
        if styling.hasInsetRows {
            modifier = modifier.padding(start: Self.horizontalInset.dp, end: Self.horizontalInset.dp)
        }
        modifier = modifier.fillMaxSize()

        let searchableState = EnvironmentValues.shared._searchableState
        let isSearchable = searchableState?.isOnNavigationStack == false

        let hasHeader = styling.style != .plain || (!isSearchable && arguments.headerSafeAreaHeight.value.value > 0)
        let hasFooter = styling.style != .plain || arguments.footerSafeAreaHeight.value.value > 0

        // Keys of the sidebar sections the user has collapsed
        let collapsedSectionKeys = remember { mutableStateOf(Set<String>()) }

        // Remember the factory because we use it in the remembered reorderable state
        let itemCollector = remember { mutableStateOf(LazyItemCollector()) }
        let moveTrigger = remember { mutableStateOf(0) }
        let listState = rememberLazyListState(initialFirstVisibleItemIndex = isSearchable && arguments.headerSafeAreaHeight.value.value <= 0 ? 1 : 0)
        let reorderableState = rememberReorderableLazyListState(listState: listState, onMove: { from, to in
            // Trigger recompose on move, but don't read the trigger state until we're inside the list content to limit its scope
            itemCollector.value.move(from: from.index, to: to.index, trigger: { moveTrigger.value = $0 })
        }, onDragEnd: { _, _ in
            itemCollector.value.commitMove()
        }, canDragOver: { candidate, dragging in
            itemCollector.value.canMove(from: dragging.index, to: candidate.index)
        })
        modifier = modifier.reorderable(reorderableState)

        // Integrate with our scroll-to-top and ScrollViewReader
        let coroutineScope = rememberCoroutineScope()
        PreferenceValues.shared.contribute(context: context, key: ScrollToTopPreferenceKey.self, value: ScrollToTopAction(key: reorderableState.listState) {
            coroutineScope.launch {
                reorderableState.listState.animateScrollToItem(0)
            }
        })
        let density = LocalDensity.current.density
        let driver = remember(reorderableState.listState) { LazyScrollDriver(list: reorderableState.listState, items: itemCollector, density: density, isList: true) }
        let overflow = sheetOverflow(isBottomAdjacent: arguments.isBottomAdjacent.value)
        let overflowPixels = with(LocalDensity.current) { overflow.roundToPx() }
        UpdateContentInsets(driver, arguments: arguments)
        // Only plain section headers are sticky
        let hasStickyHeaders = styling.style == .plain
        SideEffect {
            driver.viewportOverflow.value = overflowPixels
            driver.hasStickyHeaders = hasStickyHeaders
        }
        ScrollDriverEffects(driver, position: scrollPosition, onGeometryChange: onScrollGeometryChange, onPhaseChange: onScrollPhaseChange, context: context)
        let isSystemBackground = styling.style != .plain && styling.style != .inset && styling.backgroundVisibility != Visibility.hidden
        // We contribute top bar preferences even without knowing we're safe area-adjacent for multiple reasons:
        // - When there is a search bar we may not be adjacent to the top safe area, but we should act like it
        // - An expanding nav bar can causes issues detecting safe area adjacency
        // - It is unlikely that anyone will use a grouped-style list that is not top-bar adjacent, so the top
        //   bar should always have the grouped-style system color
        PreferenceValues.shared.contribute(context: context, key: ToolbarPreferenceKey.self, value: ToolbarPreferences(isSystemBackground: isSystemBackground, scrollableState: listState, for: [ToolbarPlacement.navigationBar]))
        ContributeBottomBarPreferences(isBottomAdjacent: arguments.isBottomAdjacent, isSystemBackground: isSystemBackground, listState: listState, context: context)

        // Immediate updates must bypass animateItem: even snap() can retain the previous
        // placement offset until its animation coroutine runs on the next frame.
        // Avoid exit fades as outgoing rows retain their previous animation specs.
        let forceUnanimatedItems = remember { mutableStateOf(true) }
        let rearmingItems = remember { mutableStateOf(false) }
        // A sheet's keyboard can temporarily resize the covered list. Adopt its updates
        // immediately instead of animating from positions in that temporary viewport.
        // Gaining focus at launch should only invalidate rows if keyboard coverage changes.
        let windowInfo = LocalWindowInfo.current
        let ime = WindowInsets.ime
        let localDensity = LocalDensity.current
        let isCoveredByKeyboard = remember(windowInfo, ime, localDensity) {
            derivedStateOf { !windowInfo.isWindowFocused && ime.getBottom(localDensity) > 0 }
        }.value
        let isSearching = searchableState?.isSearching.value == true
        let isUnanimatedUpdate = Animation.current(isAnimating: false) == nil || isCoveredByKeyboard || isSearching
        if isSearching || isCoveredByKeyboard {
            forceUnanimatedItems.value = true
        }

        // Follow-up recompositions retain the animation policy of the last item-layout update.
        let listAnimationState = remember { ListAnimationState() }

        let itemContext = context.content()
        /* Tracks which row currently has its swipe actions revealed. When one
           opens, all others observe this state and animate closed. Matches
           iOS list behavior of "only one row's swipe actions visible at once". */
        let activeSwipeKey = remember { mutableStateOf<String?>(nil) }

        // Combine contentPadding with contentMargins additively
        var contentPadding = EnvironmentValues.shared._contentPadding.asPaddingValues()
        if let contentMargins = EnvironmentValues.shared._contentMargins?.asComposePaddingValues(for: .automatic) {
            contentPadding = contentPadding.adding(contentMargins)
        }

        if overflowPixels > 0 {
            contentPadding = contentPadding.adding(PaddingValues(bottom: overflow))
            modifier = extendingSheetViewport(modifier, overflowPixels: overflowPixels)
        }

        if let scrollPadding = arguments.scrollPadding {
            contentPadding = ListScrollPadding(contentPadding, scrollPadding)
        }
        let topBar = EnvironmentValues.shared._scrollEdgeEffectBarBounds?.bar
        let listRowSpacing = EnvironmentValues.shared._listRowSpacing
        let listVerticalArrangement = listRowSpacing != nil ? Arrangement.spacedBy(listRowSpacing!.dp) : Arrangement.Top
        // Rows don't receive the list's content padding, so lazy containers in them don't apply it again
        EnvironmentValues.shared.setValues {
            $0.set_contentPadding(EdgeInsets())
            return ComposeResult.ok
        } in: {
        LazyColumn(state: reorderableState.listState, modifier: modifier.observingToolbarScroll(listState).scrollEdgeEffects(arguments.scrollEdgeEffects, state: reorderableState.listState, bars: arguments.scrollEdgeEffectBars, washColor: BackgroundColor(styling: styling, isItem: false)).onPlaced { _ in
            if forceUnanimatedItems.value && !isCoveredByKeyboard && !isSearching {
                // Reattach after the immediate layout has established the new positions.
                rearmingItems.value = true
                forceUnanimatedItems.value = false
            } else if rearmingItems.value {
                rearmingItems.value = false
            }
        }, contentPadding: contentPadding, verticalArrangement: listVerticalArrangement) {
            // Read move trigger here so that a move will recompose list content
            let _ = moveTrigger.value
            let updateTextInputAnimationSuppression: @Composable (MutableState<Bool>, MutableState<Bool>) -> Void = { textInputFocused, suppressTextInputAnimation in
                // Ordinary rows do not need to observe scrolling. Keep tracking an active suppression
                // after focus is lost until the current scroll finishes.
                if textInputFocused.value || suppressTextInputAnimation.value {
                    if reorderableState.listState.isScrollInProgress {
                        if textInputFocused.value {
                            suppressTextInputAnimation.value = true
                        }
                    } else {
                        suppressTextInputAnimation.value = false
                    }
                }
            }

            // Initialize the factory context with closures that use the LazyListScope to generate items
            var itemKeyOccurrences = mutableMapOf<String, Int>()
            var implicitPathComponents: [String] = []
            var implicitSiblingOccurrences: [Int: Int] = [:]

            // Build stable Compose keys for non-ForEach renderables. Explicit IDs/tags become path
            // components, while untagged siblings get occurrence-based components so nested content
            // does not accidentally reuse another item's placement animation state.
            let itemKey: (Renderable, Int) -> String = { renderable, level in
                let identity = TagModifier.on(content: renderable, role: .id)?.value
                    ?? TagModifier.on(content: renderable, role: .tag)?.value
                let siblingOccurrence = implicitSiblingOccurrences[level] ?? 0
                implicitSiblingOccurrences[level] = siblingOccurrence + 1
                implicitSiblingOccurrences.keys.filter { $0 > level }.forEach {
                    implicitSiblingOccurrences.removeValue(forKey: $0)
                }
                while implicitPathComponents.count > level {
                    implicitPathComponents.removeLast()
                }

                let pathComponent: String
                if let identity {
                    pathComponent = "explicit:\(composeBundleString(for: identity))"
                } else {
                    pathComponent = "implicit:\(siblingOccurrence)"
                }
                implicitPathComponents.append(pathComponent)

                let baseKey: String
                if let identity {
                    baseKey = "explicit-path:\(implicitPathComponents.joined(separator: "/"))"
                } else {
                    baseKey = "implicit-path:\(implicitPathComponents.joined(separator: "/"))"
                }

                let occurrence = itemKeyOccurrences[baseKey] ?? 0
                itemKeyOccurrences[baseKey] = occurrence + 1
                return "\(baseKey)#\(occurrence)"
            }

            // The expansion of each enclosing section, indexed by the collector's section depth
            var sectionExpansions: [ListSectionExpansion?] = []
            // The expansions that collapse content at the given section depth, outermost first
            let enclosingExpansions: (Int) -> [ListSectionExpansion] = { depth in
                var expansions: [ListSectionExpansion] = []
                for index in 0..<min(depth, sectionExpansions.count) {
                    if let expansion = sectionExpansions[index] {
                        expansions.append(expansion)
                    }
                }
                return expansions
            }
            var startItemIndex = hasHeader ? 1 : 0 // Header inset
            if isSearchable {
                startItemIndex += 1 // Search field
            }

            itemCollector.value.initialize(
                startItemIndex: startItemIndex,
                item: { renderable, level in
                    let itemIndex = startItemIndex + itemCollector.value.count
                    let expansions = enclosingExpansions(itemCollector.value.sectionDepth)
                    item(key: itemKey(renderable, level)) {
                        let textInputFocused = remember { mutableStateOf(false) }
                        let suppressTextInputAnimation = remember { mutableStateOf(false) }
                        updateTextInputAnimationSuppression(textInputFocused, suppressTextInputAnimation)
                        Self.RenderItemAnimation(
                            cornerRadius: styling.cornerRadius,
                            forceUnanimatedItems: forceUnanimatedItems,
                            isFirstInSection: styling.hasInsetRows && itemCollector.value.isFirstInSection(itemIndex),
                            isLastInSection: styling.hasInsetRows && itemCollector.value.isLastInSection(itemIndex),
                            suppressAnimation: suppressTextInputAnimation,
                            animatedModifier: { rearmingItems.value ? Modifier.animateItem(fadeInSpec: nil, fadeOutSpec: nil) : Modifier.animateItem(fadeOutSpec: nil) }
                        ) { itemModifier, decorationModifier in
                            RenderCollapsible(expansions: expansions, modifier: itemModifier) { rowModifier in
                                EnvironmentValues.shared.setValues {
                                    $0.set_listItemTextInputFocused(textInputFocused)
                                    return ComposeResult.ok
                                } in: {
                                    RenderItem(content: rowContent(renderable, isLast: itemCollector.value.isLastInSection(itemIndex), styling: styling), level: level, context: itemContext, modifier: rowModifier.then(decorationModifier), styling: styling)
                                }
                            }
                        }
                    }
                },
                indexedItems: { range, keys, offset, onDelete, onMove, level, factory in
                    let count = range.endExclusive - range.start
                    let expansions = enclosingExpansions(itemCollector.value.sectionDepth)
                    // Editing and swipe actions need a row key. Without an id, key rows by their position in the list,
                    // as Compose would by default.
                    let key: (Int) -> String = {
                        let index = itemCollector.value.remapIndex($0, from: offset)
                        return keys == nil ? "range-position:\(startItemIndex + offset + index)" : keys!.key(at: index)
                    }
                    items(count: count, key: key) { index in
                        let keyValue = key(index) // Key closure already remaps index
                        let index = itemCollector.value.remapIndex(index, from: offset)
                        let textInputFocused = remember { mutableStateOf(false) }
                        let suppressTextInputAnimation = remember { mutableStateOf(false) }
                        updateTextInputAnimationSuppression(textInputFocused, suppressTextInputAnimation)
                        let content = factory(index + range.start, itemContext)
                        itemCollector.value.recordEmptyItem(startItemIndex + offset + index, isEmpty: content.isSwiftUIEmptyView)
                        let renderable = rowContent(content, isLast: itemCollector.value.isLastInSection(startItemIndex + offset + index), styling: styling)
                        Self.RenderItemAnimation(
                            cornerRadius: styling.cornerRadius,
                            forceUnanimatedItems: forceUnanimatedItems,
                            isDragging: reorderableState.draggingItemKey == keyValue,
                            isFirstInSection: styling.hasInsetRows && itemCollector.value.isFirstInSection(startItemIndex + offset + index),
                            isLastInSection: styling.hasInsetRows && itemCollector.value.isLastInSection(startItemIndex + offset + index),
                            suppressAnimation: suppressTextInputAnimation,
                            animatedModifier: { rearmingItems.value ? Modifier.animateItem(fadeInSpec: nil, fadeOutSpec: nil) : Modifier.animateItem(fadeOutSpec: nil) }
                        ) { itemModifier, decorationModifier in
                            RenderCollapsible(expansions: expansions, modifier: itemModifier) { rowModifier in
                                EnvironmentValues.shared.setValues {
                                    $0.set_listItemTextInputFocused(textInputFocused)
                                    return ComposeResult.ok
                                } in: {
                                    RenderEditableItem(content: renderable, level: level, context: itemContext, modifier: rowModifier, decorationModifier: decorationModifier, styling: styling, key: keyValue, index: index, onDelete: onDelete, onMove: onMove, reorderableState: reorderableState, activeSwipeKey: activeSwipeKey)
                                }
                            }
                        }
                    }
                },
                objectItems: { objects, keys, offset, onDelete, onMove, level, factory in
                    let expansions = enclosingExpansions(itemCollector.value.sectionDepth)
                    let key: (Int) -> String = { keys.key(at: itemCollector.value.remapIndex($0, from: offset)) }
                    items(count: objects.count, key: key) { index in
                        let keyValue = key(index) // Key closure already remaps index
                        let index = itemCollector.value.remapIndex(index, from: offset)
                        let textInputFocused = remember { mutableStateOf(false) }
                        let suppressTextInputAnimation = remember { mutableStateOf(false) }
                        updateTextInputAnimationSuppression(textInputFocused, suppressTextInputAnimation)
                        let content = factory(objects[index], itemContext)
                        itemCollector.value.recordEmptyItem(startItemIndex + offset + index, isEmpty: content.isSwiftUIEmptyView)
                        let renderable = rowContent(content, isLast: itemCollector.value.isLastInSection(startItemIndex + offset + index), styling: styling)
                        Self.RenderItemAnimation(
                            cornerRadius: styling.cornerRadius,
                            forceUnanimatedItems: forceUnanimatedItems,
                            isDragging: reorderableState.draggingItemKey == keyValue,
                            isFirstInSection: styling.hasInsetRows && itemCollector.value.isFirstInSection(startItemIndex + offset + index),
                            isLastInSection: styling.hasInsetRows && itemCollector.value.isLastInSection(startItemIndex + offset + index),
                            suppressAnimation: suppressTextInputAnimation,
                            animatedModifier: { rearmingItems.value ? Modifier.animateItem(fadeInSpec: nil, fadeOutSpec: nil) : Modifier.animateItem(fadeOutSpec: nil) }
                        ) { itemModifier, decorationModifier in
                            RenderCollapsible(expansions: expansions, modifier: itemModifier) { rowModifier in
                                EnvironmentValues.shared.setValues {
                                    $0.set_listItemTextInputFocused(textInputFocused)
                                    return ComposeResult.ok
                                } in: {
                                    RenderEditableItem(content: renderable, level: level, context: itemContext, modifier: rowModifier, decorationModifier: decorationModifier, styling: styling, key: keyValue, index: index, onDelete: onDelete, onMove: onMove, reorderableState: reorderableState, activeSwipeKey: activeSwipeKey)
                                }
                            }
                        }
                    }
                },
                objectBindingItems: { objectsBinding, keys, offset, editActions, onDelete, onMove, level, factory in
                    let expansions = enclosingExpansions(itemCollector.value.sectionDepth)
                    let key: (Int) -> String = { keys.key(at: itemCollector.value.remapIndex($0, from: offset)) }
                    items(count: objectsBinding.wrappedValue.count, key: key) { index in
                        let keyValue = key(index) // Key closure already remaps index
                        let index = itemCollector.value.remapIndex(index, from: offset)
                        let textInputFocused = remember { mutableStateOf(false) }
                        let suppressTextInputAnimation = remember { mutableStateOf(false) }
                        updateTextInputAnimationSuppression(textInputFocused, suppressTextInputAnimation)
                        let content = factory(objectsBinding, index, itemContext)
                        itemCollector.value.recordEmptyItem(startItemIndex + offset + index, isEmpty: content.isSwiftUIEmptyView)
                        let renderable = rowContent(content, isLast: itemCollector.value.isLastInSection(startItemIndex + offset + index), styling: styling)
                        Self.RenderItemAnimation(
                            cornerRadius: styling.cornerRadius,
                            forceUnanimatedItems: forceUnanimatedItems,
                            isDragging: reorderableState.draggingItemKey == keyValue,
                            isFirstInSection: styling.hasInsetRows && itemCollector.value.isFirstInSection(startItemIndex + offset + index),
                            isLastInSection: styling.hasInsetRows && itemCollector.value.isLastInSection(startItemIndex + offset + index),
                            suppressAnimation: suppressTextInputAnimation,
                            animatedModifier: { rearmingItems.value ? Modifier.animateItem(fadeInSpec: nil, fadeOutSpec: nil) : Modifier.animateItem(fadeOutSpec: nil) }
                        ) { itemModifier, decorationModifier in
                            RenderCollapsible(expansions: expansions, modifier: itemModifier) { rowModifier in
                                EnvironmentValues.shared.setValues {
                                    $0.set_listItemTextInputFocused(textInputFocused)
                                    return ComposeResult.ok
                                } in: {
                                    RenderEditableItem(content: renderable, level: level, context: itemContext, modifier: rowModifier, decorationModifier: decorationModifier, styling: styling, objectsBinding: objectsBinding, key: keyValue, index: index, editActions: editActions, onDelete: onDelete, onMove: onMove, reorderableState: reorderableState, activeSwipeKey: activeSwipeKey)
                                }
                            }
                        }
                    }
                },
                sectionHeader: { content, sectionKey, binding in
                    // A Section(isExpanded:) binding collapses its section in any style. As on iOS, only sidebar headers
                    // toggle their section, so a sidebar section needs a header to collapse without a binding.
                    // TODO: iOS shows no chevron on a sidebar Section without isExpanded that follows a Section(isExpanded:),
                    // so that section does not collapse there. Here it still shows the chevron and collapses.
                    let hasToggle = styling.style == .sidebar && content.size > 0
                    let sectionExpansion = (binding != nil || hasToggle) ? ListSectionExpansion(key: sectionKey, binding: binding, collapsedKeys: collapsedSectionKeys) : nil
                    let headerExpansion = hasToggle ? sectionExpansion : nil
                    // The header collapses with any enclosing section. The section is not entered until after its header.
                    let depth = itemCollector.value.sectionDepth
                    let ancestorExpansions = enclosingExpansions(depth)
                    while sectionExpansions.count > depth {
                        sectionExpansions.removeLast()
                    }
                    while sectionExpansions.count < depth {
                        sectionExpansions.append(nil)
                    }
                    sectionExpansions.append(sectionExpansion)
                    let headerRenderables = content.size == 0 ? listOf(EmptyView()) : content
                    let firstRenderable = (renderables.firstOrNull() as? LazySectionHeader)?.content.firstOrNull()
                    let isTop = firstRenderable === headerRenderables.firstOrNull()
                    var renderedCount = 0
                    for renderableIndex in 0..<headerRenderables.size {
                        let renderable = headerRenderables[renderableIndex]
                        if styling.style == .plain {
                            stickyHeader(contentType: PlainSectionHeader) { index in
                                // Keep the header above rows even when RenderCollapsible wraps it in AnimatedVisibility.
                                let pinned = Modifier.zIndex(Float(0.5)).pinBelowBar(list: listState, index: index, expansion: arguments.scrollPadding, expandedTop: arguments.expandedTop, bar: topBar)
                                RenderCollapsible(expansions: ancestorExpansions, modifier: pinned) { headerModifier in
                                    RenderSectionHeader(content: renderable, context: itemContext, modifier: headerModifier, styling: styling, isTop: isTop, expansion: headerExpansion)
                                }
                            }
                        } else {
                            if !isTop && renderableIndex == 0 {
                                // Keep the inter-section gap as its own lazy item so Compose can place it independently
                                // from the header content. Rendering it inside RenderSectionHeader makes the chrome jump.
                                item(key: "section-\(sectionKey)-top-gap") {
                                    let itemModifier: Modifier
                                    if itemCollector.value.hasActiveMove || forceUnanimatedItems.value {
                                        itemModifier = Modifier
                                    } else {
                                        itemModifier = (rearmingItems.value ? Modifier.animateItem(fadeInSpec: nil, fadeOutSpec: nil) : Modifier.animateItem(fadeOutSpec: nil))
                                    }
                                    RenderCollapsible(expansions: ancestorExpansions, modifier: itemModifier) { gapModifier in
                                        RenderFooter(styling: styling, modifier: gapModifier, safeAreaHeight: 0.dp, hasBottomSection: true)
                                    }
                                }
                                renderedCount = renderedCount + 1
                            }

                            item(key: "section-\(sectionKey)-header-\(renderableIndex)") {
                                let itemModifier: Modifier
                                if itemCollector.value.hasActiveMove || forceUnanimatedItems.value {
                                    itemModifier = Modifier
                                } else {
                                    itemModifier = (rearmingItems.value ? Modifier.animateItem(fadeInSpec: nil, fadeOutSpec: nil) : Modifier.animateItem(fadeOutSpec: nil))
                                }
                                RenderCollapsible(expansions: ancestorExpansions, modifier: itemModifier) { headerModifier in
                                    RenderSectionHeader(content: renderable, context: itemContext, modifier: headerModifier.zIndex(Float(-0.5)), styling: styling, isTop: isTop, expansion: headerExpansion)
                                }
                            }
                        }
                        renderedCount = renderedCount + 1
                    }
                    return renderedCount
                },
                sectionFooter: { content, sectionKey, _ in
                    // The section is left after its footer, so the footer collapses with its own section too
                    let expansions = enclosingExpansions(itemCollector.value.sectionDepth)
                    let footerRenderables = content.size == 0 ? listOf(EmptyView()) : content
                    var renderedCount = 0
                    for renderableIndex in 0..<footerRenderables.size {
                        let renderable = footerRenderables[renderableIndex]
                        item(key: "section-\(sectionKey)-footer-\(renderableIndex)") {
                            let itemModifier: Modifier
                            if itemCollector.value.hasActiveMove || forceUnanimatedItems.value {
                                itemModifier = Modifier
                            } else {
                                itemModifier = (rearmingItems.value ? Modifier.animateItem(fadeInSpec: nil, fadeOutSpec: nil) : Modifier.animateItem(fadeOutSpec: nil))
                            }
                            RenderCollapsible(expansions: expansions, modifier: itemModifier) { footerModifier in
                                RenderSectionFooter(content: renderable, context: itemContext, modifier: footerModifier, styling: styling)
                            }
                        }
                        renderedCount = renderedCount + 1
                    }
                    return renderedCount
                },
                keepsCollapsedSections: true // Collapsed rows stay in the list with zero height
            )

            if isSearchable {
                item {
                    RenderSearchField(state: searchableState!, context: context, styling: styling, safeAreaHeight: arguments.headerSafeAreaHeight.value)
                }
            }
            if hasHeader {
                item {
                    RenderHeader(styling: styling, safeAreaHeight: isSearchable ? 0.dp : arguments.headerSafeAreaHeight.value)
                }
            }
            for renderable in renderables {
                if let factory = renderable as? LazyItemFactory, factory.shouldProduceLazyItems() {
                    factory.produceLazyItems(collector: itemCollector.value, modifiers: listOf(), level: 0)
                } else {
                    itemCollector.value.item(renderable, 0)
                }
            }

            // Keep the transaction decision for this item layout through follow-up recompositions.
            // A frame-marker expiry must not interrupt or restart an existing placement animation.
            let currentItemKeys = itemCollector.value.layoutIDs
            if currentItemKeys != listAnimationState.itemKeys {
                itemCollector.value.resetEmptyItems()
                forceUnanimatedItems.value = isUnanimatedUpdate
                rearmingItems.value = false
                listAnimationState.itemKeys = currentItemKeys
            }

            let hasBottomSection = itemCollector.value.endsWithSectionFooter
            if hasFooter {
                item(key: "list-footer") {
                    let itemModifier: Modifier
                    if itemCollector.value.hasActiveMove || forceUnanimatedItems.value {
                        itemModifier = Modifier
                    } else {
                        itemModifier = Modifier.animateItem(fadeInSpec: nil, fadeOutSpec: nil)
                    }
                    RenderFooter(styling: styling, modifier: itemModifier, safeAreaHeight: arguments.footerSafeAreaHeight.value, hasBottomSection: hasBottomSection)
                }
            }
        }
        }
    }

    // Grouped lists always have a header and footer. Read their heights here and in
    // those items so status bar expansion can skip the rest of the list.
    @Composable private func UpdateContentInsets(_ driver: LazyScrollDriver, arguments: ListArguments) {
        // The header and footer reserve the space beneath any bars: views scrolled to align within it, and geometry
        // reports it as the content insets
        let insets = EdgeInsets(top: Double(arguments.headerSafeAreaHeight.value.value), leading: 0.0, bottom: Double(arguments.footerSafeAreaHeight.value.value), trailing: 0.0)
        SideEffect { driver.contentInsets.value = insets }
    }

    /// Contribute bottom bar preferences while we're adjacent to the bottom of the safe area.
    ///
    /// Adjacency can flip and flip back as the safe area changes, e.g. for each frame of the keyboard animating in. Read it
    /// only here, so that this does not recompose the list and re-evaluate its content.
    @Composable private func ContributeBottomBarPreferences(isBottomAdjacent: androidx.compose.runtime.State<Bool>, isSystemBackground: Bool, listState: LazyListState, context: ComposeContext) {
        if isBottomAdjacent.value {
            PreferenceValues.shared.contribute(context: context, key: ToolbarPreferenceKey.self, value: ToolbarPreferences(isSystemBackground: isSystemBackground, scrollableState: listState, for: [ToolbarPlacement.bottomBar]))
            PreferenceValues.shared.contribute(context: context, key: TabBarPreferenceKey.self, value: ToolbarBarPreferences(isSystemBackground: isSystemBackground, scrollableState: listState))
        }
    }

    /// Isolates placement-state changes from the construction of a row's content.
    ///
    /// - Parameters:
    ///   - cornerRadius: The radius of the section’s outer corners.
    ///   - forceUnanimatedItems: Whether the current update suppresses placement animations.
    ///   - isDragging: Whether the row is currently being dragged.
    ///   - isFirstInSection: Clips the first row's top corners together with its background.
    ///   - isLastInSection: Clips the final row's bottom corners together with its background.
    ///   - suppressAnimation: Whether the row's focused text input suppresses animations.
    ///   - animatedModifier: Read rearmingItems here so reattaching the animation doesn't rerun the row factory.
    ///   - content: Renders the existing row with placement and decoration modifiers.
    @Composable static func RenderItemAnimation(
        cornerRadius: CGFloat,
        forceUnanimatedItems: MutableState<Bool>,
        isDragging: Bool = false,
        isFirstInSection: Bool,
        isLastInSection: Bool,
        suppressAnimation: MutableState<Bool>,
        animatedModifier: () -> Modifier,
        content: @Composable (Modifier, Modifier) -> Void
    ) {
        let animate = !forceUnanimatedItems.value && !suppressAnimation.value
        let modifier = animate ? animatedModifier() : Modifier
        let topRadius = animateDpAsState(targetValue: isFirstInSection ? cornerRadius.dp : 0.dp, animationSpec: animate ? spring() : snap()).value
        let bottomRadius = animateDpAsState(targetValue: isLastInSection ? cornerRadius.dp : 0.dp, animationSpec: animate ? spring() : snap()).value
        let dragProgress = animateFloatAsState(targetValue: isDragging ? Float(1) : Float(0), animationSpec: tween(durationMillis: 200)).value
        let dragTopRadius = topRadius * (Float(1) - dragProgress)
        let dragBottomRadius = bottomRadius * (Float(1) - dragProgress)
        let decorationModifier = topRadius > 0.dp || bottomRadius > 0.dp ? Modifier.clip(RoundedCornerShape(topStart: dragTopRadius, topEnd: dragTopRadius, bottomStart: dragBottomRadius, bottomEnd: dragBottomRadius)) : Modifier
        content(modifier, decorationModifier)
    }

    /// Keeps a layout's animation decision stable through follow-up recompositions.
    final class ListAnimationState {
        var itemKeys: [AnyHashable?] = []
    }

    private static let horizontalInset = 16.0
    private static let verticalInset = 16.0
    private static let minimumItemHeight = 32.0
    private static let horizontalItemInset = 16.0
    private static let verticalItemInset = 8.0
    private static let levelInset = 24.0
    
    /// Seconds of velocity-based projection used when picking the snap anchor.
    private static let swipeVelocityProjectionSeconds: Float = Float(0.15)
    /// Fraction of the row width past which a full swipe fires the destructive action.
    private static let swipeFullSwipeFraction: Float = Float(0.65)
    /// Cap on the gray scrim alpha applied to the foreground during a swipe.
    private static let swipeScrimMaxAlpha: Float = Float(0.18)
    /// Minimum width for a single reveal button; grows to fit longer labels.
    private static let swipeButtonMinWidth: Dp = 80.dp

    /// The padding and minimum height of a row's content. `insets` replaces the default insets.
    static func contentModifier(level: Int, insets: EdgeInsets? = nil) -> Modifier {
        let top = insets?.top ?? verticalItemInset
        let bottom = insets?.bottom ?? verticalItemInset
        let leading = insets?.leading ?? horizontalItemInset
        let trailing = insets?.trailing ?? horizontalItemInset
        // The minimum applies to the whole row, as on iOS, so shrinking the insets does not shrink the row
        let minimumContentHeight = max(0.0, minimumItemHeight + verticalItemInset * 2 - top - bottom)
        return Modifier.padding(start: (leading + level * levelInset).dp, end: trailing.dp, top: top.dp, bottom: bottom.dp).fillMaxWidth().requiredHeightIn(min: minimumContentHeight.dp)
    }

    @Composable static func RenderSeparator(level: Int) {
        androidx.compose.material3.Divider(modifier: Modifier.padding(start: (horizontalItemInset + level * levelInset).dp).fillMaxWidth(), color: Color.separator.colorImpl())
    }

    @Composable static func RenderItemContent(item: Renderable, context: ComposeContext, modifier: Modifier) {
        let badgeModifier = BadgeModifier.combined(for: item)
        let badge = badgeModifier.badge
        let (isListItem, listItemAction) = item.shouldRenderListItem(context: context)
        if isListItem {
            let actionModifier: Modifier
            if let listItemAction {
                let isDisabled = !EnvironmentValues.shared.isEnabled || item.forEachModifier { ($0 as? DisabledModifier)?.disabled == true ? true : nil } == true
                actionModifier = Modifier.clickable(onClick: listItemAction, enabled: !isDisabled, role: androidx.compose.ui.semantics.Role.Button)
            } else {
                actionModifier = Modifier
            }
            if let badge {
                Row(modifier: actionModifier.then(modifier), horizontalArrangement: Arrangement.SpaceBetween, verticalAlignment: androidx.compose.ui.Alignment.CenterVertically) {
                    Box(modifier: Modifier.weight(Float(1.0)), contentAlignment: androidx.compose.ui.Alignment.CenterStart) {
                        item.RenderListItem(context: context, modifiers: listOf())
                    }
                    RenderBadge(badge: badge, prominence: badgeModifier.prominence ?? .standard, context: context)
                }
            } else {
                Box(modifier: actionModifier.then(modifier), contentAlignment: androidx.compose.ui.Alignment.CenterStart) {
                    item.RenderListItem(context: context, modifiers: listOf())
                }
            }
        } else {
            if let badge {
                Row(modifier: modifier, horizontalArrangement: Arrangement.SpaceBetween, verticalAlignment: androidx.compose.ui.Alignment.CenterVertically) {
                    Box(modifier: Modifier.weight(Float(1.0)), contentAlignment: androidx.compose.ui.Alignment.CenterStart) {
                        item.Render(context: context)
                    }
                    RenderBadge(badge: badge, prominence: badgeModifier.prominence ?? .standard, context: context)
                }
            } else {
                Box(modifier: modifier, contentAlignment: androidx.compose.ui.Alignment.CenterStart) {
                    item.Render(context: context)
                }
            }
        }
    }

    @Composable private static func RenderBadge(badge: Text, prominence: BadgeProminence, context: ComposeContext) {
        let badgeColor: androidx.compose.ui.graphics.Color
        switch prominence {
        case .increased:
            badgeColor = Color.red.colorImpl()
        case .decreased:
            badgeColor = Color.secondary.colorImpl()
        default:
            badgeColor = Color.secondary.colorImpl()
        }
        EnvironmentValues.shared.setValues {
            $0.set_foregroundStyle(Color(colorImpl: { badgeColor }))
            return ComposeResult.ok
        } in: {
            badge.Compose(context: context)
        }
    }

    /// Hide the final divider on the row itself instead of moving a footer mask over other rows.
    private func rowContent(_ content: Renderable, isLast: Bool, styling: ListStyling) -> Renderable {
        let hideSeparator = styling.style != .plain && isLast && ListItemModifier.combined(for: content).separator != .visible
        return ModifiedContent(content: content.asView(), modifier: ListItemModifier(separator: hideSeparator ? .hidden : nil))
    }

    @Composable private func RenderItem(content: Renderable, level: Int, context: ComposeContext, modifier: Modifier = Modifier, styling: ListStyling, isItem: Bool = true) {
        guard !content.isSwiftUIEmptyView else {
            return
        }

        let itemRenderable = itemTransformer?(content) ?? content
        let listItemModifier = ListItemModifier.combined(for: itemRenderable)
        let rowBackground = listItemModifier.background
        var itemModifier: Modifier = Modifier
        if rowBackground == nil {
            itemModifier = itemModifier.background(BackgroundColor(styling: styling, isItem: isItem))
        }

        // The given modifiers include elevation shadow for dragging, etc that need to go before the others
        let containerContext = context.content(modifier: modifier.then(itemModifier).then(context.modifier))
        let contentContext = context.content()
        let rowInsets = listItemModifier.insets
        let contentModifier = Self.contentModifier(level: level, insets: rowInsets)
        let renderContainer: @Composable (ComposeContext) -> Void = { context in
            let hasSeparator = listItemModifier.separator != Visibility.hidden
            let separatorColor = Color.separator.colorImpl()
            let separatorBounds = remember { mutableStateOf(IntRect.Zero) }
            let hasSeparatorGuides = remember { mutableStateOf(false) }
            let separatorModifier = hasSeparator ? Modifier.drawBehind {
                let bounds = separatorBounds.value
                drawRect(color: separatorColor, topLeft: Offset(Float(bounds.left), Float(bounds.top)), size: Size(Float(bounds.width), Float(bounds.height)))
            } : Modifier
            Layout(modifier: context.modifier.then(separatorModifier), content: {
                let placement = EnvironmentValues.shared._placement
                EnvironmentValues.shared.setValues {
                    $0.set_placement(placement.union(ViewPlacement.listItem))
                    $0.set_listRowHasSeparatorGuides(hasSeparatorGuides)
                    return ComposeResult.ok
                } in: {
                    Self.RenderItemContent(item: itemRenderable, context: contentContext, modifier: contentModifier)
                }
            }) { measurables, constraints in
                let separatorHeight = hasSeparator ? 1.dp.roundToPx() : 0
                let maxHeight = constraints.hasBoundedHeight ? max(0, constraints.maxHeight - separatorHeight) : Constraints.Infinity
                let row = measurables[0].measure(constraints.copy(minHeight: 0, maxHeight: maxHeight))
                return layout(width: row.width, height: max(constraints.minHeight, row.height + separatorHeight)) {
                    row.placeRelative(0, 0)
                    guard hasSeparator else {
                        return
                    }
                    // Read the guides only once the row is placed. Reading alignment lines while measuring lays out the
                    // row's content before the row itself is placed, which can crash Compose when a lazy list measures
                    // rows during scrolling ("LayoutNode N not found in RectList")
                    let isRtl = layoutDirection == androidx.compose.ui.unit.LayoutDirection.Rtl
                    // By default the separator starts at the row content's leading edge, like iOS
                    let inset = ((rowInsets?.leading ?? Self.horizontalItemInset) + level * Self.levelInset).dp.roundToPx()
                    // Only ask rows that set a guide. Once asked, Compose collects the lines of all of the row's content every
                    // time it places the row, and crashes if a part of the content changed and isn't measured yet ("Asking for
                    // measurement result of unmeasured layout modifier")
                    let hasGuides = hasSeparatorGuides.value
                    let leadingGuide = hasGuides ? row[ListRowSeparatorAlignment.line(guide: .listRowSeparatorLeading, isRtl: isRtl)] : AlignmentLine.Unspecified
                    let trailingGuide = hasGuides ? row[ListRowSeparatorAlignment.line(guide: .listRowSeparatorTrailing, isRtl: isRtl)] : AlignmentLine.Unspecified
                    let leading = leadingGuide == AlignmentLine.Unspecified ? (isRtl ? row.width - inset : inset) : leadingGuide
                    let trailingInset = styling.hasInsetRows ? Self.horizontalItemInset.dp.roundToPx() : 0
                    let trailing = trailingGuide == AlignmentLine.Unspecified ? (isRtl ? trailingInset : row.width - trailingInset) : trailingGuide
                    let left = max(0, min(row.width, isRtl ? trailing : leading))
                    let right = max(left, min(row.width, isRtl ? leading : trailing))
                    separatorBounds.value = IntRect(left, row.height, right, row.height + separatorHeight)
                }
            }
        }

        if let rowBackground {
            // The background fills the whole row, including its insets and separator, and is clipped with the section's corners
            TargetViewLayout(context: containerContext, isOverlay: false, alignment: Alignment.center, target: renderContainer, dependent: {
                rowBackground.Compose(context: $0)
            })
        } else {
            renderContainer(containerContext)
        }
    }

    @Composable private func RenderEditableItem(content: Renderable, level: Int, context: ComposeContext, modifier: Modifier, decorationModifier: Modifier, styling: ListStyling, objectsBinding: Binding<RandomAccessCollection<Any>>? = nil, key: String, index: Int, editActions: EditActions = [], onDelete: ((IndexSet) -> Void)?, onMove: ((IndexSet, Int) -> Void)?, reorderableState: ReorderableLazyListState, activeSwipeKey: MutableState<String?>) {
        guard !content.isSwiftUIEmptyView else {
            return
        }
        let editActionsModifier = EditActionsModifier.combined(for: content)
        let swipeConfigs = SwipeActionsModifier.combined(for: content)
        let leadingSwipe = swipeConfigs.leading
        let trailingSwipe = swipeConfigs.trailing
        let hasUserSwipe = leadingSwipe != nil || trailingSwipe != nil
        let isDeleteEnabled = (editActions.contains(.delete) || onDelete != nil) && editActionsModifier.isDeleteDisabled != true
        let hasMoveAction = editActions.contains(.move) || onMove != nil
        let isMoveEnabled = hasMoveAction && editActionsModifier.isMoveDisabled != true
        guard isDeleteEnabled || hasMoveAction || hasUserSwipe else {
            RenderItem(content: content, level: level, context: context, modifier: modifier.then(decorationModifier), styling: styling)
            return
        }

        /* Build the inner swipe + content composable. User-provided .swipeActions
           wins over the implicit onDelete trash. If neither swipe path applies
           we just render the row (caller still handles reorder wrapping). */
        let itemContent: @Composable (Modifier) -> Void
        if hasUserSwipe {
            /* Mirror iOS: a destructive button's full-swipe both fires the
               user's action AND removes the row from the underlying data, so
               the row visibly disappears via LazyColumn's animateItem. We pass
               an `onDestructiveDelete` closure to RenderSwipeableItem; it is
               only invoked when (a) the destructive full-swipe fires AND
               (b) the List has either an onDelete handler or a deletable
               objectsBinding to remove from. */
            let canAutoDelete = isDeleteEnabled
            let onDestructiveDelete: (() -> Void)? = canAutoDelete ? {
                if let onDelete {
                    withAnimation { onDelete(IndexSet(integer: index)) }
                } else if let objectsBinding, objectsBinding.wrappedValue.count > index {
                    withAnimation { (objectsBinding.wrappedValue as? RangeReplaceableCollection<Any>)?.remove(at: index) }
                }
            } : nil
            itemContent = { rowModifier in
                RenderSwipeableItem(content: content, level: level, context: context, modifier: rowModifier, styling: styling, leadingConfig: leadingSwipe, trailingConfig: trailingSwipe, rowKey: key, activeSwipeKey: activeSwipeKey, onDestructiveDelete: onDestructiveDelete)
            }
        } else if isDeleteEnabled {
            let rememberedOnDelete = rememberUpdatedState({
                if let onDelete {
                    withAnimation { onDelete(IndexSet(integer: index)) }
                } else if let objectsBinding, objectsBinding.wrappedValue.count > index {
                    withAnimation { (objectsBinding.wrappedValue as? RangeReplaceableCollection<Any>)?.remove(at: index) }
                }
            })
            let positionalThreshold = SwipeToDismissBoxDefaults.positionalThreshold
            /* Delete once the swipe settles dismissed, then reset the row: a row keyed by position stays composed to
               show the next item. Not saveable, so restoring a dismissed row can't delete it again. */
            let dismissState = remember { SwipeToDismissBoxState(SwipeToDismissBoxValue.Settled, positionalThreshold) }
            LaunchedEffect(dismissState.settledValue) {
                if dismissState.settledValue == SwipeToDismissBoxValue.EndToStart {
                    rememberedOnDelete.value()
                    dismissState.snapTo(SwipeToDismissBoxValue.Settled)
                }
            }

            itemContent = {
                SwipeToDismissBox(state: dismissState, enableDismissFromEndToStart: true, enableDismissFromStartToEnd: false, modifier: $0, backgroundContent: {
                    /* Red background composed only while the row is dragged: under a translucent row it
                       would show a trash button at rest that a tap cannot reach. Icon only if the trash
                       vector resolves — force-unwrapping inside a LazyColumn item would crash measurement. */
                    if dismissState.dismissDirection != SwipeToDismissBoxValue.Settled {
                        Box(modifier: Modifier.background(androidx.compose.ui.graphics.Color.Red).fillMaxSize(), contentAlignment: androidx.compose.ui.Alignment.CenterEnd) {
                            if let trashVector = Image.composeImageVector(named: "trash") {
                                Icon(imageVector: trashVector, contentDescription: "Delete", modifier = Modifier.padding(end: 24.dp), tint: androidx.compose.ui.graphics.Color.White)
                            }
                        }
                    }
                }, content: {
                    RenderItem(content: content, level: level, context: context, styling: styling)
                })
            }
        } else {
            itemContent = { rowModifier in
                RenderItem(content: content, level: level, context: context, modifier: rowModifier, styling: styling)
            }
        }

        // Keep the row's composition mounted when moveDisabled changes with edit mode.
        // Only the gesture changes; remembered child state (including image painters) survives.
        if hasMoveAction {
            RenderReorderableItem(reorderableState: reorderableState, key: key, modifier: modifier, decorationModifier: decorationModifier, isMoveEnabled: isMoveEnabled, content: itemContent)
        } else {
            itemContent(modifier.then(decorationModifier))
        }
    }

    /// Render a row wrapped in a horizontal-drag swipe container that reveals
    /// user-provided action Buttons on the leading and/or trailing edge.
    /// The foreground row determines the cell's height; reveal buttons match it
    /// via `Modifier.matchParentSize()` so we never propagate unbounded height
    /// constraints up into the surrounding LazyColumn.
    @Composable private func RenderSwipeableItem(content: Renderable, level: Int, context: ComposeContext, modifier: Modifier, styling: ListStyling, leadingConfig: SwipeActionsConfig?, trailingConfig: SwipeActionsConfig?, rowKey: String, activeSwipeKey: MutableState<String?>, onDestructiveDelete: (() -> Void)? = nil) {
        let coroutineScope = rememberCoroutineScope()

        /* Extract Buttons and per-button .tint(_:) values from each edge's
           rendered content. .tint() is implemented as an env modifier with
           affectsEvaluate=false, so it wraps the Button via ModifiedContent
           but doesn't appear in the EnvironmentValues during Evaluate. We
           walk each renderable's modifier chain, run any EnvironmentModifier
           actions in a scoped env, and capture the resulting _tint. The
           innermost matching modifier wins (matches SwiftUI). */
        let trailingRenderables = trailingConfig?.content.Evaluate(context: context, options: 0) ?? listOf()
        let leadingRenderables = leadingConfig?.content.Evaluate(context: context, options: 0) ?? listOf()
        let trailingTintMap: kotlin.collections.MutableMap<Button, Color> = mutableMapOf()
        let leadingTintMap: kotlin.collections.MutableMap<Button, Color> = mutableMapOf()
        let trailingButtonsRawMutable: kotlin.collections.MutableList<Button> = mutableListOf()
        for renderable in trailingRenderables {
            if let button = renderable.strip() as? Button {
                trailingButtonsRawMutable.add(button)
                if let tint = ExtractEnvironmentTint(from: renderable) {
                    trailingTintMap[button] = tint
                }
            }
        }
        let leadingButtonsRawMutable: kotlin.collections.MutableList<Button> = mutableListOf()
        for renderable in leadingRenderables {
            if let button = renderable.strip() as? Button {
                leadingButtonsRawMutable.add(button)
                if let tint = ExtractEnvironmentTint(from: renderable) {
                    leadingTintMap[button] = tint
                }
            }
        }
        let trailingButtonsRaw: kotlin.collections.List<Button> = trailingButtonsRawMutable
        let leadingButtonsRaw: kotlin.collections.List<Button> = leadingButtonsRawMutable
        /* iOS displays trailing swipe actions in the opposite visual order from
           their declaration so the first declared action sits on the swipe edge.
           Leading actions keep declaration order. iOS also reorders .destructive
           Buttons to the swipe-from edge regardless of declaration order. For
           trailing swipes that means pinned to the right (last in the Row laid
           out with Arrangement.End); for leading, pinned to the left (first with
           Arrangement.Start). The destructive button also becomes the full-swipe
           target. */
        let trailingDestructive = trailingButtonsRaw.firstOrNull { $0.role == ButtonRole.destructive }
        let trailingNonDestructive = trailingButtonsRaw.filter { $0.role != ButtonRole.destructive }
        let trailingButtons: kotlin.collections.List<Button>
        if let trailingDestructive {
            trailingButtons = (trailingNonDestructive.reversed() + listOf(trailingDestructive))
        } else {
            trailingButtons = trailingButtonsRaw.reversed()
        }
        let leadingDestructive = leadingButtonsRaw.firstOrNull { $0.role == ButtonRole.destructive }
        let leadingNonDestructive = leadingButtonsRaw.filter { $0.role != ButtonRole.destructive }
        let leadingButtons: kotlin.collections.List<Button>
        if let leadingDestructive {
            leadingButtons = (listOf(leadingDestructive) + leadingNonDestructive)
        } else {
            leadingButtons = leadingButtonsRaw
        }
        /* The full-swipe gesture should fire the destructive action when one
           exists, otherwise the edge-most action. */
        let trailingFullSwipeTarget = trailingDestructive ?? trailingButtons.lastOrNull()
        let leadingFullSwipeTarget = leadingDestructive ?? leadingButtons.firstOrNull()
        let allowsTrailingFullSwipe = trailingConfig?.allowsFullSwipe == true && trailingButtons.size > 0
        let allowsLeadingFullSwipe = leadingConfig?.allowsFullSwipe == true && leadingButtons.size > 0

        /* Measured buttons-row width per edge drives the open-anchor distance.
           swipeButtonMinWidth is the floor. */
        let minButtonWidthDp = swipeButtonMinWidth
        let density = LocalDensity.current
        let minButtonWidthPx = with(density) { minButtonWidthDp.toPx() }

        /* AnchoredDraggableState owns the horizontal offset and runs both the
           live drag and the snap-back animation. Anchors are populated below
           via updateAnchors once the row width has been measured; until then
           the state has only the .closed anchor at 0f so it behaves as a
           no-op draggable. */
        let velocityThresholdPx = with(density) { 125.dp.toPx() }
        let anchoredState = remember {
            AnchoredDraggableState<SwipeAnchor>(
                initialValue: SwipeAnchor.closed,
                positionalThreshold: { distance in distance * Float(0.5) },
                velocityThreshold: { velocityThresholdPx },
                snapAnimationSpec: tween(durationMillis: 300),
                decayAnimationSpec: exponentialDecay<Float>()
            )
        }
        let interactionSource = remember { MutableInteractionSource() }
        let isDragging = interactionSource.collectIsDraggedAsState()
        let haptic = LocalHapticFeedback.current
        let rowWidthPxState = remember { mutableFloatStateOf(Float(0)) }
        /* Natural (content-sized) buttons-row width per edge, captured via
           onSizeChanged when the reveal is in natural-layout mode. Defaults
           to count × minButtonWidth until the first measurement lands. */
        let trailingNaturalState = remember { mutableFloatStateOf(Float(0)) }
        let leadingNaturalState = remember { mutableFloatStateOf(Float(0)) }

        /* When a *different* row's swipe opens, animate this row closed.
           Matches iOS list behavior of one open swipe at a time. */
        let currentlyOpen = activeSwipeKey.value
        LaunchedEffect(currentlyOpen) {
            if currentlyOpen != rowKey && anchoredState.currentValue != SwipeAnchor.closed {
                anchoredState.animateTo(SwipeAnchor.closed)
            }
        }

        /* Sync activeSwipeKey from this row's currentValue: when the user
           commits to an open anchor we register ourselves so siblings close;
           when we settle back to closed we clear the key. */
        LaunchedEffect(anchoredState.currentValue) {
            let cur = anchoredState.currentValue
            if cur == SwipeAnchor.closed {
                if activeSwipeKey.value == rowKey {
                    activeSwipeKey.value = nil
                }
            } else if cur != SwipeAnchor.trailingFull && cur != SwipeAnchor.leadingFull {
                activeSwipeKey.value = rowKey
            }
        }

        Box(modifier: modifier.onSizeChanged { rowWidthPxState.value = Float($0.width) }.clipToBounds()) {
            let rowWidthPx = rowWidthPxState.value
            /* Natural buttons-row width is the measured content width (each
               button sized to its label), captured below in natural-layout
               mode. Before the first measurement lands the fallback is
               count × minButtonWidth so the open anchor is never zero on
               frame zero. */
            let trailingNaturalFallback = Float(trailingButtons.size) * minButtonWidthPx
            let leadingNaturalFallback = Float(leadingButtons.size) * minButtonWidthPx
            let trailingNaturalPx = trailingNaturalState.value > Float(0) ? trailingNaturalState.value : trailingNaturalFallback
            let leadingNaturalPx = leadingNaturalState.value > Float(0) ? leadingNaturalState.value : leadingNaturalFallback
            let trailingOpenPx = -trailingNaturalPx
            let leadingOpenPx = leadingNaturalPx

            /* Current revealed width per edge (positive). When the user drags
               further than the natural buttons-row width, the reveal area
               stretches: the row's width follows the foreground so the
               buttons grow to track the row edge instead of leaving a gap. */
            let rawOffset = anchoredState.offset
            let curOffset: Float = rawOffset.isNaN() ? Float(0) : rawOffset
            let revealedTrailingPx = curOffset < Float(0) ? -curOffset : Float(0)
            let revealedLeadingPx = curOffset > Float(0) ? curOffset : Float(0)

            /* Past the full-swipe trigger, the destructive (or otherwise
               edge-most) action takes over and expands to fill the entire
               revealed width while the other actions shrink to zero. The
               transition is animated to smooth out the moment of takeover. */
            let trailingFullSwipeActive = allowsTrailingFullSwipe && revealedTrailingPx > rowWidthPx * swipeFullSwipeFraction
            let leadingFullSwipeActive = allowsLeadingFullSwipe && revealedLeadingPx > rowWidthPx * swipeFullSwipeFraction
            LaunchedEffect(trailingFullSwipeActive, leadingFullSwipeActive) {
                if isDragging.value {
                    haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                }
            }
            let trailingFullSwipeAnim = animateFloatAsState(targetValue: trailingFullSwipeActive ? Float(1) : Float(0)).value
            let leadingFullSwipeAnim = animateFloatAsState(targetValue: leadingFullSwipeActive ? Float(1) : Float(0)).value

            /* Reveal area sits beneath the row content. Buttons are sized to
               share the row's current revealed (stretched) width. The primary
               action (destructive if present, else the edge-most) absorbs all
               additional width during full-swipe takeover; other buttons
               proportionally shrink to zero. Only compose the revealed edge:
               building hidden labels and symbols for every closed row stalls
               scrolling. Until its first measurement, the edge uses the
               count-based natural-width fallback above. */
            let leadingUseStretch = leadingButtons.size > 0 && (revealedLeadingPx > leadingNaturalPx + Float(1) || leadingFullSwipeAnim > Float(0))
            let trailingUseStretch = trailingButtons.size > 0 && (revealedTrailingPx > trailingNaturalPx + Float(1) || trailingFullSwipeAnim > Float(0))
            let leadingCount = Float(leadingButtons.size)
            let trailingCount = Float(trailingButtons.size)

            if leadingButtons.size > 0 && curOffset > Float(0) {
                Box(modifier: Modifier.matchParentSize(), contentAlignment: androidx.compose.ui.Alignment.CenterStart) {
                    if leadingUseStretch {
                        let rowWidthDp = with(density) { max(revealedLeadingPx, leadingNaturalPx).toDp() }
                        Row(modifier: Modifier.fillMaxHeight().width(rowWidthDp)) {
                            for button in leadingButtons {
                                let isPrimary = button === leadingFullSwipeTarget
                                let primaryWeight = Float(1) + (leadingCount - Float(1)) * leadingFullSwipeAnim
                                let otherWeight = Float(1) - leadingFullSwipeAnim
                                let weight = isPrimary ? primaryWeight : otherWeight
                                if weight <= Float(0.01) {
                                    continue
                                }
                                Box(modifier: Modifier.weight(weight).fillMaxHeight()) {
                                    RenderSwipeRevealButton(button: button, sizeModifier: Modifier.fillMaxSize(), context: context, tintOverride: leadingTintMap[button], onTap: {
                                        button.action()
                                        if button.role == ButtonRole.destructive, let onDestructiveDelete {
                                            onDestructiveDelete()
                                        }
                                        coroutineScope.launch {
                                            anchoredState.animateTo(SwipeAnchor.closed)
                                        }
                                    })
                                }
                            }
                        }
                    } else {
                        Row(modifier: Modifier.fillMaxHeight().wrapContentWidth().onSizeChanged { leadingNaturalState.value = Float($0.width) }) {
                            for button in leadingButtons {
                                RenderSwipeRevealButton(button: button, sizeModifier: Modifier.fillMaxHeight().widthIn(min: minButtonWidthDp), context: context, tintOverride: leadingTintMap[button], onTap: {
                                    button.action()
                                    if button.role == ButtonRole.destructive, let onDestructiveDelete {
                                        onDestructiveDelete()
                                    }
                                    coroutineScope.launch {
                                        anchoredState.animateTo(SwipeAnchor.closed)
                                    }
                                })
                            }
                        }
                    }
                }
            }
            if trailingButtons.size > 0 && curOffset < Float(0) {
                Box(modifier: Modifier.matchParentSize(), contentAlignment: androidx.compose.ui.Alignment.CenterEnd) {
                    if trailingUseStretch {
                        let rowWidthDp = with(density) { max(revealedTrailingPx, trailingNaturalPx).toDp() }
                        Row(modifier: Modifier.fillMaxHeight().width(rowWidthDp)) {
                            for button in trailingButtons {
                                let isPrimary = button === trailingFullSwipeTarget
                                let primaryWeight = Float(1) + (trailingCount - Float(1)) * trailingFullSwipeAnim
                                let otherWeight = Float(1) - trailingFullSwipeAnim
                                let weight = isPrimary ? primaryWeight : otherWeight
                                if weight <= Float(0.01) {
                                    continue
                                }
                                Box(modifier: Modifier.weight(weight).fillMaxHeight()) {
                                    RenderSwipeRevealButton(button: button, sizeModifier: Modifier.fillMaxSize(), context: context, tintOverride: trailingTintMap[button], onTap: {
                                        button.action()
                                        if button.role == ButtonRole.destructive, let onDestructiveDelete {
                                            onDestructiveDelete()
                                        }
                                        coroutineScope.launch {
                                            anchoredState.animateTo(SwipeAnchor.closed)
                                        }
                                    })
                                }
                            }
                        }
                    } else {
                        Row(modifier: Modifier.fillMaxHeight().wrapContentWidth().onSizeChanged { trailingNaturalState.value = Float($0.width) }) {
                            for button in trailingButtons {
                                RenderSwipeRevealButton(button: button, sizeModifier: Modifier.fillMaxHeight().widthIn(min: minButtonWidthDp), context: context, tintOverride: trailingTintMap[button], onTap: {
                                    button.action()
                                    if button.role == ButtonRole.destructive, let onDestructiveDelete {
                                        onDestructiveDelete()
                                    }
                                    coroutineScope.launch {
                                        anchoredState.animateTo(SwipeAnchor.closed)
                                    }
                                })
                            }
                        }
                    }
                }
            }

            /*
             Foreground row content sizes itself naturally (no fillMaxSize)
             so the parent Box adopts its height and the LazyColumn item is
             measurable.
             On release, project the current position forward by the gesture's
             velocity and snap to whichever anchor (closed / leading-open /
             trailing-open / full-swipe) the projected position is closest to.
             This guarantees the row always lands on a defined state — never
             stops mid-track — and naturally handles reversing direction:
             dragging back from open toward closed projects past closed and
             snaps shut, even if the finger lifted while still partially open.
             Full-swipe checks ACTUAL drag distance, not the projected position,
             so a fast flick alone can't trigger the destructive action.
             */

            /* Anchor refresh: rebuilt whenever the measured sizes or
               allowsXxxFullSwipe flags change. Anchors are defined via
               Compose's DraggableAnchors DSL inside a SKIP INSERT block
               because Skip's transpiler doesn't model Kotlin lambdas with
               receiver-type extensions like `T.at(Float)`. */
            LaunchedEffect(rowWidthPx, trailingNaturalPx, leadingNaturalPx, allowsTrailingFullSwipe, allowsLeadingFullSwipe, trailingButtons.size, leadingButtons.size) {
                let hasTrailing = trailingButtons.size > 0
                let hasLeading = leadingButtons.size > 0
                let trailingOpenPos = -trailingNaturalPx
                let leadingOpenPos = leadingNaturalPx
                let trailingFullPos = -rowWidthPx
                let leadingFullPos = rowWidthPx
                // SKIP INSERT: val newAnchors = androidx.compose.foundation.gestures.DraggableAnchors<skip.ui.SwipeAnchor> {
                // SKIP INSERT:     skip.ui.SwipeAnchor.closed at 0f
                // SKIP INSERT:     if (hasTrailing) skip.ui.SwipeAnchor.trailingOpen at trailingOpenPos
                // SKIP INSERT:     if (allowsTrailingFullSwipe) skip.ui.SwipeAnchor.trailingFull at trailingFullPos
                // SKIP INSERT:     if (hasLeading) skip.ui.SwipeAnchor.leadingOpen at leadingOpenPos
                // SKIP INSERT:     if (allowsLeadingFullSwipe) skip.ui.SwipeAnchor.leadingFull at leadingFullPos
                // SKIP INSERT: }
                // SKIP INSERT: anchoredState.updateAnchors(newAnchors)
            }
            Box(modifier: Modifier
                .fillMaxWidth()
                .offset {
                    let o = anchoredState.offset
                    IntOffset(o.isNaN() ? 0 : o.toInt(), 0)
                }
                .draggable(
                    state: rememberDraggableState { delta in
                        _ = anchoredState.dispatchRawDelta(delta)
                    },
                    orientation: Orientation.Horizontal,
                    reverseDirection: LocalLayoutDirection.current == LayoutDirection.Rtl,
                    interactionSource: interactionSource,
                    startDragImmediately: anchoredState.isAnimationRunning,
                    onDragStarted: { _ in
                        anchoredState.anchoredDrag(dragPriority: MutatePriority.UserInput) { _ in }
                        activeSwipeKey.value = rowKey
                    },
                    onDragStopped: { velocity in
                        let offset = anchoredState.offset
                        let trailingFull = allowsTrailingFullSwipe && -offset > rowWidthPxState.value * swipeFullSwipeFraction
                        let leadingFull = allowsLeadingFullSwipe && offset > rowWidthPxState.value * swipeFullSwipeFraction
                        if trailingFull || leadingFull {
                            let button = trailingFull ? trailingFullSwipeTarget : leadingFullSwipeTarget
                            if button?.role == ButtonRole.destructive && onDestructiveDelete != nil {
                                anchoredState.animateTo(trailingFull ? SwipeAnchor.trailingFull : SwipeAnchor.leadingFull)
                            }
                            button?.action?()
                            if button?.role == ButtonRole.destructive, let onDestructiveDelete {
                                onDestructiveDelete()
                            }
                            anchoredState.animateTo(SwipeAnchor.closed)
                        } else {
                            let projectedOffset = offset + velocity * swipeVelocityProjectionSeconds
                            let target: SwipeAnchor
                            if offset > Float(0) && projectedOffset > leadingOpenPx * Float(0.5) && leadingButtons.size > 0 {
                                target = SwipeAnchor.leadingOpen
                            } else if offset < Float(0) && projectedOffset < trailingOpenPx * Float(0.5) && trailingButtons.size > 0 {
                                target = SwipeAnchor.trailingOpen
                            } else {
                                target = SwipeAnchor.closed
                            }
                            anchoredState.animateTo(target)
                        }
                        if anchoredState.currentValue == SwipeAnchor.closed && activeSwipeKey.value == rowKey {
                            activeSwipeKey.value = nil
                        }
                    }
                )
            ) {
                RenderItem(content: content, level: level, context: context, styling: styling)
                /* Subtle scrim that intensifies with swipe progress so the row
                   visually recedes as actions appear.*/
                let rawScrimOffset = anchoredState.offset
                let scrimOffset: Float = rawScrimOffset.isNaN() ? Float(0) : rawScrimOffset
                let curAbs = scrimOffset < Float(0) ? -scrimOffset : scrimOffset
                let openMag: Float
                if scrimOffset < Float(0) {
                    openMag = -trailingOpenPx
                } else if scrimOffset > Float(0) {
                    openMag = leadingOpenPx
                } else {
                    openMag = Float(1) // unused; progress stays 0
                }
                let progressRaw = openMag > Float(0) ? curAbs / openMag : Float(0)
                let progress: Float = progressRaw > Float(1) ? Float(1) : progressRaw
                if progress > Float(0) {
                    let scrimAlpha = progress * swipeScrimMaxAlpha
                    Box(modifier: Modifier.matchParentSize().background(androidx.compose.ui.graphics.Color.LightGray.copy(alpha: scrimAlpha)))
                }
            }
        }
    }

    /// Walk the renderable's ModifiedContent chain, run any
    /// EnvironmentModifier action in a scoped EnvironmentValues, and
    /// return whatever ._tint it sets. We walk manually (instead of
    /// forEachModifier) because the action is @Composable and so is
    /// setValuesWithReturn — both must be invoked from a @Composable
    /// scope, which forEachModifier's plain callback isn't. Outermost
    /// modifier processed first so the innermost wins (matches SwiftUI).
    @Composable private func ExtractEnvironmentTint(from renderable: Renderable) -> Color? {
        var captured: Color? = nil
        var current: Renderable? = renderable
        while let mod = current as? ModifiedContent {
            if let envMod = mod.modifier as? EnvironmentModifier, let action = envMod.action {
                let scoped: Color? = EnvironmentValues.shared.setValuesWithReturn(action) {
                    return EnvironmentValues.shared._tint
                }
                if scoped != nil {
                    captured = scoped
                }
            }
            current = mod.renderable
        }
        return captured
    }

    /// Render a single action button inside the swipe reveal area.
    /// Sizing is supplied by the caller: in natural mode this is
    /// widthIn(min:).fillMaxHeight() so the button hugs its label; in
    /// stretch mode it's fillMaxSize() inside a weighted Box so the button
    /// expands with the row. Padding around the label keeps icon/text from
    /// touching the cell edges.
    @Composable private func RenderSwipeRevealButton(button: Button, sizeModifier: Modifier, context: ComposeContext, tintOverride: Color? = nil, onTap: () -> Void) {
        let backgroundColor: androidx.compose.ui.graphics.Color
        let contentColor: androidx.compose.ui.graphics.Color
        if button.role == ButtonRole.destructive {
            /* Match the red used by the implicit onDelete SwipeToDismissBox so
               destructive actions look the same whether triggered via .onDelete
               or an explicit .swipeActions { Button(role: .destructive) }. */
            backgroundColor = androidx.compose.ui.graphics.Color.Red
            contentColor = androidx.compose.ui.graphics.Color.White
        } else {
            /* Per-button .tint(_:) wins over the surrounding env tint. */
            let tint = (tintOverride ?? EnvironmentValues.shared._tint)?.colorImpl()
            if let tint {
                backgroundColor = tint
                contentColor = androidx.compose.ui.graphics.Color.White
            } else {
                backgroundColor = MaterialTheme.colorScheme.secondaryContainer
                contentColor = MaterialTheme.colorScheme.onSecondaryContainer
            }
        }
        /* Render the user's label view (Text, Image, Label, or any custom
           composition). clipToBounds on the button means the label can
           safely use Modifier.width(IntrinsicSize.Max) — Text stays on one
           line at its intrinsic width and any overflow is clipped instead
           of wrapping mid-animation when full-swipe takeover squeezes a
           non-primary button's width below the natural content width. */
        Row(modifier: sizeModifier
            .clipToBounds()
            .background(backgroundColor)
            .clickable(onClick: onTap)
            .padding(horizontal: 12.dp, vertical: 8.dp),
            horizontalArrangement: Arrangement.Center,
            verticalAlignment: androidx.compose.ui.Alignment.CenterVertically) {
            let contentSwiftColor = Color(colorImpl: { contentColor })
            EnvironmentValues.shared.setValues({
                $0.set_foregroundStyle(contentSwiftColor)
                return ComposeResult.ok
            }) {
                /* Apply the font via the .font() View modifier which routes
                   through environment(\.font, ...). Setting the font property
                   on EnvironmentValues directly isn't exposed as a Kotlin
                   setter by Skip's transpilation. */
                /* requiredWidth(IntrinsicSize.Max) overrides parent's max
                   width constraint so Text always lays out at its one-line
                   intrinsic width. An extra 8dp horizontal pad gives a tiny
                   measurement headroom so subpixel rounding can't trigger
                   a one-line→two-line→one-line flicker during the
                   takeover animation. The button Row's clipToBounds
                   clips the resulting overflow visually. */
                button.label.font(Font.footnote).Compose(context: context.content(modifier: Modifier.requiredWidth(IntrinsicSize.Max).padding(horizontal: 4.dp)))
            }
        }
    }

    @Composable private func RenderReorderableItem(reorderableState: ReorderableLazyListState, key: String, modifier: Modifier, decorationModifier: Modifier, isMoveEnabled: Bool, content: @Composable (Modifier) -> Void) {
        ReorderableItem(state: reorderableState, key: key, defaultDraggingModifier: modifier) { dragging in
            var itemModifier: Modifier = Modifier
            if isMoveEnabled {
                itemModifier = itemModifier.detectReorderAfterLongPress(reorderableState)
            }
            let elevation = animateDpAsState(targetValue: dragging ? 8.dp : 0.dp, animationSpec: tween(durationMillis: 200))
            content(itemModifier.shadow(elevation.value).then(decorationModifier))
        }
    }

    /// - Parameter expansion: Makes the header toggle its section with a chevron, or nil if the header does not toggle.
    @Composable private func RenderSectionHeader(content: Renderable, context: ComposeContext, modifier: Modifier = Modifier, styling: ListStyling, isTop: Bool, expansion: ListSectionExpansion? = nil) {
        let backgroundColor = BackgroundColor(styling: styling, isItem: false)
        let containerModifier = modifier.fillMaxWidth()
            .heightIn(min: styling.style == .plain ? 0.dp : Self.verticalItemInset.dp)
            .background(styling.style == .plain ? backgroundColor : androidx.compose.ui.graphics.Color.Transparent)
            .then(context.modifier)
        var contentModifier = Modifier.fillMaxWidth()
        if isTop && styling.style != .plain {
            contentModifier = contentModifier.padding(start: Self.horizontalItemInset.dp, top: 0.dp, end: Self.horizontalItemInset.dp, bottom: Self.verticalItemInset.dp)
        } else {
            contentModifier = contentModifier.padding(horizontal: Self.horizontalItemInset.dp, vertical: Self.verticalItemInset.dp)
        }
        Box(modifier: containerModifier, contentAlignment: androidx.compose.ui.Alignment.BottomCenter) {
            Column(modifier: Modifier.fillMaxWidth()) {
                EnvironmentValues.shared.setValues {
                    $0.set_listSectionHeaderStyle(styling.style)
                    return ComposeResult.ok
                } in: {
                    if let expansion {
                        RenderCollapsibleSectionHeader(content: content, context: context, modifier: contentModifier, expansion: expansion)
                    } else {
                        content.Render(context: context.content(modifier: contentModifier))
                    }
                }
            }
        }
    }

    /// Render a header that toggles its section, with a trailing chevron that turns down while expanded, as on iOS.
    @Composable private func RenderCollapsibleSectionHeader(content: Renderable, context: ComposeContext, modifier: Modifier, expansion: ListSectionExpansion) {
        let contentContext = context.content()
        let rotationAngle = Float(expansion.isExpanded ? 90 : 0).asAnimatable(context: contentContext)
        let isRTL = LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl
        let tint = (EnvironmentValues.shared._tint ?? Color.accentColor).colorImpl()
        let toggleModifier = Modifier.clickable(role: Role.Button) {
            withAnimation { expansion.toggle() }
        }
        Row(modifier: toggleModifier.then(modifier), verticalAlignment: androidx.compose.ui.Alignment.CenterVertically) {
            Box(modifier: Modifier.padding(end: 8.dp).weight(Float(1.0))) {
                content.Render(context: contentContext)
            }
            Icon(modifier = Modifier.rotate(rotationAngle.value), imageVector: isRTL ? Icons.Outlined.KeyboardArrowLeft : Icons.Outlined.KeyboardArrowRight, contentDescription: nil, tint: tint)
        }
    }

    /// Render section content that collapses when any of its enclosing sections collapses.
    ///
    /// Collapsed rows stay in the lazy list with no height, so item indices, scrolling to an ID, and moves are unaffected.
    /// - Parameters:
    ///   - expansions: The expansions of the enclosing collapsible sections. Empty if the content never collapses.
    ///   - modifier: The lazy item's placement modifier, which must stay on the item's root layout.
    @Composable private func RenderCollapsible(expansions: [ListSectionExpansion], modifier: Modifier, content: @Composable (Modifier) -> Void) {
        guard !expansions.isEmpty else {
            content(modifier)
            return
        }
        var isExpanded = true
        for expansion in expansions {
            // Read every expansion so the content observes each enclosing section
            isExpanded = expansion.isExpanded && isExpanded
        }
        // Expand and collapse only within an animation, as on iOS
        let isAnimated = Animation.current(isAnimating: false) != nil
        AnimatedVisibility(visible: isExpanded, modifier: modifier, enter: isAnimated ? expandVertically() : EnterTransition.None, exit: isAnimated ? shrinkVertically() : ExitTransition.None) {
            content(Modifier)
        }
    }

    @Composable private func RenderSectionFooter(content: Renderable, context: ComposeContext, modifier: Modifier = Modifier, styling: ListStyling) {
        if styling.style == .plain {
            let footerContent: Renderable
            if let lazySectionFooter = content as? LazySectionFooter, !lazySectionFooter.content.any({ !$0.isSwiftUIEmptyView }) {
                // Replace an empty footer with an empty view for RenderItem handling
                footerContent = EmptyView()
            } else {
                footerContent = content
            }
            RenderItem(content: footerContent, level: 0, context: context, modifier: modifier, styling: styling, isItem: false)
        } else {
            let containerModifier = modifier.heightIn(min: Self.verticalItemInset.dp)
                .zIndex(Float(-0.5))
                .then(context.modifier)
            let contentModifier = Modifier.fillMaxWidth().padding(horizontal: Self.horizontalItemInset.dp, vertical: Self.verticalItemInset.dp)
            Box(modifier: containerModifier, contentAlignment: androidx.compose.ui.Alignment.TopCenter) {
                Column(modifier: Modifier.fillMaxWidth().heightIn(min: 1.dp)) {
                    EnvironmentValues.shared.setValues {
                        $0.set_listSectionFooterStyle(styling.style)
                        return ComposeResult.ok
                    } in: {
                        content.Render(context: context.content(modifier: contentModifier))
                    }
                }
            }
        }
    }

    /// - Warning: Only call for non-.plain styles or with a positive safe area height. This is distinct from having this function detect
    /// .plain and zero-height and return without rendering. That causes .plain style lists to have a weird rubber banding effect on overscroll.
    @Composable private func RenderHeader(styling: ListStyling, safeAreaHeight: Dp) {
        var height = safeAreaHeight
        if styling.style != .plain {
            height += Self.verticalInset.dp
        }
        let backgroundColor = BackgroundColor(styling: styling, isItem: false)
        let modifier = Modifier.fillMaxWidth()
            .height(height)
            .zIndex(styling.style == .plain ? Float(0.5) : Float(-1.0))
            .background(backgroundColor)
        Box(modifier: modifier)
    }

    /// - Warning: Only call for non-.plain styles or with a positive safe area height. This is distinct from having this function detect
    /// .plain and zero-height and return without rendering. That causes .plain style lists to have a weird rubber banding effect on overscroll.
    @Composable private func RenderFooter(styling: ListStyling, modifier: Modifier = Modifier, safeAreaHeight: Dp, hasBottomSection: Bool) {
        var height = safeAreaHeight
        if styling.style != .plain {
            height += Self.verticalInset.dp
        }
        let backgroundColor = BackgroundColor(styling: styling, isItem: false)
        // Grouped rows clip their own corners. This spacer must not paint over
        // section content while its placement animates to the new list height.
        let containerModifier = modifier.fillMaxWidth()
            .height(height)
            .zIndex(hasBottomSection ? Float(-0.5) : Float(0.5))
            .background(styling.style == .plain ? backgroundColor : androidx.compose.ui.graphics.Color.Transparent)
        Box(modifier: containerModifier)
    }

    @Composable private func RenderSearchField(state: SearchableState, context: ComposeContext, styling: ListStyling, safeAreaHeight: Dp) {
        // Inset styles already pad the whole list horizontally, and non-plain styles follow the field with a header spacer
        let horizontalPadding = styling.hasInsetRows ? 0.0 : Self.horizontalInset
        let bottomPadding = styling.style == .plain ? Self.verticalInset : 0.0
        let modifier = Modifier.background(BackgroundColor(styling: styling, isItem: false))
            .padding(start: horizontalPadding.dp, top: Self.verticalInset.dp + safeAreaHeight, end: horizontalPadding.dp, bottom: bottomPadding.dp)
            .fillMaxWidth()
        SearchField(state: state, context: context.content(modifier: modifier))
    }

    /// The list's background color, or a row's background color when `isItem` is true.
    @Composable private func BackgroundColor(styling: ListStyling, isItem: Bool) -> androidx.compose.ui.graphics.Color {
        if !isItem && styling.backgroundVisibility == Visibility.hidden {
            return Color.clear.colorImpl()
        } else if isItem || styling.style == .plain || styling.style == .inset {
            return Color.background.colorImpl()
        } else {
            return Color.systemBarBackground.colorImpl()
        }
    }
    #else
    public var body: some View {
        stubView()
    }
    #endif
}

#if SKIP
// Kotlin does not support generic constructor parameters, so we have to model many List constructors as functions

//extension List {
//    public init<Data, RowContent>(_ data: Data, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable
//}
public func List<ObjectType>(_ data: any RandomAccessCollection<ObjectType>, @ViewBuilder rowContent: (ObjectType) -> any View) -> List {
    return List(identifier: { ($0 as! Identifiable<Hashable>).id }, objects: data as! RandomAccessCollection<Any>, objectContent: { rowContent($0 as! ObjectType) })
}

//extension List {
//    public init<Data, ID, RowContent>(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == ForEach<Data, ID, RowContent>, Data : RandomAccessCollection, ID : Hashable, RowContent : View
//}
public func List<ObjectType>(_ data: any RandomAccessCollection<ObjectType>, id: (ObjectType) -> AnyHashable?, @ViewBuilder rowContent: (ObjectType) -> any View) -> List where ObjectType: Any {
    return List(identifier: { id($0 as! ObjectType) }, objects: data as! RandomAccessCollection<Any>, objectContent: { rowContent($0 as! ObjectType) })
}
public func List(_ data: Range<Int>, id: ((Int) -> AnyHashable?)? = nil, @ViewBuilder rowContent: (Int) -> any View) -> List {
    return List(identifier: id == nil ? nil : { id!($0 as! Int) }, indexRange: data, indexedContent: rowContent)
}

//extension List {
//  public init<Data, RowContent>(_ data: Binding<Data>, editActions: EditActions /* <Data> */, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<IndexedIdentifierCollection<Data, Data.Element.ID>, Data.Element.ID, EditableCollectionContent<RowContent, Data>>, Data : MutableCollection, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable, Data.Index : Hashable
//}
public func List<Data, ObjectType>(_ data: Binding<Data>, editActions: EditActions = [], @ViewBuilder rowContent: (Binding<ObjectType>) -> any View) -> List where Data: RandomAccessCollection<ObjectType> {
    return List(identifier: { ($0 as! Identifiable<Hashable>).id }, objectsBinding: data as! Binding<RandomAccessCollection<Any>>, objectsBindingContent: { data, index in
        let binding = Binding<ObjectType>(get: { data.wrappedValue[index] as! ObjectType }, set: { (data.wrappedValue as! skip.lib.MutableCollection<ObjectType>)[index] = $0 })
        return rowContent(binding)
    }, editActions: editActions)
}

//extension List {
//  public init<Data, ID, RowContent>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, editActions: EditActions /* <Data> */, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<IndexedIdentifierCollection<Data, ID>, ID, EditableCollectionContent<RowContent, Data>>, Data : MutableCollection, Data : RandomAccessCollection, ID : Hashable, RowContent : View, Data.Index : Hashable
//}
public func List<Data, ObjectType>(_ data: Binding<Data>, id: (ObjectType) -> AnyHashable?, editActions: EditActions = [], @ViewBuilder rowContent: (Binding<ObjectType>) -> any View) -> List where Data: RandomAccessCollection<ObjectType> {
    return List(identifier: { id($0 as! ObjectType) }, objectsBinding: data as! Binding<RandomAccessCollection<Any>>, objectsBindingContent: { data, index in
        let binding = Binding<ObjectType>(get: { data.wrappedValue[index] as! ObjectType }, set: { (data.wrappedValue as! skip.lib.MutableCollection<ObjectType>)[index] = $0 })
        return rowContent(binding)
    }, editActions: editActions)
}
#endif

/// A list's appearance. `.automatic` and `.sidebar` render as `.insetGrouped`, which is the iOS default, and `.sidebar` sections collapse.
// SKIP INSERT: @Stable // Immutable, so Compose can skip row functions that take it
struct ListStyling: Equatable {
    let style: ListStyle
    let backgroundVisibility: Visibility
    let cornerRadius: CGFloat

    /// Whether rows are inset from the list's edges in rounded sections, rather than spanning the list.
    var hasInsetRows: Bool {
        return style != .plain && style != .grouped
    }
}

#if SKIP
/// How a collapsible list section expands: through its `Section(isExpanded:)` binding, or through the list's sidebar state.
struct ListSectionExpansion {
    let key: String
    let binding: Binding<Bool>?
    let collapsedKeys: MutableState<Set<String>>

    /// Reading this in a composable observes the section's expansion.
    var isExpanded: Bool {
        if let binding {
            return binding.wrappedValue
        }
        return !collapsedKeys.value.contains(key)
    }

    func toggle() {
        if let binding {
            binding.wrappedValue = !binding.wrappedValue
            return
        }
        var keys = collapsedKeys.value
        if keys.contains(key) {
            keys.remove(key)
        } else {
            keys.insert(key)
        }
        collapsedKeys.value = keys
    }
}

@Stable struct ListArguments: Equatable {
    let scrollPadding: androidx.compose.runtime.State<EdgeInsets>?
    let expandedTop: androidx.compose.runtime.State<Float>
    let headerSafeAreaHeight: androidx.compose.runtime.State<Dp>
    let footerSafeAreaHeight: androidx.compose.runtime.State<Dp>
    /// Whether the list is adjacent to the bottom of the safe area.
    let isBottomAdjacent: androidx.compose.runtime.State<Bool>
    let scrollEdgeEffects: ScrollEdgeEffects?
    let scrollEdgeEffectBars: Edge.Set
}
#endif

/// The behavior and appearance of a list.
///
/// Raw values match the `identifier` of each SkipSwiftUI list style, which bridges them.
public struct ListStyle: RawRepresentable, Equatable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// The platform default, which is `.insetGrouped`.
    public static let automatic = ListStyle(rawValue: 0) // For bridging

    /// An inset grouped list whose section headers collapse and expand their sections.
    public static let sidebar = ListStyle(rawValue: 1) // For bridging

    /// Rows inset from the list's edges in rounded sections, on the grouped background.
    public static let insetGrouped = ListStyle(rawValue: 2) // For bridging

    /// Full-width rows on the grouped background.
    public static let grouped = ListStyle(rawValue: 3) // For bridging

    /// Rows inset from the list's edges in rounded sections, on the plain background.
    public static let inset = ListStyle(rawValue: 4) // For bridging

    /// Full-width rows with pinned section headers.
    public static let plain = ListStyle(rawValue: 5) // For bridging
}

public enum ListItemTint {
    case fixed(Color)
    case preferred(Color)
    case monochrome
}

public enum ListSectionSpacing {
    case `default`
    case compact
    case custom(CGFloat)
}

extension View {
    // SKIP @bridge
    public func listRowBackground(_ view: (any View)?) -> any View {
        #if SKIP
        return ModifiedContent(content: self, modifier: ListItemModifier(background: view))
        #else
        return self
        #endif
    }
    
    public func listRowSeparator(_ visibility: Visibility, edges: VerticalEdge.Set = .all) -> some View {
        #if SKIP
        return ModifiedContent(content: self, modifier: ListItemModifier(separator: visibility))
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func listRowSeparator(bridgedVisibility: Int, bridgedEdges: Int) -> any View {
        return listRowSeparator(Visibility(rawValue: bridgedVisibility) ?? .automatic, edges: VerticalEdge.Set(rawValue: bridgedEdges))
    }

    @available(*, unavailable)
    public func listRowSeparatorTint(_ color: Color?, edges: VerticalEdge.Set = .all) -> some View {
        return self
    }

    @available(*, unavailable)
    public func listSectionIndexVisibility(_ visibility: Visibility) -> some View {
        return self
    }

    @available(*, unavailable)
    public func listSectionSeparator(_ visibility: Visibility, edges: VerticalEdge.Set = .all) -> some View {
        return self
    }

    @available(*, unavailable)
    public func listSectionSeparatorTint(_ color: Color?, edges: VerticalEdge.Set = .all) -> some View {
        return self
    }

    // SKIP @bridge
    public func listSectionCornerRadius(_ radius: CGFloat) -> any View {
        #if SKIP
        return environment(\._listSectionCornerRadius, max(0.0, radius), affectsEvaluate: false)
        #else
        return self
        #endif
    }

    public func listStyle(_ style: ListStyle) -> some View {
        #if SKIP
        return environment(\._listStyle, style, affectsEvaluate: false)
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func listStyle(bridgedStyle: Int) -> any View {
        return listStyle(ListStyle(rawValue: bridgedStyle))
    }

    // SKIP @bridge
    public func listItemTint(_ tint: Color?) -> any View {
        #if SKIP
        return environment(\._listItemTint, tint, affectsEvaluate: false)
        #else
        return self
        #endif
    }

    @available(*, unavailable)
    public func listItemTint(_ tint: ListItemTint?) -> some View {
        return self
    }

    /// Replaces the row's default insets. Pass `nil` to use the default insets.
    ///
    /// The row keeps its minimum height, so small insets do not shrink a short row.
    public func listRowInsets(_ insets: EdgeInsets?) -> some View {
        #if SKIP
        return ModifiedContent(content: self, modifier: ListItemModifier(insets: insets))
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func listRowInsets(bridgedTop: Double, bridgedLeading: Double, bridgedBottom: Double, bridgedTrailing: Double) -> any View {
        return listRowInsets(EdgeInsets(top: bridgedTop, leading: bridgedLeading, bottom: bridgedBottom, trailing: bridgedTrailing))
    }

    // SKIP @bridge
    public func listRowSpacing(_ spacing: CGFloat?) -> any View {
        #if SKIP
        return environment(\._listRowSpacing, spacing, affectsEvaluate: false)
        #else
        return self
        #endif
    }

    @available(*, unavailable)
    public func listSectionSpacing(_ spacing: ListSectionSpacing) -> some View {
        return self
    }

    @available(*, unavailable)
    public func listSectionSpacing(_ spacing: CGFloat) -> some View {
        return self
    }

}

#if SKIP
/// Carries a row's `listRowBackground`, `listRowSeparator`, and `listRowInsets` values. Immutable.
final class ListItemModifier: RenderModifier {
    let background: View?
    let separator: Visibility?
    let insets: EdgeInsets?

    init(background: View? = nil, separator: Visibility? = nil, insets: EdgeInsets? = nil) {
        self.background = background
        self.separator = separator
        self.insets = insets
        super.init()
    }

    /// Merges the row's list item modifiers. The outermost value of each property wins.
    static func combined(for renderable: Renderable) -> ListItemModifier {
        var background: View? = nil
        var separator: Visibility? = nil
        var insets: EdgeInsets? = nil
        renderable.forEachModifier {
            if let listItemModifier = $0 as? ListItemModifier {
                background = background ?? listItemModifier.background
                separator = separator ?? listItemModifier.separator
                insets = insets ?? listItemModifier.insets
            }
            return nil
        }
        return ListItemModifier(background: background, separator: separator, insets: insets)
    }
}
#endif

#if false
/*
@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
extension List {

    /// Creates a list that computes its rows on demand from an underlying
    /// collection of identifiable data, optionally allowing users to select
    /// multiple rows.
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, RowContent>(_ data: Data, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable { fatalError() }

    /// Creates a hierarchical list that computes its rows on demand from an
    /// underlying collection of identifiable data, optionally allowing users to
    /// select multiple rows.
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes an element
    ///     capable of having children that's currently childless, such as an
    ///     empty directory in a file system. On the other hand, if the property
    ///     at the key path is `nil`, then the outline group treats `data` as a
    ///     leaf in the tree, like a regular file in a file system.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(iOS 14.0, macOS 11.0, *)
//    @available(tvOS, unavailable)
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, RowContent>(_ data: Data, children: KeyPath<Data.Element, Data?>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable { fatalError() }

    /// Creates a list that identifies its rows based on a key path to the
    /// identifier of the underlying data, optionally allowing users to select
    /// multiple rows.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, ID, RowContent>(_ data: Data, id: KeyPath<Data.Element, ID>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == ForEach<Data, ID, RowContent>, Data : RandomAccessCollection, ID : Hashable, RowContent : View { fatalError() }

    /// Creates a hierarchical list that identifies its rows based on a key path
    /// to the identifier of the underlying data, optionally allowing users to
    /// select multiple rows.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(iOS 14.0, macOS 11.0, *)
//    @available(tvOS, unavailable)
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, ID, RowContent>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : RandomAccessCollection, ID : Hashable, RowContent : View { fatalError() }

    /// Creates a list that computes its views on demand over a constant range,
    /// optionally allowing users to select multiple rows.
    ///
    /// This instance only reads the initial value of `data` and doesn't need to
    /// identify views across updates. To compute views on demand over a dynamic
    /// range, use ``List/init(_:id:selection:rowContent:)-9a28m``.
    ///
    /// - Parameters:
    ///   - data: A constant range of data to populate the list.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<RowContent>(_ data: Range<Int>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Int) -> RowContent) where Content == ForEach<Range<Int>, Int, HStack<RowContent>>, RowContent : View { fatalError() }

    /// Creates a list that computes its rows on demand from an underlying
    /// collection of identifiable data, optionally allowing users to select a
    /// single row.
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS 10.0, *)
//    @MainActor public init<Data, RowContent>(_ data: Data, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable { fatalError() }

    /// Creates a hierarchical list that computes its rows on demand from an
    /// underlying collection of identifiable data, optionally allowing users to
    /// select a single row.
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(iOS 14.0, macOS 11.0, *)
//    @available(tvOS, unavailable)
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, RowContent>(_ data: Data, children: KeyPath<Data.Element, Data?>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable { fatalError() }

    /// Creates a list that identifies its rows based on a key path to the
    /// identifier of the underlying data, optionally allowing users to select a
    /// single row.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS 10.0, *)
//    @MainActor public init<Data, ID, RowContent>(_ data: Data, id: KeyPath<Data.Element, ID>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == ForEach<Data, ID, RowContent>, Data : RandomAccessCollection, ID : Hashable, RowContent : View { fatalError() }

    /// Creates a hierarchical list that identifies its rows based on a key path
    /// to the identifier of the underlying data, optionally allowing users to
    /// select a single row.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(iOS 14.0, macOS 11.0, *)
//    @available(tvOS, unavailable)
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, ID, RowContent>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : RandomAccessCollection, ID : Hashable, RowContent : View { fatalError() }

    /// Creates a list that computes its views on demand over a constant range,
    /// optionally allowing users to select a single row.
    ///
    /// This instance only reads the initial value of `data` and doesn't need to
    /// identify views across updates. To compute views on demand over a dynamic
    /// range, use ``List/init(_:id:selection:rowContent:)-2r2u9``.
    ///
    /// - Parameters:
    ///   - data: A constant range of data to populate the list.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<RowContent>(_ data: Range<Int>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Int) -> RowContent) where Content == ForEach<Range<Int>, Int, RowContent>, RowContent : View { fatalError() }
}

//@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
//extension List where SelectionValue == Never {
    /// Creates a hierarchical list that computes its rows on demand from an
    /// underlying collection of identifiable data.
    ///
    /// - Parameters:
    ///   - data: A collection of identifiable data for computing the list.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(iOS 14.0, macOS 11.0, *)
//    @available(tvOS, unavailable)
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, RowContent>(_ data: Data, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable { fatalError() }

    /// Creates a hierarchical list that identifies its rows based on a key path
    /// to the identifier of the underlying data.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(iOS 14.0, macOS 11.0, *)
//    @available(tvOS, unavailable)
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, ID, RowContent>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : RandomAccessCollection, ID : Hashable, RowContent : View { fatalError() }
//}

@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
extension List {

    /// Creates a list that computes its rows on demand from an underlying
    /// collection of identifiable data, optionally allowing users to select
    /// multiple rows.
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, RowContent>(_ data: Binding<Data>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<LazyMapSequence<Data.Indices, (Data.Index, Data.Element.ID)>, Data.Element.ID, RowContent>, Data : MutableCollection, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable, Data.Index : Hashable { fatalError() }

    /// Creates a list that identifies its rows based on a key path to the
    /// identifier of the underlying data, optionally allowing users to select
    /// multiple rows.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, ID, RowContent>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<LazyMapSequence<Data.Indices, (Data.Index, ID)>, ID, RowContent>, Data : MutableCollection, Data : RandomAccessCollection, ID : Hashable, RowContent : View, Data.Index : Hashable { fatalError() }

    /// Creates a list that computes its rows on demand from an underlying
    /// collection of identifiable data, optionally allowing users to select a
    /// single row.
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, RowContent>(_ data: Binding<Data>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<LazyMapSequence<Data.Indices, (Data.Index, Data.Element.ID)>, Data.Element.ID, RowContent>, Data : MutableCollection, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable, Data.Index : Hashable { fatalError() }

    /// Creates a list that identifies its rows based on a key path to the
    /// identifier of the underlying data, optionally allowing users to select a
    /// single row.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, ID, RowContent>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<LazyMapSequence<Data.Indices, (Data.Index, ID)>, ID, RowContent>, Data : MutableCollection, Data : RandomAccessCollection, ID : Hashable, RowContent : View, Data.Index : Hashable { fatalError() }
}

@available(iOS 15.0, macOS 12.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension List {

    /// Creates a hierarchical list that computes its rows on demand from a
    /// binding to an underlying collection of identifiable data, optionally
    /// allowing users to select multiple rows.
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes an element
    ///     capable of having children that's currently childless, such as an
    ///     empty directory in a file system. On the other hand, if the property
    ///     at the key path is `nil`, then the outline group treats `data` as a
    ///     leaf in the tree, like a regular file in a file system.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @MainActor public init<Data, RowContent>(_ data: Binding<Data>, children: WritableKeyPath<Data.Element, Data?>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == OutlineGroup<Binding<Data>, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : MutableCollection, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable { fatalError() }

    /// Creates a hierarchical list that identifies its rows based on a key path
    /// to the identifier of the underlying data, optionally allowing users to
    /// select multiple rows.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @MainActor public init<Data, ID, RowContent>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, children: WritableKeyPath<Data.Element, Data?>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == OutlineGroup<Binding<Data>, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : MutableCollection, Data : RandomAccessCollection, ID : Hashable, RowContent : View { fatalError() }

    /// Creates a hierarchical list that computes its rows on demand from a
    /// binding to an underlying collection of identifiable data, optionally
    /// allowing users to select a single row.
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @MainActor public init<Data, RowContent>(_ data: Binding<Data>, children: WritableKeyPath<Data.Element, Data?>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == OutlineGroup<Binding<Data>, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : MutableCollection, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable { fatalError() }

    /// Creates a hierarchical list that identifies its rows based on a key path
    /// to the identifier of the underlying data, optionally allowing users to
    /// select a single row.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @MainActor public init<Data, ID, RowContent>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, children: WritableKeyPath<Data.Element, Data?>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == OutlineGroup<Binding<Data>, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : MutableCollection, Data : RandomAccessCollection, ID : Hashable, RowContent : View { fatalError() }
}

//@available(iOS 15.0, macOS 12.0, *)
//@available(tvOS, unavailable)
//@available(watchOS, unavailable)
//extension List where SelectionValue == Never {

    /// Creates a hierarchical list that computes its rows on demand from a
    /// binding to an underlying collection of identifiable data.
    ///
    /// - Parameters:
    ///   - data: A collection of identifiable data for computing the list.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @MainActor public init<Data, RowContent>(_ data: Binding<Data>, children: WritableKeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == OutlineGroup<Binding<Data>, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : MutableCollection, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable { fatalError() }

    /// Creates a hierarchical list that identifies its rows based on a key path
    /// to the identifier of the underlying data.
    ///
    /// - Parameters:
    ///   - data: The data for populating the list.
    ///   - id: The key path to the data model's identifier.
    ///   - children: A key path to a property whose non-`nil` value gives the
    ///     children of `data`. A non-`nil` but empty value denotes a node capable
    ///     of having children that is currently childless, such as an empty
    ///     directory in a file system. On the other hand, if the property at the
    ///     key path is `nil`, then `data` is treated as a leaf node in the tree,
    ///     like a regular file in a file system.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @MainActor public init<Data, ID, RowContent>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, children: WritableKeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == OutlineGroup<Binding<Data>, ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data : MutableCollection, Data : RandomAccessCollection, ID : Hashable, RowContent : View { fatalError() }
//}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension List {

    /// Creates a list that computes its rows on demand from an underlying
    /// collection of identifiable, allows to edit the collection, and
    /// optionally allows users to select multiple rows.
    ///
    /// The following example creates a list to display a collection of favorite
    /// foods allowing the user to delete or move elements from the
    /// collection, and select multiple elements.
    ///
    ///     List(
    ///         $foods,
    ///         editActions: [.delete, .move],
    ///         selection: $selectedFoods
    ///     ) { $food in
    ///        HStack {
    ///            Text(food.name)
    ///            Toggle("Favorite", isOn: $food.isFavorite)
    ///        }
    ///     }
    ///
    /// Use ``View/deleteDisabled(_:)`` and ``View/moveDisabled(_:)``
    /// to disable respectively delete or move actions on a per-row basis.
    ///
    /// Explicit ``DynamicViewContent.onDelete(perform:)``,
    /// ``DynamicViewContent.onMove(perform:)``, or
    /// ``View.swipeActions(edge:allowsFullSwipe:content:)``
    /// modifiers will override any synthesized action
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing and to be edited by
    ///     the list.
    ///   - editActions: The edit actions that are synthesized on `data`.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, RowContent>(_ data: Binding<Data>, editActions: EditActions /* <Data> */, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<IndexedIdentifierCollection<Data, Data.Element.ID>, Data.Element.ID, EditableCollectionContent<RowContent, Data>>, Data : MutableCollection, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable, Data.Index : Hashable { fatalError() }

    /// Creates a list that computes its rows on demand from an underlying
    /// collection of identifiable, allows to edit the collection, and
    /// optionally allows users to select multiple rows.
    ///
    /// The following example creates a list to display a collection of favorite
    /// foods allowing the user to delete or move elements from the
    /// collection, and select multiple elements.
    ///
    ///     List(
    ///         $foods,
    ///         editActions: [.delete, .move],
    ///         selection: $selectedFoods
    ///     ) { $food in
    ///        HStack {
    ///            Text(food.name)
    ///            Toggle("Favorite", isOn: $food.isFavorite)
    ///        }
    ///     }
    ///
    /// Use ``View/deleteDisabled(_:)`` and ``View/moveDisabled(_:)``
    /// to disable respectively delete or move actions on a per-row basis.
    ///
    /// Explicit ``DynamicViewContent.onDelete(perform:)``,
    /// ``DynamicViewContent.onMove(perform:)``, or
    /// ``View.swipeActions(edge:allowsFullSwipe:content:)``
    /// modifiers will override any synthesized action
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing and to be edited by
    ///     the list.
    ///   - id: The key path to the data model's identifier.
    ///   - editActions: The edit actions that are synthesized on `data`.
    ///   - selection: A binding to a set that identifies selected rows.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, ID, RowContent>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, editActions: EditActions /* <Data> */, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<IndexedIdentifierCollection<Data, ID>, ID, EditableCollectionContent<RowContent, Data>>, Data : MutableCollection, Data : RandomAccessCollection, ID : Hashable, RowContent : View, Data.Index : Hashable { fatalError() }
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension List {

    /// Creates a list that computes its rows on demand from an underlying
    /// collection of identifiable data, allows to edit the collection, and
    /// optionally allowing users to select a single row.
    ///
    /// The following example creates a list to display a collection of favorite
    /// foods allowing the user to delete or move elements from the
    /// collection, and select a single elements.
    ///
    ///     List(
    ///         $foods,
    ///         editActions: [.delete, .move],
    ///         selection: $selectedFood
    ///     ) { $food in
    ///        HStack {
    ///            Text(food.name)
    ///            Toggle("Favorite", isOn: $food.isFavorite)
    ///        }
    ///     }
    ///
    /// Use ``View/deleteDisabled(_:)`` and ``View/moveDisabled(_:)``
    /// to disable respectively delete or move actions on a per-row basis.
    ///
    /// Explicit ``DynamicViewContent.onDelete(perform:)``,
    /// ``DynamicViewContent.onMove(perform:)``, or
    /// ``View.swipeActions(edge:allowsFullSwipe:content:)``
    /// modifiers will override any synthesized action
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - editActions: The edit actions that are synthesized on `data`.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, RowContent>(_ data: Binding<Data>, editActions: EditActions /* <Data> */, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<IndexedIdentifierCollection<Data, Data.Element.ID>, Data.Element.ID, EditableCollectionContent<RowContent, Data>>, Data : MutableCollection, Data : RandomAccessCollection, RowContent : View, Data.Element : Identifiable, Data.Index : Hashable { fatalError() }

    /// Creates a list that computes its rows on demand from an underlying
    /// collection of identifiable data, allows to edit the collection, and
    /// optionally allowing users to select a single row.
    ///
    /// The following example creates a list to display a collection of favorite
    /// foods allowing the user to delete or move elements from the
    /// collection, and select a single elements.
    ///
    ///     List(
    ///         $foods,
    ///         editActions: [.delete, .move],
    ///         selection: $selectedFood
    ///     ) { $food in
    ///        HStack {
    ///            Text(food.name)
    ///            Toggle("Favorite", isOn: $food.isFavorite)
    ///        }
    ///     }
    ///
    /// Use ``View/deleteDisabled(_:)`` and ``View/moveDisabled(_:)``
    /// to disable respectively delete or move actions on a per-row basis.
    ///
    /// Explicit ``DynamicViewContent.onDelete(perform:)``,
    /// ``DynamicViewContent.onMove(perform:)``, or
    /// ``View.swipeActions(edge:allowsFullSwipe:content:)``
    /// modifiers will override any synthesized action
    ///
    /// - Parameters:
    ///   - data: The identifiable data for computing the list.
    ///   - id: The key path to the data model's identifier.
    ///   - editActions: The edit actions that are synthesized on `data`.
    ///   - selection: A binding to a selected value.
    ///   - rowContent: A view builder that creates the view for a single row of
    ///     the list.
//    @available(watchOS, unavailable)
//    @MainActor public init<Data, ID, RowContent>(_ data: Binding<Data>, id: KeyPath<Data.Element, ID>, editActions: EditActions /* <Data> */, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent) where Content == ForEach<IndexedIdentifierCollection<Data, ID>, ID, EditableCollectionContent<RowContent, Data>>, Data : MutableCollection, Data : RandomAccessCollection, ID : Hashable, RowContent : View, Data.Index : Hashable { fatalError() }
}
 */
#endif
#endif
