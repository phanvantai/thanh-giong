#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""TRANH TRUYỆN chương 5 "Ngựa sắt" t13–t16 — Khắc gỗ & Mực HD (bản mở rộng 1.2, docs/11 §2 #12, #16, §4).

Cùng khuôn tools/sinh_hinh/kgd_tranh_c4.py (t9–t12): 1024 × 768 (256 × 192 logic ×4, ti_le 0,25), giấy điệp, bóng mực khắc gỗ;
ghép lại nét người của t7–t8 (dân đội mũ lông chim) và bóng Hùng Vương của t10 / t12.

  tranh/t13_ong_lao.png      "Ông lão" (tuong_truyen, N1 「乃知其龍君也」): đàn tế có khói hương; bóng Hùng Vương (CHỈ LÀ BÓNG) quỳ
                             trước đàn; ông lão (bóng) bay lên giữa mây xoắn, vệt mây cuộn như thân rồng — ấy là Long Quân.
  tranh/t14_cau_be.png       "Cậu bé làng Đổng" (tuong_truyen, N1 + N7): nhà sàn làng Đổng; mẹ đứng gọi; cậu bé ngồi; bóng sứ giả
                             (CHỈ LÀ BÓNG) cầm cờ đứng ở ngõ; ngựa sắt và nón sắt vua đúc đặt bên sân; xóm giềng gùi cơm tới.
  tranh/t15_thien_tuong.png  "Thiên Tướng" (tuong_truyen, N1 「賊眾奔走，餘黨皆羅拜」): núi Trâu Sơn; Gióng lớn bổng cưỡi ngựa sắt phun
                             lửa nghệ (N7) xông lên; bên phải giặc CHỈ LÀ BÓNG KHÔNG MẶT, mờ như khói — kẻ chạy tan, kẻ quỳ xin hàng.
                             Không vũ khí trên tay ai, không ai ngã, không máu (docs/11 §2 #6, #12 "tranh không nhắc vũ khí").
  tranh/t16_nui_soc.png      "Núi Sóc" (tuong_truyen, N1 「朔山，乃脫衣騎馬升天」): trời SÁNG — mặt trời quầng nghệ, tia sáng; Gióng cưỡi
                             ngựa bay chéo lên trời; tấm áo để lại trên đá núi Sóc; dân làng nhỏ dưới chân núi ngước nhìn.

Luật hình (docs/11 §2 #16): Hùng Vương và sứ giả chỉ là bóng; dân làng không gặp nguy; ngựa sắt không bị thương; cảnh bay về trời
sáng sủa, không giống cảnh chết; không cảnh chết nào (bỏ 「殷王死陣前」).
Chạy: python3 tools/sinh_hinh/kgd_tranh_c5.py [--chi=t13,t14]. Xem thử: tools/out/kgd_tranh_t13.png … (100% + 33%). Tất định.
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import chung  # noqa: E402
import kgd_dao_cu as D  # noqa: E402
import kgd_man as M  # noqa: E402
import kgd_tranh as T  # noqa: E402
import kgd_tranh_c4 as C4  # noqa: E402
from kg_hinh import Hinh  # noqa: E402
from kg_khac import Bien, Tranh, muot, tron, xoan  # noqa: E402
from kg_mau import CHAM, GIAY, GIAY_TOI, LUA_CAO, NGHE, NGHE_NHAT, TRANG  # noqa: E402

TW, TH = T.TW, T.TH


# ---------------------------------------------------------------- nét dùng chung

def _bong_su_gia(tr, x, y, k, lat=False):
    """Sứ giả — CHỈ LÀ BÓNG (docs/11 §2 #16): khối mực đứng, áo dài, khăn vấn; tay cầm cán cờ đuôi nheo. Không mặt, không nét trong."""
    H = Hinh(Bien(x, y, k, lat=lat), 0.0)
    H.khoi(muot([(-3.8, 0), (-3.2, -9), (-2.4, -15.5), (2.4, -15.5), (3.2, -9), (3.8, 0)], 3, kin=True))
    H.khoi(tron(0.0, -18.0, 2.3))
    H.khoi(tron(0.0, -20.0, 2.6, 1.2))                                # khăn vấn
    H.net([(2.0, -13.0), (5.0, -12.0)], 1.0, 0.8)                     # tay ra cán cờ
    H.net([(5.4, 0.0), (5.4, -30.0)], 0.6, 0.5)                       # cán cờ
    H.khoi([(5.4, -30.0), (14.0, -27.6), (9.0, -26.0), (13.0, -24.0), (5.4, -23.0)])   # cờ đuôi nheo
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)


def _bong_vua_quy(tr, x, y, k, lat=False):
    """Hùng Vương quỳ khấn trước đàn — CHỈ LÀ BÓNG: thân cúi, hai tay chắp đưa lên, mũ lông chim cao."""
    H = Hinh(Bien(x, y, k, lat=lat), 0.0)
    H.khoi(muot([(-6.0, 0), (-6.4, -5), (-4.0, -11), (0.6, -13.6), (3.4, -11), (2.6, -4), (4.0, 0)], 3, kin=True))
    H.khoi(tron(2.6, -15.6, 2.3))
    for j in range(7):
        a = math.radians(-165 + j * 22)
        H.net([(2.4, -17.4), (2.4 + math.cos(a) * 10, -17.4 + math.sin(a) * 11)], 0.9, 0.2)
    H.net([(2.4, -11.6), (6.0, -14.4), (7.0, -17.4)], 1.1, 0.8)       # tay chắp đưa lên
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)


