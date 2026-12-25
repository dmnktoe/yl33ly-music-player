import Foundation
import SwiftUI
import Tokens

public nonisolated struct Changelog: Sendable, Hashable {
    public nonisolated enum Platform: Sendable, Hashable {
        case mac
        case mobile

        #if os(macOS)
        public static let current = Platform.mac
        #else
        public static let current = Platform.mobile
        #endif
    }

    public nonisolated enum Kind: Sendable, Hashable, CaseIterable {
        case new
        case fix
        case faster

        public var title: String {
            switch self {
            case .new: String(localized: "New")
            case .fix: String(localized: "Fixes")
            case .faster: String(localized: "Faster")
            }
        }

        public var systemImage: String {
            switch self {
            case .new: "sparkles"
            case .fix: "wrench.and.screwdriver.fill"
            case .faster: "bolt.fill"
            }
        }

        public var tint: Color {
            switch self {
            case .new: Palette.control
            case .fix: .orange
            case .faster: .green
            }
        }

        public var isHighlight: Bool { self == .new }

        init?(heading: String) {
            switch heading.lowercased() {
            case "what’s new", "what's new", "features": self = .new
            case "fixes", "bug fixes": self = .fix
            case "faster", "performance improvements": self = .faster
            default: return nil
            }
        }
    }

    public nonisolated struct Entry: Sendable, Hashable, Identifiable {
        public let id: Int
        public let kind: Kind
        public let text: String

        public var styled: AttributedString { Changelog.styled(text) }

        public var systemImage: String {
            let words = text.lowercased()
            return Self.symbols.first { $0.keywords.contains { words.contains($0) } }?.symbol ?? kind.systemImage
        }

        private static let symbols: [(keywords: [String], symbol: String)] = [
            (["watch"], "applewatch"),
            (["widget"], "square.grid.2x2.fill"),
            (["iphone", "ipad"], "iphone"),
            (["release notes", "what’s new", "what's new"], "newspaper.fill"),
            (["miniplayer"], "pip.fill"),
            (["menu bar"], "menubar.rectangle"),
            (["app icon"], "app.fill"),
            (["lyrics"], "quote.bubble.fill"),
            (["radio", "station"], "dot.radiowaves.left.and.right"),
            (["equalizer"], "slider.vertical.3"),
            (["volume"], "speaker.wave.2.fill"),
            (["statistic"], "chart.bar.fill"),
            (["endless mix", "mix"], "infinity"),
            (["queue"], "list.bullet"),
            (["playlist"], "music.note.list"),
            (["search"], "magnifyingglass"),
            (["download", "offline"], "arrow.down.circle.fill"),
            (["appearance", "dark", "colour", "color", "accent"], "paintpalette.fill"),
            (["favorite", "favourite"], "heart.fill"),
            (["shuffle"], "shuffle"),
            (["sidebar"], "sidebar.left"),
            (["settings"], "gearshape.fill"),
            (["home"], "house.fill"),
            (["artist"], "music.mic"),
            (["genre"], "music.quarternote.3"),
            (["disc"], "opticaldisc.fill"),
            (["album", "cover"], "square.stack.fill"),
            (["server", "sync"], "arrow.triangle.2.circlepath"),
            (["play", "pause"], "play.fill"),
            (["song", "track"], "music.note"),
        ]
    }

    public nonisolated struct Section: Sendable, Hashable, Identifiable {
        public let kind: Kind
        public let entries: [Entry]

        public var id: Kind { kind }

        public static func grouping(_ entries: [Entry]) -> [Section] {
            Kind.allCases.compactMap { kind in
                let matching = entries.filter { $0.kind == kind }
                return matching.isEmpty ? nil : Section(kind: kind, entries: matching)
            }
        }
    }

    public nonisolated struct Release: Sendable, Hashable, Identifiable {
        public let version: String
        public let date: Date?
        public let summary: String?
        public let entries: [Entry]

        public var id: String { version }

        public var sections: [Section] { Section.grouping(entries) }

        public var styledSummary: AttributedString? { summary.map(Changelog.styled) }
    }

    public let releases: [Release]

    public static let bundled: Changelog = {
        guard let url = Bundle.main.url(forResource: "CHANGELOG", withExtension: "md"),
              let markdown = try? String(contentsOf: url, encoding: .utf8)
        else { return Changelog(markdown: "", platform: .current) }
        return Changelog(markdown: markdown, platform: .current)
    }()

    public init(markdown: String, platform: Platform) {
        var releases: [Release] = []
        var draft: Draft?
        var kind: Kind?
        var nextID = 0

        func finish() {
            guard let draft, !draft.entries.isEmpty else { return }
            releases.append(Release(version: draft.version, date: draft.date, summary: draft.summary, entries: draft.entries))
        }

        for line in markdown.split(whereSeparator: \.isNewline) {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("### ") {
                kind = Kind(heading: String(line.dropFirst(4)))
            } else if line.hasPrefix("## ") {
                finish()
                draft = Draft(heading: line.dropFirst(3))
                kind = nil
            } else if line.hasPrefix("* ") || line.hasPrefix("- ") {
                guard let kind, let text = Self.entryText(line.dropFirst(2), platform: platform) else { continue }
                draft?.entries.append(Entry(id: nextID, kind: kind, text: text))
                nextID += 1
            } else if !line.hasPrefix("#"), !line.isEmpty, kind == nil, var current = draft {
                current.summary = current.summary.map { "\($0) \(line)" } ?? line
                draft = current
            }
        }
        finish()
        self.releases = releases
    }

    public func release(_ version: String) -> Release? {
        releases.first { $0.version == version }
    }

    public func unseen(installed version: String, lastSeen: String?) -> [Release] {
        guard let lastSeen, !lastSeen.isEmpty else { return release(version).map { [$0] } ?? [] }
        return releases.filter { Self.isNewer($0.version, than: lastSeen) && !Self.isNewer($0.version, than: version) }
    }

    static func isNewer(_ version: String, than other: String) -> Bool {
        version.compare(other, options: .numeric) == .orderedDescending
    }

    static func styled(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }

    // MARK: - Parsing

    private nonisolated struct Draft {
        var version: String
        var date: Date?
        var summary: String?
        var entries: [Entry] = []

        init(heading: Substring) {
            if heading.hasPrefix("["), let end = heading.firstIndex(of: "]") {
                version = String(heading[heading.index(after: heading.startIndex)..<end])
            } else {
                version = String(heading.prefix { $0 != " " })
            }
            if heading.hasSuffix(")"), let open = heading.lastIndex(of: "(") {
                date = Self.date(heading[heading.index(after: open)...].dropLast())
            }
        }

        private static func date(_ text: Substring) -> Date? {
            let parts = text.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3 else { return nil }
            let calendar = Calendar(identifier: .gregorian)
            return DateComponents(calendar: calendar, year: parts[0], month: parts[1], day: parts[2], hour: 12).date
        }
    }

    private static let macScopes: Set<String> = ["mac", "macos"]
    private static let mobileScopes: Set<String> = ["ios", "iphone and ipad", "iphone", "ipad"]

    private static func entryText(_ body: Substring, platform: Platform) -> String? {
        var body = body
        if body.hasPrefix("**"), let close = body.range(of: ":**") {
            let scope = body[body.index(body.startIndex, offsetBy: 2)..<close.lowerBound]
            if !scope.contains("**") {
                let name = scope.lowercased()
                if macScopes.contains(name), platform != .mac { return nil }
                if mobileScopes.contains(name), platform != .mobile { return nil }
                body = body[close.upperBound...]
            }
        }
        var text = body.trimmingCharacters(in: .whitespaces)
        while text.hasSuffix("))"),
              let reference = text.range(of: " ([", options: .backwards),
              text[reference.upperBound...].contains("](") {
            text = text[..<reference.lowerBound].trimmingCharacters(in: .whitespaces)
        }
        guard let first = text.first else { return nil }
        let firstWord = text.prefix { !$0.isWhitespace }
        if !firstWord.contains(where: \.isUppercase) {
            text = first.uppercased() + text.dropFirst()
        }
        return text
    }
}
