// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class NavigationVersionTests {
    @get:Rule val rule = createComposeRule()

    @Test fun originalStacks() = checkLayout(0)
    @Test fun column() = checkLayout(1)
    @Test fun overlay() = checkLayout(2)
    @Test fun measured() = checkLayout(3)
    @Test fun defaultLayout() = checkLayout(null)

    // Check both containers through one public override, including the unmodified default.
    private fun checkLayout(version: Int?) {
        var renderedVersion = -1
        var bar: FloatingBar? = null
        rule.setContent {
            PresentationRoot(context = ComposeContext()) { context ->
                val stack = NavigationStack {
                    ComposeBuilder { ctx ->
                        ComposeView {
                            renderedVersion = EnvironmentValues.shared._layoutImplementationVersion
                            bar = EnvironmentValues.shared._floatingTopBar
                            Box(it.modifier.fillMaxSize())
                        }.navigationTitle("Version")
                            .toolbarMinimizationBehavior(ToolbarMinimizationBehavior.onScrollDown, ToolbarPlacement.navigationBar)
                            .Compose(ctx)
                    }
                }
                val tabs = TabView { ComposeBuilder { stack.tabItem { Text(verbatim = "Tab") }.Compose(it) } }
                (version?.let { tabs.layoutImplementationVersion(it) } ?: tabs).Compose(context)
            }
        }
        val expected = version ?: 3
        val height = rule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree = true).fetchSemanticsNode().size.height
        assertEquals(expected, renderedVersion)
        assertEquals(expected >= 2, bar != null)
        assertEquals(expected >= 3, bar?.minimizer != null)
        assertEquals(with(rule.density) { (if (expected >= 3) 64 else 80).dp.roundToPx() }, height)
    }
}
