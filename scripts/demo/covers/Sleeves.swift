import CoreGraphics
import Foundation

private let black = ink(0x141414), cream = ink(0xF1EBDD), white = ink(0xFFFFFF)
private let grotesk = "HelveticaNeue-Bold", condensed = "HelveticaNeue-CondensedBlack", slab = "Superclarendon-Black"

let sleeves: [String: (Canvas) -> Void] = [
    "slow-bloom": slowBloom, "midnight-tokens": midnightTokens, "letters-north": lettersNorth, "hotel-stationery": hotelStationery,
    "salt-and-neon": saltAndNeon, "tidal-memory": tidalMemory, "rooftop-season": rooftopSeason, "kitchen-table": kitchenTable,
    "corner-table": cornerTable, "postcards": postcards, "first-light": firstLight, "glasshouse": glasshouse,
    "tape-garden": tapeGarden, "downhill": downhill, "railway": railway, "string-hallway": stringHallway,
    "wide-ends": wideEnds, "snow-ferries": snowFerries, "till-morning": tillMorning, "voicemails": voicemails,
    "seven-piece": sevenPiece, "platform-zero": platformZero, "swim-club": swimClub, "three-mics": threeMicrophones,
    "golden-hour": goldenHour, "after-hours": afterHours, "peach-fade": peachFade, "cloud-survey": cloudSurvey,
]

// MARK: - Pop

private func slowBloom(_ canvas: Canvas) {
    canvas.shade { x, y in
        var light = 0.0, core = 0.0
        for sample in 0..<14 {
            let drift = Double(sample) / 13
            let across = x - 0.56 - drift * 0.03, up = y - 0.53 + drift * 0.02
            let radius = hypot(across, up) * (1 + drift * 0.16), angle = atan2(up, across) + drift * 0.13
            for ring in 0..<4 {
                let reach = 0.5 - Double(ring) * 0.105
                let petal = pow(abs(cos(angle * (2.5 + Double(ring) * 0.5) + Double(ring) * 0.9)), 0.55)
                let edge = reach * (0.62 + 0.38 * petal)
                light += step(edge, edge - 0.05, radius) * (0.13 + 0.3 * step(edge - 0.2, edge, radius)) * (0.55 + 0.45 * petal)
            }
            core += step(0.075, 0.02, radius)
        }
        light /= 14
        core /= 14
        let color = blend(blend(rgb(0x140508), rgb(0xB3122A), light * 1.9), rgb(0xFF8E6E), light * 1.9 - 0.8)
        return blend(color, rgb(0xF4C542), core * 0.9)
    }
    canvas.grain(0.5)
    canvas.type("Marlow Vane", grotesk, 38, 56, 908, cream)
    canvas.type("Slow Bloom", grotesk, 38, 56, 862, cream)
}

private func tapeGarden(_ canvas: Canvas) {
    canvas.paper(ink(0xDDE3D3))
    let brown = ink(0x3B2218)
    for stem in 0..<11 {
        let start = 395 + CGFloat(stem) * 21, top = 560 + CGFloat(hash(stem, 1)) * 310, lean = (CGFloat(stem) - 5) * 74
        let path = CGMutablePath()
        path.move(to: CGPoint(x: start, y: 250))
        path.addCurve(to: CGPoint(x: 500 + lean, y: top), control1: CGPoint(x: start, y: 460), control2: CGPoint(x: 500 + lean * 1.25, y: top - 190))
        canvas.stroke(path, brown, width: 7)
        canvas.moved(500 + lean, top) {
            for loop in 0..<6 {
                canvas.moved(0, 0, turn: CGFloat(loop) * 60 + CGFloat(stem) * 17) {
                    canvas.stroke(CGPath(ellipseIn: CGRect(x: -17, y: 0, width: 34, height: 70), transform: nil), brown, width: 7)
                }
            }
        }
    }
    canvas.box(210, 60, 580, 350, ink(0xE4572E), radius: 26)
    canvas.box(250, 178, 500, 192, cream, radius: 12)
    canvas.box(330, 206, 340, 86, black, radius: 43)
    for x in [CGFloat(388), 612] {
        canvas.disc(x, 249, 33, cream)
        for tooth in 0..<6 { canvas.moved(x, 249, turn: CGFloat(tooth) * 60) { canvas.box(-5, 14, 10, 14, black) } }
        canvas.disc(x, 249, 15, black)
    }
    canvas.type("Tape Garden", "AmericanTypewriter-Bold", 37, 270, 318, black)
    canvas.type("A", "AmericanTypewriter-Bold", 37, 730, 318, black, align: .right)
    canvas.polygon([(300, 60), (330, 140), (670, 140), (700, 60)], ink(0xC4431E))
    canvas.grain(0.2)
}

