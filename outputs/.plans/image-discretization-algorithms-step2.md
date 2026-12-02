# 续作简报（第二步）：T1b–T6b

## 通用说明

- 背景：上一批 researcher 因模型额度上限中断。它们已把各自核实过的内容写入输出文件并停止。你是**接手的新 researcher**，在现有文件基础上续写。
- 先读两份文件：
  1. 原始简报 `/Users/shiye/work/github/another-todoo/outputs/.plans/image-discretization-algorithms-T<n>.md`（要回答的问题、输出结构、工具规则）；
  2. 现有输出文件（见下表）。保留已有编号和内容，不要重写已核实的条目，不要重复抓取已标"已读"的来源。
- 同时遵守角色规则 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/researcher.md` 的完整性戒律与输出格式。
- 今天是 2026-12-01。

| 任务 | 原始简报 | 现有输出文件（`/Users/shiye/work/github/another-todoo/outputs/.drafts/` 下） |
| --- | --- | --- |
| T1b | `...-T1.md` | `image-discretization-algorithms-research-papers-dithering.md` |
| T2b | `...-T2.md` | `image-discretization-algorithms-research-papers-pixelation.md` |
| T3b | `...-T3.md` | `image-discretization-algorithms-research-github.md` |
| T4b | `...-T4.md` | `image-discretization-algorithms-research-patents.md` |
| T5b | `...-T5.md` | `image-discretization-algorithms-research-community.md` |
| T6b | `...-T6.md` | `image-discretization-algorithms-research-epaper.md` |

## 额度与调用预算（硬约束）

- 本步**最多 25 次工具调用**（约 20 个模型回合）。
- 每做满 3–5 次调用，就把新证据追加写入输出文件（`Edit` 或整文件 `Write`）。不要攒到最后。
- 取网页内容优先用 `WebFetch`，提示词里只问需要的信息（返回精简，省上下文）。`WebFetch` 失败才改用 `mcp__web_reader__webReader`。
- `WebSearch` 每个任务**最多 6 次**，只用在标了"需搜索"的项。返回结果若没有链接、或像是凭记忆写的文本，视为限流：弃用，改为直接打开下面的 URL 或跳过该项。
- 能合并的操作放进一次 `Bash`：例如一条循环检查多个 URL 的 HTTP 状态（`curl -sL -o /dev/null -w "%{http_code} %{url_effective}\n" -A "Mozilla/5.0" URL ...`），或 `gh api` 批量取仓库信息（`gh search repos`、`gh api repos/<owner>/<repo>`）。`gh` 不可用时退回网页。
- 不抓取任何 PDF。不 clone、不下载、不执行第三方代码。
- 预算用完或已无明显收益时立即收尾：补全 Coverage Status（每个问题标 `done` / `partial` / `blocked`），把文件头部状态改为"第二步完成"或"第二步完成（部分）"。
- 最后只回复不超过 5 行：文件路径、新增证据条目数、最重要的 3 个发现、未完成项。

## 各任务优先级与线索

下面的 URL 都是**未验证的线索**：能打开且内容相关才采用；打不开或内容不符就丢弃，并在笔记里记为 `unfetched`。

### T1b（抖动 / 半色调 / 色彩量化）

优先级从高到低：

1. **Ostromoukhov 2001 的书目信息与"系数按什么选取"的原始定义。** 这关系到一个本地实现是否偏离论文，务必找到可引用的页面并摘录关键句。线索：ACM DL `https://dl.acm.org/doi/10.1145/383259.383316`；作者主页 `https://www.iro.umontreal.ca/~ostrom/`。
2. **Yliluoma 有序抖动**（任意调色板的阈值矩阵、多像素混合选色）：`https://bisqwit.iki.fi/story/howto/dither/jy/`，以及同站的后续改进版（自行确认路径）。
3. **Riemersma**（沿 Hilbert 曲线的路径扩散）：`https://www.compuphase.com/riemer.htm`。
4. **Structure-aware error diffusion**（Chang、Alain、Ostromoukhov 2009）：`https://dl.acm.org/doi/10.1145/1618452.1618489`。
5. **感知色彩空间**：Oklab `https://bottosson.github.io/posts/oklab/`；CIEDE2000 实现要点（Sharma、Wu、Dalal 2005）`https://www.hajim.rochester.edu/ece/sites/gsharma/ciede2000/`；CAM16-UCS（需搜索 1 次）。
6. 需搜索各 1 次：Ulichney 1993 void-and-cluster / Mitsa & Parker 1992 blue-noise mask（取摘要页）；误差扩散应在线性光还是 gamma 编码空间（找有依据的讨论或论文）；halftone QR code（可读性）；2020 年后的深度学习半色调（找 1–2 篇有 arXiv HTML 或摘要页的）。
7. **色彩量化经典**：Heckbert 1980 `https://dl.acm.org/doi/10.1145/800250.807292`；八叉树量化（二手来源即可）。
8. 时间允许再做：Knuth 1987 dot diffusion、Zhou & Fang 2003 绿噪声误差扩散、向量彩色误差扩散、并行误差扩散、数字半色调综述。

