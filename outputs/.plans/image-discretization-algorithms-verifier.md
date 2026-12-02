# Verifier 简报：核对引用与关键断言

- **角色:** 先读 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/verifier.md`，遵守其中的引用规则、来源核验与"结果溯源审计"。
- **输入:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-draft-numbered.md`
  - 正文里的方括号编号已经对应到第 15 节"来源"（138 个来源，按首次出现排序）。这一步是脚本完成的，不需要重做。
  - 每个来源末尾已标注读取等级与 2026-12-02 的存活检查结果。存活检查的原始记录在 `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-local-checks/` 下的 `url_check.tsv`、`source_map.tsv`、`source_map.log`。**不要再批量抓取 URL。**
- **输出:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-cited.md`
- **预算（硬约束）:** 最多 **24 次工具调用**，其中 `WebFetch` 不超过 14 次。取网页内容时在提示词里只问需要核对的那句话或那个数字。`WebFetch` 被拦截（403 / 503）时可改试 `mcp__web_reader__webReader` 一次，仍失败就记录为"未能核实"，不要臆断。GitHub 文件用 `Bash` 执行 `gh api repos/<owner>/<repo>/contents/<path>` 取回后用 grep 定位。
- 今天是 2026-12-02。

## 任务 A：逐条核对下列关键断言

对每一项，确认来源是否支持草稿里的**确切措辞与数字**。结果只有三种：`支持` / `部分支持（写明差异）` / `未能核实（写明原因）`。

1. **arXiv 2601.19117**（Maitra，k-means 量化）：原句 "in about half of the cases, k-means color quantization is best in the RGB space, while at other times, and especially for higher quantization levels (k), the CIE-XYZ colorspace is where it usually does better."；148 张图；k ∈ {8, 16, 32, 64}；用 VIF 评价；"There are two stages to color quantization, that is, choosing a palette of colors and then mapping the pixels…"。
2. **arXiv 1904.11293**（ΔE_NS）："CIE94 performed the best overall followed by CAM16-UCS, CAM02-UCS and CIEDE2000."；"No significant difference was found between the CAM02-UCS, the CAM16-UCS and the CIEDE2000 formulas…"；1,012 对色对；19 名观察者；适用范围 "smaller than 9.1 CIEDE2000 units"。
3. **arXiv 2606.05255**（Oklch+）：STRESS 29.09（Oklch+）、29.13（CIEDE2000）、47.35（Oklab）；"99.2% of pairs have C < 0.20"；单作者。
4. **arXiv 2202.04986**：原句 "…a modified error diffusion algorithm with distribution masks dynamically chosen as a function of the gray value."。
5. **arXiv 2304.12152**（深度强化学习半色调）：OVED 2.36 ms（CPU）、本法 28.38 ms（RTX 2080Ti）、SAED 435.25 ms（512×512）；PSNR(Näsänen) 31.642 对 33.052、SSIM 0.1610 对 0.0998、CSSIM 0.9236 对 0.9117；"As the number of available levels L increases, finally the CNN learns an identical mapping."。
6. **Ostromoukhov 2001 的摘要**：用 `Bash` 取 `https://api.openalex.org/works/doi:10.1145/383259.383326`，把 `abstract_inverted_index` 按位置重排成文本，确认其中含 "selected key intensity levels" 与 "smooth interpolation between the distribution coefficients corresponding to key levels" 两处原句；同时确认书目（SIGGRAPH 2001，pp. 567–572）。
7. **https://docs.paperlesspaper.de/panels/dke-7-inch**：CIELAB 数值（白 65.5、黑 22.9、红 27.4、黄 69.5、蓝 32.4、绿 41.8）；精度 "平均 6.31 ΔE00、最大 16.87 ΔE00"；S 曲线 g = 1.25 加 chroma ×1.30 把明度对比误差从 20.73 降到 5.37；g = 1.50、×1.65 为 6.72；实测色板加蛇形 Floyd–Steinberg 3.33–3.58 对纯色板 5.42；最近色不抖动 0.83 与 10.41；黑墨水三个位置间最大 14.51 ΔE00。
8. **`robertkist/libdither`**：`dither_varerrdiff.c` 里按源像素值索引的 `coef_offs = (int)(px * 255.0 + 0.5)`，以及注释 "implementing Ostromoukhov's and Zhou Fang's approach"；README 里的 "Libdither works in linear color space"。
9. **E Ink 官方页面**：获奖新闻稿含 "a 60,000 color gamut" 与 "advanced color imaging algorithm"；产品页含 "Up to 200 pixels per inch"、"30:1"、"0-50"；这四个页面（产品页、获奖稿、上市稿、九色稿）都不含 "4096"。
10. **Adobe "Convert between color modes"**："useful for preserving fine lines and text"；"an error-diffusion process, starting at the pixel in the upper-left corner"；Diffusion 是 "a less-structured dither than the Pattern option"；None 是 "creating a posterized effect"。
11. **https://surma.dev/things/ditherpunk/**："the Atkinson diffusion matrix contains six ones, but is normalized using 1/8"。
12. **https://bisqwit.iki.fi/story/howto/dither/jy/**：阈值矩阵是标准 Bayer 矩阵、随调色板变化的是混合方案；gamma 校正（γ ≈ 2.2）必不可少的说法；"penalizing pairs whose colors differ greatly"。
13. **US10467984B2**（E Ink）：优先权 2017-03-06、状态 Active、"Adjusted expiration 2038-03-12"；发明内容里 "to produce a modified palette" 的描述。Google Patents 可能返回 503、Justia 可能 403；都失败就记"未能核实"，不要改写草稿里的数字。
14. **`makew0rld/dither`**：`dither.go` 里关于蛇形的注释 "goes right-to-left every other line. This greatly reduces line-type artifacts."；以及在线性 RGB 空间求最近色的注释。
15. **`pbkx/dithr`**：`src/data/variable.rs` 的 `OSTROMOUKHOV_COEFFS` 为 256 项、首项 `(13, 0, 5, 18)`；README 的 References 里有 Ostromoukhov 论文 PDF 的链接。

