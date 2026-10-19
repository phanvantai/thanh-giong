#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Biểu tượng giao diện (06 §3.6, §4.6).

ui/bieu_tuong_ky_nang.png  32 × 32, lưới 8 cột × 5 hàng = 40 ô, THỨ TỰ CỐ ĐỊNH (chỉ số trong khung_hinh.json › chi_so):
    0–29  30 kỹ năng theo thứ tự 02 §7.2 (Kim 0–4, Thủy 5–9, Mộc 10–14, Hỏa 15–19, Thổ 20–24, Trung tính 25–29)
    30–34 5 Song Kỹ (Kim–Thủy, Thủy–Mộc, Mộc–Hỏa, Hỏa–Thổ, Thổ–Kim)
    35–39 5 Thần khí (Trống Đồng, Vảy Rồng Mẹ, Chiêng Đồng, Lông Chim Lạc, Ngọc Biển Đông)
  M1 vẽ: 15 kỹ năng Kim/Thủy/Hỏa + 2 Thần khí (Trống Đồng, Vảy Rồng Mẹ). Ô chưa vẽ để trong suốt (`da_ve` liệt kê ô có hình).
  Mỗi biểu tượng: nền tròn màu hành (Kim xám bạc, Thủy xanh ngọc, Hỏa đỏ son, Thần khí vàng hoa hòe), hình vẽ giữa
  20 × 20, VIỀN THEO BẬC (Thường đồng, Quý xanh ngọc, Thần vàng) — 06 §4.6.
