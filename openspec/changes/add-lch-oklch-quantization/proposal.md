# Proposal

## Why

距离量化实验目前只有 Lab（ΔE76）与 Oklab 两个度量。Lab 的 a\*、b\* 是直角坐标，Oklab 同理；把它们转成极坐标（亮度 L、彩度 C、色相 H）后按"亮度 + 彩度 + 色相"加权比较，是感知上更直观的对照维度（色相差异按彩度加权，且天然避免 ±180° 的回绕问题）。补上 **CIELCh** 与 **Oklch** 两个度量后，四种色彩度量的在屏对照才完整，且实现成本很低（`ColorMath` 已有 Lab/Oklab 转换，只差极坐标与度量距离函数）。

## What Changes

- **新增量化选项**：`ColorMetric` 新增 `lch`（CIELCh，D65）与 `oklch` 两个度量；度量距离对 LCh 家族采用"亮度差 + 彩度差 + 色相差（按彩度加权、`sin(Δh/2)` 形式保证回绕安全）"的欧氏式距离；rgb / oklab / lab76 三个既有度量的最近色选择数学上不变（平方距离比较换成等价的开方比较，单调性一致）。
- **新增 2 个纯距离量化变体**：`lch-nearest`（LCh 距离量化）与 `oklch-nearest`（Oklch 距离量化），均为无抖动（`algorithm: .none`）+ 对应度量，与 `lab-nearest` / `oklab-nearest` 同属对照实验；**注册表位置紧跟标准量化之后**（plain → lch → oklch → lab → oklab → 其余变体）。
- **测试**：LCh/Oklch 坐标向量、五种度量下的最近色表、色相感知距离的判别用例（深青色 (0,119,68) 在 LCh 度量下最近色为黑而非红——朴素的"原始 H 欧氏距离"会误判为红）。
- **文档**：README 变体清单、设计稿 `ALGORITHMS` 数组、`docs/ai-image-quantization-prompts.md` 同步。

不改动：量化主循环结构（度量仍只影响选色，误差仍在工作空间扩散）、UI 布局、存储与发送逻辑、既有变体的输出。

## Capabilities

### New Capabilities

（无。新行为落在已有 `image-quantization` 能力内。）

### Modified Capabilities

- `image-quantization`：「最近色的色彩度量可选」扩为 RGB / Oklab / CIELAB / **CIELCh** / **Oklch** 五种度量，其中 LCh 家族的距离定义为色相感知形式；无抖动变体（Lab/LCh/Oklab/Oklch 距离量化）均属于该需求的覆盖范围。
- `image-library`：「量化图持久化与重新量化」的已实现变体清单从 10 个扩为 12 个，并写明四个距离量化变体紧跟标准量化的注册表顺序。

## Impact

- **修改的代码**（不新增文件）：
  - `macos/Services/QuantizationAlgorithm.swift`：`ColorMetric` 新增 2 个 case；`ColorMath.metricPoint` 新增 2 个分支；新增 `ColorMath.metricDistance(metric:p:q:)`；`nearestPaletteIndex` 改用该函数。
  - `macos/Models/QuantizedVariant.swift`：注册表在 plain 之后插入 2 个变体。
  - `macos/Tests/QuantizationAlgorithmTests.swift`：向量表、最近色表、判别用例。
  - `macos/Tests/QuantizedVariantTests.swift`：变体数 10 → 12、新 id 清单。
- **文档**：`README.md`、`docs/image-page-ui-design.html`、`docs/ai-image-quantization-prompts.md`。
- **不受影响**：既有 8 个变体的输出与 id/文件名、传输/裁剪/设备页、`manifest.json` 格式。
- **双端**：iOS 共享同一批源文件，自动获得。
