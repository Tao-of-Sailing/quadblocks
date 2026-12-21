import AppKit

private let mint = NSColor(srgbRed: 0.33, green: 0.89, blue: 0.78, alpha: 1)
private let ink = NSColor(srgbRed: 0.065, green: 0.085, blue: 0.12, alpha: 1)
private func text(_ value: String, _ size: CGFloat, _ weight: NSFont.Weight = .medium, _ color: NSColor = .white)
    -> NSTextField
{
    let f = NSTextField(wrappingLabelWithString: value)
    f.font = .systemFont(ofSize: size, weight: weight)
    f.textColor = color
    return f
}
private func button(_ label: String, _ action: Selector, _ tint: NSColor? = nil) -> NSButton {
    let b = NSButton(title: label, target: nil, action: action)
    b.bezelStyle = .rounded
    b.controlSize = .large
    if let tint { b.bezelColor = tint }
    return b
}
class Top: NSView {
    override var isFlipped: Bool { true }
    func fill(_ color: NSColor, _ radius: CGFloat = 0) {
        wantsLayer = true
        layer?.backgroundColor = color.cgColor
        layer?.cornerRadius = radius
    }
}
final class Pane: Top {
    let p: WindowPilot
    let screen: Screen
    let name, stats, details, state: NSTextField
    let toggle = button("单窗接管", #selector(change))
    init(_ p: WindowPilot) {
        self.p = p
        screen = Screen(p.device)
        name = text(String(format: "%02d   /   方块", p.device.index), 15, .semibold, mint)
        stats = text("0 行", 26, .semibold)
        details = text("", 13, .medium, .lightGray)
        state = text("", 13)
        super.init(frame: .zero)
        fill(NSColor(white: 0.12, alpha: 1), 13)
        for v in [screen, name, stats, details, state, toggle] as [NSView] { addSubview(v) }
        toggle.target = self
        screen.select = { [weak self] in if let self { self.window?.makeFirstResponder(self.screen) } }
        screen.manualInput = { [weak p] in p?.releaseControl() }
        p.device.changed = { [weak self] in
            self?.screen.refresh()
            self?.refresh()
        }
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func change() {
        if p.device.state == .off {
            p.device.start()
            return
        }
        if p.enabled { p.releaseControl() } else { p.takeControl() }
        refresh()
    }
    func refresh() {
        let d = p.device
        toggle.title = d.state == .off ? "启动安卓" : p.enabled ? "交还手动" : "单窗接管"
        toggle.isEnabled = d.state == .live || d.state == .off
        state.stringValue = d.state == .live ? p.status : d.status
        state.textColor = p.enabled ? mint : .lightGray
        stats.stringValue = "\(p.turn.lines) 行"
        details.stringValue = "已核实 \(p.turn.drops) 块\nJev 选点  \(p.turn.byJev)\n快算选点  \(p.turn.drops-p.turn.byJev)"
    }
    override func layout() {
        super.layout()
        let h = bounds.height
        let w = bounds.width
        let s = min((h - 16) * 9 / 16, w - 159)
        screen.frame = NSRect(x: 8, y: 8, width: s, height: h - 16)
        let x = s + 22
        let r = w - x - 9
        name.frame = NSRect(x: x, y: 20, width: r, height: 23)
        stats.frame = NSRect(x: x, y: 53, width: r, height: 36)
        details.frame = NSRect(x: x, y: 97, width: r, height: 62)
        state.frame = NSRect(x: x, y: h - 119, width: r, height: 56)
        toggle.frame = NSRect(x: x - 3, y: h - 53, width: r, height: 36)
    }
}
final class Arena: Top {
    let pilot = Coordinator()
    let title = text("QuadBlocks", 21, .bold)
    let status = text("本机 Jev · 按需加载", 12, .medium, mint)
    let play = button("Jev 四路接管", #selector(start), .systemTeal)
    let halt = button("全停  Esc", #selector(stop), .systemRed)
    let again = NSButton(checkboxWithTitle: "自动再来", target: nil, action: nil)
    let hint = text("点击棋盘即可接管该窗。左右移动，X 旋转，空格落下。全停仅停止助手，游戏仍会下落。", 12, .regular, .lightGray)
    var panes = [Pane]()
    override init(frame: NSRect) {
        super.init(frame: frame)
        fill(ink)
        panes = pilot.windows.map(Pane.init)
        for v in [title, status, play, halt, again, hint] as [NSView] + panes { addSubview(v) }
        play.target = self
        halt.target = self
        again.state = .on
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc func start() { pilot.windows.forEach { $0.takeControl() } }
    @objc func stop() {
        pilot.stop()
        refresh()
    }
    func refresh() {
        pilot.autoReplay = again.state == .on
        panes.forEach { $0.refresh() }
        status.stringValue = "本机 Jev  ·  " + pilot.modelStatus
    }
    override func layout() {
        super.layout()
        let w = bounds.width
        let h = bounds.height
        title.frame = NSRect(x: 19, y: 10, width: 160, height: 29)
        status.frame = NSRect(x: 20, y: 41, width: w - 400, height: 20)
        again.frame = NSRect(x: w - 366, y: 20, width: 101, height: 30)
        play.frame = NSRect(x: w - 261, y: 15, width: 133, height: 39)
        halt.frame = NSRect(x: w - 122, y: 15, width: 109, height: 39)
        let pw = floor((w - 42) / 2)
        let ph = floor((h - 116) / 2)
        for (i, pane) in panes.enumerated() {
            pane.frame = NSRect(
                x: 15 + CGFloat(i % 2) * (pw + 12), y: 68 + CGFloat(i / 2) * (ph + 12), width: pw, height: ph)
        }
        hint.frame = NSRect(x: 20, y: h - 27, width: w - 40, height: 21)
    }
}
@main final class BlocksApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var window: NSWindow!
    var arena: Arena!
    var timer: Timer?
    var quitting = false
    var setupController: SetupWindowController?
    let measurement = CommandLine.arguments.contains("--measure") ? Measurement() : nil
    static func main() {
        signal(SIGPIPE, SIG_IGN)
        umask(0o077)
        let app = NSApplication.shared
        let delegate = BlocksApp()
        withExtendedLifetime(delegate) {
            app.delegate = delegate
            app.setActivationPolicy(.regular)
            app.run()
        }
    }
    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        let visible = NSScreen.main!.visibleFrame
        let h = min(visible.height - 56, 1060)
        let f = NSRect(x: 0, y: 0, width: min(visible.width - 20, max(726, (h - 145) * 9 / 16 + 396)), height: h)
        window = NSWindow(
            contentRect: f, styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered,
            defer: false)
        window.title = "QuadBlocks  ·  BlockDrop"
        window.contentMinSize = NSSize(width: 716, height: 676)
        arena = Arena(frame: f)
        window.contentView = arena
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        let needsSetup = measurement == nil && (Bootstrap.checkStatus()?.all_ready == false)
        if !needsSetup {
            window.makeKeyAndOrderFront(nil)
            if measurement == nil { NSApp.activate(ignoringOtherApps: true) }
        }
        let menu = NSMenu()
        let sub = NSMenu()
        menu.addItem(NSMenuItem())
        menu.items[0].submenu = sub
        let aboutItem = sub.addItem(withTitle: "关于 QuadBlocks", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        let setupItem = sub.addItem(withTitle: "环境与首次准备…", action: #selector(openSetup), keyEquivalent: "")
        setupItem.target = self
        let noticesItem = sub.addItem(withTitle: "许可与说明", action: #selector(showNotices), keyEquivalent: "")
        noticesItem.target = self
        sub.addItem(.separator())
        sub.addItem(withTitle: "退出 QuadBlocks", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApp.mainMenu = menu
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            if e.keyCode == 53 || (e.modifierFlags.contains(.command) && e.keyCode == 47) {
                self?.arena.stop()
                return nil
            }
            if e.keyCode == 49, let screen = self?.window.firstResponder as? Screen {
                screen.key(62)
                return nil
            }
            if e.keyCode == 7, let screen = self?.window.firstResponder as? Screen {
                screen.key(52)
                return nil
            }
            return e
        }
        if measurement != nil {
            arena.pilot.trace = {
                print($0)
                fflush(stdout)
            }
        }
        for p in arena.pilot.windows {
            let refresh = p.device.changed
            p.device.changed = { [weak self, weak p] in
                if p?.device.state == .stopping { p?.releaseControl() }
                refresh()
                guard let self, self.quitting else { return }
                if self.arena.pilot.windows.allSatisfy({ $0.device.state == .off }) {
                    NSApp.reply(toApplicationShouldTerminate: true)
                }
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.105, repeats: true) { [self] _ in
            guard !quitting else { return }
            if setupController?.window.isVisible == true { return }
            let players = arena.pilot.windows
            if !players.contains(where: { $0.device.state == .starting || $0.device.state == .stopping }),
                let next = players.first(where: { !$0.device.hasStarted })
            {
                next.device.start()
            }
            arena.pilot.tick()
            arena.refresh()
            measurement?.tick(arena)
        }
        if needsSetup {
            openSetup()
        }
    }
    @objc func openSetup() {
        if setupController == nil {
            setupController = SetupWindowController { [weak self] in
                guard let self else { return }
                self.window.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
        setupController?.show()
    }
    @objc func showAbout() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "QuadBlocks \(version)"
        alert.informativeText = """
            航道 Tao.S · 顺风轻舵，自然而为。
            一台 Apple Silicon Mac 四开独立 Android，一个本机 OmniJev 模型分窗操局。

            Copyright 2026 Tao-of-Sailing (航道 Tao.S)
            原创源码与文档采用 Apache License 2.0；品牌标识与横幅保留版权（见仓库 BRAND_POLICY.md）。
            第三方组件（Inquiline 0.16.0、libkrun 2.0.0、OmniJev、Qwen3.5-0.8B、BlockDrop 等）各自适用原许可。
            """
        alert.addButton(withTitle: "好")
        alert.runModal()
    }
    @objc func showNotices() {
        let resources = Bundle.main.resourceURL
        var lines = [
            "QuadBlocks — 许可与第三方说明（离线摘要）",
            "Copyright 2026 Tao-of-Sailing (航道 Tao.S)",
            "Repository: https://github.com/Tao-of-Sailing/quadblocks",
            "",
            "• 原创源码、脚本与文档：Apache License 2.0（详见源码仓库 LICENSE / NOTICE）。",
            "• 品牌政策：Tao.S / 航道 Tao.S 名称、标志、篆印与横幅保留版权（详见 BRAND_POLICY.md）。",
            "• 随源码交付的改编部分：Inquiline 0.16.0（Runtime/Bridge/，Apache-2.0）、libkrun 2.0.0 补丁（Apache-2.0）。",
            "• 首次准备阶段另行获取：Android/Redroid 15、Fedora virtio_mmio.ko（GPL-2.0-only）、BlockDrop 1.0.82（MIT）、OmniJev v1.1 / Qwen3.5-0.8B / OmniJev-0.8B adapter（Apache-2.0）。",
            "• 完整依赖与 SIL OFL 1.1 字体致谢请查阅源码仓库 THIRD_PARTY_NOTICES.md 与 ASSET_PROVENANCE.md。",
        ]
        for file in ["Inquiline.txt", "libkrun.txt"] {
            if let url = resources?.appendingPathComponent(file),
               let content = try? String(contentsOf: url, encoding: .utf8)
            {
                lines.append("\n--- Notices/\(file) ---\n\(content)")
            }
        }
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 560, height: 300))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 540, height: 300))
        textView.isEditable = false
        textView.isSelectable = true
        textView.textColor = .labelColor
        textView.backgroundColor = .textBackgroundColor
        textView.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        textView.textContainerInset = NSSize(width: 10, height: 10)
        textView.string = lines.joined(separator: "\n")
        textView.isVerticallyResizable = true
        textView.textContainer?.widthTracksTextView = true
        scroll.documentView = textView
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "许可与说明"
        alert.informativeText = "本窗口仅读取应用包内本地声明，不连接网络。"
        alert.accessoryView = scroll
        alert.addButton(withTitle: "关闭")
        alert.runModal()
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        NSApp.terminate(nil)
        return false
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if !quitting {
            if arena.pilot.windows.allSatisfy({ $0.device.state == .off }) { return .terminateNow }
            quitting = true
            timer?.invalidate()
            window.ignoresMouseEvents = true
            arena.stop()
            for p in arena.pilot.windows { p.device.stop() }
        }
        return .terminateLater
    }
}
