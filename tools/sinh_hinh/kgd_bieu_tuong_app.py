#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Biểu tượng app — BA PHƯƠNG ÁN để chủ dự án chọn (story 008 AC1, bước 1; docs/06 §3.8, 08 §4).

Chưa nối vào export_presets.cfg: chủ dự án chọn một phương án rồi mới làm bản chính thức vào assets/.
Mọi hình in theo lõi Khắc gỗ (kg_khac.Tranh / kg_hinh.Hinh): giấy dó → bản màu lệch bản, vân gỗ → bản mực mép sần, lỗ mực → điểm sáng.
Chỉ màu trong kg_mau (06 §0.1). Không chữ Hán, không mô-típ Nhật/Trung (06 §4.6).

  a_mat_long_quan   Mặt Lạc Long Quân đội mũ lông chim Lạc, nền chàm có tia mặt trời trống đồng, triện son ký góc như tranh khắc.
  b_rong_trong_dong Rồng nước (Hóa Rồng) cuộn quanh mặt trời 14 cánh giữa mặt trống đồng, nền đồng.
  c_trien_son       Triện son "LẠC LONG QUÂN" khắc chữ trắng, viền răng cưa Đông Sơn, in trên tờ giấy có mặt trống mờ (liền với splash).

Đầu ra (tools/out/ có .gdignore và không commit):
  tools/out/bieu_tuong_app/<phương án>/
      icon_1024.png      1024 × 1024 RGB, KHÔNG kênh alpha, không bo góc (App Store; iOS tự bo)
      icon_512.png       512 × 512 PNG 32-bit RGBA, alpha 255 toàn ảnh, không bo góc (Google Play tự bo)
      icon_192.png       192 × 192 (Godot launcher_icons/main_192x192)
      android_fg.png     432 × 432 RGBA, nền trong suốt; phần chính nằm trong vòng an toàn 66 dp (bán kính 0,306 khung)
      android_bg.png     432 × 432 RGB, phủ kín
      xem_thich_ung.png  ghép fg + bg dưới mặt nạ tròn / squircle / vuông bo (kiểm vùng an toàn), có vòng 66 dp
  tools/out/bieu_tuong_app/so_sanh.png   mỗi phương án ở 1024 (hiển thị 50%), 180, 96, 48 px trên màn hình chính sáng (iOS) và tối (Android)
  tools/out/bieu_tuong_app/so_sanh_48_x4.png   bản 48 px phóng ×4 (điểm ảnh thật) để soi độ đọc

Chạy:  python3 tools/sinh_hinh/kgd_bieu_tuong_app.py [a b c]   (≈ 1 phút; tất định, seed cố định)
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import chung  # noqa: E402
import kg_hinh  # noqa: E402
from kg_hinh import Hinh  # noqa: E402
from kg_khac import (PHONG_DAM, PHONG_THUONG, Bien, Tranh, cung, la_long, muot, net_poly, run, sao_poly,  # noqa: E402
                     tron, xoan)
from kg_mau import (CHAM, CHAM_SANG, GIAY, GIAY_TOI, MUC, NGHE, NGHE_NHAT, SON, TRANG)  # noqa: E402

DIR_RA = os.path.join(chung.DIR_OUT, "bieu_tuong_app")

# Android adaptive: khung 108 dp, mặt nạ hiện 72 dp (2/3), vùng an toàn 66 dp (đường kính 0,611 khung).
TI_HIEN = 72 / 108
R_AN_TOAN = 66 / 108 / 2          # bán kính vùng an toàn / cạnh khung

SS_ANH = 2                         # vẽ ở 2× rồi thu (khử răng cưa, giữ hạt giấy mịn)


# ================================================================ tiện ích chung

# kg_hinh.Hinh làm run mép theo T.k (hợp với k ≈ 6 của sprite). Biểu tượng vẽ ở k ≈ 60–85 px/đơn vị: mép run thành cạnh gãy
# dài ~70 px. Trong script này thu nhỏ bước và biên độ run để mép vẫn run tay mà đường cong còn tròn.
_run_goc = kg_hinh.run


def _run_bieu_tuong(pts, bien=1.5, buoc=5.0, seed=0, kin=True):
    return _run_goc(pts, bien=bien * 0.3, buoc=max(3.0, buoc * 0.07), seed=seed, kin=kin)


kg_hinh.run = _run_bieu_tuong

def _bien(cx, cy, R, goc=0.0, lat=False):
    """Hệ toạ độ phương án: đơn vị = R/12 (hình chính nằm trong ±12 đơn vị)."""
    return Bien(cx, cy, R / 12.0, lat, goc)


def _lech(R):
    return (max(1.5, R / 110.0), max(1.0, R / 160.0))


def _in_nen(tr, mau, a=0.95, van=0.25):
    m = np.ones((tr.h, tr.w), np.float32)
    tr.nhan(m, 0, 0, mau, a, van=van)


def _mat_na_ve(tr, fn):
    m, x0, y0 = tr.mat_na(fn, (0, 0, tr.w, tr.h))
    return m


def _xoay_diem(pts, cx, cy, g):
    c, s = math.cos(g), math.sin(g)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


# ================================================================ A — Mặt Lạc Long Quân

def a_nen(tr, cx, cy, R):
    """Nền chàm in một lượt có vân gỗ + tia mặt trời trống đồng (chàm in hai lượt xen kẽ) quanh đầu."""
    _in_nen(tr, CHAM, 0.96, van=0.28)
    k = R / 12.0
    hx, hy = cx, cy - 1.0 * k
    L = max(tr.w, tr.h) * 1.2

    def tia(v):
        n = 14
        for i in range(n):
            a0 = -math.pi / 2 + (i - 0.25) * 2 * math.pi / n
            a1 = -math.pi / 2 + (i + 0.25) * 2 * math.pi / n
            v.poly([(hx, hy), (hx + math.cos(a0) * L, hy + math.sin(a0) * L), (hx + math.cos(a1) * L, hy + math.sin(a1) * L)])
    tr.nhan(_mat_na_ve(tr, tia), 0, 0, CHAM, 0.55, van=0.35, mep=0.3)

    def vong(v):   # vành trống mờ: hai vòng mực mảnh + chuỗi chấm
        for r in (13.3, 14.4):
            v.vong(hx, hy, r * k, 0.16 * k)
        for i in range(40):
            a = i / 40 * 2 * math.pi
            v.tron(hx + math.cos(a) * 13.85 * k, hy + math.sin(a) * 13.85 * k, 0.17 * k)
    tr.nhan(_mat_na_ve(tr, vong), 0, 0, MUC, 0.45, mep=0.3, lo=0.4)


