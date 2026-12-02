# Spec Delta

## MODIFIED Requirements

### Requirement: 量化管线分层
量化变体的生成 SHALL 分为两个阶段：风格化前置处理（prePass）与六色映射（按变体的算法与量化选项执行误差扩散、有序抖动或恒等映射）。标准量化与线稿填充两个变体对相同输入的输出 SHALL 与本次变更前字节级一致；误差扩散类既有变体（Floyd–Steinberg、Atkinson、Ostromoukhov）的输出允许因蛇形扫描默认开启与系数索引修正而变化。新增量化算法 SHALL 只需实现其量化路径并在注册表声明变体，无需改动六色映射的存储与发送逻辑。

#### Scenario: 既有算法字节级回归
- **WHEN** 量化管线扩展完成
- **THEN** 标准量化与线稿填充对相同输入的输出与扩展前字节级一致（既有测试不改断言直接通过）

#### Scenario: 新算法仅实现前置
- **WHEN** 新增一个非抖动类量化算法
- **THEN** 只需实现其风格化前置处理并在注册表声明「无抖动核」，无需改动六色映射、存储与发送逻辑

#### Scenario: 新增抖动算法仅实现算法
- **WHEN** 新增一个抖动类量化算法（误差扩散核、有序抖动或查表数据）
- **THEN** 只需实现其量化路径并在注册表声明变体，无需改动存储、发送与界面逻辑

## ADDED Requirements

### Requirement: Ostromoukhov 系数索引按当前像素亮度
Ostromoukhov 变体选择可变系数时，SHALL 以当前像素工作值（已累加误差）的亮度为索引查系数表：亮度 = 0.299·R + 0.587·G + 0.114·B（编码空间），钳位到 0…255 后四舍五入取整。SHALL NOT 以量化误差为索引。

#### Scenario: 索引取值
- **WHEN** 对 (0,0,0)、(128,128,128)、(128,0,0)、(200,200,200)、(255,255,255)、(300,300,300)、(−10,−10,−10) 计算系数索引
- **THEN** 结果依次为 0、128、38、200、255、255、0

#### Scenario: 纯深灰的输出不再集中在同一行系数
- **WHEN** 输入为 8×4 的纯灰 (64,64,64) 并使用 Ostromoukhov 变体
- **THEN** 输出与 design.md 附录 A.4「修正后」的网格一致，且与「修正前」的网格不同

### Requirement: 误差扩散核集合
系统 SHALL 提供以下误差扩散核：Floyd–Steinberg、Atkinson、Jarvis–Judice–Ninke、Stucki、Burkes、Sierra、Sierra Two-Row、Sierra Lite；各核的权重与分母 SHALL 与 design.md 附录 A.1 一致。除 Atkinson（权重之和 6、分母 8，有意丢弃四分之一误差）外，各核权重之和 SHALL 等于其分母。

#### Scenario: 核权重不变量
- **WHEN** 读取每个误差扩散核的权重与分母
- **THEN** Floyd–Steinberg 为 16/16、Atkinson 为 6/8、Jarvis–Judice–Ninke 为 48/48、Stucki 为 42/42、Burkes 为 32/32、Sierra 为 32/32、Sierra Two-Row 为 16/16、Sierra Lite 为 4/4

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
误差扩散类变体 SHALL 可以指定最近色的色彩度量：RGB（默认，既有行为）、Oklab 或 CIELAB ΔE76。度量只影响选哪一种调色板色，量化误差 SHALL 仍在工作空间里逐通道扩散。Oklab 度量下中灰的最近色为红色，因此它 SHALL 只作为对照实验变体提供，不得成为默认值。

#### Scenario: 三种度量下的最近色
- **WHEN** 对 design.md 附录 A.7 列出的输入颜色分别按三种度量取最近色
- **THEN** 结果与该表一致

#### Scenario: 同一输入在三种度量下的输出
- **WHEN** 输入为 8×4 的纯色 (128,64,32) 并使用 Floyd–Steinberg
- **THEN** RGB、Oklab、CIELAB 三种度量下的输出分别与 design.md 附录 A.5 的三张网格一致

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