最后必须产出**算法速查表**：算法 → 核 / 参数 → 复杂度 → 已知伪影 → 出处编号。

### T2b（降采样 / 像素艺术化）

1. Öztireli & Gross "Perceptually based Image Downscaling"（ACM TOG 2015）：需搜索 1 次取摘要页。
2. Weber 等 2016 "Rapid, Detail-Preserving Image Downscaling"：核实作者列表与开源实现 DPID（需搜索 1 次；或 `gh search repos dpid`）。
3. Germer 等 "Pixelated Image Abstraction"（2020）：需搜索 1 次（Springer 章节页或作者主页）。
4. Shih 等 2019 "Pixelization and Crystallization of Images and Videos"（标题待核实）：需搜索 1 次。
5. Han 等 2018 "Deep Unsupervised Pixelization"：需搜索 1 次取摘要页与代码 / 权重链接。
6. "SD-πXL"（2024，前一 researcher 在搜索结果里见到但未核实）：需搜索 1 次，取 arXiv HTML 摘要页。
7. 降采样基础（二手来源即可）：Lanczos 重采样、Mitchell–Netravali 滤波器、抗混叠与面积平均。
8. 需搜索 1 次：像素画后处理（孤点清理、特征对齐网格）有无论文或权威工程文章。

最后必须产出**方法速查表**：方法 → 输入 / 输出 → 是否需要训练 → 复杂度 → 是否有代码 → 出处编号。

### T3b（GitHub / 开源实现）

先读现有输出文件里的 Part A 审计表，然后：

1. **dithr 核实**：用 `gh search repos dithr` 找到仓库，读其 README 与含 Ostromoukhov 系数表的源码文件；抽样比对本地文件 `/Users/shiye/work/github/another-todoo/macos/Services/QuantizationAlgorithm.swift` 第 17–82 行那张表的若干行（首行、第 128 行附近、末行），写明该库自称系数来自哪里。写入单独一节"dithr 与 Ostromoukhov 系数表来源核实"。
2. **Part B 补充**（用一次 `Bash` 批量 `gh api` 取元数据，再挑重点读 README）：`astropulse/pixelart`、sd-webui 的 pixel art 扩展、ComfyUI 像素化节点、ImageMagick（`https://imagemagick.org/script/command-line-options.php` 的 `dither` / `colors` / `remap` 条目）、Pillow（`https://pillow.readthedocs.io/en/stable/reference/Image.html` 里 `Image.Dither` 与 `convert` 的说明）。
3. **Apple 平台积木**（对 Swift 实现最有用，以 Apple 官方文档为准，注明最低系统版本）：Core Image 滤镜参考 `https://developer.apple.com/library/archive/documentation/GraphicsImaging/Reference/CoreImageFilterReference/index.html` 中的 `CIPixellate`、`CIColorPosterize`、`CIHalftoneSpot`、`CIDotScreen`；是否存在 `CIDither`（`https://developer.apple.com/documentation/coreimage/cidither`）；`MPSImageQuantize`（`https://developer.apple.com/documentation/metalperformanceshaders/mpsimagequantize`）。
4. **Part C 源码级精读**（约 5 个，每个只读 1–2 个核心文件，用 `WebFetch` 打开 raw 文件并只问算法步骤与参数）：`makew0rld/didder`、`robertkist/libdither`、`ImageOptim/libimagequant`（`mediancut.c`、`kmeans.c`、调色板映射 / 最近邻所在文件，留意它是否在 Lab 空间、是否处理 gamma）、`giventofly/pixelit`、`IanManske/Okolors`。

最后必须产出**算法参数速查表**：算法 → 核 / 参数 → 在哪个仓库哪个文件实现 → 许可证。

### T4b（专利与许可证）

