// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
import Observation
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
#endif

/// Environment values provided during returning evaluation must not make the providing scope recompose forever.
///
/// Each test renders a value that is freshly allocated on every evaluation and that never compares equal to the
/// previous one, reads it in the same evaluation, then forces the providing scope to recompose. When that read
/// subscribed the providing scope to its own value, each recomposition wrote the new value into the composition local's state, invalidated
/// the scope that was reading it, and scheduled another pass, so Compose never went idle.
final class EnvironmentSelfInvalidationTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    #if SKIP
    /// Fail a loop quickly with `AppNotIdleException`, rather than running out of memory or waiting a minute.
    private func withShortIdleTimeout(_ body: () throws -> Void) rethrows {
        let policy = androidx.test.espresso.IdlingPolicies.getMasterIdlingPolicy()
        androidx.test.espresso.IdlingPolicies.setMasterPolicyTimeout(Long(10), java.util.concurrent.TimeUnit.SECONDS)
        defer { androidx.test.espresso.IdlingPolicies.setMasterPolicyTimeout(policy.getIdleTimeout(), policy.getIdleTimeoutUnit()) }
        try body()
    }

    /// Render the view, then tap "bump" twice, checking the reader's text after each recomposition.
    private func checkSettles(_ view: any View, expect: (Int) -> String) {
        withShortIdleTimeout {
            composeRule.setContent { view.Compose() }
            composeRule.onNodeWithTag("reader").assertTextEquals(expect(0))
            composeRule.onNodeWithTag("bump").performClick()
            composeRule.onNodeWithTag("reader").assertTextEquals(expect(1))
            composeRule.onNodeWithTag("bump").performClick()
            composeRule.onNodeWithTag("reader").assertTextEquals(expect(2))
        }
    }
    #endif

    func testCustomNonEquatableEnvironmentValueInVStack() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        checkSettles(FreshCustomValueHost(), expect: { "custom \($0)" })
        #endif
    }

    func testCustomEquatableEnvironmentValueInVStack() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        checkSettles(EquatableCustomValueHost(), expect: { "equatable \($0)" })
        #endif
    }

    func testEnvironmentObjectRecreatedInVStack() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        if #available(iOS 17.0, macOS 14.0, *) {
            checkSettles(FreshObservableHost(), expect: { "object \($0)" })
        }
        #endif
    }

    func testOpenURLActionOverrideInVStack() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        checkSettles(OpenURLOverrideHost(), expect: { "openURL \($0) handled 0" })
        // The override, not the system handler, receives the URL
        composeRule.onNodeWithTag("open").performClick()
        composeRule.onNodeWithTag("reader").assertTextEquals("openURL 2 handled 1")
        #endif
    }

    func testComputedColorEnvironmentValueInVStack() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        checkSettles(ComputedColorHost(), expect: { "color \($0) provided" })
        #endif
    }

    func testListRowStackedStyledToggle() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        checkSettles(ListRowStyledToggleHost(), expect: { "count \($0)" })
        #endif
    }

    func testSwipeActionComputedTint() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        withShortIdleTimeout {
            composeRule.setContent { SwipeTintHost().Compose() }
            composeRule.onNodeWithTag("reader").assertTextEquals("count 0")
            composeRule.onNodeWithTag("bump").performClick()
            composeRule.onNodeWithTag("reader").assertTextEquals("count 1")
            composeRule.onNodeWithTag("bump").performClick()
            composeRule.onNodeWithTag("reader").assertTextEquals("count 2")
        }
        #endif
    }
}

// MARK: - Fixtures

/// A value with identity equality: a new instance never compares equal to the last one.
final class FreshProbeValue {
    let count: Int
    init(count: Int) {
        self.count = count
    }
}

struct FreshProbeValueKey: EnvironmentKey {
    static let defaultValue = FreshProbeValue(count: -1)
}

struct EquatableProbeValue: Equatable {
    let count: Int
}

struct EquatableProbeValueKey: EnvironmentKey {
    static let defaultValue = EquatableProbeValue(count: -1)
}

/// `Color` is `Equatable`, but on Android two colors made from the same components don't compare equal.
struct ProbeColorKey: EnvironmentKey {
    static let defaultValue = Color.clear
}

