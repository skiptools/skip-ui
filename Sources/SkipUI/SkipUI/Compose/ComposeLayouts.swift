// Copyright 2023–2026 Skip
#if SKIP
import android.util.Log
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.requiredHeight
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.dp
import kotlin.math.abs
import kotlin.math.roundToInt

/// Compose a view with the given frame.
@Composable func FrameLayout(content: Renderable, context: ComposeContext, width: CGFloat?, height: CGFloat?, alignment: Alignment) {
    var modifier = context.modifier
    if let width {
        modifier = modifier.requiredWidth(width.dp)
    }
    if let height {
        modifier = modifier.requiredHeight(height.dp)
    }

    // If our content has a zIndex, we need to pull it into our modifiers so that it applies within the original
    // parent container. Otherwise the Box we use below would hide it
    modifier = ZIndexModifier.consume(for: content, with: modifier)

    ComposeContainer(modifier: modifier, fixedWidth: width != nil, fixedHeight: height != nil) { modifier in
        let overflowAlignment = Alignment(horizontal: width != nil ? alignment.horizontal : context.overflowAlignment.horizontal, vertical: height != nil ? alignment.vertical : context.overflowAlignment.vertical)
        let contentContext = context.content().aligningOverflow(overflowAlignment)
        Box(modifier: modifier, contentAlignment: alignment.asComposeAlignment()) {
            content.Render(context: contentContext)
        }
    }
}

/// Compose a view with the given frame.
@Composable func FrameLayout(content: Renderable, context: ComposeContext, minWidth: CGFloat?, idealWidth: CGFloat?, maxWidth: CGFloat?, minHeight: CGFloat?, idealHeight: CGFloat?, maxHeight: CGFloat?, alignment: Alignment) {
    ComposeFlexibleContainer(modifier: context.modifier, flexibleWidthIdeal: flexibleLayoutFloat(idealWidth), flexibleWidthMin: flexibleLayoutFloat(minWidth), flexibleWidthMax: flexibleLayoutFloat(maxWidth), flexibleHeightIdeal: flexibleLayoutFloat(idealHeight), flexibleHeightMin: flexibleLayoutFloat(minHeight), flexibleHeightMax: flexibleLayoutFloat(maxHeight)) { modifier in
        let horizontal = flexibleOverflowAlignment(alignment.horizontal, min: minWidth, max: maxWidth, outer: context.overflowAlignment.horizontal, center: HorizontalAlignment.center)
        let vertical = flexibleOverflowAlignment(alignment.vertical, min: minHeight, max: maxHeight, outer: context.overflowAlignment.vertical, center: VerticalAlignment.center)
        let contentContext = context.content().aligningOverflow(Alignment(horizontal: horizontal, vertical: vertical))
        Box(modifier: modifier, contentAlignment: alignment.asComposeAlignment()) {
            content.Render(context: contentContext)
        }
    }
}

/// Without a minimum, a frame grows to its content up to its maximum, so its alignment only matters past it.
private func flexibleOverflowAlignment<T>(_ alignment: T, min: CGFloat?, max: CGFloat?, outer: T, center: T) -> T {
    if min != nil {
        return alignment
    } else if max == nil || max == Double.infinity {
        return outer
    } else {
        return center // Whether the content reaches the maximum is only known at layout
    }
}

private func flexibleLayoutFloat(_ value: CGFloat?) -> Float? {
    guard let value else {
        return nil
    }
    return value == Double.infinity ? Float.flexibleFill : Float(value)
}

/// Compose a view with the given background.
@Composable func BackgroundLayout(content: Renderable, context: ComposeContext, background: View, alignment: Alignment) {
    TargetViewLayout(context: context, isOverlay: false, alignment: alignment, target: { content.Render(context: $0) }, dependent: { background.Compose(context: $0) })
}

/// Compose a view with the given overlay.
@Composable func OverlayLayout(content: Renderable, context: ComposeContext, overlay: View, alignment: Alignment) {
    TargetViewLayout(context: context, isOverlay: true, alignment: alignment, target: { content.Render(context: $0) }, dependent: { overlay.Compose(context: $0) })
}

