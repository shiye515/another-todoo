# Design

## Context

入库目前只有"选择图片"（系统面板 → 裁剪 → 528×792 成品）。文字场景需要用户去外部工具排版截图。本变更新增"生文字图"：用 `docs/LongCang-Regular.ttf`（龙藏体，5.1 MB，OFL 许可）把用户输入的文本排版渲染成 528×792 成品图直入图片库。

**输出硬约束**（来自需求）：成品图只含文字，无任何装饰；背景纯 `背景色` 填充、文字纯 `前景色`；无抗锯齿、无半透明像素；每个像素精确落在 6 调色板色之一；竖排、列序从右向左、首列首字从右上安全区起始（右/上 ≥16px）、列满换左列、左列用尽截断；四周 ≥16px 边距不贴边不重叠；字号自动计算尽量占满。

**约束**：生成器为共享纯函数（macOS/iOS 同源）；不改动量化、入库、发送路径的既有行为；UI 面板极简（文本 + 两行色板 + 确认），不加多余装饰。

## Goals / Non-Goals

**Goals**

- 排版为纯函数（可单测，期望值见附录 A）；渲染为纯像素管线（确定性、可单测像素不变量）。
- macOS 与 iOS 均有入口与编辑面板，入库走既有 `ImageLibrary.add`。
- 生成的成品图是纯两色图——12 个量化变体对其均为恒等映射（误差恒为 0）。

**Non-Goals**

- 不做横向排版、不做字距/行距微调、不做字体选择（只龙藏体）、不做字号手动输入。
- 不做富文本（无粗体/颜色混排）；emoji 与拉丁字符按统一格处理，不保证其竖排形态美观（只保证不越界、不出格）。
- 不改裁剪、传输、设备页。

## Decisions

### 1. 统一格竖排模型（排版 = 纯函数）

- 画布 528×792，边距 16 → 安全区 496×760（`x ∈ [16, 512)`，`y ∈ [16, 776)`，y 向下）。
- 每个字符（按 Unicode 字素簇拆分）占一个 `fontSize` 见方的格子；换行符 `\n` 强制换列，自身不占格。
- 列内自上而下；**第 0 列在最右**：第 `c` 列的 `x = 528 − 16 − (c+1)·f`；第 `r` 行的 `y = 16 + r·f`。
- 列满（`row == rows`）进左列；列数用尽或行越界即**截断**（丢弃，不越界、不重叠）。换行符本身永不计入截断数。
- 新文件 `macos/Services/TextImageGenerator.swift`（iOS 工程共享；两个 `project.yml` 由 xcodegen 重新生成收录）。

### 2. 自动字号

文本按 `\n` 拆分为段（去除首尾空段后）：`rows(f) = ⌊760/f⌋`，`columns(f) = ⌊496/f⌋`。

```
f_max = 最大的 f ∈ [16, 496] 使
    rows(f) ≥ 最长段字符数  且  columns(f) ≥ 非空段数  且  rows(f)·columns(f) ≥ 内容字符数
若 f = 16 仍不满足：f = 16，按容量截断。
```

- 同时约束"每段放进一列"保证换行语义有效（否则换行符退化）。
- 无换行时只有一段：整段必须装进一列（列内从上到下，这就是"占满"的自然形态）。
- f 从 496 向下线性搜索，首个满足者胜——确定性、无二分边界问题（附录 A.1 给出期望值表）。

### 3. 渲染管线（2× 超采样 + 0.5 阈值二值化）

Core Text 无法关闭文字抗锯齿，采用超采样 + 面积阈值得到硬边：

1. 以 `S = 2` 建立灰度位图上下文（1056×1584，白底黑字）。
2. 对布局的每个字符，用共享的 `CTFont`（`fontSize·S` 号）在该字符格子（坐标 ×S）内画单字；先 `clip` 到安全区 ×S，保证 16px 边距字面成立。
3. 下采样：每个目标像素取 2×2 子像素均值 `m`（0…255，黑=0 白=255），`m ≤ 127`（覆盖率 ≥ 0.5）判为文字。
4. 输出位图逐像素填 `文字 ? 前景色 : 背景色`（精确调色板 RGB），`makeImage()` 输出 528×792。

整图只含两种颜色，无中间值；同一输入逐字节确定（同设备同 OS）。`S` 与阈值是集中常量，效果不满意只改单点。

### 4. 字体加载

bundle 资源引用仓库内 `docs/LongCang-Regular.ttf`（两个 `project.yml` 各加一条 resources；xcodegen 支持项目目录外相对路径，若生成的工程引用失败则降级为复制到 `macos/Support/`、`ios/` 各自资源目录——实现时二选一，UI/生成器代码不变）。运行时：资源 URL → `CGDataProvider` → `CGFont` → `CTFontCreateWithGraphicsFont`；加载失败抛 `TextImageError.fontUnavailable`，UI 提示。

### 5. UI（macOS 与 iOS 同构）

