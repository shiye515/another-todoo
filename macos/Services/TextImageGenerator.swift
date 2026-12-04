import CoreGraphics
import CoreText
import Foundation

/// 8bit RGB 颜色（Codable；Swift 元组不满足 Codable，故用结构体承载）。
struct RGB: Codable, Equatable, Sendable {
    var r: UInt8
    var g: UInt8
    var b: UInt8
}

/// 文字图来源：持久化在条目目录 sidecar（`text-source.json`）中的可再编辑输入，
/// 二次编辑据此回填面板并重新生成。
struct TextImageSource: Equatable, Codable, Sendable {
    /// 背景两态：纯色（调色板色）或图片库条目的 528×792 成品图；
    /// `.own` 为照片条目加字模式（底图是该条目自身的原始成品图快照）。
    enum Background: Equatable, Sendable {
        case color(RGB)
        case entry(id: UUID)
        case own
    }

    var text: String
    var foreground: RGB
    var background: Background
    /// 恒为手动字号；nil 仅为旧 sidecar（自动缩号时代）的解码兼容，回填时取默认值。
    var fontSize: Int?
}

extension TextImageSource.Background: Codable {
    private enum CodingKeys: String, CodingKey {
        case type, color, entryID
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(String.self, forKey: .type) {
        case "color":
            self = .color(try container.decode(RGB.self, forKey: .color))
        case "entry":
            self = .entry(id: try container.decode(UUID.self, forKey: .entryID))
        case "own":
            self = .own
        case let other:
            throw DecodingError.dataCorruptedError(
                forKey: .type, in: container, debugDescription: "未知背景类型：\(other)"
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .color(let color):
            try container.encode("color", forKey: .type)
            try container.encode(color, forKey: .color)
        case .entry(let id):
            try container.encode("entry", forKey: .type)
            try container.encode(id, forKey: .entryID)
        case .own:
            try container.encode("own", forKey: .type)
        }
    }
}

/// 文字生图：龙藏体竖排（列内自上而下、列序从右向左），
/// 输出 528×792 成品图：文字为前景色，非文字区为背景（纯色或库条目底图），
/// 全部像素均为调色板色（无抗锯齿、无中间色）。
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
    /// 安全边距：右 16px、上 16px；左 0、下 0（贴边，剩余 ≥ 半格时显示半字、由画布边缘裁剪；
    /// 渲染后墨迹上界贴上边距，顶部留白精确 16px）。
    private static let marginX = 16
    private static let marginY = 16
    private static let supersample = 2
    /// 2×2 子像素均值 ≤ 127 判为文字（覆盖率 ≥ 0.5）。
    private static let inkThreshold = 127

    // MARK: - 字号刻度

    /// 面板字号刻度（双端面板共用）：滑动条 20…500、步长 20、默认 100。
    /// 排版/渲染本身不依赖刻度，任意正整数字号均可直接调用。
    enum FontSizeScale {
        static let minimum = 20
        static let maximum = 500
        static let step = 20
        static let `default` = 100

        /// 任意字号吸附到刻度：夹到范围内后取最近的步长倍数（恰好居中时向上取）。
        static func snapped(_ value: Int) -> Int {
            let clamped = min(maximum, max(minimum, value))
            return minimum + ((clamped - minimum + step / 2) / step) * step
        }

        /// sidecar 字号回填：旧 sidecar（nil）取默认值；非刻度字号吸附到刻度，
        /// 使标签、滑块与预览一致。
        static func backfilled(_ stored: Int?) -> Int {
            snapped(stored ?? `default`)
        }
    }

    // MARK: - 排版

