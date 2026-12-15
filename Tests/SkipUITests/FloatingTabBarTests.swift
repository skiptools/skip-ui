// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.getBoundsInRoot
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick

/// Verifies that a bottom tab bar hidden with `toolbarVisibility` after it has shown floats over its content.
final class FloatingTabBarTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testScrollViewKeepsItsBoundsAcrossHideAndShow() throws {
        install(FloatingTabBarFixture(content: .list))
        let shownBottom = scrollerBottom()
        let shownTop = top(of: "Row 5")

        tap("Toggle")
        // The scroll view reaches beneath the bar, so it neither grows nor moves as the bar slides away
        XCTAssertEqual(scrollerBottom(), shownBottom, accuracy: 0.5)
        XCTAssertEqual(top(of: "Row 5"), shownTop, accuracy: 0.5)

        tap("Toggle")
        XCTAssertEqual(scrollerBottom(), shownBottom, accuracy: 0.5)
        XCTAssertEqual(top(of: "Row 5"), shownTop, accuracy: 0.5)
    }

    func testNonScrollingContentTakesBackTheSpaceOfAHiddenBar() throws {
        install(FloatingTabBarFixture(content: .nonScrolling))
        let barHeight = tabBarBounds().height
        XCTAssertGreaterThan(barHeight, 40.0)
        let shownBottom = frameBottom(of: "Bottom 0")
        // The content ends at the bar's top
        XCTAssertEqual(shownBottom, tabBarBounds().top, accuracy: 0.5)

        tap("Toggle")
        XCTAssertEqual(frameBottom(of: "Bottom 0"), shownBottom + barHeight, accuracy: 0.5)

        tap("Toggle")
        XCTAssertEqual(frameBottom(of: "Bottom 0"), shownBottom, accuracy: 0.5)
    }

    func testBarHiddenFromTheStartReservesNoSpace() throws {
        install(FloatingTabBarFixture(content: .hiddenFromStart))
        XCTAssertEqual(composeRule.onAllNodesWithTag(tabBarTag, useUnmergedTree: true).fetchSemanticsNodes().size, 0)
        XCTAssertEqual(frameBottom(of: "Bottom 0"), rootBottom(), accuracy: 0.5)
    }

    func testHiddenBarIsRemovedFromSemantics() throws {
        install(FloatingTabBarFixture(content: .nonScrolling))
        XCTAssertGreaterThan(composeRule.onAllNodesWithText("Second").fetchSemanticsNodes().size, 0)

        tap("Toggle")
        XCTAssertEqual(composeRule.onAllNodesWithText("Second").fetchSemanticsNodes().size, 0)

        tap("Toggle")
        XCTAssertGreaterThan(composeRule.onAllNodesWithText("Second").fetchSemanticsNodes().size, 0)
    }

    func testScrollViewAboveVisibleBarKeepsItsBoundsUnlessContentSetsVisibility() throws {
        install(FloatingTabBarFixture(content: .plainList))
        // The scroll view ends at the bar's top, as before floating bars
        XCTAssertEqual(scrollerBottom(), tabBarBounds().top, accuracy: 0.5)
    }

    func testScrollViewRunsBeneathVisibleBarWhenContentSetsVisibility() throws {
        install(FloatingTabBarFixture(content: .listSettingVisibility))
        // Content that may hide the bar scrolls beneath it from the start
        XCTAssertGreaterThan(scrollerBottom(), tabBarBounds().top + 40.0)
        XCTAssertEqual(scrollerBottom(), tabBarBounds().bottom, accuracy: 0.5)
    }

    func testLegacyLayoutKeepsScrollViewsAboveTheBar() throws {
        install(FloatingTabBarFixture(content: .listSettingVisibility).layoutImplementationVersion(1))
        // The Column layout keeps the scaffold, so the bar never floats and scroll views end at its top
        XCTAssertEqual(scrollerBottom(), tabBarBounds().top, accuracy: 0.5)
    }

    func testSwitchingTabsWhileHiddenKeepsTheBarHidden() throws {
        install(FloatingTabBarFixture(content: .nonScrolling))
        tap("Toggle")
        let hiddenBottom = frameBottom(of: "Bottom 0")

        tap("Next")
        XCTAssertEqual(composeRule.onAllNodesWithText("Second").fetchSemanticsNodes().size, 0)
        XCTAssertEqual(frameBottom(of: "Bottom 1"), hiddenBottom, accuracy: 0.5)
    }

    private let tabBarTag = "skip_ui_automation_tab_bar"

    /// Shows the fixture in a presentation root, which gives the tab view a safe area as in an app.
    private func install(_ fixture: any View) {
        composeRule.setContent {
            PresentationRoot(context: ComposeContext()) { context in
                fixture.Compose(context: context)
            }
        }
        settle()
    }

    /// Lets content settle, including the frames a bar waits before it counts as shown.
    private func settle() {
        composeRule.waitForIdle()
        composeRule.mainClock.advanceTimeBy(1000)
        composeRule.waitForIdle()
    }

    private func tap(_ label: String) {
        composeRule.onNode(hasText(label).and(hasClickAction())).performClick()
        settle()
    }

    private func tabBarBounds() -> (top: Double, bottom: Double, height: Double) {
        let bounds = composeRule.onNodeWithTag(tabBarTag, useUnmergedTree: true).getBoundsInRoot()
        return (Double(bounds.top.value), Double(bounds.bottom.value), Double(bounds.bottom.value - bounds.top.value))
    }

    /// The bottom of the scroll container, in points, unclipped, unlike its bounds.
    private func scrollerBottom() -> Double {
        return Double(composeRule.onNode(hasScrollToIndexAction()).getUnclippedBoundsInRoot().bottom.value)
    }

    private func rootBottom() -> Double {
        return Double(composeRule.onRoot().getBoundsInRoot().bottom.value)
    }

    /// The bottom of the 40 point frame a bottom text is centered in.
    private func frameBottom(of text: String) -> Double {
        let bounds = composeRule.onNodeWithText(text).getBoundsInRoot()
        return Double((bounds.top.value + bounds.bottom.value) / Float(2.0)) + 20.0
    }

    private func top(of text: String) -> Double {
        return Double(composeRule.onNodeWithText(text).getBoundsInRoot().top.value)
    }
}

