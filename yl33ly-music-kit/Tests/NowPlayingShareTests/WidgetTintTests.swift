import NowPlayingShare
import Testing

@Suite("Widget tint")
struct WidgetTintTests {
    private static let hues = (0..<36).map { Double($0) / 36 }
    private static let levels = [0.2, 0.5, 0.95]

    @Test("White text stays readable on every legible tint")
    func whiteTextStaysReadable() {
        for hue in Self.hues {
            for level in Self.levels {
                let tint = WidgetTint(hue: hue, saturation: 0.9, brightness: level).legible
                #expect(tint.contrastWithWhite >= WidgetTint.minimumContrast)
            }
        }
    }

    @Test("The chosen ink stays readable on every surface")
    func inkStaysReadable() {
        for hue in Self.hues {
            for level in Self.levels {
                let tint = WidgetTint(hue: hue, saturation: 0.9, brightness: level)
                let contrast = tint.prefersDarkInk ? tint.surface.contrastWithBlack : tint.surface.contrastWithWhite
                #expect(contrast >= WidgetTint.minimumContrast)
            }
        }
    }

    @Test("A bright colour keeps its brightness and takes dark ink")
    func brightColourTakesDarkInk() {
        let yellow = WidgetTint(hue: 55.0 / 360, saturation: 0.8, brightness: 0.95)
        #expect(yellow.prefersDarkInk)
        #expect(yellow.surface.hsb.brightness >= 0.9)
        #expect(abs(yellow.surface.hsb.hue - 55.0 / 360) < 0.01)
    }

    @Test("A muted green becomes a fresh green, not moss")
    func mutedGreenBecomesFresh() {
        let grass = WidgetTint(hue: 78.0 / 360, saturation: 0.4, brightness: 0.45)
        #expect(grass.prefersDarkInk)
        #expect(grass.surface.hsb.saturation >= WidgetTint.minimumSaturation - 0.01)
        #expect(grass.surface.hsb.brightness >= WidgetTint.lightMinimumBrightness - 0.01)
    }

    @Test("A deep colour takes white ink")
    func deepColourTakesWhiteInk() {
        let blue = WidgetTint(hue: 225.0 / 360, saturation: 0.85, brightness: 0.9)
        #expect(!blue.prefersDarkInk)
        #expect(blue.surface.hsb.saturation >= 0.9)
    }

    @Test("A pale colour gains saturation")
    func paleColourGainsSaturation() {
        let pale = WidgetTint(hue: 0.6, saturation: 0.4, brightness: 0.9).vivid
        #expect(pale.hsb.saturation >= WidgetTint.minimumSaturation - 0.01)
    }

    @Test("Grey stays grey")
    func greyStaysGrey() {
        let grey = WidgetTint(hue: 0, saturation: 0, brightness: 0.6)
        #expect(grey.vivid.hsb.saturation == 0)
        #expect(grey.legible.hsb.saturation == 0)
    }

    @Test("Yellow darkens to amber, not olive")
    func yellowDarkensToAmber() {
        let yellow = WidgetTint(hue: 55.0 / 360, saturation: 0.8, brightness: 0.95).legible
        #expect(yellow.hsb.hue < 42.0 / 360)
        #expect(yellow.hsb.hue > 30.0 / 360)
    }
}
