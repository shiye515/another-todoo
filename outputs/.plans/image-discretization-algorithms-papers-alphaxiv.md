# 论文研究重做（alphaXiv）+ 检索替代接口

- **日期:** 2026-12-01
- **背景:** 用户于 2026-12-01 重新配置了 alphaXiv MCP，并要求论文研究重做一次。此前两份论文笔记（`papers-dithering.md`、`papers-pixelation.md`）只有书目和少量网页正文，论文摘要与正文基本没读到。子代理的 `WebSearch` 已被证实限流严重（常返回无链接的"记忆文本"），所以这次不用它。

## A. alphaXiv 论文研究（T1c、T2c）

### 工具

- `mcp__alphaxiv__discover_papers`：发现论文，返回 arXiv ID 与摘要。对 2015 年以前、不在 arXiv 上的经典论文覆盖差。
- `mcp__alphaxiv__answer_pdf_queries`：读论文。`paper` 参数可以传 arXiv ID（如 `2406.12760`）、alphaXiv / Semantic Scholar 页面 URL、PDF URL 或**精确标题**。对同一篇论文的所有问题放进**一次**调用的 `queries` 数组。经典论文的标题在索引里可能查不到；查不到就改用 Semantic Scholar 页面 URL 或跳过，**不要用同一标题重试**。
- `mcp__alphaxiv__get_paper_content`：返回 AI 生成的结构化报告。一般优先用 `answer_pdf_queries`。
- **如果这些工具不在你的工具列表里：立即停止并回复"alphaXiv 工具不可见"，不要改用其他方式。**
- 非 arXiv 论文的摘要可用一次 `Bash` 批量取：OpenAlex `https://api.openalex.org/works/doi:<DOI>`（摘要在 `abstract_inverted_index` 里，需要按位置重排）；Crossref `https://api.crossref.org/works/<DOI>`（`message.abstract`）。Semantic Scholar 匿名接口常返回 429。
- 主代理已经取到摘要或书目的论文见 `outputs/.drafts/image-discretization-algorithms-local-checks/fetch_paper_abstracts.log`，不要重复取。

### 预算（硬约束）

- 最多 **22 次工具调用**：`discover_papers` ≤ 7 次，`answer_pdf_queries` / `get_paper_content` ≤ 11 次，写入 ≤ 4 次。
- 每读完 3 篇就把笔记写入文件，不要攒到最后。
- 预算用完或收益递减时收尾：补全 Coverage Status，写明哪些论文读了正文、哪些只有摘要。

### 每篇论文的记录格式

arXiv ID 或 DOI、标题（原文）、作者与机构、发表日期、读取状态（`已读正文（answer_pdf_queries）` / `仅摘要（API）` / `仅书目`）、关键结论的**原文短引用**、与"固定六色调色板 + 528×792 + 无灰阶 + 含文字 / 二维码"场景的关系（标 `inference`）。

### 已确认的文献线索

书目已由主代理或前一 researcher 核实：

- Ostromoukhov 2001，"A simple and efficient error-diffusion algorithm"，DOI `10.1145/383259.383326`。不在 alphaXiv 索引（两种标题都试过），无开放获取 PDF。摘要已取到：系数对应"关键强度级别"选取，并在整个强度级别范围内插值。
- Chang、Alain、Ostromoukhov 2009，"Structure-aware error diffusion"，DOI `10.1145/1618452.1618508`。摘要已取到。
- Ulichney 1993（void-and-cluster）DOI `10.1117/12.152707`；Knuth 1987（dot diffusion）DOI `10.1145/35039.35040`；Mitsa & Parker 1992 DOI `10.1364/josaa.9.001920`。摘要或书目已取到。
- Kopf、Shamir、Peers 2013，"Content-Adaptive Image Downscaling"，ACM TOG 32(6)；作者主页 `https://johanneskopf.de/publications/downscaling/`。
- Öztireli & Gross 2015，"Perceptually based downscaling of images"，DOI `10.1145/2766891`；开放获取 PDF `https://doi.org/10.17863/cam.47231`。
- Weber 等 2016，"Rapid, detail-preserving image downscaling"，DOI `10.1145/2980179.2980239`。摘要已取到。
- Han 等 2018，"Deep unsupervised pixelization"，DOI `10.1145/3272127.3275082`。摘要已取到；arXiv 版本待查。
- Gerstner 等 2013，"Pixelated image abstraction with integrated user constraints"，DOI `10.1016/j.cag.2012.12.007`。仅书目。它与 Germer 等 2020 的 "Pixelated Image Abstraction" **不是同一篇**。
- alphaXiv 已发现（直接用 ID 读）：`2406.12760` "The Mathematics of Dots and Pixels: On the Theoretical Foundations of Image Halftoning"（2024 综述）；`2304.12152` "Efficient Halftoning via Deep Reinforcement Learning"；`1508.05373` "Dot-Diffused Halftoning with Improved Homogeneity"；`2202.04986` "Enhanced Digital Halftoning via Weighted Sigma-Delta Modulation"；`2402.16447` "Distortion-Controlled Dithering with Reduced Recompression Rate"。

### T1c（写入 `outputs/.drafts/image-discretization-algorithms-research-papers-dithering.md`，新增"alphaXiv 重做"部分，保留原内容与编号）

