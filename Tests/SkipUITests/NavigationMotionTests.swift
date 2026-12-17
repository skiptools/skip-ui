// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.foundation.LocalOverscrollFactory
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.unit.dp
import androidx.compose.ui.layout.onGloballyPositioned

final class NavigationMotionTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testListUnderFinger() throws { checkMotion(list: true) }
    func testLargeTitleListUnderFinger() throws { checkMotion(list: true, large: true) }
    func testLargeTitleListWithPaddingUnderFinger() throws { checkMotion(list: true, padding: 24.0, large: true) }
    func testScrollViewUnderFinger() throws { checkMotion(list: false) }

    func testListWithSafeAreaPaddingUnderFinger() throws { checkMotion(list: true, padding: 24.0) }
    func testScrollViewWithSafeAreaPaddingUnderFinger() throws { checkMotion(list: false, padding: 24.0) }
    func testListWithDisabledAdjustmentUnderFinger() throws { checkMotion(list: true, adjustment: .disabled) }
    func testScrollViewWithDisabledAdjustmentUnderFinger() throws { checkMotion(list: false, adjustment: .disabled) }
    func testListIgnoringTopUnderFinger() throws { checkMotion(list: true, ignore: true) }
    func testScrollViewIgnoringTopUnderFinger() throws { checkMotion(list: false, ignore: true) }

    // SKIP INSERT: @OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
    private func checkMotion(list: Bool, padding: Double = 0.0, ignore: Bool = false, adjustment: ToolbarMinimizationSafeAreaAdjustment = .automatic, large: Bool = false) {
        let probe = NavigationMotionProbe()
        var height = 0
        composeRule.setContent {
            // Sample content movement without Android's stretch effect at the edge.
            // SKIP INSERT: val overscroll = LocalOverscrollFactory provides null
            CompositionLocalProvider(overscroll) {
                PresentationRoot(context: ComposeContext()) { context in
                    NavigationStack {
                        Group {
                            if ignore {
                                MotionContent(list: list).ignoresSafeArea(.container, edges: .top)
                            } else if padding > 0 {
                                MotionContent(list: list).safeAreaPadding(.top, padding)
                            } else {
                                MotionContent(list: list)
                            }
                        }
                        .accessibilityIdentifier("motion")
                        .navigationTitle("Title")
                        .navigationBarTitleDisplayMode(large ? .large : .inline)
                        .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
                        .toolbarMinimizationSafeAreaAdjustment(adjustment, for: .navigationBar)
                    }.material3TopAppBar { options in
                        options.copy(modifier: options.modifier.onGloballyPositioned { height = $0.size.height })
                    }.composeModifier { $0.nestedScroll(probe) }.Compose(context: context)
                }
            }
        }
        composeRule.waitForIdle()
        let start = marker()
        let initialHeight = height
        var minHeight = height
        var error = 0.0
        composeRule.onAllNodesWithTag("motion").onFirst().performTouchInput { down(center) }
        for delta in [-25.5, -20.5, -55.0, 30.0, 24.5, 85.5] {
            composeRule.onAllNodesWithTag("motion").onFirst().performTouchInput {
                moveBy(Offset(x: Float(0.0), y: delta.dp.toPx()))
            }
            composeRule.waitForIdle()
            // The outer post-scroll probe includes Material's expansion on the return
            // drag, but misses the initial collapse consumed in pre-scroll.
            minHeight = min(minHeight, height)
            let movement = probe.y + Float(minHeight - initialHeight)
            error = max(error, abs(marker() - start - Double(movement / composeRule.density.density)))
        }
        composeRule.onAllNodesWithTag("motion").onFirst().performTouchInput { up() }
        composeRule.waitForIdle()
        if large {
            XCTAssertLessThan(minHeight, initialHeight)
            XCTAssertEqual(height, initialHeight)
        }
        XCTAssertGreaterThan(probe.distance, Float(0.0))
        XCTAssertLessThan(error, 1.1)
    }

    private func marker() -> Double {
        return Double(composeRule.onNodeWithText("Row 4").getUnclippedBoundsInRoot().top.value)
    }
}

private struct MotionContent: View {
    let list: Bool
    var body: some View {
        if list {
            List { rows }.listStyle(.plain)
        } else {
            ScrollView { VStack(spacing: 0.0) { rows } }
        }
    }
    private var rows: some View {
        ForEach(0..<40, id: \.self) { i in
            Text("Row \(i)").frame(height: 48.0)
        }
    }
}

final class NavigationMotionProbe: NestedScrollConnection {
    var y = Float(0.0)
    var distance = Float(0.0)
    override func onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource) -> Offset {
        y += consumed.y
        distance += kotlin.math.abs(consumed.y)
        return Offset.Zero
    }
}
#endif
