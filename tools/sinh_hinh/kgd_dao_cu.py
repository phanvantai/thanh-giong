#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Đạo cụ cảnh chương 1 kiểu khắc gỗ (luồng D2): thuyền Đông Sơn đắm, lưới chài cọc tre, cọc đáy, san hô, cột chim Lạc,
mỏ neo, lò rèn, đe, thuyền thúng, sò ngọc, thạch nhũ, nhím biển, than hồng, lá dừa tiền cảnh, vũng triều, đèn đá...
Port + mở rộng từ mã mẫu đã duyệt `bao-cao/phong-cach/khac-go-muc/sinh/canh.py` (dùng lõi chung kg_khac / kg_hinh).

Mọi hàm vẽ lên `tr` (kg_khac.Tranh, đặc hoặc trong suốt) tại toạ độ px texture; `k` = px texture / px logic (4).
Luật đọc được (THIET_KE_MAN §3.4): vật CÓ LUẬT có viền mực + bóng đổ; trang trí thuần (sao biển, vỏ ốc, rong) KHÔNG viền,
tương phản thấp (in mờ).
"""
from __future__ import annotations

import math
import random

import numpy as np

from kg_hinh import Hinh, bong_dat
from kg_khac import Bien, khoi_tron, muot, net_poly, run, sao_poly, tron, vong_tiep_tuyen, xoan
from kg_mau import CHAM, CHAM_NHAT, CHAM_SANG, GIAY, GIAY_TOI, MUC, NGHE, NGHE_NHAT, SON, SON_NHAT, TRANG


def _bb(P, pad):
    xs = [p[0] for p in P]
    ys = [p[1] for p in P]
    return (min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad)


def bong_gach(tr, pts, khoang=7, day=2.4, a=0.7, seed=0):
    """Bóng đổ gạch "/" (HUONG §3) theo đa giác px."""
    tr.gach(lambda v: v.poly(muot(pts, 3, kin=True)), _bb(pts, 10), goc=-0.785, khoang=khoang, day=day, a=a, seed=seed)


# ---------------------------------------------------------------- thuyền Đông Sơn đắm (điểm nhấn)

def thuyen_dam(tr, cx, cy, k=4.0, goc=-0.12, lat=False, dai=1.0, rong=1.0, can=True, buom=True, bong=True):
    """Thuyền Đông Sơn mũi đầu chim Lạc nằm nghiêng trên cát, thân vỡ lộ sườn, buồm son rách. dai/rong: hệ số dài/rộng
    (thân gốc dài ~92 px logic). can=True: vết răng Ngư Tinh cắn ở giữa thân."""
    T = Bien(cx, cy, k, lat, goc)
    sx, sy = dai, rong

    def S(p):
        return (p[0] * sx, p[1] * sy)
    if bong:
        sh = T.ds([S(p) for p in [(-44, 2), (44, 2), (38, 10), (-38, 10)]])
        bong_gach(tr, [(x + 18, y + 12) for x, y in sh])
    H = Hinh(T, 0.9)
    if buom:
        sail = [S(p) for p in [(-6, -12), (14, -24), (21, -10), (12, -7), (16, -2), (2, -4), (-4, -1)]]
        H.phan(sail, SON)
        H.gach(sail, khoang=1.1, day=0.42, tu=0.5)
        H.net([S((-6, -12)), S((18, -29))], 1.3)
    hull = muot([S(p) for p in [(-44, -15), (-36, -5), (-20, 1), (0, 3), (20, 1), (36, -5), (42, -14), (36, -9), (20, -6), (0, -5),
                                (-20, -6), (-36, -9)]], 5, kin=True)
    H.khoi(hull)
    band = [S(p) for p in [(-34, -6.5), (-20, -2.6), (0, -1.6), (20, -2.6), (34, -6.5)]]
    H.khac(band, 0.6, het=True)
    B = muot(band, 6)
    for i in range(2, len(B) - 2, 3):
        x, y = B[i]
        H.khac_poly([(x - 1.3, y + 0.6), (x + 1.3, y + 0.6), (x, y + 2.2)], het=True)
    for x in (-24, -12, 0, 12, 24):
        x2 = x * sx
        y = (-0.6 + abs(x) * 0.05) * sy
        c = tron(x2, y - 3.6 * sy, 0.9, n=10)
        H.khac(c + [c[0]], 0.35, het=True)
    # chỗ vỡ lộ sườn
    H.khac_poly([S(p) for p in [(4, -4.8), (12, -5.6), (10, 1.8), (6, 2.2)]], het=True)
    for x in (5.5, 8.0, 10.5):
        H.net([S((x, -5.6)), S((x - 0.6, 2.4))], 0.8)
    if can:
        # vết răng Ngư Tinh: hàng tam giác khuyết ở mép trên thân
        for i, x in enumerate((-16, -12.5, -9, -5.5)):
            xx = x * sx
            H.khac_poly([(xx - 1.6, -5.2 * sy), (xx + 1.6, -5.2 * sy), (xx, -1.8 * sy)], het=True)
    # mũi đầu chim Lạc
    H.net([S((-44, -15)), S((-48, -21)), S((-46, -25))], 2.6, 1.8, muot_n=3)
    hx, hy = S((-46.5, -25.5))
    H.khoi(tron(hx, hy, 2.4))
    H.khoi([S((-48.5, -26.0)), S((-58, -23.5)), S((-48.4, -24.2))])
    ex, ey = S((-46.2, -26.0))
    H.phan(tron(ex, ey, 0.8, n=8), TRANG, vien=0.3)
    # đuôi lông chim
    for a in (-60, -40, -20):
        r = math.radians(a)
        p0 = S((42, -14))
        H.net([p0, (p0[0] + math.cos(r) * 9, p0[1] + math.sin(r) * 9)], 1.8, 0.4)
    H.in_len(tr)


# ---------------------------------------------------------------- lưới chài, cọc tre, cọc đáy

def coc_tre(H, x, y0, y1, nghieng=0.0, rong=1.6):
    H.net([(x, y0), (x + nghieng, y1)], rong, rong * 0.85)
    n = int(abs(y1 - y0) / 5)
    for i in range(1, n):
        t = i / n
        xx = x + nghieng * t
        yy = y0 + (y1 - y0) * t
        H.khac([(xx - rong * 0.5, yy), (xx + rong * 0.5, yy)], 0.35, het=True)
    H.khac([(x + 0.3, y0 - 0.5), (x + nghieng * 0.9 + 0.3, y1 + 2)], 0.3, het=True)


def coc_day(tr, cx, cy, k=4.0, seed=0, cao=24.0):
    """Cọc đáy `|` (chặn đi, KHÔNG chặn đạn — THIET_KE_MAN §3.3: thấp, mảnh, nhìn xuyên được): hai cọc tre buộc chéo,
    dây buộc nghệ; chân ở (cx, cy) = giữa đáy ô."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-3, 0), (3, 0), (14, 9), (9, 10)]), khoang=6, day=2.2, a=0.65)
    bong_dat(tr, cx, cy, 7 * k, 2.4 * k, a=0.3)
    H = Hinh(T, 0.85, seed)
    n1 = rnd.uniform(-1.2, -0.4)
    coc_tre(H, -2.4, 0.5, -cao, nghieng=n1, rong=3.0)
    coc_tre(H, 2.6, 0.5, -cao * rnd.uniform(0.78, 0.92), nghieng=-n1 * 0.8, rong=2.6)
    H.khoi(tron(-2.4 + n1, -cao, 1.6, 0.8))
    # dây buộc
    yb = -cao * 0.55
    H.phan([(-3.6, yb - 0.8), (3.8, yb - 1.2), (3.8, yb + 0.6), (-3.6, yb + 1.0)], NGHE, vien=0.45)
    H.in_len(tr)


def luoi_chai(tr, cx, cy, k=4.0, lat=False, rong=1.0):
    """Ba cọc tre, lưới võng giữa, phao nghệ (trang trí bến). cy = chân cọc giữa."""
    T = Bien(cx, cy, k, lat)
    poles = [(-26 * rong, 2, -24), (0, 0, -30), (24 * rong, 3, -22)]
    for (x, yb, h) in poles:
        bong_gach(tr, T.ds([(x - 1, yb), (x + 1, yb), (x + 12, yb + 8), (x + 10, yb + 9)]), khoang=6, day=2.0, a=0.6)
    bong_dat(tr, *T(0, 6), 30 * k * rong, 4 * k, a=0.18)
    H = Hinh(T, 0.8)
    tops = [(x + 0.4, yb + h + 3) for (x, yb, h) in poles]
    for (a, b) in ((tops[0], tops[1]), (tops[1], tops[2])):
        pts = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + 6 * math.sin(math.pi * t)) for t in [i / 12 for i in range(13)]]
        H.net(pts, 0.7)
        bot = [(p[0], p[1] + 12 + 3 * math.sin(math.pi * i / 12)) for i, p in enumerate(pts)]
        H.net(bot, 0.5)
        for i in range(13):
            H.net([pts[i], bot[min(12, i + 2)]], 0.32)
            H.net([pts[i], bot[max(0, i - 2)]], 0.32)
        for i in (3, 6, 9):
            H.phan(tron(pts[i][0], pts[i][1] + 0.4, 1.4, n=10), NGHE, vien=0.45)
    for (x, yb, h) in poles:
        coc_tre(H, x, yb, yb + h, nghieng=0.6, rong=1.8)
    H.in_len(tr)


def luoi_giua_coc(tr, a, b, k=4.0, cao=14.0, seed=0):
    """Lưới đáy giăng giữa hai cọc đáy (a, b: chân cọc px): dây trên võng, mắt lưới chéo mảnh, phao nghệ."""
    T = Bien(0, 0, 1.0)
    H = Hinh(T, 0.0, seed)
    ax, ay = a
    bx, by = b
    n = 12
    top = [(ax + (bx - ax) * t, ay - cao * k + (by - ay) * t + 3 * k * math.sin(math.pi * t)) for t in [i / n for i in range(n + 1)]]
    bot = [(x, y + cao * 0.62 * k) for x, y in top]
    H.net(top, 0.7 * k)
    H.net(bot, 0.5 * k)
    for i in range(n + 1):
        H.net([top[i], bot[min(n, i + 2)]], 0.3 * k)
        H.net([top[i], bot[max(0, i - 2)]], 0.3 * k)
    H.in_len(tr, nen_giay=False)
    T2 = Bien(0, 0, 1.0)
    H2 = Hinh(T2, 0.45 * k)
    for i in (n // 3, 2 * n // 3):
        H2.phan(tron(top[i][0], top[i][1] + 1.5 * k, 1.4 * k, n=10), NGHE)
    H2.in_len(tr)


# ---------------------------------------------------------------- san hô, rong, sao biển, vỏ ốc (trang trí)

def san_ho(tr, cx, cy, k=4.0, seed=0, mau=SON_NHAT, vien=0.7):
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, vien)

    def nhanh(x, y, a, L, w, d):
        x2, y2 = x + math.cos(a) * L, y + math.sin(a) * L
        H.net([(x, y), ((x + x2) / 2 + rnd.uniform(-1, 1), (y + y2) / 2), (x2, y2)], w, w * 0.7)
        if d > 0:
            for da_ in (-0.55, 0.5):
                nhanh(x2, y2, a + da_ + rnd.uniform(-0.15, 0.15), L * 0.7, w * 0.75, d - 1)
        else:
            H.phan(tron(x2, y2, w * 1.25, n=8), NGHE if rnd.random() < 0.6 else TRANG, vien=0.45)
    for a in (-2.2, -1.75, -1.35, -0.95):
        nhanh(0, 0, a + rnd.uniform(-0.1, 0.1), 5.5, 2.6, 2)
    H.khoi(tron(0, 0.5, 4.5, 1.8))
    H.in_len(tr)


