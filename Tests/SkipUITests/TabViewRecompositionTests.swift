// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick

/// Tab bar state (its visibility and measured height) must not re-evaluate the tabs' content. Each evaluation of a
/// tab's content builds fresh views, so it recomposes everything below it, which is costly in a real app.
final class TabViewRecompositionTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testTabBarKeepsSystemBackgroundAcrossRecompositions() throws {
        let probe = TabBarBackgroundProbe()
        install(TabBarBackgroundFixture(probe: probe))
        assertTabBar(visible: true)
        XCTAssertEqual(probe.isSystem, true)

        // Force the bar to reduce its preferences again while the grouped list remains selected.
        composeRule.runOnIdle { probe.tabBarHidden.wrappedValue = true }
        assertTabBar(visible: false)
        composeRule.runOnIdle {
            probe.isSystem = nil
            probe.tabBarHidden.wrappedValue = false
        }
        assertTabBar(visible: true)
        XCTAssertEqual(probe.isSystem, true)

        tap("Other")
        XCTAssertEqual(probe.isSystem, false)
        tap("Grouped")
        XCTAssertEqual(probe.isSystem, true)
    }

    func testTogglingTabBarVisibilityDoesNotReevaluateTabContent() throws {
        let tabBarHidden = State(initialValue: false)
        let counter = TabRecompositionCounter()
        install(TabRecompositionFixture(tabBarHidden: tabBarHidden, counter: counter))
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Root content").assertIsDisplayed()
        assertTabBar(visible: true)
        let initialCount = counter.rootBodyCount
        let initialTabCount = counter.tabBodyCount
        XCTAssertGreaterThan(initialCount, 0)

        composeRule.runOnIdle { tabBarHidden.wrappedValue = true }
        composeRule.waitForIdle()
        assertTabBar(visible: false)
        let hiddenCount = counter.rootBodyCount

        composeRule.runOnIdle { tabBarHidden.wrappedValue = false }
        composeRule.waitForIdle()
        assertTabBar(visible: true)
        let shownCount = counter.rootBodyCount

        XCTAssertEqual(hiddenCount, initialCount, "Hiding the tab bar re-evaluated the tab's content")
        XCTAssertEqual(shownCount, initialCount, "Showing the tab bar re-evaluated the tab's content")
        XCTAssertEqual(counter.tabBodyCount, initialTabCount, "Toggling the tab bar re-evaluated the tab's content")
    }

    func testPushingAndPoppingDoNotReevaluateTabContent() throws {
        let tabBarHidden = State(initialValue: false)
        let counter = TabRecompositionCounter()
        install(TabRecompositionFixture(tabBarHidden: tabBarHidden, counter: counter))
        composeRule.waitForIdle()
        assertTabBar(visible: true)
        let initialCount = counter.rootBodyCount
        let initialTabCount = counter.tabBodyCount

        tap("Open detail")
        composeRule.onNodeWithText("Detail content").assertIsDisplayed()
        assertTabBar(visible: false)
        let pushedCount = counter.rootBodyCount
        XCTAssertEqual(pushedCount, initialCount, "The tab bar hiding on push re-evaluated the root")

        tap("Back to root")
        composeRule.onNodeWithText("Root content").assertIsDisplayed()
        assertTabBar(visible: true)
        let poppedCount = counter.rootBodyCount

        // The root comes back into composition, so it is evaluated once, but the tab bar re-appearing must not
        // evaluate it again.
        XCTAssertLessThanOrEqual(poppedCount - pushedCount, 1, "Popping to the root re-evaluated it more than once")
        XCTAssertEqual(counter.tabBodyCount, initialTabCount, "The tab bar hiding or showing re-evaluated the tab's content")
    }

    func testChangingPageSelectionDoesNotReevaluateOtherPages() throws {
        let selection = State(initialValue: 0)
        let firstCounter = RecompositionCounter()
        let secondCounter = RecompositionCounter()
        install(PagedTabFixture(selection: selection, firstCounter: firstCounter, secondCounter: secondCounter))
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Page 0").assertIsDisplayed()
        let initialFirst = firstCounter.count
        XCTAssertGreaterThan(initialFirst, 0)

        composeRule.runOnIdle { selection.wrappedValue = 1 }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Page 1").assertIsDisplayed()
        XCTAssertEqual(firstCounter.count, initialFirst, "Selecting another page re-evaluated the first page (\(initialFirst) → \(firstCounter.count))")
        XCTAssertEqual(secondCounter.count, 1, "Selecting a page evaluated it more than once (expected 1, got \(secondCounter.count))")
    }

    /// Install under a `PresentationRoot`, as an app does, so that the tab bar's height reaches its content's safe area.
    private func install(_ view: any View) {
        composeRule.setContent { PresentationRoot(context: ComposeContext()) { context in view.Compose(context: context) } }
    }

    private func assertTabBar(visible: Bool) {
        composeRule.waitForIdle()
        let tabBar = composeRule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree: true)
        if visible {
            tabBar.assertIsDisplayed()
        } else {
            tabBar.assertDoesNotExist()
        }
    }

    private func tap(_ label: String) {
        composeRule.onNode(hasText(label).and(hasClickAction())).performClick()
        composeRule.waitForIdle()
    }
}

