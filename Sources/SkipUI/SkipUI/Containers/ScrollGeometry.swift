// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
#elseif canImport(CoreGraphics)
import struct CoreGraphics.CGFloat
import struct CoreGraphics.CGPoint
import struct CoreGraphics.CGRect
import struct CoreGraphics.CGSize
#endif

/// The geometry of a scroll view's content and container, in points.
public struct ScrollGeometry : Equatable {
    public var contentOffset: CGPoint
    public var contentSize: CGSize
    public var contentInsets: EdgeInsets
    public var containerSize: CGSize
    /// The scroll view's full size when its container already includes the insets, as a `List`'s does on iOS.
    var visibleSize: CGSize?

    public init(contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets, containerSize: CGSize) {
        self.contentOffset = contentOffset
        self.contentSize = contentSize
        self.contentInsets = contentInsets
        self.containerSize = containerSize
    }

    /// The visible region of the content, which is the scroll view's full size, including the space beneath the insets.
    /// As on iOS, a `ScrollView`'s container leaves out its insets, while a `List`'s is its full size.
    public var visibleRect: CGRect {
        let size = visibleSize ?? CGSize(width: containerSize.width + contentInsets.leading + contentInsets.trailing, height: containerSize.height + contentInsets.top + contentInsets.bottom)
        return CGRect(origin: contentOffset, size: size)
    }

    /// The container at the content offset, as on iOS.
    public var bounds: CGRect {
        return CGRect(origin: contentOffset, size: containerSize)
    }

    /// Content offset, content size, insets (top, leading, bottom, trailing), container size, and visible size.
    var bridgedValues: [Double] {
        let visible = visibleRect.size
        return [contentOffset.x, contentOffset.y, contentSize.width, contentSize.height, contentInsets.top, contentInsets.leading, contentInsets.bottom, contentInsets.trailing, containerSize.width, containerSize.height, visible.width, visible.height]
    }
}

extension View {
    /// Calls `action` when the value that `transform` derives from a scroll view's geometry changes.
    // A nullable T lets an optional transform deliver nil as a value
    // SKIP DECLARE: fun <T> onScrollGeometryChange(for_: KClass<*>, of: (ScrollGeometry) -> T, action: (T, T) -> Unit): View
    public func onScrollGeometryChange<T>(for type: T.Type, of transform: @escaping (ScrollGeometry) -> T, action: @escaping (_ oldValue: T, _ newValue: T) -> Void) -> any View where T : Equatable {
        #if SKIP
        return ModifiedContent(content: self, modifier: ScrollGeometryModifier(transform: { transform($0) }, action: { action($0 as! T, $1 as! T) }))
        #else
        return self
        #endif
    }

    /// Bridged geometry change; `bridgedTransform` receives `ScrollGeometry.bridgedValues` and returns a comparable value.
    // SKIP @bridge
    public func onScrollGeometryChange(bridgedTransform: @escaping ([Double]) -> Any, bridgedAction: @escaping (Any, Any) -> Void) -> any View {
        #if SKIP
        return ModifiedContent(content: self, modifier: ScrollGeometryModifier(transform: { bridgedTransform($0.bridgedValues) }, action: { bridgedAction($0!, $1!) }))
        #else
        return self
        #endif
    }
}

#if SKIP
/// The last value a geometry transform returned, which may be nil.
final class ScrollGeometryValue {
    var value: Any?
    var hasValue = false
}

/// Reports a derived value of the modified scroll view's geometry when it changes.
///
/// As on iOS, the first value is recorded without calling the action. A transform may return nil, which is a value like
/// any other.
final class ScrollGeometryModifier: RenderModifier {
    init(transform: @escaping (ScrollGeometry) -> Any?, action: @escaping (Any?, Any?) -> Void) {
        super.init()
        self.action = { renderable, context in
            let lastValue = remember { ScrollGeometryValue() }
            let onChange: (ScrollGeometry) -> Void = { geometry in
                let value = transform(geometry)
                if lastValue.hasValue {
                    let oldValue = lastValue.value
                    if oldValue != value {
                        lastValue.value = value
                        action(oldValue, value)
                    }
                } else {
                    lastValue.value = value
                    lastValue.hasValue = true
                }
            }
            // As on iOS, every onScrollGeometryChange on a scroll view is called, so call any set further out too
            let outerAction = EnvironmentValues.shared._onScrollGeometryChange
            let action: (ScrollGeometry) -> Void = outerAction == nil ? onChange : { geometry in
                outerAction!(geometry)
                onChange(geometry)
            }
            EnvironmentValues.shared.setValues {
                $0.set_onScrollGeometryChange(action)
                return ComposeResult.ok
            } in: {
                renderable.Render(context: context)
            }
        }
    }
}
#endif
#endif
