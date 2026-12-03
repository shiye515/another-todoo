# Tasks

实现约定：

- 三处改动全部在 `ImageProcessor.quantizeWithErrorDiffusion` 函数体内，等价性论证见 design.md 决策 1–3；照改，不要顺手改其他行为。
- macOS 测试命令：`xcodebuild test -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`（下称"macOS 全量测试"）。
- 每个任务完成后，macOS 全量测试都应当是全绿的（57 用例 0 失败，断言不改）。

## 1. 基准与实现

- [x] 1.1 改前基准：临时用例 `testZZHotLoopBenchmarkTemp`（528×792 合成渐变图；stucki / floyd / preserve-floyd，热身后 5 次取最优；Debug 配置），改前数据记入 `outputs/.plans/optimize-quantization-hot-loop.benchmark.log`（改前：stucki 1020.7ms、floyd 734.4ms、preserve-floyd 877.0ms）
- [x] 1.2 按 design 决策 1 外提 `diffusionTaps`（像素循环外一次计算，循环内 `guard !diffusionTaps.isEmpty`）
- [x] 1.3 按 design 决策 2 把 `preserveExactColors` 判定改为预计算 `Set<UInt32>`（RGB 打包 key）查表
- [x] 1.4 按 design 决策 3 把 `original` 改为 `options.preserveExactColors ? working : []`

## 2. 验证

- [x] 2.1 改后基准：同一临时用例取改后数据，与改前对比记入基准日志（`outputs/.plans/optimize-quantization-hot-loop.benchmark.log`：stucki 1020.7→808.4ms、floyd 734.4→628.6ms、preserve-floyd 877.0→645.1ms，Debug 配置）；临时用例已删除（未入库）
- [x] 2.2 macOS 全量测试全绿（57 用例 0 失败，断言不改）；`openspec validate optimize-quantization-hot-loop` 通过
