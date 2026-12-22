import Foundation
import NavidromeKit
import Testing
@testable import yl33lyMusicCore

@Suite("Integrations")
@MainActor
struct IntegrationTests {
    @Test("A service follows its default until it is switched")
    func switching() throws {
        let name = "IntegrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        for service in OutsideService.allCases {
            #expect(service.isEnabled(in: defaults) == service.isOnByDefault)
            defaults.set(!service.isOnByDefault, forKey: service.key)
            #expect(service.isEnabled(in: defaults) != service.isOnByDefault)
        }
    }

    @Test("Capabilities come from the extensions the server announces")
    func capabilities() throws {
        let extensions = try JSONDecoder().decode([OpenSubsonicExtension].self, from: Data("""
        [{"name":"songLyrics","versions":[1,2]},{"name":"sonicSimilarity","versions":[1]},{"name":"formPost","versions":[1]}]
        """.utf8))
        #expect(ServerCapability.detected(in: extensions) == [.lyrics, .sonicSimilarity])
        #expect(ServerCapability.detected(in: []).isEmpty)
    }
}
