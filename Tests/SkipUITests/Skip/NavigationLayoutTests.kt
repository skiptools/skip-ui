// Copyright 2026 Skip
package skip.ui

import androidx.compose.foundation.layout.*
import androidx.compose.runtime.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.layout.onPlaced
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.layout.positionInParent
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import androidx.test.ext.junit.runners.AndroidJUnit4

@RunWith(AndroidJUnit4::class)
class NavigationLayoutTests {
    @get:Rule val rule = createComposeRule()

    @Test fun changingBarInsetsRemeasuresListWithoutRecomposingRows() {
        val expansion = mutableStateOf(EdgeInsets())
        val base = PaddingValues(start = 7.dp, top = 3.dp, end = 11.dp, bottom = 5.dp)
        val padding = ListScrollPadding(base, expansion)
        val state = LazyListState()
        var firstRowCompositions = 0
        rule.setContent {
            LazyColumn(Modifier.size(200.dp, 300.dp), state = state, contentPadding = padding) {
                items(30) { index ->
                    if (index == 0) SideEffect { firstRowCompositions++ }
                    Box(Modifier.size(40.dp))
                }
            }
        }
        rule.waitForIdle()
        val initial = firstRowCompositions
        assertTrue(initial > 0)
        for (extra in listOf(112, 93, 64, 112, 0)) {
            rule.runOnIdle { expansion.value = EdgeInsets(top = extra.toDouble(), bottom = extra / 2.0) }
            rule.runOnIdle {
                with(rule.density) {
                    assertEquals((3 + extra).dp.roundToPx(), state.layoutInfo.beforeContentPadding)
                    assertEquals((5 + extra / 2.0).dp.roundToPx(), state.layoutInfo.afterContentPadding)
                }
                assertEquals(initial, firstRowCompositions)
            }
        }
        assertEquals(11.dp, padding.calculateLeftPadding(LayoutDirection.Rtl))
        assertEquals(7.dp, padding.calculateRightPadding(LayoutDirection.Rtl))
    }

    // Exercise the same composition through resizes, tab-to-rail changes, IME overlap and RTL.
    @Test fun measuredBarsAndBodyAgreeOnEveryPass() {
        data class Case(val top: Int, val bottom: Int, val rail: Boolean, val rtl: Boolean, val ime: Int)
        val current = mutableStateOf(Case(0, 0, false, false, 0))
        var observed = Triple(-1, -1, -1)
        var barPosition = Offset.Zero
        var mounts = 0
        rule.setContent {
            val c = current.value
            CompositionLocalProvider(LocalLayoutDirection provides if (c.rtl) LayoutDirection.Rtl else LayoutDirection.Ltr) {
                NavigationLayout(Modifier.size(200.dp, 300.dp), WindowInsets(bottom = c.ime), rail = c.rail,
                    top = { if (c.top > 0) Box(Modifier.fillMaxWidth().height(c.top.dp)) },
                    navigation = {
                        if (c.bottom > 0) {
                            val size = if (c.rail) Modifier.width(c.bottom.dp).fillMaxHeight()
                                else Modifier.fillMaxWidth().height(c.bottom.dp)
                            Box(size.onPlaced { barPosition = it.positionInParent() })
                        }
                    }
                ) { top, bottom, leading ->
                    DisposableEffect(Unit) { mounts++; onDispose {} }
                    SideEffect { observed = Triple(top, bottom, leading) }
                    Box(Modifier.fillMaxSize())
                }
            }
        }
        with(rule.density) {
            for (rtl in listOf(false, true)) for (rail in listOf(false, true))
                for (top in listOf(0, 64, 112, 153)) for (bar in listOf(0, 56, 81))
                    for (ime in listOf(0, 23, 140)) {
                        val c = Case(top, bar, rail, rtl, ime)
                        rule.runOnIdle { current.value = c }
                        rule.runOnIdle {
                            val width = if (rail) bar.dp.roundToPx() else 0
                            val height = if (rail) 0 else (bar.dp.roundToPx() - ime).coerceAtLeast(0)
                            assertEquals(c.toString(), Triple(top.dp.roundToPx(), height, width), observed)
                            if (bar > 0) {
                                val x = if (rail && rtl) 200.dp.roundToPx() - width else 0
                                val y = if (rail) 0 else 300.dp.roundToPx() - height
                                assertEquals(c.toString(), Offset(x.toFloat(), y.toFloat()), barPosition)
                            }
                            assertEquals(1, mounts)
                        }
                    }
        }
    }

    @Test fun unchangedBarSizeSkipsContentOnRemeasure() {
        val size = mutableIntStateOf(200)
        var passes = 0
        rule.setContent {
            // Change only the incoming constraints. Reading size during composition
            // would also invalidate the caller and all its subcompositions.
            val resize = Modifier.layout { child, _ ->
                val px = size.intValue.dp.roundToPx()
                val body = child.measure(Constraints.fixed(px, px))
                layout(px, px) { body.place(0, 0) }
            }
            NavigationLayout(resize, WindowInsets(0), navigation = {
                Box(Modifier.height(60.dp).fillMaxWidth())
            }) { _, _, _ -> SideEffect { passes++ } }
        }
        val initial = rule.runOnIdle { passes }
        for (w in 201..215) rule.runOnIdle { size.intValue = w }
        rule.runOnIdle { assertEquals(initial, passes) }
    }

    @Test fun scrollObserverClampsAndNeverConsumes() {
        for (down in listOf(false, true)) for (edge in listOf(false, true)) {
            val state = ToolbarMinimization(down, edge, null) { 80f }
            fun drag(y: Float, available: Float = 0f) {
                assertEquals(Offset.Zero, state.onPostScroll(Offset(1f, y), Offset(0f, available), NestedScrollSource.UserInput))
            }
            val sign = if (down) -1f else 1f
            drag(0f)
            assertEquals(1f, state.visible.floatValue)
            drag(20f * sign)
            assertEquals(.75f, state.visible.floatValue)
            drag(200f * sign)
            assertTrue(state.hidden.value)
            drag(-40f * sign)
            assertEquals(if (down && edge) 0f else .5f, state.visible.floatValue)
            drag(-120f * sign, -sign)
            assertEquals(1f, state.visible.floatValue)
        }
    }
}
