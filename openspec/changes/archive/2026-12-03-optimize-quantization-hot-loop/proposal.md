# Proposal

## Why

`ImageProcessor.quantizeWithErrorDiffusion` 的像素级内层循环里有两处逐像素重建的循环不变量（见 code review 结论 1）：

- **taps 数组逐像素重建**：`kernel.taps.map { … }` 在每个扩散像素上重新分配一个 `[(dx, dy, weight)]` 数组并逐项换算权重。taps 只依赖算法核，与像素无关；528×792 = 418,176 像素 × Stucki 12 邻域 ≈ 每张图 500 万次元组构造、41.8 万次数组分配，纯浪费。注册表 12 个变体中 6 个走此路径（floyd / atkinson / stucki / tonemap / linear / preserve）。
- **`preserveExactColors` 逐像素 `palette.contains`**：每像素对 6 个调色板色做闭包内元组逐项比较（41.8 万 × ≤6 次）。打包 RGB 为 `UInt32` key 后用 `Set` 一次查找即得，仓库内已有同键型先例（`YliluomaDither` 的 `cache: [UInt32: Plan]`、`encodeControllerPayload` 的 `key` 打包）。

附带：`let original = working` 在 `preserveExactColors` 关闭时也保留一份写时复制缓冲（首次扩散即触发 10MB 级复制），而关闭该选项时没有任何像素会读它——改为条件保留。

改前基准（Debug 配置，528×792 渐变图，5 次取最优，`outputs/.plans/optimize-quantization-hot-loop.benchmark.log`）：stucki 1020.7ms、floyd 734.4ms、preserve-floyd 877.0ms——单变体单图已接近 1 秒，每张图入库要跑 6 个误差扩散变体。

## What Changes

三处改动，全部在 `quantizeWithErrorDiffusion` 单函数内，**行为零变化**（逐条等价性论证见 design.md）：

- taps 权重表提升到像素循环外，每量化调用只算一次（与 `palettePoints` 同层）；循环内改为 `guard !diffusionTaps.isEmpty else { continue }` + 遍历预计算表。
- `preserveExactColors` 的受保护判定改为预计算的 `Set<UInt32>`（RGB 打包 key）查表。
- `original` 仅在 `preserveExactColors` 开启时保留副本；关闭时不再持有（省去首次扩散的整缓冲复制）。

不改任何输出：既有 57 个用例（含 `plain` 字节级回归、各核网格、精确色保护场景）不改断言直接锁定。

## Capabilities

### New Capabilities

（无。）

### Modified Capabilities

（无——纯内部性能重构，无规格级行为变化，故 `skip_specs: true`。）

## Impact

- `macos/Services/ImageProcessor.swift`：仅 `quantizeWithErrorDiffusion` 函数体。
- 不新增文件；不改注册表、选项语义、输出字节；iOS 共享源文件自动获得。
- 基准前后数据记录于 `outputs/.plans/optimize-quantization-hot-loop.benchmark.log`（不入库）。