/// Compose a view with the given mask.
/// The mask view's alpha channel is used to clip the content.
@Composable func MaskLayout(content: Renderable, context: ComposeContext, mask: View, alignment: Alignment) {
    // We use CompositingStrategy.Offscreen to render content and mask into an offscreen buffer
    // Then apply BlendMode.DstIn which keeps the destination (content) only where the source (mask) has alpha
    ComposeContainer(modifier: context.modifier) { modifier in
        Layout(modifier: modifier.graphicsLayer(compositingStrategy: CompositingStrategy.Offscreen), content: {
            // First render the content
            content.Render(context: context.content())
            // Then render the mask with DstIn blend mode - this will use mask's alpha to clip content
            ComposeContainer(fixedWidth: true, fixedHeight: true) { maskModifier in
                Box(modifier: maskModifier.graphicsLayer(compositingStrategy: CompositingStrategy.Offscreen, blendMode: BlendMode.DstIn)) {
                    mask.Compose(context: context.content().aligningOverflow(alignment))
                }
            }
        }) { measurables, constraints in
            guard !measurables.isEmpty() else {
                return layout(width: 0, height: 0) {}
            }
            // Base layout entirely on the content view size
            let contentPlaceable = measurables[0].measure(constraints)
            let maskConstraints = Constraints(maxWidth: contentPlaceable.width, maxHeight: contentPlaceable.height)
            let maskPlaceables = measurables.drop(1).map { $0.measure(maskConstraints) }
            layout(width: contentPlaceable.width, height: contentPlaceable.height) {
                contentPlaceable.placeRelative(x: 0, y: 0)
                for maskPlaceable in maskPlaceables {
                    let (x, y) = placeContent(width: maskPlaceable.width, height: maskPlaceable.height, inWidth: contentPlaceable.width, inHeight: contentPlaceable.height, alignment: alignment)
                    maskPlaceable.placeRelative(x: x, y: y)
                }
            }
        }
    }
}

@Composable func TargetViewLayout(context: ComposeContext, isOverlay: Bool, alignment: Alignment, target: @Composable (ComposeContext) -> Void, dependent: @Composable (ComposeContext) -> Void) {
    // ComposeContainer is needed to properly handle content that fills width/height
    ComposeContainer(modifier: context.modifier) { modifier in
        Layout(modifier: modifier, content: {
            target(context.content())
            // Dependent view lays out with fixed bounds dictated by the target view size
            ComposeContainer(fixedWidth: true, fixedHeight: true) { modifier in
                dependent(context.content(modifier: modifier).aligningOverflow(alignment))
            }
        }) { measurables, constraints in
            guard !measurables.isEmpty() else {
                return layout(width: 0, height: 0) {}
            }
            // Base layout entirely on the target view size
            let targetPlaceable = measurables[0].measure(constraints)
            let dependentConstraints = Constraints(maxWidth: targetPlaceable.width, maxHeight: targetPlaceable.height)
            let dependentPlaceables = measurables.drop(1).map { $0.measure(dependentConstraints) }
            layout(width: targetPlaceable.width, height: targetPlaceable.height) {
                if !isOverlay {
                    for dependentPlaceable in dependentPlaceables {
                        let (x, y) = placeContent(width: dependentPlaceable.width, height: dependentPlaceable.height, inWidth: targetPlaceable.width, inHeight: targetPlaceable.height, alignment: alignment)
                        dependentPlaceable.placeRelative(x: x, y: y)
                    }
                }
                targetPlaceable.placeRelative(x: 0, y: 0)
                if isOverlay {
                    for dependentPlaceable in dependentPlaceables {
                        let (x, y) = placeContent(width: dependentPlaceable.width, height: dependentPlaceable.height, inWidth: targetPlaceable.width, inHeight: targetPlaceable.height, alignment: alignment)
                        dependentPlaceable.placeRelative(x: x, y: y)
                    }
                }
            }
        }
    }
}

