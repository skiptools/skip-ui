// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import android.os.Bundle
import android.os.SystemClock
import androidx.activity.ComponentActivity
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsFocused
import androidx.compose.ui.test.hasScrollToNodeAction
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToNode
import androidx.compose.ui.test.performTextInput
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.test.platform.app.InstrumentationRegistry

/// The keyboard must not cover the focused field, in the main window or in a sheet.
///
/// SkipUI pads for the keyboard itself in `PresentationRoot`: the activity draws edge to edge, and since
/// material3 1.5 `ModalBottomSheet` no longer applies its own `imePadding`. These tests need a real input method.
final class KeyboardAvoidanceTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<EdgeToEdgeTestActivity>()
    /// The first keyboard after an API 28 emulator's cold boot can take more than 10 seconds to appear.
    static let keyboardTimeoutMillis: Int64 = 30_000

    func testSheetListEndsAboveKeyboard() throws {
        if isRobolectric { throw XCTSkip("Needs a real input method") }
        composeRule.setContent { PresentationRoot(context: ComposeContext()) { context in SheetKeyboardFixture().Compose(context: context) } }
        let restingListBottom = bottomOnScreen(composeRule.onNode(hasScrollToNodeAction()).fetchSemanticsNode())
        composeRule.onNode(hasSetTextAction()).performClick()
        composeRule.onNode(hasSetTextAction()).performTextInput("sheet")
        composeRule.onNode(hasSetTextAction().and(hasText("sheet"))).assertIsFocused()
        // Measure after typing: the keyboard's suggestion strip may change its height.
        let imeTop = settledKeyboardTop()

        XCTAssertGreaterThan(restingListBottom, imeTop, "The fixture should place the list where the keyboard would cover it")
        let list = composeRule.onNode(hasScrollToNodeAction()).fetchSemanticsNode()
        XCTAssertLessThanOrEqual(bottomOnScreen(list), imeTop + Float(1), "The sheet's list should end above the keyboard at \(imeTop)")
        let field = composeRule.onNode(hasSetTextAction()).fetchSemanticsNode()
        XCTAssertLessThanOrEqual(bottomOnScreen(field), imeTop + Float(1), "The focused field should be above the keyboard at \(imeTop)")

        // The last row must be reachable while the keyboard is open.
        composeRule.onNode(hasScrollToNodeAction()).performScrollToNode(hasText("Content row 39"))
        let imeTopAfterScroll = settledKeyboardTop()
        let lastRow = composeRule.onNodeWithText("Content row 39").assertIsDisplayed().fetchSemanticsNode()
        XCTAssertLessThanOrEqual(bottomOnScreen(lastRow), imeTopAfterScroll + Float(1), "The last row should scroll above the keyboard at \(imeTopAfterScroll)")
    }

    func testFocusedFieldAtBottomMovesAboveKeyboard() throws {
        if isRobolectric { throw XCTSkip("Needs a real input method") }
        composeRule.setContent { PresentationRoot(context: ComposeContext()) { context in BottomFieldFixture().Compose(context: context) } }
        let field = composeRule.onNodeWithTag("bottom-field", useUnmergedTree: true)
        let restingBottom = bottomOnScreen(field.fetchSemanticsNode())
        field.performClick()
        let imeTop = settledKeyboardTop()
        XCTAssertGreaterThan(restingBottom, imeTop, "The fixture should place the field where the keyboard would cover it")
        XCTAssertLessThanOrEqual(bottomOnScreen(field.fetchSemanticsNode()), imeTop + Float(1), "The focused field should be above the keyboard at \(imeTop)")

        field.performTextInput("typed")
        composeRule.onNode(hasSetTextAction().and(hasText("typed"))).assertExists()

        // Once the keyboard hides, the field returns to the bottom of the window.
        hideKeyboard {
            bottomOnScreen(field.fetchSemanticsNode()) >= restingBottom - Float(1)
        }
    }

    /// The keyboard's top edge in screen pixels once it has stopped moving; fails if no keyboard appears.
    private func settledKeyboardTop() -> Float {
        let deadline = SystemClock.uptimeMillis() + Self.keyboardTimeoutMillis
        var last: Int? = nil
        var stableSince = SystemClock.uptimeMillis()
        while SystemClock.uptimeMillis() < deadline {
            let top = keyboardTop()
            let now = SystemClock.uptimeMillis()
            if top == nil || top != last {
                stableSince = now
            } else if now - stableSince >= 500 {
                // Let insets animations and the layout that follows them finish.
                composeRule.waitForIdle()
                return Float(top!)
            }
            last = top
            Thread.sleep(forTimeInterval: 0.1)
        }
        fatalError("No settled keyboard within \(Self.keyboardTimeoutMillis) ms (last top: \(String(describing: last)))")
    }

    /// The keyboard's top edge in screen pixels, or nil if it isn't showing, from the activity window's insets.
    /// The activity draws edge to edge, so its window fills the screen and its coordinates are screen coordinates.
    /// Its insets include the keyboard even while a sheet's window has focus.
    private func keyboardTop() -> Int? {
        let decorView = composeRule.activity.window.decorView
        var top: Int? = nil
        InstrumentationRegistry.getInstrumentation().runOnMainSync {
            if let insets = ViewCompat.getRootWindowInsets(decorView), insets.isVisible(imeInsetsType) {
                let keyboardHeight = insets.getInsets(imeInsetsType).bottom
                if keyboardHeight > 0 {
                    top = decorView.height - keyboardHeight
                }
            }
        }
        return top
    }

    /// Hide the keyboard and wait until it is gone and `settled` holds.
    private func hideKeyboard(until settled: @escaping () -> Bool) {
        let activity = composeRule.activity
        activity.runOnUiThread {
            WindowCompat.getInsetsController(activity.window, activity.window.decorView).hide(imeInsetsType)
        }
        composeRule.waitUntil(10_000) { !isKeyboardVisible() && settled() }
    }

    private func isKeyboardVisible() -> Bool {
        let decorView = composeRule.activity.window.decorView
        var isVisible = false
        InstrumentationRegistry.getInstrumentation().runOnMainSync {
            isVisible = ViewCompat.getRootWindowInsets(decorView)?.isVisible(imeInsetsType) == true
        }
        return isVisible
    }

    /// The node's bottom edge in screen pixels, comparable across the app, dialog and input method windows.
    private func bottomOnScreen(_ node: SemanticsNode) -> Float {
        return node.positionOnScreen.y + Float(node.size.height)
    }
}

