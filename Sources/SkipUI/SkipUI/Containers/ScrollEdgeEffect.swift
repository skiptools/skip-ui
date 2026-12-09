// Copyright 2026 Skip
// SPDX-License-Identifier: MPL-2.0
#if !SKIP_BRIDGE
#if SKIP
import androidx.compose.animation.core.Animatable
import androidx.compose.foundation.gestures.ScrollableState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.BlurEffect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.TileMode
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.layer.CompositingStrategy
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.unit.IntSize
import kotlinx.coroutines.flow.collectLatest

/// The scroll edge effects set by `scrollEdgeEffectStyle(_:for:)` and `scrollEdgeEffectHidden(_:for:)`.
struct ScrollEdgeEffects: Equatable {
    var top: ScrollEdgeEffectStyle? = nil
    var leading: ScrollEdgeEffectStyle? = nil
    var bottom: ScrollEdgeEffectStyle? = nil
    var trailing: ScrollEdgeEffectStyle? = nil
    var hiddenEdges = Edge.Set(rawValue: 0)

    /// Sets `style` on `edges`. A `nil` style restores `.automatic`.
    func settingStyle(_ style: ScrollEdgeEffectStyle?, for edges: Edge.Set) -> ScrollEdgeEffects {
        var effects = self
        if edges.contains(Edge.Set.top) {
            effects.top = style
        }
        if edges.contains(Edge.Set.leading) {
            effects.leading = style
        }
        if edges.contains(Edge.Set.bottom) {
            effects.bottom = style
        }
        if edges.contains(Edge.Set.trailing) {
            effects.trailing = style
        }
        return effects
    }

    /// Hides, or shows again, the effects on `edges`.
    func settingHidden(_ hidden: Bool, for edges: Edge.Set) -> ScrollEdgeEffects {
        var effects = self
        effects.hiddenEdges = Edge.Set(rawValue: hidden ? hiddenEdges.rawValue | edges.rawValue : hiddenEdges.rawValue & ~edges.rawValue)
        return effects
    }

    /// The style drawn at `edge`, or `nil` when the edge is hidden.
    func style(for edge: Edge) -> ScrollEdgeEffectStyle? {
        guard !hiddenEdges.contains(Edge.Set(edge)) else {
            return nil
        }
        let style: ScrollEdgeEffectStyle?
        switch edge {
        case .top:
            style = top
        case .leading:
            style = leading
        case .bottom:
            style = bottom
        case .trailing:
            style = trailing
        }
        return style ?? ScrollEdgeEffectStyle.automatic
    }
}

/// Updates the scroll edge effects in `view`'s environment, keeping the edges that outer modifiers set and `update` doesn't change.
func updatingScrollEdgeEffects(of view: View, _ update: @escaping (ScrollEdgeEffects) -> ScrollEdgeEffects) -> any View {
    return ModifiedContent(content: view, modifier: EnvironmentModifier(affectsEvaluate: false) { environment in
        environment.set_scrollEdgeEffects(update(environment._scrollEdgeEffects ?? ScrollEdgeEffects()))
        return ComposeResult.ok
    })
}

/// Where the bars of a navigation stack are, in root coordinates.
///
/// The navigation stack updates these as its bars move, such as while a large title collapses, and scroll containers
/// read them while drawing, so the effects follow the bars without recomposing.
final class ScrollEdgeEffectBarBounds {
    /// The bottom of the top bar.
    let topBarBottomPx: MutableState<Float> = mutableStateOf(Float(0.0))
    /// The top of the bottom bar, or 0 before it is placed.
    let bottomBarTopPx: MutableState<Float> = mutableStateOf(Float(0.0))
}

