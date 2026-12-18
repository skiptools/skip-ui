// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE

/// iOS's Dynamic Type, for `Font.scaling = .dynamicType`: the sizes text takes at each of the
/// person's text size settings, as iOS 26 gives them, measured on the iPhone simulator.
///
/// - The text styles (`Font.body` and the rest) are drawn at `systemSizes`, the point sizes of
///   `UIFont.preferredFont(forTextStyle:compatibleWith:)`.
/// - A custom font relative to a text style (`Font.custom(_:size:relativeTo:)`, or `relativeTo:
///   .body` when it is not given) is scaled as `UIFontMetrics.scaledValue(for:)` scales a value:
///   multiplied by that style's factor in `factors`, then rounded to a third of a point. SwiftUI
///   then rounds that to a whole point, as `UIFontMetrics.scaledFont(for:)` does; `ScaledMetric`
///   values keep the third.
/// - `Font.system(size:)` and `Font.custom(_:fixedSize:)` keep their size.
///
/// Rows follow `Font.TextStyle`'s order, columns `DynamicTypeSize`'s, from `xSmall` to
/// `accessibility5`.
enum DynamicType {
    static let systemSizes: [[Double]] = [
        [31.0, 32.0, 33.0, 34.0, 36.0, 38.0, 40.0, 44.0, 48.0, 52.0, 56.0, 60.0], // largeTitle
        [25.0, 26.0, 27.0, 28.0, 30.0, 32.0, 34.0, 38.0, 43.0, 48.0, 53.0, 58.0], // title
        [19.0, 20.0, 21.0, 22.0, 24.0, 26.0, 28.0, 34.0, 39.0, 44.0, 50.0, 56.0], // title2
        [17.0, 18.0, 19.0, 20.0, 22.0, 24.0, 26.0, 31.0, 37.0, 43.0, 49.0, 55.0], // title3
        [14.0, 15.0, 16.0, 17.0, 19.0, 21.0, 23.0, 28.0, 33.0, 40.0, 47.0, 53.0], // headline
        [12.0, 13.0, 14.0, 15.0, 17.0, 19.0, 21.0, 25.0, 30.0, 36.0, 42.0, 49.0], // subheadline
        [14.0, 15.0, 16.0, 17.0, 19.0, 21.0, 23.0, 28.0, 33.0, 40.0, 47.0, 53.0], // body
        [13.0, 14.0, 15.0, 16.0, 18.0, 20.0, 22.0, 26.0, 32.0, 38.0, 44.0, 51.0], // callout
        [12.0, 12.0, 12.0, 13.0, 15.0, 17.0, 19.0, 23.0, 27.0, 33.0, 38.0, 44.0], // footnote
        [11.0, 11.0, 11.0, 12.0, 14.0, 16.0, 18.0, 22.0, 26.0, 32.0, 37.0, 43.0], // caption
        [11.0, 11.0, 11.0, 11.0, 13.0, 15.0, 17.0, 20.0, 24.0, 29.0, 34.0, 40.0], // caption2
    ]

    /// `UIFontMetrics`'s factors, which are whole numbers over a number for each style.
    static let factors: [[Double]] = [
        [38.0, 39.0, 40.0, 41.0, 43.0, 46.0, 48.0, 52.0, 57.0, 61.0, 66.0, 70.0].map { $0 / 41.0 }, // largeTitle
        [31.0, 32.0, 33.0, 34.0, 36.0, 38.0, 41.0, 46.0, 51.0, 57.0, 61.0, 68.0].map { $0 / 34.0 }, // title
        [24.0, 25.0, 26.0, 28.0, 30.0, 32.0, 34.0, 41.0, 47.0, 52.0, 59.0, 66.0].map { $0 / 28.0 }, // title2
        [22.0, 23.0, 24.0, 25.0, 28.0, 30.0, 32.0, 38.0, 44.0, 51.0, 58.0, 65.0].map { $0 / 25.0 }, // title3
        [19.0, 20.0, 21.0, 22.0, 24.0, 26.0, 29.0, 34.0, 40.0, 48.0, 51.0, 62.0].map { $0 / 22.0 }, // headline
        [16.0, 18.0, 19.0, 20.0, 22.0, 24.0, 26.0, 31.0, 36.0, 43.0, 50.0, 58.0].map { $0 / 20.0 }, // subheadline
        [19.0, 20.0, 21.0, 22.0, 24.0, 26.0, 29.0, 34.0, 40.0, 48.0, 56.0, 62.0].map { $0 / 22.0 }, // body
        [18.0, 19.0, 20.0, 21.0, 23.0, 25.0, 28.0, 32.0, 39.0, 46.0, 52.0, 60.0].map { $0 / 21.0 }, // callout
        [16.0, 16.0, 16.0, 18.0, 20.0, 22.0, 24.0, 29.0, 33.0, 40.0, 46.0, 52.0].map { $0 / 18.0 }, // footnote
        [13.0, 13.0, 13.0, 16.0, 19.0, 21.0, 23.0, 27.0, 32.0, 39.0, 44.0, 51.0].map { $0 / 16.0 }, // caption
        [13.0, 13.0, 13.0, 13.0, 18.0, 20.0, 22.0, 25.0, 29.0, 35.0, 41.0, 48.0].map { $0 / 13.0 }, // caption2
    ]

    /// The point size of the text style `style` at the text size `size`.
    static func systemSize(_ style: Font.TextStyle, at size: DynamicTypeSize) -> Double {
        return systemSizes[style.rawValue][size.rawValue]
    }

    /// `value` scaled relative to `style` at the text size `size`, as `UIFontMetrics.scaledValue(for:)`.
    static func scaledValue(_ value: Double, relativeTo style: Font.TextStyle, at size: DynamicTypeSize) -> Double {
        let scaled = value * factors[style.rawValue][size.rawValue]
        return roundHalfUp(scaled * 3.0) / 3.0
    }

    /// The point size of a custom font of `size` points relative to `style`, as SwiftUI draws it.
    static func fontSize(_ size: Double, relativeTo style: Font.TextStyle, at typeSize: DynamicTypeSize) -> Double {
        return roundHalfUp(scaledValue(size, relativeTo: style, at: typeSize))
    }

    /// Rounds halves up, as iOS does. (`rounded()` becomes Kotlin's `round`, which rounds them to even.)
    private static func roundHalfUp(_ value: Double) -> Double {
        return Double(Int(value + 0.5))
    }
}

#endif
