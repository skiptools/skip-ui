// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.size
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.CircularWavyProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.LinearWavyProgressIndicator
import androidx.compose.material3.ProgressIndicatorDefaults
import androidx.compose.material3.WavyProgressIndicatorDefaults
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
#endif

// SKIP @bridge
public struct ProgressView : View, Renderable {
    let value: Double?
    let total: Double?
    let label: ComposeBuilder?

    public init() {
        self.value = nil
        self.total = nil
        self.label = nil
    }

    public init(@ViewBuilder label: () -> any View) {
        self.init(value: nil, label: label)
    }

    public init(_ titleKey: LocalizedStringKey) {
        self.init(titleKey, value: nil)
    }

    public init(_ titleResource: LocalizedStringResource) {
        self.init(titleResource, value: nil)
    }

    public init(_ title: String) {
        self.init(title, value: nil)
    }

    public init(value: Double?, total: Double = 1.0) {
        self.value = value
        self.total = total
        self.label = nil
    }

    public init(value: Double?, total: Double = 1.0, @ViewBuilder label: () -> any View) {
        self.value = value
        self.total = total
        self.label = ComposeBuilder.from(label)
    }

    public init(_ titleKey: LocalizedStringKey, value: Double?, total: Double = 1.0) {
        self.init(value: value, total: total, label: { Text(titleKey) })
    }

    public init(_ titleResource: LocalizedStringResource, value: Double?, total: Double = 1.0) {
        self.init(value: value, total: total, label: { Text(titleResource) })
    }

    public init(_ title: String, value: Double?, total: Double = 1.0) {
        self.init(value: value, total: total, label: { Text(verbatim: title) })
    }

    // SKIP @bridge
    public init(value: Double?, total: Double?, bridgedLabel: (any View)?) {
        self.value = value
        self.total = total
        self.label = bridgedLabel == nil ? nil : ComposeBuilder.from { bridgedLabel! }
    }

    #if SKIP
    @Composable override func Render(context: ComposeContext) {
        var style = EnvironmentValues.shared._progressViewStyle ?? ProgressViewStyle.automatic
        if style == .automatic {
            style = value == nil ? .circular : .linear
        }
        if style == .linear {
            if let label, !EnvironmentValues.shared._labelsHidden {
                let contentContext = context.content()
                ComposeContainer(modifier: context.modifier, fillWidth: true) { modifier in
                    Column(modifier: modifier, verticalArrangement: Arrangement.spacedBy(3.dp), horizontalAlignment: androidx.compose.ui.Alignment.Start) {
                        label.Compose(context: contentContext)
                        RenderLinearProgress(context: contentContext)
                    }
                }
            } else {
                RenderLinearProgress(context: context)
            }
        } else {
            if let label, !EnvironmentValues.shared._labelsHidden {
                let contentContext = context.content()
                Column(modifier: context.modifier, verticalArrangement: Arrangement.spacedBy(4.dp), horizontalAlignment: androidx.compose.ui.Alignment.CenterHorizontally) {
                    RenderCircularProgress(context: contentContext)
                    Row(horizontalArrangement: Arrangement.spacedBy(4.dp), verticalAlignment: androidx.compose.ui.Alignment.CenterVertically) {
                        label.Compose(context: contentContext)
                    }
                }
            } else {
                RenderCircularProgress(context: context)
            }
        }
    }

    /// The completed fraction, or `nil` if indeterminate. A NaN fraction (e.g. `value: 0, total: 0`) is treated as `0`; Compose clamps infinities.
    private var fraction: Float? {
        guard let value, let total else {
            return nil
        }
        let fraction = Float(value / total)
        return fraction.isNaN() ? Float(0.0) : fraction
    }

    /// Compose hangs or crashes on a wavelength that is zero, negative, infinite, or so small that the wave path doesn't advance, so fall back to the default.
    private func wavyWavelength(_ wavelength: Dp, default defaultWavelength: Dp) -> Dp {
        return wavelength.value >= Float(1.0) && wavelength.value.isFinite() ? wavelength : defaultWavelength
    }

