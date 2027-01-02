// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.ScrollableState
import androidx.compose.foundation.gestures.animateScrollBy
import androidx.compose.foundation.gestures.scrollBy
import androidx.compose.foundation.interaction.DragInteraction
import androidx.compose.foundation.interaction.InteractionSource
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.grid.LazyGridState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.unit.IntSize
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch
#elseif canImport(CoreGraphics)
import struct CoreGraphics.CGFloat
import struct CoreGraphics.CGPoint
#endif

/// Where a scroll view's content is scrolled to: a view ID, an edge, or a content offset.
// SKIP @bridge
public struct ScrollPosition : Equatable {
    public internal(set) var edge: Edge?
    public internal(set) var viewID: AnyHashable?
    public var isPositionedByUser = false
    /// The content offset on each axis, nil to leave that axis where it is.
    var x: CGFloat?
    var y: CGFloat?
    var anchor: UnitPoint?

    public init(idType: Any.Type? = nil) {
    }

    public init(id: AnyHashable, anchor: UnitPoint? = nil) {
        self.viewID = id
        self.anchor = anchor
    }

    public init(idType: Any.Type? = nil, edge: Edge) {
        self.edge = edge
    }

    public init(idType: Any.Type? = nil, point: CGPoint) {
        self.x = point.x
        self.y = point.y
    }

    public init(idType: Any.Type? = nil, x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
    }

    public init(idType: Any.Type? = nil, x: CGFloat) {
        self.x = x
    }

    // `unusedp` keeps this distinct from `init(idType:x:)` in Kotlin
    public init(idType: Any.Type? = nil, y: CGFloat, unusedp: Any? = nil) {
        self.y = y
    }

    /// `bridgedEdge` is an `Edge` raw value.
    // SKIP @bridge
    public init(bridgedID: Any?, bridgedEdge: Int?, x: CGFloat?, y: CGFloat?, anchorX: CGFloat?, anchorY: CGFloat?, isPositionedByUser: Bool) {
        self.viewID = bridgedID as? AnyHashable
        self.edge = bridgedEdge == nil ? nil : Edge(rawValue: bridgedEdge!)
        self.x = x
        self.y = y
        self.anchor = anchorX == nil || anchorY == nil ? nil : UnitPoint(x: anchorX!, y: anchorY!)
        self.isPositionedByUser = isPositionedByUser
    }

    /// The content offset, when the position sets both axes.
    public var point: CGPoint? {
        return x == nil || y == nil ? nil : CGPoint(x: x!, y: y!)
    }

    // SKIP DECLARE: fun <T: Any> viewID(type: KClass<T>): T?
    public func viewID<T>(type: T.Type) -> T? where T : Hashable {
        return viewID as? T
    }

    public mutating func scrollTo(id: AnyHashable, anchor: UnitPoint? = nil) {
        self = ScrollPosition(id: id, anchor: anchor)
    }

    public mutating func scrollTo(edge: Edge) {
        self = ScrollPosition(edge: edge)
    }

    public mutating func scrollTo(point: CGPoint) {
        self = ScrollPosition(point: point)
    }

    public mutating func scrollTo(x: CGFloat, y: CGFloat) {
        self = ScrollPosition(x: x, y: y)
    }

    public mutating func scrollTo(x: CGFloat) {
        self = ScrollPosition(x: x)
    }

    public mutating func scrollTo(y: CGFloat, unusedp: Any? = nil) {
        self = ScrollPosition(y: y)
    }

    #if SKIP
    /// The content offset this position asks for along an axis, in points, with the end edge at infinity.
    func offset(isVertical: Bool) -> CGFloat? {
        switch edge {
        case .top: return isVertical ? 0.0 : nil
        case .bottom: return isVertical ? CGFloat.infinity : nil
        case .leading: return isVertical ? nil : 0.0
        case .trailing: return isVertical ? nil : CGFloat.infinity
        default: return isVertical ? y : x
        }
    }
    #endif
}

