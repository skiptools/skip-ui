// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.compose.foundation.layout.*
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
class IgnoresSafeAreaTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()
    private val top = Edge.Set.top
    private val bottom = Edge.Set.bottom
    private val all = Edge.Set.all
    private val none = Edge.Set.of()
    private val frames = mutableMapOf<String, Rect>()
    private val insets = mutableMapOf<String, Pair<Double, Double>>()
    private val mounts = mutableMapOf<String, Int>()
    private fun marker(name: String) = ComposeView { ctx ->
        DisposableEffect(Unit) { mounts[name] = (mounts[name] ?: 0) + 1; onDispose {} }
        Box(ctx.modifier.fillMaxSize().onGloballyPositioned {
            val p = it.positionInWindow()
            frames[name] = Rect(p.x, p.y, p.x + it.size.width, p.y + it.size.height)
        }) {
            GeometryReader { g ->
                insets[name] = g.safeAreaInsets.top to g.safeAreaInsets.bottom
                EmptyView()
            }.Compose(ctx.content())
        }
    }

    // Give ISAL a known window, nonzero physical insets on all sides and a
    // separate scroll boundary. Change masks without replacing the composition.
    @Test fun allEdgeMasksInBothDirections() {
        val mask = mutableIntStateOf(0)
        val rtl = mutableStateOf(false)
        val detached = mutableStateOf(false)
        val scroll = mutableStateOf(false)
        val presentation = Rect(0f, 0f, 300f, 400f)
        val safe = Rect(13f, 88f, 279f, 350f)
        val under = Rect(7f, 24f, 285f, 380f)
        // SafeArea uses window coordinates. The Compose root may start below the status bar.
        var origin by mutableStateOf(Offset.Zero)
        var measured = Rect.Zero
        var reported = IntRect.Zero
        var inner = Rect.Zero
        var innerScroll = Rect.Zero
        var adjacent = none
        rule.setContent {
            val direction = if (rtl.value) LayoutDirection.Rtl else LayoutDirection.Ltr
            CompositionLocalProvider(LocalDensity provides Density(1f), LocalLayoutDirection provides direction) {
                val area = SafeArea(presentation.translate(origin), safe.translate(origin), none, under.translate(origin))
                EnvironmentValues.shared.setValues({ it.set_layoutImplementationVersion(3); it.set_safeArea(area); ComposeResult.ok }) {
                    val edges = Edge.Set(rawValue = mask.intValue)
                    val gap = if (detached.value) 3.dp else 0.dp
                    Box(Modifier.size(300.dp,400.dp).onGloballyPositioned {
                        origin = it.positionInWindow()
                    }.absolutePadding(13.dp,88.dp,21.dp,50.dp).padding(gap)) {
                        IgnoresSafeAreaLayout(
                            expandInto = if (scroll.value) none else edges, checkEdges = all,
                            scrollInto = if (scroll.value) edges else none,
                            modifier = Modifier.fillMaxSize().logLayoutModifier("ISAL.matrix")
                        ) { expansion, observed ->
                            reported = expansion
                            adjacent = observed
                            inner = EnvironmentValues.shared._safeArea!!.safeBoundsPx.translate(-origin)
                            innerScroll = EnvironmentValues.shared._safeArea!!.scrollableBoundsPx.translate(-origin)
                            Box(Modifier.fillMaxSize().onGloballyPositioned { measured = it.boundsInWindow().translate(-origin) })
                        }
                    }
                }
            }
        }
        for (reverse in listOf(false,true)) for (gap in listOf(0,3,0))
            for (scrollOnly in listOf(false,true)) for (bits in 0..15) {
                rule.runOnIdle {
                    rtl.value = reverse
                    detached.value = gap != 0
                    mask.intValue = bits
                    scroll.value = scrollOnly
                }
                rule.runOnIdle {
                    val edges = if (gap == 0) Edge.Set(rawValue = bits) else none
                    val dest = if (scrollOnly) under else presentation
                    val expected = Rect(
                        if (edges.contains(if (reverse) Edge.Set.trailing else Edge.Set.leading)) dest.left else safe.left,
                        if (edges.contains(top)) dest.top else safe.top,
                        if (edges.contains(if (reverse) Edge.Set.leading else Edge.Set.trailing)) dest.right else safe.right,
                        if (edges.contains(bottom)) dest.bottom else safe.bottom)
                    val label = "rtl=$reverse gap=$gap scroll=$scrollOnly mask=$bits"
                    assertEquals(label, if (gap == 0) all else none, adjacent)
                    assertEquals(label, expected, inner)
                    assertEquals(label, Rect(minOf(under.left, expected.left), minOf(under.top, expected.top),
                        maxOf(under.right, expected.right), maxOf(under.bottom, expected.bottom)), innerScroll)
                    assertEquals(label, expected.deflate(gap.toFloat()), measured)
                    assertEquals(label, IntRect((safe.left-expected.left).toInt(), (safe.top-expected.top).toInt(),
                        (expected.right-safe.right).toInt(), (expected.bottom-safe.bottom).toInt()), reported)
                }
            }
    }

    // #604. A tab pushed below a banner no longer owns the status bar. Exercise
    // the transition in both directions to catch remembered adjacency.
    @Test fun bannerAboveTabbedStack() {
        org.junit.Assume.assumeTrue(android.os.Build.FINGERPRINT.contains("robolectric"))
        val banner = mutableIntStateOf(60)
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                PresentationRoot(context = ComposeContext()) { ctx ->
                    Column(Modifier.fillMaxSize()) {
                        Box(Modifier.fillMaxWidth().height(banner.intValue.dp)
                            .onGloballyPositioned { frames["banner"] = it.boundsInRoot() })
                        TabView {
                            NavigationStack {
                                marker("content").navigationTitle("One")
                                    .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_)
                            }.composeModifier { it.logLayoutModifier("ISAL.stack") }.tabItem { Text(verbatim = "One") }
                        }.composeModifier { it.logLayoutModifier("ISAL.tabs") }.layoutImplementationVersion(3).Compose(ctx)
                    }
                }
            }
        }
        rule.waitForIdle()
        rule.mainClock.autoAdvance = false
        for (height in (56 downTo 4 step 4) + (8..60 step 4)) {
            banner.intValue = height
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
            rule.mainClock.advanceTimeByFrame()
            rule.runOnIdle {
                assertEquals(height + 64f, frames.getValue("content").top, .5f)
                assertEquals(64.0, insets.getValue("content").first, .5)
            }
        }
        rule.mainClock.autoAdvance = true
        for (status in listOf(24, 48, 0, 32)) {
            rule.runOnIdle {
                val mask = WindowInsetsCompat.Type.statusBars()
                val insets = WindowInsetsCompat.Builder().setInsets(mask, Insets.of(0,status,0,0))
                    .setVisible(mask, status > 0).build()
                ViewCompat.dispatchApplyWindowInsets(rule.activity.window.decorView, insets)
            }
            for (height in listOf(60, 1, 0, 40)) {
                rule.runOnIdle { banner.intValue = height }
                rule.runOnIdle {
                    val expected = status + height + 64f
                    assertEquals("status=$status banner=$height", expected, frames.getValue("content").top, .5f)
                    assertEquals(if (height > 0) 64f else expected, insets.getValue("content").first.toFloat(), .5f)
                    if (height > 0) assertEquals(status.toFloat(), frames.getValue("banner").top, .5f)
                }
            }
        }
    }

    @Test fun bannerBelowTabsMovesSafeEdgeAndPreservesListAdjacency() {
        val banner = mutableIntStateOf(60)
        val recorder = BottomAdjacencyRecorder()
        var area: SafeArea? = null
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                PresentationRoot(context = ComposeContext()) { ctx ->
                    Column(Modifier.fillMaxSize()) {
                        Box(Modifier.weight(1f)) {
                            TabView {
                                NavigationStack {
                                    ComposeView { c ->
                                        area = EnvironmentValues.shared._safeArea
                                        Box(c.modifier.fillMaxSize()) {
                                            marker("body").Compose(c.content())
                                            marker("full").ignoresSafeArea(edges = bottom).Compose(c.content())
                                            BottomAdjacencyRecordingList(recorder).Compose(c.content())
                                        }
                                    }.navigationTitle("One")
                                }.tabItem { Text(verbatim = "Tab") }
                            }.layoutImplementationVersion(3).Compose(ctx)
                        }
                        Box(Modifier.fillMaxWidth().height(banner.intValue.dp))
                    }
                }
            }
        }
        rule.waitForIdle()
        val initialInset = insets.getValue("body").second
        val initialHeight = frames.getValue("full").bottom + 60
        rule.mainClock.autoAdvance = false
        for (height in (56 downTo 0 step 4) + (4..60 step 4)) {
            banner.intValue = height
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
            rule.mainClock.advanceTimeByFrame()
            rule.runOnIdle {
                assertEquals("banner $height", true, recorder.isAdjacent)
                assertEquals(initialInset, insets.getValue("body").second, .5)
                assertEquals(initialHeight - height, frames.getValue("full").bottom, .5f)
            }
        }
        rule.mainClock.autoAdvance = true
        for (height in listOf(60, 0, 35)) {
            rule.runOnIdle { banner.intValue = height }
            rule.runOnIdle {
                val body = frames.getValue("body")
                val full = frames.getValue("full")
                assertEquals(body.bottom, area!!.safeBoundsPx.bottom, .5f)
                assertEquals(area!!.presentationBoundsPx.bottom, full.bottom, .5f)
                assertEquals(full.bottom - body.bottom, insets.getValue("body").second.toFloat(), .5f)
                assertEquals(true, recorder.isAdjacent)
                assertEquals(height == 0, area!!.rootRelativeEdges.contains(bottom))
            }
        }
    }

    @Test fun keyboardAboveBottomBannerKeepsListAdjacent() {
        val recorder = BottomAdjacencyRecorder()
        rule.setContent {
            PresentationRoot(context = ComposeContext()) { ctx ->
                Column(Modifier.fillMaxSize()) {
                    Box(Modifier.weight(1f)) {
                        TabView {
                            NavigationStack { BottomAdjacencyRecordingList(recorder).navigationTitle("T") }
                                .tabItem { Text(verbatim = "Tab") }
                        }.layoutImplementationVersion(3).Compose(ctx)
                    }
                    Box(Modifier.fillMaxWidth().height(30.dp))
                }
            }
        }
        for (height in listOf(0, 40, 80, 160, 80, 40, 0)) {
            rule.runOnIdle {
                val mask = WindowInsetsCompat.Type.ime()
                ViewCompat.dispatchApplyWindowInsets(rule.activity.window.decorView,
                    WindowInsetsCompat.Builder().setInsets(mask, Insets.of(0, 0, 0, height)).setVisible(mask, height > 0).build())
            }
            rule.runOnIdle { assertEquals("IME $height", true, recorder.isAdjacent) }
        }
    }

    private fun overdraw(background: Boolean) {
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                PresentationRoot(context = ComposeContext()) { ctx ->
                    Column(Modifier.fillMaxSize()) {
                        Box(Modifier.fillMaxWidth().height(60.dp).background(androidx.compose.ui.graphics.Color.Blue))
                        val v: View = NavigationStack {
                            val c: View = if (background) Color.clear.background(Color.red, ignoresSafeAreaEdges = Edge.Set.all) else Color.red.ignoresSafeArea()
                            c.navigationTitle("T").navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_)
                        }
                        v.layoutImplementationVersion(3).Compose(ctx)
                    }
                }
            }
        }
        rule.waitForIdle()
        val view = rule.activity.window.decorView
        val bmp = android.graphics.Bitmap.createBitmap(view.width, view.height, android.graphics.Bitmap.Config.ARGB_8888)
        rule.runOnIdle { view.draw(android.graphics.Canvas(bmp)) }
        val root = rule.onAllNodes(isRoot()).onFirst().fetchSemanticsNode()
        val oy = root.positionInWindow.y.toInt()
        assertEquals(android.graphics.Color.BLUE, bmp.getPixel(root.size.width / 2, oy + 30))
        assertNotEquals(android.graphics.Color.BLUE, bmp.getPixel(root.size.width / 2, oy + 180))
    }

    @Test fun ignoringSafeAreaStopsAtBanner() = overdraw(false)
    @Test fun backgroundStopsAtBanner() = overdraw(true)
}
