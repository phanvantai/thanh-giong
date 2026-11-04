#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Lạc Long Quân HD kiểu khắc gỗ (luồng D) → assets/nhan_vat/long_quan.png + nhan_vat/vu_khi_tay.png
(+ 1.1: nhan_vat/au_co.png cùng xương + dan/long_vu.png — `python3 kg_nhan_vat.py --au-co` chỉ sinh hai tờ này;
 + 1.2: nhan_vat/thanh_giong.png cùng xương + nhan_vat/ngua_sat.png — `python3 kg_nhan_vat.py --thanh-giong`).

Hình theo mã mẫu `bao-cao/phong-cach/khac-go-muc/sinh/nhan_vat.py` (đã duyệt), tham số hoá xương để ra đủ 24 khung (06 §3.1):
mỗi hướng (xuống = nhìn mặt, lên = quay lưng) đứng 2, chạy 4, ném 3, trúng 1; chết 4. Lật ngang cho trái/phải (view).
Chữ ký: **mũ lông chim Lạc cao** (5 lông, ngọn nghệ, gân đục trắng), **mắt khắc chừa trắng** (hốc mực, lòng mắt giấy, con ngươi mực,
mày là một vết dao), áo choàng lông chàm, khố son răng cưa, da giấy trần xăm xoắn, vòng cổ/vòng tay đồng nghệ.
Phe ta = chàm + nghệ (HUONG §4). Giáo/lao vẽ riêng (`vu_khi_tay.png`), ghép ở `neo_tay_px`.

