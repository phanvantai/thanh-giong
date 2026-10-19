#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Giao diện HD kiểu khắc gỗ (luồng D2): theo mockup_tran.png (khung HUD) và mockup_the.png (thẻ 3 bậc, nút Đổi thẻ),
thêm bánh xe Ngũ hành, dấu triện, nhũ vàng bậc Thần. Không có chữ trong ảnh (chữ do F vẽ bằng Be Vietnam Pro / phông số viền,
05 §8, để dịch được). Port từ `bao-cao/phong-cach/khac-go-muc/sinh/giao_dien.py`, `mockup_the.py` (lõi chung kg_khac / kg_mau).

Xuất godot/assets/ui/ (×4, `ti_le` 0,25; khung = px texture; vùng `_px` trong khung):
  the_ky_nang.png      thẻ chọn kỹ năng 880 × 312 / khung (thẻ 220 × 72 logic + 6 px trên cho nhãn bậc): hàng thuong, quy, than, than_lap_lanh
  hud_dai.png          dải HUD trên (xà mực mép răng cưa Đông Sơn, chỉ kép + vòng): 1440 × 176, cắt theo bề ngang màn
  thanh.png            khung thanh 9-slice + ruột son (máu) / chàm (Long Khí) / son tối (máu trùm) + mốc pha nghệ
  hud.png              biểu tượng HUD 128 × 128: rong_nho, chuong_1, tim, long_khi
  tien.png             48 × 48: vo_so (ốc tiền), ngoc_trai
  nut_nho.png          nút con dấu tròn 96 × 96: banh_rang, ba_vach, quay_lai, dong, cham_do
  nut.png              nút chữ nhật 9-slice (viền mực, lòng giấy): thuong, nhan + biểu tượng quay (Đổi thẻ)
  bang_tieu_de.png     dải tiêu đề 9-slice (gạch nghệ + thoi hai đầu)
  khung_9.png          khung 9-slice 96 × 96: thuong (mực), quy (chàm), than (nghệ + răng cưa + nhũ)
  num_can.png          núm cần điều khiển 64 × 64
  banh_xe_ngu_hanh.png bánh xe Ngũ hành 512 × 512: khung 0 nền, 1–5 lớp sáng từng hành (kim, thuy, moc, hoa, tho)
  dau_trien.png        dấu triện son 256 × 256: vuong (chim Lạc), tron (sao 14 cánh)
  tia_nen.png          tia nghệ toả (nền màn chọn thẻ, in cộng alpha thấp) 512 × 512
Chạy: python3 tools/sinh_hinh/kgd_giao_dien.py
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
import kgd_bieu_tuong as BT  # noqa: E402
import kgd_dao_cu as D  # noqa: E402
from kg_hinh import Hinh  # noqa: E402
from kg_khac import Bien, K, cung, muot, rang_cua, run, sao_poly, tron, vong_tiep_tuyen, xoan  # noqa: E402
from kg_mau import (BAC, CHAM, GIAY, GIAY_TOI, HANH, LUC, MUC, NGHE, NGHE_NHAT, NHU, NHU_SANG, SON, THO, TRANG)  # noqa: E402

TI = 1.0 / K
CHI = "#8C7A58"      # chỉ giấy ố in mỏng (giấy × mực pha) — mockup
LONG_GIAY = "#CDB98C"


def _phu(tr, fn, bb, mau, a=1.0, mep=0.0):
    m, x0, y0 = tr.mat_na(fn, bb)
    tr.phu(m, x0, y0, mau, a, mep=mep)
    return m, x0, y0


# ---------------------------------------------------------------- thẻ kỹ năng

THE_W, THE_H, THE_TREN = 880, 288, 24


