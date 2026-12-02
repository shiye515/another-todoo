# 调研笔记：GitHub / 开源实现（含对已有文档的引用审计）

- **状态：部分完成（因额度中断，等待续作）**
- **项目：** image-discretization-algorithms（普通图片 → 离散像素图）
- **日期：** 2026-11-30 起笔，2026-12-01 落盘
- **简报：** `outputs/.plans/image-discretization-algorithms-T3.md`
- **审计对象：** `docs/image-discretization-algorithms.html`（本次已全文读取，下文以 L行号 指代）

## 已做 / 未做一览

| 部分 | 状态 | 说明 |
|---|---|---|
| Part A · 存在性与元数据（23 个仓库 + 2 个 gist） | **已完成** | 全部用 `gh api`（已登录）打开 `https://api.github.com/repos/<owner>/<repo>` 与 `https://api.github.com/gists/<id>`，查询时间 2026-11-30 |
| Part A · 4 个非 GitHub 链接 | **未开始** | PyPI `dithering`、compuphase.com、makeworld.space、giventofly.github.io 均未抓取 |
| Part A · 描述性断言逐句核实（读 README / 源码） | **未开始** | 没有读取任何仓库的 README 或源码。下表结论只到"仓库元数据 + 仓库自述描述"这一层 |
| Part B · 发现开源实现 | **未开始** | 没有做任何新检索（仅有一处从元数据里得到的线索，见研究发现 F7） |
| Part C · 源码级精读 | **未开始** | — |
| dithr 核实 | **未开始** | 只执行过 1 次搜索，未打开任何页面，见文末专节 |

> **阅读本文件时请注意：** 下面凡写"一致"的，都只表示"文档的说法与 GitHub 上该仓库的语言、许可证字段、仓库描述文本对得上"，**不表示**已读 README / 源码确认了算法细节。所有"未读"的地方都已逐条标出，没有凭记忆补写。

---

## Part A 审计表

`docs/image-discretization-algorithms.html` 正文共有 31 处 `<a href>`，去重后 **29 个唯一链接**（`giventofly/pixelit` 与 `makew0rld/dither` 各出现 2 次）。其中 25 个（23 个仓库 + 2 个 gist）已核实，**全部存在，没有发现虚构的仓库**。

**核实口径：**
- "可访问 / 存在"：GitHub 条目经 API 核实（没有打开网页本身）。
- "语言"：GitHub API 的主语言字段。
- "许可证"：GitHub API 识别的 SPDX。`NOASSERTION` 表示仓库有许可文件但 GitHub 无法归类（文件内容本次**未读**）；"无"表示 GitHub 未检测到许可证。
- "最近更新"：`pushed_at`（最后一次 push），括号内为 star 数。
- **审计统计（29 个链接）：一致 9 / 部分不符 5 / 描述无法确认 11 / 不存在 0 / 无法访问 0 / 未开始 4。**

### A-1 GitHub 仓库与 gist（25 条）

| # | 链接 / 名称 | 可访问 | 存在 | 语言 | 许可证 | 最近更新 | 文档断言 | 核实结论 |
|---|---|---|---|---|---|---|---|---|
| A1 | `https://github.com/giventofly/pixelit`（L132、L193） | 是（经 API） | 是 | JavaScript | MIT | 2026-11-03（1792★） | "JS，网格降采样 + 调色板映射的代表性实现"；"网格降采样 → 可选调色板 → 可选抖动，是像素画转换最流行的参考实现。其'降采样后映射'与本项目裁剪→量化顺序一致" | **描述无法确认**：只核实了语言 JS 一致；仓库描述仅 "Create pixel art from an image"。README 未读，无法确认"网格降采样 / 可选调色板 / 可选抖动"。"最流行"是主观最高级，无法核实 |
| A2 | `https://github.com/IanManske/Okolors`（L136） | 是（经 API） | 是 | Rust | Apache-2.0 | 2026-11-18（86★） | "（Rust）用 Oklab k-means 做调色板生成，其色彩空间转换代码可直接借鉴到最近邻映射" | **一致**：仓库描述为 "Generate a color palette from an image using k-means clustering in the Oklab color space."。后半句是文档自己的建议，源码未读 |
| A3 | `https://gist.github.com/mieki256/de2e21417528f724da4853cc30d9ef95`（L140） | 是（经 API） | 是 | Python | 未获取（gist 无 SPDX 字段；文件内是否声明未读） | 2025-01-08（创建 2022-07-07） | "算法原文与多语言实现见 mieki256 的 Python 移植" | **部分不符**：该 gist 只含 1 个文件 `yliluoma_ordered_dither.py`（32084 字节），描述为 "Yliluoma's ordered dithering algorithm 1, 2, 3. Python version."。"Python 移植"成立，但这个链接本身**不含**"算法原文"与"多语言实现" |
| A4 | `https://github.com/makew0rld/dither`（L140、L178） | 是（经 API） | 是 | Go | MPL-2.0 | 2025-02-25（467★） | "Go 库 makew0rld/dither 亦有实现"（指 Yliluoma）；"makew0rld/dither（Go）与 CLI didder 支持自定义误差扩散矩阵与有序抖动，是读实现的最佳仓库" | **描述无法确认**：语言 Go 一致，仓库描述仅 "A fast, correct image dithering library in Go."。是否实现 Yliluoma、是否支持自定义矩阵与有序抖动，README 未读 |
| A5 | `https://github.com/ImageOptim/libimagequant`（L151） | 是（经 API） | 是 | **Rust**（GitHub 主语言） | `NOASSERTION`（许可文件是 `COPYRIGHT`，内容未读） | 2026-06-21（941★） | "pngquant 的核心：`mediancut.c` 先把色彩空间按最长轴递归二分，再用 `kmeans.c` 迭代微调。是'生成 N 色调色板'的事实标准，注意其许可是 GPLv3 + 商业授权" | **部分不符**：① GitHub 主语言是 **Rust**，文档用 `.c` 文件名暗示它是 C；`mediancut.c` / `kmeans.c` 现在是否还存在**未核实**。② "许可是 GPLv3 + 商业授权"**无法确认**：API 返回 `NOASSERTION`，`COPYRIGHT` 未读。③ "pngquant 的核心"与仓库描述 "Palette quantization library that powers pngquant and other PNG optimizers" 一致。④ 二分 / 迭代细节、"事实标准"均未核实 |
| A6 | `https://github.com/irisxu02/palette-generator-experiment`（L155） | 是（经 API） | 是 | Python | MIT | 2024-02-11（0★） | "k-means / median cut / octree 三方对比的可视化工具" | **一致**：仓库描述为 "Web tool for extracting color palettes from images using k-means, median cut, octree algorithms."。文档前面那句"Octree 速度优于 Median Cut、质量略低"是否由该仓库的对比得出，README 未读 |
| A7 | `https://github.com/Konvetto/pngmint`（L159） | 是（经 API） | 是 | TypeScript | MIT | 2026-11-30（1★） | "TypeScript，6KB 零依赖：精确直方图 + median cut + k-means + 选择性抖动，代码结构适合当'最小可读实现'来读" | **一致**（已核实部分）：TypeScript、6 kB、零依赖与仓库描述吻合（"Palette PNG quantizer in pure TypeScript, zero dependencies, 6 kB, no wasm…"）。算法组成（直方图 / median cut / k-means / 选择性抖动）未读源码 |
| A8 | `https://github.com/robertkist/libdither`（L170、L285） | 是（经 API） | 是 | C | `NOASSERTION`（许可文件是 `LICENSE`，内容未读） | 2025-10-05（138★） | "ANSI C99、零依赖，误差扩散 + 有序抖动全家桶"；"补充误差扩散核（Sierra/Stucki/Jarvis）… 参考实现 libdither" | **描述无法确认**：语言 C 一致，仓库描述仅 "A C library for color and black-and-white image dithering"。C99、零依赖、具体核清单均未读 README；**许可证类型未确认** |
| A9 | `https://github.com/Penfore/dither_it`（L170） | 是（经 API） | 是 | Dart | MIT | 2025-10-14（6★） | "Dart" | **一致**：仓库描述 "DitherIt is a Dart library that implements various dithering algorithms."。具体算法未读 |
| A11 | `https://github.com/virtualritz/dithereens`（L174、L267） | 是（经 API） | 是 | Rust | **无**（GitHub 未检测到许可证） | 2025-10-30（1★） | "Rust，预计算蓝噪声表" | **描述无法确认**：语言 Rust 一致；该仓库**没有描述**，README 未读，无法确认"预计算蓝噪声表"。另注意：没有检测到许可证 |
| A12 | `https://github.com/mblode/blue-noise`（L174、L267） | 是（经 API，返回的是改名后的仓库） | 是（**已改名**） | Rust | MIT | 2026-10-15（17★） | "mblode/blue-noise（Rust）" | **部分不符**：仓库已改名为 **`mblode/blue-noise-rust`**（API 对旧名返回新名）。其描述是 "Black and white image dithering using blue noise"，即**黑白两色**抖动 |
| A13 | `https://github.com/mblode/blue-noise-typescript`（L174） | 是（经 API） | 是 | TypeScript | MIT | 2026-11-30（1★） | "及其 TS 移植" | **描述无法确认**：语言 TypeScript 一致；描述为 "Dither an image to two colors with blue noise, and generate the tileable noise textures to do it with"（两色）。它是不是 blue-noise-rust 的"移植"，README 未读 |
| A15 | `https://github.com/makew0rld/didder`（L178） | 是（经 API） | 是 | Go | GPL-3.0 | 2026-02-04（534★） | "CLI makew0rld/didder 支持自定义误差扩散矩阵与有序抖动，是读实现的最佳仓库" | **描述无法确认**：CLI（仓库描述 "An extensive, fast, and accurate command-line image dithering tool."）与语言 Go 一致；"自定义误差扩散矩阵 / 有序抖动" README 未读 |
| A17 | `https://github.com/dalpil/structure-aware-dithering`（L182） | 是（经 API） | 是 | Python | MIT | 2026-10-23（53★） | "尝试超越 FS 的结构保持扩散" | **一致**：仓库描述 "Experiments with structure-aware, error diffusion dithering algorithms, and other ways to improve beyond Floyd-Steinberg." |
| A18 | `https://github.com/matejlou/tetrapal`（L182） | 是（经 API） | 是 | C | MIT | 2023-12-06（21★） | "（C）：任意调色板的有序抖动，基于 Delaunay 三角剖分构造阈值矩阵" | **描述无法确认**：语言 C、"任意调色板"、"Delaunay"与仓库描述吻合；但描述的原话是 "Creates a **tetrahedral tessellation** from a colour palette via 3D Delaunay triangulation for use in arbitrary-palette colour image dithering."——说的是"四面体剖分"，**没有提"阈值矩阵"，也没有提"有序"**。README 未读，不能判定文档这句对错 |
| A19 | `https://github.com/asztr/BlueNoise`（L182） | 是（经 API） | 是 | Python | **无**（GitHub 未检测到许可证） | 2022-09-02（4★） | "用无监督学习快速生成蓝噪声（IJCNN 2022），附多 bit 抖动脚本" | **一致**（已核实部分）：仓库描述 "Code repository for the paper "Fast Blue Noise Generation via Unsupervised Learning" (IJCNN 2022)"。"附多 bit 抖动脚本"未读。另注意：没有检测到许可证 |
| A21 | `https://github.com/yogthos/pixel-mosaic`（L197） | 是（经 API） | 是 | JavaScript | MIT | 2026-03-07（40★） | "降采样时做边缘感知（避免边缘被平均糊掉），色彩量化用'最大化多样性'策略——对保留轮廓很有效" | **描述无法确认**：仓库描述仅 "pixel-mosaic converts images into pixel art and preserves features while downscaling"。"边缘感知""最大化多样性"的具体做法未读 |
| A22 | `https://github.com/gametorch/image_to_pixel_art_wasm`（L201） | 是（经 API） | 是 | Rust | MIT | 2025-07-23（169★） | "Rust→WASM：自定义色数或用户提供调色板做 K-means 像素画，浏览器端性能参考" | **一致**（已核实部分）：仓库描述 "An open source "Rust ↦ WASM, k-Means Color Quantization" crate for Image-to-Pixel-Art conversions in the browser"。"自定义色数或用户提供调色板"未读 README |
| A23 | `https://github.com/dimtoneff/ComfyUI-PixelArt-Detector`（L205） | 是（经 API） | 是 | Python | MIT | 2025-10-31（456★） | "生成、降采样、换调色板与像素画修复的 ComfyUI 节点，展示了'先量化后修复'的反向管线" | **一致**：仓库描述 "Generate, downscale, change palletes and restore pixel art images with SDXL. Nodes for Astropulse/pixeldetector, Palette Loader from Image, Grid view …" |
| A24 | `https://github.com/aitjcize/epaper-image-convert`（L215） | 是（经 API） | 是 | **JavaScript** | MIT | 2026-10-04（13★） | "Python · 库 + CLI"；"S 曲线色调映射（补偿电子纸低反射率下的对比度）+ 抖动 + 调色板优化" | **部分不符**：① 语言应为 **JavaScript**，文档写的是 **Python**。② "库 + CLI"与仓库描述 "Advance epaper image conversion library and CLI" 一致。③ "S 曲线色调映射 / 抖动 / 调色板优化" README 未读 |
| A25 | `https://github.com/paperlesspaper/epdoptimize`（L219、L261） | 是（经 API） | 是 | **TypeScript**（GitHub 主语言） | Apache-2.0 | 2026-11-29（242★） | "JavaScript · 库 + 交互工具"；"reduce → tone-map → dither 全流程 JS 库，带交互式调参工具" | **部分不符（轻微）**：GitHub 主语言是 **TypeScript**，文档写 JavaScript；仓库自述是 "A JavaScript library for reducing image colors and dithering them to fit (color) eInk displays…"，属口径差异。"tone-map"一步与"交互式调参工具"未读 |
| A26 | `https://github.com/Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter`（L223） | 是（经 API） | 是 | Python | **无**（GitHub 未检测到许可证） | 2025-09-06（40★） | "Script"；"Waveshare PhotoPainter（Spectra 6，六色）的图片转换脚本——调色板与本项目完全同族，其饱和度/亮度映射经验值可直接对照" | **描述无法确认**：该仓库**没有描述**，README 未读。目前只有仓名支持"PhotoPainter / Spectra 6"；"六色""同族""饱和度/亮度映射经验值"均未核实 |
| A27 | `https://github.com/quark-zju/e488eb206ba66925dc23692170ba49f9`（gist，L227） | 是（经 API） | 是 | Python | 未获取（gist 无 SPDX 字段） | 2026-11-16（创建 2025-11-24） | "quark-zju 的 Spectra6 处理脚本（gist）" "Python" "`epd-dither-resize-spectra6.py`：缩放 + 抖动一步到位的短脚本" | **一致**：文件名 `epd-dither-resize-spectra6.py`（7006 字节）、语言、描述 "Process image for spectra 6 color e-ink display (Waveshare ESP32-S3 PhotoPainter) use-cases" 都对得上。**文件内容未读** |
| A28 | `https://github.com/cleishm/epaper-image`（L231） | 是（经 API） | 是 | C | `NOASSERTION`（许可文件是 `LICENSE`，内容未读） | 2026-11-28（0★） | "C11 · 库"；"把 RGB 行数据转成面板墨水码的 C 库——与本项目 payload 编码层（4bit 色码 + 方向校准）同层" | **描述无法确认**："C11 library that converts images for e-paper panels"与描述一致；"RGB 行数据 → 面板墨水码"未读；**许可证类型未确认** |
| A29 | `https://github.com/maet3608/reTerminal-E1004-ai-image`（L235） | 是（经 API） | 是 | C++ | **无**（GitHub 未检测到许可证） | 2026-09-07（1★） | "示例项目"；"Spectra 6 上展示 AI 生成图的完整示例，含降色流程" | **描述无法确认**：仓库描述 "AI generated images on reTerminal E1004 6 color e-paper display" 支持"6 色电子纸 + AI 生成图"；是否为"Spectra 6"、是否"含降色流程"，README 未读 |

