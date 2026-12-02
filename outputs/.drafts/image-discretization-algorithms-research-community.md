# 调研笔记 T5：社区与逆向论坛（实操经验与闭源工具的算法线索）

- 项目：image-discretization-algorithms（普通图片 → 离散像素图）
- 角色：researcher（T5 / T5b 续作）
- 简报日期：2026-11-30；本文件最后更新：2026-12-02
- 状态：**第二步完成（部分）**
- 更新说明：2026-11-30 深夜抓取额度用尽（错误 1308）导致任务中断；2026-12-01 只整理了中断前实际打开并核实过的内容（仅问题 3）。**2026-12-02 T5b 续作**（硬预算 16 次工具调用已全部用满；WebSearch 4/4 次全部返回 429 限流且无链接，其文字摘要按规则整体弃用），本轮把问题 2 做成 `done`、问题 3 的 U2 逐字核对完成、问题 8 找到一手作者博客，其余按实际读到的内容如实收尾。
- 边界：只读公开帖子 / 文章 / 官方文档 / 开源源码；未下载、未运行任何破解补丁、注册机、闭源二进制；未协助绕过许可。
- 置信度约定：论坛 / 社交平台断言默认 `low`；能被一手来源（官方文档、开源源码、作者博客）交叉验证的标 `medium` / `high` 并写明验证来源编号。
- 标记约定：`直接读到` = 本次实际打开页面读到的断言；`inference` = 多源推断；`未验证` = 无人交叉验证或一手来源缺失；`unfetched` = 发起了打开请求但失败；`未开始` = 尚未检索。
- **摘录可信度说明**：下文标为"原文"的英文短句，是抓取工具（WebFetch / webReader / curl）对页面的提取结果，不是我逐字复制页面；含义可信。**例外**：U2 的 Atkinson 邻居布局本轮已通过 [21]（surma.dev 的 LaTeX 矩阵逐字提取）核对到可直接写代码的程度，见 L23。
- URL 约定：线索表与来源列表里的 URL 都是本次实际发起过打开请求的地址，打开结果逐条标注；第 4 节"待续作的线索"里的 URL **未打开**，不作为来源、不得引用。

---

## 1. 线索表

第一批（L1–L15 为 2026-11-30/12-01 的 Atkinson 线索，L16 当时是抓取失败占位）；第二批（L17 起）为 2026-12-02 T5b 新增。现共 28 条线索（L28 是一条"打开成功但无可提取正文"的记录行）。

