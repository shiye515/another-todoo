# 研究笔记 T1：学术论文 · 色彩离散与幅度离散（抖动 / 半色调 / 色彩量化）

- **项目:** image-discretization-algorithms
- **角色:** researcher
- **建档日期:** 2026-11-30；本次写入时间: 2026-12-01
- **状态:** 第二步完成（部分）
- **实际进度:** 第一步只打开了 2 个维基百科页面。第二步（T1b，2026-12-01）新开 6 个有正文的页面（Yliluoma、Riemersma、Oklab、CIEDE2000 说明页、Ostromoukhov 主页、Wikipedia Octree），并用一次 `Bash` 批量读取 Crossref 元数据核实了 17 组书目；证据条目 3–24 为第二步新增。4 次 `WebSearch` 再次全部被限流（0 条链接）。Ostromoukhov 2001 的摘要页仍未读到（ACM DL 只返回站点外壳，作者站点连接超时）。问题 7（学习型半色调）仍为 `blocked`。
- **读取状态图例:** `已打开（提取转写）` / `PDF 全文未读（仅摘要 / 元数据）` / `存在但未读取` / `unfetched` / `未开始`
- **断言类型图例:** `直接读到`（指在所列二手页面上直接读到，不等于读过原始论文）/ `inference`（多源推断）/ `未核实` / `未开始`

> **给主代理的重要提示**
> 1. 本文件目前只有 **2 条证据**，远低于 researcher.md 要求的 5 条下限；这是如实记录，不是遗漏。
> 2. 两条证据都是维基百科，属于二手来源。**没有任何一篇原始论文被打开过。**
> 3. 页面内容是经 `WebFetch` 的提取模型转写回来的（含短引文），并非我逐字通读了原始 HTML；核矩阵的排版转写有明显错乱，见下文标注。
> 4. 文中不含任何凭记忆补写的内容。凡没读到的，一律写"未读到"或"未开始"。

---

## 工具调用记录（本次会话全部检索动作）

| # | 工具 | 目标 | 结果 |
|---|------|------|------|
| S1 | `WebSearch` | Floyd Steinberg 1976 "An adaptive algorithm for spatial greyscale" … | **失败**：被限流（HTTP 429），返回 0 条链接，只返回工具自述"来自记忆"的文本 |
| S2 | `WebSearch` | Ostromoukhov 2001 "A simple and efficient error diffusion algorithm" … | **失败**：被限流（error 1302），返回 0 条链接，只返回工具自述"来自记忆"的文本 |
| F1 | `WebFetch` | 维基百科 "Floyd–Steinberg dithering" | **成功** |
| F2 | `WebFetch` | 维基百科 "Error diffusion"（第 1 次） | **失败**："extraction model returned no text" |
| F3 | `mcp__web_reader__webReader` | 维基百科 "Error diffusion" | **失败**：MCP error -429（Rate limit reached） |
| F4 | `WebFetch` | 维基百科 "Error diffusion"（第 2 次） | **成功** |
| S3 | `WebSearch` | CAM16-UCS Li Luo 2017 … | **失败**：限流（HTTP 429 / 1302），0 条链接；工具自述"来自记忆"的文本全部弃用 |
| S4 | `WebSearch` | Ulichney void-and-cluster；Mitsa & Parker blue-noise mask | **失败**：限流，0 条链接；弃用 |
| S5 | `WebSearch` | error diffusion linear light vs gamma-encoded … | **失败**：限流，0 条链接；弃用 |
| S6 | `WebSearch` | halftone QR code readability error diffusion … | **失败**：限流，0 条链接；弃用 |
| F5 | `WebFetch` | ACM DL `10.1145/383259.383316`（简报给的 Ostromoukhov DOI） | 打开成功但内容不符（WordsEye），丢弃 |
| F6 | `WebFetch` | `https://www.iro.umontreal.ca/~ostrom/` | 成功；无 2001 论文条目，只给出 liris.cnrs.fr 的两个链接 |
| F7 | `WebFetch` | bisqwit.iki.fi Yliluoma 有序抖动 | **成功** |
| F8 | `WebFetch` | compuphase.com Riemersma dither | **成功** |
| F9 | `WebFetch` | ACM DL `10.1145/1618452.1618489`（简报给的 structure-aware DOI） | 打开成功但内容不符（Virtual spherical lights），丢弃 |
| F10 | `WebFetch` | liris.cnrs.fr 摘要页 | **失败**：Connect Timeout |
| F11 | `WebFetch` | bottosson.github.io Oklab | **成功** |
| F12 | `WebFetch` | hajim.rochester.edu CIEDE2000 说明页 | **成功** |
| F13 | `WebFetch` | ACM DL `10.1145/800250.807292`（简报给的 Heckbert DOI） | 只返回站点外壳，无文章内容 |
| B1 | `Bash`（curl） | liris.cnrs.fr 摘要页、列表页 | HTTP 000，连接失败 |
| B2 | `Bash` | Crossref API 19 个书目查询（各取前 2 条）；Semantic Scholar API 7 次；arXiv API 2 次 | Crossref **成功**；后两者无输出 |
| F14 | `WebFetch` | poynton.ca/GammaFAQ.html | 只返回重定向存根，无正文 |
| F15 | `WebFetch` | 维基百科 "Octree" | **成功** |
| F16 | `WebFetch` | ACM DL `10.1145/383259.383326`（Crossref 查到的正确 DOI） | 只返回站点外壳，无文章内容 |

**关于 S1 / S2 的处置:** 这两次搜索没有返回任何真实链接。工具在限流状态下自行生成的"记忆文本"**全部弃用，未进入本文件的任何断言**。其中关于 1976 年论文页码的说法与后来实际打开的页面 [1][2] 不一致，因此尤其不可采信；后续续作时请勿依赖那两次输出。

---

## 证据表

| # | 来源 | URL | 关键断言 | 类型 | 置信度 | 读取状态 / 打开结果 |
|---|------|-----|-----------|------|--------|---------------------|
| 1 | Wikipedia (en): *Floyd–Steinberg dithering* | https://en.wikipedia.org/wiki/Floyd%E2%80%93Steinberg_dithering | ① 给出 1976 年原始论文的书目；② 误差扩散核为 右 7/16、左下 3/16、下 5/16、右下 1/16；③ 核的取值"由反复试验得到"，目标是密度 0.5 的区域输出棋盘格；④ 定义了"蛇形扫描"（逐行交替水平方向）；⑤ 页面**未**讨论误差截断 / 图像边界处理；⑥ 页面**未**给出原始论文的 DOI 或 URL | 二手（百科） | 中 | 已打开（提取转写）。打开结果：**成功** |
| 2 | Wikipedia (en): *Error diffusion* | https://en.wikipedia.org/wiki/Error_diffusion | ① 列出 Floyd–Steinberg 核（7, 3, 5, 1，除以 16）及其书目；② 列出 Jarvis–Judice–Ninke 核及其书目；③ 列出 Ostromoukhov 可变系数误差扩散及其书目，并称其采用蛇形扫描；④ 称 Atkinson 抖动"只传播 3/4 的误差"，**未附核、未附出处**；⑤ "使用蛇形扫描以减少更多伪影"，引 Witten & Neal (1982)；⑥ 给出一个一维核，引 Metaxas (2003) 的并行半色调论文；⑦ 页面**未出现** Burkes、Sierra（任何变体）、Stucki 核；⑧ 页面**未**提及向量误差扩散；⑨ 页面**未**说明图像边界处的误差处理 | 二手（百科） | 中（书目信息）/ 低（核矩阵排版，见下） | 已打开（提取转写）。打开结果：**成功**（第 2 次 `WebFetch`；第 1 次无文本，`webReader` 被限流 429） |

| 3 | Joel Yliluoma: *Yliluoma's ordered dithering*（bisqwit.iki.fi） | https://bisqwit.iki.fi/story/howto/dither/jy/ | ① 面向任意调色板的位置（有序）抖动，作者 Joel Yliluoma，页面日期 2011-01-24、最后编辑 2024-06-16；② 阈值矩阵本身**不由调色板推导**，就是标准 Bayer 矩阵（典型 8×8，取值 0…63 缩放 1/64），随调色板变化的是"混合方案（mixing plan）"；③ 算法 1：对每一对调色板颜色与每个比例 0..63 计算混合色与输入的惩罚，取最小；复杂度 O(N²×M)（N 调色板大小、M 矩阵大小）；用 CCIR 601 亮度权重 299/587/114 直接求比例可快约 64 倍；三色抖动扩展为固定 2×2 图案（50%/25%/25%），复杂度 O(N³)；④ 算法 2：按倍增数量迭代加入使累计均值最接近输入的调色板颜色，构成大小等于矩阵大小的候选表，按亮度排序后由矩阵值索引；迭代次数下界 N×(log2(M)+1)、上界 N×M×log2(M)；⑤ 算法 3：先用最接近的单色填满所有槽位，再把条目对半拆成两种调色板颜色以降低惩罚，"It is slow, but very thorough."；⑥ 同页 "Improvement to Yliluoma's algorithm 1" 一节：预先计算 1…M 种调色板颜色的全部组合（带亮度差截断）、做 gamma 校正并按亮度排序，渲染时只查表（可用 kd-tree）；例：8×8 矩阵、最多 8 个分量、γ=2.2、CIEDE2000 时为 7258 种组合；⑦ 页面称 gamma 校正（γ≈2.2）必不可少，否则混合结果偏亮；CIE 比较并不总是优于简单的 RGBL 比较；需要"心理视觉模型"惩罚差异过大的颜色对；⑧ 代码按原样提供（"as-is, without warranty"）；页面称该算法无专利，并对比 Adobe 的 Knoll 图案抖动专利 US6606166（称 2019-11-16 到期） | 一手（算法作者本人的技术文章） | 高（算法定义）/ 中（性能与专利说法） | 已打开（提取转写）。打开结果：**成功** |
| 4 | Thiadmer Riemersma: *Riemersma Dither*（CompuPhase） | https://www.compuphase.com/riemer.htm | ① 作者 Thiadmer Riemersma，页面更新 2021-07-18；其入门版 "A Balanced Dither Algorithm" 刊于 C/C++ Users Journal 1998 年 12 月；② 本质是沿 Hilbert 曲线路径的一维误差扩散：量化误差只传给曲线上的下一个像素；Hilbert 曲线使先后访问的像素在空间上接近，误差留在原点附近；③ 维护最近量化误差列表（典型 16 项），权重按指数衰减，以避免单个累加器让误差级联到全图；参数：误差表长度（16 为所述最小值）、最旧与最新项的权重比（作者用 1:16，文中示例用 1:4）；④ 优点：可用于非均匀调色板；属"area process"，一个像素的改变只影响约 16 个邻居（利于动画增量帧）；作者称无明显图案与方向性强调；局限：输出比误差扩散粗糙；⑤ 提供 C 示例程序 riemer.c（在 Borland C++ for DOS 下测试）；文章文本为 CC BY-SA 3.0，代码未单独声明许可证 | 一手（算法作者本人的文章） | 高（定义）/ 中（效果声称） | 已打开（提取转写）。打开结果：**成功** |
| 5 | Björn Ottosson: *A perceptual color space for image processing*（Oklab） | https://bottosson.github.io/posts/oklab/ | ① 发布 2020-12-23（2025 年加引言，称已被 Photoshop、CSS Color 4/5、Unity、Godot 采用）；② 计算结构取自 IPT，用三组数据优化：CAM16 生成的等亮度对、CAM16 生成的等彩度对（Pointer 色域内随机色相/彩度）、IPT 所用的 Ebner–Fairchild 等色相数据；误差度量：把应当匹配的坐标互换后用 CIEDE2000 度量，报告 RMS 与 95 分位；③ 约束：+b 指向 CAM16 的黄色，D65 映射到 L=1、a=b=0，a/b 平面围绕 50% 灰缩放以匹配 CIEDE2000 比率；γ 固定为 1/3（优化值为 0.323），并加约束防止蓝色向内折叠、保持 sRGB 色域凸；④ 公式：XYZ→LMS（M1）→ 立方根 → LMS'→Lab（M2），矩阵常数见 5.1 节；线性 sRGB→LMS 合并矩阵于 2021-01-25 更新为高精度值；⑤ 色相 RMS 误差 0.49，与 IPT（0.48）、OSA-UCS 相当；白–蓝混合中 CIELAB/CIELUV/HSV 偏紫、CAM16 去饱和过快，Oklab 均匀；⑥ 页面自述局限：亮度/彩度真值来自 CAM16 而非实验，不能证明最符合人眼；假设 D65 与正常照明条件；⑦ 代码为公有领域（可选 MIT） | 一手（作者博文，附推导与代码） | 高（公式与作者自述） | 已打开（提取转写）。打开结果：**成功** |
| 6 | Gaurav Sharma: *The CIEDE2000 Color-Difference Formula*（实现说明页） | https://www.hajim.rochester.edu/ece/sites/gsharma/ciede2000/ | ① 页面由 Gaurav Sharma 维护；对应论文 Sharma, Wu, Dalal, *The CIEDE2000 color-difference formula: implementation notes, supplementary test data, and mathematical observations*，Color Research and Application, vol. 30, no. 1, pp. 21–30，2005 年 2 月；② 页面提供：论文 PDF（仅 PDF，无 HTML 版）、纯文本测试数据（每行给 L*a*b* 参考色、样本色与 CIEDE2000 值）、验证测试数据的 MATLAB 函数与测试程序、含测试数据的 Excel 实现、2004 年 Color Imaging Conference 关于公式不连续性的报告链接；③ 页面转述期刊摘要片段：文章澄清 "implementation issues, and pointing out a discontinuity in the CIEDE2000 color difference"；④ 页面本身**未**逐条列出 atan2 象限、零彩度分支、7° 偏移、SL/SC/SH、RT 旋转等细节（在 PDF 中，PDF 未读）；测试对数未在页面写明；⑤ 页面声明 "This is not an official CIE implementation."，数据与软件按原样提供 | 一手（作者维护页） | 高（页面所述）/ —（论文细节未读） | 已打开（提取转写）。打开结果：**成功**；论文为 PDF，**全文未读（仅页面 / 元数据）** |
| 7 | Victor Ostromoukhov 个人主页 | https://www.iro.umontreal.ca/~ostrom/ | ① 页面只有简历（MIPT 1980、EPFL 博士 1994、MIT 1999–2000、2000 年起在 Université de Montréal、2009 年起在 Lyon）与研究兴趣（含 halftoning、color science）；② 出版物页面链接到 https://liris.cnrs.fr/victor.ostromoukhov/publications/publications_abstracts.html 与 https://liris.cnrs.fr/victor.ostromoukhov/publications/publications_list.html ；③ 页面更新 2024-04-01；页面**不含** 2001 年论文的条目、摘要或链接 | 一手（作者主页） | 高（链接） | 已打开（提取转写）。打开结果：**成功**（但无目标论文条目） |

