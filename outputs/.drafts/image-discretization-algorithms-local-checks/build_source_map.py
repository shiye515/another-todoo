#!/usr/bin/env python3
"""Build a key -> source map for the draft and run a liveness check on every mapped URL.

Inputs  (all under outputs/.drafts/):
  image-discretization-algorithms-draft-part*.md       draft parts containing [KEY] citations
  image-discretization-algorithms-research-*.md         research notes with numbered source lists
Outputs (under outputs/.drafts/image-discretization-algorithms-local-checks/):
  source_map.tsv   key <TAB> title <TAB> url <TAB> grade
  url_check.tsv    url <TAB> http status or gh result <TAB> final url / note
  source_map.log   keys used in the draft but missing from the map, and other warnings

Usage: python3 -I build_source_map.py <repo_root>
"""
import concurrent.futures
import glob
import os
import re
import subprocess
import sys

URL_RE = re.compile(r"https?://[^\s），；`]+")


def clean(url):
    """Drop markdown/paren artefacts from a scraped URL."""
    url = url.rstrip(".,;:`")
    if "(" not in url:
        url = url.rstrip(")")
    return url
KEY_RE = re.compile(r"\[((?:D|P|G|E|N|C|L)-(?:[A-Za-z0-9]+(?:\.[0-9]+)?|§[^\]]+))\]|\[([SL]|S[12]|L-§\d+)\]")
UA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36"

ARXIV = {
    "D-A1": ("Krahmer & Veselovska 2024, The Mathematics of Dots and Pixels (arXiv 2406.12760)", "https://arxiv.org/abs/2406.12760", "论文正文（alphaXiv）"),
    "D-A2": ("Jiang et al. 2023, Efficient Halftoning via Deep Reinforcement Learning (arXiv 2304.12152)", "https://arxiv.org/abs/2304.12152", "论文正文（alphaXiv）"),
    "D-A3": ("Maitra 2026, Optimized k-means color quantization ... (arXiv 2601.19117)", "https://arxiv.org/abs/2601.19117", "论文正文（alphaXiv）"),
    "D-A4": ("Belousov et al. 2026, Dithering Defense (arXiv 2605.23065)", "https://arxiv.org/abs/2605.23065", "论文正文（alphaXiv）"),
    "D-A5": ("Duda 2012, Embedding grayscale halftone pictures in QR Codes using Correction Trees (arXiv 1211.1572)", "https://arxiv.org/abs/1211.1572", "论文正文（alphaXiv）"),
    "D-A6": ("Mirjalili, Luo, Cui, Morovic 2019, A color-difference formula for evaluating color pairs with no separation (arXiv 1904.11293)", "https://arxiv.org/abs/1904.11293", "论文正文（alphaXiv）"),
    "D-A7": ("Uchida 2026, Oklch+ (arXiv 2606.05255)", "https://arxiv.org/abs/2606.05255", "论文正文（alphaXiv）"),
    "D-A8": ("Krahmer & Veselovska 2022, Enhanced Digital Halftoning via Weighted Sigma-Delta Modulation (arXiv 2202.04986)", "https://arxiv.org/abs/2202.04986", "论文正文（alphaXiv）"),
    "P-A1.1": ("Kopf, Shamir, Peers 2013, Content-Adaptive Image Downscaling (author PDF)", "https://johanneskopf.de/publications/downscaling/paper/downscaling.pdf", "论文正文（alphaXiv，经 PDF 地址）"),
    "P-A1.2": ("Binninger & Sorkine-Hornung 2024, SD-πXL (arXiv 2410.06236)", "https://arxiv.org/abs/2410.06236", "论文正文（alphaXiv）"),
    "P-A1.3": ("Zhang et al. 2026, PixelBench (arXiv 2611.02540)", "https://arxiv.org/abs/2611.02540", "论文正文（alphaXiv）"),
    "P-A2.1": ("Weber et al. 2016, Rapid, detail-preserving image downscaling", "https://doi.org/10.1145/2980179.2980239", "仅摘要（Crossref）"),
    "P-A2.2": ("Han et al. 2018, Deep unsupervised pixelization", "https://doi.org/10.1145/3272127.3275082", "仅摘要（Crossref）"),
    "P-A2.3": ("Gerstner et al. 2013, Pixelated image abstraction with integrated user constraints", "https://doi.org/10.1016/j.cag.2012.12.007", "仅书目（Crossref）"),
    "P-A2.4": ("Öztireli & Gross 2015, Perceptually based downscaling of images", "https://doi.org/10.1145/2766891", "仅书目（OpenAlex / Crossref）"),
    "P-L4": ("Gerstner et al. NPAR 2012, Pixelated image abstraction (project page, lead)", "https://cragl.cs.gmu.edu/pixelate", "线索（未打开）"),
    "P-L7": ("Shang et al. 2021, Automatic portrait image pixelization (lead)", "https://www.sciencedirect.com/science/article/abs/pii/S009784932100008X", "线索（未打开）"),
    "P-L10": ("Wu et al. 2022, Make Your Own Sprites (lead)", "https://github.com/WuZongWei6/Pixelization", "线索（未打开）"),
    "P-L6": ("Germer 等 2020, Pixelated Image Abstraction：没有找到任何可核实的来源", "(无 URL；未找到)", "线索（未找到）"),
}

