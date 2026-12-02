# Design

## Context

动机见 `proposal.md`。这里只说明现状、约束与依据。

**现状（改动前）**

- `macos/Services/QuantizationAlgorithm.swift`：`QuantizationAlgorithm` 枚举 4 个 case（`none` / `floydSteinberg` / `atkinson` / `ostromoukhov`）与 256 项 Ostromoukhov 系数表（`ostromoukhovCoefficients`，不动）。
- `macos/Services/ImageProcessor.swift`：`computeQuantized(_:algorithm:prePass:)`（约 524–642 行）是量化主循环；`diffuseError`（约 645–689 行）按算法手写扩散核；工作缓冲是 `[Float]`。Ostromoukhov 分支把**误差**当成亮度查表（约 606–620、676–678 行），这是要修的缺陷。
- `macos/Models/QuantizedVariant.swift`：`QuantizedVariant.registry` 5 个变体（`plain`、`floyd`、`atkinson`、`ostromoukhov`、`lineart`），成员只有 `id / name / subtitle / summary / isPlanned / fileName / algorithm / prePass`。
- `macos/Services/ImageLibrary.swift`：`computeVariant`（约 176 行）调用 `computeQuantized`，只传 `algorithm` 与 `prePass`；缺失的变体文件由 `regenerateMissingVariantImages()` 在启动后台补建；`manifest.json` 是 `LibraryImage` 数组。
- 测试：`macos/Tests/QuantizationAlgorithmTests.swift`（遍历 `allCases` 的三条通用用例 + 系数表不变量）、`QuantizedVariantTests.swift`（id → 文件名、文件名唯一）、`ImageLibraryTests.swift`（补建、重新生成、重新量化全部）。

**约束**

- **不新增源文件。** iOS 工程（`ios/TodooCardIOS.xcodeproj`）直接引用 `macos/Services`、`macos/Models` 下的同一批文件；两个工程由 xcodegen 生成。新增文件要改两个工程，这里不做。新代码全部写进现有的四个文件：`QuantizationAlgorithm.swift`（数据与纯函数）、`ImageProcessor.swift`（主循环与前置）、`QuantizedVariant.swift`（选项与注册表）、`ImageLibrary.swift`（透传与失效）。
- 不改 `manifest.json` 的格式，不改存量变体的 id 与文件名（`quantized.png` / `dithered.png` / `atkinson.png` / `ostromoukhov.png` / `lineart.png`），不动传输、裁剪、设备页与详情区布局。
- 不引入第三方依赖；全部是纯 Swift 确定性计算。
- **实现者注意**：本设计附录里的常数、公式和期望值就是全部依据。不要到网上另找系数，不要"顺手优化"公式，不要改变取整与比较规则。所有期望值由 `outputs/.plans/fix-dithering-add-algorithms.reference.py` 用与本设计完全相同的公式算出（日志 `…reference.log`），实现与期望不一致时先怀疑实现。

**依据（对应调研报告 `docs/image-discretization-algorithms.md` 的章节）**

| 设计点 | 报告章节 | 关键依据 |
| --- | --- | --- |
| Ostromoukhov 索引 | 12.2 | 论文摘要"系数对应关键强度级别"；两个开源实现按源像素值索引 |
| 误差扩散核 | 5.1、10.1 | 核的数值取自 `makew0rld/dither` 的 `error_diffusers.go` |
| 蛇形扫描 | 5.1、13（P3） | 实现者自述"greatly reduces line-type artifacts"；证据强度低到中 |
| Yliluoma | 5.2 | 算法作者页面的算法 1 与"快速求比例"改进 |
| 色彩度量 | 4.2、13（P6） | 没有读到的证据说明哪个空间更好，需要在真机屏上对照 |
| 线性光 | 4.5、13（P7） | 多个库在线性光计算；没有对照数据 |
| 色调映射 | 7.3、13（P2） | 面板厂商的定量实验：S 曲线 `t^g / (t^g + (1 − t)^g)`，g = 1.25、彩度 ×1.30 |
| 精确色保护 | 5.3、9.1、13（P4） | Adobe "Preserve Exact Colors"（"useful for preserving fine lines and text"） |

## Goals / Non-Goals

**Goals**

- 修正 Ostromoukhov 的系数索引，并用测试锁定。
- 以数据表 + 统一扫描循环实现误差扩散，新增 6 个经典核与 Yliluoma 有序抖动。
- 提供量化选项（色彩度量、线性光、色调映射、精确色保护），默认值保持既有行为，使调研建议的真机对照实验可以在 App 里做。
- 所有新行为都有带确定期望值的单元测试。
- 升级后库里受影响的旧量化图自动按新算法重算，用户不需要手动操作。

**Non-Goals**

- 不实现蓝噪声阈值矩阵（调研 14.3 开放问题 6：多色调色板下的设计未定）、Riemersma 路径扩散、结构感知抖动、学习型方法、空间离散（像素画）层。
- 不实现"用面板实测色板做抖动"（需要先在 TodooCard 上做相机法测量，见报告 7.3、13 P1）；量化仍使用六个标称色。
- 不实现 CIEDE2000、明度加权的度量。
- 不改 UI：不给变体加分组、角标或排序；卡片由注册表自动出现。
- 不改 `encodeControllerPayload`（发送前按标称 RGB 重新映射的逻辑不变）。
- 不追求跨设备字节级一致（见 Risks）。

## Decisions

### 1. 所有新代码写进现有文件

见 Context 的约束。类型归属：

| 文件 | 新增内容 |
| --- | --- |
| `QuantizationAlgorithm.swift` | 枚举新增 7 个 case；`ErrorDiffusionKernel` 与 8 张核表；`Palette`；`ColorMetric`、`ToneMapping`、`QuantizationOptions`；`ColorMath`；`QuantizationAlgorithm.ostromoukhovCoefficientIndex(r:g:b:)`；`YliluomaDither` |
| `ImageProcessor.swift` | `computeQuantized` 增加 `options` 参数并改写主循环；`applyToneMapping` |
| `QuantizedVariant.swift` | `options`、`revision` 属性与带默认值的 `init`；10 个新变体；`quantizerRevision` |
| `ImageLibrary.swift` | `computeVariant` 透传 `options`；`invalidateOutdatedVariantImages()` 与边车文件 |

*备选*：拆出 `ColorMath.swift`、`YliluomaDither.swift` 等新文件——结构更清晰，但要改两个工程文件，否。

### 2. 误差扩散核用数据表，扫描循环只写一份

现在每种核在 `diffuseError` 里手写。改为 `ErrorDiffusionKernel`（一组 `(dx, dy, numerator)` 加公共分母）描述核，主循环对任意核执行同一套步骤：

1. 按行遍历；若开启蛇形且 `y` 为奇数，该行从右向左遍历，记 `direction = −1`，否则 `+1`。
2. 取当前像素的工作值 `(r, g, b)`，选最近的调色板色，记录其下标。
3. 误差 `e = 工作值 − 选中色的值`（三个通道各自独立，与现状一致）。
4. 对核里的每个 tap：目标像素为 `(x + dx × direction, y + dy)`；在界内则 `working += e × numerator / divisor`。

**镜像规则**：核里的 `dx` 定义为"沿扫描前进方向的列偏移"，所以蛇形反向行只需把 `dx` 乘以 `direction`。这与现状 Ostromoukhov 分支的写法（`x + direction`、`x - direction`）一致。

Ostromoukhov 没有固定核，在循环里按索引从表里取 `(d1, d2, d3)`，映射为 tap `(1, 0)`、`(−1, 1)`、`(0, 1)`，权重为 `di / sum`。

*备选*：保留每种核一个 `case` 的手写扩散——核多了以后重复且容易抄错，否。

### 3. Ostromoukhov 的索引改为当前像素亮度

