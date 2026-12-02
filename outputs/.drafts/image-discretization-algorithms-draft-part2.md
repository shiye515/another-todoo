## 5. 幅度离散：抖动算法谱系

### 5.1 误差扩散

**机制。** 逐像素处理：量化当前像素，把"原值减量化值"这个误差按一组权重分给尚未处理的邻居。数学文献把它统一表述为若干方向上一阶 ΣΔ 量化方案的加权平均，权重之和为 1 [D-A1]。该综述对这类方法的总体评价是："the parameters for the recurrence relations in these works were mainly determined empirically" [D-A1]。

| 算法 | 核 / 参数（读到的） | 证据等级 | 备注 |
| --- | --- | --- | --- |
| Floyd–Steinberg（1976） | 右 7/16、左下 3/16、下 5/16、右下 1/16 | 二手页面两处一致 [D-1][D-2]；在论文正文里第一次读到同一组系数 [D-A1]；原始论文未读 | 页面称取值 "originally found by trial-and-error"，目标是让密度 0.5 的区域输出棋盘格 [D-1]。TodooCard 的实现与之一致 [L-2] |
| Jarvis–Judice–Ninke（1976） | 12 元素核 [D-A1] | 仅书目；具体数值未读到（二手页面转写错乱，不可用 [D-1.2]） | 被称为 "edge enhancement technique" [D-A1] |
| Sierra（三种）、Stucki、Burkes、Shiau–Fan、Stevenson–Arce 等 | 存在于 `libdither`、`makew0rld/dither`、`tensorhead/dithering` 的核表里 [G-C2][G-C3][G-F10] | 只核实了名字；数值未读到 | Shiau–Fan 的数值在 [D-A8] 表 1 里有，但排版不能确定列位置 |
| Atkinson | 六个邻居各 1/8，合计只传播 3/4 误差 | 多个独立来源一致 [C-1][C-2][C-3]；本地实现一致 [L-2] | 设计者 Bill Atkinson（Apple），用于初代 Macintosh；**没有找到原始论文**，"MacPaint 使用了它"这一说法在读到的页面里是辗转相传的 [C-§R3]。视觉后果：极亮与极暗区域细节受损、对比度更高 [C-1][C-2] |
| **Ostromoukhov（2001）** | 可变系数，**按输入强度级别选取**：摘要写明系数对应 "selected key intensity levels"，并 "achieved thanks to smooth interpolation between the distribution coefficients corresponding to key levels" [S2]；另一论文正文："distribution masks dynamically chosen as a function of the gray value" [D-A8] | 摘要（接口返回）+ 两篇论文正文的转述；**论文全文未读** | 采用蛇形扫描 [D-2]。512×512 上 CPU 2.36 ms（384 个参数）[D-A2]。在 RL 半色调论文的对比里，它的 PSNR 最高，SSIM / CSSIM 低于该方法 [D-A2]。与本地实现的关系见第 12 节 |
| Zhou–Fang 阈值调制 | `dithr` 的数据文件里有 `ZHOU_FANG_KEY_LEVELS` 与插值出的 `ZHOU_FANG_MODULATION` [G-dithr]；`libdither` 的注释写 "implementing Ostromoukhov's and Zhou Fang's approach" [G-C3] | 只读到实现；原始论文未找到 [D-1.11] | `libdither` 的可变系数路径只输出灰度二值 [G-C3] |
| Structure-aware error diffusion（2009） | 分析源图像的局部频率内容（主频率、方向、对比度），作为索引查一张预先算好的表，表里是对标准误差扩散的修改：阈值调制与系数变化 [S2] | 摘要（接口返回）；正文未读 | GPU 上 435.25 ms（512×512）[D-A2]；摘要称比 Pang 等 2008 快两到三个数量级 [S2] |
| 其他可变系数族 | `dithr` 归为 "Variable diffusion — Tone-dependent coefficient families"：Ostromoukhov、Zhou-Fang、HVS 优化、tone-dependent、structure-aware、gradient-based、multiscale [G-dithr] | 只核实了存在 | 内容均未读 |
| dot diffusion（Knuth 1987） | 运算量与 Floyd–Steinberg 相当，适合并行；顺序实现时需要更多缓冲、逻辑更复杂 | 摘要（接口返回）[S2] | — |
| 学习型（深度强化学习半色调） | 299K 参数的 ResNet；自监督；VOC2012 灰度 13,758 张训练；CSSIM 损失；RTX 2080Ti 上 28.38 ms（512×512） | 论文正文 [D-A2] | **只做二值灰度**；多级只是原型，"As the number of available levels L increases, finally the CNN learns an identical mapping"；彩色列为未来工作；固定调色板未讨论；未见代码发布说明 |

