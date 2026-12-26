import AppKit

struct Library: Decodable {
    struct Artist: Decodable {
        let id: String
        let name: String
        let look: String
        let colors: [String]
    }

    struct Album: Decodable {
        let id: String
        let artist: String
        let name: String
        let motif: String
        let colors: [String]
        let text: String
    }

    let artists: [Artist]
    let albums: [Album]
}

struct Generator: RandomNumberGenerator {
    var state: UInt64

    init(_ name: String) {
        state = name.utf8.reduce(0xCBF2_9CE4_8422_2325) { ($0 ^ UInt64($1)) &* 0x0100_0000_01B3 }
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

let side: CGFloat = 1000
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: String) -> CGColor {
    let value = Int(hex, radix: 16) ?? 0
    return CGColor(
        colorSpace: space,
        components: [CGFloat(value >> 16 & 255) / 255, CGFloat(value >> 8 & 255) / 255, CGFloat(value & 255) / 255, 1]
    )!
}

func mix(_ first: CGColor, _ second: CGColor, _ share: CGFloat) -> CGColor {
    let a = first.components!, b = second.components!
    return CGColor(colorSpace: space, components: (0..<3).map { a[$0] + (b[$0] - a[$0]) * share } + [1])!
}

func faded(_ color: CGColor, _ alpha: CGFloat) -> CGColor { color.copy(alpha: alpha)! }

let white = color("FFFFFF")
let black = color("000000")

final class Canvas {
    let context: CGContext
    let colors: [CGColor]
    var random: Generator

    init(name: String, colors: [String]) {
        context = CGContext(
            data: nil, width: Int(side), height: Int(side), bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        self.colors = colors.map(color)
        random = Generator(name)
    }

    func gradient(_ colors: [CGColor], from start: CGPoint, to end: CGPoint) {
        let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
        context.drawLinearGradient(gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    func glow(_ color: CGColor, at center: CGPoint, radius: CGFloat, strength: CGFloat = 1) {
        let stops = stride(from: 0.0, through: 1.0, by: 0.1).map { faded(color, strength * pow(1 - $0, 2) * (1 + 2 * $0)) }
        let gradient = CGGradient(colorsSpace: space, colors: stops as CFArray, locations: nil)!
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }

    func fill(_ path: CGPath, _ colors: [CGColor], from start: CGPoint? = nil, to end: CGPoint? = nil, shadow: CGFloat = 0) {
        let box = path.boundingBox
        if shadow > 0 {
            context.saveGState()
            context.setShadow(offset: CGSize(width: 0, height: -shadow * 0.4), blur: shadow, color: faded(black, 0.28))
            context.addPath(path)
            context.setFillColor(colors[0])
            context.fillPath()
            context.restoreGState()
        }
        context.saveGState()
        context.addPath(path)
        context.clip()
        gradient(
            colors.count > 1 ? colors : [colors[0], colors[0]], from: start ?? CGPoint(x: box.midX, y: box.maxY),
            to: end ?? CGPoint(x: box.midX, y: box.minY)
        )
        context.restoreGState()
    }

    func circle(_ center: CGPoint, _ radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2), transform: nil)
    }

    func grain(_ strength: CGFloat = 0.05) {
        let count = Int(side)
        var pixels = [UInt8](repeating: 0, count: count * count * 4)
        for index in 0..<(count * count) {
            let value = UInt8.random(in: 0...255, using: &random)
            pixels[index * 4] = value
            pixels[index * 4 + 1] = value
            pixels[index * 4 + 2] = value
            pixels[index * 4 + 3] = 255
        }
        let provider = CGDataProvider(data: Data(pixels) as CFData)!
        let noise = CGImage(
            width: count, height: count, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: count * 4, space: space,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: provider, decode: nil,
            shouldInterpolate: false, intent: .defaultIntent
        )!
        context.saveGState()
        context.setBlendMode(.softLight)
        context.setAlpha(strength * 5)
        context.draw(noise, in: CGRect(x: 0, y: 0, width: side, height: side))
        context.restoreGState()
    }

    func write(to url: URL) throws {
        let image = NSBitmapImageRep(cgImage: context.makeImage()!)
        try image.representation(using: .jpeg, properties: [.compressionFactor: 0.9])!.write(to: url)
    }
}

// MARK: - Motifs

extension Canvas {
    func draw(_ motif: String) {
        switch motif {
        case "bloom": bloom()
        case "checker": checker()
        case "peaks": peaks()
        case "window": window()
        case "dunes": dunes()
        case "glow": softGlow()
        case "arcs": arcs()
        case "tiles": tiles()
        case "pills": pills()
        case "stairs": stairs()
        case "halftone": halftone()
        case "ribs": ribs()
        case "spheres": spheres()
        case "ribbon": ribbon()
        case "waves": waves()
        default: orbit()
        }
    }

