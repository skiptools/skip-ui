// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
#if SKIP
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.dp
#elseif canImport(CoreGraphics)
import struct CoreGraphics.CGFloat
#endif

public struct SafeAreaRegions : OptionSet {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let container = SafeAreaRegions(rawValue: 1)
    public static let keyboard = SafeAreaRegions(rawValue: 2)
    public static let all = SafeAreaRegions(rawValue: 3)
}

#if SKIP
import androidx.compose.ui.geometry.Rect

/// Track safe area.
struct SafeArea: Equatable, CustomStringConvertible {
    /// Total bounds of presentation root.
    let presentationBoundsPx: Rect

    /// Safe bounds of presentation root.
    let safeBoundsPx: Rect

    /// The edges whose safe area is solely due to system bars.
    let absoluteSystemBarEdges: Edge.Set

    /// Bounds that scrolling content may scroll beneath, beyond the safe bounds, because the safe area on that edge is due to
    /// a floating bar, `safeAreaInset` or `safeAreaPadding`. Equal to the safe bounds where there is nothing to scroll beneath.
    let scrollableBoundsPx: Rect

    /// The presentation root's layout, which tells where it is in the current layout pass.
    let presentationLayout: PresentationLayout?

    /// The edges whose safe bounds follow the presentation root as it moves or resizes. Leading is left and trailing is
    /// right, as in `absoluteSystemBarEdges`. Edges that `safeAreaInset` or `safeAreaPadding` set from a view's bounds
    /// follow that view instead.
    let rootRelativeEdges: Edge.Set
    let topAnchor: NavigationAnchor?
    let bottomAnchor: NavigationAnchor?

    init(presentation: Rect, safe: Rect, absoluteSystemBars: Edge.Set = [], scrollable: Rect? = nil, presentationLayout: PresentationLayout? = nil, rootRelativeEdges: Edge.Set = .all, topAnchor: NavigationAnchor? = nil, bottomAnchor: NavigationAnchor? = nil) {
        self.presentationBoundsPx = presentation
        self.safeBoundsPx = safe
        self.absoluteSystemBarEdges = absoluteSystemBars
        self.scrollableBoundsPx = scrollable ?? safe
        self.presentationLayout = presentationLayout
        self.rootRelativeEdges = rootRelativeEdges
        self.topAnchor = topAnchor
        self.bottomAnchor = bottomAnchor
    }

    /// The safe bounds as of the current layout pass, for comparing with bounds measured in it.
    ///
    /// The safe area is composed from the presentation root's bounds as of an earlier layout pass. The root may have
    /// moved or resized since, as when the keyboard animates and the root is padded above it, so each root-relative safe
    /// edge moves with the corresponding edge of the root. Other edges keep their composed position.
    func currentSafeBoundsPx(floatingTopBar: FloatingBar?) -> Rect {
        let current = presentationLayout?.boundsInWindow() ?? presentationBoundsPx
        var (left, top, right, bottom) = safeBoundsPx
        top -= Float(floatingTopBar?.slidePx ?? 0)
        if rootRelativeEdges.contains(.leading) {
            left += current.left - presentationBoundsPx.left
        }
        if let topAnchor {
            top += topAnchor.topDelta
        } else if rootRelativeEdges.contains(.top) {
            top += current.top - presentationBoundsPx.top
        }
        if rootRelativeEdges.contains(.trailing) {
            right += current.right - presentationBoundsPx.right
        }
        if let bottomAnchor {
            bottom += bottomAnchor.bottomDelta
        } else if rootRelativeEdges.contains(.bottom) {
            bottom += current.bottom - presentationBoundsPx.bottom
        }
        return Rect(left: left, top: top, right: right, bottom: bottom)
    }

