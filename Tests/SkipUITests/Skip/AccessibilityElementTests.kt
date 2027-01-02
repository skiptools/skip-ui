// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import org.junit.Assert.*
import org.junit.Test

/**
 * `accessibilityElement(children:)` decides how TalkBack sees a view's children. These tests read the merged
 * semantics tree, which leaves out cleared children as TalkBack does.
 */
@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class AccessibilityElementTests {
    @get:org.junit.Rule val rule = createAndroidComposeRule<ComponentActivity>()

    @Test fun labeledToggleHasOneSwitchAction() {
        val checked = androidx.compose.runtime.mutableStateOf(false)
        show(Toggle(LocalizedStringKey("Reminders"), isOn = Binding({ checked.value }, { checked.value = it })))
        val toggle = rule.onNodeWithText("Reminders")
        toggle.assertIsOff().assertHasClickAction()
        assertEquals(androidx.compose.ui.semantics.Role.Switch, toggle.fetchSemanticsNode().config[SemanticsProperties.Role])
        rule.onAllNodes(isToggleable(), useUnmergedTree = true).assertCountEquals(1)
        rule.onNodeWithText("Reminders", useUnmergedTree = true).performTouchInput { click() }
        toggle.assertIsOn()
        toggle.performClick().assertIsOff()
    }

    @Test fun combineMergesChildText() {
        show(accessibilityElementFixture(children = AccessibilityChildBehavior.combine))
        val element = element(merged = true)
        assertEquals(listOf("Ibuprofen", "400 mg"), element.config.getOrNull(SemanticsProperties.Text)?.map { it.text })
        // Each text is read once, as part of the element
        rule.onAllNodesWithText("Ibuprofen").assertCountEquals(1)
        // A button stays its own element, so TalkBack can still activate it
        rule.onNode(hasText("Log") and hasClickAction()).assertExists()
    }

    @Test fun ignoreHidesChildren() {
        show(accessibilityElementFixture(children = AccessibilityChildBehavior.ignore))
        assertHidesChildren()
    }

    @Test fun ignoreIsTheDefault() {
        show(accessibilityElementDefaultFixture())
        assertHidesChildren()
    }

    @Test fun ignoreKeepsLabelAppliedAfter() {
        show(accessibilityElementLabelFixture())
        val element = element(merged = true)
        assertEquals(listOf("Ibuprofen, 400 milligrams"), element.config.getOrNull(SemanticsProperties.ContentDescription))
        assertNull(element.config.getOrNull(SemanticsProperties.Text))
        rule.onAllNodesWithText("Ibuprofen").assertCountEquals(0)
    }

    @Test fun combineReadsLabelAppliedAfter() {
        show(accessibilityElementCombinedLabelFixture())
        val element = element(merged = true)
        // TalkBack reads a node's content description in place of its text
        assertEquals("Ibuprofen, 400 milligrams", element.config.getOrNull(SemanticsProperties.ContentDescription)?.first())
    }

    @Test fun containGroupsChildrenForTraversal() {
        show(accessibilityElementFixture(children = AccessibilityChildBehavior.contain))
        val element = element(merged = true)
        assertEquals(true, element.config.getOrNull(SemanticsProperties.IsTraversalGroup))
        assertNull(element.config.getOrNull(SemanticsProperties.Text))
        // The children stay separate elements inside the group
        rule.onNode(hasText("Ibuprofen") and hasAnyAncestor(hasTestTag("element"))).assertExists()
        rule.onNode(hasText("Log") and hasClickAction() and hasAnyAncestor(hasTestTag("element"))).assertExists()
    }

    private fun assertHidesChildren() {
        val element = element(merged = true)
        assertTrue(element.children.isEmpty())
        assertNull(element.config.getOrNull(SemanticsProperties.Text))
        rule.onAllNodesWithText("Ibuprofen").assertCountEquals(0)
        rule.onAllNodesWithText("Log").assertCountEquals(0)
        rule.onAllNodes(hasClickAction()).assertCountEquals(0)
    }

    private fun show(view: View) {
        rule.setContent {
            MaterialTheme {
                view.Compose(ComposeContext())
            }
        }
        rule.waitForIdle()
    }

    private fun element(merged: Boolean): SemanticsNode {
        return rule.onNodeWithTag("element", useUnmergedTree = !merged).fetchSemanticsNode()
    }
}