    private func bloom() {
        gradient([mix(colors[3], colors[0], 0.25), mix(colors[0], colors[1], 0.35)], from: CGPoint(x: 200, y: side), to: CGPoint(x: 800, y: 0))
        let center = CGPoint(x: 540, y: 520)
        for ring in 0..<3 {
            let petals = [9, 8, 6][ring], length = [470.0, 350, 220][ring], width = [170.0, 140, 100][ring]
            for petal in 0..<petals {
                let angle = CGFloat(petal) / CGFloat(petals) * 2 * .pi + CGFloat(ring) * 0.32
                let path = CGMutablePath()
                path.move(to: .zero)
                path.addCurve(to: CGPoint(x: 0, y: length), control1: CGPoint(x: -width, y: length * 0.35), control2: CGPoint(x: -width * 0.8, y: length * 0.95))
                path.addCurve(to: .zero, control1: CGPoint(x: width * 0.8, y: length * 0.95), control2: CGPoint(x: width, y: length * 0.35))
                context.saveGState()
                context.translateBy(x: center.x, y: center.y)
                context.rotate(by: angle)
                context.setAlpha(0.88)
                fill(path, [mix(colors[ring == 0 ? 0 : 1], colors[3], 0.3 - CGFloat(ring) * 0.1), mix(colors[1], colors[2], 0.15 + CGFloat(ring) * 0.2)],
                     from: CGPoint(x: 0, y: length), to: .zero, shadow: 26)
                context.restoreGState()
            }
        }
        fill(circle(center, 62), [colors[4], mix(colors[4], colors[0], 0.7)], shadow: 24)
    }

    private func checker() {
        gradient([mix(colors[0], colors[1], 0.25), mix(colors[1], colors[3], 0.35), colors[3]], from: CGPoint(x: 0, y: side), to: CGPoint(x: 0, y: 380))
        fill(circle(CGPoint(x: 500, y: 560), 235), [colors[4], colors[2]])
        glow(colors[2], at: CGPoint(x: 500, y: 560), radius: 520, strength: 0.35)
        let horizon: CGFloat = 390, rows = 12
        context.saveGState()
        context.clip(to: CGRect(x: 0, y: 0, width: side, height: horizon))
        func y(_ row: Int) -> CGFloat { horizon * (1 - pow(CGFloat(row) / CGFloat(rows), 2.1)) }
        func x(_ column: Int, _ y: CGFloat) -> CGFloat { 500 + CGFloat(column) * (30 + (horizon - y) * 0.52) }
        for row in 0..<rows {
            let top = y(row), bottom = y(row + 1)
            for column in -20..<20 {
                let isLight = (row + column) % 2 == 0
                let depth = CGFloat(row) / CGFloat(rows)
                context.setFillColor(isLight ? mix(colors[3], white, depth * 0.35) : mix(colors[1], colors[0], 0.35 + depth * 0.6))
                context.move(to: CGPoint(x: x(column, top), y: top))
                context.addLine(to: CGPoint(x: x(column + 1, top), y: top))
                context.addLine(to: CGPoint(x: x(column + 1, bottom), y: bottom))
                context.addLine(to: CGPoint(x: x(column, bottom), y: bottom))
                context.fillPath()
            }
        }
        gradient([faded(colors[3], 0.9), faded(colors[3], 0)], from: CGPoint(x: 0, y: horizon), to: CGPoint(x: 0, y: horizon - 130))
        context.restoreGState()
        for (point, radius) in [(CGPoint(x: 245, y: 330), 92.0), (CGPoint(x: 770, y: 265), 128)] {
            context.saveGState()
            context.translateBy(x: point.x, y: point.y - radius)
            context.scaleBy(x: 1, y: 0.22)
            glow(colors[0], at: .zero, radius: radius * 1.5, strength: 0.75)
            context.restoreGState()
            ball(point, radius, colors[1], colors[0])
        }
    }

