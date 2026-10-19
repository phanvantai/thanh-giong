#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hiệu ứng M1 (06 §3.9, §6; cảm giác đánh 02 §12). Mọi tờ: khung xếp ngang, 1 hàng, đọc `khung_hinh.json`.

    fx/trung.png        12 × 12 × 4   tia đồng lúc đạn ta trúng quái (đặt tại điểm trúng, 30 fps → 0,13 s)
    fx/chet.png         24 × 24 × 5   vòng khói tan khi quái thường chết (kèm hạt `mau_hat` của quái — code)
    fx/no.png           48 × 48 × 6   nổ lửa: Lửa Lan (bán kính 24), Tinh Anh chết, trùm phụ chết (phóng ×2)
    fx/vet_nuoc.png      8 ×  8 × 4   vệt bọt thả sau đuôi chuỗi bơi (rồng Hóa Rồng, Thuồng Luồng)
    fx/song_nuoc.png    32 × 32 × 4   vòng sóng loang: Thuồng Luồng lặn / trồi, rồng hóa / tan
    fx/bong_lan.png     32 × 16 × 2   bóng đen dưới nước của Thuồng Luồng khi lặn (đòn B báo trước 1,0 s)
    fx/long_khi.png     32 × 32 × 4   vòng nước xoáy quanh Long Quân khi Long Khí đầy (gợi ý chạm đúp)
    fx/nhat.png         12 × 12 × 4   lấp lánh khi nhặt vỏ sò
    fx/bao_truoc.png    16 × 16 × 6   dấu báo trước (bổ trợ vạch/vòng vẽ bằng code): 0–1 dấu "!", 2–3 mũi húc, 4–5 vòng hiện quái
    fx/the_hoi_mau.png  32 × 32       biểu tượng thẻ "Hồi máu" (Miếu: Hồi 40% máu; 02 §14)
    vat_pham/vo_so.png   8 ×  8 × 2   vỏ sò rơi trên sàn = con ốc tiền (ốc sứ một mảnh có khe răng, 04 §2)

