// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.window.DialogWindowProvider
import androidx.core.view.WindowCompat

/// An app's theme may give `background` a color of its own, which decides the color scheme along with the theme.
final class ColorSchemeTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    /// A tan with a luminance of 0.45.
    private let tan = androidx.compose.ui.graphics.Color(0xFFC2B280)

    func testColorSchemeWithCustomBackground() throws {
        composeRule.setContent {
            MaterialTheme(colorScheme: lightColorScheme().copy(background: tan)) {
                PresentationRoot(context: ComposeContext()) { context in ColorSchemeLabel().Compose(context: context) }
            }
            MaterialTheme(colorScheme: darkColorScheme()) {
                ColorSchemeLabel(prefix: "Dark theme is").Compose(context: ComposeContext())
            }
        }
        composeRule.onNodeWithText("Scheme is light").assertExists()
        composeRule.onNodeWithText("Dark theme is dark").assertExists()
    }

    func testColorSchemeKeepsDarkAndDarkThemeBackgrounds() throws {
        let navy = androidx.compose.ui.graphics.Color(0xFF0A1F44)
        let grey = androidx.compose.ui.graphics.Color(0xFFCCCCCC)
        composeRule.setContent {
            MaterialTheme(colorScheme: lightColorScheme().copy(background: navy)) {
                ColorSchemeLabel(prefix: "Navy is").Compose(context: ComposeContext())
            }
            MaterialTheme(colorScheme: darkColorScheme().copy(background: tan)) {
                ColorSchemeLabel(prefix: "Tan in a dark theme is").Compose(context: ComposeContext())
            }
            MaterialTheme(colorScheme: darkColorScheme().copy(background: grey)) {
                ColorSchemeLabel(prefix: "Grey in a dark theme is").Compose(context: ComposeContext())
            }
        }
        composeRule.onNodeWithText("Navy is dark").assertExists()
        composeRule.onNodeWithText("Tan in a dark theme is dark").assertExists()
        composeRule.onNodeWithText("Grey in a dark theme is light").assertExists()
    }

    func testSheetSystemBarsWithCustomBackground() throws {
        let appearance = SystemBarAppearance()
        composeRule.setContent {
            MaterialTheme(colorScheme: lightColorScheme().copy(background: tan)) {
                PresentationRoot(context: ComposeContext()) { context in
                    SystemBarSheetPresenter(appearance: appearance).Compose(context: context)
                }
            }
        }
        composeRule.onNodeWithText("Sheet content").assertExists()
        composeRule.waitForIdle()
        XCTAssertEqual(appearance.lightStatusBars, true, "The sheet should draw dark status bar icons")
        XCTAssertEqual(appearance.lightNavigationBars, true, "The sheet should draw dark navigation bar icons")
    }
}

final class SystemBarAppearance {
    var lightStatusBars: Bool?
    var lightNavigationBars: Bool?
}

struct ColorSchemeLabel: View {
    var prefix = "Scheme is"
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Text(colorScheme == .dark ? "\(prefix) dark" : "\(prefix) light")
    }
}

struct SystemBarSheetPresenter: View {
    let appearance: SystemBarAppearance
    @State var isPresented = true

    var body: some View {
        Text("Presenter")
            .sheet(isPresented: $isPresented) {
                Text("Sheet content")
                ComposeView { _ in
                    let view = LocalView.current
                    SideEffect {
                        if let window = (view.parent as? DialogWindowProvider)?.window {
                            let controller = WindowCompat.getInsetsController(window, view)
                            appearance.lightStatusBars = controller.isAppearanceLightStatusBars
                            appearance.lightNavigationBars = controller.isAppearanceLightNavigationBars
                        }
                    }
                }
            }
    }
}
#endif
