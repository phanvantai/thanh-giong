#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Quái chương 4 — Phong Châu, bến nước (1.1 "Bọc trăm trứng", docs/10 §6) HD kiểu khắc gỗ → assets/quai/<id>.png + mục khung_hinh.json.

Bản thật (thay bản tạm nhuộm lại tờ chương 1/3). Cùng luật và cùng hợp đồng tờ với chương 1–3 (`kg_quai._sinh_mot`): vẽ NHÌN PHẢI
(+x = phía trước), gốc (0, 0) = chân, đơn vị = 1 px logic × Q_TI (1,6), khối mực + son = phe yêu, mắt son trong vòng giấy, nét đục
trắng theo khối, gạch bóng dưới-phải. Chỉ giấy, mực, son, nghệ nhạt, giấy ố (06 §0.1) — không nhũ, không quầng.

**GIỮ NGUYÊN bố cục tờ của bản tạm** (view và lõi chạy không đổi): số khung, thứ tự khung, `khung_px`, `tam_px` (→ `chan_px` cùng chỗ vì
tâm cục bộ giữ như tờ nguồn cũ), hoạt cảnh, fps, `neo_ban` / `neo_ban_ds` logic. View (`WorldView._info_for`) tìm `quai/<id>.png` (không
tiền tố chương). Mỗi loài MỘT nét hình bóng chữ ký, đọc được ở 270 × 480 logic:
  ran_suoi       rắn suối khoang: thân dài uốn chữ S, khoang giấy cắt ngang thân mực, bụng son, đầu tam giác, lưỡi chẻ son.
                 0/1 = trườn (sóng thân lệch pha); 2 = lao/húc: thân duỗi gần thẳng, há miệng nanh giấy, vệt tốc độ mực sau đuôi.
  dia_trau       đỉa trâu: thân mực mập uốn vòm như sâu đo, đốt vòng đục, hai sọc chấm son dọc sườn, giác bám đuôi + miệng giác son;
                 eo khắc giữa thân (chỗ đứt đôi khi chết → 2 Đỉa Con). 0 = co vòm, 1 = duỗi, 2 = vươn: nửa trước dựng lên, miệng giác mở.
  dia_con        đỉa con: con đỉa nhỏ cong dấu phẩy, viền mực DÀY, sọc son, mắt son (quái phụ, lao thẳng).
  cua_suoi       cua suối nhìn trước: mai SON vuông bo (khác Cua Đá mai mực) rãnh chữ H, răng mép mai, chân lông mực, hai càng MỰC đều
                 mũi giấy. 0/1 = bò ngang; 2 = giơ càng: hai càng dựng cao dang ra, kìm mở — cánh tay qua neo_ban_ds (đạn ra ở cổ tay).
  ca_tre_gai     cá trê gai: thân mực dẹt đầu bẹt, bụng giấy ố, vây lưng + vây hậu môn dài liền (chữ ký cá trê), BỐN đôi râu dài.
                 0/1 = bơi (râu, đuôi lắc); 2 = xù gai: 8 gai son dựng tỏa quanh thân (báo trước 0,6 s của 8 gai tỏa tròn), mang phồng.
  chuon_chuon_ot chuồn chuồn ớt: bụng dài đốt son khoang mực, mắt kép to, hai đôi cánh giấy gân mực. 0/1 = đập cánh (8 fps);
                 2 = nháy + lao: thân chúc tới, cánh xếp ra sau.

