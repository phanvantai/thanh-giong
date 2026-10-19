# -*- coding: utf-8 -*-
"""Đạn, báo trước đòn, số sát thương, kỹ năng nổ.

LUẬT ĐỌC ĐƯỢC: tranh in thì phẳng và không phát sáng — CHỈ yêu khí (đạn địch) và phép của Long Quân phát sáng.
Đạn địch = 4 lớp cố định: quầng hồng mờ · vòng mực đen · vòng hồng ngà · lõi màu dành riêng (+ chấm sáng).
Vòng đen thắng nền sáng (cát, giấy), vòng ngà thắng nền tối (biển, hang, rừng đêm).
"""
from __future__ import annotations

import math

import numpy as np

from dh_loi import BANG, R, T, catmull, chu, da_giac, hx, net, soc, thon, tron_mask, vong, FONT_DAM
from dh_nhan_vat import kin, nt, du, hinh_tron


def dan_dich(tv, x, y, r=15, loai="a", huong=None, vet=0.0):
    core = "dan_a" if loai == "a" else "dan_b"
    if huong is not None and vet > 0:
        dx, dy = math.cos(huong), math.sin(huong)
        tail = da_giac(thon([(x - dx * r * vet, y - dy * r * vet), (x, y)], r * 0.25, r * 1.5, smooth=False))
        tv.to(tail, core, a=0.35)
    tv.sang(tron_mask(x, y, r), core, r * 1.1, 0.55)
    tv.to(tron_mask(x, y, r + 3.2), "muc")
    tv.to(tron_mask(x, y, r), "dan_vien")
    tv.to(tron_mask(x, y, r - 4.2), core)
    tv.to(tron_mask(x - r * 0.28, y - r * 0.3, r * 0.26), "#FFFFFF", a=0.9)


def lao_bay(tv, x, y, goc, dai=74):
    """Lao đồng của Long Quân đang bay + vệt gió."""
    t = T(x, y, 1.0, goc)
    for k, o in enumerate((-7, 0, 7)):
        tv.to(net(t(np.array([(-dai - 40 - k * 6, o), (-dai - 6, o)])), 2.2), "bot", a=0.7)
    tv.in_(da_giac(t(thon([(-dai, 0), (-14, 0)], 4.2, 4.2, smooth=False))), "go_sang", 3.4)
    tip = da_giac(t(np.array([(-22, 0), (-10, -10), (18, 0), (-10, 10)], float)))
    tv.sang(tip, "hoe", 14, 0.5)
    tv.in_(tip, "dong_sang", 3.4, toi="dong")


def bao_vach(tv, a, b, rong=34, a_=0.42):
    """Vạch báo húc: dải đỏ sọc chéo + viền đứt + mũi tên chữ V (đọc được cả khi mù màu nhờ sọc)."""
    a = np.array(a, float); b = np.array(b, float)
    d = b - a; ln = np.linalg.norm(d); u = d / ln; v = np.array([-u[1], u[0]])
    poly = np.array([a + v * rong / 2, b + v * rong / 2, b + u * rong * 0.6, b - v * rong / 2, a - v * rong / 2])
    m = da_giac(poly)
    tv.to(m, "bao", a=a_ * 0.55)
    tv.to(soc(m, 16, 5.0, math.atan2(u[1], u[0]) + math.radians(55)), "bao", a=a_)
    n = int(ln / 26)
    for i in range(n):
        s0 = a + u * (i * 26); s1 = a + u * (i * 26 + 14)
        for o in (rong / 2, -rong / 2):
            tv.to(net(np.array([s0 + v * o, s1 + v * o]), 3.4), "son_dam", a=0.9)
    for k in range(3):
        c = a + u * (ln * (0.35 + 0.2 * k))
        tv.to(net(np.array([c - u * 8 + v * 9, c + u * 4, c - u * 8 - v * 9]), 4.0, smooth=False), "bot", a=0.9)


def bao_tron(tv, x, y, r, a_=0.45, tien=0.7):
    m = tron_mask(x, y, r)
    tv.to(m, "bao", a=a_ * 0.5)
    tv.to(soc(m, 16, 5, math.radians(45)), "bao", a=a_)
    tv.to(net(vong(x, y, r, r, 90), 4.0), "son_dam", a=0.95)
    tv.to(net(vong(x, y, r * tien, r * tien, 90), 3.0), "bot", a=0.8)


