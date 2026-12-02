# 研究笔记 T6：六色电子纸（Spectra 6 类面板）专用图像处理

- **项目:** image-discretization-algorithms
- **角色:** researcher（第一步 T6，2026-11-30；第二步续作 T6b，2026-12-01）
- **日期:** 2026-11-30 开始，2026-12-01 续写并收尾
- **状态:** **第二步完成（部分）**——Q5、Q7 完成；Q1、Q2、Q4、Q6 部分完成；Q3（学术论文）因搜索工具限流受阻
- **目标设备事实（由主代理提供，本研究不重新核实设备）:** TodooCard / T3，528×792，六色（黑 / 白 / 黄 / 红 / 蓝 / 绿），无灰阶，4-bit 色码，静态显示。面板"属于 E Ink Spectra 6 一类"是**未证实推断**，下文凡涉及 Spectra 6 的规格均标注为"对同类面板的推断依据"，不是设备事实。

> 读取状态约定：`已读` = 实际打开并读到正文 / 源码；`已读（grep 行）` = 只读了按关键词筛出的源码行，不是全文；`部分` = 只读到元数据或片段；`打开失败` = 尝试打开但失败（写明原因）；`存在未读` = 只出现在搜索结果里、没有打开，**不构成证据，不描述其内容**；`PDF 全文未读` = 只有 PDF，按简报规则不抓取。

> 第一步中断说明（2026-11-30）：第一步只完成了 Q1 的一小部分（3 个 E Ink 官方页面 `[1][2][3]`），随后搜索工具限流（HTTP 429）、抓取工具报额度上限（错误码 1308），其余抓取全部失败，Q2–Q7 当时标为"未开始"，没有补写任何凭记忆的内容。

> 第二步说明（2026-12-01，T6b）：预算 25 次工具调用、WebSearch ≤ 6 次。实际用 25 次；WebSearch 用 4 次，其中 **3 次被限流（HTTP 429 / code 1302），返回的是没有任何链接的"凭记忆"文本，已全部弃用、未写入本文件**（其中一段声称 Spectra 6 用"六种颜料：白 / 黑 / 青 / 品红 / 黄 / 红"，与已读来源 `[3][21]` 不符，尤其不可用）。读取方式：GitHub 元数据用 `gh api`；README / 源码用 `curl` 读 raw.githubusercontent.com（只输出到终端，不落盘、不执行）；Waveshare wiki 走 MediaWiki API 读 wikitext；其余网页用 `WebFetch`。没有 clone、下载或执行任何第三方代码；没有抓取任何 PDF。

---

## 证据表