| 8 | Crossref 元数据: V. Ostromoukhov, *A simple and efficient error-diffusion algorithm* | https://doi.org/10.1145/383259.383326 | ① 书目: Proceedings of the 28th annual conference on Computer graphics and interactive techniques（SIGGRAPH 2001）, ACM, pp. 567–572, 2001；② 简报给的 DOI `10.1145/383259.383316` 是另一篇论文（见"线索处置"表）；③ 摘要、系数表、系数选取准则: **未读到** | 书目元数据（DOI 注册机构） | 高（书目） | Crossref 元数据已读（B2）；ACM DL 正确页面只返回站点外壳（F16）；**全文未读（仅元数据）** |
| 9 | Crossref 元数据: J. Chang, B. Alain, V. Ostromoukhov, *Structure-aware error diffusion* | https://doi.org/10.1145/1618452.1618508 | ① 会议版: ACM SIGGRAPH Asia 2009 papers, pp. 1–8, DOI 10.1145/1661412.1618508；② 期刊版: ACM Transactions on Graphics 28(5), pp. 1–8, 2009, DOI 10.1145/1618452.1618508；③ 简报给的 DOI（…1618489）是另一篇论文；④ 方法与结论: **未读到** | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 10 | Crossref 元数据: P. Heckbert, *Color image quantization for frame buffer display* | https://doi.org/10.1145/965145.801294 | ① ACM SIGGRAPH Computer Graphics 16(3):297–307, **1982**（简报写"1980"）；② 1998 年重刊于 *Seminal graphics*, pp. 335–345, DOI 10.1145/280811.281025；③ 简报给的 DOI `10.1145/800250.807292` 页面无内容，是否同一篇**未确认**；④ 算法细节: 未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；简报 DOI 的 ACM 页面只返回外壳（F13）；全文未读 |
| 11 | Crossref 元数据: R. Ulichney, *Void-and-cluster method for dither array generation* | https://doi.org/10.1117/12.152707 | ① SPIE Proceedings vol. 1913, pp. 332–343, 1993；② 同一检索还返回 Ulichney 1989, *Frequency Analysis of Ordered Dither*, SPIE Proc. 1079, p. 361, DOI 10.1117/12.952821；③ 内容: 未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 12 | Crossref 元数据: T. Mitsa, K. Parker, *Digital halftoning technique using a blue-noise mask* | https://doi.org/10.1364/josaa.9.001920 | ① 期刊版: Journal of the Optical Society of America A 9(11):1920, 1992；② 会议版: *Digital halftoning using a blue noise mask*, ICASSP 91, pp. 2809–2812, DOI 10.1109/icassp.1991.150986（Crossref 记 1991）；③ 内容: 未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 13 | Crossref 元数据: D. E. Knuth, *Digital halftones by dot diffusion* | https://doi.org/10.1145/35039.35040 | ACM Transactions on Graphics 6(4):245–273, 1987；内容未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 14 | Crossref 元数据: N. Damera-Venkata, B. L. Evans, *Design and analysis of vector color error diffusion halftoning systems* | https://doi.org/10.1109/83.951540 | IEEE Transactions on Image Processing 10(10):1552–1565, 2001；内容（向量 ED 定义、伪影分析）未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 15 | Crossref 元数据: C. Li, Z. Li, Z. Wang, Y. Xu, M. Luo, G. Cui, *Comprehensive color solutions: CAM16, CAT16, and CAM16-UCS* | https://doi.org/10.1002/col.22131 | Color Research & Application 42(6):703–718, 2017（作者列表被我截取前 6 位，可能还有后续作者）；内容未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 16 | Crossref 元数据: B. Kolpatzik, C. Bouman, *Optimized error diffusion for image display* | https://doi.org/10.1117/12.60027 | ① Journal of Electronic Imaging 1(03):277–292, 1992；② 同一检索还返回二人 1995 年 *Optimized universal color palette design for error diffusion*, JEI 4(02):131–143, DOI 10.1117/12.204685；③ 内容与结论: 未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 17 | Crossref 元数据: M. Gervautz, W. Purgathofer, *A Simple Method for Color Quantization: Octree Quantization* | https://doi.org/10.1016/b978-0-08-050753-8.50061-9 | ① Graphics Gems（Elsevier, 1990）, pp. 287–293；② 更早的版本: New Trends in Computer Graphics（Springer, 1988）, pp. 219–231, DOI 10.1007/978-3-642-83492-9_20；③ 内容: 未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 18 | Crossref 元数据: G. Sharma, W. Wu, E. N. Dalal, *The CIEDE2000 color-difference formula: Implementation notes, supplementary test data, and mathematical observations* | https://doi.org/10.1002/col.20070 | ① Color Research & Application 30(1):21–30（Crossref 记 2004 年上线，[6] 页面写 2005 年 2 月）；② 同一检索还返回 Sharma, Wu, Dalal, Celik 2004, *Mathematical Discontinuities in CIEDE2000 Color Difference Computations*, Color and Imaging Conference, pp. 334–339, DOI 10.2352/cic.2004.12.1.art00058 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；全文未读（仅 [6] 页面与元数据） |
| 19 | Crossref 元数据: H. Chu, C. Chang, R. Lee, N. Mitra, *Halftone QR codes* | https://doi.org/10.1145/2508363.2508408 | ACM Transactions on Graphics 32(6):1–8, 2013；可读性与抖动结论: 未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 20 | Crossref 元数据: P. Metaxas, *Parallel digital halftoning by error-diffusion*；Y. Zhang, *Line diffusion: a parallel error diffusion algorithm for digital halftoning* | https://doi.org/10.1145/778348.778355 | ① Metaxas 2003: Proceedings of the Paris C. Kanellakis memorial workshop, ACM, pp. 35–41；② Zhang 1996: The Visual Computer 12(1):40–46, DOI 10.1007/s003710050046；③ 方法与结论: 未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 21 | Crossref 元数据: Y. Fung, Y. Chan, *Green Noise Digital Halftoning With Multiscale Error Diffusion* | https://doi.org/10.1109/tip.2010.2044961 | ① IEEE Transactions on Image Processing 19(7):1808–1823, 2010；② 会议版 *Edge preserving multiscale error diffusion algorithm for green noise digital halftoning*, ICIP 2010, pp. 557–560, DOI 10.1109/icip.2010.5652786；③ 简报所列"Zhou & Fang 2003"在本次检索中未命中；④ 内容: 未读到 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 22 | Crossref 元数据: X. Wu, *Efficient statistical computations for optimal color quantization* | https://doi.org/10.1016/b978-0-08-050754-5.50035-9 | Graphics Gems II（Elsevier, 1991）, pp. 126–133；简报写的"1992 年期刊版"未在本次结果中出现 | 书目元数据 | 高（书目） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 23 | Crossref 元数据: *Modern Digital Halftoning*（CRC Press, 2018）的两章记录 | https://doi.org/10.1201/9781315219790-2 | ① *AM Halftoning*, pp. 21–38, DOI 10.1201/9781315219790-2；② *Lenticular Halftoning*, pp. 559–584, DOI 10.1201/9781315219790-15；③ 书级记录与作者（Lau、Arce）未在结果中出现，作者归属未核实 | 书目元数据 | 高（两章）/ 低（书与作者） | Crossref 元数据已读（B2）；页面未开；全文未读 |
| 24 | Wikipedia (en): *Octree*（"Color quantization" 一节） | https://en.wikipedia.org/wiki/Octree | ① 称该技术"invented by Gervautz and Purgathofer in 1988"，把颜色编码为"up to nine levels deep"的八叉树；② 顶层分支索引由各通道最高位决定，"4r + 2g + b"；③ 颜色过多时"seeking out a bottom-level node and averaging its bit data up into a leaf node, pruning part of the tree"；④ 优点："The algorithm is highly memory efficient because the tree's size can be limited"；⑤ 未给复杂度；示例把 532,818 种颜色减到 184 种；⑥ 该节引用的是 Bloomberg（leptonica.org, 2008），不是原始论文 | 二手（百科） | 中 | 已打开（提取转写）。打开结果：**成功** |

（证据条目数：**24**。第一步 1–2；第二步新增 3–24。其中 8–23 为 Crossref 元数据，只有书目，正文与摘要均未读。）


### 第二步线索处置（简报中给出的未验证线索的核实结果）

| 线索 | 打开结果 | 处置 |
|------|----------|------|
| ACM DL `https://dl.acm.org/doi/10.1145/383259.383316`（简报标为 Ostromoukhov 2001） | **成功打开，但内容不符**：该 DOI 对应 Coyne & Sproat, *WordsEye: an automatic text-to-scene conversion system*, SIGGRAPH '01, pp. 487–496 | **丢弃**，不作为 Ostromoukhov 论文的出处 |
| ACM DL `https://dl.acm.org/doi/10.1145/1618452.1618489`（简报标为 Structure-aware error diffusion 2009） | **成功打开，但内容不符**：该 DOI 对应 Hašan, Křivánek, Walter, Bala, *Virtual spherical lights for many-light rendering of glossy scenes*, ACM TOG 28(5), 2009 | **丢弃** |
| ACM DL `https://dl.acm.org/doi/10.1145/800250.807292`（简报标为 Heckbert 1980） | 打开后只返回站点外壳（导航、页脚、cookie 提示、下载提示），**没有文章内容** | 记为 `unfetched`；论文内容**未读到** |
| `https://liris.cnrs.fr/victor.ostromoukhov/publications/publications_abstracts.html`（作者主页指向的摘要页） | 第 1 次 `WebFetch`：Connect Timeout；本地 `curl` 重试摘要页与列表页均为 HTTP 000（连接失败） | 记为 `unfetched` |
| ACM DL `https://dl.acm.org/doi/10.1145/383259.383326`（Crossref 查到的 Ostromoukhov 正确 DOI） | 只返回站点外壳（F16） | 摘要未读；书目以 Crossref 记录为准 |
| `https://poynton.ca/GammaFAQ.html`（原拟用于"线性光 vs gamma"讨论） | 只返回重定向存根（指向 `/faq/gammafaq`），无正文（F14） | 记为 `unfetched` |
| Semantic Scholar 接口（7 次查询）与 arXiv 接口（2 次查询） | 无任何输出（B2） | 记为 `unfetched` |
| `https://doi.org/10.1145/800250.807292`（简报给的 Heckbert DOI） | ACM DL 页面无内容（F13）；Crossref 返回的 Heckbert 记录是 `10.1145/965145.801294`（1982） | 两者是否同一篇：**未确认**；证据表采用 Crossref 记录 [10] |
| Crossref 查询未命中：Bayer 1973、"Zhou & Fang 2003 绿噪声误差扩散"、"hysteresis error diffusion" | 返回的是无关文献 | **未找到**，不写入任何断言 |

