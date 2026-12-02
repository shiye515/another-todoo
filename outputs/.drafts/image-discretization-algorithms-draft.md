# 普通图片转离散像素图的算法调研

> **状态：** 草稿（待引用核验与审查）· **日期：** 2026-12-02
> **范围：** 学术论文、专利、开源实现、电子纸厂商资料、社区与逆向论坛
> **目标设备：** TodooCard / T3，528×792 六色电子纸（黑 / 白 / 黄 / 红 / 蓝 / 绿），无灰阶，静态显示。面板归属未证实；凡引用 Spectra 6 的资料，都按"同类面板的参考"处理。
> **引用标记：** 草稿阶段用方括号键指向研究笔记里的证据编号（对照表见 2.4 节）。标 `inference` 的是本文的推断，不是来源原话。

## 1. 执行摘要

**问题的拆法。** "把普通图片转成离散像素图"其实是三件互相独立的事（第 3 节）：色彩离散（连续颜色 → 有限调色板）、幅度离散（没有灰阶时用空间混色表现明暗，即抖动 / 半色调）、空间离散（降到低分辨率像素网格并保持像素画观感）。TodooCard 的调色板由硬件固定，所以第一件事只剩"像素映射"这一步 [D-A3]；现有五种量化变体全部属于前两件事，第三件事目前没有做。

**十二条主要发现：**

1. **调色板固定时，重点是距离度量与误差扩散，而不是调色板生成算法。** 色彩量化在文献里被明确分成"选调色板"和"把像素映射过去"两个阶段 [D-A3]；median cut、octree、Wu、k-means 都属于前一阶段 [D-10][D-17][D-22][D-24]，对六色面板用不上。
2. **"把最近邻从 RGB 换到 Lab / Oklab 就一定更好"没有读到的证据支持。** 一篇 2026 年的预印本在 148 张图上做 k-means 量化，约一半情形 RGB 空间最好，并以 VIF（而非 PSNR）评价 [D-A3]；Oklab 原版的色差预测明显落后于 CIEDE2000（STRESS 47.35 对 29.13）[D-A7]；在"相邻、无分隔"的印刷色对上，CIE94、CAM16-UCS、CAM02-UCS、CIEDE2000 之间没有统计显著差异，而明度差在这种条件下被放大 [D-A6]。已有文档里"一行色彩空间转换的事、优先引入"的建议应当降级为"需要在自己的面板上实测"。
3. **现有 `ostromoukhov` 变体的系数索引方式很可能有缺陷。** 论文摘要写明系数是对应"关键强度级别"选取、再在整个强度范围内插值的 [S2]；另一篇论文正文转述为"按灰度值动态选择" [D-A8]；两个独立的开源实现都按**源像素值**索引 [G-C3][G-dithr]。而 `ImageProcessor.swift` 传入的是量化**误差**，按误差亮度查表 [L-2]。按代码原样复现的本地检查显示，在两张真实图像上有 47%–61% 的像素落到第 0 行系数，改成按像素亮度索引后是 0.7%–4.5% [S1]。
4. **本地那张 256 项系数表本身没问题。** 它与 `pbkx/dithr` 的 256 个四元组逐项完全一致 [G-dithr]。
5. **六色电子纸上"发灰"有明确的物理来源。** 相机法实测：黑、红、蓝、绿墨水的亮度分别只有白墨水的 0.084、0.138、0.263、0.316，黄为 0.877 [E-11]。亮度在 0.15–0.36 之间的一大段只能靠空间混色表现。
6. **色调映射和"实测色板"有定量证据。** 同一厂商的实验：S 曲线（g = 1.25）加彩度 ×1.30 把明度对比误差从 20.73 降到 5.37 ΔE00；用实测色板加蛇形 Floyd–Steinberg，照片误差 3.33–3.58 ΔE00，纯色板为 5.42；只做最近邻不抖动颗粒最小（0.83）但误差最大（10.41）[E-17]。这些都是相机法的厂商自测，不是 E Ink 官方数据。
7. **E Ink 官方没有给出可引用的图像处理建议。** 读到的 4 个官方页面都只说 "an advanced color imaging algorithm"，没有解释；获奖新闻稿写的是 "a 60,000 color gamut"，"4096 色"在这些页面上没有出现 [E-1][E-2][E-3][E-15]。
8. **结构感知与学习型方法目前不适合直接搬进 App。** Structure-aware 误差扩散在 GPU 上约 435 ms，Ostromoukhov 在 CPU 上约 2.36 ms（512×512）[D-A2]；深度强化学习半色调只做二值灰度，作者把多级与彩色列为未来工作 [D-A2]；生成式像素画（SD-πXL）在 RTX 4090 上一张图要 1.5–2.5 小时 [P-A1.2]。
9. **文字与二维码区域不应抖动，这一点有多方证据。** 二值抖动会严重破坏下游视觉模型的语义理解 [D-A4]；libimagequant 在重映射时用边缘图避开边缘处的抖动 [G-C1]；在标准二维码里嵌半色调图案需要专门设计 [D-A5]。
10. **已有的 `docs/image-discretization-algorithms.html` 没有捏造仓库，但有多处描述与实际不符。** 它引用的 23 个仓库与 2 个 gist 全部存在；读源码后发现 `pixelit` 实际没有抖动功能、`makew0rld/dither` 没有实现 Yliluoma、`mblode/blue-noise` 系列是黑白两色抖动等（第 11 节）[G-A][G-B4]。
11. **专利：与本项目主题最接近的是 E Ink 的两件有效专利，但权利要求多数没读到。** US10353266B2（反射式彩色显示器低分辨率抖动的颜色集合，页面显示 Active 到 2036 年）读到的权利要求 1 是显示器的装置权利要求；US10467984B2（有限原色下的彩色图像半色调，Active 到 2038 年）的发明内容是"逐像素修改调色板以补偿面板缺陷"，权利要求没有读到。另有三件高相关候选（E Ink 的 RGB → 缩减色彩集合、Sipix 的电泳显示 gamma 调整加误差扩散、京东方的电子墨水屏彩色图像处理）只拿到书目、页面没打开。经典半色调专利的优先权日都在 1990–1993 年，按 20 年估算已届满，但状态未核实。"像素画生成"方向没有任何已核实条目（第 8 节）[N-1][N-2][N-3][N-6]。
12. **社区与论坛是覆盖最弱的一块，逆向 / 破解论坛方向没有任何已核实线索。** 读到的高质量来源只有 Adobe 官方文档（索引颜色的十类调色板与四类抖动、位图模式的五种转换方法，描述只到"误差扩散"概念级，没有系数）和 Atkinson 抖动的技术文章（六个邻居各 1/8 的布局已逐字核对；年份与首发软件没有一手出处）。国产 App 的像素风效果、AI 像素画工具、色相偏移三个方向都因搜索限流受阻（第 9 节）[C-12][C-16][C-3]。

**建议的落地顺序**（详见第 13 节）：先修 Ostromoukhov 的索引；再用相机法测出自己的六色亮度比，把"抖动色板"和"设备色码"分开；然后加温和的色调映射（S 曲线 g ≈ 1.25、彩度 ×1.3 量级）和蛇形扫描；最后给文字与二维码区域加"不抖动"保护。空间离散（像素画化）和学习型方法都应放在这些之后。

## 2. 调研方法、证据等级与局限

### 2.1 怎么得到的证据

| 证据类型 | 获取方式 | 覆盖情况 |
| --- | --- | --- |
| 论文正文 | alphaXiv MCP（`answer_pdf_queries`，按问题返回相关页面） | 12 篇，均为 arXiv 或可按 PDF 地址读取的论文；见各条的"返回页"说明，未返回的页面等于没读 |
| 论文摘要与书目 | OpenAlex、Crossref 的公开元数据接口（主代理脚本，日志 [S2]）与 researcher 的批量查询 | Ostromoukhov 2001、Chang 等 2009、Ulichney 1993、Knuth 1987、Weber 等 2016、Han 等 2018、Mitsa & Parker 1992 等只有摘要或书目 |
| 开源实现 | GitHub API 取元数据，读 README 与核心源码文件 | 见第 10、11 节；没有 clone、没有执行任何第三方代码 |
| 厂商资料 | E Ink 官网、Waveshare wiki、各开发板库的文档与源码 | 见第 7 节 |
| 专利、社区 | 见第 8、9 节 | — |
| 本地基底 | 读仓库源码；两个本地检查脚本（[S1][S2]） | 现有实现的差距，见第 12 节 |

### 2.2 必须说明的局限

- **搜索工具限流。** 子代理的 `WebSearch` 调用大部分被限流，限流时工具会返回一段没有任何链接的"凭记忆"文本。两份研究笔记都记录了这类文本中的事实错误 [D-§工具调用记录][P-§0.4]，它们已全部弃用，没有进入本文的任何断言。后果是：若干方向（经典误差扩散核的原始论文、Zhou & Fang 2003、迟滞误差扩散、多色电子纸的学术论文）只能停在"书目"或"未找到"。
- **经典论文全文多数未读。** ACM Digital Library 对自动抓取只返回站点外壳；Ostromoukhov 论文所在的作者站点有反爬保护，alphaXiv 也只取到验证页。本文对这些论文只引用摘要，并在每处标明。
- **额度中断。** 调研分三个额度窗口完成，两次因模型额度上限中断。各研究笔记的 Coverage Status 如实记录了未完成项。
- **面板归属未证实。** 本文没有核实 TodooCard 用的是哪一块面板。第 7 节的色度与亮度数据来自其他 Spectra 6 类面板，只能作起点。