| # | 来源 | URL | 关键断言 | 类型 | 置信度 | 读取状态 |
|---|---|---|---|---|---|---|
| 1 | E Ink 官方产品页 E Ink Spectra™ 6 | https://www.eink.com/brand/detail/Spectra6 | 官方 Features 仅三条：分辨率 "Up to 200 pixels per inch (PPI)"；"Typical contrast ratio: 30:1 (Depending on panel size)"；工作温度 0–50 °C。宣称 "an enhanced color spectrum and an advanced color imaging algorithm to provide full color"。**页面没有出现 4096 色、任何颜色数、反射率数值、图像处理工具或 SDK，也没有出现 "dithering" 一词。** 提到 E Ink Sparkle™ 局部闪烁效果。列出三个 Spectra 6 模块：EL040EF1（4"）、EL081EF2（8.14"）、EL073TF1U5（7.3"）。写明模块 "planned for release in 2024"，并标注 "2024 Display of the Year" | primary（厂商） | 高 | 已读 |
| 2 | E Ink 新闻稿 "E Ink Spectra 6 Wins Display of the Year During 2024 Display Week"（页面日期 2024-05-09） | https://www.eink.com/news/detail/E-Ink-Spectra-6-Wins-Display-of-the-Year-During-2024-Display-Week | 原话："The display features a 60,000 color gamut and a contrast ratio of up to 30:1."；"an advanced color imaging algorithm to improve marketing and advertising performance"；"E Ink Spectra only uses power to update an image and not to maintain it"；"nearly 180-degree viewing angle"。无 4096 色说法、无 PPI、无反射率、无温度、无刷新方式 | primary（厂商） | 高 | 已读 |
| 3 | E Ink 新闻稿 "E Ink Unveils Spectra™ 6 9-Color for Smoother, More Vibrant Images"（页面日期 2026-11-10） | https://www.eink.com/news/detail/E-Ink-Unveils-Spectra-6-9Color-for-Smoother-More-Vibrant-Images | 九色版 "adds orange, cyan and light green to the existing black, white, red, yellow, blue and green set"；"The expanded palette supports finer color transitions, resulting in smoother images with less pixelation."；系统 "must be supported by a system-on-chip (SoC) paired with an E Ink timing controller (TCON)"；客户方（Aura）CTC 原话 "With nine base colors, our dithering algorithm has more to work with"，该产品使用 Aura 的 "proprietary dithering algorithm"；先出 10 寸；Aura Ink 10" 为 200 PPI。无颜色总数、无对比度、无反射率、无温度 | primary（厂商） | 高 | 已读 |
| 4 | 本地已有文档 `docs/image-discretization-algorithms.html`（仓库内文件，无 URL） | /Users/shiye/work/github/another-todoo/docs/image-discretization-algorithms.html | 第 215–237 行附近 6 个电子纸仓库条目的描述原文（见"已有文档描述核实表"）。只作为核实基线 | local artifact（待核实的二手描述） | — | 已读（本地） |
| 5 | aitjcize/epaper-image-convert（README、`src/palettes.js`、`src/processor.js` 关键行） | https://github.com/aitjcize/epaper-image-convert ；https://raw.githubusercontent.com/aitjcize/epaper-image-convert/HEAD/src/palettes.js | **JavaScript / Node.js 库（npm 包），不是 Python**；MIT。功能：S 曲线 / 对比度两种色调映射（`--tone-mode scurve\|contrast`，默认 `contrast`，`processor.js:473`）；误差扩散 Floyd–Steinberg / Stucki / Burkes / Sierra；"Dynamic Range Compression"（`compressDynamicRange`：取 perceived 调色板黑 / 白的 L\* 作压缩端点，`processor.js:500–516`）；调色板成对存放 `theoretical`（送设备）/ `perceived`（用于抖动计算）。内置 `SPECTRA6.perceived`：black (2,2,2)、white (190,200,200)、yellow (205,202,0)、red (135,19,0)、blue (5,64,158)、green (39,102,60)；`theoretical` 为纯色。最近色可选 `rgb` 或 `lab`（CIELAB ΔE76，`processor.js:139,293`）。README 的自定义 perceived 示例：black (5,5,5)、white (200,200,195)、yellow (210,200,10)、red (180,35,25)、blue (20,70,160)、green (45,120,70)。灰度面板路径用**实测相对亮度**校准（`GRAY_BLACK_Y=0.009`、`GRAY_WHITE_Y=0.65`、`GRAY_GAMMA=1.42`，注释写明是 reTerminal E1003 / ED103TC2 的实测值，"MEASURE + update for your panel"）——这是灰度面板，不是 Spectra 6 | primary（源码 + README） | 高（参数直接读到；perceived 值的测量方法未见说明） | 已读（README 前 3200 字符、palettes.js 前 3800 字符；processor.js 为 grep 行） |
| 6 | paperlesspaper/epdoptimize（README、`src/dither/data/default-palettes.json`、`diffusion-maps.ts`、`functions/find-closest-palette-color.ts`） | https://github.com/paperlesspaper/epdoptimize ；https://raw.githubusercontent.com/paperlesspaper/epdoptimize/HEAD/src/dither/data/default-palettes.json | TypeScript，Apache-2.0，243 stars，最近推送 2026-11-29。定位："A JavaScript library for reducing, tone-mapping, and dithering images for color e-paper displays"；核心做法 **"Dither against measured display colors, then export native device colors"**（每色有 `color` / `deviceColor`）。内置调色板：`aitjcize-spectra6`（与 `[5]` 的 perceived 相同）；`spectra6legacy`：black #191E21、white #e8e8e8、blue #2157ba（文件在此截断，其余三色未读到）。扩散核表：floydSteinberg(7,3,5,1)/16、falseFloydSteinberg、atkinson(6×1/8)、jarvis、stucki、burkes、sierra3、sierra2…（`[7]` 的文档称共 13 个核）。最近色匹配三种模式 `rgb` / `lab` / `chroma`：`chroma` 对饱和度 ≥0.12 的源像素加"色度罚分" `min(330, S×1300)` 与"色相罚分" `hueDist×3`。README 明言面板实测"**the new measurements have not been applied to the library's built-in palettes**" | primary（源码 + README） | 高 | 已读（README 前 3200 字符；palettes.json 前 3600 字符；其余两文件为前 2600 字符；`default-options.json` 返回为空） |
| 7 | epdoptimize 设计文档 `docs/gamut-error-diffusion.md`、`FABRIC_FILTER_README.md` | https://raw.githubusercontent.com/paperlesspaper/epdoptimize/HEAD/docs/gamut-error-diffusion.md | **Gamut-aware error diffusion**：用校准调色板时，纯黑 / 纯白的源色会落在调色板凸包之外，1.4.0 版"repeatedly propagates the unrepresentable component, producing colored speckles and damaged strokes"；新实现"projects each adjusted source RGB value onto the closest reachable **mixture** in the palette's RGB convex hull, then adds the accumulated error and selects an ink"。文档自承："The convex hull uses RGB code values … This is not a physical or linear-light model of ink coverage." 回归图（320×150 合成黑白图，Spectra 6 校准色板，Sierra-3，蛇形扫描，Lab 匹配）改动像素 1,462 → 0。Fabric 滤镜文档列出其调色阶段：exposure / contrast / saturation / highlights / shadows（同属 `toneMapping` 阶段）、clarity、dynamic range compression（low/high percentiles、preserve white）、level compression | primary（设计文档） | 高 | 已读（gamut 文档前 5200 字符；Fabric 文档前 1800 字符） |
| 8 | Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter（`readme.md`、主脚本 `ConvertTo6ColorsForEInkSpectra6.py` 关键行、`inspiration/convert-program1.py`、`convert-program2.py` 开头） | https://github.com/Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter ；https://raw.githubusercontent.com/Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter/HEAD/ConvertTo6ColorsForEInkSpectra6.py | Python，**无许可证**（`gh api` license 为空），40 stars。面向 Waveshare PhotoPainter（7.3" 800×480）。主脚本：`PALETTE_COLORS` 为纯色；第 25–27 行保留了被放弃的"实测感"调色板 `(240,224,80),(160,32,32),(80,128,184),(96,128,80)`，改为调整距离度量；距离 = `1.5×rgb_dist + 0.60×luma_dist`，`rgb_dist=(ΔR²·0.250+ΔG²·0.350+ΔB²·0.400)·0.75/255²`，`luma=(250R+350G+400B)/(255·1000)`（注释："blue and green prints darker, lower its luma value so the distance metric favors it over white"）。**CLI 默认：`--dither 1`（Atkinson）、`--brightness 1.1`、`--contrast 1.2`、`--saturation 1.2`**；后处理链 `ImageEnhance.Brightness → Contrast → Color → ImageFilter.EDGE_ENHANCE → ImageFilter.SMOOTH`；FS 比 Atkinson 快约 80 倍。Atkinson 为简化版（只向右 1/8、左下 1/8、下 1/4、右下 1/8，合计 5/8，单遍）。README："images appear oversaturated on computer displays, but this is to compensate for the e-ink display's characteristics"；作者建议人像用 Atkinson、艺术图用 FS。`inspiration/convert-program1.py`（来源标注为 Waveshare wiki PhotoPainter (B) 的 Picture Production）即 Waveshare 原版：Pillow `quantize(dither=FLOYDSTEINBERG, palette=…)`，调色板纯色 `(0,0,0, 255,255,255, 255,255,0, 255,0,0, 0,0,0, 0,0,255, 0,255,0)`（第 5 槽为黑），`resize()` 后居中贴白底，无色调映射 | primary（源码 + README） | 高 | 已读（README 全文；主脚本为 grep 行；两个 inspiration 脚本为开头） |
| 9 | quark-zju 的 Gist `epd-dither-resize-spectra6.py` | https://gist.github.com/quark-zju/e488eb206ba66925dc23692170ba49f9 ；raw: https://gist.githubusercontent.com/quark-zju/e488eb206ba66925dc23692170ba49f9/raw/ | 描述："Process image for spectra 6 color e-ink display (Waveshare ESP32-S3 PhotoPainter) use-cases"。头注释：**"Forked from waveshare's color tool: https://files.waveshare.com/wiki/common/ConverTo6c_bmp-7.3.zip … Adopted epdoptimize's real-world colors"**。`SPECTRA6_REAL_WORD_RGB`（原文拼写）= (25,30,33) / (232,232,232) / (239,222,68) / (178,19,24) / (33,87,186) / (18,95,32)（黑 / 白 / 黄 / 红 / 蓝 / 绿）；`SPECTRA6_DEVICE_RGB` 纯色；`DEVICE_INDEX_TO_RAW=[0,1,2,3,5,6]`（黑 0、白 1、黄 2、红 3、蓝 5、绿 6，**4 未用**）。量化：Pillow `quantize(dither=FLOYDSTEINBERG 或 NONE, palette=pal_image)`，在 sRGB 值上抖动，无色调映射 / gamma。缩放：`resize()` 默认滤波后居中贴白底（scale）或 `ImageOps.pad`（cut）；自动按长宽比旋转。输出：BMP（行序倒置）与 `.sp6` 裸数据（每字节 2 像素，高 nibble 在左）；13.3" 面板用 `--size=1200x1600 --rotate-180` | primary（源码） | 高 | 已读（前 7000 字符，末尾数行未读） |
| 10 | cleishm/epaper-image（README、LICENSE、`src/epi_dither.c` 关键行、`src/panels/el133uf1.c` 开头） | https://github.com/cleishm/epaper-image ；https://raw.githubusercontent.com/cleishm/epaper-image/HEAD/src/epi_dither.c | C11 流式库："You give it rows of RGB and get back rows of panel ink codes"。许可证：`gh api` 显示 NOASSERTION，**LICENSE 正文为 MIT（Copyright (c) 2026 Chris Leishman）**。README 原话："Each pixel gets the nearest ink in OKLab, and the difference is spread to its neighbours with serpentine Floyd–Steinberg, damped to limit grain"；整数运算、确定性；线性 RGB 工作值（`epi_dither.c:4`）；缩放 box / bilinear / bicubic / Lanczos3 定点实现；打包 4/2/1 bpp。`epi_panel_el133uf1` = "E Ink EL133UF1, Spectra 6, 13.3" 1200x1600 (for example the reTerminal E1004)"；`el133uf1.c` 由 `tools/panelgen` 生成，含 15×15×25 的 (a\*,b\*) "cast field" 校正表（Q8），README 说该面板"without it, mixed colours come out slightly yellow, most visibly blues, greens, skies and skin"，校正约增加 1/4 转换时间。`epi_intent_t` 控制色调 / 局部细节 / 鲜艳度，每面板有命名 presets（如 "Soft"）；"A panel's grey levels depend on how it is driven, so a different waveform, frame rate, voltage, LUT or driver needs its own calibration." 灰度阻尼系数 `.05·(1 − ss(L_ok, .90, .97))`（`epi_dither.c:239`） | primary（源码 + README） | 高 | 已读（README 前 3200 字符、LICENSE 前 700 字符、el133uf1.c 前 4200 字符只是校正表数值；epi_dither.c 为 grep 行） |
| 11 | cleishm/epaper-image 的 `tools/panelgen/panelgen/palette.py`（`SPECTRA6_PHOTO`） | https://raw.githubusercontent.com/cleishm/epaper-image/HEAD/tools/panelgen/panelgen/palette.py | **本步唯一读到"带测量方法说明"的 13.3" 面板六色数据**（相机测，不是色度计）。注释原话："Photo-measured spectra6 panel (reTerminal E1004, 13.3"). Provenance: iPhone 16 Pro ProRAW close-ups IMG_3544-3547 … 2026-10-28, registered to panel pixels and flat-fielded; each ink is the mean over solid single-ink pixels … converted with the DNG's own camera matrix, its CIELAB relative to the white ink kept and re-expressed against a white of (190, 200, 200). **A camera is not a colorimeter: the luminance ratios (Y / Y_white: black 0.084, yellow 0.877, red 0.138, blue 0.263, green 0.316) are more trustworthy than the chroma.** Black is NEUTRALISED … Black is surround-dependent on the panel (~0.06 of white beside white patches, ~0.11 in a dark ramp); 0.084 is the pooled mean." 六色（设备色 → 测得色）：black (0,0,0)→(59,62,62)；white (255,255,255)→(190,200,200)；yellow (255,255,0)→(203,189,66)；red (255,0,0)→(137,50,41)；blue (0,0,255)→(60,108,177)；green (0,255,0)→(87,125,107) | self-reported（开发者实测，方法公开） | 中（作者自述亮度比可信度高于色度） | 已读 |
| 12 | maet3608/reTerminal-E1004-ai-image（README、`lib/palette_dither/palette_dither.cpp`） | https://github.com/maet3608/reTerminal-E1004-ai-image ；https://raw.githubusercontent.com/maet3608/reTerminal-E1004-ai-image/HEAD/lib/palette_dither/palette_dither.cpp | C++ / PlatformIO，**无许可证**。13.3" 1200×1600 六色 Spectra 6（reTerminal E1004）；流水线 = OpenAI `gpt-image-1` 出图 → PNG 解码成 **RGB565** 帧缓冲（PSRAM）→ 按 `RESIZE_MODE`/`ORIENTATION` 适配 → **Floyd–Steinberg 抖动到六色** → 打包 4bpp → 全彩刷新约 40 s。源码：`SPECTRA6[6]` = (25,30,33) / (232,232,232) / (239,222,68) / (178,19,24) / (33,87,186) / (18,95,32)（与 `[9]` 相同）；最近色 = **sRGB 平方欧氏距离**；误差 float，FS 7/16、3/16、5/16、1/16，**从左到右不蛇形**，累加后钳到 0–255；`PALETTE_NIBBLE={0xF 黑, 0x0 白, 0xB 黄, 0x6 红, 0xD 蓝, 0x2 绿}`（E1004 / EL133UF1 的 4-bit 色码，与 `[9]` 的 0/1/2/3/5/6 **不同**）；每字节 2 像素，高 nibble 为偶数列 | primary（源码 + README） | 高 | 已读（README 前 3200 字符；cpp 前 4500 字符） |
| 13 | Pimoroni `inky`（元数据、`inky/inky_el133uf1.py`、`inky/inky_e673.py`、`examples/7color/advanced/dither.py`） | https://github.com/pimoroni/inky ；https://raw.githubusercontent.com/pimoroni/inky/HEAD/inky/inky_el133uf1.py ；https://raw.githubusercontent.com/pimoroni/inky/HEAD/examples/7color/advanced/dither.py | Python，MIT，865 stars，最近推送 2026-11-30。每个七色 / 六色驱动类带两套调色板（**命名与直觉相反**）：`DESATURATED_PALETTE` = 纯色 `[0,0,0],[255,255,255],[255,255,0],[255,0,0],[0,0,255],[0,255,0]`（第 7 项白）；`SATURATED_PALETTE` = 偏灰的"实际观感"色 `[0,0,0],[161,164,165],[208,190,71],[156,72,75],[61,59,94],[58,91,70],[255,255,255]`（黑 / 白 / 黄 / 红 / 蓝 / 绿；`inky_el133uf1.py` 与 7.3" 的 `inky_e673.py` **数值完全相同**）。索引 BLACK=0、WHITE=1、YELLOW=2、RED=3、BLUE=5、GREEN=6。`set_image(image, saturation=0.5)`：`_palette_blend` = `saturation×SATURATED + (1−saturation)×DESATURATED`，再 `image.convert("RGB").quantize(6, palette=…, dither=FLOYDSTEINBERG)`（sRGB 值上抖动；已对好调色板的 P 模式图则 `Dither.NONE`）。示例 `dither.py` 用 hitherdither：`bayer_dithering(…, thresholds=[64,64,64], order=8)`，Stucki / Yliluoma 因"VERY slow"被注释掉；提示"a higher saturation will generally result in a more saturated end image due to how colours are mixed"。**无色调映射 / gamma** | primary（源码） | 高 | 已读（关键行与示例前 2200 字符） |
| 14 | Pimoroni 论坛帖 "What rgb colors are you using for the colors on the Impression (Spectra 6)?"（2025-06-20 起） | https://forums.pimoroni.com/t/what-rgb-colors-are-you-using-for-the-colors-on-the-impression-spectra-6/27942 | mattdm（2025-06-20）**目测**（"Just eying things against a pretty-decently calibrated sRGB monitor"）给出 Impression（Spectra 6，7.3"）近似色：red `#a02020`、yellow `#f0e050`、green `#608050`、blue `#5080b8`，黑白按纯色；并说实际墨水比库里的纯色"really a lot more muted"，蓝、绿偏移最大。djazz（2025-06-23）贴出用 **oklab 定义**的抖动调色板（"I have included my experimental palette for it but I haven't tested them on real hardware"），主张抖动调色板与"屏幕匹配色"分开、用超出 sRGB 色域的颜色做误差扩散。bablokb（2025-06-21）有硬件色度计但"it won't work with e-inks"；其 CircuitPython-Inky 目前在 RGB 抖动。**帖内没有任何仪器实测值** | community（论坛） | 低–中（目测） | 已读（WebFetch） |
| 15 | E Ink 新闻稿 "E Ink Launches E Ink Spectra™ 6, a Revolutionary New Color ePaper for Paper Sign Replacement"（页面日期 2023-04-06） | https://www.eink.com/news/detail/E-Ink-Launches-E-Ink-Spectra-6-a-Revolutionary-New-Color-ePaper-for-Paper-Sign-Replacement | 原话："features an enhanced color spectrum and an advanced color imaging algorithm to provide full color to improve marketing and advertising performance."；"a typical contrast ratio of 30:1"；"will be optimized for up to 200 pixels per inch (PPI), depending on panel size"；"an operating range of 0-50 degrees Celsius"；E Ink Sparkle™ 局部闪烁。**未出现任何颜色数（4096、60,000 都没有）、dithering、反射率、刷新方式、图像处理工具 / SDK。** 页面里的 "60,000" 是 CO₂ 排放对比（"approximately 60,000 times more efficient in terms of kilograms of CO2 emission than using paper"），与颜色无关 | primary（厂商） | 高 | 已读（WebFetch） |
| 16 | paperlesspaper 面板测量文档 "Panels overview" | https://docs.paperlesspaper.de/panels/overview | 测了两块面板：OpenPaper 7（DKE DEPG0730RTE730F0HP，7"，800×480）与 OpenPaper L（DKE DEPG1330RTE133F5HP，13.3"，1600×1200）；相机 + Spyder Checkr 24 色卡、共享光源；**本页没有六色 Lab / RGB 数值**（在"Color Calibration"子页与各面板子页）。提到 "Spectra35"："a 35-entry camera-derived palette for OpenPaper L, with an Epdoptimize mapping"，注明 "custom firmware is required; standard Spectra6 uploads cannot render the recipe tokens, and more entries do not guarantee better photographs"；调优后人像 "facial-contrast" 增加 32%，代价是"two uniform skin-color samples showed more dither texture"；整帧驱动时间从 35.8 s 降到 14.9 s | self-reported（厂商文档） | 中 | 已读（WebFetch） |
| 17 | paperlesspaper 面板测量页 "DKE 7-inch"（DKE 7.3"，DEPG0730RTE730F0HP） | https://docs.paperlesspaper.de/panels/dke-7-inch | **六种墨水的相机测得 CIELAB**（每色在面板三个位置测量、白图校正后取平均）：White L\*65.5 a\*4.9 b\*−0.5（sRGB 168,156,160；位置间最大 ΔE00 1.71）；Black L\*22.9 a\*−0.1 b\*−6.2（49,55,64；14.51）；Red L\*27.4 a\*35.3 b\*20.4（118,37,36；2.08）；Yellow L\*69.5 a\*−11.7 b\*61.8（181,173,46；1.30）；Blue L\*32.4 a\*−1.5 b\*−39.1（0,80,138；1.00）；Green L\*41.8 a\*−17.5 b\*7.6（71,106,86；2.93）。另测 45 种两色混合（25/75、50/50、75/25，Bayer 图案），与面积模型平均差 4.23 ΔE00。方法与局限：相机 2160×3840 JPEG；第一轮"clipped dark channels"，第二轮饱和度从 128 降到 96；"cannot remove reflected glare"；黑色强烈依赖位置（14.51 ΔE00）；色卡交叉验证平均 6.31 ΔE00、最大 16.87 ΔE00——这是绝对精度的上界。**照片实验**：测得色板 + 蛇形 FS 的平均照片误差 3.33–3.58 ΔE00，"Ideal RGB"色板 5.42；最近色不抖动颗粒最低（0.83）但误差最高（10.41）；中等色调提升（S 曲线 g=1.25、chroma ×1.30）把明度对比误差从编辑器默认的 20.73 降到 5.37 ΔE00，强提升（g=1.50、×1.65）为 6.72；橙色区域在红 / 黄混合里加白像素使误差 4.69 → 2.07，代价颗粒增加约 54% | self-reported（厂商文档，方法与局限公开） | 中（相机法，绝对精度约 ±6 ΔE00） | 已读（WebFetch） |
| 18 | Waveshare Wiki "PhotoPainter (B)" 与 "ESP32-S3-PhotoPainter"（MediaWiki API wikitext） | https://www.waveshare.com/wiki/PhotoPainter_(B) ；https://www.waveshare.com/wiki/ESP32-S3-PhotoPainter | "E6 full-color e-Paper display, 800 × 480, Black/White/Green/Blue/Red/Yellow"；相框"only supports 24-bit BMP format images, and the resolution must be 480*800 or 800*480"；"Picture Production"一节只给一个工具 [ConverTo6c_bmp-7.3.zip "Six color dithering image conversion tool"]："converts images to appropriate resolutions and optimizes them using dithering algorithms, supports most formats of images, recognizes the orientation of images and automatically stretches and crops them"；ESP32-S3-PhotoPainter 页同样写"images need to be dithered"。**两页都没有 gamma、色调映射、调色板数值或色彩空间说明。** 简报给的 `7.3inch_e-Paper_(V5)` 为 404；改查 `7.3inch_e-Paper_HAT_(F)` 页，未匹配到抖动 / 调色板文字 | primary（厂商 wiki） | 高 | 已读（API wikitext，grep 相关行） |
| 19 | EPDiy（`src/epdiy.h`、`src/epd_highlevel.h`、`src/epd_display.h`、`src/displays.c` grep；文件树） | https://github.com/vroland/epdiy | C，LGPL-3.0，1984 stars，最近推送 2026-08-23。四个核心文件里 grep `spectra\|6-col\|six\|color` 只命中通用的 4-bit 颜色 nibble 注释（"Since most displays only support 16 colors, we're only using the upper 4 bits"），文件树（未截断）里没有任何路径含 spectra / color / colour。**没有找到 EPDiy 主仓库提供六色调色板映射或抖动代码的证据**（只查了路径名和 4 个文件，非穷尽） | primary（源码，否定性观察） | 中 | 已读（grep） |
| 20 | Soldered `Inkplate-Arduino-library`（元数据、`src/graphics/` 文件树、`Image.cpp` 与各 Image 解码器的 grep 行） | https://github.com/SolderedElectronics/Inkplate-Arduino-library | 简报给的 `Soldered-Software/Inkplate-Arduino` 返回 404；实际仓库是 **`SolderedElectronics/Inkplate-Arduino-library`**（LGPL-3.0，master，308 stars，最近推送 2026-11-30）。库内有**设备端误差扩散**：`src/graphics/Image/Image.cpp` 分配 `int16_t` 环形误差缓冲（PSRAM），默认 `setDitherKernel(FloydSteinberg)`，可选核数 `DITHER_KERNEL_COUNT`；`ImageDither.cpp` 为灰度路径（输出 3-bit 0–7）；彩色路径文件 `src/graphics/ImageColor/ImageDitherColor.cpp`、`ImageDitherColorKernels.h` **存在但本步未读**。`drawJpeg*/drawPng*/drawBitmap*` 都带 `bool dither` 参数。示例有 `Inkplate6COLOR/`、`Inkplate13SPECTRA_Dither_Kernels` 等 | primary（源码） | 高（对存在性与结构）；彩色抖动参数未读 | 部分（grep 行） |
| 21 | LCD-Mikroelektronik "E Ink Spectra 6" 技术介绍（页面日期 2025-08-22） | https://lcd-mikroelektronik.de/en/news/e-ink-spectra-6 | 二手技术文章："In combination, up to 60,000 colors can be generated"；"Spectra 6 utilizes four different color pigments (white, blue, red, yellow) that can represent six colors"（同文另一处又写 "millions of color combinations"，自相矛盾）；无 4096；全刷"between 10 and 30 seconds"取决于温度与面板尺寸；0–50 °C；对比度"up to 30:1"；"up to 200 ppi … 1600×1200 pixels on a 13.3″ display"；E Ink 向客户提供"suitable developer kits, libraries, and so-called waveform files"；**未提图像处理算法 / dithering，未点名任何图像处理工具** | secondary（经销商技术文章） | 中 | 已读（WebFetch） |
| 22 | FrameOS 博客 "eInk Spectra build guide"（Marius Andra，2025-06-30） | https://frameos.net/blog/eink-spectra-waveshare-pimoroni | 硬件搭建指南（Waveshare 13.3" / 7.3" 与 Pimoroni Inky Impression 7.3"，树莓派 Zero 2 W）。**没有任何图像准备内容**（无缩放 / 色调映射 / gamma / 抖动 / 调色板说明）。唯一相关的一句是作者评 7.3" 相框"could use a better set of colors, but it works!" | secondary（从业者博客） | —（与问题无关） | 已读（WebFetch） |

