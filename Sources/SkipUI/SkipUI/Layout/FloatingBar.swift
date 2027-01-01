// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
#if !SKIP_BRIDGE
#if SKIP
import androidx.compose.animation.core.FiniteAnimationSpec
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.snap
import androidx.compose.runtime.Composable
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.State
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.focusProperties
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.layout
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.offset
import kotlin.math.roundToInt

/// A bar that floats over its content and slides away when `toolbarVisibility` hides it after it has shown.
///
/// Hiding and showing the bar only slides it. The content beneath gives the bar's space back as it slides, so that
/// non-scrolling content moves up in step with the bar, while layouts that reach beneath the bar, such as scroll views,
/// stay where they are (see `IgnoresSafeAreaLayout`). Its values are snapshot state read only while laying out and
/// drawing, so that the slide follows the bar's size without recomposing anything.
///
/// Keep the full expansion for scroll padding. Geometry readers and adjacency probes use the current layout edge.
final class FloatingBar {
    /// How far the bar shows, from 0 when hidden to 1 when shown.
    let fraction: State<Float>
    /// The bar's height in pixels, including any system bar it covers: how far it slides to leave the screen.
    let heightPx: MutableState<Float> = mutableStateOf(Float(0.0))
    /// The space the bar takes from its content beyond what the content would have without it, in pixels.
    let spacePx: MutableState<Float>
    /// The top of the safe area the bar gives its content, in root pixels. Only layouts against this edge follow the slide.
    let safeTopPx: MutableState<Float> = mutableStateOf(Float(0.0))

    let minimizer: ToolbarMinimization?
    let adjusts: Bool

    init(fraction: State<Float>, spacePx: MutableState<Float>, minimizer: ToolbarMinimization?, adjusts: Bool) {
        self.spacePx = spacePx
        self.minimizer = minimizer
        self.adjusts = adjusts
        self.fraction = fraction
    }

    var controlFraction: Float {
        return minimizer?.visible?.value ?? Float(1.0)
    }

    var visibleFraction: Float {
        return fraction.value * controlFraction
    }

    // Explicit toolbar visibility moves the entire bar, including the large
    // title. Scroll minimization moves only the controls in reverse mode.
    func displacement(underlay: Bool) -> Float {
        guard let reverse = minimizer?.reverseTitle else {
            return heightPx.value * (Float(1.0) - visibleFraction)
        }
        // The underlay uses the measured height. The full toolbar still
        // includes the controls removed from that measurement.
        let removed = reverse.removed(self)
        let scroll = reverse.displacement(controlFraction) - removed
        let moved = heightPx.value * (Float(1.0) - fraction.value) + scroll * fraction.value
        return underlay ? moved : moved + removed
    }

    /// Only content that extends beneath this bar needs to compensate for its slide.
    func slideForExpansion(_ expandedTopPx: Float) -> Int {
        return expandedTopPx < safeTopPx.value - Float(0.5) ? slidePx : 0
    }

    /// How much of its space the bar has given back to its content as it slides away, in pixels.
    // Round once so the parent padding and the inverse ISAL offset cancel even at half pixels.
    var slidePx: Int {
        if adjusts, let reverse = minimizer?.reverseTitle {
            return (spacePx.value * (Float(1.0) - fraction.value) + reverse.slide(controlFraction) * fraction.value).roundToInt()
        }
        return (spacePx.value * (Float(1.0) - (adjusts ? visibleFraction : fraction.value))).roundToInt()
    }
}

/// Remembers a floating bar that shows unless `isHidden`, animating between the two with `animation`.
@Composable func rememberFloatingBar(isHidden: Bool, animation: Animation?, label: String, spacePx: MutableState<Float>, minimizer: ToolbarMinimization?, adjusts: Bool) -> FloatingBar {
    let spec = animation?.asAnimationSpec()
    // A slide runs one way and ends, so a non-finite spec, such as one that repeats forever, snaps instead
    let finiteSpec: FiniteAnimationSpec<Float> = spec is FiniteAnimationSpec ? spec as! FiniteAnimationSpec<Float> : snap()
    // The returned state stays the same as its target changes, so that layouts reading it keep observing it
    let fraction = animateFloatAsState(targetValue: isHidden ? Float(0.0) : Float(1.0), animationSpec: finiteSpec, label: label)
    return remember(minimizer, adjusts) { FloatingBar(fraction: fraction, spacePx: spacePx, minimizer: minimizer, adjusts: adjusts) }
}

extension Modifier {
    @Composable func observingToolbarScroll(_ state: androidx.compose.foundation.gestures.ScrollableState) -> Modifier {
        // Scroll containers can extend beneath the bar, where _floatingTopBar is cleared.
        let minimizer = EnvironmentValues.shared._scrollEdgeEffectBarBounds?.bar.minimizer
        return minimizer?.observe(modifier: self, state: state) ?? self
    }

    /// Slides a floating bar at the top of the screen up and away as it hides.
    func slidingAway(_ bar: FloatingBar, underlay: Bool = false) -> Modifier {
        return graphicsLayer {
            translationY = -bar.displacement(underlay: underlay)
        }
    }

    /// Insets content from the top by `topPx`, less the space `bar` has given back as it slides away.
    ///
    /// The inset is applied while laying out, so the content moves with the bar without recomposing.
    func floatingBarTopPadding(_ bar: FloatingBar, topPx: Float) -> Modifier {
        return layout { measurable, constraints in
            let top = max(0, topPx.roundToInt() - bar.slidePx)
            let placeable = measurable.measure(constraints.offset(vertical: -top))
            return layout(width: placeable.width, height: min(constraints.maxHeight, placeable.height + top)) {
                placeable.place(x: 0, y: top)
            }
        }
    }

    /// Removes a hidden bar's controls from accessibility and keyboard focus while it stays composed off screen.
    func hiddenBarSemantics(isHidden: Bool) -> Modifier {
        guard isHidden else {
            return self
        }
        return clearAndSetSemantics {}.focusProperties { onEnter = { cancelFocusChange() } }
    }
}
#endif
#endif
