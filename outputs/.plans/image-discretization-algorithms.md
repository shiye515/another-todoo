# 深度研究计划：普通图片 → 离散像素图的算法

- **Slug:** `image-discretization-algorithms`
- **日期:** 2026-11-30
- **状态:** 用户已于 2026-11-30 确认（回复 "yes"）。2026-11-30 23:48 六个 researcher 因模型额度上限全部中断；2026-12-01 06:50 起按第 8 节的续作方案恢复，证据收集中
- **最终交付位置:** `docs/image-discretization-algorithms.md` + `docs/image-discretization-algorithms.provenance.md`（用户指定 docs 目录；过程产物留在 `outputs/`）
- **写作语言:** 中文（术语保留英文原名）

## 0. 背景与范围锚点

- **问题:** 把任意普通图片（照片、插画、生成图）转换成"离散像素图"。本计划把"离散"拆成三个维度：
  1. **色彩离散** —— 连续颜色 → 有限调色板（color quantization + palette mapping）
  2. **幅度离散** —— 无灰阶时用空间混色表现明暗层次（halftoning / dithering）
  3. **空间离散** —— 把图像降到低分辨率像素网格并保持"像素画"观感（pixelation / image abstraction / downscaling）
- **项目锚点（仅用于"适用性"章节，不把调研做成产品说明）:**
  - 目标设备：TodooCard / T3，528×792 六色电子纸（黑/白/黄/红/蓝/绿），无灰阶，4-bit 色码。
  - 现有实现：`macos/Services/QuantizationAlgorithm.swift`（`none` / `floydSteinberg` / `atkinson` / `ostromoukhov`，含 256 项 Ostromoukhov 系数表）、`macos/Services/LineArtQuantizer.swift`（双边滤波 → 边缘掩膜 → 膨胀/腐蚀 → 平涂填充）、`macos/Services/ImageProcessor.swift`。
  - 已有文档：`docs/image-discretization-algorithms.html`（仅覆盖 GitHub 的调研，未跟踪，**其引用的仓库/链接尚未逐个核实**）、`docs/ai-image-quantization-prompts.md`、`docs/payload-format.html`。

## 1. 关键问题 (Key Questions)

| ID | 问题 | 为什么重要 |
| --- | --- | --- |
| KQ1 | 文献如何定义和分类"图片 → 离散像素图"？色彩量化 / 半色调 / 抖动 / 像素化的经典算法谱系是什么？ | 建立术语和分类框架，避免把不同层面的算法混为一谈 |
| KQ2 | 在**固定、极小、色域不均匀**的调色板（黑白黄红蓝绿）下，怎样做感知正确的最近邻映射？RGB vs CIELAB vs CIEDE2000 vs Oklab vs CAM16-UCS；是否应使用面板**实测**色度作为调色板；误差扩散应在线性光还是 gamma 空间进行？ | 调色板由硬件决定，无法优化调色板本身，映射质量完全取决于距离度量与色彩空间 |
| KQ3 | 抖动各流派的原理、参数、复杂度与已知缺陷：误差扩散（FS / Atkinson / Ostromoukhov / Sierra / Stucki / Jarvis / Burkes / 蛇形扫描 / dot diffusion / structure-aware ED / 向量彩色误差扩散）、有序抖动（Bayer / 蓝噪声 void-and-cluster / 绿噪声 / Yliluoma 多像素联合选色）、路径扩散（Riemersma / Hilbert）；深度学习抖动是否值得引入 | 抖动决定无灰阶面板的画质上限；需知道每种方法在 6 色、528×792、含文字/细线/二维码场景下的取舍 |
| KQ4 | 需要"像素画"观感时（大像素块），空间离散用什么算法：box/area、Lanczos、content-adaptive、edge-aware、saliency-based、ML 像素化；像素画后处理规范（孤点清理、特征对齐网格、jaggies） | 现有文档认为"降采样不需要"，但用户的问题是一般性的"离散像素图"，且 528×792 上的细节丢失与像素块化值得单独评估 |
| KQ5 | 六色电子纸专用的图像处理：Spectra 6 类面板的实测色域、gamma / 色调映射补偿、低反射率低对比度、波形与刷新对图像处理的要求；E Ink / Waveshare / Seeed / GoodDisplay 等厂商推荐的流程；针对多色电子纸的论文与开源实现 | 照片在面板上发灰、偏色是已知痛点，通用算法不直接适用 |
| KQ6 | 专利与许可：与像素化 / 量化 / 抖动 / 多色电子纸图像处理相关的关键专利（权利人、地域、法律状态、预计到期）与开源许可证（libimagequant 双许可、Ostromoukhov 系数表来源、E Ink 波形 / LUT 的专有性等）；对 macOS / iOS 应用（可能上架 App Store）的自由实施风险 | 用户明确要求查专利；落地前需要知道哪些能直接用 |
| KQ7 | 社区与逆向线索：闭源 / 商业工具（Photoshop 像素化与彩色半调、美图类 App 像素风、Prisma、PixelLab、Retro Diffusion、Aseprite 的调色板映射等）被公开分析或逆向出的算法要点与参数；Lospec、Pixelation、Reddit、HN、知乎、B站、吾爱破解、看雪等社区的实操经验 | 用户明确要求查各类社区与破解论坛；这类来源只作为**线索**，需标注可信度 |
| KQ8 | 审计与路线图：核对 `docs/image-discretization-algorithms.html` 中每个引用是否真实存在且描述相符；对照现有五种实现找差距；按"收益 / 成本 / 风险"给出落地路线图 | 防止已有文档中的幻觉引用被继续沿用；让调研可直接用于开发排期 |

