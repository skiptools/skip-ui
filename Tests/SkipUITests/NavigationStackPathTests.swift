// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick

/// `NavigationStack(path:)` follows every kind of change to its path binding, with an array or a `NavigationPath`,
/// and `navigationDestination(item:)` pushes and pops with its binding.
final class NavigationStackPathTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testPathOperationsUpdateStack() throws {
        composeRule.setContent { PathStackFixture().Compose() }
        assertPathOperations()
    }

    func testPathOperationsUpdateStackInSheet() throws {
        composeRule.setContent { PathStackFixture(inSheet: true).Compose() }
        assertPathOperations()
        // At the root, dismiss closes the sheet rather than popping.
        tap("Dismiss")
        composeRule.onNodeWithText("Sheet closed").assertExists()
        composeRule.onNodeWithText("Root").assertDoesNotExist()
    }

    func testInitialPathStartsOnLastDestination() throws {
        composeRule.setContent { PathStackFixture(path: [1, 2]).Compose() }
        assertScreen("Destination 2", path: "[1,2]")
        tap("Dismiss")
        assertScreen("Destination 1", path: "[1]")
        tap("Dismiss")
        assertScreen("Root", path: "[]")
    }

    func testNavigationPathWithMixedTypes() throws {
        composeRule.setContent { NavigationPathFixture().Compose() }
        composeRule.onNodeWithText("Count: 0").assertIsDisplayed()
        tap("Append number")
        assertScreen("Number 1", count: 1)
        tap("Append text")
        assertScreen("Text X", count: 2)
        tap("Remove last")
        assertScreen("Number 1", count: 1)
        tap("Append two numbers")
        assertScreen("Number 3", count: 3)
        tap("Remove last two")
        assertScreen("Number 1", count: 1)
        tap("Dismiss")
        assertScreen("Root", count: 0)
    }

    func testItemBindingPushesAndPops() throws {
        composeRule.setContent { ItemDestinationFixture().Compose() }
        tap("Show item 42")
        composeRule.onNodeWithText("Item 42").assertIsDisplayed()
        tap("Forward to 43")
        composeRule.onNodeWithText("Item 43").assertIsDisplayed()
        composeRule.onNodeWithText("Item 42").assertDoesNotExist()
        // Clearing the item binding pops its destination.
        tap("Back via nil")
        composeRule.onNodeWithText("Item 42").assertIsDisplayed()
        composeRule.onNodeWithText("Item 43").assertDoesNotExist()
        tap("Back via dismiss")
        composeRule.onNodeWithText("Item root").assertIsDisplayed()
        composeRule.onNodeWithText("Item 42").assertDoesNotExist()
    }

    func testItemRemainsVisibleDuringDismissal() throws {
        composeRule.setContent { ItemDestinationFixture().Compose() }
        tap("Show item 42")
        let item = composeRule.onNodeWithText("Item 42")
        item.assertIsDisplayed()
        let startX = item.fetchSemanticsNode().positionInRoot.x

        composeRule.mainClock.autoAdvance = false
        tap("Back via nil")
        composeRule.mainClock.advanceTimeBy(100)
        item.assertIsDisplayed()
        XCTAssertGreaterThan(item.fetchSemanticsNode().positionInRoot.x, startX)

        composeRule.mainClock.autoAdvance = true
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Item root").assertIsDisplayed()
        item.assertDoesNotExist()
    }

    private func assertPathOperations() {
        assertScreen("Root", path: "[]")
        tap("Append")
        assertScreen("Destination 1", path: "[1]")
        tap("Remove last")
        assertScreen("Root", path: "[]")
        tap("Append two")
        assertScreen("Destination 2", path: "[1,2]")
        tap("Reverse")
        assertScreen("Destination 1", path: "[2,1]")
        // The entry below the top was reversed too.
        tap("Dismiss")
        assertScreen("Destination 2", path: "[2]")
        tap("Remove last")
        assertScreen("Root", path: "[]")
        tap("Append two")
        tap("Remove last two")
        assertScreen("Root", path: "[]")
        tap("Append two")
        tap("Dismiss")
        assertScreen("Destination 1", path: "[1]")
        tap("Dismiss")
        assertScreen("Root", path: "[]")
    }

    /// Only the top destination is on screen, and it shows the bound path.
    private func assertScreen(_ title: String, path: String) {
        composeRule.onNodeWithText(title).assertIsDisplayed()
        composeRule.onNodeWithText("Path: \(path)").assertIsDisplayed()
    }

    private func assertScreen(_ title: String, count: Int) {
        composeRule.onNodeWithText(title).assertIsDisplayed()
        composeRule.onNodeWithText("Count: \(count)").assertIsDisplayed()
    }

    private func tap(_ label: String) {
        let node = composeRule.onNode(hasText(label).and(hasClickAction()))
        node.performClick()
        composeRule.waitForIdle()
    }
}