---

## 研究发现

### 问题 1：误差扩散谱系 —— `needs follow-up`（仅核实少量条目）

**1.1 Floyd–Steinberg（1976）的出处与核**

- **书目（直接读到，[1]）:** 页面参考文献第 5 条写作 "Floyd, Robert W.; Steinberg, Louis (1976). 'An Adaptive Algorithm for Spatial Greyscale'. Proceedings of the Society for Information Display. 17 (2): 76."；同页"延伸阅读"写作 "R.W. Floyd, L. Steinberg, An adaptive algorithm for spatial grey scale. Proceedings of the Society of Information Display 17, 75–77 (1976)." [1]
- **书目（直接读到，[2]）:** 写作 "Floyd, Robert W.; Steinberg, Louis (1976). 'An Adaptive Algorithm for Spatial Grayscale'. Proceedings of the Society for Information Display. 17 (2): 75–77." [2]
- **不一致之处（直接读到）:** 同一个维基百科的两个页面对该文的标题拼写（"Greyscale" vs "Grayscale"）和页码（"76" / "75–77"）写法不完全相同 [1][2]。在打开原始论文或权威书目之前，页码与标题拼写应视为**未核实**。
- **原始论文的可验证 URL:** 页面 [1] 明确没有给出原始论文的 DOI 或 URL。按 researcher.md 的规则，没有可验证 URL 就不能单列该论文为证据条目，因此本表只收录了维基百科页面。**原始论文本身：未打开，未读。**
- **核（直接读到）:** 页面 [1] 给出：右 7/16、左下 3/16、下 5/16、右下 1/16（当前像素以 ∗ 标记）[1]。页面 [2] 给出权重 "7 right, 3 down-left, 5 down, 1 down-right, divided by 16" [2]。两个页面在分数与方向上一致。
- **核的由来（直接读到，[1]）:** 页面称这些值 "were originally found by trial-and-error"，目标是使 "a region of desired density 0.5 come out as a checkerboard pattern"。页面 [1] 还称，对于 "exactly halfway in between the nearest available colors" 的取值，扩散系数会产生棋盘格 [1]。
- **定义（直接读到，[1]）:** 默认扫描顺序是从左到右、从上到下 [1]。

**1.2 Jarvis–Judice–Ninke（1976）**

- **书目（直接读到，[2]）:** "J. F. Jarvis, C. N. Judice, and W. H. Ninke, 'A survey of techniques for the display of continuous tone pictures on bilevel displays'. Computer Graphics and Image Processing, 5:1:13–40 (1976)." [2]
- **核: 未核实。** 提取模型转写回来的排版为原文 `1 4 8 / − − # 7 5 / 3 5 7 5 3 1 / 3 5 3 1`，并附注 "weights 7, 5, 3, 5, 7, 5, 3, 1, 3, 1 over 48" [2]。该转写明显错乱（行列对不上），分母与权重列表无法互相对证。**续作时必须重新读取并逐项核对，不得直接采用。**
- **原始论文: 未打开，未读。**

**1.3 Sierra（三种变体）、Stucki、Burkes**

- **未开始。** 可以确认的只有一点：维基百科 "Error diffusion" 页面 [2] 上**没有**出现 Burkes、Sierra（任何变体）、Stucki 这三种核 [2]。它们的出处、核、参数在本轮**均未核实**。

**1.4 Bill Atkinson 抖动（Macintosh）**

- **"只扩散 3/4 误差"的说法（直接读到，[2]）:** 页面 [2] 把 Atkinson dithering 描述为 Floyd–Steinberg 的一个变体，"only propagates 3⁄4 of the error"；但该页**没有给出核的具体分数，也没有附任何出处** [2]。
- 页面 [1] 只在"参见"中列出了 Atkinson dithering 这个名字，没有更多内容 [1]。
- **结论:** "3/4" 这一说法目前只有**一个二手页面、无出处**支撑。Atkinson 抖动有无原始文献、该说法的最早出处——**未核实 / 未开始**。

**1.5 Ostromoukhov（SIGGRAPH 2001）可变系数**

- **书目（直接读到，[2]）:** "V. Ostromoukhov, 'A Simple and Efficient Error-Diffusion Algorithm'. Proceedings of SIGGRAPH 2001." [2]（页面未给出页码与 DOI。）
- **可变系数的形式: 未核实。** 提取模型的转写为 `1/sum × [− # R / D L D −]`，并称其中含右、左下、下三个方向的权重 [2]。转写排版错乱，系数如何随输入变化、系数表多大、如何索引——**均未读到**。
- **与蛇形扫描的关系（直接读到，[2]）:** 页面称 Ostromoukhov 的方法 "employs a serpentine scan instead of a traditional raster scan" [2]。
- **原始论文: 未打开，未读。**
- **后续改进**（简报所列的 Zhou & Fang 2003 绿噪声误差扩散、带迟滞的误差扩散等）: **未开始。**

**1.6 蛇形扫描（serpentine）**

- **定义（直接读到，[1]）:** "In some implementations, the horizontal direction of scan alternates between lines; this is called 'serpentine scanning'" [1]。
- **作用与出处（直接读到，[2]）:** 页面 [2] 把 "Using a serpentine scan to reduce more artifacts" 列为一种改进，并引用 Witten & Neal (1982), "Using Peano Curves for Bilevel Display of Continuous-Tone Images" [2]。
- Witten & Neal (1982) 这篇论文本身: **未打开，未读**。所以"蛇形扫描的出处就是该文"目前**只是 [2] 的一条引用关系，未核实**。

**1.7 误差截断 / 饱和处理**

- **未开始，且没有任何证据。** 页面 [1] 与页面 [2] 都**没有**关于累积误差截断、或图像边界处误差如何处理的陈述 [1][2]。这不代表该问题不重要，只代表这两个页面没有覆盖。

**1.8 并行误差扩散（多核 / GPU）**

- **仅得到一条线索，未核实。** 页面 [2] 列出了一个一维核（原文转写 `1 [# 1 / − −]`，称把全部误差传给下一个像素），引用为 Metaxas (2003), "Parallel Digital Halftoning by Error-Diffusion." [2]。该论文**未打开**，其方法与结论**未读到**。GPU 实现方向的文献: **未开始**。

### 问题 2：彩色误差扩散 —— `partial`（第二步有补充，见下文"第二步补充发现"）

- 逐通道与向量误差扩散的区别、受限 / 固定调色板下的做法、Damera-Venkata 等工作的名称与年份、worms / 方向性纹理 / 跨通道串色的成因: **全部未开始**。
- 唯一相关的观察是：页面 [2] **没有**提及向量误差扩散 [2]。

### 问题 3：有序抖动与阈值矩阵 —— `partial`（第二步有补充，见下文"第二步补充发现"）

- Bayer 1973、Mitsa & Parker 1992、Ulichney 1993 void-and-cluster、绿噪声、多级 / 彩色有序抖动、Yliluoma 算法原始页面及版本、基于 Delaunay 三角剖分的方法: **全部未开始**。

### 问题 4：结构 / 内容感知抖动 —— `partial`（第二步有补充，见下文"第二步补充发现"）

- Chang、Alain、Ostromoukhov "Structure-aware error diffusion"（ACM TOG 2009）、边缘增强误差扩散、半色调 QR 码 / 文字可读性: **全部未开始**。

### 问题 5：感知色彩空间与固定调色板下的最近邻映射 —— `partial`（第二步有补充，见下文"第二步补充发现"）

- CIELAB、CIEDE2000（Sharma、Wu、Dalal 2005）、CAM02-UCS / CAM16-UCS、Oklab（Ottosson 2020）、色差公式的实验证据、gamma 空间 vs 线性光空间做误差扩散: **全部未开始**。

### 问题 6：色彩量化经典算法 —— `partial`（第二步有补充，见下文"第二步补充发现"）

- median cut（Heckbert 1980）、octree、Wu（1992）、k-means 的出处，以及"调色板固定时退化为最近邻问题"的文献依据: **全部未开始**。

### 问题 7：学习型半色调 / 抖动（2020 年以后） —— `blocked`（第二步搜索被限流，见下文）

- 深度强化学习半色调、神经蓝噪声、GAN 抖动等，及其训练数据、开源代码与权重、许可证、能否用于固定调色板: **全部未开始**。

### 问题 8：综述与评价 —— `partial`（第二步有补充，见下文"第二步补充发现"）

- Lau & Arce 的书、综述论文、PSNR / SSIM / 蓝噪声频谱 / 径向平均功率谱等指标及其局限: **全部未开始**。

---

### 第二步（T1b，2026-12-01）补充发现

> 本节证据编号 3–24 见证据表。标"书目"的条目只经 Crossref（DOI 注册机构的元数据接口）核实了题名、作者、刊物、卷期、页码与 DOI，**摘要与正文均未读**，因此这里不描述其内容。上面第一步各节里的"未开始"是第一步时的状态。

#### 问题 1 补充（1.9–1.12）

**1.9 Ostromoukhov 2001：书目已核实，系数定义未读到**

- 书目（Crossref，[8]）: V. Ostromoukhov, *A simple and efficient error-diffusion algorithm*, Proceedings of the 28th annual conference on Computer graphics and interactive techniques（SIGGRAPH 2001）, ACM, pp. 567–572, DOI 10.1145/383259.383326。
- **简报给的 DOI 是错的**: `10.1145/383259.383316` 打开后是 Coyne & Sproat 的 *WordsEye*（SIGGRAPH 2001, pp. 487–496）；正确 DOI 只差末位（见"线索处置"表）。
- **"系数按什么选取"的原始定义: 未读到。** 正确 DOI 的 ACM DL 页面只返回站点外壳（F16）；作者主页指向的 liris.cnrs.fr 摘要页连接超时（F10、B1）；Semantic Scholar 接口无输出（B2）。系数表的规模、索引方式、优化准则在本文件中仍是空白，[2] 的转写不可用。
- 对本地实现的含义（`inference`）: 在拿到摘要或全文之前，**无法判断本地系数表是否偏离论文**。可行的下一步是 T3b（读 `dithr` 等仓库自称的系数来源）或向作者索取。

**1.10 Riemersma 抖动（沿 Hilbert 曲线的一维误差扩散）[4]**

- 定义（直接读到）: 量化误差只传给 Hilbert 曲线上的下一个像素；该曲线"is a kind of fractal that runs through a square grid and visits every grid point exactly once"，使先后访问的像素在空间上接近，误差留在原点附近 [4]。
- 参数（直接读到）: 维护最近量化误差的列表，典型 16 项；权重按指数衰减，以消除丢弃旧值带来的偏差；"the quantization of one pixel influences a limited number (typically 16) of neighbouring pixels."；误差表长度 16 为所述最小值；最旧:最新权重比作者用 1:16，文中示例用 1:4 [4]。
- 作者声称的优缺点: 可用于非均匀（优化过的）调色板；属"area process"，一个像素的改变只影响约 16 个邻居，利于动画增量帧；无明显图案与方向性强调；**输出比误差扩散粗糙**；基于上下文的曲线可再提高质量但更复杂 [4]。
- 出处与许可: Thiadmer Riemersma（CompuPhase），页面更新 2021-07-18；入门版 "A Balanced Dither Algorithm" 刊于 C/C++ Users Journal 1998 年 12 月；提供 C 示例程序 riemer.c（Borland C++ for DOS）；文章文本 CC BY-SA 3.0，代码未单独声明许可证 [4]。

**1.11 dot diffusion、绿噪声、并行、迟滞（均只有书目）**

- dot diffusion: Knuth 1987, ACM TOG 6(4):245–273 [13]。
- 并行误差扩散: Metaxas 2003, *Parallel digital halftoning by error-diffusion*, pp. 35–41, DOI 10.1145/778348.778355；Zhang 1996, *Line diffusion: a parallel error diffusion algorithm for digital halftoning*, The Visual Computer 12(1):40–46 [20]。
- 绿噪声: 简报所列"Zhou & Fang 2003"在 Crossref 查询中**未命中**；命中并核实的是 Fung & Chan 2010, *Green Noise Digital Halftoning With Multiscale Error Diffusion*, IEEE TIP 19(7):1808–1823（ICIP 2010 版 pp. 557–560）[21]。
- 带迟滞的误差扩散: Crossref 查询未命中，**未找到**。
- 以上各项的方法、结论、伪影: **未读到**。

**1.12 位置抖动用于动画的理由（[3]，作者自述）**

- Yliluoma 称其位置抖动是为避免误差扩散类方法（如 Floyd–Steinberg）在动画中造成的抖动（jitter）[3]。

#### 问题 2 补充

