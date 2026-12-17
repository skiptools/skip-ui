// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.unit.dp

final class NavigationMeasurementTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testInlineBarTracksCustomHeight() throws { checkBar(large: false, nested: false) }
    func testLargeBarTracksCustomHeight() throws { checkBar(large: true, nested: false) }
    func testInlineBarInTabTracksCustomHeight() throws { checkBar(large: false, nested: true) }
    func testLargeBarInTabTracksCustomHeight() throws { checkBar(large: true, nested: true) }

    // SKIP INSERT: @OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
    private func checkBar(large: Bool, nested: Bool) {
        let extra = mutableStateOf(0)
        composeRule.setContent {
            PresentationRoot(context: ComposeContext()) { context in
                let stack = NavigationStack {
                    VStack(spacing: 0.0) {
                        Text("Marker")
                        Spacer()
                    }
                    .navigationTitle("Title")
                    .navigationBarTitleDisplayMode(large ? .large : .inline)
                }
                .material3TopAppBar { options in
                    options.copy(modifier: options.modifier.padding(bottom: extra.value.dp))
                }
                if nested {
                    TabView {
                        stack.tabItem { Text("Tab") }
                    }.layoutImplementationVersion(3).Compose(context: context)
                } else {
                    stack.layoutImplementationVersion(3).Compose(context: context)
                }
            }
        }
        composeRule.waitForIdle()
        let start = markerTop()
        for height in [17, 41, 3, 0] {
            composeRule.runOnIdle { extra.value = height }
            composeRule.waitForIdle()
            XCTAssertEqual(markerTop() - start, Double(height), accuracy: 0.6)
        }
    }

    private func markerTop() -> Double {
        return Double(composeRule.onNodeWithText("Marker").getUnclippedBoundsInRoot().top.value)
    }
}
#endif
