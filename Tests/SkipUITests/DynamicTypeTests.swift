// Copyright 2023–2026 Skip
import SwiftUI
import XCTest

#if SKIP
/// `Font.scaling = .dynamicType`'s sizes, against what iOS 26 draws on the iPhone simulator.
final class DynamicTypeTests: XCTestCase {
    func testFontScaleMatching() {
        XCTAssertEqual(DynamicTypeSize.matching(fontScale: 0.85), DynamicTypeSize.small)
        XCTAssertEqual(DynamicTypeSize.matching(fontScale: 1.0), DynamicTypeSize.large)
        XCTAssertEqual(DynamicTypeSize.matching(fontScale: 1.15), DynamicTypeSize.xLarge)
        XCTAssertEqual(DynamicTypeSize.matching(fontScale: 1.3), DynamicTypeSize.xxLarge)
        XCTAssertEqual(DynamicTypeSize.matching(fontScale: 1.5), DynamicTypeSize.xxxLarge)
        XCTAssertEqual(DynamicTypeSize.matching(fontScale: 1.8), DynamicTypeSize.accessibility1)
        XCTAssertEqual(DynamicTypeSize.matching(fontScale: 2.0), DynamicTypeSize.accessibility2)
    }

    func testSystemSizes() {
        // UIFont.preferredFont(forTextStyle:compatibleWith:).pointSize
        XCTAssertEqual(DynamicType.systemSize(Font.TextStyle.body, at: DynamicTypeSize.large), 17.0)
        XCTAssertEqual(DynamicType.systemSize(Font.TextStyle.body, at: DynamicTypeSize.xxLarge), 21.0)
        XCTAssertEqual(DynamicType.systemSize(Font.TextStyle.largeTitle, at: DynamicTypeSize.accessibility5), 60.0)
        XCTAssertEqual(DynamicType.systemSize(Font.TextStyle.caption2, at: DynamicTypeSize.xSmall), 11.0)
        XCTAssertEqual(DynamicType.systemSize(Font.TextStyle.footnote, at: DynamicTypeSize.accessibility1), 23.0)
    }

    func testScaledValues() {
        // UIFontMetrics(forTextStyle: .body).scaledValue(for:compatibleWith: xxLarge)
        XCTAssertEqual(DynamicType.scaledValue(17.0, relativeTo: Font.TextStyle.body, at: DynamicTypeSize.xxLarge), 20.0, accuracy: 0.0001)
        XCTAssertEqual(DynamicType.scaledValue(10.0, relativeTo: Font.TextStyle.body, at: DynamicTypeSize.xxLarge), 35.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(DynamicType.scaledValue(60.0, relativeTo: Font.TextStyle.body, at: DynamicTypeSize.xxLarge), 71.0, accuracy: 0.0001)
        XCTAssertEqual(DynamicType.scaledValue(17.0, relativeTo: Font.TextStyle.body, at: DynamicTypeSize.accessibility1), 79.0 / 3.0, accuracy: 0.0001)
    }

    func testCustomFontSizes() {
        // SwiftUI's Font.custom(_:size:relativeTo:), measured from rendered text
        XCTAssertEqual(DynamicType.fontSize(17.0, relativeTo: Font.TextStyle.body, at: DynamicTypeSize.xxLarge), 20.0)
        XCTAssertEqual(DynamicType.fontSize(10.0, relativeTo: Font.TextStyle.body, at: DynamicTypeSize.xxLarge), 12.0)
        XCTAssertEqual(DynamicType.fontSize(17.0, relativeTo: Font.TextStyle.body, at: DynamicTypeSize.accessibility1), 26.0)
        XCTAssertEqual(DynamicType.fontSize(15.5, relativeTo: Font.TextStyle.body, at: DynamicTypeSize.large), 16.0)
        XCTAssertEqual(DynamicType.fontSize(12.4, relativeTo: Font.TextStyle.caption2, at: DynamicTypeSize.xLarge), 17.0)
        XCTAssertEqual(DynamicType.fontSize(50.0, relativeTo: Font.TextStyle.title2, at: DynamicTypeSize.xSmall), 43.0)
        XCTAssertEqual(DynamicType.fontSize(17.0, relativeTo: Font.TextStyle.largeTitle, at: DynamicTypeSize.accessibility5), 29.0)
    }
}
#endif
