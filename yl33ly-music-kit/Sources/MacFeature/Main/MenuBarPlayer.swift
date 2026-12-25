#if os(macOS)
import AppKit
import AudioEngine
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

enum MenuBarPlayerIcon: String, CaseIterable {
    case cover, app

    var title: LocalizedStringKey {
        switch self {
        case .cover: "Album Artwork"
        case .app: "App Icon"
        }
    }
}

struct MenuBarPlayerLabel: View {
    let app: AppModel

    @AppStorage(SettingsKey.menuBarPlayerIcon, store: AppProfile.defaults) private var icon = MenuBarPlayerIcon.cover
    @AppStorage(SettingsKey.menuBarShowsTitle, store: AppProfile.defaults) private var showsTitle = true
    @State private var artwork: Artwork?

    private static let iconSide: CGFloat = 16
    private static let titleLimit = 28

    private struct CoverRequest: Equatable {
        let coverID: String
        let account: Account
    }

    private struct Artwork {
        let request: CoverRequest
        let image: NSImage
    }

    private var coverRequest: CoverRequest? {
        guard icon == .cover, let session = app.session, session.radio.station == nil,
              let id = session.playback.track?.coverArt else { return nil }
        return CoverRequest(coverID: id, account: session.account)
    }

    private var currentTitle: String? {
        guard let session = app.session else { return nil }
        let title: String?
        if let station = session.radio.station {
            title = session.radio.streamTitle ?? station.name
        } else {
            title = session.playback.track?.title
        }
        guard let title, !title.isEmpty else { return nil }
        return title
    }

    private func statusIcon(withTitle: Bool) -> Image {
        let cover = artwork.flatMap { $0.request == coverRequest ? $0.image : nil }
        guard let source = cover ?? NSApp.applicationIconImage else {
            return Image(systemName: "music.note")
        }
        let side = Self.iconSide
        let box = NSSize(width: side + (withTitle ? Spacing.xs : 0), height: side)
        let icon = NSImage(size: box, flipped: false) { _ in
            let target = NSRect(x: 0, y: 0, width: side, height: side)
            if cover != nil {
                NSBezierPath(roundedRect: target, xRadius: 3, yRadius: 3).addClip()
            }
            source.draw(in: target)
            return true
        }
        return Image(nsImage: icon)
    }

    var body: some View {
        let request = coverRequest
        Group {
            if showsTitle, let title = currentTitle {
                Label {
                    Text(verbatim: title.count > Self.titleLimit ? String(title.prefix(Self.titleLimit)) + "…" : title)
                } icon: {
                    statusIcon(withTitle: true)
                }
                .labelStyle(.titleAndIcon)
                .accessibilityLabel(Text(verbatim: title))
            } else {
                Label {
                    Text(verbatim: "yl33ly Music")
                } icon: {
                    statusIcon(withTitle: false)
                }
                .labelStyle(.iconOnly)
            }
        }
        .task(id: request) {
            guard let request, let covers = app.session?.covers else {
                artwork = nil
                return
            }
            let image: CGImage?
            if let cached = covers.cachedImage(id: request.coverID, size: .thumbnail) {
                image = cached
            } else {
                image = try? await covers.image(id: request.coverID, size: .thumbnail)
            }
            guard !Task.isCancelled else { return }
            artwork = image.map { Artwork(request: request, image: NSImage(cgImage: $0, size: .zero)) }
        }
    }
}

