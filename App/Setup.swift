import AppKit
import UniformTypeIdentifiers

struct BootstrapStatus: Decodable {
    struct Check: Decodable {
        let ok: Bool
        let path: String?
        let version: String?
        let detail: String?
    }
    let inquiline: Check
    let python313: Check
    let apksigner: Check
    let free_space_gib: Double
    let boot_cpio_ok: Bool
    let disks_ok: Bool
    let model_ok: Bool
    let all_ready: Bool
    let runtime_dir: String
}

enum Bootstrap {
    static let inquilineDefaultsKey = "QBInquilineAppPath"

    static func savedInquilinePath() -> String? {
        if let env = ProcessInfo.processInfo.environment["QB_INQUILINE_APP"], !env.isEmpty { return env }
        return UserDefaults.standard.string(forKey: inquilineDefaultsKey)
    }

    static func scriptURL() -> URL? {
        Bundle.main.url(forResource: "bootstrap", withExtension: "py")
    }

    static func initURL() -> URL? {
        Bundle.main.url(forResource: "init", withExtension: nil)
    }

    static func pythonExecutable() -> String? {
        let candidates = [
            "/Library/Frameworks/Python.framework/Versions/3.13/bin/python3.13",
            "/opt/homebrew/bin/python3.13",
            "/usr/local/bin/python3.13",
            "/usr/bin/python3",
        ]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    static func checkStatus() -> BootstrapStatus? {
        guard let script = scriptURL(), let py = pythonExecutable() else { return nil }
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: py)
        var args = ["-B", script.path, "status"]
        if let inq = savedInquilinePath(), !inq.isEmpty { args.append(contentsOf: ["--inquiline", inq]) }
        if let initBin = initURL() { args.append(contentsOf: ["--init", initBin.path]) }
        proc.arguments = args
        let out = Pipe()
        proc.standardOutput = out
        proc.standardError = FileHandle.nullDevice
        do {
            try proc.run()
            let data = out.fileHandleForReading.readDataToEndOfFile()
            proc.waitUntilExit()
            guard proc.terminationStatus == 0 else { return nil }
            return try JSONDecoder().decode(BootstrapStatus.self, from: data)
        } catch {
            return nil
        }
    }
}

