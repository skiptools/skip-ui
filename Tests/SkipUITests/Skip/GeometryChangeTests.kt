// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.NonRestartableComposable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Exercise the modifier's real layout callback inside a clipping scroll viewport. */
@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class GeometryChangeTests {
    @get:org.junit.Rule val rule = createAndroidComposeRule<ComponentActivity>()

    @Test fun movingClippedParentOnlyRerunsGlobalFrameObserver() {
        val x = mutableStateOf(0)
        var renders = 0
        var sizes = 0
        var insets = 0
        val widths = mutableListOf<Double>()
        val tops = mutableListOf<Double>()
        val frames = mutableListOf<Pair<Double, Double>>()
        val area = SafeArea(Rect(0f, 0f, 100f, 100f), Rect(0f, 12f, 100f, 100f))
        // Count calls to Render even when Compose could skip an ordinary child with equal inputs.
        val child = object : View, Renderable {
            @Composable @NonRestartableComposable
            override fun Render(context: ComposeContext) {
                SideEffect { renders++ }
                Box(context.modifier.size(60.dp))
            }
        }
        val view = child
            .onGeometryChangeErased(of = {
                val frame = it.frame(GlobalCoordinateSpace())
                frame.origin.x to frame.size.width
            }, action = { value: Pair<Double, Double> -> frames.add(value) })
            .onGeometryChangeErased(of = { sizes++; it.size.width }, action = { value: Double -> widths.add(value) })
            .onGeometryChangeErased(of = { insets++; it.safeAreaInsets.top }, action = { value: Double -> tops.add(value) })
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                EnvironmentValues.shared.setValues({ it.set_safeArea(area); ComposeResult.ok }) {
                    Box(Modifier.size(100.dp).clipToBounds()) {
                        Box(Modifier.offset { IntOffset(x.value, 0) }) {
                            view.Compose(ComposeContext())
                        }
                    }
                }
            }
        }
        fun counts() = listOf(renders, sizes, insets)
        val before = rule.runOnIdle {
            assertTrue(counts().all { it > 0 })
            assertEquals(1, frames.size)
            counts()
        }
        val start = frames.single().first
        val offsets = listOf(10, 30, 50, 70, 90, 110, 0)
        for (offset in offsets) {
            rule.runOnIdle { x.value = offset }
            rule.runOnIdle {
                val width = (100 - offset).coerceIn(0, 60).toDouble()
                assertEquals(width, frames.last().second, 0.0)
                if (width > 0) assertEquals(start + offset, frames.last().first, 0.0)
            }
        }
        rule.runOnIdle {
            assertEquals(offsets.size + 1, frames.size)
            assertEquals(listOf(60.0), widths)
            assertEquals(listOf(12.0), tops)
            assertEquals("Render, size and inset passes", before, counts())
        }
    }

    @Test fun movingWithinSameBucketPreservesLastDeliveredValue() {
        val x = mutableStateOf(0)
        val changes = mutableListOf<Pair<Int?, Int?>>()
        val view = Color.red.frame(width = 20.0, height = 20.0)
            .onGeometryChangeErased(of = {
                val bucket = it.frame(GlobalCoordinateSpace()).origin.x.toInt() / 10
                bucket.takeIf { it > 0 }
            }, action = { old: Int?, new: Int? -> changes.add(old to new) })
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                Box(Modifier.offset { IntOffset(x.value, 0) }) {
                    view.Compose(ComposeContext())
                }
            }
        }
        for (offset in listOf(5, 10, 15, 20, 0)) {
            rule.runOnIdle { x.value = offset }
        }
        rule.runOnIdle {
            assertEquals(listOf(null to null, null to 1, 1 to 2, 2 to null), changes)
        }
    }

    @Test fun densityChangeConvertsFixedPixelsWithCurrentDensity() {
        val density = mutableStateOf(1f)
        val observed = mutableListOf<Pair<Double, Double>>()
        val area = SafeArea(Rect(0f, 0f, 200f, 200f), Rect(0f, 12f, 200f, 200f))
        val view = Color.red.frame(width = 50.0, height = 50.0)
            .onGeometryChangeErased(of = { it.safeAreaInsets.top },
                action = { old: Double, new: Double -> observed.add(old to new) })
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(density.value)) {
                EnvironmentValues.shared.setValues({ it.set_safeArea(area); ComposeResult.ok }) {
                    view.Compose(ComposeContext())
                }
            }
        }
        rule.runOnIdle { density.value = 2f }
        rule.runOnIdle { assertEquals(listOf(12.0 to 12.0, 12.0 to 6.0), observed) }
    }

    @Test fun changedInsetsAndRemovalReachOnlyInsetObserver() {
        fun area(y: Float, top: Float) =
            SafeArea(Rect(0f, y, 100f, y + 100f), Rect(0f, y + top, 100f, y + 100f))
        val environment = mutableStateOf<SafeArea?>(area(0f, 10f))
        val changes = mutableListOf<Pair<Double, Double>>()
        var sizes = 0
        var insets = 0
        val view = Color.red.frame(width = 50.0, height = 50.0)
            .onGeometryChangeErased(of = { sizes++; it.size.width }, action = { _: Double -> })
            .onGeometryChangeErased(of = { insets++; it.safeAreaInsets.top },
                action = { old: Double, new: Double -> changes.add(old to new) })
        val content: @Composable () -> Unit = { view.Compose(ComposeContext()) }
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                EnvironmentValues.shared.setValues({ it.set_safeArea(environment.value); ComposeResult.ok }, content)
            }
        }
        val initial = rule.runOnIdle { sizes to insets }
        rule.runOnIdle { environment.value = area(20f, 10f) }
        rule.runOnIdle {
            assertEquals(initial, sizes to insets)
            environment.value = area(20f, 30f)
        }
        rule.runOnIdle { environment.value = null }
        rule.runOnIdle {
            assertEquals(listOf(10.0 to 10.0, 10.0 to 30.0, 30.0 to 0.0), changes)
            assertEquals(initial.first, sizes)
        }
    }

    @Test fun transformAndActionUseCurrentCapturesAndLastDeliveredValue() {
        val multiplier = mutableStateOf(1)
        val name = mutableStateOf("first")
        val extra = mutableStateOf(0)
        val observed = mutableListOf<Triple<String, Double, Double>>()
        rule.setContent {
            val factor = multiplier.value
            val label = name.value
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                Color.red.frame(width = 50.0, height = 50.0)
                    .onGeometryChangeErased(of = { it.size.width * factor + extra.value },
                        action = { old: Double, new: Double -> observed.add(Triple(label, old, new)) })
                    .Compose(ComposeContext())
            }
        }
        rule.runOnIdle { multiplier.value = 2 }
        rule.runOnIdle { name.value = "second" }
        rule.runOnIdle { extra.value = 3 }
        rule.runOnIdle {
            assertEquals(listOf(Triple("first", 50.0, 50.0), Triple("first", 50.0, 100.0),
                Triple("second", 100.0, 103.0)), observed)
        }
    }

    @Test fun contentHeightIgnoresScrollClippingButTracksResize() {
        val height = mutableStateOf(300.0)
        val scroll = ScrollState(0)
        val observed = mutableListOf<Double>()
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(2f)) {
                Box(Modifier.size(100.dp)) {
                    Box(Modifier.height(100.dp).verticalScroll(scroll)) {
                        Color.red.frame(width = 100.0, height = height.value)
                            .onGeometryChangeErased(of = { it.size.height }, action = { value: Double -> observed.add(value) })
                            .Compose(ComposeContext())
                    }
                }
            }
        }
        rule.runOnIdle { assertEquals(listOf(300.0), observed) }
        rule.runOnIdle { runBlocking { scroll.scrollTo(100) } }
        rule.runOnIdle {
            assertEquals("Scrolling must not change the content's measured height", listOf(300.0), observed)
            height.value = 350.0
        }
        rule.runOnIdle { assertEquals(listOf(300.0, 350.0), observed) }
    }

    /** Even fully clipped layouts must deliver size changes; movement alone is not a size change. */
    @Test fun fullyClippedContentStillReportsSizeChanges() {
        val y = mutableStateOf(200)
        val height = mutableStateOf(50.0)
        val observed = mutableListOf<Pair<Double, Double>>()
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                Box(Modifier.size(100.dp).clipToBounds()) {
                    Color.red.frame(width = 50.0, height = height.value)
                        .onGeometryChangeErased(of = { it.size.height }, action = { old: Double, new: Double -> observed.add(old to new) })
                        .Compose(ComposeContext(modifier = Modifier.offset { IntOffset(0, y.value) }))
                }
            }
        }
        rule.runOnIdle { assertEquals(listOf(50.0 to 50.0), observed); height.value = 75.0 }
        rule.runOnIdle { assertEquals(listOf(50.0 to 50.0, 50.0 to 75.0), observed); y.value = 0 }
        rule.runOnIdle { assertEquals(listOf(50.0 to 50.0, 50.0 to 75.0), observed) }
    }
}
