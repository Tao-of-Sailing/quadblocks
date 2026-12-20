import Foundation

struct Cell: Hashable {
    let x, y: Int
    init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }
}

typealias Cells = Set<Cell>
extension Set where Element == Cell {
    var left: Int { map(\.x).min() ?? 0 }
    var top: Int { map(\.y).min() ?? 0 }
    var bottom: Int { map(\.y).max() ?? 0 }
    func offset(_ dx: Int, _ dy: Int) -> Cells { Set(map { Cell($0.x + dx, $0.y + dy) }) }
    var normalized: Cells { offset(-left, -top) }
    var clockwise: Cells { Set(map { Cell(-$0.y, $0.x) }).normalized }
}

struct Landing {
    let column, turns, cost, lines: Int
    let shape, after: Cells
    var info: String { "第\(column+1)列 · 转\(turns)次 · 消\(lines)行" }
}

// 用当前画面的几何轮廓搜索可以从上方直接到达的落点。触底前逐步看图校正。
struct Board {
    private static let holePenalty = 52, roughnessPenalty = 4, heightPenalty = 7, lineReward = 28
    private static let candidateMargin = 20
    let moving, stack: Cells
    func sameTurn(_ b: Board) -> Bool {
        stack == b.stack && moving.normalized == b.moving.normalized && moving.left == b.moving.left
            && moving.top <= b.moving.top
    }
    func choices() -> [Landing] {
        var shape = moving.normalized
        var seen = Set<Cells>()
        var options = [Landing]()
        for turns in 0..<4 {
            guard seen.insert(shape).inserted else { break }
            let width = shape.map(\.x).max()! + 1
            for x in 0...(10 - width) {
                var mask = shape.offset(x, 0)
                guard mask.isDisjoint(with: stack) else { continue }
                while mask.bottom < 19 && stack.isDisjoint(with: mask.offset(0, 1)) { mask = mask.offset(0, 1) }
                guard mask.top >= moving.top else { continue }
                let occupied = mask.union(stack)
                var rows = [Int](repeating: 0, count: 20)
                for c in occupied { rows[c.y] += 1 }
                let full = rows.indices.filter { rows[$0] == 10 }
                var heights = [Int](repeating: 0, count: 10)
                var after = Cells()
                for c in occupied where rows[c.y] < 10 {
                    let y = c.y + full.filter { $0 > c.y }.count
                    heights[c.x] = max(heights[c.x], 20 - y)
                    after.insert(Cell(c.x, y))
                }
                let total = heights.reduce(0, +)
                let holes = total - after.count
                let rough = zip(heights, heights.dropFirst()).reduce(0) { $0 + abs($1.0 - $1.1) }
                let cost =
                    holes * Self.holePenalty + rough * Self.roughnessPenalty + heights.max()! * Self.heightPenalty
                    - full.count * Self.lineReward
                options.append(
                    Landing(column: x, turns: turns, cost: cost, lines: full.count, shape: shape, after: after))
            }
            shape = shape.clockwise
        }
        return options.sorted { $0.cost < $1.cost }
    }
}

extension Board {
    func candidates() -> [Landing] {
        let options = choices()
        guard let best = options.first else { return [] }
        return Array(options.prefix(2).filter { $0.cost <= best.cost + Self.candidateMargin })
    }
}