def _ong_lao_bay(tr, x, y, k):
    """Ông lão (Long Quân hiện hình) bay lên — bóng mực áo dài bay phần phật, râu dài; mây cuộn quanh chân."""
    H = Hinh(Bien(x, y, k, goc=-0.12), 0.0)
    H.khoi(muot([(-3.0, 0), (-5.0, 4.0), (-1.0, 3.0), (2.0, 6.0), (4.0, 1.0), (3.0, -9), (2.0, -15), (-2.0, -15), (-3.4, -8)], 3, kin=True))
    H.khoi(tron(0.0, -17.6, 2.4))
    H.net([(0.6, -16.0), (1.6, -12.0), (1.0, -8.6)], 1.2, 0.2)       # râu dài
    H.net([(2.0, -13.0), (6.0, -18.0), (8.0, -22.0)], 1.0, 0.7)       # tay giơ lên trời
    H.net([(-2.0, -13.0), (-6.0, -11.0), (-9.0, -12.0)], 1.0, 0.7)
    H.sang([(0.0, -14.0), (0.0, -2.0)], 0.4, 0.2, mau=GIAY)           # vạt áo (nét đục)
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)


def _vet_rong_may(tr, pts, w=26.0, a=0.55):
    """Vệt mây cuộn như thân rồng (chàm nhạt, viền mực mảnh) — dấu Long Quân bay về, không vẽ thành rồng đánh nhau."""
    P = muot(pts, 5)
    tr.mau(lambda v: v.net(P, 0, wfn=lambda t: w * (0.25 + 0.75 * math.sin(math.pi * t) ** 0.6)),
           (min(p[0] for p in P) - 40, min(p[1] for p in P) - 40, max(p[0] for p in P) + 40, max(p[1] for p in P) + 40),
           CHAM, a=a, lech=(0, 0), van=0.3)
    tr.muc(lambda v: v.net(P, 2.0, 0.8), (min(p[0] for p in P) - 10, min(p[1] for p in P) - 10, max(p[0] for p in P) + 10,
                                          max(p[1] for p in P) + 10), a=0.6)


