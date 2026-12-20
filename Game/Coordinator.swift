import AppKit

// All four boards advance on every tick. Only model requests are serialized.
final class Coordinator {
    let windows = (1...4).map(WindowPilot.init)
    private let worker = JevWorker()
    private var nextSlot = 0
    private(set) var modelStatus = "按需载入"
    var autoReplay = true
    var trace: (String) -> Void = { _ in }

    func stop() {
        windows.forEach { $0.releaseControl() }
        worker.cancel(release: true)
        modelStatus = "已停止派发"
    }

    func tick() {
        for window in windows { window.update(autoReplay: autoReplay) }
        guard !worker.busy else { return }
        for offset in windows.indices {
            let index = (nextSlot + offset) % windows.count
            let window = windows[index]
            guard window.enabled, window.turn.waiting, window.device.state == .live,
                let session = window.device.session, let frame = window.frame(),
                uptime - frame.time < 1.4, case .play(let board) = BlockFrame.read(frame.image)
            else { continue }
            let options = board.candidates()
            guard !options.isEmpty, let crop = frame.image.cropping(to: BlockFrame.modelArea),
                let png = NSBitmapImageRep(cgImage: crop).representation(using: .png, properties: [:])
            else { continue }
            nextSlot = (index + 1) % windows.count
            request(png, for: window, session: session, board: board, options: options)
            return
        }
    }

    private func request(
        _ png: Data, for window: WindowPilot, session: ScrcpySession,
        board: Board, options: [Landing]
    ) {
        let generation = window.turn.generation
        let start = uptime
        let labels = options.map(\.info)
        let prompt = "看下落方块棋盘，比较以下合法落点，优先消行、少留空洞、堆面低平。列号是落块左边界，旋转顺时针。选择一个更好的落点。" + labels.joined(separator: "；")
        let slot = window.device.index
        window.comparing()
        modelStatus = worker.loaded ? "\(slot) 号 · 思考中" : "正在加载本机模型"
        worker.choose(png, labels: labels + ["以上都不是"], instruction: prompt) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let answer):
                let ms = Int((uptime - start) * 1000)
                self.modelStatus = "\(slot) 号 · \(ms) ms"
                self.trace("候选 \(slot) · \(labels) 选择 \(answer.choice) 可信度 \(answer.confidence) 用时 \(ms) ms")
                let pick = answer.hasCandidate ? labels.firstIndex(of: answer.choice) : nil
                window.resolve(options, pick: pick, generation: generation, original: board, session: session)
            case .failure(let error):
                self.stop()
                self.modelStatus = "Jev 不可用 · 已停"
                self.trace(error.localizedDescription)
            }
        }
    }
}