def rong_bien(tr, cx, cy, k=4.0, seed=0, n=4, a=0.55):
    """Rong biển: trang trí thuần, không viền, in mờ."""
    rnd = random.Random(seed)

    def f(v):
        for i in range(n):
            x = cx + (i - n / 2) * 2.2 * k
            L = rnd.uniform(6, 11) * k
            pts = [(x, cy)] + [(x + math.sin(j * 1.3 + i) * 1.6 * k, cy - L * j / 5) for j in range(1, 6)]
            v.net(muot(pts, 4), 1.5 * k, 0.3 * k)
    tr.muc(f, (cx - 14 * k, cy - 14 * k, cx + 14 * k, cy + 4 * k), a=a, lo=0.3)


def sao_bien(tr, x, y, k=4.0, goc=0.0, a=0.5):
    """Sao biển nghệ không viền (trang trí thuần, tương phản thấp)."""
    pts = []
    for i in range(10):
        r = (5.2 if i % 2 == 0 else 2.0) * k
        aa = goc - math.pi / 2 + i * math.pi / 5
        pts.append((x + math.cos(aa) * r, y + math.sin(aa) * r))
    P = muot(pts, 3, kin=True)
    tr.mau(lambda v: v.poly(P), _bb(P, 6), NGHE, a=a, lech=(0, 0), van=0.3)

    def g(v):
        for i in range(5):
            aa = goc - math.pi / 2 + i * 2 * math.pi / 5
            v.net([(x, y), (x + math.cos(aa) * 3.4 * k, y + math.sin(aa) * 3.4 * k)], 0.45 * k, 0.15 * k)
    tr.muc(g, _bb(P, 6), a=a * 0.6, lo=0.2)


def vo_oc(tr, x, y, k=4.0, goc=0.0, a=0.45):
    """Vỏ ốc xoắn rải trên cát (trang trí thuần)."""
    def f(v):
        v.net(xoan(x, y, 2.6 * k, 2.0, 30, goc=goc), 0.7 * k, 0.25 * k)
    tr.muc(f, (x - 4 * k, y - 4 * k, x + 4 * k, y + 4 * k), a=a, lo=0.2)


def dau_chan(tr, pts, k=4.0, a=0.2):
    def f(v):
        for i, (x, y) in enumerate(pts):
            s = -1 if i % 2 else 1
            v.elip(x + s * 5, y, 1.3 * k, 2.2 * k)
    tr.muc(f, _bb(pts, 20), a=a, lo=0.2)


# ---------------------------------------------------------------- cột chim Lạc, mặt trống

def chim_lac(H, x, y, s=1.0, lat=False):
    d = -1 if lat else 1
    body = [(x - 4 * s * d, y), (x + 3 * s * d, y - 2.2 * s), (x + 6 * s * d, y - 1 * s), (x + 3 * s * d, y + 1.6 * s)]
    H.khoi(muot(body, 3, kin=True))
    H.net([(x + 5 * s * d, y - 1.6 * s), (x + 7 * s * d, y - 4.2 * s), (x + 8.5 * s * d, y - 4.5 * s)], 1.6 * s, 1.0 * s)
    H.khoi([(x + 8.2 * s * d, y - 5.2 * s), (x + 17 * s * d, y - 3.0 * s), (x + 8.4 * s * d, y - 3.8 * s)])
    H.net([(x + 7.6 * s * d, y - 6.0 * s), (x + 4.6 * s * d, y - 9.5 * s)], 0.8 * s, 0.2 * s)
    for a in (150, 170, 190):
        r = math.radians(a)
        H.net([(x - 3.5 * s * d, y), (x - 3.5 * s * d + math.cos(r) * 7 * s * d, y + math.sin(r) * 7 * s)], 1.3 * s, 0.3 * s)
    H.net([(x, y - 1), (x - 2 * s * d, y - 7 * s), (x - 6 * s * d, y - 9 * s)], 1.4 * s, 0.4 * s, muot_n=3)
    H.khac([(x + 1 * s * d, y - 0.4 * s), (x - 2.4 * s * d, y + 0.2 * s)], 0.35 * s, het=True)


def cot_chim(tr, cx, cy, k=4.0, lat=False, cao=34, bong=True):
    """Cột gỗ khắc hoa văn, chim Lạc trên đỉnh. cy = chân cột."""
    T = Bien(cx, cy, k, lat)
    if bong:
        bong_gach(tr, T.ds([(-3, 0), (3, 0), (16, 10), (11, 11)]), khoang=6, day=2.2, a=0.7)
    H = Hinh(T, 0.85)
    H.khoi([(-3.2, 0), (3.2, 0), (2.6, -cao), (-2.6, -cao)])
    for i in range(int(cao / 6)):
        y = -3 - i * 6
        H.khac([(-2.4, y), (2.4, y)], 0.45, het=True)
        H.khac_poly([(-1.6, y - 1), (1.6, y - 1), (0, y - 4.2)], het=True)
    H.phan([(-4.6, -cao), (4.6, -cao), (3.6, -cao - 2.6), (-3.6, -cao - 2.6)], NGHE, vien=0.6)
    chim_lac(H, 0, -cao - 4.0, 1.25, lat)
    H.in_len(tr)


def mat_trong(tr, cx, cy, r, sang=0.4, n_canh=14, quang=True, nhu=False):
    """Mặt trống đồng: sao 14 cánh, vòng tiếp tuyến, răng cưa, chim Lạc bay vòng. nhu=True: in nhũ (cửa mở / bậc Thần)."""
    if quang:
        tr.quang(cx, cy, r * 1.9, NGHE, a=0.35 + 0.4 * sang, kieu="nhan", mu=2.0)
    tr.mau(lambda v: v.tron(cx, cy, r), (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6), NGHE, a=0.95, lech=(2, 1))
    if nhu:
        from kg_mau import NHU, NHU_SANG
        m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, r * 0.84), (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6))
        tr.phu(m, x0, y0, NHU, 0.55)
        rnd = random.Random(int(cx * 7 + cy))

        def hat(v):
            for _ in range(int(r * 0.9)):
                a = rnd.uniform(0, 6.283)
                d = r * math.sqrt(rnd.random()) * 0.84
                x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
                s = rnd.uniform(0.012, 0.03) * r
                v.poly([(x - s, y), (x, y - s * 0.35), (x + s, y), (x, y + s * 0.35)])
                v.poly([(x, y - s), (x + s * 0.35, y), (x, y + s), (x - s * 0.35, y)])
        m, x0, y0 = tr.mat_na(hat, (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6))
        tr.phu(m, x0, y0, NHU_SANG, 0.95)

    def f(v):
        v.vong(cx, cy, r, r * 0.07)
        v.vong(cx, cy, r * 0.86, r * 0.025)
        v.vong(cx, cy, r * 0.62, r * 0.025)
        v.vong(cx, cy, r * 0.42, r * 0.025)
        for i in range(48):
            a = i / 48 * 6.2832
            a2 = (i + 0.5) / 48 * 6.2832
            a3 = (i + 1) / 48 * 6.2832
            v.poly([(cx + math.cos(a) * r * 0.86, cy + math.sin(a) * r * 0.86),
                    (cx + math.cos(a2) * r * 0.93, cy + math.sin(a2) * r * 0.93),
                    (cx + math.cos(a3) * r * 0.86, cy + math.sin(a3) * r * 0.86)])
        vong_tiep_tuyen(v, cx, cy, r * 0.52, 16, r * 0.075, r * 0.02)
        v.poly(sao_poly(cx, cy, n_canh, r * 0.4, r * 0.13))
        v.tron(cx, cy, r * 0.12, 0)
        v.tron(cx, cy, r * 0.06)
        for i in range(6):
            a = i / 6 * 6.2832 + 0.3
            x, y = cx + math.cos(a) * r * 0.74, cy + math.sin(a) * r * 0.74
            ta = a + math.pi / 2
            v.net([(x - math.cos(ta) * r * 0.09, y - math.sin(ta) * r * 0.09), (x + math.cos(ta) * r * 0.09, y + math.sin(ta) * r * 0.09)],
                  r * 0.035, r * 0.01)
            v.net([(x + math.cos(ta) * r * 0.06, y + math.sin(ta) * r * 0.06),
                   (x + math.cos(ta) * r * 0.14 + math.cos(a) * r * 0.02, y + math.sin(ta) * r * 0.14 + math.sin(a) * r * 0.02)],
                  r * 0.015, r * 0.005)
    tr.muc(f, (cx - r - 4, cy - r - 4, cx + r + 4, cy + r + 4), a=1.0, lo=0.35)


# ---------------------------------------------------------------- lửa, lò rèn, đe

def ngon_lua(tr, cx, cy, k=4.0, cao=1.0, seed=0, quang=True, pha=0.0):
    """Ngọn lửa son + lõi nghệ + lõi sáng (pha 0..1 = khung nhấp). quang=True: quầng nghệ nhân (chỉ cho cảnh nướng sẵn)."""
    if quang:
        tr.quang(cx, cy - 4 * k, 34 * k * cao, NGHE, a=0.5, kieu="nhan", mu=1.4)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.7, seed)
    s = cao
    w = math.sin(pha * 6.283) * 0.9
    outer = [(-5 * s, 0), (-6 * s + w * 0.3, -5 * s), (-3 * s + w, -9 * s), (-3.6 * s + w * 1.5, -13 * s), (-0.6 * s, -10 * s),
             (0.4 * s + w * 1.2, -17 * s), (2.8 * s, -10.5 * s), (4.6 * s - w, -13 * s), (5.6 * s, -6 * s), (5 * s, 0)]
    H.phan(muot(outer, 3, kin=True), SON)
    inner = [(-3 * s, 0), (-3.4 * s, -4 * s), (-1.2 * s + w * 0.5, -7 * s), (0.4 * s + w, -11 * s), (1.8 * s, -6.5 * s), (3.4 * s, -4.4 * s),
             (3 * s, 0)]
    H.phan(muot(inner, 3, kin=True), NGHE, vien=0.5)
    H.sang_poly(muot([(-1.4 * s, -0.5), (-1.2 * s, -3.4 * s), (0.3 * s + w * 0.4, -5.6 * s), (1.4 * s, -3 * s), (1.4 * s, -0.5)], 3, kin=True))
    H.in_len(tr, nen_giay=False)


