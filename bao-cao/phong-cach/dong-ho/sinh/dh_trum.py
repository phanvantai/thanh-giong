# -*- coding: utf-8 -*-
"""Ngư Tinh — trùm chương 1. Thân đen than khắc vảy trắng (nối mạch với tranh khắc gỗ t2_ba_khuc),
vây đỏ son, mắt vàng hoè, miệng phát sáng khi há (điểm yếu ×3)."""
from __future__ import annotations

import math

import numpy as np

from dh_loi import T, catmull, da_giac, net, thon, tron_mask, vong
from dh_nhan_vat import kin, nt, du, hinh_tron, _vay_lua

DEN = "#262A33"      # đen chàm của thân yêu (không đen tuyền để nét mực còn tách được)
DEN_TOI = "#15171D"
KHAC = "#E9E2CF"      # vạch khắc trắng ngà


def dot_than(tv, t, chan=0.0, gai=True):
    """Một đốt thân (24×24 logic) có chân rết. chan: pha nhịp chân 0..1."""
    L = t.w(4.4)
    # chân rết hai bên
    for sx in (-1, 1):
        for k in range(3):
            ph = math.sin((chan + k * 0.33) * 2 * math.pi) * 6
            base = (sx * 30, -6 + k * 12)
            knee = (sx * 52, -14 + k * 12 + ph)
            foot = (sx * 62, 4 + k * 12 + ph)
            tv.in_(nt(t, [base, knee, foot], 7, 2.5), "son", t.w(2.6), toi=None)
    m = hinh_tron(t, 0, 0, 40, 34)
    tv.in_(m, DEN, L, toi=DEN_TOI)
    for r_, y in enumerate((-18, -4, 10)):
        for x in np.linspace(-24 + r_ * 4, 24 - r_ * 4, 4 - (r_ == 2)):
            tv.to(net(t(vong(x, y, 7, 6, 10, a0=0.25, a1=math.pi - 0.25)), t.w(2.0)), KHAC)
    if gai:
        _vay_lua(tv, (t([(12, -30)])[0], t([(-12, -30)])[0]), t([(0, -1)])[0] - t([(0, 0)])[0], t.w(30), "son", t.w(3.2), cong=0.3)


def duoi(tv, t):
    L = t.w(4.4)
    for k, (ang, ln) in enumerate(((-0.55, 80), (0.55, 80), (0, 50))):
        q = [(0, 0), (math.sin(ang) * ln * 0.6 - 14, -math.cos(ang) * ln * 0.6), (math.sin(ang) * ln, -math.cos(ang) * ln),
             (math.sin(ang) * ln * 0.6 + 14, -math.cos(ang) * ln * 0.6)]
        tv.in_(kin(t, q, 6), "son" if k < 2 else DEN, L, toi="son_dam" if k < 2 else None)
        for f in (0.3, 0.55, 0.8):
            tv.to(du(t, [(0, 0), (math.sin(ang) * ln * f, -math.cos(ang) * ln * f)], 1.6), "son_dam" if k < 2 else KHAC)


