// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.material.ContentAlpha
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.surfaceColorAtElevation
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.colorspace.ColorSpaces
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.unit.dp
#endif

// SKIP @bridge
public struct Color: ShapeStyle, Renderable, Hashable {
    #if SKIP
    public let colorImpl: @Composable () -> androidx.compose.ui.graphics.Color
    // Compare construction inputs without resolving a color in the current theme.
    // Custom and theme colors keep the original closure as their key.
    private let equalityKey: Any

    public init(colorImpl: @Composable () -> androidx.compose.ui.graphics.Color) {
        self.init(colorImpl: colorImpl, equalityKey: colorImpl)
    }

    private init(colorImpl: @Composable () -> androidx.compose.ui.graphics.Color, equalityKey: Any) {
        self.colorImpl = colorImpl
        self.equalityKey = equalityKey
    }

    public static func ==(lhs: Color, rhs: Color) -> Bool {
        return lhs.equalityKey == rhs.equalityKey
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(equalityKey)
    }

    @Composable public override func Render(context: ComposeContext) {
        let animatable = colorImpl().asAnimatable(context: context)
        let modifier = context.modifier.background(animatable.value).fillSize()
        Box(modifier: modifier)
    }

    /// Return the equivalent Compose color.
    @Composable public func asComposeColor() -> androidx.compose.ui.graphics.Color {
        return colorImpl()
    }

    // MARK: - ShapeStyle

    @Composable override func asColor(opacity: Double, animationContext: ComposeContext?) -> androidx.compose.ui.graphics.Color? {
        let color = self.opacity(opacity).colorImpl()
        if let animationContext {
            return color.asAnimatable(context: animationContext).value
        } else {
            return color
        }
    }
    #else
    public var body: some View {
        stubView()
    }
    #endif

    @available(*, unavailable)
    public init(cgColor: Any /* CGColor */) {
        #if SKIP
        colorImpl = { androidx.compose.ui.graphics.Color.White }
        equalityKey = colorImpl
        #endif
    }

    @available(*, unavailable)
    public var cgColor: Any? /* CGColor? */ {
        fatalError()
    }