private func peachFade(_ canvas: Canvas) {
    let paper = rgb(0xF4EEE3), coral = rgb(0xF0502F), yellow = rgb(0xF6B72B)
    func peach(_ x: Double, _ y: Double) -> Double {
        let across = (x - 0.5) / 0.37, up = (y - 0.55) / 0.36, reach = min(across * across + up * up, 1)
        let height = sqrt(1 - reach)
        let light = max((-across * 0.55 + up * 0.5 + height * 0.7) / 1.03, 0)
        let seam = exp(-pow((across - 0.22 - 0.2 * up * up) / 0.045, 2)) * 0.5
        return min(max(light * 0.95 - seam, 0.04), 0.93)
    }
    canvas.shade { x, y in
        let isPeach = pow((x - 0.49) / 0.37, 2) + pow((y - 0.555) / 0.36, 2) < 1
        let fade = halftone(x, y, cells: 58, angle: 15) { _, up in 1 - max(0.62 - up * 1.1, 0) }
        var color = isPeach ? yellow : paper
        color *= blend(RGB(1, 1, 1), coral, halftone(x, y, cells: 58, angle: 45, peach))
        return blend(color, coral, isPeach ? 0 : fade * 0.95)
    }
    canvas.type("fade to peach", "Futura-Bold", 62, 500, 74, cream, align: .center)
    canvas.grain(0.16)
}

private func postcards(_ canvas: Canvas) {
    canvas.paper(ink(0x0F6B66))
    func card(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat, _ sky: Int, _ ground: Int, _ detail: () -> Void) {
        canvas.moved(x, y, turn: turn) {
            canvas.context.saveGState()
            canvas.context.setShadow(offset: CGSize(width: 0, height: -5), blur: 18, color: ink(0, 0.45))
            canvas.box(-330, -225, 660, 450, ink(0xF6F1E6))
            canvas.context.restoreGState()
            canvas.context.saveGState()
            canvas.context.clip(to: CGRect(x: -302, y: -197, width: 604, height: 394))
            canvas.box(-302, -197, 604, 394, ink(sky))
            canvas.box(-302, -197, 604, 170, ink(ground))
            detail()
            canvas.context.restoreGState()
        }
    }
    card(350, 770, 14, 0xE9B949, 0x9C3D22) { canvas.polygon([(-302, -27), (-120, 120), (60, -27)], ink(0xC65A2E)) }
    card(690, 640, -11, 0xF2A7A0, 0x274690) { canvas.box(-60, -40, 26, 180, white); canvas.polygon([(-34, 130), (150, 0), (-34, 0)], white) }
    card(400, 330, 5, 0x8FD0D8, 0xE8D5A6) {
        canvas.box(-302, -120, 604, 100, ink(0x1C8FA0))
        canvas.box(-210, -70, 300, 150, ink(0xF6F1E6))
        for window in 0..<5 { canvas.box(-190 + CGFloat(window) * 56, -34, 34, 70, ink(0xD8432B)) }
        canvas.box(150, -90, 14, 260, black)
        canvas.box(105, 70, 150, 100, ink(0xD8432B), radius: 10)
        canvas.type("MOTEL", condensed, 48, 180, 103, white, align: .center)
        canvas.type("Postcards we kept", "SignPainter-HouseScriptSemibold", 62, -284, 128, black)
    }
    canvas.grain(0.24)
}

private func swimClub(_ canvas: Canvas) {
    canvas.shade { x, y in
        let wobble = clouds(x * 7, y * 7, 3) - 0.5, shift = clouds(x * 7 + 9, y * 7, 8) - 0.5
        let across = x + wobble * 0.045, up = y + shift * 0.05
        let web = abs(clouds(across * 9 + shift, up * 9 + wobble, 21, octaves: 3) - 0.44)
        var color = blend(rgb(0x0A8FB0), rgb(0x3FC1CF), clouds(x * 2, y * 2, 4) * 1.2)
        color = blend(color, rgb(0xE8FBF5), step(0.035, 0, web) * 0.75)
        for lane in [0.2, 0.8] where abs(across - lane) < 0.045 && up > 0.13 { color = blend(color, rgb(0x0B2A4A), 0.9) }
        for lane in [0.2, 0.8] where abs(across - lane) < 0.12 && abs(up - 0.17) < 0.045 { color = blend(color, rgb(0x0B2A4A), 0.9) }
        return color
    }
    for float in 0..<21 { canvas.box(476, CGFloat(float) * 49 - 8, 48, 43, float % 4 < 2 ? ink(0xE63B2E) : white, radius: 15) }
    canvas.grain(0.18)
}

// MARK: - Electronic

