# 研究笔记 T2：学术论文 · 空间离散与像素艺术化（降采样 / 内容自适应 / 学习型像素化）

- 项目：image-discretization-algorithms
- 角色：researcher
- 日期：2026-11-30 开始检索；2026-12-01 写入本快照
- 状态：**部分完成（因额度中断，等待续作）**
- 最终用途：主代理据此撰写中文调研报告 `docs/image-discretization-algorithms.md`。读者是要在 macOS / iOS App（Swift）里实现这些算法的开发者。目标设备：528×792 六色电子纸（黑 / 白 / 黄 / 红 / 蓝 / 绿），无灰阶，静态显示。

> **本快照的范围**：只写本次**实际打开过**的页面里读到的内容。没打开过的一律放在 §1.3「待核实线索」，不得引用。检索在第 4 轮工具调用后被额度中断，**6 个问题中没有一个达到 `done`**；证据表只有 5 条，远低于简报建议的 12–25 条。

## 读取标记与断言标记说明

读取状态：

- `已读全文（HTML）`：本次实际打开了全文页面。
- `已读摘要/元数据`：本次只打开到摘要或书目元数据。
- `PDF 全文未读（仅摘要 / 元数据）`：只有 PDF，遵守简报未抓取。
- `存在但未读取`：URL 打不开（404 / 被拦截 / 需登录 / 限流）。

提取方式（影响可信度，请主代理注意）：

- `逐字`：页面正文由 webReader 直接返回，引文是原文。
- `摘要器读出`：页面由 WebFetch 打开，内容经其内置摘要模型提取后转述；引号内是摘要器报告的原文短引。**其中的数字和章节号建议主代理在续作时对原文复核。**

断言标记：未标注 = 直接读到的断言；`inference` = 多源推断；`未解决` = 没查到。

---

## 0. 先读：对简报的事实更正与工具警告

1. **Kopf 等 2013 的标题与作者**：简报写的 "Kopf、Shamir、Peleg 'Content-Aware Image Downscaling'" 有两处不符。作者主页给出的标题是 **"Content-Adaptive Image Downscaling"**（Adaptive 而非 Aware），第三作者是 **Pieter Peers**（不是 Peleg）。BibTeX 原文：`author = {Johannes Kopf and Ariel Shamir and Pieter Peers}`，`journal = {ACM Transactions on Graphics (Proceedings of SIGGRAPH Asia 2013)}`，`volume = {32}`, `number = {6}` [1]。
2. **Weber 等 2016 的作者**：Nicolas Weber、Michael Wächter、Sandra C. Amend、Stefan Guthe、Michael Goesele；官方实现 **DPID** 以 BSD-3-Clause 开源 [2][3]。
3. **简报中三个条目的作者 / 标题本次未能核实**，搜索结果提示可能有出入，见 §1.3 的 L4–L7、L9：
   - "Shih 等 'Pixelization and Abstraction of Portraits'（ACM TOG）"——搜索称在 TOG 中没有这个确切标题；邻近结果是 Gerstner 等的 NPAR 2012 论文和 Shang 等 2021 年的 *Computers & Graphics* 论文。
   - "Han 等 'Deep Unsupervised Pixelization'"——搜索给出的前三位作者是 Chengze Li、Xueting Liu、Tien-Tsin Wong，Han 出现在靠后的合著者位置。
   - "Germer 等 'Pixelated Image Abstraction'（2020）"——对应查询被限流，没有得到任何可核实的 URL。
4. **工具警告（续作时必须遵守）**：`WebSearch` 被限流时会返回"凭记忆"的内容，且没有任何链接（结果末尾写 `No links found`）。本次已证实其中至少一处是错的：它给出的 Weber 论文 DOI `10.1145/2980179.2982433` 实际指向另一篇论文（见 U4）。**凡结果里出现 rate limit / No links found 的，一律不得采用。**

---

## 1. 证据

### 1.1 证据表（已实际打开并核实）

| # | 来源 | URL | 关键断言 | 类型 | 置信度 | 读取状态 |
|---|------|-----|----------|------|--------|----------|
| 1 | Kopf, Shamir, Peers. "Content-Adaptive Image Downscaling". ACM TOG 32(6)，SIGGRAPH Asia 2013（作者主页项目页） | https://johanneskopf.de/publications/downscaling/ | 优化降采样核的形状与位置以对齐局部图像特征；核是空间高斯与颜色高斯的双边组合，形成从平滑到保边缘/细节的连续谱；目标是找一张能很好重建输入的输出图像，用约束版 EM 做迭代最大似然优化；结果更锐利且无振铃；可把矢量图转成像素画，保持线性特征锐利且连通。主页只链接论文 PDF、补充材料、伪代码 PDF，未列代码 / 数据 / 视频 | primary | high | 打开成功（WebFetch 与 webReader 各一次）；摘要与 BibTeX `逐字`；论文 **PDF 全文未读（仅摘要 / 元数据）** |
| 2 | Weber, Wächter, Amend, Guthe, Goesele. "Rapid, Detail-Preserving Image Downscaling"（SIGGRAPH Asia 2016）官方代码仓库 dpid | https://github.com/mergian/dpid | 实现该论文；有 CUDA 与 MATLAB 两版；CUDA 版需 CMake 2.8、CUDA 6.0、OpenCV 3.x、GPU compute capability ≥ 3.0（Kepler）；MATLAB 版无外部依赖；许可证 BSD-3-Clause；README 不含算法说明、参数、局限、计时 | primary | high（存在性、许可证、依赖）；其余 `摘要器读出` | 打开成功；README 读到；**论文全文未读** |
| 3 | 同上论文的第一作者项目页 | https://www.mergian.de/2016/siggraphasia-dpid | 确认标题与五位作者；出处 ACM TOG / SIGGRAPH Asia；页面无摘要、无运行时间、无局限；链接到 ACM 条目（id 2980239）、补充材料目录、源码仓库 | primary | high | 打开成功；`摘要器读出`；页面本身无摘要 |
| 4 | Binninger, Sorkine-Hornung. "SD-πXL: Generating Low-Resolution Quantized Imagery via Score Distillation". arXiv 2410.06236v1，SIGGRAPH Asia 2024 conference track（arXiv API 元数据） | http://export.arxiv.org/api/query?search_query=ti:%22Score%20Distillation%22%20AND%20abs:Quantized&max_results=5 | 用分数蒸馏采样 + 可微图像生成器生成量化图像（像素画等）；用户可给 prompt、可选的空间条件图、输出尺寸、n 色调色板；生成器在 H×W×n 张量上工作，softmax 凸组合，Gumbel-softmax 重参数化得到清晰像素画；可把输入图转成低分辨率量化版并保留语义；摘要称实验 "consistently outperforming the current state-of-the-art"；应用于积木马赛克、串珠、刺绣设计 | primary | high（元数据与摘要） | 打开成功；`已读摘要/元数据` |
| 5 | 同上，arXiv HTML 全文（含补充材料章节） | https://arxiv.org/html/2410.06236v1 | 逐图优化、无需训练；SDXL 骨干 + LSDS 损失；6000–10000 步；RTX 4090 上约 1.5–2.5 小时一张；调色板可由用户给定，argmax 输出严格遵守调色板；自述局限见 §2.4。详见 §2 Q4 | primary | medium–high | 打开成功；`已读全文（HTML）`，但全部内容为 `摘要器读出` |