def _long_vu_icon(H, gx, gy, goc_dai, rong=1.0):
    """Lông chim Lạc: thân mực thuôn dài, ngọn nghệ, sống lông đục trắng. Giữa các lông có khe để hình bóng đọc ra từng chiếc."""
    for deg, L in goc_dai:
        a = math.radians(deg)
        s = 1 if deg > -90 else -1 if deg < -90 else 0
        pts = [(gx + math.cos(a + 0.16 * t * s) * L * t, gy + math.sin(a + 0.16 * t * s) * L * t) for t in [j / 12 for j in range(13)]]
        H.khoi(net_poly(pts, 0, wfn=lambda t: la_long(t, rong), muot_n=0))
        H.phan(net_poly(pts[7:], 0, wfn=lambda t: la_long(0.58 + t * 0.42, rong) * 0.92), NGHE, vien=0.28)
        H.khac(pts[2:8], 0.34, 0.16, het=True)


def a_hinh(tr, cx, cy, R, seed=11, trien=None):
    """Tượng bán thân Long Quân nhìn thẳng. Toạ độ đơn vị: mặt tâm (0, 3.4), cằm y≈8.8, ngọn lông cao nhất y≈-11.4."""
    T = _bien(cx, cy, R)
    H = Hinh(T, vien=0.40, seed=seed)
    fy = 3.5
    # --- vai trần (da giấy, xăm xoắn), kéo xuống quá mép để phủ vùng tràn
    vai = [(-16, 24), (-15.0, 13.8), (-11.0, 10.9), (-4.4, 9.6), (4.4, 9.6), (11.0, 10.9), (15.0, 13.8), (16, 24)]
    H.phan(muot(vai, 3, kin=True), None)
    for sx in (-1, 1):
        H.net(xoan(sx * 9.6, 14.0, 1.6, 1.7, 26, chieu=sx), 0.3)
    # vòng cổ đồng (nghệ) có vòng tròn tiếp tuyến khắc
    vc = [(-7.2, 10.2), (-3.8, 12.2), (0, 12.8), (3.8, 12.2), (7.2, 10.2)]
    H.phan(net_poly(vc, 1.8, muot_n=4), NGHE, vien=0.34)
    pv = muot(vc, 6)
    for i in range(2, len(pv) - 1, 3):
        x, y = pv[i]
        H.khac_poly(tron(x, y, 0.4, n=12))
    # --- mũ lông chim Lạc (sau đầu): 7 lông, quạt 130°
    _long_vu_icon(H, 0.0, fy - 4.7, [(-155, 7.6), (-134, 8.8), (-112, 9.7), (-90, 10.2), (-68, 9.7), (-46, 8.8), (-25, 7.6)], rong=1.45)
    # búi tóc giữ gốc lông
    H.khoi(muot(tron(0, fy - 5.4, 2.3, 1.5, n=12), 2, kin=True))
    # --- tóc dài xoã sau gáy
    H.khoi(muot([(-5.6, fy - 2.0), (-6.4, fy + 2.5), (-6.5, fy + 6.6), (-4.6, fy + 7.4), (4.6, fy + 7.4), (6.5, fy + 6.6),
                 (6.4, fy + 2.5), (5.6, fy - 2.0)], 4, kin=True))
    # cổ
    H.phan([(-2.4, fy + 4.6), (2.4, fy + 4.6), (2.8, 11.0), (-2.8, 11.0)], None)
    H.net([(1.9, fy + 6.2), (2.2, 10.0)], 0.22)
    # --- mặt
    mat = muot([(math.cos(a) * 5.0, fy + math.sin(a) * (5.6 if math.sin(a) > 0 else 5.3)) for a in [i / 20 * 6.2832 for i in range(20)]],
               4, kin=True)
    H.phan(mat, None)
    # mũ tóc che trán (đường chân tóc nhọn giữa)
    toc = cung(0, fy, 5.35, math.radians(182), math.radians(358), 20)
    toc += [(5.1, fy - 1.7), (2.6, fy - 2.7), (0, fy - 2.2), (-2.6, fy - 2.7), (-5.1, fy - 1.7)]
    H.khoi(muot(toc, 3, kin=True))
    # băng trán đồng: răng cưa khắc
    bt = [(-5.4, fy - 2.9), (0, fy - 3.9), (5.4, fy - 2.9)]
    H.phan(net_poly(bt, 1.1, muot_n=4), NGHE, vien=0.28)
    for i in range(7):
        x = -3.9 + i * 1.3
        y = fy - 3.45 - 0.42 * (1 - (abs(i - 3) / 3) ** 2)
        H.khac_poly([(x - 0.36, y + 0.32), (x + 0.36, y + 0.32), (x, y - 0.28)])
    # lọn tóc hai bên má
    for sx in (-1, 1):
        H.net([(sx * 4.7, fy - 1.8), (sx * 5.3, fy + 1.6), (sx * 4.75, fy + 4.6)], 1.0, 0.2, muot_n=4)
    # mắt khắc chừa trắng (hình lá, đuôi xếch)
    ey = fy + 0.75
    for sx in (-1, 1):
        ex = sx * 2.05
        hoc = [(ex - 1.55 * sx, ey + 0.25), (ex - 0.5 * sx, ey - 0.75), (ex + 0.9 * sx, ey - 0.95), (ex + 1.95 * sx, ey - 0.65),
               (ex + 1.0 * sx, ey + 0.75), (ex - 0.55 * sx, ey + 0.8)]
        H.khoi(muot(hoc, 3, kin=True))
        long = [(ex - 1.0 * sx, ey + 0.2), (ex - 0.3 * sx, ey - 0.35), (ex + 0.8 * sx, ey - 0.5), (ex + 1.35 * sx, ey - 0.4),
                (ex + 0.7 * sx, ey + 0.35), (ex - 0.4 * sx, ey + 0.42)]
        H.khac_poly(muot(long, 3, kin=True), het=True)
        H.khoi(tron(ex + 0.12 * sx, ey - 0.02, 0.44, 0.47, n=14))
        # mày: vết dao xếch, đầu trong thấp
        H.net([(sx * 0.7, ey - 1.15), (sx * 2.3, ey - 1.75), (sx * 4.0, ey - 2.45)], 0.8, 0.28, muot_n=3)
    # chấm son giữa trán
    H.phan(tron(0, fy - 1.3, 0.34, n=12), SON, vien=0.0)
    # mũi: một nét dao + cánh mũi
    H.net([(0.1, ey + 0.4), (0.4, ey + 2.2), (-0.35, ey + 2.5)], 0.3, 0.24, muot_n=3)
    # miệng: môi mím, hai khoé hạ (cương quyết)
    H.net([(-1.5, fy + 4.0), (-0.55, fy + 3.8), (0.55, fy + 3.8), (1.5, fy + 4.0)], 0.38, 0.38, muot_n=3)
    # bóng má phải (gạch mảnh)
    H.gach(mat, khoang=0.42, day=0.14, tu=0.83)
    H.in_len(tr, lech=_lech(R), ss=3, mep=0.3, lo=0.4)
    if trien is not None:
        tx, ty, ts = trien
        trien_son(tr, T(tx, ty), ts * T.k, chu=("LLQ",), goc=0.07, seed=seed + 3, vien_rang=False, de_giay=True)