/// Layout the given view to ignore the given safe areas.
@Composable func IgnoresSafeAreaLayout(content: Renderable, context: ComposeContext, expandInto: Edge.Set, logTag: String = "") {
    ComposeContainer(modifier: context.modifier) { modifier in
        let extendsBackground = content is Color && expandInto.contains(Edge.Set.bottom)
        IgnoresSafeAreaLayout(expandInto: expandInto, checkEdges: expandInto, modifier: modifier, preservesEdgesDuringScale: extendsBackground || expandInto.contains(Edge.Set.top), logTag: logTag) { _, edges in
            let overflow = sheetOverflow(isBottomAdjacent: extendsBackground && edges.contains(Edge.Set.bottom))
            let pixels = with(LocalDensity.current) { overflow.roundToPx() }
            let backgroundModifier = pixels > 0 ? extendingSheetViewport(Modifier, overflowPixels: pixels) : Modifier
            content.Render(context: context.content(modifier: backgroundModifier))
        }
    }
}

/// Layout the given content ignoring the given safe areas.
///
/// - Parameter expandInto: Which safe area edges to expand into, if adjacent. Any expansion will be passed to
///     the given closure as a pixel rect.
/// - Parameter checkEdges: Which edges to check to see if we're against a safe area. Any matching edges will be
///     passed to the given closure.
/// - Parameter scrollInto: Which edges to expand into, if adjacent, as far as content may scroll beneath them (see
///     `SafeArea.scrollableBoundsPx`). Edges in `expandInto` expand fully instead.
/// - Parameter bottomAdjacencyTolerancePx: Distance from the bottom safe boundary still considered adjacent.
/// - Parameter preservesEdgesDuringScale: Whether to keep the last known adjacent edges while the layout is visually scaled.
/// - Parameter logTag: When non-empty, emits Android ``Log`` lines with tag `SkipUI.ISAL.<logTag>` (e.g. filter logcat `SkipUI.ISAL.List`).
@Composable func IgnoresSafeAreaLayout(expandInto: Edge.Set, checkEdges: Edge.Set = [], scrollInto: Edge.Set = [], modifier: Modifier = Modifier, bottomAdjacencyTolerancePx: Float = Float(0.1), preservesEdgesDuringScale: Bool = false, logTag: String = "", target: @Composable (IntRect, Edge.Set) -> Void) {
    guard let safeArea = EnvironmentValues.shared._safeArea else {
        if !logTag.isEmpty {
            Log.d("SkipUI.ISAL.\(logTag)", "no SafeArea in environment; skipping expansion")
        }
        Layout(modifier: modifier, content: {
            target(IntRect.Zero, [])
        }) { measurables, constraints in
            guard !measurables.isEmpty() else {
                return layout(width: 0, height: 0) {}
            }
            let targetPlaceables = measurables.map { $0.measure(constraints) }
            layout(width: targetPlaceables[0].width, height: targetPlaceables[0].height) {
                for targetPlaceable in targetPlaceables {
                    targetPlaceable.placeRelative(x = 0, y = 0)
                }
            }
        }
        return
    }

    let effectiveBottomAdjacencyTolerancePx = max(
        bottomAdjacencyTolerancePx,
        safeArea.presentationBoundsPx.bottom - safeArea.safeBoundsPx.bottom
    )

    if !logTag.isEmpty {
        LaunchedEffect(logTag, expandInto.rawValue, checkEdges.rawValue) {
            Log.d("SkipUI.ISAL.\(logTag)", "init expandInto=\(expandInto) checkEdges=\(checkEdges) edgesState(initial)=\(checkEdges)")
        }
    }

    // Note: We only allow edges we're interested in to affect our internal state and output. This is critical
    // for reducing recompositions, especially during e.g. navigation animations. We also match our internal
    // state to our output to ensure we aren't re-calling the target block when output hasn't changed
    let edgesState = remember { mutableStateOf(checkEdges) }
    let edges = edgesState.value
    let isRTL = LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl
    let presentation = safeArea.presentationBoundsPx
    let safe = safeArea.safeBoundsPx
    let scrollable = safeArea.scrollableBoundsPx
    // The distance to expand by on an edge: fully if we ignore its safe area, or as far as content may scroll beneath it
    let expansion: (Edge.Set, Float, Float, Float) -> Int = { edge, safeDistance, presentationDistance, scrollableDistance in
        guard edges.contains(edge) else {
            return 0
        }
        if expandInto.contains(edge) {
            return Int(safeDistance - presentationDistance)
        } else if scrollInto.contains(edge) {
            return max(0, Int(safeDistance - scrollableDistance))
        } else {
            return 0
        }
    }
    let expansionTop = expansion(Edge.Set.top, safe.top, presentation.top, scrollable.top)
    let expansionBottom = expansion(Edge.Set.bottom, -safe.bottom, -presentation.bottom, -scrollable.bottom)
    let expansionLeft = expansion(isRTL ? Edge.Set.trailing : Edge.Set.leading, safe.left, presentation.left, scrollable.left)
    let expansionRight = expansion(isRTL ? Edge.Set.leading : Edge.Set.trailing, -safe.right, -presentation.right, -scrollable.right)

    var (safeLeft, safeTop, safeRight, safeBottom) = safeArea.safeBoundsPx
    safeLeft -= expansionLeft
    safeTop -= expansionTop
    safeRight += expansionRight
    safeBottom += expansionBottom

    let contentSafeBounds = Rect(top: safeTop, left: safeLeft, bottom: safeBottom, right: safeRight)
    // Content may no longer scroll beneath any part of the safe area that we expanded into
    let contentScrollableBounds = Rect(top: min(scrollable.top, safeTop), left: min(scrollable.left, safeLeft), bottom: max(scrollable.bottom, safeBottom), right: max(scrollable.right, safeRight))
    let contentSafeArea = SafeArea(presentation: safeArea.presentationBoundsPx, safe: contentSafeBounds, absoluteSystemBars: safeArea.absoluteSystemBarEdges, scrollable: contentScrollableBounds, presentationLayout: safeArea.presentationLayout, rootRelativeEdges: safeArea.rootRelativeEdges)
    // While a floating top bar slides away, the content beneath it moves up to take back its space. Reaching beneath
    // the bar, we undo that move as we lay out, so that we stay in place and what we expand into never moves
    let floatingTopBar = expansionTop > 0 ? EnvironmentValues.shared._floatingTopBar : nil
    let expandedTopPx = safeArea.safeBoundsPx.top - Float(expansionTop)
    EnvironmentValues.shared.setValues {
        $0.set_safeArea(contentSafeArea)
        // Adding a new provider invalidates the entire subtree. Only clear a bar we inherited.
        if floatingTopBar != nil {
            // Our content no longer moves with the bar
            $0.set_floatingTopBar(nil)
        }
        return ComposeResult.ok
    } in: {
        Layout(modifier: modifier.onGloballyPositioned { coordinates in
            let bounds = coordinates.boundsInWindow()
            guard bounds != Rect.Zero else {
                return
            }
            if preservesEdgesDuringScale {
                // A predictive back gesture scales a dialog's or split view column's drawing without changing its layout.
                let origin = coordinates.localToWindow(Offset.Zero)
                let height = Float(coordinates.size.height)
                let bottom = coordinates.localToWindow(Offset(x: Float(0.0), y: height))
                // Its first frames scale by so little that our height barely changes, yet our edges can already move by more
                // than the 0.1 px that adjacency allows. So go by how far the scale could move an edge in the window
                guard abs(bottom.y - origin.y - height) * presentation.height <= Float(0.05) * height else {
                    return
                }
            }
            let probeEdges = expandInto.union(checkEdges).union(scrollInto)
            // Our bounds are from this layout pass, so compare them with the safe area as of this pass too
            let newEdges = adjacentSafeAreaEdges(bounds: bounds, safeBounds: safeArea.currentSafeBoundsPx(), isRTL: isRTL, checkEdges: probeEdges, bottomTolerancePx: effectiveBottomAdjacencyTolerancePx)
            if !logTag.isEmpty {
                let previous = edgesState.value
                if newEdges != previous {
                    Log.d("SkipUI.ISAL.\(logTag)", "onGloballyPositionedInWindow adjacentEdges \(previous) -> \(newEdges) (probeEdges=\(probeEdges))")
                }
            }
            edgesState.value = newEdges
        }, content: {
            let expansion = IntRect(top: expansionTop, left: expansionLeft, bottom: expansionBottom, right: expansionRight)
            target(expansion, edges.intersection(checkEdges))
        }) { measurables, constraints in
            guard !measurables.isEmpty() else {
                return layout(width: 0, height: 0) {}
            }
            // Guard the arithmetic: in an intrinsic measurement pass (e.g. a parent fill in a
            // scroll direction using IntrinsicSize.Max) Compose calls measure with
            // maxHeight == Constraints.Infinity, and adding the expansion overflows Int to a
            // negative value, crashing Constraints.copy. Preserve Infinity and never go below
            // the min constraints
            var floatingTopBarSlide = 0
            if let floatingTopBar, expandedTopPx < floatingTopBar.safeTopPx.value - Float(0.5) {
                floatingTopBarSlide = min(expansionTop, floatingTopBar.slidePx.roundToInt())
            }
            let expansionTop = expansionTop - floatingTopBarSlide
            let updatedConstraints = constraints.copy(maxWidth: constraint(constraints.maxWidth, adding: expansionLeft + expansionRight, atLeast: constraints.minWidth), maxHeight: constraint(constraints.maxHeight, adding: expansionTop + expansionBottom, atLeast: constraints.minHeight))
            let targetPlaceables = measurables.map { $0.measure(updatedConstraints) }
            // Report our unexpanded size and draw the target beyond our bounds. Reporting the expanded size relies on the
            // parent centering the excess, which stacks that lay out by measured size do not do
            let width = min(max(targetPlaceables[0].width - expansionLeft - expansionRight, constraints.minWidth), constraints.maxWidth)
            let height = min(max(targetPlaceables[0].height - expansionTop - expansionBottom, constraints.minHeight), constraints.maxHeight)
            layout(width: width, height: height) {
                let expansionLeading = isRTL ? expansionRight : expansionLeft
                for targetPlaceable in targetPlaceables {
                    targetPlaceable.placeRelative(x = -expansionLeading, y = -expansionTop)
                }
            }
        }
    }
}