说明：第 4 条是本地文件，不是 URL，只作为 Q5 核实表的引用基线。

---

## 研究发现

### Q1 E Ink Spectra 6 的官方事实 —— 部分完成

以下全部是 **E Ink 对 Spectra 6 的官方说法**，适用于"同类面板推断"，不是 TodooCard 的设备事实。

1. **分辨率 / 对比度 / 温度（直接读到）。** 官方 Features：最高 200 PPI；典型对比度 30:1（取决于面板尺寸）；工作温度 0–50 °C `[1]`。获奖新闻稿写 "contrast ratio of up to 30:1" `[2]`；2023-04-06 上市新闻稿写法相同（"a typical contrast ratio of 30:1"、"up to 200 pixels per inch (PPI), depending on panel size"、"an operating range of 0-50 degrees Celsius"）`[15]`。
2. **反射率（未读到）。** 已读的 4 个官方页面都没有给出白态反射率或任何反射率数值 `[1][2][3][15]`；二手文章 `[21]` 也只有定性描述。
3. **颜色数（直接读到 + 未解决）。** 官方产品页没有写可显示的颜色数 `[1]`；2024-05-09 获奖新闻稿写的是 "a 60,000 color gamut" `[2]`。**"4096 色"这个说法在已读的 4 个官方页面里都没有出现** `[1][2][3][15]`，二手文章 `[21]` 也没有 4096。E Ink 是否在别处宣称过 4096 色，仍未解决。
   - 注意：2023-04-06 上市稿里也出现了 "60,000"，但那是 CO₂ 排放对比（"approximately 60,000 times more efficient … than using paper"），与颜色无关 `[15]`。*inference*：二手文章若引用"60,000"或"4096"，需核对它指的是哪一处。
