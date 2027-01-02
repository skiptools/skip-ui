// Copyright 2026 Skip
package skip.ui

import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import skip.lib.arrayOf

@RunWith(AndroidJUnit4::class)
class PreferenceOwnershipTests {
    @get:Rule val rule = createComposeRule()

    @Test fun restoredContributorCannotReplaceOrEraseLiveSibling() {
        val context = ComposeContext()
        val key = Any()
        val state = mutableStateOf(Preference<String>(key, "") { a, b -> a + b })
        val collector = PreferenceCollector(key, state)
        val showA = mutableStateOf(true)
        val showB = mutableStateOf(false)
        rule.setContent {
            val holder = rememberSaveableStateHolder()
            PreferenceValues.shared.collectPreferences(arrayOf(collector)) {
                if (showA.value) holder.SaveableStateProvider("A") {
                    PreferenceValues.shared.contribute(context, key, "A")
                }
                if (showB.value) holder.SaveableStateProvider("B") {
                    PreferenceValues.shared.contribute(context, key, "B")
                }
            }
        }
        fun reduced() = rule.runOnIdle { state.value.reduced }
        assertEquals("A", reduced())
        showA.value = false
        assertEquals("", reduced())

        // A's saved identity must not refer to B, even after A's original node was erased.
        val results = List(10) {
            showB.value = true
            assertEquals("B", reduced())
            showA.value = true
            val both = reduced()
            showA.value = false
            val remaining = reduced()
            showB.value = false
            assertEquals("", reduced())
            both to remaining
        }
        assertEquals(List(10) { "BA" to "B" }, results)
    }

    @Test fun restoredNodesUpdateInPlace() {
        val context = ComposeContext()
        val key = Any()
        val visible = mutableStateOf(true)
        val value = mutableStateOf("A")
        var initial = ""
        lateinit var state: MutableState<Preference<String>>
        rule.setContent {
            val holder = rememberSaveableStateHolder()
            if (visible.value) holder.SaveableStateProvider("page") {
                state = rememberSaveableState(context.stateSaver) { Preference<String>(key, "") { a, b -> a + b } }
                initial = remember { state.value.reduced }
                PreferenceValues.shared.collectPreferences(arrayOf(PreferenceCollector(key, state))) {
                    PreferenceValues.shared.contribute(context, key, value.value)
                    PreferenceValues.shared.contribute(context, key, "B")
                }
            }
        }
        rule.runOnIdle { assertEquals("AB", state.value.reduced) }
        visible.value = false
        rule.waitForIdle()
        visible.value = true
        rule.waitForIdle()
        assertEquals("AB", initial) // Before either contributor runs its SideEffect.
        rule.runOnIdle { assertEquals("AB", state.value.reduced) }
        value.value = "C"
        rule.runOnIdle { assertEquals("CB", state.value.reduced) }
    }

    @Test fun changingCollectorsCleansUpOnlyErasableNodes() {
        val context = ComposeContext()
        val key = Any()
        fun collector(erasable: Boolean) = PreferenceCollector(key,
            mutableStateOf(Preference<String>(key, "") { a, b -> a + b }), isErasable = erasable)
        val first = collector(true)
        val retained = collector(false)
        val current = mutableStateOf(first)
        rule.setContent {
            PreferenceValues.shared.collectPreferences(arrayOf(current.value)) {
                PreferenceValues.shared.contribute(context, key, "A")
            }
        }
        rule.runOnIdle { assertEquals("A", first.state.value.reduced) }
        current.value = retained
        rule.runOnIdle {
            assertEquals("", first.state.value.reduced)
            assertEquals("A", retained.state.value.reduced)
        }
        current.value = first
        rule.runOnIdle {
            assertEquals("A", first.state.value.reduced)
            assertEquals("A", retained.state.value.reduced)
        }
    }
}
