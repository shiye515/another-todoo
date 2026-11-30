# Proposal

## Why

变体注册表现有 4 个算法（标准量化、Floyd–Steinberg、Atkinson、Ostromoukhov）全部属于"逐像素误差扩散"路线：对图形、海报、Logo、插画类图像，理想的输出是「线稿保结构 + 色块纯色平涂」的卡通化效果，逐像素抖动无法达成。该效果可用经典纯算法（边缘检测 + 区域分割 + 平涂）端到端实现：比 AI 可控、参数可解释、离线可用；代价是不理解语义（照片纹理可能被当成线），需要平滑与参数调优。

## What Changes

- **量化管线分层**：变体生成拆为「风格化前置处理（prePass）+ 六色映射（抖动核）」两段；既有 4 个误差扩散算法以恒等前置接入，输出字节级不变（回归测试保护）
- **新增「线稿填充」变体**（纯 Swift 实现，无 OpenCV/AI/网络依赖）：
  双边滤波平滑 → Sobel 梯度 + 非极大值抑制 + 双阈值滞后连接 → 形态学闭运算 + 膨胀（保证线宽 ≥ 2px）→ 以线稿为屏障的连通域分割 → 每区域逐通道中位色平涂 → 线稿像素强制黑 → 六色最近邻映射，无抖动
- 注册表追加 lineart 变体：条目持久化、量化图缺失自愈、单变体「重新生成」、「重新量化全部」、选中发送自动覆盖新变体；既有条目首次重算/自愈时自动补建 lineart 副本，无需数据迁移
- 算法参数（平滑强度、边缘阈值、线稿加粗量）以集中、可解释的常量定义，便于按图像类型调优
- 设计稿 `docs/image-page-ui-design.html` 的 ALGORITHMS 同步追加 lineart 卡片

## Capabilities

### New Capabilities

- `image-quantization`: 量化算法的行为契约——管线分层（前置 + 六色映射）、「线稿 + 纯色填充」算法行为、量化确定性与后台执行；后续非抖动类算法在此扩展

### Modified Capabilities

- `image-library`: 「量化图持久化与重新量化」需求中的已实现变体枚举追加「线稿填充」（持久化、自愈、重新生成、全部重算机制本身不变）

## Impact

- **新增**：`macos/Services/LineArtQuantizer.swift`（线稿提取与区域填充流水线，纯 Swift）
- **修改**：`macos/Services/QuantizationAlgorithm.swift`（管线分层 + lineart 前置接入）、`macos/Models/QuantizedVariant.swift`（注册表追加变体）
- **无结构改动**：`ImageLibrary`、发送流程、UI 均由注册表驱动，自动获得新变体；iOS 共享源码自动继承
- **文档**：设计稿 ALGORITHMS 追加 lineart
- **不受影响**：传输服务、裁剪队列、设备页、既有 4 个算法的输出（字节级回归保护）
