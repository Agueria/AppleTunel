import Darwin
import Foundation
import Testing
@testable import AppleTunelCore

@Suite("Local proxy integration")
struct ProxyIntegrationTests {
    @Test("forwards a split ClientHello so the server sees the original handshake")
    func splitHelloReassemblesOnServer() throws {
        let hello = try ClientHelloFixture.discord()
        let server = try FakeTLSServer()
        defer { server.stop() }

        let proxy = ProxyServer(
            configuration: .init(
                host: "127.0.0.1",
                port: 0,
                method: .split2,
                exclusions: DomainList([])
            )
        )
        try proxy.start()
        defer { proxy.stop() }

        let client = try SocketIO.connect(host: "127.0.0.1", port: proxy.boundPort, timeoutSeconds: 3)
        defer { close(client) }

        let connect = "CONNECT 127.0.0.1:\(server.port) HTTP/1.1\r\nHost: 127.0.0.1:\(server.port)\r\n\r\n"
        try SocketIO.writeAll(client, Data(connect.utf8))
        var response = Data()
        while response.range(of: Data("\r\n\r\n".utf8)) == nil {
            response.append(try SocketIO.readSome(client, max: 1024))
        }
        #expect(String(decoding: response, as: UTF8.self).contains("200"))

        try SocketIO.writeAll(client, hello)
        let received = try server.waitForBytes(count: hello.count + 5, timeoutSeconds: 3)
        #expect(received.starts(with: Data([0x16, 0x03, 0x01])))
        #expect(received.count == hello.count + 5)
        let reconstructed = try reassembleTLSRecords(received)
        #expect(reconstructed == hello[5...])
        let parsed = try TLSClientHello.parse(hello)
        #expect(parsed.serverName == "discord.com")
    }
}

private func reassembleTLSRecords(_ data: Data) throws -> Data {
    var offset = 0
    var payload = Data()
    while offset + 5 <= data.count {
        let length = Int(data[offset + 3]) << 8 | Int(data[offset + 4])
        guard offset + 5 + length <= data.count else { break }
        payload.append(data[(offset + 5)..<(offset + 5 + length)])
        offset += 5 + length
    }
    return payload
}

final class FakeTLSServer: @unchecked Sendable {
    let port: UInt16
    private let listenFD: Int32
    private let queue = DispatchQueue(label: "appletunel.fake-tls")
    private let lock = NSLock()
    private var collected = Data()
    private var running = true

    init() throws {
        let fd = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP)
        guard fd >= 0 else { throw SocketIO.IOError.system(errno) }
        var reuse: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &reuse, socklen_t(MemoryLayout<Int32>.size))
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = 0
        addr.sin_addr = in_addr(s_addr: inet_addr("127.0.0.1"))
        let bindResult = withUnsafePointer(to: &addr) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        guard bindResult == 0, Darwin.listen(fd, 1) == 0 else {
            close(fd)
            throw SocketIO.IOError.system(errno)
        }
        var bound = sockaddr_in()
        var len = socklen_t(MemoryLayout<sockaddr_in>.size)
        _ = withUnsafeMutablePointer(to: &bound) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                getsockname(fd, $0, &len)
            }
        }
        listenFD = fd
        port = UInt16(bigEndian: bound.sin_port)
        queue.async { [weak self] in
            self?.acceptLoop()
        }
    }

    func waitForBytes(count: Int, timeoutSeconds: Int) throws -> Data {
        let deadline = Date().addingTimeInterval(TimeInterval(timeoutSeconds))
        while Date() < deadline {
            lock.lock()
            let snapshot = collected
            lock.unlock()
            if snapshot.count >= count {
                return snapshot
            }
            Thread.sleep(forTimeInterval: 0.05)
        }
        throw SocketIO.IOError.timeout
    }

    func stop() {
        running = false
        close(listenFD)
    }

    private func acceptLoop() {
        let client = Darwin.accept(listenFD, nil, nil)
        guard client >= 0 else { return }
        defer { close(client) }
        while running {
            var buffer = [UInt8](repeating: 0, count: 4096)
            let n = Darwin.read(client, &buffer, buffer.count)
            if n <= 0 { break }
            lock.lock()
            collected.append(contentsOf: buffer.prefix(n))
            lock.unlock()
        }
    }
}
