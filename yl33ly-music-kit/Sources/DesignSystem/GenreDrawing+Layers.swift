import SwiftUI

private typealias Knot = GenreKnot

extension GenreDrawing {
    static let boltShape = Draw.blob([
        Knot(70, -4, 0.7), Knot(54, 40, 0.2), Knot(96, 30, 0.6), Knot(28, 108, 0.04), Knot(46, 62, 0.2), Knot(2, 68, 0.6)
    ])

    static let guitarLayers: [Path] = {
        let body = Draw.blob([
            Knot(24, 28, 0.8), Knot(38, 48), Knot(43, 60, 0.5), Knot(57, 60, 0.5), Knot(66, 54), Knot(84, 42, 0.8), Knot(82, 66),
            Knot(76, 80), Knot(102, 92), Knot(94, 130), Knot(50, 124), Knot(2, 130), Knot(-2, 90), Knot(24, 80), Knot(20, 58)
        ])
        let neck = Draw.blob([Knot(43.5, -4, 0.2), Knot(56.5, -4, 0.2), Knot(57, 40), Knot(60, 74, 0.4), Knot(40, 74, 0.4), Knot(43, 40)])
        let head = Draw.blob([
            Knot(44, 6, 0.6), Knot(40, -8), Knot(38, -28), Knot(54, -40), Knot(74, -36), Knot(62, -22), Knot(60, -6), Knot(56, 6, 0.6)
        ])
        let pegs = Draw.union([Draw.circle(37, -4, 4.6), Draw.circle(35.5, -14, 4.6), Draw.circle(38, -24, 4.6)])
        let pickups = Draw.pill(50, 81, 30, 9).union(Draw.pill(50, 97, 32, 9))
        return [body.subtracting(pickups), Draw.union([neck, head, pegs])]
    }()

    static let flyingGuitarLayers: [Path] = {
        let body = Draw.blob([
            Knot(50, 40, 0.6), Knot(64, 52), Knot(82, 96), Knot(98, 112, 0.9), Knot(80, 124, 0.9), Knot(62, 96), Knot(50, 84),
            Knot(38, 96), Knot(20, 124, 0.9), Knot(2, 112, 0.9), Knot(18, 96), Knot(36, 52)
        ])
        let neck = Draw.blob([Knot(45, -4, 0.2), Knot(55, -4, 0.2), Knot(57, 40), Knot(56, 60, 0.4), Knot(44, 60, 0.4), Knot(43, 40)])
        let head = Draw.blob([Knot(45, 6, 0.6), Knot(34, -14), Knot(42, -40, 0.8), Knot(50, -22), Knot(62, -46, 0.8), Knot(66, -14), Knot(55, 6, 0.6)])
        let pickups = Draw.pill(50, 64, 21, 7.5).union(Draw.pill(50, 76, 21, 7.5))
        return [body.subtracting(pickups), neck.union(head).subtracting(pickups)]
    }()

    static let crownLayers: [Path] = {
        let spikes = Draw.blob([
            Knot(-30, 14, 0.55), Knot(4, 14), Knot(28, 46, 0.12), Knot(30, 4), Knot(60, -34, 0.45), Knot(72, 8), Knot(72, 42, 0.12),
            Knot(94, 14), Knot(130, -4, 0.5), Knot(112, 44), Knot(102, 88), Knot(50, 74), Knot(4, 94), Knot(-4, 48)
        ])
        let counters = Draw.union([
            Draw.blob([Knot(-4, 28, 0.3), Knot(26, 58, 0.6), Knot(12, 66, 0.6)]),
            Draw.blob([Knot(57, -4, 0.2), Knot(60, 28), Knot(60, 54, 0.7), Knot(40, 54, 0.7), Knot(44, 26)]),
            Draw.blob([Knot(108, 16, 0.3), Knot(94, 62, 0.6), Knot(74, 56, 0.6)])
        ])
        let band = Draw.ribbon([(0, 84), (50, 58), (104, 82)], width: 24)
        let drips = Draw.union([
            Draw.ribbon([(24, 80), (23, 108)], width: 11), Draw.ribbon([(47, 76), (47, 96)], width: 9), Draw.ribbon([(80, 78), (81, 118)], width: 13)
        ])
        return [spikes.subtracting(counters), band.union(drips)]
    }()