    private func ball(_ center: CGPoint, _ radius: CGFloat, _ light: CGColor, _ dark: CGColor) {
        context.saveGState()
        context.addPath(circle(center, radius))
        context.clip()
        let shades = [mix(light, white, 0.65), light, mix(light, dark, 0.45), mix(light, dark, 0.8), mix(light, dark, 0.55)]
        let gradient = CGGradient(colorsSpace: space, colors: shades as CFArray, locations: [0, 0.3, 0.7, 0.93, 1])!
        context.drawRadialGradient(
            gradient, startCenter: CGPoint(x: center.x - radius * 0.35, y: center.y + radius * 0.4), startRadius: 0,
            endCenter: center, endRadius: radius * 1.05, options: [.drawsAfterEndLocation]
        )
        context.restoreGState()
    }

    private func peaks() {
        gradient([colors[0], mix(colors[0], colors[4], 0.7), colors[4]], from: CGPoint(x: 0, y: side), to: CGPoint(x: 0, y: 250))
        fill(circle(CGPoint(x: 680, y: 660), 120), [colors[4], colors[1]])
        for layer in 0..<5 {
            let share = CGFloat(layer) / 4
            let base = 610 - CGFloat(layer) * 125
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -50, y: -10))
            var x: CGFloat = -50, isUp = layer % 2 == 0
            path.addLine(to: CGPoint(x: x, y: base))
            while x < side + 60 {
                x += CGFloat.random(in: 90...210, using: &random)
                path.addLine(to: CGPoint(x: x, y: base + (isUp ? CGFloat.random(in: 60...170, using: &random) : -CGFloat.random(in: 10...60, using: &random))))
                isUp.toggle()
            }
            path.addLine(to: CGPoint(x: x, y: -10))
            path.closeSubpath()
            let tone = mix(mix(colors[2], colors[4], 0.45), colors[3], share)
            fill(path, [tone, mix(tone, colors[4], 0.35 * (1 - share))])
        }
    }

