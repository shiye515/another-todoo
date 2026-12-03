# Tasks

实现约定：

- 常量结构、替换代码与等价性论证都在 design.md：决策 1–3 照抄，不要顺手改方向校准、半字节打包或其他任何行为。实现结果与期望不一致时，先怀疑实现。
- 不新增源文件；`Palette.sixColors` 不动；`testSolidColorsMapToPaletteCodes` 的字面期望不动。
- macOS 测试命令：`xcodebuild test -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`（下称"macOS 全量测试"）。
- 每个任务完成后，macOS 全量测试都应当是全绿的。
- 备注：上一变更（optimize-quantization-hot-loop）的实现在工作区尚未提交；本变更开始前先提交它，两变更的 diff 不得混在同一次提交里。

## 1. 守卫先行与派生结构

- [ ] 1.1 新增 `ImageProcessor.payloadDeviceCodes` 与 `payloadPalette` 静态成员（design 决策 1，照抄）；在 `ControllerPayloadTests.swift` 新增 `testPayloadPaletteDerivation`（design 决策 3 的字面期望表）；验证：新用例通过（当前两表一致，守卫在切换前立起来），macOS 全量测试全绿
- [ ] 1.2 把 `encodeControllerPayload` 的四元组调色板字面量与自带匹配循环替换为 `Self.payloadPalette` + `nearestPaletteIndex(.rgb)`（design 决策 2 照抄）；验证：3 个 payload 用例（含全图字节级方向 oracle）不改断言通过，macOS 全量测试全绿
- [ ] 1.3 把 `testMatchesReferenceOrientationPipeline` 的本地调色板副本改为 `ImageProcessor.payloadPalette`（`testSolidColorsMapToPaletteCodes` 不动）；验证：用例不改断言通过，macOS 全量测试全绿（58 用例 0 失败）

## 2. 文档与整体验证

- [ ] 2.1 更新 `README.md`："运行测试"行的用例数 57 → 58；验证：与测试输出一致
- [ ] 2.2 macOS 全量测试全绿（记录用例总数与失败数）；iOS 目标构建通过：`xcodebuild -project ios/TodooCardIOS.xcodeproj -scheme TodooCardIOS -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`
