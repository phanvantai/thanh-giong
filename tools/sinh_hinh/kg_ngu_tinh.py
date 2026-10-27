#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Trùm chương 1 — Ngư Tinh (03 §3.3; mockup_trum.png) + lò rèn pha 3 + Khối Sắt Nung (luồng D, M2).

Theo mã mẫu `bao-cao/phong-cach/khac-go-muc/sinh/trum.py` (ngu_tinh_dau, ngu_tinh_than) và `canh.lo_ren`. Luật hình (HUONG §2–§7):
in 4 bản (đế giấy → màu lệch bản → mực mép sần + nét đục → điểm sáng), phe yêu = MỰC + SON, nhũ chỉ ở "miệng lò trùm" và khối sắt nung.
Không quầng mịn (06 §0.1): ánh lửa / miệng sáng in bằng mảng nghệ + tia nghệ + chấm sáng điệp.

`trum/ngu_tinh.png` — tờ MỘT HƯỚNG (`kieu: "xoay"`, như Thuồng Luồng): mảnh vẽ nhìn phải (+x = phía trước), view xoay theo hướng mảnh và
LẬT DỌC khi sang trái (`lat`) để gai lưng / vây son luôn ở trên. Mảnh (tên = <gốc><hậu tố pha>, pha 1 không hậu tố, pha 2 `_p2`, pha 3 `_p3`):
  dau_khep, dau_he, dau_ha   đầu cá dữ đen vảy đục, gai lưng son, mắt vòng đồng; miệng 3 khung (03 §3.3: đóng, hé, há). `dau_he` = báo trước
                             phun nước (miệng hé SÁNG nghệ + tia), `dau_ha` = há (lòng son, lõi nghệ — điểm yếu ×3; pha 3 lõi NHŨ "miệng lò")
  dau_ha_bao                 báo trước C (0,8 s "miệng đỏ rực + gầm"): lòng son đặc không lõi nghệ, tia son, vòng son nét đứt quanh miệng
  dau_choang                 choáng sau khi trúng sắt nung (mắt xoắn giấy, hàm trễ, họng mực, sao choáng nghệ) — đủ 3 pha (choáng chỉ có
                             ở pha 3: `dau_choang_p3` giữ vết nứt nung + gai cao, không nhảy hình về pha 1)
  dot_a, dot_b               đốt thân tròn đen vảy xoắn đục, vây son, CHÂN RẾT (sang_tao, 03 §7) hai bên — 2 khung bò (03: "chân rết 2 khung")
  dot_nhay                   Ác Mộng G (pha 3): đốt nháy 0,5 s trước khi bắn — chân + vành son, chấm trắng ở bụng (chỗ viên đạn ra)
  duoi                       đuôi chẻ đôi: vây son giữa các tia mực
Khác biệt pha NHÌN THẤY ở 33%: pha 2 "nổi giận" = gai lưng cao + dày gấp rưỡi, vằn son trên sọ và vành son quanh mỗi đốt, mắt son to;
pha 3 "lò rèn đỏ lửa" = vết nứt nung (son, lõi nghệ, chấm điệp) khắp sọ / đốt / đuôi, miệng há lõi nhũ, khói mực từ khe mang.
Bí danh cho ChainView hiện có: `dau_ngam` = dau_khep, `dot` = dot_a (cùng ô).