| 编号 | 说法 / 经验 | 出处（站点、作者、日期） | URL | 来源类型 | 置信度 | 是否已交叉验证（验证来源编号） |
|---|---|---|---|---|---|---|
| L1 | Atkinson 抖动是 Bill Atkinson 在 Apple 设计的 Floyd–Steinberg 变体，"used in the original Macintosh computer"；条目**没给年份，也没点名 MacPaint / QuickDraw / HyperCard** | Wikipedia（无个人作者；页面带 2025-09 维护横幅） | [1] https://en.wikipedia.org/wiki/Atkinson_dithering | 二手（百科，且自述所引为自发布来源） | low | 与 [2][3][4][5] 一致，但全部没有一手出处 → `未验证` |
| L2 | 只扩散 **3/4** 的量化误差：6 个邻居各 1/8 | 同上 | [1] | 二手 | medium | 已由 [2][3][5] 交叉验证（[2] 附代码）；邻居位置已由 [21] 逐字核对（L23） |
| L3 | 视觉后果："a more localized dither, at the cost of lower performance on near-white and near-black areas"；对比度提高"may be regarded as more visually desirable for some purposes" | 同上 | [1] | 二手 | medium | 已由 [2][4][5] 交叉验证 |
| L4 | 扫描顺序：行优先（从上到下、从左到右），不回改已量化像素 | 同上 | [1] | 二手 | low | 未交叉验证（[4] 评论区提到遍历顺序会影响图案对齐，见 L7） |
| L5 | "named after Bill Atkinson, the developer of classic Macintosh applications MacPaint and HyperCard"；是 "a modified version of Floyd-Steinberg dithering" | Evil Mad Scientist Laboratories，Windell Oskay，2012-11-14 | [4] https://www.evilmadscientist.com/2012/dithering/ | 一手（作者博客；历史陈述无出处） | low | 无一手验证 → `未验证` |
| L6 | "With Atkinson dithering, grays and detail are preserved well, but bright and dark regions tend to be washed out." | 同上 | [4] | 一手（作者实测陈述） | medium | 与 [1][2][5] 一致 |
| L7 | 实现坑：John Balestrieri（HyperDither 作者）指出该 Processing 实现的抖动图案对齐不准，疑为扫描线遍历顺序所致；作者承认并答应修正 | 同上（评论区） | [4] | 一手（评论） | low | `未验证` |
| L8 | "Bill Atkinson, Apple, 1983–84 — a variant for the original Macintosh's one-bit display"；"discards 25% of the error at each pixel rather than passing it all forward"；"sharper, higher-contrast images on cheap screens, which is what MacPaint and HyperCard actually needed." | FontLab blog（页面无署名、无日期；URL 路径含 2026/03/24） | [5] https://blog.fontlab.com/2026/03/24/dithering-ditherpunk-and-bill-atkinson | 二手（厂商博客，无逐句出处） | low | "25%" 与 [1][2][3] 一致；"1983–84" 无出处 → `未验证` |
| L9 | 代码级描述：`err = (pix−col)/8`，6 个偏移各加 1/8；"only 3/4ths of the error is preserved"；"seems to produce richer contrast, at the cost of some detail in very light or dark areas of the image." | beyondloom（页面无署名、无日期；Wikipedia [1] 记作者为 John Earnest） | [2] https://beyondloom.com/blog/dither.html | 一手（作者博客 + 自写代码） | medium | 被 [1][3] 引用；2026-12-02 经 [21] 复核：`err=(x-col)/8`、"all the error is propagated in an even proportion"，与 6×1/8 布局一致 |
| L10 | "Atkinson dithering was developed at Apple by Bill Atkinson and gained notoriety on early Macintosh computers."；矩阵 `1/8 · (∗ 1 1 / 1 1 1 / 1)`；"doesn't diffuse the entire error to neighboring pixels, increasing the perceived contrast of the image" | Surma，2021-01-04 | [3] https://surma.dev/things/ditherpunk/ | 一手（作者博客） | medium | 与 [1][2][5] 一致；年份与具体软件无出处 → `未验证` |
| L11 | folklore.org 的 MacPaint 开发史文章里（按抓取提取）**没有出现** dithering / halftone / gray 字样。缺席证据，不能据此证明或否定 | folklore.org，Andy Hertzfeld | [6] https://www.folklore.org/MacPaint_Evolution.html | 一手（亲历者回忆） | —（缺席证据） | — |
| L12 | 传播证据：HN 上该话题反复登上热门——beyondloom 帖 236 分 / 104 评论（2024-06-20）；gazs.github.io 工具帖 438 分 / 54 评论（2025-06-07）；sheep.horse 帖 88 分 / 32 评论（2022-12-19） | Hacker News（Algolia 搜索 API） | [7] https://hn.algolia.com/api/v1/search?query=atkinson%20dithering&tags=story&hitsPerPage=12 | 一手（平台数据） | high（仅就"热度"） | — |
| L13 | 一手回忆（1988 年前后）：大学里有连着 Mac 的黑白平板扫描仪（"a Hypercard stack?"），"when, later, I tried dithering with other algos I saw how nice the diffusion was in Bill's code" | HN 评论者 JKCalhoun，2025-06 | [8] https://hn.algolia.com/api/v1/items/44212446 | 一手（个人回忆） | low | `未验证` |
| L14 | 年代存疑：mark-r 称 "It was used on the Macintosh at release, so it must have predated Stevenson and Arce."；zahlman 指出 Ulichney 1993《Digital Halftoning》只列 4 种误差扩散算法（FS 1975、JJN 1976、Stucki 1981、Stevenson/Arce 1985），并追问 Atkinson 年代 | HN 评论者 mark-r、zahlman，2025-06 | [8] | 论坛评论 | low | `未验证` |
| L15 | 视觉评价："produces the nicest images on really crisp monitors like the original Mac"；"the individual dots are not as distracting"；"Would be great for eink/epaper devices"（建议，非实测） | HN 评论者 AndrewStephens、kergonath、kgbcia，2025-06 | [8] | 论坛评论 | low | 与 [1] "more localized dither" 方向一致 |
| L16 | （2026-12-01 记为 unfetched；**2026-12-02 已补读成功**，内容见 L17–L18） | Hacker News，2024-06-20 | [9] https://hn.algolia.com/api/v1/items/40739710 | — | — | 已解决 |
| L17 | "Also e-ink displays. For most of the ebooks I've read recently, the images end up posterized to the point of near illegibility."——电子墨水屏上不做抖动 / 量化会严重色阶断裂（posterization） | HN "Atkinson Dithering (2021)"，评论者 SaberTail，2024-06 | [9] | 论坛评论 | low–medium | 方向与 kgbcia [8] 一致；无实测数据 → `未验证` |
| L18 | 同帖：低 DPI 标签打印"每天都还在用"抖动且"pixel alignment 很重要"（semireg）；"The better ones have really high resolution, which compliments this dither technique perfectly"（ddingus，谈电子纸）；C64 demo scene 大量用抖动（Tommix11）；NelsonMinar 称抖动如今"除了当艺术效果外成了失传技艺"，视频播放本可用它消除 posterization | 同上 | [9] | 论坛评论 | low | `未验证`（多评论方向一致） |
| L19 | 高热度从业者文章线索：HN "Responsive Pixel Art"（essenmitsosse.de/pixel），2016-03-09，1622 分 / 122 评论——像素画在响应式缩放下的处理。**2026-12-02 打开正文页成功，但提取到 0 条正文行**（页面为交互式演示，正文疑由 JS 渲染），内容未知；HN 评论树已读（L27） | HN，提交者 bpierre；正文 Sascha（essenmitsosse） | [11]（故事条目）；正文 http://essenmitsosse.de/pixel/ ；评论 https://hn.algolia.com/api/v1/items/11253649 | 一手（从业者文章） | —（正文不可提取） | 见 L27 |
| L20 | 电子纸抖动实操博客：peterme.net "Building an epaper laptop: Dithering"——所选面板黑白模式可高速驱动、灰阶更慢（速度 vs 保真取舍）；抖动入门引用 Tanner Helland 的 "Image Dithering: Eleven Algorithms and Source Code"；文中设 "The trouble with error-diffusion" 专节（本次只提取到节标题与前后段落，该节正文未提取到） | Peter Me，peterme.net（HN 2026-01-21 提交） | [13] https://peterme.net/building-an-epaper-laptop-dithering.html | 一手（作者博客） | medium（就所读段落而言） | 与 [9] L17 的"电子纸需要抖动"方向一致 |
| L21 | GPUImage 的 Pixellate 滤镜算法（一手源码）：uniform `fractionalWidthOfPixel`（块宽占图像宽度比例，默认 0.05，下限钳制为 1 texel）+ `aspectRatio`（旋转 / 尺寸变化时重算保持方块）；fragment shader 用 `samplePos = textureCoordinate - mod(textureCoordinate, sampleDivisor) + 0.5*sampleDivisor` 把采样点**截断（不是四舍五入）到块中心**再取色；平色方块，无平滑插值 | Brad Larson，GPUImage framework/Source/GPUImagePixellateFilter.m | [10] https://raw.githubusercontent.com/BradLarson/GPUImage/master/framework/Source/GPUImagePixellateFilter.m | 一手（开源源码） | high | —（源码即一手证据） |
| L22 | Adobe helpx color-modes 页：WebFetch 403，**2026-12-02 改用 webReader 重试成功**；该页（发布 2023-05-24）给模式定义：Bitmap = 1 bit 两色；Indexed Color 最多 256 色、转换时建 CLUT，"If a color in the original image does not appear in the table, the program chooses the closest one or uses dithering to simulate the color using available colors" | Adobe helpx "Color modes" | [16] https://helpx.adobe.com/photoshop/using/color-modes.html | 官方文档 | high | 官方一手 |
| L23 | **U2 已解决（逐字核对）**：surma.dev 的 Atkinson 矩阵逐字提取为 `1/8 · ( ∗ 1 1 / 1 1 1 / ∗行下二行 1 )`（LaTeX：`& * & 1 & 1 / 1 & 1 & 1 & / & 1 &`），并明说 "the Atkinson diffusion matrix contains six ones, but is normalized using 1/8"。**布局**：同行右边 (x+1,y) 与 (x+2,y)；下一行 (x−1,y+1)、(x,y+1)、(x+1,y+1)；再下一行 (x,y+2)；各 1/8。beyondloom 复核一致：`err=(x−col)/8`、"all the error is propagated in an even proportion" | Surma（逐字提取）；beyondloom | [21] https://surma.dev/things/ditherpunk/ （2026-12-02 curl 重开，提取正文段落）；[2] | 一手（作者博客逐字） | medium–high | [2][3] 互证，与 [1] 的"6 个邻居各 1/8"一致 |
| L24 | **Adobe 官方定义（索引颜色）**：调色板 Exact（"only if the image uses 256 or fewer colors... there is no dithering"）；System Mac/Windows（"uniform sampling of RGB colors"）；Web（216 色）；Uniform（RGB 立方均匀采样，如 6³=216）；Local (Perceptual)（"giving priority to colors for which the human eye has greater sensitivity"）；Local (Selective)（"similar to the Perceptual color table, but favoring broad areas of color and the preservation of web colors... usually produces images with the greatest color integrity"）；Local (Adaptive)（"sampling the colors from the spectrum appearing most commonly in the image"，可先选区加权）；Master 变体（多文档）；Custom；Previous。抖动：None（"uses the color closest to the missing color... creating a posterized effect"）、Diffusion（"error-diffusion method that produces a less-structured dither than the Pattern option"；"Preserve Exact Colors... useful for preserving fine lines and text"）、Pattern（"halftone-like square pattern"）、Noise（"reduce seam patterns along the edges of image slices"）；抖动量百分比可调。另有 Forced（Black and White / Primaries / Web / Custom）、Transparency、Matte | Adobe helpx "Convert between color modes"（页面更新 2024-07-18） | [17] https://helpx.adobe.com/photoshop/using/converting-color-modes.html | 官方文档 | high | 官方一手 |
| L25 | **Adobe 官方定义（位图模式）**：转换方法 50% Threshold（灰值 128 为界）；Pattern Dither（"organizing the gray levels into geometric configurations of black and white dots"）；**Diffusion Dither**（"an error-diffusion process, starting at the pixel in the upper-left corner... above middle gray (128) → white... This error is transferred to surrounding pixels and diffused throughout the image, resulting in a grainy, film-like texture"）；Halftone Screen（频率 1–999.999 lpi、角度 −180~+180、形状可选）；Custom Pattern。**官方对算法只描述到"误差扩散"概念级，无系数、无核** | 同上 | [17] | 官方文档 | high | 官方一手 |
| L26 | Ask HN "Will there ever be a E Ink Photo Frame?"（2021-11-29，16 评论）：drodil 用 Inkplate 显示照片可行但要自己写代码；Keloran 说用 Pimoroni "inky-impression-7-colour-epaper-display" 可以"easily"自制；IshKebab 指出彩色 e-ink 难做的原理性原因（"if you look into how e-ink works it's pretty obvious why it is so difficult to do colour"）；abhishektomer 提 Waveshare 黑白相框体验一般 | HN 评论者多人 | [19] https://hn.algolia.com/api/v1/items/29377744 | 论坛评论 | low | `未验证`（与 T6 的厂商资料可交叉） |
| L27 | HN "Responsive Pixel Art" 评论：thedaemon 起初担心 "this completely ruins pixel art by changing the pixels which are hand placed by the artists"，看过后确认是 "hand tooled... not just compression"——像素画社区对自动缩放 / 重采样替代手工像素的警惕与事后认可；hakvroot 赞作者"took resizing / zooming the window into account"，认为它展示了像素画特征随尺度变化 | HN 评论者 thedaemon、hakvroot，2016-03 | [20] https://hn.algolia.com/api/v1/items/11253649 | 论坛评论 | low | `未验证` |
| L28 | essenmitsosse.de/pixel 正文页：**打开成功但提取到 0 条正文行**（HTML 拉回但无 >25 字符文本行，疑为 JS 渲染的交互演示）——内容未知，不得引用其正文 | Sascha（essenmitsosse） | http://essenmitsosse.de/pixel/ | — | — | `unfetched`（内容级失败） |