**扫描顺序。** 蛇形扫描指逐行交替水平方向 [D-1]。读到的依据：`makew0rld/dither` 源码注释 "goes right-to-left every other line. This greatly reduces line-type artifacts." [G-C2]；`libdither` 在反向行镜像核的偏移 [G-C3]；epdoptimize 与 cleishm 的六色流程都用蛇形 [E-7][E-10]；`tensorhead/dithering` 提供可选蛇形 [G-F10]。TodooCard 只在 Ostromoukhov 变体上用蛇形 [L-2]。

**彩色怎么做。** 向量误差扩散的原始论文只读到书目 [D-14]。读到的实现都是逐通道：Krahmer & Veselovska "for each color channel one constructs a 1-bit array"，并先做一次锐化 [D-A8]；多级 Floyd–Steinberg "applies the same number of quantization levels to all color channels" [D-A4]；TodooCard 的 R / G / B 误差各自独立扩散 [L-2]。

**边界与截断。** `libimagequant` 的重映射代码注释："allowing some overflow prevents undithered bands caused by clamping of all channels" [G-C1]。维基百科的两个页面都没有讨论误差截断 [D-1.7]。TodooCard 的工作缓冲不钳位 [L-§2]，两种做法的差异没有读到任何对照。

### 5.2 有序抖动与路径扩散

| 方法 | 要点（读到的） | 证据等级 |
| --- | --- | --- |
| Bayer 有序抖动 | Ulichney 的摘要评价这类 "recursive tessellation arrays"："suffer from strong periodic structure that imparts an unnatural appearance" [S2]。Bayer 原始论文的年份在两篇论文的参考文献里不一致（1976 对 1973），未核实 [D-A1][D-A2] | 摘要 + 转述 |
| 蓝噪声阈值矩阵 | Mitsa & Parker 1992（blue-noise mask）只有书目 [D-12]。Ulichney 1993 void-and-cluster："A dither array is built by looking for voids and clusters in the intermediate patterns and relaxing them to optimize isotropy"，可用较小的阵列得到高质量结果 [S2] | 摘要（接口返回） |
| 蓝噪声开源库 | `mblode/blue-noise-rust` 与 `mblode/blue-noise-typescript` 的仓库描述都是**黑白两色**抖动 [G-A12][G-A13]；`asztr/BlueNoise` 对应 IJCNN 2022 论文 "Fast Blue Noise Generation via Unsupervised Learning"，GitHub 未检测到许可证 [G-A19]；`virtualritz/dithereens` 无描述、无许可证 [G-A11]；`pbkx/dithr` 有 `void_cluster` 等有序抖动模块，内容未读 [G-F9] | 仓库元数据 |
| Yliluoma 有序抖动 | **阈值矩阵不由调色板推导**，就是标准 Bayer 矩阵（典型 8×8）；随调色板变化的是逐像素的"混合方案"（哪两种颜色、按什么比例）。算法 1 对每种颜色对、每个比例 0…63 计算混合色与输入的惩罚，复杂度 O(N²×M)；算法 2 构造按亮度排序的候选表；算法 3 "slow, but very thorough"。同页改进版预计算所有组合（例：8×8 矩阵、最多 8 个分量、γ = 2.2、CIEDE2000 时 7258 种组合），渲染时查表。作者强调 gamma 校正必不可少，且需要"心理视觉模型"惩罚差异过大的颜色对。作者称该算法无专利（作者说法） | 一手（算法作者页面）[D-3] |
| Riemersma | 沿 Hilbert 曲线的一维误差扩散；维护最近 16 项误差的列表，权重指数衰减（最旧 : 最新 = 1 : 16）；可用于非均匀调色板；作者自述 "输出比误差扩散粗糙"；一个像素的改变只影响约 16 个邻居 | 一手（作者页面）[D-4] |
| Tetrapal | 仓库自述 "Creates a tetrahedral tessellation from a colour palette via 3D Delaunay triangulation for use in arbitrary-palette colour image dithering" | 仅仓库描述 [G-A18] |
| 其他 | `inky` 官方示例用 hitherdither 的 Bayer 8×8 [E-13]；ImageMagick 的 `-ordered-dither` 是 "threshold mapped dither patterns, using uniform color maps, rather than specific color maps" [G-F12] | 文档 |

