// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.activity.ComponentActivity
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
#endif

/// Verifies the default gaps `VStack` puts between adjacent children, under each layout implementation.
final class VStackSpacingTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    #if SKIP
    private let layoutVersions = [0, 2]

    func testAdjacentTextsUseTextSpacing() throws {
        install { v in
            VStack {
                Text("A\(v)")
                Text("B\(v)")
            }
        }
        for v in layoutVersions {
            XCTAssertEqual(gap(between: "A\(v)", and: "B\(v)"), 3.0, accuracy: 0.5, "layout version \(v)")
        }
    }

    func testTextsWithPaddingUseDefaultSpacing() throws {
        install { v in
            VStack(spacing: 0.0) {
                VStack {
                    Text("A\(v)")
                    Text("B\(v)").padding()
                }
                VStack {
                    Text("C\(v)").padding()
                    Text("D\(v)").padding()
                }
            }
        }
        for v in layoutVersions {
            // The default padding adds 16 to each padded side of the 8 point gap
            XCTAssertEqual(gap(between: "A\(v)", and: "B\(v)"), 24.0, accuracy: 0.5, "layout version \(v)")
            XCTAssertEqual(gap(between: "C\(v)", and: "D\(v)"), 40.0, accuracy: 0.5, "layout version \(v)")
        }
    }

    func testOnlyPaddingBetweenTextsAffectsSpacing() throws {
        install { v in
            VStack {
                Text("A\(v)").padding(.horizontal)
                Text("B\(v)").padding(0.0)
                Text("C\(v)").padding(.top, 5.0).padding(.horizontal)
                Text("D\(v)").padding(.bottom, 7.0)
                Text("E\(v)")
            }
        }
        for v in layoutVersions {
            // C and D have padding on their outer edges only.
            XCTAssertEqual(gap(between: "A\(v)", and: "B\(v)"), 3.0, accuracy: 0.5, "layout version \(v)")
            XCTAssertEqual(gap(between: "B\(v)", and: "C\(v)"), 13.0, accuracy: 0.5, "layout version \(v)")
            XCTAssertEqual(gap(between: "C\(v)", and: "D\(v)"), 3.0, accuracy: 0.5, "layout version \(v)")
            XCTAssertEqual(gap(between: "D\(v)", and: "E\(v)"), 15.0, accuracy: 0.5, "layout version \(v)")
        }
    }

    func testSpacingAnimatesWithFacingPadding() throws {
        let expanded = mutableStateOf(false)
        composeRule.mainClock.autoAdvance = false
        install { v in
            VStack(spacing: 0.0) {
                // Stable IDs exercise AnimatedContent. The second stack uses the ordinary path.
                VStack {
                    Text("A\(v)").id("a")
                    Text("B\(v)").padding(.top, expanded.value ? 2.0 : 0.0).id("b")
                }
                VStack {
                    Text("C\(v)").padding(.bottom, expanded.value ? 2.0 : 0.0)
                    Text("D\(v)")
                }
            }
            .animation(.linear(duration: 1.0), value: expanded.value)
        }
        assertAnimatedGaps(3.0)
        for expand in [true, false] {
            expanded.value = expand
            composeRule.mainClock.advanceTimeByFrame()
            composeRule.waitForIdle()
            composeRule.mainClock.advanceTimeBy(500)
            // Halfway from 3 to 8 + 2. Snapping the spacing would give 9 or 4.
            assertAnimatedGaps(6.5, accuracy: 1.0)
            composeRule.mainClock.advanceTimeBy(700)
            assertAnimatedGaps(expand ? 10.0 : 3.0)
        }
    }

    private func assertAnimatedGaps(_ expected: Double, accuracy: Double = 0.5) {
        for v in layoutVersions {
            XCTAssertEqual(gap(between: "A\(v)", and: "B\(v)"), expected, accuracy: accuracy, "top padding, layout version \(v)")
            XCTAssertEqual(gap(between: "C\(v)", and: "D\(v)"), expected, accuracy: accuracy, "bottom padding, layout version \(v)")
        }
    }

    func testTextNextToNonTextUsesDefaultSpacing() throws {
        install { v in
            VStack {
                Text("A\(v)")
                Color.red.frame(width: 10.0, height: 10.0).accessibilityIdentifier("box\(v)")
                Text("B\(v)")
            }
        }
        for v in layoutVersions {
            let box = composeRule.onNodeWithTag("box\(v)").getUnclippedBoundsInRoot()
            XCTAssertEqual(Double(box.top.value) - bottom(of: "A\(v)"), 8.0, accuracy: 0.5, "layout version \(v)")
            XCTAssertEqual(top(of: "B\(v)") - Double(box.bottom.value), 8.0, accuracy: 0.5, "layout version \(v)")
        }
    }

    func testExplicitSpacingIsUnaffected() throws {
        install { v in
            VStack(spacing: 20.0) {
                Text("A\(v)")
                Text("B\(v)")
                Text("C\(v)").padding(0.0)
                // A Spacer makes the stack insert its own gaps, which must still use the explicit spacing
                Spacer()
            }
        }
        for v in layoutVersions {
            XCTAssertEqual(gap(between: "A\(v)", and: "B\(v)"), 20.0, accuracy: 0.5, "layout version \(v)")
            XCTAssertEqual(gap(between: "B\(v)", and: "C\(v)"), 20.0, accuracy: 0.5, "layout version \(v)")
        }
    }

    /// Shows the content once per layout implementation version, with labels suffixed by the version.
    private func install(_ content: @escaping (Int) -> any View) {
        let versions = layoutVersions
        composeRule.setContent {
            VStack(spacing: 0.0) {
                ForEach(versions, id: \.self) { v in
                    content(v).layoutImplementationVersion(v)
                }
            }
            .Compose()
        }
        composeRule.waitForIdle()
    }

    private func gap(between upper: String, and lower: String) -> Double {
        return top(of: lower) - bottom(of: upper)
    }

    private func top(of text: String) -> Double {
        return Double(composeRule.onNodeWithText(text).getUnclippedBoundsInRoot().top.value)
    }

    private func bottom(of text: String) -> Double {
        return Double(composeRule.onNodeWithText(text).getUnclippedBoundsInRoot().bottom.value)
    }
    #endif
}
