// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotDisplayed
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp
#endif

/// A lazy container next to other views in a `ScrollView` scrolls together with them.
final class LazySiblingScrollTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    #if SKIP
    func testLazyVGridScrollsWithSiblings() throws {
        assertScrollsTogether(.lazyVGrid)
    }

    func testLazyVStackScrollsWithSiblings() throws {
        assertScrollsTogether(.lazyVStack)
    }

    func testLazyHGridScrollsWithSiblings() throws {
        assertScrollsTogether(.lazyHGrid)
    }

    func testLazyHStackScrollsWithSiblings() throws {
        assertScrollsTogether(.lazyHStack)
    }

    func testLazyVGridInVStackScrollsWithSiblings() throws {
        assertScrollsTogether(.lazyVGridInVStack)
    }

    // The stack asks its children for their ideal height to know how much is left for the spacer
    func testLazyVGridScrollsWithASpacer() throws {
        assertScrollsTogether(.lazyVGridWithSpacer)
    }

    func testDraggingTheItemsScrollsTheSiblings() throws {
        composeRule.setContent { LazySiblingFixture(container: .lazyVGrid).Compose() }
        composeRule.onNodeWithTag("row-2").performTouchInput { swipeUp(startY: Float(0.0), endY: Float(-200.0) * density) }
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("header").assertIsNotDisplayed()
    }

    func testScrollViewReaderScrollsToLazyVGridItems() throws {
        assertReaderScrolls(.lazyVGrid)
    }

    func testScrollViewReaderScrollsToLazyVStackItems() throws {
        assertReaderScrolls(.lazyVStack)
    }

    // The ScrollView applies its margins to all of its content, so the lazy container must not apply them again
    func testContentMarginsApplyOnce() throws {
        composeRule.setContent { LazySiblingFixture(container: .lazyVStack, margin: 20.0).Compose() }
        composeRule.waitForIdle()
        XCTAssertEqual(bounds("header").top.value - bounds("scroller").top.value, Float(20.0), accuracy: Float(1.0))
        XCTAssertEqual(bounds("row-0").top.value - bounds("header").bottom.value, Float(0.0), accuracy: Float(1.0))
    }

    // A lazy container that is all of the content still lays out only what is on screen
    func testOnlyContentStaysLazy() throws {
        composeRule.setContent { LazySiblingFixture(container: .onlyLazyVStack).Compose() }
        composeRule.onNodeWithTag("row-0").assertIsDisplayed()
        composeRule.onNodeWithTag("row-49").assertDoesNotExist()
    }

    private func assertScrollsTogether(_ container: LazySiblingFixture.Container) {
        composeRule.setContent { LazySiblingFixture(container: container).Compose() }
        composeRule.onNodeWithTag("header").assertIsDisplayed()
        composeRule.onNodeWithTag("row-0").assertIsDisplayed()

        composeRule.onNodeWithTag("row-49").performScrollTo()
        composeRule.onNodeWithTag("row-49").assertIsDisplayed()
        composeRule.onNodeWithTag("header").assertIsNotDisplayed()

        composeRule.onNodeWithTag("footer").performScrollTo()
        composeRule.onNodeWithTag("footer").assertIsDisplayed()

        composeRule.onNodeWithTag("header").performScrollTo()
        composeRule.onNodeWithTag("header").assertIsDisplayed()
        composeRule.onNodeWithTag("footer").assertIsNotDisplayed()
    }

    private func assertReaderScrolls(_ container: LazySiblingFixture.Container) {
        composeRule.setContent { LazySiblingFixture(container: container).Compose() }
        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("header").assertIsNotDisplayed()
        XCTAssertEqual(bounds("row-30").top.value, bounds("scroller").top.value, accuracy: Float(1.0))
    }

    private func bounds(_ tag: String) -> androidx.compose.ui.unit.DpRect {
        return composeRule.onNodeWithTag(tag).getUnclippedBoundsInRoot()
    }
    #endif
}

/// Fifty 60pt items in a lazy container between a header and a footer, in a 300pt `ScrollView`.
struct LazySiblingFixture: View {
    enum Container {
        case lazyVGrid
        case lazyVStack
        case lazyHGrid
        case lazyHStack
        case lazyVGridInVStack
        case lazyVGridWithSpacer
        case onlyLazyVStack
    }

    let container: Container
    var margin: CGFloat = 0.0

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0.0) {
                Button("Go 30") { proxy.scrollTo(30, anchor: .top) }
                scroller
                    .contentMargins(.all, margin)
                    .accessibilityIdentifier("scroller")
                    .frame(width: 300.0, height: 300.0)
            }
        }
    }

    @ViewBuilder private var scroller: some View {
        switch container {
        case .lazyVGrid:
            ScrollView {
                box("header")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0.0) { items }
                box("footer")
            }
        case .lazyVStack:
            ScrollView {
                box("header")
                LazyVStack(spacing: 0.0) { items }
                box("footer")
            }
        case .lazyHGrid:
            ScrollView(.horizontal) {
                HStack(spacing: 0.0) {
                    box("header")
                    LazyHGrid(rows: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0.0) { items }
                    box("footer")
                }
            }
        case .lazyHStack:
            ScrollView(.horizontal) {
                HStack(spacing: 0.0) {
                    box("header")
                    LazyHStack(spacing: 0.0) { items }
                    box("footer")
                }
            }
        case .lazyVGridInVStack:
            ScrollView {
                VStack(spacing: 0.0) {
                    box("header")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0.0) { items }
                    box("footer")
                }
            }
        case .lazyVGridWithSpacer:
            ScrollView {
                VStack(spacing: 0.0) {
                    box("header")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0.0) { items }
                    Spacer()
                    box("footer")
                }
            }
        case .onlyLazyVStack:
            ScrollView {
                LazyVStack(spacing: 0.0) { items }
            }
        }
    }

    private var items: some View {
        ForEach(0..<50, id: \.self) { index in
            box("row-\(index)")
        }
    }

    private func box(_ name: String) -> some View {
        Color.red.frame(width: 60.0, height: 60.0).accessibilityIdentifier(name)
    }
}
