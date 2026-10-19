#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""bang_bieu_tuong.png — đủ 30 biểu tượng kỹ năng + 5 Song Kỹ + 5 hành, sinh từ MỘT quy tắc (sm_icon.py).
Cỡ hiển thị = cỡ thật trên máy 1080 (32 đv × 4 = 128 px)."""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sm_core import P, HANH, BAC, Canvas, Pen, text, tex_then, OUT, hx
import sm_icon as I

S = 4


def main(out=None):
    cols = 6
    cell_w, cell_h = 176, 222
    rows_sk = 5
    W = cols * cell_w + 80
    H = 150 + 6 * cell_h + 40 + cell_h + 10
    cv = Canvas(W, H, P['then'])
    cv.fill(cv.a * 0 + 1, tex_then(H, W, seed=3, amt=0.5))
    text(cv, 'Biểu tượng kỹ năng — một quy tắc sinh cho cả 40 ô', 40, 40, 34, P['vang3'], outline=2)
    text(cv, 'Vành = bậc (đồng Thường · ngọc Quý · vàng Thần) · đĩa sơn = màu hành · hình vẽ vàng lá/vỏ trứng · cỡ thật 128 px',
         40, 92, 20, P['trung_toi'])
    hanh_order = ['kim', 'thuy', 'moc', 'hoa', 'tho', 'tr']
    y0 = 150
    for r, h in enumerate(hanh_order):
        items = [k for k in I.KY_NANG if k[2] == h]
        text(cv, HANH[h]['ten'].upper(), 40, y0 + r * cell_h - 6, 18, HANH[h]['sang'])
        for c, (kid, ten, hanh, bac, fn) in enumerate(items):
            ic = I.bieu_tuong(kid, S)
            x = 40 + c * cell_w + (cell_w - ic.w) / 2
            y = y0 + r * cell_h + 20
            cv.blit(ic, x, y)
            text(cv, ten, 40 + c * cell_w + cell_w / 2, y + ic.h + 2, 19, P['trung'], anchor='ma')
        # cột cuối: biểu tượng hành
        hi = I.bieu_tuong_hanh(h, S) if h != 'tr' else None
        if hi is not None:
            x = 40 + 5 * cell_w + (cell_w - hi.w * 2) / 2
            big = hi.transformed(2.0)
            cv.blit(big, 40 + 5 * cell_w + (cell_w - big.w) / 2, y0 + r * cell_h + 20 + (ic.h - big.h) / 2)
            text(cv, 'hành ' + HANH[h]['ten'], 40 + 5 * cell_w + cell_w / 2, y0 + r * cell_h + 20 + ic.h + 2, 19, HANH[h]['sang'], anchor='ma')
    y1 = y0 + len(hanh_order) * cell_h + 4
    text(cv, 'SONG KỸ (bậc Thần — đĩa chia đôi hai hành tương sinh)', 40, y1, 18, P['vang3'])
    for c, (kid, ten, pair, fn) in enumerate(I.SONG_KY):
        ic = I.bieu_tuong(kid, S)
        x = 40 + c * cell_w + (cell_w - ic.w) / 2
        cv.blit(ic, x, y1 + 30)
        text(cv, ten, 40 + c * cell_w + cell_w / 2, y1 + 30 + ic.h + 2, 19, P['trung'], anchor='ma')
    out = out or os.path.join(OUT, 'bang_bieu_tuong.png')
    cv.save(out, bg=P['then'])


if __name__ == '__main__':
    main()
