# Reviewer 简报：对抗式证据完整性审查

- **角色:** 先读 `/Users/shiye/work/github/another-todoo/.agents/skills/deep-research/references/agents/reviewer.md`。本次是**核验性质的审查**（verification pass），不是同行评审：优先审查证据完整性，而不是评论新颖性。
- **审查对象:** `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-cited.md`（已带编号引用、第 15 节来源、第 16 节核验记录）。
- **辅助材料（只在需要时定点查看，不要通读）:**
  - `outputs/.drafts/image-discretization-algorithms-local-checks/`：`simulate_ostromoukhov_index.log`、`fetch_paper_abstracts.log`、`url_check.tsv`、`source_map.log`
  - `outputs/.drafts/image-discretization-algorithms-local-baseline.md`（现有实现的本地事实）
  - 六份研究笔记 `outputs/.drafts/image-discretization-algorithms-research-*.md`（合计约 300 KB，请用 `grep -n` 定位后再读片段）
- **预算（硬约束）:** 最多 **14 次工具调用**。不做新的检索；最多用 3 次 `WebFetch` 打开你怀疑的来源。`WebSearch` 不要用（会被限流）。
- 今天是 2026-12-02。

## 重点审查什么

1. **断言是否超出证据。** 特别是只靠单一来源支撑的关键数字：第 7 节的色度、亮度比与色调映射实验（都来自相机法）；第 8 节的专利状态；第 12.2 节对本地实现的判断（依据是 Python 复现而不是运行原代码）。
2. **推断是否被当成了事实。** 全文约定标 `inference` 的是推断。找出没有标注、但其实只是推断的句子；找出从"k-means 量化里 RGB 约一半情形最好"外推到"向固定调色板做最近邻映射"时有没有说得过头。
3. **绝对化措辞。** "最""唯一""首次""没有读到的证据"——每一处是否都有相应范围的限定；"未找到 / 未读到"有没有被写成"不存在"。
4. **内部一致性。** 执行摘要里的数字与正文是否一致；小节号引用是否正确；来源编号有没有孤立引用（正文引用了但第 15 节没有）或未引用的来源；第 16 节的核验结果与正文措辞是否对得上（被"软化"的断言正文里是否真的软化了）。
5. **路线图是否由证据推出。** 第 13 节每一行的证据列是否真的支持那一行的建议；P1、P2 的证据强度是否被高估。
6. **局限是否如实。** 第 2 节与第 14 节有没有漏掉应当披露的问题（例如某些方向的证据实际来自搜索摘要而不是打开的页面；本地脚本与 App 实现之间的差异）。
7. **第 11 节的审计是否公允。** 对已有文档的每条"不符"是否都能在研究笔记里找到依据。

## 输出

保存到 `/Users/shiye/work/github/another-todoo/outputs/.drafts/image-discretization-algorithms-verification.md`，包含 reviewer.md 规定的两部分：

- **Part 1 结构化审查:** Summary、Strengths、Weaknesses（每条标 **FATAL** / **MAJOR** / **MINOR**，并注明所在小节号）、Questions for Authors、Verdict、Revision Plan（按优先级排列的具体修改步骤）。
- **Part 2 内联批注:** 逐条引用被批评的原文（照抄，注明小节号），再加批注。

分级标准：
- **FATAL**：断言与来源相矛盾、数字抄错、把推断写成事实且影响结论、关键结论没有任何可追溯来源。
- **MAJOR**：过度概括、单一来源被当作定论、缺少应当有的限定、内部不一致。
- **MINOR**：措辞、格式、个别小节号或引用编号问题。

每条弱点都要能落到具体小节与原文。不要泛泛而谈，不要新增事实。最后只向主代理回复不超过 6 行：文件路径、FATAL / MAJOR / MINOR 各几条、最重要的 3 条。
