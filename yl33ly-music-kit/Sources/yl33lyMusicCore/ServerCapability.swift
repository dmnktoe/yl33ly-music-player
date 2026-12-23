import Foundation
import NavidromeKit

public nonisolated enum ServerCapability: String, CaseIterable, Identifiable, Sendable {
    case lyrics
    case sonicSimilarity

    public var id: Self { self }

    public var title: String {
        switch self {
        case .lyrics: String(localized: "Lyrics")
        case .sonicSimilarity: String(localized: "Sonic Similarity")
        }
    }

    public var systemImage: String {
        switch self {
        case .lyrics: "quote.bubble"
        case .sonicSimilarity: "waveform"
        }
    }

    private var extensionName: String {
        switch self {
        case .lyrics: "songLyrics"
        case .sonicSimilarity: "sonicSimilarity"
        }
    }

    static func detected(in extensions: [OpenSubsonicExtension]) -> Set<ServerCapability> {
        Set(allCases.filter { extensions.supports($0.extensionName) })
    }
}
