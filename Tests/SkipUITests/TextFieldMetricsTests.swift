// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsNodeInteraction
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.performTouchInput

/// Long-press 24 dp in from the node's left edge at its vertical center, on the start of a single line of text.
// SKIP INSERT: private fun SemanticsNodeInteraction.longPressNearStart() = performTouchInput { longClick(Offset(24f * density, centerY)) }

/// Single-line TextField height, and text entry in an alert.
///
/// Compose Foundation 1.12 changed the line height of `softWrap = false` text, which SkipUI uses for an unfocused
/// single-line field.
final class TextFieldMetricsTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testSingleLineFieldHeightIgnoresOverflowingText() throws {
        composeRule.setContent { TextFieldMetricsFixture().Compose() }
        XCTAssertEqual(height("single-line-overflow"), height("single-line-empty"), accuracy: Float(1.5), "Overflowing text doesn't change a single-line field's height")
    }

    func testAlertTextFieldSubmitsTypedText() throws {
        composeRule.setContent { AlertTextFieldFixture().Compose() }
        let field = composeRule.onNode(hasSetTextAction())
        field.performClick()
        field.performTextInput("hello world")
        // Long-pressing a word selects it and opens the text toolbar, which crashed in dialogs before Foundation 1.12.
        field.longPressNearStart()
        composeRule.waitForIdle()
        let selection = field.fetchSemanticsNode().config[SemanticsProperties.TextSelectionRange]
        XCTAssertGreaterThan(selection.length, 0, "A long press on a word should select it")

        composeRule.onNode(hasText("Submit").and(hasClickAction())).performClick()
        composeRule.onNodeWithText("Submitted: hello world").assertExists()
        composeRule.onNode(hasSetTextAction()).assertDoesNotExist()
    }

    /// A plain field has no padding, so that it lines up with the text around it.
    func testPlainFieldHasNoContentPadding() throws {
        composeRule.setContent { PlainTextFieldFixture().Compose() }
        // Material's text line is at least 24 high.
        XCTAssertLessThanOrEqual(height("plain-field"), max(height("plain-text"), Float(24.0)) + Float(1.5), "A plain field is only as high as its line of text")
        // The text inside starts where the field starts.
        let field = composeRule.onNodeWithTag("plain-field", useUnmergedTree: true).fetchSemanticsNode().boundsInRoot
        let prompt = composeRule.onNodeWithText("Prompt", useUnmergedTree: true).fetchSemanticsNode().boundsInRoot
        XCTAssertEqual(prompt.left / composeRule.density.density, field.left / composeRule.density.density, accuracy: Float(2.5), "A plain field's text has no inset")
    }

    /// The field's laid-out height in points; unlike its bounds in root, not clipped to the screen.
    private func height(_ tag: String) -> Float {
        let node = composeRule.onNodeWithTag(tag, useUnmergedTree: true).fetchSemanticsNode()
        return Float(node.size.height) / composeRule.density.density
    }
}

/// An empty single-line field and one whose text is much wider than the field.
struct TextFieldMetricsFixture: View {
    @State var singleEmpty = ""
    @State var singleOverflow = "A long single line of text that is much wider than the text field on screen"

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                TextField("Prompt", text: $singleEmpty)
                    .accessibilityIdentifier("single-line-empty")
                TextField("Prompt", text: $singleOverflow)
                    .accessibilityIdentifier("single-line-overflow")
            }
        }
    }
}

/// An empty plain field above a text.
struct PlainTextFieldFixture: View {
    @State var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TextField("Prompt", text: $text)
                .textFieldStyle(.plain)
                .accessibilityIdentifier("plain-field")
            Text("Text")
                .accessibilityIdentifier("plain-text")
        }
    }
}

/// An alert with a text field whose Submit button copies the text out.
struct AlertTextFieldFixture: View {
    @State var isPresented = true
    @State var name = ""
    @State var submitted = ""

    var body: some View {
        Text("Submitted: \(submitted)")
            .alert("Name", isPresented: $isPresented) {
                TextField("Name", text: $name)
                Button("Submit") {
                    submitted = name
                }
            }
    }
}
#endif