extension View {
    /// Scrolls the scroll view in this view as `position` changes, and writes back where the user scrolls it to.
    public func scrollPosition(_ position: Binding<ScrollPosition>, anchor: UnitPoint? = nil, unusedp: Any? = nil) -> any View {
        #if SKIP
        let binding = Binding(get: {
            var value = position.wrappedValue
            value.anchor = value.anchor ?? anchor
            return value
        }, set: {
            // Keep the modifier's anchor out of the app's position
            var value = $0
            if position.wrappedValue.anchor == nil && value.anchor == anchor {
                value.anchor = nil
            }
            position.wrappedValue = value
        })
        return environment(\._scrollPosition, binding, affectsEvaluate: false)
        #else
        return self
        #endif
    }

    /// Bridged position: `onUserScroll` receives the ID of the view at the anchor as the user scrolls.
    // SKIP @bridge
    public func scrollPosition(getPosition: @escaping () -> ScrollPosition, onUserScroll: @escaping (Any?) -> Void, anchorX: CGFloat?, anchorY: CGFloat?) -> any View {
        let anchor = anchorX == nil || anchorY == nil ? nil : UnitPoint(x: anchorX!, y: anchorY!)
        return scrollPosition(Binding<ScrollPosition>(get: getPosition, set: { onUserScroll($0.viewID) }), anchor: anchor)
    }

    // An `out` binding makes `scrollPosition($position)` resolve to the `ScrollPosition` overload in Kotlin
    // SKIP DECLARE: fun scrollPosition(id: Binding<out Hashable?>, anchor: UnitPoint? = null): View
    public func scrollPosition(id: Binding<(some Hashable)?>, anchor: UnitPoint? = nil) -> some View {
        #if SKIP
        return scrollPosition(Binding<ScrollPosition>(get: {
            id.wrappedValue == nil ? ScrollPosition() : ScrollPosition(id: id.wrappedValue!)
        }, set: {
            (id as! Binding<AnyHashable?>).wrappedValue = $0.viewID
        }), anchor: anchor)
        #else
        return self
        #endif
    }

    /// The bridged form of `scrollPosition(id:)` in earlier SkipFuseUI releases.
    // SKIP @bridge
    public func scrollPosition(getId: @escaping () -> AnyHashable?, setId: @escaping (AnyHashable?) -> Void) -> any View {
        return scrollPosition(Binding<ScrollPosition>(get: {
            let id = getId()
            return id == nil ? ScrollPosition() : ScrollPosition(id: id!)
        }, set: {
            setId($0.viewID)
        }))
    }
}

#if SKIP
/// A scroll container that `ScrollViewReader`, the scroll position APIs, scroll geometry and scroll phases drive and observe.
protocol ScrollDriver {
    /// The source of the drags that tell the user's scrolling from the app's.
    var interactionSource: InteractionSource { get }

    /// The geometry in points. Reading it in a snapshot observes scrolling.
    var geometry: ScrollGeometry { get }

    var isVertical: Bool { get }

    /// Pixels per point.
    var density: Float { get }

    /// Whether the content is scrolling. Reading it in a snapshot observes changes.
    var isScrollInProgress: Bool { get }

    /// The start of each laid out item along the scroll axis, in pixels, by index. Comparing them between two frames gives
    /// the exact distance scrolled, which lazy containers' estimated `geometry` doesn't.
    var itemStarts: kotlin.collections.Map<Int, Int> { get }

    /// The ID of the first view whose middle is past `anchor` in the visible region.
    func id(at anchor: UnitPoint) -> AnyHashable?

    /// Scroll to `position`, returning false when its view isn't laid out.
    // SKIP DECLARE: suspend fun scrollTo(position: ScrollPosition, animated: Boolean): Boolean
    func scrollTo(_ position: ScrollPosition, animated: Bool) -> Bool
}

extension EnvironmentValues {
    /// Clear the values a scroll container acts on, so that the scroll views inside it don't act on them too.
    func clearScrollContainerValues() {
        set_scrollPosition(nil)
        set_registerScrollTarget(nil)
        set_onScrollGeometryChange(nil)
        set_onScrollPhaseChange(nil)
        set_lazyScrollHandoff(nil)
    }
}

