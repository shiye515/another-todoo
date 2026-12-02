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
