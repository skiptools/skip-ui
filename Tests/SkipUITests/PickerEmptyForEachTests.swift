// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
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
#endif

/// A Picker whose indexed ForEach is empty, as it is while its options load, renders without
/// building a row: the row closure would index past the end of its data.
final class PickerEmptyForEachTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testMenuPickerOverEmptyIndexedForEach() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            EmptyForEachPickerFixture().Compose()
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Options: 0").assertExists()
        #endif
    }
}

struct EmptyForEachPickerFixture: View {
    @State var options: [String] = []
    @State var selection = 0

    var body: some View {
        VStack {
            Text("Options: \(options.count)")
            Picker("Option", selection: $selection) {
                ForEach(0..<options.count, id: \.self) { index in
                    Text(options[index])
                }
            }
            .pickerStyle(.menu)
        }
    }
}
