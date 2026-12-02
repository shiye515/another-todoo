# Tasks

实现约定（适用于全部任务）：

- 常数、公式、Swift 骨架与期望值都在 `design.md`：附录 A 是常量与期望值，附录 B 是 Swift 骨架。照抄，不要另行推导或"顺手优化"公式与比较规则。实现结果与期望不一致时，先怀疑实现。
- 不新增源文件；不改存量变体的 id 与文件名；不动传输、裁剪、设备页与 UI 布局。
- macOS 测试命令：`xcodebuild -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`（下称"macOS 全量测试"）。
- 每个任务完成后，macOS 全量测试都应当是全绿的。

## 1. 度量与距离函数

- [x] 1.1 在 `macos/Services/QuantizationAlgorithm.swift` 给 `ColorMetric` 追加 `lch`、`oklch` 两个 case（附录 B.1），并在 `ColorMath.metricPoint` 追加两个分支（附录 B.2，`atan2` 来自 Foundation）；在 `QuantizationAlgorithm.swift` 的 `ColorMath` 内追加 `metricDistance(metric:p:q:)`（附录 B.3）；验证：构建通过
- [x] 1.2 在 `QuantizationAlgorithmTests.swift` 的 `testColorMathVectors` 向量表加 `lch` / `oklch` 两列期望值（附录 A.1）：全部 7 行断言 L 与 C，仅 (255,0,0)、(0,255,0)、(0,0,255)、(255,255,0) 四行断言 H（中性色 C≈0，H 数值不定，不断言），容差 1e-4；验证：用例通过，macOS 全量测试全绿
- [x] 1.3 在 `ImageProcessor.swift` 按 附录 B.4 改造 `nearestPaletteIndex`（增加 `metric` 参数，逐点调用 `ColorMath.metricDistance`）；验证：构建通过，macOS 全量测试全绿（rgb / oklab / lab76 既有断言不改直接通过——开方比较与平方比较在选择结果上等价）

## 2. 变体注册表与测试

- [x] 2.1 在 `macos/Models/QuantizedVariant.swift` 的 plain 条目之后按附录 B.5 插入 `lch-nearest`、`oklch-nearest` 两条（其余条目顺序不动）；在 `QuantizedVariantTests.swift` 的 `testNewVariantsAreRegistered` 与 `testRevisions` 的 `newIDs` 里加入两个新 id，`implemented.count` 断言改为 12；验证：两条用例通过，`testVariantFileAndAlgorithmMapping` 等既有用例不改断言通过
- [x] 2.2 在 `QuantizationAlgorithmTests.swift` 的 `testNearestColourPerMetric` 表扩为 5 列（附录 A.3），加 `try letter(.lch)` 与 `try letter(.oklch)` 断言；新增 `testHueAwareNearestColour`：1×1 图 (0, 119, 68) 用 `.none` + `QuantizationOptions(metric: .lch)` 量化，断言输出字母为 `B`；验证：用例通过，macOS 全量测试全绿

## 3. 文档与整体验证

- [x] 3.1 更新 `README.md`：量化预览清单把 "Lab / Oklab 距离量化（实验，无抖动）" 一行扩为 "Lab / LCh / Oklab / Oklch 距离量化（实验，无抖动）：最近色按感知距离（含色相）选取，在屏对照色彩度量；Oklab 灰色可能偏红"；"运行测试"行的用例数改成实际数量；验证：能搜到 `LCh`，用例数与测试输出一致
- [x] 3.2 更新 `docs/image-page-ui-design.html`：`ALGORITHMS` 数组在 plain 之后按同样字段形状插入 `lch-nearest`、`oklch-nearest` 两条（`id` / `name` / `sub` / `note` 取自 design.md 附录 B.5）；不改该文件其他内容；验证：浏览器打开该文件，标准量化卡片之后出现两张新卡片，点击可选中
- [x] 3.3 更新 `docs/ai-image-quantization-prompts.md`：第 5 节第 3 步里 "Lab / Oklab 距离量化" 一行扩为含 LCh / Oklch 的四种距离量化说法（LCh/Oklch 按色相感知距离选色）；验证：能搜到 `LCh`
- [x] 3.4 macOS 全量测试全绿（记录用例总数与失败数）；iOS 目标构建通过：`xcodebuild -project ios/TodooCardIOS.xcodeproj -scheme TodooCardIOS -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`
- [ ] 3.5 真机走查（手动）：入库一张照片，查看 LCh / Oklch 距离量化与 Lab / Oklab 距离量化的差异（色相感知 vs 直角坐标），并对照标准量化；记录入库量化耗时变化