（编号 A10、A14、A16、A20 是下面 A-2 的 4 个未抓取链接，为与文档出现顺序对应而跳号。）

### A-2 非 GitHub 链接（4 条，全部未开始）

| # | 链接 | 可访问 | 存在 | 语言 | 许可证 | 最近更新 | 文档断言 | 核实结论 |
|---|---|---|---|---|---|---|---|---|
| A10 | `https://pypi.org/project/dithering`（L170） | **未尝试** | 未核实 | 未核实 | 未核实 | 未核实 | "PyPI 的 dithering（Rust 后端，支持线性光处理）" | **未开始**：没有抓取该页，"Rust 后端""线性光处理"均未核实 |
| A14 | `https://www.compuphase.com/riemer.htm`（L178） | **未尝试** | 未核实 | — | — | — | "算法原文见 Compuphase: Riemersma dither"；"误差只沿 Hilbert 曲线传给前后邻居（LUV 空间），只加权 2 个像素却避免了一切方向性纹理" | **未开始**：没有抓取该页 |
| A16 | `https://www.makeworld.space/2021/02/dithering.html`（L178） | **未尝试** | 未核实 | — | — | — | "作者博客 Ditherpunk 2 讲透实现细节" | **未开始**：没有抓取该页；文章标题、是否为系列第 2 篇均未核实 |
| A20 | `https://giventofly.github.io/pixelit`（L193） | **未尝试** | 未核实 | — | — | — | "在线版 pixelit" | **未开始**：没有抓取该页 |

### A-3 被点名但没有链接的名称

| 名称（位置） | 性质 | 核实结论 |
|---|---|---|
| **Pyxelate**（L100，与 PixelIt、libimagequant 并列） | 被称为一个像素化 / 量化工具 | **未开始**：文档没给链接，本次也没有检索。存在性、语言、许可证均未核实 |
| **pngquant**（L151，"pngquant 的核心"） | 工具 | **间接确认**：只在 libimagequant 的仓库描述里出现（"…that powers pngquant and other PNG optimizers"）[5]。pngquant 自己的仓库 / 主页没有打开 |
| `mediancut.c`、`kmeans.c`（L151） | 文件名 | **未核实**：见 A5（libimagequant 主语言现为 Rust） |
| `epd-dither-resize-spectra6.py`（L228） | 文件名 | **一致**：gist 文件列表里确有此文件 [23]；内容未读 |
| Floyd–Steinberg / Atkinson / Ostromoukhov / Sierra（Lite）/ Stucki / Jarvis（L169–170、L282） | 算法名 | 不是软件，不属链接审计范围；文档没有给出来源，本次未审计 |
| Bayer / void-and-cluster（L173–174）、Yliluoma（L139–140、L276）、Riemersma / Hilbert / LUV（L177–178、L270）、Median Cut / Octree / K-means（L150–159、L288–291） | 算法名 | 同上 |

### A-4 Part A 小结

- **不存在：0 条。** 没有发现文档凭空捏造的仓库。
- **部分不符：5 条。**
  1. `mblode/blue-noise` 已改名为 `mblode/blue-noise-rust`（A12）。
  2. `aitjcize/epaper-image-convert` 是 **JavaScript**，文档写 Python（A24）。
  3. `ImageOptim/libimagequant` 主语言是 **Rust**；文档的 `mediancut.c` / `kmeans.c` 与"GPLv3 + 商业授权"都没有得到确认（A5）。
  4. `paperlesspaper/epdoptimize` 主语言是 **TypeScript**，文档写 JavaScript（轻微，仓库自述为 JS 库）（A25）。
  5. mieki256 gist 只有 1 个 Python 文件，不含文档所说的"算法原文与多语言实现"（A3）。
