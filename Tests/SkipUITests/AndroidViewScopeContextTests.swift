// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.junit4.createAndroidComposeRule

final class AndroidViewScopeContextTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createAndroidComposeRule<ComponentActivity>()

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
#endif