private func adjacentSafeAreaEdges(bounds: Rect, safeBounds: Rect, isRTL: Bool, checkEdges: Edge.Set, bottomTolerancePx: Float = Float(0.1)) -> Edge.Set {
    var edges: Edge.Set = []
    if checkEdges.contains(Edge.Set.top), bounds.top <= safeBounds.top + 0.1 {
        edges.insert(Edge.Set.top)
    }
    if checkEdges.contains(Edge.Set.bottom), bounds.bottom >= safeBounds.bottom - bottomTolerancePx {
        edges.insert(Edge.Set.bottom)
    }
    if isRTL {
        if checkEdges.contains(Edge.Set.leading), bounds.right >= safeBounds.right - 0.1 {
            edges.insert(Edge.Set.leading)
        }
        if checkEdges.contains(Edge.Set.trailing), bounds.left <= safeBounds.left + 0.1 {
            edges.insert(Edge.Set.trailing)
        }
    } else {
        if checkEdges.contains(Edge.Set.leading), bounds.left <= safeBounds.left + 0.1 {
            edges.insert(Edge.Set.leading)
        }
        if checkEdges.contains(Edge.Set.trailing), bounds.right >= safeBounds.right - 0.1 {
            edges.insert(Edge.Set.trailing)
        }
    }
    return edges
}

