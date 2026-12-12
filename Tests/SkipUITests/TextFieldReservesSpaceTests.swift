// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performTextInput

final class TextFieldReservesSpaceTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testPromptDoesNotChangeReservedHeight() throws {
        composeRule.setContent { TextFieldReservesSpaceFixture().Compose() }
        let emptyHeight = height("field")
        XCTAssertGreaterThan(emptyHeight, height("one-line") + Float(20.0), "An empty reservesSpace field starts at three lines")

        // The first keystroke hides the prompt but must not change the reserved height.
        composeRule.onNodeWithTag("field", useUnmergedTree: true).performTextInput("A")
        XCTAssertEqual(height("field"), emptyHeight, accuracy: Float(1.5), "Typing into a reservesSpace field keeps its height")
    }

    /// The field's laid-out height in points; unlike its bounds in root, not clipped to the screen.
    private func height(_ tag: String) -> Float {
        let node = composeRule.onNodeWithTag(tag, useUnmergedTree: true).fetchSemanticsNode()
        return Float(node.size.height) / composeRule.density.density
    }
}

/// An empty vertical field that reserves three lines, and one that doesn't. The prompts are short so that they don't wrap.
struct TextFieldReservesSpaceFixture: View {
    @State var text = ""
    @State var oneLineText = ""

    var body: some View {
        VStack {
            TextField("Prompt", text: $text, axis: .vertical)
                .lineLimit(3, reservesSpace: true)
                .accessibilityIdentifier("field")
            TextField("Prompt", text: $oneLineText, axis: .vertical)
                .lineLimit(3)
                .accessibilityIdentifier("one-line")
        }
    }
}
#endif
