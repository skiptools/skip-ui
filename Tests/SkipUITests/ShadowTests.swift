// Copyright 2026 Skip
import Foundation
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText

/// A shadowed view is composed once, so its controls and their state exist once, as in SwiftUI.
final class ShadowTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testShadowedContentAppearsOnce() throws {
        let counter = AppearanceCounter()
        composeRule.setContent {
            Text("Shadowed")
                .onAppear { counter.count += 1 }
                .shadow(color: .black, radius: 4, x: 2, y: 2)
                .Compose()
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Shadowed").assertExists()
        XCTAssertEqual(counter.count, 1)
    }
}

final class AppearanceCounter {
    var count = 0
}
#endif