## 2. 所需证据 (Evidence Needed)

| 证据类型 | 具体内容 | 获取方式（本环境可用工具） | 限制 |
| --- | --- | --- | --- |
| 学术论文 | 摘要、元数据、作者主页、arXiv HTML 版 | `WebSearch` 检索；`WebFetch` / `mcp__web_reader__webReader` 读取摘要页 | **不抓取 PDF 正文**（工作流规定）；仅有 PDF 的论文标注"全文解析阻塞"，只引用摘要与元数据 |
| 专利 | 权利要求、申请人、优先权日、法律状态 | Google Patents、Espacenet、USPTO Public PAIR、CNIPA 公开页面 | 法律状态以页面所示为准，不做法律意见 |
| 开源实现 | README、许可证、核心源码文件 | GitHub 仓库页、raw 源码、PyPI / npm / crates 页面；可选 `gh api repos/<owner>/<repo>` 核实仓库存在性 | 不 clone、不执行第三方代码 |
| 厂商资料 | Spectra 6 规格、图像处理建议、示例代码 | E Ink、Waveshare、Seeed Studio、GoodDisplay、Pimoroni 官方文档与 wiki | 厂商未公开的内部算法标注为"未知" |
| 社区 / 论坛 | 帖子、讨论、逆向分析文章 | `WebSearch` + `WebFetch` 只读 | 仅作线索，标注 low confidence；**不下载、不运行任何破解或闭源二进制，不绕过许可** |
| 本地基底 | 现有实现与已有文档 | `Read` / `rg` | 仅用于差距对照，不修改项目源码 |

### 待核实的种子线索（来自既往常识，**本次研究尚未验证，不作为结论**）

- 抖动 / 半色调：Floyd & Steinberg (1976)；Knuth "Digital halftones by dot diffusion" (1987)；Ulichney《Digital Halftoning》(1987) 与 void-and-cluster (1993)；Ostromoukhov "A Simple and Efficient Error Diffusion Algorithm" (SIGGRAPH 2001)；Chang, Alain, Ostromoukhov "Structure-aware error diffusion" (ACM TOG 2009)；Yliluoma ordered dithering（网络文章）；Riemersma dithering（compuphase.com）；Bill Atkinson 的 Macintosh 抖动（无原始论文，靠二手来源）。
- 色彩量化：Heckbert median cut (SIGGRAPH 1980)；Gervautz & Purgathofer octree (1990)；Wu (Graphics Gems II, 1992)；Zhang & Wandell CIEDE2000 (1997)；Oklab (Björ Ottosson, 2020)；CAM16-UCS。
- 空间离散：Kopf, Shamir, Peleg "Content-Aware Image Downscaling" (ACM TOG 2013)；Öztireli & Gross "Perceptually based Image Downscaling" (ACM TOG 2015)；Weber 等 "Rapid, Detail-Preserving Image Downscaling" (2016)；Germer 等 "Pixelated Image Abstraction" (2020)；Han 等 "Deep Unsupervised Pixelization" (SIGGRAPH Asia 2018)。
- 电子纸：E Ink Spectra 6 的公开规格与厂商图像处理建议；Waveshare / Seeed / GoodDisplay 的 Spectra 6 示例代码。

