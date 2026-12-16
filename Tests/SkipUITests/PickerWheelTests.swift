// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipe
import androidx.compose.ui.unit.dp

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
        dragWheelUp()
        composeRule.onNodeWithText("Selected: Two").assertDoesNotExist()
    }

    func testWheelFollowsAnExternalSelectionChange() throws {
        composeRule.setContent { PickerWheelFixture().Compose() }
        dragWheelUp()
        composeRule.onNodeWithText("Selected: Two").assertDoesNotExist()

        composeRule.onNodeWithText("Reset").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Selected: One").assertExists()
        composeRule.onNodeWithText("One").assertIsDisplayed()
    }

    /// A real drag, because the selection is taken when the wheel stops scrolling, which a jump to a row never does.
    private func dragWheelUp() {
        let wheel = composeRule.onNode(hasScrollAction().and(hasAnyAncestor(hasTestTag("wheel-picker"))))
        wheel.performTouchInput {
            swipe(Offset(centerX, centerY + 80.dp.toPx()), Offset(centerX, centerY - 80.dp.toPx()), Int64(300))
        }
        composeRule.waitForIdle()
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