extension ScrollDriver {
    /// Scroll to `position` once its view is laid out, as it may arrive in the same update.
    // SKIP DECLARE: suspend fun scrollToLaidOut(position: ScrollPosition, animated: Boolean)
    func scrollToLaidOut(_ position: ScrollPosition, animated: Bool) {
        for _ in 0..<3 {
            // SKIP INSERT: withFrameNanos { _ -> }
            if scrollTo(position, animated: animated) {
                return
            }
        }
    }

    /// The velocity in points per millisecond at which the content starts to move by itself after a drag stops, or nil when
    /// the content stays where the drag left it.
    // SKIP DECLARE: suspend fun flingVelocity(): CGVector?
    func flingVelocity() -> CGVector? {
        // Compose starts a fling in the frame after the drag stops and first moves the content in the next one. Time the
        // movement by the frame clock that drives it
        // SKIP INSERT: var time = withFrameNanos { it }
        var starts = itemStarts
        for _ in 0..<2 {
            // SKIP INSERT: val nextTime = withFrameNanos { it }
            guard isScrollInProgress else {
                return nil
            }
            let nextStarts = itemStarts
            if let index = starts.keys.firstOrNull({ nextStarts.containsKey($0) }), nextStarts[index]! != starts[index]! {
                let points = Double(starts[index]! - nextStarts[index]!) / Double(density)
                let velocity = points / (Double(nextTime - time) / 1_000_000.0)
                return isVertical ? CGVector(dx: 0.0, dy: velocity) : CGVector(dx: velocity, dy: 0.0)
            }
            time = nextTime
            starts = nextStarts
        }
        return CGVector.zero
    }
}

/// The scroll offset that puts a view's `start` and `length` at `anchor` in the `viewport`, or, for a nil anchor, shows
/// all of it with the least scrolling from `current`.
private func alignedOffset(start: Float, length: Float, viewport: Float, current: Float, anchor: Double?) -> Float {
    if let anchor {
        return start - (viewport - length) * Float(anchor)
    }
    if start < current || length > viewport {
        return start
    }
    return max(current, start + length - viewport)
}

