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
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.BlurEffect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.TileMode
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.layer.CompositingStrategy
import androidx.compose.ui.graphics.layer.GraphicsLayer
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.IntSize
import kotlinx.coroutines.flow.collectLatest

/// The scroll edge effects set by `scrollEdgeEffectStyle(_:for:)` and `scrollEdgeEffectHidden(_:for:)`.
///
/// Effects are drawn beneath the top and bottom bars only, so only those edges are kept.
struct ScrollEdgeEffects: Equatable {
    var top: ScrollEdgeEffectStyle? = nil
    var bottom: ScrollEdgeEffectStyle? = nil
    /// The edges that a style has been set for. Other edges show no effect, even when they aren't hidden.
    var styledEdges = Edge.Set(rawValue: 0)
    var hiddenEdges = Edge.Set(rawValue: 0)

    /// Sets `style` on `edges`. A `nil` style restores `.automatic`.
    func settingStyle(_ style: ScrollEdgeEffectStyle?, for edges: Edge.Set) -> ScrollEdgeEffects {
        var effects = self
        if edges.contains(Edge.Set.top) {
            effects.top = style
        }
        if edges.contains(Edge.Set.bottom) {
            effects.bottom = style
        }
        effects.styledEdges = Edge.Set(rawValue: styledEdges.rawValue | (edges.rawValue & Edge.Set.vertical.rawValue))
        return effects
    }

    /// Hides, or shows again, the effects on `edges`.
    func settingHidden(_ hidden: Bool, for edges: Edge.Set) -> ScrollEdgeEffects {
        var effects = self
        let verticalEdges = edges.rawValue & Edge.Set.vertical.rawValue
        effects.hiddenEdges = Edge.Set(rawValue: hidden ? hiddenEdges.rawValue | verticalEdges : hiddenEdges.rawValue & ~verticalEdges)
        return effects
    }

    /// The style drawn at `edge`, or `nil` when the edge shows no effect.
    ///
    /// An edge shows no effect when it has no style or is hidden. `.automatic` gives each bar its standard look: the
    /// `.hard` style beneath a top bar, and the bar's usual look at the bottom.
    func style(for edge: Edge) -> ScrollEdgeEffectStyle? {
        let edgeSet = Edge.Set(edge)
        guard styledEdges.contains(edgeSet) && !hiddenEdges.contains(edgeSet) else {
            return nil
        }
        switch edge {
        case .top:
            let style = top ?? ScrollEdgeEffectStyle.automatic
            return style == ScrollEdgeEffectStyle.automatic ? ScrollEdgeEffectStyle.hard : style
        case .bottom:
            let style = bottom ?? ScrollEdgeEffectStyle.automatic
            return style == ScrollEdgeEffectStyle.automatic ? nil : style
        default:
            return nil
        }
    }

