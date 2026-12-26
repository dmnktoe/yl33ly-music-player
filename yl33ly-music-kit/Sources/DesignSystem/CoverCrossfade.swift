import LibraryStore
import SwiftUI

public struct CoverCrossfade: View {
    let coverIDs: [String]
    let step: Int
    let covers: CoverArtCache

    public init(coverIDs: [String], step: Int, covers: CoverArtCache) {
        self.coverIDs = coverIDs
        self.step = step
        self.covers = covers
    }

    public var body: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            ForEach(Array(coverIDs.enumerated()), id: \.element) { index, id in
                Color.clear
                    .overlay {
                        CoverView(id: id, size: .large, covers: covers)
                            .aspectRatio(contentMode: .fill)
                    }
                    .clipped()
                    .opacity(index == step % coverIDs.count ? 1 : 0)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct CoverCycle: ViewModifier {
    @Binding var step: Int
    let coverIDs: [String]
    let isRunning: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Inputs: Equatable {
        var coverIDs: [String]
        var isRunning: Bool
    }

    func body(content: Content) -> some View {
        let runs = isRunning && !reduceMotion && coverIDs.count > 1
        content.task(id: Inputs(coverIDs: coverIDs, isRunning: runs)) {
            guard runs else { return }
            while (try? await Task.sleep(for: Self.pause)) != nil {
                withAnimation(Self.fade) { step += 1 }
            }
        }
    }

    private static let pause: Duration = .seconds(7)
    private static let fade: Animation = .easeInOut(duration: 1.6)
}

extension View {
    public func coverCycle(_ step: Binding<Int>, of coverIDs: [String], isRunning: Bool) -> some View {
        modifier(CoverCycle(step: step, coverIDs: coverIDs, isRunning: isRunning))
    }
}
