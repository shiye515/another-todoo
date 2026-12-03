# Tasks

实现约定：

- 结构与常量在 `design.md`：决策 1–4 照抄。矫正**只**走显示路径（`previewImage`），`image(for:file:)` 与 payload 路径绝不触碰；实现结果与期望不一致时，先怀疑实现。
- 不改量化主循环、注册表、持久化、传输；既有 61 用例不改断言。
- macOS 测试命令：`xcodebuild test -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`（下称"macOS 全量测试"）。
- 每个任务完成后，macOS 全量测试都应当是全绿的。

## 1. 校准表与矫正函数

- [x] 1.1 在 `QuantizationAlgorithm.swift` 的 `Palette` 新增 `displayColors` 校准表（design 决策 1 照抄；决策 1 已含附录 A 实拍值，故直接写实测值而非占位值）；在 `ImageProcessor` 新增 `applyDisplayColorCorrection(_:)`（design 决策 2 照抄：精确命中 6 色映射、其余透传、alpha 不动）；验证：构建通过
- [x] 1.2 新增矫正契约测试（design 决策 5 的 1–3：6 色映射逐项、黑/白恒等、非调色板像素透传、校准表长度与恒等约束）；验证：新用例通过，macOS 全量测试全绿（64 用例 0 失败）

## 2. 显示路径切换

- [x] 2.1 在 `ImageLibrary` 新增 `previewImage(for:file:)`（矫正 + 独立 `previewCache`，注释明确"发送/持久化继续用 image(for:file:)"）；把四个显示点切换到 `previewImage`：macOS `ImageDetailView` 变体图块、`ImageView` 缩略图、iOS `ImageDetailView` 变体图块、`ImageLibraryView` 缩略图（成品图 `.processed` 显示点不动）；验证：构建通过（macOS + iOS），macOS 全量测试全绿（payload 回归用例不改断言通过）

## 3. 标定与文档

- [x] 3.1 实拍标定（已完成，design 附录 A 有实测值）：把附录 A 的四个目标显示色照抄进 `Palette.displayColors`（黄 (255,255,97)、红 (192,51,35)、蓝 (46,87,196)、绿 (117,138,127)，顺序按 `sixColors`：黑/白/黄/红/蓝/绿）；验证：常量与附录 A 一致，macOS 全量测试全绿
- [x] 3.2 更新 `README.md`：量化预览说明补一句"预览显示硬件近似色（黑白恒等，四色按标定表）"；"运行测试"行用例数改为实际数量；验证：能搜到"近似色"，用例数与测试输出一致

## 4. 整体验证

- [x] 4.1 macOS 全量测试全绿（64 用例 0 失败，含 payload 字节级回归不改断言）；iOS 目标构建通过：`xcodebuild -project ios/TodooCardIOS.xcodeproj -scheme TodooCardIOS -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`
- [x] 4.2 真机对照走查（必须，显示效果只能肉眼/照片验证）：同一量化图在 app 预览与设备实显并排对照（重点看黄/绿/红/蓝与黑白），色差可接受后记录结论；若不可接受，重做 3.1 标定（单点常量改动）