如果预算允许，再做：重跑 `python3 -I /Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-local-checks/simulate_ostromoukhov_index.py <repo_root> <两个 bmp>`（bmp 在同目录 `tmp/` 下），核对第 12.2 节表格里的数字与日志一致。

## 任务 B：检查被拦截站点的使用

第 15 节里标了"站点拦截脚本访问"或"站点限流"的来源（ACM DL、Adobe、Google Patents、Justia、ScienceDirect）：逐个看它们是否被用来支撑正文里的关键数字或结论。是，且任务 A 没覆盖到的，用一次 `WebFetch` 核实；否，或核实不了，在"核验记录"里如实列出。

## 任务 C：处理无法溯源的断言

- 只以任务 A、B 的核对结果与研究笔记为依据。**不要新增任何事实、数字或来源。**
- 对应来源不支持、或笔记里找不到依据的断言：软化措辞或删除。
- 不要改动章节结构、表格与小节编号。第 12.2 节对本地脚本的描述、第 2 节的方法说明、第 8 节的风险提示，除非确有错误，否则不要改。

## 任务 D：落盘

1. 在文末新增 `## 16. 核验记录`，包含三张清单：
   - 核对通过：项号、来源、核对到的原句或数字（可截短）；
   - 被软化或删除：原句、处理方式、原因；
   - 未能核实：项号、原因（拦截、超时、来源未读到）。
2. 把文件头部的状态行改为 `**状态：** 已完成引用核验（结果见第 16 节）· **日期：** 2026-12-02`。
3. 保存为 `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-cited.md`（整份文档，不是差异）。
4. 只向主代理回复不超过 6 行：文件路径、任务 A 通过 / 部分支持 / 未能核实各几项、被软化或删除的断言数、最重要的 3 处差异。
