// Copyright 2023–2026 Skip
#if !SKIP_BRIDGE
#if SKIP
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.graphics.Matrix
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.PathHitTester
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.PathSegment.Type.Move
import androidx.compose.ui.graphics.PathSegment.Type.Line
import androidx.compose.ui.graphics.PathSegment.Type.Quadratic
import androidx.compose.ui.graphics.PathSegment.Type.Cubic
import androidx.compose.ui.graphics.PathSegment.Type.Close
import androidx.compose.ui.graphics.asAndroidPath
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
#elseif canImport(CoreGraphics)
import struct CoreGraphics.CGAffineTransform
import struct CoreGraphics.CGFloat
import struct CoreGraphics.CGRect
import struct CoreGraphics.CGPoint
import struct CoreGraphics.CGSize
#endif

// SKIP @bridge
public struct Path : Shape, Equatable {
    #if SKIP
    private let path: androidx.compose.ui.graphics.Path

    public init(path: androidx.compose.ui.graphics.Path) {
        self.path = path
    }

    // SKIP @bridge
    public init() {
        self.path = androidx.compose.ui.graphics.Path()
    }

    // Custom copy constructor to copy the path
    public init(copy: MutableStruct) {
        self.init()
        path.addPath((copy as! Path).path)
    }
    #else
    public init() {
    }
    #endif

    public init(_ rect: CGRect) {
        self.init()
        addRect(rect)
    }

    public init(roundedRect rect: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous) {
        self.init()
        addRoundedRect(in: rect, cornerSize: cornerSize, style: style)
    }

    public init(roundedRect rect: CGRect, cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) {
        self.init()
        addRoundedRect(in: rect, cornerSize: CGSize(width: cornerRadius, height: cornerRadius), style: style)
    }

    public init(roundedRect rect: CGRect, cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) {
        self.init()
        addRoundedRect(in: rect, cornerRadii: cornerRadii, style: style)
    }

    public init(ellipseIn rect: CGRect) {
        self.init()
        addEllipse(in: rect)
    }

    public init(_ callback: (inout Path) -> ()) {
        self.init()
        callback(&self)
    }

    // SKIP @bridge
    public func copy() -> Path {
        #if SKIP
        return Path(copy: self)
        #else
        return self
        #endif
    }

    public func path(in rect: CGRect) -> Path {
        return self
    }

    #if SKIP
    public func asComposePath(density: Density) -> androidx.compose.ui.graphics.Path {
        let px = with(density) { 1.dp.toPx() }
        let scaledPath = androidx.compose.ui.graphics.Path()
        scaledPath.addPath(path)
        let matrix = Matrix()
        matrix.scale(px, px, Float(1.0))
        scaledPath.transform(matrix)
        return scaledPath
    }
    #else
    public typealias AnimatableData = EmptyAnimatableData
    public var animatableData: AnimatableData { get { fatalError() } set { } }
    public typealias Body = NeverView
    public var body: Body { fatalError() }
    #endif

    // SKIP @bridge
    public var isEmpty: Bool {
        #if SKIP
        return path.isEmpty
        #else
        return false
        #endif
    }

    public var boundingRect: CGRect {
        #if SKIP
        let bounds = path.getBounds()
        return CGRect(x: CGFloat(bounds.left), y: CGFloat(bounds.top), width: CGFloat(bounds.width), height: CGFloat(bounds.height))
        #else
        return .zero
        #endif
    }

    // SKIP @bridge
    public var bridgedBoundingRect: (CGFloat, CGFloat, CGFloat, CGFloat) {
        let rect = boundingRect
        return (rect.origin.x, rect.origin.y, rect.size.width, rect.size.height)
    }