```
luma   = 0.299 × r + 0.587 × g + 0.114 × b        // r, g, b 为当前像素的工作值（已累加误差），编码空间 0...255
index  = Int((min(max(luma, 0), 255) / 255.0 × 255.0).rounded())    // 四舍五入，半数远离零
```

用工作值而不是原始像素值，与 `libdither` 的实现一致（它对误差累加后的当前值取整索引）。系数表本身不变（调研 VC7：256 项与 `pbkx/dithr` 逐项一致）。

Ostromoukhov 变体在注册表里固定使用 `RGB` 度量与编码空间（不开启线性光），因为索引是在 0...255 的编码亮度上定义的。

### 4. 量化选项是变体的纯数据属性

```swift
struct QuantizationOptions: Hashable, Sendable {
    var serpentine: Bool = true                 // 蛇形扫描；关闭 = 旧的逐行从左到右
    var metric: ColorMetric = .rgb              // 最近色的色彩度量
    var linearLight: Bool = false               // 在线性光空间选最近色并扩散误差
    var toneMapping: ToneMapping? = nil         // 抖动前的色调映射前置
    var preserveExactColors: Bool = false       // 与调色板色完全相同的像素不参与抖动
}
```

默认值就是既有行为，唯一例外是 `serpentine` 默认开启（对应调研路线图 P3）。`computeQuantized` 增加参数 `options: QuantizationOptions = .standard`，`ImageLibrary.computeVariant` 传入 `variant.options`。

适用范围（注册表必须遵守，代码里不强制）：

| 选项 | `.none` | 固定核误差扩散 | Ostromoukhov | Yliluoma |
| --- | --- | --- | --- | --- |
| `serpentine` | 不适用 | 适用 | 适用 | 不适用 |
| `metric` | 适用 | 适用 | 只用 `.rgb` | 不适用 |
| `linearLight` | 不适用 | 只在 `metric == .rgb` 时允许 | 不允许 | 不适用 |
| `toneMapping` | 适用 | 适用 | 允许（注册表未用） | 适用（注册表未用） |
| `preserveExactColors` | 无意义 | 适用 | 适用 | 隐含成立（纯调色板色的计划就是它本身） |

### 5. 最近色在度量空间里选，误差在工作空间里扩散

- **工作空间**：编码空间（0...255，现状）或线性光空间（`linearize(byte / 255)`，0...1）。工作缓冲、误差累加都在工作空间里。
- **选最近色**：把当前工作值与六个调色板色各自映射到度量空间，取欧氏距离平方最小者；平局取调色板顺序在前的（黑、白、黄、红、蓝、绿），与现状的严格小于比较一致。
  - `rgb`：不做任何换算，直接比较工作值（**不钳位**，保持 `.none` 的既有行为，使 `plain` 与 `lineart` 字节级不变）。
  - `oklab`、`lab76`：先把工作值钳位到 0...255，除以 255，按"编码 sRGB → 线性 sRGB → Oklab / CIELAB"换算后比较。调色板的六个坐标每次调用只算一次。
- 误差仍然是工作空间里的 `工作值 − 选中色的工作值`，逐通道独立扩散。

这样做的理由：色彩空间只影响"选哪一种颜色"，不改变误差扩散的机制；`libdither` 也是在线性 RGB 缓冲上累加误差，而颜色比较模式可以另选。*备选*：在 Lab/Oklab 空间里扩散向量误差再逆变换回 RGB——需要处理越界与逆变换误差，复杂且无证据，否。

**关于 Oklab 的提醒**：按本设计算，中灰 (128,128,128) 在 Oklab 欧氏距离下最近的调色板色是**红色**（纯红的 Oklab 明度 0.628，很接近中灰的 0.600）。这与调研 4.2 节"Oklab 原版的色差预测明显落后于 CIEDE2000"一致。所以 `oklab-floyd` 只作为对照实验变体提供，不是推荐项。

### 6. 线性光

开启时：工作值取 `linearize(byte / 255)`；调色板六个色同样换到线性空间；最近色与误差都在线性空间；输出仍是选中色的标称字节。只在 `metric == .rgb` 时允许（注册表遵守）。

编码值的 sRGB 线性化与逆变换（IEC 61966-2-1）：

```
linearize(c)   = sign(c) × ( |c| ≤ 0.04045   ? |c| / 12.92                   : ((|c| + 0.055) / 1.055)^2.4 )
delinearize(c) = sign(c) × ( |c| ≤ 0.0031308 ? 12.92 × |c|                  : 1.055 × |c|^(1/2.4) − 0.055 )
```

对绝对值做幂运算再补符号，是为了让越界的负值也能得到确定的实数（直接对负数取幂会得到 NaN）。

### 7. 色调映射前置

在风格化前置之后、量化之前，对每个像素做一次（公式来自面板厂商文档，见报告 7.3）：

```
(L, a, b) = CIELAB(D65)(像素的编码 sRGB)          // 常数见附录 A.2
t = clamp(L / 100, 0, 1)
s = t ≤ 0 ? 0 : (t ≥ 1 ? 1 : t^g / (t^g + (1 − t)^g))      // g = 1.25
(L′, a′, b′) = (100 × s, a × k, b × k)                      // k = 1.30
输出字节 = round(255 × clamp01(delinearize(线性 sRGB(L′, a′, b′))))
```

`round` 为四舍五入、半数远离零（`Int((x).rounded())`）。越界色（放大彩度后可能超出 sRGB 色域）按通道简单钳位，不做色域映射。

定点：L\* = 50 时 t = 0.5，曲线取值 0.5，所以 sRGB (119,119,119) 映射后不变（附录 A.3）。g = 1、k = 1 时除取整误差外为恒等，不作为测试断言。

### 8. Yliluoma 有序抖动

每个像素的结果只取决于它自己的颜色和位置，与邻居无关。

**阈值**：8×8 Bayer 矩阵 `B`（附录 A.6，取值 0...63），`factor(x, y) = B[y mod 8][x mod 8] / 64`。

**选色计划**（对每个输入颜色算一次，按 24 位颜色缓存）：

```
输入 in、调色板色 c1、c2 都换算到编码 sRGB 的 [0, 1]
对满足 0 ≤ i1 ≤ i2 < 6 的每个颜色对 (c1 = P[i1], c2 = P[i2])：
    若 c1 == c2：t = 0
    否则：
        num = Σ_{通道 c：c2[c] ≠ c1[c]}  w[c] × (in[c] − c1[c]) / (c2[c] − c1[c])
        den = Σ_{通道 c：c2[c] ≠ c1[c]}  w[c]
        t   = clamp(num / den, 0, 1)                 // w = (0.299, 0.587, 0.114)，CCIR 601 亮度权重
    mixed   = c1 + t × (c2 − c1)
    penalty = ‖in − mixed‖₂ + 0.1 × ‖c1 − c2‖₂ × (|t − 0.5| + 0.5)
    若 penalty < 当前最小值：记录 (i1, i2, t)
```

**输出**：`factor(x, y) < t` 时取 `P[i2]`，否则取 `P[i1]`。

说明：

- "按亮度权重直接求比例"是作者给出的约 64 倍加速版本，取代对 64 个比例逐一枚举；`t` 因此是连续值而不是 `k / 64`。
- 惩罚项采用作者给出的形式（两项颜色差异加"由两色差异决定、随混合不均匀程度加权的罚分"，系数 0.1），距离用普通欧氏距离。作者的"RGBL"加权版本不实现。
- 混合在编码空间进行（作者注明初始算法假设 gamma 为 1.0）。作者称 gamma 校正在理论上还能改进结果，列为后续可选改进。
- 纯调色板色输入的计划是 `(i, i, 0)`，输出恒为该色，因此"纯黑 / 纯白不变"的既有用例自然成立。

