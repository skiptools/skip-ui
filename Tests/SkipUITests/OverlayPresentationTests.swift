// Copyright 2026 Skip
import Foundation
import SwiftUI
import XCTest

#if SKIP
import android.view.KeyEvent
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isDialog
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.test.platform.app.InstrumentationRegistry

/// Alerts, confirmation dialogs, context menus and date and time picker dialogs open and close.
///
/// `SkipUITests.testMenuEnabledItem` covers `Menu`.
final class OverlayPresentationTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testAlertOpensAndDismisses() throws {
        composeRule.setContent { OverlayFixture().Compose() }
        tap("Show alert")
        composeRule.onNodeWithText("Alert title").assertExists()
        tap("Alert action")
        composeRule.onNodeWithText("Alert title").assertDoesNotExist()
        composeRule.onNodeWithText("Last action: alert").assertExists()
    }

    func testConfirmationDialogOpensAndDismisses() throws {
        composeRule.setContent { OverlayFixture().Compose() }
        tap("Show dialog")
        tap("Dialog action")
        composeRule.onNodeWithText("Dialog action").assertDoesNotExist()
        composeRule.onNodeWithText("Last action: dialog").assertExists()

        tap("Show dialog")
        // SkipUI labels the dialog's cancel button with Android's own "Cancel" string.
        tap(InstrumentationRegistry.getInstrumentation().targetContext.getString(android.R.string.cancel))
        composeRule.onNodeWithText("Dialog action").assertDoesNotExist()
        composeRule.onNodeWithText("Last action: dialog").assertExists()
    }

    func testContextMenuOpensAndDismisses() throws {
        composeRule.setContent { OverlayFixture().Compose() }
        composeRule.onNodeWithText("Press and hold").performTouchInput { longClick() }
        composeRule.waitForIdle()
        tap("Context item")
        // The menu stays open briefly so the selection shows.
        composeRule.mainClock.advanceTimeBy(500)
        composeRule.onNodeWithText("Context item").assertDoesNotExist()
        composeRule.onNodeWithText("Last action: context").assertExists()
    }

    func testDateAndTimePickerDialogsDismissWithBack() throws {
        if isRobolectric { throw XCTSkip("Robolectric does not route the Back key to a dialog's window") }
        composeRule.setContent { DateTimeDialogFixture().Compose() }
        for tag in ["date-picker", "time-picker"] {
            composeRule.onNode(hasClickAction().and(hasAnyAncestor(hasTestTag(tag)))).performClick()
            composeRule.waitForIdle()
            composeRule.onAllNodes(isDialog()).assertCountEquals(1)
            InstrumentationRegistry.getInstrumentation().sendKeyDownUpSync(KeyEvent.KEYCODE_BACK)
            composeRule.waitForIdle()
            composeRule.onAllNodes(isDialog()).assertCountEquals(0)
        }
    }

    private func tap(_ label: String) {
        let node = composeRule.onNode(hasText(label).and(hasClickAction()))
        node.performClick()
        composeRule.waitForIdle()
    }
}

/// A date picker and a time picker, tagged so the tests needn't match locale-dependent labels.
struct DateTimeDialogFixture: View {
    @State var date = Date(timeIntervalSince1970: 1768469400)

    var body: some View {
        VStack {
            DatePicker("Date", selection: $date, displayedComponents: .date)
                .accessibilityIdentifier("date-picker")
            DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                .accessibilityIdentifier("time-picker")
        }
    }
}

struct OverlayFixture: View {
    @State var lastAction = "none"
    @State var isAlertPresented = false
    @State var isDialogPresented = false

    var body: some View {
        VStack {
            Text("Last action: \(lastAction)")
            Button("Show alert") { isAlertPresented = true }
            Button("Show dialog") { isDialogPresented = true }
            Text("Press and hold")
                .contextMenu {
                    Button("Context item") { lastAction = "context" }
                }
        }
        .alert("Alert title", isPresented: $isAlertPresented) {
            Button("Alert action") { lastAction = "alert" }
        }
        .confirmationDialog("Dialog title", isPresented: $isDialogPresented) {
            Button("Dialog action") { lastAction = "dialog" }
        }
    }
}
#endif
