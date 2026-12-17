// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import SkipModel
import androidx.compose.animation.core.AnimationSpec
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.PagerState
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarDefaults
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemColors
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.NavigationRailItemDefaults
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.contentColorFor
import androidx.compose.material3.ShortNavigationBar
import androidx.compose.material3.ShortNavigationBarDefaults
import androidx.compose.material3.ShortNavigationBarArrangement
import androidx.compose.material3.surfaceColorAtElevation
import androidx.compose.material3.ShortNavigationBarItem
import androidx.compose.material3.ShortNavigationBarItemDefaults
import androidx.compose.material3.NavigationItemIconPosition
import androidx.compose.material3.WideNavigationRail
import androidx.compose.material3.WideNavigationRailItem
import androidx.compose.material3.WideNavigationRailDefaults
import androidx.compose.material3.WideNavigationRailValue
import androidx.compose.material3.rememberWideNavigationRailState
import androidx.compose.material3.adaptive.currentWindowAdaptiveInfo
import androidx.compose.material3.adaptive.navigationsuite.NavigationSuiteScaffoldDefaults
import androidx.compose.material3.adaptive.navigationsuite.NavigationSuiteScaffoldLayout
import androidx.compose.material3.adaptive.navigationsuite.NavigationSuiteType
import androidx.compose.material3.adaptive.navigationsuite.rememberNavigationSuiteScaffoldState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshots.Snapshot
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.navigation3.runtime.NavBackStack
import androidx.navigation3.runtime.NavEntry
import androidx.navigation3.runtime.NavKey
import androidx.navigation3.runtime.rememberDecoratedNavEntries
import androidx.navigation3.runtime.rememberNavBackStack
import androidx.navigation3.runtime.rememberSaveableStateHolderNavEntryDecorator
import androidx.navigation3.ui.NavDisplay
import androidx.navigation3.ui.defaultPopTransitionSpec
import androidx.navigation3.ui.defaultPredictivePopTransitionSpec
import androidx.navigation3.ui.defaultTransitionSpec
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import kotlinx.serialization.Serializable
#endif

// SKIP @bridge
public struct TabView : View, Renderable {
    let selection: Binding<Any>?
    let content: ComposeBuilder

    public init(@ViewBuilder content: () -> any View) {
        self.selection = nil
        self.content = ComposeBuilder.from(content)
    }

    public init(selection: Any?, @ViewBuilder content: () -> any View) {
        self.selection = selection as! Binding<Any>?
        self.content = ComposeBuilder.from(content)
    }

    // SKIP @bridge
    public init(selectionGet: (() -> Any)?, selectionSet: ((Any) -> Void)?, bridgedContent: any View) {
        if let selectionGet, let selectionSet {
            self.selection = Binding(get: selectionGet, set: selectionSet)
        } else {
            self.selection = nil
        }
        self.content = ComposeBuilder.from { bridgedContent }
    }

    #if SKIP
    @Composable override func Render(context: ComposeContext) {
        if let pageTabViewStyle = EnvironmentValues.shared._tabViewStyle as? PageTabViewStyle {
            RenderPageViewContent(indexDisplayMode: pageTabViewStyle.indexDisplayMode, context: context)
        } else {
            RenderTabViewContent(context: context)
        }
    }

    @Composable private func RenderPageViewContent(indexDisplayMode: PageTabViewStyle.IndexDisplayMode, context: ComposeContext) {
        // WARNING: This function is a potential recomposition hotspot
        let contentContext = context.content()
        let tabRenderables = EvaluateContent(context: contentContext)
        let tags = tabRenderables.map { tabTagValue(for: $0) }
        let coroutineScope = rememberCoroutineScope()
        let isSyncingToSelection = remember { mutableStateOf(true) }
        let synchronizedSelection = remember { mutableStateOf<Any?>(nil) }
        // Only the initial page needs the selection, which syncPagerStateToSelection follows. Don't observe it here, or
        // each selection change would re-evaluate every composed page
        let initialPage = remember {
            let selectedTag = Snapshot.withoutReadObservation { selection?.wrappedValue }
            return selectedTag == nil ? 0 : max(0, tags.indexOfFirst { $0 == selectedTag })
        }
        let pagerState = rememberPagerState(initialPage: initialPage, pageCount: { tabRenderables.size })
        let isScrollDisabled = EnvironmentValues.shared._scrollDisabled
        ComposeContainer(modifier: context.modifier, fillWidth: true) { modifier in
            Box(modifier: modifier) {
                syncPagerStateToSelection(pagerState, tags: tags, isSyncingToSelection: isSyncingToSelection, synchronizedSelection: synchronizedSelection)
                syncSelectionToPagerState(pagerState, tags: tags, isSyncingToSelection: isSyncingToSelection, synchronizedSelection: synchronizedSelection)
                RenderPageViewPager(pagerState: pagerState, tabRenderables: tabRenderables, isScrollDisabled: isScrollDisabled, context: contentContext)
                if indexDisplayMode == .always || (indexDisplayMode == .automatic && tabRenderables.size > 1) {
                    let modifier = Modifier
                        .wrapContentHeight()
                        .fillMaxWidth()
                        .align(androidx.compose.ui.Alignment.BottomCenter)
                        .padding(bottom: 16.dp)
                    RenderPageViewIndicator(pagerState: pagerState, modifier: modifier, coroutineScope: coroutineScope, context: contentContext)
                }
            }
        }
    }

    @Composable private func RenderPageViewPager(pagerState: PagerState, tabRenderables: kotlin.collections.List<Renderable>, isScrollDisabled: Bool, context: ComposeContext) {
        HorizontalPager(state: pagerState, modifier: Modifier.fillMaxSize(), userScrollEnabled: !isScrollDisabled) { page in
            if page >= 0 && page < tabRenderables.size {
                Box(modifier: Modifier.fillMaxSize(), contentAlignment: androidx.compose.ui.Alignment.Center) {
                    tabRenderables[page].Render(context: context)
                }
            }
        }
    }

    @Composable private func syncPagerStateToSelection(_ pagerState: PagerState, tags: kotlin.collections.List<Any?>, isSyncingToSelection: MutableState<Bool>, synchronizedSelection: MutableState<Any?>) {
        // Use the selection's transaction, not an unrelated global animation.
        let selected = StateTracking.captureRead { selection?.wrappedValue }
        let selectedPage = selected.value == nil ? -1 : tags.indexOfFirst { $0 == selected.value }
        let transaction = selected.transaction as? Transaction
        let animation = transaction?.disablesAnimations == true ? nil : transaction?.animation
        let hasSynchronizedSelection = remember { mutableStateOf(false) }

        // Recomposition must not restart scrolling; a changed selection cancels the old job.
        LaunchedEffect(selectedPage) {
            // A selection reported by the pager must not snap an ongoing swipe.
            if hasSynchronizedSelection.value && selected.value == synchronizedSelection.value {
                return
            }
            isSyncingToSelection.value = true
            defer { isSyncingToSelection.value = false }
            if selectedPage >= 0 {
                // Record the request before scrolling so a newer request can cancel it,
                // including a quick return to the previously selected page.
                synchronizedSelection.value = selected.value
                if selectedPage != pagerState.currentPage || pagerState.currentPageOffsetFraction != Float(0.0) {
                    if hasSynchronizedSelection.value, let animation {
                        pagerState.animateScrollToPage(selectedPage, animationSpec: animation.asAnimationSpec() as! AnimationSpec<Float>)
                    } else {
                        // Restoring the selection must never replay its old animation.
                        pagerState.scrollToPage(selectedPage)
                    }
                }
                hasSynchronizedSelection.value = true
            }
        }
    }

