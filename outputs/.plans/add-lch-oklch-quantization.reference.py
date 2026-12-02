#!/usr/bin/env python3
"""Reference computation for add-lch-oklch-quantization.

Mirrors ColorMath exactly: sRGB -> linear -> XYZ -> CIELAB(D65) -> LCh and
sRGB -> linear -> Oklab -> Oklch. Distance for the LCh-family metrics:

    d = sqrt(dL^2 + dC^2 + (2*sqrt(C1*C2)*sin(dh/2))^2),  dh = h2 - h1 (radians)

which is wrap-safe by construction. Nearest palette colour wins by strictly
smaller distance (ties -> earlier palette entry), matching the app.
"""
import math

PAL = [(0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0)]
PAL_LETTER = "BWYRUG"


def linearize(c):
    a = abs(c)
    return math.copysign(a / 12.92 if a <= 0.04045 else ((a + 0.055) / 1.055) ** 2.4, c)


def to_linear(rgb):
    return tuple(linearize(v / 255.0) for v in rgb)


def xyz_from_linear(r, g, b):
    return (0.4124564 * r + 0.3575761 * g + 0.1804375 * b,
            0.2126729 * r + 0.7151522 * g + 0.0721750 * b,
            0.0193339 * r + 0.1191920 * g + 0.9503041 * b)


def lab_from_xyz(x, y, z):
    d = 6.0 / 29.0
    def f(t):
        return t ** (1.0 / 3.0) if t > d * d * d else t / (3 * d * d) + 4.0 / 29.0
    fx, fy, fz = f(x / 0.95047), f(y), f(z / 1.08883)
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))


def oklab_from_linear(r, g, b):
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l_, m_, s_ = l ** (1.0 / 3.0), m ** (1.0 / 3.0), s ** (1.0 / 3.0)
    return (0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
            1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
            0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_)


def lab_to_lch(l, a, b):
    return (l, math.sqrt(a * a + b * b), math.atan2(b, a))


def metric_point(rgb, metric):
    if metric == "rgb":
        return tuple(float(v) for v in rgb)
    lin = to_linear(rgb)
    if metric == "lch":
        x, y, z = xyz_from_linear(*lin)
        return lab_to_lch(*lab_from_xyz(x, y, z))
    if metric == "oklch":
        return lab_to_lch(*oklab_from_linear(*lin))
    if metric == "lab76":
        x, y, z = xyz_from_linear(*lin)
        return lab_from_xyz(x, y, z)
    if metric == "oklab":
        return oklab_from_linear(*lin)
    raise ValueError(metric)


def distance(metric, p, q):
    if metric in ("lch", "oklch"):
        dl, dc = p[0] - q[0], p[1] - q[1]
        dh = p[2] - q[2]
        hue = 2.0 * math.sqrt(p[1] * q[1]) * math.sin(dh / 2.0)
        return math.sqrt(dl * dl + dc * dc + hue * hue)
    dr, dg, db = p[0] - q[0], p[1] - q[1], p[2] - q[2]
    return math.sqrt(dr * dr + dg * dg + db * db)


def nearest(rgb, metric):
    p = metric_point(rgb, metric)
    best, best_d = 0, float("inf")
    dists = []
    for i, c in enumerate(PAL):
        d = distance(metric, p, metric_point(c, metric))
        dists.append(d)
        if d < best_d:
            best, best_d = i, d
    return best, best_d, [round(d, 4) for d in dists]


def clamp(v):
    return min(max(v, 0), 255)


print("== 1) LCh / Oklch coordinates (test colours, tolerance 1e-4) ==")
for rgb in [(255, 255, 255), (0, 0, 0), (255, 0, 0), (0, 255, 0), (0, 0, 255), (255, 255, 0), (128, 128, 128)]:
    l, c, h = metric_point(rgb, "lch")
    ho = c and c, 0, 0
    l2, c2, h2 = metric_point(rgb, "oklch")
    hdeg = math.degrees(h)
    h2deg = math.degrees(h2)
    print(f"{str(rgb):>15}  LCh=({l:.4f}, {c:.4f}, {h:.4f} rad / {hdeg:.4f} deg)  Oklch=({l2:.6f}, {c2:.6f}, {h2:.6f} rad / {h2deg:.4f} deg)")

print()
print("== 2) nearest palette letter per metric (A.7 table extension) ==")
inputs = [(128, 128, 128), (64, 64, 64), (200, 200, 200), (128, 64, 32), (224, 172, 105), (40, 40, 160), (0, 128, 0)]
metrics = ["rgb", "oklab", "lab76", "lch", "oklch"]
for rgb in inputs:
    row = []
    for m in metrics:
        best, _, _ = nearest(rgb, m)
        row.append(PAL_LETTER[best])
    print(f"{str(rgb):>15}  " + "  ".join(f"{m}={row[i]}" for i, m in enumerate(metrics)))

print()
print("== 3) regression: lab76/oklab columns must match the current spec table ==")
expected = {"lab76": ["W", "B", "W", "B", "W", "U", "G"], "oklab": ["R", "U", "W", "R", "Y", "U", "G"]}
for m in ("lab76", "oklab"):
    got = [PAL_LETTER[nearest(rgb, m)[0]] for rgb in inputs]
    status = "OK" if got == expected[m] else f"MISMATCH: {got}"
    print(f"{m}: {status}")

print()
print("== 4) hue-wrap case (naive raw-H Euclidean would differ) ==")
# Find a sRGB colour whose LCh hue is near +-180 deg and where the wrap-safe
# nearest differs from the naive (unwrapped) nearest.
def naive_nearest(rgb, metric):
    p = metric_point(rgb, metric)
    best, best_d = 0, float("inf")
    for i, c in enumerate(PAL):
        q = metric_point(c, metric)
        dl, dc, dh = p[0] - q[0], p[1] - q[1], p[2] - q[2]
        d = math.sqrt(dl * dl + dc * dc + dh * dh)
        if d < best_d:
            best, best_d = i, d
    return best

found = []
for r in range(0, 256, 17):
    for g in range(0, 256, 17):
        for b in range(0, 256, 17):
            rgb = (r, g, b)
            l, c, h = metric_point(rgb, "lch")
            if abs(math.degrees(h)) > 150:
                w = PAL_LETTER[nearest(rgb, "lch")[0]]
                n = PAL_LETTER[naive_nearest(rgb, "lch")]
                if w != n:
                    found.append((rgb, h, w, n))
            if len(found) >= 3:
                break
        if len(found) >= 3:
            break
    if len(found) >= 3:
        break
for rgb, h, w, n in found:
    print(f"{str(rgb):>15}  hue={math.degrees(h):8.3f} deg  wrap-safe={w}  naive={n}  -> expect '{w}'")
if not found:
    print("no differing case found in the sampled grid")