def lo_lua(tr, cx, cy, k=4.0, seed=0, lua=True):
    """Bếp lửa đá của dân chài: vòng đá + củi (+ lửa nếu lua)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.8)
    for i in range(7):
        a = i / 7 * 6.2832
        x, y = math.cos(a) * 7, math.sin(a) * 3.2
        H.phan(tron(x, y, 2.4, 1.7), None)
        H.gach(tron(x, y, 2.4, 1.7), khoang=1.0, day=0.42, tu=0.5)
    H.net([(-5, 0.5), (5, -1.5)], 1.6)
    H.net([(-5, -1.5), (5, 0.8)], 1.6)
    H.in_len(tr)
    if lua:
        ngon_lua(tr, cx, cy - 1 * k, k, 1.0, seed)


def lo_ren(tr, cx, cy, k=4.0, chay=True, sat=True, rong=1.0):
    """Lò rèn đá: vòm đá xếp, miệng lò son/nghệ, khối sắt nung trên nóc (báo trước cách thắng trùm). cy = chân lò."""
    if chay:
        tr.quang(cx, cy - 8 * k, 40 * k, NGHE, a=0.55, kieu="nhan", mu=1.3)
    T = Bien(cx, cy, k)
    bong_dat(tr, cx + 3 * k, cy + 1 * k, 15 * k * rong, 4 * k, a=0.3)
    bong_gach(tr, T.ds([(-13 * rong, 0), (13 * rong, 0), (24 * rong, 9), (-2, 10)]))
    H = Hinh(T, 0.85)
    r = rong
    dome = muot([(-13 * r, 0), (-13 * r, -9), (-8 * r, -17), (0, -20), (8 * r, -17), (13 * r, -9), (13 * r, 0)], 4, kin=True)
    H.khoi(dome)
    for row, y in enumerate((-4, -9, -14)):
        H.khac([(-13 * r + row * 1.5, y), (13 * r - row * 1.5, y)], 0.5, het=True)
        for i in range(6 - row):
            x = (-11 + row * 2 + i * (22 - row * 4) / (5 - row) + (1.5 if row % 2 else 0)) * r
            H.khac([(x, y), (x, y - 5)], 0.5, het=True)
    mouth = muot([(-6, 0), (-6, -6), (0, -10), (6, -6), (6, 0)], 3, kin=True)
    H.phan(mouth, SON if chay else MUC, vien=0.8)
    if chay:
        H.phan(muot([(-4, 0), (-3.5, -4), (0, -7.5), (3.5, -4), (4, 0)], 3, kin=True), NGHE, vien=0.0)
        H.sang_poly(muot([(-2, 0), (-1.5, -2.5), (0, -4.5), (1.5, -2.5), (2, 0)], 3, kin=True))
    if sat:
        H.phan([(-5, -21), (5, -21), (6, -25.5), (-4, -26)], SON, vien=0.8)
        H.phan([(-3, -22), (3.4, -22), (4.0, -24.6), (-2.4, -24.8)], NGHE, vien=0.0)
    H.in_len(tr)


def de_ren(tr, cx, cy, k=4.0, rong=1.0):
    """Đe sắt lớn trên bệ đá + khối sắt nung đỏ + búa (điểm nhấn Lò Rèn Nguội). cy = chân bệ."""
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-30 * rong, 0), (30 * rong, 0), (44 * rong, 10), (-16, 12)]))
    H = Hinh(T, 0.9)
    # bệ đá
    be = [(-28 * rong, 0), (28 * rong, 0), (26 * rong, -10), (-26 * rong, -10)]
    H.phan(be, GIAY_TOI)
    H.gach(be, khoang=1.1, day=0.45, tu=0.45)
    for x in (-14, 0, 14):
        H.khac([(x * rong, -10), (x * rong + 1, 0)], 0.4)
    # đe
    de = [(-20 * rong, -10), (16 * rong, -10), (16 * rong, -16), (26 * rong, -20), (30 * rong, -24), (-22 * rong, -24), (-24 * rong, -20),
          (-14 * rong, -16), (-14 * rong, -10)]
    H.khoi(de)
    H.khac([(-20 * rong, -22.5), (26 * rong, -22.5)], 0.5, het=True)
    H.khac([(-10 * rong, -14), (-10 * rong, -20)], 0.4, het=True)
    # khối sắt nung
    H.phan([(-6, -24), (8, -24), (9, -29), (-5, -29.5)], SON, vien=0.8)
    H.phan([(-3.5, -25), (5.6, -25), (6.2, -28), (-2.8, -28.2)], NGHE, vien=0.0)
    H.sang([(-2, -26.5), (4, -26.6)], 0.6, 0.3)
    # búa dựa
    H.net([(18 * rong, -24), (30 * rong, -8)], 1.4)
    H.phan([(14 * rong, -28), (22 * rong, -24), (20 * rong, -21), (12 * rong, -25)], None)
    H.in_len(tr)


# ---------------------------------------------------------------- mỏ neo, thuyền thúng, sò ngọc, thạch nhũ

def mo_neo(tr, cx, cy, k=4.0, goc=0.35):
    """Mỏ neo gỉ cắm nghiêng (Ngư Tinh kéo đứt thuyền) + đoạn xích. cx, cy = tâm."""
    T = Bien(cx, cy, k, False, goc)
    H = Hinh(T, 0.9)
    H.net([(0, -12), (0, 9)], 2.6)
    H.phan(tron(0, -14, 3.0, n=14), None, vien=0.9)
    H.khac(tron(0, -14, 1.2, n=10) + [tron(0, -14, 1.2, n=10)[0]], 0.6, het=True)
    H.net([(-6, -8), (6, -8)], 2.0)
    arm = [(-11, 2), (-9, 7), (-4, 10), (0, 10.5), (4, 10), (9, 7), (11, 2)]
    H.net(arm, 2.6, 2.6, muot_n=4)
    for s in (-1, 1):
        H.khoi([(s * 11.8, 0.5), (s * 14.5, 4.5), (s * 9.5, 4.0)])
    H.khac([(-0.5, -10), (-0.5, 7)], 0.5)
    # gỉ: chấm son nhạt
    rnd = random.Random(int(cx))
    for _ in range(6):
        x, y = rnd.uniform(-1, 1), rnd.uniform(-10, 8)
        H.nen(tron(x, y, 0.7, n=6), SON)
    H.in_len(tr)


def thuyen_thung(tr, cx, cy, k=4.0, seed=0):
    """Thuyền thúng tròn đan tre neo trên nước (trang trí, Bến Chài)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.85, seed)
    out = tron(0, 0, 13, 9.5, n=24)
    H.phan(out, GIAY_TOI)
    H.phan(tron(0, -1.2, 10.5, 7.2, n=22), NGHE_NHAT, vien=0.6)
    for i in range(-4, 5):
        H.net([(i * 2.3 - 3, -7), (i * 2.3 + 3, 6)], 0.32)
        H.net([(i * 2.3 + 3, -7), (i * 2.3 - 3, 6)], 0.32)
    H.gach(out, khoang=1.1, day=0.42, tu=0.55)
    H.net([(-6, -2), (9, -12)], 1.0)
    H.in_len(tr)


def ngoc_trai(tr, cx, cy, k=4.0):
    """Sò tai tượng lớn mở, ngọc trai điệp giữa đầm (gợi Long Cung)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9)
    duoi = muot([(-13, 0), (-10, 5), (0, 7), (10, 5), (13, 0), (0, 2)], 3, kin=True)
    H.phan(duoi, GIAY_TOI)
    tren = muot([(-13, -1), (-11, -9), (-4, -13), (4, -13), (11, -9), (13, -1), (0, -4)], 3, kin=True)
    H.phan(tren, GIAY)
    for x in (-8, -4, 0, 4, 8):
        H.net([(x * 0.4, -3), (x, -12)], 0.45)
        H.net([(x * 0.4, 2.5), (x, 6)], 0.45)
    H.gach(tren, khoang=1.1, day=0.4, tu=0.6)
    H.phan(tron(0, -1.2, 3.6, n=18), TRANG, vien=0.6)
    H.sang_poly(tron(-1.2, -2.4, 1.0, n=10))
    H.in_len(tr)


def thach_nhu(tr, cx, cy, k=4.0, seed=0, rong=1.0):
    """Măng đá hang ngầm: khối mực nhọn, vân dọc đục, mặt trên giấy ố. cy = chân."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-12 * rong, 0), (12 * rong, 0), (24, 8), (0, 9)]))
    H = Hinh(T, 0.9, seed)
    for j, (dx, h, w) in enumerate(((-6, 26, 6), (3, 34, 7), (10, 18, 5))):
        x = dx * rong
        P = [(x - w, 0), (x - w * 0.6, -h * 0.5), (x - 1.2, -h), (x + 1.2, -h), (x + w * 0.6, -h * 0.5), (x + w, 0)]
        H.khoi(muot(P, 3, kin=True))
        for i in range(3):
            xx = x + rnd.uniform(-w * 0.5, w * 0.5)
            H.khac([(xx, -h * rnd.uniform(0.2, 0.5)), (xx + rnd.uniform(-1, 1), -2)], 0.5, het=True)
        H.sang([(x - w * 0.5, -h * 0.35), (x - 0.8, -h * 0.9)], 0.5, 0.2)
    H.in_len(tr)


def nhim_bien(tr, cx, cy, k=4.0, seed=0):
    """Nhím biển `^` (bẫy, có luật → có viền): thân mực tròn, gai mực tỏa, đỉnh gai son, vòng điệp."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.6, seed)
    for i in range(18):
        a = i / 18 * 6.283 + rnd.uniform(-0.1, 0.1)
        L = rnd.uniform(5.5, 7.5)
        H.net([(math.cos(a) * 2.5, math.sin(a) * 1.9), (math.cos(a) * L, math.sin(a) * L * 0.75)], 0.9, 0.15)
    H.khoi(tron(0, 0, 3.6, 2.8, n=16))
    H.khac(tron(0, -0.6, 1.6, 1.1, n=10) + [tron(0, -0.6, 1.6, 1.1, n=10)[0]], 0.35, het=True)
    for i in range(6):
        a = i / 6 * 6.283
        H.nen(tron(math.cos(a) * 6.2, math.sin(a) * 4.6, 0.7, n=6), SON)
    H.in_len(tr, nen_giay=False)


def than_hong(tr, cx, cy, k=4.0, seed=0):
    """Than hồng `^` ở xưởng rèn: cục mực có khe nứt son/nghệ."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.6, seed)
    for j in range(4):
        x, y = rnd.uniform(-4, 4), rnd.uniform(-2.5, 2.5)
        P = khoi_tron(x, y, rnd.uniform(2.4, 3.6), rnd.uniform(1.8, 2.6), 8, 0.3, seed + j)
        H.khoi(P)
        H.nen([(x - 1.6, y), (x + 0.4, y - 1.2), (x + 1.8, y + 0.4), (x, y + 0.6)], SON)
        H.khac([(x - 1.4, y), (x + 1.4, y + 0.2)], 0.4)
    H.in_len(tr, nen_giay=False)
    tr.quang(cx, cy, 9 * k, NGHE, a=0.35, kieu="nhan", mu=1.4)


