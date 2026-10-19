# -*- coding: utf-8 -*-
"""Giao diện: dải HUD giấy điệp, thanh máu/Long Khí, biểu tượng Ngũ hành, biểu tượng kỹ năng, thẻ chọn kỹ năng."""
from __future__ import annotations

import math

import numpy as np

from dh_loi import (run, BANG, FONT_DAM, FONT_THUONG, R, T, catmull, chu, da_giac, hx, net, soc, thon, tron_mask, vong)
from dh_nhan_vat import kin, nt, du, hinh_tron
from dh_canh import mat_trong, sao_canh, vo_oc_tien, lua_chay

HANH = {
    "kim":  {"ten": "Kim",  "nen": "#B9BCB6", "dam": "#6E726E", "net": "muc"},
    "thuy": {"ten": "Thủy", "nen": "cham",    "dam": "cham_dam", "net": "muc"},
    "moc":  {"ten": "Mộc",  "nen": "la",      "dam": "#2F6E35", "net": "muc"},
    "hoa":  {"ten": "Hỏa",  "nen": "son",     "dam": "son_dam", "net": "muc"},
    "tho":  {"ten": "Thổ",  "nen": "dong",    "dam": "#7A5524", "net": "muc"},
    "tr":   {"ten": "",     "nen": "giay",    "dam": "giay_toi", "net": "muc"},
}
BAC = {"thuong": ("THƯỜNG", "dong", "dong_sang"), "quy": ("QUÝ", "cham", "ngoc_sang"), "than": ("THẦN", "hoe", "bot")}


def thanh(tv, x, y, w, h, f, mau, mau_rong="#3B2A20", vach=0, sang_=False):
    """Thanh đầy f∈[0,1]: khung mực bo tròn, ruột màu phẳng + vệt sáng trên, phần rỗng sọc."""
    def rr(x0, y0, x1, y1, r):
        pts = []
        for (cx, cy, a0) in ((x1 - r, y0 + r, -math.pi / 2), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, math.pi / 2), (x0 + r, y0 + r, math.pi)):
            pts += list(vong(cx, cy, r, r, 8, a0=a0, a1=a0 + math.pi / 2 + 1e-3))
        return da_giac(np.array(pts))
    r = h / 2
    outer = rr(x, y, x + w, y + h, r)
    tv.to(outer.gian(5), "muc")
    tv.to(outer, mau_rong)
    tv.to(soc(outer, 9, 2.2, math.radians(60)), "#000000", a=0.25)
    if f > 0:
        fill = rr(x, y, x + max(h, w * f), y + h, r)
        tv.to(fill, mau)
        tv.to(rr(x + 6, y + 3, x + max(h, w * f) - 6, y + h * 0.42, h * 0.2), "#FFFFFF", a=0.35)
        if sang_:
            tv.sang(fill, mau, h * 0.9, 0.45)
    for i in range(1, vach):
        xx = x + w * i / vach
        tv.to(net(np.array([(xx, y + 2), (xx, y + h - 2)]), 2.4), "muc", a=0.6)


def bieu_tuong_hanh(tv, x, y, r, hanh, net_=3.0):
    """Huy hiệu Ngũ hành: đồng xu tròn màu hành + hình in giữa."""
    H = HANH[hanh]
    tv.in_(tron_mask(x, y, r), H["nen"], net_)
    tv.to(net(vong(x, y, r * 0.8, r * 0.8, 40), max(1.2, r * 0.07)), H["dam"])
    t = T(x, y, r / 20)
    c = "bot" if hanh not in ("kim", "tr") else "muc"
    if hanh == "kim":      # vòng bạc + thỏi
        tv.to(net(t(vong(0, 0, 9, 9, 30)), t.w(4)), "muc")
        tv.to(hinh_tron(t, 0, 0, 3.2), "bot")
    elif hanh == "thuy":   # sóng cuộn
        pts = [(-11, 4), (-6, -4), (0, -2), (4, -8), (10, -6), (8, 2), (2, 6)]
        tv.to(net(t(catmull(pts, False, 6)), t.w(3.4)), "bot")
        tv.to(net(t(np.array([(-12, 9), (-4, 6), (4, 9), (12, 6)])), t.w(3.0)), "bot")
    elif hanh == "moc":    # lá
        tv.to(kin(t, [(-10, 10), (-8, -4), (4, -12), (10, -10), (6, 2), (-4, 10)], 6), "bot")
        tv.to(du(t, [(-8, 8), (6, -8)], 2.0), "la")
    elif hanh == "hoa":    # lửa
        tv.to(kin(t, [(-8, 10), (-10, -2), (-3, -6), (0, -14), (5, -4), (9, -6), (9, 6), (2, 11)], 6), "bot")
        tv.to(kin(t, [(-3, 9), (-2, 0), (1, -5), (4, 3), (2, 9)], 5), "son")
    elif hanh == "tho":    # núi
        tv.to(da_giac(t(np.array([(-12, 9), (-4, -8), (1, 0), (5, -5), (12, 9)], float))), "bot")
        tv.to(net(t(np.array([(-4, -8), (-2, -2)])), t.w(2)), "dong")