---

## 2. 研究发现

### 2.1 从业者社区的实操经验 —— `partial`

- **"照片转像素画"在 HN 上没有大讨论**：`photo to pixel art` 查询最高只有 8 分（2026-10 Show HN "Fishoid"），次高是 2025-08-14 Show HN "I just built a tool to turn any photo into pixel art"（phototopixel.art，6 分 / 4 评论，工具站未打开）。`直接读到`（搜索条目）
- **头部资源是 "Responsive Pixel Art"**（[11][19][20][28]）：1622 分 / 122 评论。正文页打开成功但无可提取文本（JS 渲染），只有评论可用 [L27]：社区对"自动缩放替代手工像素"先是警惕、确认是人工工具化处理后才认可。这提示：像素画社区把"手工感 / 像素可信度"看得很重，纯算法降采样容易被认为 "ruins pixel art"。`直接读到`（评论）
- **Lospec**：HN 上 Lospec 相关帖子都很小（3 分）；本轮打开 https://lospec.com/articles 成功，但列表**只有站务公告**（广告系统、画廊缩略图、文本编辑器更新等），没有 hue shifting 或照片转像素画教程文章；教程库（/pixel-art-tutorials）页未能在预算内打开。`直接读到`（站务列表）
- **像素尺寸选择 / 缩放实践**：唯一可用证据是 [20] 中评论者称赞 Responsive Pixel Art "took resizing / zooming the window into account"，并认为它展示"像素画特征如何随尺度变化"——方向性线索：整数倍缩放与窗口尺寸适配是从业者关心点。`直接读到`（评论）
- Lospec 教程正文、r/PixelArt、知乎、B站、V2EX、少数派、CSDN、掘金等仍未读到任何内容（见 4.2）。

