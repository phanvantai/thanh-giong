# -*- coding: utf-8 -*-
"""Quái chương 1 + Thuồng Luồng + Ngư Tinh. Hệ đơn vị cục bộ, gốc = điểm chạm đất (bóng)."""
from __future__ import annotations

import math

import numpy as np

from dh_loi import T, catmull, da_giac, net, thon, vong, hx
from dh_nhan_vat import kin, nt, du, hinh_tron

TOI = {"son": "son_dam", "hoe": "hoe_dam", "cham": "cham_dam", "da_xam": "da_xam_toi", "hong": "#C98478",
       "hong_nhat": "#E2B0A0", "la": "#2F6E35", "bot": "#D8D0BE", "dong_sang": "dong", "go": "#55301A",
       "cham_nhat": "cham", "ngoc": "#23907F", "la_non": "la"}


def _I(tv, L):
    def I(m, c, w=L, toi=True):
        tv.in_(m, c, w, toi=TOI.get(c) if toi else None)
    return I


def bong_dat(tv, t, rx, ry, dy=0, a=0.30):
    tv.to(hinh_tron(t, 0, dy, rx, ry), "#2A1E14", a=a)


# ================================================================ TÔM BINH
def tom_binh(tv, t, ngam=False):
    L = t.w(4.0); I = _I(tv, L)
    bong_dat(tv, t, 22, 7)
    # râu dài (hình bóng chữ ký) — vẽ trước, nằm sau
    for k, (ex, ey) in enumerate(((-46, -112), (-18, -122))):
        pts = [(-6 + k * 4, -60), (-14 + k * 2, -84), (ex + 10, ey + 14), (ex, ey), (ex - 16, ey + 4)]
        tv.in_(nt(t, pts, 2.6, 1.0), "son", t.w(2.4))
    # đuôi quạt
    for g in (-0.5, 0, 0.5):
        q = [(4, -8), (18 + g * 10, -2 + abs(g) * 4), (26 + g * 6, -12 + g * 8), (12, -14)]
        I(kin(t, q, 5), "hoe")
    # chân bơi
    for i in range(4):
        y = -14 - i * 7
        tv.in_(nt(t, [(-6, y), (-16, y + 4), (-20, y + 10)], 2.6, 1.4), "son", t.w(2.0))
    # thân đốt cong chữ C
    seg = [((2, -10), 13, 9), ((-1, -20), 15, 9.5), ((-3, -31), 16, 10), ((-3, -42), 16, 10)]
    for (cx, cy), rx, ry in seg:
        m = hinh_tron(t, cx, cy, rx, ry)
        I(m, "son")
        tv.to(du(t, vong(cx, cy - 2, rx * 0.72, ry * 0.5, 12, a0=math.pi + 0.5, a1=2 * math.pi - 0.5), 1.4), "hoe")
    # đai đồng
    tv.in_(nt(t, [(-17, -36), (-3, -34), (12, -37)], 3.4), "dong_sang", t.w(2.2))
    # tay ôm giáo
    giao_a, giao_b = (14, -6), (-20, -100)
    if ngam:
        giao_a, giao_b = (-30, -30), (40, -86)
    tv.in_(da_giac(t(thon([giao_a, giao_b], 3.0, 3.0, smooth=False))), "go_sang", t.w(3.0))
    gb = np.array(giao_b, float); ga = np.array(giao_a, float)
    u = (gb - ga) / np.linalg.norm(gb - ga); v = np.array([-u[1], u[0]])
    tv.in_(da_giac(t(np.array([gb - u * 14, gb - u * 8 + v * 5, gb + u * 4, gb - u * 8 - v * 5]))), "dong_sang", t.w(3.0))
    for y0 in (-38, -46):
        hand = (giao_a[0] + (giao_b[0] - giao_a[0]) * ((y0 - giao_a[1]) / (giao_b[1] - giao_a[1])),
                y0)
        tv.in_(nt(t, [(4, y0 + 4), hand], 4.4, 3.4), "son", t.w(2.6))
    # đầu giáp + mỏ nhọn (gai trán)
    head = [(-20, -52), (-8, -64), (8, -66), (20, -58), (16, -48), (0, -46), (-14, -46)]
    I(kin(t, head, 6), "son")
    I(nt(t, [(10, -64), (24, -78), (30, -90)], 6, 1), "son")
    for x in (2, 10, 18):
        tv.to(du(t, [(x - 4, -66), (x, -70), (x + 3, -66)], 1.2), "son_dam")
    # mắt cuống
    for ex, ey in ((-10, -70), (6, -73)):
        tv.in_(nt(t, [(ex * 0.6, -60), (ex, ey)], 4, 3), "son", t.w(2.4))
        tv.in_(hinh_tron(t, ex, ey, 6.4), "bot", t.w(2.6))
        tv.to(hinh_tron(t, ex + 1.2, ey + 0.4, 3.8), "muc")
        tv.to(hinh_tron(t, ex + 2.4, ey - 1.4, 1.3), "bot")
    # ria miệng
    for k in (-1, 1):
        tv.to(du(t, [(-12, -48), (-22, -44 + k * 3), (-28, -38 + k * 5)], 1.3), "muc")


