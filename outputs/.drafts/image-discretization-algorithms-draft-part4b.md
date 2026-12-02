## 9. 社区经验与闭源工具线索

> 本节的来源分三类：**Adobe 官方文档**（官方一手）、**作者博客与开源源码**（一手）、**Hacker News 评论**（个人经验，低置信度）。每个结论后面标了类别。有三个方向完全受阻（见 9.6 节），其中也包括用户最初点名的"破解论坛"方向——**本次没有从任何逆向或破解论坛读到可引用的内容**。

### 9.1 Adobe Photoshop 的官方说明

这是本节可信度最高的证据：Adobe 帮助中心的两页文档 [C-12][C-16]。

**索引颜色模式。** 最多 256 色，转换时建立颜色查找表；"If a color in the original image does not appear in the table, the program chooses the closest one or uses dithering to simulate the color using available colors." [C-12] 调色板选项与官方定义 [C-16]：

| 选项 | 官方描述（原文） |
| --- | --- |
| Exact | "only if the image uses 256 or fewer colors"，"there is no dithering" |
| Local (Perceptual) | "giving priority to colors for which the human eye has greater sensitivity" |
| Local (Selective) | "similar to the Perceptual color table, but favoring broad areas of color and the preservation of web colors"，"usually produces images with the greatest color integrity" |
| Local (Adaptive) | "sampling the colors from the spectrum appearing most commonly in the image"，可先框选区域加权 |
| 其他 | System (Mac OS / Windows)、Web（216 色）、Uniform（RGB 立方体均匀采样）、Master 各变体、Custom、Previous |

**抖动选项** [C-16]：

| 选项 | 官方描述（原文） |
| --- | --- |
| None | "uses the color closest to the missing color"，"creating a posterized effect" |
| Diffusion | "error-diffusion method that produces a less-structured dither than the Pattern option"；支持 **Preserve Exact Colors**，"useful for preserving fine lines and text" |
| Pattern | "halftone-like square pattern" |
| Noise | "reduce seam patterns along the edges of image slices" |

抖动量按百分比可调，"A higher amount dithers more colors but may increase file size" [C-16]。

**位图模式。** 五种转换方法：50% Threshold（以 128 为界）；Pattern Dither（"organizing the gray levels into geometric configurations of black and white dots"）；**Diffusion Dither**（"an error-diffusion process, starting at the pixel in the upper-left corner… This error is transferred to surrounding pixels and diffused throughout the image, resulting in a grainy, film-like texture"）；Halftone Screen（频率 1.000–999.999 lpi，角度 −180° 至 +180°，网点形状可选）；Custom Pattern [C-16]。

**官方描述的深度。** 只到"误差扩散"这个概念：说明了误差从左上角像素出发、传给周围像素并扩散，以及各选项的定性差别；**没有给出任何核系数、核尺寸、扫描顺序或色彩空间** [C-§2.2]。马赛克、像素化、彩色半调三个滤镜的说明在另一页，本次未读。

`inference`：对 TodooCard 有两点可借鉴。"Preserve Exact Colors"就是 Adobe 版的"文字与细线不抖动"，与第 13 节的 P4 是同一个思路；"抖动量百分比"对应 `didder` 的 `--strength` [G-C2]，是一个成本很低、值得提供的滑杆。

### 9.2 Atkinson 抖动的来历与传播

**多源一致的部分（中等置信度）：**

- 它是 Floyd–Steinberg 式误差扩散的变体，六个邻居各 1/8，只传播 3/4 的误差 [C-1][C-2][C-3][C-5]。邻居布局已逐字核对：(x+1, y)、(x+2, y)、(x−1, y+1)、(x, y+1)、(x+1, y+1)、(x, y+2) [C-3]，与 TodooCard 的实现一致 [L-2]。Surma 的原话："the Atkinson diffusion matrix contains six ones, but is normalized using 1/8, meaning it doesn't diffuse the entire error to neighboring pixels, increasing the perceived contrast of the image." [C-3]
- 设计者是 Apple 的 Bill Atkinson，用于早期 Macintosh 的 1 位黑白显示 [C-1][C-2][C-3][C-5]。
- 视觉特点：图案更局部化、对比度更高，代价是近白与近黑区域的细节受损 [C-1][C-2][C-4][C-5]。

**没有一手出处的部分（`未验证`）：**

- **年份。** 只有一篇无署名的厂商博客给出 "1983–84"，没有出处 [C-5]。HN 讨论里有人根据它"Macintosh 发布时就在用"推断它早于 Stevenson–Arce（1985），也有人指出 Ulichney 1993 年的书只列了四种误差扩散算法、没有它 [C-8]。
- **首发软件。** 两篇二手文章提到 MacPaint 与 HyperCard [C-4][C-5]；而亲历者 Andy Hertzfeld 的 MacPaint 开发史文章里**没有出现** dithering、halftone 或 gray 相关的句子 [C-6]（缺席证据，不能据此证明或否定）。
- 维基百科条目自己带"所引为自发布来源"的维护横幅，它仅有的两条引用就是上面两篇个人博客 [C-1]。

**传播情况（Hacker News 的热度数据）**：beyondloom 的技术文章 236 分 / 104 评论（2024-06-20）；在线工具帖 "Convert photos to Atkinson dithering" 438 分 / 54 评论（2025-06-07）；sheep.horse 的文章 88 分 / 32 评论（2022-12-19）[C-7]。有评论者称它 "produces the nicest images on really crisp monitors like the original Mac"，并建议 "Would be great for eink/epaper devices"——这是建议，不是实测 [C-8]。

