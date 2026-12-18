// Copyright 2026 Skip
package skip.ui

import android.os.Build
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import org.junit.Assert.assertEquals
import org.junit.Assume.assumeTrue
import org.junit.Test
import androidx.compose.ui.test.junit4.createAndroidComposeRule

/// `Modifier.blur` needs RenderEffect (API 31); below it the shadow copy would draw sharp.
@org.junit.runner.RunWith(androidx.test.ext.junit.runners.AndroidJUnit4::class)
class ShadowedTests {
    @get:org.junit.Rule val rule = createAndroidComposeRule<ComponentActivity>()

    private fun composedCopies(): Int {
        var copies = 0
        rule.setContent {
            Shadowed(ComposeContext(), Color.Black, 2.dp, 2.dp, 4.dp) { context ->
                copies++
                Box(modifier = context.modifier.size(10.dp))
            }
        }
        rule.waitForIdle()
        return copies
    }

    // Each test runs only at the API levels it covers: an emulator below 31 runs the first, Robolectric's default SDK
    // and newer devices the second.
    @Test fun noShadowCopyBelowApi31() {
        assumeTrue(Build.VERSION.SDK_INT < Build.VERSION_CODES.S)
        assertEquals(1, composedCopies())
    }

    @Test fun shadowCopyFromApi31() {
        assumeTrue(Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
        assertEquals(2, composedCopies())
    }
}