def oc_tien_icon(tv, x, y, s=1.0):
    vo_oc_tien(tv, T(x, y, s))


def hud(tv, mau_nen="giay", phong="7/20", mau=72, mau_max=120, long_khi=0.86, so_oc=146, top=88, cao=140):
    """Dải HUD: cuộn giấy điệp ngang, mép dưới cắt hình sóng vỏ sò, viền răng cưa đồng."""
    W = tv.w
    y1 = top + cao
    n = 18
    day = [(W + 8, y1 - 2)] + [(W - i * W / n, y1 + (10 if i % 2 else -2)) for i in range(n + 1)] + [(-8, y1 - 2)]
    strip = da_giac(np.vstack([[(-8, -8), (W + 8, -8)], catmull(day, False, 4)]))
    tv.bong(strip, 0, 12, 18, 0.45)
    tv.to(strip.gian(5), "muc")
    tv.to(strip, mau_nen)
    # dải hoa văn răng cưa sát mép dưới
    for i in range(int(W / 18) + 1):
        x = i * 18
        tv.to(da_giac(np.array([(x, y1 - 14), (x + 9, y1 - 26), (x + 18, y1 - 14)], float)), "son", a=0.85)
    tv.to(net(np.array([(0, y1 - 12), (W, y1 - 12)]), 2.6), "muc")
    tv.to(net(np.array([(0, y1 - 28), (W, y1 - 28)]), 2.0), "muc")
    # thanh trạng thái hệ thống (vùng an toàn) — mờ, không đặt gì quan trọng
    tv.to(chu("9:41", 70, 44, 30), "muc")
    tv.to(tron_mask(W / 2, 40, 17), "#0A0806")       # lỗ camera
    for i in range(4):
        tv.to(da_giac(np.array([(W - 190 + i * 12, 54), (W - 190 + i * 12, 54 - 8 - i * 5), (W - 182 + i * 12, 54 - 8 - i * 5), (W - 182 + i * 12, 54)], float)), "muc")
    bt = da_giac(np.array([(W - 120, 32), (W - 64, 32), (W - 64, 56), (W - 120, 56)], float))
    tv.to(bt.gian(2.5) - bt, "muc")
    tv.to(da_giac(np.array([(W - 116, 36), (W - 78, 36), (W - 78, 52), (W - 116, 52)], float)), "muc")
    tv.to(net(np.array([(0, top - 2), (W, top - 2)]), 1.6), "muc", a=0.18)
    # MÁU
    cy = top + 38
    tim = kin(T(56, cy + 2, 1.2), [(0, 12), (-14, 0), (-14, -8), (-7, -13), (0, -7), (7, -13), (14, -8), (14, 0)], 4)
    tv.in_(tim, "son", 4, toi="son_dam")
    tv.to(hinh_tron(T(56, cy + 2, 1.2), -6, -6, 3), "hong_nhat")
    BW = 312
    thanh(tv, 88, cy - 17, BW, 34, mau / mau_max, "son", vach=0)
    m = chu(f"{mau}/{mau_max}", 88 + BW - 14, cy + 1, 26, neo="rm")
    tv.to(m.gian(3.5), "muc"); tv.to(m, "bot")
    # LONG KHÍ (+ dấu ×2 khi đầy)
    cy2 = top + 88
    th = T(54, cy2, 0.66)
    tv.in_(kin(th, [(-22, 6), (-16, -12), (6, -16), (24, -6), (26, 6), (6, 10), (-10, 14)], 6), "ngoc", 3.2)
    tv.to(hinh_tron(th, 8, -5, 4.4), "bot"); tv.to(hinh_tron(th, 9, -5, 2.4), "muc")
    tv.in_(nt(th, [(-14, -12), (-24, -28), (-36, -30)], 6, 1.5), "hoe", 2.4)
    thanh(tv, 88, cy2 - 12, BW, 24, long_khi, "ngoc", vach=4, sang_=long_khi >= 1)
    # PHÒNG: mặt trống + ấn son (dấu triện đỏ như góc tranh Đông Hồ)
    cx = W / 2 + 10
    mat_trong(tv, T(cx - 58, top + 60, 1.0), r=40)
    sw = 112 if len(phong) <= 4 else 136
    seal = da_giac(run(np.array([(cx - 8, top + 22), (cx - 8 + sw, top + 20), (cx - 6 + sw, top + 100), (cx - 10, top + 102)], float), 1.0, 2))
    tv.in_(seal, "son", 3.5, toi=None)
    tv.to(seal.co(5) - seal.co(8), "giay", a=0.9)
    tv.to(chu("PHÒNG", cx - 8 + sw / 2, top + 42, 20), "giay")
    tv.to(chu(phong, cx - 8 + sw / 2, top + 74, 38), "giay")
    # VỎ ỐC TIỀN
    xr = W - 280
    oc_tien_icon(tv, xr, top + 54, 1.6)
    m = chu(str(so_oc), xr + 28, top + 56, 40, neo="lm")
    tv.to(m.gian(1.2), "muc")
    # NÚT TẠM DỪNG (vùng chạm 144×144)
    bx, by = W - 84, top + 58
    b = tron_mask(bx, by, 50)
    tv.bong(b, 4, 8, 8, 0.4)
    tv.in_(b, "dong", 4.5, toi="#7A5524", sang_="dong_sang", k=6)
    tv.to(net(vong(bx, by, 41, 41, 40), 2.0), "#7A5524")
    for k in (-14, 0, 14):
        tv.to(net(np.array([(bx - 20, by + k), (bx + 20, by + k)]), 7.0), "muc")


