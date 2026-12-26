import CoreGraphics
import DesignSystem
import SwiftUI
import Testing

struct CoverWashTests {
    @Test func twoDistinctColorsGiveTwoWashes() async throws {
        let washes = await CoverAccent.washes(from: [try image([(1, 0, 0), (1, 0, 0), (0, 0, 1)])])
        try #require(washes.count == 2)
        let first = washes[0].resolve(in: EnvironmentValues())
        let second = washes[1].resolve(in: EnvironmentValues())
        #expect(first.red > first.blue)
        #expect(second.blue > second.red)
    }

    @Test func colorsAreGatheredAcrossCovers() async throws {
        let washes = await CoverAccent.washes(from: [try image([(1, 0, 0)]), try image([(0, 1, 0)])])
        #expect(washes.count == 2)
    }

    @Test func similarColorsGiveOneWash() async throws {
        let washes = await CoverAccent.washes(from: [try image([(1, 0, 0), (1, 0.4, 0)])])
        #expect(washes.count == 1)
    }

    @Test func grayCoversGiveNoWash() async throws {
        #expect(await CoverAccent.washes(from: [try image([(0.5, 0.5, 0.5)])]).isEmpty)
        #expect(await CoverAccent.washes(from: []).isEmpty)
    }

    private func image(_ stripes: [(CGFloat, CGFloat, CGFloat)]) throws -> CGImage {
        let side = 96
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let width = CGFloat(side) / CGFloat(stripes.count)
        for (index, stripe) in stripes.enumerated() {
            context.setFillColor(red: stripe.0, green: stripe.1, blue: stripe.2, alpha: 1)
            context.fill(CGRect(x: CGFloat(index) * width, y: 0, width: width, height: CGFloat(side)))
        }
        return try #require(context.makeImage())
    }
}