### 1.2 URL 打开记录（本次实际打开过的全部 URL）

| 编号 | URL | 打开结果 | 说明 |
|------|-----|----------|------|
| U1 | https://johanneskopf.de/publications/downscaling/ | 成功 | 两种工具各打开一次，结果一致 [1] |
| U2 | https://dl.acm.org/doi/10.1145/2508363.25083869 | **404** | 我凭记忆猜的 DOI。**不可引用**；Kopf 论文的真实 DOI 本次未核实 |
| U3 | https://dl.acm.org/doi/10.1145/2816795.2818102 | **被拦截** | ACM DL 只返回 cookie / 登录外壳页，没有任何论文内容。该 DOI 是否属于 Öztireli 论文**未能确认** |
| U4 | https://dl.acm.org/doi/10.1145/2980179.2982433 | 成功，但**不是目标论文** | 页面是 Kevin Wampler, "Fast and reliable example-based mesh IK for stylized deformations", ACM TOG 35(6), Article 235, 2016-12-05。限流中的搜索工具曾把此 DOI 说成 Weber 论文的 DOI，是错的 |
| U5 | https://api.semanticscholar.org/graph/v1/paper/search?query=…&limit=3或5&fields=title,authors,venue,year,abstract,externalIds,openAccessPdf | **HTTP 429**（4 个查询全部失败） | 查询词：Perceptually based image downscaling；Rapid Detail-Preserving Image Downscaling；Pixelated image abstraction；Deep Unsupervised Pixelization |
| U6 | https://dblp.org/search/publ/api?q=Perceptually%20based%20image%20downscaling&format=json&h=5 | **被拦截** | 返回 Anubis 反机器人验证页 |
| U7 | http://export.arxiv.org/api/query?search_query=ti:%22Score%20Distillation%22%20AND%20abs:Quantized&max_results=5 | 成功 | 返回 1 条，无错误 [4] |
| U8 | https://arxiv.org/html/2410.06236v1 | 成功 | 全文 [5] |
| U9 | https://github.com/mergian/dpid | 成功 | README [2] |
| U10 | https://www.mergian.de/2016/siggraphasia-dpid | 成功 | 元数据 [3] |

### 1.3 待核实线索（**均未打开，不得引用，不得描述内容**）

| 编号 | 线索 | URL / 标识 | 线索来源与可信度 |
|------|------|-------------|------------------|
| L1 | Öztireli & Gross 的降采样论文：搜索称作者 A. Cengiz Öztireli、Markus Gross，SIGGRAPH Asia 2015 / ACM TOG 34(6) Article 212，DOI `10.1145/2816795.2818101`；称优化有闭式解、可实时；PDF 在 Öztireli 的 UCL 主页（未给 URL） | https://dl.acm.org/doi/10.1145/2816795.2818101 | 搜索摘要。**搜索工具自己声明未核对 DOI 与卷期**；标题在结果里被写成 "Perceptually based downscaling of images"，与简报的 "Perceptually based Image Downscaling" 不一致 |
| L2 | Weber 等 2016 的其余入口：ACM DL；TU Darmstadt 书目记录；补充材料目录；视频 | https://dl.acm.org/doi/10.1145/2980179.2980239 ； https://tubiblio.ulb.tu-darmstadt.de/82895 ； https://download.hrz.tu-darmstadt.de/media/FB20/GCC/dpid/ ； https://www.youtube.com/watch?v=3I-aJIt7gfI | ACM DL 的 DOI 与 TUbiblio、视频来自搜索摘要；补充材料目录来自作者页 [3]。作者页与 README 都指向 ACM id `2980239`，可佐证 id，但 DOI 字符串本身未核实 |
| L3 | Kopf 等 2013 的 PDF、伪代码 PDF、补充材料 | https://johanneskopf.de/publications/downscaling/paper/downscaling.pdf ； …/paper/pseudocode.pdf ； …/supplementary/index.html | 由主页相对链接推得 [1]。PDF 按简报不抓取；伪代码 PDF 对实现者可能最有用，但未读 |
| L4 | Gerstner 等， "Pixelated image abstraction"，NPAR 2012；项目页 | https://dl.acm.org/doi/10.5555/2330147.2330154 ； https://cragl.cs.gmu.edu/pixelate | 搜索摘要，未确认 |
| L5 | Gerstner 等， "Pixelated Image Abstraction with Integrated User Constraints"（期刊版，搜索称 TOG 2013） | http://www.nealen.net/papers/pixelated_image_abstraction-journal.pdf | 搜索摘要，未确认；是 PDF，不抓取 |
| L6 | Germer 等， "Pixelated Image Abstraction"（简报称 2020） | 无 | 只有被限流的搜索"凭记忆"提到，**没有得到任何可核实的 URL**。需重新检索；在拿到 URL 之前按戒律不应在报告中提及 |
| L7 | Shang 等， "Automatic portrait image pixelization"，Computers & Graphics 2021 | https://www.sciencedirect.com/science/article/abs/pii/S009784932100008X | 搜索摘要，未确认。可能是简报所说 "Shih 等 portraits" 的真正对应，也可能是另一篇 |
| L8 | Berger 等， "Style and abstraction in portrait sketching"，TOG 2013；以及 "Stylization and abstraction of photographs" | https://dl.acm.org/doi/abs/10.1145/2461912.2461964 ； https://dl.acm.org/doi/10.1145/566654.566650 | 搜索给出的邻近结果，相关性未知 |
| L9 | "Deep Unsupervised Pixelization"：搜索称 ACM TOG 37(6) Article 243，DOI `10.1145/3272127.3275040`；作者列为 Chengze Li、Xueting Liu、Tien-Tsin Wong（另提及 Xinjie Tan、Guoqiang Han）；项目页；未发现官方 GitHub | https://www.cse.cuhk.edu.hk/~ttwong/papers/pixelization/pixelization.html | 搜索摘要，搜索自述项目页"未确认"。SD-πXL 把 "Deep Unsupervised Pixelization (DUP)" 列为基线 [5]，可佐证该方法存在，但其作者与出处仍未核实 |
| L10 | Wu 等， "Make Your Own Sprites: Aliasing-Aware and Cell-Controllable Pixelization"，SIGGRAPH Asia 2022；代码 | https://github.com/WuZongWei6/Pixelization | 来自搜索摘要；SD-πXL 把 "Make Your Own Sprites (MYOS)" 列为基线 [5]。标题中的 Aliasing-Aware 与 Q5 / Q6 直接相关 |
| L11 | SD-πXL 代码仓库 | https://github.com/AlexandreBinninger/SD-piXL | 论文正文给出 [5]；未打开，**许可证未核实** |
| L12 | VectorFusion（SD-πXL 的基线之一 [5]） | 无 | 需检索 |
| L13 | SIGGRAPH Asia 2016 Technical Papers 开放获取列表 | https://www.siggraph.org/sites/default/files/siggraph-asia-2016-technical-papers-open-access.html | 搜索摘要，未确认 |