4. **"通过图像处理显示更多颜色"的原话（直接读到）。** 4 个官方页面用了同一措辞 "an advanced color imaging algorithm"：产品页 "…algorithm to provide full color" `[1]`；上市稿 "…algorithm to provide full color to improve marketing and advertising performance" `[15]`；获奖稿 "…algorithm to improve marketing and advertising performance" `[2]`。三处都**没有解释**算法内容，也没有出现 "dithering" 一词 `[1][2][15]`。
   - *inference*：结合 `[3]`（九色版需要 SoC + E Ink TCON，且由客户使用自家 "proprietary dithering algorithm"）与 `[21]`（"four different color pigments (white, blue, red, yellow) that can represent six colors" … "up to 60,000 colors can be generated"），Spectra 6 的"全色"/"60,000 色"很可能是靠图像侧算法把六种基色在空间上混合得到的，而不是面板本身能独立呈现 60,000 种光学状态。官方页面没有明说这一点，属于推断。
5. **刷新方式（官方基本未读到）。** 官方只提到 E Ink Sparkle™"局部图像闪烁效果" `[1][15]` 和只在更新图像时耗电 `[2]`。二手文章 `[21]` 称全刷"between 10 and 30 seconds"（取决于温度与面板尺寸）、支持"selective partial refreshing"；开发者实测：reTerminal E1004 全彩刷新约 40 s `[12]`，paperlesspaper 的 13.3" 面板整帧驱动 35.8 s → 14.9 s `[16]`。这些都不是 E Ink 官方数字。
6. **是否向客户提供图像处理工具或公开的图像准备建议（未读到，不能下否定结论）。** 已读的 4 个官方页面都没有提到面向客户的图像处理工具、SDK 或公开的图像准备指南 `[1][2][3][15]`。`[3]` 显示九色版的抖动算法是客户（Aura）自有的。二手文章 `[21]` 说 E Ink 提供 "suitable developer kits, libraries, and so-called waveform files"，但没有点名任何图像处理工具。只能说"这些页面上没有"，不能说"E Ink 没有提供"。
7. **九色版（直接读到）。** 2026-11-10 E Ink 发布 Spectra 6 9-Color，在原有六色 "black, white, red, yellow, blue and green" 之上加入 orange、cyan、light green，先出 10 寸，Aura Ink 10" 为 200 PPI `[3]`。
   - *inference*：`[3]` 列出的原六色名称与 TodooCard 的六色名称一致，这让"同类面板"的推断更合理一些，但同名六色不等于同一面板，设备归属仍未证实。

**Q1 的证据质量备注（重要）：**
- 第一步时，搜索工具的一次结果摘要声称 E Ink 产品页（`[1]`）"就是描述 4096 色与图像处理 / 抖动的地方"。实际打开该页后**没有找到** 4096 字样，也没有 dithering 字样 `[1]`。以实际打开的页面为准。
- 另有一次搜索被限流（HTTP 429），工具只返回了一段没有任何链接的"背景知识"，其中若干说法与已读官方页面不一致。该段内容已全部弃用。
- 搜索摘要对九色新闻稿的年份说法不一（一处写 2025）；实际打开的页面日期是 2026-11-10 `[3]`，以页面为准。

### Q2 六种墨水的实测色度 —— 部分完成

**结论先说：没有读到任何用色度计 / 分光光度计测得的 Spectra 6 六色 CIELAB 值。** 公开可读的只有相机法与目测：

**A. 相机 + 标准色卡法（paperlesspaper，DKE 7.3" DEPG0730RTE730F0HP）`[17]`**

| 墨水 | 面板输入色 | 相机测得 sRGB | L\* | a\* | b\* | 三个位置间最大 ΔE00 |
|---|---|---|---|---|---|---|
| 白 | #FFFFFF | 168, 156, 160 | 65.5 | 4.9 | −0.5 | 1.71 |
| 黑 | #000000 | 49, 55, 64 | 22.9 | −0.1 | −6.2 | 14.51 |
| 红 | #FF0000 | 118, 37, 36 | 27.4 | 35.3 | 20.4 | 2.08 |
| 黄 | #FFFF00 | 181, 173, 46 | 69.5 | −11.7 | 61.8 | 1.30 |
| 蓝 | #0000FF | 0, 80, 138 | 32.4 | −1.5 | −39.1 | 1.00 |
| 绿 | #00FF00 | 71, 106, 86 | 41.8 | −17.5 | 7.6 | 2.93 |

