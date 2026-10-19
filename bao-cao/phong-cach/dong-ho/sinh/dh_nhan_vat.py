# -*- coding: utf-8 -*-
"""Lạc Long Quân (đứng / ném lao / Hóa Rồng) — hệ đơn vị: gốc ở giữa bàn chân, cao ~100 đơn vị.

Quy tắc tỉ lệ: đầu = 0,44 chiều cao (bầu bĩnh), mũ lông chim Đông Sơn vươn thêm 0,35 — đó là
HÌNH BÓNG nhận diện: nhìn đen thui vẫn biết là Long Quân.
"""
from __future__ import annotations

import math

import numpy as np

from dh_loi import (T, catmull, da_giac, hx, M, net, run, thon, tron_mask, vong)


def kin(t, pts, n=10, bien=0.0, seed=0):
    """Đa giác kín trơn (Catmull-Rom) trong hệ t."""
    p = catmull(pts, True, n)
    if bien:
        p = run(p, bien, seed)
    return da_giac(t(p))


def nt(t, pts, w0, w1=None, prof=None):
    """Nét thon trong hệ t (bề rộng theo đơn vị cục bộ)."""
    return da_giac(t(thon(pts, w0, w1, prof)))


def du(t, pts, w):
    return net(t(np.asarray(pts, float)), t.w(w))


def hinh_tron(t, cx, cy, rx, ry=None):
    return da_giac(t(vong(cx, cy, rx, ry, 48)))


def hinh_thoi(x):          # hồ sơ bề rộng phình giữa
    return math.sin(math.pi * min(max(x, 0), 1)) ** 0.7 + 0.05


def rang_cua(t, x0, x1, y, h, n):
    """Dải răng cưa Đông Sơn (tam giác)."""
    pts = []
    for i in range(n):
        a = x0 + (x1 - x0) * i / n
        b = x0 + (x1 - x0) * (i + 1) / n
        pts.append([(a, y), ((a + b) / 2, y - h), (b, y)])
    return [da_giac(t(np.array(p, float))) for p in pts]


# ================================================================ LẠC LONG QUÂN
TOI = {"da": "da_toi", "ngoc": "#23907F", "cham": "cham_dam", "son": "son_dam", "hoe": "hoe_dam",
       "bot": "#D9D2C0", "dong_sang": "dong", "go_sang": "go"}