- **一致：9 条**（A2、A6、A7、A9、A17、A19、A22、A23、A27），都只到"仓库描述"这一层。
- **描述无法确认：11 条**（A1、A4、A8、A11、A13、A15、A18、A21、A26、A28、A29）。
- **未开始：4 条**（A10、A14、A16、A20），外加被点名的 Pyxelate。
- **需要特别提醒主代理的两点：**
  - 文档里涉及**许可证**的三处说法都还没有被证实：libimagequant（文档说 GPLv3 + 商业授权）、libdither、cleishm/epaper-image——这三个仓库 GitHub 都返回 `NOASSERTION`，许可文件内容未读 [26][27][28]。
  - 另有 4 个仓库 GitHub **没有检测到许可证**：virtualritz/dithereens [10]、asztr/BlueNoise [16]、Toon-nooT/PhotoPainter… [22]、maet3608/reTerminal-E1004-ai-image [25]。如果打算借鉴其代码，需要先读清许可。

---

## 证据表

本次实际打开的只有：本地文档 1 份、本地 Swift 文件 1 份、GitHub API 端点 28 个。**没有打开任何 README、源码或第三方网页。** 类型一栏的 "primary" 指 GitHub API 返回的仓库元数据（仓库自己的字段与描述）。

| # | 来源 | URL | 关键断言 | 类型 | 置信度 | 读取状态 |
|---|---|---|---|---|---|---|
| 1 | giventofly/pixelit — GitHub API 元数据 | https://api.github.com/repos/giventofly/pixelit | JavaScript；MIT；pushed 2026-11-03；1792★；描述 "Create pixel art from an image" | primary | high | 已打开（gh api，2026-11-30） |
| 2 | IanManske/Okolors — GitHub API 元数据 | https://api.github.com/repos/IanManske/Okolors | Rust；Apache-2.0；pushed 2026-11-18；86★；描述 "Generate a color palette from an image using k-means clustering in the Oklab color space." | primary | high | 已打开（gh api） |
| 3 | mieki256 gist — GitHub API | https://api.github.com/gists/de2e21417528f724da4853cc30d9ef95 | 1 个文件 `yliluoma_ordered_dither.py`（Python，32084 字节）；描述 "Yliluoma's ordered dithering algorithm 1, 2, 3. Python version."；创建 2022-07-07，更新 2025-01-08 | primary | high | 已打开（gh api）；**文件内容未读** |
| 4 | makew0rld/dither — GitHub API 元数据 | https://api.github.com/repos/makew0rld/dither | Go；MPL-2.0；pushed 2025-02-25；467★；描述 "A fast, correct image dithering library in Go." | primary | high | 已打开（gh api） |
| 5 | ImageOptim/libimagequant — GitHub API 元数据 | https://api.github.com/repos/ImageOptim/libimagequant | 主语言 Rust；许可 SPDX 为 NOASSERTION；pushed 2026-06-21；941★；描述 "Palette quantization library that powers pngquant and other PNG optimizers" | primary | high | 已打开（gh api） |
| 6 | irisxu02/palette-generator-experiment — GitHub API 元数据 | https://api.github.com/repos/irisxu02/palette-generator-experiment | Python；MIT；pushed 2024-02-11；0★；描述 "Web tool for extracting color palettes from images using k-means, median cut, octree algorithms." | primary | high | 已打开（gh api） |
| 7 | Konvetto/pngmint — GitHub API 元数据 | https://api.github.com/repos/Konvetto/pngmint | TypeScript；MIT；pushed 2026-11-30；1★；描述 "Palette PNG quantizer in pure TypeScript, zero dependencies, 6 kB, no wasm…" | primary | high | 已打开（gh api） |
| 8 | robertkist/libdither — GitHub API 元数据 | https://api.github.com/repos/robertkist/libdither | C；许可 SPDX 为 NOASSERTION；pushed 2025-10-05；138★；描述 "A C library for color and black-and-white image dithering" | primary | high | 已打开（gh api） |
| 9 | Penfore/dither_it — GitHub API 元数据 | https://api.github.com/repos/Penfore/dither_it | Dart；MIT；pushed 2025-10-14；6★；描述 "DitherIt is a Dart library that implements various dithering algorithms." | primary | high | 已打开（gh api） |
| 10 | virtualritz/dithereens — GitHub API 元数据 | https://api.github.com/repos/virtualritz/dithereens | Rust；**无许可证**；pushed 2025-10-30；1★；**无描述** | primary | high | 已打开（gh api） |
| 11 | mblode/blue-noise-rust（旧名 mblode/blue-noise）— GitHub API 元数据 | https://api.github.com/repos/mblode/blue-noise | API 返回 `full_name = mblode/blue-noise-rust`；Rust；MIT；pushed 2026-10-15；17★；描述 "Black and white image dithering using blue noise" | primary | high | 已打开（gh api） |
| 12 | mblode/blue-noise-typescript — GitHub API 元数据 | https://api.github.com/repos/mblode/blue-noise-typescript | TypeScript；MIT；pushed 2026-11-30；1★；描述 "Dither an image to two colors with blue noise, and generate the tileable noise textures to do it with" | primary | high | 已打开（gh api） |
| 13 | makew0rld/didder — GitHub API 元数据 | https://api.github.com/repos/makew0rld/didder | Go；GPL-3.0；pushed 2026-02-04；534★；描述 "An extensive, fast, and accurate command-line image dithering tool." | primary | high | 已打开（gh api） |
| 14 | dalpil/structure-aware-dithering — GitHub API 元数据 | https://api.github.com/repos/dalpil/structure-aware-dithering | Python；MIT；pushed 2026-10-23；53★；描述 "Experiments with structure-aware, error diffusion dithering algorithms, and other ways to improve beyond Floyd-Steinberg." | primary | high | 已打开（gh api） |
| 15 | matejlou/tetrapal — GitHub API 元数据 | https://api.github.com/repos/matejlou/tetrapal | C；MIT；pushed 2023-12-06；21★；描述 "Creates a tetrahedral tessellation from a colour palette via 3D Delaunay triangulation for use in arbitrary-palette colour image dithering." | primary | high | 已打开（gh api） |
| 16 | asztr/BlueNoise — GitHub API 元数据 | https://api.github.com/repos/asztr/BlueNoise | Python；**无许可证**；pushed 2022-09-02；4★；描述 "Code repository for the paper "Fast Blue Noise Generation via Unsupervised Learning" (IJCNN 2022)" | primary | high | 已打开（gh api） |
| 17 | yogthos/pixel-mosaic — GitHub API 元数据 | https://api.github.com/repos/yogthos/pixel-mosaic | JavaScript；MIT；pushed 2026-03-07；40★；描述 "pixel-mosaic converts images into pixel art and preserves features while downscaling" | primary | high | 已打开（gh api） |
| 18 | gametorch/image_to_pixel_art_wasm — GitHub API 元数据 | https://api.github.com/repos/gametorch/image_to_pixel_art_wasm | Rust；MIT；pushed 2025-07-23；169★；描述 "An open source "Rust ↦ WASM, k-Means Color Quantization" crate for Image-to-Pixel-Art conversions in the browser" | primary | high | 已打开（gh api） |
| 19 | dimtoneff/ComfyUI-PixelArt-Detector — GitHub API 元数据 | https://api.github.com/repos/dimtoneff/ComfyUI-PixelArt-Detector | Python；MIT；pushed 2025-10-31；456★；描述 "Generate, downscale, change palletes and restore pixel art images with SDXL. Nodes for Astropulse/pixeldetector, Palette Loader from Image, Grid view …" | primary | high | 已打开（gh api） |
| 20 | aitjcize/epaper-image-convert — GitHub API 元数据 | https://api.github.com/repos/aitjcize/epaper-image-convert | **JavaScript**；MIT；pushed 2026-10-04；13★；描述 "Advance epaper image conversion library and CLI" | primary | high | 已打开（gh api） |
| 21 | paperlesspaper/epdoptimize — GitHub API 元数据 | https://api.github.com/repos/paperlesspaper/epdoptimize | 主语言 **TypeScript**；Apache-2.0；pushed 2026-11-29；242★；描述 "A JavaScript library for reducing image colors and dithering them to fit (color) eInk displays with optimal visual quality." | primary | high | 已打开（gh api） |
| 22 | Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter — GitHub API 元数据 | https://api.github.com/repos/Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter | Python；**无许可证**；pushed 2025-09-06；40★；**无描述** | primary | high | 已打开（gh api） |
| 23 | quark-zju gist — GitHub API | https://api.github.com/gists/e488eb206ba66925dc23692170ba49f9 | 1 个文件 `epd-dither-resize-spectra6.py`（Python，7006 字节）；描述 "Process image for spectra 6 color e-ink display (Waveshare ESP32-S3 PhotoPainter) use-cases"；创建 2025-11-24，更新 2026-11-16 | primary | high | 已打开（gh api）；**文件内容未读** |
| 24 | cleishm/epaper-image — GitHub API 元数据 | https://api.github.com/repos/cleishm/epaper-image | C；许可 SPDX 为 NOASSERTION；pushed 2026-11-28；0★；描述 "C11 library that converts images for e-paper panels" | primary | high | 已打开（gh api） |
| 25 | maet3608/reTerminal-E1004-ai-image — GitHub API 元数据 | https://api.github.com/repos/maet3608/reTerminal-E1004-ai-image | C++；**无许可证**；pushed 2026-09-07；1★；描述 "AI generated images on reTerminal E1004 6 color e-paper display" | primary | high | 已打开（gh api） |
| 26 | ImageOptim/libimagequant — 许可端点 | https://api.github.com/repos/ImageOptim/libimagequant/license | 许可文件路径 `COPYRIGHT`；GitHub 归类为 "Other"，SPDX `NOASSERTION` | primary | high | 已打开（gh api）；**文件正文未读** |
| 27 | robertkist/libdither — 许可端点 | https://api.github.com/repos/robertkist/libdither/license | 许可文件路径 `LICENSE`；GitHub 归类为 "Other"，SPDX `NOASSERTION` | primary | high | 已打开（gh api）；**文件正文未读** |
| 28 | cleishm/epaper-image — 许可端点 | https://api.github.com/repos/cleishm/epaper-image/license | 许可文件路径 `LICENSE`；GitHub 归类为 "Other"，SPDX `NOASSERTION` | primary | high | 已打开（gh api）；**文件正文未读** |
| 29 | 本地 `macos/Services/QuantizationAlgorithm.swift`（非 URL） | （本地文件）`/Users/shiye/work/github/another-todoo/macos/Services/QuantizationAlgorithm.swift` | 全文 83 行；本次只读了第 1–45 行，见文末 dithr 一节 | primary | high（仅限已读行） | 部分读取（L1–45） |