---

## 2. 研究发现（按 6 个问题分节）

### Q1 降采样基础与混叠 —— 状态：**未开始（needs follow-up）**

- 本次**没有任何已核实条目**。box / area 平均、bilinear、Lanczos、Mitchell–Netravali 的出处与取舍、"缩小图像应当用面积平均类滤波"的依据、先量化再降采样与先降采样再量化的顺序差异，均未检索。
- 与本问题沾边、且确实读到的只有两条：
  - [1] Kopf 等摘要把"振铃（ringing）"当作此前降采样算法的缺陷之一，并称自己的结果 "remain crisper without suffering from ringing artifacts"。`逐字`
  - [5] SD-πXL 把 "nearest-neighbor interpolation" 列为对比基线之一。`inference`：最近邻下采样在像素化文献里被当作朴素基线；但对比的数值结果本次未提取。

### Q2 内容自适应 / 边缘保持降采样 —— 状态：**部分完成（needs follow-up）**

**Kopf, Shamir, Peers 2013，"Content-Adaptive Image Downscaling"** [1]（`逐字`，仅摘要）

- 核心思想："optimize the shape and locations of the downsampling kernels to better align with local image features"。
- 核的构造："a bilateral combination of two Gaussian kernels defined over space and color, respectively"，由此得到 "a continuum ranging from smoothing to edge/detail preserving kernels driven by image content"。
- 优化目标："finding an output image from which the input can be well reconstructed"。
- 求解："an iterative maximum-likelihood optimization using a constrained variation of the Expectation-Maximization algorithm"。
- 自述效果："our results remain crisper without suffering from ringing artifacts"。
- 像素画应用："our algorithm is also effective for creating *pixel art* images from vector graphics inputs, due to its ability to keep linear features sharp *and* connected"。
- **没读到的**：目标函数的公式、复杂度与运行时间、评价方式与数据集、论文自述的局限。主页未列代码 / 数据 / 视频，只有论文、补充材料和伪代码 PDF（L3，未读）。

**Weber, Wächter, Amend, Guthe, Goesele 2016，"Rapid, Detail-Preserving Image Downscaling"** [2][3]（`摘要器读出`）

- 出处：ACM TOG，SIGGRAPH Asia 2016（作者页日期栏显示 01.01.2016）。
- 官方实现 dpid [2]：
  - CUDA 版依赖 CMake 2.8、CUDA 6.0、OpenCV 3.x，要求 GPU "at least compute capability 3.0 (Kepler)"；GPU 更新时需在 `CMakeLists.txt` 的 `CUDA_NVCC_FLAGS` 里加上自己的 compute capability。
  - MATLAB 版："does not have any external dependencies and should work out of the box"。
  - 仓库目录名为 `cuda` 与 `matab`（原文拼写如此）；topics 为 cuda、image-processing、matlab。
  - 许可证：BSD-3-Clause（LICENSE.txt）。
  - GitHub 页面读取时显示 36 stars、6 forks、1 commit（master 分支）；最后提交日期未显示。
  - **README 不含算法说明、lambda 参数、局限、计时，也没有使用命令。**
- **没读到的**：目标函数、复杂度、评价方式与数据集、论文自述的局限（论文全文未读）。

**Öztireli & Gross 2015** —— `未解决`

- ACM DL 页面被拦截（U3），**没有读到任何内容**。作者、年份、方法、闭式解、实时性等全部只是搜索摘要（L1），不可引用。

**seam carving 用于缩放、基于显著性的缩放、其他相关工作** —— 未检索。

### Q3 像素艺术化 / 像素化抽象 —— 状态：**未开始，仅线索（needs follow-up）**

- 直接读到的相关断言只有两条：
  - [1] Kopf 等 2013 的方法可用于把矢量图生成像素画（见 Q2）。
  - [5] SD-πXL 把 "Pixelated Image Abstraction (PIA)" 列为基线之一。`inference`：存在一种在 2024 年论文中被称作 PIA 的像素化抽象方法；它的作者、年份、发表处本次未核实（线索 L4、L5、L6）。
- 降采样率如何选、边缘 / 特征如何对齐到像素网格、调色板如何处理、如何保持轮廓可读——对非学习类方法**均未读到**。
- SD-πXL 在这两点上的做法（属于 Q4，但与本题相关）：输出分辨率由用户指定，评测覆盖 32×32、48×48、64×64 [5]；调色板由用户给定，或用 K-means 在颜色空间里聚成 n 簇 [5]。

### Q4 学习型像素化 —— 状态：**部分完成（needs follow-up）**

**Binninger & Sorkine-Hornung 2024，"SD-πXL: Generating Low-Resolution Quantized Imagery via Score Distillation"** [4][5]

书目：arXiv 2410.06236v1，2024-10-08 提交；comment 标注 SIGGRAPH Asia 2024 conference track，DOI `10.1145/3680528.3687570` [4]。以下细节均为 `摘要器读出` [5]，括号内是摘要器报告的章节号。

- **是否需要成对数据 / 训练**：不需要。是逐图的优化式方法："Elimination of dataset dependency via an optimization-based method that works with any input style"（§1）；"our method does not require training a network from scratch"（§5.5）。
- **优化对象**：可微图像生成器的参数 θ = λ ∈ ℝ^{H×W×n}（§4.1）。每个像素对调色板条目做 softmax，像素颜色是凸组合 x = Σ s_k(τ)·c_k；logits 加 Gumbel 噪声做 Gumbel-softmax 重参数化（§3.3、§4.1）。
- **骨干与引导**：SDXL（§4），用 taesdxl 蒸馏 VAE（补充 §1.1）；ControlNet 为 `controlnet-canny-sdxl-1.0-mid` 与 `controlnet-depth-sdxl-1.0-mid`（补充 §1.1）。损失是适配到潜空间的 SDS，论文称 "latent score distillation sampling (LSDS) loss"（§4.4，式 2），带 classifier-free guidance，可分解为噪声项与语义项（式 3–4），另有 FFT 平滑损失（式 5）。**不是** variational score distillation。
- **超参数**（补充 §1.1–1.2）：
  - 步数："typically involves 6000 to 10000 epochs"；扩散时间步 t ~ U(20, 980)，上限在中途退火到 800。
  - 优化器 AdamW，恒定学习率 0.25，前 250 步 warm-up。
  - guidance scale s = 40；FFT 权重 20；温度 τ = 1（§4.1："In practice, we find τ=1 to achieve reasonable results"；补充 §2.4 称 τ 约 0.25–2 都有不错结果）。
  - 默认分辨率 64×64。
  - 数据增广：灰度 p=0.2、水平翻转 0.5、透视 0.5（scale 0.3）；两个 ControlNet 的 scale 各 0.35。
  - batch size：**未给出**。