# ---------------------------------------------------------------- tiền cảnh: lá dừa

def la_dua(tr, x, y, k=4.0, goc=-0.6, dai=60, seed=0, cong=0.35):
    """Tàu lá dừa che tiền cảnh (bóng mực đặc, lá chét thuôn) — tạo chiều sâu, khung hình. In lên lớp trong suốt."""
    T = Bien(x, y, k, False, goc)
    H = Hinh(T, 0.0, seed)
    spine = [(i / 12 * dai, cong * (i / 12 * dai) ** 2 / dai) for i in range(13)]
    H.net(spine, 2.2, 0.6, muot_n=3)
    S = muot(spine, 4)
    for i in range(3, len(S) - 1, 3):
        p = S[i]
        t = i / len(S)
        L = (14 + 10 * math.sin(math.pi * t)) * (1 - 0.3 * t)
        for s in (-1, 1):
            a0 = math.atan2(S[i + 1][1] - p[1], S[i + 1][0] - p[0]) + s * (0.9 - 0.3 * t)
            q = (p[0] + math.cos(a0) * L, p[1] + math.sin(a0) * L + 3)
            m = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 + 2.5)
            H.net([p, m, q], 0, wfn=lambda u: 1.9 * math.sin(math.pi * min(1, u * 1.1)) ** 0.6 + 0.15, muot_n=3)
    H.in_len(tr, nen_giay=False, lo=0.25)


# ---------------------------------------------------------------- vũng triều, cầu, đèn đá, bàn thờ

def vung_trieu(tr, cx, cy, rx, ry, seed=0, k=4.0):
    """Vũng nước triều trang trí (lề dưới phòng): chàm, gợn đục, vành mực, đá viền nhỏ."""
    P = khoi_tron(cx, cy, rx, ry, 12, 0.18, seed)

    def f(v):
        v.poly(P)
        for i in range(3):
            from kg_khac import cung
            v.net(cung(cx - rx * 0.2 + i * rx * 0.2, cy - ry * 0.1 + i * ry * 0.25, rx * (0.35 - i * 0.07), 3.6, 5.8, 10), 3, 2, v=0)
    tr.mau(f, _bb(P, 8), CHAM, a=0.9, lech=(0, 0), van=0.3)
    tr.muc(lambda v: v.duong(P + [P[0]], 4), _bb(P, 10), a=1.0)
    rnd = random.Random(seed)
    for i in range(7):
        a = i / 7 * 6.283 + rnd.uniform(-0.2, 0.2)
        x, y = cx + math.cos(a) * rx * 1.05, cy + math.sin(a) * ry * 1.05
        da_nho(tr, x, y, rnd.uniform(16, 26), rnd.uniform(10, 15), seed + i)


def da_nho(tr, cx, cy, rx, ry, seed=0, cao=10):
    """Hòn đá nhỏ 3/4 (vector): mặt trên giấy, mặt trước mực, gạch bóng dưới-phải."""
    P = run(muot(khoi_tron(cx, cy, rx, ry, 8, 0.3, seed), 4, kin=True), 1.6, 6, seed)
    sh = [(x + 10, y + cao + 6) for x, y in P]
    tr.gach(lambda v: v.poly(sh), _bb(sh, 6), goc=-0.785, khoang=7, day=2.2, a=0.6, seed=seed)

    def f(v):
        t = 0
        while t <= cao:
            v.poly([(x, y + t) for x, y in P])
            t += 2
        v.poly(P, 0)
        v.duong(P + [P[0]], 3.2)
    tr.muc(f, _bb(P, cao + 12), a=1.0, mep=0.35, lo=0.5)
    xs = [p[0] for p in P]
    ys = [p[1] for p in P]
    w_, h_ = max(xs) - min(xs), max(ys) - min(ys)

    def bm(v):
        v.poly([(cx + (x - cx) * 0.9, cy + (y - cy) * 0.9) for x, y in P])
        v.poly([(x - w_ * 0.25, y - h_ * 0.32) for x, y in P], 0)
    tr.gach(bm, _bb(P, 8), goc=-0.785, khoang=7, day=2.0, a=0.75, seed=seed + 1)


def den_da(tr, cx, cy, k=4.0, lua=False, seed=0):
    """Cột đèn đá đặt bát dầu đồng (phòng Miếu, ô `#` đứng riêng). cy = đáy ô. Lửa vẽ riêng (khung động)."""
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-5, 0), (5, 0), (16, 8), (8, 9)]))
    bong_dat(tr, cx, cy - 1 * k, 7 * k, 2.4 * k, a=0.28)
    H = Hinh(T, 0.85, seed)
    H.phan([(-6, 0), (6, 0), (5, -3), (-5, -3)], GIAY_TOI)
    H.phan([(-3.6, -3), (3.6, -3), (3.0, -17), (-3.0, -17)], GIAY)
    H.gach([(-3.6, -3), (3.6, -3), (3.0, -17), (-3.0, -17)], khoang=1.0, day=0.4, tu=0.55)
    for y in (-7, -11, -15):
        H.khac([(-3, y), (3, y)], 0.35)
    H.phan([(-6.5, -17), (6.5, -17), (5, -20.5), (-5, -20.5)], NGHE, vien=0.7)
    H.khac([(-4.6, -18.8), (4.6, -18.8)], 0.35, het=True)
    H.in_len(tr)
    if lua:
        ngon_lua(tr, cx, cy - 20.5 * k, k * 0.55, 1.0, seed, quang=False)


def am_mieu(tr, cx, cy, k=4.0, sang=0.0, seed=0):
    """Miếu Bà ven biển: am đá nhỏ mái thuyền Đông Sơn (không mái cong kiểu chùa — 06 §4.6), bàn thờ đá, bát hương đồng,
    3 nén nhang (đầu son nhấp theo `sang`). Không vẽ tượng thần. cy = đáy khối 2 × 2 ô."""
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-16, 0), (16, 0), (30, 10), (-4, 12)]))
    bong_dat(tr, cx, cy - 1 * k, 18 * k, 4 * k, a=0.3)
    H = Hinh(T, 0.9, seed)
    # bệ đá 2 bậc
    H.phan([(-17, 0), (17, 0), (16, -4), (-16, -4)], GIAY_TOI)
    H.gach([(-17, 0), (17, 0), (16, -4), (-16, -4)], khoang=1.0, day=0.4, tu=0.5)
    H.phan([(-14, -4), (14, -4), (13, -8), (-13, -8)], GIAY)
    # thân am (hộp đá)
    than = [(-11, -8), (11, -8), (11, -26), (-11, -26)]
    H.phan(than, GIAY)
    H.gach(than, khoang=1.0, day=0.4, tu=0.62)
    # cửa am tối (không tượng)
    H.khoi(muot([(-5, -8), (-5, -18), (0, -21.5), (5, -18), (5, -8)], 3, kin=True))
    # hoa văn răng cưa dải ngang
    for i in range(9):
        x = -10 + i * 2.5
        H.khac_poly([(x, -23.2), (x + 2.3, -23.2), (x + 1.15, -25)], het=False)
    # mái hình thuyền Đông Sơn (hai đầu cong như mũi thuyền, KHÔNG đao cong chùa)
    mai = [(-17, -26), (17, -26), (19, -31), (14, -29), (0, -30.5), (-14, -29), (-19, -31)]
    H.khoi(muot(mai, 3, kin=True))
    H.khac([(-14, -27.6), (14, -27.6)], 0.4, het=True)
    # bát hương đồng + nhang
    H.phan(muot([(-4, -8), (-4.6, -11), (4.6, -11), (4, -8)], 2, kin=True), NGHE, vien=0.6)
    for i, x in enumerate((-2, 0, 2)):
        H.net([(x, -11), (x + (i - 1) * 0.4, -16.5)], 0.45)
    H.in_len(tr)
    if sang > 0:
        def dau(v):
            for i, x in enumerate((-2, 0, 2)):
                xx, yy = T(x + (i - 1) * 0.4, -16.8)
                v.tron(xx, yy, 0.55 * k)
        m, x0, y0 = tr.mat_na(dau, (cx - 6 * k, cy - 20 * k, cx + 6 * k, cy - 14 * k))
        tr.phu(m, x0, y0, SON, 0.6 + 0.4 * sang)


# ---------------------------------------------------------------- đạo cụ sàn rải theo seed + điểm nhấn sàn lớn (review M1 lượt 1)
# Luật đọc được (THIET_KE_MAN §3.4): đây là TRANG TRÍ THUẦN nằm bẹp trên cát — KHÔNG viền mực khép kín, không bóng đổ, không mặt
# 3/4; in bằng mảng giấy ố / nghệ nhạt + nét mực hở (a ≤ 0,6) → đọc ở 33% mà không bị nhầm thành vật cản.

