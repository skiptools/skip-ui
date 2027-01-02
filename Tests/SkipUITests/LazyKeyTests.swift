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
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeLeft
#endif

/// Verifies that lazy containers accept IDs that repeat within and across `ForEach` blocks and sections, as SwiftUI does,
/// and that rows keep their state when sections are inserted, removed or reordered.
final class LazyKeyTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    func testListAcceptsIDsRepeatedAcrossSections() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        composeRule.setContent {
            LazyKeyRepeatedAcrossSectionsList().Compose()
        }
        composeRule.waitForIdle()

        composeRule.onAllNodesWithText("daily").assertCountEquals(2)
        composeRule.onAllNodesWithText("weekly").assertCountEquals(2)
        #endif
    }

    func testListAcceptsIDsRepeatedWithinForEach() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        composeRule.setContent {
            LazyKeyRepeatedWithinForEachList().Compose()
        }
        composeRule.waitForIdle()

        composeRule.onAllNodesWithText("repeated").assertCountEquals(3)
        composeRule.onAllNodesWithText("single").assertCountEquals(1)
        #endif
    }

    func testListAcceptsSectionsFromOneElement() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        composeRule.setContent {
            LazyKeySectionsFromOneElementList().Compose()
        }
        composeRule.waitForIdle()

        composeRule.onNodeWithText("fruit items").assertIsDisplayed()
        composeRule.onNodeWithText("fruit notes").assertIsDisplayed()
        #endif
    }

    func testLazyVStackAcceptsIDsRepeatedAcrossForEachBlocks() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        composeRule.setContent {
            LazyKeyRepeatedStack().Compose()
        }
        composeRule.waitForIdle()

        composeRule.onAllNodesWithText("daily").assertCountEquals(3)
        #endif
    }

    func testLazyVGridAcceptsIDsRepeatedAcrossForEachBlocks() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        composeRule.setContent {
            LazyKeyRepeatedGrid().Compose()
        }
        composeRule.waitForIdle()

        composeRule.onAllNodesWithText("daily").assertCountEquals(3)
        #endif
    }

    func testRowStateSurvivesConditionalSectionInsertionAndRemoval() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        let showsFirst = State(initialValue: false)
        composeRule.setContent {
            LazyKeyConditionalSectionList(showsFirst: showsFirst).Compose()
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("second-row: 0").performClick()
        composeRule.waitForIdle()
        composeRule.onAllNodesWithText("second-row: 1").assertCountEquals(1)

        showsFirst.wrappedValue = true
        composeRule.waitForIdle()

        composeRule.onAllNodesWithText("first-row: 0").assertCountEquals(1)
        composeRule.onAllNodesWithText("second-row: 1").assertCountEquals(1)

        showsFirst.wrappedValue = false
        composeRule.waitForIdle()

        composeRule.onAllNodesWithText("second-row: 1").assertCountEquals(1)
        #endif
    }

    func testRowStateFollowsReorderedSections() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        let order = State(initialValue: ["a", "b"])
        composeRule.setContent {
            LazyKeyReorderedSectionsList(order: order).Compose()
        }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("a-row: 0").performClick()
        composeRule.waitForIdle()
        composeRule.onAllNodesWithText("a-row: 1").assertCountEquals(1)
        composeRule.onAllNodesWithText("b-row: 0").assertCountEquals(1)

        order.wrappedValue = ["b", "a"]
        composeRule.waitForIdle()

        composeRule.onAllNodesWithText("a-row: 1").assertCountEquals(1)
        composeRule.onAllNodesWithText("b-row: 0").assertCountEquals(1)
        #endif
    }

    func testSwipeDeleteRemovesOnlyTheSwipedRowOfARepeatedID() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        let first = State(initialValue: ["daily", "weekly"])
        let second = State(initialValue: ["daily", "weekly"])
        composeRule.setContent {
            LazyKeyDeletableSectionsList(first: first, second: second).Compose()
        }
        composeRule.waitForIdle()

        composeRule.onNodeWithText("second daily").performTouchInput { swipeLeft() }
        composeRule.waitForIdle()

        XCTAssertEqual(first.wrappedValue, ["daily", "weekly"])
        XCTAssertEqual(second.wrappedValue, ["weekly"])
        composeRule.onAllNodesWithText("first daily").assertCountEquals(1)
        composeRule.onAllNodesWithText("second daily").assertCountEquals(0)
        #endif
    }

    func testScrollToResolvesOriginalIDs() throws {
        #if !SKIP
        throw XCTSkip("Compose lazy keys are Android-only")
        #else
        composeRule.setContent {
            LazyKeyScrollToList().Compose()
        }
        composeRule.waitForIdle()
        composeRule.onAllNodesWithText("target").assertCountEquals(0)

        composeRule.onNodeWithTag("scroll").performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithText("target").assertIsDisplayed()
        #endif
    }
}

