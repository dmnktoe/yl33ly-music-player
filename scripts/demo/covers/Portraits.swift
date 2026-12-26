import CoreGraphics
import simd

private typealias Point = SIMD3<Double>

private func ellipsoid(_ point: Point, _ center: Point, _ radii: Point) -> Double {
    let offset = point - center
    let near = simd_length(offset / radii)
    return near * (near - 1) / max(simd_length(offset / (radii * radii)), 1e-6)
}

private func capsule(_ point: Point, _ start: Point, _ end: Point, _ radius: Double) -> Double {
    let offset = point - start, axis = end - start
    return simd_length(offset - axis * min(max(simd_dot(offset, axis) / simd_dot(axis, axis), 0), 1)) - radius
}

private func drum(_ point: Point, _ center: Point, _ radius: Double, _ height: Double, round: Double) -> Double {
    let offset = point - center
    let across = hypot(offset.x, offset.z) - radius + round, up = abs(offset.y) - height + round
    return min(max(across, up), 0) + hypot(max(across, 0), max(up, 0)) - round
}

private func join(_ first: Double, _ second: Double, _ softness: Double) -> Double {
    let share = max(softness - abs(first - second), 0) / softness
    return min(first, second) - share * share * softness * 0.25
}

private func carve(_ first: Double, _ second: Double, _ softness: Double) -> Double { -join(-first, second, softness) }

struct Sitter {
    enum Hair { case bald, crop, bob, long, afro, curls, bun, brim, beanie }

    var hair: Hair
    var turn: Double
    var place = SIMD2<Double>(0, 0)
    var scale = 1.0
    var skin = 0.6
    var coat = 0.12
    var beanie = 0.3
    var hasGlasses = false
    var hasHood = false
}

struct Portrait {
    enum Finish { case dots(Double), lines(Double), grain }

    var sitters: [Sitter]
    var dark: Int
    var light: Int
    var backdrop: Double
    var finish: Finish
    var sun = SIMD3<Double>(-0.85, 0.45, 0.4)
    var frame = 3.5
    var middle = SIMD2<Double>(0, -0.25)

    func draw(on canvas: Canvas) {
        let size = 600
        var tones = [Double](repeating: 0, count: size * size)
        tones.withUnsafeMutableBufferPointer { buffer in
            nonisolated(unsafe) let target = buffer.baseAddress!
            DispatchQueue.concurrentPerform(iterations: size) { row in
                for column in 0..<size {
                    target[row * size + column] = photo((Double(column) + 0.5) / Double(size), (Double(row) + 0.5) / Double(size))
                }
            }
        }
        let photo = tones
        func tone(_ x: Double, _ y: Double) -> Double {
            let across = min(max(x * Double(size) - 0.5, 0), Double(size) - 1.001), up = min(max(y * Double(size) - 0.5, 0), Double(size) - 1.001)
            let column = Int(across), row = Int(up), right = across - Double(column), top = up - Double(row)
            let low = photo[row * size + column] * (1 - right) + photo[row * size + column + 1] * right
            let high = photo[(row + 1) * size + column] * (1 - right) + photo[(row + 1) * size + column + 1] * right
            return low * (1 - top) + high * top
        }
        let shadow = rgb(dark), paper = rgb(light), finish = finish
        canvas.shade { x, y in
            switch finish {
            case .dots(let cells):
                return blend(paper, shadow, halftone(x, y, cells: cells, angle: 45, tone))
            case .lines(let count):
                let wave = abs((y * count).truncatingRemainder(dividingBy: 1) - 0.5) * 2
                let level = 1 - tone(x, y)
                return blend(paper, shadow, step(-0.12, 0.12, level * 1.08 - wave))
            case .grain:
                return blend(shadow, paper, tone(x, y) + (hash(Int(x * 900), Int(y * 900), 5) - 0.5) * 0.17)
            }
        }
    }

