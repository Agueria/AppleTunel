import Darwin
import Foundation

public final class ProxyServer: @unchecked Sendable {
    public struct Configuration: Sendable {
        public var host: String
        public var port: UInt16
        public var method: DesyncMethod
        public var exclusions: DomainList
        public var automaticMethod: Bool
        public var hostMethods: [String: DesyncMethod]
        public var onHostMethod: (@Sendable (String, DesyncMethod) -> Void)?

        public init(
            host: String = "127.0.0.1",
            port: UInt16 = 19_473,
            method: DesyncMethod = .split2,
            exclusions: DomainList = DomainList(DefaultExclusions.domains),
            automaticMethod: Bool = true,
            hostMethods: [String: DesyncMethod] = [:],
            onHostMethod: (@Sendable (String, DesyncMethod) -> Void)? = nil
        ) {
            self.host = host
            self.port = port
            self.method = method
            self.exclusions = exclusions
            self.automaticMethod = automaticMethod
            self.hostMethods = hostMethods
            self.onHostMethod = onHostMethod
        }
    }

    public enum ServerError: Error {
        case bindFailed
        case alreadyRunning
    }

    private let configuration: Configuration
    private let queue = DispatchQueue(label: "app.appletunel.proxy", attributes: .concurrent)
    private var listenFD: Int32 = -1
    private var running = false
    private var actualPort: UInt16
    private var hostMethods: [String: DesyncMethod]
    private let lock = NSLock()

    public init(configuration: Configuration = Configuration()) {
        self.configuration = configuration
        self.actualPort = configuration.port
        self.hostMethods = configuration.hostMethods
    }

    public var isRunning: Bool {
        lock.lock()
        defer { lock.unlock() }
        return running
    }

    public var boundPort: UInt16 {
        lock.lock()
        defer { lock.unlock() }
        return actualPort
    }