ui/bieu_tuong_hanh.png  12 × 12 × 5   Kim (vòng bạc), Thủy (sóng), Mộc (lá), Hỏa (lửa), Thổ (núi)
ui/tien.png             12 × 12 × 2   vỏ sò (ốc tiền), ngọc trai
ui/hud.png              16 × 16 × 2   0 rồng nhỏ (gợi ý chạm đúp khi Long Khí đầy, cạnh chữ "×2"), 1 biểu tượng chương 1 (sóng Biển Đông)
ui/nut_nho.png          16 × 16 × 5   bánh răng (Cài đặt), ≡ (tạm dừng), quay lại, đóng, chấm đỏ "mới"
"""
from __future__ import annotations

import math
from typing import Callable

import numpy as np

import chung
import hoa_van
from bang_mau import M

S = 32
TRONG = (0, 0, 0, 0)
O = M("den_than")

# Thứ tự 40 ô (02 §7.2, §7.4, §7.5) — KHÔNG đổi chỗ (view đọc chi_so).
THU_TU = [
    "kim_da_tia", "kim_ban_cheo", "kim_ban_nguoc", "kim_xuyen_giap", "kim_lien_xa",
    "thuy_song_cham", "thuy_ne_don", "thuy_nay_tuong", "thuy_ran_nuoc", "thuy_nuoc_xoay",
    "moc_hoi_xuan", "moc_mau_cay", "moc_gai_doc", "moc_hut_nhua", "moc_re_troi",
    "hoa_lua_thieu", "hoa_hoa_khi", "hoa_sat_nung", "hoa_chim_lac", "hoa_lua_lan",
    "tho_khien_dat", "tho_da_dong", "tho_nui_vung", "tho_rua_vang", "tho_rung_dat",
    "tr_toc_danh", "tr_chi_mang", "tr_buoc_nhanh", "tr_hoi_rong", "tr_tram_yeu",
    "sk_kim_thuy", "sk_thuy_moc", "sk_moc_hoa", "sk_hoa_tho", "sk_tho_kim",
    "tk_trong_dong", "tk_vay_rong", "tk_chieng_dong", "tk_long_chim_lac", "tk_ngoc_bien",
]

# Nền theo hành (tối, giữa, sáng)
NEN = {
    "kim": ("xam_toi", "xam_sang", "trang_nga"),
    "thuy": ("bien", "ngoc", "bot"),
    "moc": ("reu", "la", "dong_bong"),
    "hoa": ("nhua_cay", "do_son", "san_ho"),
    "tho": ("dong_toi", "dong_xin", "dong_sang"),
    "tr": ("cat_toi", "giay_diep", "trang_nga"),
    "tk": ("dong_xin", "vang_hoa_hoe", "dong_bong"),
}
# Viền theo bậc (tối, giữa, sáng)
VIEN_BAC = {
    "thuong": ("dong_toi", "dong_xin", "dong_sang"),
    "quy": ("bien_sau", "ngoc", "bot"),
    "than": ("do_son", "vang_hoa_hoe", "dong_bong"),
}
# Nền thay thế khi màu hành trùng tông viền bậc
NEN_TRUNG_VIEN = {
    ("thuy", "quy"): ("bien_sau", "bien", "ngoc"),
}
BAC = {
    "kim_da_tia": "thuong", "kim_ban_cheo": "thuong", "kim_ban_nguoc": "thuong", "kim_xuyen_giap": "quy",
    "kim_lien_xa": "quy",
    "thuy_song_cham": "thuong", "thuy_ne_don": "thuong", "thuy_nay_tuong": "quy", "thuy_ran_nuoc": "quy",
    "thuy_nuoc_xoay": "quy",
    "hoa_lua_thieu": "thuong", "hoa_hoa_khi": "thuong", "hoa_sat_nung": "quy", "hoa_chim_lac": "quy",
    "hoa_lua_lan": "quy",
    "tk_trong_dong": "than", "tk_vay_rong": "than",
}


# =============================================================================================
# Nền tròn + viền bậc
# =============================================================================================
def _nen_tron(hanh: str, bac: str) -> np.ndarray:
    a = chung.moi(S, S)
    c = S / 2
    ngoai = chung.hinh_tron_mask(S, S, c, c, 15.0)
    vanh = ngoai & ~chung.hinh_tron_mask(S, S, c, c, 12.6)
    long = chung.hinh_tron_mask(S, S, c, c, 12.6)
    # Nền cùng tông với viền bậc (Thủy xanh ngọc + viền Quý xanh ngọc) → hạ nền một bậc tối để viền bậc không hoà vào nền (06 §4.6)
    nen = NEN_TRUNG_VIEN.get((hanh, bac), NEN[hanh])
    t, g, s = (M(x) for x in nen)
    chung.to_khoi(a, long, t, g, s, sigma=3.0, nguong=0.45)
    # vành bậc: 3 bậc + răng cưa tối nhỏ (Đông Sơn) chu kỳ 8 điểm
    vt, vg, vs = (M(x) for x in VIEN_BAC[bac])
    lop = chung.moi(S, S)
    chung.to_khoi(lop, vanh, vt, vg, vs, sigma=1.2, nguong=0.3)
    yy, xx = np.mgrid[0:S, 0:S]
    goc = np.arctan2(yy + 0.5 - c, xx + 0.5 - c)
    d = np.hypot(xx + 0.5 - c, yy + 0.5 - c)
    so = 16 if bac != "than" else 14            # Thần: 14 điểm như sao trống đồng
    rang = vanh & (np.abs(((goc / (2 * math.pi) * so) % 1.0) - 0.5) < 0.16) & (d > 13.4) & (d < 14.4)
    lop[rang] = vt if bac != "than" else M("trang_nga")
    chung.chong(a, lop)
    # vòng tối 1 px liền ngăn vành và lòng
    a[(d > 11.9) & (d <= 12.9)] = O
    return chung.vien(a)


def _dat_hinh(nen: np.ndarray, hinh: np.ndarray) -> np.ndarray:
    """Hình 20 × 20 (đã viền) đặt giữa nền 32 × 32."""
    b = nen.copy()
    chung.chong(b, hinh, (S - hinh.shape[1]) // 2, (S - hinh.shape[0]) // 2)
    return b


# =============================================================================================
# Hình vẽ 20 × 20 (vẽ rồi viền den_than)
# =============================================================================================
H20 = 20


def _moi20() -> np.ndarray:
    return chung.moi(H20, H20)


def _lao(a: np.ndarray, x0: float, y0: float, x1: float, y1: float, mau_can: str = "dong_xin",
         la: int = 3) -> None:
    """Lao đồng: cán 1 px từ (x0,y0) tới chân mũi, mũi lá dài `la` px tới (x1,y1)."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    px, py = -uy, ux
    bx, by = x1 - ux * la, y1 - uy * la
    chung.duong(a, round(x0), round(y0), round(bx), round(by), M(mau_can))
    la_m = chung.da_giac_mask(a.shape[1], a.shape[0], [
        (x1 + 0.5 + ux * 0.6, y1 + 0.5 + uy * 0.6),
        (bx + 0.5 + px * 1.7, by + 0.5 + py * 1.7),
        (bx + 0.5 - ux * 1.2, by + 0.5 - uy * 1.2),
        (bx + 0.5 - px * 1.7, by + 0.5 - py * 1.7)])
    a[la_m] = M("dong_sang")
    # nửa sáng của lưỡi: nửa có pháp tuyến hướng về trên-trái
    huong = 1.0 if (px + py) < 0 else -1.0
    ys, xs = np.nonzero(la_m)
    for x, y in zip(xs, ys):
        if huong * ((x + 0.5 - bx) * px + (y + 0.5 - by) * py) > 0.3:
            a[y, x] = M("dong_bong")
    chung.dat(a, round(x0), round(y0), M("dong_toi"))


