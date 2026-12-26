import Foundation
import Testing
@testable import AppleTunelCore

@Suite("DoH and DNS poison")
struct DoHAndPoisonTests {
    @Test("parses Cloudflare DNS JSON A records")
    func parsesDoHJSON() throws {
        let json = """
        {"Status":0,"Answer":[{"name":"discord.com","type":1,"TTL":290,"data":"162.159.136.232"},{"name":"discord.com","type":1,"TTL":290,"data":"162.159.137.232"}]}
        """
        let addresses = try DoHClient.parseJSON(Data(json.utf8))
        #expect(addresses == ["162.159.136.232", "162.159.137.232"])
    }

    @Test("treats 195.175.254.2 as a known block address")
    func detectsKnownBlockIP() {
        #expect(DNSPoison.isBlockAddress("195.175.254.2"))
        #expect(!DNSPoison.isBlockAddress("162.159.136.232"))
    }

    @Test("flags poison when system DNS returns the block address and DoH does not")
    func flagsPoisonMismatch() {
        let result = DNSPoison.compare(
            systemAddresses: ["195.175.254.2"],
            dohAddresses: ["162.159.136.232"]
        )
        #expect(result == .poisoned)
    }
}
