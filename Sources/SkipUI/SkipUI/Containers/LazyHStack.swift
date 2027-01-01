// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
#if SKIP
import androidx.compose.foundation.gestures.FlingBehavior
import androidx.compose.foundation.gestures.ScrollableDefaults
import androidx.compose.foundation.gestures.snapping.SnapPosition
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
#elseif canImport(CoreGraphics)
import struct CoreGraphics.CGFloat
#endif

// SKIP @bridge
public struct LazyHStack : View, Renderable {
    let alignment: VerticalAlignment
    let spacing: CGFloat?
    let content: ComposeBuilder

    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> any View) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = ComposeBuilder.from(content)
    }

    // SKIP @bridge
    public init(alignmentKey: String, spacing: CGFloat?, bridgedPinnedViews: Int, bridgedContent: any View) {
        self.alignment = VerticalAlignment(key: alignmentKey)
        self.spacing = spacing
        self.content = ComposeBuilder.from { bridgedContent }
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

        let rowAlignment = alignment.asComposeAlignment()
        let rowArrangement = Arrangement.spacedBy((spacing ?? 8.0).dp, alignment: androidx.compose.ui.Alignment.CenterHorizontally)
        let isScrollEnabled = !isShared && EnvironmentValues.shared._scrollViewAxes.contains(.horizontal)
        let scrollAxes: Axis.Set = isScrollEnabled ? Axis.Set.horizontal : []
        let scrollTargetBehavior = EnvironmentValues.shared._scrollTargetBehavior

        let renderables = content.EvaluateLazyItems(level: 0, context: context)
        let itemCollector = remember { mutableStateOf(LazyItemCollector()) }
        // If we're in a vertical scrolling layout, attempting to fill height uses the intrinsic size
        // instead. But Compose crashes if you attempt to get the intrinsic height for components like
        // lists, so turn off fill behavior if vertically scrolling
        let fillHeight = !EnvironmentValues.shared._layoutScrollAxes.contains(.vertical)
        ComposeContainer(axis: .horizontal, scrollAxes: scrollAxes, modifier: context.modifier, fillHeight: fillHeight) { modifier in
            // Integrate with ScrollViewReader
            let listState = rememberLazyListState()
            let flingBehavior = scrollTargetBehavior is ViewAlignedScrollTargetBehavior ? rememberSnapFlingBehavior(listState, SnapPosition.Start) : ScrollableDefaults.flingBehavior()
            let registerScrollTarget = isShared ? EnvironmentValues.shared._registerScrollTarget : nil
            if !isShared {
                let density = LocalDensity.current.density
                let driver = remember(listState) { LazyScrollDriver(list: listState, items: itemCollector, density: density) }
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
                    $0.set_horizontalStackVerticalAlignmentKey(alignment.key)
                    return ComposeResult.ok
                } in: {
                LazyRow(state: listState, modifier: modifier.markLazyScrollContent(owner: handoff?.layout, vertical: false).measureAllLazyItems(isShared, vertical: false), horizontalArrangement: rowArrangement, verticalAlignment: rowAlignment, contentPadding: contentPadding, userScrollEnabled: isScrollEnabled, flingBehavior: flingBehavior) {
                    itemCollector.value.initialize(
                        startItemIndex: 0,
                        registersScrollTargets: isShared,
                        item: { renderable, _ in
                            item {
                                renderable.Render(context: context.content(scope: self))
                            }
                        },
                        indexedItems: { range, keys, _, _, _, _, factory in
                            let count = range.endExclusive - range.start
                            let key: ((Int) -> String)? = keys == nil ? nil : { keys!.key(at: $0) }
                            items(count: count, key: key) { index in
                                factory(index + range.start, context.content(scope: self)).Render(context: context.content(scope: self))
                            }
                        },
                        objectItems: { objects, keys, _, _, _, _, factory in
                            let key: (Int) -> String = { keys.key(at: $0) }
                            items(count: objects.count, key: key) { index in
                                factory(objects[index], context.content(scope: self)).Render(context: context.content(scope: self))
                            }
                        },
                        objectBindingItems: { objectsBinding, keys, _, _, _, _, _, factory in
                            let key: (Int) -> String = { keys.key(at: $0) }
                            items(count: objectsBinding.wrappedValue.count, key: key) { index in
                                factory(objectsBinding, index, context.content(scope: self)).Render(context: context.content(scope: self))
                            }
                        },
                        sectionHeader: { content, _, _ in
                            for renderable in content {
                                item {
                                    renderable.Render(context: context.content(scope: self))
                                }
                            }
                            return max(1, content.size)
                        },
                        sectionFooter: { content, _, _ in
                            for renderable in content {
                                item {
                                    renderable.Render(context: context.content(scope: self))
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