GH = "仓库 / 源码（GitHub）"
MANUAL_G = {
    "G-A": ("GitHub 笔记 Part A 审计表", "outputs/.drafts/image-discretization-algorithms-research-github.md#part-a", "本地研究笔记"),
    "G-A3": ("mieki256 gist, yliluoma_ordered_dither.py", "https://gist.github.com/mieki256/de2e21417528f724da4853cc30d9ef95", GH),
    "G-A4": ("GitHub 笔记 A-4 Part A 小结", "outputs/.drafts/image-discretization-algorithms-research-github.md#a-4", "本地研究笔记"),
    "G-A7": ("Konvetto/pngmint", "https://github.com/Konvetto/pngmint", GH),
    "G-A11": ("virtualritz/dithereens", "https://github.com/virtualritz/dithereens", GH),
    "G-A12": ("mblode/blue-noise-rust（旧名 mblode/blue-noise）", "https://github.com/mblode/blue-noise-rust", GH),
    "G-A13": ("mblode/blue-noise-typescript", "https://github.com/mblode/blue-noise-typescript", GH),
    "G-A17": ("dalpil/structure-aware-dithering", "https://github.com/dalpil/structure-aware-dithering", GH),
    "G-A18": ("matejlou/tetrapal", "https://github.com/matejlou/tetrapal", GH),
    "G-A19": ("asztr/BlueNoise", "https://github.com/asztr/BlueNoise", GH),
    "G-A21": ("yogthos/pixel-mosaic", "https://github.com/yogthos/pixel-mosaic", GH),
    "G-A22": ("gametorch/image_to_pixel_art_wasm", "https://github.com/gametorch/image_to_pixel_art_wasm", GH),
    "G-A23": ("dimtoneff/ComfyUI-PixelArt-Detector", "https://github.com/dimtoneff/ComfyUI-PixelArt-Detector", GH),
    "G-A24": ("aitjcize/epaper-image-convert", "https://github.com/aitjcize/epaper-image-convert", GH),
    "G-A25": ("paperlesspaper/epdoptimize", "https://github.com/paperlesspaper/epdoptimize", GH),
    "G-B3": ("GitHub 笔记 B3：Apple 平台积木（Apple 官方文档 + 本机 SDK 头文件）", "https://developer.apple.com/library/archive/documentation/GraphicsImaging/Reference/CoreImageFilterReference/index.html", "官方文档 / SDK 头文件"),
    "G-B4": ("GitHub 笔记 B4：对 Part A 描述性断言的升级核实", "outputs/.drafts/image-discretization-algorithms-research-github.md#b4", "本地研究笔记"),
    "G-C1": ("ImageOptim/libimagequant（COPYRIGHT、src/mediancut.rs、kmeans.rs、nearest.rs、remap.rs、pal.rs）", "https://github.com/ImageOptim/libimagequant", GH),
    "G-C2": ("makew0rld/dither v2 与 makew0rld/didder（dither.go、color_spaces.go、error_diffusers.go、ordered_ditherers.go、main.go、subcommands.go）", "https://github.com/makew0rld/dither", GH),
    "G-C3": ("robertkist/libdither（README、LICENSE、dither_errordiff.c、dither_varerrdiff.c、dither_ordered.c、dither_riemersma.c）", "https://github.com/robertkist/libdither", GH),
    "G-C4": ("giventofly/pixelit（src/pixelit.js、README）", "https://github.com/giventofly/pixelit", GH),
    "G-C5": ("IanManske/Okolors（okolors/src/lib.rs）", "https://github.com/IanManske/Okolors", GH),
    "G-F1": ("GitHub 笔记发现 F1：文档引用的 GitHub 仓库全部存在", "outputs/.drafts/image-discretization-algorithms-research-github.md#仅凭元数据可得的发现", "本地研究笔记"),
    "G-F4": ("GitHub 笔记发现 F4：许可证状态", "outputs/.drafts/image-discretization-algorithms-research-github.md#仅凭元数据可得的发现", "本地研究笔记"),
    "G-F9": ("pbkx/dithr（README、src/ 目录结构）", "https://github.com/pbkx/dithr", GH),
    "G-F10": ("tensorhead/dithering（PyPI 包 dithering，README）", "https://github.com/tensorhead/dithering", GH),
    "G-F12": ("ImageMagick 官方文档 Command-line Options", "https://imagemagick.org/command-line-options/", "官方文档"),
    "G-F13": ("Pillow 官方文档 Image Module（13.0.0）", "https://pillow.readthedocs.io/en/stable/reference/Image.html", "官方文档"),
    "G-F14": ("GitHub 笔记发现 F14：astropulse/pixelart 不存在，Astropulse/pixeldetector", "https://github.com/Astropulse/pixeldetector", GH),
    "G-F15": ("mrreplicart/sd-webui-pixelart", "https://github.com/mrreplicart/sd-webui-pixelart", GH),
    "G-dithr": ("pbkx/dithr：src/data/variable.rs 的 OSTROMOUKHOV_COEFFS 与 README References", "https://github.com/pbkx/dithr/blob/main/src/data/variable.rs", GH),
}
# audit row number -> index in the numbered source list of the GitHub note
G_AUDIT_ROW_TO_SOURCE = {1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7, 8: 8, 9: 9, 11: 10, 12: 11, 13: 12,
                         15: 13, 17: 14, 18: 15, 19: 16, 21: 17, 22: 18, 23: 19, 24: 20, 25: 21, 26: 22,
                         27: 23, 28: 24, 29: 25}

