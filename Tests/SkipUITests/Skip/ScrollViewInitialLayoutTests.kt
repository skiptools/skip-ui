// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.material3.Text as ComposeText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.State
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.layout
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.WindowInfo
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.height
import androidx.compose.ui.unit.width
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class ScrollViewInitialLayoutTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()

    @Test fun lazyHStackInitialLayout() =
        assertInitialLayout(Container.HStack, padded = false)

    @Test fun paddedLazyHStackInitialLayout() =
        assertInitialLayout(Container.HStack, padded = true)

    @Test fun lazyHGridInitialLayout() =
        assertInitialLayout(Container.HGrid, padded = false)

    @Test fun paddedLazyHGridInitialLayout() =
        assertInitialLayout(Container.HGrid, padded = true)

    @Test fun lazyVStackInitialLayout() =
        assertInitialLayout(Container.VStack, padded = false)

    @Test fun paddedLazyVStackInitialLayout() =
        assertInitialLayout(Container.VStack, padded = true)

    @Test fun lazyVGridInitialLayout() =
        assertInitialLayout(Container.VGrid, padded = false)

    @Test fun paddedLazyVGridInitialLayout() =
        assertInitialLayout(Container.VGrid, padded = true)

    @Test fun lazyHStackInsideCustomViewInitialLayout() =
        assertInitialLayout(Container.HStack, padded = false, wrapped = true)

    @Test fun paddedLazyHStackInsideCustomViewInitialLayout() =
        assertInitialLayout(Container.HStack, padded = true, wrapped = true)

    @Test fun lazyHGridInsideCustomViewInitialLayout() =
        assertInitialLayout(Container.HGrid, padded = false, wrapped = true)

    @Test fun paddedLazyHGridInsideCustomViewInitialLayout() =
        assertInitialLayout(Container.HGrid, padded = true, wrapped = true)

    @Test fun lazyVStackInsideCustomViewInitialLayout() =
        assertInitialLayout(Container.VStack, padded = false, wrapped = true)

    @Test fun paddedLazyVStackInsideCustomViewInitialLayout() =
        assertInitialLayout(Container.VStack, padded = true, wrapped = true)

    @Test fun lazyVGridInsideCustomViewInitialLayout() =
        assertInitialLayout(Container.VGrid, padded = false, wrapped = true)

    @Test fun paddedLazyVGridInsideCustomViewInitialLayout() =
        assertInitialLayout(Container.VGrid, padded = true, wrapped = true)

    @Test fun wrappedLazyHStackWithUnboundedWidth() =
        assertInitialLayout(Container.HStack, padded = true, wrapped = true, unbounded = true)

    @Test fun wrappedLazyHGridWithUnboundedWidth() =
        assertInitialLayout(Container.HGrid, padded = true, wrapped = true, unbounded = true)

    @Test fun wrappedLazyVStackWithUnboundedHeight() =
        assertInitialLayout(Container.VStack, padded = true, wrapped = true, unbounded = true)

    @Test fun wrappedLazyVGridWithUnboundedHeight() =
        assertInitialLayout(Container.VGrid, padded = true, wrapped = true, unbounded = true)

    @Test fun wrappedLazyHStackTracksViewportResize() =
        assertInitialLayout(Container.HStack, padded = false, wrapped = true, resize = true)

    @Test fun wrappedLazyVStackTracksViewportResize() =
        assertInitialLayout(Container.VStack, padded = false, wrapped = true, resize = true)

    @Test fun unboundedScrollViewContainingOrthogonalLazyContainer() {
        val content = ScrollView(content = {
            ScrollView(Axis.Set.horizontal, content = {
                LazyHStack(content = {
                    ForEach(0 until 8) { index ->
                        ComposeView { context ->
                            Box(context.modifier.size(80.dp, 40.dp).testTag("nested-cell-$index"))
                        }
                    }
                })
            }).frame(height = 40.0)
        }).fixedSize(horizontal = false, vertical = true)
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f), LocalWindowInfo provides TestWindow) {
                Box(Modifier.size(240.dp, 200.dp)) {
                    content.Compose(ComposeContext(modifier = Modifier.layout { measurable, constraints ->
                        // Even an explicit intrinsic query must stop before reaching the nested lazy layout.
                        assertTrue(measurable.maxIntrinsicHeight(constraints.maxWidth) > 0)
                        val placeable = measurable.measure(constraints)
                        layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
                    }))
                }
            }
        }
        rule.onNodeWithTag("nested-cell-0").assertIsDisplayed()
        rule.onNode(hasScrollToIndexAction()).performScrollToIndex(7)
        rule.onNodeWithTag("nested-cell-7").assertIsDisplayed()
    }

    @Test fun lazyPaddingTracksSiblingRegistrationAndScrollOwnership() {
        val showVertical = mutableStateOf(false)
        val scrollsVertical = mutableStateOf(true)
        val owner = LazyScrollLayout(true, true, mutableStateOf(IntSize(240, 200)))
        val insets = PaddingValues(start = 12.dp)

        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                val vertical = scrollsVertical.value
                Box(Modifier.size(240.dp, 200.dp).testTag("padding-root")) {
                    Column(owner.apply(
                        modifier = Modifier.fillMaxSize(),
                        state = rememberScrollState(),
                        scrollsHorizontal = true,
                        scrollsVertical = vertical,
                        enabled = true
                    ).padding(owner.parentPadding(insets, true, vertical))) {
                        // Keep the row's constraints fixed as the sibling and parent padding change.
                        Box(Modifier.size(100.dp, 40.dp)) {
                            LazyRow(
                                modifier = Modifier.fillMaxSize()
                                    .testTag("padding-row")
                                    .markLazyScrollContent(owner, vertical = false),
                                contentPadding = owner.childPadding(PaddingValues(0.dp), insets, true, vertical)
                            ) {
                                item { Box(Modifier.size(20.dp).testTag("padding-cell")) }
                            }
                        }
                        ConditionalLazyColumn(owner, showVertical)
                    }
                }
            }
        }

        fun assertPadding(childPadding: Float) {
            val rootLeft = rule.onNodeWithTag("padding-root").getUnclippedBoundsInRoot().left.value
            val rowLeft = rule.onNodeWithTag("padding-row").getUnclippedBoundsInRoot().left.value
            val cellLeft = rule.onNodeWithTag("padding-cell").getUnclippedBoundsInRoot().left.value
            assertEquals(childPadding, cellLeft - rowLeft, 0f)
            assertEquals(12f, cellLeft - rootLeft, 0f)
        }

        assertPadding(0f)
        rule.runOnIdle { showVertical.value = true }
        assertPadding(12f)
        rule.runOnIdle { showVertical.value = false }
        assertPadding(0f)
        rule.runOnIdle { scrollsVertical.value = false }
        assertPadding(12f)
        rule.runOnIdle { scrollsVertical.value = true }
        assertPadding(0f)
    }

    @Composable
    private fun ConditionalLazyColumn(owner: LazyScrollLayout, visible: State<Boolean>) {
        if (visible.value) {
            LazyColumn(Modifier.size(40.dp).markLazyScrollContent(owner, vertical = true)) {
                item { Box(Modifier.size(20.dp)) }
            }
        }
    }

    private object TestWindow : WindowInfo {
        override val isWindowFocused = true
        override val containerSize = IntSize(240, 200)
        override val containerDpSize = DpSize(240.dp, 200.dp)
    }

    private enum class Container(val horizontal: Boolean) {
        HStack(true), HGrid(true), VStack(false), VGrid(false)
    }

    private fun assertInitialLayout(
        container: Container,
        padded: Boolean,
        wrapped: Boolean = false,
        unbounded: Boolean = false,
        resize: Boolean = false,
    ) {
        val viewportSize = mutableStateOf(IntSize(240, 200))
        val heights = mutableListOf<Int>()
        val measuredCells = mutableSetOf<Int>()
        val contentPresentDuringMeasure = mutableListOf<Boolean>()
        var wrappedBodyEvaluations = 0
        var wrappedBodyEvaluationsAtFirstMeasure: Int? = null
        val cells: () -> View = {
            ForEach(0 until 8) { index ->
                ComposeView { context ->
                    Box(
                        context.modifier
                            .size(80.dp, 40.dp)
                            .testTag("cell-$index")
                            .layout { measurable, constraints ->
                                val placeable = measurable.measure(constraints)
                                measuredCells.add(index)
                                layout(placeable.width, placeable.height) {
                                    placeable.placeRelative(0, 0)
                                }
                            }
                    )
                }
            }
        }
        val lazy: View = when (container) {
            Container.HStack -> LazyHStack(spacing = 0.0, content = cells)
            Container.HGrid -> LazyHGrid(
                rows = skip.lib.arrayOf(GridItem(GridItem.Size.fixed(40.0))),
                spacing = 0.0,
                content = cells
            ).frame(height = 40.0)
            Container.VStack -> LazyVStack(spacing = 0.0, content = cells)
            Container.VGrid -> LazyVGrid(
                columns = skip.lib.arrayOf(GridItem(GridItem.Size.fixed(80.0))),
                spacing = 0.0,
                content = cells
            )
        }
        val axis = if (container.horizontal) Axis.Set.horizontal else Axis.Set.vertical
        val edges = if (container.horizontal) Edge.Set.horizontal else Edge.Set.vertical
        val scroller = ScrollView(axis, content = {
            val paddedChild = if (padded) lazy.padding(edges, 8.0) else lazy
            val child = if (resize) paddedChild.accessibilityIdentifier("lazy-viewport") else paddedChild
            if (wrapped) {
                object : View {
                    override fun body(): View {
                        wrappedBodyEvaluations++
                        return child
                    }
                }
            } else {
                child
            }
        })

        val measuredScroller = if (unbounded) {
            scroller.fixedSize(horizontal = container.horizontal, vertical = !container.horizontal)
        } else scroller
        rule.setContent {
            val window = if (unbounded) TestWindow else LocalWindowInfo.current
            CompositionLocalProvider(LocalDensity provides Density(1f), LocalWindowInfo provides window) {
                Box(Modifier.size(viewportSize.value.width.dp, viewportSize.value.height.dp)) {
                    val content = ComposeView { context ->
                        Column(modifier = context.modifier) {
                            measuredScroller.Compose(context.content(
                                modifier = Modifier
                                    .layout { measurable, constraints ->
                                        if (wrappedBodyEvaluationsAtFirstMeasure == null) {
                                            wrappedBodyEvaluationsAtFirstMeasure = wrappedBodyEvaluations
                                        }
                                        val placeable = measurable.measure(constraints)
                                        contentPresentDuringMeasure.add(0 in measuredCells)
                                        layout(placeable.width, placeable.height) {
                                            placeable.placeRelative(0, 0)
                                        }
                                    }
                                    .onSizeChanged {
                                        heights.add(it.height)
                                    }
                            ))
                            Box(
                                Modifier.size(20.dp)
                                    .testTag("below-carousel")
                            )
                        }
                    }
                    if (container.horizontal) {
                        ScrollView(content = { content }).Compose()
                    } else {
                        content.Compose()
                    }
                }
            }
        }

        rule.runOnIdle {
            assertTrue(contentPresentDuringMeasure.isNotEmpty())
            assertTrue(
                "Lazy content must be measured from the first pass",
                contentPresentDuringMeasure.all { it }
            )
            if (wrapped) {
                assertEquals(
                    "The wrapper body must be evaluated once before the first measurement",
                    1,
                    wrappedBodyEvaluationsAtFirstMeasure
                )
            }
            if (container.horizontal) {
                assertEquals(
                    "The carousel must never be measured with an empty height",
                    listOf(40),
                    heights.distinct()
                )
            }
        }
        if (container.horizontal) {
            assertEquals(
                40f,
                rule.onNodeWithTag("below-carousel")
                    .fetchSemanticsNode().boundsInRoot.top,
                0f
            )
        }

        if (resize) {
            val viewport = rule.onNodeWithTag("lazy-viewport")
            val initial = viewport.getUnclippedBoundsInRoot()
            if (container.horizontal) {
                assertEquals(240f, initial.width.value, 0f)
            } else {
                assertEquals(200f, initial.height.value, 0f)
            }
            rule.runOnIdle { viewportSize.value = IntSize(160, 160) }
            val resized = viewport.getUnclippedBoundsInRoot()
            if (container.horizontal) {
                assertEquals(160f, resized.width.value, 0f)
            } else {
                assertEquals(160f, resized.height.value, 0f)
            }
        }
        rule.onNode(hasScrollToIndexAction()).performScrollToIndex(7)
        rule.onNodeWithTag("cell-7").assertIsDisplayed()
    }

    @Test fun childBodyUsesScrollEnvironmentWithoutReevaluatingScrollView() {
        val value = mutableStateOf(0)
        val validEnvironments = mutableListOf<Boolean>()
        var contentEvaluations = 0
        var bodyEvaluations = 0

        val child = object : View {
            override fun body(): View = ComposeBuilder { context ->
                bodyEvaluations++
                val current = value.value
                val environment = EnvironmentValues.shared
                validEnvironments.add(
                    environment._scrollViewAxes == Axis.Set.vertical &&
                        environment._registerScrollTarget != null
                )
                ComposeText(
                    current.toString(),
                    modifier = context.modifier.testTag("stateful-child")
                )
                ComposeResult.ok
            }
        }
        val scroller = ScrollView(content = {
            ComposeBuilder { context ->
                if (EnvironmentValues.shared._scrollViewAxes != Axis.Set.vertical) {
                    contentEvaluations++
                }
                child.Compose(context)
                ComposeResult.ok
            }
        })

        rule.setContent {
            Box(Modifier.size(240.dp, 200.dp)) {
                scroller.Compose()
            }
        }

        var initialContentEvaluations = 0
        var initialBodyEvaluations = 0
        rule.runOnIdle {
            assertTrue(validEnvironments.isNotEmpty())
            assertTrue(validEnvironments.all { it })
            initialContentEvaluations = contentEvaluations
            initialBodyEvaluations = bodyEvaluations
            value.value = 1
        }

        rule.onNodeWithTag("stateful-child").assertTextEquals("1")
        rule.runOnIdle {
            assertEquals(initialContentEvaluations, contentEvaluations)
            assertTrue(bodyEvaluations > initialBodyEvaluations)
            assertTrue(validEnvironments.all { it })
        }
    }
}