---

## 研究发现

> **第二步说明（2026-12-01，T3b）：** Part B 与 Part C 已按续作简报的优先级**部分完成**；下面 "仅凭元数据可得的发现" F1–F8 是首步保留的内容，F9 起是第二步新增。标 `inference` 的是推断。

### Part B · 发现开源实现（第二步，2026-12-01）

> 范围说明：本步只打开了下面点名的页面 / 文件，没有打开的东西一律不描述。**未查**：Shadertoy、GPUImage / GPUImage3（归 T5b）、crates.io 上的 Rust 抖动库、vImage / Core Graphics 相关函数、`matejlou/tetrapal` 与 `asztr/BlueNoise` 的 README。

#### B1 抖动库
- **F9 · `pbkx/dithr`**（Rust，MIT，58★，pushed 2026-04-16，描述 "Buffer-first rust dithering and halftoning library."）是本次新核实的、覆盖面很广的库 [30][31][32]：有序抖动（`src/ordered/` 下有 bayer、yliluoma、void_cluster、cluster、adaptive、am_fm、multitone、polyomino、ranked、space_filling、stochastic_cluster、image_based_screen）、误差扩散（`src/diffusion/` 下 classic、extended、variable、block）、`src/riemersma.rs`、`src/dot_diffusion.rs`、`src/stochastic.rs`、`src/dbs.rs`；自带 `Palette`（`nearest_rgb_index` / `nearest_rgb_color`）与 `IndexedImage` [32][37]。**用户给定调色板：支持**——README "Palette Workflow" 一节："define a palette, dither into it, and optionally build indexed output"，示例调用 `ordered::yliluoma_1_in_place` [34]。**`src/ordered/yliluoma.rs` 的内容没有读到**（grep 无输出），它实现了 Yliluoma 的哪几个变体、参数如何，本文件不下结论。
- **F10 · PyPI `dithering` = GitHub `tensorhead/dithering`**（Rust，MIT，11★，pushed 2026-07-03）[54][55]：Python 包 0.2.0（2026-07-03 上传 wheel）。README："Fast image dithering for Python, written in Rust."；误差扩散 FS / Jarvis-Judice-Ninke / Stucki / Atkinson / Burkes / Sierra / Two-Row Sierra / Sierra Lite / False FS，"with optional serpentine scanning"；Bayer 2×2–16×16 或自带阈值矩阵；`linear=True` "does the math in linear light and preserves perceived brightness"；`palette=["#0f380f", …]` 十六进制色列表。**用户给定调色板：支持。** 源码未读。
- **F11 · 同名仓库，内容未读**：`redphx/dithr`（TypeScript，11★，2026-10-04，"Free and open-source tool for dithering images, build especially for epaper & full-color screens."，许可证字段为空）[30]——从描述看与本项目设备相关，留给 T6。
- **F12 · ImageMagick 官方文档**（`https://imagemagick.org/command-line-options/`；简报给的 `script/command-line-options.php` 现在重定向到此页）[63]：
  - `-dither method`："Apply a Riemersma or Floyd-Steinberg error diffusion dither to images when general color reduction is applied via an option, or automagically when saving to specific formats. This enabled by default."；"Error diffusion dithers can use any set of colors (generated or user defined) to an image."；"The color reduction operators -colors, -monochrome, -remap, and -posterize, apply dithering to images using the reduced color set they created."；关闭用 `+dither`；`-ordered-dither` 用于 "threshold mapped dither patterns, using uniform color maps, rather than specific color maps"；`-define dither:diffusion-amount=35%` 控制 Floyd-Steinberg 用量。**`method` 可取值的完整清单没有读到**（抓到的正文里只出现 Riemersma、Floyd-Steinberg 两个名字）。
  - `-colors value`："Set the preferred number of colors in the image. The actual number of colors in the image may be less than your request, but never more."
  - `-remap filename`："Reduce the number of colors in an image to the colors used by this image. If the -dither setting is enabled (the default) then the given colors are dithered over the image as necessary, otherwise the closest color (in RGB colorspace) is selected to replace that pixel in the image."；"the remap image colormap has at most 8-bits of precision"。
  - `inference`：对本项目而言，"固定六色调色板 + 最近色"对应 `+dither -remap palette.png`，"固定六色调色板 + 误差扩散"对应 `-dither FloydSteinberg -remap palette.png`；文档明说最近色是在 RGB 空间里选的。
- **F13 · Pillow 官方文档（13.0.0）** [64]：`Image.convert(mode=None, matrix=None, dither=None, palette=Palette.WEB, colors=256)`——`dither` "used when converting from mode "RGB" to "P" or from "RGB" or "L" to "1""，文档列出的取值只有 `Dither.NONE` / `Dither.FLOYDSTEINBERG`（默认）；`Image.quantize(colors=256, method=None, kmeans=0, palette=None, dither=Dither.FLOYDSTEINBERG)`——`colors` "The desired number of colors, <= 256"，`method` 取 `Quantize.MEDIANCUT`（默认）、`MAXCOVERAGE`、`FASTOCTREE`（RGBA 图默认）、`LIBIMAGEQUANT`，`kmeans` 为 "Integer greater than or equal to zero"，`palette` 参数可 "quantize to the palette of a given PIL.Image.Image"（即给定调色板）。**用户给定调色板：通过 `palette=` 支持。** **`Image.Dither` 枚举里 ORDERED / RASTERIZE 两个成员的说明在抓到的页面文本里没有找到**（页面被截断；curl 全文无 `RASTERIZE` 字样），留待核实。

#### B2 像素化 / 像素画
- **F14 · `astropulse/pixelart` 不存在**：`gh api repos/astropulse/pixelart` 返回 404 [59]。`dimtoneff/ComfyUI-PixelArt-Detector` 描述里点名的是 **`Astropulse/pixeldetector`**（Python，MIT，371★，pushed 2024-04-04，"Downscale and restore pixel art images that have been resized or corrupted."）[59]，与首步 F7 的猜测一致。
- **F15 · sd-webui 扩展**：`mrreplicart/sd-webui-pixelart`（Python，211★，pushed 2024-01-20，"Pixel art postprocessing extension for stable diffusion AUTOMATIC1111 webui"，许可证字段为空）；`flycarl/ComfyUI-Pixelate`（8★，2024-11-26，"A ComfyUI node implemant function of mrreplicart/sd-webui-pixelart"）[60]。两个仓库的 README 均未读。
- **F16 · ComfyUI 像素化节点**（均只核到元数据，README 未读）[60]：`wandbrandon/comfyui-pixel`（MIT，5★，2024-06-14，"pixel art workshop nodes for comfyui"）、`ReiuHydra/comfyui-pixel-downscale`（MIT，1★，2026-10-17，"Convert high-resolution pixel art into low-resolution pixel art in a controlled way"）、`brunocpf/spritekiln`（GPL-3.0，35★，2026-10-22）、`ghostmmmm/comfyui-pixel-art-workflow`（MIT，8★，2026-09-03）、`ThunderBolt4931/comfyui_pixel_forge`（MIT，6★，2025-12-22）、`cmdicely/simple_image_to_palette`（MIT，0★，2025-06-22，"extract the colors in an image as a palette for use with ComfyUI-PixelArt-Det…"）。

#### B3 Apple 平台积木（Apple 官方文档 + 本机 macOS SDK 头文件，2026-12-01）

| API | 官方原文 | 参数 / 默认值 | 最低系统版本（文档原文） | 对本项目的意义 | 读取状态 |
|---|---|---|---|---|---|
| `CIPixellate` | "Makes an image blocky by mapping the image to colored squares whose color is defined by the replaced pixels."（SDK 头文件："Makes an image blocky."） | `inputCenter` 默认 `[150 150]`；`inputScale` 默认 `8.00` | "Available in OS X v10.4 and later and in iOS 6.0 and later." | 块的颜色取自被替换的像素，**不是块内平均**（`inference`：因此它是"取样放大"式的像素化，不是抗混叠降采样） | 已读 [65][67] |
| `CIColorPosterize` | "Remaps red, green, and blue color components to the number of brightness values you specify for each color component." / "This filter flattens colors to achieve a look similar to that of a silk-screened poster." | `inputLevels` 默认 `6.00` | 同上 | 逐通道等距分层，不是映射到给定调色板 | 已读 [65][67] |
| `CIDotScreen` | "Simulates the dot patterns of a halftone screen." | `inputCenter` `[150 150]`、`inputAngle` `0.00`、`inputWidth` `6.00`、`inputSharpness` `0.70`；属于 `CICategoryHalftoneEffect` | 同上 | 半调网点效果；文档未提调色板 | 已读 [65][67] |
| `CIHalftoneSpot` | — | — | — | — | **未找到文档**：归档参考页全文 0 次出现；`developer.apple.com/tutorials/data/documentation/coreimage/cihalftonespot.json` 返回 404；本机 SDK 的 `CIFilterBuiltins.h` 中也没有 [65][67][68] |
| `CIDither` | 文档："The properties you use to configure a dither filter."；`dither()`："Applies randomized noise to produce a processed look."。SDK 头文件："Apply dithering to an image. This operation is usually performed in a perceptual color space." | 只有 `inputImage` 与 `intensity`（"The intensity of the effect."，`var intensity: Float { get set }`）；**没有调色板参数** | **未能确认**：文档数据只列平台名（iOS、iPadOS、Mac Catalyst、macOS、tvOS、visionOS），没有 `introducedAt`；头文件协议没有可用性标注 | `inference`：只有一个强度参数、描述为"随机噪声"，是风格化的颗粒 / 抖动滤镜，不能把图像量化到指定调色板 | 已读 [66][67] |
| `MPSImageQuantize` | — | — | — | — | **blocked**：`developer.apple.com/documentation/metalperformanceshaders/mpsimagequantize` 及其数据端点均返回 404；本机 macOS SDK 的 `MetalPerformanceShaders.framework` 下没有 `MPSImageQuantize.h`（`find` 无结果）[68]。**无法描述内容** |
| Accelerate / vImage、Core Graphics | — | — | — | — | 未查（预算用尽） |

