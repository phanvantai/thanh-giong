# -*- coding: utf-8 -*-
"""bang_nhan_vat.png — Long Quân (đứng / ném / Hóa Rồng), 4 quái chương 1 (+ ốc), đầu Thuồng Luồng.
Mỗi hình: PHÓNG ×2 (vẽ lại bằng vector, không phóng pixel) · CỠ THẬT trên máy 1080p · HÌNH BÓNG (kiểm đọc được)."""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dh_loi import BANG, T, Tranh, ap_giay, chu, da_giac, luu, net, tron_mask, vong, FONT_THUONG  # noqa
from dh_nhan_vat import long_quan, rong_nuoc
from dh_quai import tom_binh, cua_da, sua_lua, ca_kiem, oc_muon_hon, oc_con, thuong_luong_dau, thuong_luong_dot
from dh_canh import sao_canh

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
W, H = 1800, 2480

# cỡ thật trên máy 1080 px rộng (= tỉ lệ dùng trong mockup_tran.png)
THAT = {"lq": 1.45, "tom": 1.4, "cua": 1.35, "sua": 1.5, "ca": 1.15, "oc": 1.15, "occon": 1.1, "tl": 1.25, "rong": 1.2}


def nhan(tv, txt, x, y, co=28, mau="muc", font=None, neo="mm"):
    tv.to(chu(txt, x, y, co, font=font, neo=neo), mau)


def bong_den(fn, w, h, *a, **k):
    """Vẽ một hình lên lớp riêng rồi tô đen toàn bộ → hình bóng."""
    lop = Tranh(w, h)
    fn(lop, *a, **k)
    return lop


def dan_bong(tv, lop, ox, oy):
    al = lop.px[..., 3]
    Hh, Ww = al.shape
    X, Y = int(ox * 2), int(oy * 2)
    sl = tv.px[Y:Y + Hh, X:X + Ww]
    al = al[:sl.shape[0], :sl.shape[1]]
    A = (al > 0.02).astype(np.float32)[..., None] * np.clip(al[..., None] * 1.5, 0, 1)
    sl[..., :3] = sl[..., :3] * (1 - A) + np.array([0.1, 0.08, 0.06], np.float32) * A


def tieu_de(tv, y, txt, phu):
    tv.to(da_giac(np.array([(60, y - 34), (W - 60, y - 34), (W - 60, y + 34), (60, y + 34)], float)), "son")
    tv.to(chu(txt, 100, y, 40, neo="lm"), "giay")
    tv.to(chu(phu, W - 90, y, 20, font=FONT_THUONG, neo="rm"), "giay")


def o_khung(tv, x0, y0, x1, y1, nhan_=None):
    m = da_giac(np.array([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], float))
    tv.to(m.gian(2.5) - m, "muc", a=0.6)
    if nhan_:
        nhan(tv, nhan_, (x0 + x1) / 2, y1 - 24, 22, "son_dam")


