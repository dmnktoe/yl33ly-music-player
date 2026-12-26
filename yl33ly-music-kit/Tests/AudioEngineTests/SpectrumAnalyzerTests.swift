import Foundation
import Testing
@testable import AudioEngine

@Suite("Spectrum analyzer")
struct SpectrumAnalyzerTests {
    private static let rate = 48_000.0

    private func feed(
        _ analyzer: SpectrumAnalyzer, seconds: Double, from start: TimeInterval = 0, buffer: Int = 4_800,
        sampleRate: Double = SpectrumAnalyzerTests.rate, sample: (Double) -> Double
    ) -> [[Float]?] {
        var read: [[Float]?] = []
        for index in 0..<Int(seconds * sampleRate / Double(buffer)) {
            let offset = Double(index * buffer) / sampleRate
            _ = analyzer.levels(at: start + offset)
            analyzer.append(frames: buffer, sampleRate: sampleRate, at: start + offset) { frame in
                Float(sample(offset + Double(frame) / sampleRate))
            }
            for part in 0..<5 {
                read.append(analyzer.levels(at: start + offset + Double(part * buffer) / sampleRate / 5))
            }
        }
        return read
    }

    private func tone(_ frequency: Double, _ amplitude: Double = 0.5) -> (Double) -> Double {
        { sin(2 * .pi * frequency * $0) * amplitude }
    }

    @Test("A tone moves the bar of its own band", arguments: [(80.0, 0), (250, 1), (800, 2), (2_500, 3), (8_000, 4)])
    func toneMovesItsBand(frequency: Double, band: Int) throws {
        let levels = try #require(feed(SpectrumAnalyzer(), seconds: 1, sample: tone(frequency)).last ?? nil)
        #expect(levels.count == SpectrumAnalyzer.bandCount)
        #expect(levels[band] > 0.9)
        for other in levels.indices where other != band {
            #expect(levels[other] < levels[band] - 0.2)
        }
    }

    @Test("A beat rises and falls within one buffer")
    func followsBeats() {
        let kick = tone(80)
        let read = feed(SpectrumAnalyzer(), seconds: 4) { time in
            time.truncatingRemainder(dividingBy: 0.5) < 0.1 ? kick(time) : 0
        }
        let bass = read.dropFirst(read.count / 2).compactMap { $0?[0] }
        #expect((bass.max() ?? 0) > 0.9)
        #expect((bass.min() ?? 1) < 0.1)
        let peaks = zip(bass, bass.dropFirst()).filter { $0 <= 0.5 && $1 > 0.5 }.count
        #expect((3...5).contains(peaks))
    }

    @Test("A quiet recording moves the bars like a loud one")
    func adaptsToLoudness() throws {
        let loud = try #require(feed(SpectrumAnalyzer(), seconds: 1, sample: tone(800, 0.8)).last ?? nil)
        let quiet = try #require(feed(SpectrumAnalyzer(), seconds: 1, sample: tone(800, 0.05)).last ?? nil)
        for (left, right) in zip(loud, quiet) {
            #expect(abs(left - right) < 0.05)
        }
    }

    @Test("Silence and noise below hearing leave the bars down")
    func silenceStaysDown() throws {
        for amplitude in [0, 0.000_01] {
            let levels = try #require(feed(SpectrumAnalyzer(), seconds: 1, sample: tone(800, amplitude)).last ?? nil)
            #expect(levels.allSatisfy { $0 < 0.05 })
        }
    }

    @Test("Without new sound there are no levels")
    func goesStale() {
        let analyzer = SpectrumAnalyzer()
        #expect(analyzer.levels(at: 0) == nil)
        _ = feed(analyzer, seconds: 1, sample: tone(800))
        #expect(analyzer.levels(at: 1) != nil)
        #expect(analyzer.levels(at: 1.5) == nil)
    }

    @Test("Nothing is measured while nobody looks")
    func restsUnwatched() {
        let analyzer = SpectrumAnalyzer()
        #expect(!analyzer.isWatched(at: 0))
        analyzer.append(frames: 4_800, sampleRate: Self.rate, at: 10) { _ in 0.5 }
        #expect(analyzer.levels(at: 10.05) == nil)
        #expect(analyzer.isWatched(at: 10.5))
        #expect(!analyzer.isWatched(at: 12))
    }

    @Test("Every buffer size and sample rate gives steady levels", arguments: [(1_024, 44_100.0), (4_410, 44_100), (19_200, 48_000), (4_800, 96_000), (1_024, 16_000)])
    func anyFormat(buffer: Int, sampleRate: Double) {
        let read = feed(SpectrumAnalyzer(), seconds: 2, buffer: buffer, sampleRate: sampleRate, sample: tone(800))
        let settled = read.dropFirst(read.count / 2)
        #expect(settled.allSatisfy { ($0?[2] ?? 0) > 0.9 })
    }
}
