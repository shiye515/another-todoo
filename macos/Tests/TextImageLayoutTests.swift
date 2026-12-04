import XCTest

@testable import TodooCardMacApp

/// 文字生图排版测试：自动字号表与格子坐标均为 design.md 附录 A 的确定期望值。
final class TextImageLayoutTests: XCTestCase {

    private func repeatedText(_ n: Int) -> String { String(repeating: "字", count: n) }

    func testFontSizeTable() {
        // design.md 附录 A.1：放不下就缩小字号；1px 时单列容纳 784 字（物理容量）。
        let expected: [(n: Int, fontSize: Int, shown: Int, truncated: Int)] = [
            (1, 496, 1, 0), (2, 392, 2, 0), (4, 196, 4, 0), (10, 78, 10, 0),
            (49, 16, 49, 0), (50, 15, 50, 0), (53, 14, 53, 0), (78, 10, 78, 0),
            (98, 8, 98, 0), (99, 7, 99, 0), (784, 1, 784, 0), (2000, 1, 784, 1216),
        ]
        for (n, fontSize, shown, truncated) in expected {
            let layout = TextImageGenerator.layout(text: repeatedText(n))
            XCTAssertEqual(layout.fontSize, fontSize, "N=\(n)")
            XCTAssertEqual(layout.cells.count, shown, "N=\(n) 输出字符数")
            XCTAssertEqual(layout.truncatedCount, truncated, "N=\(n) 截断数")
        }
    }

    func testLayoutYouHaoShiJie() {
        // design.md 附录 A.2：无换行单列自上而下，f = 196。
        let layout = TextImageGenerator.layout(text: "你好世界")
        XCTAssertEqual(layout.fontSize, 196)
        XCTAssertEqual(layout.truncatedCount, 0)
        let coords: [(Character, Int, Int)] = [
            ("你", 316, 4), ("好", 316, 200), ("世", 316, 396), ("界", 316, 592),
        ]
        XCTAssertEqual(layout.cells.count, coords.count)
        for (cell, (ch, x, y)) in zip(layout.cells, coords) {
            XCTAssertEqual(cell.character, ch, "字符顺序")
            XCTAssertEqual(cell.x, x, "'\(ch)' x")
            XCTAssertEqual(cell.y, y, "'\(ch)' y")
        }
    }

    func testLayoutNewlineColumns() {
        // design.md 附录 A.3：换行换列、右列在前，f = 248。
        let layout = TextImageGenerator.layout(text: "你好\n世界")
        XCTAssertEqual(layout.fontSize, 248)
        XCTAssertEqual(layout.truncatedCount, 0)
        let coords: [(Character, Int, Int)] = [
            ("你", 264, 4), ("好", 264, 252), ("世", 16, 4), ("界", 16, 252),
        ]
        XCTAssertEqual(layout.cells.count, coords.count)
        for (cell, (ch, x, y)) in zip(layout.cells, coords) {
            XCTAssertEqual(cell.character, ch, "字符顺序")
            XCTAssertEqual(cell.x, x, "'\(ch)' x")
            XCTAssertEqual(cell.y, y, "'\(ch)' y")
        }
    }

    func testLayoutTruncatesOnlyBeyondPhysicalCapacity() throws {
        // design.md 附录 A.4：单行 7000 字超过 f = 1 时的物理容量（单列 784 字），
        // 输出前 784 字、截断其余——这是唯一的截断情形。
        let layout = TextImageGenerator.layout(text: repeatedText(7000))
        XCTAssertEqual(layout.fontSize, 1)
        XCTAssertEqual(layout.cells.count, 784)
        XCTAssertEqual(layout.truncatedCount, 7000 - 784)
        XCTAssertEqual(layout.cells.last?.character, "字")
    }

    func testNewlineNeverCountedAsTruncated() {
        // 结尾换行符强制换列但永不计入截断字符数。
        let layout = TextImageGenerator.layout(text: "你好\n")
        XCTAssertEqual(layout.truncatedCount, 0)
        XCTAssertEqual(layout.cells.map(\.character), ["你", "好"])
    }

    func testLayoutStaysInSafeArea() {
        // 安全边距：左右 16px（x ∈ [16, 512]）、上下 4px（y ∈ [4, 788]）。
        for text in ["你好世界", "你好\n世界", repeatedText(2000)] {
            let layout = TextImageGenerator.layout(text: text)
            for cell in layout.cells {
                XCTAssertGreaterThanOrEqual(cell.x, 16, "\(text) x=\(cell.x)")
                XCTAssertGreaterThanOrEqual(cell.y, 4, "\(text) y=\(cell.y)")
                XCTAssertLessThanOrEqual(cell.x + layout.fontSize, 512, "\(text) 越右界")
                XCTAssertLessThanOrEqual(cell.y + layout.fontSize, 788, "\(text) 越下界")
            }
        }
    }
}
