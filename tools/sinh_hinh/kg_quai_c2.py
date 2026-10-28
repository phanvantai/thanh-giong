#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Quái chương 2 — Long Biên (đêm) HD kiểu khắc gỗ (luồng D, M3) → assets/quai/c2_*.png (docs/03 §2.2, 06 §3.3).

Cùng luật và cùng hợp đồng tờ với chương 1 (`kg_quai.py`, dùng chung `_sinh_mot`): vẽ NHÌN PHẢI, hình to Q_TI (1,6) lần khung logic,
tâm khung giữa theo chiều ngang, `khung`/`tam`/`neo_ban` là toạ độ LOGIC cho lõi (assets/data/quai.json chép), `*_px` là px texture.
View (`WorldView._info_for`) tự tìm `quai/c2_<id>.png` — không cần ánh xạ.

Luật hình chương 2 (06 §0.2 "chương 2 giấy nhuộm chàm, đêm"): nền tối nên mỗi loài giữ MẢNG GIẤY / SON lớn quanh khối mực (khắc chừa trắng
lông, yếm, vòng mắt) — tô đen toàn bộ vẫn nhận ra (06 §0.1), mà trên sàn chàm tối vẫn tách khỏi nền. Phe yêu = mực + son; lửa cáo TRANG TRÍ
dùng LUA_CAO (06 §2 nhóm chương 2), đạn vẫn là màu dành riêng của tờ đạn. Mỗi loài một chữ ký hình bóng:
  cao_lua   cáo son gầy, đuôi là ngọn lửa ba lưỡi; ra đòn = phóng dài sát đất, tai cụp, nanh giấy
  ma_troi   đốm lửa ma lơ lửng: thân chàm sáng lõi giấy, mặt khắc (mắt son, miệng mực méo), hai sợi khói cuộn dưới; ra đòn = bùng to há miệng
  doi_dem   dơi cánh màng son xương mực, tai nhọn, nanh giấy; khung 0 cánh giơ / 1 cánh hạ; ra đòn = cụp cánh lao, vuốt chĩa tới
  ho_ly     hồ ly mực khắc lông giấy, yếm giấy, đuôi chổi lớn chóp giấy; BẢN THẬT có đốm lửa cáo ở chóp đuôi nhấp 4 Hz (03 §2.2)
  ho_ly_gia bóng giả: CÙNG cỡ khung, cùng tư thế, KHÔNG có lửa (dấu hiệu duy nhất — 06 §1 bóng đổ không dùng để phân biệt)
  yeu_binh  yêu binh lưng gù sừng cong, khiên gỗ bầu dục vẽ mắt yêu son trước ngực, giáo tua son; ra đòn = đâm giáo dài qua mép khiên
