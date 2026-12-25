import Foundation
import Testing
@testable import yl33lyMusicCore

@Suite("Changelog")
struct ChangelogTests {
    private static let markdown = """
    # Changelog

    ## [1.3.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.2.0...v1.3.0) (2026-12-25)


    ### What’s New

    * **macos:** redesign the MiniPlayer around the cover ([#411](https://github.com/dmnktoe/yl33ly-music-player/issues/411)) ([4fa9d79](https://github.com/dmnktoe/yl33ly-music-player/commit/4fa9d79))
    * **ios:** show covers in the widgets ([#409](https://github.com/dmnktoe/yl33ly-music-player/issues/409)) ([4d19cc6](https://github.com/dmnktoe/yl33ly-music-player/commit/4d19cc6))
    * **playback:** keep similar songs playing with an endless mix ([#342](https://github.com/dmnktoe/yl33ly-music-player/issues/342)) ([55c60c0](https://github.com/dmnktoe/yl33ly-music-player/commit/55c60c0))


    ### Fixes

    * don't queue songs again that already played ([#350](https://github.com/dmnktoe/yl33ly-music-player/issues/350)) ([ab781ab](https://github.com/dmnktoe/yl33ly-music-player/commit/ab781ab))


    ### Maintenance

    * **macos:** tidy the build ([#351](https://github.com/dmnktoe/yl33ly-music-player/issues/351)) ([87b7dba](https://github.com/dmnktoe/yl33ly-music-player/commit/87b7dba))

    ## [1.2.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.1.0...v1.2.0) (2026-12-24)


    ### Faster

    * **macos:** scroll the toolbar title smoothly ([#389](https://github.com/dmnktoe/yl33ly-music-player/issues/389)) ([da5059f](https://github.com/dmnktoe/yl33ly-music-player/commit/da5059f))

    ## [1.1.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.0.0...v1.1.0) (2026-12-17)

    A small update, and the first one to arrive through **Check for Updates…**.

    ### What’s New

    * **Mac:** the server page opens with a header
    * **iPhone and iPad:** radio starts without stalling the interface
    * iPhone widgets refresh sooner

    ## 1.0.0 (2026-12-17)

    The first release.

    ### Features

    * **Library:** a local mirror of the server
    """

    private let mac = Changelog(markdown: markdown, platform: .mac)
    private let mobile = Changelog(markdown: markdown, platform: .mobile)

    @Test("Releases keep their order, version and date")
    func releases() throws {
        #expect(mac.releases.map(\.version) == ["1.3.0", "1.2.0", "1.1.0", "1.0.0"])
        let date = try #require(mac.releases.first?.date)
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        #expect(parts.year == 2026)
        #expect(parts.month == 12)
        #expect(parts.day == 25)
        #expect(mac.release("1.0.0")?.date != nil)
        #expect(mac.release("2.0.0") == nil)
    }

