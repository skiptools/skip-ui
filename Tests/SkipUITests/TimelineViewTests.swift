// Copyright 2026 Skip
import SwiftUI
import XCTest
import Foundation

#if SKIP
import androidx.compose.ui.test.junit4.createComposeRule

/// Verifies that `TimelineView` redraws its content at each date its schedule gives, and stops
/// when the schedule has no more dates.
final class TimelineViewTests: SkipUITestCase {
    // SKIP INSERT: @get:org.junit.Rule val composeRule = createComposeRule()

    func testRedrawsAtEachDateUntilTheScheduleEnds() throws {
        var asked = 0
        var drawn: Set<Date> = []
        composeRule.setContent {
            TimelineView(bridgedNextDate: { date in
                asked += 1
                return asked <= 3 ? date.addingTimeInterval(0.1) : nil
            }, bridgedScheduleKey: "", bridgedContent: { date in
                drawn.insert(date)
                return Text(verbatim: "\(date.timeIntervalSince1970)")
            }).Compose()
        }
        // The first draw, then one for each of the three dates.
        composeRule.waitUntil(timeoutMillis: 5000) { drawn.count == 4 }
        composeRule.mainClock.advanceTimeBy(1000)
        composeRule.waitForIdle()
        XCTAssertEqual(4, drawn.count)
        XCTAssertEqual(4, asked)
    }
}
#endif
