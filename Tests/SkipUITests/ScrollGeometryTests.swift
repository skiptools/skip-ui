// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp

/// Verifies `onScrollGeometryChange` in each scroll container.
final class ScrollGeometryTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testScrollViewReportsGeometry() throws {
        assertReportsGeometry(.scrollView, rowLength: 56.0)
    }

    func testLazyVStackReportsGeometry() throws {
        assertReportsGeometry(.lazyVStack, rowLength: 56.0)
    }

    // Two columns, so each line holds two rows
    func testLazyVGridReportsGeometry() throws {
        assertReportsGeometry(.lazyVGrid, rowLength: 28.0)
    }

    func testListReportsGeometry() throws {
        let recorder = ScrollGeometryRecorder()
        composeRule.setContent { ScrollGeometryFixture(container: .list, recorder: recorder).Compose() }
        composeRule.waitForIdle()
        // As on iOS, the first geometry isn't reported
        XCTAssertEqual(recorder.changes, 0, "\(recorder.history)")

        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        let geometry = try XCTUnwrap(recorder.geometry)
        // List rows are taller than their content, so only check that the offset moved and stays within the content
        XCTAssertGreaterThan(geometry.contentOffset.y, 30.0 * 56.0)
        XCTAssertLessThanOrEqual(geometry.contentOffset.y, geometry.contentSize.height - geometry.containerSize.height + 1.0)
        XCTAssertEqual(geometry.containerSize.height, 300.0, accuracy: 1.0)
    }

    func testUserScrollReportsGeometryInScrollView() throws {
        assertUserScrollReportsGeometry(.scrollView)
    }

    func testUserScrollReportsGeometryInLazyVStack() throws {
        assertUserScrollReportsGeometry(.lazyVStack)
    }

    func testUserScrollReportsGeometryInList() throws {
        assertUserScrollReportsGeometry(.list)
    }

    // As on iOS, a safeAreaInset's space is the scroll view's content insets
    func testScrollViewReportsSafeAreaInsetAsContentInsets() throws {
        assertReportsSafeAreaInset(.scrollView)
    }

    func testLazyVStackReportsSafeAreaInsetAsContentInsets() throws {
        assertReportsSafeAreaInset(.lazyVStack)
    }

    // As on iOS, a List also reports a safeAreaInset's space as content insets, and its container is its full size
    func testListReportsSafeAreaInsetAsContentInsets() throws {
        let recorder = ScrollGeometryRecorder()
        composeRule.setContent { ScrollGeometryFixture(container: .list, recorder: recorder, topInset: 50.0).Compose() }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Go 0").performClick()
        composeRule.waitForIdle()
        let geometry = try XCTUnwrap(recorder.geometry)
        XCTAssertEqual(geometry.contentInsets.top, 50.0, accuracy: 1.0)
        XCTAssertEqual(geometry.contentOffset.y, -50.0, accuracy: 1.0)
        XCTAssertEqual(geometry.containerSize.height, 300.0, accuracy: 1.0)
        XCTAssertEqual(geometry.visibleRect.height, 300.0, accuracy: 1.0)
        XCTAssertEqual(geometry.bounds.minY, -50.0, accuracy: 1.0)
        XCTAssertEqual(geometry.bounds.height, 300.0, accuracy: 1.0)
    }

    // Recomposing the container for an unrelated reason must keep the measured row sizes
    func testRecompositionKeepsMeasuredSizes() throws {
        let recorder = ScrollGeometryRecorder()
        composeRule.setContent { ScrollGeometryFixture(container: .lazyVStack, recorder: recorder, hasMixedHeights: true).Compose() }
        composeRule.waitForIdle()
        // Measure the rows near 10, 20 and 30. The content size estimates the rest
        for id in ["Go 10", "Go 20", "Go 30", "Go 0"] {
            composeRule.onNodeWithText(id).performClick()
            composeRule.waitForIdle()
        }
        let measuredHeight = try XCTUnwrap(recorder.geometry).contentSize.height

        // Revisiting measured rows after an unrelated recomposition must give the same size, so the measurements survived
        composeRule.onNodeWithText("Recompose").performClick()
        composeRule.waitForIdle()
        for id in ["Go 30", "Go 0"] {
            composeRule.onNodeWithText(id).performClick()
            composeRule.waitForIdle()
        }
        XCTAssertEqual(try XCTUnwrap(recorder.geometry).contentSize.height, measuredHeight, accuracy: 0.5)
    }

    // A transform may return nil, which is delivered like any other value. This also checks that a second
    // onScrollGeometryChange on the same scroll view is called
    func testOptionalTransformDeliversNil() throws {
        let recorder = ScrollGeometryRecorder()
        composeRule.setContent { ScrollGeometryFixture(container: .scrollView, recorder: recorder).Compose() }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Go 0").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(recorder.optionalChanges, ["nil -> scrolled", "scrolled -> nil"])
    }

    // A scroll view in a row must not report its geometry to the list's action
    func testNestedScrollViewDoesNotReportToOuterAction() throws {
        let recorder = ScrollGeometryRecorder()
        composeRule.setContent { ScrollGeometryFixture(container: .list, recorder: recorder, hasNestedScrollView: true).Compose() }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        composeRule.onAllNodesWithTag("scroller").onFirst().performTouchInput { swipeUp() }
        composeRule.waitForIdle()
        XCTAssertGreaterThan(recorder.changes, 0)
        // Every report is the list's 300pt container, never the 40pt scroll view in its first row
        XCTAssertFalse(recorder.containerHeights.contains { abs($0 - 300.0) > 1.0 }, "\(recorder.containerHeights)")
    }
}

