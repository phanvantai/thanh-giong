#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Trùm ghép mảnh (06 §3.4, 07 §8). M1: Thuồng Luồng — trùm phụ chương 1 (03 §3.2).

`trum/thuong_luong.png` (384 × 80): mỗi hàng một mảnh, 16 cột = 16 hướng xoay sẵn (chuoi.py):
    hàng y 0   đầu NGẬM   24 × 24 × 16
    hàng y 24  đầu HÁ     24 × 24 × 16   (há miệng: lúc trồi lên ở đòn B, lúc quẫy đuôi C)
    hàng y 48  đốt thân   16 × 16 × 16   (7 đốt dùng chung một hình; vây lưng đỏ để đọc thân uốn)
    hàng y 64  đuôi       16 × 16 × 16
Hướng i = i × 22,5°, 0 = bơi sang phải, tăng theo chiều kim đồng hồ màn hình. Tâm mảnh = tâm khung.
Nhìn từ trên xuống: lưng xanh chàm sẫm, hai mép bụng vàng cát lộ hai bên (tách khỏi nước), vây lưng/đuôi đỏ son,
mắt vàng hoa hòe. Thuồng luồng là linh vật sông nước dân gian (*Sáng tạo của game*, 03 §3.2); không vẽ kiểu rồng
Trung Hoa (không râu dài, không bờm) — đầu rắn bè, hai sừng ngắn cong ra sau.
≤ 12 màu (06 §1).
"""
from __future__ import annotations

import numpy as np

import chung
import chuoi as C
from bang_mau import M

SO_HUONG = 16

KHOI_LUNG = (M("bien_sau"), M("xanh_cham"), M("gi_dong"))
KHOI_BUNG = (M("cat_toi"), M("cat"), M("cat_sang"))
KHOI_VAY = (M("nhua_cay"), M("do_son"), M("san_ho"))
KHOI_SUNG = (M("cat_toi"), M("cat_sang"), M("trang_nga"))


_SO = [(-8.0, -5.0), (-3.0, -6.0), (2.0, -5.4), (6.6, -3.6), (9.6, -2.0), (10.6, 0.0),
       (9.6, 2.0), (6.6, 3.6), (2.0, 5.4), (-3.0, 6.0), (-8.0, 5.0), (-9.4, 0.0)]


def _phong(diem: list[tuple[float, float]], ku: float, kv: float, du: float = 0.0) -> list[tuple[float, float]]:
    return [(u * ku + du, v * kv) for u, v in diem]


def _dau(ha: bool) -> list:
    """Đầu 24 × 24 nhìn từ trên, mõm hướng +u: sọ bè hình nêm thuôn về mõm tròn (đầu rắn), mép bụng vàng lộ
    hai bên hàm, hai sừng ngắn cong ra sau, diềm vây đỏ sau gáy, mắt vàng con ngươi dọc."""
    so = C.da_giac(_SO)
    bung = C.da_giac(_phong(_SO, 1.0, 1.16))
    sung = C.doi_xung(lambda d: C.doan(-4.0, 4.2 * d, -8.2, 6.0 * d, 0.95))
    diem = C.da_giac([(-7.0, -3.6), (-10.2, -3.2), (-9.0, -1.4), (-10.6, 0.0), (-9.0, 1.4), (-10.2, 3.2),
                      (-7.0, 3.6)])
    lop = [
        (diem, KHOI_VAY, 0.8),
        (sung, KHOI_SUNG, 0.6),
    ]
    if ha:
        # há miệng: hai hàm tách chữ V (mõm xoè rộng ra), lòng miệng đỏ thẫm, lưỡi đỏ son, răng trắng hai mép
        mieng = C.da_giac([(-0.6, 0.0), (11.8, -6.0), (11.8, 6.0)])
        mo = C.da_giac(_phong(_SO, 0.98, 1.18))
        ham = C.tru(mo, mieng)
        bung_ha = C.tru(C.da_giac(_phong(_SO, 0.98, 1.34)), mieng)
        long = C.giao(C.da_giac(_phong(_SO, 0.98, 1.34)), mieng)
        rang = C.giao(long, C.tru(C.da_giac([(-0.6, 0.0), (11.8, -7.2), (11.8, 7.2)]),
                                   C.da_giac([(0.8, 0.0), (11.8, -4.4), (11.8, 4.4)])))
        lop += [
            (bung_ha, KHOI_BUNG, 0.9),
            (ham, KHOI_LUNG, 1.2),
            (long, M("nhua_cay")),
            (C.giao(long, C.da_giac([(2.4, 0.0), (11.8, -2.4), (11.8, 2.4)])), M("do_son")),
            (rang, M("trang_nga")),
        ]
    else:
        lop += [
            (bung, KHOI_BUNG, 0.9),
            (so, KHOI_LUNG, 1.2),
            (C.cham(8.6, -1.4, 0.55), M("den_than")),
            (C.cham(8.6, 1.4, 0.55), M("den_than")),
            # mép môi (hàm khép) chạy dọc hai bên mõm
            (C.doan(3.0, -5.0, 8.8, -2.6, 0.5), M("bien_sau")),
            (C.doan(3.0, 5.0, 8.8, 2.6, 0.5), M("bien_sau")),
        ]
    # gờ mày sẫm + mắt vàng hai bên, con ngươi dọc (chấm tối)
    lop += [
        (C.doan(-1.6, -3.0, 3.0, -3.6, 0.55), M("bien_sau")),
        (C.doan(-1.6, 3.0, 3.0, 3.6, 0.55), M("bien_sau")),
        (C.elip(1.0, -3.9, 1.9, 1.35), M("vang_hoa_hoe")),
        (C.elip(1.0, 3.9, 1.9, 1.35), M("vang_hoa_hoe")),
        (C.elip(1.4, -3.9, 0.5, 1.0), M("den_than")),
        (C.elip(1.4, 3.9, 0.5, 1.0), M("den_than")),
    ]
    return lop


def _dot() -> list:
    """Đốt thân 16 × 16: lưng tròn hơi bè ngang, mép bụng vàng hai bên, vây lưng đỏ chĩa ra sau."""
    lung = C.elip(0.0, 0.0, 5.4, 5.3)
    bung = C.elip(0.0, 0.0, 5.0, 6.3)
    vay = C.da_giac([(0.6, 0.0), (-6.7, -1.5), (-5.9, 0.0), (-6.7, 1.5)])
    return [
        (bung, KHOI_BUNG, 0.9),
        (lung, KHOI_LUNG, 1.1),
        # vòng vảy tối phía sau đốt → đọc được đốt nối đốt
        (C.giao(lung, C.tru(C.elip(-2.2, 0.0, 3.4, 6.0), C.elip(-1.2, 0.0, 3.4, 6.0))), M("bien_sau")),
        (vay, KHOI_VAY, 0.6),
    ]


def _duoi() -> list:
    """Đuôi 16 × 16: thân thon về sau + vây đuôi xoè đỏ có gân."""
    than = C.hop(C.elip(1.9, 0.0, 4.7, 4.0), C.elip(-1.6, 0.0, 3.2, 2.4))
    bung = C.hop(C.elip(1.9, 0.0, 4.5, 4.7), C.elip(-1.6, 0.0, 3.0, 3.0))
    vay = C.da_giac([(-1.6, 0.0), (-5.6, -3.8), (-5.0, -1.8), (-6.6, 0.0), (-5.0, 1.8), (-5.6, 3.8)])
    gan = C.hop(C.doan(-2.2, 0.0, -5.2, -3.2, 0.4), C.doan(-2.2, 0.0, -5.2, 3.2, 0.4))
    return [
        (vay, KHOI_VAY, 0.6),
        (C.giao(vay, gan), M("nhua_cay")),
        (bung, KHOI_BUNG, 0.9),
        (than, KHOI_LUNG, 1.0),
    ]


def tao_thuong_luong() -> tuple[np.ndarray, dict]:
    hang = [
        C.to_huong(24, 24, _dau(False), SO_HUONG, "dau_ngam"),
        C.to_huong(24, 24, _dau(True), SO_HUONG, "dau_ha"),
        C.to_huong(16, 16, _dot(), SO_HUONG, "dot"),
        C.to_huong(16, 16, _duoi(), SO_HUONG, "duoi"),
    ]
    to, ys = C.to_ghep(hang)
    info = {
        "so_huong": SO_HUONG,
        "huong": "cột i = hướng i × 22,5° (0 bơi sang phải, tăng theo chiều kim đồng hồ màn hình); tâm mảnh = tâm khung",
        "manh": {
            "dau_ngam": {"x": 0, "y": ys[0], "khung": [24, 24], "so_khung": SO_HUONG},
            "dau_ha": {"x": 0, "y": ys[1], "khung": [24, 24], "so_khung": SO_HUONG},
            "dot": {"x": 0, "y": ys[2], "khung": [16, 16], "so_khung": SO_HUONG},
            "duoi": {"x": 0, "y": ys[3], "khung": [16, 16], "so_khung": SO_HUONG},
        },
        "so_dot": 7,
        "ban_kinh_goi_y": {"dau": 9, "dot": 6, "duoi": 5},
        "khoang_dot_goi_y": {"dau_dot": 12, "dot_dot": 9},
        "mau_hat": ["xanh_cham", "do_son"],
        "ghi_chu": "chuỗi: đầu + 7 đốt + đuôi (03 §3.2). Vẽ đuôi → đốt (từ cuối lên) → đầu để đầu nằm trên. "
                   "Mỗi mảnh chọn cột theo hướng của chính mảnh đó (vector tới mảnh trước). Lặn (đòn B): ẩn chuỗi, vẽ fx/bong_lan.png "
                   "theo vị trí bóng; trồi: dùng dau_ha + fx/song_nuoc.png. Chớp trắng/Tinh Anh: shader như quái.",
    }
    return to, info


def sinh() -> list[tuple]:
    to, info = tao_thuong_luong()
    rel = "trum/thuong_luong.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, **info)
    n = chung.dem_mau(to)
    assert n <= 12, f"thuong_luong dùng {n} màu (> 12)"
    return [("thuong_luong.png (4 hàng × 16 hướng)", to, 4)] + _xem_chuoi(to, info)


def _xem_chuoi(to: np.ndarray, info: dict) -> list[tuple]:
    """Dựng thử thân uốn trên hồ nước (cỡ thật và ×2) để soát độ đọc được của đốt."""
    import math
    W, H = 176, 96
    nen = chung.moi(W, H, M("bien"))
    nen[:, :8] = M("cat")
    nen[:, W - 8:] = M("cat")
    kh = info["khoang_dot_goi_y"]
    khoang = [kh["dau_dot"]] + [kh["dot_dot"]] * 7
    duong = lambda t: (150 - t, 48 + 24 * math.sin(t / 18.0))
    out = nen.copy()
    C.dat_chuoi(out, to, info["manh"], ["dau_ngam"] + ["dot"] * 7 + ["duoi"], khoang, duong)
    out2 = nen.copy()
    C.dat_chuoi(out2, to, info["manh"], ["dau_ha"] + ["dot"] * 7 + ["duoi"], khoang,
                lambda t: (88 + 34 * math.cos(t / 30.0), 48 + 34 * math.sin(t / 30.0)))
    return [("thân uốn trên hồ (ngậm) ×1", out, 1), ("×2", out, 2), ("há, cuộn tròn ×2", out2, 2)]


if __name__ == "__main__":
    muc = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("trum", muc))