    @Composable private func syncSelectionToPagerState(_ pagerState: PagerState, tags: kotlin.collections.List<Any?>, isSyncingToSelection: MutableState<Bool>, synchronizedSelection: MutableState<Any?>) {
        let page = pagerState.currentPage
        LaunchedEffect(page, isSyncingToSelection.value) {
            // Report swipe progress, but never overwrite a newer selection request
            // or publish a page captured before the pager moved again.
            guard !isSyncingToSelection.value,
                page == pagerState.currentPage, page >= 0 && page < tags.size,
                let targetTag = tags[page], let selection,
                selection.wrappedValue == synchronizedSelection.value,
                selection.wrappedValue != targetTag else {
                return
            }
            synchronizedSelection.value = targetTag
            selection.wrappedValue = targetTag
        }
    }

    // https://developer.android.com/develop/ui/compose/layouts/pager#add-page
    @Composable private func RenderPageViewIndicator(pagerState: PagerState, modifier: Modifier, coroutineScope: CoroutineScope, context: ComposeContext) {
        Row(modifier: modifier, horizontalArrangement: Arrangement.Center) {
            for indicatorPage in 0..<pagerState.pageCount {
                let isCurrentPage = pagerState.targetPage == indicatorPage
                let buttonModifier = context.modifier.clickable(onClick: {
                    coroutineScope.launch { pagerState.animateScrollToPage(indicatorPage) }
                }, enabled: !isCurrentPage)
                Box(modifier: buttonModifier) {
                    let indicatorColor = isCurrentPage ? Color.white : Color.white.opacity(0.5)
                    let indicatorDynamicSize = 8.dp * LocalDensity.current.fontScale
                    let indicatorModifier = Modifier
                        .padding(horizontal: indicatorDynamicSize)
                        .clip(CircleShape)
                        .background(indicatorColor.colorImpl())
                        .size(indicatorDynamicSize)
                    Box(modifier: indicatorModifier)
                }
            }
        }
    }

