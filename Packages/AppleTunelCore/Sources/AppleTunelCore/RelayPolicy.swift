import Foundation

public enum RelayPolicy {
    public static func shouldDesync(host: String, exclusions: DomainList) -> Bool {
        !exclusions.contains(host)
    }
}
