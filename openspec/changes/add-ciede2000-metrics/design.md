# Design

## Context

`add-lch-oklch-quantization` 曾交付四个距离量化度量（rgb / lab76 / oklab / lch / oklch）。本次引入完整的 **CIEDE2000** 作为 LCh 家族的正式距离，得到 `lch2000`（标准定义）与 `oklch2000`（非标准扩展）两个新度量，并**移除简式 `lch` / `oklch` 度量及其变体**——完整公式在屏上取代简式，不再保留无所参照的中间对照。实现全部在 `ColorMath` 与注册表，无主循环结构变化。

**约束**（与前序变更一致）：不新增源文件；不改存量变体 id/文件名；不动 UI 布局与传输流程；期望值以本设计附录为准，由参考实现 `outputs/.plans/add-ciede2000-metrics.reference.py` 算出（该参考已按 Sharma/Wu/Dalal 2005 官方 34 对测试数据验证，最大误差 0.000049），实现不一致时先怀疑实现。

## Goals / Non-Goals

**Goals**

- `ColorMetric` 新增 `.lch2000` / `.oklch2000`；`ColorMath.ciede2000(_:_:)` 实现完整 ΔE00。
- `metricDistance` 对两个新度量走 CIEDE2000，其余度量（含 `lch` / `oklch`）不变。
- 两个新变体 `lch2000-nearest` / `oklch2000-nearest`（无抖动），注册表紧跟标准量化；移除 `lch-nearest` / `oklch-nearest`。
- 既有五个度量的最近色选择保持数学不变，全部既有测试不改断言通过。
- 新行为有确定期望值的单元测试（含 CIEDE2000 对官方测试数据的回归锁定）。

**Non-Goals**

- 不实现 CIE94 / CMC / ΔEITP / HyAB。
- 不给误差扩散变体新增基于 CIEDE2000 的注册表条目（度量选项本身对它们仍可用）。
- 不改 UI。
- **不试图"修好" CIEDE2000 在大色差上的失效**——见决策 4 与风险，那是公式的适用域问题，不是本次实现目标。

## Decisions

### 1. 度量定义（复用 `metricPoint`，不新增坐标分支）

- **lch2000**：度量点取 CIELAB 的 **L\*a\*b\***（即 `lab76` 的坐标，非极坐标）。CIEDE2000 内部自会算 C\*、h′、G、a′，因此 `metricPoint` 对 `.lch2000` 直接返回 `(L*, a*, b*)`，与 `.lab76` 同值——实现上 `.lch2000` 分支可与 `.lab76` 合并，但为清晰起见单独列 case 返回同一三元组。
- **oklch2000**：度量点取 Oklab 的 **(L, a, b)**，与 `.oklab` 同值。
- 两个新度量复用既有转换，`metricPoint` 无需新的数学。

### 2. CIEDE2000 实现（`ColorMath.ciede2000`）

完整 Sharma/Wu/Dalal 2005 公式，输入两个 `(L, a, b)` 三元组（弧度不适用，色相以度计），参数因子固定 `k_L = k_C = k_H = 1`（D65 参考条件）：

