# Proposal

## Why

App 里的量化预览图用纯调色板色（sRGB 纯黄/绿/红/蓝）渲染，而六色 e-paper 硬件的实际显示色与 sRGB 纯色存在明显色差（电子纸显色由墨水粒子决定，非屏幕发光）。结果是"预览看着满意、发到设备效果不同"，用户失去预览的意义。目标：**量化逻辑与发送产物完全不变**，只让预览图在屏上显示硬件近似色——黑白恒等不动，黄/绿/红/蓝按标定表矫正。

关键架构约束（已核实代码）：`ImageLibrary.image(for:file:)` 同时服务**显示**（详情网格、库缩略图）与 **payload 输入**（`makeControllerPayload` 对像素做最近调色板匹配）。矫正若写入持久化量化图或该 accessor，会污染发送字节流。因此矫正必须在**纯显示路径**上，持久化 PNG 与 payload 字节级不变。

## What Changes

- **校准表**：`Palette.displayColors`（与 `sixColors` 同序的 6 项显示色表）：黑/白恒等；黄/绿/红/蓝为标定值（**实拍标定已完成**：田字格四色测试卡发到设备后拍照取样、白参照线性光归一，实测值见 design 附录 A）。
- **显示层矫正**：新增 `ImageProcessor.applyDisplayColorCorrection(_:)`（纯函数：精确命中调色板色 → 映射到显示色，其余像素原样通过）；`ImageLibrary` 新增 `previewImage(for:file:)` 显示专用 accessor（矫正 + 独立缓存），`image(for:file:)` 保持原样服务 payload 路径。
- **切换显示点**（共 4 处，macOS + iOS）：详情网格的变体预览图块、库列表条目缩略图（macOS `ImageView` / iOS `ImageLibraryView` + 两端 `ImageDetailView`）改用 `previewImage`。
- **不矫正**：成品图（原照片，非调色板图）、持久化量化 PNG、payload 编码、量化主循环、全部注册表变体输出。
- **规格**：`image-library` 新增需求「预览图颜色显示校正」（预览显示硬件近似色、黑白恒等、持久化与发送不受影响）。
- **测试**：矫正函数的映射契约测试（6 色表逐项、黑白恒等、非调色板像素透传、payload 路径字节不变回归）；校准表守卫（长度 6、黑白恒等约束）。

## Capabilities

### New Capabilities

（无。）

### Modified Capabilities

- `image-library`：新增需求「预览图颜色显示校正」——量化变体预览（详情网格与库缩略图）SHALL 显示硬件近似色：黑白恒等，黄/绿/红/蓝按标定表映射；持久化量化图与发送 payload SHALL 不受显示校正影响。

## Impact

- `macos/Services/QuantizationAlgorithm.swift`：`Palette.displayColors` 校准表。
- `macos/Services/ImageProcessor.swift`：`applyDisplayColorCorrection(_:)` 纯函数。
- `macos/Services/ImageLibrary.swift`：`previewImage(for:file:)` + 独立显示缓存。
- `macos/Views/ImageDetailView.swift`、`macos/Views/ImageView.swift`、`ios/Views/ImageDetailView.swift`、`ios/Views/ImageLibraryView.swift`：显示点切到 `previewImage`。
- `macos/Tests/`：新增矫正契约测试。
- 不改：量化/注册表/持久化/payload/传输；`image(for:file:)` 的 payload 用途不变。
- **标定**：实拍照片 `IMG_3014.HEIC` 已到，四色实测值已提取并记录于 design 附录 A（黄 (255,255,97)、红 (192,51,35)、蓝 (46,87,196)、绿 (117,138,127)）；后续如需重标定，改一处常量即可。