NOTES = {
    "D": "image-discretization-algorithms-research-papers-dithering.md",
    "P": "image-discretization-algorithms-research-papers-pixelation.md",
    "E": "image-discretization-algorithms-research-epaper.md",
    "N": "image-discretization-algorithms-research-patents.md",
    "C": "image-discretization-algorithms-research-community.md",
    "G": "image-discretization-algorithms-research-github.md",
}
SECTION_KEYS = {  # key -> (note, section marker text to grep)
    "D-§工具调用记录": ("D", "## 工具调用记录"), "D-§线索处置": ("D", "### 第二步线索处置"),
    "D-A": ("D", "## alphaXiv 重做"), "D-1.2": ("D", "1.2 Jarvis"), "D-1.7": ("D", "1.7 误差截断"),
    "D-1.11": ("D", "1.11 dot diffusion"),
    "P-§0.3": ("P", "## 0. 先读"), "P-§0.4": ("P", "## 0. 先读"), "P-A": ("P", "## alphaXiv 重做"),
    "E-§Q1": ("E", "### Q1"), "E-§Q2": ("E", "### Q2"), "E-§Q2-C": ("E", "**C. 社区"),
    "E-§Q3": ("E", "### Q3"), "E-§Q4": ("E", "### Q4"), "E-§Q5": ("E", "### Q5"),
    "E-§Q7": ("E", "### Q7"), "E-§Q7-8": ("E", "### Q7"), "E-§核实表": ("E", "## 已有文档描述核实表"),
    "N-§1.6": ("N", "### 1.6"), "N-§8.1": ("N", "### 8.1"), "N-§8.2": ("N", "### 8.2"), "N-§8.3": ("N", "### 8.3"),
    "N-§8.4": ("N", "### 8.4"), "N-§8.5": ("N", "### 8.5"), "N-§8.5.1": ("N", "### 8.5.1"),
    "C-§R3": ("C", "### 2.3"), "C-§2.1": ("C", "### 2.1"), "C-§2.2": ("C", "### 2.2"), "C-§2.5": ("C", "### 2.5"),
    "C-§2.6": ("C", "### 2.6"), "C-§2.7": ("C", "### 2.7"), "C-§4.2": ("C", "### 4.2"),
}
# sections whose first URL is not a real source link: pin the canonical page instead
SECTION_PINNED_URL = {"N-§8.1": "https://patents.google.com/patent/US10353266B2/en", "D-§线索处置": "https://doi.org/10.1145/383259.383326"}
LOCAL_BASELINE = "outputs/.drafts/image-discretization-algorithms-local-baseline.md"
LOCAL = {
    "L": ("现有实现的本地事实清单", LOCAL_BASELINE, "本地（读源码）"),
    "L-§1": ("本地基线 §1 现有管线", LOCAL_BASELINE, "本地（读源码）"),
    "L-§2": ("本地基线 §2 computeQuantized 的实现细节", LOCAL_BASELINE, "本地（读源码）"),
    "L-§3": ("本地基线 §3 lineart 变体", LOCAL_BASELINE, "本地（读源码）"),
    "L-§4": ("本地基线 §4 其他相关事实", LOCAL_BASELINE, "本地（读源码）"),
    "L-§5": ("本地基线 §5 Ostromoukhov 系数索引检查", LOCAL_BASELINE, "本地（读源码 + 脚本）"),
    "L-2": ("本地基线 §2：Ostromoukhov 系数索引（ImageProcessor.swift:606-620、676-678）", LOCAL_BASELINE, "本地（读源码）"),
    "S1": ("本地检查：simulate_ostromoukhov_index.log", "outputs/.drafts/image-discretization-algorithms-local-checks/simulate_ostromoukhov_index.log", "本地（脚本输出）"),
    "S2": ("本地检查：fetch_paper_abstracts.log（OpenAlex / Crossref 接口返回）", "outputs/.drafts/image-discretization-algorithms-local-checks/fetch_paper_abstracts.log", "论文摘要（接口返回）"),
}
GRADE_BY_PREFIX = {"D": "研究笔记（论文 / 一手网页 / 书目）", "P": "研究笔记（降采样 / 像素化）",
                   "E": "研究笔记（六色电子纸）", "N": "专利与许可证笔记", "C": "社区线索笔记", "G": "GitHub 笔记"}


