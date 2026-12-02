# Spec Delta

## MODIFIED Requirements

### Requirement: 最近色的色彩度量可选
无抖动与误差扩散类变体 SHALL 可以指定最近色的色彩度量：RGB（默认，既有行为）、Oklab、CIELAB ΔE76、**CIELCh + CIEDE2000** 或 **Oklch + CIEDE2000**，共五种。度量只影响选哪一种调色板色；误差扩散类变体的量化误差 SHALL 仍在工作空间里逐通道扩散。`lch2000` / `oklch2000` 的度量距离 SHALL 为完整的 CIEDE2000（Sharma/Wu/Dalal 2005，参数因子 k_L = k_C = k_H = 1、D65 参考条件），`lch2000` 施于 CIELAB L\*a\*b\*，`oklch2000` 施于 Oklab 的 (L, a, b)；其余三个度量的度量距离 SHALL 为普通欧氏距离。两个 CIEDE2000 度量 SHALL 只作为在屏对照实验变体提供、不得成为默认值：CIEDE2000 仅对小色差（约 < 5 ΔE）有效，本调色板色对相距远超该范围，`oklch2000` 更是 CIEDE2000 的非标准扩展（无标准定义）。Oklab 度量下中灰的最近色为红色，因此 Oklab 与 Oklch 家族距离量化 SHALL 只作为对照实验变体提供，不得成为默认值。

#### Scenario: 三种度量下的最近色
- **WHEN** 对附录 A.3 列出的输入颜色分别按 rgb、oklab、lab76 三种度量取最近色
- **THEN** 结果与该表一致（与既往行为一致）

#### Scenario: 两种 CIEDE2000 度量下的最近色
- **WHEN** 对附录 A.3 列出的输入颜色分别按 lch2000、oklch2000 两种度量取最近色
- **THEN** 结果与该表一致（距离值见附录 A.5）

#### Scenario: CIEDE2000 距离的确定值
- **WHEN** 对附录 A.5 列出的输入颜色与六个调色板色求 CIEDE2000 距离
- **THEN** 八行 48 个距离值与该表一致（容差 1e-4）

#### Scenario: 同一输入在三种度量下的输出
- **WHEN** 输入为 8×4 的纯色 (128,64,32) 并使用 Floyd–Steinberg
- **THEN** RGB、Oklab、CIELAB 三种度量下的输出与本变更前一致（`metricPoint` 未改动，新增分支只作用于两个 CIEDE2000 case）

#### Scenario: CIEDE2000 色相差回绕的判别
- **WHEN** 输入为 1×1 的深青色 (0, 119, 68) 并使用 `lch2000` 距离量化
- **THEN** 最近色为黑（附录 A.6：ΔE00 到黑 39.24 最小）