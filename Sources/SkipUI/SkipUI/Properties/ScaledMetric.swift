// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
#if SKIP
import SkipModel

import android.content.res.Resources
import androidx.compose.ui.unit.fontscaling.FontScaleConverterFactory
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf

// SwiftUI ScaledMetric accetps a `BinaryFloatingPoint`, implemented by Double, Float, and Float80.
// We're only supporting Double for now.
public final class ScaledMetric<Value: Double>: StateTracker {
    private var _wrappedValue: Value
    private let textStyle: Font.TextStyle
    private var wrappedValueState: MutableState<Value>?

    public init(wrappedValue: Value) {
        _wrappedValue = wrappedValue
        textStyle = Font.TextStyle.body
        StateTracking.register(self)
    }

    public init(wrappedValue: Value, relativeTo textStyle: Font.TextStyle) {
        _wrappedValue = wrappedValue
        // Compose scales every size alike; with `Font.scaling = .dynamicType` the style matters, as on iOS.
        self.textStyle = textStyle
        StateTracking.register(self)
    }

    public var wrappedValue: Value {
        let value = wrappedValueState?.value ?? _wrappedValue
        return ScaledMetricBridge.scaledValue(for: value, relativeTo: textStyle) as! Value
    }

    public func trackState() {
        wrappedValueState = mutableStateOf(_wrappedValue)
    }
}

// SKIP @bridgeMembers
public enum ScaledMetricBridge {

    public static func scaledValue(for value: Double) -> Double {
        return scaledValue(for: value, relativeTo: Font.TextStyle.body)
    }

    public static func scaledValue(for value: Double, bridgedRelativeTo textStyle: Int) -> Double {
        return scaledValue(for: value, relativeTo: Font.TextStyle(rawValue: textStyle) ?? Font.TextStyle.body)
    }

    // SKIP @nobridge
    /// `value` scaled for the person's font size: along Android's font scale curve, or with
    /// `Font.scaling = .dynamicType` as iOS scales it relative to `textStyle`.
    public static func scaledValue(for value: Double, relativeTo textStyle: Font.TextStyle) -> Double {
        let scale: Float = Resources.getSystem().configuration.fontScale
        if Font.scaling == Font.Scaling.dynamicType {
            return DynamicType.scaledValue(value, relativeTo: textStyle, at: DynamicTypeSize.matching(fontScale: Double(scale)))
        }
        let scaled: Double
        if FontScaleConverterFactory.isNonLinearFontScalingActive(fontScale: scale),
            let converter = FontScaleConverterFactory.forScale(fontScale: scale) {
            scaled = Double(converter.convertSpToDp(sp: Float(value)))
        } else {
            scaled = value * scale
        }
        return scaled
    }
}
#endif
#endif