`inference`：对六色调色板，Yliluoma 是读到的唯一"原生支持任意调色板"的有序抖动方法，而且输出天然只含调色板颜色；代价是预计算量随调色板与矩阵尺寸增长（六色、8×8 的规模应当很小，但本次没有读到针对六色的性能数据）。已有文档把 `dithereens` / `blue-noise` 列为"六色面板蓝噪声有序抖动"的参考实现，依据不足（见第 11 节）。

### 5.3 文字与二维码：为什么不该抖动

- **机器读图。** 一篇把多级 Floyd–Steinberg 抖动当作输入变换的论文报告：量化级数 K = 2 时 "destroy semantic content along with the perturbation"；二值抖动图必须经过低通才能恢复语义（"FS K = 2 alone yields only 27.52% clean classification accuracy, but adding blur lifts it to 89.25%"）[D-A4]。它的实验对象是 DINOv2、PaliGemma 这类视觉基础模型，不是手机二维码解码器，结论只能作方向性参考。
- **标准二维码。** 在码点里嵌灰度图案的"约束编码"方法要求收发双方都用新编码，并且 "codes looking like grayness pictures require rather large resolution, like 150x150 for a face"；作者对现有美化码的批评是它们靠翻转载荷位实现，"greatly reducing correction capabilities" [D-A5]。面向标准 QR 的 *Halftone QR codes*（Chu 等 2013）只读到书目 [D-19]。
- **边缘。** `libimagequant` 的注释："Uses edge/noise map to apply dithering only to flat areas. Dithering on edges creates jagged lines, and noisy areas are 'naturally dithered.'" [G-C1]。
- **纯黑 / 纯白区域。** 高阶 ΣΔ 方案要求信号幅度严格远离 ±1，否则 "can lead to severe artifacts in case of black or white regions in the image" [D-A1]。

`inference`：TodooCard 已经有"标准量化（无抖动）"变体，用户可以为图形和文字选它；更合理的做法是在同一个变体里按内容掩膜决定是否扩散——文字、二维码、细线区域直接取最近色，其余区域才扩散。

### 5.4 算法速查表

| 算法 | 类型 | 核 / 参数 | 复杂度与代价（读到的） | 已知问题 | 对固定六色的适用性（`inference`） |
| --- | --- | --- | --- | --- | --- |
| 最近邻（不抖动） | 量化 | — | 最低 | 色带；颗粒最小但照片误差最大 [E-17] | 适用于图形、文字、二维码 |
| Floyd–Steinberg | 误差扩散 | 7/16、3/16、5/16、1/16 | 低 | 蛇形可减少线状伪影 [G-C2] | 适用；社区六色实现的默认 [E-§Q4] |
| Atkinson | 误差扩散 | 六邻居各 1/8 | 低 | 极亮 / 极暗细节损失 [C-1][C-2] | 适用 |
| Ostromoukhov | 误差扩散（可变系数） | 按输入强度级别选系数，256 项表 | CPU 2.36 ms（512×512）[D-A2] | 本地实现的索引方式疑似有误（第 12 节） | 适用（灰度论文；本地按亮度用于彩色） |
| Structure-aware | 误差扩散 + 查表 | 局部频率 → 阈值调制 + 系数变化 | GPU 约 435 ms [D-A2] | 需要预先算好的表 | 成本高；论文是灰度 |
| Yliluoma | 有序抖动 | Bayer 矩阵 + 混合方案 | 预计算；O(N²×M) [D-3] | 需 gamma 校正与惩罚项 | 原生支持任意调色板 |
| 蓝噪声（void-and-cluster 等） | 有序抖动 | 阈值矩阵 | 未读到 | 读到的开源库多为两色 | 需要自行设计"选两种调色板色混合"的方式 |
| Riemersma | 路径扩散 | Hilbert 曲线，16 项误差表 | 未读到 | 输出较粗糙（作者自述）[D-4] | 适用 |
| 深度强化学习半色调 | 学习型 | 299K 参数 ResNet | GPU 28.38 ms（512×512）[D-A2] | 仅二值灰度 | 目前不适用 |