    private func window() {
        gradient([mix(colors[0], colors[3], 0.15), mix(colors[0], colors[3], 0.55)], from: CGPoint(x: 0, y: side), to: CGPoint(x: side, y: 0))
        let frame = CGRect(x: 270, y: 190, width: 460, height: 640)
        let arch = CGMutablePath()
        arch.move(to: CGPoint(x: frame.minX, y: frame.minY))
        arch.addLine(to: CGPoint(x: frame.minX, y: frame.maxY - 230))
        arch.addArc(center: CGPoint(x: frame.midX, y: frame.maxY - 230), radius: 230, startAngle: .pi, endAngle: 0, clockwise: true)
        arch.addLine(to: CGPoint(x: frame.maxX, y: frame.minY))
        arch.closeSubpath()
        glow(colors[1], at: CGPoint(x: 500, y: 520), radius: 640, strength: 0.4)
        fill(arch, [mix(colors[1], colors[0], 0.35), colors[1], colors[2]], shadow: 44)
        context.saveGState()
        context.addPath(arch)
        context.clip()
        fill(circle(CGPoint(x: 540, y: 430), 105), [mix(colors[2], white, 0.5), colors[2]])
        for layer in 0..<3 {
            let path = CGMutablePath()
            let base = 390 - CGFloat(layer) * 75
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: 0, y: base))
            path.addCurve(to: CGPoint(x: side, y: base - 20), control1: CGPoint(x: 340, y: base + 110 - CGFloat(layer) * 90),
                          control2: CGPoint(x: 620, y: base - 130 + CGFloat(layer) * 80))
            path.addLine(to: CGPoint(x: side, y: 0))
            path.closeSubpath()
            fill(path, [mix(colors[1], colors[3], 0.3 + CGFloat(layer) * 0.28)])
        }
        context.restoreGState()
        let light = CGMutablePath()
        light.addLines(between: [CGPoint(x: 270, y: 190), CGPoint(x: 730, y: 190), CGPoint(x: 900, y: 0), CGPoint(x: 90, y: 0)])
        light.closeSubpath()
        fill(light, [faded(colors[1], 0.55), faded(colors[2], 0.05)])
    }

    private func dunes() {
        gradient([mix(colors[0], colors[4], 0.15), mix(colors[2], colors[4], 0.35), colors[2]], from: CGPoint(x: 0, y: side), to: CGPoint(x: 0, y: 350))
        fill(circle(CGPoint(x: 350, y: 640), 145), [colors[4], colors[1]])
        for layer in 0..<6 {
            let base = 590 - CGFloat(layer) * 105
            let swing = CGFloat.random(in: 60...130, using: &random) * (layer % 2 == 0 ? 1 : -1)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: -10))
            path.addLine(to: CGPoint(x: 0, y: base))
            path.addCurve(to: CGPoint(x: side, y: base + swing * 0.3), control1: CGPoint(x: 330, y: base + swing), control2: CGPoint(x: 640, y: base - swing))
            path.addLine(to: CGPoint(x: side, y: -10))
            path.closeSubpath()
            let tone = mix(mix(colors[1], colors[2], 0.35), layer < 2 ? colors[1] : colors[3], CGFloat(layer) / 5)
            fill(path, [mix(tone, colors[4], 0.22), tone, mix(tone, colors[0], 0.35)], from: CGPoint(x: 0, y: base + 90), to: CGPoint(x: side, y: base - 160), shadow: 20)
        }
    }

    private func softGlow() {
        gradient([colors[2], mix(colors[0], colors[2], 0.4)], from: CGPoint(x: 0, y: side), to: CGPoint(x: side, y: 0))
        glow(colors[0], at: CGPoint(x: 180, y: 800), radius: 700)
        glow(colors[1], at: CGPoint(x: 860, y: 640), radius: 620)
        glow(colors[3], at: CGPoint(x: 300, y: 130), radius: 560, strength: 0.85)
        glow(colors[4], at: CGPoint(x: 800, y: 160), radius: 520, strength: 0.8)
        context.saveGState()
        context.addPath(circle(CGPoint(x: 500, y: 520), 250))
        context.clip()
        gradient([mix(colors[4], colors[2], 0.3), colors[1], mix(colors[3], colors[0], 0.4)], from: CGPoint(x: 330, y: 760), to: CGPoint(x: 670, y: 270))
        context.restoreGState()
    }

    private func arcs() {
        context.setFillColor(colors[0])
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        let bands = [colors[1], colors[2], colors[3], colors[4], colors[1], colors[2]]
        for (index, tone) in bands.enumerated() {
            fill(circle(CGPoint(x: 500, y: 60), 640 - CGFloat(index) * 100), [mix(tone, white, 0.12), tone])
        }
        fill(circle(CGPoint(x: 500, y: 60), 40), [colors[0]])
        context.setFillColor(colors[4])
        context.fill(CGRect(x: 0, y: 0, width: side, height: 60))
        fill(circle(CGPoint(x: 800, y: 810), 74), [colors[2], colors[3]])
    }

    private func tiles() {
        context.setFillColor(colors[0])
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        let count = 5, size = side / CGFloat(count)
        for row in 0..<count {
            for column in 0..<count {
                let box = CGRect(x: CGFloat(column) * size, y: CGFloat(row) * size, width: size, height: size)
                let first = Int.random(in: 0..<colors.count, using: &random)
                let second = (first + Int.random(in: 1..<colors.count, using: &random)) % colors.count
                context.setFillColor(colors[first])
                context.fill(box.insetBy(dx: -0.5, dy: -0.5))
                context.saveGState()
                context.clip(to: box)
                let corners = [CGPoint(x: box.minX, y: box.minY), CGPoint(x: box.maxX, y: box.minY), CGPoint(x: box.minX, y: box.maxY), CGPoint(x: box.maxX, y: box.maxY)]
                switch Int.random(in: 0..<4, using: &random) {
                case 0:
                    fill(circle(corners.randomElement(using: &random)!, size), [colors[second]])
                case 1:
                    fill(circle(CGPoint(x: box.midX, y: box.midY), size * 0.36), [colors[second]])
                case 2:
                    let corner = corners.randomElement(using: &random)!
                    fill(circle(corner, size), [colors[second]])
                    fill(circle(corner, size * 0.5), [colors[first]])
                default:
                    fill(circle(CGPoint(x: box.midX, y: box.minY), size / 2), [colors[second]])
                    fill(circle(CGPoint(x: box.midX, y: box.midY + size / 2), size / 2), [colors[second]])
                }
                context.restoreGState()
            }
        }
    }

    private func pills() {
        gradient([mix(colors[4], colors[0], 0.25), mix(colors[0], colors[4], 0.3)], from: CGPoint(x: 0, y: side), to: CGPoint(x: 0, y: 0))
        let heights: [CGFloat] = [300, 520, 700, 430, 620, 360, 540], width: CGFloat = 84
        for (index, height) in heights.enumerated() {
            let box = CGRect(x: 118 + CGFloat(index) * 113, y: 500 - height / 2, width: width, height: height)
            let tone = [colors[1], colors[2], colors[3]][index % 3]
            fill(CGPath(roundedRect: box, cornerWidth: width / 2, cornerHeight: width / 2, transform: nil), [mix(tone, colors[4], 0.25), tone], shadow: 22)
        }
    }

    private func stairs() {
        gradient([colors[0], mix(colors[0], colors[2], 0.55)], from: CGPoint(x: 0, y: side), to: CGPoint(x: 0, y: 300))
        fill(circle(CGPoint(x: 280, y: 720), 110), [colors[4], mix(colors[4], colors[1], 0.5)])
        let wall = CGMutablePath()
        wall.addRect(CGRect(x: 560, y: 0, width: 440, height: 780))
        fill(wall, [mix(colors[1], colors[2], 0.2), colors[1]], shadow: 30)
        let door = CGMutablePath()
        door.move(to: CGPoint(x: 680, y: 330))
        door.addLine(to: CGPoint(x: 680, y: 560))
        door.addArc(center: CGPoint(x: 780, y: 560), radius: 100, startAngle: .pi, endAngle: 0, clockwise: true)
        door.addLine(to: CGPoint(x: 880, y: 330))
        door.closeSubpath()
        fill(door, [colors[3], mix(colors[3], black, 0.25)])
        for step in 0..<6 {
            let height = 330 - CGFloat(step) * 55, x = 560 - CGFloat(step) * 78
            context.setFillColor(mix(colors[2], colors[1], 0.18))
            context.fill(CGRect(x: x, y: 0, width: side - x, height: height))
            context.setFillColor(mix(colors[2], white, 0.35))
            context.fill(CGRect(x: x, y: height - 16, width: side - x, height: 16))
        }
        gradient([faded(colors[3], 0), faded(colors[3], 0.35)], from: CGPoint(x: 300, y: 300), to: CGPoint(x: side, y: 0))
    }

    private func halftone() {
        gradient([colors[0], mix(colors[0], colors[3], 0.45)], from: CGPoint(x: 0, y: side), to: CGPoint(x: side, y: 0))
        let step: CGFloat = 40, center = CGPoint(x: 500, y: 520)
        for row in 0..<26 {
            for column in 0..<26 {
                let point = CGPoint(x: CGFloat(column) * step + (row % 2 == 0 ? 0 : step / 2), y: CGFloat(row) * step)
                let distance = hypot(point.x - center.x, point.y - center.y) / 430
                let radius = 21 * max(0, 1 - distance * distance)
                guard radius > 1 else { continue }
                context.setFillColor(mix(colors[1], colors[2], min(max((side - point.y) / side * 1.3 - 0.1, 0), 1)))
                context.addPath(circle(point, radius))
                context.fillPath()
            }
        }
    }

    private func ribs() {
        let source = Canvas(name: "ribs", colors: [])
        source.gradient([colors[0], mix(colors[0], colors[1], 0.7)], from: CGPoint(x: 0, y: side), to: CGPoint(x: side, y: 0))
        source.glow(colors[1], at: CGPoint(x: 220, y: 700), radius: 560)
        source.glow(colors[2], at: CGPoint(x: 660, y: 560), radius: 460)
        source.glow(colors[3], at: CGPoint(x: 560, y: 400), radius: 330)
        source.glow(colors[4], at: CGPoint(x: 460, y: 260), radius: 300, strength: 0.9)
        let image = source.context.makeImage()!
        let count = 20, width = side / CGFloat(count)
        for index in 0..<count {
            let box = CGRect(x: CGFloat(index) * width, y: 0, width: width, height: side)
            context.saveGState()
            context.clip(to: box)
            let stretch: CGFloat = 4.5
            context.draw(image, in: CGRect(x: box.midX - box.midX * stretch * 0.28 - 170, y: 0, width: side * stretch * 0.36, height: side))
            gradient([faded(white, 0.2), faded(white, 0), faded(black, 0.16)], from: CGPoint(x: box.minX, y: 0), to: CGPoint(x: box.maxX, y: 0))
            context.restoreGState()
        }
    }

    private func spheres() {
        gradient([colors[1], colors[0]], from: CGPoint(x: 0, y: side), to: CGPoint(x: side, y: 0))
        let floor: [(CGPoint, CGFloat, Int)] = [(CGPoint(x: 640, y: 590), 230, 2), (CGPoint(x: 330, y: 430), 170, 3), (CGPoint(x: 620, y: 270), 110, 4), (CGPoint(x: 270, y: 730), 74, 4)]
        for (point, radius, tone) in floor {
            glow(mix(colors[tone], black, 0.35), at: CGPoint(x: point.x + radius * 0.25, y: point.y - radius * 0.45), radius: radius * 1.35, strength: 0.4)
            ball(point, radius, mix(colors[tone], colors[1], 0.18), mix(colors[tone], black, 0.35))
        }
    }

    private func ribbon() {
        gradient([mix(colors[0], white, 0.35), colors[0]], from: CGPoint(x: 0, y: side), to: CGPoint(x: side, y: 0))
        let bands = [colors[4], colors[3], colors[1], colors[2], mix(colors[0], white, 0.55)]
        for (index, tone) in bands.enumerated() {
            let shift = CGFloat(index) * 62 - 124
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -80, y: 800 + shift))
            path.addCurve(to: CGPoint(x: 540 + shift * 0.6, y: 470 + shift * 0.7), control1: CGPoint(x: 330, y: 900 + shift), control2: CGPoint(x: 660 + shift * 0.4, y: 760 + shift))
            path.addCurve(to: CGPoint(x: side + 80, y: 170 + shift), control1: CGPoint(x: 420 + shift * 0.8, y: 160 + shift * 0.5), control2: CGPoint(x: 760, y: 90 + shift))
            context.setLineWidth(63)
            context.setStrokeColor(tone)
            context.addPath(path)
            context.strokePath()
        }
    }

    private func waves() {
        gradient([mix(colors[0], colors[1], 0.2), mix(colors[0], black, 0.1)], from: CGPoint(x: 0, y: side), to: CGPoint(x: 0, y: 0))
        fill(circle(CGPoint(x: 500, y: 640), 175), [colors[3], colors[4]])
        for line in 0..<17 {
            let base = 640 - CGFloat(line) * 42
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -10, y: -10))
            for x in stride(from: -10.0, through: side + 10, by: 10) {
                let lift = exp(-pow((x - 500) / 260, 2))
                path.addLine(to: CGPoint(x: x, y: base + sin(x / 74 + CGFloat(line) * 0.55) * (8 + 34 * lift)))
            }
            path.addLine(to: CGPoint(x: side + 10, y: -10))
            path.closeSubpath()
            let share = CGFloat(line) / 16
            fill(path, [mix(colors[0], colors[1], 0.75 - share * 0.75)])
            context.addPath(path)
            context.setStrokeColor(faded(colors[2], 0.75 - share * 0.35))
            context.setLineWidth(4)
            context.strokePath()
        }
    }

    private func orbit() {
        gradient([colors[0], mix(colors[0], colors[1], 0.8)], from: CGPoint(x: 0, y: side), to: CGPoint(x: side, y: 0))
        glow(colors[2], at: CGPoint(x: 500, y: 500), radius: 520, strength: 0.4)
        for _ in 0..<70 {
            let point = CGPoint(x: .random(in: 0...side, using: &random), y: .random(in: 0...side, using: &random))
            context.setFillColor(faded(colors[4], .random(in: 0.2...0.8, using: &random)))
            context.addPath(circle(point, .random(in: 1.5...4, using: &random)))
            context.fillPath()
        }
        context.saveGState()
        context.translateBy(x: 500, y: 500)
        context.rotate(by: 0.42)
        for ring in 0..<5 {
            let width = 300 + CGFloat(ring) * 66
            context.setStrokeColor(faded(mix(colors[3], colors[2], CGFloat(ring) / 5), 0.9))
            context.setLineWidth(7)
            context.strokeEllipse(in: CGRect(x: -width, y: -width * 0.3, width: width * 2, height: width * 0.6))
        }
        context.restoreGState()
        ball(CGPoint(x: 500, y: 500), 215, mix(colors[2], colors[3], 0.35), colors[0])
        ball(CGPoint(x: 815, y: 765), 48, colors[3], colors[1])
    }
}

