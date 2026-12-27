// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp

/// A container's own state, such as its bars, their preferences and sizes, or its scroll position, must not
/// re-evaluate the content it holds. Each evaluation builds fresh views, which recompose everything beneath them, so
/// in a real app it is costly.
///
/// Each scenario counts the body evaluations of a view in the container. Only a small child view reads the state the
/// test changes, so the counted view has no reason of its own to evaluate again.
final class ContainerRecompositionTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testInitialListRowBodyEvaluations() throws {
        let items = (0..<5).map { CountedListItem(id: $0) }
        install(List {
            ForEach(items) { item in
                CountedListRow(item: item)
            }
        })
        for item in items {
            composeRule.onNodeWithText("Item \(item.id)").assertIsDisplayed()
            // Lazy ForEach inspects its first row to decide whether to unroll.
            // Placing the list should not evaluate any visible row again.
            XCTAssertGreaterThanOrEqual(item.counter.count, 1)
            XCTAssertLessThanOrEqual(item.counter.count, item.id == 0 ? 2 : 1, "Item \(item.id)")
        }
    }

    func testTabbedStackRootEvaluatesOnceAtLaunch() throws {
        let counter = RecompositionCounter()
        install(TabbedStackFixture(counter: counter))
        composeRule.onNodeWithText("Counted content").assertIsDisplayed()
        XCTAssertEqual(counter.count, 1, "Launching evaluated the stack's root more than once (expected 1, got \(counter.count))")
    }

    func testSwitchingTabsReevaluatesStackRootOnlyOnReturn() throws {
        let counter = RecompositionCounter()
        install(TabbedStackFixture(counter: counter))
        let initial = counter.count

        tap("Other")
        composeRule.onNodeWithText("Other content").assertIsDisplayed()
        XCTAssertEqual(counter.count, initial, "Switching away re-evaluated the tab's stack root (\(initial) → \(counter.count))")

        tap("Main")
        composeRule.onNodeWithText("Counted content").assertIsDisplayed()
        // The tab comes back into composition, so its root is evaluated once
        XCTAssertLessThanOrEqual(counter.count - initial, 1, "Switching back re-evaluated the tab's stack root more than once (\(initial) → \(counter.count))")
    }

    func testNavigationTitleChangeDoesNotReevaluateStackContent() throws {
        let flag = State(initialValue: false)
        let counter = RecompositionCounter()
        install(StackFixture(counter: counter) { TitleToggle(flag: flag) })
        composeRule.onNodeWithText("Title off").assertIsDisplayed()
        let initial = counter.count

        composeRule.runOnIdle { flag.wrappedValue = true }
        composeRule.onNodeWithText("Title on").assertIsDisplayed()
        XCTAssertEqual(counter.count, initial, "Changing the navigation title re-evaluated the stack's content (\(initial) → \(counter.count))")
    }

    func testToolbarContentChangeDoesNotReevaluateStackContent() throws {
        let flag = State(initialValue: false)
        let counter = RecompositionCounter()
        install(StackFixture(counter: counter) { ToolbarItemToggle(flag: flag) })
        composeRule.onNodeWithText("Item off").assertIsDisplayed()
        let initial = counter.count

        composeRule.runOnIdle { flag.wrappedValue = true }
        composeRule.onNodeWithText("Item on").assertIsDisplayed()
        XCTAssertEqual(counter.count, initial, "Changing toolbar content re-evaluated the stack's content (\(initial) → \(counter.count))")
    }

    func testNavigationBarVisibilityChangeDoesNotReevaluateStackContent() throws {
        let flag = State(initialValue: false)
        let counter = RecompositionCounter()
        install(StackFixture(counter: counter) { NavigationBarToggle(flag: flag) })
        composeRule.onNodeWithText("Stack title").assertIsDisplayed()
        let initial = counter.count

        composeRule.runOnIdle { flag.wrappedValue = true }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Stack title").assertDoesNotExist()
        let hidden = counter.count
        composeRule.runOnIdle { flag.wrappedValue = false }
        composeRule.onNodeWithText("Stack title").assertIsDisplayed()
        XCTAssertEqual(hidden, initial, "Hiding the navigation bar re-evaluated the stack's content (\(initial) → \(hidden))")
        XCTAssertEqual(counter.count, initial, "Showing the navigation bar re-evaluated the stack's content (\(initial) → \(counter.count))")
    }

    func testPushAndPopReevaluateStackRootOnlyOnReturn() throws {
        let counter = RecompositionCounter()
        install(StackFixture(counter: counter) { EmptyView() })
        let initial = counter.count

        tap("Push")
        composeRule.onNodeWithText("Pushed content").assertIsDisplayed()
        XCTAssertEqual(counter.count, initial, "Pushing re-evaluated the stack's root (\(initial) → \(counter.count))")

        tap("Pop")
        composeRule.onNodeWithText("Push").assertIsDisplayed()
        // The root comes back into composition, so it is evaluated once
        XCTAssertLessThanOrEqual(counter.count - initial, 1, "Popping re-evaluated the stack's root more than once (\(initial) → \(counter.count))")
    }

    func testCollapsingLargeTitleDoesNotReevaluateStackContent() throws {
        let counter = RecompositionCounter()
        install(ScrollingStackFixture(counter: counter))
        composeRule.onNodeWithText("Row 0").assertIsDisplayed()
        let initial = counter.count

        let titleBounds = largeTitleBounds()
        // Collapsing the title can take the whole swipe, so check the title rather than the content
        swipeUp("Row 0", verifyScrolled: false)
        XCTAssertNotEqual(largeTitleBounds(), titleBounds, "The large title did not collapse")
        XCTAssertEqual(counter.count, initial, "Scrolling under a large title re-evaluated the stack's content (\(initial) → \(counter.count))")
    }

    func testCollapsingLargeTitleDoesNotReevaluateListContent() throws {
        let counter = RecompositionCounter()
        let headerCounter = RecompositionCounter()
        install(ScrollingStackFixture(counter: counter, headerCounter: headerCounter, isList: true))
        composeRule.onNodeWithText("Header").assertIsDisplayed()
        let initial = counter.count
        let initialHeader = headerCounter.count

        let titleBounds = largeTitleBounds()
        swipeUp("Header", verifyScrolled: false)
        XCTAssertNotEqual(largeTitleBounds(), titleBounds, "The large title did not collapse")
        XCTAssertEqual(counter.count, initial, "Scrolling a list under a large title re-evaluated the stack's content (\(initial) → \(counter.count))")
        XCTAssertEqual(headerCounter.count, initialHeader, "Scrolling a list under a large title re-evaluated its rows (\(initialHeader) → \(headerCounter.count))")
    }

    func testPreferredColorSchemeChangeReevaluatesContentAtMostOnce() throws {
        let flag = State(initialValue: false)
        let counter = RecompositionCounter()
        install(CountedContent(counter: counter) { ColorSchemeToggle(flag: flag) })
        composeRule.onNodeWithText("Light").assertIsDisplayed()
        composeRule.onNodeWithText("Applied light").assertIsDisplayed()
        let initial = counter.count
        XCTAssertEqual(initial, 1, "Contributing a preferred color scheme at launch re-evaluated the content (expected 1, got \(initial))")

        composeRule.runOnIdle { flag.wrappedValue = true }
        composeRule.onNodeWithText("Dark").assertIsDisplayed()
        composeRule.onNodeWithText("Applied dark").assertIsDisplayed()
        // Colors are in the environment, which the content reads, so a new scheme may re-evaluate it once
        XCTAssertLessThanOrEqual(counter.count - initial, 1, "Changing the color scheme re-evaluated the content more than once (\(initial) → \(counter.count))")
    }

    func testMaterialColorSchemeCustomizationFollowsItsState() throws {
        let isRed = mutableStateOf(false)
        composeRule.setContent {
            Material3ColorScheme({ scheme, _ in scheme.copy(background: isRed.value ? androidx.compose.ui.graphics.Color.Red : androidx.compose.ui.graphics.Color.Blue) }) {
                PresentationRoot(defaultColorScheme: ColorScheme.light, context: ComposeContext()) { context in BackgroundProbe().Compose(context: context) }
            }
        }
        composeRule.onNodeWithText("Blue background").assertIsDisplayed()

        composeRule.runOnIdle { isRed.value = true }
        composeRule.onNodeWithText("Red background").assertIsDisplayed()
    }

    func testPresentingSheetDoesNotReevaluatePresenterContent() throws {
        let isPresented = State(initialValue: false)
        let counter = RecompositionCounter()
        let sheetCounter = RecompositionCounter()
        install(CountedContent(counter: counter) { SheetPresenter(isPresented: isPresented, counter: sheetCounter) })
        composeRule.onNodeWithText("Presenter").assertIsDisplayed()
        let initial = counter.count

        composeRule.runOnIdle { isPresented.wrappedValue = true }
        composeRule.onNodeWithText("Sheet content").assertIsDisplayed()
        XCTAssertEqual(counter.count, initial, "Presenting a sheet re-evaluated the presenter's content (\(initial) → \(counter.count))")
        XCTAssertEqual(sheetCounter.count, 1, "Presenting a sheet evaluated its content more than once (expected 1, got \(sheetCounter.count))")

        composeRule.runOnIdle { isPresented.wrappedValue = false }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Sheet content").assertDoesNotExist()
        XCTAssertEqual(counter.count, initial, "Dismissing a sheet re-evaluated the presenter's content (\(initial) → \(counter.count))")
    }

    func testNavigationTitleChangeInSheetDoesNotReevaluateSheetContent() throws {
        let flag = State(initialValue: false)
        let counter = RecompositionCounter()
        install(SheetStackFixture(flag: flag, counter: counter))
        composeRule.onNodeWithText("Title off").assertIsDisplayed()
        let initial = counter.count

        composeRule.runOnIdle { flag.wrappedValue = true }
        composeRule.onNodeWithText("Title on").assertIsDisplayed()
        XCTAssertEqual(counter.count, initial, "Changing the navigation title in a sheet re-evaluated its content (\(initial) → \(counter.count))")
    }

    func testScrollingScrollViewDoesNotReevaluateContent() throws {
        let counter = RecompositionCounter()
        install(ScrollContainerFixture(container: .scrollView, counter: counter))
        composeRule.onNodeWithText("Header").assertIsDisplayed()
        let initial = counter.count

        swipeUp("Header")
        XCTAssertEqual(counter.count, initial, "Scrolling re-evaluated the scroll view's content (\(initial) → \(counter.count))")
    }

    func testScrollingLazyVStackDoesNotReevaluateContent() throws {
        let counter = RecompositionCounter()
        install(ScrollContainerFixture(container: .lazyVStack, counter: counter))
        composeRule.onNodeWithText("Header").assertIsDisplayed()
        let initial = counter.count

        swipeUp("Header")
        XCTAssertEqual(counter.count, initial, "Scrolling re-evaluated the lazy stack's content (\(initial) → \(counter.count))")
    }

    func testScrollingListDoesNotReevaluateContent() throws {
        let counter = RecompositionCounter()
        install(ScrollContainerFixture(container: .list, counter: counter))
        composeRule.onNodeWithText("Header").assertIsDisplayed()
        let initial = counter.count

        swipeUp("Header")
        XCTAssertEqual(counter.count, initial, "Scrolling re-evaluated the list's content (\(initial) → \(counter.count))")
    }

    func testScrollingFormDoesNotReevaluateContent() throws {
        let counter = RecompositionCounter()
        install(ScrollContainerFixture(container: .form, counter: counter))
        composeRule.onNodeWithText("Header").assertIsDisplayed()
        let initial = counter.count

        swipeUp("Header")
        XCTAssertEqual(counter.count, initial, "Scrolling re-evaluated the form's content (\(initial) → \(counter.count))")
    }

    func testSelectingSidebarLinkDoesNotReevaluateSidebar() throws {
        let flag = State(initialValue: false)
        let sidebarCounter = RecompositionCounter()
        let detailCounter = RecompositionCounter()
        installWide(SplitFixture(flag: flag, sidebarCounter: sidebarCounter, detailCounter: detailCounter))
        composeRule.onNodeWithText("Placeholder").assertIsDisplayed()
        let initial = sidebarCounter.count

        Thread.sleep(forTimeInterval: 0.4) // NavigationLink throttles taps
        tap("Sidebar Row")
        composeRule.onNodeWithText("Detail 7").assertIsDisplayed()
        XCTAssertEqual(sidebarCounter.count, initial, "Showing a detail re-evaluated the sidebar (\(initial) → \(sidebarCounter.count))")
    }

    func testDetailTitleChangeDoesNotReevaluateColumns() throws {
        let flag = State(initialValue: false)
        let sidebarCounter = RecompositionCounter()
        let detailCounter = RecompositionCounter()
        installWide(SplitFixture(flag: flag, sidebarCounter: sidebarCounter, detailCounter: detailCounter))
        composeRule.onNodeWithText("Title off").assertIsDisplayed()
        let initialSidebar = sidebarCounter.count
        let initialDetail = detailCounter.count

        composeRule.runOnIdle { flag.wrappedValue = true }
        composeRule.onNodeWithText("Title on").assertIsDisplayed()
        XCTAssertEqual(sidebarCounter.count, initialSidebar, "Changing the detail's title re-evaluated the sidebar (\(initialSidebar) → \(sidebarCounter.count))")
        XCTAssertEqual(detailCounter.count, initialDetail, "Changing the detail's title re-evaluated the detail (\(initialDetail) → \(detailCounter.count))")
    }

    /// Install in a window wide enough for a split view to show its columns side by side.
    private func installWide(_ view: any View) {
        let windowInfo = ResizableWindowInfo(widthDp: mutableStateOf(1000), heightDp: 800)
        composeRule.setContent {
            CompositionLocalProvider(LocalDensity.provides(Density(Float(2.0))), LocalWindowInfo.provides(windowInfo)) {
                Box(modifier: Modifier.size(1000.dp, 800.dp)) {
                    PresentationRoot(defaultColorScheme: ColorScheme.light, context: remember { ComposeContext() }) { context in view.Compose(context: context) }
                }
            }
        }
        composeRule.waitForIdle()
    }

    /// Install under a `PresentationRoot` with a default color scheme, as an app's `Main.kt` does, so that containers
    /// get a safe area.
    private func install(_ view: any View) {
        composeRule.setContent { PresentationRoot(defaultColorScheme: ColorScheme.light, context: ComposeContext()) { context in view.Compose(context: context) } }
        composeRule.waitForIdle()
    }

    /// The bounds of the large top bar's titles, which move as it collapses.
    private func largeTitleBounds() -> String {
        return composeRule.onAllNodesWithText("Large title", useUnmergedTree: true).fetchSemanticsNodes().map { $0.boundsInRoot.toString() }.joinToString()
    }

    private func tap(_ label: String) {
        composeRule.onNode(hasText(label).and(hasClickAction())).performClick()
        composeRule.waitForIdle()
    }

    /// Swipe up 100dp, so that the first item of a lazy container stays on screen, and optionally check that it scrolled.
    private func swipeUp(_ text: String, verifyScrolled: Bool = true) {
        let top = composeRule.onNodeWithText(text).fetchSemanticsNode().boundsInRoot.top
        // SKIP INSERT: composeRule.onNodeWithText(text).performTouchInput { swipeUp(startY = centerY, endY = centerY - 100.dp.toPx()) }
        composeRule.waitForIdle()
        if verifyScrolled {
            let scrolledTop = composeRule.onNodeWithText(text).fetchSemanticsNode().boundsInRoot.top
            XCTAssertLessThan(scrolledTop, top, "The swipe did not scroll")
        }
    }
}

