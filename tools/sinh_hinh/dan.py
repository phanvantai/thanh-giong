#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Đạn (06 §3.2). M0b: đạn địch A/B (cho Tôm Binh và cảnh thử 256 đạn) + lao đồng của người chơi.

dan/dan_dich_a.png, dan/dan_dich_b.png — ô 10 × 10, 2 cột (khung nhấp) × 3 hàng (cỡ 6, 8, 10),
    hình đặt GIỮA ô (tâm đạn = tâm ô (5, 5)). Cỡ 10: lớp từ ngoài vào viền sáng hồng ngà 1 px,
    viền tối den_than 1 px, lõi màu dành riêng. Cỡ 8: như cỡ 10 nhưng vòng tối chỉ ở nửa dưới-phải. Cỡ 6 (bán kính 3) vẽ riêng: viền sáng 1 px, lõi 4 × 4, viền tối CHỈ ở
    cung dưới-phải của vành (bóng theo ánh sáng trên-trái) — vòng tối đủ 1 px quanh lõi 2 × 2 thì thu 50% (02 §12 mục 6)
    nuốt mất màu lõi, viên đạn chỉ còn chấm tím xám đục. Màu đạn địch KHÔNG dùng ở nơi khác (kiem_mau.py).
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
    if co == 6:
        # cỡ nhỏ nhất: lõi 4 × 4 (= mọi pixel trong vành), viền tối chỉ ở cung dưới-phải của vành sáng
        loi_m = d <= r - 0.85
        vanh = ngoai & ~loi_m
        duoi_phai = (xx + 0.5 - c) + (yy + 0.5 - c) > 1.0
        a[ngoai] = M("dan_vien")
        a[vanh & duoi_phai] = M("den_than")
    else:
        toi = d <= r - 0.85
        loi_m = d <= r - 1.85
        if co == 8:
            # cỡ 8: vòng tối chỉ nửa dưới-phải, nửa trên-trái nhường cho lõi (thu 50% vẫn ra hồng/xanh chanh rõ)
            loi_m = loi_m | (toi & ((xx + 0.5 - c) + (yy + 0.5 - c) <= 0.0))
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


def thu_nua(a: np.ndarray) -> np.ndarray:
    """Thu 50% bằng song tuyến (như ảnh chụp trận thu nhỏ, 02 §12 mục 6 / 07 §9.5) để soát mắt độ đọc được."""
    from PIL import Image
    img = Image.fromarray(a, "RGBA")
    return np.array(img.resize((max(1, a.shape[1] // 2), max(1, a.shape[0] // 2)), Image.BILINEAR))


def kiem_thu_nua(to: np.ndarray, loi: str, nguong: float = 12.0) -> None:
    """Tự kiểm 02 §12 mục 6: mỗi cỡ đạn đặt trên cát / biển sâu (2 pha lệch 0 và 1 px), thu 50% song tuyến —
    phải còn ít nhất một pixel gần màu lõi (CIEDE2000 ≤ `nguong`), tức vẫn nhận ra là đạn hồng / xanh chanh."""
    import os
    import sys
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from kiem_mau import de
    from PIL import Image
    for hang, co in enumerate(CO_DAN):
        o = to[hang * O_DAN:(hang + 1) * O_DAN, 0:O_DAN]
        for nen in ("cat", "bien_sau", "ngoc", "xam_toi"):
            for lech in (0, 1):
                b = chung.moi(20, 20, M(nen))
                chung.chong_pha(b, o, 4 + lech, 4 + lech)
                for loc in (Image.BILINEAR, Image.BOX):
                    s = np.array(Image.fromarray(b, "RGBA").convert("RGB").resize((10, 10), loc)).reshape(-1, 3)
                    gan = min(de(tuple(int(v) for v in p), M(loi)[:3]) for p in s)
                    assert gan <= nguong, f"đạn {loi} cỡ {co} trên {nen} thu 50%: lõi mất màu (ΔE {gan:.1f} > {nguong})"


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
        kiem_thu_nua(to, loi)
        rel = f"dan/{ten}.png"
        chung.luu(to, rel)
        chung.dang_ky(rel, khung=[O_DAN, O_DAN], cot=2, hang=3, co_theo_hang=list(CO_DAN),
                      tam=[5, 5], hoat_canh={"nhap": [0, 1]}, fps_goi_y=6,
                      ghi_chu="hàng = cỡ (6, 8, 10 px), cột = khung nhấp; hình giữa ô 10×10")
        muc.append((f"{ten}.png", to, 8))
        tren = np.concatenate([chung.tren_nen(to, M("cat"), 2), chung.tren_nen(to, M("bien_sau"), 2)], axis=1)
        muc.append((f"{ten} trên cát / biển sâu", tren, 2))
        muc.append(("thu 50% (song tuyến) ×4", thu_nua(tren), 4))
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