- **推理开销**："1.5 hours on an Nvidia RTX4090 for 6000 steps"（§5.5）；补充材料称 6000–10000 步在 RTX 4090 上约 1.5–2.5 小时一张。
- **固定调色板**：调色板由用户提供 n 种颜色（也可以是任何等尺寸元素，如马赛克砖）；未提供时用 K-means 把颜色空间聚成 n 簇（§4.2）。**约束强度**：argmax 生成的结果遵守 "hard constraints and strictly adhere to a color palette"；softmax 生成的结果只把颜色限制在调色板的凸包内（§5.1）。
- **评价方式与数据**（§5.4；补充 §3.1–3.3）：150 条来自 PartiPrompts 的 prompt，分摊到 32×32、48×48、64×64 三档输出；输入图由 SDXL 生成并做 CLIPScore 拒绝采样（备选 DALL·E 3）。指标：CLIPScore L/14、HPSV2、PSNR、SSIM、LAION Aesthetic Predictor。基线：PIA、DUP、MYOS、VectorFusion、最近邻插值。用户研究："56 participants evaluated 45 images sampled randomly"，问题涉及语义、保真、美学（表 2–3）。**各方法的具体得分本次未提取。**
- **论文自述局限**（§5.5）：优化很慢（"can be quite slow"）；依赖文本 prompt，仅凭图像的条件控制（如 IP-Adapter）留作未来工作；逐像素独立采样缺少全局意识，提出联合 / 邻域采样作为改进方向；尚无帧间一致性；继承扩散模型自身的局限（"including ethical concerns"）。
- **代码**：论文给出 https://github.com/AlexandreBinninger/SD-piXL（§1、补充 §1.1）。仓库未打开（L11），许可证未核实。

**Han 等 / "Deep Unsupervised Pixelization"（SIGGRAPH Asia 2018）及其后的 GAN、diffusion、pixel art LoRA、retro 风格模型** —— `未解决`

- 只有搜索摘要（L9、L10），没有打开任何页面。成对数据、开源权重与代码、许可证、固定调色板、推理开销均未核实。

**对目标场景的含义（全部是 `inference`）**

- SD-πXL 无法直接嵌进 Swift App：它依赖 SDXL + ControlNet 的逐图优化，论文自述在 RTX 4090 上一张图要 1.5–2.5 小时 [5]；其评测的最大分辨率 64×64 远小于 528×792 [5]，大画布上的行为未知。
- 若要严格六色，只能取 argmax 输出；softmax 输出会落在调色板凸包内，可能出现非调色板颜色 [5]。
- 它还需要文本 prompt [5]，而本项目是"给一张图、出一张图"，正好落在论文自述的局限里。

### Q5 像素画后处理规范 —— 状态：**未开始（needs follow-up）**

- 孤点 / 噪点清理、jaggies 处理、轮廓清理、不做抗锯齿、像素簇对齐到网格——**没有任何已核实条目**。
- 线索：MYOS 的标题含 "Aliasing-Aware"（L10，未打开）。
- [5] SD-πXL 自述"逐像素独立采样缺少全局意识"（§5.5）。`inference`：这与孤点噪声问题有关，但论文没有讨论任何后处理清理步骤。

### Q6 与 1:1 量化的比较；逻辑像素尺寸的选择 —— 状态：**未开始（needs follow-up）**

- **没有任何已核实条目**。文献对"先降采样到逻辑像素网格再放大"与"直接 1:1 量化"的观感 / 可读性差异有无结论，未检索。逻辑像素尺寸（2×、4× 等）的选择有无研究或经验法则，未检索。
- 唯一沾边的事实：[5] SD-πXL 的输出分辨率由用户指定，评测用 32×32、48×48、64×64 三档；关于分辨率选择的结论本次未提取。

---

## 3. 方法速查表

| 方法 | 输入 → 输出 | 是否需要训练 | 复杂度 | 是否有代码 | 出处 |
|------|-------------|--------------|--------|------------|------|
| Content-Adaptive Image Downscaling（Kopf, Shamir, Peers 2013） | 自然图像或矢量图 → 低分辨率图像（矢量图输入时可生成像素画） | 否（摘要描述为约束 EM 的迭代最大似然优化，未提及训练） | **未读到** | 主页未列代码；有伪代码 PDF 与补充材料（未读） | [1] |
| DPID —— Rapid, Detail-Preserving Image Downscaling（Weber 等 2016） | 图像 → 降采样图像（据标题与仓库名；README 无算法说明） | **未读到** | **未读到**（标题自称 Rapid；README 无计时数据） | 有：CUDA 版 + MATLAB 版，BSD-3-Clause | [2][3] |
| SD-πXL（Binninger & Sorkine-Hornung 2024） | 文本 prompt + 可选空间条件图 + 输出尺寸 + n 色调色板 → 低分辨率量化图像（默认 64×64） | 不需要（逐图优化，无需成对数据） | RTX 4090 上 6000 步约 1.5 小时；6000–10000 步约 1.5–2.5 小时一张 | 论文给出 GitHub 链接；仓库未打开，许可证未核实 | [4][5] |

未列入本表的方法（Öztireli & Gross 2015、PIA、DUP、MYOS 等）本次均未读到任何内容，见 §1.3。

---

## 4. 编号来源列表

1. Johannes Kopf, Ariel Shamir, Pieter Peers — "Content-Adaptive Image Downscaling", ACM Transactions on Graphics 32(6), Proceedings of SIGGRAPH Asia 2013（作者主页项目页，含摘要与 BibTeX） — https://johanneskopf.de/publications/downscaling/
2. Nicolas Weber, Michael Wächter, Sandra C. Amend, Stefan Guthe, Michael Goesele — "Rapid, Detail-Preserving Image Downscaling"（SIGGRAPH Asia 2016）官方实现仓库 dpid — https://github.com/mergian/dpid
3. Nicolas Weber — 项目页 "Rapid, Detail-Preserving Image Downscaling" — https://www.mergian.de/2016/siggraphasia-dpid
4. Alexandre Binninger, Olga Sorkine-Hornung — "SD-πXL: Generating Low-Resolution Quantized Imagery via Score Distillation", arXiv 2410.06236v1（SIGGRAPH Asia 2024），arXiv API 元数据与摘要 — http://export.arxiv.org/api/query?search_query=ti:%22Score%20Distillation%22%20AND%20abs:Quantized&max_results=5
5. Alexandre Binninger, Olga Sorkine-Hornung — 同上，arXiv HTML 全文 — https://arxiv.org/html/2410.06236v1

---

## 5. Coverage Status

### 已直接核实（本次打开过页面）

- Kopf, Shamir, Peers 2013 的真实标题、作者、出处、摘要全文 [1]。
- Weber 等 2016 的标题、五位作者、出处；官方实现 dpid 的存在、语言、依赖、许可证 [2][3]。
- SD-πXL 的书目信息、摘要与全文要点（方法、超参数、推理开销、调色板约束、评价设置、自述局限、代码链接）[4][5]。
- 一个被限流的搜索结果给出的 DOI 是错的（U4）。

### 仍不确定