    static let houseLayers: [Path] = {
        let walls = Draw.blob([Knot(8, 40), Knot(50, 6), Knot(92, 40), Knot(104, 112), Knot(50, 116), Knot(-4, 112)])
        let cone = Draw.circle(50, 70, 23)
        let roof = Draw.blob([
            Knot(-26, 58), Knot(-8, 28), Knot(34, -14), Knot(66, -14), Knot(108, 28), Knot(126, 58), Knot(104, 66),
            Knot(84, 38), Knot(56, 16), Knot(44, 16), Knot(16, 38), Knot(-4, 66)
        ])
        return [walls.subtracting(cone), Draw.circle(50, 70, 16).subtracting(Draw.circle(50, 70, 5)), roof]
    }()

    static let speakerLayers: [Path] = {
        let cabinet = Draw.blob([
            Knot(8, -6, 0.7), Knot(50, -2), Knot(92, -6, 0.7), Knot(84, 50), Knot(94, 110, 0.7), Knot(50, 106), Knot(6, 110, 0.7), Knot(16, 50)
        ])
        let holes = Draw.circle(50, 23, 13).union(Draw.circle(50, 69, 27))
        let cone = Draw.circle(50, 69, 20).subtracting(Draw.circle(50, 69, 11))
        return [cabinet.subtracting(holes), Draw.circle(50, 23, 6.5), cone, Draw.circle(50, 69, 6)]
    }()

    static let waveLayers: [Path] = {
        func wave(height: CGFloat, length: CGFloat, shift: CGFloat, width: CGFloat) -> Path {
            Draw.ribbon(stride(from: -8, through: 128, by: 4).map { x in
                (x, 50 - height * sin((x - shift) / length * 2 * .pi))
            }, width: width)
        }
        return [wave(height: 26, length: 68, shift: 22, width: 8), wave(height: 44, length: 68, shift: -4, width: 19)]
    }()

    static let cassetteLayers: [Path] = {
        let shell = Draw.blob([
            Knot(-6, 14, 0.5), Knot(50, 20), Knot(106, 14, 0.5), Knot(100, 50), Knot(106, 88, 0.5), Knot(50, 84), Knot(-6, 88, 0.5), Knot(0, 50)
        ])
        let window = Draw.pill(50, 47, 68, 30)
        let reels = Draw.union([28.0, 72.0].map { Draw.star($0, 47, tips: 6, outer: 12, inner: 8, softness: 0.8).subtracting(Draw.circle($0, 47, 4)) })
        let foot = Draw.blob([Knot(18, 92, 0.6), Knot(28, 68, 0.8), Knot(72, 68, 0.8), Knot(82, 92, 0.6), Knot(50, 88)])
        let tape = Draw.ribbon([(24, 84), (6, 116), (46, 122), (56, 92), (84, 100), (96, 124)], width: 5)
        return [tape, shell.subtracting(window), reels, foot]
    }()

    static let hornLayers: [Path] = {
        let bell = Draw.blob([
            Knot(-6, 34, 0.9), Knot(30, 40), Knot(56, 22), Knot(66, -8, 0.8), Knot(80, 50), Knot(66, 108, 0.8), Knot(56, 78), Knot(30, 60), Knot(-6, 66, 0.9)
        ])
        let near = Draw.ribbon([(84, 24), (100, 50), (84, 76)], width: 9)
        let far = Draw.ribbon([(98, 4), (126, 50), (98, 96)], width: 9)
        return [bell, Draw.oval(66, 50, 9, 36), near, far]
    }()

    static let heartLayers: [Path] = {
        func heart(_ x: CGFloat, _ y: CGFloat, _ scale: CGFloat, _ tilt: Double) -> Path {
            Draw.blob([
                Knot(0, -22, 0.15), Knot(14, -56), Knot(62, -52), Knot(62, 4), Knot(4, 58, 0.3), Knot(-60, 6), Knot(-62, -52), Knot(-14, -56)
            ]).applying(CGAffineTransform(translationX: x, y: y).rotated(by: tilt * .pi / 180).scaledBy(x: scale, y: scale))
        }
        return [heart(60, 50, 1.04, 12), heart(14, 84, 0.5, -18)]
    }()

