import AppKit

// Only --measure on temporary disks. Count verified placements, never model replies.
final class Measurement {
    private let boot = uptime
    private var started: TimeInterval?
    private var nextSample: TimeInterval = 0

    func tick(_ arena: Arena) {
        let windows = arena.pilot.windows
        let now = uptime
        if started == nil && windows.allSatisfy({ $0.device.state == .live }) {
            started = now
            arena.start()
            for slot in windows { _ = slot.device.renderer?.stats?.take() }
            print("BEGIN", now - boot)
        }
        if now >= nextSample {
            nextSample = now + 5
            print(
                Int(now - boot), arena.pilot.modelStatus,
                windows.map {
                    "\($0.device.status) \($0.status) 块\($0.turn.drops) Jev\($0.turn.byJev) 行\($0.turn.lines)"
                })
            fflush(stdout)
        }
        let duration = now - (started ?? now)
        let passed = windows.allSatisfy { $0.turn.byJev >= 5 && $0.turn.lines > 0 }
        let failed = windows.contains { $0.device.hasStarted && $0.device.state == .off }
        guard passed || failed || duration > 125 || now - boot > 400 else { return }
        print("SAMPLE", duration, windows.compactMap { $0.device.renderer?.stats?.take() })
        print(
            "RESULT", passed ? "PASS" : (failed ? "DEVICE_ERROR" : "TIMEOUT"),
            windows.map { [$0.turn.drops, $0.turn.byJev, $0.turn.lines] })
        fflush(stdout)
        NSApp.terminate(nil)
    }
}