    /// Update the safe area for app chrome, such as a navigation or tab bar, that content does not scroll beneath.
    @Composable func insetting(_ edge: Edge, to value: Float) -> SafeArea {
        guard value > Float(0.0) else {
            return self
        }
        var systemBarEdges = absoluteSystemBarEdges
        var (safeLeft, safeTop, safeRight, safeBottom) = safeBoundsPx
        var (scrollLeft, scrollTop, scrollRight, scrollBottom) = scrollableBoundsPx
        switch edge {
        case .top:
            safeTop = value
            scrollTop = value
            systemBarEdges.remove(.top)
        case .bottom:
            safeBottom = value
            scrollBottom = value
            systemBarEdges.remove(.bottom)
        case .leading:
            safeLeft = value
            scrollLeft = value
            systemBarEdges.remove(.leading)
        case .trailing:
            safeRight = value
            scrollRight = value
            systemBarEdges.remove(.trailing)
        }
        return SafeArea(presentation: presentationBoundsPx, safe: Rect(top: safeTop, left: safeLeft, bottom: safeBottom, right: safeRight), absoluteSystemBars: systemBarEdges, scrollable: Rect(top: scrollTop, left: scrollLeft, bottom: scrollBottom, right: scrollRight), presentationLayout: presentationLayout, rootRelativeEdges: rootRelativeEdges, topAnchor: topAnchor, bottomAnchor: bottomAnchor)
    }

    /// Lets scrolling content scroll beneath a floating bar at the top, as far as `top`.
    ///
    /// Scroll views then extend beneath the bar and pad their content by its space, so that hiding the bar never resizes them.
    func scrollingBeneathTop(to top: Float) -> SafeArea {
        let (scrollLeft, scrollTop, scrollRight, scrollBottom) = scrollableBoundsPx
        return SafeArea(presentation: presentationBoundsPx, safe: safeBoundsPx, absoluteSystemBars: absoluteSystemBarEdges, scrollable: Rect(top: min(scrollTop, top), left: scrollLeft, bottom: scrollBottom, right: scrollRight), presentationLayout: presentationLayout, rootRelativeEdges: rootRelativeEdges, topAnchor: topAnchor, bottomAnchor: bottomAnchor)
    }

    /// Convert the measured bars to root coordinates once, at the container boundary.
    /// Only edges expanded into system bars start at the presentation boundary. A nested
    /// stack starts inside its parent’s bars. Floating controls let scroll views draw
    /// through to the previous safe edge while keeping the first and last rows reachable.
    /// When a sibling separates the container from an edge, anchor that bar to
    /// the container instead. It no longer follows changes to the root edge.
    func insettingBars(expanded: Edge.Set, container: NavigationBounds? = nil, bounds: Rect? = nil, top: Float = Float(0.0), bottom: Float = Float(0.0), leading: Float = Float(0.0), isRTL: Bool = false, floatingTop: Bool = false, floatingBottom: Bool = false) -> SafeArea {
        var edges = absoluteSystemBarEdges
        let bounds = container?.value ?? bounds
        var relative = rootRelativeEdges
        var (outerLeft, outerTop, outerRight, outerBottom) = presentationBoundsPx
        var topAnchor = self.topAnchor
        var bottomAnchor = self.bottomAnchor
        var (left, upper, right, lower) = safeBoundsPx
        var (scrollLeft, scrollTop, scrollRight, scrollBottom) = scrollableBoundsPx
        if top > 0 {
            let start = expanded.contains(Edge.Set.top) ? presentationBoundsPx.top : upper
            let origin = max(start, bounds?.top ?? start)
            if origin > start {
                outerTop = origin
                relative.remove(.top)
            }
            if let container { topAnchor = NavigationAnchor(container: container, origin: origin) }
            upper = max(upper, origin + top)
            scrollTop = floatingTop ? max(safeBoundsPx.top, origin) : upper
            edges.remove(.top)
        }
        // When the keyboard covers the tab bar its measured inset becomes
        // zero, but a sibling below the tabs still limits the viewport.
        if bottom > 0 || (bounds?.bottom ?? lower) < lower - Float(0.5) {
            let end = expanded.contains(Edge.Set.bottom) ? presentationBoundsPx.bottom : lower
            let origin = min(end, bounds?.bottom ?? end)
            if origin < end {
                outerBottom = origin
                relative.remove(.bottom)
            }
            if let container { bottomAnchor = NavigationAnchor(container: container, origin: origin) }
            lower = min(lower, origin - bottom)
            scrollBottom = floatingBottom ? min(safeBoundsPx.bottom, origin) : lower
            edges.remove(.bottom)
        }
        if leading > 0 {
            if isRTL {
                if let bounds, bounds.right < right {
                    right = bounds.right
                    outerRight = right
                    relative.remove(.trailing)
                }
                right -= leading
                scrollRight = right
                edges.remove(.trailing)
            } else {
                if let bounds, bounds.left > left {
                    left = bounds.left
                    outerLeft = left
                    relative.remove(.leading)
                }
                left += leading
                scrollLeft = left
                edges.remove(.leading)
            }
        }
        let outer = Rect(top: outerTop, left: outerLeft, bottom: outerBottom, right: outerRight)
        return SafeArea(presentation: outer, safe: Rect(top: upper, left: left, bottom: lower, right: right), absoluteSystemBars: edges, scrollable: Rect(top: scrollTop, left: scrollLeft, bottom: scrollBottom, right: scrollRight), presentationLayout: presentationLayout, rootRelativeEdges: relative, topAnchor: topAnchor, bottomAnchor: bottomAnchor)
    }