private func midnightTokens(_ canvas: Canvas) {
    canvas.paper(ink(0x08090D))
    let count = 25, size = side / CGFloat(count)
    for row in 0..<count {
        for column in 0..<count {
            let across = Double(column) - 12, up = Double(row) - 12, reach = hypot(across, up)
            let isSlot = abs(across) < 1.6 && abs(up) < 5.4
            let isRim = reach > 8.6 && reach < 10.6
            let isFace = reach <= 7.6 && !isSlot
            let isShine = isFace && across + up > -9.5 && across + up < -6.5
            let color = isRim ? ink(0xFFB000) : isShine ? ink(0xFFE9A8) : isFace ? ink(0xFF5A1F) : ink(0x1B1D27)
            canvas.disc((CGFloat(column) + 0.5) * size, (CGFloat(row) + 0.5) * size, size * 0.4, color)
        }
    }
}

private func glasshouse(_ canvas: Canvas) {
    canvas.shade { x, y in
        func garden(_ x: Double, _ y: Double) -> RGB {
            let mass = clouds(x * 3.2, y * 3.2, 11), leaf = clouds(x * 7, y * 7 + mass * 3, 17)
            var color = blend(rgb(0x06120D), rgb(0x1F5B3A), step(0.3, 0.62, mass))
            color = blend(color, rgb(0x9CC46A), step(0.5, 0.74, leaf) * step(0.4, 0.7, mass))
            return blend(color, rgb(0xDDE9D8), step(0.55, 1.05, y + (mass - 0.5) * 0.7))
        }
        let ripple = sin(x * 210) * 0.011
        var color = garden(x + ripple, y + (clouds(x * 40, y * 3, 2) - 0.5) * 0.05)
        let column = floor(x * 26), row = floor(y * 26)
        for near in -1...1 {
            for above in -1...1 {
                let cell = (Int(column) + near, Int(row) + above)
                guard hash(cell.0, cell.1, 40) > 0.45 else { continue }
                let radius = 0.004 + 0.013 * pow(hash(cell.0, cell.1, 43), 2)
                let across = x - (Double(cell.0) + hash(cell.0, cell.1, 41)) / 26, up = y - (Double(cell.1) + hash(cell.0, cell.1, 42)) / 26
                let reach = hypot(across, up) / radius
                if reach < 1 { color = garden(x - across * 14, y - up * 14) * (0.6 + 0.6 * step(1, 0.2, reach)) + RGB(repeating: 0.3 * step(0.45, 0.1, hypot(across + radius * 0.35, up - radius * 0.4) / radius)) }
            }
        }
        return color
    }
    for bar in [CGFloat(318), 668] { canvas.box(bar, 0, 15, side, ink(0x0A0F0D)) }
    canvas.box(0, 372, side, 15, ink(0x0A0F0D))
    canvas.grain(0.34)
}

private func downhill(_ canvas: Canvas) {
    canvas.paper(ink(0xFF4B12))
    canvas.context.saveGState()
    canvas.context.concatenate(CGAffineTransform(a: 1, b: -0.36, c: 0.2, d: 1, tx: -60, ty: 180))
    for (index, word) in ["DOWN", "HILL", "NO", "HANDS"].enumerated() {
        let y = 660 - CGFloat(index) * 232
        canvas.poster(word, condensed, 60 + (word == "NO" ? 0 : 0), y, word == "NO" ? 420 : 920, 205, index == 2 ? cream : black)
        if word == "NO" { for stripe in 0..<5 { canvas.box(520, y + CGFloat(stripe) * 45, 900, 25, cream) } }
    }
    canvas.context.restoreGState()
}

private func afterHours(_ canvas: Canvas) {
    canvas.paper(ink(0x15151A))
    let lime = ink(0xD7F24B)
    for tick in 0..<60 {
        canvas.moved(500, 500, turn: -CGFloat(tick) * 6) { tick % 5 == 0 ? canvas.box(-9, 320, 18, 90, lime) : canvas.box(-2.5, 380, 5, 30, lime) }
    }
    canvas.moved(500, 500, turn: -127) { canvas.box(-15, -50, 30, 270, lime) }
    canvas.moved(500, 500, turn: -84) { canvas.box(-8, -70, 16, 400, lime) }
    canvas.disc(500, 500, 27, lime)
    canvas.disc(500, 500, 9, ink(0x15151A))
    canvas.type("After Hours", grotesk, 34, 48, 926, lime)
    canvas.type("Vol. 1", grotesk, 34, 952, 926, lime, align: .right)
    canvas.type("Six late versions", grotesk, 34, 48, 50, lime)
    canvas.type("4:14", grotesk, 34, 952, 50, lime, align: .right)
}

// MARK: - Folk

