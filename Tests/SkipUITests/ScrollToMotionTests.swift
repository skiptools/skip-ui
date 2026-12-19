// Copyright 2023–2026 Skip
// SPDX-License-Identifier: MPL-2.0
import XCTest
@testable import SkipUI

final class ScrollToMotionTests: XCTestCase {
    func testScrollToAnimatesInsideWithAnimation() {
        XCTAssertTrue(ScrollToMotion.shouldAnimate(hasAnimation: true, disablesAnimations: false))
    }

    func testScrollToStaysInstantWithNoTransaction() {
        XCTAssertFalse(ScrollToMotion.shouldAnimate(hasAnimation: false, disablesAnimations: false))
    }

    func testScrollToStaysInstantWhenAnimationsAreDisabled() {
        XCTAssertFalse(ScrollToMotion.shouldAnimate(hasAnimation: true, disablesAnimations: true))
    }
}
