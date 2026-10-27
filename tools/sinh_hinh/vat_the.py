#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Vật thể trong phòng (06 §3.5). M1: đạo cụ Miếu (phòng 5; sơ đồ chung_mieu của luồng G).

vat_the/mieu.png    32 × 32 × 2   bàn thờ đá phủ đúng khối 2 × 2 ô `M`: mặt trước khắc hoa văn Đông Sơn (răng cưa,
                                  vòng tròn tiếp tuyến), trên đặt bát hương đồng ba nén nhang + hai chén nước.
                                  Khung 0/1: đầu nhang đỏ nhấp (2 fps). Khói hương là HẠT do code (06 §3.5): bốc từ `neo_khoi`.
vat_the/den_da.png  16 × 24 × 2   cột đá đặt đèn dầu đồng (cho ô `#` đứng riêng trong phòng Miếu). Đáy khung trùng đáy ô,
                                  nhô 8 px lên ô trên. Khung 0/1: ngọn lửa lay (4 fps); `neo_lua` = tâm lửa (hạt, quầng sáng).
Quy tắc tôn trọng (03 §1.4): đền miếu không bao giờ bị phá → không có khung vỡ; không mái cong kiểu chùa Trung Hoa/Nhật,
không chữ Hán, không dáng đèn đá kiểu Nhật (không mũ mái) — cột đá vuông khắc vòng tròn, đèn là bát dầu đồng.
Mỗi khung ≤ 8 màu (06 §1; sinh() tự kiểm): bàn thờ = đá (den_than, da_tang, xam_toi, xam_sang) + đồng (dong_toi, dong_xin,
dong_bong) + đỏ son đầu nhang; đèn = đá 4 màu + đồng 3 màu + vàng hoa hòe ngọn lửa.
"""
from __future__ import annotations

import numpy as np

import chung
import hoa_van
from bang_mau import M

O = M("den_than")


def _ban_tho(khung: int) -> np.ndarray:
    W = H = 32
    a = chung.moi(W, H)
    # thân bàn thờ: mặt trước (đá xám tối) y 15–29, mặt trên (đá sáng) y 10–15, bệ chân y 29–31
    a[15:29, 2:30] = M("xam_toi")
    a[10:15, 1:31] = M("xam_sang")
    a[10, 1:31] = M("dong_bong")      # mép sáng mặt trên: ánh nến hắt lên (dùng lại màu đồng bóng, giữ ≤ 8 màu)
    a[14, 1:31] = M("da_tang")        # gờ mặt trên đổ bóng xuống mặt trước
    a[29:31, 0:32] = M("da_tang")
    a[29, 0:32] = M("xam_toi")
    # hoa văn khắc mặt trước: dải răng cưa trên, vòng tròn tiếp tuyến giữa, răng cưa ngược dưới
    rc = hoa_van.rang_cua(26, 2, 6)
    a[16:18, 3:29][rc] = M("da_tang")
    vong = hoa_van.vong_tiep_tuyen(2, 4, khoang=2)
    x0 = 3 + (26 - vong.shape[1]) // 2
    a[20:20 + vong.shape[0], x0:x0 + vong.shape[1]][vong] = M("da_tang")
    # sáng nhẹ mép trên của vòng khắc (khắc lõm: mép dưới tối, mép trên sáng)
    a[26:28, 3:29][rc[::-1]] = M("da_tang")
    a[15:29, 2] = M("xam_sang")
    a[15:29, 29] = M("da_tang")
    # bát hương đồng giữa mặt trên
    bat = chung.elip(W, H, 16.0, 10.6, 5.2, 3.6) & (np.mgrid[0:H, 0:W][0] >= 9)
    o = chung.moi(W, H)
    chung.to_khoi(o, bat, M("dong_toi"), M("dong_xin"), M("dong_bong"), sigma=1.0, nguong=0.3)
    chung.chong(a, o)
    a[8, 12:21] = M("dong_bong")      # miệng bát (vành sáng)
    a[9, 11:22] = M("dong_toi")       # lòng tro
    a[9, 13:20] = M("xam_sang")
    # hai chén nước đồng nhỏ hai bên (mặt nước hắt sáng)
    for cx in (6, 26):
        c = chung.elip(W, H, cx, 11.6, 2.2, 1.4)
        a[c] = M("dong_xin")
        a[11, cx - 1:cx + 1] = M("dong_bong")
    a = chung.vien(a)
    # ba nén nhang: nét 1 px KHÔNG viền (mảnh như thật), đầu đỏ nhấp
    for x, nghieng in ((13, -1), (16, 0), (19, 1)):
        for k, y in enumerate(range(7, 2, -1)):
            chung.dat(a, x + (nghieng if k >= 3 else 0), y, M("dong_toi"))
        dau = M("dong_bong") if (khung + x) % 2 == 0 else M("do_son")
        chung.dat(a, x + nghieng, 2, dau)
    return a


def _den_da(khung: int) -> np.ndarray:
    W, H = 16, 24
    a = chung.moi(W, H)
    # cột đá vuông (mặt trước + mặt bên phải tối), bệ rộng
    a[10:22, 4:12] = M("xam_toi")
    a[10:22, 4] = M("xam_sang")
    a[10:22, 11] = M("da_tang")
    a[21:23, 3:13] = M("da_tang")
    a[21, 3:13] = M("xam_toi")
    a[9, 3:13] = M("xam_sang")        # mũ cột phẳng (không mái)
    a[10, 3:13] = M("da_tang")
    # vòng tròn khắc giữa cột
    a[13:18, 6:11][hoa_van.vong_tiep_tuyen(2, 1, khoang=0)] = M("da_tang")
    # bát dầu đồng trên mũ cột
    bat = chung.elip(W, H, 8.0, 7.6, 4.2, 2.2) & (np.mgrid[0:H, 0:W][0] >= 7)
    o = chung.moi(W, H)
    chung.to_khoi(o, bat, M("dong_toi"), M("dong_xin"), M("dong_bong"), sigma=0.8, nguong=0.3)
    chung.chong(a, o)
    a[7, 5:11] = M("dong_bong")
    # ngọn lửa: lay trái/phải giữa 2 khung
    lech = 0 if khung == 0 else 1
    lua = chung.da_giac_mask(W, H, [(6.0, 7.0), (7.6 + lech, 2.0), (10.0, 7.0)])
    a[lua] = M("vang_hoa_hoe")
    a[chung.da_giac_mask(W, H, [(7.0, 7.0), (7.8 + lech * 0.6, 4.0), (9.0, 7.0)])] = M("dong_bong")
    return chung.vien(a)


def tao_mieu() -> np.ndarray:
    return chung.luoi([_ban_tho(0), _ban_tho(1)], 2)


def tao_den_da() -> np.ndarray:
    return chung.luoi([_den_da(0), _den_da(1)], 2)


def sinh() -> list[tuple]:
    m = tao_mieu()
    for k in range(2):
        n = chung.dem_mau(m[:, k * 32:(k + 1) * 32])
        assert n <= 8, f"vat_the/mieu.png khung {k} dùng {n} màu (> 8, 06 §1)"
    chung.luu(m, "vat_the/mieu.png")
    chung.dang_ky("vat_the/mieu.png", khung=[32, 32], cot=2, hang=1,
                  hoat_canh={"nhang": [0, 1]}, fps_goi_y=2,
                  dat="góc trên-trái khung = góc trên-trái khối 2 × 2 ô 'M' (phủ đúng khối)",
                  neo_khoi=[[13, 2], [16, 2], [19, 2]],
                  mau_khoi=["xam_sang", "giay_diep"],
                  ghi_chu="khói hương: hạt bốc chậm từ neo_khoi (alpha 0,4 → 0, lên 24 px, lắc ngang ±3 px); không bao giờ vỡ")
    d = tao_den_da()
    for k in range(2):
        n = chung.dem_mau(d[:, k * 16:(k + 1) * 16])
        assert n <= 8, f"vat_the/den_da.png khung {k} dùng {n} màu (> 8, 06 §1)"
    chung.luu(d, "vat_the/den_da.png")
    chung.dang_ky("vat_the/den_da.png", khung=[16, 24], cot=2, hang=1,
                  hoat_canh={"lua": [0, 1]}, fps_goi_y=4,
                  dat="đáy khung trùng đáy ô '#' đứng riêng trong phòng Miếu; nhô 8 px lên ô trên (vẽ sau hàng trên)",
                  neo_lua=[8, 5],
                  ghi_chu="ô '#' vẫn là tường (chặn đi, chặn đạn) — chỉ thay hình")
    return [("mieu.png (bàn thờ, 2 khung nhang)", m, 6), ("den_da.png (2 khung lửa)", d, 6)] + _xem_mieu(m, d)


def _xem_mieu(m: np.ndarray, d: np.ndarray) -> list[tuple]:
    """Dựng phòng Miếu theo sơ đồ chung_mieu (assets/data/phong của luồng G, chỉ đọc) đúng luật trong khung_hinh.json."""
    import json
    import os
    import tiles
    p = os.path.join(chung.DIR_GAME, "assets", "data", "phong", "chung_mieu.json")
    if not os.path.exists(p):
        return []
    luoi = json.load(open(p, encoding="utf-8"))["luoi"]
    to, _ = tiles.tao_c1_tiles()
    img = tiles.ve_phong(luoi, to, mieu=True)
    T = tiles.T
    # vật thể: bàn thờ phủ khối M, đèn trên '#' đứng riêng
    ms = [(x, y) for y, r in enumerate(luoi) for x, ch in enumerate(r) if ch == "M"]
    if ms:
        x0, y0 = min(x for x, _ in ms), min(y for _, y in ms)
        chung.chong(img, m[:, 0:32], x0 * T, y0 * T)
    for y, r in enumerate(luoi):
        for x, ch in enumerate(r):
            if ch != "#" or y in (0, len(luoi) - 1) or x in (0, len(r) - 1):
                continue
            ke = [(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if all(luoi[yy][xx] != "#" for xx, yy in ke):
                chung.chong(img, d[:, 0:16], x * T, (y + 1) * T - 24)
    vung = img[0:14 * T]
    return [("phòng Miếu dựng thử (chung_mieu, nửa trên) ×1", vung, 1), ("×2", vung, 2)]


if __name__ == "__main__":
    muc = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("vat_the", muc))