- 向量误差扩散的名称与年份（书目，[14]）: N. Damera-Venkata, B. L. Evans, *Design and analysis of vector color error diffusion halftoning systems*, IEEE Transactions on Image Processing 10(10):1552–1565, 2001。简报要核实的"Damera-Venkata 等约 2000 年"——Crossref 记录为 **2001 年、与 Evans 两人**。逐通道与向量方式的区别、worms / 方向性纹理 / 跨通道串色的成因: **未读到**。
- 受限调色板下的误差扩散调色板设计（书目，[16]）: Kolpatzik & Bouman 1995, *Optimized universal color palette design for error diffusion*, J. Electronic Imaging 4(2):131–143。
- 固定调色板下避免"差异过大的颜色对"（直接读到，[3]）: Yliluoma 算法 1 需要一个"心理视觉模型"（psychovisual model）作惩罚项，"penalizing pairs whose colors differ greatly, weighted by mixing unevenness"，否则结果又慢又噪。

#### 问题 3 补充

**3.1 Yliluoma 有序抖动 [3]**（一手，作者页面，直接读到）

- 输入: 任意 N 色调色板；阈值矩阵典型 8×8、取值 0…63 缩放 1/64（也可其他尺寸或矩形）；逐像素的"混合方案（mixing plan）"。
- 关键事实: **阈值矩阵不由调色板推导**，就是标准 Bayer 矩阵；随调色板变化的是混合方案 [3]。矩阵生成: 对 y 与 x^y 的二进制位做反序交错。矩阵性质（原文）: "The matrix contains all the successive fractions from 0 ÷ N to (N − 1) ÷ N, at step 1 ÷ N."；"The fractions are ordered geometrically in the matrix so that the pseudo-toroidal distance of any two numbers in the matrix correlates inversely to their difference."
- 算法 1（颜色对 + 比例）: 对每一对调色板颜色、每个比例 0..63 计算混合色与输入的惩罚，取最小；复杂度 O(N²×M)，迭代次数 M×N×(N−1)/2 + N；用 CCIR 601 亮度权重 299/587/114 直接求比例可快约 64 倍。渲染: "If Factor < Plan.ratio, Draw pixel using Plan.color2 else, Draw pixel using Plan.color1"。三色扩展为固定 2×2 图案（50%/25%/25%），O(N³)；四色 O(N⁴) 太慢。
- 算法 2（候选表）: 按倍增数量迭代加入使累计均值最接近输入的调色板颜色，构成大小等于矩阵元素数的候选表，按亮度排序后由矩阵值索引；迭代次数下界 N×(log2(M)+1)、上界 N×M×log2(M)。
- 算法 3: 先用最接近的单色填满所有槽位，再把条目对半拆成两种调色板颜色以降低惩罚；"It is slow, but very thorough."
- 改进版（同页 "Improvement to Yliluoma's algorithm 1" 一节，锚点 `#ImprovementToYliluomaSAlgorithm 1`，URL 相同）: 预先计算 1…M 种调色板颜色的全部组合（带亮度差截断），做 gamma 校正并按亮度排序；渲染时只搜索该表（可用 kd-tree）。例: 8×8 矩阵、最多 8 个分量、γ=2.2、CIEDE2000 时为 7258 种组合。
- 作者给出的注意事项: gamma 校正（γ≈2.2）必不可少，否则抖动混合偏亮；CIE 比较并不总是优于简单的 RGBL 比较；大组合表需要 kd-tree；大调色板会使组合数爆炸；矩形矩阵生成器 "is not perfect"。
- 日期与许可: 2011-01-24，最后编辑 2024-06-16；代码 "provided as-is, without warranty"；页面称算法无专利，并称 Adobe 的 Knoll 图案抖动专利 US6606166 于 2019-11-16 到期（**作者说法，未核对专利记录**）。
- Delaunay 三角剖分方法: 未检索（搜索被限流）。

**3.2 蓝噪声（书目）**

- Ulichney 1993, *Void-and-cluster method for dither array generation*, SPIE Proceedings vol. 1913, pp. 332–343, DOI 10.1117/12.152707 [11]。
- Mitsa & Parker: 会议版 ICASSP 91, pp. 2809–2812（Crossref 记 1991）；期刊版 JOSA A 9(11):1920, 1992 [12]。简报写的"1992"对应期刊版。
- Bayer 1973: Crossref 查询未命中，**未找到**；其矩阵只在 [3] 中作为"标准 Bayer 矩阵"被间接提到。
- 绿噪声: 见 1.11 [21]。

#### 问题 4 补充

- 书目（Crossref，[9]）: J. Chang, B. Alain, V. Ostromoukhov, *Structure-aware error diffusion*, ACM SIGGRAPH Asia 2009 papers, pp. 1–8, DOI 10.1145/1661412.1618508；期刊版 ACM TOG 28(5), pp. 1–8, DOI 10.1145/1618452.1618508。**简报给的 DOI（…1618489）是错的**，打开后是 Hašan 等的 *Virtual spherical lights for many-light rendering of glossy scenes*。方法、结论、与 Ostromoukhov 2001 的比较: **未读到**。
- 半色调 QR 码（书目，[19]）: Chu, Chang, Lee, Mitra, *Halftone QR codes*, ACM TOG 32(6):1–8, 2013。可读性与抖动抑制的结论: 未读。
- 边缘增强误差扩散、面向文字可读性的研究: 未检索。

#### 问题 5 补充

**5.1 Oklab [5]**（一手，作者博文，直接读到）

- 公式（提取转写；**写入 Swift 前请对照原页核对常数**）。线性 sRGB → LMS: l = 0.4122214708 r + 0.5363325363 g + 0.0514459929 b；m = 0.2119034982 r + 0.6806995451 g + 0.1073969566 b；s = 0.0883024619 r + 0.2817188376 g + 0.6299787005 b。XYZ → LMS（M1）: [0.8189330101, 0.3618667424, −0.1288597137; 0.0329845436, 0.9293118715, 0.0361456387; 0.0482003018, 0.2643662691, 0.6338517070]。非线性: 立方根。LMS' → Lab（M2）: [0.2104542553, 0.7936177850, −0.0040720468; 1.9779984951, −2.4285922050, 0.4505937099; 0.0259040371, 0.7827717662, −0.8086757660]。极坐标: C = √(a²+b²)，h = atan2(b, a)。
- 来源与拟合: 计算结构取自 IPT；用 CAM16 生成的等亮度对、等彩度对与 Ebner–Fairchild 等色相数据优化；误差以 CIEDE2000 度量（RMS 与 95 分位）；γ 固定为 1/3（优化值 0.323）；假设 D65 白点与正常照明条件。
- 作者自述的局限: 亮度/彩度真值来自 CAM16 而非实验，不能证明哪个模型最符合人眼；蓝色是各空间差异最大的色相（色相 RMS 误差 0.49，IPT 为 0.48）；Munsell 数据质量难以评估。
- 许可: 代码公有领域（可选 MIT）。

**5.2 CIEDE2000 [6][18]**

- 书目: G. Sharma, W. Wu, E. N. Dalal, *The CIEDE2000 color-difference formula: Implementation notes, supplementary test data, and mathematical observations*, Color Research & Application 30(1):21–30（页面写 2005 年 2 月；Crossref 记 2004 年上线）, DOI 10.1002/col.20070。
- 页面层面读到的要点: 提供纯文本测试数据（每行 L*a*b* 参考色、样本色与 CIEDE2000 值）、MATLAB 验证程序、Excel 实现；论文指出公式存在一处**不连续性**；另有 CIC 2004 论文 *Mathematical Discontinuities in CIEDE2000 Color Difference Computations*（pp. 334–339）[18]；"This is not an official CIE implementation."
- **细节未读**: atan2 象限、零彩度分支、7° 偏移、SL/SC/SH、RT 旋转等都在 PDF 里，**未读**；测试对数页面未写明。

**5.3 CAM16-UCS（书目，[15]）**

- C. Li, Z. Li, Z. Wang, Y. Xu, M. Luo, G. Cui, *Comprehensive color solutions: CAM16, CAT16, and CAM16-UCS*, Color Research & Application 42(6):703–718, 2017, DOI 10.1002/col.22131（作者列表被我截取前 6 位）。`inference`: 从标题判断这就是 CAM16-UCS 的出处论文。内容未读。

**5.4 gamma 编码空间 vs 线性光空间做误差扩散**

- 直接读到的只有一条作者经验: Yliluoma 称混合前做 gamma 校正（γ≈2.2）必不可少，否则抖动混合结果偏亮 [3]。
- 相关论文只有书目: Kolpatzik & Bouman 1992, *Optimized error diffusion for image display*, J. Electronic Imaging 1(3):277–292 [16]——**结论未读，不能引用**。
- Poynton Gamma FAQ 只返回重定向存根；搜索被限流。**结论: 该问题仍无直接读到的权威讨论。**

**5.5 哪个色差公式更符合人眼**

- 小色差 / 大色差下的实验证据: **未读到**。间接信息只有两条: Oklab 以 CIEDE2000 作误差度量、以 CAM16 为基准 [5]；Yliluoma 称 CIE（CIEDE2000）比较并不总是优于简单的 RGBL 比较 [3]。

#### 问题 6 补充

- median cut（书目，[10]）: P. Heckbert, *Color image quantization for frame buffer display*, ACM SIGGRAPH Computer Graphics 16(3):297–307, **1982**（简报写"1980"，与 Crossref 不符）, DOI 10.1145/965145.801294；1998 年重刊于 *Seminal graphics*, pp. 335–345。简报给的 DOI 页面无内容，是否同一篇**未确认**。算法细节未读。
- octree（[24] 二手 + [17] 书目）: Wikipedia 称该技术"invented by Gervautz and Purgathofer in 1988"，把颜色编码为"up to nine levels deep"的八叉树；顶层分支索引由各通道最高位决定，"4r + 2g + b"；颜色过多时"seeking out a bottom-level node and averaging its bit data up into a leaf node, pruning part of the tree"；优点是"The algorithm is highly memory efficient because the tree's size can be limited"；未给复杂度；示例把 532,818 种颜色减到 184 种。注意页面说的是**九层**，不是常见的"八层"。原始出处: Graphics Gems（1990）pp. 287–293 与 1988 年版 pp. 219–231 [17]。
- Wu（书目，[22]）: X. Wu, *Efficient statistical computations for optimal color quantization*, Graphics Gems II（1991）pp. 126–133；简报写的"1992 年期刊版"未出现在本次结果中，**未核实**。
- k-means: 未检索。
- "调色板固定时退化为最近邻问题": 本文件**没有读到**明确这样说的文献。`inference`: 从问题结构看，median cut / octree / k-means 的第一阶段是"构造调色板"，调色板由硬件固定时该阶段失去作用，只剩"把每个像素映射到最近的调色板色"；Yliluoma 页面把固定调色板下的问题表述为"为每个输入像素找惩罚最小的调色板颜色组合"[3]，与这一推断相容。

#### 问题 7（学习型半色调 / 抖动）

- **未开始。** `WebSearch` 全部被限流（S3–S6），arXiv 接口无输出（B2）。本文件不含任何学习型半色调工作的信息。

#### 问题 8 补充

- 教材（书目，[23]）: *Modern Digital Halftoning*（CRC Press, 2018）——Crossref 返回两章记录: *AM Halftoning*（pp. 21–38）与 *Lenticular Halftoning*（pp. 559–584）；书级记录与作者未出现在结果中，"Lau & Arce"的作者归属来自简报、**未核实**。
- 其他命中的书目: Ulichney 1989, *Frequency Analysis of Ordered Dither*, SPIE Proc. 1079, p. 361（见 [11]）；ZHANG H, YUAN X, *Study on error diffusion algorithm of digital halftoning*, Journal of Computer Applications 30(4):925–928, 2010, DOI 10.3724/sp.j.1087.2010.00925（Crossref 只给姓氏首字母；内容未读）。
- 客观指标（PSNR、SSIM、径向平均功率谱）及其局限: **未读到**。

#### 对本项目的直接含义（均为 `inference`）

- 目标设备是六色固定调色板、无灰阶。本次直接读到的两种"面向任意调色板"的方法——Yliluoma 位置抖动 [3] 与 Riemersma 曲线扩散 [4]——都不要求调色板可自选；而 Heckbert / octree / Wu 这类"先建调色板"的量化算法 [10][17][22] 在该设备上只剩最近邻映射这一步。
- 两种方法都把"亮度"作为选色的关键量（CCIR 601 权重 [3]；按亮度排序的候选表 [3]），且 Yliluoma 强调选色前先做 gamma 校正 [3]。这与问题 5 中"在 gamma 空间还是线性光空间处理"的争议直接相关，但本文件只读到了这一位作者的经验陈述。

---

## 算法速查表（两步合并）