    #if SKIP
    @available(*, unavailable)
    public func resolve(in environment: Any /* EnvironmentValues */) -> Color.Resolved {
        fatalError()
    }
    #else
    public func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        fatalError()
    }
    #endif

    // MARK: -

    public enum RGBColorSpace : Hashable {
        case sRGB
        case sRGBLinear
        case displayP3
    }

    // SKIP @bridge
    public init(red: Double, green: Double, blue: Double, opacity: Double = 1.0) {
        #if SKIP
        let red = Self.clamp(red)
        let green = Self.clamp(green)
        let blue = Self.clamp(blue)
        let opacity = Self.clamp(opacity)
        colorImpl = { androidx.compose.ui.graphics.Color(red: red, green: green, blue: blue, alpha = opacity) }
        equalityKey = listOf(red, green, blue, opacity)
        #endif
    }

    public init(_ colorSpace: Color.RGBColorSpace, red: Double, green: Double, blue: Double, opacity: Double = 1.0) {
        self.init(red: red, green: green, blue: blue, opacity: opacity)
    }

    // SKIP @bridge
    public init(white: Double, opacity: Double = 1.0) {
        self.init(red: white, green: white, blue: white, opacity: opacity)
    }

    public init(_ colorSpace: Color.RGBColorSpace, white: Double, opacity: Double = 1.0) {
        self.init(white: white, opacity: opacity)
    }

    // SKIP @bridge
    public init(hue: Double, saturation: Double, brightness: Double, opacity: Double = 1.0, unusedp: Any? = nil) {
        #if SKIP
        self.init(Self.rgb(hue: hue, saturation: saturation, brightness: brightness, opacity: opacity))
        #endif
    }

    #if SKIP
    // Apply the same formula as Compose Color.hsv in Double so the channels round
    // to the same Floats as equivalent RGB inputs before Compose packs them into 8 bits.
    private static func rgb(hue: Double, saturation: Double, brightness: Double, opacity: Double) -> Color.Resolved {
        let h = max(0.0, min(1.0, hue)) * 6.0
        let s = max(0.0, min(1.0, saturation))
        let v = max(0.0, min(1.0, brightness))
        func channel(_ offset: Double) -> Float {
            let k = (offset + h).rem(6.0)
            return Float(v - v * s * max(0.0, min(1.0, min(k, 4.0 - k))))
        }
        return Color.Resolved(red: channel(5.0), green: channel(3.0), blue: channel(1.0), opacity: Self.clamp(opacity))
    }
    #endif

    // SKIP @bridge
    public init(_ color: UIColor) {
        #if SKIP
        if color === UIColor.systemBackground {
            self = Color.background
            return
        }
        #endif
        self.init(red: color.red, green: color.green, blue: color.blue, opacity: color.alpha)
    }

    // SKIP @bridge
    public init(uiColor color: UIColor) {
        self.init(red: color.red, green: color.green, blue: color.blue, opacity: color.alpha)
    }

    public init(_ name: String, bundle: Bundle? = nil) {
        #if SKIP
        let bundle = bundle ?? Bundle.main
        let key = AssetKey(name: name, bundle: bundle)
        let assetColorInfo: AssetColorInfo? = rememberCachedAsset(namedColorCache, key) { _ in
            assetColorInfo(name: name, bundle: bundle)
        }
        colorImpl = { assetColorInfo?.colorImpl() ?? Color.gray.colorImpl() }
        equalityKey = key
        #endif
    }

    // SKIP @bridge
    public init(name: String, bridgedBundle: Any?, unusedp: Any? = nil) {
        self.init(name, bundle: bridgedBundle as? Bundle)
    }

    private static func clamp(_ value: Double) -> Float {
        return max(Float(0.0), min(Float(1.0), Float(value)))
    }

    public func headroom(_ headroom: Double?) -> Color {
        return self
    }
    
    @available(*, unavailable)
    public func exposureAdjust(_ stops: Double) -> Color {
        fatalError()
    }

    // MARK: -

    public struct Resolved : Hashable {
        public var red: Float
        public var green: Float
        public var blue: Float
        public var opacity: Float

        public init(red: Float, green: Float, blue: Float, opacity: Float) {
            self.red = red
            self.green = green
            self.blue = blue
            self.opacity = opacity
        }

        public init(colorSpace: Color.RGBColorSpace, red: Float, green: Float, blue: Float, opacity: Float) {
            self.init(red: red, green: green, blue: blue, opacity: opacity)
        }

        @available(*, unavailable)
        public var cgColor: Any /* CGColor */ {
            fatalError()
        }
    }

    public init(_ resolved: Color.Resolved) {
        self.init(red: Double(resolved.red), green: Double(resolved.green), blue: Double(resolved.blue), opacity: Double(resolved.opacity))
    }

    // MARK: -

    // SKIP @bridge
    public static var accentColor: Color {
        #if SKIP
        return Color(colorImpl: { MaterialTheme.colorScheme.primary })
        #else
        fatalError()
        #endif
    }

    #if SKIP
    @Composable static func assetAccentColor(colorScheme: ColorScheme) -> androidx.compose.ui.graphics.Color? {
        let name = "AccentColor"
        let colorInfo = rememberCachedAsset(namedColorCache, AssetKey(name: name, bundle: Bundle.main)) { _ in
            assetColorInfo(name: name, bundle: Bundle.main)
        }
        return colorInfo?.colorImpl(colorScheme: colorScheme)
    }

    static let background = Color(colorImpl: {
        MaterialTheme.colorScheme.surface
    })

    // SKIP @bridge - public for skip-fuse-ui Color(.systemBackground) support
    public static let _background = background

    /// Matches Android's default bottom bar color.
    static let systemBarBackground: Color = Color(colorImpl: {
        MaterialTheme.colorScheme.surfaceColorAtElevation(3.dp)
    })

    /// Use for overlays like alerts and action sheets.
    static let overlayBackground: Color = Color(colorImpl: {
        MaterialTheme.colorScheme.surface.copy(alpha: Float(0.9))
    })

    /// Use for separators, etc.
    static var separator: Color = Color(colorImpl: {
        MaterialTheme.colorScheme.onSurface.copy(alpha: Float(0.10))
    })

    // SKIP @bridge
    public static let _separator = separator

    /// Use for placeholder content.
    static let placeholderOpacity = 0.2

    /// Use for placeholder content.
    static var placeholder: Color {
        _primary.opacity(placeholderOpacity)
    }

    // SKIP @bridge
    public static let _primary = Color(colorImpl: {
        MaterialTheme.colorScheme.onBackground
    })
    // SKIP @bridge
    public static let _secondary = Color(colorImpl: {
        MaterialTheme.colorScheme.onBackground.copy(alpha: ContentAlpha.medium)
    })
    // SKIP @bridge
    public static let _clear = Color(white: 0.0, opacity: 0.0)
    // SKIP @bridge
    public static let _white = Color(white: 1.0)
    // SKIP @bridge
    public static let _black = Color(white: 0.0)
    // SKIP @bridge
    public static let _gray = Color(colorImpl: {
        ComposeColor(light: 0xFF8E8E93, dark: 0xFF8E8E93)
    })
    // SKIP @bridge
    public static let _red = Color(colorImpl: {
        ComposeColor(light: 0xFFFF3B30, dark: 0xFFFF453A)
    })
    // SKIP @bridge
    public static let _orange = Color(colorImpl: {
        ComposeColor(light: 0xFFFF9500, dark: 0xFFFF9F0A)
    })
    // SKIP @bridge
    public static let _yellow = Color(colorImpl: {
        ComposeColor(light: 0xFFFFCC00, dark: 0xFFFFD60A)
    })
    // SKIP @bridge
    public static let _green = Color(colorImpl: {
        ComposeColor(light: 0xFF34C759, dark: 0xFF30D158)
    })
    // SKIP @bridge
    public static let _mint = Color(colorImpl: {
        ComposeColor(light: 0xFF00C7BE, dark: 0xFF63E6E2)
    })
    // SKIP @bridge
    public static let _teal = Color(colorImpl: {
        ComposeColor(light: 0xFF30B0C7, dark: 0xFF40C8E0)
    })
    // SKIP @bridge
    public static let _cyan = Color(colorImpl: {
        ComposeColor(light: 0xFF32ADE6, dark: 0xFF64D2FF)
    })
    // SKIP @bridge
    public static let _blue = Color(colorImpl: {
        ComposeColor(light: 0xFF007AFF, dark: 0xFF0A84FF)
    })
    // SKIP @bridge
    public static let _indigo = Color(colorImpl: {
        ComposeColor(light: 0xFF5856D6, dark: 0xFF5E5CE6)
    })
    // SKIP @bridge
    public static let _purple = Color(colorImpl: {
        ComposeColor(light: 0xFFAF52DE, dark: 0xFFBF5AF2)
    })
    // SKIP @bridge
    public static let _pink = Color(colorImpl: {
        ComposeColor(light: 0xFFFF2D55, dark: 0xFFFF375F)
    })
    // SKIP @bridge
    public static let _brown = Color(colorImpl: {
        ComposeColor(light: 0xFFA2845E, dark: 0xFFAC8E68)
    })
    #else
    public static let _primary = Color(white: 1, opacity: 1)
    public static let _secondary = Color(white: 1, opacity: 1)
    public static let _clear = Color(white: 1, opacity: 1)
    public static let _white = Color(white: 1, opacity: 1)
    public static let _black = Color(white: 1, opacity: 1)
    public static let _gray = Color(white: 1, opacity: 1)
    public static let _red = Color(white: 1, opacity: 1)
    public static let _orange = Color(white: 1, opacity: 1)
    public static let _yellow = Color(white: 1, opacity: 1)
    public static let _green = Color(white: 1, opacity: 1)
    public static let _mint = Color(white: 1, opacity: 1)
    public static let _teal = Color(white: 1, opacity: 1)
    public static let _cyan = Color(white: 1, opacity: 1)
    public static let _blue = Color(white: 1, opacity: 1)
    public static let _indigo = Color(white: 1, opacity: 1)
    public static let _purple = Color(white: 1, opacity: 1)
    public static let _pink = Color(white: 1, opacity: 1)
    public static let _brown = Color(white: 1, opacity: 1)
    public static let _background = Color(white: 1, opacity: 1)
    #endif

    // MARK: -

    // SKIP @bridge
    public func opacity(_ opacity: Double) -> Color {
        #if SKIP
        guard opacity != 1.0 else {
            return self
        }
        return Color(colorImpl: {
            let color = colorImpl()
            return color.copy(alpha: color.alpha * Float(opacity))
        }, equalityKey: Pair(equalityKey, opacity))
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func saturate(by multiplier: Double) -> Color {
        #if SKIP
        let colorImpl: @Composable () -> androidx.compose.ui.graphics.Color = {
            let color = colorImpl()
            let hsv = FloatArray(3)
            android.graphics.Color.RGBToHSV(Int(color.red * 255), Int(color.green * 255), Int(color.blue * 255), hsv)
            androidx.compose.ui.graphics.Color.hsv(hsv[0], min(Float(1.0), hsv[1] * Float(multiplier)), hsv[2], alpha: color.alpha)
        }
        return Color(colorImpl: colorImpl)
        #else
        return self
        #endif
    }

    /// Mix this color with another when the view renders, so theme-dependent and named colors
    /// mix with the values they resolve to in the current color scheme.
    ///
    /// `.perceptual` interpolates in Oklab and `.device` interpolates the sRGB components.
    public func mix(with rhs: Color, by fraction: Double, in colorSpace: Gradient.ColorSpace = .perceptual) -> Color {
        return mix(with: rhs, by: fraction, bridgedColorSpace: colorSpace.identifier)
    }

    // SKIP @bridge
    public func mix(with rhs: Color, by fraction: Double, bridgedColorSpace: Int) -> Color {
        #if SKIP
        let amount = Self.clamp(fraction)
        let isPerceptual = bridgedColorSpace == Gradient.ColorSpace.perceptual.identifier
        return Color(colorImpl: {
            let start = colorImpl()
            let end = rhs.colorImpl()
            if isPerceptual {
                return lerp(start, end, amount)
            }
            let startRGB = start.convert(ColorSpaces.Srgb)
            let endRGB = end.convert(ColorSpaces.Srgb)
            return androidx.compose.ui.graphics.Color(
                red: startRGB.red + (endRGB.red - startRGB.red) * amount,
                green: startRGB.green + (endRGB.green - startRGB.green) * amount,
                blue: startRGB.blue + (endRGB.blue - startRGB.blue) * amount,
                alpha: startRGB.alpha + (endRGB.alpha - startRGB.alpha) * amount
            )
        }, equalityKey: listOf(equalityKey, rhs.equalityKey, amount, bridgedColorSpace))
        #else
        return self
        #endif
    }

    public var gradient: AnyGradient {
        #if SKIP
        // Create a SwiftUI-like gradient by varying the saturation of this color
        let startColor = saturate(by: 0.75)
        let endColor = saturate(by: 1.33)
        return AnyGradient(gradient: Gradient(colors: [startColor, endColor]))
        #else
        fatalError()
        #endif
    }
}