"""
from __future__ import annotations

import math

import chung
import kg_quai as KQU
from kg_hinh import Hinh, mat_son
from kg_khac import Bien, K, cung, la_long, muot, net_poly, tron
from kg_mau import GIAY_TOI, LUA_CAO, MUC, SON, TRANG, CHAM_SANG

VIEN = 0.85


def _lua(H: Hinh, x, y, s=1.0, nhip=0, goc=-math.pi / 2, ba=True):
    """Ngọn lửa cáo trang trí (không phải đạn): 3 lưỡi LUA_CAO, viền TRẮNG điệp 1 logic (03 §4.3) rồi vành mực mảnh ngoài cùng
    (tách khỏi nền giấy sáng); lõi son. `nhip` 0/1/2 đổi dáng lưỡi (nhấp). Gốc ở (x, y), ngọn theo hướng `goc`."""
    ca, sa = math.cos(goc), math.sin(goc)
    nx, ny = -sa, ca

    def P(u, v):
        return (x + ca * u * s + nx * v * s, y + sa * u * s + ny * v * s)
    lech = (0.0, 0.7, -0.6)[nhip % 3]
    cao = (1.0, 0.86, 1.1)[nhip % 3]
    luoi = [(0.0, 4.6 * cao, lech), (-1.4, 3.2 * cao * (1.08 if nhip == 1 else 0.92), -0.9 + lech * 0.5),
            (1.4, 3.4 * cao * (0.9 if nhip == 1 else 1.05), 0.9 + lech * 0.5)] if ba else [(0.0, 4.4 * cao, lech)]
    vo = [P(-0.2, 1.9), P(0.9, 1.6)]
    for v0, L, dv in luoi:
        vo += [P(L * 0.45, v0 * 0.8 + dv * 0.3 + 0.6), P(L, v0 + dv), P(L * 0.45, v0 * 0.8 + dv * 0.3 - 0.6)]
    vo += [P(0.9, -1.6), P(-0.2, -1.9), P(-1.0, 0.0)]
    # thứ tự trong-ra: vỏ mực (to nhất) → vành trắng → thân lửa → lõi son
    vien_ngoai = muot(vo, 3, kin=True)
    cx_, cy_ = P(1.4, 0.0)

    def no(pts, d):
        return [(cx_ + (px - cx_) * d, cy_ + (py - cy_) * d) for px, py in pts]
    H.khoi(no(vien_ngoai, 1.32))
    H.phan(no(vien_ngoai, 1.2), TRANG, vien=0.0)
    H.phan(vien_ngoai, LUA_CAO, vien=0.0)
    H.phan(no(muot([P(-0.3, 0.9), P(2.2 * cao, 0.5 + lech * 0.3), P(3.0 * cao, lech * 0.5), P(2.2 * cao, -0.5 + lech * 0.3),
                    P(-0.3, -0.9)], 2, kin=True), 1.0), SON, vien=0.0)


# ---------------------------------------------------------------- Cáo Lửa (bầy, lao)

def cao_lua(tr, cx, cy, k=K, khung=0, seed=0):
    """khung 0/1 = chạy nước kiệu (chân so le, đuôi lửa phập); 2 = rung mình → phóng: thân duỗi dài sát đất, tai cụp, miệng há nanh giấy,
    đuôi lửa kéo thẳng ra sau + vệt tốc độ mực (dùng suốt báo trước 0,45 s + lao 1 s)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    lao = khung == 2
    b = (0.0, 1.0, 0.0)[khung]
    if lao:
        for j, y in enumerate((-8.2, -5.6, -3.0)):
            H.net([(-12.5 - j * 1.4, y), (-19.0 - j * 0.6, y + 0.3)], 0.7, 0.15)
    # đuôi: búi lông son kết thúc bằng ngọn lửa ba lưỡi (chữ ký)
    if lao:
        duoi = [(-5.6, -6.6), (-8.4, -7.0), (-11.0, -7.4)]
        goc_lua = math.pi + 0.06
    else:
        duoi = [(-5.4, -6.8), (-8.0, -8.6 - b * 0.5), (-9.4, -11.4 - b * 0.4)]
        goc_lua = -math.pi / 2 - 0.75 - b * 0.12
    H.phan(net_poly(duoi, 3.2, 2.2, muot_n=4), SON, vien=0.8)
    H.khac(muot(duoi, 4)[2:-2], 0.4, 0.2, het=True)
    _lua(H, duoi[-1][0] + math.cos(goc_lua) * 0.6, duoi[-1][1] + math.sin(goc_lua) * 0.6, 1.05, khung, goc=goc_lua)
    # chân: nét mực thon, bàn chân chấm
    if lao:
        chan = [((-4.2, -4.6), (-7.6, -2.2), (-10.6, -1.0)), ((-3.0, -4.4), (-5.6, -1.6), (-8.4, -0.4)),
                ((3.4, -4.6), (7.0, -3.6), (10.6, -2.4)), ((4.4, -4.8), (8.2, -4.6), (11.4, -3.8))]
    else:
        chan = []
        for j, (x, s) in enumerate(((-4.6, 1), (-3.2, -1), (3.0, -1), (4.4, 1))):
            d = b * s * 1.2
            chan.append(((x, -5.0), (x + d * 0.4 - 0.4, -2.6), (x + d, 0.0)))
    for j, c in enumerate(chan):
        H.net(list(c), 1.45 if j % 2 else 1.3, 0.95, muot_n=3)
        H.khoi(tron(c[-1][0] + 0.3, c[-1][1] - 0.2, 0.75, 0.5, n=8))
    # thân: son, lưng mực, yếm giấy
    if lao:
        than = muot([(-6.6, -6.2), (-3.0, -8.0), (3.0, -8.0), (6.6, -6.8), (6.0, -4.2), (1.0, -3.4), (-4.6, -3.8)], 4, kin=True)
        lung = muot([(-6.6, -6.4), (-3.0, -8.1), (3.0, -8.1), (6.4, -7.0), (2.0, -6.8), (-3.0, -6.6)], 3, kin=True)
    else:
        nh = 0.4 * b
        than = muot([(-6.0, -7.0 + nh), (-2.6, -9.4 + nh), (2.6, -9.0 + nh), (5.4, -7.6), (4.6, -4.6), (0.4, -4.2), (-4.6, -4.6)], 4, kin=True)
        lung = muot([(-6.0, -7.2 + nh), (-2.6, -9.6 + nh), (2.6, -9.2 + nh), (5.2, -7.8), (1.6, -7.8 + nh), (-3.0, -7.6 + nh)], 3, kin=True)
    H.phan(than, SON)
    H.khoi(lung)
    for i in range(4):
        x = -3.6 + i * 2.0
        y0 = -7.6 if not lao else -6.8
        H.khac([(x, y0), (x + 0.9, y0 + 1.3)], 0.35, 0.15, het=True)
    H.gach(than, khoang=1.0, day=0.38, tu=0.55)
    # đầu
    hx, hy = (7.4, -7.0) if lao else (6.4, -9.6)
    cup = 1.0 if lao else 0.0
    for ex, ey in ((-0.4, -4.4), (1.6, -4.6)):
        tai = [(hx + ex - 1.2, hy - 1.2), (hx + ex - 0.4 - cup * 3.2, hy + ey + cup * 2.6), (hx + ex + 1.0, hy - 1.0)]
        H.phan(tai, SON, vien=0.7)
        H.khoi([(hx + ex - 0.6, hy - 1.4), (hx + ex - 0.4 - cup * 2.6, hy + ey * 0.7 + cup * 2.0), (hx + ex + 0.4, hy - 1.3)])
    dau = muot([(hx - 2.6, hy + 0.6), (hx - 1.8, hy - 2.0), (hx + 1.2, hy - 2.2), (hx + 3.0, hy - 0.8), (hx + 5.8, hy + 0.2),
                (hx + 5.4, hy + 1.0), (hx + 2.4, hy + 1.8), (hx - 1.0, hy + 2.2)], 3, kin=True)
    H.phan(dau, SON)
    # má giấy (khắc chừa trắng) + mũi mực
    H.phan(muot([(hx - 0.6, hy + 0.6), (hx + 2.6, hy + 0.4), (hx + 5.2, hy + 0.6), (hx + 2.2, hy + 1.7), (hx - 0.4, hy + 1.8)], 2, kin=True),
           TRANG, vien=0.0)
    H.khoi(tron(hx + 5.7, hy + 0.2, 0.8, 0.6, n=8))
    if lao:   # miệng há + nanh
        H.khoi([(hx + 1.0, hy + 1.2), (hx + 5.0, hy + 1.0), (hx + 4.2, hy + 2.8), (hx + 1.4, hy + 2.2)])
        for x in (2.2, 3.6):
            H.sang_poly([(hx + x, hy + 1.1), (hx + x + 0.6, hy + 1.1), (hx + x + 0.3, hy + 2.0)])
    else:
        H.net([(hx + 1.6, hy + 1.3), (hx + 4.8, hy + 1.0)], 0.4)
    mat_son(H, hx + 1.2, hy - 0.8, 0.95)
    H.net([(hx + 0.0, hy - 1.9), (hx + 2.6, hy - 1.3)], 0.55, 0.25)
    H.in_len(tr)