    @Composable private func RenderTabViewContent(context: ComposeContext) {
        // WARNING: This function is a potential recomposition hotspot. It should not need to be called on every tab
        // change. Test after any modification

        let tabContext = context.content()
        let tabRenderables = EvaluateContent(context: tabContext)
        let tabs: kotlin.collections.List<Tab?> = tabRenderables.map {
            let renderable = $0 as Renderable // Let transpiler understand type
            let badgeModifier = BadgeModifier.combined(for: renderable)
            if var tab = renderable.strip() as? Tab {
                if let badge = badgeModifier.badge {
                    tab.badge = badge
                }
                return tab
            } else if let tabItemModifier = renderable.forEachModifier(perform: { $0 as? TabItemModifier }) as? TabItemModifier {
                var tab = Tab(content: { renderable.asView() }, label: { tabItemModifier.label })
                tab.badge = badgeModifier.badge
                return tab
            } else {
                return nil
            }
        }

        let tabBackStacks = rememberSkipTabViewBackStacks()
        let selectedTabIndex = rememberSaveable(stateSaver: context.stateSaver as! Saver<Int, Any>) { mutableStateOf(0) }
        // Isolate access to current route within child Composable so route nav does not force us to recompose
        navigateToCurrentRoute(tabBackStacks: tabBackStacks, selectedTabIndex: selectedTabIndex, tabRenderables: tabRenderables)

        // Entries can be restored independently of their TabView. Rebuild the shared
        // preference and its node IDs together from the currently composed contributors.
        let tabBarPreferences = remember { mutableStateOf(Preference<ToolbarBarPreferences>(key: TabBarPreferenceKey.self)) }
        // Keep the same collector so that tab content collecting into it is not invalidated
        let tabBarPreferencesCollector = remember(tabBarPreferences) { PreferenceCollector<ToolbarBarPreferences>(key: TabBarPreferenceKey.self, state: tabBarPreferences) }

        let safeArea = EnvironmentValues.shared._safeArea
        /// Latest TabView-scope safe area; use inside long-lived nav entry closures so inset updates (e.g. status bar hide) propagate without relying on lexical capture of `safeArea`.
        let tabViewSafeAreaState = rememberUpdatedState(safeArea)
        let density = LocalDensity.current
        let usesMeasuredLayout = EnvironmentValues.shared._layoutImplementationVersion >= 3
        let bounds = usesMeasuredLayout ? remember { NavigationBounds() } : nil
        // Versions 0–2 start with an estimated height and track the bar after placement.
        let defaultBottomBarHeight = 80.dp
        let bottomBarTopPx = remember {
            // Default our initial value to the expected value, which helps avoid visual artifacts as we measure actual values and
            // recompose with adjusted layouts
            if let safeArea {
                mutableStateOf(with(density) { safeArea.presentationBoundsPx.bottom - defaultBottomBarHeight.toPx() })
            } else {
                mutableStateOf(Float(0.0))
            }
        }
        let bottomBarHeightPx = remember { mutableStateOf(with(density) { defaultBottomBarHeight.toPx() }) }
        let tabNavLeadingEndPx = remember { mutableStateOf(Float(0.0)) }

        // When we layout, extend into the safe area if it is due to system bars, not into any app chrome. We extend
        // into the top bar too so that tab content can also extend into the top area without getting cut off during
        // tab switches
        var ignoresSafeAreaEdges: Edge.Set = [.bottom, .top]
        ignoresSafeAreaEdges.formIntersection(safeArea?.absoluteSystemBarEdges ?? [])
        IgnoresSafeAreaLayout(expandInto: ignoresSafeAreaEdges, checkEdges: ignoresSafeAreaEdges, logTag: "TabView") { _, adjacentEdges in
            ComposeContainer(modifier: context.modifier, fillWidth: true, fillHeight: true) { modifier in
                Box(modifier: (bounds?.observe(modifier) ?? modifier).background(Color.background.colorImpl()).fillMaxSize()) {
                    let tabViewStyle = EnvironmentValues.shared._tabViewStyle
                    let layoutType: NavigationSuiteType
                    if tabViewStyle is SidebarAdaptableTabViewStyle {
                        layoutType = NavigationSuiteScaffoldDefaults.calculateFromAdaptiveInfo(currentWindowAdaptiveInfo())
                    } else {
                        // `.automatic` (DefaultTabViewStyle), `.tabBarOnly`, and unset style all use a bottom tab bar only.
                        layoutType = NavigationSuiteType.NavigationBar
                    }
                    let rail = layoutType != NavigationSuiteType.NavigationBar
                    let widthDp = with(density) { LocalWindowInfo.current.containerSize.width.toDp() }
                    let expanded = rail && widthDp >= 840.dp
                    let layoutTypeState = rememberUpdatedState(layoutType)
                    let navigation: @Composable () -> Void = {
                        // Read the tab bar preferences only here. Reading them in the scope that builds the tab
                        // entries would rebuild them whenever the bar changes, e.g. when it hides or shows
                        let reducedTabBarPreferences = tabBarPreferences.value.reduced
                        guard tabs.any({ $0 != nil }) && reducedTabBarPreferences.visibility != Visibility.hidden else {
                            if !usesMeasuredLayout {
                                SideEffect {
                                    bottomBarTopPx.value = Float(0.0)
                                    bottomBarHeightPx.value = Float(0.0)
                                    tabNavLeadingEndPx.value = Float(0.0)
                                }
                            }
                            return
                        }
                        // ShortNavigationBar divides its maximum width among the items.
                        // fillMaxWidth would force every item to use the full bar width.
                        var tabBarModifier = (rail ? Modifier.fillMaxHeight().wrapContentWidth() : Modifier)
                            .semantics { testTagsAsResourceId = true }.testTag("skip_ui_automation_tab_bar")
                        if !usesMeasuredLayout {
                            tabBarModifier = (rail ? tabBarModifier : tabBarModifier.fillMaxWidth())
                                .onGloballyPositionedInWindow { bounds in
                                    let lt = layoutTypeState.value
                                    if lt == NavigationSuiteType.NavigationBar {
                                        bottomBarTopPx.value = bounds.top
                                        bottomBarHeightPx.value = bounds.bottom - bounds.top
                                        tabNavLeadingEndPx.value = Float(0.0)
                                    } else if lt == NavigationSuiteType.NavigationRail {
                                        bottomBarTopPx.value = Float(0.0)
                                        bottomBarHeightPx.value = Float(0.0)
                                        tabNavLeadingEndPx.value = bounds.right
                                    } else {
                                        bottomBarTopPx.value = Float(0.0)
                                        bottomBarHeightPx.value = Float(0.0)
                                        tabNavLeadingEndPx.value = Float(0.0)
                                    }
                                }
                        }
                        let tint = EnvironmentValues.shared._tint
                        let isSystemBackground = reducedTabBarPreferences.isSystemBackground == true
                        let showScrolledBackground = reducedTabBarPreferences.backgroundVisibility == Visibility.visible || reducedTabBarPreferences.scrollableState?.canScrollForward == true
                        let materialColorScheme: androidx.compose.material3.ColorScheme
                        if showScrolledBackground, let customColorScheme = reducedTabBarPreferences.colorScheme?.asMaterialTheme() {
                            materialColorScheme = customColorScheme
                        } else {
                            materialColorScheme = MaterialTheme.colorScheme
                        }
                        MaterialTheme(colorScheme: materialColorScheme) {
                            let indicatorColor: androidx.compose.ui.graphics.Color
                            if let tint {
                                indicatorColor = tint.asComposeColor().copy(alpha: Float(0.35))
                            } else {
                                indicatorColor = ColorScheme.fromMaterialTheme(colorScheme: materialColorScheme) == ColorScheme.dark ? androidx.compose.ui.graphics.Color.White.copy(alpha: Float(0.1)) : androidx.compose.ui.graphics.Color.Black.copy(alpha: Float(0.1))
                            }
                            let tabBarBackgroundColor: androidx.compose.ui.graphics.Color
                            let unscrolledTabBarBackgroundColor: androidx.compose.ui.graphics.Color
                            let tabBarBackgroundForBrush: ShapeStyle?
                            let tabBarItemColors: NavigationBarItemColors
                            if reducedTabBarPreferences.backgroundVisibility == Visibility.hidden {
                                tabBarBackgroundColor = androidx.compose.ui.graphics.Color.Transparent
                                unscrolledTabBarBackgroundColor = androidx.compose.ui.graphics.Color.Transparent
                                tabBarBackgroundForBrush = nil
                                tabBarItemColors = NavigationBarItemDefaults.colors(indicatorColor: indicatorColor)
                            } else if let background = reducedTabBarPreferences.background {
                                if let color = background.asColor(opacity: 1.0, animationContext: nil) {
                                    tabBarBackgroundColor = color
                                    unscrolledTabBarBackgroundColor = isSystemBackground ? Color.systemBarBackground.colorImpl() : color.copy(alpha: Float(0.0))
                                    tabBarBackgroundForBrush = nil
                                } else {
                                    unscrolledTabBarBackgroundColor = isSystemBackground ? Color.systemBarBackground.colorImpl() : androidx.compose.ui.graphics.Color.Transparent
                                    tabBarBackgroundColor = unscrolledTabBarBackgroundColor.copy(alpha: Float(0.0))
                                    tabBarBackgroundForBrush = background
                                }
                                tabBarItemColors = NavigationBarItemDefaults.colors(indicatorColor: indicatorColor)
                            } else {
                                tabBarBackgroundColor = Color.systemBarBackground.colorImpl()
                                unscrolledTabBarBackgroundColor = isSystemBackground ? tabBarBackgroundColor : tabBarBackgroundColor.copy(alpha: Float(0.0))
                                tabBarBackgroundForBrush = nil
                                if tint == nil {
                                    tabBarItemColors = NavigationBarItemDefaults.colors()
                                } else {
                                    tabBarItemColors = NavigationBarItemDefaults.colors(indicatorColor: indicatorColor)
                                }
                            }
                            if showScrolledBackground, let tabBarBackgroundForBrush {
                                if let tabBarBackgroundBrush = tabBarBackgroundForBrush.asBrush(opacity: 1.0, animationContext: nil) {
                                    tabBarModifier = tabBarModifier.background(tabBarBackgroundBrush)
                                }
                            }

                            let currentRoute = String(describing: selectedTabIndex.value) // Note: forces recompose of this context on tab navigation
                            let tabsState = rememberUpdatedState(tabs)
                            let containerColor = showScrolledBackground ? tabBarBackgroundColor : unscrolledTabBarBackgroundColor
                            let onItemClick: (Int) -> Void = { tabIndex in
                                let route = String(describing: tabIndex)
                                if let selection, let tagValue = tagValue(route: route, in: tabRenderables) {
                                    selection.wrappedValue = tagValue
                                } else {
                                    selectedTabIndex.value = tabIndex
                                }
                            }
                            let itemIcon: @Composable (Int) -> Void = { tabIndex in
                                let tab = tabsState.value[tabIndex]
                                tab?.RenderImage(context: tabContext)
                            }
                            let itemLabel: @Composable (Int) -> Void = { tabIndex in
                                let tab = tabsState.value[tabIndex]
                                tab?.RenderTitle(context: tabContext)
                            }
                            if !usesMeasuredLayout {
                                let bottomPadding: Dp
                                if layoutType == NavigationSuiteType.NavigationBar {
                                    bottomPadding = with(density) { min(bottomBarHeightPx.value, Float(windowKeyboardInsets().getBottom(density))).toDp() }
                                } else {
                                    bottomPadding = 0.dp
                                }
                                PaddingLayout(padding: EdgeInsets(top: 0.0, leading: 0.0, bottom: Double(-bottomPadding.value), trailing: 0.0), context: context.content()) { context in
                                    var options = Material3NavigationBarOptions(modifier: context.modifier.then(tabBarModifier), containerColor: containerColor, contentColor: MaterialTheme.colorScheme.contentColorFor(containerColor), onItemClick: onItemClick, itemIcon: itemIcon, itemLabel: itemLabel, itemColors: tabBarItemColors)
                                    if let updateOptions = EnvironmentValues.shared._material3NavigationBar {
                                        options = updateOptions(options)
                                    }
                                    let railItemColors = NavigationRailItemDefaults.colors(
                                        selectedIconColor: options.itemColors.selectedIconColor,
                                        selectedTextColor: options.itemColors.selectedTextColor,
                                        indicatorColor: options.itemColors.selectedIndicatorColor,
                                        unselectedIconColor: options.itemColors.unselectedIconColor,
                                        unselectedTextColor: options.itemColors.unselectedTextColor,
                                        disabledIconColor: options.itemColors.disabledIconColor,
                                        disabledTextColor: options.itemColors.disabledTextColor
                                    )
                                    if layoutType == NavigationSuiteType.NavigationBar {
                                        NavigationBar(modifier: options.modifier.semantics { testTagsAsResourceId = true }.testTag("skip_ui_automation_tab_bar"), containerColor: options.containerColor, contentColor: options.contentColor, tonalElevation: options.tonalElevation) {
                                            for tabIndex in 0..<tabRenderables.size {
                                                // A tab from a `false` conditional branch (e.g. `if x { Tab(...) }`)
                                                // maps to a nil entry above; skip it so it does not render a blank,
                                                // equal-width navigation item (phantom slot / uneven spacing).
                                                if tabs[tabIndex] == nil || tabs[tabIndex]?.isHidden == true {
                                                    continue
                                                }
                                                let route = String(describing: tabIndex)
                                                let label: (@Composable () -> Void)?
                                                if let itemLabel = options.itemLabel {
                                                    label = { itemLabel(tabIndex) }
                                                } else {
                                                    label = nil
                                                }
                                                NavigationBarItem(selected: route == currentRoute,
                                                    onClick: { options.onItemClick(tabIndex) },
                                                    icon: { options.itemIcon(tabIndex) },
                                                    modifier: options.itemModifier(tabIndex),
                                                    enabled: options.itemEnabled(tabIndex) && tabs[tabIndex]?.isDisabled != true,
                                                    label: label,
                                                    alwaysShowLabel: options.alwaysShowItemLabels,
                                                    colors: options.itemColors,
                                                    interactionSource: options.itemInteractionSource
                                                )
                                            }
                                        }
                                    } else {
                                        NavigationRail(modifier: options.modifier, containerColor: options.containerColor, contentColor: options.contentColor) {
                                            // Center the item group vertically (Material navigation rail guidance for tablets).
                                            Spacer(modifier: Modifier.weight(Float(1.0)))
                                            for tabIndex in 0..<tabRenderables.size {
                                                // A tab from a `false` conditional branch (e.g. `if x { Tab(...) }`)
                                                // maps to a nil entry above; skip it so it does not render a blank,
                                                // equal-width navigation item (phantom slot / uneven spacing).
                                                if tabs[tabIndex] == nil || tabs[tabIndex]?.isHidden == true {
                                                    continue
                                                }
                                                let route = String(describing: tabIndex)
                                                let label: (@Composable () -> Void)?
                                                if let itemLabel = options.itemLabel {
                                                    label = { itemLabel(tabIndex) }
                                                } else {
                                                    label = nil
                                                }
                                                NavigationRailItem(selected: route == currentRoute,
                                                    onClick: { options.onItemClick(tabIndex) },
                                                    icon: { options.itemIcon(tabIndex) },
                                                    modifier: options.itemModifier(tabIndex),
                                                    enabled: options.itemEnabled(tabIndex) && tabs[tabIndex]?.isDisabled != true,
                                                    label: label,
                                                    alwaysShowLabel: options.alwaysShowItemLabels,
                                                    colors: railItemColors,
                                                    interactionSource: options.itemInteractionSource
                                                )
                                            }
                                            Spacer(modifier: Modifier.weight(Float(1.0)))
                                        }
                                    }
                                }
                            } else {
                                var options = Material3NavigationBarOptions(modifier: tabBarModifier, containerColor: containerColor, contentColor: MaterialTheme.colorScheme.contentColorFor(containerColor), onItemClick: onItemClick, itemIcon: itemIcon, itemLabel: itemLabel, itemColors: tabBarItemColors)
                                if let updateOptions = EnvironmentValues.shared._material3NavigationBar {
                                    options = updateOptions(options)
                                }
                                let colors = ShortNavigationBarItemDefaults.colors(
                                    selectedIconColor: options.itemColors.selectedIconColor,
                                    selectedTextColorTopIconPosition: options.itemColors.selectedTextColor,
                                    selectedTextColorStartIconPosition: options.itemColors.selectedTextColor,
                                    selectedIndicatorColor: options.itemColors.selectedIndicatorColor,
                                    unselectedIconColor: options.itemColors.unselectedIconColor,
                                    unselectedTextColor: options.itemColors.unselectedTextColor,
                                    disabledIconColor: options.itemColors.disabledIconColor,
                                    disabledTextColor: options.itemColors.disabledTextColor
                                )
                                let items: @Composable () -> Void = {
                                    for index in 0..<tabRenderables.size {
                                        guard let tab = tabs[index], !tab.isHidden else {
                                            continue
                                        }
                                        let selected = String(describing: index) == currentRoute
                                        let enabled = options.itemEnabled(index) && !tab.isDisabled
                                        let label: (@Composable () -> Void)?
                                        if let itemLabel = options.itemLabel, selected || options.alwaysShowItemLabels {
                                            label = { TabItemContent(icon: false) { itemLabel(index) } }
                                        } else {
                                            label = nil
                                        }
                                        if rail {
                                            WideNavigationRailItem(selected: selected, onClick: { options.onItemClick(index) }, icon: { TabItemContent(icon: true, hidden: label != nil && tab.hasTitle(context: tabContext)) { options.itemIcon(index) } }, label: label, railExpanded: expanded, modifier: options.itemModifier(index), enabled: enabled, colors: colors, interactionSource: options.itemInteractionSource)
                                        } else {
                                            let position = widthDp >= 600.dp ? NavigationItemIconPosition.Start : NavigationItemIconPosition.Top
                                            ShortNavigationBarItem(selected: selected, onClick: { options.onItemClick(index) }, icon: { TabItemContent(icon: true, hidden: label != nil && tab.hasTitle(context: tabContext)) { options.itemIcon(index) } }, label: label, modifier: options.itemModifier(index), enabled: enabled, iconPosition: position, colors: colors, interactionSource: options.itemInteractionSource)
                                        }
                                    }
                                }
                                if rail {
                                    let value = expanded ? WideNavigationRailValue.Expanded : WideNavigationRailValue.Collapsed
                                    let state = rememberWideNavigationRailState(initialValue: value)
                                    LaunchedEffect(value) { state.snapTo(value) }
                                    let railColors = WideNavigationRailDefaults.colors(containerColor: options.containerColor, contentColor: options.contentColor)
                                    WideNavigationRail(modifier: options.modifier, state: state, colors: railColors, arrangement: Arrangement.Center, content: items)
                                } else {
                                    let arrangement = widthDp >= 600.dp ? ShortNavigationBarArrangement.Centered : ShortNavigationBarArrangement.EqualWeight
                                    let color = options.containerColor == MaterialTheme.colorScheme.surface ? MaterialTheme.colorScheme.surfaceColorAtElevation(options.tonalElevation) : options.containerColor
                                    let insets = adjacentEdges.contains(Edge.Set.bottom) ? ShortNavigationBarDefaults.windowInsets : WindowInsets(0.dp, 0.dp, 0.dp, 0.dp)
                                    ShortNavigationBar(modifier: options.modifier, containerColor: color, contentColor: options.contentColor, windowInsets: insets, arrangement: arrangement, content: items)
                                }
                            }
                        }
                    }
                    let tabContent: @Composable (Int, Int, Int) -> Void = { _, bottomHeight, leadingWidth in
                        // Navigation 3 retains each tab's entry lambda. Read its current
                        // insets inside the entry, including after a banner moves the tab.
                        let currentEdges = rememberUpdatedState(adjacentEdges)
                        let currentBottom = rememberUpdatedState(bottomHeight)
                        let currentLeading = rememberUpdatedState(leadingWidth)
                        let entryContext = context.content()
                        let activeStack = tabBackStacks[selectedTabIndex.value]
                        let tabEntryProvider: (NavKey) -> NavEntry<NavKey> = { key in
                            let tabKey = key as! SkipTabViewRouteKey
                            return NavEntry(tabKey, content: { key in
                                let tabIndex = (key as! SkipTabViewRouteKey).index
                                if !usesMeasuredLayout {
                                    // Inset manually where our container ignored the safe area, but we aren't showing a bar
                                    let topPadding = ignoresSafeAreaEdges.contains(.top) ? windowSafeDrawingInsets().asPaddingValues().calculateTopPadding() : 0.dp
                                    var bottomPadding = 0.dp
                                    if bottomBarTopPx.value <= Float(0.0) && ignoresSafeAreaEdges.contains(.bottom) {
                                        bottomPadding = max(0.dp, windowSafeDrawingInsets().asPaddingValues().calculateBottomPadding() - windowKeyboardInsets().asPaddingValues().calculateBottomPadding())
                                    }
                                    let contentModifier = Modifier.fillMaxSize().padding(top: topPadding, bottom: bottomPadding)
                                    let tabViewSafeArea = tabViewSafeAreaState.value
                                    var contentSafeArea = tabViewSafeArea?.insetting(Edge.bottom, to: bottomBarTopPx.value)
                                    if tabNavLeadingEndPx.value > Float(0.0) {
                                        contentSafeArea = contentSafeArea?.insetting(Edge.leading, to: tabNavLeadingEndPx.value)
                                    }

                                    // Special-case the first composition to avoid seeing the layout adjust. This is a common
                                    // issue with nav stacks in particular, and they're common enough that we need to cater to them.
                                    // Use an extra container to avoid causing the content itself to recompose
                                    let hasComposed = remember { mutableStateOf(false) }
                                    SideEffect { hasComposed.value = true }
                                    let alpha = hasComposed.value ? Float(1.0) : Float(0.0)
                                    Box(modifier: Modifier.alpha(alpha), contentAlignment: androidx.compose.ui.Alignment.Center) {
                                        // This block is called multiple times on tab switch. Use stable arguments that will prevent our entry from
                                        // recomposing when called with the same values
                                        let arguments = TabEntryArguments(tabIndex: tabIndex, modifier: contentModifier, safeArea: contentSafeArea)
                                        PreferenceValues.shared.collectPreferences([tabBarPreferencesCollector]) {
                                            RenderEntry(with: arguments, context: entryContext)
                                        }
                                    }
                                } else {
                                    let adjacentEdges = currentEdges.value
                                    let bottomHeight = currentBottom.value
                                    let leadingWidth = currentLeading.value
                                    let topPadding = adjacentEdges.contains(Edge.Set.top) ? windowSafeDrawingInsets().asPaddingValues().calculateTopPadding() : 0.dp
                                    var bottomPadding = with(density) { bottomHeight.toDp() }
                                    if bottomHeight == 0 && adjacentEdges.contains(Edge.Set.bottom) {
                                        bottomPadding = max(0.dp, windowSafeDrawingInsets().asPaddingValues().calculateBottomPadding() - windowKeyboardInsets().asPaddingValues().calculateBottomPadding())
                                    }
                                    let contentModifier = Modifier.fillMaxSize().padding(start: with(density) { leadingWidth.toDp() }, top: topPadding, bottom: bottomPadding)
                                    let contentSafeArea = tabViewSafeAreaState.value?.insettingBars(
                                        expanded: adjacentEdges,
                                        container: bounds,
                                        bottom: Float(bottomHeight),
                                        leading: Float(leadingWidth),
                                        isRTL: LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl
                                    )
                                    let arguments = TabEntryArguments(tabIndex: tabIndex, modifier: contentModifier, safeArea: contentSafeArea)
                                    PreferenceValues.shared.collectPreferences([tabBarPreferencesCollector]) {
                                        RenderEntry(with: arguments, context: entryContext)
                                    }
                                }
                            })
                        }
                        // Keep a stable SaveableStateHolder for each tab's backStack
                        let decoratedEntrySlots = remember { arrayOfNulls<kotlin.collections.List<NavEntry<NavKey>>?>(100) }
                        var tabIndex = 0
                        while tabIndex < 100 {
                            let ti = tabIndex
                            key(ti) {
                                let tabDecorators = listOf(rememberSaveableStateHolderNavEntryDecorator<NavKey>())
                                decoratedEntrySlots[ti] = rememberDecoratedNavEntries(
                                    backStack: tabBackStacks[ti],
                                    entryDecorators: tabDecorators,
                                    entryProvider: tabEntryProvider
                                )
                            }
                            tabIndex += 1
                        }
                        let activeEntries = decoratedEntrySlots[selectedTabIndex.value]!
                        let defaults = NavDisplayTransitionOptions.tabViewDefaults
                        let transitions = EnvironmentValues.shared._tabViewTransitions?(defaults) ?? defaults
                        NavDisplay(
                            entries: activeEntries,
                            modifier: Modifier.fillMaxSize(),
                            onBack: {
                                if activeStack.size > 1 {
                                    activeStack.removeLastOrNull()
                                }
                            },
                            transitionSpec: {
                                transitions.transitionSpec ?? defaultTransitionSpec<NavKey>()()
                            },
                            popTransitionSpec: {
                                transitions.popTransitionSpec ?? defaultPopTransitionSpec<NavKey>()()
                            },
                            predictivePopTransitionSpec: { edge in
                                transitions.predictivePopTransitionSpec ?? defaultPredictivePopTransitionSpec<NavKey>()(edge)
                            }
                        )
                    }
                    if usesMeasuredLayout {
                        NavigationLayout(modifier: Modifier.fillMaxSize(), keyboard: windowKeyboardInsets(), rail: rail, prepareTabs: true, navigation: navigation, content: tabContent)
                    } else {
                        NavigationSuiteScaffoldLayout(navigationSuite: navigation, navigationSuiteType: layoutType, state: rememberNavigationSuiteScaffoldState(), primaryActionContent: {}, content: { tabContent(0, 0, 0) })
                    }
                }
            }
        }
    }

