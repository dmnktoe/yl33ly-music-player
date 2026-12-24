#if os(macOS)
import SwiftUI
import Tokens

struct ToolbarMarquee<Content: View>: View {
    let isEnabled: Bool
    let pausesOnHover: Bool
    let content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var contentWidth: CGFloat = 0

    init(isEnabled: Bool, pausesOnHover: Bool = false, @ViewBuilder content: () -> Content) {
        self.isEnabled = isEnabled
        self.pausesOnHover = pausesOnHover
        self.content = content()
    }

    var body: some View {
        GeometryReader { proxy in
            if isEnabled && !reduceMotion && contentWidth > proxy.size.width && proxy.size.width > 0 {
                ScrollingToolbarContent(contentWidth: contentWidth, pausesOnHover: pausesOnHover, content: line)
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .leading)
            } else {
                line.frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
        .background {
            line.fixedSize()
                .hidden()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
        }
        .clipped()
        .contentShape(Rectangle())
    }

    private var line: some View {
        content.lineLimit(1)
    }
}

extension ToolbarMarquee where Content == Text {
    init(text: String, font: Font, isEnabled: Bool) {
        self.init(isEnabled: isEnabled) { Text(verbatim: text).font(font) }
    }
}

private enum MarqueeMetric {
    static let speed: CGFloat = 24
    static let delay: TimeInterval = 1.4
    static let gap = Spacing.xl
}

private struct ScrollingToolbarContent<Content: View>: View {
    let contentWidth: CGFloat
    let pausesOnHover: Bool
    let content: Content

    @Environment(\.layoutDirection) private var layoutDirection
    @State private var start = Date()
    @State private var pausedAt: Date?

    var body: some View {
        let distance = contentWidth + MarqueeMetric.gap
        let cycle = MarqueeMetric.delay + distance / MarqueeMetric.speed
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: pausedAt != nil)) { context in
            let elapsed = (pausedAt ?? context.date).timeIntervalSince(start)
            let phase = max(0, elapsed).truncatingRemainder(dividingBy: cycle)
            let offset = CGFloat(max(0, phase - MarqueeMetric.delay)) * MarqueeMetric.speed
            HStack(spacing: MarqueeMetric.gap) {
                content
                content.accessibilityHidden(true)
            }
            .fixedSize(horizontal: true, vertical: false)
            .offset(x: layoutDirection == .leftToRight ? -offset : offset)
        }
        .onHover { isHovered in
            guard pausesOnHover else { return }
            if isHovered {
                if pausedAt == nil { pausedAt = Date() }
            } else if let pausedAt {
                start = start.addingTimeInterval(Date().timeIntervalSince(pausedAt))
                self.pausedAt = nil
            }
        }
    }
}
#endif