1. 从已打开的 US10353266B2 页面（`https://patents.google.com/patent/US10353266B2/en`）出发，看页面的 Similar Documents / Citing Documents，找出 E Ink 及其他厂商在"多色电子纸图像处理 / 抖动 / 颜色集合 / 查找表"方向的相关专利，目标核实 6–10 件。再用 2–3 次搜索补充（原始简报里的查询词）。Google Patents 页面权利要求被截断时，可用 Justia（`https://patents.justia.com/patent/<号码>`）补读。
2. 图像像素化 / 像素画生成专利（中英文各搜 1–2 次），核实 3–6 件。
3. 经典半色调 / 抖动早期专利（搜 1–2 次，如 Ulichney 的蓝噪声掩膜），核实 2–4 件并记录页面显示的状态。
4. **开源许可证**：用一次 `Bash` 批量执行 `gh api repos/<owner>/<repo>/license --jq '[.license.spdx_id,.path][] | @tsv'`，覆盖原始简报问题 6 列出的仓库；失败的改读网页。
5. Ostromoukhov 系数表与 Atkinson 抖动有无使用限制的公开信息（搜 1 次；找不到就如实写）。

每件专利记录：公开号、标题、受让人、优先权日、页面显示的法律状态、预期届满（优先权日 + 20 年，注明未计入期限调整）、摘要要点、相关性、读取状态、URL。只做风险提示，不做法律意见。

### T5b（社区与逆向论坛）

遵守原始简报开头的**边界**。优先级：

1. **Adobe 官方说明**：索引颜色模式的抖动与调色板选项、位图模式的"扩散抖动"（`https://helpx.adobe.com/photoshop/using/color-modes.html` 或 Adobe 帮助中心的其他页面）。
2. **开源像素化实现**：GPUImage 的 Pixellate 滤镜源码（`https://github.com/BradLarson/GPUImage/blob/master/framework/Source/GPUImagePixellateFilter.m`，以及 GPUImage3 的 Swift 版本）。
3. **从业者社区**：Lospec 教程、r/PixelArt、Hacker News 上关于"照片转像素画"流程与何时不该抖动的讨论（搜 2 次，打开 3–5 个页面）。
4. **色相偏移（hue shifting）**：搜 1 次，找 2–3 个有代表性的来源。
5. **国产 App 与逆向社区**：中英文各搜 1 次（美图秀秀 / 醒图 像素风 算法；52pojie / 看雪 相关帖子），只记录能打开并读到的内容。
6. **AI 像素画工具管线**：`https://github.com/astropulse/pixelart` 的 README 与作者博客；Retro Diffusion 官网。
7. **六色 / 七色电子纸用户社区经验**：搜 1 次。

每条线索记录：说法、出处（站点、作者、日期）、URL、来源类型、置信度、是否已交叉验证。

### T6b（六色电子纸专用）

先读现有输出文件（已有 3 条 E Ink 官方来源）。

1. **E Ink 官方再补 2–3 个页面**：Spectra 6 的技术介绍 / 新闻稿中关于颜色数（"60,000 color gamut" 的上下文）、"advanced color imaging algorithm" 的说明，以及 E Ink 是否公开提供图像处理建议或工具。
2. **厂商与开发板的实际流程与示例代码**（每个读 1–2 个页面或源码文件，用 `WebFetch` 只问：调色板 RGB 值、所用色彩空间、抖动方法、是否做色调映射 / gamma 补偿）：
   - Waveshare PhotoPainter 与 7.3" Spectra 6 e-Paper 的 wiki 及 Demo（`https://www.waveshare.com/wiki/PhotoPainter`、`https://www.waveshare.com/wiki/7.3inch_e-Paper_(V5)`，以及 wiki 链接到的示例代码仓库）；
   - Pimoroni Inky Impression（`https://github.com/pimoroni/inky`、`https://docs.pimoroni.com/inky/`，找图像预处理 / 抖动相关代码）；
   - Soldered Inkplate 6 COLOR（`https://github.com/Soldered-Software/Inkplate-Arduino` 与文档中 `drawImage` 的调色板与抖动说明）；
   - Seeed reTerminal E1004（wiki 中的图像转换 / 抖动说明）；
   - EPDiy（`https://github.com/vroland/epdiy`）。
3. **精读已有文档点名的电子纸仓库**（原始简报问题 5，逐项确认文档描述是否属实并提取参数）：`aitjcize/epaper-image-convert`、`paperlesspaper/epdoptimize`、`Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter`、`quark-zju` 的 Spectra6 gist、`cleishm/epaper-image`、`maet3608/reTerminal-E1004-ai-image`。
4. **学术研究**：搜 2 次（多色 / 六色电泳显示的色彩复现、抖动、图像质量评价）。
5. **六种墨水的实测色度**：搜 1–2 次；没有公开数据就如实写明。
6. **色调映射 / gamma 补偿的依据**：搜 1 次。

最后必须产出**六色映射实现对照表**（项目 / 产品 → 调色板 RGB 值 → 色彩空间 → 抖动方法 → 是否色调映射 → 许可证 → 出处编号）与**已有文档描述核实表**。