private extension ScrollGeometryTests {
    func assertReportsGeometry(_ container: ScrollGeometryFixture.Container, rowLength: Double) {
        let recorder = ScrollGeometryRecorder()
        composeRule.setContent { ScrollGeometryFixture(container: container, recorder: recorder).Compose() }
        composeRule.waitForIdle()
        // As on iOS, the first geometry isn't reported
        XCTAssertEqual(recorder.changes, 0, "\(recorder.history)")

        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        guard let geometry = recorder.geometry else {
            XCTFail("No geometry reported")
            return
        }
        XCTAssertEqual(geometry.contentOffset.y, 30.0 * rowLength, accuracy: 2.0)
        XCTAssertEqual(geometry.contentSize.height, 60.0 * rowLength, accuracy: 2.0)
        XCTAssertEqual(geometry.containerSize.height, 300.0, accuracy: 1.0)
        XCTAssertEqual(geometry.visibleRect.minY, geometry.contentOffset.y, accuracy: 0.5)
        // As on iOS, the bounds move with the content offset
        XCTAssertEqual(geometry.bounds.minY, geometry.contentOffset.y, accuracy: 0.5)
        XCTAssertEqual(geometry.bounds.height, geometry.containerSize.height, accuracy: 0.5)

        composeRule.onNodeWithText("Go 0").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(recorder.geometry?.contentOffset.y ?? -1.0, 0.0, accuracy: 0.5)
    }

    func assertReportsSafeAreaInset(_ container: ScrollGeometryFixture.Container) {
        let recorder = ScrollGeometryRecorder()
        composeRule.setContent { ScrollGeometryFixture(container: container, recorder: recorder, topInset: 50.0).Compose() }
        composeRule.waitForIdle()

        // Row 30 aligns below the inset, so the visible top edge is 50pt above it
        composeRule.onNodeWithText("Go 30").performClick()
        composeRule.waitForIdle()
        guard let geometry = recorder.geometry else {
            XCTFail("No geometry reported")
            return
        }
        XCTAssertEqual(geometry.contentInsets.top, 50.0, accuracy: 1.0)
        XCTAssertEqual(geometry.contentOffset.y, 30.0 * 56.0 - 50.0, accuracy: 2.0)
        XCTAssertEqual(geometry.contentSize.height, 60.0 * 56.0, accuracy: 2.0)
        // As on iOS, a scroll view's container leaves out its insets, while it is visible at its full size
        XCTAssertEqual(geometry.containerSize.height, 250.0, accuracy: 1.0)
        XCTAssertEqual(geometry.visibleRect.minY, geometry.contentOffset.y, accuracy: 0.5)
        XCTAssertEqual(geometry.visibleRect.height, 300.0, accuracy: 1.0)
        XCTAssertEqual(geometry.bounds.minY, geometry.contentOffset.y, accuracy: 0.5)
        XCTAssertEqual(geometry.bounds.height, 250.0, accuracy: 1.0)

        composeRule.onNodeWithText("Go 0").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(recorder.geometry?.contentOffset.y ?? 0.0, -50.0, accuracy: 1.0)
    }

