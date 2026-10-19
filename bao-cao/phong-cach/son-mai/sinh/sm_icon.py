#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Biểu tượng kỹ năng — QUY TẮC SINH LẶP LẠI (30 kỹ năng + 5 Song Kỹ + 5 hành).

bieu_tuong(id, s) = HUY CHƯƠNG (vành theo bậc: đồng/ngọc/vàng, răng cưa Đông Sơn) + ĐĨA SƠN màu hành (mài loang, rắc vàng)
                    + HÌNH VẼ (glyph) 20×20 đv ở giữa: vàng lá (chính) + vỏ trứng/bạc (phụ) + nét then, bóng đổ, quầng.
Song Kỹ: đĩa chia chéo hai màu hành, vành vàng. Glyph là hàm nhỏ ghép từ ~15 nét cơ bản (giáo, sóng, lá, lửa, núi...).
"""
from __future__ import annotations

import math

import numpy as np

from sm_core import P, HANH, BAC, Canvas, Pen, catmull, ellipse_pts, star_pts, lacquer, mix, smooth, dilate, hx, fbm, rac_vang
from sm_nv import Ve, feather, rotpts


# ───────── nét cơ bản (đơn vị: icon 32 đv, tâm (0,0)) ─────────
def g_giao(v, x, y, ang=-90, L=18, w=1.2):
    a = math.radians(ang)
    ux, uy = math.cos(a), math.sin(a)
    tail = (x - ux * L / 2, y - uy * L / 2)
    head = (x + ux * L / 2, y + uy * L / 2)
    m = v.p.stroke([tail, head], w, 0)
    v.part(m, P['canh_gian'], P['nau'], P['vang1'], w=0.4, gloss=0.4)
    nx, ny = -uy, ux
    bl = v.p.poly([(head[0] + ux * 4.5, head[1] + uy * 4.5), (head[0] + nx * 2.2, head[1] + ny * 2.2), (head[0] - ux * 0.8, head[1] - uy * 0.8),
                   (head[0] - nx * 2.2, head[1] - ny * 2.2)])
    v.gold_part(bl, w=0.4)


def g_song(v, y, x0=-10, x1=10, amp=1.8, w=1.6, col='trung', n=2.5):
    pts = [(x0 + (x1 - x0) * t / 20, y + amp * math.sin(t / 20 * n * 2 * math.pi)) for t in range(21)]
    m = v.p.stroke(pts, w, 0)
    if col == 'vang':
        v.gold_part(m, w=0.4)
    else:
        v.egg_part(m, w=0.4, cell=1.2)


def g_la(v, x, y, ang=-90, L=14, w=7):
    f = rotpts(feather(L, w, 10), math.radians(ang), x, y)
    m = v.p.poly(f)
    v.gold_part(m, w=0.4)
    a = math.radians(ang)
    v.dark_line([(x + math.cos(a) * 1, y + math.sin(a) * 1), (x + math.cos(a) * L * 0.9, y + math.sin(a) * L * 0.9)], 0.45, 0)


def g_lua(v, x, y, r=7, col_out=None):
    p = v.p
    pts = [(x - r * 0.9, y + r * 0.6), (x - r * 0.8, y - r * 0.3), (x - r * 0.35, y - r * 0.9), (x - r * 0.2, y - r * 0.2), (x + r * 0.1, y - r * 1.6),
           (x + r * 0.55, y - r * 0.5), (x + r * 0.9, y - r * 0.8), (x + r * 0.95, y + r * 0.4), (x, y + r * 1.0)]
    m = p.blob(pts, n=6)
    v.part(m, P['son'], P['son_tuoi'], P['son_sang'], w=0.45)
    inner = p.blob([(x - r * 0.45, y + r * 0.6), (x - r * 0.3, y - r * 0.1), (x + r * 0.1, y - r * 0.9), (x + r * 0.5, y + r * 0.1), (x, y + r * 0.75)], n=6)
    v.gold_part(inner, w=0)


def g_nui(v, x, y, w=20, h=13):
    p = v.p
    m = p.poly([(x - w / 2, y + h / 2), (x - w * 0.18, y - h / 2), (x + w * 0.02, y - h * 0.1), (x + w * 0.2, y - h * 0.35), (x + w / 2, y + h / 2)])
    v.gold_part(m, w=0.45)
    snow = p.poly([(x - w * 0.18, y - h / 2), (x - w * 0.3, y - h * 0.12), (x - w * 0.1, y - h * 0.22), (x - w * 0.02, y - h * 0.12)])
    v.egg_part(snow * m, w=0, cell=1.0)


def g_khien(v, x, y, r=9):
    p = v.p
    m = p.blob([(x, y - r), (x + r * 0.9, y - r * 0.6), (x + r * 0.8, y + r * 0.3), (x, y + r), (x - r * 0.8, y + r * 0.3), (x - r * 0.9, y - r * 0.6)], n=6)
    v.gold_part(m, w=0.45)
    inner = p.ell(x, y - 0.5, r * 0.45, r * 0.45)
    v.egg_part(inner, w=0.35, cell=1.0)
    v.cv.fill(v.p.ell(x, y - 0.5, r * 0.15, r * 0.15), P['then'])


def g_sao(v, x, y, r1=3, r2=9, n=8):
    m = v.cv.mask([v.p.T(star_pts(x, y, r1, r2, n))])
    v.gold_part(m, w=0.4)


def g_giot(v, x, y, r=6, kind='egg'):
    m = v.p.blob([(x, y - r * 1.5), (x + r * 0.8, y - r * 0.1), (x + r * 0.7, y + r * 0.6), (x, y + r), (x - r * 0.7, y + r * 0.6), (x - r * 0.8, y - r * 0.1)], n=6)
    if kind == 'son':
        v.part(m, P['son'], P['son_tuoi'], P['son_sang'], w=0.45)
    elif kind == 'ngoc':
        v.part(m, P['ngoc1'], P['ngoc3'], P['ngoc4'], w=0.45)
    else:
        v.egg_part(m, w=0.45, cell=1.2)


def g_xoay(v, x, y, r=9, turns=2.2, w=1.6):
    pts = []
    for i in range(50):
        t = i / 49
        a = t * turns * 2 * math.pi
        rr = r * (1 - t * 0.85)
        pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
    m = v.p.stroke(pts, [w, w * 0.4], 0)
    v.part(m, P['ngoc1'], P['ngoc3'], P['ngoc4'], w=0.4)


def g_ran(v, x, y, r=8):
    for i in range(9, -1, -1):
        a = math.radians(200 - i * 26)
        px, py = x + math.cos(a) * r, y + math.sin(a) * r
        rr = 2.6 - i * 0.16
        v.part(v.p.ell(px, py, rr, rr), P['ngoc1'], P['ngoc3'], P['ngoc4'], w=0.35)
    a = math.radians(200)
    v.cv.fill(v.p.ell(x + math.cos(a) * r + 0.6, y + math.sin(a) * r - 0.8, 0.6, 0.6), P['then'])


def g_chim(v, x, y, sc=1.0):
    p = v.p
    for sy in (-1, 1):
        wing = p.blob([(x - 2 * sc, y), (x + 1 * sc, y + sy * 2 * sc), (x - 1 * sc, y + sy * 8 * sc), (x - 5 * sc, y + sy * 9 * sc), (x - 5 * sc, y + sy * 3 * sc)], n=6)
        v.part(wing, P['son_tham'], P['son'], P['son_tuoi'], w=0.4)
    for a in (172, 188):
        f = rotpts(feather(9 * sc, 2.2 * sc, 6), math.radians(a), x - 3 * sc, y)
        v.part(p.poly(f), P['son_tham'], P['son_tuoi'], P['vang3'], w=0.35)
    body = p.blob([(x - 5 * sc, y), (x - 1 * sc, y - 2 * sc), (x + 4 * sc, y - 1.2 * sc), (x + 4 * sc, y + 1.2 * sc), (x - 1 * sc, y + 2 * sc)], n=6)
    v.gold_part(body, w=0.4)
    v.gold_part(p.poly([(x + 3.5 * sc, y - 0.7 * sc), (x + 11 * sc, y + 0.2 * sc), (x + 3.5 * sc, y + 0.8 * sc)]), w=0.35)
    v.cv.fill(p.ell(x + 2.4 * sc, y - 0.3 * sc, 0.6 * sc, 0.6 * sc), P['then'])


def g_khoi(v, x, y, r=6, nung=True):
    p = v.p
    top = p.poly([(x - r, y - r * 0.3), (x, y - r * 0.8), (x + r, y - r * 0.3), (x, y + r * 0.2)])
    left = p.poly([(x - r, y - r * 0.3), (x, y + r * 0.2), (x, y + r), (x - r, y + r * 0.5)])
    right = p.poly([(x + r, y - r * 0.3), (x, y + r * 0.2), (x, y + r), (x + r, y + r * 0.5)])
    allm = np.maximum.reduce([top, left, right])
    v.line_under(allm, 0.45)
    if nung:
        v.cv.glow(allm, P['son_sang'], 1.6 * v.s, 0.9)
        lacquer(v.cv, top, P['son_tuoi'], P['son_sang'], P['vang4'], gloss=0.4)
        lacquer(v.cv, left, P['son_tham'], P['son'], P['son_tuoi'], gloss=0.4)
        lacquer(v.cv, right, P['son_tham'], P['son_tham'], P['son'], gloss=0.4)
    else:
        lacquer(v.cv, top, P['bac1'], P['bac2'], P['bac3'], gloss=0.6)
        lacquer(v.cv, left, P['bac0'], P['bac1'], P['bac2'], gloss=0.6)
        lacquer(v.cv, right, P['then'], P['bac0'], P['bac1'], gloss=0.6)


def g_vong(v, x, y, r, w=1.2, kind='vang', op=1.0):
    m = np.clip(v.p.ell(x, y, r, r) - v.p.ell(x, y, r - w, r - w), 0, 1)
    if kind == 'vang':
        v.gold_part(m, w=0.35)
    elif kind == 'ngoc':
        v.part(m, P['ngoc1'], P['ngoc3'], P['ngoc4'], w=0.35)
    else:
        v.egg_part(m, w=0.35, cell=1.0)


def g_re(v, x, y):
    for a, L in ((-120, 10), (-90, 11), (-60, 10), (-150, 7), (-30, 7)):
        ar = math.radians(a)
        pts = [(x, y + 6), (x + math.cos(ar) * L * 0.5 + 1.5, y + 6 + math.sin(ar) * L * 0.5), (x + math.cos(ar) * L, y + 6 + math.sin(ar) * L)]
        m = v.p.stroke(pts, [2.2, 1.4, 0.3], 6)
        v.part(m, hx('#3A2414'), hx('#6B4A2E'), hx('#A0784A'), w=0.4, gloss=0.5)


def g_mai_rua(v, x, y, r=8):
    m = v.p.ell(x, y, r, r * 0.85)
    v.gold_part(m, w=0.45)
    for k in range(6):
        a = k / 6 * 2 * math.pi
        hexp = [(x + math.cos(a + j * math.pi / 3) * r * 0.32 + math.cos(a) * r * 0.55, y + math.sin(a + j * math.pi / 3) * r * 0.28 + math.sin(a) * r * 0.5) for j in range(6)]
        v.cv.fill(v.p.poly(hexp) * m, P['then'], 0.5)
    hexc = [(x + math.cos(j * math.pi / 3) * r * 0.35, y + math.sin(j * math.pi / 3) * r * 0.3) for j in range(6)]
    v.egg_part(v.p.poly(hexc), w=0.35, cell=1.0)


def g_dao(v, x, y, ang=-45, L=20):
    a = math.radians(ang)
    ux, uy = math.cos(a), math.sin(a)
    nx, ny = -uy, ux
    tip = (x + ux * L / 2, y + uy * L / 2)
    base = (x - ux * L * 0.15, y - uy * L * 0.15)
    blade = v.p.poly([tip, (base[0] + nx * 2.2, base[1] + ny * 2.2), (base[0] - nx * 1.4, base[1] - ny * 1.4)])
    v.silver_part(blade, w=0.45)
    guard = v.p.stroke([(base[0] + nx * 3.5, base[1] + ny * 3.5), (base[0] - nx * 3.5, base[1] - ny * 3.5)], 1.4, 0)
    v.gold_part(guard, w=0.35)
    hilt = v.p.stroke([base, (x - ux * L / 2, y - uy * L / 2)], 1.6, 0)
    v.part(hilt, P['son_tham'], P['son'], P['son_tuoi'], w=0.35)


def g_tim(v, x, y, r=7):
    m = v.p.blob([(x, y + r), (x - r, y - r * 0.1), (x - r * 0.9, y - r * 0.8), (x - r * 0.4, y - r), (x, y - r * 0.6), (x + r * 0.4, y - r),
                  (x + r * 0.9, y - r * 0.8), (x + r, y - r * 0.1)], n=6)
    v.part(m, P['son'], P['son_tuoi'], P['son_sang'], w=0.45)


def g_mam(v, x, y):
    v.part(v.p.stroke([(x, y + 7), (x, y - 1)], 1.4, 0), hx('#24401E'), hx('#4E7A36'), hx('#8CB850'), w=0.35)
    g_la(v, x, y - 1, -140, 9, 5)
    g_la(v, x, y - 1, -40, 9, 5)


def g_chan(v, x, y, ang=-90):
    a = math.radians(ang)
    m = v.p.blob(rotpts([(-4, -2.2), (2, -2.6), (5, -1.6), (5.6, 0), (5, 1.6), (2, 2.6), (-4, 2.2)], a), n=6)
    m = v.cv.mask([v.p.T([(x + q[0], y + q[1]) for q in catmull(rotpts([(-4, -2.2), (2, -2.6), (5, -1.6), (5.6, 0), (5, 1.6), (2, 2.6), (-4, 2.2)], a), 6)])])
    v.gold_part(m, w=0.4)


# ───────── bảng 30 + 5 ─────────
def _da_tia(v):
    for dx in (-5, 0, 5):
        g_giao(v, dx, 1 if dx else -1, -90, 15, 1.0)


def _ban_cheo(v):
    for ang in (-130, -90, -50):
        g_giao(v, 0, 2, ang, 15, 1.0)


def _ban_nguoc(v):
    g_giao(v, 0, -4, -90, 13, 1.0)
    g_giao(v, 0, 5, 90, 11, 1.0)


def _xuyen_giap(v):
    g_khien(v, 2, 1, 7)
    g_giao(v, -1, 0, -45, 24, 1.0)


def _lien_xa(v):
    # hai loạt nối nhau: giáo trước đặc, giáo sau là "bóng" ngọc mờ — đọc là "bắn thêm một loạt"
    g_giao(v, -4, 3, -90, 14, 1.0)
    g_giao(v, 4, -2, -90, 14, 1.0)
    for x, y in ((-4, 12), (4, 7)):
        v.egg_part(v.p.stroke([(x, y), (x, y + 3.5)], 0.9, 0), w=0.3)


def _song_cham(v):
    for y in (-5, 0, 5):
        g_song(v, y, -10, 10, 1.6, 1.4, 'trung')
    v.cv.fill(v.p.ell(0, 0, 3, 3), P['then'], 0.0)


def _thuy_don(v):
    g_giot(v, -3, 1, 6, 'ngoc')
    m = v.p.stroke(catmull([(1, -9), (8, -4), (8, 4), (2, 9)], 6, closed=False), [0.4, 1.4, 1.4, 0.4], 0)
    v.egg_part(m, w=0.35)


def _nay_tuong(v):
    g_vong(v, 0, 0, 0.1, 0.1)
    v.gold_part(v.p.poly([(-9, 10), (-7, 10), (-7, -10), (-9, -10)]), w=0.35)
    pts = [(9, 8), (-6.2, 0), (9, -8)]
    m = v.p.stroke(pts, 1.4, 0)
    v.egg_part(m, w=0.35)
    v.gold_part(v.p.poly([(9, -8), (5, -9.4), (6.6, -5.8)]), w=0.3)


def _ran_nuoc(v):
    g_ran(v, 0, 0, 8)


def _nuoc_xoay(v):
    g_xoay(v, 0, 0, 10, 2.4, 1.8)


def _hoi_xuan(v):
    g_mam(v, 0, 2)
    g_vong(v, 0, 0, 11, 0.8, 'trung')


def _mau_cay(v):
    g_tim(v, 0, 1, 8)
    g_la(v, 3, -5, -50, 9, 4.5)


def _gai_doc(v):
    for i, a in enumerate((-150, -110, -70, -30)):
        ar = math.radians(a)
        m = v.p.poly([(math.cos(ar) * 10, 4 + math.sin(ar) * 10), (math.cos(ar + 0.25) * 2.6, 4 + math.sin(ar + 0.25) * 2.6),
                      (math.cos(ar - 0.25) * 2.6, 4 + math.sin(ar - 0.25) * 2.6)])
        v.gold_part(m, w=0.4)
    g_giot(v, 0, 5, 3.4, 'ngoc')


def _hut_nhua(v):
    g_giot(v, 0, 0, 7, 'son')
    g_la(v, 0, 9, -90, 6, 3)


def _re_troi(v):
    g_re(v, 0, 0)


def _lua_thieu(v):
    g_lua(v, 0, 2, 8)


def _hoa_khi(v):
    g_lua(v, -1, 3, 6)
    g_giao(v, 4, -2, -60, 16, 1.0)


def _sat_nung(v):
    g_khoi(v, 0, 1, 8, True)


def _chim_lac(v):
    g_chim(v, -1, 0, 1.0)


def _lua_lan(v):
    g_sao(v, 0, 0, 3, 11, 10)
    g_lua(v, 0, 2, 4.5)


def _khien_dat(v):
    g_khien(v, 0, 0, 10)


def _da_dong(v):
    m = v.p.blob([(-8, -8), (8, -8), (9, 2), (0, 10), (-9, 2)], n=5)
    v.gold_part(m, w=0.45)
    for y in (-4, 0, 4):
        v.cv.fill(v.p.stroke([(-7, y), (7, y)], 0.5, 0) * m, P['then'], 0.7)
    for x in (-4, 0, 4):
        v.cv.fill(v.p.ell(x, -6, 0.8, 0.8), P['trung'])


def _nui_vung(v):
    g_nui(v, 0, 2, 22, 15)


def _rua_vang(v):
    g_mai_rua(v, 0, 0, 9)


def _rung_dat(v):
    for r in (10, 7, 4):
        g_vong(v, 0, 2, r, 0.9, 'vang')
    g_nui(v, 0, -1, 9, 7)


def _toc_danh(v):
    for k in range(3):
        m = v.p.poly([(-7 + k * 5, -8), (-2 + k * 5, 0), (-7 + k * 5, 8), (-4.6 + k * 5, 0)])
        v.gold_part(m, w=0.4)


def _chi_mang(v):
    g_sao(v, 0, 0, 3.2, 10.5, 4)
    v.cv.fill(v.p.ell(0, 0, 1.6, 1.6), P['son_tuoi'])


def _buoc_nhanh(v):
    # lông chim Lạc bay ngang + vệt gió (nhẹ — nhanh)
    f = rotpts(feather(20, 7, 10), math.radians(-150), 8, 6)
    m = v.p.poly(f)
    v.egg_part(m, w=0.45, cell=1.3)
    v.gold_line(rotpts([(1, 0), (19, 0)], math.radians(-150), 8, 6), 0.6, 0)
    for k in range(3):
        v.gold_part(v.p.stroke([(1 + k * 2.5, 4 + k * 3), (8 + k * 2.5, 4 + k * 3)], 0.9, 0), w=0.3)


def _hoi_rong(v):
    from sm_nv import ve_rong_dau
    d = ve_rong_dau(v.s * 0.62)
    v.cv.blit(d, v.cv.w / 2 - d.w * 0.45, v.cv.h / 2 - d.h / 2)


def _tram_yeu(v):
    g_dao(v, 0, 0, -45, 22)


def _sk_mua_bac(v):
    for x, y in ((-6, -6), (0, -8), (6, -5), (-3, 0), (4, 1)):
        m = v.p.poly([(x - 1, y - 3), (x + 1, y - 3), (x, y + 3)])
        v.silver_part(m, w=0.35)
    g_song(v, 7, -10, 10, 1.4, 1.4, 'trung')


def _sk_rung_ngap_man(v):
    g_re(v, 0, -2)
    g_song(v, 7, -10, 10, 1.2, 1.4, 'trung')


def _sk_duoc_rung(v):
    v.part(v.p.stroke([(-4, 9), (2, -2)], 2.0, 0), hx('#3A2414'), hx('#6B4A2E'), hx('#A0784A'), w=0.4)
    g_lua(v, 3, -3, 6)


def _sk_dung_nham(v):
    g_nui(v, 0, 3, 22, 14)
    g_lua(v, -3, -3, 4.5)


def _sk_giap_dong(v):
    g_vong(v, 0, 0, 9, 1.2, 'vang')
    from sm_core import star_pts as sp
    g_sao(v, 0, 0, 2.2, 6.5, 14)


KY_NANG = [
    # id, tên, hành, bậc, glyph
    ('kim_da_tia', 'Đa Tia', 'kim', 'thuong', _da_tia), ('kim_ban_cheo', 'Bắn Chéo', 'kim', 'thuong', _ban_cheo),
    ('kim_ban_nguoc', 'Bắn Ngược', 'kim', 'thuong', _ban_nguoc), ('kim_xuyen_giap', 'Xuyên Giáp', 'kim', 'quy', _xuyen_giap),
    ('kim_lien_xa', 'Liên Xạ', 'kim', 'quy', _lien_xa),
    ('thuy_song_cham', 'Sóng Chậm', 'thuy', 'thuong', _song_cham), ('thuy_ne_don', 'Thủy Độn', 'thuy', 'thuong', _thuy_don),
    ('thuy_nay_tuong', 'Nảy Tường', 'thuy', 'quy', _nay_tuong), ('thuy_ran_nuoc', 'Rắn Nước', 'thuy', 'quy', _ran_nuoc),
    ('thuy_nuoc_xoay', 'Nước Xoáy', 'thuy', 'quy', _nuoc_xoay),
    ('moc_hoi_xuan', 'Hồi Xuân', 'moc', 'thuong', _hoi_xuan), ('moc_mau_cay', 'Máu Cây', 'moc', 'thuong', _mau_cay),
    ('moc_gai_doc', 'Gai Độc', 'moc', 'thuong', _gai_doc), ('moc_hut_nhua', 'Hút Nhựa', 'moc', 'quy', _hut_nhua),
    ('moc_re_troi', 'Rễ Trói', 'moc', 'quy', _re_troi),
    ('hoa_lua_thieu', 'Lửa Thiêu', 'hoa', 'thuong', _lua_thieu), ('hoa_hoa_khi', 'Hỏa Khí', 'hoa', 'thuong', _hoa_khi),
    ('hoa_sat_nung', 'Sắt Nung', 'hoa', 'quy', _sat_nung), ('hoa_chim_lac', 'Chim Lạc Lửa', 'hoa', 'quy', _chim_lac),
    ('hoa_lua_lan', 'Lửa Lan', 'hoa', 'quy', _lua_lan),
    ('tho_khien_dat', 'Khiên Đất', 'tho', 'thuong', _khien_dat), ('tho_da_dong', 'Da Đồng', 'tho', 'thuong', _da_dong),
    ('tho_nui_vung', 'Núi Vững', 'tho', 'thuong', _nui_vung), ('tho_rua_vang', 'Rùa Vàng', 'tho', 'quy', _rua_vang),
    ('tho_rung_dat', 'Rung Đất', 'tho', 'quy', _rung_dat),
    ('tr_toc_danh', 'Tốc Đánh', 'tr', 'thuong', _toc_danh), ('tr_chi_mang', 'Chí Mạng', 'tr', 'thuong', _chi_mang),
    ('tr_buoc_nhanh', 'Bước Nhanh', 'tr', 'thuong', _buoc_nhanh), ('tr_hoi_rong', 'Hơi Rồng', 'tr', 'thuong', _hoi_rong),
    ('tr_tram_yeu', 'Trảm Yêu', 'tr', 'quy', _tram_yeu),
]
SONG_KY = [
    ('sk_kim_thuy', 'Mưa Bạc', ('kim', 'thuy'), _sk_mua_bac), ('sk_thuy_moc', 'Rừng Ngập Mặn', ('thuy', 'moc'), _sk_rung_ngap_man),
    ('sk_moc_hoa', 'Đuốc Rừng', ('moc', 'hoa'), _sk_duoc_rung), ('sk_hoa_tho', 'Dung Nham', ('hoa', 'tho'), _sk_dung_nham),
    ('sk_tho_kim', 'Giáp Đồng Đông Sơn', ('tho', 'kim'), _sk_giap_dong),
]
TRA = {k[0]: k for k in KY_NANG}
TRA.update({k[0]: (k[0], k[1], k[2], 'than', k[3]) for k in SONG_KY})


def huy_chuong(s, hanh, bac, size=32, seed=0):
    """Nền biểu tượng. hanh: 'kim'… hoặc tuple 2 hành (Song Kỹ)."""
    R = size / 2
    v = Ve(size + 6, size + 6, s, (size + 6) / 2, (size + 6) / 2, seed)
    p, cv = v.p, v.cv
    vc = BAC[bac]['c']
    vc2 = BAC[bac]['c2']
    outer = p.ell(0, 0, R, R)
    if bac == 'than':
        cv.glow(outer, P['vang3'], 2.5 * s, 0.6)
    elif bac == 'quy':
        cv.glow(outer, P['ngoc3'], 2.0 * s, 0.35)
    v.line_under(outer, 0.5)
    lacquer(cv, outer, vc2 * 0.6, vc2, vc, gloss=0.8, tex=v.gold() if bac != 'quy' else None, tex_amt=0.5 if bac == 'than' else 0.25)
    for k in range(24):
        a = k / 24 * 2 * math.pi
        tri = [(math.cos(a - 0.07) * (R - 0.2), math.sin(a - 0.07) * (R - 0.2)), (math.cos(a) * (R - 1.6), math.sin(a) * (R - 1.6)),
               (math.cos(a + 0.07) * (R - 0.2), math.sin(a + 0.07) * (R - 0.2))]
        cv.fill(p.poly(tri), P['then'], 0.55)
    disk = p.ell(0, 0, R - 2.2, R - 2.2)
    cv.fill(dilate(disk, 0.35 * s), P['then'])
    if isinstance(hanh, tuple):
        h1, h2 = HANH[hanh[0]], HANH[hanh[1]]
        half = p.poly([(-R, -R), (R, -R), (-R, R)])
        lacquer(cv, disk, h1['nen'] * 0.6, h1['nen'], mix(h1['nen'], h1['sang'], 0.35), gloss=0.9)
        lacquer(cv, disk * (1 - half), h2['nen'] * 0.6, h2['nen'], mix(h2['nen'], h2['sang'], 0.35), gloss=0.0)
        cv.fill(p.stroke([(-R, R), (R, -R)], 0.5, 0) * disk, v.gold())
    else:
        h = HANH[hanh]
        lacquer(cv, disk, h['nen'] * 0.55, h['nen'], mix(h['nen'], h['sang'], 0.35), gloss=0.9)
    rv = rac_vang(cv.h, cv.w, 0.004, seed + 3, 0.3, 1.0)
    cv.fill(rv * disk, P['vang3'], 0.6)
    return v


def bieu_tuong(kid, s=4, size=32):
    if kid in TRA:
        _, ten, hanh, bac, fn = TRA[kid]
    else:
        raise KeyError(kid)
    v = huy_chuong(s, hanh, bac, size)
    # glyph trên lớp riêng để đổ bóng
    g = Ve(size + 6, size + 6, s, (size + 6) / 2, (size + 6) / 2, 1)
    g.p.s = s * size / 32.0
    fn(g)
    gc = g.done(0.6)
    m = gc.a
    v.cv.shadow(m, 0.4 * s, 0.9 * s, 0.8 * s, 0.7)
    v.cv.blit(gc, 0, 0)
    return v.cv


def bieu_tuong_hanh(hanh, s=4, size=12):
    """Biểu tượng hành (góc thẻ): Kim vòng bạc, Thủy sóng, Mộc lá, Hỏa lửa, Thổ núi."""
    R = size / 2
    v = Ve(size + 4, size + 4, s, (size + 4) / 2, (size + 4) / 2, 2)
    p, cv = v.p, v.cv
    h = HANH[hanh]
    disk = p.ell(0, 0, R, R)
    v.line_under(disk, 0.45)
    lacquer(cv, disk, h['nen'] * 0.6, h['nen'], mix(h['nen'], h['sang'], 0.4), gloss=0.9)
    ring = np.clip(disk - p.ell(0, 0, R - 0.8, R - 0.8), 0, 1)
    cv.fill(ring, v.gold())
    k = size / 12.0
    if hanh == 'kim':
        m = np.clip(p.ell(0, 0, 3.2 * k, 3.2 * k) - p.ell(0, 0, 1.6 * k, 1.6 * k), 0, 1)
        v.silver_part(m, w=0.35)
    elif hanh == 'thuy':
        for y in (-1.2, 1.4):
            m = p.stroke([(-3.6 * k + i * 1.8 * k, y * k + (0.7 if i % 2 else -0.7) * k) for i in range(5)], 0.9 * k, 4)
            v.egg_part(m, w=0.3, cell=0.8)
    elif hanh == 'moc':
        f = rotpts(feather(7.5 * k, 3.6 * k, 8), math.radians(-120), 2 * k, 3 * k)
        m = p.poly(f)
        part = v.part(m, hx('#24401E'), hx('#7FB548'), hx('#C8F07A'), w=0.35)
    elif hanh == 'hoa':
        m = p.blob([(-2.4 * k, 2.4 * k), (-2.0 * k, -0.8 * k), (0.2 * k, -4.2 * k), (1.4 * k, -1.0 * k), (2.6 * k, -1.6 * k), (2.6 * k, 1.8 * k), (0, 3.0 * k)], n=6)
        v.part(m, P['son'], P['son_sang'], P['vang4'], w=0.35)
    elif hanh == 'tho':
        m = p.poly([(-3.8 * k, 2.6 * k), (-0.8 * k, -3.0 * k), (0.6 * k, -0.8 * k), (1.6 * k, -2.0 * k), (3.8 * k, 2.6 * k)])
        v.gold_part(m, w=0.35)
    return v.done(0.4)