- 入口：图片页"添加图片"旁新增"生文字图"按钮（macOS 工具栏/头部；iOS 同位置）。
- 面板 `TextImageSheetView`：多行文本编辑器；"背景色""前景色"两行 6 色板（取自 `Palette.sixColors`，accessibility 名 黑/白/黄/红/蓝/绿）；默认背景白、前景黑；二者必须不同（相同时确认按钮禁用并提示）；实时显示自动字号与截断提示（如"内容超出画布，已按 16 号截断 N 字"）；"生成并入库"。
- 确认 → 生成 528×792 成品图 → 既有 `ImageLibrary.add(displayName:processedCGImage:configuration:)` 入库（displayName 自动 `文字图·<yyyyMMdd-HHmmss>`），后续变体生成、选中发送、重新量化全部复用既有机制。

### 6. 测试策略

- **排版**（纯函数，附录 A 期望值）：f_max 表（N=1/4/10/1457/1458…）、"你好世界"格子坐标、`你好\n世界` 右起两列、2000 字截断计数、换行符不计截断、边距（min x ≥ 16、min y ≥ 16、max ≤ 512/776）。
- **渲染**（像素不变量，不断言具体字形）：输出尺寸 528×792；全图像素 ∈ {前景, 背景} 两色；空安全区外环（16px）纯背景；含文字时至少一个前景像素；同输入两次渲染逐字节一致；空文本被 UI 禁用 + 生成器断言抛错。

## Risks / Trade-offs

- [统一格模型 vs 真实字体度量] → 龙藏体墨迹可能溢出 em 盒，相邻格偶有墨迹相触——手写体语境可接受；格内绘制不缩放，字形保持手写感。若不可接受，后续可引入逐字度量（另开变更）。
- [0.5 阈值对细笔画可能断笔] → 2× 超采样的面积阈值对手写体细横画偶有丢点；`S` 与阈值是单点常量，真机不满意只调这两处。
- [Core Text 渲染跨 OS 版本可能逐字节不同] → 确定性以"同设备同 OS"为准（与既有 `pow` 风险同口径）；测试不断言具体字形像素。
- [字体 5.1 MB 进双 target，包体积 +10 MB] → 单字体单副本入仓库，两工程引用同一文件；如需裁剪子集另开变更。
- [xcodegen 引用项目外字体路径失败] → 决策 4 已写降级路径（复制到各平台资源目录）。

## Migration Plan

纯新增入口：合入即生效，无数据迁移。回滚还原提交即可（字体资源与生成器一并移除）。

## Open Questions

（无。）

---

## 附录 A：期望值（由 `outputs/.plans/add-text-image.reference.py` 算出，日志 `…reference.log`）

### A.1 自动字号表（`rows = ⌊760/f⌋`，`columns = ⌊496/f⌋`）

| 内容字符数 N | f_max | rows | columns | capacity |
| --- | --- | --- | --- | --- |
| 1 | 496 | 1 | 1 | 1 |
| 4 | 190 | 4 | 2 | 8 |
| 10 | 165 | 4 | 3 | 12 |
| 100 | 58 | 13 | 8 | 104 |
| 1000 | 19 | 40 | 26 | 1040 |
| 1457 | 16 | 47 | 31 | 1457 |
| 1458 | 16（截断 1 字） | 47 | 31 | 1457 |
| 2000 | 16（截断 543 字） | 47 | 31 | 1457 |

（无换行、单段时 `rows ≥ N` 为主约束，故 N=4 → f=190 单列放下 4 字。）

### A.2 布局期望（"你好世界"，f = 190，无换行单列）

| 字 | 列（右起） | 行 | 格子左上 (x, y) |
| --- | --- | --- | --- |
| 你 | 0 | 0 | (322, 16) |
| 好 | 0 | 1 | (322, 206) |
| 世 | 0 | 2 | (322, 396) |
| 界 | 0 | 3 | (322, 586) |

### A.3 布局期望（"你好\n世界"，f = 248，两列）

| 字 | 列（右起） | 行 | 格子左上 (x, y) |
| --- | --- | --- | --- |
| 你 | 0 | 0 | (264, 16) |
| 好 | 0 | 1 | (264, 264) |
| 世 | 1 | 0 | (16, 16) |
| 界 | 1 | 1 | (16, 264) |

### A.4 截断期望

2000 个"字"：f = 16，容量 1457，输出 1457 字，截断 543 字。

---

## 附录 B：Swift 骨架（关键形状，实现照此）

### B.1 入口 API

```swift
/// 文字生图：龙藏体竖排（右起左行），输出 528×792 纯前景/背景两色成品图。
enum TextImageGenerator {
    struct LayoutCell: Equatable {
        let character: Character
        let x: Int          // 格子左上，画布坐标（y 向下）
        let y: Int
    }

    struct Layout: Equatable {
        let fontSize: Int
        let cells: [LayoutCell]
        let truncatedCount: Int
    }

    struct TextImageError: LocalizedError {
        case emptyText
        case fontUnavailable
        case sameColors

        var errorDescription: String? { /* 各 case 的中文提示 */ }
    }

    nonisolated static func layout(text: String) -> Layout
    nonisolated static func render(text: String, foreground: (r: UInt8, g: UInt8, b: UInt8),
                                   background: (r: UInt8, g: UInt8, b: UInt8)) throws -> CGImage
}
```

