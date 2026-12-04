import CoreGraphics
import XCTest

@testable import TodooCardMacApp

/// 文字生图渲染测试：锁定像素级硬约束——全图仅前景/背景两种精确调色板色、
/// 安全区外纯背景、确定性输出。不断言具体字形（跨 OS 版本可能不同）。
final class TextImageRenderTests: XCTestCase {

    private let foreground = (r: UInt8(0), g: UInt8(0), b: UInt8(0))       // 黑
    private let background = (r: UInt8(255), g: UInt8(255), b: UInt8(255)) // 白

    private func pixelBytes(_ image: CGImage) throws -> [UInt8] {
        let context = try XCTUnwrap(CGContext(
            data: nil,
            width: image.width,
            height: image.height,
            bitsPerComponent: 8,
            bytesPerRow: image.width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let data = try XCTUnwrap(context.data)
        return Array(
            UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self), count: image.width * image.height * 4)
        )
    }

    func testOutputSize() throws {
        let image = try TextImageGenerator.render(
            text: "你好", foreground: foreground, background: background
        )
        XCTAssertEqual(image.width, 528)
        XCTAssertEqual(image.height, 792)
    }

    func testOutputContainsOnlyTwoColors() throws {
        let bytes = try pixelBytes(try TextImageGenerator.render(
            text: "你好", foreground: foreground, background: background
        ))
        var blackPixels = 0
        for index in 0..<(bytes.count / 4) {
            let offset = index * 4
            let isForeground = bytes[offset] == foreground.r
                && bytes[offset + 1] == foreground.g
                && bytes[offset + 2] == foreground.b
            let isBackground = bytes[offset] == background.r
                && bytes[offset + 1] == background.g
                && bytes[offset + 2] == background.b
            XCTAssertTrue(isForeground || isBackground, "像素 \(index % 528),\(index / 528) 含中间色或半透明")
            if isForeground { blackPixels += 1 }
        }
        XCTAssertGreaterThan(blackPixels, 0, "文字笔画应产生前景像素")
    }

    func testMarginsArePureBackground() throws {
        let bytes = try pixelBytes(try TextImageGenerator.render(
            text: "你好", foreground: foreground, background: background
        ))
        let width = 528
        let height = 792
        // 墨迹经垂直居中：上下留白对称且 ≥ 4px；左右边距 ≥ 16px。
        let marginX = 16
        let marginY = 4
        for y in 0..<height {
            for x in 0..<width {
                let inMargin = x < marginX || x >= width - marginX
                    || y < marginY || y >= height - marginY
                guard inMargin else { continue }
                let offset = (y * width + x) * 4
                XCTAssertEqual(bytes[offset], 255, "边距像素 (\(x), \(y)) R")
                XCTAssertEqual(bytes[offset + 1], 255, "边距像素 (\(x), \(y)) G")
                XCTAssertEqual(bytes[offset + 2], 255, "边距像素 (\(x), \(y)) B")
            }
        }
    }

    func testRenderIsDeterministic() throws {
        let first = try pixelBytes(try TextImageGenerator.render(
            text: "你好\n世界", foreground: foreground, background: background
        ))
        let second = try pixelBytes(try TextImageGenerator.render(
            text: "你好\n世界", foreground: foreground, background: background
        ))
        XCTAssertEqual(first, second, "同输入两次渲染应逐字节一致")
    }

    func testEmptyTextThrows() {
        XCTAssertThrowsError(try TextImageGenerator.render(
            text: "", foreground: foreground, background: background
        )) { error in
            XCTAssertEqual(error as? TextImageGenerator.TextImageError, .emptyText)
        }
    }

    func testSameColorsThrows() {
        XCTAssertThrowsError(try TextImageGenerator.render(
            text: "你好", foreground: foreground, background: (r: 0, g: 0, b: 0)
        )) { error in
            XCTAssertEqual(error as? TextImageGenerator.TextImageError, .sameColors)
        }
    }
}
