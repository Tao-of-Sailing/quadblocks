import AppKit

typealias GameFrame = (image: CGImage, serial: UInt64, time: TimeInterval)
var uptime: TimeInterval { ProcessInfo.processInfo.systemUptime }

final class WindowPilot {
    let device: Device
    private(set) var enabled = false
    private(set) var turn = Turn()
    private var lastSerial: UInt64 = 0
    private var endedAt: TimeInterval?
    private var replayRequested = false
    var status: String { enabled ? turn.status : "手动" }

    init(_ id: Int) { device = Device(id) }

    func takeControl() {
        guard !enabled else { return }
        enabled = true
        turn.reset("等待棋盘")
    }

    func releaseControl() {
        enabled = false
        turn.reset("手动")
        endedAt = nil
        replayRequested = false
        lastSerial = 0
    }

    func frame() -> GameFrame? {
        device.renderer?.latest(CGRect(x: 0, y: 0, width: Engine.width, height: Engine.height))
    }

    func update(autoReplay: Bool) {
        guard enabled, device.state == .live, let frame = frame() else { return }
        let now = uptime
        guard now - frame.time < 1.4 else {
            turn.reset("等待有效画面")
            return
        }
        guard frame.serial > lastSerial || endedAt != nil else { return }
        lastSerial = frame.serial
        switch BlockFrame.read(frame.image) {
        case .unknown:
            endedAt = nil
            if turn.waiting { turn.reset("等待有效画面") }
        case .ended:
            turn.reset("本局结束")
            guard autoReplay, !replayRequested else { return }
            guard let end = endedAt else {
                endedAt = now
                return
            }
            guard now - end > 0.5 else { return }
            replayRequested = true
            turn.reset("再来一局")
            device.session?.tapReplay { [weak self] in
                DispatchQueue.main.sync { self?.enabled == true && self?.replayRequested == true }
            }
        case .play(let board):
            endedAt = nil
            replayRequested = false
            turn.observe(board, at: now)
            dispatch(on: board, serial: frame.serial)
        }
    }

    func comparing() { turn.comparing() }

    func resolve(
        _ options: [Landing], pick: Int?, generation: Int,
        original: Board, session: ScrcpySession
    ) {
        guard enabled, device.state == .live, device.session === session,
            turn.waiting, turn.generation == generation, let frame = frame(),
            uptime - frame.time < 1.4, case .play(let current) = BlockFrame.read(frame.image)
        else { return }
        turn.accept(options, pick: pick, generation: generation, original: original, current: current)
        dispatch(on: current, serial: frame.serial)
    }

    private func dispatch(on board: Board, serial: UInt64) {
        guard let session = device.session, let move = turn.nextMove(on: board, at: uptime) else { return }
        guard let check = frame(), check.serial >= serial, uptime - check.time < 1.4,
            case .play(let latest) = BlockFrame.read(check.image), board.sameTurn(latest)
        else {
            turn.reset("重新读盘")
            return
        }
        session.sendKey(.down, keycode: move.rawValue)
        session.sendKey(.up, keycode: move.rawValue)
    }
}
