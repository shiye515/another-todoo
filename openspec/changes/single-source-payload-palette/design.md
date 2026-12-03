# Design

## Context

`encodeControllerPayload`（`ImageProcessor.swift:232-342`）自带一份 (r, g, b, 设备码) 四元组调色板（256-263 行）与一套平方距离最近色匹配（266-286 行），与量化变体的唯一 RGB 真源 `Palette.sixColors`（`QuantizationAlgorithm.swift:59-61`，注释明言"顺序即最近色平局时的优先级"）和既有匹配实现 `nearestPaletteIndex`（`ImageProcessor.swift`，私有）平行维护。测试里还有第三份副本（`ControllerPayloadTests.swift:80-83`）。色码 0/1/2/3/5/6（码 4 保留）的出处是参考工具链 `raw/.../image_to_payload.swift:46-51`。

三份副本靠人工同步；`Palette.sixColors` 一旦演进，量化变体图与 payload 编码静默各自为政。本次把 RGB 收归单一真源、匹配收归既有实现，输出字节级不变。

**约束**：不新增源文件；payload 输出必须字节级不变（既有 3 个 payload 用例含全图字节级方向 oracle 不改断言直接锁定）；不动方向校准与半字节打包；`Palette.sixColors` 本身不改。

## Goals / Non-Goals

**Goals**

- payload 调色板的 RGB 单源于 `Palette.sixColors`；设备色码单独一张小表。
- 最近色匹配复用 `nearestPaletteIndex`（`.rgb` 度量），删除自带匹配循环。
- 派生表有字面期望守卫用例（锁 RGB 源、顺序、色码、表长四类漂移）。
- 测试第三份副本消除；oracle 用例（`testSolidColorsMapToPaletteCodes`）的字面期望保持独立。

**Non-Goals**

- 不合并 288-340 行 codes→panelBitmap→calibrated→controller 三次全图扫描、不简化方向校准两段索引换算（评审建议 2 的"附带收益"）：纯性能收益对字节级敏感的协议路径，风险不对称；若要做另开变更。
- 不改 `raw/` 参考工具链脚本（只读参考真源）。
- 不动 `Palette.sixColors` 的顺序与注释（顺序同时是平局优先级与色码挂载序，见决策 4）。

## Decisions

### 1. 派生结构：`payloadDeviceCodes` + `payloadPalette`

```swift
    /// 控制器色码映射：按 Palette.sixColors 顺序给出（黑/白/黄/红/蓝/绿），
    /// 码 4 为协议保留，不映射任何调色板色（出处：参考工具链 image_to_payload.swift 同表）。
    nonisolated static let payloadDeviceCodes: [UInt8] = [0, 1, 2, 3, 5, 6]

    /// 控制器 payload 调色板：色值单源于 Palette.sixColors，色码按顺序取 payloadDeviceCodes。
    nonisolated static let payloadPalette: [(UInt8, UInt8, UInt8, UInt8)] =
        zip(Palette.sixColors, payloadDeviceCodes).map { ($0.0.r, $0.0.g, $0.0.b, $0.1) }
```

放 `ImageProcessor`（payload 编码是它的领域；同文件内 `encodeControllerPayload` 直接引用）。`encodeControllerPayload` 里原来的四元组字面量删除，改 `let palette = Self.payloadPalette`。

### 2. 匹配复用：删自带循环，走 `nearestPaletteIndex(.rgb)`

原匹配（266-286 行）逐像素对 6 项算 Float 平方距离、严格更小者胜、平局取顺序在前。替换为：

```swift
        let palette = Self.payloadPalette
        let palettePoints = palette.map {
            ColorMath.metricPoint(r: Double($0.0), g: Double($0.1), b: Double($0.2), metric: .rgb)
        }
        // ... 逐像素：
        let chosen = nearestPaletteIndex(
            r: Double(bytes[offset]), g: Double(bytes[offset + 1]), b: Double(bytes[offset + 2]),
            metric: .rgb, palettePoints: palettePoints
        )
        codes[y * cgImage.width + x] = palette[chosen].3
```

`nearestPaletteIndex` 与 `encodeControllerPayload` 同类同文件，私有可直调。**逐像素 chosen 下标等价**，论证：

1. **度量等价**：`.rgb` 的 `metricPoint` 恒等返回（r, g, b 不换算、不钳位）；`metricDistance(.rgb)` 是欧氏开方，`sqrt` 在 [0, ∞) 严格单调，平方距离的 argmin 与开方距离的 argmin 一致。
2. **数值精确**：通道差为整数（0…255），平方和 ≤ 3×255² = 195,075 < 2²⁴，在 Float32 与 Double 中均精确可表示，Float（原）与 Double（复用）比较结果无舍入差异。
3. **平局规则相同**：两处均为严格小于 + 调色板顺序遍历，首个最小者胜。
4. **成本**：每像素 6 次 `sqrt`（418,176 像素 ≈ 250 万次），毫秒级，发送前一次性编码可忽略。

### 3. 测试改动（`ControllerPayloadTests.swift`）

- **新增 `testPayloadPaletteDerivation`**：以字面期望断言 `ImageProcessor.payloadPalette` 逐项等于 `[(0,0,0,0), (255,255,255,1), (255,255,0,2), (255,0,0,3), (0,0,255,5), (0,255,0,6)]`。期望为独立字面协议真值，不与实现同源（仓库既定的确定性期望值模式）。守卫四类漂移：RGB 源变、`sixColors` 顺序变、色码表变、两表长度不一致（zip 按短者截断 → 表长不等即失败）。
- **`testMatchesReferenceOrientationPipeline`**：本地第三份调色板副本改为 `ImageProcessor.payloadPalette`（该用例测方向重排不测色码映射，色码仍由其独立 oracle 逐字节断言）。
- **`testSolidColorsMapToPaletteCodes` 不动**：字面 (色, 码) 期望是色→码映射的独立 oracle，与实现同源即失效。

### 4. 顺序耦合：显式且被锁定

派生按位置 zip——`Palette.sixColors` 的顺序从今起同时承载两义：最近色平局优先级（既有注释）与设备色码挂载序。这不是新增风险（原硬编码表同样隐式假设该顺序），而是把假设显式化并由 `testPayloadPaletteDerivation` + `testSolidColorsMapToPaletteCodes` 两个字面期望双锁。

## Risks / Trade-offs

- [两表长度不一致时 zip 静默截断] → 派生表守卫用例断言恰 6 项字面表，长度漂移即红；截断只可能"少色"不会"错码"。
- [payload 路径引入 sqrt 与 Double] → 决策 2 论证数值精确与单调等价；既有 3 个 payload 用例（含全图字节级方向 oracle）不改断言锁定。
- [静态 `payloadPalette` 与 `Palette.sixColors` 的初始化顺序] → 均为 `static let` 惰性首次访问求值，无编译期常量顺序依赖。

## Migration Plan

合入即生效，payload 字节级不变：无数据迁移、无修订号变化（发送产物不变）。

## Open Questions

（无。）