    /// The safe area of content that `safeAreaInset` or `safeAreaPadding` insets by the given amounts within the given bounds.
    ///
    /// Scrolling content may scroll beneath the inset, and beyond it wherever it could already scroll or the inset covers system bars.
    func insettingContent(bounds: Rect, top: Float, left: Float, bottom: Float, right: Float) -> SafeArea {
        var systemBarEdges = absoluteSystemBarEdges
        // Inset edges are set from the given bounds, which need not follow the presentation root
        var rootRelativeEdges = self.rootRelativeEdges
        var topAnchor = self.topAnchor
        var bottomAnchor = self.bottomAnchor
        var (safeLeft, safeTop, safeRight, safeBottom) = safeBoundsPx
        var (scrollLeft, scrollTop, scrollRight, scrollBottom) = scrollableBoundsPx
        let tolerance = Float(0.1)
        if top > Float(0.0) {
            // When the bounds reach the safe edge, scrolling content can extend as far as it already could, or through system bars
            scrollTop = bounds.top > safeTop + tolerance ? bounds.top : min(min(bounds.top, scrollTop), systemBarEdges.contains(.top) ? presentationBoundsPx.top : safeTop)
            safeTop = max(safeTop, bounds.top) + top
            systemBarEdges.remove(.top)
            rootRelativeEdges.remove(.top)
            topAnchor = nil
        }
        if bottom > Float(0.0) {
            scrollBottom = bounds.bottom < safeBottom - tolerance ? bounds.bottom : max(max(bounds.bottom, scrollBottom), systemBarEdges.contains(.bottom) ? presentationBoundsPx.bottom : safeBottom)
            safeBottom = min(safeBottom, bounds.bottom) - bottom
            systemBarEdges.remove(.bottom)
            rootRelativeEdges.remove(.bottom)
            bottomAnchor = nil
        }
        // Horizontal edges are physical here; `absoluteSystemBarEdges` uses leading for left, as `insetting` does
        if left > Float(0.0) {
            scrollLeft = bounds.left > safeLeft + tolerance ? bounds.left : min(min(bounds.left, scrollLeft), systemBarEdges.contains(.leading) ? presentationBoundsPx.left : safeLeft)
            safeLeft = max(safeLeft, bounds.left) + left
            systemBarEdges.remove(.leading)
            rootRelativeEdges.remove(.leading)
        }
        if right > Float(0.0) {
            scrollRight = bounds.right < safeRight - tolerance ? bounds.right : max(max(bounds.right, scrollRight), systemBarEdges.contains(.trailing) ? presentationBoundsPx.right : safeRight)
            safeRight = min(safeRight, bounds.right) - right
            systemBarEdges.remove(.trailing)
            rootRelativeEdges.remove(.trailing)
        }
        return SafeArea(presentation: presentationBoundsPx, safe: Rect(top: safeTop, left: safeLeft, bottom: safeBottom, right: safeRight), absoluteSystemBars: systemBarEdges, scrollable: Rect(top: scrollTop, left: scrollLeft, bottom: scrollBottom, right: scrollRight), presentationLayout: presentationLayout, rootRelativeEdges: rootRelativeEdges, topAnchor: topAnchor, bottomAnchor: bottomAnchor)
    }

