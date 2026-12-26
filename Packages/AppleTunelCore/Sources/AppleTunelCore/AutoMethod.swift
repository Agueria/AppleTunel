import Foundation

public enum AutoMethod {
    public static func measure(proxyPort: UInt16, method: DesyncMethod) async -> MethodResult {
        let tls13 = await HTTPSProbe.check(host: "discord.com", tls12: false, proxyPort: proxyPort)
        let tls12 = await HTTPSProbe.check(host: "updates.discord.com", tls12: true, proxyPort: proxyPort)
        _ = method
        return MethodResult(discordTLS13: tls13, discordTLS12: tls12)
    }

    public static func select(
        startProxy: (DesyncMethod) throws -> UInt16
    ) async -> DesyncMethod? {
        var results: [DesyncMethod: MethodResult] = [:]
        for method in DesyncMethod.automaticOrder {
            do {
                let port = try startProxy(method)
                results[method] = await measure(proxyPort: port, method: method)
                if results[method]?.passed == true {
                    return method
                }
            } catch {
                results[method] = MethodResult(discordTLS13: false, discordTLS12: false)
            }
        }
        return MethodSelector.choose(results)
    }
}