- 作者自报的绝对精度上界：与参考色卡交叉验证平均 6.31 ΔE00、最大 16.87 ΔE00；黑色强烈依赖位置（ΔE00 14.51）；没有 13.3" 面板的数据 `[17]`。
- *inference（由 `[17]` 的 L\* 用 CIE 公式 Y/Yn=((L\*+16)/116)³ 换算，Lab 参照白是该测量的参考白，不是面板白）*：白 ≈ 0.35、黑 ≈ 0.038、红 ≈ 0.052、黄 ≈ 0.40、蓝 ≈ 0.073、绿 ≈ 0.124；以面板白为 1 归一化后：黑 ≈ 0.11、红 ≈ 0.15、黄 ≈ 1.16、蓝 ≈ 0.21、绿 ≈ 0.36。即**面板白大约只有参考白的 1/3，黄比面板白还亮，红、蓝、绿都在面板白的 0.15–0.36 之间**。这是相机法的推算值，只能看数量级。

**B. 相机法（iPhone ProRAW，cleishm，reTerminal E1004 13.3" EL133UF1）`[11]`**

- 作者直接给出相对白墨水的亮度比：**black 0.084、yellow 0.877、red 0.138、blue 0.263、green 0.316**，并声明"the luminance ratios … are more trustworthy than the chroma"；黑色还依赖周围（白块旁约 0.06，暗阶里约 0.11）`[11]`。
- 对应的 sRGB 估计值（以白 = (190,200,200) 重新表达）：black (59,62,62)、yellow (203,189,66)、red (137,50,41)、blue (60,108,177)、green (87,125,107) `[11]`。
- *inference*：与 A 的推算对照，黑 / 红 / 蓝 / 绿的数量级一致（0.08 vs 0.11、0.14 vs 0.15、0.26 vs 0.21、0.32 vs 0.36），**黄色分歧明显**（0.88 vs 1.16）。两块面板、两套相机校正不同，不能判定谁对；黄与白的相对亮度是本项目实测时值得单独核对的量。

**C. 社区"perceived"调色板（测量方法未公开）**

| 来源 | 黑 | 白 | 黄 | 红 | 蓝 | 绿 | 出处 |
|---|---|---|---|---|---|---|---|
| aitjcize perceived | 2,2,2 | 190,200,200 | 205,202,0 | 135,19,0 | 5,64,158 | 39,102,60 | `[5]`（被 `[6]` 以 `aitjcize-spectra6` 收录） |
| epdoptimize `spectra6legacy` / quark-zju / maet3608 | 25,30,33 | 232,232,232 | 239,222,68 | 178,19,24 | 33,87,186 | 18,95,32 | `[6][9][12]` |
| inky `SATURATED_PALETTE` | 0,0,0 | 161,164,165 | 208,190,71 | 156,72,75 | 61,59,94 | 58,91,70 | `[13]` |
| mattdm 目测 hex | 纯色 | 纯色 | #f0e050 | #a02020 | #5080b8 | #608050 | `[14]` |

- 这四套值彼此差异很大（例如白从 (161,164,165) 到 (232,232,232)，蓝从 (5,64,158) 到 (61,59,94)），且 `[6][9][12]` 三处是同一份来源不明的值互相复制（`[9]` 头注释明说来自 epdoptimize）——*inference*：不构成独立的多源验证。
- `[11]` 把白定为 (190,200,200) 与 `[5]` 的 perceived 白完全相同，而 `[11]` 说明这是"re-expressed against a white of (190, 200, 200)"的**假设基准**，不是测出来的绝对白。
- 论坛里有人明确指出硬件色度计"won't work with e-inks" `[14]`——*inference*：这可能是公开仪器实测值稀少的原因之一。

**D. 学术 / 规格书来源**：Q3/Q2 的搜索被限流（见 Coverage Status），没有打开任何论文或规格书页面，**不能声称文献里有没有**。

### Q3 学术研究 —— 受阻（blocked）

- 英文搜索 1 次（"Spectra 6" six-color electrophoretic display color reproduction dithering image quality paper）：返回的全部是产品 / 营销页（E Ink 产品页 `[1]`、`[21]`、Kokonna Art、PR Newswire、Hackster、Electromaker），**没有任何论文页**；其中只有 `[21]` 被打开采用。
- 中文搜索 1 次（六色电子纸 多色电泳显示 色彩复现 抖动 图像质量评价 论文）：被限流（HTTP 429 / code 1302），无链接，弃用。
- 因此 **本问题没有任何一篇论文被打开，也没有任何论文可引用**。按完整性戒律，不凭记忆列论文。待办见 Coverage Status。

### Q4 厂商与开发板的图像处理流程与示例代码 —— 部分完成

1. **Waveshare（PhotoPainter (B)、ESP32-S3-PhotoPainter）`[8][9][18]`**
   - 官方要求：24-bit BMP、800×480 / 480×800，图片**必须预先抖动**（"images need to be dithered"）`[18]`。
   - 官方工具 ConverTo6c_bmp-7.3.zip（"Six color dithering image conversion tool"）：其 Python 版即 `inspiration/convert-program1.py`——Pillow `quantize(dither=FLOYDSTEINBERG, palette=纯色)`，sRGB 值上抖动，`resize()` 后居中贴白底，**无色调映射、无 gamma、无实测色板** `[8]`；`[9]` 头注释证实它 fork 自同一 zip。
   - wiki 上没有任何关于 gamma、对比度、颜色空间的建议 `[18]`。
2. **Pimoroni Inky Impression（`inky` 库）`[13]`**
   - 流程：`_palette_blend(saturation)` 混合纯色与偏灰两套色板 → `quantize(6, palette, dither=FLOYDSTEINBERG)`；sRGB 值上抖动；无色调映射。`saturation=0.5` 为默认，`1.0` 用偏灰色板，`0.0` 用纯色（命名与直觉相反）。
   - 官方示例另给 hitherdither 的 Bayer 8×8 有序抖动（thresholds 64）`[13]`。
   - 面板驱动类 `inky_el133uf1.py`（13.3" Spectra 6）与 `inky_e673.py`（7.3"）共用同一套偏灰色板 `[13]`。
3. **Soldered Inkplate（`Inkplate-Arduino-library`）`[20]`**：固件在 `drawImage` 路径里**在设备端做误差扩散**，默认 Floyd–Steinberg、可选核；彩色专用核文件存在但未读，调色板与色彩空间**未核实**。简报给的仓库名 404，实际为 `SolderedElectronics/Inkplate-Arduino-library`。
4. **EPDiy `[19]`**：没有找到六色调色板映射 / 抖动代码（否定性观察，非穷尽）。
5. **Seeed reTerminal E1004**：官方 wiki 没有打开（猜的两个 URL 均 404；搜索额度已用于被限流的查询）。拿到的是两个社区实现的源码：maet3608 `[12]`（sRGB 最近色 + FS，调色板同 epdoptimize legacy）和 cleishm 的 EL133UF1 校准 `[10][11]`（见 Q5）。
6. **GoodDisplay**：没有打开任何页面。
7. **厂商级实现（paperlesspaper，Spectra 6 相框厂商）`[6][7][16][17]`**：用相机 + 色卡测得的色板做抖动、导出设备色；有 gamut-aware 误差扩散；文档给出了色调提升的定量实验（见 Q6）。

### Q5 精读已有文档点名的电子纸仓库 —— 完成

逐项核实结论见"已有文档描述核实表"。补充几点跨仓库的发现：

- **三套"perceived / real-world"调色板互相复制**（见 Q2-C）：aitjcize perceived 被 epdoptimize 收录 `[5][6]`；epdoptimize `spectra6legacy` 至少黑 / 白 / 蓝三项与 quark-zju、maet3608 完全一致，且 gist 明说来自 epdoptimize `[6][9][12]`。
- **"抖动用偏灰色板、送设备用纯色"是社区的共同做法**：aitjcize（theoretical / perceived 成对）`[5]`、epdoptimize（color / deviceColor）`[6]`、inky（两套色板混合后抖动、设备端按索引编码）`[13]`、cleishm（测得墨水色渲染、输出墨水码）`[10]`；只有 Waveshare 原版 `[8]` 与 Toon-nooT `[8]`、maet3608 `[12]`（maet3608 用的其实也是偏灰色板）在纯色 / 偏灰色板上各走一端。
- **色码不通用**：quark-zju 的 4-bit 码 0/1/2/3/5/6 `[9]`（与 inky 的索引 0/1/2/3/5/6 一致 `[13]`）与 maet3608 的 0xF/0x0/0xB/0x6/0xD/0x2 `[12]` 分属不同面板 / 固件约定；TodooCard 的 4-bit 色码必须以自己的协议为准，不能照搬。
- **色彩空间各不相同**：sRGB 距离 `[9][12][13]`、CIELAB ΔE76 `[5][6]`、OKLab `[10]`、RGB + 色度 / 色相罚分 `[6]`、自定义 luma 权重 `[8]`。除 `[17]` 提到其实验设置用 "Lab matching" 外，没有任何一个来源给出色彩空间选择的对照数据。

### Q6 色调映射与 gamma 补偿的依据 —— 部分完成