def ngu_tinh_dau(tv, t, ha=1.0, sang_mieng=1.0):
    """Đầu Ngư Tinh nhìn chính diện (48×40 logic → ~260 đơn vị). ha: độ há miệng 0..1."""
    L = t.w(5.0)
    # vây lưng toả quạt sau đầu
    for i, g in enumerate(np.linspace(-1.15, 1.15, 9)):
        base = (math.sin(g) * 70, -70 - math.cos(g) * 30)
        tip = (math.sin(g) * 175, -80 - math.cos(g) * 130)
        side = (math.cos(g) * 16, math.sin(g) * 10)
        q = [(base[0] - side[0], base[1] + side[1]), ((base[0] + tip[0]) / 2 - side[0] * 0.6, (base[1] + tip[1]) / 2), tip,
             ((base[0] + tip[0]) / 2 + side[0] * 0.9, (base[1] + tip[1]) / 2 + 6), (base[0] + side[0], base[1] - side[1])]
        tv.in_(kin(t, q, 6), "son", L, toi="son_dam")
        tv.to(du(t, [base, ((base[0] + tip[0] * 2) / 3, (base[1] + tip[1] * 2) / 3)], 2.6), "muc")
    # vây mang hai bên
    for sx in (-1, 1):
        q = [(sx * 110, -20), (sx * 196, -60), (sx * 210, -10), (sx * 186, 30), (sx * 120, 30)]
        tv.in_(kin(t, q, 6), "son", L, toi="son_dam")
        for k in range(3):
            tv.to(du(t, [(sx * 120, 0), (sx * (190 + k * 4), -46 + k * 30)], 2.2), "son_dam")
    # hàm dưới
    jy = 30 + 110 * ha
    jaw = [(-118, 8), (-96, jy * 0.6), (-50, jy * 0.95), (0, jy), (50, jy * 0.95), (96, jy * 0.6), (118, 8)]
    m_jaw = kin(t, jaw + [(0, 20)], 8)
    tv.in_(m_jaw, DEN, L, toi=DEN_TOI)
    # lòng miệng phát sáng
    mouth = [(-100, 10), (-80, jy * 0.55), (-40, jy * 0.82), (0, jy * 0.88), (40, jy * 0.82), (80, jy * 0.55), (100, 10), (0, 18)]
    m_m = kin(t, mouth, 8)
    if sang_mieng > 0:
        tv.sang(m_m, "#FF5A1A", t.w(110), 0.9 * sang_mieng)
    tv.to(m_m, "son_dam")
    th = kin(t, [(-62, 22), (-40, jy * 0.62), (0, jy * 0.72), (40, jy * 0.62), (62, 22), (0, 30)], 8)
    tv.to(th, "son")
    tv.to(hinh_tron(t, 0, jy * 0.42 + 14, 44, 30), "#FF9A3A")
    tv.to(hinh_tron(t, 0, jy * 0.42 + 14, 24, 16), "hoe")
    tv.to(hinh_tron(t, 0, jy * 0.42 + 14, 10, 7), "bot")
    # răng dưới
    for i, x in enumerate(np.linspace(-86, 86, 9)):
        yb = np.interp(abs(x), [0, 50, 96], [jy * 0.88, jy * 0.82, jy * 0.55]) + 4
        h = 26 if i % 2 == 0 else 18
        tv.in_(da_giac(t(np.array([(x - 9, yb), (x + 9, yb), (x + 1, yb - h)], float))), KHAC, t.w(2.6))
    # đầu trên
    head = [(-128, 4), (-118, -56), (-70, -100), (0, -114), (70, -100), (118, -56), (128, 4), (96, 22), (40, 14), (0, 24), (-40, 14), (-96, 22)]
    m_h = kin(t, head, 8)
    tv.in_(m_h, DEN, L, toi=DEN_TOI, sang_="#3E4452", k=t.w(10))
    # vảy khắc trên trán
    for r_, y in enumerate((-92, -76, -60)):
        n = 5 + r_ * 2
        for x in np.linspace(-34 - r_ * 22, 34 + r_ * 22, n):
            tv.to(net(t(vong(x, y, 9, 8, 10, a0=0.25, a1=math.pi - 0.25)), t.w(2.4)), KHAC)
    # răng trên
    for i, x in enumerate(np.linspace(-92, 92, 10)):
        yb = 10 + abs(x) * 0.06
        h = 30 if i % 3 == 0 else 20
        tv.in_(da_giac(t(np.array([(x - 9, yb), (x + 9, yb), (x, yb + h)], float))), KHAC, t.w(2.6))
    # mắt vàng giận dữ
    for sx in (-1, 1):
        ex, ey = sx * 66, -38
        tv.to(hinh_tron(t, ex, ey, 34, 28), "muc")
        tv.sang(hinh_tron(t, ex, ey, 20, 16), "hoe", t.w(26), 0.55)
        tv.in_(hinh_tron(t, ex, ey, 26, 21), "hoe", t.w(3), toi="hoe_dam")
        tv.to(hinh_tron(t, ex + sx * 2, ey + 2, 6, 17), "son_dam")
        tv.to(hinh_tron(t, ex + sx * 2, ey + 2, 3, 12), "muc")
        tv.to(hinh_tron(t, ex - sx * 8, ey - 9, 4.4), "bot")
        # mày gồ chéo
        tv.to(nt(t, [(sx * 26, -50), (sx * 66, -70), (sx * 108, -62)], 18, 6), "muc")
        tv.to(du(t, [(sx * 40, -60), (sx * 66, -72), (sx * 96, -66)], 2.0), KHAC)
    # râu cá
    for sx in (-1, 1):
        pts = [(sx * 110, 14), (sx * 150, 40), (sx * 170, 100), (sx * 150, 150), (sx * 128, 160)]
        tv.in_(nt(t, pts, 12, 3), "bot", t.w(3.4))
    return m_h | m_jaw


def lo_ren(tv, x, y, s=1.0, sat=True):
    """Lò rèn đá (ô L, pha 3): miệng lò đỏ rực + khối sắt nung trên đe."""
    t = T(x, y, s)
    body = kin(t, [(-56, 10), (-50, -52), (-26, -80), (26, -80), (50, -52), (56, 10)], 6)
    tv.bong(body, 20, 20, 14, 0.45)
    tv.in_(body, "da_xam", t.w(5), toi="da_xam_toi", sang_="#9AA7A2")
    mouth = kin(t, [(-28, 6), (-26, -26), (0, -40), (26, -26), (28, 6)], 6)
    tv.sang(mouth, "#FF7A1A", t.w(120), 0.75)
    tv.in_(mouth, "son_dam", t.w(4))
    tv.to(kin(t, [(-20, 6), (-14, -18), (0, -30), (14, -18), (20, 6)], 6), "son")
    tv.to(kin(t, [(-10, 6), (0, -16), (10, 6)], 5), "hoe")
    for k in range(5):
        tv.to(du(t, [(-46 + k * 22, -60 + abs(k - 2) * 8), (-44 + k * 22, -40 + abs(k - 2) * 8)], 2.0), "muc")
    if sat:
        an = kin(t, [(46, 30), (96, 30), (86, 10), (56, 10)], 3)
        tv.in_(an, "da_xam_toi", t.w(4))
        blk = kin(t, [(56, 8), (88, 8), (88, -12), (56, -12)], 2)
        tv.sang(blk, "#FF5A1A", t.w(40), 0.9)
        tv.in_(blk, "son", t.w(3.6))
        tv.to(kin(t, [(60, 4), (84, 4), (84, -8), (60, -8)], 2), "hoe")
