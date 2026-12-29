// Copyright 2026 Skip
import Foundation
import SwiftUI
import XCTest

#if SKIP
import android.content.ContentResolver
import android.os.ParcelFileDescriptor
import android.provider.Settings
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.test.platform.app.InstrumentationRegistry

/// The time picker's AM/PM selector changes the bound date's hour and nothing else.
///
/// material3 1.5 turned on a new AM/PM toggle (`isUpdatedTimepickerToggleEnabled`).
final class TimePickerTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()
    private var previousTimeFormat: String? = nil

    /// Use a 12-hour clock, so the time picker shows an AM/PM selector.
    override func setUp() {
        super.setUp()
        previousTimeFormat = Settings.System.getString(contentResolver(), Settings.System.TIME_12_24)
        setTimeFormat("12")
    }

    override func tearDown() {
        setTimeFormat(previousTimeFormat)
        super.tearDown()
    }

    func testAmPmToggleChangesBoundTime() throws {
        composeRule.setContent { TimePickerFixture().Compose() }
        composeRule.onNodeWithText("Bound: \(TimePickerFixture.morning)").assertExists()
        let timeButton = composeRule.onNode(hasClickAction().and(hasAnyAncestor(hasTestTag("time-picker"))))
        timeButton.performClick()
        composeRule.waitForIdle()

        // Material3's own period label, from its resources so the test doesn't depend on the locale.
        let pmLabel = InstrumentationRegistry.getInstrumentation().targetContext.getString(androidx.compose.material3.R.string.m3c_time_picker_pm)
        let pm = composeRule.onNode(hasText(pmLabel).and(hasClickAction()))
        pm.performClick()
        composeRule.waitForIdle()
        // Twelve hours later on the same day: the hour changes, the date and minutes don't.
        composeRule.onNodeWithText("Bound: \(TimePickerFixture.morning + 12 * 60 * 60)").assertExists()
    }

    private func contentResolver() -> ContentResolver {
        return InstrumentationRegistry.getInstrumentation().targetContext.contentResolver
    }

    private func setTimeFormat(_ value: String?) {
        if isRobolectric {
            Settings.System.putString(contentResolver(), Settings.System.TIME_12_24, value)
        } else {
            // Writing system settings needs the shell's permission. Reading the output to its end waits for the
            // command; closing it unread makes the shell's writer fail with a broken pipe and crash the process.
            let command = value == nil ? "settings delete system time_12_24" : "settings put system time_12_24 \(value!)"
            let output = InstrumentationRegistry.getInstrumentation().uiAutomation.executeShellCommand(command)
            let stream = ParcelFileDescriptor.AutoCloseInputStream(output)
            defer { stream.close() }
            stream.readBytes()
        }
        XCTAssertEqual(Settings.System.getString(contentResolver(), Settings.System.TIME_12_24), value, "Could not set time_12_24")
    }
}

/// A time-only picker on 2026-01-15 09:30 UTC that shows its bound date in seconds since 1970.
struct TimePickerFixture: View {
    static let morning = 1768469400
    @State var date = Date(timeIntervalSince1970: TimeInterval(TimePickerFixture.morning))

    var body: some View {
        VStack {
            DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                .accessibilityIdentifier("time-picker")
            Text("Bound: \(Int(date.timeIntervalSince1970))")
        }
        .environment(\.timeZone, TimeZone(identifier: "UTC")!)
    }
}
#endif
