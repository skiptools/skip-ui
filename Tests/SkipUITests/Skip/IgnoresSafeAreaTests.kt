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
            val p = it.positionInRoot()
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
        val area = SafeArea(presentation, safe, none, under)
        var measured = Rect.Zero
        var reported = IntRect.Zero
        var inner = Rect.Zero
        var innerScroll = Rect.Zero
        var adjacent = none
        rule.setContent {
            val direction = if (rtl.value) LayoutDirection.Rtl else LayoutDirection.Ltr
            CompositionLocalProvider(LocalDensity provides Density(1f), LocalLayoutDirection provides direction) {
                EnvironmentValues.shared.setValues({ it.set_layoutImplementationVersion(3); it.set_safeArea(area); ComposeResult.ok }) {
                    val edges = Edge.Set(rawValue = mask.intValue)
                    val gap = if (detached.value) 3.dp else 0.dp
                    Box(Modifier.size(300.dp,400.dp).absolutePadding(13.dp,88.dp,21.dp,50.dp).padding(gap)) {
                        IgnoresSafeAreaLayout(
                            expandInto = if (scroll.value) none else edges, checkEdges = all,
                            scrollInto = if (scroll.value) edges else none,
                            modifier = Modifier.fillMaxSize().logLayoutModifier("ISAL.matrix")
                        ) { expansion, observed ->
                            reported = expansion
                            adjacent = observed
                            inner = EnvironmentValues.shared._safeArea!!.safeBoundsPx
                            innerScroll = EnvironmentValues.shared._safeArea!!.scrollableBoundsPx
                            Box(Modifier.fillMaxSize().onGloballyPositioned { measured = it.boundsInRoot() })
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