def long_quan(tv, t, tu_the="dung", nhip=0.0, bong_=True):
    W = 4.0  # nét chuẩn (đơn vị)
    L = t.w(W)
    Lm = t.w(2.4)
    nem = tu_the == "nem"
    def I(m, c, w=L, toi=True):
        tv.in_(m, c, w, toi=TOI.get(c) if toi else None)

    if bong_:
        tv.to(hinh_tron(t, 2, 1, 26, 8), "#2A1E14", a=0.30)

    # ---- áo choàng lông vũ sau lưng (mép răng lông)
    if not nem:
        cape = [(-19, -54), (19, -54), (29, -28), (25, -11), (16, -16), (8, -9), (0, -15), (-8, -9), (-16, -16), (-25, -11), (-29, -28)]
    else:
        cape = [(-17, -54), (20, -54), (38, -32), (40, -14), (30, -18), (22, -9), (12, -16), (2, -10), (-8, -17), (-20, -12), (-25, -30)]
    I(kin(t, cape, 5), "cham")

    # ---- mũ lông chim Lạc: 3 lông dài vuốt ngược ra sau-lên (hình bóng chữ ký)
    hx_ = 0 if not nem else 3
    hy = -66
    goc_lc = [(-14, 50, "bot"), (-30, 44, "bot"), (-46, 34, "son")]
    if nem:
        goc_lc = [(-24, 52, "bot"), (-40, 44, "bot"), (-56, 34, "son")]
    for i, (g, dai, col) in reversed(list(enumerate(goc_lc))):
        a0 = math.radians(g - 90)
        bx, by = hx_ - 4 - i * 3, hy - 18
        pts = []
        for k in range(6):
            f = k / 5
            aa = a0 - math.radians(26) * f ** 1.4
            r = 4 + dai * f
            pts.append((bx + math.cos(aa) * r, by + math.sin(aa) * r))
        m = nt(t, pts, 3, 1, lambda x: math.sin(math.pi * min(1, x * 1.1)) ** 0.5 * 2.6 + 0.2)
        I(m, col, toi=False)
        tv.to(du(t, pts[1:-1], 0.9), "muc")
        for k in (2, 3, 4):   # khía lông
            px_, py_ = pts[k]
            tv.to(du(t, [(px_ - 2.5, py_ + 1.5), (px_ + 2.5, py_ - 1.5)], 0.9), "muc")
        tip = pts[-1]
        tv.to(hinh_tron(t, tip[0], tip[1], 2.4), "muc")

    # ---- chân
    for sx in (-1, 1):
        dx = 0
        if nem:
            dx = 7 if sx > 0 else -5
        leg = [(sx * 7, -26), (sx * 8 + dx * 0.5, -12), (sx * 8 + dx, -3)]
        I(nt(t, leg, 9, 8), "da")
        I(hinh_tron(t, sx * 9 + dx + sx * 2, -1, 7, 4), "da")
        tv.in_(nt(t, [(sx * 8 + dx - 5, -8), (sx * 8 + dx + 5, -8)], 3.2), "dong_sang", Lm)

    # ---- khố đỏ son
    kho = [(-15, -34), (15, -34), (13, -22), (5, -19), (4, -10), (-4, -10), (-5, -19), (-13, -22)]
    I(kin(t, kho, 4), "son")
    for m in rang_cua(t, -12, 12, -26, 4.5, 5):
        tv.to(m, "hoe")

    # ---- thân áo lông vũ ngắn
    than = [(-15, -54), (15, -54), (17, -40), (14, -32), (0, -30), (-14, -32), (-17, -40)]
    I(kin(t, than, 6), "ngoc")
    for r_, y in enumerate((-48, -42, -36)):
        n = 4 + (r_ % 2)
        for x in np.linspace(-11, 11, n):
            arc = vong(x, y, 3.4, 3.0, 9, a0=0.15, a1=math.pi - 0.15)
            tv.to(net(t(arc), t.w(1.3)), "cham_dam")
    tv.in_(nt(t, [(-15, -33), (0, -31), (15, -33)], 3.4), "hoe", Lm)
    tv.in_(nt(t, [(-10, -54), (0, -50.5), (10, -54)], 3.6), "dong_sang", Lm)

    def tay(pts, tay_xam=True):
        I(nt(t, pts, 7.4, 6.2), "da")
        a, b = np.array(pts[0], float), np.array(pts[1], float)
        mid = a * 0.45 + b * 0.55
        u = (b - a) / (np.linalg.norm(b - a) + 1e-9); v = np.array([-u[1], u[0]])
        tv.in_(da_giac(t(thon([mid - v * 4, mid + v * 4], 2.6, 2.6, smooth=False))), "dong_sang", Lm)
        if tay_xam:   # hình xăm sóng (người Lạc Việt xăm mình)
            q = a * 0.8 + b * 0.2
            tv.to(du(t, [q - v * 2 + u * 1.2, q + u * 2.2, q + v * 2 + u * 1.2], 0.9), "cham")

    if not nem:
        tay([(15, -51), (20, -42), (21, -33)])
        I(hinh_tron(t, 21, -31, 4.4), "da")
        lao(tv, t, (-21, 6), (-21, -112), L)
        tay([(-15, -51), (-20, -42), (-21, -36)])
        I(hinh_tron(t, -21, -35, 4.6), "da")
    else:
        tay([(14, -50), (26, -56), (36, -60)])
        I(hinh_tron(t, 38, -61, 4.4), "da")

    # ---- đầu
    hr = 22
    I(hinh_tron(t, hx_, hy, hr, hr * 0.96), "da")
    # tóc ngắn đen + mái răng cưa
    toc = [(hx_ - 21.5, hy - 1), (hx_ - 19, hy - 15), (hx_ - 9, hy - 22), (hx_ + 5, hy - 22.5), (hx_ + 17, hy - 16),
           (hx_ + 21.5, hy - 2), (hx_ + 16, hy - 10), (hx_ + 11, hy - 8.5), (hx_ + 6, hy - 12), (hx_ + 0, hy - 9.5),
           (hx_ - 6, hy - 12.5), (hx_ - 11, hy - 9), (hx_ - 17, hy - 9.5)]
    tv.to(kin(t, toc, 5), "muc")
    # dải trán đồng + mặt trời nhỏ
    tv.in_(nt(t, [(hx_ - 20, hy - 12), (hx_ - 8, hy - 18), (hx_ + 8, hy - 18), (hx_ + 20, hy - 12)], 3.4), "dong_sang", Lm)
    tv.in_(hinh_tron(t, hx_, hy - 18.5, 3.4), "son", Lm)
    # búi tóc
    tv.in_(hinh_tron(t, hx_ + 3, hy - 25, 6.5, 5.5), "muc", 0)
    # mặt
    ex = 8.2
    ey = hy + 2
    for sx in (-1, 1):
        cx = hx_ + sx * ex
        tv.to(hinh_tron(t, cx, ey, 3.6, 4.6), "muc")
        tv.to(hinh_tron(t, cx + 1.2, ey - 1.7, 1.35), "bot")
        tv.to(nt(t, [(cx - sx * 5, ey - 6.5), (cx + sx * 0.5, ey - 9), (cx + sx * 5.5, ey - 10.5)], 3.1, 1.0), "muc")
        tv.to(hinh_tron(t, hx_ + sx * 13.5, hy + 9, 4.0, 2.6), "hong", a=0.9)
    tv.to(du(t, [(hx_ - 3.5, hy + 11.5), (hx_, hy + 13.2), (hx_ + 3.5, hy + 11.5)], 1.6), "son_dam")
    tv.in_(hinh_tron(t, hx_ - 21, hy + 6, 2.6), "dong_sang", Lm)
    tv.in_(hinh_tron(t, hx_ + 21, hy + 6, 2.6), "dong_sang", Lm)

    if nem:
        tay([(-13, -50), (-20, -64), (-14, -80)], False)
        lao(tv, t, (-44, -80), (46, -98), L)
        I(hinh_tron(t, -13, -82, 4.6), "da")


