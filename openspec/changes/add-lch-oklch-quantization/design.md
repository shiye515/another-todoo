# Design

## Context

`lab-nearest` / `oklab-nearest` 已把"纯距离量化 + 度量对照"的路径打通（`.none` 算法 + `ColorMetric`）。本次只扩两个度量：CIELCh 与 Oklch（Lab/Oklab 的极坐标形式），并把两个新变体插到注册表 plain 之后。实现全部在 `ColorMath` 与注册表，无主循环结构变化。

**约束**（与前序变更一致）：不新增源文件；不改存量变体 id/文件名；不动 UI 布局与传输流程；期望值以本设计附录为准，由参考实现 `outputs/.plans/add-lch-oklch-quantization.reference.py`（日志 `…reference.log`）算出，实现不一致时先怀疑实现。

## Goals / Non-Goals

**Goals**

- `ColorMetric` 新增 `.lch` / `.oklch`；度量点与度量距离在 `ColorMath` 内实现。
- 两个新变体 `lch-nearest` / `oklch-nearest`（无抖动），注册表紧跟 plain。
- 既有三个度量（rgb / oklab / lab76）的最近色选择保持数学不变，全部既有测试不改断言通过。
- 新行为有确定期望值的单元测试。

**Non-Goals**

- 不实现 CIE94 / CIEDE2000（本设计的色相差只是其最简形式，用于在屏对照）。
- 不给误差扩散变体新增基于 LCh 的注册表条目（度量选项本身对它们仍可用）。
- 不改 UI。

## Decisions

### 1. 度量定义

- **lch**（CIELCh，D65）：在既有 CIELAB 上取 `C = √(a² + b²)`、`H = atan2(b, a)`（弧度，−π…π）。中性色（C ≈ 0）的 H 数值不定，只参与 L/C 比较（见决策 2 的色相项自动归零）。
- **oklch**：在既有 Oklab 上同样取极坐标。
- `ColorMath.metricPoint(metric:)` 对 `.lch` / `.oklch` 返回 `(L, C, H)`；`.rgb` / `.oklab` / `.lab76` 分支不变。

### 2. LCh 家族的度量距离（色相感知 + 回绕安全）

```
d(L1C1H1, L2C2H2) = √( ΔL² + ΔC² + hueTerm² )
hueTerm           = 2·√(C1·C2)·sin(ΔH / 2)        // ΔH = H1 − H2（弧度）
```

- 色相差按 `sin(ΔH/2)` 计：对 ±π 回绕天然安全（ΔH 跨越 ±π 时符号翻转、模长不变）。
- 色相项按 `√(C1·C2)` 加权：低彩度色（含黑、白、灰）的色相不可靠，该项随彩度乘积自动趋零。
- 这是 CIE94/CIEDE2000 色相差的最简形式，够用作在屏对照。

### 3. 度量距离进入 `nearestPaletteIndex`

新增 `ColorMath.metricDistance(metric:p:q:) -> Double`：

- `.rgb` / `.oklab` / `.lab76`：普通欧氏距离（原实现比较的是平方距离，改为开方后单调性一致，最近色选择不变）。
- `.lch` / `.oklch`：决策 2 的公式。

`nearestPaletteIndex` 增加 `metric` 参数，逐调色板点调用该函数，比较仍是严格小于（平局取调色板顺序在前的）。调色板点仍是每帧算一次的 `metricPoint` 元组。

### 4. 注册表与顺序

在 plain 之后插入（即四个距离量化变体连续排列在标准量化后面）：

| # | id | name | subtitle | summary | algorithm | options |
| --- | --- | --- | --- | --- | --- | --- |
| 2 | `lch-nearest` | `LCh 距离量化` | `实验` | `最近色按 CIELCh 亮度/彩度/色相距离选取（无抖动），用于在屏上对照` | `.none` | `metric: .lch` |
| 3 | `oklch-nearest` | `Oklch 距离量化` | `实验` | `最近色按 Oklch 亮度/彩度/色相距离选取（无抖动），用于在屏上对照；灰色可能偏红` | `.none` | `metric: .oklch` |

其后依次为 `lab-nearest`、`oklab-nearest`、`floyd`、`atkinson`、`stucki`、`yliluoma`、`tonemap-floyd`、`linear-floyd`、`preserve-floyd`，共 **12** 个已实现变体。两条均为 `isPlanned: false`、`fileName: "<id>.png"`、`revision: QuantizedVariant.quantizerRevision`（现值 2）。

