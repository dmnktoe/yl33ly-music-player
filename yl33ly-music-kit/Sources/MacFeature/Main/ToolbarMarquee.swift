#if os(macOS)
import AppKit
import QuartzCore
import SwiftUI
import Tokens

struct ToolbarMarquee<Content: View>: View {
    let isEnabled: Bool
    let pausesOnHover: Bool
    let alignment: Alignment
    let content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var contentWidth: CGFloat = 0

    init(isEnabled: Bool, pausesOnHover: Bool = false, alignment: Alignment = .center, @ViewBuilder content: () -> Content) {
        self.isEnabled = isEnabled
        self.pausesOnHover = pausesOnHover
        self.alignment = alignment
        self.content = content()
    }

    var body: some View {
        GeometryReader { proxy in
            if isEnabled && !reduceMotion && contentWidth > proxy.size.width && proxy.size.width > 0 {
                MarqueeScroller(contentWidth: contentWidth, pausesOnHover: pausesOnHover, content: line)
                    .frame(width: proxy.size.width, height: proxy.size.height)
            } else {
                line.frame(width: proxy.size.width, height: proxy.size.height, alignment: alignment)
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
    init(text: String, font: Font, isEnabled: Bool, alignment: Alignment = .center) {
        self.init(isEnabled: isEnabled, alignment: alignment) { Text(verbatim: text).font(font) }
    }
}

private enum MarqueeMetric {
    static let speed: CGFloat = 24
    static let delay: TimeInterval = 1.4
    static let gap = Spacing.xl
    static let fade = Spacing.m
}

private struct MarqueeScroller<Content: View>: NSViewRepresentable {
    let contentWidth: CGFloat
    let pausesOnHover: Bool
    let content: Content

    func makeNSView(context: Context) -> MarqueeHost { MarqueeHost() }

    func updateNSView(_ host: MarqueeHost, context: Context) {
        host.update(
            content: AnyView(
                HStack(spacing: MarqueeMetric.gap) {
                    content
                    content.accessibilityHidden(true)
                }
                .fixedSize()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .environment(\.self, context.environment)
            ),
            contentWidth: contentWidth,
            pausesOnHover: pausesOnHover,
            isRightToLeft: context.environment.layoutDirection == .rightToLeft
        )
    }
}

private final class MarqueeHost: NSView {
    private static let shiftKey = "marqueeShift"
    private static let fadeKey = "marqueeFade"

    private let hosting = NSHostingView(rootView: AnyView(EmptyView()))
    private let fade = CAGradientLayer()
    private var contentWidth: CGFloat = 0
    private var pausesOnHover = false
    private var isRightToLeft = false
    private var isPaused = false
    private var pausedOffset: CGFloat = 0
    private var runningDistance: CGFloat = 0
    private var hoverArea: NSTrackingArea?

    private var distance: CGFloat { contentWidth + MarqueeMetric.gap }
    private var direction: CGFloat { isRightToLeft ? 1 : -1 }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        hosting.wantsLayer = true
        hosting.sizingOptions = []
        hosting.safeAreaRegions = []
        addSubview(hosting)
        fade.startPoint = CGPoint(x: 0, y: 0.5)
        fade.endPoint = CGPoint(x: 1, y: 0.5)
        fade.colors = edgeColors(leading: 1)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is unavailable")
    }

    func update(content: AnyView, contentWidth: CGFloat, pausesOnHover: Bool, isRightToLeft: Bool) {
        hosting.rootView = content
        let hoverChanged = self.pausesOnHover != pausesOnHover
        self.contentWidth = contentWidth
        self.pausesOnHover = pausesOnHover
        self.isRightToLeft = isRightToLeft
        if hoverChanged { updateTrackingAreas() }
        needsLayout = true
    }

    override func layout() {
        super.layout()
        if layer?.mask !== fade { layer?.mask = fade }
        place()
        startIfNeeded()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        runningDistance = 0
        needsLayout = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea { removeTrackingArea(hoverArea) }
        hoverArea = nil
        guard pausesOnHover else { return }
        let area = NSTrackingArea(
            rect: .zero, options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect], owner: self
        )
        addTrackingArea(area)
        hoverArea = area
    }

    override func mouseEntered(with event: NSEvent) { pause() }

    override func mouseMoved(with event: NSEvent) { pause() }

    override func mouseExited(with event: NSEvent) { resume() }

    private func place() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let total = 2 * contentWidth + MarqueeMetric.gap
        let rest = isRightToLeft ? bounds.width - total : 0
        hosting.frame = CGRect(x: rest + direction * pausedOffset, y: 0, width: total, height: bounds.height)
        fade.frame = bounds
        let inset = bounds.width > 0 ? min(0.5, MarqueeMetric.fade / bounds.width) : 0
        fade.locations = [0, NSNumber(value: inset), NSNumber(value: 1 - inset), 1]
        CATransaction.commit()
    }