### 9. 精确色保护

开启时，量化输入图（色调映射之后）中**与六个标称色之一逐字节相同**的像素记为"受保护"：输出该调色板色，既不接收邻居扩散来的误差，也不向邻居扩散误差（使用原始像素值，而不是工作缓冲里被误差污染过的值）。其余像素照常。这对应 Adobe 索引颜色转换里 "Preserve Exact Colors" 的语义。

*备选*：按边缘检测保护（`libimagequant` 的做法）——需要梯度阈值等参数且无在屏验证，否，留作后续。

### 10. 注册表新增变体，并用修订号让旧图失效

注册表追加 10 个变体（附录 B.1 给出完整条目）。`plain`、`floyd`、`atkinson`、`ostromoukhov`、`lineart` 五个既有变体的 id、名称、文件名不变。

`QuantizedVariant` 新增 `revision: Int`（默认 1）与全局常量 `quantizerRevision = 2`。输出发生变化的三个变体（`floyd`、`atkinson`、`ostromoukhov`）与新变体的 `revision` 为 2，其余为 1。

库目录下新增边车文件 `quantizer-revision.txt`，内容是已应用的修订号。启动加载完成后执行 `invalidateOutdatedVariantImages()`：

1. 读边车文件。缺失或无法解析时按 **1** 处理，不能按 0：没有边车文件，说明库里的量化图全部出自写入边车文件之前的版本，也就是修订号 1 的量化器；按 0 处理会把修订号未变的标准量化、线稿填充也删掉重算。
2. 若它等于当前修订号，直接返回。
3. 否则对每个条目删除 `revision > 已应用修订号` 的变体文件。**不删除 `processed.png`，不改 `manifest.json`，不改选中状态。**
4. 清掉内存缓存里的变体图，把当前修订号写入边车文件。
5. 随后既有的 `regenerateMissingVariantImages()` 会把这些被删的文件按当前算法重算。

放在边车文件而不是 `manifest.json` 里，是因为清单是 `LibraryImage` 数组，加字段会改清单结构（项目文档明确不允许）。放在 `loadOnLaunch()` 里、`loadFromDisk()` 之后调用，保证库为空时也会写入边车文件（否则以后入库的图会在下一次启动时被误删一次）。

*备选*：给三个变体改文件名让旧图"自然缺失"——违反"存量文件名不改"的契约，否。

### 11. 数值约定

- 量化相关的新计算一律用 `Double`；工作缓冲从 `[Float]` 改为 `[Double]`。
- 字节 → `Double` 直接转换；误差权重先算 `Double(numerator) / Double(divisor)` 再乘误差。
- 调色板顺序固定为黑、白、黄、红、蓝、绿；最近色比较用严格小于（`<`），平局取顺序在前的。
- 所有取整为四舍五入、半数远离零（`Int((x).rounded())`）。

### 12. 测试策略

- 每个新行为至少一条单元测试，断言的是**确定的期望值**（附录 A），不是"性质成立"。合成小图（8×3、8×4、8×8 的纯色或简单图案）的期望输出以字母网格给出：`B` 黑、`W` 白、`Y` 黄、`R` 红、`U` 蓝、`G` 绿。
- 既有三条遍历 `allCases` 的用例不改断言；它们自动覆盖新增的 case。
- 测试辅助：在 `QuantizationAlgorithmTests` 里增加"用逐像素 RGB 构造图"与"把量化图读成字母行"两个私有函数（附录 B.7）。

## Risks / Trade-offs

- [升级后首次启动要重算每个条目的 3 个变体（后台）] → 只失效修订号变化的变体，不全量重算；复用既有补建机制，UI 无需改动。
- [Oklab 变体会把中灰判成红色] → 变体副标题标"实验"，说明文案写明"灰色可能偏红"；它存在的目的就是让用户在屏上对照。
- [色调映射的参数来自其他面板上的相机法实验] → 作为 `tonemap-floyd` 一个变体提供，不改变其他变体；参数集中在 `ToneMapping` 里便于调整。
- [`pow` 在不同 CPU / 系统上可能有末位差异] → 同一设备上重复执行确定；个别像素若恰在四舍五入边界，跨设备可能相差 1。`plain`、`lineart` 与所有默认选项的误差扩散核不含 `pow`，不受影响。若将来要求跨设备一致，可自实现 `pow`。
- [蛇形默认开启改变 `floyd`、`atkinson` 的输出] → 修订号机制保证旧图被重算；需要旧行为时把 `serpentine` 设为 `false`。
- [变体从 5 个增加到 15 个，入库时的量化耗时增加] → 全部在后台执行（既有约束）；Yliluoma 按颜色缓存计划，色调映射是逐像素的 O(W×H)。真机验证时记录耗时，超出预期再优化。
- [Yliluoma 的惩罚项是简化版] → 参数与公式集中在一处，后续可替换为作者的 RGBL 加权版本。
- [`Double` 替换 `[Float]` 可能改变既有误差扩散结果的末位] → 这三个变体的输出本来就要重算；`plain`、`lineart` 不经过工作缓冲的误差累加，字节级不变。

## Migration Plan

1. 合入后首次启动：边车文件缺失 → 删除 `floyd`、`atkinson`、`ostromoukhov` 的旧量化图 → 后台按新算法补建；新变体同批补建。成品图、选中状态、清单不变。
2. 若用户在重算完成前点击发送：补建完成前该卡片对应的文件缺失，走既有的"发送时发现缺失则补建"路径。
3. 回滚：还原提交即可。旧版本应用忽略边车文件；已按新算法生成的量化图是合法的六色图，用户点"重新量化全部"即可恢复旧算法的结果。

## Open Questions

- 是否在详情区给"实验"变体加角标或分组？不影响本变更的规格、方案与任务，可以在 UI 层单独决定。
- 是否为 Yliluoma 提供蓝噪声阈值矩阵选项？需要先生成并验证一张多色调色板可用的阈值矩阵（调研 14.3 开放问题 6）。
- 是否把"用面板实测色板做抖动"做成可配置项？取决于能否在 TodooCard 上完成相机法测量（调研 13 P1）。

---

## 附录 A：常量与期望值

### A.1 误差扩散核

`dx` 为沿扫描前进方向的列偏移（蛇形反向行取反），`dy` 为向下的行偏移，权重 = `numerator / divisor`。数值取自 `makew0rld/dither` v2 的 `error_diffusers.go`（MPL-2.0；这里只使用数值事实）。

| 核 | taps `(dx, dy, numerator)` | divisor | 权重之和 |
| --- | --- | --- | --- |
| `floydSteinberg` | (1,0,7) (−1,1,3) (0,1,5) (1,1,1) | 16 | 16 |
| `atkinson` | (1,0,1) (2,0,1) (−1,1,1) (0,1,1) (1,1,1) (0,2,1) | 8 | 6（有意丢弃 1/4 误差） |
| `jarvisJudiceNinke` | (1,0,7) (2,0,5) (−2,1,3) (−1,1,5) (0,1,7) (1,1,5) (2,1,3) (−2,2,1) (−1,2,3) (0,2,5) (1,2,3) (2,2,1) | 48 | 48 |
| `stucki` | (1,0,8) (2,0,4) (−2,1,2) (−1,1,4) (0,1,8) (1,1,4) (2,1,2) (−2,2,1) (−1,2,2) (0,2,4) (1,2,2) (2,2,1) | 42 | 42 |
| `burkes` | (1,0,8) (2,0,4) (−2,1,2) (−1,1,4) (0,1,8) (1,1,4) (2,1,2) | 32 | 32 |
| `sierra` | (1,0,5) (2,0,3) (−2,1,2) (−1,1,4) (0,1,5) (1,1,4) (2,1,2) (−1,2,2) (0,2,3) (1,2,2) | 32 | 32 |
| `sierraTwoRow` | (1,0,4) (2,0,3) (−2,1,1) (−1,1,2) (0,1,3) (1,1,2) (2,1,1) | 16 | 16 |
| `sierraLite` | (1,0,2) (−1,1,1) (0,1,1) | 4 | 4 |

