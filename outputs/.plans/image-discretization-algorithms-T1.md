# 研究简报 T1：学术论文 · 色彩离散与幅度离散（抖动 / 半色调 / 色彩量化）

- **项目:** image-discretization-algorithms（普通图片 → 离散像素图的算法调研）
- **角色:** researcher。先读 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/researcher.md`，遵守其"完整性戒律"与输出格式。
- **日期:** 2026-11-30
- **输出文件:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-research-papers-dithering.md`
- **最终用途:** 主代理据此撰写中文调研报告 `docs/image-discretization-algorithms.md`。读者是要在 macOS / iOS App（Swift）里实现这些算法的开发者。目标设备：528×792 六色电子纸（黑 / 白 / 黄 / 红 / 蓝 / 绿），无灰阶，4-bit 色码，静态显示。调色板由硬件固定，不能自选。

## 工具规则（本环境的降级映射）

- 搜索用 `WebSearch`（工作流里的 `web_search`）。一次一个查询；同一主题换 3–5 个角度的查询词再下结论。
- 取网页用 `WebFetch` 或 `mcp__web_reader__webReader`（工作流里的 `fetch_content`）。一个失败换另一个，再失败就记为 `unfetched`。
- Feynman 的论文检索工具（`alpha_search` 等）在本环境不可用：论文请用 `WebSearch` 找摘要页、arXiv HTML 版、作者主页、ACM DL / IEEE / Springer 元数据页。
- **不要抓取 `.pdf` 链接。** 只有 PDF 的论文：引用其 URL，状态标 `PDF 全文未读（仅摘要 / 元数据）`，不得描述未读过的内容。
- 本地可用 `Read`、`rg`、`grep` 读文件，用 `Write` / `Edit` 写输出文件。不要 clone、不要下载、不要执行任何第三方代码或二进制。
- 今天是 2026-11-30。

## 要回答的问题

1. **误差扩散谱系。** Floyd–Steinberg（1976）的原始出处与核；Jarvis–Judice–Ninke、Sierra（三种变体）、Stucki、Burkes 等核的出处；Bill Atkinson 抖动（Macintosh）有无原始文献，"只扩散 3/4 误差"这一说法的出处；Ostromoukhov（SIGGRAPH 2001）可变系数的原理、论文中系数表的形式、以及后续改进（如 Zhou & Fang 2003 绿噪声误差扩散、带迟滞的误差扩散等）；dot diffusion（Knuth 1987）；蛇形扫描（serpentine）的作用与出处；误差截断 / 饱和处理的影响；并行误差扩散（多核 / GPU）的研究。
2. **彩色误差扩散。** 逐通道（标量）误差扩散与向量误差扩散的区别；在**受限 / 固定调色板**下怎么做（例如 Damera-Venkata 等约 2000 年的工作——名称与年份需核实）；典型伪影（worms、方向性纹理、跨通道串色）及其成因的文献依据。
3. **有序抖动与阈值矩阵。** Bayer 有序抖动（1973）；蓝噪声（Mitsa & Parker 1992；Ulichney 1993 void-and-cluster）；绿噪声；多级 / 彩色有序抖动；面向**任意调色板**的阈值矩阵设计（Yliluoma 算法——以网络文章为主，找到原始页面及其版本；基于 Delaunay 三角剖分的方法有无论文）。
4. **结构 / 内容感知抖动。** Chang、Alain、Ostromoukhov "Structure-aware error diffusion"（ACM TOG 2009）的做法与结论；边缘增强误差扩散；面向文字 / QR 码可读性的半色调研究（如 halftone QR code、抑制抖动以保可读性的方法）。
5. **感知色彩空间与固定调色板下的最近邻映射。** CIELAB、CIEDE2000（含 Sharma、Wu、Dalal 2005 的实现要点）、CAM02-UCS / CAM16-UCS、Oklab（Ottosson 2020）的出处；哪个色差公式更符合人眼的实验证据（小色差 / 大色差下分别如何）；在 gamma 编码空间 vs 线性光空间做误差扩散的差异有无论文或权威讨论支撑。
6. **色彩量化经典算法（背景）。** median cut（Heckbert 1980）、octree（Gervautz & Purgathofer）、Wu（1992）、k-means 的出处；为什么调色板固定时它退化为最近邻问题。
7. **学习型半色调 / 抖动（2020 年以后）。** 代表工作（深度强化学习半色调、神经蓝噪声、GAN 抖动等）；是否需要训练数据、是否有开源代码与权重、许可证、能否用于固定调色板。
8. **综述与评价。** 数字半色调的权威综述或教材（如 Lau & Arce 的书、综述论文）；常用客观指标（PSNR、SSIM、蓝噪声频谱 / 径向平均功率谱等）及其局限。

**每条算法请尽量记录:** 定义、核或参数、复杂度、论文报告的优缺点与伪影、是否有代码、读取状态。

## 起始查询词（请扩展，不要只用这些）

- Floyd Steinberg 1976 "an adaptive algorithm for spatial grey scale" original
- Ostromoukhov "A simple and efficient error diffusion algorithm" SIGGRAPH 2001
- "structure-aware error diffusion" Chang Alain Ostromoukhov
- Atkinson dithering origin Macintosh Bill Atkinson
- "vector error diffusion" color limited palette
- Yliluoma ordered dithering arbitrary palette; ordered dithering arbitrary palette threshold matrix Delaunay triangulation
- Ulichney void-and-cluster blue noise 1993; Mitsa Parker blue noise mask
- CIEDE2000 Sharma Wu Dalal implementation equations 2005
- CAM16-UCS Li 2017; Oklab Ottosson 2020; color difference formula perceptual uniformity evaluation experiment
- error diffusion linear light gamma space halftoning luminance
- neural halftoning deep learning dithering 2022 2023 2024 survey
- halftone QR code readability error diffusion
- 中文：误差扩散 综述 半色调；抖动 算法 调色板 最近邻 Lab

## 输出要求

- 用中文写笔记；论文标题保留原文，关键定义或参数可附原文短引用。
- 按 researcher.md 的格式：**证据表**（编号、来源、URL、关键断言、类型、置信度、读取状态）→ **研究发现**（按上面 8 个问题分节，每条断言带 `[n]`）→ **编号来源列表** → **Coverage Status**（已直接核实 / 仍不确定 / 未能完成，8 个问题逐个标 `done` / `blocked` / `needs follow-up`）。
- 另附一张**算法速查表**：算法 → 核 / 参数 → 复杂度 → 已知伪影 → 出处编号。
- 每个列入的 URL 必须是你本次实际打开过的，写明打开结果（成功 / 404 / 需登录 / 被拦截）。打不开的只能注明"存在但未读取"，不得描述内容。
- 区分：直接读到的断言 / 多源推断 / 未解决问题。推断必须标 `inference`。
- 不要编造数字、指标、参数。没读到就写没读到。
- 边搜边写入输出文件，不要把网页正文堆在上下文里。
- 建议规模：证据表 15–30 条，质量优先于数量；工具调用约 40–80 次，边际收益递减时停止。
- 完成后只向主代理返回不超过 5 行的摘要：文件路径、条目数、最重要的 3 个发现、受阻项。
