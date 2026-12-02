# 研究简报 T3：GitHub / 开源实现（含对已有文档的引用审计）

- **项目:** image-discretization-algorithms（普通图片 → 离散像素图的算法调研）
- **角色:** researcher。先读 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/researcher.md`，遵守其"完整性戒律"与输出格式。
- **日期:** 2026-11-30
- **输出文件:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-research-github.md`
- **最终用途:** 主代理据此撰写中文调研报告 `docs/image-discretization-algorithms.md`。读者是要在 macOS / iOS App（Swift）里实现这些算法的开发者。目标设备：528×792 六色电子纸（黑 / 白 / 黄 / 红 / 蓝 / 绿），无灰阶，4-bit 色码，静态显示。调色板由硬件固定。

## 工具规则（本环境的降级映射）

- 搜索用 `WebSearch`（工作流里的 `web_search`）。
- 取网页用 `WebFetch` 或 `mcp__web_reader__webReader`（工作流里的 `fetch_content`）。一个失败换另一个，再失败就记为 `unfetched`。
- GitHub 仓库存在性与元数据，优先用 `Bash` 执行 `gh api repos/<owner>/<repo> --jq '{full_name,description,language,license:.license.spdx_id,stars:.stargazers_count,pushed_at,archived}'`；若 `gh` 未登录或失败，改用 `WebFetch` 打开 `https://api.github.com/repos/<owner>/<repo>` 或仓库页面。注意匿名 API 有速率限制（每 IP 每小时 60 次），失败时退回网页。
- 读源码用 `WebFetch` 打开 `https://raw.githubusercontent.com/<owner>/<repo>/<branch>/<path>` 或 GitHub 文件页；记录读了哪个文件。
- 不要抓取 `.pdf`。不要 clone、不要下载、不要执行任何第三方代码或二进制。
- 本地可用 `Read`、`rg`、`grep` 读文件，用 `Write` / `Edit` 写输出文件。
- 今天是 2026-11-30。

## Part A：审计已有文档的引用（必做，先做）

读 `/Users/shiye/work/github/another-todoo/docs/image-discretization-algorithms.html`。这份文档是此前由 AI 生成的，它引用的仓库和链接**可能有不存在的**。请：

1. 抽出其中**每一个** `<a href>`，以及每一个被点名但没有链接的仓库 / 库（例如 "Pyxelate"、PyPI 的 "dithering"）。
2. 逐条打开核实：URL 是否可访问、仓库是否真实存在、语言、许可证、最近更新时间。
3. 把文档对该条目的**每一句描述性断言**列出来（例如 "mediancut.c 先按最长轴递归二分，再用 kmeans.c 迭代微调"、"TypeScript，6KB 零依赖"、"基于 Delaunay 三角剖分构造阈值矩阵"、"IJCNN 2022"、"沿 Hilbert 曲线传给前后邻居（LUV 空间）"、"S 曲线色调映射 + 抖动 + 调色板优化" 等），逐句标注你能否在 README / 源码中确认。
4. 给出审计表：`链接 / 名称 | 可访问 | 存在 | 语言 | 许可证 | 最近更新 | 文档断言 | 核实结论`，结论取值：`一致` / `部分不符（写明哪句不符）` / `描述无法确认（写明原因）` / **`不存在`** / `无法访问`。

## Part B：发现开源实现（先核实存在，再收录）

以下是候选线索，**未经本次验证**；不存在的直接丢弃，并另找你搜索到的其他实现。每个仓库记录：URL、语言、许可证、最近更新、覆盖的算法、是否支持"用户给定调色板"。