def the(tr, bac: str, lap_lanh: int = 0):
    """Khung thẻ (không biểu tượng, không chữ): viền mực, viền màu bậc, chỉ mực, lòng giấy vân gỗ; Quý: vòng góc;
    Thần: răng cưa + vòng góc + vành NHŨ lấp lánh (lap_lanh = biến thể hạt). Nhãn bậc mộc nhỏ góc trên-phải (trống chữ)."""
    x, y, w, h = 0, THE_TREN, THE_W, THE_H
    box = run([(x + 2, y + 2), (x + w - 2, y + 2), (x + w - 2, y + h - 2), (x + 2, y + h - 2)], 1.6, 9, 3)
    _phu(tr, lambda v: v.poly(box), (0, 0, THE_W, THE_TREN + THE_H), MUC, 1.0, mep=0.4)
    inner = run([(x + 10, y + 10), (x + w - 10, y + 10), (x + w - 10, y + h - 10), (x + 10, y + h - 10)], 1.0, 9, 4)
    vien = {"thuong": "#9C8A62", "quy": "#4F86A0", "than": NHU}[bac]
    _phu(tr, lambda v: v.poly(inner), (0, 0, THE_W, THE_TREN + THE_H), vien, 1.0)
    if bac == "than":
        rnd = random.Random(17 + lap_lanh * 31)

        def hat(v):
            for _ in range(160):
                side = rnd.random()
                if side < 0.5:
                    px, py = rnd.uniform(12, w - 12), y + (rnd.uniform(11, 21) if side < 0.25 else rnd.uniform(h - 21, h - 11))
                else:
                    px, py = (rnd.uniform(11, 21) if side < 0.75 else rnd.uniform(w - 21, w - 11)), y + rnd.uniform(12, h - 12)
                q = rnd.uniform(1.6, 3.6)
                v.poly([(px - q, py), (px, py - q * 0.35), (px + q, py), (px, py + q * 0.35)])
                v.poly([(px, py - q), (px + q * 0.35, py), (px, py + q), (px - q * 0.35, py)])
        _phu(tr, hat, (0, 0, THE_W, THE_TREN + THE_H), NHU_SANG, 0.95)
    inner2 = run([(x + 22, y + 22), (x + w - 22, y + 22), (x + w - 22, y + h - 22), (x + 22, y + h - 22)], 1.0, 9, 5)
    _phu(tr, lambda v: v.poly(inner2), (0, 0, THE_W, THE_TREN + THE_H), MUC, 1.0)
    inner3 = [(x + 27, y + 27), (x + w - 27, y + 27), (x + w - 27, y + h - 27), (x + 27, y + h - 27)]
    m, x0, y0 = _phu(tr, lambda v: v.poly(inner3), (0, 0, THE_W, THE_TREN + THE_H), GIAY, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.35, van=1.0)

    def trang_tri(v):
        if bac == "than":
            for yy, up in ((y + 16, False), (y + h - 16, True)):
                xx = x + 40
                while xx < x + w - 40:
                    v.poly([(xx, yy), (xx + 22, yy), (xx + 11, yy + (-9 if up else 9))])
                    xx += 30
        if bac in ("quy", "than"):
            for cx_, cy_ in ((x + 16, y + 16), (x + w - 16, y + 16), (x + 16, y + h - 16), (x + w - 16, y + h - 16)):
                v.tron(cx_, cy_, 13)
                v.tron(cx_, cy_, 7, 0)
                v.tron(cx_, cy_, 3)
    _phu(tr, trang_tri, (0, 0, THE_W, THE_TREN + THE_H), MUC, 1.0)
    # nhãn bậc (mộc nhỏ, chữ do F viết)
    tw = {"thuong": 150, "quy": 96, "than": 112}[bac]
    mau_nhan = {"thuong": "#6D5F45", "quy": CHAM, "than": SON}[bac]
    px, py = x + w - 46 - tw, 2
    _phu(tr, lambda v: v.poly(run([(px, py), (px + tw, py - 0), (px + tw + 2, py + 46), (px - 2, py + 48)], 1.2, 6, 7)),
         (0, 0, THE_W, THE_TREN + THE_H), mau_nhan, 1.0, mep=0.5)
    return {"o_nhan_px": [px, py, tw, 48]}


# ---------------------------------------------------------------- HUD

HUD_W, HUD_H = 1440, 176


def dai_hud(tr):
    """Dải trên: xà mực + mép răng cưa (tai thỏ chìm vào nền mực). Đáy răng cưa ở y = HUD_H."""
    W = HUD_W
    yb = HUD_H - 16

    def f(v):
        v.chu_nhat(-10, -10, W + 10, yb)
        rang_cua(v, -10, yb - 1, W + 10, 16, 26, up=False)
        v.duong([(0, yb - 14), (W, yb - 14)], 2.2, 0)
        for i in range(int(W / 52) + 1):
            xx = 26 + i * 52
            v.vong(xx, yb - 30, 6.5, 2.0, 0)
            v.tron(xx, yb - 30, 2.0, 0)
        v.duong([(0, yb - 46), (W, yb - 46)], 2.0, 0)
    m, x0, y0 = tr.mat_na(f, (0, 0, W, HUD_H))
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.3)


def thanh_khung(tr, w, h):
    """Khung thanh 9-slice: mực mép run + chỉ giấy ố, lòng trống (trong suốt) để ruột hiện qua."""
    x, y = 12, 12
    iw, ih = w - 24, h - 24
    _phu(tr, lambda v: v.poly(run([(x - 6, y - 6), (x + iw + 6, y - 6), (x + iw + 6, y + ih + 6), (x - 6, y + ih + 6)], 0.8, 8, 2)),
         (0, 0, w, h), MUC, 1.0, mep=0.3)

    def chi(v):
        v.chu_nhat(x - 3, y - 3, x + iw + 3, y + ih + 3)
        v.chu_nhat(x - 0.5, y - 0.5, x + iw + 0.5, y + ih + 0.5, 0)
    _phu(tr, chi, (0, 0, w, h), CHI, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.chu_nhat(x, y, x + iw, y + ih), (0, 0, w, h))
    tr.xoa(m, x0, y0, 1.0)
    # lòng tối (nền thanh rỗng) in mực 85% để ruột rỗng đọc được
    tr.phu(m, x0, y0, "#2A231C", 0.9)


def thanh_ruot(tr, w, h, mau):
    """Ruột thanh lát ngang: màu in vân gỗ + nét đục sáng trên đỉnh."""
    m, x0, y0 = tr.mat_na(lambda v: v.chu_nhat(0, 0, w, h), (0, 0, w, h))
    tr.phu(m, x0, y0, mau, 1.0)
    tr.nhan(m, x0, y0, "#C9B98F", 0.25, van=1.0)
    _phu(tr, lambda v: v.net([(-4, h * 0.28), (w + 4, h * 0.28)], h * 0.16, h * 0.16), (0, 0, w, h), TRANG, 0.45)