# ================================================================ triện son (dùng cho A và C)

def trien_son(tr, tam, canh, chu=("LẠC", "LONG", "QUÂN"), goc=-0.035, seed=5, vien_rang=True, a=0.96, de_giay=False):
    """Triện son vuông mép sần, chữ khắc trắng (âm bản) như dấu thật — cùng ngôn ngữ với splash (kgd_man.khoi_dong).
    vien_rang: thêm dải răng cưa Đông Sơn khắc giữa hai vạch viền."""
    cx, cy = tam
    S = canh
    pad = int(S * 0.12)
    N = int(S + 2 * pad)
    x0, y0 = int(cx - N / 2), int(cy - N / 2)
    o = N / 2
    goc_pts = [(o - S / 2 + S * 0.010, o - S / 2 + S * 0.018), (o + S / 2 - S * 0.008, o - S / 2 + S * 0.006),
               (o + S / 2 - S * 0.014, o + S / 2 - S * 0.012), (o - S / 2 + S * 0.006, o + S / 2 - S * 0.004)]
    P = run(goc_pts, bien=S * 0.0065, buoc=max(3.0, S * 0.018), seed=seed)
    P = _xoay_diem(P, o, o, goc)
    ss = 3
    im = Image.new("L", (N * ss, N * ss), 0)
    ImageDraw.Draw(im).polygon([(x * ss, y * ss) for x, y in P], fill=255)
    m = np.asarray(im.reduce(ss), np.float32) / 255

    # bản khắc (phần bị đục): viền đôi + răng cưa + chữ
    km = Image.new("L", (N * ss, N * ss), 0)
    d = ImageDraw.Draw(km)
    lw = max(2, int(S * 0.028 * ss))
    i1 = (S * 0.075) * ss
    b0, b1 = (o - S / 2) * ss + i1, (o + S / 2) * ss - i1
    d.rectangle((b0, b0, b1, b1), outline=255, width=lw)
    if vien_rang:
        i2 = (S * 0.135) * ss
        c0, c1 = (o - S / 2) * ss + i2, (o + S / 2) * ss - i2
        d.rectangle((c0, c0, c1, c1), outline=255, width=max(1, int(lw * 0.6)))
        # răng cưa giữa hai viền, mũi chỉ vào trong
        h_r = (i2 - i1) * 0.78
        n = 13
        buoc = (b1 - b0) / n
        for k in range(n):
            a0 = b0 + k * buoc
            a1 = a0 + buoc
            am = (a0 + a1) / 2
            e = lw / 2
            d.polygon([(a0, b0 + e), (a1, b0 + e), (am, b0 + e + h_r)], fill=255)              # trên
            d.polygon([(a0, b1 - e), (a1, b1 - e), (am, b1 - e - h_r)], fill=255)              # dưới
            d.polygon([(b0 + e, a0), (b0 + e, a1), (b0 + e + h_r, am)], fill=255)              # trái
            d.polygon([(b1 - e, a0), (b1 - e, a1), (b1 - e - h_r, am)], fill=255)              # phải
        vung = (c1 - c0) - lw * 2
    else:
        vung = (b1 - b0) - lw * 2
    so_dong = len(chu)
    co = vung / (so_dong * 1.12) if so_dong > 1 else vung * 0.42
    f = ImageFont.truetype(PHONG_DAM, int(co))
    # co chữ theo dòng rộng nhất
    rong = max(d.textlength(t, font=f) for t in chu)
    if rong > vung * 0.94:
        co *= vung * 0.94 / rong
        f = ImageFont.truetype(PHONG_DAM, int(co))
    buoc_dong = co * 1.06
    y_dau = o * ss - buoc_dong * (so_dong - 1) / 2 + co * 0.07
    for i, t in enumerate(chu):
        d.text((o * ss, y_dau + i * buoc_dong), t, font=f, fill=255, anchor="mm")
    km = km.rotate(-math.degrees(goc), resample=Image.BICUBIC, center=(o * ss, o * ss))
    k_ = np.asarray(km.reduce(ss), np.float32) / 255
    if de_giay:   # dán mảnh giấy dưới triện (đóng triện lên nền màu đậm thì son vẫn tươi, chữ khắc lộ giấy)
        tr.phu(m, x0, y0, GIAY, 1.0, mep=0.5)
    tr.nhan(np.clip(m - k_, 0, 1), x0, y0, SON, a, mep=0.7, lo=0.8, van=0.35)


# ================================================================ B — Rồng cuộn trống đồng

def b_nen(tr, cx, cy, R):
    """Mặt trống đồng: đồng = bản nghệ vân gỗ trên giấy; vành hoa văn bằng bản mực (vòng tiếp tuyến, răng cưa, vạch)."""
    _in_nen(tr, NGHE, 0.80, van=0.32)
    tr.nhan(np.ones((tr.h, tr.w), np.float32), 0, 0, "#C9B98F", 0.22, van=1.0)
    _vanh_trong(tr, cx, cy, R / 12.0, 0.55)


