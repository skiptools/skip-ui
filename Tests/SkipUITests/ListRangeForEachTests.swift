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
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipe

/// Swipe actions, deletion and reordering on the rows of a `List` built from a range `ForEach`, such as `ForEach(0..<n)`.
final class ListRangeForEachTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testSwipeActionsRunOnRangeRow() throws {
        assertSwipeActionRuns(usesID: false)
    }

    func testSwipeActionsRunOnRangeRowWithSelfID() throws {
        assertSwipeActionRuns(usesID: true)
    }

    func testOnDeleteSwipeDeletesOnceOnConstantRange() throws {
        composeRule.setContent { ConstantRangeEditFixture().Compose() }
        swipeAcrossRow(list(), composeRule.onNodeWithText("Item 7"), fromFraction: Float(0.9), toFraction: Float(0.1), durationMillis: 300)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Deleted: 2").assertExists()

        // The row resets, so it can be swiped again
        swipeAcrossRow(list(), composeRule.onNodeWithText("Item 7"), fromFraction: Float(0.9), toFraction: Float(0.1), durationMillis: 300)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Deleted: 2,2").assertExists()
    }

    func testOnDeleteSwipeThatReversesDeletesOnce() throws {
        composeRule.setContent { ConstantRangeEditFixture().Compose() }
        swipeAcrossRow(list(), composeRule.onNodeWithText("Item 7"), fractions: [Float(0.9), Float(0.2), Float(0.8), Float(0.1)], durationMillis: 600)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Deleted: 2").assertExists()
    }

    func testOnMoveReportsLocalOffsetsForUnkeyedRangeRows() throws {
        composeRule.setContent { ConstantRangeEditFixture().Compose() }
        let source = composeRule.onNodeWithText("Item 7")
        let target = composeRule.onNodeWithText("Item 8")
        // SKIP INSERT: val distance = target.fetchSemanticsNode().boundsInRoot.center.y - source.fetchSemanticsNode().boundsInRoot.center.y
        // SKIP INSERT: source.performTouchInput {
        // SKIP INSERT:     down(center)
        // SKIP INSERT:     advanceEventTime(viewConfiguration.longPressTimeoutMillis + 100)
        // SKIP INSERT:     // Keep steps below touch slop to avoid scrolling. Drag past the bottom of the next row.
        // SKIP INSERT:     for (step in 1..16) moveTo(center + Offset(0f, distance * step / 10))
        // SKIP INSERT:     up()
        // SKIP INSERT: }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Moved: 2 to 4").assertExists()
    }

    func testOnDeleteSwipeDeletesExactlyOneRowOfShrinkingRange() throws {
        composeRule.setContent { ShrinkingRangeOnDeleteFixture().Compose() }
        composeRule.onNodeWithText("Items: 0,1,2,3,4,5").assertExists()
        swipeAcrossRow(list(), composeRule.onNodeWithText("Item 2"), fromFraction: Float(0.9), toFraction: Float(0.1), durationMillis: 300)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Items: 0,1,3,4,5").assertExists()
        composeRule.onNodeWithText("Item 2").assertDoesNotExist()
        for item in [0, 1, 3, 4, 5] {
            composeRule.onNodeWithText("Item \(item)").assertExists()
        }

        // The row that takes its place deletes just as well
        swipeAcrossRow(list(), composeRule.onNodeWithText("Item 3"), fromFraction: Float(0.9), toFraction: Float(0.1), durationMillis: 300)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Items: 0,1,4,5").assertExists()
    }

    func testOnDeleteSwipeStillDeletesExactlyOneObjectRow() throws {
        composeRule.setContent { ObjectOnDeleteFixture().Compose() }
        swipeAcrossRow(list(), composeRule.onNodeWithText("Item 2"), fromFraction: Float(0.9), toFraction: Float(0.1), durationMillis: 300)
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Items: 0,1,3,4,5").assertExists()
        composeRule.onNodeWithText("Item 2").assertDoesNotExist()
    }

    func testSeveralRangesInOneListRenderEveryRow() throws {
        composeRule.setContent { SeveralRangesFixture().Compose() }
        for row in ["A0", "A1", "B0", "B1", "C0", "C1"] {
            composeRule.onNodeWithText(row).assertExists()
        }
    }

    private func assertSwipeActionRuns(usesID: Bool) {
        composeRule.setContent { RangeSwipeActionsFixture(usesID: usesID).Compose() }
        swipeAcrossRow(list(), composeRule.onNodeWithText("Row 1"), fromFraction: Float(0.9), toFraction: Float(0.5), durationMillis: 400)
        composeRule.waitForIdle()
        composeRule.onNode(hasText("Pin").and(hasClickAction())).performClick()
        composeRule.onNodeWithText("Last action: Pinned row 1").assertExists()
        composeRule.onNodeWithText("Row 1").assertExists()
    }

    private func list() -> SemanticsNodeInteraction {
        return composeRule.onNode(hasScrollToIndexAction())
    }

    // A row's own node may be only as wide as its text, so swipe across the whole list at the row's height.
    // SKIP INSERT: private fun swipeAcrossRow(container: SemanticsNodeInteraction, row: SemanticsNodeInteraction, fromFraction: Float, toFraction: Float, durationMillis: Long) {
    // SKIP INSERT:     val rowCenterY = row.fetchSemanticsNode().boundsInRoot.center.y - container.fetchSemanticsNode().boundsInRoot.top
    // SKIP INSERT:     container.performTouchInput {
    // SKIP INSERT:         swipe(Offset(width * fromFraction, rowCenterY), Offset(width * toFraction, rowCenterY), durationMillis)
    // SKIP INSERT:     }
    // SKIP INSERT: }

    // One continuous drag through each of [fractions] of the container's width, without lifting in between.
    // SKIP INSERT: private fun swipeAcrossRow(container: SemanticsNodeInteraction, row: SemanticsNodeInteraction, fractions: Iterable<Float>, durationMillis: Long) {
    // SKIP INSERT:     val points = fractions.toList()
    // SKIP INSERT:     val rowCenterY = row.fetchSemanticsNode().boundsInRoot.center.y - container.fetchSemanticsNode().boundsInRoot.top
    // SKIP INSERT:     container.performTouchInput {
    // SKIP INSERT:         val steps = 10
    // SKIP INSERT:         val stepMillis = durationMillis / ((points.size - 1) * steps)
    // SKIP INSERT:         down(Offset(width * points[0], rowCenterY))
    // SKIP INSERT:         for (leg in 1 until points.size) {
    // SKIP INSERT:             for (step in 1..steps) {
    // SKIP INSERT:                 val fraction = points[leg - 1] + (points[leg] - points[leg - 1]) * step / steps
    // SKIP INSERT:                 moveTo(Offset(width * fraction, rowCenterY), delayMillis = stepMillis)
    // SKIP INSERT:             }
    // SKIP INSERT:         }
    // SKIP INSERT:         up()
    // SKIP INSERT:     }
    // SKIP INSERT: }
}

