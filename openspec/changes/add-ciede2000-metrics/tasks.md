# Tasks

实现约定（适用于全部任务）：

- 常数、公式、Swift 骨架与期望值都在 `design.md`：附录 A 是常量与期望值，附录 B 是 Swift 骨架。照抄，不要另行推导或"顺手优化"公式与比较规则。实现结果与期望不一致时，先怀疑实现。
- 不新增源文件；不改存量变体的 id 与文件名；不动传输、裁剪、设备页与 UI 布局。
- macOS 测试命令：`xcodebuild -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`（下称"macOS 全量测试"）。
- 每个任务完成后，macOS 全量测试都应当是全绿的。
- **域有效性是已知限制**（design 决策 4）：CIEDE2000 只对小色差有效，本调色板差色上结果不代表感知。不要试图"修正"它，也不要在摘要/文档里把它说成更准的度量。

## 1. 度量与距离函数

- [x] 1.1 在 `macos/Services/QuantizationAlgorithm.swift` 给 `ColorMetric` 追加 `lch2000`、`oklch2000` 两个 case，并删除 `lch`、`oklch`（附录 B.1）；把 `ColorMath.metricPoint` 的 `.lab76` / `.oklab` 分支扩为 `.lch2000, .lab76` / `.oklch2000, .oklab`，删除两个极坐标分支（附录 B.2）；在 `ColorMath` 内追加 `ciede2000(_:_:)`（附录 B.3）；验证：构建通过
- [x] 1.2 新增 `testCiede2000AgainstOfficialTestData`：把 design 附录 A.1 / 参考实现 `OFFICIAL` 的 34 对 (L₁a₁b₁, L₂a₂b₂, ΔE00) 内嵌为常量，逐对 `XCTAssertEqual(ciede2000(a, b), expected, accuracy: 1e-4)`；验证：用例通过（这是锁定公式正确性的关键回归，公式被改动即失败），macOS 全量测试全绿
- [x] 1.3 在 `ColorMath.metricDistance` 新增 `case .lch2000, .oklch2000: return ciede2000(p, q)`，删除简式色相分支（附录 B.4）；验证：构建通过，macOS 全量测试全绿

## 2. 变体注册表与测试

- [x] 2.1 在 `macos/Models/QuantizedVariant.swift` 按附录 B.5 与决策 6 插入两条：`lch2000-nearest`、`oklch2000-nearest` 紧跟 plain 之后；删除 `lch-nearest`、`oklch-nearest` 两条（其余条目顺序不动）；在 `QuantizedVariantTests.swift` 的 `testNewVariantsAreRegistered` 与 `testRevisions` 的 `newIDs` 里加入两个新 id、移除两个简式 id，`implemented.count` 断言仍为 12；验证：两条用例通过，`testVariantFileAndAlgorithmMapping` 等既有用例不改断言通过
- [x] 2.2 在 `QuantizationAlgorithmTests.swift` 的 `testNearestColourPerMetric` 表改为 5 列（附录 A.3，lch2000 / oklch2000 两列与 `try letter(.lch2000)` / `try letter(.oklch2000)` 断言）；`testColorMathVectors` 去掉 lch/oklch 两列；删除 `testHueAwareNearestColour`；新增 `testCiede2000PaletteDistances`：断言附录 A.5 的距离值（容差 1e-4，覆盖 A.5 全部 8 行 × 6 调色板色）；新增 `testCiede2000HueWrapDiscriminant`：1×1 图 (0, 119, 68) 用 `.none` + `QuantizationOptions(metric: .lch2000)` 量化，断言输出字母为 `B`（附录 A.6）；验证：用例通过，macOS 全量测试全绿（57 用例 0 失败）

## 3. 文档与整体验证

- [ ] 3.1 更新 `README.md`：量化预览清单移除 LCh / Oklch 距离量化、加入 CIEDE2000 两变体，并写明域有效性限制（"CIEDE2000 仅对小色差有效，oklch 版本为非标准扩展，差色上结果不代表感知"）；"运行测试"行的用例数改成实际数量；验证：能搜到 `CIEDE2000`，用例数与测试输出一致
- [ ] 3.2 更新 `docs/image-page-ui-design.html`：`ALGORITHMS` 数组按决策 6 删除 `lch-nearest` / `oklch-nearest`、在 plain 之后插 `lch2000-nearest`、`oklch2000-nearest`（`id` / `name` / `sub` / `note` 取自附录 B.5 与决策 6）；不改该文件其他内容；验证：浏览器打开该文件，标准量化卡片之后出现 CIEDE2000 与 Oklch+CIEDE2000 卡片，LCh / Oklch 卡片已消失，点击可选中
- [ ] 3.3 更新 `docs/ai-image-quantization-prompts.md`：第 5 节第 3 步里距离量化说法改为两个 CIEDE2000 变体（含 Lab / Oklab），并标注域有效性限制与非标准扩展；验证：能搜到 `CIEDE2000`
- [x] 3.4 macOS 全量测试全绿（57 用例 0 失败）；iOS 目标构建通过：`xcodebuild -project ios/TodooCardIOS.xcodeproj -scheme TodooCardIOS -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`（注：iOS 构建在删除 lch/oklch 之前完成，3.x 收尾后需重新构建确认）

## 4. 真机走查（手动）

- [ ] 4.1 入库一张照片，查看 CIEDE2000 / Oklch+CIEDE2000 距离量化与 Lab / Oklab 距离量化的差异，并对照标准量化；记录入库量化耗时变化（CIEDE2000 每像素约 6 次 ΔE00，关注大图是否可接受——若不可接受，后续可加同色查表缓存，本次不做）。预期看到决策 4 描述的差色失效（中灰偏红、暖褐判黄），记录在案作为对照实验结论。