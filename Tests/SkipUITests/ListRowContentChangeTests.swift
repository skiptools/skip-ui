// Copyright 2026 Skip
import SwiftUI
import XCTest

#if SKIP
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.LookaheadScope
import androidx.compose.ui.layout.approachLayout
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
#endif

/// The content of a list row can change while the list places the row.
final class ListRowContentChangeTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    #if SKIP
    func testTextsOfARowChange() throws {
        let isChanged = mutableStateOf(false)
        composeRule.setContent {
            list(isChanged).Compose()
        }
        composeRule.runOnIdle { isChanged.value = true }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Two").assertIsDisplayed()
    }

    // The panes of a split view measure their content in this way. Then Compose places the row as soon as the first text
    // has a new baseline, and the second text isn't measured yet.
    func testTextsOfARowChangeInAPaneOfASplitView() throws {
        let isChanged = mutableStateOf(false)
        composeRule.setContent {
            LookaheadScope {
                Box(modifier: pane) {
                    list(isChanged).Compose()
                }
            }
        }
        composeRule.runOnIdle { isChanged.value = true }
        composeRule.waitForIdle()
        composeRule.onNodeWithText("Two").assertIsDisplayed()
    }

    /// A list with a row that has two changing texts. The last row has no separator, so there is another one.
    private func list(_ isChanged: MutableState<Bool>) -> any View {
        return List {
            HStack {
                changingText("One", isChanged)
                changingText("Two", isChanged)
            }
            Text("Last row")
        }
    }

    /// A text with a new baseline and one more modifier after the change, but with the same size.
    private func changingText(_ text: String, _ isChanged: MutableState<Bool>) -> any View {
        return ComposeView { context in
            let size = Modifier.requiredSize(60.dp)
            androidx.compose.material3.Text(text, modifier: isChanged.value ? size.padding(top: 10.dp) : size, fontSize: isChanged.value ? 24.sp : 12.sp)
        }
    }

    private var pane: Modifier {
        return Modifier.approachLayout(isMeasurementApproachInProgress: { _ in false }) { measurable, constraints in
            let placeable = measurable.measure(constraints)
            return layout(placeable.width, placeable.height) { placeable.place(0, 0) }
        }
    }
    #endif
}
