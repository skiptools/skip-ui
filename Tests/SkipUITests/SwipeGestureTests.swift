// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.SemanticsNodeInteraction
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipe

/// Where drag and fling gestures settle: list row swipes, a paging `TabView` and sheet drags.
///
/// `.onDelete` uses Material3's `SwipeToDismissBox`, whose anchors changed in material3 1.5, and the pager and sheet
/// settle by velocity and position. Distances are fractions of the swiped view or density-independent points, so
/// they mean the same thing on any screen.
final class SwipeGestureTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testOnDeleteSwipeDeletesExactlyOneRow() throws {
        composeRule.setContent { OnDeleteFixture().Compose() }
        composeRule.onNodeWithText("Items: 0,1,2,3,4,5").assertExists()
        swipeAcrossRow(composeRule.onNode(hasScrollToIndexAction()), composeRule.onNodeWithText("Item 2"), fromFraction: Float(0.9), toFraction: Float(0.1), durationMillis: 300)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Items: 0,1,3,4,5").assertExists()
        composeRule.onNodeWithText("Item 2").assertDoesNotExist()
        for item in [0, 1, 3, 4, 5] {
            composeRule.onNodeWithText("Item \(item)").assertExists()
        }
    }

    func testSwipeActionsRevealAndRunAction() throws {
        composeRule.setContent { SwipeActionsFixture().Compose() }
        swipeAcrossRow(composeRule.onNode(hasScrollToIndexAction()), composeRule.onNodeWithText("Row 1"), fromFraction: Float(0.9), toFraction: Float(0.5), durationMillis: 400)
        composeRule.waitForIdle()
        composeRule.onNode(hasText("Pin").and(hasClickAction())).performClick()
        composeRule.onNodeWithText("Last action: Pinned row 1").assertExists()
        composeRule.onNodeWithText("Row 1").assertExists()
    }

    func testPagerFastShortSwipeAdvancesOnePage() throws {
        assertPagerSwipe(fraction: Float(0.25), durationMillis: 80, settlesOn: 3)
    }

    func testPagerSlowLongSwipeAdvancesOnePage() throws {
        assertPagerSwipe(fraction: Float(0.7), durationMillis: 1_500, settlesOn: 3)
    }

    func testPagerSlowShortDragFollowsFingerThenSnapsBack() throws {
        composeRule.setContent { PagingFixture().Compose() }
        let restingLeft = left("Page 2")
        dragAndHold(composeRule.onNodeWithTag("pager"), dxFraction: Float(-0.2), dyDp: Float(0), durationMillis: 1_500) {
            composeRule.waitForIdle()
            XCTAssertLessThan(left("Page 2"), restingLeft - points(Float(10)), "The page should follow the held drag")
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Current page: 2").assertExists()
        XCTAssertEqual(left("Page 2"), restingLeft, accuracy: points(Float(1)), "The page should snap back")
    }

    /// The same short distance as the slow drag below, which stays presented, so only the release velocity differs.
    func testSheetFastShortFlickDismisses() throws {
        if isRobolectric { throw XCTSkip("Robolectric's injected swipe doesn't reach the sheet's fling velocity threshold") }
        composeRule.setContent { DragSheetFixture().Compose() }
        swipeDown(composeRule.onNodeWithTag("sheet-content"), distanceDp: Float(30), durationMillis: 80)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Dismissed").assertExists()
        composeRule.onNodeWithTag("sheet-content").assertDoesNotExist()
    }

    func testSheetSlowShortDragFollowsFingerThenStaysPresented() throws {
        composeRule.setContent { DragSheetFixture().Compose() }
        let sheet = composeRule.onNodeWithTag("sheet-content")
        let restingTop = sheet.fetchSemanticsNode().positionOnScreen.y
        dragAndHold(sheet, dxFraction: Float(0), dyDp: Float(30), durationMillis: 1_000) {
            composeRule.waitForIdle()
            let heldTop = sheet.fetchSemanticsNode().positionOnScreen.y
            XCTAssertGreaterThan(heldTop, restingTop + points(Float(5)), "The sheet should follow the held drag from \(restingTop) but is at \(heldTop)")
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Presented").assertExists()
        XCTAssertEqual(sheet.fetchSemanticsNode().positionOnScreen.y, restingTop, accuracy: points(Float(1)), "The sheet should settle back")
    }

    /// Swipe horizontally across the node's vertical center, as fractions of its own width.
    private func swipeHorizontally(_ node: SemanticsNodeInteraction, fromFraction: Float, toFraction: Float, durationMillis: Int64) {
        node.performTouchInput {
            swipe(Offset(width * fromFraction, centerY), Offset(width * toFraction, centerY), durationMillis)
        }
    }

    /// Swipe horizontally across `container` at the vertical center of `row`, as fractions of the container's width.
    /// A row's own node may be only as wide as its text, so the container sets the gesture's extent.
    private func swipeAcrossRow(_ container: SemanticsNodeInteraction, _ row: SemanticsNodeInteraction, fromFraction: Float, toFraction: Float, durationMillis: Int64) {
        let rowCenterY = row.fetchSemanticsNode().boundsInRoot.center.y - container.fetchSemanticsNode().boundsInRoot.top
        container.performTouchInput {
            swipe(Offset(width * fromFraction, rowCenterY), Offset(width * toFraction, rowCenterY), durationMillis)
        }
    }

    /// Drag down from the node's center by `distanceDp`, so the distance means the same at any density.
    private func swipeDown(_ node: SemanticsNodeInteraction, distanceDp: Float, durationMillis: Int64) {
        node.performTouchInput {
            swipe(center, center + Offset(Float(0), distanceDp * density), durationMillis)
        }
    }

    /// Drag the node by (`dxFraction` of its width, `dyDp`) over `durationMillis` without lifting, call `whileHeld`,
    /// then lift. Lets a test check that a drag too slow or short to commit still moved the view while it was held.
    private func dragAndHold(_ node: SemanticsNodeInteraction, dxFraction: Float, dyDp: Float, durationMillis: Int64, whileHeld: () -> Void) {
        let steps = 20
        node.performTouchInput {
            let start = Offset(width * (dxFraction < Float(0) ? Float(0.8) : Float(0.2)), centerY)
            let delta = Offset(width * dxFraction, dyDp * density)
            down(start)
            for step in 1...steps {
                moveTo(start + delta * (Float(step) / Float(steps)), delayMillis: durationMillis / Int64(steps))
            }
        }
        defer { node.performTouchInput { up() } }
        whileHeld()
    }

    private func left(_ text: String) -> Float {
        return composeRule.onNodeWithText(text).fetchSemanticsNode().positionOnScreen.x
    }

    private func points(_ value: Float) -> Float {
        return value * composeRule.density.density
    }

    private func assertPagerSwipe(fraction: Float, durationMillis: Int64, settlesOn page: Int) {
        composeRule.setContent { PagingFixture().Compose() }
        composeRule.onNodeWithText("Current page: 2").assertExists()
        swipeHorizontally(composeRule.onNodeWithTag("pager"), fromFraction: Float(0.8), toFraction: Float(0.8) - fraction, durationMillis: durationMillis)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Current page: \(page)").assertExists()
    }
}

/// A list whose `.onDelete` removes the swiped row; the label shows the whole collection.
struct OnDeleteFixture: View {
    @State var items = [0, 1, 2, 3, 4, 5]

    var body: some View {
        VStack {
            Text("Items: \(items.map { String($0) }.joined(separator: ","))")
            List {
                ForEach(items, id: \.self) { item in
                    Text("Item \(item)")
                }
                .onDelete { offsets in
                    items.remove(atOffsets: offsets)
                }
            }
        }
    }
}

/// Rows with trailing swipe actions that report which action ran.
struct SwipeActionsFixture: View {
    @State var rows = [0, 1, 2, 3]
    @State var lastAction = "none"

    var body: some View {
        VStack {
            Text("Last action: \(lastAction)")
            List {
                ForEach(rows, id: \.self) { index in
                    Text("Row \(index)")
                        .swipeActions(edge: .trailing) {
                            Button("Pin") {
                                lastAction = "Pinned row \(index)"
                            }
                            .tint(.purple)
                            Button("Delete", role: .destructive) {
                                lastAction = "Deleted row \(index)"
                            }
                        }
                }
            }
        }
    }
}

/// A three-page `TabView` that starts on the middle page.
struct PagingFixture: View {
    @State var selection = 2

    var body: some View {
        VStack {
            TabView(selection: $selection) {
                ForEach(1..<4) { index in
                    Text("Page \(index)")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.gray)
                        .tag(index)
                }
            }
            .tabViewStyle(.page)
            .frame(height: 200)
            .accessibilityIdentifier("pager")
            Text("Current page: \(selection)")
        }
    }
}

/// A presented sheet; the presenter shows whether it is still presented.
struct DragSheetFixture: View {
    @State var isPresented = true

    var body: some View {
        Text(isPresented ? "Presented" : "Dismissed")
            .sheet(isPresented: $isPresented) {
                Text("Sheet content")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityIdentifier("sheet-content")
            }
    }
}
#endif