# ---------------------------------------------------------------- Ma Trơi (dịch chuyển, bắn quạt)

# Ma trơi chương 2 (06 §2 nhóm "Chương 2 Long Biên": ma trơi #7CF2C8) — duyệt mỹ thuật 28/10 mục 8: thân sáng lên một bậc từ chàm sáng
# #5F98A8 về phía #7CF2C8, vẫn là mảng in phẳng (không quầng). ΔE00 tới lõi B #B8FF2E = 31,3 (≥ 20; sau Ác Mộng mọi chương ≥ 49).
MA_TROI = "#70C8B8"


def ma_troi(tr, cx, cy, k=K, khung=0, seed=0):
    """Đốm lửa ma lơ lửng (bay): thân chàm sáng ba lưỡi, lõi giấy, mặt khắc trong lõi; khói cuộn dưới. 0/1 = lửa phập; 2 = bùng (bắn quạt):
    lưỡi xoè rộng, miệng há tròn, mắt trợn."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    bung = khung == 2
    p = (0.0, 1.0, 0.5)[khung]
    phong = 1.14 if bung else 1.0
    # khói cuộn dưới (đuôi ma)
    duoi_ma = [(0.6, -4.6), (-1.6 + p * 0.6, -3.0), (0.8 - p * 0.8, -1.6), (-0.6 + p * 0.4, -0.2), (-2.2, 0.4)]
    H.phan(net_poly(muot(duoi_ma, 4), 3.6, 0.3), MA_TROI, vien=0.75)
    H.khac(muot(duoi_ma, 4)[2:-4], 0.35, 0.1, het=True)
    def S(pts):
        return [(x * phong, -8.5 + (y + 8.5) * phong) for x, y in pts]
    vo = S([(-4.6, -5.4), (-5.4, -8.8), (-4.0, -12.0 - p * 0.6), (-4.8 - p * 0.6, -15.0), (-2.6, -13.6), (-1.4, -17.6 + p * 0.4),
            (0.6, -14.2), (2.2, -18.4 - p * 0.6), (3.2, -13.2), (5.0, -15.4 + p * 0.5), (5.2, -11.0), (5.6, -8.2), (4.4, -5.2),
            (2.0, -3.8), (-2.0, -3.8)])
    if bung:   # tia lửa ma xoè: lưỡi phụ ngoài vỏ
        for a in (-2.5, -2.0, -1.15, -0.65):
            ox, oy = math.cos(a), math.sin(a)
            b0 = (ox * 5.0, -9.5 + oy * 5.6)
            H.phan([(b0[0] - oy * 0.9, b0[1] + ox * 0.9), (ox * 9.0, -9.5 + oy * 9.4), (b0[0] + oy * 0.9, b0[1] - ox * 0.9)], MA_TROI, vien=0.55)
    H.phan(muot(vo, 3, kin=True), MA_TROI)
    H.gach(muot(vo, 3, kin=True), khoang=1.0, day=0.36, tu=0.62)
    loi = S([(-3.0, -5.4), (-3.4, -8.6), (-2.2, -11.0), (-0.6, -12.6 + p * 0.3), (0.8, -11.0), (2.4, -12.8 - p * 0.3), (3.4, -9.6),
             (3.2, -6.0), (1.4, -4.8), (-1.4, -4.8)])
    H.phan(muot(loi, 3, kin=True), TRANG, vien=0.5)
    # mặt khắc: mắt son trong vòng giấy, mày mực xếch, miệng mực méo
    ey = -9.0 * phong + (-8.5) * (1 - phong) if bung else -9.0
    mat_son(H, -1.3, ey, 1.05 if not bung else 1.2)
    mat_son(H, 1.6, ey - 0.3, 1.05 if not bung else 1.2)
    H.net([(-2.6, ey - 1.6), (-0.4, ey - 1.0)], 0.5, 0.2)
    H.net([(2.8, ey - 1.9), (0.7, ey - 1.2)], 0.5, 0.2)
    if bung:
        H.khoi(tron(0.2, ey + 2.7, 1.5, 1.3, n=12))
        H.sang_poly([(-0.4, ey + 1.6), (0.2, ey + 1.6), (-0.1, ey + 2.3)])
    else:
        H.khoi(muot([(-1.2, ey + 2.0 + p * 0.2), (0.0, ey + 1.6), (1.4, ey + 2.2 - p * 0.2), (0.6, ey + 2.9), (-0.6, ey + 2.8)], 2, kin=True))
    H.in_len(tr)


# ---------------------------------------------------------------- Dơi Đêm (bay sin)

def doi_dem(tr, cx, cy, k=K, khung=0, seed=0):
    """Dơi nhìn chếch phải (đầu lệch phải): cánh màng son, xương ngón mực, mép cánh vỏ sò; thân mực khắc lông, tai son trong.
    0 = cánh giơ, 1 = cánh hạ (vỗ); 2 = lao bổ: cánh cụp ra sau, vuốt chĩa tới, miệng há nanh giấy."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    bo = khung == 2
    bx, by = 0.0, -7.0
    for s in (-1, 1):
        if bo:
            vai = (bx + s * 1.6, by - 1.2)
            khuyu = (bx + s * 4.6 - 1.4, by - 5.4)
            ngon = [(bx + s * 7.8 - 3.0, by - 8.4), (bx + s * 8.6 - 3.4, by - 5.8), (bx + s * 7.6 - 3.2, by - 3.0)]
        elif khung == 0:
            vai = (bx + s * 1.8, by - 1.0)
            khuyu = (bx + s * 5.0, by - 4.8)
            ngon = [(bx + s * 8.8, by - 8.6), (bx + s * 10.4, by - 5.0), (bx + s * 9.6, by - 1.4)]
        else:
            vai = (bx + s * 1.8, by - 0.6)
            khuyu = (bx + s * 5.4, by + 0.6)
            ngon = [(bx + s * 10.2, by - 1.6), (bx + s * 10.0, by + 2.4), (bx + s * 7.6, by + 4.6)]
        than_ = (bx + s * 1.2, by + 2.6)
        mep = [vai, khuyu, ngon[0]]
        for j in range(len(ngon) - 1):
            a, c = ngon[j], ngon[j + 1]
            m = ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2)
            dx, dy = m[0] - khuyu[0], m[1] - khuyu[1]
            L = math.hypot(dx, dy) or 1
            mep += [(m[0] - dx / L * 1.4, m[1] - dy / L * 1.4), c]
        mep += [than_]
        H.phan(mep, SON, vien=0.75)
        H.gach(mep, khoang=1.0, day=0.36, tu=0.6)
        H.net([vai, khuyu], 1.0, 0.8)
        for g in ngon:
            H.net([khuyu, g], 0.7, 0.3)
        H.khoi(tron(khuyu[0], khuyu[1], 0.7, n=8))
        H.khoi([(khuyu[0] - 0.3, khuyu[1] - 0.4), (khuyu[0] + s * 0.4 - 0.2, khuyu[1] - 2.0), (khuyu[0] + 0.5, khuyu[1] - 0.3)])
    # chân vuốt
    if bo:
        for x in (0.2, 1.6):
            H.net([(x, by + 2.4), (x + 2.6, by + 3.8), (x + 3.6, by + 3.2)], 0.65, 0.3)
    else:
        for x in (-0.8, 0.8):
            H.net([(x, by + 2.6), (x * 1.4, by + 4.6)], 0.6, 0.3)
            H.net([(x * 1.4 - 0.5, by + 4.9), (x * 1.4, by + 4.5), (x * 1.4 + 0.5, by + 4.9)], 0.35)
    # thân + đầu
    than = tron(bx, by + 0.4, 2.3, 3.0)
    H.khoi(than)
    for i in range(3):
        H.khac([(bx - 0.9 + i * 0.9, by + 1.6 - i * 0.2), (bx - 0.6 + i * 0.9, by + 2.6 - i * 0.2)], 0.35, 0.15, het=True)
    hx, hy = (bx + 1.4, by - 2.6) if not bo else (bx + 2.4, by - 2.0)
    for ex in (-1.4, 1.4):
        tai = [(hx + ex * 0.6 - 0.7, hy - 0.8), (hx + ex * 1.15, hy - 4.2), (hx + ex * 0.6 + 0.7, hy - 0.8)]
        H.khoi(tai)
        H.phan([(hx + ex * 0.6 - 0.3, hy - 1.1), (hx + ex * 1.05, hy - 3.2), (hx + ex * 0.6 + 0.3, hy - 1.1)], SON, vien=0.0)
    H.khoi(tron(hx, hy, 2.0, 1.7))
    mat_son(H, hx - 0.8, hy - 0.3, 0.75)
    mat_son(H, hx + 0.9, hy - 0.3, 0.75)
    if bo:
        H.phan(tron(hx + 0.1, hy + 1.2, 1.0, 0.7, n=10), SON, vien=0.4)
    for x in (-0.5, 0.5):
        H.sang_poly([(hx + x - 0.25, hy + 0.8), (hx + x + 0.25, hy + 0.8), (hx + x, hy + 1.7 + (0.3 if bo else 0))])
    H.in_len(tr)


