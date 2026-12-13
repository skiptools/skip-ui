// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.ime
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat

/// The keyboard moves on every frame as it shows and hides. Containers that react to it must not re-evaluate their
/// content on each of those frames.
final class KeyboardRecompositionTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    func testKeyboardFramesDoNotReevaluateListRows() throws {
        let counter = RecompositionCounter()
        install(KeyboardListFixture(counter: counter))
        assertKeyboardFramesKeep(counter, "list rows")
    }

    func testKeyboardFramesDoNotReevaluateStackContent() throws {
        let counter = RecompositionCounter()
        install(StackFixture(counter: counter) { EmptyView() })
        composeRule.onNodeWithText("Counted content").assertIsDisplayed()
        assertKeyboardFramesKeep(counter, "the stack's content")
    }

    func testKeyboardFramesDoNotReevaluateSheetContent() throws {
        let counter = RecompositionCounter()
        install(KeyboardSheetFixture(counter: counter))
        composeRule.onNodeWithText("Sheet content").assertIsDisplayed()
        assertKeyboardFramesKeep(counter, "the sheet's content")
    }

    private func assertKeyboardFramesKeep(_ counter: RecompositionCounter, _ what: String) {
        composeRule.waitForIdle()
        let initial = counter.count
        XCTAssertGreaterThan(initial, 0)
        // Each inset is a frame of the keyboard animating in, then out
        for bottom in [100, 200, 300, 200, 100, 0] {
            setKeyboardBottom(bottom)
            composeRule.onNodeWithText("Keyboard \(bottom)").assertExists()
        }
        XCTAssertEqual(counter.count, initial, "Keyboard frames re-evaluated \(what) (\(initial) → \(counter.count))")
    }

    /// Report a keyboard of the given height to the window's views, as the system does on each frame of its animation.
    private func setKeyboardBottom(_ bottom: Int) {
        // SKIP INSERT: composeRule.runOnIdle { ViewCompat.dispatchApplyWindowInsets(composeRule.activity.window.decorView, WindowInsetsCompat.Builder().setInsets(WindowInsetsCompat.Type.ime(), Insets.of(0, 0, 0, bottom)).setVisible(WindowInsetsCompat.Type.ime(), bottom > 0).build()) }
        composeRule.waitForIdle()
    }

    private func install(_ view: any View) {
        composeRule.setContent {
            Box {
                PresentationRoot(defaultColorScheme: ColorScheme.light, context: remember { ComposeContext() }) { context in view.Compose(context: context) }
                KeyboardProbe()
            }
        }
        composeRule.waitForIdle()
    }
}

/// Show the keyboard height that Compose sees, to check that the reported insets arrive. In its own function, so that
/// its reads don't recompose the content under test.
@Composable func KeyboardProbe() {
    androidx.compose.material3.Text("Keyboard \(WindowInsets.ime.getBottom(LocalDensity.current))")
}

struct KeyboardListFixture: View {
    let counter: RecompositionCounter

    var body: some View {
        List {
            ScrollHeader(counter: counter)
            ForEach(0..<20) { index in
                Text("Row \(index)")
            }
        }
    }
}

struct KeyboardSheetFixture: View {
    let counter: RecompositionCounter
    @State var isPresented = true

    var body: some View {
        Text("Presenter")
            .sheet(isPresented: $isPresented) {
                SheetContent(counter: counter)
            }
    }
}
#endif