private func lettersNorth(_ canvas: Canvas) {
    canvas.paper(ink(0xEFE6D2))
    canvas.context.saveGState()
    canvas.context.addRect(CGRect(x: 0, y: 0, width: side, height: side))
    canvas.context.addRect(CGRect(x: 46, y: 46, width: 908, height: 908))
    canvas.context.clip(using: .evenOdd)
    for stripe in -12..<26 {
        let x = CGFloat(stripe) * 96
        canvas.polygon([(x, 0), (x + 50, 0), (x + 1050, 1000), (x + 1000, 1000)], stripe % 2 == 0 ? ink(0xC9302C) : ink(0x1F4E8C))
    }
    canvas.context.restoreGState()
    let stamp = CGRect(x: 640, y: 610, width: 250, height: 290)
    canvas.box(stamp.minX, stamp.minY, stamp.width, stamp.height, ink(0xFBF7EC))
    for step in 0...10 {
        for x in [stamp.minX, stamp.maxX] { canvas.disc(x, stamp.minY + CGFloat(step) * 29, 9, ink(0xEFE6D2)) }
        for y in [stamp.minY, stamp.maxY] { canvas.disc(stamp.minX + CGFloat(step) * 25, y, 9, ink(0xEFE6D2)) }
    }
    canvas.box(664, 636, 202, 238, ink(0x2D6A5A))
    canvas.polygon([(664, 690), (735, 800), (775, 742), (808, 786), (866, 690)], ink(0xFBF7EC))
    canvas.box(664, 636, 202, 56, ink(0x17382F))
    canvas.type("NORTH 12", grotesk, 24, 765, 652, ink(0xFBF7EC), align: .center)
    let mark = ink(0x23262B, 0.82)
    canvas.overprint {
        canvas.ring(560, 735, 104, mark, width: 7)
        canvas.ring(560, 735, 70, mark, width: 4)
        canvas.type("14 NOV", "AmericanTypewriter-Bold", 31, 560, 725, mark, align: .center)
        for wave in 0..<5 {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 668, y: 690 + CGFloat(wave) * 24))
            for x in stride(from: CGFloat(668), through: 950, by: 6) { path.addLine(to: CGPoint(x: x, y: 690 + CGFloat(wave) * 24 + sin(x / 24) * 8)) }
            canvas.stroke(path, mark, width: 5)
        }
    }
    canvas.type("Ines Halloway", "AmericanTypewriter", 58, 120, 372, black)
    canvas.type("Letters North", "AmericanTypewriter", 58, 120, 288, black)
    canvas.type("eight songs, by hand", "AmericanTypewriter", 58, 120, 204, black)
    canvas.grain(0.26)
}

private func railway(_ canvas: Canvas) {
    canvas.paper(ink(0x20392B))
    let bone = ink(0xE9DFC7)
    canvas.box(0, 640, side, 360, bone)
    canvas.disc(705, 830, 84, ink(0xD2402B))
    for sleeper in 0..<13 {
        let near = pow(0.74, CGFloat(sleeper)), y = 640 - 700 * near, width = 760 * near
        canvas.box(500 - width, y, width * 2, 88 * near, bone)
    }
    for direction in [CGFloat(-1), 1] {
        canvas.polygon([(500 + direction * 4, 640), (500 + direction * 7, 640), (500 + direction * 470, -20), (500 + direction * 380, -20)], ink(0x20392B))
        canvas.polygon([(500 + direction * 5, 640), (500 + direction * 6, 640), (500 + direction * 446, -20), (500 + direction * 404, -20)], ink(0xD2402B))
    }
    for post in 0..<5 {
        let near = pow(0.6, CGFloat(post)), x = 500 - 440 * near
        canvas.box(x, 640 - 30 * near, 17 * near, 330 * near, ink(0x20392B))
        canvas.box(x - 52 * near, 640 + 246 * near, 120 * near, 13 * near, ink(0x20392B))
    }
    canvas.grain(0.2)
}

private func cloudSurvey(_ canvas: Canvas) {
    canvas.shade { x, y in
        let mass = clouds(x * 2.6 + 3, y * 3.4, 60, octaves: 7), above = clouds(x * 2.6 + 2.93, y * 3.4 + 0.12, 60, octaves: 7)
        let cover = step(0.44, 0.62, mass + (0.45 - abs(y - 0.45)) * 0.22)
        let light = min(max(0.72 + (mass - above) * 3.4, 0.3), 1)
        return blend(blend(rgb(0x1F5FA8), rgb(0x7FB2DC), 1 - y), blend(rgb(0x7C8FA6), rgb(0xFBFAF6), light), cover)
    }
    for line in 1..<4 {
        for other in 1..<4 {
            canvas.box(CGFloat(line) * 250 - 16, CGFloat(other) * 250 - 1.5, 32, 3, white)
            canvas.box(CGFloat(line) * 250 - 1.5, CGFloat(other) * 250 - 16, 3, 32, white)
        }
    }
    canvas.context.setStrokeColor(ink(0xE2341D))
    canvas.context.setLineWidth(5)
    canvas.context.stroke(CGRect(x: 375, y: 375, width: 250, height: 250))
    canvas.type("Cloud Survey", "Menlo-Bold", 29, 48, 928, white)
    canvas.type("Ines Halloway", "Menlo-Bold", 29, 952, 928, white, align: .right)
    canvas.type("Sheet 5 of 5", "Menlo-Bold", 29, 48, 48, white)
    canvas.grain(0.3)
}

// MARK: - R&B and soul