def _vanh_trong(tr, cx, cy, k, a, mau=MUC):
    """Các vành hoa văn mặt trống (đơn vị k px): răng cưa 10.6–11.5, vòng tiếp tuyến 13.6, vạch kẻ 16–17.6."""

    def vanh(v):
        # vành trong / ngoài
        for r, w in ((10.55, 0.30), (11.55, 0.14), (12.25, 0.30), (15.0, 0.14), (15.7, 0.30)):
            v.vong(cx, cy, r * k, w * k)
        # răng cưa giữa 10.55 và 11.55
        n = 56
        for i in range(n):
            a0, a1, a2 = i / n * 6.2832, (i + 0.5) / n * 6.2832, (i + 1) / n * 6.2832
            v.poly([(cx + math.cos(a0) * 10.7 * k, cy + math.sin(a0) * 10.7 * k), (cx + math.cos(a1) * 11.45 * k, cy + math.sin(a1) * 11.45 * k),
                    (cx + math.cos(a2) * 10.7 * k, cy + math.sin(a2) * 10.7 * k)])
        # vòng tròn tiếp tuyến (góc khung)
        n2 = 34
        rr = 13.6
        for i in range(n2):
            a = i / n2 * 6.2832
            x, y = cx + math.cos(a) * rr * k, cy + math.sin(a) * rr * k
            v.vong(x, y, 0.95 * k, 0.17 * k)
            v.tron(x, y, 0.3 * k)
        for i in range(n2):
            a = (i + 0.5) / n2 * 6.2832
            a0, a1 = a - 0.5 / n2 * 6.2832, a + 0.5 / n2 * 6.2832
            v.duong([(cx + math.cos(a0) * (rr + 0.9) * k, cy + math.sin(a0) * (rr + 0.9) * k),
                     (cx + math.cos(a1) * (rr - 0.9) * k, cy + math.sin(a1) * (rr - 0.9) * k)], 0.13 * k)
        # vạch kẻ ngoài cùng
        for i in range(120):
            a = i / 120 * 6.2832
            v.duong([(cx + math.cos(a) * 16.2 * k, cy + math.sin(a) * 16.2 * k), (cx + math.cos(a) * 17.6 * k, cy + math.sin(a) * 17.6 * k)],
                    0.12 * k)
    tr.nhan(_mat_na_ve(tr, vanh), 0, 0, mau, a, mep=0.35, lo=0.4)


def _dau_rong(H, T0, s=1.0, mau_bom=NGHE):
    """Đầu rồng (toạ độ đầu: hướng +x, gáy ở x≈-4). T0(x, y) đổi sang toạ độ phương án. Theo hình rồng nước của game
    (nhan_vat/rong_nuoc.png): mõm dài, mắt tròn tròng nghệ, miệng son răng trắng, bờm gai nghệ, sừng gạc trắng, râu mực."""
    def P(pts):
        return [T0(x * s, y * s) for x, y in pts]
    # bờm gai nghệ toả về sau
    for g, L in ((132, 5.4), (156, 6.8), (180, 7.2), (204, 6.2), (226, 4.8)):
        a = math.radians(g)
        bx, by = -2.4, -0.6
        tip = (bx + math.cos(a) * L, by + math.sin(a) * L)
        n = (math.cos(a + math.pi / 2) * 1.7, math.sin(a + math.pi / 2) * 1.7)
        H.phan(P([(bx + n[0], by + n[1]), tip, (bx - n[0], by - n[1])]), mau_bom, vien=0.34)
    # sừng gạc (giấy trần)
    for dx, g in ((-1.2, -118), (0.4, -104)):
        a = math.radians(g)
        b = (dx, -3.6)
        t = (b[0] + math.cos(a) * 3.0, b[1] + math.sin(a) * 3.0)
        H.phan(P(net_poly([b, t], 0.95, 0.35)), None, vien=0.28)
        m = (b[0] + math.cos(a) * 1.8, b[1] + math.sin(a) * 1.8)
        H.phan(P(net_poly([m, (m[0] - 1.2, m[1] - 0.7)], 0.6, 0.25)), None, vien=0.26)
    # hàm dưới (mở)
    ham_duoi = [(-2.6, 0.4), (1.5, 1.2), (6.4, 2.9), (7.4, 3.8), (6.6, 4.5), (1.2, 3.6), (-2.8, 2.6)]
    # lòng miệng son
    H.phan(P(muot([(-2.2, -0.2), (7.6, -0.8), (7.2, 3.0), (1.0, 2.0), (-2.4, 1.6)], 3, kin=True)), SON, vien=0.3)
    H.phan(P(muot(ham_duoi, 2, kin=True)), CHAM_SANG)
    for i in range(4):   # răng dưới
        x = 1.6 + i * 1.35
        y = 1.55 + i * 0.42
        H.phan(P([(x - 0.42, y + 0.1), (x + 0.42, y + 0.25), (x + 0.1, y - 1.05)]), TRANG, vien=0.16)
    # hàm trên / sọ
    so = [(-4.4, -1.6), (-3.2, -3.6), (-0.6, -4.3), (2.4, -3.4), (6.0, -2.6), (8.9, -2.0), (9.6, -1.0), (8.6, -0.1), (5.0, -0.3),
          (1.0, -0.1), (-2.4, 0.6), (-4.2, 0.4)]
    H.phan(P(muot(so, 2, kin=True)), CHAM_SANG)
    H.gach(P(so), khoang=0.62, day=0.22, tu=0.72)
    for i in range(5):   # răng trên
        x = 1.0 + i * 1.45
        y = -0.15 - i * 0.03
        H.phan(P([(x - 0.45, y - 0.1), (x + 0.45, y - 0.1), (x + 0.05, y + 1.15)]), TRANG, vien=0.16)
    # lỗ mũi + mày gai
    H.khoi(P(tron(8.4, -1.7, 0.42, 0.3, n=8)))
    H.phan(P([(-2.6, -3.0), (-0.4, -4.9), (1.6, -3.5), (0.4, -3.0)]), NGHE, vien=0.28)
    # mắt tròn: lòng giấy, tròng nghệ, con ngươi mực, đốm sáng
    H.phan(P(tron(0.2, -2.0, 1.45, n=16)), TRANG, vien=0.36)
    H.phan(P(tron(0.45, -1.95, 0.95, n=14)), NGHE, vien=0.0)
    H.khoi(P(tron(0.6, -1.95, 0.48, n=12)))
    # vảy đục sáng sau má
    for (x, y) in ((-2.4, -1.4), (-2.9, -0.2)):
        H.sang(P(cung(x, y, 0.6, math.radians(200), math.radians(340), 6)), 0.2, 0.2, mau=TRANG)
    # râu mực dài
    H.net(P([(7.6, -1.4), (9.6, -3.4), (11.6, -3.8), (12.8, -3.0)]), 0.3, 0.12, muot_n=5)
    H.net(P([(6.6, 0.6), (8.6, 2.0), (9.0, 4.2), (10.4, 5.4)]), 0.3, 0.12, muot_n=5)