    public func start() throws {
        lock.lock()
        defer { lock.unlock() }
        if running { throw ServerError.alreadyRunning }

        let fd = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP)
        guard fd >= 0 else { throw ServerError.bindFailed }
        var reuse: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &reuse, socklen_t(MemoryLayout<Int32>.size))

        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = configuration.port.bigEndian
        addr.sin_addr = in_addr(s_addr: inet_addr(configuration.host))

        let bindResult = withUnsafePointer(to: &addr) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        guard bindResult == 0, Darwin.listen(fd, 128) == 0 else {
            close(fd)
            throw ServerError.bindFailed
        }

        var bound = sockaddr_in()
        var boundLen = socklen_t(MemoryLayout<sockaddr_in>.size)
        _ = withUnsafeMutablePointer(to: &bound) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                getsockname(fd, $0, &boundLen)
            }
        }

        listenFD = fd
        actualPort = UInt16(bigEndian: bound.sin_port)
        running = true
        queue.async { [weak self] in
            self?.acceptLoop()
        }
    }

    public func stop() {
        lock.lock()
        running = false
        let fd = listenFD
        listenFD = -1
        lock.unlock()
        if fd >= 0 {
            close(fd)
        }
    }

    public static func isListening(host: String = "127.0.0.1", port: UInt16) -> Bool {
        guard let fd = try? SocketIO.connect(host: host, port: port, timeoutSeconds: 1) else {
            return false
        }
        close(fd)
        return true
    }

    private func acceptLoop() {
        while true {
            lock.lock()
            let fd = listenFD
            let shouldRun = running
            lock.unlock()
            guard shouldRun, fd >= 0 else { return }

            var addr = sockaddr_in()
            var len = socklen_t(MemoryLayout<sockaddr_in>.size)
            let client = withUnsafeMutablePointer(to: &addr) { pointer in
                pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    Darwin.accept(fd, $0, &len)
                }
            }
            if client < 0 { continue }
            queue.async { [weak self] in
                self?.handle(client)
            }
        }
    }

    private func handle(_ client: Int32) {
        defer { close(client) }
        SocketIO.setTimeout(client, seconds: 15)
        SocketIO.prepare(client)
        do {
            var peek = [UInt8](repeating: 0, count: 1)
            let n = recv(client, &peek, 1, MSG_PEEK)
            guard n == 1 else { return }
            if peek[0] == 0x05 {
                let target = try SOCKS5.readTarget(from: client)
                try SOCKS5.writeSuccess(client)
                try relay(client: client, target: target, leftover: Data())
            } else {
                try handleHTTP(client)
            }
        } catch {
            return
        }
    }

    private func handleHTTP(_ client: Int32) throws {
        var buffer = Data()
        while buffer.range(of: Data("\r\n\r\n".utf8)) == nil {
            buffer.append(try SocketIO.readSome(client, max: 2048))
            if buffer.count > 16_384 { return }
        }
        let header = String(decoding: buffer, as: UTF8.self)
        if header.hasPrefix("GET /proxy.pac") {
            let pac = PACGenerator.make(
                proxyHost: configuration.host,
                proxyPort: boundPort,
                exclusions: configuration.exclusions.domains
            )
            let body = Data(pac.utf8)
            let response = """
            HTTP/1.1 200 OK\r
            Content-Type: application/x-ns-proxy-autoconfig\r
            Content-Length: \(body.count)\r
            Connection: close\r
            \r

            """
            try SocketIO.writeAll(client, Data(response.utf8) + body)
            return
        }

        let target = try HTTPProxyParser.parse(buffer)
        let headerEnd = buffer.range(of: Data("\r\n\r\n".utf8))!.upperBound
        let leftover = Data(buffer[headerEnd...])
        if header.hasPrefix("CONNECT ") {
            try SocketIO.writeAll(client, Data("HTTP/1.1 200 Connection Established\r\n\r\n".utf8))
            try relay(client: client, target: target, leftover: leftover)
        } else {
            try relay(client: client, target: target, leftover: rewriteOriginForm(buffer))
        }
    }

    private func rewriteOriginForm(_ request: Data) -> Data {
        guard let headerEnd = request.range(of: Data("\r\n\r\n".utf8)) else { return request }
        let header = String(decoding: request[..<headerEnd.lowerBound], as: UTF8.self)
        var lines = header.split(separator: "\r\n", omittingEmptySubsequences: false).map(String.init)
        guard let first = lines.first else { return request }
        let parts = first.split(separator: " ")
        guard parts.count >= 3, let url = URL(string: String(parts[1])), url.scheme != nil else {
            return request
        }
        var path = url.path.isEmpty ? "/" : url.path
        if let query = url.query { path += "?\(query)" }
        lines[0] = "\(parts[0]) \(path) \(parts[2])"
        var rebuilt = Data((lines.joined(separator: "\r\n") + "\r\n\r\n").utf8)
        rebuilt.append(request[headerEnd.upperBound...])
        return rebuilt
    }

    private func relay(client: Int32, target: ProxyTarget, leftover: Data) throws {
        let destinations = try resolveDestinations(target)
        var first = leftover
        if first.isEmpty {
            first = try SocketIO.readSome(client)
        }

        let shouldDesync = (target.port == 443 || first.first == 0x16)
            && RelayPolicy.shouldDesync(host: target.host, exclusions: configuration.exclusions)
        let methods = shouldDesync
            ? HostMethodPolicy.order(
                rememberedHost: rememberedMethod(for: target.host, hello: first),
                networkMethod: configuration.method,
                automatic: configuration.automaticMethod
            )
            : [configuration.method]

        var lastError: Error = SocketIO.IOError.system(ECONNREFUSED)
        for (index, method) in methods.enumerated() {
            do {
                let remote = try connectFirst(destinations, port: target.port)
                SocketIO.setTimeout(remote, seconds: 15)
                SocketIO.prepare(remote)
                if shouldDesync {
                    try sendDesynced(first, to: remote, hostHint: target.host, method: method)
                    switch SocketIO.probeRead(remote, timeoutSeconds: 2) {
                    case .data(let probe):
                        if HandshakeProbe.looksSuccessful(probe) {
                            rememberSuccess(host: target.host, hello: first, method: method)
                            try SocketIO.writeAll(client, probe)
                            try pipeBoth(client: client, remote: remote)
                            return
                        }
                        if index < methods.count - 1 {
                            close(remote)
                            continue
                        }
                        try SocketIO.writeAll(client, probe)
                    case .closed:
                        if index < methods.count - 1 {
                            close(remote)
                            continue
                        }
                    case .timeout:
                        break
                    }
                } else {
                    try SocketIO.writeAll(remote, first)
                }
                try pipeBoth(client: client, remote: remote)
                return
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private func pipeBoth(client: Int32, remote: Int32) throws {
        defer { close(remote) }
        let group = DispatchGroup()
        group.enter()
        queue.async {
            Self.pipe(from: client, to: remote)
            group.leave()
        }
        group.enter()
        queue.async {
            Self.pipe(from: remote, to: client)
            group.leave()
        }
        group.wait()
    }

    private func rememberedMethod(for host: String, hello: Data) -> DesyncMethod? {
        lock.lock()
        let snapshot = hostMethods
        lock.unlock()
        if let method = snapshot[host.lowercased()] {
            return method
        }
        if let name = (try? TLSClientHello.parse(hello))?.serverName.lowercased() {
            return snapshot[name] ?? snapshot.first { name.hasSuffix("." + $0.key) }?.value
        }
        return snapshot.first { host.lowercased().hasSuffix("." + $0.key) }?.value
    }

    private func rememberSuccess(host: String, hello: Data, method: DesyncMethod) {
        let name = ((try? TLSClientHello.parse(hello))?.serverName ?? host).lowercased()
        lock.lock()
        hostMethods[name] = method
        lock.unlock()
        configuration.onHostMethod?(name, method)
    }

    private func resolveDestinations(_ target: ProxyTarget) throws -> [String] {
        if configuration.exclusions.contains(target.host) {
            return [target.host]
        }
        if DNSPoison.isBlockAddress(target.host) {
            return [target.host]
        }
        if isIPAddress(target.host) {
            return [target.host]
        }
        let addresses = try runBlocking {
            try await DoHClient.resolveAll(target.host)
        }
        guard !addresses.isEmpty else {
            throw DoHClient.ClientError.noAddresses
        }
        return addresses
    }

    private func connectFirst(_ hosts: [String], port: UInt16) throws -> Int32 {
        var lastError: Error = SocketIO.IOError.system(ECONNREFUSED)
        for host in hosts {
            do {
                return try SocketIO.connect(host: host, port: port)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private func sendDesynced(_ first: Data, to remote: Int32, hostHint: String, method: DesyncMethod) throws {
        guard first.first == 0x16, (try? TLSClientHello.parse(first)) != nil else {
            if isIPAddress(hostHint), let parsed = try? TLSClientHello.parse(first) {
                let addresses = try runBlocking { try await DoHClient.resolve(parsed.serverName) }
                if let real = addresses.first, real != hostHint {
                    // already connected; desync still applies on this socket
                    _ = real
                }
            }
            try SocketIO.writeAll(remote, first)
            return
        }

        let output = try DesyncEngine.apply(first, method: method)
        if output.disorder, output.tcpFragments.count == 2 {
            SocketIO.setTTL(remote, 1)
            try SocketIO.writeAll(remote, output.tcpFragments[1])
            SocketIO.setTTL(remote, 64)
            try SocketIO.writeAll(remote, output.tcpFragments[0])
            try SocketIO.writeAll(remote, output.tcpFragments[1])
            return
        }
        if output.oob, output.tcpFragments.count == 2 {
            var packet = output.payload
            let pos = output.tcpFragments[0].count
            if packet.count > pos {
                let original = packet[pos]
                packet[pos] = UInt8(ascii: "a")
                _ = packet.withUnsafeBytes { raw in
                    Darwin.send(remote, raw.baseAddress, pos + 1, Int32(MSG_OOB))
                }
                packet[pos] = original
                try SocketIO.writeAll(remote, Data(packet[(pos + 1)...]))
                return
            }
        }
        for fragment in output.tcpFragments {
            try SocketIO.writeAll(remote, fragment)
        }
    }

    private static func pipe(from source: Int32, to destination: Int32) {
        while true {
            var buffer = [UInt8](repeating: 0, count: 16_384)
            let n = Darwin.read(source, &buffer, buffer.count)
            if n <= 0 { break }
            var sent = 0
            while sent < n {
                let w = buffer.withUnsafeBytes { raw in
                    Darwin.write(destination, raw.baseAddress!.advanced(by: sent), n - sent)
                }
                if w <= 0 { return }
                sent += w
            }
        }
        shutdown(destination, SHUT_WR)
    }

    private func isIPAddress(_ value: String) -> Bool {
        var addr4 = in_addr()
        var addr6 = in6_addr()
        return value.withCString { inet_pton(AF_INET, $0, &addr4) == 1 || inet_pton(AF_INET6, $0, &addr6) == 1 }
    }

    private func runBlocking<T>(_ work: @escaping @Sendable () async throws -> T) throws -> T {
        let semaphore = DispatchSemaphore(value: 0)
        let box = ResultBox<T>()
        Task {
            do {
                box.result = .success(try await work())
            } catch {
                box.result = .failure(error)
            }
            semaphore.signal()
        }
        semaphore.wait()
        return try box.result!.get()
    }
}

private final class ResultBox<T>: @unchecked Sendable {
    var result: Result<T, Error>?
}