> 说明: "书目"表示只核实了题名 / 出处，内容未读；"未读到"表示所开页面上没有这一项；"未开始"表示没有检索。本表**不含任何凭记忆补写的数值**。

| 算法 | 核 / 参数 | 复杂度 | 已知伪影（论文或作者所述） | 出处编号 | 核实状态 |
|------|-----------|--------|----------|----------|----------|
| Floyd–Steinberg | 右 7/16、左下 3/16、下 5/16、右下 1/16 | 未读到 | 未读到（页面仅称取值"由反复试验得到"，目标是在密度 0.5 处得到棋盘格） | [1][2] | 核: 两个二手页面一致；原始论文未读 |
| Jarvis–Judice–Ninke（1976） | 转写错乱（原文 `1 4 8 / − − # 7 5 / 3 5 7 5 3 1 / 3 5 3 1`，注 "…over 48"） | 未读到 | 未读到 | [2] | 书目: 读到；核: **未核实** |
| Ostromoukhov 可变系数误差扩散（SIGGRAPH 2001） | 可变核；采用蛇形扫描（[2]）；系数表与选取准则未读到 | 未读到 | 未读到 | [2][8] | 书目: Crossref 核实（DOI 10.1145/383259.383326, pp. 567–572）；系数: **未读到** |
| 一维误差扩散（引 Metaxas 2003） | 全部误差传给下一个像素（转写 `1 [# 1 / − −]`） | 未读到 | 未读到 | [2][20] | 书目: Crossref 核实；内容未读 |
| 二维简单核 | 一半给下一个像素、一半给正下方像素（转写 `½ [# 1 / 1 −]`） | 未读到 | 未读到 | [2] | 仅读到转写，未附出处 |
| Atkinson 抖动 | 只称"传播 3/4 的误差"；**无核、无出处** | 未读到 | 未读到 | [1][2] | **未核实**（单一二手页面） |
| Riemersma 抖动 | 沿 Hilbert 曲线的一维误差扩散；误差表典型 16 项，权重指数衰减（最旧:最新 = 1:16；示例 1:4） | 未读到（页面只说一个像素影响约 16 个邻居） | 作者自述: 输出比误差扩散粗糙；称无明显图案与方向性 | [4] | 定义与参数: 直接读到（作者页面）；效果: 作者声称 |
| Yliluoma 算法 1 | 标准 Bayer 矩阵（典型 8×8）+ 逐像素混合方案（颜色对 + 比例 0..63）；亮度权重 299/587/114 | O(N²×M)；亮度加权直接求比例快约 64 倍；三色 2×2 图案 O(N³)，四色 O(N⁴) | 作者自述: 朴素版本又慢又噪，需要"心理视觉模型"惩罚；不做 gamma 校正会偏亮 | [3] | 直接读到（作者页面） |
| Yliluoma 算法 2 | 候选表（大小 = 矩阵元素数），倍增数量迭代，按亮度排序 | 下界 N×(log2(M)+1)，上界 N×M×log2(M) | 未读到 | [3] | 直接读到 |
| Yliluoma 算法 3 | 单色填满槽位后对半拆分 | "slow, but very thorough" | 未读到 | [3] | 直接读到 |
| Yliluoma 改进版 | 预计算 ≤M 个调色板色的全部组合，gamma 校正、按亮度排序，kd-tree 查表 | 预计算组合数（例: 7258） | 未读到 | [3] | 直接读到 |
| Knuth dot diffusion（1987） | — | — | — | [13] | 书目 |
| Ulichney void-and-cluster（1993） | — | — | — | [11] | 书目 |
| Mitsa & Parker 蓝噪声掩膜（1991 会议版 / 1992 期刊版） | — | — | — | [12] | 书目 |
| Fung & Chan 绿噪声多尺度误差扩散（2010） | — | — | — | [21] | 书目 |
| Structure-aware error diffusion（2009） | — | — | — | [9] | 书目 |
| 向量彩色误差扩散（Damera-Venkata & Evans 2001） | — | — | — | [14] | 书目 |
| Kolpatzik & Bouman 面向显示的优化误差扩散（1992）/ 通用调色板设计（1995） | — | — | — | [16] | 书目 |
| Halftone QR codes（Chu 等 2013） | — | — | — | [19] | 书目 |
| 并行误差扩散（Zhang 1996 线扩散；Metaxas 2003） | — | — | — | [20] | 书目 |
| median cut（Heckbert 1982） | — | — | — | [10] | 书目；内容未读 |
| octree 量化（Gervautz & Purgathofer 1988/1990） | 最多九层（Wikipedia）；顶层分支索引 4r+2g+b（取最高位）；合并底层节点 | 未读到（"highly memory efficient"） | 未读到 | [17][24] | 二手描述 + 书目 |
| Wu 量化（Graphics Gems II, 1991） | — | — | — | [22] | 书目 |
| Bayer 有序抖动（1973）、Zhou & Fang 2003、迟滞误差扩散、Delaunay 有序抖动、学习型方法、k-means | — | — | — | — | **未找到 / 未开始** |
| 色彩空间: Oklab | 线性 sRGB → LMS → 立方根 → Lab（矩阵常数见 5.1） | 未读到 | 作者自述: 假设 D65、正常照明；亮度/彩度真值来自 CAM16 | [5] | 直接读到（作者博文） |
| 色差: CIEDE2000 | — | — | 作者指出存在一处不连续性 | [6][18] | 页面与书目；公式细节未读 |
| 色彩空间: CAM16-UCS（2017） | — | — | — | [15] | 书目 |
| 通用手段: 蛇形扫描 | 逐行交替水平扫描方向 | 未读到 | 页面 [2] 称可"减少更多伪影"，引 Witten & Neal (1982) | [1][2] | 定义: 读到；效果与出处: 仅二手引用 |

---

## 编号来源列表

1. Wikipedia (en), *Floyd–Steinberg dithering* — https://en.wikipedia.org/wiki/Floyd%E2%80%93Steinberg_dithering （成功；二手；经 `WebFetch` 提取转写）
2. Wikipedia (en), *Error diffusion* — https://en.wikipedia.org/wiki/Error_diffusion （成功，第 2 次尝试；二手）
3. Joel Yliluoma, *Yliluoma's ordered dithering* — https://bisqwit.iki.fi/story/howto/dither/jy/ （成功；一手；2011-01-24，最后编辑 2024-06-16）
4. Thiadmer Riemersma, *Riemersma Dither* — https://www.compuphase.com/riemer.htm （成功；一手；更新 2021-07-18）
5. Björn Ottosson, *A perceptual color space for image processing*（Oklab）— https://bottosson.github.io/posts/oklab/ （成功；一手；2020-12-23）
6. Gaurav Sharma, *The CIEDE2000 Color-Difference Formula* — https://www.hajim.rochester.edu/ece/sites/gsharma/ciede2000/ （成功；一手页面；论文 PDF 未读）
7. Victor Ostromoukhov 个人主页 — https://www.iro.umontreal.ca/~ostrom/ （成功；无 2001 论文条目）
8. Ostromoukhov 2001（Crossref 元数据）— https://doi.org/10.1145/383259.383326
9. Chang, Alain, Ostromoukhov 2009（Crossref）— https://doi.org/10.1145/1618452.1618508 ；会议版 https://doi.org/10.1145/1661412.1618508
10. Heckbert 1982（Crossref）— https://doi.org/10.1145/965145.801294 ；重刊 https://doi.org/10.1145/280811.281025
11. Ulichney 1993（Crossref）— https://doi.org/10.1117/12.152707
12. Mitsa & Parker（Crossref）— https://doi.org/10.1364/josaa.9.001920 ；会议版 https://doi.org/10.1109/icassp.1991.150986
13. Knuth 1987（Crossref）— https://doi.org/10.1145/35039.35040
14. Damera-Venkata & Evans 2001（Crossref）— https://doi.org/10.1109/83.951540
15. Li 等 2017（Crossref）— https://doi.org/10.1002/col.22131
16. Kolpatzik & Bouman（Crossref）— https://doi.org/10.1117/12.60027 ；1995 年文 https://doi.org/10.1117/12.204685
17. Gervautz & Purgathofer（Crossref）— https://doi.org/10.1016/b978-0-08-050753-8.50061-9 ；1988 年版 https://doi.org/10.1007/978-3-642-83492-9_20
18. Sharma, Wu, Dalal（Crossref）— https://doi.org/10.1002/col.20070 ；CIC 2004 文 https://doi.org/10.2352/cic.2004.12.1.art00058
19. Chu 等 2013（Crossref）— https://doi.org/10.1145/2508363.2508408
20. Metaxas 2003 / Zhang 1996（Crossref）— https://doi.org/10.1145/778348.778355 ； https://doi.org/10.1007/s003710050046
21. Fung & Chan 2010（Crossref）— https://doi.org/10.1109/tip.2010.2044961 ；ICIP 版 https://doi.org/10.1109/icip.2010.5652786
22. Wu（Crossref）— https://doi.org/10.1016/b978-0-08-050754-5.50035-9
23. *Modern Digital Halftoning* 两章（Crossref）— https://doi.org/10.1201/9781315219790-2 ； https://doi.org/10.1201/9781315219790-15
24. Wikipedia (en), *Octree* — https://en.wikipedia.org/wiki/Octree （成功；二手）

说明: 8–23 的元数据来自一次 `Bash` 批量调用 `https://api.crossref.org/works?query.bibliographic=<题名+作者>&rows=2&select=DOI,title,container-title,page,issued,author,type,publisher,volume,issue`（每条取与目标题名一致的结果）；`https://doi.org/<DOI>` 落地页本身**未打开**。

**打开失败或无正文的 URL（不计入证据）:**

- https://dl.acm.org/doi/10.1145/383259.383316 — 成功打开但内容不符（WordsEye），丢弃。
- https://dl.acm.org/doi/10.1145/1618452.1618489 — 成功打开但内容不符（Virtual spherical lights），丢弃。
- https://dl.acm.org/doi/10.1145/800250.807292 、 https://dl.acm.org/doi/10.1145/383259.383326 — 只返回 ACM DL 站点外壳，无文章内容。
- https://liris.cnrs.fr/victor.ostromoukhov/publications/publications_abstracts.html 与 https://liris.cnrs.fr/victor.ostromoukhov/publications/publications_list.html — `WebFetch` 连接超时；`curl` HTTP 000。
- https://poynton.ca/GammaFAQ.html — 只返回重定向存根（指向 `/faq/gammafaq`）。
- `https://api.semanticscholar.org/graph/v1/paper/search?...`（7 次）与 `http://export.arxiv.org/api/query?...`（2 次）— 无输出。

**只在元数据或二手页面中见到、但未读内容的文献（"存在但未读取"，不描述内容）:**

- 第一步已列: Floyd & Steinberg (1976)；Jarvis, Judice & Ninke (1976)；Ostromoukhov (2001)；Witten & Neal (1982)；Metaxas (2003)。
- 第二步新增: Kolpatzik & Bouman 1995；Ulichney 1989；Sharma, Wu, Dalal & Celik 2004；Heckbert 1998 重刊；Gervautz & Purgathofer 1988 版；Fung & Chan ICIP 2010 版；ZHANG & YUAN 2010（J. Computer Applications, DOI 10.3724/sp.j.1087.2010.00925）。

---

## Coverage Status（两步合并，2026-12-01）

### 8 个问题逐项状态

| 问题 | 状态 | 已核实的内容 | 缺口 |
|------|------|--------------|------|
| 1 误差扩散谱系 | `partial` | Floyd–Steinberg 核（二手）；Ostromoukhov 2001 正确书目（DOI 10.1145/383259.383326, pp. 567–572）；Riemersma 的定义与参数；Knuth 1987、Metaxas 2003、Zhang 1996、Fung & Chan 2010 书目 | **Ostromoukhov 系数表与选取准则未读到**；JJN / Ostromoukhov 核的准确布局；Sierra、Stucki、Burkes 出处；Atkinson 原始出处；Zhou & Fang 2003 与迟滞误差扩散未找到；误差截断 / 饱和；所有论文正文 |
| 2 彩色误差扩散 | `partial` | Damera-Venkata & Evans 2001（IEEE TIP）书目；Kolpatzik & Bouman 1995 书目；Yliluoma 的"差异过大的颜色对"惩罚 | 向量 ED 的定义与算法；worms / 方向性 / 串色成因的文献依据 |
| 3 有序抖动与阈值矩阵 | `partial` | Yliluoma 三个算法与改进版的定义、复杂度、注意事项；Ulichney 1993、Mitsa & Parker 书目 | Bayer 1973 未找到；蓝噪声与绿噪声的内容；Delaunay 方法 |
| 4 结构 / 内容感知抖动 | `partial` | Structure-aware error diffusion 2009 正确书目；Halftone QR codes 2013 书目 | 两者的方法与结论；边缘增强；文字可读性 |
| 5 感知色彩空间与最近邻映射 | `partial` | Oklab 公式、拟合方式、局限；CIEDE2000 说明页内容与书目；CAM16-UCS 出处书目 | CIEDE2000 实现细节（PDF 未读）；色差公式的实验证据；线性光 vs gamma 的权威讨论；CAM16-UCS 内容 |
| 6 色彩量化经典算法 | `partial` | Heckbert 书目（1982）；octree 二手描述与原始出处书目；Wu 书目 | 各算法细节；k-means 出处；"退化为最近邻"的文献依据 |
| 7 学习型半色调 / 抖动 | `blocked` | 无 | 全部（搜索限流、arXiv 接口无输出） |
| 8 综述与评价 | `partial` | 教材两章的元数据 | 书级记录与作者归属；客观指标讨论 |

