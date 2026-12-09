// Copyright 2026 Skip
package skip.ui

import android.os.Bundle
import androidx.compose.material3.Text
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.saveable.LocalSaveableStateRegistry
import androidx.compose.runtime.saveable.SaveableStateRegistry
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.util.concurrent.atomic.AtomicInteger
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class DialogSavedStateTests {
    @get:Rule val rule = createAndroidComposeRule<SheetTestActivity>()

    @Test fun sheetContentIsSavedOnlyByItsPresenter() {
        val presenter = SaveableStateRegistry(restoredValues = null, canBeSaved = { true })
        val saves = AtomicInteger()
        val saver = Saver<String, String>(save = { saves.incrementAndGet(); it }, restore = { it })

        rule.setContent {
            CompositionLocalProvider(LocalSaveableStateRegistry provides presenter) {
                SheetPresentation(Binding(get = { true }, set = {}), false, ComposeContext(), {
                    ComposeView {
                        Text(rememberSaveable(saver = saver) { "Sheet draft" })
                    }
                }, null)
            }
        }
        rule.runOnIdle {
            val initial = saves.get()
            presenter.performSave()
            assertTrue("Presenter should own the sheet draft", saves.get() > initial)

            val presenterSaves = saves.get()
            InstrumentationRegistry.getInstrumentation().callActivityOnSaveInstanceState(rule.activity, Bundle())
            assertEquals("The dialog window must not save a second copy", presenterSaves, saves.get())
        }
    }
}
