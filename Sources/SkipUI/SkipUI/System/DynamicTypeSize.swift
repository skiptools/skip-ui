// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE

public enum DynamicTypeSize : Int, Hashable, Comparable, CaseIterable {
    case xSmall
    case small
    case medium
    case large
    case xLarge
    case xxLarge
    case xxxLarge
    case accessibility1
    case accessibility2
    case accessibility3
    case accessibility4
    case accessibility5

    public var isAccessibilitySize: Bool {
        return rawValue >= DynamicTypeSize.accessibility1.rawValue
    }

    public static func < (a: DynamicTypeSize, b: DynamicTypeSize) -> Bool {
        return a.rawValue < b.rawValue
    }

    /// The iOS text size matching Android's font scale: 1 is iOS's default, `large`, and Android's
    /// larger settings (1.15, 1.3, 1.5, 1.8 and 2) are `xLarge`, `xxLarge`, `xxxLarge` and the
    /// first two accessibility sizes in turn; its smaller one (0.85) is `small`.
    public static func matching(fontScale: Double) -> DynamicTypeSize {
        if fontScale < 0.9 {
            return DynamicTypeSize.small
        } else if fontScale < 1.075 {
            return DynamicTypeSize.large
        } else if fontScale < 1.225 {
            return DynamicTypeSize.xLarge
        } else if fontScale < 1.4 {
            return DynamicTypeSize.xxLarge
        } else if fontScale < 1.65 {
            return DynamicTypeSize.xxxLarge
        } else if fontScale < 1.9 {
            return DynamicTypeSize.accessibility1
        } else {
            return DynamicTypeSize.accessibility2
        }
    }
}

#endif