Chạy: python3 tools/sinh_hinh/kg_quai_c4.py  (rồi kg_import.py và GODOT --headless --path . --import)
"""
from __future__ import annotations

import math
import os
import sys

import chung
import kg_khung as KK
import kg_quai as KQU
from kg_hinh import Hinh, mat_son
from kg_khac import Bien, K, cung, muot, net_poly, tron
from kg_mau import GIAY_TOI, MUC, NGHE_NHAT, SON, TRANG

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # tools/kiem_mau.py (KK.giu_cach_dan)

VIEN = 0.85


# ---------------------------------------------------------------- tiện ích ống thân

def _mau_ong(S, wfn):
    """Điểm mẫu dọc đường S: [(p, pháp tuyến đơn vị (y xuống = 'dưới' khi S chạy sang phải), nửa rộng, t)]."""
    n = len(S)
    out = []
    for i in range(n):
        a, b = S[max(0, i - 1)], S[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy) or 1e-6
        t = i / (n - 1)
        out.append((S[i], (-dy / L, dx / L), wfn(t) * 0.5, t, (dx / L, dy / L)))
    return out


def _dai(M, lo, hi):
    """Đa giác dải giữa hai mức pháp tuyến lo..hi (đơn vị nửa rộng; −1 = mép trên, +1 = mép dưới) dọc mẫu M."""
    A = [(p[0] + n[0] * w * lo, p[1] + n[1] * w * lo) for p, n, w, _, _ in M]
    B = [(p[0] + n[0] * w * hi, p[1] + n[1] * w * hi) for p, n, w, _, _ in M]
    return A + B[::-1]


# ---------------------------------------------------------------- Rắn Suối (huc)

def ran_suoi(tr, cx, cy, k=K, khung=0, seed=0):
    """Rắn suối khoang (nhìn phải). 0/1 = trườn (sóng lệch pha); 2 = húc: thân duỗi, há miệng, vệt tốc độ sau đuôi."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    huc = khung == 2
    pha = (0.0, math.pi, 0.0)[khung]
    bd = 0.9 if huc else 3.4
    x_co = 13.0
    xs = [-28.0 + (x_co + 28.0) * i / 15 for i in range(16)]
    song = [(x, -6.0 + bd * math.sin((x - x_co) / 9.5 * math.pi + pha) * min(1.0, (x_co + 2.0 - x) / 12.0)) for x in xs]
    S = muot(song, 4)

    def rong(t):
        return 0.7 + 4.6 * math.sin(math.pi * min(1.0, t * 0.62 + 0.04)) ** 0.8 if t < 0.82 else 4.6 - (t - 0.82) * 4.0
    M = _mau_ong(S, rong)
    than = _dai(M, -1.0, 1.0)
    if huc:   # vệt tốc độ mực sau đuôi (như Cá Kiếm húc)
        for j, y in enumerate((-12.6, -1.0)):
            H.net([(-28.6 + j * 1.5, y), (-18.0 + j * 1.0, y)], 0.15, 0.75)
    H.phan(than, SON)                              # bụng son
    H.khoi(_dai(M, -1.0, 0.42))                     # lưng mực
    # khoang giấy cắt ngang (chữ ký rắn khoang) — đục hết, lộ giấy
    for i in range(3, len(M) - 4, 5):
        p, n, w, t, d = M[i]
        H.khac([(p[0] - n[0] * w * 1.05, p[1] - n[1] * w * 1.05), (p[0] + n[0] * w * 1.05, p[1] + n[1] * w * 1.05)], 1.35, 1.0, het=True)
        H.khac([(p[0] - n[0] * w * 0.7 + d[0] * 1.8, p[1] - n[1] * w * 0.7 + d[1] * 1.8),
                (p[0] - n[0] * w * 0.2 + d[0] * 1.9, p[1] - n[1] * w * 0.2 + d[1] * 1.9)], 0.4, 0.2, het=True)
    H.gach(than, khoang=1.0, day=0.4, tu=0.55)
    # đầu tam giác (cổ hẹp → má bành) — cao hơn thân một chút
    yc = S[-1][1]
    h = 1.6 if huc else 0.0          # há miệng
    tren = muot([(12.2, yc - 3.4), (15.4, yc - 5.2), (19.6, yc - 4.8), (22.6, yc - 2.6 - h * 0.5), (23.4, yc - 0.9 - h * 0.6),
                 (19.0, yc - 0.4 - h * 0.4), (14.0, yc + 0.6), (12.0, yc + 1.4)], 3, kin=True)
    duoi = muot([(12.6, yc + 0.6), (16.0, yc + 0.4 + h * 0.2), (21.6, yc + 0.2 + h * 0.9), (21.0, yc + 2.0 + h * 1.0),
                 (16.0, yc + 3.0 + h * 0.4), (12.4, yc + 3.4)], 3, kin=True)
    if huc:   # lòng miệng son + nanh giấy
        H.phan([(15.0, yc - 0.2), (22.8, yc - 1.0 - h * 0.6), (21.4, yc + 0.6 + h * 0.9), (15.0, yc + 1.0)], SON, vien=0.4)
    H.phan(duoi, SON, vien=0.75)
    H.khoi(tren)
    H.khac([(13.6, yc - 3.0), (18.6, yc - 4.0)], 0.45, 0.2, het=True)       # vảy đầu
    H.khac([(14.6, yc - 1.4), (19.6, yc - 2.2)], 0.4, 0.15, het=True)
    if huc:
        for x, y in ((21.2, yc - 1.0 - h * 0.5), (18.6, yc - 0.6 - h * 0.3)):
            H.phan([(x - 0.5, y), (x + 0.5, y - 0.1), (x - 0.1, y + 1.7)], TRANG, vien=0.25)
    else:   # lưỡi chẻ son thè ra
        H.net([(23.0, yc - 0.8), (24.4, yc - 0.6)], 0.5, 0.4)
        H.net([(24.2, yc - 0.6), (25.3, yc - 1.6)], 0.4, 0.15)
        H.net([(24.2, yc - 0.6), (25.4, yc + 0.2)], 0.4, 0.15)
    mat_son(H, 18.6, yc - 3.0, 1.35)
    H.in_len(tr)


# ---------------------------------------------------------------- Đỉa Trâu (tach) / Đỉa Con