/// Layout the given view with the given padding.
@Composable func PaddingLayout(content: Renderable, padding: EdgeInsets, context: ComposeContext) {
    PaddingLayout(padding: padding, context: context) { content.Render($0) }
}

@Composable func PaddingLayout(padding: EdgeInsets, context: ComposeContext, target: @Composable (ComposeContext) -> Void) {
    ComposeContainer(modifier: context.modifier) { modifier in
        let density = LocalDensity.current
        let topPx = with(density) { padding.top.dp.roundToPx() }
        let bottomPx = with(density) { padding.bottom.dp.roundToPx() }
        let leadingPx = with(density) { padding.leading.dp.roundToPx() }
        let trailingPx = with(density) { padding.trailing.dp.roundToPx() }
        Layout(modifier: modifier, content = {
            target(context.content())
        }) { measurables, constraints in
            guard !measurables.isEmpty() else {
                return layout(width: 0, height: 0) {}
            }
            let updatedConstraints = constraints.copy(minWidth: constraint(constraints.minWidth, subtracting: leadingPx + trailingPx), minHeight: constraint(constraints.minHeight, subtracting: topPx + bottomPx), maxWidth: constraint(constraints.maxWidth, subtracting: leadingPx + trailingPx), maxHeight: constraint(constraints.maxHeight, subtracting: topPx + bottomPx))
            let targetPlaceables = measurables.map { $0.measure(updatedConstraints) }
            layout(width: targetPlaceables[0].width + leadingPx + trailingPx, height: targetPlaceables[0].height + topPx + bottomPx) {
                for targetPlaceable in targetPlaceables {
                    targetPlaceable.placeRelative(x: leadingPx, y: topPx)
                }
            }
        }
    }
}