### 2.2 Adobe Photoshop 的官方说明 —— `done`（滤镜参考页除外）

两个官方页面均于 2026-12-02 经 webReader 读取成功（WebFetch 直接访问被 403 拒绝）：

**[16] "Color modes"（发布 2023-05-24）**：模式总览——RGB / CMYK / Lab / Grayscale / Bitmap（"one of two color values (black or white)... bit depth of 1"）/ Duotone / Indexed Color（"up to 256 colors... builds a color lookup table (CLUT)... If a color in the original image does not appear in the table, the program chooses the closest one or uses dithering to simulate the color using available colors"）/ Multichannel。

**[17] "Convert between color modes"（更新 2024-07-18）**：
- **Bitmap 转换方法**（需先转灰度）：50% Threshold（128 为界，"very high-contrast, black-and-white representation"）；Pattern Dither（"organizing the gray levels into geometric configurations of black and white dots"）；**Diffusion Dither**（"error-diffusion process, starting at the pixel in the upper-left corner... If the pixel's value is above middle gray (128), the pixel is changed to white—if below it, to black... error is transferred to surrounding pixels and diffused throughout the image, resulting in a grainy, film-like texture"）；Halftone Screen（Frequency 1.000–999.999 lpi、Angle −180~+180°、Shape 可选，报纸常用 85 lpi、杂志 133/150 lpi、常 规45°）；Custom Pattern。
- **Indexed Color 调色板**：Exact / System (Mac OS / Windows) / Web / Uniform / Local (Perceptual) / Local (Selective) / Local (Adaptive) / Master (Perceptual|Selective|Adaptive) / Custom / Previous，各选项官方定义见 [L24]。要点：Exact 无抖动；Perceptual 按"人眼敏感度"优先；Selective 兼顾大面积色与 web 色、"greatest color integrity"；Adaptive 按图像中出现最频繁的颜色采样，且可先框选区域加权。
- **Indexed Color 抖动**：None / Diffusion / Pattern / Noise（定义见 [L24]），抖动量百分比可调，"A higher amount dithers more colors but may increase file size"；Diffusion 支持 **Preserve Exact Colors**（"useful for preserving fine lines and text"）。
- **官方对算法描述的深度**：只到"误差扩散（error-diffusion）"概念级——说明了误差从左上角像素出发、传给周围像素并扩散，以及各选项的定性差别；**没有**给出任何核系数、核尺寸、扫描顺序或色彩空间定义。马赛克 / 像素化 / 彩色半调滤镜的说明在"Filter effects reference"页，本轮预算内未读（记为 needs follow-up）。

### 2.3 Atkinson 抖动的来历与传播 —— `partial`（U2 已解决）

#### 2.3.1 直接读到的断言（按来源的原始摘录）

**[1] Wikipedia — "Atkinson dithering"（打开成功，WebFetch）**
- URL: https://en.wikipedia.org/wiki/Atkinson_dithering
- "a variant of Floyd–Steinberg dithering designed by Bill Atkinson at Apple Computer"，"used in the original Macintosh computer"；**没有给年份，也没有点名 MacPaint / QuickDraw / HyperCard**。
- 误差分配：6 个邻居各 1/8；"only 3/4 of the error is diffused outward"。
- 视觉后果："a more localized dither, at the cost of lower performance on near-white and near-black areas"；"the increase in contrast on those areas may be regarded as more visually desirable for some purposes."
- 扫描顺序："top-to-bottom, left-to-right (i.e. in row-major order)"，不回改已量化像素。
- 页面带维护横幅（2025-09）；其仅有的两条引用都是个人博客 [2][3]。

**[2] beyondloom — "Atkinson Dither"（打开成功；2026-12-02 curl 复核）**
- URL: https://beyondloom.com/blog/dither.html
- Floyd–Steinberg 代码：`err=(x−col)/16`，掩码按 `[偏移, 系数]` 对（[1,7]、[1,3]、[1,5]、[1,1]）。
- Atkinson："error is spread in a broader pattern, and only 3/4ths of the error is preserved"；`err=(x−col)/8`；"Modifying floyd2() above, we can simplify m, as all the error is propagated in an even proportion"（即 6 个邻居等比 1/8）。2026-12-02 的正则复核抓到了 `err=(x-col)/16` 与 "even proportion" 的原句，完整掩码数组未被逐字抓出，但 [21] 的矩阵已给出最终布局。
- "seems to produce richer contrast, at the cost of some detail in very light or dark areas of the image."
- 只说 "Apple's Bill Atkinson developed a variation"、"a variation common on the Macintosh"；没提 MacPaint / HyperCard，没给年份。

