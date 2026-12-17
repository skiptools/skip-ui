// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.platform.WindowInfo

// Fit a 1000 dp window inside Robolectric's 320 px host. Both the window info and
// the actual layout must agree or an expanded rail can consume the whole test host.
// SKIP INSERT: private class TabWindowInfo(val widthDp: MutableState<Int>, val heightDp: Int) : WindowInfo { override val containerSize: IntSize get() = IntSize(widthDp.value * 3 / 10, heightDp * 3 / 10); override val isWindowFocused: Boolean = true }


/// Where the tab bar goes, and what a tab keeps when you switch away from it: a `.sidebarAdaptable` bar becomes a rail
/// in a wide window, `.toolbar(.hidden, for:)` removes the bar, and a tab's pushed destination keeps its state.
final class TabViewTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testSidebarAdaptableSwitchesBetweenBarAndRailAndKeepsSelection() throws {
        let widthDp = mutableStateOf(400)
        installResizable(widthDp: widthDp, heightDp: 800, AdaptiveTabFixture())
        tap("Settings")
        composeRule.onNodeWithText("Settings content").assertIsDisplayed()
        assertTabBar(isRail: false)

        composeRule.runOnIdle { widthDp.value = 1000 }
        assertTabBar(isRail: true)
        composeRule.onNodeWithText("Settings content").assertIsDisplayed()

        composeRule.runOnIdle { widthDp.value = 400 }
        assertTabBar(isRail: false)
        composeRule.onNodeWithText("Settings content").assertIsDisplayed()
    }

    func testRailExpandsAndCollapsesWithoutLosingSelection() throws {
        let width = mutableStateOf(700)
        installResizable(widthDp: width, heightDp: 900, AdaptiveTabFixture())
        tap("Settings")
        assertTabBar(isRail: true)
        let collapsed = barWidth()
        composeRule.runOnIdle { width.value = 1000 }
        composeRule.waitForIdle()
        XCTAssertGreaterThan(barWidth(), collapsed)
        let content = composeRule.onNodeWithText("Settings content").assertIsDisplayed().fetchSemanticsNode()
        XCTAssertGreaterThanOrEqual(content.boundsInRoot.left, Float(barWidth()))
        composeRule.runOnIdle { width.value = 700 }
        composeRule.waitForIdle()
        XCTAssertEqual(barWidth(), collapsed)
        composeRule.onNodeWithText("Settings content").assertIsDisplayed()
    }

    private func barWidth() -> Int {
        return composeRule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree: true).fetchSemanticsNode().size.width
    }

    func testHiddenTabBarCanBeShownAgain() throws {
        composeRule.setContent { HiddenTabBarFixture().Compose() }
        composeRule.onNodeWithText("First content").assertIsDisplayed()
        composeRule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree: true).assertDoesNotExist()

        tap("Show tab bar")
        composeRule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree: true).assertIsDisplayed()
        tap("Second")
        composeRule.onNodeWithText("Second content").assertIsDisplayed()
    }

    func testPushedDestinationStateSurvivesTabSwitch() throws {
        composeRule.setContent { TabStateFixture().Compose() }
        tap("Open counter")
        tap("Count: 0")
        composeRule.onNodeWithText("Count: 1").assertIsDisplayed()

        tap("Other")
        composeRule.onNodeWithText("Other content").assertIsDisplayed()
        tap("Main")
        composeRule.onNodeWithText("Count: 1").assertIsDisplayed()
    }

    /// Material draws a badge's count in `onError`, which is dark over the dark scheme's light `error`.
    func testBadgeCountContrastsInDarkMode() throws {
        composeRule.setContent {
            MaterialTheme(colorScheme: darkColorScheme()) {
                TabView {
                    Text("Home content")
                        .tabItem { Label("Home", systemImage: "house") }
                        .badge(8)
                }
                .Compose()
            }
        }
        let pixels = composeRule.onNodeWithText("8", useUnmergedTree: true).captureToImage().toPixelMap()
        var darkest = Float(1.0)
        for x in 0..<pixels.width {
            for y in 0..<pixels.height {
                darkest = min(darkest, pixels[x, y].luminance())
            }
        }
        XCTAssertLessThan(darkest, Float(0.2))
    }

    /// A bar is wider than tall; a rail is taller than wide.
    private func assertTabBar(isRail: Bool) {
        composeRule.waitForIdle()
        let size = composeRule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree: true).fetchSemanticsNode().size
        if isRail {
            XCTAssertGreaterThan(size.height, size.width, "A wide window should show a navigation rail")
        } else {
            XCTAssertGreaterThan(size.width, size.height, "A narrow window should show a bottom bar")
        }
    }

    private func tap(_ label: String) {
        let node = composeRule.onNode(hasText(label).and(hasClickAction()))
        node.performClick()
        composeRule.waitForIdle()
    }

    /// Render in a window whose size `LocalWindowInfo` reports from `widthDp`, so a change flips the window size
    /// class in place, without composing anew.
    private func installResizable(widthDp: MutableState<Int>, heightDp: Int, _ view: any View) {
        let windowInfo = TabWindowInfo(widthDp: widthDp, heightDp: heightDp)
        composeRule.setContent {
            let context = remember { ComposeContext() }
            CompositionLocalProvider(LocalDensity.provides(Density(Float(0.3))), LocalWindowInfo.provides(windowInfo)) {
                Box(modifier: Modifier.size(widthDp.value.dp, heightDp.dp)) {
                    view.layoutImplementationVersion(3).Compose(context: context)
                }
            }
        }
    }
}

struct AdaptiveTabFixture: View {
    var body: some View {
        TabView {
            Text("Home content")
                .tabItem { Label("Home", systemImage: "house") }
            Text("Settings content")
                .tabItem { Label("Settings", systemImage: "gear") }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}

/// A tab whose stack pushes a counter with its own state.
struct TabStateFixture: View {
    @State var path: [Int] = []

    var body: some View {
        TabView {
            NavigationStack(path: $path) {
                Button("Open counter") { path.append(1) }
                    .navigationDestination(for: Int.self) { _ in
                        TabCounter()
                    }
            }
            .tabItem { Label("Main", systemImage: "house") }
            Text("Other content")
                .tabItem { Label("Other", systemImage: "gear") }
        }
    }
}

struct TabCounter: View {
    @State var count = 0

    var body: some View {
        Button("Count: \(count)") { count += 1 }
    }
}

/// The first tab hides the tab bar until its button shows it.
struct HiddenTabBarFixture: View {
    @State var isTabBarHidden = true

    var body: some View {
        TabView {
            VStack {
                Text("First content")
                Button(isTabBarHidden ? "Show tab bar" : "Hide tab bar") {
                    isTabBarHidden = !isTabBarHidden
                }
            }
            .toolbar(isTabBarHidden ? .hidden : .visible, for: .tabBar)
            .tabItem { Label("First", systemImage: "star") }
            Text("Second content")
                .tabItem { Label("Second", systemImage: "heart") }
        }
    }
}
#endif
