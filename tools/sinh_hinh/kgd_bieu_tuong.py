#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Biểu tượng kỹ năng HD sinh theo LUẬT (luồng D2; bang_bieu_tuong.png đã duyệt, 06 §4.6 dịch sang khắc gỗ):
   đĩa màu hành (in vân gỗ) + chỉ giấy trong vành + hình khắc trắng điệp viền mực + vành theo bậc
   (Thường: mực · Quý: thêm vòng chàm · Thần: vòng nghệ + răng cưa mực). Song Kỹ: đĩa chia đôi hai màu hành. Thần khí: đĩa nhũ.
Hình nguyên thuỷ + 35 hình port nguyên từ `bao-cao/phong-cach/khac-go-muc/sinh/bieu_tuong.py` (lõi chung kg_khac/kg_mau)
+ 2 Thần khí M1 (tk_trong_dong, tk_vay_rong) + biểu tượng Hồi máu.

Xuất (assets/, ×4, ti_le 0,25):
  ui/bieu_tuong_ky_nang.png  ô 128 × 128, 8 cột × 5 hàng, thứ tự CỐ ĐỊNH `chi_so` (giữ như bản pixel). M2: đủ 40 ô (30 kỹ năng + 5 Song Kỹ
                             + 5 Thần khí; `da_ve`) — M2 thêm tk_chieng_dong, tk_long_chim_lac, tk_ngoc_bien (luồng D).
  ui/bieu_tuong_vu_khi.png   ô 128 × 128 × 2: lao_dong, no_dong (Lò Đúc M2).
  ui/bieu_tuong_hanh.png     ô 64 × 64 × 6: kim, thuy, moc, hoa, tho, tr (ký hiệu hành trên đĩa nhỏ)
  ui/bieu_tuong_hoi_mau.png  128 × 128: thẻ "Hồi máu" ở Miếu (thay fx/the_hoi_mau.png pixel)
