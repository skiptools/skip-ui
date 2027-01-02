// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag

final class ButtonIconColorTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testProminentButtonIconTakesTheContentColor() throws {
        try assertIconTakesTheContentColor(Button(action: {}) {
            Image(systemName: "star.fill").accessibilityIdentifier("icon")
        }
        .buttonStyle(.borderedProminent))
    }

    func testProminentButtonLabelIconTakesTheContentColorInAList() throws {
        try assertIconTakesTheContentColor(List {
            Button(action: {}) {
                Label(title: { Text("Star") }, icon: { Image(systemName: "star.fill").accessibilityIdentifier("icon") })
            }
            .buttonStyle(.borderedProminent)
        })
    }

    private func assertIconTakesTheContentColor(_ view: any View) throws {
        let content = androidx.compose.ui.graphics.Color.Green
        composeRule.setContent {
            MaterialTheme(colorScheme: lightColorScheme(primary: androidx.compose.ui.graphics.Color.Red, onPrimary: content)) {
                view.Compose()
            }
        }
        let pixels = composeRule.onNodeWithTag("icon", useUnmergedTree: true).captureToImage().toPixelMap()
        XCTAssertEqual(pixels[pixels.width / 2, pixels.height / 2], content)
    }
}
#endif
