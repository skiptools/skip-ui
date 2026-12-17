// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.activity.enableEdgeToEdge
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

    private fun install(behavior: ToolbarMinimizationBehavior?, status: Int = 0, banner: Int = 0, config: (View) -> View = { it }) {
        rule.runOnUiThread { rule.activity.enableEdgeToEdge() }
        lateinit var owner: android.view.View
        rule.setContent {
            owner = androidx.compose.ui.platform.LocalView.current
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
                            if (behavior != null) v = v.toolbarMinimizationBehavior(behavior, ToolbarPlacement.navigationBar)
                            v = v.toolbarVisibility(if (hide.value) Visibility.hidden else Visibility.automatic, ToolbarPlacement.navigationBar)
                            config(v)
                        }
                        stack.Compose(ctx)
                    }
                }
            }
        }
        rule.waitForIdle()
        if (status > 0) {
            rule.runOnIdle {
                // Dispatch directly to Compose so the decor cannot consume or replace the test inset.
                val mask = androidx.core.view.WindowInsetsCompat.Type.statusBars()
                val insets = androidx.core.view.WindowInsetsCompat.Builder().setInsets(mask, androidx.core.graphics.Insets.of(0, status, 0, 0)).setVisible(mask, true).build()
                androidx.core.view.ViewCompat.dispatchApplyWindowInsets(owner, insets)
            }
            rule.waitForIdle()
        }
    }
    private fun pixels(vararg ys: Int): kotlin.collections.List<Int> {
        val view = rule.activity.window.decorView
        val bmp = android.graphics.Bitmap.createBitmap(view.width, view.height, android.graphics.Bitmap.Config.ARGB_8888)
        rule.runOnIdle { view.draw(android.graphics.Canvas(bmp)) }
        val root = rule.onAllNodes(isRoot()).onFirst().fetchSemanticsNode()
        return ys.map { bmp.getPixel(root.size.width / 2, root.positionInWindow.y.toInt() + it) }
    }

    private fun drag(step: Float, count: Int) {
        rule.onAllNodesWithTag("reverse").onFirst().performTouchInput { down(center); repeat(count) { moveBy(Offset(0f, step)) }; advanceEventTime(200); up() }
        rule.waitForIdle()
    }

    @Test fun nestedHeadersStayAboveRowsAndPushOffBelowLocalInset() {
        fun section(tag: String, count: Int) = Section(header = ComposeView { ctx ->
            Box(ctx.modifier.fillMaxWidth().height(24.dp).testTag(tag).background(androidx.compose.ui.graphics.Color.Green))
        }) {
            ComposeBuilder { row ->
                repeat(count) { Color.red.frame(height = 48.0).listRowBackground(Color.red).Compose(row) }
                ComposeResult.ok
            }
        }
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                PresentationRoot(context = ComposeContext()) { ctx ->
                    NavigationStack {
                        ComposeView { c ->
                            bar = EnvironmentValues.shared._floatingTopBar
                            Column(c.modifier.fillMaxSize()) {
                                Spacer(Modifier.height(80.dp))
                                List {
                                    Section(isExpanded = Binding.constant(true), header = { Text(verbatim = "Group") }, content = {
                                        ComposeBuilder { group ->
                                            section("first", 3).Compose(group)
                                            section("second", 60).Compose(group)
                                            ComposeResult.ok
                                        }
                                    })
                                }.listStyle(ListStyle.plain).safeAreaInset(edge = VerticalEdge.top, spacing = 0.0) {
                                    ComposeView { filter -> Box(filter.modifier.fillMaxWidth().height(80.dp).testTag("filter")) }
                                }.Compose(c.content())
                            }
                        }.navigationTitle("Title")
                            .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_)
                            .toolbarMinimizationBehavior(ToolbarMinimizationBehavior.onScrollDown, ToolbarPlacement.navigationBar)
                    }.Compose(ctx)
                }
            }
        }
        fun bounds(tag: String) = rule.onNodeWithTag(tag, useUnmergedTree = true).fetchSemanticsNode().boundsInRoot
        val list = rule.onNode(hasScrollToIndexAction())
        // Keep the enclosing header in the viewport while the first row
        // moves under the nested header. Compose still draws the parent last.
        list.performScrollToIndex(1)
        list.performSemanticsAction(androidx.compose.ui.semantics.SemanticsActions.ScrollBy) { it(0f, 34f) }
        rule.waitForIdle()
        for (fraction in listOf(1f, 0f)) {
            rule.runOnIdle { bar!!.minimizer!!.visible.floatValue = fraction }
            val top = bounds("filter").bottom
            val first = bounds("first")
            assertEquals(top + 8f, first.top, 1f)
            assertEquals(android.graphics.Color.GREEN, pixels(first.center.y.toInt()).single())
        }
        // Move the next section halfway into the pinned header's 40 px slot.
        val edge = bounds("filter").bottom
        val distance = bounds("second").top - 8f - edge - 20f
        list.performSemanticsAction(androidx.compose.ui.semantics.SemanticsActions.ScrollBy) { it(0f, distance) }
        rule.waitForIdle()
        assertEquals(edge + 28f, bounds("second").top, 1f)
        // The outgoing header may be clipped at the top of the viewport.
        assertEquals(bounds("second").top - 16f, bounds("first").bottom, 1f)
    }

    @Test fun statusStripMatchesCollapsedBar() {
        install(ToolbarMinimizationBehavior.onScrollUp, status = 24)
        drag(-20f, 15)
        assertEquals(1, pixels(4, 12, 20, 28, 34).distinct().size)
    }

    @Test fun underlayReachesStatusStripWithOnlyTitleShowing() {
        install(ToolbarMinimizationBehavior.onScrollUp, status = 24) {
            it.toolbarBackground(Color.green, ToolbarPlacement.navigationBar)
                .toolbarBackgroundVisibility(Visibility.visible, ToolbarPlacement.navigationBar)
        }
        drag(-20f, 15)
        val expected = pixels(34).single()
        assertEquals(listOf(expected), pixels(4, 12, 20, 28, 34).distinct())
        drag(10f, 45)
        assertEquals(listOf(expected), pixels(4, 12, 20).distinct())
    }

    @Test fun explicitVisibilityPreservesItemsAndAnimatesEntireBar() {
        checkVisibility(ToolbarMinimizationBehavior.onScrollUp)
    }

    @Test fun hideMinimizedBar() = checkVisibility(ToolbarMinimizationBehavior.onScrollDown) {
        drag(-20f, 15)
    }

    @Test fun hideMinimizedBarWithCollapsedTitle() = checkVisibility(ToolbarMinimizationBehavior.onScrollUp) {
        drag(-20f, 25)
        drag(10f, 8)
    }

    @Test fun hideMinimizedBarWithExpandedTitle() = checkVisibility(ToolbarMinimizationBehavior.onScrollUp) {
        drag(-20f, 15)
        drag(10f, 45)
    }

    @Test fun explicitVisibilityWithoutMinimization() = checkVisibility(null)

    private fun checkVisibility(behavior: ToolbarMinimizationBehavior?, minimize: (() -> Unit)? = null) {
        install(behavior) { it.animation(Animation.linear(duration = 0.2), hide.value) }
        minimize?.invoke()
        val header = checkNotNull(bar)
        assertEquals(if (minimize == null) 1f else 0f, header.controlFraction, .01f)
        val height = header.heightPx.value + (header.minimizer?.reverseTitle?.removed(header) ?: 0f)
        // Even a hidden bar leaves the device's status inset intact.
        val status = rule.runOnIdle {
            val insets = androidx.core.view.ViewCompat.getRootWindowInsets(rule.activity.window.decorView)
            insets?.getInsets(androidx.core.view.WindowInsetsCompat.Type.systemBars() or androidx.core.view.WindowInsetsCompat.Type.displayCutout())?.top?.toFloat() ?: 0f
        }
        assertTrue(height > status)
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
            assertEquals(if (hidden) status else height, bodyTop, .5f)
            if (hidden) assertEquals(height, bar!!.displacement(underlay = false), .5f)
            else assertEquals(1f, bar!!.controlFraction, .01f)
        }
    }

    @Test fun hiddenBarLeavesBannerInteractive() = banner(ToolbarMinimizationBehavior.onScrollDown)
    @Test fun minimizedControlsLeaveBannerInteractive() = banner(ToolbarMinimizationBehavior.onScrollUp)

    private fun banner(behavior: ToolbarMinimizationBehavior) {
        install(behavior, banner = 100)
        val bannerTop = rule.onNodeWithTag("banner").fetchSemanticsNode().positionInRoot.y
        val edit = rule.onNodeWithTag("edit", useUnmergedTree = true).fetchSemanticsNode().boundsInRoot
        drag(-20f, 15)
        if (behavior == ToolbarMinimizationBehavior.onScrollUp) drag(10f, 45)
        assertEquals(0f, bar!!.visibleFraction, .01f)
        assertEquals(listOf(android.graphics.Color.BLUE), pixels(bannerTop.toInt() + 10, bannerTop.toInt() + 50, bannerTop.toInt() + 90).distinct())
        val shift = bar!!.displacement(underlay = false)
        for (y in listOf(edit.center.y - shift, bannerTop + 50f, bannerTop + 90f)) {
            rule.onAllNodes(isRoot()).onFirst().performTouchInput { click(Offset(edit.center.x, y)) }
            rule.waitForIdle()
        }
        assertEquals(3, bannerClicks)
        assertEquals(0, editClicks)
    }
}
