// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.click
import androidx.compose.ui.test.swipeUp

/// Verifies the tap on a navigation bar that scrolls to the top.
final class NavigationTopBarTapTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testBarAddsNoNamelessControl() throws {
        composeRule.setContent { NavigationTopBarTapFixture(recorder: NavigationTopBarTapRecorder()).Compose() }
        composeRule.waitForIdle()

        XCTAssertEqual(composeRule.onAllNodes(hasClickAction()).fetchSemanticsNodes().size, 0)
    }

    func testTapOnBarScrollsToTop() throws {
        let recorder = NavigationTopBarTapRecorder()
        composeRule.setContent { NavigationTopBarTapFixture(recorder: recorder).Compose() }
        composeRule.waitForIdle()

        composeRule.onNodeWithTag("scroller").performTouchInput {
            swipeUp()
        }
        composeRule.waitForIdle()
        XCTAssertGreaterThan(recorder.offset, 50.0)

        composeRule.onNodeWithText("Bar title").performTouchInput { click() }
        composeRule.waitForIdle()
        XCTAssertEqual(recorder.offset, 0.0, accuracy: 1.0)
    }
}

/// Records the latest content offset of the fixture's scroll view.
final class NavigationTopBarTapRecorder {
    var offset = 0.0
}

/// A long scroll view under a navigation bar with a title and no buttons.
struct NavigationTopBarTapFixture: View {
    let recorder: NavigationTopBarTapRecorder

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    ForEach(0..<100) { row in
                        Text("Row \(row)")
                            .frame(height: 40.0)
                    }
                }
            }
            .accessibilityIdentifier("scroller")
            .onScrollGeometryChange(for: Double.self, of: { $0.contentOffset.y }) { _, newValue in
                recorder.offset = newValue
            }
            .navigationTitle("Bar title")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
#endif