## 3. 规模决策 (Scale Decision)

**结论：复杂多领域调研 → 使用 researcher 子代理。**

理由：问题横跨学术论文、专利、开源代码、厂商资料、社区 / 逆向论坛五个证据域，且需要对已有文档做引用审计；单一主代理直接检索会超出"3–10 次工具调用"的直接检索范围。

- **researcher × 6**（T1–T6，见任务台账），并行派出。
- **verifier × 1**：草稿完成后强制执行，加内联引用并逐条核验 URL。
- **reviewer × 1**：必须在 verifier 产出 `-cited.md` **之后**单独派出，不得与 verifier 同批。
- **综合写作由主代理完成**，不委托子代理写报告。

### 工具映射（降级模式记录）

| 工作流点名工具 | 本环境 | 处理 |
| --- | --- | --- |
| `web_search` | `WebSearch` | 直接使用 |
| `fetch_content` | `WebFetch`、`mcp__web_reader__webReader` | 直接使用 |
| `subagent`（`tasks` / `concurrency` / `failFast`） | `Agent`（仅 `description` / `prompt` / `subagent_type`） | 每个任务一次 `Agent` 调用，同批并行；无 `failFast` 键，失败任务在台账中记录后继续 |
| Feynman `alpha_search` / `feynman alpha` | 不可用 | 论文检索改用 `WebSearch`；在 provenance 中记为阻塞 |
| `memory_remember` | 不可用 | 计划不写入记忆；在 provenance 中记为阻塞 |
| `rg` | 可用 | 用于修订后的磁盘核验 |

## 4. 任务台账 (Task Ledger)

每项任务的简报在确认后写入 `outputs/.plans/image-discretization-algorithms-T<n>.md`，再派发。子代理角色提示词取自 `.agents/skills/deep-research/references/agents/{researcher,verifier,reviewer}.md`。

| ID | 角色 | 范围 | 对应问题 | 输出文件 | 状态 |
| --- | --- | --- | --- | --- | --- |
| T1 | researcher | 学术论文 · 色彩离散与幅度离散：误差扩散 / 有序抖动 / 蓝噪声 / 结构感知抖动 / 彩色量化 / 感知色彩空间；含学习型抖动综述 | KQ1, KQ2, KQ3 | `outputs/.drafts/image-discretization-algorithms-research-papers-dithering.md` | 待开始 |
| T2 | researcher | 学术论文 · 空间离散与像素艺术化：降采样、边缘保持、内容自适应、显著性、ML 像素化、像素画后处理 | KQ1, KQ4 | `outputs/.drafts/image-discretization-algorithms-research-papers-pixelation.md` | 待开始 |
| T3 | researcher | GitHub / 开源实现：**逐条核实**已有 HTML 文档中的全部 GitHub / gist / PyPI 链接；发现并精读高价值仓库的核心源码（算法步骤、参数、许可证） | KQ2, KQ3, KQ4, KQ8 | `outputs/.drafts/image-discretization-algorithms-research-github.md` | 待开始 |
| T4 | researcher | 专利与许可：Google Patents 等检索 E Ink 及显示 / 图像处理厂商的相关专利（US / CN / JP / KR / EP），记录权利人、优先权日、状态；开源许可证与自由实施风险 | KQ6 | `outputs/.drafts/image-discretization-algorithms-research-patents.md` | 待开始 |
| T5 | researcher | 社区与逆向论坛：Lospec、Pixelation、Reddit、HN、知乎、B站、吾爱破解、看雪等；闭源工具算法线索与实操经验（仅线索） | KQ7 | `outputs/.drafts/image-discretization-algorithms-research-community.md` | 待开始 |
| T6 | researcher | 六色电子纸专用：Spectra 6 实测色域与论文、gamma / 色调映射补偿、厂商推荐流程与示例代码、多色电子纸抖动研究；**核实**已有 HTML 文档中电子纸相关条目的描述 | KQ5, KQ8 | `outputs/.drafts/image-discretization-algorithms-research-epaper.md` | 待开始 |
| S1 | 主代理 | 更新台账与核验日志；检查六份研究文件是否落盘、是否达到最低产出（证据表 ≥5 条、带编号来源、覆盖率状态） | — | 本文件 | 待开始 |
| D1 | 主代理 | 综合写作：`outputs/.drafts/image-discretization-algorithms-draft.md`（执行摘要、按问题组织的研究发现、证据支撑的分歧与局限、开放问题、对 TodooCard 的适用性与路线图） | 全部 | `outputs/.drafts/image-discretization-algorithms-draft.md` | 待开始 |
| V1 | verifier | 加内联引用、逐条核验 URL、合并来源编号、删除无法溯源的断言 | — | `outputs/.drafts/image-discretization-algorithms-cited.md` | 待开始 |
| R1 | reviewer | 对抗式证据完整性审查（FATAL / MAJOR / MINOR + 内联批注） | — | `outputs/.drafts/image-discretization-algorithms-verification.md` | 待开始 |
| F1 | 主代理 | 修复 FATAL；修订超过 3 处时整篇重写为 `-revised.md`；用 `rg` 做磁盘核验 | — | `outputs/.drafts/image-discretization-algorithms-revised.md`（如需要） | 待开始 |
| DL | 主代理 | 复制最终稿到 `docs/`，写 provenance，核对全部产物存在 | — | `docs/image-discretization-algorithms.md`、`docs/image-discretization-algorithms.provenance.md` | 待开始 |

