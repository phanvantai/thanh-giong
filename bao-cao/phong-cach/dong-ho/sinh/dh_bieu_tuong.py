# -*- coding: utf-8 -*-
"""Biểu tượng kỹ năng — QUY TẮC SINH LẶP LẠI cho 30 kỹ năng + 5 Song Kỹ + 5 Thần khí:

    đồng xu tròn màu HÀNH  →  vòng trong sẫm  →  HÌNH IN giữa (giấy điệp + nét đen, ≤ 3 mảng)
    →  vành BẬC (Thường: đồng răng cưa · Quý: chàm vòng tròn tiếp tuyến · Thần: vàng hoè sao 14 cánh + hào quang)
    Song Kỹ: nền chia đôi chéo 2 màu hành. Thần khí: nền vàng hoè.

Mỗi hình in là một hàm nhỏ trong hệ 40×40 đơn vị (tâm 0,0). Thêm kỹ năng = thêm 1 hàm 5–15 dòng.
"""
from __future__ import annotations

import math

import numpy as np

from dh_loi import T, catmull, da_giac, net, thon, tron_mask, vong
from dh_nhan_vat import kin, nt, du, hinh_tron
from dh_ui import HANH, bieu_tuong_hanh
from dh_canh import sao_canh

GIAY = "bot"


def _lao(tv, t, x, y, g=-math.pi / 2, dai=30, L=2.6):
    tt = t.con(x, y, 1.0, g)
    tv.in_(nt(tt, [(-dai / 2, 0), (dai / 2 - 6, 0)], 3.2, 3.2), GIAY, t.w(L))
    tv.in_(da_giac(tt(np.array([(dai / 2 - 8, 0), (dai / 2 - 4, -4.5), (dai / 2 + 6, 0), (dai / 2 - 4, 4.5)], float))), "hoe", t.w(L))


def g_da_tia(tv, t):
    for x in (-9, 0, 9):
        _lao(tv, t, x, 0 + abs(x) * 0.3)


def g_ban_cheo(tv, t):
    for g in (-0.5, 0, 0.5):
        _lao(tv, t, math.sin(g) * 6, 2, -math.pi / 2 + g)


def g_xuyen_giap(tv, t):
    tv.in_(hinh_tron(t, 0, 2, 11, 13), "da_xam", t.w(2.6))
    tv.to(du(t, [(-6, -4), (6, 8)], 1.6), "muc")
    _lao(tv, t, 0, 0, -math.pi / 2 - 0.6, 38)


def g_song_cham(tv, t):
    for k, y in enumerate((-6, 4)):
        pts = [(-15, y), (-9, y - 5), (-3, y), (3, y - 5), (9, y), (15, y - 5)]
        tv.in_(nt(t, pts, 4.0, 4.0), GIAY, t.w(2.4))
    tv.in_(kin(t, [(-6, 12), (0, 7), (8, 9), (10, 14), (-4, 15)], 5), "hoe", t.w(2.2))   # ốc sên = chậm
    tv.to(net(t(vong(3, 11, 2.6, 2.6, 12, a0=0, a1=5)), t.w(1.2)), "muc")


def g_ran_nuoc(tv, t):
    pts = [(math.cos(a) * 12, math.sin(a) * 12) for a in np.linspace(0.6, 2 * math.pi + 0.1, 16)]
    tv.in_(nt(t, pts, 6, 2), GIAY, t.w(2.4))
    tv.in_(hinh_tron(t, pts[0][0] + 1, pts[0][1] - 1, 4.4, 3.6), GIAY, t.w(2.4))
    tv.to(hinh_tron(t, pts[0][0] + 2, pts[0][1] - 2, 1.2), "muc")


def g_mau_cay(tv, t):
    tv.in_(kin(t, [(0, 14), (-13, 2), (-13, -7), (-6, -12), (0, -6), (6, -12), (13, -7), (13, 2)], 5), GIAY, t.w(2.6))
    tv.to(du(t, [(0, 10), (0, -4)], 1.6), "la")
    tv.to(du(t, [(0, 3), (-6, -3)], 1.4), "la")
    tv.to(du(t, [(0, 0), (6, -6)], 1.4), "la")