struct MenuBarPlayerView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openWindow) private var openWindow

    @State private var tint = CoverTint(includesAmbience: true)

    static let width: CGFloat = 340
    static let inset = Spacing.l
    private static let footerHeight: CGFloat = 28
    private static let footerSide: CGFloat = 28
    private static let footerGlyph: CGFloat = 13

    var body: some View {
        let session = app.session
        let coverID = session?.radio.station == nil ? session?.playback.track?.coverArt : nil
        VStack(spacing: 0) {
            if let session {
                MenuBarNowPlaying(session: session, palette: tint.palette, show: show)
            } else {
                Text("Not Signed In")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.xl)
            }
            Divider()
                .padding(.horizontal, Self.inset)
            footer
        }
        .frame(width: Self.width)
        .background {
            PlayerBackdrop(treatment: tint.treatment, showsMaterial: false, fadesDownward: true)
                .ignoresSafeArea()
        }
        .task(id: coverID) {
            guard let session else { return }
            await tint.update(coverID: coverID, covers: session.covers)
        }
    }

    private var footer: some View {
        let state = WindowState.shared
        return HStack(spacing: Spacing.xxs) {
            Button {
                show(nil)
            } label: {
                Label("Open yl33ly Music", systemImage: "macwindow")
                    .font(.callout.weight(.medium))
                    .padding(.horizontal, Spacing.s)
                    .frame(height: Self.footerHeight)
                    .contentShape(.capsule)
            }
            .buttonStyle(PlayerSymbolButtonStyle())
            Spacer(minLength: Spacing.s)
            PlayerSymbolButton(
                title: state.miniPlayerIsOpen ? String(localized: "Hide MiniPlayer") : String(localized: "Show MiniPlayer"),
                systemImage: "pip", side: Self.footerSide, glyph: Self.footerGlyph, isOn: state.miniPlayerIsOpen
            ) {
                if state.miniPlayerIsOpen {
                    state.closeMiniPlayer()
                } else {
                    openWindow(id: "mini")
                }
            }
            SettingsLink {
                Image(systemName: "gearshape")
                    .font(.system(size: Self.footerGlyph, weight: .semibold))
                    .frame(width: Self.footerSide, height: Self.footerSide)
                    .contentShape(.circle)
            }
            .buttonStyle(PlayerSymbolButtonStyle())
            .help("Settings")
            .accessibilityLabel(Text("Settings"))
        }
        .padding(.horizontal, Self.inset - Spacing.s)
        .padding(.vertical, Spacing.s)
    }

    private func show(_ page: LibraryPage?) {
        if let page { WindowState.shared.requestedPage = page }
        openWindow(id: "main")
        NSApp.activate()
    }
}

private struct MenuBarNowPlaying: View {
    let session: AppModel.Session
    let palette: CoverPalette
    let show: (LibraryPage?) -> Void

    @State private var showsLoading = false

    private static let upcomingLimit = 4
    private static let cover: CGFloat = 84
    private static let modeSide: CGFloat = 32
    private static let modeGlyph: CGFloat = 14
    private static let favoriteSide: CGFloat = 30
    private static let favoriteGlyph: CGFloat = 15
    private static let volumeHeight: CGFloat = 20
    private static let volumeWidth = MenuBarPlayerView.width - 2 * MenuBarPlayerView.inset - PlayerToolbarMetrics.speakerWidth - Spacing.s
    private static let titleFont = Font.system(size: 15, weight: .semibold)
    private static let artistFont = Font.system(size: 13)
    private static let albumFont = Font.system(size: 12)