/// The bar edges that a vertical scroll container with `effects` extends beneath.
///
/// A container with scroll edge effects extends under the bars of its navigation stack, and pads its content by the
/// same amount so that the content starts and ends clear of the bars. It then draws its effects in the bar regions.
@Composable func scrollEdgeEffectBarEdges(_ effects: ScrollEdgeEffects?) -> Edge.Set {
    guard effects != nil else {
        return Edge.Set(rawValue: 0)
    }
    // Never extend beneath the system bars alone
    let bars = EnvironmentValues.shared._scrollEdgeEffectBars
    let systemBars = EnvironmentValues.shared._safeArea?.absoluteSystemBarEdges ?? Edge.Set(rawValue: 0)
    return Edge.Set(rawValue: bars.rawValue & ~systemBars.rawValue)
}

/// Tells the navigation stack which of its bars have scroll edge effects drawn beneath them, so it can drop their backgrounds.
@Composable func contributeScrollEdgeEffectBars(context: ComposeContext, topBarPx: Int, bottomBarPx: Int) {
    var bars = Edge.Set(rawValue: 0)
    if topBarPx > 0 {
        bars.insert(Edge.Set.top)
    }
    if bottomBarPx > 0 {
        bars.insert(Edge.Set.bottom)
    }
    if bars.rawValue != 0 {
        PreferenceValues.shared.contribute(context: context, key: ScrollEdgeEffectBarsPreferenceKey.self, value: bars)
    }
}

struct ScrollEdgeEffectBarsPreferenceKey: PreferenceKey {
    static let defaultValue = Edge.Set(rawValue: 0)

    static func reduce(value: inout Edge.Set, nextValue: () -> Edge.Set) {
        value.formUnion(nextValue())
    }
}

/// How far a `.soft` effect reaches past the bar.
private let softScrollEdgeEffectTail = 24.0
/// How far an `.automatic` effect reaches past the bar.
private let automaticScrollEdgeEffectTail = 12.0
/// The blur radius of content beneath a bar.
private let scrollEdgeEffectBlurRadius = 12.0