1. **读 `2406.12760`**，问：(a) 它如何分类半色调方法（误差扩散 / 有序抖动 / 迭代 / 学习型）；(b) 它如何描述带可变系数的误差扩散（Ostromoukhov 2001）——系数按什么选取、按什么索引；(c) 有没有讨论在 gamma 编码空间还是线性空间做量化与扩散，以及彩色 / 多通道情形；(d) 蓝噪声的定义与评价指标。
2. **读 `2304.12152`**，问：训练数据与监督信号；是否支持多级 / 彩色 / 固定调色板；推理代价；有无代码。
3. **discover**（difficulty 5）："color quantization limited palette multi-color display dithering electrophoretic e-paper"，读最相关的 2 篇，问：面向多色 / 六色电子纸的图像处理流程、实测色度、抖动方法、客观评价。
4. **discover**："halftone QR code" 与 "readability preserving halftoning"，读 1 篇。
5. **discover**："color difference formula perceptual uniformity evaluation CIEDE2000 CAM16-UCS"，读 1 篇，问：哪个色差公式在什么条件下更符合人眼感知。
6. **discover**："ordered dithering arbitrary palette threshold matrix"，读 1 篇（若有）。
7. 时间允许：读 `2202.04986` 与 `1508.05373` 各 1 次，问与 Floyd–Steinberg / Ostromoukhov 的对比结论；对 Chang 2009 尝试用 DOI URL 或 Semantic Scholar 页面读正文，问查表索引如何定义、阈值调制与系数变化的形式。

最后更新**算法速查表**。

### T2c（写入 `outputs/.drafts/image-discretization-algorithms-research-papers-pixelation.md`，新增"alphaXiv 重做"部分，保留原内容与编号）

1. **读 Kopf 2013**：先试精确标题 "Content-Adaptive Image Downscaling"；不行就用 `WebFetch` 打开作者主页只问 PDF 链接，再把 PDF URL 传给 `answer_pdf_queries`。问：核的形式、优化目标、约束、复杂度、论文中的像素画（pixel art）应用、论文自述的局限。
2. **读 Öztireli & Gross 2015**（PDF URL `https://doi.org/10.17863/cam.47231`），问：感知模型、方法步骤、与 Kopf 2013 及 Lanczos 的比较结论、复杂度。
3. **读 Weber 2016**（试 DOI URL 或精确标题），问：滤波权重如何定义、GPU 实时性、用户研究的结论。
4. **discover**（difficulty 5）："pixel art generation"、"pixelization of images"、"pixel art diffusion model"，各读最相关的 1–2 篇（优先 2020 年以后，包含 "SD-πXL"）。问：是否需要成对数据；是否支持固定调色板或量化到 N 色；如何保证像素网格对齐与锐利边缘；有无代码与权重；许可证。
5. **读 Han 2018**（先 discover 找 arXiv 版），问：三个网络阶段各自的作用、训练数据、是否限制调色板。
6. **discover**："image downscaling anti-aliasing resampling filter comparison"，读 1 篇，回答缩小图像时面积平均、Lanczos、双三次的取舍。
7. **discover**："Pixelated Image Abstraction"（Germer，2020），读 1 篇（若有开放版本）；Gerstner 2013 仅记录书目。
8. 时间允许：discover "portrait pixelization abstraction" 读 1 篇；"structure-preserving image resizing saliency" 读 1 篇。

最后更新**方法速查表**。

## B. 检索替代接口（T4b、T5b 用）

- **专利批量检索**（2026-12-01 已验证可用）：`curl -sL -A "Mozilla/5.0" "https://patents.google.com/xhr/query?url=<URL 编码的查询串>&exp="` 返回 JSON：`results.total_num_results`、`results.cluster[0].result[].patent.{publication_number,title,assignee,priority_date,...}`。查询串示例：`q=("error diffusion")&assignee="E Ink Corporation"`、`q=(像素化 图像 风格化)&country=CN`、`q=("pixel art")`。用一次 `Bash` 跑多条查询，只打印号码 / 标题 / 受让人 / 优先权日；然后只对要收录的专利用 `WebFetch` 打开 `https://patents.google.com/patent/<号码>/en`，核实摘要与法律状态。已见线索（**只是搜索结果，没有打开核实**）：US8456414B2 "Gamma adjustment with error diffusion for electrophoretic displays"（Sipix Imaging，优先权 2008-08-01）；US20240061303A1（E Ink，2014-09-26，Color sets for low resolution dithering）；AU2022200251A1 "Method and apparatus for rendering color images"（E Ink，2017-03-06）。
- **Hacker News 讨论**：`https://hn.algolia.com/api/v1/search?query=<词>&tags=story&hitsPerPage=10` 返回 JSON（`title`、`url`、`objectID`、`points`、`num_comments`）；评论树用 `https://hn.algolia.com/api/v1/items/<objectID>`。已见线索：44212446 "Convert photos to Atkinson dithering"（438 分）、40739710 "Atkinson Dithering (2021)"（236 分）、34052253 "Pixel Accurate Atkinson Dithering for Images in HTML"。
- **不要用**：DuckDuckGo（返回 202，被拦）、Reddit 的 JSON 接口（403）、Bing 的中文查询（结果不可用）。
- `WebSearch` 每个任务最多 6 次；返回无链接的文本即视为限流并弃用。知乎、B站、吾爱破解、看雪等中文站点：直接打开已知 URL 或用 `WebSearch`；打不开就如实记录。
