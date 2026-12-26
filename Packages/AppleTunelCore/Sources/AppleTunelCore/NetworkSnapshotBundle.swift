import Foundation

public struct NetworkSnapshotBundle: Equatable, Codable, Sendable {
    public var snapshots: [NetworkSnapshot]

    public init(snapshots: [NetworkSnapshot]) {
        self.snapshots = snapshots
    }

    public func encode() throws -> Data {
        try JSONEncoder.pretty.encode(self)
    }

    public static func decode(_ data: Data) throws -> NetworkSnapshotBundle {
        if let bundle = try? JSONDecoder().decode(NetworkSnapshotBundle.self, from: data) {
            return bundle
        }
        if let snapshot = try? NetworkSnapshot.decode(data) {
            return NetworkSnapshotBundle(snapshots: [snapshot])
        }
        throw NetworkSnapshot.SnapshotError.corrupt
    }
}
