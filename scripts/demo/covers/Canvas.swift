import AppKit
import simd

typealias RGB = SIMD3<Double>

let side: CGFloat = 1000
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func rgb(_ hex: Int) -> RGB {
    RGB(Double(hex >> 16 & 255), Double(hex >> 8 & 255), Double(hex & 255)) / 255
}

func ink(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    let value = rgb(hex)
    return CGColor(colorSpace: space, components: [value.x, value.y, value.z, alpha])!
}

func blend(_ first: RGB, _ second: RGB, _ share: Double) -> RGB {
    first + (second - first) * min(max(share, 0), 1)
}

func step(_ low: Double, _ high: Double, _ value: Double) -> Double {
    let share = min(max((value - low) / (high - low), 0), 1)
    return share * share * (3 - 2 * share)
}

func hash(_ x: Int, _ y: Int, _ seed: Int = 0) -> Double {
    var value = UInt64(bitPattern: Int64(x &* 374_761_393 &+ y &* 668_265_263 &+ seed &* 982_451_653))
    value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
    value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
    return Double((value ^ (value >> 31)) >> 11) / Double(1 << 53)
}

func noise(_ x: Double, _ y: Double, _ seed: Int = 0) -> Double {
    let column = floor(x), row = floor(y)
    let across = step(0, 1, x - column), up = step(0, 1, y - row)
    let left = Int(column), low = Int(row)
    let bottom = hash(left, low, seed) * (1 - across) + hash(left + 1, low, seed) * across
    let top = hash(left, low + 1, seed) * (1 - across) + hash(left + 1, low + 1, seed) * across
    return bottom * (1 - up) + top * up
}

func clouds(_ x: Double, _ y: Double, _ seed: Int = 0, octaves: Int = 5) -> Double {
    var total = 0.0, strength = 0.5, scale = 1.0
    for octave in 0..<octaves {
        total += strength * noise(x * scale, y * scale, seed + octave)
        strength *= 0.5
        scale *= 2.03
    }
    return total
}

struct Generator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

final class Canvas {
    enum Alignment { case left, center, right }

    let context = CGContext(
        data: nil, width: Int(side), height: Int(side), bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    var random = Generator(state: 33)

    func paper(_ color: CGColor) {
        context.setFillColor(color)
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    }

    func shade(_ pixels: Int = 1000, _ tone: @escaping (Double, Double) -> RGB) {
        context.draw(Self.image(pixels, tone), in: CGRect(x: 0, y: 0, width: side, height: side))
    }

    static func image(_ pixels: Int, _ tone: @escaping (Double, Double) -> RGB) -> CGImage {
        var bytes = [UInt8](repeating: 255, count: pixels * pixels * 4)
        bytes.withUnsafeMutableBufferPointer { buffer in
            nonisolated(unsafe) let target = buffer.baseAddress!
            nonisolated(unsafe) let tone = tone
            DispatchQueue.concurrentPerform(iterations: pixels) { row in
                for column in 0..<pixels {
                    let value = tone((Double(column) + 0.5) / Double(pixels), 1 - (Double(row) + 0.5) / Double(pixels))
                    let offset = (row * pixels + column) * 4
                    for channel in 0..<3 { target[offset + channel] = UInt8(min(max(value[channel], 0), 1) * 255) }
                }
            }
        }
        return CGImage(
            width: pixels, height: pixels, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: pixels * 4, space: space,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )!
    }

    func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: CGColor, radius: CGFloat = 0) {
        fill(CGPath(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerWidth: radius, cornerHeight: radius, transform: nil), color)
    }

