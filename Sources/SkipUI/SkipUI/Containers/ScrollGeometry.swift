// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
import Foundation
#if SKIP
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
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

    public init(contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets, containerSize: CGSize) {
        self.contentOffset = contentOffset
        self.contentSize = contentSize
        self.contentInsets = contentInsets
        self.containerSize = containerSize
    }

    /// The content rectangle currently visible in the container.
    public var visibleRect: CGRect {
        return CGRect(origin: contentOffset, size: containerSize)
    }

    /// The container's bounds in the content's coordinate space, which move with the content offset, as on iOS.
    public var bounds: CGRect {
        return CGRect(origin: contentOffset, size: containerSize)
    }

    /// Content offset, content size, insets (top, leading, bottom, trailing), and container size.
    var bridgedValues: [Double] {
        return [contentOffset.x, contentOffset.y, contentSize.width, contentSize.height, contentInsets.top, contentInsets.leading, contentInsets.bottom, contentInsets.trailing, containerSize.width, containerSize.height]
    }
}

extension View {
    /// Calls `action` when the value that `transform` derives from a scroll view's geometry changes.
    // SKIP DECLARE: fun <T: Any> onScrollGeometryChange(for_: KClass<T>, of: (ScrollGeometry) -> T, action: (T, T) -> Unit): View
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
        return ModifiedContent(content: self, modifier: ScrollGeometryModifier(transform: { bridgedTransform($0.bridgedValues) }, action: bridgedAction))
        #else
        return self
        #endif
    }
}

#if SKIP
/// Reports a derived value of the modified scroll view's geometry when it changes.
///
/// As on iOS, the first value is recorded without calling the action.
final class ScrollGeometryModifier: RenderModifier {
    init(transform: @escaping (ScrollGeometry) -> Any, action: @escaping (Any, Any) -> Void) {
        super.init()
        self.action = { renderable, context in
            let lastValue = remember { mutableStateOf<Any?>(nil) }
            let onChange: (ScrollGeometry) -> Void = { geometry in
                let value = transform(geometry)
                if let oldValue = lastValue.value {
                    if oldValue != value {
                        lastValue.value = value
                        action(oldValue, value)
                    }
                } else {
                    lastValue.value = value
                }
            }
            EnvironmentValues.shared.setValues {
                $0.set_onScrollGeometryChange(onChange)
                return ComposeResult.ok
            } in: {
                renderable.Render(context: context)
            }
        }
    }
}
#endif
#endif