## 6. 空间离散：降采样与像素艺术化

这一层回答的是"要不要先把图降到'大像素'网格"。TodooCard 目前没有这一层；本节说明它在什么情况下有用。

### 6.1 基础事实

- 直接抽点（不预滤波）"leads to strong aliasing artifacts"；Lanczos 与锐化滤波 "come at the expense of ringing artifacts due to negative lobes and oscillations in their kernels" [P-A1.1]。
- Kopf 等人的核 "strictly positive and mostly without oscillations"，结果 "practically free of ringing artifacts" [P-A1.1]。
- `inference`：振铃在连续图里只是轻微过冲，量化到六色后会被放大成伪轮廓色块。所以"降采样用什么核"对电子纸比对显示器更敏感。
- 面积平均、Lanczos、双三次、Mitchell–Netravali 之间的系统比较本次没有读到（降采样笔记的 Q1 未完成）。

### 6.2 内容自适应降采样

| 方法 | 做法与结论（读到的） | 证据等级 |
| --- | --- | --- |
| **Content-Adaptive Image Downscaling**（Kopf、Shamir、Peers，ACM TOG 32(6)，2013） | 每个输出像素一个核：空间高斯（**全协方差矩阵**，可呈椭圆形）× 颜色高斯（标量方差），在 CIELAB 里计算；优化目标是"找一张能很好重建输入的输出图像"，用带约束的 EM 迭代求解；单次迭代对输入、输出规模都是线性的；实现只部分并行。**像素画模式**：关闭边缘朝向约束以得到 "blocky" 观感，并保持线条连通；调色板缩减是后处理，卡通 / 矢量图用 mean shift，自然图用 k-means。用户研究 51 人，显著优于对比方法。**自述局限**：不保证在所有情况下防混叠（zone plate 表现不好）；视频里有轻微闪烁；局部极小依赖初始化；长而近水平 / 垂直的线仍会 staircasing | 论文正文 [P-A1.1] |
| **DPID**（Weber、Wächter、Amend、Guthe、Goesele，2016） | 卷积滤波，输入像素的颜色越偏离局部邻域，对输出的贡献越大；GPU 实现 "works in real-time when downscaling images from 24 M to 70 k pixels"；用户研究里优于相关工作。官方实现 CUDA + MATLAB，BSD-3-Clause | 摘要（接口返回）[S2]；仓库 [P-2][P-3]；正文未读 |
| Öztireli & Gross 2015 | 只读书目（DOI 10.1145/2766891）。他人描述为 "SSIM-optimal downscaling" [P-A1.3]、"retains perceptually important features" [P-A1.2] | 仅书目 |
| **PIA**（Gerstner 等，NPAR 2012 / Computers & Graphics 2013） | "alternates between updating SLIC superpixels and refining the color palette"；硬约束调色板 ✓、分辨率无关 ✓ [P-A2.3] | 他人论文中的描述；原文未读 |
| **DUP**（Han 等，ACM TOG 37(6)，2018） | 无监督；GridNet（多尺度、带混叠的网格图）→ PixelNet（锐利边缘的像素画）→ DepixelNet（还原）；**不限制调色板**，输出未量化 [P-A1.2] | 摘要（接口返回）[S2][P-A2.2] |
| MYOS（Wu 等 2022） | "cell-controllable pixel art … disentangling the pixelization process into cell-aware and aliasing-aware stages" | 仅他人论文中的描述 [P-A1.2] |
| **SD-πXL**（Binninger & Sorkine-Hornung，SIGGRAPH Asia 2024） | 用分数蒸馏做逐图优化（SDXL + 两个 ControlNet）；不需要成对数据；优化对象是 H×W×n 的 logits，每像素对调色板条目做 softmax，Gumbel-softmax 重参数化；调色板由用户给定，argmax 输出 "strictly adhere to the input palette"；6000–10000 步，RTX 4090 上一张约 1.5–2.5 小时；默认 64×64。感知研究：语义维度排第一的比例 36.2%，但"给定调色板"变体的保真维度只有 2.7%，PIA 为 49.3% | 论文正文 [P-A1.2] |
| **PixelBench**（Zhang 等，2026，技术报告） | 图生像素任务上三种算法基线的语义检索 Top-1：最近邻 + median cut 9 / 28 / 62，SSIM-opt + median cut 9 / 34 / 75，PIA（8 色）18 / 50 / 78（分别对应 16²、32²、64²）。原文："The best model exceeds all algorithms at 16² and 32², but algorithms lead at 64²" | 论文正文 [P-A1.3] |

