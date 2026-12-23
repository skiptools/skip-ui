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
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeWithVelocity

/// Verifies `onScrollPhaseChange` in each scroll container.
///
/// Compose's test clock drives both the injected touches and the frames that a fling moves in, so phases and velocities
/// don't depend on how fast the tests run. Speeds and distances are in points, so they don't depend on the density either.
final class ScrollPhaseTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testAppearReportsIdleOnce() throws {
        let recorder = setContent(.scrollView)
        XCTAssertEqual(recorder.phases, ["idle -> idle"])
        XCTAssertEqual(recorder.velocities, [0.0])
    }

    func testDragReportsInteractingInScrollView() throws {
        assertDragReportsInteracting(.scrollView)
    }

    func testDragReportsInteractingInLazyVStack() throws {
        assertDragReportsInteracting(.lazyVStack)
    }

    func testDragReportsInteractingInLazyVGrid() throws {
        assertDragReportsInteracting(.lazyVGrid)
    }

    func testDragReportsInteractingInList() throws {
        assertDragReportsInteracting(.list)
    }

    func testDragReportsInteractingInLazyHStack() throws {
        assertDragReportsInteracting(.lazyHStack)
    }

    func testDragReportsInteractingInLazyHGrid() throws {
        assertDragReportsInteracting(.lazyHGrid)
    }

    func testFlingReportsVelocityInScrollView() throws {
        assertFlingReportsVelocity(.scrollView)
    }

    func testFlingReportsVelocityInLazyVStack() throws {
        assertFlingReportsVelocity(.lazyVStack)
    }

    func testFlingReportsVelocityInLazyVGrid() throws {
        assertFlingReportsVelocity(.lazyVGrid)
    }

    func testFlingReportsVelocityInList() throws {
        assertFlingReportsVelocity(.list)
    }

    func testFlingReportsVelocityInLazyHStack() throws {
        assertFlingReportsVelocity(.lazyHStack)
    }

    func testFlingReportsVelocityInLazyHGrid() throws {
        assertFlingReportsVelocity(.lazyHGrid)
    }

    // The rows before the thirtieth are never measured, so the geometry's offset is an estimate that jumps as rows of other
    // heights scroll in and out. The velocity must not
    func testFlingVelocityIgnoresEstimatedRowHeights() throws {
        let recorder = setContent(.lazyVStack, hasMixedHeights: true)
        // At these speeds rows scroll in or out during the frame that the velocity is measured in
        for speed in [1.5, 2.0, 2.5, 3.0] {
            composeRule.onNodeWithText("Jump 30").performClick()
            composeRule.waitForIdle()
            recorder.reset()
            fling(.lazyVStack, speed: speed)
            XCTAssertEqual(recorder.phases, ["idle -> interacting", "interacting -> decelerating", "decelerating -> idle"])
            XCTAssertEqual(recorder.velocities[1], speed, accuracy: speed * 0.2)
        }
    }

    // A drag that catches a fling takes over from it, without an idle phase between them
    func testDragDuringFlingReportsInteracting() throws {
        let recorder = setContent(.scrollView)
        recorder.reset()
        composeRule.mainClock.autoAdvance = false
        swipe(scroller, isVertical: true, speed: 2.0)
        composeRule.mainClock.advanceTimeBy(200)
        XCTAssertEqual(recorder.phases, ["idle -> interacting", "interacting -> decelerating"])
        // Only resume the clock after the drag, as it would run until the fling ends
        dragAndHold(isVertical: true)
        composeRule.mainClock.autoAdvance = true
        composeRule.waitForIdle()
        XCTAssertEqual(recorder.phases, ["idle -> interacting", "interacting -> decelerating", "decelerating -> interacting", "interacting -> idle"])
    }

    func testAnimatedScrollReportsAnimatingInScrollView() throws {
        assertAnimatedScrollReportsAnimating(.scrollView)
    }

    func testAnimatedScrollReportsAnimatingInLazyVStack() throws {
        assertAnimatedScrollReportsAnimating(.lazyVStack)
    }

    func testAnimatedScrollReportsAnimatingInLazyVGrid() throws {
        assertAnimatedScrollReportsAnimating(.lazyVGrid)
    }

    func testAnimatedScrollReportsAnimatingInList() throws {
        assertAnimatedScrollReportsAnimating(.list)
    }

    func testUnanimatedScrollReportsNothingInScrollView() throws {
        assertUnanimatedScrollReportsNothing(.scrollView)
    }

    func testUnanimatedScrollReportsNothingInLazyVStack() throws {
        assertUnanimatedScrollReportsNothing(.lazyVStack)
    }

    func testUnanimatedScrollReportsNothingInLazyVGrid() throws {
        assertUnanimatedScrollReportsNothing(.lazyVGrid)
    }

    func testUnanimatedScrollReportsNothingInList() throws {
        assertUnanimatedScrollReportsNothing(.list)
    }

    // As on iOS, every onScrollPhaseChange on a scroll view is called
    func testEveryActionIsCalled() throws {
        let recorder = setContent(.scrollView)
        recorder.reset()
        dragAndHold(isVertical: true)
        XCTAssertEqual(recorder.phases, ["idle -> interacting", "interacting -> idle"])
        XCTAssertEqual(recorder.outerPhases, recorder.phases)
    }

    // A scroll view in a row must not report its phases to the list's action
    func testNestedScrollViewDoesNotReportToOuterAction() throws {
        let recorder = setContent(.list, hasNestedScrollView: true)
        recorder.reset()
        swipe(composeRule.onAllNodesWithTag("nested").onFirst(), isVertical: false, speed: 1.0)
        composeRule.waitForIdle()
        XCTAssertGreaterThan(recorder.nestedPhases.count, 1)
        XCTAssertTrue(recorder.phases.isEmpty, "\(recorder.phases)")
    }

    // SkipFuseUI decodes these values by position
    func testBridgedActionReceivesPhasesGeometryAndVelocity() throws {
        let recorder = setContent(.scrollView)
        recorder.reset()
        fling(.scrollView, speed: 1.0)
        let values = recorder.bridgedValues
        XCTAssertEqual(values.count, 3)
        XCTAssertEqual(values.map { $0.count }, [16, 16, 16])
        XCTAssertEqual(values.map { $0[0] }, [0.0, 2.0, 3.0])
        XCTAssertEqual(values.map { $0[1] }, [2.0, 3.0, 0.0])
        // The content offset and container height
        XCTAssertGreaterThan(values[2][3], 0.0)
        XCTAssertEqual(values[2][11], 300.0, accuracy: 1.0)
        XCTAssertEqual(values[1][14], 0.0)
        XCTAssertEqual(values[1][15], recorder.velocities[1])
    }
}