    public func contains(_ p: CGPoint, eoFill: Bool = false) -> Bool {
        #if SKIP
        // Materialize closing edges, including implicit ones, so the hit tester sees
        // every contour segment. Keep the stored path and its drawing fill type intact.
        let hitPath = androidx.compose.ui.graphics.Path()
        var contourStart: Offset? = nil
        func closeContour() {
            if let start = contourStart {
                hitPath.lineTo(start.x, start.y)
                hitPath.close()
            }
        }
        let iterator = path.iterator()
        while iterator.hasNext() {
            let segment = iterator.next()
            let points = segment.points
            switch segment.type {
            case Move:
                closeContour()
                contourStart = Offset(x: points[0], y: points[1])
                hitPath.moveTo(points[0], points[1])
            case Line:
                hitPath.lineTo(points[2], points[3])
            case Quadratic:
                hitPath.quadraticBezierTo(points[2], points[3], points[4], points[5])
            case Cubic:
                hitPath.cubicTo(points[2], points[3], points[4], points[5], points[6], points[7])
            case Close:
                closeContour()
            default:
                break
            }
        }
        closeContour()
        hitPath.fillType = eoFill ? PathFillType.EvenOdd : PathFillType.NonZero
        return PathHitTester(hitPath).contains(Offset(x: Float(p.x), y: Float(p.y)))
        #else
        return boundingRect.contains(p)
        #endif
    }

    // SKIP @bridge
    public func contains(x: CGFloat, y: CGFloat, eoFill: Bool) -> Bool {
        return contains(CGPoint(x: x, y: y), eoFill: eoFill)
    }

    public enum Element : Equatable {
        case move(to: CGPoint)
        case line(to: CGPoint)
        case quadCurve(to: CGPoint, control: CGPoint)
        case curve(to: CGPoint, control1: CGPoint, control2: CGPoint)
        case closeSubpath
    }

    /// Calls `body` with each element of the path. Curves Android stores as conics come as quadratic curves.
    public func forEach(_ body: (Path.Element) -> Void) {
        #if SKIP
        let iterator = path.iterator()
        while iterator.hasNext() {
            let segment = iterator.next()
            let points = segment.points
            switch segment.type {
            case Move:
                body(.move(to: CGPoint(x: Double(points[0]), y: Double(points[1]))))
            case Line:
                body(.line(to: CGPoint(x: Double(points[2]), y: Double(points[3]))))
            case Quadratic:
                body(.quadCurve(to: CGPoint(x: Double(points[4]), y: Double(points[5])), control: CGPoint(x: Double(points[2]), y: Double(points[3]))))
            case Cubic:
                body(.curve(to: CGPoint(x: Double(points[6]), y: Double(points[7])), control1: CGPoint(x: Double(points[2]), y: Double(points[3])), control2: CGPoint(x: Double(points[4]), y: Double(points[5]))))
            case Close:
                body(.closeSubpath)
            default:
                break
            }
        }
        #endif
    }

    /// The elements of the path for the bridge, each as its kind (0 move, 1 line, 2 quadratic curve, 3 cubic curve,
    /// 4 close) followed by its points' coordinates, end point last.
    // SKIP @bridge
    public var bridgedElements: [Double] {
        var values: [Double] = []
        forEach { element in
            switch element {
            case .move(let end):
                values.append(contentsOf: [0.0, Double(end.x), Double(end.y)])
            case .line(let end):
                values.append(contentsOf: [1.0, Double(end.x), Double(end.y)])
            case .quadCurve(let end, let control):
                values.append(contentsOf: [2.0, Double(control.x), Double(control.y), Double(end.x), Double(end.y)])
            case .curve(let end, let control1, let control2):
                values.append(contentsOf: [3.0, Double(control1.x), Double(control1.y), Double(control2.x), Double(control2.y), Double(end.x), Double(end.y)])
            case .closeSubpath:
                values.append(4.0)
            }
        }
        return values
    }

    @available(*, unavailable)
    public func strokedPath(_ style: StrokeStyle) -> Path {
        return self
    }

    @available(*, unavailable)
    public func trimmedPath(from: CGFloat, to: CGFloat) -> Path {
        return self
    }