def tim(tr, cx, cy, r):
    pts = []
    for i in range(40):
        t = i / 40 * 6.2832
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((cx + x * r / 17, cy + y * r / 17))
    big = [(cx + (x - cx) * 1.25, cy + (y - cy) * 1.25 + 1) for x, y in pts]
    bb = (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2)
    _phu(tr, lambda v: v.poly(big), bb, MUC, 1.0)
    m, x0, y0 = _phu(tr, lambda v: v.poly(pts), bb, SON, 1.0)
    tr.nhan(m, x0, y0, "#C9B98F", 0.2, van=1.0)
    _phu(tr, lambda v: v.net(cung(cx - r * 0.45, cy - r * 0.3, r * 0.3, 3.4, 4.6, 6), r * 0.13, r * 0.05), bb, TRANG, 0.9)


def rong_nho(tr, cx, cy, r, mau=CHAM):
    """Biểu tượng Long Khí: đĩa chàm viền mực, xoắn mây trắng."""
    bb = (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2)
    _phu(tr, lambda v: v.tron(cx, cy, r * 1.18), bb, MUC, 1.0)
    m, x0, y0 = _phu(tr, lambda v: v.tron(cx, cy, r), bb, mau, 1.0)
    tr.nhan(m, x0, y0, "#C9B98F", 0.2, van=1.0)
    _phu(tr, lambda v: v.net(xoan(cx + r * 0.05, cy + r * 0.05, r * 0.72, 1.6, 30, goc=2.2), r * 0.16), bb, TRANG, 1.0)


def dau_rong(tr, cx, cy, s):
    """Đầu rồng nhỏ (cạnh '×2' khi Long Khí đầy): bóng mực, bờm chàm, mắt khắc trắng."""
    T = Bien(cx, cy, s)
    H = Hinh(T, 0.9)
    head = [(-9, 4), (-8, -2), (-3, -6), (4, -6), (10, -3), (13, 1), (8, 3), (2, 5), (-4, 7)]
    H.phan(muot(head, 3, kin=True), CHAM)
    H.khoi([(10, -3), (16, -1), (13, 1)])
    for i in range(4):
        H.net([(-6 + i * 3, -5), (-9 + i * 3, -11)], 1.4, 0.3)
    H.phan(tron(3.5, -2.5, 1.4, n=10), TRANG, vien=0.5)
    H.net([(4, 2.5), (11, 1.5)], 0.6)
    H.in_len(tr)


def oc_tien(tr, cx, cy, k):
    D_ = D
    from kg_hinh import Hinh as H_
    T = Bien(cx, cy, k, False, 0.3)
    H = H_(T, 0.6)
    H.phan(tron(0, 0, 3.2, 4.0), NGHE_NHAT)
    H.net([(0, -3.0), (0.4, 0), (0, 3.0)], 0.9, muot_n=3)
    for yy in (-2, -1, 0, 1, 2):
        H.net([(-0.9, yy), (0.9, yy + 0.2)], 0.3)
    H.sang_poly(tron(-1.6, -1.6, 0.8, 1.2, n=8))
    H.in_len(tr)


def ngoc_trai(tr, cx, cy, r):
    bb = (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2)
    _phu(tr, lambda v: v.tron(cx, cy, r * 1.15), bb, MUC, 1.0)
    _phu(tr, lambda v: v.tron(cx, cy, r), bb, TRANG, 1.0)
    _phu(tr, lambda v: v.tron(cx + r * 0.25, cy + r * 0.25, r * 0.55), bb, GIAY_TOI, 0.6)
    _phu(tr, lambda v: v.tron(cx - r * 0.35, cy - r * 0.35, r * 0.22), bb, "#FFFFFF", 0.9)


def nut_dau(tr, cx, cy, r, ky="≡", mau_nen=GIAY):
    """Nút con dấu tròn: vành mực răng cưa, lòng giấy vân gỗ, ký hiệu khắc mực."""
    def f(v):
        v.tron(cx, cy, r)
        for i in range(28):
            a0, a1, a2 = i / 28 * 6.2832, (i + 0.5) / 28 * 6.2832, (i + 1) / 28 * 6.2832
            v.poly([(cx + math.cos(a0) * r * 0.98, cy + math.sin(a0) * r * 0.98), (cx + math.cos(a1) * r * 1.12, cy + math.sin(a1) * r * 1.12),
                    (cx + math.cos(a2) * r * 0.98, cy + math.sin(a2) * r * 0.98)])
    bb = (cx - r * 1.3, cy - r * 1.3, cx + r * 1.3, cy + r * 1.3)
    _phu(tr, f, bb, MUC, 1.0, mep=0.4)
    m, x0, y0 = _phu(tr, lambda v: v.tron(cx, cy, r * 0.8), bb, mau_nen, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.3, van=1.0)

    def g(v):
        if ky == "≡":
            for dy in (-0.3, 0, 0.3):
                v.net([(cx - r * 0.4, cy + dy * r), (cx + r * 0.4, cy + dy * r)], r * 0.14, r * 0.12)
        elif ky == "x":
            v.net([(cx - r * 0.33, cy - r * 0.33), (cx + r * 0.33, cy + r * 0.33)], r * 0.14)
            v.net([(cx + r * 0.33, cy - r * 0.33), (cx - r * 0.33, cy + r * 0.33)], r * 0.14)
        elif ky == "<":
            v.net([(cx + r * 0.18, cy - r * 0.36), (cx - r * 0.22, cy), (cx + r * 0.18, cy + r * 0.36)], r * 0.15, r * 0.15)
        elif ky == "*":
            for i in range(8):
                a = i / 8 * 6.283
                v.net([(cx + math.cos(a) * r * 0.22, cy + math.sin(a) * r * 0.22), (cx + math.cos(a) * r * 0.5, cy + math.sin(a) * r * 0.5)],
                      r * 0.16, r * 0.1)
            v.vong(cx, cy, r * 0.26, r * 0.1)
    m, x0, y0 = tr.mat_na(g, bb)
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.25)