    @Composable private func RenderLinearProgress(context: ComposeContext) {
        let fraction = self.fraction
        let color = EnvironmentValues.shared._tint?.colorImpl() ?? ProgressIndicatorDefaults.linearColor
        let defaultWavelength = fraction == nil ? WavyProgressIndicatorDefaults.LinearIndeterminateWavelength : WavyProgressIndicatorDefaults.LinearDeterminateWavelength
        var options = Material3ProgressIndicatorOptions(modifier: Modifier.fillWidth().then(context.modifier), color: color, gapSize: ProgressIndicatorDefaults.LinearIndicatorTrackGapSize, wavelength: defaultWavelength)
        if let updateOptions = EnvironmentValues.shared._material3ProgressIndicator {
            options = updateOptions(options)
        }
        if options.wavy {
            let wavelength = wavyWavelength(options.wavelength, default: defaultWavelength)
            let waveSpeed = options.waveSpeed ?? wavelength
            if let fraction {
                LinearWavyProgressIndicator(progress: { fraction }, modifier: options.modifier, color: options.color, gapSize: options.gapSize, amplitude: options.amplitude, wavelength: wavelength, waveSpeed: waveSpeed)
            } else {
                LinearWavyProgressIndicator(modifier: options.modifier, color: options.color, gapSize: options.gapSize, amplitude: options.indeterminateAmplitude, wavelength: wavelength, waveSpeed: waveSpeed)
            }
        } else if let fraction {
            LinearProgressIndicator(progress: { fraction }, modifier: options.modifier, color: options.color, gapSize: options.gapSize)
        } else {
            LinearProgressIndicator(modifier: options.modifier, color: options.color, gapSize: options.gapSize)
        }
    }

    @Composable private func RenderCircularProgress(context: ComposeContext) {
        let fraction = self.fraction
        let color = EnvironmentValues.shared._tint?.colorImpl() ?? ProgressIndicatorDefaults.circularColor
        // Reduce size to better match SwiftUI
        let defaultWavelength = WavyProgressIndicatorDefaults.CircularWavelength
        var options = Material3ProgressIndicatorOptions(modifier: Modifier.size(20.dp), color: color, gapSize: ProgressIndicatorDefaults.CircularIndicatorTrackGapSize, wavelength: defaultWavelength)
        if let updateOptions = EnvironmentValues.shared._material3ProgressIndicator {
            options = updateOptions(options)
        }
        Box(modifier: context.modifier, contentAlignment: androidx.compose.ui.Alignment.Center) {
            if options.wavy {
                let wavelength = wavyWavelength(options.wavelength, default: defaultWavelength)
                let waveSpeed = options.waveSpeed ?? wavelength
                if let fraction {
                    CircularWavyProgressIndicator(progress: { fraction }, modifier: options.modifier, color: options.color, gapSize: options.gapSize, amplitude: options.amplitude, wavelength: wavelength, waveSpeed: waveSpeed)
                } else {
                    CircularWavyProgressIndicator(modifier: options.modifier, color: options.color, gapSize: options.gapSize, amplitude: options.indeterminateAmplitude, wavelength: wavelength, waveSpeed: waveSpeed)
                }
            } else if let fraction {
                CircularProgressIndicator(progress: { fraction }, modifier: options.modifier, color: options.color, gapSize: options.gapSize)
            } else {
                CircularProgressIndicator(modifier: options.modifier, color: options.color, gapSize: options.gapSize)
            }
        }
    }

    #else
    public var body: some View {
        stubView()
    }
    #endif
}

public struct ProgressViewStyle: RawRepresentable, Equatable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let automatic = ProgressViewStyle(rawValue: 0) // For bridging
    public static let linear = ProgressViewStyle(rawValue: 1) // For bridging
    public static let circular = ProgressViewStyle(rawValue: 2) // For bridging
}

extension View {
    public func progressViewStyle(_ style: ProgressViewStyle) -> any View {
        #if SKIP
        return environment(\._progressViewStyle, style, affectsEvaluate: false)
        #else
        return self
        #endif
    }

    #if SKIP
    /// Compose progress indicator customization.
    public func material3ProgressIndicator(_ options: @Composable (Material3ProgressIndicatorOptions) -> Material3ProgressIndicatorOptions) -> View {
        return environment(\._material3ProgressIndicator, options, affectsEvaluate: false)
    }

    // SKIP @bridge
    public func bridgedMaterial3ProgressIndicator(_ options: @escaping (Material3ProgressIndicatorOptions) -> Material3ProgressIndicatorOptions) -> View {
        return material3ProgressIndicator { options($0) }
    }
    #endif

    // SKIP @bridge
    public func progressViewStyle(bridgedStyle: Int) -> any View {
        return progressViewStyle(ProgressViewStyle(rawValue: bridgedStyle))
    }
}

