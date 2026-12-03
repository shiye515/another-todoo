# Proposal

## Why

`ImageProcessor.encodeControllerPayload` 硬编码了一份带设备色码的第二份六色调色板（`ImageProcessor.swift:256-263`），并自带一套平方距离最近色匹配（266-286 行）；`ControllerPayloadTests.swift:80-83` 里还有第三份副本。而调色板的唯一 RGB 真源 `Palette.sixColors`（`QuantizationAlgorithm.swift:59-61`）与最近色匹配的既有实现（`nearestPaletteIndex` + `ColorMath.metricDistance(.rgb)`）就在同一文件里。

三份副本今天逐项一致（黑/白/黄/红/蓝/绿，色码 0/1/2/3/5/6，码 4 协议保留——出处为参考工具链 `image_to_payload.swift:46-51`），全靠人工同步。谁改了 `Palette.sixColors`（如调色板演进），量化变体图与 payload 编码器不会编译报错，只会**静默**各自为政——量化预览显示新色、设备固件帧仍是旧色映射。这类静默漂移正是本项目用参考实现 + 确定期望值防范的 bug 类型（先例：方向校准缺水平翻转导致设备画面镜像）。

## What Changes

- **调色板单源化**：payload 编码器不再硬编码 RGB；新增 `ImageProcessor.payloadDeviceCodes: [UInt8]`（色码映射小表，按 `Palette.sixColors` 顺序给出，码 4 为协议保留）与 `ImageProcessor.payloadPalette`（`zip(Palette.sixColors, payloadDeviceCodes)` 派生，RGB 不重复）。
- **匹配复用**：`encodeControllerPayload` 的最近色匹配改用既有 `nearestPaletteIndex`（`.rgb` 度量），删除自带的平方距离循环（等价性论证见 design.md）。
- **测试副本清理**：`testMatchesReferenceOrientationPipeline` 的第三份调色板副本改用 `ImageProcessor.payloadPalette`（该用例测方向不测色码映射）；`testSolidColorsMapToPaletteCodes` 的独立字面期望**保留不动**（它是色→码映射的 oracle，不得与实现同源）。
- **新守卫用例**：`testPayloadPaletteDerivation` 以字面期望断言派生表逐项等于协议真值表（锁 RGB 源、顺序、色码、表长四类漂移）。
- **输出零变化**：payload 字节级不变，由既有 3 个 payload 用例（含全图字节级方向 oracle）+ 全量 57 用例锁定。

## Capabilities

### New Capabilities

（无。）

### Modified Capabilities

（无——纯内部重构：输出字节级不变，无规格级行为变化，故 `skip_specs: true`。）

## Impact

- `macos/Services/ImageProcessor.swift`：`encodeControllerPayload` 内的调色板字面量与匹配循环；新增 `payloadDeviceCodes` / `payloadPalette` 静态成员。
- `macos/Tests/ControllerPayloadTests.swift`：新增派生表守卫用例；`testMatchesReferenceOrientationPipeline` 改用派生表。
- 不新增文件；不改 `Palette.sixColors` 本身、量化变体路径、方向校准与半字节打包逻辑；iOS 共享源文件自动获得。
- 备注：上一变更（`optimize-quantization-hot-loop`，已归档）的实现与归档移动尚未提交；本变更改同一文件的不同函数，apply 前建议先提交上一变更，避免两变更的 diff 混在同一次提交里。