# ================================================================ CUA ĐÁ
def cua_da(tv, t, gio_cang=True):
    L = t.w(4.2); I = _I(tv, L)
    bong_dat(tv, t, 50, 12, 2)
    # chân
    for sx in (-1, 1):
        for i in range(3):
            y = -18 + i * 6
            pts = [(sx * 26, y - 6), (sx * (44 + i * 3), y - 16 + i * 2), (sx * (54 + i * 2), y + 4)]
            I(nt(t, pts, 7, 4), "da_xam")
            tv.to(du(t, [pts[1], ((pts[1][0] + pts[2][0]) / 2, (pts[1][1] + pts[2][1]) / 2)], 1.2), "son")
    # càng
    def cang(sx, gio):
        base = (sx * 26, -30)
        elbow = (sx * 46, -46) if not gio else (sx * 40, -62)
        claw = (sx * 50, -64) if not gio else (sx * 40, -92)
        I(nt(t, [base, elbow, claw], 10, 9), "da_xam")
        cx, cy = claw
        th = T(*t([(cx, cy)])[0], t.s, t.goc + (sx * (-0.4 if gio else 0.6)), t.lat)
        I(kin(th, [(-14, 4), (-12, -12), (0, -22), (12, -14), (10, 2), (0, 8)], 6), "da_xam")
        I(kin(th, [(2, -12), (14, -30), (22, -26), (10, -6)], 5), "son")  # ngón trên đỏ
        I(kin(th, [(-4, -14), (-16, -30), (-22, -24), (-10, -8)], 5), "da_xam")
    cang(-1, False)
    cang(1, gio_cang)
    # mai đá
    mai = [(-38, -26), (-30, -46), (-10, -54), (10, -54), (30, -46), (38, -26), (28, -12), (0, -8), (-28, -12)]
    m = kin(t, mai, 6)
    I(m, "da_xam")
    # vết nứt khắc trắng + rêu
    for pts in ([(-24, -40), (-14, -34), (-16, -24)], [(4, -48), (10, -38), (22, -36)], [(-4, -30), (6, -22)]):
        tv.to(du(t, pts, 1.6), "bot")
    for (x, y, r) in ((-20, -46, 4), (16, -26, 3.4), (26, -42, 2.6), (-30, -22, 2.6)):
        tv.in_(hinh_tron(t, x, y, r, r * 0.8), "la_non", t.w(1.6))
    # răng cưa viền mai
    for x in np.linspace(-26, 26, 7):
        tv.to(da_giac(t(np.array([(x - 3, -50 + abs(x) * 0.15), (x, -56 + abs(x) * 0.15), (x + 3, -50 + abs(x) * 0.15)]))), "muc")
    # mắt cuống
    for sx in (-1, 1):
        tv.in_(nt(t, [(sx * 8, -50), (sx * 11, -64)], 4, 3), "da_xam", t.w(2.4))
        tv.in_(hinh_tron(t, sx * 11, -67, 5.6), "bot", t.w(2.4))
        tv.to(hinh_tron(t, sx * 11 + 0.6, -66, 3.4), "muc")
        tv.to(hinh_tron(t, sx * 11 + 1.8, -68, 1.1), "bot")
    # miệng cau có
    tv.to(du(t, [(-8, -40), (-3, -43), (3, -43), (8, -40)], 1.8), "muc")


# ================================================================ SỨA LỬA
def sua_lua(tv, t, sang_len=0.0, t_anim=0.0):
    L = t.w(3.8); I = _I(tv, L)
    bong_dat(tv, t, 22, 6, 0, a=0.22)
    cy = -52  # lơ lửng
    # xúc tu
    for i, x in enumerate((-16, -8, 0, 8, 16)):
        pts = [(x, cy + 8)]
        for k in range(1, 5):
            pts.append((x + math.sin(k * 1.4 + i + t_anim) * 6, cy + 8 + k * 9))
        tv.in_(nt(t, pts, 4.6, 1.2), "hong" if i % 2 else "son", t.w(2.4))
    # chuông
    bell = [(-26, cy + 8), (-24, cy - 10), (-12, cy - 24), (0, cy - 27), (12, cy - 24), (24, cy - 10), (26, cy + 8)]
    m = kin(t, bell + [(16, cy + 12), (8, cy + 8), (0, cy + 12), (-8, cy + 8), (-16, cy + 12)], 6)
    if sang_len > 0:
        tv.sang(m, "hoe", t.w(26), 0.9 * sang_len)
    I(m, "hong_nhat")
    # lõi lửa
    core = [(0, cy - 20), (8, cy - 8), (6, cy + 2), (0, cy + 5), (-6, cy + 2), (-8, cy - 8)]
    I(kin(t, core, 6), "hoe" if sang_len < 0.5 else "bot", t.w(2.6), toi=False)
    I(kin(t, [(0, cy - 12), (4, cy - 4), (0, cy + 1), (-4, cy - 4)], 5), "son", t.w(1.6), toi=False)
    # hoa văn chấm tròn quanh chuông
    for a in np.linspace(math.pi * 1.1, math.pi * 1.9, 5):
        tv.to(hinh_tron(t, math.cos(a) * 18, cy - 4 + math.sin(a) * 14, 2.4), "son")
    # mắt nhỏ ranh mãnh
    for sx in (-1, 1):
        tv.to(nt(t, [(sx * 13, cy - 2), (sx * 16, cy - 4), (sx * 19, cy - 2)], 2.4, 1.6), "muc")


