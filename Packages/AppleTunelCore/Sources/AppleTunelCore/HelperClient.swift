import Darwin
import Foundation

public enum HelperClient {
    public static func isReachable() -> Bool {
        (try? send(.ping))?.ok == true
    }

    public static func send(_ command: HelperCommand) throws -> HelperResponse {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { throw NetworkConfigurator.ConfigError.helperRejected }
        defer { close(fd) }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let path = AppPaths.helperSocket.path
        guard path.utf8.count < MemoryLayout.size(ofValue: addr.sun_path) else {
            throw NetworkConfigurator.ConfigError.helperRejected
        }
        path.withCString { source in
            withUnsafeMutablePointer(to: &addr.sun_path) { pointer in
                pointer.withMemoryRebound(to: CChar.self, capacity: path.utf8.count + 1) { destination in
                    _ = strcpy(destination, source)
                }
            }
        }

        let connected = withUnsafePointer(to: &addr) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard connected == 0 else { throw NetworkConfigurator.ConfigError.helperRejected }

        var payload = try JSONEncoder().encode(command)
        payload.append(0x0a)
        try SocketIO.writeAll(fd, payload)

        var collected = Data()
        while collected.last != 0x0a {
            collected.append(try SocketIO.readSome(fd, max: 4096))
            if collected.count > 1_000_000 { break }
        }
        return try JSONDecoder().decode(HelperResponse.self, from: collected)
    }
}