/// Connects a scroll container to `ScrollViewReader`, to the scroll `position` set on it, and to the actions that
/// `onScrollGeometryChange` and `onScrollPhaseChange` set on it, if any.
///
/// Containers read `position`, `onGeometryChange` and `onPhaseChange` before clearing the scroll container values for their content.
@Composable func ScrollDriverEffects(_ driver: ScrollDriver, position: Binding<ScrollPosition>?, onGeometryChange: ((ScrollGeometry) -> Void)?, onPhaseChange: ((ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void)?, context: ComposeContext) {
    let coroutineScope = rememberCoroutineScope()
    PreferenceValues.shared.contribute(context: context, key: ScrollToIDPreferenceKey.self, value: ScrollToIDAction(key: driver) { id, anchor in
        let isAnimated = Animation.scrollToIsAnimated
        coroutineScope.launch {
            driver.scrollToLaidOut(ScrollPosition(id: id, anchor: anchor), animated: isAnimated)
        }
    })

    if let onGeometryChange {
        // Observe the geometry in an effect, so scrolling never recomposes the container
        let action = rememberUpdatedState(onGeometryChange)
        LaunchedEffect(driver) {
            snapshotFlow { driver.geometry }.collect { geometry in
                // As on iOS, the first geometry is the laid out one
                guard geometry.containerSize.width > 0.0 && geometry.containerSize.height > 0.0 else {
                    return
                }
                action.value(geometry)
            }
        }
    }

    if let onPhaseChange {
        ScrollPhaseEffect(driver, onPhaseChange: onPhaseChange)
    }

    guard let position else {
        return
    }
    // Observe the position in effects rather than composition, so the app writing it never recomposes the container
    let currentPosition = rememberUpdatedState(position)
    let isScrolledByUser = remember { mutableStateOf(false) }
    LaunchedEffect(driver) {
        // The ID last written for the user's scrolling, which must not scroll the view when it reads back through a binding
        // that keeps only the ID, such as scrollPosition(id:)
        var userViewID: AnyHashable? = nil
        launch {
            driver.interactionSource.interactions.collect {
                guard $0 is DragInteraction.Start else {
                    return
                }
                isScrolledByUser.value = true
                // As on iOS, the user's scrolling marks the position as theirs, so that setting a position, even the
                // same one again, scrolls the view
                let current = currentPosition.value.wrappedValue
                if !current.isPositionedByUser {
                    userViewID = current.viewID
                    currentPosition.value.wrappedValue = userPosition(id: current.viewID, anchor: current.anchor)
                }
            }
        }
        // As on iOS, the user's scrolling writes the ID of the view at the anchor, and no ID when views have none
        launch {
            snapshotFlow {
                isScrolledByUser.value ? driver.id(at: currentPosition.value.wrappedValue.anchor ?? UnitPoint.topLeading) : nil
            }.collect { id in
                let current = currentPosition.value.wrappedValue
                guard let id, id != current.viewID else {
                    return
                }
                userViewID = id
                currentPosition.value.wrappedValue = userPosition(id: id, anchor: current.anchor)
            }
        }
        snapshotFlow { currentPosition.value.wrappedValue }.collectLatest { value in
            let isAnimated = Animation.isInWithAnimation
            guard !value.isPositionedByUser && (value.viewID == nil || value.viewID != userViewID) else {
                return
            }
            // A position with no ID, edge or offset has nothing to scroll to
            guard value.viewID != nil || value.edge != nil || value.x != nil || value.y != nil else {
                return
            }
            userViewID = nil
            isScrolledByUser.value = false
            driver.scrollToLaidOut(value, animated: isAnimated)
        }
    }
}

/// A position the user scrolled to, keeping the position's anchor.
private func userPosition(id: AnyHashable?, anchor: UnitPoint?) -> ScrollPosition {
    var position = ScrollPosition()
    position.viewID = id
    position.anchor = anchor
    position.isPositionedByUser = true
    return position
}

/// A `ScrollView` that scrolls its content itself, whose views with an `id` or `ForEach` identity are targets.
final class ScrollViewDriver: ScrollDriver {
    let state: ScrollState
    let isVertical: Bool
    let density: Float
    /// Laid out views by ID.
    var targets: [AnyHashable: LayoutCoordinates] = [:]
    /// The content, which moves within the viewport as it scrolls.
    var content: LayoutCoordinates?
    let viewportSize = mutableStateOf(IntSize.Zero)
    /// The content's padding at its start and end, in pixels, such as for `safeAreaInset`, which aligning a view and
    /// finding the view at an anchor leave clear.
    var insets: (start: Float, end: Float) = (start: Float(0.0), end: Float(0.0))
    /// The content's size, including its padding.
    let contentSize = mutableStateOf(IntSize.Zero)

    init(state: ScrollState, isVertical: Bool, density: Float) {
        self.state = state
        self.isVertical = isVertical
        self.density = density
    }

    var interactionSource: InteractionSource {
        return state.interactionSource
    }

    var isScrollInProgress: Bool {
        return state.isScrollInProgress
    }

    var itemStarts: kotlin.collections.Map<Int, Int> {
        // The content is a single item
        return mapOf(Pair(0, -state.value))
    }

    var geometry: ScrollGeometry {
        // As on iOS, the content's padding is reported as insets: the offset is -insets at the start, and the content and
        // container sizes leave the insets out
        let start = Double(insets.start) / Double(density)
        let end = Double(insets.end) / Double(density)
        let offset = Double(state.value) / Double(density) - start
        var size = points(contentSize.value)
        var container = points(viewportSize.value)
        if isVertical {
            size.height = max(0.0, size.height - start - end)
            container.height = max(0.0, container.height - start - end)
        } else {
            size.width = max(0.0, size.width - start - end)
            container.width = max(0.0, container.width - start - end)
        }
        let contentInsets = isVertical ? EdgeInsets(top: start, leading: 0.0, bottom: end, trailing: 0.0) : EdgeInsets(top: 0.0, leading: start, bottom: 0.0, trailing: end)
        return ScrollGeometry(contentOffset: isVertical ? CGPoint(x: 0.0, y: offset) : CGPoint(x: offset, y: 0.0), contentSize: size, contentInsets: contentInsets, containerSize: container)
    }

    func id(at anchor: UnitPoint) -> AnyHashable? {
        let visibleLength = Float(length(viewportSize.value)) - insets.start - insets.end
        let point = Float(state.value) + insets.start + visibleLength * Float(isVertical ? anchor.y : anchor.x)
        var match: AnyHashable? = nil
        var matchStart = Float.MAX_VALUE
        var detached: [AnyHashable] = []
        for (id, target) in targets {
            guard target.isAttached else {
                detached.append(id)
                continue
            }
            if let start = offset(of: target), start + Float(length(target.size)) / Float(2.0) >= point, start < matchStart {
                match = id
                matchStart = start
            }
        }
        // Release views that are no longer laid out
        for id in detached {
            targets[id] = nil
        }
        return match
    }

    // SKIP DECLARE: override suspend fun scrollTo(position: ScrollPosition, animated: Boolean): Boolean
    func scrollTo(_ position: ScrollPosition, animated: Bool) -> Bool {
        let target: Float
        if let id = position.viewID {
            guard let coordinates = targets[id], let start = offset(of: coordinates) else {
                if targets[id]?.isAttached == false {
                    targets[id] = nil
                }
                return false
            }
            // Align within the space the content's padding leaves, as iOS aligns within the safe area
            let anchor = position.anchor
            target = alignedOffset(start: start - insets.start, length: Float(length(coordinates.size)), viewport: Float(length(viewportSize.value)) - insets.start - insets.end, current: Float(state.value), anchor: anchor == nil ? nil : isVertical ? anchor!.y : anchor!.x)
        } else if let offset = position.offset(isVertical: isVertical) {
            target = Float(offset) * density
        } else {
            return true
        }
        let value = Int(min(max(target, Float(0.0)), Float(state.maxValue)))
        if animated {
            state.animateScrollTo(value)
        } else {
            state.scrollTo(value)
        }
        return true
    }

    /// The start of a laid out view along the scroll axis, in pixels from the content's start.
    private func offset(of target: LayoutCoordinates) -> Float? {
        guard let content, content.isAttached, target.isAttached else {
            return nil
        }
        let position = content.localPositionOf(target, Offset.Zero)
        return isVertical ? position.y : position.x
    }

    private func length(_ size: IntSize) -> Int {
        return isVertical ? size.height : size.width
    }

    private func points(_ size: IntSize) -> CGSize {
        return CGSize(width: Double(size.width) / Double(density), height: Double(size.height) / Double(density))
    }
}

/// A lazy list or grid, whose items are identified by their `ForEach` IDs.
///
/// Compose measures only the visible items. A list remembers the size of each item it has measured, and assumes the
/// others share the visible items' average size, as a grid assumes for all its items.
final class LazyScrollDriver: ScrollDriver {
    let list: LazyListState?
    let grid: LazyGridState?
    let items: MutableState<LazyItemCollector>
    let density: Float
    /// The space at the top and bottom of the content that bars cover, in points, which aligning a view leaves clear.
    /// It is part of the content, as a list's header and footer items are.
    let contentInsets = mutableStateOf(EdgeInsets())
    /// Extra pixels measured below a sheet for predictive back, also included in the end padding.
    let viewportOverflow: MutableState<Int> = mutableStateOf(0)
    /// Whether this is a `List`, whose container is its full size on iOS. A lazy stack or grid scrolls as a `ScrollView`,
    /// whose container leaves out its insets.
    let isList: Bool
    /// Whether section headers are sticky, so that scrolling a section's first item to the top shows its header above it
    /// rather than pinned over it.
    var hasStickyHeaders = false
    /// Sparse Fenwick trees of measured list item sizes and measured item counts, keyed by one-based index. They let
    /// geometry use the visible stride for unmeasured items and exact corrections for measured ones.
    private var measuredSizeTree: kotlin.collections.MutableMap<Int, Double> = mutableMapOf()
    private var measuredCountTree: kotlin.collections.MutableMap<Int, Int> = mutableMapOf()
    private var measuredSizes: kotlin.collections.MutableMap<Int, Int> = mutableMapOf()
    private var measuredItemsCount = 0

    init(list: LazyListState? = nil, grid: LazyGridState? = nil, items: MutableState<LazyItemCollector>, density: Float, isList: Bool = false) {
        self.list = list
        self.grid = grid
        self.items = items
        self.density = density
        self.isList = isList
    }

    var interactionSource: InteractionSource {
        return list?.interactionSource ?? grid!.interactionSource
    }

    var isScrollInProgress: Bool {
        return list?.isScrollInProgress ?? grid!.isScrollInProgress
    }

    var itemStarts: kotlin.collections.Map<Int, Int> {
        return visibleItems.associate { Pair($0.index, $0.start) }
    }

    var geometry: ScrollGeometry {
        let visible = visibleItems
        let stride = stride(of: visible)
        let spacing = list?.layoutInfo.mainAxisItemSpacing ?? grid!.layoutInfo.mainAxisItemSpacing
        let total = list?.layoutInfo.totalItemsCount ?? grid!.layoutInfo.totalItemsCount
        let firstIndex = list?.firstVisibleItemIndex ?? grid!.firstVisibleItemIndex
        let firstOffset = list?.firstVisibleItemScrollOffset ?? grid!.firstVisibleItemScrollOffset
        let viewport = list?.layoutInfo.viewportSize ?? grid!.layoutInfo.viewportSize
        let scale = Double(density)
        let extent: (offset: Double, length: Double)
        if list != nil {
            extent = measuredExtent(visible: visible, total: total, firstIndex: firstIndex, firstOffset: firstOffset, stride: stride)
        } else {
            extent = (offset: Double(firstIndex) * stride + Double(firstOffset), length: Double(total) * stride)
        }
        // As on iOS, the insets are the content padding, such as for safeAreaInset, plus a list's header and footer
        // space. The offset is -insets at the start, and the content size leaves the insets out
        let paddingStart = Double(list?.layoutInfo.beforeContentPadding ?? grid!.layoutInfo.beforeContentPadding) / scale
        let overflow = viewportOverflow.value
        let paddingEnd = Double(max(0, (list?.layoutInfo.afterContentPadding ?? grid!.layoutInfo.afterContentPadding) - overflow)) / scale
        let itemInsets = contentInsets.value
        let insets = isVertical ? EdgeInsets(top: paddingStart + itemInsets.top, leading: 0.0, bottom: paddingEnd + itemInsets.bottom, trailing: 0.0) : EdgeInsets(top: 0.0, leading: paddingStart + itemInsets.leading, bottom: 0.0, trailing: paddingEnd + itemInsets.trailing)
        // A list's header and footer items are part of the measured content, while the padding is not
        let itemInsetLength = isVertical ? itemInsets.top + itemInsets.bottom : itemInsets.leading + itemInsets.trailing
        let length = max(0.0, max(0.0, extent.length - Double(spacing)) / scale - itemInsetLength)
        let visibleSize = CGSize(width: Double(viewport.width) / scale, height: Double(max(0, viewport.height - overflow)) / scale)
        var container = visibleSize
        if !isList {
            // A lazy stack or grid scrolls as a ScrollView, whose container leaves out its insets
            container = CGSize(width: max(0.0, visibleSize.width - insets.leading - insets.trailing), height: max(0.0, visibleSize.height - insets.top - insets.bottom))
        }
        let offset = extent.offset / scale - (isVertical ? insets.top : insets.leading)
        var geometry = ScrollGeometry(contentOffset: isVertical ? CGPoint(x: 0.0, y: offset) : CGPoint(x: offset, y: 0.0), contentSize: isVertical ? CGSize(width: visibleSize.width, height: length) : CGSize(width: length, height: visibleSize.height), contentInsets: insets, containerSize: container)
        if isList {
            geometry.visibleSize = visibleSize
        }
        return geometry
    }

    /// The estimated offset and length of a list's content in pixels, corrected by measured item sizes.
    private func measuredExtent(visible: kotlin.collections.List<(index: Int, start: Int, end: Int)>, total: Int, firstIndex: Int, firstOffset: Int, stride: Double) -> (offset: Double, length: Double) {
        // A new item count can shift every index, so start over. Changes that keep the count are corrected as their rows
        // are measured again, which matches how iOS estimates lazy content. The items are rebuilt on every recomposition,
        // so they can't tell a real change from an unrelated one
        if total != measuredItemsCount {
            measuredSizeTree.clear()
            measuredCountTree.clear()
            measuredSizes.clear()
            measuredItemsCount = total
        }
        let spacing = list!.layoutInfo.mainAxisItemSpacing
        for item in visible {
            let size = item.end - item.start + spacing
            let previousSize = measuredSizes[item.index]
            if previousSize == nil || previousSize! != size {
                addMeasuredSize(index: item.index, delta: Double(size - (previousSize ?? 0)), count: total)
                if previousSize == nil {
                    addMeasuredCount(index: item.index, count: total)
                }
                measuredSizes[item.index] = size
            }
        }
        let measuredBefore = measuredSizePrefix(endIndex: firstIndex)
        let measuredCountBefore = measuredCountPrefix(endIndex: firstIndex)
        let measuredTotal = measuredSizePrefix(endIndex: total)
        let measuredCountTotal = measuredCountPrefix(endIndex: total)
        let offset = Double(firstOffset) + Double(firstIndex) * stride + measuredBefore - Double(measuredCountBefore) * stride
        let length = Double(total) * stride + measuredTotal - Double(measuredCountTotal) * stride
        return (offset: offset, length: length)
    }

    /// Adds `delta` at `index` in the sparse Fenwick tree of measured sizes, in O(log n).
    private func addMeasuredSize(index: Int, delta: Double, count: Int) {
        var position = index + 1
        while position <= count {
            measuredSizeTree[position] = (measuredSizeTree[position] ?? 0.0) + delta
            position += position & -position
        }
    }

    /// Counts `index` as measured in the sparse Fenwick tree of measured counts, in O(log n).
    private func addMeasuredCount(index: Int, count: Int) {
        var position = index + 1
        while position <= count {
            measuredCountTree[position] = (measuredCountTree[position] ?? 0) + 1
            position += position & -position
        }
    }

    /// The sum of the measured sizes before `endIndex`, in O(log n).
    private func measuredSizePrefix(endIndex: Int) -> Double {
        var position = endIndex
        var sum = 0.0
        while position > 0 {
            sum += measuredSizeTree[position] ?? 0.0
            position -= position & -position
        }
        return sum
    }

    /// The number of measured items before `endIndex`, in O(log n).
    private func measuredCountPrefix(endIndex: Int) -> Int {
        var position = endIndex
        var sum = 0
        while position > 0 {
            sum += measuredCountTree[position] ?? 0
            position -= position & -position
        }
        return sum
    }

    func id(at anchor: UnitPoint) -> AnyHashable? {
        let start = list?.layoutInfo.viewportStartOffset ?? grid!.layoutInfo.viewportStartOffset
        let length = viewportLength - viewportOverflow.value
        let point = start + Int(Double(length) * (isVertical ? anchor.y : anchor.x))
        let visible = viewportOverflow.value > 0 ? visibleItems.filter { $0.start < start + length } : visibleItems
        guard let item = visible.firstOrNull({ ($0.start + $0.end) / 2 >= point }) ?? visible.lastOrNull() else {
            return nil
        }
        return items.value.id(for: item.index)
    }

    // SKIP DECLARE: override suspend fun scrollTo(position: ScrollPosition, animated: Boolean): Boolean
    func scrollTo(_ position: ScrollPosition, animated: Bool) -> Bool {
        let viewport = viewportLength
        if let id = position.viewID {
            let anchor: Double? = position.anchor == nil ? nil : isVertical ? position.anchor!.y : position.anchor!.x
            // As on iOS, a section's first item scrolled to the top shows its sticky header above it. At any other anchor,
            // the header would take the item's place
            let landsOnHeader = hasStickyHeaders && anchor == 0.0
            guard let index = items.value.index(for: id, landsOnHeader: landsOnHeader) else {
                return false
            }
            if landsOnHeader {
                // Place by index: a pinned header reports its pinned offset rather than its own, so aligning by the measured
                // offset would barely scroll
                let insets = contentInsets.value
                scrollToItem(index, offset: -Int(Float(isVertical ? insets.top : insets.leading) * density), animated: animated)
                return true
            }
            if !visibleItems.any({ $0.index == index }) {
                // Jump to the item with an estimated size, toward the end it would show at with the least scrolling
                let firstIndex = list?.firstVisibleItemIndex ?? grid!.firstVisibleItemIndex
                let fraction = anchor ?? (index > firstIndex ? 1.0 : 0.0)
                scrollToItem(index, offset: -Int(Double(viewport - viewportOverflow.value - Int(stride(of: visibleItems))) * fraction), animated: animated)
            }
            // Align with the item's measured size, within the space the bars leave, as iOS aligns within the safe area
            if let item = visibleItems.firstOrNull({ $0.index == index }) {
                var padding = Float(0.0)
                if let list {
                    padding = Float(list.layoutInfo.beforeContentPadding + list.layoutInfo.afterContentPadding)
                }
                let insets = contentInsets.value
                let insetStart = Float(isVertical ? insets.top : insets.leading) * density
                let insetEnd = Float(isVertical ? insets.bottom : insets.trailing) * density
                let delta = alignedOffset(start: Float(item.start) - insetStart, length: Float(item.end - item.start), viewport: Float(viewport) - padding - insetStart - insetEnd, current: Float(0.0), anchor: anchor)
                let state: ScrollableState = list ?? grid!
                if animated {
                    state.animateScrollBy(delta)
                } else {
                    state.scrollBy(delta)
                }
            }
            return true
        }
        let total = list?.layoutInfo.totalItemsCount ?? grid!.layoutInfo.totalItemsCount
        let visible = visibleItems
        let stride = stride(of: visible)
        guard let offset = position.offset(isVertical: isVertical), total > 0, stride > 0.0 else {
            return true
        }
        // Scroll to the first item of the grid line holding the offset, estimating unmeasured items' sizes
        let lineCount = max(1, visible.count { $0.start == visible.first().start })
        let pixels = Double(offset) * Double(density)
        // Clamp the line before converting it, as the end edge's offset is infinite
        let line = min(max(pixels / (stride * Double(lineCount)), 0.0), Double(total))
        let index = min(Int(line) * lineCount, total - 1)
        scrollToItem(index, offset: index == total - 1 ? 0 : Int(pixels - Double(index) * stride), animated: animated)
        return true
    }

    var isVertical: Bool {
        return (list?.layoutInfo.orientation ?? grid!.layoutInfo.orientation) == Orientation.Vertical
    }

    private var viewportLength: Int {
        let size = list?.layoutInfo.viewportSize ?? grid!.layoutInfo.viewportSize
        return isVertical ? size.height : size.width
    }

    /// Each visible item's index, and its start and end along the scroll axis in pixels from the viewport's start.
    private var visibleItems: kotlin.collections.List<(index: Int, start: Int, end: Int)> {
        if let list {
            return list.layoutInfo.visibleItemsInfo.map { (index: $0.index, start: $0.offset, end: $0.offset + $0.size) }
        }
        let vertical = isVertical
        return grid!.layoutInfo.visibleItemsInfo.map {
            let start = vertical ? $0.offset.y : $0.offset.x
            return (index: $0.index, start: start, end: start + (vertical ? $0.size.height : $0.size.width))
        }
    }

    /// The average distance between the starts of consecutive items, in pixels.
    private func stride(of visible: kotlin.collections.List<(index: Int, start: Int, end: Int)>) -> Double {
        guard !visible.isEmpty() else {
            return 0.0
        }
        let spacing = list?.layoutInfo.mainAxisItemSpacing ?? grid!.layoutInfo.mainAxisItemSpacing
        return Double(visible.last().end - visible.first().start + spacing) / Double(visible.size)
    }

    // SKIP DECLARE: private suspend fun scrollToItem(index: Int, offset: Int, animated: Boolean)
    private func scrollToItem(_ index: Int, offset: Int, animated: Bool) {
        if let list {
            if animated {
                list.animateScrollToItem(index, offset)
            } else {
                list.scrollToItem(index, offset)
            }
        } else if let grid {
            if animated {
                grid.animateScrollToItem(index, offset)
            } else {
                grid.scrollToItem(index, offset)
            }
        }
    }
}
#endif
#endif