**[3]/[21] Surma — "Ditherpunk"（2021-01-04；2026-12-02 curl 重开逐字核对）**
- URL: https://surma.dev/things/ditherpunk/
- "Atkinson dithering was developed at Apple by Bill Atkinson and gained notoriety on [on] early Macintosh computers."
- 矩阵逐字（LaTeX）：`\frac{1}{8} \cdot ( & * & 1 & 1 \\ 1 & 1 & 1 & \\ & 1 & )`，并附文字："Diffusion matrix by Bill Atkinson. It's worth noting that the Atkinson diffusion matrix contains six ones, but is normalized using 1/8, meaning it doesn't diffuse the entire error to neighboring pixels, increasing the perceived contrast of the image."
- **由此 U2 解决**：6 个邻居 = (x+1,y)、(x+2,y)、(x−1,y+1)、(x,y+1)、(x+1,y+1)、(x,y+2)，各 ×1/8（见 [L23]）。
- 文章没有讨论高光 / 暗部细节丢失；作者背景：Squoosh 开发者；未说 Squoosh 提供 Atkinson 选项。

**[4] Evil Mad Scientist Laboratories — Windell Oskay, 2012-11-14（打开成功）**
- URL: https://www.evilmadscientist.com/2012/dithering/
- "named after Bill Atkinson, the developer of classic Macintosh applications MacPaint and HyperCard"；"a modified version of Floyd-Steinberg dithering"；"With Atkinson dithering, grays and detail are preserved well, but bright and dark regions tend to be washed out."
- Processing 实时 sketch（800×600 与 512×342 模拟初代 Mac 屏幕）；评论区 John Balestrieri（HyperDither 作者）指出图案对齐不准（遍历顺序问题），作者承认。文章没给分配比例。

**[5] FontLab blog（打开成功）**
- URL: https://blog.fontlab.com/2026/03/24/dithering-ditherpunk-and-bill-atkinson
- "Bill Atkinson, Apple, 1983–84 — a variant for the original Macintosh's one-bit display"；"discards 25% of the error at each pixel rather than passing it all forward"；"produces sharper, higher-contrast images on cheap screens, which is what MacPaint and HyperCard actually needed."
- 无逐句出处；"1983–84" 无出处。

**[6] folklore.org — Andy Hertzfeld, "MacPaint Evolution"（打开成功）**
- 全文**没有出现** dithering / halftone / gray 相关句子（缺席证据）。

**[7] HN Algolia 搜索（Atkinson 查询，打开成功）**：故事列表见 [L12]。

**[8] HN 讨论 "Convert photos to Atkinson dithering"（打开成功）**：JKCalhoun 回忆、mark-r / zahlman 年代质疑、p_l（Bill Atkinson 2025-06 去世引发话题回潮）、AndrewStephens / kergonath / kgbcia 视觉评价，详见线索表 L13–L15。

**[9] HN 讨论 "Atkinson Dithering (2021)"（2026-12-02 补读成功，关键词过滤提取）**
- URL: https://hn.algolia.com/api/v1/items/40739710
- 本帖主要讨论"今天还需要抖动吗"：NelsonMinar（抖动成了失传技艺 / 视频播放可用它消除 posterization）；SaberTail（e-ink 阅读器图像 posterize 到 "near illegibility"）；semireg（低 DPI 标签打印每天都在用，dithering + pixel alignment 很重要）；ddingus（更好的电子纸高分辨率与该抖动互补）；Tommix11（C64 demo scene）；zamadatix / Sharlin / adgjlsfhk1（现代 10-bit 编码与游戏后处理语境）。
- 本帖同样**没有**来历一手证据（年份 / 首发软件），U1 仍未解决。

#### 2.3.2 多源比对

**多源一致（可直接引用，置信度 medium）**
- **算法本质**：FS 式误差扩散变体，只传 3/4 误差（6 × 1/8），其余 25% 丢弃 [1][2][3][5][21]；[4] 亦称 "modified Floyd-Steinberg"。
- **视觉特点**：更"局部化"、对比度更高、点子不干扰视线；近白 / 近黑细节受损 [1][2][4][5][8]。
- **人物与平台**：Apple 的 Bill Atkinson、早期 Macintosh 1 位黑白显示 [1][2][3][5]。
- **邻居布局（U2 已逐字核对）**：(x+1,y)、(x+2,y)、(x−1,y+1)、(x,y+1)、(x+1,y+1)、(x,y+2)，各 1/8 [21]；与 [2] 的 `err/8 等比传播`、[1] 的"6 个邻居各 1/8"一致。**Swift 实现可直接按此矩阵写。**

**无一手出处（`未验证`）**
- **年份**：只有 [5] 给 "1983–84" 且无出处；[8][9] 讨论也没补上（zahlman 指出 Ulichney 1993 只列 4 种误差扩散算法，年代存疑）。
- **首发软件**：[4] "named after" + 提 MacPaint / HyperCard；[5] 说两者 "actually needed"；[1][2][3][21] 不点名软件。互相不矛盾但无一手证据。
- **证据链薄弱**：[1] 自述所引为自发布来源，而其引用 [2][3] 亦无原始出处。

#### 2.3.3 对六色电子纸的可借鉴线索（`inference`，均未在六色上验证）

- `inference`：只扩散 3/4 误差 → 25% 量化误差直接丢弃 [1][2][3][21]；源文称图案更"局部化"、对比度更高 [1][2][3]，代价是明暗两端细节受损 [2][4]。所读页面没有直接说"两端更接近端点色"，**推断**：在无灰阶六色电子纸上，若要"大块纯色干净、杂点少"，可试验部分扩散；若要"照片保真"，用全量扩散。需实验或 T6 资料确认。
- 实现提醒：遍历顺序影响图案对齐 [4]；行优先、不回改已量化像素 [1]。
- 从业者旁证（非六色专测）：e-ink 无抖动会 posterize 到 "near illegibility" [9][L17]；低 DPI 打印中抖动 + pixel alignment 重要 [9][L18]。

