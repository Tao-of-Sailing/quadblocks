// Adapted from Inquiline v0.16.0, FrameRenderer.swift (Apache-2.0, see LICENSE).
// QuadBlocks changes: one frame socket per slot, no recording, upscaling, remote or audio coupling; sampled metrics.
import Darwin
import Foundation
import Metal
import QuartzCore

/// Draws an app's Android frames in its window as Android drew them: no video encoding.
/// For each frame Android reports, gfxstream in the VM process copies the frame's GPU
/// resource into memory this process shares with it (one GPU copy, see
/// inquiline_frame_server.cpp), and Metal draws it from there.
final class FrameRenderer {
    let layer = CAMetalLayer()

    private static let slots = 3
    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    /// One permit per free slot, and which slots are free: a slot is reused once the GPU has
    /// drawn it or a newer frame took its place unshown, which isn't always the oldest.
    private let freeSlots = DispatchSemaphore(value: FrameRenderer.slots)
    private let slotLock = NSLock()
    private var freeList = Array(0..<FrameRenderer.slots)

    private var server: Int32 = -1
    private var memory: UnsafeMutableRawPointer?
    private var memorySize = 0
    private var buffer: MTLBuffer?
    private var width = 0
    private var height = 0
    private var slotSize = 0
    private var textures: [MTLTexture] = []

    /// Only the latest frame waits for a drawable. New arrivals replace it.
    private struct Frame {
        let slot: Int
        let texture: MTLTexture
        let composed: Double
    }
    private let pendingLock = NSLock()
    private var pending: Frame?
    private let drawables = DispatchQueue(label: "quadblocks.drawables", qos: .userInteractive)
    private var presenting = true
    /// The controller reads the most recent guest frame even if the window is occluded.
    private let captureLock = NSLock()
    private var receivedSlot = -1
    private var serial: UInt64 = 0
    private var receivedAt: TimeInterval = 0
    private let path: String

