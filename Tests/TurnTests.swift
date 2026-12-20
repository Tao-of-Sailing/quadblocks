import Foundation

func testTurn(_ board: Board) {
    let options = board.candidates()
    precondition(options.count == 1 && options[0].column == 6)
    var turn = Turn()
    turn.observe(board, at: 1)
    let old = turn.generation
    turn.reset("手动")
    turn.observe(board, at: 2)
    turn.accept(options, pick: 0, generation: old, original: board, current: board)
    precondition(turn.waiting && turn.nextMove(on: board, at: 3) == nil)
    let changed = Board(moving: board.moving.offset(1, 0), stack: board.stack)
    turn.accept(options, pick: 0, generation: turn.generation, original: board, current: changed)
    precondition(turn.waiting)
    var fallback = turn
    fallback.observe(board, at: 7.51)
    precondition(fallback.nextMove(on: board, at: 7.51) == .right)
    var lower = Turn()
    let lowBoard = Board(moving: board.moving.offset(0, 7), stack: board.stack)
    lower.observe(lowBoard, at: 1)
    precondition(lower.nextMove(on: lowBoard, at: 1) == .right)
    for approved in [true, false] {
        var run = turn
        run.accept(options, pick: approved ? 0 : nil, generation: run.generation, original: board, current: board)
        for dx in 0...3 {
            let view = Board(moving: board.moving.offset(dx, 0), stack: board.stack)
            let t = Double(dx + 3)
            precondition(run.nextMove(on: view, at: t) == (dx == 3 ? .drop : .right))
            precondition(run.nextMove(on: view, at: t + 0.1) == nil)
        }
        precondition(run.drops == 0)
        let next = Board(moving: board.moving, stack: [])
        for _ in 0..<2 { precondition(run.nextMove(on: next, at: 7) == nil) }
        precondition(run.lines == 1 && run.drops == 1 && run.byJev == (approved ? 1 : 0))
    }
    print("PASS 等待超时、低位快算、过期拒绝、单候选、弃选、横移回读、落地去重")
}