def _lua(a: np.ndarray, cx: float, day: float, cao: float, ngon: int = 3, xoay: float = 0.0,
         mau: tuple[str, str, str] = ("vang_hoa_hoe", "dong_bong", "trang_nga")) -> None:
    """Ngọn lửa đứng: đáy tròn ở y = day, cao `cao` px, `ngon` lưỡi; 3 lớp màu ngoài → trong."""
    W, H = a.shape[1], a.shape[0]

    def khoi(k: float) -> np.ndarray:
        r = cao * 0.36 * k
        m = chung.hinh_tron_mask(W, H, cx, day - r, r)
        diem = []
        for i in range(ngon):
            t = (i + 0.5) / ngon
            xx = cx + (t - 0.5) * 2 * r * 0.95
            hh = cao * k * (1.0 if i == ngon // 2 else 0.72)
            diem.append([(xx - r * 0.55, day - r), (xx + xoay * k, day - hh), (xx + r * 0.55, day - r)])
        for d in diem:
            m |= chung.da_giac_mask(W, H, d)
        return m
    for k, ten in zip((1.0, 0.68, 0.38), mau):
        a[khoi(k)] = M(ten)


def h_da_tia() -> np.ndarray:
    a = _moi20()
    for x in (4, 10, 16):
        _lao(a, x, 18, x, 2 if x == 10 else 4)
    return chung.vien(a)


def h_ban_cheo() -> np.ndarray:
    a = _moi20()
    cx, cy = 10, 18
    for g in (-90, -55, -125):
        r = math.radians(g)
        _lao(a, cx + 2 * math.cos(r), cy + 2 * math.sin(r), cx + 16 * math.cos(r), cy + 16 * math.sin(r))
    return chung.vien(a)


def h_ban_nguoc() -> np.ndarray:
    a = _moi20()
    _lao(a, 6, 13, 6, 1)
    _lao(a, 14, 6, 14, 18)
    # vệt ngoặt (mũi tên vòng) giữa hai lao
    for x, y in ((8, 9), (9, 8), (10, 8), (11, 9), (11, 10)):
        chung.dat(a, x, y, M("trang_nga"))
    return chung.vien(a)


def h_xuyen_giap() -> np.ndarray:
    a = _moi20()
    m = chung.hinh_tron_mask(H20, H20, 9.0, 11.0, 6.4)
    chung.to_khoi(a, m, M("den_than"), M("da_tang"), M("xam_toi"), sigma=1.2, nguong=0.3)
    a[m & ~chung.hinh_tron_mask(H20, H20, 9.0, 11.0, 5.2)] = M("dong_xin")
    # vết nứt toả ra từ lỗ thủng
    for x, y in ((8, 12), (7, 13), (6, 14), (11, 13), (12, 14), (7, 9), (6, 8)):
        chung.dat(a, x, y, M("xam_sang"))
    _lao(a, 2, 18, 17, 3)
    return chung.vien(a)


def h_lien_xa() -> np.ndarray:
    a = _moi20()
    # hai lao bay nối đuôi cùng một đường (loạt thứ hai sau 0,12 s) + vệt tốc độ
    _lao(a, 9, 11, 18, 2)
    _lao(a, 1, 19, 8, 12)
    for x, y in ((3, 13), (4, 12), (5, 11), (8, 17), (9, 16), (10, 15)):
        chung.dat(a, x, y, M("trang_nga"))
    return chung.vien(a)


def h_song_cham() -> np.ndarray:
    """Sóng cuộn Đông Sơn: một ngọn sóng xoắn + sóng nền."""
    a = _moi20()
    diem = []
    for i in range(60):
        t = i / 59
        g = math.pi * 0.2 + t * math.pi * 2.6
        r = 7.6 * (1 - t) + 1.2
        diem.append((10.5 + r * math.cos(g), 9.0 + r * math.sin(g)))
    m = chung.doan_day_mask(H20, H20, diem, 2.4)
    a[m] = M("trang_nga")
    nen = [(x, 16.0 + 1.6 * math.sin(x * 0.9)) for x in np.linspace(1, 19, 40)]
    a[chung.doan_day_mask(H20, H20, nen, 2.2)] = M("bien_sau")
    # bọt đầu sóng
    for x, y in ((3, 6), (4, 5)):
        chung.dat(a, x, y, M("bot"))
    return chung.vien(a)


def h_ne_don() -> np.ndarray:
    """Giọt nước + bóng mờ lệch (né)."""
    a = _moi20()

    def giot(cx: float, cy: float, k: float) -> np.ndarray:
        m = chung.hinh_tron_mask(H20, H20, cx, cy + 2 * k, 4.6 * k)
        m |= chung.da_giac_mask(H20, H20, [(cx - 3.6 * k, cy + 0.6 * k), (cx, cy - 7 * k), (cx + 3.6 * k, cy + 0.6 * k)])
        return m
    bong = giot(6.5, 9.0, 0.85)
    a[bong] = M("bien")
    for y in range(0, H20, 2):
        a[y, :][bong[y, :]] = (0, 0, 0, 0)
    m = giot(12.0, 9.6, 1.0)
    chung.to_khoi(a, m, M("bien"), M("bot"), M("trang_nga"), sigma=1.0, nguong=0.35)
    chung.dat(a, 10, 9, M("trang_nga"))
    chung.dat(a, 10, 10, M("trang_nga"))
    return chung.vien(a)


def h_nay_tuong() -> np.ndarray:
    a = _moi20()
    # tường gạch đá bên phải
    for y in range(1, 19):
        for x in range(15, 19):
            a[y, x] = M("xam_toi") if (y // 3 + (x >= 17)) % 2 else M("xam_sang")
        if y % 3 == 0:
            a[y, 15:19] = M("da_tang")
    # đường đạn: chấm từ trên-trái chạm tường rồi bật xuống-trái
    for i, (x, y) in enumerate([(2, 3), (4, 4), (6, 5), (8, 6), (10, 7), (12, 8), (14, 9),
                                (12, 10), (10, 11), (8, 12)]):
        if i % 2 == 0:
            chung.dat(a, x, y, M("trang_nga"))
    a[chung.hinh_tron_mask(H20, H20, 5.0, 15.0, 2.6)] = M("bot")
    chung.dat(a, 4, 14, M("trang_nga"))
    return chung.vien(a)


def h_ran_nuoc() -> np.ndarray:
    """Rắn nước sẫm uốn quanh Long Quân (chấm đồng giữa), đầu to có mắt, đuôi thon."""
    a = _moi20()
    vong = []
    for i in range(60):
        g = math.pi * 0.6 + i / 59 * math.pi * 1.6
        vong.append((10 + 6.6 * math.cos(g), 10.4 + 6.6 * math.sin(g)))
    for k in range(len(vong) - 1):
        day = 1.0 + 2.2 * (k / (len(vong) - 1))
        a[chung.doan_day_mask(H20, H20, vong[k:k + 2], day)] = M("bien_sau")
    hx, hy = vong[-1]
    dau = chung.elip(H20, H20, hx + 0.8, hy - 1.2, 2.8, 2.2, -1.2)
    a[dau] = M("bien_sau")
    # sọc bụng sáng dọc thân
    for k in range(20, 58, 6):
        x, y = vong[k]
        chung.dat(a, int(x), int(y), M("bot"))
    chung.dat(a, int(hx + 1.6), int(hy - 1.8), M("vang_hoa_hoe"))
    a[chung.hinh_tron_mask(H20, H20, 10, 10.4, 1.7)] = M("dong_sang")
    return chung.vien(a)


def h_nuoc_xoay() -> np.ndarray:
    a = _moi20()
    for k in range(3):
        diem = []
        for i in range(30):
            t = i / 29
            g = k * 2 * math.pi / 3 + t * math.pi * 1.4
            r = 1.0 + 8.4 * t
            diem.append((10 + r * math.cos(g), 10 + r * math.sin(g)))
        m = chung.doan_day_mask(H20, H20, diem, 2.0)
        a[m] = M("trang_nga") if k == 0 else (M("bot") if k == 1 else M("bien"))
    a[chung.hinh_tron_mask(H20, H20, 10, 10, 1.4)] = M("bien_sau")
    return chung.vien(a)


def h_lua_thieu() -> np.ndarray:
    a = _moi20()
    _lua(a, 10.0, 18.5, 17.0, ngon=3)
    return chung.vien(a)


def h_hoa_khi() -> np.ndarray:
    """Mũi lao đồng cháy rực, lửa liếm hai bên (công tăng)."""
    a = _moi20()
    _lua(a, 10.0, 19.0, 15.0, ngon=4, mau=("vang_hoa_hoe", "dong_bong", "dong_bong"))
    la = chung.da_giac_mask(H20, H20, [(10.5, 1.0), (14.6, 8.5), (10.5, 15.0), (6.4, 8.5)])
    chung.to_khoi(a, la, M("dong_xin"), M("dong_sang"), M("trang_nga"), sigma=1.2, nguong=0.3)
    chung.duong(a, 10, 3, 10, 13, M("dong_toi"))
    chung.duong(a, 10, 15, 10, 19, M("dong_toi"))
    return chung.vien(a)


def h_sat_nung() -> np.ndarray:
    """Khối sắt nung đỏ (theo tích diệt Ngư Tinh) + hơi nóng bốc."""
    a = _moi20()
    mat = chung.da_giac_mask(H20, H20, [(3, 11), (11, 7.5), (18, 10.5), (10, 14.5)])
    trai = chung.da_giac_mask(H20, H20, [(3, 11), (10, 14.5), (10, 19), (3, 15.5)])
    phai = chung.da_giac_mask(H20, H20, [(10, 14.5), (18, 10.5), (18, 15), (10, 19)])
    a[trai] = M("vang_hoa_hoe")
    a[phai] = M("lua_cao")
    a[mat] = M("dong_bong")
    a[chung.elip(H20, H20, 10.5, 11.0, 3.4, 1.4)] = M("trang_nga")
    for x0 in (6, 10, 14):
        for y in range(1, 7):
            x = x0 + (1 if (y // 2) % 2 else 0)
            if y % 3 != 2:
                chung.dat(a, x, y, M("dong_bong"))
    return chung.vien(a)


def h_chim_lac() -> np.ndarray:
    a = _moi20()
    m = hoa_van.chim_lac(19, -0.35, day=1.25)
    o = chung.moi(m.shape[1], m.shape[0])
    chung.to_khoi(o, m, M("vang_hoa_hoe"), M("dong_bong"), M("trang_nga"), sigma=0.8, nguong=0.4)
    chung.chong(a, o, (H20 - m.shape[1]) // 2, (H20 - m.shape[0]) // 2)
    # lửa ở đuôi
    for x, y in ((1, 14), (2, 15), (1, 16), (3, 16), (2, 17)):
        chung.dat(a, x, y, M("vang_hoa_hoe"))
    return chung.vien(a)


def h_lua_lan() -> np.ndarray:
    a = _moi20()
    s = hoa_van.sao(8, 3.2, 8.6)
    o = chung.moi(s.shape[1], s.shape[0])
    o[s] = M("vang_hoa_hoe")
    s2 = hoa_van.sao(8, 2.0, 5.2, xoay=-math.pi / 2 + math.pi / 8)
    o2 = chung.moi(s2.shape[1], s2.shape[0])
    o2[s2] = M("dong_bong")
    chung.chong(a, o, (H20 - s.shape[1]) // 2, (H20 - s.shape[0]) // 2)
    chung.chong(a, o2, (H20 - s2.shape[1]) // 2, (H20 - s2.shape[0]) // 2)
    a[chung.hinh_tron_mask(H20, H20, 10, 10, 1.8)] = M("trang_nga")
    # tàn lửa lan ra 4 góc
    for x, y in ((1, 1), (18, 2), (2, 18), (18, 18)):
        chung.dat(a, x, y, M("vang_hoa_hoe"))
    return chung.vien(a)


def h_trong_dong() -> np.ndarray:
    """Mặt trống đồng nhìn thẳng: vành, vòng hoa văn, sao 14 cánh giữa."""
    a = _moi20()
    c = 10.0
    mat = chung.hinh_tron_mask(H20, H20, c, c, 9.2)
    chung.to_khoi(a, mat, M("dong_toi"), M("dong_xin"), M("dong_sang"), sigma=1.6, nguong=0.4)
    yy, xx = np.mgrid[0:H20, 0:H20]
    d = np.hypot(xx + 0.5 - c, yy + 0.5 - c)
    a[(d > 6.8) & (d <= 7.6)] = M("dong_toi")
    goc = np.arctan2(yy + 0.5 - c, xx + 0.5 - c)
    a[(d > 7.6) & (d <= 8.8) & (np.abs(((goc / (2 * math.pi) * 18) % 1.0) - 0.5) < 0.2)] = M("dong_bong")
    s = hoa_van.sao(14, 1.6, 6.2)
    o = chung.moi(s.shape[1], s.shape[0])
    o[s] = M("dong_bong")
    chung.chong(a, o, int(c - s.shape[1] / 2 + 0.5), int(c - s.shape[0] / 2 + 0.5))
    a[chung.hinh_tron_mask(H20, H20, c, c, 1.3)] = M("trang_nga")
    return chung.vien(a)


def h_vay_rong() -> np.ndarray:
    """Vảy Rồng Mẹ (Long Nữ): cụm 7 vảy xếp lớp (mép tự do tròn chĩa xuống, viền trắng ngà) đặt THẲNG lên nền vàng
    hoa hòe của Thần khí (06 §4.6) — không khiên nền, cụm gọn trong elip 7 × 8 nên vòng vàng quanh và giữa vảy luôn thấy."""
    a = _moi20()
    yy, xx = np.mgrid[0:H20, 0:H20]
    cum = chung.elip(H20, H20, 10.0, 10.0, 7.4, 8.4)
    hang = ((5.2, (7.0, 13.0)), (9.6, (4.0, 10.0, 16.0)), (14.0, (7.0, 13.0)))
    # vẽ hàng dưới trước: vảy hàng trên đè lên gốc vảy hàng dưới, mép tự do (dưới) của mọi vảy đều lộ
    for y, xs in reversed(hang):
        for x in xs:
            m = chung.hinh_tron_mask(H20, H20, x, y, 3.5) & cum
            d = np.hypot(xx + 0.5 - x, yy + 0.5 - y)
            a[m] = M("ngoc")
            a[m & (d < 2.0) & (xx + 0.5 < x) & (yy + 0.5 < y)] = M("bot")        # sáng trên-trái
            a[m & (d >= 2.6) & (yy + 0.5 > y + 0.4)] = M("trang_nga")              # mép tự do
            a[m & (d >= 2.6) & (yy + 0.5 <= y + 0.4) & (xx + 0.5 > x)] = M("bien")  # bóng phải
    return chung.vien(a)


def icon_hoi_mau() -> np.ndarray:
    """Thẻ hồi máu (Miếu): trái tim đỏ son có vệt sáng trên nền giấy điệp, viền đồng."""
    nen = _nen_tron("tr", "thuong")
    a = _moi20()
    tim = chung.hinh_tron_mask(H20, H20, 6.4, 7.4, 4.4) | chung.hinh_tron_mask(H20, H20, 13.6, 7.4, 4.4)
    tim |= chung.da_giac_mask(H20, H20, [(2.2, 9.0), (10.0, 18.4), (17.8, 9.0), (10.0, 6.0)])
    chung.to_khoi(a, tim, M("nhua_cay"), M("do_son"), M("san_ho"), sigma=1.4, nguong=0.35)
    # không vẽ dấu thập (tránh giống biểu tượng Chữ thập đỏ): chỉ vệt sáng + ba tia hồi sinh nhỏ phía trên
    for x, y in ((5, 6), (6, 5), (5, 7)):
        chung.dat(a, x, y, M("trang_nga"))
    return _dat_hinh(nen, chung.vien(a))


HINH: dict[str, Callable[[], np.ndarray]] = {
    "kim_da_tia": h_da_tia, "kim_ban_cheo": h_ban_cheo, "kim_ban_nguoc": h_ban_nguoc,
    "kim_xuyen_giap": h_xuyen_giap, "kim_lien_xa": h_lien_xa,
    "thuy_song_cham": h_song_cham, "thuy_ne_don": h_ne_don, "thuy_nay_tuong": h_nay_tuong,
    "thuy_ran_nuoc": h_ran_nuoc, "thuy_nuoc_xoay": h_nuoc_xoay,
    "hoa_lua_thieu": h_lua_thieu, "hoa_hoa_khi": h_hoa_khi, "hoa_sat_nung": h_sat_nung,
    "hoa_chim_lac": h_chim_lac, "hoa_lua_lan": h_lua_lan,
    "tk_trong_dong": h_trong_dong, "tk_vay_rong": h_vay_rong,
}


def _hanh(id_: str) -> str:
    return id_.split("_")[0]


def icon(id_: str) -> np.ndarray:
    return _dat_hinh(_nen_tron(_hanh(id_), BAC[id_]), HINH[id_]())


def tao_bieu_tuong_ky_nang() -> tuple[np.ndarray, dict]:
    o = []
    da_ve = []
    for i, id_ in enumerate(THU_TU):
        if id_ in HINH:
            o.append(icon(id_))
            da_ve.append(id_)
        else:
            o.append(chung.moi(S, S))
    to = chung.luoi(o, 8)
    info = {
        "khung": [S, S], "cot": 8, "hang": 5,
        "chi_so": {id_: i for i, id_ in enumerate(THU_TU)},
        "da_ve": da_ve,
        "bac": {k: BAC[k] for k in da_ve},
        "ghi_chu": "ô i ở (i % 8, i // 8) × 32 px. M1: 15 kỹ năng Kim/Thủy/Hỏa + Thần khí tk_trong_dong, tk_vay_rong; "
                   "ô khác trong suốt (M2 vẽ). Viền ô đã theo bậc (Thường đồng / Quý xanh ngọc / Thần vàng)",
    }
    return to, info


# =============================================================================================
# Biểu tượng hành 12 × 12
# =============================================================================================
def _hanh_kim() -> np.ndarray:
    a = chung.moi(12, 12)
    m = chung.hinh_tron_mask(12, 12, 6, 6, 4.6) & ~chung.hinh_tron_mask(12, 12, 6, 6, 2.3)
    chung.to_khoi(a, m, M("xam_toi"), M("xam_sang"), M("trang_nga"), sigma=0.8, nguong=0.3)
    return chung.vien(a)


def _hanh_thuy() -> np.ndarray:
    a = chung.moi(12, 12)
    diem = []
    for i in range(30):
        t = i / 29
        g = math.pi * 0.1 + t * math.pi * 2.2
        r = 4.2 * (1 - t) + 0.6
        diem.append((6.4 + r * math.cos(g), 5.4 + r * math.sin(g)))
    a[chung.doan_day_mask(12, 12, diem, 1.6)] = M("bot")
    a[chung.doan_day_mask(12, 12, [(1, 9.6), (4, 8.6), (7, 9.6), (11, 8.6)], 1.6)] = M("ngoc")
    return chung.vien(a)


def _hanh_moc() -> np.ndarray:
    a = chung.moi(12, 12)
    la = chung.elip(12, 12, 6.0, 6.0, 4.8, 2.6, -math.pi / 4)
    chung.to_khoi(a, la, M("reu"), M("la"), M("dong_bong"), sigma=0.8, nguong=0.35)
    chung.duong(a, 3, 9, 8, 4, M("reu"))
    return chung.vien(a)


def _hanh_hoa() -> np.ndarray:
    a = chung.moi(12, 12)
    _lua(a, 6.0, 11.0, 10.0, ngon=3, mau=("do_son", "vang_hoa_hoe", "dong_bong"))
    return chung.vien(a)


def _hanh_tho() -> np.ndarray:
    a = chung.moi(12, 12)
    nui = chung.da_giac_mask(12, 12, [(0.8, 10.6), (4.6, 3.0), (6.6, 6.2), (8.0, 4.4), (11.2, 10.6)])
    chung.to_khoi(a, nui, M("dong_toi"), M("dong_xin"), M("dong_sang"), sigma=0.8, nguong=0.3)
    return chung.vien(a)


HANH = ["kim", "thuy", "moc", "hoa", "tho"]


def tao_bieu_tuong_hanh() -> np.ndarray:
    return chung.luoi([_hanh_kim(), _hanh_thuy(), _hanh_moc(), _hanh_hoa(), _hanh_tho()], 5)


# =============================================================================================
# Tiền 12 × 12, HUD 16 × 16, nút nhỏ 16 × 16
# =============================================================================================
def _vo_so_12() -> np.ndarray:
    a = chung.moi(12, 12)
    m = chung.elip(12, 12, 6.0, 6.0, 3.7, 4.9)
    chung.to_khoi(a, m, M("cat_toi"), M("giay_diep"), M("trang_nga"), sigma=0.9, nguong=0.3)
    for y in range(3, 9):
        chung.dat(a, 6, y, O)
    for y in (3, 5, 7):
        chung.dat(a, 5, y, M("dong_xin"))
    for y in (4, 6, 8):
        chung.dat(a, 7, y, M("dong_xin"))
    chung.dat(a, 4, 3, M("trang_nga"))
    return chung.vien(a)


def _ngoc_trai_12() -> np.ndarray:
    a = chung.moi(12, 12)
    m = chung.hinh_tron_mask(12, 12, 6, 6, 4.4)
    chung.to_khoi(a, m, M("suong"), M("bot"), M("trang_nga"), sigma=1.0, nguong=0.3)
    chung.dat(a, 4, 4, M("trang_nga"))
    chung.dat(a, 4, 5, M("trang_nga"))
    return chung.vien(a)


_RONG_NHO = [
    "................",
    "..G.............",
    "...GS...........",
    "....SS..........",
    "..TTNNNN........",
    ".TWNNNNNNN......",
    "TTWNNNYoNNNNN...",
    ".TWNNNNNNNNNNNN.",
    "TTWNNNNNNNBBBBB.",
    ".TWBNNNNBTT.....",
    "TTWBBNNBBNNNNB..",
    ".TWBBBBBBBBBB...",
    "..TWBB..........",
    "...TT...........",
    "................",
    "................",
]


def _rong_nho() -> np.ndarray:
    """Đầu rồng nước nhỏ nhìn nghiêng (sừng đồng, bờm bọt, miệng hé) — cạnh chữ '×2' khi Long Khí đầy."""
    a = chung.moi(16, 16)
    chung.ve_ascii(a, 0, 1, _RONG_NHO, {"G": M("dong_bong"), "S": M("dong_sang"), "T": M("trang_nga"),
                                       "W": M("bot"), "N": M("ngoc"), "B": M("bien"),
                                       "Y": M("vang_hoa_hoe"), "o": O})
    return chung.vien(a)


def _chuong_1() -> np.ndarray:
    """Chương 1 Biển Đông: mặt trời đồng trên ba lớp sóng."""
    a = chung.moi(16, 16)
    a[chung.hinh_tron_mask(16, 16, 8, 6, 3.6)] = M("vang_hoa_hoe")
    a[chung.hinh_tron_mask(16, 16, 7.2, 5.2, 1.6)] = M("dong_bong")
    for y0, mau in ((8.6, "bot"), (11.0, "ngoc"), (13.4, "bien")):
        diem = [(x, y0 + 1.0 * math.sin(x * 1.1)) for x in np.linspace(1, 15, 30)]
        a[chung.doan_day_mask(16, 16, diem, 2.0)] = M(mau)
    return chung.vien(a)


def _nut_nen() -> np.ndarray:
    a = chung.moi(16, 16)
    m = chung.hinh_tron_mask(16, 16, 8, 8, 7.4)
    chung.to_khoi(a, m, M("dong_toi"), M("dong_xin"), M("dong_sang"), sigma=1.2, nguong=0.35)
    a[chung.hinh_tron_mask(16, 16, 8, 8, 5.6)] = M("den_than")
    return a


def _nut(ve: Callable[[np.ndarray], None]) -> np.ndarray:
    a = _nut_nen()
    ve(a)
    return chung.vien(a)


def _ve_banh_rang(a: np.ndarray) -> None:
    m = chung.hinh_tron_mask(16, 16, 8, 8, 3.6)
    yy, xx = np.mgrid[0:16, 0:16]
    g = np.arctan2(yy + 0.5 - 8, xx + 0.5 - 8)
    d = np.hypot(xx + 0.5 - 8, yy + 0.5 - 8)
    m |= (d <= 4.8) & (np.abs(((g / (2 * math.pi) * 8) % 1.0) - 0.5) < 0.22)
    m &= ~chung.hinh_tron_mask(16, 16, 8, 8, 1.4)
    a[m] = M("dong_bong")


def _ve_ba_vach(a: np.ndarray) -> None:
    for y in (5, 8, 11):
        a[y, 5:11] = M("dong_bong")


def _ve_quay_lai(a: np.ndarray) -> None:
    for i in range(4):
        chung.dat(a, 5 + i, 8 - i, M("dong_bong"))
        chung.dat(a, 5 + i, 8 + i, M("dong_bong"))
    a[8, 5:12] = M("dong_bong")


def _ve_dong(a: np.ndarray) -> None:
    for i in range(6):
        chung.dat(a, 5 + i, 5 + i, M("dong_bong"))
        chung.dat(a, 10 - i, 5 + i, M("dong_bong"))


def _cham_do() -> np.ndarray:
    a = chung.moi(16, 16)
    m = chung.hinh_tron_mask(16, 16, 8, 8, 3.4)
    chung.to_khoi(a, m, M("nhua_cay"), M("do_son"), M("san_ho"), sigma=0.8, nguong=0.3)
    return chung.vien(a, M("trang_nga"))


def tao_nut_nho() -> np.ndarray:
    return chung.luoi([_nut(_ve_banh_rang), _nut(_ve_ba_vach), _nut(_ve_quay_lai), _nut(_ve_dong), _cham_do()], 5)


def sinh() -> list[tuple]:
    muc = []
    to, info = tao_bieu_tuong_ky_nang()
    chung.luu(to, "ui/bieu_tuong_ky_nang.png")
    chung.dang_ky("ui/bieu_tuong_ky_nang.png", **info)
    # chỉ hiện 2 hàng đầu + hàng 5 (ô đã vẽ) trong tờ xem
    xem = np.concatenate([to[0:96], to[128:160]], axis=0)
    muc.append(("bieu_tuong_ky_nang.png (hàng 0, 1, 2, 4)", xem, 3))
    muc.append(("cỡ thật", xem, 1))
    h = tao_bieu_tuong_hanh()
    chung.luu(h, "ui/bieu_tuong_hanh.png")
    chung.dang_ky("ui/bieu_tuong_hanh.png", khung=[12, 12], cot=5, hang=1, thu_tu=HANH,
                  ghi_chu="góc thẻ kỹ năng (05 §4.5); ô i = hành thu_tu[i]")
    muc.append(("bieu_tuong_hanh.png", h, 6))
    t = chung.luoi([_vo_so_12(), _ngoc_trai_12()], 2)
    chung.luu(t, "ui/tien.png")
    chung.dang_ky("ui/tien.png", khung=[12, 12], cot=2, hang=1, thu_tu=["vo_so", "ngoc_trai"],
                  ghi_chu="HUD góc phải: vỏ sò trong lượt (05 §3)")
    muc.append(("tien.png", t, 6))
    hd = chung.luoi([_rong_nho(), _chuong_1()], 2)
    chung.luu(hd, "ui/hud.png")
    chung.dang_ky("ui/hud.png", khung=[16, 16], cot=2, hang=1, thu_tu=["rong_nho", "chuong_1"],
                  ghi_chu="rong_nho: cạnh chữ '×2' khi Long Khí đầy; chuong_1: cạnh 'Phòng 7/20' (05 §3). Thanh máu/Long Khí vẽ bằng code")
    muc.append(("hud.png", hd, 6))
    nn = tao_nut_nho()
    chung.luu(nn, "ui/nut_nho.png")
    chung.dang_ky("ui/nut_nho.png", khung=[16, 16], cot=5, hang=1,
                  thu_tu=["banh_rang", "ba_vach", "quay_lai", "dong", "cham_do"],
                  ghi_chu="vùng chạm 36 × 36 quanh nút (05 §3); chấm đỏ đặt góc trên-phải nút khác")
    muc.append(("nut_nho.png", nn, 6))
    return muc