#### B4 第二步对 Part A 描述性断言的升级核实（A-5）

下表只覆盖第二步读过 README / 源码 / 许可文件的条目；Part A 主表里的原结论保留不动，以本表为准更新。

| 条目 | 首步结论 | 第二步读到的内容 | 更新后的结论 | 证据 |
|---|---|---|---|---|
| A5 `ImageOptim/libimagequant` | 部分不符 | 核心文件现在是 `src/mediancut.rs`、`src/kmeans.rs`、`src/nearest.rs`、`src/remap.rs`（Rust），文档写的 `mediancut.c` / `kmeans.c` 已过时。中位切分**按方差最大的通道**排序（源码注释 "Sort dimensions by their variance, and then sort colors first by dimension with the highest variance"），不是"最长轴"。k-means 迭代微调属实。许可：`COPYRIGHT` 写明 Kornel Lesiński 的部分 "licensed under GPL v3 or later"，另附 pngquant 原始许可（Jef Poskanzer / Greg Roelofs，"for any purpose and without fee"）；**文件全文没有 "commercial" / "dual" 字样** | **部分不符**（"最长轴"不符；`.c` 文件名过时；"商业授权"在许可文件中未找到） | [38][39][40] |
| A8 `robertkist/libdither` | 描述无法确认 | README："written in C (ANSI C99 standard)"、"no external dependencies"（与"ANSI C99、零依赖"一致）；核表里有 Sierra / Stucki / Jarvis（一致），另有 Atkinson、Burkes、Shiau-Fan、Stevenson-Arce 等。许可：README 称 "Libdither MIT licensed"，`LICENSE` 文件是 BSD 式文本并附加 kdtree / uthash 的署名条件 | **一致**（引用其代码时须按 `LICENSE` 原文附带署名条件） | [49][50][51] |
| A15 `makew0rld/didder` | 描述无法确认 | `main.go` 有 "Ordered Dither Matrix" 与 "Error Diffusion Matrix" 两类选项；`subcommands.go` 用 `dither/v2` 库，支持 `--palette`（十六进制色列表或 `mmcq:N`）、`--recolor`、`--strength`、`--upscale` | **一致** | [44] |
| A4 `makew0rld/dither`（"亦有实现"指 Yliluoma） | 描述无法确认 | README："Custom error diffusion matrices can be used by the library."；但同一 README 写 "More methods of dithering are being worked on, such as Riemersma, Yuliluoma, and blue noise." | **部分不符**（"亦有实现 Yliluoma"未得到 README 支持；自定义误差扩散矩阵与有序抖动属实） | [45][47] |
| A1 `giventofly/pixelit` | 描述无法确认 | `src/pixelit.js`：`drawImage` 缩小 → 关闭平滑放大 → `similarColor()` 逐像素取最近调色板色；源码与 README 中检索 `dither` 无命中 | **部分不符**（"网格降采样 → 可选调色板"一致；"可选抖动"未找到） | [61] |
| A2 `IanManske/Okolors` | 一致 | 源码自述是 `quantette` 的薄封装，Oklab 转换函数来自 `quantette::color_space`，不在本仓库 | **一致**（文档建议"色彩空间转换代码可直接借鉴"需要改为去读 quantette） | [62] |
| A10 PyPI `dithering` | 未开始 | 见 A-2b | **一致** | [54][55] |
| A14 compuphase | 未开始 | 见 A-2b | **部分不符** | [56] |
| A16 makeworld.space | 未开始 | 见 A-2b | **一致** | [57] |
| A20 giventofly.github.io | 未开始 | 见 A-2b | **一致** | [58] |
| 其余 "描述无法确认" 条目（A11、A13、A18、A21、A26、A28、A29） | — | 本步未读其 README / 源码（A28 的许可文件已读：MIT，见来源 69 之前的说明） | 维持 "描述无法确认" | — |

### 仅凭元数据可得的发现

- **F1 · 文档引用的 GitHub 仓库全部存在。** 23 个仓库 + 2 个 gist 经 API 均可解析 [1]–[9]、[11]–[25]。
- **F2 · `mblode/blue-noise` 已改名。** 旧 URL 由 GitHub 自动转到 `mblode/blue-noise-rust` [11]。主代理写报告时建议直接用新名。
- **F3 · 语言标注有三处与 GitHub 不符。** `aitjcize/epaper-image-convert` 是 JavaScript [20]；`paperlesspaper/epdoptimize` 主语言是 TypeScript [21]；`ImageOptim/libimagequant` 主语言是 Rust [5]。
- **F4 · 许可证状态。** GitHub 返回 `NOASSERTION` 的 3 个：libimagequant [26]、libdither [27]、cleishm/epaper-image [28]；GitHub 未检测到许可证的 4 个：virtualritz/dithereens [10]、asztr/BlueNoise [16]、Toon-nooT/PhotoPainter… [22]、maet3608/reTerminal-E1004-ai-image [25]。
- **F5**（`inference`）· 文档把 `libdither` 列为"补充 Sierra / Stucki / Jarvis 核"的参考实现，而它的许可证 GitHub 无法归类 [27]。在把核矩阵移植进 Swift 项目之前，应先读 `LICENSE` 原文——矩阵数值本身是否受许可约束是法律问题，本笔记不下结论。
- **F6**（`inference`）· 文档把 `dithereens / blue-noise` 列为六色面板"蓝噪声有序抖动"的参考实现。但 `blue-noise-rust` 与 `blue-noise-typescript` 的仓库描述都说的是**两色（黑白）抖动** [11][12]，`dithereens` 既无描述也无许可证 [10]。它们能否直接用于"6 色固定调色板"尚未读到任何证据；对多色调色板而言，蓝噪声通常用于"选哪两个调色板色来混合"的混合比例，而不是逐通道阈值（这一句是我的推断，需在 Part C 读源码验证）。
- **F7**（线索，未核实）· `dimtoneff/ComfyUI-PixelArt-Detector` 的仓库描述里写着 "Nodes for **Astropulse/pixeldetector**, Palette Loader from Image, Grid view …" [19]。简报 Part B 的候选 `astropulse/pixelart` 的真实仓名可能与描述里的写法不同，续作时需用 `gh api` 确认到底是哪一个。
- **F8 · 活跃度（最后一次 push）。** `matejlou/tetrapal` 2023-12-06 [15]、`asztr/BlueNoise` 2022-09-02 [16]、`irisxu02/palette-generator-experiment` 2024-02-11 [6]、`makew0rld/dither` 2025-02-25 [4] 已较久未更新；`Konvetto/pngmint` [7] 与 `mblode/blue-noise-typescript` [12] 在查询当天（2026-11-30）有 push。

### Part C · 源码级精读（第二步，2026-12-01）

> 读取方式：用 `gh api repos/<owner>/<repo>/contents/<path>` 取回文件正文后，只看 grep 命中行与个别函数体；每个文件读了多少见证据表 [34]–[62] 的"读取状态"。**没有读到的参数一律写"未读"。**

