## 8. 专利与开源许可证

> **本节只整理事实与风险提示，不构成法律意见。** 没有对任何权利要求做侵权比对，也不对"能否使用"下结论。所有字段都是 Google Patents 或 Justia 页面显示的内容，经抓取工具转述，可能有转述误差。

### 8.1 覆盖情况

专利是本次调研覆盖最弱的一块。Google Patents 的页面在抓取中段起被反爬拦截（直接访问返回 "Sorry…" 页、`WebFetch` 返回 503、批量接口返回非 JSON），只有 4 件的页面被打开，其中只有 1 件读到权利要求 [N-§8.1]。其余候选只拿到批量查询接口返回的书目字段，标为"接口命中，页面未打开"。"像素画生成"方向的针对性查询全部被拦截，没有任何已核实的条目。**未发现不等于不存在。**

### 8.2 已打开页面的专利

| 公开号 | 标题 | 受让人 | 优先权日 | 页面显示的状态 | 页面显示的届满日 | 读到的内容 | 相关性 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| US10353266B2 | Color sets for low resolution dithering in reflective color displays | E Ink Corp | 2014-09-26（页面标注为推定） | Active | 2036-03-31 | 摘要：在每像素只能渲染有限颜色的反射式显示器上渲染图像，颜色由波形查找表里的预定波形渲染。权利要求 1（经 Justia 转述）：一种电泳显示器，每像素可渲染 8–64 种颜色，其中两种颜色的 C\* 低于 5（权利要求 2：白与黑），六种颜色 C\* 高于 10 并在六个色相扇区各占一种 | 高：颜色集合"黑、白加六个色相扇区各一色"，在构成上与六色电子纸相近；但读到的是**装置**权利要求 [N-1][N-2] |
| US10467984B2 | Method for rendering color images | E Ink Corp | 2017-03-06 | Active | 2038-03-12 | 说明书片段：在只有一组有限原色可用时对彩色图像做半色调，以减轻电泳显示器上的 "pixelated panel blooming"。发明内容概述（经 Justia 转述）：处理器把输入色值等效为修正输入，越界时投影到色域，与各原色比较后选误差最小的原色，再用修正输入替换调色板里的该原色（补偿 blooming 与串扰），然后计算误差并对下一个像素用"误差 + 修改后的调色板"重复 | 高：主题与"六色调色板上的抖动"最接近。**权利要求没有读到**，无法判断保护范围是否涉及 App 侧的图像处理软件 [N-3][N-6] |
| WO2022094384A1 | Enhanced push-pull (epp) waveforms for achieving primary color sets in multi-color electrophoretic displays | E Ink Corp | 2020-11-02 | Ceased（该 WO 自身） | 2023-05-02 | 四粒子电泳介质的驱动波形 | 低：属于面板驱动层面；其国家阶段成员的状态未知 [N-4] |
| US9811923B2 | Stochastic temporal dithering for color display devices | SnapTrack Inc | 2015-09-24 | Active，2036-01-13 届满 | 2036-01-13 | 说明书片段：N 种原色、"随机屏"与 K 个时间子帧的时空抖动 | 低：不是电子纸，也不是静态图像的调色板量化 [N-5] |

说明：

- 页面显示的届满日都比"优先权日 + 20 年"晚一到两年（US10353266B2：2036-03-31 对 2034-09-26；US10467984B2：2038-03-12 对 2037-03-06），原因未读到，可能与期限调整有关（`inference`）。
- 两件 E Ink 专利的页面都列出了一串延续或后续申请（US11402718B2、US11846861B2、US12181766B2、US11094288B2、US11527216B2、US12100369B2），内容与状态均未核实 [N-§1.6]。

### 8.3 接口命中、页面未打开的候选

以下各条的字段来自 Google Patents 批量查询接口的返回值，没有经过页面核对，**任何一条都不得视为已核实** [N-§8.2][N-§8.3]。

**电子纸多色图像处理（与本项目同题的三个高相关候选排在前面）：**

