#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Vật tương tác + cửa + lửa HD kiểu khắc gỗ (luồng D2; THIET_KE_MAN §3.4, API.md §16 Props). Texture ×4, `ti_le` 0,25.

Tờ (godot/assets/vat_the/, khung_hinh.json theo quy ước HD của luồng D: `khung` = cỡ một khung bằng px texture, neo `_px`):
  vo_sanh.png      `o` vò sành: 0 nguyên · 1 nứt (hp 2) · 2 nứt nặng (hp 1) · 3 mảnh vỡ (ô đã thành sàn, vẽ theo prop_broken)
  vo_dau.png       `x` vò dầu rái: 0 nguyên · 1 nứt · 2–3 cháy âm ỉ (nhấp, fuse > 0) · 4 vết cháy sau nổ
  so_tai_tuong.png `z` sò tai tượng: 0 khép · 1 hé · 2 mở có ngọc · 3 mở đã nhả ngọc
  luoi.png         `n` lưới chài trải sàn: 16 mặt nạ láng giềng × 2 trạng thái (hàng 0 nguyên, hàng 1 rách) — ô 64 × 64 (= 1 ô)
  cua_trong.png    cửa trống đồng 14 cánh (ô `D`, bất kỳ cột nào hàng 0): 0 đóng · 1–2 sáng dần · 3 mở
  lua.png          ngọn lửa nhấp 4 khung (bếp, lò rèn, đèn đá — điểm `lua` trong nen_phong/<id>/phong.json)
  bong_ngu_tinh.png bóng Ngư Tinh dưới nước (điểm nhấn động `dong.bong_ngu_tinh`)
Luật đọc được: vật có luật có viền mực + bóng; vò dầu mang SON (nguy hiểm), vò sành mang nghệ nhạt (trung tính).
Chạy: python3 tools/sinh_hinh/kgd_vat_the.py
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
import kgd_dao_cu as D  # noqa: E402
from kg_hinh import Hinh, bong_dat  # noqa: E402
from kg_khac import Bien, K, khoi_tron, muot, tron  # noqa: E402
from kg_mau import CHAM, CHAM_NHAT, GIAY, GIAY_TOI, MUC, NGHE, NGHE_NHAT, NHU, NHU_SANG, SON, SON_NHAT, TRANG  # noqa: E402

TI_LE = 1.0 / K


# ---------------------------------------------------------------- vò

def _than_vo(H, rong=1.0, cao=1.0):
    """Đa giác thân vò (gốc = đáy giữa, đơn vị px logic)."""
    r, c = rong, cao
    return muot([(-4.2 * r, 0), (-7.6 * r, -4 * c), (-8.4 * r, -9 * c), (-7.2 * r, -13.5 * c), (-4.2 * r, -16 * c), (-3.0 * r, -17.2 * c),
                 (3.0 * r, -17.2 * c), (4.2 * r, -16 * c), (7.2 * r, -13.5 * c), (8.4 * r, -9 * c), (7.6 * r, -4 * c), (4.2 * r, 0)], 4, kin=True)


def ve_vo_sanh(tr, cx, cy, nut=0, seed=0):
    """Vò sành đựng mắm (che tạm, vỡ được): thân nghệ nhạt vân gỗ, dải đục, miệng mực; nut 0/1/2 = vết nứt."""
    T = Bien(cx, cy, K)
    rnd = random.Random(seed + nut * 7)
    bong_dat(tr, cx + 1.5 * K, cy, 8.5 * K, 2.6 * K, a=0.32)
    H = Hinh(T, 0.9, seed)
    th = _than_vo(H)
    H.phan(th, NGHE_NHAT)
    H.gach(th, khoang=1.0, day=0.42, tu=0.58)
    # dải hoa văn: hai chỉ + răng cưa
    H.khac([(-8.0, -9.5), (8.0, -9.5)], 0.45)
    H.khac([(-7.4, -12.5), (7.4, -12.5)], 0.45)
    for i in range(7):
        x = -6.6 + i * 2.2
        H.khac_poly([(x, -9.8), (x + 2.0, -9.8), (x + 1.0, -12.0)])
    # miệng
    H.phan([(-3.4, -17.0), (3.4, -17.0), (3.0, -18.8), (-3.0, -18.8)], GIAY_TOI, vien=0.8)
    H.khoi(tron(0, -18.6, 2.4, 0.7, n=12))
    H.sang([(-6.4, -5), (-7.0, -10), (-5.6, -14)], 0.7, 0.2)
    if nut >= 1:
        H.net([(2.0, -16.5), (3.4, -13), (2.4, -10.5), (4.6, -7.5)], 0.55, 0.25)
    if nut >= 2:
        H.net([(-1.5, -16.8), (-3.6, -12.5), (-2.2, -9), (-4.8, -4.5), (-3.0, -1)], 0.6, 0.25)
        H.khoi([(4.6, -14.5), (7.4, -13.2), (7.8, -10.6), (5.8, -11.6)])   # mẻ miệng vỡ
    H.in_len(tr)


