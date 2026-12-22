#if os(macOS)
import AppKit
import SwiftUI
import Testing
@testable import MacFeature

struct NowPlayingTests {
    @Test(arguments: [0.0, 0.02, 0.5, 0.98, 1.0])
    func grayscaleRemainsNeutral(_ white: Double) throws {
        let gray = CGColor(gray: CGFloat(white), alpha: 1)
        let treatment = try CoverTreatment(id: "gray", image: artwork([gray]), includesAmbience: true)
        #expect(!treatment.palette.isColorful)
        #expect(treatment.ambient == nil)
    }

    @Test func colorfulCoverProducesDistinctStopsAndSmallAmbientImage() throws {
        let image = try artwork([
            CGColor(srgbRed: 1, green: 0.1, blue: 0, alpha: 1),
            CGColor(srgbRed: 0, green: 0.8, blue: 0.4, alpha: 1),
            CGColor(srgbRed: 0.2, green: 0, blue: 1, alpha: 1),
        ])
        let treatment = CoverTreatment(id: "color", image: image, includesAmbience: true)
        #expect(treatment.palette.isColorful)
        #expect(Set(treatment.palette.colors.prefix(3)).count == 3)
        #expect(treatment.ambient?.width == 24)
        #expect(treatment.ambient?.height == 24)
        let plain = CoverTreatment(id: "color", image: image, includesAmbience: false)
        #expect(plain.ambient == nil)
        #expect(plain.palette == treatment.palette)
    }

    @MainActor
    @Test func toolbarSeekingClampsToTrackBounds() {
        let control = ScrubberControl(frame: NSRect(x: 0, y: 0, width: 120, height: 11))
        control.toolbar = .init(accent: .systemOrange, increasedContrast: true, motion: false)
        var sought: TimeInterval?
        control.onSeek = { sought = $0 }
        control.duration = 90
        control.position = 85
        #expect(control.accessibilityPerformIncrement())
        #expect(sought == 90)
        control.position = 4
        #expect(control.accessibilityPerformDecrement())
        #expect(sought == 0)
    }

    private func artwork(_ colors: [CGColor]) throws -> CGImage {
        let context = try #require(CGContext(
            data: nil, width: 96, height: 96, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let width = 96 / colors.count
        for (index, color) in colors.enumerated() {
            context.setFillColor(color)
            context.fill(CGRect(x: index * width, y: 0, width: width, height: 96))
        }
        return try #require(context.makeImage())
    }
}
#endif