def _dia(H, song, rong_max, rong_dau, rong_duoi, eo=False, mieng_mo=0.0, nho=False):
    """Thân đỉa dọc `song` (đuôi → đầu): giác đuôi, thân mực đốt vòng, sọc chấm son, miệng giác son ở đầu."""
    S = muot(song, 5)

    def rong(t):
        return rong_duoi + (rong_max - rong_duoi) * math.sin(math.pi * min(1.0, t / 0.55)) ** 0.7 if t < 0.55 else \
            rong_dau + (rong_max - rong_dau) * (1.0 - (t - 0.55) / 0.45) ** 0.8
    M = _mau_ong(S, rong)
    than = _dai(M, -1.0, 1.0)
    # giác đuôi: đĩa mực bám đất
    p0 = S[0]
    H.khoi(tron(p0[0] - 0.4, p0[1] + 0.2, rong_duoi * 0.75, rong_duoi * 0.42, n=14))
    H.phan(than, SON if nho else GIAY_TOI)                  # bụng: giấy ố (đỉa trâu) / son (đỉa con)
    H.khoi(_dai(M, -1.0, 0.5 if nho else 0.62))
    giua = len(M) // 2
    if not nho:   # sọc son liền dọc sườn (đỉa trâu có sọc vàng cam ngoài đời → son), đứt ở eo
        for i0, i1 in ((2, giua - 1), (giua + 2, len(M) - 3)):
            H.phan(_dai(M[i0:i1], -0.22, 0.02), SON, vien=0.0)
    # nếp vòng: vết dao ngắn trên lưng (mịn như da đỉa, không thành đốt sâu)
    for i in range(3, len(M) - 3, 3 if nho else 4):
        p, n, w, t, d = M[i]
        H.khac([(p[0] - n[0] * w * 0.92, p[1] - n[1] * w * 0.92), (p[0] - n[0] * w * 0.42, p[1] - n[1] * w * 0.42)], 0.32, 0.15, het=True)
    if eo:        # eo khắc: chỗ đứt đôi khi chết
        p, n, w, t, d = M[giua]
        H.khac([(p[0] - n[0] * w * 1.1, p[1] - n[1] * w * 1.1), (p[0] + n[0] * w * 1.1, p[1] + n[1] * w * 1.1)], 0.8, 0.5, het=True)
    H.gach(than, khoang=1.0, day=0.4, tu=0.55)
    # đầu: miệng giác son (mở khi vươn)
    pe, ne, we, _, de = M[-1]
    mx, my = pe[0] + de[0] * 0.6, pe[1] + de[1] * 0.6
    r = we * (1.2 + mieng_mo * 0.5)
    H.phan(tron(mx, my, r * 0.55, r, n=14, goc=math.atan2(de[1], de[0])), SON, vien=0.6 if not nho else 0.75)
    if mieng_mo > 0:
        H.khoi(tron(mx + de[0] * 0.3, my + de[1] * 0.3, r * 0.25, r * 0.6, n=12, goc=math.atan2(de[1], de[0])))
        for j in range(5):
            a = math.atan2(de[1], de[0]) + math.pi / 2 + (j - 2) * 0.55
            q = (mx + math.cos(a) * r * 0.5, my + math.sin(a) * r * 0.5)
            H.sang_poly([(q[0] - 0.25, q[1]), (q[0] + 0.25, q[1]), (mx + math.cos(a) * r * 0.25, my + math.sin(a) * r * 0.25)])
    # mắt yêu (chấm son vòng giấy) trên lưng sau miệng
    pi_, ni_, wi_, _, _ = M[-4]
    mat_son(H, pi_[0] - ni_[0] * wi_ * 0.35, pi_[1] - ni_[1] * wi_ * 0.35, 0.95 if nho else 1.2)
    return than


def dia_trau(tr, cx, cy, k=K, khung=0, seed=0):
    """0 = co vòm (sâu đo); 1 = duỗi dài; 2 = vươn: nửa trước dựng cao, miệng giác mở (chạm người chơi / lúc đứt đôi)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed=seed)
    if khung == 0:
        song = [(-12.5, -2.2), (-9.5, -6.5), (-4.5, -11.0), (1.0, -11.6), (6.0, -8.6), (9.6, -4.4), (12.4, -3.0)]
    elif khung == 1:
        song = [(-13.4, -2.4), (-9.4, -4.6), (-3.8, -6.8), (1.8, -7.2), (6.8, -5.6), (10.4, -4.0), (12.8, -3.6)]
    else:
        song = [(-13.0, -2.2), (-9.0, -4.0), (-3.8, -5.6), (1.4, -7.4), (5.0, -10.0), (7.6, -12.4), (9.4, -13.4)]
    _dia(H, song, 7.4, 3.2, 4.6, eo=True, mieng_mo=1.0 if khung == 2 else 0.0)
    H.in_len(tr)


def dia_con(tr, cx, cy, k=K, khung=0, seed=0):
    """Đỉa Con (quái phụ ~10 logic): con đỉa cong dấu phẩy, viền mực dày, sọc son. 0/1 = co / duỗi."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 1.15, seed=seed)
    if khung == 0:
        song = [(-4.6, -1.6), (-3.2, -4.6), (-0.4, -6.4), (2.4, -5.4), (4.0, -3.2)]
    else:
        song = [(-4.8, -1.8), (-2.8, -3.8), (0.0, -4.8), (2.6, -4.2), (4.2, -2.6)]
    _dia(H, song, 4.2, 2.0, 2.6, mieng_mo=0.0, nho=True)
    H.in_len(tr)


