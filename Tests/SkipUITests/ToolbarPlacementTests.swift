// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag

final class ToolbarPlacementTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testPinnedTrailingItemFollowsRegularItems() {
        composeRule.setContent {
            NavigationStack {
                Text("Product")
                    .toolbar {
                        ToolbarItem(placement: .topBarPinnedTrailing) {
                            Text("Cart").accessibilityIdentifier("cart")
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Text("More").accessibilityIdentifier("more")
                        }
                    }
            }
            .Compose()
        }
        let menuLeft = Double(composeRule.onNodeWithTag("more", useUnmergedTree: true).getUnclippedBoundsInRoot().left.value)
        let cartLeft = Double(composeRule.onNodeWithTag("cart", useUnmergedTree: true).getUnclippedBoundsInRoot().left.value)
        XCTAssertLessThan(menuLeft, cartLeft)
    }

    func testPrimaryActionFollowsRegularItems() {
        composeRule.setContent {
            NavigationStack {
                Text("Product")
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            Text("Add").accessibilityIdentifier("add")
                        }
                        ToolbarItem {
                            Text("Edit").accessibilityIdentifier("edit")
                        }
                    }
            }
            .Compose()
        }
        let editLeft = Double(composeRule.onNodeWithTag("edit", useUnmergedTree: true).getUnclippedBoundsInRoot().left.value)
        let addLeft = Double(composeRule.onNodeWithTag("add", useUnmergedTree: true).getUnclippedBoundsInRoot().left.value)
        XCTAssertLessThan(editLeft, addLeft)
    }
}
#endif