    /// The edges that show an effect.
    var effectEdges: Edge.Set {
        var edges = Edge.Set(rawValue: 0)
        if style(for: Edge.top) != nil {
            edges.insert(Edge.Set.top)
        }
        if style(for: Edge.bottom) != nil {
            edges.insert(Edge.Set.bottom)
        }
        return edges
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
    let bar: FloatingBar

    init(bar: FloatingBar) {
        self.bar = bar
    }

    var visibleTopBarBottomPx: Float {
        return topBarBottomPx.value - bar.displacement(underlay: true)
    }

    /// The bottom of the top bar.
    let topBarBottomPx: MutableState<Float> = mutableStateOf(Float(0.0))
    /// The top of the bottom bar, or 0 before it is placed.
    let bottomBarTopPx: MutableState<Float> = mutableStateOf(Float(0.0))
}

/// The bar edges that a vertical scroll container with `effects` extends beneath.
///
/// A container extends under the bars of its navigation stack at edges that show an effect, and pads its content by
/// the same amount so that the content starts and ends clear of the bars. It then draws its effects in the bar regions.
@Composable func scrollEdgeEffectBarEdges(_ effects: ScrollEdgeEffects?) -> Edge.Set {
    guard let effects else {
        return Edge.Set(rawValue: 0)
    }
    // Never extend beneath the system bars alone
    let bars = EnvironmentValues.shared._scrollEdgeEffectBars
    let systemBars = EnvironmentValues.shared._safeArea?.absoluteSystemBarEdges ?? Edge.Set(rawValue: 0)
    return Edge.Set(rawValue: bars.rawValue & effects.effectEdges.rawValue & ~systemBars.rawValue)
}

/// The bars in `bars` that a container has extended beneath, given its safe area `expansion`.
func scrollEdgeEffectBarsBeneath(_ bars: Edge.Set, expansion: IntRect) -> Edge.Set {
    var beneath = Edge.Set(rawValue: 0)
    if bars.contains(Edge.Set.top) && expansion.top > 0 {
        beneath.insert(Edge.Set.top)
    }
    if bars.contains(Edge.Set.bottom) && expansion.bottom > 0 {
        beneath.insert(Edge.Set.bottom)
    }
    return beneath
}

/// The safe area edges that a vertical scroll container with `effects` checks it is against, given the `bars` it may extend beneath.
func scrollEdgeEffectCheckEdges(_ effects: ScrollEdgeEffects?, bars: Edge.Set) -> Edge.Set {
    return Edge.Set(rawValue: bars.rawValue | (effects?.effectEdges.rawValue ?? 0) | Edge.Set.bottom.rawValue)
}

/// Tells the navigation stack which of its bars have scroll edge effects beneath them, so it can drop their backgrounds.
///
/// This goes by the edges with effects that the container is against, rather than the bars it has already extended
/// beneath. A bar's position is only known once it has been measured, and waiting for that would show the bar's
/// background for a few frames after a push.
@Composable func contributeScrollEdgeEffectBars(context: ComposeContext, effects: ScrollEdgeEffects?, adjacentEdges: Edge.Set) {
    let bars = Edge.Set(rawValue: (effects?.effectEdges.rawValue ?? 0) & adjacentEdges.rawValue & Edge.Set.vertical.rawValue)
    if bars.rawValue != 0 {
        PreferenceValues.shared.contribute(context: context, key: ScrollEdgeEffectBarsPreferenceKey.self, value: bars)
    }
}

/// The color that a scroll container's edge effects wash content toward: the nearest solid background, or the default background.
@Composable func scrollEdgeEffectWashColor() -> androidx.compose.ui.graphics.Color {
    return EnvironmentValues.shared._scrollEdgeEffectBackground?.asColor(opacity: 1.0, animationContext: nil) ?? Color.background.colorImpl()
}

/// The nearest background set with `background(_:ignoresSafeAreaEdges:)`, which a scroll container fills the bar
/// regions it extends beneath with, so the background carries on behind the bars as the content does.
@Composable func scrollEdgeEffectBackdrop() -> Brush? {
    guard let style = EnvironmentValues.shared._scrollEdgeEffectBackground else {
        return nil
    }
    if let color = style.asColor(opacity: 1.0, animationContext: nil) {
        return androidx.compose.ui.graphics.SolidColor(color)
    }
    return style.asBrush(opacity: 1.0, animationContext: nil)
}

struct ScrollEdgeEffectBarsPreferenceKey: PreferenceKey {
    static let defaultValue = Edge.Set(rawValue: 0)

    static func reduce(value: inout Edge.Set, nextValue: () -> Edge.Set) {
        value.formUnion(nextValue())
    }
}

/// How far a `.soft` effect reaches past the bar.
private let softScrollEdgeEffectTail = 24.0
/// The blur radius of content beneath a bar.
private let scrollEdgeEffectBlurRadius = 12.0
/// The scale that content is blurred at. Blurring a smaller copy costs far less and looks the same.
private let scrollEdgeEffectBlurScale = Float(0.5)

/// The effect at a top or bottom edge, with the drawing objects it reuses from frame to frame.
final class ScrollEdgeEffectRegion {
    let isTop: Bool
    let isHard: Bool
    /// How far the effect reaches past the bar.
    let tailPx: Float
    let blurLayer: GraphicsLayer?
    /// The line drawn along the bar's edge by a `.hard` effect.
    let dividerColor: androidx.compose.ui.graphics.Color
    // Colors run from the start of the region to its end
    private let maskColors: kotlin.collections.List<androidx.compose.ui.graphics.Color>
    private let washColors: kotlin.collections.List<androidx.compose.ui.graphics.Color>
    private var brushLengthPx = -1
    private var maskBrush: Brush? = nil
    private var washBrush: Brush? = nil

