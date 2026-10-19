#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Vũ khí cầm tay (06 §3.1). M1: Lao Đồng (02 §6, vũ khí có sẵn).

`nhan_vat/vu_khi_tay.png`: khung 16 × 16, hàng = vũ khí, cột = (0 cầm, 1 ném). M1 chỉ có hàng 0 = `lao_dong`;
Nỏ, Rìu, Long Châu (M2–M4) thêm hàng mới bên dưới → chỉ số cũ không đổi.
Ghép lên tay Long Quân: đặt khung sao cho `neo_cam` (điểm nắm trong khung vũ khí) trùng `neo_tay[khung]` của
nhan_vat/long_quan.png; lật ngang cùng nhân vật (khi lật: x_neo = 15 − x).
Dùng: khung đứng/chạy/trúng → cột 0 (cầm, mũi chếch lên); khung ném 0 (gồng) → cột 1 (ngang trên vai, mũi
chĩa về trước); khung ném 1–2 (buông, theo đà) → ẨN vũ khí (lao đã bay — dan/lao.png).
Màu như dan/lao.png: cán đồng xỉn, mũi đồng bóng/đồng sáng, đốc đồng tối.
"""
from __future__ import annotations

import numpy as np

import chung
from bang_mau import M

VU_KHI = ["lao_dong"]


def _lao(x0: int, y0: int, x1: int, y1: int) -> tuple[np.ndarray, list[int]]:
    """Lao từ đốc (x0, y0) tới mũi (x1, y1) trong khung 16 × 16: cán 1 px, lưỡi hình lá 3 px, đốc tối."""
    a = chung.moi(16, 16)
    diem = []
    chung_diem = chung.moi(16, 16)
    chung.duong(chung_diem, x0, y0, x1, y1, (255, 255, 255, 255))
    # thứ tự điểm theo khoảng cách tới đốc
    ys, xs = np.nonzero(chung_diem[:, :, 3])
    diem = sorted(zip(xs.tolist(), ys.tolist()), key=lambda p: (p[0] - x0) ** 2 + (p[1] - y0) ** 2)
    n = len(diem)
    for i, (x, y) in enumerate(diem):
        if i == 0:
            mau = M("dong_toi")
        elif i >= n - 3:
            mau = M("dong_bong") if i >= n - 2 else M("dong_sang")
        else:
            mau = M("dong_xin")
        chung.dat(a, x, y, mau)
    # lưỡi lá: thêm 1 px hai bên chân mũi
    bx, by = diem[n - 3]
    dx, dy = x1 - x0, y1 - y0
    L = max(1e-6, (dx * dx + dy * dy) ** 0.5)
    px, py = -dy / L, dx / L
    for s in (1, -1):
        chung.dat(a, int(round(bx + s * px)), int(round(by + s * py)), M("dong_sang"))
    # đai buộc ở chỗ nắm (giữa cán): chấm đồng sáng
    mx, my = diem[n // 2 - 1]
    chung.dat(a, mx, my, M("dong_sang"))
    gx, gy = diem[int(n * 0.35)]          # điểm nắm: 1/3 cán tính từ đốc
    return chung.vien(a), [gx, gy]


def tao_vu_khi_tay() -> tuple[np.ndarray, dict]:
    cam, neo_cam = _lao(3, 13, 13, 2)          # mũi chếch lên phải
    nem, neo_nem = _lao(1, 8, 14, 7)           # ngang, mũi về trước
    to = chung.luoi([cam, nem], 2)
    info = {
        "khung": [16, 16], "cot": 2, "hang": len(VU_KHI),
        "vu_khi": VU_KHI,
        "cot_ten": ["cam", "nem"],
        "neo_cam": [neo_cam, neo_nem],
        "dung_theo_khung_long_quan": {"cam": "dung, chay, trung", "nem": "nem khung 0 (gồng)", "an": "nem khung 1–2"},
        "ghi_chu": "chỉ số khung = hàng × 2 + cột; neo_cam[cột] = điểm nắm (đặt trùng neo_tay); lật ngang cùng Long Quân",
    }
    return to, info


def sinh() -> list[tuple]:
    to, info = tao_vu_khi_tay()
    rel = "nhan_vat/vu_khi_tay.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, **info)
    assert chung.dem_mau(to) <= 8
    # xem ghép thử lên Long Quân (khung đứng 0 và ném 0, hướng xuống)
    import os
    from PIL import Image
    lq = np.array(Image.open(os.path.join(chung.DIR_ASSETS, "nhan_vat/long_quan.png")).convert("RGBA"))
    import json
    kh = chung._KHUNG.get("nhan_vat/long_quan.png")
    if kh is None and os.path.exists(chung.FILE_KHUNG):
        kh = json.load(open(chung.FILE_KHUNG, encoding="utf-8")).get("nhan_vat/long_quan.png", {})
    kh = kh or {}
    neo_tay = kh.get("neo_tay", [])
    ghep = []
    for k, cot in ((0, 0), (2, 0), (6, 1), (10, 0)):
        o = chung.moi(32, 32)
        chung.chong(o, lq[(k // 10) * 24:(k // 10 + 1) * 24, (k % 10) * 24:(k % 10 + 1) * 24], 4, 4)
        if k < len(neo_tay):
            nx, ny = neo_tay[k]
            cx, cy = info["neo_cam"][cot]
            chung.chong(o, to[0:16, cot * 16:(cot + 1) * 16], 4 + nx - cx, 4 + ny - cy)
        ghep.append(o)
    g = chung.tren_nen(np.concatenate(ghep, axis=1), M("cat"))
    return [("vu_khi_tay.png (lao: cầm, ném)", to, 8), ("ghép lên Long Quân ×2 (đứng, chạy, gồng, lưng)", g, 2),
            ("ghép ×1", g, 1)]


if __name__ == "__main__":
    muc = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("vu_khi", muc))
