// Copyright 2026 Skip
import SwiftUI
import XCTest

final class PathElementTests: XCTestCase {
    func testElementsComeInTheOrderTheyWereAdded() {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: 10, y: 0))
        path.addQuadCurve(to: CGPoint(x: 20, y: 10), control: CGPoint(x: 20, y: 0))
        path.addCurve(to: CGPoint(x: 0, y: 20), control1: CGPoint(x: 20, y: 20), control2: CGPoint(x: 10, y: 20))
        path.closeSubpath()

        var elements: [Path.Element] = []
        path.forEach { elements.append($0) }
        XCTAssertEqual(elements, [
            .move(to: CGPoint(x: 0, y: 0)),
            .line(to: CGPoint(x: 10, y: 0)),
            .quadCurve(to: CGPoint(x: 20, y: 10), control: CGPoint(x: 20, y: 0)),
            .curve(to: CGPoint(x: 0, y: 20), control1: CGPoint(x: 20, y: 20), control2: CGPoint(x: 10, y: 20)),
            .closeSubpath,
        ])
    }

    @available(iOS 17.0, macOS 14.0, *)
    func testCombinedPathHasItsOutline() {
        let path = Path(CGRect(x: 0, y: 0, width: 10, height: 10)).union(Path(CGRect(x: 5, y: 5, width: 10, height: 10)))

        var moves = 0
        var points: [CGPoint] = []
        path.forEach { element in
            switch element {
            case .move(let end):
                moves += 1
                points.append(end)
            case .line(let end):
                points.append(end)
            default:
                break
            }
        }
        // One contour of eight corners, which reaches both rectangles' far corners.
        XCTAssertEqual(moves, 1)
        let corners = Set(points.map { "\(Int($0.x.rounded())),\(Int($0.y.rounded()))" })
        XCTAssertEqual(corners.count, 8)
        XCTAssertTrue(corners.contains("0,0"))
        XCTAssertTrue(corners.contains("15,15"))
    }

    #if SKIP
    /// Skip Fuse reads a path as each element's kind followed by its points, end point last.
    func testBridgedElementsListEachKindThenItsPoints() {
        var path = Path()
        path.move(to: CGPoint(x: 1, y: 2))
        path.addLine(to: CGPoint(x: 10, y: 2))
        path.addQuadCurve(to: CGPoint(x: 20, y: 10), control: CGPoint(x: 20, y: 2))
        path.addCurve(to: CGPoint(x: 1, y: 20), control1: CGPoint(x: 20, y: 20), control2: CGPoint(x: 10, y: 20))
        path.closeSubpath()

        XCTAssertEqual(path.bridgedElements, [
            0.0, 1.0, 2.0,
            1.0, 10.0, 2.0,
            2.0, 20.0, 2.0, 20.0, 10.0,
            3.0, 20.0, 20.0, 10.0, 20.0, 1.0, 20.0,
            4.0,
        ])
    }

    /// Android stores an ellipse as conics, which come as quadratic curves.
    func testEllipseComesAsQuadraticCurves() {
        let path = Path(ellipseIn: CGRect(x: 0, y: 0, width: 20, height: 10))

        var quadCurves = 0
        var cubicCurves = 0
        var closes = 0
        path.forEach { element in
            switch element {
            case .quadCurve:
                quadCurves += 1
            case .curve:
                cubicCurves += 1
            case .closeSubpath:
                closes += 1
            default:
                break
            }
        }
        XCTAssertGreaterThan(quadCurves, 0)
        XCTAssertEqual(cubicCurves, 0)
        XCTAssertEqual(closes, 1)
    }
    #endif
}