extension EnvironmentValues {
    var freshProbeValue: FreshProbeValue {
        get { self[FreshProbeValueKey.self] }
        set { self[FreshProbeValueKey.self] = newValue }
    }

    var probeColor: Color {
        get { self[ProbeColorKey.self] }
        set { self[ProbeColorKey.self] = newValue }
    }

    var equatableProbeValue: EquatableProbeValue {
        get { self[EquatableProbeValueKey.self] }
        set { self[EquatableProbeValueKey.self] = newValue }
    }
}

struct BumpButton: View {
    @Binding var count: Int

    var body: some View {
        Button("Bump") { count += 1 }
            .accessibilityIdentifier("bump")
    }
}

struct FreshCustomValueReader: View {
    @Environment(\.freshProbeValue) var value

    var body: some View {
        Text("custom \(value.count)").accessibilityIdentifier("reader")
    }
}

struct FreshCustomValueHost: View {
    @State var count = 0

    var body: some View {
        VStack {
            BumpButton(count: $count)
            FreshCustomValueReader()
                .environment(\.freshProbeValue, FreshProbeValue(count: count))
        }
    }
}

struct EquatableCustomValueReader: View {
    @Environment(\.equatableProbeValue) var value

    var body: some View {
        Text("equatable \(value.count)").accessibilityIdentifier("reader")
    }
}

struct EquatableCustomValueHost: View {
    @State var count = 0

    var body: some View {
        VStack {
            BumpButton(count: $count)
            EquatableCustomValueReader()
                .environment(\.equatableProbeValue, EquatableProbeValue(count: count))
        }
    }
}

@available(iOS 17.0, macOS 14.0, *)
@Observable final class FreshProbeModel {
    var count: Int
    init(count: Int) {
        self.count = count
    }
}

@available(iOS 17.0, macOS 14.0, *)
struct FreshObservableReader: View {
    @Environment(FreshProbeModel.self) var model

    var body: some View {
        Text("object \(model.count)").accessibilityIdentifier("reader")
    }
}

@available(iOS 17.0, macOS 14.0, *)
struct FreshObservableHost: View {
    @State var count = 0

    var body: some View {
        VStack {
            BumpButton(count: $count)
            FreshObservableReader()
                .environment(FreshProbeModel(count: count))
        }
    }
}

struct OpenURLReader: View {
    let count: Int
    let handled: Int
    @Environment(\.openURL) var openURL

    var body: some View {
        VStack {
            Text("openURL \(count) handled \(handled)").accessibilityIdentifier("reader")
            Button("Open") { openURL(URL(string: "https://skip.dev")!) }
                .accessibilityIdentifier("open")
        }
    }
}

struct OpenURLOverrideHost: View {
    @State var count = 0
    @State var handled = 0

    var body: some View {
        VStack {
            BumpButton(count: $count)
            OpenURLReader(count: count, handled: handled)
                .environment(\.openURL, OpenURLAction { _ in
                    handled += 1
                    return .handled
                })
        }
    }
}

struct ComputedColorReader: View {
    let count: Int
    @Environment(\.probeColor) var color

    var body: some View {
        // The default is the static `Color.clear`; a provided color never compares equal to it
        Text("color \(count) \(color == Color.clear ? "default" : "provided")").accessibilityIdentifier("reader")
    }
}

struct ComputedColorHost: View {
    @State var count = 0

    var body: some View {
        VStack {
            BumpButton(count: $count)
            ComputedColorReader(count: count)
                .environment(\.probeColor, Color(red: 0.2, green: 0.4, blue: 0.6))
        }
    }
}

struct ListRowStyledToggleHost: View {
    @State var count = 0
    @State var isOn = false

    var body: some View {
        VStack {
            BumpButton(count: $count)
            Text("count \(count)").accessibilityIdentifier("reader")
            List {
                Toggle("Toggle \(count)", isOn: $isOn)
                    .toggleStyle(.switch)
            }
        }
    }
}

struct SwipeTintHost: View {
    @State var count = 0

    var body: some View {
        VStack {
            BumpButton(count: $count)
            Text("count \(count)").accessibilityIdentifier("reader")
            List {
                Text("Row")
                    .swipeActions(edge: .trailing) {
                        Button("Act \(count)") { }
                            .tint(Color(red: 0.5, green: 0.2, blue: 0.1))
                    }
            }
        }
    }
}