| 公开号 | 标题（接口返回） | 受让人 | 优先权日 | 备注 |
| --- | --- | --- | --- | --- |
| US10444592B2 | Methods and systems for transforming RGB image data to a reduced color set | E Ink Corporation | 2017-03-09 | "RGB → 缩减色彩集合"，与六色调色板映射同题 |
| US8456414B2 | Gamma adjustment with error diffusion for electrophoretic displays | Sipix Imaging, Inc. | 2008-08-01 | 电泳显示上的 gamma 调整加误差扩散；按 20 年估算约 2028 年届满 |
| US11705079B2 | Color image processing method and device, electronic ink screen, and storage medium | BOE Technology Group | 2020-12-07 | 非 E Ink 系厂商（京东方）的电子墨水屏彩色图像处理 |
| US20240061303A1、AU2022200251A1、US20230230553A1 | 与 US10353266B2 / US10467984B2 同标题 | E Ink Corporation | 2014-09-26 / 2017-03-06 / 2020-11-02 | 疑为上面两件的家族公开文本（`inference`） |
| US11250761B2 | Methods for driving electro-optic displays | E Ink Corporation | 2013-03-01 | 驱动方法层面 |
| US8665206B2 | Driving method to neutralize grey level shift for electrophoretic displays | Sipix Imaging, Inc. | 2010-08-10 | 驱动方法层面 |

**经典半色调专利（背景）：**

| 公开号 | 标题（接口返回） | 受让人 | 优先权日 | "优先权日 + 20 年"估算 |
| --- | --- | --- | --- | --- |
| US5535020A | Void and cluster apparatus and method for generating dither templates | Digital Equipment Corporation | 1992-10-15 | 约 2012-10-15 |
| EP0593304B1 | Generation of templates having homogeneously distributed binary elements | Digital Equipment Corporation | 1992-10-15 | 约 2012-10-15 |
| US5477305A | Method and apparatus for halftone rendering of a gray scale image using a blue noise mask | Research Corporation Technologies | 1990-12-04 | 约 2010-12-04 |
| US5313287A | Imposed weight matrix error diffusion halftoning of image data | Hewlett-Packard Company | 1993-04-30 | 约 2013-04-30 |

`inference`：这四件的优先权日都在 1990–1993 年，按 20 年估算都已届满，void-and-cluster 与蓝噪声掩膜作为经典方法应当可以自由使用；但页面没有打开，实际法律状态未核实。US5535020A 与 Ulichney 论文的对应关系是从"受让人 + 标题"匹配得出的。

**像素画生成：** 没有已核实的条目。唯一的候选 CN110189246B（"图像风格化生成方法、装置及电子设备"，北京字节跳动网络技术有限公司，优先权日 2019-05-15）是接口命中、页面未打开，而且从标题看是一般的图像风格化 [N-§8.4]。

### 8.4 Ostromoukhov 系数表与 Atkinson 抖动

- 一次搜索的结果（二次来源，链接页未直接打开）称：没有发现 Ostromoukhov 系数表存在专利或使用限制的证据；论文 PDF 公开在作者主页；也没有发现 Atkinson 抖动被申请专利的证据 [N-7]。这是"未找到证据"，不能替代核查结论。
- Yliluoma 在其页面上称自己的算法无专利（作者说法，未核对专利记录）[D-3]。

### 8.5 开源许可证