**与电子纸有关的从业者评论（低置信度）：** 电子墨水屏上不做抖动的图像会 "posterized to the point of near illegibility" [C-9]；低 DPI 标签打印里"抖动加像素对齐"每天在用 [C-9]。另一个实现层面的提醒：遍历顺序会影响抖动图案的对齐（HyperDither 作者对一篇 Processing 实现的批评，作者承认）[C-4]。

`inference`：只扩散 3/4 误差意味着 25% 的量化误差被丢弃，图案更干净但不再保持平均色调。在六色电子纸上，可以试验"部分扩散"用于想要大块纯色的图，全量扩散用于照片。这需要在屏上验证。

### 9.3 开源滤镜库里的像素化实现

- **GPUImage 的 Pixellate 滤镜**（一手源码）[C-10]：参数 `fractionalWidthOfPixel`（块宽占图像宽度的比例，默认 0.05，下限钳制为 1 个纹素）与 `aspectRatio`（旋转或尺寸变化时重算，保证块是视觉上的方块）。着色器的核心是 `samplePos = textureCoordinate - mod(textureCoordinate, sampleDivisor) + 0.5 * sampleDivisor`：把采样点截断到所在块、再移到块中心，每块取一个点，输出平色方块，没有插值。`inference`：它与 Apple 的 `CIPixellate` 属于同一类——取样放大式的像素化，不是抗混叠降采样。
- **`giventofly/pixelit`**：用浏览器默认重采样缩小，再关闭平滑最近邻放大，然后逐像素换成最近的调色板色；没有抖动 [G-C4]。

### 9.4 从业者社区的经验

- **Hacker News 上关于"照片转像素画"没有大讨论**（最高只有 8 分）。热度最高的是 2016 年的 "Responsive Pixel Art"（1622 分 / 122 评论），但正文页是 JavaScript 渲染的交互演示，没有提取到正文；只有评论可用 [C-§2.1][C-17]。评论里的一条线索：像素画社区对"自动缩放替代手工像素"非常警惕——有人起初担心 "this completely ruins pixel art by changing the pixels which are hand placed by the artists"，看过后确认是 "hand tooled… not just compression" 才认可 [C-17]。`inference`：对"像素画观感"这个目标，纯算法降采样容易被认为破坏像素画的手工感；这与第 6 节把空间离散列为"可选、按需"的判断一致。
- **Lospec**：文章列表页打开成功，但只有站务公告；教程库页面没能在预算内打开 [C-§2.1]。
- **没有读到的**：r/PixelArt、Pixelation 论坛、知乎、B站、V2EX、少数派、CSDN、掘金（见 9.6 节）。

### 9.5 电子纸用户社区的调校经验

- **Peter Me，"Building an epaper laptop: Dithering"**（作者博客，一手）[C-13]：所选面板的黑白模式可以高速驱动、灰阶模式更慢——"For maximum speed we're stuck with only using black and white, and even if we wanted to implement a full-fidelity mode we would be stuck with only 16 levels of greyscale. And this is where dithering comes in."。文中有一节 "The trouble with error-diffusion"，但本次只提取到节标题，正文没有读到。
- **Ask HN，"Will there ever be a E Ink Photo Frame?"**（2021-11-29，16 条评论，低置信度）[C-14]：有人用 Inkplate 自己写代码做相框；有人用 Pimoroni 的七色 Inky Impression 自制；有人从电子纸原理说明彩色为什么难做；Waveshare 的黑白相框体验一般。
- **Pimoroni 论坛**上关于 Spectra 6 该用哪组 RGB 值的讨论，见第 7 节的社区色板 [E-14]。

### 9.6 受阻的方向

| 方向 | 状态 | 原因 |
| --- | --- | --- |
| 国产 App（美图秀秀、醒图、抖音等）的像素风效果算法 | **没有任何已核实线索** | 分配给它的 4 次 `WebSearch` 全部返回 429 限流且没有链接；知乎、B站、CSDN、V2EX、少数派、掘金都没有访问 [C-§2.5] |
| 逆向 / 破解论坛（吾爱破解、看雪） | **没有任何已核实线索** | 同上，未能访问 [C-§2.5][C-§4.2] |
| AI 像素画工具的管线 | **受阻** | `astropulse/pixelart` 的 README 返回 404（真实仓名是 `Astropulse/pixeldetector`，见第 10 节）；Retro Diffusion 的页面没有取回；PixelLab、Stable Diffusion 的像素画扩展没有开始 [C-§2.6] |
| 像素画着色的色相偏移 | **没有读到可引用的来源** | 搜索被限流；Lospec 文章页、slynyrd 博客都没能提取到正文。**"暗部偏冷、亮部偏暖"这一说法不进入本文的任何结论** [C-§2.7] |
| Shadertoy、Unity / Unreal 的像素化后期、MobileRead、Reddit | 未访问 | 预算用尽；Reddit 的 JSON 接口返回 403 [C-§4.2] |

这些方向在搜索工具恢复后值得补做，尤其是色相偏移：如果它在像素画社区确有共识，对"用黑、蓝、红、绿、黄、白六色排明暗色阶"会有直接启发。但在读到可引用的来源之前，本文不对它下任何判断。
