// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
#if SKIP
import androidx.compose.foundation.gestures.FlingBehavior
import androidx.compose.foundation.gestures.ScrollableDefaults
import androidx.compose.foundation.gestures.snapping.SnapPosition
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyHorizontalGrid
import androidx.compose.foundation.lazy.grid.rememberLazyGridState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
#elseif canImport(CoreGraphics)
import struct CoreGraphics.CGFloat
#endif

// SKIP @bridge
public struct LazyHGrid: View, Renderable {
    let rows: [GridItem]
    let alignment: VerticalAlignment
    let spacing: CGFloat?
    let content: ComposeBuilder

    public init(rows: [GridItem], alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> any View) {
        self.rows = rows
        self.alignment = alignment
        self.spacing = spacing
        self.content = ComposeBuilder.from(content)
    }

    // SKIP @bridge
    public init(rows: [GridItem], alignmentKey: String, spacing: CGFloat?, bridgedPinnedViews: Int, bridgedContent: any View) {
        self.rows = rows
        self.alignment = VerticalAlignment(key: alignmentKey)
        self.spacing = spacing
        self.content = ComposeBuilder.from { bridgedContent }
        // Note: `bridgedPinnedViews` is ignored
    }

    #if SKIP
    @Composable override func Render(context: ComposeContext) {
        let isShared = EnvironmentValues.shared.isLazyContentShared(vertical: false)
        if !isShared {
            PreferenceValues.shared.contribute(context: context, key: BuiltinScrollAxisSetPreferenceKey.self, value: Axis.Set.horizontal)
        }
        let handoff = isShared ? nil : EnvironmentValues.shared.lazyScrollHandoff(vertical: false)
        // A matching ScrollView can bound this container during the first measure pass.
        guard isShared || handoff?.scrollsHorizontal == true || !EnvironmentValues.shared._scrollAxes.contains(Axis.Set.horizontal) else {
            return
        }

        let (gridCells, cellAlignment, verticalSpacing) = GridItem.asGridCells(items: rows)
        let boxAlignment = cellAlignment?.asComposeAlignment() ?? androidx.compose.ui.Alignment.Center
        let verticalArrangement = Arrangement.spacedBy((verticalSpacing ?? 8.0).dp, alignment: alignment.asComposeAlignment())
        let horizontalArrangement = Arrangement.spacedBy((spacing ?? 8.0).dp)
        let isScrollEnabled = !isShared && EnvironmentValues.shared._scrollViewAxes.contains(.horizontal)
        let scrollAxes: Axis.Set = isScrollEnabled ? Axis.Set.horizontal : []
        let scrollTargetBehavior = EnvironmentValues.shared._scrollTargetBehavior

        let renderables = content.EvaluateLazyItems(level: 0, context: context)
        let itemCollector = remember { mutableStateOf(LazyItemCollector()) }
        // Next to its siblings the grid is as wide as its items
        ComposeContainer(axis: .horizontal, scrollAxes: scrollAxes, modifier: context.modifier, fillWidth: !isShared) { modifier in
            // Integrate with our scroll-to-top and ScrollViewReader
            let gridState = rememberLazyGridState()
            let flingBehavior = scrollTargetBehavior is ViewAlignedScrollTargetBehavior ? rememberSnapFlingBehavior(gridState, SnapPosition.Start) : ScrollableDefaults.flingBehavior()
            let registerScrollTarget = isShared ? EnvironmentValues.shared._registerScrollTarget : nil
            if !isShared {
                let density = LocalDensity.current.density
                let driver = remember(gridState) { LazyScrollDriver(grid: gridState, items: itemCollector, density: density) }
                ScrollDriverEffects(driver, position: EnvironmentValues.shared._scrollPosition, onGeometryChange: EnvironmentValues.shared._onScrollGeometryChange, onPhaseChange: EnvironmentValues.shared._onScrollPhaseChange, context: context)
            }

            // When scrolling, the edge effects belong to this container, not to scroll containers in its items
            EnvironmentValues.shared.setValues {
                $0.set_scrollTargetBehavior(nil)
                $0.clearScrollContainerValues()
                $0.set_registerScrollTarget(registerScrollTarget)
                if isScrollEnabled {
                    $0.set_scrollEdgeEffects(nil)
                }
                return ComposeResult.ok
            } in: {
                let contentPadding = EnvironmentValues.shared.lazyContentPadding(handoff: handoff, isShared: isShared)
                EnvironmentValues.shared.setValues {
                    $0.set_contentPadding(EdgeInsets())
                    return ComposeResult.ok
                } in: {
                LazyHorizontalGrid(state: gridState, modifier: modifier.markLazyScrollContent(owner: handoff?.layout, vertical: false).measureAllLazyItems(isShared, vertical: false), rows: gridCells, horizontalArrangement: horizontalArrangement, verticalArrangement: verticalArrangement, contentPadding: contentPadding, userScrollEnabled: isScrollEnabled, flingBehavior: flingBehavior) {
                    itemCollector.value.initialize(
                        startItemIndex: 0,
                        registersScrollTargets: isShared,
                        item: { renderable, _ in
                            item {
                                Box(contentAlignment: boxAlignment) {
                                    renderable.Render(context: context.content(scope: self))
                                }
                            }
                        },
                        indexedItems: { range, keys, _, _, _, _, factory in
                            let count = range.endExclusive - range.start
                            let key: ((Int) -> String)? = keys == nil ? nil : { keys!.key(at: $0) }
                            items(count: count, key: key) { index in
                                Box(contentAlignment: boxAlignment) {
                                    let scopedContext = context.content(scope: self)
                                    factory(index + range.start, scopedContext).Render(context: scopedContext)
                                }
                            }
                        },
                        objectItems: { objects, keys, _, _, _, _, factory in
                            let key: (Int) -> String = { keys.key(at: $0) }
                            items(count: objects.count, key: key) { index in
                                let scopedContext = context.content(scope: self)
                                Box(contentAlignment: boxAlignment) {
                                    factory(objects[index], scopedContext).Render(context: scopedContext)
                                }
                            }
                        },
                        objectBindingItems: { objectsBinding, keys, _, _, _, _, _, factory in
                            let key: (Int) -> String = { keys.key(at: $0) }
                            items(count: objectsBinding.wrappedValue.count, key: key) { index in
                                let scopedContext = context.content(scope: self)
                                Box(contentAlignment: boxAlignment) {
                                    factory(objectsBinding, index, scopedContext).Render(context: scopedContext)
                                }
                            }
                        },
                        sectionHeader: { content, _, _ in
                            for renderable in content {
                                item(span: { GridItemSpan(maxLineSpan) }) {
                                    Box(contentAlignment: Alignment(horizontal: .center, vertical: alignment).asComposeAlignment()) {
                                        renderable.Render(context: context.content(scope: self))
                                    }
                                }
                            }
                            return max(1, content.size)
                        },
                        sectionFooter: { content, _, _ in
                            for renderable in content {
                                item(span: { GridItemSpan(maxLineSpan) }) {
                                    Box(contentAlignment: Alignment(horizontal: .center, vertical: alignment).asComposeAlignment()) {
                                        renderable.Render(context: context.content(scope: self))
                                    }
                                }
                            }
                            return max(1, content.size)
                        }
                    )
                    for renderable in renderables {
                        if let factory = renderable as? LazyItemFactory, factory.shouldProduceLazyItems() {
                            factory.produceLazyItems(collector: itemCollector.value, modifiers: listOf(), level: 0)
                        } else {
                            itemCollector.value.item(renderable, 0)
                        }
                    }
                }
                }
            }
        }
    }
    #else
    public var body: some View {
        stubView()
    }
    #endif
}

#endif