def g_gai_doc(tv, t):
    tv.in_(da_giac(t(np.array([(-12, 12), (-2, -14), (4, 12)], float))), GIAY, t.w(2.6))
    tv.in_(kin(t, [(9, 2), (12, 8), (9, 13), (6, 8)], 5), "la_non", t.w(2.0))


def g_chim_lac(tv, t):
    """Chim Lạc nhìn nghiêng như trên mặt trống đồng: mỏ dài, mào, cánh xoè răng lược, đuôi 3 lông."""
    L = t.w(1.6)
    for k, (x, y) in enumerate(((-19, -3), (-21, 3), (-18, 9))):
        tv.in_(da_giac(t(thon([(-5, 3), (x, y)], 3.2, 0.8, smooth=False))), "hoe", L)
    wing = [(-5, 1), (-15, -10), (-12, -11), (-10, -9), (-9, -15), (-6, -11), (-3, -16), (-1, -11), (2, -15), (3, -1)]
    tv.in_(da_giac(t(np.array(wing, float))), "hoe", L)
    tv.in_(kin(t, [(-7, 3), (2, -2), (9, -3), (11, 1), (5, 5), (-4, 6)], 5), GIAY, L)
    tv.in_(hinh_tron(t, 11, -3, 3.4), GIAY, L)
    tv.in_(da_giac(t(thon([(13, -3), (25, 2)], 2.4, 0.5, smooth=False))), "hoe", L)
    tv.in_(da_giac(t(thon([(10, -6), (6, -12)], 1.8, 0.5, smooth=False))), "hoe", L)
    tv.to(hinh_tron(t, 12, -3.5, 1.1), "muc")


def g_hoa_khi(tv, t):
    tv.in_(kin(t, [(-9, 12), (-12, 0), (-4, -4), (-1, -15), (5, -4), (10, -6), (10, 6), (3, 13)], 6), GIAY, t.w(2.6))
    tv.to(kin(t, [(-3, 10), (-2, 0), (1, -5), (4, 3), (2, 10)], 5), "son")


def g_sat_nung(tv, t):
    tv.in_(kin(t, [(-12, 8), (-12, -4), (12, -4), (12, 8)], 2), "hoe", t.w(2.6))
    tv.to(kin(t, [(-8, 5), (-8, -1), (8, -1), (8, 5)], 2), GIAY)
    for x in (-6, 0, 6):
        tv.in_(nt(t, [(x, -7), (x + 2, -12), (x, -16)], 2.4, 0.8), GIAY, t.w(1.6))


def g_khien_dat(tv, t):
    tv.in_(kin(t, [(0, 15), (-12, 6), (-12, -10), (0, -14), (12, -10), (12, 6)], 4), GIAY, t.w(2.6))
    tv.to(da_giac(t(np.array([(-7, 6), (-1, -5), (2, 0), (5, -3), (8, 6)], float))), "dong")


def g_rua_vang(tv, t):
    tv.in_(hinh_tron(t, 0, 0, 13, 11), "hoe", t.w(2.6))
    tv.to(da_giac(t(sao_canh(6, 6, 6))), "hoe_dam")
    for a in np.linspace(0, 2 * math.pi, 6, endpoint=False):
        tv.to(du(t, [(math.cos(a) * 6, math.sin(a) * 6), (math.cos(a) * 12, math.sin(a) * 10)], 1.4), "muc")


def g_toc_danh(tv, t):
    for y in (-6, 4):
        tv.in_(nt(t, [(-11, y + 7), (0, y - 3), (11, y + 7)], 4.4, 4.4), GIAY, t.w(2.4))


def g_chi_mang(tv, t):
    tv.in_(da_giac(t(sao_canh(8, 15, 6))), GIAY, t.w(2.4))
    tv.to(hinh_tron(t, 0, 0, 3.6), "son")


def g_mua_bac(tv, t):
    for (x, y) in ((-9, -8), (2, -12), (10, -4), (-4, 4), (7, 9)):
        tv.in_(kin(t, [(x, y - 7), (x + 3.4, y + 1), (x, y + 4), (x - 3.4, y + 1)], 4), GIAY, t.w(2.0))