    private func photo(_ x: Double, _ y: Double) -> Double {
        let origin = Point((x - 0.5) * frame + middle.x, (y - 0.5) * frame + middle.y, 6)
        var depth = 0.0
        for _ in 0..<110 {
            let (distance, _) = scene(origin - Point(0, 0, depth))
            if distance < 0.002 { break }
            depth += distance * 0.8
            if depth > 9 {
                let falloff = 1 - 0.35 * hypot(x - 0.35, y - 0.65)
                return backdrop * falloff + (clouds(x * 3, y * 3, 9) - 0.5) * 0.1
            }
        }
        let point = origin - Point(0, 0, depth)
        let nudge = 0.004
        let normal = simd_normalize(Point(
            scene(point + Point(nudge, 0, 0)).0 - scene(point - Point(nudge, 0, 0)).0,
            scene(point + Point(0, nudge, 0)).0 - scene(point - Point(0, nudge, 0)).0,
            scene(point + Point(0, 0, nudge)).0 - scene(point - Point(0, 0, nudge)).0
        ))
        let light = simd_normalize(sun)
        var lit = 1.0, travelled = 0.05
        for _ in 0..<40 {
            let near = scene(point + normal * 0.02 + light * travelled).0
            lit = min(lit, 9 * near / travelled)
            if lit < 0.01 || travelled > 4 { break }
            travelled += max(near, 0.03)
        }
        let albedo = scene(point).1
        let key = max(simd_dot(normal, light), 0) * max(lit, 0)
        let rim = pow(1 - max(normal.z, 0), 3) * max(normal.x, 0)
        let gloss = pow(max(simd_dot(normal, simd_normalize(light + Point(0, 0, 1))), 0), 28) * max(lit, 0)
        return pow(albedo * (key * 1.35 + 0.09 + rim * 0.5) + gloss * 0.13, 0.8)
    }

    private func scene(_ point: Point) -> (Double, Double) {
        var best = (100.0, 0.0)
        for sitter in sitters {
            let local = (point - Point(sitter.place.x, sitter.place.y, sitter.scale < 1 ? -1.4 : 0)) / sitter.scale
            let near = sitter.surface(local)
            if near.0 * sitter.scale < best.0 { best = (near.0 * sitter.scale, near.1) }
        }
        return best
    }
}

private extension Sitter {
    func surface(_ body: Point) -> (Double, Double) {
        let angle = turn * .pi / 180
        let point = Point(body.x * cos(angle) - body.z * sin(angle), body.y, body.x * sin(angle) + body.z * cos(angle))
        let mirrored = Point(abs(point.x), point.y, point.z)

        var coatShape = capsule(Point(abs(body.x), body.y, body.z), Point(0, -1.72, -0.2), Point(1.5, -2.12, -0.25), 0.5)
        coatShape = join(coatShape, ellipsoid(body, Point(0, -2.7, -0.1), Point(1.9, 1.15, 0.75)), 0.4)
        if hasHood {
            let hood = carve(ellipsoid(body, Point(0, -1.12, -0.32), Point(0.92, 0.46, 0.7)), ellipsoid(body, Point(0, -0.72, 0.1), Point(0.6, 0.62, 0.72)), 0.1)
            coatShape = join(coatShape, hood, 0.2)
        } else {
            coatShape = min(coatShape, drum(body, Point(0, -1.28, -0.14), 0.44, 0.1, round: 0.06))
        }
        coatShape += 0.02 * sin(body.x * 5 + body.y * 9 + sin(body.y * 4) * 2)

        var face = ellipsoid(point, Point(0, 0.18, -0.08), Point(0.68, 0.82, 0.8))
        face = join(face, ellipsoid(point, Point(0, -0.42, 0.18), Point(0.44, 0.48, 0.5)), 0.32)
        face = join(face, ellipsoid(mirrored, Point(0.34, -0.12, 0.44), Point(0.2, 0.16, 0.2)), 0.2)
        face = carve(face, ellipsoid(mirrored, Point(0.27, 0.1, 0.84), Point(0.19, 0.12, 0.2)), 0.12)
        face = join(face, ellipsoid(mirrored, Point(0.26, 0.08, 0.56), Point(0.13, 0.1, 0.12)), 0.03)
        face = join(face, capsule(point, Point(0, 0.14, 0.7), Point(0, -0.16, 0.86), 0.075), 0.12)
        face = join(face, ellipsoid(mirrored, Point(0.07, -0.19, 0.78), Point(0.08, 0.055, 0.09)), 0.06)
        face = join(face, ellipsoid(point, Point(0, -0.4, 0.64), Point(0.19, 0.045, 0.1)), 0.04)
        face = join(face, ellipsoid(point, Point(0, -0.49, 0.63), Point(0.16, 0.055, 0.1)), 0.04)
        face = join(face, ellipsoid(point, Point(0, -0.72, 0.52), Point(0.18, 0.14, 0.14)), 0.14)
        face = join(face, ellipsoid(mirrored, Point(0.68, 0, -0.08), Point(0.07, 0.19, 0.13)), 0.05)
        face = join(face, capsule(point, Point(0, -0.5, -0.18), Point(0, -1.6, -0.2), 0.31), 0.14)

        var parts = [(face, skin), (coatShape, coat)]
        let locks = hairShape(point)
        if locks.0 < 50 { parts.append(locks) }
        if hasGlasses {
            var frame = drum(Point(mirrored.x, mirrored.z - 0.76, mirrored.y - 0.08), Point(0.27, 0, 0), 0.23, 0.035, round: 0.03)
            frame = min(frame, capsule(point, Point(-0.1, 0.12, 0.78), Point(0.1, 0.12, 0.78), 0.03))
            frame = min(frame, capsule(mirrored, Point(0.48, 0.12, 0.72), Point(0.72, 0.08, -0.05), 0.03))
            parts.append((frame, 0.02))
        }
        return parts.min { $0.0 < $1.0 }!
    }