`floydSteinberg` 与 `atkinson` 的数值与现有实现逐项相同。

### A.2 色彩数学常数

**sRGB（D65）→ XYZ**（输入为线性 sRGB）：

```
X = 0.4124564 R + 0.3575761 G + 0.1804375 B
Y = 0.2126729 R + 0.7151522 G + 0.0721750 B
Z = 0.0193339 R + 0.1191920 G + 0.9503041 B
```

**XYZ → 线性 sRGB**（上面矩阵的逆，取 7 位小数）：

```
R =  3.2404548 X − 1.5371389 Y − 0.4985315 Z
G = −0.9692664 X + 1.8760109 Y + 0.0415561 Z
B =  0.0556434 X − 0.2040259 Y + 1.0572252 Z
```

**CIELAB**（D65 参考白：Xn = 0.95047，Yn = 1，Zn = 1.08883；d = 6/29）：

```
f(t)   = t > d³ ? t^(1/3) : t / (3d²) + 4/29
L = 116 f(Y / Yn) − 16
a = 500 (f(X / Xn) − f(Y / Yn))
b = 200 (f(Y / Yn) − f(Z / Zn))
逆：fy = (L + 16) / 116，fx = fy + a / 500，fz = fy − b / 200
    finv(t) = t > d ? t³ : 3d² (t − 4/29)      →  (X, Y, Z) = (finv(fx) Xn, finv(fy) Yn, finv(fz) Zn)
```

**Oklab**（Björn Ottosson，2020-12-23；矩阵 2021-01-25 更新；输入为线性 sRGB）：

```
l = 0.4122214708 R + 0.5363325363 G + 0.0514459929 B
m = 0.2119034982 R + 0.6806995451 G + 0.1073969566 B
s = 0.0883024619 R + 0.2817188376 G + 0.6299787005 B
l′ = l^(1/3)，m′ = m^(1/3)，s′ = s^(1/3)
L = 0.2104542553 l′ + 0.7936177850 m′ − 0.0040720468 s′
a = 1.9779984951 l′ − 2.4285922050 m′ + 0.4505937099 s′
b = 0.0259040371 l′ + 0.7827717662 m′ − 0.8086757660 s′
```

**验证值**（容差 1e-4；由参考实现算出，并与 Oklab 页面给出的 XYZ 路径交叉核对一致）：

| sRGB | CIELAB (L, a, b) | Oklab (L, a, b) |
| --- | --- | --- |
| (255,255,255) | (100, 0, 0) | (1, 0, 0) |
| (0,0,0) | (0, 0, 0) | (0, 0, 0) |
| (255,0,0) 红 | (53.2408, 80.0925, 67.2032) | (0.627955, 0.224863, 0.125846) |
| (0,255,0) 绿 | (87.7347, −86.1827, 83.1793) | (0.866440, −0.233888, 0.179498) |
| (0,0,255) 蓝 | (32.2970, 79.1875, −107.8602) | (0.452014, −0.032457, −0.311528) |
| (255,255,0) 黄 | (97.1393, −21.5537, 94.4780) | (0.967983, −0.071369, 0.198570) |
| (128,128,128) | (53.5850, 0, 0) | (0.599871, 0, 0) |

Lab → sRGB 往返：六个调色板色与 (128,128,128)、(200,120,60) 都必须回到完全相同的字节。

`linearize`：0 → 0；0.04045 → 0.00313080；0.5 → 0.21404114；1 → 1。

### A.3 色调映射期望值（g = 1.25，k = 1.30）

| 输入 | 输出 |
| --- | --- |
| (0, 0, 0) | (0, 0, 0) |
| (255, 255, 255) | (255, 255, 255) |
| (119, 119, 119) | (119, 119, 119)（L\* ≈ 50，曲线定点） |
| (118, 118, 118) | (118, 118, 118) |
| (128, 128, 128) | (130, 130, 130) |
| (64, 64, 64) | (54, 54, 54) |
| (192, 192, 192) | (206, 206, 206) |
| (20, 20, 20) | (12, 12, 12) |
| (240, 240, 240) | (248, 248, 248) |
| (255, 0, 0) | (255, 0, 0) |
| (200, 120, 60) | (219, 118, 35) |
| (119, 60, 30) | (117, 44, 3) |

### A.4 Ostromoukhov 索引与期望输出

索引函数 `ostromoukhovCoefficientIndex(r:g:b:)`：

| 输入 (r, g, b) | 索引 | 表中该行的 (d1, d2, d3, sum) |
| --- | --- | --- |
| (0, 0, 0) | 0 | (13, 0, 5, 18) |
| (128, 128, 128) | 128 | (4, 1, 1, 6) |
| (128, 0, 0) | 38 | (337, 200, 247, 784) |
| (200, 200, 200) | 200 | (2311, 1880, 513, 4704) |
| (255, 255, 255) | 255 | (13, 0, 5, 18) |
| (300, 300, 300) | 255 | 钳位 |
| (−10, −10, −10) | 0 | 钳位 |

（表中 `(d1, d2, d3, sum)` 一列仅帮助理解，测试只断言索引值。）

**修正后**，8×4 纯灰 (64,64,64) 的输出（默认选项：蛇形）：

```
BBBBWBBB
BBWBBBWB
BWBBBWBB
BBBBWBBB
```

**修正前**（按误差亮度索引）同一输入的输出，用作反例，两者必须不同：

```
BBBBWBBB
BBWBBBWB
BWBBWBBB
BBWBBBWB
```

### A.5 其他期望输出网格

除特别说明，均使用默认选项（蛇形开启、RGB 度量、编码空间）。

**Floyd–Steinberg，8×4 纯灰 (128,128,128)**：

```
WBWBWBWB
BWBWBWBW
WBWBWBWB
BWBWBWBW
```

**蛇形镜像的判别图**：8×3，第 0 行与第 2 行是 (128,128,128)，第 1 行左 4 个像素是 (64,64,64)、右 4 个是 (192,192,192)；Floyd–Steinberg：

```
蛇形（默认）        逐行（serpentine = false）
WBWBWBWB            WBWBWBWB
BBBBWWWW            BBBBWWWW
WWBWBBBW            WBWWBBWB
```

**Atkinson，8×4 纯灰 (128,128,128)**：

```
WBBWWBBW
BBWWBBWW
WWBBWWBB
WBBWWBBW
```

**Jarvis–Judice–Ninke，8×4 纯灰 (128,128,128)**：

```
WBWBWBWB
BWBWBWBW
WBWBWBWB
WBBWBWBW
```

**Sierra、Stucki、Burkes，8×4 纯灰 (128,128,128)**（三者相同）：

```
WBWBWBWB
BWBWBWBW
WBWBWBWB
BWBWBWBW
```

**Ostromoukhov（修正后），8×4 纯灰 (128,128,128)**：

```
WBWBWBWB
BWBWBWBW
WBBWBWBW
BWBWBWBW
```

**线性光 + Floyd–Steinberg，8×8 纯灰 (128,128,128)**（12 个白、52 个黑）：

```
BBBBBBBB
BBWBWBWB
BBBBBBBB
BWBWBBWB
BBBBBWBB
WBBWBBBB
BBBBBWBB
BWBWBBBB
```

**三种度量下同一输入的 Floyd–Steinberg 输出**，8×4 纯色 (128,64,32)：

```
rgb（默认）          oklab               lab76
RBRBRBRB            RRRRRRRR            BRBWBRBR
GRGRGRGR            GUGUGUGR            BYRBRBWB
RBRURBRG            RRRRRRRR            BBWBYBRB
BWBYBYUR            RBGUGUGR            RBRBRBYR
```

