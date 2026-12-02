# Proposal

## Why

调研报告（`docs/image-discretization-algorithms.md` §12.2）发现：现有 `ostromoukhov` 变体查可变系数表时，用的是**量化误差**的亮度而不是**当前像素**的亮度。按代码原样复现的检查显示，约一半像素因此落到同一行系数，"按亮度自适应"实际没有生效。同时，调研给出的几项有证据支持、可以在设备上确定性完成的改进（蛇形扫描、温和的色调映射、精确色保护、原生支持任意调色板的有序抖动、更多误差扩散核），以及调研建议在真机屏上做的对照实验（最近色的色彩度量、线性光扩散），目前都没有实现入口。

## What Changes

- **修复**：Ostromoukhov 的系数索引改为按当前像素亮度（钳位到 0…255 后四舍五入）查表，并补上锁定该行为的单元测试。
- **BREAKING（输出行为变更，不是接口变更）**：`floyd`、`atkinson` 默认改为蛇形扫描，`ostromoukhov` 的输出因修复而变化。三个变体的 id 与文件名保持不变；库中这三个变体的旧量化图在升级后的首次启动时自动删除并按新算法重算，成品图与选中状态不受影响。`plain` 与 `lineart` 两个变体的输出保持字节级不变。
- **重构**：误差扩散核改为数据表加统一的扫描循环；量化工作缓冲统一使用 `Double`；**不新增源文件**（两个 Xcode 工程直接共享 `macos/Services`、`macos/Models` 下的源文件）。
- **新增误差扩散核**：Jarvis–Judice–Ninke、Stucki、Burkes、Sierra、Sierra Two-Row、Sierra Lite。其中前四个进入变体注册表，后两个只进算法枚举与测试。
- **新增有序抖动**：Yliluoma 算法 1（8×8 Bayer 阈值矩阵，按颜色对求混合比例）。
- **新增量化选项**：最近色的色彩度量（RGB / Oklab / CIELAB ΔE76）、线性光误差扩散、色调映射前置（S 曲线 g = 1.25 加彩度 ×1.30）、精确色保护。选项是变体的纯数据属性，默认值即现有行为。
- **注册表新增 10 个变体**：`jjn`、`stucki`、`burkes`、`sierra`、`yliluoma`、`tonemap-floyd`、`lab-floyd`、`oklab-floyd`、`linear-floyd`、`preserve-floyd`。卡片、持久化、缺失补建、选中与发送都由注册表驱动，自动获得。
- **文档**：README 算法清单、设计稿 `docs/image-page-ui-design.html` 的 ALGORITHMS 数组、`docs/ai-image-quantization-prompts.md` 的变体列表同步。

## Capabilities

### New Capabilities

（无。新行为都落在已有的 `image-quantization` 能力内——它的 Purpose 已写明"后续算法在此能力内扩展"。）

### Modified Capabilities

- `image-quantization`：「量化管线分层」的字节级回归范围收窄为标准量化与线稿填充；新增需求——Ostromoukhov 系数索引按当前像素亮度、误差扩散核集合与蛇形扫描、Yliluoma 有序抖动、最近色的色彩度量、线性光误差扩散、色调映射前置、精确色保护。
- `image-library`：「量化图持久化与重新量化」的已实现变体清单扩充；新增"算法修订后旧量化图自动重算"的行为。

## Impact

- **修改的代码**（均不新增文件）：
  - `macos/Services/QuantizationAlgorithm.swift`：算法枚举新增 7 个 case；误差扩散核数据表；量化选项类型；色彩数学（sRGB ↔ 线性光 ↔ XYZ ↔ CIELAB、sRGB ↔ Oklab）；Yliluoma 的阈值矩阵与选色计划。
  - `macos/Services/ImageProcessor.swift`：`computeQuantized` 增加 `options` 参数；统一的扫描循环；色调映射前置。
  - `macos/Models/QuantizedVariant.swift`：变体增加 `options` 与 `revision` 两个带默认值的属性；注册表追加 10 个变体。
  - `macos/Services/ImageLibrary.swift`：`computeVariant` 透传 `options`；按修订号使旧量化图失效。
- **测试**：`macos/Tests/QuantizationAlgorithmTests.swift`、`QuantizedVariantTests.swift`、`ImageLibraryTests.swift`。所有新增测试的期望值都已由参考实现算好，写在 `design.md` 的附录里。
- **文档**：`README.md`、`docs/image-page-ui-design.html`、`docs/ai-image-quantization-prompts.md`。
- **不受影响**：传输流程、裁剪流程、设备页、详情区布局、`manifest.json` 的格式、存量变体的 id 与文件名、`plain` 与 `lineart` 的输出。
- **双端**：iOS 工程直接引用同一批源文件，自动获得新算法与新变体。
