#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct SidebarNowPlaying: View {
    let session: AppModel.Session
    let smartLists: SmartLists
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            SidebarNowPlayingHeader(isExpanded: $isExpanded)
            Divider()
                .opacity(isExpanded ? 1 : 0)
            SquareDrawer(openness: isExpanded ? 1 : 0) {
                artwork
            }
            .clipped()
            .allowsHitTesting(isExpanded)
            .accessibilityHidden(!isExpanded)
        }
        .background(.bar, ignoresSafeAreaEdges: .bottom)
    }

    @ViewBuilder
    private var artwork: some View {
        if let station = session.radio.station {
            StationArtworkImage(name: station.name, image: session.radio.stationImage)
        } else {
            let track = session.playback.track
            Button {
                PlayingContext.open(in: session, smartLists: smartLists)
            } label: {
                SidebarCover(id: session.playback.coverID, nextID: nextCoverID, covers: session.covers)
            }
            .buttonStyle(.plain)
            .pointerStyle(track == nil ? nil : .link)
            .allowsHitTesting(track != nil)
            .help(track.map { Text("Show \(PlayingContext.current(in: session, smartLists: smartLists)?.title ?? $0.album)") } ?? Text(verbatim: ""))
            .accessibilityLabel(track.map { Text("Artwork of \($0.album). Show album") } ?? Text("Not Playing"))
        }
    }

    private var nextCoverID: String? {
        session.playback.nextEntry.flatMap { session.content.row(for: $0.trackID)?.coverArt }
    }
}

private struct SidebarNowPlayingHeader: View {
    @Binding var isExpanded: Bool

    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    private static let height: CGFloat = 24
    private static let side: CGFloat = 20
    private static let glyph: CGFloat = 11

    private var title: String {
        isExpanded ? String(localized: "Hide Artwork") : String(localized: "Show Artwork")
    }

    var body: some View {
        Text("Now Playing")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .padding(.horizontal, Self.side + Spacing.s)
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .overlay(alignment: .leading) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    .frame(width: Self.side, height: Self.side)
                    .padding(.leading, Spacing.s)
            }
            .contentShape(.rect)
            .onTapGesture { isExpanded.toggle() }
            .help(title)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(title)
            .accessibilityAction { isExpanded.toggle() }
            .overlay(alignment: .trailing) {
                PlayerSymbolButton(
                    title: String(localized: "Switch to MiniPlayer"), systemImage: "pip",
                    side: Self.side, glyph: Self.glyph, tint: Color.secondary
                ) {
                    openWindow(id: "mini")
                    dismissWindow(id: "main")
                }
                .padding(.trailing, Spacing.s)
            }
    }
}

private struct SidebarCover: View {
    let id: String?
    let nextID: String?
    let covers: CoverArtCache

    private struct Shown {
        let id: String
        let image: CGImage
    }

    @State private var shown: Shown?

    var body: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            if let shown {
                Image(decorative: shown.image, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .contentShape(.rect)
        .onChange(of: id, initial: true) { showWithoutWaiting() }
        .task(id: id) { await load() }
        .task(id: nextID) {
            guard let nextID else { return }
            _ = try? await covers.image(id: nextID, size: .large)
        }
    }

    private func showWithoutWaiting() {
        guard let id else {
            shown = nil
            return
        }
        if let image = covers.cachedImage(id: id, size: .large) {
            shown = Shown(id: id, image: image)
        } else if shown == nil, let image = covers.storedImage(id: id, size: .large) ?? covers.storedImage(id: id, size: .grid) {
            shown = Shown(id: id, image: image)
        }
    }

    private func load() async {
        guard let id else { return }
        if shown?.id != id {
            let stored = await Self.stored(id: id, covers: covers)
            guard !Task.isCancelled else { return }
            shown = stored.map { Shown(id: id, image: $0) }
        }
        guard let image = try? await covers.image(id: id, size: .large), !Task.isCancelled else { return }
        shown = Shown(id: id, image: image)
    }

    @concurrent
    private nonisolated static func stored(id: String, covers: CoverArtCache) async -> CGImage? {
        covers.storedImage(id: id, size: .large) ?? covers.storedImage(id: id, size: .grid)
    }
}

private struct SquareDrawer: Layout {
    var openness: CGFloat

    var animatableData: CGFloat {
        get { openness }
        set { openness = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let side = proposal.replacingUnspecifiedDimensions().width
        return CGSize(width: side, height: side * openness)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            subview.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: bounds.width))
        }
    }
}
#endif
