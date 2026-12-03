# Tasks

实现约定：

- 排版模型、渲染管线、Swift 骨架与期望值都在 `design.md`：附录 A 是期望值表，附录 B 是骨架。照抄，不要"顺手优化"排版公式与阈值。实现结果与期望不一致时，先怀疑实现。
- 共享源码放 `macos/Services/TextImageGenerator.swift`（iOS 自动获得）；UI 面板按平台各自实现；**允许新增源文件**（本变更需要），新增/删除文件后两个工程都要 `xcodegen generate`。
- macOS 测试命令：`xcodebuild -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`（下称"macOS 全量测试"）。
- 每个任务完成后，macOS 全量测试都应当是全绿的；**不要自动运行 iOS 端到端测试**（单元测试与构建即可，端到端仅用户明确要求时跑）。
- 不要提交；实现完成后等用户确认。

## 1. 字体资源与排版引擎

- [ ] 1.1 两个 `project.yml` 为 macOS / iOS target 各加字体资源 `docs/LongCang-Regular.ttf`（bundle resources）；`xcodegen generate` 后验证：构建通过，`Bundle.main.url(forResource: "LongCang-Regular", withExtension: "ttf")` 非 nil（写在临时验证或 1.3 的守卫用例里）
- [ ] 1.2 新增 `macos/Services/TextImageGenerator.swift`：按 design.md 附录 B.1/B.2 实现 `TextImageGenerator`、`bestFontSize(for:)`（含分段约束与 16px 下限）；本任务先不实现渲染；验证：构建通过
- [ ] 1.3 新增 `macos/Tests/TextImageLayoutTests.swift`：`testFontSizeTable`（附录 A.1 的 N=1/4/10/100/1000/1457/1458/2000 八行）、`testLayoutYouHaoShiJie`（附录 A.2 四格坐标与字号 190）、`testLayoutNewlineColumns`（附录 A.3 两列右起、字号 248）、`testLayoutTruncatesOverflow`（附录 A.4：2000 字 → 1457 字 + truncated 543）、`testNewlineNeverCountedAsTruncated`（"你好\n"结尾的换行符不产生截断计数）、`testLayoutStaysInSafeArea`（全部格子 min x ≥ 16、min y ≥ 16、x+f ≤ 512、y+f ≤ 776）；验证：六条用例通过，macOS 全量测试全绿

## 2. 渲染管线

- [ ] 2.1 在 `TextImageGenerator` 追加 `render(text:foreground:background:)`（附录 B.4：字体加载、2× 灰度 mask、安全区 clip、逐字 Core Text 绘制、2×2 均值 0.5 阈值二值化、逐像素前景/背景映射）；`Palette` 色值直接取自 `Palette.sixColors` 的语义（黑/白/黄/红/蓝/绿），UI 传入的 foreground/background 均为调色板 RGB；验证：构建通过
- [ ] 2.2 新增 `macos/Tests/TextImageRenderTests.swift`：`testOutputContainsOnlyTwoColors`（"你好"白底黑字 → 全图像素 ∈ {黑, 白} 两色且黑像素至少 1 个）、`testMarginsArePureBackground`（四周 16px 环全为背景色）、`testRenderIsDeterministic`（同输入两次渲染逐字节一致）、`testEmptyTextThrows`（空文本抛 `emptyText`）、`testSameColorsThrows`（前景=背景抛 `sameColors`）、`testOutputSize`（528×792）；验证：六条用例通过，macOS 全量测试全绿

## 3. macOS 入口与面板

- [ ] 3.1 图片页"添加图片"旁新增"生文字图"按钮，打开 `macos/Views/TextImageSheetView.swift`：多行文本编辑器 + 背景/前景两行 6 色板（`Palette.sixColors` 驱动，accessibility 名 黑/白/黄/红/蓝/绿）+ 默认白底黑字 + 自动字号与截断提示 + "生成并入库"（颜色相同或文本为空时禁用）；确认后调 `ImageLibrary.add(displayName: "文字图·<yyyyMMdd-HHmmss>", processedCGImage: 生成图, configuration: .todooCard528x792)`；验证：macOS 构建通过，手动在 App 里生成一张文字图入库成功、12 个变体出现
- [ ] 3.2 iOS 侧 `ios/Views/` 新增同构面板与入口（`ImageLibraryView` 加"生文字图"）；验证：iOS 构建通过

## 4. 文档与整体验证

- [ ] 4.1 更新 `README.md`：功能清单加"生文字图（龙藏体竖排，右起左行，背景/前景六色可选）"一条；"运行测试"行的用例数改为实际数量；验证：能搜到"生文字图"，用例数与测试输出一致
- [ ] 4.2 macOS 全量测试全绿（记录用例总数与失败数）；iOS 构建通过：`xcodebuild -project ios/TodooCardIOS.xcodeproj -scheme TodooCardIOS -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`
- [ ] 4.3 真机走查（手动）：手机入库一张文字图并发送到卡片——对照排版（竖排、右起左行、边距）、笔画是否断笔（不满意调 design.md 决策 3 的 S/阈值单点常量）、设备实显与预览一致性；记录观感结论