/// Range rows with trailing swipe actions that report which action ran.
struct RangeSwipeActionsFixture: View {
    let usesID: Bool
    @State var lastAction = "none"

    var body: some View {
        VStack {
            Text("Last action: \(lastAction)")
            List {
                if usesID {
                    ForEach(0..<4, id: \.self) { index in
                        row(index)
                    }
                } else {
                    ForEach(0..<4) { index in
                        row(index)
                    }
                }
            }
        }
    }

    private func row(_ index: Int) -> some View {
        Text("Row \(index)")
            .swipeActions(edge: .trailing) {
                Button("Pin") {
                    lastAction = "Pinned row \(index)"
                }
                .tint(.purple)
            }
    }
}

/// Record local edit offsets without changing the constant range.
struct ConstantRangeEditFixture: View {
    @State var deleted: [Int] = []
    @State var moved = "none"

    var body: some View {
        VStack {
            Text("Moved: \(moved)")
            Text("Deleted: \(deleted.map { String($0) }.joined(separator: ","))")
            List {
                // Item 7 has local offset 2, independent of the range start and list position.
                Text("Before range")
                ForEach(5..<11) { index in
                    Text("Item \(index)")
                }
                .onDelete { offsets in
                    deleted.append(contentsOf: offsets)
                }
                .onMove { offsets, destination in
                    moved = "\(offsets.map { String($0) }.joined(separator: ",")) to \(destination)"
                }
            }
        }
    }
}

/// A range-based list whose `.onDelete` removes the swiped row; the label shows the whole collection.
struct ShrinkingRangeOnDeleteFixture: View {
    @State var items = [0, 1, 2, 3, 4, 5]

    var body: some View {
        VStack {
            Text("Items: \(items.map { String($0) }.joined(separator: ","))")
            List {
                ForEach(0..<items.count, id: \.self) { index in
                    Text("Item \(items[index])")
                }
                .onDelete { offsets in
                    items.remove(atOffsets: offsets)
                }
            }
        }
    }
}

/// Rows identified by their items rather than by a range, for comparison.
struct ObjectOnDeleteFixture: View {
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

/// Several range `ForEach`s in one list, whose rows would share keys if they were keyed by their range values.
struct SeveralRangesFixture: View {
    var body: some View {
        List {
            ForEach(0..<2) { Text("A\($0)") }
            ForEach(0..<2) { Text("B\($0)") }
            Section("Section") {
                ForEach(0..<2) { Text("C\($0)") }
            }
        }
    }
}
#endif