#if SKIP
/// Returns the given color value based on whether the view is in dark mode or light mode.
@Composable private func ComposeColor(light: Int64, dark: Int64) -> androidx.compose.ui.graphics.Color {
    // TODO: EnvironmentValues.shared.colorMode == .dark ? dark : light
    androidx.compose.ui.graphics.Color(isSystemInDarkTheme() ? dark : light)
}
#endif

extension ShapeStyle where Self == Color {
    public static var primary: Color {
        #if SKIP
        Color._primary
        #else
        Color(white: 1.0)
        #endif
    }
    public static var secondary: Color {
        #if SKIP
        Color._secondary
        #else
        Color(white: 1.0)
        #endif
    }
    public static var clear: Color {
        #if SKIP
        Color._clear
        #else
        Color(white: 1.0)
        #endif
    }
    public static var white: Color {
        #if SKIP
        Color._white
        #else
        Color(white: 1.0)
        #endif
    }
    public static var black: Color {
        #if SKIP
        Color._black
        #else
        Color(white: 1.0)
        #endif
    }
    public static var gray: Color {
        #if SKIP
        Color._gray
        #else
        Color(white: 1.0)
        #endif
    }
    public static var red: Color {
        #if SKIP
        Color._red
        #else
        Color(white: 1.0)
        #endif
    }
    public static var orange: Color {
        #if SKIP
        Color._orange
        #else
        Color(white: 1.0)
        #endif
    }
    public static var yellow: Color {
        #if SKIP
        Color._yellow
        #else
        Color(white: 1.0)
        #endif
    }
    public static var green: Color {
        #if SKIP
        Color._green
        #else
        Color(white: 1.0)
        #endif
    }
    public static var mint: Color {
        #if SKIP
        Color._mint
        #else
        Color(white: 1.0)
        #endif
    }
    public static var teal: Color {
        #if SKIP
        Color._teal
        #else
        Color(white: 1.0)
        #endif
    }
    public static var cyan: Color {
        #if SKIP
        Color._cyan
        #else
        Color(white: 1.0)
        #endif
    }
    public static var blue: Color {
        #if SKIP
        Color._blue
        #else
        Color(white: 1.0)
        #endif
    }
    public static var indigo: Color {
        #if SKIP
        Color._indigo
        #else
        Color(white: 1.0)
        #endif
    }
    public static var purple: Color {
        #if SKIP
        Color._purple
        #else
        Color(white: 1.0)
        #endif
    }
    public static var pink: Color {
        #if SKIP
        Color._pink
        #else
        Color(white: 1.0)
        #endif
    }
    public static var brown: Color {
        #if SKIP
        Color._brown
        #else
        Color(white: 1.0)
        #endif
    }
}