- Kopf 2013 的 DOI（我猜的 `10.1145/2508363.25083869` 是 404）。
- Weber 2016 的 DOI 字符串（只核实到 ACM id `2980239`）。
- Öztireli & Gross 2015 的一切信息（ACM 页面被拦截）。
- SD-πXL 仓库的许可证与内容；SD-πXL 各基线的具体得分。
- SD-πXL 全文细节全部经 WebFetch 摘要器转述，数字与章节号未对原文逐字复核。
- 简报中 "Shih 等 portraits"、"Han 等 DUP"、"Germer 等 2020" 三个条目的作者 / 标题 / 年份。

### 未能完成

- Q1、Q5、Q6 完全没有检索。
- Q3 除了两条间接断言外没有内容。
- Q2 的三篇论文全文都没读（只有 PDF，按简报不抓取）；seam carving、显著性缩放未检索。
- Q4 的 DUP 及其后的 GAN / diffusion / LoRA 工作未核实。
- 证据表 5 条，未达到简报建议的 12–25 条。

### 6 个问题的状态

| 问题 | 状态 | 已有内容 | 缺口 |
|------|------|----------|------|
| Q1 降采样基础与混叠 | `needs follow-up` | 无 | 全部 |
| Q2 内容自适应 / 边缘保持降采样 | `needs follow-up`（部分完成） | Kopf 2013 摘要；Weber 2016 元数据 + 代码 + 许可证 | Öztireli 2015 被拦截；三篇全文、复杂度、局限；seam carving、显著性缩放 |
| Q3 像素艺术化 / 像素化抽象 | `needs follow-up`（仅线索） | Kopf 的像素画应用一句；PIA 作为基线被提及 | PIA、Germer、portraits 类工作；降采样率、网格对齐、调色板、轮廓 |
| Q4 学习型像素化 | `needs follow-up`（部分完成） | SD-πXL 全文要点 | DUP 及后续工作；SD-πXL 仓库许可证 |
| Q5 像素画后处理规范 | `needs follow-up` | 无 | 全部 |
| Q6 与 1:1 量化的比较、逻辑像素尺寸 | `needs follow-up` | 无 | 全部 |

### 续作时的建议顺序（仅供参考）

1. 打开 L11（SD-πXL 仓库）核实许可证；打开 https://arxiv.org/html/2410.06236v1 复核 §2 Q4 里的数字。
2. 重新检索 L1（Öztireli & Gross），换用作者主页、学校书目页或 Semantic Scholar / OpenAlex 等元数据接口，避开 ACM DL 的 cookie 拦截。
3. 打开 L4 的项目页 https://cragl.cs.gmu.edu/pixelate 与 L10 的仓库，这两处最可能有 HTML / README 可读，能同时补 Q3、Q5。
4. 重新检索 L6（Germer 等）与 L9（DUP 项目页），核对简报里的作者名。
5. 最后做 Q1、Q5、Q6 的检索，这部分目前是空白。

---

## alphaXiv 重做（2026-12-01，T2c）

> 本节是用 alphaXiv MCP（`discover_papers` / `answer_pdf_queries`）对 T2 的重做，按 `outputs/.plans/image-discretization-algorithms-papers-alphaxiv.md` 的 T2c 顺序进行。预算 22 次工具调用（含 2 次读取计划 / 草稿、2 次 Bash 定位 PDF 地址）。读取标记：`已读正文（answer_pdf_queries）` / `仅摘要（API）` / `仅书目`。**本节引文都是 alphaXiv 返回的论文原文（`逐字`），不再经过摘要器**；来源编号从 [6] 起，见本节末尾的来源列表。

### A0. 先读：对上文 §0 / §1.3 的更正

1. **DUP 的作者确实是 Han 等**。Crossref 书目：Chu Han, Qiang Wen, Shengfeng He, Qianshu Zhu, Yinjie Tan, Guoqiang Han, Tien-Tsin Wong，"Deep unsupervised pixelization"，ACM TOG 37(6)，2018，DOI `10.1145/3272127.3275082` [9]。上文 §0.3 说"前三位作者是 Chengze Li、Xueting Liu、Tien-Tsin Wong"是限流搜索的错误；上文 L9 的 DOI `10.1145/3272127.3275040` 也是错的。SD-πXL 正文同样引用为 "Deep unsupervised pixelization [Han et al. 2018]" [7]。
2. **Weber 2016 的 DOI 现在已核实**：`10.1145/2980179.2980239`（Crossref）[9]。上文"仍不确定"里的这一项可以关闭。
3. **Öztireli & Gross 2015 的正文仍然没读到**。开放获取副本在剑桥仓库：DOI `10.17863/cam.47231`，落地页 https://www.repository.cam.ac.uk/handle/1810/300160 （OpenAlex 给出）[11]。`answer_pdf_queries` 对该 DOI 两次超时（30 s）；直接访问落地页返回 HTTP 503。上文 L1 的 DOI `10.1145/2816795.2818101` 不可信；`fetch_paper_abstracts.log` 里匹配到的 "Perceptually based image comparison"（Tompa 等 2000，DOI `10.1109/icip.2000.901002`）**是另一篇论文**，不得引用。
4. **alphaXiv 索引覆盖**：Kopf 2013、Weber 2016 的精确标题都查不到（"No exact title match ... in the alphaXiv index"）；Kopf 改用 PDF URL 读到了正文。两次 `discover_papers` 都没有返回 DUP、"Make Your Own Sprites"、Germer 2020。
5. **Kopf 2013 的 PDF 首页有模板链接栏 "Links: DL PDF WEB CODE"** [6]，说明 ACM 页面挂有网页与代码链接，但 URL 本次未读到（`inference`）。

### A1. 已读正文的论文

#### A1.1 Kopf, Shamir, Peers 2013 — "Content-Adaptive Image Downscaling" [6]