## 5. 核验日志 (Verification Log)

| ID | 核验项 | 方法 | 结果 | 日期 |
| --- | --- | --- | --- | --- |
| VC1 | 每条内联引用的 URL 可访问且内容支持该断言 | verifier 用 `WebFetch` 逐条访问 | 待执行 | — |
| VC2 | 已有 HTML 文档引用的仓库 / 链接真实存在且描述相符 | T3 / T6 逐条核实并给出对照表 | 待执行 | — |
| VC3 | 数值类断言（系数表、年份、卷期、专利号、色度值）可溯源到论文页、仓库源码或专利页 | verifier + reviewer | 待执行 | — |
| VC4 | 引用完整性：无孤立 `[N]`、无未被引用的来源 | reviewer | 待执行 | — |
| VC5 | 修订落地：被删除的措辞已不存在、替换措辞已存在 | `rg` 对最终稿检查 | 待执行 | — |
| VC6 | 产物齐全：plan / draft / cited / final / provenance 均在磁盘上 | `ls -la` | 待执行 | — |

## 6. 决策日志 (Decision Log)

| ID | 决策 | 理由 | 时间 |
| --- | --- | --- | --- |
| D1 | 最终交付到 `docs/`（用户指定），过程产物留在 `outputs/`（工作流默认位置） | 用户指令优先于工作流默认路径；`outputs/` 未被 `.gitignore` 覆盖，会显示为未跟踪目录，是否忽略由用户决定 | 计划阶段 |
| D2 | 最终稿为 Markdown（`.md`），与 `docs/` 现有 Markdown 文档一致；**不改动**已有的 `docs/image-discretization-algorithms.html`（不同扩展名，不会覆盖） | 工作流产物格式即 Markdown；保留旧文档便于对照审计结果 | 计划阶段 |
| D3 | Slug 取 `image-discretization-algorithms` | 与已有 HTML 文档同名，便于关联 | 计划阶段 |
| D4 | 采用降级工具映射（见第 3 节） | Feynman 专用工具与 `memory_remember` 在本环境不可用 | 计划阶段 |
| D5 | 不抓取 PDF 正文；论文以摘要页 / arXiv HTML / 作者主页为据 | 工作流明文规定，避免 PDF 解析崩溃 | 计划阶段 |
| D6 | 破解 / 逆向论坛仅作**只读线索来源**；不下载、不运行破解或闭源二进制，不协助绕过许可；相关断言标注 low confidence 并尽量找到一手来源（官方文档、源码）交叉验证 | 研究算法不需要获取侵权物；线索价值在于指出"用了什么算法"，而该信息可在合法来源中验证 | 计划阶段 |
| D7 | 专利部分只报告页面所示事实与**风险提示**，不构成法律意见 | 自由实施（FTO）判断需要专利律师 | 计划阶段 |
| D8 | 范围以"一般性算法调研"为主，TodooCard 适用性作为独立章节与路线图 | 用户提问是一般性的；项目锚点来自仓库上下文 | 计划阶段 |
| D9 | 不修改项目源码、不新增实现 | 本次请求是调研与文档 | 计划阶段 |

