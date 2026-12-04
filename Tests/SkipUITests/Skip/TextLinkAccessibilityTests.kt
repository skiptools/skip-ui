// Copyright 2026 Skip
package skip.ui

import android.text.Spanned
import android.text.style.ClickableSpan
import android.text.style.URLSpan
import android.view.ViewGroup
import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.text.AnnotatedString
import org.junit.Assert.*
import org.junit.Test

/**
 * TalkBack activates `Text` links through the `ClickableSpan`s on the text of the node's `AccessibilityNodeInfo`,
 * and those links must go through the `openURL` environment action. Compose builds those spans from the node's
 * semantics text: a `UrlAnnotation` becomes a `URLSpan` that opens the URL itself, and a `LinkAnnotation` with a
 * listener becomes a span that calls the listener. These tests check the spans and then call the listeners.
 * (On a device, the spans in a node info only work over a live accessibility connection, like a service's or UiAutomation's, so we don't click them.)
 * See https://github.com/skiptools/skip-ui/issues/435.
 */
@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class TextLinkAccessibilityTests {
    @get:org.junit.Rule val rule = createAndroidComposeRule<ComponentActivity>()

    private val opened = mutableListOf<String>()
    private var accessibilityText: String? = null

    @Test fun markdownLinkUsesOpenURL() {
        val spans = activateLinks(markdownLinkAccessibilityFixture(isEnabled = true) { opened.add(it.absoluteString) })
        assertEquals(1, spans)
        assertEquals(listOf("example://markdown"), opened)
    }

    @Test fun attributedLinkUsesOpenURL() {
        val spans = activateLinks(attributedLinkAccessibilityFixture(isEnabled = true) { opened.add(it.absoluteString) })
        assertEquals(1, spans)
        assertEquals(listOf("example://attributed"), opened)
    }

    @Test fun disabledLinkIsNotExposed() {
        val spans = activateLinks(markdownLinkAccessibilityFixture(isEnabled = false) { opened.add(it.absoluteString) })
        assertEquals(0, spans)
        assertTrue(opened.isEmpty())
    }

    // Accessibility must see the text that `.material3Text` customization renders, not the original links
    @Test fun customizedTextReplacesLinks() {
        val view = markdownLinkAccessibilityFixture(isEnabled = true) { opened.add(it.absoluteString) }
            .material3Text { it.copy(annotatedText = AnnotatedString("Customized")) }
        val spans = activateLinks(view)
        assertEquals("Customized", accessibilityText)
        assertEquals(0, spans)
    }

    // Without `onTextLayout`, `Text` renders the plain `text`, so accessibility must see that instead of the links
    @Test fun customizedPlainTextReplacesLinks() {
        val view = markdownLinkAccessibilityFixture(isEnabled = true) { opened.add(it.absoluteString) }
            .material3Text { it.copy(text = "Plain", onTextLayout = null) }
        val spans = activateLinks(view)
        assertEquals("Plain", accessibilityText)
        assertEquals(0, spans)
    }

    /// Activates every link in the accessibility text of `view` and returns how many there were.
    private fun activateLinks(view: View): Int {
        rule.setContent {
            MaterialTheme {
                view.Compose(ComposeContext(modifier = Modifier.testTag("text")))
            }
        }
        rule.waitForIdle()
        val node = rule.onNodeWithTag("text", useUnmergedTree = true).fetchSemanticsNode()
        val composeView = requireNotNull(findComposeView(rule.activity.window.decorView))
        var count = 0
        rule.runOnUiThread {
            val info = requireNotNull(composeView.accessibilityNodeProvider?.createAccessibilityNodeInfo(node.id))
            accessibilityText = info.text?.toString()
            val text = info.text as? Spanned
            val spans = text?.getSpans(0, text.length, ClickableSpan::class.java) ?: emptyArray()
            // A URLSpan opens the URL itself, bypassing openURL
            assertTrue(spans.none { it is URLSpan })
            count = spans.size
            // Each remaining span calls its link's listener when clicked
            val links = node.config.getOrNull(SemanticsProperties.Text).orEmpty().flatMap { it.getLinkAnnotations(0, it.length) }
            assertEquals(count, links.size)
            links.forEach { (it.item as LinkAnnotation.Url).linkInteractionListener?.onClick(it.item) }
        }
        rule.waitForIdle()
        return count
    }

    private fun findComposeView(view: android.view.View): android.view.View? {
        if (view.javaClass.name.endsWith("AndroidComposeView")) return view
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                findComposeView(view.getChildAt(i))?.let { return it }
            }
        }
        return null
    }
}
