# Spec Delta

## MODIFIED Requirements

### Requirement: 最近色的色彩度量可选
无抖动与误差扩散类变体 SHALL 可以指定最近色的色彩度量：RGB（默认，既有行为）、Oklab、CIELAB ΔE76、**CIELCh** 或 **Oklch**。度量只影响选哪一种调色板色；误差扩散类变体的量化误差 SHALL 仍在工作空间里逐通道扩散。LCh 家族度量（CIELCh 与 Oklch）的度量距离 SHALL 为色相感知形式：亮度差 + 彩度差 + 色相差三项欧氏式合成，色相差按 `2·√(C1·C2)·sin(ΔH/2)` 计算（按彩度加权、对 ±180° 回绕安全）；其余三个度量的度量距离 SHALL 为普通欧氏距离（与既有平方距离比较在选择结果上等价）。Oklab 度量下中灰的最近色为红色，因此 Oklab 与 Oklch 距离量化 SHALL 只作为对照实验变体提供，不得成为默认值。

#### Scenario: 三种度量下的最近色
- **WHEN** 对附录 A.3 列出的输入颜色分别按 rgb、oklab、lab76、lch、oklch 五种度量取最近色
- **THEN** 结果与该表一致

#### Scenario: 同一输入在三种度量下的输出
- **WHEN** 输入为 8×4 的纯色 (128,64,32) 并使用 Floyd–Steinberg
- **THEN** RGB、Oklab、CIELAB 三种度量下的输出与本变更前一致（度量距离改为开方形式后选择结果不变）

#### Scenario: 色相感知距离的判别
- **WHEN** 输入为 1×1 的深青色 (0, 119, 68) 并使用 LCh 距离量化
- **THEN** 最近色为黑（朴素的原始色相欧氏距离会误判为红）