#if SKIP

private let namedColorCache: [AssetKey: AssetColorInfo?] = [:]

private struct AssetColorInfo {
    let light: ColorSet.ColorSpec?
    let dark: ColorSet.ColorSpec?

    /// The `ColorSet` that was loaded for the given info.
    let colorSet: ColorSet

    @Composable func colorImpl(colorScheme: ColorScheme? = nil) -> androidx.compose.ui.graphics.Color? {
        let colorScheme = colorScheme ?? EnvironmentValues.shared.colorScheme
        var color: androidx.compose.ui.graphics.Color? = nil
        if colorScheme == .dark, let dark {
            return dark.colorImpl()
        } else {
            return light?.colorImpl()
        }
    }
}

private func assetColorInfo(name: String, bundle: Bundle) -> AssetColorInfo? {
    for dataURL in assetContentsURLs(name: "\(name).colorset", bundle: bundle) {
        do {
            let data = try Data(contentsOf: dataURL)
            logger.debug("loading colorset asset contents from: \(dataURL)")
            let colorSet = try JSONDecoder().decode(ColorSet.self, from: data)
            let lightColor = colorSet.colors.sortedByAssetFit(colorScheme: ColorScheme.light).compactMap { $0.color }.last
            let darkColor = colorSet.colors.sortedByAssetFit(colorScheme: ColorScheme.dark).compactMap { $0.color }.last
            return AssetColorInfo(light: lightColor, dark: darkColor, colorSet: colorSet)
        } catch {
            logger.warning("error loading color data from \(name): \(error)")
        }
    }
    return nil
}