/// Draws behind the system bars and the keyboard, as Skip apps do, so SkipUI must pad for the keyboard itself.
class EdgeToEdgeTestActivity: ComponentActivity {
    override init() {
        super.init()
    }

    override func onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
    }
}

// `WindowInsetsCompat.Type` would transpile as a Swift metatype.
// SKIP INSERT: private val imeInsetsType = WindowInsetsCompat.Type.ime()

/// A sheet whose list starts with a text field and is too long to fit above the keyboard.
struct SheetKeyboardFixture: View {
    @State var isPresented = true
    @State var text = ""

    var body: some View {
        Text("Presenter")
            .sheet(isPresented: $isPresented) {
                NavigationStack {
                    List {
                        TextField("Text", text: $text)
                        ForEach(0..<40) { index in
                            Text("Content row \(index)")
                        }
                    }
                    .navigationTitle("Sheet")
                }
            }
    }
}

/// A multiline field pinned to the bottom of the window, where the keyboard would cover it.
struct BottomFieldFixture: View {
    @State var text = ""

    var body: some View {
        VStack {
            Spacer()
            TextField("Bottom field", text: $text, axis: .vertical)
                .lineLimit(3, reservesSpace: true)
                .accessibilityIdentifier("bottom-field")
        }
    }
}
#endif