- **书目**：ACM TOG 32(6)，SIGGRAPH Asia 2013。PDF：https://johanneskopf.de/publications/downscaling/paper/downscaling.pdf 。DOI 仍未核实。
- **作者与机构**：Johannes Kopf（Microsoft Research）、Ariel Shamir（The Interdisciplinary Center）、Pieter Peers（College of William & Mary）。
- **读取状态**：`已读正文（answer_pdf_queries，经 PDF URL，全文 8 页）`。
- **核的形式**（§3，式 2–4）：每个输出像素对应一个核 w_k(i) = f_k(i)·g_k(i) / W_k。f_k 是空间高斯（均值 μ_k、**全协方差矩阵** Σ_k），g_k 是颜色高斯（均值 ν_k、**标量方差** σ_k）。原文："the spatial Gaussian is characterized by a full covariance matrix and can therefore take on elliptical shapes, while the color space Gaussian is characterized only by a scalar variance and remains isotropic, as we operate in the perceptually uniform CIELAB color space."
- **优化目标**（§3，式 5）：把每个输入像素看成"从某个核以均匀概率抽出、再从该核采样"的样本，最大化输入图像的（对数）似然 `argmax_θ Pr(X | θ)`，θ = {μ_k, Σ_k, ν_k, σ_k}。输出像素颜色 c'_i = Σ_k γ_k(i) ν_k（式 1），γ_k(i) = w_k(i) / Σ_n w_n(i) 是输入像素 i 对输出像素 k 的软分配。
- **求解**（§3）：EM。E 步按当前参数算软分配（式 7）；M 步做加权最大似然更新 μ_k、Σ_k、ν_k（式 8–10）；然后加一个**修正步**施加降采样专用约束；迭代到收敛。初始化（式 6）：μ_k 放在输出像素中心，Σ_k = diag(r_x/3, r_y/3)，ν_k = 中灰 (1/2, 1/2, 1/2)，σ_k = 10⁻⁴；r_x、r_y 是输入 / 输出的宽高比。
- **三类约束**（§4）：
  1. 空间约束（式 11）：μ_k 夹到以输出像素中心为中心、±(r_x/4, r_y/4) 的盒子里，并与 4 邻域均值各取一半。
  2. 局部性（式 12–13）：对 Σ_k 做 SVD，特征值夹到 [0.05, 0.1]。σ_k **不由数据估计**（"the maximum likelihood estimation often yields too smooth configurations"），而是显式控制锐度：小 σ_k 更锐、大 σ_k 更平滑；当某核在 8 个方向上的方向方差 s_k^d 超过 0.2·r_x 时，把它和对应邻居的 σ_k 各增大 10%。
  3. 边缘朝向（防 staircasing）：相邻核的过渡过陡（f_kn < 0.08·r_x·r_y）且核间边缘方向与像素边缘方向相差超过 25° 时，判为假边缘，两个核的 σ_k 各增大 10%。
- **复杂度**（§5.3）："A single iteration of our algorithm is linear both in the input and output image sizes."；迭代次数随内容变化；C++ 实现，Intel Xeon E5640 2.66 GHz，"We partially use multiple cores in our implementation, but we have not fully parallelized or optimized the implementation."；运行时间只画在图 11 里（固定输出 80×60、输入 160×120 到 640×480；固定输入 640×480、输出 40×30 到 160×120），**数字本次没读到**。收敛性："The convergence proofs of the original EM-Algorithm do not carry through onto our algorithm due to our modifications."
- **像素画应用**（§5.1）：生成像素画时**关闭了边缘朝向约束**——"we disabled the edge orientation constraint (Section 4.2), since we are aiming for a blocky "old school" look (i.e., big pixels)."。调色板缩减是**后处理**："Color quantization is achieved in a post-process using mean shift segmentation."（Epanechnikov 核，h_s = 4，用 h_r 调颜色数）。"We found that this works particularly well on cartoon and vector art inputs ... On these type of images, our method produces higher quality results than Gerstner et al. [2012]. However, this is mainly due to our algorithm's ability to keep line features connected."；自然图上 "we found mean shift segmentation to not work well. Instead, we use simple k-means clustering for natural images, where it produces images of similar quality as Gerstner et al. [2012]"。图 8 展示了 256 / 12 / 8 / 6 / 5 / 4 色的结果。
- **用户研究**（§5.2）：51 人（Amazon Mechanical Turk），对比 Generalized Sampling [Nehab & Hoppe 2011]、bicubic、subsampling、box filter、未优化的 bilateral 核；输入长边 400 px，输出 128 px；"A χ²-analysis between each condition indicates that our algorithm was significantly preferred over each of the competing techniques."
- **自述局限**（§5.4）：
  - 依赖启发式约束，"The EM steps process each kernel independently. The constraints, on the other hand, rely on the relation between neighboring kernels, and hence, cannot be directly solved in the E or M step."
  - 时间上不如线性滤波连贯："Our results are flickering slightly"；对称特征可能被破坏。
  - "Our algorithm does not prevent aliasing under all circumstances."——zone plate 等标准混叠测试表现不好。
  - 比不过人工 hinting 与手工像素画。
  - 模糊特征或结构纹理上不总是更好；长而近似水平 / 垂直的线上仍会 staircasing。
  - 式 (5) 有多个局部极小，结果依赖初始化。
- **对其他方法的定性**（§1–2）：Lanczos 与锐化滤波 "come at the expense of ringing artifacts due to negative lobes and oscillations in their kernels"；"Our kernels are strictly positive and mostly without oscillations, yielding results that are practically free of ringing artifacts."；subsampling 不预滤波 "leads to strong aliasing artifacts"。对 retargeting（seam carving 一类）："only suited for moderate reductions in resolution (e.g., 25% to 50%). Furthermore, retargeting methods focus on preserving the salient content, and thus can alter the global image composition."
- **相关线索（仅在 Kopf 正文里见到，未读原文）**：Inglis & Kaplan 2012 "Pixelating vector line art"——"using rules established by pixel artists to avoid certain artifacts like jaggies and preserve local continuity"（与 Q5 直接相关）；Nehab & Hoppe 2011 "Generalized sampling for computer graphics"（Kopf 视为当时的 SOTA 缩放算法）；Samadani 等 2007（缩略图里重新引入模糊与噪声以保持原观感）；Trentacoste 等 2011 "Blur-aware image downsizing"。
- **与本场景的关系**（`inference`）：
  - 它输出的是**连续颜色**的低分辨率图，调色板量化是后处理；六色约束要自己接在后级。
  - "严格非负核 ⇒ 基本无振铃"对六色电子纸有意义：振铃在连续图里只是轻微过冲，量化后会被放大成伪轮廓色块。
  - 它自述不防混叠，所以文字 / 二维码这类高频内容不能指望它消摩尔纹；二维码应按整数倍最近邻缩放，不走这类内容自适应滤波。
  - EM + 启发式修正是逐图迭代，只适合静态显示前的离线预处理。
  - 像素画模式下关闭边缘朝向约束、保留"线条连通"修正，这两点可以直接搬到 Swift 实现的开关里。

#### A1.2 Binninger & Sorkine-Hornung 2024 — "SD-πXL: Generating Low-Resolution Quantized Imagery via Score Distillation"（arXiv 2410.06236v1）[7]