private func hotelStationery(_ canvas: Canvas) {
    canvas.shade { x, y in rgb(0x5A1020) * (0.86 + 0.3 * clouds(x * 1.6, y * 1.6, 7)) * (1 + (noise(x * 380, y * 60, 2) - 0.5) * 0.12) }
    canvas.moved(500, 500, turn: -17) {
        canvas.context.setShadow(offset: CGSize(width: 12, height: -20), blur: 36, color: ink(0, 0.6))
        canvas.ring(0, 372, 82, ink(0xC9A35A), width: 15)
        let fob = CGMutablePath()
        fob.addLines(between: [CGPoint(x: 0, y: 330), CGPoint(x: 205, y: 90), CGPoint(x: 205, y: -200), CGPoint(x: 0, y: -400), CGPoint(x: -205, y: -200), CGPoint(x: -205, y: 90)])
        fob.closeSubpath()
        fob.addEllipse(in: CGRect(x: -23, y: 244, width: 46, height: 46))
        canvas.fill(fob, ink(0xEFE3CB))
        canvas.context.setShadow(offset: .zero, blur: 0, color: nil)
        canvas.type("HOTEL", "Superclarendon-Bold", 44, 0, 128, ink(0x5A1020), kern: 9, align: .center)
        canvas.poster("212", slab, -152, -110, 304, 190, ink(0x5A1020))
        canvas.type("Juno Sable", "Snell Roundhand Bold", 66, 0, -212, ink(0x5A1020), align: .center)
    }
    canvas.grain(0.3)
}

private func stringHallway(_ canvas: Canvas) {
    canvas.paper(ink(0x1B1A2E))
    for (index, swing) in [CGFloat(20), 92, 48, 12].enumerated() {
        let x = 200 + CGFloat(index) * 200
        for line in 0..<15 {
            let share = CGFloat(line) / 7 - 1
            let path = CGMutablePath()
            path.move(to: CGPoint(x: x, y: -10))
            for y in stride(from: CGFloat(0), through: side, by: 10) {
                path.addLine(to: CGPoint(x: x + sin(y / side * .pi * CGFloat(index == 1 ? 1 : index + 1)) * swing * share, y: y))
            }
            canvas.stroke(path, ink(index == 1 ? 0xF26B3A : 0xE8DCC8, abs(share) > 0.98 ? 1 : 0.5), width: abs(share) > 0.98 ? 5 : 2)
        }
    }
    canvas.grain(0.14)
}

private func firstLight(_ canvas: Canvas) {
    canvas.paper(ink(0x4A1C10))
    let rows = [("FIRST", CGFloat(738)), ("LIGHT", 512), ("LAST", 286), ("SONG", 60)]
    for (width, color) in [(CGFloat(92), 0x8C2F14), (62, 0xD9581E), (34, 0xF2A32C)] {
        canvas.context.setLineJoin(.round)
        for (word, y) in rows { canvas.stroke(canvas.lettering(word, slab, in: CGRect(x: 78, y: y, width: 844, height: 178)), ink(color), width: width) }
    }
    for (word, y) in rows { canvas.poster(word, slab, 78, y, 844, 178, ink(0xFBEBCB)) }
    canvas.grain(0.22)
}

private func sevenPiece(_ canvas: Canvas) {
    canvas.paper(ink(0xF3E9D8))
    let heart = CGMutablePath()
    heart.move(to: CGPoint(x: 500, y: 130))
    heart.addCurve(to: CGPoint(x: 110, y: 640), control1: CGPoint(x: 330, y: 270), control2: CGPoint(x: 110, y: 440))
    heart.addCurve(to: CGPoint(x: 500, y: 730), control1: CGPoint(x: 110, y: 900), control2: CGPoint(x: 420, y: 930))
    heart.addCurve(to: CGPoint(x: 890, y: 640), control1: CGPoint(x: 580, y: 930), control2: CGPoint(x: 890, y: 900))
    heart.addCurve(to: CGPoint(x: 500, y: 130), control1: CGPoint(x: 890, y: 440), control2: CGPoint(x: 670, y: 270))
    let hub = CGPoint(x: 470, y: 545), cuts: [CGFloat] = [12, 68, 118, 172, 222, 268, 318]
    let tones = [0xC81E2B, 0xE8542F, 0x8E1330, 0xE98A9A, 0xC81E2B, 0x3A1420, 0xE8542F]
    for index in 0..<7 {
        let start = cuts[index] * .pi / 180, end = (index == 6 ? cuts[0] + 360 : cuts[index + 1]) * .pi / 180, middle = (start + end) / 2
        canvas.moved(cos(middle) * 20, sin(middle) * 20) {
            let wedge = CGMutablePath()
            wedge.move(to: hub)
            wedge.addLine(to: CGPoint(x: hub.x + cos(start) * 900, y: hub.y + sin(start) * 900))
            wedge.addLine(to: CGPoint(x: hub.x + cos(middle) * 1300, y: hub.y + sin(middle) * 1300))
            wedge.addLine(to: CGPoint(x: hub.x + cos(end) * 900, y: hub.y + sin(end) * 900))
            wedge.closeSubpath()
            canvas.context.addPath(wedge)
            canvas.context.clip()
            canvas.fill(heart, ink(tones[index]))
        }
    }
    canvas.grain(0.2)
}

