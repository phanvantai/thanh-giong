#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Giao diện "sơn mài": HUD, khung, thẻ kỹ năng, biểu tượng hành, biểu tượng kỹ năng (quy tắc sinh lặp lại)."""
from __future__ import annotations

import math

import cv2
import numpy as np

from sm_core import (P, HANH, BAC, Canvas, Pen, catmull, ellipse_pts, star_pts, lacquer, tex_then, tex_vang, tex_trung,
                     rac_vang, mix, smooth, dilate, text, text_mask, hx, fbm, ramp)
from sm_nv import Ve, feather, rotpts, ve_rong_dau, ve_vo_so


def rrect(x0, y0, x1, y1, r, n=8):
    pts = []
    for (cx, cy, a0) in [(x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)]:
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def rang_cua(cv, pen, x0, x1, y, h, step, col, dao=True, op=1.0):
    pts = []
    n = int((x1 - x0) / step)
    polys = []
    for i in range(n):
        a = x0 + i * step
        polys.append([(a, y), (a + step / 2, y + (h if dao else -h)), (a + step, y)])
    m = cv.mask([pen.T(p) for p in polys])
    cv.fill(m, col, op)
    return m


class UI:
    def __init__(self, cv: Canvas, s=4):
        self.cv, self.s = cv, s
        self.pen = Pen(cv, 0, 0, s)  # đơn vị logic, gốc (0,0) màn hình
        self._g = None

    def gold(self):
        if self._g is None:
            self._g = tex_vang(self.cv.h, self.cv.w, sheet=5 * self.s, seed=21)
        return self._g

    # ── khung vàng viền then (luật khung: then–vàng–then, góc bo 2 đv) ──
    def khung(self, x0, y0, x1, y1, r=3, fill=None, gold_w=1.0, glow=None, op=1.0, tex=None):
        cv, p, s = self.cv, self.pen, self.s
        outer = p.poly(rrect(x0, y0, x1, y1, r))
        cv.shadow(outer, 0, 1.0 * s, 1.5 * s, 0.6)
        cv.fill(dilate(outer, 0.4 * s), P['then'], op)
        if glow is not None:
            cv.glow(outer, glow, 2.5 * s, 0.6)
        lacquer(cv, outer, P['vang0'], P['vang1'], P['vang3'], gloss=0.7, tex=self.gold(), tex_amt=0.6, spec_col=P['vang4'])
        inner = p.poly(rrect(x0 + gold_w, y0 + gold_w, x1 - gold_w, y1 - gold_w, max(0.5, r - gold_w)))
        cv.fill(dilate(inner, 0.3 * s), P['then'])
        if tex is not None:
            cv.fill(inner, tex)
        elif fill is not None:
            cv.fill(inner, fill)
        return inner

    def thanh(self, x, y, w, h, frac, c_dark, c_mid, c_light, glow=None, chu=None):
        cv, p, s = self.cv, self.pen, self.s
        inner = self.khung(x, y, x + w, y + h, r=h / 2, fill=P['then2'], gold_w=0.9)
        fx = x + 0.9 + (w - 1.8) * frac
        fm = p.poly(rrect(x + 0.9, y + 0.9, max(x + 0.9 + h - 1.8, fx), y + h - 0.9, (h - 1.8) / 2)) * inner
        if glow is not None:
            cv.glow(fm, glow, 1.6 * s, 0.9)
        lacquer(cv, fm, c_dark, c_mid, c_light, gloss=1.0, lx=-0.2, ly=-1.0)
        # vạch chia (mỗi 20%)
        for k in range(1, 5):
            xx = x + w * k / 5
            cv.fill(p.poly([(xx - 0.15, y + 1.1), (xx + 0.15, y + 1.1), (xx + 0.15, y + h - 1.1), (xx - 0.15, y + h - 1.1)]) * inner, P['then'], 0.5)
        if chu:
            text(cv, chu, (x + w - 2.4) * s, (y + h / 2) * s, (h - 2.2) * s, P['trung_am'], anchor='rm', outline=0.55 * s)

    def huy_chuong(self, cx, cy, r, inner_col=None):
        cv, p, s = self.cv, self.pen, self.s
        m = p.ell(cx, cy, r, r)
        cv.shadow(m, 0, 0.8 * s, 1.2 * s, 0.6)
        cv.fill(dilate(m, 0.4 * s), P['then'])
        lacquer(cv, m, P['vang0'], P['vang1'], P['vang3'], gloss=0.8, tex=self.gold(), tex_amt=0.6, spec_col=P['vang4'])
        # răng cưa quanh vành
        for k in range(16):
            a = k / 16 * 2 * math.pi
            tri = [(cx + (r - 0.3) * math.cos(a - 0.1), cy + (r - 0.3) * math.sin(a - 0.1)),
                   (cx + (r - 1.4) * math.cos(a), cy + (r - 1.4) * math.sin(a)),
                   (cx + (r - 0.3) * math.cos(a + 0.1), cy + (r - 0.3) * math.sin(a + 0.1))]
            cv.fill(p.poly(tri), P['then'], 0.6)
        im = p.ell(cx, cy, r - 1.6, r - 1.6)
        cv.fill(dilate(im, 0.3 * s), P['then'])
        if inner_col is not None:
            lacquer(cv, im, inner_col[0], inner_col[1], inner_col[2], gloss=1.0)
        return im

    def hud(self, top=18, hp=(72, 120), lk=1.0, phong=(7, 20), so=128, lk_day=True):
        cv, p, s = self.cv, self.pen, self.s
        W = cv.w / s
        y1 = top + 40
        # nền dải
        band = p.poly([(0, 0), (W, 0), (W, y1), (0, y1)])
        tt = tex_then(cv.h, cv.w, seed=31, amt=0.5)
        cv.fill(band, tt)
        cv.fill(band * rac_vang(cv.h, cv.w, 0.0012, seed=5) * (np.mgrid[0:cv.h, 0:cv.w][0] < y1 * s), P['vang3'], 0.6)
        # viền dưới: chỉ vàng + răng cưa
        g = p.poly([(0, y1 - 1.3), (W, y1 - 1.3), (W, y1), (0, y1)])
        cv.fill(g, self.gold())
        rang_cua(cv, p, 0, W, y1, 2.2, 4.4, self.gold())
        cv.fill(p.poly([(0, y1 - 2.0), (W, y1 - 2.0), (W, y1 - 1.6), (0, y1 - 1.6)]), self.gold(), 0.7)
        # thanh trạng thái máy (vùng an toàn) — giờ, pin; lỗ camera
        text(cv, '9:41', 14 * s, 9 * s, 4.2 * s, P['trung'], anchor='lm')
        cam = p.ell(W / 2, 8.5, 3.6, 3.6)
        cv.fill(cam, hx('#000000'))
        cv.fill(np.clip(p.ell(W / 2, 8.5, 3.6, 3.6) - p.ell(W / 2, 8.5, 3.1, 3.1), 0, 1), hx('#1A1A22'))
        bx = W - 26
        cv.fill(p.poly(rrect(bx, 6.6, bx + 9, 10.6, 1.0)), P['trung'], 0.9)
        cv.fill(p.poly(rrect(bx + 9.3, 7.8, bx + 10, 9.4, 0.3)), P['trung'], 0.9)
        for k in range(3):
            cv.fill(p.poly([(bx - 9 + k * 2.2, 10.6), (bx - 7.8 + k * 2.2, 10.6), (bx - 7.8 + k * 2.2, 10.6 - 1.4 - k * 1.2),
                            (bx - 9 + k * 2.2, 10.6 - 1.4 - k * 1.2)]), P['trung'], 0.9)
        # ── trái: máu + Long Khí ──
        y = top + 5
        im = self.huy_chuong(13, y + 9.5, 9.0, (P['son_tham'], P['son'], P['son_tuoi']))
        # biểu tượng: giọt máu/ngọn lửa tim
        drop = p.blob([(13, y + 4.0), (16.8, y + 9.6), (15.9, y + 13.4), (13, y + 14.8), (10.1, y + 13.4), (9.2, y + 9.6)], n=6)
        cv.fill(dilate(drop, 0.3 * s), P['then'])
        lacquer(cv, drop, P['son'], P['son_tuoi'], P['son_sang'], gloss=1.0)
        self.thanh(24, y + 1.0, 84, 9.5, hp[0] / hp[1], P['son_tham'], P['son'], P['son_sang'], chu=f'{hp[0]}/{hp[1]}')
        # Long Khí
        yl = y + 13.0
        self.thanh(24, yl, 84, 6.5, lk, P['ngoc1'], P['ngoc3'], P['ngoc4'], glow=P['ngoc3'] if lk_day else None)
        if lk_day and lk >= 1.0:
            # nhấp sáng + đầu rồng nhỏ "×2" (gợi ý chạm đúp)
            fm = p.poly(rrect(24, yl, 108, yl + 6.5, 3.2))
            cv.glow(fm, P['ngoc3'], 3.0 * s, 0.6)
            for k in range(7):
                xx = 28 + k * 11
                cv.fill(p.ell(xx, yl + 2.2, 1.6, 0.5), P['trang'], 0.55, 'add')
            rd = ve_rong_dau(s * 0.40)
            cv.blit(rd, (101.5) * s - rd.w * 0.42, (yl + 3.0) * s - rd.h / 2)
            text(cv, '×2', 92 * s, (yl + 3.3) * s, 5.6 * s, P['trang'], anchor='rm', outline=0.6 * s, glow=1.2 * s, gcol=P['ngoc3'])
        # ── giữa: phòng ── (biểu tượng chương + chữ căn trái sau biểu tượng; thước 20 phòng bên dưới)
        cx = W / 2 + 11
        x0 = cx - 22
        wx = x0 - 4.0
        wv = p.ell(wx, y + 5.5, 4.2, 4.2)
        cv.fill(dilate(wv, 0.3 * s), P['then'])
        lacquer(cv, wv, P['bien1'], P['bien3'], P['ngoc3'], gloss=1.0)
        for k in range(2):
            m = p.stroke([(wx - 3.1 + j * 1.55, y + 4.2 + k * 1.8 + (0 if j % 2 == 0 else -1.0)) for j in range(5)], 0.5, 4) * wv
            cv.fill(m, P['trung'])
        text(cv, f'Phòng {phong[0]}/{phong[1]}', (wx + 6.0) * s, (y + 5.5) * s, 9.0 * s, P['trung_am'], anchor='lm', outline=0.6 * s)
        for i in range(phong[1]):
            xx = x0 + i * (44 / (phong[1] - 1))
            big = (i + 1) in (10, 20)
            r = 1.5 if big else 0.95
            d = p.poly([(xx, y + 12.4 - r), (xx + r, y + 12.4), (xx, y + 12.4 + r), (xx - r, y + 12.4)])
            cv.fill(dilate(d, 0.25 * s), P['then'])
            if i + 1 < phong[0]:
                cv.fill(d, self.gold())
            elif i + 1 == phong[0]:
                cv.glow(d, P['vang3'], 1.2 * s, 1.0)
                cv.fill(d, P['vang4'])
            else:
                cv.fill(d, P['son'] if big else P['canh_gian'])
        # ── phải: vỏ sò + tạm dừng ──
        vs = ve_vo_so(s * 1.15)
        cv.blit(vs, (W - 66) * s - vs.w / 2, (y + 8.5) * s - vs.h / 2)
        text(cv, f'{so}', (W - 59) * s, (y + 8.6) * s, 8.5 * s, P['vang3'], anchor='lm', outline=0.6 * s, tex=self.gold())
        bxc = W - 16
        im = self.huy_chuong(bxc, y + 9.5, 9.0, (P['then'], P['then2'], P['canh_gian']))
        for k in (-1, 0, 1):
            m = p.poly(rrect(bxc - 3.8, y + 9.5 + k * 2.6 - 0.65, bxc + 3.8, y + 9.5 + k * 2.6 + 0.65, 0.6))
            cv.fill(m, P['vang3'])
        return y1