final class RecompositionCounter {
    var count = 0
}

private struct CountedListItem: Identifiable {
    let id: Int
    let counter = RecompositionCounter()
}

private struct CountedListRow: View {
    let item: CountedListItem

    var body: some View {
        let _ = { item.counter.count += 1 }()
        HStack {
            Text("Item \(item.id)")
        }
    }
}

/// Counts its body evaluations, which happen whenever an enclosing container evaluates its content.
struct CountedContent: View {
    let counter: RecompositionCounter
    let trigger: () -> any View

    init(counter: RecompositionCounter, @ViewBuilder trigger: @escaping () -> any View) {
        self.counter = counter
        self.trigger = trigger
    }

    var body: some View {
        let _ = { counter.count += 1 }()
        VStack {
            Text("Counted content")
            trigger()
        }
    }
}

/// A navigation stack whose root counts its evaluations, and which can push a destination.
struct StackFixture: View {
    let counter: RecompositionCounter
    let trigger: () -> any View

    init(counter: RecompositionCounter, @ViewBuilder trigger: @escaping () -> any View) {
        self.counter = counter
        self.trigger = trigger
    }

    var body: some View {
        NavigationStack {
            StackRoot(counter: counter, trigger: trigger)
                .navigationDestination(for: Int.self) { _ in
                    PushedContent()
                }
        }
    }
}

