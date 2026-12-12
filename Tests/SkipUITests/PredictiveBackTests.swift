// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.activity.ComponentActivity
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.navigationevent.DirectNavigationEventInput
import androidx.navigationevent.NavigationEvent

/// Predictive back in a `NavigationStack`, which is Navigation3's `NavDisplay`.
///
/// `NavDisplay` seeks a transition while the gesture is in progress, and Compose animation 1.12 changed when that
/// transition ends.
final class PredictiveBackTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()
    /// Drives predictive back through the activity's `NavigationEventDispatcher`, the path the platform's
    /// `OnBackInvokedCallback` takes, so the progress steps are deterministic.
    private let backInput = DirectNavigationEventInput()
    private var isBackInputAdded = false

    override func tearDown() {
        if isBackInputAdded {
            composeRule.runOnUiThread { composeRule.activity.navigationEventDispatcher.removeInput(backInput) }
        }
        super.tearDown()
    }

    func testMidGestureShowsBothDestinationsAndFollowsProgress() throws {
        pushDestination()
        startBackGesture(tenths: 2)
        composeRule.onNodeWithText("Pushed screen").assertExists()
        composeRule.onNodeWithText("Root screen").assertExists()
        let earlyLeft = pushedScreenLeft()

        // NavigationStack's predictive pop slides the pushed screen out to the right as the gesture progresses.
        advanceBackGesture(fromTenths: 3, toTenths: 6)
        let laterLeft = pushedScreenLeft()
        XCTAssertGreaterThan(laterLeft, earlyLeft + Float(10), "The pushed screen should slide right as the gesture progresses, from \(earlyLeft) to \(laterLeft)")
        sendBack { backInput.backCancelled() }
    }

    func testCancelKeepsPushedDestination() throws {
        pushDestination()
        startBackGesture(tenths: 5)
        sendBack { backInput.backCancelled() }
        composeRule.onNodeWithText("Pushed screen").assertExists()
        composeRule.onNodeWithText("Root screen").assertDoesNotExist()

        // The destination still pops after a cancelled gesture.
        composeRule.runOnUiThread { composeRule.activity.onBackPressedDispatcher.onBackPressed() }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Root screen").assertExists()
        composeRule.onNodeWithText("Pushed screen").assertDoesNotExist()
    }

    func testCommitPopsDestination() throws {
        pushDestination()
        startBackGesture(tenths: 6)
        sendBack { backInput.backCompleted() }
        composeRule.onNodeWithText("Root screen").assertExists()
        composeRule.onNodeWithText("Pushed screen").assertDoesNotExist()

        // The stack still pushes after a predictive pop.
        tapPush()
        composeRule.onNodeWithText("Pushed screen").assertExists()
    }

    private func pushDestination() {
        composeRule.setContent { PredictiveBackFixture().Compose() }
        composeRule.runOnUiThread { composeRule.activity.navigationEventDispatcher.addInput(backInput) }
        isBackInputAdded = true
        tapPush()
        composeRule.onNodeWithText("Pushed screen").assertExists()
        composeRule.onNodeWithText("Root screen").assertDoesNotExist()
    }

    /// Start a back swipe from the left edge and advance its progress to `tenths` tenths, one tenth at a time.
    private func startBackGesture(tenths: Int) {
        sendBack { backInput.backStarted(backEvent(progress: Float(0))) }
        advanceBackGesture(fromTenths: 1, toTenths: tenths)
    }

    private func advanceBackGesture(fromTenths: Int, toTenths: Int) {
        for step in fromTenths...toTenths {
            let progress = Float(step) / Float(10)
            sendBack { backInput.backProgressed(backEvent(progress: progress)) }
        }
    }

    private func pushedScreenLeft() -> Float {
        return composeRule.onNodeWithText("Pushed screen").fetchSemanticsNode().boundsInRoot.left
    }

    private func sendBack(_ action: @escaping () -> Void) {
        composeRule.runOnUiThread { action() }
        composeRule.waitForIdle()
    }

    private func backEvent(progress: Float) -> NavigationEvent {
        return NavigationEvent(touchX: Float(10) + Float(600) * progress, touchY: Float(600), progress: progress, swipeEdge: NavigationEvent.EDGE_LEFT)
    }

    private func tapPush() {
        let node = composeRule.onNode(hasText("Push").and(hasClickAction()))
        node.performClick()
        composeRule.waitForIdle()
    }
}

/// Pushes with a button rather than a `NavigationLink`, which ignores taps within 0.35 wall-clock seconds of the last.
struct PredictiveBackFixture: View {
    @State var path: [Int] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack {
                Text("Root screen")
                Button("Push") { path.append(1) }
            }
            .navigationDestination(for: Int.self) { _ in
                Text("Pushed screen")
            }
        }
    }
}
#endif
