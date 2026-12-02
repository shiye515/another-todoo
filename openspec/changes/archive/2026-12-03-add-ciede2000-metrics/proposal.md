# Proposal

## Why

`add-lch-oklch-quantization` 把四种色彩度量的在屏对照补齐了，但 LCh 家族用的距离只是色相差的最简形式（`2·√(C1·C2)·sin(ΔH/2)`，即 CIE94/CIEDE2000 色相差的最简版本）。把这一项换成完整的 **CIEDE2000**（CIE 推荐的色差公式），是"距离度量对照"实验里最自然的下一步：同一批调色板、同一批输入，只把距离函数换掉，就能在屏上看出"最简色相差"与"完整色差公式"的差别。且 `ColorMath` 已有 Lab/Oklab 转换，只差一个 ΔE00 函数。

## What Changes

- **新增量化选项**：`ColorMetric` 新增 `lch2000`（CIEDE2000 施于 CIELAB L\*a\*b\*）与 `oklch2000` 两个度量；`ColorMath.metricDistance` 对这两者调用新增的 `ciede2000(_:_:)`（Sharma/Wu/Dalal 2005，参数因子 k_L=k_C=k_H=1，D65 参考条件）。
- **oklch2000 是非标准用法，只作对照**：CIEDE2000 只对 CIELAB 有标准定义；把它套到 Oklab 的 (L, a, b) 上（oklch2000）没有标准依据——k_L/k_C/k_H 修正项是按 L\*a\*b\* 感知数据拟合的，且 Oklch 的 L 跨 0…1，而 S_L 明度项围绕 L\*≈50 设计。该度量只作实验对照，不设为默认值，文档与摘要里明确标注非标准。
- **域有效性限制（设计即承认，不是缺陷）**：CIEDE2000 只对小色差（约 < 5 ΔE，大色差研究建议 ≤ 9.1）有效。本面板六色调色板相距极远（ΔE00 实测 10…100），在该区间公式会给出违背感知的结果——中灰 `(128,128,128)` 在 `lch2000` 下最近色是**红**（ΔE00 到红 31.20，小于到白 33.24）；深青 `(0,119,68)` 判黑。因此两个新度量只作对照实验变体提供。
- **移除 lch / oklch 两个简式度量及其变体**：CIEDE2000 是 LCh 家族距离的完整形式，保留简式度量只会在屏上多出两个对照项而无所参照。`lch-nearest` / `oklch-nearest` 从注册表下线，其残留量化图按既有下线清理机制在启动加载后自动删除；`ColorMetric` 删除 `.lch` / `.oklch`，`metricPoint` 删除两个极坐标分支。
- **新增 2 个纯距离量化变体**：`lch2000-nearest`（CIEDE2000 距离量化）与 `oklch2000-nearest`（Oklch 上的 CIEDE2000），均为无抖动（`algorithm: .none`）+ 对应度量；**注册表位置紧跟标准量化**（plain → lch2000 → oklch2000 → lab → oklab → 其余变体）。
- **测试**：新增度量下的最近色表扩为五列、CIEDE2000 距离的确定期望值、色相差回绕判别用例；变体数 12 → 12（净数不变：+2 新增、−2 下线）。
- **文档**：README 变体清单、设计稿 `ALGORITHMS` 数组、`docs/ai-image-quantization-prompts.md` 同步。

不改动：量化主循环结构（度量仍只影响选色，误差仍在工作空间扩散）、UI 布局、存储与发送逻辑、`metricPoint` 的 Lab/Oklab/rgb 分支、`lab-nearest` / `oklab-nearest` 等既有变体的输出。

## Capabilities

### New Capabilities

（无。新行为落在已有 `image-quantization` 能力内。）

### Modified Capabilities

- `image-quantization`：「最近色的色彩度量可选」改为 RGB / Oklab / CIELAB / **CIELCh + CIEDE2000** / **Oklch + CIEDE2000** 五种度量（移除简式 CIELCh 与 Oklch），两个 CIEDE2000 度量明确标注为只在屏对照、受色差域有效性限制、oklch 版本非标准。
- `image-library`：「量化图持久化与重新量化」的已实现变体清单仍为 12 个（+2 个 CIEDE2000、−2 个简式 LCh/Oklch），并写明四个距离量化变体紧跟标准量化的注册表顺序。

## Impact

- **修改的代码**（不新增文件）：
  - `macos/Services/QuantizationAlgorithm.swift`：`ColorMetric` 新增 `lch2000` / `oklch2000`、删除 `lch` / `oklch`；`ColorMath` 新增 `ciede2000(_:_:)`；`metricDistance` 新增一个 CIEDE2000 分支、删除简式色相分支；`metricPoint` 删除两个极坐标分支。
  - `macos/Models/QuantizedVariant.swift`：注册表在 plain 之后插 `lch2000-nearest`、`oklch2000-nearest`；删除 `lch-nearest`、`oklch-nearest`。
  - `macos/Tests/QuantizationAlgorithmTests.swift`：最近色表改为 5 列（含两个 CIEDE2000）、新增距离与回绕判别用例、向量表去掉 LCh/Oklch 列。
  - `macos/Tests/QuantizedVariantTests.swift`：`newIDs` 加两个 CIEDE2000 id、移除两个简式 id，总数仍为 12。
- **文档**：`README.md`、`docs/image-page-ui-design.html`、`docs/ai-image-quantization-prompts.md`。
- **参考实现与期望值**：`outputs/.plans/add-ciede2000-metrics.reference.py`（已按 Sharma/Wu/Dalal 2005 官方 34 对测试数据验证，最大误差 0.000049；度量点按设计决策 1 喂直角坐标）。
- **下线变体清理**：`lch-nearest` / `oklch-nearest` 的残留量化图按既有下线清理机制在启动加载后自动删除。
- **不受影响**：其余变体（含 `lab-nearest` / `oklab-nearest` / `plain`）的输出与 id/文件名、传输/裁剪/设备页、`manifest.json` 格式。
- **双端**：iOS 共享同一批源文件，自动获得。
- **性能**：ΔE00 每对约 20 次三角/幂运算，O(W×H×6)；大图入库耗时会有可测上升（真机走查时记录）。