# ---------------------------------------------------------------- Cua Suối (khien)

def cua_suoi(tr, cx, cy, k=K, khung=0, seed=0):
    """Nhìn trước. 0/1 = bò ngang (chân so le, càng khép thấp); 2 = giơ càng: cánh tay qua neo_ban_ds (∓5,2 / +4,4, −12,4 cục bộ = cổ
    tay, nơi lõi sinh đạn), càng dựng cao dang ra, kìm mở. Vỏ luôn kín (khien: chịu ×0,6 suốt)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed=seed)
    gio = khung == 2
    buoc = (0.0, 1.0, 0.0)[khung]
    # chân: 4 đôi, mảnh hơn Cua Đá, có lông mực
    for s in (-1, 1):
        for i, (a, b, c) in enumerate([((7.5, -7.5), (12.6, -11.0), (15.6, -4.6)), ((8.0, -6.0), (13.6, -7.4), (16.4, -1.2)),
                                       ((7.6, -4.6), (12.4, -4.0), (14.2, 0.8)), ((6.4, -3.6), (9.6, -1.6), (10.0, 1.4))]):
            d = buoc * (1 if (i + (s > 0)) % 2 == 0 else -1)
            dang = 0.8 if gio else 0.0
            p1 = (s * (b[0] + dang), b[1] - abs(d) * 0.8)
            p2 = (s * (c[0] + d * 0.6 + dang), c[1] - abs(d) * 0.4)
            H.net([(s * a[0], a[1]), p1, p2], 1.0, 0.35)
            for u in (0.5,):   # lông chân
                q = (p1[0] + (p2[0] - p1[0]) * u, p1[1] + (p2[1] - p1[1]) * u)
                H.net([q, (q[0] + s * 0.9, q[1] - 0.6)], 0.28, 0.1)
            H.khac([(s * (b[0] + dang - 0.5), b[1] - 0.1), (s * (b[0] + dang + 0.5), b[1] + 0.7)], 0.28, het=True)
    # càng mực đều nhau, mũi kìm giấy
    for s in (-1, 1):
        if gio:
            neo = (-5.2, -12.4) if s < 0 else (4.4, -12.4)
            bx, by = s * 12.4, -23.0
            arm = [(s * 5.6, -8.0), neo, (s * 9.2, -16.6), (bx, by + 2.4)]
        else:
            bx, by = s * 9.8, -11.4 - (0.5 if khung == 1 and s > 0 else 0.0)
            arm = [(s * 6.2, -8.4), (s * 8.6, -9.6), (s * 9.4, -10.2)]
        H.khoi(net_poly(arm, 2.3, 2.4 if gio else 2.0, muot_n=3))
        H.khac(arm[1:3], 0.4, 0.2, het=True)                     # vết dao dọc cánh tay
        mo = 2.8 if gio else 0.6
        g = 1.25                                                   # càng to (cua suối: hai càng đều, to hơn chân)
        r = 4.4 * g
        kim = muot([(bx - 2.8 * g, by + 1.6), (bx - 3.8 * g - mo * 0.25, by - 2.6 * g), (bx - 1.6 * g - mo * 0.7, by - r - 1.2),
                    (bx + 0.1 * s, by - 2.2 + mo * 0.9), (bx + 2.4 * g + mo * 0.7, by - r - 0.8), (bx + 3.8 * g + mo * 0.25, by - 2.0 * g),
                    (bx + 2.8 * g, by + 1.8)], 3, kin=True)
        H.khoi(kim)
        # khe giữa hai ngón kìm (đục hết) + vết dao trên má kìm, gạch bóng
        H.khac([(bx + 0.1 * s, by - 1.4 + mo * 0.9), (bx + 0.3 * s - (1.6 * g + mo * 0.5) * 0.15, by - r * 0.55)], 0.55, 0.25, het=True)
        H.khac([(bx - 2.4 * g, by + 0.4), (bx - 2.0 * g, by - 2.6 * g)], 0.45, 0.2, het=True)
        H.khac([(bx + 1.4 * g, by + 0.8), (bx + 2.4 * g, by - 1.8 * g)], 0.4, 0.2, het=True)
        if gio:   # răng điệp trong lòng kìm mở
            for j in range(3):
                t = 0.3 + j * 0.2
                x = bx + 0.1 * s + (-1.6 - mo * 0.7 - 0.1 * s) * t
                y = by - 2.2 + mo * 0.9 + (-r - 1.2 + 2.2 - mo * 0.9) * t
                H.sang_poly([(x - 0.35, y), (x + 0.5, y - 0.2), (x, y + 0.6)])
    # mai son vuông bo (cua đồng), răng mép trước hai bên
    nh = 0.4 if khung == 1 else (-0.6 if gio else 0.0)
    mai = muot([(-10.2, -6.4 + nh), (-10.6, -10.6 + nh), (-7.8, -13.8 + nh), (0, -14.6 + nh), (7.8, -13.8 + nh), (10.6, -10.6 + nh),
                (10.2, -6.4 + nh), (7.4, -3.2 + nh), (0, -2.4 + nh), (-7.4, -3.2 + nh)], 4, kin=True)
    for s in (-1, 1):
        for j in range(3):
            x0 = s * (10.0 - j * 1.6)
            y0 = -11.2 + j * -1.0 + nh
            H.khoi([(x0 - s * 0.6, y0 - 0.6), (x0 + s * 1.5, y0 - 1.4), (x0 + s * 0.2, y0 + 0.9)])
    H.phan(mai, SON)
    H.gach(mai, khoang=1.0, day=0.42, tu=0.55)
    # rãnh chữ H khắc mực trên mai + vết dao vân mai
    H.net([(-4.6, -12.4 + nh), (-2.4, -9.0 + nh), (-3.6, -5.0 + nh)], 0.6, 0.4)
    H.net([(4.6, -12.4 + nh), (2.4, -9.0 + nh), (3.6, -5.0 + nh)], 0.6, 0.4)
    H.net([(-2.4, -9.0 + nh), (2.4, -9.0 + nh)], 0.55)
    H.khac([(-8.2, -11.6 + nh), (-5.8, -13.0 + nh)], 0.45, 0.2, het=True)
    H.khac([(6.4, -6.0 + nh), (8.4, -8.6 + nh)], 0.4, 0.2, het=True)
    H.khoi(muot([(-8.6, -4.4 + nh), (-3.0, -3.0 + nh), (3.0, -3.0 + nh), (8.6, -4.4 + nh), (7.2, -2.6 + nh), (0, -1.6 + nh), (-7.2, -2.6 + nh)],
                2, kin=True))   # mép bụng mực
    for s in (-1, 1):   # mắt trên cuống
        H.net([(s * 2.2, -14.0 + nh), (s * 2.8, -17.0 + nh)], 0.8)
        mat_son(H, s * 3.0, -17.8 + nh, 1.45)
    H.in_len(tr)


# ---------------------------------------------------------------- Cá Trê Gai (lao + ban_toa)

def ca_tre_gai(tr, cx, cy, k=K, khung=0, seed=0):
    """Cá trê nhìn phải, tâm thân ở (0, −14): đầu bẹt to, thân dài thuôn, vây lưng + vây hậu môn dài liền, bốn đôi râu. 0/1 = bơi (thân
    uốn, râu + đuôi lắc); 2 = xù gai: 8 gai son dựng tỏa quanh thân, mang phồng — báo trước 0,6 s, gai bay ra từ neo_ban (≈ tâm thân)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    xu = khung == 2
    q = (0.0, 1.0, -0.3)[khung]
    yc = -14.0
    ph = 1.1 if xu else 1.0

    def uon(x):   # thân uốn nhẹ khi bơi (đuôi lắc nhiều hơn đầu)
        return yc + q * 0.9 * max(0.0, (4.0 - x) / 16.0) ** 1.5

    # sống thân: đầu (x 13) → gốc đuôi (x −11)
    song = [(x, uon(x)) for x in (13.0, 9.0, 5.0, 1.0, -3.0, -7.0, -11.0)]

    def nua(x):   # nửa chiều cao thân theo x
        if x > 8.0:
            return 4.4 * ph * math.sqrt(max(0.0, (13.6 - x) / 5.6))
        return (1.1 + 3.3 * ((x + 11.0) / 19.0) ** 0.8) * ph
    tren = [(x, y - nua(x)) for x, y in song]
    duoi = [(x, y + nua(x) * 0.9) for x, y in song]
    than = muot(tren + [(13.6, yc + 0.2)][:0] + duoi[::-1], 3, kin=True)
    # đuôi tròn (quẫy)
    ye = uon(-11.0)
    H.phan(muot([(-10.4, ye - 1.2), (-12.8, ye - 3.2 + q), (-15.0, ye - 1.4 + q * 1.4), (-15.0, ye + 1.4 + q * 1.4), (-12.8, ye + 3.2 + q),
                 (-10.4, ye + 1.2)], 3, kin=True), GIAY_TOI, vien=0.65)
    for j in (-1, 0, 1):
        H.net([(-11.0, ye + j * 0.6), (-14.2, ye + j * 2.0 + q * 1.3)], 0.32, 0.12)
    # gai son dựng (xù) — vẽ trước thân, chân gai chui dưới thân
    if xu:
        for j in range(8):
            a = -math.pi / 2 + j * math.tau / 8 + math.pi / 8
            rx, ry = 10.0, 4.4
            b0 = (math.cos(a) * rx * 0.6, yc + math.sin(a) * ry * 0.5)
            dinh = (math.cos(a) * (rx + 2.8), yc + math.sin(a) * (ry + 7.2))
            pn = (-math.sin(a), math.cos(a))
            H.phan([(b0[0] + pn[0] * 1.2, b0[1] + pn[1] * 1.2), dinh, (b0[0] - pn[0] * 1.2, b0[1] - pn[1] * 1.2)], SON, vien=0.6)
            H.net([b0, ((b0[0] * 0.3 + dinh[0] * 0.7), (b0[1] * 0.3 + dinh[1] * 0.7))], 0.28, 0.12)
    # vây lưng + vây hậu môn: dải dài liền viền mực, tia mực (chữ ký cá trê)
    def cao_vay(i, n, c):   # vây cao giữa, thấp hai đầu (viền lượn)
        return c * (0.45 + 0.55 * math.sin(math.pi * (i + 0.5) / n))
    tl = tren[2:]
    vl = [(x, y - 0.4) for x, y in tl] + [(x - 0.6, y - cao_vay(i, len(tl), 2.6 * ph)) for i, (x, y) in list(enumerate(tl))[::-1]]
    H.phan(muot(vl, 3, kin=True), MUC if xu else GIAY_TOI, vien=0.55)
    dl = duoi[3:]
    vh = [(x, y + 0.4) for x, y in dl] + [(x - 0.6, y + cao_vay(i, len(dl), 2.2 * ph)) for i, (x, y) in list(enumerate(dl))[::-1]]
    H.phan(muot(vh, 3, kin=True), GIAY_TOI, vien=0.55)
    for x in (-9.0, -6.6, -4.2, -1.8, 0.6, 3.0):
        y = uon(x) - nua(x)
        H.net([(x + 0.4, y), (x - 0.4, y - 1.6 * ph)], 0.26, 0.1)
        if x < 1.5:
            y2 = uon(x) + nua(x) * 0.9
            H.net([(x + 0.4, y2), (x - 0.4, y2 + 1.6 * ph)], 0.26, 0.1)
    # thân: lưng mực, bụng giấy ố dưới đường bên
    H.phan(than, GIAY_TOI)
    H.khoi(muot(tren + [(x, y + nua(x) * 0.35) for x, y in song[::-1]], 3, kin=True))
    H.khac(muot([(x, y + nua(x) * 0.12) for x, y in song[1:-1]], 3), 0.38, 0.18, het=True)      # đường bên
    for x in (-6.0, -2.4, 1.2, 4.8):
        H.khac_poly(tron(x, uon(x) - nua(x) * 0.45, 0.45, 0.3, n=8), het=True)                 # đốm da
    H.gach(than, khoang=1.0, day=0.38, tu=0.58)
    # đầu bẹt: nắp mang (phồng khi xù), miệng rộng
    H.net(cung(8.4, yc + 0.2, 3.1 * ph, math.radians(100), math.radians(235), 9), 0.55, 0.3)
    H.khac([(13.4, yc + 1.0), (10.6, yc + 1.6)], 0.45, 0.2, het=True)
    # vây ngực + gai ngực son
    H.phan([(6.8, yc + 1.8), (2.6, yc + 5.6 + q * 0.5), (5.6, yc + 5.0), (7.8, yc + 3.0)], GIAY_TOI, vien=0.55)
    H.phan([(7.4, yc + 1.6), (2.2, yc + 6.0 + q * 0.5), (6.4, yc + 2.6)], SON, vien=0.45)
    if not xu:
        H.phan([(3.2, yc - 3.4), (3.0, yc - 6.6), (4.8, yc - 3.4)], SON, vien=0.45)               # gai lưng cụp
    # bốn đôi râu dài (chữ ký): một đôi mũi vểnh lên, hàm trên dài quặt xuống-sau, hai đôi cằm
    rau = [((12.4, yc - 2.0), [(14.2, yc - 4.4 - q * 0.5), (14.6, yc - 8.0 - q)]),
           ((13.2, yc + 0.6), [(15.2, yc + 2.6 + q * 0.4), (14.2, yc + 7.2 + q * 0.8), (11.4, yc + 11.0 + q)]),
           ((12.4, yc + 1.8), [(13.4, yc + 4.8), (11.2, yc + 9.0 - q * 0.4), (7.6, yc + 11.0)]),
           ((11.2, yc + 2.2), [(11.4, yc + 5.4), (9.0, yc + 8.4 + q * 0.4)])]
    for goc, pts in rau:
        H.net([goc] + pts, 0.62, 0.15, muot_n=4)
    mat_son(H, 10.2, yc - 1.4, 1.1)
    H.in_len(tr)


