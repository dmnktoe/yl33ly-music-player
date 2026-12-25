#if os(macOS)
import CoreGraphics
import CoreImage
import LibraryStore
import yl33lyMusicCore
import Observation
import SwiftUI
import Tokens

nonisolated struct CoverPalette: Equatable, Sendable {
    var colors: [Color]
    var base: Color
    var isColorful: Bool

    static let neutral = CoverPalette(
        colors: [Color(white: 0.92), Color(white: 0.7), Color(white: 0.85), Color(white: 0.6)],
        base: Color(white: 0.5), isColorful: false
    )

    var accent: Color { colors.first ?? Palette.accent }

    nonisolated static func make(from image: CGImage) -> CoverPalette {
        let side = 24
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return .neutral }

        struct Bucket { var weight = 0.0, r = 0.0, g = 0.0, b = 0.0 }
        var buckets = [Bucket](repeating: Bucket(), count: 12)
        var sum = (r: 0.0, g: 0.0, b: 0.0)
        let count = Double(side * side)
        for index in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[index]) / 255, g = Double(pixels[index + 1]) / 255, b = Double(pixels[index + 2]) / 255
            sum.r += r; sum.g += g; sum.b += b
            let (hue, saturation, brightness) = hsb(r, g, b)
            guard saturation > 0.18, brightness > 0.15 else { continue }
            let weight = saturation * saturation * brightness
            let slot = min(11, Int(hue * 12))
            buckets[slot].weight += weight
            buckets[slot].r += r * weight; buckets[slot].g += g * weight; buckets[slot].b += b * weight
        }
        let base = Color(red: sum.r / count, green: sum.g / count, blue: sum.b / count)

        let strong = buckets.filter { $0.weight > 0.6 }.sorted { $0.weight > $1.weight }.prefix(4)
        guard !strong.isEmpty else {
            var neutral = CoverPalette.neutral
            neutral.base = base
            return neutral
        }
        var colors = strong.map { bucket in
            glowing(bucket.r / bucket.weight, bucket.g / bucket.weight, bucket.b / bucket.weight)
        }
        let first = colors[0]
        while colors.count < 3 {
            colors.append(colors.count == 1 ? first.mix(with: .white, by: 0.35) : first.mix(with: base, by: 0.4))
        }
        return CoverPalette(colors: colors, base: base, isColorful: true)
    }

    private static let saturationBoost = 1.25
    private static let saturationRescue = 2.2
    private static let minimumSaturation = 0.7
    private static let minimumBrightness = 0.8

    private nonisolated static func glowing(_ r: Double, _ g: Double, _ b: Double) -> Color {
        let (hue, saturation, brightness) = hsb(r, g, b)
        let vivid = max(saturation * saturationBoost, min(minimumSaturation, saturation * saturationRescue))
        return Color(hue: hue, saturation: min(1, vivid), brightness: max(minimumBrightness, brightness))
    }

    private nonisolated static func hsb(_ r: Double, _ g: Double, _ b: Double) -> (Double, Double, Double) {
        let maximum = max(r, g, b), minimum = min(r, g, b), delta = maximum - minimum
        guard delta > 0.0001 else { return (0, 0, maximum) }
        var hue: Double
        switch maximum {
        case r: hue = ((g - b) / delta).truncatingRemainder(dividingBy: 6)
        case g: hue = (b - r) / delta + 2
        default: hue = (r - g) / delta + 4
        }
        hue /= 6
        if hue < 0 { hue += 1 }
        return (hue, delta / maximum, maximum)
    }
}

nonisolated final class CoverTreatment: Sendable {
    let id: String
    let image: CGImage
    let palette: CoverPalette
    let ambient: CGImage?

    private static let context = CIContext(options: [.cacheIntermediates: false])

    init(id: String, image: CGImage, includesAmbience: Bool) {
        self.id = id
        self.image = image
        palette = CoverPalette.make(from: image)
        guard includesAmbience, palette.isColorful else {
            ambient = nil
            return
        }
        let side: CGFloat = 24
        let sample = CIImage(cgImage: image).transformed(
            by: CGAffineTransform(scaleX: side / CGFloat(image.width), y: side / CGFloat(image.height))
        )
        let blur = sample.clampedToExtent().applyingGaussianBlur(sigma: side / 5)
        ambient = Self.context.createCGImage(blur, from: CGRect(x: 0, y: 0, width: side, height: side))
    }
}

@Observable
final class CoverTint {
    struct Cover: Equatable {
        let id: String
        let image: CGImage
        let order: Int
    }

    private(set) var treatment: CoverTreatment?
    private(set) var cover: Cover?
    var wantsCover = false
    var palette: CoverPalette { treatment?.palette ?? .neutral }

    private let includesAmbience: Bool
    private let cache = NSCache<NSString, CoverTreatment>()
    @ObservationIgnored private weak var source: CoverArtCache?
    @ObservationIgnored private var request = 0
    @ObservationIgnored private var order = 0

    init(includesAmbience: Bool = false) {
        self.includesAmbience = includesAmbience
        cache.countLimit = 96
        cache.totalCostLimit = 4 * 1024 * 1024
    }

    func update(coverID: String?, covers: CoverArtCache) async {
        guard !Task.isCancelled else { return }
        request += 1
        let current = request
        if source !== covers {
            source = covers
            cache.removeAllObjects()
            treatment = nil
            cover = nil
        }
        guard let coverID else {
            treatment = nil
            cover = nil
            return
        }
        let needsCover = wantsCover && cover?.id != coverID
        guard treatment?.id != coverID || needsCover else { return }

        let fallback = Task {
            try await Task.sleep(for: .milliseconds(250))
            if !Task.isCancelled, current == request, treatment?.id != coverID {
                treatment = nil
                cover = nil
            }
        }
        defer { fallback.cancel() }
        let loaded = await withTaskCancellationHandler {
            async let large = needsCover ? await Self.large(id: coverID, covers: covers) : nil
            let resolved = await resolve(id: coverID, covers: covers)
            return (treatment: resolved, cover: await large)
        } onCancel: {
            fallback.cancel()
        }
        guard !Task.isCancelled, current == request else { return }
        treatment = loaded.treatment
        if needsCover {
            order += 1
            cover = loaded.cover.map { Cover(id: coverID, image: $0, order: order) }
        } else if cover?.id != coverID {
            cover = nil
        }
    }

    private func resolve(id: String, covers: CoverArtCache) async -> CoverTreatment? {
        if let known = cache.object(forKey: id as NSString) { return known }
        guard let thumbnail = try? await covers.image(id: id, size: .thumbnail) else { return nil }
        let result = await Self.extract(id: id, image: thumbnail, includesAmbience: includesAmbience)
        cache.setObject(result, forKey: id as NSString, cost: thumbnail.bytesPerRow * thumbnail.height)
        return result
    }

    @concurrent
    private nonisolated static func large(id: String, covers: CoverArtCache) async -> CGImage? {
        if let cached = covers.cachedImage(id: id, size: .large) { return cached }
        return try? await covers.image(id: id, size: .large)
    }

    @concurrent
    private nonisolated static func extract(id: String, image: CGImage, includesAmbience: Bool) async -> CoverTreatment {
        CoverTreatment(id: id, image: image, includesAmbience: includesAmbience)
    }
}
#endif