- 抖动：`makew0rld/didder`、`makew0rld/dither` 及作者的 "Ditherpunk" 博客系列、`robertkist/libdither`、`virtualritz/dithereens`、`mblode/blue-noise`、`dalpil/structure-aware-dithering`、`matejlou/tetrapal`、`asztr/BlueNoise`、`Penfore/dither_it`、PyPI `dithering`；Pillow 的抖动模式（`Image.Dither.*`，以官方文档为准）；ImageMagick 的 `-dither`（`FloydSteinberg` / `Riemersma` / 有序）与 `-colors` / `-remap`（以官方文档为准）；crates.io 上的 Rust 抖动库。
- 像素化 / 像素画：`giventofly/pixelit`、`yogthos/pixel-mosaic`、`gametorch/image_to_pixel_art_wasm`、`dimtoneff/ComfyUI-PixelArt-Detector`、`astropulse/pixelart`、`sd-webui-pixelart`、其他 ComfyUI 像素化节点、Shadertoy 上的像素化 shader、GPUImage 系列的 Pixellate 滤镜（Brad Larson 的 GPUImage / GPUImage3）。
- 量化 / 调色板：`ImageOptim/libimagequant`（pngquant 核心）、`IanManske/Okolors`、`Konvetto/pngmint`、`irisxu02/palette-generator-experiment`。
- **Apple 平台积木**（对 Swift 实现最有用，以 Apple 官方文档为准，注明最低系统版本）：Core Image 的 `CIPixellate`、`CIColorPosterize`、`CIHalftoneSpot`、`CIDotScreen`，以及是否存在名为 `CIDither` 的滤镜；MetalPerformanceShaders 的 `MPSImageQuantize`；Accelerate / vImage 中与量化、抖动、重采样相关的函数；Core Graphics 中与索引色 / 抖动相关的 API。
- 电子纸专用仓库由 T6 负责精读；本任务只做 Part A 里的存在性审计。

## Part C：源码级精读（挑最相关的约 10 个）

对最相关的仓库（优先：`didder`、`libdither`、`pixelit`、`libimagequant`、`Okolors`、一个蓝噪声实现、一个 Yliluoma 实现、Pillow 的抖动实现），读取核心源码文件，记录：算法步骤、关键参数（核矩阵、阈值矩阵尺寸、所用色彩空间、是否在线性光空间计算、扫描顺序、边界处理）、许可证（LICENSE 文件中的类型）、语言、最近更新时间。写明读了哪个文件；没读到的写没读到。

## 起始查询词（请扩展）

- github error diffusion dithering library floyd steinberg atkinson ostromoukhov custom palette
- github blue noise dither arbitrary palette
- github pixel art converter downscale palette custom
- github image quantization fixed palette nearest neighbor Lab
- Apple developer documentation Core Image CIPixellate CIColorPosterize CIDither
- MPSImageQuantize MetalPerformanceShaders documentation
- Pillow Image.Dither FloydSteinberg Ordered Rasterize documentation
- ImageMagick dither FloydSteinberg Riemersma documentation

## 输出要求

- 用中文写笔记；仓库名、函数名、论文标题保留原文，关键参数可附源码片段（短）。
- 结构：**Part A 审计表**（放最前面）→ **证据表**（按 researcher.md：编号、来源、URL、关键断言、类型、置信度、读取状态）→ **研究发现**（按 Part B 的类别与 Part C 分节，每条断言带 `[n]`）→ **算法参数速查表**（算法 → 核 / 参数 → 在哪个仓库哪个文件实现 → 许可证）→ **编号来源列表** → **Coverage Status**。
- 每个列入的 URL 必须是你本次实际打开过的，写明打开结果。打不开的只能注明"存在但未读取"，不得描述内容。
- 区分：直接读到的断言 / 多源推断 / 未解决问题。推断必须标 `inference`。
- 不要编造数字、参数、许可证类型。没读到就写没读到。
- 边搜边写入输出文件，不要把网页正文堆在上下文里。
- 建议规模：证据表 20–35 条；工具调用约 60–100 次（Part A 的审计必须完成），边际收益递减时停止。
- 完成后只向主代理返回不超过 5 行的摘要：文件路径、审计结果统计（一致 / 部分不符 / 不存在各几条）、最重要的 3 个发现、受阻项。
