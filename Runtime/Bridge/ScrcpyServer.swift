// Adapted from Inquiline v0.16.0, ScrcpyServer.swift (Apache-2.0, see LICENSE).
// QuadBlocks changes: per-VM connection to preinstalled server, no clipboard sync or TCP.
import Darwin
import Foundation

/// Starts scrcpy-server on Android and opens its sockets. The server version must
/// match the scrcpy-server file in the app bundle.
struct ScrcpyServer {
    let adb: AdbClient
    private static let version = "5.0.1"
    private static let remotePath = "/data/local/tmp/inquiline-scrcpy-server.jar"

    /// Runs as Android's system user: on Android 15 the shell user can't create
    /// the trusted virtual displays that app windows use. Our build of the server
    /// names the matching package, "android". Closing the returned socket stops it.
    func launch(parameters: [String]) throws -> Int32 {
        let command = "CLASSPATH=\(Self.remotePath) app_process / com.genymobile.scrcpy.Server \(Self.version) "
            + parameters.joined(separator: " ")
        let fd = try adb.open("shell,raw:su 1000 sh -c '\(command)'")
        // The server must never block on its log output.
        let logFD = dup(fd)
        guard logFD >= 0 else { close(fd); throw RuntimeError("无法读取画面服务状态") }
        let thread = Thread {
            defer { close(logFD) }
            var buffer = [UInt8](repeating: 0, count: 4096)
            while recv(logFD, &buffer, buffer.count, 0) > 0 {}
        }
        thread.name = "inquiline.server-output"
        thread.start()
        return fd
    }

    /// The stream fails until the server listens, and it counts once the
    /// server's first byte arrives.
    func connectFirstSocket(scid: String, isCancelled: () -> Bool) throws -> Int32 {
        let deadline = Date().addingTimeInterval(15)
        while true {
            if isCancelled() { throw RuntimeError("会话已结束") }
            if let fd = try? openStream(scid: scid) {
                var byte: UInt8 = 0
                if recv(fd, &byte, 1, 0) == 1 { return fd }
                close(fd)
            }
            if Date() > deadline { throw RuntimeError("画面服务启动超时") }
            Thread.sleep(forTimeInterval: 0.1)
        }
    }

    func openStream(scid: String) throws -> Int32 {
        try adb.open("localabstract:scrcpy_\(scid)")
    }

    /// Connects to a Unix socket, as the VM's adb.
    static func openSocket(path: String) throws -> Int32 {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { throw RuntimeError("无法建立本地连接") }
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8)
        guard bytes.count < MemoryLayout.size(ofValue: address.sun_path) else {
            close(fd)
            throw RuntimeError("本地连接路径过长")
        }
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: bytes) }
        address.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        let result = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard result == 0 else {
            close(fd)
            throw RuntimeError("无法连接安卓")
        }
        return fd
    }

    static func readExactly(_ count: Int, from fd: Int32) throws -> Data {
        guard count > 0 else { return Data() }
        var data = Data(count: count)
        var offset = 0
        try data.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) in
            while offset < count {
                let received = recv(fd, buffer.baseAddress! + offset, count - offset, 0)
                if received <= 0 { throw EndOfStream() }
                offset += received
            }
        }
        return data
    }

    static func readUInt32(_ data: Data, at offset: Int) -> UInt32 {
        data[offset..<offset + 4].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
    }

    private struct EndOfStream: LocalizedError {
        var errorDescription: String? { "画面连接已结束" }
    }
}