    @Composable private func RenderEntry(with arguments: TabEntryArguments, context: ComposeContext) {
        // WARNING: This function is a potential recomposition hotspot. It should not need to be called
        // multiple times for the same tab on tab change. Test after modifications
        Box(modifier: arguments.modifier, contentAlignment: androidx.compose.ui.Alignment.Center) {
            EnvironmentValues.shared.setValues {
                $0.set_isVerticalScrollContent(false)
                if let safeArea = arguments.safeArea {
                    $0.set_safeArea(safeArea)
                }
                return ComposeResult.ok
            } in: {
                RenderEntryContent(tabIndex: arguments.tabIndex, context: context)
            }
        }
    }

    @Composable private func RenderEntryContent(tabIndex: Int, context: ComposeContext) {
        // Evaluating the content creates new views, which recompose everything beneath them. Keep it in its own
        // function, which skips when RenderEntry recomposes because the tab bar's size or the safe area changed.
        // The safe area is a dynamic composition local, so content that reads it still recomposes
        let renderables = EvaluateContent(context: context)
        if renderables.size > tabIndex {
            renderables[tabIndex].Render(context: context)
        }
    }

    @Composable private func EvaluateContent(context: ComposeContext) -> kotlin.collections.List<Renderable> {
        // Evaluate our content without recursively evaluating every custom tab view. We only want to fully
        // evaluate views when we render them
        let options = EvaluateOptions(isKeepNonModified: true).value
        let renderables = content.Evaluate(context: context, options: options)
        var tabContent: kotlin.collections.MutableList<Renderable> = mutableListOf()
        for renderable in renderables {
            // Expand through sections
            if let tabSection = renderable as? TabSection {
                tabContent.addAll(tabSection.Evaluate(context: context, options: options))
            } else {
                tabContent.add(renderable)
            }
        }
        return tabContent
    }