*备选*：把 LCh/Oklch 排在 lab/oklab 之后——本变更指示"放在标准量化之后"，取字面顺序，一行注册表即可再调，否。

### 5. 测试策略

- **向量**：附录 A.1 的 7 组颜色，断言 LCh/Oklch 的 L 与 C（全部）、H（仅 C > 0 的 4 个彩色；中性色的 H 数值不定，不断言）。容差 1e-4（Oklch 与既有 Oklab 用例同为 1e-4）。
- **最近色表**：`testNearestColourPerMetric` 的 7 行表扩为 5 列（rgb / oklab / lab76 / lch / oklch），期望值见附录 A.3。
- **色相判别**：`(0, 119, 68)`（深青）在 `lch` 度量下最近色为**黑**；朴素"原始 H 欧氏距离"会误判为红（附录 A.4），以 1×1 图断言锁定。
- **回归**：既有全部测试不改断言通过（含 `lab76` / `oklab` 列、FS 三度量网格、`plain` 字节级回归）。

## Risks / Trade-offs

- [色相项不含明度/彩度交叉修正] → 这是 CIE94 的最简形式，定位是实验对照而非色差标准；参数集中在 `metricDistance` 一处，后续可升级。
- [极坐标在 a=b=0 处 H 不定] → 色相项按彩度乘积加权，中性色的 H 不参与结果；测试不断言中性色 H。
- [`atan2` 跨平台末位差异] → 只影响 LCh 度量的边界像素，属实验变体；确定性在同一设备上成立。
- [变体 10 → 12，入库耗时小幅增加] → 无抖动量化是 O(W×H) 最近邻，开销可忽略。

## Migration Plan

合入即生效：新变体经既有缺失补建机制自动出现在网格；无数据迁移。回滚还原提交即可。

## Open Questions

（无。原开放问题"是否为 LCh/Oklch 配『距离 + Floyd–Steinberg』对照"已决议：不配置，只保留纯距离量化。）

---

## 附录 A：常量与期望值

由参考实现算出（`outputs/.plans/add-lch-oklch-quantization.reference.log`），容差 1e-4。

### A.1 LCh / Oklch 坐标（弧度）

| sRGB | LCh (L, C, H) | Oklch (L, C, H) |
| --- | --- | --- |
| (255,0,0) | (53.2408, 104.5518, 0.6981) | (0.627955, 0.257683, 0.510228) |
| (0,255,0) | (87.7347, 119.7759, 2.3739) | (0.866440, 0.294827, 2.487013) |
| (0,0,255) | (32.2970, 133.8076, −0.9375) | (0.452014, 0.313214, −1.674608) |
| (255,255,0) | (97.1393, 96.9054, 1.7951) | (0.967983, 0.211006, 1.915835) |
| (255,255,255) | L=100.0000, C=0.0000（H 不定） | L=1.000000, C=0.000000（H 不定） |
| (0,0,0) | L=0.0000, C=0.0000 | L=0.000000, C=0.000000 |
| (128,128,128) | L=53.5850, C=0.0000 | L=0.599871, C=0.000000 |

### A.2 度量距离

```
rgb / oklab / lab76 : √(ΔL² + Δa² + Δb²)   （即普通欧氏距离；与原平方距离比较等价）
lch / oklch         : √( ΔL² + ΔC² + (2·√(C1·C2)·sin(ΔH/2))² )
```

### A.3 五种度量下的最近色（1×1 图，`.none` 算法）

| 输入 | rgb | oklab | lab76 | lch | oklch |
| --- | --- | --- | --- | --- | --- |
| (128,128,128) | W | R | W | W | R |
| (64,64,64) | B | U | B | B | U |
| (200,200,200) | W | W | W | W | W |
| (128,64,32) | R | R | B | B | R |
| (224,172,105) | Y | Y | W | W | Y |
| (40,40,160) | U | U | U | U | U |
| (0,128,0) | G | G | G | G | G |

### A.4 色相判别用例

1×1 的 (0, 119, 68)（深青，LCh 色相 ≈ 150.8°）在 `lch` 度量下最近色为**黑（B）**；朴素的"原始 H 欧氏距离"（不含彩度加权与回绕安全）会误判为红（R）。以 1×1 图 + `metric .lch` 断言字母为 `B`。

