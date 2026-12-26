import SwiftUI

struct GenreKnot {
    let point: CGPoint
    let softness: CGFloat

    init(_ x: CGFloat, _ y: CGFloat, _ softness: CGFloat = 1) {
        point = CGPoint(x: x, y: y)
        self.softness = softness
    }
}

enum GenreOutline {
    static func blob(_ knots: [GenreKnot]) -> Path {
        var path = Path()
        for index in knots.indices {
            let knot = knots[index]
            let before = knots[(index + knots.count - 1) % knots.count].point
            let after = knots[(index + 1) % knots.count].point
            let start = between(knot.point, before, knot.softness / 2)
            let end = between(knot.point, after, knot.softness / 2)
            if index == 0 { path.move(to: start) } else { path.addLine(to: start) }
            path.addQuadCurve(to: end, control: knot.point)
        }
        path.closeSubpath()
        return path
    }

    static func ribbon(_ points: [(CGFloat, CGFloat)], width: CGFloat) -> Path {
        let points = points.map { CGPoint(x: $0.0, y: $0.1) }
        var path = Path()
        path.move(to: points[0])
        for index in points.indices.dropFirst().dropLast() {
            let isLast = index == points.count - 2
            path.addQuadCurve(to: isLast ? points[index + 1] : between(points[index], points[index + 1], 0.5), control: points[index])
        }
        if points.count == 2 { path.addLine(to: points[1]) }
        return path.strokedPath(StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    static func arc(_ x: CGFloat, _ y: CGFloat, radius: CGFloat, from start: Double, to end: Double, width: CGFloat) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: x, y: y), radius: radius, startAngle: .degrees(start), endAngle: .degrees(end), clockwise: false)
        return path.strokedPath(StrokeStyle(lineWidth: width, lineCap: .round))
    }

    static func oval(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, tilt: Double = 0) -> Path {
        Path(ellipseIn: CGRect(x: -width, y: -height, width: width * 2, height: height * 2))
            .applying(CGAffineTransform(translationX: x, y: y).rotated(by: tilt * .pi / 180))
    }

    static func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Path {
        oval(x, y, radius, radius)
    }

    static func pill(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, tilt: Double = 0) -> Path {
        Path(roundedRect: CGRect(x: -width / 2, y: -height / 2, width: width, height: height), cornerRadius: min(width, height) / 2)
            .applying(CGAffineTransform(translationX: x, y: y).rotated(by: tilt * .pi / 180))
    }

    static func star(_ x: CGFloat, _ y: CGFloat, tips: Int, outer: CGFloat, inner: CGFloat, softness: CGFloat, waist: CGFloat = 1) -> Path {
        blob((0..<tips * 2).map { step in
            let angle = Double(step) * .pi / Double(tips) - .pi / 2
            let radius = step.isMultiple(of: 2) ? outer : inner
            return GenreKnot(x + radius * cos(angle), y + radius * sin(angle), step.isMultiple(of: 2) ? softness : waist)
        })
    }

    static func spiral(_ x: CGFloat, _ y: CGFloat, turns: Double, radius: CGFloat, width: CGFloat) -> Path {
        let steps = Int(turns * 28)
        func side(_ sign: CGFloat) -> [CGPoint] {
            (0...steps).map { step in
                let progress = CGFloat(step) / CGFloat(steps)
                let angle = Double(progress) * turns * 2 * .pi
                let reach = radius * (0.08 + 0.92 * progress) + sign * width * (0.25 + 0.75 * progress) / 2
                return CGPoint(x: x + reach * cos(angle), y: y + reach * sin(angle))
            }
        }
        var path = Path()
        path.addLines(side(1) + side(-1).reversed())
        path.closeSubpath()
        return path.union(path.strokedPath(StrokeStyle(lineWidth: 3, lineJoin: .round)))
    }

    static func union(_ paths: [Path]) -> Path {
        paths.reduce(Path()) { $0.union($1) }
    }

    private static func between(_ start: CGPoint, _ end: CGPoint, _ share: CGFloat) -> CGPoint {
        CGPoint(x: start.x + (end.x - start.x) * share, y: start.y + (end.y - start.y) * share)
    }
}
