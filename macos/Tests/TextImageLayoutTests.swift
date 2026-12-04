import XCTest

@testable import TodooCardMacApp

/// 文字生图排版测试：字号完全由调用方手动指定（无自动缩号），格子坐标为确定期望值。
final class TextImageLayoutTests: XCTestCase {

    private func repeatedText(_ n: Int) -> String { String(repeating: "字", count: n) }

    func testLayoutSingleColumnTopDown() {
        // 单列自上而下：f = 190 时单列容纳 760/190 = 4 格，最右列 x = 528-16-190 = 322，行距 190。
        let layout = TextImageGenerator.layout(text: "你好世界", fontSize: 190)
        XCTAssertEqual(layout.fontSize, 190)
        XCTAssertEqual(layout.truncatedCount, 0)
        let coords: [(Character, Int, Int)] = [
            ("你", 322, 16), ("好", 322, 206), ("世", 322, 396), ("界", 322, 586),
        ]
        XCTAssertEqual(layout.cells.count, coords.count)
        for (cell, (ch, x, y)) in zip(layout.cells, coords) {
            XCTAssertEqual(cell.character, ch, "字符顺序")
            XCTAssertEqual(cell.x, x, "'\(ch)' x")
            XCTAssertEqual(cell.y, y, "'\(ch)' y")
        }
    }

    func testLayoutNewlineColumns() {
        // 换行换列、右列在前：f = 248 → 两列 x = 264 / 16，行距 248（y = 16 / 264）。
        let layout = TextImageGenerator.layout(text: "你好\n世界", fontSize: 248)
        XCTAssertEqual(layout.fontSize, 248)
        XCTAssertEqual(layout.truncatedCount, 0)
        let coords: [(Character, Int, Int)] = [
            ("你", 264, 16), ("好", 264, 264), ("世", 16, 16), ("界", 16, 264),
        ]
        XCTAssertEqual(layout.cells.count, coords.count)
        for (cell, (ch, x, y)) in zip(layout.cells, coords) {
            XCTAssertEqual(cell.character, ch, "字符顺序")
            XCTAssertEqual(cell.x, x, "'\(ch)' x")
            XCTAssertEqual(cell.y, y, "'\(ch)' y")
        }
    }

    func testLongLineFitsAcrossColumnsAtMinFontSize() {
        // 字号 1：单行 760 字续列后完整显示（单列容纳 760 格）。
        let layout = TextImageGenerator.layout(text: repeatedText(760), fontSize: 1)
        XCTAssertEqual(layout.fontSize, 1)
        XCTAssertEqual(layout.cells.count, 760)
        XCTAssertEqual(layout.truncatedCount, 0)
    }

    /// 面板字号刻度：20…500、步长 20、默认 100；回填的任意字号夹到范围内并吸附到最近刻度。
    func testFontSizeScaleSnapsToStep() {
        let scale = TextImageGenerator.FontSizeScale.self
        XCTAssertEqual(scale.minimum, 20)
        XCTAssertEqual(scale.maximum, 500)
        XCTAssertEqual(scale.step, 20)
        XCTAssertEqual(scale.default, 100)
        // 默认值与上限均落在刻度上。
        XCTAssertEqual((scale.default - scale.minimum) % scale.step, 0)
        XCTAssertEqual((scale.maximum - scale.minimum) % scale.step, 0)

        let expected: [(input: Int, snapped: Int)] = [
            (0, 20), (8, 20), (20, 20), (29, 20), (30, 40), (31, 40),
            (100, 100), (204, 200), (500, 500), (512, 500),
        ]
        for case let (input, output) in expected {
            XCTAssertEqual(scale.snapped(input), output, "snapped(\(input))")
        }
        XCTAssertEqual(scale.backfilled(nil), 100, "旧 sidecar（无字号）回填默认值")
        XCTAssertEqual(scale.backfilled(204), 200, "非刻度字号回填吸附到最近刻度")
    }

    /// 面板最小刻度 20 下的单列容量：776px = 38 整格 + 16px（≥ 半格）→ 39 格；512px 可排 26 列。
    func testCapacityAtMinimumScale() {
        let layout = TextImageGenerator.layout(
            text: String(repeating: "字", count: 39), fontSize: TextImageGenerator.FontSizeScale.minimum
        )
        XCTAssertEqual(layout.cells.count, 39)
        XCTAssertEqual(layout.truncatedCount, 0)
        let overflow = TextImageGenerator.layout(
            text: String(repeating: "字", count: 40), fontSize: TextImageGenerator.FontSizeScale.minimum
        )
        XCTAssertEqual(overflow.cells.count, 39)
        XCTAssertEqual(overflow.truncatedCount, 1)
    }

    func testHalfCharacterRowIsShown() {
        // 字号 100：列高 776 = 7 整格 + 76px ≥ 半格 → 第 8 格以半字显示（底部裁剪）。
        let layout = TextImageGenerator.layout(text: repeatedText(8), fontSize: 100)
        XCTAssertEqual(layout.fontSize, 100)
        XCTAssertEqual(layout.cells.count, 8)
        XCTAssertEqual(layout.truncatedCount, 0)
        XCTAssertEqual(layout.cells[7].y, 716)
    }

    func testLineOverflowShowsOnlyColumnCapacity() {
        // 9 字超过列容量（7 整格 + 1 半格 = 8）：仅显示前 8 字。
        let layout = TextImageGenerator.layout(text: repeatedText(9), fontSize: 100)
        XCTAssertEqual(layout.fontSize, 100)
        XCTAssertEqual(layout.cells.count, 8)
        XCTAssertEqual(layout.truncatedCount, 1)
    }

    func testLongLineShowsOnlyFirstColumn() {
        // 每行独占一列：字号 100 时单列容量 8 格（7 整格 + 1 半格）——40 字只显示前 8 字。
        let layout = TextImageGenerator.layout(text: repeatedText(40), fontSize: 100)
        XCTAssertEqual(layout.fontSize, 100)
        XCTAssertEqual(layout.cells.count, 8)
        XCTAssertEqual(layout.truncatedCount, 32)
    }

    func testNewlineNeverCountedAsTruncated() {
        // 结尾换行符强制换列但永不计入截断字符数。
        let layout = TextImageGenerator.layout(text: "你好\n", fontSize: 100)
        XCTAssertEqual(layout.truncatedCount, 0)
        XCTAssertEqual(layout.cells.map(\.character), ["你", "好"])
    }

    func testLayoutStaysInSafeArea() {
        // 上/右 16px 边距；下/左贴边——每格至少一半在画布内可见（半字裁剪）。
        for (text, fontSize) in [("你好世界", 190), ("你好\n世界", 248), (repeatedText(2000), 10)] {
            let layout = TextImageGenerator.layout(text: text, fontSize: fontSize)
            for cell in layout.cells {
                let visibleWidth = min(cell.x + layout.fontSize, 512) - max(cell.x, 0)
                let visibleHeight = min(cell.y + layout.fontSize, 792) - max(cell.y, 16)
                XCTAssertGreaterThanOrEqual(visibleWidth, layout.fontSize / 2, "\(text) x=\(cell.x) 可见不足半格")
                XCTAssertGreaterThanOrEqual(visibleHeight, layout.fontSize / 2, "\(text) y=\(cell.y) 可见不足半格")
                XCTAssertLessThanOrEqual(cell.x + layout.fontSize, 512, "\(text) 越右界")
                XCTAssertLessThanOrEqual(cell.y, 792, "\(text) 越下界")
            }
        }
    }
}
