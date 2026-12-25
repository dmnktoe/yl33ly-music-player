#if os(iOS)
import yl33lyMusicCore
import SwiftUI

struct LibraryMenu: View {
    let session: AppModel.Session
    var editsHome = false

    @Environment(AppModel.self) private var app
    @Environment(Navigator.self) private var navigator: Navigator?

    var body: some View {
        Menu("More", systemImage: "ellipsis") {
            Section {
                Button("New Playlist", systemImage: "music.note.list") { session.playlists.create() }
                Button("New Smart Playlist", systemImage: "gearshape.2") { session.smartPlaylists.createNew() }
            }
            Section {
                if editsHome {
                    Button("Edit Sections", systemImage: "slider.horizontal.3") { navigator?.show(.homeSections) }
                }
                Button("Sync Now", systemImage: "arrow.clockwise") { app.refresh() }
                    .disabled(app.isSynchronizing)
                Button("Settings", systemImage: "gearshape") { navigator?.show(.settings) }
            }
            if app.accountList.accounts.count > 1 {
                Section("Server") {
                    ForEach(app.accountList.accounts, id: \.self) { account in
                        Button {
                            guard account != session.account else { return }
                            Task { await app.switchTo(account) }
                        } label: {
                            if account == session.account {
                                Label(app.accountList.title(for: account), systemImage: "checkmark")
                            } else {
                                Text(verbatim: app.accountList.title(for: account))
                            }
                        }
                    }
                }
            }
        }
    }
}
#endif
