#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Quái chương 1 HD kiểu khắc gỗ (luồng D) → assets/quai/c1_*.png (docs/03 §2.1, 06 §3.3).

Theo mã mẫu `bao-cao/phong-cach/khac-go-muc/sinh/quai.py`. Luật chung cho mọi quái (HUONG §1, §4):
  - khối mực + đỏ son = PHE YÊU (người chơi là chàm + nghệ);
  - mỗi loài MỘT nét hình bóng chữ ký: râu tôm cong vút, càng cua to lệch, chuông sứa, mỏ kiếm dài + vây buồm, vỏ xoắn Đông Sơn;
  - mắt yêu = chấm son trong vòng giấy (thấy hướng nhìn); nét đục trắng theo khối (đốt, vảy, vân đá); gạch bóng dưới-phải.
Mỗi tờ: 1 hàng, khung đi 0–1 + ra đòn 2 (Ốc Con: 2 khung đi). Vẽ NHÌN PHẢI. Cỡ khung tự tính theo hình (mọi khung cùng cỡ),
tâm `tam_px` ở GIỮA khung theo chiều ngang (để lật ngang không xô tâm).

Hợp đồng lõi (B, assets/data/quai.json): khoá `khung`, `tam`, `neo_ban`, `neo_ban_ds` giữ toạ độ LOGIC cũ. Hình HD đặt sao cho mũi kìm/càng
nằm đúng `tam_px + 4 × (neo_ban − tam)` — đạn lõi sinh ra đúng chỗ vẽ. Không đổi số → không lệch bản ghi phát lại.
"""
from __future__ import annotations

import math

import numpy as np

import chung
import kg_khung as KK
from kg_hinh import Hinh, mat_son
from kg_khac import Bien, K, cung, la_long, muot, net_poly, tron, xoan
from kg_mau import MUC, NGHE, NGHE_NHAT, SON, SON_NHAT, TRANG, hex_rgb  # noqa: F401

VIEN = 0.85


# ---------------------------------------------------------------- Tôm Binh (vẽ nhìn PHẢI: đầu +x)

def tom_binh(tr, cx, cy, k=K, khung=0, seed=0):
    """khung 0/1 = đi (chân, râu lắc); 2 = ngắm: đầu cúi, càng giơ cao trên đỉnh đầu, kìm mở (03 §2, neo (6, −8) từ tâm (0, −12))."""
    T = Bien(cx, cy, k, lat=True)     # mã mẫu vẽ nhìn trái; lật → nhìn phải
    H = Hinh(T, VIEN, seed=seed)
    ngam = khung == 2
    lac = (0.0, 1.0, -0.6)[khung]
    cui = 0.8 if ngam else 0.0      # ngắm: đầu cúi nhẹ, càng giơ qua đỉnh đầu
    # râu dài cong vút ra sau — chữ ký hình bóng
    H.net([(-6.5, -19.5 + cui), (-6.0 + lac * 0.4, -27), (0 + lac, -31.5), (8 + lac, -29.5), (13.5, -22.5), (15, -15)], 0.7, 0.18, muot_n=5)
    H.net([(-6.0, -20.0 + cui), (-3.5, -26.0), (3.5 + lac * 0.6, -28.5), (10.0, -26.5), (12.8, -20.0)], 0.6, 0.15, muot_n=5)
    # chân bò (đi: so le)
    buoc = (0.0, 1.0, 0.3)[khung]
    for j, (a, b) in enumerate([((-0.5, -11), (-4.6, 0.2)), ((1.0, -8.5), (-1.6, 0.4)), ((2.2, -6.0), (1.6, 0.3))]):
        d = buoc * (1 if j % 2 == 0 else -1)
        b2 = (b[0] + d * 1.1, b[1] - abs(d) * 0.5)
        H.net([a, ((a[0] + b2[0]) / 2 - 1.2, (a[1] + b2[1]) / 2), b2], 0.7, 0.45, muot_n=3)
    # đuôi quạt: ba lá son xoè ra sau
    for q in ((9.0, -1.2), (8.0, 1.8), (4.8, 2.8)):
        bl = [(2.6, -2.0), ((2.6 + q[0]) / 2, (-2.0 + q[1]) / 2 - 0.3), q]
        H.phan(net_poly(bl, 0, wfn=lambda t: la_long(t, 2.8)), SON, vien=0.65)
        H.net(bl[:2] + [((bl[1][0] + q[0]) / 2, (bl[1][1] + q[1]) / 2)], 0.35, 0.15)
    # thân đốt (cong như dấu hỏi)
    song = [(2.2, -2.6), (4.8, -6.0), (5.2, -10.0), (3.6, -14.0), (0.6, -16.8 + cui * 0.5), (-3.0, -18.0 + cui)]
    than = net_poly(song, 3.4, 8.2, muot_n=6)
    H.phan(than, SON)
    S = muot(song, 6)
    for i in range(1, 6):
        j = int(i / 6 * (len(S) - 1))
        p = S[j]
        q = S[min(len(S) - 1, j + 1)]
        dx, dy = q[0] - p[0], q[1] - p[1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        w = (3.4 + (8.2 - 3.4) * j / (len(S) - 1)) / 2
        H.net([(p[0] + nx * w, p[1] + ny * w), (p[0] - nx * w, p[1] - ny * w)], 0.55)
        H.khac([(p[0] - nx * w * 0.75 + dx / L * 0.6, p[1] - ny * w * 0.75 + dy / L * 0.6),
                (p[0] - nx * w * 0.3 + dx / L * 1.2, p[1] - ny * w * 0.3 + dy / L * 1.2)], 0.55, 0.2, het=True)
    H.gach(than, khoang=1.0, day=0.4, tu=0.55, den=1.0)
    # đầu giáp + mũi kiếm răng cưa
    dau = tron(-3.4, -18.6 + cui, 4.6, 3.4, goc=-0.3 - cui * 0.15)
    H.phan(dau, SON)
    H.khac([(-5.6, -20.2 + cui), (-1.4, -21.0 + cui)], 0.6, 0.2, het=True)
    H.khoi([(-6.8, -19.6 + cui), (-13.2, -22.4 + cui * 2), (-11.4, -21.0 + cui * 1.6), (-11.8, -22.4 + cui * 1.8), (-9.8, -20.6 + cui * 1.4),
            (-10.0, -21.8 + cui * 1.5), (-7.6, -18.2 + cui)])
    mat_son(H, -4.8, -21.8 + cui, 1.5)
    if ngam:
        # càng giơ vòng qua đỉnh đầu, kìm mở chĩa tới trước; mũi kìm ở (−6, −22) cục bộ = (+6, −22) sau khi lật
        # → neo (6, −8) logic tính từ tâm (0, −14) — đúng neo_ban − tam của lõi
        sh, el, ha = (0.6, -15.0), (0.4, -21.2), (-3.6, -23.4)
        H.phan(net_poly([sh, el, ha], 2.1, 1.7, muot_n=3), SON, vien=0.7)
        H.phan(muot([(ha[0] + 1.0, ha[1] - 1.2), (-6.0, -26.4), (-9.0, -26.6), (-6.4, -24.6), (-4.6, -23.6)], 2, kin=True), SON, vien=0.65)  # má trên
        H.phan(muot([(ha[0] + 0.8, ha[1] + 1.2), (-6.4, -21.2), (-9.0, -21.0), (-6.6, -22.6), (-4.6, -23.0)], 2, kin=True), SON, vien=0.65)  # má dưới
        H.khac([(-1.0, -22.4), (0.0, -19.0)], 0.45, 0.2, het=True)
    else:
        ang = 0.2 + lac * 0.12
        sh, el = (-2.2, -13.2), (-6.6, -12.0)
        ha = (el[0] - 3.6 * math.cos(ang), el[1] - 3.6 * math.sin(ang) - 1.2)
        H.phan(net_poly([sh, el, ha], 2.0, 1.6, muot_n=3), SON, vien=0.7)
        ux, uy = -math.cos(ang - 0.35), -math.sin(ang - 0.35)
        H.phan([(ha[0] + uy * 1.6, ha[1] - ux * 1.6), (ha[0] + ux * 5.0 + uy * 0.6, ha[1] + uy * 5.0 - ux * 0.6),
                (ha[0] + ux * 3.0, ha[1] + uy * 3.0), (ha[0] + ux * 4.4 - uy * 1.6, ha[1] + uy * 4.4 + ux * 1.6),
                (ha[0] - uy * 1.6, ha[1] + ux * 1.6)], SON, vien=0.7)
    H.in_len(tr)


# ---------------------------------------------------------------- Cua Đá (đối xứng; càng trái to hơn)

def cua_da(tr, cx, cy, k=K, khung=0, seed=0):
    """khung 0/1 = bò ngang (chân so le, hai càng KHÉP thấp trước mai); 2 = giơ càng (mất giáp 1 s, bắn 2 viên ngang): hai càng
    dựng CAO hẳn lên trên và dang ra ngoài thân, kìm mở toang, mai ngửa lên hở yếm bụng sáng — đọc được "đánh lúc này" ở 33%.
    Cánh tay đi qua neo bắn (∓8 / +7, −15) cục bộ (hợp đồng lõi: neo_ban_ds), kìm ở trên neo."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed=seed)
    gio = khung == 2
    buoc = (0.0, 0.9, 0.0)[khung]
    ngua = -1.6 if gio else 0.0      # giơ càng: mai ngửa lên (lộ yếm)
    for s in (-1, 1):
        for i, (a, b, c) in enumerate([((6, -6), (11.5, -9.5), (13.5, -1)), ((7, -4.5), (12.5, -5), (14.2, 0.6)),
                                       ((6, -3.5), (10, -2), (10.6, 1.2))]):
            d = buoc * (1 if (i + (s > 0)) % 2 == 0 else -1)
            dang = 0.8 if gio else 0.0          # giơ càng: chân choãi ra chống
            H.net([(s * a[0], a[1] + ngua * 0.5), (s * (b[0] + dang), b[1] - abs(d) * 0.8), (s * (c[0] + d * 0.6 + dang * 1.4), c[1] - abs(d) * 0.4)], 1.25, 0.4)
            H.khac([(s * (b[0] + dang - 0.6), b[1] - 0.2), (s * (b[0] + dang + 0.6), b[1] + 0.8)], 0.3, het=True)
    # càng: đi = khép thấp trước mai; giơ = cánh tay vút lên qua neo bắn, kìm chĩa trời, mở toang
    for s, big in ((-1, 1.3), (1, 0.95)):
        if gio:
            nx_ = -8.0 if s < 0 else 7.0                     # neo bắn (lõi) — cánh tay đi qua đây
            bx, by = s * 11.6, -22.6
            arm = [(s * 6.0, -8.0 + ngua), (nx_, -15.0), (s * 10.4, -18.4), (bx, by + 1.6)]
        else:
            bx, by = s * 10.6, -10.2 - (0.5 if khung == 1 and s > 0 else 0.0)
            arm = [(s * 6.5, -7.8), (s * 9.4, -8.6), (s * 10.2, -9.2)]
        H.phan(net_poly(arm, 2.6, 2.6 if gio else 2.2, muot_n=3), SON, vien=0.75)
        r = 4.2 * big
        mo = 2.8 if gio else 0.4
        claw = [(bx - 2.6 * big, by + 1.4), (bx - 3.6 * big - mo * 0.25, by - 3.0 * big), (bx - 1.2 * big - mo * 0.7, by - r - 1.4),
                (bx + 0.2 * big * s, by - 2.4 + mo * 0.9), (bx + 2.6 * big + mo * 0.7, by - r - 0.6), (bx + 3.8 * big + mo * 0.25, by - 2.2 * big),
                (bx + 2.6 * big, by + 1.6)]
        H.phan(muot(claw, 3, kin=True), SON)
        H.gach(muot(claw, 3, kin=True), khoang=1.0, day=0.4, tu=0.55)
        H.khac([(bx - 1.8 * big, by - 0.5), (bx - 1.6 * big, by - 3.0 * big)], 0.5, 0.2, het=True)
        if gio:   # lòng kìm mở: hàng răng điệp
            for j in range(3):
                t = 0.3 + j * 0.2
                x = bx + 0.2 * big * s + (bx - 1.2 * big - mo * 0.7 - bx - 0.2 * big * s) * t
                y = by - 2.4 + mo * 0.9 + (by - r - 1.4 - by + 2.4 - mo * 0.9) * t
                H.sang_poly([(x - 0.35, y), (x + 0.5, y - 0.2), (x, y + 0.6)])
    # mai đá: khối mực, vân đục hoa văn trống đồng
    nhun = 0.4 if khung == 1 else ngua
    mai = muot([(-9.5, -6.0 + nhun), (-8.6, -10.8 + nhun), (-4.0, -13.4 + nhun), (0, -13.8 + nhun), (4.0, -13.4 + nhun), (8.6, -10.8 + nhun),
                (9.5, -6.0 + nhun), (7.0, -3.0 + nhun), (0, -2.2 + nhun), (-7.0, -3.0 + nhun)], 4, kin=True)
    H.khoi(mai)
    H.khac(cung(0, -5.2 + nhun, 5.6, math.radians(200), math.radians(340), 18), 0.55, het=True)
    for i in range(5):
        a = math.radians(205 + i * 32.5)
        x, y = math.cos(a) * 7.0, -5.0 + nhun + math.sin(a) * 6.2
        H.khac(tron(x, y, 1.15, n=10) + [tron(x, y, 1.15, n=10)[0]], 0.45, het=True)
    if gio:   # mai ngửa: lộ YẾM BỤNG sáng (nghệ nhạt, đốt yếm khắc mực) dưới mép mai — chỗ hở giáp
        yem = muot([(-7.6, -4.4), (-3.0, -3.6), (0, -3.4), (3.0, -3.6), (7.6, -4.4), (5.0, -0.6), (0, 1.6), (-5.0, -0.6)], 3, kin=True)
        H.phan(yem, NGHE_NHAT, vien=0.8)
        for x in (-3.4, 0.0, 3.4):
            H.net([(x, -3.4), (x * 0.6, 0.6)], 0.42)
        H.net([(-6.0, -1.8), (6.0, -1.8)], 0.42)
    else:
        H.khac([(-6.5, -4.4), (6.5, -4.4)], 0.5, het=True)
        for i in range(7):
            x = -5.4 + i * 1.8
            H.khac_poly([(x - 0.6, -4.0), (x + 0.6, -4.0), (x, -2.9)], het=True)
    for s in (-1, 1):
        H.net([(s * 2.6, -13.2 + nhun), (s * 3.2, -16.4 + nhun)], 0.8)
        mat_son(H, s * 3.4, -17.2 + nhun, 1.5)
    H.in_len(tr)


