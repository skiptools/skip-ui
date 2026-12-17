// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
@testable import SkipUI
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.ime
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat

/// A list at the bottom of the safe area contributes the bottom bars' preferences. It must stay bottom-adjacent while
/// the keyboard animates, rather than briefly losing and regaining adjacency, which churns those preferences.
final class BottomAdjacencyTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    func testKeyboardFramesKeepListBottomAdjacent() throws {
        if !isRobolectric { throw XCTSkip("Requires Robolectric to dispatch synthetic keyboard insets") }
        let recorder = BottomAdjacencyRecorder()
        install(BottomAdjacencyRecordingList(recorder: recorder))
        assertKeyboardFramesKeepBottomAdjacency(recorder)
    }

    func testKeyboardFramesKeepTabbedStackListBottomAdjacent() throws {
        try checkTabbedStack(version: 3)
    }

    func testKeyboardFramesOriginalLayout() throws { try checkTabbedStack(version: 0) }
    func testKeyboardFramesColumnLayout() throws { try checkTabbedStack(version: 1) }
    func testKeyboardFramesOverlayLayout() throws { try checkTabbedStack(version: 2) }

    private func checkTabbedStack(version: Int) throws {
        if !isRobolectric { throw XCTSkip("Requires Robolectric to dispatch synthetic keyboard insets") }
        let recorder = BottomAdjacencyRecorder()
        install(TabView {
            NavigationStack {
                BottomAdjacencyRecordingList(recorder: recorder)
                    .navigationTitle("Title")
            }
            .tabItem { Label("Main", systemImage: "star") }
        }.layoutImplementationVersion(version))
        assertKeyboardFramesKeepBottomAdjacency(recorder)
    }

    func testKeyboardWhileMinimizingInTab() throws {
        if !isRobolectric { throw XCTSkip("Requires Robolectric to dispatch synthetic keyboard insets") }
        let recorder = BottomAdjacencyRecorder()
        install(TabView {
            NavigationStack {
                BottomAdjacencyRecordingList(recorder: recorder)
                    .navigationTitle("Title")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
            }
            .tabItem { Label("Main", systemImage: "star") }
        })
        XCTAssertNotNil(recorder.bar?.minimizer)
        assertKeyboardFramesKeepBottomAdjacency(recorder)
    }

    private func assertKeyboardFramesKeepBottomAdjacency(_ recorder: BottomAdjacencyRecorder) {
        XCTAssertEqual(recorder.isAdjacent, true, "The list did not start bottom-adjacent")
        recorder.changes = 0
        let initialBottom = recorder.listBottom
        // Each inset is a frame of the keyboard animating in, then out
        for bottom in [100, 200, 300, 200, 100, 0] {
            if let minimizer = recorder.bar?.minimizer {
                composeRule.runOnIdle { minimizer.visible.value = Float(1.0) - Float(bottom) / Float(300.0) }
            }
            setKeyboardBottom(bottom)
            composeRule.onNodeWithText("Keyboard \(bottom)").assertExists()
            if bottom == 300 {
                XCTAssertLessThan(recorder.listBottom, initialBottom, "The keyboard did not resize the list")
            }
        }
        XCTAssertEqual(recorder.changes, 0, "The list's bottom adjacency changed \(recorder.changes) times as the keyboard moved")
        XCTAssertEqual(recorder.isAdjacent, true, "The list did not end bottom-adjacent")
        XCTAssertEqual(recorder.listBottom, initialBottom, "The list did not return to its size once the keyboard hid")
    }

    /// Report a keyboard of the given height to the window, as the system does on each frame of its animation.
    private func setKeyboardBottom(_ bottom: Int) {
        // SKIP INSERT: val insets = WindowInsetsCompat.Builder().setInsets(WindowInsetsCompat.Type.ime(), Insets.of(0, 0, 0, bottom)).setVisible(WindowInsetsCompat.Type.ime(), bottom > 0).build()
        // SKIP INSERT: composeRule.runOnIdle { ViewCompat.dispatchApplyWindowInsets(composeRule.activity.window.decorView, insets) }
        composeRule.waitForIdle()
    }

    /// Install under a `PresentationRoot`, as an app's `Main.kt` does, so that containers get a safe area.
    private func install(_ view: any View) {
        composeRule.setContent {
            Box {
                PresentationRoot(defaultColorScheme: ColorScheme.light, context: remember { ComposeContext() }) { context in view.Compose(context: context) }
                BottomAdjacencyKeyboardProbe()
            }
        }
        composeRule.waitForIdle()
    }
}

/// Records whether a list contributes the tab bar preferences that it contributes only when bottom-adjacent.
final class BottomAdjacencyRecorder {
    var bar: FloatingBar?
    var isAdjacent: Bool?
    var changes = 0
    /// The bottom of the list in the window.
    var listBottom = Float(0.0)

    func record(_ isAdjacent: Bool) {
        if let previous = self.isAdjacent, previous != isAdjacent {
            changes += 1
        }
        self.isAdjacent = isAdjacent
    }
}

/// A list whose tab bar preferences are collected here, so that the recorder sees each change in its bottom adjacency.
struct BottomAdjacencyRecordingList: View {
    let recorder: BottomAdjacencyRecorder

    var body: some View {
        ComposeView { context in
            recorder.bar = EnvironmentValues.shared._floatingTopBar
            RecordBottomAdjacency(recorder: recorder) {
                List {
                    ForEach(0..<40) { index in
                        Text("Row \(index)")
                    }
                }
                .Compose(context: context.content(modifier: context.modifier.onGloballyPositioned { recorder.listBottom = $0.boundsInWindow().bottom }))
            }
        }
    }
}

@Composable func RecordBottomAdjacency(recorder: BottomAdjacencyRecorder, content: @Composable () -> Void) {
    let preferences = remember { mutableStateOf(Preference<ToolbarBarPreferences>(key: TabBarPreferenceKey.self)) }
    let collector = PreferenceCollector<ToolbarBarPreferences>(key: TabBarPreferenceKey.self, state: preferences)
    PreferenceValues.shared.collectPreferences([collector]) {
        content()
    }
    let isAdjacent = !preferences.value.nodes.isEmpty
    SideEffect { recorder.record(isAdjacent) }
}

/// Show the keyboard height that Compose sees, to check that the reported insets arrive. In its own function, so that
/// its reads don't recompose the content under test.
@Composable func BottomAdjacencyKeyboardProbe() {
    androidx.compose.material3.Text("Keyboard \(WindowInsets.ime.getBottom(LocalDensity.current))")
}
#endif