def bao_ngam(tv, a, b):
    """Vạch ngắm mảnh của Tôm Binh (0,5 s trước khi bắn): chấm son đứt."""
    a = np.array(a, float); b = np.array(b, float)
    d = b - a; ln = np.linalg.norm(d); u = d / ln
    for i in range(int(ln / 22)):
        c = a + u * (i * 22 + 6)
        tv.to(tron_mask(c[0], c[1], 3.4), "bao", a=0.75)


def so_sat_thuong(tv, txt, x, y, co=46, chi_mang=False, mau=None):
    if chi_mang:
        # nổ sao răng cưa phía sau số
        pts = []
        for i in range(24):
            r = co * (1.15 if i % 2 == 0 else 0.78)
            a = i * math.pi / 12
            pts.append((x + math.cos(a) * r * 1.25, y + math.sin(a) * r * 0.85))
        tv.in_(da_giac(np.array(pts)), "son", 4)
    m = chu(txt, x, y, co)
    tv.to(m.gian(6.0), "muc")
    tv.to(m, mau or ("hoe" if chi_mang else "bot"))


def chim_lac_lua(tv, t, sang_=1.0):
    """Chim Lạc Lửa (kỹ năng Hoả) lao tới: hình bóng chim Lạc trống đồng — mỏ dài, mào, cánh xoè, đuôi 3 lông."""
    L = t.w(3.4)
    body = kin(t, [(-26, 2), (-8, -9), (14, -9), (26, -4), (14, 7), (-8, 9)], 6)
    head = hinh_tron(t, 26, -5, 9)
    beak = nt(t, [(32, -5), (56, 0), (76, 6)], 5, 1)
    crest = [nt(t, [(22, -12), (8, -32), (-6, -40)], 5, 1), nt(t, [(26, -13), (18, -36), (8, -48)], 4, 1)]
    wing = kin(t, [(10, -6), (2, -40), (-16, -66), (-24, -58), (-20, -40), (-32, -46), (-30, -28), (-12, -6)], 4)
    wing2 = kin(t, [(8, 6), (0, 26), (-14, 40), (-22, 32), (-12, 6)], 4)
    tail = [nt(t, [(-24, 2), (-56, -6 + k * 8), (-92, -16 + k * 16)], 7, 1.5) for k in range(3)]
    allm = body | head | wing | wing2
    for q in tail:
        allm = allm | q
    # vệt lửa phía sau
    for k in range(4):
        fl = nt(t, [(-30, -10 + k * 7), (-80, -20 + k * 14), (-130, -30 + k * 22)], 12 - k * 2, 1)
        tv.sang(fl, "#FF7A1A", t.w(16), 0.5 * sang_)
        tv.in_(fl, "son" if k % 2 else "hoe", t.w(2.0))
    tv.sang(allm, "#FF8A2A", t.w(34), 0.9 * sang_)
    for q in tail:
        tv.in_(q, "son", L)
    tv.in_(wing2, "son", L, toi="son_dam")
    tv.in_(body, "hoe", L, toi="hoe_dam")
    tv.in_(wing, "son", L, toi="son_dam")
    for k in range(4):   # lông cánh
        tv.to(du(t, [(-2 - k * 5, -10), (-10 - k * 6, -44 + k * 6)], 1.6), "hoe")
    for q in crest:
        tv.in_(q, "son", t.w(2.4))
    tv.in_(beak, "bot", t.w(2.6))
    tv.in_(head, "hoe", L)
    tv.to(hinh_tron(t, 28, -7, 2.8), "muc")
    tv.to(hinh_tron(t, 29, -8, 1.0), "bot")