### 2.3 对计划阶段"种子线索"的更正

计划里凭既往常识列出的线索，经核实有下列错误，特此更正，也提醒读者不要照抄二手清单：

| 计划里的说法 | 核实结果 | 出处 |
| --- | --- | --- |
| Kopf、Shamir、Peleg，"Content-Aware Image Downscaling" | 标题是 **Content-Adaptive**，第三作者是 **Pieter Peers** | [P-1] |
| Heckbert，1980 | Crossref 记录为 1982 年（ACM SIGGRAPH Computer Graphics 16(3)） | [D-10] |
| Öztireli & Gross，"Perceptually based Image Downscaling" | 标题是 **Perceptually based downscaling of images**，DOI 10.1145/2766891 | [S2][P-A2.4] |
| Shih 等，"Pixelization and Abstraction of Portraits" | 没有找到这个标题的论文；可能是 Gerstner 等 2012/2013 或 Shang 等 2021 | [P-§0.3][P-L4][P-L7] |
| Germer 等，"Pixelated Image Abstraction"（2020） | 没有找到任何可核实的来源；Crossref 命中的是 Gerstner 等 2013 的另一篇 | [P-L6][S2] |
| `astropulse/pixelart` | 仓库不存在；相关的是 `Astropulse/pixeldetector` | [G-F14] |
| 三个 ACM DOI（Ostromoukhov、Structure-aware、Heckbert） | 前两个指向别的论文，第三个无内容；正确 DOI 见第 15 节 | [D-§线索处置][D-8][D-9] |

### 2.4 引用键对照

| 前缀 | 研究笔记 | 编号含义 |
| --- | --- | --- |
| `[D-n]` | `outputs/.drafts/image-discretization-algorithms-research-papers-dithering.md` | 抖动 / 半色调 / 色彩量化：证据表第 n 条 |
| `[D-A n]` | 同上，"alphaXiv 重做"一节 | 读了正文的论文 A1–A8 |
| `[P-n]`、`[P-A…]`、`[P-L n]` | `...-research-papers-pixelation.md` | 降采样 / 像素化：证据表、alphaXiv 小节、待核实线索 |
| `[G-A n]`、`[G-F n]`、`[G-B4]`、`[G-C n]`、`[G-dithr]` | `...-research-github.md` | 审计表条目、发现编号、断言升级核实、源码精读小节、dithr 核实 |
| `[E-n]`、`[E-§…]` | `...-research-epaper.md` | 六色电子纸：证据表第 n 条、研究发现小节 |
| `[N-n]` | `...-research-patents.md` | 专利与许可证 |
| `[C-n]` | `...-research-community.md` | 社区线索与来源 |
| `[L-§n]` | `...-local-baseline.md` | 现有实现的本地事实 |
| `[S1]` | `...-local-checks/simulate_ostromoukhov_index.log` | 本地复现脚本输出 |
| `[S2]` | `...-local-checks/fetch_paper_abstracts.log` | 论文元数据与摘要的接口返回 |

## 3. 分类框架：三个离散维度

### 3.1 三个维度

| 维度 | 要解决的问题 | 文献里的对应领域 | TodooCard 现状 |
| --- | --- | --- | --- |
| **色彩离散** | 每个像素最终取调色板里的哪一种颜色 | 色彩量化（color quantization） | 最近邻，gamma 编码 8-bit RGB 上的欧氏距离 [L-§2] |
| **幅度离散** | 面板没有灰阶，明暗层次怎么表现 | 半色调 / 抖动（halftoning / dithering） | Floyd–Steinberg、Atkinson、Ostromoukhov 三种误差扩散 [L-§2] |
| **空间离散** | 要不要先降到"大像素"网格、怎样保住轮廓 | 降采样、像素艺术化（downscaling / pixelization） | 没有这一层；裁剪后直接重采样到 528×792 [L-§1] |

这个三分法是本文为了组织证据而做的划分（`inference`）。它与文献的对应关系如下。

- **色彩量化**被定义为两个阶段："choosing a palette of colors and then mapping the pixels from the original to its quantized image" [D-A3]。同一篇论文还把方法分成"图像无关、使用固定调色板"与"自适应、按图像决定调色板"两类 [D-A3]。六色电子纸属于前一类。
- **半色调**在数学文献里只处理标量、二值的情形，并且分两大类：连续域的 attraction–repulsion 方法，以及像素网格上的误差扩散 [D-A1]。有序抖动、结构感知方法在该综述里只作为背景出现，作者评价道："most of these methods are heuristic in nature, exhibiting good performance, but without much underlying theory." [D-A1] 工程上更常见的分法是误差扩散、有序抖动（含蓝噪声）、迭代 / 结构感知、学习型四类，这是本文第 5 节的组织方式。
- **像素艺术化**在 2024 年的论文里被归纳为一张属性表：是否硬约束调色板、是否分辨率无关、是否有语义条件、风格是否依赖数据集 [P-A1.2]。

### 3.2 通用管线

把三个维度串起来，一条完整的管线是：

```
预处理（色调映射 / 对比度 / 饱和度）
  → 空间离散（可选：重采样到逻辑像素网格）
  → 色彩离散（在某个色彩空间里找最近的调色板色）
  → 幅度离散（可选：把量化误差扩散给邻居，或按阈值矩阵混色）
  → 输出（调色板索引图 → 设备色码）
```

顺序有讲究：读到的电子纸实现都把调色放在缩放之后、量化之前 [E-§Q7-8]；降采样文献则把调色板量化当作降采样之后的后处理 [P-A1.1]。六色电子纸的成熟实现普遍把"抖动时用的色板"和"送到设备的色码"分开 [E-§Q5]，这一点对 TodooCard 有直接影响（见 4.4 节）。

### 3.3 TodooCard 在这张图上的位置

现有管线是：解码 → 旋转、按 2:3 裁剪、重采样到 528×792（Core Graphics，`interpolationQuality = .high`）→ 五个量化变体（可选的线稿前置 + 最近邻 + 可选误差扩散）→ 各存一张 PNG → 发送时按 RGB 最近邻重新映射到六个标称色并编码 [L-§1]。也就是说，它有色彩离散和幅度离散，没有预处理中的色调映射，也没有空间离散。

## 4. 色彩离散：固定调色板下的像素映射

### 4.1 问题的形态

调色板固定时，"选调色板"这一阶段不存在，剩下的是：对每个输入颜色，在六种颜色里选一个。选法就是一个距离度量。误差扩散时，"没选上的那部分"（量化误差）还要传给邻居，所以距离度量同时决定了误差向量。TodooCard 现在的做法是 gamma 编码 8-bit RGB 上的欧氏距离平方 [L-§2]；ImageMagick 的 `-remap` 在关闭抖动时也是"在 RGB 空间里选最近色" [G-F12]。

### 4.2 距离度量应该放在哪个色彩空间

这是本次调研里证据最"反直觉"的一节。逐条列出来源：

| 来源 | 实验设置 | 读到的结论 |
| --- | --- | --- |
| Maitra 2026，arXiv 2601.19117 [D-A3] | k-means 量化，RGB / XYZ / LUV 三个空间，k ∈ {8, 16, 32, 64}，148 张图，用 VIF 评价 | "in about half of the cases, k-means color quantization is best in the RGB space, while at other times, and especially for higher quantization levels (k), the CIE-XYZ colorspace is where it usually does better." 作者不用 PSNR 的理由是 k-means 的目标函数本身就是 PSNR |
| Mirjalili、Luo、Cui、Morovic，arXiv 1904.11293 [D-A6] | 1,012 对相邻印刷（无分隔）的色对，19 名观察者，20,976 次评估 | 原始参数下 "CIE94 performed the best overall followed by CAM16-UCS, CAM02-UCS and CIEDE2000"；"No significant difference was found between the CAM02-UCS, the CAM16-UCS and the CIEDE2000 formulas"；无分隔时感知到的明度差更大，色度与色相差受影响较小 |
| Uchida 2026，arXiv 2606.05255（单作者预印本）[D-A7] | COMBVD 数据集 3,813 对色差 | STRESS：Oklab 47.35，Oklch+（Oklab 的三参数扩展）29.09，CIEDE2000 29.13；色相与彩度主导的色对上 CIEDE2000 仍占优；局限：99.2% 的色对 C < 0.20，高彩度区没有验证 |
| Yliluoma（算法作者的经验）[D-3] | 有序抖动的混合方案计算 | "CIE 比较并不总是优于简单的 RGBL 比较"；需要"心理视觉模型"惩罚差异过大的颜色对 |
| Ottosson，Oklab 原文 [D-5] | 用 CAM16 生成的数据拟合，以 CIEDE2000 为误差度量 | 作者自述局限：亮度 / 彩度真值来自 CAM16 而非实验，不能证明最符合人眼；假设 D65 与正常照明 |
| `robertkist/libdither` README [G-C3] | 库文档，未附数据 | 在线性色彩空间工作；可选 LAB76 / LAB94 / LAB2000 / sRGB / linear / HSV / luminance / Tetrapal 比较；作者称 "LAB2000 distance is the most accurate method … but it is slow" |
| 六色电子纸的各实现 [E-§Q5] | sRGB 距离 [E-9][E-12][E-13]、CIELAB ΔE76 [E-5][E-6]、OKLab [E-10]、RGB 加色度 / 色相罚分 [E-6][E-8] | 除一个来源提到实验用 "Lab matching" 外，没有任何一个给出色彩空间选择的对照数据 |