struct StackRoot: View {
    let counter: RecompositionCounter
    let trigger: () -> any View

    var body: some View {
        let _ = { counter.count += 1 }()
        VStack {
            Text("Counted content")
            trigger()
            NavigationLink("Push", value: 1)
        }
        .navigationTitle("Stack title")
    }
}

struct PushedContent: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack {
            Text("Pushed content")
            Button("Pop") { dismiss() }
        }
    }
}

/// A tab bar whose first tab holds a navigation stack, as in a typical app, with a preferred color scheme that matches the
/// default.
struct TabbedStackFixture: View {
    let counter: RecompositionCounter

    var body: some View {
        TabView {
            StackFixture(counter: counter) { EmptyView() }
                .tabItem { Label("Main", systemImage: "house") }
            Text("Other content")
                .tabItem { Label("Other", systemImage: "gear") }
        }
        .preferredColorScheme(.light)
    }
}

struct TitleToggle: View {
    let flag: State<Bool>

    var body: some View {
        let isOn = flag.wrappedValue
        Text(isOn ? "Label on" : "Label off")
            .navigationTitle(isOn ? "Title on" : "Title off")
    }
}

struct ToolbarItemToggle: View {
    let flag: State<Bool>

    var body: some View {
        let isOn = flag.wrappedValue
        Text("Toolbar")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Text(isOn ? "Item on" : "Item off")
                }
            }
    }
}