| 仓库 | 许可证 | 核实方式 | 对闭源 App（含 App Store 分发）的含义（`inference`，非法律意见） |
| --- | --- | --- | --- |
| `makew0rld/didder` | GPL-3.0 | GitHub license API [N-§8.5] | 强 copyleft。不要把代码并入闭源 App；可作为命令行对照工具单独使用 |
| `ImageOptim/libimagequant` | `COPYRIGHT` 原文："contains extensive changes and additions by Kornel Lesiński licensed under GPL v3 or later"，另附 pngquant 原始许可 | 读 `COPYRIGHT` 文件 [N-§8.5.1][G-C1] | 文件全文没有 "commercial" / "dual" 字样，已有文档"GPLv3 + 商业授权"里的后半句在许可文件里找不到依据（也可能在别处提供，本次未查）。它本来就是生成调色板的库，对本项目只需借鉴思路 |
| `makew0rld/dither` | MPL-2.0 | GitHub license API | 文件级 copyleft：修改过的文件需保持 MPL，可与闭源代码分离使用 |
| `robertkist/libdither` | README 称 MIT；`LICENSE` 为 BSD 式文本，附加 kdtree、uthash 的署名条件 | 读 README 与 `LICENSE` [G-C3] | 宽松，但引用代码要按 `LICENSE` 原文附带署名条件 |
| `giventofly/pixelit`、`dalpil/structure-aware-dithering`、`pbkx/dithr`、`tensorhead/dithering`、`aitjcize/epaper-image-convert`、`cleishm/epaper-image`、Pimoroni `inky`、`Astropulse/pixeldetector`、`dimtoneff/ComfyUI-PixelArt-Detector` | MIT | GitHub API / LICENSE 文件 | 宽松，保留版权声明即可 |
| `paperlesspaper/epdoptimize`、`IanManske/Okolors` | Apache-2.0 | GitHub API | 宽松，保留声明与 NOTICE（如有） |
| `mergian/dpid` | BSD-3-Clause | LICENSE.txt [P-2] | 宽松 |
| Soldered Inkplate 固件、EPDiy | LGPL-3.0 | 仓库元数据 [E-19][E-20] | 弱 copyleft，动态链接可用；把代码静态并入闭源 App 则受约束 |
| Pillow、ImageMagick | GitHub 未自动识别；Pillow 的 LICENSE 以 PIL 版权声明开头，ImageMagick 为自定义 "ImageMagick License"，条款未读到 | 读 LICENSE 头部 [N-§8.5.1] | 类型未判定，引用前读原文 |
| `virtualritz/dithereens`、`asztr/BlueNoise`、`Toon-nooT/PhotoPainter-…`、`maet3608/reTerminal-E1004-ai-image`、`mrreplicart/sd-webui-pixelart` | GitHub 未检测到许可证 | 仓库元数据 [G-F4][G-F15] | 没有许可证 = 默认保留所有权利。可以读、可以理解算法，**不能复制代码** |
| SD-πXL、MYOS、Gerstner 等的 PIA | 未核实 | — | 引用前先查 |

### 8.6 风险提示

1. **最需要补查的是 US10467984B2 的权利要求。** 它的主题与六色调色板上的误差扩散最接近，页面显示 Active 到 2038 年。从发明内容概述看，它的核心是"逐像素修改调色板以补偿面板的 blooming 与串扰"——这是面向显示驱动或面板校准的技术，与 TodooCard App 里"固定调色板 + 普通误差扩散"的做法不同（`inference`）；但在读到权利要求之前，不能排除它对更一般的"有限原色半色调"的覆盖。
2. **US10444592B2、US8456414B2、US11705079B2** 三件高相关候选的页面都没有打开，权利要求与法律状态未知。其中 US8456414B2 的优先权日是 2008 年，按 20 年估算可能仍在保护期内。
3. **经典算法大概率已无有效专利**（蓝噪声掩膜、void-and-cluster、HP 的加权矩阵误差扩散，优先权 1990–1993 年），但需要打开页面确认状态。Floyd–Steinberg、Atkinson、Ostromoukhov 的系数没有发现限制证据，同样是"未发现"。
4. **如果 App 计划商业化或上架，涉及"面向电子纸的调色板抖动"的功能在发布前建议请专利律师做一次自由实施检索**，入口是 Justia、Espacenet、FreePatentsOnline（Google Patents 对自动访问有限流）。
5. **许可证卫生**：不要复制 GPL-3.0 仓库（`didder`、libimagequant）的代码；没有许可证的仓库只读不抄；宽松许可证保留声明。只借鉴算法思路、自行实现，不受上述条款约束（`inference`，非法律意见）。
