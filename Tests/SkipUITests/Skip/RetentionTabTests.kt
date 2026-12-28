// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color as Ink
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onRoot
import androidx.navigationevent.DirectNavigationEventInput
import androidx.navigationevent.NavigationEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlin.math.roundToInt
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class RetentionTabTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()

    @Test fun predictiveBackPreservesTabBarAndLeadingShadow() {
        val input = DirectNavigationEventInput()
        val path = mutableStateOf(NavigationPath())
        fun page(detail: Boolean): View = ComposeView { ctx ->
            Box(ctx.modifier.fillMaxSize().testTag(if (detail) "detail" else "root").drawBehind {
                drawRect(if (detail) Ink.Blue else Ink.Red)
                // Simulate an overhanging shadow along the leading edge of the moving page.
                if (detail) drawRect(Ink.Green, Offset(-16f, size.height / 2f), Size(16f, 32f))
            })
        }
        rule.setContent {
            val tabs = remember {
                val stack = NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                    page(false).navigationDestination(for_ = Int::class) { page(true) }
                }
                val display = stack.navigationStackRetention(maxPreviousEntries = 2)
                TabView { display.tabItem { Text(verbatim = "Catalog") } }
            }
            tabs.Compose(remember { ComposeContext() })
        }
        fun change(block: () -> Unit) {
            rule.runOnIdle(block)
            rule.waitForIdle()
        }
        fun event(p: Float) = NavigationEvent(touchX = 10f + 600f * p, touchY = 600f,
            progress = p, swipeEdge = NavigationEvent.EDGE_LEFT)
        fun bar() = rule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot
        change {
            rule.activity.navigationEventDispatcher.addInput(input)
            path.value = NavigationPath().apply { append(1) }
        }
        try {
            val initialBar = bar()
            val detail = rule.onNodeWithTag("detail")
            val initial = detail.fetchSemanticsNode().boundsInRoot
            for (commit in listOf(false, true)) {
                change { input.backStarted(event(0f)) }
                for (p in listOf(.25f, .65f, .4f)) {
                    val previousX = detail.fetchSemanticsNode().positionInRoot.x
                    change { input.backProgressed(event(p)) }
                    assertEquals(initialBar, bar())
                    // NavDisplay seeks on a coroutine. Wait for the page to move before
                    // sampling either side of its edge, even when the test clock is idle.
                    rule.waitUntil(timeoutMillis = 2000) {
                        val x = detail.fetchSemanticsNode().positionInRoot.x
                        x > 16f && x != previousX
                    }
                    val node = detail.fetchSemanticsNode()
                    val x = node.positionInRoot.x.roundToInt()
                    val bottom = minOf(initial.bottom, initialBar.top).roundToInt() - 3
                    val y = initial.center.y.roundToInt() + 12
                    val pixels = rule.onRoot().captureToImage().toPixelMap()
                    assertEquals(Ink.Red, pixels[4, bottom])
                    assertEquals(Ink.Blue, pixels[pixels.width - 5, bottom])
                    assertEquals(Ink.Green, pixels[x - 8, y])
                }
                change { if (commit) input.backCompleted() else input.backCancelled() }
                assertEquals(initialBar, bar())
                assertEquals(if (commit) 0 else 1, path.value.count)
            }
        } finally {
            rule.runOnUiThread { rule.activity.navigationEventDispatcher.removeInput(input) }
        }
    }
}
