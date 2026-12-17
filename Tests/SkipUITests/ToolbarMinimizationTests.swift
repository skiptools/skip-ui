// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.dp

final class ToolbarMinimizationTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testScrollDownAndReverse() throws {
        install(.onScrollDown)
        drag(-190.0)
        assertHidden()
        drag(110.0)
        assertShown()
    }

    func testRestoreOnlyAtTop() throws {
        install(.onScrollDown, restoration: .atScrollEdge)
        drag(-210.0)
        assertHidden()
        drag(100.0)
        assertHidden()
        drag(220.0)
        assertShown()
    }

    func testProgrammaticReturnToTopRestoresBar() throws {
        composeRule.setContent {
            PresentationRoot(context: ComposeContext()) { context in
                NavigationStack {
                    ScrollViewReader { proxy in
                        List {
                            ForEach(0..<60, id: \.self) { index in
                                Text("Item \(index)").frame(height: 48.0).id(index)
                            }
                        }
                        .listStyle(.plain)
                        .accessibilityIdentifier("scroller")
                        .toolbar {
                            ToolbarItem(placement: .bottomBar) {
                                Button("Action") { proxy.scrollTo(0, anchor: UnitPoint.top) }
                            }
                        }
                    }
                    .navigationTitle("Header")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
                    .toolbarMinimizationRestoration(.atScrollEdge, for: .navigationBar)
                }.Compose(context: context)
            }
        }
        composeRule.waitForIdle()
        drag(-190.0)
        assertHidden()
        composeRule.onNodeWithText("Action").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Item 0").assertIsDisplayed()
        assertShown()
    }

    func testReverseDirection() throws {
        install(.onScrollUp)
        drag(-210.0)
        assertShown()
        drag(100.0)
        assertHidden()
        drag(-100.0)
        assertShown()
    }

    func testNever() throws {
        install(.never)
        drag(-180.0)
        assertShown()
    }

    func testUnsupportedPlacementIsIgnored() throws {
        install(.onScrollDown, placement: .tabBar)
        drag(-180.0)
        assertShown()
    }

    func testDisabledSafeAreaAdjustmentStillMinimizes() throws {
        install(.onScrollDown, adjustment: .disabled)
        drag(-180.0)
        assertHidden()
        drag(130.0)
        assertShown()
    }

    func testEnabledAdjustmentReclaimsMeasuredSpace() throws {
        checkAdjustment(.enabled, expected: 64.0)
    }

    func testAutomaticAdjustmentReclaimsMeasuredSpace() throws {
        checkAdjustment(.automatic, expected: 64.0)
    }

    func testDisabledAdjustmentKeepsContentInPlace() throws {
        checkAdjustment(.disabled, expected: 0.0)
    }

    private func checkAdjustment(_ adjustment: ToolbarMinimizationSafeAreaAdjustment, expected: Double) {
        composeRule.setContent {
            PresentationRoot(context: ComposeContext()) { context in
                NavigationStack {
                    VStack(spacing: 0) {
                        Text("Pinned")
                        ScrollView {
                            Text("Tall").frame(height: 2000.0)
                        }
                        .accessibilityIdentifier("scroller")
                    }
                    .navigationTitle("Header")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
                    .toolbarMinimizationSafeAreaAdjustment(adjustment, for: .navigationBar)
                    .toolbar {
                        ToolbarItem(placement: .bottomBar) {
                            Button("Action") {}
                        }
                    }
                }.Compose(context: context)
            }
        }
        composeRule.waitForIdle()
        let top = pinnedTop()
        drag(-180.0)
        assertHidden()
        XCTAssertEqual(top - pinnedTop(), expected, accuracy: 0.6)
        drag(110.0)
        assertShown()
        XCTAssertEqual(top, pinnedTop(), accuracy: 0.6)
    }

    private func pinnedTop() -> Double {
        return Double(composeRule.onNodeWithText("Pinned").getUnclippedBoundsInRoot().top.value)
    }

    private func install(_ behavior: ToolbarMinimizationBehavior, restoration: ToolbarMinimizationRestoration = .automatic, adjustment: ToolbarMinimizationSafeAreaAdjustment = .enabled, placement: ToolbarPlacement = .navigationBar) {
        composeRule.setContent {
            PresentationRoot(context: ComposeContext()) { context in
                NavigationStack {
                    ScrollView {
                        VStack {
                            ForEach(0..<50, id: \.self) { i in
                                Text("Row \(i)").frame(height: 48.0)
                            }
                        }
                    }
                    .accessibilityIdentifier("scroller")
                    .navigationTitle("Header")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarMinimizationBehavior(behavior, for: placement)
                    .toolbarMinimizationRestoration(restoration, for: .navigationBar)
                    .toolbarMinimizationSafeAreaAdjustment(adjustment, for: .navigationBar)
                    .toolbar {
                        ToolbarItem(placement: .bottomBar) {
                            Button("Action") {}
                        }
                    }
                }.Compose(context: context)
            }
        }
        composeRule.waitForIdle()
        assertShown()
    }

    private func drag(_ delta: Double) {
        composeRule.onAllNodesWithTag("scroller").onFirst().performTouchInput {
            down(center)
            moveBy(Offset(x: Float(0.0), y: delta.dp.toPx()))
            advanceEventTime(200)
            up()
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Action").assertIsDisplayed()
    }

    private func assertShown() {
        let _ = composeRule.onNodeWithText("Header").assertIsDisplayed()
    }

    private func assertHidden() {
        XCTAssertEqual(composeRule.onAllNodesWithText("Header").fetchSemanticsNodes().size, 0)
    }
}
#endif
