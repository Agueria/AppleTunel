import Foundation
import Testing
@testable import AppleTunelCore

@Suite("Snapshot bundle")
struct SnapshotBundleTests {
    @Test("round-trips snapshots for every service")
    func roundTripBundle() throws {
        let bundle = NetworkSnapshotBundle(snapshots: [
            sample(service: "Wi-Fi"),
            sample(service: "USB 10/100/1000 LAN")
        ])
        let decoded = try NetworkSnapshotBundle.decode(try bundle.encode())
        #expect(decoded == bundle)
    }

    @Test("migrates a legacy single-service snapshot")
    func migratesLegacySnapshot() throws {
        let legacy = try sample(service: "Wi-Fi").encode()
        let decoded = try NetworkSnapshotBundle.decode(legacy)
        #expect(decoded.snapshots.map(\.service) == ["Wi-Fi"])
    }

    @Test("refuses a corrupt bundle")
    func rejectsCorruptBundle() {
        #expect(throws: NetworkSnapshot.SnapshotError.corrupt) {
            try NetworkSnapshotBundle.decode(Data("nope".utf8))
        }
    }

    private func sample(service: String) -> NetworkSnapshot {
        NetworkSnapshot(
            service: service,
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
            dnsServers: []
        )
    }
}