def lao(tv, t, goc, ngon, L):
    """Lao đồng: cán gỗ, mũi đồng hình lá, tua đỏ son."""
    g = np.array(goc, float); n_ = np.array(ngon, float)
    d = n_ - g; ln = np.linalg.norm(d); u = d / ln; v = np.array([-u[1], u[0]])
    tv.in_(da_giac(t(thon([g, n_ - u * 16], 3.4, 3.4, smooth=False))), "go_sang", L)
    tip = [n_ - u * 18, n_ - u * 12 + v * 5.4, n_, n_ - u * 12 - v * 5.4]
    tv.in_(da_giac(t(np.array(tip))), "dong_sang", L)
    tv.to(net(t(np.array([n_ - u * 17, n_ - u * 3])), t.w(1.0)), "dong")
    # tua
    b = n_ - u * 19
    for k in (-1, 0, 1):
        p = [b, b - u * 4 + v * (3 * k) + np.array([0, 4]), b - u * 6 + v * (4 * k) + np.array([0, 9])]
        tv.in_(da_giac(t(thon(p, 2.6, 1.0))), "son", t.w(2.0))


# ================================================================ RỒNG NƯỚC (Hóa Rồng)
def _vay_lua(tv, goc_pts, chieu, h, col, L, cong=0.6, gan=None):
    """Một lưỡi vây/bờm hình ngọn lửa: gốc 2 điểm a,b; chóp vươn theo 'chieu' và ngả về phía a."""
    a, b = np.array(goc_pts[0], float), np.array(goc_pts[1], float)
    d = b - a; ln = np.linalg.norm(d) + 1e-9
    u = d / ln
    n = np.array(chieu, float); n = n / (np.linalg.norm(n) + 1e-9)
    tip = a + n * h - u * h * cong
    c1 = (a + tip) / 2 - u * h * 0.08 + n * h * 0.05
    c2 = b + (tip - b) * 0.55 + u * h * 0.22
    q = np.array([a, c1, tip, c2, b, (a + b) / 2 - n * 2])
    m = da_giac(catmull(q, True, 6))
    tv.in_(m, col, L)
    if gan:
        tv.to(net(catmull(np.array([(a + b) / 2, (a + b) / 2 + (tip - (a + b) / 2) * 0.55]), False, 2), L * 0.4), gan)
    return m


