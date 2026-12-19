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
}