    /// 竖排统一格排版：每行独占一列（列内自上而下、列序从右向左），换行符强制
    /// 换列（不计截断）。字号由调用方手动指定（无自动缩号）；容量按整格计、
    /// 剩余 ≥ 半格显示半字（边缘裁剪）；超出容量的字符不显示（不续列、不提示）。
    static func layout(text: String, fontSize: Int) -> Layout {
        let fontSize = max(1, fontSize)
        // 容量按整格计，剩余空间 ≥ 半格时多显示一格（半字，由画布边缘裁剪）。
        let availableWidth = canvasWidth - marginX
        let availableHeight = canvasHeight - marginY
        let rows = availableHeight / fontSize + (availableHeight % fontSize >= fontSize / 2 ? 1 : 0)
        let columns = availableWidth / fontSize + (availableWidth % fontSize >= fontSize / 2 ? 1 : 0)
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
    /// → 逐像素前景/背景映射。输出 528×792。
    /// 背景两态：`.color` 用 `backgroundColor` 填充（现状行为）；`.entry` 先绘制
    /// `backgroundEntryImage`（恒为 528×792 量化成品，1:1），非文字区逐像素取底图；
    /// 底图缺失（条目已删）时回退 `backgroundColor` 纯色。文字像素恒为前景色。
    static func render(
        text: String,
        fontSize: Int,
        foreground: RGB,
        background: TextImageSource.Background = .color(RGB(r: 255, g: 255, b: 255)),
        backgroundEntryImage: CGImage? = nil,
        backgroundColor: RGB = RGB(r: 255, g: 255, b: 255)
    ) throws -> CGImage {
        guard !text.isEmpty else { throw TextImageError.emptyText }
        if case .color(let color) = background {
            guard foreground != color else { throw TextImageError.sameColors }
        }
        let layout = layout(text: text, fontSize: fontSize)
        guard !layout.cells.isEmpty else { throw TextImageError.emptyText }
        let font = try loadFont()

        // 图片背景：底图绘制进同尺寸 RGB 上下文后逐字节取用（行序 = 画面自上而下，
        // 与下方 mask 缓冲约定一致）；缺失回退纯色。
        var backgroundPixels: [UInt8]?
        if case .entry = background, let backgroundEntryImage {
            guard let backgroundContext = CGContext(
                data: nil,
                width: canvasWidth,
                height: canvasHeight,
                bitsPerComponent: 8,
                bytesPerRow: canvasWidth * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ), let backgroundBuffer = backgroundContext.data else {
                throw TextImageError.fontUnavailable
            }
            backgroundContext.draw(
                backgroundEntryImage,
                in: CGRect(x: 0, y: 0, width: canvasWidth, height: canvasHeight)
            )
            backgroundPixels = Array(UnsafeBufferPointer(
                start: backgroundBuffer.assumingMemoryBound(to: UInt8.self),
                count: canvasWidth * canvasHeight * 4
            ))
        }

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

        let ctFont = CTFontCreateWithGraphicsFont(font, CGFloat(layout.fontSize * s), nil, nil)

        // 第一遍：按排版位置绘制（裁剪到安全区），探测可见墨迹上界。
        clearMask(maskContext)
        drawCells(layout.cells, fontSize: layout.fontSize, font: ctFont, shift: 0, in: maskContext)
        let mask = maskContext.data!.assumingMemoryBound(to: UInt8.self)
        let topInkPixelRow = topInkRow(in: mask)

        // 第二遍：整块上移，使可见墨迹上界恰落在上边距处（顶部留白精确 marginY = 16px）。
        // 平移必须在绘制阶段完成：若先裁剪再平移缓冲区，超出画布的笔画已被丢弃，
        // 上移后截断线会停在画布中途、下方留出空白带。重绘后的字符仍经安全区裁剪，
        // 半格字符只被画布边缘裁剪。
        let shiftRows = topInkPixelRow - marginY
        if shiftRows > 0, topInkPixelRow < canvasHeight {
            clearMask(maskContext)
            drawCells(layout.cells, fontSize: layout.fontSize, font: ctFont, shift: shiftRows, in: maskContext)
        }

        // 下采样 + 阈值 → 逐像素前景/背景（图片背景下非文字区取底图对应像素）。
        var output = [UInt8]()
        output.reserveCapacity(canvasWidth * canvasHeight * 4)
        for pixelY in 0..<canvasHeight {
            for pixelX in 0..<canvasWidth {
                var sum = 0
                for subY in 0..<s {
                    let rowBase = (pixelY * s + subY) * maskWidth
                    for subX in 0..<s {
                        sum += Int(mask[rowBase + pixelX * s + subX])
                    }
                }
                let isInk = sum / (s * s) <= inkThreshold
                let color: RGB
                if isInk {
                    color = foreground
                } else if let backgroundPixels {
                    let offset = (pixelY * canvasWidth + pixelX) * 4
                    color = RGB(
                        r: backgroundPixels[offset],
                        g: backgroundPixels[offset + 1],
                        b: backgroundPixels[offset + 2]
                    )
                } else {
                    color = backgroundColor
                }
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

    /// 仅背景的成品图（编辑既有条目且文字为空时"仅保存配置"）：
    /// 纯色填满；带底图（.entry / .own）时 1:1 绘制底图。输出 528×792。
    static func backgroundOnly(
        background: TextImageSource.Background,
        backgroundEntryImage: CGImage?,
        backgroundColor: RGB
    ) throws -> CGImage {
        guard let context = CGContext(
            data: nil,
            width: canvasWidth,
            height: canvasHeight,
            bitsPerComponent: 8,
            bytesPerRow: canvasWidth * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw TextImageError.fontUnavailable
        }
        context.setFillColor(
            red: CGFloat(backgroundColor.r) / 255,
            green: CGFloat(backgroundColor.g) / 255,
            blue: CGFloat(backgroundColor.b) / 255,
            alpha: 1
        )
        context.fill(CGRect(x: 0, y: 0, width: canvasWidth, height: canvasHeight))
        if let backgroundEntryImage {
            context.draw(
                backgroundEntryImage,
                in: CGRect(x: 0, y: 0, width: canvasWidth, height: canvasHeight)
            )
        }
        guard let result = context.makeImage() else {
            throw TextImageError.fontUnavailable
        }
        return result
    }

    // MARK: - Mask

    /// mask 整幅置白（须在无裁剪状态下调用；安全区裁剪由 `drawCells` 自行 save/restore）。
    private static func clearMask(_ context: CGContext) {
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: context.width, height: context.height))
    }

    /// 把全部格子绘制进 mask：白底之上以黑绘制文字，裁剪到安全区内。
    /// 注意 CGContext 原点在左下：CG x ∈ [0, W - marginX]、y ∈ [0, H - marginY]
    /// 即显示坐标的上 marginY / 右 marginX，左、下贴边。
    /// `shift` 为整块向上平移的显示像素行数（0 = 排版原位）。
    private static func drawCells(
        _ cells: [LayoutCell],
        fontSize: Int,
        font: CTFont,
        shift: Int,
        in context: CGContext
    ) {
        let s = supersample
        context.saveGState()
        context.clip(to: CGRect(
            x: 0,
            y: 0,
            width: (canvasWidth - marginX) * s,
            height: (canvasHeight - marginY) * s
        ))
        context.setFillColor(gray: 0, alpha: 1)
        for cell in cells {
            drawCharacter(
                cell.character,
                cellX: cell.x * s,
                cellY: (cell.y - shift) * s,
                cellSize: fontSize * s,
                font: font,
                in: context
            )
        }
        context.restoreGState()
    }

    /// 可见墨迹上界（显示像素行）：按与输出相同的 2×2 均值阈值逐像素行探测，
    /// 返回首个跨阈值的像素行（子像素级上界经下采样稀释会有数像素误差）；
    /// 无墨迹时返回 `canvasHeight`。
    private static func topInkRow(in mask: UnsafeMutablePointer<UInt8>) -> Int {
        let s = supersample
        let maskWidth = canvasWidth * s
        for pixelY in 0..<canvasHeight {
            for pixelX in 0..<canvasWidth {
                var sum = 0
                for subY in 0..<s {
                    let rowBase = (pixelY * s + subY) * maskWidth
                    for subX in 0..<s {
                        sum += Int(mask[rowBase + pixelX * s + subX])
                    }
                }
                if sum / (s * s) <= inkThreshold {
                    return pixelY
                }
            }
        }
        return canvasHeight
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
