// Copyright 2026 Skip
package skip.ui

import android.graphics.Bitmap
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.foundation.clickable
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.TextField
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.viewinterop.AndroidView
import androidx.compose.ui.test.*
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicBoolean
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color as ComposeColor
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.unit.dp
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import java.io.File
import java.io.FileOutputStream

/** Retains its Compose tree during real device rotation; declared only in the test manifest. */
class SheetTestActivity : ComponentActivity()

/** Library-only coverage: no app code or measured-content sizing participates in these tests. */
@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class SheetPresentationTests {
    @get:Rule val rule = createAndroidComposeRule<SheetTestActivity>()
    private val presented = mutableStateOf(true)
    private val detent = mutableStateOf(PresentationDetent.height(260.0))
    private val multipleDetents = mutableStateOf(false)
    private val dragIndicator = mutableStateOf<Visibility?>(null)
    private val presentationFrames = mutableSetOf<Rect>()
    private var headerBounds = Rect.Zero
    private var contentBounds = Rect.Zero
    private var scrollGeometry: ScrollGeometry? = null
    private var bottomRow: Int? = null
    private var backgroundColor: Color? = null
    private val colorScheme = mutableStateOf<ColorScheme?>(null)
    private val mode = mutableStateOf("plain")
    private val query = mutableStateOf("")
    private val rowCount = mutableStateOf(4)
    private val nested = mutableStateOf(false)
    private val ticks = mutableStateOf(0)
    private val clicks = AtomicInteger()
    private val compositions = AtomicInteger()
    private val draws = AtomicInteger()
    private val dismissals = AtomicInteger()
    private var webView: WebView? = null
    private val webContentReady = AtomicBoolean()

    @org.junit.Before fun requireInstrumentedDisplay() {
        // These tests sample compositor pixels; Robolectric cannot supply that evidence.
        org.junit.Assume.assumeFalse(android.os.Build.FINGERPRINT.contains("robolectric"))
    }

    private fun install(fullScreen: Boolean = false) {
        setSheetContent(fullScreen)
        rule.waitForIdle()
        assertTrue("The sheet header must be laid out", headerBounds.height > 0)
    }

    private fun setSheetContent(fullScreen: Boolean) {
        rule.setContent {
            MaterialTheme {
                Box(Modifier.fillMaxSize().background(ComposeColor(0xFF24344B))) {
                    Text("Sheet clipping reproduction", color = ComposeColor.White,
                        modifier = Modifier.padding(24.dp))
                    SheetPresentation(Binding(get = { presented.value }, set = { presented.value = it }),
                        fullScreen, ComposeContext(), { configuredContent() }, { dismissals.incrementAndGet() })
                }
            }
        }
    }

    // Presentation background must be a direct modifier so it is known before the modal opens.
    private fun configuredContent(): View {
        if (mode.value == "list" || mode.value == "scrollView") {
            return ComposeView { context ->
                Box(Modifier.fillMaxSize().onGloballyPositioned { contentBounds = it.boundsInWindow() }) {
                    val scroller = if (mode.value == "scrollView") {
                        ScrollView(content = {
                            ComposeView { child ->
                                Box(child.modifier.fillMaxWidth().height(1200.dp))
                            }
                        })
                    } else {
                        skip.ui.List(data = 0..99) { skip.ui.Text("Row $it") }
                            .listStyle(ListStyle.plain)
                            .scrollPosition(getPosition = { ScrollPosition() }, onUserScroll = { bottomRow = it as? Int },
                                anchorX = 0.5, anchorY = 1.0)
                    }
                    scroller.onScrollGeometryChange(ScrollGeometry::class, { it }, { _, geometry -> scrollGeometry = geometry })
                        .Compose(context)
                }
            }.presentationDetents(skip.lib.setOf(detent.value))
        }
        var result: View = content
        dragIndicator.value?.let { result = result.presentationDragIndicator(it) }
        if (mode.value == "edgeToEdge") result = result.ignoresSafeArea(edges = Edge.Set.top)
        backgroundColor?.let { result = result.presentationBackground(it) }
        colorScheme.value?.let { result = result.preferredColorScheme(it) }
        return result
    }

    @Test fun handleMatchesSystemBarInBothColorSchemes() {
        dragIndicator.value = Visibility.visible
        mode.value = "systemBar"
        colorScheme.value = ColorScheme.dark
        install()
        for (scheme in listOf(ColorScheme.dark, ColorScheme.light)) {
            rule.runOnIdle { colorScheme.value = scheme }
            rule.waitForIdle()
            Thread.sleep(80)
            val image = InstrumentationRegistry.getInstrumentation().uiAutomation.takeScreenshot()
            val x = (headerBounds.left + headerBounds.width / 2).toInt()
            val offset = with(rule.density) { 3.dp.toPx() }
            val bar = image.getPixel(x, (headerBounds.top + offset).toInt())
            val handleBackground = image.getPixel(x, (headerBounds.top - offset).toInt())
            image.recycle()
            assertEquals("The handle should match the system bar in $scheme", bar, handleBackground)
        }
    }

    @Test fun topIgnoringHeaderExtendsBehindVisibleHandle() {
        dragIndicator.value = Visibility.visible
        mode.value = "edgeToEdge"
        install()
        Thread.sleep(80)
        val image = InstrumentationRegistry.getInstrumentation().uiAutomation.takeScreenshot()
        val center = (headerBounds.left + headerBounds.width / 2).toInt()
        val y = (headerBounds.top + with(rule.density) { 9.dp.toPx() }).toInt()
        val header = image.getPixel(center + with(rule.density) { 48.dp.toPx() }.toInt(), y)
        val handle = image.getPixel(center, y)
        image.recycle()
        assertEquals(android.graphics.Color.GREEN, header)
        assertTrue("The handle should be visible over the header", handle != header)
    }

    @Test fun clearPresentationBackgroundRevealsPresenter() {
        mode.value = "background"
        backgroundColor = Color.clear
        install()
        Thread.sleep(80)
        val image = InstrumentationRegistry.getInstrumentation().uiAutomation.takeScreenshot()
        val x = (contentBounds.left + contentBounds.width / 2).toInt()
        val outside = image.getPixel(x, (contentBounds.top - 100).toInt())
        val inside = image.getPixel(x, (contentBounds.bottom - 30).toInt())
        image.recycle()
        assertEquals("Transparent content should reveal the dimmed presenter", outside, inside)
    }

    @Test fun solidPresentationBackgroundColorsContent() {
        dragIndicator.value = Visibility.visible
        mode.value = "background"
        backgroundColor = Color.red
        install()
        Thread.sleep(80)
        val pixel = backgroundPixel()
        assertTrue(android.graphics.Color.red(pixel) > 200)
        assertTrue(android.graphics.Color.green(pixel) < 100)
        assertTrue(android.graphics.Color.blue(pixel) < 100)
        assertEquals("The handle should share the sheet background", pixel, backgroundPixel(behindHandle = true))
    }

    @Test fun adaptiveBackgroundUsesPresentedColorScheme() {
        mode.value = "background"
        backgroundColor = Color.primary
        colorScheme.value = ColorScheme.light
        install()
        Thread.sleep(80)
        assertTrue("Light primary should resolve dark", android.graphics.Color.red(backgroundPixel()) < 80)
        rule.runOnIdle { colorScheme.value = ColorScheme.dark }
        rule.waitForIdle()
        Thread.sleep(80)
        assertTrue("Dark primary should resolve light in the same open sheet", android.graphics.Color.red(backgroundPixel()) > 180)
    }

    /**
     * The topmost screen row, near the left edge, that shows the sheet surface (near-white); null if the
     * sheet isn't drawn. The presenter behind the sheet is dark and dimmed by the scrim, so the first
     * light row is the sheet's visible top edge, which is what a detent actually controls.
     */
    private fun topmostSheetRow(): Int? {
        val image = InstrumentationRegistry.getInstrumentation().uiAutomation.takeScreenshot()
        val x = 20.coerceAtMost(image.width - 1)
        var result: Int? = null
        for (y in 0 until image.height) {
            val pixel = image.getPixel(x, y)
            if (android.graphics.Color.red(pixel) > 235 && android.graphics.Color.green(pixel) > 235 &&
                android.graphics.Color.blue(pixel) > 235) {
                result = y
                break
            }
        }
        image.recycle()
        return result
    }

    private fun backgroundPixel(behindHandle: Boolean = false): Int {
        val image = InstrumentationRegistry.getInstrumentation().uiAutomation.takeScreenshot()
        val x = contentBounds.left + contentBounds.width / 2
        val y = if (behindHandle) contentBounds.top - with(rule.density) { 2.dp.toPx() } else contentBounds.bottom - 30
        val pixel = image.getPixel(x.toInt(), y.toInt())
        image.recycle()
        return pixel
    }

    // Read the detent inside the sheet's content scope, not the presenting parent's scope.
    private val content = ComposeView { context ->
        ComposeView {
            val frame = EnvironmentValues.shared._safeArea?.presentationBoundsPx
            SideEffect {
                compositions.incrementAndGet()
                if (frame != null) presentationFrames.add(frame)
            }
            Column(Modifier.fillMaxSize()
                .background(if (mode.value == "background") ComposeColor.Transparent else ComposeColor.White)
                .onGloballyPositioned { contentBounds = it.boundsInWindow() }
                .drawWithContent { draws.incrementAndGet(); drawContent() }) {
                val headerColor = if (mode.value == "systemBar") Color.systemBarBackground.colorImpl() else ComposeColor.Green
                Box(Modifier.fillMaxWidth().height(64.dp).background(headerColor)
                    .onGloballyPositioned { headerBounds = it.boundsInWindow() }
                    .testTag("header").clickable { clicks.incrementAndGet() }) {
                    Text("HEADER MUST STAY VISIBLE", color = ComposeColor.Black,
                        modifier = Modifier.padding(start = 48.dp, top = 20.dp))
                }
                Text("Only the requested detent changes.\nGreen header = correct clipping.",
                    modifier = Modifier.padding(24.dp))
                when (mode.value) {
                    "scroll" -> Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).testTag("rows")) {
                        repeat(rowCount.value) { Text("Row $it", modifier = Modifier.padding(12.dp)) }
                    }
                    "input" -> TextField(query.value, { query.value = it }, modifier = Modifier.testTag("input"))
                    "native" -> AndroidView(modifier = Modifier.weight(1f).testTag("web"), factory = { context ->
                        WebView(context).also {
                            webView = it
                            it.webViewClient = object : WebViewClient() {
                                override fun onPageFinished(view: WebView, url: String) {
                                    view.postVisualStateCallback(0, object : WebView.VisualStateCallback() {
                                        override fun onComplete(requestId: Long) { webContentReady.set(true) }
                                    })
                                }
                            }
                            it.loadData("<html><body style='background:#ffeeaa'>Native content</body></html>", "text/html", "UTF-8")
                        }
                    })
                    "updates" -> Text("Update ${ticks.value}")
                }
                SheetPresentation(Binding(get = { nested.value }, set = { nested.value = it }),
                    false, ComposeContext(), {
                        ComposeView { Text("Nested content", modifier = Modifier.testTag("nested")) }
                            .presentationDetents(skip.lib.setOf(PresentationDetent.height(200.0)))
                    }, null)
            }
        // `.large` goes first so that the set's iteration order can't pick the opening detent.
        }.presentationDetents(if (multipleDetents.value) skip.lib.setOf(PresentationDetent.large, detent.value)
            else skip.lib.setOf(detent.value)).Compose(context)
    }

    private fun assertHandleSpace(expected: Int) {
        rule.waitForIdle()
        val sheet = rule.onNode(SemanticsMatcher.keyIsDefined(SemanticsProperties.PaneTitle),
            useUnmergedTree = true).fetchSemanticsNode()
        val handleSpace = headerBounds.top - sheet.positionInWindow.y
        assertEquals("Only a visible drag handle should precede the header", with(rule.density) { expected.dp.toPx() },
            handleSpace, 2f)
    }

    @Test fun automaticHandleTracksDetentCount() {
        install()
        assertHandleSpace(0)
        rule.runOnIdle { multipleDetents.value = true }
        assertHandleSpace(18)
        rule.runOnIdle { multipleDetents.value = false }
        assertHandleSpace(0)
    }

    @Test fun explicitHandleVisibilityOverridesDetentCount() {
        dragIndicator.value = Visibility.visible
        install()
        assertHandleSpace(18)
        rule.runOnIdle {
            multipleDetents.value = true
            dragIndicator.value = Visibility.hidden
        }
        assertHandleSpace(0)
    }

    /** SwiftUI opens a sheet with several detents at its smallest one, whatever the set's order. */
    @Test fun multipleDetentsOpenAtSmallestDetent() {
        install()
        for ((name, smallest) in listOf("fraction(0.3)" to PresentationDetent.fraction(0.3),
            "height(260)" to PresentationDetent.height(260.0))) {
            rule.runOnIdle {
                multipleDetents.value = false
                detent.value = smallest
            }
            rule.waitForIdle()
            Thread.sleep(80)
            val singleTop = headerBounds.top
            rule.runOnIdle { multipleDetents.value = true }
            rule.waitForIdle()
            Thread.sleep(80)
            assertEquals("[.$name, .large] must open at .$name", singleTop, headerBounds.top, 2f)
        }
    }

    /** `[.medium, .large]` rests at half height, drags up to `.large`, back down to half height, and away. */
    @Test fun mediumAndLargeDragBetweenDetents() {
        detent.value = PresentationDetent.large
        install()
        Thread.sleep(80)
        val largeTop = headerBounds.top
        rule.runOnIdle {
            detent.value = PresentationDetent.medium
            multipleDetents.value = true
        }
        rule.waitForIdle()
        Thread.sleep(80)
        val windowHeight = rule.onAllNodes(isRoot()).fetchSemanticsNodes().maxOf { it.size.height }
        val handleSpace = with(rule.density) { 18.dp.toPx() }
        val restingTop = headerBounds.top
        assertEquals("[.medium, .large] must rest at half height", windowHeight / 2f + handleSpace, restingTop, 2f)

        rule.onNodeWithTag("header").performTouchInput { swipeUp(startY = centerY, endY = centerY - restingTop, durationMillis = 600) }
        rule.waitForIdle()
        Thread.sleep(80)
        assertEquals("Dragging up must reach .large", largeTop, headerBounds.top, 2f)

        rule.onNodeWithTag("header").performTouchInput { swipeDown(startY = centerY, endY = centerY + (restingTop - largeTop), durationMillis = 600) }
        rule.waitForIdle()
        Thread.sleep(80)
        assertEquals("Dragging down must return to half height", restingTop, headerBounds.top, 2f)
        assertTrue("The sheet must stay presented at half height", presented.value)

        rule.onNodeWithTag("header").performTouchInput {
            swipe(center, center + androidx.compose.ui.geometry.Offset(0f, 1000f), 300)
        }
        rule.waitForIdle()
        assertFalse("Dragging down from half height must dismiss the sheet", presented.value)
    }

    /** Like SwiftUI, typing in a `[.medium, .large]` sheet resting at half height expands it to `.large`. */
    @Test fun keyboardExpandsMediumAndLargeSheet() {
        mode.value = "input"
        detent.value = PresentationDetent.large
        install()
        Thread.sleep(80)
        val largeTop = headerBounds.top
        rule.runOnIdle {
            detent.value = PresentationDetent.medium
            multipleDetents.value = true
        }
        rule.waitForIdle()
        Thread.sleep(80)
        assertTrue("The sheet must rest below .large", headerBounds.top > largeTop + 100f)
        rule.onNodeWithTag("input").performClick().performTextInput("typed text")
        rule.waitForIdle()
        Thread.sleep(400)
        assertEquals("typed text", query.value)
        assertEquals("The keyboard must expand the sheet to .large", largeTop, headerBounds.top, 2f)
    }

    /** Inspect rendered pixels after each clock step, not just the settled semantics tree. */
    @Test fun changingHeightKeepsHeaderVisibleEveryFrame() {
        install()
        rule.mainClock.autoAdvance = false
        checkTransitions(listOf(520.0, 260.0, 580.0, 320.0).map { PresentationDetent.height(it) })
    }

    /**
     * The detent is a preference contributed by the presented content, and the content is only rendered
     * once the presentation has been laid out. Until it arrives the detent falls back to `.large`, so the
     * sheet must stay hidden rather than draw itself at that fallback height and then collapse to the real
     * one. Once the sheet has been drawn it must not disappear again, and while it slides up from the
     * bottom its visible top edge must never move back down.
     */
    @Test fun fixedHeightSheetOpensWithoutFlashingAtFallbackDetent() {
        presented.value = false
        detent.value = PresentationDetent.height(260.0)
        setSheetContent(fullScreen = false)
        rule.mainClock.autoAdvance = false
        rule.runOnUiThread { presented.value = true }
        val sheetTops = ArrayList<Int?>()
        repeat(40) {
            rule.mainClock.advanceTimeByFrame()
            rule.waitForIdle()
            sheetTops.add(topmostSheetRow())
        }
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        Thread.sleep(300)
        val settled = topmostSheetRow()
        assertNotNull("The settled sheet must be drawn", settled)
        val tolerance = (8 * rule.activity.resources.displayMetrics.density).toInt()
        var previous: Int? = null
        for ((frame, top) in sheetTops.withIndex()) {
            val before = previous
            if (before != null) {
                assertNotNull("frame $frame: the sheet disappeared after it had been drawn. " +
                    "Top edge per frame: $sheetTops", top)
                assertTrue("frame $frame: the sheet's top edge moved down to y=$top from y=$before while " +
                    "opening, so it was first shown at the fallback detent. Top edge per frame: $sheetTops",
                    top!! <= before + tolerance)
            }
            if (top != null) previous = top
        }
    }

    @Test fun standardDetentsKeepHeaderVisibleEveryFrame() {
        install()
        checkTransitions(listOf(PresentationDetent.medium, PresentationDetent.large,
            PresentationDetent.fraction(0.4), PresentationDetent.fraction(0.8), PresentationDetent.height(260.0)))
    }

    @Test fun fullScreenCoverKeepsStableLayoutBoundsWhileOpening() {
        presented.value = false
        setSheetContent(fullScreen = true)
        rule.mainClock.autoAdvance = false
        rule.runOnUiThread { presented.value = true }
        repeat(40) {
            rule.mainClock.advanceTimeByFrame()
            rule.waitForIdle()
        }
        rule.mainClock.autoAdvance = true
        rule.runOnIdle {
            assertEquals("The opening translation must not resize the safe area: $presentationFrames",
                1, presentationFrames.size)
        }
    }

    @Test fun fullScreenCoverKeepsHeaderVisible() {
        install(fullScreen = true)
        checkTransitions(listOf(PresentationDetent.height(520.0), PresentationDetent.medium))
        rule.runOnIdle { presented.value = false }
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        assertEquals(1, dismissals.get())
    }

    @Test fun boundaryTapsBackAndReopen() {
        install()
        checkTransitions(listOf(PresentationDetent.height(520.0)))
        rule.mainClock.autoAdvance = true
        rule.onNodeWithTag("header").performTouchInput { click(androidx.compose.ui.geometry.Offset(width / 2f, 4f)) }
        assertEquals(1, clicks.get())
        InstrumentationRegistry.getInstrumentation().sendKeyDownUpSync(android.view.KeyEvent.KEYCODE_BACK)
        rule.waitForIdle()
        assertFalse(presented.value)
        assertEquals(1, dismissals.get())
        rule.runOnIdle { presented.value = true }
        rule.waitForIdle()
        Thread.sleep(80)
        assertHeaderVisible("reopened")
    }

    @Test fun rotationRetainsOpenSheetAndInput() {
        mode.value = "input"
        query.value = "retained value"
        install()
        val originalActivity = rule.activity
        val originalOrientation = rule.activity.requestedOrientation
        try {
            for (orientation in listOf(android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE,
                android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT)) {
                rule.runOnUiThread { rule.activity.requestedOrientation = orientation }
                val expected = if (orientation == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE)
                    android.content.res.Configuration.ORIENTATION_LANDSCAPE else android.content.res.Configuration.ORIENTATION_PORTRAIT
                rule.waitUntil(5000) { rule.activity.resources.configuration.orientation == expected }
                rule.waitForIdle()
                Thread.sleep(300)
                assertTrue(originalActivity === rule.activity)
                assertTrue(presented.value)
                rule.onNodeWithTag("input").assertTextContains("retained value")
                assertHeaderVisible("rotation-$orientation")
            }
        } finally {
            rule.runOnUiThread { rule.activity.requestedOrientation = originalOrientation }
        }
    }

    @Test fun dragDismissalAndReopen() {
        install()
        rule.onNodeWithTag("header").performTouchInput {
            swipe(center, center + androidx.compose.ui.geometry.Offset(0f, 1000f), 300)
        }
        rule.waitForIdle()
        assertFalse("Dragging down must dismiss the sheet", presented.value)
        assertEquals(1, dismissals.get())
        rule.runOnIdle { presented.value = true }
        rule.waitForIdle()
        Thread.sleep(80)
        assertHeaderVisible("drag-reopened")
    }

    @Test fun predictiveBackOverflowDoesNotChangeListGeometryOrScrollRange() {
        mode.value = "list"
        detent.value = PresentationDetent.height(400.0)
        setSheetContent(false)
        rule.waitForIdle()
        val initial = requireNotNull(scrollGeometry)
        val height = contentBounds.height.toDouble() / rule.density.density
        assertEquals(height, initial.containerSize.height, 0.5)
        assertEquals(height, initial.visibleRect.size.height, 0.5)
        assertEquals(0.0, initial.contentInsets.bottom, 0.5)

        rule.onNode(hasScrollToIndexAction()).performScrollToIndex(99)
        rule.waitForIdle()
        val end = requireNotNull(scrollGeometry)
        assertTrue(end.contentOffset.y > initial.contentOffset.y)
        assertEquals(end.contentSize.height + end.contentInsets.bottom, end.contentOffset.y + height, 1.0)
    }

    @Test fun predictiveBackExtendsScrollViewWithoutChangingGeometryOrScrollRange() {
        mode.value = "scrollView"
        detent.value = PresentationDetent.height(400.0)
        setSheetContent(false)
        rule.waitForIdle()
        val scroller = rule.onNode(SemanticsMatcher.keyIsDefined(SemanticsProperties.VerticalScrollAxisRange))
        val height = contentBounds.height.toDouble() / rule.density.density
        val initial = requireNotNull(scrollGeometry)
        assertTrue(scroller.fetchSemanticsNode().size.height > contentBounds.height)
        assertEquals(height, initial.containerSize.height, 0.5)
        assertEquals(1200.0, initial.contentSize.height, 0.5)

        scroller.performSemanticsAction(androidx.compose.ui.semantics.SemanticsActions.ScrollBy) {
            it(0f, 1200f * rule.density.density)
        }
        rule.waitForIdle()
        val end = requireNotNull(scrollGeometry)
        assertEquals(end.contentSize.height + end.contentInsets.bottom, end.contentOffset.y + height, 1.0)
    }

    @Test fun bottomAnchorExcludesRowsRenderedBelowTheSheet() {
        mode.value = "list"
        detent.value = PresentationDetent.height(400.0)
        setSheetContent(false)
        rule.onNode(hasScrollToIndexAction()).performTouchInput { swipeUp(durationMillis = 800) }
        rule.waitForIdle()
        val geometry = requireNotNull(scrollGeometry)
        val rowHeight = geometry.contentSize.height / 100
        val row = requireNotNull(bottomRow)
        val bottom = geometry.contentOffset.y + geometry.containerSize.height
        assertTrue("Row $row should intersect the bottom edge at $bottom", row * rowHeight < bottom + 0.5 &&
            (row + 1) * rowHeight >= bottom - 0.5)
    }

    @Test fun scrollAndContentGrowthDoNotClipHeader() {
        mode.value = "scroll"
        install()
        rule.runOnIdle { rowCount.value = 60 }
        checkTransitions(listOf(PresentationDetent.height(520.0), PresentationDetent.height(320.0)))
        rule.mainClock.autoAdvance = true
        rule.onNodeWithTag("rows").performTouchInput { swipeUp() }
        rule.waitForIdle()
        Thread.sleep(80)
        assertHeaderVisible("scrolled")
        assertTrue(presented.value)
    }

    @Test fun keyboardBackKeepsSheetThenDismissesIt() {
        checkKeyboardBack(PresentationDetent.large)
    }

    @Test fun keyboardBackRestoresFixedHeightSheet() {
        checkKeyboardBack(PresentationDetent.height(260.0))
    }

    private fun checkKeyboardBack(height: PresentationDetent) {
        mode.value = "input"
        detent.value = height
        install()
        val initialHeight = contentBounds.height
        rule.onNodeWithTag("input").performClick().performTextInput("typed text")
        rule.waitForIdle()
        Thread.sleep(400)
        assertEquals("typed text", query.value)
        assertHeaderVisible("keyboard-shown")
        InstrumentationRegistry.getInstrumentation().sendKeyDownUpSync(android.view.KeyEvent.KEYCODE_BACK)
        rule.waitForIdle()
        assertTrue("First Back should hide the keyboard", presented.value)
        Thread.sleep(400)
        assertHeaderVisible("keyboard-hidden")
        assertEquals(initialHeight, contentBounds.height, 2f)
        InstrumentationRegistry.getInstrumentation().sendKeyDownUpSync(android.view.KeyEvent.KEYCODE_BACK)
        rule.waitForIdle()
        assertFalse(presented.value)
    }

    @Test fun nestedSheetDismissalPreservesParent() {
        install()
        rule.runOnIdle { nested.value = true }
        rule.onNodeWithTag("nested").assertIsDisplayed()
        InstrumentationRegistry.getInstrumentation().sendKeyDownUpSync(android.view.KeyEvent.KEYCODE_BACK)
        rule.waitForIdle()
        assertFalse(nested.value)
        assertTrue(presented.value)
        Thread.sleep(80)
        assertHeaderVisible("nested-dismissed")
    }

    @Test fun nativeWebViewSurvivesHeightChanges() {
        mode.value = "native"
        install()
        val original = webView
        assertTrue(original != null)
        // Compose idleness does not include WebView's renderer. Finish initial rendering
        // before pausing the clock to inspect individual height-change frames.
        rule.waitUntil(10_000) { webContentReady.get() }
        assertHeaderVisible("native-ready")
        checkTransitions(listOf(PresentationDetent.height(520.0), PresentationDetent.height(320.0)))
        assertTrue("Native view must retain its identity", original === webView)
        rule.mainClock.autoAdvance = true
        rule.onNodeWithTag("web").assertIsDisplayed()
        rule.runOnIdle { mode.value = "plain" }
        rule.waitForIdle()
        rule.runOnUiThread { original?.destroy() }
    }

    @Test fun repeatedUpdatesSettleWithoutRedrawLoop() {
        mode.value = "updates"
        install()
        rule.mainClock.autoAdvance = false
        repeat(30) {
            rule.runOnUiThread { ticks.value = it; detent.value = PresentationDetent.height(if (it % 2 == 0) 520.0 else 320.0) }
            rule.mainClock.advanceTimeByFrame()
        }
        rule.mainClock.autoAdvance = true
        rule.waitForIdle()
        Thread.sleep(150)
        assertHeaderVisible("updates-settled")
        val oldCompositions = compositions.get()
        val oldDraws = draws.get()
        Thread.sleep(350)
        rule.waitForIdle()
        assertEquals("No continuous recomposition after updates stop", oldCompositions, compositions.get())
        assertEquals("No continuous redraw after updates stop", oldDraws, draws.get())
    }

    private fun checkTransitions(values: kotlin.collections.List<PresentationDetent>) {
        rule.mainClock.autoAdvance = false
        for ((step, value) in values.withIndex()) {
            rule.runOnUiThread { detent.value = value }
            repeat(6) { frame ->
                rule.mainClock.advanceTimeByFrame()
                // Drawing runs outside the controlled Compose clock. captureToImage below
                // waits for drawing without advancing the paused composition clock.
                rule.waitForIdle()
                assertHeaderVisible("detent-$step-frame-$frame")
            }
        }
    }

    private fun assertHeaderVisible(label: String) {
        val bounds = headerBounds
        // Capture the header from its owning dialog window after drawing has completed.
        // Window-relative layout bounds cannot index a device-wide screenshot reliably.
        val bitmap = rule.onNodeWithTag("header").captureToImage().asAndroidBitmap()
        val x = 20.coerceAtMost(bitmap.width - 1)
        val y = bitmap.height / 2
        val pixel = bitmap.getPixel(x, y)
        val visible = android.graphics.Color.green(pixel) > 220 &&
            android.graphics.Color.red(pixel) < 40 && android.graphics.Color.blue(pixel) < 40
        if (!visible) {
            val file = File(InstrumentationRegistry.getInstrumentation().targetContext.getExternalFilesDir(null), "$label.png")
            FileOutputStream(file).use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        }
        bitmap.recycle()
        assertTrue("$label: header clipped at local ($x,$y), window bounds=$bounds, pixel=${pixel.toUInt().toString(16)}", visible)
    }
}