    init(isTop: Bool, style: ScrollEdgeEffectStyle, washColor: androidx.compose.ui.graphics.Color, dividerColor: androidx.compose.ui.graphics.Color, density: Float, blurLayer: GraphicsLayer?) {
        self.isTop = isTop
        self.isHard = style == ScrollEdgeEffectStyle.hard
        self.tailPx = isHard ? Float(0.0) : Float(softScrollEdgeEffectTail) * density
        self.dividerColor = dividerColor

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
        self.maskColors = isTop ? maskColors : maskColors.reversed()
        self.washColors = isTop ? washColors : washColors.reversed()

        self.blurLayer = blurLayer
        if let blurLayer {
            // The layer holds a scaled down copy of the content, so scale the radius down with it
            let blurRadius = Float(scrollEdgeEffectBlurRadius) * density * scrollEdgeEffectBlurScale
            blurLayer.renderEffect = BlurEffect(blurRadius, blurRadius, TileMode.Clamp)
            // Offscreen, so the mask only cuts into this layer. A hard effect has no mask
            blurLayer.compositingStrategy = isHard ? CompositingStrategy.Auto : CompositingStrategy.Offscreen
            blurLayer.clip = true
        }
    }

    /// The mask brush, running from 0 to `lengthPx`.
    func maskBrush(lengthPx: Int) -> Brush {
        updateBrushes(lengthPx: lengthPx)
        return maskBrush!
    }

    /// The wash brush, running from 0 to `lengthPx`.
    func washBrush(lengthPx: Int) -> Brush {
        updateBrushes(lengthPx: lengthPx)
        return washBrush!
    }