### B.2 字号搜索

```swift
    private static let canvasSize = CGSize(width: 528, height: 792)
    private static let margin: Int = 16
    private static let minFontSize = 16
    private static let supersample = 2
    private static let threshold: UInt8 = 127   // 2×2 均值 ≤ 127 判为文字（覆盖率 ≥ 0.5）

    private static func bestFontSize(for text: String) -> Int {
        let content = text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.filter { $0 != "\n" } }
        var segments = content.map(String.init)
        // 去除首尾空段后参与约束（内部空段 = 空列，保留）
        while segments.first?.isEmpty == true { segments.removeFirst() }
        while segments.last?.isEmpty == true { segments.removeLast() }
        let contentCount = segments.reduce(0) { $0 + $1.count }
        let longest = segments.map(\.count).max() ?? 1
        let count = max(segments.count, 1)
        let availableW = Int(canvasSize.width) - margin * 2
        let availableH = Int(canvasSize.height) - margin * 2
        for f in stride(from: availableW, through: minFontSize, by: -1) {
            let rows = availableH / f
            let columns = availableW / f
            if rows >= longest, columns >= count, rows * columns >= contentCount {
                return f
            }
        }
        return minFontSize
    }
```

### B.3 布局

```swift
    nonisolated static func layout(text: String) -> Layout {
        let f = bestFontSize(for: text)
        let rows = (Int(canvasSize.height) - margin * 2) / f
        let columns = (Int(canvasSize.width) - margin * 2) / f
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
                x: Int(canvasSize.width) - margin - (column + 1) * f,
                y: margin + row * f
            ))
            row += 1
            if row >= rows {
                column += 1
                row = 0
            }
        }
        return Layout(fontSize: f, cells: cells, truncatedCount: truncated)
    }
```

### B.4 渲染（阈值下采样核心）

```swift
    nonisolated static func render(text: String, foreground: (r: UInt8, g: UInt8, b: UInt8),
                                   background: (r: UInt8, g: UInt8, b: UInt8)) throws -> CGImage {
        guard !text.isEmpty else { throw TextImageError.emptyText }
        guard foreground != background else { throw TextImageError.sameColors }
        let font = try loadFont()
        let layout = layout(text: text)
        let s = supersample
        let w = Int(canvasSize.width) * s
        let h = Int(canvasSize.height) * s

        // 1) 2× 灰度 mask：白底黑字，clip 到安全区
        guard let context = CGContext(
            data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { throw TextImageError.fontUnavailable }
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: w, height: h))
        context.clip(to: CGRect(x: margin * s, y: margin * s,
                                width: w - margin * 2 * s, height: h - margin * 2 * s))
        context.setFillColor(gray: 0, alpha: 1)
        let ctFont = CTFontCreateWithGraphicsFont(font, size: CGFloat(layout.fontSize * s), nil, nil)
        for cell in layout.cells {
            drawCharacter(cell.character, at: cell.x * s, cell.y * s, size: layout.fontSize * s, font: ctFont, in: context)
        }

        // 2) 下采样 + 阈值 → 逐像素前景/背景
        let mask = context.data!.assumingMemoryBound(to: UInt8.self)
        var out = [UInt8]()
        out.reserveCapacity(Int(canvasSize.width) * Int(canvasSize.height) * 4)
        for pixelY in 0..<Int(canvasSize.height) {
            for pixelX in 0..<Int(canvasSize.width) {
                var sum = 0
                for subY in 0..<s {
                    let rowBase = (pixelY * s + subY) * w
                    for subX in 0..<s {
                        sum += Int(mask[rowBase + pixelX * s + subX])
                    }
                }
                let isInk = sum / (s * s) <= Int(threshold)
                let color = isInk ? foreground : background
                out += [color.r, color.g, color.b, 255]
            }
        }
        // 3) memcpy 进 528×792 上下文 → makeImage()（写法与 ImageProcessor 既有输出一致）
        ...
    }
```

`drawCharacter`：以 `CTLine` 绘制单字——构造 `NSAttributedString(string:, attributes: [.font: ctFont])` → `CTLineCreateWithString`，在格子内以基线对齐绘制（基线偏移 = `y + fontSize·S`，x 为格子左缘；Core Text 坐标 y 向上，context 需按 y 向上解释——实现时保持与位图内存行序约定一致：**位图第一行 = 画面最上行**，与既有 `pixelBytes` 测试辅助的约定相同）。

`loadFont`：`Bundle.main.url(forResource: "LongCang-Regular", withExtension: "ttf")` → `CGDataProvider(url:)` → `CGFont(provider)`。