#### C1 `ImageOptim/libimagequant`（Rust）[38]–[43]
- 读了：`COPYRIGHT`（头、尾与关键词行）、`src/mediancut.rs`、`src/kmeans.rs`、`src/nearest.rs`、`src/remap.rs`、`src/pal.rs`（`diff`、`gamma_lut`、`from_rgba` 三段函数体）、`src/image.rs`、`src/lib.rs`（后两者只看 grep 命中行）。
- 色彩空间与 gamma：`Image::new(attr, pixels, width, height, gamma)`，内部统一为 RGBA，文档注明 "Use `0.` for gamma if the image is sRGB (most images are)."。像素经 `gamma_lut(gamma)` 变换到源码所称的 "internal gamma" 空间（`powf(INTERNAL_GAMMA / gamma)`），再乘通道感知权重：`r: gamma_lut[px.r] * LIQ_WEIGHT_R * a` [43]。**不是 Lab**；也不是必然的线性光（`inference`：`INTERNAL_GAMMA` 与 `LIQ_WEIGHT_*` 的数值未读）。
- 色差 `f_pixel::diff`：分别按"黑底 / 白底合成"求各通道差值的平方，逐通道取较大者，再对 RGB 求和（为透明像素而设计）[43]。
- 中位切分 `MedianCutter`（`src/mediancut.rs`）：`box_stats` 算每个盒子的方差 → `prepare_sort` 把 4 个通道按方差从大到小排序，并按方差最大的通道给颜色排序（源码注释 "Sort dimensions by their variance, and then sort colors first by dimension with the highest variance"）→ `median_color` 用 `select_nth_unstable_by_key(len / 2, …)` 取中位 → `prepare_color_weight_total` 以 `sqrt(dist * (2 + adjusted_weight))` 计权 → `split` 在 `half_weight` 处用 `hist_item_sort_half` 切成两半 [39]。
- K-means（`src/kmeans.rs`）：`iteration(hist, palette, adjust_weight)`，注释 "K-Means iteration: new palette color is computed from weighted average of colors that map best to that palette entry."；迭代中调整像素权重 `item.adjusted_weight = 2.0f32.mul_add(item.adjusted_weight, item.perceptual_weight) * (0.5 + diff)`；`replace_unused_colors` 处理没被用到的调色板项 [40]。迭代次数、收敛阈值在 `Attributes` 里，**未读**。
- 最近色（`src/nearest.rs`）：VP 树（`vp_create_node`）+ 以上一像素索引作猜测的加速（`nearest_other_color_dist`），距离用 `f_pixel::diff` [41]。
- 重映射与抖动（`src/remap.rs`）：按行并行；`get_dithered_pixel(dither_level, max_dither_error, thiserr, px)`；源码注释："don't dither areas that don't have noticeable error — makes file smaller"、"allowing some overflow prevents undithered bands caused by clamping of all channels"、"Uses edge/noise map to apply dithering only to flat areas. Dithering on edges creates jagged lines, and noisy areas are "naturally" dithered." [42]。**误差扩散核的数值未读到。**
- 许可证：GPL v3 or later（Kornel Lesiński 的修改）+ pngquant 原始许可（Jef Poskanzer / Greg Roelofs："Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee…"）[38]。
- 对本项目：它是"生成调色板"的库；本次没有读到"固定调色板输入、只做最近色 / 抖动"的 API（`inference`：直接套用不方便）。

#### C2 `makew0rld/dither` v2（Go 库）与 `makew0rld/didder`（CLI）[44]–[48]
- 读了：dither 的 `README.md`、`dither.go`、`color_spaces.go`、`error_diffusers.go`、`pixelmappers.go`、`ordered_ditherers.go`、`special.go`；didder 的 `main.go`、`subcommands.go`（均为 grep 命中行）。
- 结构：`Ditherer{Matrix ErrorDiffusionMatrix; Mapper PixelMapper; Special SpecialDither; SingleThreaded bool; Serpentine bool; …}`，源码注释 "You can only set one of Matrix, Mapper, or Special."；`Serpentine`："goes right-to-left every other line. This greatly reduces line-type artifacts." [46]。
- 色彩空间：**在线性光空间计算**。输入先 `unpremultAndLinearize`（去预乘 + sRGB → 线性），`linearize1`：`v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)`；调色板同样转成线性 RGB（`linearPalette [][3]uint16`，16 位整数）；最近色用 "Euclidean distance in linear RGB space" [46]。不是 Lab。
- 误差扩散核（`error_diffusers.go`）：`Simple2D`、`FloydSteinberg`、`FalseFloydSteinberg`、`JarvisJudiceNinke`、`Atkinson`、`Stucki`、`Burkes`、`Sierra`（= `Sierra3`）、`TwoRowSierra`（= `Sierra2`）、`SierraLite`（= `Sierra2_4A`）、`StevenPigeon`；任意自定义矩阵；`ErrorDiffusionStrength(edm, strength)` 调强度 [47]。**核的数值本次没有打印。** 没有 Ostromoukhov，也没有 Yliluoma。
- 有序抖动：`type PixelMapper func(x, y int, r, g, b uint16) (uint16, uint16, uint16)`（参数为线性 RGB）；`Bayer(x, y uint, strength float32)` 支持任意 2 的幂尺寸；`PixelMapperFromMatrix(odm, strength)` 把任意矩阵变成 PixelMapper；内置 clustered-dot 矩阵 `ClusteredDot4x4`、`ClusteredDotDiagonal8x8`（注释注明来自 libcaca study）、`Vertical5x3`、`Horizontal3x5`、`ClusteredDotDiagonal6x6 / 8x8_2 / 16x16`（注释注明来自 Ulichney《Digital Halftoning》图 5.4）、`ClusteredDot6x6`（图 5.9）、`ClusteredDotSpiral5x5`（图 5.13，"26 levels of gray"）、`ClusteredDotHorizontalLine`（图 5.13，"37 levels of gray"，6x6）；随机噪声 `RandomNoiseGrayscale(min, max)`，注释称 "Statistically, -0.5 and 0.5 are the best values"；源码注释建议强度 "Try staying between 0.5 and 1.0"，并称 1.0 时 "the color of the image can become quite distorted" [48]。
- didder CLI：`--palette`（十六进制色列表，或 `mmcq:N` 自动生成 N 色）、`--recolor`（与初始调色板同色数）、`--strength`（百分数，0 视为 1）、`upscale`（`subcommands.go` 第 277 行 `upscale > 1`）；调色板至少 2 色；输出 GIF 时调色板不超过 256 色 [44]。
- 许可证：dither MPL-2.0 [4]，didder GPL-3.0 [13]。

#### C3 `robertkist/libdither`（C99）[49]–[53]
- 读了：`README.md`、`LICENSE`、`LICENSE_ADDITIONAL`、`libdither.h`（声明行）、`dither_errordiff_data.h`、`dither_errordiff.c`、`dither_varerrdiff_data.h`、`dither_varerrdiff.c`、`dither_ordered.c`、`dither_riemersma.c`。
- 色彩空间：README 明确 "Libdither works in linear color space"；颜色比较模式可选 "LAB76, LAB94, LAB2000, sRGB, linear, HSV, luminance, Tetrapal"；README 评价 "LAB2000 distance is the most accurate method. It works best with well balanced palettes, where it can pick up even subtle nuances, but it is slow." [49]。
- 误差扩散（`dither_errordiff.c`）：`error_diffusion_dither(img, m, bool serpentine, double sigma, out)`；`sigma > 0` 时阈值用 `box_muller(sigma, 0.5)` 做高斯抖动；蛇形通过 `m_offset_x[g + matrix_length * direction]` 按行方向切换偏移（反向行镜像核）；彩色版在 `img->b_linear` 线性缓冲上累加误差，量化到调色板的字节色后再相减 [51]。核表在 `dither_errordiff_data.h`：`matrix_floyd_steinberg`、`matrix_atkinson`、`matrix_jarvis_judice_ninke`、`matrix_stucki`、`matrix_burkes`、`matrix_sierra_3 / 2row / lite`、`matrix_shiaufan_1/2/3`、`matrix_steve_pigeon`、`matrix_robert_kist`、`matrix_stevenson_arce`、`matrix_fake_floyd_steinberg`、`matrix_diffusion_1d/2d`、`matrix_diagonal`、`matrix_xot`。**核数组的编码格式没有读**（未读 `libdither.h` 中 `ErrorDiffusionMatrix` 的格式说明），因此不在此抄写数值。
- 可变系数误差扩散（`dither_varerrdiff.c`）：`variable_error_diffusion_dither(img, enum VarDitherType{Ostromoukhov, Zhoufang}, bool serpentine, uint8_t* out)`，注释 "implementing Ostromoukhov's and Zhou Fang's approach"，**只输出灰度二值**；邻居偏移 `m_offset_x[2][3] = {{1, -1, 0}, {-1, 1, 0}}`、`m_offset_y[2][3] = {{0, 1, 1}, {0, 1, 1}}`（正向行：右、左下、下；反向行镜像）；系数按**源像素值**索引 `coef_offs = (int)(px * 255.0 + 0.5)`；`err /= divs[coef_offs]` 后分给三个邻居 [52]。系数表 `ostro_coefs[768]` / `ostro_divs[256]` 与本地 Swift 表的差异见 dithr 一节的"第二步补充"。
- 有序抖动（`dither_ordered.c`）：Bayer 2x2 / 3x3 / 4x4 / 8x8 / 16x16 / 32x32；dispersed dots 6x6 / 8x8；"ulichney void dispersed dots" 14x14；非矩形 1–4；clustered-dot 1–10（含 8x8、5x3、3x5、6x6、16x16、5x5）；"ulichney bayer 5" 8x8 [53]。
- Riemersma（`dither_riemersma.c`）：用 L-system 生成空间填充曲线（Hilbert、Hilbert-modified、Peano、Fass0 / 1 / 2、Gosper、Fass-spiral），`create_curve(curve, width, height, curve_dim)`；**误差扩散部分未读** [53]。
- 许可证：`LICENSE` 为 BSD 式文本（Copyright (C) 2022–2025 Robert Kist），条件：源码再分发须保留声明；二进制与源码须含 kdtree 版权声明；源码须含 uthash.h 版权声明；AS IS 免责。`LICENSE_ADDITIONAL` 是致谢（Job van der Zwan、Libcaca、Steve Pigeon、Sankar Srinivasan、Xiaolin Wu）[50]。仓库内 vendored 的 `tetrapal/` 自带 LICENSE，未读。

#### C4 `giventofly/pixelit`（JavaScript）[61]
- 读了：`src/pixelit.js`（382 行，grep 命中行）、`README.md`（选项行）。
- 流程：`draw()` 把源图画到画布 → `pixelate()` 用 `tempContext.drawImage(this.drawfrom, 0, 0, scaledW, scaledH)` 缩小到临时画布（由浏览器默认重采样完成，**没有自定义滤波器**），再在 `this.ctx.imageSmoothingEnabled = false` 之后放大绘制（最近邻）→ `convertPalette()` 逐像素用 `similarColor()` 换成调色板色；另有 `convertGrayscale()`。
- 最近色：`colorSim(rgbColor, compareColor)`，注释 "color similarity between colors, lower is better"，返回 `Math.sqrt(d)`（d 的算式所在行未显示）；`similarColor()` 线性扫描调色板。**在画布的 sRGB 编码值上直接计算**（`inference`：读到的代码里没有任何 gamma / 线性化步骤）。
- **没有抖动**：`src/pixelit.js` 与 README 中检索 `dither` 均无命中。
- 调色板：`setPalette(arr)` 接受 `[[r,g,b],…]`；README："defaults to a fixed pallete (2 colors minimum to work properly)"。
- 许可证：MIT [1]。

