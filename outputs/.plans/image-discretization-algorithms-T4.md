# 研究简报 T4：专利与开源许可证

- **项目:** image-discretization-algorithms（普通图片 → 离散像素图的算法调研）
- **角色:** researcher。先读 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/researcher.md`，遵守其"完整性戒律"与输出格式。
- **日期:** 2026-11-30
- **输出文件:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-research-patents.md`
- **最终用途:** 主代理据此撰写中文调研报告 `docs/image-discretization-algorithms.md`。读者是开发 macOS / iOS App（Swift，可能上架 App Store）的开发者，想了解实现"图片 → 六色离散像素图"相关算法时的专利与许可风险。目标设备：528×792 六色电子纸（黑 / 白 / 黄 / 红 / 蓝 / 绿）。

## 工具规则（本环境的降级映射）

- 检索专利用 `WebSearch` 加站点限定（如 `site:patents.google.com`），再用 `WebFetch` 或 `mcp__web_reader__webReader`（工作流里的 `fetch_content`）打开 Google Patents 的专利页。Espacenet、USPTO、CNIPA 页面可作为补充。一个失败换另一个，再失败就记为 `unfetched`。
- Feynman 的检索工具（`alpha_search` 等）在本环境不可用。
- **不要抓取 `.pdf` 链接**（专利 PDF 同样不抓）。只根据你读到的专利页摘要、权利要求和法律状态栏描述。
- GitHub 仓库的许可证可用 `Bash` 执行 `gh api /repos/<owner>/<repo>/license --jq '.license.spdx_id,.path'`，或用 `WebFetch` 打开 LICENSE 文件；读不到就写"未核实"。
- 本地可用 `Read`、`rg`、`grep` 读文件，用 `Write` / `Edit` 写输出文件。不要 clone、不要下载、不要执行任何第三方代码或二进制。
- 今天是 2026-11-30。

## 要回答的问题

1. **电子纸多色图像处理专利。** E Ink 及其他电子纸 / 电泳显示厂商在"多色电子纸的图像处理、抖动、色彩映射、查找表、波形"方向的专利：找 8–12 件最相关的。
2. **经典半色调 / 抖动专利（背景）。** 误差扩散、有序抖动、蓝噪声掩膜等方面的早期专利（如 Ulichney 的蓝噪声相关工作，以及打印 / 显示厂商的误差扩散改进专利）。它们多半已到期，请给出公开号与页面显示的状态，说明"经典算法本身是否仍受有效专利保护"。
3. **图像像素化 / 像素画生成专利。** 与"把图片转成像素画 / 像素化风格化"相关的专利，覆盖 CN（如腾讯、网易、字节跳动、美图、京东方、华为、荣耀、OPPO、vivo、小米、阿里等）、US（如 Adobe、Apple、Google、Snap）、KR、JP：找 5–10 件。
4. **电子纸上的色彩量化 / 抖动增阶专利。** 例如在黑白电子纸上用抖动做灰阶、在四色 / 六色电子纸上用误差扩散表现更多颜色。
5. **每件专利记录:** 公开号、标题（原文 + 中文概括）、受让人、优先权日、公开日、Google Patents 显示的法律状态、预期届满时间（按"优先权日 + 20 年"估算，并注明未计入期限调整 / 延长）、摘要要点（只基于你读到的摘要或权利要求页）、与本项目的相关性（高 / 中 / 低 + 一句理由）。
6. **开源许可证核对。** 读取 LICENSE 文件或仓库页面的许可证标识：`ImageOptim/libimagequant`（pngquant 核心，是否 GPLv3 + 商业双许可）、`makew0rld/didder`、`makew0rld/dither`、`robertkist/libdither`、`giventofly/pixelit`、`virtualritz/dithereens`、`dalpil/structure-aware-dithering`、`astropulse/pixelart`、Pillow（py-pillow/Pillow）、ImageMagick。逐个写明：许可证类型、对"闭源 App 分发（含 App Store）"有什么要求、是否允许只借鉴算法思路而自行实现。
7. **Ostromoukhov 系数表与 Atkinson 抖动。** SIGGRAPH 2001 论文的系数表、Macintosh 的 Atkinson 抖动，有无专利或使用限制的公开信息。
8. **风险提示而非法律意见。** 结论只做风险提示；状态不确定就写不确定，不要写"可以自由使用"这类法律结论。

## 起始查询词（请扩展）

- site:patents.google.com electrophoretic display dithering multicolor image processing
- site:patents.google.com electrophoretic display "lookup table" color image conversion E Ink
- site:patents.google.com "error diffusion" color palette display E Ink Composites
- site:patents.google.com Ulichney blue noise mask halftone
- patent "error diffusion" image display Canon Seiko Epson Hewlett-Packard Xerox Samsung
- patent pixel art image conversion "pixel art" generation style
- 专利 像素化 图像 处理 方法 像素画；专利 电子纸 抖动 灰度 显示 方法；专利 误差扩散 调色板 颜色量化 电泳显示
- 特許 ドット 拡散 電子ペーパー 多色；특허 픽셀화 이미지 (if useful)

## 输出要求

- 用中文写笔记；专利标题、受让人、许可证名称保留原文。
- 结构：**专利清单表**（按问题 1–4 分组：公开号 | 标题 | 受让人 | 优先权日 | 法律状态 | 预期届满 | 相关性 | 读取状态 | URL）→ **证据表**（按 researcher.md：编号、来源、URL、关键断言、类型、置信度、读取状态）→ **研究发现**（每条断言带 `[n]`）→ **开源许可证表**（仓库 | 许可证 | 对闭源分发的要求 | 核实方式）→ **风险提示清单**（明确标注"非法律意见"）→ **编号来源列表** → **Coverage Status**（问题 1–8 逐个标 `done` / `blocked` / `needs follow-up`）。
- 每个列入的 URL 必须是你本次实际打开过的，写明打开结果。只在搜索结果里见到、没有打开页面的专利，单列为"搜索结果线索（未核实）"，不得写其权利要求内容。
- 区分：直接读到的断言 / 多源推断 / 未解决问题。推断必须标 `inference`。
- 不要编造专利号、日期、状态。没读到就写没读到。
- 边搜边写入输出文件，不要把网页正文堆在上下文里。
- 建议规模：核实 15–25 件专利、10 个左右许可证；工具调用约 60–100 次，边际收益递减时停止。
- 完成后只向主代理返回不超过 5 行的摘要：文件路径、核实到的专利数、最重要的 3 个发现、受阻项。
