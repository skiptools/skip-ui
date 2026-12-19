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

/// A bar that floats over its content and slides away when `toolbarVisibility` hides it after it has shown: the
/// navigation bar at the top of the screen, or the tab bar at the bottom.
///
/// Hiding and showing the bar only slides it. The content beneath gives the bar's space back as it slides, so that
/// non-scrolling content moves toward the bar's edge in step with it, while layouts that reach beneath the bar, such as
/// scroll views, stay where they are (see `IgnoresSafeAreaLayout`). Its values are snapshot state read only while
/// laying out and drawing, so that the slide follows the bar's size without recomposing anything.
///
/// The content's safe area doesn't shrink while the bar is hidden: only the layout padding gives the space back. So
/// a `GeometryReader` beneath a hidden bar still reports the bar's height in `safeAreaInsets`, where iOS reports less.
final class FloatingBar {
    /// The edge of the screen the bar sits against, and slides toward as it hides.
    let edge: VerticalEdge
    /// How far the bar shows, from 0 when hidden to 1 when shown.
    let fraction: State<Float>
    /// The bar's height in pixels, including any system bar it covers: how far it slides to leave the screen.
    let heightPx: MutableState<Float> = mutableStateOf(Float(0.0))
    /// The space the bar takes from its content beyond what the content would have without it, in pixels.
    let spacePx: MutableState<Float> = mutableStateOf(Float(0.0))
    /// The edge of the safe area the bar gives its content on its side, in root pixels. Only layouts that reach past
    /// this edge follow the slide.
    let safeEdgePx: MutableState<Float> = mutableStateOf(Float(0.0))

    init(edge: VerticalEdge, fraction: State<Float>) {
        self.edge = edge
        self.fraction = fraction
    }

    /// How much of its space the bar has given back to its content as it slides away, in pixels.
    var slidePx: Float {
        return spacePx.value * (Float(1.0) - fraction.value)
    }
}

/// Remembers a floating bar against `edge` that shows unless `isHidden`, animating between the two with `animation`.
@Composable func rememberFloatingBar(edge: VerticalEdge, isHidden: Bool, animation: Animation?, label: String) -> FloatingBar {
    // The returned state stays the same as its target changes, so that layouts reading it keep observing it
    let fraction = animateFloatAsState(targetValue: isHidden ? Float(0.0) : Float(1.0), animationSpec: floatingBarSlideSpec(animation), label: label)
    return remember { FloatingBar(edge: edge, fraction: fraction) }
}

/// The spec a floating bar slides with for `animation`.
func floatingBarSlideSpec(_ animation: Animation?) -> FiniteAnimationSpec<Float> {
    let spec = animation?.asAnimationSpec()
    // A slide runs one way and ends, so a non-finite spec, such as one that repeats forever, snaps instead
    return spec is FiniteAnimationSpec ? spec as! FiniteAnimationSpec<Float> : snap()
}

extension Modifier {
    /// Slides a floating bar off its edge of the screen as it hides.
    func slidingAway(_ bar: FloatingBar) -> Modifier {
        let direction = bar.edge == VerticalEdge.top ? Float(-1.0) : Float(1.0)
        return graphicsLayer {
            translationY = direction * bar.heightPx.value * (Float(1.0) - bar.fraction.value)
        }
    }

    /// Insets content from the top by `topPx`, less the space `bar` has given back as it slides away.
    ///
    /// The inset is applied while laying out, so the content moves with the bar without recomposing.
    func floatingBarTopPadding(_ bar: FloatingBar, topPx: Float) -> Modifier {
        return layout { measurable, constraints in
            let top = max(0, (topPx - bar.slidePx).roundToInt())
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
