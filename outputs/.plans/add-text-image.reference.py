#!/usr/bin/env python3
"""Reference computation for add-text-image (uniform-cell vertical typesetting).

Canvas 528x792. Horizontal safe margin 16, vertical safe margin 4
(available 496x784). Every grapheme cluster occupies one square cell of
side = fontSize. Each user LINE (input line, split by newlines) occupies
exactly one vertical column, rightmost column first; chars beyond the
column height are truncated, never wrapped. Newlines are never counted
as truncated content.

f_max = largest fontSize in [1, 496] such that every line fits entirely
in one column: rows(f) >= longest line AND columns(f) >= line count.
A single line longer than 784 chars cannot physically fit even at f = 1;
then f = 1 and the overflow beyond 784 chars is truncated.
"""
import math

W, H = 528, 792
MARGIN_X, MARGIN_Y = 16, 4
AVAIL_W = W - 2 * MARGIN_X   # 496
AVAIL_H = H - 2 * MARGIN_Y   # 784


def rows_for(f):
    return AVAIL_H // f


def columns_for(f):
    return AVAIL_W // f


def f_max(segment_lens):
    longest = max(segment_lens)
    count = len(segment_lens)
    for f in range(496, 0, -1):
        if rows_for(f) >= longest and columns_for(f) >= count:
            return f
    return 1  # physical floor (1px per cell); beyond this, truncate


def layout(text, f):
    """Return [(char, col_index_from_right, row_index, cell_x, cell_y_top)],
    the column capacity (rows), and the truncated char count. Newlines are
    never counted as truncated content."""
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
            row = 0
            continue
        if col >= columns or row >= rows:
            truncated += 1
            continue
        x = W - MARGIN_X - (col + 1) * f
        y = MARGIN_Y + row * f
        cells.append((ch, col, row, x, y))
        row += 1
    return cells, rows, truncated


print("== 1) f_max(N)（放不下就缩小字号，8px 为可渲染下限） ==")
for n in [1, 2, 4, 10, 49, 50, 52, 53, 78, 98, 99, 100, 500, 784, 785, 2000, 7000]:
    f = f_max([n])
    rows = rows_for(f)
    cols = columns_for(f)
    shown = min(n, rows * cols)
    print(f"N={n:>5}  f_max={f:>3}  rows={rows} cols={cols} 输出={shown} 截断={n - shown}")

print()
print("== 2) 布局示例：'你好世界'（无换行单列） ==")
f = f_max([4])
cells, rows_used, tr = layout("你好世界", f)
print(f"f={f} rows={rows_used} truncated={tr}")
for ch, col, row, x, y in cells:
    print(f"  '{ch}' 列(右起)={col} 行={row} cell(x,y)=({x},{y})")

print()
print("== 3) 换行示例：'你好\\n世界'（两段各 2 字） ==")
f = f_max([2, 2])
cells, rows_used, tr = layout("你好\n世界", f)
print(f"f={f} rows={rows_used} truncated={tr}")
for ch, col, row, x, y in cells:
    print(f"  '{ch}' 列(右起)={col} 行={row} cell(x,y)=({x},{y})")

print()
print("== 4) 长文本示例：2000 字（自动缩号完整显示，f = 1 时单列容纳 784 字） ==")
f = f_max([2000])
cells, rows_used, tr = layout("字" * 2000, f)
print(f"f={f} rows={rows_used} cols={columns_for(f)} 输出字符数={len(cells)} truncated={tr}")
assert f == 1 and len(cells) == 784 and tr == 2000 - 784

print()
print("== 5) 物理极限示例：7000 字单行（f = 1 单列容纳 784 字） ==")
f = f_max([7000])
cells, rows_used, tr = layout("字" * 7000, f)
print(f"f={f} rows={rows_used} cols={columns_for(f)} 输出字符数={len(cells)} truncated={tr}")
assert f == 1 and len(cells) == 784 and tr == 7000 - 784