`vat_the/lo_ren.png` — lò rèn `L` ở hai góc dưới phòng trùm (03 §3.3 pha 3): 4 khung `nguoi` (pha 1–2, miệng lò mực, chưa có sắt), `chay` [1, 2]
(bật lửa: miệng son lõi nghệ, khối sắt nung đỏ trên nóc, tia lửa nghệ đổi chỗ), `hoi` (vừa lấy sắt, hồi 6 s: than hồng, không có sắt).
`dan/sat_nung.png` — Khối Sắt Nung: `mang` [0, 1] (trên đầu Long Quân, nhấp 4 Hz: son + bản nhũ lấp lánh), `bay` (ném 200 px/s: khối + vệt lửa
nghệ phía sau, view xoay theo hướng bay), `tan` [3, 4, 5] (trượt: rơi, nứt, tan thành than + khói mực).
"""
from __future__ import annotations

import math
import random

import numpy as np

import chung
import kg_khung as KK
from kg_hinh import Hinh
from kg_khac import Bien, K, cung, muot, net_poly, sao_poly, tron, xoan
from kg_mau import GIAY_TOI, MUC, NGHE, NGHE_NHAT, SON, TRANG
from kg_trum import _Phong, _to_xoay

# Cỡ hình KHỚP HITBOX (review chéo M2; tồn M1 "hình đầu/thân vẽ to hơn hitbox nhiều" ở Thuồng Luồng). Quyết định ghi ở 03 §3.3 / HUONG §5:
# sọ đặc ≈ 60 × 39 logic (+ hàm ≈ 60 × 50 như HUONG §5) quanh hitbox đầu r 20 của lõi (48 × 40, assets/data/trum/ngu_tinh.json) → ≈ 67% mảng sọ
# nằm trong hitbox (bản 1,7: sọ 101 × 65, chỉ 24%); gai lưng, vây ngực, râu được vượt ra ngoài (nét mảnh / son, không phải khối đặc).
NT_DAU_TI = 1.0     # đơn vị mẫu → logic cho đầu (cả ô kể gai + râu ≈ 66 × 65 logic)
NT_DOT_TI = 0.95    # đốt: đĩa r 15 u → 14,25 logic ở đốt 1, thuôn tới 11,4 ở đốt 10 (ti_ve_dot 1 → 0,8) quanh hb 12; chân rết là nét mảnh
NT_DUOI_TI = 1.1    # đuôi: cuống ≈ 20 × 19 logic (× ti_ve_duoi 0,85) quanh hb 12; hai thuỳ vây son vượt ra sau
NT_K = K            # 4 px / logic (ti_le 0,25)


# ---------------------------------------------------------------- đầu

def _nut(H, pts, w=1.1):
    """Vết nứt nung (pha 3): rãnh son xoá mực, lõi nghệ, chấm sáng điệp ở chỗ gãy — "sắt trong lò" lộ qua da mực."""
    H.phan(net_poly(pts, w, w * 0.45), SON, vien=0.0)
    H.nen(net_poly(pts, w * 0.45, w * 0.18), NGHE)
    mid = pts[len(pts) // 2]
    H.sang_poly(tron(mid[0], mid[1], w * 0.32, n=8))


def ngu_tinh_dau(H, ha=0.0, pha=1, choang=False, sang=False, bao=False):
    """Đầu Ngư Tinh trong toạ độ mẫu (u), +x = mõm. ha 0 khép · 0,45 hé · 1 há. Gốc = tâm sọ (tâm hitbox đầu).
    bao: báo trước đòn C (03 §3.3 "miệng đỏ rực + gầm 0,8 s") — lòng son ĐẶC không lõi nghệ, tia son quanh mép, vòng son nét đứt quanh miệng
    (HUONG §6.2) — khác hẳn `dau_ha` (lòng son + lõi nghệ = đang bắn A / đang há C)."""
    ox, oy = 2.0, 0.0

    def P(pts):
        return [(x + ox, y + oy) for x, y in pts]
    rnd = random.Random(31 + pha)
    # --- gai lưng (mockup_trum): gai mực nhọn vươn quá màng son; màng võng xuống giữa hai gai (pha 2–3: cao + dày hơn, gai phụ)
    cao = 1.0 if pha == 1 else 1.3
    spines = [(-25, -29), (-17, -35), (-8, -36), (1, -33), (8.5, -28), (14, -21)]
    spines = [(x, -12 + (y + 12) * cao) for x, y in spines]
    base = [(-29, -10), (-21, -16.5), (-12, -19.2), (-3, -19), (5, -16.5), (11, -13), (16, -8.5)]
    mem = [base[0]]
    for i, s_ in enumerate(spines):
        mem.append((s_[0] - 0.4, s_[1] + 3.2))
        mem.append((s_[0] + 0.6, s_[1] + 2.4))
        if i + 1 < len(spines):
            n_ = spines[i + 1]
            mem.append(((s_[0] + n_[0]) / 2 + 0.5, (s_[1] + n_[1]) / 2 + (11.0 if pha == 1 else 13.0) * cao * 0.75))
    mem += [base[-1]] + base[::-1][1:-1]
    H.phan(P(mem), SON)
    H.gach(P(mem), khoang=1.15, day=0.45, tu=0.55)
    for b, s_ in zip(base[1:], spines):
        H.net(P([(b[0] - 3, b[1] + 2), s_]), 1.9, 0.25)
    for (a, b) in zip(spines, spines[1:]):          # nét đục gân màng
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 6.5 * cao)
        H.net(P([(m[0] - 0.5, -16.5), (m[0], m[1] + 1.5)]), 0.55, 0.2)
    if pha >= 2:   # nổi giận: gai phụ ngắn + màng xẻ rách
        for (a, b) in zip(spines, spines[1:]):
            m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 3.0)
            H.net(P([(m[0] - 1.5, -15), m]), 1.3, 0.25)
        H.khac_poly(P([(-12.6, -27), (-11.2, -27.4), (-10.6, -22.5)]), het=True)
        H.khac_poly(P([(3.6, -25.5), (5.0, -25.8), (5.4, -21)]), het=True)
    # --- vây ngực son (sau mang)
    fin = [(-19, 12), (-31, 20), (-27, 22.5), (-34, 28), (-20, 25), (-13, 18)]
    H.phan(P(fin), SON)
    for t in ((-31, 20), (-34, 28), (-27, 24)):
        H.net(P([(-15, 16), t]), 0.9, 0.2)
    # --- hàm dưới
    o = ha
    if o > 0.12:
        lower = [(-9, 4), (-2, 6), (8, 11.5 + o * 6), (22, 11 + o * 10), (26, 13.5 + o * 11.5), (13, 20.5 + o * 5), (-4, 19)]
    else:   # khép: hàm dưới áp sát mép sọ (không hở giấy giữa hai hàm)
        lower = [(-9, 4), (2, 3.4), (14, 2.6), (25, 1.2), (27, 3.6), (14, 12.5), (-4, 17)]
    H.khoi(P(muot(lower, 3, kin=True)))
    H.khac(P([(-2, 15.5), (10, 15.6 + o * 3.4), (21, 14.2 + o * 8.6)]), 0.55, 0.25, het=True)
    # --- lòng miệng
    if o > 0.12:
        mieng = muot([(-3, 4.5), (24, -1), (28, 2), (24.5, 12 + o * 9.5), (6, 12.5 + o * 4), (-2, 9)], 3, kin=True)
        H.phan(P(mieng), SON, vien=0.7)
        if bao:
            pass    # đỏ rực: lòng son đặc (vành, tia, vòng nét đứt in ở cuối hàm)
        elif sang or o > 0.7:
            # lõi họng: nghệ (điểm yếu), pha 3 = lõi NHŨ ("miệng lò trùm", 06 §0.2) + chấm điệp
            loi = muot([(7, 5), (20, 3), (22.5, 8.5 + o * 4.5), (10, 10 + o * 2.4)], 3, kin=True)
            H.phan(P(loi), NGHE, vien=0.0)
            if pha == 3 and o > 0.7:
                H.nhu(P(muot([(10, 5.6), (18.5, 4.6), (19.5, 8 + o * 3), (11.5, 9 + o * 1.6)], 3, kin=True)), hat=1.4)
            H.sang_poly(P(muot([(12, 6), (17.5, 5.2), (17.5, 8 + o * 2), (13, 8.6 + o)], 3, kin=True)))
        else:
            # họng tối (choáng): mực in lên son — màu trong bảng HUONG §4 (bản cũ #8E2A1C ngoài bảng, review chéo M2)
            H.nen(P(muot([(9, 6), (19, 4.5), (20.5, 8.5 + o * 3), (11, 9.5 + o * 1.6)], 3, kin=True)), MUC)
    else:
        H.phan(P([(1, 3.6), (25.5, -0.6), (27.5, 1.5), (3, 5.8)]), SON, vien=0.55)
    # --- răng (khép: so le cài nhau)
    for i in range(7):
        x = 4 + i * 3.4
        yt = 2.4 - i * 0.45
        dai = 4.2 if o > 0.12 else 3.2
        H.phan(P([(x - 1.3, yt), (x + 1.3, yt - 0.2), (x + 0.2, yt + dai)]), TRANG, vien=0.42)
        yb = 13.2 + o * (4 + i * 0.85) if o > 0.12 else 6.6 - i * 0.5
        xb = x + (1.7 if o <= 0.12 else 0.0)
        H.phan(P([(xb - 1.3, yb), (xb + 1.3, yb), (xb + 0.2, yb - (4.0 if o > 0.12 else 3.0))]), TRANG, vien=0.42)
    # --- sọ
    skull = muot([(-31, 2), (-27, -12), (-13, -19.5), (4, -18.5), (18, -10), (28.5, -3.4), (27.5, 1.2), (14, 3), (0, 4), (-6, 10),
                  (-4, 19), (-18, 18.5), (-29, 10.5)], 3, kin=True)
    H.khoi(P(skull))
    # vảy đục lưới cung so le ở sọ sau
    for row in range(-4, 5):
        for col in range(8):
            x = -30 + col * 4.4 + (2.2 if row % 2 else 0)
            y = row * 3.8 + 1
            if x > -4 or y > 13 or (x + 15) ** 2 / 15.5 ** 2 + (y - 1) ** 2 / 15.5 ** 2 > 1.0:
                continue
            H.khac(P(cung(x, y, 2.2, math.radians(100), math.radians(260), 7)), 0.55, 0.3, het=True)
    H.khac(P([(1, 3.2), (10, 1.6), (20, -0.6), (27, -2.6)]), 0.85, 0.4, het=True)        # môi trên
    for r in (14, 17.5):                                                                 # mang
        H.khac(P(cung(-14, 2, r, math.radians(-70), math.radians(80), 14)), 0.95, 0.3, het=True)
    for i in range(4):                                                                   # gân trán
        H.khac(P([(2 + i * 5, -14 + i * 1.6), (6 + i * 5, -10 + i * 1.3)]), 0.55, 0.2, het=True)
    H.khac(P([(0, 5.5), (-2, 14)]), 0.5, 0.2, het=True)
    if pha == 2:
        # vằn son nổi giận: ba vệt son chéo trên trán + son trong khe mang
        for x0, y0 in ((-27, -6), (-22, -12.5), (-16, -16), (-9.5, -17.5), (-2.5, -17)):
            H.phan(P([(x0, y0), (x0 + 3.0, y0 - 0.6), (x0 + 6.4, y0 + 8.5), (x0 + 3.4, y0 + 9.2)]), SON, vien=0.0)
        H.phan(P(net_poly(cung(-14, 2, 15.7, math.radians(-55), math.radians(65), 12), 0.9, 0.5)), SON, vien=0.0)
    if pha == 3:
        _nut(H, P([(-27, -7), (-22, -3), (-24, 2), (-18, 6), (-20, 11)]), 2.0)
        _nut(H, P([(-15, -16), (-12, -11), (-15, -6), (-10, -2)]), 1.8)
        _nut(H, P([(-6, -17), (-3, -13), (-5, -9)]), 1.5)
        _nut(H, P([(9, -12), (13, -9), (12, -5), (16, -3.5)]), 1.4)
        _nut(H, P([(-24, 14), (-17, 15.5), (-12, 13)]), 1.4)
        _nut(H, P([(3, 15.5), (9, 16.5), (14, 15)]), 1.2)
        # khói mực bốc từ khe mang
        for j, (x, y) in enumerate(((-27, -14), (-21, -19))):
            H.net(P([(x, y), (x - 3, y - 4), (x + 0.5, y - 8), (x - 2.5, y - 12)]), 1.0, 0.35, muot_n=4)
    # --- mắt vòng đồng
    ex, ey = 4.0, -9.0
    if choang:
        H.phan(P(tron(ex, ey, 5.6)), TRANG, vien=0.8)
        H.net(P(xoan(ex, ey, 4.2, 2.3, 40)), 0.7, 0.3)
    else:
        H.phan(P(tron(ex, ey, 5.6)), NGHE, vien=0.85)
        H.phan(P(tron(ex, ey, 3.9)), TRANG, vien=0.5)
        H.phan(P(tron(ex + 0.6, ey, 2.7 if pha == 1 else 3.2)), SON, vien=0.0)
        H.khoi(P(tron(ex + 1.0, ey, 1.3 if pha == 1 else 1.0)))
        H.sang_poly(P(tron(ex - 0.8, ey - 1.2, 0.6, n=8)))
        if pha >= 2:   # mày gồ giận dữ cụp xuống
            H.net(P([(-2.5, -16.5), (4, -15.6), (10.5, -12.2)]), 1.4, 0.6, muot_n=3)
    # --- râu cá
    H.net(P([(26, 0), (31, 6), (30, 13), (26, 17)]), 0.95, 0.2, muot_n=4)
    H.net(P([(24, 15 + o * 9), (27.5, 23 + o * 8), (22, 29.5 + o * 6)]), 0.85, 0.2, muot_n=4)
    # --- miệng hé sáng (báo trước phun nước, 03: "Miệng hé sáng 0,6 s"): tia nghệ in quanh mép miệng
    if sang:
        for a in (-0.5, -0.15, 0.2, 0.55):
            x0, y0 = 28.5 + 2.0 * math.cos(a), 6 + o * 5 + 8 * math.sin(a)
            H.phan(P(net_poly([(x0, y0), (x0 + 6.5 * math.cos(a), y0 + 6.5 * math.sin(a))], 1.5, 0.2)), NGHE, vien=0.5)
    if bao:
        # tia son "đỏ rực" quanh mép miệng (như tia nghệ của dau_he nhưng son = nguy hiểm) + vòng son nét đứt quanh miệng (vòng đánh C)
        for a in (-0.6, -0.25, 0.1, 0.45, 0.8):
            x0, y0 = 28.5 + 2.0 * math.cos(a), 6 + o * 5 + 8 * math.sin(a)
            H.phan(P(net_poly([(x0, y0), (x0 + 7.5 * math.cos(a), y0 + 7.5 * math.sin(a))], 1.7, 0.25)), SON, vien=0.5)
        cx, cy, r = 17.0, 6.0 + o * 4.0, 19.0
        for i in range(12):
            a0 = math.radians(i * 30 + 4)
            H.phan(P(net_poly(cung(cx, cy, r, a0, a0 + math.radians(17), 6), 1.5, 1.5)), SON, vien=0.45)
    if choang:   # sao choáng nghệ trên đỉnh đầu
        for (x, y, r) in ((-14, -40, 3.2), (-2, -43, 2.6), (9, -38, 2.9)):
            H.phan(P(sao_poly(x, y, 5, r, r * 0.42)), NGHE, vien=0.55)


def dau(ha, pha, choang=False, sang=False, bao=False):
    return lambda H: ngu_tinh_dau(_Phong(H, NT_DAU_TI), ha, pha, choang, sang, bao)


# ---------------------------------------------------------------- đốt thân (chân rết)

def ngu_tinh_dot(H, khung=0, pha=1, nhay=False):
    """Đốt thân tròn (toạ độ u, +x = về phía đầu, gốc = tâm đốt): đĩa mực vảy xoắn đục, vây son lưng (−y), 4 chân rết (2 mỗi bên, khớp gối),
    khung 0/1 = chân so le (bò). nhay: Ác Mộng G (chân + vành son, chấm điệp ở bụng = chỗ viên đạn ra)."""
    r = 15.0
    sw = 1.0 if khung == 0 else -1.0
    mau_chan = SON if nhay else MUC
    # chân rết hai bên (vẽ trước, đĩa đè gốc chân)
    for s in (1, -1):                 # +1 = bụng (+y), −1 = lưng (−y)
        for j, o in enumerate((-0.42, 0.42)):
            vung = sw * (1 if j == 0 else -1) * 0.32
            b = (r * o, s * r * 0.78)
            m = (b[0] + r * (vung - 0.12), b[1] + s * r * 0.78)
            q = (m[0] + r * (vung * 0.6 - 0.5), m[1] + s * r * 0.24)
            if nhay:
                H.phan(net_poly([b, m, q], 2.6, 1.0), SON, vien=0.75)
            else:
                H.net([b, m, q], 1.9, 0.6)
                H.net([m, (m[0] + 0.6, m[1] + s * 0.4)], 2.2, 2.2)     # khớp gối
            # vuốt
            H.net([q, (q[0] - 1.8, q[1] + s * 1.2)], 0.8, 0.2)
    # vây son lưng (pha 2–3: hai vây)
    vay = [(-3.5, 1.0)] if pha == 1 else [(-6.0, 1.15), (3.5, 0.95)]
    for x, c in vay:
        H.phan([(x - 4.0 * c, -r * 0.7), (x + 1.2 * c, -r * (1.62 + 0.18 * (pha - 1))), (x + 4.4 * c, -r * 0.72)], SON, vien=0.65)
        H.net([(x + 0.2, -r * 0.75), (x + 1.1 * c, -r * 1.5)], 0.5, 0.15)
    # đĩa
    H.khoi(tron(0, 0, r, r * 0.93, n=22))
    if pha == 2 or nhay:
        H.phan(net_poly(cung(0, 0, r * 0.9, 0, math.tau, 40), 1.6, 1.6), SON, vien=0.0)       # vành son nổi giận / nháy
    # nét đục: cung sáng trên-trái + xoắn hai vòng (vỏ đốt kiểu xoắn Đông Sơn, mockup_trum)
    H.khac(cung(0, 0, r * 0.78, math.radians(165), math.radians(290), 14), 1.15, 0.4, het=True)
    for rr in (0.55, 0.3):
        H.khac(cung(0.6, 0.3, r * rr, math.radians(110), math.radians(400), 16), 0.65, 0.25, het=True)
    H.khac([(r * 0.62, -r * 0.42), (r * 0.25, -r * 0.8)], 0.6, 0.2, het=True)
    H.gach(tron(0, 0, r, r * 0.93, n=22), khoang=1.1, day=0.42, tu=0.62)
    if pha == 3:
        _nut(H, [(-12, -5), (-6, -1), (-8, 4), (-2, 9), (-4, 13)], 2.0)
        _nut(H, [(4, -12), (8, -6), (5, -1), (9, 4)], 1.7)
    if nhay:
        H.phan(tron(0, r * 0.55, 2.6, n=12), TRANG, vien=0.6)


def dot(khung, pha, nhay=False):
    return lambda H: ngu_tinh_dot(_Phong(H, NT_DOT_TI), khung, pha, nhay)


# ---------------------------------------------------------------- đuôi

def ngu_tinh_duoi(H, pha=1):
    """Đuôi chẻ đôi (u, +x = về phía thân, gốc = tâm mảnh): cuống mực vảy đục, hai thuỳ vây son giữa tia mực, viền mực."""
    for s in (-1, 1):
        thuy = [(-4, s * 1.2), (-14, s * 8), (-27, s * 19), (-24, s * 9), (-29, s * 3.5), (-12, s * 1.0)]
        H.phan(muot(thuy, 2, kin=True), SON)
        for t in ((-27, s * 19), (-25.5, s * 12), (-29, s * 3.5)):
            H.net([(-6, s * 1.2), t], 1.1, 0.3)
    cuong = muot([(9, -10), (2, -9), (-6, -5), (-11, -1.6), (-11, 1.6), (-6, 5), (2, 9), (9, 10), (11, 0)], 3, kin=True)
    H.khoi(cuong)
    for x in (5, 0.5, -4):
        for y in (-4, 0.5, 5):
            if abs(y) * 1.2 + (6 - x) * 0.25 < 8:
                H.khac(cung(x, y, 2.0, math.radians(100), math.radians(260), 7), 0.5, 0.25, het=True)
    H.khac(cung(4, 0, 8.5, math.radians(200), math.radians(260), 8), 0.9, 0.3, het=True)
    H.gach(cuong, khoang=1.1, day=0.42, tu=0.6)
    H.phan([(2, -8.6), (-2, -14.5 - 2 * (pha - 1)), (-5, -6)], SON, vien=0.6)
    if pha == 3:
        _nut(H, [(8, -6), (3, -1), (6, 4), (2, 8)], 1.6)
        _nut(H, [(-15, 5), (-21, 9), (-24, 15)], 1.3)
        _nut(H, [(-15, -5), (-21, -9)], 1.2)


def duoi(pha):
    return lambda H: ngu_tinh_duoi(_Phong(H, NT_DUOI_TI), pha)


# ---------------------------------------------------------------- tờ trùm

HAU_TO = {1: "", 2: "_p2", 3: "_p3"}
MIENG = {"khep": 0.0, "he": 0.45, "ha": 1.0}


def sinh_ngu_tinh():
    manh = []
    for pha in (1, 2, 3):
        h = HAU_TO[pha]
        for ten, o in MIENG.items():
            manh.append((f"dau_{ten}{h}", dau(o, pha, sang=(ten == "he")), True))
        manh.append((f"dau_ha_bao{h}", dau(0.85, pha, bao=True), True))     # báo trước C (0,8 s)
        # Choáng 4 s chỉ có ở pha 3 (sắt nung; Status.apply_stun bỏ qua trùm trừ cơ chế) — vẫn in đủ 3 pha để đầu không "nhảy hình" về pha 1
        manh.append((f"dau_choang{h}", dau(0.7, pha, choang=True), True))
        manh.append((f"dot_a{h}", dot(0, pha), True))
        manh.append((f"dot_b{h}", dot(1, pha), True))
        manh.append((f"duoi{h}", duoi(pha), True))
    manh.append(("dot_nhay", dot(0, 3, nhay=True), True))
    bi = {"dau_ngam": "dau_khep", "dot": "dot_a"}
    for pha in (2, 3):
        bi[f"dau_ngam_p{pha}"] = f"dau_khep_p{pha}"
        bi[f"dot_p{pha}"] = f"dot_a_p{pha}"
    # điểm yếu miệng (logic, trong khung mảnh đầu nhìn phải: +x trước, +y xuống; lật dọc khi sang trái → đổi dấu y)
    mieng = [round((16.0 + 2.0) * NT_DAU_TI, 1), round(8.0 * NT_DAU_TI, 1)]
    # gợi ý hitbox = đúng số của lõi (assets/data/trum/ngu_tinh.json, luồng B): đầu 20, đốt / đuôi 12, khoảng đầu–đốt 28, đốt–đốt 20, đốt–đuôi 22
    return _to_xoay("trum/ngu_tinh.png", manh, NT_K, bi_danh=bi, so_dot=10,
                    ban_kinh_goi_y={"dau": 20, "dot": 12, "duoi": 12}, khoang_dot_goi_y={"dau_dot": 28, "dot_dot": 20, "dot_duoi": 22},
                    ti_ve_dot=[round(1.0 - 0.2 * i / 9, 3) for i in range(10)], ti_ve_duoi=0.85,
                    ban_kinh_ve={"dau": round(30 * NT_DAU_TI, 1), "dot": round(15 * NT_DOT_TI, 1)}, mieng_logic=mieng, ban_kinh_mieng_ve=16,
                    hau_to_pha={"1": "", "2": "_p2", "3": "_p3"}, mieng_khung={"khep": "dau_khep", "he": "dau_he", "ha": "dau_ha", "bao_c": "dau_ha_bao", "choang": "dau_choang"},
                    chan_fps=6, mau_hat=["muc", "son", "nghe"], mau_hat_hex=[MUC, SON, NGHE],
                    ghi_chu=("Ngư Tinh (03 §3.3): đầu + 10 đốt chân rết + đuôi. Tên mảnh = gốc + hau_to_pha[pha] (pha 1 không hậu tố); thiếu tên thì "
                             "về bản pha 1. Đầu: dau_khep (bơi, nghỉ), dau_he (báo trước phun nước A: miệng hé sáng 0,6 s), dau_ha (lúc bắn A, trồi B, "
                             "C đang há 2,5/3 s + fx/hut; điểm yếu ×3 tại mieng_logic), dau_ha_bao (báo trước C 0,8 s: miệng đỏ rực, lòng son đặc, "
                             "vòng son nét đứt — KHÔNG dùng dau_ha cho windup của C), dau_choang (Choáng 4 s sau sắt nung; có đủ _p2/_p3 — "
                             "choáng chỉ xảy ra ở pha 3 nên phải lấy dau_choang_p3). Cỡ hình khớp hitbox lõi: sọ đặc ≈ 60 × 39 logic quanh hb 20, "
                             "đĩa đốt r 14,25 → 11,4 quanh hb 12 (gai, vây, râu, chân rết vượt ra ngoài). Đốt: dot_a/dot_b luân phiên "
                             "chan_fps khi đang trườn (lệch pha theo chỉ số đốt cho sóng chân rết), dot_nhay = Ác Mộng G (0,5 s trước khi đốt bắn). "
                             "ti_ve_dot[i] = hệ số phóng hình đốt i (thân thuôn dần về đuôi như mockup_trum; chỉ hình), ti_ve_duoi cho đuôi. "
                             "Vẽ đuôi → đốt → đầu, xoay theo hướng mảnh, lật dọc khi sang trái. Chết: shatter như Thuồng Luồng (đầu, thân, đuôi "
                             "văng ba hướng) → tranh t2_ba_khuc. Lặn (B): fx/bong_lan.png scale ≈ 2. Chỉ là hình — hitbox do B (assets/data/trum/ngu_tinh.json)."))


# ---------------------------------------------------------------- lò rèn (vat_the/lo_ren.png)

LR_W, LR_H = 192, 224        # khung px (48 × 56 logic): lò ≈ 2 ô rộng, vòm + khối sắt + tia lửa
LR_CHAN = (96, 196)          # chan_px: giữa đáy lò = giữa đáy ô `L`


def lo_ren(tr, trang_thai="nguoi", nhip=0):
    """Lò rèn đá (port canh.lo_ren / kgd_dao_cu.lo_ren, phóng 1,3): vòm đá xếp đục khe, miệng lò, đe nhỏ + khối sắt trên nóc."""
    cx, cy = LR_CHAN
    k = K * 1.3
    T = Bien(cx, cy, k)
    from kg_hinh import bong_dat
    bong_dat(tr, cx + 3 * k, cy + 1 * k, 15 * k, 4 * k, a=0.3)
    H = Hinh(T, 0.8, seed=5 + nhip)
    dome = muot([(-13, 0), (-13, -9), (-8, -17), (0, -20), (8, -17), (13, -9), (13, 0)], 4, kin=True)
    H.khoi(dome)
    for row, y in enumerate((-4, -9, -14)):
        H.khac([(-13 + row * 1.5, y), (13 - row * 1.5, y)], 0.5, het=True)
        for i in range(6 - row):
            x = -11 + row * 2 + i * (22 - row * 4) / (5 - row) + (1.5 if row % 2 else 0)
            H.khac([(x, y), (x, y - 5)], 0.5, het=True)
    H.gach(dome, khoang=1.0, day=0.4, tu=0.6)
    mouth = muot([(-6, 0), (-6, -6), (0, -10), (6, -6), (6, 0)], 3, kin=True)
    chay = trang_thai == "chay"
    hoi = trang_thai == "hoi"
    H.phan(mouth, SON if (chay or hoi) else MUC, vien=0.8)
    if chay:
        lua = [(-4, 0), (-3.5, -4), (-1.5, -5), (0, -8.2 - nhip * 0.8), (1.4, -5.2), (3.5, -4.4), (4, 0)]
        H.phan(muot(lua, 3, kin=True), NGHE, vien=0.0)
        H.sang_poly(muot([(-2, 0), (-1.5, -2.5), (0, -4.6 - nhip * 0.5), (1.5, -2.5), (2, 0)], 3, kin=True))
    elif hoi:
        for x, y in ((-3, -1.2), (0.5, -2.0), (3, -1.0), (-1.2, -3.2)):
            H.phan(tron(x, y, 1.1, n=8), NGHE, vien=0.3)
    else:
        H.khac([(-3.5, -1.5), (3.5, -1.5)], 0.45, 0.45)
        H.khac([(-2.5, -4), (2.5, -4)], 0.4, 0.4)
    # đe đá trên nóc + khối sắt nung (chỉ khi lò đang cháy — tín hiệu "nhặt được")
    H.phan([(-7, -19.4), (7, -19.4), (6, -21.4), (-6, -21.4)], GIAY_TOI, vien=0.7)
    if chay:
        H.phan([(-5, -21.4), (5, -21.4), (6, -25.9), (-4, -26.4)], SON, vien=0.8)
        H.phan([(-3, -22.2), (3.4, -22.2), (4.0, -25.0), (-2.4, -25.2)], NGHE, vien=0.0)
        H.nhu([(-1.6, -22.6), (2.6, -22.6), (2.9, -24.4), (-1.2, -24.6)], hat=1.6)
    H.in_len(tr)
    if chay:   # tia lửa nghệ bay lên (đổi chỗ theo nhịp) — hình thoi vành mực, không quầng
        rnd = random.Random(40 + nhip)
        tia = [(cx + rnd.uniform(-11, 11) * k, cy - rnd.uniform(27, 40) * k, rnd.uniform(0.55, 1.15) * k) for _ in range(10)]

        def thoi(v, ti):
            for x, y, s_ in tia:
                s_ *= ti
                v.poly([(x, y - s_ * 2), (x + s_ * 0.6, y), (x, y + s_ * 2), (x - s_ * 0.6, y)])
        bb = (cx - 20 * k, cy - 46 * k, cx + 20 * k, cy - 22 * k)
        m, x0, y0 = tr.mat_na(lambda v: thoi(v, 1.0), bb)
        tr.nhan(m, x0, y0, MUC, 0.9)
        m, x0, y0 = tr.mat_na(lambda v: thoi(v, 0.62), bb)
        tr.phu(m, x0, y0, NGHE, 1.0)


def sinh_lo_ren():
    ks = [KK.khung(LR_W, LR_H, lambda t, s=s, n=n: lo_ren(t, s, n), seed=61 + i)
          for i, (s, n) in enumerate((("nguoi", 0), ("chay", 0), ("chay", 1), ("hoi", 0)))]
    to = KK.to(ks, 4)
    chung.luu(to, "vat_the/lo_ren.png")
    chung.dang_ky("vat_the/lo_ren.png", khung=[LR_W, LR_H], khung_px=[LR_W, LR_H], ti_le=1.0 / K, cot=4, hang=1, chan_px=list(LR_CHAN),
                  hoat_canh={"nguoi": [0], "chay": [1, 2], "hoi": [3]}, fps_goi_y=6,
                  ghi_chu=("Lò rèn `L` (03 §3.3, pha 3 Ngư Tinh): `nguoi` pha 1–2 (miệng mực, không sắt); `chay` [1, 2] 6 fps khi lò có sắt "
                           "(miệng son lõi nghệ, khối sắt nung trên nóc, tia lửa); `hoi` sau khi Long Quân lấy sắt (lò hồi 6 s: than hồng, "
                           "không sắt). chan_px = giữa đáy ô L, xếp theo y như vat_the. Nền phòng trùm KHÔNG nướng lửa/sắt ở ô L (đề nghị D2/G)."))
    return to


# ---------------------------------------------------------------- Khối Sắt Nung (dan/sat_nung.png)

SN_O = 128   # ô 32 logic


def khoi_sat(tr, cx, cy, k, nhip=0, bay=False, tan=0):
    """Khối sắt nung: thỏi sắt mực viền dày, lòng SON nung, lõi nghệ + bản NHŨ lấp lánh (đổi theo nhịp). bay: thêm vệt lửa nghệ phía sau (−x).
    tan 1..3: rơi → nứt → tan thành than + khói mực."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.85, seed=11 + nhip)
    if bay:
        for j, (dy, dai) in enumerate(((-2.2, 11), (0.4, 15), (2.6, 9))):
            H.phan(net_poly([(-4.5, dy), (-4.5 - dai, dy * 1.4)], 1.9, 0.2), NGHE, vien=0.55)
    if tan >= 2:
        # mảnh vỡ + than
        for (x, y, r) in ((-4.5, 1.5, 2.6), (1.0, 2.6, 2.2), (4.6, 0.8, 1.8), (-1.2, -1.0, 1.5)):
            H.phan(tron(x, y + (tan - 2) * 1.5, r, r * 0.8, n=9), SON if tan == 2 else MUC, vien=0.6)
        if tan == 2:
            H.nen(tron(1.0, 2.6, 1.0, n=8), NGHE)
        for j in range(3 if tan == 3 else 1):
            x = -3 + j * 3
            H.net([(x, -2), (x - 1.5, -6), (x + 0.8, -9.5), (x - 1.2, -13)], 0.9, 0.3, muot_n=4)
        H.in_len(tr)
        return
    goc = [(-5.5, -3.2), (5.2, -3.8), (6.2, 3.4), (-5.0, 4.0)]
    H.phan(goc, SON, vien=1.0)
    H.phan([(-3.4, -1.8), (3.6, -2.2), (4.2, 2.0), (-3.0, 2.4)], NGHE, vien=0.0)
    H.nhu([(-2.0, -1.0) if nhip == 0 else (-1.4, -1.4), (2.4, -1.4), (2.8, 1.3), (-1.6, 1.6)], hat=2.0)
    H.sang_poly([(-1.0, -0.6), (1.6, -0.9), (1.8, 0.0), (-0.8, 0.3)])
    H.khac([(-5.0, 1.0), (-2.6, 3.4)], 0.45, 0.3)      # vết búa
    H.net([(5.6, -3.6), (6.6, 3.0)], 0.9, 0.9)          # mặt bên mực (3/4)
    if tan == 1:
        H.khac([(-1, -3.4), (0.5, 0), (-0.5, 3.6)], 0.6, 0.3)
    H.in_len(tr)
    if not bay and tan == 0:   # tia lửa nhỏ (nhấp)
        rnd = random.Random(70 + nhip)

        def f(v):
            for _ in range(5):
                a = rnd.uniform(-2.6, -0.5)
                d = rnd.uniform(8.5, 12.5) * k
                x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
                s_ = rnd.uniform(0.5, 0.9) * k
                v.poly([(x, y - s_ * 1.8), (x + s_ * 0.55, y), (x, y + s_ * 1.8), (x - s_ * 0.55, y)])
        m, x0, y0 = tr.mat_na(f, (cx - 15 * k, cy - 15 * k, cx + 15 * k, cy + 4 * k))
        tr.phu(m, x0, y0, NGHE, 1.0)