    private func hairShape(_ point: Point) -> (Double, Double) {
        let texture = 0.012 * sin(point.x * 34 + sin(point.y * 9) * 2) * sin(point.y * 13 + point.z * 21)
        let cap = carve(ellipsoid(point, Point(0, 0.27, -0.14), Point(0.77, 0.85, 0.86)), ellipsoid(point, Point(0, -0.28, 0.78), Point(0.66, 0.85, 0.72)), 0.06)
        switch hair {
        case .bald:
            return (100, 0)
        case .crop:
            return (cap + texture, 0.07)
        case .bob:
            let sides = carve(ellipsoid(point, Point(0, -0.02, -0.2), Point(0.9, 1.02, 0.84)), ellipsoid(point, Point(0, -0.34, 0.75), Point(0.56, 0.92, 0.95)), 0.05)
            return (max(join(cap, sides, 0.1), -point.y - 0.72) + texture, 0.08)
        case .long:
            let fall = carve(ellipsoid(point, Point(0, -0.62, -0.32), Point(0.92, 1.72, 0.7)), ellipsoid(point, Point(0, -0.36, 0.75), Point(0.54, 0.98, 0.98)), 0.05)
            return (join(cap, fall, 0.14) + texture, 0.1)
        case .afro:
            let cloud = carve(ellipsoid(point, Point(0, 0.5, -0.24), Point(1.22, 1.12, 1.05)), ellipsoid(point, Point(0, -0.3, 0.85), Point(0.62, 0.88, 0.95)), 0.08)
            return (cloud + 0.03 * sin(point.x * 23) * sin(point.y * 21) * sin(point.z * 22), 0.07)
        case .curls:
            var curls = cap
            for index in 0..<16 {
                let turn = Double(index) * 2.4, lift = 0.35 + 0.72 * Double(index) / 15
                let reach = 0.82 * sqrt(max(1 - pow(lift - 0.25, 2), 0.05))
                curls = join(curls, simd_length(point - Point(cos(turn) * reach, lift, sin(turn) * reach - 0.12)) - 0.24, 0.07)
            }
            return (curls + texture, 0.1)
        case .bun:
            return (join(cap, simd_length(point - Point(0, 1.22, -0.3)) - 0.34, 0.08) + texture, 0.07)
        case .brim:
            let crown = drum(point, Point(0, 0.86, -0.08), 0.72, 0.34, round: 0.16)
            let brim = drum(point, Point(0, 0.55 , -0.05), 1.22, 0.035, round: 0.03)
            return (join(crown, brim, 0.08), 0.22)
        case .beanie:
            let tilted = Point(point.x, point.y - 0.16 * point.z, point.z)
            let knit = max(ellipsoid(tilted, Point(0, 0.44, -0.12), Point(0.8, 0.86, 0.9)), 0.42 - tilted.y)
            let cuff = drum(tilted, Point(0, 0.5, -0.1), 0.86, 0.15, round: 0.1)
            return (join(knit, cuff, 0.04) + 0.008 * sin(atan2(point.z, point.x) * 70), beanie)
        }
    }
}