| 依据 | 内容 | 等级 | 出处 |
|---|---|---|---|
| 面板亮度比（13.3"，相机法） | 黑 0.084、红 0.138、黄 0.877、蓝 0.263、绿 0.316（相对白墨水） | 开发者实测（相机），作者称亮度比比色度可信 | `[11]` |
| 六色 CIELAB（7.3"，相机 + 色卡） | 白 L\*65.5、黑 22.9、红 27.4、黄 69.5、蓝 32.4、绿 41.8 | 厂商实测（相机法，±6 ΔE00） | `[17]` |
| S 曲线 + chroma 提升（7.3"，照片误差实测） | 中等提升（g=1.25、chroma ×1.30）把明度对比误差 20.73 → 5.37 ΔE00；强提升（g=1.50、×1.65）6.72 ΔE00 | 厂商定量实验（相机法） | `[17]` |
| 测得色板 + 蛇形 FS | 照片误差 3.33–3.58 ΔE00 vs 纯色板 5.42；最近色不抖动颗粒 0.83 但误差 10.41 | 厂商定量实验 | `[17]` |
| 乘法拉伸 | brightness 1.1 / contrast 1.2 / saturation 1.2 + EDGE_ENHANCE + SMOOTH；"appear oversaturated on computer displays, but this is to compensate for the e-ink display" | 用户经验 | `[8]` |
| S 曲线 / 动态范围压缩 | S 曲线（strength / shadow / highlight 可调）；CDR 把 L\* 压进 perceived 黑白之间 | 社区库，perceived 值来源未说明 | `[5]` |
| 分阶段调色 | exposure / contrast / saturation / highlights / shadows、clarity、动态范围压缩（百分位）、level compression | 社区库设计 | `[7]` |
| 色偏校正 | EL133UF1 混合色"come out slightly yellow"，用 15×15×25 的 (a\*,b\*) 校正场；"a different waveform, frame rate, voltage, LUT or driver needs its own calibration" | 开发者实测（相机） | `[10]` |
| 灰度面板的 gamma 校准 | 实测 Y 黑 0.009 / 白 0.65、gamma 1.42（ED103TC2，**不是 Spectra 6**） | 开发者实测 | `[5]` |
| 厂商建议 | Waveshare 与 E Ink 的已读页面都**没有**任何色调映射 / gamma 建议 | — | `[18][1][15]` |

- **"把 sRGB 图像直接映射到电子纸会偏灰 / 偏暗"这一说法本身**：读到的直接表述是 `[8]`（"oversaturated on computer displays … to compensate"）、`[14]`（墨水"really a lot more muted"）、`[22]`（"could use a better set of colors"）和 `[17]` 的定量结果（纯色板 + 编辑器默认色调 → 照片误差 5.42 / 明度对比误差 20.73 ΔE00）。
- *inference*：`[11][17]` 的亮度比说明 sRGB 里亮度在 0.15–0.36 一大片（暗红、深蓝、中绿）只能靠彩色墨水与黑 / 白的空间混色来表现，中间灰只能靠黑白混色；这是"发灰 / 偏脏"的物理来源，也解释了为什么所有社区方案都要在抖动前把对比度和饱和度往上推。
- **没有找到**：E Ink 官方的推荐曲线、任何 gamma 数值的厂商依据、仪器测得的反射率—驱动关系。

### Q7 对本项目的启示（全部为 inference）

1. **抖动色板与设备色码分开。** 这是所有成熟实现的共同结构 `[5][6][10][13]`，且 `[17]` 的实测显示测得色板 + 蛇形 FS 比纯色板误差低约 40%（3.33–3.58 vs 5.42 ΔE00）。TodooCard 需要自己的"perceived 六色"——第一步可用相机法（`[11][17]` 都证明可行），优先保证**亮度比**正确，色度其次 `[11]`。
2. **色调提升值得做，但要适度。** 唯一的定量依据是 `[17]`：S 曲线 g≈1.25 + chroma ×1.3 明显降低明度对比误差，更强的提升反而让颜色偏离源图。Toon-nooT 的 1.1 / 1.2 / 1.2 `[8]` 与之数量级相符，可作 Swift 实现的初始默认值，但这是社区经验，不是厂商建议。
3. **默认用误差扩散而不是最近色。** 最近色颗粒最少但照片误差最高 `[17]`；FS 是 Waveshare `[8]`、inky `[13]`、maet3608 `[12]`、cleishm `[10]`、epdoptimize `[6]` 的共同默认；蛇形扫描 `[7][10][17]` 与阻尼（限制颗粒）`[10]` 是两个低成本改进。
4. **处理纯黑 / 纯白源时的"色斑点"问题。** `[7]` 记录了校准色板下硬边黑 / 白图产生彩色斑点的缺陷，解法是先把源色投影到色板凸包内可达的混合色再扩散。TodooCard 若要显示图标 / 文字，应考虑同样的保护。
5. **色相空间选择缺乏证据。** OKLab `[10]`、Lab `[5][6]`、sRGB `[9][12][13]`、带色相罚分的 RGB `[6][8]` 都有人在用，没有对照数据；djazz 的"超色域色板 + oklab"方案作者自认未上真机 `[14]`。
6. **色偏与位置依赖需要针对 TodooCard 自测。** `[10]` 的校正场与 `[17]` 的"黑色位置间差 14.51 ΔE00"都说明同一面板不同区域 / 不同驱动的颜色不同；任何他人的色板都只是起点。
7. **不要把"4096 色"写成规格。** 已读的 E Ink 官方页面只有 "60,000 color gamut" `[2]`，且从未解释 "advanced color imaging algorithm" `[1][2][15]`。
8. **调色 / 对比度调整应放在缩放之后、量化之前**（`[8][12][13]` 的顺序），并且误差扩散在 sRGB 编码值上进行是社区通行做法；是否应在线性光空间扩散（`[5]` 的注释与 `[10]` 的实现暗示有区别）本步没有找到对照证据。

---

## 六色映射实现对照表

| 项目 / 产品 | 调色板 RGB 值（黑 / 白 / 黄 / 红 / 蓝 / 绿） | 色彩空间（最近色度量） | 抖动方法 | 是否色调映射 | 许可证 | 出处编号 |
|---|---|---|---|---|---|---|
| Waveshare 官方工具 ConverTo6c_bmp（PhotoPainter、ESP32-S3-PhotoPainter） | 抖动色板 = 纯色 (0,0,0)/(255,255,255)/(255,255,0)/(255,0,0)/(0,0,255)/(0,255,0) | sRGB（Pillow `quantize`） | Pillow Floyd–Steinberg（可选 NONE） | 否（仅缩放居中） | 未读到（zip 内含源码，许可未查） | `[8][9][18]` |
| quark-zju gist `epd-dither-resize-spectra6.py` | 抖动色板 = (25,30,33)/(232,232,232)/(239,222,68)/(178,19,24)/(33,87,186)/(18,95,32)；设备色 = 纯色；色码 0/1/2/3/5/6 | sRGB | Pillow Floyd–Steinberg | 否 | 未读到（gist） | `[9]` |
| Toon-nooT `ConvertTo6ColorsForEInkSpectra6.py` | 纯色（实测感色板被放弃） | 自定义：`1.5×rgb_dist + 0.60×luma_dist`，权重 R 0.25 / G 0.35 / B 0.40 | 简化 Atkinson（默认）或 FS | 乘法 brightness 1.1 / contrast 1.2 / saturation 1.2 + EDGE_ENHANCE + SMOOTH（无 gamma / S 曲线） | 无许可证 | `[8]` |
| aitjcize/epaper-image-convert | 抖动用 perceived (2,2,2)/(190,200,200)/(205,202,0)/(135,19,0)/(5,64,158)/(39,102,60)；输出用纯色 | sRGB 或 CIELAB ΔE76 | FS / Stucki / Burkes / Sierra | S 曲线（strength / shadow / highlight）或对比度；动态范围压缩到 perceived 黑白 L\* 之间 | MIT | `[5]` |
| paperlesspaper/epdoptimize | `color`（抖动）/ `deviceColor`（输出）成对；内置 `aitjcize-spectra6`、`spectra6legacy`；支持自定义测得色板 | `rgb` / `lab` / `chroma`（色度 + 色相罚分） | 13 个误差扩散核（含 FS / Atkinson / Sierra / Stucki…）、有序、随机、蓝噪声、仅量化；gamut-aware 投影；蛇形 | exposure / contrast / saturation / highlights / shadows、clarity、动态范围压缩、level compression | Apache-2.0 | `[6][7][16][17]` |
| cleishm/epaper-image（EL133UF1 = reTerminal E1004 13.3"） | 按面板实测墨水色渲染（`SPECTRA6_PHOTO`：黑 (59,62,62)、白 (190,200,200)、黄 (203,189,66)、红 (137,50,41)、蓝 (60,108,177)、绿 (87,125,107)） | OKLab（线性 RGB 工作值，整数实现） | 蛇形 FS，带阻尼 | `epi_intent_t`（色调 / 局部细节 / 鲜艳度）+ presets；(a\*,b\*) 色偏校正场 | MIT（LICENSE 正文；gh 显示 NOASSERTION） | `[10][11]` |
| maet3608/reTerminal-E1004-ai-image | (25,30,33)/(232,232,232)/(239,222,68)/(178,19,24)/(33,87,186)/(18,95,32)；色码 0xF/0x0/0xB/0x6/0xD/0x2 | sRGB 平方欧氏距离 | FS 7/16、3/16、5/16、1/16，左→右不蛇形 | 否（RGB565 帧缓冲直接量化） | 无许可证 | `[12]` |
| Pimoroni `inky`（Inky Impression 7.3" / 13.3"） | 两套色板按 `saturation` 混合：纯色 ↔ (0,0,0)/(161,164,165)/(208,190,71)/(156,72,75)/(61,59,94)/(58,91,70)；索引 0/1/2/3/5/6 | sRGB（Pillow `quantize`）；示例用 hitherdither Bayer 8×8 | Pillow FS（默认）或 Bayer | 否 | MIT | `[13]` |
| Soldered Inkplate 6 COLOR / 13 SPECTRA（固件 drawImage） | **未读到** | **未读到** | 设备端误差扩散，默认 FloydSteinberg，核可选（彩色核文件未读） | 未见 | LGPL-3.0 | `[20]` |
| EPDiy | 无六色映射代码证据 | — | — | — | LGPL-3.0 | `[19]` |
| FrameOS | 无公开图像准备说明 | — | — | — | — | `[22]` |