```
C*    = √(a² + b²)                      （对两个输入各算一次）
C̄*    = (C₁* + C₂*) / 2
C̄*⁷   = C̄*⁷
G     = ½·(1 − √(C̄*⁷ / (C̄*⁷ + 25⁷)))
a′    = (1 + G)·a                        （对两个输入各算一次）
C′    = √(a′² + b²)                      （对两个输入各算一次）
h′    = 0                          若 a′ = 0 且 b = 0
      = atan2(b, a′)（度，[0, 360)）      否则
ΔL′   = L₂ − L₁
ΔC′   = C′₂ − C′₁
Δh′   = 0                                若 C′₁·C′₂ = 0
      = h′₂ − h′₁                        若 |h′₂ − h′₁| ≤ 180
      = h′₂ − h′₁ − 360                  若  h′₂ − h′₁ >  180
      = h′₂ − h′₁ + 360                  若  h′₂ − h′₁ < −180
ΔH′   = 2·√(C′₁·C′₂)·sin(Δh′ / 2)（度转弧度后求 sin）
L̄′    = (L₁ + L₂) / 2
C̄′    = (C′₁ + C′₂) / 2
h̄′    = h′₁ + h′₂                        若 C′₁·C′₂ = 0
      = (h′₁ + h′₂) / 2                  若 |h′₁ − h′₂| ≤ 180
      = (h′₁ + h′₂ + 360) / 2            若 |h′₁ − h′₂| > 180 且 h′₁ + h′₂ < 360
      = (h′₁ + h′₂ − 360) / 2            若 |h′₁ − h′₂| > 180 且 h′₁ + h′₂ ≥ 360
T     = 1 − 0.17·cos(h̄′ − 30) + 0.24·cos(2h̄′) + 0.32·cos(3h̄′ + 6) − 0.20·cos(4h̄′ − 63)
Δθ    = 30·exp(−((h̄′ − 275) / 25)²)
C̄′⁷   = C̄′⁷
R_C   = 2·√(C̄′⁷ / (C̄′⁷ + 25⁷))
S_L   = 1 + 0.015·(L̄′ − 50)² / √(20 + (L̄′ − 50)²)
S_C   = 1 + 0.045·C̄′
S_H   = 1 + 0.015·C̄′·T
R_T   = −sin(2Δθ)·R_C
ΔE00  = √( (ΔL′/S_L)² + (ΔC′/S_C)² + (ΔH′/S_H)² + R_T·(ΔC′/S_C)·(ΔH′/S_H) )
```

**实现要点**（都是经典错点，参考实现已避开）：

- `h′` 必须归一到 `[0, 360)`：`atan2` 返回负值时 +360。
- `a′ = 0 && b = 0` 时 `h′ = 0`（不是 atan2 的 0/0）。
- `h̄′` 的四个分支顺序不能错，尤其 `C′₁·C′₂ = 0` 时 `h̄′ = h′₁ + h′₂`（不求平均）。
- 中间幂次用 `pow(x, 7)`，不要写 `x*x*x*x*x*x*x` 之外的近似。
- 公式对 ΔL′ 非对称（`L₂ − L₁`），但 |ΔL′| 只进平方项，最近色选择与参数顺序无关——参考实现对全部七组输入逐个验证了 p-first 与 q-first 结果一致。

### 3. `metricDistance` 与 `nearestPaletteIndex`

`metricDistance(metric:p:q:)` 新增分支：

- `.lch2000` / `.oklch2000`：`return ciede2000(p, q)`（p 为输入色，q 为调色板色；见决策 2 末尾，顺序不影响选色结果）。
- `.rgb` / `.oklab` / `.lab76`：保持不变。
- 删除 `.lch` / `.oklch` 分支（度量本身下线）。

`nearestPaletteIndex` 无需改动：它已经对任意度量调用 `metricDistance`，`metricPoint(metric:)` 也已能处理两个新 case。

### 4. 域有效性：这是已知且接受的限制，不是缺陷

CIEDE2000 由 CIE 于 2001 推荐，**只为小色差设计并验证**（Sharma 2005 的测试数据里最大 ΔE00 约 7.2；CIE TC 1-63 研究其 >5 ΔE 的有效性；Huertas/Melgosa/Cui/Luo 的大色差研究与 Abasi 2020 的 HyAB 均指出它在差色上失效，NVIDIA FLIP 为此改用 HyAB）。本面板六色调色板相距极远，实测 ΔE00 落在 10…100 区间——**远超公式有效域**。后果已在参考实现中量化（附录 A.5）：

- 中灰 `(128,128,128)` 在 `lch2000` 下最近色是**红**（ΔE00 到红 31.20 < 到白 33.24）——中灰被判偏红，而非中性。
- 暖褐 `(128,64,32)` 判**红**（到红 24.15 最小），但暖褐 `(224,172,105)` 判**黄**（到黄 27.68，与到白 27.81 几乎并列）。
- 深青 `(0,119,68)` 在 `lch2000` 下最近色是**黑**（到黑 39.24 最小）；纯绿 `(0,128,0)` 判绿（到绿 34.50 最小），这两例与直觉一致。

这些是公式在有效域外的行为，**保留并锁定在测试里**，同时在变体摘要、README 与文档中标注"CIEDE2000 仅对小色差有效，本对照在差色上结果不代表感知"。定位与 `lch` / `oklch` 一致：在屏对照实验，不是"更好"的选色度量。

### 5. oklch2000 是非标准扩展

