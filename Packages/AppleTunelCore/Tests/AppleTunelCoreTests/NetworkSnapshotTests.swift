import Foundation
import Testing
@testable import AppleTunelCore

@Suite("Network snapshot")
struct NetworkSnapshotTests {
    @Test("round-trips a snapshot")
    func roundTrip() throws {
        let snapshot = NetworkSnapshot(
            service: "Wi-Fi",
            autoProxyEnabled: false,
            autoProxyURL: "",
            socksEnabled: false,
            socksHost: "",
            socksPort: 0,
            httpsEnabled: false,
            httpsHost: "",
            httpsPort: 0,
            webEnabled: false,
            webHost: "",
            webPort: 0,
            dnsServers: ["1.1.1.1"]
        )
        let data = try snapshot.encode()
        let decoded = try NetworkSnapshot.decode(data)
        #expect(decoded == snapshot)
    }

    @Test("refuses to decode a truncated snapshot")
    func rejectsCorruptSnapshot() {
        #expect(throws: NetworkSnapshot.SnapshotError.corrupt) {
            try NetworkSnapshot.decode(Data("not-json".utf8))
        }
    }
}