/// Layout the given view with the given position.
@Composable func PositionLayout(content: Renderable, x: CGFloat, y: CGFloat, context: ComposeContext) {
    PositionLayout(x: x, y: y, context: context) { content.Render($0) }
}

@Composable func PositionLayout(x: CGFloat, y: CGFloat, context: ComposeContext, target: @Composable (ComposeContext) -> Void) {
    // SwiftUI expands to fill the available space and places within that
    Box(modifier: context.modifier.fillSize()) {
        let density = LocalDensity.current
        let xPx = with(density) { x.dp.roundToPx() }
        let yPx = with(density) { y.dp.roundToPx() }
        Layout(content = {
            target(context.content().aligningOverflow(.center))
        }) { measurables, constraints in
            guard !measurables.isEmpty() else {
                return layout(width: 0, height: 0) {}
            }
            let targetPlaceables = measurables.map { $0.measure(constraints) }
            layout(width: targetPlaceables[0].width, height: targetPlaceables[0].height) {
                for targetPlaceable in targetPlaceables {
                    targetPlaceable.placeRelative(x: xPx - targetPlaceable.width / 2, y: yPx - targetPlaceable.height / 2)
                }
            }
        }
    }
}

private func constraint(_ value: Int, subtracting: Int) -> Int {
    guard value != Int.MAX_VALUE else {
        return value
    }
    return max(0, value - subtracting)
}

private func constraint(_ value: Int, adding: Int, atLeast: Int) -> Int {
    guard value != Int.MAX_VALUE else {
        return value
    }
    return max(atLeast, value + adding)
}

func placeContent(width: Int, height: Int, inWidth: Int, inHeight: Int, alignment: Alignment) -> (Int, Int) {
    let centerX = (inWidth - width) / 2
    let centerY = (inHeight - height) / 2
    switch alignment {
    case .leading, .leadingFirstTextBaseline, .leadingLastTextBaseline:
        return (0, centerY)
    case .trailing, .trailingFirstTextBaseline, .trailingLastTextBaseline:
        return (inWidth - width, centerY)
    case .top:
        return (centerX, 0)
    case .bottom:
        return (centerX, inHeight - height)
    case .topLeading:
        return (0, 0)
    case .topTrailing:
        return (inWidth - width, 0)
    case .bottomLeading:
        return (0, inHeight - height)
    case .bottomTrailing:
        return (inWidth - width, inHeight - height)
    default:
        return (centerX, centerY)
    }
}

#endif