# ---------------------------------------------------------------- Chuồn Chuồn Ớt (bay)

def chuon_chuon_ot(tr, cx, cy, k=K, khung=0, seed=0):
    """Chuồn chuồn ớt nhìn phải (đầu +x), thân ở y −5. 0 = cánh giơ, 1 = cánh xoè ngang; 2 = nháy + lao: thân chúc, cánh xếp sau."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.75, seed=seed)
    lao = khung == 2
    by = -5.0
    goc = 0.32 if lao else 0.0
    ca, sa = math.cos(goc), math.sin(goc)

    def R(x, y):
        return (x * ca - y * sa, by + x * sa + y * ca)

    def RS(pts):
        return [R(x, y) for x, y in pts]
    # cánh: hai đôi, giấy gân mực, chấm son đầu cánh
    if lao:
        canh = [[(1.6, -0.9), (-2.0, -2.6), (-7.0, -2.8), (-6.6, -1.8), (-2.0, -1.0)],
                [(1.0, -0.7), (-2.4, -1.4), (-6.0, -0.8), (-5.4, 0.0), (-1.6, -0.2)]]
    elif khung == 0:
        canh = [[(1.6, -1.0), (1.0, -4.0), (-0.4, -7.4), (-1.6, -7.0), (-0.4, -3.4)],
                [(0.8, -1.0), (-1.6, -3.6), (-4.4, -6.4), (-5.2, -5.6), (-2.6, -2.6)]]
    else:
        canh = [[(1.6, -1.0), (4.4, -2.6), (8.2, -3.0), (8.0, -2.0), (4.0, -1.0)],
                [(0.8, -1.0), (-2.6, -2.8), (-6.6, -3.2), (-6.4, -2.2), (-2.4, -1.0)]]
    for c in canh:
        poly = muot(RS(c), 3, kin=True)
        H.phan(poly, TRANG, vien=0.42)
        H.net(muot(RS([c[0], c[1], c[2]]), 2), 0.22, 0.12)
        H.net(muot(RS([c[0], c[4], c[3]]), 2), 0.18, 0.1)
        H.phan(RS(tron((c[2][0] + c[3][0]) / 2 + (c[0][0] - c[2][0]) * 0.12, (c[2][1] + c[3][1]) / 2 + (c[0][1] - c[2][1]) * 0.12,
                       0.55, 0.38, n=8)), SON, vien=0.0)
    # chân thõng
    for x in (1.6, 2.4, 3.2):
        H.net(RS([(x, 0.8), (x - 0.2, 2.0), (x + 0.3, 2.6)]), 0.26, 0.14)
    # bụng dài đốt son (chữ ký), khoang mực mảnh, chóp cong xuống
    bung = [(1.0, 0.0), (-2.6, 0.1), (-6.0, 0.4), (-8.6, 1.2) if lao else (-8.8, 0.9)]
    S = muot(bung, 5)
    vo = net_poly(S, 1.6, 0.9, wfn=lambda t: 1.9 - 0.9 * t)
    H.phan(RS(vo), SON, vien=0.55)
    for j in range(3, len(S) - 1, 2):
        p, q2 = S[j], S[min(len(S) - 1, j + 1)]
        dx, dy = q2[0] - p[0], q2[1] - p[1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        w = (1.9 - 0.9 * j / (len(S) - 1)) / 2
        H.khoi(RS(net_poly([(p[0] + nx * w, p[1] + ny * w), (p[0] - nx * w, p[1] - ny * w)], 0.42)))
    e = S[-1]
    H.khoi(RS([(e[0] + 0.4, e[1] - 0.6), (e[0] - 1.0, e[1] - 0.2), (e[0] - 0.9, e[1] + 0.9), (e[0] + 0.4, e[1] + 0.5)]))  # chóp đuôi mực
    # ngực son (khối) + đầu: mắt kép to
    nguc = tron(2.4, -0.1, 1.9, 1.6, n=12)
    H.phan(RS(nguc), SON, vien=0.6)
    H.gach(RS(nguc), khoang=0.9, day=0.3, tu=0.55)
    H.khoi(RS(tron(4.6, 0.1, 1.2, 1.2, n=12)))
    mat_son(_HR(H, R), 4.9, -0.5, 1.15)
    H.khac(RS([(5.4, 0.9), (4.4, 1.2)]), 0.22, 0.1, het=True)
    H.in_len(tr)


class _HR:
    """Bọc Hinh để mat_son vẽ trong hệ đã xoay (R) — như kg_quai_c3._HR."""

    def __init__(self, H, R):
        self.H, self.R = H, R

    def phan(self, pts, mau=None, vien=None, muot_n=0):
        self.H.phan([self.R(x, y) for x, y in pts], mau, vien, muot_n)

    def khoi(self, pts, muot_n=0):
        self.H.khoi([self.R(x, y) for x, y in pts], muot_n)

    def sang_poly(self, pts, mau=TRANG):
        self.H.sang_poly([self.R(x, y) for x, y in pts], mau)


# ---------------------------------------------------------------- tờ

# (id, hàm, số khung, tâm cục bộ (= tờ nguồn bản tạm → chan_px giữ chỗ), phóng thêm, hoạt cảnh, fps, màu hạt, ghi chú)
# Bố cục tờ (khung_px, tam_px, khoá logic, neo, khóa thêm) đọc từ mục hiện có của khung_hinh.json — KHÔNG đổi.
QUAI_C4 = [
    ("ran_suoi", ran_suoi, 3, (-2.0, -6.0), 1.0, ("muc", "son"),
     "rắn suối khoang (huc): khung 0/1 = trườn, khung 2 = lao/húc (dùng suốt vạch báo 0,6 s + lao)"),
    ("dia_trau", dia_trau, 3, (-1.2, -8.0), 1.0, ("muc", "son"),
     "đỉa trâu (tach): khung 0/1 = co vòm / duỗi, khung 2 = vươn (miệng giác mở); eo khắc giữa thân = chỗ đứt; chết: 2 Đỉa Con"),
    ("dia_con", dia_con, 2, (-0.5, -4.0), 1.0, ("muc", "son"), "đỉa con: quái phụ, lao thẳng"),
    ("cua_suoi", cua_suoi, 3, (0.0, -8.0), 1.0, ("son", "muc"),
     "cua suối (khien): khung 2 = giơ càng 0,5 s rồi bắn quạt 3 viên mỗi bên; neo_ban_ds = cổ tay hai càng (không lật theo hướng); "
     "vỏ luôn kín (chịu ×0,6)"),
    ("ca_tre_gai", ca_tre_gai, 3, (0.0, -14.0), 1.0, ("muc", "son"),
     "cá trê gai (lao + ban_toa): khung 2 = xù 8 gai son 0,6 s rồi bắn 8 gai tỏa tròn từ neo_ban (tâm thân)"),
    ("chuon_chuon_ot", chuon_chuon_ot, 3, (0.0, -5.0), 1.45, ("son", "muc"),
     "chuồn chuồn ớt (bay vòng, bầy 3): khung 0/1 = đập cánh (8 fps), khung 2 = nháy 0,45 s + lao (thân chúc, cánh xếp sau)"),
]
MAU_HAT = {"son": SON, "muc": MUC, "nghe_nhat": NGHE_NHAT, "giay_toi": GIAY_TOI}
GIU_KHOA = ("tam", "khung", "neo_ban", "neo_ban_ds", "khung_px", "ti_le", "cot", "hang", "huong_ve", "tam_px", "hoat_canh", "fps_goi_y",
            "ti_hinh", "neo_ban_px", "neo_ban_ds_px", "chet_tach", "bay", "ti_hinh_them", "don_vi")


def doc_khung() -> dict:
    import json
    with open(chung.FILE_KHUNG, encoding="utf-8") as f:
        return json.load(f)


def _sinh_mot(ten, fn, n, tcb, b, mau_hat, ghi, cu: dict):
    """Một tờ, ô CỐ ĐỊNH theo mục cũ `cu` (khung_px, tam_px). Hình đặt theo tâm cục bộ `tcb` (× b) như kg_quai._sinh_mot."""
    kq = KQU.KQ * b
    W, Hh = cu["khung_px"]
    tam_px = list(cu["tam_px"])
    goc_x, goc_y = tam_px[0] - tcb[0] * b * KQU.KQ, tam_px[1] - tcb[1] * b * KQU.KQ
    ks = []
    for f in range(n):
        a = KK.khung(W, Hh, lambda tr, f=f: fn(tr, goc_x, goc_y, k=kq, khung=f, seed=f), seed=31)
        assert not KK.cham_mep(a), f"{ten} khung {f} chạm mép ({W} × {Hh})"
        ks.append(a)
    to = KK.to(ks, n)
    KK.giu_cach_dan(to, ac_mong=True)   # 06 §2: mép pha không sát lõi đạn địch, cả sau Ác Mộng (như kg_quai_c3)
    rel = f"quai/{ten}.png"
    chung.luu(to, rel)
    info = {kk: cu[kk] for kk in GIU_KHOA if kk in cu}
    info.update(chan_px=[int(round(goc_x)), int(round(goc_y))], mau_hat=list(mau_hat), mau_hat_hex=[MAU_HAT[m] for m in mau_hat])
    info["ghi_chu"] = (ghi + ". Bản thật chương 4 (tools/sinh_hinh/kg_quai_c4.py, docs/10 §6) — cùng bố cục tờ với bản tạm. HD (06 §0): tờ dùng "
                       "khung_px / tam_px / *_px (px texture), Sprite2D.scale = ti_le, offset = −tam_px; khoá khung/tam/neo_ban không hậu tố là toạ "
                       "độ LOGIC cho lõi (assets/data/quai.json) — neo_ban_px = tam_px + 4 × (neo_ban − tam). chan_px = điểm chạm đất (fx/bong.png).")
    chung.dang_ky(rel, **info)
    return to


def sinh() -> list:
    khung = doc_khung()
    out = []
    for ten, fn, n, tcb, b, mau, ghi in QUAI_C4:
        rel = f"quai/{ten}.png"
        out.append((rel, _sinh_mot(ten, fn, n, tcb, b, mau, ghi, khung[rel]), 1))
    return out


if __name__ == "__main__":
    chi = [a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--chi=")]
    if chi:
        QUAI_C4[:] = [q for q in QUAI_C4 if q[0] in chi[0].split(",")]
    sinh()
    chung.ghi_khung_json()