### 已直接核实

- 第一步: Floyd–Steinberg 核在 [1][2] 一致；蛇形扫描定义 [1]；JJN、Ostromoukhov 书目与两条引用 [2]；Atkinson "3/4" 说法无出处 [2]。
- 第二步（页面正文）: Yliluoma 算法 1–3 与改进版的定义、复杂度与注意事项 [3]；Riemersma 的曲线扩散、16 项误差表与衰减权重 [4]；Oklab 的公式、拟合数据与自述局限 [5]；CIEDE2000 说明页提供的内容与不连续性提示 [6]；octree 的二手描述 [24]；Ostromoukhov 主页不含 2001 论文 [7]。
- 第二步（书目）: 17 组题名 / 作者 / 刊物 / 卷期 / 页码 / DOI [8]–[23]。
- 线索纠错: 简报给出的三个 ACM DOI 中，两个指向别的论文（…383316 → WordsEye；…1618489 → Virtual spherical lights），第三个（…807292）无内容；Heckbert 的年份按 Crossref 为 1982 而非 1980。

### 仍不确定

- Ostromoukhov 2001 的系数如何选取——**本次最高优先级项，仍未读到**。
- 1976 年论文的页码与标题拼写；JJN 与 Ostromoukhov 核的准确布局（转写错乱）；"蛇形扫描减少伪影"的成效与最早出处；"Atkinson 只扩散 3/4 误差"的出处。
- 简报的 Heckbert DOI 与 Crossref 记录是否同一篇；Wu 的 1992 年期刊版；*Modern Digital Halftoning* 的作者归属。
- 所有页面内容来自提取模型转写，短引文未逐字二次比对；Oklab 矩阵常数写入代码前须对照原页。

### 未能完成

- **检索工具:** 两步共 6 次 `WebSearch` 全部被限流（429 / 1302），0 条链接；`webReader` 限流一次；Semantic Scholar 与 arXiv 接口无输出。因此 CAM16-UCS、蓝噪声、线性光 vs gamma、halftone QR、学习型半色调这 5 个"需搜索"项都只能靠 Crossref 题名匹配或留空。
- **原始文献:** 没有任何一篇论文的摘要或正文被读到；ACM DL 页面对部分 DOI 只返回站点外壳。
- **未检索:** Delaunay 有序抖动、边缘增强误差扩散、k-means 出处、客观指标、中文查询词（只经 Crossref 命中一篇中文期刊论文的元数据）。
- **预算:** 第二步共用 25 次工具调用（含 2 次读取计划与简报、3 次角色规则与现有输出、4 次写入）。

### inference（多源推断）

- CAM16-UCS 的出处论文按题名匹配判断为 Li 等 2017 [15]。
- 调色板固定时，"先建调色板"类量化算法只剩最近邻映射（由 [3] 的问题表述间接支持）。
- 对六色固定调色板设备，Yliluoma 与 Riemersma 两种方法可直接适用；二者都以亮度作为选色关键量，且 Yliluoma 要求先做 gamma 校正 [3][4]。
- 其余条目均为页面上直接读到的陈述或明确标注的"未读到 / 未找到"。

---

## alphaXiv 重做（T1c，2026-12-01）

> 本节为第三步，接在原内容之后。原有证据表 [1]–[24]、各问题小节与速查表**保持不变**；本节新增证据编号从 **[A1]** 起，以免与原编号混淆。
> 读取状态图例：`已读正文（answer_pdf_queries）` = 用 alphaXiv 读了论文 PDF 页面；`仅摘要（discover）` = 只在 `discover_papers` 的返回里见到截断的摘要；`仅书目` = 只在已读论文的参考文献里见到。
> **引文说明：** 下面引号内的英文都是 `answer_pdf_queries` 返回的页面文本中的原文短引用。该工具只返回与问题相关的页面，**未返回的页面等于未读**，每篇都注明返回了哪些页。
> **预算：** 计划上限 22 次工具调用；实际使用见 A.4。

### A.1 论文记录

#### [A1] arXiv 2406.12760v1 — *The Mathematics of Dots and Pixels: On the Theoretical Foundations of Image Halftoning*

- **作者与机构:** Felix Krahmer、Anna Veselovska；Technical University of Munich（Department of Mathematics、Munich Data Science Institute、Munich Center for Machine Learning）。
- **日期:** arXiv v1，2024-06-18，[eess.IV]。
- **读取状态:** `已读正文（answer_pdf_queries）`。返回页: 1–4、6、13–20、22–26；**第 5、7–12、21 页未返回**。
- **(a) 分类方式:** 这篇综述**不是**按"误差扩散 / 有序 / 迭代 / 学习型"四分法组织的。它按数学结构分两类正文: 第 2 节是连续域的 attraction–repulsion（静电半色调）方法，第 3 节是像素网格上的误差扩散（借助 ΣΔ 量化理论）。有序抖动与结构感知方法只在引言里作为背景出现: "evolving from basic thresholding and ordered dithering methods approximating color values locally by predefined regular local patterns [7] and by more random patterns as in the method proposed by [11] to more sophisticated strategies like structure-aware halftoning [26]. At the same time, most of these methods are heuristic in nature, exhibiting good performance, but without much underlying theory." 学习型方法在返回页面里**没有正文讨论**，只在参考文献里有两条（见 A.2 的书目线索）。
- **(b) Ostromoukhov 2001 的可变系数: 未描述。** 返回页面里 Ostromoukhov 只出现在参考文献 [15]。综述对误差扩散系数的总评是: "the parameters for the recurrence relations in these works were mainly determined empirically, and only very recently, first steps towards a mathematical understanding were taken [37, 38] building on a connection to Σ∆ quantization of band-limited functions as first observed in [10, 14]." 关于扫描顺序: "A notable exception is [13], where also other ways to pass through the image, e.g. on zigzag paths, are explored."（[13] = Shiau & Fan 1996。）**所以"系数按什么选取、按什么索引"这个问题本篇没有回答**，留待 [A6]/Chang 2009。
- **Floyd–Steinberg 的公式（原文，像素值重标到 [−1, 1]）:** q_{m,n} = sign(5/16·v_{m−1,n} + 7/16·v_{m,n−1} + 1/16·v_{m−1,n−1} + 3/16·v_{m−1,n+1} + p_{m,n})，v 为累积误差。系数 7/16、3/16、5/16、1/16 与原笔记 [1][2] 一致——这是**第一次在论文正文里**读到这组系数。
- **误差扩散的统一表述（原文）:** "In fact all the proposed in the literature error-diffusion methods [9, 5, 6, 13, 44, 45, 46, 43] can be seen as weighted average of first-order Σ∆ schemes." 逐行扫描的方案可用一个权重矩阵 W（各方向一阶 Σ∆ 的权重，式 3.13）刻画，约束是权重之和为 1。文中给了 Floyd–Steinberg 矩阵（7/16、3/16、5/16、1/16）与一个 Shiau–Fan 矩阵（排版截断，只见 8/16、1/16、1/16、2/16、4/16 等项）；Jarvis–Judice–Ninke: "The 12-element Jarvis-Judice-Ninke scheme well-known as an edge enhancement technique [5] corresponds to a matrix W ∈ R^{3×5}."（核的具体数值未给出。）
- **高阶方案的振幅限制（原文）:** "all schemes proposed beyond first order require an amplitude that is strictly bounded away from ±1. In the image representation context, this would correspond to a low-contrast image that neither has fully black nor fully white regions – arguably not realistic for real-world grey-valued images." 以及: "a direct application of weighted higher order Σ∆ can lead to severe artifacts in case of black or white regions in the image [37]."（[37] = Krahmer & Veselovska 2023, SIAM J. Imaging Sci. 16(3):1727–1761，即 arXiv 2202.04986 的期刊版。）
- **(c) gamma 编码空间 vs 线性空间: 返回页面未讨论。** 彩色 / 多通道: 返回页面的正文**未讨论**，只在参考文献里出现三篇（见 A.2）。
- **(d) 蓝噪声: 返回页面未给定义**（索引页 5、7–12、21 未返回，不排除在未返回页中有）。评价指标: 综述把误差写成低通滤波后的差 e_q（加边界项）; "Most papers on the subject have used individual visual inspection as a measure, for example, comparing the representation of fine details." 参考文献含 SSIM [21]（Wang 等 2004）与 FSIM [31]（Zhang 等 2011）。一维 r 阶 Σ∆ 的误差随过采样率 λ 以 O(λ^{−r}) 衰减。
- **书目不一致（直接读到）:** 这篇综述把 Bayer 写作 "[7] B. E. Bayer. An optimum method for two-level rendition of continuous-tone pictures. In International Conference on Communication, volume 50, pages 69–77, 1976."；而 [A2] 写作 "Proc. IEEE Int. Communication Conf., 1973, pp. 2611–2615"。**年份（1976 vs 1973）与页码不一致**，原笔记"Bayer 1973 未找到"仍不能算核实。
- **与本场景的关系（`inference`）:** ① 综述只处理灰度二值。"误差扩散 = 若干方向一阶 Σ∆ 的加权平均、权重和为 1"这个结构对任意量化器成立，所以把量化函数换成"六色调色板最近邻"、把误差换成色彩空间中的向量后，算法形式不变；但该文的全部理论保证只对标量、二值、带限信号成立，**不能直接搬到六色**。② 纯黑 / 纯白区域（文字、二维码）对高阶方案是病态输入，含这类区域的图应把误差扩散限制在图像区域。③ 这是目前唯一读到的一篇综述，对"分类"问题的回答是: 数学文献只分"连续域粒子法 / 离散误差扩散"两类，工程上的四分法见 [A2] 引言。

#### [A2] arXiv 2304.12152v2 — *Efficient Halftoning via Deep Reinforcement Learning*