# ---------------------------------------------------------------- Sứa Lửa (bay)

def sua_lua(tr, cx, cy, k=K, khung=0, seed=0):
    """khung 0/1 = lượn (xúc tu lượn sóng); 2 = sắp nổ: lõi chuyển trắng điệp + vành gai son báo trước (KHÔNG quầng sáng)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.85, seed=seed)
    no = khung == 2
    t = (0.0, 1.6, 0.8)[khung]
    for i, x in enumerate([-5.0, -2.4, 0.2, 2.8, 5.2]):
        pts = [(x, -10.5 + abs(x) * 0.1)]
        for j in range(1, 7):
            pts.append((x + math.sin(j * 1.1 + i * 1.7 + t) * 1.3 + x * 0.06 * j * (1.4 if no else 1.0), -10.5 + j * (1.7 if no else 2.0)))
        H.net(pts, 1.0, 0.25, muot_n=4)
    if no:   # vành gai son quanh chuông (nguy hiểm sắp nổ 8 tia)
        for j in range(8):
            a = -math.pi / 2 + (j - 3.5) / 8 * math.pi * 1.25
            b0 = (math.cos(a) * 7.6, -15.2 + math.sin(a) * 6.6)
            H.phan([(b0[0] - math.sin(a) * 1.1, b0[1] + math.cos(a) * 1.1), (math.cos(a) * 11.0, -15.2 + math.sin(a) * 9.6),
                    (b0[0] + math.sin(a) * 1.1, b0[1] - math.cos(a) * 1.1)], SON, vien=0.5)
    phong = 1.08 if no else 1.0
    chuong = [(x * phong, -15.5 + (y + 15.5) * phong) for x, y in
              [(-7.6, -11.0), (-7.2, -15.8), (-4.4, -20.2), (0, -21.4), (4.4, -20.2), (7.2, -15.8), (7.6, -11.0),
               (5.0, -10.0), (2.5, -11.0), (0, -10.0), (-2.5, -11.0), (-5.0, -10.0)]]
    H.phan(muot(chuong, 4, kin=True), NGHE)
    H.gach(muot(chuong, 4, kin=True), khoang=1.0, day=0.38, tu=0.7)
    loi = muot([(-3.0, -13.0), (-2.6, -16.4), (-0.6, -19.2), (0.2, -17.0), (1.4, -19.6), (2.8, -16.0), (3.0, -13.0), (0, -12.0)], 3, kin=True)
    H.phan(loi, TRANG if no else SON, vien=0.55)
    H.sang_poly(muot([(-1.2, -13.2), (-0.8, -15.6), (0.3, -14.6), (1.0, -16.2), (1.4, -13.4), (0, -12.8)], 2, kin=True),
                mau=SON if no else NGHE_NHAT)
    for a in (-0.95, -0.55, 0.55, 0.95):
        H.net([(math.sin(a) * 3.0, -20.4 + abs(a) * 1.2), (math.sin(a) * 7.0, -11.6)], 0.7, 0.35)
    H.khac(cung(0, -11.8, 8.4, math.radians(205), math.radians(240), 8), 0.6, 0.2, het=True)
    # mắt yêu nhỏ trên chuông
    mat_son(H, -2.6, -18.0, 1.0)
    mat_son(H, 2.6, -18.0, 1.0)
    H.in_len(tr)


# ---------------------------------------------------------------- Cá Kiếm (vẽ nhìn PHẢI)

def ca_kiem(tr, cx, cy, k=K, khung=0, seed=0):
    """khung 0/1 = bơi (đuôi quẫy, buồm phập); 2 = húc: thân rạp, buồm cụp, vệt tốc độ mực sau đuôi (dùng suốt báo trước + húc)."""
    T = Bien(cx, cy, k, lat=True)
    H = Hinh(T, 0.85, seed=seed)
    huc = khung == 2
    q = (0.0, 1.0, 0.0)[khung]
    cup = 0.55 if huc else 1.0
    buom = [(-6, -9.5), (-4, -9.5 - 9.0 * cup), (1, -9.5 - 11.0 * cup), (6, -9.5 - 7.5 * cup), (9, -10.5)]
    H.phan(muot(buom, 4, kin=True), SON)
    for x in (-3.5, -0.5, 2.5, 5.5):
        H.net([(x, -10.0), (x * 0.8 - 0.6, -10.0 - (8.0 - abs(x - 1) * 0.35) * cup)], 0.5, 0.2)
    H.khoi([(13.5, -6.0), (19.5, -12.5 + q * 1.6), (17.6, -6.0 + q * 0.4), (19.8, 0.5 + q * 1.6)])
    than = muot([(-10.0, -6.0), (-6.0, -10.5), (2.0, -11.0), (9.0, -8.6), (14.0, -6.2 + q * 0.3), (9.0, -3.4), (2.0, -1.8), (-6.0, -2.2)], 5, kin=True)
    H.phan(than, None)
    lung = muot([(-10.0, -6.2), (-6.0, -10.5), (2.0, -11.0), (9.0, -8.6), (14.0, -6.2), (8.0, -6.0), (2.0, -5.0), (-5.0, -5.4)], 5, kin=True)
    H.khoi(lung)
    for i in range(6):
        x = -4.5 + i * 2.8
        H.khac(cung(x, -6.8, 1.6, math.radians(200), math.radians(340), 8), 0.42, het=True)
    H.gach(than, khoang=1.0, day=0.38, tu=0.6)
    H.khoi([(-9.6, -7.2), (-25.0, -6.4), (-9.6, -5.0)])
    H.khac([(-11.0, -6.4), (-21.0, -6.3)], 0.3, 0.12)
    mat_son(H, -7.0, -6.8, 1.45)
    H.phan([(-3.0, -4.0), (1.0, -3.6), (-1.4, 0.4 - q * 0.8)], SON, vien=0.6)
    if huc:
        for j, y in enumerate((-12, -6, -1)):
            H.net([(17 + j * 1.0, y), (24.5 + j * 0.5, y)], 0.75, 0.15)
    H.in_len(tr)


# ---------------------------------------------------------------- Ốc Mượn Hồn / Ốc Con (vẽ nhìn PHẢI)

def oc_muon_hon(tr, cx, cy, k=K, khung=0, seed=0):
    """khung 0/1 = bò (chân bước, cuống mắt lắc); 2 = vươn càng (chạm người chơi / lúc vỡ vỏ)."""
    T = Bien(cx, cy, k, lat=True)
    H = Hinh(T, 0.9, seed=seed)
    vuon = khung == 2
    b = (0.0, 1.0, 0.0)[khung]
    for j, (a, e) in enumerate([((-4, -4), (-8.6, 0.2)), ((-3, -3), (-6.0, 0.6)), ((-1.4, -2.4), (-3.0, 0.6))]):
        d = b * (1 if j % 2 == 0 else -1)
        e2 = (e[0] + d, e[1] - abs(d) * 0.6)
        H.net([a, ((a[0] + e2[0]) / 2, a[1] - 1.5), e2], 1.0, 0.4, muot_n=3)
    dx = -2.6 if vuon else 0.0
    cang = [(-5.0, -6.8), (-9.6 + dx, -8.6 - (1.4 if vuon else 0)), (-11.4 + dx, -6.8 - (1.6 if vuon else 0)), (-10.0 + dx, -5.0),
            (-11.6 + dx, -3.6 + (0.6 if vuon else 0)), (-8.6 + dx, -3.2), (-4.6, -3.8)]
    H.phan(muot(cang, 3, kin=True), SON)
    H.khac([(-6.0, -5.6), (-9.0 + dx, -6.6)], 0.45, 0.2, het=True)
    lac = (0.0, 0.5, -0.4)[khung]
    H.net([(-5.0, -8.0), (-6.4 + lac, -12.2)], 0.7)
    H.net([(-3.6, -8.4), (-3.8 + lac, -12.8)], 0.7)
    mat_son(H, -6.6 + lac, -12.9, 1.25)
    mat_son(H, -3.8 + lac, -13.6, 1.25)
    vo = muot([(-4.8, -2.0), (-5.6, -8.4), (-2.0, -15.2), (4.0, -17.6), (8.6, -13.0), (9.2, -5.6), (6.0, -1.0), (0, -0.4)], 4, kin=True)
    H.phan(vo, NGHE_NHAT)
    H.net(xoan(2.2, -8.6, 7.0, 2.3, 70, goc=0.4), 1.15)
    H.gach(vo, khoang=1.0, day=0.42, tu=0.58)
    for i in range(5):
        a = 0.6 + i * 0.55
        H.khoi(tron(2.2 + math.cos(a) * 7.6, -8.6 + math.sin(a) * 7.6, 0.75, n=8))
    H.in_len(tr)


def oc_con(tr, cx, cy, k=K, khung=0, seed=0):
    """Ốc Con (quái phụ ~11 logic): vỏ nghệ nhạt viền mực DÀY + xoắn mực đậm + mảng son trên đỉnh vỏ và vành miệng vỏ mực —
    tách khỏi cát ở 33% (vỏ nghệ nhạt trùng màu cát, review GĐMT lỗi nhỏ 4)."""
    T = Bien(cx, cy, k, lat=True)
    H = Hinh(T, 0.8, seed=seed)
    b = (0.0, 0.8)[khung]
    for j, (a, e) in enumerate([((-2, -2), (-4.6, 0.3)), ((-1, -1.6), (-2.6, 0.4))]):
        d = b * (1 if j == 0 else -1)
        H.net([a, (e[0] + d, e[1] - abs(d) * 0.5)], 0.9, 0.4)
    H.phan(tron(-3.2, -3.2, 1.8, 1.2), SON, vien=0.7)
    H.net([(-2.6, -4.2), (-3.4 + b * 0.4, -6.6)], 0.6)
    mat_son(H, -3.5 + b * 0.4, -7.0, 0.95)
    vo = tron(1.0, -4.0, 4.2, 3.8)
    H.phan(vo, NGHE_NHAT, vien=1.2)
    # đỉnh vỏ son (mảng nguy hiểm của phe yêu) + miệng vỏ mực đậm phía dưới
    H.phan(muot([(-0.6, -7.2), (1.6, -7.9), (4.0, -6.9), (4.6, -5.2), (2.4, -5.6), (0.2, -6.0)], 2, kin=True), SON, vien=0.0)
    H.khoi(muot([(-2.6, -2.2), (0.0, -0.9), (3.4, -0.6), (4.8, -2.2), (3.0, -1.7), (0.2, -2.0)], 2, kin=True))
    H.net(xoan(1.0, -4.2, 3.6, 2.0, 40), 1.0)
    H.gach(vo, khoang=1.0, day=0.42, tu=0.6)
    H.in_len(tr)


# ---------------------------------------------------------------- tờ

# (id, hàm, số khung, tâm cục bộ (logic, so với gốc chân), neo logic cũ từ khung_hinh.json M1, màu hạt, ghi chú)
QUAI = [
    ("tom_binh", tom_binh, 3, (0.0, -14.0), dict(tam=[8, 9], khung=[16, 16], neo_ban=[14, 1]), ("son", "muc"),
     "khung 2 = ngắm: đầu cúi, càng giơ cao trên đỉnh đầu, kìm mở"),
    ("cua_da", cua_da, 3, (0.0, -8.0), dict(tam=[10, 9], khung=[20, 16], neo_ban_ds=[[2, 2], [17, 2]]), ("muc", "son"),
     "khung 2 = giơ càng (mất giáp): hai càng dựng cao + dang ra, kìm mở, mai ngửa hở yếm sáng; neo_ban_ds = cổ tay hai càng (không lật theo hướng)"),
    ("sua_lua", sua_lua, 3, (0.0, -14.0), dict(tam=[8, 8], khung=[16, 16], neo_ban=[8, 6]), ("nghe", "son"),
     "bay; khung 2 = sắp nổ: lõi trắng + vành gai son (báo trước 0,6 s)"),
    ("ca_kiem", ca_kiem, 3, (-2.0, -6.0), dict(tam=[12, 6], khung=[24, 12]), ("muc", "son"),
     "khung 2 = húc (dùng suốt báo trước + húc)"),
    ("oc_muon_hon", oc_muon_hon, 3, (-1.2, -8.0), dict(tam=[8, 9], khung=[16, 16]), ("nghe_nhat", "son"),
     "khung 2 = vươn càng; chết: vỡ vỏ (hạt nghệ nhạt) + 2 Ốc Con"),
    ("oc_con", oc_con, 2, (-0.5, -4.0), dict(tam=[5, 6], khung=[10, 10]), ("nghe_nhat", "son"), "quái phụ, lao thẳng"),
]
MAU_HEX = {"son": SON, "muc": MUC, "nghe": NGHE, "nghe_nhat": NGHE_NHAT, "trang": TRANG, "giay_toi": "#D9C9A3", "cham_sang": "#5F98A8", "lua_cao": "#D8642E"}
PAD = 10   # px lề quanh hình (cho viền Tinh Anh của shader và không chạm mép)
# Chơi thử lượt 2 (19/10): "quái ~1,5 ô, mockup ~2,5 ô; ở 33% Tôm Binh chỉ còn chấm đỏ" → hình to Q_TI lần, hitbox lõi GIỮ nguyên
# (tam/khung logic không đổi; tâm hình = tâm hitbox). neo_ban_px vẫn = điểm lõi sinh đạn (tam_px + 4 × (neo_ban − tam)): mũi kìm vẽ
# xa hơn Q_TI lần nên đạn hiện ra trong lòng kìm.
Q_TI = 1.6   # lượt 3 (19/10): "người chơi và quái nhỏ hơn mockup ~15–30% ở 33%" → 1,4 → 1,6 (hitbox giữ)
KQ = K * Q_TI


def _sinh_mot(ten, fn, n, tam_cuc_bo, logic, mau_hat, ghi, chuong=1, hoat_canh=None, fps=None, them=None, hop_co_dinh=None):
    """Một tờ quái. Chương 2+ (kg_quai_c2) dùng chung: `chuong` → tên quai/c<chuong>_<ten>.png, `hoat_canh`/`fps` thay mặc định
    (đi 0–1 + ra đòn 2), `them` = khoá thêm vào mục json, `hop_co_dinh` = (W, H, tam_px, chan) của tờ khác để hai tờ cùng cỡ
    (bản thật / bóng giả đổi tờ không xô hình). Trả tờ; với chương 2+ trả (tờ, (W, H, tam_px, chan))."""
    # 1) vẽ thử lên tấm lớn để đo hộp bao chung mọi khung (gốc chân ở (300, 300))
    big = 840
    ox0, oy0 = 420, 420
    cxp, cyp = ox0 + tam_cuc_bo[0] * KQ, oy0 + tam_cuc_bo[1] * KQ
    hop = [big, big, 0, 0]
    for f in range(n):
        a = KK.khung(big, big, lambda tr, f=f: fn(tr, ox0, oy0, k=KQ, khung=f, seed=f), seed=31)
        x0, y0, x1, y1 = KK.bao(a, 4)
        hop = [min(hop[0], x0), min(hop[1], y0), max(hop[2], x1), max(hop[3], y1)]
    nua_w = max(cxp - hop[0], hop[2] - cxp) + PAD
    W = int(math.ceil(2 * nua_w / 8.0) * 8)
    Hh = int(math.ceil((hop[3] - hop[1] + 2 * PAD) / 8.0) * 8)
    tam_px = [W // 2, int(round(cyp - hop[1] + PAD))]
    if hop_co_dinh is not None:
        W, Hh, tam_px = hop_co_dinh[0], hop_co_dinh[1], list(hop_co_dinh[2])
    goc_x, goc_y = tam_px[0] - tam_cuc_bo[0] * KQ, tam_px[1] - tam_cuc_bo[1] * KQ
    ks = []
    for f in range(n):
        a = KK.khung(W, Hh, lambda tr, f=f: fn(tr, goc_x, goc_y, k=KQ, khung=f, seed=f), seed=31)
        assert not KK.cham_mep(a), f"{ten} khung {f} chạm mép"
        ks.append(a)
    to = KK.to(ks, n)
    rel = f"quai/c{chuong}_{ten}.png"
    chung.luu(to, rel)
    info = dict(logic)
    info.update(khung_px=[W, Hh], ti_le=KK.TI_LE, cot=n, hang=1, huong_ve="phai", tam_px=tam_px,
                chan_px=[int(round(goc_x)), int(round(goc_y))],
                hoat_canh=hoat_canh or ({"di": [0, 1], "ra_don": [2]} if n == 3 else {"di": [0, 1]}),
                fps_goi_y=fps or {"di": 4 if ten != "oc_con" else 6},
                mau_hat=list(mau_hat), mau_hat_hex=[MAU_HEX[m] for m in mau_hat], ti_hinh=Q_TI)
    lt = logic["tam"]
    if "neo_ban" in logic:
        nb = logic["neo_ban"]
        info["neo_ban_px"] = [tam_px[0] + int((nb[0] - lt[0]) * K), tam_px[1] + int((nb[1] - lt[1]) * K)]
    if "neo_ban_ds" in logic:
        info["neo_ban_ds_px"] = [[tam_px[0] + int((p[0] - lt[0]) * K), tam_px[1] + int((p[1] - lt[1]) * K)] for p in logic["neo_ban_ds"]]
    if ten == "sua_lua":
        info["bay"] = True
    if ten == "oc_muon_hon":
        info["chet_tach"] = {"quai_con": "oc_con", "so": 2}
    info["ghi_chu"] = (ghi + ". HD (06 §0): tờ dùng khung_px / tam_px / *_px (px texture), Sprite2D.scale = ti_le, offset = −tam_px; "
                       "khoá khung/tam/neo_ban không hậu tố là toạ độ LOGIC cũ cho lõi (assets/data/quai.json của B chép, test_ai_quai kiểm) — "
                       "neo_ban_px = tam_px + 4 × (neo_ban − tam). chan_px = điểm chạm đất (đặt bóng fx/bong.png).")
    if them:
        info.update(them)
    chung.dang_ky(rel, **info)
    if chuong != 1:
        return to, (W, Hh, tam_px)
    return to


def sinh() -> list:
    return [(f"quai/c1_{q[0]}.png", _sinh_mot(*q), 1) for q in QUAI]


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
