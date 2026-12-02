# image-quantization Specification

## Purpose

约束量化算法的行为：变体生成按「风格化前置处理 + 六色映射」分层，提供误差扩散抖动（多核、蛇形扫描）与有序抖动（Yliluoma）两类算法及可选量化选项，并约束所有量化算法的确定性与后台执行；后续算法在此能力内扩展。

## Requirements

### Requirement: 量化管线分层
量化变体的生成 SHALL 分为两个阶段：风格化前置处理（prePass）与六色映射（按变体的算法与量化选项执行误差扩散、有序抖动或恒等映射）。标准量化变体对相同输入的输出 SHALL 与本次变更前字节级一致；误差扩散类变体 SHALL 默认采用蛇形扫描。新增量化算法 SHALL 只需实现其量化路径并在注册表声明变体，无需改动六色映射的存储与发送逻辑。

#### Scenario: 既有算法字节级回归
- **WHEN** 量化管线扩展完成
- **THEN** 标准量化对相同输入的输出与扩展前字节级一致（既有测试不改断言直接通过）

#### Scenario: 新算法仅实现前置
- **WHEN** 新增一个非抖动类量化算法
- **THEN** 只需实现其风格化前置处理并在注册表声明「无抖动核」，无需改动六色映射、存储与发送逻辑

#### Scenario: 新增抖动算法仅实现算法
- **WHEN** 新增一个抖动类量化算法（误差扩散核、有序抖动或查表数据）
- **THEN** 只需实现其量化路径并在注册表声明变体，无需改动存储、发送与界面逻辑

### Requirement: 误差扩散核集合
系统 SHALL 提供以下误差扩散核：Floyd–Steinberg、Atkinson、Stucki、Sierra Two-Row、Sierra Lite；各核的权重与分母 SHALL 与 design.md 附录 A.1 一致。除 Atkinson（权重之和 6、分母 8，有意丢弃四分之一误差）外，各核权重之和 SHALL 等于其分母。

#### Scenario: 核权重不变量
- **WHEN** 读取每个误差扩散核的权重与分母
- **THEN** Floyd–Steinberg 为 16/16、Atkinson 为 6/8、Stucki 为 42/42、Sierra Two-Row 为 16/16、Sierra Lite 为 4/4

#### Scenario: 各核在中灰上的输出
- **WHEN** 输入为 8×4 的纯灰 (128,128,128) 并分别使用各误差扩散核
- **THEN** 每种核的输出都只含黑白两色、黑白各 16 个像素，且与 design.md 附录 A.5 给出的对应网格一致

### Requirement: 蛇形扫描为误差扩散的默认顺序
所有误差扩散类变体 SHALL 默认采用蛇形扫描：奇数行从右向左处理，核的水平偏移随扫描方向镜像。每个变体 SHALL 可以关闭蛇形扫描，回到逐行从左到右的顺序。

#### Scenario: 蛇形镜像
- **WHEN** 输入为 design.md 附录 A.5 的判别图（8×3，第 1 行左侧 4 个像素为 (64,64,64)、右侧 4 个为 (192,192,192)，其余为 (128,128,128)）并使用默认选项的 Floyd–Steinberg
- **THEN** 输出的第 2 行为 `WWBWBBBW`

#### Scenario: 关闭蛇形扫描
- **WHEN** 同一输入，并把 Floyd–Steinberg 的蛇形扫描选项关闭
- **THEN** 输出的第 2 行为 `WBWWBBWB`

### Requirement: Yliluoma 有序抖动
系统 SHALL 提供 Yliluoma 有序抖动变体：以 8×8 Bayer 矩阵为阈值；对每个输入颜色，在调色板的全部颜色对中选出使 design.md 决策 8 所定义的惩罚最小的颜色对与混合比例；阈值小于混合比例时输出第二种颜色，否则输出第一种。每个像素的结果 SHALL 只取决于自身颜色与位置。

#### Scenario: 中灰输出
- **WHEN** 输入为 8×8 的纯灰 (128,128,128)
- **THEN** 选色计划为（黑, 白），混合比例为 0.501961；输出含 33 个白、31 个黑，网格与 design.md 附录 A.6 一致

#### Scenario: 纯调色板色不变
- **WHEN** 输入为纯红、纯黑或纯白
- **THEN** 输出与输入完全相同

#### Scenario: 选色计划
- **WHEN** 对 design.md 附录 A.6 列出的其余输入颜色求选色计划
- **THEN** 颜色对与混合比例与该表一致（比例容差 1e-6）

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

### Requirement: 线性光误差扩散可选
误差扩散类变体 SHALL 可以选择在线性光空间选最近色并扩散误差；默认关闭，即在编码空间进行。该选项 SHALL 只与 RGB 度量组合使用。

#### Scenario: 中灰的白点比例
- **WHEN** 输入为 8×8 的纯灰 (128,128,128) 并开启线性光，使用 Floyd–Steinberg
- **THEN** 输出含 12 个白、52 个黑，网格与 design.md 附录 A.5 一致

### Requirement: 色调映射前置可选
量化变体 SHALL 可以声明在风格化前置之后、量化之前做色调映射：对 CIELAB 明度施加 S 曲线 t^g / (t^g + (1 − t)^g)，并对 a*、b* 乘以彩度系数（公式与常数见 design.md 决策 7 与附录 A.2）。默认关闭。

#### Scenario: 色调映射取值
- **WHEN** 对 design.md 附录 A.3 列出的输入颜色做色调映射（g = 1.25、彩度 ×1.30）
- **THEN** 输出字节与该表逐项一致

#### Scenario: 曲线定点与端点不变
- **WHEN** 输入为 (119,119,119)（L* ≈ 50，曲线定点）、纯黑或纯白
- **THEN** 输出与输入相同

### Requirement: 精确色保护可选
误差扩散类变体 SHALL 可以开启精确色保护（默认关闭）：量化输入中与六个标称调色板色之一逐字节相同的像素 SHALL 原样输出该颜色，既不接收也不扩散量化误差。

#### Scenario: 灰底上的纯白像素
- **WHEN** 输入为 8×3 的灰底 (128,128,128)、(x=3, y=1) 处有一个纯白像素，并使用 Floyd–Steinberg
- **THEN** 关闭保护时输出与 design.md 附录 A.5「关闭」网格一致；开启保护时 (x=3, y=1) 为白，整图与「开启」网格一致

### Requirement: 量化确定性与后台执行
所有量化算法 SHALL 为确定性纯函数：相同输入 SHALL 产生字节级一致的输出；量化计算 SHALL 在后台线程执行，SHALL NOT 阻塞主线程。

#### Scenario: 确定性输出
- **WHEN** 对同一成品图重复执行同一算法
- **THEN** 输出字节级一致

#### Scenario: 不阻塞主线程
- **WHEN** 用户触发重新量化
- **THEN** 计算在后台执行，界面保持可响应
