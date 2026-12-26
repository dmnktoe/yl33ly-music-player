import Foundation
import Synchronization

public final class SpectrumAnalyzer: Sendable {
    public static let bandCount = 5

    private let state = Mutex(SpectrumState())

    public init() {}

    public func levels() -> [Float]? {
        levels(at: Self.now)
    }

    func levels(at time: TimeInterval) -> [Float]? {
        state.withLock { $0.levels(at: time) }
    }

    func isWatched(at time: TimeInterval = SpectrumAnalyzer.now) -> Bool {
        state.withLock { $0.isWatched(at: time) }
    }

    func append(frames: Int, sampleRate: Double, at time: TimeInterval = SpectrumAnalyzer.now, sample: (Int) -> Float) {
        state.withLock { $0.append(frames: frames, sampleRate: sampleRate, at: time, sample: sample) }
    }

    static var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
}

private struct SpectrumState {
    private struct Moment {
        var due: TimeInterval
        var levels: SIMD8<Float>
    }

    private var sampleRate = 0.0
    private var hopLength = 1
    private var first = BandPass()
    private var second = BandPass()
    private var power = SIMD8<Float>.zero
    private var gathered = 0
    private var reference = SIMD8<Float>(repeating: SpectrumState.quietest)
    private var shown = SIMD8<Float>.zero
    private var moments = [Moment](repeating: Moment(due: -.infinity, levels: .zero), count: SpectrumState.capacity)
    private var newest = 0
    private var lastRead = -TimeInterval.infinity

    func isWatched(at time: TimeInterval) -> Bool {
        time - lastRead < Self.attention
    }

    mutating func levels(at time: TimeInterval) -> [Float]? {
        lastRead = time
        guard time - moments[newest].due < Self.patience else { return nil }
        var index = newest
        var following = newest
        for _ in 1..<Self.capacity where moments[index].due > time {
            following = index
            index = (index + Self.capacity - 1) % Self.capacity
        }
        let (from, to) = (moments[index], moments[following])
        guard from.due <= time else { return nil }
        let span = to.due - from.due
        let progress = span > 0 && span < Self.patience ? Float(min((time - from.due) / span, 1)) : 0
        let levels = from.levels + (to.levels - from.levels) * progress
        return (0..<SpectrumAnalyzer.bandCount).map { levels[$0] }
    }

    mutating func append(frames: Int, sampleRate: Double, at time: TimeInterval, sample: (Int) -> Float) {
        guard frames > 0, sampleRate > 0, isWatched(at: time) else { return }
        if sampleRate != self.sampleRate { prepare(sampleRate) }
        let step = Double(hopLength) / sampleRate
        var due = moments[newest].due + step
        if due < time || due > time + Self.backlog { due = time }
        for index in 0..<frames {
            let value = sample(index)
            let filtered = second.process(first.process(SIMD8(repeating: value.isFinite ? value : 0)))
            power += filtered * filtered
            gathered += 1
            guard gathered == hopLength else { continue }
            finishHop(due: due, step: step)
            due += step
        }
    }

    private mutating func prepare(_ sampleRate: Double) {
        self.sampleRate = sampleRate
        hopLength = max(1, Int(sampleRate / Self.rate))
        first = BandPass(centers: Self.centers, sampleRate: sampleRate)
        second = first
        power = .zero
        gathered = 0
    }

    private mutating func finishHop(due: TimeInterval, step: TimeInterval) {
        var loudness = SIMD8<Float>(repeating: Self.quietest)
        for band in 0..<SpectrumAnalyzer.bandCount {
            loudness[band] = 10 * log10(power[band] / Float(hopLength) + Self.leastPower) + Self.tilt[band]
        }
        power = .zero
        gathered = 0

        reference = pointwiseMax(loudness, reference - Self.referenceFall * Float(step))
        let floor = max(reference.max() - Self.allowance, Self.quietest)
        let ceiling = pointwiseMax(reference, SIMD8(repeating: floor))
        let level = (loudness - ceiling) / Self.range + 1
        shown = pointwiseMax(level.clamped(lowerBound: .zero, upperBound: .one), shown - Self.release * Float(step))
        newest = (newest + 1) % Self.capacity
        moments[newest] = Moment(due: due, levels: shown)
    }

    private static let centers: [Double] = [80, 250, 800, 2_500, 8_000]
    private static let tilt: [Float] = [0, 3, 6, 9, 12]
    private static let rate = 60.0
    private static let capacity = 64
    private static let attention: TimeInterval = 1
    private static let patience: TimeInterval = 0.25
    private static let backlog: TimeInterval = 0.1
    private static let quietest: Float = -50
    private static let leastPower: Float = 1e-12
    private static let referenceFall: Float = 3
    private static let allowance: Float = 6
    private static let range: Float = 24
    private static let release: Float = 4
}

private struct BandPass {
    private var input = SIMD8<Float>.zero
    private var a1 = SIMD8<Float>.zero
    private var a2 = SIMD8<Float>.zero
    private var z1 = SIMD8<Float>.zero
    private var z2 = SIMD8<Float>.zero

    init() {}

    init(centers: [Double], sampleRate: Double) {
        for (band, center) in centers.enumerated() {
            let angle = 2 * Double.pi * min(center / sampleRate, Self.highestShare)
            let alpha = sin(angle) / (2 * Self.quality)
            input[band] = Float(alpha / (1 + alpha))
            a1[band] = Float(-2 * cos(angle) / (1 + alpha))
            a2[band] = Float((1 - alpha) / (1 + alpha))
        }
    }

    mutating func process(_ value: SIMD8<Float>) -> SIMD8<Float> {
        let scaled = input * value
        let output = scaled + z1
        z1 = z2 - a1 * output
        z2 = -scaled - a2 * output
        return output
    }

    private static let quality = 1.2
    private static let highestShare = 0.4
}