// MARK: - Portraits

extension Canvas {
    private func crop(_ hair: CGColor) {
        fill(CGPath(roundedRect: CGRect(x: 368, y: 596, width: 264, height: 206), cornerWidth: 112, cornerHeight: 100, transform: nil), [hair], shadow: 16)
    }

    func portrait(_ look: String) {
        gradient([mix(colors[0], colors[3], 0.35), colors[0], mix(colors[0], colors[1], 0.65)], from: CGPoint(x: 0, y: side), to: CGPoint(x: 0, y: 0))
        glow(colors[3], at: CGPoint(x: 500, y: 640), radius: 620, strength: 0.75)
        fill(circle(CGPoint(x: 500, y: 600), 330), [mix(colors[1], colors[3], 0.15), mix(colors[1], colors[0], 0.55)])
        let hair = mix(colors[2], black, 0.35), skin = mix(colors[2], colors[1], 0.42), shirt = colors[2]
        let head = CGPoint(x: 500, y: 600)
        switch look {
        case "long":
            let back = CGMutablePath()
            back.move(to: CGPoint(x: 350, y: 250))
            back.addCurve(to: CGPoint(x: 500, y: 805), control1: CGPoint(x: 310, y: 480), control2: CGPoint(x: 300, y: 800))
            back.addCurve(to: CGPoint(x: 660, y: 250), control1: CGPoint(x: 710, y: 800), control2: CGPoint(x: 690, y: 480))
            back.closeSubpath()
            fill(back, [hair], shadow: 20)
        case "bob": fill(CGPath(roundedRect: CGRect(x: 335, y: 430, width: 330, height: 365), cornerWidth: 150, cornerHeight: 150, transform: nil), [hair], shadow: 20)
        case "afro": fill(circle(CGPoint(x: 500, y: 660), 205), [hair], shadow: 20)
        case "curls":
            for step in 0..<11 {
                let angle = CGFloat(step) / 10 * .pi * 1.3 - 0.15 * .pi
                fill(circle(CGPoint(x: 500 + cos(angle) * 145, y: 640 + sin(angle) * 145), 68), [hair])
            }
        case "bun":
            fill(circle(CGPoint(x: 500, y: 838), 66), [hair], shadow: 14)
            crop(hair)
        case "short": crop(hair)
        default: break
        }
        fill(CGPath(roundedRect: CGRect(x: 443, y: 330, width: 114, height: 200), cornerWidth: 50, cornerHeight: 50, transform: nil), [mix(skin, colors[2], 0.35)])
        let shoulders = CGMutablePath()
        shoulders.move(to: CGPoint(x: 120, y: -10))
        shoulders.addCurve(to: CGPoint(x: 430, y: 375), control1: CGPoint(x: 140, y: 260), control2: CGPoint(x: 250, y: 330))
        shoulders.addQuadCurve(to: CGPoint(x: 570, y: 375), control: CGPoint(x: 500, y: 330))
        shoulders.addCurve(to: CGPoint(x: 880, y: -10), control1: CGPoint(x: 750, y: 330), control2: CGPoint(x: 860, y: 260))
        shoulders.closeSubpath()
        fill(shoulders, [mix(shirt, colors[0], 0.3), shirt, mix(shirt, black, 0.25)], from: CGPoint(x: 250, y: 380), to: CGPoint(x: 700, y: 0), shadow: 26)
        let face = CGPath(ellipseIn: CGRect(x: head.x - 118, y: head.y - 150, width: 236, height: 300), transform: nil)
        fill(face, [mix(skin, colors[0], 0.4), skin, mix(skin, colors[2], 0.5)], from: CGPoint(x: 400, y: 720), to: CGPoint(x: 610, y: 480), shadow: 14)
        context.saveGState()
        context.addPath(face)
        context.clip()
        let fringe = CGMutablePath()
        switch look {
        case "short", "bun", "curls", "afro": fringe.addEllipse(in: CGRect(x: 350, y: 676, width: 290, height: 170))
        case "bob": fringe.addRect(CGRect(x: 360, y: 668, width: 280, height: 110))
        case "long":
            fringe.addEllipse(in: CGRect(x: 280, y: 600, width: 210, height: 260))
            fringe.addEllipse(in: CGRect(x: 490, y: 640, width: 220, height: 230))
        default: break
        }
        if !fringe.isEmpty { fill(fringe, [hair]) }
        context.restoreGState()
        if look == "hat" {
            fill(CGPath(roundedRect: CGRect(x: 385, y: 690, width: 230, height: 135), cornerWidth: 62, cornerHeight: 62, transform: nil), [hair])
            fill(CGPath(ellipseIn: CGRect(x: 305, y: 662, width: 390, height: 66), transform: nil), [mix(hair, colors[1], 0.18)], shadow: 12)
        }
        gradient([faded(colors[1], 0.22), faded(colors[1], 0)], from: CGPoint(x: 150, y: side), to: CGPoint(x: 700, y: 300))
    }
}

