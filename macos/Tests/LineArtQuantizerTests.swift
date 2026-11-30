import CoreGraphics
import XCTest

@testable import TodooCardMacApp

/// 「线稿 + 纯色填充」算法测试：确定性、线稿强制黑、区域平涂、六色约束与线宽保障。
final class LineArtQuantizerTests: XCTestCase {

    private let palette: [(UInt8, UInt8, UInt8)] = [
        (0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0),
    ]

    private func makeContext(width: Int, height: Int) throws -> CGContext {
        try XCTUnwrap(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
    }

    private func pixelBytes(_ image: CGImage) throws -> [UInt8] {
        let context = try makeContext(width: image.width, height: image.height)
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let data = try XCTUnwrap(context.data)
        return Array(UnsafeBufferPointer(
            start: data.assumingMemoryBound(to: UInt8.self),
            count: image.width * image.height * 4
        ))
    }

    /// 左半白色、右半蓝色：中部形成一条强垂直边缘。
    private func halfSplitImage(width: Int = 96, height: Int = 96) throws -> CGImage {
        let context = try makeContext(width: width, height: height)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
        context.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
        context.fill(CGRect(x: width / 2, y: 0, width: width / 2, height: height))
        return try XCTUnwrap(context.makeImage())
    }

    /// 白底 + 1px 黑色竖线（模拟细线稿）。
    private func imageWithOnePixelLine(width: Int = 64, height: Int = 64) throws -> CGImage {
        let context = try makeContext(width: width, height: height)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: width / 2, y: 4, width: 1, height: height - 8))
        return try XCTUnwrap(context.makeImage())
    }

    func testDeterministicOutput() throws {
        let source = try halfSplitImage()
        let first = try pixelBytes(try LineArtQuantizer.extract(source))
        let second = try pixelBytes(try LineArtQuantizer.extract(source))
        XCTAssertEqual(first, second, "相同输入必须产生字节级一致的输出")
    }

    func testEndToEndOutputUsesOnlyPalette() throws {
        let source = try halfSplitImage()
        let output = try ImageProcessor.computeQuantized(source, algorithm: .none, prePass: .lineArt)
        let bytes = try pixelBytes(output)
        for index in 0..<(bytes.count / 4) {
            let color = (bytes[index * 4], bytes[index * 4 + 1], bytes[index * 4 + 2])
            XCTAssertTrue(palette.contains { $0 == color }, "输出含非调色板颜色 \(color)")
        }
    }

    func testStrongEdgeBecomesBlackLineWithFlatRegions() throws {
        let source = try halfSplitImage()
        let width = source.width
        let height = source.height
        let output = try ImageProcessor.computeQuantized(source, algorithm: .none, prePass: .lineArt)
        let bytes = try pixelBytes(output)

        // 左半区域平涂为纯白、右半平涂为纯蓝（无抖动噪点）
        for y in 10..<(height - 10) {
            let left = (y * width + 8) * 4
            XCTAssertEqual(bytes[left], 255, "左区域 y=\(y) 应平涂纯白")
            XCTAssertEqual(bytes[left + 1], 255)
            XCTAssertEqual(bytes[left + 2], 255)
            let right = (y * width + width - 9) * 4
            XCTAssertEqual(bytes[right], 0, "右区域 y=\(y) 应平涂纯蓝")
            XCTAssertEqual(bytes[right + 1], 0)
            XCTAssertEqual(bytes[right + 2], 255)
        }

        // 中部强边缘输出为黑色线稿
        var rowsWithBlackLine = 0
        for y in 10..<(height - 10) {
            for x in (width / 2 - 3)...(width / 2 + 3) {
                let o = (y * width + x) * 4
                if bytes[o] == 0, bytes[o + 1] == 0, bytes[o + 2] == 0 {
                    rowsWithBlackLine += 1
                    break
                }
            }
        }
        XCTAssertGreaterThan(rowsWithBlackLine, height / 2, "强边缘应产生贯穿的黑色线稿")
    }

    func testDarkRegionFillsWithNonBlackColor() throws {
        // 白底 + 深色矩形：其中位色最近邻为黑，必须改判为非黑填充色（蓝）
        let width = 96
        let context = try makeContext(width: width, height: 96)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: 96))
        context.setFillColor(CGColor(red: 0.03, green: 0.03, blue: 0.10, alpha: 1))
        context.fill(CGRect(x: 24, y: 24, width: 48, height: 48))
        let source = try XCTUnwrap(context.makeImage())

        let output = try ImageProcessor.computeQuantized(source, algorithm: .none, prePass: .lineArt)
        let bytes = try pixelBytes(output)

        // 矩形内部（远离线稿）不得为黑色，且为非黑五色中的蓝
        for y in [40, 48, 56] {
            for x in [40, 48, 56] {
                let o = (y * width + x) * 4
                let isBlack = bytes[o] == 0 && bytes[o + 1] == 0 && bytes[o + 2] == 0
                XCTAssertFalse(isBlack, "填充区域不得使用黑色（x=\(x), y=\(y)）")
            }
        }
        let center = (48 * width + 48) * 4
        XCTAssertEqual(bytes[center], 0)
        XCTAssertEqual(bytes[center + 1], 0)
        XCTAssertEqual(bytes[center + 2], 255)
    }

    func testOnePixelLineSurvivesWithMinimumWidth() throws {
        let source = try imageWithOnePixelLine()
        let width = source.width
        let output = try ImageProcessor.computeQuantized(source, algorithm: .none, prePass: .lineArt)
        let bytes = try pixelBytes(output)

        // 1px 线经闭运算+膨胀后线宽 ≥2px（规格约束）
        for y in [16, 32, 48] {
            var blackCount = 0
            for x in (width / 2 - 4)...(width / 2 + 4) {
                let o = (y * width + x) * 4
                if bytes[o] == 0, bytes[o + 1] == 0, bytes[o + 2] == 0 {
                    blackCount += 1
                }
            }
            XCTAssertGreaterThanOrEqual(blackCount, 2, "行 \(y) 的线稿宽度应 ≥2px")
        }
    }
}