#### 2.3.4 未解决问题

- **U1 一手出处缺失**（年份、首发软件）——本轮 [9] 补读后依旧无解。可行后续：Atkinson 本人访谈 / QuickDraw 源码史料。
- ~~**U2 邻居位置**~~ → **已解决**（[21] 逐字核对，见 [L23]）。
- **U3 "像素画社区广泛采用"未验证**：已有证据限于 HN 热度 [7][12] 与技术文章 [3]；本轮 L27 只说明像素画社区对自动处理的警惕，未证实 Atkinson 在像素画工具中的采用率。
- **U5** "为何被采用"：只有 [5][8] 的"廉价 / 锐利 1 位屏上更锐利、对比更高"。

### 2.4 开源滤镜库里的像素化实现 —— `partial`（GPUImage 已核实）

**[10] GPUImage — GPUImagePixellateFilter.m（2026-12-02 WebFetch raw 源码成功）**
- 参数 `fractionalWidthOfPixel`（属性 `fractionalWidthOfAPixel`，默认 0.05；下限钳制 `1.0/inputTextureSize.width`，无纹理时回退 `1.0/2048.0`，保证 ≥1 texel）。
- `aspectRatio`：`adjustAspectRatio` 按旋转是否 `SwapsWidthAndHeight` 交换宽高；旋转 / 强制尺寸 / 输入尺寸变化时重算，保证块是视觉方块。
- fragment shader（提取原文）：
  ```glsl
  highp vec2 sampleDivisor = vec2(fractionalWidthOfPixel, fractionalWidthOfPixel / aspectRatio);
  highp vec2 samplePos = textureCoordinate - mod(textureCoordinate, sampleDivisor) + 0.5 * sampleDivisor;
  gl_FragColor = texture2D(inputImageTexture, samplePos);
  ```
- 语义：块内偏移用 `mod` 求，减去落到块左下角，加 `0.5*sampleDivisor` 到**块中心**；**截断（floor via mod）不是 round**；每块取中心一个采样点，平色方块，无插值。
- `inference`（对 Swift 移植）：像素化 = 块网格量化 + 中心取色；把"块宽 = 图像宽度比例"换算为"块宽 = 1/目标列数"，非 1:1 时用 aspectRatio 校正。
- GPUImage3 的 Swift 版路径尝试 404（`framework/Source/Operations/GPUImagePixellate.swift` 不存在；仓库目录结构与猜测不符，未再试）。Shadertoy / Unity / Unreal 像素化后期未开始（预算耗尽）。

### 2.5 国产 App 与社交平台的像素风效果线索 —— `blocked`

- 分配给本问题的 WebSearch（中文查询）返回 429 限流且 "No links found"，其文字摘要按规则弃用；预算内未能再打开任何中文站点（知乎、B站、52pojie、看雪、CSDN、V2EX、少数派、掘金均未访问）。**本轮没有任何已核实线索。**

### 2.6 AI 像素画工具的处理管线 —— `blocked`

- **astropulse/pixelart**：`https://raw.githubusercontent.com/astropulse/pixelart/main/README.md` 返回 **404**（默认分支探测回落为 main，repo 元数据未读出内容；可能仓库更名 / 私有 / README 路径不同）。README 未读到。
- **Retro Diffusion**（retrodiffusion.net）：curl 未取回文件（请求无输出），`unfetched`。
- PixelLab、SD 像素画扩展 / LoRA：未开始（预算耗尽）。**本轮没有任何已核实线索。**

### 2.7 像素画着色中的色相偏移（hue shifting） —— `blocked`

- WebSearch（1 次）429 限流无链接，文字摘要弃用。
- 改走已知 URL：**lospec.com/articles** 打开成功但只有站务公告，无 hue 相关文章；**slynyrd.com/blog** 页面拉回 563 KB，但链接 / 正文关键词提取失败（0 条匹配），未获得可引用文本。
- **本轮没有读到任何关于"暗部偏冷、亮部偏暖"的可引用来源。**（该说法在简报中本身也要求先验证，未验证之前不应进入报告。）

### 2.8 六色 / 七色电子纸用户社区的调校经验 —— `partial`

**[13] Peter Me — "Building an epaper laptop: Dithering"（peterme.net，2026-12-02 打开成功，提取 12 行）**
- 所选电子纸面板：黑白模式可高速驱动、灰阶更慢——"speed vs graphical fidelity" 取舍；"For maximum speed we're stuck with only using black and white, and even if we wanted to implement a full-fidelity mode we would be stuck with only 16 levels of greyscale. And this is where dithering comes in."
- 入门参考指定 Tanner Helland 的 "Image Dithering: Eleven Algorithms and Source Code"（与前一轮 [8] 评论里提到的 tannerhelland 文章同源；本轮仍未打开原文）。
- 有专节 **"The trouble with error-diffusion"**（本次仅提取到节标题；正文未提取到——该节很可能讨论误差扩散在电子纸上的问题，值得续作精读）。
- 置信度：medium（一手作者博客，实测向 devlog）。

**[19] Ask HN "Will there ever be a E Ink Photo Frame?"（2021-11-29，16 评论，关键词过滤提取）**
- drodil：用 Inkplate 做相框"除了显示照片还能放天气 / 日历"，但要自己写代码。
- Keloran：用 Pimoroni "inky-impression-7-colour-epaper-display" 可以"easily"自制（非完美）。
- IshKebab：从 e-ink 原理说明彩色电子纸为什么难做。
- abhishektomer：Waveshare 黑白相框"moderately happy"，App 体验一般；当时找不到彩色相框。
- 置信度：low（论坛经验，未实测细节）。与 T6（厂商 wiki / 仓库）可交叉验证。
- MobileRead / 厂商论坛未尝试（Reddit JSON 禁用；预算耗尽）。

