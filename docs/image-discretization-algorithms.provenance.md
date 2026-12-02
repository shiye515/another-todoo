# Provenance: 普通图片转离散像素图的算法调研

- **Date:** 2026-12-02（调研始于 2026-11-30）
- **Rounds:** 3 轮证据收集（首轮六路并行 → 因额度中断后分批续作 → 用 alphaXiv 重做论文部分）+ 1 轮引用核验 + 2 轮对抗式审查
- **Verification:** **PASS WITH NOTES**（关键断言经两个独立子代理核对并复审；未核实与受阻项见下文"未核实与已知局限"）
- **Plan:** `outputs/.plans/image-discretization-algorithms.md`
- **Final brief:** `docs/image-discretization-algorithms.md`（133,886 字节，17 节，约 2.1 万汉字）
- **Research files:** 见下文"过程产物"

## 来源统计

**报告最终引用 138 个来源**（第 15 节，按首次出现编号；正文引用的最大编号也是 138，没有孤立引用，也没有未被引用的来源）。按读取等级：

| 等级 | 数量 | 说明 |
| --- | --- | --- |
| 本地研究笔记的小节 | 37 | 指向六份研究笔记里的具体小节，作为可追溯的中间证据 |
| 仓库与源码（GitHub） | 23 | 读过 README、核心源码文件或许可文件 |
| 研究笔记 · 六色电子纸 | 18 | E Ink 官网页面、厂商文档、开发板库、社区实测 |
| 研究笔记 · 社区线索 | 15 | Adobe 官方文档、作者博客、Hacker News 讨论与评论 |
| 研究笔记 · 抖动 / 半色调 | 14 | 一手网页（Yliluoma、Riemersma、Oklab、CIEDE2000）、维基百科、Crossref 书目 |
| 论文正文（alphaXiv） | 11 | 10 篇 arXiv 论文 + Kopf 2013（经作者站点的 PDF 地址） |
| 专利与许可证笔记 | 7 | 4 件打开了页面的专利 + Justia 补读 + 一次搜索结果 |
| 本地（读源码） | 6 | `macos/Services/*.swift` 的事实清单 |
| 研究笔记 · 降采样 / 像素化 | 3 | |
| 官方文档 / SDK 头文件 | 3 | Apple Core Image 文档、ImageMagick、Pillow |
| 论文摘要（接口返回） | 2 | OpenAlex / Crossref 返回的摘要与书目 |
| 仅书目 | 2 | |
| 线索（未打开 / 未找到） | 3 | 只出现在"待核实线索"的语境里 |
| 本地脚本输出 | 1 | `simulate_ostromoukhov_index.log` |

**存活检查（2026-12-02，`url_check.tsv`）：** 100 个 URL，83 个返回 2xx；11 个 403（ACM DL 5、Adobe 2、Justia 2、ScienceDirect 1、其他 1）；4 个 503（Google Patents 对本机限流）；1 个 429；1 个 404（已知不存在的 `astropulse/pixelart` README）。被拦截的页面在调研期间由抓取工具读到过内容，报告第 15 节逐条标注。

**研究笔记里记录但未进入报告的来源**：六份笔记合计约 367 KB，含大量书目、接口命中但未打开的专利候选、被限流的搜索记录与待核实线索；报告只引用了其中能落到具体断言的部分。

## Sources rejected（弃用或降级）

- **限流搜索返回的无链接"记忆文本"。** 多份笔记记录了其中的事实错误（错误的 DOI、页码、作者）。全部弃用，没有进入任何断言。
- **计划阶段凭既往常识给出的三条 ACM DOI**：`10.1145/383259.383316`（实为 WordsEye）、`10.1145/1618452.1618489`（实为 Virtual spherical lights）、`10.1145/800250.807292`（无内容）。已换成 Crossref 核实的正确 DOI（报告 2.3 节有更正表）。
- **`astropulse/pixelart`**：仓库不存在；相关的是 `Astropulse/pixeldetector`。
- **"Shih 等，Pixelization and Abstraction of Portraits" 与 "Germer 等，Pixelated Image Abstraction（2020）"**：没有找到任何可核实来源，未进入正文结论，只在更正表里出现。
- **社区流传的几套"perceived"调色板**：三处是同一份来源不明的值互相复制，报告注明不构成多源验证。
- **被拦截、核验阶段无法由脚本复核的页面**（见"未核实与已知局限"）：保留，但注明内容以调研期间的抓取记录为准。

## 核验记录

