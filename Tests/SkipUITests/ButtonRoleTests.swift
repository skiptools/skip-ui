// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.dp

/// Verifies that buttons expose the button role to accessibility services such as TalkBack.
final class ButtonRoleTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testPlainButtonHasButtonRole() throws {
        composeRule.setContent {
            Button("Plain") { }
                .buttonStyle(.plain)
                .accessibilityIdentifier("plain")
                .Compose()
        }
        assertButtonRole("plain")
    }

    func testBorderlessButtonHasButtonRole() throws {
        composeRule.setContent {
            Button("Borderless") { }
                .buttonStyle(.borderless)
                .accessibilityIdentifier("borderless")
                .Compose()
        }
        assertButtonRole("borderless")
    }

    func testPlainButtonInListRowHasButtonRole() throws {
        composeRule.mainClock.autoAdvance = false
        composeRule.setContent {
            Box(modifier: Modifier.size(240.dp, 200.dp)) {
                ButtonRoleListFixture().Compose()
            }
        }
        composeRule.mainClock.advanceTimeByFrame()
        let node = composeRule.onNode(hasClickAction())
        node.assert(SemanticsMatcher.expectValue(SemanticsProperties.Role, Role.Button))
    }

    private func assertButtonRole(_ tag: String) {
        let node = composeRule.onNodeWithTag(tag)
        node.assert(SemanticsMatcher.expectValue(SemanticsProperties.Role, Role.Button))
    }
}

/// A plain button in a list, which `List` hoists into its row.
struct ButtonRoleListFixture: View {
    var body: some View {
        List {
            Button("Row") { }
                .buttonStyle(.plain)
        }
        .listStyle(.plain)
    }
}
#endif
