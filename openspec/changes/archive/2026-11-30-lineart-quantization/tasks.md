# Tasks

## 1. 量化管线分层

- [x] 1.1 重构 `QuantizationAlgorithm`：变体生成拆为「prePass 前置 + 抖动核」两段，既有 none/floydSteinberg/atkinson/ostromoukhov 以恒等前置接入；验证：既有确定性/字节级回归测试不改断言直接通过
- [x] 1.2 `QuantizedVariant.registry` 追加 `lineart` 变体（线稿填充，前置 = 线稿提取，抖动核 = 无）；验证：单元测试——新条目入库即含 lineart 变体文件、既有条目（无 lineart.png）启动自愈自动补建、重新生成/重新量化全部覆盖 lineart 副本

## 2. 线稿+纯色填充算法实现

- [x] 2.1 新建 `macos/Services/LineArtQuantizer.swift` 纯 Swift 流水线：双边滤波平滑 → Sobel 梯度幅值 + 非极大值抑制 + 双阈值滞后连接 → 3×3 闭运算 + 膨胀（线宽 ≥2px）→ 非边缘掩码连通域标记（BFS）→ 逐通道中位色平涂 → 线稿黑覆盖 → 六色最近邻（无抖动）；参数以 `Parameters` 集中定义并附调优注释；nonisolated 确定性纯函数
- [x] 2.2 线稿算法单元测试：确定性（同输入字节一致）、强边缘像素输出黑色、输出仅含六色、封闭同质区域平涂无噪点、1px 线条输入膨胀后仍可见；测试通过
- [x] 2.3 图形样本（Logo/海报）人工成像检查与照片样本调参；按结论微调集中参数默认值并记录调优指引

## 3. 文档与双端同步

- [x] 3.1 `docs/image-page-ui-design.html` ALGORITHMS 追加 lineart 卡片（含演示量化路径或占位说明）；README 算法清单同步（若有）
- [x] 3.2 iOS 目标构建验证（共享源码自动获得新算法）；全量测试 + 构建零警告

## 4. 真机验证

- [ ] 4.1 真机发送线稿变体（图形样本）成像符合「线稿 + 纯色填充」预期；切换其他变体发送版本正确；重新量化全部后 lineart 副本被覆盖；传输中重复点击被忽略
