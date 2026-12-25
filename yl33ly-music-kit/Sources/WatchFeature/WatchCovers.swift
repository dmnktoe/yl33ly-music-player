#if os(watchOS)
import Foundation
import NowPlayingShare
import UIKit
import WatchLink

final class WatchCovers {
    struct Cover {
        let image: UIImage
        let tint: WidgetTint?
        let jpeg: Data
    }

    private final class Entry {
        let cover: Cover

        init(_ cover: Cover) {
            self.cover = cover
        }
    }

    private let link: WatchSessionLink
    private let memory = NSCache<NSString, Entry>()
    private var inFlight: [String: Task<WatchCoverImage?, Never>] = [:]
    private let directory: URL?

    init(link: WatchSessionLink) {
        self.link = link
        let directory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appending(path: Self.folder, directoryHint: .isDirectory)
        self.directory = directory
        memory.countLimit = Self.memoryLimit
        if let directory {
            Task { await Self.prune(directory) }
        }
    }

    func cached(id: String, pixels: Int) -> Cover? {
        memory.object(forKey: Self.key(id: id, pixels: pixels) as NSString)?.cover
    }

    func cover(id: String, pixels: Int) async -> Cover? {
        let key = Self.key(id: id, pixels: pixels)
        if let entry = memory.object(forKey: key as NSString) { return entry.cover }
        let task = inFlight[key] ?? Task { await self.load(id: id, pixels: pixels, key: key) }
        inFlight[key] = task
        let stored = await task.value
        inFlight[key] = nil
        if let entry = memory.object(forKey: key as NSString) { return entry.cover }
        guard let stored, let image = UIImage(data: stored.jpeg) else { return nil }
        let cover = Cover(image: image, tint: stored.tint, jpeg: stored.jpeg)
        memory.setObject(Entry(cover), forKey: key as NSString)
        return cover
    }

    private func load(id: String, pixels: Int, key: String) async -> WatchCoverImage? {
        let file = directory?.appending(path: key + Self.fileExtension)
        if let file, let stored = await Self.read(file) { return stored }
        guard case .cover(let received) = await link.send(.cover(id: id, pixels: pixels)) else { return nil }
        if let file { await Self.write(received, to: file) }
        return received
    }

    private static func key(id: String, pixels: Int) -> String {
        let safe = String(id.map { $0.isLetter || $0.isNumber ? $0 : "_" })
        return "\(safe)-\(pixels)"
    }

    @concurrent
    private nonisolated static func read(_ file: URL) async -> WatchCoverImage? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? PropertyListDecoder().decode(WatchCoverImage.self, from: data)
    }

    @concurrent
    private nonisolated static func write(_ cover: WatchCoverImage, to file: URL) async {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        guard let data = try? encoder.encode(cover) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }

    @concurrent
    private nonisolated static func prune(_ directory: URL) async {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey]
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys))) ?? []
        var entries = files.compactMap { file -> (file: URL, date: Date, size: Int)? in
            guard let values = try? file.resourceValues(forKeys: keys) else { return nil }
            return (file, values.contentModificationDate ?? .distantPast, values.fileSize ?? 0)
        }
        var total = entries.reduce(0) { $0 + $1.size }
        guard total > byteLimit else { return }
        entries.sort { $0.date < $1.date }
        for entry in entries {
            guard total > byteLimit else { break }
            try? FileManager.default.removeItem(at: entry.file)
            total -= entry.size
        }
    }

    private static let folder = "Covers"
    private static let fileExtension = ".plist"
    private static let memoryLimit = 80
    private nonisolated static let byteLimit = 24 * 1024 * 1024
}
#endif