## 7. 交付物结构（预计）

1. 执行摘要
2. 术语与分类框架（三个离散维度）
3. 色彩离散：调色板映射与感知色彩空间
4. 幅度离散：抖动算法谱系（误差扩散 / 有序抖动 / 路径扩散 / 学习型）
5. 空间离散：降采样与像素艺术化
6. 六色电子纸专用处理
7. 专利与许可证风险
8. 社区与闭源工具线索（标注可信度）
9. 已有文档引用审计结果
10. 对 TodooCard 的适用性评估与落地路线图
11. 证据支撑的分歧、局限与开放问题
12. 来源列表

## 8. 中断与续作记录

### 8.1 中断（2026-11-30 23:48）

- 六个 researcher（T1–T6）同时因模型额度上限中断，错误码 1308，额度于 2026-12-01 03:52 重置。
- 中断时磁盘上的状态：

| 任务 | 输出文件 | 中断时内容 |
| --- | --- | --- |
| T1 | `...-research-papers-dithering.md` | 只有空骨架（739 字节）。子代理报告：搜索工具被限流、只返回无链接的"记忆内容"，已拒绝将其作为证据 |
| T2 | `...-research-papers-pixelation.md` | 1 条证据（Kopf 等 2013）+ 1 处对计划种子线索的更正（标题是 "Content-**Adaptive**"，第三作者是 **Peers** 而非 Peleg） |
| T3 | `...-research-github.md` | **文件不存在**。审计结果（23 个仓库 + 2 个 gist 已用 GitHub API 核实存在，若干描述不符）只在子代理上下文里 |
| T4 | `...-research-patents.md` | 1 件已打开的专利（US10353266B2，E Ink） |
| T5 | `...-research-community.md` | R3（Atkinson 来历）5 条来源 |
| T6 | `...-research-epaper.md` | 3 条 E Ink 官方来源 |

### 8.2 续作方案（2026-12-01 06:50 起）

| ID | 决定 | 理由 |
| --- | --- | --- |
| D10 | 不重新派出 researcher，用消息恢复原有六个子代理，保留其已抓取的上下文 | 重来会重复消耗额度，且丢失已核实内容 |
| D11 | 分两步：第一步只要求"把已核实内容写盘、不做新检索"；第二步由主代理按报告的优先级分配小额调用预算续作，并要求每 3–5 次调用落盘一次 | 上次六个子代理全速并行约 12 分钟就耗尽额度；先保住成果，再控制后续消耗 |
| D12 | 续作时要求优先用 `WebFetch` 的定向提示取内容，少用整页抓取；`WebSearch` 若返回无链接的结果视为限流，不得当作证据 | 控制子代理上下文体积；T1 已遇到限流返回无链接内容的情况 |
| D13 | verifier 阶段用 `curl` / `gh api` 批量做 URL 存活检查，`WebFetch` 只用于核对关键断言与来源内容是否相符 | 逐条用 `WebFetch` 重抓全部来源成本过高 |
| D14 | 主代理在等待期间补做的本地工作记入 `outputs/.drafts/image-discretization-algorithms-local-baseline.md`（现有实现事实清单、Ostromoukhov 系数索引检查脚本与日志） | 为"现有实现差距"一节提供可追溯的本地证据；未修改项目源码 |

## 9. 执行记录（2026-12-01 至 2026-12-02）

### 9.1 再次中断与调整

| 时间 | 事件 | 处理 |
| --- | --- | --- |
| 12-01 07:16 | T3b（GitHub 续作）因 5 小时额度上限中断；中断前已把 Part B、Part C、dithr 核实写入文件，只有文件头尾的状态表没更新 | 不再续跑，综合时以文件主体内容为准 |
| 12-01 12:04 | T1c、T2c（alphaXiv 论文重做）因**每周 / 月度额度上限**（错误码 1310）中断；T1c 已读 8 篇并写入，T2c 已读 3 篇并写入 | 不再恢复（恢复旧子代理每次调用约 30–60 万 token，不划算），在 provenance 中记为部分完成 |
| 全程 | 子代理的 `WebSearch` 大部分被限流，限流时返回无链接的"凭记忆"文本 | 全部弃用；改用 OpenAlex / Crossref 元数据接口、alphaXiv、Google Patents 查询接口、Hacker News Algolia 接口 |