def rong_nuoc(tv, duong, s=1.0, t_anim=0.0, sang_=True, chau=True):
    """duong: đường tâm thân (px ảnh), điểm đầu = gáy rồng. s: tỉ lệ (1 = cỡ thật trên máy 1080p).
    Rồng nước kiểu dân gian: thân ngọc, bụng ngà khoang đốt, vây lưng lửa vàng hoè, bờm sóng trắng,
    mõm cuộn, râu dải, ngậm Long Châu."""
    p = catmull(np.asarray(duong, float), False, 16)
    n = len(p)
    tt = np.linspace(0, 1, n)
    w = (30 + 22 * np.sin(np.pi * np.clip(tt * 1.6, 0, 1)) ** 0.8) * (1 - tt) ** 0.55 * s + 7 * s
    L = 5.0 * s
    d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
    nrm = np.stack([-d[:, 1], d[:, 0]], 1)
    # mặt lưng = phía nrm âm hay dương? chọn phía hướng lên trên màn (y nhỏ hơn) ở gần đầu
    sgn = -1.0 if nrm[2, 1] > 0 else 1.0
    back = nrm * sgn
    poly = np.vstack([p + nrm * w[:, None] / 2, (p - nrm * w[:, None] / 2)[::-1]])
    body = da_giac(poly)
    if sang_:
        tv.sang(body, "ngoc", 30 * s, 0.6)
    # vây lưng lửa (vẽ trước thân)
    for i in range(5, n - 8, 7):
        b0 = p[i] + back[i] * w[i] * 0.36
        b1 = p[i + 6] + back[i + 6] * w[i + 6] * 0.36
        h = (34 * (1 - tt[i]) + 12) * s
        _vay_lua(tv, (b1, b0), back[i] + d[i] * 0.2, h, "hoe", L * 0.8, cong=0.7, gan="son")
    # chân trước + chân sau (móng 3 ngón)
    for f, lr in ((0.16, 1), (0.52, -1)):
        i = int(f * (n - 1))
        base = p[i] - back[i] * w[i] * 0.35
        k1 = base - back[i] * 26 * s + d[i] * 16 * s * lr
        k2 = k1 - back[i] * 16 * s + d[i] * 20 * s
        tv.in_(da_giac(thon([base, k1, k2], 18 * s, 10 * s)), "ngoc", L * 0.9, toi="#23907F")
        for c in (-1, 0, 1):
            tip = k2 + d[i] * 10 * s + (-back[i]) * 4 * s + back[i] * c * 7 * s
            tv.in_(da_giac(thon([k2, tip], 5 * s, 1.2 * s, smooth=False)), "bot", L * 0.55)
        _vay_lua(tv, (base + d[i] * 6 * s, k1), -d[i], 16 * s, "bot", L * 0.6)
    # thân
    tv.in_(body, "ngoc", L)
    tv.to(body - body.doi(*(back[n // 3] * -6 * s)), "#23907F")
    # bụng ngà khoang đốt
    belly = np.vstack([p - back * w[:, None] * 0.08, (p - back * w[:, None] * 0.44)[::-1]])
    mb = da_giac(belly)
    tv.to(mb, "bot")
    for i in range(2, n - 2, 3):
        a_ = p[i] - back[i] * w[i] * 0.08
        b_ = p[i] - back[i] * w[i] * 0.44
        tv.to(net(np.array([a_, b_]), 2.0 * s), "cham")
    tv.to(net(p - back * w[:, None] * 0.08, 2.2 * s), "muc")
    # vảy cá trên lưng (2 hàng cung)
    for i in range(3, n - 3, 3):
        for k in (0.14, 0.32):
            c = p[i] + back[i] * w[i] * k
            r = max(2.5, w[i] * 0.14)
            ang = math.atan2(-back[i, 1], -back[i, 0])
            arc = vong(c[0], c[1], r, r, 9, a0=ang - 1.2, a1=ang + 1.2)
            tv.to(net(arc, 1.8 * s), "#1E6F64")
    # đuôi: quạt sóng cuộn 3 thùy
    e = p[-1]; de = d[-1]; be = back[-1]
    for k, (ang, ln, col) in enumerate(((-0.9, 34, "bot"), (0.0, 42, "ngoc_sang"), (0.9, 30, "bot"))):
        dirv = de * math.cos(ang) + be * math.sin(ang)
        tip = e + dirv * ln * s
        side = np.array([-dirv[1], dirv[0]])
        q = [e - side * 7 * s, e + dirv * ln * 0.5 * s - side * 10 * s, tip, e + dirv * ln * 0.6 * s + side * 6 * s, e + side * 5 * s]
        tv.in_(da_giac(catmull(np.array(q), True, 6)), col, L * 0.8)
        cc = e + dirv * ln * 0.62 * s
        tv.to(net(vong(cc[0], cc[1], 5 * s, 5 * s, 14, a0=0, a1=4.6), 1.6 * s), "cham")
    # ĐẦU (hệ cục bộ: +x = mõm)
    h0 = p[0]; dh = -d[0]
    ang = math.atan2(dh[1], dh[0])
    flip = (back[0] @ np.array([-dh[1], dh[0]])) > 0
    sh = s * 1.45
    th = T(h0[0] + dh[0] * 14 * s, h0[1] + dh[1] * 14 * s, sh, ang)
    if flip:
        th.sy = -sh
    # bờm sóng (sau đầu)
    for k, (yy, ln, col) in enumerate(((-34, 62, "bot"), (-16, 72, "ngoc_sang"), (2, 64, "bot"), (18, 50, "ngoc_sang"))):
        q = [(-14, yy + 6), (-30, yy - 4), (-14 - ln, yy - 14 + k * 4), (-ln + 2, yy + 4), (-26, yy + 12)]
        tv.in_(kin(th, q, 6), col, L * 0.8)
        cx, cy = -10 - ln + 12, yy - 6 + k * 2
        tv.to(net(th(vong(cx, cy, 6, 6, 16, a0=0.3, a1=4.8)), 1.8 * s), "cham")
    # râu cằm
    for k in range(3):
        _vay_lua(tv, (th([(4 + k * 10, 24)])[0], th([(12 + k * 10, 24)])[0]), th([(0, 1)])[0] - th([(0, 0)])[0] - (th([(1, 0)])[0] - th([(0, 0)])[0]) * 0.8,
                 14 * s, "bot", L * 0.6)
    # hàm dưới
    jaw = [(-4, 8), (26, 12), (50, 16), (56, 24), (40, 28), (12, 26), (-8, 20)]
    tv.in_(kin(th, jaw, 6), "ngoc", L, toi="#23907F")
    tv.to(kin(th, [(6, 12), (46, 16), (40, 22), (12, 20)], 5), "son")
    for x in (18, 30, 42):
        tv.in_(da_giac(th(np.array([(x - 3, 16), (x + 3, 16), (x, 10)], float))), "bot", 1.4 * s)
    # Long Châu ngậm trong miệng
    if chau:
        pc = th([(44, 8)])[0]
        mc = tron_mask(pc[0], pc[1], 10 * s)
        tv.sang(mc, "hoe", 22 * s, 0.9)
        tv.in_(mc, "hoe", 3.0 * s)
        tv.to(tron_mask(pc[0] - 3 * s, pc[1] - 3 * s, 3.4 * s), "bot")
    # đầu trên
    head = [(-28, -12), (-18, -26), (2, -30), (18, -26), (36, -20), (52, -24), (60, -16), (56, -6), (44, 0), (20, 4), (-2, 10), (-22, 10)]
    tv.in_(kin(th, head, 8), "ngoc", L, toi="#23907F", sang_="ngoc_sang", k=5 * s)
    # mõm cuộn + lỗ mũi
    tv.to(net(th(vong(52, -14, 6, 6, 18, a0=-1.5, a1=3.2)), 2.4 * s), "muc")
    for x in (20, 30, 40, 50):
        tv.in_(da_giac(th(np.array([(x - 3, 1), (x + 3, 1), (x, 8)], float))), "bot", 1.4 * s)
    tv.in_(da_giac(th(np.array([(52, -2), (58, -2), (55, 12)], float))), "bot", 1.6 * s)  # nanh
    # mày lửa
    tv.in_(nt(th, [(-6, -24), (8, -34), (2, -46), (-14, -50)], 9, 2), "hoe", L * 0.8)
    tv.in_(nt(th, [(-16, -22), (-28, -38), (-44, -42)], 7, 1.5), "bot", L * 0.7)
    # mắt to
    tv.in_(hinh_tron(th, 12, -15, 9.5, 8), "bot", L * 0.8)
    tv.to(hinh_tron(th, 15, -15, 5.2), "muc")
    tv.to(hinh_tron(th, 17, -17.5, 1.8), "bot")
    tv.to(nt(th, [(0, -22), (14, -27), (28, -20)], 4.4, 1.2), "muc")
    # râu dải: vuốt ngược về sau dọc thân (bay theo đà lao)
    for k, pts in enumerate(([(54, -12), (60, -30), (44, -42), (24, -40), (8, -52), (-12, -54)],
                             [(50, 8), (58, 26), (44, 40), (22, 38), (6, 50), (-14, 50)])):
        tv.in_(nt(th, pts, 5.0, 0.6), "bot", 1.8 * s)
    return body
