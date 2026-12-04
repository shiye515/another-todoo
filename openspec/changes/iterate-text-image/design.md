# Design

## Context

生文字图（`add-text-image`，已归档）已交付：龙藏体竖排、右起左行、字号自动缩小（本次迭代移除，改为纯手动）、2× 超采样 + 0.5 阈值二值化、全图仅前景/背景两种精确调色板色。本次迭代补的体验能力：二次编辑、实时预览、手动字号、照片加字；文字图背景收敛为纯色（迭代中曾引入图片底图背景，按用户决定下线，渲染管线的底图能力保留给照片加字）。

**约束**：不新增文件（`TextImageSource` 放进现有 `TextImageGenerator.swift`）；不改 `manifest.json` 格式（来源走条目目录 sidecar）；成品像素纯度约束不破（仅两种精确调色板色，或背景图为量化成品时其像素亦为调色板色）；既有入库/量化/发送路径行为不变；UI 双端同构。

## Goals / Non-Goals

**Goals**

- 文字图条目可二次编辑：回填文本/颜色/字号/背景，确认后重生成并重算变体。
- 编辑面板实时预览真实输出（防抖 250ms）。
- 字号由刻度滑动条手动设定（20…500，步长 20，默认 100），移除自动缩号；超出列高/列数的字符不显示（能显示多少显示多少）。
- 文字图背景为纯色（六色调色板）；照片条目加字以自身原始成品图为底图（不支持更换背景）。

**Non-Goals**

- 不做字体选择、横向排版、富文本。
- 不做自动换列（维持"每行独占一列、溢出截断"语义）。
- 不改量化算法与发送流程。
- 不做多文字图合并。

## Decisions

### 1. 来源持久化：条目目录 sidecar `text-source.json`

`manifest.json` 格式是项目契约（不改），来源信息放条目目录下 sidecar：

```json
{
  "text": "第一行\n第二行",
  "foreground": {"r": 0, "g": 0, "b": 0},
  "background": {"type": "color", "color": {"r": 255, "g": 255, "b": 255}},
  "fontSize": 200
}
```

`background` 为枚举（Codable 单一枚举带关联值）——文字图 UI 仅提供 `.color`；`.entry` 为照片加字渲染的内部表示与旧 sidecar 兼容，`.own` 为照片加字持久化态：
- `.color(RGB)`：纯色背景（RGB ∈ 调色板色），编码 `{"type": "color", "color": {...}}`。
- `.entry(id: UUID)`：图片库某条目的 528×792 成品图作为底图，编码 `{"type": "entry", "entryID": "..."}`。

`fontSize` 恒写数值（手动字号）；`Int?` 仅为旧 sidecar（自动缩号时代写 `null`）的解码兼容，回填时取默认 100。

模型（放 `TextImageGenerator.swift`，iOS 共享）：

```swift
struct TextImageSource: Equatable, Codable {
    enum Background: Equatable, Sendable {
        case color(RGB)
        case entry(id: UUID)
        case own
    }
    var text: String
    var foreground: RGB
    var background: Background
    var fontSize: Int?
}
```

注意：Swift 元组不满足 `Codable`，`foreground` 实现为 `struct RGB: Codable { var r, g, b: UInt8 }`（`TextImageSource` 与 `render` 参数同步改用 `RGB`）；`Background` 以 `type` / `color` / `entryID` 键手写编解码。

`ImageLibrary` 新增：
- `func textSource(for entry: LibraryImage) -> TextImageSource?`：读 `<entryDir>/text-source.json`，损坏/缺失返回 nil（带一次性日志）。
- `func saveTextSource(_ source: TextImageSource, for entry: LibraryImage)`：原子写入。
- `func hasTextSource(_ entry: LibraryImage) -> Bool`。

### 2. 二次编辑：详情操作栏「编辑文字」→ 同一面板回填 → 重生成