**精确色保护**：8×3，底色 (128,128,128)，(x=3, y=1) 处放一个纯白像素；Floyd–Steinberg：

```
关闭                  开启
WBWBWBWB              WBWBWBWB
WBWWBWBW              BWBWBWBW
BWBWBWBW              WBWBWBWB
```

### A.6 Yliluoma

**8×8 Bayer 阈值矩阵**（`B[y mod 8][x mod 8]`，取值 0...63）：

```
 0 32  8 40  2 34 10 42
48 16 56 24 50 18 58 26
12 44  4 36 14 46  6 38
60 28 52 20 62 30 54 22
 3 35 11 43  1 33  9 41
51 19 59 27 49 17 57 25
15 47  7 39 13 45  5 37
63 31 55 23 61 29 53 21
```

**选色计划**（容差 1e-6；"颜色对"写成 `(第一种, 第二种)`）：

| 输入 | 颜色对 | t | 8×8 输出中第二种颜色的个数 |
| --- | --- | --- | --- |
| (128,128,128) | (黑, 白) | 0.501961 | 33（白） |
| (200,200,200) | (黑, 白) | 0.784314 | 51（白） |
| (64,64,64) | (黑, 白) | 0.250980 | 17（白） |
| (255,0,0) | (红, 红) | 0 | 0 |
| (0,0,0) | (黑, 黑) | 0 | 0 |
| (255,255,255) | (白, 白) | 0 | 0 |
| (128,64,32) | (红, 绿) | 0.334356 | 22（绿） |
| (90,60,30) | (黑, 黄) | 0.274997 | 18（黄） |
| (224,172,105) | (黄, 蓝) | 0.274353 | 18（蓝） |

**8×8 纯灰 (128,128,128) 的完整输出**：

```
WWWBWBWB
BWBWBWBW
WBWBWBWB
BWBWBWBW
WBWBWBWB
BWBWBWBW
WBWBWBWB
BWBWBWBW
```

### A.7 三种度量下的最近色（不含误差扩散，纯最近邻）

| 输入 | `rgb` | `oklab` | `lab76` |
| --- | --- | --- | --- |
| (128,128,128) | W | R | W |
| (64,64,64) | B | U | B |
| (200,200,200) | W | W | W |
| (128,64,32) | R | R | B |
| (224,172,105) | Y | Y | W |
| (40,40,160) | U | U | U |
| (0,128,0) | G | G | G |

### A.8 线性光下中灰的白点比例

线性光开启时，(128,128,128) 的线性亮度是 `linearize(128/255) ≈ 0.2158`，所以 8×8 纯灰的 Floyd–Steinberg 输出里白点应占约 22%（A.5 给出的网格是 12/64 ≈ 19%，在误差扩散的允许起伏内）；编码空间下则是各占一半。

---

## 附录 B：Swift 骨架

以下是关键代码的形状，用来消除歧义；命名与放置位置照此实现，循环体内不要改变运算顺序。

### B.1 类型与注册表条目

```swift
// MARK: - 误差扩散核（放在 QuantizationAlgorithm.swift）

/// 误差扩散核：一组 (列偏移, 行偏移, 权重分子) 与公共分母。
/// dx 为沿扫描前进方向的列偏移（蛇形的反向行会整体取反），dy 为向下的行偏移。
struct ErrorDiffusionKernel {
    let taps: [(dx: Int, dy: Int, numerator: Int)]
    let divisor: Int
}

/// 六色调色板，顺序即最近色平局时的优先级：黑、白、黄、红、蓝、绿。
enum Palette {
    static let sixColors: [(r: UInt8, g: UInt8, b: UInt8)] = [
        (0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0),
    ]
}
```

`QuantizationAlgorithm` 新增 7 个 case：`jarvisJudiceNinke`、`stucki`、`burkes`、`sierra`、`sierraTwoRow`、`sierraLite`、`yliluoma`，以及：

```swift
    /// 固定核的误差扩散算法返回其核；none / ostromoukhov / yliluoma 返回 nil。
    var fixedKernel: ErrorDiffusionKernel? {
        switch self {
        case .floydSteinberg:
            return ErrorDiffusionKernel(taps: [(1, 0, 7), (-1, 1, 3), (0, 1, 5), (1, 1, 1)], divisor: 16)
        case .atkinson:
            return ErrorDiffusionKernel(taps: [(1, 0, 1), (2, 0, 1), (-1, 1, 1), (0, 1, 1), (1, 1, 1), (0, 2, 1)], divisor: 8)
        case .jarvisJudiceNinke:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 7), (2, 0, 5),
                (-2, 1, 3), (-1, 1, 5), (0, 1, 7), (1, 1, 5), (2, 1, 3),
                (-2, 2, 1), (-1, 2, 3), (0, 2, 5), (1, 2, 3), (2, 2, 1),
            ], divisor: 48)
        case .stucki:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 8), (2, 0, 4),
                (-2, 1, 2), (-1, 1, 4), (0, 1, 8), (1, 1, 4), (2, 1, 2),
                (-2, 2, 1), (-1, 2, 2), (0, 2, 4), (1, 2, 2), (2, 2, 1),
            ], divisor: 42)
        case .burkes:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 8), (2, 0, 4),
                (-2, 1, 2), (-1, 1, 4), (0, 1, 8), (1, 1, 4), (2, 1, 2),
            ], divisor: 32)
        case .sierra:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 5), (2, 0, 3),
                (-2, 1, 2), (-1, 1, 4), (0, 1, 5), (1, 1, 4), (2, 1, 2),
                (-1, 2, 2), (0, 2, 3), (1, 2, 2),
            ], divisor: 32)
        case .sierraTwoRow:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 4), (2, 0, 3),
                (-2, 1, 1), (-1, 1, 2), (0, 1, 3), (1, 1, 2), (2, 1, 1),
            ], divisor: 16)
        case .sierraLite:
            return ErrorDiffusionKernel(taps: [(1, 0, 2), (-1, 1, 1), (0, 1, 1)], divisor: 4)
        case .none, .ostromoukhov, .yliluoma:
            return nil
        }
    }

    /// Ostromoukhov 系数表的索引：当前像素亮度（钳位到 0...255）的四舍五入值。
    static func ostromoukhovCoefficientIndex(r: Double, g: Double, b: Double) -> Int {
        let luma = 0.299 * r + 0.587 * g + 0.114 * b
        return Int((min(max(luma, 0), 255) / 255.0 * 255.0).rounded())
    }
```

选项类型：

```swift
/// 最近色的色彩度量。
enum ColorMetric: String, CaseIterable, Hashable, Sendable {
    /// 工作空间里的欧氏距离（既有行为）。
    case rgb
    /// Oklab 里的欧氏距离。
    case oklab
    /// CIELAB（D65）里的欧氏距离，即 ΔE76。
    case lab76
}

/// 色调映射前置：对明度施加 S 曲线并放大彩度。
struct ToneMapping: Hashable, Sendable {
    /// S 曲线指数；1 为恒等。
    var gamma: Double = 1.25
    /// a*、b* 的乘数；1 为恒等。
    var chromaMultiplier: Double = 1.30
}

/// 量化选项：变体的纯数据属性。默认值即既有行为（蛇形扫描除外，默认开启）。
struct QuantizationOptions: Hashable, Sendable {
    var serpentine: Bool = true
    var metric: ColorMetric = .rgb
    var linearLight: Bool = false
    var toneMapping: ToneMapping? = nil
    var preserveExactColors: Bool = false

    static let standard = QuantizationOptions()
}
```

`QuantizedVariant`：在现有属性后追加，并把手写初始化器换成带默认值的版本（既有 5 条注册表条目不用改）：