| 核验项 | 方法 | 结果 |
| --- | --- | --- |
| 引用与来源一一对应 | 脚本 `build_source_map.py` + `apply_citations.py`（145 个引用键 → 138 个来源，0 缺失、0 残留） | 通过 |
| URL 存活 | 脚本批量检查 + GitHub API | 83 / 100 正常；其余为拦截或限流，逐条标注 |
| 关键断言内容核对 | verifier 子代理：15 项（5 篇 arXiv 论文逐句、Ostromoukhov 2001 摘要接口返回、paperlesspaper 页面、3 个 GitHub 仓库源码、E Ink 官网、surma.dev 等） | 11 项支持；2 项部分支持（已就地软化）；2 项未能核实（Adobe 403、Google Patents 503） |
| 本地数值 | verifier 与两轮 reviewer 都把第 12.2 节的 15 个数字与脚本日志逐项比对 | 一致 |
| 对抗式审查（第一轮） | reviewer 子代理，独立重抓 2 个页面、抽查 20 余处断言 | FATAL 1 / MAJOR 4 / MINOR 8，全部修订（报告第 17 节） |
| 对抗式审查（第二轮） | reviewer 子代理，范围限于修订是否落地 | 13 项全部确认落地；另发现 2 处 MINOR，已修订；无 FATAL / MAJOR |
| 修订落盘 | `rg` 核对旧措辞已消失、新措辞已出现；修订脚本对每处替换断言恰好命中一次 | 通过 |

**核验中发现并修正的主代理错误（如实披露）：**

1. **算术错误。** 初稿把 528 与 792 的最大公因数写成 24，并称之为"算术事实"。正确值是 264。第一轮 reviewer 发现，脚本复算后改正。
2. **指标名称写错。** 初稿把 20.73 → 5.37 ΔE00 写成"明度对比误差"；原页面该列是平均颜色误差（Mean color error ΔE00），比较的是编辑器默认设置与"实测色板 + 中等提升"。verifier 核对时只确认了数字、没有发现标签错误；第一轮 reviewer 指出数字无法复现（其抓取把 20.73 截成了 0.73）；主代理重抓原页面后确认数字属实、标签写错，已改正，并注明调色板与色调提升是同时改变的。
3. **措辞强于来源。** Yliluoma 的 gamma 校正、Ostromoukhov 的"PSNR 最高"、E Ink 四个页面的"同一措辞"三处，已按核实到的原话改写。
4. **修订脚本曾漏掉 FATAL 项。** 第一次生成修订稿时，最大公因数的修正没有进替换清单；磁盘核验发现后补上，重新生成。

## 未核实与已知局限

1. **专利。** 只有 4 件的页面被打开，其中只有 1 件读到权利要求；US10467984B2（与六色调色板抖动主题最接近）的权利要求没有读到，核验阶段 Google Patents 返回 503、Justia 未重试。另有 12 件只是查询接口返回的书目。"像素画生成"方向没有任何已核实条目。报告第 8 节只做事实整理与风险提示，不是法律意见。
2. **Adobe 两页的引语**（第 9.1 节）以研究笔记的记录为准，核验阶段返回 403。
3. **经典论文多数只有摘要或书目**：Ostromoukhov 2001、Structure-aware 2009、Ulichney 1993、Knuth 1987、Heckbert 1982 等。Ostromoukhov 论文全文未读（作者站点有反爬保护，alphaXiv 也只取到验证页）。
4. **Ostromoukhov 索引缺陷的判断**基于按代码原样写的 Python 复现，没有运行 Swift 原代码或 App 的测试目标；真实图像的重采样用的是 `sips` 而不是 Core Graphics。报告 12.2 节列出了全部保留项。
5. **TodooCard 的面板归属未核实**；六色电子纸的全部定量数据来自其他 Spectra 6 类面板，且都是相机法（精度约 ±6 ΔE00）。
6. **四个方向没有读到可引用的来源**：多色电子纸的学术文献、逆向 / 破解论坛（用户最初点名的方向之一）、国产 App 的像素风效果、色相偏移。报告 9.6 节如实列出。
7. **若干子分项未完成**：Zhou & Fang 2003、迟滞误差扩散、向量误差扩散、并行误差扩散、Bayer 1973 的原始论文、降采样滤波器的系统比较、像素画后处理的规范，均停在书目或"未找到"。

## 过程说明（降级与中断）

