# 研究简报 T6：六色电子纸专用的图像处理（Spectra 6 类面板）

- **项目:** image-discretization-algorithms（普通图片 → 离散像素图的算法调研）
- **角色:** researcher。先读 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/researcher.md`，遵守其"完整性戒律"与输出格式。
- **日期:** 2026-11-30
- **输出文件:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-research-epaper.md`
- **最终用途:** 主代理据此撰写中文调研报告 `docs/image-discretization-algorithms.md`。读者是要在 macOS / iOS App（Swift）里实现这些算法的开发者。目标设备：TodooCard / T3，528×792 六色电子纸（黑 / 白 / 黄 / 红 / 蓝 / 绿），无灰阶，4-bit 色码，静态显示。面板很可能属于 E Ink Spectra 6 一类（六色、面向电子价签 / 标牌），但**这一点未证实**，请在报告中区分"已确认的设备事实"与"对同类面板的推断"。

## 工具规则（本环境的降级映射）

- 搜索用 `WebSearch`（工作流里的 `web_search`）。中英文都用。
- 取网页用 `WebFetch` 或 `mcp__web_reader__webReader`（工作流里的 `fetch_content`）。一个失败换另一个，再失败就记为 `unfetched`。
- Feynman 的论文检索工具（`alpha_search` 等）在本环境不可用：论文请用 `WebSearch` 找摘要页、arXiv HTML 版、作者主页、出版社元数据页。
- **不要抓取 `.pdf` 链接**（规格书、论文 PDF 同样不抓）。只有 PDF 的资料：引用其 URL，状态标 `PDF 全文未读`，不得描述未读过的内容；若网页上有对该 PDF 内容的文字介绍，可引用网页文字并注明来源。
- GitHub 仓库元数据可用 `Bash` 执行 `gh api repos/<owner>/<repo> --jq '{full_name,description,language,license:.license.spdx_id,pushed_at}'`；失败则用 `WebFetch`。读源码用 raw.githubusercontent.com 或 GitHub 文件页。
- 本地可用 `Read`、`rg`、`grep` 读文件，用 `Write` / `Edit` 写输出文件。不要 clone、不要下载、不要执行任何第三方代码或二进制。
- 今天是 2026-11-30。

## 分工说明

T3 正在逐条审计已有文档 `docs/image-discretization-algorithms.html` 中所有链接的**存在性**。你不需要重复做存在性审计，但需要**精读**其中的电子纸相关仓库，判断它们实际做了什么（见问题 5）。

## 要回答的问题

