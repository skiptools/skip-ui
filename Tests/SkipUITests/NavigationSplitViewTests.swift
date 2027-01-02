// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.WindowInfo
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.getBoundsInRoot
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.test.platform.app.InstrumentationRegistry
import androidx.window.layout.FoldingFeature.Orientation
import androidx.window.testing.layout.FoldingFeature
import androidx.window.testing.layout.TestWindowLayoutInfo
import androidx.window.testing.layout.WindowLayoutInfoPublisherRule

final class NavigationSplitViewTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()
    // SKIP INSERT: @get:org.junit.Rule val windowLayoutRule = WindowLayoutInfoPublisherRule()

    private var backDescription: String {
        return InstrumentationRegistry.getInstrumentation().targetContext.getString(androidx.appcompat.R.string.abc_action_bar_up_description)
    }

    func testCompactShowsSidebarThenPushesLinkedDetail() throws {
        install(widthDp: 400, heightDp: 800, LinkedSplitView(preferredCompactColumn: nil))
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
        composeRule.onNodeWithText("Placeholder").assertDoesNotExist()

        click("Sidebar Row")
        composeRule.onNodeWithText("Detail 7").assertIsDisplayed()
        composeRule.onNodeWithText("Sidebar Row").assertDoesNotExist()

        composeRule.onNodeWithContentDescription(backDescription, useUnmergedTree: true).assertIsDisplayed()
        composeRule.onNodeWithContentDescription(backDescription).performClick()
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
    }

    func testExpandedShowsColumnsSideBySide() throws {
        install(widthDp: 1000, heightDp: 800, LinkedSplitView(preferredCompactColumn: nil))
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
        composeRule.onNodeWithText("Placeholder").assertIsDisplayed()

        click("Sidebar Row")
        composeRule.onNodeWithText("Detail 7").assertIsDisplayed()
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
        composeRule.onNodeWithContentDescription(backDescription).assertDoesNotExist()
    }

    func testPreferredCompactColumnFollowsNavigation() throws {
        let column = mutableStateOf(NavigationSplitViewColumn.detail)
        let binding = Binding(get: { column.value }, set: { column.value = $0 })
        install(widthDp: 400, heightDp: 800, LinkedSplitView(preferredCompactColumn: binding))
        composeRule.onNodeWithText("Placeholder").assertIsDisplayed()
        composeRule.onNodeWithText("Sidebar Row").assertDoesNotExist()

        composeRule.onNodeWithContentDescription(backDescription).performClick()
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
        XCTAssertEqual(column.value, NavigationSplitViewColumn.sidebar)

        composeRule.runOnIdle { column.value = NavigationSplitViewColumn.detail }
        composeRule.onNodeWithText("Placeholder").assertIsDisplayed()
        composeRule.onNodeWithText("Sidebar Row").assertDoesNotExist()
    }

    func testColumnWithOwnStackPushesWithinTheColumn() throws {
        install(widthDp: 400, heightDp: 800, StackedSplitView())
        click("Sidebar Row")
        composeRule.onNodeWithText("Pushed 7").assertIsDisplayed()
        composeRule.onNodeWithText("Placeholder").assertDoesNotExist()
    }

    func testScopedDetailWithOwnStackGoesBackToSidebar() throws {
        // The column checks whether its content is a NavigationStack, so it must see through a scoped view
        let column = mutableStateOf(NavigationSplitViewColumn.detail)
        let binding = Binding(get: { column.value }, set: { column.value = $0 })
        install(widthDp: 400, heightDp: 800, ScopedDetailSplitView(preferredCompactColumn: binding))
        composeRule.onNodeWithText("Placeholder").assertIsDisplayed()
        composeRule.onAllNodesWithContentDescription(backDescription).assertCountEquals(1)
        // One top bar: the back button and title share it, rather than an implicit outer stack adding a second bar
        let backBounds = composeRule.onNodeWithContentDescription(backDescription).fetchSemanticsNode().boundsInRoot
        let titleBounds = composeRule.onNodeWithText("Detail Title").fetchSemanticsNode().boundsInRoot
        XCTAssertTrue(titleBounds.top < backBounds.bottom && backBounds.top < titleBounds.bottom, "back \(backBounds) title \(titleBounds)")
        composeRule.onNodeWithContentDescription(backDescription).performClick()
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
    }

    func testThreeColumnsDrillDownWhenCompact() throws {
        install(widthDp: 400, heightDp: 800, ThreeColumnSplitView())
        click("Sidebar Row")
        composeRule.onNodeWithText("Content 7").assertIsDisplayed()
        click("Content 7")
        composeRule.onNodeWithText("Detail 70").assertIsDisplayed()

        composeRule.onNodeWithContentDescription(backDescription).performClick()
        composeRule.onNodeWithText("Content 7").assertIsDisplayed()
        composeRule.onNodeWithContentDescription(backDescription).performClick()
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
    }

    func testExpandedShowsTwoOfThreeColumns() throws {
        install(widthDp: 1000, heightDp: 800, ThreeColumnSplitView())
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
        composeRule.onNodeWithText("No Content").assertIsDisplayed()
        composeRule.onNodeWithText("No Detail").assertDoesNotExist()
    }

    func testLargeShowsAllThreeColumns() throws {
        install(widthDp: 1300, heightDp: 900, ThreeColumnSplitView())
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
        composeRule.onNodeWithText("No Content").assertIsDisplayed()
        composeRule.onNodeWithText("No Detail").assertIsDisplayed()
    }

    func testCompactSizeClassCollapsesExpandedWindow() throws {
        // As SkipFuseUI's `.environment(\.horizontalSizeClass, .compact)` sets it
        let compact = EnvironmentSupport(builtinValue: UserInterfaceSizeClass.compact.rawValue)
        install(widthDp: 1000, heightDp: 800, SizeClassSplitView().environment(bridgedKey: "horizontalSizeClass", value: compact))
        composeRule.onNodeWithText("Placeholder").assertDoesNotExist()
        composeRule.onNodeWithText("Sidebar Compact").assertIsDisplayed()

        click("Sidebar Row")
        composeRule.onNodeWithText("Detail 7").assertIsDisplayed()
        composeRule.onNodeWithText("Sidebar Row").assertDoesNotExist()
        composeRule.onNodeWithContentDescription(backDescription).performClick()
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
    }

    func testCompactSizeClassKeyPathCollapsesExpandedWindow() throws {
        install(widthDp: 1000, heightDp: 800, SizeClassSplitView().environment(\.horizontalSizeClass, UserInterfaceSizeClass.compact))
        composeRule.onNodeWithText("Placeholder").assertDoesNotExist()
        composeRule.onNodeWithText("Sidebar Compact").assertIsDisplayed()
    }

    func testCollapsesBelowMediumWidthWithCompactSizeClass() throws {
        install(widthDp: 599, heightDp: 800, SizeClassSplitView())
        composeRule.onNodeWithText("Sidebar Compact").assertIsDisplayed()
        composeRule.onNodeWithText("Placeholder").assertDoesNotExist()
    }

    func testSplitsFromMediumWidthWithRegularSizeClass() throws {
        install(widthDp: 600, heightDp: 800, SizeClassSplitView())
        composeRule.onNodeWithText("Sidebar Regular").assertIsDisplayed()
        composeRule.onNodeWithText("Placeholder").assertIsDisplayed()
    }

    func testRegularSizeClassSplitsCompactWindow() throws {
        // As on iOS, the size class rather than the window decides whether columns collapse
        let regular = EnvironmentSupport(builtinValue: UserInterfaceSizeClass.regular.rawValue)
        install(widthDp: 400, heightDp: 800, SizeClassSplitView().environment(bridgedKey: "horizontalSizeClass", value: regular))
        composeRule.onNodeWithText("Sidebar Regular").assertIsDisplayed()
        composeRule.onNodeWithText("Placeholder").assertIsDisplayed()
    }

    func testBalancedStyleAndSidebarToggleRemovalAreNoOps() throws {
        install(widthDp: 1000, heightDp: 800, SizeClassSplitView().navigationSplitViewStyle(.balanced).toolbar(removing: ToolbarDefaultItemKind.sidebarToggle))
        composeRule.onNodeWithText("Sidebar Regular").assertIsDisplayed()
        composeRule.onNodeWithText("Placeholder").assertIsDisplayed()
    }

    func testVerticalSizeClassOverride() throws {
        let compact = EnvironmentSupport(builtinValue: UserInterfaceSizeClass.compact.rawValue)
        install(widthDp: 1000, heightDp: 800, VerticalSizeClassLabel().environment(bridgedKey: "verticalSizeClass", value: compact))
        composeRule.onNodeWithText("Vertical Compact").assertIsDisplayed()
    }

    func testColumnStateSurvivesCollapseThenExpand() throws {
        let width = mutableStateOf(1000)
        installResizable(widthDp: width, heightDp: 800, StatefulSplitView())
        fillListColumnAndSelect()
        click("Push")
        click("Pushed count 0")
        composeRule.onNodeWithText("Pushed count 1").assertIsDisplayed()

        composeRule.runOnIdle { width.value = 400 }
        composeRule.onNodeWithText("Pushed count 1").assertIsDisplayed()
        composeRule.onNodeWithText("List count 1").assertDoesNotExist()

        composeRule.runOnIdle { width.value = 1000 }
        assertListColumnKept()
        composeRule.onNodeWithText("Pushed count 1").assertIsDisplayed()
    }

    func testColumnStateSurvivesNewContextWhilePaneHidden() throws {
        let width = mutableStateOf(1000)
        installResizable(widthDp: width, heightDp: 800, StatefulSplitView(), freshContext: true)
        fillListColumnAndSelect()

        composeRule.runOnIdle { width.value = 400 }
        composeRule.onNodeWithText("Detail 40").assertIsDisplayed()
        composeRule.runOnIdle { width.value = 1000 }
        assertListColumnKept()
    }

    func testColumnStateSurvivesExpandThenCollapse() throws {
        let width = mutableStateOf(400)
        installResizable(widthDp: width, heightDp: 800, StatefulSplitView())
        fillListColumnAndSelect()
        composeRule.onNodeWithText("List count 1").assertDoesNotExist()
        click("Detail count 0")
        click("Push")
        click("Pushed count 0")

        composeRule.runOnIdle { width.value = 1000 }
        assertListColumnKept()
        composeRule.onNodeWithText("Pushed count 1").assertIsDisplayed()

        composeRule.runOnIdle { width.value = 400 }
        composeRule.onNodeWithText("Pushed count 1").assertIsDisplayed()
        composeRule.onNodeWithText("List count 1").assertDoesNotExist()
        composeRule.onNodeWithContentDescription(backDescription).performClick()
        composeRule.onNodeWithText("Detail count 1").assertIsDisplayed()
        composeRule.onNodeWithContentDescription(backDescription).performClick()
        assertListColumnKept()
    }

    func testHiddenDetailColumnKeepsPushedScreen() throws {
        let width = mutableStateOf(1000)
        installResizable(widthDp: width, heightDp: 800, DetailStackSplitView())
        click("Push")
        click("Pushed count 0")

        // Nothing is selected, so collapsed it shows the sidebar and the detail pane leaves the composition
        composeRule.runOnIdle { width.value = 400 }
        composeRule.onNodeWithText("Sidebar Column").assertIsDisplayed()
        composeRule.onNodeWithText("Pushed count 1").assertDoesNotExist()

        composeRule.runOnIdle { width.value = 1000 }
        composeRule.onNodeWithText("Pushed count 1").assertIsDisplayed()
    }

    func testColumnStateSurvivesSizeClassFlip() throws {
        // The override flips while the window stays regular, as when a foldable turns to portrait
        let isCompact = mutableStateOf(false)
        installResizable(widthDp: mutableStateOf(1000), heightDp: 800, SizeClassFlipSplitView(isCompact: isCompact))
        fillListColumnAndSelect()

        composeRule.runOnIdle { isCompact.value = true }
        composeRule.onNodeWithText("Detail 40").assertIsDisplayed()
        composeRule.onNodeWithText("List count 1").assertDoesNotExist()

        composeRule.runOnIdle { isCompact.value = false }
        assertListColumnKept()
    }

    func testCompactSizeClassCollapsesThreeColumns() throws {
        let compact = EnvironmentSupport(builtinValue: UserInterfaceSizeClass.compact.rawValue)
        install(widthDp: 1300, heightDp: 900, ThreeColumnSplitView().environment(bridgedKey: "horizontalSizeClass", value: compact))
        composeRule.onNodeWithText("Sidebar Row").assertIsDisplayed()
        composeRule.onNodeWithText("No Content").assertDoesNotExist()
        composeRule.onNodeWithText("No Detail").assertDoesNotExist()
    }

    func testColumnStateSurvivesTabSwitch() throws {
        install(widthDp: 1000, heightDp: 800, TabbedSplitView())
        click("List count 0")
        click("Other")
        composeRule.onNodeWithText("Other Tab").assertIsDisplayed()
        composeRule.onNodeWithText("List count 1").assertDoesNotExist()

        click("Main")
        composeRule.onNodeWithText("List count 1").assertIsDisplayed()
    }

    /// Count, type and scroll in the list column, then select its row 40.
    private func fillListColumnAndSelect() {
        click("List count 0")
        composeRule.onNode(hasSetTextAction()).performTextInput("Hello")
        composeRule.onNode(hasScrollToIndexAction()).performScrollToIndex(40)
        click("Row 40")
        composeRule.onNodeWithText("Detail 40").assertIsDisplayed()
    }

    private func assertListColumnKept() {
        composeRule.onNodeWithText("List count 1").assertIsDisplayed()
        composeRule.onNode(hasSetTextAction()).assert(hasText("Hello"))
        composeRule.onNodeWithText("Row 40").assertIsDisplayed()
        composeRule.onNodeWithText("Row 0").assertDoesNotExist()
    }

    func testColumnExtendsUnderAppChromeAroundTheSplit() throws {
        // As a tab view's content: the split stops at the bar's top, 100 dp above the bottom, which insets the safe area
        // as app chrome rather than a system bar. Content that ignores the safe area goes beneath the bar
        composeRule.setContent {
            // At this density the 1000 × 500 dp window is 250 × 125 px, so it fits the test's own window, on Robolectric
            // and on a device
            let density = Float(0.25)
            let windowInfo = FixedWindowInfo(containerSize: IntSize(250, 125))
            let presentation = remember { mutableStateOf<Rect?>(nil) }
            CompositionLocalProvider(LocalDensity.provides(Density(density)), LocalWindowInfo.provides(windowInfo)) {
                Box(modifier: Modifier.size(1000.dp, 500.dp).onGloballyPositioned { presentation.value = $0.boundsInWindow() }) {
                    if let bounds = presentation.value {
                        let safe = Rect(left: bounds.left, top: bounds.top, right: bounds.right, bottom: bounds.bottom - Float(100.0) * density)
                        EnvironmentValues.shared.setValues {
                            $0.set_safeArea(SafeArea(presentation: bounds, safe: safe))
                            return ComposeResult.ok
                        } in: {
                            Box(modifier: Modifier.fillMaxSize().padding(bottom: 100.dp)) {
                                UnderChromeSplitView().Compose()
                            }
                        }
                    }
                }
            }
        }
        let bounds = composeRule.onNodeWithTag("under-chrome").getBoundsInRoot()
        XCTAssertEqual(500.0, Double(bounds.bottom.value), accuracy: 0.5)
    }

    func testCollapsedSplitSpansSeparatingFold() throws {
        // A foldable half open like a book, too narrow to split: the one column spans the fold, as a navigation stack does
        installFolded(widthDp: 400, foldDp: 200)
        let sidebar = composeRule.onNodeWithTag("sidebar").getBoundsInRoot()
        XCTAssertEqual(400.0, Double(sidebar.right.value), accuracy: 0.5)
    }

    func testCollapsedSplitAvoidsOccludingHinge() throws {
        // The hinge between two screens hides what's beneath it: the one column stops at its edge
        installFolded(widthDp: 400, foldDp: 200, hingeDp: 80)
        let sidebar = composeRule.onNodeWithTag("sidebar").getBoundsInRoot()
        XCTAssertEqual(160.0, Double(sidebar.right.value), accuracy: 0.5)
    }

    func testCollapsedSplitSpansFlatFold() throws {
        // Fully open, a fold doesn't separate the window, even one that reports a width
        installFolded(widthDp: 400, foldDp: 200, hingeDp: 80, isFlat: true)
        let sidebar = composeRule.onNodeWithTag("sidebar").getBoundsInRoot()
        XCTAssertEqual(400.0, Double(sidebar.right.value), accuracy: 0.5)
    }

    func testDetailOnlySpansSeparatingFold() throws {
        installFolded(widthDp: 1000, foldDp: 400, columnVisibility: .detailOnly)
        let detail = composeRule.onNodeWithTag("detail").getBoundsInRoot()
        XCTAssertEqual(0.0, Double(detail.left.value), accuracy: 0.5)
        XCTAssertEqual(1000.0, Double(detail.right.value), accuracy: 0.5)
    }

    func testColumnsSideBySideMeetAtSeparatingFold() throws {
        installFolded(widthDp: 1000, foldDp: 400)
        let sidebar = composeRule.onNodeWithTag("sidebar").getBoundsInRoot()
        XCTAssertEqual(400.0, Double(sidebar.right.value), accuracy: 0.5)
        let detail = composeRule.onNodeWithTag("detail").getBoundsInRoot()
        XCTAssertEqual(400.0, Double(detail.left.value), accuracy: 0.5)
    }

    /// Render in a window half open at a vertical fold, centered `foldDp` from its left edge. A hinge with a width occludes.
    private func installFolded(widthDp: Int, foldDp: Int, hingeDp: Int = 0, isFlat: Bool = false, columnVisibility: NavigationSplitViewVisibility = .all) {
        // At density 0.25 the window fits the test's own, on Robolectric and on a device
        let windowBounds = android.graphics.Rect(0, 0, widthDp / 4, 125)
        composeRule.setContent {
            let windowInfo = FixedWindowInfo(containerSize: IntSize(windowBounds.width(), windowBounds.height()))
            CompositionLocalProvider(LocalDensity.provides(Density(Float(0.25))), LocalWindowInfo.provides(windowInfo)) {
                Box(modifier: Modifier.size(widthDp.dp, 500.dp)) {
                    FillingSplitView(columnVisibility: columnVisibility).Compose()
                }
            }
        }
        // The rule doesn't replay, so publish once the split view is listening
        composeRule.waitForIdle()
        let fold = FoldingFeature(windowBounds: windowBounds, center: foldDp / 4, size: hingeDp / 4, orientation: Orientation.VERTICAL)
        windowLayoutRule.overrideWindowLayoutInfo(TestWindowLayoutInfo(listOf(isFlat ? FlatFold(fold) : fold)))
        composeRule.waitForIdle()
    }

    private func install(widthDp: Int, heightDp: Int, _ view: any View) {
        composeRule.setContent {
            let windowInfo = FixedWindowInfo(containerSize: IntSize(widthDp * 2, heightDp * 2))
            CompositionLocalProvider(LocalDensity.provides(Density(Float(2.0))), LocalWindowInfo.provides(windowInfo)) {
                Box(modifier: Modifier.size(widthDp.dp, heightDp.dp)) {
                    view.Compose()
                }
            }
        }
    }

    /// Render in a window whose size `LocalWindowInfo` reports from `widthDp`: a change flips the window size class in
    /// place, without composing anew; Robolectric's own window keeps its size. The view keeps one context, as under an
    /// app's root. With `freshContext`, the host recomposes on a resize and composes the view through `View.Compose()`,
    /// which builds a new context each time.
    private func installResizable(widthDp: MutableState<Int>, heightDp: Int, _ view: any View, freshContext: Bool = false) {
        let windowInfo = ResizableWindowInfo(widthDp: widthDp, heightDp: heightDp)
        composeRule.setContent {
            let context = remember { ComposeContext() }
            CompositionLocalProvider(LocalDensity.provides(Density(Float(2.0))), LocalWindowInfo.provides(windowInfo)) {
                if freshContext {
                    Box(modifier: Modifier.size(widthDp.value.dp, heightDp.dp)) {
                        view.Compose()
                    }
                } else {
                    Box(modifier: Modifier.fillMaxSize()) {
                        view.Compose(context: context)
                    }
                }
            }
        }
    }

    /// Click after NavigationLink's double-tap throttle has passed.
    private func click(_ text: String) {
        Thread.sleep(forTimeInterval: 0.4)
        composeRule.onNodeWithText(text).performClick()
    }
}