def cham_do(tr, cx, cy, r):
    bb = (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2)
    _phu(tr, lambda v: v.tron(cx, cy, r), bb, MUC, 1.0)
    _phu(tr, lambda v: v.tron(cx, cy, r * 0.74), bb, SON, 1.0)
    _phu(tr, lambda v: v.tron(cx - r * 0.25, cy - r * 0.25, r * 0.2), bb, TRANG, 0.85)


def nut_chu_nhat(tr, w, h, nhan=False):
    """Nút chữ nhật kiểu 'Đổi thẻ': viền mực mép run, lòng giấy vân gỗ; đang nhấn = lòng ố + dịch 4 px."""
    d = 4 if nhan else 0
    _phu(tr, lambda v: v.poly(run([(4 + d, 4 + d), (w - 4, 4 + d), (w - 4, h - 4), (4 + d, h - 4)], 1.4, 8, 9)), (0, 0, w, h), MUC, 1.0, mep=0.4)
    m, x0, y0 = _phu(tr, lambda v: v.poly([(14 + d, 14 + d), (w - 14, 14 + d), (w - 14, h - 14), (14 + d, h - 14)]), (0, 0, w, h),
                     GIAY_TOI if nhan else GIAY, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.35, van=1.0)


def ky_quay(tr, cx, cy, r):
    """Biểu tượng quay (Đổi thẻ)."""
    def f(v):
        v.net(cung(cx, cy, r, 0.6, 5.4, 20), r / 3, r / 3)
        ex, ey = cx + r * math.cos(5.4), cy + r * math.sin(5.4)
        v.poly([(ex - r * 0.5, ey - r * 0.25), (ex + r * 0.58, ey - r * 0.58), (ex + r * 0.25, ey + r * 0.5)])
    m, x0, y0 = tr.mat_na(f, (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2))
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.3)


def bang_tieu_de(tr, w, h):
    """Dải tiêu đề: nét gạch nghệ thuôn + thoi hai đầu (như 'Chọn kỹ năng' trong mockup_the). Chữ do F."""
    def ln(v):
        for xx in (60, w - 60):
            v.net([(xx - 50, h / 2), (xx + 50, h / 2)], 0, wfn=lambda t: 5 * math.sin(math.pi * t) ** 0.4)
            v.poly([(xx - 12, h / 2), (xx, h / 2 - 12), (xx + 12, h / 2), (xx, h / 2 + 12)])
        v.net([(130, h - 10), (w - 130, h - 10)], 0, wfn=lambda t: 3 * math.sin(math.pi * t) ** 0.3)
    _phu(tr, ln, (0, 0, w, h), NGHE, 1.0)


def khung_9(tr, w, bac):
    s = w
    _phu(tr, lambda v: v.poly(run([(3, 3), (s - 3, 3), (s - 3, s - 3), (3, s - 3)], 0.8, 8, 4)), (0, 0, s, s), MUC, 1.0, mep=0.3)
    vien = {"thuong": "#9C8A62", "quy": "#4F86A0", "than": NHU}[bac]
    _phu(tr, lambda v: v.poly([(9, 9), (s - 9, 9), (s - 9, s - 9), (9, s - 9)]), (0, 0, s, s), vien, 1.0)
    _phu(tr, lambda v: v.poly([(17, 17), (s - 17, 17), (s - 17, s - 17), (17, s - 17)]), (0, 0, s, s), MUC, 1.0)
    m, x0, y0 = _phu(tr, lambda v: v.poly([(21, 21), (s - 21, 21), (s - 21, s - 21), (21, s - 21)]), (0, 0, s, s), GIAY, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.35, van=1.0)
    if bac == "than":
        def rc(v):
            for k in range(4):
                xx = 28 + k * 10
                v.poly([(xx, 13), (xx + 8, 13), (xx + 4, 17)])
                v.poly([(xx, s - 13), (xx + 8, s - 13), (xx + 4, s - 17)])
        _phu(tr, rc, (0, 0, s, s), MUC, 1.0)


def num_can(tr, s):
    c = s / 2
    bb = (0, 0, s, s)
    _phu(tr, lambda v: v.tron(c, c, s * 0.45), bb, MUC, 1.0, mep=0.3)
    m, x0, y0 = _phu(tr, lambda v: v.tron(c, c, s * 0.36), bb, GIAY, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.35, van=1.0)
    _phu(tr, lambda v: v.poly(sao_poly(c, c, 8, s * 0.22, s * 0.09)), bb, MUC, 1.0)


