import AVFoundation
import AppKit

/// Android 从左上角计数，AppKit 从左下角计数。只接受画面内开始的手势。
struct TouchMap {
    let pixels: CGSize
    let rect: CGRect

    init(pixels: CGSize, bounds: CGRect) {
        self.pixels = pixels
        rect = AVMakeRect(aspectRatio: pixels, insideRect: bounds)
    }

    func point(_ p: CGPoint, held: Bool = false) -> (x: Int, y: Int)? {
        guard rect.width > 0, rect.height > 0, held || rect.contains(p) else { return nil }
        let x = ((p.x - rect.minX) * pixels.width / rect.width).rounded(.down)
        let y = ((rect.maxY - p.y) * pixels.height / rect.height).rounded(.down)
        return (Int(min(max(0, x), pixels.width - 1)), Int(min(max(0, y), pixels.height - 1)))
    }
}

final class Screen: NSView {
    let device: Device
    var select: () -> Void = {}
    var manualInput: () -> Void = {}
    private var last: (x: Int, y: Int)?

    init(_ device: Device) {
        self.device = device
        super.init(frame: .zero)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError() }
    override var acceptsFirstResponder: Bool { true }

    func refresh() {
        if let renderer = device.renderer {
            if layer !== renderer.layer { layer = renderer.layer }
            needsLayout = true
        } else if layer is CAMetalLayer {
            layer = CALayer()
            last = nil
        }
    }

    override func layout() {
        super.layout()
        device.renderer?.setWindowPixels(convertToBacking(bounds).size)
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsLayout = true
    }

    private func position(_ event: NSEvent) -> (x: Int, y: Int)? {
        let map = TouchMap(pixels: device.size, bounds: bounds)
        return map.point(convert(event.locationInWindow, from: nil), held: last != nil)
    }

    private func send(_ action: ScrcpySession.TouchAction, _ xy: (x: Int, y: Int)) {
        manualInput()
        device.session?.sendTouch(
            action, x: xy.x, y: xy.y, width: Int(device.size.width), height: Int(device.size.height))
        last = action == .up ? nil : xy
    }

    override func mouseDown(with event: NSEvent) {
        select()
        guard device.state == .live, let p = position(event) else { return }
        send(.down, p)
    }

    override func mouseDragged(with event: NSEvent) {
        if last != nil, let p = position(event) { send(.move, p) }
    }

    override func mouseUp(with event: NSEvent) {
        if let last { send(.up, position(event) ?? last) }
    }

    override func resignFirstResponder() -> Bool {
        if let last { send(.up, last) }
        return true
    }

    override func scrollWheel(with event: NSEvent) {
        guard device.state == .live, let p = position(event) else { return }
        select()
        let scale = event.hasPreciseScrollingDeltas ? 0.04 : 1
        manualInput()
        device.session?.sendScroll(
            x: p.x, y: p.y, width: Int(device.size.width), height: Int(device.size.height),
            horizontal: event.scrollingDeltaX * scale, vertical: event.scrollingDeltaY * scale)
    }

    func key(_ code: Int32) {
        manualInput()
        device.session?.sendKey(.down, keycode: code)
        device.session?.sendKey(.up, keycode: code)
    }

    override func rightMouseDown(with event: NSEvent) {
        select()
        key(4)
    }

    override func keyDown(with event: NSEvent) {
        guard device.state == .live, !event.modifierFlags.contains(.command) else { return }
        manualInput()
        switch event.keyCode {
        case 36, 76: key(66)
        case 51: key(67)
        case 53: key(4)
        case 48: key(61)
        case 123: key(21)
        case 124: key(22)
        case 125: key(20)
        case 126: key(19)
        default:
            if let text = event.characters, !text.isEmpty { device.session?.sendText(text) }
        }
    }

    @objc func paste(_ sender: Any?) {
        if device.state == .live, let text = NSPasteboard.general.string(forType: .string) {
            manualInput()
            device.session?.sendPaste(text)
        }
    }
}
