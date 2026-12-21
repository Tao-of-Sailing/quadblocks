import Darwin
import Foundation

struct RuntimeError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

// 启动参数按 Inquiline v0.16.0 AndroidRuntime.swift 适配。每台只使用自己的磁盘和 Unix 套接字。
final class Engine {
    static let runtime = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/QuadBlocksStandalone")
    static let home: URL = {
        guard CommandLine.arguments.contains("--measure") else { return runtime.appendingPathComponent("792") }
        guard let path = ProcessInfo.processInfo.environment["QB_RUN"],
            path.range(of: #"^/tmp/qb-[a-z0-9_]{8}$"#, options: .regularExpression) != nil,
            URL(fileURLWithPath: path).resolvingSymlinksInPath().path == path
        else {
            fputs("Use Tests/live.py with isolated disks.\n", stderr)
            exit(2)
        }
        return URL(fileURLWithPath: path)
    }()
    private static let contents: URL? = {
        if let path = ProcessInfo.processInfo.environment["QB_INQUILINE_APP"], !path.isEmpty {
            return URL(fileURLWithPath: path).appendingPathComponent("Contents")
        }
        if let saved = UserDefaults.standard.string(forKey: "QBInquilineAppPath"), !saved.isEmpty {
            let url = URL(fileURLWithPath: saved).appendingPathComponent("Contents")
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        let files = FileManager.default
        let dirs = files.urls(for: .applicationDirectory, in: .localDomainMask)
            + files.urls(for: .applicationDirectory, in: .userDomainMask)
        return dirs.map { $0.appendingPathComponent("Inquiline.app/Contents") }
            .first { files.fileExists(atPath: $0.path) }
    }()
    static let package = "com.blockdrop.game"
    static let width = 576, height = 1024
    let directory: URL
    let process = Process()
    let adb: AdbClient
    private var lock: Int32 = -1

    init(_ index: Int) {
        directory = Self.home.appendingPathComponent(String(index))
        adb = AdbClient(path: directory.appendingPathComponent("adb.sock").path)
    }

    deinit { if lock >= 0 { close(lock) } }

    func boot() throws {
        let disk = directory.appendingPathComponent("disk.raw")
        guard disk.resolvingSymlinksInPath() == disk,
            (try? disk.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
            (try? FileManager.default.attributesOfItem(atPath: disk.path)[.referenceCount] as? Int) == 1
        else { throw RuntimeError("需要独立的安卓盘，请检查构建结果") }
        guard
            let contents = Self.contents,
            Bundle(path: contents.deletingLastPathComponent().path)?
                .object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == "0.16.0"
        else { throw RuntimeError("需要 Inquiline 0.16.0") }
        guard FileManager.default.fileExists(atPath: directory.appendingPathComponent("disk.raw").path)
        else { throw RuntimeError("请先运行项目中的准备脚本") }
        lock = open(directory.path, O_RDONLY | O_CLOEXEC)
        guard lock >= 0, flock(lock, LOCK_EX | LOCK_NB) == 0 else { throw RuntimeError("实例已被使用") }
        let base = contents.path
        let binary = Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent("zjr")
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sandbox-exec")
        process.arguments = [
            "-p", "(version 1)(allow default)(deny network-outbound (remote ip \"*:*\"))", binary.path,
        ]
        process.currentDirectoryURL = directory
        let runtimeBoot = Self.runtime.appendingPathComponent("boot.cpio")
        let bundledBoot = Bundle.main.url(forResource: "boot", withExtension: "cpio")
        let bootPath = FileManager.default.fileExists(atPath: runtimeBoot.path)
            ? runtimeBoot.path : (bundledBoot?.path ?? runtimeBoot.path)
        guard FileManager.default.fileExists(atPath: bootPath)
        else { throw RuntimeError("缺少 boot.cpio，请在首次启动窗口完成准备") }
        process.environment = [
            "HOME": NSHomeDirectory(), "PATH": "/usr/bin:/bin", "ANDROID_EMU_VK_ICD": "moltenvk",
            "VK_DRIVER_FILES": base + "/Resources/vulkan/MoltenVK_icd.json",
            "QB_INQUILINE_APP": contents.deletingLastPathComponent().path,
            "QB_BOOT_CPIO": bootPath,
            "DYLD_FALLBACK_LIBRARY_PATH": base + "/Frameworks",
            "INQUILINE_FRAMES_SOCKET": directory.path + "/frames.sock",
            "MVK_CONFIG_LOG_LEVEL": "1", "MVK_CONFIG_RESUME_LOST_DEVICE": "1",
            "MVK_CONFIG_LIVE_CHECK_ALL_RESOURCES": "1",
        ]
        process.standardError = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        try process.run()
    }

    func waitForAndroid() throws {
        let deadline = Date().addingTimeInterval(120)
        while Date() < deadline {
            guard process.isRunning else { throw RuntimeError("Rust 引擎退出，请检查版本和磁盘") }
            let check = "[ \"$(getprop sys.boot_completed)\" = 1 ] && cmd package path android"
            if (try? adb.shell(check, timeout: 4))?.contains("package:") == true { return }
            Thread.sleep(forTimeInterval: 0.6)
        }
        throw RuntimeError("安卓启动超时")
    }

    func prepareGame() throws {
        try installBlocks()
        _ = try adb.shell(
            """
            settings put system accelerometer_rotation 0
            settings put system show_password 0
            settings put system screen_off_timeout 2147483647
            cmd bluetooth_manager disable >/dev/null 2>&1
            cmd time_zone_detector set_auto_detection_enabled false
            su 1000 cmd time_zone_detector suggest_manual_time_zone --zone_id Asia/Shanghai >/dev/null
            input keyevent KEYCODE_WAKEUP
            wm dismiss-keyguard
            """, timeout: 6)
    }

    func stop() {
        guard process.isRunning else { return }
        _ = try? adb.shell("sync", timeout: 4)
        if let fd = try? ScrcpyServer.openSocket(path: directory.path + "/power.sock") { close(fd) }
        let deadline = Date().addingTimeInterval(20)
        while process.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.2) }
        if process.isRunning { process.terminate() }
        process.waitUntilExit()
    }
}

extension Engine {
    private func installBlocks() throws {
        let version = "dumpsys package \(Self.package) | grep -m1 'versionCode=792 '"
        if try adb.shell(version, timeout: 8).contains("versionCode=792 ") { return }
        let apk = "/data/local/tmp/blocks.apk"
        guard
            try adb.shell("sha256sum \(apk)", timeout: 10).hasPrefix(
                "1a18027d5d1d25c2f82a718170c7e343f8eb1cc2fa6be854c0a221b686d639b3"),
            try adb.shell("pm install \(apk)", timeout: 100).contains("Success"),
            try adb.shell(version, timeout: 8).contains("versionCode=792 ")
        else { throw RuntimeError("BlockDrop 792 安装或校验失败") }
    }
}
