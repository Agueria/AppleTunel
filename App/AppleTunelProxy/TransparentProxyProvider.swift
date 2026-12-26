import Foundation
import Network
import NetworkExtension
import AppleTunelCore
import Darwin

final class TransparentProxyProvider: NETransparentProxyProvider {
    override func startProxy(options: [String: Any]? = nil, completionHandler: @escaping (Error?) -> Void) {
        let settings = NETransparentProxyNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        setTunnelNetworkSettings(settings, completionHandler: completionHandler)
    }

    override func stopProxy(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        completionHandler()
    }

    override func handleNewFlow(_ flow: NEAppProxyFlow) -> Bool {
        guard let tcp = flow as? NEAppProxyTCPFlow,
              let destination = Self.destination(of: tcp)
        else {
            return false
        }
        let exclusions = DomainList(SettingsStore.load().exclusions)
        guard FlowPolicy.shouldIntercept(host: destination.host, port: destination.port, exclusions: exclusions) else {
            return false
        }
        let relay = TransparentFlowRelay(flow: tcp, host: destination.host, port: destination.port)
        relay.start()
        return true
    }

    private static func destination(of flow: NEAppProxyTCPFlow) -> (host: String, port: UInt16)? {
        guard #available(macOS 15.0, *) else { return nil }
        switch flow.remoteFlowEndpoint {
        case .hostPort(let host, let port):
            return (Self.hostString(host), port.rawValue)
        default:
            return nil
        }
    }

    private static func hostString(_ host: NWEndpoint.Host) -> String {
        switch host {
        case .name(let name, _):
            return name
        case .ipv4(let address):
            return "\(address)"
        case .ipv6(let address):
            return "\(address)"
        @unknown default:
            return "\(host)"
        }
    }
}

enum TransparentProxyRuntime {
    static func start() {
        autoreleasepool {
            NEProvider.startSystemExtensionMode()
        }
        dispatchMain()
    }
}

private final class TransparentFlowRelay: @unchecked Sendable {
    private let flow: NEAppProxyTCPFlow
    private let host: String
    private let port: UInt16
    private var remote: Int32 = -1

    init(flow: NEAppProxyTCPFlow, host: String, port: UInt16) {
        self.flow = flow
        self.host = host
        self.port = port
    }

    func start() {
        openFlow { [weak self] error in
            guard let self else { return }
            if error != nil {
                self.flow.closeReadWithError(error)
                self.flow.closeWriteWithError(error)
                return
            }
            self.readClientHello()
        }
    }

    private func openFlow(completion: @escaping (Error?) -> Void) {
        if #available(macOS 15.0, *) {
            flow.open(withLocalFlowEndpoint: nil, completionHandler: completion)
        } else {
            completion(NSError(domain: "AppleTunel", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Transparent proxy requires macOS 15 or later."
            ]))
        }
    }

    private func readClientHello() {
        flow.readData { [weak self] data, error in
            guard let self else { return }
            if let error {
                self.close(error)
                return
            }
            guard let data, !data.isEmpty else {
                self.close(nil)
                return
            }
            self.connectAndForward(first: data)
        }
    }

    private func connectAndForward(first: Data) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            do {
                let destinations = try self.resolve()
                let fd = try self.connectFirst(destinations)
                self.remote = fd
                SocketIO.prepare(fd)
                if self.port == 443 || first.first == 0x16,
                   RelayPolicy.shouldDesync(host: self.host, exclusions: DomainList(SettingsStore.load().exclusions)) {
                    try self.sendDesynced(first, to: fd)
                } else {
                    try SocketIO.writeAll(fd, first)
                }
                self.pumpRemoteToFlow()
                self.pumpFlowToRemote()
            } catch {
                self.close(error)
            }
        }
    }

    private func resolve() throws -> [String] {
        if DomainList(SettingsStore.load().exclusions).contains(host) {
            return [host]
        }
        let semaphore = DispatchSemaphore(value: 0)
        let box = AddressBox()
        Task {
            box.addresses = (try? await DoHClient.resolveAll(self.host)) ?? []
            semaphore.signal()
        }
        semaphore.wait()
        if box.addresses.isEmpty {
            return [host]
        }
        return box.addresses
    }

    private func connectFirst(_ hosts: [String]) throws -> Int32 {
        var lastError: Error = SocketIO.IOError.system(ECONNREFUSED)
        for candidate in hosts {
            do {
                return try SocketIO.connect(host: candidate, port: port)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private func sendDesynced(_ first: Data, to fd: Int32) throws {
        guard first.first == 0x16, (try? TLSClientHello.parse(first)) != nil else {
            try SocketIO.writeAll(fd, first)
            return
        }
        let settings = SettingsStore.load()
        let memory = MethodMemory.load()
        let method = memory.method(forHost: host) ?? settings.method
        let output = try DesyncEngine.apply(first, method: method)
        for fragment in output.tcpFragments {
            try SocketIO.writeAll(fd, fragment)
        }
    }

    private func pumpRemoteToFlow() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            while self.remote >= 0 {
                do {
                    let data = try SocketIO.readSome(self.remote)
                    let group = DispatchGroup()
                    group.enter()
                    let box = ErrorBox()
                    self.flow.write(data) { error in
                        box.error = error
                        group.leave()
                    }
                    group.wait()
                    if box.error != nil {
                        self.close(box.error)
                        return
                    }
                } catch {
                    self.close(nil)
                    return
                }
            }
        }
    }

    private func pumpFlowToRemote() {
        flow.readData { [weak self] data, error in
            guard let self else { return }
            if error != nil || data == nil || data?.isEmpty == true {
                if self.remote >= 0 {
                    shutdown(self.remote, SHUT_WR)
                }
                return
            }
            if let data, self.remote >= 0 {
                try? SocketIO.writeAll(self.remote, data)
            }
            self.pumpFlowToRemote()
        }
    }

    private func close(_ error: Error?) {
        if remote >= 0 {
            Darwin.close(remote)
            remote = -1
        }
        flow.closeReadWithError(error)
        flow.closeWriteWithError(error)
    }
}

private final class AddressBox: @unchecked Sendable {
    var addresses: [String] = []
}

private final class ErrorBox: @unchecked Sendable {
    var error: Error?
}
