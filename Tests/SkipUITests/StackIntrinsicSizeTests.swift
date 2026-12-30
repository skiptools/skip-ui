// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
#endif

/// A row that fills the height in a vertical `ScrollView` is as high as its content needs in the space it really gets.
final class StackIntrinsicSizeTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    #if SKIP
    private let text = "This text needs a few lines, and the row has to be high enough to show all of them."

    // In each row, the text gets 100 of the 200pt
    func testExpandingTextBeforeABox() throws {
        assertRowHeight {
            HStack(spacing: 0.0) {
                Text(text).frame(maxWidth: .infinity, alignment: .leading)
                box()
            }
        }
    }

    func testExpandingTextAfterABox() throws {
        assertRowHeight {
            HStack(spacing: 0.0) {
                box()
                Text(text).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    func testStackWithTextBeforeABox() throws {
        assertRowHeight {
            HStack(spacing: 0.0) {
                VStack(alignment: .leading, spacing: 0.0) {
                    Text(text)
                }
                box()
            }
        }
    }

    func testTwoExpandingTextsShareTheRow() throws {
        assertRowHeight {
            HStack(spacing: 0.0) {
                Text(text).frame(maxWidth: .infinity, alignment: .leading)
                Text(text).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    func testSpacerKeepsItsMinimumLength() throws {
        assertRowHeight {
            HStack(spacing: 0.0) {
                Text(text).frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 60.0)
                Color.red.frame(width: 40.0, height: 10.0)
            }
        }
    }

    private func box() -> any View {
        return Color.red.frame(width: 100.0, height: 10.0)
    }

    private func assertRowHeight(@ViewBuilder row: () -> any View) {
        let content = row()
        composeRule.setContent {
            ScrollView {
                VStack(spacing: 0.0) {
                    Text(text).frame(width: 100.0, alignment: .leading).accessibilityIdentifier("expected")
                    content.frame(maxHeight: .infinity).accessibilityIdentifier("row")
                }
            }
            .frame(width: 200.0)
            .Compose()
        }
        composeRule.waitForIdle()
        XCTAssertGreaterThan(height("expected"), Float(50.0))
        XCTAssertEqual(height("row"), height("expected"), accuracy: Float(1.0))
    }

    private func height(_ tag: String) -> Float {
        let bounds = composeRule.onNodeWithTag(tag).getUnclippedBoundsInRoot()
        return bounds.bottom.value - bounds.top.value
    }
    #endif
}
