import AppKit

// Compile the real scheduler and controller against in-memory devices and a delayed predictor.
enum Engine { static let width = 576, height = 1024 }
final class Device {
    enum State { case live }
    var state = State.live
    let index: Int
    var renderer: Renderer? = Renderer()
    var session: ScrcpySession? = ScrcpySession()
    init(_ index: Int) { self.index = index }
}
final class Renderer {
    var image: CGImage!
    func latest(_ area: CGRect) -> GameFrame { (image, 1, uptime) }
}
final class ScrcpySession {
    enum Key { case down, up }
    var keys: [Int32] = []
    var taps = 0
    func sendKey(_ action: Key, keycode: Int32) { if action == .down { keys.append(keycode) } }
    func tapReplay(allowed: @escaping () -> Bool) { taps += 1 }
}
final class JevWorker {
    struct Reply {
        let choice: String
        let hasCandidate = true
        let confidence = 1.0
    }
    static var reply: (() -> Void)?
    var busy: Bool { Self.reply != nil }
    var loaded: Bool { true }
    func cancel(release: Bool) {}
    func choose(
        _ image: Data, labels: [String], instruction: String,
        done: @escaping (Result<Reply, Error>) -> Void
    ) {
        precondition(!busy)
        Self.reply = {
            Self.reply = nil
            done(.success(Reply(choice: labels[0])))
        }
    }
}

// Synthetic pixel probes only. No APK, screenshots or model required.
func probe(_ cells: Cells, ended: Bool = false) -> CGImage {
    var bytes = [UInt8](repeating: 238, count: 576 * 1024 * 4)
    func pixel(_ x: Int, _ y: Int, _ rgb: Int) {
        for i in 0..<3 { bytes[(y * 576 + x) * 4 + i] = UInt8(truncatingIfNeeded: rgb >> (16 - 8 * i)) }
    }
    for (x, y) in [(152, 375), (423, 910), (152, 625), (423, 625), (288, 370), (288, 915)] {
        pixel(x, y, 0x6c8cae)
    }
    pixel(518, 80, 0x43474e)
    for c in cells { pixel(168 + (267 * c.x + 5) / 10, 386 + c.y * 27, 0x12eeff) }
    if ended {
        pixel(115, 605, 0x36618e)
        pixel(457, 643, 0x36618e)
        pixel(490, 340, 0xf8f9ff)
        pixel(80, 650, 0xf8f9ff)
        pixel(35, 300, 0x727275)
        pixel(230, 350, 0xba1a1a)
    }
    return CGImage(
        width: 576, height: 1024, bitsPerComponent: 8, bitsPerPixel: 32,
        bytesPerRow: 2304, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
        provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil,
        shouldInterpolate: false, intent: .defaultIntent)!
}

func testWindows(_ board: Board) {
    let pilot = Coordinator()
    let slots = pilot.windows
    let image = probe(board.moving.union(board.stack))
    guard case .unknown = BlockFrame.read(probe([])) else { fatalError("empty board") }
    for w in slots {
        w.device.renderer?.image = image
        w.takeControl()
    }
    pilot.tick()
    slots[0].releaseControl()
    slots[0].takeControl()
    JevWorker.reply!()
    pilot.tick()
    let old = slots[1].device.session!
    slots[1].device.session = ScrcpySession()
    JevWorker.reply!()
    pilot.tick()
    JevWorker.reply!()
    pilot.tick()
    pilot.stop()
    JevWorker.reply!()
    precondition(old.keys.isEmpty && slots.map { $0.device.session!.keys } == [[], [], [22], []])
    precondition(slots.allSatisfy { !$0.enabled })
    let end = WindowPilot(1)
    end.device.renderer?.image = probe([], ended: true)
    end.takeControl()
    end.update(autoReplay: true)
    Thread.sleep(forTimeInterval: 0.52)
    end.update(autoReplay: false)
    precondition(end.device.session!.taps == 0)
    end.update(autoReplay: true)
    end.update(autoReplay: true)
    precondition(end.device.session!.taps == 1)
    print("PASS 结算页开关与重复帧防连点")
    print("PASS 四窗轮询、单窗交还再接管、换连接、独立发键、全停拦截迟到回调")
}