def _ngua_sat(tr, x, y, k, lat=False, goc=0.0, phi=True, lua=False, cuoi=True, non=True):
    """Ngựa sắt (N1 「鐵馬」, N7 phun lửa): khối mực đặc, nét giấy đục là mạch sắt rèn; phi (chân duỗi trước sau) hoặc đứng.
    cuoi = có Gióng cưỡi (lớn bổng, nón sắt, áo vải); lua = phun luồng lửa nghệ (N7). (x, y) = móng sau; đầu ngựa về +x."""
    H = Hinh(Bien(x, y, k, lat=lat, goc=goc), 0.0)
    # thân + cổ + đầu
    H.khoi(muot([(-10, -14), (-6, -19), (6, -19.5), (11, -21), (15, -28), (19, -30), (21, -27), (17, -23), (14, -16), (8, -11.5),
                 (-6, -11), (-11, -12)], 3, kin=True))
    if phi:
        H.net([(-8, -12), (-13, -6), (-17, -2)], 2.2, 1.2)             # chân sau duỗi
        H.net([(-5, -12), (-6, -6), (-9, 0)], 2.0, 1.2)
        H.net([(9, -13), (15, -10), (19, -12)], 2.0, 1.2)               # chân trước chồm
        H.net([(7, -12), (11, -6), (15, -5)], 2.0, 1.2)
    else:
        for xx in (-8, -5, 7, 10):
            H.net([(xx, -12), (xx + 0.3, -6), (xx, 0)], 2.0, 1.4)
    H.net([(-10, -16), (-16, -14), (-19, -9)], 2.4, 0.8, muot_n=3)      # đuôi
    for j in range(5):                                                  # bờm sắt
        H.net([(11 + j * 1.6, -24 - j * 1.2), (8 + j * 1.6, -27 - j * 1.4)], 1.2, 0.3)
    H.sang([(-6, -15.5), (6, -16)], 0.35, 0.2, mau=GIAY)                 # mạch sắt rèn
    H.sang([(-2, -18), (-3, -13)], 0.3, 0.2, mau=GIAY)
    H.sang([(4, -18.6), (3, -13)], 0.3, 0.2, mau=GIAY)
    H.sang([(18.4, -28.2), (19.2, -28.2)], 0.5, 0.5, mau=TRANG)         # mắt sắt
    if cuoi:
        # Gióng lớn bổng: ngồi cao trên lưng, áo vải, nón sắt rộng vành, một tay vươn về phía trước (không cầm gì)
        H.khoi(muot([(-3, -19), (-4, -27), (-2.6, -36), (3.0, -36), (4.0, -27), (2.6, -19)], 3, kin=True))
        H.net([(-2, -20), (-5, -15), (-4, -11)], 2.0, 1.4)              # chân buông bên hông ngựa
        H.khoi(tron(0.4, -39.2, 2.8))
        if non:
            H.khoi([(-6.4, -40.4), (0.4, -45.0), (7.2, -40.4), (0.4, -41.6)])   # nón sắt
        H.net([(2.6, -33.0), (8.0, -35.0), (13.0, -37.0)], 1.6, 1.0)    # tay vươn
        H.net([(-2.4, -33.0), (-6.0, -29.0), (-8.0, -26.0)], 1.4, 1.0)
        H.sang([(-1.2, -34.0), (1.6, -21.0)], 0.35, 0.2, mau=GIAY)      # nếp áo
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    if lua:
        # luồng lửa từ miệng ngựa — vàng nghệ + cam lửa (in màu, không mực) — hướng đầu ngựa
        s = -1.0 if lat else 1.0
        ca, sa = math.cos(goc), math.sin(goc)

        def P(px, py):
            px *= s
            return (x + (px * ca - py * sa) * k, y + (px * sa + py * ca) * k)
        ngoai = [P(21, -27), P(30, -33), P(42, -31), P(50, -36), P(56, -27), P(48, -24), P(40, -19), P(30, -22)]
        trong = [P(22, -27), P(30, -30), P(40, -28), P(46, -27), P(38, -24), P(30, -24.5)]
        bx = [p[0] for p in ngoai]
        by = [p[1] for p in ngoai]
        bb = (min(bx) - 10, min(by) - 10, max(bx) + 10, max(by) + 10)
        tr.mau(lambda v: v.poly(muot(ngoai, 3, kin=True)), bb, LUA_CAO, a=0.9, lech=(0, 0), van=0.25)
        tr.mau(lambda v: v.poly(muot(trong, 3, kin=True)), bb, NGHE, a=0.95, lech=(0, 0), van=0.15)