- 判定：全部条目显示入口；`hasTextSource(entry)` 为 true 走来源回填，否则进入照片加字模式（底图为自身成品图，背景不可更换）。
- 入口：详情区底部操作栏「编辑文字」按钮对全部条目显示；文字图条目回填全部字段（背景为纯色色板，可更换背景色），照片条目进入加字模式（无背景设置）。
- 确认：重新 `render` → 新成品图写入 `processed.png`（覆盖）→ `saveTextSource` 更新 sidecar → `requantizeAll(entry)` 重算全部变体（既有 API，进度/并发防护复用）。displayName 不变。
- 照片条目加字：首次确认时 `replaceProcessed` 先把当时成品图快照为条目目录 `text-base.png`（`Background.own` 持久化），再次编辑恒以快照为底图渲染——原始无字底图不丢，文字不叠加；快照在孤儿变体清理中豁免。
- 文字图仅标准量化：生成/缺失自愈/重算按条目类型过滤（`isTextImage`，背景为纯色的文字来源条目），启动归一化（`normalizeTextImageVariants`）清理其余变体图并把选中归一到标准量化；照片加字（`.own`）按照片处理保留全部变体。
- 空文字仅保存配置（编辑模式）：`backgroundOnly(background:backgroundEntryImage:backgroundColor:)` 输出仅背景成品（照片恢复快照底图 / 纯色整幅填充），sidecar 照常持久化（text 为空）并重算变体；新建模式保持空文本守卫。
- 背景引用的条目被删除：二次编辑打开时 `background` 解析失败（`library.entries` 无该 id）→ 面板回退为纯色白底并提示"背景图已删除，已回退纯色背景"；生成亦用回退值（渲染函数同样兜底）。被引用条目后续被量化等不影响——引用的是其成品图。

### 3. 实时预览：防抖 250ms 渲染真实输出

面板内嵌预览区（缩放至宽 ~240pt，最近邻插值呈现像素颗粒——与量化预览卡一致）。输入/选色/字号变化后防抖 250ms 调用与"生成并入库"完全相同的渲染函数（同参数、同管线），预览像素即最终成品像素（缩放显示不改变像素值）。渲染在 Task 中执行，新结果到达时丢弃未完成的旧渲染（以代次计数守卫）。

### 4. 字号手动设定（移除自动缩号）与垂直靠上对齐

- 自动缩号（`bestFontSize`）整体移除：`layout(text:fontSize:)` / `render(text:fontSize:…)` 的字号为必填参数（下限钳制 1）；面板字号行为刻度滑动条（20…500、步长 20、默认 100）。刻度集中定义在共享的 `TextImageGenerator.FontSizeScale`（`minimum` / `maximum` / `step` / `default`），双端面板只引用——排版/渲染不依赖刻度，任意正整数字号可直接调用；编辑旧条目回填的非刻度字号经 `FontSizeScale.backfilled` 夹到范围内并吸附到最近刻度（恰好居中向上取），使标签、滑块与预览一致。
- 超容量静默显示：每行独占一列，行内超列高/行数超列数的字符不显示（能显示多少显示多少），无续列、无截断提示；面板实时显示实际显示字数。
- 截断语义：超容量部分静默不显示（`truncatedCount` 内部保留供测试），面板只显示实际显示字数。
- 持久化：`fontSize` 恒写数值；`Int?` 保留为旧 sidecar（自动时代 null）的解码兼容，回填时经 `FontSizeScale.backfilled` 取默认 100，并把非刻度值夹到范围内、吸附到最近刻度。
- 对齐：渲染墨迹平移从"上下居中"改为"上界贴上边距"——上界按与输出相同的 2×2 阈值逐像素行探测（子像素级上界经下采样稀释有数像素误差）。平移以**两遍绘制**实现：第一遍按排版位置绘制并量测可见墨迹上界；第二遍把全部格子整体上移 `topInkPixelRow - marginY` 行后**重新绘制**，再经安全区裁剪。不可对已裁剪的 mask 缓冲区直接平移——超出画布的笔画在裁剪时已丢弃，上移后截断线会停在画布中途、下方留出空白带（"兴尽悲来" 204px 的回归）。边距为上/右 16px、下/左 0（贴边，容量整格 + 剩余 ≥ 半格显示半字，f=1 时单列物理容量 776 字）；半格字符只可能被画布边缘裁剪；列水平靠右不变。

### 5. 底图合成（服务照片加字；文字图仅纯色）

`render` 的背景参数为枚举（与 `TextImageSource.Background` 对应）。文字图 UI 只产生 `.color`；底图分支供照片加字（`.own` 解析为 `text-base.png` 快照）与旧 sidecar 兜底使用。渲染差异仅在成品位图初始化：

- 纯色：整幅填背景色（现状）。
- 图片背景：先绘制底图（`context.draw(bgImage, in: 全幅)`——底图恒为 528×792 量化成品，1:1 无缩放），再叠加文字 mask。

文字 mask 的阈值/安全区裁剪逻辑不变；墨迹垂直平移为靠上对齐（决策 4，两遍绘制：量测后带偏移重绘），量测按纯背景 mask——底图模式下背景本身非白，"靠上"语义仅指文字块位置。前景色仍须为调色板色（文字像素 = 前景色，精确调色板色）；底图像素已是调色板色（量化成品）→ 像素纯度约束保持。