def go_troi(tr, cx, cy, k=4.0, goc=0.0, dai=1.0, seed=0):
    """Khúc gỗ trôi dạt nằm bẹp: mảng giấy ố, vân gỗ mực hở, mấu cành, một đầu gãy tua."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k, False, goc)
    L = 13.0 * dai
    P = T.ds(muot([(-L, -1.8), (-L * 0.4, -2.6), (L * 0.5, -2.2), (L, -1.4), (L + 1.2, 0.2), (L, 1.6), (0, 2.6), (-L, 1.8),
                   (-L - 1.4, 0.0)], 3, kin=True))
    tr.mau(lambda v: v.poly(P), _bb(P, 6), GIAY_TOI, a=0.85, lech=(0, 0), van=0.5)

    def van(v):
        for y in (-1.2, 0.2, 1.4):
            x0 = -L * rnd.uniform(0.7, 0.95)
            x1 = L * rnd.uniform(0.5, 0.9)
            v.net(T.ds([(x0, y), ((x0 + x1) / 2, y + rnd.uniform(-0.5, 0.5)), (x1, y + rnd.uniform(-0.3, 0.3))]), 0.5 * k, 0.15 * k)
        v.net(T.ds([(-L, 2.2), (L * 0.6, 2.7), (L, 1.8)]), 0.9 * k, 0.4 * k)        # mép dưới đậm (bóng dưới-phải, hở)
        for x in (-L * 0.3, L * 0.35):
            v.net(T.ds(xoan(x, -0.4, 1.0, 1.2, 12)), 0.45 * k)
        for j in range(4):                                                         # đầu gãy tua
            y = -1.5 + j
            v.net(T.ds([(L * 0.98, y * 0.9), (L + 2.2, y * 1.1 + rnd.uniform(-0.4, 0.4))]), 0.5 * k, 0.1 * k)
    tr.muc(van, _bb(P, 10), a=0.75, lo=0.3)
    # gạch bóng nửa dưới-phải của khúc gỗ (đọc khối ở 33% mà không cần viền khép)
    Q = T.ds([(-L * 0.6, 0.6), (L, 0.2), (L, 1.6), (0, 2.6), (-L * 0.6, 2.0)])
    tr.gach(lambda v: v.poly(Q), _bb(Q, 6), goc=-0.785, khoang=0.9 * k, day=0.35 * k, a=0.6, seed=seed)


def cuon_thung(tr, cx, cy, k=4.0, seed=0):
    """Cuộn thừng gai bỏ quên: vòng xoắn dày, nét xoắn sợi, một đầu thừng thò ra."""
    rnd = random.Random(seed)
    pts = xoan(cx, cy, 6.2 * k, 2.6, 70, goc=rnd.uniform(0, 6.28))
    tr.mau(lambda v: v.net(pts, 2.2 * k, 1.6 * k), (cx - 9 * k, cy - 9 * k, cx + 9 * k, cy + 9 * k), NGHE_NHAT, a=0.9, lech=(0, 0), van=0.4)

    def soi(v):
        for i in range(2, len(pts) - 1, 3):
            (x0, y0), (x1, y1) = pts[i - 1], pts[i + 1]
            dx, dy = x1 - x0, y1 - y0
            L = math.hypot(dx, dy) or 1
            nx, ny = -dy / L, dx / L
            x, y = pts[i]
            v.net([(x - nx * 0.9 * k + dx * 0.2, y - ny * 0.9 * k + dy * 0.2), (x + nx * 0.9 * k - dx * 0.2, y + ny * 0.9 * k - dy * 0.2)],
                  0.35 * k, 0.35 * k)
        ex, ey = pts[0]
        g = rnd.uniform(0, 6.28)
        v.net([(ex, ey), (ex + math.cos(g) * 7 * k, ey + math.sin(g) * 5 * k), (ex + math.cos(g + 0.5) * 12 * k, ey + math.sin(g + 0.5) * 8 * k)],
              1.2 * k, 0.4 * k, muot_n=4)
    tr.muc(soi, (cx - 22 * k, cy - 22 * k, cx + 22 * k, cy + 22 * k), a=0.72, lo=0.3)


def vo_so_vun(tr, cx, cy, k=4.0, seed=0, n=5):
    """Cụm vỏ sò quạt vỡ (giấy điệp, gân mực hở)."""
    rnd = random.Random(seed)
    for _ in range(n):
        x, y = cx + rnd.uniform(-9, 9) * k, cy + rnd.uniform(-5, 5) * k
        g = rnd.uniform(-1.0, 1.0) - math.pi / 2
        r = rnd.uniform(2.4, 3.6) * k
        P = [(x, y)] + [(x + math.cos(g + t) * r, y + math.sin(g + t) * r) for t in np.linspace(-0.9, 0.9, 9)]
        tr.sang(lambda v, P=P: v.poly(P), _bb(P, 4), GIAY, a=0.9)

        def gan(v, x=x, y=y, g=g, r=r):
            for t in np.linspace(-0.7, 0.7, 4):
                v.net([(x, y), (x + math.cos(g + t) * r * 0.95, y + math.sin(g + t) * r * 0.95)], 0.35 * k, 0.15 * k)
            v.net([(x + math.cos(g + t) * r, y + math.sin(g + t) * r) for t in np.linspace(-0.9, 0.9, 9)], 0.4 * k)
        tr.muc(gan, _bb(P, 6), a=0.5, lo=0.2)


def xuong_ca_lon(tr, cx, cy, k=4.0, goc=0.0, dai=1.0, seed=0):
    """ĐIỂM NHẤN SÀN LỚN: bộ xương cá lớn Ngư Tinh ăn còn trơ, vùi nửa trong cát (≈ 5 × 3 ô): sống lưng đốt điệp, sườn cong hở,
    sọ có hốc mắt mực, đuôi tua. Bẹp trên cát, không viền khép, không bóng (trang trí — không chặn)."""
    T = Bien(cx, cy, k, False, goc)
    L = 34.0 * dai

    def song(t):
        return (-L + 2 * L * t, 2.2 * math.sin(t * math.pi * 1.6 + 0.4))
    cat = T.ds(run(muot(khoi_tron(0, 0, L * 1.08, 13, 12, 0.22, seed), 3, kin=True), 1.6, 5, seed))
    tr.mau(lambda v: v.poly(cat), _bb(cat, 8), GIAY_TOI, a=0.9, lech=(0, 0), van=0.4)
    suon = []
    for i in range(9):
        t = 0.24 + i * 0.07
        x, y = song(t)
        h = 12.5 * math.sin(math.pi * (t - 0.12) / 0.8) + 2
        for s in (-1, 1):
            suon.append([(x, y), (x - 3.2, y + s * h * 0.55), (x - 5.6 - i * 0.3, y + s * h)])
    bb = _bb(cat, 40)

    def ve_suon(v):
        for P in suon:
            v.net(T.ds(muot(P, 4)), 2.1 * k, 0.8 * k)
    tr.sang(ve_suon, bb, GIAY, a=0.95)

    def vien_suon(v):
        for P in suon:
            Q = muot(P, 4)
            v.net(T.ds([(x + 0.9, y + 0.8) for x, y in Q]), 0.6 * k, 0.2 * k)
    tr.muc(vien_suon, bb, a=0.8, lo=0.3)
    dot = [song(t) for t in np.linspace(0.08, 0.95, 16)]

    def ve_dot(v):
        for x, y in dot:
            v.poly(T.ds(tron(x, y, 2.6, 2.0, n=10)))
    tr.sang(ve_dot, bb, TRANG, a=0.95)

    def khe(v):
        for (x0, y0), (x1, y1) in zip(dot, dot[1:]):
            mx, my = (x0 + x1) / 2, (y0 + y1) / 2
            v.net(T.ds([(mx, my - 1.6), (mx, my + 1.6)]), 0.55 * k, 0.55 * k)
        for x, y in dot[::2]:
            v.net(T.ds([(x + 0.4, y + 1.7), (x + 1.6, y + 1.2)]), 0.4 * k)
    tr.muc(khe, bb, a=0.6, lo=0.3)
    sx, sy = song(0.97)
    so = muot([(sx - 2, sy - 6), (sx + 6, sy - 7), (sx + 13, sy - 3.5), (sx + 14, sy + 1.5), (sx + 8, sy + 5.5), (sx - 1, sy + 5)], 3, kin=True)
    tr.sang(lambda v: v.poly(T.ds(so)), bb, GIAY, a=0.95)

    def so_muc(v):
        v.poly(T.ds(tron(sx + 4.5, sy - 2.4, 2.2, 1.8, n=12)))
        v.net(T.ds([(sx + 2, sy + 2.2), (sx + 13, sy + 1.2)]), 0.6 * k)
        for i in range(5):
            x = sx + 4 + i * 1.8
            v.net(T.ds([(x, sy + 1.6), (x + 0.4, sy + 3.4)]), 0.5 * k, 0.1 * k)
        v.net(T.ds([(x + 0.6, y + 0.8) for x, y in so[len(so) // 2:]]), 0.6 * k, 0.2 * k)
    tr.muc(so_muc, bb, a=0.7, lo=0.3)
    tx, ty = song(0.05)

    def duoi(v):
        for s in (-1, 1):
            v.net(T.ds([(tx, ty), (tx - 5, ty + s * 3.5), (tx - 9, ty + s * 7)]), 0.9 * k, 0.2 * k, muot_n=3)
    tr.muc(duoi, bb, a=0.55, lo=0.3)


def luoi_phoi(tr, x0, y0, x1, y1, k=4.0, seed=0):
    """ĐIỂM NHẤN SÀN LỚN: tấm lưới chài lớn trải phơi trên cát (≈ 4 × 3 ô), mép võng, phao nghệ, đá chặn góc — bẹp, không viền."""
    rnd = random.Random(seed)
    nx_, ny_ = 9, 6
    dx_, dy_ = (x1 - x0) * 0.16, (y1 - y0) * 0.22
    goc = [(x0 + rnd.uniform(0, dx_), y0 + rnd.uniform(dy_ * 0.5, dy_ * 1.5)), (x1 - rnd.uniform(0, dx_), y0 + rnd.uniform(-dy_ * 0.2, dy_ * 0.4)),
           (x1 - rnd.uniform(dx_ * 0.6, dx_ * 1.6), y1 - rnd.uniform(0, dy_)), (x0 + rnd.uniform(-dx_ * 0.2, dx_ * 0.5), y1 - rnd.uniform(dy_, dy_ * 1.8))]

    def pt(u, w):
        a = (goc[0][0] + (goc[1][0] - goc[0][0]) * u, goc[0][1] + (goc[1][1] - goc[0][1]) * u)
        b = (goc[3][0] + (goc[2][0] - goc[3][0]) * u, goc[3][1] + (goc[2][1] - goc[3][1]) * u)
        x = a[0] + (b[0] - a[0]) * w
        y = a[1] + (b[1] - a[1]) * w
        y += 34 * math.sin(math.pi * u) * (0.5 - abs(w - 0.5)) * (1 if w < 0.5 else -1)
        x += 26 * math.sin(math.pi * w) * (0.5 - abs(u - 0.5)) * (1 if u < 0.5 else -1)
        y += 10 * math.sin(u * 7.0 + w * 3.0)
        return (x, y)

    def mesh(v):
        for i in range(-ny_, nx_ + 1):
            a = [pt(min(1, max(0, (i + j) / nx_)), j / ny_) for j in range(ny_ + 1) if 0 <= i + j <= nx_]
            b = [pt(min(1, max(0, (i + ny_ - j) / nx_)), j / ny_) for j in range(ny_ + 1) if 0 <= i + ny_ - j <= nx_]
            for P in (a, b):
                if len(P) >= 2:
                    v.net(P, 0.42 * k)
        for j in range(21):
            pass
        v.net([pt(0, j / 20) for j in range(21)], 1.0 * k)
        v.net([pt(1, j / 20) for j in range(21)], 1.0 * k)
        v.net([pt(j / 20, 0) for j in range(21)], 1.0 * k)
        v.net([pt(j / 20, 1) for j in range(21)], 1.0 * k)
    tr.muc(mesh, (x0 - 40, y0 - 40, x1 + 40, y1 + 40), a=0.62, lo=0.3)
    for j in range(1, 6):
        x, y = pt(j / 6, 0)
        tr.mau(lambda v, x=x, y=y: v.tron(x, y, 2.0 * k), (x - 12, y - 12, x + 12, y + 12), NGHE, a=0.85, lech=(0, 0), van=0.2)
        tr.muc(lambda v, x=x, y=y: v.vong(x, y, 2.0 * k, 0.5 * k), (x - 12, y - 12, x + 12, y + 12), a=0.45, lo=0.2)
    for (x, y) in goc[2:]:
        tr.mau(lambda v, x=x, y=y: v.poly(khoi_tron(x, y, 4.5 * k, 3.2 * k, 8, 0.3, seed)), (x - 30, y - 30, x + 30, y + 30), GIAY_TOI,
               a=0.9, lech=(0, 0), van=0.3)
        tr.muc(lambda v, x=x, y=y: v.net([(x - 3 * k, y + 2.6 * k), (x + 4 * k, y + 2.2 * k)], 0.8 * k, 0.3 * k),
               (x - 30, y - 30, x + 30, y + 30), a=0.5, lo=0.2)


# ---------------------------------------------------------------- trang trí bẹp thêm (chơi thử lượt 2: "cát trống, đặt đồ dày hơn")

def bep_tan(tr, cx, cy, k=4.0, seed=0):
    """Bếp lửa trại đã tàn nằm bẹp: vòng 7 hòn sỏi giấy ố (nét hở), than củi chéo mực, tro chấm. Không lửa, không viền khép."""
    rnd = random.Random(seed)
    for i in range(7):
        a = i / 7 * math.tau + rnd.uniform(-0.2, 0.2)
        x, y = cx + math.cos(a) * 7.2 * k, cy + math.sin(a) * 4.6 * k
        P = [(x + math.cos(t) * 2.2 * k, y + math.sin(t) * 1.6 * k) for t in np.linspace(0, math.tau, 10)]
        tr.mau(lambda v, P=P: v.poly(P), _bb(P, 4), GIAY_TOI, a=0.8, lech=(0, 0), van=0.4)
        tr.muc(lambda v, P=P: v.net(P[5:10], 0.55 * k, 0.25 * k), _bb(P, 6), a=0.6, lo=0.2)
    g = rnd.uniform(0, math.pi)

    def than(v):
        for j in range(3):
            a = g + j * 1.05
            dx, dy = math.cos(a) * 5.2 * k, math.sin(a) * 3.0 * k
            v.net([(cx - dx, cy - dy), (cx + dx, cy + dy)], 1.5 * k, 0.9 * k)
        for _ in range(9):
            v.tron(cx + rnd.uniform(-4, 4) * k, cy + rnd.uniform(-2.4, 2.4) * k, rnd.uniform(0.25, 0.5) * k)
    tr.muc(than, (cx - 9 * k, cy - 7 * k, cx + 9 * k, cy + 7 * k), a=0.62, lo=0.35)


def luoi_phao(tr, cx, cy, k=4.0, seed=0):
    """Đống lưới phao vắt trên cát: mảng mắt lưới chéo méo (nét mực hở), dây giềng võng, 3–4 phao nghệ khắc vạch."""
    rnd = random.Random(seed)
    w, h = rnd.uniform(11, 15) * k, rnd.uniform(6, 8) * k
    g = rnd.uniform(-0.3, 0.3)
    c, s = math.cos(g), math.sin(g)

    def R(x, y):
        return (cx + x * c - y * s, cy + x * s + y * c)

    def mat(v):
        for i in range(-6, 7):
            x0 = i * w / 6
            v.net([R(x0 - h * 0.5, -h / 2 + rnd.uniform(-1, 1)), R(x0 + h * 0.5, h / 2)], 0.4 * k, 0.4 * k)
            v.net([R(x0 + h * 0.5, -h / 2 + rnd.uniform(-1, 1)), R(x0 - h * 0.5, h / 2)], 0.4 * k, 0.4 * k)
        v.net([R(-w / 2 - 4, -h / 2), R(0, -h / 2 + 2.4 * k), R(w / 2 + 4, -h / 2 - 1)], 0.8 * k, 0.6 * k, muot_n=4)
    m, x0, y0 = tr.mat_na(mat, (cx - w - 20, cy - h - 20, cx + w + 20, cy + h + 20))
    # chỉ giữ mắt lưới trong đống (mép elip méo)
    ys, xs = np.mgrid[y0:y0 + m.shape[0], x0:x0 + m.shape[1]]
    u = ((xs - cx) * c + (ys - cy) * s) / (w / 2 + 2)
    vv = (-(xs - cx) * s + (ys - cy) * c) / (h / 2 + 2)
    m = m * ((u * u + vv * vv) < 1.0 + 0.25 * np.sin(xs * 0.05 + seed))
    tr.nhan(m.astype(np.float32), x0, y0, MUC, 0.55, mep=0.2, lo=0.25)
    for j in range(rnd.randint(3, 4)):
        t = (j + 0.5) / 4 - 0.5
        x, y = R(t * w, -h / 2 + 2.2 * k * (1 - (2 * t) ** 2))
        P = tron(x, y, 1.8 * k, 1.3 * k, n=12)
        tr.mau(lambda v, P=P: v.poly(P), _bb(P, 4), NGHE, a=0.85, lech=(0, 0), van=0.2)
        tr.muc(lambda v, x=x, y=y: v.net([(x - 1.4 * k, y), (x + 1.4 * k, y)], 0.4 * k), (x - 3 * k, y - 3 * k, x + 3 * k, y + 3 * k), a=0.6)


def xac_thuyen(tr, cx, cy, k=4.0, goc=0.0, seed=0):
    """Xác thuyền chài vỡ nằm vùi cát (trang trí bẹp bên hồ Thuồng Luồng — "nơi thuyền chài từng bị kéo xuống"): hai mạn ván cong
    giấy ố + vân gỗ mực hở, 5 sườn gãy, cột buồm gãy nằm ngang, mảnh buồm chàm rách. Không viền khép, không bóng đổ."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k, False, goc)
    L = 22.0
    for sgn in (-1, 1):
        P = T.ds([(x, sgn * (4.2 + 3.6 * (1 - (x / L) ** 2))) for x in np.linspace(-L, L, 14)] +
                 [(x, sgn * (2.6 + 2.6 * (1 - (x / L) ** 2))) for x in np.linspace(L, -L, 14)])
        tr.mau(lambda v, P=P: v.poly(P), _bb(P, 6), GIAY_TOI, a=0.85, lech=(0, 0), van=0.55)
        Q = T.ds([(x, sgn * (4.2 + 3.6 * (1 - (x / L) ** 2))) for x in np.linspace(-L, L * 0.8, 12)])
        tr.muc(lambda v, Q=Q: v.net(Q, 0.9 * k, 0.5 * k), _bb(P, 10), a=0.7, lo=0.3)
    bb = (cx - 32 * k, cy - 32 * k, cx + 32 * k, cy + 32 * k)

    def suon(v):
        # sườn gãy (đứt ở giữa thân — thuyền vỡ)
        for x in np.linspace(-L * 0.7, L * 0.7, 5):
            r = 4.2 + 3.6 * (1 - (x / L) ** 2)
            a = rnd.uniform(0.25, 0.6)
            v.net(T.ds([(x, -r), (x + 0.6, -r * a)]), 0.8 * k, 0.4 * k)
            v.net(T.ds([(x, r), (x - 0.4, r * (a + 0.2))]), 0.8 * k, 0.4 * k)
        v.net(T.ds([(-2.0, 1.0), (18.0, 13.5)]), 1.3 * k, 0.9 * k)   # cột buồm gãy
    tr.muc(suon, bb, a=0.68, lo=0.3)
    B = T.ds([(4, 4.5), (15, 11.5), (12, 15.5), (8.5, 13.0), (6.5, 15.0), (2.5, 9.0)])
    tr.mau(lambda v: v.poly(B), _bb(B, 6), CHAM_NHAT, a=0.75, lech=(0, 0), van=0.35)
    tr.gach(lambda v: v.poly(B), _bb(B, 6), goc=-0.785, khoang=1.0 * k, day=0.35 * k, a=0.5, seed=seed)