def b_hinh(tr, cx, cy, R, seed=21, nen_tam=True):
    T = _bien(cx, cy, R)
    k = T.k
    # mặt trời 14 cánh giữa trống: đĩa mực, cánh đồng nghệ khắc nổi, nút giữa
    if nen_tam:
        def mt(v):
            v.tron(cx, cy, 4.9 * k)
        tr.nhan(_mat_na_ve(tr, mt), 0, 0, MUC, 1.0, mep=0.4, lo=0.35)

        def canh(v):
            v.poly(sao_poly(cx, cy, 14, 4.45 * k, 1.25 * k))
        m = _mat_na_ve(tr, canh)
        tr.phu(m, 0, 0, NGHE_NHAT, 1.0, mep=0.25)
        tr.nhan(m, 0, 0, NGHE, 0.75, van=0.4)

        def nut(v):
            v.vong(cx, cy, 1.35 * k, 0.28 * k)
            v.tron(cx, cy, 0.45 * k)
        tr.nhan(_mat_na_ve(tr, nut), 0, 0, MUC, 1.0, mep=0.3, lo=0.3)
    H = Hinh(T, vien=0.40, seed=seed)
    # thân rồng: xoắn quanh mặt trời theo chiều kim đồng hồ, đuôi ở trên-trái, cổ vươn lên đỉnh
    # thân rồng: đuôi ở trên-trái (vây đuôi nghệ chẻ đôi), chạy ngược chiều kim đồng hồ quanh mặt trời, cổ vươn lên đầu ở trên-phải
    th0, th1 = math.radians(-128), math.radians(-400)
    n = 100
    S = []
    for i in range(n + 1):
        t = i / n
        th = th0 + (th1 - th0) * t
        r = 6.8 + 1.4 * max(0.0, 1 - t / 0.2) ** 2
        S.append((math.cos(th) * r, math.sin(th) * r))
    # cổ: từ cuối vòng (trên-phải) uốn lên gáy đầu rồng
    S += [(4.3, -5.9), (3.1, -7.1), (2.2, -7.6)]
    S = muot(S, 3)
    m = len(S)

    def w(t):   # đuôi mảnh → thân dày → cổ hơi thon
        return 0.6 + 2.3 * min(1.0, t / 0.42) ** 0.8 - 0.35 * max(0.0, (t - 0.88) / 0.12)
    # chân (vẽ trước thân để thân đè gốc chân)
    for th_c, huong in ((28, 1), (160, 1)):
        a = math.radians(th_c)
        bx, by = math.cos(a) * 6.9, math.sin(a) * 6.9
        ox, oy = math.cos(a) * 2.0, math.sin(a) * 2.0
        tx, ty = -math.sin(a) * 1.6, math.cos(a) * 1.6
        dui = [(bx - tx * 0.5, by - ty * 0.5), (bx + ox * 0.7 - tx * 0.2, by + oy * 0.7 - ty * 0.2), (bx + ox + tx * 0.5, by + oy + ty * 0.5)]
        fx, fy = dui[-1]
        for j in (-1, 0, 1):
            g = a + j * 0.6 + 0.5
            H.phan(net_poly([(fx, fy), (fx + math.cos(g) * 1.5, fy + math.sin(g) * 1.5)], 0.6, 0.05), NGHE, vien=0.22)
        H.phan(net_poly(dui, 1.5, 0.95, muot_n=3), CHAM_SANG, vien=0.32)
    # gai lưng nghệ ở mép ngoài
    for i in range(14, m - 24, 19):
        t = i / (m - 1)
        x, y = S[i]
        x2, y2 = S[i + 1]
        dx, dy = x2 - x, y2 - y
        L = math.hypot(dx, dy) or 1
        nx, ny = dy / L, -dx / L          # pháp tuyến phía ngoài (thân chạy theo chiều kim đồng hồ)
        if nx * x + ny * y < 0:
            nx, ny = -nx, -ny
        ww = w(t) / 2
        h = 0.9 + 1.7 * min(1.0, t / 0.35)
        bx, by = x + nx * ww * 0.6, y + ny * ww * 0.6
        H.phan([(bx - dx / L * 1.0, by - dy / L * 1.0), (bx + nx * h - dx / L * 0.9, by + ny * h - dy / L * 0.9),
                (bx + dx / L * 0.8, by + dy / L * 0.8)], CHAM, vien=0.24)
    # vây đuôi nghệ chẻ đôi
    dx, dy = S[0][0] - S[4][0], S[0][1] - S[4][1]
    L = math.hypot(dx, dy) or 1
    dx, dy = dx / L, dy / L
    nx, ny = -dy, dx
    x, y = S[1]
    for sg in (1, -1):
        H.phan([(x - dx * 0.6 + nx * 0.3 * sg, y - dy * 0.6 + ny * 0.3 * sg), (x + dx * 3.0 + nx * 2.4 * sg, y + dy * 3.0 + ny * 2.4 * sg),
                (x + dx * 1.6 + nx * 0.5 * sg, y + dy * 1.6 + ny * 0.5 * sg), (x + dx * 0.8, y + dy * 0.8)], CHAM, vien=0.26)
    than = net_poly(S, 0, wfn=w)
    H.phan(than, CHAM_SANG)
    # bụng: dải nghệ nhạt phía trong có vạch đốt
    def wb(t):
        return w(t) * 0.38
    bung_s = []
    for i in range(m):
        t = i / (m - 1)
        x, y = S[i]
        x2, y2 = S[min(m - 1, i + 1)] if i < m - 1 else S[i]
        xa, ya = S[max(0, i - 1)]
        dx, dy = x2 - xa, y2 - ya
        L = math.hypot(dx, dy) or 1
        nx, ny = dy / L, -dx / L
        if nx * x + ny * y > 0:
            nx, ny = -nx, -ny
        off = w(t) / 2 - wb(t) / 2 - 0.12
        bung_s.append((x + nx * off, y + ny * off))
    H.phan(net_poly(bung_s[4:-2], 0, wfn=lambda t: wb(0.04 + t * 0.94)), NGHE_NHAT, vien=0.2)
    for i in range(10, m - 6, 8):
        t = i / (m - 1)
        x, y = bung_s[i]
        xa, ya = S[i]
        H.net([(x + (x - xa) * 0.35, y + (y - ya) * 0.35), (x - (x - xa) * 0.45, y - (y - ya) * 0.45)], 0.16)
    # vảy: vòng cung sáng theo thân
    for i in range(20, m - 16, 13):
        t = i / (m - 1)
        x, y = S[i]
        if w(t) < 1.4:
            continue
        xa, ya = S[i - 1]
        x2, y2 = S[i + 1]
        dx, dy = x2 - xa, y2 - ya
        L = math.hypot(dx, dy) or 1
        nx, ny = dy / L, -dx / L
        if nx * x + ny * y < 0:
            nx, ny = -nx, -ny
        c = (x + nx * w(t) * 0.12, y + ny * w(t) * 0.12)
        g0 = math.atan2(ny, nx)
        H.sang(cung(c[0], c[1], w(t) * 0.22, g0 - math.pi * 0.42, g0 + math.pi * 0.42, 8), 0.2, 0.2)
    # đầu rồng ở đỉnh, nhìn sang phải, hơi ngẩng
    hx, hy = 3.4, -7.9
    g = -0.30
    c, s_ = math.cos(g), math.sin(g)

    def T0(x, y):
        return (hx + x * c - y * s_, hy + x * s_ + y * c)
    _dau_rong(H, T0, s=0.6, mau_bom=CHAM)
    H.in_len(tr, lech=_lech(R), ss=3, mep=0.3, lo=0.4)