**怎么读这些证据（`inference`）：**

- 第一条研究的是"用 k-means 生成调色板"，不是"向固定调色板做最近邻映射"，不能直接外推；但它至少说明"感知空间自动更好"这个默认假设不成立。
- 第二、三条共同指向两点：明度差在相邻像素的观看条件下被放大，而抖动图恰好就是相邻像素；多种色差公式在统计上分不出高下。这支持"明度优先"的选色策略，而不支持"换一个更复杂的公式"。
- 六色调色板相邻色之间的色差很大（例如黄 L\* 69.5 对黑 22.9，[E-17]），超出了多数小色差实验的验证范围；ΔE_NS 的作者明确把适用范围限定在 9.1 ΔE00 以内 [D-A6]。公式在大色差处的外推不可信。
- 结论：没有读到的证据支持已有文档"LAB / Oklab 最近邻……一行色彩空间转换的事……优先引入"的判断 [G-A]。更值得优先做的是下一节的"实测色板"。

### 4.3 用面板实测的颜色做色板，而不是标称纯色

这是六色电子纸方向读到的最强的一条定量证据：

- 面板上六种墨水的真实颜色与显示器上的纯色相差很远。相机法的两组数据：7.3" 面板的 CIELAB 值为白 L\* 65.5、黑 22.9、红 27.4、黄 69.5、蓝 32.4、绿 41.8（作者自报精度约 ±6 ΔE00）[E-17]；13.3" 面板相对白墨水的亮度比为黑 0.084、黄 0.877、红 0.138、蓝 0.263、绿 0.316 [E-11]。
- 用实测色板加蛇形 Floyd–Steinberg，照片误差 3.33–3.58 ΔE00；用显示器纯色板是 5.42 [E-17]。
- 成熟实现的共同结构是"抖动用一套颜色、送设备用另一套"：aitjcize 的 theoretical / perceived 成对色板、epdoptimize 的 `color` / `deviceColor`、inky 的两套色板混合、cleishm 按实测墨水色渲染再输出墨水码 [E-§Q5]。
- 两组相机法数据在黑、红、蓝、绿的亮度比上数量级一致（0.08 对 0.11、0.14 对 0.15、0.26 对 0.21、0.32 对 0.36），黄色分歧明显（0.88 对 1.16）[E-§Q2]。`inference`：别人的色板只能作起点，黄与白的相对亮度值得在自己的设备上单独核对。
- 社区流传的几套"perceived"调色板互相复制，来源不明，不构成多源验证 [E-§Q2-C]。

### 4.4 对 TodooCard 的一个设计约束

`encodeControllerPayload` 会把存储的变体图**再次**按 RGB 最近邻映射到六个标称色，然后才编码成 4-bit 色码 [L-§1]。这意味着：如果量化阶段改用实测色板计算，输出 PNG 里仍然必须只出现六个标称 RGB 值，否则发送前会被二次改色。合理的做法与上面那些实现一致——内部保存"调色板索引图"，显示预览时用标称色（或实测色），编码时直接按索引取色码，不再做 RGB 最近邻。现状隐含了这个分离（变体图已经只含标称色），只是没有显式表达。

### 4.5 在 gamma 编码空间还是线性光空间计算

| 做法 | 谁在用 | 读到的依据 |
| --- | --- | --- |
| 线性光 | `makew0rld/dither` v2：先去预乘并线性化，最近色用"Euclidean distance in linear RGB space" [G-C2]；`tensorhead/dithering` 的 `linear=True` 选项，自述 "does the math in linear light and preserves perceived brightness" [G-F10]；`libdither`："works in linear color space" [G-C3]；cleishm 的 OKLab 实现用线性 RGB 工作值 [E-10] | 均为实现者的自述，没有读到对照实验 |
| 先做 gamma 校正 | Yliluoma：γ ≈ 2.2 的 gamma 校正"必不可少"，否则抖动混合结果偏亮 [D-3] | 算法作者的经验 |
| 直接在 sRGB 编码值上 | Waveshare 官方工具、inky、quark-zju、maet3608 的六色流程都是如此 [E-§Q5]；TodooCard 现状 [L-§2] | 社区通行做法 |

没有读到任何一组受控对比。这是一个开放问题（第 14 节）。`inference`：对六色电子纸，误差扩散的"平均保持"性质只有在与亮度呈线性的空间里才严格成立，所以线性光更符合原理；但最终还是要看屏上的效果。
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
## 8. 专利与开源许可证

> **本节只整理事实与风险提示，不构成法律意见。** 没有对任何权利要求做侵权比对，也不对"能否使用"下结论。所有字段都是 Google Patents 或 Justia 页面显示的内容，经抓取工具转述，可能有转述误差。

### 8.1 覆盖情况

专利是本次调研覆盖最弱的一块。Google Patents 的页面在抓取中段起被反爬拦截（直接访问返回 "Sorry…" 页、`WebFetch` 返回 503、批量接口返回非 JSON），只有 4 件的页面被打开，其中只有 1 件读到权利要求 [N-§8.1]。其余候选只拿到批量查询接口返回的书目字段，标为"接口命中，页面未打开"。"像素画生成"方向的针对性查询全部被拦截，没有任何已核实的条目。**未发现不等于不存在。**

### 8.2 已打开页面的专利

| 公开号 | 标题 | 受让人 | 优先权日 | 页面显示的状态 | 页面显示的届满日 | 读到的内容 | 相关性 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| US10353266B2 | Color sets for low resolution dithering in reflective color displays | E Ink Corp | 2014-09-26（页面标注为推定） | Active | 2036-03-31 | 摘要：在每像素只能渲染有限颜色的反射式显示器上渲染图像，颜色由波形查找表里的预定波形渲染。权利要求 1（经 Justia 转述）：一种电泳显示器，每像素可渲染 8–64 种颜色，其中两种颜色的 C\* 低于 5（权利要求 2：白与黑），六种颜色 C\* 高于 10 并在六个色相扇区各占一种 | 高：颜色集合"黑、白加六个色相扇区各一色"，在构成上与六色电子纸相近；但读到的是**装置**权利要求 [N-1][N-2] |
| US10467984B2 | Method for rendering color images | E Ink Corp | 2017-03-06 | Active | 2038-03-12 | 说明书片段：在只有一组有限原色可用时对彩色图像做半色调，以减轻电泳显示器上的 "pixelated panel blooming"。发明内容概述（经 Justia 转述）：处理器把输入色值等效为修正输入，越界时投影到色域，与各原色比较后选误差最小的原色，再用修正输入替换调色板里的该原色（补偿 blooming 与串扰），然后计算误差并对下一个像素用"误差 + 修改后的调色板"重复 | 高：主题与"六色调色板上的抖动"最接近。**权利要求没有读到**，无法判断保护范围是否涉及 App 侧的图像处理软件 [N-3][N-6] |
| WO2022094384A1 | Enhanced push-pull (epp) waveforms for achieving primary color sets in multi-color electrophoretic displays | E Ink Corp | 2020-11-02 | Ceased（该 WO 自身） | 2023-05-02 | 四粒子电泳介质的驱动波形 | 低：属于面板驱动层面；其国家阶段成员的状态未知 [N-4] |
| US9811923B2 | Stochastic temporal dithering for color display devices | SnapTrack Inc | 2015-09-24 | Active，2036-01-13 届满 | 2036-01-13 | 说明书片段：N 种原色、"随机屏"与 K 个时间子帧的时空抖动 | 低：不是电子纸，也不是静态图像的调色板量化 [N-5] |

说明：

- 页面显示的届满日都比"优先权日 + 20 年"晚一到两年（US10353266B2：2036-03-31 对 2034-09-26；US10467984B2：2038-03-12 对 2037-03-06），原因未读到，可能与期限调整有关（`inference`）。
- 两件 E Ink 专利的页面都列出了一串延续或后续申请（US11402718B2、US11846861B2、US12181766B2、US11094288B2、US11527216B2、US12100369B2），内容与状态均未核实 [N-§1.6]。

### 8.3 接口命中、页面未打开的候选

以下各条的字段来自 Google Patents 批量查询接口的返回值，没有经过页面核对，**任何一条都不得视为已核实** [N-§8.2][N-§8.3]。

**电子纸多色图像处理（与本项目同题的三个高相关候选排在前面）：**

| 公开号 | 标题（接口返回） | 受让人 | 优先权日 | 备注 |
| --- | --- | --- | --- | --- |
| US10444592B2 | Methods and systems for transforming RGB image data to a reduced color set | E Ink Corporation | 2017-03-09 | "RGB → 缩减色彩集合"，与六色调色板映射同题 |
| US8456414B2 | Gamma adjustment with error diffusion for electrophoretic displays | Sipix Imaging, Inc. | 2008-08-01 | 电泳显示上的 gamma 调整加误差扩散；按 20 年估算约 2028 年届满 |
| US11705079B2 | Color image processing method and device, electronic ink screen, and storage medium | BOE Technology Group | 2020-12-07 | 非 E Ink 系厂商（京东方）的电子墨水屏彩色图像处理 |
| US20240061303A1、AU2022200251A1、US20230230553A1 | 与 US10353266B2 / US10467984B2 同标题 | E Ink Corporation | 2014-09-26 / 2017-03-06 / 2020-11-02 | 疑为上面两件的家族公开文本（`inference`） |
| US11250761B2 | Methods for driving electro-optic displays | E Ink Corporation | 2013-03-01 | 驱动方法层面 |
| US8665206B2 | Driving method to neutralize grey level shift for electrophoretic displays | Sipix Imaging, Inc. | 2010-08-10 | 驱动方法层面 |

