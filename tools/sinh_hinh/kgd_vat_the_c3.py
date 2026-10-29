#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Vật tương tác CHƯƠNG 3 (Rừng Thiêng) kiểu khắc gỗ — lớp vỏ chương 3 của sáu kiểu vật thể dùng chung (THIET_KE_MAN §4.1, §4.4;
luật src/core/props.gd). Cùng quy ước kgd_vat_the / kgd_vat_the_c2: texture ×4, `ti_le` 0,25, `chan_px` = giữa đáy ô trong khung,
`hoat_canh` TRÙNG tên tờ chương 1 mà mỗi tờ thay (world_view `_update_props` chọn khung theo tên). Thay hình vẽ thay bằng code của
world_view (`_draw_c3_prop`, `_draw_gong`, `_draw_c3_roots` — vẫn là đường dự phòng khi thiếu tờ).

Tờ (assets/vat_the/):
  c3_goc_muc.png   `o` gốc cây mục (thay vo_sanh):          0 nguyên · 1 nứt (hp 2) · 2 toác, vỏ bong (hp 1) · 3 vụn gỗ mục dưới đất
  c3_nam_phan.png  `x` nấm phấn (thay vo_dau):              0 nguyên · 1 nứt mũ rỉ phấn · 2–3 phồng phun phấn (nhấp) · 4 vết phấn sau nổ
  c3_to_ong.png    `z` tổ ong mật trên cọc cành (thay so_tai_tuong): 0–2 tổ treo, ong bay (2: ong vờn nhiều — "bắn đi") ·
                   3 tổ đã rơi vỡ dưới gốc, cọc cành còn đứng (vẫn chặn)
  c3_chieng.png    `G` chiêng rừng trên giá (03 §1.4: vật đặt trên giá, đánh bằng dùi): 0 sẵn sàng · 1 đang nghỉ (mờ, gạch tối) ·
                   2 vừa đánh (chiêng lệch + vạch rung)
  c3_re_troi.png   `t` rễ trồi (một ô): 0–1 vạch nứt báo trước (nhấp) · 2 rễ đang trồi · 3 TƯỜNG RỄ (chặn đi + đạn)

