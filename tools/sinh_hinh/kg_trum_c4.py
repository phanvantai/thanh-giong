#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Trùm chương 4 — Ngạc Ngư (trùm phụ, phòng 10) và Giao Long (trùm, phòng 20) HD kiểu khắc gỗ (1.1, docs/10 §4 #5–#6, §5)
→ assets/trum/<id>.png + mục khung_hinh.json.

Bản thật (thay bản tạm nhuộm lại tờ Thuồng Luồng). Cả hai là CHUỖI ĐỐT bơi (đầu + đốt + đuôi) → tờ MỘT HƯỚNG kiểu "xoay" như
`trum/thuong_luong.png` (kg_trum._to_xoay): bốn mảnh `dau_ngam`, `dau_ha`, `dot`, `duoi`, vẽ NHÌN PHẢI (+x = phía trước), gốc mảnh = tâm
hitbox; ChainView xoay theo hướng mảnh và lật dọc khi sang trái (`lat`) để lưng luôn ở trên. GIỮ tên mảnh, kiểu, và khoá gợi ý của bản
tạm (so_dot, ban_kinh_goi_y, khoang_dot_goi_y, ti_dau, ban_kinh_ve) — view chạy không đổi. Đơn vị vẽ u: 1 u = ti_hinh × 1 logic
(Bien k = 4 × ti_hinh px/u, ti_le 0,25); đốt nối nhau cách 9 logic (= 6 u ở ti 1,5), mảnh đốt phủ x 9 → −6 u.

  ngac_ngu  CÁ SẤU bến sông (sáng tạo của game): mõm dài dẹt, răng giấy so le lộ cả khi ngậm (chữ ký), mắt son trên u mắt, môi son;
            lưng mực vảy ô khắc, BỤNG GIẤY NGHỆ NHẠT có ngấn ngang, hàng vảy gờ mực dọc sống, đuôi có mào gờ cao dần; chân trước ở
            mảnh đầu, chân sau ở gốc đuôi (thân không chân → không thành con rết). dau_ha = há rộng lòng son.
  giao_long RỒNG NƯỚC tương truyền (LNCQ): đầu rắn–rồng mõm thuôn, HAI SỪNG NHÚ giấy ố có ngấn (chữ ký), mày gai son nhỏ, nanh giấy,
            KHÔNG bờm, KHÔNG râu dài, KHÔNG vây đầu (khác Thuồng Luồng mào son + râu, khác rồng Long Quân chàm sáng bờm nghệ);
            thân rắn vảy TRÁM (lưới dao chéo) trên lưng mực, BỤNG SON ngấn mực, răng cưa son nhỏ dọc sống; đuôi roi thuôn ba gai son.
            dau_ha = há, lưỡi chẻ son. Hết máu lặn đi — không có khung chết (docs/10 §5).
