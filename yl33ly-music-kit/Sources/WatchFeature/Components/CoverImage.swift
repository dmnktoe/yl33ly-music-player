#if os(watchOS)
import SwiftUI
import Tokens
import UIKit
import WatchLink

struct CoverImage: View {
    let id: String?
    var pixels = WatchWire.thumbnailPixels
    var cornerRadius: CGFloat = Radius.thumbnail
    var systemImage = "music.note"

    @Environment(WatchModel.self) private var model
    @State private var loaded: Loaded?

    private struct Loaded {
        let id: String
        let image: UIImage
    }

    private struct Request: Hashable {
        let id: String?
        let isReachable: Bool
    }

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                Rectangle()
                    .fill(.quaternary)
                    .overlay {
                        Image(systemName: systemImage)
                            .font(.system(size: proxy.size.width * Self.glyphShare, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
            }
            if let loaded, loaded.id == id {
                Image(uiImage: loaded.image)
                    .resizable()
                    .aspectRatio(1, contentMode: .fill)
                    .transition(.opacity)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .accessibilityHidden(true)
        .task(id: Request(id: id, isReachable: model.isReachable)) {
            await load()
        }
    }

    private func load() async {
        guard let id else {
            loaded = nil
            return
        }
        guard loaded?.id != id else { return }
        if let cover = model.covers.cached(id: id, pixels: pixels) {
            loaded = Loaded(id: id, image: cover.image)
            return
        }
        guard let cover = await model.covers.cover(id: id, pixels: pixels), !Task.isCancelled else { return }
        withAnimation(Motion.quick) {
            loaded = Loaded(id: id, image: cover.image)
        }
    }

    private static let glyphShare: CGFloat = 0.4
}
#endif
