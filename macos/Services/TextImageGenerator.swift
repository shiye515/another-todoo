import CoreGraphics
import CoreText
import Foundation

/// 文字生图：龙藏体竖排（列内自上而下、列序从右向左），
/// 输出 528×792 仅含前景/背景两种调色板色的成品图（无抗锯齿、无中间色）。
enum TextImageGenerator {
    struct LayoutCell: Equatable {
        let character: Character
        /// 格子左上角，画布坐标（y 向下）。
        let x: Int
        let y: Int
    }

    struct Layout: Equatable {
        let fontSize: Int
        let cells: [LayoutCell]
        let truncatedCount: Int
    }

    enum TextImageError: LocalizedError {
        case emptyText
        case fontUnavailable
        case sameColors

        var errorDescription: String? {
            switch self {
            case .emptyText:
                return "请输入文字"
            case .fontUnavailable:
                return "无法加载龙藏体字体（LongCang-Regular.ttf）"
            case .sameColors:
                return "背景色与前景色必须不同"
            }
        }
    }

    private static let canvasWidth = 528
    private static let canvasHeight = 792
    /// 水平安全边距 16px；垂直 4px（渲染后按墨迹上下界居中，实际上下留白对称且 ≥ 4px）。
    private static let marginX = 16
    private static let marginY = 4
    private static let minFontSize = 1
    private static let supersample = 2
    /// 2×2 子像素均值 ≤ 127 判为文字（覆盖率 ≥ 0.5）。
    private static let inkThreshold = 127

    // MARK: - 自动字号

    /// 取"每行都能完整放进自己的列"的最大字号（最长行 ≤ 行数、行数 ≤ 列数），
    /// 放不下就一路缩小字号直到完整显示；单行超过 784 字（f = 1 时单列的物理容量）
    /// 这类无法完整显示的极端内容，按 1px 下限截断溢出。
    private static func bestFontSize(for text: String) -> Int {
        var segments = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        while segments.first?.isEmpty == true { segments.removeFirst() }
        while segments.last?.isEmpty == true { segments.removeLast() }
        guard !segments.isEmpty else { return minFontSize }
        let longest = segments.map(\.count).max() ?? 1
        let count = segments.count
        let availableWidth = canvasWidth - marginX * 2
        let availableHeight = canvasHeight - marginY * 2
        for fontSize in stride(from: availableWidth, through: minFontSize, by: -1) {
            if availableHeight / fontSize >= longest, availableWidth / fontSize >= count {
                return fontSize
            }
        }
        return minFontSize
    }

    // MARK: - 排版

    /// 竖排统一格排版：列内自上而下、列序从右向左，换行符强制换列（不计截断），
    /// 溢出画布的内容截断。
    /// 竖排统一格排版：每行文字独占一列（列内自上而下、列序从右向左），换行符强制
    /// 换列（不计截断）；字号已按内容自动缩小，仅单行超过物理容量（784 字）时截断溢出。
    static func layout(text: String) -> Layout {
        let fontSize = bestFontSize(for: text)
        let rows = (canvasHeight - marginY * 2) / fontSize
        let columns = (canvasWidth - marginX * 2) / fontSize
        var cells: [LayoutCell] = []
        var column = 0
        var row = 0
        var truncated = 0
        for ch in text {
            if ch == "\n" {
                if column + 1 < columns { column += 1 }
                row = 0
                continue
            }
            guard column < columns, row < rows else {
                truncated += 1
                continue
            }
            cells.append(LayoutCell(
                character: ch,
                x: canvasWidth - marginX - (column + 1) * fontSize,
                y: marginY + row * fontSize
            ))
            row += 1
        }
        return Layout(fontSize: fontSize, cells: cells, truncatedCount: truncated)
    }

    // MARK: - 渲染