- **书目**：SIGGRAPH Asia 2024 Conference Papers，DOI `10.1145/3680528.3687570`；arXiv v1，2024-10-08。
- **作者与机构**：Alexandre Binninger、Olga Sorkine-Hornung，ETH Zurich。
- **读取状态**：`已读正文（answer_pdf_queries，返回第 1–5、7、13 页；§5.1、§5.5、参考文献页未返回）`。上文 §2 Q4 的要点经这次逐字核对**基本一致**；以下是核对结果与补充：
  - **成对数据 / 训练**：不需要。贡献第 4 条："Elimination of dataset dependency via an optimization-based method that works with any input style."；引言："The challenges are compounded by the scarcity of suitable large, open datasets."
  - **依赖的预训练模型**：SDXL（latent diffusion）；蒸馏 VAE taesdxl；ControlNet "controlnet-canny-sdxl-1.0-mid" 与 "controlnet-depth-sdxl-1.0-mid"；深度图用 DPT，边缘用 Canny（补充 §1.1）。
  - **调色板**：用户给 n 种颜色或等尺寸元素；"If a color palette is not provided, we employ a K-means algorithm to partition the color space into n clusters, using their centroids for the color palette C."（§4.2）。**固定调色板**：argmax 输出严格遵守——"Our image generator can strictly adhere to the input palette using an argmax function"；softmax 输出 "lie in the convex hull of the input palette, leading to less crisp, pixelized outputs"（图 5）。
  - **表 1（各方法的属性对照）**：本法与 PIA [Gerstner et al. 2012] 的 "Hard constraints" 都是 ✓；APIP [Shang and Wong 2021]、AOP [Lei et al. 2023]、DUP [Han et al. 2018]、MYOS [Wu et al. 2022]、VectorFusion [Jain et al. 2023] 都是 ✗。DUP 与 MYOS 的 "Resolution independence" 一栏是 "finite"，"Style flexibility" 一栏是 "dataset"。
  - **像素网格与锐利边缘**：生成器直接在 H×W×n 的 logits 上工作，每个像素一根 logits，天然对齐网格；Gumbel-softmax 重参数化（τ = 1）带来随机优化；"our optimization achieves denoising by encouraging the logits λ_{i,j,k} to diverge significantly, effectively pushing the softmax towards a distinct class representation for each pixel"（§5.2）；"Due to the pixel-wise independence in samples, employing the Gumbel-softmax reparameterization introduces noise in the results"。目标属性第 2 条："Resolution independence: ability to produce crisp images of various resolutions without anti-aliasing."
  - **初始化**（§4.2）：用双线性把输入图降到 (H, W)，λ_{i,j,k} = −‖x̃_d(i,j) − c_k‖（补充 §1.2 说明用 L1 范式）。ControlNet 权重增大则对输入布局的保真度提高（§5.3，图 8，权重 0.0–0.5）；默认两个 ControlNet 的 scale 都是 0.35。
  - **推理代价**（补充 §1.2）："The execution of our method typically involves 6000 to 10000 epochs, translating to a runtime of approximately 1.5 to 2.5 hours on an Nvidia RTX 4090 GPU."；默认输出 64×64；guidance scale 40，FFT 权重 20，AdamW，学习率 0.25，warm-up 250 步；t ~ U(20, 980)，中点退火到 800。图 7 的像素化对比用 512×512 输入、缩放因子 8。
  - **感知研究**（§5.4，表 2；各方法被排到第 1 名的百分比）：

    | 方法 | 语义 | 保真 | 美学 |
    |---|---|---|---|
    | PIA [Gerstner et al. 2012] | 24.6 | **49.3** | 25.5 |
    | VectorFusion [Jain et al. 2023] | 22.0 | 0.8 | 17.5 |
    | SD-πXL（K-means 调色板） | **36.2** | 47.1 | 26.5 |
    | SD-πXL（给定调色板） | 17.1 | 2.7 | **30.5** |

    给定调色板的变体在保真上有 76.3% 被排第 3。
  - **代码**：https://github.com/AlexandreBinninger/SD-piXL （正文 §1 与补充 §1 都给出）。**许可证**：返回的页面里没有提到。
  - 图 7 说明："While PIA and the K-means variant of SD-πXL operate within a 8-color limit, nearest-neighbor interpolation, DUP, MYOS, and VectorFusion have no such constraints and are not quantized."
  - 它对相关方法的概括（相关工作，未读原文）：PIA "relies on superpixels with a modified version of simple linear iterative clustering (SLIC) ... to generate pixel art-style images by simultaneously solving for feature mapping and a reduced color palette"；APIP [Shang and Wong 2021] "also relies on SLIC"；AOP [Lei et al. 2023] "converts cartoon images into pixel art through an iterative procedure involving gridding the image, extracting its content, and separately pixelating the contour and non-contour parts"；MYOS [Wu et al. 2022] "produces cell-controllable pixel art by using a reference pixel art for regularizing the cell structure, and disentangling the pixelization process into cell-aware and aliasing-aware stages"；Öztireli & Gross 2015 "introduces an optimization method for image downscaling that retains perceptually important features"。
- **与本场景的关系**（`inference`）：
  - 它是本次唯一明确支持"用户给定调色板 + 硬约束 + 任意分辨率"的学习型方法，但 RTX 4090 上 1.5–2.5 h / 张、需要文本 prompt，只能做离线预处理或参考，进不了 Swift App 的实时路径。
  - **表 2 里 PIA 的"保真"排第一（49.3%）**，高于 SD-πXL 的两种变体；给定调色板的变体保真尤其差（2.7%）。对"把一张给定图忠实搬到固定调色板上"这个目标，经典方法在保真上不输，SD-πXL 的优势在语义与美学。
  - 要严格六色只能取 argmax 输出。它自述逐像素独立采样会引入噪声，说明学习型输出同样需要后处理清理（Q5）。

#### A1.3 Zhang 等 2026 — "PixelBench: Can LLMs Understand and Generate Images Pixel by Pixel?"（arXiv 2611.02540v2）[8]

- **书目**："SphereLab Technical Report"；arXiv v1 2026-11-02，v2 2026-11-06。
- **作者与机构**：Haoquan Zhang（CUHK）、Feiyang Liu（SCUT）、Juanxi Tian（NTU Singapore）、Wanhua Li（NTU Singapore）、Haodong Duan（CUHK，通讯作者）、Weiyang Liu（CUHK）。
- **读取状态**：`已读正文（answer_pdf_queries，返回第 1–6、14–15、31–32 页；附录 L 的十种算法完整比较未返回）`。
- **为什么读它**：第 4 步的 discover 只返回了 SD-πXL 与几篇 LLM 像素画论文；选它是因为它的"图生像素"（I2P）任务把三种调色板匹配的算法基线放在同一张表里量化比较。
- **表示**（§2.1）：像素画被定义为"调色板索引栅格"——"a palette of RGB colors and an S × S grid of palette indices"；调色板 2–8 个不透明 RGB 色；以 JSON 序列化，渲染只是查表。
- **任务**（§2.2）：文生像素（T2P）、图生像素（I2P：把一张自然图重建成像素画，保留主体、姿态、构图与主色）、像素理解；分辨率 16²、32²、64²；I2P 用 ImageNet-1K 每类 1 张共 100 张、中心裁到 256×256。
- **算法基线**（§2.2）："nearest-neighbor sampling followed by median-cut quantization (Heckbert, 1982); SSIM-optimal downscaling followed by median cut (Öztireli & Gross, 2015); and a reduced Pixelated Image Abstraction pipeline (Gerstner et al., 2012) that combines SLIC regions (Achanta et al., 2012) with an eight-color weighted k-means palette."
- **I2P 结果**（表 2，100 张图；Top-1 是在 100 张源图里用 SigLIP 检索出正确源图的比例）：

  | 方法 | Top-1 @16² / 32² / 64² | SigLIP 余弦（均值） | DINO 余弦（均值） |
  |---|---|---|---|
  | 最近邻 + median cut | 9 / 28 / 62 | .585 | .194 |
  | SSIM-opt（Öztireli & Gross）+ median cut | 9 / 34 / 75 | .596 | .225 |
  | PIA（简化版，8 色） | 18 / 50 / 78 | .617 | .213 |
  | GPT-6 Astra（最强模型） | 18 / 50 / 76 | .654 | .175 |

  原文："The best model exceeds all algorithms at 16² and 32², but algorithms lead at 64²: PIA reaches 78% Top-1 and .697 SigLIP, and SSIM-optimized pixelization reaches .543 DINO."