def g_tram_yeu(tv, t):
    tv.in_(nt(t, [(-12, 12), (10, -10)], 4.6, 1.5), GIAY, t.w(2.4))
    tv.in_(nt(t, [(-14, 6), (-6, 14)], 3.2, 3.2), "hoe", t.w(2.0))


KY_NANG = {
    "kim_da_tia": ("Đa Tia", "kim", g_da_tia), "kim_ban_cheo": ("Bắn Chéo", "kim", g_ban_cheo),
    "kim_xuyen_giap": ("Xuyên Giáp", "kim", g_xuyen_giap),
    "thuy_song_cham": ("Sóng Chậm", "thuy", g_song_cham), "thuy_ran_nuoc": ("Rắn Nước", "thuy", g_ran_nuoc),
    "moc_mau_cay": ("Máu Cây", "moc", g_mau_cay), "moc_gai_doc": ("Gai Độc", "moc", g_gai_doc),
    "hoa_chim_lac": ("Chim Lạc Lửa", "hoa", g_chim_lac), "hoa_hoa_khi": ("Hỏa Khí", "hoa", g_hoa_khi),
    "hoa_sat_nung": ("Sắt Nung", "hoa", g_sat_nung),
    "tho_khien_dat": ("Khiên Đất", "tho", g_khien_dat), "tho_rua_vang": ("Rùa Vàng", "tho", g_rua_vang),
    "tr_toc_danh": ("Tốc Đánh", "tr", g_toc_danh), "tr_chi_mang": ("Chí Mạng", "tr", g_chi_mang),
    "tr_tram_yeu": ("Trảm Yêu", "tr", g_tram_yeu),
    "sk_kim_thuy": ("Mưa Bạc", ("kim", "thuy"), g_mua_bac),
}


def bieu_tuong(tv, x, y, r, kid, bac="thuong", huy_hieu=True):
    ten, hanh, g = KY_NANG[kid]
    t = T(x, y, r / 22)
    L = max(2.4, r * 0.075)
    disc = tron_mask(x, y, r)
    if bac == "than":
        tv.sang(disc, "hoe", r * 0.6, 0.7)
    # vành bậc
    if bac == "thuong":
        ring = da_giac(sao_canh(28, r * 1.12, r * 1.02, x, y))
        tv.in_(ring, "dong", L)
    elif bac == "quy":
        tv.in_(tron_mask(x, y, r * 1.1), "cham", L)
        for a in np.linspace(0, 2 * math.pi, 16, endpoint=False):
            tv.to(net(vong(x + math.cos(a) * r * 1.05, y + math.sin(a) * r * 1.05, r * 0.05, r * 0.05, 10), max(1.2, r * 0.02)), "ngoc_sang")
    else:
        tv.in_(da_giac(sao_canh(14, r * 1.3, r * 1.04, x, y)), "hoe", L)
    # nền hành
    if isinstance(hanh, tuple):
        tv.to(disc.gian(L * 0.6), "muc")
        tv.to(disc, HANH[hanh[0]]["nen"])
        half = da_giac(np.array([(x + r * 1.2, y - r * 1.2), (x + r * 1.2, y + r * 1.2), (x - r * 1.2, y + r * 1.2)], float))
        tv.to(disc & half, HANH[hanh[1]]["nen"])
        tv.to(net(np.array([(x - r, y + r), (x + r, y - r)]), L * 0.5), "muc")
        dam = HANH[hanh[1]]["dam"]
    else:
        tv.to(disc.gian(L * 0.6), "muc")
        tv.to(disc, HANH[hanh]["nen"])
        dam = HANH[hanh]["dam"]
    tv.to(net(vong(x, y, r * 0.84, r * 0.84, 60), max(1.4, r * 0.05)), dam)
    tv.to(disc - disc.doi(r * 0.08, r * 0.1), "#FFFFFF", a=0.18)
    g(tv, t)
    if huy_hieu and not isinstance(hanh, tuple) and hanh != "tr":
        bieu_tuong_hanh(tv, x + r * 0.78, y - r * 0.78, r * 0.3, hanh, max(1.8, r * 0.05))