# ---------------------------------------------------------------- Hồ Ly Ảo Ảnh (bắn thẳng, bóng giả)

def ho_ly(tr, cx, cy, k=K, khung=0, seed=0, that=True):
    """Hồ ly mực đứng cao chân, khắc lông giấy, yếm giấy, đuôi chổi lớn cong lên chóp giấy. Khung (0..3) = (bước A/B) × (lửa nhấp A/B):
    0 A·a, 1 A·b, 2 B·a, 3 B·b — fps 8 → bước đổi 4 lần/s như quái khác, lửa đổi 8 lần/s = nhấp 4 Hz (03 §2.2). 4 = bắn: đầu vươn tới,
    miệng há tia son, đuôi xoè. `that` = False: bóng giả — y hệt nhưng KHÔNG có lửa ở chóp đuôi."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    ban = khung == 4
    buoc = 0 if khung in (0, 1, 4) else 1
    nhip = khung % 2 if not ban else 0
    b = (0.0, 1.0)[buoc]
    # đuôi chổi: cong vút lên sau lưng — khối mực khắc lông giấy, chóp giấy
    if ban:
        sg = [(-4.2, -7.0), (-7.8, -7.8), (-10.2, -10.6), (-10.0, -14.6)]
    else:
        sg = [(-4.2, -7.2), (-7.6, -8.6 - b * 0.4), (-9.0, -12.0 - b * 0.4), (-7.8 - b * 0.4, -15.6 - b * 0.2)]
    S = muot(sg, 5)
    vo_duoi = net_poly(S, 2.6, 0, wfn=lambda t: 3.0 + 4.2 * math.sin(math.pi * min(1.0, t * 1.15)) ** 0.8)
    H.khoi(vo_duoi)
    chop = S[-1]
    tr_ = S[-5]
    H.phan(muot([(tr_[0] - 1.6, tr_[1] + 0.4), (chop[0] - 1.4, chop[1] + 0.8), (chop[0] + 0.2, chop[1] - 0.6), (chop[0] + 1.6, chop[1] + 0.4),
                 (tr_[0] + 1.6, tr_[1] + 0.2)], 3, kin=True), TRANG, vien=0.0)
    for j in range(2, len(S) - 6, 3):
        p = S[j]
        H.khac([(p[0] - 0.9, p[1] + 0.6), (p[0] + 0.2, p[1] - 0.6)], 0.4, 0.15, het=True)
    if that:
        _lua(H, chop[0] + 0.1, chop[1] - 0.3, 1.18, nhip, goc=-math.pi / 2 - 0.25)
    # chân dài mảnh
    chan = []
    for j, (x, s) in enumerate(((-3.6, 1), (-2.2, -1), (2.6, -1), (3.8, 1))):
        d = b * s * 1.0 if not ban else (0.6 if x > 0 else -0.6)
        chan.append(((x, -6.2), (x + d * 0.3, -3.0), (x + d, 0.0)))
    for j, c in enumerate(chan):
        H.net(list(c), 1.45, 0.95)
        H.khoi(tron(c[-1][0] + 0.3, c[-1][1] - 0.2, 0.7, 0.45, n=8))
    # thân mực, yếm giấy, khắc lông
    than = muot([(-5.4, -8.2), (-2.2, -10.8), (2.8, -11.0), (5.4, -9.4), (5.2, -5.6), (0.6, -4.8), (-4.6, -5.2)], 4, kin=True)
    H.khoi(than)
    H.phan(muot([(2.2, -10.0), (4.6, -9.4), (5.0, -6.6), (3.4, -5.8), (2.2, -7.6)], 3, kin=True), TRANG, vien=0.0)
    for i in range(4):
        x = -3.4 + i * 1.6
        H.khac([(x, -8.8), (x + 0.8, -7.6)], 0.38, 0.15, het=True)
    # cổ + đầu (vươn tới khi bắn)
    hx, hy = (7.4, -12.2) if ban else (5.6, -13.4)
    H.khoi(net_poly([(3.0, -9.4), ((3.0 + hx) / 2, (-9.4 + hy) / 2 + 0.4), (hx - 1.0, hy + 0.6)], 3.6, 2.8))
    for ex in (-1.0, 1.0):
        tai = [(hx + ex - 1.3, hy - 1.4), (hx + ex - 0.6 - (1.2 if ban else 0.0), hy - 5.6 + (0.8 if ban else 0.0)), (hx + ex + 1.0, hy - 1.2)]
        H.khoi(tai)
        H.phan([(hx + ex - 0.7, hy - 1.6), (hx + ex - 0.55 - (1.0 if ban else 0.0), hy - 4.4 + (0.7 if ban else 0.0)), (hx + ex + 0.4, hy - 1.5)],
               SON, vien=0.0)
    dau = muot([(hx - 2.4, hy + 0.4), (hx - 1.6, hy - 2.0), (hx + 1.0, hy - 2.3), (hx + 2.8, hy - 1.0), (hx + 6.0, hy + 0.0),
                (hx + 5.8, hy + 0.9), (hx + 2.6, hy + 1.8), (hx - 0.8, hy + 2.2)], 3, kin=True)
    H.khoi(dau)
    # má giấy dưới mắt (khắc chừa trắng theo khối mõm, không vẽ vằn mặt nạ)
    H.phan(muot([(hx + 0.2, hy + 0.9), (hx + 3.0, hy + 0.6), (hx + 5.4, hy + 0.7), (hx + 2.6, hy + 1.6), (hx + 0.4, hy + 1.8)], 2, kin=True),
           TRANG, vien=0.0)
    H.khoi(tron(hx + 5.9, hy + 0.1, 0.75, 0.6, n=8))
    if ban:
        H.phan([(hx + 1.6, hy + 1.2), (hx + 5.8, hy + 1.0), (hx + 4.8, hy + 2.9), (hx + 2.0, hy + 2.3)], SON, vien=0.6)
        H.sang_poly([(hx + 3.4, hy + 1.2), (hx + 4.0, hy + 1.2), (hx + 3.7, hy + 2.0)])
    mat_son(H, hx + 1.3, hy - 0.8, 1.0)
    H.net([(hx - 0.2, hy - 2.0), (hx + 2.8, hy - 1.2)], 0.6, 0.25)
    H.in_len(tr)


def ho_ly_gia(tr, cx, cy, k=K, khung=0, seed=0):
    ho_ly(tr, cx, cy, k=k, khung=khung, seed=seed, that=False)


# ---------------------------------------------------------------- Yêu Binh Khiên

def yeu_binh(tr, cx, cy, k=K, khung=0, seed=0):
    """Yêu binh gù lưng, sừng cong khắc giấy, mắt son, nanh giấy, khố son; khiên gỗ bầu dục (giấy ố, ván mực, MẮT YÊU son vẽ giữa, đinh
    mực quanh vành) che mặt trước; giáo cán mực tua son dựng sau khiên. 0/1 = bước; 2 = đâm: thân chúi tới, giáo đâm ngang qua mép trên khiên
    (dài ≈ 30 logic — đúng tầm đâm 32 của 03 §2.2)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed=seed)
    dam = khung == 2
    b = (0.0, 1.0, 0.0)[khung]
    chui = 1.2 if dam else 0.0
    # giáo
    if dam:
        g0, g1 = (-6.0, -12.6), (17.0, -12.6)
    else:
        g0, g1 = (-3.6, -1.0 - b * 0.3), (-1.0, -22.0 - b * 0.3)
    H.net([g0, g1], 0.95)
    ux, uy = g1[0] - g0[0], g1[1] - g0[1]
    L = math.hypot(ux, uy)
    ux, uy = ux / L, uy / L
    nx, ny = -uy, ux
    tip = (g1[0] + ux * 4.4, g1[1] + uy * 4.4)
    H.phan([g1, (g1[0] + ux * 1.4 + nx * 1.5, g1[1] + uy * 1.4 + ny * 1.5), tip, (g1[0] + ux * 1.4 - nx * 1.5, g1[1] + uy * 1.4 - ny * 1.5)],
           GIAY_TOI, vien=0.7)
    H.khac([(g1[0] + ux * 0.6, g1[1] + uy * 0.6), (g1[0] + ux * 3.4, g1[1] + uy * 3.4)], 0.35, 0.15)
    tb = (g1[0] - ux * 0.6, g1[1] - uy * 0.6)
    H.phan([tb, (tb[0] + nx * 1.6 - ux * 2.2, tb[1] + ny * 1.6 - uy * 2.2), (tb[0] - ux * 3.4 + nx * 0.2, tb[1] - uy * 3.4),
            (tb[0] - nx * 1.6 - ux * 2.2, tb[1] - ny * 1.6 - uy * 2.2)], SON, vien=0.5)
    # chân
    for j, (x, s) in enumerate(((-2.6, 1), (1.4, -1))):
        d = b * s * 1.2 + (0.8 if dam and x > 0 else 0.0)
        H.net([(x, -6.4), (x + d * 0.3 - 0.6, -3.4), (x + d, -0.6)], 1.6, 1.1)
        H.khoi([(x + d - 1.2, 0.2), (x + d - 0.9, -1.0), (x + d + 1.0, -1.0), (x + d + 1.6, 0.2)])
    # thân gù + khố son
    than = muot([(-4.6, -6.6), (-5.2, -11.0 + chui * 0.3), (-3.0, -15.0 + chui), (0.6, -15.6 + chui), (3.4, -13.0 + chui), (3.6, -7.4),
                 (0.0, -5.6)], 4, kin=True)
    H.khoi(than)
    for i in range(3):
        H.khac(cung(-2.4 + i * 0.2, -11.0 + chui * 0.5 + i * 1.6, 2.2, math.radians(200), math.radians(320), 6), 0.4, 0.15, het=True)
    H.phan(muot([(-4.8, -7.4), (3.4, -7.4), (2.8, -4.4), (0.6, -3.0), (-1.4, -4.6), (-3.6, -3.2), (-4.4, -5.4)], 2, kin=True), SON, vien=0.7)
    H.net([(-4.4, -6.8), (3.4, -6.8)], 0.5)
    # tay cầm giáo (sau khiên)
    tay = (g0[0] + (g1[0] - g0[0]) * (0.36 if dam else 0.42), g0[1] + (g1[1] - g0[1]) * (0.36 if dam else 0.42))
    H.net([(-2.6, -12.6 + chui), ((-2.6 + tay[0]) / 2 - 0.6, (-12.6 + chui + tay[1]) / 2 + 1.0), tay], 1.5, 1.2)
    H.khoi(tron(tay[0], tay[1], 1.0, n=8))
    # đầu: sừng cong khắc, mắt son, nanh
    hx, hy = (2.4 + chui * 1.4, -17.2 + chui * 1.2)
    for s, (ax, ay) in ((-1, (-3.6, -4.4)), (1, (1.8, -5.2))):
        sung = [(hx + s * 0.8 - 0.6, hy - 1.2), (hx + ax * 0.6, hy + ay * 0.9), (hx + ax * 1.0 - s * 1.2, hy + ay * 1.2)]
        H.phan(net_poly(muot(sung, 3), 2.2, 0.3), GIAY_TOI, vien=0.75)
        for q in muot(sung, 3)[1:-3:2]:
            H.net([(q[0] - 0.7, q[1] + 0.2), (q[0] + 0.7, q[1] - 0.2)], 0.3)
    dau = muot([(hx - 2.4, hy + 1.6), (hx - 2.6, hy - 1.2), (hx - 0.6, hy - 2.4), (hx + 1.8, hy - 2.0), (hx + 2.8, hy + 0.2),
                (hx + 2.4, hy + 2.2), (hx + 0.0, hy + 2.8)], 3, kin=True)
    H.khoi(dau)
    H.khac_poly(tron(hx + 0.6, hy - 0.4, 1.6, 1.3, n=12), het=True)
    mat_son(H, hx + 0.6, hy - 0.4, 1.15)
    H.net([(hx - 1.2, hy - 2.0), (hx + 2.2, hy - 1.0)], 0.6, 0.3)
    for x in (0.0, 1.4):
        H.sang_poly([(hx + x - 0.3, hy + 1.4), (hx + x + 0.35, hy + 1.4), (hx + x, hy + 2.5)])
    # khiên trước ngực
    kx, ky = (4.6 + chui * 0.8, -9.6)
    khien = tron(kx, ky, 2.9, 6.4, n=18)
    H.phan(khien, GIAY_TOI, vien=1.0)
    for dx in (-1.0, 1.0):
        H.net([(kx + dx, ky - 5.8), (kx + dx * 1.05, ky + 5.8)], 0.32)
    H.phan(tron(kx + 0.2, ky - 0.6, 1.9, 1.3, n=14), TRANG, vien=0.55)
    H.phan(tron(kx + 0.3, ky - 0.6, 1.2, 1.2, n=12), SON, vien=0.0)
    H.khoi(tron(kx + 0.4, ky - 0.6, 0.55, 0.9, n=8))
    for j in range(8):
        a = j / 8 * math.tau
        H.khoi(tron(kx + math.cos(a) * 2.1, ky + math.sin(a) * 5.4, 0.4, n=6))
    H.gach(khien, khoang=1.0, day=0.38, tu=0.6)
    H.in_len(tr)


