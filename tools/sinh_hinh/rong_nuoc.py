#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Rồng nước — dạng Hóa Rồng của Lạc Long Quân (02 §3, 06 §3.1). Chuỗi 4 đốt: đầu + 2 thân + đuôi.

`nhan_vat/rong_nuoc.png` (256 × 56): mỗi hàng một mảnh, 16 cột = 16 hướng xoay sẵn (chuoi.py, như trum/):
    hàng y 0   đầu NGẬM  16 × 16 × 16
    hàng y 16  đầu GẦM   16 × 16 × 16   (há miệng — lúc bắt đầu hóa và lúc kết thúc bằng sóng nước)
    hàng y 32  thân      12 × 12 × 16   (hai đốt thân dùng chung)
    hàng y 44  đuôi      12 × 12 × 16   ← chú ý: hàng đuôi cao 12, nên tờ cao 56
Thân SÁNG (bọt/trắng ngà, bóng ngọc) + bờm, vây xanh ngọc + sừng đồng dày: tách hẳn với Thuồng Luồng (khối tối xanh chàm
sẫm, vây đỏ) bằng độ sáng, và với nền nước (xem tools/out/xem_phong_c1_phu.png).
Cùng 8 màu với bảng của Long Quân + vàng mắt (06 §1, ≤ 8 màu nhân vật): den_than, bien, ngoc, bot, trang_nga,
dong_sang, dong_bong, vang_hoa_hoe.
"""
from __future__ import annotations

import numpy as np

import chung
import chuoi as C
from bang_mau import M

SO_HUONG = 16
# Thân sáng (ngọc → bọt → trắng ngà): rồng là khối SÁNG nhất trên hồ, Thuồng Luồng là khối TỐI (xanh chàm sẫm) — tách
# nhau bằng độ sáng, không chỉ bằng sắc (trận trùm phụ c1_phu: rồng bơi cùng hồ với Thuồng Luồng).
KHOI_THAN = (M("ngoc"), M("bot"), M("trang_nga"))
KHOI_BOM = (M("bien"), M("ngoc"), M("bot"))          # bờm, vây: xanh ngọc trên thân sáng
KHOI_SUNG = (M("dong_sang"), M("dong_bong"), M("dong_bong"))


def _dau(gam: bool) -> list:
    """Đầu 16 × 16, mõm hướng +u: sọ tròn + mõm dài, hai sừng đồng vuốt ra sau, bờm bọt sóng sau gáy,
    hai râu ngắn trắng ở mõm (rồng Việt, không bờm sư tử), mắt vàng."""
    so = C.hop(C.elip(-0.6, 0.0, 3.4, 2.9), C.elip(2.8, 0.0, 3.3, 2.0))
    # bờm: một chỏm sóng bạc sau gáy, chẻ ba mũi
    bom = C.da_giac([(-1.6, -2.0), (-5.2, -2.4), (-4.2, -0.9), (-5.9, 0.0), (-4.2, 0.9), (-5.2, 2.4), (-1.6, 2.0)])
    sung = C.doi_xung(lambda d: C.doan(-0.6, 1.9 * d, -4.2, 4.4 * d, 0.8))   # sừng đồng dày (0,8), dễ thấy ở cỡ thật
    lop = [(bom, KHOI_BOM, 0.6), (sung, KHOI_SUNG, 0.5)]
    if gam:
        mieng = C.da_giac([(1.4, 0.0), (6.8, -2.8), (6.8, 2.8)])
        ham = C.tru(C.hop(C.elip(-0.6, 0.0, 3.4, 2.9), C.elip(2.9, 0.0, 3.5, 2.8)), mieng)
        long = C.giao(C.elip(2.9, 0.0, 3.5, 2.8), mieng)
        lop += [
            (ham, KHOI_THAN, 0.8),
            (long, M("bien")),
            (C.giao(long, C.tru(C.da_giac([(1.4, 0.0), (6.8, -3.4), (6.8, 3.4)]),
                                 C.da_giac([(2.4, 0.0), (6.8, -1.8), (6.8, 1.8)]))), M("trang_nga")),
        ]
    else:
        lop += [
            (so, KHOI_THAN, 0.8),
            (C.cham(5.2, -0.8, 0.45), M("bien")),
            (C.cham(5.2, 0.8, 0.45), M("bien")),
        ]
    lop += [
        (C.elip(0.4, -2.2, 1.1, 0.9), M("vang_hoa_hoe")),
        (C.elip(0.4, 2.2, 1.1, 0.9), M("vang_hoa_hoe")),
        (C.cham(0.7, -2.2, 0.42), M("den_than")),
        (C.cham(0.7, 2.2, 0.42), M("den_than")),
    ]
    return lop


def _than() -> list:
    """Đốt thân 12 × 12: lưng ngọc, hai vây bọt chĩa ra sau, gai lưng trắng, vòng vảy."""
    than = C.elip(0.0, 0.0, 3.6, 3.4)
    vay = C.doi_xung(lambda d: C.da_giac([(0.2, 2.0 * d), (-4.0, 2.9 * d), (-2.8, 1.2 * d)]))
    gai = C.da_giac([(1.2, 0.0), (-4.7, -1.0), (-4.0, 0.0), (-4.7, 1.0)])
    return [
        (vay, KHOI_BOM, 0.5),
        (than, KHOI_THAN, 0.8),
        (C.giao(than, C.tru(C.elip(-1.2, 0.0, 2.2, 4.0), C.elip(-0.5, 0.0, 2.2, 4.0))), M("bien")),
        (gai, M("trang_nga")),
    ]


def _duoi() -> list:
    """Đuôi 12 × 12: thân thon + vây đuôi xoè như ngọn sóng (bọt, gân ngọc)."""
    than = C.hop(C.elip(1.6, 0.0, 3.2, 2.6), C.elip(-1.0, 0.0, 2.2, 1.7))
    vay = C.da_giac([(-1.4, 0.0), (-3.8, -3.0), (-3.4, -1.2), (-4.8, 0.0), (-3.4, 1.2), (-3.8, 3.0)])
    gan = C.hop(C.doan(-1.8, 0.0, -3.6, -2.6, 0.35), C.doan(-1.8, 0.0, -3.6, 2.6, 0.35))
    return [
        (vay, KHOI_BOM, 0.5),
        (C.giao(vay, gan), M("ngoc")),
        (than, KHOI_THAN, 0.8),
    ]


def tao_rong_nuoc() -> tuple[np.ndarray, dict]:
    hang = [
        C.to_huong(16, 16, _dau(False), SO_HUONG, "dau_ngam"),
        C.to_huong(16, 16, _dau(True), SO_HUONG, "dau_gam"),
        C.to_huong(12, 12, _than(), SO_HUONG, "than"),
        C.to_huong(12, 12, _duoi(), SO_HUONG, "duoi"),
    ]
    to, ys = C.to_ghep(hang)
    info = {
        "so_huong": SO_HUONG,
        "huong": "cột i = hướng i × 22,5° (0 sang phải, tăng theo chiều kim đồng hồ màn hình); tâm mảnh = tâm khung",
        "manh": {
            "dau_ngam": {"x": 0, "y": ys[0], "khung": [16, 16], "so_khung": SO_HUONG},
            "dau_gam": {"x": 0, "y": ys[1], "khung": [16, 16], "so_khung": SO_HUONG},
            "than": {"x": 0, "y": ys[2], "khung": [12, 12], "so_khung": SO_HUONG},
            "duoi": {"x": 0, "y": ys[3], "khung": [12, 12], "so_khung": SO_HUONG},
        },
        "chuoi": ["dau", "than", "than", "duoi"],
        "ban_kinh_cham": 14,
        "khoang_dot_goi_y": {"dau_than": 8, "than_than": 7, "than_duoi": 7},
        "ghi_chu": "02 §3: chuỗi 4 đốt (đầu, thân, thân, đuôi). dau_gam 0,3 s đầu và lúc sóng kết thúc; còn lại dau_ngam. "
                   "Vẽ đuôi → thân → đầu; vệt nước fx/vet_nuoc.png thả sau đuôi mỗi ~0,05 s. Không cần bóng đổ khi hóa (rồng bơi trên mặt nước/cát).",
    }
    return to, info


def sinh() -> list[tuple]:
    to, info = tao_rong_nuoc()
    rel = "nhan_vat/rong_nuoc.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, **info)
    n = chung.dem_mau(to)
    assert n <= 8, f"rong_nuoc dùng {n} màu (> 8)"
    return [("rong_nuoc.png (4 hàng × 16 hướng)", to, 4)] + _xem(to, info)


def _xem(to: np.ndarray, info: dict) -> list[tuple]:
    import math
    out = []
    thu_tu = ["dau_ngam", "than", "than", "duoi"]
    kh = [info["khoang_dot_goi_y"][k] for k in ("dau_than", "than_than", "than_duoi")]
    for ten_nen, mau in (("cát", "cat"), ("biển", "bien")):
        nen = chung.moi(112, 48, M(mau))
        C.dat_chuoi(nen, to, info["manh"], thu_tu, kh, lambda t: (36 - t, 24 + 12 * math.sin(t / 7.0)))
        C.dat_chuoi(nen, to, info["manh"], ["dau_gam"] + thu_tu[1:], kh,
                    lambda t: (84 + 14 * math.cos(-t / 14.0), 24 + 14 * math.sin(-t / 14.0)))
        out += [(f"rồng uốn trên {ten_nen} ×1", nen, 1), ("×2", nen, 2)]
    return out


if __name__ == "__main__":
    muc = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("rong_nuoc", muc))