# ---------------------------------------------------------------- M2: lò gạch, đống xỉ, kiện hàng, sạp chợ, sóng lớn

def lo_gach(tr, cx, cy, rong_u, cao_u, k=4.0, chay=True, mieng="truoc", seed=0):
    """Lò rèn GẠCH lớn phủ một khối ô (c1_12 Lò Rèn Nguội 3 × 3, c1_tru 2 × 3): thân hộp gạch mực đục mạch vữa trắng so le, vòm trên,
    ống khói đá có vành, thanh sắt nung gác trên nóc (son + lõi nghệ), miệng lò vòm (chay: son/nghệ/lõi trắng; nguội: mực + than xám).
    mieng: 'truoc' (miệng nhìn xuống) | 'trai' | 'phai' (miệng quay về ô L bên cạnh — phòng trùm). cx, cy = giữa đáy khối (px);
    rong_u / cao_u = bề ngang / chiều cao thân (px logic)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed)
    w2 = rong_u / 2
    top = -cao_u
    body = [(-w2, 0), (-w2, top + 6), (-w2 * 0.8, top + 1.5), (-w2 * 0.3, top - 1.5), (w2 * 0.3, top - 1.5), (w2 * 0.8, top + 1.5),
            (w2, top + 6), (w2, 0)]
    # ống khói (sau thân, lệch về phía không có miệng)
    ox = -w2 * 0.45 if mieng != "trai" else w2 * 0.45
    ong = [(ox - 4.5, top + 2), (ox + 4.5, top + 2), (ox + 3.6, top - 16), (ox - 3.6, top - 16)]
    H.khoi(ong)
    H.khoi([(ox - 5.4, top - 15), (ox + 5.4, top - 15), (ox + 5.4, top - 18.5), (ox - 5.4, top - 18.5)])
    for j in range(3):
        H.khac([(ox - 3.2, top - 3 - j * 4.5), (ox + 3.2, top - 3 - j * 4.5)], 0.35, het=True)
    H.khoi(muot(body, 2, kin=True))
    # mạch vữa gạch so le (đục trắng)
    n_hang = int((cao_u - 4) / 4.2)
    for r in range(n_hang):
        y = -2.2 - r * 4.2
        H.khac([(-w2 + 0.8, y), (w2 - 0.8, y)], 0.38, het=True)
        n_c = int(rong_u / 6.5)
        for i in range(n_c):
            x = -w2 + (i + (0.5 if r % 2 else 0.0)) * rong_u / n_c
            if -w2 + 1 < x < w2 - 1:
                H.khac([(x, y), (x, y - 4.2)], 0.38, het=True)
    # miệng lò
    if mieng == "truoc":
        mw, mh = min(9.0, rong_u * 0.24), min(11.0, cao_u * 0.42)
        mouth = muot([(-mw, 0), (-mw, -mh * 0.55), (-mw * 0.55, -mh * 0.92), (0, -mh), (mw * 0.55, -mh * 0.92), (mw, -mh * 0.55), (mw, 0)], 3, kin=True)
        mx = 0.0
    else:
        s = -1 if mieng == "trai" else 1
        mw, mh = 4.6, min(11.0, cao_u * 0.45)
        mx = s * (w2 - mw - 0.6)
        mouth = muot([(mx - mw, 0), (mx - mw, -mh * 0.6), (mx, -mh), (mx + mw, -mh * 0.6), (mx + mw, 0)], 3, kin=True)
    H.phan(mouth, SON if chay else MUC, vien=0.9)
    if chay:
        sc = 0.72
        H.phan([(mx + (x - mx) * sc, y * sc) for x, y in mouth], NGHE, vien=0.0)
        H.sang_poly([(mx + (x - mx) * 0.4, y * 0.42) for x, y in mouth])
    else:
        for j in range(4):
            H.phan(tron(mx - mw * 0.5 + j * mw * 0.33, -1.2, 1.4, 1.0), GIAY_TOI, vien=0.3)
    # vành đá chân lò + thanh sắt nung gác trên nóc
    H.phan([(-w2 - 1.5, -0.2), (w2 + 1.5, -0.2), (w2 + 1.0, 2.0), (-w2 - 1.0, 2.0)], GIAY_TOI)
    if chay:
        for j, dx in enumerate((-w2 * 0.15, w2 * 0.25)):
            H.phan([(dx - 5.5, top - 2.2 - j * 0.6), (dx + 5.5, top - 2.8 - j * 0.6), (dx + 5.8, top - 0.6 - j * 0.6), (dx - 5.2, top - 0.2 - j * 0.6)],
                   SON, vien=0.6)
            H.phan([(dx - 3.5, top - 1.9 - j * 0.6), (dx + 3.6, top - 2.4 - j * 0.6), (dx + 3.8, top - 1.2 - j * 0.6), (dx - 3.4, top - 0.9 - j * 0.6)],
                   NGHE, vien=0.0)
    else:
        H.net([(-w2 * 0.5, top - 1.4), (w2 * 0.5, top - 2.2)], 1.4)
    H.in_len(tr)
    return (cx + mx * k, cy - mh * 0.45 * k)


def dong_xi(tr, cx, cy, rong_u, k=4.0, seed=0):
    """Đống xỉ lò rèn (c1_12): ụ mực lổn nhổn nhiều cục (mép run), khe nứt còn ấm (nét nghệ viền son), vài mẩu sắt vụn, máng tôi nước
    chàm bằng đá ở chân (bên phải). cx, cy = giữa đáy khối (px)."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.85, seed)
    w2 = rong_u / 2
    # máng tôi (sau ụ, phải)
    mx = w2 * 0.55
    H.phan([(mx - 7, -1), (mx + 7, -1), (mx + 6, -7), (mx - 6, -7)], GIAY_TOI)
    H.phan([(mx - 5.4, -5.6), (mx + 5.4, -5.6), (mx + 5.0, -3.0), (mx - 5.0, -3.0)], CHAM, vien=0.5)
    H.gach([(mx - 7, -3), (mx + 7, -3), (mx + 7, -1), (mx - 7, -1)], khoang=0.8, day=0.35)
    # ụ xỉ: nhiều cục chồng
    cuc = []
    for i in range(14):
        t = i / 13
        x = -w2 * 0.85 + t * w2 * 1.3 + rnd.uniform(-2, 2)
        hgt = (1 - abs(t - 0.45) * 1.7) * rong_u * 0.42 + rnd.uniform(0, 3)
        y = -max(2.0, hgt) * rnd.uniform(0.3, 1.0)
        r = rnd.uniform(3.0, 5.5)
        cuc.append((x, y, r))
    for (x, y, r) in sorted(cuc, key=lambda c: c[1]):
        P = khoi_tron(x, y, r, r * 0.8, 9, 0.35, seed + int(x * 7))
        H.khoi(P)
        H.khac([(x - r * 0.5, y - r * 0.2), (x + r * 0.1, y - r * 0.55)], 0.3, het=True)
    # khe nứt còn ấm
    for i in range(5):
        x = -w2 * 0.6 + rnd.uniform(0, w2 * 1.0)
        y = -rnd.uniform(3, rong_u * 0.3)
        pts = [(x, y), (x + rnd.uniform(1, 3), y - rnd.uniform(1.5, 3)), (x + rnd.uniform(2, 5), y - rnd.uniform(0, 1.5))]
        H.net(pts, 1.2, 0.5)
        H.sang(pts, 0.65, 0.25, mau=NGHE)
    # sắt vụn
    for i in range(3):
        x = -w2 * 0.9 + i * w2 * 0.5 + rnd.uniform(-1, 1)
        H.net([(x, 1.4), (x + rnd.uniform(3, 5), 0.6 + rnd.uniform(-0.6, 0.6))], 0.9)
    H.in_len(tr)