CIEDE2000 只对 CIELAB 有标准定义。把它套到 Oklab 的 (L, a, b) 上：

- k_L/k_C/k_H 与 S_L/S_C/S_H/T/R_T 全部是按 **L\*a\*b\*** 感知数据拟合的；
- Oklch 的 **L 跨 0…1**，而 S_L 围绕 L\*≈50（L\*a\*b\* 的中明度）设计，输入 0…1 会让 S_L 恒接近 1，明度权重完全失真。

因此 `oklch2000` 与 `oklch` 同属实验对照，**不得成为默认值**，摘要与文档明确标注非标准。

### 6. 注册表与顺序

在 plain 之后插两条，并删除 `lch-nearest` / `oklch-nearest` 两条（四个距离量化变体连续，两个 CIEDE2000 紧跟标准量化）：

| # | id | name | subtitle | summary | algorithm | options |
| --- | --- | --- | --- | --- | --- | --- |
| 2 | `lch2000-nearest` | `CIEDE2000 距离量化` | `实验` | `最近色按 CIEDE2000 色差选取（无抖动，在屏对照）；CIEDE2000 仅对小色差有效，差色上结果不代表感知` | `.none` | `metric: .lch2000` |
| 3 | `oklch2000-nearest` | `Oklch + CIEDE2000 距离量化` | `实验` | `在 Oklch 上套用 CIEDE2000（无抖动，非标准扩展，仅在屏对照）；差色上结果不代表感知` | `.none` | `metric: .oklch2000` |

完整顺序：`plain` → `lch2000-nearest` → `oklch2000-nearest` → `lab-nearest` → `oklab-nearest` → `floyd` → `atkinson` → `stucki` → `yliluoma` → `tonemap-floyd` → `linear-floyd` → `preserve-floyd`，共 **12** 个已实现变体。两条均为 `isPlanned: false`、`fileName: "<id>.png"`、`revision: QuantizedVariant.quantizerRevision`（现值 2；新增变体不需要 bump，缺失补建机制会为它们首次生成）。

*备选*：把两个 CIEDE2000 变体排在所有距离量化之后成组——本变更指示"紧跟各自度量"，取字面顺序，否。

### 7. 测试策略

- **CIEDE2000 对官方测试数据回归**（锁定公式正确性）：把 Sharma/Wu/Dalal 2005 的 34 对 (L₁a₁b₁, L₂a₂b₂, ΔE00) 内嵌进测试，逐对断言 `ciede2000` 结果（容差 1e-4）。这是防"顺手简化公式"的关键回归。
- **向量**：`lch2000` / `oklch2000` 的度量点与 `lab76` / `oklab` 相同，复用既有 `testColorMathVectors`（该表去掉 LCh/Oklch 两列，无需重复断言同值）；新增 `testCiede2000AgainstOfficialTestData`。
- **最近色表**：`testNearestColourPerMetric` 的表改为 5 列（rgb / oklab / lab76 / lch2000 / oklch2000），期望值见附录 A.3 与 A.5。
- **CIEDE2000 距离值表**：新增 `testCiede2000PaletteDistances`，断言附录 A.5 的 8×6 = 48 个距离（容差 1e-4）。
- **回绕判别**：`(0, 119, 68)` 在 `lch2000` 下最近色为黑（附录 A.6），锁定 CIEDE2000 的色相差回绕项与 R_T 旋转项行为。
- **注册表**：`implemented.count` 仍为 12（+2 CIEDE2000、−2 简式），`newIDs` 加两个 CIEDE2000 id、移除两个简式 id。
- **回归**：既有全部测试不改断言通过（含 `lab76` / `oklab` 列、FS 三度量网格、`plain` 字节级回归）。

## Risks / Trade-offs

- [CIEDE2000 在本调色板色差范围外失效，出现"中灰判红"] → 决策 4 已承认；摘要与文档标注，定位是对照实验。若日后要"正确"的差色度量，应另开变更换 HyAB/ΔEITP，不改本度量。
- [oklch2000 无标准定义] → 决策 5；明确标注非标准，不设默认值。
- [ΔE00 计算量高于简式度量] → 每对约 20 次三角/幂运算，O(W×H×6)。对 528×792 入库图有可测上升，真机走查记录耗时（任务 4.1）。可用缓存（同像素颜色查表）缓解，属可选优化，本次不做。
- [公式错点（h′ 归一、h̄′ 分支、25⁷）] → 决策 2 列全；任务 1.2 用官方 34 对数据锁死，公式被改动即测试失败。
- [变体净数不变（12），但新增两个 CIEDE2000 需入库] → 缺失补建机制自动补两张图；下线的 `lch-nearest` / `oklch-nearest` 残留图由既有清理机制删除。