- **作者与机构:** Haitian Jiang、Dongliang Xiong、Xiaowen Jiang、Kai Huang（Institute of VLSI Design, Zhejiang University, Hangzhou）；Li Ding、Liang Chen（Apex Microelectronics Co., Ltd., Zhuhai）。致谢提到 Panton… 更正: 致谢对象为 "Aiguo Yin from Pantum Electronics" 与 "Dr. Menghan Xia from Tencent AI Lab"。
- **日期:** IEEE Transactions on Image Processing 预印本（卷期未填）；arXiv v1 2023-04-24，v2 2023-10-13。会议版 HALFTONERS（ICIP 2022, pp. 641–645）是其前期工作。
- **读取状态:** `已读正文（answer_pdf_queries）`。返回页: 1–4、9、12–14；**第 5–8、10–11 页未返回**（方法细节中的梯度估计器、CSSIM 定义式等未读到）。
- **训练数据与监督信号（原文）:** "We evaluate all halftoning methods on the VOC2012 dataset [43] following [23]. ... the remaining 13,758 and 1,683 images are reserved as the training set and the validation set, respectively. All images are converted to grayscale in advance. Note that our formulation can be considered as self-supervised, so it should be easy to collect more label-free continuous-tone images." 另在 DIV2K（800 训练 / 100 测试）上验证泛化。
- **为什么不用监督学习（原文）:** "Preparing the 'ground truth' halftones can be costly or even infeasible. It's extremely expensive to obtain the optimal halftone image due to its NP-hard nature." "Halftoning is an one-to-many mapping problem in essence [23]. Directly using a pixel-wise distance loss like the cross-entropy to optimize this ill-posed problem will actually learn an average image"。
- **RL 形式（原文）:** "State. The environment state s is defined as: s = Concatenate(c, z)"，z 是动态采样的高斯白噪声图; 每个像素一个虚拟 agent，动作即该像素的二值; 奖励 = HVS 滤波后误差度量的负值; "in our formulation, all agents act in just one step, so the halftoning can be done by one NN forward computation." 策略网络: ResNet，16 个残差块、33 层卷积、每层 32 通道，299K 参数。
- **损失（原文）:** "in order to achieve the desirable blue-noise property, we design a novel loss function that suppresses the anisotropy of constant grayscale images' halftones in the frequency domain."（L_AS，w_a = 0.002。）"we find that the structural similarity index measure (SSIM) [19] used in [16] is actually deficient in optimizing halftone, resulting holes in flat areas with tones near 0/1. To address this problem, we suggest optimizing the contrast-weighted SSIM (CSSIM), which weights the SSIM map with the contrast map of the continuous-tone image."
- **多级 / 彩色 / 固定调色板:** 主体是**二值灰度**。多调（multitoning）只是原型: 仍用二值输出模型，按预测值到相邻两级的距离定义概率（式 30）; "the majority of output values gather around the discrete levels. As the number of available levels L increases, finally the CNN learns an identical mapping." "Note that there are extra considerations in the multitoning problem, such as the different blue noise model [55] and the banding artifact [58]. ... It would not be trivial to conduct a systematical study of the multi-level situation. Consequently, we leave them for future work." 彩色半色调列为未来工作; **固定调色板未讨论**。多调原型是沿单一明度轴的 L 级，不是调色板。
- **推理代价（原文，表 III，512×512 Lenna）:** 本方法 299K 参数、28.38 ms（RTX 2080Ti，PyTorch 1.11）; OVED（Ostromoukhov 2001）384 参数、2.36 ms（CPU, C++）; SAED（Chang 2009）435.25 ms（GPU）; DBS 932.49 ms; SAH 162 s。"15x faster than previous structure-aware methods"; "the training converges quickly (about half a day on one consumer GPU)." 2040×2040 的图: "SAED's runtime: 6,915 ms. cGAN's runtime: 2,703 ms. Our runtime: 483 ms."
- **代码:** 返回页面中**未见**代码发布说明或许可证。
- **定量对比（VOC2012 测试集，表 III）:** 本方法 PSNR(Näsänen) 31.642 / PSNR(Gaussian) 37.547 / SSIM 0.1610 / CSSIM 0.9236; OVED 33.052 / 42.795 / 0.0998 / 0.9117; DBS 33.987 / 44.365 / 0.0816 / 0.9055; SAH 31.214 / 38.018 / 0.1380 / 0.9210。即 **Ostromoukhov 的 PSNR 更高，SSIM / CSSIM 更低**（返回页面中没有与 Floyd–Steinberg 的直接对比行）。
- **噪声图类型对比（Fig. 13）:** 高斯、均匀、Gamma、Bernoulli 噪声以及位置编码、蓝噪声抖动阵列、DBS 加网半色调作为输入"噪声"时，"they achieve comparable quantitative quality"; 但 "the position encoding 'noise' used in [20] can only generate periodic textures in the flat areas."
- **与本场景的关系（`inference`）:** ① 不能直接用于六色: 动作空间是二值，改为六色需要自建奖励（例如色彩空间中的 HVS 加权色差）并重新训练。② 28 ms / 512² 的 GPU 推理不适合卡端嵌入式; 2.36 ms 的 Ostromoukhov 仍是 CPU 上的现实选择。③ "SSIM 在接近 0/1 的平坦区产生空洞"提示: 对电子纸上的大面积纯色与文字区，SSIM 不是可靠指标，应看对比度加权或 HVS 加权后的度量。④ 多调扩展在 L 增大时退化为恒等映射，说明"把二值网络改成多级"不是免费的。

#### [A3] arXiv 2601.19117v1 — *Optimized k-means color quantization of digital images in machine-based and human perception-based colorspaces*

- **作者与机构:** Ranjan Maitra；Department of Statistics, Iowa State University, Ames。
- **日期:** arXiv v1，2026-01-27，[eess.IV]。
- **读取状态:** `已读正文（answer_pdf_queries）`。返回页: 1、2、4、8–12、16；**第 3、5–7、13–15 页及附录未返回**。
- **做法:** k-means（Hartigan–Wong 的 OTQT 实现 + k-means++ 初始化）分别在 RGB、CIE-XYZ、CIE-LUV（等价于 CIE-HCL）三个空间做色彩量化，k ∈ {8, 16, 32, 64}，148 张图; 质量用 VIF（Visual Information Fidelity）评估; 白点 D65、2° 视场; XYZ / LUV 各分量先缩放到 [0,1] 再聚类。
- **关键结论（原文）:** "in about half of the cases, k-means color quantization is best in the RGB space, while at other times, and especially for higher quantization levels (k), the CIE-XYZ colorspace is where it usually does better. There are also some cases, especially at lower k, where the best performance is obtained in the CIE-LUV colorspace."
- **为什么不用 PSNR（原文）:** "Performance in color quantization and image compression is usually measured in terms of the Peak-Signal-to-Noise-Ratio (PSNR), but this is not a fair comparison given that the k-means optimization function is a simple calculation on the PSNR, so we instead evaluate performance in terms of the Visual Information Fidelity (VIF)"。
- **与"固定调色板"直接相关的两句（原文）:** "there are two broad sets of approaches: the image-independent methods that use color from a reduced but fixed palette, and adaptive methods that decide on a palette based on the distribution of colors in an image"（引文综述 [10]）; "There are two stages to color quantization, that is, choosing a palette of colors and then mapping the pixels from the original to its quantized image [45]." —— 这**第一次在读到的论文正文里**确认了"调色板固定时只剩像素映射这一步"（原笔记问题 6 里只是 inference）。
- **数值示例（表 1 / 图 4，VIF）:** statlab 图 k = 8 时 RGB 0.500、XYZ 0.589、LUV 0.457; rosehibiscus k = 8 时 0.462 / 0.462 / 0.432，k = 64 时 0.768 / 0.830 / 0.746。
- **未读到:** 代码是否发布; 抖动; 电子纸或限色显示器——返回页面均未提及。
- **与本场景的关系（`inference`）:** ① 本文是"自适应调色板"（k-means），本设备是"图像无关的固定调色板"，所以本文的 k-means 步骤用不上; 有用的是它的结论——**感知空间并不自动优于 RGB**，最近邻映射在哪个空间做，必须用感知度量在实图上比较，不能凭空间名字决定。② k = 8 是文中与本设备（6 色）最接近的档位，此档 RGB 与 XYZ 各有胜负。③ VIF 可作为 PSNR / SSIM 之外的第三个客观指标候选。

#### [A4] arXiv 2605.23065v1 — *Dithering Defense: Adversarial Robustness of Vision Foundation Models via Multi-Level Floyd–Steinberg Dithering*

- **作者与机构:** Yury Belousov、Brian Pulfer、Vitaliy Kinakh、Slava Voloshynovskiy；Department of Computer Science, University of Geneva。
- **日期:** arXiv v1，2026-05-21，[cs.CV]。
- **读取状态:** `已读正文（answer_pdf_queries）`。返回页: 1、3、5; **第 2、4 页未返回**——多级 Floyd–Steinberg 的具体公式（量化级数 K 的取值方式、是否逐通道）在未返回页，**未读到**。
- **用途说明:** 这是一篇对抗鲁棒性论文，多级 FS 抖动是被研究的"输入变换"，不是面向显示的抖动算法。以下只取与量化级数、抖动性质有关的结论。
- **关键结论（原文）:** 评估覆盖 "quantization levels from 2 to 20"; "too few quantization levels (K=2) destroy semantic content along with the perturbation; too many (K=20) let the adversarial signal survive; an intermediate value (K=3) preserves clean accuracy and neutralizes the attack."
- **同样级数下"误差扩散 vs 直接均匀量化"（原文，K = 3）:** "regular quantization achieves 85.85% clean classification accuracy ... whereas FS dithering reaches 91.74% ... a consistent gain of 6–10 percentage points across clean and all attacked conditions." 解释: "The error diffusion mechanism not only produces more visually faithful images ..., but also distributes adversarial perturbation energy across the image in a way that can be effectively smoothed out, whereas regular quantization simply truncates pixel values"。——即对下游的视觉模型，**抖动后的图比同级数量化的图保留更多语义**。
- **低通滤波的作用（原文）:** "FS K = 2 alone yields only 27.52% clean classification accuracy, but adding blur lifts it to 89.25%"——二值抖动图必须经过低通（模糊）才能恢复语义，这与"人眼是低通滤波器"的半色调原理一致。
- **彩色做法（原文）:** "The current scheme applies the same number of quantization levels to all color channels; per-channel levels could exploit the varying sensitivity of different color channels ... Operating in alternative color spaces (e.g., YCbCr) before quantization, using non-uniform level spacing, or introducing controlled randomness into the dithering process are further avenues"。即**各通道同一 K**（推断为逐通道 FS，未返回页未读）; 灰度化加量化 "destroys clean performance"。
- **可微性（原文）:** "Floyd–Steinberg dithering is non-differentiable (the error-diffusion scan is sequential and input-dependent)"。
- **与本场景的关系（`inference`）:** ① 对**机器读图**（摄像头解码二维码、OCR）而言，二值抖动会严重破坏语义; 本设备只有 6 色、无灰阶，二维码与文字区域应**不做抖动**、直接用调色板里最暗与最亮的颜色。② "K = 3–5 最佳"是针对对抗鲁棒性的结论，不能当作视觉质量的依据。③ 实验用的是 DINOv2 / PaliGemma 这类模型，不等于手机二维码解码器，结论只作方向性参考。

#### [A5] arXiv 1211.1572v3 — *Embedding grayscale halftone pictures in QR Codes using Correction Trees*

- **作者与机构:** Jarek Duda；Jagiellonian University, Cracow, Poland。
- **日期:** arXiv v1 2012-11-07，v3 2012-12-02，[cs.IT]。
- **读取状态:** `已读正文（answer_pdf_queries）`。返回页: 1、3–5、7–9、11–16; **第 2、6、10 页未返回**。
- **性质:** 信息论 / 编码论文，**不是**标准 QR 码的实验论文。它提出"约束编码"（constrained coding）: 发送端用 Correction Trees（演化的 ensemble 搜索）找一个码字，使每个像素为黑的概率等于给定灰度图的"grayness" g，同时码字里仍携带数据。
- **关键结论（原文）:** "we create codes resembling given picture - hide information in the freedom of realizing grayness by black and white pixels using halftone technique"; "pixels fixed to white or black have grayness 0 or 1 correspondingly"（固定像素不携带信息，g = 1/2 的像素携带 1 比特）; "pixel of g grayness carries asymptotically h(g) bits of information"（h 为二元熵）; 对 Lena 类图 "the visual aspect may cost only 18% rate reduction."（速率约 0.822。）
- **对现有做法的批评（原文）:** 现有美化码是 "by just flipping some bits of the original code (damaged ECC approach). As the current standards are not optimized for this purpose, the design process uses included redundancy - greatly reducing correction capabilities of such already damaged code"。
- **分辨率要求（原文）:** "codes looking like grayness pictures require rather large resolution, like 150x150 for a face"。
- **可读性评价: 未做。** 返回页面没有任何用手机 / 读码器实测解码率的内容; 它甚至主张 "Characteristic redundant squares in current QR codes to determine direction and orientation are also unnecessary while using Correction Trees"——即设想的是一种**新的二维码**，不是现有 QR 标准。
- **彩色（原文）:** Fig. 6 的 "3bit/pixel color analogs ... levels of three basic colors of RGB picture are treated independently as they would be grayscale levels"——逐通道处理。
- **与本场景的关系（`inference`）:** ① 本方法要求收发双方都换成新编码，**不能用于"任何手机都能扫"的标准二维码**。② 可借鉴的只有容量观点: 中灰区域（g ≈ 1/2）信息容量最高但对比度最低，纯黑 / 纯白模块对比度最高; 若要让二维码区域"带图案"，代价是纠错能力。③ 对本设备最稳妥的做法仍是二维码模块全部取 g = 0 或 1（不抖动）。标准 QR 内嵌半色调图案的工程做法要看 Chu 等 2013 *Halftone QR codes*（本次未读到，见 A.4）。

#### [A6] arXiv 1904.11293v1 — *A color-difference formula for evaluating color pairs with no separation – ΔE_NS*