**经典半色调专利（背景）：**

| 公开号 | 标题（接口返回） | 受让人 | 优先权日 | "优先权日 + 20 年"估算 |
| --- | --- | --- | --- | --- |
| US5535020A | Void and cluster apparatus and method for generating dither templates | Digital Equipment Corporation | 1992-10-15 | 约 2012-10-15 |
| EP0593304B1 | Generation of templates having homogeneously distributed binary elements | Digital Equipment Corporation | 1992-10-15 | 约 2012-10-15 |
| US5477305A | Method and apparatus for halftone rendering of a gray scale image using a blue noise mask | Research Corporation Technologies | 1990-12-04 | 约 2010-12-04 |
| US5313287A | Imposed weight matrix error diffusion halftoning of image data | Hewlett-Packard Company | 1993-04-30 | 约 2013-04-30 |

`inference`：这四件的优先权日都在 1990–1993 年，按 20 年估算都已届满，void-and-cluster 与蓝噪声掩膜作为经典方法应当可以自由使用；但页面没有打开，实际法律状态未核实。US5535020A 与 Ulichney 论文的对应关系是从"受让人 + 标题"匹配得出的。

**像素画生成：** 没有已核实的条目。唯一的候选 CN110189246B（"图像风格化生成方法、装置及电子设备"，北京字节跳动网络技术有限公司，优先权日 2019-05-15）是接口命中、页面未打开，而且从标题看是一般的图像风格化 [N-§8.4]。

### 8.4 Ostromoukhov 系数表与 Atkinson 抖动

- 一次搜索的结果（二次来源，链接页未直接打开）称：没有发现 Ostromoukhov 系数表存在专利或使用限制的证据；论文 PDF 公开在作者主页；也没有发现 Atkinson 抖动被申请专利的证据 [N-7]。这是"未找到证据"，不能替代核查结论。
- Yliluoma 在其页面上称自己的算法无专利（作者说法，未核对专利记录）[D-3]。

### 8.5 开源许可证

| 仓库 | 许可证 | 核实方式 | 对闭源 App（含 App Store 分发）的含义（`inference`，非法律意见） |
| --- | --- | --- | --- |
| `makew0rld/didder` | GPL-3.0 | GitHub license API [N-§8.5] | 强 copyleft。不要把代码并入闭源 App；可作为命令行对照工具单独使用 |
| `ImageOptim/libimagequant` | `COPYRIGHT` 原文："contains extensive changes and additions by Kornel Lesiński licensed under GPL v3 or later"，另附 pngquant 原始许可 | 读 `COPYRIGHT` 文件 [N-§8.5.1][G-C1] | 文件全文没有 "commercial" / "dual" 字样，已有文档"GPLv3 + 商业授权"里的后半句在许可文件里找不到依据（也可能在别处提供，本次未查）。它本来就是生成调色板的库，对本项目只需借鉴思路 |
| `makew0rld/dither` | MPL-2.0 | GitHub license API | 文件级 copyleft：修改过的文件需保持 MPL，可与闭源代码分离使用 |
| `robertkist/libdither` | README 称 MIT；`LICENSE` 为 BSD 式文本，附加 kdtree、uthash 的署名条件 | 读 README 与 `LICENSE` [G-C3] | 宽松，但引用代码要按 `LICENSE` 原文附带署名条件 |
| `giventofly/pixelit`、`dalpil/structure-aware-dithering`、`pbkx/dithr`、`tensorhead/dithering`、`aitjcize/epaper-image-convert`、`cleishm/epaper-image`、Pimoroni `inky`、`Astropulse/pixeldetector`、`dimtoneff/ComfyUI-PixelArt-Detector` | MIT | GitHub API / LICENSE 文件 | 宽松，保留版权声明即可 |
| `paperlesspaper/epdoptimize`、`IanManske/Okolors` | Apache-2.0 | GitHub API | 宽松，保留声明与 NOTICE（如有） |
| `mergian/dpid` | BSD-3-Clause | LICENSE.txt [P-2] | 宽松 |
| Soldered Inkplate 固件、EPDiy | LGPL-3.0 | 仓库元数据 [E-19][E-20] | 弱 copyleft，动态链接可用；把代码静态并入闭源 App 则受约束 |
| Pillow、ImageMagick | GitHub 未自动识别；Pillow 的 LICENSE 以 PIL 版权声明开头，ImageMagick 为自定义 "ImageMagick License"，条款未读到 | 读 LICENSE 头部 [N-§8.5.1] | 类型未判定，引用前读原文 |
| `virtualritz/dithereens`、`asztr/BlueNoise`、`Toon-nooT/PhotoPainter-…`、`maet3608/reTerminal-E1004-ai-image`、`mrreplicart/sd-webui-pixelart` | GitHub 未检测到许可证 | 仓库元数据 [G-F4][G-F15] | 没有许可证 = 默认保留所有权利。可以读、可以理解算法，**不能复制代码** |
| SD-πXL、MYOS、Gerstner 等的 PIA | 未核实 | — | 引用前先查 |

### 8.6 风险提示

1. **最需要补查的是 US10467984B2 的权利要求。** 它的主题与六色调色板上的误差扩散最接近，页面显示 Active 到 2038 年。从发明内容概述看，它的核心是"逐像素修改调色板以补偿面板的 blooming 与串扰"——这是面向显示驱动或面板校准的技术，与 TodooCard App 里"固定调色板 + 普通误差扩散"的做法不同（`inference`）；但在读到权利要求之前，不能排除它对更一般的"有限原色半色调"的覆盖。
2. **US10444592B2、US8456414B2、US11705079B2** 三件高相关候选的页面都没有打开，权利要求与法律状态未知。其中 US8456414B2 的优先权日是 2008 年，按 20 年估算可能仍在保护期内。
3. **经典算法大概率已无有效专利**（蓝噪声掩膜、void-and-cluster、HP 的加权矩阵误差扩散，优先权 1990–1993 年），但需要打开页面确认状态。Floyd–Steinberg、Atkinson、Ostromoukhov 的系数没有发现限制证据，同样是"未发现"。
4. **如果 App 计划商业化或上架，涉及"面向电子纸的调色板抖动"的功能在发布前建议请专利律师做一次自由实施检索**，入口是 Justia、Espacenet、FreePatentsOnline（Google Patents 对自动访问有限流）。
5. **许可证卫生**：不要复制 GPL-3.0 仓库（`didder`、libimagequant）的代码；没有许可证的仓库只读不抄；宽松许可证保留声明。只借鉴算法思路、自行实现，不受上述条款约束（`inference`，非法律意见）。
## 9. 社区经验与闭源工具线索

> 本节的来源分三类：**Adobe 官方文档**（官方一手）、**作者博客与开源源码**（一手）、**Hacker News 评论**（个人经验，低置信度）。每个结论后面标了类别。有三个方向完全受阻（见 9.6 节），其中也包括用户最初点名的"破解论坛"方向——**本次没有从任何逆向或破解论坛读到可引用的内容**。

### 9.1 Adobe Photoshop 的官方说明

这是本节可信度最高的证据：Adobe 帮助中心的两页文档 [C-12][C-16]。

**索引颜色模式。** 最多 256 色，转换时建立颜色查找表；"If a color in the original image does not appear in the table, the program chooses the closest one or uses dithering to simulate the color using available colors." [C-12] 调色板选项与官方定义 [C-16]：

| 选项 | 官方描述（原文） |
| --- | --- |
| Exact | "only if the image uses 256 or fewer colors"，"there is no dithering" |
| Local (Perceptual) | "giving priority to colors for which the human eye has greater sensitivity" |
| Local (Selective) | "similar to the Perceptual color table, but favoring broad areas of color and the preservation of web colors"，"usually produces images with the greatest color integrity" |
| Local (Adaptive) | "sampling the colors from the spectrum appearing most commonly in the image"，可先框选区域加权 |
| 其他 | System (Mac OS / Windows)、Web（216 色）、Uniform（RGB 立方体均匀采样）、Master 各变体、Custom、Previous |

**抖动选项** [C-16]：

| 选项 | 官方描述（原文） |
| --- | --- |
| None | "uses the color closest to the missing color"，"creating a posterized effect" |
| Diffusion | "error-diffusion method that produces a less-structured dither than the Pattern option"；支持 **Preserve Exact Colors**，"useful for preserving fine lines and text" |
| Pattern | "halftone-like square pattern" |
| Noise | "reduce seam patterns along the edges of image slices" |

抖动量按百分比可调，"A higher amount dithers more colors but may increase file size" [C-16]。

**位图模式。** 五种转换方法：50% Threshold（以 128 为界）；Pattern Dither（"organizing the gray levels into geometric configurations of black and white dots"）；**Diffusion Dither**（"an error-diffusion process, starting at the pixel in the upper-left corner… This error is transferred to surrounding pixels and diffused throughout the image, resulting in a grainy, film-like texture"）；Halftone Screen（频率 1.000–999.999 lpi，角度 −180° 至 +180°，网点形状可选）；Custom Pattern [C-16]。

