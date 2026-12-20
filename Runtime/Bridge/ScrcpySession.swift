// Adapted from Inquiline v0.16.0, ScrcpySession.swift (Apache-2.0, see LICENSE).
// QuadBlocks changes: one primary display per guest; no clipboard sync, HID or virtual displays.
import AppKit
import Darwin

/// Show the primary display of one VM. Each control socket belongs to that VM alone.
final class ScrcpySession {
    /// What our server build sends where scrcpy sends a codec id.
    private static let framesCodec: UInt32 = 0x6672_6D73 // "frms"
    private static let maxClipboardBytes = (1 << 18) - 14

    private static let sessionFlag: UInt32 = 0x8000_0000

    private let package: String
    private let bridge: ScrcpyServer
    private let scid = String(format: "%08x", UInt32.random(in: 1...0x7FFF_FFFF))

    private let stateLock = NSLock()
    private var videoFD: Int32 = -1
    private var controlFD: Int32 = -1
    private var stopped = false
    private var pictures = 0
    private var server: Int32 = -1
    private let controlQueue = DispatchQueue(label: "inquiline.control")

    /// Called on the receive thread.
    var onSessionSize: ((_ width: Int, _ height: Int) -> Void)?
    /// Called on the receive thread with each frame's GPU resource. Android gets the frame's
    /// buffer back once it returns, so the frame must be copied by then.
    /// A frame's resource, and when Android composed it: seconds before it was received, and
    /// the time it was received (CACurrentMediaTime's clock).
    var onFrame: ((_ resource: UInt32, _ composed: Double) -> Void)?
    var onEnd: ((Error?) -> Void)?
    init(adb: AdbClient, package: String) {
        bridge = ScrcpyServer(adb: adb)
        self.package = package
    }

    func start() {
        let thread = Thread { [self] in
            defer {
                controlQueue.sync {
                    for fd in [server, videoFD, controlFD] where fd >= 0 { close(fd) }
                }
            }
            do {
                try connect()
                try receiveLoop()
                finish(nil)
            } catch {
                finish(error)
            }
        }
        thread.name = "inquiline.video"
        thread.start()
    }

    func stop() { _ = disconnect() }

    private func finish(_ error: Error?) {
        if disconnect() { onEnd?(error) }
    }

