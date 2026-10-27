#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Tile chương 1 — Biển Đông (06 §3.5). Ô 16 × 16, mọi ô ĐẶC (vẽ sẵn nền), view chỉ cần
vẽ một ô cho mỗi ô lưới (+ lớp góc trong cho tường).

tiles/c1_tiles.png: 8 cột × 5 hàng ô 16 × 16. Chỉ số ô (đánh theo hàng):
   0– 3  sàn cát 4 biến thể: chỉ số = CHON_SAN[chung.bam_o(x, y) % 8] (bảng 8 phần tử để
         biến thể hiếm ít xuất hiện; chuỗi công thức ghi ở khung_hinh.json → chon_san)
   4– 7  nước '~' 4 khung động (lặp, 6 khung/giây)
   8–23  tường '#': 8 + mặt nạ; mặt nạ = 1·Bắc + 2·Đông + 4·Nam + 8·Tây, bit bật khi ô
         láng giềng CŨNG là tường (ô ngoài lưới coi là tường; cửa 'D' coi là tường)
  24–27  góc trong (lớp phủ, nền trong suốt): ĐB, ĐN, TN, TB — vẽ đè lên ô tường khi hai láng
         giềng vuông góc là tường mà ô chéo giữa chúng không phải tường
  28–29  gai '^' (nhím biển) 2 khung: thu gai / xoè gai
  30–33  viền trang trí ngoài phòng (chương 1 = sóng nước, 05 §1): 30 dải ngang, 31 dải dọc,
         32 góc, 33 nền lấp — lặp chu kỳ 16 px
  34–37  mép nước (lớp phủ, nền trong suốt): Bắc, Đông, Nam, Tây — vẽ đè lên ô nước ở phía
         có láng giềng không phải nước
  38–41  sàn Miếu (M1): sân gạch thẻ lát so le, 4 biến thể (chọn như sàn cát:
         CHON_SAN_MIEU[bam_o(x, y) % 8]). Dùng cho MỌI ô sàn của phòng loai = "mieu" (cả ô P)
