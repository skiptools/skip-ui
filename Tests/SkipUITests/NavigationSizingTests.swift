// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText

final class NavigationSizingTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testStackInUnboundedVerticalContainer() throws {
        composeRule.setContent {
            ScrollView {
                VStack {
                    NavigationStack { Text("Stack") }
                }
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("Stack").assertIsDisplayed()
    }


    func testStackInUnboundedHorizontalContainer() {
        composeRule.setContent {
            ScrollView(.horizontal) {
                HStack {
                    NavigationStack { Text("Stack") }
                }
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("Stack").assertIsDisplayed()
    }


    func testStackInTwoAxisScrollView() {
        composeRule.setContent {
            ScrollView([.horizontal, .vertical]) {
                VStack {
                    NavigationStack { Text("Stack") }
                }
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("Stack").assertIsDisplayed()
    }


    // SwiftUI on iOS 18.6 and 27.3 selects either unframed container even when
    // the available space is smaller than the window. An explicit frame still counts.
    func testStackInSmallParent() { checkFit() }

    func testBoundedChoiceInsideScrollView() {
        composeRule.setContent {
            ScrollView {
                ViewThatFits {
                    NavigationStack { Text("First") }
                    Text("Fallback")
                }.frame(width: 220, height: 260)
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("First").assertIsDisplayed()
    }

    func testStackWithLargeContent() {
        composeRule.setContent {
            ViewThatFits {
                NavigationStack { Text("First").frame(width: 300, height: 400) }
                Text("Fallback")
            }
            .frame(width: 220, height: 260)
            .layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("First").assertIsDisplayed()
    }

    func testStackWidthOnly() { checkFit(axes: .horizontal) }
    func testStackHeightOnly() { checkFit(axes: .vertical) }
    func testStackFrameFitsExactly() { checkFit() { $0.frame(width: 220, height: 260) } }
    func testStackFrameTooWide() { checkFit(fallback: true) { $0.frame(width: 221, height: 260) } }
    func testIgnoreWideFrameWhenCheckingHeight() { checkFit(axes: .vertical) { $0.frame(width: 221, height: 260) } }

    // The wrapper may constrain the other axis during an ideal-size query.
    // SwiftUI still selects the container unless the wrapper itself is too large.
    func testStackWidthFrame() { checkFit() { $0.frame(width: 180) } }
    func testStackHeightFrame() { checkFit() { $0.frame(height: 200) } }
    func testStackMaxWidthFrame() { checkFit() { $0.frame(maxWidth: 200) } }
    func testStackInVStack() { checkFit() { candidate in VStack { Text("Header"); candidate } } }
    func testStackInHStack() { checkFit() { candidate in HStack { Text("Side"); candidate } } }
    func testStackScrollCandidate() { checkFit() { candidate in ScrollView { HStack { candidate } } } }
    func testStackWidthFrameInScroll() { checkFit(inScroll: true) { $0.frame(width: 180) } }
    func testStackHStackInScroll() { checkFit(inScroll: true) { candidate in HStack { Text("Side"); candidate } } }
    func testStackTooWide() { checkFit(fallback: true) { $0.frame(width: 221) } }
    func testStackTooTall() { checkFit(fallback: true) { $0.frame(height: 261) } }

    private func checkFit(axes: Axis.Set = [.horizontal, .vertical], inScroll: Bool = false, fallback: Bool = false, wrap: @escaping (any View) -> any View = { $0 }) {
        composeRule.setContent {
            let candidate: any View = NavigationStack { Text("First") }
            let choice = ViewThatFits(in: axes) {
                wrap(candidate)
                Text("Fallback")
            }.frame(width: 220, height: 260)
            if inScroll {
                ScrollView { choice }.layoutImplementationVersion(3).Compose()
            } else {
                choice.layoutImplementationVersion(3).Compose()
            }
        }
        composeRule.onNodeWithText(fallback ? "Fallback" : "First").assertIsDisplayed()
    }

    func testStackIntrinsicQuery() throws {
        composeRule.setContent {
            ViewThatFits {
                NavigationStack { Text("Stack") }
                Text("Fallback")
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("Stack").assertIsDisplayed()
    }

}
#endif