def _bong_giac(tr, x, y, k, tu_the, lat=False, a=0.5):
    """Giặc — CHỈ LÀ BÓNG KHÔNG MẶT (docs/11 §2 #6): khối mực mờ như khói, đầu tròn trơn, không vũ khí.
    tu_the: "chay" (tan chạy, lưng quay về Gióng) | "quy" (quỳ lạy xin hàng, trán sát đất). (x, y) = chân."""
    s = -1.0 if lat else 1.0

    def P(px, py):
        return (x + s * px * k, y + py * k)
    if tu_the == "chay":
        than = [P(-2.6, -9), P(-1.0, -16), P(3.2, -16.4), P(3.6, -9), P(1.4, -8)]
        dau = (P(2.2, -19.0), 2.3 * k)
        chan = [[P(0, -9), P(-3.6, -4.6), P(-6.0, -1.6)], [P(1.6, -9), P(4.0, -4.6), P(4.6, 0)]]
        tay = [[P(2.4, -14.6), P(6.4, -12.0)], [P(0.0, -14.6), P(-3.6, -11.6)]]
    else:
        than = [P(-5.0, -1.2), P(-5.4, -6.0), P(-1.0, -8.0), P(4.4, -4.4), P(4.0, -1.2)]
        dau = (P(6.0, -2.4), 2.1 * k)
        chan = [[P(-4.0, -1.0), P(-7.0, 0.0)]]
        tay = [[P(3.0, -4.6), P(8.4, -0.6)], [P(1.6, -5.0), P(7.4, 0.0)]]
    xs = [p[0] for p in than] + [dau[0][0]]
    ys = [p[1] for p in than] + [dau[0][1]]
    bb = (min(xs) - 12 * k, min(ys) - 12 * k, max(xs) + 12 * k, max(ys) + 6 * k)

    def ve(v):
        v.poly(muot(than, 3, kin=True))
        v.tron(dau[0][0], dau[0][1], dau[1])
        for c in chan:
            v.net(c, 1.5 * k, 1.0 * k)
        for t in tay:
            v.net(t, 1.0 * k, 0.7 * k)
    tr.muc(ve, bb, a=a)


def _khoi_tan(tr, cx, cy, r, a=0.28):
    """Khói binh đao tan dần (mực loãng, vòng xoắn) — sau lưng giặc tan chạy."""
    for j in range(3):
        rr = r * (1.0 - j * 0.25)
        tr.muc(lambda v, rr=rr, j=j: v.net(xoan(cx + j * 18, cy - j * 12, rr, 1.4, 30), 3.0, 1.0),
               (cx - r - 40, cy - r - 40, cx + r + 60, cy + r + 40), a=a)


# ---------------------------------------------------------------- t13 Ông lão

