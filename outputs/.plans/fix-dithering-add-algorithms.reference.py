#!/usr/bin/env python3
"""Reference implementation used ONLY to derive expected values for the OpenSpec change
`fix-dithering-add-algorithms`. It mirrors, step by step, the formulas written into the
change's design.md. Running it prints the test vectors that are pasted into the specs.

Usage: python3 -I quantization_reference.py
"""
import math
from collections import Counter

PALETTE = [(0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0)]
LETTER = "BWYRUG"  # black, white, yellow, red, blue, green ; index == palette order

# (dx, dy, numerator), divisor  -- values as in makew0rld/dither error_diffusers.go (MPL-2.0)
KERNELS = {
    "floydSteinberg": ([(1, 0, 7), (-1, 1, 3), (0, 1, 5), (1, 1, 1)], 16),
    "atkinson": ([(1, 0, 1), (2, 0, 1), (-1, 1, 1), (0, 1, 1), (1, 1, 1), (0, 2, 1)], 8),
    "jarvisJudiceNinke": ([(1, 0, 7), (2, 0, 5), (-2, 1, 3), (-1, 1, 5), (0, 1, 7), (1, 1, 5), (2, 1, 3),
                           (-2, 2, 1), (-1, 2, 3), (0, 2, 5), (1, 2, 3), (2, 2, 1)], 48),
    "stucki": ([(1, 0, 8), (2, 0, 4), (-2, 1, 2), (-1, 1, 4), (0, 1, 8), (1, 1, 4), (2, 1, 2),
                (-2, 2, 1), (-1, 2, 2), (0, 2, 4), (1, 2, 2), (2, 2, 1)], 42),
    "burkes": ([(1, 0, 8), (2, 0, 4), (-2, 1, 2), (-1, 1, 4), (0, 1, 8), (1, 1, 4), (2, 1, 2)], 32),
    "sierra": ([(1, 0, 5), (2, 0, 3), (-2, 1, 2), (-1, 1, 4), (0, 1, 5), (1, 1, 4), (2, 1, 2),
                (-1, 2, 2), (0, 2, 3), (1, 2, 2)], 32),
    "sierraTwoRow": ([(1, 0, 4), (2, 0, 3), (-2, 1, 1), (-1, 1, 2), (0, 1, 3), (1, 1, 2), (2, 1, 1)], 16),
    "sierraLite": ([(1, 0, 2), (-1, 1, 1), (0, 1, 1)], 4),
}

# Ostromoukhov table is parsed from the Swift source so that no number is transcribed by hand.
def load_ostromoukhov_table(path):
    text = open(path, encoding="utf-8").read()
    start = text.index("ostromoukhovCoefficients")
    open_bracket = text.index("= [", start) + 2
    body = text[open_bracket:text.index("]", open_bracket)]
    import re
    rows = [tuple(int(v) for v in m) for m in re.findall(r"\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)", body)]
    assert len(rows) == 256
    return rows


# ---------------------------------------------------------------- colour math
def linearize(c):          # encoded [0,1] -> linear [0,1]  (sRGB IEC 61966-2-1)
    a = abs(c)
    return math.copysign(a / 12.92 if a <= 0.04045 else ((a + 0.055) / 1.055) ** 2.4, c)


def delinearize(c):        # linear [0,1] -> encoded [0,1]
    a = abs(c)
    return math.copysign(12.92 * a if a <= 0.0031308 else 1.055 * a ** (1 / 2.4) - 0.055, c)


def clamp01(x):
    return min(max(x, 0.0), 1.0)


# Bjorn Ottosson, "A perceptual color space for image processing" (matrices updated 2021-01-25)
def srgb_to_oklab(r, g, b):            # inputs are LINEAR sRGB in [0,1]
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l_, m_, s_ = l ** (1 / 3), m ** (1 / 3), s ** (1 / 3)
    return (0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
            1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
            0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_)


def oklab_to_linear_srgb(L, a, b):
    l_ = L + 0.3963377774 * a + 0.2158037573 * b
    m_ = L - 0.1055613458 * a - 0.0638541728 * b
    s_ = L - 0.0894841775 * a - 1.2914855480 * b
    l, m, s = l_ ** 3, m_ ** 3, s_ ** 3
    return (+4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)