// MARK: - Rock

private func saltAndNeon(_ canvas: Canvas) {
    canvas.shade { x, y in
        let horizon = 0.62
        guard y < horizon else { return RGB(repeating: 0.05 + 0.13 * clouds(x * 2, y * 5, 30) * (1.6 - y)) }
        let depth = 0.09 / (horizon - y + 0.02)
        let swell = clouds(x * 5 * depth + 4, depth * 13, 31, octaves: 6), chop = clouds(x * 22 * depth, depth * 60, 35, octaves: 4)
        let light = step(0.47, 0.72, swell * 0.72 + chop * 0.3)
        let glare = exp(-pow((x - 0.5) / 0.2, 2))
        return RGB(repeating: 0.04 + light * (0.45 + 0.45 * glare)) + rgb(0xFF2D1A) * (light * glare * 0.75)
    }
    for (width, color) in [(CGFloat(80), ink(0xFF2D1A, 0.09)), (52, ink(0xFF2D1A, 0.16)), (30, ink(0xFF3B24, 0.5)), (13, ink(0xFFE3D6))] {
        canvas.context.setLineCap(.round)
        let tube = CGMutablePath()
        tube.move(to: CGPoint(x: 190, y: 700))
        tube.addLine(to: CGPoint(x: 810, y: 700))
        canvas.stroke(tube, color, width: width)
    }
    canvas.grain(0.6)
}

private func wideEnds(_ canvas: Canvas) {
    canvas.paper(ink(0xE8E4DA))
    var top: CGFloat = 944
    for (word, height, width) in [("START", CGFloat(34), CGFloat(110)), ("SMALL", 78, 250), ("END", 216, 500), ("WIDE", 500, 904)] {
        canvas.poster(word, condensed, 48, top - height, width, height, word == "WIDE" ? ink(0x1546C8) : black)
        top -= height + 24
    }
    canvas.type("The Velvet Tides", grotesk, 34, 952, 912, black, align: .right)
    canvas.grain(0.2)
}

// MARK: - Ambient

private func tidalMemory(_ canvas: Canvas) {
    canvas.shade { x, y in
        let level = clouds(x * 2.1 + 5, y * 2.1 + 2, 71, octaves: 3) * 19
        let slope = hypot(
            clouds((x + 0.001) * 2.1 + 5, y * 2.1 + 2, 71, octaves: 3) * 19 - level, clouds(x * 2.1 + 5, (y + 0.001) * 2.1 + 2, 71, octaves: 3) * 19 - level
        )
        let line = abs(level - level.rounded()) / max(slope, 0.004)
        let isIndex = Int(level.rounded()) % 4 == 0
        let ground = level < 7.6 ? rgb(0xBFD3D6) : rgb(0xEEF0EA)
        return blend(rgb(0x17414C), ground, step(isIndex ? 1.9 : 0.6, isIndex ? 3.1 : 1.8, line))
    }
    canvas.box(48, 48, 330, 118, ink(0x17414C))
    canvas.type("Tidal Memory", grotesk, 34, 72, 113, white)
    canvas.type("Pale Harbour", grotesk, 34, 72, 71, white)
}

private func snowFerries(_ canvas: Canvas) {
    canvas.shade { x, y in
        let fog = clouds(x * 2, y * 4, 81), sea = step(0.335, 0.3, y)
        let sky = blend(rgb(0xD5DADC), rgb(0xBAC2C6), step(0.3, 1, y + (fog - 0.5) * 0.4))
        return blend(sky, rgb(0x8C999F) * (0.9 + 0.22 * clouds(x * 9, y * 70, 83)), sea * 0.75)
    }
    let hull = ink(0x47535A)
    canvas.polygon([(505, 344), (520, 312), (775, 312), (800, 344)], hull)
    canvas.box(545, 344, 210, 22, ink(0x5E6A70))
    canvas.box(585, 366, 135, 17, ink(0x5E6A70))
    canvas.box(655, 383, 28, 34, ink(0xB5402F))
    for window in 0..<11 { canvas.box(555 + CGFloat(window) * 17, 351, 9, 7, ink(0xF7E7B0)) }
    for flake in 0..<620 {
        let near = pow(hash(flake, 3, 90), 5)
        canvas.disc(CGFloat(hash(flake, 1, 90)) * side, CGFloat(hash(flake, 2, 90)) * side, 1.6 + near * 13, ink(0xFFFFFF, 0.92 - near * 0.5))
    }
    canvas.grain(0.26)
}