def ve_manh_vo(tr, cx, cy, seed=0, mau=NGHE_NHAT, chay=False):
    """Mảnh vò vỡ trên sàn (sau prop_broken): 6 mảnh cong viền mực + vệt mắm/dầu loang."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, K)
    if chay:
        tr.muc(lambda v: v.poly(khoi_tron(cx, cy - 2 * K, 11 * K, 5 * K, 12, 0.35, seed)), (cx - 60, cy - 50, cx + 60, cy + 30), a=0.55, lo=0.4)
    else:
        tr.mau(lambda v: v.poly(khoi_tron(cx, cy - 2 * K, 9 * K, 4 * K, 12, 0.3, seed)), (cx - 50, cy - 40, cx + 50, cy + 30),
               CHAM_NHAT if not chay else MUC, a=0.45, lech=(0, 0))
    H = Hinh(T, 0.7, seed)
    for i in range(6):
        a = i / 6 * 6.283 + rnd.uniform(-0.3, 0.3)
        d = rnd.uniform(3.5, 8.5)
        x, y = math.cos(a) * d, -2 + math.sin(a) * d * 0.5
        s = rnd.uniform(1.6, 3.0)
        P = [(x - s, y), (x - s * 0.3, y - s * 0.8), (x + s, y - s * 0.4), (x + s * 0.6, y + s * 0.5)]
        H.phan(P, MUC if chay else mau)
    H.in_len(tr)


def ve_vo_dau(tr, cx, cy, trang_thai=0, seed=0, pha=0.0):
    """Vò dầu rái (dầu xảm thuyền): thân MỰC, đai SON buộc dây, nút lá; 1 nứt rỉ dầu; 2–3 cháy âm ỉ (lửa son/nghệ ở miệng,
    khe nứt son); vòng đỏ r 28 do view vẽ (Telegraph)."""
    T = Bien(cx, cy, K)
    bong_dat(tr, cx + 1.5 * K, cy, 8.5 * K, 2.6 * K, a=0.32)
    H = Hinh(T, 0.9, seed)
    th = _than_vo(H, 1.0, 1.02)
    H.khoi(th)
    # đai son + dây chéo
    dai = [(-8.3, -8.0), (8.3, -8.0), (8.0, -11.2), (-8.0, -11.2)]
    H.phan(dai, SON, vien=0.6)
    for x in (-5, 0, 5):
        H.net([(x - 1.6, -8.0), (x + 1.6, -11.2)], 0.45)
    H.khac([(-6.8, -4.0), (-7.4, -6.6)], 0.5, het=True)
    H.khac([(-5.0, -13.4), (-6.6, -12.0)], 0.5, het=True)
    # nút lá chuối + dây
    H.phan([(-3.2, -17.3), (3.2, -17.3), (2.6, -20.4), (-2.6, -20.4)], GIAY_TOI, vien=0.7)
    H.net([(-3.0, -18.6), (3.0, -18.6)], 0.5)
    # giọt dầu chảy (đục trắng) — chữ ký "dầu"
    H.khac([(1.5, -16.8), (1.7, -13.6)], 0.7, 0.3, het=True)
    H.khac(tron(1.8, -12.8, 0.6, n=8) + [tron(1.8, -12.8, 0.6, n=8)[0]], 0.6, het=True)
    if trang_thai >= 1:
        H.khac([(3.4, -16.5), (4.6, -13.5), (3.6, -11.6)], 0.5, het=True)
        H.khac([(4.2, -7.6), (5.6, -4.8), (4.4, -2.0)], 0.5, het=True)
    if trang_thai >= 2:
        # khe nứt đỏ son phát sáng (in phủ, không quầng)
        H.nen([(3.2, -16.0), (4.6, -13.4), (3.8, -11.4), (4.3, -11.4), (5.2, -13.5), (3.8, -16.2)], SON)
        H.nen([(4.0, -7.4), (5.4, -4.8), (4.2, -2.2), (4.7, -2.2), (6.0, -4.9), (4.5, -7.6)], SON)
    H.in_len(tr)
    if trang_thai >= 2:
        D.ngon_lua(tr, cx, cy - 20.0 * K, K * 0.7, 1.0, seed + trang_thai, quang=False, pha=pha)


# ---------------------------------------------------------------- sò tai tượng

def ve_so(tr, cx, cy, trang_thai=0, seed=0):
    """Sò tai tượng: vỏ gợn sóng viền răng cưa (khép), hé khe mực, mở lộ thịt chàm nhạt + ngọc điệp."""
    T = Bien(cx, cy, K)
    bong_dat(tr, cx + 1.5 * K, cy, 11 * K, 3 * K, a=0.32)
    H = Hinh(T, 0.9, seed)
    mo = {0: 0.0, 1: 0.25, 2: 1.0, 3: 1.0}[trang_thai]
    # nửa dưới
    duoi = muot([(-11, -2), (-9, 1.5), (0, 3), (9, 1.5), (11, -2), (0, -1)], 3, kin=True)
    H.phan(duoi, GIAY_TOI)
    # nửa trên (mở thì nâng + ngả ra sau)
    nang = 2 + 9 * mo
    tren = [(-11, -2 - nang * 0.2), (-10, -7 - nang), (-5, -10 - nang), (0, -10.8 - nang), (5, -10 - nang), (10, -7 - nang), (11, -2 - nang * 0.2)]
    if mo > 0:
        # lòng sò
        long_ = muot([(-10, -2), (-6, -4.5 - nang * 0.6), (0, -5.5 - nang * 0.7), (6, -4.5 - nang * 0.6), (10, -2), (0, -0.5)], 3, kin=True)
        H.phan(long_, CHAM_NHAT if mo >= 1 else MUC, vien=0.6)
    H.phan(muot(tren + [(0, -2 - nang * 0.2)], 3, kin=True), GIAY)
    for x in (-7.5, -4, 0, 4, 7.5):
        H.net([(x * 0.3, -2.5 - nang * 0.2), (x, -9.5 - nang)], 0.45)
    H.gach(muot(tren + [(0, -2 - nang * 0.2)], 3, kin=True), khoang=1.1, day=0.4, tu=0.6)
    # răng cưa mép
    for i in range(9):
        x = -9.5 + i * 2.4
        H.khoi([(x - 1.0, -2 - nang * 0.2), (x + 1.0, -2 - nang * 0.2), (x, -0.4 - nang * 0.2)])
    if mo >= 1 and trang_thai == 2:
        H.phan(tron(0, -3.4 - nang * 0.45, 2.6, n=16), TRANG, vien=0.6)
        H.sang_poly(tron(-0.8, -4.2 - nang * 0.45, 0.8, n=8))
    H.in_len(tr)


# ---------------------------------------------------------------- lưới chài trải sàn

def ve_luoi_o(tr, mask: int, rach: bool, seed: int):
    """Một ô lưới 64 × 64 px (mắt lưới chéo tuần hoàn 16 px → ghép liền ô), dây viền ở cạnh không giáp ô lưới, phao nghệ ở góc."""
    rnd = random.Random(seed * 31 + mask)
    S = 64

    def vong(x):
        """Lưới VÕNG giữa hai cọc (mỗi ô một nhịp, bằng 0 ở mép ô → ghép liền): độ võng theo x (review lượt 1: lưới caro vuông)."""
        return 5.0 * math.sin(math.pi * (x % S) / S)

    def f(v):
        # mắt lưới thoi (chéo) võng xuống giữa nhịp, nút thắt ở giao điểm
        for k in range(-S, 2 * S + 1, 16):
            v.duong([(k + t * S / 16, t * S / 16 + vong(k + t * S / 16)) for t in range(17)], 1.9)
            v.duong([(k + t * S / 16, S - t * S / 16 + vong(k + t * S / 16)) for t in range(17)], 1.9)
        for x in range(0, S + 1, 16):
            for y in range(0, S + 1, 16):
                v.tron(x + 8, y + 8 + vong(x + 8), 2.2)
    mesh, _, _ = tr.mat_na(f, (0, 0, S, S), ss=3)
    if rach:
        # lỗ rách MÉP CỨNG (in được bằng ván — không mảng mờ): cắt đứt sợi theo đa giác méo, đầu sợi đứt tua ra bằng nét mực
        lo_ds = [khoi_tron(rnd.uniform(10, 54), rnd.uniform(10, 54), rnd.uniform(9, 15), rnd.uniform(8, 13), 9, 0.35,
                           rnd.randint(0, 9999)) for _ in range(3)]
        lo_m, _, _ = tr.mat_na(lambda v: [v.poly(P) for P in lo_ds], (0, 0, S, S), ss=3)
        cat = (lo_m > 0.5).astype(np.float32)
        mesh = mesh * (1 - cat)

        def tua(v):
            for P in lo_ds:
                cx = sum(p[0] for p in P) / len(P)
                cy = sum(p[1] for p in P) / len(P)
                Q = muot(P, 3, kin=True)
                for i in range(0, len(Q), 2):
                    x, y = Q[i]
                    xi, yi = int(min(S - 1, max(0, x))), int(min(S - 1, max(0, y)))
                    if mesh[yi, xi] < 0.35 and mesh[min(S - 1, yi + 1), xi] < 0.35:
                        continue
                    dx, dy = cx - x, cy - y
                    L = math.hypot(dx, dy) + 1e-6
                    g = math.atan2(dy, dx) + rnd.uniform(-0.6, 0.6)
                    n = rnd.uniform(3.0, 6.0)
                    v.net([(x, y), (x + math.cos(g) * n * 0.5 + rnd.uniform(-1, 1), y + math.sin(g) * n * 0.5),
                           (x + math.cos(g) * n, y + math.sin(g) * n)], 1.6, 0.3)
        tm, _, _ = tr.mat_na(tua, (0, 0, S, S), ss=3)
        mesh = np.maximum(mesh, tm * (cat > 0.5))
    tr.nhan(mesh, 0, 0, MUC, 0.88, mep=0.25, lo=0.25)

    def day(v):
        # 1 Bắc, 2 Đông, 4 Nam, 8 Tây: bit bật = láng giềng cũng là lưới → không vẽ dây cạnh đó. Dây giềng trên/dưới VÕNG
        # theo nhịp cọc (cùng hàm vong), dây hai đầu thẳng.
        canh = {1: [(t * S / 16, 4 + vong(t * S / 16) * 0.9) for t in range(17)], 2: [(S - 3, 0), (S - 3, S)],
                4: [(t * S / 16, S - 4 + vong(t * S / 16) * 0.5) for t in range(17)], 8: [(3, 0), (3, S)]}
        for bit, seg in canh.items():
            if not (mask & bit):
                if rach and rnd.random() < 0.5:
                    a, b = seg[0], seg[-1]
                    m = ((a[0] + b[0]) / 2 + rnd.uniform(-8, 8), (a[1] + b[1]) / 2 + rnd.uniform(-8, 8))
                    v.net([a, m], 5.0, 2.0)
                else:
                    v.net(seg, 5.0, 5.0)
    dm, _, _ = tr.mat_na(day, (0, 0, S, S), ss=3)
    tr.nhan(dm, 0, 0, MUC, 1.0, mep=0.3, lo=0.3)

    def xoan_day(v):
        for t in np.linspace(0.04, 0.96, 12):
            x = S * t
            for bit, y in ((1, 4 + vong(x) * 0.9), (4, S - 4 + vong(x) * 0.5)):
                if not (mask & bit):
                    v.duong([(x - 1.2, y - 1.2), (x + 1.2, y + 1.2)], 0.9)
        for bit, x in ((2, S - 3), (8, 3)):
            if not (mask & bit):
                for y in np.linspace(4, S - 4, 7):
                    v.duong([(x - 1.2, y - 1.2), (x + 1.2, y + 1.2)], 0.9)
    xm, _, _ = tr.mat_na(xoan_day, (0, 0, S, S), ss=3)
    tr.phu(xm * dm, 0, 0, GIAY_TOI, 0.9)

    def tron_in(x, y, r_ngoai, r_trong, mau):
        m, x0, y0 = tr.mat_na(lambda v: v.tron(x, y, r_ngoai), (0, 0, S, S), ss=3)
        tr.phu(m, x0, y0, MUC, 1.0)
        m, x0, y0 = tr.mat_na(lambda v: v.tron(x, y, r_trong), (0, 0, S, S), ss=3)
        tr.phu(m, x0, y0, mau, 1.0)
    if not (mask & 1):
        # giềng trên: CỌC TRE ở mỗi mép nhịp (nửa cọc mỗi ô → ghép thành cọc đủ; đầu lưới thì cọc nằm trọn trong ô) + PHAO nghệ
        # giữa nhịp (chỗ dây võng thấp nhất) — "lưới căng trên cọc có phao, võng xuống" như mockup_tran
        for xc in ((7 if not (mask & 8) else 0), (S - 7 if not (mask & 2) else S)):
            m, x0, y0 = tr.mat_na(lambda v, xc=xc: (v.chu_nhat(xc - 3.6, 0, xc + 3.6, 22), v.tron(xc, 1.5, 3.6)), (0, 0, S, S), ss=3)
            tr.phu(m, x0, y0, MUC, 1.0)
            m, x0, y0 = tr.mat_na(lambda v, xc=xc: (v.chu_nhat(xc - 1.4, 2, xc + 0.6, 20), v.duong([(xc - 3, 10), (xc + 3, 10)], 1.2)),
                                  (0, 0, S, S), ss=3)
            tr.phu(m, x0, y0, GIAY_TOI, 0.85)
        if not rach:
            tron_in(S / 2, 4 + vong(S / 2) * 0.9, 6.8, 4.8, NGHE)
    if not (mask & 4) and not rach:
        # giềng chì dưới: chì mực nhỏ
        for x in (S * 0.25, S * 0.75):
            m, x0, y0 = tr.mat_na(lambda v, x=x: v.elip(x, S - 4 + vong(x) * 0.5, 3.6, 2.6), (0, 0, S, S), ss=3)
            tr.phu(m, x0, y0, MUC, 1.0)


# ---------------------------------------------------------------- cửa trống đồng

CUA_W, CUA_H = 320, 224
CUA_CHAN = (160, 192)   # đáy hàng tường 0 giữa 3 ô D (px trong khung) — khung nhô 8 px logic xuống hàng 1


def ve_cua(tr, khung: int):
    """Cửa trống đồng 14 cánh trên kè đá: 0 đóng (đồng xỉn) · 1 sáng · 2 sáng nhũ · 3 mở (mặt trống tách đôi, lộ lối tối có bậc)."""
    cx, cy = CUA_CHAN
    r = 15.5 * K
    tx, ty = cx, cy - 10 * K
    # khung cổng đá: hai trụ + đà
    def da(v):
        for s in (-1, 1):
            x = cx + s * 24 * K
            v.poly([(x - 5 * K, cy + 2 * K), (x + 5 * K, cy + 2 * K), (x + 4.4 * K, cy - 34 * K), (x - 4.4 * K, cy - 34 * K)])
        v.poly([(cx - 31 * K, cy - 31 * K), (cx + 31 * K, cy - 31 * K), (cx + 28 * K, cy - 38 * K), (cx - 28 * K, cy - 38 * K)])
    m, x0, y0 = tr.mat_na(da, (0, 0, CUA_W, CUA_H))
    tr.phu(m, x0, y0, GIAY_TOI, 1.0)
    tr.nhan(m, x0, y0, GIAY_TOI, 0.6, van=0.6)

    def da_muc(v):
        for s in (-1, 1):
            x = cx + s * 24 * K
            v.duong([(x - 5 * K, cy + 2 * K), (x - 4.4 * K, cy - 34 * K), (x + 4.4 * K, cy - 34 * K), (x + 5 * K, cy + 2 * K)], 3.4)
            for i in range(5):
                y = cy - 4 * K - i * 6 * K
                v.poly([(x - 2.6 * K, y), (x + 2.6 * K, y), (x, y - 4 * K)])
        v.duong([(cx - 31 * K, cy - 31 * K), (cx + 31 * K, cy - 31 * K)], 3.4)
    tr.muc(da_muc, (0, 0, CUA_W, CUA_H), a=1.0, lo=0.35)
    tr.gach(lambda v: [v.poly([(cx + s * 24 * K + 0.5 * K, cy + 2 * K), (cx + s * 24 * K + 5 * K, cy + 2 * K),
                               (cx + s * 24 * K + 4.4 * K, cy - 34 * K), (cx + s * 24 * K + 0.5 * K, cy - 34 * K)]) for s in (-1, 1)],
            (0, 0, CUA_W, CUA_H), goc=-0.785, khoang=7, day=2.0, a=0.75)
    if khung == 3:
        # lối mở: hốc tối + bậc đá + gợn nước lấp lánh
        m, x0, y0 = tr.mat_na(lambda v: v.tron(tx, ty, r * 0.98), (0, 0, CUA_W, CUA_H))
        tr.phu(m, x0, y0, MUC, 1.0)

        def bac(v):
            for i in range(4):
                y = ty + r * (0.15 + i * 0.2)
                w = r * (0.35 + i * 0.16)
                v.net([(tx - w, y), (tx + w, y)], 3.0, 3.0)
        m, x0, y0 = tr.mat_na(bac, (0, 0, CUA_W, CUA_H))
        tr.phu(m, x0, y0, GIAY_TOI, 0.75)
        # hai nửa mặt trống trượt sang hai bên (in như mặt trống, cắt nửa)
        for s in (-1, 1):
            sub = KK.khung(CUA_W, CUA_H, lambda t2: D.mat_trong(t2, tx, ty, r, sang=1.0, quang=False, nhu=True), seed=5)
            a = sub[..., 3].astype(np.float32) / 255
            half = np.zeros_like(a)
            if s < 0:
                half[:, :int(tx)] = 1
            else:
                half[:, int(tx):] = 1
            a = a * half
            sh = int(s * r * 0.9)
            a = np.roll(a, sh, axis=1)
            rgb = np.roll(sub[..., :3].astype(np.float32) / 255, sh, axis=1)
            tr.img = tr.img * (1 - a[..., None]) + rgb * a[..., None] if not tr.trong else tr.img
            if tr.trong:
                al = tr.a[..., None]
                a_moi = a[..., None] + al * (1 - a[..., None])
                tr.img = np.where(a_moi > 1e-6, (a[..., None] * rgb + al * (1 - a[..., None]) * tr.img) / np.maximum(a_moi, 1e-6), 0)
                tr.a = a_moi[..., 0]
        return
    D.mat_trong(tr, tx, ty, r, sang=[0.1, 0.6, 1.0][khung], quang=False, nhu=(khung == 2))
    if khung >= 1:
        # vòng sáng in nghệ quanh mặt trống (không quầng số): 1–2 vòng nét đứt
        def vong(v):
            n = 28
            for i in range(n):
                if i % 2:
                    continue
                a0, a1 = i / n * 6.283, (i + 0.8) / n * 6.283
                pts = [(tx + math.cos(a0 + (a1 - a0) * t) * r * 1.14, ty + math.sin(a0 + (a1 - a0) * t) * r * 1.14) for t in np.linspace(0, 1, 6)]
                v.net(pts, 4.0 if khung == 2 else 2.6, 4.0 if khung == 2 else 2.6)
        m, x0, y0 = tr.mat_na(vong, (0, 0, CUA_W, CUA_H))
        tr.phu(m, x0, y0, NGHE, 1.0)


# ---------------------------------------------------------------- bóng Ngư Tinh

def ve_bong_ngu_tinh(tr, w, h):
    """Bóng Ngư Tinh khổng lồ dưới nước (đầu lên trên): khối mực mờ có vây, đuôi chẻ, vân vảy đục."""
    cx = w / 2

    def f(v):
        body = [(cx, 20)]
        for i in range(1, 21):
            t = i / 20
            y = 20 + t * (h - 200)
            ww = (w * 0.3) * math.sin(math.pi * min(1, t * 1.15)) ** 0.6 + 6
            body.append((cx + ww + math.sin(t * 6) * 6, y))
        for i in range(20, 0, -1):
            t = i / 20
            y = 20 + t * (h - 200)
            ww = (w * 0.3) * math.sin(math.pi * min(1, t * 1.15)) ** 0.6 + 6
            body.append((cx - ww + math.sin(t * 6) * 6, y))
        v.poly(muot(body, 3, kin=True))
        # đuôi chẻ
        yb = h - 190
        v.poly([(cx - 8, yb), (cx - w * 0.42, h - 10), (cx - w * 0.12, h - 70), (cx, h - 40), (cx + w * 0.12, h - 70), (cx + w * 0.42, h - 10), (cx + 8, yb)])
        # vây ngực
        for s in (-1, 1):
            v.poly([(cx + s * w * 0.22, 230), (cx + s * w * 0.5, 330), (cx + s * w * 0.46, 380), (cx + s * w * 0.2, 320)])
    m, x0, y0 = tr.mat_na(f, (0, 0, w, h))

    def vay(v):
        for y in range(120, h - 220, 34):
            for x in range(int(cx - w * 0.25), int(cx + w * 0.25), 30):
                v.net([(x - 12, y), (x, y + 10), (x + 12, y)], 3.0, 3.0)
    vm, _, _ = tr.mat_na(vay, (0, 0, w, h))
    tr.nhan(m * (1 - vm * 0.6), x0, y0, MUC, 0.42, mep=0.3)
    # mắt (đục)
    for s in (-1, 1):
        mm, a, b = tr.mat_na(lambda v, s=s: v.elip(cx + s * w * 0.13, 70, 10, 6), (0, 0, w, h))
        tr.xoa(mm, a, b, 0.7)


# ---------------------------------------------------------------- xuất

def _to(frames, cot):
    return KK.to(frames, cot)


def sinh() -> list:
    out = []
    # vò sành
    W, Hh = 96, 112
    cx, cy = 48, 104
    fr = [KK.khung(W, Hh, lambda t, n=n: ve_vo_sanh(t, cx, cy, n, seed=11), seed=11) for n in range(3)]
    fr.append(KK.khung(W, Hh, lambda t: ve_manh_vo(t, cx, cy - 6, seed=12), seed=12))
    to = _to(fr, 4)
    chung.luu(to, "vat_the/vo_sanh.png")
    chung.dang_ky("vat_the/vo_sanh.png", khung=[W, Hh], khung_px=[W, Hh], ti_le=TI_LE, cot=4, hang=1, chan_px=[cx, cy],
                  hoat_canh={"hp3": [0], "hp2": [1], "hp1": [2], "vo": [3]},
                  dat="chan_px trùng giữa đáy ô `o` (x = (ô.x + 0,5)·16, y = (ô.y + 1)·16 − 2 px logic); xếp theo y như quái",
                  ghi_chu="khung theo props.hp (3/2/1); prop_broken → khung 3 vẽ dưới đất tới hết phòng. Có viền = có luật (THIET_KE_MAN §3.4)")
    out.append(("vat_the/vo_sanh.png", to, 1))
    # vò dầu
    fr = [KK.khung(W, Hh + 32, lambda t, s=s: ve_vo_dau(t, cx, cy + 32, s, seed=21), seed=21) for s in (0, 1)]
    fr += [KK.khung(W, Hh + 32, lambda t, p=p: ve_vo_dau(t, cx, cy + 32, 2, seed=21, pha=p), seed=22) for p in (0.0, 0.5)]
    fr.append(KK.khung(W, Hh + 32, lambda t: ve_manh_vo(t, cx, cy + 26, seed=23, chay=True), seed=23))
    to = _to(fr, 5)
    chung.luu(to, "vat_the/vo_dau.png")
    chung.dang_ky("vat_the/vo_dau.png", khung=[W, Hh + 32], khung_px=[W, Hh + 32], ti_le=TI_LE, cot=5, hang=1, chan_px=[cx, cy + 32],
                  hoat_canh={"hp2": [0], "hp1": [1], "chay": [2, 3], "no": [4]}, fps_goi_y={"chay": 8},
                  dat="như vo_sanh (khung cao hơn 8 px logic để chứa lửa)",
                  ghi_chu="props.fuse > 0 → 'chay' (nhấp 8 fps) + vòng đỏ Telegraph r 28 của lõi; prop_exploded → khung 4 (vết cháy) dưới đất; "
                          "nổ: fx nổ của luồng D")
    out.append(("vat_the/vo_dau.png", to, 1))
    # sò
    W2, H2 = 112, 96
    c2 = (56, 84)
    fr = [KK.khung(W2, H2, lambda t, s=s: ve_so(t, c2[0], c2[1], s, seed=31), seed=31) for s in range(4)]
    to = _to(fr, 4)
    chung.luu(to, "vat_the/so_tai_tuong.png")
    chung.dang_ky("vat_the/so_tai_tuong.png", khung=[W2, H2], khung_px=[W2, H2], ti_le=TI_LE, cot=4, hang=1, chan_px=list(c2),
                  hoat_canh={"khep": [0], "he": [1], "mo": [2], "mo_het_ngoc": [3]},
                  dat="chan_px trùng giữa đáy ô `z`", ghi_chu="props.clam_state + clam_used: mở mà đã nhả ngọc → khung 3")
    out.append(("vat_the/so_tai_tuong.png", to, 1))
    # lưới
    tiles = []
    for rach in (False, True):
        for mask in range(16):
            tiles.append(KK.khung(64, 64, lambda t, mask=mask, rach=rach: ve_luoi_o(t, mask, rach, 41), seed=41))
    to = _to(tiles, 16)
    chung.luu(to, "vat_the/luoi.png")
    chung.dang_ky("vat_the/luoi.png", khung=[64, 64], khung_px=[64, 64], ti_le=TI_LE, cot=16, hang=2,
                  chon="ô = mặt nạ + 16 × trạng thái; mặt nạ = 1 (Bắc là lưới) + 2 (Đông) + 4 (Nam) + 8 (Tây); hàng 0 nguyên, hàng 1 rách",
                  dat="góc trên-trái khung = góc trên-trái ô `n` (phủ đúng ô); lớp sàn (dưới nhân vật)",
                  ghi_chu="Hóa Rồng xé lưới → ô thành sàn; vẽ hàng 1 (rách) ở ô vừa xé tới hết phòng nếu muốn để lại dấu")
    out.append(("vat_the/luoi.png", to, 1))
    # cửa
    fr = [KK.khung(CUA_W, CUA_H, lambda t, k=k: ve_cua(t, k), seed=51) for k in range(4)]
    to = _to(fr, 4)
    chung.luu(to, "vat_the/cua_trong.png")
    chung.dang_ky("vat_the/cua_trong.png", khung=[CUA_W, CUA_H], khung_px=[CUA_W, CUA_H], ti_le=TI_LE, cot=4, hang=1, chan_px=list(CUA_CHAN),
                  hoat_canh={"dong": [0], "sang": [1, 2], "mo": [3]}, fps_goi_y=8,
                  dat="chan_px = giữa đáy 3 ô `D` (x = (cột D giữa + 0,5)·16, y = 16 px logic); thay tiles/cua_dong.png. "
                      "Phần trên y < 0 nằm dưới dải HUD.",
                  ghi_chu="sạch phòng: 0 → 1 → 2 (sáng dần, ~0,3 s) → 3 (mở) giữ tới khi qua cửa")
    out.append(("vat_the/cua_trong.png", to, 1))
    # lửa
    fr = [KK.khung(96, 144, lambda t, p=p: D.ngon_lua(t, 48, 136, K * 1.4, 1.0, 61, quang=False, pha=p), seed=61) for p in (0, 0.25, 0.5, 0.75)]
    to = _to(fr, 4)
    chung.luu(to, "vat_the/lua.png")
    chung.dang_ky("vat_the/lua.png", khung=[96, 144], khung_px=[96, 144], ti_le=TI_LE, cot=4, hang=1, chan_px=[48, 136],
                  hoat_canh={"chay": [0, 1, 2, 3]}, fps_goi_y=8,
                  dat="điểm `lua[]` của nen_phong/<id>/phong.json: chân lửa tại (x, y) px logic phòng, scale thêm × `co`",
                  ghi_chu="quầng nghệ đã nướng vào nền; lửa chỉ là khung nhấp (không bloom — 06 §0.1)")
    out.append(("vat_the/lua.png", to, 1))
    # Miếu + đèn đá HD (thay tờ pixel của vat_the.py — review M1: Miếu pixel cạnh sprite HD ở đường dự phòng). Phòng Miếu đã
    # nướng sẵn trong nen_phong/chung_mieu; hai tờ này chỉ cho đường dự phòng (sơ đồ Miếu chưa nướng), cùng tên tờ cũ.
    fr = [KK.khung(128, 128, lambda t, sg=sg: D.am_mieu(t, 64, 124, K * 0.8, sang=sg, seed=81), seed=81) for sg in (0.35, 1.0)]
    to = _to(fr, 2)
    chung.luu(to, "vat_the/mieu.png")
    chung.dang_ky("vat_the/mieu.png", khung=[128, 128], khung_px=[128, 128], ti_le=TI_LE, cot=2, hang=1, chan_px=[64, 124],
                  hoat_canh={"nhang": [0, 1]}, fps_goi_y=2, neo_khoi_px=[[58, 70], [64, 70], [70, 70]],
                  dat="chan_px = giữa đáy khối 2 × 2 ô 'M' (khung 32 × 32 px logic phủ đúng khối, đáy chạm đáy khối); xếp theo y",
                  ghi_chu="dự phòng khi sơ đồ Miếu chưa nướng (chung_mieu đã nướng vào nền). Khói hương: hạt bốc từ neo_khoi_px "
                          "(alpha 0,4 → 0, lên 24 px logic, lắc ±3 px); không bao giờ vỡ")
    out.append(("vat_the/mieu.png", to, 1))
    fr = [KK.khung(64, 128, lambda t, p=p: (D.den_da(t, 32, 124, K, lua=False, seed=82),
                                           D.ngon_lua(t, 32, 124 - 20.5 * K, K * 0.55, 1.0, 82, quang=False, pha=p)), seed=82)
          for p in (0.0, 0.5)]
    to = _to(fr, 2)
    chung.luu(to, "vat_the/den_da.png")
    chung.dang_ky("vat_the/den_da.png", khung=[64, 128], khung_px=[64, 128], ti_le=TI_LE, cot=2, hang=1, chan_px=[32, 124],
                  hoat_canh={"lua": [0, 1]}, fps_goi_y=4, neo_lua_px=[32, 42],
                  dat="chan_px = giữa đáy ô '#' đứng riêng trong phòng Miếu; nhô lên ô trên (xếp theo y)",
                  ghi_chu="dự phòng khi sơ đồ Miếu chưa nướng; ô '#' vẫn là tường (chặn đi, chặn đạn) — chỉ thay hình")
    out.append(("vat_the/den_da.png", to, 1))
    # bóng Ngư Tinh
    bw, bh = 256, 1024
    fr = KK.khung(bw, bh, lambda t: ve_bong_ngu_tinh(t, bw, bh), seed=71)
    chung.luu(fr, "vat_the/bong_ngu_tinh.png")
    chung.dang_ky("vat_the/bong_ngu_tinh.png", khung=[bw, bh], khung_px=[bw, bh], ti_le=TI_LE, cot=1, hang=1, tam_px=[bw // 2, bh // 2],
                  ghi_chu="đầu hướng LÊN; điểm nhấn động dong[loai=bong_ngu_tinh]: lướt dọc vùng `vung` mỗi ~20 s, ≤ 8 px/s, "
                          "chỉ trên nước (cắt theo ô ~), alpha sẵn ~0,4; tắt khi 'Giảm chuyển động' (THIET_KE_MAN §3.5)")
    out.append(("vat_the/bong_ngu_tinh.png", fr, 0.25))
    return out


def main() -> int:
    muc = sinh()
    chung.ghi_khung_json()
    # tờ xem: trên nền cát
    from PIL import Image
    tiles = []
    for ten, a, k in muc:
        im = Image.fromarray(a, "RGBA")
        if k != 1:
            im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
        bg = Image.fromarray(KK.nen(im.width + 16, im.height + 16, "cat"), "RGBA")
        bg.alpha_composite(im, (8, 8))
        tiles.append(bg)
    W = max(t.width for t in tiles)
    Ht = sum(t.height + 6 for t in tiles)
    S = Image.new("RGBA", (W, Ht), (60, 60, 60, 255))
    y = 0
    for t in tiles:
        S.alpha_composite(t, (0, y))
        y += t.height + 6
    p = chung.luu_out(S, "kgd_vat_the.png")
    print(p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