    public mutating func move(to end: CGPoint) {
        #if SKIP
        path.moveTo(Float(end.x), Float(end.y))
        #endif
    }

    // SKIP @bridge
    public mutating func move(toX: CGFloat, y: CGFloat) {
        move(to: CGPoint(x: toX, y: y))
    }

    public mutating func addLine(to end: CGPoint) {
        #if SKIP
        path.lineTo(Float(end.x), Float(end.y))
        #endif
    }

    // SKIP @bridge
    public mutating func addLine(toX: CGFloat, y: CGFloat) {
        addLine(to: CGPoint(x: toX, y: y))
    }

    public mutating func addQuadCurve(to end: CGPoint, control: CGPoint) {
        #if SKIP
        path.quadraticBezierTo(Float(control.x), Float(control.y), Float(end.x), Float(end.y))
        #endif
    }

    // SKIP @bridge
    public mutating func addQuadCurve(toX: CGFloat, y: CGFloat, controlX: CGFloat, controlY: CGFloat) {
        addQuadCurve(to: CGPoint(x: toX, y: y), control: CGPoint(x: controlX, y: controlY))
    }

    public mutating func addCurve(to end: CGPoint, control1: CGPoint, control2: CGPoint) {
        #if SKIP
        path.cubicTo(Float(control1.x), Float(control1.y), Float(control2.x), Float(control2.y), Float(end.x), Float(end.y))
        #endif
    }

    // SKIP @bridge
    public mutating func addCurve(toX: CGFloat, y: CGFloat, control1X: CGFloat, control1Y: CGFloat, control2X: CGFloat, control2Y: CGFloat) {
        addCurve(to: CGPoint(x: toX, y: y), control1: CGPoint(x: control1X, y: control1Y), control2: CGPoint(x: control2X, y: control2Y))
    }

    // SKIP @bridge
    public mutating func closeSubpath() {
        #if SKIP
        path.close()
        #endif
    }

    public mutating func addRect(_ rect: CGRect, transform: CGAffineTransform = .identity) {
        #if SKIP
        if transform.isIdentity {
            path.asAndroidPath().addRect(Float(rect.minX), Float(rect.minY), Float(rect.maxX), Float(rect.maxY), android.graphics.Path.Direction.CW)
        } else {
            path.addPath(Path(rect).applying(transform).path)
        }
        #endif
    }

