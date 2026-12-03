#!/usr/bin/env python3
"""Reference computation for add-text-image (uniform-cell vertical typesetting).

Canvas 528x792, margin 16 -> available 496x760. Every grapheme cluster occupies
one square cell of side = fontSize. Columns fill top-to-bottom, first column at
the RIGHT edge. f_max = largest fontSize in [16, 496] whose capacity
(rows * columns) >= N; otherwise truncate at capacity(16).
"""
import math

W, H, MARGIN = 528, 792, 16
AVAIL_W = W - 2 * MARGIN   # 496
AVAIL_H = H - 2 * MARGIN   # 760


def rows_for(f):
    return AVAIL_H // f


def columns_for(f):
    return AVAIL_W // f


def capacity(f):
    return rows_for(f) * columns_for(f)


def f_max(n, longest_segment, segment_count):
    """Largest f satisfying: rows >= longest_segment, columns >= segment_count,
    rows * columns >= n (content chars). Falls back to 16 (truncate mode)."""
    for f in range(496, 15, -1):
        if rows_for(f) >= longest_segment and columns_for(f) >= segment_count \
                and rows_for(f) * columns_for(f) >= n:
            return f
    return 16  # truncation floor


def layout(text, f):
    """Return [(char, col_index_from_right, row_index, cell_x, cell_y_top)] and truncated count.
    Newlines force a column break and are never counted as truncated content."""
    rows = rows_for(f)
    columns = columns_for(f)
    cells = []
    col = 0
    row = 0
    truncated = 0
    for ch in text:
        if ch == "\n":
            if col + 1 < columns:
                col += 1
            else:
                truncated += 0  # newline itself is never content; column break is dropped
            row = 0
            continue
        if col >= columns or row >= rows:
            truncated += 1
            continue
        x = W - MARGIN - (col + 1) * f
        y = MARGIN + row * f
        cells.append((ch, col, row, x, y))
        row += 1
        if row >= rows:
            col += 1
            row = 0
    return cells, rows * columns, truncated


print("== 1) f_max(N) 与容量（无换行文本，longest=segment=1..N） ==")
for n in [1, 2, 4, 10, 50, 100, 120, 200, 500, 1000, 1457, 1458, 2000]:
    f = f_max(n, 1, 1)
    print(f"N={n:>5}  f_max={f:>3}  rows={rows_for(f)}  columns={columns_for(f)}  capacity={capacity(f)}")
print(f"capacity(16) = {capacity(16)}  (超过即按 16 号截断)")

print()
print("== 2) 布局示例：'你好世界'（N=4，无换行） ==")
text = "你好世界"
f = f_max(len(text), 4, 1)
cells, cap, tr = layout(text, f)
print(f"f={f} rows={rows_for(f)} columns={columns_for(f)} truncated={tr}")
for ch, col, row, x, y in cells:
    print(f"  '{ch}' 列(右起)={col} 行={row} cell(x,y)=({x},{y}) cellSize={f}")

print()
print("== 3) 换行示例：'你好\\n世界'（两段各 2 字） ==")
segments = ["你好", "世界"]
f = f_max(4, 2, 2)
cells, cap, tr = layout("你好\n世界", f)
print(f"f={f} rows={rows_for(f)} columns={columns_for(f)} truncated={tr}")
for ch, col, row, x, y in cells:
    print(f"  '{ch}' 列(右起)={col} 行={row} cell(x,y)=({x},{y})")

print()
print("== 3b) 换行示例：'甲乙\\n丙' ==")
f = f_max(3, 2, 2)
cells, cap, tr = layout("甲乙\n丙", f)
print(f"f={f} rows={rows_for(f)} columns={columns_for(f)} truncated={tr}")
for ch, col, row, x, y in cells:
    print(f"  '{ch}' 列(右起)={col} 行={row} cell(x,y)=({x},{y})")

print()
print("== 4) 截断示例：2000 字 ==")
f = f_max(2000, 1, 1)
cells, cap, tr = layout("字" * 2000, f)
print(f"f={f} capacity={cap} 输出字符数={len(cells)} truncated={tr}")
assert len(cells) == cap and tr == 2000 - cap
