import AppleTunelCore
import Darwin
import Foundation

@main
enum AppleTunelHelper {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        if args.first == "daemon" {
            serveSocket()
            return
        }
        if args.isEmpty {
            serveStdin()
            return
        }

        let command: HelperCommand
        switch args[0] {
        case "ping":
            command = .ping
        case "snapshot":
            guard args.count >= 2 else { exit(fail("usage: snapshot <service>")) }
            command = .snapshot(service: args[1])
        case "apply-pac":
            guard args.count >= 3 else { exit(fail("usage: apply-pac <service> <url>")) }
            command = .applyPAC(service: args[1], url: args[2])
        case "restore":
            guard args.count >= 2, let data = try? Data(contentsOf: URL(fileURLWithPath: args[1])),
                  let bundle = try? NetworkSnapshotBundle.decode(data)
            else {
                exit(fail("usage: restore <snapshot.json>"))
            }
            var last = HelperResponse(ok: true, message: "restored")
            for snapshot in bundle.snapshots {
                last = HelperExecutor.run(.restore(snapshot))
                if !last.ok { break }
            }
            write(last)
            exit(last.ok ? 0 : 1)
        default:
            exit(fail("unknown command"))
        }

        let response = HelperExecutor.run(command)
        write(response)
        exit(response.ok ? 0 : 1)
    }

    private static func serveStdin() {
        while let line = readLine() {
            handleLine(line)
        }
    }

    private static func serveSocket() {
        let path = AppPaths.helperSocket.path
        unlink(path)
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { exit(1) }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        path.withCString { source in
            withUnsafeMutablePointer(to: &addr.sun_path) { pointer in
                pointer.withMemoryRebound(to: CChar.self, capacity: path.utf8.count + 1) { destination in
                    _ = strcpy(destination, source)
                }
            }
        }
        let bound = withUnsafePointer(to: &addr) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard bound == 0, listen(fd, 8) == 0 else { exit(1) }
        chmod(path, 0o666)

        while true {
            let client = accept(fd, nil, nil)
            if client < 0 { continue }
            var collected = Data()
            while collected.last != 0x0a {
                guard let chunk = try? SocketIO.readSome(client, max: 4096) else { break }
                collected.append(chunk)
                if collected.count > 1_000_000 { break }
            }
            if let line = String(data: collected, encoding: .utf8) {
                let response = decodeAndRun(line)
                if let data = try? JSONEncoder().encode(response) {
                    try? SocketIO.writeAll(client, data + Data([0x0a]))
                }
            }
            close(client)
        }
    }

    private static func handleLine(_ line: String) {
        write(decodeAndRun(line))
    }

    private static func decodeAndRun(_ line: String) -> HelperResponse {
        guard let data = line.data(using: .utf8),
              let command = try? JSONDecoder().decode(HelperCommand.self, from: data)
        else {
            return HelperResponse(ok: false, message: "invalid command")
        }
        return HelperExecutor.run(command)
    }

    private static func write(_ response: HelperResponse) {
        if let data = try? JSONEncoder.pretty.encode(response),
           let text = String(data: data, encoding: .utf8) {
            print(text)
        }
    }

    private static func fail(_ message: String) -> Int32 {
        write(HelperResponse(ok: false, message: message))
        return 1
    }
}