/* The `Contents.json` in a `*.colorset` folder for a symbol
 https://developer.apple.com/library/archive/documentation/Xcode/Reference/xcode_ref-Asset_Catalog_Format/Named_Color.html
 {
   "colors" : [
     {
       "color" : {
         "platform" : "universal",
         "reference" : "systemBlueColor"
       },
       "idiom" : "universal"
     }
   ],
   "info" : {
     "author" : "xcode",
     "version" : 1
   }
 }
 */
private struct ColorSet : Decodable {
    let colors: [ColorInfo]
    let info: AssetContentsInfo

    struct ColorInfo : Decodable, AssetSortable {
        let color: ColorSpec?
        let idiom: String? // e.g. "universal"
        let appearances: [AssetAppearance]?
    }

    struct ColorSpec : Decodable {
        let platform: String? // e.g. "ios"
        let reference: String? // e.g. "systemBlueColor"
        let components: ColorComponents?

        @Composable func colorImpl() -> androidx.compose.ui.graphics.Color? {
            if let components {
                return components.color.colorImpl()
            }
            switch reference {
            case "labelColor":
                return Color.primary.colorImpl()
            case "secondaryLabelColor":
                return Color.secondary.colorImpl()
            case "systemBlueColor":
                return Color.blue.colorImpl()
            case "systemBrownColor":
                return Color.brown.colorImpl()
            case "systemCyanColor":
                return Color.cyan.colorImpl()
            case "systemGrayColor":
                return Color.gray.colorImpl()
            case "systemGreenColor":
                return Color.green.colorImpl()
            case "systemIndigoColor":
                return Color.indigo.colorImpl()
            case "systemMintColor":
                return Color.mint.colorImpl()
            case "systemOrangeColor":
                return Color.orange.colorImpl()
            case "systemPinkColor":
                return Color.pink.colorImpl()
            case "systemPurpleColor":
                return Color.purple.colorImpl()
            case "systemRedColor":
                return Color.red.colorImpl()
            case "systemTealColor":
                return Color.teal.colorImpl()
            case "systemYellowColor":
                return Color.yellow.colorImpl()
            default:
                return nil
            }
        }
    }

