#!/usr/bin/env python3
"""Local check: which rows of the Ostromoukhov coefficient table does the current
`ImageProcessor.computeQuantized(.ostromoukhov)` code path actually use?

Re-implements, in pure Python (stdlib only), the exact logic of
macos/Services/ImageProcessor.swift (`computeQuantized` + `diffuseError`, `.ostromoukhov`
branch) as of 2026-11-30, and reads the coefficient table straight out of
macos/Services/QuantizationAlgorithm.swift (no manual transcription).

Two index modes are simulated per image:
  as_is  - index = round(clamp(luma(quantization ERROR)))        <- what the code does
  intent - index = round(clamp(luma(current pixel value)))       <- what the code comment says

Usage:
  python3 -I simulate_ostromoukhov_index.py <repo_root> [image.bmp ...]
"""
import collections
import math
import re
import struct
import sys

# Same order as ImageProcessor.swift:567-574 (black, white, yellow, red, blue, green).
PALETTE = [(0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0)]


def load_table(path):
    text = open(path, encoding="utf-8").read()
    start = text.index("ostromoukhovCoefficients")
    open_bracket = text.index("= [", start) + 2  # skip the type annotation's own "[...]"
    body = text[open_bracket:text.index("]", open_bracket)]
    rows = [tuple(int(v) for v in m)
            for m in re.findall(r"\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)", body)]
    if len(rows) != 256:
        raise SystemExit("expected 256 coefficient rows, parsed %d" % len(rows))
    return rows


def nearest(r, g, b):
    # Mirrors the strict `<` comparison and palette order of the Swift code.
    best, best_d = PALETTE[1], float("inf")
    for p in PALETTE:
        d = (r - p[0]) ** 2 + (g - p[1]) ** 2 + (b - p[2]) ** 2
        if d < best_d:
            best_d, best = d, p
    return best


def simulate(pixels, w, h, table, mode):
    working = [float(v) for v in pixels]  # 3 floats per pixel, same as the Swift `working` buffer
    used = collections.Counter()
    out = [0] * (w * h)
    for y in range(h):
        reversed_row = y % 2 == 1
        direction = -1 if reversed_row else 1
        for step in range(w):
            x = w - 1 - step if reversed_row else step
            o = (y * w + x) * 3
            r, g, b = working[o], working[o + 1], working[o + 2]
            sel = nearest(r, g, b)
            out[y * w + x] = PALETTE.index(sel)
            er, eg, eb = r - sel[0], g - sel[1], b - sel[2]
            if mode == "as_is":
                luma = 0.299 * er + 0.587 * eg + 0.114 * eb
            else:
                luma = 0.299 * r + 0.587 * g + 0.114 * b
            luma = min(max(luma, 0.0), 255.0)
            # Same expression as Swift: Int((luma / 255.0 * 255.0).rounded()), .rounded() = half away from zero.
            v = luma / 255.0 * 255.0
            idx = int(math.floor(v + 0.5)) if v >= 0 else -int(math.floor(-v + 0.5))
            used[idx] += 1
            d1, d2, d3, s = table[idx]
            for (dx, dy), num in (((direction, 0), d1), ((-direction, 1), d2), ((0, 1), d3)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h:
                    no = (ny * w + nx) * 3
                    f = num / s
                    working[no] += er * f
                    working[no + 1] += eg * f
                    working[no + 2] += eb * f
    return used, out


def read_bmp(path):
    data = open(path, "rb").read()
    if data[:2] != b"BM":
        raise ValueError("not a BMP")
    offset = struct.unpack_from("<I", data, 10)[0]
    width, height = struct.unpack_from("<ii", data, 18)
    bpp = struct.unpack_from("<H", data, 28)[0]
    compression = struct.unpack_from("<I", data, 30)[0]
    if bpp not in (24, 32) or compression not in (0, 3):
        raise ValueError("unsupported BMP: bpp=%d compression=%d" % (bpp, compression))
    top_down = height < 0
    height = abs(height)
    bytes_pp = bpp // 8
    stride = (width * bytes_pp + 3) & ~3
    pixels = [0] * (width * height * 3)
    for row in range(height):
        src_row = row if top_down else height - 1 - row
        base = offset + src_row * stride
        for col in range(width):
            p = base + col * bytes_pp
            o = (row * width + col) * 3
            pixels[o], pixels[o + 1], pixels[o + 2] = data[p + 2], data[p + 1], data[p]  # BGR(A) -> RGB
    return pixels, width, height


def report(name, pixels, w, h, table):
    print("== %s (%dx%d, %d px)" % (name, w, h, w * h))
    results = {}
    for mode in ("as_is", "intent"):
        used, out = simulate(pixels, w, h, table, mode)
        results[mode] = out
        total = w * h
        top = used.most_common(6)
        print("  [%s] distinct rows used: %d / %d" % (mode, len(used), len(table)))
        for idx, n in top:
            d1, d2, d3, s = table[idx]
            print("      row %3d (%d,%d,%d)/%d -> %6.2f%% of pixels" % (idx, d1, d2, d3, s, 100.0 * n / total))
        print("      share of pixels that fell to row 0: %.2f%%" % (100.0 * used.get(0, 0) / total))
    a, b = results["as_is"], results["intent"]
    diff = sum(1 for i in range(len(a)) if a[i] != b[i])
    print("  pixels whose chosen palette colour differs between as_is and intent: %.2f%%"
          % (100.0 * diff / len(a)))


def main():
    repo = sys.argv[1]
    table = load_table(repo + "/macos/Services/QuantizationAlgorithm.swift")
    print("coefficient table rows parsed from Swift source: %d" % len(table))

    w, h = 256, 64
    ramp = []
    for y in range(h):
        for x in range(w):
            ramp += [x, x, x]
    report("synthetic horizontal gray ramp", ramp, w, h, table)

    w, h = 64, 64
    report("synthetic solid 8-bit gray 128", [128] * (w * h * 3), w, h, table)

    w, h = 256, 256
    grad = []
    for y in range(h):
        for x in range(w):
            v = (x + (255 - y)) // 2
            grad += [v, v, v]
    report("synthetic 2D gray gradient", grad, w, h, table)

    for path in sys.argv[2:]:
        try:
            pixels, w, h = read_bmp(path)
        except Exception as exc:  # keep going; report the failure
            print("== %s: could not read (%s)" % (path, exc))
            continue
        report(path.split("/")[-1], pixels, w, h, table)


if __name__ == "__main__":
    main()