# ================================================================ C — Triện son

def c_nen(tr, cx, cy, R):
    """Tờ giấy dó; mặt trống in rất mờ phía sau (như splash): quầng đồng loãng + vành hoa văn mực nhạt lộ ở bốn góc."""
    k = R / 12.0
    m, _, _ = tr.mat_na(lambda v: v.tron(cx, cy, 16.0 * k), (0, 0, tr.w, tr.h))
    tr.nhan(m, 0, 0, NGHE, 0.22, van=0.4)
    _vanh_trong(tr, cx, cy, k, 0.30)


def c_hinh(tr, cx, cy, R, seed=31, canh=19.4):
    T = _bien(cx, cy, R)
    trien_son(tr, (cx, cy), canh * T.k, seed=seed, de_giay=True)


# ================================================================ phương án

PHUONG_AN = {
    "a": dict(ten="a_mat_long_quan", tieu_de="A · Mặt Long Quân", giay=GIAY, nen=a_nen, ti_thich_ung=0.93,
              hinh=lambda tr, cx, cy, R, kieu: a_hinh(tr, cx, cy, R, trien=(7.7, 8.0, 3.7) if kieu == "day_du" else (6.2, 7.0, 3.2))),
    "b": dict(ten="b_rong_trong_dong", tieu_de="B · Rồng cuộn Trống Đồng", giay=GIAY, nen=b_nen, ti_thich_ung=0.95,
              hinh=lambda tr, cx, cy, R, kieu: b_hinh(tr, cx, cy, R)),
    "c": dict(ten="c_trien_son", tieu_de="C · Triện Son", giay=GIAY, nen=c_nen,
              hinh=lambda tr, cx, cy, R, kieu: c_hinh(tr, cx, cy, R, canh=19.6 if kieu == "day_du" else 15.2)),
}


def ve_day_du(pa, S=1024) -> Image.Image:
    """Biểu tượng vuông đầy đủ (iOS / Play): nền + hình, không bo góc, không trong suốt."""
    N = S * SS_ANH
    tr = Tranh(N, N, ss=2, seed=1024 + ord(pa["ten"][0]), giay=pa["giay"], toi_mep=0.06)
    R = N / 2
    pa["nen"](tr, N / 2, N / 2, R)
    pa["hinh"](tr, N / 2, N / 2, R, "day_du")
    return tr.anh().convert("RGB").resize((S, S), Image.LANCZOS)


def ve_thich_ung(pa, S=432) -> tuple[Image.Image, Image.Image]:
    """Android adaptive: (foreground RGBA trong suốt, background RGB). Hình co về 72/108 để khớp vùng hiện của mặt nạ."""
    N = S * 3
    R = N / 2 * TI_HIEN * pa.get("ti_thich_ung", 1.0)
    bg = Tranh(N, N, ss=2, seed=432 + ord(pa["ten"][0]), giay=pa["giay"], toi_mep=0.0)
    pa["nen"](bg, N / 2, N / 2, R)
    fg = Tranh(N, N, ss=2, seed=433 + ord(pa["ten"][0]), giay=None, toi_mep=0.0)
    pa["hinh"](fg, N / 2, N / 2, R, "thich_ung")
    return fg.anh().resize((S, S), Image.LANCZOS), bg.anh().convert("RGB").resize((S, S), Image.LANCZOS)


# ================================================================ mặt nạ + tờ so sánh

def mat_na_squircle(n, mu=5.0) -> Image.Image:
    """Mặt nạ kiểu iOS (siêu elip |x|^mu + |y|^mu ≤ 1), vẽ 4× rồi thu."""
    s = n * 4
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    u = np.abs((xx + 0.5) / s * 2 - 1)
    v = np.abs((yy + 0.5) / s * 2 - 1)
    m = ((u ** mu + v ** mu) <= 1).astype(np.uint8) * 255
    return Image.fromarray(m, "L").resize((n, n), Image.LANCZOS)


def mat_na_tron(n) -> Image.Image:
    im = Image.new("L", (n * 4, n * 4), 0)
    ImageDraw.Draw(im).ellipse((0, 0, n * 4 - 1, n * 4 - 1), fill=255)
    return im.resize((n, n), Image.LANCZOS)


def ghep_thich_ung(fg: Image.Image, bg: Image.Image) -> Image.Image:
    """Ảnh 72 dp mà launcher hiện: ghép fg lên bg rồi cắt phần giữa 2/3."""
    S = fg.width
    hop = bg.convert("RGBA")
    hop.alpha_composite(fg)
    c = S * (1 - TI_HIEN) / 2
    return hop.crop((round(c), round(c), round(S - c), round(S - c)))