    func assertUserScrollReportsGeometry(_ container: ScrollGeometryFixture.Container) {
        let recorder = ScrollGeometryRecorder()
        composeRule.setContent { ScrollGeometryFixture(container: container, recorder: recorder).Compose() }
        composeRule.waitForIdle()

        // A List tags both its container and its lazy column
        composeRule.onAllNodesWithTag("scroller").onFirst().performTouchInput { swipeUp() }
        composeRule.waitForIdle()
        XCTAssertGreaterThan(recorder.changes, 0)
        XCTAssertGreaterThan(recorder.geometry?.contentOffset.y ?? 0.0, 0.0)
    }
}

/// Records the geometry a fixture reports.
final class ScrollGeometryRecorder {
    var history: [String] = []
    var geometry: ScrollGeometry?
    var changes = 0
    var containerHeights: [Double] = []
    var optionalChanges: [String] = []
}

/// Sixty rows in a 300pt scroll container that reports its whole geometry, with buttons that scroll to a row.
struct ScrollGeometryFixture: View {
    enum Container {
        case scrollView
        case lazyVStack
        case lazyVGrid
        case list
    }

    let container: Container
    let recorder: ScrollGeometryRecorder
    var hasNestedScrollView = false
    /// The height of a `safeAreaInset` at the top of the scroll view, if any.
    var topInset: Double? = nil
    /// Whether every third row is 120pt and the others 40pt, rather than all 56pt.
    var hasMixedHeights = false
    @State var id: Int? = nil
    @State var recompositions = 0

    var body: some View {
        VStack(spacing: 0.0) {
            HStack {
                Button("Go 0") { id = 0 }
                Button("Go 10") { id = 10 }
                Button("Go 20") { id = 20 }
                Button("Go 30") { id = 30 }
            }
            HStack {
                Button("Go 40") { id = 40 }
                Button("Go 50") { id = 50 }
                Button("Go 59") { id = 59 }
            }
            // Changing this recomposes the scroll view without changing its content
            Button("Recompose") { recompositions += 1 }
                .opacity(recompositions >= 0 ? 1.0 : 0.0)
            insetScroller
                .accessibilityIdentifier("scroller")
                .scrollPosition(id: $id, anchor: UnitPoint.top)
                .onScrollGeometryChange(for: ScrollGeometry.self, of: { $0 }) { oldValue, newValue in
                    recorder.history.append("\(oldValue) -> \(newValue)")
                    recorder.geometry = newValue
                    recorder.changes += 1
                    recorder.containerHeights.append(Double(newValue.containerSize.height))
                }
                .onScrollGeometryChange(for: String.self, of: { $0.contentOffset.y > 100.0 ? "scrolled" : nil }) { oldValue, newValue in
                    recorder.optionalChanges.append("\(oldValue ?? "nil") -> \(newValue ?? "nil")")
                }
                .frame(height: 300.0)
        }
    }

    @ViewBuilder private var insetScroller: some View {
        if let topInset {
            scroller.safeAreaInset(edge: VerticalEdge.top) {
                Color.red.frame(height: topInset)
            }
        } else {
            scroller
        }
    }

    @ViewBuilder private var scroller: some View {
        switch container {
        case .scrollView:
            ScrollView {
                VStack(spacing: 0.0) {
                    rows
                }
            }
        case .lazyVStack:
            ScrollView {
                LazyVStack(spacing: 0.0) {
                    rows
                }
            }
        case .lazyVGrid:
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0.0) {
                    rows
                }
            }
        case .list:
            List {
                if hasNestedScrollView {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(0..<20, id: \.self) { index in
                                Text("Chip \(index)")
                            }
                        }
                    }
                    .frame(height: 40.0)
                }
                rows
            }
            .listStyle(.plain)
        }
    }

    private var rows: some View {
        ForEach(0..<60, id: \.self) { index in
            Text("Row \(index)")
                .frame(height: hasMixedHeights ? (index % 3 == 0 ? 120.0 : 40.0) : 56.0)
        }
    }
}
#endif