    // Regions only change length while their bar moves, so keep the brushes until then
    private func updateBrushes(lengthPx: Int) {
        guard lengthPx != brushLengthPx else {
            return
        }
        maskBrush = Brush.verticalGradient(maskColors, startY: Float(0.0), endY: Float(lengthPx))
        washBrush = Brush.verticalGradient(washColors, startY: Float(0.0), endY: Float(lengthPx))
        brushLengthPx = lengthPx
    }
}

extension Modifier {
    /// Draws the scroll edge effects beneath the bars at the top and bottom of a vertical scroll container.
    ///
    /// While content is scrolled beneath a bar, the bar region shows that content blurred and washed toward `washColor`.
    /// `.hard` stops sharply at the bar's edge with a divider line, while `.soft` fades out a little way past it. Each
    /// region follows the bar's current bounds rather than the container's layout, so safe areas that the container
    /// also extends beneath, such as `safeAreaInset` views, don't enlarge it.
    /// Place this before the scroll modifier, so that it covers the visible region rather than the scrolling content.
    ///
    /// - Parameters:
    ///   - bars: The bars that the container extends beneath.
    ///   - backdrop: What to fill the container with behind its content, so that a background set around the container
    ///     also shows beneath the bars.
    @Composable func scrollEdgeEffects(_ effects: ScrollEdgeEffects?, state: ScrollableState, bars: Edge.Set, washColor: androidx.compose.ui.graphics.Color, backdrop: Brush? = nil) -> Modifier {
        let topStyle = bars.contains(Edge.Set.top) ? effects?.style(for: Edge.top) : nil
        let bottomStyle = bars.contains(Edge.Set.bottom) ? effects?.style(for: Edge.bottom) : nil
        guard topStyle != nil || bottomStyle != nil, let barBounds = EnvironmentValues.shared._scrollEdgeEffectBarBounds else {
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

        // Where this container is, in the same coordinates as the bar bounds
        let containerTopPx = remember { mutableStateOf(Float(0.0)) }
        let containerBottomPx = remember { mutableStateOf(Float(0.0)) }
        let contentLayer = rememberGraphicsLayer()
        let topBlurLayer = rememberGraphicsLayer()
        let bottomBlurLayer = rememberGraphicsLayer()
        // Blurring needs RenderEffect, which arrived in Android 12. Earlier versions only wash the content out
        let canBlur = android.os.Build.VERSION.SDK_INT >= 31
        let dividerColor = Color.separator.colorImpl()
        return onGloballyPositioned { coordinates in
            let topPx = coordinates.positionInRoot().y
            containerTopPx.value = topPx
            containerBottomPx.value = topPx + Float(coordinates.size.height)
        }.drawWithCache {
            // Build the drawing objects once for each size, rather than on every frame
            let topRegion: ScrollEdgeEffectRegion? = topStyle == nil ? nil : ScrollEdgeEffectRegion(isTop: true, style: topStyle!, washColor: washColor, dividerColor: dividerColor, density: density, blurLayer: canBlur ? topBlurLayer : nil)
            let bottomRegion: ScrollEdgeEffectRegion? = bottomStyle == nil ? nil : ScrollEdgeEffectRegion(isTop: false, style: bottomStyle!, washColor: washColor, dividerColor: dividerColor, density: density, blurLayer: canBlur ? bottomBlurLayer : nil)
            // Content is blurred over its background, so the blur covers the sharp content beneath it
            let blurBackground: Brush = backdrop ?? androidx.compose.ui.graphics.SolidColor(washColor)
            return onDrawWithContent {
                if let backdrop {
                    drawRect(brush: backdrop)
                }
                let height = size.height
                // How far each bar covers this container
                var topLengthPx = 0
                if let topRegion, topVisibility.value > Float(0.0) {
                    let barPx = barBounds.visibleTopBarBottomPx - containerTopPx.value
                    if barPx > Float(0.0) {
                        topLengthPx = Int(min(height, barPx + topRegion.tailPx))
                    }
                }
                var bottomLengthPx = 0
                if let bottomRegion, bottomVisibility.value > Float(0.0), barBounds.bottomBarTopPx.value > Float(0.0) {
                    let barPx = containerBottomPx.value - barBounds.bottomBarTopPx.value
                    if barPx > Float(0.0) {
                        bottomLengthPx = Int(min(height, barPx + bottomRegion.tailPx))
                    }
                }

                if topLengthPx <= 0 && bottomLengthPx <= 0 {
                    drawContent()
                } else {
                    // SKIP REPLACE: contentLayer.record { this@onDrawWithContent.drawContent() }
                    contentLayer.record { drawContent() }
                    drawLayer(contentLayer)
                    if let topRegion, topLengthPx > 0 {
                        drawScrollEdgeEffect(topRegion, contentLayer: contentLayer, background: blurBackground, regionTop: Float(0.0), lengthPx: topLengthPx, alpha: topVisibility.value)
                    }
                    if let bottomRegion, bottomLengthPx > 0 {
                        drawScrollEdgeEffect(bottomRegion, contentLayer: contentLayer, background: blurBackground, regionTop: height - Float(bottomLengthPx), lengthPx: bottomLengthPx, alpha: bottomVisibility.value)
                    }
                }
            }
        }
    }
}

extension DrawScope {
    /// Draws `region`'s effect over the `lengthPx` rows of the content in `contentLayer` that start at `regionTop`.
    ///
    /// The content is blurred over `background`, so the blur hides the sharp content beneath it.
    func drawScrollEdgeEffect(_ region: ScrollEdgeEffectRegion, contentLayer: GraphicsLayer, background: Brush, regionTop: Float, lengthPx: Int, alpha: Float) {
        let containerSize = size
        let width = size.width
        let blurScale = scrollEdgeEffectBlurScale
        if let blurLayer = region.blurLayer {
            let maskBrush = region.maskBrush(lengthPx: lengthPx)
            let isHard = region.isHard
            blurLayer.alpha = alpha
            // Blur a scaled down copy of the region, then scale it back up
            let blurSize = IntSize(max(1, Int(width * blurScale)), max(1, Int(Float(lengthPx) * blurScale)))
            blurLayer.record(size: blurSize) {
                scale(scaleX: blurScale, scaleY: blurScale, pivot: Offset.Zero) {
                    translate(left: Float(0.0), top: -regionTop) {
                        drawRect(brush: background, size: containerSize)
                        drawLayer(contentLayer)
                    }
                    if !isHard {
                        drawRect(brush: maskBrush, size: Size(width, Float(lengthPx)), blendMode: BlendMode.DstIn)
                    }
                }
            }
            translate(left: Float(0.0), top: regionTop) {
                scale(scaleX: Float(1.0) / blurScale, scaleY: Float(1.0) / blurScale, pivot: Offset.Zero) {
                    drawLayer(blurLayer)
                }
            }
        }
        let washBrush = region.washBrush(lengthPx: lengthPx)
        translate(left: Float(0.0), top: regionTop) {
            drawRect(brush: washBrush, size: Size(width, Float(lengthPx)), alpha: alpha)
        }
        if region.isHard {
            // A hairline along the bar's edge
            let lineY = region.isTop ? regionTop + Float(lengthPx) - Float(1.0) : regionTop
            drawRect(color: region.dividerColor, topLeft: Offset(Float(0.0), lineY), size: Size(width, Float(1.0)), alpha: alpha)
        }
    }
}
#endif
#endif