def bo_mat_na(im: Image.Image, n: int, kieu: str) -> Image.Image:
    im = im.convert("RGBA").resize((n, n), Image.LANCZOS)
    m = mat_na_squircle(n) if kieu == "ios" else mat_na_tron(n) if kieu == "tron" else mat_na_squircle(n, 3.2)
    im.putalpha(m)
    return im


def xem_thich_ung(fg, bg) -> Image.Image:
    S = fg.width
    pad = 24
    W = pad + 4 * (S + pad)
    out = Image.new("RGB", (W, S + 2 * pad + 40), "#8E959E")
    d = ImageDraw.Draw(out)
    f = ImageFont.truetype(PHONG_THUONG, 20)
    # 1) khung đầy đủ 108 dp + vòng hiện 72 dp + vòng an toàn 66 dp
    hop = bg.convert("RGBA")
    hop.alpha_composite(fg)
    o1 = hop.copy()
    dd = ImageDraw.Draw(o1)
    for r, mau in ((S * TI_HIEN / 2, (255, 255, 255, 255)), (S * R_AN_TOAN, (255, 60, 60, 255))):
        dd.ellipse((S / 2 - r, S / 2 - r, S / 2 + r, S / 2 + r), outline=mau, width=2)
    out.paste(o1.convert("RGB"), (pad, pad))
    d.text((pad, S + pad + 8), "108 dp · trắng 72 dp hiện · đỏ 66 dp an toàn", font=f, fill="#111")
    hien = ghep_thich_ung(fg, bg)
    for i, (kieu, ten) in enumerate((("tron", "tròn (Pixel)"), ("ios", "squircle"), ("vuong", "vuông bo"))):
        x = pad + (i + 1) * (S + pad)
        out.paste(bo_mat_na(hien, S, kieu), (x, pad), bo_mat_na(hien, S, kieu))
        d.text((x, S + pad + 8), ten, font=f, fill="#111")
    return out


NEN_SANG = "#DCE3EA"
NEN_TOI = "#16181D"
CHU_SANG = "#1C1F24"
CHU_TOI = "#EDEFF2"


