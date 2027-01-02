// Copyright 2026 Skip
import SwiftUI
import XCTest
import Observation

#if SKIP
import androidx.activity.ComponentActivity
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.assertWidthIsAtLeast
import androidx.compose.ui.test.assertWidthIsEqualTo
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.width
import skip.ui.Animation

final class AndroidViewScopeTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    func testParentBodyChangesSkipUnchangedChild() throws {
        scopeCounts.reset()
        // Reuse the host's state saver when the root recomposes.
        let context = ComposeContext()
        composeRule.setContent { ScopeTickParent().Compose(context: context) }
        for _ in 0..<3 {
            composeRule.onNodeWithTag("scope-increment").performClick()
        }
        composeRule.onNodeWithTag("scope-tick").assertTextEquals("3")
        XCTAssertEqual(scopeCounts.parent, 4, scopeCounts.summary)
        XCTAssertEqual(scopeCounts.child, 1, scopeCounts.summary)
        XCTAssertEqual(scopeCounts.grandchild, 1, scopeCounts.summary)
    }

    func testScopedChildWithCallSiteModifiersSkipsOnParentStateChange() throws {
        scopeCounts.reset()
        composeRule.setContent {
            ScopeModifiedParent().Compose()
        }
        composeRule.waitForIdle()
        for _ in 0..<3 {
            composeRule.onNodeWithTag("scope-increment").performClick()
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("scope-tick").assertTextEquals("3")
        XCTAssertEqual(scopeCounts.child, 1, scopeCounts.summary)
        XCTAssertEqual(scopeCounts.grandchild, 1, scopeCounts.summary)
        composeRule.onNodeWithTag("scope-child-title").performClick()
        composeRule.waitForIdle()
        XCTAssertEqual(scopeCounts.lastTap, 3, "tap closure is stale")
    }

    func testScopedChildWithBindingAndClosureSkipsAndStillWrites() throws {
        scopeCounts.reset()
        composeRule.setContent {
            ScopeBindingParent().Compose()
        }
        composeRule.waitForIdle()
        for _ in 0..<3 {
            composeRule.onNodeWithTag("scope-increment").performClick()
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("scope-tick").assertTextEquals("3")
        XCTAssertEqual(scopeCounts.child, 1, scopeCounts.summary)

        composeRule.onNodeWithTag("scope-binding-append").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("scope-binding-text").assertTextEquals("ab")
        composeRule.onNodeWithTag("scope-parent-text").assertTextEquals("parent ab")

        composeRule.onNodeWithTag("scope-binding-reset").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("scope-binding-text").assertTextEquals("a")
        composeRule.onNodeWithTag("scope-parent-text").assertTextEquals("parent a")

        // Identical values, different accessors. Writes must follow the new binding.
        composeRule.onNodeWithTag("switch").performClick()
        composeRule.onNodeWithTag("scope-binding-append").performClick()
        composeRule.onNodeWithTag("alternate").assertTextEquals("ab")
        composeRule.onNodeWithTag("scope-parent-text").assertTextEquals("parent a")
    }

    func testScopedChildInputChangeReevaluatesChild() throws {
        scopeCounts.reset()
        composeRule.setContent {
            ScopeInputParent().Compose()
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("scope-child-title").assertTextEquals("Title 0")
        for _ in 0..<2 {
            composeRule.onNodeWithTag("scope-increment").performClick()
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("scope-child-title").assertTextEquals("Title 2")
        XCTAssertEqual(scopeCounts.child, 3, scopeCounts.summary)
        XCTAssertEqual(scopeCounts.grandchild, 3, scopeCounts.summary)
    }

    func testScopedChildOwnStateUpdatesWithoutParent() throws {
        scopeCounts.reset()
        composeRule.setContent {
            ScopeStatefulParent().Compose()
        }
        composeRule.waitForIdle()
        for _ in 0..<3 {
            composeRule.onNodeWithTag("scope-child-button").performClick()
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("scope-child-count").assertTextEquals("count 3")
        XCTAssertEqual(scopeCounts.parent, 1, scopeCounts.summary)
        XCTAssertEqual(scopeCounts.child, 4, scopeCounts.summary)
    }

    func testScopedChildEnvironmentChangeUpdatesChild() throws {
        scopeCounts.reset()
        composeRule.setContent {
            ScopeEnvironmentParent().Compose()
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("scope-child-env").assertTextEquals("env 0")
        for _ in 0..<2 {
            composeRule.onNodeWithTag("scope-increment").performClick()
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("scope-child-env").assertTextEquals("env 2")
        XCTAssertEqual(scopeCounts.child, 3, scopeCounts.summary)
    }

    func testScopedChildObservableUpdatesWithoutParent() throws {
        scopeCounts.reset()
        let model = ScopeModel()
        composeRule.setContent {
            ScopeObservableParent(model: model).Compose()
        }
        composeRule.waitForIdle()
        for i in 1...3 {
            model.text = "model \(i)"
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("scope-child-model").assertTextEquals("model 3")
        XCTAssertEqual(scopeCounts.parent, 1, scopeCounts.summary)
        XCTAssertEqual(scopeCounts.child, 4, scopeCounts.summary)
    }

    func testScopedRowsInListRenderAndSkip() throws {
        scopeCounts.reset()
        composeRule.setContent { ScopeListParent().Compose() }
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("scope-row-0").assertTextEquals("Row 0")
        composeRule.onNodeWithTag("scope-row-2").assertTextEquals("Row 2")
        let initial = scopeCounts.child
        for _ in 0..<3 {
            composeRule.onNodeWithTag("scope-increment").performClick()
            composeRule.waitForIdle()
        }
        composeRule.onNodeWithTag("scope-tick").assertTextEquals("3")
        composeRule.onNodeWithText("Header 3").assertIsDisplayed()
        XCTAssertEqual(scopeCounts.child, initial, scopeCounts.summary)
    }

    func testScopedBindingAnimates() throws {
        checkAnimation(.binding)
    }

    func testScopedValueAnimates() throws { checkAnimation(.scopedValue) }
    func testUnscopedValueAnimates() throws { checkAnimation(.unscopedValue) }

    func testAutomaticScopeInStackAnimates() throws { checkAnimation(.stack) }

    private enum AnimationInput { case binding, scopedValue, unscopedValue, stack }

    private func checkAnimation(_ input: AnimationInput) {
        Animation.resetRecentWithAnimationForTesting()
        composeRule.mainClock.autoAdvance = false
        let width = State(initialValue: 100.0)
        let scale = State(initialValue: 1.0)
        composeRule.setContent {
            switch input {
            case .binding:
                ScopeAnimatedChild(width: width.projectedValue).androidViewScope().Compose()
            case .stack:
                VStack { ScopeAnimatedMarker(width: width.wrappedValue) }.Compose()
            case .scopedValue, .unscopedValue:
                ScopeValueParent(width: width, scale: scale, scoped: input == .scopedValue).Compose()
            }
        }
        composeRule.mainClock.advanceTimeByFrame()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("scope-animated-rect").assertWidthIsEqualTo(100.0.dp)

        withAnimation(.linear(duration: 1.0)) {
            width.wrappedValue = 300.0
        }
        composeRule.mainClock.advanceTimeByFrame()
        composeRule.waitForIdle()
        composeRule.mainClock.advanceTimeBy(250)
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("scope-animated-rect").assertWidthIsAtLeast(110.0.dp)
        // Still animating, not snapped to the end
        let midWidth = composeRule.onNodeWithTag("scope-animated-rect").getUnclippedBoundsInRoot().width
        XCTAssertTrue(midWidth < 290.0.dp, "\(midWidth)")
        composeRule.mainClock.advanceTimeBy(1000)
        composeRule.waitForIdle()
        composeRule.onNodeWithTag("scope-animated-rect").assertWidthIsEqualTo(300.0.dp)

        if input == .scopedValue {
            // An independent child update must not replay the parent's transaction.
            scale.wrappedValue = 0.5
            // Let the snap coroutine run between frames, well before a 1s animation could finish.
            for _ in 0..<8 {
                composeRule.mainClock.advanceTimeByFrame()
                composeRule.waitForIdle()
            }
            composeRule.onNodeWithTag("scope-animated-rect").assertWidthIsEqualTo(150.0.dp)
        }
    }
}

final class ScopeCounts {
    var parent = 0
    var child = 0
    var grandchild = 0
    var lastTap = -1
    func reset() { parent = 0; child = 0; grandchild = 0; lastTap = -1 }
    var summary: String { "parent=\(parent) child=\(child) grandchild=\(grandchild)" }
}
let scopeCounts = ScopeCounts()

struct ScopeTickParent: View {
    @State var tick = 0

    var body: some View {
        // Read state before entering the stack so we measure the parent's own body.
        let _ = scopeCounts.parent += 1
        let label = "\(tick)"
        VStack {
            Text(label).accessibilityIdentifier("scope-tick")
            Button("Increment") { tick += 1 }.accessibilityIdentifier("scope-increment")
            ScopeChild(title: "Hello").androidViewScope()
        }
    }
}

struct ScopeModifiedParent: View {
    @State var tick = 0

    var body: some View {
        VStack {
            // A stale tap closure would report an earlier value.
            let tappedTick = tick
            Text("\(tappedTick)")
                .accessibilityIdentifier("scope-tick")
            Button("Increment") { tick += 1 }
                .accessibilityIdentifier("scope-increment")
            ScopeChild(title: "Hello")
                .androidViewScope()
                .padding()
                .background(Color.yellow)
                .frame(maxWidth: .infinity)
                .onTapGesture { scopeCounts.lastTap = tappedTick }
        }
    }
}

struct ScopeBindingParent: View {
    @State var tick = 0
    @State var text = "a"
    @State var alternate = "a"
    @State var switched = false

    var body: some View {
        VStack {
            Text("\(tick)")
                .accessibilityIdentifier("scope-tick")
            Text("parent \(text)")
                .accessibilityIdentifier("scope-parent-text")
            Button("Increment") { tick += 1 }
                .accessibilityIdentifier("scope-increment")
            Text(alternate).accessibilityIdentifier("alternate")
            Button("Switch") { switched = true }.accessibilityIdentifier("switch")
            ScopeBindingChild(text: switched ? $alternate : $text, onReset: { text = "a" })
                .androidViewScope()
        }
    }
}

struct ScopeBindingChild: View, Equatable {
    @Binding var text: String
    let onReset: () -> Void

    var body: some View {
        let _ = scopeCounts.child += 1
        VStack {
            Text(text)
                .accessibilityIdentifier("scope-binding-text")
            Button("Append") { text += "b" }
                .accessibilityIdentifier("scope-binding-append")
            Button("Reset", action: onReset)
                .accessibilityIdentifier("scope-binding-reset")
        }
    }

    // What skipstone would generate: Binding and closure fields compared by identity.
    static func == (lhs: ScopeBindingChild, rhs: ScopeBindingChild) -> Bool {
        // SKIP REPLACE: return lhs._text.isIdentical(to = rhs._text) && lhs.onReset === rhs.onReset
        return false
    }
}

struct ScopeInputParent: View {
    @State var tick = 0

    var body: some View {
        VStack {
            Button("Increment") { tick += 1 }
                .accessibilityIdentifier("scope-increment")
            ScopeChild(title: "Title \(tick)").androidViewScope()
        }
    }
}

// SKIP @noviewscope
struct ScopeChild: View, Equatable {
    let title: String

    var body: some View {
        let _ = scopeCounts.child += 1
        VStack {
            Text(title)
                .accessibilityIdentifier("scope-child-title")
            ScopeGrandchild()
        }
    }
}

struct ScopeGrandchild: View {
    var body: some View {
        let _ = scopeCounts.grandchild += 1
        Text("Grandchild")
    }
}

struct ScopeStatefulParent: View {

    var body: some View {
        let _ = scopeCounts.parent += 1
        VStack {
            Text("Parent")
            ScopeStatefulChild().androidViewScope()
        }
    }
}

// SKIP @noviewscope
struct ScopeStatefulChild: View, Equatable {
    @State var count = 0

    var body: some View {
        let _ = scopeCounts.child += 1
        let label = "count \(count)" // read outside any container closure
        VStack {
            Text(label)
                .accessibilityIdentifier("scope-child-count")
            Button("Add") { count += 1 }
                .accessibilityIdentifier("scope-child-button")
        }
    }

    static func == (lhs: ScopeStatefulChild, rhs: ScopeStatefulChild) -> Bool {
        return true
    }
}

struct ScopeEnvironmentParent: View {
    @State var tick = 0

    var body: some View {
        VStack {
            Button("Increment") { tick += 1 }
                .accessibilityIdentifier("scope-increment")
            ScopeEnvironmentChild()
                .androidViewScope()
                .environment(\.testValue, "env \(tick)")
        }
    }
}

struct ScopeEnvironmentChild: View, Equatable {
    @Environment(\.testValue) var value: String

    var body: some View {
        let _ = scopeCounts.child += 1
        VStack {
            Text(value)
                .accessibilityIdentifier("scope-child-env")
        }
    }

    // Deliberately ignores the environment: invalidation must come from Compose's CompositionLocal tracking.
    static func == (lhs: ScopeEnvironmentChild, rhs: ScopeEnvironmentChild) -> Bool {
        return true
    }
}

@Observable final class ScopeModel {
    var text = "model 0"
}

struct ScopeObservableParent: View {
    let model: ScopeModel

    var body: some View {
        let _ = scopeCounts.parent += 1
        VStack {
            Text("Parent")
            ScopeObservableChild(model: model).androidViewScope()
        }
    }
}

struct ScopeObservableChild: View, Equatable {
    let model: ScopeModel

    var body: some View {
        let _ = scopeCounts.child += 1
        let text = model.text // read outside any container closure
        VStack {
            Text(text)
                .accessibilityIdentifier("scope-child-model")
        }
    }

    static func == (lhs: ScopeObservableChild, rhs: ScopeObservableChild) -> Bool {
        return lhs.model === rhs.model
    }
}

struct ScopeListParent: View {
    @State var tick = 0

    var body: some View {
        VStack {
            Text("\(tick)")
                .accessibilityIdentifier("scope-tick")
            Button("Increment") { tick += 1 }
                .accessibilityIdentifier("scope-increment")
            List {
                Text("Header \(tick)")
                ForEach(0..<3) { index in
                    ScopeRow(index: index).androidViewScope()
                }
            }
        }
    }
}

struct ScopeRow: View, Equatable {
    let index: Int

    var body: some View {
        let _ = scopeCounts.child += 1
        HStack {
            Text("Row \(index)")
                .accessibilityIdentifier("scope-row-\(index)")
        }
    }
}

// SKIP @noviewscope
struct ScopeValueParent: View {
    let width: State<Double>
    let scale: State<Double>
    let scoped: Bool
    var body: some View {
        if scoped {
            ScopeValueChild(width: width.wrappedValue, scale: scale).androidViewScope()
        } else {
            ScopeValueChild(width: width.wrappedValue, scale: scale)
        }
    }
}

// SKIP @noviewscope
struct ScopeValueChild: View, Equatable {
    let width: Double
    let scale: State<Double>
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.width == rhs.width && lhs.scale === rhs.scale }
    var body: some View {
        Color.red.frame(width: width * scale.wrappedValue, height: 50)
            .accessibilityIdentifier("scope-animated-rect")
    }
}

// SKIP @noviewscope
struct ScopeAnimatedMarker: View, AndroidAutoScope {
    let width: Double

    var body: some View {
        Color.red.frame(width: width, height: 50).accessibilityIdentifier("scope-animated-rect")
    }
}

struct ScopeAnimatedChild: View, Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool {
        // SKIP REPLACE: return lhs._width.isIdentical(to = rhs._width)
        return false
    }

    @Binding var width: Double

    var body: some View {
        VStack {
            Rectangle()
                .fill(Color.red)
                .frame(width: width, height: 50)
                .accessibilityIdentifier("scope-animated-rect")
        }
    }
}

#endif
