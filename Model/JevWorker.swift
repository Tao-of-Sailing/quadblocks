import AppKit

// 只有本地进程的匿名管道。每次输入一张经裁剪的图和当前帧的候选项。
struct JevResult: Decodable {
    let choice: String
    let valid: Bool
    let confidence: Double
    let abstain: Double
    var hasCandidate: Bool { valid && confidence >= 0.45 && abstain < 0.5 && choice != "以上都不是" }
}

final class JevWorker {
    private let queue = DispatchQueue(label: "QuadBlocks.jev", qos: .utility)
    private var job: Process?
    private var turn = 0
    private var idleRelease: DispatchWorkItem?
    private(set) var busy = false
    var loaded: Bool { job?.isRunning == true }

    func cancel(release: Bool = false) {
        turn += 1
        if busy || release {
            if let job, job.isRunning { job.terminate() }
            job = nil
        }
        busy = false
    }

    func choose(
        _ image: Data, labels: [String], instruction: String,
        done: @escaping (Result<JevResult, Error>) -> Void
    ) {
        cancel()
        idleRelease?.cancel()
        let token = turn
        let root = Engine.runtime.appendingPathComponent("OmniJev")
        let python = root.appendingPathComponent("env/bin/python3")
        guard let worker = Bundle.main.url(forResource: "worker", withExtension: "py"),
            FileManager.default.isExecutableFile(atPath: python.path)
        else {
            done(.failure(RuntimeError("未安装本地 OmniJev 组件")))
            return
        }
        let cold = job?.isRunning != true
        let task = cold ? Process() : job!
        if cold {
            task.executableURL = URL(fileURLWithPath: "/usr/bin/sandbox-exec")
            task.arguments = ["-p", "(version 1)(allow default)(deny network*)", python.path, "-IBu", worker.path]
            task.currentDirectoryURL = root
            task.environment = [
                "HOME": NSHomeDirectory(), "PATH": "/usr/bin:/bin", "TMPDIR": NSTemporaryDirectory(),
                "VECLIB_MAXIMUM_THREADS": "2", "OMP_NUM_THREADS": "2",
            ]
            task.qualityOfService = .userInitiated
            task.standardInput = Pipe()
            task.standardOutput = Pipe()
            task.standardError = FileHandle.nullDevice
            job = task
        }
        busy = true
        let timeout: Double = cold ? 90 : 12
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { [weak self] in
            guard let self, self.turn == token, self.busy else { return }
            self.cancel()
            done(.failure(RuntimeError("本地 Jev 超时，已停止")))
        }
        queue.async { [weak self] in
            let answer = Result<JevResult, Error> {
                if cold { try task.run() }
                guard DispatchQueue.main.sync(execute: { self?.turn == token }) else {
                    if task.isRunning { task.terminate() }
                    throw CancellationError()
                }
                let input = (task.standardInput as! Pipe).fileHandleForWriting
                let output = (task.standardOutput as! Pipe).fileHandleForReading
                var data = try JSONSerialization.data(withJSONObject: [
                    "image": image.base64EncodedString(),
                    "labels": labels, "instruction": instruction,
                ])
                data.append(10)
                try input.write(contentsOf: data)
                var line = Data()
                while line.count < 4096 {
                    let chunk = output.availableData
                    if chunk.isEmpty { break }
                    line.append(chunk)
                    if line.last == 10 { break }
                }
                guard let value = try? JSONDecoder().decode(JevResult.self, from: line),
                    labels.contains(value.choice), (0...1).contains(value.confidence),
                    (0...1).contains(value.abstain)
                else { throw RuntimeError("Jev 没有给出有效选项") }
                return value
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.turn == token else { return }
                self.busy = false
                if case .failure = answer { self.cancel(release: true) }
                done(answer)
                let release = DispatchWorkItem { [weak self] in
                    guard let self, self.job === task, !self.busy else { return }
                    self.cancel(release: true)
                }
                self.idleRelease = release
                DispatchQueue.main.asyncAfter(deadline: .now() + 20, execute: release)
            }
        }
    }
}