Chơi thử lượt 2 (19/10): "nhân vật ~1,5 ô, mockup ~2,5 ô" → hình vẽ to LQ_TI = 1,4 lần (k = 4 × 1,4 px/đơn vị hình), hitbox GIỮ
nguyên (bán kính 4 logic, tâm ngực). Khung 312 × 312 px (78 logic, hình ×1,6 từ lượt 3). Chân ở y = 298 px; tâm hitbox (ngực) ở (156, 218).
"""
from __future__ import annotations

import math
import sys

import numpy as np

import chung
import kg_khung as KK
from kg_hinh import Hinh
from kg_khac import Bien, K, cung, la_long, muot, net_poly, tron, xoan
from kg_mau import CHAM, GIAY, MUC, NGHE, SON, TRANG

LQ_TI = 1.6                      # hình to 1,6 lần (lượt 2: 1,4; lượt 3 "nhỏ hơn mockup ~15–30%" → +14%) — hitbox giữ
KH = K * LQ_TI                   # px / đơn vị hình
W = H = 312
GOC_X, CHAN_Y = 156, 298         # px: gốc toạ độ cục bộ (giữa hai chân, mặt đất)
NGUC_Y = -12.5                   # đơn vị hình: ngực trên chân (= tâm hitbox)
TAM_PX = [GOC_X, int(CHAN_Y + NGUC_Y * KH)]   # [156, 218]
VIEN = 0.9


# ---------------------------------------------------------------- bộ phận (toạ độ logic, chân ở gốc)

def _long_vu(H: Hinh, goc_list, gx, gy, mau_ngon=NGHE, rong=3.4, uon=0.18, lech=0.0):
    """Mũ lông chim Lạc: mỗi lông là khối mực thuôn, ngọn nghệ, gân đục trắng. lech = độ nghiêng cả chùm (độ)."""
    for deg, L in goc_list:
        a = math.radians(deg + lech)
        s = 1 if deg > -90 else -1 if deg < -90 else 0
        pts = [(gx + math.cos(a + uon * t * s) * L * t, gy + math.sin(a + uon * t * s) * L * t)
               for t in [j / 8 for j in range(9)]]
        H.khoi(net_poly(pts, 0, wfn=lambda t: la_long(t, rong)))
        H.phan(net_poly(pts[5:], 0, wfn=lambda t: la_long(0.62 + t * 0.38, rong) * 0.92), mau_ngon, vien=0.55)
        H.khac(pts[1:6], 0.55, 0.35, het=True)


def _ao_choang(H: Hinh, ox, oy, sau=False, gio=0.0):
    """Áo choàng lông chàm; gio = độ bay (−1..1) theo nhịp chạy."""
    top = -16.6 + oy
    bot = (-5.8 if not sau else -4.8) + oy
    pts = [(-5.6 + ox, top), (5.6 + ox, top)]
    n = 7
    for i in range(n + 1):
        t = i / n
        x = 9.6 - 19.2 * t + ox + gio * (0.6 + t * 0.8)          # vạt áo bay ngược chiều chạy
        y = bot - (0 if i % 2 == 0 else 2.0) + 0.6 * math.sin(t * 3.14) - abs(gio) * 0.8 * (1 if i in (0, n) else 0)
        pts.append((x, y))
    H.phan(pts, CHAM, muot_n=3)
    H.gach(pts, khoang=1.05, day=0.45, tu=0.62)
    for i in range(0, n + 1, 2):
        t = i / n
        x = 9.6 - 19.2 * t
        H.net([(x * 0.35 + ox, top + 1.2), (x * 0.8 + ox + gio * 0.6, bot - 2.5), (x + ox + gio * (0.6 + t * 0.8), bot + 0.2)],
              0.55, 0.25, muot_n=4)
    if sau:
        # lưng áo: hàng răng cưa đục trắng (hoa văn Đông Sơn) + đường viền vai
        for i in range(6):
            x = -6.5 + i * 2.6 + ox
            H.khac_poly([(x, -12.5 + oy), (x + 2.2, -12.5 + oy), (x + 1.1, -14.4 + oy)], het=True)
        H.net([(-7.6 + ox, -12.2 + oy), (7.6 + ox, -12.2 + oy)], 0.6)


def _mat(H: Hinh, cx, cy, kieu="mo", nhin=0.0):
    """Mắt KHẮC CHỪA TRẮNG: hốc mực hình lá → đục lòng mắt lộ giấy → con ngươi mực; mày một vết dao xếch."""
    for s in (-1, 1):
        ex, ey = cx + s * 2.15, cy + 1.05
        if kieu == "nham":   # trúng đòn: mắt nhắm vết dao chữ ">" "<"
            H.net([(ex - s * 1.3, ey - 0.9), (ex + s * 0.5, ey), (ex - s * 1.3, ey + 0.9)], 0.62, 0.5)
        else:
            hoc = [(ex - 1.75, ey + 0.1), (ex - 0.6, ey - 1.0), (ex + 0.9, ey - 0.95), (ex + 1.8, ey - 0.15),
                   (ex + 0.8, ey + 0.95), (ex - 0.7, ey + 0.9)]
            H.khoi(muot(hoc, 3, kin=True))
            long = [(ex - 1.15, ey + 0.05), (ex - 0.4, ey - 0.55), (ex + 0.75, ey - 0.5), (ex + 1.2, ey - 0.05),
                    (ex + 0.55, ey + 0.5), (ex - 0.5, ey + 0.45)]
            H.khac_poly(muot(long, 3, kin=True), het=True)
            r = 0.52 if kieu == "mo" else 0.62
            H.khoi(tron(ex + nhin + s * 0.08, ey - 0.02, r, r * 1.05, n=10))
        # mày: một vết dao sắc, xếch lên ngoài (quyết đoán)
        # đầu trong (gần sống mũi) thấp, đầu ngoài cao → ánh nhìn quyết đoán; "gat" (ra đòn) cau mạnh hơn
        H.net([(ex - s * 1.5, ey - 1.25 + (0.3 if kieu == "gat" else 0)), (ex + s * 1.8, ey - 2.05 - (0.3 if kieu == "gat" else 0))],
              0.95, 0.45)


def _dau_truoc(H: Hinh, ox, oy, nghieng=0.0, mat="mo", mieng="ngam"):
    cx, cy = ox, -20.8 + oy
    mat_poly = muot([(cx + math.cos(a) * 5.1, cy + math.sin(a) * 5.0) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True)
    H.phan(mat_poly, None)
    H.gach(mat_poly, khoang=1.0, day=0.42, tu=0.74)
    # tóc: mũ tóc mực che trán + hai lọn tóc dài hai bên má
    toc = cung(cx, cy, 5.5, math.radians(186), math.radians(354), 16)
    toc += [(cx + 4.6, cy - 0.5), (cx + 2.0, cy - 2.4), (cx, cy - 1.6), (cx - 2.0, cy - 2.4), (cx - 4.6, cy - 0.5)]
    H.khoi(muot(toc, 3, kin=True))
    H.net([(cx - 4.9, cy - 1.0), (cx - 5.6, cy + 2.5), (cx - 5.0, cy + 5.0)], 1.3, 0.3, muot_n=4)
    H.net([(cx + 4.9, cy - 1.0), (cx + 5.6, cy + 2.5), (cx + 5.0, cy + 5.0)], 1.3, 0.3, muot_n=4)
    # búi tóc + băng trán đồng (nghệ) có răng cưa đục
    H.khoi(muot([(cx + math.cos(a) * 2.3, cy - 6.0 + math.sin(a) * 2.0) for a in [i / 10 * 6.283 for i in range(10)]], 3, kin=True))
    H.phan(net_poly([(cx - 5.3, cy - 1.9), (cx, cy - 3.0), (cx + 5.3, cy - 1.9)], 1.25, muot_n=4), NGHE, vien=0.5)
    for i in range(5):
        x = cx - 3.2 + i * 1.6
        y = cy - 2.55 - 0.35 * (1 - abs(i - 2) / 2)
        H.khac_poly([(x - 0.42, y + 0.35), (x + 0.42, y + 0.35), (x, y - 0.35)], het=False)
    _mat(H, cx, cy, mat, nhin=0.0)
    # chấm son giữa trán (hình xăm Lạc Việt)
    H.phan(tron(cx, cy - 0.85, 0.42, n=8), SON, vien=0.0)
    if mieng == "het":     # thét khi ném: miệng mở mực, lưỡi son
        H.khoi(muot([(cx - 1.0, cy + 3.4), (cx + 1.0, cy + 3.4), (cx + 0.8, cy + 4.6), (cx - 0.8, cy + 4.6)], 2, kin=True))
        H.phan([(cx - 0.55, cy + 4.0), (cx + 0.55, cy + 4.0), (cx, cy + 4.45)], SON, vien=0.0)
    elif mieng == "meo":   # trúng: miệng méo
        H.net([(cx - 1.1, cy + 4.1), (cx - 0.2, cy + 3.6), (cx + 1.0, cy + 4.2)], 0.45)
    else:
        H.net([(cx - 0.9, cy + 3.8), (cx + 0.9, cy + 3.8)], 0.45)


def _dau_sau(H: Hinh, ox, oy):
    cx, cy = ox, -20.8 + oy
    H.khoi(muot([(cx + math.cos(a) * 5.3, cy + math.sin(a) * 5.1) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True))
    H.khoi(muot([(cx + math.cos(a) * 2.4, cy - 5.6 + math.sin(a) * 2.1) for a in [i / 10 * 6.283 for i in range(10)]], 3, kin=True))
    H.phan(net_poly([(cx - 5.4, cy - 1.4), (cx, cy - 0.6), (cx + 5.4, cy - 1.4)], 1.3, muot_n=4), NGHE, vien=0.5)
    for dx in (-2.6, 0.0, 2.6):
        H.khac([(cx + dx * 0.6, cy + 1.2), (cx + dx, cy + 3.6)], 0.45, 0.2, het=True)
    # dây buộc băng trán thả sau gáy (son)
    H.phan(net_poly([(cx + 0.4, cy - 0.8), (cx + 1.6, cy + 2.6), (cx + 1.2, cy + 5.2)], 0.9, 0.5, muot_n=3), SON, vien=0.4)


def _tay(H: Hinh, pts, rong=2.5, vong_dong=None, nam=True):
    tp = net_poly(pts, rong, rong * 0.85, muot_n=4)
    H.phan(tp, None)
    H.gach(tp, khoang=1.0, day=0.4, tu=0.52)
    e = pts[-1]
    r = 1.35 if nam else 1.15
    H.phan(muot(tron(e[0], e[1], r, n=8), 3, kin=True), None, vien=0.7)
    if not nam:   # bàn tay xoè: 3 ngón vết mực
        a, b = pts[-2], pts[-1]
        ux, uy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(ux, uy) or 1
        ux, uy = ux / L, uy / L
        for o in (-0.7, 0.0, 0.7):
            H.net([(e[0] + ux * 0.9 - uy * o, e[1] + uy * 0.9 + ux * o), (e[0] + ux * 2.0 - uy * o * 1.4, e[1] + uy * 2.0 + ux * o * 1.4)],
                  0.55, 0.3)
    if vong_dong is not None:
        a, b = pts[-2], pts[-1]
        x, y = a[0] + (b[0] - a[0]) * vong_dong, a[1] + (b[1] - a[1]) * vong_dong
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L * 1.6, dx / L * 1.6
        H.phan(net_poly([(x - nx, y - ny), (x + nx, y + ny)], 1.25), NGHE, vien=0.45)
    a, b = pts[0], pts[1]
    H.net(xoan((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.9, 1.4, 16), 0.32)


def _chan(H: Hinh, oy, trai, phai, goi_trai=None, goi_phai=None):
    for (fx, fy), g in ((trai, goi_trai), (phai, goi_phai)):
        hx = -2.3 if fx < 0 else 2.3
        hip = (hx, -7.8 + oy)
        knee = g or ((hip[0] + fx) / 2, (hip[1] + fy) / 2 - 0.5)
        lp = net_poly([hip, knee, (fx, fy - 1.0)], 2.7, 2.1, muot_n=3)
        H.phan(lp, None, vien=0.8)
        H.gach(lp, khoang=1.0, day=0.42, tu=0.5)
        H.net([(knee[0] - 1.3, knee[1] + 1.4), (knee[0] + 1.3, knee[1] + 1.4)], 0.5)
        H.khoi(muot([(fx + math.cos(a) * 2.0 + (0.5 if fx > 0 else -0.5), fy - 0.8 + math.sin(a) * 1.05)
                     for a in [i / 8 * 6.283 for i in range(8)]], 3, kin=True))


def _than_truoc(H: Hinh, ox, oy):
    q = [(-5.0 + ox, -16.2 + oy), (5.0 + ox, -16.2 + oy), (4.3 + ox * 0.5, -9.0 + oy), (-4.3 + ox * 0.5, -9.0 + oy)]
    H.phan(q, None)
    H.gach(q, khoang=1.0, day=0.42, tu=0.5)
    H.net(xoan(-2.0 + ox, -12.9 + oy, 1.6, 1.6, 22), 0.42)
    H.net(xoan(2.0 + ox, -12.9 + oy, 1.6, 1.6, 22, chieu=-1), 0.42)
    kho = [(-4.4 + ox * 0.5, -9.4 + oy), (4.4 + ox * 0.5, -9.4 + oy), (2.7, -3.2 + oy), (0, -2.3 + oy), (-2.7, -3.2 + oy)]
    H.phan(kho, SON)
    H.gach(kho, khoang=1.0, day=0.4, tu=0.55)
    for i in range(4):
        x = -2.2 + i * 1.45
        yb = -4.6 + abs(i - 1.5) * 0.25 + oy
        H.khac_poly([(x - 0.55, yb), (x + 0.55, yb), (x, yb - 1.1)], het=True)
    H.net([(-4.8 + ox * 0.5, -9.4 + oy), (4.8 + ox * 0.5, -9.4 + oy)], 1.5)
    for x in (-2.8, 0, 2.8):
        H.sang([(x - 0.45 + ox * 0.5, -9.4 + oy), (x + 0.45 + ox * 0.5, -9.4 + oy)], 0.8, mau=NGHE)
    H.phan(net_poly([(-3.6 + ox, -16.2 + oy), (-1.8 + ox, -15.0 + oy), (ox, -14.6 + oy), (1.8 + ox, -15.0 + oy), (3.6 + ox, -16.2 + oy)],
                    1.15, muot_n=4), NGHE, vien=0.45)


# ---------------------------------------------------------------- tư thế

def _p(pts, ox, oy):
    return [(x + ox, y + oy) for x, y in pts]


TU_THE: dict[str, dict] = {}


def _tt(ten, **kw):
    d = dict(huong="xuong", ox=0.0, oy=0.0, ct=(-2.4, 0.0), cp=(2.4, 0.0), gt=None, gp=None,
             tt=[(-5.0, -15.2), (-6.6, -11.8), (-6.9, -8.4)], tp=[(5.0, -15.2), (7.9, -12.6), (8.6, -15.6)],
             lech=0.0, gio=0.0, mat="mo", mieng="ngam", nam_t=True, nam_p=True)
    d.update(kw)
    TU_THE[ten] = d


# --- nhìn xuống (mặt)
_tt("dung_x0")
_tt("dung_x1", oy=0.55, lech=2.0, tt=[(-5.0, -15.2), (-6.7, -11.6), (-7.0, -8.2)], tp=[(5.0, -15.2), (7.9, -12.4), (8.6, -15.3)])
for i, (ct, cp, gt, gp, sw, gio) in enumerate([
        ((-3.4, 0.0), (3.0, -3.6), None, (3.6, -6.6), 1.0, 0.9),
        ((-2.6, -0.9), (2.5, -0.2), None, None, 0.35, 0.25),
        ((-3.0, -3.6), (3.4, 0.0), (-3.6, -6.6), None, -1.0, -0.9),
        ((-2.5, -0.2), (2.6, -0.9), None, None, -0.35, -0.25)]):
    _tt(f"chay_x{i}", ct=ct, cp=cp, gt=gt, gp=gp, gio=gio, lech=sw * 3.0, oy=-0.35 if i % 2 == 0 else 0.0,
        tt=[(-5.0, -15.2), (-6.9 - sw * 0.5, -11.8 - sw * 1.4), (-7.0 - sw * 0.9, -8.4 - sw * 3.2)],
        tp=[(5.0, -15.2), (7.9, -12.6 + sw * 0.5), (8.6, -15.6 + sw * 0.9)])
_tt("nem_x0", ct=(-4.6, 0.2), cp=(3.6, -0.2), gt=(-4.4, -4.2), gp=(2.8, -4.0), lech=-6.0, gio=-0.4,
    tt=[(-5.0, -15.4), (-8.6, -15.2), (-12.0, -16.8)], tp=[(5.0, -15.4), (8.4, -18.6), (6.6, -23.2)], mat="gat", nam_t=False)
_tt("nem_x1", ct=(-3.8, 0.2), cp=(4.2, -0.2), gt=(-3.6, -4.4), gp=(4.6, -4.2), oy=0.6, lech=5.0, gio=0.5,
    tt=[(-5.0, -15.0), (-8.2, -13.0), (-10.2, -11.6)], tp=[(5.0, -15.0), (8.8, -14.2), (12.4, -12.6)], mat="gat", mieng="het",
    nam_p=False)
_tt("nem_x2", ct=(-3.0, 0.1), cp=(3.6, -0.1), oy=0.3, lech=2.0, gio=0.2,
    tt=[(-5.0, -15.1), (-7.4, -12.2), (-7.6, -9.0)], tp=[(5.0, -15.1), (5.6, -11.4), (2.6, -9.6)], mat="gat")
_tt("trung_x", ct=(-3.4, 0.0), cp=(3.0, -0.6), oy=-0.8, ox=-0.6, lech=-11.0, gio=-0.9, mat="nham", mieng="meo",
    tt=[(-5.0, -15.6), (-8.8, -16.4), (-11.2, -18.6)], tp=[(5.0, -15.6), (8.8, -16.0), (10.8, -18.8)], nam_t=False, nam_p=False)
_tt("chet_x", ct=(-2.8, 0.0), cp=(2.6, -0.2), mat="nham", mieng="meo", lech=-14.0, gio=-0.6,
    tt=[(-5.0, -15.4), (-8.4, -14.0), (-10.6, -15.4)], tp=[(5.0, -15.4), (8.4, -14.2), (10.8, -15.0)], nam_t=False, nam_p=False)
# --- nhìn lên (lưng)
_tt("dung_l0", huong="len", tt=[(-5.2, -15.6), (-7.4, -12.6), (-8.0, -9.4)], tp=[(5.2, -15.6), (7.9, -12.8), (8.6, -15.6)])
_tt("dung_l1", huong="len", oy=0.55, lech=2.0, tt=[(-5.2, -15.6), (-7.5, -12.4), (-8.1, -9.2)],
    tp=[(5.2, -15.6), (7.9, -12.6), (8.6, -15.3)])
for i, (ct, cp, gt, gp, sw, gio) in enumerate([
        ((-3.4, 0.0), (3.0, -3.6), None, (3.6, -6.6), 1.0, 0.9),
        ((-2.6, -0.9), (2.5, -0.2), None, None, 0.35, 0.25),
        ((-3.0, -3.6), (3.4, 0.0), (-3.6, -6.6), None, -1.0, -0.9),
        ((-2.5, -0.2), (2.6, -0.9), None, None, -0.35, -0.25)]):
    _tt(f"chay_l{i}", huong="len", ct=ct, cp=cp, gt=gt, gp=gp, gio=gio, lech=sw * 3.0, oy=-0.35 if i % 2 == 0 else 0.0,
        tt=[(-5.2, -15.6), (-7.5 - sw * 0.5, -12.6 - sw * 1.4), (-8.0 - sw * 0.9, -9.4 - sw * 3.2)],
        tp=[(5.2, -15.6), (7.9, -12.8 + sw * 0.5), (8.6, -15.6 + sw * 0.9)])
_tt("nem_l0", huong="len", ct=(-3.4, 0.2), cp=(3.2, -0.6), gt=(-3.3, -4.2), gp=(2.8, -4.4), lech=-4.0, gio=-0.3,
    tt=[(-5.2, -15.6), (-8.0, -13.0), (-8.6, -10.0)], tp=[(5.2, -16.0), (8.4, -20.0), (7.2, -24.6)])
_tt("nem_l1", huong="len", ct=(-3.0, 0.2), cp=(3.6, -0.8), gt=(-3.0, -4.4), gp=(3.4, -4.8), oy=-0.4, lech=4.0, gio=0.4,
    tt=[(-5.2, -15.6), (-8.4, -14.2), (-10.0, -12.4)], tp=[(5.2, -16.2), (6.8, -21.4), (6.2, -27.2)], nam_p=False)
_tt("nem_l2", huong="len", ct=(-2.8, 0.1), cp=(3.0, -0.3), oy=0.2, lech=1.5, gio=0.2,
    tt=[(-5.2, -15.6), (-7.6, -12.8), (-8.2, -9.6)], tp=[(5.2, -15.8), (6.6, -18.6), (4.2, -20.4)])
_tt("trung_l", huong="len", ct=(-3.4, 0.0), cp=(3.0, -0.6), oy=-0.8, ox=0.6, lech=11.0, gio=0.9,
    tt=[(-5.2, -15.8), (-9.0, -16.8), (-11.2, -19.0)], tp=[(5.2, -15.8), (9.0, -16.6), (11.0, -19.2)], nam_t=False, nam_p=False)


def ve_long_quan(tr, cx, cy, k=KH, tt="dung_x0", lat=False, goc=0.0, seed=0):
    """Vẽ Long Quân tư thế `tt` (khoá của TU_THE) với chân ở (cx, cy) px. Trả toạ độ px của bàn tay phải (neo tay)."""
    p = TU_THE[tt]
    T = Bien(cx, cy, k, lat, goc)
    H = Hinh(T, vien=VIEN, seed=seed)
    ox, oy = p["ox"], p["oy"]
    long_x, long_y = ox, -25.5 + oy
    lv_truoc = [(-138, 11.5), (-114, 13.5), (-90, 15.0), (-66, 13.5), (-42, 11.5)]
    if p["huong"] == "xuong":
        _long_vu(H, lv_truoc, long_x, long_y, lech=p["lech"])
        _ao_choang(H, ox, oy, gio=p["gio"])
        _chan(H, oy, p["ct"], p["cp"], p["gt"], p["gp"])
        _than_truoc(H, ox, oy)
        _tay(H, _p(p["tt"], ox, oy), vong_dong=0.55, nam=p["nam_t"])
        _tay(H, _p(p["tp"], ox, oy), vong_dong=0.45, nam=p["nam_p"])
        _dau_truoc(H, ox, oy, mat=p["mat"], mieng=p["mieng"])
    else:
        _chan(H, oy, p["ct"], p["cp"], p["gt"], p["gp"])
        H.phan([(-4.4 + ox, -9.6 + oy), (4.4 + ox, -9.6 + oy), (3.6, -5.2 + oy), (-3.6, -5.2 + oy)], SON)
        _ao_choang(H, ox, oy, sau=True, gio=p["gio"])
        _tay(H, _p(p["tt"], ox, oy), vong_dong=0.55, nam=p["nam_t"])
        _tay(H, _p(p["tp"], ox, oy), vong_dong=0.55, nam=p["nam_p"])
        _dau_sau(H, ox, oy)
        _long_vu(H, [(-140, 10.5), (-115, 12.5), (-90, 14.0), (-65, 12.5), (-40, 10.5)], long_x, -24.0 + oy, lech=p["lech"])
    H.in_len(tr)
    hand = p["tp"][-1]
    return T((hand[0] + ox, hand[1] + oy))


# ---------------------------------------------------------------- tờ hình

# Thứ tự khung giữ đúng tờ cũ để luồng F không phải đổi chỉ số; tờ xếp LQ_COT cột (khung 312 px: 6 × 312 = 1872 ≤ 2048, 4 hàng).
LQ_COT = 6
THU_TU = (["dung_x0", "dung_x1", "chay_x0", "chay_x1", "chay_x2", "chay_x3", "nem_x0", "nem_x1", "nem_x2", "trung_x",
           "dung_l0", "dung_l1", "chay_l0", "chay_l1", "chay_l2", "chay_l3", "nem_l0", "nem_l1", "nem_l2", "trung_l"]
          + ["chet0", "chet1", "chet2", "chet3"])
CHET = [("trung_x", 0.30, 0.0), ("trung_x", 0.95, 0.0), ("trung_x", 1.42, 0.0), ("chet_x", 1.57, 1.0)]


def _khung_chet(i: int) -> np.ndarray:
    """Khung chết i: xoay cả hình quanh chân (ngã sang phải), rồi dời cho hình sát đất và giữa khung."""
    tt, goc, nam = CHET[i]
    tmp = KK.khung(512, 512, lambda tr: ve_long_quan(tr, 256, 400, tt=tt, goc=goc, seed=20 + i), seed=11)
    x0, y0, x1, y1 = KK.bao(tmp)
    dx = GOC_X - (x0 + x1) // 2 if goc > 0.5 else GOC_X - 256
    dy = (CHAN_Y - 8) - y1 if goc > 0.5 else CHAN_Y - 400

    def ve(tr):
        if nam:   # nằm hẳn: vũng mực loang dưới thân (HUONG §9: chết = mực loang)
            import kg_fx
            kg_fx.muc_loang(tr, GOC_X + 6, CHAN_Y - 42, 42, seed=91, a=0.5, giot=5)
    nen_k = KK.khung(W, H, ve, seed=11)
    out = np.zeros((H, W, 4), np.uint8)
    out[:] = nen_k
    chung.chong_pha(out, tmp, dx, dy)
    return out


def sinh() -> list:
    khung_ds, neo = [], []
    for i, ten in enumerate(THU_TU):
        if ten.startswith("chet"):
            a = _khung_chet(int(ten[-1]))
            neo.append([0, 0])
        else:
            hold = {}

            def ve(tr, ten=ten):
                hold["p"] = ve_long_quan(tr, GOC_X, CHAN_Y, tt=ten, seed=i)
            a = KK.khung(W, H, ve, seed=11)
            hx, hy = hold["p"]
            neo.append([int(round(hx)), int(round(hy))])
        if KK.cham_mep(a):
            print(f"CẢNH BÁO long_quan khung {i} ({ten}) chạm mép {KK.bao(a)}")
            if "--bo-qua-mep" not in sys.argv:
                raise SystemExit(1)
        khung_ds.append(a)
    to = KK.to(khung_ds, LQ_COT)
    rel = "nhan_vat/long_quan.png"
    chung.luu(to, rel)
    info = dict(
        khung=[W, H], khung_px=[W, H], ti_le=KK.TI_LE, cot=LQ_COT, hang=(len(THU_TU) + LQ_COT - 1) // LQ_COT,
        tam_hitbox=TAM_PX, ban_kinh_hitbox=4, chan=[GOC_X, CHAN_Y], lat_ngang_cho_trai_phai=True,
        hoat_canh={"dung_xuong": [0, 1], "chay_xuong": [2, 3, 4, 5], "nem_xuong": [6, 7, 8], "trung_xuong": [9],
                   "dung_len": [10, 11], "chay_len": [12, 13, 14, 15], "nem_len": [16, 17, 18], "trung_len": [19],
                   "chet": [20, 21, 22, 23]},
        fps_goi_y={"dung": 2, "chay": 10, "nem": 16, "chet": 6},
        neo_tay=neo, nhun={"dung": "ve_san", "chay": "thu_tuc"},
        nhun_ghi_chu="Khung chạy KHÔNG vẽ sẵn nhún — view nhún 1 px logic theo nhịp; khung đứng thứ hai (1, 11) đã vẽ sẵn thở.",
        vong_chan={"ban_kinh_px": 60, "ghi_chu": "HUONG §6.4: vòng nghệ dưới chân người chơi — fx/vong_nguoi_choi.png, tâm = chan"},
        ghi_chu=("HD Khắc gỗ (06 §0): texture ×4, đặt Sprite2D.scale = ti_le (0,25), offset = −tam_hitbox (px texture), lọc Linear + mipmap. "
                 "Mọi toạ độ (tam_hitbox, chan, neo_tay) là px texture trong khung 312 × 312 (hình ×1,6, hitbox 4 logic giữ). Chỉ số khung đánh theo hàng (cot 6 — 312 px × 6 ≤ 2048; view đọc cot/hang). "
                 "neo_tay = bàn tay phải để ghép vu_khi_tay (neo_cam). Khung chết không có neo (vũ khí ẩn)."),
    )
    chung.dang_ky(rel, **info)
    vk = sinh_vu_khi()
    vong = sinh_vong_chan()
    ac = sinh_au_co()   # 1.1: Âu Cơ (cùng xương) + dan/long_vu.png
    tg = sinh_thanh_giong()   # 1.2: Thánh Gióng (cùng xương) + nhan_vat/ngua_sat.png
    return [("long_quan.png (24 khung)", to, 1), ("vu_khi_tay.png", vk, 1), ("fx/vong_nguoi_choi.png", vong, 1)] + ac + tg


# ---------------------------------------------------------------- lao đồng cầm tay

VK_W = VK_H = 320
NEO_CAM = [[160, 196], [160, 196]]


def _giao(H: Hinh, p0, p1, tua=True, ho_nam=None):
    """Giáo/lao đồng: cán mực, mũi thoi nghệ có gân đục, tua son. ho_nam = (x, y, r) chừa chỗ nắm tay (không vẽ cán ở đó)."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    if ho_nam is not None:
        hx, hy, r = ho_nam
        t = (hx - p0[0]) * ux + (hy - p0[1]) * uy
        H.net([p0, (p0[0] + ux * (t - r), p0[1] + uy * (t - r))], 1.25)
        H.net([(p0[0] + ux * (t + r), p0[1] + uy * (t + r)), p1], 1.25)
        # quấn dây ở hai mép chỗ nắm
        for s in (-1, 1):
            c = (p0[0] + ux * (t + s * (r + 0.5)), p0[1] + uy * (t + s * (r + 0.5)))
            H.phan(net_poly([(c[0] - ux * 0.45, c[1] - uy * 0.45), (c[0] + ux * 0.45, c[1] + uy * 0.45)], 2.0), SON, vien=0.4)
    else:
        H.net([p0, p1], 1.25)
    tip = (p1[0] + ux * 7.8, p1[1] + uy * 7.8)
    mid = (p1[0] + ux * 2.6, p1[1] + uy * 2.6)
    H.phan([p1, (mid[0] + nx * 2.1, mid[1] + ny * 2.1), tip, (mid[0] - nx * 2.1, mid[1] - ny * 2.1)], NGHE, vien=0.7)
    H.khac([(p1[0] + ux * 0.8, p1[1] + uy * 0.8), (p1[0] + ux * 6.2, p1[1] + uy * 6.2)], 0.5, 0.2)
    if tua:
        b = (p1[0] - ux * 0.6, p1[1] - uy * 0.6)
        H.phan([b, (b[0] + nx * 1.8 - ux * 2.5, b[1] + ny * 1.8 - uy * 2.5), (b[0] - ux * 3.6, b[1] - uy * 3.6),
                (b[0] - nx * 1.8 - ux * 2.5, b[1] - ny * 1.8 - uy * 2.5)], SON, vien=0.5)
    # đuôi cán: chuôi đồng
    H.phan(tron(p0[0], p0[1], 0.9, n=8), NGHE, vien=0.45)