    // SKIP @bridge
    public mutating func addRect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        addRect(CGRect(x: x, y: y, width: width, height: height), transform: CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty))
    }

    public mutating func addRoundedRect(in rect: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous, transform: CGAffineTransform = .identity) {
        #if SKIP
        if transform.isIdentity {
            path.asAndroidPath().addRoundRect(Float(rect.minX), Float(rect.minY), Float(rect.maxX), Float(rect.maxY), Float(cornerSize.width), Float(cornerSize.height), android.graphics.Path.Direction.CW)
        } else {
            path.addPath(Path(roundedRect: rect, cornerSize: cornerSize, style: style).applying(transform).path)
        }
        #endif
    }

    // SKIP @bridge
    public mutating func addRoundedRect(inX: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, cornerWidth: CGFloat, cornerHeight: CGFloat, bridgedCornerStyle: Int, a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        addRoundedRect(in: CGRect(x: inX, y: y, width: width, height: height), cornerSize: CGSize(width: cornerWidth, height: cornerHeight), style: RoundedCornerStyle(rawValue: bridgedCornerStyle) ?? .continuous, transform: CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty))
    }

    public mutating func addRoundedRect(in rect: CGRect, cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous, transform: CGAffineTransform = .identity) {
        #if SKIP
        if transform.isIdentity {
            path.asAndroidPath().addRoundRect(Float(rect.minX), Float(rect.minY), Float(rect.maxX), Float(rect.maxY), floatArrayOf(Float(cornerRadii.topLeading), Float(cornerRadii.topLeading), Float(cornerRadii.topTrailing), Float(cornerRadii.topTrailing), Float(cornerRadii.bottomTrailing), Float(cornerRadii.bottomTrailing), Float(cornerRadii.bottomLeading), Float(cornerRadii.bottomLeading)), android.graphics.Path.Direction.CW)
        } else {
            path.addPath(Path(roundedRect: rect, cornerRadii: cornerRadii, style: style).applying(transform).path)
        }
        #endif
    }

    // SKIP @bridge
    public mutating func addRoundedRect(inX: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, topLeading: CGFloat, bottomLeading: CGFloat, bottomTrailing: CGFloat, topTrailing: CGFloat, bridgedCornerStyle: Int, a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        addRoundedRect(in: CGRect(x: inX, y: y, width: width, height: height), cornerRadii: RectangleCornerRadii(topLeading: topLeading, bottomLeading: bottomLeading, bottomTrailing: bottomTrailing, topTrailing: topTrailing), style: RoundedCornerStyle(rawValue: bridgedCornerStyle) ?? .continuous, transform: CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty))
    }

    public mutating func addEllipse(in rect: CGRect, transform: CGAffineTransform = .identity) {
        #if SKIP
        if transform.isIdentity {
            path.asAndroidPath().addOval(Float(rect.minX), Float(rect.minY), Float(rect.maxX), Float(rect.maxY), android.graphics.Path.Direction.CW)
        } else {
            path.addPath(Path(ellipseIn: rect).applying(transform).path)
        }
        #endif
    }

    // SKIP @bridge
    public mutating func addEllipse(inX: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        addEllipse(in: CGRect(x: inX, y: y, width: width, height: height), transform: CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty))
    }

    public mutating func addRects(_ rects: [CGRect], transform: CGAffineTransform = .identity) {
        rects.forEach { addRect($0, transform: transform) }
    }

    public mutating func addLines(_ lines: [CGPoint]) {
        if let first = lines.first {
            move(to: first)
        }
        for i in 1..<lines.count {
            addLine(to: lines[i])
        }
    }

    public mutating func addRelativeArc(center: CGPoint, radius: CGFloat, startAngle: Angle, delta: Angle, transform: CGAffineTransform = .identity) {
        #if SKIP
        if transform.isIdentity {
            path.arcTo(Rect(Float(center.x - radius), Float(center.y - radius), Float(center.x + radius), Float(center.y + radius)), Float(startAngle.degrees), Float(delta.degrees), forceMoveTo = false)
        } else {
            var arcPath = Path()
            arcPath.addRelativeArc(center: center, radius: radius, startAngle: startAngle, delta: delta)
            path.addPath(arcPath.applying(transform).path)
        }
        #endif
    }

    // SKIP @bridge
    public mutating func addRelativeArc(centerX: CGFloat, y: CGFloat, radius: CGFloat, startAngle: Double, delta: Double, a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        addRelativeArc(center: CGPoint(x: centerX, y: y), radius: radius, startAngle: .radians(startAngle), delta: .radians(delta), transform: CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty))
    }

    public mutating func addArc(center: CGPoint, radius: CGFloat, startAngle: Angle, endAngle: Angle, clockwise: Bool, transform: CGAffineTransform = .identity) {
        // SwiftUI uses a flipped coordinate system (y-down), so:
        // clockwise: false → positive sweep (clockwise on screen)
        // clockwise: true  → negative sweep (counter-clockwise on screen)
        var deltar = endAngle.radians - startAngle.radians
        let twoPi = 2.0 * Double.pi
        if clockwise {
            // Need a negative delta
            if deltar > 0 { deltar -= twoPi }
            if deltar == 0.0 { deltar = -twoPi }
        } else {
            // Need a positive delta
            if deltar < 0 { deltar += twoPi }
            if deltar == 0.0 { deltar = twoPi }
        }
        addRelativeArc(center: center, radius: radius, startAngle: startAngle, delta: Angle(radians: deltar), transform: transform)
    }

    // SKIP @bridge
    public mutating func addArc(centerX: CGFloat, y: CGFloat, radius: CGFloat, startAngle: Double, endAngle: Double, clockwise: Bool, a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        addArc(center: CGPoint(x: centerX, y: y), radius: radius, startAngle: .radians(startAngle), endAngle: .radians(endAngle), clockwise: clockwise, transform: CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty))
    }

    @available(*, unavailable)
    public mutating func addArc(tangent1End: CGPoint, tangent2End: CGPoint, radius: CGFloat, transform: CGAffineTransform = .identity) {
    }

    public mutating func addPath(_ other: Path, transform: CGAffineTransform = .identity) {
        #if SKIP
        path.addPath(other.applying(transform).path)
        #endif
    }

    // SKIP @bridge
    public mutating func addPath(_ other: Path, a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        addPath(other, transform: CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty))
    }

    @available(*, unavailable)
    public var currentPoint: CGPoint? {
        return nil
    }

    @available(*, unavailable)
    public func normalized(eoFill: Bool = true) -> Path {
        return self
    }

    // SKIP @bridge
    public func intersection(_ other: Path, eoFill: Bool = false) -> Path {
        #if SKIP
        return Path(path: androidx.compose.ui.graphics.Path.combine(PathOperation.Intersect, path, other.path))
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func union(_ other: Path, eoFill: Bool = false) -> Path {
        #if SKIP
        return Path(path: androidx.compose.ui.graphics.Path.combine(PathOperation.Union, path, other.path))
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func subtracting(_ other: Path, eoFill: Bool = false) -> Path {
        #if SKIP
        return Path(path: androidx.compose.ui.graphics.Path.combine(PathOperation.Difference, path, other.path))
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func symmetricDifference(_ other: Path, eoFill: Bool = false) -> Path {
        #if SKIP
        return Path(path: androidx.compose.ui.graphics.Path.combine(PathOperation.Xor, path, other.path))
        #else
        return self
        #endif
    }

    @available(*, unavailable)
    public func lineIntersection(_ other: Path, eoFill: Bool = false) -> Path {
        return self
    }

    @available(*, unavailable)
    public func lineSubtraction(_ other: Path, eoFill: Bool = false) -> Path {
        return self
    }

    public func applying(_ transform: CGAffineTransform) -> Path {
        guard !transform.isIdentity else {
            return self
        }
        #if SKIP
        let transformedPath = androidx.compose.ui.graphics.Path()
        transformedPath.addPath(path)
        transformedPath.transform(transform.asMatrix())
        return Path(path: transformedPath)
        #else
        return self
        #endif
    }

    // SKIP @bridge
    public func applying(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) -> Path {
        return applying(CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty))
    }

    // SKIP @bridge
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> Path {
        #if SKIP
        let translatedPath = androidx.compose.ui.graphics.Path()
        translatedPath.addPath(path, Offset(Float(dx), Float(dy)))
        return Path(path: translatedPath)
        #else
        return self
        #endif
    }
}

#if SKIP
extension CGAffineTransform {
    func asMatrix() -> Matrix {
        return Matrix(floatArrayOf(
            Float(a), Float(b), Float(0.0), Float(0.0),
            Float(c), Float(d), Float(0.0), Float(0.0),
            Float(0.0), Float(0.0), Float(1.0), Float(0.0),
            Float(tx), Float(ty), Float(0.0), Float(1.0)
        ))
    }
}
#endif

#if false

// TODO: Process for use in SkipUI

import struct CoreGraphics.CGAffineTransform
import class CoreGraphics.CGPath
import class CoreGraphics.CGMutablePath

/// The outline of a 2D shape.
@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
extension Path : LosslessStringConvertible, @unchecked Sendable {
    public init(_ path: CGPath) { fatalError() }
    public init(_ path: CGMutablePath) { fatalError() }
    public init?(_ string: String) { fatalError() }
    public var description: String { get { fatalError() } }
    public var cgPath: CGPath { get { fatalError() } }
}

#endif
#endif