def t13_ong_lao() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=2301, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 820, 110, 60, sang=0.4, quang=False)
    T._may(tr, ((180, 120, 1.0), (520, 90, 0.8)))
    # ông lão bay lên giữa mây, vệt mây cuộn như thân rồng
    _vet_rong_may(tr, [(560, 520), (640, 430), (600, 330), (700, 250), (820, 230), (900, 160)], w=34.0)
    T._may(tr, ((660, 300, 1.1), (760, 220, 0.9)))
    _ong_lao_bay(tr, 700, 330, 5.4)
    # đất + đàn tế
    T._dat(tr, 560, 2302, mau=GIAY_TOI, a=0.6)
    tr.muc(lambda v: v.poly([(250, 640), (270, 580), (470, 580), (490, 640)]), (240, 570, 500, 650), a=1.0)
    tr.sang(lambda v: v.duong([(270, 600), (470, 600)], 3.0), (260, 590, 480, 610), mau=GIAY, a=0.8)
    tr.muc(lambda v: v.poly([(300, 580), (310, 548), (430, 548), (440, 580)]), (290, 540, 450, 590), a=1.0)
    for i, xx in enumerate((330, 370, 410)):                              # ba nén hương, khói mảnh bay lên
        tr.muc(lambda v, xx=xx: v.duong([(xx, 548), (xx, 520)], 2.0), (xx - 6, 510, xx + 6, 552), a=1.0)
        tr.mau(lambda v, xx=xx: v.tron(xx, 518, 4), (xx - 8, 510, xx + 8, 526), NGHE, a=0.95, lech=(0, 0), van=0.1)
        tr.muc(lambda v, xx=xx, i=i: v.net([(xx + 10 * math.sin(t * 1.3 + i), 512 - t * 30) for t in np.linspace(0, 5, 14)], 2.0, 0.6),
               (xx - 40, 340, xx + 40, 516), a=0.4)
    # Hùng Vương — chỉ là bóng, quỳ khấn trước đàn
    _bong_vua_quy(tr, 180, 680, 6.6)
    for j in range(3):                                                    # quan hầu (bóng nhỏ phía sau)
        C4._bong_vua(tr, 70 + j * 40, 640 + j * 10, 3.4)
    T._co(tr, 768, 2303, n=70, cao=(24, 56), a=0.9)
    return tr.rgba()


# ---------------------------------------------------------------- t14 Cậu bé làng Đổng

def _cau_be(tr, x, y, k):
    """Cậu bé lên ba ngồi trên chiếu, ngẩng đầu cất tiếng (miệng mở: một vạch đục) — bóng mực nhỏ, tóc trái đào."""
    H = Hinh(Bien(x, y, k), 0.0)
    H.khoi(muot([(-4.0, 0), (-3.6, -4.6), (-1.6, -8.0), (2.0, -8.0), (3.2, -4.0), (4.6, 0)], 3, kin=True))
    H.khoi(tron(0.6, -10.6, 2.6))
    H.khoi(tron(0.0, -13.4, 1.0))                                         # tóc trái đào
    H.net([(2.0, -6.6), (5.0, -8.6)], 0.9, 0.7)                          # tay giơ lên gọi
    H.sang([(2.2, -10.0), (3.0, -10.0)], 0.4, 0.4, mau=GIAY)              # miệng cất tiếng
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    tr.muc(lambda v: v.poly([(x - 9 * k, y + 1.2 * k), (x + 9 * k, y + 1.2 * k), (x + 7 * k, y - 0.6 * k), (x - 7 * k, y - 0.6 * k)]),
           (x - 10 * k, y - 2 * k, x + 10 * k, y + 2 * k), a=0.35)          # chiếu


