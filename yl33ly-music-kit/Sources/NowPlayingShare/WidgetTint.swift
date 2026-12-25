import Foundation

public struct WidgetTint: Codable, Sendable, Hashable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public static let brandTop = WidgetTint(red: 0.32157, green: 0.32157, blue: 0.34118)
    public static let brandBottom = WidgetTint(red: 0.07843, green: 0.07843, blue: 0.08627)
    public static let brand = WidgetTint(red: 0.17255, green: 0.17255, blue: 0.18039)

    public static let neutralSaturation = 0.12
    public static let minimumSaturation = 0.75
    public static let deepSaturationGain = 0.05
    public static let saturationBoost = 1.35
    public static let saturationRescue = 2.5
    public static let brightnessBoost = 1.6
    public static let maximumBrightness = 0.95
    public static let minimumBrightness = 0.18
    public static let lightMinimumBrightness = 0.8
    public static let gradientLift = 0.06
    public static let gradientDrop = -0.1
    public static let surfaceDrop = -0.16
    public static let gradientHold = 0.3
    public static let minimumContrast = 4.5
    public static let darkInkBias = 1.6
    private static let brightnessStep = 0.02

    public var vivid: WidgetTint {
        let (hue, saturation, brightness) = hsb
        guard saturation >= Self.neutralSaturation else {
            return WidgetTint(
                hue: hue, saturation: saturation,
                brightness: min(max(brightness, Self.minimumBrightness), Self.maximumBrightness)
            )
        }
        let floor = min(Self.minimumSaturation, saturation * Self.saturationRescue)
        return WidgetTint(
            hue: hue,
            saturation: min(max(saturation * Self.saturationBoost, floor), 1),
            brightness: min(max(brightness * Self.brightnessBoost, Self.minimumBrightness), Self.maximumBrightness)
        )
    }

    public var light: WidgetTint {
        let (hue, saturation, brightness) = vivid.hsb
        return WidgetTint(hue: hue, saturation: saturation, brightness: max(brightness, Self.lightMinimumBrightness))
    }

    public var legible: WidgetTint {
        let (hue, saturation, brightness) = vivid.hsb
        let isNeutral = saturation < Self.neutralSaturation
        var base = WidgetTint(
            hue: isNeutral ? hue : Self.warmed(hue),
            saturation: isNeutral ? saturation : min(saturation + Self.deepSaturationGain, 1),
            brightness: brightness
        )
        while base.contrastWithWhite < Self.minimumContrast, base.hsb.brightness > 0 {
            base = base.brightened(by: -Self.brightnessStep)
        }
        return base
    }

    public var prefersDarkInk: Bool {
        let light = light
        return light.contrastWithBlack >= light.contrastWithWhite * Self.darkInkBias
    }

    public var surface: WidgetTint {
        prefersDarkInk ? light : legible
    }

    public static func warmed(_ hue: Double) -> Double {
        switch hue {
        case orange...yellow: orange + (hue - orange) * (amber - orange) / (yellow - orange)
        case yellow...lime: amber + (hue - yellow) * (lime - amber) / (lime - yellow)
        default: hue
        }
    }

    private static let orange = 30.0 / 360
    private static let amber = 40.0 / 360
    private static let yellow = 60.0 / 360
    private static let lime = 90.0 / 360

    public var luminance: Double {
        func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    public var contrastWithWhite: Double {
        1.05 / (luminance + 0.05)
    }

    public var contrastWithBlack: Double {
        (luminance + 0.05) / 0.05
    }

    public func brightened(by amount: Double) -> WidgetTint {
        let (hue, saturation, brightness) = hsb
        return WidgetTint(hue: hue, saturation: saturation, brightness: min(max(brightness + amount, 0), 1))
    }

    public var hsb: (hue: Double, saturation: Double, brightness: Double) {
        let maximum = max(red, green, blue)
        let minimum = min(red, green, blue)
        let delta = maximum - minimum
        let saturation = maximum > 0 ? delta / maximum : 0
        guard delta > 0 else { return (0, saturation, maximum) }
        var hue: Double
        switch maximum {
        case red: hue = (green - blue) / delta
        case green: hue = (blue - red) / delta + 2
        default: hue = (red - green) / delta + 4
        }
        hue /= 6
        if hue < 0 { hue += 1 }
        return (hue, saturation, maximum)
    }

    public init(hue: Double, saturation: Double, brightness: Double) {
        let sector = (hue - hue.rounded(.down)) * 6
        let index = Int(sector.rounded(.down)) % 6
        let fraction = sector - sector.rounded(.down)
        let p = brightness * (1 - saturation)
        let q = brightness * (1 - saturation * fraction)
        let t = brightness * (1 - saturation * (1 - fraction))
        switch index {
        case 0: self.init(red: brightness, green: t, blue: p)
        case 1: self.init(red: q, green: brightness, blue: p)
        case 2: self.init(red: p, green: brightness, blue: t)
        case 3: self.init(red: p, green: q, blue: brightness)
        case 4: self.init(red: t, green: p, blue: brightness)
        default: self.init(red: brightness, green: p, blue: q)
        }
    }
}