def numbered_list(path):
    """Return {number: (title, url)} for the first '## ...来源列表' section of a note."""
    out, active = {}, False
    if not os.path.exists(path):
        return out
    for line in open(path, encoding="utf-8"):
        if line.startswith("## "):
            active = "来源" in line and "列表" in line
            continue
        if not active:
            continue
        m = re.match(r"^(\d{1,3})\.\s+(.*)", line.strip())
        if not m:
            if line.strip() == "" and out:
                continue
            continue
        body = m.group(2)
        urls = [clean(u) for u in URL_RE.findall(body)]
        head = body.split(urls[0])[0].rstrip(" —-–") if urls else body
        out[int(m.group(1))] = (head.strip(" （("), urls[0] if urls else "(无 URL)")
    return out


def load_section_lines(drafts_dir, note_prefix, marker):
    path = os.path.join(drafts_dir, NOTES[note_prefix])
    if not os.path.exists(path):
        return []
    lines, active = [], False
    for line in open(path, encoding="utf-8"):
        if marker.startswith("#") and line.startswith("#"):
            active = line.startswith(marker)
            continue
        if not marker.startswith("#"):
            active = marker in line
        if active:
            lines.append(line.rstrip("\n"))
            if len(lines) > 400:
                break
    return lines


def main():
    drafts_dir = os.path.join(sys.argv[1], "outputs", ".drafts")
    out_dir = os.path.join(drafts_dir, "image-discretization-algorithms-local-checks")
    lists = {p: numbered_list(os.path.join(drafts_dir, f)) for p, f in NOTES.items()}

    mapping = {}
    mapping.update(ARXIV)
    mapping.update(MANUAL_G)
    mapping.update(LOCAL)

    text = ""
    for part in sorted(glob.glob(os.path.join(drafts_dir, "image-discretization-algorithms-draft-part*.md"))):
        text += open(part, encoding="utf-8").read() + "\n"
    keys = sorted({(a or b) for a, b in KEY_RE.findall(text)})
    # drop the illustrative pattern keys used in the draft's own key legend (section 2.4)
    keys = [k for k in keys if not re.match(r"^[DPENC]-n$|^L-§n$|^E-§…$", k)]
    missing = []
    for key in keys:
        if key in mapping:
            continue
        m = re.match(r"([DPENC])-(\d+)$", key)
        if m:
            prefix, num = m.group(1), int(m.group(2))
            if num in lists[prefix]:
                title, url = lists[prefix][num]
                mapping[key] = (title, url, GRADE_BY_PREFIX[prefix])
                continue
            missing.append(key + "（编号不在该笔记的来源列表里）")
            continue
        m = re.match(r"G-A(\d+)$", key)
        if m and int(m.group(1)) in G_AUDIT_ROW_TO_SOURCE:
            src = G_AUDIT_ROW_TO_SOURCE[int(m.group(1))]
            if src in lists["G"]:
                title, url = lists["G"][src]
                if "api.github.com" in url:
                    url = url.replace("https://api.github.com/repos/", "https://github.com/").replace(
                        "https://api.github.com/gists/", "https://gist.github.com/")
                mapping[key] = ("审计条目 A%s：%s" % (m.group(1), title), url, GH)
                continue
        if key in SECTION_KEYS:
            note, marker = SECTION_KEYS[key]
            lines = load_section_lines(drafts_dir, note, marker)
            urls = []
            for ln in lines:
                urls.extend(clean(u) for u in URL_RE.findall(ln))
            pinned = SECTION_PINNED_URL.get(key)
            if pinned:
                urls = [pinned]
            mapping[key] = ("研究笔记小节 %s：%s" % (key, marker.lstrip("# ")),
                            urls[0] if urls else "(小节无 URL，见笔记)", "本地研究笔记")
            continue
        missing.append(key)

    with open(os.path.join(out_dir, "source_map.tsv"), "w", encoding="utf-8") as fh:
        fh.write("key\ttitle\turl\tgrade\n")
        for key in keys:
            if key in mapping:
                t, u, g = mapping[key]
                fh.write("%s\t%s\t%s\t%s\n" % (key, t.replace("\t", " "), u, g))

    urls = sorted({mapping[k][1] for k in keys if k in mapping and mapping[k][1].startswith("http")})

    def check(url):
        m = re.match(r"https://api\.github\.com/(repos|gists)/([^/]+/[^/]+|[^/]+)(/.*)?", url)
        if m:
            try:
                r = subprocess.run(["gh", "api", m.group(1) + "/" + m.group(2) + (m.group(3) or ""),
                                    "--jq", ".full_name // .html_url"], capture_output=True, text=True, timeout=30)
                return url, ("gh:" + r.stdout.strip()) if r.returncode == 0 else ("gh-error:" + r.stderr.strip()[:80])
            except Exception as exc:
                return url, "gh-error:" + str(exc)[:80]
        r = subprocess.run(["curl", "-sL", "-o", "/dev/null", "-w", "%{http_code}\t%{url_effective}", "--max-time", "40",
                            "-A", UA, url], capture_output=True, text=True, timeout=40)
        return url, r.stdout.strip() if r.returncode == 0 else "curl-error:%d" % r.returncode

    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        results = list(pool.map(check, urls))
    with open(os.path.join(out_dir, "url_check.tsv"), "w", encoding="utf-8") as fh:
        fh.write("url\tresult\tfinal\n")
        for url, res in results:
            parts = res.split("\t")
            fh.write("%s\t%s\t%s\n" % (url, parts[0], parts[1] if len(parts) > 1 else ""))

    with open(os.path.join(out_dir, "source_map.log"), "w", encoding="utf-8") as fh:
        fh.write("draft characters: %d\n" % len(text))
        fh.write("keys used: %d, mapped: %d, missing: %d\n" % (len(keys), len(keys) - len(missing), len(missing)))
        for k in missing:
            fh.write("MISSING %s\n" % k)
        bad = [(u, r) for u, r in results if not (r.split("\t")[0].startswith("2") or r.startswith("gh:") and "error" not in r)]
        fh.write("urls checked: %d, not-2xx-or-gh-error: %d\n" % (len(results), len(bad)))
        for u, r in bad:
            fh.write("CHECK %s -> %s\n" % (u, r.replace("\t", " ")))
    print(open(os.path.join(out_dir, "source_map.log"), encoding="utf-8").read())


if __name__ == "__main__":
    main()