Chỉ dùng màu bảng chủ (không màu đạn dành riêng). Hiệu ứng là pixel art; một số pixel bán trong (alpha) cho khói/bóng.
"""
from __future__ import annotations

import math

import numpy as np

import chung
from bang_mau import M


def _a(ten: str, alpha: int) -> tuple[int, int, int, int]:
    return M(ten, alpha)


def _vong(w: int, h: int, cx: float, cy: float, r: float, day: float = 1.0) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx + 0.5 - cx, yy + 0.5 - cy)
    return (d <= r + day / 2) & (d > r - day / 2)


def _dia(w: int, h: int, cx: float, cy: float, r: float) -> np.ndarray:
    return chung.hinh_tron_mask(w, h, cx, cy, r)


# --------------------------------------------------------------------------------------------
def tao_trung() -> np.ndarray:
    S = 12
    khung = []
    for f in range(4):
        a = chung.moi(S, S)
        c = S / 2
        if f == 0:
            for x, y in ((5, 5), (6, 5), (5, 6), (6, 6)):
                chung.dat(a, x, y, M("trang_nga"))
            for x, y in ((5, 3), (6, 3), (5, 8), (6, 8), (3, 5), (3, 6), (8, 5), (8, 6)):
                chung.dat(a, x, y, M("dong_bong"))
        elif f == 1:
            for k in range(8):
                g = k * math.pi / 4
                dai = 5 if k % 2 == 0 else 3
                for r in range(1, dai):
                    mau = M("trang_nga") if r <= 1 else (M("dong_bong") if r <= 3 else M("dong_sang"))
                    chung.dat(a, int(c - 0.5 + r * math.cos(g) + 0.5), int(c - 0.5 + r * math.sin(g) + 0.5), mau)
            a[_dia(S, S, c, c, 1.3)] = M("trang_nga")
        elif f == 2:
            for k in range(8):
                g = k * math.pi / 4 + 0.2
                for r in (4, 5) if k % 2 == 0 else (4,):
                    chung.dat(a, int(c - 0.5 + r * math.cos(g) + 0.5), int(c - 0.5 + r * math.sin(g) + 0.5),
                              M("dong_bong") if r == 4 else M("dong_sang"))
            a[_vong(S, S, c, c, 2.0, 0.9)] = _a("dong_sang", 200)
        else:
            for k in range(0, 8, 2):
                g = k * math.pi / 4 + 0.3
                chung.dat(a, int(c - 0.5 + 5 * math.cos(g) + 0.5), int(c - 0.5 + 5 * math.sin(g) + 0.5),
                          M("dong_xin"))
        khung.append(a)
    return chung.luoi(khung, 4)


# --------------------------------------------------------------------------------------------
def tao_chet() -> np.ndarray:
    S = 24
    c = S / 2
    r_ = chung.rng(31)
    khung = []
    for f in range(5):
        a = chung.moi(S, S)
        if f == 0:
            a[_dia(S, S, c, c, 3.6)] = M("trang_nga")
            a[_vong(S, S, c, c, 5.2, 1.2)] = M("bot")
        elif f == 1:
            a[_vong(S, S, c, c, 7.0, 2.2)] = M("giay_diep")
            a[_vong(S, S, c, c, 7.6, 1.0)] = M("trang_nga")
            a[_dia(S, S, c, c, 1.6)] = M("trang_nga")
        else:
            r0 = 8.4 + (f - 2) * 1.6
            ban_kinh = 2.2 - 0.6 * (f - 2)
            mau = [M("xam_sang"), _a("xam_sang", 190), _a("xam_sang", 120)][f - 2]
            sang = [M("giay_diep"), _a("giay_diep", 190), None][f - 2]
            for k in range(8):
                g = k * math.pi / 4 + 0.39 * f + float(r_.uniform(-0.15, 0.15))
                px, py = c + r0 * math.cos(g), c + r0 * math.sin(g)
                m = _dia(S, S, px, py, max(0.7, ban_kinh))
                a[m] = mau
                if sang is not None and ban_kinh > 1.0:
                    a[m & _dia(S, S, px - 0.6, py - 0.6, ban_kinh * 0.6)] = sang
        khung.append(a)
    return chung.luoi(khung, 5)


# --------------------------------------------------------------------------------------------
def tao_no() -> np.ndarray:
    S = 48
    c = S / 2
    yy, xx = np.mgrid[0:S, 0:S]
    d = np.hypot(xx + 0.5 - c, yy + 0.5 - c)
    g = np.arctan2(yy + 0.5 - c, xx + 0.5 - c)
    r_ = chung.rng(77)
    nhieu = [float(v) for v in r_.uniform(-1, 1, 12)]

    def mep(goc: np.ndarray, bien_do: float, pha: float) -> np.ndarray:
        """Mép lửa lởm chởm theo góc (tổng sin tất định)."""
        s = np.zeros_like(goc)
        for k in range(1, 5):
            s += nhieu[k] * np.sin(k * 3 * goc + pha + nhieu[k + 5]) / k
        return bien_do * s

    khung = []
    for f in range(6):
        a = chung.moi(S, S)
        if f == 0:
            a[d <= 8.5 + mep(g, 1.0, 0)] = M("dong_bong")
            a[d <= 6.0] = M("trang_nga")
        elif f == 1:
            r = 15.0 + mep(g, 2.0, 0.5)
            a[d <= r] = M("vang_hoa_hoe")
            a[d <= r - 3] = M("dong_bong")
            a[d <= r - 7] = M("trang_nga")
        elif f == 2:
            r = 19.0 + mep(g, 2.6, 1.1)
            a[d <= r] = M("lua_cao")
            a[d <= r - 2.5] = M("vang_hoa_hoe")
            a[d <= r - 7] = M("dong_bong")
            a[d <= r - 12] = M("vang_hoa_hoe")
        elif f == 3:
            r = 21.5 + mep(g, 2.4, 1.9)
            vanh = (d <= r) & (d > r - 6)
            a[vanh] = M("do_son")
            a[vanh & (d <= r - 2)] = M("lua_cao")
            a[(d <= r - 6) & (d > r - 9)] = _a("xam_toi", 200)
            # lỗ thủng trong vành (lửa đứt quãng)
            lo = (np.sin(7 * g + 0.8) > 0.75) & vanh
            a[lo] = _a("xam_toi", 200)
        elif f == 4:
            r = 22.5 + mep(g, 2.0, 2.6)
            vanh = (d <= r) & (d > r - 4.5)
            a[vanh] = _a("xam_toi", 190)
            a[vanh & (np.sin(9 * g) > 0.3)] = _a("da_tang", 190)
            a[vanh & (d > r - 1.5) & (np.sin(5 * g + 1) > 0.6)] = M("do_son")
        else:
            for k in range(10):
                gg = k * math.pi / 5 + 0.3
                px, py = c + 21.5 * math.cos(gg), c + 21.5 * math.sin(gg)
                a[_dia(S, S, px, py, 1.6 if k % 2 else 1.1)] = _a("xam_toi", 140)
        khung.append(a)
    return chung.luoi(khung, 6)


# --------------------------------------------------------------------------------------------
def tao_vet_nuoc() -> np.ndarray:
    S = 8
    khung = []
    bong = [((3.0, 3.0, 1.6), (5.6, 5.0, 1.2), (5.4, 2.0, 0.8)),
            ((3.0, 3.0, 1.9), (5.6, 5.0, 1.4), (2.0, 6.0, 0.8)),
            ((3.2, 3.2, 1.4), (5.6, 5.2, 0.9)),
            ((3.4, 3.4, 0.8),)]
    for f, ds in enumerate(bong):
        a = chung.moi(S, S)
        for cx, cy, r in ds:
            m = _dia(S, S, cx, cy, r)
            if f <= 1 and r >= 1.4:
                a[m] = _a("bot", 230)
                a[m & ~_dia(S, S, cx, cy, r - 0.9)] = M("trang_nga")
            else:
                a[m] = _a("bot", 200 - 40 * f)
        khung.append(a)
    return chung.luoi(khung, 4)


def tao_song_nuoc() -> np.ndarray:
    S = 32
    c = S / 2
    khung = []
    for f in range(4):
        a = chung.moi(S, S)
        r = 5 + f * 3.4
        al = [255, 230, 180, 120][f]
        a[_vong(S, S, c, c, r, 1.2)] = _a("trang_nga", al)
        if r - 2.6 > 1:
            a[_vong(S, S, c, c, r - 2.6, 1.0)] = _a("bot", al)
        if f <= 1:
            # tia bọt bắn lên (lúc trồi)
            for k in range(6):
                g = k * math.pi / 3 + 0.3
                chung.dat(a, int(c + (r + 2) * math.cos(g)), int(c + (r + 2) * math.sin(g)), _a("bot", al))
        khung.append(a)
    return chung.luoi(khung, 4)


def tao_bong_lan() -> np.ndarray:
    W, H = 32, 16
    khung = []
    for f in range(2):
        a = chung.moi(W, H)
        yy, xx = np.mgrid[0:H, 0:W]
        # thân cuộn chữ S dưới nước: chuỗi elip
        for k in range(6):
            t = k / 5
            cx = 4 + 24 * t
            cy = 8 + 2.6 * math.sin(t * 2 * math.pi + f * math.pi)
            r = 4.2 - 1.6 * abs(t - 0.35)
            a[chung.elip(W, H, cx, cy, r + 0.6, r)] = (30, 26, 22, 105)
        a[chung.elip(W, H, 7.0, 8 + 2.6 * math.sin(0.7 + f * math.pi), 4.0, 3.2)] = (30, 26, 22, 150)
        khung.append(a)
    return chung.luoi(khung, 2)


def tao_long_khi() -> np.ndarray:
    S = 32
    c = S / 2
    yy, xx = np.mgrid[0:S, 0:S]
    d = np.hypot(xx + 0.5 - c, yy + 0.5 - c)
    g = np.arctan2(yy + 0.5 - c, xx + 0.5 - c)
    khung = []
    for f in range(4):
        a = chung.moi(S, S)
        quay = f * math.pi / 6
        for k in range(3):
            g0 = quay + k * 2 * math.pi / 3
            dg = (g - g0) % (2 * math.pi)
            # liềm sóng: dải cung 100°, dày dần về đầu sóng
            cung = dg < math.radians(100)
            day = 0.6 + 1.6 * (dg / math.radians(100))
            r = 12.0 + 1.2 * (dg / math.radians(100))
            m = cung & (np.abs(d - r) <= day / 2 + 0.3)
            a[m] = M("ngoc")
            a[m & (d > r)] = M("bot")
            dau = cung & (dg > math.radians(88)) & (np.abs(d - r) <= day / 2 + 0.3)
            a[dau] = M("trang_nga")
        # giọt nước rơi
        for k in range(3):
            gg = quay * 1.5 + k * 2.1
            chung.dat(a, int(c + 14.6 * math.cos(gg)), int(c + 14.6 * math.sin(gg)), M("bot"))
        khung.append(a)
    return chung.luoi(khung, 4)


def tao_nhat() -> np.ndarray:
    S = 12
    c = 6
    khung = []
    for f in range(4):
        a = chung.moi(S, S)
        if f == 0:
            for x, y in ((6, 5), (5, 6), (6, 6), (7, 6), (6, 7)):
                chung.dat(a, x, y, M("dong_bong"))
            chung.dat(a, 6, 6, M("trang_nga"))
        elif f == 1:
            for r in range(1, 5):
                mau = M("trang_nga") if r == 1 else (M("dong_bong") if r <= 3 else M("vang_hoa_hoe"))
                for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r)):
                    chung.dat(a, c + dx, c + dy, mau)
            for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
                chung.dat(a, c + dx, c + dy, M("dong_bong"))
            chung.dat(a, c, c, M("trang_nga"))
        elif f == 2:
            for r in (2, 3):
                for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r)):
                    chung.dat(a, c + dx, c + dy, M("dong_bong") if r == 2 else M("vang_hoa_hoe"))
            for dx, dy in ((4, 4), (-4, 4), (4, -4), (-4, -4)):
                chung.dat(a, c + dx, c + dy, M("dong_bong"))
        else:
            for dx, dy in ((5, 0), (-5, 0), (0, 5), (0, -5)):
                chung.dat(a, min(S - 1, c + dx), min(S - 1, c + dy), M("vang_hoa_hoe"))
        khung.append(a)
    return chung.luoi(khung, 4)


# --------------------------------------------------------------------------------------------
_CHAM_THAN = [
    "......",
    "..oo..",
    ".oRRo.",
    ".oRRo.",
    ".oRRo.",
    ".oRRo.",
    ".oRRo.",
    "..oo..",
    "......",
    "..oo..",
    ".oRRo.",
    ".oRRo.",
    "..oo..",
]
_MUI_HUC = [
    "o.......o.......",
    "Ro......Ro......",
    "oRo.....oRo.....",
    ".oRo.....oRo....",
    "..oRo.....oRo...",
    "...oRo.....oRo..",
    "....oRo.....oRo.",
    ".....oRo.....oRo",
    ".....oRo.....oRo",
    "....oRo.....oRo.",
    "...oRo.....oRo..",
    "..oRo.....oRo...",
    ".oRo.....oRo....",
    "oRo.....oRo.....",
    "Ro......Ro......",
    "o.......o.......",
]


def tao_bao_truoc() -> np.ndarray:
    S = 16
    khung = []
    for f, ruot in ((0, "do_son"), (1, "san_ho")):
        a = chung.moi(S, S)
        chung.ve_ascii(a, 5, 1, _CHAM_THAN, {"o": M("den_than"), "R": M(ruot)})
        chung.dat(a, 7, 3, M("trang_nga"))
        khung.append(a)
    for f, ruot in ((0, "do_son"), (1, "san_ho")):
        a = chung.moi(S, S)
        bang = {"o": M("den_than"), "R": M(ruot)}
        hang = _MUI_HUC if f == 0 else [r[-2:] + r[:-2] for r in _MUI_HUC]   # khung 2 dịch 2 px về trước
        chung.ve_ascii(a, 0, 0, hang, bang)
        khung.append(a)
    import hoa_van
    for f in range(2):
        a = chung.moi(S, S)
        c = S / 2
        a[_vong(S, S, c, c, 6.6 if f == 0 else 7.2, 1.0)] = M("bot") if f == 0 else M("trang_nga")
        sao = hoa_van.sao(8, 1.6, 4.6 if f == 0 else 5.4, xoay=-math.pi / 2 + f * math.pi / 8)
        o = chung.moi(sao.shape[1], sao.shape[0])
        o[sao] = M("trang_nga") if f == 0 else M("bot")
        chung.chong(a, o, int(c - sao.shape[1] / 2 + 0.5), int(c - sao.shape[0] / 2 + 0.5))
        khung.append(a)
    return chung.luoi(khung, 6)


def tao_the_hoi_mau() -> np.ndarray:
    import ui_icon
    return ui_icon.icon_hoi_mau()


def tao_vo_so() -> np.ndarray:
    """Ốc tiền (ốc sứ) 8 × 8 nhìn từ dưới: vỏ trứng bóng màu ngà, khe miệng dọc có răng, đốm nâu nhạt."""
    khung = []
    for f in range(2):
        a = chung.moi(8, 8)
        m = chung.elip(8, 8, 4.0, 4.0, 2.6, 3.4)
        chung.to_khoi(a, m, M("cat_toi"), M("giay_diep"), M("trang_nga"), sigma=0.7, nguong=0.3)
        for y in range(2, 6):
            chung.dat(a, 4, y, M("den_than"))
        for y in (2, 4):
            chung.dat(a, 3, y, M("dong_xin"))
        for y in (3, 5):
            chung.dat(a, 5, y, M("dong_xin"))
        a = chung.vien(a)
        if f == 1:
            chung.dat(a, 2, 2, M("trang_nga"))
            chung.dat(a, 6, 1, M("vang_hoa_hoe"))
            chung.dat(a, 7, 1, M("dong_bong")) if a[1, 7, 3] == 0 else None
        khung.append(a)
    return chung.luoi(khung, 2)


TAT_CA = [
    ("fx/trung.png", tao_trung, {"khung": [12, 12], "cot": 4, "fps_goi_y": 30,
                                 "ghi_chu": "đặt tâm tại điểm đạn trúng; xoay ngẫu nhiên 0/90/180/270 cho đỡ lặp"}),
    ("fx/chet.png", tao_chet, {"khung": [24, 24], "cot": 5, "fps_goi_y": 20,
                               "ghi_chu": "tâm = tâm quái; vẽ dưới hạt màu quái (06 §3.3: nổ hạt theo mau_hat)"}),
    ("fx/no.png", tao_no, {"khung": [48, 48], "cot": 6, "fps_goi_y": 18, "ban_kinh": 24,
                           "ghi_chu": "Lửa Lan bán kính 24 = cỡ thật; Tinh Anh chết ×1, trùm phụ chết ×2; kèm rung màn (02 §12)"}),
    ("fx/vet_nuoc.png", tao_vet_nuoc, {"khung": [8, 8], "cot": 4, "fps_goi_y": 10,
                                       "ghi_chu": "thả một vệt tại đuôi chuỗi mỗi 0,05 s, chạy hết 4 khung rồi xoá"}),
    ("fx/song_nuoc.png", tao_song_nuoc, {"khung": [32, 32], "cot": 4, "fps_goi_y": 12,
                                         "ghi_chu": "vòng sóng loang (lặn, trồi, hóa rồng, rồng tan); vẽ dưới nhân vật"}),
    ("fx/bong_lan.png", tao_bong_lan, {"khung": [32, 16], "cot": 2, "fps_goi_y": 4,
                                       "ghi_chu": "bóng Thuồng Luồng dưới nước khi lặn (đòn B), tâm = vị trí bóng; xoay theo hướng đuổi"}),
    ("fx/long_khi.png", tao_long_khi, {"khung": [32, 32], "cot": 4, "fps_goi_y": 8,
                                       "ghi_chu": "Long Khí đầy: vòng nước xoáy quanh tam_hitbox Long Quân, alpha 0,7, lặp"}),
    ("fx/nhat.png", tao_nhat, {"khung": [12, 12], "cot": 4, "fps_goi_y": 16, "ghi_chu": "nhặt vỏ sò: tại chỗ vỏ biến mất"}),
    ("fx/bao_truoc.png", tao_bao_truoc, {"khung": [16, 16], "cot": 6, "fps_goi_y": 8,
                                         "hoat_canh": {"cham_than": [0, 1], "mui_huc": [2, 3], "vong_hien": [4, 5]},
                                         "ghi_chu": "bổ trợ cho Telegraph vẽ bằng code (06 §6): cham_than nhấp trên đầu quái sắp ra đòn > 15; "
                                                    "mui_huc đặt ở đầu vạch húc (vẽ chĩa PHẢI, xoay theo hướng); vong_hien tại điểm quái sắp hiện (0,6 s)"}),
    ("fx/the_hoi_mau.png", tao_the_hoi_mau, {"khung": [32, 32], "cot": 1,
                                             "ghi_chu": "thẻ 'Hồi máu' (Miếu: Hồi 40% máu) — cùng cỡ biểu tượng kỹ năng"}),
    ("vat_pham/vo_so.png", tao_vo_so, {"khung": [8, 8], "cot": 2, "hoat_canh": {"nhap": [0, 1]}, "fps_goi_y": 3,
                                       "ghi_chu": "ốc tiền (04 §2) rơi trên sàn; khung 1 lấp lánh; nhặt → fx/nhat.png"}),
]


def sinh() -> list[tuple]:
    muc = []
    for rel, ham, info in TAT_CA:
        to = ham()
        chung.luu(to, rel)
        d = dict(info)
        d.setdefault("hang", 1)
        if "hoat_canh" not in d and d.get("cot", 1) > 1:
            d["hoat_canh"] = {"chay": list(range(d["cot"]))}
        chung.dang_ky(rel, **d)
        muc.append((rel, to, 6 if to.shape[0] <= 16 else 4))
    # xem trên cát và nước
    hang = [h() for _, h, _ in TAT_CA[:8]]
    for ten, mau in (("cát", "cat"), ("biển", "bien")):
        W = max(t.shape[1] for t in hang)
        Hh = sum(t.shape[0] + 2 for t in hang)
        xem = chung.moi(W, Hh, M(mau))
        y = 0
        for t in hang:
            chung.chong_pha(xem, t, 0, y)
            y += t.shape[0] + 2
        muc.append((f"hiệu ứng trên {ten} ×2", xem, 2))
    return muc


if __name__ == "__main__":
    m = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("fx", m))