    init?(path: String) {
        self.path = path
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: Self.shaders, options: nil)
        else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "frameVertex")
        descriptor.fragmentFunction = library.makeFunction(name: "frameFragment")
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        guard let pipeline = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
        self.device = device
        self.queue = queue
        self.pipeline = pipeline
        layer.device = device
        layer.pixelFormat = .bgra8Unorm
        // Readable, as macOS 26's glass (a popover's, a toolbar's) samples what is behind it: a
        // layer it can't read shows black or torn there, as App Settings opened over it.
        layer.framebufferOnly = false
        layer.contentsGravity = .resizeAspect
        layer.backgroundColor = CGColor(gray: 0, alpha: 1)
        // Frames show at the display's refresh, as a phone's screen shows them, without tearing.
        layer.displaySyncEnabled = true
    }

    func setPresenting(_ enabled: Bool) {
        pendingLock.lock()
        presenting = enabled
        let old = enabled ? nil : pending
        if !enabled { pending = nil }
        pendingLock.unlock()
        if let old { giveBack(old.slot) }
    }

    func stop() { setPresenting(false) }

    private func takeSlot() -> Int {
        freeSlots.wait()
        slotLock.lock()
        defer { slotLock.unlock() }
        return freeList.removeFirst()
    }

    private func giveBack(_ slot: Int) {
        slotLock.lock()
        freeList.append(slot)
        slotLock.unlock()
        freeSlots.signal()
    }

    deinit {
        // 停止后，最后一个待显示的帧仍可能占着信号量。
        if let pending { giveBack(pending.slot) }
        if server >= 0 { close(server) }
        unmapMemory()
    }

    /// The Android display's size changed: a new display, or one turned. Called on the
    /// session's receive thread, as draw(resource:) is.
    func setSize(width: Int, height: Int) {
        guard width > 0, height > 0, width != self.width || height != self.height else { return }
        // A frame of the old size not shown yet won't be.
        pendingLock.lock()
        let old = pending
        pending = nil
        pendingLock.unlock()
        if let old { giveBack(old.slot) }
        // Memory the GPU may still be reading can't be replaced.
        for _ in 0..<Self.slots { freeSlots.wait() }
        defer { for _ in 0..<Self.slots { freeSlots.signal() } }
        captureLock.lock()
        defer { captureLock.unlock() }
        receivedSlot = -1
        self.width = width
        self.height = height
        textures = []
        let page = Int(getpagesize())
        slotSize = (width * height * 4 + page - 1) / page * page
        if slotSize * Self.slots > memorySize { _ = shareMemory(size: slotSize * Self.slots) }
        guard let buffer else { return }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false)
        descriptor.usage = .shaderRead
        descriptor.storageMode = .shared
        for slot in 0..<Self.slots {
            if let texture = buffer.makeTexture(descriptor: descriptor, offset: slot * slotSize, bytesPerRow: width * 4) {
                textures.append(texture)
            }
        }
    }

    let stats = CommandLine.arguments.contains("--measure") ? FrameStats() : nil
    var firstFrame: (() -> Void)?

    /// Called on the session's receive thread for each frame. Returns once the frame is in
    /// this process's memory, so Android can have its buffer back.
    func draw(resource: UInt32, composed: Double) {
        stats?.received()
        // The receive thread has no run loop to empty an autorelease pool, so each frame gets its
        // own, as Apple asks for nextDrawable() off the main thread: without it every drawable
        // stayed, with its Metal event, and after half an hour the Mac had none left for any app.
        autoreleasepool { drawFrame(resource: resource, composed: composed) }
    }

    private func drawFrame(resource: UInt32, composed: Double) {
        guard textures.count == Self.slots else { return }
        let slot = takeSlot()
        captureLock.lock()
        let copied = copy(resource: resource, offset: UInt64(slot * slotSize))
        if copied {
            receivedSlot = slot
            receivedAt = composed
            serial &+= 1
        }
        let texture = textures.count == Self.slots ? textures[slot] : nil
        captureLock.unlock()
        guard copied, let texture else {
            giveBack(slot)
            return
        }
        pendingLock.lock()
        guard presenting else {
            pendingLock.unlock()
            giveBack(slot)
            return
        }
        let old = pending
        pending = Frame(slot: slot, texture: texture, composed: composed)
        pendingLock.unlock()
        if let old { giveBack(old.slot) }
        // 收到新帧就申请显示缓冲区。等待时只替换待显示帧，主线程和接收线程都不等。
        if old == nil {
            drawables.async { [weak self] in
                let drawable = self?.layer.nextDrawable()
                DispatchQueue.main.async { [weak self] in self?.show(on: drawable) }
            }
        }
    }

    /// Main thread. Release the pending slot even when the layer has no drawable.
    private func show(on drawable: CAMetalDrawable?) {
        pendingLock.lock()
        let next = pending
        pending = nil
        pendingLock.unlock()
        guard let frame = next else { return }
        guard let drawable, let commands = queue.makeCommandBuffer() else {
            giveBack(frame.slot)
            return
        }
        // Where the frame goes in the drawable, worked out from both sizes at each frame, as
        // Moonlight does: the frame's shape, as large as fits, in the middle.
        let target = CGSize(width: drawable.texture.width, height: drawable.texture.height)
        let fit = min(target.width / CGFloat(frame.texture.width), target.height / CGFloat(frame.texture.height))
        let size = CGSize(width: (CGFloat(frame.texture.width) * fit).rounded(), height: (CGFloat(frame.texture.height) * fit).rounded())
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = drawable.texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        pass.colorAttachments[0].storeAction = .store
        if let encoder = commands.makeRenderCommandEncoder(descriptor: pass) {
            encoder.setViewport(MTLViewport(originX: ((target.width - size.width) / 2).rounded(),
                                            originY: ((target.height - size.height) / 2).rounded(),
                                            width: size.width, height: size.height, znear: 0, zfar: 1))
            encoder.setRenderPipelineState(pipeline)
            encoder.setFragmentTexture(frame.texture, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.endEncoding()
        }
        if let stats {
            let composed = frame.composed
            drawable.addPresentedHandler { shown in
                guard shown.presentedTime > 0 else { return }
                stats.presented(at: shown.presentedTime, composed: composed)
            }
        }
        commands.present(drawable)
        let slot = frame.slot
        // 在 GPU 完成读取前保留映射，完成后再归还帧槽。
        commands.addCompletedHandler { [self] _ in giveBack(slot) }
        commands.commit()
        firstFrame?()
        firstFrame = nil
    }

    /// Called on the main thread when the window's size or screen changes: the drawable is
    /// the window's pixels, set only here, as Moonlight's is.
    func setWindowPixels(_ size: CGSize) {
        guard size.width >= 1, size.height >= 1, size != layer.drawableSize else { return }
        layer.drawableSize = size
    }

    func latest(_ area: CGRect) -> (image: CGImage, serial: UInt64, time: TimeInterval)? {
        // 仅识别和控制队列等待正在写入的帧。渲染线程不等待识别。
        guard captureLock.lock(before: Date().addingTimeInterval(0.025)) else { return nil }
        defer { captureLock.unlock() }
        guard receivedSlot >= 0, width == 576, height == 1024,
              CGRect(x: 0, y: 0, width: width, height: height).contains(area),
              let crop = image(area, slot: receivedSlot) else { return nil }
        return (crop, serial, receivedAt)
    }

    private func image(_ area: CGRect, slot: Int) -> CGImage? {
        guard let memory else { return nil }
        let w = Int(area.width), h = Int(area.height)
        let start = memory.advanced(by: slot * slotSize + (Int(area.minY) * width + Int(area.minX)) * 4)
        var pixels = Data(capacity: w * h * 4)
        for y in 0..<h {
            pixels.append(start.advanced(by: y * width * 4).assumingMemoryBound(to: UInt8.self), count: w * 4)
        }
        guard let provider = CGDataProvider(data: pixels as CFData),
              let space = CGColorSpace(name: CGColorSpace.sRGB)
        else { return nil }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                       space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    // MARK: - The VM's frame server

    /// Shared memory both processes map; the VM copies frames into it. The VM makes it, as
    /// Swift can't call shm_open with the arguments that create one.
    private func shareMemory(size: Int) -> Bool {
        unmapMemory()
        var request = Data([UInt8(ascii: "M")])
        withUnsafeBytes(of: UInt64(size).littleEndian) { request.append(contentsOf: $0) }
        guard ask(request) else { return false }
        var length: UInt16 = 0
        guard recv(server, &length, 2, MSG_WAITALL) == 2 else { return false }
        var nameBytes = [UInt8](repeating: 0, count: Int(UInt16(littleEndian: length)) + 1)
        guard recv(server, &nameBytes, nameBytes.count - 1, MSG_WAITALL) == nameBytes.count - 1 else { return false }
        // Opening an existing one takes no mode, so the variadic call is safe with two arguments.
        typealias Open = @convention(c) (UnsafePointer<CChar>, Int32) -> Int32
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "shm_open") else { return false }
        let open = unsafeBitCast(symbol, to: Open.self)
        let fd = nameBytes.withUnsafeBufferPointer { $0.withMemoryRebound(to: CChar.self) { open($0.baseAddress!, O_RDWR) } }
        nameBytes.withUnsafeBufferPointer { _ = $0.withMemoryRebound(to: CChar.self) { shm_unlink($0.baseAddress!) } }
        guard fd >= 0 else { return false }
        defer { close(fd) }
        guard let mapped = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0), mapped != MAP_FAILED else { return false }
        memory = mapped
        memorySize = size
        buffer = device.makeBuffer(bytesNoCopy: mapped, length: size, options: .storageModeShared) { address, count in munmap(address, count) }
        if buffer == nil { munmap(mapped, size); memory = nil; memorySize = 0 }
        return buffer != nil
    }

    private func unmapMemory() {
        buffer = nil
        textures = []
        memory = nil
        memorySize = 0
    }

    private func copy(resource: UInt32, offset: UInt64) -> Bool {
        var request = Data([UInt8(ascii: "C")])
        withUnsafeBytes(of: resource.littleEndian) { request.append(contentsOf: $0) }
        withUnsafeBytes(of: offset.littleEndian) { request.append(contentsOf: $0) }
        return ask(request)
    }

    /// Sends one request and waits for its status byte, connecting first if needed.
    private func ask(_ request: Data) -> Bool {
        if server < 0 { server = (try? ScrcpyServer.openSocket(path: path)) ?? -1 }
        guard server >= 0 else { return false }
        let sent = request.withUnsafeBytes { Darwin.send(server, $0.baseAddress!, $0.count, 0) }
        var status: UInt8 = 1
        guard sent == request.count, recv(server, &status, 1, MSG_WAITALL) == 1 else {
            close(server)
            server = -1
            return false
        }
        return status == 0
    }

    /// A triangle covering the drawable, sampling the frame; Android's top row comes first.
    static let shaders = """
    #include <metal_stdlib>
    using namespace metal;
    struct Varyings { float4 position [[position]]; float2 uv; };
    vertex Varyings frameVertex(uint id [[vertex_id]]) {
        float2 uv = float2((id << 1) & 2, id & 2);
        return { float4(uv * float2(2, -2) + float2(-1, 1), 0, 1), uv };
    }
    fragment float4 frameFragment(Varyings in [[stage_in]], texture2d<float> frame [[texture(0)]]) {
        constexpr sampler pixels(filter::linear);
        return frame.sample(pixels, in.uv);
    }
    """
}


final class FrameStats {
    private let lock = NSLock()
    private var input = 0
    private var delays: [Double] = []

    func received() { lock.lock(); input += 1; lock.unlock() }

    func presented(at time: Double, composed: Double) {
        lock.lock()
        delays.append(time - composed)
        lock.unlock()
    }

    func take() -> (received: Int, presented: Int, p95: Int) {
        lock.lock()
        defer { input = 0; delays.removeAll(keepingCapacity: true); lock.unlock() }
        let samples = delays.sorted()
        let p95 = samples.isEmpty ? 0 : Int(samples[(samples.count - 1) * 95 / 100] * 1000)
        return (input, samples.count, p95)
    }
}