### 9.2 决策日志（续）

| ID | 决策 | 理由 |
| --- | --- | --- |
| D15 | 用户于 12-01 要求"重新配置 alphaXiv MCP 后把论文研究重做一次"，据此解除计划 D5 的"不读 PDF 正文"限制：论文正文通过 alphaXiv 的 `answer_pdf_queries` 按问题读取 | 用户的明确指示优先于工作流默认的谨慎规定；每篇论文的"返回页"都记录在读到的范围里 |
| D16 | 论文重做交给两个全新子代理（T1c、T2c），而不是恢复上下文已经很大的 T1 / T2 | 控制额度消耗 |
| D17 | 恢复的旧子代理只用于"把已核实内容写盘"这一步，不再让它们检索 | 一次写盘调用也要 55–115 万 token |
| D18 | 草稿分四个部分文件写入（part1、part2、part4a、part4b、part3），再合并为 `-draft.md` | 单次写入过大容易中断；上下文被压缩后也能从文件继续 |
| D19 | 草稿阶段用方括号键（如 `[D-A3]`、`[G-C3]`）指向研究笔记里的证据编号，由 verifier 合并成统一编号的来源列表并核验 URL | 主代理不必把六份笔记的来源清单全部载入上下文 |
| D20 | 专利部分只报告页面事实与风险提示；"接口命中、页面未打开"的候选单列，不视为已核实 | Google Patents 对自动访问限流，权利要求多数没读到 |

### 9.3 任务台账（最终状态）

| 任务 | 状态 | 说明 |
| --- | --- | --- |
| T1 / T1b（论文 · 抖动） | 部分完成 | 24 条证据：2 条二手页面、6 个一手网页、16 组 Crossref 书目；原始论文的摘要与正文均未读到 |
| T1c（alphaXiv 重做） | 部分完成（额度中断） | 读了 8 篇论文正文：半色调理论综述、深度强化学习半色调、k-means 量化与色彩空间、多级 Floyd–Steinberg、二维码嵌入半色调、ΔE_NS、Oklch+、加权 ΣΔ；电子纸方向与有序抖动方向没轮到 |
| T2 / T2c（论文 · 降采样 / 像素化） | 部分完成 | alphaXiv 重做读了 Kopf 2013、SD-πXL、PixelBench 三篇正文；Öztireli & Gross 2015 的开放副本两次超时 |
| T3 / T3b（GitHub） | 基本完成 | 29 个链接的存在性与元数据、9 个条目的源码级核实、dithr 系数表全量比对；文件头尾的状态表停留在第一步，算法参数速查表一节未填 |
| T4 / T4b（专利与许可证） | 部分完成 | 打开 4 件专利页面（1 件读到权利要求）、另 12 件仅为接口命中；10 个仓库的许可证经 API 核查；像素画专利方向受阻 |
| T5 / T5b（社区与论坛） | 见 provenance | 第一步只有 Atkinson 来历（9 个来源、16 条线索）；续作结果以 `...-research-community.md` 为准 |
| T6 / T6b（六色电子纸） | 基本完成 | 22 条证据；厂商流程、已有文档描述核实、色调映射依据均已写入；学术论文方向受阻 |
| 主代理本地工作 | 完成 | `...-local-baseline.md`、`simulate_ostromoukhov_index.py` 与日志、`fetch_paper_abstracts.py` 与日志 |
| D1（草稿） | 进行中 | 五个部分文件 → `...-draft.md` |
| V1 / R1 / F1 / DL | 待执行 | — |

### 9.4 核验日志（执行中）

