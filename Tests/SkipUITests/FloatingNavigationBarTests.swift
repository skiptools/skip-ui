// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.getBoundsInRoot
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick

/// Verifies that a navigation bar hidden with `toolbarVisibility` after it has shown floats over its content.
final class FloatingNavigationBarTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testListRowKeepsItsPositionAcrossHideAndShow() throws {
        install(FloatingNavigationBarFixture(content: .list))
        let shownTop = top(of: "Row 5")

        composeRule.onNodeWithText("Toggle").performClick()
        settle()
        XCTAssertEqual(top(of: "Row 5"), shownTop, accuracy: 0.5)

        composeRule.onNodeWithText("Toggle").performClick()
        settle()
        XCTAssertEqual(top(of: "Row 5"), shownTop, accuracy: 0.5)
    }

    func testNonScrollingContentTakesBackTheSpaceOfAHiddenBar() throws {
        install(FloatingNavigationBarFixture(content: .nonScrolling))
        let shownTop = top(of: "Top")
        XCTAssertGreaterThan(shownTop, 40.0)

        composeRule.onNodeWithText("Toggle").performClick()
        settle()
        // Without the bar's 64 points
        XCTAssertEqual(top(of: "Top"), shownTop - 64.0, accuracy: 0.5)

        composeRule.onNodeWithText("Toggle").performClick()
        settle()
        XCTAssertEqual(top(of: "Top"), shownTop, accuracy: 0.5)
    }

    func testBarHiddenFromTheStartReservesNoSpace() throws {
        install(FloatingNavigationBarFixture(content: .hiddenFromStart))
        // The text is centered in its 56 point row, which starts at the top
        XCTAssertEqual(top(of: "Row 0"), top(of: "Row 1") - 56.0, accuracy: 0.5)
        XCTAssertLessThan(top(of: "Row 0"), 28.0)
        XCTAssertEqual(composeRule.onAllNodesWithText("Title").fetchSemanticsNodes().size, 0)
    }

    func testHiddenBarIsRemovedFromSemantics() throws {
        install(FloatingNavigationBarFixture(content: .list))
        XCTAssertGreaterThan(composeRule.onAllNodesWithText("Title").fetchSemanticsNodes().size, 0)

        composeRule.onNodeWithText("Toggle").performClick()
        settle()
        XCTAssertEqual(composeRule.onAllNodesWithText("Title").fetchSemanticsNodes().size, 0)

        composeRule.onNodeWithText("Toggle").performClick()
        settle()
        XCTAssertGreaterThan(composeRule.onAllNodesWithText("Title").fetchSemanticsNodes().size, 0)
    }

    func testScrollViewReaderReachesListUnderHorizontalMenu() throws {
        install(FloatingNavigationBarFixture(content: .menuOverList))

        composeRule.onNodeWithText("Go 40").performClick()
        settle()
        composeRule.onNodeWithText("Row 40").assertIsDisplayed()
    }

    func testScrollViewUnderVisibleBarKeepsItsInsetsUnlessContentSetsVisibility() throws {
        let recorder = ScrollInsetRecorder()
        install(ScrollInsetUnderBarFixture(recorder: recorder, setsVisibility: false))
        // The scroll view starts below the bar, as before floating bars, so its first row is at its top
        XCTAssertLessThan(top(of: "Row 0") - scrollerTop(), 28.0)
        // The inset never changes from zero, so the action is never called
        XCTAssertEqual(recorder.insetTop ?? 0.0, 0.0, accuracy: 0.5)
    }

    func testScrollViewRunsBeneathVisibleBarWhenContentSetsVisibility() throws {
        let recorder = ScrollInsetRecorder()
        install(ScrollInsetUnderBarFixture(recorder: recorder, setsVisibility: true))
        // Content that may hide the bar scrolls beneath it from the start, insetting its content by the bar's 64 points
        XCTAssertGreaterThan(top(of: "Row 0") - scrollerTop(), 64.0)
        XCTAssertEqual(recorder.insetTop ?? -1.0, 64.0, accuracy: 1.0)
    }

    /// Shows the fixture in a presentation root, which gives the navigation stack a safe area as in an app.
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

    /// The top of the scroll container, in points, unclipped, unlike its bounds.
    private func scrollerTop() -> Double {
        return Double(composeRule.onNode(hasScrollToIndexAction()).getUnclippedBoundsInRoot().top.value)
    }

    private func top(of text: String) -> Double {
        return Double(composeRule.onNodeWithText(text).getBoundsInRoot().top.value)
    }
}

/// Records the top content inset a scroll view reports.
final class ScrollInsetRecorder {
    var insetTop: Double?
}

/// A `List` under a visible inline navigation bar, optionally setting the bar's visibility as content that hides it does.
struct ScrollInsetUnderBarFixture: View {
    let recorder: ScrollInsetRecorder
    let setsVisibility: Bool

    var body: some View {
        NavigationStack {
            if setsVisibility {
                list.toolbarVisibility(Visibility.automatic, for: ToolbarPlacement.navigationBar)
            } else {
                list
            }
        }
    }

    private var list: some View {
        List {
            ForEach(0..<60, id: \.self) { index in
                Text("Row \(index)")
                    .frame(height: 56.0)
            }
        }
        .listStyle(.plain)
        .onScrollGeometryChange(for: Double.self, of: { $0.contentInsets.top }) { _, newValue in
            recorder.insetTop = newValue
        }
        .navigationTitle("Title")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Content in a `NavigationStack` with an inline title, with a button that hides and shows the navigation bar.
struct FloatingNavigationBarFixture: View {
    enum Content {
        case list
        case nonScrolling
        case hiddenFromStart
        case menuOverList
    }

    let content: Content
    @State var isHidden = false

    var body: some View {
        NavigationStack {
            stackContent
                .toolbarVisibility(content == .hiddenFromStart || isHidden ? Visibility.hidden : Visibility.automatic, for: ToolbarPlacement.navigationBar)
                .navigationTitle("Title")
                .navigationBarTitleDisplayMode(.inline)
        }
    }

    @ViewBuilder private var stackContent: some View {
        switch content {
        case .list:
            List {
                rows
            }
            .listStyle(.plain)
            .overlay(alignment: .bottom) {
                toggle
            }
        case .nonScrolling:
            VStack(spacing: 0.0) {
                Text("Top")
                    .frame(height: 40.0)
                Spacer()
                toggle
            }
        case .hiddenFromStart:
            ScrollView {
                VStack(spacing: 0.0) {
                    rows
                }
            }
        case .menuOverList:
            ScrollViewReader { proxy in
                VStack(spacing: 0.0) {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(0..<20, id: \.self) { index in
                                Text("Menu \(index)")
                            }
                        }
                    }
                    .frame(height: 40.0)
                    List {
                        rows
                    }
                    .listStyle(.plain)
                }
                .overlay(alignment: .bottom) {
                    Button("Go 40") {
                        proxy.scrollTo(40, anchor: UnitPoint.top)
                    }
                }
            }
        }
    }

    private var toggle: some View {
        Button("Toggle") {
            withAnimation(.easeInOut(duration: 0.25)) {
                isHidden.toggle()
            }
        }
    }

    private var rows: some View {
        ForEach(0..<60, id: \.self) { index in
            Text("Row \(index)")
                .frame(height: 56.0)
                .id(index)
        }
    }
}
#endif
