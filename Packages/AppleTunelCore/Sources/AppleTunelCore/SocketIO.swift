import Darwin
import Foundation

public enum SocketIO {
    public enum IOError: Error {
        case closed
        case system(Int32)
        case timeout
    }

    public static func readExact(_ fd: Int32, into buffer: inout [UInt8]) throws {
        var offset = 0
        let total = buffer.count
        while offset < total {
            let remaining = total - offset
            let n = buffer.withUnsafeMutableBytes { raw in
                Darwin.read(fd, raw.baseAddress!.advanced(by: offset), remaining)
            }
            if n == 0 { throw IOError.closed }
            if n < 0 {
                if errno == EINTR { continue }
                throw IOError.system(errno)
            }
            offset += n
        }
    }

    public enum ProbeRead: Equatable {
        case data(Data)
        case closed
        case timeout
    }

    public static func probeRead(_ fd: Int32, timeoutSeconds: Int, max: Int = 16_384) -> ProbeRead {
        setTimeout(fd, seconds: timeoutSeconds)
        var buffer = [UInt8](repeating: 0, count: max)
        let n = buffer.withUnsafeMutableBytes { raw in
            Darwin.read(fd, raw.baseAddress, max)
        }
        setTimeout(fd, seconds: 15)
        if n > 0 {
            return .data(Data(buffer.prefix(n)))
        }
        if n == 0 {
            return .closed
        }
        if errno == EAGAIN || errno == EWOULDBLOCK {
            return .timeout
        }
        return .closed
    }

    public static func readSome(_ fd: Int32, max: Int = 16_384) throws -> Data {
        var buffer = [UInt8](repeating: 0, count: max)
        let n = buffer.withUnsafeMutableBytes { raw in
            Darwin.read(fd, raw.baseAddress, max)
        }
        if n == 0 { throw IOError.closed }
        if n < 0 {
            if errno == EINTR { return try readSome(fd, max: max) }
            throw IOError.system(errno)
        }
        return Data(buffer.prefix(n))
    }

    public static func writeAll(_ fd: Int32, _ data: Data) throws {
        try data.withUnsafeBytes { raw in
            var offset = 0
            let total = raw.count
            while offset < total {
                let n = Darwin.write(fd, raw.baseAddress!.advanced(by: offset), total - offset)
                if n < 0 {
                    if errno == EINTR { continue }
                    throw IOError.system(errno)
                }
                offset += n
            }
        }
    }

    public static func prepare(_ fd: Int32) {
        var yes: Int32 = 1
        setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &yes, socklen_t(MemoryLayout<Int32>.size))
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &yes, socklen_t(MemoryLayout<Int32>.size))
    }

    public static func setTimeout(_ fd: Int32, seconds: Int) {
        var tv = timeval(tv_sec: seconds, tv_usec: 0)
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
    }

    public static func connect(host: String, port: UInt16, timeoutSeconds: Int = 8) throws -> Int32 {
        var hints = addrinfo(
            ai_flags: AI_ADDRCONFIG,
            ai_family: AF_UNSPEC,
            ai_socktype: SOCK_STREAM,
            ai_protocol: IPPROTO_TCP,
            ai_addrlen: 0,
            ai_canonname: nil,
            ai_addr: nil,
            ai_next: nil
        )
        var result: UnsafeMutablePointer<addrinfo>?
        let status = getaddrinfo(host, String(port), &hints, &result)
        guard status == 0, let first = result else {
            throw IOError.system(status)
        }
        defer { freeaddrinfo(first) }

        var pointer: UnsafeMutablePointer<addrinfo>? = first
        var lastError: Int32 = ECONNREFUSED
        while let info = pointer {
            let fd = socket(info.pointee.ai_family, info.pointee.ai_socktype, info.pointee.ai_protocol)
            if fd >= 0 {
                setTimeout(fd, seconds: timeoutSeconds)
                if Darwin.connect(fd, info.pointee.ai_addr, info.pointee.ai_addrlen) == 0 {
                    return fd
                }
                lastError = errno
                close(fd)
            }
            pointer = info.pointee.ai_next
        }
        throw IOError.system(lastError)
    }

    static func setTTL(_ fd: Int32, _ ttl: Int32) {
        var value = ttl
        setsockopt(fd, IPPROTO_IP, IP_TTL, &value, socklen_t(MemoryLayout<Int32>.size))
        setsockopt(fd, IPPROTO_IPV6, IPV6_UNICAST_HOPS, &value, socklen_t(MemoryLayout<Int32>.size))
    }
}
