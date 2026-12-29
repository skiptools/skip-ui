// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color as ComposeColor
import androidx.compose.ui.graphics.toPixelMap
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.junit4.StateRestorationTester
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performSemanticsAction
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.navigationevent.DirectNavigationEventInput
import androidx.navigationevent.NavigationEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.After
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class NavigationRetentionTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()
    private val input = DirectNavigationEventInput()
    private val path = mutableStateOf(NavigationPath())
    private val item = mutableStateOf<String?>(null)
    private val recent = mutableStateOf("None")
    private val stats = mutableStateOf<String?>(null)
    private val created = mutableListOf<String>()
    private val mounted = mutableMapOf<String, Lifecycle>()
    private val appeared = mutableListOf<String>()
    private val disappeared = mutableListOf<String>()
    private val active = mutableSetOf<String>()

    private fun screen(name: String): View = ComposeView { ctx ->
        val lifecycle = LocalLifecycleOwner.current.lifecycle
        DisposableEffect(Unit) {
            created.add(name)
            mounted[name] = lifecycle
            onDispose { mounted.remove(name) }
        }
        Box(ctx.modifier.fillMaxSize().background(ComposeColor.Red).testTag(name)) {
            androidx.compose.material3.Text(if (name == "Root") recent.value else name)
        }
    }.onAppear { appeared.add(name) }.onDisappear { disappeared.add(name) }
        .task(id = name, bridgedAction = { handler ->
            active.add(name)
            handler.onCancel = { active.remove(name); handler.run() }
        })

    private fun show(tabs: Boolean = false, predecessors: Int? = 2) {
        rule.setContent {
            val view = remember {
                val stack = NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                    screen("Root")
                        .toolbarVisibility(Visibility.hidden, ToolbarPlacement.tabBar)
                        .navigationDestination(for_ = Int::class) { value ->
                            screen("Detail $value").navigationDestination(
                                item = Binding({ item.value }, { item.value = it })
                            ) { name ->
                                screen(name).navigationDestination(
                                    item = Binding({ stats.value }, { stats.value = it })
                                ) { screen(it) }
                            }
                        }
                }
                val view = when {
                    predecessors != null -> stack.navigationStackRetention(maxPreviousEntries = predecessors)
                    else -> stack
                }
                if (tabs) TabView { view.tabItem { Text(verbatim = "Catalog") } } else view
            }
            Box(Modifier.fillMaxSize().background(ComposeColor.White)) {
                view.Compose(remember { ComposeContext() })
            }
        }
        rule.runOnUiThread { rule.activity.navigationEventDispatcher.addInput(input) }
        rule.waitForIdle()
    }

    @After fun removeInput() {
        rule.runOnUiThread { rule.activity.navigationEventDispatcher.removeInput(input) }
    }

    private fun change(action: () -> Unit) {
        rule.runOnIdle(action)
        rule.waitForIdle()
    }

    private fun detail(vararg values: Int) = change {
        path.value = NavigationPath().apply { values.forEach { append(it) } }
    }

    private fun back() {
        rule.onNodeWithContentDescription("Back").performClick()
        rule.waitForIdle()
    }

    @Test fun duplicateValuesKeepIndependentCompositionIdentity() {
        var next = 0
        rule.setContent {
            NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                screen("Root").navigationDestination(for_ = Int::class) {
                    ComposeView { ctx ->
                        val serial = remember { ++next }
                        Box(ctx.modifier.fillMaxSize().testTag("visit$serial"))
                    }
                }
            }.navigationStackRetention(maxPreviousEntries = 2).Compose(remember { ComposeContext() })
        }
        detail(1)
        detail(1, 1)
        rule.onNodeWithTag("visit2").assertIsDisplayed()
        back()
        rule.onNodeWithTag("visit1").assertIsDisplayed()
        detail(1, 1)
        rule.onNodeWithTag("visit3").assertIsDisplayed()
    }

    @Test fun coveredPageLosesFocusAndCannotRequestItBack() {
        val requester = FocusRequester()
        var focused = false
        rule.setContent {
            NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                ComposeView { ctx ->
                    Box(ctx.modifier.fillMaxSize().focusRequester(requester)
                        .onFocusChanged { focused = it.isFocused }.focusable())
                }.navigationDestination(for_ = Int::class) { screen("Detail") }
            }.navigationStackRetention(maxPreviousEntries = 1).Compose(remember { ComposeContext() })
        }
        change { requester.requestFocus() }
        assertTrue(focused)
        detail(1)
        assertFalse(focused)
        change { requester.requestFocus() }
        assertFalse(focused)
        back()
        change { requester.requestFocus() }
        assertTrue(focused)
    }

    @Test fun switchingRetentionKeepsTheCurrentRouteAndBackStack() {
        val limit = mutableStateOf(0)
        rule.setContent {
            NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                screen("Root").navigationDestination(for_ = Int::class) { screen("Detail $it") }
            }.navigationStackRetention(maxPreviousEntries = limit.value).Compose(remember { ComposeContext() })
        }
        change { limit.value = 2 }
        rule.onNodeWithTag("Root").assertIsDisplayed()
        detail(1)
        detail(1, 2)
        change { limit.value = 0 }
        rule.onNodeWithTag("Detail 2").assertIsDisplayed()
        change { limit.value = 1 }
        rule.onNodeWithTag("Detail 2").assertIsDisplayed()
        back()
        rule.onNodeWithTag("Detail 1").assertIsDisplayed()
        back()
        rule.onNodeWithTag("Root").assertIsDisplayed()
    }

    @Test fun restoredPathCanPopWithoutMountedPredecessors() {
        val restoration = StateRestorationTester(rule)
        restoration.setContent {
            NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                screen("Root").navigationDestination(for_ = Int::class) { screen("Detail $it") }
            }.navigationStackRetention(maxPreviousEntries = 2).Compose(remember { ComposeContext() })
        }
        detail(1)
        detail(1, 2)
        restoration.emulateSavedInstanceStateRestore()
        rule.waitForIdle()
        rule.onNodeWithTag("Detail 2").assertIsDisplayed()
        back()
        rule.onNodeWithTag("Detail 1").assertIsDisplayed()
        back()
        rule.onNodeWithTag("Root").assertIsDisplayed()
    }

    @Test fun onlyTheVisibleNestedStackHandlesBack() = checkNestedBack(1)

    @Test fun coveredStockStackCannotInterceptBack() = checkNestedBack(0)

    private fun checkNestedBack(innerLimit: Int) {
        val inner = mutableStateOf(NavigationPath())
        lateinit var innerMoving: State<Boolean>
        fun nested() = ComposeView { ctx ->
            val moving = checkNotNull(LocalPredictiveBack.current)
            SideEffect { innerMoving = moving }
            screen("Nested").Compose(ctx)
        }.navigationOffscreenCompositing()
        rule.setContent {
            val stack = remember {
                NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                    NavigationStack(path = Binding({ inner.value }, { inner.value = it })) {
                        screen("Root").navigationDestination(for_ = String::class) { nested() }
                    }.navigationStackRetention(maxPreviousEntries = innerLimit)
                        .navigationDestination(for_ = Int::class) { screen("Outer") }
                }.navigationStackRetention(maxPreviousEntries = 1)
            }
            stack.Compose(remember { ComposeContext() })
        }
        rule.runOnUiThread { rule.activity.navigationEventDispatcher.addInput(input) }
        change { inner.value = NavigationPath().apply { append("nested") } }
        detail(1)
        assertEquals(setOf("Outer"), active)
        change { input.backStarted(event(0f)) }
        change { input.backProgressed(event(.35f)) }
        assertFalse(innerMoving.value)
        change { input.backCompleted() }
        assertEquals(0, path.value.count)
        assertEquals(1, inner.value.count)
        assertEquals(setOf("Nested"), active)
        change { input.backStarted(event(0f)) }
        change { input.backProgressed(event(.35f)) }
        assertTrue(innerMoving.value)
        change { input.backCompleted() }
        assertEquals(0, inner.value.count)
        assertEquals(setOf("Root"), active)
    }

    @Test fun rejectedPredictiveCommitReturnsToTheCurrentPage() {
        rule.setContent {
            NavigationStack(path = Binding({ path.value }, { _ -> })) {
                screen("Root").navigationDestination(for_ = Int::class) { screen("Detail") }
            }.navigationStackRetention(maxPreviousEntries = 1).Compose(remember { ComposeContext() })
        }
        rule.runOnUiThread { rule.activity.navigationEventDispatcher.addInput(input) }
        detail(1)
        change { input.backStarted(event(0f)) }
        change { input.backProgressed(event(.5f)) }
        change { input.backCompleted() }
        assertEquals(0f, rule.onNodeWithTag("Detail").fetchSemanticsNode().positionInRoot.x, 1f)
        assertEquals(setOf("Detail"), active)
        assertEquals(1, path.value.count)
    }

    @Test fun zeroRetentionDisposesCoveredEntries() {
        show(predecessors = 0)
        detail(1)
        assertEquals(setOf("Detail 1"), mounted.keys)
        back()
        assertEquals(listOf("Root", "Detail 1", "Root"), created)
    }

    @Test fun negativeRetentionDisposesCoveredEntries() {
        show(predecessors = -1)
        detail(1)
        assertEquals(setOf("Detail 1"), mounted.keys)
    }

    @Test fun boundedLayersKeepTwoPredecessorsAndPauseCoveredEffects() {
        show(predecessors = 2)
        detail(1)
        change { item.value = "Game" }
        assertEquals(setOf("Root", "Detail 1", "Game"), mounted.keys)
        assertEquals(setOf("Game"), active)
        gesture("Game", "Detail 1", commit = false)
        gesture("Game", "Detail 1", commit = true)
        gesture("Detail 1", "Root", commit = true)
        assertEquals(listOf("Root", "Detail 1", "Game"), created)
    }

    @Test fun boundedLayersDropOldestAndDoNotRefillOnPop() {
        show(predecessors = 2)
        detail(1)
        detail(1, 2)
        detail(1, 2, 3)
        assertEquals(setOf("Detail 1", "Detail 2", "Detail 3"), mounted.keys)
        back()
        assertEquals(setOf("Detail 1", "Detail 2"), mounted.keys)
        back()
        back()
        assertEquals(setOf("Root"), mounted.keys)
        assertEquals(2, created.count { it == "Root" })
    }

    @Test fun boundedLayersEvictOnTrimAndHandleColdBack() {
        show(predecessors = 2)
        detail(1)
        change { item.value = "Game" }
        change { rule.activity.application.onTrimMemory(android.content.ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN) }
        assertEquals(setOf("Game"), mounted.keys)
        gesture("Game", "Detail 1", commit = false)
        assertEquals(setOf("Game"), mounted.keys)
        gesture("Game", "Detail 1", commit = true)
        assertEquals(setOf("Detail 1"), mounted.keys)
        back()
        assertEquals(setOf("Root"), mounted.keys)
    }

    @Test fun trimDuringToolbarPopKeepsBothMovingPages() {
        show(predecessors = 2)
        detail(1)
        change { item.value = "Game" }
        rule.mainClock.autoAdvance = false
        rule.onNodeWithContentDescription("Back").performClick()
        rule.mainClock.advanceTimeBy(80)
        rule.runOnUiThread {
            rule.activity.application.onTrimMemory(android.content.ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN)
        }
        // With the clock paused, deliver the trim write to the recomposer
        // before advancing through the middle of the slide.
        rule.runOnUiThread { androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications() }
        repeat(4) {
            rule.mainClock.advanceTimeByFrame()
            rule.waitForIdle()
        }
        assertEquals(setOf("Detail 1", "Game"), mounted.keys)
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(setOf("Detail 1"), mounted.keys)
        assertEquals(1, created.count { it == "Detail 1" })
    }

    @Test fun boundedLayersSkipUnvisitedDeepLinkEntries() {
        show(predecessors = 2)
        detail(1, 2, 3)
        assertEquals(listOf("Root", "Detail 3"), created)
        back()
        assertEquals(setOf("Detail 2"), mounted.keys)
    }

    @Test fun bothLevelsKeepLiveStateAndRestartEffects() {
        show()
        detail(1)
        rule.onNodeWithTag("Root").assertDoesNotExist()
        change { item.value = "Game" }
        rule.onNodeWithTag("Detail 1").assertDoesNotExist()
        rule.onNodeWithTag("Game").assertIsDisplayed()
        assertEquals(setOf("Game"), active)
        assertEquals(Lifecycle.State.CREATED, mounted["Detail 1"]?.currentState)
        assertEquals(Lifecycle.State.CREATED, mounted["Root"]?.currentState)
        change { recent.value = "Now playing" }
        back()
        assertNull(item.value)
        assertEquals(1, path.value.count)
        assertEquals(setOf("Detail 1"), active)
        assertFalse("Item must be disposed", "Game" in mounted)
        back()
        rule.onNodeWithText("Now playing").assertIsDisplayed()
        assertEquals(listOf("Root", "Detail 1", "Game"), created)
        assertEquals(listOf("Root", "Detail 1", "Game", "Detail 1", "Root"), appeared)
        assertEquals(listOf("Root", "Detail 1", "Game", "Detail 1"), disappeared)
        assertEquals(setOf("Root"), active)
    }

    @Test fun clearedCoveredItemDismissesOnceItBecomesTop() {
        show()
        detail(1)
        change { item.value = "Game" }
        change { stats.value = "Stats" }
        change { item.value = null }
        rule.onNodeWithTag("Stats").assertIsDisplayed()
        back()
        rule.onNodeWithTag("Detail 1").assertIsDisplayed()
        assertEquals(1, path.value.count)
        assertNull(stats.value)
    }

    @Test fun clearingAnItemPopsExactlyOneEntry() {
        show()
        detail(1)
        repeat(2) {
            change { item.value = "Game" }
            rule.onNodeWithTag("Game").assertIsDisplayed()
            change { item.value = null }
            rule.onNodeWithTag("Detail 1").assertIsDisplayed()
            assertEquals(1, path.value.count)
        }
        assertEquals(listOf("Root", "Detail 1", "Game", "Game"), created)
    }

    @Test fun clearingAnItemWithoutRetentionStillPopsOneEntry() {
        show(predecessors = null)
        detail(1)
        change { item.value = "Game" }
        assertEquals(setOf("Game"), mounted.keys)
        change { item.value = null }
        rule.onNodeWithTag("Detail 1").assertIsDisplayed()
        assertEquals(1, path.value.count)
        change { item.value = "Game" }
        back()
        assertNull(item.value)
        rule.onNodeWithTag("Detail 1").assertIsDisplayed()
    }

    @Test fun clearedItemRendersThroughItsExit() {
        show()
        detail(1)
        change { item.value = "Game" }
        rule.mainClock.autoAdvance = false
        rule.runOnUiThread { item.value = null }
        repeat(6) {
            rule.mainClock.advanceTimeByFrame()
            rule.waitForIdle()
        }
        assertTrue("Game" in mounted)
        rule.onNodeWithTag("Game").assertDoesNotExist()
        assertTrue(rule.onNodeWithTag("Detail 1").fetchSemanticsNode().positionInRoot.x < 0f)
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        rule.onNodeWithTag("Detail 1").assertIsDisplayed()
        assertFalse("Game" in mounted)
    }

    @Test fun reversingAPushBeforeItSettlesRestoresTheRoot() {
        show()
        rule.mainClock.autoAdvance = false
        rule.runOnUiThread { path.value = NavigationPath().apply { append(1) } }
        repeat(6) {
            rule.mainClock.advanceTimeByFrame()
            rule.waitForIdle()
        }
        // Invoke the moving toolbar's action directly while its touch target is partly offscreen.
        rule.onNodeWithContentDescription("Back").performSemanticsAction(SemanticsActions.OnClick)
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals("Toolbar pop during push", 0, path.value.count)
        assertEquals(setOf("Root"), active)
        assertEquals(setOf("Root"), mounted.keys)
        rule.onNodeWithTag("Root").assertIsDisplayed()
    }

    @Test fun rootPicksUpNewArgumentsWhileCovered() {
        val title = mutableStateOf("Before")
        rule.setContent {
            val value = title.value
            NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                Text(verbatim = value).navigationDestination(for_ = Int::class) { screen("Detail") }
            }.navigationStackRetention(maxPreviousEntries = 2).Compose(remember { ComposeContext() })
        }
        rule.runOnUiThread { rule.activity.navigationEventDispatcher.addInput(input) }
        detail(1)
        change { title.value = "After" }
        back()
        rule.onNodeWithText("After").assertIsDisplayed()
    }

    @Test fun hiddenPreferencesDoNotHideTheTabBar() {
        show(tabs = true)
        val bar = rule.onNodeWithTag("skip_ui_automation_tab_bar", useUnmergedTree = true)
        bar.assertDoesNotExist()
        detail(1)
        bar.assertExists()
        back()
        bar.assertDoesNotExist()
    }

    @Test fun pushAndToolbarPopSlideAndFadeBothScreens() {
        show()
        fun checkMotion(action: () -> Unit) {
            rule.mainClock.autoAdvance = false
            action()
            repeat(6) {
                rule.mainClock.advanceTimeByFrame()
                rule.waitForIdle()
            }
            assertEquals(setOf("Root", "Detail 1"), mounted.keys)
            val pixels = rule.onRoot().captureToImage().toPixelMap()
            // Both solid red pages should be blended with the window background.
            val middle = pixels.height / 2
            for (x in listOf(4, pixels.width - 5)) {
                val pixel = pixels[x, middle]
                assertTrue("Expected partial fade at $x, got $pixel", pixel.red > pixel.green && pixel.green > 0f)
            }
            rule.mainClock.autoAdvance = true
            rule.waitForIdle()
        }
        checkMotion { rule.runOnUiThread { path.value = NavigationPath().apply { append(1) } } }
        checkMotion { rule.onNodeWithContentDescription("Back").performClick() }
        rule.onNodeWithTag("Root").assertIsDisplayed()
    }

    @Test fun changingLayerSelectionPreservesContentState() {
        val enabled = mutableStateOf(false)
        var creations = 0
        rule.setContent {
            NavigationStack {
                ComposeView { ctx ->
                    val serial = remember { ++creations }
                    Box(ctx.modifier.fillMaxSize().testTag("Page $serial"))
                }.navigationOffscreenCompositing(enabled.value)
            }.Compose(remember { ComposeContext() })
        }
        change { enabled.value = true }
        rule.onNodeWithTag("Page 1").assertIsDisplayed()
        change { enabled.value = false }
        rule.onNodeWithTag("Page 1").assertIsDisplayed()
    }

    @Test fun retainedBackClipsOnlyTheSelectedDetail() = checkLayer(true)

    @Test fun retainedBackAllowsOverflowOnUnselectedDetail() = checkLayer(false)

    private fun checkLayer(selectDetail: Boolean) {
        rule.setContent {
            NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                screen("Root").navigationOffscreenCompositing(!selectDetail).navigationDestination(for_ = Int::class) {
                    ComposeView { ctx ->
                        Box(ctx.modifier.fillMaxSize().drawBehind {
                            // Overflow reaches the revealed page unless this view has a layer.
                            drawRect(ComposeColor.Blue, topLeft = Offset(-size.width / 4, 0f))
                        }.testTag("Detail"))
                    }.navigationOffscreenCompositing(selectDetail)
                }
            }.navigationStackRetention(maxPreviousEntries = 1).Compose(remember { ComposeContext() })
        }
        rule.runOnUiThread { rule.activity.navigationEventDispatcher.addInput(input) }
        detail(1)
        change { input.backStarted(event(0f)) }
        change { input.backProgressed(event(.5f)) }
        val edge = rule.onNodeWithTag("Detail").fetchSemanticsNode().positionInRoot.x.toInt()
        val pixels = rule.onRoot().captureToImage().toPixelMap()
        assertTrue("Detail must be partway through the slide: $edge", edge in pixels.width / 4 until pixels.width)
        val pixel = pixels[edge - pixels.width / 8, pixels.height / 2]
        assertEquals("Detail edge at $edge of ${pixels.width}", if (selectDetail) ComposeColor.Red else ComposeColor.Blue, pixel)
        change { input.backCancelled() }
        rule.onNodeWithTag("Detail").assertIsDisplayed()
        change { input.backStarted(event(0f)) }
        change { input.backProgressed(event(.35f)) }
        change { input.backCompleted() }
        rule.onNodeWithTag("Root").assertIsDisplayed()
        assertEquals(0, path.value.count)
    }

    @Test fun stockLayerTracksBothPagesThroughRelease() = checkLayerLifetime(0)

    @Test fun retainedLayerTracksBothPagesThroughRelease() = checkLayerLifetime(1)

    private fun checkLayerLifetime(limit: Int) {
        val pages = mutableMapOf<String, State<Boolean>>()
        val renders = mutableMapOf<String, Int>()
        fun page(name: String): View = ComposeView { ctx ->
            val moving = checkNotNull(LocalPredictiveBack.current)
            DisposableEffect(moving) {
                pages[name] = moving
                onDispose { pages.remove(name) }
            }
            SideEffect { renders[name] = (renders[name] ?: 0) + 1 }
            Box(ctx.modifier.fillMaxSize().testTag(name))
        }.navigationOffscreenCompositing()
        rule.setContent {
            NavigationStack(path = Binding({ path.value }, { path.value = it })) {
                page("Root").navigationDestination(for_ = Int::class) { page("Detail") }
            }.navigationStackRetention(maxPreviousEntries = limit).Compose(remember { ComposeContext() })
        }
        rule.runOnUiThread { rule.activity.navigationEventDispatcher.addInput(input) }
        fun ordinaryTransition(action: () -> Unit) {
            rule.mainClock.autoAdvance = false
            action()
            repeat(6) {
                rule.mainClock.advanceTimeByFrame()
                rule.waitForIdle()
            }
            assertEquals(setOf("Root", "Detail"), pages.keys)
            assertTrue(pages.values.none { it.value })
            rule.mainClock.autoAdvance = true
            rule.waitForIdle()
        }
        ordinaryTransition { rule.runOnUiThread { path.value = NavigationPath().apply { append(1) } } }
        ordinaryTransition { rule.onNodeWithContentDescription("Back").performClick() }
        detail(1)
        fun assertMoving() {
            assertEquals(setOf("Root", "Detail"), pages.keys)
            assertTrue(pages.values.all { it.value })
        }
        for (commit in listOf(false, true)) {
            assertTrue(pages.values.none { it.value })
            change { input.backStarted(event(0f)) }
            change { input.backProgressed(event(.3f)) }
            assertMoving()
            val before = renders.toMap()
            change { input.backProgressed(event(.4f)) }
            change { input.backProgressed(event(.25f)) }
            assertMoving()
            assertEquals(before, renders)
            rule.mainClock.autoAdvance = false
            rule.runOnUiThread { if (commit) input.backCompleted() else input.backCancelled() }
            rule.mainClock.advanceTimeByFrame()
            rule.waitForIdle()
            assertMoving()
            rule.mainClock.autoAdvance = true
            rule.waitForIdle()
            assertTrue(pages.values.none { it.value })
            rule.onNodeWithTag(if (commit) "Root" else "Detail").assertIsDisplayed()
        }
        assertEquals(0, path.value.count)
    }

    @Test fun warmBoundedDragAppliesTheLatestSampleInOneFrame() {
        checkFirstDragFrame(evict = false)
    }

    @Test fun evictedBoundedDragLimitsTheFirstStep() {
        checkFirstDragFrame(evict = true)
    }

    @Test fun commitContinuesOnTheFrameAfterTheLastDrag() {
        checkRelease(commit = true)
    }

    @Test fun cancelContinuesOnTheFrameAfterAReversal() {
        checkRelease(commit = false)
    }

    @Test fun oneStationaryFrameEndsTheDragHandoff() {
        checkRelease(commit = true, heldFrames = 1)
    }

    @Test fun releasingAfterAHoldDoesNotCountThePauseAsAnimationTime() {
        checkRelease(commit = true, heldFrames = 32)
    }

    @Test fun finalSampleBeforeReleaseGetsItsOwnFrame() {
        checkRelease(commit = true, finalSample = .48f)
    }

    private fun checkRelease(commit: Boolean, heldFrames: Int = 0, finalSample: Float? = null) {
        show()
        detail(1)
        val detail = rule.onNodeWithTag("Detail 1")
        val width = detail.fetchSemanticsNode().size.width.toFloat()
        fun position() = detail.fetchSemanticsNode().positionInRoot.x / width
        change { input.backStarted(event(0f)) }
        rule.mainClock.autoAdvance = false
        fun send(action: () -> Unit) {
            rule.runOnUiThread {
                action()
                androidx.compose.runtime.snapshots.Snapshot.sendApplyNotifications()
            }
        }
        fun frame(action: () -> Unit) {
            send(action)
            rule.mainClock.advanceTimeByFrame()
            rule.waitForIdle()
        }
        frame { input.backProgressed(event(if (commit) .35f else .45f)) }
        frame { input.backProgressed(event(.4f)) }
        assertEquals(.4f, position(), .005f)
        repeat(heldFrames) { rule.mainClock.advanceTimeByFrame() }
        assertEquals(.4f, position(), .005f)
        if (finalSample != null) send { input.backProgressed(event(finalSample)) }
        frame { if (commit) input.backCompleted() else input.backCancelled() }
        val delta = (position() - .4f) * (if (commit) 1 else -1)
        when {
            finalSample != null -> assertEquals(finalSample, position(), .005f)
            heldFrames > 0 -> assertTrue("Jump after hold: $delta", delta in 0f..0.1f)
            else -> assertTrue("Expected one step toward the endpoint, got $delta", delta in 0.01f..0.1f)
        }
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(if (commit) 0 else 1, path.value.count)
        rule.onNodeWithTag(if (commit) "Root" else "Detail 1").assertIsDisplayed()
    }

    private fun event(progress: Float) = NavigationEvent(
        touchX = 10f + 600f * progress, touchY = 600f,
        progress = progress, swipeEdge = NavigationEvent.EDGE_LEFT
    )

    private fun checkFirstDragFrame(evict: Boolean) {
        show(predecessors = 1)
        detail(1)
        if (evict) {
            change { rule.activity.application.onTrimMemory(android.content.ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN) }
            assertEquals(setOf("Detail 1"), mounted.keys)
        }
        val detail = rule.onNodeWithTag("Detail 1")
        val width = detail.fetchSemanticsNode().size.width.toFloat()
        change { input.backStarted(event(0f)) }
        rule.mainClock.autoAdvance = false
        rule.runOnUiThread { input.backProgressed(event(0.4f)) }
        rule.mainClock.advanceTimeByFrame()
        rule.waitForIdle()
        val first = detail.fetchSemanticsNode().positionInRoot.x
        if (evict) assertTrue(first in 0f..(width * 0.06f + 1f))
        else assertEquals(width * 0.4f, first, 1f)
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(width * 0.4f, detail.fetchSemanticsNode().positionInRoot.x, 1f)
        change { input.backCancelled() }
    }

    @Test fun boundedDragTracksHoldsAndReversalsWithoutActivatingPreview() {
        checkDrag()
        assertEquals(listOf("Root", "Detail 1"), appeared)
        assertEquals(listOf("Root"), disappeared)
        assertEquals(setOf("Detail 1"), active)
    }

    private fun checkDrag() {
        show()
        detail(1)
        val detail = rule.onNodeWithTag("Detail 1")
        val width = detail.fetchSemanticsNode().size.width.toFloat()
        change { input.backStarted(event(0f)) }
        for (progress in listOf(0.6f, 0.25f, 0.4f)) {
            change { input.backProgressed(event(progress)) }
            assertEquals(progress * width, detail.fetchSemanticsNode().positionInRoot.x, 1f)
        }
        change { input.backCancelled() }
        assertEquals(0f, detail.fetchSemanticsNode().positionInRoot.x, 1f)
        assertEquals(1, path.value.count)
    }

    @Test fun predictiveCancelAndCommitAtBothLevels() {
        show()
        detail(1)
        change { item.value = "Game" }
        gesture("Game", "Detail 1", commit = false)
        assertEquals("Game", item.value)
        gesture("Game", "Detail 1", commit = true)
        assertNull(item.value)
        gesture("Detail 1", "Root", commit = false)
        assertEquals(1, path.value.count)
        gesture("Detail 1", "Root", commit = true)
        assertEquals(0, path.value.count)
        assertEquals(listOf("Root", "Detail 1", "Game"), created)
    }

    private fun gesture(front: String, behind: String, commit: Boolean) {
        fun left(name: String) = rule.onNodeWithTag(name).fetchSemanticsNode().positionInRoot.x
        change { input.backStarted(event(0f)) }
        change { input.backProgressed(event(0.1f)) }
        val startFront = left(front)
        rule.onNodeWithTag(behind).assertDoesNotExist()
        assertEquals(Lifecycle.State.CREATED, mounted.getValue(behind).currentState)
        change { input.backProgressed(event(0.5f)) }
        assertTrue(left(front) > startFront)
        rule.onNodeWithTag(behind).assertDoesNotExist()
        change { if (commit) input.backCompleted() else input.backCancelled() }
        val visible = if (commit) behind else front
        rule.onNodeWithTag(visible).assertIsDisplayed()
        rule.onNodeWithTag(if (commit) front else behind).assertDoesNotExist()
        assertEquals(setOf(visible), active)
    }
}
