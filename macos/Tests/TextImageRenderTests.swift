import CoreGraphics
import XCTest

@testable import TodooCardMacApp

/// 文字生图渲染测试：锁定像素级硬约束——全图仅前景/背景两种精确调色板色、
/// 安全区外纯背景、确定性输出。不断言具体字形（跨 OS 版本可能不同）。
final class TextImageRenderTests: XCTestCase {

    private let foreground = RGB(r: 0, g: 0, b: 0)       // 黑
    private let background = RGB(r: 255, g: 255, b: 255) // 白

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
            text: "你好", fontSize: 100, foreground: foreground, background: .color(background)
        )
        XCTAssertEqual(image.width, 528)
        XCTAssertEqual(image.height, 792)
    }

    func testOutputContainsOnlyTwoColors() throws {
        let bytes = try pixelBytes(try TextImageGenerator.render(
            text: "你好", fontSize: 100, foreground: foreground, background: .color(background)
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

    func testTopAndRightMarginsArePureBackground() throws {
        let bytes = try pixelBytes(try TextImageGenerator.render(
            text: "你好", fontSize: 100, foreground: foreground, background: .color(background)
        ))
        let width = 528
        let height = 792
        // 上/右 16px 边距纯背景；下/左贴边，半格字符可被边缘裁剪。
        let marginX = 16
        let marginY = 16
        for y in 0..<height {
            for x in 0..<width {
                let inMargin = y < marginY || x >= width - marginX
                guard inMargin else { continue }
                let offset = (y * width + x) * 4
                XCTAssertEqual(bytes[offset], 255, "边距像素 (\(x), \(y)) R")
                XCTAssertEqual(bytes[offset + 1], 255, "边距像素 (\(x), \(y)) G")
                XCTAssertEqual(bytes[offset + 2], 255, "边距像素 (\(x), \(y)) B")
            }
        }
    }

    /// 垂直靠上对齐：顶部留白精确 16px——第 0–15 行纯背景，第 16 行起墨。
    func testInkIsTopAligned() throws {
        let bytes = try pixelBytes(try TextImageGenerator.render(
            text: "你好", fontSize: 100, foreground: foreground, background: .color(background)
        ))
        func rowHasInk(_ y: Int) -> Bool {
            for x in 0..<528 {
                let offset = (y * 528 + x) * 4
                if !(bytes[offset] == 255 && bytes[offset + 1] == 255 && bytes[offset + 2] == 255) {
                    return true
                }
            }
            return false
        }
        for y in 0..<16 {
            XCTAssertFalse(rowHasInk(y), "顶部留白第 \(y) 行应为背景")
        }
        XCTAssertTrue(rowHasInk(16), "可见墨迹上界应恰位于上边距处（顶部留白精确 16px）")
    }

    /// 半格字符只由画布边缘裁剪：贴顶平移发生在绘制阶段（而非对已裁剪的 mask 平移），
    /// 上移后不得在画布中途截断、下方留空白带。锁定截图场景：“兴尽悲来”——
    /// 列高 776px 容 3 整格 + ≥ 半格，“来”占第 4 格（格子越出画布底边），贴顶平移后
    /// 其墨迹完整落在画布内。字号 200 为面板刻度值（须完整显示）；204 为用户反馈时的
    /// 取值（断言一般不变量：末字要么与单独渲染的完整字形逐像素一致，要么其末行墨迹
    /// 落在画布最后一行——仅被画布边缘裁剪）。
    func testHalfCellCharacterIsCutOnlyByCanvasEdge() throws {
        let onScale = try lastCharacterComparison("来", in: "兴尽悲来", fontSize: 200)
        XCTAssertTrue(onScale.matchesReference, "字号 200：末字应完整显示（末行墨迹 \(onScale.lastRow)）")

        let reported = try lastCharacterComparison("来", in: "兴尽悲来", fontSize: 204)
        XCTAssertTrue(
            reported.matchesReference || reported.lastRow == 792 - 1,
            "字号 204：半格字符在画布中途被截断（末行墨迹 \(reported.lastRow)），下方留有空白带"
        )
    }

    /// 合成图末字与单独渲染的同一字（完整字形参照，墨迹上界贴上边距 16px）按底边对齐比较。
    /// 返回（是否逐像素一致, 合成图末行墨迹的行号）。
    private func lastCharacterComparison(
        _ character: String,
        in text: String,
        fontSize: Int
    ) throws -> (matchesReference: Bool, lastRow: Int) {
        let reference = try pixelBytes(try TextImageGenerator.render(
            text: character, fontSize: fontSize, foreground: foreground, background: .color(background)
        ))
        let bytes = try pixelBytes(try TextImageGenerator.render(
            text: text, fontSize: fontSize, foreground: foreground, background: .color(background)
        ))

        let width = 528
        let height = 792
        func isInk(_ bytes: [UInt8], x: Int, y: Int) -> Bool {
            let offset = (y * width + x) * 4
            return !(bytes[offset] == 255 && bytes[offset + 1] == 255 && bytes[offset + 2] == 255)
        }
        func rowHasInk(_ bytes: [UInt8], y: Int) -> Bool {
            (0..<width).contains { isInk(bytes, x: $0, y: y) }
        }

        // 合成图末行墨迹。
        var lastInkRow: Int?
        for y in stride(from: height - 1, through: 0, by: -1) where rowHasInk(bytes, y: y) {
            lastInkRow = y
            break
        }
        let lastRow = try XCTUnwrap(lastInkRow, "合成图应含文字墨迹")

        // 参照字形包围盒。
        var referenceX0 = width
        var referenceX1 = -1
        var referenceY1 = -1
        for y in 0..<height {
            for x in 0..<width where isInk(reference, x: x, y: y) {
                referenceX0 = min(referenceX0, x)
                referenceX1 = max(referenceX1, x)
                referenceY1 = max(referenceY1, y)
            }
        }
        guard referenceX1 >= referenceX0 else {
            throw XCTSkip("参照字形无墨迹（字体缺失）")
        }
        let referenceHeight = referenceY1 - 16 + 1

        // 末字按底边对齐参照：逐像素一致即完整显示。
        let compositeTop = lastRow - referenceHeight + 1
        let matchesReference = compositeTop >= 0 && (0..<referenceHeight).allSatisfy { y in
            (referenceX0...referenceX1).allSatisfy { x in
                isInk(bytes, x: x, y: compositeTop + y) == isInk(reference, x: x, y: 16 + y)
            }
        }
        return (matchesReference, lastRow)
    }

    /// 空文字"仅保存配置"：backgroundOnly 输出纯背景（纯色整幅填充）。
    func testBackgroundOnlyProducesPlainColor() throws {
        let bytes = try pixelBytes(try TextImageGenerator.backgroundOnly(
            background: .color(background),
            backgroundEntryImage: nil,
            backgroundColor: background
        ))
        XCTAssertTrue(bytes.allSatisfy { $0 == 255 }, "纯色背景应为整幅白色（含 alpha 255）")
    }

    /// backgroundOnly 带底图：输出与底图逐像素一致（1:1 绘制）。
    func testBackgroundOnlyDrawsEntryImage() throws {
        let width = 528
        let height = 792
        let context = try XCTUnwrap(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(gray: 0, alpha: 1)
        context.fill(CGRect(x: CGFloat(width / 2), y: 0, width: CGFloat(width / 2), height: CGFloat(height)))
        let entryImage = try XCTUnwrap(context.makeImage())

        let bytes = try pixelBytes(try TextImageGenerator.backgroundOnly(
            background: .entry(id: UUID()),
            backgroundEntryImage: entryImage,
            backgroundColor: background
        ))
        for index in 0..<(bytes.count / 4) {
            let x = index % width
            let expected: UInt8 = x < width / 2 ? 255 : 0
            XCTAssertEqual(bytes[index * 4], expected, "像素 \(x),\(index / width) 与底图不一致")
        }
    }

    func testRenderIsDeterministic() throws {
        let first = try pixelBytes(try TextImageGenerator.render(
            text: "你好\n世界", fontSize: 100, foreground: foreground, background: .color(background)
        ))
        let second = try pixelBytes(try TextImageGenerator.render(
            text: "你好\n世界", fontSize: 100, foreground: foreground, background: .color(background)
        ))
        XCTAssertEqual(first, second, "同输入两次渲染应逐字节一致")
    }

    func testEmptyTextThrows() {
        XCTAssertThrowsError(try TextImageGenerator.render(
            text: "", fontSize: 100, foreground: foreground, background: .color(background)
        )) { error in
            XCTAssertEqual(error as? TextImageGenerator.TextImageError, .emptyText)
        }
    }

    func testSameColorsThrows() {
        XCTAssertThrowsError(try TextImageGenerator.render(
            text: "你好", fontSize: 100, foreground: foreground, background: .color(foreground)
        )) { error in
            XCTAssertEqual(error as? TextImageGenerator.TextImageError, .sameColors)
        }
    }

    /// 已知底图（左半白右半黑，均为调色板色）+ 前景红：
    /// 输出仅含白/黑/红；非文字区与底图逐像素一致，文字像素恒为红。
    func testEntryBackgroundComposite() throws {
        let width = 528
        let height = 792
        let backgroundContext = try XCTUnwrap(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        backgroundContext.setFillColor(gray: 1, alpha: 1)
        backgroundContext.fill(CGRect(x: 0, y: 0, width: width, height: height))
        backgroundContext.setFillColor(gray: 0, alpha: 1)
        backgroundContext.fill(CGRect(x: CGFloat(width / 2), y: 0, width: CGFloat(width / 2), height: CGFloat(height)))
        let entryImage = try XCTUnwrap(backgroundContext.makeImage())

        let red = RGB(r: 255, g: 0, b: 0)
        let output = try pixelBytes(try TextImageGenerator.render(
            text: "你",
            fontSize: 100,
            foreground: red,
            background: .entry(id: UUID()),
            backgroundEntryImage: entryImage,
            backgroundColor: RGB(r: 255, g: 255, b: 255)
        ))

        let white = (r: UInt8(255), g: UInt8(255), b: UInt8(255))
        let black = (r: UInt8(0), g: UInt8(0), b: UInt8(0))
        let redTuple = (r: UInt8(255), g: UInt8(0), b: UInt8(0))
        var redCount = 0
        for index in 0..<(output.count / 4) {
            let offset = index * 4
            let pixel = (r: output[offset], g: output[offset + 1], b: output[offset + 2])
            XCTAssertTrue(
                pixel == white || pixel == black || pixel == redTuple,
                "像素 \(index % width),\(index / width) 出现调色板外颜色 \(pixel)"
            )
            let x = index % width
            let y = index / width
            let expectedBackground = x < width / 2 ? white : black
            if pixel != expectedBackground {
                XCTAssertTrue(pixel == redTuple, "非文字区像素 \(x),\(y) 与底图不一致（应为前景红）")
                redCount += 1
            }
        }
        XCTAssertGreaterThan(redCount, 0, "文字笔画应以前景色覆盖底图")
    }

    /// 底图缺失（条目已删）时回退纯色：输出与纯色白底逐字节一致。
    func testMissingEntryBackgroundFallsBackToColor() throws {
        let plain = try pixelBytes(try TextImageGenerator.render(
            text: "你好", fontSize: 100, foreground: foreground, background: .color(background)
        ))
        let fallback = try pixelBytes(try TextImageGenerator.render(
            text: "你好",
            fontSize: 100,
            foreground: foreground,
            background: .entry(id: UUID()),
            backgroundEntryImage: nil,
            backgroundColor: background
        ))
        XCTAssertEqual(plain, fallback, "底图缺失应回退为纯色背景")
    }
}