    static let vinylLayers: [Path] = {
        let grooves = Draw.union([
            Draw.arc(50, 50, radius: 31, from: -80, to: 10, width: 2.6), Draw.arc(50, 50, radius: 40, from: -70, to: 0, width: 2.6),
            Draw.arc(50, 50, radius: 31, from: 110, to: 190, width: 2.6), Draw.arc(50, 50, radius: 40, from: 100, to: 170, width: 2.6)
        ])
        let label = Draw.circle(50, 50, 20).subtracting(Draw.circle(50, 50, 5))
        let arm = Draw.ribbon([(98, -10), (108, 40), (74, 58)], width: 7).union(Draw.pill(75, 58, 20, 12, tilt: -28))
        return [Draw.circle(50, 50, 52).subtracting(grooves).subtracting(Draw.circle(50, 50, 5)), label, arm]
    }()

    static let smileyLayers: [Path] = {
        let face = Draw.blob([
            Knot(50, -14), Knot(108, -8), Knot(108, 50), Knot(100, 92), Knot(84, 92), Knot(80, 122, 0.9), Knot(68, 122, 0.9), Knot(64, 98),
            Knot(44, 98), Knot(40, 112, 0.9), Knot(28, 112, 0.9), Knot(24, 92), Knot(-6, 84), Knot(-8, 50), Knot(-8, -8)
        ])
        let eyes = Draw.oval(34, 32, 6.5, 13, tilt: 6).union(Draw.oval(66, 32, 6.5, 13, tilt: -6))
        let smile = Draw.blob([Knot(10, 50, 0.3), Knot(28, 74), Knot(72, 74), Knot(90, 50, 0.3), Knot(78, 92), Knot(22, 92)])
        return [face.subtracting(eyes).subtracting(smile)]
    }()

    static let moonLayers: [Path] = {
        let crescent = Draw.circle(56, 44, 50).subtracting(Draw.circle(80, 26, 42))
        let cloud = Draw.union([
            Draw.circle(28, 84, 17), Draw.circle(52, 72, 23), Draw.circle(78, 84, 17), Draw.pill(53, 91, 84, 22)
        ])
        return [crescent, cloud]
    }()

    static let cocktailLayers: [Path] = {
        let glass = Draw.blob([
            Knot(-8, 6, 0.6), Knot(50, 12), Knot(108, 6, 0.6), Knot(84, 46), Knot(55, 60), Knot(54, 88), Knot(88, 108, 0.9), Knot(50, 104),
            Knot(12, 108, 0.9), Knot(46, 88), Knot(45, 60), Knot(16, 46)
        ])
        let drink = Draw.blob([Knot(14, 20, 0.5), Knot(50, 26), Knot(86, 20, 0.5), Knot(68, 36), Knot(32, 36)])
        let straw = Draw.ribbon([(48, 34), (74, 8), (82, -24)], width: 6)
        return [glass.subtracting(drink), straw.union(Draw.circle(52, 30, 11)).subtracting(Draw.circle(49, 31, 3.4))]
    }()

    static let mirrorBallLayers: [Path] = {
        let ball = Draw.circle(50, 56, 48)
        let meridians = Draw.union([13.0, 32.0].map { Draw.oval(50, 56, $0, 49).strokedPath(StrokeStyle(lineWidth: 2.8)) })
        let parallels = Draw.union([
            Draw.ribbon([(4, 26), (50, 40), (96, 26)], width: 2.8), Draw.ribbon([(0, 44), (50, 62), (100, 44)], width: 2.8),
            Draw.ribbon([(0, 64), (50, 84), (100, 64)], width: 2.8), Draw.ribbon([(8, 84), (50, 102), (92, 84)], width: 2.8)
        ])
        return [Draw.ribbon([(50, 8), (54, -10), (48, -30)], width: 5), ball.subtracting(meridians).subtracting(parallels), Draw.pill(50, 8, 20, 11)]
    }()

    static let headphoneLayers: [Path] = {
        let band = Draw.ribbon([(8, 76), (-8, 6), (50, -20), (108, 6), (92, 76)], width: 14)
        let cups = Draw.union([
            Draw.blob([Knot(-8, 44), Knot(20, 38), Knot(28, 74), Knot(24, 108), Knot(-4, 106), Knot(-14, 76)]),
            Draw.blob([Knot(108, 44), Knot(80, 38), Knot(72, 74), Knot(76, 108), Knot(104, 106), Knot(114, 76)])
        ])
        let pads = Draw.oval(27, 74, 7, 25, tilt: -4).union(Draw.oval(73, 74, 7, 25, tilt: 4))
        return [band, pads, cups]
    }()

