// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.platform.LocalSoundEffect
import androidx.compose.ui.platform.SoundEffect
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isToggleable
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import java.util.concurrent.atomic.AtomicInteger

// SKIP INSERT: private class CountingSoundEffect : SoundEffect { val count = AtomicInteger(); override fun playClickSound() { count.incrementAndGet() } }

/// Each tap on a SkipUI control requests exactly one click sound, and a disabled control none.
///
/// Since Compose 1.12 every Foundation clickable plays a click sound through `LocalSoundEffect`, so a control that
/// nests clickables, or adds its own sound, would click twice.
final class ClickSoundTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()
    private let soundEffect = CountingSoundEffect()

    func testButtonPlaysOneClickSound() throws {
        install()
        XCTAssertEqual(clickSounds { tap("Plain: 0") }, 1)
        composeRule.onNodeWithText("Plain: 1").assertExists()
    }

    func testBorderedProminentButtonPlaysOneClickSound() throws {
        install()
        XCTAssertEqual(clickSounds { tap("Prominent: 0") }, 1)
        composeRule.onNodeWithText("Prominent: 1").assertExists()
    }

    func testDisabledButtonPlaysNoClickSound() throws {
        install()
        composeRule.onNodeWithText("Disabled: 0").assertIsNotEnabled()
        XCTAssertEqual(clickSounds { composeRule.onNodeWithText("Disabled: 0").performClick() }, 0)
        composeRule.onNodeWithText("Disabled: 0").assertExists()
    }

    func testTogglePlaysOneClickSound() throws {
        install()
        XCTAssertEqual(clickSounds { composeRule.onNode(isToggleable()).performClick() }, 1)
        composeRule.onNodeWithText("Is on: true").assertExists()
    }

    func testNavigationLinkPlaysOneClickSound() throws {
        install()
        waitForNavigationThrottle()
        XCTAssertEqual(clickSounds { tap("Link") }, 1)
        composeRule.onNodeWithText("Link destination").assertExists()
    }

    func testListRowPlaysOneClickSound() throws {
        install()
        waitForNavigationThrottle()
        XCTAssertEqual(clickSounds { tap("Row link") }, 1)
        composeRule.onNodeWithText("Row destination").assertExists()
    }

    func testTabBarItemPlaysOneClickSound() throws {
        install()
        XCTAssertEqual(clickSounds { tap("Second") }, 1)
        composeRule.onNodeWithText("Second tab content").assertExists()
    }

    private func install() {
        composeRule.setContent {
            CompositionLocalProvider(LocalSoundEffect.provides(soundEffect)) {
                ClickSoundFixture().Compose()
            }
        }
    }

    private func tap(_ label: String) {
        let node = composeRule.onNode(hasText(label).and(hasClickAction()))
        node.performClick()
    }

    /// The number of click sounds requested while performing `action`.
    private func clickSounds(_ action: () -> Void) -> Int {
        composeRule.waitForIdle()
        soundEffect.count.set(0)
        action()
        composeRule.waitForIdle()
        return soundEffect.count.get()
    }

    /// `NavigationLink` ignores taps within 0.35 wall-clock seconds of the previous navigation, which may have
    /// been in another test.
    private func waitForNavigationThrottle() {
        Thread.sleep(forTimeInterval: 0.4)
    }
}

/// Buttons, a toggle, navigation links in and out of a list, and a tab bar.
struct ClickSoundFixture: View {
    @State var taps = 0
    @State var isOn = false
    @State var tab = "first"

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                VStack {
                    Button("Plain: \(taps)") { taps += 1 }
                    Button("Prominent: \(taps)") { taps += 1 }
                        .buttonStyle(.borderedProminent)
                    Button("Disabled: \(taps)") { taps += 1 }
                        .buttonStyle(.bordered)
                        .disabled(true)
                    Toggle("Is on: \(isOn)", isOn: $isOn)
                    NavigationLink("Link") {
                        Text("Link destination")
                    }
                    List {
                        NavigationLink("Row link") {
                            Text("Row destination")
                        }
                    }
                }
            }
            .tabItem { Label("First", systemImage: "star") }
            .tag("first")
            Text("Second tab content")
                .tabItem { Label("Second", systemImage: "heart") }
                .tag("second")
        }
    }
}
#endif
