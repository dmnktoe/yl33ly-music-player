#if os(iOS)
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens
import yl33lyMusicCore

struct ReplayScreen: View {
    let session: AppModel.Session

    @Environment(Navigator.self) private var navigator: Navigator?
    @State private var model: ReplayModel
    @State private var image: Image?

    init(session: AppModel.Session) {
        self.session = session
        _model = State(initialValue: ReplayModel(session: session))
    }

    private struct Inputs: Equatable {
        var revision: Int
        var period: ReplayPeriod
        var refreshes: Int
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    Picker("Period", selection: $model.period) {
                        ForEach(model.periods) { Text(verbatim: $0.title()).tag($0) }
                    }
                    .labelsHidden()
                    .buttonStyle(.bordered)
                    Text(verbatim: model.note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let replay = model.replay {
                    if replay.isEmpty {
                        ContentUnavailableView("Nothing Played Yet", systemImage: ReplayModel.systemImage)
                    } else {
                        ReplayRankings(replay: replay, covers: session.covers, open: open)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.l)
            .padding(.bottom, Spacing.xl)
        }
        .navigationTitle(ReplayModel.title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let image {
                    ShareLink(item: image, preview: SharePreview(ReplayModel.title, image: image))
                }
            }
        }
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
        case .albums: navigator?.show(.album(entry.id))
        case .artists: navigator?.show(.artist(key: entry.id, name: entry.title))
        case .genres: navigator?.show(.genre(entry.id))
        }
    }
}
#endif
