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
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick

/// Toggles, pickers and looped actions inside a `Menu` are drawn as menu rows, as in SwiftUI.
final class MenuRowTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testToggleIsACheckedRow() throws {
        composeRule.setContent { MenuRowFixture().Compose() }
        openMenu()
        tap("Bold")
        composeRule.onNodeWithText("bold: true").assertExists()
        // Choosing a row closes the menu.
        composeRule.mainClock.advanceTimeBy(500)
        composeRule.onNodeWithText("Bold").assertDoesNotExist()
    }

    /// A picker of the default style lists its options in place.
    func testInlinePickerListsItsOptions() throws {
        composeRule.setContent { MenuRowFixture().Compose() }
        openMenu()
        tap("Large")
        composeRule.onNodeWithText("size: large").assertExists()
    }

    func testMenuPickerOpensItsOptionsAsASubmenu() throws {
        composeRule.setContent { MenuRowFixture().Compose() }
        openMenu()
        // A lone title gets the selected value beneath it.
        tap("Sort")
        composeRule.mainClock.advanceTimeBy(500) // replaceMenu delays before presenting the submenu
        composeRule.waitForIdle()
        tap("Date")
        composeRule.onNodeWithText("sort: date").assertExists()
    }

    func testLoopedActionsHaveNoSelectionGutter() throws {
        composeRule.setContent { MenuGutterFixture().Compose() }
        openMenu()
        let plain = composeRule.onNodeWithText("Plain action", useUnmergedTree: true).getUnclippedBoundsInRoot()
        let looped = composeRule.onNodeWithText("Looped action", useUnmergedTree: true).getUnclippedBoundsInRoot()
        XCTAssertEqual(plain.left, looped.left)
    }

    private func openMenu() {
        composeRule.onNodeWithTag("menu").performClick()
        composeRule.waitForIdle()
    }

    private func tap(_ label: String) {
        composeRule.onNode(hasText(label).and(hasClickAction())).performClick()
        composeRule.waitForIdle()
    }
}

struct MenuRowFixture: View {
    @State var isBold = false
    @State var size = "small"
    @State var sort = "name"

    var body: some View {
        VStack {
            Text("bold: \(isBold)")
            Text("size: \(size)")
            Text("sort: \(sort)")
            Menu("Options") {
                Toggle("Bold", isOn: $isBold)
                Picker("Size", selection: $size) {
                    Text("Small").tag("small")
                    Text("Large").tag("large")
                }
                Picker("Sort", selection: $sort) {
                    Text("Name").tag("name")
                    Text("Date").tag("date")
                }
                .pickerStyle(.menu)
            }
            .accessibilityIdentifier("menu")
        }
    }
}

struct MenuGutterFixture: View {
    var body: some View {
        Menu("Actions") {
            Button("Plain action") {}
            ForEach(["Looped action"], id: \.self) { title in
                Button(title) {}
            }
        }
        .accessibilityIdentifier("menu")
    }
}
#endif