| 事项 | 情况 | 处理 |
| --- | --- | --- |
| `memory_remember` | 本环境不可用 | 计划没有写入记忆；以 `outputs/.plans/` 下的文件代替 |
| Feynman `alpha_search` 等论文工具 | 本环境不可用 | 首轮改用 `WebSearch` 与 Crossref；2026-12-01 用户重新配置 alphaXiv MCP 并要求重做论文研究后，改用 alphaXiv 读取了 11 篇论文的相关页面 |
| `WebSearch` 限流 | 子代理的大部分搜索被限流，限流时返回无链接的"凭记忆"文本 | 全部弃用；改用 OpenAlex / Crossref / Semantic Scholar 的元数据接口、Google Patents 查询接口、Hacker News Algolia 接口 |
| "不读 PDF 正文"的工作流默认规定 | 用户明确要求用 alphaXiv 重做论文研究 | 对 alphaXiv 读取的论文解除该限制；每篇都记录了"返回页"范围，未返回的页面视为未读 |
| 额度中断 | 2026-11-30 与 12-01 两次触及 5 小时额度上限，12-01 一次触及每周 / 月度上限 | 每次都先把已核实内容写盘再停止；T1c、T2c 的 alphaXiv 重做因此只完成了一部分 |
| 子代理预算 | verifier 用了 27 次工具调用（上限 24），超出的 3 次用于重试一次未命中的编辑 | 已披露；其余子代理都在预算内 |
| `outputs/` 目录 | 不在 `.gitignore` 里，会显示为未跟踪 | 是否纳入版本控制或忽略由用户决定 |

## 过程产物

**计划与简报**（`outputs/.plans/`）

- `image-discretization-algorithms.md`（计划、台账、核验日志、决策日志）
- `image-discretization-algorithms-T1.md` … `-T6.md`（首轮 researcher 简报）
- `image-discretization-algorithms-step2.md`（续作简报）
- `image-discretization-algorithms-papers-alphaxiv.md`（alphaXiv 论文重做简报与检索替代接口）
- `image-discretization-algorithms-verifier.md`、`-reviewer.md`（核验与审查简报）

**研究笔记**（`outputs/.drafts/`，合计约 367 KB）

- `image-discretization-algorithms-research-papers-dithering.md`（95 KB）
- `image-discretization-algorithms-research-papers-pixelation.md`（52 KB）
- `image-discretization-algorithms-research-github.md`（71 KB；文件头尾的状态表停留在第一步，以主体内容为准）
- `image-discretization-algorithms-research-epaper.md`（63 KB）
- `image-discretization-algorithms-research-patents.md`（44 KB）
- `image-discretization-algorithms-research-community.md`（42 KB）

**草稿与核验**（`outputs/.drafts/`）

- `image-discretization-algorithms-draft-part1.md`、`-part2.md`、`-part4a.md`、`-part4b.md`、`-part3.md`、`-draft.md`（带引用键的草稿）
- `image-discretization-algorithms-draft-numbered.md`（脚本转为编号引用后）
- `image-discretization-algorithms-cited.md`（verifier 输出）
- `image-discretization-algorithms-revised.md`（修订稿，与 `docs/` 下的终稿逐字节一致）
- `image-discretization-algorithms-verification.md`（第一轮审查）
- `image-discretization-algorithms-verification-pass2.md`（第二轮审查）

**本地基线与检查脚本**（`outputs/.drafts/`）

- `image-discretization-algorithms-local-baseline.md`：现有 Swift 实现的事实清单（带文件行号）
- `image-discretization-algorithms-local-checks/`：
  - `simulate_ostromoukhov_index.py` 与 `.log`：按代码原样复现 Ostromoukhov 路径，比较两种系数索引方式
  - `fetch_paper_abstracts.py` 与 `.log`：从 OpenAlex / Semantic Scholar / Crossref 取 12 篇论文的元数据与摘要
  - `build_source_map.py`、`source_map.tsv`、`source_map.log`、`url_check.tsv`：引用键到来源的映射与存活检查
  - `apply_citations.py`：把引用键转为编号并生成第 15 节
  - `make_revision.py`：按审查意见生成修订稿，每处替换断言恰好命中一次

**复现命令**（在仓库根目录执行）

```sh
python3 -I outputs/.drafts/image-discretization-algorithms-local-checks/simulate_ostromoukhov_index.py "$PWD" \
  outputs/.drafts/image-discretization-algorithms-local-checks/tmp/logo_528x792.bmp \
  outputs/.drafts/image-discretization-algorithms-local-checks/tmp/screenshot_528x792.bmp
python3 -I outputs/.drafts/image-discretization-algorithms-local-checks/fetch_paper_abstracts.py
```

本次调研没有修改任何项目源码，没有 clone、下载或执行任何第三方代码。