# sRGB (D65) -> XYZ, and CIELAB with Xn, Yn, Zn of D65
M_XYZ = ((0.4124564, 0.3575761, 0.1804375),
         (0.2126729, 0.7151522, 0.0721750),
         (0.0193339, 0.1191920, 0.9503041))
WHITE = (0.95047, 1.0, 1.08883)
M1_XYZ_TO_LMS = ((0.8189330101, 0.3618667424, -0.1288597137),
                 (0.0329845436, 0.9293118715, 0.0361456387),
                 (0.0482003018, 0.2643662691, 0.6338517070))


def linear_srgb_to_xyz(r, g, b):
    return tuple(M_XYZ[i][0] * r + M_XYZ[i][1] * g + M_XYZ[i][2] * b for i in range(3))


def xyz_to_linear_srgb(X, Y, Z):
    det = (M_XYZ[0][0] * (M_XYZ[1][1] * M_XYZ[2][2] - M_XYZ[1][2] * M_XYZ[2][1])
           - M_XYZ[0][1] * (M_XYZ[1][0] * M_XYZ[2][2] - M_XYZ[1][2] * M_XYZ[2][0])
           + M_XYZ[0][2] * (M_XYZ[1][0] * M_XYZ[2][1] - M_XYZ[1][1] * M_XYZ[2][0]))
    inv = [[0.0] * 3 for _ in range(3)]
    for i in range(3):
        for j in range(3):
            minor = [[M_XYZ[r][c] for c in range(3) if c != i] for r in range(3) if r != j]
            inv[i][j] = ((-1) ** (i + j)) * (minor[0][0] * minor[1][1] - minor[0][1] * minor[1][0]) / det
    return tuple(inv[i][0] * X + inv[i][1] * Y + inv[i][2] * Z for i in range(3))


def _f(t):
    d = 6.0 / 29.0
    return t ** (1 / 3) if t > d ** 3 else t / (3 * d * d) + 4.0 / 29.0