| ID | 核验项 | 方法 | 结果 |
| --- | --- | --- | --- |
| VC1 | 每条内联引用的 URL 可访问且内容支持该断言 | verifier：批量 HTTP 存活检查 + 关键断言的内容核对 | 待执行 |
| VC2 | 已有 HTML 文档引用的仓库 / 链接真实存在且描述相符 | T3 / T6：29 个链接 + 9 个条目的源码级核实 | 已执行：25 个 GitHub 条目全部存在；逐条结论见研究笔记与草稿第 11 节 |
| VC3 | 数值类断言可溯源 | verifier + reviewer；本地数值见 [S1][S2] 的脚本日志 | 待执行 |
| VC4 | 引用完整性（无孤立引用、无未引用来源） | reviewer | 待执行 |
| VC5 | 修订落地（旧措辞已删、新措辞已在） | `rg` 检查最终稿 | 待执行 |
| VC6 | 产物齐全 | `ls -la` | 待执行 |
| VC7 | Ostromoukhov 系数表与 dithr 的全量比对 | T3b 脚本化比对 256 项 | 已执行：256 项 (d1, d2, d3) 全部一致 |
| VC8 | 本地实现的系数索引行为 | Python 复现脚本 [S1] | 已执行：两张真实图像上 47%–61% 的像素落到第 0 行；未运行 Swift 原代码 |
| VC1 | 引用与 URL | 脚本把 145 个引用键映射到 138 个来源并批量检查存活；verifier 对 15 项关键断言回到来源核对 | 已执行。100 个 URL 中 83 个正常，其余为拦截或限流（逐条标注）；15 项中 11 项支持、2 项部分支持（已软化）、2 项未能核实（Adobe 403、Google Patents 503） |
| VC3 | 数值类断言 | verifier 与两轮 reviewer 把第 12.2 节的 15 个数字与脚本日志比对；verifier 逐句核对 5 篇 arXiv 论文与 Ostromoukhov 摘要 | 已执行。一致；另发现并改正一处指标名称写错（20.73 → 5.37 是平均颜色误差，不是明度对比误差） |
| VC4 | 引用完整性 | 脚本按首次出现编号；正文最大编号 138，第 15 节列出 138 条 | 已执行。无孤立引用，无未引用来源 |
| VC5 | 修订落地 | `rg` 核对旧措辞与新措辞的行号；修订脚本对每处替换断言恰好命中一次 | 已执行。第一次生成时漏掉 FATAL 项（最大公因数），磁盘核验发现后补上并重新生成；第二轮复审确认 13 项全部落地，另清理 2 处 MINOR |
| VC6 | 产物齐全 | `ls` | 已执行，见 9.5 |

### 9.5 审查与交付（2026-12-02）

| ID | 决定 | 理由 |
| --- | --- | --- |
| D21 | 引用键到编号的转换、来源列表的生成、URL 批量存活检查用脚本完成；verifier 只负责内容核对 | 机械转换交给脚本更可靠，也让 verifier 不必把约 300 KB 的研究笔记读进上下文 |
| D22 | 第一轮审查（FATAL 1 / MAJOR 4 / MINOR 8）后，按工作流再跑一轮范围很小的复审 | 工作流要求修复 FATAL 后再审一次；第二轮确认修订落地并另找出 2 处 MINOR |
| D23 | 修订稿由脚本从 `cited.md` 生成（`make_revision.py`），而不是手工逐处编辑或整篇重写 | 每处替换都可断言、可复现；脚本第一次运行时漏掉 FATAL 项，正是靠"失败即不写盘 + 事后 `rg` 核验"发现的 |
| D24 | 最终交付 `docs/image-discretization-algorithms.md` 与 `docs/image-discretization-algorithms.provenance.md`；已有的 `docs/image-discretization-algorithms.html` 不改动 | 用户指定输出到 `docs/`；旧文档保留，报告第 11 节给出对它的审计 |

**产物清单：**

- `outputs/.plans/image-discretization-algorithms.md` 及 9 份简报
- `outputs/.drafts/image-discretization-algorithms-draft.md`（由 5 个部分文件合并）
- `outputs/.drafts/image-discretization-algorithms-draft-numbered.md`
- `outputs/.drafts/image-discretization-algorithms-cited.md`
- `outputs/.drafts/image-discretization-algorithms-revised.md`
- `outputs/.drafts/image-discretization-algorithms-verification.md`、`-verification-pass2.md`
- `outputs/.drafts/image-discretization-algorithms-local-baseline.md` 与 `-local-checks/`
- `docs/image-discretization-algorithms.md`、`docs/image-discretization-algorithms.provenance.md`