背景图获取：编辑面板内由 `ImageLibrary` 读取被选条目的成品图（`image(for:file:)`）；被删条目回退纯色白底（决策 2），预览同步反映。

### 6. 测试策略

- **sidecar**：写入 → 读取往返相等；损坏 JSON → nil + 无崩溃；`fontSize` nil/数值两态；`.entry` 背景往返。
- **合成**：构造已知底图（左半白右半黑，量化前）+ 前景红 + 文字 → 断言输出像素 ∈ {白, 黑, 红} 且文字区域含红、无文字区域与底图逐像素一致。
- **缺失回退**：`background = .entry(不存在的 id)` → 输出等于白底结果。
- **排版**（`TextImageLayoutTests`，纯几何）：单列自上而下、换行换列、半格容量（剩余 ≥ 半格多显示一格）、超列高仅显示列容量、换行符不计截断、每格可见 ≥ 半格且右界不越安全边距；字号刻度（范围/步长/默认值、回填吸附、最小刻度下的单列容量）。
- **渲染**（`TextImageRenderTests`，像素级硬约束，不断言具体字形）：仅两种调色板色、上/右边距纯背景、墨迹上界恰在第 16 行、确定性输出；半格字符仅由画布边缘裁剪——“兴尽悲来”在刻度值 200 与反馈取值 204 下的末字与单独渲染的完整字形逐像素一致（否则其末行墨迹必须落在画布最后一行，不得在画布中途截断、下方留空白带）。
- **UI（预览/入口/选择器）**：手动验证（双端构建 + 走查），不做 UI 自动化测试。

## Risks / Trade-offs

- [实时预览的渲染耗时（f 极小时 mask 1056×1584 + 全图像素遍历）] → 防抖 250ms + Task 异步；实测单次渲染 < 100ms，可接受；卡顿再降预览分辨率。
- [sidecar 与成品图的一致性] → 两者同在一次"生成/编辑确认"中先后写入；崩溃窗口极小，且 sidecar 仅服务二次编辑，损坏时回退纯色白底可再编辑，不丢图。
- [背景条目删除产生悬垂引用] → 渲染与编辑双双兜底回退纯色（决策 2），不阻塞主流程。
- [手动字号截断] → 面板实时显示截断字数（既有能力），用户可自行平衡字号与完整性。
- [底图非纯色调色板色（理论：直接改文件）] → 底图只来自库内条目（量化产物），约束由入库路径保证；渲染不做二次校验（成本高且无必要）。

## Migration Plan

纯增量：旧文字图条目无 sidecar → 无「编辑文字」入口（行为同现状）；新生成的文字图带 sidecar。回滚还原提交即可。

## Open Questions

（无。）

---

## 附录 A：Swift 骨架（关键形状）

### A.1 `TextImageSource` 与渲染签名

```swift
struct RGB: Codable, Equatable {
    var r: UInt8
    var g: UInt8
    var b: UInt8
}

struct TextImageSource: Equatable, Codable {
    enum Background: Equatable, Codable {
        case color(RGB)
        case entry(id: UUID)
        /// 照片加字：底图为该条目自身的原始成品图快照（text-base.png）。
        case own
    }
    var text: String
    var foreground: RGB
    var background: Background
    /// 恒为手动字号；nil 仅为旧 sidecar（自动缩号时代）兼容。
    var fontSize: Int?
}

nonisolated static func render(
    text: String,
    fontSize: Int,
    foreground: RGB,
    background: TextImageSource.Background,
    backgroundEntryImage: CGImage?,   // background == .entry(id) 且条目存在时由调用方解析传入
    backgroundColor: RGB              // 背景回退纯色（默认白）
) throws -> CGImage
```

`layout(text:fontSize:)` 的字号为必填参数（下限钳制 1），`bestFontSize` 自动缩号移除。

### A.2 sidecar 读写（`ImageLibrary`）

```swift
    private func textSourceURL(for entry: LibraryImage) -> URL {
        entryDirectory(for: entry).appendingPathComponent("text-source.json")
    }

    func textSource(for entry: LibraryImage) -> TextImageSource? {
        guard let data = try? Data(contentsOf: textSourceURL(for: entry)) else { return nil }
        return try? JSONDecoder().decode(TextImageSource.self, from: data)
    }

    func saveTextSource(_ source: TextImageSource, for entry: LibraryImage) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(source) {
            try? data.write(to: textSourceURL(for: entry), options: .atomic)
        }
    }

    func hasTextSource(_ entry: LibraryImage) -> Bool {
        FileManager.default.fileExists(atPath: textSourceURL(for: entry).path)
    }
```

