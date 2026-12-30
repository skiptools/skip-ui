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
import androidx.compose.ui.test.junit4.StateRestorationTester
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick

final class AndroidViewScopeIdentityTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    private func checkCounter(_ scenario: ScopeScenario, expected: Int = 1) {
        composeRule.setContent { ScopeIdentityParent(scenario: scenario).Compose() }
        composeRule.onNodeWithTag("add-0").performClick()
        composeRule.onNodeWithTag("count-0").assertTextEquals("1")
        if scenario == .retained {
            // A skipped evaluation must not discard the loop's identity.
            composeRule.onNodeWithTag("same").performClick()
        }
        composeRule.onNodeWithTag("toggle").performClick()
        composeRule.onNodeWithTag("count-0").assertTextEquals("\(expected)")
    }

    func testStackInsertionAndSpacingChangesKeepState() throws {
        composeRule.setContent { ScopeIdentityParent(scenario: .stacks).Compose() }
        for index in 0..<4 {
            composeRule.onNodeWithTag("add-\(index)").performClick()
        }
        composeRule.onNodeWithTag("toggle").performClick()
        for index in 0..<4 {
            composeRule.onNodeWithTag("count-\(index)").assertTextEquals("1")
        }
    }

    func testIdentifiedStackInsertion() throws {
        checkCounter(.animated)
    }

    func testConditionalBranches() throws {
        checkCounter(.branches, expected: 0)
    }

    func testExplicitIDChange() throws {
        checkCounter(.idChange, expected: 0)
    }

    func testForEachReorder() throws {
        checkCounter(.reorder)
    }

    func testBindingReorder() throws { checkCounter(.binding) }
    func testRangeInsertion() throws { checkCounter(.range) }
    func testRetainedForEachReorder() throws { checkCounter(.retained) }

    func testOverrideRefreshesNestedScope() throws {
        composeRule.setContent { NestedOverrideParent().Compose() }
        composeRule.onNodeWithTag("title").assertTextEquals("A")
        composeRule.onNodeWithTag("toggle").performClick()
        composeRule.onNodeWithTag("title").assertTextEquals("B")
    }

    private func checkRestore(scoped: Bool) {
        let tester = StateRestorationTester(composeRule)
        // Keep Swift values in memory and pass integer keys through the parcel round trip.
        // SKIP INSERT: val states = mutableListOf<Any?>()
        // SKIP INSERT: val savedContext = ComposeContext(stateSaver = Saver<Any?, Any>(save = { states.add(it); states.lastIndex }, restore = { states[it as Int] }))
        tester.setContent { ScopeInsertionParent(scoped: scoped).Compose(context: savedContext) }
        composeRule.onNodeWithTag("add-1").performClick()
        composeRule.onNodeWithTag("toggle").performClick()
        composeRule.onNodeWithTag("count-0").assertTextEquals("0")
        composeRule.onNodeWithTag("count-1").assertTextEquals("1")
        tester.emulateSavedInstanceStateRestore()
        composeRule.onNodeWithTag("count-0").assertTextEquals("0")
        composeRule.onNodeWithTag("count-1").assertTextEquals("1")
    }

    private func checkOverride(_ placement: ScopePlacement) {
        composeRule.setContent { ScopeOverrideParent(placement: placement).Compose() }
        let button = placement == .automatic ? "auto-child-button" : "add-0"
        let label = placement == .automatic ? "auto-child-count" : "count-0"
        let expected = placement == .automatic ? "count 1" : "1"
        if placement == .section {
            composeRule.onNodeWithTag("add-1").performClick()
        }
        composeRule.onNodeWithTag(button).performClick()
        composeRule.onNodeWithTag(label).assertTextEquals(expected)
        composeRule.onNodeWithTag("same").performClick()
        composeRule.onNodeWithTag(label).assertTextEquals(expected)
        composeRule.onNodeWithTag("bump").performClick()
        composeRule.onNodeWithTag(label).assertTextEquals(expected)
        if placement == .section {
            composeRule.onNodeWithTag("count-1").assertTextEquals("1")
        }
    }

    func testRestoreAfterScopedInsertion() throws {
        checkRestore(scoped: true)
    }

    func testRestoreAfterUnscopedInsertion() throws {
        checkRestore(scoped: false)
    }

    func testDirectScopeKeepsStateAcrossOverride() throws { checkOverride(.direct) }
    func testNestedScopeKeepsStateAcrossOverride() throws { checkOverride(.nested) }
    func testSectionHeaderAndFooterKeepStateAcrossOverride() throws { checkOverride(.section) }

    func testGeneratedScopeKeepsStateAcrossOverride() throws {
        try requireGeneratedScopes()
        XCTAssertTrue((AutoStatefulChild() as Any) is AndroidAutoScope)
        checkOverride(.automatic)
    }
}

// SKIP @noviewscope
struct ScopeInsertionParent: View {
    let scoped: Bool
    @State var flag = false

