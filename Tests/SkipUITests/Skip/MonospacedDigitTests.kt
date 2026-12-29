// Copyright 2026 Skip
package skip.ui

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.text.TextLayoutResult
import org.junit.Assert.*
import org.junit.Test

/**
 * `monospacedDigit()` gives digits one advance width through the OpenType `tnum` feature, so numbers that change
 * don't shift the text around them. These tests read the style each `Text` is laid out with.
 */
@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class MonospacedDigitTests {
    @get:org.junit.Rule val rule = createAndroidComposeRule<ComponentActivity>()

    @Test fun textModifier() {
        assertEquals("tnum", layout(Text(verbatim = "10:42").monospacedDigit()).layoutInput.style.fontFeatureSettings)
    }

    @Test fun fontModifier() {
        val text = Text(verbatim = "10:42").font(Font.body.monospacedDigit())
        assertEquals("tnum", layout(text).layoutInput.style.fontFeatureSettings)
    }

    @Test fun inactiveFontModifier() {
        val text = Text(verbatim = "10:42").font(Font.body.monospacedDigit().monospacedDigit(false))
        assertNull(layout(text).layoutInput.style.fontFeatureSettings)
    }

    @Test fun viewModifierReachesNestedText() {
        val view = ComposeView { context -> Text(verbatim = "10:42").Compose(context.content(modifier = Modifier.testTag("text"))) }
            .monospacedDigit()
        assertEquals("tnum", layout(view, tagged = false).layoutInput.style.fontFeatureSettings)
    }

    @Test fun keepsFontAndWeight() {
        val style = layout(Text(verbatim = "10:42").font(Font.title).bold().monospacedDigit()).layoutInput.style
        assertEquals("tnum", style.fontFeatureSettings)
        assertEquals(androidx.compose.ui.text.font.FontWeight.Bold, style.fontWeight)
        // `.title` is drawn well above the 16sp body size
        assertTrue("title size lost: ${style.fontSize}", style.fontSize.value > 20f)
    }

    @Test fun plainTextHasNoFeature() {
        assertNull(layout(Text(verbatim = "10:42")).layoutInput.style.fontFeatureSettings)
    }

    @Test fun concatenatedRun() {
        val text = Text(verbatim = "Ends in ").plus(Text(verbatim = "10:42").monospacedDigit())
        val annotated = layout(text).layoutInput.text
        val digits = annotated.text.indexOf("10:42")
        val spans = annotated.spanStyles.filter { it.item.fontFeatureSettings == "tnum" }
        assertEquals(1, spans.size)
        assertEquals(digits, spans[0].start)
        assertEquals(annotated.text.length, spans[0].end)
    }

    /// The layout of the `Text` tagged "text": `view` itself unless `tagged` is false, when `view` tags it.
    private fun layout(view: View, tagged: Boolean = true): TextLayoutResult {
        rule.setContent {
            MaterialTheme {
                Column {
                    view.Compose(if (tagged) ComposeContext(modifier = Modifier.testTag("text")) else ComposeContext())
                }
            }
        }
        rule.waitForIdle()
        val node = rule.onNodeWithTag("text", useUnmergedTree = true).fetchSemanticsNode()
        val results = mutableListOf<TextLayoutResult>()
        val action = requireNotNull(node.config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action)
        rule.runOnUiThread { action(results) }
        return results.single()
    }
}