#if SKIP
/// Options for the Material 3 progress indicator that renders a `ProgressView`.
///
/// When `wavy` is `true`, the `ProgressView` renders with `LinearWavyProgressIndicator` or `CircularWavyProgressIndicator`, and the `amplitude`, `indeterminateAmplitude`, `wavelength`, and `waveSpeed` options apply.
// SKIP @bridge
public struct Material3ProgressIndicatorOptions {
    /// Whether to use a Material 3 Expressive wavy progress indicator.
    // SKIP @bridge
    public var wavy = false
    /// The modifier for the indicator. For circular progress views, this defaults to a 20dp size to match SwiftUI, and the view's own modifiers apply to a surrounding container.
    public var modifier: Modifier = Modifier
    public var color: androidx.compose.ui.graphics.Color
    /// The gap between the active indicator and its track, for both standard and wavy indicators.
    public var gapSize: Dp
    /// The wave amplitude of a determinate wavy indicator for a given progress fraction.
    // SKIP @bridge
    public var amplitude: (Float) -> Float = WavyProgressIndicatorDefaults.indicatorAmplitude
    /// The wave amplitude of an indeterminate wavy indicator.
    // SKIP @bridge
    public var indeterminateAmplitude: Float = Float(1.0)
    /// The wavelength of a wavy indicator. Values below 1dp or non-finite values use the default.
    public var wavelength: Dp
    /// The speed of a wavy indicator's wave, or `nil` to move one `wavelength` per second.
    public var waveSpeed: Dp? = nil

    public func copy(
        wavy: Bool = self.wavy,
        modifier: Modifier = self.modifier,
        color: androidx.compose.ui.graphics.Color = self.color,
        gapSize: Dp = self.gapSize,
        amplitude: (Float) -> Float = self.amplitude,
        indeterminateAmplitude: Float = self.indeterminateAmplitude,
        wavelength: Dp = self.wavelength,
        waveSpeed: Dp? = self.waveSpeed
    ) -> Material3ProgressIndicatorOptions {
        return Material3ProgressIndicatorOptions(wavy: wavy, modifier: modifier, color: color, gapSize: gapSize, amplitude: amplitude, indeterminateAmplitude: indeterminateAmplitude, wavelength: wavelength, waveSpeed: waveSpeed)
    }

    // SKIP @bridge
    public var bridgedGapSize: Float {
        get { gapSize.value }
        set { gapSize = newValue.dp }
    }
    // SKIP @bridge
    public var bridgedWavelength: Float {
        get { wavelength.value }
        set { wavelength = newValue.dp }
    }
    // SKIP @bridge
    public var bridgedWaveSpeed: Float? {
        get { waveSpeed?.value }
        set { waveSpeed = newValue?.dp }
    }

    // Keep Compose types on this side of the bridge. A distinct name avoids ambiguous Lite calls to copy(wavy:).
    // SKIP @bridge
    public func bridgedCopy(wavy: Bool?, gapSize: Float?, amplitude: ((Float) -> Float)?, indeterminateAmplitude: Float?, wavelength: Float?, waveSpeed: Float?) -> Material3ProgressIndicatorOptions {
        return copy(
            wavy: wavy ?? self.wavy,
            gapSize: gapSize?.dp ?? self.gapSize,
            amplitude: amplitude ?? self.amplitude,
            indeterminateAmplitude: indeterminateAmplitude ?? self.indeterminateAmplitude,
            wavelength: wavelength?.dp ?? self.wavelength,
            waveSpeed: waveSpeed?.dp ?? self.waveSpeed
        )
    }
}
#endif