`inference`：

- 如果目标只是"把一张给定的图忠实地搬到固定调色板上"，经典方法在保真上不输生成式方法（SD-πXL 自己的用户研究里 PIA 的保真排第一）。生成式方法的优势在语义与美观，代价是离线 GPU 小时级。
- PixelBench 的设置（8 色、16–64 像素）离 528×792 六色很远，数值不能外推；它能说明的只有方向：分辨率较高时算法之间才拉开差距，像素太少时差别不大。
- PIA（超像素 + 调色板细化）是读到的、同时满足"硬约束调色板 + 任意分辨率 + 可在端上运行"的候选；原文未读，实现细节需要另行查阅。

### 6.3 像素画的后处理规范

- Inglis & Kaplan 2012《Pixelating vector line art》"using rules established by pixel artists to avoid certain artifacts like jaggies and preserve local continuity"（只在 Kopf 等人的正文里见到这一句，原文未读）[P-A1.1]。
- SD-πXL 自述："Due to the pixel-wise independence in samples, employing the Gumbel-softmax reparameterization introduces noise in the results" [P-A1.2]。
- MYOS 的标题里有 "Aliasing-Aware"，并按"单元感知 / 抗混叠"两阶段拆分 [P-A1.2]。
- TodooCard 的线稿变体已经是一条明确的后处理管线：双边滤波 → Sobel + 非极大值抑制 + 双阈值滞后 → 闭运算 + 膨胀 → 连通域中位色平涂 → 线稿置黑 [L-§3]。它与上述规范的精神一致（先保结构、再上色），但本次没有读到可与它逐项对照的公开算法描述。

### 6.4 对固定 528×792 画布的含义（`inference`）

- 空间离散是可选层。它适合"像素画观感"这一风格需求，不是六色量化的前提。
- 如果做，逻辑像素尺寸应能整除画布。528 = 2⁴·3·11，792 = 2³·3²·11，最大公因数 24；可整除两边的尺寸只有 1、2、3、4、6、8、12、24（24 时逻辑网格为 22×33）。这是算术事实，不是来源结论。
- 文字、二维码这类高频内容不应走内容自适应滤波：Kopf 等人自述不防混叠 [P-A1.1]；这类内容应按整数倍最近邻缩放，或不抖动。

## 7. 六色电子纸专用处理

### 7.1 E Ink 官方说法（Spectra 6）

| 项目 | 读到的内容 | 出处 |
| --- | --- | --- |
| 分辨率 / 对比度 / 温度 | 最高 200 PPI；典型对比度 30:1（取决于面板尺寸）；工作温度 0–50 °C | [E-1][E-2][E-15] |
| 颜色数 | 获奖新闻稿："a 60,000 color gamut"；产品页没有写颜色数 | [E-2][E-1] |
| "通过图像处理显示更多颜色" | 四个页面用同一措辞 "an advanced color imaging algorithm"，没有解释算法内容，没有出现 "dithering" 一词 | [E-1][E-2][E-3][E-15] |
| 反射率 | 已读的官方页面都没有给出任何反射率数值 | [E-§Q1] |
| "4096 色" | 已读的 4 个官方页面里都没有出现；E Ink 是否在别处说过，未解决 | [E-§Q1] |
| 图像处理工具或建议 | 已读页面没有提到面向客户的工具、SDK 或公开建议。只能说"这些页面上没有" | [E-§Q1] |
| 九色版（2026-11-10 发布） | 在黑、白、红、黄、蓝、绿之上加入橙、青、浅绿，需要 SoC + E Ink TCON；客户方的话："With nine base colors, our dithering algorithm has more to work with" | [E-3] |