def no_lua(tv, x, y, r=110, seed=0):
    """Vụ nổ hoa lửa kiểu Đông Hồ: cánh lửa nhọn (như cánh sen) 2 lớp + vòng sóng mực + tàn lửa."""
    rng = np.random.default_rng(seed)
    core = tron_mask(x, y, r * 0.55)
    tv.sang(core, "#FF7A1A", r * 1.1, 1.2)
    tv.sang(core, "hoe", r * 0.5, 0.8)
    for lop, (rr, col, n) in enumerate(((r, "son", 11), (r * 0.72, "hoe", 9), (r * 0.42, "bot", 7))):
        pts = []
        off = rng.uniform(0, 1)
        for i in range(n * 2):
            a = (i + off) * math.pi / n
            q = rr * (1.0 if i % 2 == 0 else 0.55) * rng.uniform(0.85, 1.1)
            pts.append((x + math.cos(a) * q, y + math.sin(a) * q * 0.86))
        tv.in_(da_giac(catmull(pts, True, 4)), col, 4.5 if lop == 0 else 3.5)
    # vòng sóng nổ
    tv.to(net(vong(x, y, r * 1.35, r * 1.15, 80), 5.0), "muc", a=0.85)
    tv.to(net(vong(x, y, r * 1.35, r * 1.15, 80), 2.0), "hoe", a=0.9)
    # tàn lửa văng
    for _ in range(14):
        a = rng.uniform(0, 2 * math.pi); d = rng.uniform(r * 1.1, r * 1.8)
        cx, cy = x + math.cos(a) * d, y + math.sin(a) * d * 0.85
        s = rng.uniform(5, 10)
        m = da_giac(np.array([(cx + math.cos(a) * s * 1.8, cy + math.sin(a) * s * 1.8),
                              (cx + math.cos(a + 1.6) * s * 0.6, cy + math.sin(a + 1.6) * s * 0.6),
                              (cx - math.cos(a) * s, cy - math.sin(a) * s),
                              (cx + math.cos(a - 1.6) * s * 0.6, cy + math.sin(a - 1.6) * s * 0.6)]))
        tv.in_(m, "hoe", 2.6)


def ran_nuoc(tv, cx, cy, r, a0, dai=1.6):
    """Rắn Nước (Thuỷ) bơi vòng quanh người chơi: thân ngọc khoang chàm, đầu to mắt trắng, vệt bọt sau đuôi."""
    n = int(dai / 0.12)
    p = np.array([(cx + math.cos(a0 - k * 0.12) * r, cy + math.sin(a0 - k * 0.12) * r * 0.62) for k in range(n)])
    # vệt bọt
    for k in range(n, n + 8, 2):
        a = a0 - k * 0.12
        tv.to(tron_mask(cx + math.cos(a) * r, cy + math.sin(a) * r * 0.62, 5 - (k - n) * 0.5), "ngoc_sang", a=0.8)
    m = da_giac(thon(p, 24, 6, prof=lambda x: 1 - 0.3 * x))
    tv.sang(m, "ngoc", 16, 0.5)
    tv.in_(m, "ngoc", 4.0, toi="#23907F")
    for i in range(3, len(p) - 2, 3):
        d = p[i + 1] - p[i - 1]; d = d / (np.linalg.norm(d) + 1e-9); nrm = np.array([-d[1], d[0]])
        w = 9 * (1 - i / len(p) * 0.5)
        tv.to(net(np.array([p[i] + nrm * w, p[i] - nrm * w]), 3.2), "cham")
    h = p[0]
    d = p[0] - p[2]; ang = math.atan2(d[1], d[0])
    th = T(h[0], h[1], 1.0, ang)
    tv.in_(kin(th, [(-10, -11), (8, -10), (20, -3), (20, 4), (8, 10), (-10, 10)], 6), "ngoc", 4.0, toi="#23907F")
    tv.in_(hinh_tron(th, 6, -5, 5), "bot", 2.4)
    tv.to(hinh_tron(th, 7.5, -5, 2.8), "muc")
    tv.in_(nt(th, [(20, 0), (30, -4), (34, 2)], 2.4, 1), "son", 1.6)


def gon_nuoc(tv, x, y, r, n=10, seed=0, mau="bot"):
    """Vòng sóng nước/bụi khi chạy, khi trồi: các cung ngắn."""
    rng = np.random.default_rng(seed)
    for i in range(n):
        a = i * 2 * math.pi / n + rng.uniform(-0.2, 0.2)
        arc = vong(x, y, r, r * 0.5, 8, a0=a, a1=a + 0.35)
        tv.to(net(arc, 3.0), mau)
