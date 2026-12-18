// Copyright 2026 Skip
package skip.ui

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.*
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.unit.Velocity
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.runBlocking
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ToolbarScrollTests {
    @get:Rule val rule = createComposeRule()

    @Test fun plainHeaderFollowsRestoredBar() {
        var bar: FloatingBar? = null
        rule.setContent {
            PresentationRoot(context = ComposeContext()) { ctx ->
                NavigationStack {
                    ComposeView { c ->
                        bar = EnvironmentValues.shared._floatingTopBar
                        List {
                            Section(header = Text(verbatim = "Pinned")) {
                                ComposeBuilder { row ->
                                    for (i in 0..59) Text(verbatim = "Row $i").frame(height = 48.0).Compose(row)
                                    ComposeResult.ok
                                }
                            }
                        }.listStyle(ListStyle.plain).accessibilityIdentifier("list").Compose(c)
                    }.navigationTitle("Title")
                        .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline_)
                        .toolbarMinimizationBehavior(ToolbarMinimizationBehavior.onScrollDown, ToolbarPlacement.navigationBar)
                }.Compose(ctx)
            }
        }
        fun headerY() = rule.onNodeWithText("Pinned", useUnmergedTree = true).fetchSemanticsNode().positionInRoot.y
        fun drag(dy: Float) {
            rule.onAllNodesWithTag("list").onFirst().performTouchInput {
                down(center); moveBy(Offset(0f, dy)); advanceEventTime(200); up()
            }
            rule.waitForIdle()
        }
        val shown = headerY()
        val height = bar!!.spacePx.value
        assertTrue(height > 0)
        drag(-4 * height)
        assertEquals(shown - height, headerY(), 1f)
        rule.runOnIdle { bar!!.minimizer!!.visible.floatValue = .5f }
        assertEquals(shown - height / 2, headerY(), 1f)
        drag(2 * height)
        assertEquals(shown, headerY(), 1f)
    }

    @Test fun onlyMovingChildControlsRestoration() {
        val toolbar = ToolbarMinimization(true, true) { 80f }
        val first = ScrollState(0)
        val second = ScrollState(0)
        rule.setContent {
            toolbar.ObserveScroll(false)
            Row(Modifier.nestedScroll(toolbar)) {
                for (state in listOf(first, second)) {
                    Box(toolbar.observe(Modifier.weight(1f).fillMaxHeight().testTag(if (state === first) "one" else "two"), state)
                        .verticalScroll(state)) { Spacer(Modifier.height(4000.dp)) }
                }
            }
        }
        fun drag(y: Float) {
            rule.onNodeWithTag("one").performTouchInput {
                down(center); moveBy(Offset(0f, y)); advanceEventTime(200); up()
            }
            rule.waitForIdle()
        }
        drag(-350f)
        assertTrue(first.canScrollBackward)
        assertFalse(second.canScrollBackward)
        assertTrue(toolbar.hidden.value)
        drag(140f)
        assertTrue(toolbar.hidden.value)
        drag(400f)
        assertEquals(1f, toolbar.visible.floatValue)
    }

    @Test fun reverseBarReturnsWhenContentShrinks() = removeContent(false)
    @Test fun reverseBarReturnsWhenScrollerDisappears() = removeContent(true)

    private fun removeContent(replace: Boolean) {
        val toolbar = ToolbarMinimization(false, false) { 80f }
        val state = ScrollState(0)
        var tall by mutableStateOf(true)
        rule.setContent {
            toolbar.ObserveScroll(false)
            if (replace && !tall) Spacer(Modifier.fillMaxSize())
            else Box(toolbar.observe(Modifier.nestedScroll(toolbar).testTag("body"), state).verticalScroll(state)) {
                Spacer(Modifier.fillMaxWidth().height(if (tall) 4000.dp else 40.dp))
            }
        }
        for (y in listOf(-350f, 200f)) {
            rule.onNodeWithTag("body").performTouchInput {
                down(center); moveBy(Offset(0f, y)); advanceEventTime(200); up()
            }
            rule.waitForIdle()
        }
        assertTrue(toolbar.hidden.value)
        rule.runOnIdle { tall = false }
        rule.waitForIdle()
        assertEquals(1f, toolbar.visible.floatValue)
    }

    @Test fun outerScrollTakesOverAndAnimatesRestoreAtTop() {
        val toolbar = ToolbarMinimization(true, true) { 80f }
        val outer = ScrollState(0)
        val inner = ScrollState(0)
        rule.setContent {
            toolbar.ObserveScroll(false)
            Column(toolbar.observe(Modifier.fillMaxSize().nestedScroll(toolbar), outer).verticalScroll(outer)) {
                Box(toolbar.observe(Modifier.fillMaxWidth().height(240.dp).testTag("nested"), inner)
                    .verticalScroll(inner)) { Spacer(Modifier.height(600.dp)) }
                Spacer(Modifier.height(4000.dp))
            }
        }
        fun drag(y: Float) {
            rule.onNodeWithTag("nested").performTouchInput {
                down(center); moveBy(Offset(0f, y)); advanceEventTime(200); up()
            }
            rule.waitForIdle()
        }
        rule.runOnIdle { inner.dispatchRawDelta(10000f) }
        drag(-135f)
        assertTrue(outer.canScrollBackward)
        assertTrue(toolbar.hidden.value)
        rule.runOnIdle { inner.dispatchRawDelta(-10000f) }
        drag(60f)
        assertTrue(outer.canScrollBackward)
        assertTrue(toolbar.hidden.value)
        rule.mainClock.autoAdvance = false
        rule.runOnIdle {
            outer.dispatchRawDelta(-10000f)
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
        }
        rule.mainClock.advanceTimeBy(80)
        assertTrue(toolbar.visible.floatValue in 0.01f..0.99f)
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(1f, toolbar.visible.floatValue)
    }

    @Test fun pullRefreshDoesNotCountAsContentMovement() {
        val toolbar = ToolbarMinimization(false, false) { 80f }
        val dispatcher = NestedScrollDispatcher()
        val pull = object : NestedScrollConnection {
            override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource) = available
        }
        val state = ScrollState(0)
        rule.setContent {
            toolbar.ObserveScroll(false)
            val parent = Modifier.nestedScroll(toolbar).nestedScroll(pull)
            Box(toolbar.observe(parent, state)
                .nestedScroll(object : NestedScrollConnection {}, dispatcher)
                .verticalScroll(state)) { Spacer(Modifier.height(4000.dp)) }
        }
        rule.runOnIdle {
            val delta = Offset(0f, 100f)
            dispatcher.dispatchPreScroll(delta, NestedScrollSource.UserInput)
            assertEquals(delta, dispatcher.dispatchPostScroll(Offset.Zero, delta, NestedScrollSource.UserInput))
            assertEquals(1f, toolbar.visible.floatValue)
        }
    }

    @Test fun scrollWithoutFlingSettlesAndNewMovementCancelsAnimation() {
        val toolbar = ToolbarMinimization(true, false) { 80f }
        val dispatcher = NestedScrollDispatcher()
        val state = ScrollState(200)
        rule.setContent {
            toolbar.ObserveScroll(false)
            Box(toolbar.observe(Modifier.nestedScroll(toolbar), state)
                .nestedScroll(object : NestedScrollConnection {}, dispatcher)
                .verticalScroll(state)) { Spacer(Modifier.height(4000.dp)) }
        }
        fun move(y: Float) = rule.runOnIdle {
            val delta = Offset(0f, y)
            dispatcher.dispatchPreScroll(delta, NestedScrollSource.SideEffect)
            dispatcher.dispatchPostScroll(delta, Offset.Zero, NestedScrollSource.SideEffect)
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
        }
        rule.mainClock.autoAdvance = false
        move(-50f)
        assertEquals(.375f, toolbar.visible.floatValue, .001f)
        rule.mainClock.advanceTimeBy(150)
        assertEquals(.375f, toolbar.visible.floatValue, .001f)
        rule.mainClock.advanceTimeBy(80)
        assertTrue("settling at ${toolbar.visible.floatValue}", toolbar.visible.floatValue in .01f..0.37f)
        move(60f)
        rule.mainClock.advanceTimeBy(350)
        assertEquals(1f, toolbar.visible.floatValue)
        move(-50f)
        rule.mainClock.advanceTimeBy(350)
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertTrue(toolbar.hidden.value)
    }

    @Test fun unregisteredChildAtTopRestoresBar() = unregisteredChild(0)
    @Test fun unregisteredChildAwayFromTopWaitsForRelease() = unregisteredChild(200)

    private fun unregisteredChild(parentOffset: Int) {
        val toolbar = ToolbarMinimization(true, true) { 80f }
        val parent = ScrollState(parentOffset)
        val dispatcher = NestedScrollDispatcher()
        rule.setContent {
            toolbar.ObserveScroll(false)
            Box(toolbar.observe(Modifier.nestedScroll(toolbar), parent).verticalScroll(parent)) {
                // A text editor dispatches scrolls without registering its own state.
                Spacer(Modifier.height(4000.dp).nestedScroll(object : NestedScrollConnection {}, dispatcher))
            }
        }
        rule.mainClock.autoAdvance = false
        rule.runOnIdle {
            dispatcher.dispatchPostScroll(Offset(0f, -50f), Offset.Zero, NestedScrollSource.UserInput)
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
        }
        rule.mainClock.advanceTimeBy(96)
        assertEquals(.375f, toolbar.visible.floatValue, .001f)
        rule.runOnIdle { runBlocking { dispatcher.dispatchPostFling(Velocity.Zero, Velocity.Zero) } }
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(if (parentOffset == 0) 1f else 0f, toolbar.visible.floatValue)
    }

    @Test fun delayedFlingDoesNotCancelExplicitShow() {
        val toolbar = ToolbarMinimization(true, false) { 80f }
        var hidden by mutableStateOf(true)
        rule.setContent { toolbar.ObserveScroll(hidden) }
        rule.runOnIdle {
            toolbar.onPostScroll(Offset(0f, -80f), Offset.Zero, NestedScrollSource.UserInput)
            runBlocking { toolbar.onPostFling(Velocity.Zero, Velocity.Zero) }
        }
        rule.mainClock.autoAdvance = false
        rule.runOnIdle {
            hidden = false
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
        }
        rule.mainClock.advanceTimeUntil(500) { toolbar.visible.floatValue > 0f }
        assertTrue(toolbar.visible.floatValue < .5f)
        rule.runOnIdle { runBlocking { toolbar.onPostFling(Velocity.Zero, Velocity.Zero) } }
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(1f, toolbar.visible.floatValue)
    }

    @Test fun newDragOverridesExplicitShow() = dragDuringShow(-80f, expected = 0f)
    @Test fun revealDragPreservesExplicitShow() = dragDuringShow(8f, expected = 1f)
    @Test fun revealDragPreservesExplicitShowAtScrollEdge() = dragDuringShow(8f, expected = 1f, atEdge = true)
    @Test fun reverseRevealDragPreservesExplicitShow() = dragDuringShow(-8f, expected = 1f, down = false)

    private fun dragDuringShow(dy: Float, expected: Float, down: Boolean = true, atEdge: Boolean = false) {
        val toolbar = ToolbarMinimization(down, atEdge) { 80f }
        var hidden by mutableStateOf(true)
        rule.setContent { toolbar.ObserveScroll(hidden) }
        rule.mainClock.autoAdvance = false
        rule.runOnIdle {
            toolbar.visible.floatValue = 0f
            hidden = false
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
        }
        rule.mainClock.advanceTimeUntil(500) { toolbar.visible.floatValue > 0f }
        rule.runOnIdle {
            toolbar.onPostScroll(Offset(0f, dy), Offset.Zero, NestedScrollSource.UserInput)
            runBlocking { toolbar.onPostFling(Velocity.Zero, Velocity.Zero) }
        }
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(expected, toolbar.visible.floatValue)
    }

    @Test fun oneShotScrollDoesNotDelayNextShow() = showAfterScroll(interruptDelay = false)
    @Test fun hidingDuringFlingWaitDoesNotDelayNextShow() = showAfterScroll(interruptDelay = true)

    private fun showAfterScroll(interruptDelay: Boolean) {
        val toolbar = ToolbarMinimization(true, false) { 80f }
        var hidden by mutableStateOf(false)
        rule.setContent { toolbar.ObserveScroll(hidden) }
        rule.waitForIdle()
        rule.mainClock.autoAdvance = false
        rule.runOnIdle {
            val dy = if (interruptDelay) -80f else -60f
            toolbar.onPostScroll(Offset(0f, dy), Offset.Zero, NestedScrollSource.SideEffect)
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
        }
        rule.mainClock.advanceTimeBy(if (interruptDelay) 32L else 350L)
        assertTrue(toolbar.hidden.value)
        fun setHidden(value: Boolean) {
            rule.runOnIdle {
                hidden = value
                androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
            }
            rule.mainClock.advanceTimeBy(80)
        }
        setHidden(true)
        setHidden(false)
        // A completed or interrupted wait must not carry over to the next show.
        assertTrue(toolbar.visible.floatValue > 0f)
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(1f, toolbar.visible.floatValue)
    }

    @Test fun customScrollerFlingContinuesHidingBarAfterRelease() {
        val toolbar = ToolbarMinimization(true, false) { 350f }
        val state = ScrollState(0)
        var releasedAt = -1
        val probe = object : NestedScrollConnection {
            override suspend fun onPreFling(available: Velocity): Velocity {
                releasedAt = state.value
                return Velocity.Zero
            }
        }
        rule.setContent {
            toolbar.ObserveScroll(false)
            Box(Modifier.fillMaxSize().testTag("custom").nestedScroll(toolbar).nestedScroll(probe)
                .verticalScroll(state)) { Spacer(Modifier.height(4000.dp)) }
        }
        // Only the fling carries the scroll past the halfway point.
        rule.onNodeWithTag("custom").performTouchInput {
            swipe(center, center - Offset(0f, 100f), durationMillis = 48)
        }
        rule.waitForIdle()
        assertTrue("released at $releasedAt", releasedAt in 1..174)
        assertTrue("ended at ${state.value}", state.value > 175)
        assertEquals(0f, toolbar.visible.floatValue, .001f)
    }

    @Test fun customScrollerInterruptsSettle() {
        val toolbar = ToolbarMinimization(true, false) { 80f }
        rule.setContent { toolbar.ObserveScroll(false) }
        fun drag(y: Float, release: Boolean) = rule.runOnIdle {
            toolbar.onPostScroll(Offset(0f, y), Offset.Zero, NestedScrollSource.UserInput)
            if (release) runBlocking { toolbar.onPostFling(Velocity.Zero, Velocity.Zero) }
            androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
        }
        rule.mainClock.autoAdvance = false
        drag(-50f, true)
        rule.mainClock.advanceTimeBy(80)
        val during = toolbar.visible.floatValue
        assertTrue(during in 0.01f..0.37f)
        drag(50f, false)
        rule.mainClock.advanceTimeBy(96)
        assertEquals(during + .625f, toolbar.visible.floatValue, .01f)
        rule.mainClock.autoAdvance = true
        drag(0f, true)
        rule.waitForIdle()
        assertEquals(1f, toolbar.visible.floatValue)
    }

    @Test fun edgeEffectFollowsTheUnderlayEvenWhenSpaceIsReserved() {
        val toolbar = ToolbarMinimization(true, false) { 80f }
        val bar = FloatingBar(mutableStateOf(1f), mutableStateOf(80f), toolbar, false)
        bar.heightPx.value = 100f
        val bounds = ScrollEdgeEffectBarBounds(bar)
        bounds.topBarBottomPx.value = 120f
        for (fraction in listOf(1f, .5f, 0f)) {
            toolbar.visible.floatValue = fraction
            assertEquals(0, bar.slidePx)
            assertEquals(20f + fraction * 100f, bounds.visibleTopBarBottomPx, .01f)
        }
    }
}
