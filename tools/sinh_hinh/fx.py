#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hiệu ứng dùng chung (06 §1, §3.9, §6). M0b: bóng đổ. M1: hiệu ứng đánh (fx_m1.py) — xem cuối file.

fx/bong.png: 4 elip đen alpha 35% xếp ngang, cạnh trên thẳng hàng y = 0:
    cỡ 10×4 ở x 0 · 16×6 ở x 10 · 32×10 ở x 26 · 64×16 ở x 58  (ảnh 122 × 16).
Vẽ dưới chân mọi nhân vật/quái/bóng giả; tâm elip đặt ở điểm `chan` của sprite.
"""
from __future__ import annotations

import numpy as np

import chung

CO_BONG = [(10, 4), (16, 6), (32, 10), (64, 16)]
ALPHA_BONG = round(255 * 0.35)


def tao_bong() -> tuple[np.ndarray, dict]:
    W = sum(w for w, _ in CO_BONG)
    H = max(h for _, h in CO_BONG)
    a = chung.moi(W, H)
    vung = []
    x = 0
    for w, h in CO_BONG:
        m = chung.hinh_tron_mask(w, h, w / 2, h / 2, w / 2, h / 2)
        o = a[0:h, x:x + w]
        o[m] = (30, 26, 22, ALPHA_BONG)       # den_than, alpha 35%
        vung.append([x, 0, w, h])
        x += w
    return a, {"vung": vung, "co": [list(c) for c in CO_BONG], "alpha": 0.35,
               "ghi_chu": "vung = [x, y, rộng, cao] từng cỡ; chọn cỡ ≈ bề ngang thân"}


def sinh() -> list[tuple]:
    a, info = tao_bong()
    chung.luu(a, "fx/bong.png")
    chung.dang_ky("fx/bong.png", **info)
    from bang_mau import M
    import fx_m1
    return [("bong.png (4 cỡ)", a, 6), ("trên cát ×2", chung.tren_nen(a, M("cat")), 2)] + fx_m1.sinh()


if __name__ == "__main__":
    m = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("fx", m))