/// A stack bound to an array of integers, optionally presented in a sheet. Every screen can edit the path.
struct PathStackFixture: View {
    var inSheet = false
    @State var path: [Int]
    @State var isPresented = true

    init(path: [Int] = [], inSheet: Bool = false) {
        self.inSheet = inSheet
        _path = State(initialValue: path)
    }

    var body: some View {
        if inSheet {
            Text(isPresented ? "Sheet open" : "Sheet closed")
                .sheet(isPresented: $isPresented) {
                    stack
                }
        } else {
            stack
        }
    }

    private var stack: some View {
        NavigationStack(path: $path) {
            PathControls(title: "Root", path: $path)
                .navigationDestination(for: Int.self) { value in
                    PathControls(title: "Destination \(value)", path: $path)
                }
        }
    }
}

struct PathControls: View {
    let title: String
    @Binding var path: [Int]
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack {
            Text(title)
            Text("Path: [\(path.map { String($0) }.joined(separator: ","))]")
            Button("Append") { path.append(next) }
            Button("Append two") { path += [next, next + 1] }
            Button("Remove last") { path.removeLast() }
            Button("Remove last two") { path.removeLast(2) }
            Button("Reverse") { path.reverse() }
            Button("Dismiss") { dismiss() }
        }
    }

    private var next: Int {
        return (path.max() ?? 0) + 1
    }
}

/// A stack bound to a `NavigationPath` holding integers and strings.
struct NavigationPathFixture: View {
    @State var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            NavigationPathControls(title: "Root", path: $path)
                .navigationDestination(for: Int.self) { value in
                    NavigationPathControls(title: "Number \(value)", path: $path)
                }
                .navigationDestination(for: String.self) { value in
                    NavigationPathControls(title: "Text \(value)", path: $path)
                }
        }
    }
}

struct NavigationPathControls: View {
    let title: String
    @Binding var path: NavigationPath
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack {
            Text(title)
            Text("Count: \(path.count)")
            Button("Append number") { path.append(path.count + 1) }
            Button("Append text") { path.append("X") }
            Button("Append two numbers") {
                let count = path.count
                path.append(count + 1)
                path.append(count + 2)
            }
            Button("Remove last") { path.removeLast() }
            Button("Remove last two") { path.removeLast(2) }
            Button("Dismiss") { dismiss() }
        }
    }
}

/// Destinations pushed by `navigationDestination(item:)`, each of which can push the next.
struct ItemDestinationFixture: View {
    @State var item: Int? = nil

    var body: some View {
        NavigationStack {
            VStack {
                Text("Item root")
                Button("Show item 42") { item = 42 }
            }
            .navigationDestination(item: $item) { value in
                ItemDestination(value: value, presentedItem: $item)
            }
        }
    }
}

struct ItemDestination: View {
    let value: Int
    @Binding var presentedItem: Int?
    @State var nextItem: Int? = nil
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack {
            Text("Item \(value)")
            Button("Forward to \(value + 1)") { nextItem = value + 1 }
            Button("Back via nil") { presentedItem = nil }
            Button("Back via dismiss") { dismiss() }
        }
        .navigationDestination(item: $nextItem) { next in
            ItemDestination(value: next, presentedItem: $nextItem)
        }
    }
}
#endif
