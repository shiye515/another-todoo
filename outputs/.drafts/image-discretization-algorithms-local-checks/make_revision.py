#!/usr/bin/env python3
"""Apply the review fixes to the cited draft and write the revised draft.

Every substring replacement asserts an exact hit count; line replacements replace one whole line
identified by its prefix.  Run from anywhere:  python3 -I make_revision.py <repo_root>
"""
import os
import sys

DRAFTS = os.path.join(sys.argv[1], "outputs", ".drafts")
SRC = os.path.join(DRAFTS, "image-discretization-algorithms-cited.md")
DST = os.path.join(DRAFTS, "image-discretization-algorithms-revised.md")

SUBS = [  # (old, new, expected count)
    ("**状态：** 已完成引用核验（结果见第 16 节）", "**状态：** 终稿（引用核验与对抗式审查后的修订见第 16、17 节）", 1),
    # W1 (FATAL): gcd of 528 and 792 is 264, not 24
    ("528 = 2⁴·3·11，792 = 2³·3²·11，最大公因数 24；可整除两边的尺寸只有 1、2、3、4、6、8、12、24（24 时逻辑网格为 22×33）。这是算术事实，不是来源结论。",
     "528 = 2⁴·3·11，792 = 2³·3²·11，最大公因数是 264（2³·3·11）；能整除两边的尺寸是 264 的全部因数：1、2、3、4、6、8、11、12、22、24、33、44、66、88、132、264"
     "（例如 24 时逻辑网格为 22×33，33 时为 16×24，264 时为 2×3）。这是算术事实，不是来源结论。", 1),
    ("可整除 528×792 的只有 1、2、3、4、6、8、12、24",
     "可整除 528×792 的尺寸是 264 的因数：1、2、3、4、6、8、11、12、22、24、33、44、66、88、132、264", 1),
    # W9 inference marker in the executive summary
    ("一大段只能靠空间混色表现。", "一大段只能靠空间混色表现（`inference`）。", 1),
    # W2 metric label in the executive summary
    ("S 曲线（g = 1.25）加彩度 ×1.30 把明度对比误差从 20.73 降到 5.37 ΔE00；",
     "与编辑器默认设置相比，“实测色板 + 中等提升”（S 曲线 g = 1.25 加彩度 ×1.30）把平均颜色误差从 20.73 降到 5.37 ΔE00；"
     "另一组实验里中等提升把照片误差从 5.30 降到 5.12，强提升则回升到 6.72；", 1),
    # W6
    ("社区与论坛是覆盖最弱的一块，", "社区与论坛与专利同为覆盖最弱的两块，", 1),
    ("专利是本次调研覆盖最弱的一块。", "专利与社区论坛是本次调研覆盖最弱的两块。", 1),
    # W7
    ("| 12 篇，均为 arXiv", "| 11 篇，均为 arXiv", 1),
    # W13
    ("8-bit RGB 上的欧氏距离 [", "8-bit RGB 上的欧氏距离平方 [", 1),
    # W11
    ("多个独立来源一致 [32, 67, 68]", "多个来源一致（其中维基百科条目引用的就是另两篇博客，见 9.2 节）[32, 67, 68]", 1),
    # W3
    ("在 RL 半色调论文的对比里，它的 PSNR 最高，SSIM / CSSIM 低于该方法 [19]。",
     "在 RL 半色调论文的对比表里，它在误差扩散方法中 PSNR 最高（同表另列的搜索类方法 DBS 为 33.987，更高），SSIM / CSSIM 低于该方法 [19]。", 1),
    # W4
    ("作者强调 gamma 校正必不可少，", "作者称 gamma 校正（γ ≈ 2.2）在理论上仍能改进结果，", 1),
    # N1 (second review pass): leftover of W4 in the disagreements table
    ("Yliluoma 要求 gamma 校正", "Yliluoma 称 gamma 校正在理论上仍能改进结果", 1),
    ("| 需 gamma 校正与惩罚项 |", "| 作者建议做 gamma 校正；朴素版本需要惩罚项 |", 1),
    ("Yliluoma 需要 gamma 校正与惩罚项；", "Yliluoma 的朴素版本需要惩罚项，作者建议做 gamma 校正；", 1),
    # Q2 attribution
    ("客户方的话：", "客户方 Aura 的 CTO 兼联合创始人 Eric Jensen 的话：", 1),
    # W2 in 12.3; N2 (second review pass): palette and boost change together in that comparison
    ("温和的 S 曲线加彩度提升显著降低明度对比误差 [14]",
     "与编辑器默认设置相比，“实测色板 + 中等提升”把照片的平均颜色误差从 20.73 降到 5.37 ΔE00"
     "（调色板与色调提升同时改变，不能单独归因于色调映射）[14]", 1),
    # W5 / W8 in the section 16 intro
    ("paperlesspaper、Adobe、surma.dev、bisqwit.iki.fi、Google Patents 各经一次 `WebFetch` 核对；",
     "paperlesspaper、surma.dev、bisqwit.iki.fi 各经一次 `WebFetch` 核对；Adobe 与 Google Patents 尝试核对但分别返回 403 与 503，未独立复核（见 16.3）；", 1),
    ("选色差异 33.09 / 48.46 / 41.72 / 44.01）", "选色差异 33.09 / 48.46 / 41.72 / 44.01 / 22.61）", 1),
    ("### 16.2 部分支持（已就地软化 3 处）\n",
     "### 16.2 部分支持（已就地软化 3 处）\n\n> 以下三条对应核验清单的第 9 项（E Ink）与第 12 项（bisqwit.iki.fi）；同一项在不同正文位置的问题分别记录。\n", 1),
    # serpentine wording: the source table only says "Measured colors, Floyd–Steinberg"
    ("实测色板加蛇形 Floyd–Steinberg", "实测色板加 Floyd–Steinberg", None),
    ("实测色板 + 蛇形 Floyd–Steinberg", "实测色板 + Floyd–Steinberg", None),
]

