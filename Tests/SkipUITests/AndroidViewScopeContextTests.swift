// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.junit4.createAndroidComposeRule

final class AndroidViewScopeContextTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

    func testSearchableSeesScopedNavigationStack() throws {
        // Searchable inspects the renderables to choose where to place the search field.
        var text = ""
        let binding = Binding(get: { text }, set: { text = $0 })
        composeRule.setContent {
            let scoped = ContextSearchStack().androidViewScope()
            let ordinary = scoped.Evaluate(context: ComposeContext(), options: 0)
            XCTAssertEqual(ordinary.size, 1)
            XCTAssertFalse(ordinary[0].strip() is NavigationStack)
            let searchable = scoped.searchable(text: binding).Evaluate(context: ComposeContext(), options: 0)
            XCTAssertEqual(searchable.size, 1)
            XCTAssertTrue(searchable[0].strip() is NavigationStack)
        }
        composeRule.waitForIdle()
    }

    func testLazyItemLevelDoesNotOverlapEvaluationFlags() throws {
        for level in [nil, 0, 1, 2, 3] as [Int?] {
            var options = EvaluateOptions(lazyItemLevel: level)
            options.isKeepForEach = true
            options.isKeepNonModified = true
            options.isEagerUserViews = true
            options.isScopeBody = true
            options.isRetainedContent = true
            let decoded = EvaluateOptions(options.value)
            XCTAssertEqual(decoded.lazyItemLevel, level)
            XCTAssertTrue(decoded.isKeepForEach)
            XCTAssertTrue(decoded.isKeepNonModified)
            XCTAssertTrue(decoded.isEagerUserViews)
            XCTAssertTrue(decoded.isScopeBody)
            XCTAssertTrue(decoded.isRetainedContent)

            options.isKeepForEach = false
            options.isKeepNonModified = false
            options.isEagerUserViews = false
            options.isScopeBody = false
            options.isRetainedContent = false
            XCTAssertEqual(options.value, EvaluateOptions(lazyItemLevel: level).value)
        }
    }
}

struct ContextSearchStack: View, Equatable {
    var body: some View {
        NavigationStack {
            Text("Root")
                .navigationTitle("Title")
        }
    }
}
#endif
