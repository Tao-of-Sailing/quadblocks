import AppKit

@main enum BlockTests {
    static func main() throws {
        let bar: Cells = [Cell(3, 2), Cell(4, 2), Cell(5, 2), Cell(6, 2)]
        let row = Cells((0..<6).map { Cell($0, 19) })
        let b = Board(moving: bar, stack: row)
        testTurn(b)
        testWindows(b)
        precondition(b.sameTurn(Board(moving: bar.offset(0, 1), stack: row)))
        precondition(!b.sameTurn(Board(moving: bar.offset(1, 0), stack: row)))
        precondition(!b.sameTurn(Board(moving: bar.offset(0, -1), stack: row)))
        precondition(!b.sameTurn(Board(moving: bar, stack: [])))
        let moves = b.choices()
        precondition(moves.count == 17 && moves[0].column == 6 && moves[0].lines == 1 && moves[0].after.isEmpty)
        let wall = Cells((16..<20).flatMap { y in (0..<9).map { Cell($0, y) } })
        let vertical = Board(moving: bar, stack: wall).choices()[0]
        precondition(vertical.column == 9 && vertical.turns == 1 && vertical.lines == 4 && vertical.after.isEmpty)
        print("PASS 落点、旋转、消行、旧方案作废")
        var board = Board(moving: bar, stack: [])
        let pieces = [
            bar.normalized, Cells([Cell(0, 0), Cell(0, 1), Cell(1, 1), Cell(2, 1)]),
            Cells([Cell(0, 1), Cell(1, 1), Cell(1, 0), Cell(2, 0)]),
        ]
        var lines = 0
        for n in 0..<100 {
            let first = board.choices()[0]
            lines += first.lines
            precondition(first.after.count + 10 * first.lines == board.stack.count + 4)
            board = Board(moving: pieces[n % 3].offset(3, 0), stack: first.after)
        }
        print("PASS 离线几何回归 100次，消行", lines)
        for path in CommandLine.arguments.dropFirst() {
            let src = NSBitmapImageRep(data: try Data(contentsOf: URL(fileURLWithPath: path)))!.cgImage!
            let rect = CGRect(x: 0, y: 0, width: 576, height: 1024)
            let c = CGContext(
                data: nil, width: 576, height: 1024, bitsPerComponent: 8, bytesPerRow: 2304,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
            c.draw(src, in: rect)
            switch BlockFrame.read(c.makeImage()!) {
            case .play(let b): precondition(path.contains("board") && b.stack.count == 8 && b.moving.count == 4)
            case .ended: precondition(path.contains("end"))
            case .unknown: preconditionFailure("未识别" + path)
            }
            c.clear(rect)
            guard case .unknown = BlockFrame.read(c.makeImage()!) else { fatalError("遮挡误识别") }
            print("PASS 实机帧及遮挡", path)
        }
    }
}
