import Foundation
import SwiftUI

public nonisolated struct ServerMix: Hashable, Sendable {
    public struct Tint: Hashable, Sendable {
        public let red: Double
        public let green: Double
        public let blue: Double

        public init?(hex: String) {
            guard hex.utf8.count == 6, hex.allSatisfy(\.isHexDigit), let value = Int(hex, radix: 16) else { return nil }
            self.init(value)
        }

        fileprivate init(_ value: Int) {
            self.init(
                red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255
            )
        }

        private init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        public var color: Color { Color(red: red, green: green, blue: blue) }

        public var contrastWithWhite: Double {
            func linear(_ value: Double) -> Double {
                value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            let luminance = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
            return 1.05 / (luminance + 0.05)
        }

        public var readable: Tint {
            var tint = self
            while tint.contrastWithWhite < Self.minimumContrast {
                tint = Tint(
                    red: tint.red * Self.darkening, green: tint.green * Self.darkening, blue: tint.blue * Self.darkening
                )
            }
            return tint
        }

        public var vivid: Tint {
            let strongest = max(red, green, blue)
            guard strongest > 0 else { return self }
            let lift = Self.vividStrength / strongest
            return Tint(red: red * lift, green: green * lift, blue: blue * lift)
        }

        public static let minimumContrast = 6.0
        private static let darkening = 0.95
        private static let vividStrength = 0.85
    }

    public let kind: String
    public let slot: String
    public let date: Date
    public let label: String?
    public let systemImage: String
    public let tint: Tint

    public var isListenBrainz: Bool { kind == Self.listenBrainzKind }

    public init?(comment: String?) {
        guard let comment else { return nil }
        let lines = comment.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        if let descriptor = lines.first(where: { $0.hasPrefix(Self.descriptorPrefix) }) {
            self.init(descriptor: descriptor, lines: lines)
        } else {
            self.init(listenBrainz: lines)
        }
    }

    private init?(descriptor: String, lines: [String]) {
        let fields = descriptor.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        guard fields.count == Self.descriptorFields, !fields[1].isEmpty, fields[1] != Self.controlKind,
              let date = Self.day(fields[3]), Int(fields[5]) != nil else { return nil }
        kind = fields[1]
        slot = fields[2]
        self.date = date

        if let button = lines.first(where: { $0.hasPrefix(Self.buttonPrefix) }).flatMap(Button.init(line:)) {
            label = button.label
            systemImage = Self.symbols[button.glyph] ?? Self.unknownSymbol
            tint = button.tint.readable
        } else {
            let look = Self.looks[kind == Self.timeOfDayKind ? slot : kind] ?? Self.genericLook
            label = nil
            systemImage = look.systemImage
            tint = look.tint
        }
    }

    private init?(listenBrainz lines: [String]) {
        guard let date = Self.importDay(lines) ?? Self.generationDay(lines) else { return nil }
        kind = Self.listenBrainzKind
        slot = ""
        self.date = date
        label = nil
        systemImage = Self.listenBrainzLook.systemImage
        tint = Self.listenBrainzLook.tint
    }

    public func freshness(on now: Date = .now) -> String {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        return switch days {
        case ...0: String(localized: "Updated today")
        case 1: String(localized: "Updated yesterday")
        default: String(localized: "Updated \(date.formatted(.dateTime.day().month()))")
        }
    }

    // MARK: - Format

    private struct Button {
        let glyph: String
        let tint: Tint
        let label: String?

        init?(line: String) {
            let fields = line.split(separator: ":", maxSplits: 4, omittingEmptySubsequences: false)
            guard fields.count >= 4, let tint = Tint(hex: String(fields[3])) else { return nil }
            glyph = fields[2].lowercased()
            self.tint = tint
            let text = fields.count == 5 ? fields[4].trimmingCharacters(in: .whitespaces) : ""
            label = text.isEmpty ? nil : text
        }
    }

    private static func day(_ text: String) -> Date? {
        let fields = text.split(separator: "-", omittingEmptySubsequences: false).map { Int($0) }
        guard fields.count == 3, let year = fields[0], let month = fields[1], let day = fields[2] else { return nil }
        return Self.day(year: year, month: month, day: day)
    }

    private static func day(year: Int, month: Int, day: Int) -> Date? {
        let components = DateComponents(calendar: Calendar(identifier: .gregorian), year: year, month: month, day: day)
        return components.isValidDate ? components.date : nil
    }

    private static func importDay(_ lines: [String]) -> Date? {
        guard let source = lines.first, source.hasPrefix(importPrefix), source.contains(listenBrainzPlaylist),
              let updated = lines.first(where: { $0.hasPrefix(updatePrefix) }) else { return nil }
        return ISO8601DateFormatter().date(from: String(updated.dropFirst(updatePrefix.count)))
    }

    private static func generationDay(_ lines: [String]) -> Date? {
        guard let line = lines.first, line.hasPrefix(generationPrefix), line.contains(generationMarker) else { return nil }
        let fields = line.dropFirst(generationPrefix.count).split(separator: " ")
        guard fields.count > 3, let day = Int(fields[1]), let month = months.firstIndex(of: String(fields[2])),
              let year = Int(fields[3]) else { return nil }
        return Self.day(year: year, month: month + 1, day: day)
    }

    private static let importPrefix = "Imported from playlist "
    private static let listenBrainzPlaylist = "listenbrainz.org/playlist/"
    private static let updatePrefix = "Updated on: "
    private static let generationPrefix = "Jams generated on "
    private static let generationMarker = " recommendations generated on "
    private static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    static let listenBrainzKind = "listenbrainz"

    private static let descriptorPrefix = "nb1:"
    private static let descriptorFields = 6
    private static let buttonPrefix = "nbui1:btn:"
    private static let controlKind = "control"
    static let timeOfDayKind = "timeofday"

    // MARK: - Look

    private struct Look {
        let systemImage: String
        let tint: Tint

        init(_ systemImage: String, _ value: Int) {
            self.systemImage = systemImage
            tint = Tint(value)
        }
    }

    private static let looks: [String: Look] = [
        "morning": Look("sunrise", 0x8A4B2A),
        "afternoon": Look("sun.max", 0x7A5A1E),
        "evening": Look("sunset", 0x7A2F3D),
        "night": Look("moon", 0x26305E),
        "rediscover": Look("clock.arrow.circlepath", 0x1F5C57),
        "newmusic": Look("sparkles", 0x4A3A8C),
        "onrepeat": Look("repeat", 0x1F4E79),
        "essentials": Look("heart", 0x6B5516),
        "discovery": Look("safari", 0x24603F),
        "genreradio": Look("shuffle", 0x355B2E),
        "artistradio": Look("dot.radiowaves.left.and.right", 0x8A3B22),
        "dailymix": Look("waveform", 0x54307A),
        "wrapped": Look("gift", 0x7A2A6A),
        "loved": Look("heart", 0x7A2A45),
        "decade": Look("calendar", 0x5A4A3C),
        "neverplayed": Look("circle.dashed", 0x3E4C5C),
        "blend": Look("person.2", 0x4B3F72),
    ]
    private static let listenBrainzLook = Look("headphones", 0x353070)
    private static let genericLook = Look(unknownSymbol, 0x45454F)
    private static let unknownSymbol = "music.note"

    private static let symbols = [
        "sunrise": "sunrise", "sun": "sun.max", "sunset": "sunset", "moon": "moon",
        "sparkles": "sparkles", "compass": "safari", "heart": "heart", "star": "star",
        "repeat": "repeat", "radio": "dot.radiowaves.left.and.right", "shuffle": "shuffle",
        "clock": "clock.arrow.circlepath", "gift": "gift", "waveform": "waveform",
    ]
}
