// Copyright 2026 Skip
import Foundation
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.unit.width

/// A menu's label keeps its size after the popup has shown a row that fills the popup's width.
final class MenuLabelSizeTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testMenuInAStackKeepsItsWidth() throws {
        composeRule.setContent { MenuInStackFixture().Compose() }
        let before = width("menu")
        composeRule.onNodeWithTag("menu", useUnmergedTree: true).performClick()
        composeRule.waitForIdle()
        tap("Wide row")
        XCTAssertEqual(before, width("menu"))
    }

    func testToolbarMenuKeepsItsWidth() throws {
        composeRule.setContent { MenuInToolbarFixture().Compose() }
        let before = width("menu")
        composeRule.onNodeWithTag("menu", useUnmergedTree: true).performClick()
        composeRule.waitForIdle()
        tap("Wide row")
        XCTAssertEqual(before, width("menu"))
    }

    func testContextMenuAnchorStackKeepsItsWidth() throws {
        composeRule.setContent { ContextMenuInStackFixture().Compose() }
        let before = width("stack")
        composeRule.onNodeWithText("Press and hold").performTouchInput { longClick() }
        composeRule.waitForIdle()
        tap("Wide row")
        XCTAssertEqual(before, width("stack"))
    }

    private func width(_ tag: String) -> androidx.compose.ui.unit.Dp {
        composeRule.mainClock.advanceTimeBy(500) // the popup closes after the selection shows
        composeRule.waitForIdle()
        // A toolbar merges its items' semantics, so the tag is read from the unmerged tree.
        return composeRule.onNodeWithTag(tag, useUnmergedTree: true).getUnclippedBoundsInRoot().width
    }

    private func tap(_ label: String) {
        composeRule.onNode(hasText(label).and(hasClickAction())).performClick()
        composeRule.waitForIdle()
    }
}

/// A menu row whose label fills the width the popup gives it.
struct WideMenuRow: View {
    var body: some View {
        Button(action: {}) {
            Text("Wide row").frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct MenuInStackFixture: View {
    var body: some View {
        HStack {
            Menu("Options") { WideMenuRow() }
                .accessibilityIdentifier("menu")
            Text("Beside the menu")
        }
    }
}

struct MenuInToolbarFixture: View {
    var body: some View {
        NavigationStack {
            Text("Page")
                .navigationTitle("Page title")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu("Options") { WideMenuRow() }
                            .accessibilityIdentifier("menu")
                    }
                }
        }
    }
}

struct ContextMenuInStackFixture: View {
    var body: some View {
        VStack {
            HStack {
                Text("Press and hold")
                    .contextMenu { WideMenuRow() }
                Text("Beside the anchor")
            }
            .accessibilityIdentifier("stack")
        }
    }
}
#endif