    struct ColorComponents : Decodable {
        let red: String?
        let green: String?
        let blue: String?
        let alpha: String?

        private static func hexDigitValue(_ character: Character) -> Int? {
            switch character {
            case "0":
                return 0
            case "1":
                return 1
            case "2":
                return 2
            case "3":
                return 3
            case "4":
                return 4
            case "5":
                return 5
            case "6":
                return 6
            case "7":
                return 7
            case "8":
                return 8
            case "9":
                return 9
            case "a", "A":
                return 10
            case "b", "B":
                return 11
            case "c", "C":
                return 12
            case "d", "D":
                return 13
            case "e", "E":
                return 14
            case "f", "F":
                return 15
            default:
                return nil
            }
        }

        private static func parseHexComponent(_ value: String) -> Double? {
            let hexValue = value.dropFirst(2)

            if hexValue.isEmpty {
                return nil
            }

            var intValue = 0

            for character in hexValue {
                guard let digit = Self.hexDigitValue(character) else {
                    return nil
                }

                intValue = intValue * 16 + digit
            }

            return Double(intValue) / 255.0
        }

        private static func parseComponent(_ value: String?, defaultValue: Double) -> Double {
            guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
                return defaultValue
            }

            if value.hasPrefix("0x") || value.hasPrefix("0X") {
                return Self.parseHexComponent(value) ?? defaultValue
            }

            // "8-bit (0-255)" input method (e.g. "148"): a bare integer with no decimal point, normalized by /255.
            if !value.contains("."), let intValue = Int(value) {
                return Double(intValue) / 255.0
            }

            return Double(value) ?? defaultValue
        }

        var color: Color {
            let redValue = Self.parseComponent(red, defaultValue: 0.0)
            let greenValue = Self.parseComponent(green, defaultValue: 0.0)
            let blueValue = Self.parseComponent(blue, defaultValue: 0.0)
            let alphaValue = Self.parseComponent(alpha, defaultValue: 1.0)

            return Color(red: redValue, green: greenValue, blue: blueValue, opacity: alphaValue)
        }
    }
}

#endif

/*
#if canImport(CoreTransferable)
import protocol CoreTransferable.Transferable
import protocol CoreTransferable.TransferRepresentation

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension Color : Transferable {

    /// One group of colors–constant colors–created with explicitly specified
    /// component values are transferred as is.
    ///
    /// Another group of colors–standard colors, like `Color.mint`,
    /// and semantic colors, like `Color.accentColor`–are rendered on screen
    /// differently depending on the current ``SkipUI/Environment``. For transferring,
    /// they are resolved against the default environment and might produce
    /// a slightly different result at the destination if the source of drag
    /// or copy uses a non-default environment.
    @available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
    public static var transferRepresentation: some TransferRepresentation { get { return stubTransferRepresentation() } }

    /// The type of the representation used to import and export the item.
    ///
    /// Swift infers this type from the return value of the
    /// ``transferRepresentation`` property.
    //public typealias Representation = Never // some TransferRepresentation
}
#endif

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension Color.Resolved : Animatable {

    /// The type defining the data to animate.
    public typealias AnimatableData = AnimatablePair<Float, AnimatablePair<Float, AnimatablePair<Float, Float>>>

    /// The data to animate.
    public var animatableData: AnimatableData { get { fatalError() } set { } }
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension Color.Resolved : Codable {

    /// Encodes this value into the given encoder.
    ///
    /// If the value fails to encode anything, `encoder` will encode an empty
    /// keyed container in its place.
    ///
    /// This function throws an error if any values are invalid for the given
    /// encoder's format.
    ///
    /// - Parameter encoder: The encoder to write data to.
    public func encode(to encoder: Encoder) throws { fatalError() }

    /// Creates a new instance by decoding from the given decoder.
    ///
    /// This initializer throws an error if reading from the decoder fails, or
    /// if the data read is corrupted or otherwise invalid.
    ///
    /// - Parameter decoder: The decoder to read data from.
    public init(from decoder: Decoder) throws { fatalError() }
}
*/
#endif