# ---------------------------------------------------------------- tờ

# (id, hàm, số khung, tâm cục bộ (logic, so với gốc chân), khoá logic cho lõi, màu hạt, ghi chú, hoat_canh, fps, thêm)
# `tam`/`khung`/`neo_ban` logic = ĐÚNG số của lõi (assets/data/quai.json tham_so_ai, luồng B chốt — test_hinh_c2 kiểm khớp): như chương 1,
# hình vẽ to Q_TI lần nên đạn hiện ra trong thân/cổ gần miệng, không đúng mũi miệng (đạn sinh xa hitbox dễ lọt tường).
def _neo(tam, tam_cb, mieng_cb):
    return [int(round(tam[0] + (mieng_cb[0] - tam_cb[0]) * KQU.Q_TI)), int(round(tam[1] + (mieng_cb[1] - tam_cb[1]) * KQU.Q_TI))]


QUAI_C2 = [
    ("cao_lua", cao_lua, 3, (0.0, -6.0), dict(tam=[8, 7], khung=[16, 12]), ("son", "lua_cao"),
     "bầy 2–3, lao; khung 2 = rung mình → phóng (thân duỗi sát đất, tai cụp, đuôi lửa kéo thẳng, vệt tốc độ)", None, None, None),
    ("ma_troi", ma_troi, 3, (0.0, -9.0), dict(tam=[6, 9], khung=[12, 16], neo_ban=[6, 8]),
     ("cham_sang", "trang"),
     "bay, dịch chuyển; khung 2 = bùng lửa há miệng (bắn quạt 3 viên ±15° từ neo_ban = miệng). Mờ đi / hiện ra: view nhân alpha",
     None, None, {"bay": True}),
    ("doi_dem", doi_dem, 3, (0.0, -7.0), dict(tam=[8, 7], khung=[16, 12]), ("son", "muc"),
     "bay sin; khung 0 cánh giơ / 1 cánh hạ (vỗ 8 fps), khung 2 = lao bổ / bật lùi khi trúng", None, {"di": 8}, {"bay": True}),
    ("ho_ly", ho_ly, 5, (0.0, -8.0), dict(tam=[8, 9], khung=[16, 16], neo_ban=[13, 7]), ("muc", "lua_cao"),
     "khung 0–3 = (bước A/B) × (lửa nhấp a/b): fps 8 → lửa cáo ở chóp đuôi nhấp 4 Hz (03 §2.2, dấu hiệu bản thật); khung 4 = bắn "
     "(đầu vươn, miệng tia son, neo_ban = miệng). Bóng giả: tờ quai/c2_ho_ly_gia.png CÙNG cỡ/tâm/khung nhưng KHÔNG có lửa — "
     "view dùng khi kind là `ho_ly_gia` hoặc Enemy.vars.gia = true",
     {"di": [0, 1, 2, 3], "ra_don": [4]}, {"di": 8}, {"lua_that": {"nhip_hz": 4, "bong_gia": "quai/c2_ho_ly_gia.png"}}),
    ("yeu_binh", yeu_binh, 3, (0.0, -10.0), dict(tam=[8, 12], khung=[16, 20]), ("muc", "son"),
     "khiên mặt trước (cung 120° hướng nhìn); khung 2 = đâm giáo (thân chúi, giáo ngang qua mép khiên ≈ 30 logic) dùng cho vạch 0,5 s + đâm",
     None, None, {"khien_px": None}),
]


