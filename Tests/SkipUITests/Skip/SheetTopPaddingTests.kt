// Copyright 2026 Skip
package skip.ui

import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test

@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class SheetTopPaddingTests {
    @get:Rule val rule = createComposeRule()

    @Test fun bottomChangesDoNotRecomposeTheTopPaddingReader() {
        // Model Android's shared snapshot state for all edges of an inset.
        val edges = mutableStateOf(32 to 0)
        val insets = object : WindowInsets by WindowInsets(0, 0, 0, 0) {
            override fun getTop(density: Density) = edges.value.first
            override fun getBottom(density: Density) = edges.value.second
        }
        var compositions = 0
        var padding = 0.dp
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(2f)) {
                val top = sheetTopPadding(insets)
                SideEffect {
                    padding = top
                    compositions++
                }
            }
        }

        val initial = rule.runOnIdle {
            assertEquals(16.dp, padding)
            compositions
        }
        for (bottom in listOf(320, 800, 0)) {
            rule.runOnIdle { edges.value = 32 to bottom }
            rule.runOnIdle { assertEquals(initial, compositions) }
        }
        rule.runOnIdle { edges.value = 64 to 0 }
        rule.runOnIdle { assertEquals(32.dp, padding) }
    }
}