def t14_cau_be() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=2401, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 160, 110, 58, sang=0.45, quang=False)
    T._may(tr, ((420, 100, 0.9), (760, 130, 1.0)))
    tr.muc(lambda v: v.poly([(0, 330), (180, 290), (360, 320), (560, 280), (760, 320), (1024, 290), (1024, 360), (0, 360)]),
           (0, 270, 1024, 364), a=0.3)
    T._dat(tr, 430, 2402, mau=GIAY_TOI, a=0.55)
    M.nha_san(tr, 250, 520, k=3.2, rong=1.1, kieu="mat_trong", bong=False, seed=241)
    # cậu bé ngồi dưới hiên, mẹ đứng gọi bên cạnh
    _cau_be(tr, 330, 640, 6.0)
    T._nguoi_lam(tr, 430, 650, 5.2, "goi")
    # bóng sứ giả ở ngõ (phải)
    _bong_su_gia(tr, 640, 610, 6.0, lat=True)
    # ngựa sắt + nón sắt vua đúc đặt giữa sân (chưa ai cưỡi)
    _ngua_sat(tr, 720, 720, 5.2, phi=False, cuoi=False)
    tr.muc(lambda v: v.poly([(880, 716), (920, 690), (960, 716), (920, 708)]), (870, 684, 970, 722), a=1.0)
    # xóm giềng gùi cơm tới (trái dưới)
    for j in range(3):
        T._nguoi_lam(tr, 80 + j * 70, 730 - (j % 2) * 10, 4.4, "hai", lat=False)
    for j in range(3):                                                    # nồi cơm bốc hơi
        xx = 120 + j * 80
        tr.muc(lambda v, xx=xx: v.poly(muot([(xx - 18, 760), (xx - 22, 740), (xx + 22, 740), (xx + 18, 760)], 2, kin=True)),
               (xx - 26, 734, xx + 26, 764), a=1.0)
        tr.muc(lambda v, xx=xx: v.net([(xx + 6 * math.sin(t), 736 - t * 10) for t in np.linspace(0, 4, 10)], 1.6, 0.4),
               (xx - 20, 680, xx + 20, 740), a=0.4)
    T._co(tr, 768, 2403, x0=500, x1=TW, n=50, cao=(24, 56), a=0.9)
    return tr.rgba()


# ---------------------------------------------------------------- t15 Thiên Tướng

def t15_thien_tuong() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=2501, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 140, 110, 56, sang=0.4, quang=False)
    # núi Trâu Sơn
    T._nui(tr, [(0, 520), (0, 330), (120, 260), (260, 200), (380, 250), (500, 330), (600, 300), (700, 360), (760, 440), (820, 520)],
           2502, mau=GIAY_TOI)
    tr.muc(lambda v: v.poly([(640, 380), (780, 300), (900, 340), (1024, 300), (1024, 420), (640, 420)]), (630, 290, 1024, 424), a=0.28)
    T._dat(tr, 540, 2503, mau=GIAY_TOI, a=0.5)
    # Gióng lớn bổng cưỡi ngựa sắt phun lửa xông lên (trái → phải)
    _ngua_sat(tr, 220, 690, 9.0, goc=-0.08, phi=True, lua=True)
    # khói binh đao tan dần, giặc chỉ là bóng không mặt: kẻ tan chạy (xa), kẻ quỳ xin hàng (gần)
    _khoi_tan(tr, 840, 470, 70)
    for j, (xx, yy, kk) in enumerate(((720, 560, 3.4), (800, 540, 3.0), (880, 556, 3.2), (950, 530, 2.8), (990, 570, 3.0))):
        _bong_giac(tr, xx, yy, kk, "chay", a=0.42 + 0.04 * (j % 2))
    for j, (xx, yy, kk) in enumerate(((700, 700, 4.6), (800, 720, 4.8), (900, 700, 4.6), (850, 640, 4.0))):
        _bong_giac(tr, xx, yy, kk, "quy", lat=True, a=0.55)
    T._co(tr, 768, 2504, n=70, cao=(24, 56), a=0.9)
    return tr.rgba()


# ---------------------------------------------------------------- t16 Núi Sóc

