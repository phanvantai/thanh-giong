#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""TRANH TRUYỆN chương 4 "Bọc trăm trứng" t9–t12 — Khắc gỗ & Mực HD (bản mở rộng 1.1, docs/10 §4 #10, #13, §8).

Cùng cách với tools/sinh_hinh/kgd_tranh.py (t1–t8): 1024 × 768 (256 × 192 logic ×4, ti_le 0,25), giấy điệp, bóng mực khắc gỗ;
ghép lại các nét người của t7–t8 (dân đội mũ lông chim, Âu Cơ áo lông chim, Long Quân hóa chàng trai).

  tranh/t9_chia_con.png    "Chia con" (tuong_truyen): bờ biển (phải) và núi (trái); Long Quân dẫn một đoàn con nhỏ xuống sóng,
                           Âu Cơ dẫn một đoàn lên núi. Các con là bóng mực nhỏ, đi bình yên — không con nào gặp nguy.
  tranh/t10_phong_chau.png "Phong Châu" (tuong_truyen): đất trung du Phong Châu, làng nhà sàn; Âu Cơ đứng giữa các con; con trưởng
                           Hùng Vương CHỈ LÀ BÓNG mực đứng trên gò, cạnh cột chim Lạc. Dưới bến, thuyền chài; mặt nước có lằn sóng tối
                           (giao long ẩn — không vẽ cảnh nó hại người).
  tranh/t11_ben_yen.png    "Bến yên" (sang_tao): bến nước sáng; xoáy nước lớn và vài khúc lưng rồng lặn xuống giữa sông (giao long
                           bỏ đi, không chết); dân lại kéo lưới trên bờ, Âu Cơ đứng trên bến.
  tranh/t12_xam_minh.png   "Xăm mình" (tuong_truyen): bóng Hùng Vương (chỉ bóng) giơ tay chỉ; dân ngồi châm mực — trên thân bóng
                           mực của họ khắc hình rồng (nét giấy đục) và hình thủy quái; bên cạnh chum mực.

Luật hình (docs/10 §4 #13): bọc trứng và các con không bao giờ là mục tiêu; Hùng Vương chỉ hiện bằng bóng; không ai chết trên tranh.
Chạy: python3 tools/sinh_hinh/kgd_tranh_c4.py [--chi=t9,t10]. Xem thử: tools/out/kgd_tranh_t9.png … (100% + 33%). Tất định.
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
import kgd_canh as C  # noqa: E402
import kgd_dao_cu as D  # noqa: E402
import kgd_man as M  # noqa: E402
import kgd_tranh as T  # noqa: E402
from kg_hinh import Hinh  # noqa: E402
from kg_khac import Bien, Tranh, muot, nhieu_muot, tron  # noqa: E402
from kg_mau import CHAM, GIAY, GIAY_TOI, NGHE, TRANG  # noqa: E402

TW, TH = T.TW, T.TH


def _con(tr, x, y, k, i, lat=False):
    """Một người con nhỏ — bóng mực đội mũ lông chim (dáng người làm "nhin"/"goi" của t7), đi bình yên."""
    T._nguoi_lam(tr, x, y, k, ("nhin", "goi", "nhin", "hai")[i % 4], lat=lat)


def _bong_vua(tr, x, y, k, lat=False):
    """Hùng Vương — CHỈ LÀ BÓNG (docs/10 §4 #13): một khối mực đứng thẳng, áo dài kín, mũ lông chim cao; không mặt, không nét trong."""
    H = Hinh(Bien(x, y, k, lat=lat), 0.0)
    H.khoi(muot([(-4.2, 0), (-3.6, -10), (-2.6, -17), (2.6, -17), (3.6, -10), (4.2, 0)], 3, kin=True))
    H.khoi(tron(0.0, -19.6, 2.4))
    for j in range(7):
        a = math.radians(-160 + j * 23)
        H.net([(0.0, -21.6), (math.cos(a) * 11, -21.6 + math.sin(a) * 12)], 0.9, 0.2)
    H.net([(2.4, -15.6), (7.0, -18.0), (10.0, -21.0)], 1.0, 0.8)        # tay giơ chỉ
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)