#### C5 `IanManske/Okolors`（Rust）[62]
- 读了：`okolors/src/lib.rs`（446 行；文档注释与 grep 命中行）。
- 自述："a simple wrapper around the `quantette` crate but only exposes functionality for generating color palettes"；"the `Oklab` colorspace is used to quantize the colors in all cases"；转换函数来自 `quantette::color_space::{oklab_to_srgb8, srgb8_to_oklab, srgb8_to_oklab_par}`。**Oklab 的转换公式不在本仓库**，要借鉴请去读 quantette / palette crate。
- 参数：`lightness_weight`（"used to scale down the lightness component of the colors"，范围 0.0–1.0，默认 `0.325`）、`palette_size`（默认 8）、`kmeans_options(KmeansOptions::new().sampling_factor(0.5))`、`sort_by_frequency(true)`、`parallel(true)`。k-means 的迭代与收敛在 quantette 里，未读。
- 许可证：Apache-2.0（仓库同时有 `LICENSE-APACHE` 与 `LICENSE-MIT` 两个文件）[2][62]。

#### C6 `pbkx/dithr` 的 Ostromoukhov 路径 [34][35][36]
- 见 "dithr 与 Ostromoukhov 系数表来源核实" 一节的"第二步补充"。

#### 没有读到的（留给续作）
- 蓝噪声实现（`mblode/blue-noise-rust`、`virtualritz/ditherens`）与 Yliluoma 实现（mieki256 gist、dithr `yliluoma.rs`、tetrapal）的源码。
- Pillow 抖动算法的 C 源码（本次只读了 Python API 文档）。
- libimagequant 的误差扩散核数值与 `INTERNAL_GAMMA` / `LIQ_WEIGHT_*` 常量；dither / libdither 核数组的数值。
- 本地 Swift 项目里实际使用这张表的 `diffuseError`（本任务只拿到表所在的文件）。

**首步记录：**没有读取任何核心源码文件，因此没有任何"算法步骤、核矩阵、阈值矩阵尺寸、色彩空间、线性光、扫描顺序、边界处理"的记录。

---

## 算法参数速查表

**未开始。**（尚未读源码，没有可填的内容；下表只是续作时要填的格式。）

| 算法 | 核 / 参数 | 在哪个仓库哪个文件实现 | 许可证 |
|---|---|---|---|
| （待 Part C） | — | — | — |

---

## 编号来源列表

1. giventofly/pixelit — GitHub API — https://api.github.com/repos/giventofly/pixelit
2. IanManske/Okolors — GitHub API — https://api.github.com/repos/IanManske/Okolors
3. mieki256 gist（`yliluoma_ordered_dither.py`）— https://api.github.com/gists/de2e21417528f724da4853cc30d9ef95
4. makew0rld/dither — GitHub API — https://api.github.com/repos/makew0rld/dither
5. ImageOptim/libimagequant — GitHub API — https://api.github.com/repos/ImageOptim/libimagequant
6. irisxu02/palette-generator-experiment — GitHub API — https://api.github.com/repos/irisxu02/palette-generator-experiment
7. Konvetto/pngmint — GitHub API — https://api.github.com/repos/Konvetto/pngmint
8. robertkist/libdither — GitHub API — https://api.github.com/repos/robertkist/libdither
9. Penfore/dither_it — GitHub API — https://api.github.com/repos/Penfore/dither_it
10. virtualritz/dithereens — GitHub API — https://api.github.com/repos/virtualritz/dithereens
11. mblode/blue-noise-rust（旧名 mblode/blue-noise）— GitHub API — https://api.github.com/repos/mblode/blue-noise
12. mblode/blue-noise-typescript — GitHub API — https://api.github.com/repos/mblode/blue-noise-typescript
13. makew0rld/didder — GitHub API — https://api.github.com/repos/makew0rld/didder
14. dalpil/structure-aware-dithering — GitHub API — https://api.github.com/repos/dalpil/structure-aware-dithering
15. matejlou/tetrapal — GitHub API — https://api.github.com/repos/matejlou/tetrapal
16. asztr/BlueNoise — GitHub API — https://api.github.com/repos/asztr/BlueNoise
17. yogthos/pixel-mosaic — GitHub API — https://api.github.com/repos/yogthos/pixel-mosaic
18. gametorch/image_to_pixel_art_wasm — GitHub API — https://api.github.com/repos/gametorch/image_to_pixel_art_wasm
19. dimtoneff/ComfyUI-PixelArt-Detector — GitHub API — https://api.github.com/repos/dimtoneff/ComfyUI-PixelArt-Detector
20. aitjcize/epaper-image-convert — GitHub API — https://api.github.com/repos/aitjcize/epaper-image-convert
21. paperlesspaper/epdoptimize — GitHub API — https://api.github.com/repos/paperlesspaper/epdoptimize
22. Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter — GitHub API — https://api.github.com/repos/Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter
23. quark-zju gist（`epd-dither-resize-spectra6.py`）— https://api.github.com/gists/e488eb206ba66925dc23692170ba49f9
24. cleishm/epaper-image — GitHub API — https://api.github.com/repos/cleishm/epaper-image
25. maet3608/reTerminal-E1004-ai-image — GitHub API — https://api.github.com/repos/maet3608/reTerminal-E1004-ai-image
26. ImageOptim/libimagequant — 许可端点 — https://api.github.com/repos/ImageOptim/libimagequant/license
27. robertkist/libdither — 许可端点 — https://api.github.com/repos/robertkist/libdither/license
28. cleishm/epaper-image — 许可端点 — https://api.github.com/repos/cleishm/epaper-image/license
29. 本地 `macos/Services/QuantizationAlgorithm.swift` — `/Users/shiye/work/github/another-todoo/macos/Services/QuantizationAlgorithm.swift`（非 URL，仅读 L1–45）

---

## dithr 与 Ostromoukhov 系数表来源核实

**状态：第二步已完成（2026-12-01，T3b）。** 三问全部回答；另附与 libdither 实现的交叉核对（见本节末"第二步补充"）。

| 问题 | 状态 |
|---|---|
| (1) 名为 dithr 的开源库是否真实存在；仓库 URL、语言、许可证 | **done**：`pbkx/dithr`，Rust，MIT，见下 (1) |
| (2) 其 Ostromoukhov 系数表在哪个文件、多少项 | **done**：`src/data/variable.rs` 第 1 行起，256 项，见下 (2) |
| (3) 抽样比对本地 Swift 表；该库自称系数来自哪里 | **done**：256 项全部一致；README 只给出论文 PDF 链接，源码无出处注释，见下 (3)(4) |

### 第二步核实结果（2026-12-01）

**(1) 仓库存在性与元数据** [30][31][32]
- `gh search repos dithr`（GitHub 搜索 API，2026-12-01）的首条结果就是 `pbkx/dithr`，仓库描述 "Buffer-first rust dithering and halftoning library."。`gh api repos/pbkx/dithr` 返回：语言 Rust，`license.spdx_id = MIT`，58★，`pushed_at` 2026-04-16，默认分支 `main`，未归档 [30]。`LICENSE` 文件头为 "MIT License / Copyright (c) 2026 pbkx" [31]。
- 搜索结果里还有若干同名 / 近名仓库，**与系数表无关、内容未读**：`redphx/dithr`（TypeScript，11★，2026-10-04，描述 "Free and open-source tool for dithering images, build especially for epaper & full-color screens."，许可证字段为空）、`IlasDev/Dithra`（Kotlin，Android 应用）、`coolbutuseless/dithr`（R，2018）。
- 仓库结构（与本项目有关的文件）[32]：`src/data/{kernels,maps,palettes,variable}.rs`；`src/diffusion/{classic,extended,variable,block,core}.rs`；`src/ordered/{bayer,yliluoma,void_cluster,cluster,adaptive,am_fm,multitone,polyomino,ranked,space_filling,stochastic_cluster,image_based_screen,core}.rs`；另有 `src/riemersma.rs`、`src/dot_diffusion.rs`、`src/stochastic.rs`、`src/dbs.rs`、`src/quantize.rs`、`src/palette.rs`、`src/math/{color,fixed,matrix,utils}.rs`；`tests/golden.rs`。

**(2) 系数表的位置与项数** [33][35]
- 文件 `src/data/variable.rs`（共 318 行）。第 1 行：`pub const OSTROMOUKHOV_COEFFS: [(i16, i16, i16, i16); 256] = [`，之后每行一个四元组，**共 256 项**（程序化解析：四元组 256 个；文件内没有浮点数字面量）。前 3 项 `(13, 0, 5, 18), (13, 0, 5, 18), (21, 0, 10, 31)`，末 3 项 `(21, 0, 10, 31), (13, 0, 5, 18), (13, 0, 5, 18)`。
- 同一文件第 260–318 行是 Zhou–Fang 阈值调制的数据：`ZHOU_FANG_KEY_LEVELS = [0, 32, 64, 96, 112, 128, 144, 160, 192, 255]`、`ZHOU_FANG_KEY_AMPLITUDES = [0, 87, 133, 163, 184, 199, 184, 163, 133, 87]`，以及由它们插值生成的 `pub const ZHOU_FANG_MODULATION: [u8; 256]`。
- 该文件最近一次提交时间 2026-03-30（`gh api "repos/pbkx/dithr/commits?path=src/data/variable.rs"`）。
- 调用路径：`src/diffusion/variable.rs`（2810 行）第 4 行引入 `data::{OSTROMOUKHOV_COEFFS, ZHOU_FANG_MODULATION}`；第 31 行 `pub fn ostromoukhov_in_place<S: Sample, L: PixelLayout>(…)` 在第 35 行调用 `diffuse_gray_only_variable(buffer, mode, GrayOnlyVariableAlgorithm::Ostromoukhov)`（定义在第 1046 行）[35]。README 第 240–242 行把 `ostromoukhov_in_place` 列在 "Variable diffusion — Tone-dependent coefficient families" 之下，同组还有 `zhou_fang_in_place`、`hvs_optimized_error_diffusion_in_place`、`tone_dependent_error_diffusion_in_place`、`structure_aware_error_diffusion_in_place`、`gradient_based_error_diffusion_in_place`、`multiscale_error_diffusion_in_place` 等 [34]。

