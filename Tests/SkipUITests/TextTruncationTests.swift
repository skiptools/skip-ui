// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.text.TextLayoutResult
#endif

/// Text that doesn't fit ends with an ellipsis, also when no truncation mode is set.
final class TextTruncationTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    #if SKIP
    private let long = "This text is too long for the space that it gets, so it is cut."

    func testLineLimitEndsWithAnEllipsis() throws {
        composeRule.setContent { Text(long).lineLimit(1).frame(width: 100.0).Compose() }
        XCTAssertTrue(isEllipsized(long))
    }

    func testSeveralLinesEndWithAnEllipsis() throws {
        composeRule.setContent { Text(long).lineLimit(2).frame(width: 100.0).Compose() }
        XCTAssertTrue(isEllipsized(long))
    }

    func testLimitedHeightEndsWithAnEllipsis() throws {
        composeRule.setContent { Text(long).frame(width: 100.0, height: 45.0).Compose() }
        XCTAssertTrue(isEllipsized(long))
    }

    func testTextThatFitsHasNoEllipsis() throws {
        composeRule.setContent {
            VStack {
                Text("Short").lineLimit(1)
                Text(long)
            }
            .frame(width: 100.0)
            .Compose()
        }
        XCTAssertFalse(isEllipsized("Short"))
        XCTAssertFalse(isEllipsized(long))
    }

    /// Whether the last line that is on screen ends with an ellipsis.
    private func isEllipsized(_ text: String) -> Bool {
        composeRule.waitForIdle()
        let results: kotlin.collections.MutableList<TextLayoutResult> = mutableListOf()
        composeRule.onNodeWithText(text).performSemanticsAction(SemanticsActions.GetTextLayoutResult) { $0(results) }
        let layout = results[0]
        return layout.isLineEllipsized(layout.lineCount - 1)
    }
    #endif
}
