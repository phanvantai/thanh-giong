#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Đạn (06 §3.2). M0b: đạn địch A/B (cho Tôm Binh và cảnh thử 256 đạn) + lao đồng của người chơi.

dan/dan_dich_a.png, dan/dan_dich_b.png — ô 10 × 10, 2 cột (khung nhấp) × 3 hàng (cỡ 6, 8, 10),
    hình đặt GIỮA ô (tâm đạn = tâm ô (5, 5)). Lớp từ ngoài vào: viền sáng hồng ngà 1 px,
    viền tối den_than 1 px, lõi màu dành riêng. Màu đạn địch KHÔNG dùng ở nơi khác (kiem_mau.py).
dan/lao.png — 16 khung 12 × 12 xoay sẵn, khung i hướng i × 22,5° (0 = sang phải, chiều kim
    đồng hồ trên màn hình vì trục y hướng xuống). Lao đồng: cán đồng xỉn, mũi đồng bóng.
"""
from __future__ import annotations

import math

import numpy as np

import chung
from bang_mau import M

CO_DAN = (6, 8, 10)
O_DAN = 10


def _dan_tron(co: int, loi: str, nhap: int) -> np.ndarray:
    """Một viên đạn địch cỡ `co` đặt giữa ô 10 × 10."""
    a = chung.moi(O_DAN, O_DAN)
    c = O_DAN / 2.0
    r = co / 2.0
    yy, xx = np.mgrid[0:O_DAN, 0:O_DAN]
    d = np.sqrt((xx + 0.5 - c) ** 2 + (yy + 0.5 - c) ** 2)
    ngoai = d <= r + 0.15
    toi = d <= r - 0.85
    loi_m = d <= r - 1.85
    if co == 6:
        loi_m = d <= r - 1.6           # lõi 2 × 2 → hơi tròn hơn
    a[ngoai] = M("dan_vien")
    a[toi] = M("den_than")
    a[loi_m] = M(loi)
    if nhap == 1:
        # khung nhấp: chấm sáng trên-trái của lõi
        ys, xs = np.nonzero(loi_m)
        x0, y0 = xs.min(), ys.min()
        a[y0, x0] = M("dan_vien")
        if co >= 8:
            a[y0, x0 + 1] = M("dan_vien")
            a[y0 + 1, x0] = M("dan_vien")
    return a


def tao_dan_dich(loi: str) -> np.ndarray:
    khung = []
    for co in CO_DAN:
        for nhap in (0, 1):
            khung.append(_dan_tron(co, loi, nhap))
    return chung.luoi(khung, 2)


def _lao(goc: float) -> np.ndarray:
    """Lao đồng 12 × 12 hướng `goc` (radian)."""
    a = chung.moi(12, 12)
    dx, dy = math.cos(goc), math.sin(goc)
    c = 6.0
    nua = 4.2
    # cán: đoạn Bresenham từ đuôi tới mũi (8-liên thông, không răng cưa lộn xộn)
    x0, y0 = int(round(c - 0.5 - nua * dx)), int(round(c - 0.5 - nua * dy))
    x1, y1 = int(round(c - 0.5 + nua * dx)), int(round(c - 0.5 + nua * dy))
    diem = _bresenham(x0, y0, x1, y1)
    so = len(diem)
    for i, (x, y) in enumerate(diem):
        if i >= so - 3:
            mau = M("dong_bong")
        else:
            mau = M("dong_xin")
        chung.dat(a, x, y, mau)
    # chấm sáng giữa cán (phản quang đồng)
    mx, my = diem[so // 2 - 1]
    chung.dat(a, mx, my, M("dong_sang"))
    # lưỡi lao: thêm 1 px cạnh chân mũi về phía trên-trái (phía sáng) → mũi hình lá
    bx, by = diem[so - 3]
    px, py = -dy, dx
    if px + py > 0:
        px, py = -px, -py
    chung.dat(a, int(round(bx + px)), int(round(by + py)), M("dong_sang"))
    return chung.vien(a)


def _bresenham(x0: int, y0: int, x1: int, y1: int) -> list[tuple[int, int]]:
    out = []
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx = 1 if x0 < x1 else -1
    sy = 1 if y0 < y1 else -1
    err = dx + dy
    while True:
        out.append((x0, y0))
        if x0 == x1 and y0 == y1:
            return out
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def tao_lao() -> np.ndarray:
    return chung.luoi([_lao(i * math.pi / 8) for i in range(16)], 16)


def sinh() -> list[tuple]:
    muc: list[tuple] = []
    for ten, loi in (("dan_dich_a", "dan_a_loi"), ("dan_dich_b", "dan_b_loi")):
        to = tao_dan_dich(loi)
        rel = f"dan/{ten}.png"
        chung.luu(to, rel)
        chung.dang_ky(rel, khung=[O_DAN, O_DAN], cot=2, hang=3, co_theo_hang=list(CO_DAN),
                      tam=[5, 5], hoat_canh={"nhap": [0, 1]}, fps_goi_y=6,
                      ghi_chu="hàng = cỡ (6, 8, 10 px), cột = khung nhấp; hình giữa ô 10×10")
        muc.append((f"{ten}.png", to, 8))
        muc.append((f"{ten} trên cát / biển sâu", np.concatenate(
            [chung.tren_nen(to, M("cat"), 2), chung.tren_nen(to, M("bien_sau"), 2)], axis=1), 2))
    to = tao_lao()
    chung.luu(to, "dan/lao.png")
    chung.dang_ky("dan/lao.png", khung=[12, 12], cot=16, hang=1, tam=[6, 6], so_huong=16,
                  ghi_chu="khung i = hướng i×22,5° (0 sang phải, tăng theo chiều kim đồng hồ màn hình)")
    muc.append(("lao.png (16 hướng)", to, 6))
    muc.append(("lao trên cát ×2", chung.tren_nen(to, M("cat")), 2))
    return muc


if __name__ == "__main__":
    m = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("dan", m))