Luật hình (docs/10 §4 #13): không vẽ bọc trứng / các con. Chỉ giấy, mực, son, giấy ố, nghệ nhạt (06 §0.1) — không nhũ, không quầng.

Chạy: python3 tools/sinh_hinh/kg_trum_c4.py  (rồi kg_import.py và GODOT --headless --path . --import)
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image

import chung
import kg_khung as KK
import kg_trum as KT
from kg_hinh import Hinh, mat_son  # noqa: F401
from kg_khac import cung, muot, net_poly, tron
from kg_mau import GIAY_TOI, MUC, NGHE_NHAT, SON, TRANG

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # tools/kiem_mau.py (KK.giu_cach_dan)


# ---------------------------------------------------------------- ống thân dùng chung

def _ong(x0, x1, r, n=14):
    """Ống thân hở đầu như kg_trum._tl_ong: đầu trước bo (nằm dưới mảnh trước), đuôi đoạn lõm cong. Trả (đa giác, độ lõm)."""
    xs = [x0 + (x1 - x0) * i / (n - 1) for i in range(n)]
    nap = [(x0 + r * 0.55 * math.cos(t), r * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 8 for k in range(9)]]
    lom = 0.4 * r
    sau = [(x1 - lom * math.sin(math.pi * t), r - 2 * r * t) for t in [k / 8 for k in range(9)]]
    return nap + [(x, r) for x in xs[1:]] + sau[1:-1] + [(x, -r) for x in xs[::-1][:-1]], lom


def _dai_ong(x0, x1, r, lo, hi, n=10):
    """Dải ngang của ống `_ong` giữa y = lo × r và hi × r (mép trước theo nắp bo, mép sau theo vành lõm)."""
    lom = 0.4 * r
    ys = [r * (lo + (hi - lo) * i / (n - 1)) for i in range(n)]
    truoc = [(x0 + r * 0.55 * math.cos(math.asin(max(-1.0, min(1.0, y / r)))), y) for y in ys]
    sau = [(x1 - lom * math.sin(math.pi * (r - y) / (2 * r)), y) for y in ys[::-1]]
    return truoc + sau


def _ong_thuon(x0, x_mui, rfn, n=18):
    """Ống đuôi thuôn từ x0 (bo nắp) về mũi x_mui; rfn(x) = bán kính. Trả (đa giác, các x mẫu)."""
    xs = [x0 + (x_mui - x0) * i / (n - 1) for i in range(n)]
    r0 = rfn(x0)
    nap = [(x0 + r0 * 0.55 * math.cos(t), r0 * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 8 for k in range(9)]]
    return nap + [(x, rfn(x)) for x in xs[1:]] + [(x, -rfn(x)) for x in xs[::-1][:-1]], xs


def _xoay_quanh(pts, c, a):
    ca, sa = math.cos(a), math.sin(a)
    return [(c[0] + (x - c[0]) * ca - (y - c[1]) * sa, c[1] + (x - c[0]) * sa + (y - c[1]) * ca) for x, y in pts]


def _rang(H, goc, dinh_y, x, rong=1.1):
    """Răng giấy tam giác: gốc ở (x, goc), mũi ở (x + 0,3, dinh_y)."""
    H.phan([(x - rong, goc), (x + rong, goc), (x + 0.3, dinh_y)], TRANG, vien=0.3)


# ---------------------------------------------------------------- Ngạc Ngư (cá sấu)

NN_R = 11.0          # bán kính ống thân (u; ban_kinh_ve dot)
NN_BUNG = 0.38       # bụng giấy từ y = NN_BUNG × r xuống mép dưới
NN_TI = 1.5          # u → logic (như Thuồng Luồng TL_TI)


def _nn_vay_o(H, x0, x1, r_at, y_tren=-0.86, y_duoi=NN_BUNG - 0.08, buoc=3.2):
    """Vảy ô (giáp cá sấu): hai đường dao dọc + vạch ngang so le kiểu gạch xây, trên lưng mực."""
    for hang, (a, b) in enumerate(((y_tren, -0.48), (-0.48, -0.1), (-0.1, y_duoi))):
        x = x0 - 1.4 - (buoc / 2 if hang % 2 else 0.0)
        while x > x1 + 1.0:
            r = r_at(x)
            H.khac([(x, a * r + 0.5), (x - 0.4, b * r - 0.5)], 0.42, 0.3, het=True)
            x -= buoc
    xx = [x0 - 0.6 - i * (x0 - x1 - 1.2) / 7 for i in range(8)]
    for lv in (-0.48, -0.1):
        H.khac([(x, lv * r_at(x)) for x in xx], 0.4, 0.3, het=True)


def _nn_gai_song(H, xs, r_at, cao):
    """Hàng vảy gờ mực dọc sống (chữ ký cá sấu): tam giác đặc nhô trên mép lưng, vết đục sáng mặt trước."""
    for x, h in zip(xs, cao):
        y = -r_at(x)
        H.khoi([(x + 1.5, y + 0.8), (x + 0.2, y - h), (x - 1.5, y + 0.8)])
        H.khac([(x + 0.9, y + 0.2), (x + 0.25, y - h * 0.6)], 0.32, 0.12, het=True)


def nn_dot(H):
    """Đốt thân: ống lưng mực vảy ô + bụng giấy nghệ nhạt ngấn ngang, gờ vảy dọc sống. Không chân."""
    r = NN_R
    _nn_gai_song(H, (6.4, 2.6, -1.2, -4.8), lambda x: r, (2.6, 3.0, 2.6, 2.2))
    ong, lom = _ong(9.0, -6.0, r)
    H.phan(ong, NGHE_NHAT)
    H.khoi(_dai_ong(9.0, -6.0, r, -1.0, NN_BUNG))
    _nn_vay_o(H, 9.0, -6.0 - lom - 0.4, lambda x: r)            # tới cả vành sau (phần lộ ra giữa hai đốt)
    for x in (7.0, 4.4, 1.8, -0.8, -3.4):     # ngấn bụng
        H.net([(x, r * (NN_BUNG + 0.05)), (x - 0.3, r * 0.96)], 0.38, 0.3)
    H.gach(_dai_ong(9.0, -6.0, r, NN_BUNG, 1.0), khoang=1.0, day=0.36, tu=0.5)
    sau = [(-6.0 - lom * math.sin(math.pi * t) + 1.3, (r - 2 * r * t) * 0.86) for t in [k / 8 for k in range(1, 8)]]
    H.khac(sau, 0.42, 0.42, het=True)          # nét đục nối đốt


def nn_duoi(H):
    """Đuôi: ống thuôn dài, bụng giấy, mào gờ CAO DẦN rồi nhỏ về mũi (đuôi cá sấu), chân sau ở gốc đuôi."""
    r = NN_R
    x_mui = -42.0

    def rf(x):
        if x >= 4.0:
            return r
        return 0.5 + (r - 0.5) * ((x - x_mui) / (4.0 - x_mui)) ** 0.85
    # chân sau (vẽ trước: đùi chui dưới thân) — gối ra trước, bàn chân ra sau, ba vuốt
    H.khoi(net_poly([(4.0, 6.0), (8.6, 13.4), (4.2, 18.6)], 5.0, 3.0, muot_n=3))
    H.khoi(tron(2.8, 19.2, 2.6, 1.5, n=12))
    for dx, dy in ((-2.2, 1.6), (-0.6, 2.4), (1.2, 2.2)):
        H.net([(2.2 + dx * 0.4, 19.6), (2.2 + dx, 19.6 + dy)], 0.7, 0.2)
    H.khac([(7.2, 12.0), (5.6, 15.6)], 0.4, 0.2, het=True)
    xs_g = [6.0, 2.4, -1.4, -5.4, -9.6, -14.0, -18.6, -23.4, -28.2, -33.0]
    _nn_gai_song(H, xs_g, rf, [2.6, 3.2, 3.8, 4.2, 4.4, 4.2, 3.8, 3.2, 2.4, 1.6])
    than, xs = _ong_thuon(9.0, x_mui, rf)
    H.phan(than, NGHE_NHAT)
    lung = [(x, -rf(x)) for x in xs] + [(x, rf(x) * NN_BUNG) for x in xs[::-1]]
    H.khoi(lung)
    nap = [(9.0 + r * 0.55 * math.cos(t), r * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 16 for k in range(int(16 * (0.5 + math.asin(NN_BUNG) / math.pi)) + 1)]]
    H.khoi(nap + [(4.0, -r), (4.0, r * NN_BUNG)])
    _nn_vay_o(H, 9.0, -30.0, rf, buoc=3.4)
    x = 7.0
    while x > -30.0:
        rr = rf(x)
        H.net([(x, rr * (NN_BUNG + 0.06)), (x - 0.3, rr * 0.94)], 0.36, 0.28)
        x -= 2.8
    H.gach([(x, rf(x) * NN_BUNG) for x in xs] + [(x, rf(x)) for x in xs[::-1]], khoang=1.0, day=0.34, tu=0.45)


def nn_dau(H, ha=0.0):
    """Đầu cá sấu (gốc = tâm hitbox đầu): cổ ống + chân trước, sọ mực u mắt, mõm dài dẹt, hàm dưới giấy môi son, răng so le."""
    r = NN_R
    ban_le = (-8.0, 1.6)
    a_tren, a_duoi = -0.30 * ha, 0.26 * ha
    # chân trước (dưới cổ): vai → khuỷu ra sau → bàn chân xoè ra trước
    H.khoi(net_poly([(-13.0, 6.0), (-18.4, 13.6), (-13.2, 19.4)], 5.2, 3.2, muot_n=3))
    H.khoi(tron(-11.6, 19.8, 2.8, 1.5, n=12))
    for dx, dy in ((2.6, 1.4), (1.0, 2.4), (-0.8, 2.4)):
        H.net([(-11.0 + dx * 0.4, 20.2), (-11.0 + dx, 20.2 + dy)], 0.7, 0.2)
    H.khac([(-16.8, 11.6), (-15.0, 15.8)], 0.4, 0.2, het=True)
    # cổ: ống lưng mực / bụng giấy (khớp đốt), gờ vảy sống
    _nn_gai_song(H, (-21.0, -17.2, -13.4), lambda x: r, (2.6, 2.8, 2.4))
    co = [(-6.0, -r), (-22.0, -r)] + [(-22.0 - r * 0.5 * math.cos(t), r * math.sin(t)) for t in
                                     [-math.pi / 2 + math.pi * k / 8 for k in range(9)]] + [(-6.0, r)]
    H.phan(co, NGHE_NHAT)
    H.khoi([(-6.0, -r), (-22.0, -r)] + [(-22.0 - r * 0.5 * math.cos(t), r * math.sin(t)) for t in
                                       [-math.pi / 2 + (math.pi / 2 + math.asin(NN_BUNG)) * k / 6 for k in range(7)]] + [(-6.0, r * NN_BUNG)])
    _nn_vay_o(H, -6.0, -24.0, lambda x: r, buoc=3.2)
    for x in (-8.0, -10.6, -13.2, -15.8, -18.4):
        H.net([(x, r * (NN_BUNG + 0.05)), (x - 0.3, r * 0.95)], 0.38, 0.3)
    # hàm dưới: giấy nghệ nhạt viền mực, môi son trên mép
    duoi = muot([(-20.0, 3.0), (-8.0, 2.4), (6.0, 2.4), (20.0, 2.4), (32.0, 2.8), (35.0, 4.0), (32.6, 6.4), (18.0, 7.4), (4.0, 8.6),
                 (-8.0, 10.0), (-20.0, 10.8)], 3, kin=True)
    duoi = _xoay_quanh(duoi, ban_le, a_duoi)
    moi_duoi = _xoay_quanh([(-6.0, 2.6), (33.0, 3.0), (32.6, 4.4), (-6.0, 4.4)], ban_le, a_duoi)
    tren_mieng = _xoay_quanh([(-6.0, 1.4), (34.0, 0.6)], ban_le, a_tren)
    if ha > 0:   # lòng miệng son
        H.phan([ban_le, tren_mieng[1], _xoay_quanh([(33.0, 3.0)], ban_le, a_duoi)[0]], SON, vien=0.5)
        H.khoi(_xoay_quanh([(-4.0, 2.0), (8.0, 3.4), (-4.0, 4.0)], ban_le, (a_tren + a_duoi) / 2))   # họng
    H.phan(duoi, NGHE_NHAT, vien=0.85)
    H.phan(moi_duoi, SON, vien=0.0)
    for x in (-2.0, 4.0, 10.0, 16.0, 22.0, 28.0):   # ngấn cằm
        H.net(_xoay_quanh([(x, 5.0), (x - 0.6, 7.2 - x * 0.03)], ban_le, a_duoi), 0.34, 0.25)
    H.gach(duoi, khoang=1.0, day=0.36, tu=0.5)
    # sọ + mõm trên: khối mực, u mắt nhô, u mũi ở chóp mõm
    so = muot([(-22.0, -r), (-12.0, -12.4), (-6.6, -15.6), (-1.0, -14.6), (2.0, -11.0), (9.0, -8.4), (20.0, -6.6), (29.0, -6.0),
               (32.4, -8.0), (35.6, -6.4), (37.4, -3.0), (35.4, 0.4), (22.0, 1.0), (8.0, 1.2), (-6.0, 1.6), (-22.0, 2.0)], 3, kin=True)
    so = [p if p[0] < -10.0 else _xoay_quanh([p], ban_le, a_tren)[0] for p in so]
    H.khoi(so)
    T = lambda pts: _xoay_quanh(pts, ban_le, a_tren)   # noqa: E731
    for x in (12.0, 18.0, 24.0, 30.0):                 # vảy mõm: vết dao ngắn
        H.khac(T([(x, -5.2), (x - 2.2, -4.4)]), 0.38, 0.2, het=True)
    for x, y in ((6.0, -7.4), (14.0, -3.4), (22.0, -2.8)):
        H.khac(T(cung(x, y, 1.2, math.radians(200), math.radians(330), 6)), 0.36, 0.16, het=True)
    H.khac(T(tron(33.6, -5.2, 0.9, 0.7, n=10) + [tron(33.6, -5.2, 0.9, 0.7, n=10)[0]]), 0.4, het=True)   # lỗ mũi
    # răng so le: răng trên chĩa xuống chồm qua môi dưới, răng dưới chĩa lên — chữ ký "cá sấu cười"
    for i, x in enumerate((6.0, 10.4, 14.8, 19.2, 23.6, 28.0, 32.0)):
        (gx, gy), (dx_, dy_) = T([(x, 0.9), (x + 0.3, 4.2 if ha == 0 else 3.6)])
        H.phan([(gx - 1.1, gy), (gx + 1.1, gy), (dx_, dy_)], TRANG, vien=0.3)
    for x in (8.2, 12.6, 17.0, 21.4, 25.8, 30.0):
        (gx, gy), (dx_, dy_) = _xoay_quanh([(x, 3.2), (x + 0.3, 0.0 if ha == 0 else 0.4)], ban_le, a_duoi)
        H.phan([(gx - 1.0, gy), (gx + 1.0, gy), (dx_, dy_)], TRANG, vien=0.3)
    # mắt: u mắt khắc chừa trắng, mắt son, mày son
    ex, ey = -4.4, -11.6
    H.khac_poly(tron(ex, ey, 3.6, 3.2, n=16), het=True)
    mat_son(H, ex, ey, 2.5)
    H.phan([(-8.6, -14.6), (-1.6, -15.4), (-3.2, -13.8), (-7.4, -13.4)], SON, vien=0.4)
    H.khac([(-18.0, -9.4), (-13.0, -10.6)], 0.4, 0.2, het=True)


def sinh_ngac_ngu():
    k = 4.0 * NN_TI
    return KT._to_xoay(
        "trum/ngac_ngu.png",
        [("dau_ngam", lambda H: nn_dau(H, 0.0), True), ("dau_ha", lambda H: nn_dau(H, 1.0), True), ("dot", nn_dot, True), ("duoi", nn_duoi, True)],
        k, ti_hinh=NN_TI, so_dot=6, ban_kinh_goi_y={"dau": 9, "dot": 6, "duoi": 5}, khoang_dot_goi_y={"dau_dot": 12, "dot_dot": 9},
        ti_dau=2.5, ban_kinh_ve={"dot": NN_R}, mau_hat=["muc", "nghe_nhat"], mau_hat_hex=[MUC, NGHE_NHAT],
        ghi_chu=("Ngạc Ngư (cá sấu, sáng tạo — docs/10 §4 #5; tools/sinh_hinh/kg_trum_c4.py): chuỗi đầu + đốt + đuôi kiểu xoay như Thuồng Luồng. "
                 "dau_ngam = ngậm (răng so le lộ), dau_ha = há (Đớp bờ / Phun nước: view dùng khi anim windup/attack). Chân trước ở mảnh đầu, chân sau "
                 "ở mảnh đuôi. Vẽ đuôi → đốt → đầu; mỗi mảnh xoay theo hướng của chính nó, lật dọc khi sang trái (lat). Chỉ là hình — hitbox lõi."))


# ---------------------------------------------------------------- Giao Long (rồng nước)

GL_R = 11.5
GL_BUNG = 0.34
GL_TI = 1.6          # to hơn Ngạc Ngư một chút: trùm chương


def _gl_vay_tram(H, x0, x1, r_at, buoc=3.6):
    """Vảy trám: lưới dao chéo hai chiều trên lưng mực (y từ −0,9 r tới GL_BUNG r), cắt trong vùng lưng."""
    for s in (1, -1):
        c = x1 - 12.0
        while c < x0 + 12.0:
            pts = []
            for i in range(9):
                t = i / 8
                y_rel = -0.9 + (GL_BUNG - 0.08 + 0.9) * t
                x = c + s * (y_rel + 0.3) * 6.0
                if x1 + 0.6 <= x <= x0 + 1.0:
                    pts.append((x, y_rel * r_at(x)))
            if len(pts) >= 2:
                H.khac(pts, 0.42, 0.32, het=True)
            c += buoc


def _gl_rang_cua(H, xs, r_at, h=2.2):
    """Răng cưa son nhỏ dọc sống (không phải vây — vây son to là của Thuồng Luồng)."""
    for x in xs:
        y = -r_at(x)
        H.phan([(x + 1.2, y + 0.9), (x - 0.4, y - h), (x - 1.2, y + 0.9)], SON, vien=0.45)


def gl_dot(H):
    r = GL_R
    _gl_rang_cua(H, (6.0, 2.0, -2.0), lambda x: r)
    ong, lom = _ong(9.0, -6.0, r)
    H.phan(ong, SON)
    H.khoi(_dai_ong(9.0, -6.0, r, -1.0, GL_BUNG))
    _gl_vay_tram(H, 9.0, -6.0 - lom - 0.6, lambda x: r)         # tới cả vành sau (phần lộ ra giữa hai đốt)
    for x in (7.2, 4.6, 2.0, -0.6, -3.2):          # ngấn bụng rắn
        H.net([(x, r * (GL_BUNG + 0.04)), (x - 0.2, r * 0.97)], 0.45, 0.35)
    H.gach(_dai_ong(9.0, -6.0, r, GL_BUNG, 1.0), khoang=1.0, day=0.36, tu=0.45)
    sau = [(-6.0 - lom * math.sin(math.pi * t) + 1.3, (r - 2 * r * t) * 0.86) for t in [k / 8 for k in range(1, 8)]]
    H.khac(sau, 0.42, 0.42, het=True)


def gl_duoi(H):
    """Đuôi roi thuôn nhọn, vảy trám nhỏ dần, bụng son, mũi đuôi ba gai son xếp so le."""
    r = GL_R
    x_mui = -44.0

    def rf(x):
        if x >= 4.0:
            return r
        return 0.6 + (r - 0.6) * ((x - x_mui) / (4.0 - x_mui)) ** 0.95
    _gl_rang_cua(H, (6.0, 2.0, -2.2, -6.6, -11.2, -16.0, -21.0), rf, 2.0)
    for x, s, dai in ((-29.0, -1, 3.4), (-34.6, 1, 3.0), (-39.8, -1, 2.6)):   # ba gai son so le gần mũi đuôi (không thành vây chẻ)
        y = s * rf(x)
        H.phan([(x + 2.4, y * 0.6), (x - dai, y + s * (2.6 + dai * 0.3)), (x - 0.6, y * 0.4)], SON, vien=0.5)
    than, xs = _ong_thuon(9.0, x_mui, rf)
    H.phan(than, SON)
    H.khoi([(x, -rf(x)) for x in xs] + [(x, rf(x) * GL_BUNG) for x in xs[::-1]])
    nap = [(9.0 + r * 0.55 * math.cos(t), r * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 16 for k in range(int(16 * (0.5 + math.asin(GL_BUNG) / math.pi)) + 1)]]
    H.khoi(nap + [(4.0, -r), (4.0, r * GL_BUNG)])
    _gl_vay_tram(H, 9.0, -32.0, rf, buoc=3.4)
    x = 7.0
    while x > -34.0:
        rr = rf(x)
        H.net([(x, rr * (GL_BUNG + 0.05)), (x - 0.2, rr * 0.95)], 0.4, 0.3)
        x -= 2.6
    H.gach([(x, rf(x) * GL_BUNG) for x in xs] + [(x, rf(x)) for x in xs[::-1]], khoang=1.0, day=0.34, tu=0.4)


def gl_dau(H, ha=0.0):
    """Đầu Giao Long: cổ ống (lưng vảy trám / bụng son), sọ mực mõm thuôn, hai sừng nhú, mày gai son, nanh giấy, hàm dưới son."""
    r = GL_R
    ban_le = (-7.0, 1.6)
    a_tren, a_duoi = -0.28 * ha, 0.30 * ha
    # cổ
    _gl_rang_cua(H, (-20.0, -15.6), lambda x: r)
    cap = [(-22.0 - r * 0.5 * math.cos(t), r * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 8 for k in range(9)]]
    H.phan([(-6.0, -r), (-22.0, -r)] + cap + [(-6.0, r)], SON)
    H.khoi([(-6.0, -r), (-22.0, -r)] + [(-22.0 - r * 0.5 * math.cos(t), r * math.sin(t)) for t in
                                       [-math.pi / 2 + (math.pi / 2 + math.asin(GL_BUNG)) * k / 6 for k in range(7)]] + [(-6.0, r * GL_BUNG)])
    _gl_vay_tram(H, -6.0, -25.0, lambda x: r)
    for x in (-8.0, -10.6, -13.2, -15.8, -18.4):
        H.net([(x, r * (GL_BUNG + 0.04)), (x - 0.2, r * 0.97)], 0.45, 0.35)
    # sừng nhú (vẽ trước sọ: gốc chui dưới sọ) — ngắn, mập, ngấn mực, giấy ố
    for gx, gy, tx, ty in ((-6.0, -12.0, -12.6, -21.6), (-11.4, -11.2, -18.6, -18.8)):
        nx, ny = -(ty - gy), (tx - gx)
        L = math.hypot(nx, ny) or 1
        nx, ny = nx / L * 2.2, ny / L * 2.2
        sung = muot([(gx + nx, gy + ny), ((gx + tx) / 2 + nx * 0.8, (gy + ty) / 2 + ny * 0.8), (tx, ty),
                     ((gx + tx) / 2 - nx * 0.8, (gy + ty) / 2 - ny * 0.8), (gx - nx, gy - ny)], 3, kin=True)
        H.phan(sung, GIAY_TOI, vien=0.7)
        for u in (0.3, 0.55):
            cx_, cy_ = gx + (tx - gx) * u, gy + (ty - gy) * u
            H.net([(cx_ + nx * 0.75, cy_ + ny * 0.75), (cx_ - nx * 0.75, cy_ - ny * 0.75)], 0.38, 0.3)
        H.gach(sung, khoang=0.9, day=0.3, tu=0.55)
    # hàm dưới son (nối bụng son)
    duoi = muot([(-20.0, 3.0), (-6.0, 2.6), (10.0, 2.4), (24.0, 2.4), (27.6, 3.6), (25.4, 6.2), (12.0, 7.6), (-4.0, 9.2), (-20.0, 11.0)],
                3, kin=True)
    duoi = _xoay_quanh(duoi, ban_le, a_duoi)
    mui_tren = _xoay_quanh([(28.0, 0.6)], ban_le, a_tren)[0]
    mui_duoi = _xoay_quanh([(26.0, 3.0)], ban_le, a_duoi)[0]
    if ha > 0:   # lòng miệng mực + lưỡi chẻ son
        H.khoi([ban_le, mui_tren, mui_duoi])
        g = (a_tren + a_duoi) / 2
        luoi = _xoay_quanh([(-2.0, 1.6), (26.0, 2.0), (32.0, 0.4), (28.6, 2.2), (32.4, 3.6), (26.0, 2.8), (-2.0, 2.8)], ban_le, g)
        H.phan(luoi, SON, vien=0.45)
    H.phan(duoi, SON, vien=0.85)
    for x in (-2.0, 4.0, 10.0, 16.0, 22.0):
        H.net(_xoay_quanh([(x, 4.0), (x - 0.4, 7.4 - x * 0.06)], ban_le, a_duoi), 0.36, 0.28)
    H.gach(duoi, khoang=1.0, day=0.36, tu=0.45)
    # sọ + mõm thuôn (khối mực)
    so = muot([(-22.0, -r), (-14.0, -12.6), (-5.0, -14.2), (2.0, -12.6), (8.0, -10.0), (16.0, -8.2), (23.0, -6.6), (27.6, -4.8),
               (29.4, -2.0), (27.6, 0.8), (14.0, 1.2), (-6.0, 1.6), (-22.0, 2.0)], 3, kin=True)
    so = [p if p[0] < -9.0 else _xoay_quanh([p], ban_le, a_tren)[0] for p in so]
    H.khoi(so)
    T = lambda pts: _xoay_quanh(pts, ban_le, a_tren)   # noqa: E731
    for j, y in enumerate((-8.6, -5.6, -2.6)):                    # vảy trám gáy (cùng kiểu vảy mõm), so le
        for x in [-20.0 + j % 2 * 1.8 + i * 3.6 for i in range(4)]:
            if x < -9.6:
                H.khac_poly([(x, y - 1.2), (x + 1.4, y), (x, y + 1.2), (x - 1.4, y)], het=True)
    for x, y in ((9.0, -6.4), (15.0, -5.0), (21.0, -3.8)):    # vảy mõm trám nhỏ
        H.khac_poly(T([(x, y - 1.0), (x + 1.2, y), (x, y + 1.0), (x - 1.2, y)]), het=True)
    H.khac(T(tron(26.0, -3.2, 0.8, 0.6, n=10) + [tron(26.0, -3.2, 0.8, 0.6, n=10)[0]]), 0.4, het=True)   # lỗ mũi
    # nanh + răng
    for x, dai in ((21.0, 4.4), (8.0, 3.6)):
        (gx, gy), (dx_, dy_) = T([(x, 0.8), (x + 0.4, 0.8 + dai)])
        H.phan([(gx - 1.2, gy), (gx + 1.2, gy), (dx_, dy_)], TRANG, vien=0.35)
    for x in (12.0, 15.0, 18.0, 24.4):
        (gx, gy), (dx_, dy_) = T([(x, 0.8), (x + 0.2, 2.6)])
        H.phan([(gx - 0.7, gy), (gx + 0.7, gy), (dx_, dy_)], TRANG, vien=0.25)
    if ha > 0:
        for x in (10.0, 16.0, 22.0):
            (gx, gy), (dx_, dy_) = _xoay_quanh([(x, 2.8), (x + 0.2, 0.6)], ban_le, a_duoi)
            H.phan([(gx - 0.8, gy), (gx + 0.8, gy), (dx_, dy_)], TRANG, vien=0.25)
    # mắt khắc chừa trắng + mày gai son (ba gai nhỏ)
    ex, ey = 1.0, -8.4
    H.khac_poly(T(tron(ex, ey, 3.4, 3.0, n=16)), het=True)
    (mx, my), = T([(ex, ey)])
    mat_son(H, mx, my, 2.4)
    for j, (bx, by) in enumerate(((-3.0, -11.6), (0.4, -12.0), (3.8, -11.0))):
        H.phan(T([(bx + 1.4, by + 0.8), (bx - 1.6 - j * 0.2, by - 2.6 + j * 0.4), (bx - 1.2, by + 1.0)]), SON, vien=0.4)
    # gai má son sau bản lề hàm (thay vây đầu)
    for j, (bx, by) in enumerate(((-12.0, 3.0), (-15.4, 4.6), (-18.6, 6.0))):
        H.phan([(bx + 1.6, by - 1.0), (bx - 3.4, by + 1.4 + j * 0.4), (bx + 0.8, by + 1.6)], SON, vien=0.45)


def sinh_giao_long():
    k = 4.0 * GL_TI
    return KT._to_xoay(
        "trum/giao_long.png",
        [("dau_ngam", lambda H: gl_dau(H, 0.0), True), ("dau_ha", lambda H: gl_dau(H, 1.0), True), ("dot", gl_dot, True), ("duoi", gl_duoi, True)],
        k, ti_hinh=GL_TI, so_dot=8, ban_kinh_goi_y={"dau": 9, "dot": 6, "duoi": 5}, khoang_dot_goi_y={"dau_dot": 12, "dot_dot": 9},
        ti_dau=2.5, ban_kinh_ve={"dot": GL_R}, mau_hat=["muc", "son"], mau_hat_hex=[MUC, SON],
        ghi_chu=("Giao Long (rồng nước tương truyền, trận đánh sáng tạo — docs/10 §4 #6, §5; tools/sinh_hinh/kg_trum_c4.py): chuỗi đầu + đốt + đuôi "
                 "kiểu xoay như Thuồng Luồng. Hai sừng nhú, thân rắn vảy trám, bụng son, đuôi roi ba gai son — không bờm / râu / vây đầu. "
                 "dau_ha = há, lưỡi chẻ (Rình cắn, Trườn lên bờ: anim windup/attack). Lặn: ChainView.dive_mod nhuộm chàm + mờ. Không có khung chết "
                 "(hết máu lặn đi). Chỉ là hình — hitbox lõi."))


def _hau_ky(rel: str) -> int:
    """06 §2: pixel pha mép quá gần lõi đạn địch (cả sau Ác Mộng) → in đậm về mực (như kg_quai_c3.giu_cach_dan_to)."""
    p = os.path.join(chung.DIR_ASSETS, rel)
    a = np.asarray(Image.open(p).convert("RGBA")).copy()
    n = KK.giu_cach_dan(a, ac_mong=True)
    if n:
        chung.luu(a, rel)
    return n


def sinh() -> list:
    out = []
    for rel, fn in (("trum/ngac_ngu.png", sinh_ngac_ngu), ("trum/giao_long.png", sinh_giao_long)):
        to = fn()
        _hau_ky(rel)
        out.append((rel, to, 1))
    return out


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
