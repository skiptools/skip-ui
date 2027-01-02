// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag

/// Verifies that `accessibilityHint` reaches accessibility services as the label of the click
/// action, which TalkBack reads as "Double-tap to <hint>".
final class AccessibilityHintTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testHintLabelsTheClickAction() throws {
        composeRule.setContent {
            VStack {
                Text("Delete")
                    .accessibilityHint(Text("Removes the dose"))
                    .accessibilityIdentifier("text-hint")
                Text("Archive")
                    .accessibilityHint("Moves the dose to the archive")
                    .accessibilityIdentifier("string-hint")
            }
            .Compose()
        }
        composeRule.onNodeWithTag("text-hint", useUnmergedTree: true).assert(clickLabel(equals: "Removes the dose"))
        composeRule.onNodeWithTag("string-hint", useUnmergedTree: true).assert(clickLabel(equals: "Moves the dose to the archive"))
    }

    func testDisabledHintAddsNothing() throws {
        composeRule.setContent {
            Text("Delete")
                .accessibilityHint(Text("Removes the dose"), isEnabled: false)
                .accessibilityIdentifier("disabled-hint")
                .Compose()
        }
        composeRule.onNodeWithTag("disabled-hint", useUnmergedTree: true).assert(clickLabel(equals: nil))
    }

    private func clickLabel(equals label: String?) -> SemanticsMatcher {
        return SemanticsMatcher("click action label is \(label ?? "absent")") { node in
            node.config.getOrNull(SemanticsActions.OnClick)?.label == label
        }
    }
}
#endif
