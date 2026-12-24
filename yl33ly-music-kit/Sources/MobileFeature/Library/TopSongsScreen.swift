#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct TopSongsScreen: View {
    let session: AppModel.Session
    let smartLists: SmartLists

    private var playback: Playback { session.playback }
    private var ids: [String] { smartLists.trackIDs[.mostPlayed] ?? [] }
    private var rows: [TrackRow] { session.content.rows(for: ids) }

    var body: some View {
        let rows = rows
        List {
            if !rows.isEmpty {
                Section {
                    hero(rows)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .listSectionSeparator(.hidden)
                Section {
                    ForEach(rows.indices, id: \.self) { index in
                        let track = rows[index]
                        Button {
                            playback.play(trackIDs: rows.map(\.id), startAt: index)
                        } label: {
                            TopSongRow(
                                rank: index + 1, track: track, session: session,
                                isCurrent: playback.track?.id == track.id
                            )
                        }
                        .buttonStyle(PressStyle())
                        .trackActions(track, session: session)
                        .listRowInsets(EdgeInsets(top: 0, leading: Self.margin, bottom: 0, trailing: Self.margin))
                        .listRowBackground(Color.clear)
                    }
                }
                .listSectionSeparator(.hidden, edges: .top)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .navigationTitle(SmartList.mostPlayed.title)
        .navigationSubtitle(rows.isEmpty ? "" : summary(rows))
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if rows.isEmpty {
                ContentUnavailableView(
                    SmartList.mostPlayed.title, systemImage: SmartList.mostPlayed.systemImage,
                    description: Text(SmartList.mostPlayed.emptyDescription)
                )
            }
        }
    }

    // MARK: Hero

    private func summary(_ rows: [TrackRow]) -> String {
        [
            Formats.count(rows.count, one: String(localized: "song"), many: String(localized: "songs")),
            playCount(rows.reduce(0) { $0 + $1.playCount })
        ].joined(separator: " · ")
    }

    private func playCount(_ count: Int) -> String {
        Formats.count(count, one: String(localized: "play"), many: String(localized: "plays"))
    }

    private func hero(_ rows: [TrackRow]) -> some View {
        let ids = rows.map(\.id)
        let isCurrent = playback.isPlaying(fromAnyOrderOf: ids)
        return VStack(spacing: Spacing.xl) {
            HStack(alignment: .bottom, spacing: Spacing.m) {
                if rows.count > 1 { leader(rows[1], rank: 2, ids: ids) }
                leader(rows[0], rank: 1, ids: ids)
                if rows.count > 2 { leader(rows[2], rank: 3, ids: ids) }
            }
            PlayShuffleButtons(
                emphasis: .tinted(Palette.accent),
                isPlaying: isCurrent && playback.isPlaying,
                play: { if isCurrent { playback.togglePlayPause() } else { playback.playInOrder(ids) } },
                shuffle: { playback.playShuffled(ids) }
            )
            .frame(maxWidth: Self.buttonsMaxWidth)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Self.margin)
        .padding(.top, Spacing.l)
        .padding(.bottom, Spacing.xl)
        .background(alignment: .top) {
            LeadersGlow(coverIDs: rows.prefix(Self.leaderCount).map(\.coverArt), covers: session.covers)
        }
    }

    private func leader(_ track: TrackRow, rank: Int, ids: [String]) -> some View {
        let side = rank == 1 ? Self.firstSide : Self.otherSide
        let medal = rank == 1 ? Self.firstMedal : Self.otherMedal
        return Menu {
            TrackMenu(track: track, session: session)
        } label: {
            LeaderTile(
                rank: rank, track: track, detail: playCount(track.playCount), covers: session.covers,
                side: side, medalOverhang: medal / 2
            )
        } primaryAction: {
            playback.play(trackIDs: ids, startAt: rank - 1)
        }
        .menuStyle(.button)
        .buttonStyle(PressStyle())
        .overlay(alignment: .top) {
            GlassMedal(rank: rank, side: medal)
                .offset(y: side - medal / 2)
                .allowsHitTesting(false)
        }
    }

    private static let margin: CGFloat = Spacing.l + Spacing.xs
    private static let buttonsMaxWidth: CGFloat = 520
    private static let leaderCount = 3
    private static let firstSide: CGFloat = 148
    private static let otherSide: CGFloat = 96
    private static let firstMedal: CGFloat = 44
    private static let otherMedal: CGFloat = 34
}

// MARK: - Leaders

private struct LeaderTile: View {
    let rank: Int
    let track: TrackRow
    let detail: String
    let covers: CoverArtCache
    let side: CGFloat
    let medalOverhang: CGFloat

    var body: some View {
        VStack(spacing: Spacing.s) {
            CoverView(id: track.coverArt, size: rank == 1 ? .large : .grid, covers: covers)
                .frame(width: side, height: side)
                .clipShape(shape)
                .overlay { shape.strokeBorder(.white.opacity(Self.edgeOpacity), lineWidth: Stroke.hairline) }
                .elevation(rank == 1 ? .artwork : .tile)
                .padding(.bottom, medalOverhang)
            VStack(spacing: Spacing.xxs) {
                Text(verbatim: track.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(verbatim: detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .frame(width: side)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "\(rank), \(track.title), \(detail)"))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: rank == 1 ? Radius.artwork : Radius.tile, style: .continuous)
    }

    private static let edgeOpacity = 0.14
}

private struct GlassMedal: View {
    let rank: Int
    let side: CGFloat

    var body: some View {
        Text(verbatim: rank.formatted())
            .font(.system(size: side * Self.numeralScale, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(Self.numeralShade), radius: 1, y: 1)
            .frame(width: side, height: side)
            .background {
                Circle()
                    .fill(LinearGradient(
                        colors: [.white.opacity(Self.sheen), .clear, .black.opacity(Self.shade)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
            }
            .overlay {
                Circle().strokeBorder(
                    AngularGradient(
                        colors: [.white.opacity(Self.rimLight), metal, .white.opacity(Self.rimFaint), metal, .white.opacity(Self.rimLight)],
                        center: .center, angle: .degrees(Self.rimAngle)
                    ),
                    lineWidth: Self.rimWidth
                )
            }
            .glassEffect(.regular.tint(metal.opacity(Self.tint)), in: .circle)
            .elevation(.control)
            .accessibilityHidden(true)
    }

    private var metal: Color {
        switch rank {
        case 1: Color(red: 0.95, green: 0.7, blue: 0.16)
        case 2: Color(red: 0.6, green: 0.65, blue: 0.73)
        default: Color(red: 0.78, green: 0.47, blue: 0.27)
        }
    }

    private static let numeralScale = 0.5
    private static let numeralShade = 0.25
    private static let sheen = 0.45
    private static let shade = 0.14
    private static let rimLight = 0.95
    private static let rimFaint = 0.35
    private static let rimAngle = 225.0
    private static let rimWidth: CGFloat = 1.5
    private static let tint = 0.85
}

private struct LeadersGlow: View {
    let coverIDs: [String?]
    let covers: CoverArtCache

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            ForEach(Array(coverIDs.enumerated()), id: \.offset) { index, id in
                CoverView(id: id, size: .thumbnail, covers: covers)
                    .frame(width: Self.side, height: Self.side)
                    .clipShape(.circle)
                    .blur(radius: Self.blur)
                    .offset(x: Self.offsets[index])
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.side)
        .saturation(colorScheme == .dark ? Self.darkSaturation : Self.lightSaturation)
        .brightness(colorScheme == .dark ? 0 : Self.lightLift)
        .opacity(colorScheme == .dark ? Self.darkOpacity : Self.lightOpacity)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private static let offsets: [CGFloat] = [0, -150, 150]
    private static let side: CGFloat = 300
    private static let blur: CGFloat = 60
    private static let darkSaturation = 1.6
    private static let lightSaturation = 2.2
    private static let lightLift = 0.3
    private static let lightOpacity = 0.45
    private static let darkOpacity = 0.6
}

// MARK: - Rows

private struct TopSongRow: View {
    let rank: Int
    let track: TrackRow
    let session: AppModel.Session
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: rank.formatted())
                .font(.title3.weight(.bold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(rank == 1 ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .frame(width: Self.rankWidth)
            CoverView(id: track.coverArt, size: .thumbnail, covers: session.covers)
                .frame(width: Self.coverSide, height: Self.coverSide)
                .clipShape(.rect(cornerRadius: Radius.thumbnail, style: .continuous))
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: track.title)
                    .font(.body.weight(isCurrent ? .semibold : .regular))
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                Text(verbatim: track.artist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            PlayCountBadge(count: track.playCount)
                .accessibilityLabel(Text(Formats.count(track.playCount, one: String(localized: "play"), many: String(localized: "plays"))))
            Menu {
                TrackMenu(track: track, session: session)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .frame(width: Self.menuSize, height: Self.menuSize)
                    .contentShape(.rect)
            }
            .menuIndicator(.hidden)
            .accessibilityLabel(Text("More"))
        }
        .padding(.vertical, Spacing.s)
        .contentShape(.rect)
    }

    private static let rankWidth: CGFloat = 36
    private static let coverSide: CGFloat = 48
    private static let menuSize: CGFloat = 32
}
#endif