## Migration Plan

合入即生效：新变体经既有缺失补建机制自动出现在网格并生成量化图；下线变体的残留量化图按既有清理机制在启动加载后自动删除，选中状态若指向它们则视为未选中。无数据迁移，不 bump 修订号（新变体首图由缺失补建生成，其余变体输出不变）。回滚还原提交即可。

## Open Questions

- 真机上 CIEDE2000 变体的入库耗时上升幅度（任务 4.1 记录）。若不可接受，可加"同色查表"缓存，属后续优化。

---

## 附录 A：常量与期望值

由参考实现 `outputs/.plans/add-ciede2000-metrics.reference.py` 算出（已按 Sharma/Wu/Dalal 2005 官方 34 对测试数据验证，最大误差 0.000049），容差 1e-4。

### A.1 CIEDE2000 官方测试数据回归（内嵌测试用）

Sharma/Wu/Dalal 2005 的 34 对数据（L₁ a₁ b₁ | L₂ a₂ b₂ | ΔE00），逐对断言 `ciede2000((L₁,a₁,b₁), (L₂,a₂,b₂))`。完整 34 行见参考实现 `OFFICIAL` 常量；代表性样例：

| L₁ | a₁ | b₁ | L₂ | a₂ | b₂ | ΔE00 |
| --- | --- | --- | --- | --- | --- | --- |
| 50.0000 | 2.6772 | −79.7751 | 50.0000 | 0.0000 | −82.7485 | 2.0425 |
| 50.0000 | 2.4900 | −0.0010 | 50.0000 | −2.4900 | 0.0011 | 7.2195 |
| 50.0000 | 2.5000 | 0.0000 | 73.0000 | 25.0000 | −18.0000 | 27.1492 |
| 50.0000 | −1.0000 | 2.0000 | 50.0000 | 0.0000 | 0.0000 | 2.3669 |
| 2.0776 | 0.0795 | −1.1350 | 0.9033 | −0.0636 | −0.5514 | 0.9082 |

### A.2 两新度量的度量点

| sRGB | lch2000 (L\*, a\*, b\*) | oklch2000 (L, a, b) |
| --- | --- | --- |
| (255,255,255) | (100.0000, 0.0000, 0.0000) | (1.000000, 0.000000, 0.000000) |
| (0,0,0) | (0.0000, 0.0000, 0.0000) | (0.000000, 0.000000, 0.000000) |
| (255,0,0) | (53.2408, 80.0925, 67.2032) | (0.627955, 0.224863, 0.125846) |
| (128,128,128) | (53.5850, 0.0000, 0.0000) | (0.599871, 0.000000, 0.000000) |

（与 `lab76` / `oklab` 逐值相同，故 `testColorMathVectors` 不加新列。）

### A.3 五种度量下的最近色（1×1 图，`.none` 算法）

| 输入 | rgb | oklab | lab76 | lch2000 | oklch2000 |
| --- | --- | --- | --- | --- | --- |
| (128,128,128) | W | R | W | **R** | **W** |
| (64,64,64) | B | U | B | **B** | **B** |
| (200,200,200) | W | W | W | **W** | **W** |
| (128,64,32) | R | R | B | **R** | **R** |
| (224,172,105) | Y | Y | W | **Y** | **W** |
| (40,40,160) | U | U | U | **U** | **U** |
| (0,128,0) | G | G | G | **G** | **G** |

（加粗为两个 CIEDE2000 列。`(128,128,128)` 在 lch2000 下为红、`(224,172,105)` 为黄、`(128,64,32)` 为红——均见决策 4。）

### A.4 判别图输入（复用 A.3 七组 + 深青）

| 输入 | lch2000 最近色 | ΔE00 到最近色 |
| --- | --- | --- |
| (0,128,0) | G | 34.5046 |
| (0,119,68) | B | 39.2432 |
| (224,172,105) | Y | 27.6815 |
| (128,64,32) | R | 24.1486 |
| (128,128,128) | R | 31.1966 |