def _song(tr, y_mat, seed, x0=0.0, a=0.95):
    """Nước chàm khắc hoa văn sóng từ đường mặt nước y_mat (từ x0 sang phải)."""
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    xx = np.arange(w, dtype=np.float32)[None, :] * np.ones((h, 1), np.float32)
    nn = nhieu_muot(h, w, 40, seed) - 0.5
    m = ((yy > y_mat + nn * 24) & (xx > x0 + nn * 40)).astype(np.float32)
    duc = C.hoa_van_song(tr, seed + 1, 86.0, 32.0, vong_day=True)
    C.in_vung(tr, m * (1 - duc * 0.8), CHAM, a, van=0.3)
    return m


def _xoay(tr, cx, cy, r, seed):
    """Xoáy nước: các vòng xoắn giấy đục trên chàm (nơi giao long lặn xuống)."""
    for j in range(4):
        rr = r * (1.0 - j * 0.22)
        tr.muc(lambda v, rr=rr: v.vong(cx, cy, rr, 5.0), (cx - r - 10, cy - r - 10, cx + r + 10, cy + r + 10), a=0.9)
        tr.sang(lambda v, rr=rr: v.vong(cx + 3, cy - 2, rr - 6, 2.4), (cx - r - 10, cy - r - 10, cx + r + 10, cy + r + 10), mau=TRANG, a=0.9)


def _lung_rong(tr, x, y, s, seed):
    """Một khúc lưng giao long nhô lên khỏi nước: vòm mực vây răng cưa, vảy đục giấy (không đầu, không máu)."""
    P = [(x - 40 * s, y), (x - 26 * s, y - 26 * s), (x, y - 36 * s), (x + 26 * s, y - 26 * s), (x + 40 * s, y)]
    tr.muc(lambda v: v.net(muot(P, 4), 0, wfn=lambda t: 15 * s * math.sin(math.pi * t) ** 0.5), (x - 60 * s, y - 60 * s, x + 60 * s, y + 20), a=1.0)
    for i in range(5):
        px = x - 22 * s + i * 11 * s
        py = y - 30 * s + abs(i - 2) * 6 * s
        tr.muc(lambda v, px=px, py=py: v.poly([(px - 4 * s, py), (px, py - 12 * s), (px + 4 * s, py)]), (px - 10, py - 30, px + 10, py + 4), a=1.0)
        tr.sang(lambda v, px=px, py=py: v.vong(px, py + 10 * s, 4 * s, 1.4), (px - 10, py, px + 10, py + 20), mau=GIAY, a=0.7)


# ---------------------------------------------------------------- t9 Chia con

def t9_chia_con() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=1901, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 512, 120, 70, sang=0.4, quang=False)
    T._may(tr, ((260, 100, 0.9), (760, 90, 0.9)))
    # núi (trái) — đường lên núi của Âu Cơ
    T._nui(tr, [(0, 600), (0, 170), (80, 130), (150, 190), (220, 150), (300, 240), (360, 330), (430, 420), (470, 520), (380, 600)],
           1902, mau=GIAY_TOI)
    # biển (phải) — đường xuống biển của Long Quân
    _song(tr, 470, 1903, x0=600)
    T._dat(tr, 560, 1904, mau=GIAY_TOI, a=0.5)
    # Âu Cơ lên núi (trái), các con nối nhau theo sau trên sườn
    T._au_co(tr, 250, 470, 5.6, lat=True)
    for j in range(7):
        _con(tr, 300 + j * 34, 500 + j * 22, 2.8 + j * 0.12, j, lat=True)
    # Long Quân xuống biển (phải), các con theo sau trên bờ
    T._long_quan_trai(tr, 760, 560, 5.6)
    for j in range(7):
        _con(tr, 720 - j * 34, 600 + j * 18, 2.8 + j * 0.12, j + 1)
    # giữa hai đoàn: lối rẽ đôi (hai nét mực tách ra)
    tr.muc(lambda v: (v.net(muot([(512, 768), (500, 690), (430, 620), (360, 560)], 4), 4.0, 1.0),
                      v.net(muot([(512, 768), (526, 690), (600, 640), (690, 600)], 4), 4.0, 1.0)), (340, 540, 720, 768), a=0.7)
    T._co(tr, 768, 1905, n=80, cao=(24, 56), a=0.9)
    return tr.rgba()


# ---------------------------------------------------------------- t10 Phong Châu

