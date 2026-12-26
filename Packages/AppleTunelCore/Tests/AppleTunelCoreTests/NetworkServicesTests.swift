import Testing
@testable import AppleTunelCore

@Suite("Network services")
struct NetworkServicesTests {
    @Test("lists enabled services and skips disabled ones")
    func listsEnabledServices() {
        let output = """
        An asterisk (*) denotes that a network service is disabled.
        USB 10/100/1000 LAN
        Thunderbolt Bridge
        Wi-Fi
        *Old VPN
        """
        #expect(NetworkServiceList.parse(output) == [
            "USB 10/100/1000 LAN",
            "Thunderbolt Bridge",
            "Wi-Fi"
        ])
    }

    @Test("builds a stable fingerprint from the default route")
    func fingerprintsDefaultRoute() {
        let route = """
           route to: default
        destination: default
               mask: default
            gateway: 192.168.1.1
          interface: en0
        """
        #expect(NetworkFingerprint.parse(routeOutput: route, ssid: "Home") == "en0|192.168.1.1|Home")
        #expect(NetworkFingerprint.parse(routeOutput: route, ssid: nil) == "en0|192.168.1.1")
    }
}