private func platformZero(_ canvas: Canvas) {
    canvas.shade { x, y in rgb(0x0B2E8A) * (0.94 + 0.12 * clouds(x * 1.5, y * 1.5, 5) + 0.1 * (y - 0.5)) }
    let zero = CGMutablePath()
    zero.addPath(CGPath(roundedRect: CGRect(x: 275, y: 235, width: 450, height: 660), cornerWidth: 225, cornerHeight: 225, transform: nil))
    zero.addPath(CGPath(roundedRect: CGRect(x: 405, y: 365, width: 190, height: 400), cornerWidth: 95, cornerHeight: 95, transform: nil))
    canvas.fill(zero, ink(0xF4F4EF))
    canvas.box(0, 104, side, 9, ink(0xF4F4EF))
    canvas.type("Platform Zero", "DINAlternate-Bold", 46, 56, 44, ink(0xF4F4EF))
    canvas.type("Night Orchard", "DINAlternate-Bold", 46, 944, 44, ink(0xF4F4EF), align: .right)
    canvas.grain(0.1)
}

// MARK: - House

private func rooftopSeason(_ canvas: Canvas) {
    canvas.paper(ink(0xF7C21A))
    let red = ink(0xD8321F)
    canvas.circular("ROOFTOP SEASON ROOFTOP SEASON ", condensed, 140, radius: 372, red)
    canvas.circular("KIKO AMAREL KIKO AMAREL ", condensed, 96, radius: 268, red, from: 8)
    canvas.disc(500, 500, 236, black)
    for groove in 0..<7 { canvas.ring(500, 500, 178 + CGFloat(groove) * 8, ink(0x34343A), width: 2) }
    canvas.disc(500, 500, 165, ink(0x1D8A5B))
    canvas.type("SIDE A", condensed, 42, 500, 572, cream, align: .center)
    canvas.type("33⅓", condensed, 42, 500, 396, cream, align: .center)
    canvas.disc(500, 500, 15, ink(0xF7C21A))
}

private func tillMorning(_ canvas: Canvas) {
    canvas.shade { x, y in blend(rgb(0x0B0A12), rgb(0x3A1B12), step(0.75, 0.1, y) * 0.8 + (clouds(x * 2, y * 2, 12) - 0.5) * 0.4) }
    canvas.context.setBlendMode(.screen)
    let lamps = [0xFF9A2E, 0xFFB65C, 0xE8371E, 0xFFD9A0, 0x2E8F86]
    for lamp in 0..<46 {
        let x = CGFloat(hash(lamp, 1, 14)) * 1100 - 50, y = 150 + CGFloat(hash(lamp, 2, 14)) * 560, radius = 22 + CGFloat(pow(hash(lamp, 3, 14), 2)) * 92
        let color = lamps[lamp % lamps.count]
        canvas.disc(x, y, radius, ink(color, 0.34))
        canvas.ring(x, y, radius - 2, ink(color, 0.3), width: 4)
    }
    canvas.context.setBlendMode(.normal)
    canvas.box(0, 0, side, 92, ink(0x08070B))
    canvas.box(0, 92, side, 7, ink(0x3B3238))
    canvas.box(690, 0, 58, side, ink(0x08070B))
    canvas.box(748, 0, 6, side, ink(0x3B3238))
    canvas.box(66, 730, 520, 170, ink(0x0A0A0A), radius: 12)
    canvas.type("33  MORNING", "DINCondensed-Bold", 106, 326, 780, ink(0xFFAE2B), kern: 3, align: .center)
    canvas.grain(0.5)
}

// MARK: - Hip-hop

private func kitchenTable(_ canvas: Canvas) {
    canvas.paper(ink(0xF5F1E8))
    let cloth = ink(0x1E5A46, 0.5)
    for stripe in 0..<7 {
        canvas.box(CGFloat(stripe) * 154 - 20, 0, 77, side, cloth)
        canvas.box(0, CGFloat(stripe) * 154 - 20, side, 77, cloth)
    }
    canvas.moved(500, 500, turn: -7) {
        canvas.context.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: ink(0, 0.35))
        canvas.box(-330, -150, 660, 300, ink(0xF4C430), radius: 8)
        canvas.context.setShadow(offset: .zero, blur: 0, color: nil)
        canvas.poster("KITCHEN", condensed, -296, 12, 592, 108, black)
        canvas.poster("TABLE", condensed, -296, -118, 400, 108, black)
        canvas.type("LOW", condensed, 57, 126, -50, black)
        canvas.type("LANTERN", condensed, 40, 126, -114, black)
    }
    canvas.grain(0.24)
}

