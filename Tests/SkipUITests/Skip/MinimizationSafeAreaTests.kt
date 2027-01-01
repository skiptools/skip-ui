// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.LocalOverscrollFactory
import androidx.compose.foundation.background
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.*
import androidx.compose.ui.test.*
import androidx.compose.ui.layout.*
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.activity.ComponentActivity
import androidx.activity.enableEdgeToEdge
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.compose.ui.unit.*
import androidx.compose.ui.unit.LayoutDirection
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class MinimizationSafeAreaTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()
    private val top = Edge.Set.top
    private val bottom = Edge.Set.bottom
    private val all = Edge.Set.all
    private val none = Edge.Set.of()
    private val frames = mutableMapOf<String, Rect>()
    private val insets = mutableMapOf<String, Pair<Double, Double>>()
    private val mounts = mutableMapOf<String, Int>()
    private var observedTop = -1.0
    private var bar: FloatingBar? = null

    private fun marker(name: String) = ComposeView { ctx ->
        DisposableEffect(Unit) { mounts[name] = (mounts[name] ?: 0) + 1; onDispose {} }
        Box(ctx.modifier.fillMaxSize().onGloballyPositioned {
            val p = it.positionInRoot()
            frames[name] = Rect(p.x, p.y, p.x + it.size.width, p.y + it.size.height)
        }) {
            GeometryReader { g ->
                insets[name] = g.safeAreaInsets.top to g.safeAreaInsets.bottom
                EmptyView()
            }.Compose(ctx.content())
        }
    }

    private fun install(adjustment: ToolbarMinimizationSafeAreaAdjustment, tabs: Boolean = false) {
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                PresentationRoot(context = ComposeContext()) { ctx ->
                    val stack = NavigationStack {
                        ComposeView { c ->
                            bar = EnvironmentValues.shared._floatingTopBar
                            Box(c.modifier.fillMaxSize()) {
                                marker("root").onGeometryChangeErased(of = { it.safeAreaInsets.top },
                                    action = { value: Double -> observedTop = value }).Compose(c.content())
                                marker("ignore").ignoresSafeArea(edges = top).Compose(c.content())
                                marker("twice").ignoresSafeArea(edges = top).ignoresSafeArea(edges = top).Compose(c.content())
                                marker("gap").ignoresSafeArea(edges = top).padding(top, 16.0).Compose(c.content())
                                marker("pad").padding(top, 16.0).Compose(c.content())
                                marker("safePad").safeAreaPadding(top, 24.0).Compose(c.content())
                                marker("inset").ignoresSafeArea(edges = top).safeAreaPadding(top, 24.0).Compose(c.content())
                                marker("both").ignoresSafeArea(edges = Edge.Set.vertical).Compose(c.content())
                                marker("bottomGap").ignoresSafeArea(edges = bottom).padding(bottom, 16.0).Compose(c.content())
                            }
                        }.navigationTitle("Title")
                            .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_)
                            .toolbarMinimizationBehavior(ToolbarMinimizationBehavior.onScrollDown, ToolbarPlacement.navigationBar)
                            .toolbarMinimizationSafeAreaAdjustment(adjustment, ToolbarPlacement.navigationBar)
                    }
                    if (tabs) TabView { stack.tabItem { Text(verbatim = "Tab") } }.Compose(ctx)
                    else stack.Compose(ctx)
                }
            }
        }
        rule.waitForIdle()
    }

    @Test fun automatic() = sweep(ToolbarMinimizationSafeAreaAdjustment.automatic)
    @Test fun enabled() = sweep(ToolbarMinimizationSafeAreaAdjustment.enabled)
    @Test fun disabled() = sweep(ToolbarMinimizationSafeAreaAdjustment.disabled)
    @Test fun insideTab() = sweep(ToolbarMinimizationSafeAreaAdjustment.enabled, true)

    // Native iOS 27.1 reference: root 82 -> 24, gap 98 -> 40, safePad 106 -> 48,
    // ignore/both/inset 0 -> 0. Disabled keeps all positions. Use measured Android heights.
    private fun sweep(adjustment: ToolbarMinimizationSafeAreaAdjustment, tabs: Boolean = false) {
        install(adjustment, tabs)
        val initial = frames.getValue("root")
        val full = bar!!.spacePx.value.toInt()
        assertTrue(full > 0)
        val errors = mutableSetOf<String>()
        for (slide in (0..full) + (full downTo 0 step 3) + listOf(0,full,0)) {
            rule.runOnIdle { bar!!.minimizer!!.visible.floatValue = 1f - slide.toFloat()/full }
            rule.runOnIdle {
                val y = initial.top - if (adjustment == ToolbarMinimizationSafeAreaAdjustment.disabled) 0 else slide
                fun check(name: String, expected: Float, actual: Float) {
                    if (kotlin.math.abs(expected - actual) > .51f && errors.none { it.startsWith("$name at ") })
                        errors.add("$name at slide $slide expected $expected got $actual")
                }
                for ((name,offset) in mapOf("root" to 0, "gap" to 16, "pad" to 16, "safePad" to 24, "bottomGap" to 0)) {
                    check(name, y + offset, frames.getValue(name).top)
                    check("$name inset", if (offset == 16) 0f else y + offset, insets.getValue(name).first.toFloat())
                }
                for (name in listOf("ignore", "twice", "inset", "both")) {
                    check(name, 0f, frames.getValue(name).top)
                    check("$name inset", 0f, insets.getValue(name).first.toFloat())
                }
                check("geometry action", y, observedTop.toFloat())
                check("bottom gap", initial.bottom - 16, frames.getValue("bottomGap").bottom)
                check("bottom gap inset", 0f, insets.getValue("bottomGap").second.toFloat())
                check("unchanged bottom", initial.bottom, frames.getValue("root").bottom)
                if (tabs) assertTrue(frames.getValue("both").bottom > initial.bottom)
            }
        }
        assertTrue(errors.toString(), errors.isEmpty())
        assertTrue(mounts.toString(), mounts.values.all { it == 1 })
    }

    @Test fun movingEdgeWithStatusBarAndSheetOrigin() {
        // The synthetic sheet bounds are in window coordinates, so start the root at (0, 0).
        rule.runOnUiThread { rule.activity.enableEdgeToEdge() }
        val progress = mutableFloatStateOf(1f)
        val minimizer = ToolbarMinimization(true, false) { 64f }
        val floating = FloatingBar(progress, mutableStateOf(64f), minimizer, true)
        val window = Rect(0f, 40f, 300f, 440f)
        val system = window.copy(top = 64f, bottom = 420f)
        val area = SafeArea(window, system, Edge.Set.vertical)
            .insettingBars(Edge.Set.vertical, top = 88f, floatingTop = true)
        floating.safeTopPx.value = area.safeBoundsPx.top
        val edges = mutableMapOf<String, Edge.Set>()
        val expansion = mutableMapOf<String, Int>()
        val passes = mutableMapOf<String, Int>()
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                EnvironmentValues.shared.setValues({
                    it.set_safeArea(area)
                    it.set_floatingTopBar(floating)
                    ComposeResult.ok
                }) {
                    Box(Modifier.padding(top = 40.dp).size(300.dp,400.dp)
                        .floatingBarTopPadding(floating, 88f).padding(bottom = 20.dp)) {
                        for (name in listOf("ignore","scroll","check","gap")) {
                            val gap = if (name == "gap") 1.dp else 0.dp
                            IgnoresSafeAreaLayout(
                                expandInto = if (name == "ignore" || name == "gap") top else none,
                                checkEdges = top, scrollInto = if (name == "scroll") top else none,
                                modifier = Modifier.fillMaxSize().padding(top = gap)
                            ) { distance, adjacent ->
                                SideEffect {
                                    edges[name] = adjacent
                                    expansion[name] = distance.top
                                    passes[name] = 1 + (passes[name] ?: 0)
                                }
                                Box(Modifier.fillMaxSize().onGloballyPositioned { frames[name] = it.boundsInRoot() })
                            }
                        }
                    }
                }
            }
        }
        val before = rule.runOnIdle { passes.toMap() }
        for (step in (0..128) + (128 downTo 0 step 5)) {
            rule.runOnIdle { minimizer.visible.floatValue = 1f - step / 128f }
            rule.runOnIdle {
                val label = "slide=${step/2f}"
                assertEquals(label, 40f, frames.getValue("ignore").top, 0f)
                assertEquals(label, 64f, frames.getValue("scroll").top, 0f)
                assertEquals(label, frames.getValue("check").top + 1, frames.getValue("gap").top, 0f)
                assertEquals(label, none, edges["gap"])
                assertEquals(label, top, edges["check"])
                assertEquals(label, 88, expansion["ignore"])
                assertEquals(label, 64, expansion["scroll"])
                assertEquals(label, 0, expansion["gap"])
                assertEquals(label, before, passes)
            }
        }
    }

    @Test fun listBelowBanner() = bannerMotion(true)
    @Test fun scrollViewBelowBanner() = bannerMotion(false)
    @Test fun minimizingLargeTitleSkipsVisibleListRows() = bannerMotion(true, large = true)

    private fun bannerMotion(list: Boolean, large: Boolean = false) {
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
                            val content = if (list) {
                                List(indexRange = 0..59, indexedContent = { i ->
                                    if (i == 0) firstRowBuilds++
                                    Text(verbatim = "Row $i").frame(height = 48.0)
                                }).listStyle(ListStyle.plain)
                            } else ScrollView {
                                VStack(spacing = 0.0) { ComposeBuilder { c ->
                                    for (i in 0..59) Text(verbatim = "Row $i").frame(height = 48.0).Compose(c)
                                    ComposeResult.ok
                                } }
                            }
                            ComposeView { c ->
                                bar = EnvironmentValues.shared._floatingTopBar
                                content.Compose(c)
                            }.accessibilityIdentifier("motion").navigationTitle("One")
                                .navigationBarTitleDisplayMode(if (large) NavigationBarItem.TitleDisplayMode.large else NavigationBarItem.TitleDisplayMode.inline_)
                                .toolbarMinimizationBehavior(ToolbarMinimizationBehavior.onScrollDown, ToolbarPlacement.navigationBar)
                        }.composeModifier { it.nestedScroll(probe) }.Compose(ctx)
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
        if (large) {
            assertTrue(initial > bar!!.heightPx.value)
            assertTrue(builds > 0)
            assertEquals(builds, firstRowBuilds)
        } else {
            assertTrue(consumed < 0)
            assertTrue(bar!!.slidePx > 0)
        }
    }

    @Test fun reverseScrollRestoresLargeTitleWithoutInlineControls() = reverseScroll(false)
    @Test fun reverseScrollCanRetainControlSpace() = reverseScroll(true)

    @Test fun reverseScrollBelowStatusBar() = reverseScroll(false, status = 24)
    @Test fun reverseScrollSettlesFromPartlyHidden() = reverseScroll(false, short = true)
    @Test fun reverseScrollView() = reverseScroll(false, scroll = true)

    private fun reverseScroll(reserve: Boolean, status: Int = 0, short: Boolean = false, scroll: Boolean = false) {
        var mounts = 0
        lateinit var owner: android.view.View
        rule.setContent {
            owner = androidx.compose.ui.platform.LocalView.current
            // Holding the pointer past the edge keeps Android's stretch effect
            // drawing while the test waits for idle between motion samples.
            CompositionLocalProvider(LocalDensity provides Density(1f), LocalOverscrollFactory provides null) {
                PresentationRoot(context = ComposeContext()) { ctx ->
                    NavigationStack {
                        ComposeView { c ->
                            bar = EnvironmentValues.shared._floatingTopBar
                            Box(c.modifier.fillMaxSize()) {
                                marker("body").Compose(c.content())
                                val rows = if (scroll) ScrollView {
                                    VStack(spacing = 0.0) { ComposeBuilder { d ->
                                        for (i in 0..59) Text(verbatim = "Row $i").frame(height = 48.0).Compose(d)
                                        ComposeResult.ok
                                    } }
                                } else List(indexRange = 0..59, indexedContent = { i ->
                                    Text(verbatim = "Row $i").frame(height = 48.0)
                                }).listStyle(ListStyle.plain)
                                rows.accessibilityIdentifier("reverse").Compose(c.content())
                            }
                        }.navigationTitle("Messages")
                            .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.large)
                            .toolbar { ToolbarItem(ToolbarItemPlacement.topBarTrailing) {
                                ComposeView { d ->
                                    remember { ++mounts }
                                    Text(verbatim = "Edit").Compose(d)
                                }
                            } }
                            .toolbarMinimizationBehavior(ToolbarMinimizationBehavior.onScrollUp, ToolbarPlacement.navigationBar)
                            .toolbarMinimizationSafeAreaAdjustment(if (reserve) ToolbarMinimizationSafeAreaAdjustment.disabled else ToolbarMinimizationSafeAreaAdjustment.automatic, ToolbarPlacement.navigationBar)
                    }.Compose(ctx)
                }
            }
        }
        rule.waitForIdle()
        if (status > 0) {
            rule.runOnIdle {
                // Dispatch directly to Compose so the decor cannot consume or replace the test inset.
                val mask = WindowInsetsCompat.Type.statusBars()
                ViewCompat.dispatchApplyWindowInsets(owner,
                    WindowInsetsCompat.Builder().setInsets(mask, Insets.of(0, status, 0, 0)).setVisible(mask, true).build())
            }
            rule.waitForIdle()
        }
        val initialMounts = mounts
        val target = rule.onAllNodesWithTag("reverse").onFirst()
        val height = frames.getValue("body").top
        val first = rule.onNodeWithText("Row 0", useUnmergedTree = true).fetchSemanticsNode().positionInRoot.y
        rule.onNodeWithText("Edit").assertIsDisplayed()
        fun row() = rule.onNodeWithText("Row 3", useUnmergedTree = true).fetchSemanticsNode().positionInRoot.y
        fun drag(step: Float, count: Int) {
            target.performTouchInput { down(center) }
            var previous = row()
            fun checkStep(limit: Float) {
                val current = row()
                assertTrue("row moved from $previous to $current", kotlin.math.abs(current - previous) <= limit + 1f)
                previous = current
            }
            repeat(count) {
                target.performTouchInput { moveBy(Offset(0f, step)) }
                rule.waitForIdle()
                checkStep(kotlin.math.abs(step))
            }
            rule.mainClock.autoAdvance = false
            target.performTouchInput { advanceEventTime(200); up() }
            repeat(20) {
                rule.mainClock.advanceTimeByFrame()
                checkStep(20f)
            }
            rule.mainClock.autoAdvance = true
            rule.waitForIdle()
        }
        drag(-20f, if (short) 6 else 10)
        val inline = frames.getValue("body").top
        assertTrue(inline in 1f..(height - 1f))
        // The device can supply its own status bar when we don't inject one.
        val reclaimed = if (reserve) 0f else bar!!.spacePx.value
        if (status > 0) assertEquals(inline - status, reclaimed, 1f)
        drag(10f, if (short) 14 else 25)
        rule.onAllNodesWithText("Messages").onFirst().assertIsDisplayed()
        rule.onNodeWithText("Edit").assertDoesNotExist()
        assertEquals(height - reclaimed, frames.getValue("body").top, 1f)
        assertEquals(first - reclaimed, rule.onNodeWithText("Row 0", useUnmergedTree = true).fetchSemanticsNode().positionInRoot.y, 1f)
        drag(-10f, 20)
        rule.onNodeWithText("Edit").assertIsDisplayed()
        assertTrue(initialMounts > 0)
        assertEquals(initialMounts, mounts)
    }
}
