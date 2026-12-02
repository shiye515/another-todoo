# 研究简报 T5：社区与逆向论坛（实操经验与闭源工具的算法线索）

- **项目:** image-discretization-algorithms（普通图片 → 离散像素图的算法调研）
- **角色:** researcher。先读 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/researcher.md`，遵守其"完整性戒律"与输出格式。
- **日期:** 2026-11-30
- **输出文件:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-research-community.md`
- **最终用途:** 主代理据此撰写中文调研报告 `docs/image-discretization-algorithms.md`。读者是要在 macOS / iOS App（Swift）里实现这些算法的开发者。目标设备：528×792 六色电子纸（黑 / 白 / 黄 / 红 / 蓝 / 绿），无灰阶，静态显示。

## 边界（必须遵守）

- 社区和逆向论坛在本任务中只是**只读的线索来源**：读取公开帖子和文章，提取"某工具用了什么算法、参数大致是什么、实践中哪些做法有效"。
- **不要**下载、安装或运行任何破解补丁、注册机、闭源二进制或其提取文件；**不要**协助绕过许可或授权校验；遇到纯讲如何破解某软件的帖子直接跳过，只取其中与图像算法有关的描述。
- 论坛断言默认标为 `low confidence`。能找到一手来源（官方文档、开源源码、作者博客）交叉验证的，写明验证来源并提升置信度；验证不了的，保留为线索并写明"未验证"。
- 不要编造帖子、作者、参数。没读到就写没读到。

## 工具规则（本环境的降级映射）

- 搜索用 `WebSearch`（工作流里的 `web_search`）。中英文都用。
- 取网页用 `WebFetch` 或 `mcp__web_reader__webReader`（工作流里的 `fetch_content`）。一个失败换另一个，再失败就记为 `unfetched`。许多论坛需要登录或屏蔽抓取，打不开就如实记录。
- 不要抓取 `.pdf`。不要 clone、不要下载、不要执行任何第三方代码或二进制。
- 本地可用 `Read`、`rg`、`grep` 读文件，用 `Write` / `Edit` 写输出文件。
- 今天是 2026-11-30。

## 要回答的问题

1. **从业者社区的实操经验。** Lospec、Pixelation 论坛、r/PixelArt、Hacker News、工具作者的技术博客、知乎、B站、V2EX、少数派、CSDN、掘金等，关于"照片转像素画"的推荐流程与常见坑：先降采样再上色还是反过来、逻辑像素尺寸怎么选、调色板怎么选（DB16 / DB32 / Endesga / PICO-8 等）、什么时候不该抖动（文字、轮廓、小面积细节）、抗锯齿为什么要关、孤点怎么清、轮廓用什么颜色。每条经验要注明出自谁、何时、置信度。
2. **Adobe Photoshop 的官方说明。** 索引颜色模式下的抖动选项（扩散 / 图案 / 杂色）与调色板选项（精确 / 感知 / 可选择 / 自适应 / 限制性 / 自定）各自含义；位图模式下的"扩散抖动"；马赛克、像素化、彩色半调滤镜。以 Adobe 官方帮助文档为准，并注明文档对算法只描述到什么程度。
3. **Atkinson 抖动的来历与传播。** MacPaint / Macintosh 时代的来源、为何被像素画和网页工具广泛采用、社区总结的视觉特点（对比度更高、细节损失更多等说法及其出处）。
4. **开源滤镜库里的像素化实现。** GPUImage 系列的 Pixellate 滤镜（Brad Larson）的算法要点；游戏引擎 / shader 社区的像素化做法（如 Shadertoy、Unity / Unreal 的像素化后期）。这些是公开源码，可作一手来源。
5. **国产 App 与社交平台的像素风效果线索。** 美图秀秀、醒图、抖音 / TikTok、微信小程序里的"像素风 / 像素画生成"效果，在吾爱破解（52pojie.cn）、看雪（kanxue.com）、知乎、CSDN、B站等处有无公开的算法分析或逆向记录（例如是否基于 GPUImage、是否有调色板量化步骤、是否做边缘保持）。只记录能打开并读到的内容。
6. **AI 像素画工具的处理管线。** Astropulse 的 pixelart 模型（作者博客与仓库）、Retro Diffusion、PixelLab、Stable Diffusion 的 pixel art 扩展 / LoRA 等，公开资料中对"生成后如何量化到调色板、如何对齐像素网格、如何清理杂点"的描述。只取公开资料。
7. **像素画着色中的色相偏移（hue shifting）。** 社区是否普遍建议暗部偏向冷色（蓝 / 紫）、亮部偏向暖色（黄）；如果成立，对"用黑 / 蓝 / 红 / 绿 / 黄 / 白六色表现明暗层次"的色阶排序有什么可借鉴的线索。请找 2–3 个有代表性的来源并标注置信度。
8. **六色 / 七色电子纸用户社区的调校经验。** Reddit、厂商论坛、MobileRead 等处，用户为了让照片在多色电子纸上好看，总结的预处理做法（对比度、饱和度、色调曲线、抖动算法选择）。只收集线索，论文与厂商资料由 T6 负责。

## 起始查询词（请扩展）

- photo to pixel art workflow lospec palette downscale tutorial
- reddit pixelart how to convert a photo into pixel art dithering tips outline
- Hacker News dithering error diffusion Atkinson
- Atkinson dithering MacPaint history Bill Atkinson
- Adobe help indexed color dither diffusion pattern noise perceptual adaptive palette
- Adobe help bitmap mode diffusion dither halftone screen custom pattern
- GPUImage pixellate filter algorithm source
- 美图秀秀 像素风 算法；醒图 像素化 滤镜 逆向；52pojie 像素风 算法；看雪 图像 抖动 算法
- astropulse pixelart blog；Retro Diffusion how it works；PixelLab app pixel art pipeline
- pixel art hue shifting shadows blue highlights yellow ramp
- hue shifting pixel art shading ramp
- 电子纸 多色 照片 抖动 经验 论坛；Inky Impression dithering photos forum

## 输出要求

- 用中文写笔记；帖子标题、工具名、人名保留原文，关键说法可附原文短引用。
- 结构：**线索表**（编号 | 说法 / 经验 | 出处（站点、作者、日期）| URL | 来源类型 | 置信度 | 是否已交叉验证（验证来源编号））→ **研究发现**（按上面 8 个问题分节，每条带 `[n]`）→ **编号来源列表** → **Coverage Status**（8 个问题逐个标 `done` / `blocked` / `needs follow-up`；列出因登录 / 屏蔽而打不开的站点）。
- 每个列入的 URL 必须是你本次实际打开过的，写明打开结果。
- 区分：直接读到的断言 / 多源推断 / 未解决问题。推断必须标 `inference`。
- 边搜边写入输出文件，不要把网页正文堆在上下文里。
- 建议规模：线索 20–35 条；工具调用约 50–90 次，边际收益递减时停止。
- 完成后只向主代理返回不超过 5 行的摘要：文件路径、线索数、最重要的 3 个发现、打不开的站点。
