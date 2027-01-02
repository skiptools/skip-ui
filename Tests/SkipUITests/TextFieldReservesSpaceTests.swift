// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performTextInput

final class TextFieldReservesSpaceTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testVerticalFieldsRespectLineLimitAndReservesSpace() throws {
        composeRule.setContent { TextFieldReservesSpaceFixture().Compose() }
        let unlimitedEmpty = height("vertical-unlimited-empty")
        let unlimitedThree = height("vertical-unlimited-three-lines")
        let limitedEmpty = height("vertical-limit3-empty")
        let limitedOverflow = height("vertical-limit3-overflow")
        let reservedEmpty = height("vertical-reserved3-empty")
        let reservedOverflow = height("vertical-reserved3-overflow")

        XCTAssertEqual(limitedEmpty, unlimitedEmpty, accuracy: Float(1.5), "An empty field with lineLimit(3) starts at one line")
        XCTAssertGreaterThan(unlimitedThree, unlimitedEmpty + Float(20.0), "Three lines are taller than one")
        XCTAssertEqual(limitedOverflow, unlimitedThree, accuracy: Float(1.5), "lineLimit(3) caps six lines at three")
        XCTAssertEqual(reservedOverflow, unlimitedThree, accuracy: Float(1.5), "lineLimit(3, reservesSpace: true) caps six lines at three")
        XCTAssertEqual(reservedEmpty, unlimitedThree, accuracy: Float(1.5), "reservesSpace starts an empty field at exactly three lines")
    }

    func testPromptDoesNotChangeReservedHeight() throws {
        composeRule.setContent { TextFieldReservesSpaceFixture().Compose() }
        let emptyHeight = height("vertical-reserved3-empty")

        // The first keystroke hides the prompt but must not change the reserved height.
        let field = composeRule.onNodeWithTag("vertical-reserved3-empty", useUnmergedTree: true)
        field.performTextInput("A")
        field.assertTextEquals("A")
        XCTAssertEqual(height("vertical-reserved3-empty"), emptyHeight, accuracy: Float(1.5), "Typing into a reservesSpace field keeps its height")
    }

    /// The field's laid-out height in points; unlike its bounds in root, not clipped to the screen.
    private func height(_ tag: String) -> Float {
        let node = composeRule.onNodeWithTag(tag, useUnmergedTree: true).fetchSemanticsNode()
        return Float(node.size.height) / composeRule.density.density
    }
}

/// Vertical fields with and without `lineLimit(_:reservesSpace:)`, empty and overflowing.
///
/// The prompts are short so that a prompt never wraps and sets an empty field's height.
struct TextFieldReservesSpaceFixture: View {
    static let sixLines = "Line 1\nLine 2\nLine 3\nLine 4\nLine 5\nLine 6"
    @State var unlimitedEmpty = ""
    @State var unlimitedThreeLines = "Line 1\nLine 2\nLine 3"
    @State var limitedEmpty = ""
    @State var limitedOverflow = TextFieldReservesSpaceFixture.sixLines
    @State var reservedEmpty = ""
    @State var reservedOverflow = TextFieldReservesSpaceFixture.sixLines

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                TextField("Prompt", text: $unlimitedEmpty, axis: .vertical)
                    .accessibilityIdentifier("vertical-unlimited-empty")
                TextField("Prompt", text: $unlimitedThreeLines, axis: .vertical)
                    .accessibilityIdentifier("vertical-unlimited-three-lines")
                TextField("Prompt", text: $limitedEmpty, axis: .vertical)
                    .lineLimit(3)
                    .accessibilityIdentifier("vertical-limit3-empty")
                TextField("Prompt", text: $limitedOverflow, axis: .vertical)
                    .lineLimit(3)
                    .accessibilityIdentifier("vertical-limit3-overflow")
                TextField("Prompt", text: $reservedEmpty, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
                    .accessibilityIdentifier("vertical-reserved3-empty")
                TextField("Prompt", text: $reservedOverflow, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
                    .accessibilityIdentifier("vertical-reserved3-overflow")
            }
        }
    }
}
#endif