# ================================================================ CÁ KIẾM
def ca_kiem(tv, t):
    L = t.w(4.0); I = _I(tv, L)
    bong_dat(tv, t, 50, 8, 4)
    y = -26
    # vây lưng buồm
    I(kin(t, [(-24, y - 12), (-14, y - 42), (10, y - 50), (18, y - 14)], 6), "son")
    for x in (-12, -2, 8):
        tv.to(du(t, [(x, y - 12), (x + 2, y - 40)], 1.3), "son_dam")
    # đuôi lưỡi liềm
    I(kin(t, [(-50, y), (-70, y - 20), (-64, y), (-70, y + 18)], 5), "cham")
    # thân
    body = [(-56, y), (-36, y - 12), (0, y - 16), (30, y - 10), (42, y), (30, y + 10), (0, y + 14), (-36, y + 10)]
    I(kin(t, body, 8), "cham")
    tv.to(kin(t, [(-40, y + 4), (0, y + 4), (34, y + 2), (28, y + 9), (0, y + 12), (-36, y + 9)], 6), "cham_nhat")
    for x in (-30, -18, -6, 6):
        tv.to(du(t, [(x, y - 12), (x - 3, y)], 2.4), "cham_dam")
    # mỏ kiếm
    I(nt(t, [(36, y - 3), (100, y - 6)], 6, 1.4), "bot")
    # vây ngực
    I(kin(t, [(4, y + 4), (-8, y + 22), (12, y + 12)], 4), "son")
    # mắt
    tv.in_(hinh_tron(t, 26, y - 3, 6), "hoe", t.w(2.4))
    tv.to(hinh_tron(t, 27, y - 3, 3.4), "muc")
    tv.to(hinh_tron(t, 28, y - 4.4, 1.2), "bot")
    tv.to(nt(t, [(18, y - 11), (26, y - 12), (34, y - 8)], 2.6, 1.0), "muc")


# ================================================================ ỐC MƯỢN HỒN
def oc_muon_hon(tv, t, s_con=1.0):
    L = t.w(4.0); I = _I(tv, L)
    bong_dat(tv, t, 30, 8)
    # chân cua ló ra
    for sx in (-1, 1):
        for i in range(2):
            I(nt(t, [(sx * 12, -12 - i * 6), (sx * 26, -16 - i * 4), (sx * 32, -2 - i * 2)], 5, 3), "son")
    # càng
    I(kin(t, [(-6, -16), (-22, -22), (-28, -14), (-14, -6)], 5), "son")
    I(kin(t, [(-24, -22), (-34, -30), (-30, -16)], 4), "hoe")
    # vỏ xoắn
    shell = [(-22, -20), (-14, -44), (6, -56), (24, -46), (28, -24), (16, -10), (-10, -8)]
    I(kin(t, shell, 8), "hoe")
    sp = [(8, -30)]
    for k in range(40):
        a = k * 0.32
        r = 2 + k * 0.5
        sp.append((8 + math.cos(a) * r, -30 + math.sin(a) * r * 0.9))
    tv.to(net(t(np.array(sp)), t.w(2.6)), "son")
    for (x, y) in ((-12, -24), (-6, -40), (18, -14)):
        tv.to(hinh_tron(t, x, y, 2.2), "son_dam")
    # mắt cuống
    for ex in (-16, -8):
        tv.in_(nt(t, [(ex + 4, -14), (ex, -30)], 3, 2.4), "son", t.w(2.2))
        tv.in_(hinh_tron(t, ex, -32, 4.4), "bot", t.w(2.2))
        tv.to(hinh_tron(t, ex - 0.5, -31.5, 2.6), "muc")


