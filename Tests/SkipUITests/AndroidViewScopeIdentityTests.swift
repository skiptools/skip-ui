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

    func testRestoreAfterScopedInsertion() throws {
        checkRestore(scoped: true)
    }

    func testRestoreAfterUnscopedInsertion() throws {
        checkRestore(scoped: false)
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

enum ScopeScenario {
    case stacks, animated, branches, idChange, reorder, binding, range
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
            }
        }
    }
}
#endif