    private func tagValue(route: String, in tabRenderables: kotlin.collections.List<Renderable>) -> Any? {
        guard let tabIndex = Int(string: route), tabIndex >= 0, tabIndex < tabRenderables.size else {
            return nil
        }
        return tabTagValue(for: tabRenderables[tabIndex])
    }

    private func route(tagValue: Any, in tabRenderables: kotlin.collections.List<Renderable>) -> String? {
        for tabIndex in 0..<tabRenderables.size {
            let tabTagValue = tabTagValue(for: tabRenderables[tabIndex])
            if tagValue == tabTagValue {
                return String(describing: tabIndex)
            }
        }
        return nil
    }

    private func tabTagValue(for renderable: Renderable) -> Any? {
        if let tab = renderable.strip() as? Tab, let value = tab.value {
            return value
        } else {
            return TagModifier.on(content: renderable, role: .tag)?.value
        }
    }

    @Composable private func navigateToCurrentRoute(tabBackStacks: kotlin.collections.List<NavBackStack<NavKey>>, selectedTabIndex: MutableState<Int>, tabRenderables: kotlin.collections.List<Renderable>) {
        let currentRoute = String(describing: selectedTabIndex.value)
        if let selection, selection.wrappedValue != tagValue(route: currentRoute, in: tabRenderables) {
            if let route = route(tagValue: selection.wrappedValue, in: tabRenderables), let idx = Int(string: route) {
                selectedTabIndex.value = idx
            }
        }
    }
    #else
    public var body: some View {
        stubView()
    }
    #endif
}

