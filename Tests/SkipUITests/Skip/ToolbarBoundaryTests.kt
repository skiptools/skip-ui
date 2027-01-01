// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.*
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.unit.*
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ToolbarBoundaryTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()
    private var bodyTop = 0f
    private var bar: FloatingBar? = null
    private var mounts = 0
    private var editClicks = 0
    private var bannerClicks = 0
    private val hide = mutableStateOf(false)

    private fun install(status: Int = 0, banner: Int = 0, config: (View) -> View = { it }) {
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                PresentationRoot(context = ComposeContext()) { ctx ->
                    Column(Modifier.fillMaxSize()) {
                        if (banner > 0) Box(Modifier.fillMaxWidth().height(banner.dp).background(androidx.compose.ui.graphics.Color.Blue).testTag("banner").clickable { bannerClicks++ })
                        val stack: View = NavigationStack {
                            var v: View = ComposeView { c ->
                                bar = EnvironmentValues.shared._floatingTopBar
                                Box(c.modifier.fillMaxSize()) {
                                    Box(Modifier.fillMaxSize().onGloballyPositioned { bodyTop = it.positionInRoot().y })
                                    ScrollView { VStack(spacing = 0.0) { ComposeBuilder { d ->
                                        for (i in 0..59) Color.red.frame(height = 48.0).Compose(d); ComposeResult.ok } } }
                                        .accessibilityIdentifier("reverse").Compose(c.content())
                                }
                            }.navigationTitle("Messages")
                                .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.large)
                                .toolbar { ToolbarItem(ToolbarItemPlacement.topBarTrailing) { ComposeView { d ->
                                    remember { ++mounts }
                                    Box(Modifier.size(60.dp, 40.dp).testTag("edit").clickable { editClicks++ }) } } }
                            v = v.toolbarVisibility(if (hide.value) Visibility.hidden else Visibility.automatic, ToolbarPlacement.navigationBar)
                            config(v)
                        }
                        stack.layoutImplementationVersion(3).Compose(ctx)
                    }
                }
            }
        }
        rule.waitForIdle()
        if (status > 0) {
            rule.runOnIdle {
                val mask = androidx.core.view.WindowInsetsCompat.Type.statusBars()
                val insets = androidx.core.view.WindowInsetsCompat.Builder().setInsets(mask, androidx.core.graphics.Insets.of(0, status, 0, 0)).setVisible(mask, true).build()
                androidx.core.view.ViewCompat.dispatchApplyWindowInsets(rule.activity.window.decorView, insets)
            }
            rule.waitForIdle()
        }
    }
    @Test fun explicitVisibilityPreservesItemsAndAnimatesEntireBar() {
        install() { it.animation(Animation.linear(duration = 0.2), hide.value) }
        val header = checkNotNull(bar)
        val height = header.heightPx.value
        assertTrue(height > 0)
        assertEquals(1, mounts)
        for (hidden in listOf(true, false)) {
            rule.mainClock.autoAdvance = false
            rule.runOnUiThread { withAnimation(Animation.linear(duration = 0.2)) { hide.value = hidden } }
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
            var previous = bodyTop
            repeat(18) {
                rule.mainClock.advanceTimeByFrame()
                rule.runOnIdle {
                    assertTrue("jump from $previous to $bodyTop", kotlin.math.abs(bodyTop - previous) < height / 5)
                    assertEquals(1, mounts)
                    previous = bodyTop
                }
            }
            rule.mainClock.autoAdvance = true
            rule.waitForIdle()
            assertEquals(if (hidden) 0f else height, bodyTop, .5f)
        }
    }
}