LINES = {  # line prefix -> replacement for the whole line
    "| S 曲线 + 彩度提升 |":
        "| S 曲线 + 彩度提升 | 页面上有两组数字。①“默认照片设置与中等提升”对比表：编辑器默认（Auto / Natural）的平均颜色误差 ΔE00 为 20.73，"
        "“实测色板 + 中等提升”（g = 1.25、chroma ×1.30）为 5.37；同一表的 “Lightness contrast ΔL*” 一列为 39.23 对 12.20，“Chroma C*” 一列为 48.7 对 34.20"
        "（页面没有解释这两列是测量值还是偏差）。②橙色照片表：校准参考的照片误差 5.30，中等提升 5.12，强提升（g = 1.50、×1.65）6.72；"
        "对应的 “Lightness contrast ΔL*” 为 10.63、13.25、14.91 | 厂商定量实验（相机法，7.3\"） | [14] |",
    "- 页面显示的届满日都比":
        "- 两件 E Ink 专利页面显示的届满日比“优先权日 + 20 年”晚一到两年（US10353266B2：2036-03-31 对 2034-09-26；US10467984B2：2038-03-12 对 2037-03-06），"
        "原因未读到，可能与期限调整有关（`inference`）。US9811923B2 只晚约 4 个月；WO2022094384A1 的 2023-05-02 是该国际申请自身的显示值，不适用 20 年估算。",
    "| **P3** |":
        "| **P3** | 所有误差扩散变体默认蛇形扫描 | [58, 62, 71]（均为实现者自述或采用事实，无对照数据） | 小 | 低到中 |",
    "| 7 | docs.paperlesspaper.de":
        "| 7 | docs.paperlesspaper.de/panels/dke-7-inch | 六墨水 CIELAB 65.5 / 22.9 / 27.4 / 69.5 / 32.4 / 41.8；交叉验证 6.31 / 最大 16.87 ΔE00；黑三位置最大 14.51；"
        "实测色板 + Floyd–Steinberg 3.33–3.58 对纯色板 5.42；最近色不抖动颗粒 0.83、误差 10.41，数字均证实。"
        "**更正（修订稿）：**20.73 → 5.37 在原页面属于 “Mean color error ΔE00” 一列（编辑器默认对“实测色板 + 中等提升”），正文原先把它标成了明度对比的误差，已改正；"
        "主代理修订时再次抓取该页，另核对到橙色照片表的 5.30 → 5.12 → 6.72（g = 1.50、×1.65）。 |",
    "3. **第 4.5 节表格行（原句）**": None,  # tail replaced below
}

TAIL_SUBS = [
    ("3. **第 4.5 节表格行（原句）**", "同类措辞的第 5.2 节", "同类措辞的第 5.2、5.4、13 节已在修订稿中一并改写（见第 17 节）。"),
]

