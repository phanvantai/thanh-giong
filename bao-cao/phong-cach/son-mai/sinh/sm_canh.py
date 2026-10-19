#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Cảnh chương 1 (bờ biển Ngư Tinh) — nền, đạo cụ, ánh sáng theo luật sơn mài.

Mọi đạo cụ vẽ bằng đơn vị logic qua Pen (s = 4 ⇒ máy 1080). Các hàm nhận `cv` (Canvas cảnh) và `pen` (gốc = góc trên
trái phòng) nên một bố cục phòng (danh sách đạo cụ) dựng được ở mọi độ phân giải.
"""
from __future__ import annotations

import math

import cv2
import numpy as np

from sm_core import (P, Canvas, Pen, catmull, ellipse_pts, star_pts, lacquer, fbm, voronoi, tex_trung, tex_vang, tex_then,
                     rac_vang, mix, smooth, ramp, dilate, dist_in, hx, offset_poly, bezier)


# ─────────────────────────── chất liệu toàn cảnh ───────────────────────────
class Tex:
    def __init__(self, cv: Canvas, s, seed=0):
        self.cv, self.s, self.seed = cv, s, seed
        self._t = {}

    def get(self, k):
        if k in self._t:
            return self._t[k]
        h, w, s = self.cv.h, self.cv.w, self.s
        if k == 'vang':
            t = tex_vang(h, w, sheet=6 * s, seed=self.seed + 1)
        elif k == 'bac':
            t = tex_vang(h, w, sheet=5 * s, seed=self.seed + 2, kind='bac')
        elif k == 'trung':
            t = tex_trung(h, w, cell=2.6 * s, gap=0.3 * s, seed=self.seed + 3)[0]
        elif k == 'trung_to':
            t = tex_trung(h, w, cell=4.2 * s, gap=0.35 * s, seed=self.seed + 4)[0]
        elif k == 'fbm_lon':
            t = fbm(h, w, 60 * s, 5, self.seed + 5)
        elif k == 'fbm_vua':
            t = fbm(h, w, 14 * s, 4, self.seed + 6)
        elif k == 'fbm_nho':
            t = fbm(h, w, 3 * s, 3, self.seed + 7)
        elif k == 'rac':
            t = rac_vang(h, w, dens=0.0016, seed=self.seed + 8, rmin=0.3, rmax=1.4)
        else:
            raise KeyError(k)
        self._t[k] = t
        return t


# ─────────────────────────── cát sơn mài ───────────────────────────
def ve_cat(cv: Canvas, tx: Tex, m_cat, m_nuoc, s):
    """Cát sơn mài: nâu cánh gián mài lộ son & vàng nâu; ĐƯỜNG TRIỀU (đồng mức theo khoảng cách tới nước) kẻ chỉ vàng
    + vụn vỏ trứng — cùng ngôn ngữ 'tầng sơn' với nước; cát ướt tối bóng sát mép; bột vàng rắc."""
    H, W = cv.h, cv.w
    n1, n2, n3 = tx.get('fbm_lon'), tx.get('fbm_vua'), tx.get('fbm_nho')
    t = 0.32 + 0.42 * n1 + 0.18 * (n2 - 0.5) + 0.06 * (n3 - 0.5)
    base = ramp(t, [(0, P['cat0']), (0.35, P['cat1']), (0.7, P['cat2']), (1, P['cat3'])])
    # mài lộ lớp son dưới
    son = smooth(0.62, 0.8, n2 * 0.6 + n1 * 0.4)
    base = mix(base, hx('#5A2216'), (son * 0.45)[..., None])
    cv.fill(m_cat, base)
    dn = cv2.distanceTransform((m_nuoc < 0.5).astype(np.uint8), cv2.DIST_L2, 5).astype(np.float32)
    # đường triều: đồng mức của khoảng cách tới nước
    step = 17 * s
    f = (dn + (n1 - 0.5) * 22 * s + (n2 - 0.5) * 3 * s) / step
    fr = f - np.floor(f)
    fade = smooth(150 * s, 16 * s, dn)
    wid = 0.35 * s * (0.6 + 0.8 * n2)
    line = smooth(wid + 0.5, wid - 0.3, np.abs(fr - 0.5) * step) * smooth(0.28, 0.42, n2) * fade
    cv.fill(line * m_cat, tx.get('vang'), 0.75)
    # bóng mềm phía trong mỗi đường (tầng)
    sh = smooth(0.5, 0.15, np.abs(fr - 0.32)) * fade * 0.35
    cv.fill(sh * m_cat, P['cat0'], 0.5)
    # vụn vỏ trứng dọc đường triều gần nước
    crumbs = smooth(1.6 * s, 0.4 * s, np.abs(fr - 0.47) * step) * smooth(0.66, 0.76, n3) * smooth(70 * s, 8 * s, dn)
    cv.fill(crumbs * m_cat, tx.get('trung'), 0.9)
    # vân sóng cát nhỏ (gió) — mờ
    yy = np.mgrid[0:H, 0:W][0].astype(np.float32)
    g = (yy + n1 * 90 * s + n2 * 10 * s) / (7 * s)
    rl = smooth(0.1, 0.0, np.abs(g - np.round(g))) * smooth(0.55, 0.8, n2) * (1 - fade)
    cv.fill(rl * m_cat, tx.get('vang'), 0.22)
    # cát ướt
    wet = smooth(9 * s, 1 * s, dn + (n2 - 0.5) * 6 * s) * m_cat
    cv.fill(wet, P['cat0'], 0.75)
    refl = smooth(5 * s, 0.5 * s, dn + (n3 - 0.5) * 3 * s) * m_cat
    cv.fill(refl, P['bien3'], 0.32, 'add')
    cv.fill(tx.get('rac') * m_cat, P['vang3'], 0.75)


def ve_manh_vo_trung(cv, pen, tx, pts, seed=0, n=40, r=1.2, op=0.9):
    """Rải mảnh vỏ trứng / vỏ sò vụn trên cát."""
    rng = np.random.default_rng(seed)
    polys = []
    for i in range(n):
        x, y = pts[0] + rng.random() * pts[2], pts[1] + rng.random() * pts[3]
        rr = r * (0.4 + rng.random())
        k = rng.integers(3, 6)
        a0 = rng.random() * 6.28
        polys.append([(x + rr * math.cos(a0 + j * 6.28 / k) * (0.6 + 0.6 * rng.random()),
                       y + rr * math.sin(a0 + j * 6.28 / k) * (0.6 + 0.6 * rng.random())) for j in range(k)])
    m = cv.mask([pen.T(p) for p in polys])
    cv.shadow(m, 0.5 * pen.s, 0.7 * pen.s, 0.5 * pen.s, 0.5)
    cv.fill(m, tx.get('trung_to'), op)


# ─────────────────────────── nước sơn mài nhiều tầng ───────────────────────────
def ve_nuoc(cv: Canvas, tx: Tex, m_nuoc, s, band=13.0, glow=1.0, bot=True):
    """Biển: các TẦNG sơn mài (ngọc gần bờ → then xanh ngoài khơi), mỗi ranh tầng có chỉ vàng uốn;
    bọt khảm vỏ trứng dọc bờ và từng mảng rời trên ranh tầng; hạt lân tinh ngọc."""
    H, W = cv.h, cv.w
    n1, n2, n3 = tx.get('fbm_lon'), tx.get('fbm_vua'), tx.get('fbm_nho')
    d = cv2.distanceTransform((m_nuoc > 0.5).astype(np.uint8), cv2.DIST_L2, 5).astype(np.float32)
    dw = d + (n2 - 0.5) * 9 * s + (n1 - 0.5) * 14 * s
    tb = np.clip(dw / (band * s), 0, 6)
    k = np.floor(tb)
    fr = tb - k
    lv = (k + smooth(0.82, 1.0, fr)) / 5.0
    cols = [(0.0, P['ngoc2'] * 0.95), (0.2, P['bien3']), (0.4, P['bien2']), (0.6, P['bien1']), (0.85, P['bien0']), (1.2, hx('#020A0F'))]
    col = ramp(np.clip(lv, 0, 1.2) / 1.2, [(c[0] / 1.2, c[1]) for c in cols])
    # ánh mài trong mỗi tầng: sáng ở mép trong tầng (giống lớp sơn được mài lộ)
    col = col * (1.0 + 0.22 * smooth(0.6, 0.0, fr)[..., None] * (1 - np.clip(lv, 0, 1))[..., None])
    col = col * (0.92 + 0.16 * n3[..., None])
    cv.fill(m_nuoc, col)
    # chỉ vàng ranh tầng
    edge = smooth(0.06, 0.0, np.minimum(fr, 1 - fr)) * (tb > 0.6) * (tb < 5.5)
    edge = edge * smooth(0.25, 0.5, n3 * 0.5 + n2 * 0.5)
    cv.fill(edge * m_nuoc, tx.get('vang'), 0.85)
    # bọt vỏ trứng dọc bờ (mép răng cưa theo nhiễu)
    foam = smooth(2.6 * s, 1.6 * s, d + (n3 - 0.5) * 2.6 * s - (n2 - 0.5) * 2.2 * s) * m_nuoc
    # mảng bọt rời bám ranh tầng 1–2
    isl = smooth(0.12, 0.04, np.abs(tb - 1.0 - (n2 - 0.5) * 0.3)) * smooth(0.6, 0.72, n3) * m_nuoc
    isl2 = smooth(0.08, 0.02, np.abs(tb - 2.0)) * smooth(0.66, 0.76, n3) * m_nuoc
    fm = np.clip(foam + isl + isl2 * 0.8, 0, 1)
    cv.shadow(fm, 0, 0.6 * s, 0.8 * s, 0.45, P['bien0'])
    cv.fill(fm, tx.get('trung') * np.array([1.0, 0.97, 1.0], np.float32), 0.96)
    # lân tinh
    rng = np.random.default_rng(77)
    sp = np.zeros((H, W), np.float32)
    ys, xs = np.nonzero((m_nuoc > 0.5) & (tb > 0.8))
    if len(xs):
        idx = rng.choice(len(xs), size=min(len(xs), int(len(xs) * 0.0009)), replace=False)
        for i in idx:
            sp[ys[i], xs[i]] = 0.6 + 0.4 * rng.random()
        sp = cv2.GaussianBlur(sp, (0, 0), 0.9 * s) * (2 * math.pi * (0.9 * s) ** 2) * 0.5 * (1 - fm) * (1 - np.clip(cv2.GaussianBlur(edge, (0, 0), 1.2 * s) * 3, 0, 1))
        cv.glow(sp, hx('#3FB8C8'), 1.8 * s, 0.9 * glow)
        cv.fill(np.clip(sp, 0, 1), hx('#A6E4FF'), 0.9, 'add')
    # vệt sáng mặt nước (bóng sơn)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    gl = smooth(0.82, 0.95, n2) * smooth(0.5, 0.9, np.sin(yy / (2.2 * s) + n1 * 30) * 0.5 + 0.5) * (tb > 0.5) * m_nuoc
    cv.fill(gl * (1 - np.clip(lv, 0, 1)) * 0.5 * (1 - fm) * (1 - np.clip(edge * 3, 0, 1)), hx('#A6E4FF'), 0.35, 'add')
    return d


# ─────────────────────────── đá ghềnh ───────────────────────────
def ve_da(cv, pen, tx, pts=None, seed=0, bong=True, cao=1.0, c=None, r=None, k=0.0, ha=True):
    """Ghềnh đá sơn mài: khối then bóng tròn méo; TẦNG ĐÁ = đường đồng mức (cùng luật với tầng nước, đường triều):
    phía sáng (trên-trái) kẻ CHỈ VÀNG, phía khuất kẻ then; đỉnh phủ BẠC LÁ mài; chân đá có HÀ (vỏ trứng) bám.
    Gọi bằng (c=(x,y), r=(rx,ry)) hoặc pts (đa giác → lấy khung)."""
    s = pen.s
    rng = np.random.default_rng(seed)
    if c is None:
        xs = [q[0] for q in pts]; ys = [q[1] for q in pts]
        c = ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2)
        r = ((max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2)
    cx, cy = c
    rx, ry = r
    n = int(rng.integers(8, 12))
    V = []
    for i in range(n):
        a = i / n * 2 * math.pi + rng.random() * 0.3
        rr = 0.82 + 0.3 * rng.random()
        if rng.random() < 0.18:
            rr *= 0.8  # khía lõm
        V.append((cx + math.cos(a) * rx * rr, cy + math.sin(a) * ry * rr))
    m = pen.blob(V, n=6)
    if bong:
        cv.shadow(m, 2.2 * s * cao, 3.2 * s * cao, 2.4 * s, 0.8)
    cv.fill(dilate(m, 0.5 * s), P['then'])
    lacquer(cv, m, hx('#080B0D'), hx('#1C282E'), hx('#4A626A'), gloss=1.0, rim=hx('#2E5A66'))
    ys_, xs_ = np.nonzero(m > 0.02)
    if len(xs_) == 0:
        return m
    y0, y1, x0, x1 = max(0, ys_.min() - 2), ys_.max() + 3, max(0, xs_.min() - 2), xs_.max() + 3
    mm = m[y0:y1, x0:x1]
    d = dist_in(mm)
    hh, ww = mm.shape
    yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32)
    # hướng sáng: 1 ở trên-trái, 0 ở dưới-phải
    lit = np.clip(1.0 - ((xx / max(ww, 1)) * 0.55 + (yy / max(hh, 1)) * 0.85) + 0.15, 0, 1)
    nz = fbm(hh, ww, 6 * s, 2, seed + 3)
    dd = d / s + (nz - 0.5) * 1.6 - (1 - lit) * 1.5          # đồng mức méo, dồn về phía khuất
    step = max(1.3, min(rx, ry) * 0.21)
    f = dd / step
    fr = f - np.floor(f)
    ln = smooth(0.17, 0.05, np.abs(fr - 0.5)) * (f > 0.6) * mm
    lnd = smooth(0.17, 0.05, np.abs(fr - 0.62)) * (f > 0.6) * mm
    gold = ln * smooth(0.45, 0.7, lit)
    dark = ln * smooth(0.5, 0.3, lit)
    cap = smooth(2.6, 3.4, f) * smooth(0.5, 0.75, lit) * mm
    full = np.zeros_like(m)
    full[y0:y1, x0:x1] = cap
    cv.fill(full, tx.get('bac'), 0.8)
    full[:] = 0
    full[y0:y1, x0:x1] = lnd * smooth(0.4, 0.65, lit)
    cv.fill(full, P['then'], 0.6)
    full[:] = 0
    full[y0:y1, x0:x1] = gold
    cv.fill(full, tx.get('vang'), 1.0)
    full[:] = 0
    full[y0:y1, x0:x1] = dark
    cv.fill(full, P['then'], 0.7)
    # mép sáng trên-trái
    rim = smooth(0.9 * s, 0.2 * s, d) * smooth(0.6, 0.85, lit) * mm
    full[:] = 0
    full[y0:y1, x0:x1] = rim
    cv.fill(full, tx.get('vang'), 0.9)
    # hà bám chân (vỏ trứng)
    if ha:
        band = smooth(1.6 * s, 0.3 * s, d) * smooth(0.45, 0.2, lit) * mm
        sp = (fbm(hh, ww, 1.1 * s, 2, seed + 9) > 0.62) * band
        full[:] = 0
        full[y0:y1, x0:x1] = sp
        cv.fill(full, P['trung_toi'], 0.9)
    return m


# ─────────────────────────── cột trống đồng / lửa ───────────────────────────
def ve_lua(cv, pen, x, y, r=5.0, seed=0, manh=1.0):
    """Ngọn lửa sơn mài: 3 lớp lưỡi lửa (son tối → son tươi → vàng), viền then, quầng sáng cộng."""
    s = pen.s
    rng = np.random.default_rng(seed)
    cv.glow(pen.ell(x, y - r * 0.8, r * 1.4, r * 1.6), P['son_sang'], r * 2.4 * s, 0.55 * manh)
    for layer, (col, k) in enumerate([(P['son'], 1.0), (P['son_tuoi'], 0.72), (P['vang3'], 0.45)]):
        tongues = []
        for i in range(5):
            a = (i - 2) * 0.32 + (rng.random() - 0.5) * 0.15
            L = r * k * (2.3 - abs(i - 2) * 0.45) * (0.85 + 0.3 * rng.random())
            bx = x + (i - 2) * r * k * 0.32
            tip = (bx + math.sin(a) * L + (rng.random() - 0.5) * r * 0.3, y - L)
            pts = [(bx - r * k * 0.42, y), (bx - r * k * 0.2, y - L * 0.5), tip, (bx + r * k * 0.25, y - L * 0.45), (bx + r * k * 0.42, y)]
            tongues.append(catmull(pts, 6))
        base = ellipse_pts(x, y - r * k * 0.1, r * k * 0.9, r * k * 0.5, 0, 24)
        m = cv.mask([pen.T(t) for t in tongues] + [pen.T(base)])
        if layer == 0:
            cv.fill(dilate(m, 0.4 * s), P['then'])
        cv.fill(m, col)
    cv.fill(pen.ell(x, y - r * 0.5, r * 0.5, r * 0.6), P['vang4'], 0.8, 'add')


def ve_cot_dong(cv, pen, tx, x, y, seed=0):
    """Cột đồng Đông Sơn cắm lửa (nhìn 3/4 trên): thân trụ vàng đồng có băng hoa văn, bồn trống trên đỉnh."""
    s = pen.s
    sh = pen.ell(x + 3, y + 1, 7, 3)
    cv.fill(cv2.GaussianBlur(sh, (0, 0), 1.5 * s), P['then'], 0.6)
    body = pen.poly([(x - 4, y), (x + 4, y), (x + 3.6, y - 18), (x - 3.6, y - 18)])
    base = pen.ell(x, y, 4, 1.8)
    m = np.maximum(body, base)
    cv.fill(dilate(m, 0.45 * s), P['then'])
    lacquer(cv, m, P['vang0'], P['vang1'], P['vang3'], gloss=0.9, tex=tx.get('vang'), tex_amt=0.5, spec_col=P['vang4'], lx=-0.9, ly=-0.2)
    for yy in (y - 5, y - 12):
        b = pen.poly([(x - 4, yy - 0.6), (x + 4, yy - 0.6), (x + 4, yy + 0.6), (x - 4, yy + 0.6)]) * m
        cv.fill(b, P['then'], 0.8)
    # vòng tròn tiếp tuyến trên băng giữa
    for i in range(3):
        cx = x - 2.4 + i * 2.4
        cv.fill(pen.ell(cx, y - 8.5, 0.9, 0.9) * m, P['then'], 0.85)
        cv.fill(pen.ell(cx, y - 8.5, 0.4, 0.4) * m, P['vang3'])
    # bồn trống
    top = pen.ell(x, y - 18.5, 6.5, 2.6)
    rimm = pen.ell(x, y - 19.2, 6.5, 2.6)
    cv.fill(dilate(np.maximum(top, rimm), 0.45 * s), P['then'])
    lacquer(cv, top, P['vang0'], P['vang1'], P['vang2'], gloss=0.6, tex=tx.get('vang'), tex_amt=0.5)
    face = pen.ell(x, y - 19.4, 5.6, 2.1)
    cv.fill(face, P['canh_gian'])
    cv.fill(cv.mask([pen.T(star_pts(x, y - 19.4, 0.8, 2.0, 7))]) * face, P['vang2'], 0.7)
    ve_lua(cv, pen, x, y - 19.6, 4.2, seed)


# ─────────────────────────── cửa đồng ───────────────────────────
def ve_cua_dong(cv, pen, tx, x, y, w=48, h=30, mo=0.0):
    """Cửa đồng (cửa ra phòng): khung đá then, hai cánh đồng nổi mặt trống sao 14 cánh + vòng tiếp tuyến."""
    s = pen.s
    frame = pen.blob([(x - w / 2 - 6, y + h), (x - w / 2 - 7, y + 2), (x - w / 2, y - 6), (x, y - 9), (x + w / 2, y - 6), (x + w / 2 + 7, y + 2),
                      (x + w / 2 + 6, y + h)], n=6)
    cv.shadow(frame, 0, 3 * s, 3 * s, 0.7)
    cv.fill(dilate(frame, 0.5 * s), P['then'])
    lacquer(cv, frame, P['then'], hx('#1E1A1A'), hx('#3A3434'), gloss=0.8)
    door = pen.blob([(x - w / 2, y + h), (x - w / 2, y + 3), (x - w / 4, y - 2), (x, y - 3.5), (x + w / 4, y - 2), (x + w / 2, y + 3),
                     (x + w / 2, y + h)], n=6)
    cv.fill(dilate(door, 0.5 * s), P['then'])
    lacquer(cv, door, P['vang0'], P['vang1'], P['vang3'], gloss=0.85, tex=tx.get('vang'), tex_amt=0.6, spec_col=P['vang4'])
    # khe giữa
    cv.fill(pen.poly([(x - 0.5, y - 3), (x + 0.5, y - 3), (x + 0.5, y + h), (x - 0.5, y + h)]), P['then'])
    # mặt trống
    cx, cy = x, y + h * 0.42
    for r, col in [(12.5, P['then']), (11.6, None)]:
        mm = pen.ell(cx, cy, r, r)
        if col is not None:
            cv.fill(mm * door, col, 0.9)
        else:
            lacquer(cv, mm, P['vang1'], P['vang2'], P['vang3'], gloss=0.6, tex=tx.get('vang'), tex_amt=0.5)
    for r in (10.2, 7.6, 4.8):
        ring = np.clip(pen.ell(cx, cy, r, r) - pen.ell(cx, cy, r - 0.5, r - 0.5), 0, 1)
        cv.fill(ring, P['then'], 0.85)
    # vòng tiếp tuyến giữa r 7.6..10.2
    for k in range(14):
        a = k / 14 * 2 * math.pi
        px, py = cx + 8.9 * math.cos(a), cy + 8.9 * math.sin(a)
        cv.fill(pen.ell(px, py, 0.8, 0.8), P['then'], 0.85)
        cv.fill(pen.ell(px, py, 0.32, 0.32), P['vang4'])
    st = cv.mask([pen.T(star_pts(cx, cy, 1.6, 4.6, 14))])
    cv.fill(st, P['vang4'])
    cv.fill(dilate(st, 0.25 * s) - st, P['then'], 0.6)
    # khe sáng (ngọc) — cửa đang đóng: mờ
    cv.glow(pen.poly([(x - 0.4, y - 2), (x + 0.4, y - 2), (x + 0.4, y + h), (x - 0.4, y + h)]), P['ngoc3'], 2.0 * s, 0.35 + 0.8 * mo)


# ─────────────────────────── thuyền Đông Sơn đắm ───────────────────────────
def ve_thuyen_dam(cv, pen0, tx, x, y, rot=-22, seed=0):
    """Xác thuyền Đông Sơn (mũi đầu chim Lạc, đuôi cong lông chim) gãy đôi trên bãi:
    vỏ son mài, băng hoa văn vòng tiếp tuyến vàng, lòng then sườn chỉ vàng; buồm cánh dơi (sườn then) rách, ván vụn."""
    s = pen0.s
    pen = Pen(cv, *pen0.pt(x, y), s, rot=rot)
    L = 42
    # buồm cánh dơi rơi trên cát
    sail_pts = [(-10, 8), (14, 6), (26, 18), (22, 32), (6, 38), (-6, 30), (-12, 18)]
    sail = pen.blob(sail_pts, n=6)
    for hpts in ([(8, 20), (13, 22), (11, 27), (6, 25)], [(-4, 26), (0, 27), (-2, 31)]):
        sail = np.clip(sail - pen.blob(hpts, n=4), 0, 1)
    cv.shadow(sail, 1.2 * s, 1.8 * s, 1.4 * s, 0.6)
    cv.fill(dilate(sail, 0.4 * s), P['then'])
    lacquer(cv, sail, hx('#5A2E18'), hx('#8E4A26'), hx('#C07440'), gloss=0.35)
    for k in range(6):
        t = k / 5
        a = (-10 + 24 * t, 7 - 1 * t)
        b = (-6 + 28 * t * 1.0, 33 + 2 * math.sin(t * 3))
        m = pen.stroke([a, ((a[0] + b[0]) / 2 + 2, (a[1] + b[1]) / 2), b], 0.7, 6) * sail
        cv.fill(m, P['then'], 0.85)
        cv.fill(pen.stroke([(a[0] - 0.4, a[1]), ((a[0] + b[0]) / 2 + 1.6, (a[1] + b[1]) / 2), (b[0] - 0.4, b[1])], 0.25, 6) * sail, tx.get('vang'), 0.5)

    def hull_pts(a, b, dx=0.0, dy=0.0, beam=12.0):
        top, bot = [], []
        for i in range(25):
            t = a + (b - a) * i / 24
            ww = beam * (1 - abs(t) ** 2.4) + 1.2
            top.append((t * L + dx, -ww + dy))
            bot.append((t * L + dx, ww * 0.8 + dy))
        return top + bot[::-1]
    halves = [(-1.0, -0.05, 0, 0), (0.08, 1.0, 3.5, 2.8)]
    ms = [pen.poly(hull_pts(a, b, dx, dy)) for a, b, dx, dy in halves]
    hull_m = np.maximum(ms[0], ms[1])
    # mũi chim Lạc (đầu chim: mào, mắt, mỏ dài) + đuôi lông cong
    bow = pen.blob([(-L + 2, -6), (-L - 4, -11), (-L - 9, -14), (-L - 13, -13), (-L - 12, -9), (-L - 6, -6), (-L - 1, 4)], n=6)
    beak = pen.poly([(-L - 12.5, -12.6), (-L - 25, -9.0), (-L - 12, -10.2)])
    crest = pen.stroke([(-L - 8, -14), (-L - 6, -19), (-L - 1, -21)], [1.8, 1.2, 0.2], 6)
    stern = pen.blob([(L + 1, -5), (L + 7, -12), (L + 12, -20), (L + 15, -22), (L + 14, -16), (L + 9, -6), (L + 3, 4)], n=6)
    stern = np.clip(stern, 0, 1)
    allm = np.maximum.reduce([hull_m, bow, beak, crest, stern])
    cv.shadow(allm, 3 * s, 4 * s, 3 * s, 0.8)
    cv.fill(dilate(allm, 0.55 * s), P['then'])
    for mm_ in (bow, stern, crest):
        lacquer(cv, mm_, P['vang0'], P['vang1'], P['vang3'], gloss=0.9, tex=tx.get('vang'), tex_amt=0.55, spec_col=P['vang4'])
    lacquer(cv, beak, P['vang1'], P['vang2'], P['vang4'], gloss=0.9, tex=tx.get('vang'), tex_amt=0.4)
    cv.fill(pen.ell(-L - 10.2, -11.6, 1.1, 1.1), P['then'])
    cv.fill(pen.ell(-L - 10.5, -11.9, 0.35, 0.35), P['trang'])
    for mm_ in ms:
        lacquer(cv, mm_, P['son_tham'], P['son'], P['son_tuoi'], gloss=1.0)
    # băng hoa văn mạn ngoài: dải then + vòng tiếp tuyến vàng
    for (a, b, dx, dy) in halves:
        t0, t1 = a + 0.08, b - 0.08
        band = []
        for i in range(21):
            t = t0 + (t1 - t0) * i / 20
            ww = 12 * (1 - abs(t) ** 2.4) + 1.2
            band.append((t * L + dx, ww * 0.8 - 3.2 + dy))
        for i in range(20, -1, -1):
            t = t0 + (t1 - t0) * i / 20
            ww = 12 * (1 - abs(t) ** 2.4) + 1.2
            band.append((t * L + dx, ww * 0.8 - 0.9 + dy))
        bm = pen.poly(band)
        cv.fill(bm, P['then'], 0.9)
        nC = 7
        for j in range(nC):
            t = t0 + (t1 - t0) * (j + 0.5) / nC
            ww = 12 * (1 - abs(t) ** 2.4) + 1.2
            px_, py_ = t * L + dx, ww * 0.8 - 2.05 + dy
            ring = np.clip(pen.ell(px_, py_, 1.05, 0.95) - pen.ell(px_, py_, 0.55, 0.5), 0, 1)
            cv.fill(ring, tx.get('vang'))
            cv.fill(pen.ell(px_, py_, 0.25, 0.25), P['vang3'])
            if j < nC - 1:
                t2 = t0 + (t1 - t0) * (j + 1.5) / nC
                ww2 = 12 * (1 - abs(t2) ** 2.4) + 1.2
                cv.fill(pen.line([(px_ + 0.9, py_ - 0.6), (t2 * L + dx - 0.9, ww2 * 0.8 - 2.05 + dy + 0.6)], 0.25) * bm, tx.get('vang'), 0.9)
    # lòng thuyền
    for (a, b, dx, dy) in halves:
        t0, t1 = a + 0.1, b - 0.1
        inner = []
        for i in range(21):
            t = t0 + (t1 - t0) * i / 20
            ww = 8.6 * (1 - abs(t) ** 2.2)
            inner.append((t * L + dx, -ww + 0.6 + dy))
        for i in range(20, -1, -1):
            t = t0 + (t1 - t0) * i / 20
            ww = 8.6 * (1 - abs(t) ** 2.2)
            inner.append((t * L + dx, ww * 0.35 - 0.6 + dy))
        im = pen.poly(inner)
        cv.fill(dilate(im, 0.3 * s), P['then'])
        lacquer(cv, im, hx('#0E0806'), hx('#1E120C'), hx('#3A2216'), gloss=0.5, lx=0.6, ly=0.8)
        for j in range(6):
            t = t0 + (t1 - t0) * (j + 0.5) / 6
            xx_ = t * L + dx
            ww = 8.6 * (1 - abs(t) ** 2.2)
            m2 = pen.stroke([(xx_, -ww + 1.0 + dy), (xx_ + 0.8, -ww * 0.3 + dy), (xx_, ww * 0.35 - 0.9 + dy)], 0.6, 6) * im
            cv.fill(m2, tx.get('vang'), 0.8)
        # ván sàn
        cv.fill(pen.line([(t0 * L + dx + 3, -2.5 + dy), (t1 * L + dx - 3, -2.5 + dy)], 0.3) * im, P['canh_gian'], 0.8)
    # mép gãy: ván tưa
    for j in range(6):
        yy_ = -10 + j * 3.4
        for side, x0 in ((1, -2.2), (-1, 3.2)):
            m3 = pen.poly([(x0, yy_), (x0 + side * (1.4 + (j % 3)), yy_ + 0.7), (x0, yy_ + 1.5)])
            cv.fill(dilate(m3, 0.3 * s), P['then'])
            cv.fill(m3, hx('#6A3A20'))
    # cột buồm gãy
    mast = pen.stroke([(-6, -3), (4, 12), (12, 27)], 1.8, 0)
    cv.shadow(mast, 1.5 * s, 2 * s, 1.5 * s, 0.6)
    cv.fill(dilate(mast, 0.4 * s), P['then'])
    lacquer(cv, mast, P['canh_gian'], P['nau'], hx('#8C6A3F'), gloss=0.6)
    # ván vụn rải
    rng = np.random.default_rng(seed + 3)
    for j in range(5):
        px_, py_ = -20 + rng.random() * 50, 16 + rng.random() * 14
        ang = rng.random() * 3.14
        pl = [(px_ + math.cos(ang) * 4, py_ + math.sin(ang) * 4), (px_ - math.cos(ang) * 4, py_ - math.sin(ang) * 4)]
        m = pen.line(pl, 1.3)
        cv.shadow(m, 0.8 * s, 1.2 * s, 0.8 * s, 0.6)
        cv.fill(dilate(m, 0.3 * s), P['then'])
        cv.fill(m, hx('#7A3A22') if j % 2 else hx('#5A3420'))
    return allm


# ─────────────────────────── cọc tre + lưới chài ───────────────────────────
def ve_coc_tre(cv, pen, tx, x, y, h=16, r=2.0, nuoc=False):
    s = pen.s
    if nuoc:
        for k in range(3):
            ring = np.clip(pen.ell(x, y, 3.5 + k * 2.4, 1.6 + k * 1.0) - pen.ell(x, y, 3.0 + k * 2.4, 1.2 + k * 1.0), 0, 1)
            cv.fill(ring, P['trung'], 0.55 - k * 0.15)
    else:
        sh = pen.poly([(x - r, y), (x + r, y), (x + r + h * 0.5, y + h * 0.35), (x - r + h * 0.5, y + h * 0.35)])
        cv.fill(cv2.GaussianBlur(sh, (0, 0), 1.0 * s), P['then'], 0.55)
    body = np.maximum(pen.poly([(x - r, y), (x + r, y), (x + r, y - h), (x - r, y - h)]), pen.ell(x, y, r, r * 0.45))
    top = pen.ell(x, y - h, r, r * 0.45)
    m = np.maximum(body, top)
    cv.fill(dilate(m, 0.4 * s), P['then'])
    lacquer(cv, m, hx('#4A3410'), hx('#9A7A2E'), hx('#D8BE66'), gloss=0.9, lx=-0.95, ly=-0.1)
    for k in range(1, 4):
        yy = y - h * k / 4
        cv.fill(pen.ell(x, yy, r * 1.05, r * 0.35) * m, P['then'], 0.85)
        cv.fill(pen.ell(x - r * 0.2, yy - r * 0.15, r * 0.8, r * 0.2) * m, P['vang3'], 0.5)
    cv.fill(top, hx('#3A2810'))
    cv.fill(pen.ell(x, y - h, r * 0.6, r * 0.25), P['then'])
    return m


def ve_luoi(cv, pen, tx, outline, seed=0, mat=2.6, op=0.85):
    """Lưới chài phơi trên cát: mắt lưới thoi chỉ vàng mảnh, phao vỏ trứng ở mép."""
    s = pen.s
    m = pen.blob(outline, n=6)
    H, W = cv.h, cv.w
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    n = fbm(H, W, 10 * s, 2, seed + 3)
    u = (xx + yy * 0.6 + n * 8 * s) / (mat * s)
    v = (xx - yy * 0.6 - n * 8 * s) / (mat * s)
    net = np.maximum(smooth(0.11, 0.0, np.abs(u - np.round(u))), smooth(0.11, 0.0, np.abs(v - np.round(v)))) * m
    cv.shadow(net, 0.4 * s, 0.6 * s, 0.4 * s, 0.6)
    cv.fill(net, tx.get('vang'), op)
    pts = catmull(outline, 6)
    for i in range(0, len(pts), 5):
        px, py = pts[i]
        b = pen.ell(px, py, 1.2, 1.0)
        cv.fill(dilate(b, 0.3 * s), P['then'])
        lacquer(cv, b, P['trung_toi'], P['trung'], P['trung_am'], gloss=0.9)


# ─────────────────────────── san hô ───────────────────────────
def ve_san_ho(cv, pen, tx, x, y, seed=0, size=1.0):
    """Rạn san hô: nhánh son cam phân đôi (đệ quy), đầu nhánh vàng, polyp vỏ trứng, chân đá then."""
    s = pen.s
    rng = np.random.default_rng(seed)
    strokes = []

    def br(px, py, ang, L, w, d):
        ex, ey = px + math.cos(ang) * L, py + math.sin(ang) * L
        mid = (px + math.cos(ang) * L * 0.5 + (rng.random() - 0.5) * L * 0.3, py + math.sin(ang) * L * 0.5)
        strokes.append(([(px, py), mid, (ex, ey)], [w, w * 0.8, w * 0.65], d))
        if d < 3:
            for da in (-0.5, 0.45):
                br(ex, ey, ang + da + (rng.random() - 0.5) * 0.3, L * (0.68 + 0.15 * rng.random()), w * 0.68, d + 1)
    for a in (-2.1, -1.6, -1.05):
        br(x, y, a + (rng.random() - 0.5) * 0.2, 7.5 * size, 2.6 * size, 0)
    ms = [pen.stroke(p, w, 6) for (p, w, d) in strokes]
    allm = np.maximum.reduce(ms)
    cv.shadow(allm, 1.5 * s, 2.5 * s, 1.5 * s, 0.7)
    cv.fill(dilate(allm, 0.45 * s), P['then'])
    lacquer(cv, allm, P['sanho_toi'], P['sanho'], P['son_sang'], gloss=0.9)
    for (p, w, d) in strokes:
        if d == 3:
            ex, ey = p[-1]
            tip = pen.ell(ex, ey, w[-1] * 0.8, w[-1] * 0.8)
            cv.fill(tip, tx.get('vang'))
    # polyp ngà
    for (p, w, d) in strokes:
        if d in (1, 2):
            mx, my = p[1]
            cv.fill(pen.ell(mx, my, 0.5, 0.5), P['trung'])
    base = pen.blob([(x - 6 * size, y + 1), (x - 3, y - 2.5), (x + 4, y - 2), (x + 7 * size, y + 1.5), (x + 2, y + 3.5), (x - 4, y + 3)], n=5)
    cv.fill(dilate(base, 0.4 * s), P['then'])
    lacquer(cv, base, P['then'], hx('#1C1A1C'), hx('#3A3A40'), gloss=0.8)
    return allm


def ve_sao_bien(cv, pen, tx, x, y, r=2.6, rot=0.0):
    s = pen.s
    m = cv.mask([pen.T(catmull(star_pts(x, y, r * 0.42, r, 5, rot), 3))])
    cv.shadow(m, 0.4 * s, 0.7 * s, 0.5 * s, 0.6)
    cv.fill(dilate(m, 0.3 * s), P['then'])
    lacquer(cv, m, P['vang1'], P['vang2'], P['vang3'], gloss=0.6, tex=tx.get('vang'), tex_amt=0.5)
    cv.fill(pen.ell(x, y, r * 0.2, r * 0.2), P['son_tuoi'])


# ─────────────────────────── ánh sáng ───────────────────────────
def den(cv, pen, x, y, r, col, k=1.0, mode='add'):
    """Vũng sáng (radial) — dùng cộng màu; trong game là Light2D/shader quầng gắn nguồn."""
    s = pen.s
    cx, cy = pen.pt(x, y)
    H, W = cv.h, cv.w
    R = r * s
    x0, x1 = int(max(0, cx - R)), int(min(W, cx + R))
    y0, y1 = int(max(0, cy - R)), int(min(H, cy + R))
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    d = np.sqrt((xx - cx) ** 2 + ((yy - cy) * 1.25) ** 2) / R
    f = np.clip(1 - d, 0, 1) ** 2.2 * k
    m = np.zeros((H, W), np.float32)
    m[y0:y1, x0:x1] = f
    cv.fill(m, col, 1.0, mode)


def vignette(cv, k=0.55, cx=0.5, cy=0.5):
    H, W = cv.h, cv.w
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.sqrt(((xx / W - cx) * 1.0) ** 2 + ((yy / H - cy) * 0.75) ** 2)
    v = smooth(0.25, 0.75, d) * k
    cv.c = cv.c * (1 - v[..., None])


def bloom(cv: Canvas, thr=0.72, k=0.35, r1=6, r2=22):
    """Bloom toàn cảnh (trong game: WorldEnvironment glow, mobile: 1 lượt mip-blur)."""
    c = cv.c
    lum = c.max(axis=-1)
    br = c * smooth(thr, 1.0, lum)[..., None]
    b1 = cv2.GaussianBlur(br, (0, 0), r1)
    b2 = cv2.GaussianBlur(br, (0, 0), r2)
    cv.c = c + (b1 * 0.6 + b2 * 0.4) * k


def grade(cv: Canvas, warm=0.06, cool=0.05, contrast=1.06):
    c = np.clip(cv.c, 0, 4)
    lum = (c[..., 0] * 0.3 + c[..., 1] * 0.59 + c[..., 2] * 0.11)[..., None]
    c = c + (np.array([1.0, 0.75, 0.45]) * warm) * smooth(0.4, 1.0, lum) - (np.array([0.6, 0.2, -0.3]) * cool) * smooth(0.35, 0.0, lum)
    c = (c - 0.5) * contrast + 0.5
    cv.c = np.clip(c, 0, None)




def ve_rong_bien(cv, pen, tx, x, y, seed=0, n=5, L=9.0, ang=-1.2):
    """Rong biển dạt bờ: dải lá then lục, mép kẻ chỉ vàng, uốn lượn."""
    s = pen.s
    rng = np.random.default_rng(seed)
    ms = []
    for i in range(n):
        a = ang + (rng.random() - 0.5) * 1.6
        pts = [(x, y)]
        px, py = x, y
        for k in range(4):
            a += (rng.random() - 0.5) * 0.9
            px, py = px + math.cos(a) * L / 4, py + math.sin(a) * L / 4
            pts.append((px, py))
        ms.append(pen.stroke(pts, [1.6, 1.4, 1.1, 0.7, 0.1], 6))
    m = np.maximum.reduce(ms)
    cv.shadow(m, 0.6 * s, 1.0 * s, 0.8 * s, 0.6)
    cv.fill(dilate(m, 0.35 * s), P['then'])
    lacquer(cv, m, hx('#0E1E10'), hx('#244A22'), hx('#4E7A36'), gloss=0.9)
    for mm in ms:
        e = np.clip(dilate(mm, 0.01) - mm, 0, 1)
    rim = np.clip(m - cv2.GaussianBlur(m, (0, 0), 0.6 * s) * 1.25, 0, 1)
    cv.fill(rim, tx.get('vang'), 0.8)


def ve_soi(cv, pen, tx, box, seed=0, n=14):
    """Sỏi đen bóng li ti (then, chấm bóng) — tạo nhịp chi tiết nhỏ trên cát."""
    s = pen.s
    rng = np.random.default_rng(seed)
    for i in range(n):
        x, y = box[0] + rng.random() * box[2], box[1] + rng.random() * box[3]
        rx = 0.7 + rng.random() * 1.0
        m = pen.ell(x, y, rx, rx * 0.75, rot=rng.random() * 180)
        cv.shadow(m, 0.3 * s, 0.6 * s, 0.4 * s, 0.6)
        lacquer(cv, m, P['then'], hx('#1E1A18'), hx('#4A403A'), gloss=1.0, r=rx * s)


def ve_loi_da(cv, pen, tx, path, width=24.0, cell=8.0, seed=0, phu=0.45, mask=None):
    """Lối đá cổ lát phiến (đi được): phiến đá phẳng màu đá phiến mài bóng, mép sáng chỉ vàng, khe cát;
    cát phủ lấp từng đoạn (phu = tỉ lệ bị vùi). Tạo đường dẫn mắt từ cửa xuống, phá mặt cát trống."""
    s = pen.s
    band = pen.stroke(path, width, 10)
    band = cv2.GaussianBlur(band, (0, 0), 1.5 * s)
    H, W = cv.h, cv.w
    idx, edge = voronoi(H, W, cell * s, seed + 51, 0.9)
    rng = np.random.default_rng(seed)
    tone = rng.random(idx.max() + 1).astype(np.float32)[idx]
    drift = fbm(H, W, 22 * s, 3, seed + 7)
    keep = smooth(phu - 0.06, phu + 0.06, drift) * smooth(0.35, 0.55, band) * (1 if mask is None else smooth(0.9, 1.0, cv2.GaussianBlur(mask, (0, 0), 2 * s)))
    stone = smooth(0.5 * s, 1.0 * s, edge) * keep
    cv.shadow(stone, 0, 0.5 * s, 0.6 * s, 0.6)
    col = ramp(0.3 + 0.5 * tone, [(0, hx('#1E2427')), (0.5, hx('#2E373B')), (1, hx('#46514F'))])
    col = col * (0.9 + 0.2 * tx.get('fbm_nho')[..., None])
    cv.fill(stone, col)
    gy, gx = np.gradient(cv2.GaussianBlur(stone, (0, 0), 0.6 * s))
    lit = np.clip(gx * 0.55 + gy * 0.8, 0, None) * 4 * s
    dk = np.clip(-(gx * 0.55 + gy * 0.8), 0, None) * 4 * s
    cv.fill(np.clip(lit, 0, 1) * keep, tx.get('vang'), 0.85)
    cv.fill(np.clip(dk, 0, 1) * keep, P['then'], 0.6)
    gl = smooth(0.7, 0.9, tx.get('fbm_vua')) * stone
    cv.fill(gl, P['bac2'], 0.18, 'add')
    cov = smooth(phu + 0.02, phu - 0.08, drift) * smooth(0.35, 0.6, band) * stone
    cv.fill(cov, P['cat2'], 0.5)