#if SKIP
private let lazyKeyKinds = ["daily", "weekly"]

private struct LazyKeyRepeatedAcrossSectionsList: View {
    var body: some View {
        List {
            Section("Reminders") {
                ForEach(lazyKeyKinds, id: \.self) { Text($0) }
            }
            Section("Snoozed") {
                ForEach(lazyKeyKinds, id: \.self) { Text($0) }
            }
        }
    }
}

private struct LazyKeyRepeatedWithinForEachList: View {
    var body: some View {
        List {
            ForEach(["repeated", "single", "repeated", "repeated"], id: \.self) { Text($0) }
        }
    }
}

private struct LazyKeySectionsFromOneElementList: View {
    var body: some View {
        List {
            ForEach(["fruit"], id: \.self) { name in
                Section("Items") {
                    Text("\(name) items")
                }
                Section("Notes") {
                    Text("\(name) notes")
                }
            }
        }
    }
}

private struct LazyKeyRepeatedStack: View {
    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(lazyKeyKinds, id: \.self) { Text($0) }
                ForEach(["daily", "daily"], id: \.self) { Text($0) }
            }
        }
    }
}

private struct LazyKeyRepeatedGrid: View {
    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
                ForEach(lazyKeyKinds, id: \.self) { Text($0) }
                ForEach(["daily", "daily"], id: \.self) { Text($0) }
            }
        }
    }
}

/// A row whose tap count lives in its own state, so the count shows whether Compose kept the row's composition.
private struct LazyKeyCounterRow: View {
    let label: String
    @State var count = 0

    var body: some View {
        Button("\(label): \(count)") {
            count += 1
        }
    }
}

private struct LazyKeyConditionalSectionList: View {
    let showsFirst: State<Bool>

    var body: some View {
        List {
            if showsFirst.wrappedValue {
                Section("First") {
                    ForEach(["row"], id: \.self) { LazyKeyCounterRow(label: "first-\($0)") }
                }
            }
            Section("Second") {
                ForEach(["row"], id: \.self) { LazyKeyCounterRow(label: "second-\($0)") }
            }
        }
    }
}

private struct LazyKeyReorderedSectionsList: View {
    let order: State<[String]>

    var body: some View {
        List {
            ForEach(order.wrappedValue, id: \.self) { group in
                Section(group) {
                    ForEach(["row"], id: \.self) { LazyKeyCounterRow(label: "\(group)-\($0)") }
                }
            }
        }
    }
}

private struct LazyKeyDeletableSectionsList: View {
    let first: State<[String]>
    let second: State<[String]>

    var body: some View {
        List {
            Section("First") {
                ForEach(first.wrappedValue, id: \.self) { Text("first \($0)") }
                    .onDelete { first.wrappedValue = removing($0, from: first.wrappedValue) }
            }
            Section("Second") {
                ForEach(second.wrappedValue, id: \.self) { Text("second \($0)") }
                    .onDelete { second.wrappedValue = removing($0, from: second.wrappedValue) }
            }
        }
    }

    private func removing(_ offsets: IndexSet, from values: [String]) -> [String] {
        var remaining = values
        for offset in Array(offsets).sorted(by: >) {
            remaining.remove(at: offset)
        }
        return remaining
    }
}

private struct LazyKeyScrollToList: View {
    var body: some View {
        ScrollViewReader { proxy in
            VStack {
                Button("Scroll") {
                    proxy.scrollTo("target")
                }
                .accessibilityIdentifier("scroll")
                List {
                    Section("First") {
                        ForEach(0..<30, id: \.self) { Text("first \($0)") }
                    }
                    Section("Second") {
                        ForEach(0..<30, id: \.self) { Text("second \($0)") }
                        ForEach(["target"], id: \.self) { Text($0) }
                    }
                }
            }
        }
    }
}
#endif