// SKIP INSERT: private class FixedWindowInfo(override val containerSize: IntSize) : WindowInfo { override val isWindowFocused: Boolean = true }
// SKIP INSERT: class ResizableWindowInfo(val widthDp: MutableState<Int>, val heightDp: Int) : WindowInfo { override val containerSize: IntSize get() = IntSize(widthDp.value * 2, heightDp * 2); override val isWindowFocused: Boolean = true }
// SKIP INSERT: private class FlatFold(fold: androidx.window.layout.FoldingFeature) : androidx.window.layout.FoldingFeature by fold { override val isSeparating = false; override val state = androidx.window.layout.FoldingFeature.State.FLAT }

private struct FillingSplitView: View {
    let columnVisibility: NavigationSplitViewVisibility

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(columnVisibility)) {
            Color.red
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier("sidebar")
        } detail: {
            Color.blue
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier("detail")
        }
    }
}

private struct UnderChromeSplitView: View {
    var body: some View {
        NavigationSplitView {
            Color.red
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier("under-chrome")
                .ignoresSafeArea(edges: .bottom)
        } detail: {
            Text("Placeholder")
        }
    }
}

private struct LinkedSplitView: View {
    let preferredCompactColumn: Binding<NavigationSplitViewColumn>?

    var body: some View {
        NavigationSplitView(preferredCompactColumn: preferredCompactColumn) {
            List {
                NavigationLink("Sidebar Row", value: 7)
            }
            .navigationDestination(for: Int.self) { Text("Detail \($0)") }
        } detail: {
            Text("Placeholder")
        }
    }
}

