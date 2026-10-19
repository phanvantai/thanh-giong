# -*- coding: utf-8 -*-
"""mockup_trum.png 1080×1920 — Cửa Biển, pha 3: Long Quân Hóa Rồng lao vào miệng Ngư Tinh. Ảnh store số 1."""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dh_loi import T, Tranh, ap_giay, catmull, da_giac, hx, luu, net, run, thon, tron_mask, vong, SS  # noqa
from dh_nhan_vat import rong_nuoc, hinh_tron
from dh_trum import ngu_tinh_dau, dot_than, duoi, lo_ren
from dh_canh import bien_cuon, bot_bo, ghenh, van_cat, lap_lanh_nuoc, sao_bien
from dh_fx import dan_dich, bao_tron, so_sat_thuong, gon_nuoc
from dh_ui import hud, thanh_trum, bang_chu

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
W, H = 1080, 1920
BO = [(-20, 820), (120, 790), (260, 812), (400, 800), (540, 828), (680, 806), (820, 790), (960, 816), (1100, 800)]


def chieu_sang(tv, nguon, nen=0.58):
    """Đêm giông pha 3: hạ sáng toàn cảnh rồi trả sáng theo nguồn (miệng trùm, lò rèn, rồng)."""
    Hc, Wc = tv.px.shape[:2]
    ys, xs = np.mgrid[0:Hc, 0:Wc].astype(np.float32) / SS
    Lm = np.ones((Hc, Wc, 3), np.float32) * np.array([nen * 0.92, nen * 0.95, nen * 1.08], np.float32)
    for (x, y, r, col, k) in nguon:
        g = np.exp(-((xs - x) ** 2 + (ys - y) ** 2) / (2 * r * r))[..., None]
        Lm += g * hx(col) * k
    tv.px[..., :3] *= np.clip(Lm, 0, 1.25)


