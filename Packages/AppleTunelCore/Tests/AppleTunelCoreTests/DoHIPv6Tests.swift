import Foundation
import Testing
@testable import AppleTunelCore

@Suite("DoH IPv6")
struct DoHIPv6Tests {
    @Test("parses AAAA records when asked")
    func parsesAAAA() throws {
        let json = """
        {"Status":0,"Answer":[{"name":"discord.com","type":28,"TTL":60,"data":"2606:4700:0000:0000:0000:0000:6812:0001"}]}
        """
        let addresses = try DoHClient.parseJSON(Data(json.utf8), types: [28])
        #expect(addresses == ["2606:4700:0000:0000:0000:0000:6812:0001"])
    }

    @Test("keeps A-record parsing as the default")
    func defaultParseStillReadsA() throws {
        let json = """
        {"Status":0,"Answer":[{"name":"discord.com","type":1,"TTL":60,"data":"162.159.136.232"},{"name":"discord.com","type":28,"TTL":60,"data":"2606:4700::1"}]}
        """
        let addresses = try DoHClient.parseJSON(Data(json.utf8))
        #expect(addresses == ["162.159.136.232"])
    }
}