```swift
    /// 六色映射阶段使用的选项。
    let options: QuantizationOptions
    /// 量化器修订号：该变体的算法输出发生变化时 +1。
    let revision: Int
    /// 全局量化器修订号（历史最高）。算法输出变化时 +1，并同步提高受影响变体的 revision。
    static let quantizerRevision = 2

    init(id: String, name: String, subtitle: String, summary: String, isPlanned: Bool,
         fileName: String, algorithm: QuantizationAlgorithm, prePass: QuantizationPrePass,
         options: QuantizationOptions = .standard, revision: Int = 1) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.summary = summary
        self.isPlanned = isPlanned
        self.fileName = fileName
        self.algorithm = algorithm
        self.prePass = prePass
        self.options = options
        self.revision = revision
    }
```

注册表：`floyd`、`atkinson`、`ostromoukhov` 三条各追加参数 `revision: QuantizedVariant.quantizerRevision`；其余三条不动。在 `lineart` 之后追加：

| id | name | subtitle | summary | algorithm | prePass | options |
| --- | --- | --- | --- | --- | --- | --- |
| `jjn` | `Jarvis–Judice–Ninke` | `误差扩散抖动` | `12 邻域误差扩散核，适合照片类图像` | `.jarvisJudiceNinke` | `.identity` | 默认 |
| `stucki` | `Stucki` | `误差扩散抖动` | `12 邻域误差扩散核，适合照片类图像` | `.stucki` | `.identity` | 默认 |
| `burkes` | `Burkes` | `误差扩散抖动` | `7 邻域误差扩散核，适合照片类图像` | `.burkes` | `.identity` | 默认 |
| `sierra` | `Sierra` | `误差扩散抖动` | `10 邻域误差扩散核，适合照片类图像` | `.sierra` | `.identity` | 默认 |
| `yliluoma` | `Yliluoma 有序抖动` | `调色板混色` | `按 Bayer 阈值矩阵混合两种调色板色；每个像素只取决于自身颜色与位置` | `.yliluoma` | `.identity` | 默认 |
| `tonemap-floyd` | `色调映射 + Floyd–Steinberg` | `实验` | `抖动前用 S 曲线（g=1.25）提升对比并放大彩度（×1.30），适合照片；参数来自其他面板的实测` | `.floydSteinberg` | `.identity` | `QuantizationOptions(toneMapping: ToneMapping())` |
| `lab-floyd` | `Lab 距离 + Floyd–Steinberg` | `实验` | `最近色按 CIELAB 距离选取，用于在屏上对照不同色彩度量` | `.floydSteinberg` | `.identity` | `QuantizationOptions(metric: .lab76)` |
| `oklab-floyd` | `Oklab 距离 + Floyd–Steinberg` | `实验` | `最近色按 Oklab 距离选取，用于在屏上对照；灰色可能偏红` | `.floydSteinberg` | `.identity` | `QuantizationOptions(metric: .oklab)` |
| `linear-floyd` | `线性光 + Floyd–Steinberg` | `实验` | `在线性光空间扩散误差，保持平均亮度；用于在屏上对照` | `.floydSteinberg` | `.identity` | `QuantizationOptions(linearLight: true)` |
| `preserve-floyd` | `精确色保护 + Floyd–Steinberg` | `文字与线条` | `与调色板色完全相同的像素不参与抖动，保持文字、线条与二维码边缘干净` | `.floydSteinberg` | `.identity` | `QuantizationOptions(preserveExactColors: true)` |

十条都是 `isPlanned: false`、`fileName: "<id>.png"`、`revision: QuantizedVariant.quantizerRevision`。`options` 的写法：默认的省略该参数（或传 `.standard`）；其余只写要改的字段，成员都有默认值，例如 `options: QuantizationOptions(toneMapping: ToneMapping())`、`options: QuantizationOptions(metric: .lab76)`、`options: QuantizationOptions(linearLight: true)`、`options: QuantizationOptions(preserveExactColors: true)`。

### B.2 量化主循环（`ImageProcessor.swift`）

```swift
    /// 六色量化（可选的风格化前置 + 可选的色调映射前置 + 六色映射）。
    nonisolated static func computeQuantized(
        _ image: CGImage,
        algorithm: QuantizationAlgorithm,
        prePass: QuantizationPrePass = .identity,
        options: QuantizationOptions = .standard
    ) throws -> CGImage {
        // 1) 风格化前置：保持现有 switch 不变，得到 input
        // 2) 色调映射前置：options.toneMapping 非 nil 时 input = try applyToneMapping(input, options.toneMapping!)
        // 3) 读像素：保持现有方式，得到 rgba: [UInt8]（每像素 4 字节，alpha 恒为 255）
        // 4) 下标：
        //    algorithm == .yliluoma ? YliluomaDither.quantize(rgba, width: width, height: height)
        //                           : quantizeWithErrorDiffusion(rgba, width: width, height: height, algorithm: algorithm, options: options)
        // 5) 下标 → 输出 CGImage：输出字节 = Palette.sixColors[index] 的 (r, g, b, 255)，写法与现有代码相同
    }

    /// 逐像素量化：返回每个像素的调色板下标。
    nonisolated private static func quantizeWithErrorDiffusion(
        rgba: [UInt8], width: Int, height: Int,
        algorithm: QuantizationAlgorithm, options: QuantizationOptions
    ) -> [Int] {
        let count = width * height
        let palette = Palette.sixColors
        let metric = options.metric

        // 工作缓冲（线性光或编码空间）；original 是未经误差污染的初值，供受保护像素使用
        var working = [Double](repeating: 0, count: count * 3)
        var protected = [Bool](repeating: false, count: count)
        for i in 0..<count {
            for c in 0..<3 {
                let v = Double(rgba[i * 4 + c])
                working[i * 3 + c] = options.linearLight ? ColorMath.linearize(v / 255.0) : v
            }
            if options.preserveExactColors {
                protected[i] = palette.contains { $0.r == rgba[i * 4] && $0.g == rgba[i * 4 + 1] && $0.b == rgba[i * 4 + 2] }
            }
        }
        let original = working

        // 调色板在工作空间里的值，以及在度量空间里的坐标（各算一次）
        let paletteWorking: [Double] = palette.flatMap { p -> [Double] in
            let values = [Double(p.r), Double(p.g), Double(p.b)]
            return options.linearLight ? values.map { ColorMath.linearize($0 / 255.0) } : values
        }
        let palettePoints = (0..<palette.count).map { i in
            ColorMath.metricPoint(r: paletteWorking[i * 3], g: paletteWorking[i * 3 + 1], b: paletteWorking[i * 3 + 2], metric: metric)
        }
        let fixedKernel = algorithm.fixedKernel

        var output = [Int](repeating: 1, count: count)
        for y in 0..<height {
            let reversed = options.serpentine && y % 2 == 1
            let direction = reversed ? -1 : 1
            for step in 0..<width {
                let x = reversed ? width - 1 - step : step
                let i = y * width + x
                let base = i * 3
                let useOriginal = protected[i]
                // 受保护像素读未经误差污染的初值，其余像素读工作值
                let r = useOriginal ? original[base] : working[base]
                let g = useOriginal ? original[base + 1] : working[base + 1]
                let b = useOriginal ? original[base + 2] : working[base + 2]

                let chosen = nearestPaletteIndex(r: r, g: g, b: b, metric: metric, palettePoints: palettePoints)
                output[i] = chosen
                if algorithm == .none || useOriginal { continue }

                let er = r - paletteWorking[chosen * 3]
                let eg = g - paletteWorking[chosen * 3 + 1]
                let eb = b - paletteWorking[chosen * 3 + 2]

                // taps: (dx, dy, weight)
                let taps: [(dx: Int, dy: Int, weight: Double)]
                if let kernel = fixedKernel {
                    let divisor = Double(kernel.divisor)
                    taps = kernel.taps.map { ($0.dx, $0.dy, Double($0.numerator) / divisor) }
                } else {
                    let index = QuantizationAlgorithm.ostromoukhovCoefficientIndex(r: r, g: g, b: b)
                    let row = QuantizationAlgorithm.ostromoukhovCoefficients[index]
                    let sum = Double(row.sum)
                    taps = [(1, 0, Double(row.d1) / sum), (-1, 1, Double(row.d2) / sum), (0, 1, Double(row.d3) / sum)]
                }
                for tap in taps {
                    let nx = x + tap.dx * direction
                    let ny = y + tap.dy
                    guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                    let target = (ny * width + nx) * 3
                    working[target] += er * tap.weight
                    working[target + 1] += eg * tap.weight
                    working[target + 2] += eb * tap.weight
                }
            }
        }
        return output
    }

    /// 最近的调色板下标；平局取调色板顺序在前的。
    nonisolated private static func nearestPaletteIndex(
        r: Double, g: Double, b: Double, metric: ColorMetric, palettePoints: [(Double, Double, Double)]
    ) -> Int {
        let point = ColorMath.metricPoint(r: r, g: g, b: b, metric: metric)
        var best = 0
        var bestDistance = Double.greatestFiniteMagnitude
        for (i, p) in palettePoints.enumerated() {
            let dr = point.0 - p.0
            let dg = point.1 - p.1
            let db = point.2 - p.2
            let distance = dr * dr + dg * dg + db * db
            if distance < bestDistance {
                best = i
                bestDistance = distance
            }
        }
        return best
    }
```

