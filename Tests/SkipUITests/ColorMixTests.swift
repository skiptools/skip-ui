// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.junit4.createComposeRule

/// Verifies that `Color.mix(with:by:in:)` mixes the colors as they resolve when the view renders.
final class ColorMixTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testMixesInTheRequestedColorSpace() throws {
        var device: androidx.compose.ui.graphics.Color? = nil
        var perceptual: androidx.compose.ui.graphics.Color? = nil
        composeRule.setContent {
            device = Color.black.mix(with: Color.white, by: 0.5, in: .device).asComposeColor()
            perceptual = Color.black.mix(with: Color.white, by: 0.5).asComposeColor()
        }
        composeRule.waitForIdle()
        // Halfway between black and white is 0.5 in sRGB and lightness 0.5 in Oklab, which
        // encodes to 0.389 in sRGB.
        assertComponents(device, red: 0.5, green: 0.5, blue: 0.5, alpha: 1.0)
        assertComponents(perceptual, red: 0.389, green: 0.389, blue: 0.389, alpha: 1.0)
    }

    func testMixesSchemeColorsAsTheyResolve() throws {
        var red: androidx.compose.ui.graphics.Color? = nil
        var blue: androidx.compose.ui.graphics.Color? = nil
        var primary: androidx.compose.ui.graphics.Color? = nil
        var start: androidx.compose.ui.graphics.Color? = nil
        var end: androidx.compose.ui.graphics.Color? = nil
        var unmixedPrimary: androidx.compose.ui.graphics.Color? = nil
        composeRule.setContent {
            red = Color.red.asComposeColor()
            blue = Color.blue.asComposeColor()
            primary = Color.primary.asComposeColor()
            start = Color.red.mix(with: Color.blue, by: 0.0).asComposeColor()
            end = Color.red.mix(with: Color.blue, by: 1.0, in: .device).asComposeColor()
            unmixedPrimary = Color.primary.mix(with: Color.white, by: 0.0).asComposeColor()
        }
        composeRule.waitForIdle()
        assertComponents(start, red: Double(red!.red), green: Double(red!.green), blue: Double(red!.blue), alpha: 1.0)
        assertComponents(end, red: Double(blue!.red), green: Double(blue!.green), blue: Double(blue!.blue), alpha: 1.0)
        assertComponents(unmixedPrimary, red: Double(primary!.red), green: Double(primary!.green), blue: Double(primary!.blue), alpha: Double(primary!.alpha))
    }

    func testMixedColorEquality() {
        XCTAssertEqual(Color.red.mix(with: Color.blue, by: 0.25), Color.red.mix(with: Color.blue, by: 0.25))
        XCTAssertEqual(Color.red.mix(with: Color.blue, by: 0.25).hashValue, Color.red.mix(with: Color.blue, by: 0.25).hashValue)
        XCTAssertNotEqual(Color.red.mix(with: Color.blue, by: 0.25), Color.red.mix(with: Color.blue, by: 0.5))
        XCTAssertNotEqual(Color.red.mix(with: Color.blue, by: 0.25), Color.red.mix(with: Color.green, by: 0.25))
        XCTAssertNotEqual(Color.red.mix(with: Color.blue, by: 0.25), Color.red.mix(with: Color.blue, by: 0.25, in: .device))
    }

    private func assertComponents(_ color: androidx.compose.ui.graphics.Color?, red: Double, green: Double, blue: Double, alpha: Double) {
        guard let color else {
            XCTFail("the color was not resolved")
            return
        }
        XCTAssertEqual(Double(color.red), red, accuracy: 0.01)
        XCTAssertEqual(Double(color.green), green, accuracy: 0.01)
        XCTAssertEqual(Double(color.blue), blue, accuracy: 0.01)
        XCTAssertEqual(Double(color.alpha), alpha, accuracy: 0.01)
    }
}
#endif