    func disc(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: CGColor) {
        fill(CGPath(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2), transform: nil), color)
    }

    func ring(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: CGColor, width: CGFloat) {
        stroke(CGPath(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2), transform: nil), color, width: width)
    }

    func fill(_ path: CGPath, _ color: CGColor) {
        context.addPath(path)
        context.setFillColor(color)
        context.fillPath(using: .evenOdd)
    }

    func stroke(_ path: CGPath, _ color: CGColor, width: CGFloat) {
        context.addPath(path)
        context.setStrokeColor(color)
        context.setLineWidth(width)
        context.strokePath()
    }

    func polygon(_ points: [(CGFloat, CGFloat)], _ color: CGColor) {
        let path = CGMutablePath()
        path.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
        fill(path, color)
    }

    func moved(_ x: CGFloat, _ y: CGFloat, turn: CGFloat = 0, _ draw: () -> Void) {
        context.saveGState()
        context.translateBy(x: x, y: y)
        context.rotate(by: turn * .pi / 180)
        draw()
        context.restoreGState()
    }

    func overprint(_ draw: () -> Void) {
        context.saveGState()
        context.setBlendMode(.multiply)
        draw()
        context.restoreGState()
    }

    // MARK: Type

    private func line(_ string: String, _ font: String, _ size: CGFloat, _ color: CGColor, _ kern: CGFloat) -> CTLine {
        let face = CTFontCreateWithName(font as CFString, size, nil)
        return CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): face,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
            NSAttributedString.Key(kCTKernAttributeName as String): kern,
        ]))
    }

    func type(
        _ string: String, _ font: String, _ size: CGFloat, _ x: CGFloat, _ y: CGFloat, _ color: CGColor, kern: CGFloat = 0,
        align: Alignment = .left
    ) {
        let line = line(string, font, size, color, kern)
        let width = CTLineGetTypographicBounds(line, nil, nil, nil) - kern
        context.textMatrix = .identity
        context.textPosition = CGPoint(x: x - (align == .left ? 0 : align == .center ? width / 2 : width), y: y)
        CTLineDraw(line, context)
    }

    func lettering(_ string: String, _ font: String, in box: CGRect) -> CGPath {
        let line = line(string, font, 200, ink(0), 0)
        let path = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count), positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(), &glyphs)
            CTRunGetPositions(run, CFRange(), &positions)
            let face = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont
            for index in 0..<count {
                guard let glyph = CTFontCreatePathForGlyph(face, glyphs[index], nil) else { continue }
                path.addPath(glyph, transform: CGAffineTransform(translationX: positions[index].x, y: positions[index].y))
            }
        }
        let bounds = path.boundingBoxOfPath
        var fit = CGAffineTransform(translationX: box.minX, y: box.minY)
            .scaledBy(x: box.width / bounds.width, y: box.height / bounds.height)
            .translatedBy(x: -bounds.minX, y: -bounds.minY)
        return path.copy(using: &fit)!
    }

    func poster(_ string: String, _ font: String, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: CGColor) {
        context.addPath(lettering(string, font, in: CGRect(x: x, y: y, width: width, height: height)))
        context.setFillColor(color)
        context.fillPath()
    }

    func circular(_ string: String, _ font: String, _ size: CGFloat, radius: CGFloat, _ color: CGColor, from start: CGFloat = 0) {
        let characters = Array(string)
        for (index, character) in characters.enumerated() {
            moved(500, 500, turn: start - CGFloat(index) / CGFloat(characters.count) * 360) {
                type(String(character), font, size, 0, radius, color, align: .center)
            }
        }
    }

    // MARK: Print

    func grain(_ strength: Double, seed: Int = 0) {
        let image = Self.image(1000) { x, y in
            RGB(repeating: 0.5 + (hash(Int(x * 1000), Int(y * 1000), seed) - 0.5) * strength)
        }
        context.saveGState()
        context.setBlendMode(.overlay)
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        context.restoreGState()
    }

    func write(to url: URL) throws {
        let image = NSBitmapImageRep(cgImage: context.makeImage()!)
        try image.representation(using: .jpeg, properties: [.compressionFactor: 0.9])!.write(to: url)
    }
}

func halftone(_ x: Double, _ y: Double, cells: Double, angle: Double, _ tone: (Double, Double) -> Double) -> Double {
    let turn = angle * .pi / 180
    let across = (x * cos(turn) + y * sin(turn)) * cells, up = (-x * sin(turn) + y * cos(turn)) * cells
    let column = floor(across) + 0.5, row = floor(up) + 0.5
    let centerX = (column * cos(turn) - row * sin(turn)) / cells, centerY = (column * sin(turn) + row * cos(turn)) / cells
    let radius = sqrt(max(1 - tone(centerX, centerY), 0)) * 0.74
    let distance = hypot(across - column, up - row)
    let edge = cells / 1000
    return 1 - step(radius - edge, radius + edge, distance)
}