Chương 1: cát sáng, đá ghềnh xám, nước biển xanh, nhím biển tím than.
"""
from __future__ import annotations

import math

import numpy as np

import chung
import hoa_van
from bang_mau import M

T = 16
COT = 8

# --- sàn -------------------------------------------------------------------


def _nhieu_lap(seed: int, mat_do: float) -> np.ndarray:
    """Mặt nạ chấm ngẫu nhiên tất định (lặp được vì nằm gọn trong ô)."""
    return chung.rng(seed).random((T, T)) < mat_do


def _san(bien_the: int) -> np.ndarray:
    a = chung.moi(T, T, M("cat"))
    # hạt cát: chấm tối/sáng thưa (dither cho nền được phép, 06 §1)
    toi = _nhieu_lap(100 + bien_the, 0.06)
    sang = _nhieu_lap(200 + bien_the, 0.04) & ~toi
    a[toi] = M("cat_toi")
    a[sang] = M("cat_sang")
    if bien_the == 1:
        # gợn cát do sóng: vạch chéo đứt, lặp chu kỳ 16 theo x và 8 theo y
        for y in range(T):
            for x in range(T):
                v = (x + 2 * y) % 16
                if v == 0 and (x // 3) % 3 != 2:
                    a[y, x] = M("cat_toi")
                elif v == 15 and (x // 3) % 3 != 2:
                    a[y, x] = M("cat_sang")
    elif bien_the == 2:
        # vỏ ốc nhỏ + mảnh san hô
        chung.ve_ascii(a, 4, 5, [".bb.", "bbbS", ".SS."], {"b": M("bot"), "S": M("cat_toi")})
        chung.ve_ascii(a, 11, 11, ["b.", "bS"], {"b": M("bot"), "S": M("cat_toi")})
    elif bien_the == 3:
        # sỏi
        for (x, y) in ((3, 10), (10, 4), (12, 12)):
            chung.ve_ascii(a, x, y, ["gg.", "ggS", ".SS"], {"g": M("xam_sang"), "S": M("cat_toi")})
    return a


def _san_mieu(bien_the: int) -> np.ndarray:
    """Sân gạch (sân đình, sân miếu): gạch thẻ 16 × 8 lát so le (hàng dưới lệch 8 px), mạch vữa nâu,
    mép sáng trên mỗi viên, hạt thưa. Biến thể: 0 trơn · 1 rêu ở mạch · 2 viên nứt · 3 sứt góc.
    Lặp liền ô theo cả hai chiều (mạch dọc ở x = 0 / x = 8)."""
    a = chung.moi(T, T, M("da_toi"))
    hat = _nhieu_lap(310 + bien_the, 0.05)
    a[hat] = M("da_nguoi")
    for y0, x_mach in ((0, (0,)), (8, (8,))):
        a[y0 + 7, :] = M("go")                 # mạch ngang
        a[y0, :] = M("da_nguoi")               # mép sáng trên viên
        for x in x_mach:
            a[y0:y0 + 8, x] = M("go")          # mạch dọc
            a[y0:y0 + 7, (x + 1) % T] = np.where(True, a[y0:y0 + 7, (x + 1) % T], 0)
    if bien_the == 1:
        for x, y in ((3, 7), (4, 7), (8, 11), (12, 15), (13, 15)):
            a[y, x] = M("gi_dong")
    elif bien_the == 2:
        for x, y in ((10, 1), (11, 2), (11, 3), (12, 4), (13, 5)):
            a[y, x] = M("go")
    elif bien_the == 3:
        for x, y in ((9, 8), (10, 8), (9, 9)):
            a[y, x] = M("go")
    return a


CHON_SAN_MIEU = [0, 0, 0, 1, 0, 0, 2, 3]


# --- nước ------------------------------------------------------------------

def _nuoc(khung: int) -> np.ndarray:
    """Mặt biển: các gợn sóng hình vảy (kiểu hoa văn sóng), trôi sang phải 4 px mỗi khung."""
    a = chung.moi(T, T, M("bien"))
    # sóng chìm (tối) dạng dither nhẹ
    for y in range(T):
        for x in range(T):
            if (x + y * 3) % 8 == 0 and y % 4 == 2:
                a[y, x] = M("bien_sau")
    # hai hàng vảy sóng, lệch nhau nửa ô
    vay = ["..TTTT..", ".T....T.", "T......."]
    lop = chung.moi(T * 2, T)
    for hang, (y0, dx0) in enumerate(((2, 0), (10, 8))):
        for k in range(4):
            chung.ve_ascii(lop, dx0 + k * 8, y0, vay, {"T": M("ngoc")})
            # đỉnh sóng sáng
            chung.dat(lop, dx0 + k * 8 + 3, y0, M("bot"))
    dich = (khung * 4) % T
    for y in range(T):
        for x in range(T):
            c = lop[y, (x - dich) % T]
            if c[3]:
                a[y, x] = c
    return a


def _bo_nuoc(huong: str) -> np.ndarray:
    """Lớp phủ mép nước (nền trong suốt): B, D, N, T — vẽ đè lên ô nước khi ô láng giềng
    phía đó không phải nước. Mép Bắc: bờ cát đổ bóng tối xuống nước + bọt; các mép khác: bọt."""
    a = chung.moi(T, T)
    for i in range(T):
        dai = 2 if (i // 3) % 2 == 0 else 1     # bọt lượn: chỗ dày chỗ mỏng
        if huong == "B":
            chung.dat(a, i, 0, M("bien_sau"))
            if dai == 2:
                chung.dat(a, i, 1, M("bot"))
        elif huong == "N":
            chung.dat(a, i, T - 1, M("bot"))
            if dai == 2:
                chung.dat(a, i, T - 2, M("ngoc"))
        elif huong == "T":
            chung.dat(a, 0, i, M("bot"))
            if dai == 2:
                chung.dat(a, 1, i, M("ngoc"))
        else:
            chung.dat(a, T - 1, i, M("bot"))
            if dai == 2:
                chung.dat(a, T - 2, i, M("ngoc"))
    return a


# --- tường đá ---------------------------------------------------------------

def _da_mat_tren() -> np.ndarray:
    """Mặt trên đá ghềnh: các hòn đá (Voronoi có quấn biên → lặp liền ô)."""
    g = chung.rng(7)
    tam = g.random((6, 2)) * T
    a = chung.moi(T, T, M("xam_toi"))
    d1 = np.full((T, T), 1e9)
    d2 = np.full((T, T), 1e9)
    gan = np.zeros((T, T), dtype=int)
    yy, xx = np.mgrid[0:T, 0:T]
    for i, (cx, cy) in enumerate(tam):
        for ox in (-T, 0, T):
            for oy in (-T, 0, T):
                d = np.hypot(xx + 0.5 - cx - ox, yy + 0.5 - cy - oy)
                nho = d < d1
                d2 = np.where(nho, d1, np.minimum(d2, d))
                gan = np.where(nho, i, gan)
                d1 = np.where(nho, d, d1)
    ke = (d2 - d1) < 1.0
    a[ke] = M("da_tang")
    # sáng mép trên-trái mỗi hòn: pixel mà ô dưới-phải cùng hòn, ô trên-trái là khe
    for y in range(T):
        for x in range(T):
            if ke[y, x]:
                continue
            tl = ke[(y - 1) % T, x] or ke[y, (x - 1) % T]
            if tl:
                a[y, x] = M("xam_sang")
    return a


MAT_DA = None


def _tuong(mask: int) -> np.ndarray:
    global MAT_DA
    if MAT_DA is None:
        MAT_DA = _da_mat_tren()
    a = MAT_DA.copy()
    bac, dong, nam, tay = bool(mask & 1), bool(mask & 2), bool(mask & 4), bool(mask & 8)
    o = M("den_than")
    cao_mat = 6  # mặt đứng khi phía nam trống
    if not nam:
        y0 = T - cao_mat
        for y in range(y0, T):
            for x in range(T):
                c = M("da_tang")
                if y == y0:
                    c = M("xam_toi")                     # gờ sáng mép trên mặt đứng
                elif (x * 5 + y) % 7 == 0 or (x % 6 == 2 and y > y0 + 1):
                    c = o                                 # vết nứt dọc
                elif y == T - 1:
                    c = o
                a[y, x] = c
        # hàng ngay trên mặt đứng: viền tối phân tách
        a[y0 - 1, :] = o
    if not bac:
        a[0, :] = o
        a[1, :] = np.where(a[1, :, 0:1] == o[0], a[1, :], M("xam_sang"))
    if not tay:
        a[:, 0] = o
        for y in range(1, T):
            if tuple(a[y, 1]) not in (o,):
                if nam or y < T - cao_mat - 1:
                    a[y, 1] = M("xam_sang")
    if not dong:
        a[:, T - 1] = o
        for y in range(1, T):
            if tuple(a[y, T - 2]) != o and (nam or y < T - cao_mat - 1):
                a[y, T - 2] = M("da_tang")
    # góc ngoài bo tròn
    if not bac and not tay:
        a[1, 1] = o
    if not bac and not dong:
        a[1, T - 2] = o
    if not nam and not tay:
        a[T - 2, 1] = o
    if not nam and not dong:
        a[T - 2, T - 2] = o
    return a


def _goc_trong(goc: str) -> np.ndarray:
    """Lớp phủ góc trong: ĐB, ĐN, TN, TB."""
    a = chung.moi(T, T)
    o = M("den_than")
    x = T - 1 if goc in ("DB", "DN") else 0
    y = 0 if goc in ("DB", "TB") else T - 1
    a[y, x] = o
    dx = -1 if x else 1
    dy = 1 if y == 0 else -1
    a[y, x + dx] = o if goc in ("DB", "TB") else M("da_tang")
    a[y + dy, x] = o
    return a


# --- gai: nhím biển ----------------------------------------------------------

def _gai(khung: int) -> np.ndarray:
    a = _san(0)
    c = 7.5
    dai = 5.0 if khung == 0 else 7.0
    gai = chung.moi(T, T)
    for i in range(12):
        g = i * math.pi / 6 + (math.pi / 12 if khung else 0)
        x1 = c + math.cos(g) * dai
        y1 = c + math.sin(g) * dai * 0.85
        chung.duong(gai, int(round(c)), int(round(c)), int(round(x1)), int(round(y1)), M("den_than"))
        if khung == 1:
            chung.dat(gai, int(round(x1)), int(round(y1)), M("bot"))
    than = chung.hinh_tron_mask(T, T, 8.0, 8.0, 4.0, 3.6)
    gai[than] = M("tim_than")
    hl = chung.hinh_tron_mask(T, T, 6.8, 6.8, 1.8)
    gai[hl & than] = M("tim")
    chung.dat(gai, 6, 6, M("bot"))
    # bóng dưới nhím
    bong = chung.hinh_tron_mask(T, T, 8.5, 10.5, 4.0, 1.6) & ~than
    a[bong & (gai[:, :, 3] == 0)] = M("cat_toi")
    chung.chong(a, gai)
    return a


# --- viền trang trí ngoài phòng ---------------------------------------------
# Chương 1 = SÓNG NƯỚC (05 §1: "viền trang trí theo chương (sóng nước, đá hang, rễ cây)"):
# vảy sóng xếp lớp (seigaiha) màu biển, mép là dải răng cưa đồng mảnh. Mọi mảnh lặp chu kỳ 16 px.

def _vay_song(w: int, h: int, toi: bool = False) -> np.ndarray:
    """Nền vảy sóng xếp lớp: hàng cung cách 4 px, cung rộng 8 px, hàng sau lệch 4 px và đè lên
    hàng trước (như vảy). Lặp chu kỳ 8 theo x và 8 theo y. toi=True: tông chìm (cho nền lấp)."""
    nen = M("bien_sau")
    vanh = M("bien") if toi else M("ngoc")
    long = M("bien_sau") if toi else M("bien")
    a = chung.moi(w, h, nen)
    for hang in range(-1, h // 4 + 2):
        cy = hang * 4 + 4                 # đáy cung (tâm vòng tròn)
        lech = 4 if hang % 2 else 0
        for y in range(max(0, cy - 4), min(h, cy)):
            for x in range(w):
                cx = ((x - lech) // 8) * 8 + lech + 4
                d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                if d <= 4.0:
                    a[y, x] = vanh if d > 3.0 else long
        # đỉnh sóng sáng (bọt) ở mỗi cung, chỉ tông sáng
        if not toi and 0 <= cy - 4 < h:
            for x0 in range(lech - 8, w + 8, 8):
                for xx in (x0 + 3, x0 + 4):
                    if 0 <= xx < w:
                        a[cy - 4, xx] = M("bot")
    return a


def _vien_trang_tri(loai: int) -> np.ndarray:
    """30 dải ngang, 31 dải dọc, 32 góc, 33 nền lấp."""
    if loai in (0, 1):
        dai = chung.moi(T, T, M("bien_sau"))
        dai[3:13] = _vay_song(T, 16)[4:14]
        # mép trên/dưới: răng cưa đồng mảnh (mũi chĩa vào giữa dải), chu kỳ 4 px
        rc = hoa_van.rang_cua(T, 2, 4)
        mep = chung.moi(T, 2, M("dong_toi"))
        mep[rc[::-1]] = M("dong_sang")
        dai[0, :] = M("den_than")
        dai[1:3] = mep
        dai[13:15] = mep[::-1]
        dai[T - 1, :] = M("den_than")
        return dai if loai == 0 else np.rot90(dai, k=-1).copy()
    if loai == 2:
        # góc: xoáy nước tròn (vành sóng đồng tâm) trong khung đồng
        a = chung.moi(T, T, M("bien_sau"))
        for r0, r1, mau in ((6.5, 5.5, "ngoc"), (4.5, 3.5, "bien"), (2.5, 1.5, "ngoc")):
            v = hoa_van.vanh_tron(r0, r1, T)
            a[v] = M(mau)
        chung.dat(a, 7, 7, M("bot"))
        chung.dat(a, 8, 8, M("bot"))
        chung.dat(a, 7, 2, M("bot"))
        chung.dat(a, 8, 2, M("bot"))
        a[0, :] = a[T - 1, :] = M("den_than")
        a[:, 0] = a[:, T - 1] = M("den_than")
        a[1, 1:T - 1] = a[T - 2, 1:T - 1] = M("dong_sang")
        a[1:T - 1, 1] = a[1:T - 1, T - 2] = M("dong_sang")
        return a
    # nền lấp: vảy sóng tông chìm, không gây chú ý
    return _vay_song(T, T, toi=True)


# --- cửa đồng ------------------------------------------------------------------

def tao_cua_dong() -> np.ndarray:
    """tiles/cua_dong.png: 4 khung 48 × 24 ngang (đóng → mở). Hàng 0–7 là dầm cửa (nhô lên trên
    hàng tường 0), hàng 8–23 là lối cửa trùng đúng hàng tường 0 (3 ô 'D')."""
    W, H = 48, 24
    # dầm: đồng tối, vòng tiếp tuyến đồng sáng, răng cưa mép dưới
    dam = chung.moi(W, 8, M("dong_toi"))
    dam[0, :] = M("den_than")
    dam[1, :] = M("dong_sang")
    vt = hoa_van.vong_tiep_tuyen(2, 8, cham=True, khoang=1)
    o = (W - vt.shape[1]) // 2
    dam[2:2 + vt.shape[0], o:o + vt.shape[1]][vt] = M("dong_bong")
    dam[7, :] = M("den_than")
    # lá cửa đóng: đồng xỉn, nửa mặt trống mỗi bên (sao 12 cánh + vành) ghép thành một mặt trống
    la = chung.moi(40, 16, M("dong_xin"))
    vanh = hoa_van.vanh_tron(7.5, 6.4, 16)
    sao = hoa_van.sao(12, 2.2, 5.6)
    la[0:16, 12:28][vanh] = M("dong_sang")
    so = sao.shape[0]
    la[8 - so // 2:8 - so // 2 + so, 20 - so // 2:20 - so // 2 + so][sao] = M("dong_bong")
    chung.dat(la, 19, 7, M("dong_sang"))
    chung.dat(la, 20, 8, M("dong_sang"))
    la[:, 19:21][la[:, 19:21, 0] == M("dong_xin")[0]] = M("dong_toi")   # khe giữa hai lá
    la[0, :] = M("dong_toi")
    la[15, :] = M("den_than")
    for x in (2, 37):
        la[2:14, x] = M("dong_toi")           # đinh/nẹp dọc
    trai, phai = la[:, 0:20].copy(), la[:, 20:40].copy()
    # lòng cửa khi mở: tối sâu, có vệt sáng phía xa
    long_cua = chung.moi(40, 16, M("den_than"))
    long_cua[10:15, 8:32] = M("dong_toi")
    long_cua[12:15, 14:26] = M("dong_xin")
    khung = []
    for d in (0, 7, 14, 20):
        a = chung.moi(W, H)
        chung.chong(a, dam, 0, 0)
        chung.chong(a, long_cua, 4, 8)
        lt = trai[:, d:] if d < 20 else None
        rp = phai[:, :20 - d] if d < 20 else None
        if lt is not None:
            chung.chong(a, lt, 4, 8)
        if rp is not None:
            chung.chong(a, rp, 24 + d, 8)
        # trụ cửa hai bên
        for x in (0, 44):
            a[8:24, x:x + 4] = M("dong_sang")
            a[8:24, x + 3 if x == 0 else x] = M("dong_toi")
            a[8:24, x if x == 0 else x + 3] = M("den_than")
        a[23, :] = M("den_than")
        khung.append(a)
    return chung.luoi(khung, 4)


def tao_c1_tiles() -> tuple[np.ndarray, dict]:
    o: list[np.ndarray] = []
    o += [_san(i) for i in range(4)]
    o += [_nuoc(i) for i in range(4)]
    o += [_tuong(m) for m in range(16)]
    o += [_goc_trong(g) for g in ("DB", "DN", "TN", "TB")]
    o += [_gai(i) for i in range(2)]
    o += [_vien_trang_tri(i) for i in range(4)]
    o += [_bo_nuoc(h) for h in ("B", "D", "N", "T")]
    o += [_san_mieu(i) for i in range(4)]
    to = chung.luoi(o, COT, T, T)
    info = {
        "o": T, "cot": COT, "hang": to.shape[0] // T,
        "san": [0, 1, 2, 3],
        "chon_san": "bien_the = chon_san_bang[bam_o(x, y) % 8] với bam_o(x,y) = ((x*73856093) ^ (y*19349663)) & 0x7FFFFFFF",
        "chon_san_bang": CHON_SAN,
        "nuoc": [4, 5, 6, 7], "fps_nuoc": 6,
        "tuong_goc": 8,
        "tuong_mat_na": "chỉ số = 8 + (1 nếu Bắc là tường) + (2 nếu Đông) + (4 nếu Nam) + (8 nếu Tây); ngoài lưới và 'D' tính là tường",
        "goc_trong": {"DB": 24, "DN": 25, "TN": 26, "TB": 27},
        "goc_trong_luat": "vẽ đè lên ô tường khi 2 láng giềng vuông góc là tường mà ô chéo giữa chúng không phải",
        "gai": [28, 29], "fps_gai": 2,
        "vien_ngoai": {"ngang": 30, "doc": 31, "goc": 32, "nen": 33},
        "bo_nuoc": {"B": 34, "D": 35, "N": 36, "T": 37},
        "bo_nuoc_luat": "lớp phủ lên ô nước, mỗi phía (Bắc/Đông/Nam/Tây) có láng giềng không phải nước thì vẽ ô tương ứng",
        "san_mieu": [38, 39, 40, 41],
        "chon_san_mieu_bang": CHON_SAN_MIEU,
        "san_mieu_luat": "phòng loai = 'mieu': mọi ô sàn (., P, ô dưới vật thể M) vẽ san_mieu[chon_san_mieu_bang[bam_o(x, y) % 8]] thay sàn cát; "
                         "ô '#' đứng riêng (mặt nạ 0, không láng giềng tường) vẽ vat_the/den_da.png thay ô tường",
        "ky_tu": {".": "san", "~": "nuoc", "#": "tuong", "^": "gai",
                  "P": "san", "s": "san", "b": "san", "h": "san", "D": "tuong (cửa vẽ đè)", "L": "san (lò rèn là vật thể)",
                  "T": "san (trống đồng là vật thể)"},
    }
    return to, info


CHON_SAN = [0, 0, 0, 1, 1, 0, 2, 3]   # sàn trơn nhiều, gợn vừa, vỏ ốc/sỏi hiếm


# Phòng mẫu để xem (không phải dữ liệu phòng thật — sơ đồ thật thuộc luồng G, assets/data/phong/)
PHONG_MAU = [
    "######DDD#######",
    "#..............#",
    "#..............#",
    "#...##.........#",
    "#...##.....^...#",
    "#..............#",
    "#.........##...#",
    "#.........#....#",
    "#..............#",
    "#..~~~~........#",
    "#..~~~~....^^..#",
    "#..~~~~........#",
    "#..............#",
    "#.....P........#",
    "#..............#",
    "#..^.......###.#",
    "#..........#.#.#",
    "#..........###.#",
    "#..............#",
    "#...##.........#",
    "#...##....~~~..#",
    "#.........~~~..#",
    "#..............#",
    "##.............#",
    "###...........##",
    "################",
]


def ve_phong(luoi: list[str], to: np.ndarray, khung: int = 0, mieu: bool = False) -> np.ndarray:
    """Dựng ảnh phòng từ sơ đồ theo đúng luật trong khung_hinh.json (để soát mắt)."""
    hang, cot = len(luoi), len(luoi[0])
    img = chung.moi(cot * T, hang * T)

    def o_tile(i: int) -> np.ndarray:
        return to[(i // COT) * T:(i // COT + 1) * T, (i % COT) * T:(i % COT + 1) * T]

    def la_tuong(x: int, y: int) -> bool:
        if x < 0 or y < 0 or x >= cot or y >= hang:
            return True
        return luoi[y][x] in "#D"

    for y in range(hang):
        for x in range(cot):
            ch = luoi[y][x]
            if ch in "#D":
                m = (1 if la_tuong(x, y - 1) else 0) | (2 if la_tuong(x + 1, y) else 0) \
                    | (4 if la_tuong(x, y + 1) else 0) | (8 if la_tuong(x - 1, y) else 0)
                chung.chong(img, o_tile(8 + m), x * T, y * T)
                for g, (dx, dy), i in (("DB", (1, -1), 24), ("DN", (1, 1), 25), ("TN", (-1, 1), 26), ("TB", (-1, -1), 27)):
                    if la_tuong(x + dx, y) and la_tuong(x, y + dy) and not la_tuong(x + dx, y + dy):
                        chung.chong(img, o_tile(i), x * T, y * T)
            elif ch == "~":
                chung.chong(img, o_tile(4 + khung % 4), x * T, y * T)
                for h, (dx, dy), i in (("B", (0, -1), 34), ("D", (1, 0), 35), ("N", (0, 1), 36), ("T", (-1, 0), 37)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < cot and 0 <= yy < hang and luoi[yy][xx] != "~":
                        chung.chong(img, o_tile(i), x * T, y * T)
            elif ch == "^":
                chung.chong(img, o_tile(28 + (khung // 2) % 2), x * T, y * T)
            elif mieu:
                chung.chong(img, o_tile(38 + CHON_SAN_MIEU[chung.bam_o(x, y) % 8]), x * T, y * T)
            else:
                chung.chong(img, o_tile(CHON_SAN[chung.bam_o(x, y) % 8]), x * T, y * T)
    return img


def sinh() -> list[tuple]:
    to, info = tao_c1_tiles()
    rel = "tiles/c1_tiles.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, **info)
    cua = tao_cua_dong()
    chung.luu(cua, "tiles/cua_dong.png")
    chung.dang_ky("tiles/cua_dong.png", khung=[48, 24], cot=4, hang=1,
                  hoat_canh={"dong": [0], "mo": [0, 1, 2, 3], "da_mo": [3]}, fps_goi_y=10,
                  dat="đáy khung trùng đáy hàng tường 0 tại 3 ô 'D' (cửa nhô 8 px lên trên phòng)")
    phong = ve_phong(PHONG_MAU, to)
    # đặt cửa (đóng) lên ảnh phòng mẫu tại 3 ô D
    x_d = PHONG_MAU[0].index("D") * T
    phong_cua = chung.moi(phong.shape[1], phong.shape[0] + 8)
    chung.chong(phong_cua, phong, 0, 8)
    chung.chong(phong_cua, cua[:, 0:48], x_d, 0)
    chung.luu_out(phong_cua, "xem_phong_c1.png")
    return [(f"c1_tiles.png ({COT}×{to.shape[0] // T} ô {T})", to, 4), ("cua_dong.png (4 khung 48×24)", cua, 4),
            ("phòng mẫu cỡ thật", phong_cua, 1), ("phòng mẫu ×2", phong_cua, 2)]


if __name__ == "__main__":
    m = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("tiles", m))
