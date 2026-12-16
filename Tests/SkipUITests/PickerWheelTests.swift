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
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToIndex

/// A `Picker` with `.pickerStyle(.wheel)` shows the bound value in the middle and follows it in both directions.
final class PickerWheelTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testWheelShowsBoundSelection() throws {
        composeRule.setContent { PickerWheelFixture().Compose() }
        composeRule.onNodeWithText("Selected: Two").assertExists()
        composeRule.onNodeWithText("Two").assertIsDisplayed()
    }

    func testScrollingTheWheelUpdatesTheBinding() throws {
        composeRule.setContent { PickerWheelFixture().Compose() }
        let wheel = composeRule.onNode(hasScrollAction().and(hasAnyAncestor(hasTestTag("wheel-picker"))))
        wheel.performScrollToIndex(3)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Selected: Four").assertExists()
    }

    func testWheelFollowsAnExternalSelectionChange() throws {
        composeRule.setContent { PickerWheelFixture().Compose() }
        let wheel = composeRule.onNode(hasScrollAction().and(hasAnyAncestor(hasTestTag("wheel-picker"))))
        wheel.performScrollToIndex(4)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Selected: Five").assertExists()

        composeRule.onNodeWithText("Reset").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Selected: One").assertExists()
        composeRule.onNodeWithText("One").assertIsDisplayed()
    }
}

/// A wheel over five names that shows its bound selection, with a button that resets it from outside the wheel.
struct PickerWheelFixture: View {
    static let names = ["One", "Two", "Three", "Four", "Five"]
    @State var selection = "Two"

    var body: some View {
        VStack {
            Picker("Name", selection: $selection) {
                ForEach(PickerWheelFixture.names, id: \.self) { name in
                    Text(name).tag(name)
                }
            }
            .pickerStyle(.wheel)
            .accessibilityIdentifier("wheel-picker")
            Text("Selected: \(selection)")
            Button("Reset") { selection = PickerWheelFixture.names[0] }
        }
    }
}
#endif