let portraits: [String: Portrait] = [
    "marlow": Portrait(
        sitters: [Sitter(hair: .bob, turn: -40, skin: 0.8, coat: 0.05)],
        dark: 0x3A0713, light: 0xFF9B86, backdrop: 0.42, finish: .dots(120), frame: 2.7, middle: [-0.25, 0]
    ),
    "coral": Portrait(
        sitters: [
            Sitter(hair: .curls, turn: -30, place: [-0.62, 0], skin: 0.5, coat: 0.5),
            Sitter(hair: .crop, turn: 42, place: [0.95, 0.12], scale: 0.97, skin: 0.68, hasGlasses: true),
        ],
        dark: 0x1B1E8C, light: 0xF3EFE6, backdrop: 0.86, finish: .dots(82), frame: 4.1
    ),
    "ines": Portrait(
        sitters: [Sitter(hair: .long, turn: 64, skin: 0.78, coat: 0.3)],
        dark: 0x16241C, light: 0xE9E3CF, backdrop: 0.78, finish: .dots(130), sun: [0.8, 0.5, 0.35], frame: 3.1, middle: [0.2, -0.1]
    ),
    "orchard": Portrait(
        sitters: [Sitter(hair: .crop, turn: 88, skin: 0.62, coat: 0.05)],
        dark: 0x06070B, light: 0xB9D2E4, backdrop: 0.02, finish: .grain, sun: [0.95, 0.35, -0.3], frame: 3
    ),
    "tides": Portrait(
        sitters: [
            Sitter(hair: .bun, turn: -20, place: [-0.72, -0.35], skin: 0.66), Sitter(hair: .crop, turn: 24, place: [0.85, -0.3], skin: 0.5, coat: 0.45),
            Sitter(hair: .beanie, turn: -8, place: [-1.5, 0.42], scale: 0.86, skin: 0.72, coat: 0.3),
            Sitter(hair: .long, turn: 14, place: [0.15, 0.62], scale: 0.86, skin: 0.7, coat: 0.2),
        ],
        dark: 0x141414, light: 0xE9E6DF, backdrop: 0.9, finish: .dots(110), frame: 4.5
    ),
    "juno": Portrait(
        sitters: [Sitter(hair: .afro, turn: -54, skin: 0.42, coat: 0.6)],
        dark: 0x2B0A10, light: 0xF2B544, backdrop: 0.8, finish: .dots(100), frame: 3.3, middle: [-0.1, 0.1]
    ),
    "harbour": Portrait(
        sitters: [Sitter(hair: .beanie, turn: 100, skin: 0.5, coat: 0.05, beanie: 0.12, hasHood: true)],
        dark: 0x1F3A4A, light: 0xDCE6E6, backdrop: 0.86, finish: .lines(96), sun: [0.9, 0.35, 0.1], frame: 3.7, middle: [0.35, 0.1]
    ),
    "otto": Portrait(
        sitters: [
            Sitter(hair: .brim, turn: -24, place: [0, -0.25], skin: 0.68), Sitter(hair: .bald, turn: 40, place: [-1.4, 0.35], scale: 0.84, skin: 0.62, hasGlasses: true),
            Sitter(hair: .crop, turn: -46, place: [1.45, 0.35], scale: 0.84, skin: 0.45, coat: 0.4),
        ],
        dark: 0x101820, light: 0xE4B23A, backdrop: 0.88, finish: .dots(96), frame: 4.4
    ),
    "motel": Portrait(
        sitters: [
            Sitter(hair: .bob, turn: 24, place: [-0.55, -0.1], skin: 0.76, coat: 0.7, hasGlasses: true),
            Sitter(hair: .crop, turn: -58, place: [1.1, 0.3], scale: 0.92, skin: 0.7, coat: 0.2),
        ],
        dark: 0xC5281C, light: 0xF6EBDD, backdrop: 0.94, finish: .lines(74), frame: 4
    ),
    "kiko": Portrait(
        sitters: [Sitter(hair: .crop, turn: -62, skin: 0.52, coat: 0.75, hasGlasses: true)],
        dark: 0x14302B, light: 0xF1A33C, backdrop: 0.88, finish: .dots(74), frame: 3.1, middle: [-0.15, -0.1]
    ),
    "lantern": Portrait(
        sitters: [Sitter(hair: .beanie, turn: -22, skin: 0.72, coat: 0.45, beanie: 0.6, hasHood: true)],
        dark: 0x0C0D0D, light: 0xE2DED2, backdrop: 0.1, finish: .dots(125), sun: [-0.95, 0.35, 0.3], frame: 3, middle: [0, -0.1]
    ),
    "mira": Portrait(
        sitters: [Sitter(hair: .afro, turn: 74, skin: 0.44, coat: 0.3)],
        dark: 0x3A1206, light: 0xF0DDBE, backdrop: 0.86, finish: .lines(84), sun: [0.8, 0.5, 0.5], frame: 3.3, middle: [0.2, 0.1]
    ),
]