**(3) 与本地 Swift 表的比对（全量，不是抽样）** [29][33]
- 比对方法：用脚本把本地 `QuantizationAlgorithm.swift` L18–81 的全部元组与 dithr 的 256 个四元组逐项比对。
- 本地表的程序化事实：恰 **256 项**（64 行 × 4）；每一项都满足 `sum == d1 + d2 + d3`；**回文对称**——第 i 项与第 255−i 项完全相同（d2 / d3 不交换），违例 0 项。首步笔记里"表首尾可能镜像对称"的推断成立。
- 结果：按 (d1, d2, d3) 同序比对，**256 项全部一致，0 处不同**。若把 d2 / d3 交换再比则有 234 处不同，说明两表是严格同序、不是靠交换左右邻居碰巧对上的。第 4 个字段（sum）的全量比对见本节末"第二步补充"。
- 简报要求的抽样点（索引 = 表中第几项，从 0 起；dithr 一列的值由全量比对得出）：

| 索引 | 本地 Swift 表 | dithr `OSTROMOUKHOV_COEFFS` | 一致 |
|---|---|---|---|
| 0（首项） | `(13, 0, 5, 18)`（L18） | `(13, 0, 5, 18)`（文件第 2 行） | 是 |
| 1、2、3 | `(13, 0, 5, 18)`, `(21, 0, 10, 31)`, `(7, 0, 4, 11)` | 同 | 是 |
| 11 | `(501, 224, 211, 936)`（L20） | `(501, 224, 211, 936)`（文件第 13 行） | 是 |
| 127 | `(4, 1, 1, 6)`（L49） | `(4, 1, 1, 6)` | 是 |
| **128** | `(4, 1, 1, 6)`（L50） | `(4, 1, 1, 6)`（文件第 130 行） | 是 |
| 129 | `(395, 104, 101, 600)`（L50） | `(395, 104, 101, 600)` | 是 |
| 252、253 | `(7, 0, 4, 11)`, `(21, 0, 10, 31)`（L81） | 同 | 是 |
| 255（末项） | `(13, 0, 5, 18)`（L81） | `(13, 0, 5, 18)`（文件第 257 行） | 是 |

**(4) 该库自称系数来自哪里** [33][34]
- `src/data/variable.rs` **没有任何关于系数来源的注释**：在文件内搜索 `ostro|paper|siggraph|http|source|adapted|taken|based on|from the|digitiz|figure`，只命中 Zhou–Fang 相关的标识符行。
- README 末尾的 "### References"（第 473–488 行）中与可变系数有关的条目是：**"Ostromoukhov variable-coefficient diffusion: <https://www.iro.umontreal.ca/~ostrom/publications/pdf/SIGGRAPH01_varcoeffED.pdf>"**；以及 history.siggraph.org 上关于 Zhou & Fang 阈值调制的页面、`https://doi.org/10.1109/83.557360`、USC 的 1997 年多尺度误差扩散 PDF、PolyU 的 feature-preserving multiscale error diffusion PDF、`https://doi.org/10.1117/1.1758728`。其余条目是 Wikipedia 的 Dither / Ordered dithering / Error diffusion、bisqwit 的 Yliluoma 页面、tannerhelland.com 的 "Dithering eleven algorithms"。
- 也就是说：该库**只以参考文献的形式**把这张表指向 Ostromoukhov 的 SIGGRAPH 2001 论文 PDF；**没有说明**这 256 个整数是直接从论文图表数字化得到、还是转引自别的实现，也没有给出缩放或取整的规则。论文原文中系数如何定义由 T1b 负责核实，本任务不抓 PDF。

**结论与提示**
- 本地第 15 行注释"经 dithr 开源库数据核对"**属实**：就 (d1, d2, d3) 而言与 dithr 的 256 项完全一致。"SIGGRAPH 2001 论文系数"这一半，dithr 侧只能提供"参考论文 PDF"这一层佐证。
- 因此"本地实现是否偏离论文"的问题**不在表本身**（表与 dithr 逐项相同），而在两点：① dithr 这张表与论文的定义之间是否已有偏差（dithr 未自述，需由 T1b 对照论文）；② 本地对表的使用方式——按什么量索引、三个系数分别给哪个邻居、蛇形扫描时是否镜像核、是否用 sum 归一化。这些在 `diffuseError` 里，本文件所附的 `QuantizationAlgorithm.swift` 只有表，**没有读到实现**。

**首步笔记（2026-11-30，本地一侧，来源 [29]，当时仅读 L1–45；下面"未统计 / 未读"的说法已由上文第二步结果更新）：**
- 第 15–16 行注释原文：`/// Ostromoukhov 可变系数表（SIGGRAPH 2001 论文系数，经 dithr 开源库数据核对）：` / `/// (d1 右, d2 左下, d3 下, 归一化和 d1+d2+d3)，按当前像素亮度 0...255 索引。`
- 第 17 行声明：`static let ostromoukhovCoefficients: [(d1: Int, d2: Int, d3: Int, sum: Int)] = [`。
- 表的首个元素是 `(13, 0, 5, 18)`；第 18 行前四个元素为 `(13, 0, 5, 18), (13, 0, 5, 18), (21, 0, 10, 31), (7, 0, 4, 11)`。
- 注释说按亮度 0...255 索引（即应为 256 项）；**实际行数本次没有统计**，L46–83 也没有读。
- 另有一次本地 grep 的附带观察：第 21 行有连续四项 `(249, 116, 103, 468), (165, 80, 67, 312), (123, 62, 49, 234), (489, 256, 191, 936)`，第 78 行出现同样四项的**逆序** `… (489, 256, 191, 936), (123, 62, 49, 234), (165, 80, 67, 312), (249, 116, 103, 468), …`。（`inference`：表首尾可能是镜像对称的，即第 i 项与倒数第 i 项相同；续作比对时可据此少比一半。）
- 文件里除第 15 行注释外，没有其他提到 dithr 的地方（grep `dithr` 只命中第 15 行）。

**搜索命中（未核实，不得当作事实引用）：**
- 查询词 `"dithr" github dithering library Ostromoukhov` 的搜索摘要给出一个候选地址 `https://github.com/pbkx/dithr`，并称其为 Rust 的抖动 / 半调库、含 Ostromoukhov 误差扩散等方法。
- **这是搜索摘要，不是我打开过的页面。** 按 researcher 规则，这里只记"存在这样一条搜索命中"，不描述其内容、不采信其语言与方法清单。仓库是否真实存在、语言、许可证、系数表位置，都需要用 `gh api repos/pbkx/dithr` 和读源码重新确认。

**续作步骤：** ① `gh api repos/pbkx/dithr` 核实存在性、语言、许可证、pushed_at；② 在仓库里定位 Ostromoukhov 系数表文件，记录项数；③ 取首行、第 128 行附近、末行与本地 Swift 表比对；④ 记录该库对系数出处的自述。

---

## Coverage Status

**已直接核实：**
- 审计对象 `docs/image-discretization-algorithms.html` 全文；其 29 个唯一链接的清单（31 处锚文本，2 个重复）。
- 其中 25 个 GitHub 条目（23 仓库 + 2 gist）的存在性、主语言、GitHub 识别的许可证、最后一次 push、star 数、仓库描述文本 [1]–[25]。
- 3 个 `NOASSERTION` 仓库的许可文件**路径**（`COPYRIGHT` / `LICENSE`）[26]–[28]。
- 本地 `QuantizationAlgorithm.swift` 的 L1–45。

**仍不确定：**
- 全部算法级描述断言（二分方式、k-means 迭代、S 曲线、LUV 空间、Hilbert 曲线、Delaunay → 阈值矩阵、线性光处理、自定义调色板支持等）：**一条都没有读 README / 源码确认**。
- libimagequant、libdither、cleishm/epaper-image 的实际许可证条款；4 个仓库"无许可证"是否属实（GitHub 检测不到不等于作者没有授权声明，也可能在 README 里）。
- PyPI `dithering` 包是否存在。
- dithr 的一切。

**未能完成 / 未开始的任务：**
1. 抓取并核实 4 个非 GitHub 链接（A10、A14、A16、A20）。
2. 逐仓库读 README / 源码，把 Part A 的"描述无法确认"和"一致（仅描述层）"升级为逐句核实结论；优先级建议：libimagequant（`COPYRIGHT` + 文件清单，确认 `mediancut.c` / `kmeans.c` 是否还在）→ libdither（`LICENSE` + README）→ aitjcize/epaper-image-convert（README，确认 S 曲线）→ cleishm/epaper-image → virtualritz/dithereens → matejlou/tetrapal → Toon-nooT/PhotoPainter…。
3. 被点名但无链接的 Pyxelate 的检索与核实。
4. Part B 全部（其余抖动库、像素化 / 像素画、量化 / 调色板、Apple 平台积木、Pillow / ImageMagick 官方文档）。
5. Part C 全部（约 10 个源码级精读）与算法参数速查表。
6. dithr 与 Ostromoukhov 系数表来源核实。

**工具使用说明：** 本次只用了 `Read`、`Bash`（本地 grep / perl、`gh api`）和 1 次 `WebSearch`；没有 clone、下载或执行任何第三方代码；没有抓取 PDF。
