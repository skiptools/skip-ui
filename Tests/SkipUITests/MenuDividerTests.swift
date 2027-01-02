// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.Column
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.test.junit4.createComposeRule

final class MenuDividerTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testOnlyDividersBetweenItemsAreDrawn() throws {
        let item = Button("Item") {}
        let heights = heights(of: [
            Menu("Menu") { item; item },
            Menu("Menu") { item; Divider(); item },
            Menu("Menu") { Divider(); item; Divider(); Divider(); item; Divider() }
        ])
        XCTAssertGreaterThan(heights[1], heights[0])
        XCTAssertEqual(heights[2], heights[1])
    }

    private func heights(of menus: [Menu]) -> [Int] {
        var heights = Array(repeating: 0, count: menus.count)
        composeRule.setContent {
            for index in 0..<menus.count {
                Column(modifier: Modifier.onGloballyPositioned { heights[index] = $0.size.height }) {
                    Menu.RenderDropdownMenuItems(for: menus[index].content.Evaluate(context: ComposeContext(), options: 0), context: ComposeContext(), replaceMenu: { _ in })
                }
            }
        }
        composeRule.waitForIdle()
        return heights
    }
}
#endif