#if SKIP
// SKIP INSERT: @Serializable
public struct SkipTabViewRouteKey : NavKey {
    public let index: Int
}

/// Fixed 100 persistent back stacks for tab bar content (matches legacy `0..<100` routes).
@Composable public func rememberSkipTabViewBackStacks() -> kotlin.collections.List<NavBackStack<NavKey>> {
    // Use a constant number of routes. Changing routes causes a NavHost to reset its state
    // TODO is this necessary with NavDisplay?
    let slots = remember { arrayOfNulls<NavBackStack<NavKey>?>(100) }
    var tabIndex = 0
    while tabIndex < 100 {
        let ti = tabIndex
        key(ti) {
            slots[ti] = rememberNavBackStack(SkipTabViewRouteKey(index: ti))
        }
        tabIndex += 1
    }
    return slots.filterNotNull()
}

@Stable struct TabEntryArguments: Equatable {
    let tabIndex: Int
    let modifier: Modifier
    let safeArea: SafeArea?
}

struct TabBarPreferenceKey: PreferenceKey {
    static let defaultValue = ToolbarBarPreferences()

    static func reduce(value: inout ToolbarBarPreferences, nextValue: () -> ToolbarBarPreferences) {
        value = value.reduce(nextValue())
    }
}

final class TabItemModifier: RenderModifier {
    let label: ComposeBuilder

    init(@ViewBuilder label: () -> any View) {
        self.label = ComposeBuilder.from(label)
        super.init()
    }
}
#endif

// MARK: TabViewStyle

public protocol TabViewStyle: Equatable {}

public struct DefaultTabViewStyle : TabViewStyle {
    static let identifier = 0 // For bridging

    public init() {}
}

extension TabViewStyle where Self == DefaultTabViewStyle {
    public static var automatic: DefaultTabViewStyle { DefaultTabViewStyle() }
}

public struct TabBarOnlyTabViewStyle: TabViewStyle {
    static let identifier = 1 // For bridging

    public init() {}
}

extension TabViewStyle where Self == TabBarOnlyTabViewStyle {
    public static var tabBarOnly: TabBarOnlyTabViewStyle { TabBarOnlyTabViewStyle() }
}

public struct SidebarAdaptableTabViewStyle: TabViewStyle {
    static let identifier = 3 // For bridging

    public init() {}
}

extension TabViewStyle where Self == SidebarAdaptableTabViewStyle {
    public static var sidebarAdaptable: SidebarAdaptableTabViewStyle { SidebarAdaptableTabViewStyle() }
}

public struct PageTabViewStyle: TabViewStyle {
    static let identifier = 2 // For bridging

    public let indexDisplayMode: PageTabViewStyle.IndexDisplayMode

    public struct IndexDisplayMode: RawRepresentable, Equatable {
        public let rawValue: Int

        public init(rawValue: Int) {
            self.rawValue = rawValue
        }

        public static let automatic = IndexDisplayMode(rawValue: 0) // For bridging
        public static let always = IndexDisplayMode(rawValue: 1) // For bridging
        public static let never = IndexDisplayMode(rawValue: 2) // For bridging
    }

    public init(indexDisplayMode: PageTabViewStyle.IndexDisplayMode = .automatic) {
        self.indexDisplayMode = indexDisplayMode
    }
}

extension TabViewStyle where Self == PageTabViewStyle {
    public static var page: PageTabViewStyle { PageTabViewStyle() }

    public static func page(indexDisplayMode: PageTabViewStyle.IndexDisplayMode) -> PageTabViewStyle {
        return PageTabViewStyle(indexDisplayMode: indexDisplayMode)
    }
}

// MARK: Tab

public struct TabBarMinimizeBehavior : RawRepresentable, Hashable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let automatic = TabBarMinimizeBehavior(rawValue: 1)
    @available(*, unavailable)
    public static let onScrollDown = TabBarMinimizeBehavior(rawValue: 2)
    @available(*, unavailable)
    public static let onScrollUp = TabBarMinimizeBehavior(rawValue: 3)
    public static let never = TabBarMinimizeBehavior(rawValue: 4)
}

public enum AdaptableTabBarPlacement : Hashable {
    case automatic
    case tabBar
    case sidebar
}

// SKIP @bridge
public protocol TabContent : View {
    var isHidden: Bool { get set }
    var isDisabled: Bool { get set }
    var badge: Text? { get set }
}

// SKIP @bridge
public struct Tab : TabContent, Renderable {
    let label: ComposeBuilder
    let content: ComposeBuilder
    let value: Any?

    public init(_ title: String, image: String, value: Any?, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.label = ComposeBuilder(view: Label(title, image: image))
        self.content = ComposeBuilder.from { content() }
        self.value = value
    }

    public init(_ titleKey: LocalizedStringKey, image: String, value: Any?, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.label = ComposeBuilder(view: Label(titleKey, image: image))
        self.content = ComposeBuilder.from { content() }
        self.value = value
    }

    public init(_ titleResource: LocalizedStringResource, image: String, value: Any?, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.label = ComposeBuilder(view: Label(titleResource, image: image))
        self.content = ComposeBuilder.from { content() }
        self.value = value
    }

    public init(_ title: String, systemImage: String, value: Any?, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.label = ComposeBuilder(view: Label(title, systemImage: systemImage))
        self.content = ComposeBuilder.from { content() }
        self.value = value
    }

    public init(_ titleKey: LocalizedStringKey, systemImage: String, value: Any?, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.label = ComposeBuilder(view: Label(titleKey, systemImage: systemImage))
        self.content = ComposeBuilder.from { content() }
        self.value = value
    }

    public init(_ titleResource: LocalizedStringResource, systemImage: String, value: Any?, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.label = ComposeBuilder(view: Label(titleResource, systemImage: systemImage))
        self.content = ComposeBuilder.from { content() }
        self.value = value
    }

    public init(value: Any?, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.content = ComposeBuilder.from { content() }
        self.value = value
        if role == TabRole.search {
            self.label = ComposeBuilder(view: Label("Search", systemImage: "magnifyingglass"))
        } else {
            self.label = ComposeBuilder(view: EmptyView())
        }
    }

