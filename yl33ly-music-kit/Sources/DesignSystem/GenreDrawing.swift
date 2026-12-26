import SwiftUI

struct GenrePose {
    var share: CGFloat = 0.86
    var anchor = UnitPoint(x: 0.69, y: 0.52)
    var tilt = Angle.degrees(-10)
    var focus = UnitPoint(x: 0.62, y: 0.3)
}

enum GenreDrawing: String, CaseIterable {
    case bolt, sparkle
    case guitar, flyingGuitar, crown, house, speaker, wave, cassette, horn, hearts, vinyl
    case smiley, moon, cocktail, mirrorBall, headphones, flame, safetyPin, microphone, flower, spiral, star, butterfly

    typealias Draw = GenreOutline

    var pose: GenrePose {
        switch self {
        case .guitar: GenrePose(share: 0.86, anchor: UnitPoint(x: 0.61, y: 0.56), tilt: .degrees(42), focus: UnitPoint(x: 0.62, y: 0.28))
        case .flyingGuitar: GenrePose(share: 0.86, anchor: UnitPoint(x: 0.62, y: 0.54), tilt: .degrees(42), focus: UnitPoint(x: 0.6, y: 0.2))
        case .crown: GenrePose(share: 0.7, anchor: UnitPoint(x: 0.66, y: 0.54), tilt: .degrees(-9), focus: UnitPoint(x: 0.7, y: 0.35))
        case .microphone: GenrePose(share: 0.88, anchor: UnitPoint(x: 0.66, y: 0.54), tilt: .degrees(34), focus: UnitPoint(x: 0.6, y: 0.2))
        case .safetyPin: GenrePose(share: 0.96, anchor: UnitPoint(x: 0.66, y: 0.5), tilt: .degrees(-38))
        case .wave: GenrePose(share: 0.8, anchor: UnitPoint(x: 0.68, y: 0.5), tilt: .degrees(-12))
        case .horn: GenrePose(share: 0.8, anchor: UnitPoint(x: 0.62, y: 0.5), tilt: .degrees(-14))
        case .cassette: GenrePose(share: 0.88, anchor: UnitPoint(x: 0.69, y: 0.5), tilt: .degrees(-14))
        case .butterfly: GenrePose(share: 0.84, anchor: UnitPoint(x: 0.67, y: 0.52), tilt: .degrees(18))
        case .house: GenrePose(share: 0.72, anchor: UnitPoint(x: 0.66, y: 0.54), tilt: .degrees(-9))
        case .star: GenrePose(share: 0.72, anchor: UnitPoint(x: 0.68, y: 0.5), tilt: .degrees(-12))
        case .hearts: GenrePose(share: 0.74, anchor: UnitPoint(x: 0.67, y: 0.52), tilt: .degrees(-4))
        case .headphones: GenrePose(share: 0.72, anchor: UnitPoint(x: 0.66, y: 0.46), tilt: .degrees(-14))
        default: GenrePose()
        }
    }

    var layers: [Path] {
        switch self {
        case .bolt: [Self.boltShape]
        case .sparkle: [Draw.star(50, 50, tips: 4, outer: 56, inner: 13, softness: 0.06)]
        case .guitar: Self.guitarLayers
        case .flyingGuitar: Self.flyingGuitarLayers
        case .crown: Self.crownLayers
        case .house: Self.houseLayers
        case .speaker: Self.speakerLayers
        case .wave: Self.waveLayers
        case .cassette: Self.cassetteLayers
        case .horn: Self.hornLayers
        case .hearts: Self.heartLayers
        case .vinyl: Self.vinylLayers
        case .smiley: Self.smileyLayers
        case .moon: Self.moonLayers
        case .cocktail: Self.cocktailLayers
        case .mirrorBall: Self.mirrorBallLayers
        case .headphones: Self.headphoneLayers
        case .flame: Self.flameLayers
        case .safetyPin: Self.safetyPinLayers
        case .microphone: Self.microphoneLayers
        case .flower: Self.flowerLayers
        case .spiral: [Draw.spiral(50, 50, turns: 2.4, radius: 50, width: 15)]
        case .star: Self.starLayers
        case .butterfly: Self.butterflyLayers
        }
    }
}

struct GenreLayerShape: Shape {
    let path: Path

    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 100
        return path.applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: scale, y: scale))
    }
}
