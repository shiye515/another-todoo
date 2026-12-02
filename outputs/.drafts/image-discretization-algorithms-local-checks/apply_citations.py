#!/usr/bin/env python3
"""Replace [KEY] citation keys in the draft with numbered citations and append a Sources section.

Inputs (under outputs/.drafts/):
  image-discretization-algorithms-draft.md
  image-discretization-algorithms-local-checks/source_map.tsv   key, title, url, grade
  image-discretization-algorithms-local-checks/url_check.tsv    url, result, final
Output:
  image-discretization-algorithms-draft-numbered.md

Numbering: by first appearance in the draft. Keys that resolve to the same http(s) URL share one
number. Local-file / research-note keys get their own entries (they are distinct sections).

Usage: python3 -I apply_citations.py <repo_root>
"""
import os
import re
import sys

RUN_FULL = re.compile(r"((?:\[(?:[DPGENC]-(?:[A-Za-z0-9]+(?:\.[0-9]+)?|§[^\]]+))\]|\[S[12]\]|\[L-§\d+\]|\[L\])+)")

NOTE_FILE = {
    "D": "image-discretization-algorithms-research-papers-dithering.md",
    "P": "image-discretization-algorithms-research-papers-pixelation.md",
    "E": "image-discretization-algorithms-research-epaper.md",
    "N": "image-discretization-algorithms-research-patents.md",
    "C": "image-discretization-algorithms-research-community.md",
    "G": "image-discretization-algorithms-research-github.md",
}


def main():
    drafts = os.path.join(sys.argv[1], "outputs", ".drafts")
    checks = os.path.join(drafts, "image-discretization-algorithms-local-checks")
    text = open(os.path.join(drafts, "image-discretization-algorithms-draft.md"), encoding="utf-8").read()
    # the key legend only makes sense for the keyed draft; swap it for a pointer to the Sources section
    text = text.replace("> **引用标记：** 草稿阶段用方括号键指向研究笔记里的证据编号（对照表见 2.4 节）。",
                        "> **引用标记：** 方括号编号对应第 15 节的来源，按首次出现排序。")
    legend_start = text.index("### 2.4 引用键对照")
    legend_end = text.index("\n## ", legend_start)
    text = (text[:legend_start]
            + "### 2.4 引用方式\n\n正文里的方括号编号对应第 15 节的来源列表，按首次出现排序；每个来源条目末尾标注读取等级与 2026-12-02 的存活检查结果。"
              "草稿阶段使用的引用键（指向各研究笔记的证据编号）保留在 `outputs/.drafts/image-discretization-algorithms-local-checks/source_map.tsv` 里，便于回溯。\n"
            + text[legend_end:])

    info = {}
    for line in open(os.path.join(checks, "source_map.tsv"), encoding="utf-8"):
        if line.startswith("key\t"):
            continue
        parts = line.rstrip("\n").split("\t")
        if len(parts) >= 4:
            info[parts[0]] = {"title": parts[1], "url": parts[2], "grade": parts[3]}
    status = {}
    for line in open(os.path.join(checks, "url_check.tsv"), encoding="utf-8"):
        if line.startswith("url\t"):
            continue
        parts = line.rstrip("\n").split("\t")
        if len(parts) >= 2:
            status[parts[0]] = parts[1]

    def status_note(url):
        if not url.startswith("http"):
            return "本地文件"
        s = status.get(url, "未检查")
        if s.startswith("gh:") and "error" not in s:
            return "存活检查通过（GitHub API：%s）" % s[3:]
        if s.startswith("2"):
            return "存活检查通过（HTTP %s）" % s
        if s.startswith("403"):
            return "站点拦截脚本访问（HTTP 403）；调研期间经抓取工具读到内容"
        if s.startswith("503"):
            return "站点限流（HTTP 503）；调研期间经抓取工具读到内容"
        if s.startswith("404"):
            return "HTTP 404（笔记中已记录为不存在）"
        return "存活检查失败（%s）" % (s or "无结果")

    numbers, order, alias = {}, [], {}

    def number_for(key):
        src = info[key]
        ident = src["url"] if src["url"].startswith("http") else key
        if ident not in numbers:
            numbers[ident] = len(order) + 1
            order.append(ident)
            alias[ident] = []
        alias[ident].append(key)
        return numbers[ident]

    missing = sorted({k for m in RUN_FULL.finditer(text) for k in re.findall(r"\[([^\]]+)\]", m.group(1)) if k not in info})

    def repl(m):
        keys = re.findall(r"\[([^\]]+)\]", m.group(1))
        nums = sorted({number_for(k) for k in keys if k in info})
        return "[" + ", ".join(str(n) for n in nums) + "]"

    body = RUN_FULL.sub(repl, text)

    out = [body.rstrip("\n"), "", "## 15. 来源", "",
           "> 编号按在正文中的首次出现排序。每条依次给出：标题、链接或本地路径、读取等级、2026-12-02 的存活检查结果。"
           "标注“调研期间经抓取工具读到内容”的站点对脚本访问返回 403 / 503，其内容以研究笔记里的记录为准。", ""]
    for ident in order:
        n = numbers[ident]
        key0 = alias[ident][0]
        src = info[key0]
        url = src["url"]
        if url.startswith("http"):
            where = url
        elif url.startswith("outputs/") or "/" in url:
            where = "`%s`" % url
        else:
            prefix = key0.split("-")[0]
            where = "`outputs/.drafts/%s`" % NOTE_FILE.get(prefix, "")
        keys_note = "（引用键：%s）" % "、".join(dict.fromkeys(alias[ident])) if len(alias[ident]) > 1 else ""
        out.append("%d. %s — %s — %s — %s%s" % (n, src["title"], where, src["grade"], status_note(url), keys_note))
    out.append("")
    out.append("本地检查脚本与日志：`outputs/.drafts/image-discretization-algorithms-local-checks/`"
               "（`simulate_ostromoukhov_index.py` 及日志、`fetch_paper_abstracts.py` 及日志、`build_source_map.py`、"
               "`source_map.tsv`、`url_check.tsv`）。")
    out.append("")
    open(os.path.join(drafts, "image-discretization-algorithms-draft-numbered.md"), "w", encoding="utf-8").write("\n".join(out))

    leftover = re.findall(r"\[(?:[DPGENC]-[^\]\s]{1,40}|S[12]|L(?:-§\d+)?)\]", body)
    print("sources: %d; citations replaced in body: %d runs; missing keys: %d %s" % (
        len(order), len(RUN_FULL.findall(text)), len(missing), missing))
    print("leftover bracket keys after replacement: %d %s" % (len(leftover), sorted(set(leftover))[:10]))
    print("output bytes: %d" % os.path.getsize(os.path.join(drafts, "image-discretization-algorithms-draft-numbered.md")))


if __name__ == "__main__":
    main()
