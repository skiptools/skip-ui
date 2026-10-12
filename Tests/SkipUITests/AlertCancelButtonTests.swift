// Copyright 2026 Skip
import Foundation
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isDialog
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick

/// An alert draws each of its buttons once, and a cancel button runs its action.
final class AlertCancelButtonTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    /// A cancel button that is the alert's only button is the one button the alert draws.
    func testLoneCancelButtonIsTheOnlyButton() throws {
        composeRule.setContent { AlertCancelFixture().Compose() }
        tap("Show notice")
        composeRule.onNodeWithText("Notice").assertExists()
        dialogButtons().assertCountEquals(1)
        tap("Understood")
        composeRule.onNodeWithText("Notice").assertDoesNotExist()
        composeRule.onNodeWithText("Last action: understood").assertExists()
    }

    func testCancelButtonBesideAnActionIsDrawnWithIt() throws {
        composeRule.setContent { AlertCancelFixture().Compose() }
        tap("Show question")
        dialogButtons().assertCountEquals(2)
        tap("Keep")
        composeRule.onNodeWithText("Question").assertDoesNotExist()
        composeRule.onNodeWithText("Last action: keep").assertExists()

        tap("Show question")
        tap("Discard")
        composeRule.onNodeWithText("Last action: discard").assertExists()
    }

    private func dialogButtons() -> androidx.compose.ui.test.SemanticsNodeInteractionCollection {
        return composeRule.onAllNodes(hasClickAction().and(hasAnyAncestor(isDialog())))
    }

    private func tap(_ label: String) {
        composeRule.onNode(hasText(label).and(hasClickAction())).performClick()
        composeRule.waitForIdle()
    }
}

struct AlertCancelFixture: View {
    @State var lastAction = "none"
    @State var isNoticePresented = false
    @State var isQuestionPresented = false

    var body: some View {
        VStack {
            Text("Last action: \(lastAction)")
            Button("Show notice") { isNoticePresented = true }
            Button("Show question") { isQuestionPresented = true }
        }
        .alert("Notice", isPresented: $isNoticePresented) {
            Button("Understood", role: .cancel) { lastAction = "understood" }
        }
        .alert("Question", isPresented: $isQuestionPresented) {
            Button("Discard", role: .destructive) { lastAction = "discard" }
            Button("Keep", role: .cancel) { lastAction = "keep" }
        }
    }
}
#endif