- **作者与机构:** Fereshteh Mirjalili、Ming Ronnier Luo（浙江大学现代光学仪器国家重点实验室; University of Leeds, School of Design）、Guihua Cui（温州大学）、Jan Morovic（HP Inc., Barcelona）。© 2018 Optical Society of America（开放获取; 期刊名不在返回页面中）。arXiv v1 2019-04-25。
- **读取状态:** `已读正文（answer_pdf_queries）`。返回页: 1–4、7、8、10–14; **第 5、6、9 页与附录未返回**（ΔE_NS 的算例未读）。
- **动机（原文）:** "All color-difference formulas are developed to evaluate color differences for pairs of stimuli with hair-line separation. In printing applications, however, color differences are frequently judged between a pair of samples with no-separation because they are printed adjacent on the same piece of paper."
- **实验:** 1,012 对无分隔（NS）的印刷样品，围绕 11 个 CIE 颜色中心，色差量级 1、2、4、8 CIELAB 单位，19 名观察者，灰度尺法; "Overall, 20,976 visual assessments were conducted in about 300 sessions by 19 observers"。
- **各公式的表现（原文）:** 比较了 CIELAB、CMC、CIEDE2000、CIE94、CAM02-UCS、CAM16-UCS。原始形式（k_L = k_C = k_H = 1）下: "all formulas markedly outperformed the CIELAB and the CMC formula. CIE94 performed the best overall followed by CAM16-UCS, CAM02-UCS and CIEDE2000." 并且 "No significant difference was found between the CAM02-UCS, the CAM16-UCS and the CIEDE2000 formulas according to the F-test."（各公式的 STRESS 数值只在图 6 的柱状图里，文本未给。）观察者间 STRESS 平均 28，"a STRESS value exceeding 35 is typically an indicator of the poor performance of the color-difference formula"。
- **分隔效应的结论（原文）:** "The present results demonstrated that the perceived lightness difference of pairs with NS is larger than the perceived lightness difference of pairs with hair-line separation. ... However, we found that chromaticity (i.e. hue and chroma) difference appears to be less affected by separation." 拟合出的参数因子: "the k_C values were close to 1, ranging from 0.82 to 0.93, while the k_L values were always less than 1." 以及: "This suggests that separation has a great impact on color-difference perception and there is not much difference between color-difference perception of surface and self-luminous colors with NS."
- **ΔE_NS 公式:** 在 CIEDE2000 上把明度项除以 D_L = 0.08·ΔE00 + 0.27（式 10，其余项不变）; 适用范围 "color-difference magnitudes smaller than 9.1 CIEDE2000 units"; ΔE00 > 9.1 时的反向效应 "further experiment is required to verify the latter conclusion."
- **CIEDE2000 的来历（原文，[A6][A7] 一致）:** 2001 年由 Luo、Cui、Rigg 结合 BFD、RIT-DuPont、Leeds、Witt 四套数据提出（Color Research & Application 26(5):340–350）。
- **代码:** 返回页面未提及。
- **与本场景的关系（`inference`）:** ① 抖动图里相邻像素正好是"无分隔"条件——本文的实验条件比 CIEDE2000 的原始标定条件更接近本设备的实际观看方式。② 结论"无分隔时明度差被放大、色度 / 色相差几乎不受影响"意味着: 评估六色调色板与抖动结果时，**明度匹配应比色相 / 彩度匹配权重更高**。③ 六色调色板相邻色之间的色差很可能远大于 9.1 ΔE00，超出 ΔE_NS（以及大多数小色差数据集）的验证范围，公式在大色差处的外推不可信。④ 本文未在数值上判定 CAM16-UCS 与 CIEDE2000 的高下（F 检验无显著差异）。

#### [A7] arXiv 2606.05255v1 — *Oklch+: A Three-Parameter Extension of Oklab for Improved Color Difference Prediction*

- **作者与机构:** Naoyuki Uchida（Independent Researcher，独立研究者，单作者）。arXiv v1 2026-06-03，[eess.IV]。**未经同行评审的预印本**; 作者声明使用 Claude 作为写作助手。
- **读取状态:** `已读正文（answer_pdf_queries）`。返回页: 1–19（基本完整）。
- **动机（原文）:** "Oklab and its cylindrical representation Oklch are widely adopted in interpolation and design workflows as perceptually motivated color spaces, but their color difference prediction accuracy falls short of CIEDE2000." 原因: "appearance uniformity does not guarantee discrimination uniformity."
- **方法:** 在 Oklab 的圆柱坐标上做两步压缩后取欧氏距离——L′ = L^0.73，C′ = C^0.87 / (C^0.87 + 0.34^0.87)，h′ = h，a′ = C′·cos h，b′ = C′·sin h，ΔE = √(ΔL′² + Δa′² + Δb′²)。三个参数 (α, n, σ) = (0.73, 0.87, 0.34) 用 Nelder–Mead 在 COMBVD 上按 STRESS 优化。
- **数据集:** COMBVD，3,813 对"阈上"色差，含六个子集: BFD-P D65（2,028 对）、BFD-P C（200）、BFD-P M（548）、WITT（418）、LEEDS（307）、RIT-DuPont（312）。
- **总体结果（原文，表 2）:** "Oklch+ achieves STRESS = 29.09, closely matching CIEDE2000 (29.13; difference = 0.04), using only three parameters ... compared to approximately 17 for CIEDE2000." Oklab 为 47.35（明显更差）; 两参数基线 Power-LC 29.99; HELMLAB 22.48（72 个参数，归一化方式不同，"not directly comparable"）。
- **分子集（表 3，STRESS; Oklab / Oklch+ / CIEDE2000）:** D65 51.45 / 23.96 / 24.12; C 41.69 / 28.11 / 28.87; M 42.22 / 34.29 / 35.05; LEEDS 45.01 / 24.27 / 19.28; RIT-DuPont 31.76 / 25.16 / 19.49; WITT 45.15 / 34.05 / 30.27。原文: "On BFD-P D65, C, and M, Oklch+ outperforms CIEDE2000. On LEEDS, RIT-DuPont, and WITT, CIEDE2000 retains a clear advantage, suggesting that hue- and chroma-weighting functions capture aspects of discrimination not addressed by the present three-parameter model."
- **按主导属性（表 4，STRESS; CIEDE2000 / Oklab / Oklch+）:** 明度主导（142 对）31.29 / 28.33 / 26.97; 彩度主导（122 对）23.70 / 29.61 / 27.13; 色相主导（122 对）17.66 / 28.68 / 22.68。原文: "On chroma- and hue-dominant pairs, CIEDE2000 retains a clear advantage"。作者提醒各层样本量小，"not ... for definitive sub-group conclusions"。
- **留出验证（表 5，BFD-P D65 2,028 对）:** Oklch+ 26.14，Oklab 51.45，CIEDE2000 24.12。
- **局限（原文）:** "The primary limitation is the chromaticity distribution of COMBVD (99.2% of pairs have C < 0.20)." "empirical validation with observer-rated discrimination data in the high-chroma region remains future work."
- **CAM16-UCS:** 本文**没有**在 COMBVD 上给出 CAM16-UCS 的 STRESS; CAM16-UCS 只在一次辅助实验里充当参考 ΔV。
- **代码:** "The Python scripts for parameter optimization and STRESS evaluation are available from the corresponding author upon reasonable request."（非公开仓库。）
- **与本场景的关系（`inference`）:** ① 固定调色板的最近邻映射与误差扩散都需要"在某空间里直接算欧氏距离"; Oklch+ 提供了一个 3 参数、可解析求逆、与 CIEDE2000 相当的欧氏度量，比逐对算 CIEDE2000 更适合查表 / 预计算。② 但数据几乎都是低彩度（C < 0.20），而六色电子墨水调色板含高饱和原色，该区域**没有验证**; 单作者预印本，结论待复核。③ 对"哪个色差公式更符合人眼"的回答（综合 [A6][A7]）: **CIEDE2000 与 CAM16-UCS / CAM02-UCS 在统计上分不出高下**（[A6] F 检验）; CIEDE2000 在色相 / 彩度主导的差异上仍最好（[A7]）; Oklab 原版的色差预测明显落后于 CIEDE2000（[A7]）; 明度主导的差异上 Oklab 系反而略好（[A7]）——这与 [A6]"无分隔时明度差更重要"一起，支持**明度优先**的选色策略。

#### [A8] arXiv 2202.04986v2 — *Enhanced Digital Halftoning via Weighted Sigma-Delta Modulation*

- **作者与机构:** Felix Krahmer、Anna Veselovska; Technical University of Munich。arXiv v2 2022-02-15，[math.NA]; 期刊版 SIAM Journal on Imaging Sciences 16(3):1727–1761, 2023（据 [A1] 的参考文献 [37]）。
- **读取状态:** `已读正文（answer_pdf_queries）`。返回页: 1–4、6、12、15、16、18、23、26–30、33、34; **第 5、7–11、13、14、17、19–22、24、25、31、32 页未返回**（命题证明、表 2、重标度的实验细节未读）。
- **与 Ostromoukhov 的关系（原文）——这是本次对"系数按什么索引"的唯一第三方描述:** "More recently, it was discovered in [11] that the Floyd-Steinberg algorithm can give rise to disturbing patterns at certain gray values. As a solution, the paper proposes a modified error diffusion algorithm with distribution masks dynamically chosen as a function of the gray value."（[11] = Ostromoukhov 2001。）即 **Ostromoukhov 的系数按输入灰度值索引**; 对比之下 Floyd–Steinberg 及其扩展的系数 "are not varying spatially or as a function of the gray value"。图 8 的说明把该方法记作 "Dyn-Fs is the scheme with dynamic filters, [11]"，即它参加了 FSIM 对比，**但各方案的数值只在图里，返回文本没有给出**。
- **一阶方案的权重常数（表 1，原文）:** Row-by-row（权重只在正左与正下: 0 1 / 0 0）C_W = 1; Floyd–Steinberg（7/16、3/16、5/16、1/16）C_W = √106/16 ≈ 0.65; Shiau–Fan（矩阵 0 0 0 0 / 8/16 1/16 1/16 2/16 / 4/16 0）C_W = √65/16 ≈ 0.5; 两方向平均（0 1/2 / 1/2 0）1/√2 ≈ 0.71; Optimal-2（7/10、3/10）1/√5 ≈ 0.45; Optimal-4 1/√26 ≈ 0.19。——这里**第一次读到 Shiau–Fan 核的完整数值**（各元素相对当前像素的行列位置需对照原文图 4; 文本排版不能确定哪一列在正下方）。
- **理论最优 ≠ 视觉最优（原文）:** "this improvement is not reflected in an improved visual quality of the halftoned image as quantified by the similarity index FSIM. In that sense, this example illustrates the discrepancy between sampling theory and halftoning practice; the supremum norm is not an ideal measure for visual quality." 具体地，"the 1st-order Opt-4 scheme shows exceptionally good performance in terms of the supremum norm for quantizing bandlimited signals, for digital image halftoning it is outperformed by simple averaging."
- **稳定性与重标度（原文）:** "Stability, however, is guaranteed for second-order schemes only when the signal amplitude is bounded"; 对二阶方案 2nd-SD，"We accomodate for this limitation by rescaling the images with the factor 0.999; this has basically no effect on the perceived image, yet ensures stability."（算法 2 中二阶方案的稳定常数 C = 0.999，其余为 1。）状态变量初值取 [−0.9, 0.9] 上的均匀分布。
- **彩色处理（原文）:** 逐通道。"Then, for each color channel one constructs a 1-bit array using a weighted Σ∆ scheme." 先做一个锐化映射 I = sharp(2·I_dbl − 1.15)，"This sharpening step is introduced to improve the color fidelity of the halftoned image." 结果 "there is almost no difference in the results obtained for gray-scale and color images."
- **FSIM 结果（原文，50 张 1920×1280 的图）:** "Among the 1st-order techniques, the simple average 1st-A performs the best in terms of FSIM, closely followed by the Shiau-Fan halftoning technique. Images with the smallest similarities are produced by the row-by-row scheme"; "we encounter the best performance among all weighted Σ∆ scheme for the 2nd-order scheme 2nd-SD. The second best result is produced by the reinforced Shiau-Fan scheme S-Fan-12 of mixed order." 单例: 1st-A 的 FSIM 0.9427，2nd-SD 0.9511。**Floyd–Steinberg 与 Ostromoukhov 在一阶方案中的名次、以及与二阶方案的数值差，返回文本未给出。**
- **为什么选 FSIM（原文）:** "the drastically different patterns pose a particular challenge to such indices and some of them do not capture the similarities, seeing the reference image and the halftoned image as two entirely different images. In line with the study of Pang et al. [21], we find that ... the Feature Similarity Index ... (FSIM) [26] ... is particularly successful in capturing the quality of halftoned images"。
- **蓝噪声 / 频谱:** 返回页面未讨论径向平均功率谱或各向异性。多级 / 调色板: 未讨论。
- **与本场景的关系（`inference`）:** ① 结合主代理已取到的摘要（系数在"关键强度级别"选取并插值）与本句，Ostromoukhov 2001 的索引量可确定为**输入灰度级**; 具体关键级别的个数与系数表数值仍未读到原始论文。② 即使有 HVS 低通模型的理论保证，也不等于视觉质量——本设备必须在屏上实看，并以 FSIM / CSSIM 之类的指标为辅。③ 该文彩色做法是逐通道加锐化，没有调色板概念，不能直接用于六色。

（A.1 待续: 后续论文记录追加在本节末尾。）
