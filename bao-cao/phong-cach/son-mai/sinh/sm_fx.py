#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hiệu ứng: báo trước, đạn, vệt lao, nổ kỹ năng (mặt trống phát sáng), chim Lạc lửa, số sát thương, vòng chân.

Luật sáng (HUONG.md §5): chỉ 3 thứ được PHÁT SÁNG mạnh — đạn địch (hồng/xanh chanh), kỹ năng & Long Khí (vàng/ngọc),
báo trước (son sáng). Nền và đạo cụ chỉ có bóng sơn, không tự phát sáng (trừ lửa, nước lân tinh mờ).
"""
from __future__ import annotations

import math

import cv2
import numpy as np

from sm_core import P, Canvas, Pen, catmull, ellipse_pts, star_pts, lacquer, mix, smooth, dilate, text, hx
from sm_nv import Ve, feather, rotpts


def bong_chan(cv, pen, x, y, rx, ry=None, op=0.6):
    ry = rx * 0.38 if ry is None else ry
    m = pen.ell(x, y, rx, ry)
    cv.fill(cv2.GaussianBlur(m, (0, 0), 0.8 * pen.s), P['then'], op)


def vong_nguoi_choi(cv, pen, x, y, r=9.0):
    """Vòng chân Long Quân: vành ngọc mảnh + 4 vạch vàng — luôn biết mình ở đâu."""
    s = pen.s
    ring = np.clip(pen.ell(x, y, r, r * 0.42) - pen.ell(x, y, r - 0.7, r * 0.42 - 0.5), 0, 1)
    cv.glow(ring, P['ngoc3'], 1.4 * s, 0.9)
    cv.fill(ring, P['ngoc4'], 0.9)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        px, py = x + math.cos(a) * r, y + math.sin(a) * r * 0.42
        cv.fill(pen.ell(px, py, 1.0, 0.5), P['vang3'])


def vach_bao(cv, pen, p0, p1, w=6.0, op=1.0, chevron=True):
    """Vạch báo trước (húc/lao): dải son sáng alpha nhấp 35→60%, mép đặc, mũi tên chạy dọc."""
    s = pen.s
    x0, y0 = p0; x1, y1 = p1
    L = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / L, (y1 - y0) / L
    nx, ny = -uy, ux
    band = [(x0 + nx * w / 2, y0 + ny * w / 2), (x1 + nx * w / 2, y1 + ny * w / 2), (x1 + ux * w * 0.6, y1 + uy * w * 0.6),
            (x1 - nx * w / 2, y1 - ny * w / 2), (x0 - nx * w / 2, y0 - ny * w / 2)]
    m = pen.poly(band)
    cv.fill(m, P['bao'], 0.30 * op)
    edge = np.clip(m - pen.poly([(x0 + nx * (w / 2 - 0.7) + ux * 0.7, y0 + ny * (w / 2 - 0.7) + uy * 0.7),
                                 (x1 + nx * (w / 2 - 0.7), y1 + ny * (w / 2 - 0.7)),
                                 (x1 + ux * (w * 0.6 - 1.1), y1 + uy * (w * 0.6 - 1.1)),
                                 (x1 - nx * (w / 2 - 0.7), y1 - ny * (w / 2 - 0.7)),
                                 (x0 - nx * (w / 2 - 0.7) + ux * 0.7, y0 - ny * (w / 2 - 0.7) + uy * 0.7)]), 0, 1)
    cv.glow(edge, P['bao'], 1.0 * s, 0.7 * op)
    cv.fill(edge, P['son_sang'], 0.95 * op)
    if chevron:
        n = int(L / (w * 1.3))
        for i in range(1, n):
            t = i / n
            cx, cy = x0 + ux * L * t, y0 + uy * L * t
            ch = [(cx - ux * 1.2 + nx * w * 0.32, cy - uy * 1.2 + ny * w * 0.32), (cx + ux * 0.8, cy + uy * 0.8),
                  (cx - ux * 1.2 - nx * w * 0.32, cy - uy * 1.2 - ny * w * 0.32)]
            mm = pen.line(ch, 0.7)
            cv.fill(mm, P['son_sang'], (0.35 + 0.5 * t) * op)


def vach_ngam(cv, pen, p0, p1, op=0.5):
    """Vạch mờ hướng bắn (Tôm Binh ngắm 0,5 s)."""
    s = pen.s
    x0, y0 = p0; x1, y1 = p1
    L = math.hypot(x1 - x0, y1 - y0)
    n = int(L / 5)
    for i in range(n):
        t0, t1 = i / n, (i + 0.55) / n
        m = pen.line([(x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0), (x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1)], 0.7)
        cv.fill(m, P['son_sang'], op * (1 - 0.6 * t0))


def vong_bao(cv, pen, x, y, r, op=1.0):
    s = pen.s
    m = pen.ell(x, y, r, r * 0.9)
    cv.fill(m, P['bao'], 0.28 * op)
    ring = np.clip(m - pen.ell(x, y, r - 0.8, r * 0.9 - 0.8), 0, 1)
    cv.glow(ring, P['bao'], 1.0 * s, 0.8)
    cv.fill(ring, P['son_sang'], op)


def dat_sprite(cv, pen, spr, x, y, scale=1.0, rot=0.0, flip=False, mode='normal', op=1.0):
    """Đặt sprite tại toạ độ logic (theo anchor của sprite)."""
    ax, ay = getattr(spr, 'anchor', (spr.w / 2, spr.h / 2))
    if scale != 1.0 or rot != 0.0 or flip:
        t = spr.transformed(scale, rot, flip)
        # anchor sau biến đổi: tính lại theo tâm
        dx, dy = (ax - spr.w / 2) * (-1 if flip else 1), ay - spr.h / 2
        a = math.radians(-rot)
        rx, ry = (dx * math.cos(a) - dy * math.sin(a)) * scale, (dx * math.sin(a) + dy * math.cos(a)) * scale
        px, py = pen.pt(x, y)
        cv.blit(t, px - t.w / 2 - rx, py - t.h / 2 - ry, op, mode)
    else:
        px, py = pen.pt(x, y)
        cv.blit(spr, px - ax, py - ay, op, mode)


def vet_lao(cv, pen, x, y, ang_deg, L=26, s_spr=None):
    """Vệt sáng sau lao (vàng ấm, đuôi thuôn) — đạn người chơi."""
    s = pen.s
    a = math.radians(ang_deg)
    ux, uy = math.cos(a), math.sin(a)
    tail = [(x - ux * L, y - uy * L), (x - ux * L * 0.5, y - uy * L * 0.5), (x, y)]
    m = pen.stroke(tail, [0.2, 1.4, 2.2], 6)
    cv.glow(m, P['vang3'], 2.0 * s, 0.6)
    cv.fill(m, P['vang3'], 0.45, 'add')
    core = pen.stroke(tail, [0.05, 0.5, 0.9], 6)
    cv.fill(core, P['vang4'], 0.8, 'add')


def no_mat_trong(cv, pen, x, y, R=26.0, k=1.0, seed=0, lop='ca'):
    """Nổ kỹ năng = MẶT TRỐNG ĐỒNG phát sáng: sao 14 cánh + vòng tiếp tuyến + sóng xung kích + mảnh vỏ trứng văng."""
    s = pen.s
    rng = np.random.default_rng(seed)
    # quầng nóng (lớp dưới mục tiêu)
    if lop in ('duoi', 'ca'):
        cv.glow(pen.ell(x, y, R * 0.5, R * 0.45), P['son_tuoi'], R * 0.6 * s, 0.9 * k)
        cv.fill(pen.ell(x, y, R * 0.55, R * 0.5), P['son_sang'], 0.55 * k, 'add')
    if lop == 'duoi':
        return
    # sóng xung kích
    ring = np.clip(pen.ell(x, y, R, R * 0.9) - pen.ell(x, y, R - 1.6, R * 0.9 - 1.5), 0, 1)
    cv.glow(ring, P['vang3'], 2.2 * s, 1.0 * k)
    cv.fill(ring, P['vang4'], 0.9 * k, 'add')
    ring2 = np.clip(pen.ell(x, y, R * 0.78, R * 0.7) - pen.ell(x, y, R * 0.78 - 0.6, R * 0.7 - 0.6), 0, 1)
    cv.fill(ring2, P['vang3'], 0.8 * k, 'add')
    # vòng tiếp tuyến (14 vòng nhỏ)
    for i in range(14):
        a = i / 14 * 2 * math.pi + 0.1
        px, py = x + math.cos(a) * R * 0.62, y + math.sin(a) * R * 0.56
        c = np.clip(pen.ell(px, py, 2.1, 1.9) - pen.ell(px, py, 1.4, 1.25), 0, 1)
        cv.fill(c, P['vang4'], 0.9 * k, 'add')
        cv.fill(pen.ell(px, py, 0.55, 0.5), P['trang'], 0.9 * k, 'add')
    # sao 14 cánh
    st = cv.mask([pen.T(star_pts(x, y, R * 0.13, R * 0.42, 14))])
    cv.glow(st, P['vang3'], 1.5 * s, 0.8 * k)
    cv.fill(st, P['vang4'], 0.75 * k, 'add')
    cv.fill(pen.ell(x, y, R * 0.12, R * 0.11), P['trang'], 0.8, 'add')
    # tia lửa
    for i in range(18):
        a = rng.random() * 2 * math.pi
        r0 = R * (0.55 + 0.4 * rng.random())
        L = R * (0.12 + 0.25 * rng.random())
        p0 = (x + math.cos(a) * r0, y + math.sin(a) * r0 * 0.9)
        p1 = (x + math.cos(a) * (r0 + L), y + math.sin(a) * (r0 + L) * 0.9)
        m = pen.stroke([p0, p1], [0.9, 0.1], 0)
        cv.fill(m, P['vang4'], 0.9 * k, 'add')
    # mảnh vỏ trứng văng (sơn mài vỡ)
    for i in range(10):
        a = rng.random() * 2 * math.pi
        r0 = R * (0.75 + 0.45 * rng.random())
        px, py = x + math.cos(a) * r0, y + math.sin(a) * r0 * 0.9
        rr = 0.9 + rng.random() * 1.0
        pts = [(px + rr * math.cos(a + j * 2.1 + rng.random()), py + rr * math.sin(a + j * 2.1 + rng.random())) for j in range(3)]
        m = pen.poly(pts)
        cv.fill(dilate(m, 0.25 * s), P['then'])
        cv.fill(m, P['trung'])


def ve_chim_lac_lua(s=4, seed=0):
    """Chim Lạc lửa (kỹ năng Hỏa): chim Lạc mỏ dài, mào, đuôi dài kiểu trống đồng — thân vàng lửa, cánh son, quầng."""
    v = Ve(44, 34, s, 22, 17, seed)
    p, cv = v.p, v.cv
    # đuôi dài 3 lông
    for a, L in ((172, 15), (180, 18), (188, 15)):
        f = rotpts(feather(L, 3.0, 8), math.radians(a), -3, 0)
        v.part(p.poly(f), P['son_tham'], P['son_tuoi'], P['vang3'], w=0.3)
    # cánh xoè
    for sy in (-1, 1):
        wing = p.blob([(-2, sy * 1.0), (2, sy * 3), (1, sy * 9), (-3, sy * 14), (-5, sy * 12), (-6, sy * 6), (-5, sy * 2)], n=6)
        v.part(wing, P['son_tham'], P['son'], P['son_tuoi'], w=0.3)
        for k in range(3):
            m = p.stroke([(-1 - k * 1.5, sy * 3.5), (-3 - k * 1.2, sy * (12 - k * 2))], 0.35, 0) * wing
            cv.fill(m, v.gold())
    body = p.blob([(-6, 0), (-2, -2.8), (4, -2.4), (7, -1.2), (7, 1.2), (4, 2.4), (-2, 2.8)], n=8)
    v.gold_part(body, w=0.35)
    # mào
    for k in range(3):
        f = rotpts(feather(4.5 - k * 0.6, 1.4, 6), math.radians(200 + k * 25), 6, -0.8)
        v.part(p.poly(f), P['son_tham'], P['son_tuoi'], P['son_sang'], w=0.25)
    # mỏ dài
    v.gold_part(p.poly([(7, -0.9), (19, 0.2), (7, 1.0)]), w=0.3)
    v.eye(5.2, -0.3, 0.8, look=(0.3, 0), white=P['trang'])
    cv = v.done(0.8)
    # quầng lửa
    a = cv.a.copy()
    k = int(3 * s) | 1
    g = cv2.GaussianBlur(a, (k * 3, k * 3), 2.5 * s)
    out = Canvas(cv.w, cv.h)
    out.c = P['son_sang'][None, None, :] * g[..., None] * 1.1
    out.a = np.zeros_like(a)
    out.blit(cv, 0, 0)
    out.anchor = cv.anchor
    return out


def ran_nuoc(cv, pen, cx, cy, r, a0, n=7, s=None):
    """Rắn Nước (hộ vệ Thủy): chuỗi đốt ngọc phát sáng bơi vòng quanh người."""
    s = pen.s
    for i in range(n, -1, -1):
        a = a0 - i * 0.28
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r * 0.55
        rr = 2.6 - i * 0.22
        m = pen.ell(x, y, rr, rr * 0.9)
        cv.glow(m, P['ngoc3'], 1.2 * s, 0.5)
        cv.fill(dilate(m, 0.3 * s), P['then'])
        lacquer(cv, m, P['ngoc1'], P['ngoc3'], P['ngoc4'], gloss=1.0)
        if i == 0:
            cv.fill(pen.ell(x + math.cos(a + 1.57) * 0.8, y + math.sin(a + 1.57) * 0.6, 0.55, 0.55), P['then'])


def so_sat_thuong(cv, pen, x, y, s_txt, loai='thuong', size=10):
    """Số sát thương: chữ đậm, viền then dày, thường=trắng ngà, chí mạng=vàng lá to hơn + '!', né=ngọc."""
    s = pen.s
    px, py = pen.pt(x, y)
    if loai == 'chi_mang':
        from sm_core import tex_vang
        g = tex_vang(cv.h, cv.w, sheet=3 * s, seed=11)
        text(cv, s_txt, px, py, size * s, P['vang3'], anchor='mm', outline=1.0 * s, shadow=0.8 * s, glow=2.2 * s, gcol=P['son_tuoi'], tex=g)
    elif loai == 'ne':
        text(cv, s_txt, px, py, size * s, P['ngoc4'], anchor='mm', outline=0.8 * s, shadow=0.6 * s, glow=1.5 * s, gcol=P['ngoc3'])
    else:
        text(cv, s_txt, px, py, size * s, P['trung_am'], anchor='mm', outline=0.8 * s, shadow=0.6 * s)