struct NavigationBarToggle: View {
    let flag: State<Bool>

    var body: some View {
        Text("Bar")
            .toolbar(flag.wrappedValue ? .hidden : .visible, for: .navigationBar)
    }
}

struct ColorSchemeToggle: View {
    let flag: State<Bool>

    var body: some View {
        let isDark = flag.wrappedValue
        VStack {
            Text(isDark ? "Dark" : "Light")
            AppliedColorScheme()
        }
        .preferredColorScheme(isDark ? .dark : .light)
    }
}

/// Shows the color scheme that the environment derives from the applied material colors.
struct AppliedColorScheme: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Text(colorScheme == .dark ? "Applied dark" : "Applied light")
    }
}

/// Shows whether the applied material background is red or blue.
struct BackgroundProbe: View {
    var body: some View {
        let background = MaterialTheme.colorScheme.background
        Text(background == androidx.compose.ui.graphics.Color.Red ? "Red background" : background == androidx.compose.ui.graphics.Color.Blue ? "Blue background" : "Other background")
    }
}

/// A split view whose sidebar links to a detail. Only the toggle views read `flag`.
struct SplitFixture: View {
    let flag: State<Bool>
    let sidebarCounter: RecompositionCounter
    let detailCounter: RecompositionCounter

    var body: some View {
        NavigationSplitView {
            SplitSidebar(counter: sidebarCounter)
                .navigationDestination(for: Int.self) { Text("Detail \($0)") }
        } detail: {
            SplitPlaceholder(flag: flag, counter: detailCounter)
        }
    }
}