final class SetupWindowController: NSObject, NSWindowDelegate {
    let window: NSWindow
    private let summary = NSTextField(wrappingLabelWithString: "")
    private let checklist = NSTextField(wrappingLabelWithString: "")
    private let logView = NSTextView()
    private let pickButton = NSButton(title: "选择 Inquiline.app…", target: nil, action: #selector(pickInquiline))
    private let recheckButton = NSButton(title: "重新检测", target: nil, action: #selector(refreshStatus))
    private let runButton = NSButton(title: "一键准备缺失项", target: nil, action: #selector(startPrepare))
    private let cancelButton = NSButton(title: "取消", target: nil, action: #selector(cancelPrepare))
    private let enterButton = NSButton(title: "进入主界面", target: nil, action: #selector(enterMain))
    private let onEnter: () -> Void
    private var process: Process?
    private var currentStatus: BootstrapStatus?

    init(onEnter: @escaping () -> Void) {
        self.onEnter = onEnter
        let frame = NSRect(x: 0, y: 0, width: 660, height: 500)
        window = NSWindow(
            contentRect: frame, styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered, defer: false)
        super.init()
        window.title = "QuadBlocks · 首次启动准备"
        window.isReleasedWhenClosed = false
        window.delegate = self

        let root = Top(frame: frame)
        root.fill(NSColor(srgbRed: 0.065, green: 0.085, blue: 0.12, alpha: 1))
        let mint = NSColor(srgbRed: 0.33, green: 0.89, blue: 0.78, alpha: 1)

        let title = NSTextField(labelWithString: "QuadBlocks · 环境检查与首次准备")
        title.font = .systemFont(ofSize: 20, weight: .bold)
        title.textColor = .white
        title.frame = NSRect(x: 26, y: 20, width: 608, height: 28)

        summary.font = .systemFont(ofSize: 12.5, weight: .regular)
        summary.textColor = .lightGray
        summary.stringValue =
            "本安装包仅包含瘦壳主程序与引擎（不含 GPL 内核模块、Android 镜像或模型权重）。首次准备完成后，日常四开与模型推理离线运行。"
        summary.frame = NSRect(x: 26, y: 54, width: 608, height: 38)

        checklist.font = .monospacedSystemFont(ofSize: 12, weight: .medium)
        checklist.textColor = mint
        checklist.frame = NSRect(x: 26, y: 98, width: 608, height: 140)

        let scroll = NSScrollView(frame: NSRect(x: 26, y: 248, width: 608, height: 182))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        logView.isEditable = false
        logView.isSelectable = true
        logView.textColor = .labelColor
        logView.backgroundColor = .textBackgroundColor
        logView.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        logView.textContainerInset = NSSize(width: 8, height: 8)
        logView.isVerticallyResizable = true
        logView.textContainer?.widthTracksTextView = true
        scroll.documentView = logView

        for btn in [pickButton, recheckButton, runButton, cancelButton, enterButton] {
            btn.target = self
            btn.bezelStyle = .rounded
            btn.controlSize = .large
        }
        runButton.bezelColor = .systemTeal
        cancelButton.isEnabled = false

        pickButton.frame = NSRect(x: 22, y: 444, width: 158, height: 36)
        recheckButton.frame = NSRect(x: 186, y: 444, width: 92, height: 36)
        cancelButton.frame = NSRect(x: 284, y: 444, width: 68, height: 36)
        runButton.frame = NSRect(x: 364, y: 444, width: 148, height: 36)
        enterButton.frame = NSRect(x: 520, y: 444, width: 118, height: 36)

        for v in [title, summary, checklist, scroll, pickButton, recheckButton, cancelButton, runButton, enterButton] as [NSView] {
            root.addSubview(v)
        }
        window.contentView = root
        window.center()
        refreshStatus()
    }

    func show() {
        refreshStatus()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func appendLog(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.labelColor,
                .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular),
            ]
            self.logView.textStorage?.append(NSAttributedString(string: text, attributes: attrs))
            self.logView.scrollToEndOfDocument(nil)
        }
    }

    @objc func refreshStatus() {
        let status = Bootstrap.checkStatus()
        currentStatus = status
        guard let s = status else {
            checklist.stringValue = "× 无法运行 bootstrap.py（请确认本机已安装 Python 3）。"
            runButton.isEnabled = false
            return
        }
        let mark: (Bool) -> String = { $0 ? "✓" : "○" }
        var lines = [
            "\(mark(s.inquiline.ok)) Inquiline 0.16.0    \(s.inquiline.detail ?? s.inquiline.path ?? "")",
            "\(mark(s.python313.ok)) Python 3.13         \(s.python313.path ?? "未找到（准备 OmniJev 需安装）")",
            "\(mark(s.boot_cpio_ok)) 内核驱动 boot.cpio   \(s.boot_cpio_ok ? "已合成" : "待下载 virtio_mmio.ko 并合成")",
            "\(mark(s.disks_ok)) Android 15 四盘      \(s.disks_ok ? "已就绪" : "待下载 BlockDrop 792 并初始化")",
            "\(mark(s.model_ok)) OmniJev 本机模型     \(s.model_ok ? "已就绪" : "待创建 venv 并下载约 2.7 GB")",
            "  可用空间             \(String(format: "%.1f GiB", s.free_space_gib))（首次准备建议 ≥ 20 GiB）",
        ]
        if let signer = s.apksigner.path { lines.append("  apksigner            \(signer)") }
        checklist.stringValue = lines.joined(separator: "\n")
        let running = process?.isRunning == true
        runButton.isEnabled = !running && !s.all_ready && s.inquiline.ok && (s.model_ok || s.python313.ok)
        pickButton.isEnabled = !running
        recheckButton.isEnabled = !running
        cancelButton.isEnabled = running
        enterButton.title = s.all_ready ? "进入主界面" : "暂先进入"
    }

    @objc func pickInquiline() {
        let panel = NSOpenPanel()
        panel.title = "选择 Inquiline 0.16.0 应用"
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        UserDefaults.standard.set(url.path, forKey: Bootstrap.inquilineDefaultsKey)
        appendLog("已选择 Inquiline 路径：\(url.path)\n")
        refreshStatus()
    }

    @objc func startPrepare() {
        guard process?.isRunning != true,
              let script = Bootstrap.scriptURL(),
              let py = Bootstrap.pythonExecutable(),
              let resources = Bundle.main.resourceURL
        else { return }
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: py)
        var args = ["-Bu", script.path, "prepare", "--resources", resources.path]
        if let inq = currentStatus?.inquiline.path ?? Bootstrap.savedInquilinePath(), !inq.isEmpty {
            args.append(contentsOf: ["--inquiline", inq])
        }
        if let initBin = Bootstrap.initURL() { args.append(contentsOf: ["--init", initBin.path]) }
        proc.arguments = args
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            self?.appendLog(text)
        }
        proc.terminationHandler = { [weak self] finished in
            pipe.fileHandleForReading.readabilityHandler = nil
            DispatchQueue.main.async {
                guard let self else { return }
                self.appendLog(finished.terminationStatus == 0 ? "\n[完成] 所有组件已就绪。\n" : "\n[中断] 退出码 \(finished.terminationStatus)。\n")
                self.process = nil
                self.refreshStatus()
            }
        }
        do {
            appendLog("开始准备运行依赖...\n")
            try proc.run()
            process = proc
            refreshStatus()
        } catch {
            appendLog("无法启动准备脚本：\(error.localizedDescription)\n")
        }
    }

    @objc func cancelPrepare() {
        if let proc = process, proc.isRunning {
            proc.terminate()
            appendLog("正在取消...\n")
        }
    }

    @objc func enterMain() {
        cancelPrepare()
        window.orderOut(nil)
        onEnter()
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        enterMain()
        return false
    }
}
