// Copyright 2023–2026 Skip
// SPDX-License-Identifier: MPL-2.0
#if !SKIP_BRIDGE

enum ScrollToMotion {
    static func shouldAnimate(hasAnimation: Bool, disablesAnimations: Bool) -> Bool {
        return hasAnimation && !disablesAnimations
    }
}

#endif
