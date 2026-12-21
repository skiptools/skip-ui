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
import androidx.compose.ui.test.assertIsNotSelected
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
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
        dragWheelUp(rows: 2)
        composeRule.onNodeWithText("Selected: Four").assertExists()
        dragWheelUp(rows: -1)
        composeRule.onNodeWithText("Selected: Three").assertExists()
    }

    func testWheelFollowsAnExternalSelectionChange() throws {
        composeRule.setContent { PickerWheelFixture().Compose() }
        dragWheelUp(rows: 2)
        composeRule.onNodeWithText("Selected: Four").assertExists()

        composeRule.onNodeWithText("Reset").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Selected: One").assertExists()
        composeRule.onNodeWithText("One").assertIsDisplayed()
    }

    func testRowInTheMiddleIsSelectedForAccessibility() throws {
        composeRule.setContent { PickerWheelFixture().Compose() }
        composeRule.onNodeWithText("Two").assertIsSelected()
        composeRule.onNodeWithText("Three").assertIsNotSelected()
        dragWheelUp(rows: 1)
        composeRule.onNodeWithText("Three").assertIsSelected()
        composeRule.onNodeWithText("Two").assertIsNotSelected()
    }

    func testDisabledWheelDoesNotScroll() throws {
        composeRule.setContent { PickerWheelFixture(isDisabled: true).Compose() }
        dragWheelUp(rows: 2)
        composeRule.onNodeWithText("Selected: Two").assertExists()
    }

    func testWheelInAFormShowsTheWheelNotAMenuRow() throws {
        composeRule.setContent { PickerWheelFixture(container: .form).Compose() }
        assertWheelRendersInline()
    }

    func testWheelInAListShowsTheWheelNotAMenuRow() throws {
        composeRule.setContent { PickerWheelFixture(container: .list).Compose() }
        assertWheelRendersInline()
    }

    /// A menu row would show the picker's label and the selected value, and not the other rows.
    private func assertWheelRendersInline() {
        composeRule.onNodeWithText("Name").assertDoesNotExist()
        composeRule.onNodeWithText("One").assertIsDisplayed()
        composeRule.onNodeWithText("Three").assertIsDisplayed()
    }

    /// A real, slow drag, because the selection is taken when the wheel stops scrolling, which a jump to a row never does.
    /// A positive `rows` moves the wheel up, so later rows reach the middle.
    private func dragWheelUp(rows: Int) {
        let wheel = composeRule.onNodeWithTag("wheel-picker")
        let halfDistance = Float(rows) * 20.0
        wheel.performTouchInput {
            swipe(Offset(centerX, centerY + halfDistance.dp.toPx()), Offset(centerX, centerY - halfDistance.dp.toPx()), Int64(1000))
        }
        composeRule.waitForIdle()
    }
}

enum PickerWheelContainer {
    case plain
    case form
    case list
}

/// A wheel over five names that shows its bound selection, with a button that resets it from outside the wheel.
struct PickerWheelFixture: View {
    static let names = ["One", "Two", "Three", "Four", "Five"]
    var container: PickerWheelContainer = .plain
    var isDisabled: Bool = false
    @State var selection = "Two"

    var body: some View {
        switch container {
        case .plain:
            VStack {
                wheel
                Text("Selected: \(selection)")
                Button("Reset") { selection = PickerWheelFixture.names[0] }
            }
        case .form:
            Form { wheel }
        case .list:
            List { wheel }
        }
    }

    private var wheel: some View {
        Picker("Name", selection: $selection) {
            ForEach(PickerWheelFixture.names, id: \.self) { name in
                Text(name).tag(name)
            }
        }
        .pickerStyle(.wheel)
        .accessibilityIdentifier("wheel-picker")
        .disabled(isDisabled)
    }
}
#endif
