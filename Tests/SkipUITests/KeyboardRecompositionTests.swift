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
import androidx.compose.ui.platform.LocalView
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
    /// The view of a sheet's window, which gets its own insets.
    let sheetWindow = SheetWindowHolder()

    func testKeyboardFramesDoNotReevaluateListRows() throws {
        try skipUnlessRobolectric()
        let counter = RecompositionCounter()
        install(KeyboardListFixture(counter: counter))
        assertKeyboardFramesKeep(counter, "list rows")
    }

    func testKeyboardFramesDoNotReevaluateStackContent() throws {
        try skipUnlessRobolectric()
        let counter = RecompositionCounter()
        install(StackFixture(counter: counter) { EmptyView() })
        composeRule.onNodeWithText("Counted content").assertIsDisplayed()
        assertKeyboardFramesKeep(counter, "the stack's content")
    }

    func testKeyboardFramesDoNotReevaluateSheetContent() throws {
        try skipUnlessRobolectric()
        let counter = RecompositionCounter()
        let builderCounter = RecompositionCounter()
        install(KeyboardSheetFixture(counter: counter, builderCounter: builderCounter, sheetWindow: sheetWindow))
        composeRule.onNodeWithText("Sheet content").assertIsDisplayed()
        XCTAssertNotNil(sheetWindow.view, "The sheet's keyboard probe did not compose")
        let initialBuilder = builderCounter.count
        assertKeyboardFramesKeep(counter, "the sheet's content")
        XCTAssertEqual(builderCounter.count, initialBuilder, "Keyboard frames re-ran the sheet's content builder (\(initialBuilder) → \(builderCounter.count))")
    }

    /// The test reports keyboard insets itself, which only reach Compose under Robolectric. On a device, the platform's
    /// window insets can't carry them below API 30, and the real input method's insets replace them.
    private func skipUnlessRobolectric() throws {
        if !isRobolectric { throw XCTSkip("Reported keyboard insets only reach Compose under Robolectric") }
    }

    private func assertKeyboardFramesKeep(_ counter: RecompositionCounter, _ what: String) {
        composeRule.waitForIdle()
        let initial = counter.count
        XCTAssertGreaterThan(initial, 0)
        // Each inset is a frame of the keyboard animating in, then out
        for bottom in [100, 200, 300, 200, 100, 0] {
            setKeyboardBottom(bottom)
            composeRule.onNodeWithText("Keyboard \(bottom)").assertExists()
            if sheetWindow.view != nil {
                composeRule.onNodeWithText("Sheet keyboard \(bottom)").assertExists()
            }
        }
        XCTAssertEqual(counter.count, initial, "Keyboard frames re-evaluated \(what) (\(initial) → \(counter.count))")
    }

    /// Report a keyboard of the given height to the windows' views, as the system does on each frame of its animation.
    private func setKeyboardBottom(_ bottom: Int) {
        // SKIP INSERT: val insets = WindowInsetsCompat.Builder().setInsets(WindowInsetsCompat.Type.ime(), Insets.of(0, 0, 0, bottom)).setVisible(WindowInsetsCompat.Type.ime(), bottom > 0).build()
        // SKIP INSERT: composeRule.runOnIdle { listOfNotNull(composeRule.activity.window.decorView, sheetWindow.view?.rootView).distinct().forEach { ViewCompat.dispatchApplyWindowInsets(it, insets) } }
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

final class SheetWindowHolder {
    var view: android.view.View?
}

/// Show the keyboard height that a sheet's window sees, and record the window's view, so that the test can report
/// insets to it.
@Composable func SheetKeyboardProbe(sheetWindow: SheetWindowHolder) {
    sheetWindow.view = LocalView.current
    androidx.compose.material3.Text("Sheet keyboard \(WindowInsets.ime.getBottom(LocalDensity.current))")
}

struct KeyboardSheetFixture: View {
    let counter: RecompositionCounter
    let builderCounter: RecompositionCounter
    let sheetWindow: SheetWindowHolder
    @State var isPresented = true

    var body: some View {
        Text("Presenter")
            .sheet(isPresented: $isPresented) {
                sheetContent()
            }
    }

    /// The sheet's content, counting each time its builder runs.
    private func sheetContent() -> some View {
        builderCounter.count += 1
        return VStack {
            SheetContent(counter: counter)
            ComposeView { _ in SheetKeyboardProbe(sheetWindow: sheetWindow) }
        }
    }
}
#endif