private struct StackedSplitView: View {
    var body: some View {
        NavigationSplitView {
            NavigationStack {
                List {
                    NavigationLink("Sidebar Row", value: 7)
                }
                .navigationDestination(for: Int.self) { Text("Pushed \($0)") }
            }
        } detail: {
            NavigationStack {
                Text("Placeholder")
            }
        }
    }
}

private struct ScopedDetailSplitView: View {
    let preferredCompactColumn: Binding<NavigationSplitViewColumn>

    var body: some View {
        NavigationSplitView(preferredCompactColumn: preferredCompactColumn) {
            List {
                Text("Sidebar Row")
            }
        } detail: {
            ScopedDetailStack().androidViewScope()
        }
    }
}

private struct ScopedDetailStack: View, Equatable {
    var body: some View {
        NavigationStack {
            Text("Placeholder")
                .navigationTitle("Detail Title")
                .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct ThreeColumnSplitView: View {
    var body: some View {
        NavigationSplitView {
            List {
                NavigationLink("Sidebar Row", value: 7)
            }
            .navigationDestination(for: Int.self) { value in
                List {
                    NavigationLink("Content \(value)", value: "\(value * 10)")
                }
                .navigationDestination(for: String.self) { Text("Detail \($0)") }
            }
        } content: {
            Text("No Content")
        } detail: {
            Text("No Detail")
        }
    }
}

private struct SizeClassSplitView: View {
    var body: some View {
        NavigationSplitView {
            List {
                NavigationLink("Sidebar Row", value: 7)
                SizeClassLabel(prefix: "Sidebar")
            }
            .navigationDestination(for: Int.self) { Text("Detail \($0)") }
        } detail: {
            Text("Placeholder")
        }
    }
}

private struct SizeClassLabel: View {
    let prefix: String
    @Environment(\.horizontalSizeClass) var horizontalSizeClass

    var body: some View {
        Text(prefix + (horizontalSizeClass == .compact ? " Compact" : " Regular"))
    }
}

private struct VerticalSizeClassLabel: View {
    @Environment(\.verticalSizeClass) var verticalSizeClass

    var body: some View {
        Text(verticalSizeClass == .compact ? "Vertical Compact" : "Vertical Regular")
    }
}

/// Mirrors a list-detail app: a selection drives the compact column, and each column has its own stack.
private struct StatefulSplitView: View {
    @State var selection: Int? = nil
    @State var detailPath: [String] = []

    var body: some View {
        let compactColumn = Binding<NavigationSplitViewColumn>(get: { selection == nil ? .sidebar : .detail }, set: { column in
            if column == .sidebar {
                selection = nil
            }
        })
        NavigationSplitView(columnVisibility: .constant(.all), preferredCompactColumn: compactColumn) {
            NavigationStack {
                StatefulListColumn(selection: $selection)
            }
        } detail: {
            NavigationStack(path: $detailPath) {
                StatefulDetailRoot(selection: selection)
                    .navigationDestination(for: String.self) { _ in PushedCounter() }
            }
        }
    }
}

/// Applies the horizontal size class as SkipFuseUI does. Read in `body`, so a flip recomposes the split view in place.
private struct SizeClassFlipSplitView: View {
    let isCompact: MutableState<Bool>

    var body: some View {
        let sizeClass = isCompact.value ? UserInterfaceSizeClass.compact : UserInterfaceSizeClass.regular
        StatefulSplitView().environment(bridgedKey: "horizontalSizeClass", value: EnvironmentSupport(builtinValue: sizeClass.rawValue))
    }
}

private struct TabbedSplitView: View {
    var body: some View {
        TabView {
            StatefulSplitView()
                .tabItem { Text("Main") }
            Text("Other Tab")
                .tabItem { Text("Other") }
        }
    }
}

/// The detail column has its own stack and no selection drives the compact column.
private struct DetailStackSplitView: View {
    var body: some View {
        NavigationSplitView {
            Text("Sidebar Column")
        } detail: {
            NavigationStack {
                NavigationLink("Push", value: "pushed")
                    .navigationDestination(for: String.self) { _ in PushedCounter() }
            }
        }
    }
}

private struct StatefulListColumn: View {
    @Binding var selection: Int?
    @State var count = 0
    @State var name = ""

    var body: some View {
        VStack {
            Button("List count \(count)") { count += 1 }
            TextField("Name", text: $name)
            List {
                ForEach(0..<60, id: \.self) { index in
                    Button("Row \(index)") { selection = index }
                }
            }
        }
    }
}

private struct StatefulDetailRoot: View {
    let selection: Int?
    @State var count = 0

    var body: some View {
        if let selection {
            VStack {
                Text("Detail \(selection)")
                Button("Detail count \(count)") { count += 1 }
                NavigationLink("Push", value: "pushed")
            }
        } else {
            Text("Placeholder")
        }
    }
}

private struct PushedCounter: View {
    @State var count = 0

    var body: some View {
        Button("Pushed count \(count)") { count += 1 }
    }
}
#endif