    /// 龙藏体竖排渲染：2× 超采样灰度 mask（安全区裁剪）→ 2×2 均值 0.5 阈值二值化
    /// → 逐像素前景/背景映射。输出 528×792，仅含两种精确调色板色。
    static func render(
        text: String,
        foreground: (r: UInt8, g: UInt8, b: UInt8),
        background: (r: UInt8, g: UInt8, b: UInt8)
    ) throws -> CGImage {
        guard !text.isEmpty else { throw TextImageError.emptyText }
        guard foreground != background else { throw TextImageError.sameColors }
        let layout = layout(text: text)
        guard !layout.cells.isEmpty else { throw TextImageError.emptyText }
        let font = try loadFont()

        let s = supersample
        let maskWidth = canvasWidth * s
        let maskHeight = canvasHeight * s
        guard let maskContext = CGContext(
            data: nil,
            width: maskWidth,
            height: maskHeight,
            bitsPerComponent: 8,
            bytesPerRow: maskWidth,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else {
            throw TextImageError.fontUnavailable
        }

        // 白底黑字，裁剪到安全区：墨迹保证不进入 16px 边距。
        maskContext.setFillColor(gray: 1, alpha: 1)
        maskContext.fill(CGRect(x: 0, y: 0, width: maskWidth, height: maskHeight))
        maskContext.clip(to: CGRect(
            x: marginX * s,
            y: marginY * s,
            width: maskWidth - marginX * 2 * s,
            height: maskHeight - marginY * 2 * s
        ))

        let ctFont = CTFontCreateWithGraphicsFont(font, CGFloat(layout.fontSize * s), nil, nil)
        maskContext.setFillColor(gray: 0, alpha: 1)
        for cell in layout.cells {
            drawCharacter(cell.character, cellX: cell.x * s, cellY: cell.y * s,
                          cellSize: layout.fontSize * s, font: ctFont, in: maskContext)
        }

        // 墨迹上下界（mask 行序 = 画面自上而下）：行内任一子像素非白即含墨。
        let mask = maskContext.data!.assumingMemoryBound(to: UInt8.self)
        var inkTopRow = maskHeight
        var inkBottomRow = -1
        for row in 0..<maskHeight {
            let rowBase = row * maskWidth
            var hasInk = false
            for x in 0..<maskWidth where mask[rowBase + x] < 255 {
                hasInk = true
                break
            }
            if hasInk {
                if inkTopRow == maskHeight { inkTopRow = row }
                inkBottomRow = row
            }
        }
        // 整块垂直平移：墨迹在上下 marginY 边距内居中，消除字体基线造成的
        // 上下留白不对称（墨迹高度 ≤ 安全区高度，平移后上下留白必然对称）。
        let inkTopPixel = inkTopRow / s
        let inkBottomPixel = inkBottomRow / s
        let inkHeight = inkBottomPixel - inkTopPixel + 1
        let slack = (canvasHeight - marginY * 2) - inkHeight
        let verticalOffset = marginY + slack / 2 - inkTopPixel

        // 下采样 + 阈值 → 逐像素前景/背景。
        var output = [UInt8]()
        output.reserveCapacity(canvasWidth * canvasHeight * 4)
        for pixelY in 0..<canvasHeight {
            let sourceY = pixelY - verticalOffset
            let inBounds = sourceY >= 0 && sourceY < canvasHeight
            for pixelX in 0..<canvasWidth {
                var isInk = false
                if inBounds {
                    var sum = 0
                    for subY in 0..<s {
                        let rowBase = (sourceY * s + subY) * maskWidth
                        for subX in 0..<s {
                            sum += Int(mask[rowBase + pixelX * s + subX])
                        }
                    }
                    isInk = sum / (s * s) <= inkThreshold
                }
                let color = isInk ? foreground : background
                output += [color.r, color.g, color.b, 255]
            }
        }

        guard let outputContext = CGContext(
            data: nil,
            width: canvasWidth,
            height: canvasHeight,
            bitsPerComponent: 8,
            bytesPerRow: canvasWidth * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), let outputBuffer = outputContext.data else {
            throw TextImageError.fontUnavailable
        }
        memcpy(outputBuffer, output, output.count)
        guard let result = outputContext.makeImage() else {
            throw TextImageError.fontUnavailable
        }
        return result
    }

    // MARK: - 字体

    private static func loadFont() throws -> CGFont {
        guard let url = Bundle.main.url(forResource: "LongCang-Regular", withExtension: "ttf"),
              let provider = CGDataProvider(url: url as CFURL),
              let font = CGFont(provider) else {
            throw TextImageError.fontUnavailable
        }
        return font
    }

    /// 在格子内绘制单字：基线落在格子底缘（墨迹向上生长，允许手写体越出 em 盒，
    /// 已由安全区裁剪兜底不越画布）。
    private static func drawCharacter(
        _ character: Character,
        cellX: Int,
        cellY: Int,
        cellSize: Int,
        font: CTFont,
        in context: CGContext
    ) {
        let attributed = NSAttributedString(string: String(character), attributes: [.font: font])
        let line = CTLineCreateWithAttributedString(attributed)
        context.textMatrix = CGAffineTransform.identity
        context.textPosition = CGPoint(
            x: CGFloat(cellX),
            y: CGFloat(canvasHeight * supersample - cellY - cellSize)
        )
        CTLineDraw(line, context)
    }
}