def _nen_man_hinh(w, h, toi: bool) -> Image.Image:
    """Hình nền màn hình chính: dải màu dịu (giả hình nền điện thoại)."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    t = (xx / w * 0.4 + yy / h * 0.6)
    if toi:
        a, b = np.array([22, 24, 31]), np.array([46, 40, 64])
    else:
        a, b = np.array([226, 233, 240]), np.array([196, 210, 226])
    img = a[None, None, :] * (1 - t[..., None]) + b[None, None, :] * t[..., None]
    return Image.fromarray(img.astype(np.uint8), "RGB")


def _o_gia(n, mau, ky=None) -> Image.Image:
    """Biểu tượng giả (app khác trên màn hình chính) — khối màu phẳng có một hình học đơn giản, không thương hiệu thật."""
    im = Image.new("RGBA", (n, n), mau)
    d = ImageDraw.Draw(im)
    if ky == "tron":
        d.ellipse((n * 0.28, n * 0.28, n * 0.72, n * 0.72), fill=(255, 255, 255, 230))
    elif ky == "vuong":
        d.rounded_rectangle((n * 0.3, n * 0.3, n * 0.7, n * 0.7), radius=n * 0.08, fill=(255, 255, 255, 230))
    elif ky == "tam_giac":
        d.polygon([(n * 0.5, n * 0.26), (n * 0.76, n * 0.72), (n * 0.24, n * 0.72)], fill=(255, 255, 255, 230))
    im.putalpha(mat_na_squircle(n))
    return im


def to_so_sanh(ket_qua: dict) -> Image.Image:
    """Mỗi phương án một hàng: 1024 (hiển thị 50%) | màn sáng iOS: 180 · 96 · 48 | màn tối Android (adaptive, mặt nạ tròn): 180 · 96 · 48.
    Cuối tờ: màn hình chính giả 96 px có đủ ba phương án lẫn giữa app khác, sáng và tối."""
    ft = ImageFont.truetype(PHONG_DAM, 34)
    fn = ImageFont.truetype(PHONG_THUONG, 22)
    fl = ImageFont.truetype(PHONG_THUONG, 17)
    pad = 32
    W_big = 512
    W_pan = 520
    H_row = 512 + 70
    keys = list(ket_qua.keys())
    H_home = 520
    W = pad + W_big + pad + W_pan + pad + W_pan + pad
    H = 90 + len(keys) * (H_row + pad) + H_home + pad
    out = Image.new("RGB", (W, H), "#EEE9DD")
    d = ImageDraw.Draw(out)
    d.text((pad, 26), "Biểu tượng app — 3 phương án (story 008 AC1) · cỡ thật 180 / 96 / 48 px", font=ft, fill="#1C1814")
    for r, kk in enumerate(keys):
        kq = ket_qua[kk]
        y = 90 + r * (H_row + pad)
        d.text((pad, y), kq["tieu_de"], font=ft, fill="#1C1814")
        y += 50
        out.paste(kq["day_du"].resize((W_big, W_big), Image.LANCZOS), (pad, y))
        d.text((pad, y + W_big + 4), "1024 px (hiển thị 50%), chưa bo góc", font=fl, fill="#5B5650")
        for j, (toi, kieu) in enumerate(((False, "ios"), (True, "tron"))):
            x0 = pad + W_big + pad + j * (W_pan + pad)
            pan = _nen_man_hinh(W_pan, W_big, toi)
            dp = ImageDraw.Draw(pan)
            nguon = kq["day_du"] if kieu == "ios" else kq["hien"]
            xx = 24
            for n in (180, 96, 48):
                ic = bo_mat_na(nguon, n, kieu)
                yy = 150 - n // 2 + 40
                pan.paste(ic, (xx, yy), ic)
                lb = "Lạc Long Quân" if n >= 96 else "LLQ"
                dp.text((xx + n / 2, yy + n + 10), lb if n > 48 else "", font=fl, fill=CHU_TOI if toi else CHU_SANG, anchor="mt")
                dp.text((xx + n / 2, yy + n + (36 if n > 48 else 8)), f"{n} px", font=fl,
                        fill="#9AA0A8" if toi else "#59616B", anchor="mt")
                xx += n + 40
            # hàng 48 px lặp (như lưới icon nhỏ) để soi khi đứng cạnh nhau
            dp.text((24, W_big - 150), ("Android · adaptive, mặt nạ tròn" if toi else "iOS · squircle") + " · màn " +
                    ("tối" if toi else "sáng"), font=fn, fill=CHU_TOI if toi else CHU_SANG)
            xx = 24
            for q in range(6):
                if q % 2 == 0:
                    ic = bo_mat_na(nguon, 48, kieu)
                else:
                    ic = _o_gia(48, [(52, 120, 246), (240, 92, 60), (60, 180, 110)][q // 2], ["tron", "vuong", "tam_giac"][q // 2])
                pan.paste(ic, (xx, W_big - 100), ic)
                xx += 48 + 26
            out.paste(pan, (x0, y))
    # màn hình chính giả: lưới 4 cột, 96 px
    y0 = 90 + len(keys) * (H_row + pad)
    for j, toi in enumerate((False, True)):
        Wp = (W - 3 * pad) // 2
        pan = _nen_man_hinh(Wp, H_home, toi)
        dp = ImageDraw.Draw(pan)
        dp.text((24, 18), "Màn hình chính giả · 96 px · " + ("iOS sáng" if not toi else "Android tối"), font=fn,
                fill=CHU_TOI if toi else CHU_SANG)
        gia = [((52, 120, 246), "tron"), ((240, 92, 60), "vuong"), ((60, 180, 110), "tam_giac"), ((250, 196, 45), "tron"),
               ((130, 80, 220), "vuong"), ((30, 30, 34), "tam_giac"), ((255, 255, 255), None), ((230, 60, 120), "tron"), ((20, 150, 200), "vuong")]
        o = []
        for i, kk in enumerate(keys):
            o.append(("pa", kk))
        cac_o = [("gia", gia[0]), ("pa", keys[0]), ("gia", gia[1]), ("gia", gia[2]),
                 ("gia", gia[3]), ("gia", gia[4]), ("pa", keys[1] if len(keys) > 1 else keys[0]), ("gia", gia[5]),
                 ("gia", gia[6]), ("pa", keys[2] if len(keys) > 2 else keys[0]), ("gia", gia[7]), ("gia", gia[8])]
        n = 96
        gx = (Wp - 4 * n) // 5
        for i, (loai, v) in enumerate(cac_o):
            cx_ = gx + (i % 4) * (n + gx)
            cy_ = 70 + (i // 4) * (n + 52)
            if loai == "pa":
                kieu = "tron" if toi else "ios"
                ic = bo_mat_na(ket_qua[v]["hien"] if toi else ket_qua[v]["day_du"], n, kieu)
                lb = ket_qua[v]["tieu_de"].split("·")[0].strip() + " · LLQ"
            else:
                ic = _o_gia(n, v[0], v[1])
                if toi:
                    ic.putalpha(mat_na_tron(n))
                lb = "App"
            pan.paste(ic, (cx_, cy_), ic)
            dp.text((cx_ + n / 2, cy_ + n + 8), lb, font=fl, fill=CHU_TOI if toi else CHU_SANG, anchor="mt")
        out.paste(pan, (pad + j * (Wp + pad), y0))
    return out


def to_48_x4(ket_qua: dict) -> Image.Image:
    """48 px của mỗi phương án phóng ×4 bằng điểm gần nhất (thấy đúng từng điểm ảnh), cả iOS sáng và Android tối."""
    keys = list(ket_qua.keys())
    n = 48
    k = 4
    pad = 20
    W = pad + len(keys) * 2 * (n * k + pad)
    out = Image.new("RGB", (W, n * k + 2 * pad + 30), "#EEE9DD")
    d = ImageDraw.Draw(out)
    f = ImageFont.truetype(PHONG_THUONG, 18)
    x = pad
    for kk in keys:
        for toi, kieu in ((False, "ios"), (True, "tron")):
            nen = Image.new("RGBA", (n, n), (22, 24, 31, 255) if toi else (220, 227, 234, 255))
            ic = bo_mat_na(ket_qua[kk]["hien"] if toi else ket_qua[kk]["day_du"], n, kieu)
            nen.alpha_composite(ic)
            out.paste(nen.convert("RGB").resize((n * k, n * k), Image.NEAREST), (x, pad))
            d.text((x, pad + n * k + 6), f"{kk.upper()} 48 px {'Android tối' if toi else 'iOS sáng'}", font=f, fill="#1C1814")
            x += n * k + pad
    return out


# ================================================================ chạy

def sinh(chon=("a", "b", "c")) -> dict:
    ket_qua = {}
    for kk in chon:
        pa = PHUONG_AN[kk]
        thu_muc = os.path.join(DIR_RA, pa["ten"])
        os.makedirs(thu_muc, exist_ok=True)
        full = ve_day_du(pa, 1024)
        full.save(os.path.join(thu_muc, "icon_1024.png"), optimize=True)                    # RGB: không kênh alpha (App Store)
        play = full.resize((512, 512), Image.LANCZOS).convert("RGBA")                         # 32-bit, alpha 255
        play.save(os.path.join(thu_muc, "icon_512.png"), optimize=True)
        full.resize((192, 192), Image.LANCZOS).convert("RGBA").save(os.path.join(thu_muc, "icon_192.png"), optimize=True)
        fg, bg = ve_thich_ung(pa, 432)
        fg.save(os.path.join(thu_muc, "android_fg.png"), optimize=True)
        bg.save(os.path.join(thu_muc, "android_bg.png"), optimize=True)
        xem_thich_ung(fg, bg).save(os.path.join(thu_muc, "xem_thich_ung.png"), optimize=True)
        ket_qua[kk] = dict(tieu_de=pa["tieu_de"], day_du=full, hien=ghep_thich_ung(fg, bg))
        print("ok", thu_muc, flush=True)
    return ket_qua


def main(argv) -> int:
    chon = tuple(a for a in argv if a in PHUONG_AN) or ("a", "b", "c")
    kq = sinh(chon)
    if len(kq) == 3:
        p = os.path.join(DIR_RA, "so_sanh.png")
        to_so_sanh(kq).save(p, optimize=True)
        print(p)
        p = os.path.join(DIR_RA, "so_sanh_48_x4.png")
        to_48_x4(kq).save(p, optimize=True)
        print(p)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