1. **E Ink Spectra 6 的官方事实。** E Ink 官方对 Spectra 6 的描述：颜色数、分辨率、反射率 / 对比度、工作温度、刷新方式；E Ink 是否公开宣称过"通过图像处理 / 抖动可显示更多颜色（如 4096 色）"，原话与出处；E Ink 是否向客户提供图像处理工具或算法，是否有公开的图像准备建议。只记录能打开并读到的官方页面。
2. **六种墨水的实测色度。** 有无公开资料给出 Spectra 6（或同类六色电泳面板）六种颜色在 CIELAB 或其他色度空间中的实测值（论文、厂商规格、用户实测）。若没有，写明没有，并列出可查到的最接近的数据。
3. **学术研究。** 针对多色 / 六色电泳显示的色彩复现、色彩管理、抖动、图像质量评价的论文（SID、Journal of the Society for Information Display、Journal of Imaging Science and Technology、IEEE 等）。每篇记录：方法、数据、结论、是否有代码、读取状态。
4. **厂商与开发板的图像处理流程与示例代码。** Waveshare（PhotoPainter、7.3" Spectra 6 e-Paper 及其 wiki / Demo 中的图像转换代码）、Seeed Studio（reTerminal E1004 等）、GoodDisplay、Pimoroni（Inky Impression 系列，含 `inky` 库的图像处理与抖动做法）、Soldered 的 Inkplate 6 COLOR（固件 / 库中六色调色板映射与抖动的做法）、EPDiy 等开源驱动项目。每个记录：实际的算法步骤、关键参数（调色板的具体 RGB 值、所用色彩空间、抖动核、是否做色调映射 / gamma 补偿、是否线性缩放）、许可证、出处文件路径。
5. **精读已有文档点名的电子纸仓库。** `aitjcize/epaper-image-convert`、`paperlesspaper/epdoptimize`、`Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter`、`quark-zju` 的 Spectra6 gist、`cleishm/epaper-image`、`maet3608/reTerminal-E1004-ai-image`。已有文档对它们的描述是：第一个 "S 曲线色调映射 + 抖动 + 调色板优化"；第二个 "reduce → tone-map → dither 全流程 JS 库，带交互式调参工具"；第三个 "PhotoPainter（Spectra 6）的图片转换脚本，饱和度 / 亮度映射经验值"；第四个 "缩放 + 抖动一步到位的短脚本"；第五个 "把 RGB 行数据转成面板墨水码的 C 库"。请读 README 与核心源码，逐项确认这些描述是否属实，并提取具体参数。
6. **色调映射与 gamma 补偿的依据。** 电子纸的反射率—驱动关系、白态反射率、对比度等公开数据；有无文献或厂商资料说明"把 sRGB 图像直接映射到电子纸会偏灰 / 偏暗"以及推荐的补偿曲线（S 曲线、gamma 值、对比度拉伸）。每条注明是实测、厂商建议还是用户经验。
7. **对本项目的启示（标为 inference）。** 在固定六色、528×792、无灰阶的约束下，哪些预处理与量化参数有证据支持值得引入；哪些只是社区经验。

## 起始查询词（请扩展）

- E Ink Spectra 6 image processing 4096 colors press release
- E Ink Spectra 6 datasheet reflectance contrast color gamut L*a*b*
- "Spectra 6" dithering image processing algorithm SID paper
- six-color electrophoretic display color reproduction image quality evaluation paper
- Waveshare PhotoPainter image converter wiki; Waveshare 7.3 inch e-Paper Spectra 6 image processing
- Seeed reTerminal E1004 display image dithering wiki
- Pimoroni Inky Impression dithering 7 color python inky library
- Inkplate 6 COLOR palette dithering library drawImage source
- EPDiy six color e-paper image conversion
- e-paper photo washed out contrast gamma tone mapping dithering fix
- 中文：多色电子纸 图像处理 抖动 论文；六色电子纸 颜色 校正；Spectra 6 电子纸 图像 转换

## 输出要求

- 用中文写笔记；产品名、库名、函数名、论文标题保留原文，关键参数可附源码片段（短）。
- 结构：**证据表**（按 researcher.md：编号、来源、URL、关键断言、类型、置信度、读取状态）→ **研究发现**（按上面 7 个问题分节，每条断言带 `[n]`）→ **六色映射实现对照表**（项目 / 产品 → 调色板 RGB 值 → 色彩空间 → 抖动方法 → 是否色调映射 → 许可证 → 出处编号）→ **已有文档描述核实表**（仓库 | 文档描述 | 核实结论 | 证据）→ **编号来源列表** → **Coverage Status**（7 个问题逐个标 `done` / `blocked` / `needs follow-up`）。
- 每个列入的 URL 必须是你本次实际打开过的，写明打开结果（成功 / 404 / 需登录 / 被拦截）。打不开的只能注明"存在但未读取"，不得描述内容。
- 区分：直接读到的断言 / 多源推断 / 未解决问题。推断必须标 `inference`。
- 不要编造色度值、参数、产品规格。没读到就写没读到。
- 边搜边写入输出文件，不要把网页正文堆在上下文里。
- 建议规模：证据表 20–35 条；工具调用约 60–100 次，边际收益递减时停止。
- 完成后只向主代理返回不超过 5 行的摘要：文件路径、条目数、最重要的 3 个发现、受阻项。
