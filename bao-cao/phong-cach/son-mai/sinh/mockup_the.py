#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""mockup_the.png 1080×1920 — chọn 1 trong 3 kỹ năng (05 §4.5): nền trận tối 60%, 3 thẻ dọc 220×72 đv,
biểu tượng 32×32, tên 12, mô tả, biểu tượng hành ở góc, viền theo bậc (đồng Thường · ngọc Quý · vàng Thần),
"Lần 2/3", dấu nối "→ Song Kỹ", nút Đổi."""
from __future__ import annotations

import math
import os
import sys

import cv2
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sm_core import (P, HANH, BAC, Canvas, Pen, text, text_mask, tex_then, tex_vang, rac_vang, lacquer, dilate, mix, smooth,
                     star_pts, hx, OUT, fbm)
import sm_icon as I
import mockup_tran as T
from sm_ui import UI, rrect, rang_cua

S = 4


def the(cv, ui, x, y, w, h, kid, ten, hanh, bac, mo_ta, lan=None, song_ky=None, delay=0.0):
    p, s = ui.pen, S
    tier = BAC[bac]
    outer = p.poly(rrect(x, y, x + w, y + h, 4))
    cv.shadow(outer, 0, 2.5 * s, 4 * s, 0.85)
    if bac == 'than':
        # hào quang toả (tia mặt trống) sau thẻ Thần
        cxr, cyr = x + 25, y + h / 2
        for k in range(28):
            a = k / 28 * 2 * math.pi
            ray = p.poly([(cxr, cyr), (cxr + math.cos(a - 0.035) * 150, cyr + math.sin(a - 0.035) * 150),
                          (cxr + math.cos(a + 0.035) * 150, cyr + math.sin(a + 0.035) * 150)])
            cv.fill(cv2.GaussianBlur(ray, (0, 0), 1.5 * s), P['vang3'], 0.10, 'add')
        cv.glow(outer, P['vang3'], 6 * s, 0.65)
    elif bac == 'quy':
        cv.glow(outer, P['ngoc3'], 5 * s, 0.55)
    cv.fill(dilate(outer, 0.5 * s), P['then'])
    gtex = ui.gold() if bac != 'quy' else None
    lacquer(cv, outer, tier['c2'] * 0.6, tier['c2'], tier['c'], gloss=0.8, tex=gtex, tex_amt=0.55 if bac == 'than' else 0.3,
            spec_col=P['vang4'] if bac == 'than' else None)
    # răng cưa dọc mép trên/dưới của khung
    for yy, dao in ((y + 1.2, True), (y + h - 1.2, False)):
        rang_cua(cv, p, x + 8, x + w - 8, yy, 0.9, 2.2, P['then'], dao=dao, op=0.5)
    inner = p.poly(rrect(x + 1.8, y + 1.8, x + w - 1.8, y + h - 1.8, 2.6))
    cv.fill(dilate(inner, 0.35 * s), P['then'])
    # nền thẻ: then mài + quầng màu hành từ trái
    H_, W_ = cv.h, cv.w
    xx = np.mgrid[0:H_, 0:W_][1].astype(np.float32) / s
    hn = HANH[hanh[0] if isinstance(hanh, tuple) else hanh]
    tint = smooth(x + w * 0.75, x, xx)
    base = tex_then(H_, W_, seed=int(y), amt=0.45)
    col = base * (1 - 0.55 * tint[..., None]) + hn['nen'][None, None, :] * 0.85 * tint[..., None]
    if isinstance(hanh, tuple):
        h2 = HANH[hanh[1]]
        t2 = smooth(x + w * 0.35, x + w, xx) * 0.5
        col = col * (1 - t2[..., None]) + h2['nen'][None, None, :] * t2[..., None]
    cv.fill(inner, col)
    cv.fill(inner * rac_vang(H_, W_, 0.002, seed=int(x + y), rmin=0.3, rmax=1.2), P['vang3'], 0.55)
    # bóng sơn ngang mặt thẻ
    gl = p.poly(rrect(x + 3, y + 3, x + w - 3, y + 3 + h * 0.18, 2.0))
    cv.fill(cv2.GaussianBlur(gl, (0, 0), 2 * s) * inner, P['trang'], 0.06, 'add')
    # biểu tượng
    ic = I.bieu_tuong(kid, s)
    cv.blit(ic, (x + 25) * s - ic.w / 2, (y + h / 2) * s - ic.h / 2)
    tx0 = x + 46
    # nhãn bậc
    text(cv, tier['ten'], tx0 * s, (y + 12) * s, 6.0 * s, tier['c'], anchor='lm', outline=0.4 * s, tracking=0.9 * s)
    # tên
    gt = tex_vang(H_, W_, sheet=4 * s, seed=int(y)) if bac == 'than' else None
    text(cv, ten, tx0 * s, (y + 24.5) * s, 12 * s, P['trung_am'] if bac != 'than' else P['vang3'], anchor='lm', outline=0.6 * s,
         tex=gt, glow=(2 * s if bac == 'than' else 0), gcol=P['son_tuoi'])
    # mô tả
    for i, ln in enumerate(mo_ta):
        text(cv, ln, tx0 * s, (y + 38.5 + i * 10.5) * s, 8.2 * s, P['trung'], bold=False, anchor='lm')
    # biểu tượng hành ở góc trên phải (Song Kỹ: hai biểu tượng)
    hl = hanh if isinstance(hanh, tuple) else (hanh,)
    for i, hh in enumerate(reversed(hl)):
        if hh == 'tr':
            continue
        hi = I.bieu_tuong_hanh(hh, s)
        cv.blit(hi, (x + w - 11 - i * 13) * s - hi.w / 2, (y + 12) * s - hi.h / 2)
    # Lần 2/3
    if lan:
        pill = p.poly(rrect(x + w - 34, y + h - 15, x + w - 7, y + h - 6, 4.5))
        cv.fill(dilate(pill, 0.3 * s), P['then'])
        cv.fill(pill, P['canh_gian'])
        cv.fill(np.clip(pill - p.poly(rrect(x + w - 33.4, y + h - 14.4, x + w - 7.6, y + h - 6.6, 4.0)), 0, 1), tier['c'])
        text(cv, lan, (x + w - 20.5) * s, (y + h - 10.4) * s, 6.4 * s, P['trung_am'], anchor='mm')
    if song_ky:
        txt, pair = song_ky
        cx = x + w - 8
        m = text(cv, txt, cx * s, (y + h - 10.4) * s, 7.0 * s, P['vang4'], anchor='rm', outline=0.5 * s, glow=2.2 * s, gcol=P['vang3'])
        from sm_core import text_mask as tm
        wtxt = (np.nonzero(m.max(axis=0) > 0.3)[0].min()) / s
        ax = wtxt - 3.0
        ay = y + h - 10.4
        arr = p.poly([(ax - 7, ay - 0.6), (ax - 2.6, ay - 0.6), (ax - 2.6, ay - 2.2), (ax, ay), (ax - 2.6, ay + 2.2), (ax - 2.6, ay + 0.6), (ax - 7, ay + 0.6)])
        cv.glow(arr, P['vang3'], 1.5 * s, 0.9)
        cv.fill(dilate(arr, 0.3 * s), P['then'])
        cv.fill(arr, P['vang4'])
        # tia nối sáng chạy dọc mép dưới thẻ
        ln = p.poly([(x + 46, y + h - 2.4), (x + w - 6, y + h - 2.4), (x + w - 6, y + h - 1.8), (x + 46, y + h - 1.8)])
        cv.glow(ln, P['vang3'], 1.5 * s, 0.9)
        cv.fill(ln, P['vang4'], 0.9, 'add')
    # góc sao (bậc Thần)
    if bac == 'than':
        for (cx, cy) in ((x + 3.5, y + 3.5), (x + w - 3.5, y + 3.5), (x + 3.5, y + h - 3.5), (x + w - 3.5, y + h - 3.5)):
            st = cv.mask([p.T(star_pts(cx, cy, 1.0, 3.4, 8))])
            cv.fill(dilate(st, 0.3 * s), P['then'])
            cv.fill(st, P['vang4'])
            cv.glow(st, P['vang3'], 1.5 * s, 0.8)


def main(out=None):
    cv = T.main(luu=False)
    s = S
    ui = UI(cv, s)
    p = ui.pen
    # nền tối 60% (trận đứng yên), hơi mờ để tách lớp
    blur = cv2.GaussianBlur(cv.c, (0, 0), 3)
    cv.c = blur * 0.38
    # quầng sáng sau tiêu đề
    from sm_canh import den, vignette
    den(cv, p, 135, 120, 120, P['son'] * 0.35)
    den(cv, p, 135, 270, 170, P['ngoc1'] * 0.25)
    # ── tiêu đề: mặt trống đồng nhỏ + chữ vàng lá ──
    cx, cy = 135, 96
    for r, col in ((17, None),):
        m = p.ell(cx, cy, r, r)
        cv.shadow(m, 0, 1.5 * s, 3 * s, 0.7)
        cv.fill(dilate(m, 0.5 * s), P['then'])
        lacquer(cv, m, P['vang0'], P['vang1'], P['vang3'], gloss=0.9, tex=ui.gold(), tex_amt=0.6, spec_col=P['vang4'])
    for r in (14.2, 10.6, 6.6):
        ring = np.clip(p.ell(cx, cy, r, r) - p.ell(cx, cy, r - 0.5, r - 0.5), 0, 1)
        cv.fill(ring, P['then'], 0.85)
    for k in range(16):
        a = k / 16 * 2 * math.pi
        px, py = cx + 12.4 * math.cos(a), cy + 12.4 * math.sin(a)
        cv.fill(np.clip(p.ell(px, py, 1.1, 1.1) - p.ell(px, py, 0.5, 0.5), 0, 1), P['then'], 0.85)
    for k in range(10):
        a = k / 10 * 2 * math.pi + 0.3
        px, py = cx + 8.6 * math.cos(a), cy + 8.6 * math.sin(a)
        b = math.degrees(a) + 90
        bird = p.poly([(px + 1.6 * math.cos(math.radians(b)), py + 1.6 * math.sin(math.radians(b))),
                       (px - 1.6 * math.cos(math.radians(b)) + 0.4 * math.cos(a), py - 1.6 * math.sin(math.radians(b)) + 0.4 * math.sin(a)),
                       (px - 0.6 * math.cos(a), py - 0.6 * math.sin(a))])
        cv.fill(bird, P['then'], 0.8)
    st = cv.mask([p.T(star_pts(cx, cy, 2.0, 6.0, 14))])
    cv.glow(st, P['vang3'], 2 * s, 0.8)
    cv.fill(st, P['vang4'])
    g = tex_vang(cv.h, cv.w, sheet=4 * s, seed=4)
    text(cv, 'CHỌN KỸ NĂNG', 135 * s, 129 * s, 14 * s, P['vang3'], anchor='mm', outline=0.9 * s, shadow=0.8 * s, glow=2.5 * s,
         gcol=P['son_tuoi'], tex=g, tracking=1.2 * s)
    text(cv, 'Phòng 7 đã sạch — chọn 1 trong 3', 135 * s, 145 * s, 8.5 * s, P['trung'], bold=False, anchor='mm')
    # dải hoa văn dưới tiêu đề
    for sx in (-1, 1):
        for k in range(3):
            xx = 135 + sx * (80 + k * 6.5)
            ring = np.clip(p.ell(xx, 129, 2.2, 2.2) - p.ell(xx, 129, 1.4, 1.4), 0, 1)
            cv.fill(dilate(ring, 0.3 * s), P['then'])
            cv.fill(ring, ui.gold())
        cv.fill(p.poly([(135 + sx * 95, 128.7), (135 + sx * 116, 128.7), (135 + sx * 116, 129.3), (135 + sx * 95, 129.3)]), ui.gold())
    # ── ba thẻ ──
    x0, w, h = 25, 220, 72
    cards = [
        ('kim_da_tia', 'Đa Tia', 'kim', 'thuong', ['+1 tia song song phía trước.', 'Mọi tia ×0,85 sát thương.'], 'Lần 2/3', None),
        ('hoa_chim_lac', 'Chim Lạc Lửa', 'hoa', 'quy', ['Chim Lạc bay quanh, lao vào quái', 'gần nhất: 120% công + Cháy.'], None,
         ('Song Kỹ: Đuốc Rừng', ('moc', 'hoa'))),
        ('sk_kim_thuy', 'Mưa Bạc', ('kim', 'thuy'), 'than', ['Kim sinh Thủy · mỗi 4 giây 6 mũi', 'nước bạc rơi: 150% công + Chậm.'], None, None),
    ]
    y = 166
    for (kid, ten, hanh, bac, mt, lan, sk) in cards:
        the(cv, ui, x0, y, w, h, kid, ten, hanh, bac, mt, lan, sk)
        y += h + 14
    # ── nút Đổi ──
    by = y + 8
    bx0, bx1 = 135 - 46, 135 + 46
    btn = p.poly(rrect(bx0, by, bx1, by + 28, 14))
    cv.shadow(btn, 0, 1.5 * s, 3 * s, 0.8)
    cv.fill(dilate(btn, 0.5 * s), P['then'])
    lacquer(cv, btn, P['vang0'], P['vang1'], P['vang3'], gloss=0.9, tex=ui.gold(), tex_amt=0.6, spec_col=P['vang4'])
    inner = p.poly(rrect(bx0 + 1.6, by + 1.6, bx1 - 1.6, by + 26.4, 12.4))
    cv.fill(dilate(inner, 0.3 * s), P['then'])
    lacquer(cv, inner, P['son_tham'], P['son'], P['son_tuoi'], gloss=1.0)
    # mũi tên xoay
    arc = []
    for k in range(20):
        a = math.radians(-60 + 280 * k / 19)
        arc.append((bx0 + 20 + 6 * math.cos(a), by + 14 + 6 * math.sin(a)))
    m = p.stroke(arc, 1.6, 0)
    cv.fill(dilate(m, 0.3 * s), P['then'])
    cv.fill(m, ui.gold())
    a = math.radians(220)
    tip = (bx0 + 20 + 6 * math.cos(a), by + 14 + 6 * math.sin(a))
    cv.fill(p.poly([(tip[0] - 3, tip[1] - 0.5), (tip[0] + 2.2, tip[1] - 2.6), (tip[0] + 1.0, tip[1] + 2.6)]), ui.gold())
    text(cv, 'Đổi', (bx0 + 50) * s, (by + 14) * s, 11 * s, P['trung_am'], anchor='mm', outline=0.6 * s)
    # số lượt miễn phí
    badge = p.ell(bx1 - 4, by + 2, 6, 6)
    cv.fill(dilate(badge, 0.4 * s), P['then'])
    lacquer(cv, badge, P['ngoc1'], P['ngoc2'], P['ngoc3'], gloss=1.0)
    text(cv, '1', (bx1 - 4) * s, (by + 2.2) * s, 8 * s, P['trang'], anchor='mm', outline=0.4 * s)
    text(cv, 'Còn 1 lượt đổi miễn phí', 135 * s, (by + 38) * s, 7.5 * s, P['trung_toi'], bold=False, anchor='mm')
    out = out or os.path.join(OUT, 'mockup_the.png')
    cv.save(out, bg=P['then'])


if __name__ == '__main__':
    import time
    t = time.time()
    main()
    print('xong', time.time() - t)