    public init(value: Any?, role: TabRole? = nil, @ViewBuilder content: () -> any View, @ViewBuilder label: () -> any View) {
        self.label = ComposeBuilder.from { label() }
        self.content = ComposeBuilder.from { content() }
        self.value = value
    }

    // SKIP @bridge
    public init(value: Any?, bridgedRole: Int?, bridgedContent: any View, bridgedLabel: (any View)?) {
        if let bridgedLabel {
            self.label = ComposeBuilder.from { bridgedLabel }
        } else if bridgedRole == TabRole.search.rawValue {
            self.label = ComposeBuilder(view: Label("Search", systemImage: "magnifyingglass"))
        } else {
            self.label = ComposeBuilder(view: EmptyView())
        }
        self.content = ComposeBuilder.from { bridgedContent }
        self.value = value
    }

    public init(_ title: String, image: String, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.init(title, image: image, value: nil, role: role, content: content)
    }

    public init(_ titleKey: LocalizedStringKey, image: String, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.init(titleKey, image: image, value: nil, role: role, content: content)
    }

    public init(_ titleResource: LocalizedStringResource, image: String, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.init(titleResource, image: image, value: nil, role: role, content: content)
    }

    public init(_ title: String, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.init(title, systemImage: systemImage, value: nil, role: role, content: content)
    }

    public init(_ titleKey: LocalizedStringKey, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.init(titleKey, systemImage: systemImage, value: nil, role: role, content: content)
    }

    public init(_ titleResource: LocalizedStringResource, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.init(titleResource, systemImage: systemImage, value: nil, role: role, content: content)
    }

    public init(role: TabRole? = nil, @ViewBuilder content: () -> any View) {
        self.init(value: nil, role: role, content: content)
    }

    public init(role: TabRole? = nil, @ViewBuilder content: () -> any View, @ViewBuilder label: () -> any View) {
        self.init(value: nil, role: role, content: content, label: label)
    }

    public var isHidden = false
    public var isDisabled = false
    public var badge: Text? = nil

    #if SKIP
    @Composable override func Render(context: ComposeContext) {
        content.Compose(context: context)
    }

    @Composable func hasTitle(context: ComposeContext) -> Bool {
        let view = label.Evaluate(context: context, options: 0).firstOrNull()?.strip()
        return view is Label || view is Text
    }

    @Composable func RenderTitle(context: ComposeContext) {
        let renderable = label.Evaluate(context: context, options: 0).firstOrNull() ?? EmptyView()
        let stripped = renderable.strip()
        if let label = stripped as? Label {
            label.RenderTitle(context: context)
        } else if stripped is Text {
            renderable.Render(context: context)
        }
    }

    @Composable func RenderImage(context: ComposeContext) {
        let renderable = label.Evaluate(context: context, options: 0).firstOrNull() ?? EmptyView()
        let stripped = renderable.strip()
        // compute size of outer box (for padding)
        let textStyle = EnvironmentValues.shared.font?.fontImpl() ?? LocalTextStyle.current
        let outerModifier: Modifier
        if textStyle.fontSize.isSp {
            let textSizeDp = with(LocalDensity.current) {
                textStyle.fontSize.toDp()
            }
            let slotDp = textSizeDp * Float(1.5)
            outerModifier = context.modifier.then(Modifier.size(slotDp))
        } else {
            outerModifier = context.modifier
        }
        let renderImage: (@Composable () -> ()) = {
            if let label = stripped as? Label {
                label.RenderImage(context: context)
            } else if stripped is Image {
                renderable.Render(context: context)
            }
        }
        let renderIcon: (@Composable () -> ()) = {
            Box(
                modifier: Modifier.graphicsLayer(scaleX: Float(1.5), scaleY: Float(1.5)),
                contentAlignment: androidx.compose.ui.Alignment.Center
            ) {
                // Default to a lighter symbol weight so tab icons approximate SwiftUI sizing
                if EnvironmentValues.shared._textEnvironment.fontWeight == nil {
                    EnvironmentValues.shared.setValues {
                        var textEnvironment = $0._textEnvironment
                        textEnvironment.fontWeight = Font.Weight.light
                        $0.set_textEnvironment(textEnvironment)
                        return ComposeResult.ok
                    } in: {
                        renderImage()
                    }
                } else {
                    renderImage()
                }
            }
        }

        Box(modifier: outerModifier, contentAlignment: androidx.compose.ui.Alignment.Center) {
            if let badge {
                BadgedBox(
                    badge: {
                        Badge(modifier: Modifier.offset(x: 8.dp, y: -4.dp)) {
                            badge.foregroundStyle(Color(colorImpl: { MaterialTheme.colorScheme.onError })).Render(context: context)
                        }
                    }
                ) {
                    renderIcon()
                }
            } else {
                renderIcon()
            }
        }
    }
    #else
    public var body: some View {
        stubView()
    }
    #endif
}

public struct TabCustomizationBehavior : Equatable {
    public static let automatic = TabCustomizationBehavior()
    public static let reorderable = TabCustomizationBehavior()
    public static let disabled = TabCustomizationBehavior()
}

public struct TabPlacement : Hashable {
    public static let automatic = TabPlacement()
    public static let pinned = TabPlacement()
    public static let sidebarOnly = TabPlacement()
}

public enum TabRole : Int, Hashable {
    case search = 1 // For bridging
}

// SKIP @bridge
public struct TabSection : TabContent, Renderable {
    private let content: ComposeBuilder

    public init(@ViewBuilder content: () -> any View, @ViewBuilder header: () -> any View) {
        self.content = ComposeBuilder.from { content() }
    }

    public init(@ViewBuilder content: () -> any View) {
        self.content = ComposeBuilder.from { content() }
    }

    public init(_ title: String, @ViewBuilder content: () -> any View) {
        self.content = ComposeBuilder.from { content() }
    }

    public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> any View) {
        self.content = ComposeBuilder.from { content() }
    }

    public init(_ titleResource: LocalizedStringResource, @ViewBuilder content: () -> any View) {
        self.content = ComposeBuilder.from { content() }
    }

    // SKIP @bridge
    public init(bridgedContent: any View) {
        self.content = ComposeBuilder.from { bridgedContent }
    }

    public var isHidden = false
    public var isDisabled = false
    public var badge: Text? = nil

    #if SKIP
    @Composable override func Evaluate(context: ComposeContext, options: Int) -> kotlin.collections.List<Renderable> {
        let renderables = content.Evaluate(context: context, options: options)
        for renderable in renderables {
            if isHidden {
                (renderable as? TabContent)?.isHidden = true
            }
            if isDisabled {
                (renderable as? TabContent)?.isDisabled = true
            }
            if let badge {
                (renderable as? TabContent)?.badge = badge
            }
        }
        return renderables
    }

    @Composable override func Render(context: ComposeContext) {
        // We should never render directly, but we are collected as a Renderable in tab view content
    }
    #else
    public var body: some View {
        stubView()
    }
    #endif
}

// MARK: View extensions