Đọc được trên sàn lục giấy (nền 0,7–0,85): vật CÓ LUẬT có viền mực ngoài ≈ 2 px logic + bóng đổ; vật nguy hiểm (nấm phấn) mang SON;
vật che trung tính (gốc mục, cọc tổ ong) mang gỗ GO / GO_SANG. Màu chỉ từ kg_mau (không bao giờ DAN_A / DAN_B).
Chạy: python3 tools/sinh_hinh/kgd_vat_the_c3.py   (tờ xem: tools/out/kgd_vat_the_c3.png, trên sàn thật c3_01)
"""
from __future__ import annotations

import math
import os
import random
import sys

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import chung  # noqa: E402
from kg_hinh import Hinh, bong_dat  # noqa: E402
from kg_khac import Bien, K, khoi_tron, muot, sao_poly, tron  # noqa: E402
from kg_mau import (CHAM_NHAT, CHUONG, GIAY, GIAY_TOI, GO, GO_SANG, MUC, NGHE, NGHE_NHAT, REU, SON, SON_NHAT, TRANG,  # noqa: E402
                    hex_rgb)
import kg_khung as KK  # noqa: E402
from kgd_vat_the_c2 import VIEN, _bong_dung, _khung  # noqa: E402


# ---------------------------------------------------------------- `o` gốc cây mục

def _than_goc(H, rnd, nut):
    """Thân gốc mục: rễ bạnh, ngọn gãy răng cưa, hốc mục tối, vỏ sọc dọc; nut 1 = nứt dọc, 2 = toác + vỏ bong."""
    cao = 17.0 - nut * 2.0
    ngon = [(-5.6, -cao + 2.5), (-3.6, -cao - 0.5), (-1.4, -cao + 2.2), (0.8, -cao - 1.5), (3.0, -cao + 1.2), (5.4, -cao + 2.8)]
    than = muot([(-8.0, 0.4), (-6.4, -2.6), (-5.6, -8.0)] + ngon + [(5.6, -8.0), (6.6, -2.8), (8.2, 0.4)], 2, kin=True)
    H.phan(than, GO_SANG)
    H.gach(than, khoang=1.1, day=0.4, tu=0.55)
    for i in range(5):
        x = -4.4 + i * 2.2 + rnd.uniform(-0.3, 0.3)
        H.net([(x, -1.5), (x + rnd.uniform(-0.4, 0.4), -cao + 3.5)], 0.45, 0.25)
    H.khoi(tron(0.2, -cao + 3.2, 3.2, 1.6, n=12))              # hốc mục
    H.phan(muot([(-6.0, -6.5), (-3.5, -7.4), (-3.2, -4.5), (-6.2, -4.0)], 2, kin=True), REU, vien=0.4)
    H.phan(muot([(3.0, -11.5), (5.6, -12.0), (5.8, -9.6), (3.4, -9.4)], 2, kin=True), REU, vien=0.4)
    # nấm tai mèo mọc ngang
    H.phan(muot([(5.4, -7.0), (8.0, -6.6), (5.6, -5.4)], 2, kin=True), NGHE_NHAT, vien=0.4)
    if nut >= 1:
        H.khoi([(0.6, -cao + 2.0), (1.6, -cao * 0.6), (0.4, -cao * 0.45), (1.4, -2.0), (0.2, -2.0), (-0.6, -cao * 0.45), (0.4, -cao * 0.6),
                (-0.4, -cao + 2.0)])
    if nut >= 2:
        H.khoi([(-5.4, -10.0), (-3.0, -8.4), (-5.0, -6.4)])
        H.phan(muot([(-9.5, -1.0), (-7.0, -3.4), (-6.0, -1.2), (-8.4, 0.4)], 2, kin=True), GO_SANG, vien=0.5)   # mảng vỏ bong rơi
        H.khoi([(2.6, -cao + 1.0), (4.6, -cao * 0.5), (3.4, -cao * 0.3)])


def ve_goc_muc(tr, cx, cy, nut=0, seed=0):
    """Gốc cây mục (che tạm, vỡ được — §4.1 lớp vỏ chương 3 của `o`)."""
    rnd = random.Random(seed + nut * 13)
    H = Hinh(Bien(cx, cy, K), VIEN, seed)
    _than_goc(H, rnd, nut)
    H.in_len(tr)


def ve_goc_muc_vo(tr, cx, cy, seed=0):
    """Vụn gỗ mục sau khi vỡ (trang trí sau luật — không viền khép): 6 mảnh gỗ mục, mùn gỗ chấm, nấm dập."""
    rnd = random.Random(seed)
    H = Hinh(Bien(cx, cy, K), 0.35, seed)
    for _ in range(6):
        x, y = rnd.uniform(-7, 7), rnd.uniform(-3.5, 0.5)
        P = khoi_tron(x, y, rnd.uniform(1.6, 2.8), rnd.uniform(0.9, 1.5), 7, 0.4, rnd.randint(0, 999), goc=rnd.uniform(0, 3))
        H.phan(P, GO_SANG if rnd.random() < 0.6 else GO, vien=0.35)
    for _ in range(14):
        H.khoi(tron(rnd.uniform(-8, 8), rnd.uniform(-2.5, 1.5), 0.35, 0.3, n=6))
    H.phan(muot([(2.0, -1.0), (4.4, -1.6), (4.0, 0.2)], 2, kin=True), NGHE_NHAT, vien=0.3)
    H.in_len(tr, a_mau=0.85)


# ---------------------------------------------------------------- `x` nấm phấn

def _nam(H, x, y, r, cao, mau_mu=NGHE, phong=1.0, nut=False):
    """Một cây nấm phấn: chân giấy, mũ nghệ chấm trắng điệp, phiến dưới mũ."""
    r *= phong
    H.phan([(x - r * 0.24, y), (x + r * 0.24, y), (x + r * 0.2, y - cao), (x - r * 0.2, y - cao)], GIAY, vien=0.5)
    mu = muot([(x - r, y - cao + 0.4), (x - r * 0.92, y - cao - r * 0.55), (x - r * 0.45, y - cao - r * 0.95), (x + r * 0.45, y - cao - r * 0.95),
               (x + r * 0.92, y - cao - r * 0.55), (x + r, y - cao + 0.4)], 3, kin=True)
    H.phan(mu, mau_mu)
    H.phan([(x - r * 0.9, y - cao + 0.4), (x + r * 0.9, y - cao + 0.4), (x + r * 0.6, y - cao + 1.4), (x - r * 0.6, y - cao + 1.4)], GIAY_TOI,
           vien=0.4)
    for j in range(5):
        xx = x - r * 0.6 + j * r * 0.3
        H.net([(xx, y - cao + 0.5), (xx * 0.9 + x * 0.1, y - cao + 1.3)], 0.2)
    for (dx, dy, rr) in ((-0.45, -0.55, 0.2), (0.15, -0.75, 0.16), (0.55, -0.4, 0.14), (-0.1, -0.35, 0.12)):
        H.phan(tron(x + dx * r, y - cao + dy * r, rr * r, rr * r * 0.8, n=8), TRANG, vien=0.25)
    if nut:
        H.khoi([(x - r * 0.1, y - cao - r * 0.95), (x + r * 0.15, y - cao - r * 0.5), (x - r * 0.05, y - cao - r * 0.3), (x + r * 0.1, y - cao)])


def ve_nam_phan(tr, cx, cy, trang_thai=0, pha=0.0, seed=0):
    """Nấm phấn (nổ hai phía — §4.1: vỡ → mây độc tím xanh 24 px 3 s): cụm ba nấm, đai SON quanh gốc = nguy hiểm. trang_thai 0 nguyên,
    1 nứt mũ rỉ phấn, 2 phồng phun phấn (pha 0 / 0,5 nhấp)."""
    rnd = random.Random(seed)
    H = Hinh(Bien(cx, cy, K), VIEN, seed)
    phong = 1.0 + (0.12 if trang_thai == 2 and pha < 0.25 else 0.06 if trang_thai == 2 else 0.0)
    H.phan(muot([(-7.5, 0.8), (-6.5, -1.6), (6.5, -1.6), (7.5, 0.8)], 2, kin=True), SON, vien=0.6)        # đai son: đất nhiễm độc
    for i in range(6):
        H.khac([(-6 + i * 2.4, -1.2), (-5.4 + i * 2.4, 0.4)], 0.3, het=True)
    _nam(H, -4.4, -1.0, 3.6, 5.5, phong=phong)
    _nam(H, 4.6, -1.0, 3.2, 4.4, phong=phong)
    _nam(H, 0.0, -1.2, 6.2, 9.0, phong=phong, nut=trang_thai >= 1)
    H.in_len(tr)
    if trang_thai >= 1:
        # phấn bay: chấm chàm nhạt + son nhạt (không viền khép — như mây Nấm Độc, không màu đạn)
        H2 = Hinh(Bien(cx, cy, K), 0.25, seed + 1)
        n = 4 if trang_thai == 1 else 9
        for j in range(n):
            a = -math.pi / 2 + rnd.uniform(-1.2, 1.2)
            d = (rnd.uniform(9, 14) if trang_thai == 1 else rnd.uniform(10, 18)) + (3.0 if pha >= 0.25 else 0.0)
            H2.phan(tron(math.cos(a) * d * 0.7, -10 + math.sin(a) * d * 0.6, rnd.uniform(0.6, 1.3), n=8),
                    CHAM_NHAT if j % 2 else SON_NHAT, vien=0.25)
        H2.in_len(tr, nen_giay=False)


def ve_nam_no(tr, cx, cy, seed=0):
    """Vết phấn sau khi nổ (dưới đất, trang trí sau luật): chân nấm gãy, mảnh mũ, vệt phấn chàm nhạt + son nhạt."""
    rnd = random.Random(seed)
    H = Hinh(Bien(cx, cy, K), 0.35, seed)
    for _ in range(18):
        H.phan(tron(rnd.uniform(-9, 9), rnd.uniform(-3, 2), rnd.uniform(0.5, 1.1), n=7), CHAM_NHAT if rnd.random() < 0.6 else SON_NHAT, vien=0.0)
    for x in (-4.0, 0.2, 4.4):
        H.phan([(x - 0.8, 0.2), (x + 0.8, 0.2), (x + 0.6, -2.2 - rnd.uniform(0, 1.4)), (x - 0.7, -1.8)], GIAY, vien=0.35)
    for _ in range(3):
        x = rnd.uniform(-7, 7)
        H.phan(muot([(x - 1.8, -0.6), (x, -2.2), (x + 1.8, -0.6)], 2, kin=True), NGHE, vien=0.35)
    H.in_len(tr, a_mau=0.85)


# ---------------------------------------------------------------- `z` tổ ong mật

def _ong(H, x, y, g=0.0):
    H.phan(tron(x - 0.7 * math.cos(g), y - 0.4, 0.9, 0.55, n=8), TRANG, vien=0.2)
    H.phan(tron(x + 0.6 * math.cos(g), y - 0.4, 0.8, 0.5, n=8), TRANG, vien=0.2)
    H.khoi(tron(x, y, 0.85, 0.6, n=8))


def ve_to_ong(tr, cx, cy, khung=0, seed=0):
    """Tổ ong mật treo trên cọc cành (thưởng phụ `z`: bắn rơi hồi 5% máu — §4.1). Cọc chạc gỗ cắm đất (vật chặn, như lồng chim chương 2),
    tổ nghệ hình giọt có vằn mực, cửa tổ; ong bay quanh (khung 2: nhiều ong + tổ rung — "bắn đi"); khung 3: tổ đã rơi vỡ dưới gốc."""
    rnd = random.Random(seed + khung * 7)
    H = Hinh(Bien(cx, cy, K), VIEN, seed)
    # cọc chạc
    H.phan([(-1.4, 0.6), (1.4, 0.6), (1.0, -20.0), (-1.0, -20.0)], GO, vien=0.8)
    H.phan([(0.4, -18.5), (1.2, -19.5), (8.0, -24.5), (7.4, -25.6)], GO, vien=0.7)
    H.phan([(-0.4, -19.0), (-1.0, -20.0), (-5.5, -26.0), (-4.6, -26.8)], GO, vien=0.7)
    for y in (-5, -11, -16):
        H.khac([(-0.8, y), (0.8, y - 0.4)], 0.3, het=True)
    H.phan(muot([(-2.6, 0.8), (-1.2, -2.6), (1.6, -2.4), (2.8, 0.8)], 2, kin=True), GO, vien=0.6)
    if khung < 3:
        lac = (0.6 if khung == 2 else 0.0) * (1 if seed % 2 else -1)
        hx, hy = 5.6 + lac, -14.5
        H.net([(6.6, -23.0), (hx, hy - 6.0)], 0.4)
        to = muot([(hx - 3.4, hy - 4.6), (hx, hy - 6.4), (hx + 3.4, hy - 4.6), (hx + 3.8, hy - 0.4), (hx + 2.2, hy + 3.2), (hx, hy + 4.2),
                   (hx - 2.2, hy + 3.2), (hx - 3.8, hy - 0.4)], 3, kin=True)
        H.phan(to, NGHE)
        for j in range(4):
            yy = hy - 4.0 + j * 2.2
            ww = 3.4 * math.sin(math.pi * (0.15 + j * 0.22))
            H.net([(hx - ww, yy), (hx, yy + 0.5), (hx + ww, yy)], 0.4, muot_n=2)
        H.khoi(tron(hx + 0.2, hy + 2.2, 0.9, 0.7, n=8))
        H.sang([(hx - 2.2, hy - 3.6), (hx - 2.8, hy - 0.8)], 0.4, 0.2)
        n = (2, 3, 6)[khung]
        for j in range(n):
            a = rnd.uniform(0, 6.28)
            rr = rnd.uniform(5.0, 8.5)
            _ong(H, hx + math.cos(a) * rr, hy + math.sin(a) * rr * 0.8, a)
    else:
        H.net([(6.6, -23.0), (6.2, -19.0)], 0.4)                       # dây đứt
        for j in range(3):
            x = 3.5 + j * 2.6
            H.phan(muot([(x - 1.8, 0.6), (x - 1.4, -1.8), (x + 1.4, -2.2), (x + 1.8, 0.6)], 2, kin=True), NGHE, vien=0.5)
            H.net([(x - 1.2, -0.8), (x + 1.2, -1.0)], 0.3)
        H.phan(muot([(3.0, 0.9), (6.0, 1.4), (9.0, 0.9), (6.0, 0.2)], 2, kin=True), NGHE_NHAT, vien=0.3)   # vệt mật
    H.in_len(tr)


# ---------------------------------------------------------------- `G` chiêng rừng trên giá

def ve_chieng(tr, cx, cy, trang_thai=0, seed=0):
    """Chiêng rừng trên giá gỗ (03 §1.4 tôn trọng: vật ĐẶT TRÊN GIÁ, đánh bằng dùi, không ô sàn): hai cột gỗ đầu chim Lạc, xà buộc mây,
    mặt chiêng đồng nghệ có núm, vành vòng tròn tiếp tuyến, sao giữa (hoa văn trống đồng); dùi tựa cột. trang_thai 0 sẵn sàng, 1 nghỉ
    (gạch mực phủ mặt chiêng = tắt), 2 vừa đánh (chiêng lệch + vạch rung trắng)."""
    rnd = random.Random(seed)
    H = Hinh(Bien(cx, cy, K), VIEN, seed)
    for s in (-1, 1):
        H.phan([(s * 7.6 - 1.0, 0.6), (s * 7.6 + 1.0, 0.6), (s * 7.4 + 0.9, -24.0), (s * 7.4 - 0.9, -24.0)], GO, vien=0.8)
        # đầu chim Lạc trên đỉnh cột
        H.khoi(muot([(s * 7.4 - 1.2, -24.0), (s * 7.4 + 1.2, -24.0), (s * 7.6 + s * 0.6, -26.6), (s * 7.4, -27.6)], 2, kin=True))
        H.khoi([(s * 7.6, -27.2), (s * 11.5, -26.2), (s * 7.8, -26.0)])
        H.phan(tron(s * 7.3, -26.6, 0.4, n=6), TRANG, vien=0.1)
        H.phan(muot([(s * 7.6 - 2.8, 0.8), (s * 7.6 - 2.0, -1.6), (s * 7.6 + 2.0, -1.6), (s * 7.6 + 2.8, 0.8)], 2, kin=True), GO, vien=0.6)
    # xà CHỈ nằm giữa hai cột (không chìa ngoài cột — tránh hình torii, duyệt mỹ thuật 28/10 mục 3), lạt mây buộc ở mép trong cột
    H.phan([(-6.5, -22.8), (6.5, -22.8), (6.5, -21.0), (-6.5, -21.0)], GO_SANG, vien=0.6)
    for s in (-1, 1):
        H.phan([(s * 6.5 - 1.2 * s, -23.4), (s * 6.5 + 0.1 * s, -23.4), (s * 6.5 + 0.1 * s, -20.4), (s * 6.5 - 1.2 * s, -20.4)], NGHE_NHAT,
               vien=0.3)
    lech = 1.4 if trang_thai == 2 else 0.0
    gx, gy, r = lech, -11.5, 5.6
    H.net([(-2.0, -21.0), (gx - 1.6, gy - r + 0.4)], 0.35)
    H.net([(2.0, -21.0), (gx + 1.6, gy - r + 0.4)], 0.35)
    H.phan(tron(gx, gy, r, r * 0.96, n=28), NGHE, vien=0.9)
    H.net(tron(gx, gy, r * 0.78, r * 0.75, n=26) + [tron(gx, gy, r * 0.78, r * 0.75, n=26)[0]], 0.3)
    for i in range(10):
        a = i / 10 * 6.2832
        H.net(tron(gx + math.cos(a) * r * 0.62, gy + math.sin(a) * r * 0.6, 0.55, n=8) + [tron(gx + math.cos(a) * r * 0.62,
                                                                                               gy + math.sin(a) * r * 0.6, 0.55, n=8)[0]], 0.18)
    H.phan(sao_poly(gx, gy, 8, r * 0.42, r * 0.18), GIAY, vien=0.25)
    H.khoi(tron(gx, gy, r * 0.14, n=10))
    if trang_thai == 1:
        H.gach(tron(gx, gy, r, r * 0.96, n=28), khoang=0.75, day=0.42)
    else:
        H.sang([(gx - r * 0.55, gy - r * 0.45), (gx - r * 0.2, gy - r * 0.72)], 0.4, 0.15)
    # dùi: cán gỗ + đầu bọc vải son, tựa chân cột phải
    H.phan([(9.4, 0.2), (10.4, 0.0), (12.8, -9.0), (11.9, -9.2)], GO_SANG, vien=0.5)
    H.phan(tron(12.6, -10.2, 1.4, 1.6, n=10), SON, vien=0.5)
    H.in_len(tr)
    if trang_thai == 2:
        H2 = Hinh(Bien(cx, cy, K), 0.0, seed + 1)
        for s in (-1, 1):
            for j in range(3):
                rr = r + 2.2 + j * 1.8
                pts = [(gx + s * math.cos(a) * rr, gy + math.sin(a) * rr) for a in [(-0.7 + 1.4 * t) for t in (0, 0.25, 0.5, 0.75, 1.0)]]
                H2.net(pts, 0.75 - j * 0.15)
        H2.in_len(tr, nen_giay=False)
        H3 = Hinh(Bien(cx, cy, K), 0.0, seed + 2)
        for s in (-1, 1):
            for j in range(3):
                rr = r + 2.2 + j * 1.8
                pts = [(gx + s * math.cos(a) * rr, gy + math.sin(a) * rr) for a in [(-0.7 + 1.4 * t) for t in (0, 0.25, 0.5, 0.75, 1.0)]]
                H3.sang(pts, 0.4 - j * 0.08)
        H3.in_len(tr, nen_giay=False)
    _ = rnd


# ---------------------------------------------------------------- `t` rễ trồi

def ve_re_troi(tr, cx, cy, buoc=3, pha=0.0, seed=0):
    """Một ô rễ trồi (THIET_KE_MAN §4.1 "vạch nứt 0,8 s rồi rễ thành tường tạm 3 s"). buoc 0–1: vạch nứt mực lõi trắng (pha nhấp);
    2: ba chóp rễ nhú khỏi đất; 3: TƯỜNG RỄ — búi rễ gỗ cuộn cao ~1,2 ô, gai rễ nhọn, viền mực dày (chặn đi + đạn)."""
    rnd = random.Random(seed)
    H = Hinh(Bien(cx, cy, K), VIEN if buoc >= 2 else 0.0, seed)
    if buoc <= 1:
        pts = [(-7.0, -6.0), (-3.4, -8.4), (-0.6, -5.2), (2.4, -9.0), (5.0, -6.2), (7.2, -8.0)]
        H.net(pts, 1.6 if pha < 0.5 else 1.2, muot_n=2)
        H.net([(-0.6, -5.2), (-1.4, -1.8)], 1.0, 0.4)
        H.net([(2.4, -9.0), (3.4, -12.0)], 0.9, 0.3)
        H.in_len(tr, nen_giay=False)
        H2 = Hinh(Bien(cx, cy, K), 0.0, seed + 1)
        H2.sang(pts, 0.6 if pha < 0.5 else 0.35, muot_n=2)
        H2.in_len(tr, nen_giay=False)
        return
    if buoc == 2:
        H.phan(muot([(-7.5, 0.5), (-6.0, -2.4), (6.0, -2.6), (7.5, 0.5)], 2, kin=True), GO, vien=0.6)
        for x, h in ((-4.0, 6.0), (0.6, 8.5), (4.6, 5.5)):
            H.phan(muot([(x - 1.8, -1.5), (x - 0.6, -h * 0.6), (x + 0.3, -h), (x + 1.6, -1.5)], 2, kin=True), GO_SANG, vien=0.7)
        H.in_len(tr)
        return
    # tường rễ
    H.phan(muot([(-8.4, 0.8), (-8.0, -6.0), (-6.0, -13.0), (-2.0, -16.0), (2.6, -16.4), (6.4, -13.2), (8.2, -6.0), (8.6, 0.8)], 3, kin=True),
           GO)
    for j, (a0, a1, y0) in enumerate(((-8.0, 7.6, -3.0), (-7.0, 6.8, -8.0), (-5.2, 5.4, -12.4))):
        pts = [(a0 + (a1 - a0) * t, y0 + math.sin(t * 6.0 + j * 1.3) * 1.6 - abs(t - 0.5) * 1.2) for t in [i / 10 for i in range(11)]]
        H.phan(__import__("kg_khac").net_poly(pts, 3.2, 2.2, muot_n=2), GO_SANG, vien=0.7)
        H.khac(pts[2:-2], 0.3, het=True)
    for x, h in ((-5.0, 19.0), (-0.6, 22.0), (3.6, 20.5), (6.8, 17.5)):
        H.phan([(x - 1.2, -13.5), (x + 0.2, -h), (x + 1.2, -13.5)], GO, vien=0.6)
    for _ in range(3):
        x, y = rnd.uniform(-6, 6), rnd.uniform(-12, -3)
        H.phan(khoi_tron(x, y, rnd.uniform(1.2, 2.0), rnd.uniform(0.8, 1.2), 7, 0.3, rnd.randint(0, 999)), REU, vien=0.35)
    H.gach(muot([(-8.4, 0.8), (-8.0, -6.0), (8.2, -6.0), (8.6, 0.8)], 2, kin=True), khoang=1.0, day=0.4, tu=0.55)
    H.in_len(tr)


# ---------------------------------------------------------------- xuất

def _luu(frames, cot, rel, **thong_tin):
    """Như kgd_vat_the_c2._luu nhưng giữ cách lõi đạn cả SAU mọi bộ Ác Mộng (kg_khung.giu_cach_dan ac_mong=True — mép pha rêu / gỗ /
    giấy sau shader rơi sát lõi hồng)."""
    to = KK.to(frames, cot)
    n = KK.giu_cach_dan(to, ac_mong=True)
    if n:
        print(f"  giữ cách lõi đạn: {rel} {n} px")
    chung.luu(to, rel)
    chung.dang_ky(rel, ti_le=1.0 / K, cot=cot, hang=1, **thong_tin)
    return (rel, to)


def sinh() -> list:
    out = []
    W, Hh = 96, 112
    cx, cy = 48, 104
    fr = [_khung(W, Hh, lambda t, n=n: ve_goc_muc(t, cx, cy, n, seed=311), lambda t: _bong_dung(t, cx, cy, 8.5, 2.6), seed=311)
          for n in range(3)]
    fr.append(_khung(W, Hh, lambda t: ve_goc_muc_vo(t, cx, cy - 6, seed=312), seed=312, vien=False))
    out.append(_luu(fr, 4, "vat_the/c3_goc_muc.png", khung=[W, Hh], khung_px=[W, Hh], chan_px=[cx, cy],
                    hoat_canh={"hp3": [0], "hp2": [1], "hp1": [2], "vo": [3]}, thay="vat_the/vo_sanh.png", chuong=3,
                    dat="như vo_sanh: chan_px trùng giữa đáy ô `o`; xếp theo y",
                    ghi_chu="lớp vỏ chương 3 của `o` (THIET_KE_MAN §4.1: gốc cây mục). Khung theo props.hp 3/2/1; prop_broken → khung 3 "
                            "(vụn gỗ mục) dưới đất tới hết phòng. Viền mực ngoài ≈ 2 px logic + bóng = có luật (§3.4)"))
    H2 = Hh + 32
    cy2 = cy + 32
    bong = lambda t: _bong_dung(t, cx, cy2, 9.0, 2.2)  # noqa: E731
    fr = [_khung(W, H2, lambda t, s=s: ve_nam_phan(t, cx, cy2, s, seed=321), bong, seed=321) for s in (0, 1)]
    fr += [_khung(W, H2, lambda t, p=p: ve_nam_phan(t, cx, cy2, 2, pha=p, seed=321), bong, seed=321) for p in (0.0, 0.5)]
    fr.append(_khung(W, H2, lambda t: ve_nam_no(t, cx, cy2 - 6, seed=323), seed=323, vien=False))
    out.append(_luu(fr, 5, "vat_the/c3_nam_phan.png", khung=[W, H2], khung_px=[W, H2], chan_px=[cx, cy2],
                    hoat_canh={"hp2": [0], "hp1": [1], "chay": [2, 3], "no": [4]}, fps_goi_y={"chay": 8}, thay="vat_the/vo_dau.png", chuong=3,
                    dat="như vo_dau (khung cao hơn 8 px logic để chứa phấn bay)",
                    ghi_chu="lớp vỏ chương 3 của `x` (§4.1: nấm phấn — vỡ → mây độc tím xanh bán kính 24 px trong 3 s do F vẽ). props.fuse > 0 → "
                            "'chay' 8 fps (phồng, phun phấn); prop_exploded → khung 4 (vệt phấn) dưới đất. Đai SON = nguy hiểm"))
    H3 = 128
    cy3 = 120
    fr = [_khung(W, H3, lambda t, k=k: ve_to_ong(t, cx, cy3, k, seed=331), lambda t: _bong_dung(t, cx, cy3, 7.0, 2.4), seed=331)
          for k in range(4)]
    out.append(_luu(fr, 4, "vat_the/c3_to_ong.png", khung=[W, H3], khung_px=[W, H3], chan_px=[cx, cy3],
                    hoat_canh={"khep": [0], "he": [1], "mo": [2], "mo_het_ngoc": [3]}, thay="vat_the/so_tai_tuong.png", chuong=3,
                    dat="chan_px trùng giữa đáy ô `z`; cọc chạc cao ~27 px logic nhô lên ô trên (xếp theo y)",
                    ghi_chu="lớp vỏ chương 3 của `z` (§4.1: tổ ong mật, bắn rơi hồi 5% máu). khep/he = tổ treo, ong bay; mo = ong vờn nhiều "
                            "(lúc bắn được); mo_het_ngoc = tổ đã rơi vỡ dưới gốc, cọc VẪN ĐỨNG (vẫn chặn)"))
    fr = [_khung(W, H3, lambda t, s=s: ve_chieng(t, cx, cy3, s, seed=341), lambda t: _bong_dung(t, cx, cy3, 10.0, 2.4), seed=341)
          for s in range(3)]
    out.append(_luu(fr, 3, "vat_the/c3_chieng.png", khung=[W, H3], khung_px=[W, H3], chan_px=[cx, cy3],
                    hoat_canh={"san_sang": [0], "nghi": [1], "danh": [2]}, chuong=3,
                    dat="chan_px trùng giữa đáy ô `G` ((ô.x + 0,5)·16, (ô.y + 1)·16 − 2 px logic); giá cao ~28 px logic; xếp theo y",
                    ghi_chu="§4.1 chiêng rừng `G` trên giá: tới gần thì Long Quân đánh — sóng âm 48 px đẩy lùi + choáng 1 s, nghỉ 12 s. "
                            "san_sang = gong_ready; nghi = đang hồi (gong_cd > 0, sau 0,4 s đầu); danh = 0,4 s đầu sau khi đánh. Cung hồi + vòng "
                            "sóng âm do world_view vẽ thêm (không nướng)"))
    fr = [_khung(W, Hh, lambda t, p=p: ve_re_troi(t, cx, cy, 0, pha=p, seed=351), seed=351, vien=False) for p in (0.0, 0.5)]
    fr.append(_khung(W, Hh, lambda t: ve_re_troi(t, cx, cy, 2, seed=352), lambda t: _bong_dung(t, cx, cy, 7.5, 2.0), seed=352))
    fr.append(_khung(W, Hh, lambda t: ve_re_troi(t, cx, cy, 3, seed=353), lambda t: _bong_dung(t, cx, cy, 9.0, 2.6), seed=353))
    out.append(_luu(fr, 4, "vat_the/c3_re_troi.png", khung=[W, Hh], khung_px=[W, Hh], chan_px=[cx, cy],
                    hoat_canh={"nut": [0, 1], "troi": [2], "tuong": [3]}, fps_goi_y={"nut": 6}, chuong=3,
                    dat="một hình mỗi ô `t` / ROOT: chan_px trùng giữa đáy ô; tường rễ cao ~22 px logic nhô lên ô trên",
                    ghi_chu="§4.1 rễ trồi theo nhịp (props.root_walls): tide WARN → 'nut' nhấp 6 fps trên mọi ô `t`; ô thành Grid.ROOT → 'troi' "
                            "0,12 s rồi 'tuong' tới khi hạ. Ô `t` không trồi (có người đứng) không vẽ tường. Đất rễ nền đã nướng ở nen_phong/c3_*"))
    return out


def _nen_rung(w: int, h: int) -> "Image.Image":
    from PIL import Image
    p = os.path.join(chung.DIR_ASSETS, "nen_phong", "c3_01", "nen.png")
    if os.path.exists(p):
        src = Image.open(p).convert("RGBA").crop((700, 1300, 900, 1450))
        bg = Image.new("RGBA", (w, h))
        for y in range(0, h, src.height):
            for x in range(0, w, src.width):
                bg.paste(src, (x, y))
        return bg
    return Image.new("RGBA", (w, h), hex_rgb(CHUONG[3]["giay"]) + (255,))


def main() -> int:
    from PIL import Image
    muc = sinh()
    chung.ghi_khung_json()
    rows = []
    for ten, a in muc:
        im = Image.fromarray(a, "RGBA")
        nho = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
        w = im.width + nho.width + 48
        h = im.height + 16
        bg = _nen_rung(w, h)
        bg.alpha_composite(im, (8, 8))
        bg.alpha_composite(nho, (im.width + 32, 8 + im.height - nho.height))
        rows.append(bg)
    W = max(r.width for r in rows)
    S = Image.new("RGBA", (W, sum(r.height + 6 for r in rows)), (40, 40, 40, 255))
    y = 0
    for r in rows:
        S.alpha_composite(r, (0, y))
        y += r.height + 6
    print(chung.luu_out(S, "kgd_vat_the_c3.png"))
    _ = (GIAY_TOI, MUC)
    return 0


if __name__ == "__main__":
    sys.exit(main())