    private var playback: Playback { session.playback }
    private var radio: RadioPlayer { session.radio }
    private var isRadio: Bool { radio.station != nil }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: Spacing.m) {
                hero
                if isRadio {
                    PlayerLiveLine(radio: radio, isLoading: showsLoading)
                } else {
                    PlayerTimeline(playback: playback, palette: palette, isLoading: showsLoading, isStacked: true)
                }
                controls
                VolumeSlider(playback: playback, width: Self.volumeWidth, height: Self.volumeHeight)
            }
            .padding(MenuBarPlayerView.inset)
            if !isRadio {
                upNext
            }
        }
        .modifier(PlayerLoading(isLoading: session.isLoadingPlayback, isShown: $showsLoading))
    }

    private var hero: some View {
        let track = isRadio ? nil : playback.track
        return HStack(spacing: Spacing.m) {
            Button {
                show(track?.albumID.map { .album($0) })
            } label: {
                PlayerArtwork(session: session, radius: Radius.tile, shadow: .control)
                    .frame(width: Self.cover, height: Self.cover)
            }
            .buttonStyle(.plain)
            .help(track.map { String(localized: "Show \($0.album) in the main window") } ?? String(localized: "Show main window"))
            .accessibilityLabel(
                track.map { String(localized: "Artwork of \($0.album). Show in the main window") } ?? String(localized: "Show main window")
            )

            VStack(alignment: .leading, spacing: Spacing.xxs) {
                heading(track)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let track {
                PlayerFavoriteButton(session: session, track: track, side: Self.favoriteSide, glyph: Self.favoriteGlyph)
            }
        }
    }

    @ViewBuilder
    private func heading(_ track: TrackRow?) -> some View {
        if let station = radio.station {
            Text(station.name)
                .font(Self.titleFont)
                .lineLimit(2)
            Text(radio.streamTitle ?? radio.statusText)
                .font(Self.artistFont)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .contentTransition(.opacity)
                .animation(Motion.standard, value: radio.streamTitle)
        } else if let track {
            Text(track.title)
                .font(Self.titleFont)
                .lineLimit(2)
            Group {
                if track.artistCredits.isEmpty {
                    Text(track.artist)
                } else {
                    ArtistLinks(track.artistCredits) { show(.artist($0.key)) }
                }
            }
            .font(Self.artistFont)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            if !track.album.isEmpty {
                Group {
                    if let albumID = track.albumID {
                        HoverLink(title: track.album, hint: String(localized: "Show Album")) { show(.album(albumID)) }
                    } else {
                        Text(track.album)
                    }
                }
                .font(Self.albumFont)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
        } else {
            Text("Not Playing")
                .font(Self.titleFont)
            Text(verbatim: "yl33ly Music")
                .font(Self.artistFont)
                .foregroundStyle(.secondary)
        }
    }

    private var controls: some View {
        HStack(spacing: 0) {
            PlayerShuffleButton(playback: playback, side: Self.modeSide, glyph: Self.modeGlyph)
                .disabled(isRadio)
            Spacer(minLength: 0)
            PlayerTransport(session: session, metric: .regular)
            Spacer(minLength: 0)
            if isRadio {
                PlayerSymbolButton(
                    title: String(localized: "Stop"), systemImage: "stop.fill", side: Self.modeSide, glyph: Self.modeGlyph
                ) {
                    radio.stop()
                }
            } else {
                PlayerRepeatButton(playback: playback, side: Self.modeSide, glyph: Self.modeGlyph)
            }
        }
    }

    @ViewBuilder
    private var upNext: some View {
        let waiting = playback.queue.upcoming
        let upcoming = Array(waiting.prefix(Self.upcomingLimit))
        if !upcoming.isEmpty {
            Divider()
                .padding(.horizontal, MenuBarPlayerView.inset)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Up Next")
                        .font(.subheadline.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Spacing.s)
                    Text(verbatim: Formats.count(waiting.count, one: String(localized: "song"), many: String(localized: "songs")))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, Spacing.s)
                VStack(spacing: 0) {
                    ForEach(upcoming) { entry in
                        UpcomingRow(entry: entry, session: session)
                    }
                }
            }
            .padding(.horizontal, MenuBarPlayerView.inset - Spacing.s)
            .padding(.vertical, Spacing.m)
        }
    }
}

private struct UpcomingRow: View {
    let entry: PlayQueue.Entry
    let session: AppModel.Session

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private static let cover: CGFloat = 34
    private static let playGlyph: CGFloat = 12
    private static let scrim = 0.45

    var body: some View {
        let track = session.content.row(for: entry.trackID)
        Button {
            session.playback.jump(to: entry.id)
        } label: {
            HStack(spacing: Spacing.s) {
                CoverView(id: track?.coverArt, size: .thumbnail, covers: session.covers)
                    .frame(width: Self.cover, height: Self.cover)
                    .overlay {
                        ZStack {
                            Color.black.opacity(Self.scrim)
                            Image(systemName: "play.fill")
                                .font(.system(size: Self.playGlyph, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .opacity(isHovered ? 1 : 0)
                    }
                    .clipShape(.rect(cornerRadius: Radius.thumbnail, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(track?.title ?? String(localized: "Unknown Song"))
                        .lineLimit(1)
                    if let track, !track.artist.isEmpty {
                        Text(track.artist)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let track {
                    Text(Formats.trackTime(seconds: track.duration))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, Spacing.s)
            .padding(.vertical, Spacing.xs)
            .background(isHovered ? Palette.hoverFill : .clear, in: .rect(cornerRadius: Radius.tile, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(reduceMotion ? nil : Motion.quick, value: isHovered)
    }
}
#endif
