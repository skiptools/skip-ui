// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.assertContentDescriptionEquals
import androidx.compose.ui.test.isToggleable
import androidx.compose.ui.test.junit4.createComposeRule

/// Verifies that a switch without a visible label is still named for accessibility services.
final class ToggleLabelTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testHiddenLabelSwitchCarriesTheAccessibilityLabel() throws {
        composeRule.setContent {
            Toggle("Monday", isOn: .constant(true))
                .labelsHidden()
                .accessibilityLabel("Open on Monday")
                .Compose()
        }
        composeRule.onNode(isToggleable()).assertContentDescriptionEquals("Open on Monday")
    }
}
#endif
