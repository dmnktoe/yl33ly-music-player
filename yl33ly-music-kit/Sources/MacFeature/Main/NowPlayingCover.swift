#if os(macOS)
import LibraryStore
import SwiftUI

struct NowPlayingCover: View {
    let id: String?
    let covers: CoverArtCache

    private struct Cover {
        let id: String
        let image: CGImage
        let order: Int
    }

    @State private var shown: Cover?
    @State private var order = 0

    private static let blend = 0.55

    var body: some View {
        ZStack {
            Rectangle().fill(.quaternary)
                .background(.background)
                .overlay {
                    Image(systemName: "music.note")
                        .font(.largeTitle)
                        .foregroundStyle(.tertiary)
                }
            if let shown {
                Image(decorative: shown.image, scale: 1)
                    .resizable()
                    .aspectRatio(1, contentMode: .fill)
                    .id(shown.id)
                    .zIndex(Double(shown.order))
                    .transition(.asymmetric(
                        insertion: CoverArrival.transition,
                        removal: .opacity.animation(.linear(duration: 0.01).delay(Self.blend))
                    ))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .task(id: id) {
            guard let id else {
                withAnimation(.smooth(duration: 0.4)) { shown = nil }
                return
            }
            guard shown?.id != id else { return }
            let image: CGImage?
            if let cached = covers.cachedImage(id: id, size: .large) {
                image = cached
            } else {
                image = try? await covers.image(id: id, size: .large)
            }
            guard !Task.isCancelled else { return }
            order += 1
            withAnimation(.smooth(duration: Self.blend)) {
                shown = image.map { Cover(id: id, image: $0, order: order) }
            }
        }
    }
}

private struct CoverArrival: ViewModifier {
    let progress: Double

    func body(content: Content) -> some View {
        content
            .opacity(progress)
            .scaleEffect(1.12 - 0.12 * progress)
            .blur(radius: 14 * (1 - progress))
    }

    static var transition: AnyTransition {
        .modifier(active: CoverArrival(progress: 0), identity: CoverArrival(progress: 1))
    }
}
#endif
