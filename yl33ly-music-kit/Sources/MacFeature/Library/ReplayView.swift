#if os(macOS)
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens
import yl33lyMusicCore

struct ReplayView: View {
    let session: AppModel.Session
    let pages: LibraryPageStack

    @State private var model: ReplayModel
    @State private var image: Image?

    init(session: AppModel.Session, pages: LibraryPageStack) {
        self.session = session
        self.pages = pages
        _model = State(initialValue: ReplayModel(session: session))
    }

    private struct Inputs: Equatable {
        var revision: Int
        var period: ReplayPeriod
        var refreshes: Int
    }

    var body: some View {
        LibraryScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                HStack(spacing: Spacing.m) {
                    PageHeadline(title: ReplayModel.title)
                    Picker("Period", selection: $model.period) {
                        ForEach(model.periods) { Text(verbatim: $0.title()).tag($0) }
                    }
                    .labelsHidden()
                    .fixedSize()
                    if let image {
                        ShareLink(item: image, preview: SharePreview(ReplayModel.title, image: image))
                            .labelStyle(.iconOnly)
                    }
                }
                Text(verbatim: model.note)
                    .foregroundStyle(.secondary)
                if let replay = model.replay {
                    if replay.isEmpty {
                        ContentUnavailableView("Nothing Played Yet", systemImage: ReplayModel.systemImage)
                    } else {
                        ReplayRankings(replay: replay, covers: session.covers, open: open)
                    }
                }
            }
            .padding(PageHeadline.pageInset)
        }
        .scrollEdgeEffectStyle(.hard, for: .top)
        .safeAreaInset(edge: .bottom, spacing: 0) { StatusBar(text: "") }
        .task { await model.refresh() }
        .task(id: Inputs(revision: session.content.revision, period: model.period, refreshes: model.refreshes)) {
            await model.update()
            guard !Task.isCancelled, let replay = model.replay, !replay.isEmpty else {
                image = nil
                return
            }
            image = await ReplayShareCard.image(
                title: ReplayModel.title, period: model.period.title(), replay: replay, covers: session.covers
            )
        }
    }

    private func open(_ section: ReplaySection, _ entry: Replay.Entry) {
        switch section {
        case .songs:
            let ids = model.replay?.songs.map(\.id) ?? []
            session.playback.play(trackIDs: ids, startAt: ids.firstIndex(of: entry.id) ?? 0)
        case .albums: pages.open(.album(entry.id))
        case .artists: pages.open(.artist(entry.id))
        case .genres: pages.open(.genre(entry.id))
        }
    }
}
#endif