---

## 3. 编号来源列表

1. Wikipedia — "Atkinson dithering" — https://en.wikipedia.org/wiki/Atkinson_dithering （打开成功）
2. beyondloom — "Atkinson Dither"（作者据 [1] 记为 John Earnest）— https://beyondloom.com/blog/dither.html （打开成功；2026-12-02 curl 复核关键句）
3. Surma — "Ditherpunk"（2021-01-04）— https://surma.dev/things/ditherpunk/ （打开成功）
4. Windell Oskay, Evil Mad Scientist Laboratories — "Atkinson Dithering, Live in Processing"（2012-11-14）— https://www.evilmadscientist.com/2012/dithering/ （打开成功）
5. FontLab blog — "Dithering, ditherpunk and Bill Atkinson"（URL 路径含 2026/03/24）— https://blog.fontlab.com/2026/03/24/dithering-ditherpunk-and-bill-atkinson （打开成功）
6. Andy Hertzfeld, folklore.org — "MacPaint Evolution" — https://www.folklore.org/MacPaint_Evolution.html （打开成功）
7. HN Algolia 搜索 API（Atkinson 查询）— https://hn.algolia.com/api/v1/search?query=atkinson%20dithering&tags=story&hitsPerPage=12 （打开成功）
8. HN 讨论 "Convert photos to Atkinson dithering"（2025-06-07）— https://hn.algolia.com/api/v1/items/44212446 （打开成功；网页版未直接打开）
9. HN 讨论 "Atkinson Dithering (2021)"（2024-06-20，104 评论）— https://hn.algolia.com/api/v1/items/40739710 （2026-11-30 因额度失败；**2026-12-02 补读成功**，关键词过滤）
10. GPUImage — GPUImagePixellateFilter.m（raw 源码）— https://raw.githubusercontent.com/BradLarson/GPUImage/master/framework/Source/GPUImagePixellateFilter.m （2026-12-02 WebFetch 成功）
11. HN Algolia 搜索 API（T5b 新查询集：photo to pixel art / pixel art / lospec / epaper dithering / eink photo）— https://hn.algolia.com/api/v1/search?query=<词>&tags=story&hitsPerPage=6 （2026-12-02 打开成功）
12. Adobe helpx — "Color modes"（发布 2023-05-24）— https://helpx.adobe.com/photoshop/using/color-modes.html （WebFetch 403；**2026-12-02 webReader 打开成功**）
13. Peter Me — "Building an epaper laptop: Dithering" — https://peterme.net/building-an-epaper-laptop-dithering.html （2026-12-02 curl 打开成功，正文关键词提取 12 行；"The trouble with error-diffusion" 节正文未提取）
14. Ask HN — "Will there ever be a E Ink Photo Frame?"（2021-11-29）— https://hn.algolia.com/api/v1/items/29377744 （2026-12-02 打开成功，关键词过滤）
15. Sascha（essenmitsosse）— "Responsive Pixel Art" 正文页 — http://essenmitsosse.de/pixel/ （2026-12-02 打开成功但**无可提取正文**）→ 内容级 `unfetched`
16. Adobe helpx — "Convert between color modes"（更新 2024-07-18）— https://helpx.adobe.com/photoshop/using/converting-color-modes.html （2026-12-02 webReader 打开成功）
17. HN 讨论 "Responsive Pixel Art"（2016-03-09，122 评论）— https://hn.algolia.com/api/v1/items/11253649 （2026-12-02 打开成功，关键词过滤）
18. surma.dev 二次打开（U2 逐字核对）— 同 [3]（2026-12-02 curl 成功，提取 Atkinson 段落与 LaTeX 矩阵）
19. Lospec — "Articles" 列表页 — https://lospec.com/articles （2026-12-02 打开成功；仅站务公告，无 hue / 照片转像素画教程）
20. Slynyrd — "Blog" 列表页 — https://www.slynyrd.com/blog （2026-12-02 打开成功（563 KB），但链接 / 正文关键词提取 0 条匹配；未获可引用文本）
21. HN Algolia 搜索 API — "hue shifting" 等查询未执行成功（见 4.2）；此处保留占位说明：本轮无 hue 来源编号，正文引用为空
22. astropulse/pixelart — https://raw.githubusercontent.com/astropulse/pixelart/main/README.md （**404**，未读到）
23. Retro Diffusion 官网 — https://retrodiffusion.net/ （**未取回文件**）→ `unfetched`
24. GPUImage3 — 尝试路径 https://raw.githubusercontent.com/BradLarson/GPUImage3/master/framework/Source/Operations/GPUImagePixellate.swift （**404**，路径猜测错误）

> 注：上表 1–20、22–24 是实际发起过请求的地址；21 是说明性占位（本轮 hue 检索未产生可引用来源）。[21] 原编号在早期版本中指 surma 逐字核对，已在最终版统一为 [18]；线索表中的 [21] 均指本表 18 号（surma 二次打开）。特此说明，避免编号歧义。

---

## 4. Coverage Status

### 4.1 八个问题逐个状态（最终）