def _no(H: Hinh, p0, p1, ho_nam=(0.0, 0.0, 1.25)):
    """Nỏ đồng Âu Lạc (M2, `no_dong`): báng gỗ mực từ p0 (đuôi báng) tới p1 (đầu nỏ), lẫy đồng nghệ ở chỗ nắm, cánh cung nghệ cong ở đầu
    (vuông góc báng) + dây giấy, tên lắp sẵn mũi nghệ. Chừa chỗ nắm như giáo."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    hx, hy, r = ho_nam
    t = (hx - p0[0]) * ux + (hy - p0[1]) * uy
    P = lambda u, v: (p0[0] + ux * u + nx * v, p0[1] + uy * u + ny * v)
    # cánh cung (sau báng): nghệ dày, mũi cánh mực
    cung_ = [P(L - 1.2, -9.5), P(L + 1.6, -6.0), P(L + 2.6, 0.0), P(L + 1.6, 6.0), P(L - 1.2, 9.5)]
    H.phan(net_poly(muot(cung_, 4), 1.9, 1.9), NGHE, vien=0.65)
    for c in (cung_[0], cung_[-1]):
        H.phan(tron(c[0], c[1], 0.9, n=8), MUC, vien=0.0)
    # dây
    H.net([cung_[0], P(L - 4.5, 0.0), cung_[-1]], 0.45, 0.45)
    # báng (hở chỗ nắm)
    H.khoi(net_poly([P(0, 0), P(t - r, 0)], 2.2, 2.0))
    H.khoi(net_poly([P(t + r, 0), P(L + 0.8, 0)], 2.0, 1.8))
    H.khac([P(t + r + 1.2, -0.3), P(L - 1.0, -0.3)], 0.45, 0.45, het=True)     # rãnh tên đục sáng dọc báng
    # lẫy đồng (trước chỗ nắm) + đuôi báng
    H.phan([P(t + r + 0.4, -1.4), P(t + r + 3.4, -1.6), P(t + r + 3.4, 1.6), P(t + r + 0.4, 1.4)], NGHE, vien=0.55)
    H.phan(tron(*P(0, 0), 1.0, n=8), NGHE, vien=0.45)
    # tên lắp: cán mảnh + mũi nghệ vượt đầu nỏ
    H.net([P(L - 4.5, 0.0), P(L + 4.0, 0.0)], 0.55, 0.55)
    tip = P(L + 7.4, 0.0)
    H.phan([P(L + 3.6, 0), P(L + 4.8, 1.5), tip, P(L + 4.8, -1.5)], NGHE, vien=0.6)


def sinh_vu_khi():
    """vu_khi_tay.png: hàng 0 = lao_dong, hàng 1 = no_dong (M2), hàng 2 = riu_xeo (M3), hàng 3 = long_chau (M4); cột 0 cầm (dựng đứng), cột 1 ném / bắn."""
    gx, gy = NEO_CAM[0]
    ks = []
    for cot, (a, b) in enumerate([((0.0, 16.5), (0.0, -15.5)), ((-6.5, 9.0), (6.0, -10.5))]):
        def ve(tr, a=a, b=b):
            T = Bien(gx, gy, KH)
            H = Hinh(T, vien=VIEN, seed=40 + cot)
            _giao(H, a, b, ho_nam=(0.0, 0.0, 1.25))
            H.in_len(tr, nen_giay=True)
        k = KK.khung(VK_W, VK_H, ve, seed=13)
        assert not KK.cham_mep(k), "vu_khi_tay chạm mép"
        ks.append(k)
    # nỏ: cầm = dựng chếch (đầu nỏ lên trên), bắn = giương ngang ra trước (+x, lật cùng Long Quân)
    for cot, (a, b) in enumerate([((-1.5, 6.5), (1.2, -11.0)), ((-5.5, 1.5), (11.5, -1.2))]):
        def ve(tr, a=a, b=b):
            T = Bien(gx, gy, KH)
            H = Hinh(T, vien=VIEN, seed=44 + cot)
            _no(H, a, b)
            H.in_len(tr, nen_giay=True)
        k = KK.khung(VK_W, VK_H, ve, seed=14)
        assert not KK.cham_mep(k), "vu_khi_tay (nỏ) chạm mép"
        ks.append(k)
    # rìu xéo (M3, kg_riu — cùng hình đạn bay / Lò Đúc): cầm = cán dựng lưỡi trước, ném = vung chéo qua vai. Hàng thêm CUỐI (hàng 0–1 giữ nguyên)
    import kg_riu
    for cot in range(2):
        def ve(tr, cot=cot):
            T = Bien(gx, gy, KH)
            H = Hinh(T, vien=VIEN, seed=48 + cot)
            kg_riu.ve_tay(H, cot)
            H.in_len(tr, nen_giay=True)
        k = KK.khung(VK_W, VK_H, ve, seed=15)
        assert not KK.cham_mep(k), "vu_khi_tay (rìu) chạm mép"
        ks.append(k)
    # Long Châu (M4, kg_long_chau — cùng hình đạn bay / Lò Đúc): cầm = vuốt dựng ôm ngọc, ném = vuốt đẩy tới (ngọc đã rời móng). Hàng thêm CUỐI
    import kg_long_chau
    for cot in range(2):
        def ve(tr, cot=cot):
            T = Bien(gx, gy, KH)
            H = Hinh(T, vien=VIEN, seed=52 + cot)
            kg_long_chau.ve_tay(H, cot)
            H.in_len(tr, nen_giay=True)
        k = KK.khung(VK_W, VK_H, ve, seed=16)
        assert not KK.cham_mep(k), "vu_khi_tay (Long Châu) chạm mép"
        ks.append(k)
    to = KK.to(ks, 2)
    rel = "nhan_vat/vu_khi_tay.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, khung=[VK_W, VK_H], khung_px=[VK_W, VK_H], ti_le=KK.TI_LE, cot=2, hang=4, vu_khi=["lao_dong", "no_dong", "riu_xeo", "long_chau"],
                  cot_ten=["cam", "nem"], neo_cam=NEO_CAM,
                  dung_theo_khung_long_quan={"cam": "dung, chay, trung", "nem": "nem khung 0 (gồng)", "an": "nem khung 1–2, chet"},
                  ghi_chu=("chỉ số khung = hàng × 2 + cột (hàng = chỉ số trong vu_khi: 0 lao_dong, 1 no_dong, 2 riu_xeo, 3 long_chau); neo_cam[cột] (px texture) đặt trùng neo_tay[khung] của Long Quân; "
                           "lật ngang cùng Long Quân; scale = ti_le. Cán để hở đúng chỗ nắm (bàn tay Long Quân lộ ra như đang nắm)."))
    return to


def sinh_vong_chan():
    """fx/vong_nguoi_choi.png — ĐẾ GIẤY sáng + vòng nghệ dưới chân + 4 hạt thoi (HUONG §6.4: tìm ra nhân vật trong 0,2 s). Không quầng sáng.
    Đế giấy (GĐMT lượt 3 T5: "người chơi lẫn vào đá sọc / vách mực"): elip giấy điệp đặc trong lòng vòng, mép sần — như chừa trắng
    ván khắc dưới chân, tách hình bóng Long Quân khỏi nền mực. Không gradient."""
    w, h = 176, 76
    cx, cy = 88, 38
    r = 10.5 * K * 1.43          # vòng to theo hình (×1,43: hình ×1,6)

    def ve(tr):
        # đế giấy: elip đặc giấy điệp (trắng ngà) alpha 0,9, chồng dưới mọi nét
        tr.mau(lambda v: v.elip(cx, cy, r - 1.5 * K - 1.0, r * 0.36 - 1.5 * K - 1.0), (0, 0, w, h), GIAY, a=0.9, lech=(0, 0))
        def g(v):
            v.elip(cx, cy, r, r * 0.36)
            v.elip(cx, cy, r - 1.5 * K, r * 0.36 - 1.5 * K, 0)
        tr.muc(lambda v: (v.elip(cx, cy, r + 2.5, r * 0.36 + 2.5), v.elip(cx, cy, r - 1.5 * K - 2.5, r * 0.36 - 1.5 * K - 2.5, 0)),
               (0, 0, w, h), a=0.9, lo=0.2)
        tr.mau(g, (0, 0, w, h), NGHE, a=1.0, lech=(0, 0))

        def hh(v):
            for i in range(4):
                a = i / 4 * 6.2832 + 0.785
                x, y = cx + math.cos(a) * r, cy + math.sin(a) * r * 0.36
                v.poly([(x - 2.4 * K, y), (x, y - 1.3 * K), (x + 2.4 * K, y), (x, y + 1.3 * K)])
        m, x0, y0 = tr.mat_na(lambda v: hh(v), (0, 0, w, h))
        from scipy import ndimage
        import numpy as np
        mm = np.clip(ndimage.grey_dilation(m, size=(5, 5)), 0, 1)
        tr.phu(mm, x0, y0, MUC, 1.0)
        tr.phu(m, x0, y0, NGHE, 1.0)
    a = KK.khung(w, h, ve, seed=17)
    rel = "fx/vong_nguoi_choi.png"
    chung.luu(a, rel)
    chung.dang_ky(rel, khung=[w, h], khung_px=[w, h], ti_le=KK.TI_LE, cot=1, hang=1, tam_px=[cx, cy],
                  ghi_chu="Vòng chân người chơi (HUONG §6.4): đặt tâm tam_px trùng `chan` của Long Quân, vẽ dưới nhân vật, trên nền. Không xoay.")
    return a


# ================================================================ ÂU CƠ (1.1 Bọc trăm trứng, docs/10 §4 #9, §7 — luồng B)
# Cùng xương 24 khung với Long Quân (TU_THE: chân, tay, nhún, hướng) + 2 khung "Áo Lông Tiên" (áo lông xoè). Luật hình (docs/10 §4 #9, #13):
#   - ÁO LÔNG CHIM ĐÔNG SƠN che kín từ cổ tới mắt cá (vạt thẳng, không xẻ, không bó eo) — không gợi dục hoá, KHÔNG áo tứ thân.
#   - "Cánh" = vạt áo lông chim XOÈ ra theo hai tay (lông vũ dài chàm, ngọn nghệ, gân khắc) — không cánh bướm / cánh chuồn kiểu tiên phương Tây.
#   - Tóc dài búi cao, trâm đồng nghệ + ba lông chim Lạc ngắn (dòng tiên — chim), hoa tai đồng. Phe ta = chàm + nghệ.


def _toc_dai_sau(H: Hinh, ox, oy, gio=0.0, dai=1.0):
    """Tóc dài xoã sau lưng (vẽ TRƯỚC thân khi nhìn mặt: lộ hai bên vai), mực đặc, đuôi tóc bay nhẹ theo nhịp chạy. `dai` < 1: nhìn lưng —
    tóc gọn hơn, thu hẹp về một suối tóc giữa lưng để vẫn thấy áo lông."""
    cx, cy = ox, -20.8 + oy
    w = 1.0 if dai >= 1.0 else 0.62
    pts = [(cx - 5.4, cy - 1.0), (cx + 5.4, cy - 1.0), (cx + 6.4 * w, cy + 6.0 * dai), (cx + 5.6 * w + gio * 0.6, cy + 12.0 * dai),
           (cx + 2.0 * w + gio, cy + 14.2 * dai), (cx - 2.0 * w + gio, cy + 14.2 * dai), (cx - 5.6 * w + gio * 0.6, cy + 12.0 * dai),
           (cx - 6.4 * w, cy + 6.0 * dai)]
    H.khoi(muot(pts, 3, kin=True))
    for dx in (-3.6, 0.0, 3.6):
        H.khac([(cx + dx * 0.8 * w, cy + 5.0 * dai), (cx + dx * w + gio * 0.5, cy + 12.6 * dai)], 0.4, 0.15, het=True)


def _bui_toc(H: Hinh, cx, cy, lech=0.0):
    """Búi tóc cao + trâm đồng nghệ + ba lông chim Lạc ngắn (ngọn nghệ, gân đục) — nhỏ hơn mũ lông của Long Quân."""
    H.khoi(muot([(cx + math.cos(a) * 2.8, cy - 6.6 + math.sin(a) * 2.4) for a in [i / 10 * 6.283 for i in range(10)]], 3, kin=True))
    H.phan(net_poly([(cx - 3.8, cy - 7.4), (cx + 3.8, cy - 6.0)], 0.75), NGHE, vien=0.45)
    H.phan(tron(cx + 3.9, cy - 6.0, 0.8, n=8), NGHE, vien=0.4)
    _long_vu(H, [(-118, 6.8), (-90, 8.2), (-62, 6.8)], cx, cy - 8.4, rong=2.6, lech=lech)


def _dau_au_co(H: Hinh, ox, oy, mat="mo", mieng="ngam", lech=0.0):
    cx, cy = ox, -20.8 + oy
    mat_poly = muot([(cx + math.cos(a) * 4.9, cy + math.sin(a) * 5.1) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True)
    H.phan(mat_poly, None)
    H.gach(mat_poly, khoang=1.0, day=0.4, tu=0.78)
    # tóc rẽ ngôi giữa, ôm trán thành hai vạt mềm
    toc = cung(cx, cy, 5.4, math.radians(186), math.radians(354), 16)
    toc += [(cx + 4.9, cy + 0.4), (cx + 3.4, cy - 2.2), (cx + 0.4, cy - 3.0), (cx, cy - 2.4), (cx - 0.4, cy - 3.0), (cx - 3.4, cy - 2.2),
            (cx - 4.9, cy + 0.4)]
    H.khoi(muot(toc, 3, kin=True))
    _bui_toc(H, cx, cy, lech=lech)
    # mắt: dùng mắt khắc chừa trắng của Long Quân nhưng mày cong hiền (không xếch)
    for s in (-1, 1):
        ex, ey = cx + s * 2.1, cy + 1.05
        if mat == "nham":
            H.net([(ex - 1.2, ey + 0.1), (ex, ey + 0.7), (ex + 1.2, ey + 0.1)], 0.55, 0.45)
        else:
            hoc = [(ex - 1.7, ey + 0.1), (ex - 0.6, ey - 0.9), (ex + 0.9, ey - 0.85), (ex + 1.75, ey - 0.1),
                   (ex + 0.8, ey + 0.85), (ex - 0.7, ey + 0.8)]
            H.khoi(muot(hoc, 3, kin=True))
            H.khac_poly(muot([(ex - 1.1, ey + 0.05), (ex - 0.4, ey - 0.5), (ex + 0.75, ey - 0.45), (ex + 1.15, ey),
                              (ex + 0.55, ey + 0.45), (ex - 0.5, ey + 0.4)], 3, kin=True), het=True)
            H.khoi(tron(ex + s * 0.08, ey - 0.02, 0.5, 0.52, n=10))
        H.net(cung(ex, ey - 0.4, 1.7, math.radians(205), math.radians(335), 6), 0.6, 0.35)
    # hoa tai đồng
    for s in (-1, 1):
        H.phan(tron(cx + s * 5.0, cy + 2.4, 0.75, n=8), NGHE, vien=0.4)
    if mieng == "meo":
        H.net([(cx - 1.0, cy + 4.0), (cx - 0.1, cy + 3.6), (cx + 0.9, cy + 4.1)], 0.45)
    elif mieng == "het":
        H.khoi(muot([(cx - 0.8, cy + 3.5), (cx + 0.8, cy + 3.5), (cx + 0.6, cy + 4.4), (cx - 0.6, cy + 4.4)], 2, kin=True))
    else:
        H.net(cung(cx, cy + 3.0, 1.0, math.radians(30), math.radians(150), 6), 0.45)


def _dau_au_co_sau(H: Hinh, ox, oy, lech=0.0):
    cx, cy = ox, -20.8 + oy
    H.khoi(muot([(cx + math.cos(a) * 5.3, cy + math.sin(a) * 5.2) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True))
    for dx in (-2.4, 0.0, 2.4):
        H.khac([(cx + dx * 0.5, cy - 2.0), (cx + dx, cy + 3.8)], 0.42, 0.18, het=True)
    _bui_toc(H, cx, cy, lech=lech)


def _vay_long(H: Hinh, x, y, w=1.3, h=1.4):
    """Một vảy lông (chữ V khắc trắng) trên áo."""
    H.khac([(x - w, y - h * 0.4), (x, y + h * 0.6), (x + w, y - h * 0.4)], 0.32, 0.32, het=True)


def _ao_long(H: Hinh, ox, oy, sau=False, gio=0.0):
    """Áo lông chim Đông Sơn: thân chàm thẳng từ cổ tới mắt cá (gấu ở y ≈ −1), hàng vảy lông khắc trắng xếp lớp, cổ áo và gấu viền nghệ
    răng cưa, đai son ngang ngực dưới (không bó). `gio` = vạt bay theo nhịp chạy."""
    top = -16.9 + oy
    bot = -1.0 + oy
    hem = []
    n = 8
    for i in range(n + 1):
        t = i / n
        x = 7.6 - 15.2 * t + ox + gio * (0.4 + 0.6 * t)
        hem.append((x, bot - (0.0 if i % 2 == 0 else 1.3)))
    pts = [(-4.6 + ox, top), (4.6 + ox, top), (6.4 + ox, -10.0 + oy)] + hem + [(-6.4 + ox, -10.0 + oy)]
    H.phan(pts, CHAM, muot_n=2)
    H.gach(pts, khoang=1.05, day=0.45, tu=0.62)
    # vảy lông xếp lớp (5 hàng, so le)
    for r, y in enumerate((-13.6, -11.0, -8.2, -5.4, -2.8)):
        half = 4.4 + (y - top + oy) * 0.16
        k = 4 if r % 2 == 0 else 3
        for i in range(k):
            x = -half * 0.75 + 1.5 * half * (i + 0.5) / k
            _vay_long(H, x + ox + gio * 0.3 * (y + 16.9) / 16.0, y + oy)
    # gấu nghệ
    H.phan(net_poly(muot(hem, 2), 0.9, muot_n=0), NGHE, vien=0.45)
    # đai son ngang ngực dưới
    H.phan(net_poly([(-4.9 + ox, -11.8 + oy), (ox, -11.4 + oy), (4.9 + ox, -11.8 + oy)], 0.9, muot_n=3), SON, vien=0.4)
    if not sau:
        # cổ áo nghệ răng cưa (Đông Sơn) che kín cổ
        col = [(-3.8 + ox, top - 0.2), (-1.8 + ox, top + 1.4), (ox, top + 1.9), (1.8 + ox, top + 1.4), (3.8 + ox, top - 0.2)]
        H.phan(net_poly(col, 1.3, muot_n=4), NGHE, vien=0.5)
        for i in range(5):
            x = -2.6 + i * 1.3 + ox
            H.khac_poly([(x - 0.4, top + 0.9), (x + 0.4, top + 0.9), (x, top + 0.2)], het=False)
    else:
        for i in range(6):
            x = -5.2 + i * 2.1 + ox
            H.khac_poly([(x, -8.0 + oy), (x + 1.8, -8.0 + oy), (x + 0.9, -9.6 + oy)], het=True)


def _tay_ao(H: Hinh, pts, nam=True):
    """Tay áo lông chàm dài tới cổ tay (vảy khắc, cổ tay viền nghệ) + bàn tay giấy."""
    a, e = pts[0], pts[-1]
    sl = net_poly(pts[:-1] + [(pts[-2][0] + (e[0] - pts[-2][0]) * 0.72, pts[-2][1] + (e[1] - pts[-2][1]) * 0.72)], 2.7, 2.3, muot_n=4)
    H.phan(sl, CHAM)
    H.gach(sl, khoang=1.05, day=0.42, tu=0.6)
    for t in (0.3, 0.62):
        p0, p1 = pts[0], pts[1]
        x, y = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
        _vay_long(H, x, y, 0.9, 1.0)
    cuff_a = (pts[-2][0] + (e[0] - pts[-2][0]) * 0.6, pts[-2][1] + (e[1] - pts[-2][1]) * 0.6)
    cuff_b = (pts[-2][0] + (e[0] - pts[-2][0]) * 0.74, pts[-2][1] + (e[1] - pts[-2][1]) * 0.74)
    H.phan(net_poly([cuff_a, cuff_b], 1.4), NGHE, vien=0.4)
    r = 1.25 if nam else 1.1
    H.phan(muot(tron(e[0], e[1], r, n=8), 3, kin=True), None, vien=0.7)


def _ban_chan(H: Hinh, ct, cp):
    """Chỉ hai bàn chân lộ dưới gấu áo (mực), theo vị trí chân của xương Long Quân."""
    for fx, fy in (ct, cp):
        H.khoi(muot([(fx * 0.8 + math.cos(a) * 1.7 + (0.4 if fx > 0 else -0.4), fy - 0.6 + math.sin(a) * 0.95)
                     for a in [i / 8 * 6.283 for i in range(8)]], 3, kin=True))


def _canh_ao_long(H: Hinh, ox, oy, tt, tp, xoe=1.0):
    """Vạt áo lông chim XOÈ theo hai tay (Áo Lông Tiên): mỗi bên một quạt lông vũ dài (chàm, viền mực, ngọn nghệ, gân khắc trắng)
    gắn từ vai dọc cánh tay xuống hông — dáng áo lông chim Đông Sơn dang tay múa, không phải cánh côn trùng."""
    for pts in (tt, tp):
        s = 1 if pts[-1][0] > ox else -1
        vai = (pts[0][0], pts[0][1])
        tay = pts[-1]
        # hai lớp: lông dài (ngoài, rủ xuống-ra như vạt áo dang tay) rồi lông phủ ngắn (trong, sát cánh tay)
        for lop, (n, L0, L1, w) in enumerate(((8, 15.5, 10.5, 3.6), (6, 8.0, 6.0, 2.9))):
            for j in range(n):
                t = j / (n - 1)
                gx = vai[0] + (tay[0] - vai[0]) * (0.15 + 0.85 * t)
                gy = vai[1] + (tay[1] - vai[1]) * (0.15 + 0.85 * t) + 0.6 * lop
                deg = 88 - 70 * t - 10 * lop
                ang = math.radians(deg) if s > 0 else math.radians(180 - deg)
                L = (L0 + (L1 - L0) * t) * xoe
                pl = [(gx + math.cos(ang) * L * u, gy + math.sin(ang) * L * u) for u in [k / 8 for k in range(9)]]
                H.phan(net_poly(pl, 0, wfn=lambda u, w=w: la_long(u, w)), CHAM, vien=0.75)
                H.phan(net_poly(pl[5:], 0, wfn=lambda u, w=w: la_long(0.62 + u * 0.38, w) * 0.9), NGHE, vien=0.5)
                H.khac(pl[1:7], 0.45, 0.22, het=True)


def ve_au_co(tr, cx, cy, k=KH, tt="dung_x0", lat=False, goc=0.0, seed=0, xoe=0.0):
    """Vẽ Âu Cơ tư thế `tt` (khoá TU_THE — cùng xương Long Quân) với chân ở (cx, cy) px. `xoe` > 0: áo lông xoè (Áo Lông Tiên).
    Trả toạ độ px của bàn tay phải (neo tay vũ khí)."""
    p = TU_THE[tt]
    T = Bien(cx, cy, k, lat, goc)
    H = Hinh(T, vien=VIEN, seed=seed)
    ox, oy = p["ox"], p["oy"]
    tt_pts, tp_pts = _p(p["tt"], ox, oy), _p(p["tp"], ox, oy)
    if p["huong"] == "xuong":
        if xoe > 0:
            _canh_ao_long(H, ox, oy, tt_pts, tp_pts, xoe)
        _toc_dai_sau(H, ox, oy, gio=p["gio"])
        _ban_chan(H, p["ct"], p["cp"])
        _ao_long(H, ox, oy, gio=p["gio"])
        _tay_ao(H, tt_pts, nam=p["nam_t"])
        _tay_ao(H, tp_pts, nam=p["nam_p"])
        _dau_au_co(H, ox, oy, mat=p["mat"] if p["mat"] != "gat" else "mo", mieng=p["mieng"], lech=p["lech"])
    else:
        _ban_chan(H, p["ct"], p["cp"])
        _ao_long(H, ox, oy, sau=True, gio=p["gio"])
        _tay_ao(H, tt_pts, nam=p["nam_t"])
        _tay_ao(H, tp_pts, nam=p["nam_p"])
        if xoe > 0:
            _canh_ao_long(H, ox, oy, tt_pts, tp_pts, xoe)
        _toc_dai_sau(H, ox, oy, gio=p["gio"], dai=0.62)
        _dau_au_co_sau(H, ox, oy, lech=p["lech"])
    H.in_len(tr)
    hand = p["tp"][-1]
    return T((hand[0] + ox, hand[1] + oy))


# Áo Lông Tiên: dang hai tay (xương riêng — chỉ dùng cho 2 khung cuối tờ Âu Cơ)
_tt("xoe_x", tt=[(-5.0, -15.4), (-9.6, -17.0), (-13.4, -19.6)], tp=[(5.0, -15.4), (9.6, -17.0), (13.4, -19.6)], lech=0.0, gio=0.0,
    nam_t=False, nam_p=False)
_tt("xoe_l", huong="len", tt=[(-5.2, -15.6), (-9.8, -17.2), (-13.6, -19.8)], tp=[(5.2, -15.6), (9.8, -17.2), (13.6, -19.8)],
    nam_t=False, nam_p=False)

AC_THU_TU = THU_TU + ["xoe_x", "xoe_l"]
AC_W = AC_H = 312


def _khung_chet_au_co(i: int) -> np.ndarray:
    tt, goc, nam = CHET[i]
    tmp = KK.khung(512, 512, lambda tr: ve_au_co(tr, 256, 400, tt=tt, goc=goc, seed=120 + i), seed=11)
    x0, y0, x1, y1 = KK.bao(tmp)
    dx = GOC_X - (x0 + x1) // 2 if goc > 0.5 else GOC_X - 256
    dy = (CHAN_Y - 8) - y1 if goc > 0.5 else CHAN_Y - 400

    def ve(tr):
        if nam:
            import kg_fx
            kg_fx.muc_loang(tr, GOC_X + 6, CHAN_Y - 42, 42, seed=191, a=0.5, giot=5)
    out = np.zeros((H, W, 4), np.uint8)
    out[:] = KK.khung(W, H, ve, seed=11)
    chung.chong_pha(out, tmp, dx, dy)
    return out


def sinh_au_co() -> list:
    """nhan_vat/au_co.png: 24 khung cùng thứ tự / hoạt cảnh với long_quan.png + 2 khung Áo Lông Tiên (24 = xuống, 25 = lên)."""
    import os
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # tools/kiem_mau.py (KK.giu_cach_dan)
    khung_ds, neo = [], []
    for i, ten in enumerate(AC_THU_TU):
        if ten.startswith("chet"):
            a = _khung_chet_au_co(int(ten[-1]))
            neo.append([0, 0])
        else:
            hold = {}

            def ve(tr, ten=ten, i=i):
                hold["p"] = ve_au_co(tr, GOC_X, CHAN_Y, tt=ten, seed=100 + i, xoe=1.0 if ten.startswith("xoe") else 0.0)
            a = KK.khung(AC_W, AC_H, ve, seed=11)
            hx, hy = hold["p"]
            neo.append([int(round(hx)), int(round(hy))])
        if KK.cham_mep(a):
            print(f"CẢNH BÁO au_co khung {i} ({ten}) chạm mép {KK.bao(a)}")
            if "--bo-qua-mep" not in sys.argv:
                raise SystemExit(1)
        khung_ds.append(a)
    to = KK.to(khung_ds, LQ_COT)
    n_doi = KK.giu_cach_dan(to, ac_mong=True)   # mép chàm pha giấy (vảy lông khắc) sát lõi đạn hồng → in đậm về mực (06 §2)
    if n_doi:
        print(f"au_co: {n_doi} px mép chàm–giấy đã đẩy xa lõi đạn")
    rel = "nhan_vat/au_co.png"
    chung.luu(to, rel)
    chung.dang_ky(
        rel, khung=[AC_W, AC_H], khung_px=[AC_W, AC_H], ti_le=KK.TI_LE, cot=LQ_COT, hang=(len(AC_THU_TU) + LQ_COT - 1) // LQ_COT,
        tam_hitbox=TAM_PX, ban_kinh_hitbox=4, chan=[GOC_X, CHAN_Y], lat_ngang_cho_trai_phai=True,
        hoat_canh={"dung_xuong": [0, 1], "chay_xuong": [2, 3, 4, 5], "nem_xuong": [6, 7, 8], "trung_xuong": [9],
                   "dung_len": [10, 11], "chay_len": [12, 13, 14, 15], "nem_len": [16, 17, 18], "trung_len": [19],
                   "chet": [20, 21, 22, 23], "ao_long_xuong": [24], "ao_long_len": [25]},
        fps_goi_y={"dung": 2, "chay": 10, "nem": 16, "chet": 6}, neo_tay=neo, nhun={"dung": "ve_san", "chay": "thu_tuc"},
        ghi_chu=("1.1 Âu Cơ (docs/10 §7, luồng B): cùng xương / thứ tự 24 khung / neo của long_quan.png (view đổi tờ theo Player.nhan_vat), "
                 "thêm khung 24–25 = Áo Lông Tiên (áo lông chim xoè theo hai tay; view dùng suốt trạng thái tuyệt chiêu). Áo lông chim "
                 "Đông Sơn che kín cổ tới mắt cá; cánh = vạt áo lông xoè, không cánh bướm/chuồn. Không có trang phục riêng."))
    lv = sinh_long_vu()
    return [("au_co.png (26 khung)", to, 1), ("dan/long_vu.png", lv, 1)]


# ---------------------------------------------------------------- lông vũ bay (đạn ta của Âu Cơ — Lông Vũ / Áo Lông Tiên)

LV_O = 128


def _long_bay(tr, cx, cy, goc):
    """Lông vũ bay (đòn ta — DÀI, nghệ viền mực, gân trắng điệp, hai vệt tốc độ mực ngắn phía sau). Hướng `goc` (rad, 0 sang phải)."""
    T = Bien(cx, cy, K, False, 0.0)
    H = Hinh(T, vien=0.8, seed=7)
    ca, sa = math.cos(goc), math.sin(goc)
    L = 11.0
    pts = [(ca * (L * 0.55 - L * u), sa * (L * 0.55 - L * u)) for u in [k / 8 for k in range(9)]]   # ngọn trước → gốc sau
    pts = pts[::-1]
    H.phan(net_poly(pts, 0, wfn=lambda u: la_long(u, 3.0)), NGHE, vien=0.8)
    H.sang(pts[1:7], 0.42, 0.2, mau=TRANG)
    for o in (-1.1, 1.1):
        b = (pts[0][0] - sa * o, pts[0][1] + ca * o)
        H.net([b, (b[0] - ca * 5.0, b[1] - sa * 5.0)], 0.7, 0.1)
    H.in_len(tr, nen_giay=False)


def sinh_long_vu():
    ks = []
    for i in range(16):
        a = KK.khung(LV_O, LV_O, lambda tr, i=i: _long_bay(tr, LV_O / 2, LV_O / 2, KK.huong16(i)), seed=6)
        assert not KK.cham_mep(a), f"long_vu hướng {i} chạm mép"
        ks.append(a)
    to = KK.to(ks, 8)
    KK.giu_cach_dan(to, ac_mong=True)
    rel = "dan/long_vu.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, khung=[LV_O, LV_O], khung_px=[LV_O, LV_O], ti_le=KK.TI_LE, cot=8, hang=2, tam=[LV_O // 2, LV_O // 2],
                  tam_px=[LV_O // 2, LV_O // 2], so_huong=16, dai_logic=11, rong_logic=3,
                  ghi_chu=("1.1 Lông Vũ / Áo Lông Tiên của Âu Cơ (BulletManager.F_LONG_VU, kind 4): lông nghệ viền mực, gân trắng. Cùng hợp đồng "
                           "dan/lao.png: khung i = hướng i × 22,5° (0 sang phải, chiều kim đồng hồ màn hình); tâm khung = vị trí đạn."))
    return to


# ---------------------------------------------------------------- 1.2 Thánh Gióng (docs/11 §2 #2–#5, #16; luồng B)
# Cùng xương / thứ tự 24 khung / neo của long_quan.png (view đổi tờ theo Player.nhan_vat). Trang nghiêm, không hài hước:
#   - THIẾU NIÊN áo nâu (gỗ GO) dài tới gối, quần nâu, GIÁP ĐƠN SƠ: một tấm ngực sắt (mực, vạch khắc lá giáp) + đai đồng nghệ.
#   - NÓN SẮT (笠, N1 「煉成鐵馬、劍、笠」): nón chóp sắt sẫm (mực đặc, gân khắc trắng, đinh đồng nghệ ở chóp) — không mũ lông Lạc.
#   - Không ngã, không cảnh chết (docs/11 §2 #5): 4 khung "chet" = dáng đứng nghiêm, vũng mực dưới chân lớn dần — view mờ dần thành mực.
# Ngựa sắt (nhan_vat/ngua_sat.png): ngựa sắt sẫm nhìn ngang có Gióng cưỡi, bờm + đuôi lửa nghệ, phun lửa phía trước (mảnh `lua`),
# vệt lửa (`vet_lua`) — đòn của người chơi nên lửa là NGHỆ / nhũ / trắng điệp, KHÔNG son (son = nguy hiểm, HUONG §4). Ngựa không bao
# giờ bị thương (không có khung trúng đòn).
from kg_mau import GO, GO_SANG, NHU_SANG, NGHE_NHAT  # noqa: E402


def _non_sat(H: Hinh, cx, cy, sau=False):
    """Nón sắt chóp: vành rộng (mực đặc) + chóp nón, gân khắc trắng toả từ chóp, đinh đồng nghệ ở đỉnh. cy = tâm mặt."""
    vy = cy - 3.0
    vanh = muot([(cx - 7.6, vy + 0.6), (cx - 4.0, vy - 0.9), (cx + 4.0, vy - 0.9), (cx + 7.6, vy + 0.6), (cx + 4.4, vy + 1.6),
                 (cx - 4.4, vy + 1.6)], 3, kin=True)
    H.khoi(vanh)
    chop = [(cx - 6.2, vy - 0.2), (cx - 0.9, vy - 6.9), (cx + 0.9, vy - 6.9), (cx + 6.2, vy - 0.2)]
    H.khoi(muot(chop, 2, kin=True))
    for t in (-0.62, -0.25, 0.12, 0.48) if not sau else (-0.5, -0.1, 0.3):
        H.khac([(cx + t * 1.1, vy - 6.2), (cx + t * 8.6, vy - 0.6)], 0.3, 0.45, het=False)
    H.khac(muot([(cx - 6.8, vy + 0.5), (cx, vy - 0.3), (cx + 6.8, vy + 0.5)], 3), 0.3, het=False)
    H.phan(tron(cx, vy - 7.2, 0.85, n=8), NGHE, vien=0.4)
    for dx in (-4.6, 0.0, 4.6):
        H.phan(tron(cx + dx, vy + 0.4 - (0.6 if dx == 0 else 0.0), 0.42, n=6), NGHE, vien=0.0)


def _dau_giong(H: Hinh, ox, oy, mat="mo", mieng="ngam"):
    cx, cy = ox, -20.8 + oy
    mp = muot([(cx + math.cos(a) * 4.8, cy + math.sin(a) * 5.0) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True)
    H.phan(mp, None)
    H.gach(mp, khoang=1.0, day=0.4, tu=0.76)
    # tóc ngắn mực dưới vành nón (hai mai)
    for s in (-1, 1):
        H.khoi(muot([(cx + s * 4.9, cy - 2.6), (cx + s * 5.2, cy + 1.6), (cx + s * 4.2, cy + 0.4), (cx + s * 3.6, cy - 2.2)], 2, kin=True))
    _mat(H, cx, cy, mat if mat != "gat" else "gat", nhin=0.0)
    if mieng == "het":   # hô "Ta là Thiên Tướng!" khi ra đòn: miệng mở mực, không lưỡi son
        H.khoi(muot([(cx - 0.9, cy + 3.4), (cx + 0.9, cy + 3.4), (cx + 0.7, cy + 4.5), (cx - 0.7, cy + 4.5)], 2, kin=True))
    elif mieng == "meo":
        H.net([(cx - 1.0, cy + 4.1), (cx, cy + 3.7), (cx + 1.0, cy + 4.1)], 0.45)
    else:   # mím chặt — trang nghiêm
        H.net([(cx - 1.0, cy + 3.8), (cx + 1.0, cy + 3.8)], 0.5)
    _non_sat(H, cx, cy)


def _dau_giong_sau(H: Hinh, ox, oy):
    cx, cy = ox, -20.8 + oy
    H.khoi(muot([(cx + math.cos(a) * 5.0, cy + math.sin(a) * 5.0) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True))
    for dx in (-2.2, 0.0, 2.2):
        H.khac([(cx + dx * 0.6, cy + 0.4), (cx + dx, cy + 3.8)], 0.4, 0.18, het=True)
    _non_sat(H, cx, cy, sau=True)


def _than_giong(H: Hinh, ox, oy, gio=0.0, sau=False):
    """Áo nâu dài tới gối (vạt chia hai, bay theo nhịp chạy), giáp ngực sắt đơn sơ (lá giáp khắc), đai đồng nghệ."""
    top = -16.2 + oy
    hem_y = -4.6 + oy
    ao = [(-5.0 + ox, top), (5.0 + ox, top), (5.6 + ox * 0.6, -9.6 + oy), (6.4 + gio * 0.8, hem_y), (0.6 + gio * 0.4, hem_y + 0.6),
          (-0.6 + gio * 0.4, hem_y + 0.6), (-6.4 + gio * 0.8, hem_y), (-5.6 + ox * 0.6, -9.6 + oy)]
    H.phan(ao, GO, muot_n=2)
    H.gach(ao, khoang=1.05, day=0.42, tu=0.58)
    H.khac([(0.0 + gio * 0.3, -8.6 + oy), (0.0 + gio * 0.4, hem_y + 0.2)], 0.32, 0.2, het=False)   # đường xẻ vạt
    # giáp ngực sắt (mặt trước) / giáp lưng (sau): mực, 3 hàng lá giáp khắc trắng, viền dưới răng cưa
    gx = ox * 0.8
    gp = [(-4.4 + gx, -15.6 + oy), (4.4 + gx, -15.6 + oy), (4.0 + gx * 0.6, -10.4 + oy), (-4.0 + gx * 0.6, -10.4 + oy)]
    H.khoi(muot(gp, 2, kin=True))
    for r, y in enumerate((-14.4, -12.9, -11.4)):
        H.khac(muot([(-3.6 + gx, y + oy), (gx, y + 0.45 + oy), (3.6 + gx, y + oy)], 3), 0.26, het=False)
        for i in range(4 if r % 2 == 0 else 3):
            x = -2.7 + i * 1.8 + (0.9 if r % 2 else 0.0) + gx
            H.khac([(x, y + 0.2 + oy), (x, y + 1.25 + oy)], 0.2, het=False)
    if not sau:
        for s in (-1, 1):   # quai vai sắt
            H.khoi(muot([(s * 3.4 + ox, -16.6 + oy), (s * 5.6 + ox, -16.0 + oy), (s * 5.8 + ox, -14.4 + oy), (s * 3.6 + ox, -15.0 + oy)], 2,
                        kin=True))
    # đai đồng nghệ + khoá
    H.phan(net_poly([(-5.2 + ox * 0.6, -9.8 + oy), (ox * 0.6, -9.4 + oy), (5.2 + ox * 0.6, -9.8 + oy)], 1.2, muot_n=3), NGHE, vien=0.5)
    if not sau:
        H.phan(tron(ox * 0.6, -9.5 + oy, 0.85, n=8), NGHE, vien=0.5)
        H.khac_poly(tron(ox * 0.6, -9.5 + oy, 0.32, n=6), het=False)


def _tay_giong(H: Hinh, pts, nam=True):
    """Tay áo nâu tới gần cổ tay, bao tay sắt (mực, 2 vạch khắc), bàn tay giấy."""
    e = pts[-1]
    a2 = pts[-2]
    cut = (a2[0] + (e[0] - a2[0]) * 0.72, a2[1] + (e[1] - a2[1]) * 0.72)
    sl = net_poly(pts[:-1] + [cut], 2.5, 2.1, muot_n=4)
    H.phan(sl, GO)
    H.gach(sl, khoang=1.05, day=0.4, tu=0.55)
    b0 = (a2[0] + (e[0] - a2[0]) * 0.42, a2[1] + (e[1] - a2[1]) * 0.42)
    H.khoi(net_poly([b0, cut], 1.45, 1.3))
    for t in (0.55, 0.66):
        x, y = a2[0] + (e[0] - a2[0]) * t, a2[1] + (e[1] - a2[1]) * t
        dx, dy = e[0] - a2[0], e[1] - a2[1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L * 1.1, dx / L * 1.1
        H.khac([(x - nx, y - ny), (x + nx, y + ny)], 0.22, het=False)
    r = 1.3 if nam else 1.15
    H.phan(muot(tron(e[0], e[1], r, n=8), 3, kin=True), None, vien=0.7)


def _chan_giong(H: Hinh, oy, trai, phai, goi_trai=None, goi_phai=None):
    """Quần nâu, xà cạp mực ở cẳng, bàn chân mực."""
    for (fx, fy), g in ((trai, goi_trai), (phai, goi_phai)):
        hx = -2.3 if fx < 0 else 2.3
        hip = (hx, -7.8 + oy)
        knee = g or ((hip[0] + fx) / 2, (hip[1] + fy) / 2 - 0.5)
        lp = net_poly([hip, knee, (fx, fy - 1.0)], 2.6, 2.0, muot_n=3)
        H.phan(lp, GO, vien=0.8)
        H.gach(lp, khoang=1.0, day=0.4, tu=0.5)
        sh = net_poly([(knee[0] + (fx - knee[0]) * 0.35, knee[1] + (fy - 1.0 - knee[1]) * 0.35), (fx, fy - 1.2)], 1.9, 1.7)
        H.khoi(sh)
        for t in (0.55, 0.8):
            x = knee[0] + (fx - knee[0]) * t
            y = knee[1] + (fy - 1.0 - knee[1]) * t
            H.khac([(x - 1.5, y - 0.3), (x + 1.5, y + 0.3)], 0.22, het=False)
        H.khoi(muot([(fx + math.cos(a) * 2.0 + (0.5 if fx > 0 else -0.5), fy - 0.8 + math.sin(a) * 1.05)
                     for a in [i / 8 * 6.283 for i in range(8)]], 3, kin=True))


def ve_thanh_giong(tr, cx, cy, k=KH, tt="dung_x0", lat=False, goc=0.0, seed=0):
    """Vẽ Thánh Gióng tư thế `tt` (khoá TU_THE — cùng xương Long Quân) với chân ở (cx, cy) px. Trả px bàn tay phải (neo tay)."""
    p = TU_THE[tt]
    T = Bien(cx, cy, k, lat, goc)
    H = Hinh(T, vien=VIEN, seed=seed)
    ox, oy = p["ox"], p["oy"]
    tt_pts, tp_pts = _p(p["tt"], ox, oy), _p(p["tp"], ox, oy)
    if p["huong"] == "xuong":
        _chan_giong(H, oy, p["ct"], p["cp"], p["gt"], p["gp"])
        _than_giong(H, ox, oy, gio=p["gio"])
        _tay_giong(H, tt_pts, nam=p["nam_t"])
        _tay_giong(H, tp_pts, nam=p["nam_p"])
        _dau_giong(H, ox, oy, mat=p["mat"], mieng=p["mieng"])
    else:
        _chan_giong(H, oy, p["ct"], p["cp"], p["gt"], p["gp"])
        _than_giong(H, ox, oy, gio=p["gio"], sau=True)
        _tay_giong(H, tt_pts, nam=p["nam_t"])
        _tay_giong(H, tp_pts, nam=p["nam_p"])
        _dau_giong_sau(H, ox, oy)
    H.in_len(tr)
    hand = p["tp"][-1]
    return T((hand[0] + ox, hand[1] + oy))


TG_THU_TU = THU_TU
TG_MUC = (9, 11, 13, 14)     # bán kính vũng mực (px texture, khung chỉ dư 14 px dưới chân) dưới chân ở 4 khung "chet" — tan thành mực, không ngã


def _khung_tan_muc(i: int) -> np.ndarray:
    """Khung "chet" i của Gióng: dáng đứng nghiêm (dung_x0) trên vũng mực loang lớn dần; mực ăn mòn hình từ chân lên (mo giảm)."""
    def nen(tr):
        import kg_fx
        kg_fx.muc_loang(tr, GOC_X, CHAN_Y - 10, TG_MUC[i], seed=231 + i, a=0.55, giot=2 + i)
    out = KK.khung(W, H, nen, seed=11)
    fig = KK.khung(W, H, lambda tr: ve_thanh_giong(tr, GOC_X, CHAN_Y, tt="dung_x0", seed=200), seed=11)
    # mực dâng từ chân: phần dưới đường mực thành mực đặc (giữ alpha), phần trên giữ hình
    yy = np.arange(H)[:, None]
    muc_y = CHAN_Y - (i + 1) * 0.22 * (CHAN_Y - 60)
    m = (yy > muc_y) & (fig[..., 3] > 0)
    mk = np.array(KK.mau_hex(MUC)[:3], np.uint8)
    fig[m, :3] = mk
    chung.chong_pha(out, fig, 0, 0)
    return out


def sinh_thanh_giong() -> list:
    """nhan_vat/thanh_giong.png: 24 khung cùng thứ tự / hoạt cảnh với long_quan.png (khung 20–23 = tan thành mực, không ngã)."""
    import os
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    khung_ds, neo = [], []
    for i, ten in enumerate(TG_THU_TU):
        if ten.startswith("chet"):
            a = _khung_tan_muc(int(ten[-1]))
            neo.append([0, 0])
        else:
            hold = {}

            def ve(tr, ten=ten, i=i):
                hold["p"] = ve_thanh_giong(tr, GOC_X, CHAN_Y, tt=ten, seed=200 + i)
            a = KK.khung(W, H, ve, seed=11)
            hx, hy = hold["p"]
            neo.append([int(round(hx)), int(round(hy))])
        if KK.cham_mep(a):
            print(f"CẢNH BÁO thanh_giong khung {i} ({ten}) chạm mép {KK.bao(a)}")
            if "--bo-qua-mep" not in sys.argv:
                raise SystemExit(1)
        khung_ds.append(a)
    to = KK.to(khung_ds, LQ_COT)
    n_doi = KK.giu_cach_dan(to, ac_mong=True)
    if n_doi:
        print(f"thanh_giong: {n_doi} px mép đã đẩy xa lõi đạn")
    rel = "nhan_vat/thanh_giong.png"
    chung.luu(to, rel)
    chung.dang_ky(
        rel, khung=[W, H], khung_px=[W, H], ti_le=KK.TI_LE, cot=LQ_COT, hang=(len(TG_THU_TU) + LQ_COT - 1) // LQ_COT,
        tam_hitbox=TAM_PX, ban_kinh_hitbox=4, chan=[GOC_X, CHAN_Y], lat_ngang_cho_trai_phai=True,
        hoat_canh={"dung_xuong": [0, 1], "chay_xuong": [2, 3, 4, 5], "nem_xuong": [6, 7, 8], "trung_xuong": [9],
                   "dung_len": [10, 11], "chay_len": [12, 13, 14, 15], "nem_len": [16, 17, 18], "trung_len": [19],
                   "chet": [20, 21, 22, 23], "tan_muc": [20, 21, 22, 23]},
        fps_goi_y={"dung": 2, "chay": 10, "nem": 16, "chet": 4}, neo_tay=neo, nhun={"dung": "ve_san", "chay": "thu_tuc"},
        beta="1.2",
        ghi_chu=("1.2 Thánh Gióng (docs/11 §2 #2–#5, luồng B): cùng xương / thứ tự 24 khung / neo của long_quan.png (view đổi tờ theo "
                 "Player.nhan_vat). Thiếu niên áo nâu, giáp ngực sắt đơn sơ, nón sắt. Khung 20–23 (`chet` = `tan_muc`): KHÔNG ngã — dáng "
                 "đứng, mực dâng từ chân + vũng mực lớn dần; view mờ dần thành mực (shader muc_tan). Tuyệt chiêu vẽ ở nhan_vat/ngua_sat.png."))
    ng = sinh_ngua_sat()
    return [("thanh_giong.png (24 khung)", to, 1), ("nhan_vat/ngua_sat.png", ng, 1)]


# ---------------------------------------------------------------- Ngựa Sắt (tuyệt chiêu của Gióng — lõi = Hóa Rồng)

NS_W, NS_H = 448, 352
NS_GOC = (220, 330)        # px: gốc toạ độ cục bộ = mặt đất dưới bụng ngựa
NS_K = KH * 1.3            # ngựa to hơn hình đi bộ 1,3 lần (người cưỡi vẽ ở NS_KR)
NS_KR = KH * 0.86          # người cưỡi: nhỏ hơn hình đi bộ một chút để ngựa ra dáng ngựa chiến
NS_TAM_Y = -13.0           # đơn vị hình: tâm thân ngựa (= đầu chuỗi lõi / tâm vòng chạm)
NS_TAM = [NS_GOC[0], int(NS_GOC[1] + NS_TAM_Y * NS_K)]
# 4 dáng phi (chân trước / chân sau): mỗi chân = (gốc, khớp, móng) đơn vị hình
NS_PHI = [
    dict(tr=[(8.0, -10.5), (12.5, -6.0), (15.5, -6.5)], tr2=[(6.0, -10.5), (9.0, -5.0), (11.5, -2.6)],
         sa=[(-8.0, -11.0), (-12.5, -6.5), (-16.5, -5.0)], sa2=[(-6.5, -11.0), (-9.5, -5.5), (-12.5, -2.5)], than=0.0),
    dict(tr=[(8.0, -10.5), (10.5, -5.5), (12.0, -1.0)], tr2=[(6.0, -10.5), (8.0, -5.5), (8.6, -0.6)],
         sa=[(-8.0, -11.0), (-10.0, -5.5), (-11.5, -0.6)], sa2=[(-6.5, -11.0), (-7.8, -5.5), (-7.6, -0.4)], than=0.6),
    dict(tr=[(8.0, -10.5), (7.5, -5.0), (4.5, -1.2)], tr2=[(6.0, -10.5), (5.5, -5.2), (2.4, -2.0)],
         sa=[(-8.0, -11.0), (-5.5, -5.8), (-2.2, -1.0)], sa2=[(-6.5, -11.0), (-4.0, -6.2), (-0.8, -2.4)], than=0.2),
    dict(tr=[(8.0, -10.5), (11.0, -7.5), (13.0, -9.5)], tr2=[(6.0, -10.5), (10.0, -7.0), (12.5, -7.8)],
         sa=[(-8.0, -11.0), (-11.0, -6.0), (-14.5, -3.5)], sa2=[(-6.5, -11.0), (-10.0, -6.0), (-13.5, -2.0)], than=-0.4),
]


def _lua_luoi(H: Hinh, goc_pts, dai, rong, huong=0.0, so=3, seed=0, xoe=0.42):
    """Lưỡi lửa khắc gỗ: mỗi lưỡi nghệ viền mực, lõi nhạt (nghệ nhạt) + vệt trắng điệp — đòn của người chơi (không son)."""
    import random as _r
    rnd = _r.Random(seed)
    gx, gy = goc_pts
    for j in range(so):
        a = huong + (j - (so - 1) / 2) * xoe + rnd.uniform(-0.08, 0.08)
        L = dai * (1.0 - 0.18 * abs(j - (so - 1) / 2)) * rnd.uniform(0.9, 1.05)
        pl = [(gx + math.cos(a) * L * u + math.sin(u * 6.0 + j) * 0.5 * u, gy + math.sin(a) * L * u) for u in [t / 8 for t in range(9)]]
        H.phan(net_poly(pl, 0, wfn=lambda u, w=rong: w * (1.0 - u) ** 0.8 * (0.5 + 0.5 * math.sin(math.pi * min(1.0, u * 1.6)))),
               NGHE, vien=0.7)
        H.phan(net_poly(pl[:6], 0, wfn=lambda u, w=rong: w * 0.45 * (1.0 - u)), NGHE_NHAT, vien=0.0)
        H.sang(pl[1:4], 0.35, 0.1, mau=TRANG)


def _ngua_than(H: Hinh, d: dict, gio=0.0):
    """Ngựa sắt nhìn ngang (đầu sang phải): sắt sẫm = khối mực, lá sắt + đinh khắc trắng, mắt nghệ; bờm + đuôi lửa."""
    b = d["than"]
    # chân phía xa (vẽ trước): mực, khớp khắc
    for key in ("tr2", "sa2"):
        H.net([(x, y + b) for x, y in d[key]], 2.1, 1.5, muot_n=3)
    # đuôi lửa
    _lua_luoi(H, (-11.5, -15.0 + b), 9.0 + gio, 2.2, huong=math.pi + 0.35, so=3, seed=3)
    # thân
    than = [(-12.0, -15.5 + b), (-6.0, -18.0 + b), (5.0, -18.0 + b), (10.5, -16.5 + b), (11.5, -12.0 + b), (8.0, -9.5 + b),
            (-7.0, -9.5 + b), (-12.5, -11.5 + b)]
    H.khoi(muot(than, 3, kin=True))
    # cổ + đầu
    co = [(6.5, -17.5 + b), (11.0, -26.5 + b), (14.0, -29.5 + b), (16.0, -27.5 + b), (21.0, -22.8 + b), (20.5, -20.4 + b),
          (16.5, -20.8 + b), (13.0, -16.0 + b), (11.0, -12.5 + b)]
    H.khoi(muot(co, 3, kin=True))
    H.khoi(muot([(13.2, -29.0 + b), (13.6, -32.2 + b), (15.0, -29.2 + b)], 1, kin=True))   # tai
    # lá sắt khắc: hàng vảy giáp trên thân, vạch cổ, đinh tán
    for r, y in enumerate((-16.2, -13.6, -11.2)):
        H.khac(muot([(-10.5 + r * 0.8, y + b), (0.0, y + 0.6 + b), (9.0 - r * 0.6, y + b)], 3), 0.26, het=False)
        for i in range(7 - r):
            x = -9.0 + i * 2.7 + (1.35 if r % 2 else 0.0)
            H.khac_poly(tron(x, y + 1.15 + b, 0.3, n=6), het=False)
    for t in (0.25, 0.5, 0.75):
        H.khac([(7.0 + 6.0 * t, -17.0 - 9.5 * t + b), (11.5 + 5.0 * t, -14.5 - 7.0 * t + b)], 0.24, het=False)
    H.khac(muot([(15.5, -26.4 + b), (19.0, -23.2 + b)], 2), 0.26, het=False)   # sống mũi
    H.phan(tron(15.8, -26.0 + b, 0.9, n=8), NGHE, vien=0.35)   # mắt lửa
    H.khac_poly(tron(15.9, -26.0 + b, 0.3, n=6), het=True)
    for x in (20.0,):
        H.khac_poly(tron(x, -21.6 + b, 0.35, n=6), het=False)   # lỗ mũi
    # yên + dây cương đồng nghệ
    H.phan(muot([(-5.5, -18.4 + b), (3.0, -18.4 + b), (2.0, -16.4 + b), (-4.5, -16.4 + b)], 2, kin=True), NGHE, vien=0.5)
    H.phan(net_poly([(2.0, -22.0 + b), (8.0, -21.5 + b), (16.5, -22.5 + b)], 0.45, muot_n=3), NGHE, vien=0.3)
    # bờm lửa dọc cổ
    for j, t in enumerate((0.15, 0.4, 0.65, 0.88)):
        gx, gy = 7.0 + 6.5 * t, -18.5 - 10.0 * t + b
        _lua_luoi(H, (gx, gy), 4.6 + gio * 0.5 - j * 0.3, 1.6, huong=math.pi + 0.95, so=1, seed=10 + j)
    # chân phía gần: mực, móng đồng nghệ
    for key in ("tr", "sa"):
        pts = [(x, y + b) for x, y in d[key]]
        H.net(pts, 2.4, 1.7, muot_n=3)
        H.khac([pts[1], (pts[1][0] + (pts[2][0] - pts[1][0]) * 0.5, pts[1][1] + (pts[2][1] - pts[1][1]) * 0.5)], 0.22, het=False)
        hx, hy = pts[-1]
        H.phan(tron(hx, hy, 1.15, 0.8, n=8), NGHE, vien=0.45)
    return b


def _nguoi_cuoi(H: Hinh, b: float):
    """Gióng ngồi trên yên (nhìn ngang, mặt sang phải): áo nâu, giáp ngực sắt, nón sắt, tay phải nắm cương vươn tới."""
    oy = b
    # chân (một bên thấy được) buông dọc sườn ngựa
    lp = net_poly([(-1.0, -18.0 + oy), (2.6, -14.6 + oy), (1.6, -10.6 + oy)], 2.3, 1.8, muot_n=3)
    H.phan(lp, GO, vien=0.8)
    H.khoi(net_poly([(2.2, -13.0 + oy), (1.6, -10.4 + oy)], 1.6, 1.4))
    H.khoi(muot([(0.8, -10.6 + oy), (3.2, -10.4 + oy), (3.2, -9.4 + oy), (0.6, -9.6 + oy)], 2, kin=True))
    # thân trên nghiêng tới trước
    ao = [(-3.6, -19.0 + oy), (2.4, -19.0 + oy), (3.6, -27.0 + oy), (-1.4, -28.0 + oy)]
    H.phan(muot(ao, 2, kin=True), GO)
    H.gach(ao, khoang=1.05, day=0.42, tu=0.55)
    gp = [(-1.2, -27.4 + oy), (3.3, -26.6 + oy), (2.6, -21.6 + oy), (-2.2, -21.8 + oy)]
    H.khoi(muot(gp, 2, kin=True))
    for y in (-25.8, -24.2, -22.6):
        H.khac([(-1.6, y + oy), (2.8, y + 0.3 + oy)], 0.24, het=False)
    H.phan(net_poly([(-3.4, -20.2 + oy), (2.8, -20.0 + oy)], 1.0), NGHE, vien=0.45)
    # tay nắm cương vươn tới cổ ngựa
    _tay_giong(H, [(1.8, -26.2 + oy), (5.6, -23.4 + oy), (8.4, -22.0 + oy)], nam=True)
    # đầu nghiêng (mặt sang phải): mặt giấy, mắt khắc, nón sắt
    cx, cy = 1.4, -31.6 + oy
    mp = muot([(cx + math.cos(a) * 4.0, cy + math.sin(a) * 4.3) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True)
    H.phan(mp, None)
    H.gach(mp, khoang=1.0, day=0.4, tu=0.72)
    H.khoi(muot([(cx - 4.0, cy - 2.4), (cx - 1.0, cy - 2.6), (cx - 1.4, cy + 1.6), (cx - 4.2, cy + 1.4)], 2, kin=True))   # tóc gáy
    ex, ey = cx + 2.1, cy + 0.6
    H.khoi(muot([(ex - 1.3, ey), (ex - 0.2, ey - 0.8), (ex + 1.2, ey - 0.4), (ex + 0.4, ey + 0.6), (ex - 0.8, ey + 0.6)], 3, kin=True))
    H.khac_poly(muot([(ex - 0.8, ey), (ex, ey - 0.4), (ex + 0.8, ey - 0.2), (ex + 0.2, ey + 0.3)], 2, kin=True), het=True)
    H.khoi(tron(ex + 0.25, ey - 0.05, 0.42, n=8))
    H.net([(ex - 1.3, ey - 1.3), (ex + 1.5, ey - 1.9)], 0.85, 0.4)
    H.net([(cx + 2.6, cy + 3.0), (cx + 3.8, cy + 3.0)], 0.45)
    _non_sat(H, cx, cy + 0.4)


def ve_ngua_sat(tr, cx, cy, k=NS_K, dang=0, seed=0, gio=0.0):
    T = Bien(cx, cy, k, False, 0.0)
    H = Hinh(T, vien=VIEN, seed=seed)
    b = _ngua_than(H, NS_PHI[dang], gio)
    H.in_len(tr)
    # người cưỡi ở tỉ lệ riêng, ghim chỗ yên (−1, −18,4 + b) trùng nhau giữa hai tỉ lệ
    sx, sy = -1.0, -18.4 + b
    kr = NS_KR
    R = Hinh(Bien(cx + sx * (k - kr), cy + sy * (k - kr), kr, False, 0.0), vien=VIEN, seed=seed + 1)
    _nguoi_cuoi(R, b)
    R.in_len(tr)


def ve_lua_phun(tr, cx, cy, k=NS_K, pha=0, seed=0):
    """Mảnh lửa phun phía trước miệng ngựa (gốc = miệng, hướng sang phải)."""
    T = Bien(cx, cy, k, False, 0.0)
    H = Hinh(T, vien=VIEN, seed=seed)
    _lua_luoi(H, (0.0, 0.0), 11.0 + 1.5 * pha, 3.8, huong=0.1 - 0.06 * pha, so=5, seed=40 + pha, xoe=0.2)
    H.in_len(tr, nen_giay=False)


def ve_vet_lua(tr, cx, cy, k=NS_K, pha=0, seed=0):
    """Vệt lửa (một búi lưỡi lửa nhỏ bốc lên) — view thả dọc vết ngựa phi, tắt dần."""
    T = Bien(cx, cy, k, False, 0.0)
    H = Hinh(T, vien=VIEN, seed=seed)
    _lua_luoi(H, (0.0, 2.0), 7.0 - 1.0 * pha, 2.8, huong=-math.pi / 2 + 0.15 * (1 - 2 * pha), so=3, seed=60 + pha)
    H.in_len(tr, nen_giay=False)


NS_LUA_O = (192, 128)
NS_VET_O = 112


def sinh_ngua_sat():
    """nhan_vat/ngua_sat.png: 4 khung phi (416 × 352) hàng trên; dưới: 2 khung lửa phun (160 × 96) + 2 khung vệt lửa (96 × 96)."""
    phi = []
    for i in range(4):
        a = KK.khung(NS_W, NS_H, lambda tr, i=i: ve_ngua_sat(tr, NS_GOC[0], NS_GOC[1], dang=i, seed=300 + i, gio=0.6 * (i % 2)), seed=11)
        if KK.cham_mep(a):
            print(f"CẢNH BÁO ngua_sat khung {i} chạm mép {KK.bao(a)}")
            if "--bo-qua-mep" not in sys.argv:
                raise SystemExit(1)
        phi.append(a)
    lua = [KK.khung(NS_LUA_O[0], NS_LUA_O[1], lambda tr, j=j: ve_lua_phun(tr, 10, NS_LUA_O[1] // 2, pha=j, seed=320 + j), seed=6)
           for j in range(2)]
    vet = [KK.khung(NS_VET_O, NS_VET_O, lambda tr, j=j: ve_vet_lua(tr, NS_VET_O // 2, NS_VET_O // 2 + 16, pha=j, seed=330 + j), seed=6)
           for j in range(2)]
    for nm, ds in (("lua", lua), ("vet_lua", vet)):
        for j, a in enumerate(ds):
            if KK.cham_mep(a):
                print(f"CẢNH BÁO ngua_sat {nm} {j} chạm mép {KK.bao(a)}")
    to = np.zeros((NS_H + NS_LUA_O[1], NS_W * 4, 4), np.uint8)
    for i, a in enumerate(phi):
        to[:NS_H, i * NS_W:(i + 1) * NS_W] = a
    manh = {}
    x = 0
    for j, a in enumerate(lua):
        to[NS_H:NS_H + NS_LUA_O[1], x:x + NS_LUA_O[0]] = a
        manh[f"lua{j}"] = dict(x=x, y=NS_H, khung=[NS_LUA_O[0], NS_LUA_O[1]], tam=[10, NS_LUA_O[1] // 2])
        x += NS_LUA_O[0]
    for j, a in enumerate(vet):
        to[NS_H:NS_H + NS_VET_O, x:x + NS_VET_O] = a
        manh[f"vet_lua{j}"] = dict(x=x, y=NS_H, khung=[NS_VET_O, NS_VET_O], tam=[NS_VET_O // 2, NS_VET_O // 2 + 16])
        x += NS_VET_O
    for i in range(4):
        manh[f"phi{i}"] = dict(x=i * NS_W, y=0, khung=[NS_W, NS_H], tam=NS_TAM)
    KK.giu_cach_dan(to, ac_mong=True)
    rel = "nhan_vat/ngua_sat.png"
    chung.luu(to, rel)
    mieng = [int(NS_GOC[0] + 21.0 * NS_K), int(NS_GOC[1] - 21.6 * NS_K)]
    chung.dang_ky(rel, ti_le=KK.TI_LE, kieu="ngua", manh=manh, tam=NS_TAM, mieng=mieng, so_phi=4,
                  fps_goi_y={"phi": 12, "lua": 10, "vet_lua": 8}, huong_goc="phai", beta="1.2",
                  ghi_chu=("1.2 Ngựa Sắt (docs/11 §2 #3, luồng B): tuyệt chiêu của Thánh Gióng — lõi = Hóa Rồng (player.dragon_chain); "
                           "ChainView vẽ khung `phi<i>` tại đầu chuỗi (tâm = `tam` px, đầu ngựa sang phải; sang trái thì lật ngang, "
                           "nghiêng ±18° theo hướng dọc), mảnh `lua<j>` phun ở `mieng` (gốc = tam của mảnh), `vet_lua<j>` thả dọc vết. "
                           "Ngựa không bao giờ bị thương. Lửa = đòn người chơi: nghệ / nghệ nhạt / trắng điệp, viền mực, không son."))
    return to


if __name__ == "__main__":
    if "--au-co" in sys.argv:   # chỉ sinh Âu Cơ + lông bay (1.1) — không đụng tờ Long Quân
        sinh_au_co()
    elif "--thanh-giong" in sys.argv:   # chỉ sinh Thánh Gióng + ngựa sắt (1.2) — không đụng tờ Long Quân / Âu Cơ
        sinh_thanh_giong()
    else:
        sinh()
    chung.ghi_khung_json()
