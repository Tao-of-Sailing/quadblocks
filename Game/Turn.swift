import Foundation

// A turn belongs to one window. Only a matching stack on the next piece earns credit.
enum Move: Int32 {
    case left = 21
    case right = 22
    case rotate = 52
    case drop = 62
}

struct Turn {
    private enum Phase {
        case idle
        case waiting(Board, since: TimeInterval)
        case executing(Plan, awaiting: Feedback)
    }
    private struct Plan {
        let landing: Landing
        let stack: Cells
        let byJev: Bool
    }
    private enum Feedback {
        case none
        case rotation(Cells)
        case shift(Cells)
        case landing
    }

    private let fastSolveRow = 9
    private let maxModelWait: TimeInterval = 5.5
    private var phase = Phase.idle
    private var lastKey: TimeInterval = 0
    private(set) var generation = 0
    private(set) var status = "等待棋盘"
    private(set) var drops = 0
    private(set) var lines = 0
    private(set) var byJev = 0

    var waiting: Bool {
        if case .waiting = phase { return true }
        return false
    }

    mutating func reset(_ message: String) {
        generation += 1
        phase = .idle
        status = message
    }

    mutating func observe(_ board: Board, at now: TimeInterval) {
        if case .executing = phase { return }
        if case .waiting(let old, let since) = phase, old.sameTurn(board) {
            if board.moving.top < fastSolveRow && now - since <= maxModelWait { return }
        } else if board.moving.top < fastSolveRow {
            reset("排队 · 本机 Jev")
            phase = .waiting(board, since: now)
            return
        }
        reset("重新读盘")
        if let best = board.choices().first { execute(best, on: board, byJev: false) }
    }

    mutating func comparing() { status = "Jev · 比较落点" }

    mutating func accept(
        _ options: [Landing], pick: Int?, generation request: Int,
        original: Board, current: Board
    ) {
        guard waiting, generation == request, original.sameTurn(current), !options.isEmpty else { return }
        execute(options[pick ?? 0], on: current, byJev: pick != nil)
    }

    private mutating func execute(_ move: Landing, on board: Board, byJev: Bool) {
        let plan = Plan(landing: move, stack: board.stack, byJev: byJev)
        phase = .executing(plan, awaiting: .none)
        status = (byJev ? "Jev" : "快算") + " · " + move.info
    }

    mutating func nextMove(on board: Board, at now: TimeInterval) -> Move? {
        guard case .executing(let plan, let feedback) = phase else { return nil }
        let elapsed = now - lastKey
        let move = plan.landing
        if case .landing = feedback {
            if board.stack == move.after && board.moving.top <= 4 {
                drops += 1
                lines += move.lines
                if plan.byJev { byJev += 1 }
                reset("已核实落点")
            } else if elapsed > 2 {
                reset("重新读盘")
            }
            return nil
        }
        guard board.stack == plan.stack else {
            reset("重新读盘")
            return nil
        }
        let piece = board.moving
        if case .shift(let expected) = feedback,
            piece.normalized != expected.normalized || piece.left != expected.left
        {
            if elapsed > 0.65 { reset("重新定位") }
            return nil
        }
        guard elapsed > 0.075, piece.top <= 13 else { return nil }
        let key: Move
        if piece.normalized != move.shape {
            if case .rotation(let previous) = feedback, previous == piece.normalized, elapsed < 0.55 { return nil }
            phase = .executing(plan, awaiting: .rotation(piece.normalized))
            key = .rotate
        } else if piece.left != move.column {
            let dx = piece.left < move.column ? 1 : -1
            phase = .executing(plan, awaiting: .shift(piece.offset(dx, 0)))
            key = dx > 0 ? .right : .left
        } else {
            phase = .executing(plan, awaiting: .landing)
            key = .drop
        }
        lastKey = now
        return key
    }
}
