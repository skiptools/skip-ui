// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.navigationevent.DirectNavigationEventInput
import androidx.navigationevent.NavigationEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.After
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class PredictiveTabBarTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()
    private val input = DirectNavigationEventInput()
    private val mounted = mutableStateOf(true)
    private val path = mutableStateOf(NavigationPath())

    private fun show(reverse: Boolean = false, nested: Boolean = false, hideFirst: Boolean = false) {
        rule.setContent {
            val view = remember {
                val stack = NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                    val root: View = if (nested) NavigationStack {
                        Text(verbatim = "Inner").toolbarVisibility(Visibility.hidden, ToolbarPlacement.tabBar)
                    } else Text(verbatim = "Root").toolbarVisibility(
                        if (reverse) Visibility.visible else Visibility.hidden, ToolbarPlacement.tabBar)
                    root.navigationTitle("Preview title")
                        .toolbar {
                            ToolbarItem(placement = ToolbarItemPlacement.topBarTrailing) {
                                Text(verbatim = "Action")
                            }
                        }
                        .navigationDestination(for_ = Int::class) { value ->
                            val detail = ComposeView { ctx ->
                                Box(ctx.modifier.fillMaxSize().testTag("Detail"))
                            }
                            if (reverse || (hideFirst && value == 1)) {
                                detail.toolbarVisibility(Visibility.hidden, ToolbarPlacement.tabBar)
                            } else detail
                        }
                }
                TabView { stack.tabItem { Text(verbatim = "Catalog") } }
            }
            val context = remember { ComposeContext() }
            val holder = rememberSaveableStateHolder()
            if (mounted.value) {
                holder.SaveableStateProvider("tabs") { view.Compose(context) }
            }
        }
        rule.runOnIdle { rule.activity.navigationEventDispatcher.addInput(input) }
        assertEquals(reverse, bar())
        rule.runOnIdle { path.value = NavigationPath().apply { append(1) } }
        assertEquals(!reverse && !hideFirst, bar())
    }

    @After fun removeInput() {
        rule.runOnUiThread { rule.activity.navigationEventDispatcher.removeInput(input) }
    }

    private fun bar() = rule.onAllNodes(hasTestTag("skip_ui_automation_tab_bar"),
        useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty()

    private fun send(action: () -> Unit) {
        rule.runOnUiThread(action)
        rule.waitForIdle()
    }

    private fun event(p: Float) = NavigationEvent(touchX = 10f + 600f * p, touchY = 600f,
        progress = p, swipeEdge = NavigationEvent.EDGE_LEFT)

    @Test fun cancelThenCommit() {
        show()
        val detail = rule.onNodeWithTag("Detail")
        val height = detail.fetchSemanticsNode().size.height
        send { input.backStarted(event(0f)) }
        for (step in listOf(1, 2, 3, 4, 5, 6, 4, 2)) {
            send { input.backProgressed(event(step / 10f)) }
            assertTrue(bar())
            assertEquals(1, path.value.count)
            assertEquals(height, detail.fetchSemanticsNode().size.height)
            rule.onNodeWithText("Action").assertExists()
            rule.onNodeWithText("Preview title").assertExists()
        }
        send { input.backCancelled() }
        assertTrue(bar())
        assertEquals(1, path.value.count)

        send { input.backStarted(event(0f)) }
        send { input.backProgressed(event(.4f)) }
        assertTrue(bar())
        send { input.backCompleted() }
        assertFalse(bar())
        assertEquals(0, path.value.count)
        detail.assertDoesNotExist()
    }

    @Test fun oppositeVisibilityAndToolbarPop() {
        show(reverse = true)
        send { input.backStarted(event(0f)) }
        send { input.backProgressed(event(.4f)) }
        assertFalse(bar())
        send { input.backCancelled() }
        assertFalse(bar())
        rule.onNodeWithContentDescription(rule.activity.getString(androidx.appcompat.R.string.abc_action_bar_up_description)).performClick()
        assertTrue(bar())
    }

    @Test fun restoredTabViewReleasesHiddenDetailPreference() {
        show(hideFirst = true)
        send { mounted.value = false }
        send { mounted.value = true }
        rule.onNodeWithTag("Detail").assertExists()
        assertFalse(bar())
        // A default page must not inherit a stale hidden node from the saved detail.
        send { path.value = NavigationPath().apply { append(1); append(2) } }
        assertTrue(bar())
    }

    @Test fun previousPushedEntry() {
        show(hideFirst = true)
        send { path.value = NavigationPath().apply { append(1); append(2) } }
        send { input.backStarted(event(0f)) }
        send { input.backProgressed(event(.4f)) }
        assertTrue(bar())
        send { input.backCompleted() }
        assertEquals(1, path.value.count)
        assertFalse(bar())
    }

    @Test fun nestedStackInPreview() {
        show(nested = true)
        send { input.backStarted(event(0f)) }
        send { input.backProgressed(event(.4f)) }
        rule.onNodeWithText("Inner").assertExists()
        assertTrue(bar())
        send { input.backCancelled() }
        assertTrue(bar())
    }
}