Chạy: python3 tools/sinh_hinh/kgd_bieu_tuong.py
"""
from __future__ import annotations

import math
import os
import random
import sys

import numpy as np

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)

import chung  # noqa: E402
import kg_khung as KK  # noqa: E402
from kg_khac import K, cung, muot, net_poly, sao_poly, xoan  # noqa: E402
from kg_mau import BAC, CHAM, CHAM_SANG, GIAY, GIAY_TOI, HANH, LUC, MUC, NGHE, NGHE_NHAT, NHU, NHU_SANG, SON, THO, TRANG  # noqa: E402


class Glyph:
    def __init__(self):
        self.ops = []

    def net(self, pts, w0, w1=None, mau=TRANG, muot_n=0):
        self.ops.append(("net", pts, w0, w0 if w1 is None else w1, mau, muot_n))

    def poly(self, pts, mau=TRANG):
        self.ops.append(("poly", pts, mau))

    def tron(self, x, y, r, mau=TRANG):
        self.ops.append(("poly", [(x + math.cos(i / 20 * 6.2832) * r, y + math.sin(i / 20 * 6.2832) * r) for i in range(20)], mau))

    def vong(self, x, y, r, w, mau=TRANG, a0=0, a1=6.2832):
        self.ops.append(("net", cung(x, y, r, a0, a1, 30), w, w, mau, 0))


# ---------------------------------------------------------------- nét nguyên thuỷ (đơn vị [-1,1])

def lao(G, x, y, ang, L=1.4, w=0.11, mau_mui=NGHE):
    ca, sa = math.cos(ang), math.sin(ang)
    p0 = (x - ca * L / 2, y - sa * L / 2)
    p1 = (x + ca * L * 0.22, y + sa * L * 0.22)
    G.net([p0, p1], w)
    nx, ny = -sa, ca
    tip = (x + ca * L / 2, y + sa * L / 2)
    m = (x + ca * L * 0.3, y + sa * L * 0.3)
    G.poly([p1, (m[0] + nx * w * 1.6, m[1] + ny * w * 1.6), tip, (m[0] - nx * w * 1.6, m[1] - ny * w * 1.6)], mau_mui)


def lua(G, x, y, s=1.0, mau=NGHE, loi=TRANG):
    o = [(-0.5, 0.5), (-0.62, 0.0), (-0.3, -0.42), (-0.34, -0.8), (-0.04, -0.5), (0.06, -1.0), (0.3, -0.5), (0.48, -0.72), (0.6, -0.1), (0.5, 0.5)]
    G.poly(muot([(x + a * s, y + b * s) for a, b in o], 3, kin=True), mau)
    i = [(-0.26, 0.48), (-0.3, 0.1), (-0.06, -0.3), (0.12, 0.0), (0.28, -0.12), (0.28, 0.48)]
    G.poly(muot([(x + a * s, y + b * s) for a, b in i], 3, kin=True), loi)


def song(G, y, x0=-0.8, x1=0.8, bien=0.16, w=0.13, mau=TRANG, n=2):
    pts = []
    for i in range(41):
        t = i / 40
        pts.append((x0 + (x1 - x0) * t, y - bien * math.sin(t * n * 2 * math.pi)))
    G.net(pts, w)


def la(G, x, y, ang, s=1.0, mau=TRANG, gan=True):
    pts = [(x + math.cos(ang) * s * t, y + math.sin(ang) * s * t) for t in [i / 10 for i in range(11)]]
    G.poly(net_poly(pts, 0, wfn=lambda t: 0.42 * s * math.sin(math.pi * t) ** 0.8 + 0.01), mau)


def nui(G, x, y, s=1.0, mau=TRANG):
    G.poly([(x - 0.9 * s, y + 0.5 * s), (x - 0.3 * s, y - 0.45 * s), (x - 0.05 * s, y - 0.1 * s), (x + 0.3 * s, y - 0.7 * s), (x + 0.9 * s, y + 0.5 * s)], mau)


def khien(G, x, y, s=1.0, mau=TRANG):
    G.poly(muot([(x - 0.6 * s, y - 0.62 * s), (x, y - 0.8 * s), (x + 0.6 * s, y - 0.62 * s), (x + 0.55 * s, y + 0.1 * s), (x, y + 0.82 * s), (x - 0.55 * s, y + 0.1 * s)], 3, kin=True), mau)


def tim(G, x, y, s=1.0, mau=TRANG):
    pts = []
    for i in range(36):
        t = i / 36 * 6.2832
        pts.append((x + 16 * math.sin(t) ** 3 / 17 * s, y - (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17 * s))
    G.poly(pts, mau)


def giot(G, x, y, s=1.0, mau=TRANG):
    pts = [(x, y - s)] + [(x + math.cos(a) * s * 0.55, y + 0.25 * s + math.sin(a) * s * 0.55) for a in [(-0.2 + i / 12 * 3.54) for i in range(13)]]
    G.poly(muot(pts, 3, kin=True), mau)


def chim(G, x, y, s=1.0, mau=TRANG):
    G.poly(muot([(x - 0.5 * s, y), (x + 0.2 * s, y - 0.22 * s), (x + 0.45 * s, y - 0.1 * s), (x + 0.2 * s, y + 0.15 * s)], 3, kin=True), mau)
    G.poly([(x + 0.38 * s, y - 0.22 * s), (x + 1.0 * s, y - 0.06 * s), (x + 0.4 * s, y - 0.08 * s)], mau)
    G.net([(x - 0.1 * s, y - 0.1 * s), (x - 0.35 * s, y - 0.7 * s), (x - 0.75 * s, y - 0.85 * s)], 0.14 * s, 0.04 * s, muot_n=3)
    G.net([(x - 0.45 * s, y), (x - 0.95 * s, y + 0.22 * s)], 0.12 * s, 0.03 * s)


def ran(G, cx, cy, r, mau=TRANG):
    pts = [(cx + math.cos(a) * r * (1 + 0.12 * math.sin(a * 5)), cy + math.sin(a) * r * (1 + 0.12 * math.sin(a * 5))) for a in [0.5 + i / 30 * 5.3 for i in range(31)]]
    G.net(pts, 0.2, 0.06)
    hx, hy = pts[0]
    G.tron(hx, hy, 0.16)


def rua(G, x, y, s=1.0, mau=NGHE):
    G.poly(muot([(x + math.cos(a) * 0.62 * s, y + math.sin(a) * 0.5 * s) for a in [i / 10 * 6.2832 for i in range(10)]], 3, kin=True), mau)
    for a in (0, 1.57, 3.14, 4.71):
        G.tron(x + math.cos(a + 0.785) * 0.62 * s, y + math.sin(a + 0.785) * 0.5 * s, 0.14 * s)
    G.tron(x + 0.75 * s, y, 0.17 * s)


def riu(G, x, y, s=1.0):
    """Rìu xéo Đông Sơn (lưỡi cong hình hia)."""
    G.net([(x - 0.55 * s, y + 0.75 * s), (x + 0.3 * s, y - 0.6 * s)], 0.13 * s)
    G.poly(muot([(x + 0.05 * s, y - 0.25 * s), (x + 0.75 * s, y - 0.75 * s), (x + 0.85 * s, y - 0.1 * s), (x + 0.45 * s, y + 0.3 * s), (x + 0.32 * s, y - 0.02 * s)], 3, kin=True), NGHE)


def chan(G, x, y, s=1.0):
    G.poly(muot([(x + math.cos(a) * 0.28 * s, y + math.sin(a) * 0.45 * s) for a in [i / 10 * 6.2832 for i in range(10)]], 3, kin=True))
    for i, (dx, dy) in enumerate(((-0.25, -0.62), (-0.05, -0.72), (0.15, -0.68), (0.3, -0.55))):
        G.tron(x + dx * s, y + dy * s, 0.08 * s)


# ---------------------------------------------------------------- 40 hình

def _gl(id_):
    G = Glyph()
    if id_ == "kim_da_tia":
        for x in (-0.42, 0, 0.42):
            lao(G, x, 0.05, -math.pi / 2, 1.45)
    elif id_ == "kim_ban_cheo":
        for a in (-0.6, 0, 0.6):
            lao(G, math.sin(a) * 0.3, 0.1 - math.cos(a) * 0.15, -math.pi / 2 + a, 1.3)
    elif id_ == "kim_ban_nguoc":
        lao(G, -0.25, -0.1, -math.pi / 2, 1.3)
        lao(G, 0.25, 0.1, math.pi / 2, 1.3)
    elif id_ == "kim_xuyen_giap":
        khien(G, 0, 0.05, 0.8, mau=GIAY_TOI)
        lao(G, 0, 0, -math.pi / 2 - 0.5, 1.9)
    elif id_ == "kim_lien_xa":
        lao(G, -0.2, 0.25, -math.pi / 4, 1.1)
        lao(G, 0.22, -0.2, -math.pi / 4, 1.1)
        G.net([(-0.85, 0.3), (-0.55, 0.0)], 0.07)
        G.net([(-0.6, 0.65), (-0.3, 0.35)], 0.07)
    elif id_ == "thuy_song_cham":
        song(G, -0.25, n=2)
        song(G, 0.2, x0=-0.6, x1=0.6, n=2, w=0.1)
        G.tron(0.55, 0.62, 0.1); G.tron(0.25, 0.62, 0.08); G.tron(0.0, 0.62, 0.06)
    elif id_ == "thuy_ne_don":
        giot(G, 0.15, 0.05, 0.75)
        for y in (-0.3, 0.05, 0.4):
            G.net([(-0.9, y), (-0.45, y)], 0.08)
    elif id_ == "thuy_nay_tuong":
        G.poly([(0.62, -0.85), (0.82, -0.85), (0.82, 0.85), (0.62, 0.85)], GIAY_TOI)
        G.net([(-0.75, 0.7), (0.5, -0.05), (-0.65, -0.7)], 0.12)
        G.poly([(-0.65, -0.7), (-0.35, -0.85), (-0.42, -0.52)], NGHE)
    elif id_ == "thuy_ran_nuoc":
        pts = [(-0.75 + 1.4 * t, 0.15 + 0.38 * math.sin(t * 2.2 * math.pi)) for t in [i / 30 for i in range(31)]]
        G.net(pts[::-1], 0.24, 0.06)
        hx, hy = pts[-1]
        G.poly(muot([(hx - 0.12, hy - 0.16), (hx + 0.28, hy - 0.12), (hx + 0.32, hy + 0.08), (hx - 0.1, hy + 0.16)], 2, kin=True))
        G.tron(hx + 0.1, hy - 0.04, 0.05, MUC)
    elif id_ == "thuy_nuoc_xoay":
        G.net(xoan(0, 0, 0.82, 2.4, 60), 0.14, 0.05)
    elif id_ == "moc_hoi_xuan":
        G.net([(0, 0.8), (0, -0.1)], 0.12)
        la(G, 0, 0.0, -2.4, 0.75)
        la(G, 0, -0.1, -0.7, 0.75)
    elif id_ == "moc_mau_cay":
        tim(G, 0, 0.1, 0.8, mau=SON)
        la(G, 0.05, -0.35, -1.0, 0.6)
    elif id_ == "moc_gai_doc":
        G.net([(-0.7, 0.7), (0.7, -0.7)], 0.13)
        for t in (-0.4, 0.0, 0.4):
            G.poly([(t * 0.9 - 0.05, -t * 0.9 - 0.05), (t * 0.9 - 0.4, -t * 0.9 - 0.25), (t * 0.9 + 0.05, -t * 0.9 + 0.05)])
        giot(G, 0.45, 0.45, 0.3, mau=NGHE)
    elif id_ == "moc_hut_nhua":
        la(G, -0.6, 0.6, -0.8, 1.4)
        giot(G, 0.45, 0.35, 0.32, mau=SON)
    elif id_ == "moc_re_troi":
        for a in (-0.6, 0, 0.6):
            G.net([(a * 0.5, -0.8), (a * 0.8, 0.0), (a * 0.3 + 0.2, 0.4), (a * 0.9, 0.8)], 0.14, 0.05, muot_n=4)
        G.vong(0, 0.1, 0.5, 0.09)
    elif id_ == "hoa_lua_thieu":
        lua(G, 0, 0.1, 0.95)
    elif id_ == "hoa_hoa_khi":
        lua(G, -0.15, 0.2, 0.75)
        G.poly([(0.55, -0.8), (0.85, -0.4), (0.65, -0.4), (0.65, 0.2), (0.45, 0.2), (0.45, -0.4), (0.25, -0.4)], NGHE)
    elif id_ == "hoa_sat_nung":
        G.poly([(-0.6, 0.1), (0.6, 0.1), (0.7, 0.55), (-0.7, 0.55)], SON)
        G.poly([(-0.35, 0.18), (0.35, 0.18), (0.4, 0.45), (-0.4, 0.45)], NGHE)
        lua(G, 0, -0.3, 0.45)
    elif id_ == "hoa_chim_lac":
        chim(G, -0.1, 0.05, 0.85)
        lua(G, -0.62, 0.45, 0.3)
    elif id_ == "hoa_lua_lan":
        G.poly(sao_poly(0, 0, 8, 0.85, 0.4), NGHE)
        G.tron(0, 0, 0.28)
    elif id_ == "tho_khien_dat":
        khien(G, 0, 0, 0.95)
        nui(G, 0, 0.12, 0.4, mau=NGHE)
    elif id_ == "tho_da_dong":
        khien(G, 0, 0, 0.95, mau=NGHE)
        G.vong(0, -0.05, 0.4, 0.09)
        G.tron(0, -0.05, 0.12)
    elif id_ == "tho_nui_vung":
        nui(G, 0, 0.15, 0.95)
        G.poly([(-0.85, 0.55), (0.85, 0.55), (0.85, 0.72), (-0.85, 0.72)], NGHE)
    elif id_ == "tho_rua_vang":
        rua(G, -0.05, 0.05, 1.05)
    elif id_ == "tho_rung_dat":
        for r in (0.35, 0.62, 0.86):
            G.vong(0, 0.25, r, 0.09, a0=3.4, a1=6.0)
        G.net([(-0.25, 0.75), (0, 0.35), (0.2, 0.6), (0.4, 0.25)], 0.1)
    elif id_ == "tr_toc_danh":
        for y in (-0.15, 0.35):
            G.net([(-0.55, y + 0.3), (0, y - 0.2), (0.55, y + 0.3)], 0.17)
    elif id_ == "tr_chi_mang":
        G.vong(0, 0, 0.55, 0.12)
        for a in (0, 1.57, 3.14, 4.71):
            G.net([(math.cos(a) * 0.35, math.sin(a) * 0.35), (math.cos(a) * 0.9, math.sin(a) * 0.9)], 0.12)
        G.tron(0, 0, 0.16, SON)
    elif id_ == "tr_buoc_nhanh":
        chan(G, 0.2, 0.15, 1.1)
        for y in (-0.2, 0.1, 0.4):
            G.net([(-0.9, y), (-0.45, y)], 0.07)
    elif id_ == "tr_hoi_rong":
        G.net(xoan(0.05, 0.05, 0.75, 1.6, 40, goc=2.0), 0.17, 0.05)
        G.tron(0.42, -0.45, 0.12, NGHE)
    elif id_ == "tr_tram_yeu":
        riu(G, 0, 0, 1.0)
    # Song Kỹ
    elif id_ == "sk_kim_thuy":
        for x, y in ((-0.45, -0.3), (0.05, -0.55), (0.5, -0.2), (-0.2, 0.35), (0.3, 0.45)):
            G.poly([(x, y - 0.32), (x + 0.1, y), (x, y + 0.12), (x - 0.1, y)], GIAY_TOI)
    elif id_ == "sk_thuy_moc":
        song(G, 0.45, n=2, w=0.1)
        for x in (-0.4, 0.0, 0.4):
            G.net([(x, 0.4), (x - 0.15, 0.05), (x, -0.3)], 0.1)
        la(G, 0, -0.3, -2.3, 0.5)
        la(G, 0, -0.3, -0.8, 0.5)
    elif id_ == "sk_moc_hoa":
        G.net([(0, 0.85), (0, -0.05)], 0.16)
        lua(G, 0, -0.25, 0.6)
        la(G, 0.05, 0.4, -0.5, 0.45)
    elif id_ == "sk_hoa_tho":
        G.poly(muot([(-0.8, 0.4), (-0.3, 0.2), (0.3, 0.25), (0.8, 0.45), (0.5, 0.7), (-0.5, 0.7)], 3, kin=True), SON)
        lua(G, 0, -0.1, 0.55)
    elif id_ == "sk_tho_kim":
        G.poly(sao_poly(0, 0, 14, 0.85, 0.45), NGHE)
        G.tron(0, 0, 0.3)
    elif id_ in ("kim", "thuy", "moc", "hoa", "tho", "tr"):
        ky_hieu_hanh(G, id_, 0, 0, 1.0)
    return G


def ky_hieu_hanh(G, hanh, x, y, s):
    if hanh == "kim":
        G.vong(x, y, 0.55 * s, 0.2 * s)
        G.tron(x, y, 0.16 * s)
    elif hanh == "thuy":
        for dy in (-0.35, 0.0, 0.35):
            song(G, y + dy * s, x - 0.7 * s, x + 0.7 * s, 0.12 * s, 0.13 * s)
    elif hanh == "moc":
        la(G, x - 0.45 * s, y + 0.55 * s, -0.9, 1.25 * s)
    elif hanh == "hoa":
        lua(G, x, y + 0.15 * s, 0.9 * s, mau=TRANG, loi=TRANG)
    elif hanh == "tho":
        nui(G, x, y + 0.1 * s, 0.85 * s)
    else:
        G.poly(sao_poly(x, y, 8, 0.75 * s, 0.32 * s))


# ---------------------------------------------------------------- Thần khí M1 + hồi máu

def _gl_them(id_):
    G = Glyph()
    if id_ == "tk_trong_dong":
        G.poly(sao_poly(0, 0, 14, 0.8, 0.36), NGHE)
        G.vong(0, 0, 0.93, 0.08)
        G.tron(0, 0, 0.2)
    elif id_ == "tk_vay_rong":
        # vảy rồng xếp lớp (hàng dưới vẽ trước, hàng trên đè lên): mỗi vảy cạnh trên thẳng, đáy nhọn như lá chắn
        s = 0.36
        for (x, y) in ((-0.62, 0.28), (0.0, 0.28), (0.62, 0.28), (-0.31, -0.3), (0.31, -0.3)):
            pts = [(x - s, y - s * 0.55), (x + s, y - s * 0.55), (x + s * 0.95, y + s * 0.15), (x + s * 0.5, y + s * 0.75),
                   (x, y + s * 1.05), (x - s * 0.5, y + s * 0.75), (x - s * 0.95, y + s * 0.15)]
            G.poly(muot(pts, 2, kin=True), CHAM_SANG)
            G.net([(x - s * 0.45, y + s * 0.05), (x, y + s * 0.55), (x + s * 0.45, y + s * 0.05)], 0.06)
    elif id_ == "tk_chieng_dong":
        # chiêng đồng treo dây: mặt chiêng nghệ có núm giữa (khác Trống Đồng: không sao), hai vòng gờ, dây treo + dùi
        G.net([(-0.42, -0.62), (0.0, -0.95), (0.42, -0.62)], 0.07)
        G.tron(0, 0.08, 0.72, NGHE)
        G.vong(0, 0.08, 0.5, 0.07)
        G.tron(0, 0.08, 0.24, GIAY)
        G.vong(0, 0.08, 0.24, 0.06)
        for a in (-2.6, -2.0, -1.4):
            G.net([(math.cos(a) * 0.82, 0.08 + math.sin(a) * 0.82), (math.cos(a) * 0.97, 0.08 + math.sin(a) * 0.97)], 0.06)
        G.net([(0.55, 0.85), (0.95, 0.35)], 0.09)
        G.tron(0.95, 0.35, 0.1)
    elif id_ == "tk_long_chim_lac":
        # lông chim Lạc dài cong (mũ lông Long Quân): phiến lông giấy, sống lông nghệ, khía đục, ngọn nghệ
        pts = [(-0.55 + 1.15 * t, 0.75 - 1.55 * t + 0.35 * math.sin(math.pi * t)) for t in [i / 12 for i in range(13)]]
        G.poly(net_poly(pts, 0, wfn=lambda t: 0.5 * math.sin(math.pi * min(1.0, t * 1.08)) ** 0.7 + 0.03))
        G.net(pts[:11], 0.07, 0.04, mau=NGHE)
        for t in (0.3, 0.5, 0.7):
            i = int(t * 12)
            x, y = pts[i]
            G.net([(x, y), (x + 0.22, y + 0.12)], 0.05, mau=GIAY_TOI)
        G.poly([(pts[10][0] - 0.08, pts[10][1]), (pts[12][0] + 0.06, pts[12][1] - 0.06), (pts[10][0] + 0.12, pts[10][1] + 0.04)], NGHE)
    elif id_ == "tk_ngoc_bien":
        # ngọc trai trong vỏ sò mở: vỏ dưới giấy ố gân quạt, ngọc trắng điệp có chấm sáng, sóng dưới
        G.poly(muot([(-0.8, 0.15), (-0.55, 0.62), (0.0, 0.78), (0.55, 0.62), (0.8, 0.15)], 3, kin=True), GIAY_TOI)
        G.poly(muot([(-0.75, 0.0), (-0.5, -0.5), (0.0, -0.68), (0.5, -0.5), (0.75, 0.0), (0.0, -0.12)], 3, kin=True), GIAY_TOI)
        G.tron(0, 0.16, 0.3)
        G.tron(-0.09, 0.07, 0.07, NGHE)
        song(G, 0.92, -0.55, 0.55, 0.06, 0.07, n=2)
    elif id_ == "lao_dong":
        lao(G, 0, 0, -math.pi / 4, 1.85, 0.13)
    elif id_ == "no_dong":
        # nỏ đồng Âu Lạc: thân gỗ dọc, cánh cung nghệ cong, dây giấy, tên mũi nghệ
        G.net([(0.0, 0.85), (0.0, -0.25)], 0.17, mau=GIAY_TOI)
        G.net([(-0.8, 0.05), (-0.45, -0.32), (0.0, -0.42), (0.45, -0.32), (0.8, 0.05)], 0.16, mau=NGHE, muot_n=4)
        G.net([(-0.8, 0.05), (0.0, 0.32), (0.8, 0.05)], 0.05)
        lao(G, 0.0, -0.18, -math.pi / 2, 1.25, 0.08)
        G.poly([(-0.14, 0.42), (0.14, 0.42), (0.14, 0.6), (-0.14, 0.6)], NGHE)
    elif id_ == "riu_xeo":
        # Rìu Xéo (M3): cán gỗ chéo, họng đồng, lưỡi hia lệch nghệ — sừng dưới quặp về cán (cùng hình kg_riu)
        G.net([(-0.62, 0.86), (0.08, -0.62)], 0.15, mau=GIAY_TOI)
        G.poly([(-0.06, -0.78), (0.24, -0.66), (0.08, -0.3), (-0.2, -0.42)], NGHE)
        G.poly(muot([(0.18, -0.7), (0.5, -0.86), (0.86, -0.62), (0.92, -0.12), (0.72, 0.32), (0.42, 0.44), (0.5, 0.18), (0.38, -0.12),
                     (0.12, -0.36)], 3, kin=True), NGHE)
        G.net([(0.78, -0.6), (0.82, -0.12), (0.62, 0.24)], 0.05, mau=GIAY_TOI)
    elif id_ == "long_chau":
        # Long Châu (M4): ngọc nước chàm sáng xoáy giấy trong vuốt đồng ba móng, cán ngắn (cùng hình kg_long_chau)
        G.net([(0.0, 0.9), (0.0, 0.3)], 0.15, mau=GIAY_TOI)
        G.poly([(-0.2, 0.36), (0.2, 0.36), (0.26, 0.04), (-0.26, 0.04)], NGHE)
        G.tron(0.0, -0.36, 0.42, CHAM_SANG)
        G.net(xoan(0.0, -0.36, 0.3, 1.5, 26), 0.06, 0.03)
        G.tron(-0.15, -0.53, 0.07)
        for s_ in (-1, 1):
            G.net([(s_ * 0.18, 0.06), (s_ * 0.5, -0.12), (s_ * 0.52, -0.5), (s_ * 0.3, -0.78)], 0.11, 0.05, mau=NGHE, muot_n=3)
    elif id_ == "hoi_mau":
        tim(G, 0, 0.12, 0.85, mau=SON)
        G.net([(0.0, -0.32), (0.0, 0.38)], 0.16)
        G.net([(-0.35, 0.03), (0.35, 0.03)], 0.16)
    return G


def _in_glyph(tr, G, cx, cy, s, vien=0.075):
    U = lambda p: (cx + p[0] * s, cy + p[1] * s)
    bb = (cx - s * 1.3, cy - s * 1.3, cx + s * 1.3, cy + s * 1.3)
    e = vien

    def ink(v):
        for op in G.ops:
            if op[0] == "net":
                _, pts, w0, w1, mau, mn = op
                P = muot(pts, mn) if mn else pts
                v.net([U(p) for p in P], (w0 + 2 * e) * s, (w1 + 2 * e) * s)
                for p in (P[0], P[-1]):
                    v.tron(*U(p), (max(w0, w1) / 2 + e) * s * 0.9)
            else:
                P = [U(p) for p in op[1]]
                v.poly(P)
                v.duong(P + [P[0]], 2 * e * s)
    m, x0, y0 = tr.mat_na(ink, bb)
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.3)
    colors = []
    for op in G.ops:
        c = op[4] if op[0] == "net" else op[2]
        if c not in colors:
            colors.append(c)
    for c in colors:
        def f(v, c=c):
            for op in G.ops:
                if op[0] == "net" and op[4] == c:
                    _, pts, w0, w1, mau, mn = op
                    v.net([U(p) for p in (muot(pts, mn) if mn else pts)], w0 * s, w1 * s)
                elif op[0] == "poly" and op[2] == c:
                    v.poly([U(p) for p in op[1]])
        m, x0, y0 = tr.mat_na(f, bb)
        tr.phu(m, x0, y0, c, 1.0)


def bieu_tuong(tr, id_, hanh, bac, cx, cy, r, hanh2=None, dia=None, quang=True):
    """bac: thuong | quy | than. hanh2: Song Kỹ (đĩa chia đôi). dia: màu đĩa riêng (Thần khí = nhũ)."""
    if bac == "than" and quang:
        tr.quang(cx, cy, r * 1.36, NGHE, a=0.42, kieu="phu", mu=2.2)

    def vanh(v):
        v.tron(cx, cy, r * 1.08)
        if bac == "than":
            n = 28
            for i in range(n):
                a0, a1, a2 = i / n * 6.2832, (i + 0.5) / n * 6.2832, (i + 1) / n * 6.2832
                v.poly([(cx + math.cos(a0) * r * 1.05, cy + math.sin(a0) * r * 1.05), (cx + math.cos(a1) * r * 1.24, cy + math.sin(a1) * r * 1.24),
                        (cx + math.cos(a2) * r * 1.05, cy + math.sin(a2) * r * 1.05)])
    m, x0, y0 = tr.mat_na(vanh, (cx - r * 1.4, cy - r * 1.4, cx + r * 1.4, cy + r * 1.4))
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.5)
    if bac in ("quy", "than"):
        m, x0, y0 = tr.mat_na(lambda v: v.vong(cx, cy, r * 1.0, r * 0.07), (cx - r * 1.4, cy - r * 1.4, cx + r * 1.4, cy + r * 1.4))
        tr.phu(m, x0, y0, NGHE if bac == "than" else "#5F93A8", 1.0)
    c1 = dia or HANH[hanh]
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, r * 0.92), (cx - r, cy - r, cx + r, cy + r))
    tr.phu(m, x0, y0, c1, 1.0)
    if hanh2:
        def nua(v):
            v.poly([(cx + math.cos(a) * r * 0.92, cy + math.sin(a) * r * 0.92) for a in [math.pi * 0.25 + i / 30 * math.pi for i in range(31)]])
        m2, x2, y2 = tr.mat_na(nua, (cx - r, cy - r, cx + r, cy + r))
        tr.phu(m2, x2, y2, HANH[hanh2], 1.0)
    tr.nhan(m, x0, y0, "#B9A882", 0.35, van=1.0)
    if dia == NHU:
        rnd = random.Random(int(cx * 3 + cy) + len(id_))

        def hat(v):
            for _ in range(int(r * 0.9)):
                a = rnd.uniform(0, 6.283)
                d = r * 0.88 * math.sqrt(rnd.random())
                x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
                q = rnd.uniform(0.02, 0.05) * r
                v.poly([(x - q, y), (x, y - q * 0.35), (x + q, y), (x, y + q * 0.35)])
                v.poly([(x, y - q), (x + q * 0.35, y), (x, y + q), (x - q * 0.35, y)])
        mh, xh, yh = tr.mat_na(hat, (cx - r, cy - r, cx + r, cy + r))
        tr.phu(mh, xh, yh, NHU_SANG, 0.95)

    def chi(v):
        v.vong(cx, cy, r * 0.8, r * 0.03)
        for i in range(24):
            a = i / 24 * 6.2832
            v.tron(cx + math.cos(a) * r * 0.86, cy + math.sin(a) * r * 0.86, r * 0.022)
    m, x0, y0 = tr.mat_na(chi, (cx - r, cy - r, cx + r, cy + r))
    tr.phu(m, x0, y0, TRANG, 0.55)
    G = _gl(id_)
    if not G.ops:
        G = _gl_them(id_)
    _in_glyph(tr, G, cx, cy, r * 0.56)


DANH_SACH = [
    ("kim_da_tia", "kim", "thuong"), ("kim_ban_cheo", "kim", "thuong"), ("kim_ban_nguoc", "kim", "thuong"),
    ("kim_xuyen_giap", "kim", "quy"), ("kim_lien_xa", "kim", "quy"),
    ("thuy_song_cham", "thuy", "thuong"), ("thuy_ne_don", "thuy", "thuong"), ("thuy_nay_tuong", "thuy", "quy"),
    ("thuy_ran_nuoc", "thuy", "quy"), ("thuy_nuoc_xoay", "thuy", "quy"),
    ("moc_hoi_xuan", "moc", "thuong"), ("moc_mau_cay", "moc", "thuong"), ("moc_gai_doc", "moc", "thuong"),
    ("moc_hut_nhua", "moc", "quy"), ("moc_re_troi", "moc", "quy"),
    ("hoa_lua_thieu", "hoa", "thuong"), ("hoa_hoa_khi", "hoa", "thuong"), ("hoa_sat_nung", "hoa", "quy"),
    ("hoa_chim_lac", "hoa", "quy"), ("hoa_lua_lan", "hoa", "quy"),
    ("tho_khien_dat", "tho", "thuong"), ("tho_da_dong", "tho", "thuong"), ("tho_nui_vung", "tho", "thuong"),
    ("tho_rua_vang", "tho", "quy"), ("tho_rung_dat", "tho", "quy"),
    ("tr_toc_danh", "tr", "thuong"), ("tr_chi_mang", "tr", "thuong"), ("tr_buoc_nhanh", "tr", "thuong"),
    ("tr_hoi_rong", "tr", "thuong"), ("tr_tram_yeu", "tr", "quy"),
    ("sk_kim_thuy", "kim", "than"), ("sk_thuy_moc", "thuy", "than"), ("sk_moc_hoa", "moc", "than"),
    ("sk_hoa_tho", "hoa", "than"), ("sk_tho_kim", "tho", "than"),
    ("tk_trong_dong", "tr", "than"), ("tk_vay_rong", "tr", "than"),
    ("tk_chieng_dong", "tr", "than"), ("tk_long_chim_lac", "tr", "than"), ("tk_ngoc_bien", "tr", "than"),
]
SONG_KY_H2 = {"sk_kim_thuy": "thuy", "sk_thuy_moc": "moc", "sk_moc_hoa": "hoa", "sk_hoa_tho": "tho", "sk_tho_kim": "kim"}
# M2 (08 §1): đủ 30 kỹ năng + 5 Song Kỹ + 5 Thần khí (M1 có 22 ô; M2 thêm 10 Mộc/Thổ, 5 Song Kỹ, 3 Thần khí — luồng D).
DA_VE = [i for (i, _, _) in DANH_SACH]
VU_KHI = [("lao_dong", "Lao Đồng"), ("no_dong", "Nỏ Đồng"), ("riu_xeo", "Rìu Xéo"), ("long_chau", "Long Châu")]   # Lò Đúc M2 (05 §4.3); Rìu Xéo M3, Long Châu M4 (ô thêm cuối)
O = 128


def o_bieu_tuong(id_, hanh, bac, quang=True) -> np.ndarray:
    dia = NHU if id_.startswith("tk_") else None
    return KK.khung(O, O, lambda t: bieu_tuong(t, id_, hanh, bac, O / 2, O / 2, 46, hanh2=SONG_KY_H2.get(id_), dia=dia, quang=quang), seed=7)


def _hanh_nho(tr, h):
    cx = cy = 32
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, 28), (0, 0, 64, 64))
    tr.phu(m, x0, y0, MUC, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, 23), (0, 0, 64, 64))
    tr.phu(m, x0, y0, HANH[h], 1.0)
    G = Glyph()
    ky_hieu_hanh(G, h, 0, 0, 1.0)
    _in_glyph(tr, G, cx, cy, 14.5, vien=0.12)


def sinh() -> list:
    o = []
    bac_ = {}
    for (i, h, b) in DANH_SACH:
        o.append(o_bieu_tuong(i, h, b))
        bac_[i] = b
    to = KK.to(o, 8)
    chung.luu(to, "ui/bieu_tuong_ky_nang.png")
    chi_so = {i: n for n, (i, _, _) in enumerate(DANH_SACH)}
    chung.dang_ky("ui/bieu_tuong_ky_nang.png", khung=[O, O], khung_px=[O, O], ti_le=1.0 / K, cot=8, hang=5, chi_so=chi_so, da_ve=DA_VE, bac=bac_,
                  ghi_chu="HD khắc gỗ (bang_bieu_tuong.png): ô i ở (i % 8, i // 8) × 128 px, vẽ ở 32 px logic (scale 0,25). Vành theo bậc: "
                          "Thường mực · Quý vòng chàm · Thần vòng nghệ + răng cưa; Thần khí đĩa nhũ. M2: đủ 40 ô")
    vk = [KK.khung(O, O, lambda t, i=i: bieu_tuong(t, i, "tr", "thuong", O / 2, O / 2, 46, dia=GIAY_TOI), seed=10) for i, _ in VU_KHI]
    tvk = KK.to(vk, len(vk))
    chung.luu(tvk, "ui/bieu_tuong_vu_khi.png")
    chung.dang_ky("ui/bieu_tuong_vu_khi.png", khung=[O, O], khung_px=[O, O], ti_le=1.0 / K, cot=len(vk), hang=1,
                  thu_tu=[i for i, _ in VU_KHI],
                  ghi_chu="biểu tượng vũ khí (Lò Đúc, chọn vũ khí trước lượt 05 §4.3): đĩa giấy ố vành mực + hình đồng nghệ; ô i = thu_tu[i]")
    hanh = [KK.khung(64, 64, lambda t, h=h: _hanh_nho(t, h), seed=9) for h in ("kim", "thuy", "moc", "hoa", "tho", "tr")]
    th = KK.to(hanh, 6)
    chung.luu(th, "ui/bieu_tuong_hanh.png")
    chung.dang_ky("ui/bieu_tuong_hanh.png", khung=[64, 64], khung_px=[64, 64], ti_le=1.0 / K, cot=6, hang=1,
                  thu_tu=["kim", "thuy", "moc", "hoa", "tho", "tr"], ghi_chu="ký hiệu hành trên đĩa màu viền mực (dòng chân thẻ, 16 px logic)")
    hm = KK.khung(O, O, lambda t: bieu_tuong(t, "hoi_mau", "tr", "thuong", O / 2, O / 2, 46), seed=8)
    chung.luu(hm, "ui/bieu_tuong_hoi_mau.png")
    chung.dang_ky("ui/bieu_tuong_hoi_mau.png", khung=[O, O], khung_px=[O, O], ti_le=1.0 / K, cot=1, hang=1,
                  ghi_chu="thẻ 'Hồi máu' ở Miếu — cùng luật biểu tượng kỹ năng (đĩa trung tính, tim son); thay fx/the_hoi_mau.png")
    return [("ui/bieu_tuong_ky_nang.png", to), ("ui/bieu_tuong_hanh.png", th), ("ui/bieu_tuong_hoi_mau.png", hm), ("ui/bieu_tuong_vu_khi.png", tvk)]


def main() -> int:
    muc = sinh()
    chung.ghi_khung_json()
    from PIL import Image
    im = Image.fromarray(muc[0][1], "RGBA")
    bg = Image.fromarray(KK.nen(im.width, im.height + 80, "giay"), "RGBA")
    bg.alpha_composite(im)
    bg.alpha_composite(Image.fromarray(muc[1][1], "RGBA"), (0, im.height + 8))
    bg.alpha_composite(Image.fromarray(muc[2][1], "RGBA").resize((64, 64), Image.LANCZOS), (400, im.height + 8))
    p = chung.luu_out(bg, "kgd_bieu_tuong.png")
    print(p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