    private func disconnect() -> Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        guard !stopped else { return false }
        stopped = true
        // Wake blocked reads. The receive thread closes the descriptors after all sends finish.
        for fd in [server, videoFD, controlFD] where fd >= 0 { shutdown(fd, SHUT_RDWR) }
        return true
    }

    // Opening a socket may finish while this slot is shutting down.
    private func attach(_ fd: Int32, to field: ReferenceWritableKeyPath<ScrcpySession, Int32>) throws {
        stateLock.lock()
        defer { stateLock.unlock() }
        guard !stopped else {
            shutdown(fd, SHUT_RDWR)
            close(fd)
            throw RuntimeError("会话已关闭")
        }
        self[keyPath: field] = fd
    }

    // MARK: - Connection

    private func connect() throws {
        let parameters = [
            "scid=\(scid)",
            "log_level=info",
            "audio=false",
            "tunnel_forward=true",
            "frames=true",
            "power_on=true", "clipboard_autosync=false",
            // Its clean-up process restores settings these sessions never change.
            "cleanup=false",
        ]
        try attach(bridge.launch(parameters: parameters), to: \.server)

        try attach(bridge.connectFirstSocket(scid: scid) { isStopped }, to: \.videoFD)
        try attach(bridge.openStream(scid: scid), to: \.controlFD)

        _ = try readExactly(64) // device name
        let codec = ScrcpyServer.readUInt32(try readExactly(4), at: 0)
        guard codec == Self.framesCodec else {
            throw RuntimeError("显示协议不匹配")
        }
        sendStartApp()
        askForPictureIfNone(tries: 2)
    }

    private var isStopped: Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        return stopped
    }

    // MARK: - Video

    private func receiveLoop() throws {
        while true {
            let first = ScrcpyServer.readUInt32(try readExactly(4), at: 0)
            if first & Self.sessionFlag != 0 {
                let size = try readExactly(8)
                onSessionSize?(Int(ScrcpyServer.readUInt32(size, at: 0)), Int(ScrcpyServer.readUInt32(size, at: 4)))
                continue
            }
            let number = ScrcpyServer.readUInt32(try readExactly(4), at: 0)
            let age = Double(ScrcpyServer.readUInt32(try readExactly(4), at: 0)) / 1_000_000
            let composed = CACurrentMediaTime() - age
            stateLock.lock()
            pictures += 1
            stateLock.unlock()
            onFrame?(first, composed)
            var release = Data([100])
            release.appendBigEndian(number)
            send(release)
        }
    }

    private func readExactly(_ count: Int) throws -> Data {
        try ScrcpyServer.readExactly(count, from: videoFD)
    }

    // MARK: - Control messages

    enum TouchAction: UInt8 { case down = 0, up = 1, move = 2 }
    enum KeyAction: UInt8 { case down = 0, up = 1 }

    /// The mouse's finger. Others, from 0, are separate fingers down at the same time, as for
    /// a pinch or for keyboard controls; Android takes up to ten at once.
    static let mouseFinger: Int64 = -2

    func sendTouch(_ action: TouchAction, x: Int, y: Int, width: Int, height: Int, finger: Int64 = mouseFinger) {
        send(touch(action, x: x, y: y, width: width, height: height, finger: finger))
    }

    private func touch(_ action: TouchAction, x: Int, y: Int, width: Int, height: Int, finger: Int64) -> Data {
        var message = Data([2, action.rawValue])
        message.appendBigEndian(UInt64(bitPattern: finger))
        message.appendPosition(x: x, y: y, width: width, height: height)
        message.appendBigEndian(action == .up ? UInt16(0) : UInt16.max) // pressure
        message.appendBigEndian(UInt32(0)) // action button
        message.appendBigEndian(UInt32(0)) // buttons
        return message
    }

    func tapReplay(allowed: @escaping () -> Bool) {
        let down = touch(.down, x: 287, y: 620, width: 576, height: 1024, finger: 0)
        let up = touch(.up, x: 287, y: 620, width: 576, height: 1024, finger: 0)
        controlQueue.async { [self] in
            guard !isStopped, controlFD >= 0, allowed() else { return }
            _ = writeControl(down + up)
        }
    }

    /// `horizontal` and `vertical` are in [-16, 16].
    func sendScroll(x: Int, y: Int, width: Int, height: Int, horizontal: Double, vertical: Double) {
        var message = Data([3])
        message.appendPosition(x: x, y: y, width: width, height: height)
        message.appendBigEndian(Self.scrollFixedPoint(horizontal))
        message.appendBigEndian(Self.scrollFixedPoint(vertical))
        message.appendBigEndian(UInt32(0)) // buttons
        send(message)
    }

    func sendKey(_ action: KeyAction, keycode: Int32, metaState: UInt32 = 0) {
        var message = Data([0, action.rawValue])
        message.appendBigEndian(UInt32(bitPattern: keycode))
        message.appendBigEndian(UInt32(0)) // repeat
        message.appendBigEndian(metaState)
        send(message)
    }

    /// Hands the Mac's clipboard to Android and pastes it into the focused app.
    func sendPaste(_ text: String) {
        let bytes = Data(text.utf8)
        guard bytes.count <= Self.maxClipboardBytes else { return }
        var message = Data([9])
        message.appendBigEndian(UInt64(0)) // sequence: no acknowledgement wanted
        message.append(1) // paste
        message.appendBigEndian(UInt32(bytes.count))
        message.append(bytes)
        send(message)
    }

    func sendText(_ text: String) {
        let bytes = Data(text.utf8.prefix(300))
        var message = Data([1])
        message.appendBigEndian(UInt32(bytes.count))
        message.append(bytes)
        send(message)
    }

    func sendStartApp() {
        let name = Data(package.utf8.prefix(255))
        var message = Data([16, UInt8(name.count)])
        message.append(name)
        send(message)
    }

    /// Android sends a picture only when the screen changes. An app that sits still once
    /// started would leave the window black until something moved, so the capture is started
    /// again, which sends what the screen shows.
    private func askForPictureIfNone(tries: Int) {
        DispatchQueue.global().asyncAfter(deadline: .now() + 2) { [self] in
            stateLock.lock()
            let none = pictures < 2 && !stopped
            stateLock.unlock()
            guard none, tries > 0 else { return }
            send(Data([17])) // reset video
            askForPictureIfNone(tries: tries - 1)
        }
    }

    private static func scrollFixedPoint(_ value: Double) -> UInt16 {
        let normalized = min(max(value / 16, -1), 1)
        let fixed = normalized >= 1 ? Int16.max : Int16(normalized * 32768)
        return UInt16(bitPattern: fixed)
    }

    private func send(_ message: Data) {
        controlQueue.async { [self] in
            guard !isStopped, controlFD >= 0 else { return }
            _ = writeControl(message)
        }
    }

    private func writeControl(_ message: Data) -> Bool {
        message.withUnsafeBytes { buffer in
            var offset = 0
            while offset < buffer.count {
                let sent = Darwin.send(controlFD, buffer.baseAddress! + offset, buffer.count - offset, 0)
                if sent <= 0 { return false }
                offset += sent
            }
            return true
        }
    }
}

private extension Data {
    mutating func appendBigEndian<T: FixedWidthInteger>(_ value: T) {
        Swift.withUnsafeBytes(of: value.bigEndian) { append(contentsOf: $0) }
    }

    mutating func appendPosition(x: Int, y: Int, width: Int, height: Int) {
        appendBigEndian(Int32(x))
        appendBigEndian(Int32(y))
        appendBigEndian(UInt16(clamping: width))
        appendBigEndian(UInt16(clamping: height))
    }
}
