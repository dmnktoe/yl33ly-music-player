import AVFoundation
import Foundation
import MediaToolbox
import Synchronization

public enum StreamTap {
    public static func mix(for track: AVAssetTrack, feeding analyzer: SpectrumAnalyzer) -> AVAudioMix? {
        let context = Unmanaged.passRetained(StreamTapContext(analyzer: analyzer))
        var callbacks = MTAudioProcessingTapCallbacks(
            version: kMTAudioProcessingTapCallbacksVersion_0,
            clientInfo: context.toOpaque(),
            init: { _, clientInfo, storage in storage.pointee = clientInfo },
            finalize: { tap in
                Unmanaged<StreamTapContext>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).release()
            },
            prepare: { tap, _, format in
                StreamTapContext.of(tap).prepare(format.pointee)
            },
            unprepare: { _ in },
            process: { tap, frames, _, buffers, framesOut, flagsOut in
                guard MTAudioProcessingTapGetSourceAudio(tap, frames, buffers, flagsOut, nil, framesOut) == noErr else { return }
                StreamTapContext.of(tap).process(buffers, frames: framesOut.pointee)
            }
        )
        var tap: MTAudioProcessingTap?
        let status = MTAudioProcessingTapCreate(
            kCFAllocatorDefault, &callbacks, kMTAudioProcessingTapCreationFlag_PreEffects, &tap
        )
        guard status == noErr, let tap else {
            context.release()
            return nil
        }
        let parameters = AVMutableAudioMixInputParameters(track: track)
        parameters.audioTapProcessor = tap
        let mix = AVMutableAudioMix()
        mix.inputParameters = [parameters]
        return mix
    }
}

private final class StreamTapContext: Sendable {
    private let analyzer: SpectrumAnalyzer
    private let sampleRate = Mutex(0.0)

    init(analyzer: SpectrumAnalyzer) {
        self.analyzer = analyzer
    }

    static func of(_ tap: MTAudioProcessingTap) -> StreamTapContext {
        Unmanaged<StreamTapContext>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).takeUnretainedValue()
    }

    func prepare(_ format: AudioStreamBasicDescription) {
        let isReadable = format.mFormatID == kAudioFormatLinearPCM
            && format.mFormatFlags & kAudioFormatFlagIsFloat != 0 && format.mBitsPerChannel == 32
        sampleRate.withLock { $0 = isReadable ? format.mSampleRate : 0 }
    }

    func process(_ list: UnsafeMutablePointer<AudioBufferList>, frames: CMItemCount) {
        let sampleRate = sampleRate.withLock { $0 }
        guard sampleRate > 0, analyzer.isWatched() else { return }
        let buffers = UnsafeMutableAudioBufferListPointer(list)
        guard let left = buffers.first, let data = left.mData?.assumingMemoryBound(to: Float.self) else { return }
        let stride = max(Int(left.mNumberChannels), 1)
        let count = min(frames, Int(left.mDataByteSize) / MemoryLayout<Float>.size / stride)
        if stride > 1 {
            analyzer.append(frames: count, sampleRate: sampleRate) { (data[$0 * stride] + data[$0 * stride + 1]) / 2 }
        } else if buffers.count > 1, let other = buffers[1].mData?.assumingMemoryBound(to: Float.self) {
            analyzer.append(frames: count, sampleRate: sampleRate) { (data[$0] + other[$0]) / 2 }
        } else {
            analyzer.append(frames: count, sampleRate: sampleRate) { data[$0] }
        }
    }
}
