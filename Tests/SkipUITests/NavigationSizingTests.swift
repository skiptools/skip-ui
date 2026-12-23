// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performScrollTo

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

    func testTabsInUnboundedVerticalContainer() throws {
        composeRule.setContent {
            ScrollView {
                VStack {
                    TabView { Text("Page").tabItem { Text("Tab") } }
                }
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("Page").assertIsDisplayed()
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

    func testTabsInUnboundedHorizontalContainer() {
        composeRule.setContent {
            ScrollView(.horizontal) {
                HStack {
                    TabView { Text("Page").tabItem { Text("Tab") } }
                }
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("Page").assertIsDisplayed()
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

    func testTabsInTwoAxisScrollView() {
        composeRule.setContent {
            ScrollView([.horizontal, .vertical]) {
                HStack {
                    TabView { Text("Page").tabItem { Text("Tab") } }
                }
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("Page").assertIsDisplayed()
    }

    // SwiftUI on iOS 18.6 and 27.3 selects either unframed container even when
    // the available space is smaller than the window. An explicit frame still counts.
    func testStackInSmallParent() { checkFit(tabs: false) }
    func testTabsInSmallParent() { checkFit(tabs: true) }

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

    func testStackWidthOnly() { checkFit(tabs: false, axes: .horizontal) }
    func testTabsWidthOnly() { checkFit(tabs: true, axes: .horizontal) }
    func testStackHeightOnly() { checkFit(tabs: false, axes: .vertical) }
    func testTabsHeightOnly() { checkFit(tabs: true, axes: .vertical) }
    func testStackFrameFitsExactly() { checkFit(tabs: false) { $0.frame(width: 220, height: 260) } }
    func testTabFrameFitsExactly() { checkFit(tabs: true) { $0.frame(width: 220, height: 260) } }
    func testStackFrameTooWide() { checkFit(tabs: false, fallback: true) { $0.frame(width: 221, height: 260) } }
    func testTabFrameTooWide() { checkFit(tabs: true, fallback: true) { $0.frame(width: 221, height: 260) } }
    func testIgnoreWideFrameWhenCheckingHeight() { checkFit(tabs: false, axes: .vertical) { $0.frame(width: 221, height: 260) } }

    // The wrapper may constrain the other axis during an ideal-size query.
    // SwiftUI still selects the container unless the wrapper itself is too large.
    func testStackWidthFrame() { checkFit(tabs: false) { $0.frame(width: 180) } }
    func testTabsWidthFrame() { checkFit(tabs: true) { $0.frame(width: 180) } }
    func testStackHeightFrame() { checkFit(tabs: false) { $0.frame(height: 200) } }
    func testTabsHeightFrame() { checkFit(tabs: true) { $0.frame(height: 200) } }
    func testStackMaxWidthFrame() { checkFit(tabs: false) { $0.frame(maxWidth: 200) } }
    func testTabsMaxWidthFrame() { checkFit(tabs: true) { $0.frame(maxWidth: 200) } }
    func testStackInVStack() { checkFit(tabs: false) { candidate in VStack { Text("Header"); candidate } } }
    func testTabsInVStack() { checkFit(tabs: true) { candidate in VStack { Text("Header"); candidate } } }
    func testStackInHStack() { checkFit(tabs: false) { candidate in HStack { Text("Side"); candidate } } }
    func testTabsInHStack() { checkFit(tabs: true) { candidate in HStack { Text("Side"); candidate } } }
    func testStackScrollCandidate() { checkFit(tabs: false, scrollCandidate: true) { candidate in ScrollView { HStack { candidate } } } }
    func testTabsScrollCandidate() { checkFit(tabs: true, scrollCandidate: true) { candidate in ScrollView { HStack { candidate } } } }
    func testStackWidthFrameInScroll() { checkFit(tabs: false, inScroll: true) { $0.frame(width: 180) } }
    func testTabsWidthFrameInScroll() { checkFit(tabs: true, inScroll: true) { $0.frame(width: 180) } }
    func testStackHStackInScroll() { checkFit(tabs: false, inScroll: true) { candidate in HStack { Text("Side"); candidate } } }
    func testTabsHStackInScroll() { checkFit(tabs: true, inScroll: true) { candidate in HStack { Text("Side"); candidate } } }
    func testStackTooWide() { checkFit(tabs: false, fallback: true) { $0.frame(width: 221) } }
    func testTabsTooWide() { checkFit(tabs: true, fallback: true) { $0.frame(width: 221) } }
    func testStackTooTall() { checkFit(tabs: false, fallback: true) { $0.frame(height: 261) } }
    func testTabsTooTall() { checkFit(tabs: true, fallback: true) { $0.frame(height: 261) } }

    private func checkFit(tabs: Bool, axes: Axis.Set = [.horizontal, .vertical], inScroll: Bool = false, scrollCandidate: Bool = false, fallback: Bool = false, wrap: @escaping (any View) -> any View = { $0 }) {
        composeRule.setContent {
            let candidate: any View = tabs
                ? TabView { Text("First").tabItem { Text("Tab") } }
                : NavigationStack { Text("First") }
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
        let selected = composeRule.onNodeWithText(fallback ? "Fallback" : "First")
        // A window-sized container can center its text below the 260-point viewport.
        if scrollCandidate {
            selected.performScrollTo()
        }
        selected.assertIsDisplayed()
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

    func testTabIntrinsicQuery() throws {
        composeRule.setContent {
            ViewThatFits {
                TabView { Text("Page").tabItem { Text("Tab") } }
                Text("Fallback")
            }.layoutImplementationVersion(3).Compose()
        }
        composeRule.onNodeWithText("Page").assertIsDisplayed()
    }
}
#endif