def xyz_to_lab(X, Y, Z):
    fx, fy, fz = _f(X / WHITE[0]), _f(Y / WHITE[1]), _f(Z / WHITE[2])
    return (116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


def lab_to_xyz(L, a, b):
    fy = (L + 16.0) / 116.0
    fx = fy + a / 500.0
    fz = fy - b / 200.0
    d = 6.0 / 29.0
    finv = lambda t: t ** 3 if t > d else 3 * d * d * (t - 4.0 / 29.0)
    return (finv(fx) * WHITE[0], finv(fy) * WHITE[1], finv(fz) * WHITE[2])


def encoded_bytes_to_lab(rgb):
    r, g, b = (linearize(c / 255.0) for c in rgb)
    return xyz_to_lab(*linear_srgb_to_xyz(r, g, b))


def lab_to_encoded_bytes(lab):
    r, g, b = xyz_to_linear_srgb(*lab_to_xyz(*lab))
    return tuple(int(math.floor(delinearize(clamp01(c)) * 255.0 + 0.5)) for c in (r, g, b))


def encoded_bytes_to_oklab(rgb):
    r, g, b = (linearize(c / 255.0) for c in rgb)
    return srgb_to_oklab(r, g, b)


def metric_coords(rgb255, metric):
    """rgb255: three numbers in [0,255]. Returns the point used for the distance."""
    if metric == "rgb":
        return tuple(float(c) / 255.0 for c in rgb255)
    if metric == "oklab":
        return encoded_bytes_to_oklab(rgb255)
    if metric == "lab76":
        return encoded_bytes_to_lab(rgb255)
    raise ValueError(metric)


def nearest_index(value, metric, palette_linear=None, linear=False):
    """value: three numbers. In linear mode value and palette are linear [0,1] and metric is 'rgb'."""
    best, best_d = 1, float("inf")
    for i, p in enumerate(PALETTE):
        if linear:
            d = sum((value[c] - palette_linear[i][c]) ** 2 for c in range(3))
        elif metric == "rgb":
            d = sum((value[c] - p[c]) ** 2 for c in range(3))          # raw value, NOT clamped (legacy behaviour)
        else:
            v = metric_coords(tuple(min(max(value[c], 0.0), 255.0) for c in range(3)), metric)
            q = metric_coords(p, metric)
            d = sum((v[c] - q[c]) ** 2 for c in range(3))
        if d < best_d:
            best, best_d = i, d
    return best


# --------------------------------------------------------------- quantization
def quantize(pixels, w, h, algorithm="none", serpentine=True, metric="rgb", linear=False,
             preserve_exact_colors=False, ostro=None, ostro_legacy_index=False):
    """pixels: flat list of (r,g,b) bytes, row-major. Returns flat list of palette indices."""
    original = [tuple(map(float, p)) for p in pixels]
    protected = [preserve_exact_colors and (tuple(int(c) for c in p) in PALETTE) for p in original]
    pal_lin = [tuple(linearize(c / 255.0) for c in p) for p in PALETTE]
    if linear:
        working = [list(linearize(c / 255.0) for c in p) for p in original]
    else:
        working = [list(p) for p in original]
    out = [0] * (w * h)
    if algorithm == "yliluoma":
        for y in range(h):
            for x in range(w):
                out[y * w + x] = yliluoma_index(pixels[y * w + x], x, y)
        return out
    for y in range(h):
        reversed_row = serpentine and (y % 2 == 1)
        direction = -1 if reversed_row else 1
        for step in range(w):
            x = w - 1 - step if reversed_row else step
            i = y * w + x
            value = original[i] if protected[i] else working[i]
            chosen = nearest_index(value, "rgb", pal_lin, linear) if linear else nearest_index(value, metric)
            out[i] = chosen
            if algorithm == "none" or protected[i]:
                continue
            p = pal_lin[chosen] if linear else tuple(float(c) for c in PALETTE[chosen])
            err = [value[c] - p[c] for c in range(3)]
            if algorithm == "ostromoukhov":
                d1, d2, d3, s = ostro[ostromoukhov_index(value, err, legacy=ostro_legacy_index)]
                taps, div = [(direction, 0, d1), (-direction, 1, d2), (0, 1, d3)], s
            else:
                taps, div = [(dx * direction, dy, n) for dx, dy, n in KERNELS[algorithm][0]], KERNELS[algorithm][1]
            for dx, dy, n in taps:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h:
                    j = ny * w + nx
                    working[j] = [working[j][c] + err[c] * n / div for c in range(3)]
    return out


def ostromoukhov_index(value, err, legacy=False):
    if legacy:                       # current (defective) behaviour: luma of the ERROR, clamped
        luma = 0.299 * err[0] + 0.587 * err[1] + 0.114 * err[2]
    else:                            # fixed: luma of the current pixel value, clamped
        luma = 0.299 * value[0] + 0.587 * value[1] + 0.114 * value[2]
    return int(math.floor(min(max(luma, 0.0), 255.0) / 255.0 * 255.0 + 0.5))


# ------------------------------------------------------------------- Yliluoma
def bayer(n):
    m = [[0]]
    while len(m) < n:
        size = len(m)
        m = [[4 * m[i][j] for j in range(size)] + [4 * m[i][j] + 2 for j in range(size)] for i in range(size)] \
          + [[4 * m[i][j] + 3 for j in range(size)] + [4 * m[i][j] + 1 for j in range(size)] for i in range(size)]
    return m


BAYER8 = bayer(8)
BAYER_WEIGHTS = (0.299, 0.587, 0.114)
PLAN_CACHE = {}


def yliluoma_plan(rgb):
    """rgb: (r,g,b) bytes in encoded sRGB. Returns (index1, index2, t) with t in [0,1]."""
    key = tuple(rgb)
    if key in PLAN_CACHE:
        return PLAN_CACHE[key]
    inp = [c / 255.0 for c in rgb]
    best, plan = float("inf"), (0, 0, 0.0)
    for i1 in range(len(PALETTE)):
        for i2 in range(i1, len(PALETTE)):
            c1 = [c / 255.0 for c in PALETTE[i1]]
            c2 = [c / 255.0 for c in PALETTE[i2]]
            num = den = 0.0
            for c in range(3):
                if c2[c] != c1[c]:
                    num += BAYER_WEIGHTS[c] * (inp[c] - c1[c]) / (c2[c] - c1[c])
                    den += BAYER_WEIGHTS[c]
            t = 0.0 if den == 0.0 else min(max(num / den, 0.0), 1.0)
            mixed = [c1[c] + t * (c2[c] - c1[c]) for c in range(3)]
            dist_in = math.sqrt(sum((inp[c] - mixed[c]) ** 2 for c in range(3)))
            dist_pair = math.sqrt(sum((c1[c] - c2[c]) ** 2 for c in range(3)))
            penalty = dist_in + 0.1 * dist_pair * (abs(t - 0.5) + 0.5)
            if penalty < best:
                best, plan = penalty, (i1, i2, t)
    PLAN_CACHE[key] = plan
    return plan


def yliluoma_index(rgb, x, y):
    i1, i2, t = yliluoma_plan(rgb)
    factor = BAYER8[y % 8][x % 8] / 64.0
    return i2 if factor < t else i1


# --------------------------------------------------------------- tone mapping
def tone_map_bytes(rgb, g=1.25, k=1.30):
    L, a, b = encoded_bytes_to_lab(rgb)
    t = clamp01(L / 100.0)
    if t <= 0.0:
        s = 0.0
    elif t >= 1.0:
        s = 1.0
    else:
        p = t ** g
        s = p / (p + (1.0 - t) ** g)
    return lab_to_encoded_bytes((100.0 * s, a * k, b * k))


def grid(indices, w):
    return "\n".join("".join(LETTER[i] for i in indices[r * w:(r + 1) * w]) for r in range(len(indices) // w))


def solid(rgb, w, h):
    return [rgb] * (w * h)


def main():
    print("## 1. Bayer 8x8 (recursive definition) and checks")
    flat = [v for row in BAYER8 for v in row]
    assert sorted(flat) == list(range(64)), "Bayer matrix must be a permutation of 0..63"
    for row in BAYER8:
        print("   " + " ".join("%2d" % v for v in row))

    print("\n## 2. Oklab matrix cross-check: linear-sRGB path vs XYZ path (should agree to ~1e-5)")
    for name, rgb in (("white", (255, 255, 255)), ("red", (255, 0, 0)), ("green", (0, 255, 0)), ("blue", (0, 0, 255)),
                      ("yellow", (255, 255, 0)), ("gray128", (128, 128, 128)), ("gray64", (64, 64, 64)),
                      ("gray200", (200, 200, 200))):
        lin = [linearize(c / 255.0) for c in rgb]
        via_srgb = srgb_to_oklab(*lin)
        X, Y, Z = linear_srgb_to_xyz(*lin)
        l = M1_XYZ_TO_LMS[0][0] * X + M1_XYZ_TO_LMS[0][1] * Y + M1_XYZ_TO_LMS[0][2] * Z
        m = M1_XYZ_TO_LMS[1][0] * X + M1_XYZ_TO_LMS[1][1] * Y + M1_XYZ_TO_LMS[1][2] * Z
        s = M1_XYZ_TO_LMS[2][0] * X + M1_XYZ_TO_LMS[2][1] * Y + M1_XYZ_TO_LMS[2][2] * Z
        l_, m_, s_ = l ** (1 / 3), m ** (1 / 3), s ** (1 / 3)
        via_xyz = (0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
                   1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
                   0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_)
        lab = encoded_bytes_to_lab(rgb)
        ok = encoded_bytes_to_oklab(rgb)
        back = lab_to_encoded_bytes(lab)
        print("   %-8s sRGB=%s  XYZ=(%.4f, %.4f, %.4f)  Oklab=(%.6f, %.6f, %.6f)  Lab=(%.4f, %.4f, %.4f)  Lab->sRGB=%s  |ok_srgb-ok_xyz|=%.1e"
              % (name, rgb, X, Y, Z, ok[0], ok[1], ok[2], lab[0], lab[1], lab[2], back,
                 max(abs(via_srgb[i] - via_xyz[i]) for i in range(3))))

    print("\n## 3. nearest palette colour per metric")
    samples = [(128, 128, 128), (64, 64, 64), (200, 200, 200), (128, 64, 32), (224, 172, 105), (40, 40, 160),
               (0, 128, 0), (160, 160, 80), (90, 60, 30), (180, 40, 40), (30, 30, 90), (200, 200, 230)]
    for rgb in samples:
        row = ["%-14s" % str(rgb)]
        for metric in ("rgb", "oklab", "lab76"):
            row.append("%s=%s" % (metric, LETTER[nearest_index(tuple(map(float, rgb)), metric)]))
        lin = [linearize(c / 255.0) for c in rgb]
        row.append("linearRGB=%s" % LETTER[nearest_index(lin, "rgb", [tuple(linearize(c / 255.0) for c in p) for p in PALETTE], True)])
        print("   " + "  ".join(row))

    print("\n## 4. tone mapping (g=1.25, chroma x1.30)")
    for rgb in [(0, 0, 0), (255, 255, 255), (74, 74, 74), (128, 128, 128), (64, 64, 64), (192, 192, 192), (255, 0, 0),
                (200, 120, 60), (20, 20, 20), (240, 240, 240)]:
        print("   %-14s -> %s" % (rgb, tone_map_bytes(rgb)))

    ostro = load_ostromoukhov_table("macos/Services/QuantizationAlgorithm.swift")
    print("\n## 5. Ostromoukhov index")
    for v in ((0, 0, 0), (128, 128, 128), (128.0, 0.0, 0.0), (200, 200, 200), (255, 255, 255), (300, 300, 300)):
        val = tuple(map(float, v))
        print("   value=%-16s -> index %d  row=%s" % (v, ostromoukhov_index(val, [0, 0, 0]), ostro[ostromoukhov_index(val, [0, 0, 0])][:3]))

    print("\n## 6. expected outputs (letters: %s)" % "B black, W white, Y yellow, R red, U blue, G green")
    cases = [
        ("FS serpentine, 8x4 gray128", solid((128, 128, 128), 8, 4), dict(algorithm="floydSteinberg")),
        ("FS raster (old behaviour), 8x4 gray128", solid((128, 128, 128), 8, 4), dict(algorithm="floydSteinberg", serpentine=False)),
        ("Atkinson serpentine, 8x4 gray128", solid((128, 128, 128), 8, 4), dict(algorithm="atkinson")),
        ("JJN serpentine, 8x4 gray128", solid((128, 128, 128), 8, 4), dict(algorithm="jarvisJudiceNinke")),
        ("Sierra serpentine, 8x4 gray128", solid((128, 128, 128), 8, 4), dict(algorithm="sierra")),
        ("Stucki serpentine, 8x4 gray128", solid((128, 128, 128), 8, 4), dict(algorithm="stucki")),
        ("Burkes serpentine, 8x4 gray128", solid((128, 128, 128), 8, 4), dict(algorithm="burkes")),
        ("Ostromoukhov FIXED, 8x4 gray64", solid((64, 64, 64), 8, 4), dict(algorithm="ostromoukhov", ostro=ostro)),
        ("Ostromoukhov LEGACY, 8x4 gray64", solid((64, 64, 64), 8, 4), dict(algorithm="ostromoukhov", ostro=ostro, ostro_legacy_index=True)),
        ("Ostromoukhov FIXED, 8x4 gray128", solid((128, 128, 128), 8, 4), dict(algorithm="ostromoukhov", ostro=ostro)),
        ("FS + linear light, 8x8 gray128", solid((128, 128, 128), 8, 8), dict(algorithm="floydSteinberg", linear=True)),
        ("FS + oklab, 8x4 (128,64,32)", solid((128, 64, 32), 8, 4), dict(algorithm="floydSteinberg", metric="oklab")),
        ("FS + lab76, 8x4 (128,64,32)", solid((128, 64, 32), 8, 4), dict(algorithm="floydSteinberg", metric="lab76")),
        ("FS + rgb, 8x4 (128,64,32)", solid((128, 64, 32), 8, 4), dict(algorithm="floydSteinberg", metric="rgb")),
    ]
    for name, px, kw in cases:
        w = 8
        out = quantize(px, w, len(px) // w, **kw)
        cnt = Counter(LETTER[i] for i in out)
        print("   --- %s  counts=%s" % (name, dict(sorted(cnt.items()))))
        print("\n".join("       " + row for row in grid(out, w).split("\n")))

    # preserve-exact-colours example: gray 128 background, one pure white pixel in the middle row
    w, h = 8, 3
    px = solid((128, 128, 128), w, h)
    px[w + 3] = (255, 255, 255)
    for flag in (False, True):
        out = quantize(px, w, h, algorithm="floydSteinberg", preserve_exact_colors=flag)
        print("   --- FS serpentine 8x3 gray128 with a white pixel at (x=3,y=1), preserveExactColors=%s" % flag)
        print("\n".join("       " + row for row in grid(out, w).split("\n")))

    print("\n## 7. Yliluoma")
    for rgb in ((128, 128, 128), (200, 200, 200), (64, 64, 64), (255, 0, 0), (0, 0, 0), (255, 255, 255), (128, 64, 32), (90, 60, 30), (224, 172, 105)):
        i1, i2, t = yliluoma_plan(rgb)
        out = quantize(solid(rgb, 8, 8), 8, 8, algorithm="yliluoma")
        cnt = Counter(LETTER[i] for i in out)
        print("   %-14s plan=(%s, %s, t=%.6f)  8x8 counts=%s" % (rgb, LETTER[i1], LETTER[i2], t, dict(sorted(cnt.items()))))
    out = quantize(solid((128, 128, 128), 8, 8), 8, 8, algorithm="yliluoma")
    print("   --- Yliluoma 8x8 gray128")
    print("\n".join("       " + row for row in grid(out, 8).split("\n")))

    print("\n## 8. kernel weight sums")
    for name, (taps, div) in KERNELS.items():
        print("   %-18s sum=%2d divisor=%2d %s" % (name, sum(n for _, _, n in taps), div, "OK" if sum(n for _, _, n in taps) == div else "(sum < divisor: part of the error is dropped by design)"))

    print("\n## 9. extra vectors")
    for rgb in ((119, 119, 119), (118, 118, 118), (119, 60, 30)):
        print("   tone map %-14s -> %s   (L* = %.4f)" % (rgb, tone_map_bytes(rgb), encoded_bytes_to_lab(rgb)[0]))
    w, h = 8, 3
    px = []
    for y in range(h):
        for x in range(w):
            px.append((64, 64, 64) if (y == 1 and x < 4) else ((192, 192, 192) if (y == 1 and x >= 4) else (128, 128, 128)))
    for serp in (True, False):
        out = quantize(px, w, h, algorithm="floydSteinberg", serpentine=serp)
        print("   --- FS %s, 8x3: row0 gray128, row1 = 4x gray64 + 4x gray192, row2 gray128" % ("serpentine" if serp else "raster"))
        print("\n".join("       " + row for row in grid(out, w).split("\n")))
    px2 = [(255, 255, 255) if x == 0 else (128, 128, 128) for y in range(3) for x in range(8)]
    for serp in (True, False):
        out = quantize(px2, 8, 3, algorithm="floydSteinberg", serpentine=serp)
        print("   --- FS %s, 8x3: column 0 pure white, rest gray128" % ("serpentine" if serp else "raster"))
        print("\n".join("       " + row for row in grid(out, 8).split("\n")))
    print("   linearize: " + ", ".join("%g -> %.8f" % (c, linearize(c)) for c in (0.0, 0.04045, 0.5, 0.74902, 1.0)))
    print("   delinearize(0.21586) = %.6f" % delinearize(0.21586))


if __name__ == "__main__":
    main()
