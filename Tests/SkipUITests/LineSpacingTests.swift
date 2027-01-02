// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.Density

final class LineSpacingTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    /// Fine enough that Compose's rounding of each line to a whole pixel stays small.
    private static let density = Float(4.0)

    func testLineSpacingAddsToFontLine() throws {
        install(fontScale: 1.0)
        assertLineSpacing()
    }

    /// The font's line grows with the font scale, but the spacing is in points.
    func testLineSpacingIgnoresFontScale() throws {
        install(fontScale: 2.0)
        assertLineSpacing()
    }

    func testSmallLineSpacingKeepsTextStyleLineHeight() throws {
        install(fontScale: 1.0)
        for font in LineSpacingFixture.fonts {
            XCTAssertEqual(height("\(font)-zero"), height("\(font)-plain"), "\(font) with no spacing")
            XCTAssertGreaterThanOrEqual(height("\(font)-small"), height("\(font)-plain"), "\(font) with one point of spacing")
        }
    }

    /// A negative spacing reduces a text style's line height, but not below the font's own line.
    func testNegativeLineSpacingStopsAtFontLine() throws {
        install(fontScale: 1.0)
        for font in LineSpacingFixture.fonts {
            let line = height("\(font)-line")
            let distance = (height("\(font)-plain") - line) / Float(10.0)
            let expected = line + Float(10.0) * max(line, distance - Float(4.0))
            XCTAssertEqual(height("\(font)-negative"), expected, accuracy: Float(3.0), "\(font) with negative spacing")
        }
    }

    /// Eleven lines have ten gaps of ten points between them. One line, which is as tall as the font's own, has none.
    private func assertLineSpacing() {
        for font in LineSpacingFixture.fonts {
            let line = height("\(font)-line")
            XCTAssertEqual(height("\(font)-spaced-line"), line, "\(font) with one line")
            XCTAssertEqual(height("\(font)-spaced"), line * Float(11.0) + Float(100.0), accuracy: Float(3.0), "\(font) with eleven lines")
        }
    }

    private func install(fontScale: Double) {
        composeRule.setContent {
            CompositionLocalProvider(LocalDensity.provides(Density(density: Self.density, fontScale: Float(fontScale)))) {
                LineSpacingFixture().Compose()
            }
        }
    }

    /// The laid-out height in points; unlike the bounds in root, not clipped to the screen.
    private func height(_ tag: String) -> Float {
        let node = composeRule.onNodeWithTag(tag, useUnmergedTree: true).fetchSemanticsNode()
        return Float(node.size.height) / Self.density
    }
}

/// Text with and without line spacing, in fonts with and without a line height of their own.
struct LineSpacingFixture: View {
    static let fonts = ["default", "body", "system-16", "system-40", "serif-16"]
    static let lines = "1\n2\n3\n4\n5\n6\n7\n8\n9\n0\n1"

    var body: some View {
        ScrollView {
            VStack {
                ForEach(Self.fonts, id: \.self) { name in
                    Text("1").font(font(name)).accessibilityIdentifier("\(name)-line")
                    Text("1").font(font(name)).lineSpacing(10.0).accessibilityIdentifier("\(name)-spaced-line")
                    Text(Self.lines).font(font(name)).accessibilityIdentifier("\(name)-plain")
                    Text(Self.lines).font(font(name)).lineSpacing(10.0).accessibilityIdentifier("\(name)-spaced")
                    Text(Self.lines).font(font(name)).lineSpacing(1.0).accessibilityIdentifier("\(name)-small")
                    Text(Self.lines).font(font(name)).lineSpacing(0.0).accessibilityIdentifier("\(name)-zero")
                    Text(Self.lines).font(font(name)).lineSpacing(-4.0).accessibilityIdentifier("\(name)-negative")
                }
            }
        }
    }

    private func font(_ name: String) -> Font? {
        switch name {
        case "body": return .body
        case "system-16": return .system(size: 16.0)
        case "system-40": return .system(size: 40.0)
        case "serif-16": return .system(size: 16.0, design: .serif)
        default: return nil
        }
    }
}
#endif
