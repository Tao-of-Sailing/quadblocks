import AppKit

// BlockDrop 1.0.82 初始浅色主题。通过四边、设置图标和棋盘底色校准。
// 仅读取格心，忽略投影的空心边框。
enum BlockFrame {
    static let modelArea = CGRect(x: 144, y: 360, width: 288, height: 564)
    case play(Board)
    case ended, unknown
    static func read(_ image: CGImage) -> BlockFrame {
        guard image.width == 576, image.height == 1024, image.bytesPerRow == 2304,
            let data = image.dataProvider?.data, let p = CFDataGetBytePtr(data)
        else { return .unknown }
        func matches(_ x: Int, _ y: Int, _ c: Int) -> Bool {
            let i = (y * 576 + x) * 4
            return abs(Int(p[i]) - (c >> 16)) < 9 && abs(Int(p[i + 1]) - ((c >> 8) & 255)) < 9
                && abs(Int(p[i + 2]) - (c & 255)) < 9
        }
        if matches(115, 605, 0x36618e), matches(457, 643, 0x36618e), matches(490, 340, 0xf8f9ff),
            matches(80, 650, 0xf8f9ff), matches(35, 300, 0x727275), matches(230, 350, 0xba1a1a)
        {
            return .ended
        }
        guard matches(152, 375, 0x6c8cae), matches(423, 910, 0x6c8cae), matches(152, 625, 0x6c8cae),
            matches(423, 625, 0x6c8cae), matches(288, 370, 0x6c8cae), matches(288, 915, 0x6c8cae),
            matches(518, 80, 0x43474e)
        else { return .unknown }
        var cells = [Cell]()
        for y in 0..<20 {
            for x in 0..<10 {
                let px = 168 + (267 * x + 5) / 10
                let py = 386 + y * 27
                if matches(px, py, 0xeeeeee) { continue }
                let i = (py * 576 + px) * 4
                let hi = max(p[i], p[i + 1], p[i + 2])
                let lo = min(p[i], p[i + 1], p[i + 2])
                guard hi - lo > 50 else { return .unknown }
                cells.append(Cell(x, y))
            }
        }
        // 活动块必须连通、与堆面分离且尚有调整时间。动画或刚露出半块时不下指令。
        guard cells.count >= 4, cells[0].y < 15 else { return .unknown }
        let piece = Cells(cells.prefix(4))
        let stack = Cells(cells.dropFirst(4))
        guard stack.isEmpty || (stack.top > piece.bottom + 1 && stack.bottom == 19) else { return .unknown }
        var connected: Cells = [cells[0]]
        for _ in 0..<3 {
            for c in piece where connected.contains(where: { abs(c.x - $0.x) + abs(c.y - $0.y) == 1 }) {
                connected.insert(c)
            }
        }
        return connected == piece ? .play(Board(moving: piece, stack: stack)) : .unknown
    }
}