# Phóng thêm hình (ngoài Q_TI chung): ở tờ tổng hợp 33% quái chương 2 nhỏ hơn hẳn chương 1 (Tôm Binh, Cua Đá vẽ tràn khung) — nâng
# để cùng "khối lượng" trên màn. Tâm hitbox (tam_cuc_bo) phóng cùng, hitbox lõi giữ nguyên.
PHONG_THEM = {"cao_lua": 1.3, "ma_troi": 1.2, "doi_dem": 1.35, "ho_ly": 1.2, "ho_ly_gia": 1.2, "yeu_binh": 1.15}


def _phong(fn, b):
    return lambda tr, cx, cy, k=KQU.KQ, khung=0, seed=0: fn(tr, cx, cy, k=k * b, khung=khung, seed=seed)


def sinh() -> list:
    out = []
    hop_ho_ly = None
    for ten, fn, n, tcb, logic, mau, ghi, hc, fps, them in QUAI_C2:
        them = dict(them or {})
        if ten == "yeu_binh":
            them.pop("khien_px", None)
        b = PHONG_THEM[ten]
        them["ti_hinh_them"] = b
        to, hop = KQU._sinh_mot(ten, _phong(fn, b), n, (tcb[0] * b, tcb[1] * b), logic, mau, ghi, chuong=2, hoat_canh=hc, fps=fps, them=them)
        out.append((f"quai/c2_{ten}.png", to, 1))
        if ten == "ho_ly":
            hop_ho_ly = hop
    to, _ = KQU._sinh_mot("ho_ly_gia", _phong(ho_ly_gia, PHONG_THEM["ho_ly_gia"]), 5, (0.0, -8.0 * PHONG_THEM["ho_ly_gia"]), dict(tam=[8, 9], khung=[16, 16], neo_ban=QUAI_C2[3][4]["neo_ban"]),
                          ("muc", "trang"),
                          "BÓNG GIẢ của Hồ Ly (03 §2.2: máu 1, không bắn, sống 4 s; trúng đòn thì tan + nổ 3 viên lửa cáo loại B): cùng cỡ khung, "
                          "tam_px, khung 0–4 như quai/c2_ho_ly.png nhưng chóp đuôi chỉ là chổi giấy, KHÔNG có lửa cáo",
                          chuong=2, hoat_canh={"di": [0, 1, 2, 3], "ra_don": [4]}, fps={"di": 8}, them={"bong_gia_cua": "ho_ly", "ti_hinh_them": PHONG_THEM["ho_ly_gia"]},
                          hop_co_dinh=hop_ho_ly)
    out.append(("quai/c2_ho_ly_gia.png", to, 1))
    return out


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