    var body: some View {
        VStack {
            Button("Toggle") { flag = !flag }.accessibilityIdentifier("toggle")
            ForEach(flag ? [0, 1] : [1], id: \.self) { index in
                if scoped {
                    ScopeIdentityCounter(index: index).androidViewScope()
                } else {
                    ScopeIdentityCounter(index: index)
                }
            }
        }
    }
}

enum ScopePlacement {
    case direct, nested, section, automatic
}

// SKIP @noviewscope
struct ScopeOverrideParent: View {
    let placement: ScopePlacement
    @State var version = 0
    @State var other = 0

    var body: some View {
        VStack {
            Text("other \(other)")
            Button("Same") { other += 1 }.accessibilityIdentifier("same")
            Button("Bump") { version += 1 }.accessibilityIdentifier("bump")
            switch placement {
            case .direct:
                ScopeIdentityCounter(index: 0).androidViewScope().androidEquatable(recomposeOverride: version)
            case .nested:
                VStack { ScopeIdentityCounter(index: 0).androidViewScope() }.androidEquatable(recomposeOverride: version)
            case .section:
                Section { Text("Body") } header: {
                    ScopeIdentityCounter(index: 0).androidViewScope()
                } footer: {
                    ScopeIdentityCounter(index: 1).androidViewScope()
                }.androidEquatable(recomposeOverride: version)
            case .automatic:
                AutoStatefulChild().androidEquatable(recomposeOverride: version)
            }
        }
    }
}

enum ScopeScenario {
    case stacks, animated, branches, idChange, reorder, binding, range, retained
}

// SKIP @noviewscope
struct ScopeIdentityCounter: View, Equatable {
    let index: Int
    @State var count = 0

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.index == rhs.index }

    var body: some View {
        VStack {
            Text("\(count)").accessibilityIdentifier("count-\(index)")
            Button("Add") { count += 1 }.accessibilityIdentifier("add-\(index)")
        }
    }
}

// SKIP @noviewscope
struct ScopeIdentityParent: View {
    let scenario: ScopeScenario
    @State var items = [0, 1]
    @State var tick = 0
    @State var flag = false

    var body: some View {
        VStack {
            Button("Toggle") {
                flag = !flag
                items = [1, 0]
            }.accessibilityIdentifier("toggle")
            switch scenario {
            case .stacks:
                // 0 and 3 change position. 1 and 2 switch to adaptive spacing.
                VStack {
                    if flag { HStack { Text("Before") } }
                    ScopeIdentityCounter(index: 0).androidViewScope()
                }
                VStack {
                    ScopeIdentityCounter(index: 1).androidViewScope()
                    if flag { Text("After") }
                }
                HStack {
                    if flag { Spacer() }
                    ScopeIdentityCounter(index: 2).androidViewScope()
                }
                ZStack {
                    if flag { Text("Behind") }
                    ScopeIdentityCounter(index: 3).androidViewScope()
                }
            case .animated:
                VStack {
                    if flag { Text("Before").id("before") }
                    ScopeIdentityCounter(index: 0).androidViewScope().id("counter")
                }
            case .branches:
                if flag {
                    ScopeIdentityCounter(index: 0).androidViewScope()
                } else {
                    ScopeIdentityCounter(index: 0).androidViewScope()
                }
            case .idChange:
                ScopeIdentityCounter(index: 0).androidViewScope().id(flag)
            case .reorder:
                ForEach(flag ? [1, 0] : [0, 1], id: \.self) { index in
                    ScopeIdentityCounter(index: index).androidViewScope()
                }
            case .binding:
                ForEach($items, id: \.self) { $index in
                    ScopeIdentityCounter(index: index).androidViewScope()
                }
            case .range:
                ForEach(flag ? -1..<2 : 0..<2, id: \.self) { index in
                    ScopeIdentityCounter(index: index).androidViewScope()
                }
            case .retained:
                Button("Same \(tick)") { tick += 1 }.accessibilityIdentifier("same")
                ForEach(items, id: \.self) { index in
                    ScopeIdentityCounter(index: index).androidViewScope()
                }.androidEquatable(recomposeOverride: items)
            }
        }
    }
}

final class NestedOverrideModel {
    var title = "A"
}

// Exercise the generated protocol even with a released transpiler.
// SKIP @noviewscope
struct NestedOverrideTitle: View, AndroidAutoScope {
    let model: NestedOverrideModel

    func androidAutoScopeInputsEqual(_ other: Any) -> Bool {
        return (other as? NestedOverrideTitle)?.model === model
    }

    var body: some View {
        VStack { Text(model.title).accessibilityIdentifier("title") }
    }
}

struct NestedOverrideParent: View {
    let model = NestedOverrideModel()
    @State var version = 0

    var body: some View {
        VStack {
            Button("Change") {
                model.title = "B"
                version += 1
            }.accessibilityIdentifier("toggle")
            VStack { NestedOverrideTitle(model: model) }
                .androidEquatable(recomposeOverride: version)
        }
    }
}
#endif
