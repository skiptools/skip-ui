// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Text as ComposeText
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.layout
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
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

    private enum class Container(val horizontal: Boolean) {
        HStack(true), HGrid(true), VStack(false), VGrid(false)
    }

    private fun assertInitialLayout(container: Container, padded: Boolean, wrapped: Boolean = false) {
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
            val child = if (padded) lazy.padding(edges, 8.0) else lazy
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

        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                Box(Modifier.size(240.dp, 200.dp)) {
                    val content = ComposeView { context ->
                        Column(modifier = context.modifier) {
                            scroller.Compose(context.content(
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
