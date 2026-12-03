# Proposal

## Why

TodooCard 是留言卡：最常见的输入不是照片而是**一段话**。目前唯一的入库路径是"选择图片"，用户想发一段文字必须先去别的工具排好版再截图，链路长且无法控制输出为纯调色板色。利用 `docs/LongCang-Regular.ttf`（龙藏手写体，OFL 许可）生成竖排文字成品图，可以让"打一段话 → 选背景/前景色 → 入库 → 选中发送"一步到位；生成的图像本身就是纯调色板两色，所有 12 个量化变体对它都是恒等映射，预览即所得、发送即所得。

## What Changes

- **新增"生文字图"入口**：图片页在"添加图片"之外新增入口（macOS 按钮 + iOS 入口），打开文字编辑面板：多行文本输入（支持换行）、背景色与前景色各自从 6 调色板色中选择（默认白底黑字，二者必须不同）。
- **竖排排版引擎**（纯函数）：统一格模型——每个字符占一个 `字号` 见方格子；列内自上而下、**列序从右向左**；换行符强制换列；单列占满进入左列；左列用尽即截断；画布四周 ≥16px 安全边距；字号自动取能容纳全部内容（含换行分段约束）的最大值，无法容纳时按 16 号截断。
- **渲染管线**：龙藏体按 Core Text 以 2× 超采样渲染文字覆盖 mask，逐目标像素按 4 子像素均值以 0.5 阈值二值化，映射为前景/背景两色 → 528×792 成品图；mask 裁剪到安全区，保证边距字面成立；全图仅含两种调色板色（无抗锯齿、无半透明、无中间色）。
- **入库即走既有流水线**：生成的成品图经 `ImageLibrary.add` 入库，12 个量化变体自动生成（对该图均为恒等映射）。
- **字体资源**：`docs/LongCang-Regular.ttf` 以 bundle 资源进入 macOS / iOS 两个 target，运行时从 bundle 加载 `CTFont`。
- **文档**：README 功能清单与测试用例数同步。

## Capabilities

### New Capabilities

- `text-image`：文字生图能力——入口与编辑（文本/背景/前景选择）、竖排排版规则（右起左行、换行换列、截断、安全边距、自动字号）、渲染像素约束（仅两种调色板色、无抗锯齿/半透明、确定性、成品 528×792）。

### Modified Capabilities

（无。入库沿用 `image-library` 既有需求，不改变其行为。）

## Impact

- **新增代码**：`macos/Services/TextImageGenerator.swift`（共享：排版 + 渲染纯函数，iOS 自动获得）；两个 Xcode 工程由 xcodegen 重新生成并加入字体资源与新源文件。
- **修改代码**：`macos/Views/ImageView.swift` 或 `ContentView`（入口按钮）、`macos/Views/TextImageSheetView.swift`（新面板）；`ios/Views/ImageLibraryView.swift`（入口）、`ios/Views/TextImageSheetView.swift`（新面板）。
- **测试**：新增 `TextImageLayoutTests`（布局纯函数：右起左行、换行、截断、边距、字号表）与 `TextImageRenderTests`（像素约束：全图 ∈ {前景, 背景}、确定性、安全边距、空文本守卫）。
- **字体**：`docs/LongCang-Regular.ttf`（5.1 MB，OFL）进两个 target 的 bundle resources。
- **不受影响**：量化算法、既有图片入库路径、传输与设备页。
