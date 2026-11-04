#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Trùm chương 4 — Ngạc Ngư (trùm phụ) và Giao Long (trùm) (1.1, docs/10 §4 #5–#6, §5) → assets/trum/<id>.png + mục khung_hinh.json.

**BẢN TẠM**: cả hai là chuỗi đốt bơi (đầu + đốt + đuôi) như Thuồng Luồng, nên tờ là `trum/thuong_luong.png` (kiểu "xoay": mảnh dau_ngam,
dau_ha, dot, duoi — ChainView vẽ được không cần nhánh mới) **nhuộm lại** theo `kg_quai_c4.NHUOM_C4`:
  ngac_ngu  ← thuong_luong, nhuộm 'ngac' (xám rêu cá sấu), so_dot 6
  giao_long ← thuong_luong, nhuộm 'giao' (chàm lục), so_dot 8, ti_hinh lớn hơn 10%
Luật hình (docs/10 §4 #13): không vẽ bọc trứng / các con; Giao Long hết máu lặn đi — không có khung chết.
Khi có bộ vẽ thật (kg_trum_c3.py làm mẫu): thay `sinh()`, giữ tên tờ và kiểu "xoay".

Chạy: python3 tools/sinh_hinh/kg_trum_c4.py  (sau kg_quai_c4.py; rồi GODOT --headless --path . --import)
"""
from __future__ import annotations

import copy
import os

import numpy as np
from PIL import Image

import chung
import kg_khung as KK
import kg_quai_c4 as Q4

TRUM_C4 = [
    # (id, tờ nguồn, nhuộm, khóa ghi đè)
    ("ngac_ngu", "trum/thuong_luong.png", "ngac", {"so_dot": 6}),
    ("giao_long", "trum/thuong_luong.png", "giao", {"so_dot": 8}),
]


def sinh() -> list:
    khung = Q4.doc_khung()
    out = []
    for ten, nguon, kieu, them in TRUM_C4:
        a = np.asarray(Image.open(os.path.join(chung.DIR_ASSETS, nguon)).convert("RGBA")).copy()
        rel = f"trum/{ten}.png"
        b = Q4.nhuom(a, kieu)
        KK.giu_cach_dan(b, ac_mong=True)   # 06 §2: mép pha không sát lõi đạn địch, cả sau Ác Mộng (như kg_quai_c3)
        chung.luu(b, rel)
        info = copy.deepcopy(khung[nguon])
        info.update(them)
        hexes = []
        for hx in info.get("mau_hat_hex", []):
            px = np.array([[[int(hx[1:3], 16), int(hx[3:5], 16), int(hx[5:7], 16), 255]]], np.uint8)
            hexes.append(Q4._hex(tuple(Q4.nhuom(px, kieu)[0, 0, :3].astype(float))))
        info["mau_hat_hex"] = hexes
        info["ghi_chu"] = (f"BẢN TẠM chương 4 (docs/10 §4): tờ {nguon} nhuộm '{kieu}' (tools/sinh_hinh/kg_trum_c4.py) — cùng mảnh, cùng kiểu "
                           "xoay; chờ bộ vẽ riêng. " + str(info.get("ghi_chu", "")))
        info["nhuom_tam"] = {"nguon": nguon, "kieu": kieu}
        chung.dang_ky(rel, **info)
        out.append((rel, None, 1))
    return out


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