final class TabBarBackgroundProbe {
    let tabBarHidden = State(initialValue: false)
    var isSystem: Bool? = nil
}

struct TabBarBackgroundFixture: View {
    let probe: TabBarBackgroundProbe

    var body: some View {
        TabView {
            List { TabBarVisibilityToggle(tabBarHidden: probe.tabBarHidden) }
                .listStyle(.grouped)
                .tabItem { Label("Grouped", systemImage: "house") }
            Text("Second")
                .tabItem { Label("Other", systemImage: "gear") }
        }
        .material3NavigationBar { options in
            let isSystem = options.containerColor == Color.systemBarBackground.colorImpl()
            SideEffect { probe.isSystem = isSystem }
            return options
        }
    }
}

/// A paged tab view whose pages count their evaluations, with a selection bound to state outside it.
struct PagedTabFixture: View {
    let selection: State<Int>
    let firstCounter: RecompositionCounter
    let secondCounter: RecompositionCounter

    var body: some View {
        TabView(selection: selection.projectedValue) {
            CountedPage(index: 0, counter: firstCounter).tag(0)
            CountedPage(index: 1, counter: secondCounter).tag(1)
        }
        .tabViewStyle(.page)
    }
}

struct CountedPage: View {
    let index: Int
    let counter: RecompositionCounter

    var body: some View {
        let _ = { counter.count += 1 }()
        Text("Page \(index)")
    }
}

final class TabRecompositionCounter {
    var tabBodyCount = 0
    var rootBodyCount = 0
}

/// A tab with a navigation stack whose root counts its body evaluations. Only `TabBarVisibilityToggle` reads
/// `tabBarHidden`, so changing it should recompose that view and the tab bar, not the root.
struct TabRecompositionFixture: View {
    let tabBarHidden: State<Bool>
    let counter: TabRecompositionCounter

    var body: some View {
        TabView {
            TabRecompositionTab(tabBarHidden: tabBarHidden, counter: counter)
            .tabItem { Label("Main", systemImage: "house") }
            Text("Other content")
                .tabItem { Label("Other", systemImage: "gear") }
        }
    }
}

struct TabRecompositionTab: View {
    let tabBarHidden: State<Bool>
    let counter: TabRecompositionCounter

    var body: some View {
        let _ = { counter.tabBodyCount += 1 }()
        NavigationStack {
            TabRecompositionRoot(tabBarHidden: tabBarHidden, counter: counter)
                .navigationDestination(for: Int.self) { _ in
                    TabRecompositionDetail()
                }
        }
    }
}

struct TabRecompositionRoot: View {
    let tabBarHidden: State<Bool>
    let counter: TabRecompositionCounter

    var body: some View {
        let _ = { counter.rootBodyCount += 1 }()
        VStack {
            Text("Root content")
            TabBarVisibilityToggle(tabBarHidden: tabBarHidden)
            NavigationLink("Open detail", value: 1)
        }
    }
}

struct TabBarVisibilityToggle: View {
    let tabBarHidden: State<Bool>

    var body: some View {
        Text("Toggle")
            .toolbar(tabBarHidden.wrappedValue ? .hidden : .visible, for: .tabBar)
    }
}

struct TabRecompositionDetail: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack {
            Text("Detail content")
            Button("Back to root") { dismiss() }
        }
        .toolbar(.hidden, for: .tabBar)
    }
}
#endif