def t10_phong_chau() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=2001, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 820, 120, 64, sang=0.4, quang=False)
    T._may(tr, ((300, 90, 1.0), (600, 140, 0.8)))
    for (x, y, k, g) in ((480, 190, 3.0, -0.1), (560, 160, 2.6, -0.15)):
        H = Hinh(Bien(x, y, k, goc=g), 0.0)
        M._chim_bay(H)
        H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    # đồi trung du xa + gò làng
    tr.muc(lambda v: v.poly([(0, 330), (140, 280), (280, 310), (420, 260), (560, 300), (720, 270), (880, 300), (1024, 280),
                             (1024, 350), (0, 350)]), (0, 250, 1024, 354), a=0.33)
    T._nui(tr, [(0, 470), (60, 380), (200, 340), (380, 360), (520, 420), (560, 470), (0, 480)], 2002, mau=GIAY_TOI)
    M.nha_san(tr, 110, 400, k=2.2, rong=1.0, kieu="mat_trong", bong=False, seed=201)
    M.nha_san(tr, 270, 392, k=2.0, rong=0.9, kieu="mat_trong", bong=False, seed=202)
    D.cot_chim(tr, 440, 430, k=2.2, bong=False)
    # Hùng Vương — chỉ là bóng, trên gò cạnh cột chim Lạc
    _bong_vua(tr, 400, 430, 4.4, lat=True)
    # Âu Cơ và các con dưới gò
    T._au_co(tr, 220, 640, 5.4)
    for j in range(6):
        _con(tr, 300 + j * 40, 650 + (j % 2) * 18, 3.0, j)
    # bến nước (phải dưới): thuyền chài, mặt nước có lằn sóng tối — giao long ẩn, không vẽ nó hại người
    _song(tr, 500, 2003, x0=560)
    tr.muc(lambda v: v.poly(muot([(700, 560), (860, 560), (900, 540), (880, 580), (720, 584), (680, 548)], 3, kin=True)),
           (660, 520, 920, 600), a=1.0)
    _con(tr, 790, 562, 3.0, 0, lat=True)
    for i in range(3):
        y0 = 650 + i * 30
        tr.muc(lambda v, y0=y0, i=i: v.net([(640 + i * 40 + t * 30, y0 + 8 * math.sin(t)) for t in np.linspace(0, 9, 18)], 5.0, 1.0),
               (600, y0 - 30, 1024, y0 + 30), a=0.8)
    T._co(tr, 768, 2004, x0=0, x1=560, n=60, cao=(24, 56), a=0.9)
    return tr.rgba()


# ---------------------------------------------------------------- t11 Bến yên

def t11_ben_yen() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=2101, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 220, 120, 74, sang=0.5, quang=False)
    T._may(tr, ((520, 100, 1.0), (800, 150, 0.8)))
    tr.muc(lambda v: v.poly([(0, 300), (200, 260), (400, 290), (620, 250), (820, 290), (1024, 260), (1024, 330), (0, 330)]),
           (0, 240, 1024, 334), a=0.3)
    # sông rộng giữa tranh
    _song(tr, 330, 2102)
    # giao long lặn sâu bỏ đi: xoáy nước + hai khúc lưng chìm dần (không đầu, không chết)
    _xoay(tr, 790, 440, 60, 2103)
    _lung_rong(tr, 900, 420, 1.1, 2104)
    _lung_rong(tr, 975, 470, 0.75, 2105)
    # bờ (dưới): dân kéo lưới, Âu Cơ đứng trên bến
    T._nui(tr, [(0, 768), (0, 590), (260, 566), (520, 600), (780, 630), (1024, 610), (1024, 768)], 2106, mau=GIAY_TOI, gach=False)
    for j, (x, y, k, tt) in enumerate(((140, 700, 4.6, "cuoc"), (260, 690, 4.6, "hai"), (380, 700, 4.4, "nhin"))):
        T._nguoi_lam(tr, x, y, k, tt, lat=j == 1)
    tr.muc(lambda v: v.net(muot([(150, 640), (260, 600), (380, 620), (470, 580)], 4), 3.0, 1.0), (120, 560, 500, 660), a=0.9)
    for i in range(8):
        x = 170 + i * 38
        tr.muc(lambda v, x=x: v.vong(x, 620 - 10 * math.sin(i), 8, 1.4), (x - 12, 590, x + 12, 650), a=0.8)
    T._au_co(tr, 560, 740, 5.4, lat=True)
    T._co(tr, 768, 2107, n=70, cao=(24, 56), a=0.9)
    return tr.rgba()


