import Foundation
import Testing
@testable import yl33lyMusicCore

@Suite("Moods from ListenBrainz")
struct MoodTagsTests {
    @Test("Only tags of the recording and its release that name a mood are kept")
    func decoding() async throws {
        let json = """
        {
          "one": {
            "recording": {"name": "Song"},
            "tag": {
              "artist": [{"artist_mbid": "a", "count": 4, "tag": "sad"}],
              "recording": [{"count": 2, "tag": "energetic"}, {"count": 1, "tag": "billboard hot 100"}],
              "release_group": [{"count": 1, "release_group_mbid": "r", "tag": "melancholic"}]
            }
          },
          "two": {"tag": {}},
          "three": {}
        }
        """
        let tags = try await RecordingTags.decode(Data(json.utf8))
        #expect(tags == ["one": ["energetic", "melancholic"], "two": [], "three": []])
    }

    @Test("One request covers several songs")
    func request() throws {
        let body = try #require(try RecordingTags.request(recordingIDs: ["r1", "r2"]).httpBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["recording_mbids"] as? [String] == ["r1", "r2"])
        #expect(json["inc"] as? String == "tag")
    }
}
