import Foundation

public struct MixShelfEntry: Identifiable, Hashable {
    public let playlist: PlaylistsModel.Summary
    public let title: String

    public var id: String { playlist.id }
}

public enum MixShelf {
    public static func arrange(
        _ playlists: [PlaylistsModel.Summary], chosen: Set<String> = [], at now: Date = .now
    ) -> [MixShelfEntry] {
        let slot = timeSlot(at: now)
        let mixes = playlists.compactMap { playlist in playlist.mix.map { (playlist: playlist, mix: $0) } }
        let prefix = sharedPrefix(of: mixes.filter { $0.mix.label == nil && !$0.mix.isListenBrainz })
        let entries = mixes
            .sorted { first, second in
                let ranks = (rank(first.mix, during: slot), rank(second.mix, during: slot))
                if ranks.0 != ranks.1 { return ranks.0 < ranks.1 }
                if first.mix.slot != second.mix.slot {
                    return first.mix.slot.localizedStandardCompare(second.mix.slot) == .orderedAscending
                }
                return first.playlist.id < second.playlist.id
            }
            .map { playlist, mix in
                let name = title(of: playlist.name, without: mix.isListenBrainz ? listenBrainzPrefix : prefix)
                return MixShelfEntry(playlist: playlist, title: mix.label ?? name)
            }
        let added = playlists
            .filter { $0.mix == nil && chosen.contains($0.id) }
            .map { MixShelfEntry(playlist: $0, title: $0.name) }
        let current = Array(entries.prefix(while: { rank($0.playlist.mix, during: slot) == 0 }))
        return current + added + Array(entries.dropFirst(current.count))
    }

    public static func featured(_ playlists: [PlaylistsModel.Summary], at now: Date = .now) -> MixShelfEntry? {
        arrange(playlists, at: now).first
    }

    static func timeSlot(at date: Date) -> String {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<11: "morning"
        case 11..<17: "afternoon"
        case 17..<23: "evening"
        default: "night"
        }
    }

    private static func rank(_ mix: ServerMix?, during slot: String) -> Int {
        guard let mix else { return kindOrder.count + 1 }
        if mix.kind == ServerMix.timeOfDayKind, mix.slot == slot { return 0 }
        return (kindOrder.firstIndex(of: mix.kind) ?? kindOrder.count) + 1
    }

    private static func sharedPrefix(of mixes: [(playlist: PlaylistsModel.Summary, mix: ServerMix)]) -> String {
        guard Set(mixes.map { $0.mix.kind }).count > 1, let first = mixes.first?.playlist.name else { return "" }
        let common = mixes.reduce(first) { $0.commonPrefix(with: $1.playlist.name) }
        guard let end = common.lastIndex(where: \.isWhitespace) else { return "" }
        return String(common[...end])
    }

    private static func title(of name: String, without prefix: String) -> String {
        guard name.hasPrefix(prefix), name.count > prefix.count else { return name }
        return String(name.dropFirst(prefix.count))
    }

    private static let listenBrainzPrefix = "ListenBrainz "

    private static let kindOrder = [
        "dailymix", ServerMix.listenBrainzKind, "onrepeat", "essentials", "loved", "rediscover", "discovery", "newmusic",
        "neverplayed", "blend", ServerMix.timeOfDayKind, "genreradio", "artistradio", "decade", "wrapped",
    ]
}