### A.5 CIEDE2000 距离表（`lch2000` 度量，输入到六调色板色，容差 1e-4）

调色板顺序 B / W / Y / R / U / G。

| 输入 | B | W | Y | R | U | G | 最近 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| (128,128,128) | 39.9345 | 33.2390 | 43.9585 | 31.1966 | 38.6632 | 41.6890 | R |
| (64,64,64) | 17.5620 | 61.1141 | 67.1537 | 38.7882 | 33.6026 | 64.1611 | B |
| (200,200,200) | 71.1987 | 12.1161 | 32.2197 | 38.1556 | 55.8163 | 32.7615 | W |
| (128,64,32) | 32.3525 | 56.7209 | 62.5984 | 24.1486 | 46.5325 | 71.8141 | R |
| (224,172,105) | 66.0123 | 27.8085 | 27.6815 | 32.6146 | 70.4412 | 41.5108 | Y |
| (40,40,160) | 32.4523 | 69.3386 | 99.4965 | 52.1292 | 11.1497 | 85.0425 | U |
| (0,128,0) | 43.0494 | 48.6718 | 43.8637 | 72.1823 | 62.6561 | 34.5046 | G |
| (0,119,68) | 39.2432 | 49.0868 | 49.4922 | 67.7606 | 52.3632 | 40.0747 | B |

### A.6 回绕判别用例

1×1 的 (0, 119, 68)（深青）：
- `lch2000` 度量 → 最近色为**黑（B）**（ΔE00 升序：黑 39.24 < 绿 40.07 < 白 49.09 < 黄 49.49 < 蓝 52.36 < 红 67.76，见 A.5 末行）。

CIEDE2000 的色相回绕项与 R_T 旋转项主导结果，以 1×1 图 + `metric .lch2000` 断言字母为 `B` 锁定。

---

## 附录 B：Swift 骨架

### B.1 `ColorMetric` 新增 case（`QuantizationAlgorithm.swift`）

```swift
    /// CIELAB + CIEDE2000 色差距离。
    case lch2000
    /// Oklab + CIEDE2000 色差距离（非标准扩展，仅作对照）。
    case oklch2000
```

### B.2 `ColorMath.metricPoint` 新增分支

```swift
        case .lch2000, .lab76:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let xyz = linearSRGBToXYZ(r: lr, g: lg, b: lb)
            return xyzToLab(x: xyz.x, y: xyz.y, z: xyz.z)
        case .oklch2000, .oklab:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            return linearSRGBToOklab(r: lr, g: lg, b: lb)
```

（把两个新 case 与既有 `.lab76` / `.oklab` 合并 case——坐标相同，不重复代码。）

### B.3 `ColorMath.ciede2000`

