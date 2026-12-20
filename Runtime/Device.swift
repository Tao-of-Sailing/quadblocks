import AppKit

/// 一个槽位只有一个引擎、一条输入连接和一个画面。生命周期由主线程管理。
final class Device {
    enum State { case off, starting, live, stopping }
    let index: Int
    private(set) var state: State = .off
    private(set) var status = "未启动"
    private(set) var size = CGSize(width: Engine.width, height: Engine.height)
    private(set) var renderer: FrameRenderer?
    private(set) var session: ScrcpySession?
    private var engine: Engine?
    private(set) var hasStarted = false
    var changed: () -> Void = {}
    private let work = DispatchQueue(label: "QuadBlocks.boot", qos: .userInitiated)

    init(_ index: Int) { self.index = index }

    private func update(_ state: State, _ status: String) {
        self.state = state
        self.status = status
        changed()
    }

    func start() {
        guard state == .off else { return }
        hasStarted = true
        let vm = Engine(index)
        guard let output = FrameRenderer(path: vm.directory.path + "/frames.sock") else {
            update(.off, "Metal 初始化失败")
            return
        }
        engine = vm
        renderer = output
        update(.starting, "启动安卓")
        work.async { [self] in
            do {
                try vm.boot()
                try vm.waitForAndroid()
                DispatchQueue.main.async {
                    if self.state == .starting { self.update(.starting, "准备游戏") }
                }
                try vm.prepareGame()
                DispatchQueue.main.async {
                    if self.state == .starting { self.connect(vm, output) }
                }
            } catch {
                DispatchQueue.main.async {
                    if self.state == .starting { self.stop(message: error.localizedDescription) }
                }
            }
        }
    }

    private func connect(_ vm: Engine, _ output: FrameRenderer) {
        let link = ScrcpySession(adb: vm.adb, package: Engine.package)
        session = link
        update(.starting, "连接画面")
        link.onSessionSize = { [weak self, weak link] width, height in
            output.setSize(width: width, height: height)
            DispatchQueue.main.async {
                guard let self, let link, self.session === link else { return }
                self.size = CGSize(width: width, height: height)
                self.changed()
            }
        }
        link.onFrame = { resource, time in output.draw(resource: resource, composed: time) }
        output.firstFrame = { [weak self, weak link] in
            guard let self, let link, self.session === link else { return }
            self.update(.live, "运行中")
        }
        link.onEnd = { [weak self, weak link] error in
            DispatchQueue.main.async {
                guard let self, let link, self.session === link else { return }
                self.stop(message: error?.localizedDescription ?? "连接中断")
            }
        }
        link.start()
    }

    func stop(message: String = "已关闭") {
        guard let vm = engine, state != .stopping else { return }
        session?.stop()
        session = nil
        renderer?.stop()
        renderer = nil
        update(.stopping, "保存并关机")
        work.async { [self] in
            vm.stop()
            DispatchQueue.main.async {
                self.engine = nil
                self.update(.off, message)
            }
        }
    }
}