---

## 已有文档描述核实表

"文档描述"一列是已有文档的原文 `[4]`。

| 仓库 | 文档描述（原文，`[4]`） | 核实结论 | 证据 |
|---|---|---|---|
| aitjcize/epaper-image-convert | 标签：Python · 库 + CLI · 适配度高。"电子纸图像转换的'全家桶'：S 曲线色调映射（补偿电子纸低反射率下的对比度）+ 抖动 + 调色板优化。其 tone-mapping 步骤正是 TodooCard 目前缺失的①阶段——照片发灰问题时最先值得抄的一块。" | **大体属实，两处需改**：① 语言是 **JavaScript（Node.js，npm 包）**，不是 Python；② README 没有调色板"优化"，只有调色板**预设与自定义**（theoretical / perceived 成对）。"S 曲线色调映射 + 抖动"属实；"补偿低反射率下的对比度"对应的实现是 Dynamic Range Compression（按 perceived 黑白 L\* 压缩）与 S 曲线（`--scurve-strength/-shadow/-highlight`），但 perceived 值来源未说明。默认 tone mode 是 `contrast`，S 曲线需显式开启 | `[5]` |
| paperlesspaper/epdoptimize | 标签：JavaScript · 库 + 交互工具 · 适配度高。"面向彩色电子纸的 reduce → tone-map → dither 全流程 JS 库，带交互式调参工具，适合快速可视化对比各参数在六色面板上的观感。" | **属实**。README 原话 "A JavaScript library for reducing, tone-mapping, and dithering images for color e-paper displays"，有在线交互工具；补充：核心是"按测得色板抖动、按设备色导出"，并有 gamut-aware 误差扩散；Apache-2.0 | `[6][7]` |
| Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter | 标签：Script · 同为 Spectra 6 色板。"Waveshare PhotoPainter（Spectra 6，六色）的图片转换脚本——调色板与本项目完全同族，其饱和度/亮度映射经验值可直接对照。" | **部分属实**：确为 PhotoPainter 转换脚本，六色名称相同；"经验值"具体是 brightness 1.1 / contrast 1.2 / saturation 1.2 + 自定义 RGB/luma 距离权重（+ EDGE_ENHANCE、SMOOTH）。但**调色板用的是显示器纯色**（作者试过实测感色板后放弃），不是面板实测色；"完全同族"依赖 TodooCard 面板归属这一未证实推断；**仓库无许可证**，代码不能直接复用 | `[8]` |
| quark-zju 的 Spectra6 gist（`e488eb206ba66925dc23692170ba49f9`） | 标签：Python · 轻量参考。"`epd-dither-resize-spectra6.py`：缩放 + 抖动一步到位的短脚本，适合快速对照参数。" | **属实**。文件名正确；补充：fork 自 Waveshare 官方工具，抖动色板用 epdoptimize 的偏灰值、设备色纯色、色码 0/1/2/3/5/6，Pillow FS，无色调映射，默认 800×480 | `[9]` |
| cleishm/epaper-image | 标签：C11 · 库 · 底层视角。"把 RGB 行数据转成面板墨水码的 C 库——与本项目 payload 编码层（4bit 色码 + 方向校准）同层，可对照验证编码正确性。" | **属实但不完整**：README 首句即 "rows of RGB → rows of panel ink codes"；但它远不止编码层——还含 OKLab 量化、带阻尼的蛇形 FS、定点 Lanczos3 缩放、基于实测墨水色的渲染与 (a\*,b\*) 色偏校正场、4/2/1 bpp 打包；MIT。对本项目而言它更像"完整流水线参考"，不只是编码层 | `[10][11]` |
| maet3608/reTerminal-E1004-ai-image | 标签：示例项目 · 场景参考。"Spectra 6 上展示 AI 生成图的完整示例，含降色流程。" | **属实**。补充：降色 = sRGB 最近色 + FS，调色板与 epdoptimize legacy 相同，色码 0xF/0x0/0xB/0x6/0xD/0x2，RGB565 帧缓冲，无许可证 | `[12]` |

---

## 编号来源列表

1. E Ink Holding Inc. — "E Ink Spectra™ 6"（官方产品页）— https://www.eink.com/brand/detail/Spectra6 （已读，2026-11-30）
2. E Ink — "E Ink Spectra 6 Wins Display of the Year During 2024 Display Week"（新闻稿，2024-05-09）— https://www.eink.com/news/detail/E-Ink-Spectra-6-Wins-Display-of-the-Year-During-2024-Display-Week （已读，2026-11-30）
3. E Ink — "E Ink Unveils Spectra™ 6 9-Color for Smoother, More Vibrant Images"（新闻稿，2026-11-10）— https://www.eink.com/news/detail/E-Ink-Unveils-Spectra-6-9Color-for-Smoother-More-Vibrant-Images （已读，2026-11-30）
4. 本仓库 — `docs/image-discretization-algorithms.html` — /Users/shiye/work/github/another-todoo/docs/image-discretization-algorithms.html （本地已读；待核实的二手描述基线）
5. aitjcize — epaper-image-convert（README、src/palettes.js、src/processor.js）— https://github.com/aitjcize/epaper-image-convert （已读，2026-12-01）
6. paperlesspaper — epdoptimize（README、src/dither/data/default-palettes.json、diffusion-maps.ts、functions/find-closest-palette-color.ts）— https://github.com/paperlesspaper/epdoptimize （已读，2026-12-01）
7. paperlesspaper — epdoptimize `docs/gamut-error-diffusion.md`、`FABRIC_FILTER_README.md` — https://github.com/paperlesspaper/epdoptimize/blob/main/docs/gamut-error-diffusion.md （已读，2026-12-01）
8. Toon-nooT — PhotoPainter-E-Ink-Spectra-6-image-converter（readme.md、ConvertTo6ColorsForEInkSpectra6.py、inspiration/）— https://github.com/Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter （已读，2026-12-01）
9. quark-zju — Gist `epd-dither-resize-spectra6.py` — https://gist.github.com/quark-zju/e488eb206ba66925dc23692170ba49f9 （已读，2026-12-01）
10. cleishm — epaper-image（README、LICENSE、src/epi_dither.c、src/panels/el133uf1.c）— https://github.com/cleishm/epaper-image （已读，2026-12-01）
11. cleishm — epaper-image `tools/panelgen/panelgen/palette.py`（SPECTRA6_PHOTO）— https://github.com/cleishm/epaper-image/blob/main/tools/panelgen/panelgen/palette.py （已读，2026-12-01）
12. maet3608 — reTerminal-E1004-ai-image（README、lib/palette_dither/palette_dither.cpp）— https://github.com/maet3608/reTerminal-E1004-ai-image （已读，2026-12-01）
13. Pimoroni — inky（inky/inky_el133uf1.py、inky/inky_e673.py、examples/7color/advanced/dither.py）— https://github.com/pimoroni/inky （已读，2026-12-01）
14. Pimoroni Forum — "What rgb colors are you using for the colors on the Impression (Spectra 6)?"（2025-06）— https://forums.pimoroni.com/t/what-rgb-colors-are-you-using-for-the-colors-on-the-impression-spectra-6/27942 （已读，2026-12-01）
15. E Ink — "E Ink Launches E Ink Spectra™ 6, a Revolutionary New Color ePaper for Paper Sign Replacement"（新闻稿，2023-04-06）— https://www.eink.com/news/detail/E-Ink-Launches-E-Ink-Spectra-6-a-Revolutionary-New-Color-ePaper-for-Paper-Sign-Replacement （已读，2026-12-01）
16. paperlesspaper — Panels overview — https://docs.paperlesspaper.de/panels/overview （已读，2026-12-01）
17. paperlesspaper — DKE 7-inch panel measurements — https://docs.paperlesspaper.de/panels/dke-7-inch （已读，2026-12-01）
18. Waveshare Wiki — PhotoPainter (B)；ESP32-S3-PhotoPainter — https://www.waveshare.com/wiki/PhotoPainter_(B) ；https://www.waveshare.com/wiki/ESP32-S3-PhotoPainter （已读，2026-12-01）
19. vroland — epdiy — https://github.com/vroland/epdiy （仅元数据与 grep，2026-12-01）
20. Soldered Electronics — Inkplate-Arduino-library — https://github.com/SolderedElectronics/Inkplate-Arduino-library （元数据与 grep 行，2026-12-01）
21. LCD-Mikroelektronik — "E Ink Spectra 6"（2025-08-22）— https://lcd-mikroelektronik.de/en/news/e-ink-spectra-6 （已读，2026-12-01）
22. FrameOS — "eInk Spectra build guide"（Marius Andra，2025-06-30）— https://frameos.net/blog/eink-spectra-waveshare-pimoroni （已读，2026-12-01；无相关内容）

