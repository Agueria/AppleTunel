import Foundation
import Network
import Security

enum TLSSocket {
    static func httpsGET(ip: String, port: UInt16, serverName: String, request: String) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            let tls = NWProtocolTLS.Options()
            sec_protocol_options_set_tls_server_name(tls.securityProtocolOptions, serverName)
            let parameters = NWParameters(tls: tls)
            let connection = NWConnection(
                host: NWEndpoint.Host(ip),
                port: NWEndpoint.Port(rawValue: port)!,
                using: parameters
            )
            let box = ResumeBox(continuation)

            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    connection.send(content: Data(request.utf8), completion: .contentProcessed { error in
                        if let error {
                            box.fail(error)
                            connection.cancel()
                            return
                        }
                        receiveAll(connection, collected: Data(), box: box)
                    })
                case .failed(let error):
                    box.fail(error)
                    connection.cancel()
                case .cancelled:
                    box.fail(DoHClient.ClientError.transport("cancelled"))
                default:
                    break
                }
            }
            connection.start(queue: .global(qos: .userInitiated))
            DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + DoHClient.requestTimeout) {
                box.fail(DoHClient.ClientError.transport("timeout"))
                connection.cancel()
            }
        }
    }

    private static func receiveAll(_ connection: NWConnection, collected: Data, box: ResumeBox) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { data, _, isComplete, error in
            if let error {
                box.fail(error)
                connection.cancel()
                return
            }
            var next = collected
            if let data { next.append(data) }
            if isComplete {
                box.succeed(next)
                connection.cancel()
            } else {
                receiveAll(connection, collected: next, box: box)
            }
        }
    }
}

private final class ResumeBox: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Data, Error>?

    init(_ continuation: CheckedContinuation<Data, Error>) {
        self.continuation = continuation
    }

    func succeed(_ data: Data) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        pending?.resume(returning: data)
    }

    func fail(_ error: Error) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        pending?.resume(throwing: error)
    }
}