/// Two tabs whose content can hide and show the tab bar, with a button to switch to the second tab.
struct FloatingTabBarFixture: View {
    enum Content {
        /// A `List` that hides and shows the bar.
        case list
        /// Content that fills the tab with a view at its bottom, and hides and shows the bar.
        case nonScrolling
        /// Content that hides the bar from the start.
        case hiddenFromStart
        /// A `List` that never sets the bar's visibility.
        case plainList
        /// A `List` that sets the bar's visibility without hiding it.
        case listSettingVisibility
    }

    let content: Content
    @State var isHidden = false
    @State var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            tabContent(0)
                .tabItem { Label("First", systemImage: "star") }
                .tag(0)
            tabContent(1)
                .tabItem { Label("Second", systemImage: "heart") }
                .tag(1)
        }
    }

    @ViewBuilder private func tabContent(_ index: Int) -> some View {
        switch content {
        case .list:
            list(index)
                .toolbarVisibility(isHidden ? Visibility.hidden : Visibility.automatic, for: ToolbarPlacement.tabBar)
        case .nonScrolling:
            filler(index)
                .toolbarVisibility(isHidden ? Visibility.hidden : Visibility.automatic, for: ToolbarPlacement.tabBar)
        case .hiddenFromStart:
            filler(index)
                .toolbarVisibility(Visibility.hidden, for: ToolbarPlacement.tabBar)
        case .plainList:
            list(index)
        case .listSettingVisibility:
            list(index)
                .toolbarVisibility(Visibility.automatic, for: ToolbarPlacement.tabBar)
        }
    }

    private func filler(_ index: Int) -> some View {
        VStack(spacing: 0.0) {
            buttons
            Spacer()
            Text("Bottom \(index)")
                .frame(height: 40.0)
        }
    }

    private func list(_ index: Int) -> some View {
        List {
            ForEach(0..<60, id: \.self) { row in
                Text("Row \(row)")
                    .frame(height: 56.0)
            }
        }
        .listStyle(.plain)
        .overlay(alignment: .top) {
            buttons
        }
    }

    private var buttons: some View {
        HStack {
            Button("Toggle") {
                withAnimation(.easeInOut(duration: 0.25)) {
                    isHidden.toggle()
                }
            }
            Button("Next") {
                selection = 1
            }
        }
    }
}
#endif