extension Modifier {
    /// Draws the scroll edge effects in the bar regions at the top and bottom of a vertical scroll container.
    ///
    /// While content is scrolled beneath a bar, the bar region shows that content blurred and washed toward `washColor`.
    /// `.hard` stops sharply at the bar's edge, while `.soft` and `.automatic` fade out a little way past it.
    /// Place this before the scroll modifier, so that it covers the visible region rather than the scrolling content.
    ///
    /// - Parameters:
    ///   - topBarPx: The height of the top bar region, or 0 for no bar.
    ///   - bottomBarPx: The height of the bottom bar region, or 0 for no bar.
    @Composable func scrollEdgeEffects(_ effects: ScrollEdgeEffects?, state: ScrollableState, topBarPx: Int, bottomBarPx: Int, washColor: androidx.compose.ui.graphics.Color) -> Modifier {
        let topStyle = topBarPx > 0 ? effects?.style(for: Edge.top) : nil
        let bottomStyle = bottomBarPx > 0 ? effects?.style(for: Edge.bottom) : nil
        guard topStyle != nil || bottomStyle != nil else {
            return self
        }

        // Observe scrolling outside of composition and read the visibility while drawing, so scrolling only redraws
        let topVisibility = remember { Animatable(Float(0.0)) }
        let bottomVisibility = remember { Animatable(Float(0.0)) }
        LaunchedEffect(state) {
            snapshotFlow { state.canScrollBackward }.collectLatest { isScrolled in
                topVisibility.animateTo(isScrolled ? Float(1.0) : Float(0.0))
            }
        }
        LaunchedEffect(state) {
            snapshotFlow { state.canScrollForward }.collectLatest { isScrolled in
                bottomVisibility.animateTo(isScrolled ? Float(1.0) : Float(0.0))
            }
        }

        let contentLayer = rememberGraphicsLayer()
        let topBlurLayer = rememberGraphicsLayer()
        let bottomBlurLayer = rememberGraphicsLayer()
        // Blurring needs RenderEffect, which arrived in Android 12. Earlier versions only wash the content out
        let canBlur = android.os.Build.VERSION.SDK_INT >= 31
        return drawWithContent {
            let topAlpha = topStyle == nil ? Float(0.0) : topVisibility.value
            let bottomAlpha = bottomStyle == nil ? Float(0.0) : bottomVisibility.value
            if topAlpha <= Float(0.0) && bottomAlpha <= Float(0.0) {
                drawContent()
            } else {
                // SKIP REPLACE: contentLayer.record { this@drawWithContent.drawContent() }
                contentLayer.record { drawContent() }
                drawLayer(contentLayer)

                let width = size.width
                let height = size.height
                for isTop in [true, false] {
                    let style = isTop ? topStyle : bottomStyle
                    let alpha = isTop ? topAlpha : bottomAlpha
                    guard let style, alpha > Float(0.0) else {
                        continue
                    }
                    let isHard = style == ScrollEdgeEffectStyle.hard
                    let tail = isHard ? Float(0.0) : Float(style == ScrollEdgeEffectStyle.soft ? softScrollEdgeEffectTail : automaticScrollEdgeEffectTail) * density
                    let length = min(height, Float(isTop ? topBarPx : bottomBarPx) + tail)
                    let lengthPx = Int(length)
                    guard lengthPx > 0 else {
                        continue
                    }
                    let regionTop = isTop ? Float(0.0) : height - Float(lengthPx)

                    // Colors run from the outer edge of the screen inward
                    let maskColors: kotlin.collections.List<androidx.compose.ui.graphics.Color>
                    let washColors: kotlin.collections.List<androidx.compose.ui.graphics.Color>
                    if isHard {
                        maskColors = listOf(androidx.compose.ui.graphics.Color.Black, androidx.compose.ui.graphics.Color.Black)
                        washColors = listOf(washColor.copy(alpha: washColor.alpha * Float(0.55)), washColor.copy(alpha: washColor.alpha * Float(0.55)))
                    } else {
                        maskColors = listOf(androidx.compose.ui.graphics.Color.Black, androidx.compose.ui.graphics.Color.Black, androidx.compose.ui.graphics.Color.Black.copy(alpha: Float(0.8)), androidx.compose.ui.graphics.Color.Transparent)
                        washColors = listOf(washColor.copy(alpha: washColor.alpha * Float(0.75)), washColor.copy(alpha: washColor.alpha * Float(0.45)), washColor.copy(alpha: washColor.alpha * Float(0.2)), washColor.copy(alpha: Float(0.0)))
                    }

                    if canBlur {
                        let blurLayer = isTop ? topBlurLayer : bottomBlurLayer
                        let blurRadius = Float(scrollEdgeEffectBlurRadius) * density
                        blurLayer.renderEffect = BlurEffect(blurRadius, blurRadius, TileMode.Clamp)
                        // Offscreen, so the mask below only cuts into this layer
                        blurLayer.compositingStrategy = CompositingStrategy.Offscreen
                        blurLayer.clip = true
                        blurLayer.alpha = alpha
                        blurLayer.record(size: IntSize(Int(width), lengthPx)) {
                            translate(left: Float(0.0), top: -regionTop) {
                                drawLayer(contentLayer)
                            }
                            if !isHard {
                                let colors = isTop ? maskColors : maskColors.reversed()
                                drawRect(brush: Brush.verticalGradient(colors, startY: Float(0.0), endY: Float(lengthPx)), blendMode: BlendMode.DstIn)
                            }
                        }
                        translate(left: Float(0.0), top: regionTop) {
                            drawLayer(blurLayer)
                        }
                    }
                    let colors = isTop ? washColors : washColors.reversed()
                    drawRect(brush: Brush.verticalGradient(colors, startY: regionTop, endY: regionTop + Float(lengthPx)), topLeft: Offset(Float(0.0), regionTop), size: Size(width, Float(lengthPx)), alpha: alpha)
                }
            }
        }
    }
}
#endif
#endif
