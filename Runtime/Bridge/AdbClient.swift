// Adapted from Inquiline v0.16.0, AdbClient.swift (Apache-2.0, see LICENSE).
// QuadBlocks changes: per-VM socket, bounded packet length, no file transfer.
import Darwin
import Foundation

/// A small client for Android's adb protocol, talking directly to adbd in the VM.
/// Each stream gets its own connection, so a slow stream can't hold up another.
struct AdbClient {
    let path: String
    private static let maxPayload = 1 << 20

    /// Runs a command and returns its output. Android's exit status isn't reported.
    /// With a `timeout`, a command that doesn't finish in time returns what it has so far.
    func shell(_ command: String, timeout: Int = 0) throws -> String {
        try run(service: "shell,raw:\(command)", timeout: timeout)
    }

    /// Opens a stream and returns a socket for it. Closing the socket closes the stream.
    func open(_ service: String, writeChunk: Int = 64 * 1024) throws -> Int32 {
        let connection = try Connection(path: path, service: service)
        var pair: [Int32] = [0, 0]
        guard socketpair(AF_UNIX, SOCK_STREAM, 0, &pair) == 0 else {
            connection.close()
            throw RuntimeError("Could not create a socket.")
        }
        // Both forwarding threads retain this end until they finish. Closing it in
        // either thread alone could let another VM reuse the descriptor too soon.
        let mine = FileHandle(fileDescriptor: pair[0], closeOnDealloc: true)
        Self.startThread("inquiline.adb-read") {
            connection.receive { data in
                data.withUnsafeBytes { Self.writeAll(mine.fileDescriptor, $0) }
            }
            // Wakes the writing thread, which releases the socket.
            Darwin.shutdown(mine.fileDescriptor, SHUT_RDWR)
        }
        Self.startThread("inquiline.adb-write") {
            var buffer = [UInt8](repeating: 0, count: writeChunk)
            while case let count = recv(mine.fileDescriptor, &buffer, buffer.count, 0), count > 0 {
                guard (try? connection.send(Data(buffer[0..<count]))) != nil else { break }
            }
            connection.close()
        }
        return pair[1]
    }

    private func run(service: String, timeout: Int = 0) throws -> String {
        let connection = try Connection(path: path, service: service)
        defer { connection.close() }
        connection.setReceiveTimeout(seconds: timeout)
        var output = Data()
        connection.receive { output.append($0) }
        return String(decoding: output, as: UTF8.self)
    }

    private static func startThread(_ name: String, _ body: @escaping () -> Void) {
        let thread = Thread(block: body)
        thread.name = name
        thread.start()
    }

    private static func writeAll(_ fd: Int32, _ bytes: UnsafeRawBufferPointer) {
        var offset = 0
        while offset < bytes.count {
            let sent = Darwin.send(fd, bytes.baseAddress! + offset, bytes.count - offset, 0)
            if sent <= 0 { return }
            offset += sent
        }
    }

    private final class Connection {
        private enum Command: UInt32 {
            case connect = 0x4E58_4E43 // CNXN
            case open = 0x4E45_504F // OPEN
            case okay = 0x5941_4B4F // OKAY
            case close = 0x4553_4C43 // CLSE
            case write = 0x4554_5257 // WRTE
        }
        private static let version: UInt32 = 0x0100_0001 // packets without checksums
        private static let localID: UInt32 = 1

        private var fd: Int32 = -1
        private let writeLock = NSLock()
        /// adb lets one write be on its way at a time: the next waits for Android's OKAY. A
        /// condition, not a semaphore: a connection that ends while a write waits, or after
        /// one took its turn, would leave a semaphore below its start, which ends the app.
        private let turn = NSCondition()
        private var mayWrite = true
        private var ended = false
        private var remoteID: UInt32 = 0
        private var payloadLimit = AdbClient.maxPayload

        init(path: String, service: String) throws {
            try connect(path)
            do {
                try sendPacket(.open, Self.localID, 0, Data((service + "\0").utf8))
                let reply = try readPacket()
                guard reply.command == Command.okay.rawValue else { throw Unavailable() }
                remoteID = reply.arg0
                setReceiveTimeout(seconds: 0)
            } catch {
                Darwin.close(fd)
                throw error
            }
        }