# ---------------------------------------------------------------- bánh xe Ngũ hành, dấu triện, tia

BX = 512
THU_HANH = ["kim", "thuy", "moc", "hoa", "tho"]
# vị trí quanh vòng (chiều kim đồng hồ từ đỉnh): Hỏa → Thổ → Kim → Thủy → Mộc = vòng tương sinh
VI_TRI = {"hoa": 0, "tho": 1, "kim": 2, "thuy": 3, "moc": 4}


def _tam_hanh(h, R=176):
    i = VI_TRI[h]
    a = -math.pi / 2 + i * 2 * math.pi / 5
    return BX / 2 + math.cos(a) * R, BX / 2 + math.sin(a) * R


def banh_xe(tr, sang: str | None = None):
    """Bánh xe Ngũ hành (05 §4.5 bố cục, mockup_the): vòng mực răng cưa, 5 đĩa hành (màu mã hoá giao diện + ký hiệu khắc),
    mũi tên tương sinh theo vòng, sao năm cánh tương khắc nét mảnh, mặt trống nhỏ giữa. sang = lớp sáng (vòng nghệ + răng cưa) của một hành."""
    c = BX / 2
    bb = (0, 0, BX, BX)
    if sang:
        x, y = _tam_hanh(sang)

        def f(v):
            v.vong(x, y, 74, 9)
            for i in range(24):
                a0, a1, a2 = i / 24 * 6.283, (i + 0.5) / 24 * 6.283, (i + 1) / 24 * 6.283
                v.poly([(x + math.cos(a0) * 80, y + math.sin(a0) * 80), (x + math.cos(a1) * 92, y + math.sin(a1) * 92),
                        (x + math.cos(a2) * 80, y + math.sin(a2) * 80)])
        _phu(tr, f, bb, NGHE, 1.0, mep=0.3)
        return
    # vòng ngoài
    def vong(v):
        v.vong(c, c, 236, 14)
        for i in range(56):
            a0, a1, a2 = i / 56 * 6.283, (i + 0.5) / 56 * 6.283, (i + 1) / 56 * 6.283
            v.poly([(c + math.cos(a0) * 228, c + math.sin(a0) * 228), (c + math.cos(a1) * 214, c + math.sin(a1) * 214),
                    (c + math.cos(a2) * 228, c + math.sin(a2) * 228)])
    _phu(tr, lambda v: v.tron(c, c, 240), bb, GIAY, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, 240), bb)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.4, van=1.0)
    _phu(tr, vong, bb, MUC, 1.0, mep=0.4)

    # tương khắc: sao năm cánh nét đứt mảnh
    def khac(v):
        pts = [_tam_hanh(h, 176) for h in ("hoa", "kim", "moc", "tho", "thuy", "hoa")]
        for a, b in zip(pts, pts[1:]):
            n = 9
            for k in range(n):
                if k % 2:
                    continue
                t0, t1 = k / n, (k + 1) / n
                v.net([(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0), (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], 3.0, 3.0)
    _phu(tr, khac, bb, MUC, 0.55)

    # tương sinh: cung mũi tên giữa hai đĩa liền kề
    def sinh_(v):
        for i in range(5):
            a0 = -math.pi / 2 + i * 2 * math.pi / 5 + 0.36
            a1 = -math.pi / 2 + (i + 1) * 2 * math.pi / 5 - 0.36
            pts = cung(c, c, 176, a0, a1, 16)
            v.net(pts, 5.0, 5.0)
            ex, ey = pts[-1]
            ta = a1 + math.pi / 2
            v.poly([(ex + math.cos(ta) * 16, ey + math.sin(ta) * 16), (ex + math.cos(a1) * 11, ey + math.sin(a1) * 11),
                    (ex - math.cos(a1) * 11, ey - math.sin(a1) * 11)])
    _phu(tr, sinh_, bb, MUC, 1.0, mep=0.3)
    # mặt trống nhỏ giữa
    D.mat_trong(tr, c, c, 66, sang=0.3, quang=False)
    # 5 đĩa hành
    for h in THU_HANH:
        x, y = _tam_hanh(h)
        _phu(tr, lambda v, x=x, y=y: v.tron(x, y, 64), bb, MUC, 1.0, mep=0.4)
        m, x0, y0 = _phu(tr, lambda v, x=x, y=y: v.tron(x, y, 54), bb, HANH[h], 1.0)
        tr.nhan(m, x0, y0, "#B9A882", 0.35, van=1.0)
        _phu(tr, lambda v, x=x, y=y: v.vong(x, y, 47, 2.0), bb, TRANG, 0.5)
        G = BT.Glyph()
        BT.ky_hieu_hanh(G, h, 0, 0, 1.0)
        BT._in_glyph(tr, G, x, y, 32, vien=0.1)


def dau_trien(tr, kieu: str):
    """Dấu triện son (in nhân, mép sần, lỗ mực dày — như dấu ấn thật): vuông = chim Lạc khắc trắng; tròn = sao 14 cánh."""
    S = 256
    c = S / 2
    bb = (0, 0, S, S)
    rnd = random.Random(5 if kieu == "vuong" else 6)
    if kieu == "vuong":
        P = run([(22, 24), (232, 20), (236, 232), (20, 236)], 3.0, 10, 4)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(P), bb)
    else:
        m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, 108), bb)

    def khac(v):
        if kieu == "vuong":
            v.duong([(38, 40), (218, 38), (220, 218), (38, 220), (38, 40)], 7)
            T = Bien(c - 18, c + 24, 1.3)
            from kg_hinh import Hinh as H_
            # chim Lạc khắc (vẽ trực tiếp vào mặt nạ khắc)
            body = [(-24, 0), (18, -13), (36, -6), (18, 10)]
            v.poly(muot(T.ds(body), 3, kin=True))
            v.net(T.ds([(30, -10), (42, -26), (51, -27)]), 10, 6)
            v.poly(T.ds([(49, -31), (102, -18), (50, -23)]))
            for a in (150, 170, 190):
                rr = math.radians(a)
                v.net(T.ds([(-21, 0), (-21 + math.cos(rr) * 42, math.sin(rr) * 42)]), 8, 2)
            v.net(T.ds([(0, -6), (-12, -42), (-36, -54)]), 9, 2)
        else:
            v.vong(c, c, 92, 6)
            v.poly(sao_poly(c, c, 14, 74, 30))
            v.tron(c, c, 20, 0)
    km, _, _ = tr.mat_na(khac, bb)
    tr.nhan(np.clip(m - km, 0, 1), x0, y0, SON, 0.95, mep=0.6, lo=0.9, van=0.3)


