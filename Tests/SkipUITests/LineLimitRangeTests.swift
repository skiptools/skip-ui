// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag

final class LineLimitRangeTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testClosedRange() throws {
        composeRule.setContent { LineLimitRangeFixture().Compose() }
        assertLines("closed", short: 2, long: 5)
    }

    func testHalfOpenRange() throws {
        composeRule.setContent { LineLimitRangeFixture().Compose() }
        assertLines("half-open", short: 2, long: 4)
    }

    /// The minimum of an empty range is above its maximum, so it is lowered to the maximum.
    func testEmptyRange() throws {
        composeRule.setContent { LineLimitRangeFixture().Compose() }
        assertLines("empty-range", short: 2, long: 2)
    }

    /// As on iOS, a plain `lineLimit` replaces the maximum of an outer range but keeps its minimum.
    func testPlainLineLimitKeepsMinimum() throws {
        composeRule.setContent { LineLimitRangeFixture().Compose() }
        assertLines("nil-in-range", short: 2, long: 6)
    }

    /// Compare a one-line and a six-line `Text` and vertical `TextField` to unlimited ones with the expected line counts.
    private func assertLines(_ name: String, short: Int, long: Int) {
        for kind in ["text", "field"] {
            XCTAssertEqual(height("\(kind)-\(name)-short"), height("\(kind)-lines-\(short)"), accuracy: Float(1.5), "\(kind) \(name) with one line of text")
            XCTAssertEqual(height("\(kind)-\(name)-long"), height("\(kind)-lines-\(long)"), accuracy: Float(1.5), "\(kind) \(name) with six lines of text")
        }
    }

    /// The laid-out height in points; unlike the bounds in root, not clipped to the screen.
    private func height(_ tag: String) -> Float {
        let node = composeRule.onNodeWithTag(tag, useUnmergedTree: true).fetchSemanticsNode()
        return Float(node.size.height) / composeRule.density.density
    }
}

/// `Text` and vertical `TextField` views with range-based line limits, next to unlimited views with a known line count.
struct LineLimitRangeFixture: View {
    static let short = "Line 1"
    static let long = "Line 1\nLine 2\nLine 3\nLine 4\nLine 5\nLine 6"

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("Line 1\nLine 2").accessibilityIdentifier("text-lines-2")
                Text("Line 1\nLine 2\nLine 3\nLine 4").accessibilityIdentifier("text-lines-4")
                Text("Line 1\nLine 2\nLine 3\nLine 4\nLine 5").accessibilityIdentifier("text-lines-5")
                Text(Self.long).accessibilityIdentifier("text-lines-6")
                field("Line 1\nLine 2").accessibilityIdentifier("field-lines-2")
                field("Line 1\nLine 2\nLine 3\nLine 4").accessibilityIdentifier("field-lines-4")
                field("Line 1\nLine 2\nLine 3\nLine 4\nLine 5").accessibilityIdentifier("field-lines-5")
                field(Self.long).accessibilityIdentifier("field-lines-6")
            }
            VStack(spacing: 16) {
                Text(Self.short).lineLimit(2...5).accessibilityIdentifier("text-closed-short")
                Text(Self.long).lineLimit(2...5).accessibilityIdentifier("text-closed-long")
                field(Self.short).lineLimit(2...5).accessibilityIdentifier("field-closed-short")
                field(Self.long).lineLimit(2...5).accessibilityIdentifier("field-closed-long")
            }
            VStack(spacing: 16) {
                Text(Self.short).lineLimit(2..<5).accessibilityIdentifier("text-half-open-short")
                Text(Self.long).lineLimit(2..<5).accessibilityIdentifier("text-half-open-long")
                field(Self.short).lineLimit(2..<5).accessibilityIdentifier("field-half-open-short")
                field(Self.long).lineLimit(2..<5).accessibilityIdentifier("field-half-open-long")
            }
            VStack(spacing: 16) {
                Text(Self.short).lineLimit(3..<3).accessibilityIdentifier("text-empty-range-short")
                Text(Self.long).lineLimit(3..<3).accessibilityIdentifier("text-empty-range-long")
                field(Self.short).lineLimit(3..<3).accessibilityIdentifier("field-empty-range-short")
                field(Self.long).lineLimit(3..<3).accessibilityIdentifier("field-empty-range-long")
            }
            VStack(spacing: 16) {
                Text(Self.short).lineLimit(nil).lineLimit(2...5).accessibilityIdentifier("text-nil-in-range-short")
                Text(Self.long).lineLimit(nil).lineLimit(2...5).accessibilityIdentifier("text-nil-in-range-long")
                field(Self.short).lineLimit(nil).lineLimit(2...5).accessibilityIdentifier("field-nil-in-range-short")
                field(Self.long).lineLimit(nil).lineLimit(2...5).accessibilityIdentifier("field-nil-in-range-long")
            }
        }
    }

    private func field(_ text: String) -> some View {
        TextField("Prompt", text: .constant(text), axis: .vertical)
    }
}
#endif
