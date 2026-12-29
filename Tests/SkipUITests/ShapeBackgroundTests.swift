// Copyright 2026 Skip
import Foundation
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText

/// A background in a shape is drawn by the view's own node, as a rectangular background is.
final class ShapeBackgroundTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testShapeBackgroundAddsNoLayoutNodes() throws {
        composeRule.setContent {
            VStack {
                Text("Rectangle").background(Color.red)
                Text("Capsule").background(Color.red, in: Capsule())
            }
            .Compose()
        }
        XCTAssertEqual(depth(of: "Capsule"), depth(of: "Rectangle"))
    }

    func testShapeBackgroundFillsTheShape() throws {
        composeRule.setContent {
            Text("Capsule").padding(8).background(Color(red: 1.0, green: 0.0, blue: 0.0), in: Capsule()).accessibilityIdentifier("capsule").Compose()
        }
        let pixels = composeRule.onNodeWithTag("capsule").captureToImage().toPixelMap()
        // The capsule fills the middle of its leading edge and leaves the corner unfilled.
        let edge = pixels[2, pixels.height / 2]
        XCTAssertEqual(Double(edge.red), 1.0, accuracy: 0.05)
        XCTAssertEqual(Double(edge.green), 0.0, accuracy: 0.05)
        let corner = pixels[0, 0]
        XCTAssertTrue(corner.red < Float(0.5) || corner.green > Float(0.5))
    }

    private func depth(of text: String) -> Int {
        var info: LayoutInfo? = composeRule.onNodeWithText(text, useUnmergedTree: true).fetchSemanticsNode().layoutInfo
        var depth = 0
        while let parent = info?.parentInfo {
            depth += 1
            info = parent
        }
        return depth
    }
}
#endif
