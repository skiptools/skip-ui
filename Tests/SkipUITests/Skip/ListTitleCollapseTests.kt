// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.foundation.layout.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.*
import androidx.compose.ui.test.*
import androidx.compose.ui.layout.*
import androidx.compose.ui.platform.LocalDensity
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.unit.*
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ListTitleCollapseTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()
    private var bar: FloatingBar? = null

    @Test fun largeTitleCollapseSkipsVisibleListRows() {
        var consumed = 0f
        val probe = object : NestedScrollConnection {
            override fun onPostScroll(delta: Offset, available: Offset, source: NestedScrollSource): Offset {
                consumed += delta.y
                return Offset.Zero
            }
        }
        var firstRowBuilds = 0
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                PresentationRoot(context = ComposeContext()) { ctx ->
                    Column(Modifier.fillMaxSize()) {
                        Box(Modifier.fillMaxWidth().height(60.dp))
                        NavigationStack {
                            val content = List(indexRange = 0..59, indexedContent = { i ->
                                if (i == 0) firstRowBuilds++
                                Text(verbatim = "Row $i").frame(height = 48.0)
                            }).listStyle(ListStyle.plain)
                            ComposeView { c ->
                                bar = EnvironmentValues.shared._floatingTopBar
                                content.Compose(c)
                            }.accessibilityIdentifier("motion").navigationTitle("One")
                                .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.large)
                        }.composeModifier { it.nestedScroll(probe) }.layoutImplementationVersion(3).Compose(ctx)
                    }
                }
            }
        }
        rule.waitForIdle()
        fun y() = rule.onNodeWithText("Row 3", useUnmergedTree = true).fetchSemanticsNode().positionInRoot.y
        val target = rule.onAllNodesWithTag("motion").onFirst()
        val start = y()
        val builds = firstRowBuilds
        val initial = bar!!.heightPx.value
        target.performTouchInput { down(center) }
        for (delta in listOf(-25f, -12f, -10f, -10f)) {
            target.performTouchInput { moveBy(Offset(0f, delta)) }
            rule.waitForIdle()
            assertEquals(consumed + bar!!.heightPx.value - initial, y() - start, 1f)
        }
        target.performTouchInput { up() }
        assertTrue(initial > bar!!.heightPx.value)
        assertTrue(builds > 0)
        assertEquals(builds, firstRowBuilds)
    }
}