def sinh_sat_nung():
    k = K * 1.6
    c = SN_O / 2
    ds = [("mang", 0, False, 0), ("mang", 1, False, 0), ("bay", 0, True, 0), ("tan", 0, False, 1), ("tan", 0, False, 2), ("tan", 0, False, 3)]
    ks = [KK.khung(SN_O, SN_O, lambda t, n=n, b=b, ta=ta: khoi_sat(t, c + (6 * K if b else 0), c, k, n, b, ta), seed=81 + i)
          for i, (_, n, b, ta) in enumerate(ds)]
    to = KK.to(ks, 6)
    chung.luu(to, "dan/sat_nung.png")
    chung.dang_ky("dan/sat_nung.png", khung=[SN_O, SN_O], khung_px=[SN_O, SN_O], ti_le=1.0 / K, cot=6, hang=1, tam_px=[c, c],
                  tam_bay_px=[c + 6 * K, c], hoat_canh={"mang": [0, 1], "bay": [2], "tan": [3, 4, 5]}, fps_goi_y={"mang": 4, "tan": 8},
                  ban_kinh_logic=6,
                  ghi_chu=("Khối Sắt Nung (03 §3.3 pha 3): `mang` [0, 1] 4 Hz trên đầu Long Quân (tam_px ở tâm khối, đặt ≈ 14 logic trên "
                           "tâm hitbox); `bay` khung 2 khi ném 200 px/s — vẽ nhìn phải, view xoay theo hướng bay, gốc = tam_bay_px (vệt lửa nghệ "
                           "phía sau); `tan` [3, 4, 5] 8 fps khi trượt (rơi, nứt, tan thành than + khói). Son + nhũ: không phải đạn địch (không tròn, "
                           "không hồng/chanh). Không nén VRAM (dan/)."))
    return to


def sinh() -> list:
    return [("trum/ngu_tinh.png", sinh_ngu_tinh(), 1), ("vat_the/lo_ren.png", sinh_lo_ren(), 4), ("dan/sat_nung.png", sinh_sat_nung(), 6)]


if __name__ == "__main__":
    import time
    t = time.time()
    sinh()
    chung.ghi_khung_json()
    print(f"kg_ngu_tinh xong {time.time() - t:.1f} s")