def t16_nui_soc() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=2601, giay=GIAY, toi_mep=0.08)
    # trời sáng: quầng nghệ lớn + tia sáng (không tối, không giống cảnh chết)
    tr.quang(760, 160, 420, NGHE_NHAT, a=0.55, kieu="nhan", mu=1.6)
    D.mat_trong(tr, 760, 160, 72, sang=0.7, quang=True)
    for j in range(12):
        g = math.radians(100 + j * 14)
        x0, y0 = 760 + math.cos(g) * 110, 160 + math.sin(g) * 110
        x1, y1 = 760 + math.cos(g) * 360, 160 + math.sin(g) * 360
        tr.mau(lambda v, x0=x0, y0=y0, x1=x1, y1=y1: v.duong([(x0, y0), (x1, y1)], 6.0), (min(x0, x1) - 8, min(y0, y1) - 8,
               max(x0, x1) + 8, max(y0, y1) + 8), NGHE, a=0.45, lech=(0, 0), van=0.1)
    T._may(tr, ((240, 120, 1.0), (440, 220, 0.9), (900, 330, 0.8)))
    # Gióng cưỡi ngựa bay chéo lên trời, vệt mây sáng theo sau
    tr.mau(lambda v: v.net(muot([(250, 560), (330, 480), (420, 420), (520, 360)], 4), 0, wfn=lambda t: 30 * t ** 0.7),
           (220, 330, 560, 590), TRANG, a=0.9, lech=(0, 0), van=0.2)
    _ngua_sat(tr, 520, 400, 5.6, goc=-0.55, phi=True, non=False)
    # núi Sóc (trái dưới), tấm áo để lại trên đá
    T._nui(tr, [(0, 768), (0, 520), (90, 470), (180, 500), (260, 580), (360, 640), (460, 700), (520, 768)], 2602, mau=GIAY_TOI)
    tr.mau(lambda v: v.poly(muot([(150, 506), (196, 500), (206, 520), (190, 540), (160, 538), (144, 522)], 3, kin=True)),
           (130, 490, 220, 550), CHAM, a=0.9, lech=(1, 1), van=0.2)
    tr.muc(lambda v: v.net(muot([(150, 506), (196, 500), (206, 520), (190, 540), (160, 538), (144, 522), (150, 506)], 3), 2.0, 1.0),
           (130, 490, 220, 550), a=0.9)
    # dân làng dưới chân núi ngước nhìn (bình yên)
    T._dat(tr, 690, 2603, mau=GIAY_TOI, a=0.5)
    for j, (xx, yy) in enumerate(((620, 740), (690, 730), (760, 744), (840, 734), (910, 746))):
        T._nguoi_lam(tr, xx, yy, 4.0, ("nhin", "goi", "nhin", "nhin", "goi")[j], lat=j % 2 == 1)
    T._co(tr, 768, 2604, x0=520, x1=TW, n=50, cao=(24, 56), a=0.9)
    return tr.rgba()


TRANH = (("tranh/t13_ong_lao.png", "t13_ong_lao", "t13"), ("tranh/t14_cau_be.png", "t14_cau_be", "t14"),
         ("tranh/t15_thien_tuong.png", "t15_thien_tuong", "t15"), ("tranh/t16_nui_soc.png", "t16_nui_soc", "t16"))


def sinh(chi: set[str] | None = None) -> list:
    out = []
    for rel, fn_ten, ten in TRANH:
        if chi is not None and ten not in chi:
            continue
        a = T._giu(globals()[fn_ten]())
        chung.luu(a, rel)
        chung.dang_ky(rel, ti_le=0.25, khung=[TW, TH], khung_px=[TW, TH], cot=1, hang=1, loi="khac_go_hd",
                      ghi_chu=f"tranh truyện {ten} (05 §4.13) 256 × 192 logic ×4, Khắc gỗ & Mực HD (bản 1.2, docs/11 §2 #12); "
                              "bóng mực trên giấy điệp, ghép nét người của t7–t8 / bóng vua t10 (tools/sinh_hinh/kgd_tranh_c5.py).")
        M._luu_xem(a, f"kgd_tranh_{ten}")
        out.append((rel, a, 0.5))
    return out


def main() -> int:
    chi = None
    for a in sys.argv[1:]:
        if a.startswith("--chi="):
            chi = set(a[6:].split(","))
    sinh(chi)
    chung.ghi_khung_json()
    return 0


if __name__ == "__main__":
    sys.exit(main())