// MARK: - Lettering

extension Canvas {
    func lettering(_ style: String, title: String, artist: String) {
        guard style != "none" else { return }
        let sample = context.makeImage()!.cropping(to: CGRect(x: 40, y: 40, width: 420, height: 120))!
        let ink = isDark(sample) ? mix(colors.max { brightness($0) < brightness($1) }!, white, 0.3) : mix(colors.min { brightness($0) < brightness($1) }!, black, 0.3)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        let paragraph = NSMutableParagraphStyle()
        func text(_ string: String, _ font: NSFont, kern: CGFloat = 0) -> NSAttributedString {
            NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: NSColor(cgColor: ink)!, .kern: kern, .paragraphStyle: paragraph])
        }
        let serif = NSFont(name: "Didot-Italic", size: 92) ?? .systemFont(ofSize: 92)
        let sans = NSFont(name: "Futura-Medium", size: 27) ?? .systemFont(ofSize: 27)
        switch style {
        case "corner":
            paragraph.lineHeightMultiple = 0.88
            text(title, serif).draw(in: CGRect(x: 52, y: 600, width: 800, height: 350))
        case "center":
            paragraph.alignment = .center
            text(title, serif).draw(in: CGRect(x: 60, y: 800, width: 880, height: 130))
            text(artist.uppercased(), sans, kern: 7).draw(in: CGRect(x: 60, y: 770, width: 880, height: 40))
        default:
            text(title.uppercased(), sans, kern: 5).draw(at: CGPoint(x: 56, y: 908))
            text(artist.uppercased(), sans, kern: 5).draw(at: CGPoint(x: 56, y: 868))
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    private func brightness(_ color: CGColor) -> CGFloat {
        let parts = color.components!
        return parts[0] * 0.299 + parts[1] * 0.587 + parts[2] * 0.114
    }

    private func isDark(_ image: CGImage) -> Bool {
        let pixel = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        pixel.interpolationQuality = .medium
        pixel.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let bytes = pixel.data!.assumingMemoryBound(to: UInt8.self)
        return Double(bytes[0]) * 0.299 + Double(bytes[1]) * 0.587 + Double(bytes[2]) * 0.114 < 140
    }
}

let source = URL(filePath: CommandLine.arguments[1])
let target = URL(filePath: CommandLine.arguments[2])
let library = try JSONDecoder().decode(Library.self, from: Data(contentsOf: source))
let names = Dictionary(uniqueKeysWithValues: library.artists.map { ($0.id, $0.name) })
try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)

for album in library.albums {
    let canvas = Canvas(name: album.id, colors: album.colors)
    canvas.draw(album.motif)
    canvas.grain()
    canvas.lettering(album.text, title: album.name, artist: names[album.artist] ?? "Various Artists")
    try canvas.write(to: target.appending(path: "al-\(album.id).jpg"))
}
for artist in library.artists {
    let canvas = Canvas(name: artist.id, colors: artist.colors)
    canvas.portrait(artist.look)
    canvas.grain()
    try canvas.write(to: target.appending(path: "ar-\(artist.id).jpg"))
}