    var description: String {
        "SafeArea(presentationBoundsPx: \(presentationBoundsPx), safeBoundsPx: \(safeBoundsPx), absoluteSystemBarEdges: \(absoluteSystemBarEdges), scrollableBoundsPx: \(scrollableBoundsPx))"
    }
}

/// Where a presentation root is laid out, read when needed rather than when composed.
final class PresentationLayout: Equatable {
    /// The root's coordinates, which follow its layout from pass to pass.
    var coordinates: LayoutCoordinates?

    /// The root's bounds in the window as of the latest layout pass, or `nil` if it is not laid out.
    func boundsInWindow() -> Rect? {
        guard let coordinates, coordinates.isAttached else {
            return nil
        }
        let bounds = coordinates.boundsInWindow()
        return bounds == Rect.Zero ? nil : bounds
    }

    static func ==(lhs: PresentationLayout, rhs: PresentationLayout) -> Bool {
        return lhs === rhs
    }
}
#endif

extension View {
    public func safeAreaInset(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> any View) -> any View {
        #if SKIP
        return ModifiedContent(content: self, modifier: SafeAreaInsetModifier(edge: edge == .top ? Edge.top : Edge.bottom, alignment: Alignment(horizontal: alignment, vertical: .center), spacing: spacing, inset: ComposeBuilder.from(content)))
        #else
        return self
        #endif
    }