/*
import struct Foundation.Date
import class Foundation.Progress

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension ProgressView {

    /// Creates a progress view for showing continuous progress as time passes,
    /// with descriptive and current progress labels.
    ///
    /// Use this initializer to create a view that shows continuous progress
    /// within a date range. The following example initializes a progress view
    /// with a range of `start...end`, where `start` is 30 seconds in the past
    /// and `end` is 90 seconds in the future. As a result, the progress view
    /// begins at 25 percent complete. This example also provides custom views
    /// for a descriptive label (Progress) and a current value label that shows
    /// the date range.
    ///
    ///     struct ContentView: View {
    ///         let start = Date().addingTimeInterval(-30)
    ///         let end = Date().addingTimeInterval(90)
    ///
    ///         var body: some View {
    ///             ProgressView(interval: start...end,
    ///                          countsDown: false) {
    ///                 Text("Progress")
    ///             } currentValueLabel: {
    ///                 Text(start...end)
    ///              }
    ///          }
    ///     }
    ///
    /// ![A horizontal bar that represents progress, partially filled in from
    /// the leading edge. The title, Progress, appears above the bar, and the
    /// date range, 1:43 to 1:45 PM, appears below the bar. These values represent
    /// the time progress began and when it ends, given a current time of
    /// 1:44.](ProgressView-6-macOS)
    ///
    /// By default, the progress view empties as time passes from the start of
    /// the date range to the end, but you can use the `countsDown` parameter to
    /// create a progress view that fills as time passes, as the above example
    /// demonstrates.
    ///
    /// > Note: Date-relative progress views, such as those created with this
    ///   initializer, don't support custom styles.
    ///
    /// - Parameters:
    ///     - timerInterval: The date range over which the view should progress.
    ///     - countsDown: A Boolean value that determines whether the view
    ///       empties or fills as time passes. If `true` (the default), the
    ///       view empties.
    ///     - label: An optional view that describes the purpose of the progress
    ///       view.
    ///     - currentValueLabel: A view that displays the current value of the
    ///       timer.
//    public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) { fatalError() }
}

//@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
//extension ProgressView where CurrentValueLabel == DefaultDateProgressLabel {

    /// Creates a progress view for showing continuous progress as time passes,
    /// with a descriptive label.
    ///
    /// Use this initializer to create a view that shows continuous progress
    /// within a date range. The following example initializes a progress view
    /// with a range of `start...end`, where `start` is 30 seconds in the past
    /// and `end` is 90 seconds in the future. As a result, the progress view
    /// begins at 25 percent complete. This example also provides a custom
    /// descriptive label.
    ///
    ///     struct ContentView: View {
    ///         let start = Date().addingTimeInterval(-30)
    ///         let end = Date().addingTimeInterval(90)
    ///
    ///         var body: some View {
    ///             ProgressView(interval: start...end,
    ///                          countsDown: false) {
    ///                 Text("Progress")
    ///              }
    ///         }
    ///     }
    ///
    /// ![A horizontal bar that represents progress, partially filled in from
    /// the leading edge. The title, Progress, appears above the bar, and the
    /// elapsed time, 0:34, appears below the bar.](ProgressView-7-macOS)
    ///
    /// By default, the progress view empties as time passes from the start of
    /// the date range to the end, but you can use the `countsDown` parameter to
    /// create a progress view that fills as time passes, as the above example
    /// demonstrates.
    ///
    /// The progress view provided by this initializer uses a text label that
    /// automatically updates to describe the current time remaining. To provide
    /// a custom label to show the current value, use
    /// ``init(value:total:label:currentValueLabel:)`` instead.
    ///
    /// > Note: Date-relative progress views, such as those created with this
    ///   initializer, don't support custom styles.
    ///
    /// - Parameters:
    ///     - timerInterval: The date range over which the view progresses.
    ///     - countsDown: A Boolean value that determines whether the view
    ///       empties or fills as time passes. If `true` (the default), the
    ///       view empties.
    ///     - label: An optional view that describes the purpose of the progress
    ///       view.
//    public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true, @ViewBuilder label: () -> Label) { fatalError() }
//}

//@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
//extension ProgressView where Label == EmptyView, CurrentValueLabel == DefaultDateProgressLabel {

    /// Creates a progress view for showing continuous progress as time passes.
    ///
    /// Use this initializer to create a view that shows continuous progress
    /// within a date range. The following example initializes a progress view
    /// with a range of `start...end`, where `start` is 30 seconds in the past
    /// and `end` is 90 seconds in the future. As a result, the progress view
    /// begins at 25 percent complete.
    ///
    ///     struct ContentView: View {
    ///         let start = Date().addingTimeInterval(-30)
    ///         let end = Date().addingTimeInterval(90)
    ///
    ///         var body: some View {
    ///             ProgressView(interval: start...end
    ///                          countsDown: false)
    ///         }
    ///     }
    ///
    /// ![A horizontal bar that represents progress, partially filled in from
    /// the leading edge. The elapsed time, 0:34, appears below the
    /// bar.](ProgressView-8-macOS)
    ///
    /// By default, the progress view empties as time passes from the start of
    /// the date range to the end, but you can use the `countsDown` parameter to
    /// create a progress view that fills as time passes, as the above example
    /// demonstrates.
    ///
    /// The progress view provided by this initializer omits a descriptive
    /// label and provides a text label that automatically updates to describe
    /// the current time remaining. To provide custom views for these labels,
    /// use ``init(value:total:label:currentValueLabel:)`` instead.
    ///
    /// > Note: Date-relative progress views, such as those created with this
    ///   initializer, don't support custom styles.
    ///
    /// - Parameters:
    ///     - timerInterval: The date range over which the view progresses.
    ///     - countsDown: If `true` (the default), the view empties as time passes.
//    public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true) { fatalError() }
//}

@available(iOS 14.0, macOS 11.0, tvOS 14.0, watchOS 7.0, *)
extension ProgressView {

    /// Creates a progress view for visualizing the given progress instance.
    ///
    /// The progress view synthesizes a default label using the
    /// `localizedDescription` of the given progress instance.
//    public init(_ progress: Progress) where Label == EmptyView, CurrentValueLabel == EmptyView { fatalError() }
}

@available(iOS 14.0, macOS 11.0, tvOS 14.0, watchOS 7.0, *)
extension ProgressView {

    /// Creates a progress view based on a style configuration.
    ///
    /// You can use this initializer within the
    /// ``ProgressViewStyle/makeBody(configuration:)`` method of a
    /// ``ProgressViewStyle`` to create an instance of the styled progress view.
    /// This is useful for custom progress view styles that only modify the
    /// current progress view style, as opposed to implementing a brand new
    /// style. Because this modifier style can't know how the current style
    /// represents progress, avoid making assumptions about the view's contents,
    /// such as whether it uses bars or other shapes.
    ///
    /// The following example shows a style that adds a rounded pink border to a
    /// progress view, but otherwise preserves the progress view's current
    /// style:
    ///
    ///     struct PinkBorderedProgressViewStyle: ProgressViewStyle {
    ///         func makeBody(configuration: Configuration) -> some View {
    ///             ProgressView(configuration)
    ///                 .padding(4)
    ///                 .border(.pink, width: 3)
    ///                 .cornerRadius(4)
    ///         }
    ///     }
    ///
    /// ![Two horizontal progress views, one at 25 percent complete and the
    /// other at 75 percent, each rendered with a rounded pink
    /// border.](ProgressView-4-macOS)
    ///
    /// - Note: Progress views in widgets don't apply custom styles.
//    public init(_ configuration: ProgressViewStyleConfiguration) where Label == ProgressViewStyleConfiguration.Label, CurrentValueLabel == ProgressViewStyleConfiguration.CurrentValueLabel { fatalError() }
}

/// The properties of a progress view instance.
@available(iOS 14.0, macOS 11.0, tvOS 14.0, watchOS 7.0, *)
public struct ProgressViewStyleConfiguration {

    /// A type-erased label describing the task represented by the progress
    /// view.
    public struct Label : View {

        /// The type of view representing the body of this view.
        ///
        /// When you create a custom view, Swift infers this type from your
        /// implementation of the required ``View/body-swift.property`` property.
        public typealias Body = NeverView
        public var body: Body { fatalError() }
    }

    /// A type-erased label that describes the current value of a progress view.
    public struct CurrentValueLabel : View {

        /// The type of view representing the body of this view.
        ///
        /// When you create a custom view, Swift infers this type from your
        /// implementation of the required ``View/body-swift.property`` property.
        public typealias Body = NeverView
        public var body: Body { fatalError() }
    }

    /// The completed fraction of the task represented by the progress view,
    /// from `0.0` (not yet started) to `1.0` (fully complete), or `nil` if the
    /// progress is indeterminate or relative to a date interval.
    public let fractionCompleted: Double?

    /// A view that describes the task represented by the progress view.
    ///
    /// If `nil`, then the task is self-evident from the surrounding context,
    /// and the style does not need to provide any additional description.
    ///
    /// If the progress view is defined using a `Progress` instance, then this
    /// label is equivalent to its `localizedDescription`.
    public var label: ProgressViewStyleConfiguration.Label?

    /// A view that describes the current value of a progress view.
    ///
    /// If `nil`, then the value of the progress view is either self-evident
    /// from the surrounding context or unknown, and the style does not need to
    /// provide any additional description.
    ///
    /// If the progress view is defined using a `Progress` instance, then this
    /// label is equivalent to its `localizedAdditionalDescription`.
    public var currentValueLabel: ProgressViewStyleConfiguration.CurrentValueLabel?
}

/// The default type of the current value label when used by a date-relative
/// progress view.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct DefaultDateProgressLabel : View {

    @MainActor public var body: some View { get { return stubView() } }

//    public typealias Body = some View
}
*/
#endif