    static let flameLayers: [Path] = {
        let outer = Draw.blob([
            Knot(58, -24, 0.1), Knot(56, 14), Knot(94, 22), Knot(108, 82), Knot(72, 112), Knot(28, 112), Knot(-8, 88), Knot(2, 44),
            Knot(16, 24, 0.2), Knot(24, 50, 0.9), Knot(36, 40), Knot(30, 6)
        ])
        let inner = Draw.blob([
            Knot(60, 34, 0.1), Knot(60, 58), Knot(86, 72), Knot(78, 112), Knot(28, 112), Knot(18, 80), Knot(28, 62, 0.2), Knot(38, 76, 0.9), Knot(46, 60)
        ])
        return [outer, inner]
    }()

    static let safetyPinLayers: [Path] = {
        let coil = Draw.circle(8, 52, 13).strokedPath(StrokeStyle(lineWidth: 8))
        let upper = Draw.ribbon([(10, 39), (46, 26), (92, 40)], width: 8)
        let lower = Draw.ribbon([(10, 65), (52, 92), (92, 58)], width: 7)
        let clasp = Draw.blob([Knot(74, 26), Knot(104, 26), Knot(114, 50), Knot(104, 74), Knot(80, 72), Knot(86, 50)])
        return [lower.union(coil), upper, clasp]
    }()

    static let microphoneLayers: [Path] = {
        let handle = Draw.blob([Knot(28, 40, 0.5), Knot(72, 40, 0.5), Knot(62, 84), Knot(62, 130, 0.8), Knot(38, 130, 0.8), Knot(38, 84)])
        let mesh = Draw.union([
            Draw.ribbon([(26, 4), (50, 14), (74, 4)], width: 3), Draw.ribbon([(22, 17), (50, 28), (78, 17)], width: 3),
            Draw.ribbon([(38, -8), (32, 14), (38, 34)], width: 3), Draw.ribbon([(62, -8), (68, 14), (62, 34)], width: 3)
        ])
        let ball = Draw.oval(50, 13, 30, 29).subtracting(mesh)
        let collar = Draw.ribbon([(21, 34), (50, 48), (79, 34)], width: 11)
        return [handle.subtracting(Draw.pill(50, 74, 8, 18)), ball, collar]
    }()

    static let flowerLayers: [Path] = {
        func petals(_ reach: CGFloat, _ width: CGFloat, turn: Double) -> Path {
            Draw.union((0..<6).map { step in
                let angle = (Double(step) * 60 + turn) * .pi / 180
                return Draw.oval(50 + reach * cos(angle), 50 + reach * sin(angle), reach * 0.86, width, tilt: Double(step) * 60 + turn)
            })
        }
        return [petals(33, 15, turn: 30), petals(26, 14, turn: 0), Draw.circle(50, 50, 11)]
    }()

    static let starLayers: [Path] = [
        Draw.star(56, 46, tips: 5, outer: 72, inner: 33, softness: 0.6),
        Draw.star(8, 92, tips: 5, outer: 36, inner: 17, softness: 0.6)
    ]

    static let butterflyLayers: [Path] = {
        func wings(_ knots: [Knot]) -> Path {
            Draw.blob(knots).union(Draw.blob(knots.map { Knot(100 - $0.point.x, $0.point.y, $0.softness) }))
        }
        let upper = wings([Knot(50, 54, 0.2), Knot(54, 14), Knot(84, -16), Knot(116, -4), Knot(108, 44), Knot(76, 62)])
        let lower = wings([Knot(50, 50, 0.2), Knot(78, 54), Knot(104, 70), Knot(90, 112), Knot(68, 98), Knot(58, 78)])
        let spots = Draw.oval(84, 20, 8, 12, tilt: 30).union(Draw.oval(16, 20, 8, 12, tilt: -30))
        let trunk = Draw.ribbon([(50, 30), (50, 84)], width: 8)
            .union(Draw.ribbon([(50, 30), (46, 6), (34, -4)], width: 3.5)).union(Draw.ribbon([(50, 30), (54, 6), (66, -4)], width: 3.5))
        return [lower, upper.subtracting(spots), trunk]
    }()
}