循环体里不要引入数组整体复制（例如 `let source = useOriginal ? original : working`），逐通道按下标读取即可。

### B.3 色彩数学（`ColorMath`，放在 `QuantizationAlgorithm.swift`）

```swift
/// 纯函数色彩换算。所有输入输出都是 Double，编码空间为 [0, 1]，线性空间为 [0, 1]。
enum ColorMath {
    static func linearize(_ c: Double) -> Double {
        let a = abs(c)
        return copysign(a <= 0.04045 ? a / 12.92 : pow((a + 0.055) / 1.055, 2.4), c)
    }

    static func delinearize(_ c: Double) -> Double {
        let a = abs(c)
        return copysign(a <= 0.0031308 ? 12.92 * a : 1.055 * pow(a, 1.0 / 2.4) - 0.055, c)
    }

    static func linearSRGBToXYZ(r: Double, g: Double, b: Double) -> (x: Double, y: Double, z: Double) {
        (0.4124564 * r + 0.3575761 * g + 0.1804375 * b,
         0.2126729 * r + 0.7151522 * g + 0.0721750 * b,
         0.0193339 * r + 0.1191920 * g + 0.9503041 * b)
    }

    static func xyzToLinearSRGB(x: Double, y: Double, z: Double) -> (r: Double, g: Double, b: Double) {
        ( 3.2404548 * x - 1.5371389 * y - 0.4985315 * z,
         -0.9692664 * x + 1.8760109 * y + 0.0415561 * z,
          0.0556434 * x - 0.2040259 * y + 1.0572252 * z)
    }

    private static let delta = 6.0 / 29.0

    private static func labF(_ t: Double) -> Double {
        t > delta * delta * delta ? pow(t, 1.0 / 3.0) : t / (3 * delta * delta) + 4.0 / 29.0
    }

    static func xyzToLab(x: Double, y: Double, z: Double) -> (l: Double, a: Double, b: Double) {
        let fx = labF(x / 0.95047)
        let fy = labF(y)
        let fz = labF(z / 1.08883)
        return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))
    }

    private static func labFInverse(_ t: Double) -> Double {
        t > delta ? t * t * t : 3 * delta * delta * (t - 4.0 / 29.0)
    }

    static func labToXYZ(l: Double, a: Double, b: Double) -> (x: Double, y: Double, z: Double) {
        let fy = (l + 16) / 116
        let fx = fy + a / 500
        let fz = fy - b / 200
        return (labFInverse(fx) * 0.95047, labFInverse(fy), labFInverse(fz) * 1.08883)
    }

    static func linearSRGBToOklab(r: Double, g: Double, b: Double) -> (l: Double, a: Double, b: Double) {
        let l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
        let m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
        let s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
        let l_ = pow(l, 1.0 / 3.0)
        let m_ = pow(m, 1.0 / 3.0)
        let s_ = pow(s, 1.0 / 3.0)
        return (0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
                1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
                0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_)
    }

    /// 把一个工作值映射到度量空间。rgb 不做换算、不钳位；oklab / lab76 先钳位到 0...255 再换算。
    static func metricPoint(r: Double, g: Double, b: Double, metric: ColorMetric) -> (Double, Double, Double) {
        switch metric {
        case .rgb:
            return (r, g, b)
        case .oklab:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let o = linearSRGBToOklab(r: lr, g: lg, b: lb)
            return (o.l, o.a, o.b)
        case .lab76:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let lab = xyzToLab(x: linearSRGBToXYZ(r: lr, g: lg, b: lb).x, y: linearSRGBToXYZ(r: lr, g: lg, b: lb).y, z: linearSRGBToXYZ(r: lr, g: lg, b: lb).z)
            return (lab.l, lab.a, lab.b)
        }
    }
}
```

（`.lab76` 分支里把 `linearSRGBToXYZ` 调用三次只是骨架的省略写法，实现时调用一次存成元组再用。）

### B.4 色调映射（`ColorMath` + `ImageProcessor`）

```swift
    /// 色调映射后的字节值。
    static func toneMap(r: UInt8, g: UInt8, b: UInt8, gamma: Double, chromaMultiplier: Double) -> (UInt8, UInt8, UInt8) {
        let linear = (linearize(Double(r) / 255.0), linearize(Double(g) / 255.0), linearize(Double(b) / 255.0))
        let xyz = linearSRGBToXYZ(r: linear.0, g: linear.1, b: linear.2)
        let lab = xyzToLab(x: xyz.x, y: xyz.y, z: xyz.z)

        let t = min(max(lab.l / 100.0, 0.0), 1.0)
        let s: Double
        if t <= 0 {
            s = 0
        } else if t >= 1 {
            s = 1
        } else {
            let p = pow(t, gamma)
            s = p / (p + pow(1 - t, gamma))
        }
        let mapped = labToXYZ(l: 100 * s, a: lab.a * chromaMultiplier, b: lab.b * chromaMultiplier)
        let rgb = xyzToLinearSRGB(x: mapped.x, y: mapped.y, z: mapped.z)
        func toByte(_ c: Double) -> UInt8 {
            UInt8(max(0, min(255, Int((delinearize(min(max(c, 0.0), 1.0)) * 255.0).rounded()))))
        }
        return (toByte(rgb.r), toByte(rgb.g), toByte(rgb.b))
    }
```

`ImageProcessor.applyToneMapping(_:_:)`：用现有方式把输入图画到 8-bit RGBA 上下文并读出字节；对每个像素调用 `ColorMath.toneMap`；alpha 保持不变；再用现有写法（创建同尺寸上下文、`memcpy`、`makeImage`）生成并返回新图。

### B.5 Yliluoma（`YliluomaDither`，放在 `QuantizationAlgorithm.swift`）