extension TabContent {
    @available(*, unavailable)
    public func accessibilityValue(_ valueDescription: Text, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityValue(_ valueKey: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityValue(_ valueResource: LocalizedStringResource, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityValue(_ value: String, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityLabel(_ label: Text, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityLabel(_ labelKey: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityLabel(_ label: LocalizedStringResource, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityLabel(_ label: String, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityHint(_ hint: Text, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityHint(_ hintKey: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityHint(_ hint: LocalizedStringResource, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityHint(_ hint: String, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func customizationBehavior(_ behavior: TabCustomizationBehavior, for placements: AdaptableTabBarPlacement...) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func customizationID(_ id: String) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func sectionActions<Content>(@ViewBuilder content: () -> Content) -> some TabContent where Content : View {
        return self
    }

    @available(*, unavailable)
    public func dropDestination(for payloadType: Any.Type? = nil, action: @escaping ([Any]) -> Void) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func springLoadingBehavior(_ behavior: SpringLoadingBehavior) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func draggable(_ payload: Any) -> some TabContent {
        return self
    }

    public func badge(_ count: Int) -> some TabContent {
        var tabContent = self
        tabContent.badge = count > 0 ? Text(String(count)) : nil
        return tabContent
    }

    public func badge(_ label: Text?) -> some TabContent {
        var tabContent = self
        tabContent.badge = label
        return tabContent
    }

    public func badge(_ key: LocalizedStringKey) -> some TabContent {
        var tabContent = self
        tabContent.badge = Text(key)
        return tabContent
    }

    public func badge(_ resource: LocalizedStringResource) -> some TabContent {
        var tabContent = self
        tabContent.badge = Text(resource)
        return tabContent
    }

    public func badge(_ label: String) -> some TabContent {
        var tabContent = self
        tabContent.badge = Text(label)
        return tabContent
    }

    @available(*, unavailable)
    public func popover(isPresented: Binding<Bool>, attachmentAnchor: Any? = nil, arrowEdge: Edge? = nil, @ViewBuilder content: () -> any View) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func popover(item: Binding<Any?>, attachmentAnchor: Any? = nil, arrowEdge: Edge? = nil, @ViewBuilder content: (Any) -> any View) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityInputLabels(_ inputLabels: [Any], isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func swipeActions(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> any View) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func contextMenu(@ViewBuilder menuItems: () -> any View) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func accessibilityIdentifier(_ identifier: String, isEnabled: Bool = true) -> some TabContent {
        return self
    }

    @available(*, unavailable)
    public func defaultVisibility(_ visibility: Visibility, for placements: AdaptableTabBarPlacement...) -> some TabContent {
        return self
    }

    // SKIP @bridge
    public func hidden(_ hidden: Bool = true) -> any TabContent {
        var tabContent = self
        tabContent.isHidden = hidden
        return tabContent
    }

    // SKIP @bridge
    public func disabled(_ disabled: Bool) -> any TabContent {
        var tabContent = self
        tabContent.isDisabled = disabled
        return tabContent
    }

    @available(*, unavailable)
    public func tabPlacement(_ placement: TabPlacement) -> some TabContent {
        return self
    }
}

extension View {
    public func tabItem(@ViewBuilder _ label: () -> any View) -> some View {
        #if SKIP
        return ModifiedContent(content: self, modifier: TabItemModifier(label: label))
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func tabItem(bridgedLabel: any View) -> any View {
        return tabItem({ bridgedLabel })
    }

    @available(*, unavailable)
    public func tabViewBottomAccessory(@ViewBuilder content: () -> any View) -> some View {
        return self
    }

    public func tabViewStyle(_ style: any TabViewStyle) -> some View {
        #if SKIP
        return environment(\._tabViewStyle, style, affectsEvaluate: false)
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func tabViewStyle(bridgedStyle: Int, bridgedDisplayMode: Int? = nil) -> any View {
        let style: any TabViewStyle
        switch bridgedStyle {
        case TabBarOnlyTabViewStyle.identifier:
            style = TabBarOnlyTabViewStyle()
        case SidebarAdaptableTabViewStyle.identifier:
            style = SidebarAdaptableTabViewStyle()
        case PageTabViewStyle.identifier:
            let indexDisplayMode: PageTabViewStyle.IndexDisplayMode = (bridgedDisplayMode == nil ? nil : PageTabViewStyle.IndexDisplayMode(rawValue: bridgedDisplayMode!)) ?? .automatic
            style = PageTabViewStyle(indexDisplayMode: indexDisplayMode)
        default:
            style = DefaultTabViewStyle()
        }
        return tabViewStyle(style)
    }

    public func tabBarMinimizeBehavior(_ behavior: TabBarMinimizeBehavior) -> some View {
        return self
    }

    @available(*, unavailable)
    public func customizationBehavior(_ behavior: TabCustomizationBehavior, for placements: AdaptableTabBarPlacement...) -> some View {
        return self
    }

    public func customizationID(_ id: String) -> some View {
        return self
    }

    @available(*, unavailable)
    public func defaultAdaptableTabBarPlacement(_ defaultPlacement: AdaptableTabBarPlacement = .automatic) -> some View {
        return self
    }

    @available(*, unavailable)
    public func defaultVisibility(_ visibility: Visibility, for placements: AdaptableTabBarPlacement...) -> any View {
        return self
    }

    @available(*, unavailable)
    public func tabPlacement(_ placement: TabPlacement) -> any View {
        return self
    }

    #if SKIP
    public func material3NavigationBar(_ options: @Composable (Material3NavigationBarOptions) -> Material3NavigationBarOptions) -> View {
        return environment(\._material3NavigationBar, options, affectsEvaluate: false)
    }

    // SKIP @bridge
    public func tabViewTransitions(_ options: @escaping (NavDisplayTransitionOptions) -> NavDisplayTransitionOptions) -> View {
        return environment(\._tabViewTransitions, options, affectsEvaluate: false)
    }
    #endif
}

#if SKIP
public struct Material3NavigationBarOptions {
    public var modifier: Modifier = Modifier
    public var containerColor: androidx.compose.ui.graphics.Color
    public var contentColor: androidx.compose.ui.graphics.Color
    public var tonalElevation: Dp = NavigationBarDefaults.Elevation
    public var onItemClick: (Int) -> Void
    public var itemIcon: @Composable (Int) -> Void
    public var itemModifier: @Composable (Int) -> Modifier = { _ in Modifier }
    public var itemEnabled: (Int) -> Boolean = { _ in true }
    public var itemLabel: (@Composable (Int) -> Void)? = nil
    public var alwaysShowItemLabels = true
    public var itemColors: NavigationBarItemColors
    public var itemInteractionSource: MutableInteractionSource? = nil

    public func copy(
        modifier: Modifier = self.modifier,
        containerColor: androidx.compose.ui.graphics.Color = self.containerColor,
        contentColor: androidx.compose.ui.graphics.Color = self.contentColor,
        tonalElevation: Dp = self.tonalElevation,
        onItemClick: (Int) -> Void = self.onItemClick,
        itemIcon: @Composable (Int) -> Void = self.itemIcon,
        itemModifier: @Composable (Int) -> Modifier = self.itemModifier,
        itemEnabled: (Int) -> Boolean = self.itemEnabled,
        itemLabel: (@Composable (Int) -> Void)? = self.itemLabel,
        alwaysShowItemLabels: Bool = self.alwaysShowItemLabels,
        itemColors: NavigationBarItemColors = self.itemColors,
        itemInteractionSource: MutableInteractionSource? = self.itemInteractionSource
    ) -> Material3NavigationBarOptions {
        return Material3NavigationBarOptions(modifier: modifier, containerColor: containerColor, contentColor: contentColor, tonalElevation: tonalElevation, onItemClick: onItemClick, itemIcon: itemIcon, itemModifier: itemModifier, itemEnabled: itemEnabled, itemLabel: itemLabel, alwaysShowItemLabels: alwaysShowItemLabels, itemColors: itemColors, itemInteractionSource: itemInteractionSource)
    }
}
#endif
#endif