**官方描述的深度。** 只到"误差扩散"这个概念：说明了误差从左上角像素出发、传给周围像素并扩散，以及各选项的定性差别；**没有给出任何核系数、核尺寸、扫描顺序或色彩空间** [C-§2.2]。马赛克、像素化、彩色半调三个滤镜的说明在另一页，本次未读。

`inference`：对 TodooCard 有两点可借鉴。"Preserve Exact Colors"就是 Adobe 版的"文字与细线不抖动"，与第 13 节的 P4 是同一个思路；"抖动量百分比"对应 `didder` 的 `--strength` [G-C2]，是一个成本很低、值得提供的滑杆。

### 9.2 Atkinson 抖动的来历与传播

**多源一致的部分（中等置信度）：**

- 它是 Floyd–Steinberg 式误差扩散的变体，六个邻居各 1/8，只传播 3/4 的误差 [C-1][C-2][C-3][C-5]。邻居布局已逐字核对：(x+1, y)、(x+2, y)、(x−1, y+1)、(x, y+1)、(x+1, y+1)、(x, y+2) [C-3]，与 TodooCard 的实现一致 [L-2]。Surma 的原话："the Atkinson diffusion matrix contains six ones, but is normalized using 1/8, meaning it doesn't diffuse the entire error to neighboring pixels, increasing the perceived contrast of the image." [C-3]
- 设计者是 Apple 的 Bill Atkinson，用于早期 Macintosh 的 1 位黑白显示 [C-1][C-2][C-3][C-5]。
- 视觉特点：图案更局部化、对比度更高，代价是近白与近黑区域的细节受损 [C-1][C-2][C-4][C-5]。

**没有一手出处的部分（`未验证`）：**

- **年份。** 只有一篇无署名的厂商博客给出 "1983–84"，没有出处 [C-5]。HN 讨论里有人根据它"Macintosh 发布时就在用"推断它早于 Stevenson–Arce（1985），也有人指出 Ulichney 1993 年的书只列了四种误差扩散算法、没有它 [C-8]。
- **首发软件。** 两篇二手文章提到 MacPaint 与 HyperCard [C-4][C-5]；而亲历者 Andy Hertzfeld 的 MacPaint 开发史文章里**没有出现** dithering、halftone 或 gray 相关的句子 [C-6]（缺席证据，不能据此证明或否定）。
- 维基百科条目自己带"所引为自发布来源"的维护横幅，它仅有的两条引用就是上面两篇个人博客 [C-1]。

**传播情况（Hacker News 的热度数据）**：beyondloom 的技术文章 236 分 / 104 评论（2024-06-20）；在线工具帖 "Convert photos to Atkinson dithering" 438 分 / 54 评论（2025-06-07）；sheep.horse 的文章 88 分 / 32 评论（2022-12-19）[C-7]。有评论者称它 "produces the nicest images on really crisp monitors like the original Mac"，并建议 "Would be great for eink/epaper devices"——这是建议，不是实测 [C-8]。

**与电子纸有关的从业者评论（低置信度）：** 电子墨水屏上不做抖动的图像会 "posterized to the point of near illegibility" [C-9]；低 DPI 标签打印里"抖动加像素对齐"每天在用 [C-9]。另一个实现层面的提醒：遍历顺序会影响抖动图案的对齐（HyperDither 作者对一篇 Processing 实现的批评，作者承认）[C-4]。

`inference`：只扩散 3/4 误差意味着 25% 的量化误差被丢弃，图案更干净但不再保持平均色调。在六色电子纸上，可以试验"部分扩散"用于想要大块纯色的图，全量扩散用于照片。这需要在屏上验证。

### 9.3 开源滤镜库里的像素化实现

- **GPUImage 的 Pixellate 滤镜**（一手源码）[C-10]：参数 `fractionalWidthOfPixel`（块宽占图像宽度的比例，默认 0.05，下限钳制为 1 个纹素）与 `aspectRatio`（旋转或尺寸变化时重算，保证块是视觉上的方块）。着色器的核心是 `samplePos = textureCoordinate - mod(textureCoordinate, sampleDivisor) + 0.5 * sampleDivisor`：把采样点截断到所在块、再移到块中心，每块取一个点，输出平色方块，没有插值。`inference`：它与 Apple 的 `CIPixellate` 属于同一类——取样放大式的像素化，不是抗混叠降采样。
- **`giventofly/pixelit`**：用浏览器默认重采样缩小，再关闭平滑最近邻放大，然后逐像素换成最近的调色板色；没有抖动 [G-C4]。

### 9.4 从业者社区的经验

- **Hacker News 上关于"照片转像素画"没有大讨论**（最高只有 8 分）。热度最高的是 2016 年的 "Responsive Pixel Art"（1622 分 / 122 评论），但正文页是 JavaScript 渲染的交互演示，没有提取到正文；只有评论可用 [C-§2.1][C-17]。评论里的一条线索：像素画社区对"自动缩放替代手工像素"非常警惕——有人起初担心 "this completely ruins pixel art by changing the pixels which are hand placed by the artists"，看过后确认是 "hand tooled… not just compression" 才认可 [C-17]。`inference`：对"像素画观感"这个目标，纯算法降采样容易被认为破坏像素画的手工感；这与第 6 节把空间离散列为"可选、按需"的判断一致。
- **Lospec**：文章列表页打开成功，但只有站务公告；教程库页面没能在预算内打开 [C-§2.1]。
- **没有读到的**：r/PixelArt、Pixelation 论坛、知乎、B站、V2EX、少数派、CSDN、掘金（见 9.6 节）。

### 9.5 电子纸用户社区的调校经验

- **Peter Me，"Building an epaper laptop: Dithering"**（作者博客，一手）[C-13]：所选面板的黑白模式可以高速驱动、灰阶模式更慢——"For maximum speed we're stuck with only using black and white, and even if we wanted to implement a full-fidelity mode we would be stuck with only 16 levels of greyscale. And this is where dithering comes in."。文中有一节 "The trouble with error-diffusion"，但本次只提取到节标题，正文没有读到。
- **Ask HN，"Will there ever be a E Ink Photo Frame?"**（2021-11-29，16 条评论，低置信度）[C-14]：有人用 Inkplate 自己写代码做相框；有人用 Pimoroni 的七色 Inky Impression 自制；有人从电子纸原理说明彩色为什么难做；Waveshare 的黑白相框体验一般。
- **Pimoroni 论坛**上关于 Spectra 6 该用哪组 RGB 值的讨论，见第 7 节的社区色板 [E-14]。

### 9.6 受阻的方向

| 方向 | 状态 | 原因 |
| --- | --- | --- |
| 国产 App（美图秀秀、醒图、抖音等）的像素风效果算法 | **没有任何已核实线索** | 分配给它的 4 次 `WebSearch` 全部返回 429 限流且没有链接；知乎、B站、CSDN、V2EX、少数派、掘金都没有访问 [C-§2.5] |
| 逆向 / 破解论坛（吾爱破解、看雪） | **没有任何已核实线索** | 同上，未能访问 [C-§2.5][C-§4.2] |
| AI 像素画工具的管线 | **受阻** | `astropulse/pixelart` 的 README 返回 404（真实仓名是 `Astropulse/pixeldetector`，见第 10 节）；Retro Diffusion 的页面没有取回；PixelLab、Stable Diffusion 的像素画扩展没有开始 [C-§2.6] |
| 像素画着色的色相偏移 | **没有读到可引用的来源** | 搜索被限流；Lospec 文章页、slynyrd 博客都没能提取到正文。**"暗部偏冷、亮部偏暖"这一说法不进入本文的任何结论** [C-§2.7] |
| Shadertoy、Unity / Unreal 的像素化后期、MobileRead、Reddit | 未访问 | 预算用尽；Reddit 的 JSON 接口返回 403 [C-§4.2] |

这些方向在搜索工具恢复后值得补做，尤其是色相偏移：如果它在像素画社区确有共识，对"用黑、蓝、红、绿、黄、白六色排明暗色阶"会有直接启发。但在读到可引用的来源之前，本文不对它下任何判断。
## 10. 开源实现与 Apple 平台积木

### 10.1 抖动与量化库

读源码得到的参数（均为 2026-12-01 前后的仓库状态）：

