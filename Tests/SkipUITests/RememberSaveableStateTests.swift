// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.remember
import androidx.compose.ui.test.junit4.StateRestorationTester
import androidx.compose.ui.test.junit4.createComposeRule
#endif

/// Verifies that `rememberSaveableState` survives saved values that `ComposeStateSaver` cannot restore.
final class RememberSaveableStateTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testUnrestorableValueUsesInitialValue() throws {
        #if !SKIP
        throw XCTSkip("Android-only")
        #else
        let tester = StateRestorationTester(composeRule)
        var restored: Any? = nil
        tester.setContent {
            // A saver created in the composition is new after restoration, so it no longer holds the saved value
            let saver = remember { ComposeStateSaver() }
            let state = rememberSaveableState(stateSaver: saver) { Preference<Text>(key: NavigationTitlePreferenceKey.self) }
            // SKIP INSERT: restored = (state as MutableState<Any?>).value
        }
        restored = nil
        tester.emulateSavedInstanceStateRestore()
        XCTAssertNotNil(restored)
        #endif
    }
}