def tia_nen(tr):
    S = 512
    c = S / 2

    def f(v):
        for i in range(28):
            a0 = i / 28 * 6.2832
            v.poly([(c, c), (c + math.cos(a0) * 400, c + math.sin(a0) * 400), (c + math.cos(a0 + 0.08) * 400, c + math.sin(a0 + 0.08) * 400)])
    m, x0, y0 = tr.mat_na(f, (0, 0, S, S))
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    d = np.clip(1 - np.sqrt((xx - c) ** 2 + (yy - c) ** 2) / c, 0, 1)
    tr.phu(m * d ** 0.6, x0, y0, NGHE, 1.0)


# ---------------------------------------------------------------- xuất

def sinh() -> list:
    out = []
    # thẻ
    fr, meta = [], {}
    for bac, ll in (("thuong", 0), ("quy", 0), ("than", 0), ("than", 1)):
        def ve(t, bac=bac, ll=ll):
            meta.update(the(t, bac, ll))
        fr.append(KK.khung(THE_W, THE_TREN + THE_H, ve, seed=3))
    to = KK.to(fr, 1)
    chung.luu(to, "ui/the_ky_nang.png")
    chung.dang_ky("ui/the_ky_nang.png", khung=[THE_W, THE_TREN + THE_H], khung_px=[THE_W, THE_TREN + THE_H], ti_le=TI, cot=1, hang=4,
                  bien_the=["thuong", "quy", "than", "than_lap_lanh"],
                  o_the_px=[0, THE_TREN, THE_W, THE_H], o_bieu_tuong_px=[24, THE_TREN + 8, 272, 272], o_bieu_tuong_tam_px=[160, THE_TREN + 144],
                  ban_kinh_bieu_tuong_px=98, vung_ten_px=[290, THE_TREN + 46, 540, 64], vung_mo_ta_px=[292, THE_TREN + 112, 560, 84],
                  o_hanh_px=[292, THE_TREN + THE_H - 82, 48, 48], vung_chan_px=[352, THE_TREN + THE_H - 82, 480, 48],
                  o_nhan_px={"thuong": [684, 2, 150, 48], "quy": [738, 2, 96, 48], "than": [722, 2, 112, 48]},
                  co_chu_goi_y_px={"ten": 54, "mo_ta": 28, "chan": 26, "nhan": 26},
                  mau_chu={"ten": "#1C1814", "mo_ta": "#3A3127", "chan": "#4A3F31", "lan": "#6D5F45", "song_ky": "#BE3A26", "nhan": "#EEE3C8"},
                  ghi_chu="mockup_the.png: thẻ = 220 × 72 px logic, ảnh cao thêm 6 px logic trên cho nhãn bậc (mộc trống chữ — F viết THƯỜNG/QUÝ/THẦN). "
                          "Biểu tượng = ô 128 của ui/bieu_tuong_ky_nang.png vẽ vào o_bieu_tuong_px (272 px = ×2,125: đĩa r 46 → 98 như mockup). "
                          "Thần: luân phiên hàng 2 ↔ 3 ở 2–3 Hz (nhũ lấp lánh, không quầng); mỗi khung nhũ ≤ 5% màn (06 §0.2)")
    out.append(("ui/the_ky_nang.png", to, 0.5))
    # HUD dải
    hd = KK.khung(HUD_W, HUD_H, dai_hud, seed=4)
    chung.luu(hd, "ui/hud_dai.png")
    chung.dang_ky("ui/hud_dai.png", khung=[HUD_W, HUD_H], khung_px=[HUD_W, HUD_H], ti_le=TI, cot=1, hang=1, day_rang_cua_px=HUD_H,
                  ghi_chu="dải HUD 40 px logic + răng cưa 4 px (mockup_tran): đặt đáy răng cưa ở y = safe_top + 44 px logic, căn giữa ngang, "
                          "phần trên safe_top lấp màu mực #1C1814; cắt bề ngang theo màn (hoa văn chu kỳ 52 px)")
    out.append(("ui/hud_dai.png", hd, 0.5))
    # thanh
    kh = KK.khung(128, 64, lambda t: thanh_khung(t, 128, 64), seed=5)
    rs = KK.khung(256, 40, lambda t: thanh_ruot(t, 256, 40, SON), seed=6)
    rc = KK.khung(256, 40, lambda t: thanh_ruot(t, 256, 40, CHAM), seed=7)
    rt = KK.khung(256, 40, lambda t: thanh_ruot(t, 256, 40, "#8E2A1C"), seed=8)

    def moc(t):
        m, x0, y0 = t.mat_na(lambda v: (v.poly([(4, 0), (32, 0), (18, 22)]), v.chu_nhat(14, 14, 22, 64)), (0, 0, 36, 64))
        t.phu(m, x0, y0, NGHE, 1.0)
    mc = KK.khung(36, 64, moc, seed=9)
    W_ = 256
    th = np.zeros((64 + 40 * 3 + 64, W_, 4), np.uint8)
    th[0:64, 0:128] = kh
    th[64:104, :] = rs
    th[104:144, :] = rc
    th[144:184, :] = rt
    th[184:248, 0:36] = mc
    chung.luu(th, "ui/thanh.png")
    chung.dang_ky("ui/thanh.png", ti_le=TI, khung_px=[W_, 248], vung={"khung": [0, 0, 128, 64], "ruot_mau": [0, 64, 256, 40],
                  "ruot_long_khi": [0, 104, 256, 40], "ruot_trum": [0, 144, 256, 40], "moc_pha": [0, 184, 36, 64]},
                  le_9_slice_px=20, ghi_chu="khung = NinePatch lề 20 px (lòng tối); ruột = TextureProgressBar/kéo dãn ngang (lát lặp 256 px) "
                                            "đặt trong lòng khung; Long Khí đầy: nhấp sáng đầu thanh bằng modulate (không bloom)")
    out.append(("ui/thanh.png", th, 1))
    # hud icons
    ic = [KK.khung(128, 128, lambda t: dau_rong(t, 60, 72, 4.2), seed=10),
          KK.khung(128, 128, lambda t: D.mat_trong(t, 64, 64, 50, sang=0.2, quang=False), seed=11),
          KK.khung(128, 128, lambda t: tim(t, 64, 66, 40), seed=12),
          KK.khung(128, 128, lambda t: rong_nho(t, 64, 64, 40), seed=13)]
    hi = KK.to(ic, 4)
    chung.luu(hi, "ui/hud.png")
    chung.dang_ky("ui/hud.png", khung=[128, 128], khung_px=[128, 128], ti_le=TI, cot=4, hang=1, thu_tu=["rong_nho", "chuong_1", "tim", "long_khi"],
                  ghi_chu="rong_nho: cạnh '×2' khi Long Khí đầy; chuong_1: mặt trống cạnh 'Phòng N/20'; tim: đầu thanh máu; long_khi: đầu thanh Long Khí")
    out.append(("ui/hud.png", hi, 0.5))
    tn = KK.to([KK.khung(48, 48, lambda t: oc_tien(t, 24, 24, 4.6), seed=14), KK.khung(48, 48, lambda t: ngoc_trai(t, 24, 24, 15), seed=15)], 2)
    chung.luu(tn, "ui/tien.png")
    chung.dang_ky("ui/tien.png", khung=[48, 48], khung_px=[48, 48], ti_le=TI, cot=2, hang=1, thu_tu=["vo_so", "ngoc_trai"],
                  ghi_chu="HUD góc phải: vỏ sò trong lượt (ốc tiền), ngọc trai")
    out.append(("ui/tien.png", tn, 1))
    nn = KK.to([KK.khung(96, 96, lambda t, k=k: nut_dau(t, 48, 48, 38, k), seed=16) for k in ("*", "≡", "<", "x")] +
               [KK.khung(96, 96, lambda t: cham_do(t, 48, 48, 18), seed=17)], 5)
    chung.luu(nn, "ui/nut_nho.png")
    chung.dang_ky("ui/nut_nho.png", khung=[96, 96], khung_px=[96, 96], ti_le=TI, cot=5, hang=1,
                  thu_tu=["banh_rang", "ba_vach", "quay_lai", "dong", "cham_do"],
                  ghi_chu="nút con dấu tròn (mockup_tran: nút ≡ góc phải), 24 px logic; vùng chạm 36 × 36; chấm đỏ đặt góc trên-phải nút khác")
    out.append(("ui/nut_nho.png", nn, 1))
    bt = KK.to([KK.khung(160, 112, lambda t: nut_chu_nhat(t, 160, 112, False), seed=18),
                KK.khung(160, 112, lambda t: nut_chu_nhat(t, 160, 112, True), seed=18),
                KK.khung(160, 112, lambda t: ky_quay(t, 80, 56, 26), seed=19)], 3)
    chung.luu(bt, "ui/nut.png")
    chung.dang_ky("ui/nut.png", khung=[160, 112], khung_px=[160, 112], ti_le=TI, cot=3, hang=1, thu_tu=["thuong", "nhan", "ky_quay"],
                  le_9_slice_px=28, ghi_chu="nút chữ nhật (Đổi thẻ, Tiếp tục...): StyleBoxTexture lề 28 px, chữ MUC; ky_quay = biểu tượng Đổi thẻ")
    out.append(("ui/nut.png", bt, 1))
    tt = KK.khung(384, 96, lambda t: bang_tieu_de(t, 384, 96), seed=20)
    chung.luu(tt, "ui/bang_tieu_de.png")
    chung.dang_ky("ui/bang_tieu_de.png", khung=[384, 96], khung_px=[384, 96], ti_le=TI, cot=1, hang=1,
                  le_9_slice={"trai": 128, "phai": 128, "tren": 32, "duoi": 32}, axis_stretch="STRETCH",
                  ghi_chu="dải tiêu đề (mockup_the 'Chọn kỹ năng'): thoi + gạch nghệ hai đầu, gạch chân giữa giãn; chữ GIAY trên nền tối")
    out.append(("ui/bang_tieu_de.png", tt, 1))
    k9 = KK.to([KK.khung(96, 96, lambda t, b=b: khung_9(t, 96, b), seed=21) for b in ("thuong", "quy", "than")], 3)
    chung.luu(k9, "ui/khung_9.png")
    chung.dang_ky("ui/khung_9.png", khung=[96, 96], khung_px=[96, 96], ti_le=TI, cot=3, hang=1, le_9_slice=32, bien_the=["thuong", "quy", "than"],
                  axis_stretch="STRETCH", ghi_chu="ô i = biến thể i; NinePatch patch_margin 32 px (8 px logic), lòng giấy")
    out.append(("ui/khung_9.png", k9, 1))
    nc = KK.khung(64, 64, lambda t: num_can(t, 64), seed=22)
    chung.luu(nc, "ui/num_can.png")
    chung.dang_ky("ui/num_can.png", khung=[64, 64], khung_px=[64, 64], ti_le=TI, cot=1, hang=1, tam_px=[32, 32],
                  ghi_chu="núm cần 16 px logic, vẽ alpha 0,45 (05 §3); vòng gốc R vẽ bằng draw_arc màu mực")
    out.append(("ui/num_can.png", nc, 1))
    bx = [KK.khung(BX, BX, lambda t: banh_xe(t), seed=23)] + [KK.khung(BX, BX, lambda t, h=h: banh_xe(t, h), seed=24) for h in THU_HANH]
    bxs = KK.to(bx, 6)
    chung.luu(bxs, "ui/banh_xe_ngu_hanh.png")
    chung.dang_ky("ui/banh_xe_ngu_hanh.png", khung=[BX, BX], khung_px=[BX, BX], ti_le=TI, cot=6, hang=1,
                  thu_tu=["nen", "sang_kim", "sang_thuy", "sang_moc", "sang_hoa", "sang_tho"],
                  tam_hanh_px={h: [round(_tam_hanh(h)[0]), round(_tam_hanh(h)[1])] for h in THU_HANH}, ban_kinh_dia_px=64,
                  ghi_chu="bánh xe Ngũ hành (Tạm dừng / chọn thẻ): khung 0 = nền (vòng tương sinh theo chiều kim đồng hồ Hỏa→Thổ→Kim→Thủy→Mộc, "
                          "sao tương khắc nét đứt); khung 1–5 = vòng sáng nghệ của hành đã có kỹ năng, chồng lên khung 0")
    out.append(("ui/banh_xe_ngu_hanh.png", bxs, 0.35))
    dt = KK.to([KK.khung(256, 256, lambda t: dau_trien(t, "vuong"), seed=25), KK.khung(256, 256, lambda t: dau_trien(t, "tron"), seed=26)], 2)
    chung.luu(dt, "ui/dau_trien.png")
    chung.dang_ky("ui/dau_trien.png", khung=[256, 256], khung_px=[256, 256], ti_le=TI, cot=2, hang=1, thu_tu=["vuong", "tron"],
                  ghi_chu="dấu triện son in đè khi chọn thẻ / nhận Thần khí (đóng dấu: scale 1,4 → 1 trong 0,12 s, xoay ±6°)")
    out.append(("ui/dau_trien.png", dt, 0.5))
    tia = KK.khung(512, 512, tia_nen, seed=27)
    chung.luu(tia, "ui/tia_nen.png")
    chung.dang_ky("ui/tia_nen.png", khung=[512, 512], khung_px=[512, 512], ti_le=TI, cot=1, hang=1,
                  ghi_chu="tia nghệ toả sau thẻ Thần / màn chọn thẻ (mockup_the): vẽ alpha 0,16, xoay chậm ≤ 6°/s, tắt khi Giảm chuyển động")
    out.append(("ui/tia_nen.png", tia, 0.5))
    return out


def main() -> int:
    muc = sinh()
    chung.ghi_khung_json()
    from PIL import Image
    tiles = []
    for ten, a, k in muc:
        im = Image.fromarray(a, "RGBA")
        if k != 1:
            im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
        bg = Image.fromarray(KK.nen(im.width + 16, im.height + 16, "cham"), "RGBA")
        bg.alpha_composite(im, (8, 8))
        tiles.append(bg)
    W = max(t.width for t in tiles)
    S = Image.new("RGBA", (W, sum(t.height + 6 for t in tiles)), (60, 60, 60, 255))
    y = 0
    for t in tiles:
        S.alpha_composite(t, (0, y))
        y += t.height + 6
    print(chung.luu_out(S, "kgd_giao_dien.png"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
