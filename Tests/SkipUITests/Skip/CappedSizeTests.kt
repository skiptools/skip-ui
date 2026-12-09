// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.requiredHeightIn
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.requiredWidthIn
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import org.junit.Assert.assertEquals
import org.junit.Test

@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class CappedSizeTests {
    @get:org.junit.Rule val rule = createAndroidComposeRule<ComponentActivity>()

    @Test fun maxAboveIncomingMinimumKeepsTheMinimum() = assertMatchesRequiredSizeIn(max = 200f, expected = IntSize(100, 100))

    @Test fun maxBelowIncomingMinimumLowersItToTheMax() = assertMatchesRequiredSizeIn(max = 60f, expected = IntSize(60, 60))

    /** Without a min, the incoming minimum applies as it does in `requiredWidthIn(max)` and `requiredHeightIn(max)`. */
    private fun assertMatchesRequiredSizeIn(max: Float, expected: IntSize) {
        var capped: IntSize? = null
        var required: IntSize? = null
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(1f)) {
                HuggingChildInTightParent(Modifier.cappedSizeIn(min = null, max = max, vertical = false).cappedSizeIn(min = null, max = max, vertical = true)) { capped = it }
                HuggingChildInTightParent(Modifier.requiredWidthIn(max = max.dp).requiredHeightIn(max = max.dp)) { required = it }
            }
        }
        rule.runOnIdle {
            assertEquals(expected, capped)
            assertEquals(required, capped)
        }
    }

    /** The parent is 100x100 and passes that down as the minimum; the child's content is 10x10. */
    @Composable private fun HuggingChildInTightParent(modifier: Modifier, onSize: (IntSize) -> Unit) {
        Box(Modifier.requiredSize(100.dp), propagateMinConstraints = true) {
            Box(modifier.onSizeChanged(onSize)) { Box(Modifier.size(10.dp)) }
        }
    }
}
