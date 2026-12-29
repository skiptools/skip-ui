// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.layout.AlignmentLine
import androidx.compose.ui.layout.VerticalAlignmentLine
import androidx.compose.ui.layout.Placeable
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.LayoutDirection
import kotlin.collections.mapOf
import kotlin.Pair
import kotlin.math.roundToInt
#endif

/// A view's measured size and horizontal alignment guides, in points.
public struct ViewDimensions: Equatable {
    public let width: CGFloat
    public let height: CGFloat
    let separatorLeading: CGFloat?
    let separatorTrailing: CGFloat?

    init(width: CGFloat, height: CGFloat, separatorLeading: CGFloat? = nil, separatorTrailing: CGFloat? = nil) {
        self.width = width
        self.height = height
        self.separatorLeading = separatorLeading
        self.separatorTrailing = separatorTrailing
    }

    public subscript(guide: HorizontalAlignment) -> CGFloat {
        switch guide {
        case HorizontalAlignment.leading: return 0.0
        case HorizontalAlignment.center: return width / 2.0
        case HorizontalAlignment.trailing: return width
        case HorizontalAlignment.listRowSeparatorLeading: return separatorLeading ?? 0.0
        case HorizontalAlignment.listRowSeparatorTrailing: return separatorTrailing ?? width
        default: return 0.0
        }
    }
}