private extension ScrollPhaseTests {
    /// A `List` tags both its container and its lazy column.
    var scroller: SemanticsNodeInteraction {
        return composeRule.onAllNodesWithTag("scroller").onFirst()
    }

    func setContent(_ container: ScrollPhaseFixture.Container, hasMixedHeights: Bool = false, hasNestedScrollView: Bool = false) -> ScrollPhaseRecorder {
        let recorder = ScrollPhaseRecorder()
        composeRule.setContent { ScrollPhaseFixture(container: container, recorder: recorder, hasMixedHeights: hasMixedHeights, hasNestedScrollView: hasNestedScrollView).Compose() }
        composeRule.waitForIdle()
        return recorder
    }

    /// Drags toward the content's end, and holds still before lifting so that the content stays where it is.
    func dragAndHold(isVertical: Bool) {
        scroller.performTouchInput {
            down(center)
            for _ in 0..<5 {
                moveBy(isVertical ? Offset(Float(0.0), Float(-20.0) * density) : Offset(Float(-20.0) * density, Float(0.0)))
            }
            advanceEventTime(500)
            up()
        }
        composeRule.waitForIdle()
    }

    /// Swipes across half of `node`, lifting at `speed` points per millisecond, toward the content's end when positive.
    func swipe(_ node: SemanticsNodeInteraction, isVertical: Bool, speed: Double) {
        node.performTouchInput {
            let near = isVertical ? Offset(centerX, height * Float(0.25)) : Offset(width * Float(0.25), centerY)
            let far = isVertical ? Offset(centerX, height * Float(0.75)) : Offset(width * Float(0.75), centerY)
            swipeWithVelocity(start: speed > 0.0 ? far : near, end: speed > 0.0 ? near : far, endVelocity: Float(abs(speed) * 1000.0) * density)
        }
    }

    /// Flings the content at `speed` points per millisecond, toward its end when positive.
    func fling(_ container: ScrollPhaseFixture.Container, speed: Double) {
        swipe(scroller, isVertical: container.isVertical, speed: speed)
        composeRule.waitForIdle()
    }

    func assertDragReportsInteracting(_ container: ScrollPhaseFixture.Container) {
        let recorder = setContent(container)
        XCTAssertEqual(recorder.phases, ["idle -> idle"])
        recorder.reset()
        dragAndHold(isVertical: container.isVertical)
        XCTAssertEqual(recorder.phases, ["idle -> interacting", "interacting -> idle"])
        XCTAssertEqual(recorder.velocities, [0.0, 0.0])
        XCTAssertGreaterThan(recorder.offset, 0.0)
    }