    private func startIfNeeded() {
        guard window != nil, !isPaused, bounds.width > 0, contentWidth > 0 else { return }
        guard hosting.layer?.animation(forKey: Self.shiftKey) == nil || runningDistance != distance else { return }
        start(phase: 0)
    }

    private func start(phase: TimeInterval) {
        guard let layer = hosting.layer else { return }
        let travel = distance / MarqueeMetric.speed
        let cycle = MarqueeMetric.delay + travel
        let ramp = min(MarqueeMetric.fade / MarqueeMetric.speed, travel / 2)
        let begin = layer.convertTime(CACurrentMediaTime(), from: nil) - phase

        let shift = CAKeyframeAnimation(keyPath: "transform.translation.x")
        shift.values = [0, 0, direction * distance]
        shift.keyTimes = [0, NSNumber(value: MarqueeMetric.delay / cycle), 1]
        shift.duration = cycle
        shift.repeatCount = .infinity
        shift.beginTime = begin
        shift.isRemovedOnCompletion = false
        layer.add(shift, forKey: Self.shiftKey)

        let edge = CAKeyframeAnimation(keyPath: "colors")
        let rest = edgeColors(leading: 1)
        let faded = edgeColors(leading: 0)
        edge.values = [rest, rest, faded, faded, rest]
        edge.keyTimes = [
            0, NSNumber(value: MarqueeMetric.delay / cycle), NSNumber(value: (MarqueeMetric.delay + ramp) / cycle),
            NSNumber(value: (cycle - ramp) / cycle), 1,
        ]
        edge.duration = cycle
        edge.repeatCount = .infinity
        edge.beginTime = begin
        edge.isRemovedOnCompletion = false
        fade.add(edge, forKey: Self.fadeKey)
        runningDistance = distance
    }

    private func pause() {
        guard pausesOnHover, !isPaused, let layer = hosting.layer else { return }
        let shift = (layer.presentation()?.value(forKeyPath: "transform.translation.x") as? CGFloat) ?? 0
        isPaused = true
        pausedOffset = min(abs(shift), distance)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.removeAnimation(forKey: Self.shiftKey)
        fade.removeAnimation(forKey: Self.fadeKey)
        fade.colors = edgeColors(leading: 1 - min(1, min(pausedOffset, distance - pausedOffset) / MarqueeMetric.fade))
        CATransaction.commit()
        place()
    }

    private func resume() {
        guard isPaused else { return }
        let phase = pausedOffset > 0 ? MarqueeMetric.delay + pausedOffset / MarqueeMetric.speed : 0
        isPaused = false
        pausedOffset = 0
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fade.colors = edgeColors(leading: 1)
        CATransaction.commit()
        place()
        if window != nil, bounds.width > 0, contentWidth > 0 { start(phase: phase) }
    }

    private func edgeColors(leading: CGFloat) -> [CGColor] {
        let solid = CGColor(gray: 0, alpha: 1)
        let near = CGColor(gray: 0, alpha: leading)
        let far = CGColor(gray: 0, alpha: 0)
        return isRightToLeft ? [far, solid, solid, near] : [near, solid, solid, far]
    }
}
#endif