struct SplitSidebar: View {
    let counter: RecompositionCounter

    var body: some View {
        let _ = { counter.count += 1 }()
        List {
            NavigationLink("Sidebar Row", value: 7)
        }
    }
}

struct SplitPlaceholder: View {
    let flag: State<Bool>
    let counter: RecompositionCounter

    var body: some View {
        let _ = { counter.count += 1 }()
        VStack {
            Text("Placeholder")
            TitleToggle(flag: flag)
        }
    }
}

/// A large-title stack whose root scrolls, so that scrolling collapses the title.
struct ScrollingStackFixture: View {
    let counter: RecompositionCounter
    var headerCounter = RecompositionCounter()
    var isList = false

    var body: some View {
        NavigationStack {
            ScrollingStackRoot(counter: counter, headerCounter: headerCounter, isList: isList)
                .navigationTitle("Large title")
                .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct ScrollingStackRoot: View {
    let counter: RecompositionCounter
    let headerCounter: RecompositionCounter
    let isList: Bool

    var body: some View {
        let _ = { counter.count += 1 }()
        if isList {
            List {
                ScrollHeader(counter: headerCounter)
                ForEach(0..<60) { index in
                    Text("Row \(index)")
                }
            }
        } else {
            ScrollView {
                VStack {
                    ForEach(0..<60) { index in
                        Text("Row \(index)")
                            .frame(height: 40.0)
                    }
                }
            }
        }
    }
}

struct SheetPresenter: View {
    let isPresented: State<Bool>
    let counter: RecompositionCounter

    var body: some View {
        Text("Presenter")
            .sheet(isPresented: Binding(get: { isPresented.wrappedValue }, set: { isPresented.wrappedValue = $0 })) {
                SheetContent(counter: counter)
            }
    }
}

struct SheetContent: View {
    let counter: RecompositionCounter

    var body: some View {
        let _ = { counter.count += 1 }()
        Text("Sheet content")
    }
}

/// A sheet, presented from the start, holding a navigation stack whose title a child changes.
struct SheetStackFixture: View {
    let flag: State<Bool>
    let counter: RecompositionCounter
    @State var isPresented = true

    var body: some View {
        Text("Presenter")
            .sheet(isPresented: $isPresented) {
                NavigationStack {
                    StackRoot(counter: counter) { TitleToggle(flag: flag) }
                }
            }
    }
}

/// A scrolling container whose header counts its evaluations, followed by enough rows to scroll.
struct ScrollContainerFixture: View {
    enum Container {
        case scrollView
        case lazyVStack
        case list
        case form
    }

    let container: Container
    let counter: RecompositionCounter

    var body: some View {
        switch container {
        case .scrollView:
            ScrollView {
                VStack {
                    ScrollHeader(counter: counter)
                    ForEach(0..<60) { index in
                        Text("Row \(index)").frame(height: 40.0)
                    }
                }
            }
        case .lazyVStack:
            ScrollView {
                LazyVStack {
                    ScrollHeader(counter: counter)
                    ForEach(0..<60) { index in
                        Text("Row \(index)").frame(height: 40.0)
                    }
                }
            }
        case .list:
            List {
                ScrollHeader(counter: counter)
                ForEach(0..<60) { index in
                    Text("Row \(index)")
                }
            }
        case .form:
            Form {
                ScrollHeader(counter: counter)
                ForEach(0..<60) { index in
                    Text("Row \(index)")
                }
            }
        }
    }
}

/// The first item of a scrolling container. It is tall enough that a small swipe keeps it on screen.
struct ScrollHeader: View {
    let counter: RecompositionCounter

    var body: some View {
        let _ = { counter.count += 1 }()
        Text("Header").frame(height: 300.0)
    }
}
#endif
