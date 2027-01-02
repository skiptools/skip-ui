// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.navigationevent.DirectNavigationEventInput
import androidx.navigationevent.NavigationEvent

/// Predictive back in a `NavigationStack`, which is Navigation3's `NavDisplay`, and in a collapsed `NavigationSplitView`,
/// which is Material 3's list-detail scaffold.
///
/// `NavDisplay` seeks a transition while the gesture is in progress, and Compose animation 1.12 changed when that
/// transition ends. The scaffold scales its columns while the gesture is in progress.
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

    func testSplitViewColumnsKeepSafeAreaThroughGesture() throws {
        installCollapsedSplitView()
        let detailTop = top("Detail row")
        startBackGesture(tenths: 1)
        for tenths in 2...10 {
            advanceBackGesture(fromTenths: tenths, toTenths: tenths)
            assertKeepsSafeArea(detailTop, top("Detail row"), "The detail column should stay put at \(tenths) tenths")
        }
        // The sidebar column first composes during the gesture.
        let sidebarTop = top("Sidebar row")
        sendBack { backInput.backCompleted() }
        composeRule.onNodeWithText("Detail row").assertDoesNotExist()
        assertKeepsSafeArea(top("Sidebar row"), sidebarTop, "The sidebar column should already be where it ends up")
    }

    func testSplitViewColumnKeepsSafeAreaInFirstFramesOfGesture() throws {
        installCollapsedSplitView()
        let detailTop = top("Detail row")
        sendBack { backInput.backStarted(backEvent(progress: Float(0))) }
        // A slow swipe starts with a scale so close to 1 that it moves the column's edges by a fraction of a pixel.
        for thousandths in 1...20 {
            sendBack { backInput.backProgressed(backEvent(progress: Float(thousandths) / Float(1000))) }
            assertKeepsSafeArea(detailTop, top("Detail row"), "The detail column should stay put at \(thousandths) thousandths")
        }
        sendBack { backInput.backCancelled() }
    }

    /// The scaffold draws the columns of a collapsed split view at down to 95% during the gesture, which moves them by at
    /// most 10 px here. A column that loses its safe area edge moves by the whole 100 px inset.
    private func assertKeepsSafeArea(_ expected: Float, _ actual: Float, _ message: String) {
        XCTAssertEqual(expected, actual, accuracy: Float(10), message)
    }

    /// The unclipped top of a text. A column's semantics are cleared while the scaffold animates it out, hence unmerged.
    private func top(_ text: String) -> Float {
        return composeRule.onNodeWithText(text, useUnmergedTree: true).fetchSemanticsNode().positionInRoot.y
    }

    /// Show the detail column of a collapsed split view, 300 × 400 px with a 100 px status bar and a 20 px navigation bar.
    private func installCollapsedSplitView() {
        composeRule.setContent {
            let presentation = remember { mutableStateOf<Rect?>(nil) }
            CompositionLocalProvider(LocalDensity.provides(Density(Float(1.0)))) {
                Box(modifier: Modifier.size(300.dp, 400.dp).onGloballyPositioned { presentation.value = $0.boundsInWindow() }) {
                    if let bounds = presentation.value {
                        let safe = Rect(left: bounds.left, top: bounds.top + Float(100.0), right: bounds.right, bottom: bounds.bottom - Float(20.0))
                        let systemBars: Edge.Set = [.top, .bottom]
                        EnvironmentValues.shared.setValues {
                            $0.set_safeArea(SafeArea(presentation: bounds, safe: safe, absoluteSystemBars: systemBars))
                            return ComposeResult.ok
                        } in: {
                            Box(modifier: Modifier.fillMaxSize().padding(top: 100.dp, bottom: 20.dp)) {
                                CollapsedSplitViewFixture().Compose()
                            }
                        }
                    }
                }
            }
        }
        composeRule.runOnUiThread { composeRule.activity.navigationEventDispatcher.addInput(backInput) }
        isBackInputAdded = true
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

private struct CollapsedSplitViewFixture: View {
    var body: some View {
        // As SkipFuseUI's `.environment(\.horizontalSizeClass, .compact)` sets it
        let compact = EnvironmentSupport(builtinValue: UserInterfaceSizeClass.compact.rawValue)
        NavigationSplitView(preferredCompactColumn: .constant(NavigationSplitViewColumn.detail)) {
            List { Text("Sidebar row") }
        } detail: {
            List { Text("Detail row") }
        }
        .environment(bridgedKey: "horizontalSizeClass", value: compact)
    }
}
#endif