### A.3 重生成（编辑确认路径）

```swift
    // TextImageSheetView 编辑模式确认后（库方法）：
    func replaceProcessed(_ image: CGImage, textSource: TextImageSource, for entry: LibraryImage) async throws {
        try writePNG(image, to: processedURL(for: entry))
        saveTextSource(textSource, for: entry)
        try await requantizeAll(entry)
    }
```

---

## 附录 B：Swift 骨架（关键形状，实现照此）

### B.1 模型（`TextImageGenerator.swift`）

```swift
struct RGB: Codable, Equatable {
    var r: UInt8
    var g: UInt8
    var b: UInt8
}

struct TextImageSource: Equatable, Codable {
    enum Background: Equatable, Codable {
        case color(RGB)
        case entry(id: UUID)
        /// 照片加字：底图为该条目自身的原始成品图快照（text-base.png）。
        case own
    }

    var text: String
    var foreground: RGB
    var background: Background
    /// 恒为手动字号；nil 仅为旧 sidecar（自动缩号时代）兼容。
    var fontSize: Int?
}
```

现有 `render` 的前景/背景参数由元组改为 `RGB` / `TextImageSource.Background`（调用方同步）。

### B.2 排版注入手动字号

```swift
    static func layout(text: String, fontSize: Int) -> Layout {
        let fontSize = max(1, fontSize)
        // 其余（rows/columns/循环/截断）与现状一致
    }
```

### B.3 渲染签名与背景合成

```swift
    nonisolated static func render(
        text: String,
        fontSize: Int,
        foreground: RGB,
        background: TextImageSource.Background,
        backgroundEntryImage: CGImage?,   // .entry(id) 且条目存在时由调用方解析传入；缺失传 nil
        backgroundColor: RGB              // 纯色背景色，或 .entry 缺失时的回退色
    ) throws -> CGImage {
```

下采样循环的输出颜色按背景两态取值：

```swift
        // .color：backgroundRGBA 为常量 backgroundColor.0/.1/.2（现状逻辑）
        // .entry：backgroundRGBA 逐像素取自底图对应像素（底图恒为 528×792 量化成品，1:1 读取）
        let color = isInk ? foregroundRGBA : backgroundRGBA
        output += [color.r, color.g, color.b, 255]
```

底图模式在绘制循环前读取底图 RGB 字节（`backgroundEntryImage` 画入同尺寸上下文后逐像素取用）；文字像素 = 前景 RGB（精确调色板色），非文字像素 = 底图像素（量化调色板色）——像素纯度约束保持。

### B.4 sidecar 读写（`ImageLibrary`）

```swift
    private func textSourceURL(for entry: LibraryImage) -> URL {
        entryDirectory(for: entry).appendingPathComponent("text-source.json")
    }

    func textSource(for entry: LibraryImage) -> TextImageSource? {
        guard let data = try? Data(contentsOf: textSourceURL(for: entry)) else { return nil }
        return try? JSONDecoder().decode(TextImageSource.self, from: data)
    }

    func saveTextSource(_ source: TextImageSource, for entry: LibraryImage) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(source) {
            try? data.write(to: textSourceURL(for: entry), options: .atomic)
        }
    }

    func hasTextSource(_ entry: LibraryImage) -> Bool {
        FileManager.default.fileExists(atPath: textSourceURL(for: entry).path)
    }
```

### B.5 编辑确认（`ImageLibrary`）

```swift
    /// 二次编辑确认：覆盖成品图、更新来源 sidecar、重算全部量化变体。
    func replaceProcessed(_ image: CGImage, textSource: TextImageSource,
                          for entry: LibraryImage) async throws {
        try writePNG(image, to: processedURL(for: entry))
        saveTextSource(textSource, for: entry)
        try await requantizeAll(entry)
    }
```

### B.6 面板结构（`TextImageSheetView` 编辑模式）

```swift
    // 预览：.task(id: 输入指纹) { try? await Task.sleep(.ms 250); previewImage = render(...) }
    // 背景段：纯色 6 色板（照片加字模式隐藏背景设置）
    // 字号行：Slider(20...500，步长 20，默认 100，无自动档)
    // 编辑模式：回填 text/foreground/background/fontSize；确认调 replaceProcessed
    // 新建模式：确认调 add + saveTextSource
```

### B.7 详情编辑入口（双端详情操作栏）

```swift
        // 对全部条目显示：文字图条目回填来源，照片条目进入加字模式
        Button("编辑文字") { /* 打开编辑模式面板 */ }
```