| 库 | 语言 / 许可证 | 覆盖的算法 | 用户给定调色板 | 计算空间 | 备注 |
| --- | --- | --- | --- | --- | --- |
| `pbkx/dithr` | Rust / MIT | 有序抖动：bayer、yliluoma、void_cluster、cluster、adaptive、am_fm、multitone、polyomino、ranked、space_filling、stochastic_cluster、image_based_screen；误差扩散：classic、extended、variable、block；另有 Riemersma、dot diffusion、DBS。可变系数族：Ostromoukhov、Zhou-Fang、HVS 优化、tone-dependent、structure-aware、gradient-based、multiscale | 支持（README "Palette Workflow"） | 未读 | 本次读到的覆盖面最广的库。256 项 Ostromoukhov 系数表与本地 Swift 表逐项一致 [G-F9][G-dithr] |
| `robertkist/libdither` | C99 / README 称 MIT；`LICENSE` 为 BSD 式文本并附加 kdtree、uthash 的署名条件 | 误差扩散核：Floyd–Steinberg、Atkinson、Jarvis–Judice–Ninke、Stucki、Burkes、Sierra（三种）、Shiau–Fan、Stevenson–Arce 等；可变系数（Ostromoukhov、Zhou-Fang，只输出灰度二值）；有序抖动：Bayer 2×2 至 32×32、Ulichney void dispersed dots 14×14 等；Riemersma（用 L-system 生成空间填充曲线） | 支持 | 线性色彩空间；比较模式可选 LAB76 / LAB94 / LAB2000 / sRGB / linear / HSV / luminance / Tetrapal | 可变系数**按源像素值索引**：`coef_offs = (int)(px * 255.0 + 0.5)`；蛇形时镜像核 [G-C3] |
| `makew0rld/dither` v2（库）/ `didder`（CLI） | Go / MPL-2.0 与 GPL-3.0 | 误差扩散：Simple2D、Floyd–Steinberg、False Floyd–Steinberg、Jarvis–Judice–Ninke、Atkinson、Stucki、Burkes、Sierra（三种）、Steven Pigeon，任意自定义矩阵；Bayer（任意 2 的幂尺寸）；clustered-dot 矩阵（注释注明出自 Ulichney《Digital Halftoning》的图）；随机噪声 | 支持：`--palette`（十六进制色列表或 `mmcq:N` 自动生成）、`--strength`、`--upscale` | **线性光**：先去预乘并做 sRGB 线性化，最近色用线性 RGB 的欧氏距离 | 没有 Ostromoukhov，也没有 Yliluoma [G-C2] |
| `tensorhead/dithering`（PyPI 包名 `dithering`） | Rust / MIT | 误差扩散：Floyd–Steinberg、Jarvis–Judice–Ninke、Stucki、Atkinson、Burkes、Sierra 及其变体，可选蛇形；Bayer 2×2 至 16×16 | 支持（十六进制色列表） | 可选线性光（`linear=True`） | 只读了 README [G-F10] |
| `ImageOptim/libimagequant` | Rust / GPL v3 or later（Kornel Lesiński 的部分）+ pngquant 原始许可 | median cut + k-means **生成**调色板；VP 树最近色；带边缘 / 噪声图的抖动 | 否（它是生成调色板的库） | 内部 gamma 空间 + 通道感知权重，不是 Lab | 中位切分按方差最大的通道排序；k-means 每轮用"映射到该项的颜色的加权平均"更新；抖动注释见 5.3 [G-C1] |
| Pillow | — | `Image.convert(dither=NONE / FLOYDSTEINBERG)`；`Image.quantize(method=MEDIANCUT / MAXCOVERAGE / FASTOCTREE / LIBIMAGEQUANT, palette=…)` | 通过 `palette=` | 未读 | 文档页上没有找到 `Dither.ORDERED` / `RASTERIZE` 的说明 [G-F13] |
| ImageMagick | — | `-dither`（读到的名字只有 Riemersma、Floyd–Steinberg）、`-remap`、`-colors`、`-ordered-dither`、`+dither` | 通过 `-remap palette.png` | 关闭抖动时"在 RGB 空间里选最近色" | `method` 的完整取值清单未读到 [G-F12] |
| `IanManske/Okolors` | Rust / Apache-2.0（另有 MIT 许可文件） | Oklab 空间的 k-means 调色板 | 否 | Oklab | 是 `quantette` 的薄封装，Oklab 转换函数不在本仓库；`lightness_weight` 默认 0.325 [G-C5] |
| `Konvetto/pngmint` | TypeScript / MIT | 仓库描述：纯 TypeScript、零依赖、6 kB 的调色板量化器 | — | — | 只核到描述层 [G-A7] |

`inference`：对 Swift 实现，最值得对照的是 `libdither`（C，逐函数可读，同时覆盖核表、可变系数与多种色彩空间）和 `dithr`（覆盖面最广，Rust）。`didder` 可以作为命令行对照工具，用同一张调色板生成参考图。许可证方面，`libdither` 的 `LICENSE` 带署名条件，`didder` 是 GPL-3.0，借鉴代码前要读原文；只借鉴算法思路自行实现不受这些条款约束。

### 10.2 像素化与像素画

| 项目 | 语言 / 许可证 | 读到的内容 |
| --- | --- | --- |
| `giventofly/pixelit` | JavaScript / MIT | `drawImage` 缩小（浏览器默认重采样，没有自定义滤波器）→ 关闭平滑后最近邻放大 → 逐像素换成最近的调色板色，在画布的 sRGB 编码值上直接计算；**没有抖动** [G-C4] |
| `gametorch/image_to_pixel_art_wasm` | Rust → WASM / MIT | 仓库描述：浏览器里的 k-means 色彩量化；README 未读 [G-A22] |
| `yogthos/pixel-mosaic` | JavaScript / MIT | 仓库描述："preserves features while downscaling"；细节未读 [G-A21] |
| `Astropulse/pixeldetector` | Python / MIT | "Downscale and restore pixel art images that have been resized or corrupted."；被 ComfyUI 节点使用 [G-F14] |
| `dimtoneff/ComfyUI-PixelArt-Detector` | Python / MIT | 生成、降采样、换调色板、修复像素画 [G-A23] |
| `mrreplicart/sd-webui-pixelart` | Python / 许可证字段为空 | Stable Diffusion WebUI 的像素画后处理扩展 [G-F15] |
| `mergian/dpid` | CUDA + MATLAB / BSD-3-Clause | DPID 的官方实现 [P-2] |

### 10.3 Apple 平台自带的积木

对 Swift 实现来说，先确认系统框架能不能直接用。读 Apple 官方文档与本机 macOS SDK 头文件的结果 [G-B3]：

| API | 官方描述 | 能不能用来做"给定六色调色板的量化 + 抖动" |
| --- | --- | --- |
| `CIPixellate` | "Makes an image blocky by mapping the image to colored squares whose color is defined by the replaced pixels."；`inputScale` 默认 8；OS X 10.4 / iOS 6 起可用 | 不能。它是取样放大式的像素化，不是抗混叠降采样，也不涉及调色板（`inference`） |
| `CIColorPosterize` | "Remaps red, green, and blue color components to the number of brightness values you specify"；`inputLevels` 默认 6 | 不能。逐通道等距分层，不是映射到给定调色板 |
| `CIDotScreen` | "Simulates the dot patterns of a halftone screen." | 不能。效果滤镜，文档未提调色板 |
| `CIDither` | 文档："Applies randomized noise to produce a processed look."；SDK 头文件："Apply dithering to an image. This operation is usually performed in a perceptual color space."；只有 `intensity` 一个参数 | 不能。没有调色板参数，是风格化的颗粒效果（`inference`） |
| `CIHalftoneSpot` | 归档参考页与本机 SDK 的 `CIFilterBuiltins.h` 里都没有找到 | 无法描述 |
| `MPSImageQuantize` | Apple 文档返回 404；本机 SDK 的 `MetalPerformanceShaders.framework` 下没有对应头文件 | 无法描述 |
| Accelerate / vImage、Core Graphics | 未查 | — |

结论（`inference`）：读到的 Apple 自带滤镜没有一个能直接完成"给定六色调色板的量化 + 抖动"，现有的手写 Swift 实现是必要的。

## 11. 对已有文档的引用审计

对象：`docs/image-discretization-algorithms.html`（2026-11-30 生成，只覆盖 GitHub）。审计分两步：先核存在性与元数据，再读 README / 源码 / 许可文件核对描述性断言 [G-A][G-B4]。

### 11.1 总体结果

- 29 个唯一链接（31 处锚文本，2 处重复）。其中 25 个 GitHub 条目（23 个仓库 + 2 个 gist）**全部存在，没有捏造** [G-F1]。
- 第一步（只到仓库描述层）：一致 9、部分不符 5、描述无法确认 11、未开始 4 [G-A4]。
- 第二步读了 9 个条目的 README / 源码 / 许可文件，更新如下 [G-B4]。

### 11.2 读源码后的逐条结论