`inference`：九色版的新闻稿说明抖动算法是客户自己做的；Spectra 6 的"全色 / 60,000 色"很可能也是靠图像侧算法把六种基色在空间上混合得到的，而不是面板本身能独立呈现 60,000 种光学状态。官方页面没有明说这一点。

### 7.2 六种墨水的实测颜色

没有读到任何用色度计或分光光度计测得的 CIELAB 值；公开可读的只有相机法 [E-§Q2]。论坛里有人指出硬件色度计 "won't work with e-inks" [E-14]。

| 墨水 | 7.3" 面板：相机 + 标准色卡 [E-17] | 13.3" 面板：iPhone ProRAW，相对白墨水的亮度比 [E-11] |
| --- | --- | --- |
| 白 | L\* 65.5，a\* 4.9，b\* −0.5 | 1 |
| 黑 | L\* 22.9 | 0.084（白块旁约 0.06，暗阶里约 0.11） |
| 黄 | L\* 69.5 | 0.877 |
| 红 | L\* 27.4 | 0.138 |
| 蓝 | L\* 32.4 | 0.263 |
| 绿 | L\* 41.8 | 0.316 |

- 第一组数据的作者自报精度上界：与参考色卡交叉验证平均 6.31 ΔE00、最大 16.87 ΔE00；黑色强烈依赖位置（三个位置间最大 14.51 ΔE00）[E-17]。
- 第二组的作者声明 "the luminance ratios … are more trustworthy than the chroma" [E-11]。
- 由第一组的 L\* 换算并以面板白归一化：黑约 0.11、红约 0.15、蓝约 0.21、绿约 0.36、黄约 1.16（`inference`，见 [E-§Q2]）。与第二组相比，黑、红、蓝、绿数量级一致，黄色分歧明显。
- 社区流传的几套"perceived"调色板（aitjcize perceived、epdoptimize `spectra6legacy`、inky 的偏灰色板）彼此差异很大，其中三处是同一份来源不明的值互相复制 [E-§Q2-C]。

### 7.3 色调映射与 gamma 补偿的依据

| 依据 | 内容 | 等级 | 出处 |
| --- | --- | --- | --- |
| S 曲线 + 彩度提升 | g = 1.25、chroma ×1.30：明度对比误差 20.73 → 5.37 ΔE00；更强的提升（g = 1.50、×1.65）为 6.72 | 厂商定量实验（相机法，7.3"） | [E-17] |
| 实测色板 + 蛇形 Floyd–Steinberg | 照片误差 3.33–3.58 ΔE00；纯色板 5.42；最近色不抖动 0.83（颗粒）但误差 10.41 | 同上 | [E-17] |
| 乘法拉伸 | brightness 1.1、contrast 1.2、saturation 1.2，加边缘增强与平滑；"appear oversaturated on computer displays, but this is to compensate for the e-ink display" | 用户经验 | [E-8] |
| S 曲线 / 动态范围压缩 | 可调 strength / shadow / highlight；把 L\* 压进 perceived 黑白之间；perceived 值来源未说明 | 社区库 | [E-5] |
| 分阶段调色 | exposure / contrast / saturation / highlights / shadows、clarity、动态范围压缩、level compression | 社区库设计 | [E-7] |
| 色偏校正 | 13.3" 面板混合色 "come out slightly yellow"，用 15×15×25 的 (a\*, b\*) 校正场；换波形、帧率、电压、LUT 或驱动都要重新校准 | 开发者实测 | [E-10] |
| 灰度面板的 gamma 校准 | 实测 Y 黑 0.009、白 0.65，gamma 1.42（ED103TC2，**不是** Spectra 6） | 开发者实测 | [E-5] |
| 厂商建议 | Waveshare 与 E Ink 的已读页面都没有任何色调映射 / gamma 建议 | — | [E-18][E-1][E-15] |