- **评价指标**（§2.3、附录 F、G.2）：SigLIP-SO400M 检索（500-way / 100-way Top-1）、SigLIP 与 DINOv2-Large 成对余弦、Valid / Flat 率；VLM-as-judge 量表的六个维度里有 "pixel_art_execution (0-10): Are pixel clusters and edges deliberate and appropriate for the native resolution, without random noise or fragmented pseudo-texture?" 和 "palette_contrast (0-5): Is the limited palette coherent and does contrast preserve the subject and its important parts?"。
- **分辨率结论**（§3）：对 LLM，"increasing resolution does not consistently improve performance"。这是关于语言模型生成像素画的结论，不是关于降采样的。
- **与本场景的关系**（`inference`）：
  - 本次唯一读到的、把 Öztireli & Gross、PIA、最近邻放在一起量化比较的来源：语义检索上 PIA ≥ SSIM-opt > 最近邻。但设置是 8 色、16–64 像素，离 528×792 六色很远，不能外推具体数值。
  - 16² 处三个算法基线的 Top-1 都只有 9–18%：像素太少时算法之间差别不大，语义要靠先验补。这是"逻辑像素尺寸不能太小"的一个量化旁证（Q6）。
  - "调色板 + 索引栅格"是对外可读的像素画表示；本项目的六色索引图可以直接作为内部数据结构。
  - 量表把"随机噪声 / 碎片化伪纹理"和"调色板对比度是否保住主体"列为评分项，可以作为本项目的评价维度（Q5）。

### A2. 只拿到摘要或书目的论文

#### A2.1 Weber, Wächter, Amend, Guthe, Goesele 2016 — "Rapid, detail-preserving image downscaling"

- **书目**：ACM TOG（SIGGRAPH Asia 2016），DOI `10.1145/2980179.2980239` [9]。
- **读取状态**：`仅摘要（API）`。alphaXiv 精确标题无索引、DOI 取不到、ACM PDF 网关 HTTP 403、TUbiblio 记录无 PDF [11]。
- **摘要原文**（Crossref，主代理已取）[9]："We present an algorithm based on convolutional filters where input pixels contribute more to the output image the more their color deviates from their local neighborhood, which preserves visually important details. In a user study we verify that users prefer our results over related work. Our efficient GPU implementation works in real-time when downscaling images from 24 M to 70 k pixels. Further, we demonstrate empirically that our method can be successfully applied to videos."
- **与本场景的关系**（`inference`）：滤波权重按"输入像素颜色偏离局部邻域的程度"加权，与结构感知抖动"按局部结构调制"是同一思路；它是唯一自述 GPU 实时的内容自适应降采样，若要在 App 内做动态降采样，DPID（BSD-3-Clause，CUDA + MATLAB）是最可能移植到 Metal 的候选。滤波权重公式、λ 参数、用户研究细节本次仍没读到（见 A2.1 补充材料的记录，若有）。

#### A2.2 Han, Wen, He, Zhu, Tan, Han, Wong 2018 — "Deep unsupervised pixelization"（DUP）

- **书目**：ACM TOG 37(6)，DOI `10.1145/3272127.3275082` [9]。
- **读取状态**：`仅摘要（API）`。alphaXiv 两次 discover 都没有返回它，没有找到 arXiv 版本。
- **摘要原文**（Crossref）[9]："Due to the difficulty in creating pixel art, preparing the paired training data for supervised learning is impractical. Instead, we propose an unsupervised learning framework"；"GridNet transfers the input image into multi-scale grid-structured images with different aliasing effects. PixelNet associated with GridNet to synthesize pixel arts with sharp edges and perceptually optimal local structures. DepixelNet connects the previous network and aims to recover the pixelized result to the original image."；"the mirror loss is proposed to hold the reversibility of feature representations in the process"；"adversarial, L1, and gradient losses are involved in the network to obtain pixel arts by retaining color correctness and smoothness"。
- **SD-πXL 对它的概括**（表 1、相关工作、图 7）[7]：分辨率 "finite"，风格依赖 "dataset"，无硬约束、无语义条件，输出 "not quantized"。
- **与本场景的关系**（`inference`）：三个阶段 = 降采样（GridNet，多尺度、带混叠）→ 像素化（PixelNet，锐边缘）→ 去像素化（DepixelNet，循环一致性）；**不限制调色板**，六色还得靠后级量化；输出分辨率只有有限的几档；训练数据、代码与许可证本次未核实。

#### A2.3 Gerstner, DeCarlo, Alexa, Finkelstein, Gingold, Nealen 2013 — "Pixelated image abstraction with integrated user constraints"

- **书目**：Computers & Graphics 2013，DOI `10.1016/j.cag.2012.12.007` [9]；会议版 NPAR 2012 "Pixelated image abstraction"，pp. 29–36（Kopf 2013 的参考文献）[6]。
- **读取状态**：`仅书目`（Crossref 无摘要）。
- **他人在正文里的描述**：Kopf 2013 §2——"Their algorithm alternates between updating SLIC (Simple Linear Iterative Clustering) superpixels [Achanta et al. 2012] and refining the color palette. ... SLIC segments the image (i.e., hard assignment), whereas our method produces a soft assignment" [6]；SD-πXL 表 1 给 PIA 的 Hard constraints ✓、Resolution independence ✓、Semantic conditioning ✗ [7]。
- **与本场景的关系**（`inference`）：PIA 是"固定调色板 + 任意分辨率"这一格里的经典方法，且在 SD-πXL 表 2 里保真度第一；本项目若要在 App 内做像素艺术化，PIA（SLIC 超像素 + 调色板细化）是比扩散模型更现实的候选。Germer 等 2020 的同名方法本次仍没找到任何可核实来源，上文 L6 维持"不得引用"。

#### A2.4 Öztireli & Gross 2015 — "Perceptually based downscaling of images"

- **书目**：ACM TOG 34(6)，SIGGRAPH Asia 2015，DOI `10.1145/2766891`；开放获取副本 DOI `10.17863/cam.47231` [11]。
- **读取状态**：`仅书目`。正文两次超时、仓库 503。
- **他人在正文里的描述**：SD-πXL——"introduces an optimization method for image downscaling that retains perceptually important features" [7]；PixelBench 把它实现为 "SSIM-optimal downscaling followed by median cut (Öztireli & Gross, 2015)" 基线 [8]。感知模型、方法步骤、复杂度、与 Kopf / Lanczos 的比较结论——**都没读到**。
- **与本场景的关系**（`inference`）：PixelBench 表 2 里它在 64² 处的 DINO 余弦（.543）是三种算法里最高的，在 16²、32² 处与最近邻几乎一样——`inference`：感知优化的收益要到分辨率较高时才显现。