```swift
    /// CIEDE2000 色差（Sharma/Wu/Dalal 2005，k_L = k_C = k_H = 1，D65 参考条件）。
    /// 输入为两个 (L, a, b) 三元组（CIELAB 或 Oklab 坐标）。仅对小色差（约 < 5 ΔE）有效。
    static func ciede2000(_ p: (Double, Double, Double), _ q: (Double, Double, Double)) -> Double {
        let (l1, a1, b1) = p
        let (l2, a2, b2) = q
        let c1 = (a1 * a1 + b1 * b1).squareRoot()
        let c2 = (a2 * a2 + b2 * b2).squareRoot()
        let cBar = 0.5 * (c1 + c2)
        let cBar7 = pow(cBar, 7)
        let g = 0.5 * (1 - (cBar7 / (cBar7 + pow(25, 7))).squareRoot())

        let ap1 = (1 + g) * a1
        let ap2 = (1 + g) * a2
        let cp1 = (ap1 * ap1 + b1 * b1).squareRoot()
        let cp2 = (ap2 * ap2 + b2 * b2).squareRoot()

        func hue(_ a: Double, _ b: Double) -> Double {
            if a == 0 && b == 0 { return 0 }
            let h = atan2(b, a) * 180 / .pi
            return h < 0 ? h + 360 : h
        }
        let hp1 = hue(ap1, b1)
        let hp2 = hue(ap2, b2)

        let dl = l2 - l1
        let dc = cp2 - cp1
        let product = cp1 * cp2
        let dhRaw = hp2 - hp1
        let dhp: Double
        if product == 0 {
            dhp = 0
        } else if abs(dhRaw) <= 180 {
            dhp = dhRaw
        } else if dhRaw > 180 {
            dhp = dhRaw - 360
        } else {
            dhp = dhRaw + 360
        }
        let dHue = 2 * (cp1 * cp2).squareRoot() * sin(dhp * .pi / 360)

        let lBar = 0.5 * (l1 + l2)
        let cpBar = 0.5 * (cp1 + cp2)
        let sum = hp1 + hp2
        let hBar: Double
        if product == 0 {
            hBar = sum
        } else if abs(hp1 - hp2) <= 180 {
            hBar = 0.5 * sum
        } else if sum < 360 {
            hBar = 0.5 * (sum + 360)
        } else {
            hBar = 0.5 * (sum - 360)
        }
        let t = 1 - 0.17 * cos((hBar - 30) * .pi / 180)
            + 0.24 * cos(2 * hBar * .pi / 180)
            + 0.32 * cos((3 * hBar + 6) * .pi / 180)
            - 0.20 * cos((4 * hBar - 63) * .pi / 180)
        let dTheta = 30 * exp(-pow((hBar - 275) / 25, 2))
        let cpBar7 = pow(cpBar, 7)
        let rc = 2 * (cpBar7 / (cpBar7 + pow(25, 7))).squareRoot()

        let lDelta = (lBar - 50) * (lBar - 50)
        let sl = 1 + 0.015 * lDelta / (20 + lDelta).squareRoot()
        let sc = 1 + 0.045 * cpBar
        let sh = 1 + 0.015 * cpBar * t
        let rt = -sin(2 * dTheta * .pi / 180) * rc

        let tl = dl / sl
        let tc = dc / sc
        let th = dHue / sh
        return (tl * tl + tc * tc + th * th + rt * tc * th).squareRoot()
    }
```

### B.4 `metricDistance` 新增分支

```swift
        case .lch2000, .oklch2000:
            return ciede2000(p, q)
```

（`.lch2000` / `.oklch2000` 为唯一走 `ciede2000` 的 case，switch 各 case 互斥。）

### B.5 注册表插入

```swift
        QuantizedVariant(
            id: "lch2000-nearest",
            name: "CIEDE2000 距离量化",
            subtitle: "实验",
            summary: "最近色按 CIEDE2000 色差选取（无抖动，在屏对照）；CIEDE2000 仅对小色差有效，差色上结果不代表感知",
            isPlanned: false,
            fileName: "lch2000-nearest.png",
            algorithm: .none,
            prePass: .identity,
            options: QuantizationOptions(metric: .lch2000),
            revision: QuantizedVariant.quantizerRevision
        ),
```

插入位置：plain 之后、`lab-nearest` 之前。`oklch2000-nearest` 同形，`id` / `name` / `summary` / `fileName` / `options` 取决策 6 表格第 3 行，紧随 `lch2000-nearest` 之后。

### B.6 测试改动（`QuantizationAlgorithmTests.swift`）

- 新增 `testCiede2000AgainstOfficialTestData`：`OFFICIAL` 34 对常量，逐对 `XCTAssertEqual(ciede2000(a, b), expected, accuracy: 1e-4)`。
- 新增 `testCiede2000PaletteDistances`：附录 A.5 的 8×6 = 48 个距离，断言 `ciede2000(point, palettePoints[i])`。
- `testNearestColourPerMetric` 的表改为 5 列（rgb / oklab / lab76 / lch2000 / oklch2000），加 `try letter(.lch2000)` / `try letter(.oklch2000)`。
- 新增 `testCiede2000HueWrapDiscriminant`：1×1 的 (0, 119, 68)，`QuantizationOptions(metric: .lch2000)` + `.none`，断言字母为 `B`。
- `testColorMathVectors` 去掉 `lch` / `oklch` 两列。
- 删除 `testHueAwareNearestColour`（用已下线的 `.lch` 度量；其深青判黑用例由 `testCiede2000HueWrapDiscriminant` 覆盖）。

`QuantizedVariantTests`：`testNewVariantsAreRegistered` / `testRevisions` 的 `newIDs` 加 `lch2000-nearest`、`oklch2000-nearest`、移除 `lch-nearest` / `oklch-nearest`，`implemented.count` 断言 12。