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
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick

// Only the integration fixtures opt in. Older transpilers ignore the directive.
func requireGeneratedScopes() throws {
    if !((AutoChild(title: "") as Any) is AndroidAutoScope) {
        throw XCTSkip("Requires a transpiler that supports @viewscope")
    }
}

final class AndroidAutoScopeTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    override func setUp() {
        super.setUp()
        autoCounts.reset()
    }

    func testGeneratedComparison() throws {
        try requireGeneratedScopes()
        XCTAssertTrue(androidViewInputsEqual(AutoChild(title: "a"), AutoChild(title: "a")))
        XCTAssertFalse(androidViewInputsEqual(AutoChild(title: "a"), AutoChild(title: "b")))
        // Scope comparisons must leave ordinary Kotlin equality alone.
        XCTAssertNotEqual(AutoChild(title: "a") as Any, AutoChild(title: "a") as Any)
        let model = AutoModel()
        let view = AutoModelsView(models: [model])
        XCTAssertTrue(androidViewInputsEqual(view, AutoModelsView(models: [model])))
        XCTAssertFalse(androidViewInputsEqual(view, AutoModelsView(models: [AutoModel()])))
    }

    func testEagerScrollRowsSkipEqualIDsAndRefreshChangedInputs() throws {
        composeRule.setContent { AutoScrollParent().Compose() }
        composeRule.waitForIdle()
        let initial = autoCounts.child
        XCTAssertTrue(initial > 0)
        composeRule.onNodeWithTag("auto-increment").performClick()
        composeRule.onNodeWithTag("auto-tick").assertTextEquals("1")
        XCTAssertEqual(autoCounts.child, initial)
        composeRule.onNodeWithTag("change").performClick()
        composeRule.onNodeWithTag("auto-child-title").assertTextEquals("B")
        XCTAssertEqual(autoCounts.child, initial + 1)
    }

    func testGeneratedScopeSkipsAndRefreshesChangedInputs() throws {
        try requireGeneratedScopes()
        composeRule.setContent { AutoTickParent().Compose() }
        composeRule.onNodeWithTag("auto-increment").performClick()
        composeRule.onNodeWithTag("auto-tick").assertTextEquals("1")
        composeRule.onNodeWithTag("auto-child-title").assertTextEquals("A")
        XCTAssertEqual(autoCounts.child, 1)
        composeRule.onNodeWithTag("change").performClick()
        composeRule.onNodeWithTag("auto-child-title").assertTextEquals("B")
        XCTAssertEqual(autoCounts.child, 2)
    }

    func testAutoScopedChildWithBindingAndClosureSkipsAndStillWrites() throws {
        try requireGeneratedScopes()
        composeRule.setContent { AutoBindingParent().Compose() }
        composeRule.waitForIdle()
        for _ in 0..<3 {
            composeRule.onNodeWithTag("auto-increment").performClick()
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("auto-tick").assertTextEquals("3")
        XCTAssertEqual(autoCounts.child, 1)

        composeRule.onNodeWithTag("auto-binding-append").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("auto-binding-text").assertTextEquals("ab")
        composeRule.onNodeWithTag("auto-parent-text").assertTextEquals("parent ab")

        composeRule.onNodeWithTag("auto-binding-reset").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("auto-binding-text").assertTextEquals("a")
        composeRule.onNodeWithTag("auto-parent-text").assertTextEquals("parent a")
    }

    func testAutoScopedChildOwnStateUpdatesWithoutParent() throws {
        try requireGeneratedScopes()
        composeRule.setContent { AutoStatefulParent().Compose() }
        composeRule.waitForIdle()
        for _ in 0..<3 {
            composeRule.onNodeWithTag("auto-child-button").performClick()
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("auto-child-count").assertTextEquals("count 3")
        XCTAssertEqual(autoCounts.parentContent, 1)
        XCTAssertEqual(autoCounts.child, 4)
    }

    // Exercise the runtime hook even with a compiler that cannot generate it yet.
    func testDirectlyReturnedViewGetsItsOwnScope() throws {
        composeRule.setContent { MarkerParent().Compose() }
        composeRule.onNodeWithTag("auto-increment").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(autoCounts.parentContent, 2)
        XCTAssertEqual(autoCounts.child, 1)
        composeRule.onNodeWithTag("change").performClick()
        composeRule.onNodeWithTag("auto-child-title").assertTextEquals("B")
        XCTAssertEqual(autoCounts.child, 2)
    }
}

final class AutoCounts {
    var parentContent = 0
    var child = 0
    func reset() { parentContent = 0; child = 0 }
}
let autoCounts = AutoCounts()

// SKIP @noviewscope
struct MarkerParent: View {
    @State var tick = 0
    @State var title = "A"

    var body: some View {
        VStack {
            Button("Increment") { tick += 1 }.accessibilityIdentifier("auto-increment")
            Button("Change") { title = "B" }.accessibilityIdentifier("change")
            OuterMarker(tick: tick, title: title)
        }
    }
}

// SKIP @noviewscope
struct OuterMarker: View, AndroidAutoScope {
    let tick: Int
    let title: String

    var body: some View {
        let _ = autoCounts.parentContent += 1
        InnerMarker(title: title)
    }
}

// SKIP @noviewscope
struct InnerMarker: View, AndroidAutoScope {
    let title: String

    func androidAutoScopeInputsEqual(_ other: Any) -> Bool {
        (other as? InnerMarker)?.title == title
    }

    var body: some View {
        let _ = autoCounts.child += 1
        VStack { Text(title).accessibilityIdentifier("auto-child-title") }
    }
}

// SKIP @noviewscope
struct AutoScrollParent: View {
    @State var tick = 0
    @State var title = "A"

    var body: some View {
        VStack {
            Text("\(tick)").accessibilityIdentifier("auto-tick")
            Button("Increment") { tick += 1 }.accessibilityIdentifier("auto-increment")
            Button("Change") { title = "B" }.accessibilityIdentifier("change")
            ScrollView {
                VStack {
                    // Outside the JVM Integer cache, equal IDs are boxed as fresh objects.
                    ForEach(1000..<1001) { _ in
                        InnerMarker(title: title)
                    }
                }
            }
        }
    }
}

// SKIP @viewscope
struct AutoTickParent: View {
    @State var tick = 0
    @State var title = "A"

    var body: some View {
        VStack {
            Text("\(tick)").accessibilityIdentifier("auto-tick")
            Button("Increment") { tick += 1 }.accessibilityIdentifier("auto-increment")
            Button("Change") { title = "B" }.accessibilityIdentifier("change")
            AutoChild(title: title)
        }
    }
}

// SKIP @viewscope
struct AutoChild: View {
    let title: String

    var body: some View {
        let _ = autoCounts.child += 1
        VStack { Text(title).accessibilityIdentifier("auto-child-title") }
    }
}

final class AutoModel {}

// SKIP @viewscope
struct AutoModelsView: View {
    let models: [AutoModel]
    var body: some View { VStack { Text("Models") } }
}

// SKIP @viewscope
struct AutoBindingParent: View {
    @State var tick = 0
    @State var text = "a"

    var body: some View {
        VStack {
            Text("\(tick)")
                .accessibilityIdentifier("auto-tick")
            Text("parent \(text)")
                .accessibilityIdentifier("auto-parent-text")
            Button("Increment") { tick += 1 }
                .accessibilityIdentifier("auto-increment")
            AutoBindingChild(text: $text, onReset: { text = "a" })
        }
    }
}

// SKIP @viewscope
struct AutoBindingChild: View {
    @Binding var text: String
    let onReset: () -> Void

    var body: some View {
        let _ = autoCounts.child += 1
        VStack {
            Text(text)
                .accessibilityIdentifier("auto-binding-text")
            Button("Append") { text += "b" }
                .accessibilityIdentifier("auto-binding-append")
            Button("Reset", action: onReset)
                .accessibilityIdentifier("auto-binding-reset")
        }
    }
}

// SKIP @viewscope
struct AutoStatefulParent: View {
    var body: some View {
        VStack {
            let _ = autoCounts.parentContent += 1
            Text("Parent")
            AutoStatefulChild()
        }
    }
}

// SKIP @viewscope
struct AutoStatefulChild: View {
    @State var count = 0

    var body: some View {
        let _ = autoCounts.child += 1
        let label = "count \(count)" // read outside any container closure
        VStack {
            Text(label)
                .accessibilityIdentifier("auto-child-count")
            Button("Add") { count += 1 }
                .accessibilityIdentifier("auto-child-button")
        }
    }
}

#endif