---

## 附录 B：Swift 骨架

### B.1 `ColorMetric` 新增 case（`QuantizationAlgorithm.swift`）

```swift
/// CIELCh（D65）亮度/彩度/色相距离。
case lch
/// Oklch 亮度/彩度/色相距离。
case oklch
```

### B.2 `ColorMath.metricPoint` 新增分支

```swift
        case .lch:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let xyz = linearSRGBToXYZ(r: lr, g: lg, b: lb)
            let lab = xyzToLab(x: xyz.x, y: xyz.y, z: xyz.z)
            return (lab.l, (lab.a * lab.a + lab.b * lab.b).squareRoot(), atan2(lab.b, lab.a))
        case .oklch:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let o = linearSRGBToOklab(r: lr, g: lg, b: lb)
            return (o.l, (o.a * o.a + o.b * o.b).squareRoot(), atan2(o.b, o.a))
```

### B.3 `ColorMath.metricDistance`

```swift
    /// 两个度量点之间的距离。lch / oklch 为色相感知距离（色相项按彩度加权并对 ±π 回绕安全），
    /// 其余度量为普通欧氏距离。
    static func metricDistance(metric: ColorMetric, _ p: (Double, Double, Double), _ q: (Double, Double, Double)) -> Double {
        switch metric {
        case .lch, .oklch:
            let dl = p.0 - q.0
            let dc = p.1 - q.1
            let hue = 2.0 * (p.1 * q.1).squareRoot() * sin((p.2 - q.2) / 2)
            return (dl * dl + dc * dc + hue * hue).squareRoot()
        case .rgb, .oklab, .lab76:
            let dr = p.0 - q.0
            let dg = p.1 - q.1
            let db = p.2 - q.2
            return (dr * dr + dg * dg + db * db).squareRoot()
        }
    }
```

### B.4 `nearestPaletteIndex` 改造（`ImageProcessor.swift`）

```swift
    nonisolated private static func nearestPaletteIndex(
        r: Double, g: Double, b: Double, metric: ColorMetric, palettePoints: [(Double, Double, Double)]
    ) -> Int {
        let point = ColorMath.metricPoint(r: r, g: g, b: b, metric: metric)
        var best = 0
        var bestDistance = Double.greatestFiniteMagnitude
        for (i, p) in palettePoints.enumerated() {
            let distance = ColorMath.metricDistance(metric: metric, point, p)
            if distance < bestDistance {
                best = i
                bestDistance = distance
            }
        }
        return best
    }
```

### B.5 注册表插入（plain 之后）

```swift
        QuantizedVariant(
            id: "lch-nearest",
            name: "LCh 距离量化",
            subtitle: "实验",
            summary: "最近色按 CIELCh 亮度/彩度/色相距离选取（无抖动），用于在屏上对照",
            isPlanned: false,
            fileName: "lch-nearest.png",
            algorithm: .none,
            prePass: .identity,
            options: QuantizationOptions(metric: .lch),
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "oklch-nearest",
            name: "Oklch 距离量化",
            subtitle: "实验",
            summary: "最近色按 Oklch 亮度/彩度/色相距离选取（无抖动），用于在屏上对照；灰色可能偏红",
            isPlanned: false,
            fileName: "oklch-nearest.png",
            algorithm: .none,
            prePass: .identity,
            options: QuantizationOptions(metric: .oklch),
            revision: QuantizedVariant.quantizerRevision
        ),
```

### B.6 测试改动（`QuantizationAlgorithmTests.swift`）

- `testColorMathVectors` 的向量表加两列 `lch` / `oklch`（附录 A.1；L/C 全部断言，H 仅 4 个彩色行断言）。
- `testNearestColourPerMetric` 的表扩为 5 列（附录 A.3），`letter(_:)` 已按度量参数化，直接加 `try letter(.lch)` / `try letter(.oklch)`。
- 新增 `testHueAwareNearestColour`：1×1 图 (0, 119, 68)，`QuantizationOptions(metric: .lch)` + `.none`，断言字母为 `B`。

`QuantizedVariantTests`：`testNewVariantsAreRegistered` / `testRevisions` 的 `newIDs` 加 `lch-nearest`、`oklch-nearest`，`implemented.count` 断言 12。
