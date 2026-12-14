// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test

@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class ScrollViewInitialLayoutTests {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()

    @Test fun lazyCarouselHasItsContentHeightFromFirstLayout() {
        assertInitialLayout(padded = false)
    }

    @Test fun paddedLazyCarouselHasItsContentHeightFromFirstLayout() {
        assertInitialLayout(padded = true)
    }

    private fun assertInitialLayout(padded: Boolean) {
        val heights = mutableListOf<Int>()
        val stack = LazyHStack(spacing = 0.0, content = {
            ForEach(0 until 8) { index ->
                ComposeView { context ->
                    Box(
                        context.modifier
                            .size(80.dp, 40.dp)
                            .testTag("cell-$index")
                    )
                }
            }
        })
        val carouselContent: View =
            if (padded) stack.padding(Edge.Set.horizontal, 8.0) else stack
        val carousel = ScrollView(Axis.Set.horizontal, content = {
            carouselContent
        })

        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                Box(Modifier.size(240.dp, 200.dp)) {
                    ScrollView(content = {
                        ComposeView { context ->
                            Column(modifier = context.modifier) {
                                carousel.Compose(context.content(
                                    modifier = Modifier.onSizeChanged {
                                        heights.add(it.height)
                                    }
                                ))
                                Box(
                                    Modifier.size(20.dp)
                                        .testTag("below-carousel")
                                )
                            }
                        }
                    }).Compose()
                }
            }
        }

        rule.runOnIdle {
            assertEquals(
                "The carousel must never be measured with an empty height",
                listOf(40),
                heights.distinct()
            )
        }
        assertEquals(
            40f,
            rule.onNodeWithTag("below-carousel")
                .fetchSemanticsNode().boundsInRoot.top,
            0f
        )

        rule.onNode(hasScrollToIndexAction()).performScrollToIndex(7)
        rule.onNodeWithTag("cell-7").assertIsDisplayed()
    }
}