def can_dieu_khien(tv, x, y, r=112, kx=40, ky=-30):
    tv.to(net(vong(x, y, r, r, 90), 5.0), "muc", a=0.32)
    tv.to(net(vong(x, y, r, r, 90), 2.2), "bot", a=0.45)
    k = tron_mask(x + kx, y + ky, 40)
    tv.to(k.gian(4), "muc", a=0.35)
    tv.to(k, "bot", a=0.45)


def thanh_trum(tv, ten, f, y=244, pha=(0.66, 0.33), dong=None):
    """Thanh máu trùm đè lên hàng tường 0: tên trùm + thanh rộng, vạch pha bằng đồng."""
    W = tv.w
    x0, x1 = 70, W - 70
    plate = da_giac(np.array([(x0 - 30, y - 6), (x1 + 30, y - 6), (x1 + 30, y + 70), (x0 - 30, y + 70)], float))
    tv.to(plate, "#000000", a=0.45)
    m = chu(ten, W / 2, y + 14, 28)
    tv.to(m.gian(5), "muc"); tv.to(m, "hoe")
    thanh(tv, x0, y + 36, x1 - x0, 24, f, "son", mau_rong="#2A1A14")
    for p in pha:
        x = x0 + (x1 - x0) * p
        tv.in_(da_giac(np.array([(x - 7, y + 30), (x + 7, y + 30), (x, y + 42)], float)), "dong_sang", 2.4)
        tv.to(net(np.array([(x, y + 38), (x, y + 58)]), 3.0), "dong_sang")
    if dong:
        m = chu(dong, W / 2, y + 100, 26)
        tv.to(m.gian(5), "muc"); tv.to(m, "bot")


def bang_chu(tv, txt, cx, cy, w, co=58, nen="son", mau="giay"):
    """Dải băng đỏ son gấp hai đầu (chú thích ảnh store)."""
    h = co * 1.7
    for sx in (-1, 1):
        tail = da_giac(np.array([(cx + sx * (w / 2 - 20), cy - h * 0.3), (cx + sx * (w / 2 + 70), cy - h * 0.3),
                                 (cx + sx * (w / 2 + 40), cy + h * 0.2), (cx + sx * (w / 2 + 70), cy + h * 0.7),
                                 (cx + sx * (w / 2 - 20), cy + h * 0.7)], float))
        tv.in_(tail, "son_dam", 5)
    band = da_giac(catmull([(cx - w / 2, cy - h / 2), (cx, cy - h / 2 - 14), (cx + w / 2, cy - h / 2),
                            (cx + w / 2, cy + h / 2), (cx, cy + h / 2 - 14), (cx - w / 2, cy + h / 2)], True, 6))
    tv.bong(band, 0, 14, 16, 0.5)
    tv.in_(band, nen, 6, toi=None)
    tv.to(band.co(9) - band.co(12), "hoe", a=0.9)
    m = chu(txt, cx, cy - 6, co)
    tv.to(m.gian(4), "muc")
    tv.to(m, mau)
