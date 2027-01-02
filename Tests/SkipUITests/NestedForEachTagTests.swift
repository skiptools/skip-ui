// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick

/// The rows of a `ForEach` inside another one keep their own tags in a lazy container, here the list of a picker.
final class NestedForEachTagTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testPickerSelectsTheTagOfTheInnerRow() throws {
        composeRule.setContent {
            NestedForEachPickerFixture().Compose()
        }
        composeRule.onNodeWithText("Option").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Drinks 2").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Selected: Drinks 2").assertExists()
    }
}

struct NestedForEachPickerFixture: View {
    @State var selection = "Fruit 1"

    var body: some View {
        NavigationStack {
            VStack {
                Text("Selected: \(selection)")
                Picker("Option", selection: $selection) {
                    ForEach(["Fruit", "Drinks"], id: \.self) { group in
                        ForEach(1...2, id: \.self) { number in
                            Text("\(group) \(number)")
                                .tag("\(group) \(number)")
                        }
                    }
                }
                .pickerStyle(.navigationLink)
            }
        }
    }
}
#endif
