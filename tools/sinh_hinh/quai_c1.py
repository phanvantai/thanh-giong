#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Quái chương 1 cho M1 (06 §3.3, 03 §2.1) — ngoài Tôm Binh (quai.py):

    quai/c1_cua_da.png       20 × 16 × 3   đi 0, đi 1, giơ càng (mất giáp, bắn 2 viên ra hai bên)
    quai/c1_sua_lua.png      16 × 16 × 3   trôi 0, trôi 1, sáng lên (0,6 s trước khi nổ 8 viên)
    quai/c1_ca_kiem.png      24 × 12 × 3   bơi 0, bơi 1, húc
    quai/c1_oc_muon_hon.png  16 × 16 × 3   bò 0, bò 1, ra đòn (vươn càng)
    quai/c1_oc_con.png       10 × 10 × 2   bò 0, bò 1 (Ốc Con — ốc mượn hồn mất vỏ)

Mọi quái vẽ nhìn sang PHẢI (lật ngang khi đi trái), viền 1 px den_than, ánh sáng trên-trái, ≤ 8 màu.
Hình bóng khác hẳn nhau để đọc được ở cỡ thật (06 §4.3): Tôm Binh cong chữ C giơ càng · Cua Đá bẹt, rộng,
hai càng to hai bên · Sứa Lửa cái chuông + tua rủ dọc · Cá Kiếm dài ngang có kiếm nhọn · Ốc Mượn Hồn vỏ xoắn tròn
có càng thò ra trước · Ốc Con chấm nhỏ tím.
Mỗi quái một mảng màu chủ khác nhau: tôm đỏ san hô, cua xám đá + càng đỏ, sứa cam lửa, cá xanh biển, ốc đồng nâu + tím.
"""
from __future__ import annotations

import math

import numpy as np

import chung
from bang_mau import M

O = M("den_than")


def _vien(a: np.ndarray) -> np.ndarray:
    return chung.vien(a)


# =============================================================================================
# Cua Đá — 20 × 16
# =============================================================================================
def _cang_cua(a: np.ndarray, cx: float, cy: float, rx: float, ry: float, goc: float,
              mo: bool, trai: bool) -> None:
    """Một càng cua: khối elip đỏ san hô 3 bậc, đầu càng chẻ (kìm). `mo` = kìm há rộng."""
    H, W = a.shape[:2]
    m = chung.elip(W, H, cx, cy, rx, ry, goc)
    lop = chung.moi(W, H)
    chung.to_khoi(lop, m, M("do_son"), M("san_ho"), M("tom_sang"), sigma=0.8, nguong=0.25)
    # khe kìm: đường từ mũi càng vào trong theo trục dài
    c, s = math.cos(goc), math.sin(goc)
    dau = (cx + c * rx * 0.95, cy + s * rx * 0.95)
    sau = 0.9 if mo else 0.55
    trong = (cx + c * rx * (0.95 - sau), cy + s * rx * (0.95 - sau))
    chung.duong(lop, int(dau[0]), int(dau[1]), int(trong[0]), int(trong[1]), (0, 0, 0, 0))
    if mo:
        # há rộng: khoét thêm hình nêm
        nx, ny = -s, c
        nem = [dau, (dau[0] + nx * 1.6, dau[1] + ny * 1.6), trong, (dau[0] - nx * 1.6, dau[1] - ny * 1.6)]
        k = chung.da_giac_mask(W, H, nem)
        lop[k] = (0, 0, 0, 0)
    chung.chong(a, lop)


def _khung_cua(tu_the: str) -> np.ndarray:
    W, H = 20, 16
    a = chung.moi(W, H)
    gio = tu_the == "gio"
    # Chân: 3 mỗi bên, nét 1 px chĩa xuống-ra (đổi nhịp giữa 2 khung đi)
    nhip = 1 if tu_the == "di1" else 0
    chan = M("do_son")
    for i, x in enumerate((5, 7, 9)):
        lech = (i + nhip) % 2
        chung.duong(a, x, 11, x - 2, 13 + lech, chan)
    for i, x in enumerate((14, 12, 10)):
        lech = (i + nhip + 1) % 2
        chung.duong(a, x, 11, x + 2, 13 + lech, chan)
    # Mai đá: elip rộng, bẹt, 3 bậc xám đá
    dy = -1 if gio else 0
    mai = chung.elip(W, H, 10.0, 8.6 + dy, 6.6, 3.9)
    lop = chung.moi(W, H)
    chung.to_khoi(lop, mai, M("da_tang"), M("xam_toi"), M("xam_sang"), sigma=1.1, nguong=0.28)
    # vân đá: 2 vết nứt tối + hà bám (chấm bọt)
    for x, y in ((7, 8 + dy), (8, 9 + dy), (13, 7 + dy), (13, 8 + dy)):
        if mai[y, x]:
            lop[y, x] = M("da_tang")
    for x, y in ((6, 7 + dy), (14, 9 + dy)):
        if mai[y, x]:
            lop[y, x] = M("xam_sang")
    # mép trước mai (vành dưới) tối 1 px → mai dày, nặng
    for x in range(5, 16):
        yb = max([y for y in range(H) if mai[y, x]], default=None)
        if yb is not None:
            lop[yb, x] = M("da_tang")
    if gio:
        # mất giáp: mai hếch lên, lộ dải thịt san hô dưới vành
        for x in range(6, 15):
            yb = max([y for y in range(H) if mai[y, x]], default=None)
            if yb is not None and yb + 1 < H:
                lop[yb + 1, x] = M("san_ho")
    chung.chong(a, lop)
    # Mắt trên cuống
    for ex in (8, 12):
        chung.dat(a, ex, 4 + dy, M("da_tang"))
        chung.dat(a, ex, 3 + dy, M("bot"))      # mắt sáng trên cuống (viền tối bao quanh → chấm mắt rõ)
    # Càng: đi = ôm hai bên, chĩa ra trước; giơ = dựng cao trên mai, kìm há
    if gio:
        chung.duong(a, 4, 8, 3, 5, M("do_son"))
        chung.duong(a, 15, 8, 16, 5, M("do_son"))
        _cang_cua(a, 3.0, 3.6, 2.9, 2.0, -math.pi / 2 - 0.25, True, True)
        _cang_cua(a, 17.0, 3.6, 2.9, 2.0, -math.pi / 2 + 0.25, True, False)
    else:
        ny = 0.5 * nhip
        chung.duong(a, 4, 9, 3, 10, M("do_son"))
        chung.duong(a, 15, 9, 16, 10, M("do_son"))
        _cang_cua(a, 2.9, 9.6 + ny, 2.6, 2.0, -0.55, False, True)
        _cang_cua(a, 17.1, 9.6 + ny, 2.6, 2.0, math.pi + 0.55, False, False)
    return _vien(a)


def tao_cua_da() -> tuple[np.ndarray, dict]:
    to = chung.luoi([_khung_cua("di0"), _khung_cua("di1"), _khung_cua("gio")], 3)
    return to, {
        "khung": [20, 16], "cot": 3, "hang": 1, "huong_ve": "phai",
        "tam": [10, 9],
        "hoat_canh": {"di": [0, 1], "ra_don": [2]}, "fps_goi_y": {"di": 4},
        "neo_ban_ds": [[2, 2], [17, 2]],
        "mau_hat": ["xam_toi", "san_ho"],
        "ghi_chu": "khung 2 = giơ càng 1 s: mai hếch lên lộ thịt san hô (mất giáp), hai kìm há trên đỉnh; "
                   "neo_ban_ds = 2 mũi kìm (trái, phải) ở khung 2 — 2 viên bắn ra hai bên",
    }


# =============================================================================================
# Sứa Lửa — 16 × 16
# =============================================================================================
def _khung_sua(tu_the: str) -> np.ndarray:
    W = H = 16
    a = chung.moi(W, H)
    sang_len = tu_the == "sang"
    nhip = 1 if tu_the == "troi1" else 0
    # Tua: 5 sợi uốn sin rủ xuống; khi sáng lên thì xoè rộng
    tua_mau = [M("do_son"), M("san_ho")]
    for i, x0 in enumerate((4, 6, 8, 10, 12)):
        xoe = (x0 - 8) * (0.35 if sang_len else 0.1)
        for y in range(8, 15):
            t = y - 8
            if sang_len and t > 4:
                break
            x = x0 + xoe * t / 3 + 0.7 * math.sin(t * 1.3 + i * 1.7 + nhip * math.pi)
            if t >= 6 and i % 2 == 1:
                continue        # tua ngắn xen tua dài → mép tua lởm chởm
            chung.dat(a, int(round(x)), y, tua_mau[(t + i) % 2 if t < 5 else 0])
    # Chuông: nửa elip, mép dưới diềm sóng
    cy = 6.5 if not sang_len else 6.2
    rx, ry = (5.6, 4.6) if not sang_len else (6.3, 5.0)
    chuong = chung.elip(W, H, 8.0, cy, rx, ry)
    yy = np.mgrid[0:H, 0:W][0]
    chuong &= yy <= 8
    lop = chung.moi(W, H)
    if sang_len:
        chung.to_khoi(lop, chuong, M("vang_hoa_hoe"), M("dong_bong"), M("trang_nga"), sigma=1.0, nguong=0.2)
    else:
        chung.to_khoi(lop, chuong, M("do_son"), M("lua_cao"), M("vang_hoa_hoe"), sigma=1.0, nguong=0.25,
                      bong=M("dong_bong"), nguong_bong=0.85)
    # lõi lửa trong chuông (2–3 px sáng) + diềm
    loi = [(7, 5), (8, 5), (8, 6)] if not sang_len else [(7, 5), (8, 5), (7, 6), (8, 6), (9, 6)]
    for x, y in loi:
        lop[y, x] = M("dong_bong") if not sang_len else M("trang_nga")
    for x in range(2, 15):
        if chuong[8, x] and x % 2 == (nhip if not sang_len else 0):
            lop[8, x] = M("do_son") if not sang_len else M("lua_cao")
    chung.chong(a, lop)
    return _vien(a)


def tao_sua_lua() -> tuple[np.ndarray, dict]:
    to = chung.luoi([_khung_sua("troi0"), _khung_sua("troi1"), _khung_sua("sang")], 3)
    return to, {
        "khung": [16, 16], "cot": 3, "hang": 1, "huong_ve": "phai",
        "tam": [8, 8],
        "hoat_canh": {"di": [0, 1], "ra_don": [2]}, "fps_goi_y": {"di": 3},
        "bay": True,
        "neo_ban": [8, 6],
        "mau_hat": ["lua_cao", "vang_hoa_hoe"],
        "ghi_chu": "bay (vẽ cao hơn bóng 4 px nếu muốn); khung 2 = sáng lên 0,6 s trước khi nổ 8 viên tỏa từ neo_ban (giữa chuông)",
    }


# =============================================================================================
# Cá Kiếm — 24 × 12
# =============================================================================================
def _khung_ca(tu_the: str) -> np.ndarray:
    W, H = 24, 12
    a = chung.moi(W, H)
    huc = tu_the == "huc"
    nhip = 1 if tu_the == "boi1" else 0
    lop = chung.moi(W, H)
    # Thân thoi: elip dài ngang
    than = chung.elip(W, H, 10.5 if not huc else 11.0, 6.5, 7.2 if not huc else 7.6, 2.9 if not huc else 2.6)
    # Đuôi chẻ (chữ V) — vẫy lên/xuống theo nhịp
    dv = (-1 if nhip else 1) if not huc else 0
    x_duoi = 4.0 if not huc else 4.6
    duoi = chung.da_giac_mask(W, H, [(x_duoi, 6.0), (0.4, 2.0 + dv), (2.2, 6.2), (0.4, 10.4 + dv)])
    # Vây lưng cao (tam giác), cụp lại khi húc
    if huc:
        vay = chung.da_giac_mask(W, H, [(12.5, 4.2), (6.0, 2.4), (8.0, 4.6)])
    else:
        vay = chung.da_giac_mask(W, H, [(13.0, 4.2), (9.0, 0.3), (8.6, 4.6)])
    khoi = than | duoi | vay
    s = chung.to_khoi(lop, khoi, M("bien_sau"), M("bien"), M("ngoc"), sigma=1.0, nguong=0.3)
    # Bụng sáng: nửa dưới thân màu bọt (cá biển: lưng sẫm, bụng bạc)
    yy, xx = np.mgrid[0:H, 0:W]
    bung = than & (yy >= 7 + (0 if not huc else 0)) & (xx >= 6)
    lop[bung] = M("bot")
    lop[than & (yy == 7) & (xx >= 6) & (xx <= 16)] = M("ngoc")
    # vạch sọc lưng (cá kiếm có sọc dọc mờ)
    for x in (9, 12):
        for y in range(4, 7):
            if than[y, x] and not bung[y, x]:
                lop[y, x] = M("bien_sau")
    # Mắt + mang
    ex = 16 if not huc else 17
    lop[5, ex] = O
    lop[5, ex - 1] = M("trang_nga")
    for y in (5, 6, 7):
        if than[y, ex - 3]:
            lop[y, ex - 3] = M("bien_sau")
    # Vây ngực nhỏ
    if not huc:
        for x, y in ((11, 9), (10, 10), (12, 9)):
            lop[y, x] = M("bien")
    chung.chong(a, lop)
    # Kiếm (mỏ nhọn): dài, bạc, 2 px gốc → 1 px mũi
    x0 = int(round((10.5 if not huc else 11.0) + (7.2 if not huc else 7.6))) - 1
    for x in range(x0, W - 1):
        chung.dat(a, x, 6, M("xam_sang") if x < W - 3 else M("trang_nga"))
    chung.dat(a, x0, 5, M("xam_sang"))
    chung.dat(a, x0 + 1, 5, M("xam_sang"))
    a = _vien(a)
    if huc:
        # vệt tốc độ sau đuôi (bọt) — không viền, rời thân
        for x, y in ((0, 4), (1, 4), (0, 8), (1, 8), (2, 8)):
            if a[y, x, 3] == 0:
                chung.dat(a, x, y, M("bot"))
    return a


def tao_ca_kiem() -> tuple[np.ndarray, dict]:
    to = chung.luoi([_khung_ca("boi0"), _khung_ca("boi1"), _khung_ca("huc")], 3)
    return to, {
        "khung": [24, 12], "cot": 3, "hang": 1, "huong_ve": "phai",
        "tam": [12, 6],
        "hoat_canh": {"di": [0, 1], "ra_don": [2]}, "fps_goi_y": {"di": 5},
        "mau_hat": ["bien", "bot"],
        "ghi_chu": "khung 2 = húc: thân duỗi, vây cụp, vệt bọt sau đuôi — dùng suốt lúc báo trước (vạch đỏ 0,6 s) và lúc lao; "
                   "xoay sprite theo hướng húc là tuỳ view (vẽ nhìn phải, kiếm ở mép phải)",
    }


# =============================================================================================
# Ốc Mượn Hồn — 16 × 16
# =============================================================================================
def _vo_oc(W: int, H: int, cx: float, cy: float, r: float, xoay: float = 0.0) -> np.ndarray:
    """Vỏ ốc tháp (ốc mượn hồn ở trong vỏ ốc tháp): vòng thân tròn ở dưới + chóp nhọn cao chĩa lên-sau.
    Hình bóng nhọn đỉnh — khác hẳn thân tròn cong của Tôm Binh. Trả lớp đã tô (chưa viền)."""
    lop = chung.moi(W, H)
    than = chung.elip(W, H, cx, cy, r, r * 0.86)
    # chóp: tam giác từ vai vỏ lên đỉnh nhọn phía trên-sau, hơi nghiêng theo `xoay`
    dinh = (cx - r * 0.55 + xoay * 2.0, cy - r * 1.75)
    chop = chung.da_giac_mask(W, H, [(cx - r * 0.95, cy - r * 0.15), dinh, (cx + r * 0.55, cy - r * 0.55)])
    khoi = than | chop
    chung.to_khoi(lop, khoi, M("dong_toi"), M("dong_xin"), M("dong_sang"), sigma=1.0, nguong=0.3,
                  bong=M("dong_bong"), nguong_bong=0.88)
    # đường xoắn (đường khớp các vòng): 3 cung tối song song cắt ngang chóp và thân
    yy, xx = np.mgrid[0:H, 0:W]
    ux, uy = dinh[0] - cx, dinh[1] - cy
    L = math.hypot(ux, uy)
    t = ((xx + 0.5 - cx) * ux + (yy + 0.5 - cy) * uy) / (L * L)      # 0 ở tâm thân → 1 ở đỉnh
    ngang = ((xx + 0.5 - cx) * -uy + (yy + 0.5 - cy) * ux) / L
    cong = t + 0.035 * ngang ** 2 / r                                  # cung cong võng xuống
    for k in (0.12, 0.42, 0.66):
        lop[khoi & (np.abs(cong - k) < 0.055)] = M("dong_toi")
    # miệng vỏ (phía trước-dưới, nơi thân ốc thò ra): mảng tối
    mieng = chung.elip(W, H, cx + r * 0.7, cy + r * 0.25, r * 0.38, r * 0.5)
    lop[khoi & mieng] = M("dong_toi")
    return lop


def _khung_oc(tu_the: str) -> np.ndarray:
    W = H = 16
    a = chung.moi(W, H)
    don = tu_the == "don"
    nhip = 1 if tu_the == "bo1" else 0
    # Thân con ốc mượn hồn (tím) thò ra trước-dưới vỏ: đầu, 2 mắt cuống, càng to, chân bò
    than = chung.moi(W, H)
    dx = 1 if don else 0
    m_dau = chung.elip(W, H, 11.4 + dx, 10.2, 2.6, 2.3)
    chung.to_khoi(than, m_dau, M("tim_than"), M("tim"), M("suong"), sigma=0.8, nguong=0.3)
    for i, x in enumerate((7, 9, 11)):
        lech = (i + nhip) % 2
        chung.duong(than, x + dx, 12, x + 1 + dx, 13 + lech, M("tim_than"))
    lop_c = chung.moi(W, H)
    if don:
        # vươn càng ra trước, kìm há
        cang = chung.elip(W, H, 14.0, 8.4, 1.9, 1.6, -0.5)
        chung.to_khoi(lop_c, cang, M("tim_than"), M("tim"), M("suong"), sigma=0.7, nguong=0.2)
        chung.dat(lop_c, 15, 8, (0, 0, 0, 0))
        chung.dat(lop_c, 14, 8, M("tim_than"))
        chung.duong(than, 12, 10, 13, 9, M("tim"))
    else:
        cang = chung.elip(W, H, 13.9, 11.4 + 0.5 * nhip, 1.8, 1.6)
        chung.to_khoi(lop_c, cang, M("tim_than"), M("tim"), M("suong"), sigma=0.7, nguong=0.2)
    chung.chong(than, lop_c)
    for ex in (11 + dx, 13 + dx):
        chung.dat(than, ex, 7, M("tim_than"))
        chung.dat(than, ex, 6, M("dong_bong"))     # mắt sáng (dùng lại màu vỏ để giữ ≤ 8 màu)
    chung.chong(a, than)
    # Vỏ xoắn (đè lên phía sau thân), hơi chúi về trước khi ra đòn
    vo = _vo_oc(W, H, 5.6 + 0.5 * dx, 10.2, 4.6, xoay=0.6 * dx)
    chung.chong(a, vo)
    return _vien(a)


def tao_oc_muon_hon() -> tuple[np.ndarray, dict]:
    to = chung.luoi([_khung_oc("bo0"), _khung_oc("bo1"), _khung_oc("don")], 3)
    return to, {
        "khung": [16, 16], "cot": 3, "hang": 1, "huong_ve": "phai",
        "tam": [8, 9],
        "hoat_canh": {"di": [0, 1], "ra_don": [2]}, "fps_goi_y": {"di": 3},
        "mau_hat": ["dong_xin", "tim"],
        "chet_tach": {"quai_con": "oc_con", "so": 2},
        "ghi_chu": "khung 2 = vươn càng (dùng khi chạm người chơi / lúc vỡ vỏ); chết: vỡ vỏ (hạt đồng) + 2 Ốc Con",
    }


# =============================================================================================
# Ốc Con — 10 × 10
# =============================================================================================
def _khung_oc_con(nhip: int) -> np.ndarray:
    W = H = 10
    a = chung.moi(W, H)
    lop = chung.moi(W, H)
    # đuôi bụng mềm cuộn (san hô) phía sau-trên, thân tím tròn, 1 càng to phía trước, 2 mắt cuống
    bung = chung.elip(W, H, 2.6, 4.6, 1.8, 1.9)
    chung.to_khoi(lop, bung, M("do_son"), M("san_ho"), M("tom_sang"), sigma=0.6, nguong=0.3)
    lop2 = chung.moi(W, H)
    than = chung.elip(W, H, 5.0, 6.0, 2.6, 2.0)
    chung.to_khoi(lop2, than, M("tim_than"), M("tim"), M("suong"), sigma=0.6, nguong=0.3)
    chung.chong(lop, lop2)
    cang = chung.elip(W, H, 7.9, 5.6 + 0.5 * nhip, 1.3, 1.2)
    lop3 = chung.moi(W, H)
    chung.to_khoi(lop3, cang, M("tim"), M("suong"), M("suong"), sigma=0.5)
    chung.chong(lop, lop3)
    for ex in (5, 7):
        chung.dat(lop, ex, 3, M("tim_than"))
        chung.dat(lop, ex, 2, M("bot"))
    chung.chong(a, lop)
    a = _vien(a)
    for i, x in enumerate((3, 5, 7)):
        y = 9 if (i + nhip) % 2 == 0 else 8
        if a[y, x, 3] == 0:
            chung.dat(a, x, y, M("tim_than"))
    return a


def tao_oc_con() -> tuple[np.ndarray, dict]:
    to = chung.luoi([_khung_oc_con(0), _khung_oc_con(1)], 2)
    return to, {
        "khung": [10, 10], "cot": 2, "hang": 1, "huong_ve": "phai",
        "tam": [5, 6],
        "hoat_canh": {"di": [0, 1]}, "fps_goi_y": {"di": 8},
        "mau_hat": ["tim", "san_ho"],
        "ghi_chu": "quái phụ: lao thẳng (kiểu lao) — không khung ra đòn; khung đi nhanh 8 fps",
    }


TAT_CA = [
    ("quai/c1_cua_da.png", tao_cua_da),
    ("quai/c1_sua_lua.png", tao_sua_lua),
    ("quai/c1_ca_kiem.png", tao_ca_kiem),
    ("quai/c1_oc_muon_hon.png", tao_oc_muon_hon),
    ("quai/c1_oc_con.png", tao_oc_con),
]