| 条目 | 已有文档的说法 | 核实结论 |
| --- | --- | --- |
| `ImageOptim/libimagequant` | `mediancut.c` "按最长轴递归二分"，`kmeans.c` 迭代微调；"GPLv3 + 商业授权" | **部分不符。** 核心文件现在是 `src/mediancut.rs`、`src/kmeans.rs`（Rust）；中位切分按**方差最大的通道**排序，不是"最长轴"；k-means 迭代微调属实。`COPYRIGHT` 写明 GPL v3 or later，并附 pngquant 原始许可；**文件全文没有 "commercial" / "dual" 字样**，"商业授权"的说法在许可文件里找不到依据 [G-C1] |
| `robertkist/libdither` | "ANSI C99、零依赖，误差扩散 + 有序抖动全家桶"；"补充 Sierra / Stucki / Jarvis 核" | **一致。** README 证实 C99、无外部依赖，核表含这些核。README 称 MIT，`LICENSE` 是 BSD 式文本并附加署名条件 [G-C3] |
| `makew0rld/didder` | "支持自定义误差扩散矩阵与有序抖动" | **一致** [G-B4] |
| `makew0rld/dither` | "亦有实现"（指 Yliluoma） | **部分不符。** 自定义误差扩散矩阵属实；但 README 写 Riemersma、Yliluoma、blue noise "are being worked on"，没有实现 Yliluoma [G-C2] |
| `giventofly/pixelit` | "网格降采样 → 可选调色板 → **可选抖动**" | **部分不符。** 源码里没有抖动：缩小 → 最近邻放大 → 最近调色板色，检索 `dither` 无命中 [G-C4] |
| `IanManske/Okolors` | "Oklab k-means 做调色板生成，色彩空间转换代码可直接借鉴" | **一致**，但它只是 `quantette` 的薄封装，转换函数要去 `quantette` 里读 [G-C5] |
| PyPI `dithering` | "Rust 后端，支持线性光处理" | **一致**（即 `tensorhead/dithering`）[G-F10] |
| compuphase.com（Riemersma 原文） | "误差只沿 Hilbert 曲线传给**前后**邻居（LUV 空间），只加权 **2 个像素**" | **部分不符。** 页面内容是：误差只传给曲线上的**下一个**像素，并用最近 16 项误差的衰减列表来限制影响范围 [D-4]；T3b 也把这条标为部分不符 [G-B4] |
| makeworld.space、giventofly.github.io | "Ditherpunk 2"、"在线版 pixelit" | **一致** [G-B4] |
| `mblode/blue-noise`（及 TS 移植） | 与 `dithereens` 并列为"蓝噪声有序抖动"的实现 | **依据不足。** 仓库已改名 `mblode/blue-noise-rust`；它和 TS 版的描述都是**黑白两色**抖动 [G-A12][G-A13]；`virtualritz/dithereens` 无描述、无许可证 [G-A11] |
| `matejlou/tetrapal` | "基于 Delaunay 三角剖分构造阈值矩阵" | 与仓库描述吻合："Creates a tetrahedral tessellation from a colour palette via 3D Delaunay triangulation"；实现细节未读 [G-A18] |
| `asztr/BlueNoise` | "无监督学习快速生成蓝噪声（IJCNN 2022）" | **一致**；GitHub 未检测到许可证 [G-A19] |
| `dalpil/structure-aware-dithering` | "尝试超越 FS 的结构保持扩散" | **一致**；内容未读 [G-A17] |
| `aitjcize/epaper-image-convert` | "Python · 库 + CLI"；"S 曲线色调映射 + 抖动 + **调色板优化**" | **两处需改。** 语言是 **JavaScript**（npm 包）；README 没有调色板"优化"，只有预设与自定义（theoretical / perceived 成对）。S 曲线与抖动属实 [G-A24][E-§核实表] |
| `paperlesspaper/epdoptimize` | "JavaScript · 库 + 交互工具"，reduce → tone-map → dither | **属实。** 主语言是 TypeScript，仓库自述为 JS 库 [G-A25][E-§核实表] |
| `Toon-nooT/PhotoPainter-…` | "调色板与本项目完全同族，其饱和度 / 亮度映射经验值可直接对照" | **部分属实。** 是 PhotoPainter 的转换脚本，六色名称相同；但用的是**显示器纯色**（作者试过实测色板后放弃）；经验值是 brightness 1.1 / contrast 1.2 / saturation 1.2 加自定义距离权重；"完全同族"依赖面板归属这一未证实推断；**仓库无许可证** [E-§核实表] |
| quark-zju 的 Spectra6 gist | "缩放 + 抖动一步到位的短脚本" | **属实。** fork 自 Waveshare 官方工具 [E-§核实表] |
| `cleishm/epaper-image` | "把 RGB 行数据转成面板墨水码的 C 库"，与 payload 编码层同层 | **属实但不完整。** 它还包含 OKLab 量化、带阻尼的蛇形 Floyd–Steinberg、定点 Lanczos3 缩放、色偏校正场；MIT。更像完整的流水线参考 [E-§核实表] |
| `maet3608/reTerminal-E1004-ai-image` | "Spectra 6 上展示 AI 生成图的完整示例" | **属实。** 色码是 0xF / 0x0 / 0xB / 0x6 / 0xD / 0x2；**无许可证** [E-§核实表] |
| Pyxelate | 与 PixelIt、libimagequant 并列点名 | 文档没有给链接，本次也没有检索，**存在性未核实** [G-A3] |

### 11.3 对已有文档六条建议的评估

| 已有文档的建议 | 评估 | 依据 |
| --- | --- | --- |
| ① 先加 S 曲线色调映射 | **保留。** 有定量支持（g ≈ 1.25 量级） | [E-17] |
| ② 最近邻改 Oklab 空间，"一行色彩空间转换的事"，优先引入 | **降级为"需要实测"。** 没有读到的证据表明换空间一定更好 | 第 4.2 节 |
| ③ 新增蓝噪声有序抖动变体，参考 `dithereens` / `blue-noise`，离线生成 64×64 阈值表 | **依据不足。** 所列参考实现是两色抖动或无描述；多色调色板的蓝噪声需要自己设计"选哪两种颜色混合"。读到的原生支持任意调色板的有序抖动是 Yliluoma | 第 5.2 节 |
| ④ Riemersma 可选 | **可行。** 支持非均匀调色板；作者自述输出比误差扩散粗糙 | [D-4] |
| ⑤ Yliluoma 可选 | **可行，建议提到蓝噪声之前** | [D-3] |
| ⑥ 补充 Sierra / Stucki / Jarvis 核，"边际收益中等" | 未读到任何对比数据，无法评估收益；核的数值在 `libdither` 等库里有 | [G-C2][G-C3] |

## 12. 现有实现的差距

本节的事实全部来自读仓库源码与本地检查脚本，没有修改项目源码 [L]。

### 12.1 现状

| 项目 | 现状 | 位置 |
| --- | --- | --- |
| 调色板 | 六个标称 sRGB 值：黑、白、黄、红、蓝、绿；色码 0/1/2/3/5/6（码 4 未使用） | `ImageProcessor.swift:567-574`、`:256-263` [L-§1] |
| 最近邻度量 | gamma 编码 8-bit RGB 上的欧氏距离平方 | `:588-599` [L-§2] |
| 重采样 | Core Graphics，`interpolationQuality = .high`，没有色调映射、锐化或 gamma 处理 | `:345-386` [L-§1] |
| 误差扩散 | 逐通道；Floyd–Steinberg 与 Atkinson 逐行扫描；Ostromoukhov 蛇形；工作缓冲不钳位 | `:606-707` [L-§2] |
| 内容保护 | 只有"标准量化（不抖动）"和"线稿填充"两个不做抖动的变体，没有按区域决定是否抖动的机制 | `QuantizedVariant.swift` [L-§1] |
| 编码 | 发送前把变体图**再次**按 RGB 最近邻映射到六个标称色 | `:232-342` [L-§1] |

Floyd–Steinberg 核、Atkinson 核与读到的多个来源一致 [D-1][C-1][L-2]；单元测试覆盖了"输出只含调色板色、确定性、纯黑纯白不变、系数表不变量" [L-§4]。

### 12.2 Ostromoukhov 系数索引：一处疑似缺陷

**代码事实。** `computeQuantized` 把三个**误差**分量（`源值 − 调色板值`，`:607-609`）传给 `diffuseError`（`:610-620`）；`.ostromoukhov` 分支用这三个参数算 `luma`（`:676`），再取 `Int((clamp(luma, 0, 255) / 255 * 255).rounded())` 作为索引（`:677`）[L-§2]。也就是说，索引是**误差亮度**的钳位取整值。同一处的注释（`:675`）与枚举文档写的是"按当前亮度查表"。

**论文与同类实现的索引量。**

- 论文摘要：系数对应 "selected key intensity levels"，并在整个强度级别范围内插值 [S2]。
- Krahmer & Veselovska："distribution masks dynamically chosen as a function of the gray value" [D-A8]。
- `libdither`：`coef_offs = (int)(px * 255.0 + 0.5)`，按源像素值索引 [G-C3]。
- `dithr`：把 Ostromoukhov 归在 "Tone-dependent coefficient families" 之下 [G-dithr]。

**本地复现。** 用纯 Python 按代码原样复现 `.ostromoukhov` 路径（系数表直接从 Swift 源文件解析），比较"按误差亮度索引"（现状）与"按当前像素亮度索引"（注释所述意图）[S1]：

| 输入 | 现状：落到第 0 行系数的像素比例 | 按像素亮度索引：同一比例 | 两种索引下选色不同的像素比例 |
| --- | --- | --- | --- |
| 合成横向灰阶渐变 256×64 | 51.10% | 2.13% | 33.09% |
| 合成纯灰 128，64×64 | 50.00% | 0.00% | 48.46% |
| 合成二维灰阶渐变 256×256 | 51.17% | 1.61% | 41.72% |
| `docs/logo.jpeg` 裁剪重采样后 528×792 | 46.65% | 0.66% | 44.01% |
| `docs/screenshot.png` 裁剪重采样后 528×792 | 61.33% | 4.52% | 22.61% |

`inference`：量化误差在一半左右的像素上为负，其亮度被钳到 0，于是这些像素全部使用第 0 行 `(13, 0, 5) / 18`。现有 Ostromoukhov 变体的"按亮度自适应"在约一半像素上没有生效，实际效果介于 Ostromoukhov 与一个固定核之间。