def ve(path=None):
    tv = Tranh(W, H, nen="cham_dam")
    tv.bat_lem(0.06)
    rng = np.random.default_rng(4)
    # biển dữ (sóng to hơn, tối hơn)
    bien_cuon(tv, -40, -40, W + 40, 900, seed=9, buoc=60, bien_do=16, chu_ky=170, nen="cham", sau=lambda y: 0.55)
    # bờ đá
    top = catmull(BO, False, 10)
    land = da_giac(np.vstack([top, [(1100, 1940), (-20, 1940)]]))
    tv.bong(land, 0, 14, 16, 0.5, mau="#0E2233")
    tv.in_(land, "#CDB07A", 5.5)
    tv.to(land - land.doi(0, 40), "cat_toi", a=0.8)
    van_cat(tv, land, 0, 880, W, 1900, 70, seed=4, a=0.5)
    for (x, y, rx, ry, c, sd) in ((60, 980, 90, 50, 44, 1), (1010, 960, 80, 46, 40, 2), (200, 1460, 60, 34, 26, 3),
                                  (880, 1380, 70, 38, 30, 4), (40, 1300, 50, 60, 40, 5), (1050, 1560, 50, 60, 36, 6)):
        ghenh(tv, x, y, rx, ry, c, seed=sd)
    for (x, y) in ((420, 1000), (760, 1180), (330, 1720), (640, 1560)):
        sao_bien(tv, T(x, y, 0.8, rng.uniform(0, 1)), "son")
    # ---- thân Ngư Tinh uốn sau đầu (trái + phải), một phần chìm
    def chuoi(diem, buoc=64):
        c = catmull(diem, False, 30)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
        out = []
        s = 0.0
        while s < L[-1]:
            i = min(np.searchsorted(L, s), len(c) - 2)
            d = c[i + 1] - c[i]
            out.append((c[i][0], c[i][1], math.atan2(d[1], d[0])))
            s += buoc
        return out
    trai = chuoi([(400, 560), (300, 470), (190, 450), (100, 510), (40, 620)])
    phai = chuoi([(690, 560), (790, 480), (900, 460), (990, 520), (1030, 600)])
    for k, (x, y, g) in enumerate(trai[::-1]):
        dot_than(tv, T(x, y, 1.12, g + math.pi / 2 + math.pi), chan=k * 0.27)
        if k % 2 == 0:
            bot_bo(tv, [(x - 56, y + 30), (x, y + 44), (x + 56, y + 30)], ben=1, r=11, seed=k, w=3.2)
    for k, (x, y, g) in enumerate(phai[::-1]):
        dot_than(tv, T(x, y, 1.12, g - math.pi / 2), chan=k * 0.27 + 0.5)
        if k % 2 == 0:
            bot_bo(tv, [(x - 56, y + 30), (x, y + 44), (x + 56, y + 30)], ben=1, r=11, seed=10 + k, w=3.2)
    duoi(tv, T(1040, 640, 1.2, 2.4))
    bot_bo(tv, BO, ben=1, r=18, seed=3)
    # ---- đầu trùm trồi lên bờ, miệng há (pha 3)
    bot_bo(tv, [(250, 800), (400, 850), (540, 870), (680, 850), (830, 800)], ben=1, r=20, seed=7)
    ngu_tinh_dau(tv, T(540, 610, 1.85), ha=1.0, sang_mieng=1.0)
    # ---- lò rèn hai góc dưới
    lo_ren(tv, 130, 1730, 1.1, sat=True)
    lo_ren(tv, 950, 1730, 1.1, sat=False)
    # ---- báo trước: vòng đỏ (đòn B) chỗ người chơi vừa đứng
    bao_tron(tv, 300, 1290, 112, tien=0.55)
    # ---- Long Quân Hóa Rồng lao lên
    duong = [(540, 1060), (430, 1220), (540, 1400), (720, 1500), (700, 1700)]
    for k in range(6):   # vệt sóng nước phía sau
        a = k / 5
        x = 700 + math.sin(a * 5) * 40; y = 1720 + a * 70
        gon_nuoc(tv, x, y, 40 + k * 10, 8, seed=k, mau="ngoc_sang")
    rong_nuoc(tv, duong, 1.85)
    ap_giay(tv, seed=5)
    chieu_sang(tv, [(540, 760, 330, "#FF7A2A", 0.85), (130, 1700, 240, "#FF8A3A", 0.7), (950, 1700, 240, "#FF8A3A", 0.6),
                    (560, 1300, 300, "#7FE8D6", 0.45), (540, 300, 600, "#9FB7FF", 0.15)])
    # ---- đạn: quạt 7 viên từ miệng + vòng 16 viên (F) + đạn bị rồng xoá
    mx, my = 540, 780
    for i in range(7):
        a = math.radians(60 + i * 10)
        for d in (260, 430):
            if i in (2, 3, 4):
                continue
            dan_dich(tv, mx + math.cos(a) * d, my + math.sin(a) * d, 17, "a", huong=a, vet=2.6)
    for i in range(16):
        a = i * 2 * math.pi / 16
        x = 300 + math.cos(a) * 190; y = 1290 + math.sin(a) * 160
        if 380 < x < 760 and 1100 < y < 1500:
            continue
        dan_dich(tv, x, y, 14, "b", huong=a, vet=2.0)
    # đạn bị xoá quanh đầu rồng: vòng ngọc tan
    for (x, y) in ((600, 930), (520, 900), (680, 960)):
        tv.to(net(vong(x, y, 20, 20, 30), 4), "ngoc_sang")
        for k in range(6):
            a = k * math.pi / 3
            tv.to(tron_mask(x + math.cos(a) * 30, y + math.sin(a) * 30, 4), "ngoc_sang")
    # ---- số
    so_sat_thuong(tv, "720", 760, 900, 70, chi_mang=True)
    so_sat_thuong(tv, "×3", 840, 830, 40, mau="hoe")
    for (x, y, v) in ((240, 520, "45"), (880, 500, "45"), (380, 640, "90")):
        so_sat_thuong(tv, v, x, y, 40)
    # ---- giao diện
    tv.lem = None
    hud(tv, phong="20/20", mau=58, mau_max=140, long_khi=0.0, so_oc=318)
    thanh_trum(tv, "NGƯ TINH", 0.27, y=246, dong="Pha 3 · Lò rèn đỏ lửa")
    bang_chu(tv, "HÓA RỒNG · TRỪ NGƯ TINH", 540, 1846, 740, co=48)
    im = tv.anh()
    if path:
        luu(im, path)
    return im


if __name__ == "__main__":
    p = os.path.join(OUT, "mockup_trum.png")
    ve(p)
    print(p)