```swift
/// Yliluoma 有序抖动（算法 1 的解析求比例版本，含颜色对差异惩罚项）。
enum YliluomaDither {
    /// 8×8 Bayer 阈值矩阵，按 [y % 8][x % 8] 取用，取值 0...63。
    static let bayer8: [[Int]] = [
        [ 0, 32,  8, 40,  2, 34, 10, 42],
        [48, 16, 56, 24, 50, 18, 58, 26],
        [12, 44,  4, 36, 14, 46,  6, 38],
        [60, 28, 52, 20, 62, 30, 54, 22],
        [ 3, 35, 11, 43,  1, 33,  9, 41],
        [51, 19, 59, 27, 49, 17, 57, 25],
        [15, 47,  7, 39, 13, 45,  5, 37],
        [63, 31, 55, 23, 61, 29, 53, 21],
    ]
    /// CCIR 601 亮度权重。
    private static let lumaWeights = [0.299, 0.587, 0.114]
    /// 调色板，已换算到 [0, 1]。
    private static let palette: [[Double]] = Palette.sixColors.map { [Double($0.r) / 255, Double($0.g) / 255, Double($0.b) / 255] }

    struct Plan: Equatable {
        let colorIndex1: Int
        let colorIndex2: Int
        let ratio: Double
    }

    static func threshold(x: Int, y: Int) -> Double {
        Double(bayer8[y % 8][x % 8]) / 64.0
    }

    /// 对一个编码 sRGB 颜色（0...255）求选色计划。
    static func makePlan(r: Double, g: Double, b: Double) -> Plan {
        let input = [r / 255.0, g / 255.0, b / 255.0]
        var best = Double.greatestFiniteMagnitude
        var plan = Plan(colorIndex1: 0, colorIndex2: 0, ratio: 0)
        for i1 in palette.indices {
            for i2 in i1..<palette.count {
                let c1 = palette[i1]
                let c2 = palette[i2]
                var numerator = 0.0
                var denominator = 0.0
                for c in 0..<3 where c2[c] != c1[c] {
                    numerator += lumaWeights[c] * (input[c] - c1[c]) / (c2[c] - c1[c])
                    denominator += lumaWeights[c]
                }
                let t = denominator == 0 ? 0.0 : min(max(numerator / denominator, 0.0), 1.0)
                var distanceToInput = 0.0
                var distanceBetweenPair = 0.0
                for c in 0..<3 {
                    let mixed = c1[c] + t * (c2[c] - c1[c])
                    distanceToInput += (input[c] - mixed) * (input[c] - mixed)
                    distanceBetweenPair += (c1[c] - c2[c]) * (c1[c] - c2[c])
                }
                let penalty = distanceToInput.squareRoot()
                    + 0.1 * distanceBetweenPair.squareRoot() * (abs(t - 0.5) + 0.5)
                if penalty < best {
                    best = penalty
                    plan = Plan(colorIndex1: i1, colorIndex2: i2, ratio: t)
                }
            }
        }
        return plan
    }

    /// 整图量化，返回每个像素的调色板下标。rgba 每像素 4 字节。
    static func quantize(rgba: [UInt8], width: Int, height: Int) -> [Int] {
        var cache: [UInt32: Plan] = [:]
        var output = [Int](repeating: 1, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                let i = y * width + x
                let r = rgba[i * 4], g = rgba[i * 4 + 1], b = rgba[i * 4 + 2]
                let key = UInt32(r) << 16 | UInt32(g) << 8 | UInt32(b)
                let plan: Plan
                if let cached = cache[key] {
                    plan = cached
                } else {
                    plan = makePlan(r: Double(r), g: Double(g), b: Double(b))
                    cache[key] = plan
                }
                output[i] = threshold(x: x, y: y) < plan.ratio ? plan.colorIndex2 : plan.colorIndex1
            }
        }
        return output
    }
}
```

### B.6 `ImageLibrary` 的两处改动

```swift
        // computeVariant：透传 options
            try ImageProcessor.computeQuantized(
                processed,
                algorithm: variant.algorithm,
                prePass: variant.prePass,
                options: variant.options
            )
```

```swift
    /// 库目录下记录"已应用的量化器修订号"的边车文件。
    private var quantizerRevisionURL: URL {
        directory.appendingPathComponent("quantizer-revision.txt")
    }

    /// 量化器修订号升高后，删除修订号高于已应用值的变体量化图（成品图、清单、选中状态不动），
    /// 随后由缺失补建机制按当前算法重算。
    func invalidateOutdatedVariantImages() {
        let current = QuantizedVariant.quantizerRevision
        let stored = (try? String(contentsOf: quantizerRevisionURL, encoding: .utf8))?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard stored != String(current) else { return }
        // 没有边车文件或内容无法解析：库里的量化图都出自修订号 1 的量化器。
        let applied = Int(stored ?? "") ?? 1
        for entry in entries {
            for variant in QuantizedVariant.implemented where variant.revision > applied {
                try? FileManager.default.removeItem(at: fileURL(for: entry, file: .variant(variant)))
            }
        }
        imageCache = imageCache.filter { entry in
            if case .variant = entry.key.file { return false }
            return true
        }
        try? String(current).write(to: quantizerRevisionURL, atomically: true, encoding: .utf8)
        logger.info("量化器修订号 \(applied, privacy: .public) -> \(current, privacy: .public)：已清除受影响变体的旧量化图")
    }
```

调用点：`loadOnLaunch()` 里 `loadFromDisk()` 之后、启动补建的 `Task` 之前。

### B.7 测试辅助（加到 `QuantizationAlgorithmTests.swift`）

```swift
    /// 用逐像素的 RGB 构造 8-bit RGBA 图；pixels 按行优先排列，长度必须等于 width × height。
    private func makeCGImage(width: Int, height: Int, pixels: [(UInt8, UInt8, UInt8)]) throws -> CGImage {
        XCTAssertEqual(pixels.count, width * height)
        let context = try XCTUnwrap(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        var bytes = [UInt8]()
        bytes.reserveCapacity(pixels.count * 4)
        for p in pixels { bytes += [p.0, p.1, p.2, 255] }
        bytes.withUnsafeBytes { buffer in
            _ = context.data?.copyMemory(from: buffer.baseAddress!, byteCount: buffer.count)
        }
        return try XCTUnwrap(context.makeImage())
    }

    /// 调色板色对应的字母（B 黑、W 白、Y 黄、R 红、U 蓝、G 绿）；不是这六种颜色时返回 nil。
    private func paletteLetter(_ r: UInt8, _ g: UInt8, _ b: UInt8) -> Character? {
        switch (r, g, b) {
        case (0, 0, 0): return "B"
        case (255, 255, 255): return "W"
        case (255, 255, 0): return "Y"
        case (255, 0, 0): return "R"
        case (0, 0, 255): return "U"
        case (0, 255, 0): return "G"
        default: return nil
        }
    }

    /// 把量化图读成若干行字母（B 黑、W 白、Y 黄、R 红、U 蓝、G 绿）。
    private func letters(_ image: CGImage) throws -> [String] {
        let bytes = try pixelBytes(image)
        var rows: [String] = []
        for y in 0..<image.height {
            var row = ""
            for x in 0..<image.width {
                let o = (y * image.width + x) * 4
                let color = (bytes[o], bytes[o + 1], bytes[o + 2])
                let letter = try XCTUnwrap(
                    paletteLetter(color.0, color.1, color.2), "像素 (\(x), \(y)) 不是调色板色 \(color)"
                )
                row.append(letter)
            }
            rows.append(row)
        }
        return rows
    }
```

不要把 `paletteLetter` 写成以 `(UInt8, UInt8, UInt8)` 为键的字典：元组不遵循 `Hashable`，不能做字典键，那样写无法编译。

关于行序：位图内存的第一行就是图像最上面的一行。`makeCGImage` 是直接把字节写进上下文的内存，`pixelBytes(_:)` 是把图原样绘制到新上下文再读出来，两处都不发生上下翻转。所以 `pixels[0..<width]` 是图像的第一行，`letters(_:)` 返回的第一个字符串也是第一行，与附录 A 里按行写出的期望网格一一对应。
