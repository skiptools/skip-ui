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
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
#endif

/// A segmented picker with `fixedSize()` only takes the width of its segments and leaves the rest of the row.
final class FixedSizePickerTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testFixedSizeSegmentedPickerDoesNotFillItsRow() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        composeRule.setContent {
            FixedSizePickerFixture().Compose()
        }
        composeRule.waitForIdle()
        let row = composeRule.onNodeWithTag("row").getUnclippedBoundsInRoot()
        let title = composeRule.onNodeWithTag("title").getUnclippedBoundsInRoot()
        let lastSegment = composeRule.onNodeWithText("B").getUnclippedBoundsInRoot()
        XCTAssertEqual(title.left.value, row.left.value, accuracy: Float(1.0), "The title stays at the start of the row")
        // A picker that fills the row centers its segments there, far from the end.
        XCTAssertLessThan(row.right.value - lastSegment.right.value, Float(40.0), "The Spacer pushes the picker to the end of the row")
        #endif
    }
}

struct FixedSizePickerFixture: View {
    @State var selection = "A"

    var body: some View {
        HStack {
            Text("Title")
                .accessibilityIdentifier("title")
            Spacer()
            Picker("Option", selection: $selection) {
                Text("A").tag("A")
                Text("B").tag("B")
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }
        .frame(width: 320.0)
        .accessibilityIdentifier("row")
    }
}
