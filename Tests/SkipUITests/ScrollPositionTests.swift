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
import androidx.compose.ui.test.assertIsNotDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp

/// Verifies `scrollPosition(id:anchor:)`, `scrollPosition(_:anchor:)` and `ScrollViewReader` in each scroll container.
final class ScrollPositionTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testScrollPositionIDScrollsScrollView() throws {
        assertPositionIDScrolls(.scrollView)
    }

    func testScrollPositionIDScrollsLazyVStack() throws {
        assertPositionIDScrolls(.lazyVStack)
    }

    func testScrollPositionIDScrollsList() throws {
        assertPositionIDScrolls(.list)
    }

    func testScrollPositionIDScrollsLazyVGrid() throws {
        assertPositionIDScrolls(.lazyVGrid)
    }

    func testUserScrollWritesScrollPositionIDInScrollView() throws {
        assertUserScrollWritesID(.scrollView)
    }

    func testUserScrollWritesScrollPositionIDInLazyVStack() throws {
        assertUserScrollWritesID(.lazyVStack)
    }

    func testUserScrollWritesScrollPositionIDInList() throws {
        assertUserScrollWritesID(.list)
    }

    func testScrollPositionScrollsScrollViewToEdge() throws {
        assertPositionScrollsToEdge(.scrollView)
    }

    func testScrollPositionScrollsLazyVStackToEdge() throws {
        assertPositionScrollsToEdge(.lazyVStack)
    }

    func testScrollPositionScrollsListToEdge() throws {
        assertPositionScrollsToEdge(.list)
    }

    // The end edge's infinite offset must not overflow the index of a grid line
    func testScrollPositionScrollsLazyVGridToEdge() throws {
        assertPositionScrollsToEdge(.lazyVGrid)
    }

    func testScrollViewReaderScrollsScrollView() throws {
        composeRule.setContent { ScrollPositionFixture(container: .scrollView).Compose() }
        composeRule.onNodeWithText("Reader 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-30").assertIsDisplayed()
        composeRule.onNodeWithTag("row-0").assertIsNotDisplayed()
    }

    // As on iOS, a reader scrolls whichever of its scroll views holds the ID
    func testScrollViewReaderScrollsTheScrollViewHoldingTheID() throws {
        composeRule.setContent { ScrollPositionFixture(container: .lazyVStack, hasMenu: true).Compose() }
        composeRule.onNodeWithText("Reader 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-30").assertIsDisplayed()
        composeRule.onNodeWithTag("menu-0").assertIsDisplayed()
    }
}

private extension ScrollPositionTests {
    func assertUserScrollWritesID(_ container: ScrollPositionFixture.Container) {
        composeRule.setContent { ScrollPositionFixture(container: container).Compose() }
        composeRule.onNodeWithText("Top: none").assertExists()

        // A List tags both its container and its lazy column
        composeRule.onAllNodesWithTag("scroller").onFirst().performTouchInput { swipeUp() }
        composeRule.waitForIdle()
        // As on iOS, the user's scrolling writes the ID of the view at the top
        composeRule.onNodeWithText("Top: none").assertDoesNotExist()
        composeRule.onNodeWithText("Top: 0").assertDoesNotExist()
    }

    func assertPositionScrollsToEdge(_ container: ScrollPositionFixture.Container) {
        composeRule.setContent { ScrollPositionFixture(container: container, usesPosition: true).Compose() }
        composeRule.onNodeWithText("Bottom").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-49").assertIsDisplayed()

        composeRule.onNodeWithText("Top").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-0").assertIsDisplayed()
    }

    func assertPositionIDScrolls(_ container: ScrollPositionFixture.Container) {
        composeRule.setContent { ScrollPositionFixture(container: container).Compose() }
        composeRule.onNodeWithTag("row-0").assertIsDisplayed()

        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-30").assertIsDisplayed()
        composeRule.onNodeWithTag("row-0").assertIsNotDisplayed()
        composeRule.onNodeWithText("Top: 30").assertExists()

        composeRule.onNodeWithText("Go 2").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("row-2").assertIsDisplayed()
    }
}

/// Fifty 60pt rows in a scroll container, with buttons that set the scrolled-to ID or edge, or scroll a reader.
struct ScrollPositionFixture: View {
    enum Container {
        case scrollView
        case lazyVStack
        case lazyVGrid
        case list
    }

    let container: Container
    var hasMenu = false
    /// Whether the buttons set a `ScrollPosition` binding rather than an ID binding.
    var usesPosition = false
    @State var id: Int? = nil
    @State var position = ScrollPosition(idType: Int.self)

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0.0) {
                Text("Top: \(id == nil ? "none" : String(describing: id!))")
                HStack {
                    Button("Go 30") { id = 30 }
                    Button("Go 2") { id = 2 }
                    Button("Bottom") { position.scrollTo(edge: .bottom) }
                    Button("Top") { position.scrollTo(edge: .top) }
                    Button("Reader 30") { proxy.scrollTo(30, anchor: .top) }
                }
                if hasMenu {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(100..<110, id: \.self) { index in
                                Text("Menu \(index - 100)").accessibilityIdentifier("menu-\(index - 100)")
                            }
                        }
                    }
                }
                if usesPosition {
                    scroller
                        .accessibilityIdentifier("scroller")
                        .scrollPosition($position)
                        .frame(height: 300.0)
                } else {
                    scroller
                        .accessibilityIdentifier("scroller")
                        .scrollPosition(id: $id, anchor: .top)
                        .frame(height: 300.0)
                }
            }
        }
    }

    @ViewBuilder private var scroller: some View {
        switch container {
        case .scrollView:
            ScrollView {
                VStack(spacing: 0.0) {
                    rows
                }
            }
        case .lazyVStack:
            ScrollView {
                LazyVStack(spacing: 0.0) {
                    rows
                }
            }
        case .lazyVGrid:
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0.0) {
                    rows
                }
            }
        case .list:
            List {
                rows
            }
            .listStyle(.plain)
        }
    }

    private var rows: some View {
        ForEach(0..<50, id: \.self) { index in
            Text("Row \(index)")
                .frame(height: 60.0)
                .accessibilityIdentifier("row-\(index)")
        }
    }
}
#endif