private func voicemails(_ canvas: Canvas) {
    canvas.shade { x, y in rgb(0x2A2B2D) * (0.92 + 0.2 * y + (noise(x * 330, y * 330, 6) - 0.5) * 0.16) }
    canvas.box(130, 330, 420, 540, ink(0x120506), radius: 20)
    let bars: [(CGFloat, CGFloat, CGFloat, CGFloat, Bool)] = [
        (230, 772, 220, 36, true), (230, 582, 220, 36, true), (230, 392, 220, 36, true),
        (456, 622, 36, 146, true), (456, 432, 36, 146, true), (188, 622, 36, 146, false), (188, 432, 36, 146, false),
    ]
    for (x, y, width, height, isLit) in bars {
        canvas.context.setShadow(offset: .zero, blur: isLit ? 44 : 0, color: isLit ? ink(0xFF2A1A, 0.9) : nil)
        canvas.box(x, y, width, height, isLit ? ink(0xFF3A26) : ink(0x2A0B0B), radius: 9)
    }
    canvas.context.setShadow(offset: .zero, blur: 0, color: nil)
    for row in 0..<9 { for column in 0..<5 { canvas.disc(650 + CGFloat(column) * 55, 364 + CGFloat(row) * 59, 13, ink(0x0E0E0F)) } }
    for (index, word) in ["SAVED", "VOICEMAILS"].enumerated() {
        let y = 194 - CGFloat(index) * 92, width: CGFloat = index == 0 ? 290 : 530
        canvas.moved(130, y, turn: index == 0 ? 0.8 : -0.5) {
            canvas.box(0, 0, width, 74, ink(0x1450A8), radius: 3)
            canvas.type(word, "AvenirNext-Medium", 50, width / 2, 19, white, kern: 10, align: .center)
        }
    }
    canvas.grain(0.22)
}

// MARK: - Jazz

private func cornerTable(_ canvas: Canvas) {
    let paper = rgb(0xF0EADB), dark = rgb(0x14161A)
    canvas.shade { x, y in
        guard y > 0.36 else { return rgb(0xD9601F) }
        let tone = halftone(x, y, cells: 105, angle: 45) { x, y in
            let reach = hypot(x - 0.6, y - 0.7), angle = atan2(y - 0.7, x - 0.6)
            let light = 0.5 + 0.5 * cos(angle - 2.3)
            if reach < 0.165 { return 0.06 + 0.3 * step(0.05, 0.0, abs(reach - 0.12)) * light }
            if reach < 0.19 { return 0.95 }
            if reach < 0.225 { return 0.45 + 0.4 * light }
            if abs(y - 0.7) < 0.035 && x > 0.8 && x < 0.9 { return 0.9 }
            if reach < 0.31 { return 0.78 - 0.4 * light * step(0.3, 0.22, reach) }
            if reach < 0.33 { return 0.55 + 0.4 * light }
            let shade = step(0.32, 0.46, hypot(x - 0.64, y - 0.65))
            return (0.1 + 0.22 * clouds(x * 2, y * 26, 3)) * shade
        }
        return blend(paper, dark, tone)
    }
    canvas.type("corner table", grotesk, 152, 40, 196, cream, kern: -7)
    canvas.type("otto lind trio", grotesk, 78, 46, 76, black, kern: -3)
}

private func threeMicrophones(_ canvas: Canvas) {
    canvas.paper(ink(0xF2ECDF))
    canvas.overprint {
        for (index, color) in [0xF2B51D, 0xE2472C, 0x2A62A8].enumerated() {
            let x = 290 + CGFloat(index) * 210, y = 560 + CGFloat(index == 1 ? 60 : 0)
            canvas.box(x - 145, y - 210, 290, 480, ink(color), radius: 145)
            canvas.box(x - 13, -10, 26, y - 190, ink(color))
        }
    }
    for index in 0..<3 {
        let x = 290 + CGFloat(index) * 210, y = 560 + CGFloat(index == 1 ? 60 : 0)
        for slot in 0..<5 {
            let width: CGFloat = slot == 4 ? 120 : 180
            canvas.box(x - width / 2, y - 10 + CGFloat(slot) * 48, width, 15, ink(0xF2ECDF), radius: 7)
        }
    }
    canvas.grain(0.2)
}

// MARK: - Compilations

private func goldenHour(_ canvas: Canvas) {
    canvas.paper(ink(0xD9A02B))
    let names = ["Marlow Vane", "Juno Sable", "The Velvet Tides", "Ines Halloway", "Mira Solene", "Sunday Motel", "Coral Arcade"]
    for (index, name) in names.enumerated() {
        let y = 800 - CGFloat(index) * 97
        canvas.type(name, grotesk, 96, 42, y, black, kern: -5)
    }
    canvas.box(48, 916, 904, 7, black)
    canvas.type("Golden Hour Sessions", grotesk, 34, 48, 938, black)
    canvas.type("2026", grotesk, 34, 952, 938, black, align: .right)
    canvas.box(48, 158, 904, 7, black)
    canvas.disc(888, 88, 52, ink(0xE8432A))
    canvas.type("Seven rooms, one take", grotesk, 34, 48, 74, black)
    canvas.grain(0.2)
}