    @Test("Each app sees its own entries and the shared ones, without links or scopes")
    func platforms() throws {
        let macTexts = try #require(mac.release("1.3.0")).entries.map(\.text)
        #expect(macTexts == [
            "Redesign the MiniPlayer around the cover",
            "Keep similar songs playing with an endless mix",
            "Don't queue songs again that already played",
        ])
        let mobileTexts = try #require(mobile.release("1.3.0")).entries.map(\.text)
        #expect(mobileTexts == [
            "Show covers in the widgets",
            "Keep similar songs playing with an endless mix",
            "Don't queue songs again that already played",
        ])
        #expect(mac.release("1.1.0")?.entries.map(\.text) == ["The server page opens with a header", "iPhone widgets refresh sooner"])
        #expect(mobile.release("1.1.0")?.entries.map(\.text) == [
            "Radio starts without stalling the interface", "iPhone widgets refresh sooner",
        ])
    }

    @Test("Sections follow the headings, hidden headings stay out")
    func sections() throws {
        let release = try #require(mac.release("1.3.0"))
        #expect(release.sections.map { $0.kind } == [.new, .fix])
        #expect(release.sections.first?.entries.count == 2)
        #expect(mac.release("1.2.0")?.sections.map { $0.kind } == [.faster])
        #expect(mac.release("1.0.0")?.sections.map { $0.kind } == [.new])
        #expect(Set(mac.releases.flatMap(\.entries).map(\.id)).count == mac.releases.flatMap(\.entries).count)
    }

    @Test("A release without entries for the app is left out")
    func emptyReleases() {
        #expect(mobile.releases.map(\.version) == ["1.3.0", "1.1.0", "1.0.0"])
        #expect(Changelog(markdown: "", platform: .mac).releases.isEmpty)
    }

    @Test("The summary is the paragraph under the version")
    func summaries() {
        #expect(mac.release("1.1.0")?.summary == "A small update, and the first one to arrive through **Check for Updates…**.")
        #expect(mac.release("1.3.0")?.summary == nil)
    }

    @Test("Entries pick a symbol from their words, and the symbol of their kind without a known word")
    func symbols() throws {
        let entries = try #require(mac.release("1.3.0")).entries
        #expect(entries.map(\.systemImage) == ["pip.fill", "infinity", "list.bullet"])
        #expect(entries.map(\.kind.isHighlight) == [true, true, false])
        #expect(mac.release("1.1.0")?.entries.first?.systemImage == "arrow.triangle.2.circlepath")
        #expect(mac.release("1.2.0")?.entries.first?.systemImage == Changelog.Kind.faster.systemImage)
    }

    @Test("Unseen releases lie after the last seen version, up to the installed one")
    func unseen() {
        #expect(mac.unseen(installed: "1.3.0", lastSeen: "1.1.0").map(\.version) == ["1.3.0", "1.2.0"])
        #expect(mac.unseen(installed: "1.2.0", lastSeen: "1.1.0").map(\.version) == ["1.2.0"])
        #expect(mac.unseen(installed: "1.3.0", lastSeen: "1.3.0").isEmpty)
        #expect(mac.unseen(installed: "1.2.0", lastSeen: "1.3.0").isEmpty)
        #expect(mac.unseen(installed: "1.3.0", lastSeen: nil).map(\.version) == ["1.3.0"])
        #expect(mac.unseen(installed: "9.9.9", lastSeen: nil).isEmpty)
        #expect(Changelog.isNewer("1.10.0", than: "1.9.0"))
        #expect(!Changelog.isNewer("1.9.0", than: "1.10.0"))
    }
}

@MainActor
@Suite("What’s New")
struct WhatsNewTests {
    private let changelog = Changelog(
        markdown: """
        ## [1.2.0](https://example.com) (2026-12-25)

        ### What’s New

        * a new queue

        ## [1.1.0](https://example.com) (2026-12-24)

        ### Fixes

        * a steadier sidebar
        """,
        platform: .mac
    )

    private func makeDefaults() throws -> (UserDefaults, String) {
        let name = "WhatsNewTests-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: name)), name)
    }

    @Test("A new installation sees nothing and remembers the version")
    func newInstallation() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let whatsNew = WhatsNew(changelog: changelog, version: "1.2.0", defaults: defaults)
        whatsNew.update(for: .launching)
        whatsNew.update(for: .needsSetup)
        whatsNew.update(for: .ready)
        #expect(whatsNew.notes == nil)
        #expect(defaults.string(forKey: SettingsKey.whatsNewVersion) == "1.2.0")
    }

    @Test("An update shows what came since the last seen version, once")
    func update() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set("1.0.0", forKey: SettingsKey.whatsNewVersion)
        let whatsNew = WhatsNew(changelog: changelog, version: "1.2.0", defaults: defaults)
        whatsNew.update(for: .ready)
        #expect(whatsNew.notes?.version == "1.2.0")
        #expect(whatsNew.notes?.sections.map { $0.kind } == [.new, .fix])
        #expect(whatsNew.notes?.sections.flatMap { $0.entries }.map(\.text) == ["A new queue", "A steadier sidebar"])
        #expect(defaults.string(forKey: SettingsKey.whatsNewVersion) == "1.0.0")
        whatsNew.notes = nil
        #expect(defaults.string(forKey: SettingsKey.whatsNewVersion) == "1.2.0")
        whatsNew.update(for: .ready)
        #expect(whatsNew.notes == nil)
    }

    @Test("Someone who used the app before the sheet existed sees the installed version")
    func firstUpdate() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let whatsNew = WhatsNew(changelog: changelog, version: "1.2.0", defaults: defaults)
        whatsNew.update(for: .ready)
        #expect(whatsNew.notes?.sections.flatMap { $0.entries }.map(\.text) == ["A new queue"])
    }

    @Test("A version without notes is remembered without a sheet")
    func noNotes() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set("1.2.0", forKey: SettingsKey.whatsNewVersion)
        let whatsNew = WhatsNew(changelog: changelog, version: "1.2.1", defaults: defaults)
        whatsNew.update(for: .ready)
        #expect(whatsNew.notes == nil)
        #expect(defaults.string(forKey: SettingsKey.whatsNewVersion) == "1.2.1")
    }
}