def kien_hang(tr, cx, cy, rong_u, cao_u, k=4.0, seed=0):
    """Kiện hàng trên bến (c1_10): hai bao cói buộc thừng chéo + một thúng có nắp, chồng lên nhau phủ đúng khối ô. cx, cy = giữa đáy."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed)
    w2 = rong_u / 2

    def bao(x0, x1, y0, y1):
        P = muot([(x0, y1), (x0 - 0.6, (y0 + y1) / 2), (x0 + 0.8, y0), (x1 - 0.8, y0 - 0.4), (x1 + 0.6, (y0 + y1) / 2), (x1, y1)], 2, kin=True)
        H.phan(P, NGHE_NHAT)
        for j in range(1, 5):
            t = j / 5
            H.net([(x0 + (x1 - x0) * t, y0 + 0.5), (x0 + (x1 - x0) * t + 0.6, y1 - 0.4)], 0.18)
        H.net([(x0 + 0.4, y0 + 0.8), (x1 - 0.4, y1 - 0.6)], 0.7)
        H.net([(x1 - 0.4, y0 + 0.8), (x0 + 0.4, y1 - 0.6)], 0.7)
        H.gach(P, khoang=0.9, day=0.35, tu=0.6)
    bao(-w2 + 0.5, -0.5, -cao_u * 0.52, 0)
    bao(0.5, w2 - 0.5, -cao_u * 0.48, 0)
    bao(-w2 * 0.55, w2 * 0.45, -cao_u, -cao_u * 0.48)
    # thúng có nắp nhỏ cạnh
    H.phan(tron(w2 - 1, -cao_u * 0.95, 3.6, 2.0), GIAY_TOI, vien=0.6)
    H.net([(w2 - 4, -cao_u * 0.95), (w2 + 2, -cao_u * 0.95)], 0.35)
    H.in_len(tr)


def sap_cho(tr, x0, y0, x1, y1, k=4.0, seed=0):
    """Sạp Chợ phiên (phủ đúng khối ô `C`, px; điểm nhấn chung_cho) — M2 lần 2: vẽ thành VẬT NỔI (ô `C` chặn đi bộ, bản dẹt cũ đọc
    như hoa văn sàn): sạp tre thấp (mặt chiếu cói sọc son, mặt trước nan tre mực đục trắng, chân cọc), trên sạp ba thúng 3/4 (vành +
    thân đan) đựng cá khô / vỏ sò điệp / ốc nghệ, mẹt ngọc trai, nón lá, vò mắm đồng; cọc tre góc sau trái vắt sào phơi bốn con cá khô
    + dải cờ son (dấu Chợ phiên nhìn từ xa); đèn dầu. Ông Lão Chài là sprite riêng (nhan_vat/ong_lao_chai.png, F đặt). Gốc vẽ: giữa
    đáy khối. Trả hộp px (x0, y0, x1, y1) phần đã vẽ."""
    rnd = random.Random(seed)
    w = (x1 - x0) / k
    hgt = (y1 - y0) / k
    cx, cy = (x0 + x1) / 2, y1
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed)
    w2 = w / 2 - 1.0
    cao = 7.0                       # chiều cao mặt sạp (logic)
    d = hgt - 4.0                   # bề sâu mặt sạp
    yt0, yt1 = -cao - d, -cao       # mép sau / mép trước mặt sạp
    # cọc tre + sào phơi (SAU mặt sạp)
    px_ = -w2 + 3.0
    H.khoi([(px_ - 1.1, yt0 + 2), (px_ + 1.1, yt0 + 2), (px_ + 0.9, yt0 - 34), (px_ - 0.9, yt0 - 34)])
    for j in range(4):
        H.khac([(px_ - 0.9, yt0 - 4 - j * 8), (px_ + 0.9, yt0 - 4.6 - j * 8)], 0.3, het=True)
    sx1 = px_ + w * 0.62
    H.khoi([(sx1 - 0.9, yt0 + 1), (sx1 + 0.9, yt0 + 1), (sx1 + 0.8, yt0 - 26), (sx1 - 0.8, yt0 - 26)])
    sao = [(px_ - 1.5, yt0 - 31), (px_ + (sx1 - px_) * 0.5, yt0 - 28.5), (sx1 + 2.0, yt0 - 24.5)]
    H.net(muot(sao, 4), 0.85)
    for j in range(4):
        t = 0.16 + j * 0.22
        fx = px_ + (sx1 - px_) * t
        fy = yt0 - 31 + 6.0 * t + 1.0
        H.net([(fx, fy), (fx, fy + 2.2)], 0.25)
        dai = 7.5 + rnd.uniform(-1, 1)
        ca = muot([(fx, fy + 2), (fx + 1.7, fy + 2 + dai * 0.35), (fx + 0.9, fy + 2 + dai * 0.85), (fx, fy + 2 + dai),
                   (fx - 0.9, fy + 2 + dai * 0.85), (fx - 1.7, fy + 2 + dai * 0.35)], 2, kin=True)
        H.khoi(ca)
        H.khoi([(fx - 1.6, fy + 2 + dai + 2.2), (fx, fy + 2 + dai - 0.3), (fx + 1.6, fy + 2 + dai + 2.2)])
        H.khac([(fx, fy + 3.5), (fx, fy + 2 + dai * 0.8)], 0.22, het=True)
        for q in range(2):
            H.khac([(fx - 1.0, fy + 3.8 + q * 2.0), (fx + 1.0, fy + 4.3 + q * 2.0)], 0.16, het=True)
    # cờ son (dải vải buộc đầu cọc, bay sang phải)
    co = muot([(px_ + 0.6, yt0 - 33.5), (px_ + 6, yt0 - 34.5), (px_ + 11, yt0 - 32.6), (px_ + 9.5, yt0 - 30.6), (px_ + 5.5, yt0 - 31.2),
               (px_ + 0.6, yt0 - 30.0)], 2, kin=True)
    H.phan(co, SON, vien=0.55)
    H.net([(px_ + 2, yt0 - 32.4), (px_ + 8.5, yt0 - 32.2)], 0.2)
    # thân sạp: mặt trước nan tre (mực đục)
    H.khoi([(-w2, yt1), (w2, yt1), (w2 - 0.4, -1.2), (-w2 + 0.4, -1.2)])
    n_nan = int(w / 2.6)
    for i in range(1, n_nan):
        xx = -w2 + i * (2 * w2) / n_nan
        H.khac([(xx, yt1 + 0.9), (xx + 0.1, -2.2)], 0.36, het=True)
    for yy in (yt1 + 2.4, -3.6):
        H.net([(-w2 - 0.6, yy), (w2 + 0.6, yy)], 0.75)
        H.sang([(-w2 + 1, yy - 0.5), (w2 - 1, yy - 0.5)], 0.22, mau=GIAY_TOI)
    for xx in (-w2 + 1.2, 0.0, w2 - 1.2):
        H.khoi([(xx - 1.2, -1.4), (xx + 1.2, -1.4), (xx + 1.0, 0.6), (xx - 1.0, 0.6)])
    # mặt sạp: chiếu cói sọc son
    mat = [(-w2 - 0.6, yt1), (-w2 + 0.6, yt0), (w2 - 0.6, yt0), (w2 + 0.6, yt1)]
    H.phan(mat, GIAY_TOI, vien=0.8)
    for i in range(int(w / 6.5)):
        xx = -w2 + 3.2 + i * 6.5
        H.phan([(xx - 0.8 if i % 3 else xx - 1.6, yt0 + 0.6), (xx + (0.8 if i % 3 else 1.6), yt0 + 0.6),
                (xx + (1.0 if i % 3 else 1.9), yt1 - 0.6), (xx - (1.0 if i % 3 else 1.9), yt1 - 0.6)], SON_NHAT, vien=0.0)
    for j in range(1, 4):
        yy = yt0 + d * j / 4
        H.net([(-w2 + 0.5, yy), (w2 - 0.5, yy)], 0.14)

    def thung(X, Y, rx, hang):
        ry = rx * 0.5
        than = muot([(X - rx, Y), (X - rx * 0.86, Y + 4.2), (X, Y + 5.4), (X + rx * 0.86, Y + 4.2), (X + rx, Y)], 3)
        H.khoi(than + [(X + rx, Y - 0.2), (X - rx, Y - 0.2)])
        for j in range(-4, 5):
            t = j / 5
            H.khac([(X + t * rx * 0.95, Y + 0.8), (X + t * rx * 0.82 + 0.6, Y + 4.4 - abs(t) * 0.8)], 0.22, het=True)
        H.khac(muot([(X - rx * 0.9, Y + 2.4), (X, Y + 3.3), (X + rx * 0.9, Y + 2.4)], 3), 0.2, het=True)
        H.phan(tron(X, Y, rx, ry, 18), GIAY_TOI, vien=0.75)
        H.phan(tron(X, Y + 0.3, rx * 0.82, ry * 0.72, 18),
               {"ca": "#7A5A2C", "so": GIAY, "oc": NGHE_NHAT}[hang], vien=0.4)
        if hang == "ca":
            for j in range(4):
                fx = X - rx * 0.55 + j * rx * 0.37
                fy = Y - 0.4 + (j % 2) * 0.7
                H.khoi(muot([(fx - 1.1, fy - 1.6), (fx + 1.1, fy - 1.6), (fx + 0.6, fy + 1.4), (fx - 0.6, fy + 1.4)], 2, kin=True))
                H.khac([(fx, fy - 1.2), (fx, fy + 0.9)], 0.18, het=True)
        elif hang == "so":
            for j in range(5):
                sx, sy = X - rx * 0.6 + j * rx * 0.3, Y - 0.6 + (j % 2) * 0.9
                H.phan([(sx, sy + 1.2), (sx - 1.4, sy - 0.2), (sx, sy - 1.3), (sx + 1.4, sy - 0.2)], TRANG, vien=0.3)
                H.net([(sx, sy - 1.0), (sx, sy + 1.0)], 0.12)
        else:
            for j in range(5):
                ox, oy = X - rx * 0.6 + j * rx * 0.3, Y - 0.6 + (j % 2) * 0.9
                H.phan(tron(ox, oy, 1.15), NGHE, vien=0.3)
                H.net(xoan(ox, oy, 0.8, 1.2, 8), 0.14)
    # đồ trên sạp (sau → trước)
    ymid = (yt0 + yt1) / 2
    # mẹt ngọc trai (phẳng, sau phải)
    X, Y = w2 * 0.5, yt0 + d * 0.3
    H.phan(tron(X, Y, 6.2, 3.0, 18), NGHE_NHAT, vien=0.6)
    H.net(tron(X, Y, 4.8, 2.2, 18) + [tron(X, Y, 4.8, 2.2, 18)[0]], 0.14)
    for j in range(4):
        H.phan(tron(X - 2.6 + j * 1.75, Y - 0.2 + (j % 2) * 0.6, 0.9), TRANG, vien=0.25)
    # nón lá (sau trái, cạnh cọc)
    X, Y = -w2 * 0.55, yt0 + d * 0.35
    H.phan(tron(X, Y + 0.6, 5.6, 2.0, 18), GIAY, vien=0.55)
    H.phan([(X - 4.8, Y + 0.4), (X, Y - 4.6), (X + 4.8, Y + 0.4)], GIAY, vien=0.6)
    for j in range(1, 4):
        H.net([(X - 4.8 + j * 1.2, Y + 0.4 - j * 1.25), (X + 4.8 - j * 1.2, Y + 0.4 - j * 1.25)], 0.13)
    # ba thúng hàng
    thung(-w2 * 0.62, ymid + 2.6, 7.0, "ca")
    thung(-w2 * 0.05, ymid + 0.6, 7.6, "so")
    thung(w2 * 0.5, ymid + 3.4, 6.6, "oc")
    # vò mắm đồng (góc trước phải)
    X, Y = w2 - 3.2, yt1 - 0.6
    vo = muot([(X - 2.8, Y), (X - 3.6, Y - 3.6), (X - 2.0, Y - 6.2), (X + 2.0, Y - 6.2), (X + 3.6, Y - 3.6), (X + 2.8, Y)], 2, kin=True)
    H.phan(vo, "#7A5A2C", vien=0.7)
    H.khoi([(X - 1.6, Y - 6.2), (X + 1.6, Y - 6.2), (X + 1.3, Y - 7.6), (X - 1.3, Y - 7.6)])
    H.khac(muot([(X - 2.6, Y - 3.4), (X, Y - 2.8), (X + 2.6, Y - 3.4)], 3), 0.22, het=True)
    H.sang([(X - 1.6, Y - 5.0), (X - 2.3, Y - 2.6)], 0.4, mau=NGHE)
    # đèn dầu (góc trước trái)
    X, Y = -w2 + 2.4, yt1 - 1.2
    H.phan(tron(X, Y, 1.9, 1.0), "#7A5A2C", vien=0.45)
    H.phan(muot([(X, Y - 1.0), (X + 0.9, Y - 2.6), (X, Y - 4.4), (X - 0.9, Y - 2.6)], 2, kin=True), NGHE, vien=0.35)
    H.sang_poly([(X, Y - 1.6), (X + 0.4, Y - 2.6), (X, Y - 3.4), (X - 0.4, Y - 2.6)])
    H.in_len(tr)
    tr.quang(cx + X * k, cy + (Y - 2.6) * k, 110, NGHE, a=0.3, kieu="nhan", mu=1.6)
    return (cx + (-w2 - 2) * k, cy + (yt0 - 36) * k, cx + (w2 + 14) * k, cy + 2 * k)


DONG_TOI_ = "#7A5A2C"     # đồng in đậm (nghệ × mực in chồng) — vò, bễ


SONG_THAN = "#1F4256"    # chàm in hai lượt (thân ngọn sóng lớn) — KHÔNG mực đặc: Ngư Tinh là khối mực đen vòng trắng (review chéo M2)


def song_lon(tr, x0, y0, x1, y1, k=4.0, seed=0, than=SONG_THAN, bot=GIAY):
    """NGỌN SÓNG KHẮC GỖ LỚN (điểm nhấn c1_tru, phòng trùm): một con sóng Đông Sơn khổng lồ cuộn xoắn giữa biển — thân sóng chàm
    in hai lượt (`than`), lòng sóng chàm sáng, bờm bọt giấy khắc thành móng vuốt, xoắn ốc ở đầu, ba lớp sóng phụ phía sau, chấm bọt văng.
    Vật bẹp (Ngư Tinh bơi qua), chỉ in lên mặt nước — không che vùng bờ.
    Review chéo M2 (p3_tru.png): bản thân mực đặc + sọc trắng điệp đặt ở hàng 1–2 nuốt mép trên của Ngư Tinh (đốt mực đen vòng trắng) —
    nay thân chàm đậm, bọt giấy (không trắng điệp), nét sóng phụ chàm nhạt; nơi gọi đặt sóng lên lề trên (y < 1)."""
    rnd = random.Random(seed)
    w, h = x1 - x0, y1 - y0
    S = w / 100.0          # đơn vị: bề ngang sóng = 100

    def P(x, y):
        return (x0 + x * S, y0 + h * 0.85 + y * S)
    # lớp sóng phụ phía sau (nét trắng song song)
    def sau(v):
        for j in range(3):
            pts = [P(-10 + t * 120, -6 - j * 7 - 14 * math.sin(t * math.pi) ** 1.5) for t in [i / 30 for i in range(31)]]
            v.net(pts, 1.5 * S, 3.0 * S)
    m, mx, my = tr.mat_na(sau, (x0 - w * 0.2, y0 - h * 2, x1 + w * 0.2, y1 + h))
    tr.phu(m, mx, my, CHAM_NHAT, 0.55)
    # thân sóng: dâng từ trái lên đỉnh, cuộn xuống phải thành xoắn
    than_ = [P(-8, 6), P(10, 2), P(30, -10), P(48, -30), P(62, -46), P(76, -50), P(88, -44), P(94, -32), P(90, -22), P(82, -18), P(76, -24),
            P(80, -32), P(72, -36), P(62, -30), P(56, -14), P(60, 4), P(80, 8), P(108, 8)]
    bb = (x0 - w * 0.3, y0 - h * 3, x1 + w * 0.3, y1 + h)
    m, mx, my = tr.mat_na(lambda v: v.poly(muot(than_, 4, kin=True)), bb)
    tr.phu(m, mx, my, than, 1.0, mep=0.35)
    long_ = [P(4, 3), P(24, -6), P(42, -24), P(56, -38), P(68, -42), P(62, -32), P(52, -16), P(50, 2)]
    tr.mau(lambda v: v.poly(muot(long_, 4, kin=True)), bb, CHAM_SANG, a=0.95, lech=(0, 0), van=0.3)
    # hoa văn sóng đục trong lòng (vòng tiếp tuyến nhỏ)
    def vong(v):
        for i in range(6):
            t = i / 5
            cx_, cy_ = P(12 + t * 40, -2 - t * 28)
            v.vong(cx_, cy_, 2.6 * S, 0.6 * S)
            v.tron(cx_, cy_, 0.8 * S)
    tr.sang(vong, bb, bot, a=0.7)
    # bờm bọt: móng vuốt trắng dọc mép trên thân
    def bom(v):
        mep = muot([P(30, -10), P(48, -30), P(62, -46), P(76, -50), P(88, -44), P(94, -32)], 6)
        for i in range(2, len(mep) - 1, 3):
            (ax, ay), (bx, by) = mep[i - 1], mep[i + 1]
            dx, dy = bx - ax, by - ay
            L = math.hypot(dx, dy) or 1
            nx, ny = dy / L, -dx / L
            x, y = mep[i]
            v.net([(x, y), (x + nx * 6 * S + dx * 0.3, y + ny * 6 * S + dy * 0.3), (x + nx * 8 * S + dx * 0.9, y + ny * 8 * S + dy * 0.9)],
                  2.2 * S, 0.3 * S, muot_n=3)
        v.net(xoan(*P(82, -32), 9 * S, 1.4, 30, goc=0.6), 1.6 * S, 0.4 * S)
    tr.sang(bom, bb, bot, a=0.9)
    # chấm bọt văng
    def cham(v):
        for _ in range(26):
            x, y = P(rnd.uniform(40, 110), rnd.uniform(-70, -40))
            v.tron(x, y, rnd.uniform(0.6, 1.4) * S)
    tr.sang(cham, bb, bot, a=0.8)
