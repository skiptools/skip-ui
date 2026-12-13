// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
#endif

final class RecompositionLogTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    func testCountsBodyEvaluationsPerViewTypeWhenEnabled() throws {
        #if !SKIP
        throw XCTSkip("RecompositionLog is Android-only")
        #else
        RecompositionLog.reset()
        RecompositionLog.enable()
        defer {
            RecompositionLog.disable()
            RecompositionLog.reset()
        }
        let tick = State(initialValue: 0)

        composeRule.setContent {
            RecompositionLogParent(tick: tick).Compose()
        }
        composeRule.waitForIdle()

        let parentBodies = RecompositionLog.bodyCount("RecompositionLogParent")
        let childBodies = RecompositionLog.bodyCount("RecompositionLogChild")
        XCTAssertGreaterThan(parentBodies, 0)
        XCTAssertGreaterThan(childBodies, 0)
        XCTAssertGreaterThan(RecompositionLog.composeCount("RecompositionLogParent"), 0)

        // The state is read in the VStack's content, so the VStack re-evaluates its children, including the child
        // whose input didn't change, but not the parent's body
        tick.wrappedValue = 1
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("recomposition-log-parent").assertTextEquals("tick 1")
        XCTAssertEqual(RecompositionLog.bodyCount("RecompositionLogParent"), parentBodies)
        XCTAssertEqual(RecompositionLog.bodyCount("RecompositionLogChild"), childBodies + 1)

        RecompositionLog.flush()
        RecompositionLog.reset()
        XCTAssertEqual(RecompositionLog.bodyCount("RecompositionLogChild"), 0)
        #endif
    }

    func testRecordsNothingWhenDisabled() throws {
        #if !SKIP
        throw XCTSkip("RecompositionLog is Android-only")
        #else
        RecompositionLog.enable()
        RecompositionLog.disable()
        RecompositionLog.reset()
        let tick = State(initialValue: 0)

        composeRule.setContent {
            RecompositionLogParent(tick: tick).Compose()
        }
        composeRule.waitForIdle()
        tick.wrappedValue = 1
        composeRule.waitForIdle()

        composeRule.onNodeWithTag("recomposition-log-parent").assertTextEquals("tick 1")
        XCTAssertEqual(RecompositionLog.bodyCount("RecompositionLogParent"), 0)
        XCTAssertEqual(RecompositionLog.bodyCount("RecompositionLogChild"), 0)
        XCTAssertEqual(RecompositionLog.composeCount("RecompositionLogParent"), 0)
        #endif
    }
}

#if SKIP
private struct RecompositionLogParent: View {
    let tick: State<Int>

    var body: some View {
        VStack {
            Text("tick \(tick.wrappedValue)")
                .accessibilityIdentifier("recomposition-log-parent")
            RecompositionLogChild(label: "child")
        }
    }
}

private struct RecompositionLogChild: View {
    let label: String

    var body: some View {
        Text(label)
    }
}
#endif
