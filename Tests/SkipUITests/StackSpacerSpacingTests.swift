// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
#endif

/// Explicit stack spacing also applies next to a `Spacer`, under each layout implementation.
final class StackSpacerSpacingTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    #if SKIP
    // Each stack is 200 long and holds three boxes of 10, with one Spacer after the first box and two after the second.
    // Spacing of 20 takes 5 * 20, which leaves 70 for the three Spacers.
    private let firstGap = 20.0 + 70.0 / 3.0 + 20.0
    private let secondGap = 20.0 + 70.0 / 3.0 + 20.0 + 70.0 / 3.0 + 20.0

    func testVStackSpacingSurroundsSpacers() throws {
        composeRule.setContent {
            HStack {
                ForEach([0, 2], id: \.self) { version in
                    VStack(spacing: 20.0) {
                        box("a\(version)")
                        Spacer()
                        box("b\(version)")
                        Spacer()
                        Spacer()
                        box("c\(version)")
                    }
                    .frame(height: 200.0)
                    .layoutImplementationVersion(version)
                }
            }
            .Compose()
        }
        composeRule.waitForIdle()
        for v in [0, 2] {
            XCTAssertEqual(bounds("b\(v)").top.value - bounds("a\(v)").bottom.value, Float(firstGap), accuracy: Float(1.0), "layout version \(v)")
            XCTAssertEqual(bounds("c\(v)").top.value - bounds("b\(v)").bottom.value, Float(secondGap), accuracy: Float(1.0), "layout version \(v)")
        }
    }

    func testHStackSpacingSurroundsSpacers() throws {
        composeRule.setContent {
            HStack(spacing: 20.0) {
                box("a")
                Spacer()
                box("b")
                Spacer()
                Spacer()
                box("c")
            }
            .frame(width: 200.0)
            .Compose()
        }
        composeRule.waitForIdle()
        XCTAssertEqual(bounds("b").left.value - bounds("a").right.value, Float(firstGap), accuracy: Float(1.0))
        XCTAssertEqual(bounds("c").left.value - bounds("b").right.value, Float(secondGap), accuracy: Float(1.0))
    }

    private func box(_ name: String) -> any View {
        return Color.red.frame(width: 10.0, height: 10.0).accessibilityIdentifier(name)
    }

    private func bounds(_ name: String) -> androidx.compose.ui.unit.DpRect {
        return composeRule.onNodeWithTag(name).getUnclippedBoundsInRoot()
    }
    #endif
}