---

## Coverage Status

| 问题 | 状态 | 已做 | 未做 / 待办 |
|---|---|---|---|
| Q1 E Ink Spectra 6 官方事实 | **partial** | 读官方页面 4 个 `[1][2][3][15]`：PPI、对比度、温度、"advanced color imaging algorithm" 原话、"60,000 color gamut" 原话、九色版；二手技术文章 `[21]` | "4096 色"出处仍未找到（4 个官方页面都没有）；白态反射率、官方刷新方式 / 时长没有公开数字；E Ink 模块列表页未打开 |
| Q2 六种墨水实测色度 | **partial** | 相机 + 色卡测得的六色 CIELAB（7.3" 面板）`[17]`；相机法亮度比（13.3" 面板）`[11]`；社区色板汇总 `[5][6][9][12][13][14]` | 没有仪器（色度计 / 分光光度计）实测值；epdoptimize 的 "Color Calibration" 方法子页与 13.3" 面板子页未打开；学术 / 规格书搜索被限流 |
| Q3 学术论文 | **blocked** | 英文搜索 1 次（只返回产品页）；中文搜索 1 次（限流，无链接） | 全部：需在搜索恢复后用 SID / JSID / IEEE / CNKI 关键词重做；本文件没有任何可引用的论文 |
| Q4 厂商与开发板流程 / 示例代码 | **partial** | Waveshare `[8][9][18]`、Pimoroni inky `[13]`、Inkplate 结构 `[20]`、EPDiy 否定观察 `[19]`、Seeed E1004 的两个社区实现 `[10][11][12]`、paperlesspaper 厂商实现 `[6][7][16][17]` | Inkplate 彩色抖动核与调色板源码（`ImageDitherColor.cpp`）未读；Seeed 官方 wiki、GoodDisplay 未打开 |
| Q5 精读 6 个电子纸仓库 | **done** | 6 个全部读了 README 与核心源码 / 关键行（`[5][6][8][9][10][11][12]`），核实表已填 | Toon-nooT 主脚本只读了 grep 行（默认值与距离公式已核实） |
| Q6 色调映射与 gamma 补偿依据 | **partial** | 亮度比 `[11]`、Lab `[17]`、S 曲线 / chroma 定量实验 `[17]`、各库的调色阶段 `[5][7][8]`、色偏校正 `[10]`；确认厂商无建议 `[18]` | E Ink 官方曲线不存在于已读页面；反射率—驱动关系数据没有；相关搜索被限流 |
| Q7 对本项目的启示 | **done（inference）** | 8 条，全部标注 inference 并给出出处 | 待 TodooCard 自测色板后更新 |

**直接核实过的：** `[1][2][3][15]` 四个 E Ink 官方页面；`[5]–[13]`、`[19][20]` 的 README 与源码关键行；`[14][16][17][21][22]` 五个网页；本地文档 `[4]`。

**仍不确定的：** E Ink 是否在任何官方材料里宣称过 4096 色；Spectra 6 的白态反射率与官方刷新参数；TodooCard 面板是否确为 Spectra 6；六色墨水的仪器实测色度；不同色彩空间（sRGB / Lab / OKLab）在六色量化上的优劣。

**未能完成的原因：** 搜索工具限流（4 次 WebSearch 中 3 次 HTTP 429 / code 1302，返回无链接文本，已弃用）；本步 25 次调用预算用尽。

---

## 附录：未打开的线索（均不构成证据）

说明：以下 URL 只出现在搜索结果、其他页面的链接里，或是本步打开失败 / 无相关内容的页面。**标题取自来源，内容一概未核实，不得引用。**

**打开失败或无相关内容：**
- Waveshare Wiki `7.3inch_e-Paper_(V5)` — 404（简报给的线索；`7.3inch_e-Paper_HAT_(F)` 页可打开但无抖动 / 调色板文字）
- Seeed Wiki `reTerminal_E1004/`、`reTerminal_E1004_Display_Image/` — 404（我猜的路径，正确 URL 未知）
- `Soldered-Software/Inkplate-Arduino` — GitHub 404（实际仓库见 `[20]`）
- docs.pimoroni.com/inky/ — curl 连接失败（000）
- FrameOS 指南 `[22]` — 打开了但没有图像准备内容
- epdoptimize `src/dither/data/default-options.json` — raw 返回为空

**Q1 / Q6 相关（二手）：**
- E Ink 获奖稿 Businesswire 版 — https://www.businesswire.com/news/home/20240509651715/en/
- 九色新闻稿 PR Newswire 版 — https://www.prnewswire.com/news-releases/e-ink-unveils-spectra-6-9-color-for-smoother-more-vibrant-images-302934980.html
- E Ink 模块列表页 — https://www.eink.com/product/epaper?search[]=9&search[]=16
- E Ink Shop Kits 下载页 — https://shopkits.eink.com/en/download/0225020514ra945541/
- Kokonna Art — "What is Spectra 6" — https://kokonna.art/blogs/news/what-is-spectra-6-e-ink-digital-art-frames
- Globe and Mail — E Ink Ripple / 第二代波形架构新闻稿 — https://www.theglobeandmail.com/investing/markets/stocks/markets-news/GlobeNewswire/31629558/e-ink-introduces-e-ink-ripple-and-second-generation-waveform-architecture-for-e-ink-spectra-displays
- Good e-Reader — https://goodereader.com/blog/e-paper/what-are-e-ink-kaleido-3-gallery-3-and-spectra-6
- InkPoster — https://inkposter.com/blogs/hub/e-ink-spectra-6
- IDS Display — https://www.idsdisplay.com/spectra-6
- Hackster — Inky Frame 7.3 发布报道 — https://www.hackster.io/news/pimoroni-launches-the-inky-frame-7-3-a-sizable-desktop-epaper-display-based-on-e-ink-s-spectra-6-186c23ee7620
- Electromaker — Inky Impression 实用指南 — https://www.electromaker.io/blog/article/pimoroni-inky-impression-a-practical-guide-to-color-e-ink-displays-for-raspberry-pi
- makerguides — reTerminal E1004 AI 生成图教程（maet3608 README 链接）— https://www.makerguides.com/reterminal-e1004-epaper-display-with-ai-generated-art/
- PDF，全文未读：Seeed 13.3" Spectra 6 面板规格书 — https://files.seeedstudio.com/Bazaar/product_pdf/100088646.pdf
- PDF，全文未读：Alcom e-paper 概览 — https://alcom.nl/uploads/e-paper.pdf

**Q2 / Q4 相关（可继续读的源码与文档）：**
- paperlesspaper "Color Calibration" 子页与 DKE 13.3-inch 面板子页（从 `[16]` 链接，URL 未记录）— 含六色 Lab 与方法说明
- paperlesspaper 博客 — https://paperlesspaper.de/en/blog/dither-eink-tool-open-source
- Inkplate 彩色抖动源码 — `src/graphics/ImageColor/ImageDitherColor.cpp`、`ImageDitherColorKernels.h`；示例 `examples/Inkplate6COLOR/`、`Inkplate13SPECTRA_Dither_Kernels`
- inky 示例 — `examples/7color/colour-palette.py`、`examples/spectra6/comics/comic.py`
- bablokb CircuitPython-Inky（论坛帖 `[14]` 提到）— 无 URL
- djazz 的 oklab 抖动色板（论坛帖 `[14]` 内图片）— 无 URL
- Pimoroni 论坛帖 `[14]` 提到的 PR #221 — 无 URL

**社区 / 用户经验（第一步搜索结果里的）：**
- Reddit r/eink — https://www.reddit.com/r/eink/comments/1kxmrxz/spectra_6_photo_frame_may_be_help
- Reddit r/eink — https://www.reddit.com/r/eink/comments/1gqvc3o/waveshare_new_spectra_6_73_epaper_image_problem
- Reddit r/eink — https://www.reddit.com/r/eink/comments/1xv86bv/e_ink_unveils_spectra_6_9color_for_smoother_more
- OpenELab Wiki — https://wiki.openelab.io/aiot/waveshare/7.3-inch-7-color-e-paper
- Waveshare Wiki — https://www.waveshare.com/wiki/PhotoPainter ；https://www.waveshare.com/wiki/7.3inch_e-Paper_HAT_(F)_Manual
- Waveshare 官方工具 zip（含源码，未下载）— https://files.waveshare.com/wiki/common/ConverTo6c_bmp-7.3.zip
- YouTube — https://www.youtube.com/watch?v=SosKgoxSxEc ；https://www.youtube.com/watch?v=Kc_lxVL6aMw
- PDF，全文未读：PhotoPainter 说明 — https://m.media-amazon.com/images/I/A1soSlsWpcL.pdf

**完全没有搜过的：** GoodDisplay；Q3 的 SID / JSID / IEEE / CNKI 查询；中文社区（52pojie / 看雪）的六色电子纸帖；ESPHome `spectra6` 组件的 GitHub issues。