def oc_con(tv, t):
    L = t.w(3.6); I = _I(tv, L)
    bong_dat(tv, t, 14, 5)
    I(kin(t, [(-18, -2), (-12, -8), (14, -8), (20, -2), (10, 1), (-14, 1)], 5), "hong_nhat")
    I(kin(t, [(-10, -6), (-8, -20), (4, -26), (14, -16), (10, -6)], 6), "son")
    sp = [(2, -14)] + [(2 + math.cos(k * 0.4) * (1 + k * 0.28), -14 + math.sin(k * 0.4) * (1 + k * 0.28)) for k in range(26)]
    tv.to(net(t(np.array(sp)), t.w(2.0)), "hoe")
    for ex in (-16, -12):
        tv.to(du(t, [(ex + 2, -6), (ex, -16)], 1.6), "muc")
        tv.to(hinh_tron(t, ex, -17, 2.2), "muc")


# ================================================================ THUỒNG LUỒNG (đầu)
def thuong_luong_dau(tv, t, ha=True):
    L = t.w(4.6); I = _I(tv, L)
    # mang/vây mào hai bên
    for sx in (-1, 1):
        for k in range(3):
            q = [(sx * 20, -30 + k * 10), (sx * (52 - k * 6), -50 + k * 14), (sx * (40 - k * 4), -28 + k * 12)]
            I(kin(t, q, 5), "son" if k != 1 else "hoe")
    # mào lưng
    I(kin(t, [(-12, -52), (-8, -84), (0, -94), (8, -84), (12, -52)], 6), "son")
    for k in (-4, 0, 4):
        tv.to(du(t, [(k, -56), (k * 0.6, -84)], 1.4), "son_dam")
    # hàm dưới
    if ha:
        I(kin(t, [(-24, -14), (0, 4), (24, -14), (16, 10), (0, 18), (-16, 10)], 6), "la")
        tv.to(kin(t, [(-18, -12), (0, 2), (18, -12), (10, 4), (0, 10), (-10, 4)], 5), "son_dam")
        for x in (-12, -4, 4, 12):
            tv.in_(da_giac(t(np.array([(x - 3, 2 - abs(x) * 0.6), (x + 3, 2 - abs(x) * 0.6), (x, -6 - abs(x) * 0.6)], float))), "bot", t.w(1.6))
    # đầu
    head = [(-30, -30), (-26, -54), (-10, -64), (10, -64), (26, -54), (30, -30), (22, -14), (0, -10), (-22, -14)]
    I(kin(t, head, 8), "la")
    # vảy trán
    for r_, y in enumerate((-54, -46)):
        for x in np.linspace(-12, 12, 4 - r_):
            tv.to(net(t(vong(x, y, 4.4, 3.6, 9, a0=0.2, a1=math.pi - 0.2)), t.w(1.5)), "#2F6E35")
    # mõm + lỗ mũi
    I(kin(t, [(-16, -26), (0, -32), (16, -26), (12, -14), (0, -10), (-12, -14)], 6), "la_non")
    for sx in (-1, 1):
        tv.to(hinh_tron(t, sx * 5, -24, 2.0, 1.4), "muc")
    # răng nanh
    for sx in (-1, 1):
        tv.in_(da_giac(t(np.array([(sx * 12, -14), (sx * 8, -14), (sx * 10, -2)], float))), "bot", t.w(1.8))
    # mắt vàng đồng tử dọc
    for sx in (-1, 1):
        tv.in_(hinh_tron(t, sx * 15, -42, 7.4, 6.2), "hoe", t.w(3.0))
        tv.to(hinh_tron(t, sx * 15, -42, 1.8, 5.4), "muc")
        tv.to(hinh_tron(t, sx * 15 + 2.4, -44.5, 1.4), "bot")
        tv.to(nt(t, [(sx * 6, -52), (sx * 16, -52), (sx * 26, -46)], 3.6, 1.2), "muc")
    # râu dài
    for sx in (-1, 1):
        pts = [(sx * 14, -20), (sx * 34, -18), (sx * 48, -4), (sx * 46, 12)]
        tv.in_(nt(t, pts, 3.2, 0.8), "hoe", t.w(2.0))


def thuong_luong_dot(tv, t, la_duoi=False):
    L = t.w(4.4); I = _I(tv, L)
    if la_duoi:
        I(kin(t, [(-6, -14), (6, -14), (20, 10), (0, 4), (-20, 10)], 5), "son")
        return
    I(hinh_tron(t, 0, 0, 22, 20), "la")
    I(kin(t, [(-6, -14), (0, -30), (6, -14)], 4), "son")
    for x in (-8, 0, 8):
        tv.to(net(t(vong(x, -4, 5, 4, 9, a0=0.2, a1=math.pi - 0.2)), t.w(1.5)), "#2F6E35")
    tv.to(kin(t, [(-14, 8), (0, 14), (14, 8), (0, 18)], 5), "la_non")