def ve(path=None):
    tv = Tranh(W, H, nen="giay")
    tv.bat_lem(0.05)
    # tiêu đề
    tv.to(chu("BẢNG NHÂN VẬT — ĐÔNG HỒ SỐNG ĐỘNG", W / 2, 70, 56), "muc")
    tv.to(chu("Mọi hình là hàm Python vẽ vector (đa giác + nét thon) → in 2 ván: nét đen than + màu phẳng. Phóng = vẽ lại, không vỡ.",
              W / 2, 122, 24, font=FONT_THUONG), "son_dam")

    # ===== HÀNG 1: LONG QUÂN
    y = 200
    tieu_de(tv, y, "LẠC LONG QUÂN", "khung hiển thị 40×44 logic (160×176 px trên máy 1080p) · hitbox r = 4 logic")
    base = y + 560
    long_quan(tv, T(190, base, THAT["lq"] * 2), "dung")
    long_quan(tv, T(560, base, THAT["lq"] * 2), "nem")
    o_khung(tv, 70, y + 60, 360, base + 80, "ĐỨNG · phóng ×2")
    o_khung(tv, 380, y + 60, 740, base + 80, "NÉM LAO · phóng ×2")
    # cỡ thật + hình bóng
    long_quan(tv, T(830, base - 170, THAT["lq"]), "dung")
    long_quan(tv, T(960, base - 170, THAT["lq"]), "nem")
    nhan(tv, "cỡ thật", 895, base - 140, 22, "son_dam")
    lop = Tranh(300, 260)
    long_quan(lop, T(70, 230, THAT["lq"]), "dung", bong_=False)
    long_quan(lop, T(200, 230, THAT["lq"]), "nem", bong_=False)
    dan_bong(tv, lop, 760, base - 110)
    nhan(tv, "hình bóng", 895, base + 160, 22, "son_dam")
    # Hóa Rồng
    o_khung(tv, 1100, y + 60, W - 60, base + 80, "HÓA RỒNG · phóng ×1,3 · góc phải: cỡ thật")
    rong_nuoc(tv, [(1270, y + 250), (1350, y + 320), (1380, y + 420), (1470, y + 480), (1540, y + 540)], THAT["rong"] * 1.3)
    rong_nuoc(tv, [(1600, y + 160), (1650, y + 200), (1660, y + 260), (1700, y + 300)], THAT["rong"] * 0.75, sang_=False)

    # ===== HÀNG 2: QUÁI CHƯƠNG 1
    y = 940
    tieu_de(tv, y, "QUÁI CHƯƠNG 1 — BIỂN ĐÔNG", "trên: phóng ×2 · dưới: cỡ thật + hình bóng đen (râu · càng · chuông · mỏ kiếm · vỏ xoắn)")
    base = y + 420
    items = [("Tôm Binh", tom_binh, "tom", 210, {}, 120, 290), ("Cua Đá", cua_da, "cua", 560, {}, 450, 650),
             ("Sứa Lửa", sua_lua, "sua", 920, {"sang_len": 0.6}, 830, 960),
             ("Cá Kiếm", ca_kiem, "ca", 1200, {}, 1110, 1330), ("Ốc Mượn Hồn", oc_muon_hon, "oc", 1630, {}, 1530, 1650)]
    rong = {"tom": 130, "cua": 160, "sua": 80, "ca": 200, "oc": 90}
    lech = {"ca": -18}
    cx = 50
    for ten, fn, k, x, kw, _r, _s in items:
        fn(tv, T(x, base, THAT[k] * 2), **kw)
        nhan(tv, ten, x, base + 60, 30)
        nhan(tv, "phóng ×2", x, base + 94, 20, "son_dam")
        w = rong[k]
        fn(tv, T(cx + w / 2 + lech.get(k, 0), base + 290, THAT[k]), **kw)
        cx += w + 30
        lop = Tranh(300, 260)
        fn(lop, T(150 + lech.get(k, 0), 220, THAT[k]), **kw)
        dan_bong(tv, lop, cx + w / 2 - 150, base + 70)
        cx += w + 66
    oc_con(tv, T(1740, base + 120, THAT["occon"]))
    nhan(tv, "Ốc Con", 1740, base + 150, 20)

    # ===== HÀNG 3: THUỒNG LUỒNG
    y = 1720
    tieu_de(tv, y, "TRÙM PHỤ — THUỒNG LUỒNG", "đầu 24×24 logic + 7 đốt + đuôi · ghép chuỗi đốt bằng code")
    base = y + 330
    for i in range(5, -1, -1):
        x = 470 + i * 78; yy = base - 40 + math.sin(i * 1.1) * 30
        thuong_luong_dot(tv, T(x, yy, THAT["tl"] * 2 * (1 - i * 0.07)), la_duoi=(i == 5))
    thuong_luong_dau(tv, T(330, base + 40, THAT["tl"] * 2.2))
    thuong_luong_dau(tv, T(1200, base - 40, THAT["tl"]))
    nhan(tv, "đầu · phóng ×2,2", 330, base + 120, 24, "son_dam")
    thuong_luong_dau(tv, T(1200, base - 40, THAT["tl"]))
    for i in range(3):
        thuong_luong_dot(tv, T(1270 + i * 52, base - 70 + (i % 2) * 10, THAT["tl"] * (1 - i * 0.1)))
    nhan(tv, "cỡ thật", 1260, base + 30, 22, "son_dam")
    lop = Tranh(220, 220)
    thuong_luong_dau(lop, T(110, 170, THAT["tl"]))
    dan_bong(tv, lop, 1460, base - 200)
    nhan(tv, "hình bóng", 1570, base + 30, 22, "son_dam")

    # ===== bảng màu
    y = 2300
    keys = ["muc", "giay", "son", "hoe", "cham", "la", "hong", "ngoc", "dong", "da_xam", "cat", "dan_a", "dan_b", "dan_vien"]
    tens = ["đen than", "giấy điệp", "đỏ son", "vàng hoè", "xanh chàm", "xanh lá", "hồng vang", "ngọc (phe ta)", "đồng",
            "đá ghềnh", "cát", "ĐẠN A", "ĐẠN B", "viền đạn"]
    cw = (W - 120) / len(keys)
    for i, (k, n) in enumerate(zip(keys, tens)):
        x = 60 + i * cw
        m = da_giac(np.array([(x + 6, y), (x + cw - 6, y), (x + cw - 6, y + 70), (x + 6, y + 70)], float))
        tv.in_(m, k, 3)
        nhan(tv, n, x + cw / 2, y + 96, 17)
        nhan(tv, BANG[k], x + cw / 2, y + 122, 16, "son_dam", font=FONT_THUONG)
    ap_giay(tv, seed=8)
    im = tv.anh()
    if path:
        luu(im, path)
    return im


if __name__ == "__main__":
    p = os.path.join(OUT, "bang_nhan_vat.png")
    ve(p)
    print(p)