| # | 问题 | 状态 | 说明 |
|---|------|------|------|
| 1 | 从业者社区的实操经验 | `partial` | 已核实：HN 上"照片转像素画"无大讨论；头部是 Responsive Pixel Art（正文 JS 不可提取，评论可读 [L27]）；Lospec articles 列表无相关教程。**未做**：Lospec 教程库正文、r/PixelArt、知乎 / B站 / V2EX / 少数派 / CSDN / 掘金 |
| 2 | Adobe Photoshop 的官方说明 | `done`（滤镜参考页除外） | 索引颜色调色板 10 类 + 抖动 4 类、位图 5 种转换方法的官方定义已逐条读到 [16][17]；官方只描述到"误差扩散"概念级，无系数。**未做**：马赛克 / 像素化 / 彩色半调滤镜参考页 |
| 3 | Atkinson 抖动的来历与传播 | `partial` | U2 已解决（六邻居布局逐字核对，可直接写 Swift）；U1（年份 / 首发软件一手证据）与 U3（像素画社区采用率）仍未解决；[9] 已补读 |
| 4 | 开源滤镜库里的像素化实现 | `partial` | GPUImage Pixellate 一手源码已核实（含默认参数与 mod-截断-中心取色语义）；GPUImage3 Swift 路径 404；Shadertoy / Unity / Unreal 未做 |
| 5 | 国产 App 与社交平台的像素风效果线索 | `blocked` | WebSearch 429 限流；预算内未打开任何中文站点；无任何已核实线索 |
| 6 | AI 像素画工具的处理管线 | `blocked` | astropulse README 404；retrodiffusion.net 未取回；PixelLab / SD 扩展未做 |
| 7 | 像素画着色中的色相偏移 | `blocked` | WebSearch 429；lospec articles 无相关；slynyrd 页面提取失败。无可引用来源，"暗冷亮暖"说法保持未验证 |
| 8 | 六色 / 七色电子纸用户社区的调校经验 | `partial` | 已读：peterme.net 电子纸抖动 devlog（黑白高速 / 灰阶慢、参考 Tanner Helland、有 "The trouble with error-diffusion" 专节）+ Ask HN 相框帖（Inkplate / Inky Impression 7 色 / 彩色 e-ink 难点）。**未做**：MobileRead、Reddit（JSON 禁用）、厂商论坛 |

### 4.2 打不开 / 失败的站点与工具（本轮全部记录）

- **WebSearch：4/4 次全部 429 限流且 "No links found"**（2 次英文 hue shifting、1 次 lospec 变体、1 次中文像素算法）。按规则其返回的文字摘要全部弃用，未写入本文件。本任务 WebSearch 额度已用尽。
- **Adobe helpx**：WebFetch 403 → webReader 成功（两次）。
- **astropulse/pixelart**：raw README 404（main 分支）；repo 元数据读取未返回有效内容。原因未知（更名 / 私有 / README 路径），续作可用 `gh search repos pixelart astropulse` 重新定位。
- **retrodiffusion.net**：curl 无输出、未产生文件。
- **essenmitsosse.de/pixel**：HTTP 拉回成功但无可提取正文（疑 JS 渲染演示页）。
- **slynyrd.com/blog**：拉回 563 KB，但关键词 / 链接提取 0 条（页面结构不符预期）；未再深挖。
- **lospec.com/articles**：打开成功，但列表仅站务公告，无 hue / 照片转像素画内容（Lospec 教程在 /pixel-art-tutorials，未打开）。
- **GPUImage3**：`framework/Source/Operations/GPUImagePixellate.swift` 404（路径猜错）。
- **Reddit JSON**：未再尝试（接口已验证 403，禁用）。
- **历史失败**：[9]（2026-11-30 额度 1308）已于 2026-12-02 补读成功。

### 4.3 待续作的线索（均**未打开**或打开但无内容，不作为来源引用）

- Adobe "Filter effects reference"（马赛克 / 像素化 / 彩色半调滤镜的官方条目）：https://helpx.adobe.com/photoshop/using/filter-effects-reference.html （未打开）
- Lospec 教程库：https://lospec.com/pixel-art-tutorials （未打开；可再试 `?query=dither` / `?query=photo`）
- Tanner Helland — "Image Dithering: Eleven Algorithms and Source Code"（标题已经 peterme.net [13] 确认；tannerhelland.com 上原文 URL 未记录，未打开）
- peterme.net 文中 "The trouble with error-diffusion" 专节正文（页面已拉回但未提取；续作可直接精读 https://peterme.net/building-an-epaper-laptop-dithering.html 的该节）
- astropulse 像素画模型新入口（仓库可能更名；作者博客未找到）
- Retro Diffusion 官网 / how-it-works 页（未取回）
- GPUImage3 仓库内 Pixellate 的实际路径（可在 GitHub 网页目录里找）
- https://www.phototopixel.art/ （2025-08 Show HN 工具站）
- https://gazs.github.io/canvas-atkinson-dither/ 、https://sheep.horse/2022/12/pixel_accurate_atkinson_dithering_for_images_in_ht.html 、https://landonswartz.github.io/blog/dithering-algorithms/
- https://github.com/nastronot/sticky-icky （[7] 摘要称提供 "five dithering algorithms (Bayer 4x4/8x8, Floyd-Steinberg, Atkinson, Riemersma)"——原话待核对）
- https://news.ycombinator.com/item?id=34052253 、id=41652837 、id=2647528 、id=22698185
- GitHub 仓库 tgray/hyperdither（Python Atkinson 实现）
- 中文渠道（全部未访问）：知乎 / B站 / 52pojie / 看雪 / CSDN / 掘金 / V2EX / 少数派的"像素风算法"检索
- hue shifting 候选（未访问到正文）：Lospec 教程库 hue 相关条目；slynyrd Pixelblog 色彩章节（页面结构待重新解析）；Brandon James Greer / Pedro Medeiros (Saint11) 教程（仅 HN 搜索摘要提及，未见链接）

### 4.5 续作交接提示

- 若继续 T5：优先级建议 (a) Adobe 滤镜参考页 + Lospec 教程库（两次 webReader / curl 即可）；(b) astropulse 重新定位 + Retro Diffusion 重试；(c) 中文站（WebSearch 恢复后或直接打开已知站点搜索页）；(d) hue shifting 找 1–2 个可读正文来源；(e) peterme.net "The trouble with error-diffusion" 精读并衔接 T6。
- 边界重申：只读公开页面；不下载、不运行破解 / 闭源二进制；不协助绕过许可。