REVISION_LOG = """
## 17. 修订记录

> 2026-12-02。依据 reviewer 的对抗式审查（`outputs/.drafts/image-discretization-algorithms-verification.md`：FATAL 1 / MAJOR 4 / MINOR 8）以及主代理对两处来源的再次抓取，由脚本逐处替换生成修订稿（`outputs/.drafts/image-discretization-algorithms-local-checks/make_revision.py`，每处替换都断言恰好命中一次）。

| 编号 | 级别 | 位置 | 问题 | 处理 |
| --- | --- | --- | --- | --- |
| W1 | FATAL | 6.4、13 | 把 528 与 792 的最大公因数算成 24，并称“可整除两边的尺寸只有 1 到 24”。正确值是 264（2³·3·11） | 改为 264 及其 16 个因数：1、2、3、4、6、8、11、12、22、24、33、44、66、88、132、264（已用脚本复算，全部整除两边） |
| W2 | MAJOR（复核后定性为指标名称写错） | 1、7.3、12.3、16.1 | 正文把 20.73 → 5.37 ΔE00 写成了明度对比的误差。主代理再次抓取原页面：该列是 “Mean color error ΔE00”，比较的是编辑器默认设置与“实测色板 + 中等提升”；reviewer 的重抓把 20.73 截成了 0.73。同页另一组数字：橙色照片的照片误差 5.30 → 5.12 → 6.72 | 改正指标名称，补入两组数字与同一表的 “Lightness contrast ΔL*”“Chroma C*” 两列；16.1 条目 7 的记录同步更正 |
| W3 | MAJOR | 5.1 | “PSNR 最高”没有限定范围，而同表的 DBS 更高 | 限定到误差扩散方法，并注明 DBS 为 33.987 |
| W4 | MAJOR | 5.2、5.4、13 | “gamma 校正必不可少”与核实到的原话不符 | 改为“作者称在理论上仍能改进结果”“作者建议做 gamma 校正” |
| W5 | MAJOR | 16 导语 | 把 Adobe 页面写成“经 WebFetch 核对”，实际是 403 未复核 | 改为“尝试核对但返回 403，未独立复核” |
| W6 | MINOR | 1、8.1 | 两处都自称“覆盖最弱的一块” | 统一为“专利与社区论坛是覆盖最弱的两块” |
| W7 | MINOR | 2.1 | “论文正文 12 篇”与第 15 节的 11 条对不上 | 改为 11 篇 |
| W8 | MINOR | 16 | 导语漏了第 5 个选色差异 22.61；第 9、12 项下落不明 | 补上 22.61；在 16.2 开头注明三条对应第 9、12 项 |
| W9 | MINOR | 1 | 执行摘要里的推断句没有标 `inference` | 加标注 |
| W10 | MINOR | 8.2 | “届满日都晚一到两年”对四件专利不全成立 | 限定到两件 E Ink 专利，并说明另外两件的情况 |
| W11 | MINOR | 5.1 | “多个独立来源一致”夸大了独立性 | 改为“多个来源一致（维基百科条目引用的就是另两篇博客）” |
| W12 | MINOR | 13 | P3 的证据强度没有在路线图里体现 | 证据列注明“均为实现者自述或采用事实”，确定性改为“低到中” |
| W13 | MINOR | 3.1 | “欧氏距离”与别处的“欧氏距离平方”不一致 | 统一为“欧氏距离平方” |
| Q2 | 复核 | 7.1 | reviewer 未能逐字匹配九色新闻稿里的客户引语 | 主代理再次抓取：原句 “With nine base colors, our dithering algorithm has more to work with” 逐字存在，出自 Aura 的 CTO 兼联合创始人 Eric Jensen；该页不含 “advanced color imaging algorithm”、“4096”、“60,000”。正文补上了说话人 |
| 额外 | 更正 | 1、4.3、7.3、13 | “实测色板加蛇形 Floyd–Steinberg”：原页面的表格行只写 “Measured colors, Floyd–Steinberg”，“蛇形”来自研究笔记，本次复核没有逐字确认 | 删去“蛇形”二字；蛇形扫描本身的依据另见 5.1 节 |

| N1 | MINOR（第二轮复审） | 14.1 | 分歧表里还留着一句“Yliluoma 要求 gamma 校正”，是 W4 的漏网残留 | 改为“Yliluoma 称 gamma 校正在理论上仍能改进结果” |
| N2 | MINOR（第二轮复审） | 12.3 | 把 20.73 → 5.37 的降幅单独归因于色调提升，而原页面对比的是“编辑器默认”与“实测色板 + 中等提升” | 改为两项同时改变、不能单独归因 |

第二轮复审的记录：`outputs/.drafts/image-discretization-algorithms-verification-pass2.md`（W1–W13 与 Q2 全部确认落地；第 7.3 节的 12 个数字经重抓原页面逐项证实；除 N1、N2 外无新问题）。专利的权利要求多数没读到（第 8 节）；Adobe 两页与 Google Patents 的内容只以研究笔记的记录为准（第 16.3 节）；多色电子纸的学术文献、逆向 / 破解论坛、国产 App 的像素风效果、色相偏移四个方向没有读到可引用的来源（第 7.5、9.6 节）。
"""


def main():
    lines = open(SRC, encoding="utf-8").read().split("\n")
    text = "\n".join(lines)
    for old, new, expected in SUBS:
        n = text.count(old)
        if expected is None:
            if n == 0:
                raise SystemExit("no hit for: %s" % old)
        elif n != expected:
            raise SystemExit("expected %d hit(s), found %d for: %s" % (expected, n, old))
        text = text.replace(old, new)
        print("ok x%d: %s" % (n, old[:46]))

    lines = text.split("\n")
    for prefix, new in LINES.items():
        idx = [i for i, ln in enumerate(lines) if ln.startswith(prefix)]
        if len(idx) != 1:
            raise SystemExit("line prefix matched %d lines: %s" % (len(idx), prefix))
        i = idx[0]
        if new is None:
            for start, anchor, tail in TAIL_SUBS:
                if prefix == start:
                    pos = lines[i].index(anchor)
                    lines[i] = lines[i][:pos] + tail
        else:
            lines[i] = new
        print("line replaced: %s" % prefix)
    text = "\n".join(lines).rstrip("\n") + "\n" + REVISION_LOG
    open(DST, "w", encoding="utf-8").write(text)
    print("written: %s (%d bytes, %d lines)" % (DST, os.path.getsize(DST), text.count("\n")))


if __name__ == "__main__":
    main()
