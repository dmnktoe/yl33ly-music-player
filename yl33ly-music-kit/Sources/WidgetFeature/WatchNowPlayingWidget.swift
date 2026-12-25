#if os(watchOS)
import AppIntents
import NowPlayingShare
import SwiftUI
import Tokens
import WidgetKit

public struct WatchNowPlayingWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: NowPlayingShare.Kind.nowPlaying, provider: WatchNowPlayingProvider()) { entry in
            WatchNowPlayingWidgetView(entry: entry)
        }
        .configurationDisplayName(String(localized: "Now Playing", bundle: .module))
        .description(String(localized: "The song yl33ly Music is playing on your iPhone.", bundle: .module))
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct WatchNowPlayingEntry: TimelineEntry, Sendable {
    let date: Date
    let snapshot: NowPlayingSnapshot?

    static func current() -> WatchNowPlayingEntry {
        WatchNowPlayingEntry(date: Date(), snapshot: NowPlayingShare.read())
    }

    static func placeholder() -> WatchNowPlayingEntry {
        let snapshot = NowPlayingSnapshot(
            trackID: "",
            albumID: nil,
            title: String(localized: "Song Title", bundle: .module),
            artist: String(localized: "Artist", bundle: .module),
            isPlaying: true
        )
        return WatchNowPlayingEntry(date: Date(), snapshot: snapshot)
    }
}

struct WatchNowPlayingProvider: TimelineProvider {
    func placeholder(in context: Context) -> WatchNowPlayingEntry {
        .placeholder()
    }

    func getSnapshot(in context: Context, completion: @escaping (WatchNowPlayingEntry) -> Void) {
        let entry = WatchNowPlayingEntry.current()
        completion(context.isPreview && entry.snapshot == nil ? .placeholder() : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchNowPlayingEntry>) -> Void) {
        completion(Timeline(entries: [.current()], policy: .never))
    }
}

struct WatchNowPlayingWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WatchNowPlayingEntry

    var body: some View {
        content
            .widgetURL(WidgetLink.nowPlaying.url)
            .containerBackground(for: .widget) {
                WidgetBackground(tint: entry.snapshot?.tint, adaptsInk: false)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryCorner: corner
        case .accessoryInline: inline
        default: rectangular
        }
    }

    private var title: String {
        entry.snapshot?.title ?? String(localized: "Not Playing", bundle: .module)
    }

    private var subtitle: String {
        guard let snapshot = entry.snapshot else { return Self.appName }
        if snapshot.artist.isEmpty, snapshot.isLive { return String(localized: "Live", bundle: .module) }
        return snapshot.artist
    }

    private var line: String {
        guard let snapshot = entry.snapshot, !snapshot.artist.isEmpty else { return title }
        return "\(snapshot.title) – \(snapshot.artist)"
    }

    // MARK: - Families

    private var circular: some View {
        ZStack {
            if let cover = entry.snapshot?.cover, NowPlayingShare.hasCover(cover) {
                WidgetCover(key: cover, cornerRadius: 0)
                    .clipShape(.circle)
            } else {
                AccessoryWidgetBackground()
                LogoMark(height: Self.circularMark)
                    .widgetAccentable()
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(line))
    }

    private var corner: some View {
        ZStack {
            AccessoryWidgetBackground()
            LogoMark(height: Self.cornerMark)
                .widgetAccentable()
        }
        .widgetLabel {
            Text(line)
        }
    }

    private var inline: some View {
        Label(line, systemImage: entry.snapshot?.isLive == true ? "dot.radiowaves.left.and.right" : "music.note")
    }

    private var rectangular: some View {
        HStack(spacing: Spacing.s) {
            if let snapshot = entry.snapshot {
                WidgetCover(key: snapshot.cover, cornerRadius: Radius.thumbnail)
            } else {
                LogoMark(height: Self.rectangularMark)
                    .foregroundStyle(.white)
                    .widgetAccentable()
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .widgetAccentable()
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(WidgetText.secondary)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            if entry.snapshot != nil {
                Button(intent: TogglePlaybackIntent()) {
                    WidgetRoundLabel(
                        title: entry.snapshot?.isPlaying == true ? WidgetText.pauseTitle : WidgetText.playTitle,
                        systemImage: "playpause.fill",
                        diameter: Self.control
                    )
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private static let appName = "yl33ly Music"
    private static let circularMark: CGFloat = 20
    private static let cornerMark: CGFloat = 16
    private static let rectangularMark: CGFloat = 26
    private static let control: CGFloat = 34
}
#endif
