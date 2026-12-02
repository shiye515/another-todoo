# 研究简报 T2：学术论文 · 空间离散与像素艺术化（降采样 / 内容自适应 / 学习型像素化）

- **项目:** image-discretization-algorithms（普通图片 → 离散像素图的算法调研）
- **角色:** researcher。先读 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/researcher.md`，遵守其"完整性戒律"与输出格式。
- **日期:** 2026-11-30
- **输出文件:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-research-papers-pixelation.md`
- **最终用途:** 主代理据此撰写中文调研报告 `docs/image-discretization-algorithms.md`。读者是要在 macOS / iOS App（Swift）里实现这些算法的开发者。目标设备：528×792 六色电子纸（黑 / 白 / 黄 / 红 / 蓝 / 绿），无灰阶，静态显示。当前 App 的做法是把源图裁剪并重采样到 528×792 后直接做 1:1 调色板量化，没有"像素块"这一层。

## 工具规则（本环境的降级映射）

- 搜索用 `WebSearch`（工作流里的 `web_search`）。一次一个查询；同一主题换 3–5 个角度的查询词再下结论。
- 取网页用 `WebFetch` 或 `mcp__web_reader__webReader`（工作流里的 `fetch_content`）。一个失败换另一个，再失败就记为 `unfetched`。
- Feynman 的论文检索工具（`alpha_search` 等）在本环境不可用：论文请用 `WebSearch` 找摘要页、arXiv HTML 版、作者主页、ACM DL / IEEE / Springer 元数据页。
- **不要抓取 `.pdf` 链接。** 只有 PDF 的论文：引用其 URL，状态标 `PDF 全文未读（仅摘要 / 元数据）`，不得描述未读过的内容。
- 本地可用 `Read`、`rg`、`grep` 读文件，用 `Write` / `Edit` 写输出文件。不要 clone、不要下载、不要执行任何第三方代码或二进制。
- 今天是 2026-11-30。

## 要回答的问题

1. **降采样基础与混叠。** box / area 平均、bilinear、Lanczos、Mitchell–Netravali 等的出处与取舍；"缩小图像时应当用面积平均类滤波"的依据；降采样后再量化与先量化再降采样的顺序差异。
2. **内容自适应 / 边缘保持降采样。** Kopf、Shamir、Peleg "Content-Aware Image Downscaling"（ACM TOG 2013）；Öztireli & Gross "Perceptually based Image Downscaling"（ACM TOG 2015）；Weber 等 "Rapid, Detail-Preserving Image Downscaling"（2016）；其他相关工作（如 seam carving 用于缩放、基于显著性的缩放）。每篇记录：目标函数、复杂度、是否有代码、论文自述的局限。
3. **像素艺术化 / 像素化抽象。** Germer 等 "Pixelated Image Abstraction"（2020 及早期版本）；Shih 等 "Pixelization and Abstraction of Portraits"（ACM TOG，年份需核实）；Kopf 等论文中的 pixel art 应用；其他非真实感渲染领域的像素化工作。每篇记录：降采样率如何选、边缘 / 特征如何对齐到像素网格、调色板如何处理、如何保持轮廓可读。
4. **学习型像素化。** Han 等 "Deep Unsupervised Pixelization"（SIGGRAPH Asia 2018）；之后的工作（GAN、diffusion、pixel art LoRA、retro 风格模型）。每篇记录：是否需要成对数据、是否有开源权重与代码、许可证、能否配合固定调色板、推理开销。
5. **像素画后处理规范。** 孤点 / 噪点清理、jaggies 处理、轮廓清理、"不做抗锯齿"、像素簇对齐到网格等做法，有无论文或权威工程文章支撑。
6. **与 1:1 量化的比较。** 在固定低分辨率画布（如 528×792）上，"先降采样到逻辑像素网格再放大"与"直接 1:1 量化"相比，文献对观感 / 可读性有无结论；逻辑像素尺寸（2×、4× 等）的选择有无研究或经验法则。

**每篇论文请尽量记录:** 作者、年份、发表处、方法要点、参数、评价方式与数据集、代码 / 权重链接（如有）、读取状态。

## 起始查询词（请扩展，不要只用这些）

- "content-aware image downscaling" Kopf Shamir Peleg 2013
- "Perceptually based image downscaling" Oztireli Gross 2015
- "Rapid, detail-preserving image downscaling" Weber 2016
- "Pixelated image abstraction" Germer Godau
- "portrait pixelization" abstraction ACM Transactions on Graphics
- "deep unsupervised pixelization" Han SIGGRAPH Asia 2018
- pixel art generation diffusion model paper 2024 2025 fixed palette
- image downscaling aliasing area averaging Lanczos comparison anti-aliasing
- pixel art orphan pixels jaggies cleanup algorithm paper
- 中文：像素化 算法 论文；像素画 生成 深度学习；图像 缩小 边缘保持 自适应 降采样

## 输出要求

- 用中文写笔记；论文标题保留原文，关键定义或参数可附原文短引用。
- 按 researcher.md 的格式：**证据表**（编号、来源、URL、关键断言、类型、置信度、读取状态）→ **研究发现**（按上面 6 个问题分节，每条断言带 `[n]`）→ **编号来源列表** → **Coverage Status**（已直接核实 / 仍不确定 / 未能完成，6 个问题逐个标 `done` / `blocked` / `needs follow-up`）。
- 另附一张**方法速查表**：方法 → 输入 / 输出 → 是否需要训练 → 复杂度 → 是否有代码 → 出处编号。
- 每个列入的 URL 必须是你本次实际打开过的，写明打开结果（成功 / 404 / 需登录 / 被拦截）。打不开的只能注明"存在但未读取"，不得描述内容。
- 区分：直接读到的断言 / 多源推断 / 未解决问题。推断必须标 `inference`。
- 不要编造数字、指标、参数。没读到就写没读到。
- 边搜边写入输出文件，不要把网页正文堆在上下文里。
- 建议规模：证据表 12–25 条，质量优先于数量；工具调用约 40–70 次，边际收益递减时停止。
- 完成后只向主代理返回不超过 5 行的摘要：文件路径、条目数、最重要的 3 个发现、受阻项。