`inference`：亮度比说明 sRGB 里 0.15–0.36 一大片（暗红、深蓝、中绿）只能靠彩色墨水与黑、白的空间混色来表现，中间灰只能靠黑白混色；这是"发灰 / 偏脏"的物理来源，也解释了为什么所有社区方案都在抖动前把对比度与饱和度往上推。唯一的定量依据是 [E-17]，而且是相机法、单一面板。

### 7.4 六色映射实现对照

| 项目 / 产品 | 抖动用的色板 | 色彩空间 | 抖动方法 | 色调映射 | 许可证 |
| --- | --- | --- | --- | --- | --- |
| Waveshare 官方工具 ConverTo6c_bmp（PhotoPainter） | 六个显示器纯色 | sRGB（Pillow `quantize`） | Pillow Floyd–Steinberg | 无（仅缩放、居中）；官方要求图片**必须预先抖动** | 未读到 |
| quark-zju 的 Spectra6 gist（fork 自上一项） | 偏灰色板 (25,30,33) / (232,232,232) / (239,222,68) / (178,19,24) / (33,87,186) / (18,95,32)；设备色为纯色；色码 0/1/2/3/5/6 | sRGB | Pillow Floyd–Steinberg | 无 | 未读到 |
| Toon-nooT 的 PhotoPainter 转换脚本 | 六个显示器纯色（作者试过实测色板后放弃） | 自定义：1.5×RGB 距离 + 0.60×亮度距离 | 简化 Atkinson（默认）或 Floyd–Steinberg | 乘法拉伸 1.1 / 1.2 / 1.2 | 无许可证 |
| aitjcize/epaper-image-convert（JavaScript） | perceived 色板 (2,2,2) / (190,200,200) / (205,202,0) / (135,19,0) / (5,64,158) / (39,102,60)；输出用纯色 | sRGB 或 CIELAB ΔE76 | Floyd–Steinberg / Stucki / Burkes / Sierra | S 曲线或对比度；动态范围压缩 | MIT |
| paperlesspaper/epdoptimize（TypeScript） | `color`（抖动）/ `deviceColor`（输出）成对；支持自定义测得色板 | `rgb` / `lab` / `chroma` | 13 个误差扩散核、有序、随机、蓝噪声、仅量化；gamut-aware 投影；蛇形 | exposure / contrast / saturation / highlights / shadows、clarity 等 | Apache-2.0 |
| cleishm/epaper-image（EL133UF1，13.3"） | 按实测墨水色渲染 | OKLab（线性 RGB 工作值，整数实现） | 蛇形 Floyd–Steinberg，带阻尼 | 色调 / 局部细节 / 鲜艳度意图；(a\*, b\*) 色偏校正场 | MIT |
| maet3608/reTerminal-E1004-ai-image | 与 quark-zju 相同的偏灰色板；色码 0xF/0x0/0xB/0x6/0xD/0x2 | sRGB 平方欧氏距离 | Floyd–Steinberg，不蛇形 | 无 | 无许可证 |
| Pimoroni `inky`（Inky Impression） | 两套色板按 `saturation` 混合；索引 0/1/2/3/5/6 | sRGB（Pillow `quantize`） | Pillow Floyd–Steinberg（默认）或 Bayer 8×8 | 无 | MIT |
| Soldered Inkplate 固件 | 未读到 | 未读到 | 设备端误差扩散，默认 Floyd–Steinberg | 未见 | LGPL-3.0 |

出处：[E-§Q4][E-§Q5] 及对照表。两点提醒：

- **色码不通用。** quark-zju 与 inky 用的 0/1/2/3/5/6 与 TodooCard 现用的色码数值相同 [E-9][E-13][L-§4]，maet3608 用的是另一套。TodooCard 的色码必须以自己的协议为准。
- **校准色板下的一个已知缺陷。** epdoptimize 的文档记录：硬边的纯黑 / 纯白图在校准色板下会出现彩色斑点，解法是先把源色投影到色板凸包内可达的混合色再扩散 [E-7]。显示图标与文字时要考虑同样的保护。

### 7.5 学术研究

没有读到任何一篇关于多色 / 六色电泳显示色彩复现或抖动的论文：两轮搜索都只返回产品页或被限流 [E-§Q3]，alphaXiv 重做时也没能覆盖到这个方向。**不能据此声称文献里有没有。**这是本次调研最大的空白之一。