    public func safeAreaInset(edge: HorizontalEdge, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> any View) -> any View {
        #if SKIP
        return ModifiedContent(content: self, modifier: SafeAreaInsetModifier(edge: edge == .leading ? Edge.leading : Edge.trailing, alignment: Alignment(horizontal: .center, vertical: alignment), spacing: spacing, inset: ComposeBuilder.from(content)))
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func safeAreaInset(bridgedEdge: Int, horizontalAlignmentKey: String, verticalAlignmentKey: String, spacing: CGFloat?, bridgedContent: any View) -> any View {
        #if SKIP
        let alignment = Alignment(horizontal: HorizontalAlignment(key: horizontalAlignmentKey), vertical: VerticalAlignment(key: verticalAlignmentKey))
        return ModifiedContent(content: self, modifier: SafeAreaInsetModifier(edge: Edge(rawValue: bridgedEdge) ?? Edge.bottom, alignment: alignment, spacing: spacing, inset: ComposeBuilder.from { bridgedContent }))
        #else
        return self
        #endif
    }

    public func safeAreaPadding(_ insets: EdgeInsets) -> any View {
        #if SKIP
        return ModifiedContent(content: self, modifier: SafeAreaPaddingModifier(insets: insets))
        #else
        return self
        #endif
    }

    public func safeAreaPadding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> any View {
        let length = length ?? 16.0
        return safeAreaPadding(EdgeInsets(top: edges.contains(.top) ? length : 0.0, leading: edges.contains(.leading) ? length : 0.0, bottom: edges.contains(.bottom) ? length : 0.0, trailing: edges.contains(.trailing) ? length : 0.0))
    }

    public func safeAreaPadding(_ length: CGFloat) -> any View {
        return safeAreaPadding(.all, length)
    }

    // SKIP @bridge
    public func safeAreaPadding(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) -> any View {
        return safeAreaPadding(EdgeInsets(top: top, leading: leading, bottom: bottom, trailing: trailing))
    }

    @available(*, unavailable)
    public func safeAreaBar(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> some View) -> some View {
        return self
    }

    @available(*, unavailable)
    public func safeAreaBar(edge: HorizontalEdge, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> some View) -> some View {
        return self
    }
}

#if SKIP
/// Render content inset by the given amounts. The content is padded, and its safe area is inset so that `GeometryReader`,
/// `ignoresSafeArea` and scrolling content, which scrolls beneath the insets, see them.
@Composable private func RenderSafeAreaInset(_ renderable: Renderable, insets: EdgeInsets, context: ComposeContext, boundsPx: Rect?) {
    let density = LocalDensity.current
    let isRTL = LocalLayoutDirection.current == androidx.compose.ui.unit.LayoutDirection.Rtl
    let safeArea = EnvironmentValues.shared._safeArea
    // Without a measurement yet, assume we fill the safe area; without a safe area, our bounds are the presentation
    var contentSafeArea: SafeArea? = nil
    if let bounds = boundsPx ?? safeArea?.safeBoundsPx {
        let leftPx = with(density) { (isRTL ? insets.trailing : insets.leading).dp.toPx() }
        let rightPx = with(density) { (isRTL ? insets.leading : insets.trailing).dp.toPx() }
        let topPx = with(density) { insets.top.dp.toPx() }
        let bottomPx = with(density) { insets.bottom.dp.toPx() }
        contentSafeArea = (safeArea ?? SafeArea(presentation: bounds, safe: bounds)).insettingContent(bounds: bounds, top: topPx, left: leftPx, bottom: bottomPx, right: rightPx)
    }
    EnvironmentValues.shared.setValues {
        if let contentSafeArea {
            $0.set_safeArea(contentSafeArea)
        }
        return ComposeResult.ok
    } in: {
        PaddingLayout(content: renderable, padding: insets, context: context)
    }
}

/// Places a view along an edge, over the modified content, and insets the content's safe area by the view's measured size.
final class SafeAreaInsetModifier: RenderModifier {
    init(edge: Edge, alignment: Alignment, spacing: CGFloat?, inset: ComposeBuilder) {
        super.init()
        self.action = { renderable, context in
            let insetLength = remember { mutableStateOf(0.0) }
            let boundsPx = remember { mutableStateOf<Rect?>(nil) }
            let density = LocalDensity.current
            let length = insetLength.value + (spacing ?? 0.0)
            let insets: EdgeInsets
            let insetModifier: Modifier
            let insetAlignment: androidx.compose.ui.Alignment
            switch edge {
            case .top:
                insets = EdgeInsets(top: length)
                insetModifier = Modifier.fillMaxWidth().onSizeChanged { size in insetLength.value = Double(size.height) / Double(density.density) }
                insetAlignment = androidx.compose.ui.Alignment.TopCenter
            case .bottom:
                insets = EdgeInsets(bottom: length)
                insetModifier = Modifier.fillMaxWidth().onSizeChanged { size in insetLength.value = Double(size.height) / Double(density.density) }
                insetAlignment = androidx.compose.ui.Alignment.BottomCenter
            case .leading:
                insets = EdgeInsets(leading: length)
                insetModifier = Modifier.fillMaxHeight().onSizeChanged { size in insetLength.value = Double(size.width) / Double(density.density) }
                insetAlignment = androidx.compose.ui.Alignment.CenterStart
            case .trailing:
                insets = EdgeInsets(trailing: length)
                insetModifier = Modifier.fillMaxHeight().onSizeChanged { size in insetLength.value = Double(size.width) / Double(density.density) }
                insetAlignment = androidx.compose.ui.Alignment.CenterEnd
            }
            Box(modifier: context.modifier.onGloballyPositionedInWindow { boundsPx.value = $0 }) {
                RenderSafeAreaInset(renderable, insets: insets, context: context.content(), boundsPx: boundsPx.value)
                Box(modifier: Modifier.align(insetAlignment).then(insetModifier), contentAlignment: alignment.asComposeAlignment()) {
                    inset.Compose(context: context.content())
                }
            }
        }
    }
}

/// Insets content's safe area by fixed amounts.
final class SafeAreaPaddingModifier: RenderModifier {
    init(insets: EdgeInsets) {
        super.init()
        self.action = { renderable, context in
            let boundsPx = remember { mutableStateOf<Rect?>(nil) }
            RenderSafeAreaInset(renderable, insets: insets, context: context.content(modifier: context.modifier.onGloballyPositionedInWindow { boundsPx.value = $0 }), boundsPx: boundsPx.value)
        }
    }
}
#endif

#endif