extension View {
    /// Sets a list row's leading or trailing separator guide.
    public func alignmentGuide(_ g: HorizontalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View {
        #if SKIP
        precondition(g == HorizontalAlignment.listRowSeparatorLeading || g == HorizontalAlignment.listRowSeparatorTrailing, "Only list row separator alignment guides are supported")
        return ModifiedContent(content: self, modifier: RenderModifier { renderable, context in
            EnvironmentValues.shared._listRowSeparatorGuides?.markUsed()
            let modifier = context.modifier.layout { measurable, constraints in
                let placeable = measurable.measure(constraints)
                let isRtl = layoutDirection == LayoutDirection.Rtl
                let dimensions = ViewDimensions(width: Double(placeable.width) / Double(density), height: Double(placeable.height) / Double(density), separatorLeading: ListRowSeparatorAlignment.value(placeable: placeable, guide: HorizontalAlignment.listRowSeparatorLeading, isRtl: isRtl, density: Double(density)), separatorTrailing: ListRowSeparatorAlignment.value(placeable: placeable, guide: HorizontalAlignment.listRowSeparatorTrailing, isRtl: isRtl, density: Double(density)))
                let offset = (computeValue(dimensions) * Double(density)).roundToInt()
                let position = isRtl ? placeable.width - offset : offset
                let line = ListRowSeparatorAlignment.line(guide: g, isRtl: isRtl)
                return layout(width: placeable.width, height: placeable.height, alignmentLines: mapOf(Pair(line, position))) {
                    placeable.placeRelative(0, 0)
                }
            }
            renderable.Render(context: context.content(modifier: modifier))
        })
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func alignmentGuide(bridgedGuide: String, computeValue: @escaping (CGFloat, CGFloat, CGFloat?, CGFloat?) -> CGFloat) -> any View {
        return alignmentGuide(HorizontalAlignment(key: bridgedGuide)) { dimensions in
            computeValue(dimensions.width, dimensions.height, dimensions.separatorLeading, dimensions.separatorTrailing)
        }
    }
}

#if SKIP
/// Tells a list row whether its content sets a separator guide, so the row only reads the guides' alignment lines then.
///
/// The flag is observable so that a row laying out before its content appears, or whose content starts
/// or stops setting a guide, re-lays out and picks up the change. Otherwise the row would keep the
/// default separator position (or keep querying the lines) until an unrelated relayout.
final class ListRowSeparatorGuides {
    private let state: MutableState<Bool> = mutableStateOf(false)

    var isUsed: Bool {
        get { state.value }
        set { state.value = newValue }
    }

    /// Called during the row's content composition to record that a separator guide is set.
    func markUsed() {
        state.value = true
    }
}

/// Compose propagates these lines from nested row content without changing its layout.
final class ListRowSeparatorAlignment {
    private static let leading: VerticalAlignmentLine = VerticalAlignmentLine { old, new in min(old, new) }
    private static let trailing: VerticalAlignmentLine = VerticalAlignmentLine { old, new in max(old, new) }
    private static let leadingRtl: VerticalAlignmentLine = VerticalAlignmentLine { old, new in max(old, new) }
    private static let trailingRtl: VerticalAlignmentLine = VerticalAlignmentLine { old, new in min(old, new) }

    static func line(guide: HorizontalAlignment, isRtl: Bool) -> VerticalAlignmentLine {
        return guide == HorizontalAlignment.listRowSeparatorLeading ? (isRtl ? leadingRtl : leading) : (isRtl ? trailingRtl : trailing)
    }

    static func value(placeable: Placeable, guide: HorizontalAlignment, isRtl: Bool, density: Double) -> CGFloat? {
        let position = placeable[line(guide: guide, isRtl: isRtl)]
        return position == AlignmentLine.Unspecified ? nil : Double(isRtl ? placeable.width - position : position) / density
    }
}
#endif
#endif

/*
import struct CoreGraphics.CGFloat

/// A view's size and alignment guides in its own coordinate space.
///
/// This structure contains the size and alignment guides of a view.
/// You receive an instance of this structure to use in a variety of
/// layout calculations, like when you:
///
/// * Define a default value for a custom alignment guide;
///   see ``AlignmentID/defaultValue(in:)``.
/// * Modify an alignment guide on a view;
///   see ``View/alignmentGuide(_:computeValue:)-9mdoh``.
/// * Ask for the dimensions of a subview of a custom view layout;
///   see ``LayoutSubview/dimensions(in:)``.
///
/// ### Custom alignment guides
///
/// You receive an instance of this structure as the `context` parameter to
/// the ``AlignmentID/defaultValue(in:)`` method that you implement to produce
/// the default offset for an alignment guide, or as the first argument to the
/// closure you provide to the ``View/alignmentGuide(_:computeValue:)-6y3u2``
/// view modifier to override the default calculation for an alignment guide.
/// In both cases you can use the instance, if helpful, to calculate the
/// offset for the guide. For example, you could compute a default offset
/// for a custom ``VerticalAlignment`` as a fraction of the view's ``height``:
///
///     private struct FirstThirdAlignment: AlignmentID {
///         static func defaultValue(in context: ViewDimensions) -> CGFloat {
///             context.height / 3
///         }
///     }
///
///     extension VerticalAlignment {
///         static let firstThird = VerticalAlignment(FirstThirdAlignment.self)
///     }
///
/// As another example, you could use the view dimensions instance to look
/// up the offset of an existing guide and modify it:
///
///     struct ViewDimensionsOffset: View {
///         var body: some View {
///             VStack(alignment: .leading) {
///                 Text("Default")
///                 Text("Indented")
///                     .alignmentGuide(.leading) { context in
///                         context[.leading] - 10
///                     }
///             }
///         }
///     }
///
/// The example above indents the second text view because the subtraction
/// moves the second text view's leading guide in the negative x direction,
/// which is to the left in the view's coordinate space. As a result,
/// SkipUI moves the second text view to the right, relative to the first
/// text view, to keep their leading guides aligned:
///
/// ![A screenshot of two strings. The first says Default and the second,
/// which appears below the first, says Indented. The left side of the second
/// string appears horizontally offset to the right from the left side of the
/// first string by about the width of one character.](ViewDimensions-1-iOS)
///
/// ### Layout direction
///
/// The discussion above describes a left-to-right language environment,
/// but you don't change your guide calculation to operate in a right-to-left
/// environment. SkipUI moves the view's origin from the left to the right side
/// of the view and inverts the positive x direction. As a result,
/// the existing calculation produces the same effect, but in the opposite
/// direction.
///
/// You can see this if you use the ``View/environment(_:_:)``
/// modifier to set the ``EnvironmentValues/layoutDirection`` property for the
/// view that you defined above:
///
///     ViewDimensionsOffset()
///         .environment(\.layoutDirection, .rightToLeft)
///
/// With no change in your guide, this produces the desired effect ---
/// it indents the second text view's right side, relative to the
/// first text view's right side. The leading edge is now on the right,
/// and the direction of the offset is reversed:
///
/// ![A screenshot of two strings. The first says Default and the second,
/// which appears below the first, says Indented. The right side of the second
/// string appears horizontally offset to the left from the right side of the
/// first string by about the width of one character.](ViewDimensions-2-iOS)
@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
public struct ViewDimensions {

    /// The view's width.
    public var width: CGFloat { get { fatalError() } }

    /// The view's height.
    public var height: CGFloat { get { fatalError() } }

    /// Gets the value of the given horizontal guide.
    ///
    /// Find the offset of a particular guide in the corresponding view by
    /// using that guide as an index to read from the context:
    ///
    ///     .alignmentGuide(.leading) { context in
    ///         context[.leading] - 10
    ///     }
    ///
    /// For information about using subscripts in Swift to access member
    /// elements of a collection, list, or, sequence, see
    /// [Subscripts](https://docs.swift.org/swift-book/LanguageGuide/Subscripts.html)
    /// in _The Swift Programming Language_.
    public subscript(guide: HorizontalAlignment) -> CGFloat { get { fatalError() } }

    /// Gets the value of the given vertical guide.
    ///
    /// Find the offset of a particular guide in the corresponding view by
    /// using that guide as an index to read from the context:
    ///
    ///     .alignmentGuide(.top) { context in
    ///         context[.top] - 10
    ///     }
    ///
    /// For information about using subscripts in Swift to access member
    /// elements of a collection, list, or, sequence, see
    /// [Subscripts](https://docs.swift.org/swift-book/LanguageGuide/Subscripts.html)
    /// in _The Swift Programming Language_.
    public subscript(guide: VerticalAlignment) -> CGFloat { get { fatalError() } }

    /// Gets the explicit value of the given horizontal alignment guide.
    ///
    /// Find the horizontal offset of a particular guide in the corresponding
    /// view by using that guide as an index to read from the context:
    ///
    ///     .alignmentGuide(.leading) { context in
    ///         context[.leading] - 10
    ///     }
    ///
    /// This subscript returns `nil` if no value exists for the guide.
    ///
    /// For information about using subscripts in Swift to access member
    /// elements of a collection, list, or, sequence, see
    /// [Subscripts](https://docs.swift.org/swift-book/LanguageGuide/Subscripts.html)
    /// in _The Swift Programming Language_.
    public subscript(explicit guide: HorizontalAlignment) -> CGFloat? { get { fatalError() } }

    /// Gets the explicit value of the given vertical alignment guide
    ///
    /// Find the vertical offset of a particular guide in the corresponding
    /// view by using that guide as an index to read from the context:
    ///
    ///     .alignmentGuide(.top) { context in
    ///         context[.top] - 10
    ///     }
    ///
    /// This subscript returns `nil` if no value exists for the guide.
    ///
    /// For information about using subscripts in Swift to access member
    /// elements of a collection, list, or, sequence, see
    /// [Subscripts](https://docs.swift.org/swift-book/LanguageGuide/Subscripts.html)
    /// in _The Swift Programming Language_.
    public subscript(explicit guide: VerticalAlignment) -> CGFloat? { get { fatalError() } }
}

@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
extension ViewDimensions : Equatable {

}

@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
extension View {

    /// Sets the view's horizontal alignment.
    ///
    /// Use `alignmentGuide(_:computeValue:)` to calculate specific offsets
    /// to reposition views in relationship to one another. You can return a
    /// constant or can use the ``ViewDimensions`` argument to the closure to
    /// calculate a return value.
    ///
    /// In the example below, the ``HStack`` is offset by a constant of 50
    /// points to the right of center:
    ///
    ///     VStack {
    ///         Text("Today's Weather")
    ///             .font(.title)
    ///             .border(.gray)
    ///         HStack {
    ///             Text("🌧")
    ///             Text("Rain & Thunderstorms")
    ///             Text("⛈")
    ///         }
    ///         .alignmentGuide(HorizontalAlignment.center) { _ in  50 }
    ///         .border(.gray)
    ///     }
    ///     .border(.gray)
    ///
    /// Changing the alignment of one view may have effects on surrounding
    /// views. Here the offset values inside a stack and its contained views is
    /// the difference of their absolute offsets.
    ///
    /// ![A view showing the two emoji offset from a text element using a
    /// horizontal alignment guide.](SkipUI-View-HAlignmentGuide.png)
    ///
    /// - Parameters:
    ///   - g: A ``HorizontalAlignment`` value at which to base the offset.
    ///   - computeValue: A closure that returns the offset value to apply to
    ///     this view.
    ///
    /// - Returns: A view modified with respect to its horizontal alignment
    ///   according to the computation performed in the method's closure.
    public func alignmentGuide(_ g: HorizontalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { return stubView() }


    /// Sets the view's vertical alignment.
    ///
    /// Use `alignmentGuide(_:computeValue:)` to calculate specific offsets
    /// to reposition views in relationship to one another. You can return a
    /// constant or can use the ``ViewDimensions`` argument to the closure to
    /// calculate a return value.
    ///
    /// In the example below, the weather emoji are offset 20 points from the
    /// vertical center of the ``HStack``.
    ///
    ///     VStack {
    ///         Text("Today's Weather")
    ///             .font(.title)
    ///             .border(.gray)
    ///
    ///         HStack {
    ///             Text("🌧")
    ///                 .alignmentGuide(VerticalAlignment.center) { _ in -20 }
    ///                 .border(.gray)
    ///             Text("Rain & Thunderstorms")
    ///                 .border(.gray)
    ///             Text("⛈")
    ///                 .alignmentGuide(VerticalAlignment.center) { _ in 20 }
    ///                 .border(.gray)
    ///         }
    ///     }
    ///
    /// Changing the alignment of one view may have effects on surrounding
    /// views. Here the offset values inside a stack and its contained views is
    /// the difference of their absolute offsets.
    ///
    /// ![A view showing the two emoji offset from a text element using a
    /// vertical alignment guide.](SkipUI-View-VAlignmentGuide.png)
    ///
    /// - Parameters:
    ///   - g: A ``VerticalAlignment`` value at which to base the offset.
    ///   - computeValue: A closure that returns the offset value to apply to
    ///     this view.
    ///
    /// - Returns: A view modified with respect to its vertical alignment
    ///   according to the computation performed in the method's closure.
    public func alignmentGuide(_ g: VerticalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { return stubView() }
}
*/