    func assertFlingReportsVelocity(_ container: ScrollPhaseFixture.Container) {
        let recorder = setContent(container)
        let phases = ["idle -> interacting", "interacting -> decelerating", "decelerating -> idle"]
        // Towards the end, then faster, then back
        for speed in [1.0, 2.0, -1.0] {
            recorder.reset()
            fling(container, speed: speed)
            XCTAssertEqual(recorder.phases, phases)
            // The velocity is the fling's average over its first frame, in which it slows a little
            XCTAssertEqual(recorder.velocities[1], speed, accuracy: abs(speed) * 0.2)
            XCTAssertEqual(recorder.velocities[0], 0.0)
            XCTAssertEqual(recorder.velocities[2], 0.0)
        }
        XCTAssertEqual(recorder.crossAxisVelocity, 0.0)
    }

    func assertAnimatedScrollReportsAnimating(_ container: ScrollPhaseFixture.Container) {
        let recorder = setContent(container)
        recorder.reset()
        composeRule.onNodeWithText("Animate 30").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(recorder.phases, ["idle -> animating", "animating -> idle"])
        XCTAssertEqual(recorder.velocities, [0.0, 0.0])
        XCTAssertGreaterThan(recorder.offset, 0.0)
    }

    func assertUnanimatedScrollReportsNothing(_ container: ScrollPhaseFixture.Container) {
        let recorder = setContent(container)
        recorder.reset()
        composeRule.onNodeWithText("Jump 30").performClick()
        composeRule.waitForIdle()
        XCTAssertTrue(recorder.phases.isEmpty, "\(recorder.phases)")
        // The content did scroll, as the next phase's geometry shows
        dragAndHold(isVertical: container.isVertical)
        XCTAssertGreaterThan(recorder.offset, 500.0)
    }
}

/// Records the phase changes a fixture reports.
final class ScrollPhaseRecorder {
    var phases: [String] = []
    var velocities: [Double] = []
    var crossAxisVelocity = 0.0
    /// The content offset along the scroll axis at the last change.
    var offset = 0.0
    var outerPhases: [String] = []
    var nestedPhases: [String] = []
    var bridgedValues: [[Double]] = []

    func reset() {
        phases = []
        velocities = []
        outerPhases = []
        nestedPhases = []
        bridgedValues = []
    }
}

/// Sixty rows or columns, 56pt long, in a 300pt long scroll container that reports its phases, with buttons that scroll to
/// the thirtieth.
struct ScrollPhaseFixture: View {
    enum Container {
        case scrollView
        case lazyVStack
        case lazyVGrid
        case list
        case lazyHStack
        case lazyHGrid

        var isVertical: Bool {
            return self != .lazyHStack && self != .lazyHGrid
        }
    }

    let container: Container
    let recorder: ScrollPhaseRecorder
    /// Whether every third row is 120pt and the others 40pt, rather than all 56pt.
    var hasMixedHeights = false
    var hasNestedScrollView = false
    @State var id: Int? = nil

    var body: some View {
        VStack(spacing: 0.0) {
            HStack {
                Button("Jump 30") { id = 30 }
                Button("Animate 30") { withAnimation { id = 30 } }
            }
            scroller
                .accessibilityIdentifier("scroller")
                .scrollPosition(id: $id, anchor: UnitPoint.topLeading)
                .onScrollPhaseChange { oldPhase, newPhase, context in
                    recorder.phases.append("\(oldPhase) -> \(newPhase)")
                    let velocity = context.velocity ?? CGVector.zero
                    recorder.velocities.append(container.isVertical ? velocity.dy : velocity.dx)
                    recorder.crossAxisVelocity = container.isVertical ? velocity.dx : velocity.dy
                    recorder.offset = container.isVertical ? context.geometry.contentOffset.y : context.geometry.contentOffset.x
                }
                .onScrollPhaseChange { oldPhase, newPhase in
                    recorder.outerPhases.append("\(oldPhase) -> \(newPhase)")
                }
                .onScrollPhaseChange(bridgedAction: { recorder.bridgedValues.append($0) })
                .frame(width: 300.0, height: 300.0)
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
                            ForEach(100..<140, id: \.self) { index in
                                Text("Chip \(index)")
                            }
                        }
                    }
                    .accessibilityIdentifier("nested")
                    .onScrollPhaseChange { oldPhase, newPhase in
                        recorder.nestedPhases.append("\(oldPhase) -> \(newPhase)")
                    }
                    .frame(height: 40.0)
                }
                rows
            }
            .listStyle(.plain)
        case .lazyHStack:
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0.0) {
                    columns
                }
            }
        case .lazyHGrid:
            ScrollView(.horizontal) {
                LazyHGrid(rows: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0.0) {
                    columns
                }
            }
        }
    }

    private var rows: some View {
        ForEach(0..<60, id: \.self) { index in
            Text("Row \(index)")
                .frame(height: hasMixedHeights ? (index % 3 == 0 ? 120.0 : 40.0) : 56.0)
        }
    }

    private var columns: some View {
        ForEach(0..<60, id: \.self) { index in
            Text("\(index)")
                .frame(width: 56.0)
        }
    }
}
#endif
