#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Nhân vật, quái, trùm, đạn — "Sơn mài phát sáng".

Mọi hàm `ve_*(s, ...)` trả `Canvas` sprite (premultiplied) đã có viền then, vẽ bằng đơn vị px logic
(khung 270×480), s = px máy mỗi đơn vị (4 = máy 1080 px). Gốc neo (anchor) = chân / tâm, ghi ở `cv.anchor`.

LUẬT VẼ (xem HUONG.md §2):
  1. Mỗi mảng = khối sơn (lacquer): 3 nấc sáng theo hướng trên-trái + VỆT BÓNG SẮC (đặc trưng sơn mài).
  2. Mỗi mảng có nét then trong 0,35 đv; bóng hình ngoài có viền then 0,9 đv (≈ 3,6 px máy).
  3. Kẻ chỉ vàng 0,3 đv cho đường nối lớn (cổ áo, đai, vảy) — chỉ ở phe người chơi/trùm.
  4. Vỏ trứng cho mảng ngà (bụng, răng, lông chim, bọt). Bạc lá cho quái vỏ cứng.
  5. Mắt quái: lòng ngà + con ngươi then + chấm sáng — đọc được ở 16 px.
"""
from __future__ import annotations

import math

import numpy as np

from sm_core import (P, Canvas, Pen, catmull, ellipse_pts, lacquer, outline_under, rim_outer, tex_trung, tex_vang,
                     dilate, mix, smooth, star_pts, fbm, bezier, offset_poly, hx)


class Ve:
    def __init__(self, wl, hl, s, ax, ay, seed=0, flip=False, rot=0.0):
        self.s = s
        self.cv = Canvas(int(math.ceil(wl * s)), int(math.ceil(hl * s)))
        self.p = Pen(self.cv, ax * s, ay * s, s, rot=rot, flip=flip)
        self.cv.anchor = (ax * s, ay * s)
        self.seed = seed
        self._t = {}

    # chất liệu theo cỡ canvas
    def gold(self):
        if 'g' not in self._t:
            self._t['g'] = tex_vang(self.cv.h, self.cv.w, sheet=max(4, 5 * self.s), seed=self.seed + 5)
        return self._t['g']

    def silver(self):
        if 'b' not in self._t:
            self._t['b'] = tex_vang(self.cv.h, self.cv.w, sheet=max(4, 4 * self.s), seed=self.seed + 6, kind='bac')
        return self._t['b']

    def egg(self, cell=2.4):
        k = ('e', cell)
        if k not in self._t:
            self._t[k] = tex_trung(self.cv.h, self.cv.w, cell * self.s, gap=max(0.9, 0.2 * self.s), seed=self.seed + 3)[0]
        return self._t[k]

    # thao tác
    def line_under(self, m, w=0.35, col=None):
        self.cv.fill(dilate(m, w * self.s), P['then'] if col is None else col)

    def part(self, m, dark, mid, light=None, w=0.35, gloss=0.85, **kw):
        if w:
            self.line_under(m, w)
        lacquer(self.cv, m, dark, mid, light, gloss=gloss, **kw)
        return m

    def gold_part(self, m, w=0.35, gloss=0.8):
        if w:
            self.line_under(m, w)
        lacquer(self.cv, m, P['vang1'], P['vang2'], P['vang3'], gloss=gloss, tex=self.gold(), tex_amt=0.55,
                spec_col=P['vang4'])
        return m

    def silver_part(self, m, w=0.35, gloss=0.8):
        if w:
            self.line_under(m, w)
        lacquer(self.cv, m, P['bac0'], P['bac1'], P['bac2'], gloss=gloss, tex=self.silver(), tex_amt=0.6)
        return m

    def egg_part(self, m, w=0.3, cell=2.4, gloss=0.5):
        if w:
            self.line_under(m, w)
        lacquer(self.cv, m, P['trung_toi'], P['trung'], P['trung_am'], gloss=gloss, tex=self.egg(cell), tex_amt=0.85)
        return m

    def gold_line(self, pts, w=0.3, smooth_n=8):
        m = self.p.stroke(pts, w, smooth_n)
        self.cv.fill(m, self.gold())
        return m

    def dark_line(self, pts, w=0.35, smooth_n=8, col=None):
        m = self.p.stroke(pts, w, smooth_n)
        self.cv.fill(m, P['then'] if col is None else col)
        return m

    def eye(self, x, y, r, look=(0, 0.25), white=None, pupil=None, ring=None):
        p = self.p
        if ring is not None:
            self.cv.fill(p.ell(x, y, r * 1.35, r * 1.35), ring)
        self.cv.fill(p.ell(x, y, r * 1.12, r * 1.12), P['then'])
        self.cv.fill(p.ell(x, y, r, r), P['trung'] if white is None else white)
        self.cv.fill(p.ell(x + look[0] * r, y + look[1] * r, r * 0.62, r * 0.62), P['then'] if pupil is None else pupil)
        self.cv.fill(p.ell(x - r * 0.3, y - r * 0.35, r * 0.28, r * 0.28), P['trang'])

    def done(self, w=0.9, col=None):
        outline_under(self.cv, w * self.s, col)
        return self.cv


def feather(L, w, n=9):
    """Lông chim dài: trục theo +x từ 0 → L."""
    top, bot = [], []
    for i in range(n + 1):
        t = i / n
        ww = w * (math.sin(math.pi * min(1, t * 1.15)) ** 0.8) * (0.35 + 0.65 * t ** 0.3)
        top.append((t * L, -ww / 2))
        bot.append((t * L, ww / 2))
    return top + bot[::-1]


def rotpts(pts, a, ox=0, oy=0):
    c, s = math.cos(a), math.sin(a)
    return [(ox + x * c - y * s, oy + x * s + y * c) for x, y in pts]


# ═══════════════════════════ LẠC LONG QUÂN ═══════════════════════════
def _mu_long_chim(v: Ve, cx, cy, sau=False, rung=0.0):
    """Mào lông chim kiểu chiến binh trên trống đồng Đông Sơn: chùm lông dài VÚT LÊN và NGẢ RA SAU như ngọn lửa
    (không phải vòng quạt), ngà khảm trứng, sống vàng, chân son; đầu chim Lạc vàng ở trán."""
    plumes = [
        ([(-3.2, 0.5), (-5.4, -3.5), (-6.0, -7.5), (-4.6, -10.5)], 2.0),
        ([(-1.6, 0.0), (-2.6, -5.0), (-1.6, -10.0), (1.4, -13.0)], 2.5),
        ([(0.2, 0.0), (0.8, -5.5), (3.0, -10.4), (6.4, -13.0)], 2.7),
        ([(1.8, 0.2), (3.6, -4.5), (6.8, -7.8), (10.4, -8.6)], 2.4),
        ([(3.2, 0.6), (5.8, -2.6), (9.0, -3.8), (12.0, -3.0)], 2.0),
    ]
    for pts, w in plumes:
        pts = [(cx + x + rung * (-y) * 0.05, cy + y) for x, y in pts]
        m = v.p.stroke(pts, [0.9, w, w * 0.9, 0.2], 10)
        v.egg_part(m, cell=1.4, gloss=0.6)
        q = catmull(pts, 10, closed=False)
        n = len(q)
        v.gold_line(q[1:int(n * 0.9)], 0.3, 0)
        # chóp vàng
        tip = v.p.stroke(q[int(n * 0.72):], [w * 0.75, 0.15], 0) * m
        lacquer(v.cv, tip, P['vang1'], P['vang2'], P['vang3'], gloss=0.6, tex=v.gold(), tex_amt=0.5)
    # chân lông: búi son
    v.part(v.p.ell(cx, cy + 0.3, 3.2, 1.5), P['son_tham'], P['son'], P['son_tuoi'], w=0.3)


def ve_long_quan(s=4, tu_the='dung', seed=0, rung=0.0):
    """tu_the: 'dung' (đứng, nhìn xuống), 'nem' (ném, nhìn xuống), 'lung' (ném, quay lưng — lúc đánh lên trên)."""
    v = Ve(44, 54, s, 20, 50, seed)
    p, cv = v.p, v.cv
    lung = tu_the == 'lung'
    nem = tu_the in ('nem', 'lung')
    hx_, hy = 0, -21.0
    # ---- khăn choàng ngọc bay sau lưng (bóng hình động) ----
    sc = p.blob([(-4.5, -17.5), (4.5, -17.5), (8.5, -12), (11.5, -6.5), (14.5, -4.0), (12.5, -2.5), (13.0, 0.5), (9.0, -2.0),
                 (6.5, -6.5), (3.0, -10)], n=8)
    v.part(sc, P['ngoc0'], P['ngoc1'], P['ngoc2'], gloss=0.9)
    cv.fill(p.stroke(catmull([(5.5, -15.5), (9.5, -10.5), (12.5, -5.6), (14.0, -4.0)], 6, closed=False), 0.35, 0) * sc, v.gold())
    # ---- giáo phía sau (đứng) ----
    if not nem:
        v.part(p.poly([(-8.3, 1.0), (-7.3, 1.0), (-7.3, -27), (-8.3, -27)]), P['canh_gian'], P['nau'], P['vang1'], gloss=0.4)
        bl = p.blob([(-7.8, -36.5), (-6.2, -31.5), (-6.6, -27.6), (-7.8, -26.8), (-9.0, -27.6), (-9.4, -31.5)], n=8)
        v.gold_part(bl)
        v.dark_line([(-7.8, -35), (-7.8, -28)], 0.25, 0)
        v.part(p.ell(-7.8, -26.6, 1.3, 0.7), P['son_tham'], P['son'], P['son_tuoi'], w=0.25)
    # ---- mào lông chim ----
    _mu_long_chim(v, hx_ + 0.5, hy - 5.6, rung=rung)
    # ---- chân ----
    st = 2.6 if not nem else 3.2
    for sx in (-1, 1):
        lx = sx * st
        leg = p.blob([(lx - 1.5, -8), (lx + 1.5, -8), (lx + 1.4, -1.2), (lx + 1.9, 0.2), (lx - 1.7, 0.3), (lx - 1.5, -1.5)], n=6)
        v.part(leg, P['da_toi'], P['da'], P['da_sang'], gloss=0.35)
        v.gold_part(p.poly([(lx - 1.6, -2.6), (lx + 1.6, -2.6), (lx + 1.6, -1.6), (lx - 1.6, -1.6)]), w=0.25)
    # ---- khố son + vạt ----
    k = p.blob([(-5.2, -10.5), (5.2, -10.5), (5.0, -6.5), (2.0, -5.6), (0, -3.2), (-2.0, -5.6), (-5.0, -6.5)], n=6)
    v.part(k, P['son_tham'], P['son'], P['son_tuoi'])
    flap = p.poly([(-1.6, -7.5), (1.6, -7.5), (1.1, -1.8), (0, -0.9), (-1.1, -1.8)])
    v.part(flap, P['son_tham'], P['son_tuoi'], P['son_sang'])
    v.gold_line([(-1.3, -2.6), (0, -1.6), (1.3, -2.6)], 0.25, 0)
    # ---- thân áo lông vũ ngọc ----
    body = p.blob([(-5.6, -17.5), (5.6, -17.5), (6.2, -13.5), (5.2, -9.4), (0, -8.6), (-5.2, -9.4), (-6.2, -13.5)], n=8)
    v.part(body, P['ngoc0'], P['ngoc2'], P['ngoc3'], rim=P['ngoc4'])
    for row, yy in enumerate([-15.2, -12.8, -10.6]):
        n = 4 if row % 2 == 0 else 3
        for i in range(n):
            xx = (i - (n - 1) / 2) * 2.6
            m = v.p.stroke([(xx - 1.3, yy), (xx, yy + 1.2), (xx + 1.3, yy)], 0.28, 6) * body
            cv.fill(m, v.gold())
    belt = p.poly([(-5.4, -10.2), (5.4, -10.2), (5.3, -8.8), (-5.3, -8.8)])
    v.gold_part(belt, w=0.3)
    cv.fill(p.ell(0, -9.5, 1.1, 1.1), P['son_tuoi'])
    # ---- tay ----
    if not nem:
        arms = [((-5.2, -16.5), (-7.6, -12.5), (-7.8, -9.8)), ((5.2, -16.5), (7.2, -12.8), (7.0, -10.0))]
        for a0, a1, a2 in arms:
            m = p.stroke([a0, a1, a2], [2.6, 2.3, 2.1], 6)
            v.part(m, P['da_toi'], P['da'], P['da_sang'], gloss=0.3)
            cv.fill(p.ell(a2[0], a2[1] + 0.2, 1.35, 1.35), P['then'])
            lacquer(cv, p.ell(a2[0], a2[1] + 0.2, 1.1, 1.1), P['da_toi'], P['da'], P['da_sang'], gloss=0.3)
            bx, by = (a0[0] + a1[0]) / 2, (a0[1] + a1[1]) / 2 + 0.6
            v.gold_part(p.ell(bx, by, 1.45, 0.65, rot=-60 if a0[0] < 0 else 60), w=0.25)
        cv.fill(p.poly([(-8.6, -10.8), (-7.0, -10.8), (-7.0, -9.6), (-8.6, -9.6)]), P['canh_gian'])
    else:
        m = p.stroke([(-5.0, -16.2), (-7.2, -12.6), (-6.6, -10.2)], [2.6, 2.3, 2.1], 6)
        v.part(m, P['da_toi'], P['da'], P['da_sang'], gloss=0.3)
        v.gold_part(p.ell(-6.4, -13.8, 1.45, 0.65, rot=-60), w=0.25)
        sh = p.poly(rotpts([(-1, -0.5), (21, -0.5), (21, 0.5), (-1, 0.5)], math.radians(-70), 6.5, -16))
        v.part(sh, P['canh_gian'], P['nau'], P['vang1'], gloss=0.4)
        tipc = rotpts([(21, 0)], math.radians(-70), 6.5, -16)[0]
        bl = p.poly(rotpts([(0, -1.6), (5.6, 0), (0, 1.6), (-0.8, 0)], math.radians(-70), tipc[0], tipc[1]))
        v.gold_part(bl)
        cv.glow(bl, P['vang3'], 1.2 * s, 0.6)
        m = p.stroke([(5.0, -16.5), (8.0, -19.5), (8.4, -23.0)], [2.6, 2.3, 2.1], 6)
        v.part(m, P['da_toi'], P['da'], P['da_sang'], gloss=0.3)
        v.gold_part(p.ell(7.0, -18.6, 1.45, 0.65, rot=40), w=0.25)
        cv.fill(p.ell(8.4, -23.2, 1.4, 1.4), P['then'])
        lacquer(cv, p.ell(8.4, -23.2, 1.15, 1.15), P['da_toi'], P['da'], P['da_sang'], gloss=0.3)
    neck = p.blob([(-3.6, -17.8), (3.6, -17.8), (2.8, -16.2), (0, -15.4), (-2.8, -16.2)], n=6)
    v.gold_part(neck, w=0.3)
    # ---- đầu ----
    head = p.ell(hx_, hy, 6.7, 6.3)
    if not lung:
        v.part(head, P['da_toi'], P['da'], P['da_sang'], gloss=0.35)
        hair = p.blob([(-6.9, -21.5), (-6.4, -25.3), (-3.5, -27.6), (0, -28.0), (3.5, -27.6), (6.4, -25.3), (6.9, -21.5),
                       (5.6, -19.4), (4.8, -22.6), (2.0, -23.8), (0, -23.0), (-2.0, -23.8), (-4.8, -22.6), (-5.6, -19.4)], n=6)
        v.part(hair, P['then'], P['then2'], P['canh_gian'], gloss=1.0)
        for sx in (-1, 1):
            ex = sx * 2.5
            cv.fill(p.ell(ex, -20.0, 0.95, 1.35), P['then'])
            cv.fill(p.ell(ex - 0.3, -20.5, 0.38, 0.42), P['trang'])
            cv.fill(p.ell(ex + sx * 0.2, -19.4, 0.3, 0.3), P['ngoc3'])
            # lông mày đậm (cương nghị)
            cv.fill(p.stroke([(ex - sx * 1.2, -22.0), (ex + sx * 1.1, -22.5)], 0.45, 0), P['then'])
        cv.fill(p.stroke([(-0.7, -17.4), (0, -17.1), (0.7, -17.4)], 0.3, 0), P['da_toi'])
        cv.fill(p.ell(-4.3, -18.6, 1.0, 0.55), P['son_tuoi'], 0.35)
        cv.fill(p.ell(4.3, -18.6, 1.0, 0.55), P['son_tuoi'], 0.35)
    else:
        v.part(head, P['then'], P['then2'], P['canh_gian'], gloss=1.0)
        cv.fill(p.ell(-6.0, -20.5, 1.1, 1.6), P['da'])
        cv.fill(p.ell(6.0, -20.5, 1.1, 1.6), P['da'])
        for xx in (-3, -1, 1, 3):
            cv.fill(p.stroke([(xx * 0.6, -27), (xx, -22), (xx * 1.1, -16.4)], 0.22, 6) * head, P['canh_gian'])
    band = p.blob([(-6.8, -24.0), (-3.5, -25.6), (0, -26.0), (3.5, -25.6), (6.8, -24.0), (6.6, -22.9), (3.4, -24.4),
                   (0, -24.8), (-3.4, -24.4), (-6.6, -22.9)], n=6)
    v.gold_part(band, w=0.3)
    for xx in (-3.6, 3.6):
        yy = -24.9 + abs(xx) * 0.12
        cv.fill(p.ell(xx, yy, 0.55, 0.55), P['then'])
        cv.fill(p.ell(xx, yy, 0.25, 0.25), P['vang3'])
    if not lung:
        # đầu chim Lạc vàng giữa trán (mỏ dài)
        bird = p.blob([(-1.4, -24.6), (0, -27.0), (1.4, -24.6), (0.4, -22.0), (0, -20.6), (-0.4, -22.0)], n=5)
        v.gold_part(bird, w=0.3)
        cv.fill(p.ell(-0.45, -25.0, 0.3, 0.3), P['then'])
    return v.done(0.95)


# ═══════════════════════════ RỒNG NƯỚC (HÓA RỒNG) ═══════════════════════════
def ve_rong_dau(s=4, seed=0, ha=0.6):
    """Đầu rồng nước kiểu thời Lý — nhìn NGHIÊNG hướng +x (xoay theo hướng lao, lật khi sang trái):
    mõm dài môi trên cuộn xoắn, hàm há răng ngà, mào lửa vàng vút về sau, râu dài, mắt to ngọc sáng."""
    v = Ve(44, 34, s, 18, 17, seed)
    p, cv = v.p, v.cv
    # bờm / mào lửa sau đầu
    flames = [([(-4, -4), (-9, -8), (-14, -9.5), (-18, -8)], 2.8), ([(-3, -1), (-9, -3), (-14, -2.5), (-17, 0.5)], 2.6),
              ([(-3, 2), (-8, 4), (-12, 7), (-16, 8)], 2.4), ([(0, -6), (-2, -11), (-6, -13.5), (-9, -13.5)], 2.4)]
    for pts, w in flames:
        m = p.stroke(pts, [w, w * 1.1, w * 0.7, 0.2], 10)
        v.gold_part(m, w=0.3)
    # râu
    for k, dy in enumerate((3.5, 5.5)):
        m = p.stroke([(10, dy - 1), (5, dy + 3), (-2, dy + 4), (-9, dy + 7 + k * 2)], [0.8, 0.6, 0.4, 0.1], 10)
        v.gold_part(m, w=0.2)
    # hàm dưới (há)
    jaw = p.blob([(-1, 2.5), (8, 2.2 + ha * 3), (15, 3.0 + ha * 6), (16.5, 4.2 + ha * 6), (9, 6.5 + ha * 3), (0, 5.5)], n=8)
    v.part(jaw, P['ngoc0'], P['ngoc2'], P['ngoc3'], rim=P['ngoc4'])
    mouth = p.blob([(1, 2.2), (14, 1.6 + ha * 4.5), (14.5, 0.4), (6, 0.0)], n=6)
    cv.fill(dilate(mouth, 0.2 * s), P['then'])
    cv.fill(mouth, P['son_tham'])
    for i in range(4):
        x = 6 + i * 2.2
        v.egg_part(p.poly([(x - 0.7, 0.2), (x + 0.7, 0.2), (x + 0.1, 1.9)]), w=0.15, cell=0.6)
    # đầu + mõm trên
    head = p.blob([(-5, -3.5), (0, -6.2), (5, -5.5), (10, -3.8), (15.5, -3.4), (18, -1.8), (17.5, 0.2), (12, 0.0), (5, 0.6), (0, 3.2), (-5, 3.6)], n=8)
    v.part(head, P['ngoc0'], P['ngoc2'], P['ngoc3'], rim=P['ngoc4'], gloss=1.0)
    # môi trên cuộn xoắn (chữ ký rồng Lý)
    curl = []
    for i in range(30):
        t = i / 29
        a = math.pi * (0.2 + 2.0 * t)
        r = 2.4 * (1 - 0.7 * t)
        curl.append((16.4 + r * math.cos(a), -3.6 - r * math.sin(a) * 0.9))
    m = p.stroke(curl, 0.75, 0)
    cv.fill(dilate(m, 0.2 * s), P['then'])
    cv.fill(m, v.gold())
    # nanh
    v.egg_part(p.poly([(13.4, 0.0), (14.6, 0.0), (14.0, 2.6)]), w=0.2, cell=0.6)
    # gờ mày + mắt
    v.gold_part(p.blob([(1.5, -5.6), (6.5, -6.8), (9.5, -4.6), (6.0, -4.4)], n=5), w=0.3)
    v.eye(5.6, -2.8, 1.55, look=(0.35, 0.05), white=P['vang3'], ring=P['then'])
    # vảy gáy
    for i in range(3):
        xx = -3.5 + i * 2.4
        m = p.stroke([(xx + 1, -3.2), (xx - 0.2, -0.6), (xx + 1, 2.0)], 0.3, 6) * head
        cv.fill(m, v.gold())
    return v.done(0.9)


def ve_rong_dot(s=4, r=6.0, seed=0, duoi=False):
    """Đốt thân rồng: nhìn từ trên, vảy chỉ vàng, vây lưng lửa vàng, mép ngà. Hướng +x."""
    W = r * 2 + 10
    v = Ve(W, W, s, W / 2, W / 2, seed)
    p, cv = v.p, v.cv
    if not duoi:
        for sy in (-1, 1):
            fin = p.poly([(-r * 0.6, sy * r * 0.7), (-r * 1.2, sy * (r + 3.5)), (0.2 * r, sy * (r + 1.8)), (r * 0.5, sy * r * 0.7)])
            v.gold_part(fin, w=0.3)
        body = p.ell(0, 0, r, r * 0.92)
        v.part(body, P['ngoc0'], P['ngoc2'], P['ngoc3'], rim=P['ngoc4'], gloss=0.95)
        for row in range(3):
            for k in range(3):
                xx = -r * 0.55 + k * r * 0.55
                yy = (row - 1) * r * 0.55
                m = p.stroke([(xx - r * 0.25, yy - r * 0.25), (xx + r * 0.12, yy), (xx - r * 0.25, yy + r * 0.25)], 0.3, 6) * body
                cv.fill(m, v.gold(), 0.9)
        # sống lưng vỏ trứng
        m = p.ell(0, 0, r * 0.95, r * 0.22) * body
        cv.fill(m, v.egg(1.2), 0.85)
    else:
        tail = p.blob([(-r, -r * 0.7), (r * 0.3, -r * 0.5), (r * 1.2, -r * 1.9), (r * 0.9, 0), (r * 1.2, r * 1.9), (r * 0.3, r * 0.5), (-r, r * 0.7)], n=8)
        v.gold_part(tail, w=0.3)
        body = p.ell(-r * 0.25, 0, r * 0.8, r * 0.7)
        v.part(body, P['ngoc0'], P['ngoc2'], P['ngoc3'], rim=P['ngoc4'])
    return v.done(0.8)


# ═══════════════════════════ QUÁI CHƯƠNG 1 ═══════════════════════════
def ve_tom_binh(s=4, ngam=False, seed=0):
    """Tôm Binh ('binh tôm tướng cá'): tôm đứng thẳng, mũ đồng chóp lông, cầm kích đồng; râu dài cong."""
    v = Ve(34, 34, s, 17, 30, seed)
    p, cv = v.p, v.cv
    # râu dài (bóng hình đặc trưng)
    for sx in (-1, 1):
        m = p.stroke([(sx * 1.2, -18.5), (sx * 6, -26), (sx * 12.5, -26.5), (sx * 15.5, -21)], [0.75, 0.55, 0.4, 0.15], 10)
        v.part(m, P['sanho_toi'], P['sanho'], P['son_sang'], w=0.3, gloss=0.4)
    # kích đồng (sau tay)
    a = -95 if not ngam else -60
    shaft = p.poly(rotpts([(-6, -0.4), (12, -0.4), (12, 0.4), (-6, 0.4)], math.radians(a), 6.5, -9))
    v.part(shaft, P['canh_gian'], P['nau'], P['vang1'], w=0.3, gloss=0.3)
    tip = rotpts([(12, 0)], math.radians(a), 6.5, -9)[0]
    v.gold_part(p.poly(rotpts([(0, -1.4), (4.2, 0), (0, 1.4), (-0.6, 0)], math.radians(a), tip[0], tip[1])), w=0.3)
    # đuôi quạt (dưới)
    for ang in (-35, 0, 35):
        f = rotpts(feather(5.2, 3.4, 6), math.radians(90 + ang), 0, -2.5)
        v.part(p.poly(f), P['sanho_toi'], P['sanho'], P['son_sang'], w=0.3)
    # thân đốt cong (từ dưới lên)
    segs = [(0.0, -3.6, 3.0), (0.6, -6.6, 3.4), (0.9, -9.8, 3.9), (0.6, -13.2, 4.3)]
    for (x, y, r) in segs:
        m = p.ell(x, y, r * 1.08, r * 0.82)
        v.part(m, P['sanho_toi'], P['sanho'], P['son_sang'], gloss=0.9)
        cv.fill(p.ell(x, y + r * 0.35, r * 0.72, r * 0.32) * m, v.egg(2.0), 0.9)
    # chân bơi
    for i, y in enumerate([-5, -7.6, -10.2]):
        for sx in (-1, 1):
            m = p.stroke([(sx * 2.6, y), (sx * 4.6, y + 1.4)], [0.6, 0.3], 0)
            cv.fill(m, P['sanho_toi'])
    # đầu giáp (carapace) + chuỷ
    head = p.blob([(-4.2, -15.0), (4.2, -15.0), (4.6, -18.5), (2.2, -21.5), (0, -22.4), (-2.2, -21.5), (-4.6, -18.5)], n=8)
    v.part(head, P['sanho_toi'], P['sanho'], P['son_sang'], gloss=0.95)
    # mũ đồng Đông Sơn + chóp lông
    helm = p.blob([(-4.0, -19.6), (-3.0, -22.4), (0, -23.4), (3.0, -22.4), (4.0, -19.6), (0, -20.3)], n=6)
    v.gold_part(helm, w=0.3)
    plume = rotpts(feather(6.5, 2.4, 8), math.radians(-115), 0.3, -23)
    v.egg_part(p.poly(plume), cell=1.2)
    # mắt cuống
    for sx in (-1, 1):
        cv.fill(p.stroke([(sx * 2.2, -18.2), (sx * 3.8, -19.6)], 0.7, 0), P['then'])
        v.eye(sx * 4.1, -19.6, 1.25, look=(0, 0.3))
    # càng (tay): ngắm → giơ cao
    for sx in (-1, 1):
        if ngam:
            pts = [(sx * 3.6, -14.5), (sx * 6.5, -16.5), (sx * 7.2, -20.5)]
            cl = (sx * 7.2, -21.6)
        else:
            pts = [(sx * 3.6, -14.0), (sx * 6.4, -12.6), (sx * 7.0, -9.6)]
            cl = (sx * 7.0, -8.6)
        v.part(p.stroke(pts, [1.4, 1.2, 1.1], 6), P['sanho_toi'], P['sanho'], P['son_sang'], w=0.3, gloss=0.5)
        claw = p.blob([(cl[0] - 1.6, cl[1] - 1.2), (cl[0] + 1.6, cl[1] - 1.2), (cl[0] + 1.8, cl[1] + 1.4), (cl[0], cl[1] + 0.4),
                       (cl[0] - 1.8, cl[1] + 1.4)], n=6)
        v.part(claw, P['sanho_toi'], P['son_tuoi'], P['son_sang'], w=0.3)
    return v.done(0.9)


def ve_cua_da(s=4, gio=False, seed=0):
    """Cua Đá: mai then lát bạc như đá ghềnh, càng son to (một bên to hơn), mắt cuống ngà."""
    v = Ve(40, 30, s, 20, 17, seed)
    p, cv = v.p, v.cv
    # chân
    for sx in (-1, 1):
        for i, (ay, ln) in enumerate([(-2.0, 7.5), (1.0, 8.0), (4.0, 7.0)]):
            base = (sx * 8.5, ay)
            knee = (sx * (8.5 + ln * 0.6), ay - 1.5 + i * 0.6)
            foot = (sx * (8.5 + ln), ay + 2.5 + i)
            v.part(p.stroke([base, knee, foot], [1.6, 1.2, 0.5], 6), P['son_tham'], P['son'], P['son_tuoi'], w=0.3, gloss=0.5)
    # càng
    for sx in (-1, 1):
        big = 1.25 if sx > 0 else 1.0
        up = -5.0 if gio else 0.0
        arm = p.stroke([(sx * 7.0, -3.5), (sx * 10.5, -7.0 + up * 0.5), (sx * 10.5, -9.5 + up)], [2.2, 2.0, 1.8], 6)
        v.part(arm, P['son_tham'], P['son'], P['son_tuoi'], w=0.3)
        cx, cy = sx * 10.6, -11.5 + up
        claw = p.blob([(cx - 2.6 * big, cy + 1.5), (cx - 2.8 * big, cy - 2.0 * big), (cx - 0.6, cy - 4.2 * big), (cx + 0.4, cy - 1.6),
                       (cx + 2.9 * big, cy - 3.3 * big), (cx + 2.8 * big, cy + 1.4), (cx, cy + 2.6)], n=6)
        v.part(claw, P['son_tham'], P['son_tuoi'], P['son_sang'], w=0.35)
        cv.fill(p.ell(cx - 0.4 * sx, cy - 2.6 * big, 0.6, 0.6), P['trung'])
    # mai
    shell = p.blob([(-9.5, -1.0), (-7.5, -5.6), (0, -7.4), (7.5, -5.6), (9.5, -1.0), (7.8, 4.4), (0, 6.4), (-7.8, 4.4)], n=8)
    v.line_under(shell, 0.4)
    lacquer(cv, shell, P['then'], P['bac0'], P['bac1'], gloss=0.95, tex=v.silver(), tex_amt=0.35)
    # vân đá: mảng bạc lá vỡ (giống ghềnh) — khi giơ càng mất giáp ⇒ bạc tối đi
    from sm_core import voronoi
    idx, edge = voronoi(cv.h, cv.w, 2.6 * s, seed + 21, 1.0)
    rng = np.random.default_rng(seed + 4)
    pick = rng.random(idx.max() + 1)[idx] > 0.45
    chips = shell * pick * smooth(0.3 * s, 0.6 * s, edge) * smooth(0.0, 0.5, np.clip(fbm(cv.h, cv.w, 6 * s, 2, seed) - 0.2, 0, 1))
    cv.fill(chips, v.silver(), 0.35 if gio else 0.9)
    # chỉ son viền mai
    m = p.stroke(catmull([(-9.0, -0.8), (-7.1, -5.0), (0, -6.7), (7.1, -5.0), (9.0, -0.8)], 6, closed=False), 0.35, 0) * shell
    cv.fill(m, P['son_tuoi'])
    # mắt cuống
    for sx in (-1, 1):
        cv.fill(p.stroke([(sx * 2.0, -6.4), (sx * 2.6, -9.2)], 0.8, 0), P['then'])
        v.eye(sx * 2.7, -9.6, 1.3, look=(0, 0.3))
    return v.done(0.9)


def ve_sua_lua(s=4, sang=0.0, seed=0):
    """Sứa Lửa: chuông son TRONG như men (lõi vàng sáng xuyên qua), gân toả vàng, diềm ngà, tua vàng uốn lượn."""
    v = Ve(30, 38, s, 15, 13, seed)
    p, cv = v.p, v.cv
    for i, x0 in enumerate([-6.0, -3.4, -0.8, 1.8, 4.6]):
        ph = i * 1.3
        pts = [(x0 * 0.8, 1.0), (x0 + 1.4 * math.sin(ph), 7), (x0 - 1.6 * math.sin(ph + 1), 12.5), (x0 + 1.0 * math.sin(ph + 2), 18 + (i % 2) * 2.5)]
        m = p.stroke(pts, [1.2, 0.9, 0.55, 0.1], 10)
        v.part(m, P['son_tham'], P['son_tuoi'], P['vang3'], w=0.25, gloss=0.4)
    # tua miệng giữa (ngắn, ngà)
    for x0 in (-1.6, 1.6):
        m = p.stroke([(x0, 0.5), (x0 * 1.6, 4.5), (x0 * 0.7, 8.5)], [1.5, 1.2, 0.3], 8)
        v.egg_part(m, w=0.25, cell=0.9)
    # diềm
    hem = p.blob([(-9.4, 0.2), (-7.4, 2.6), (-5.0, 1.4), (-2.6, 2.8), (0, 1.6), (2.6, 2.8), (5.0, 1.4), (7.4, 2.6), (9.4, 0.2), (0, -1.0)], n=6)
    v.part(hem, P['vang1'], P['vang2'], P['vang3'], w=0.3, tex=v.gold(), tex_amt=0.5)
    bell = p.blob([(-9.4, 0.8), (-9.0, -4.6), (-5.6, -9.4), (0, -11.0), (5.6, -9.4), (9.0, -4.6), (9.4, 0.8), (0, -0.2)], n=8)
    v.line_under(bell, 0.4)
    lacquer(cv, bell, P['son_tham'], P['son'], P['son_tuoi'], gloss=1.0)
    core = p.ell(0, -4.4, 5.6 + sang, 4.0 + sang * 0.6)
    cv.glow(core * bell, P['son_sang'], 1.8 * s, 0.8 + sang)
    cv.fill(p.ell(0, -4.6, 3.0, 2.2), P['vang3'], 0.55 + 0.4 * sang, 'add')
    # gân toả
    for k in range(7):
        a = math.pi * (0.08 + 0.84 * k / 6)
        m = p.stroke([(0, -5), (-8.6 * math.cos(a), -0.8 - 8.6 * math.sin(a) * 0.95 + 0.6)], [0.5, 0.22], 0) * bell
        cv.fill(m, P['vang3'], 0.85)
    cv.fill(p.ell(-3.6, -7.6, 2.0, 1.1, rot=-25), P['trang'], 0.55)
    return v.done(0.85)


def ve_ca_kiem(s=4, seed=0):
    """Cá Kiếm: thân bạc lá lưng chàm then, mỏ kiếm vàng, vây buồm son. Hướng +x (nhìn từ trên)."""
    v = Ve(46, 26, s, 20, 13, seed)
    p, cv = v.p, v.cv
    # vây buồm (đặc trưng bóng hình) — xoè 2 bên
    for sy in (-1, 1):
        sail = p.blob([(-6, sy * 2.2), (-3, sy * 8.6), (4, sy * 9.4), (6.5, sy * 3.0)], n=6)
        v.part(sail, P['son_tham'], P['son'], P['son_tuoi'], w=0.3)
        for k in range(4):
            xx = -4.5 + k * 3
            m = p.stroke([(xx + 1, sy * 2.6), (xx, sy * 8.0)], 0.25, 0) * sail
            cv.fill(m, P['vang2'])
    # đuôi chẻ
    tail = p.poly([(-12, 0), (-17.5, -6.0), (-16.0, 0), (-17.5, 6.0)])
    v.silver_part(tail, w=0.3)
    # thân
    body = p.blob([(-13, 0), (-8, -3.2), (2, -3.8), (9, -2.6), (12.5, -0.6), (12.5, 0.6), (9, 2.6), (2, 3.8), (-8, 3.2)], n=8)
    v.line_under(body, 0.35)
    lacquer(cv, body, P['bac0'], P['bac1'], P['bac2'], gloss=1.0, tex=v.silver(), tex_amt=0.5)
    back = p.blob([(-11, 0), (-6, -1.4), (4, -1.6), (11, -0.4), (11, 0.4), (4, 1.6), (-6, 1.4)], n=6)
    cv.fill(back, P['bien1'], 0.85)
    # mỏ kiếm
    sw = p.poly([(11.5, -0.9), (26, -0.15), (26, 0.15), (11.5, 0.9)])
    v.gold_part(sw, w=0.3)
    for sy in (-1, 1):
        v.eye(8.6, sy * 2.2, 0.95, look=(0.3, 0))
    return v.done(0.85)


def ve_oc_muon_hon(s=4, seed=0, nho=False):
    """Ốc Mượn Hồn: vỏ xoắn khảm trứng + chỉ vàng xoắn ốc, thân mềm then, mắt cuống."""
    k = 0.62 if nho else 1.0
    v = Ve(30 * k + 4, 28 * k + 4, s, 15 * k + 2, 16 * k + 2, seed)
    p, cv = v.p, v.cv
    # chân
    for sx in (-1, 1):
        for i in range(2):
            m = p.stroke([(sx * 3 * k, (2 + i * 2) * k), (sx * (7 + i) * k, (3 + i * 2.6) * k)], [1.2 * k, 0.5 * k], 0)
            v.part(m, P['son_tham'], P['son'], P['son_tuoi'], w=0.25, gloss=0.4)
    # thân mềm + mắt
    soft = p.blob([(-4 * k, 3 * k), (4 * k, 3 * k), (3.4 * k, 7.2 * k), (0, 8.4 * k), (-3.4 * k, 7.2 * k)], n=6)
    v.part(soft, P['son_tham'], P['son'], P['son_tuoi'], w=0.3)
    for sx in (-1, 1):
        cv.fill(p.stroke([(sx * 1.2 * k, 6.5 * k), (sx * 2.4 * k, 9.8 * k)], 0.7 * k, 0), P['then'])
        v.eye(sx * 2.5 * k, 10.2 * k, 1.15 * k, look=(0, 0.3))
    # vỏ xoắn
    shell = p.blob([(-8 * k, 2 * k), (-8.6 * k, -4 * k), (-5 * k, -9.5 * k), (1 * k, -11 * k), (6.5 * k, -8 * k), (8.6 * k, -2 * k),
                    (7 * k, 3.8 * k), (0, 4.6 * k)], n=8)
    v.line_under(shell, 0.4)
    lacquer(cv, shell, P['trung_toi'], P['trung'], P['trung_am'], gloss=0.8, tex=v.egg(1.3 * k), tex_amt=0.9)
    # chỉ vàng xoắn
    sp = []
    for i in range(60):
        t = i / 59
        a = -0.6 + t * 4.2 * math.pi
        r = (7.6 - 6.8 * t) * k
        sp.append((0.6 * k + r * math.cos(a) * 1.0, -3.4 * k + r * math.sin(a) * 0.95))
    m = p.stroke(sp, 0.55 * k, 0) * shell
    cv.fill(dilate(m, 0.2 * s), P['then'])
    cv.fill(m, v.gold())
    return v.done(0.85)


def ve_thuong_luong_dau(s=4, ha=True, seed=0):
    """Đầu Thuồng Luồng (nhìn từ trên, hướng xuống +y): đầu nêm dẹt kiểu thuồng luồng sông, gáy rộng, mõm thuôn,
    gờ mày sừng vàng vuốt ngược, vảy bạc, sống son giữa, mắt vàng đồng tử dọc ở hai bên, hàm dưới há đỏ, răng ngà."""
    v = Ve(52, 56, s, 26, 22, seed)
    p, cv = v.p, v.cv
    jd, jm, jl = hx('#03140F'), hx('#0E3A2C'), hx('#2F7258')
    # râu
    for sx in (-1, 1):
        m = p.stroke([(sx * 4.5, 14), (sx * 9, 19), (sx * 13, 27), (sx * 19, 31)], [1.0, 0.8, 0.5, 0.1], 10)
        v.silver_part(m, w=0.25)
    # vây mang
    for sx in (-1, 1):
        for i, (a, L) in enumerate([(160, 10), (185, 9), (205, 7.5)]):
            ar = math.radians(a if sx < 0 else 180 - a)
            f = rotpts(feather(L, 4.4, 8), ar, sx * 10.5, -8 + i * 3.2)
            v.part(p.poly(f), P['son_tham'], P['son'], P['son_tuoi'], w=0.3)
    if ha:
        jaw = p.blob([(-7.5, 6), (7.5, 6), (6.6, 15), (3.5, 20.5), (0, 21.5), (-3.5, 20.5), (-6.6, 15)], n=8)
        v.part(jaw, jd, jm, jl)
        mouth = p.blob([(-6, 7), (6, 7), (5.2, 14), (2.5, 18.4), (0, 19.0), (-2.5, 18.4), (-5.2, 14)], n=8)
        cv.fill(mouth, P['son_tham'])
        cv.glow(p.ell(0, 12, 4, 5) * mouth, P['son_tuoi'], 1.6 * s, 0.9)
        cv.fill(p.ell(0, 12.5, 2.2, 3.2), P['son_sang'], 0.7, 'add')
        for i in range(5):
            t = (i + 0.5) / 5
            ang = math.pi * (0.1 + 0.8 * t)
            x, y = -5.4 * math.cos(ang), 8.5 + 9.2 * math.sin(ang)
            v.egg_part(p.poly([(x - 0.9, y + 0.3), (x + 0.9, y + 0.3), (x * 0.85, y - 2.0)]), w=0.2, cell=0.7)
    head = p.blob([(-11, -14), (-5, -17), (5, -17), (11, -14), (12.5, -6), (10.5, 0), (7.5, 5.5), (5.0, 9.5), (0, 10.6),
                   (-5.0, 9.5), (-7.5, 5.5), (-10.5, 0), (-12.5, -6)], n=8)
    v.line_under(head, 0.45)
    lacquer(cv, head, jd, jm, jl, gloss=1.0, rim=hx('#64BFA0'))
    for row in range(5):
        for kx in range(-3, 4):
            xx = kx * 3.4 + (row % 2) * 1.7
            yy = -15 + row * 3.0
            m = p.stroke([(xx - 1.5, yy), (xx, yy + 1.4), (xx + 1.5, yy)], 0.32, 6) * head
            cv.fill(m, v.silver(), 0.8)
    # sống son giữa đầu
    crest = p.blob([(-1.4, -16.5), (1.4, -16.5), (1.0, -2), (0, 3), (-1.0, -2)], n=5)
    v.part(crest, P['son_tham'], P['son'], P['son_tuoi'], w=0.3)
    # gờ mày + sừng vuốt ngược
    for sx in (-1, 1):
        v.gold_part(p.blob([(sx * 3.5, -5.5), (sx * 10.5, -9.0), (sx * 13.5, -18.5), (sx * 8.0, -11.5), (sx * 3.0, -7.4)], n=5), w=0.3)
    for sx in (-1, 1):
        x, y = sx * 7.6, -3.6
        cv.fill(p.ell(x, y, 2.8, 2.2), P['then'])
        cv.glow(p.ell(x, y, 2.2, 1.7), P['vang3'], 1.2 * s, 0.6)
        lacquer(cv, p.ell(x, y, 2.35, 1.8), P['vang1'], P['vang3'], P['vang4'], gloss=0.9)
        cv.fill(p.ell(x, y, 0.5, 1.55), P['then'])
    for sx in (-1, 1):
        cv.fill(p.ell(sx * 2.0, 7.4, 0.7, 0.5), P['then'])
    return v.done(1.0)


# ═══════════════════════════ ĐẠN ═══════════════════════════
def ve_dan_dich(s=4, loai='A', r=2.6):
    """Đạn địch: lõi màu dành riêng + tâm trắng + viền ngà + quầng phát sáng (cộng). Đọc được trên mọi nền."""
    R = r * 4.2
    cv = Canvas(int(2 * R * s) + 2, int(2 * R * s) + 2)
    p = Pen(cv, cv.w / 2, cv.h / 2, s)
    core = P['danA'] if loai == 'A' else P['danB']
    rim = P['danA_vien']
    # quầng tối dưới (tách khỏi nền sáng) — luật "vành then"
    cv.fill(p.ell(0, 0, r * 1.55, r * 1.55), P['then'], 0.55)
    cv.glow(p.ell(0, 0, r, r), core, r * 0.9 * s, 1.4)
    cv.fill(p.ell(0, 0, r * 1.18, r * 1.18), rim)
    cv.fill(p.ell(0, 0, r, r), core)
    cv.fill(p.ell(0, 0, r * 0.5, r * 0.5), mix(core, P['trang'], 0.75))
    cv.fill(p.ell(-r * 0.35, -r * 0.4, r * 0.22, r * 0.22), P['trang'])
    return cv


def ve_lao(s=4, L=12.0):
    """Lao đồng của Long Quân (đạn người chơi): cán then, mũi vàng lá, vệt sáng vàng ấm phía sau. Hướng −y."""
    cv = Canvas(int(8 * s), int((L + 18) * s))
    p = Pen(cv, cv.w / 2, 4 * s, s)
    trail = p.poly([(-0.9, 4), (0.9, 4), (0.15, L + 13), (-0.15, L + 13)])
    cv.glow(trail, P['vang3'], 1.2 * s, 0.9)
    cv.fill(trail, P['vang4'], 0.55, 'add')
    v = Ve.__new__(Ve)
    v.s, v.cv, v.p, v.seed, v._t = s, cv, p, 0, {}
    sh = p.poly([(-0.45, 3), (0.45, 3), (0.45, L), (-0.45, L)])
    v.part(sh, P['canh_gian'], P['nau'], P['vang1'], w=0.25, gloss=0.4)
    bl = p.poly([(0, -1.5), (1.4, 2.4), (0.5, 3.6), (-0.5, 3.6), (-1.4, 2.4)])
    v.gold_part(bl, w=0.25)
    cv.glow(bl, P['vang3'], 1.0 * s, 0.7)
    return cv


def ve_vo_so(s=4, seed=0):
    """Ốc tiền (ốc sứ) — vật phẩm: vỏ ngà khảm trứng, khe răng then, quầng vàng."""
    v = Ve(12, 12, s, 6, 6, seed)
    p, cv = v.p, v.cv
    cv.glow(p.ell(0, 0, 3.0, 3.6), P['vang3'], 1.6 * s, 0.6)
    sh = p.ell(0, 0, 2.7, 3.4)
    v.egg_part(sh, w=0.3, cell=1.0, gloss=0.9)
    cv.fill(p.stroke([(0, -2.6), (0.4, 0), (0, 2.6)], 0.5, 6), P['then'])
    for y in (-1.6, -0.6, 0.4, 1.4):
        cv.fill(p.stroke([(-0.4, y), (0.9, y)], 0.25, 0), P['then'])
    return v.done(0.6)


def ve_ngu_tinh_dau(s=4, ha=1.0, seed=0):
    """Đầu Ngư Tinh (nhìn từ trên, hướng xuống +y): sọ giáp then lát bạc, mào gai vàng giữa, mắt mặt-trời vàng viền son
    (như tranh khắc t2), vây mang son tia vàng xoè, râu vàng cuộn, HÀM HÁ đỏ rực (điểm yếu ×3), răng vỏ trứng lởm chởm."""
    v = Ve(96, 92, s, 48, 40, seed)
    p, cv = v.p, v.cv
    jd, jm, jl = hx('#050607'), hx('#161C20'), hx('#3A4A50')
    # vây mang xoè (sau): mép răng cưa theo tia vây
    for sx in (-1, 1):
        cx_, cy_ = sx * 15, -2
        pts = [(cx_, cy_ + 9)]
        nr = 7
        for k in range(nr * 2 + 1):
            t = k / (nr * 2)
            a = math.radians(-150 + 200 * t) if sx > 0 else math.radians(-30 - 200 * t)
            R = (29 if k % 2 == 0 else 23) * (0.85 + 0.25 * math.sin(math.pi * t))
            pts.append((cx_ + math.cos(a) * R, cy_ + math.sin(a) * R * 0.85))
        fan = p.poly(catmull(pts, 3))
        v.part(fan, P['son_tham'], P['son'], P['son_tuoi'], w=0.45)
        for k in range(nr + 1):
            t = k / nr
            a = math.radians(-150 + 200 * t) if sx > 0 else math.radians(-30 - 200 * t)
            R = 29 * (0.85 + 0.25 * math.sin(math.pi * t))
            b_ = (cx_ + math.cos(a) * R * 0.95, cy_ + math.sin(a) * R * 0.85 * 0.95)
            m = p.stroke([(cx_, cy_), ((cx_ + b_[0]) / 2, (cy_ + b_[1]) / 2), b_], [1.1, 0.8, 0.25], 6) * fan
            cv.fill(m, v.gold())
    # râu vàng cuộn
    for sx in (-1, 1):
        pts = [(sx * 9, 18), (sx * 20, 26), (sx * 30, 24), (sx * 34, 16), (sx * 30, 12), (sx * 27, 16)]
        v.gold_part(p.stroke(pts, [2.0, 1.6, 1.2, 0.9, 0.6, 0.3], 10), w=0.35)
    # hàm dưới há
    drop = 10 * ha
    jaw = p.blob([(-16, 10), (16, 10), (17, 22 + drop * 0.6), (10, 32 + drop), (0, 35 + drop), (-10, 32 + drop), (-17, 22 + drop * 0.6)], n=8)
    v.part(jaw, jd, jm, jl, w=0.5)
    mouth = p.blob([(-14, 11), (14, 11), (14, 20 + drop * 0.6), (8, 28 + drop), (0, 30.5 + drop), (-8, 28 + drop), (-14, 20 + drop * 0.6)], n=8)
    cv.fill(dilate(mouth, 0.3 * s), P['then'])
    cv.fill(mouth, P['son_tham'])
    core = p.ell(0, 19 + drop * 0.5, 9, 7 + drop * 0.3)
    cv.glow(core * mouth, P['son_tuoi'], 3.5 * s, 1.4)
    cv.fill(p.ell(0, 20 + drop * 0.5, 6, 4 + drop * 0.2), P['son_sang'], 0.8, 'add')
    cv.fill(p.ell(0, 20 + drop * 0.5, 3, 2), P['vang4'], 0.8, 'add')
    # lưỡi
    v.part(p.blob([(-5, 22 + drop * 0.5), (5, 22 + drop * 0.5), (4, 27 + drop * 0.8), (0, 28.5 + drop * 0.85), (-4, 27 + drop * 0.8)], n=6),
           P['son_tham'], P['son'], P['son_tuoi'], w=0.3)
    # răng dưới (ngà, lởm chởm)
    for i in range(9):
        t = (i + 0.5) / 9
        ang = math.pi * (0.05 + 0.9 * t)
        x = -13.5 * math.cos(ang)
        y = 13 + (16 + drop) * math.sin(ang) * 0.95
        L = 3.8 + 1.8 * ((i * 7) % 3) / 2
        tip = (x * 0.82, y - L)
        v.egg_part(p.poly([(x - 1.3, y + 0.6), (x + 1.3, y + 0.6), tip]), w=0.3, cell=0.9)
    # sọ
    skull = p.blob([(-15, -26), (-6, -32), (6, -32), (15, -26), (21, -14), (22, -2), (19, 8), (14, 13), (0, 15), (-14, 13), (-19, 8), (-22, -2), (-21, -14)], n=8)
    v.line_under(skull, 0.6)
    lacquer(cv, skull, jd, jm, jl, gloss=1.0, rim=hx('#3E6E7A'))
    # giáp vảy bạc (các hàng vảy cá)
    for row in range(7):
        for kx in range(-4, 5):
            xx = kx * 4.6 + (row % 2) * 2.3
            yy = -28 + row * 4.2
            m = p.stroke([(xx - 2.2, yy), (xx, yy + 2.0), (xx + 2.2, yy)], 0.45, 6) * skull
            cv.fill(m, v.silver(), 0.85)
    # răng trên (mép hàm trên)
    for i in range(8):
        t = (i + 0.5) / 8
        x = -13 + 26 * t
        y = 11.5 + 2.5 * math.sin(math.pi * t)
        L = 4.2 if i in (1, 6) else 2.6
        v.egg_part(p.poly([(x - 1.2, y - 0.5), (x + 1.2, y - 0.5), (x, y + L)]), w=0.3, cell=0.9)
    # mào gai vàng giữa sọ
    for i in range(5):
        y = -30 + i * 6.5
        L = 7 - i * 0.8
        v.gold_part(p.poly([(-2.0, y + 3), (0, y - L * 0.6), (2.0, y + 3), (0, y + 4.5)]), w=0.35)
    # gờ mày + sừng
    for sx in (-1, 1):
        v.part(p.blob([(sx * 6, -8), (sx * 16, -14), (sx * 24, -26), (sx * 19, -12), (sx * 8, -4)], n=6), P['son_tham'], P['son'], P['son_tuoi'], w=0.4)
    # mắt mặt trời
    for sx in (-1, 1):
        x, y = sx * 14, -4
        cv.glow(p.ell(x, y, 5, 5), P['vang3'], 2.2 * s, 0.7)
        for k in range(12):
            a = k / 12 * 2 * math.pi
            ray = p.poly([(x + 4.6 * math.cos(a - 0.12), y + 4.6 * math.sin(a - 0.12)), (x + 7.2 * math.cos(a), y + 7.2 * math.sin(a)),
                          (x + 4.6 * math.cos(a + 0.12), y + 4.6 * math.sin(a + 0.12))])
            cv.fill(dilate(ray, 0.25 * s), P['then'])
            cv.fill(ray, P['son_tuoi'])
        cv.fill(p.ell(x, y, 5.4, 5.4), P['then'])
        lacquer(cv, p.ell(x, y, 4.8, 4.8), P['son_tham'], P['son'], P['son_tuoi'], gloss=0.6)
        lacquer(cv, p.ell(x, y, 3.6, 3.6), P['vang1'], P['vang3'], P['vang4'], gloss=1.0)
        cv.fill(p.ell(x + sx * 0.4, y + 0.6, 1.3, 2.4), P['then'])
        cv.fill(p.ell(x - 1.2, y - 1.4, 0.7, 0.7), P['trang'])
    return v.done(1.1)


def ve_ngu_tinh_dot(s=4, r=12.0, seed=0, chan=0.0):
    """Đốt thân Ngư Tinh có chân rết: mai then bạc vảy, gai son giữa lưng, 3 cặp chân khớp then mũi vàng. Hướng +x."""
    W = r * 2 + 24
    v = Ve(W, W, s, W / 2, W / 2, seed)
    p, cv = v.p, v.cv
    for sy in (-1, 1):
        for k, dx in enumerate((-r * 0.5, 0, r * 0.5)):
            ph = chan + k * 0.8
            base = (dx, sy * r * 0.7)
            knee = (dx + 2.5 * math.sin(ph), sy * (r + 5))
            foot = (dx - 2 + 3 * math.sin(ph + 1), sy * (r + 10))
            m = p.stroke([base, knee, foot], [2.4, 1.3, 0.15], 6)
            v.part(m, P['then'], hx('#1C2226'), hx('#3A4A50'), w=0.35, gloss=0.8)
            kx_, ky_ = knee
            v.gold_part(p.ell(kx_, ky_, 1.0, 1.0), w=0.25)
            tipm = p.stroke([(foot[0] * 0.8 + knee[0] * 0.2, foot[1] * 0.8 + knee[1] * 0.2), foot], [0.9, 0.1], 0)
            cv.fill(tipm, v.gold())
    body = p.ell(0, 0, r, r * 0.9)
    v.line_under(body, 0.5)
    lacquer(cv, body, hx('#050607'), hx('#161C20'), hx('#3A4A50'), gloss=1.0, rim=hx('#3E6E7A'))
    for row in range(4):
        for kx in range(-2, 3):
            xx = kx * r * 0.38 + (row % 2) * r * 0.19
            yy = -r * 0.75 + row * r * 0.45
            m = p.stroke([(xx - r * 0.18, yy), (xx, yy + r * 0.16), (xx + r * 0.18, yy)], 0.45, 6) * body
            cv.fill(m, v.silver(), 0.85)
    spine = p.poly([(-r * 0.7, -1.4), (r * 0.5, -2.4), (r * 0.95, 0), (r * 0.5, 2.4), (-r * 0.7, 1.4)])
    v.part(spine, P['son_tham'], P['son'], P['son_tuoi'], w=0.35)
    for k in range(3):
        xx = -r * 0.4 + k * r * 0.4
        v.gold_part(p.poly([(xx - 1.5, -1), (xx + 3.5, 0), (xx - 1.5, 1)]), w=0.25)
    return v.done(1.0)


def ve_ngu_tinh_duoi(s=4, seed=0):
    """Đuôi Ngư Tinh: vây đuôi chẻ son, tia vàng, gốc giáp then. Hướng +x (đuôi xoè về +x)."""
    v = Ve(56, 50, s, 18, 25, seed)
    p, cv = v.p, v.cv
    fin = p.blob([(-2, 0), (14, -10), (30, -21), (34, -16), (24, -2), (34, 16), (30, 21), (14, 10)], n=8)
    v.part(fin, P['son_tham'], P['son'], P['son_tuoi'], w=0.45)
    for k in range(7):
        t = k / 6
        b = (30 + 3 * math.sin(t * 3.1), -19 + 38 * t)
        m = p.stroke([(2, 0), ((2 + b[0]) / 2, b[1] * 0.5), b], [1.0, 0.7, 0.3], 6) * fin
        cv.fill(m, v.gold())
    base = p.ell(0, 0, 9, 7)
    v.line_under(base, 0.5)
    lacquer(cv, base, hx('#050607'), hx('#161C20'), hx('#3A4A50'), gloss=1.0)
    return v.done(1.0)


def ve_lo_ren(s=4, seed=0, chay=True):
    """Lò rèn (ô L, trùm Ngư Tinh): bệ đá then, miệng lò đỏ, khối sắt nung phát sáng, tàn lửa."""
    v = Ve(30, 32, s, 15, 24, seed)
    p, cv = v.p, v.cv
    base = p.blob([(-11, 4), (-12, -6), (-8, -14), (8, -14), (12, -6), (11, 4), (0, 6)], n=6)
    v.part(base, P['then'], hx('#1C1A18'), hx('#3E3630'), w=0.45, gloss=0.8)
    for k in range(4):
        m = p.stroke([(-11 + k * 0.4, -4 + k * 2.4), (11 - k * 0.4, -4 + k * 2.4)], 0.35, 0) * base
        cv.fill(m, v.gold(), 0.7)
    mouth = p.blob([(-7, -6), (-6, -12), (6, -12), (7, -6), (0, -4.5)], n=6)
    cv.fill(dilate(mouth, 0.3 * s), P['then'])
    cv.fill(mouth, P['son_tham'])
    if chay:
        cv.glow(mouth, P['son_tuoi'], 3 * s, 1.2)
        iron = p.poly([(-3.4, -9.6), (3.4, -9.6), (3.0, -6.0), (-3.0, -6.0)])
        cv.fill(dilate(iron, 0.3 * s), P['then'])
        lacquer(cv, iron, P['son'], P['son_sang'], P['vang4'], gloss=0.6)
        cv.glow(iron, P['vang3'], 1.5 * s, 0.9)
    return v.done(0.9)