**局限。** 这是 Python 复现，没有运行 Swift 代码或 App 的测试目标（Swift 用 `Float`、脚本用双精度，临界取整可能有个别差异，量级不受影响）。真实图像的重采样用的是 `sips`，不是 App 里的 Core Graphics，只代表真实内容上的大致分布。"按像素亮度索引"是对注释的理解；论文原本针对灰度图像定义，用于彩色图像时亮度的具体定义论文全文未读。没有评估哪种索引的视觉效果更好。

**修法（`inference`）。** 把索引改为当前像素（扩散修正后的工作值）的亮度，钳位取整；补一个单元测试，例如纯灰 128 的图像首个像素的索引应为 128。三个系数的分配方向与按 `sum` 归一化，现有代码已经做对。

### 12.3 其他差距

| 差距 | 读到的证据 | 确定性 |
| --- | --- | --- |
| 没有色调映射 | 温和的 S 曲线加彩度提升显著降低明度对比误差 [E-17]；所有社区方案都在抖动前推高对比度与饱和度 [E-8][E-§Q7] | 中（单一来源、相机法） |
| 用标称纯色做抖动 | 实测色板加蛇形 Floyd–Steinberg 比纯色板误差低约 40% [E-17]；成熟实现都把抖动色板与设备色分开 [E-§Q5] | 中（需要在 TodooCard 上自测色板） |
| 距离度量在 gamma 编码的 RGB 里 | 见 4.2、4.5：哪个空间更好没有定论；明度优先有两篇论文支持 | 低（需实测） |
| 蛇形扫描只用于 Ostromoukhov | 蛇形"greatly reduces line-type artifacts"（实现者自述）[G-C2]；两个六色实现都用蛇形 [E-7][E-10] | 低到中 |
| 工作缓冲不钳位 | `libimagequant` 的注释认为允许溢出反而避免色带 [G-C1]；没有对照 | 未知 |
| 文字、二维码区域会被抖动 | 二值抖动破坏机器读图 [D-A4]；`libimagequant` 在边缘处不抖动 [G-C1]；高阶方案在纯黑 / 纯白区域不稳定 [D-A1] | 中（方向明确，做法需设计） |
| 没有有序抖动 / 路径扩散的替代方案 | Yliluoma 原生支持任意调色板 [D-3]；Riemersma 支持非均匀调色板 [D-4] | 中 |
| 没有空间离散层 | 第 6 节 | 视需求 |
| 没有客观评价方法 | 论文里用过的指标：CSSIM（指出 SSIM 在接近 0/1 的平坦区产生空洞）[D-A2]、FSIM [D-A8]、VIF [D-A3] | — |

## 13. 对 TodooCard 的适用性评估与落地路线图

按"证据强度 × 收益 × 成本"排序。

| 优先级 | 建议 | 证据 | 成本 | 风险 / 注意 |
| --- | --- | --- | --- | --- |
| **P0** | 修正 Ostromoukhov 的系数索引，并加单元测试 | [S2][D-A8][G-C3][S1] | 小 | 低。修完应在屏上对比前后效果 |
| **P1** | 用相机法测出自己的六色（优先保证亮度比），建立"抖动色板"，与设备色码分开；编码时按调色板索引取色码，不再做 RGB 最近邻 | [E-17][E-11][E-§Q5][L-§4] | 中 | 输出与预览仍需落在六个标称色或索引图上；黑墨水强烈依赖位置 [E-17] |
| **P2** | 加温和的色调映射：S 曲线 g ≈ 1.25、彩度 ×1.3 作为默认值，给用户滑杆 | [E-17]；量级相近的用户经验 [E-8] | 小到中 | 数值来自另一块面板上的相机法实验；过强的提升反而使误差回升（g = 1.50 时为 6.72）[E-17] |
| **P3** | 所有误差扩散变体默认蛇形扫描 | [G-C2][E-7][E-10] | 小 | 低 |
| **P4** | 内容掩膜：文字、二维码、边缘区域不扩散 | [D-A4][D-A5][G-C1][D-A1] | 中 | 需要边缘 / 平坦区检测；校准色板下硬边黑白图的"彩色斑点"问题 [E-7] |
| **P5** | 增加 Yliluoma 有序抖动变体（其次 Riemersma） | [D-3][D-4] | 中 | Yliluoma 需要 gamma 校正与惩罚项；Riemersma 输出较粗糙 |
| **P6** | 在自己的设备上做距离度量的对照实验：RGB、Lab ΔE76、CIEDE2000、Oklab，以及明度加权版本 | [D-A3][D-A6][D-A7] | 中 | 不要预设结论 |
| **P7** | 线性光扩散选项，与现状对比 | [G-C2][G-C3][D-3][E-§Q5] | 小到中 | 开放问题（4.5 节） |
| 以后 | 空间离散层：整数倍逻辑像素（可整除 528×792 的只有 1、2、3、4、6、8、12、24），像素画模式参考 Kopf 的做法与 PIA | [P-A1.1][P-A2.3] | 中到大 | 文字、二维码不走内容自适应滤波 |
| 以后 | 学习型像素化，只作离线预处理 | [P-A1.2][D-A2] | 大 | RTX 4090 上 1.5–2.5 小时一张；需要文本提示词 |
| 暂不建议 | Structure-aware 误差扩散、深度强化学习半色调 | [D-A2][S2] | 大 | 论文是灰度；GPU 百毫秒级 |

评价方法（`inference`）：准备一组固定的测试图（横向与二维灰阶渐变、肤色、大面积纯色、文字、二维码、细线图形），每个变体在屏上用同一相机、同一曝光拍照，与源图比较；客观指标用 CSSIM 或 FSIM 辅以 VIF，不用 PSNR 做唯一依据 [D-A2][D-A8][D-A3]。

## 14. 分歧、局限与开放问题

### 14.1 来源之间的分歧

| 议题 | 一方 | 另一方 |
| --- | --- | --- |
| 哪个色彩空间最适合量化 | `libdither` README："LAB2000 distance is the most accurate method" [G-C3] | Maitra 2026：约一半情形 RGB 最好 [D-A3]；Yliluoma："CIE 比较并不总是优于简单的 RGBL 比较" [D-3] |
| 色差公式的高下 | CIEDE2000 在色相 / 彩度主导的色对上最好 [D-A7] | CIE94 总体最好，CAM16-UCS / CAM02-UCS / CIEDE2000 无显著差异 [D-A6] |
| 是否应在线性光空间计算 | `makew0rld/dither`、`libdither`、`tensorhead/dithering` 都提供或默认线性光 [G-C2][G-C3][G-F10]；Yliluoma 要求 gamma 校正 [D-3] | 六色电子纸的社区实现几乎都在 sRGB 编码值上抖动 [E-§Q5] |
| 用什么指标评价半色调 | FSIM 适合半色调 [D-A8]；理论最优不等于视觉最优 [D-A8] | SSIM 在接近 0/1 的平坦区产生空洞，应改用对比度加权的 CSSIM [D-A2]；PSNR 不公平 [D-A3] |
| Atkinson 抖动的来历 | 设计者是 Bill Atkinson、用于初代 Macintosh [C-1][C-3][C-4] | 没有原始文献；具体年份、是否用于 MacPaint 在读到的页面里都是辗转相传 [C-§R3] |
| Bayer 论文的年份 | 1976 [D-A1] | 1973 [D-A2] |
| Spectra 6 的颜色数 | 官方："a 60,000 color gamut" [E-2] | "4096 色"在已读官方页面中没有出现 [E-§Q1] |
| 黄墨水的相对亮度 | 0.877（13.3"，相对白墨水）[E-11] | 约 1.16（7.3"，由 L\* 换算）[E-§Q2] |

### 14.2 局限

- **检索覆盖不完整。** 搜索工具限流使多个方向停在书目层：经典误差扩散核的原始论文、Zhou & Fang 2003、迟滞误差扩散、向量误差扩散、并行误差扩散、多色电子纸的学术文献。
- **多数经典论文只有摘要。** 第 15 节的来源列表会逐条标明"正文已读 / 仅摘要 / 仅书目"。
- **六色电子纸的定量数据都来自相机法。** 没有色度计级别的数据；精度约 ±6 ΔE00 [E-17]。
- **TodooCard 的面板归属未核实。** 第 7 节的数据都来自其他面板。
- **本地检查是复现而不是运行原代码。** 见 12.2 节的局限。
- **两份论文笔记的重做没有完成计划的全部分项**（额度中断），Coverage Status 里有逐项记录 [D-A][P-A]。

### 14.3 开放问题

1. 对六色固定调色板，最近邻映射应该在哪个色彩空间里做、明度应该占多大权重？（需要自己的对照实验）
2. 误差扩散应该在线性光还是 gamma 编码空间进行？对六色电子纸有没有可测的差别？
3. Ostromoukhov 2001 把灰度方法用于彩色图像时，"强度"的原始定义是什么？（论文全文未读）
4. TodooCard 面板上六种墨水的真实亮度比与色度是多少？与其他 Spectra 6 面板相比，黄色与白色的相对亮度如何？
5. E Ink 所说的 "advanced color imaging algorithm" 有没有公开的技术说明？
6. 多色调色板的蓝噪声抖动应当怎样设计（选哪两种颜色混合、阈值矩阵怎样生成）？void-and-cluster 的正文未读。
7. 在 528×792 上，像素画模式的逻辑像素尺寸取多少观感最好？
8. 学术文献里关于多色电泳显示色彩复现与抖动的研究有哪些？（本次一篇都没读到）
9. 工作缓冲钳位与否对六色结果有没有影响？