# ---------------------------------------------------------------- t12 Xăm mình

def _nguoi_xam(tr, x, y, k, seed, lat=False):
    """Người dân ngồi (bóng mực), trên lưng khắc hình rồng và thủy quái bằng nét giấy đục (mực châm — docs/10 §3 「以墨刺畫其身」)."""
    H = Hinh(Bien(x, y, k, lat=lat), 0.0)
    H.khoi(muot([(-5, 0), (-5.6, -6), (-3.4, -14), (2.4, -14), (3.6, -6), (5, 0)], 3, kin=True))
    H.khoi(tron(-0.4, -16.6, 2.4))
    for j in range(5):
        a = math.radians(-150 + j * 18)
        H.net([(-0.2, -18.6), (-0.2 + math.cos(a) * 8, -18.6 + math.sin(a) * 8)], 0.8, 0.2)
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    # hình rồng (xoắn S) + thủy quái (vòng vảy) khắc đục trên lưng
    s = -1.0 if lat else 1.0
    pts = [(x + s * (-2.5 + 2.8 * math.sin(t)) * k, y + (-12.5 + t * 1.6) * k) for t in np.linspace(0, 6, 16)]
    tr.sang(lambda v: v.net(pts, 0, wfn=lambda t: 1.0 * k * math.sin(math.pi * t) ** 0.4), (x - 8 * k, y - 16 * k, x + 8 * k, y), mau=GIAY, a=0.95)
    tr.sang(lambda v: v.vong(x + s * 1.6 * k, y - 4 * k, 1.1 * k, 0.4 * k), (x - 8 * k, y - 10 * k, x + 8 * k, y), mau=GIAY, a=0.9)


def t12_xam_minh() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=2201, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 800, 120, 66, sang=0.4, quang=False)
    T._may(tr, ((300, 110, 1.0),))
    _song(tr, 360, 2202, x0=640)
    T._dat(tr, 420, 2203, mau=GIAY_TOI, a=0.6)
    D.cot_chim(tr, 180, 460, k=2.4, bong=False)
    # Hùng Vương — chỉ là bóng, đứng chỉ ra bến nước
    _bong_vua(tr, 260, 520, 6.0)
    # dân ngồi châm mực
    for j, (x, y, k) in enumerate(((420, 600, 5.0), (540, 620, 5.2), (660, 640, 5.4), (500, 740, 5.6), (760, 720, 5.6))):
        _nguoi_xam(tr, x, y, k, 2210 + j, lat=j % 2 == 1)
    # chum mực (bên trái dân)
    tr.muc(lambda v: v.poly(muot([(330, 700), (310, 660), (320, 620), (360, 610), (400, 620), (410, 660), (390, 700)], 3, kin=True)),
           (300, 600, 420, 710), a=1.0)
    tr.sang(lambda v: v.duong([(326, 628), (394, 628)], 3.0), (300, 600, 420, 640), mau=GIAY, a=0.8)
    tr.mau(lambda v: v.vong(360, 612, 22, 3.0), (330, 590, 390, 640), NGHE, a=0.9, lech=(0, 0), van=0.1)
    T._co(tr, 768, 2204, n=70, cao=(24, 56), a=0.9)
    return tr.rgba()


TRANH = (("tranh/t9_chia_con.png", "t9_chia_con", "t9"), ("tranh/t10_phong_chau.png", "t10_phong_chau", "t10"),
         ("tranh/t11_ben_yen.png", "t11_ben_yen", "t11"), ("tranh/t12_xam_minh.png", "t12_xam_minh", "t12"))


def sinh(chi: set[str] | None = None) -> list:
    out = []
    for rel, fn_ten, ten in TRANH:
        if chi is not None and ten not in chi:
            continue
        a = T._giu(globals()[fn_ten]())
        chung.luu(a, rel)
        chung.dang_ky(rel, ti_le=0.25, khung=[TW, TH], khung_px=[TW, TH], cot=1, hang=1, loi="khac_go_hd",
                      ghi_chu=f"tranh truyện {ten} (05 §4.13) 256 × 192 logic ×4, Khắc gỗ & Mực HD (bản 1.1, docs/10 §4 #10); "
                              "bóng mực trên giấy điệp, ghép nét người của t7–t8 (tools/sinh_hinh/kgd_tranh_c4.py).")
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