        /// A connection can drop for a few seconds after Android starts, so this
        /// tries again a few times before giving up.
        private func connect(_ path: String) throws {
            var attempts = 2
            while true {
                do {
                    fd = try ScrcpyServer.openSocket(path: path)
                    setReceiveTimeout(seconds: 3)
                    try sendPacket(.connect, Self.version, UInt32(AdbClient.maxPayload), Data("host::\0".utf8))
                    let hello = try readPacket()
                    guard hello.command == Command.connect.rawValue else { throw Unavailable() }
                    payloadLimit = min(payloadLimit, Int(hello.arg1))
                    return
                } catch {
                    if fd >= 0 { Darwin.close(fd) }
                    fd = -1
                    attempts -= 1
                    if attempts == 0 { throw error }
                    Thread.sleep(forTimeInterval: 0.3)
                }
            }
        }

        /// Ends the stream; the receiving side then closes the socket. Only while it's open, as
        /// its number may otherwise be another connection's by now.
        func close() {
            writeLock.lock()
            if fd >= 0 { Darwin.shutdown(fd, SHUT_RDWR) }
            writeLock.unlock()
        }

        /// Blocks until the other side has taken the data.
        func send(_ data: Data) throws {
            var offset = 0
            while offset < data.count {
                let end = min(offset + payloadLimit, data.count)
                turn.lock()
                while !mayWrite && !ended { turn.wait() }
                let open = !ended
                mayWrite = false
                turn.unlock()
                guard open else { throw Unavailable() }
                try sendPacket(.write, Self.localID, remoteID, data.subdata(in: offset..<end))
                offset = end
            }
        }

        /// Delivers data until the stream ends, then closes the socket.
        func receive(_ deliver: (Data) -> Void) {
            // However it ends, a write waiting gives up.
            defer {
                end()
                // Under the write lock, so a write on its way can't reach the number after
                // it's closed, when it may already be another connection's.
                writeLock.lock()
                Darwin.close(fd)
                fd = -1
                writeLock.unlock()
            }
            while let packet = try? readPacket() {
                switch packet.command {
                case Command.write.rawValue:
                    deliver(packet.payload)
                    guard (try? sendPacket(.okay, Self.localID, remoteID, Data())) != nil else { return }
                case Command.okay.rawValue:
                    letWrite()
                case Command.close.rawValue:
                    _ = try? sendPacket(.close, Self.localID, remoteID, Data())
                    return
                default:
                    break
                }
            }
        }

        private func letWrite() {
            turn.lock()
            mayWrite = true
            turn.broadcast()
            turn.unlock()
        }

        /// No more writes: one waiting gives up.
        private func end() {
            turn.lock()
            ended = true
            turn.broadcast()
            turn.unlock()
        }

        func setReceiveTimeout(seconds: Int) {
            var timeout = timeval(tv_sec: seconds, tv_usec: 0)
            setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
        }

        private func sendPacket(_ command: Command, _ arg0: UInt32, _ arg1: UInt32, _ payload: Data) throws {
            var packet = Data(capacity: 24 + payload.count)
            for field in [command.rawValue, arg0, arg1, UInt32(payload.count), 0, ~command.rawValue] {
                Swift.withUnsafeBytes(of: field.littleEndian) { packet.append(contentsOf: $0) }
            }
            packet.append(payload)
            writeLock.lock()
            defer { writeLock.unlock() }
            guard fd >= 0 else { throw Unavailable() }
            try packet.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
                var offset = 0
                while offset < bytes.count {
                    let sent = Darwin.send(fd, bytes.baseAddress! + offset, bytes.count - offset, 0)
                    if sent <= 0 { throw Unavailable() }
                    offset += sent
                }
            }
        }

        private func readPacket() throws -> (command: UInt32, arg0: UInt32, arg1: UInt32, payload: Data) {
            let header = try ScrcpyServer.readExactly(24, from: fd)
            func field(_ index: Int) -> UInt32 {
                header[index * 4..<index * 4 + 4].reversed().reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
            }
            guard field(3) <= AdbClient.maxPayload else { throw Unavailable() }
            let payload = try ScrcpyServer.readExactly(Int(field(3)), from: fd)
            return (field(0), field(1), field(2), payload)
        }

        private struct Unavailable: LocalizedError {
            var errorDescription: String? { "安卓连接中断" }
        }
    }
}
