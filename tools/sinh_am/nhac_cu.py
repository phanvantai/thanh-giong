# -*- coding: utf-8 -*-
"""Nhạc cụ tổng hợp (06 §7.1). Mỗi hàm trả một nốt (mảng numpy) bắt đầu ở mẫu 0.

Tham số chung: `luc` (lực đánh 0–1, nhân biên độ). Hàm có nhiễu nhận `rng` để tất định.
Danh sách: dan_bau, sao_truc, trong_dong, cong, chieng_muong, dan_da, trong_com, mo, phach, tu_va,
day_gay (dây gảy Karplus–Strong — làm bè trầm kiểu đàn đáy và tiếng nỏ), chuong (chuông nhỏ), song_nen.
"""

from __future__ import annotations

import math

import numpy as np

from chung import (SR, bao_adsr, bao_nha, bao_tat, duong_cong, hz, loc_cao, loc_dai, loc_thap, nhieu,
                   nhieu_tuan_hoan, pha_tu_tan_so, rang_cua_bl, so_mau, thoi_gian)


# ---------------------------------------------------------------------------
# Đàn bầu — chữ ký âm thanh
# ---------------------------------------------------------------------------
def dan_bau(not_nhac, dai: float, luc: float = 1.0, truot: list[tuple[float, float]] | None = None,
            rung: bool = True, tat: float = 1.2, ngan: float = 0.6, rng: np.random.Generator | None = None) -> np.ndarray:
    """Đàn bầu: sin + bội 2 (0,4) + bội 3 (0,15).
    `dai`: thời gian giữ nốt (giây); sau đó ngân thêm `ngan` s rồi tắt.
    `truot`: đường cong cao độ [(giây, nửa cung lệch), ...] — nhấn nhá, luyến (thường trong ±2 nửa cung).
    `rung`: rung 5,5 Hz ±15 cent, bắt đầu sau 0,15 s (tăng dần trong 0,1 s).
    `tat`: hằng số tắt (06: tắt chậm 1,2 s)."""
    n = so_mau(dai + ngan)
    t = thoi_gian(n)
    lech = duong_cong(n, truot) if truot else np.zeros(n)
    if rung:
        do_sau = np.clip((t - 0.15) / 0.1, 0.0, 1.0) * 0.15  # 15 cent = 0,15 nửa cung
        lech = lech + do_sau * np.sin(2 * math.pi * 5.5 * t)
    f = hz(not_nhac) * 2.0 ** (lech / 12.0)
    pha = pha_tu_tan_so(f)
    # Bội cao tắt nhanh hơn bội gốc (dây được gảy rồi "hát" bằng bồi âm)
    s = (np.sin(pha)
         + 0.4 * np.sin(2 * pha) * np.exp(-t / (tat * 0.7))
         + 0.15 * np.sin(3 * pha) * np.exp(-t / (tat * 0.45)))
    bao = bao_tat(n, 0.006, tat)
    # Giữ nốt tới `dai`, sau đó tắt nhanh hơn trong phần ngân (tay chặn dây)
    bao *= np.where(t > dai, np.exp(-(t - dai) / max(ngan * 0.35, 0.02)), 1.0)
    bao *= bao_nha(n, 0.02)
    ra = s * bao
    # Tiếng gảy: nhiễu rất ngắn lọc cao
    r = rng if rng is not None else np.random.default_rng(int(hz(not_nhac)))
    k = min(n, so_mau(0.012))
    ra[:k] += 0.25 * loc_cao(nhieu(k, r), 2500.0) * np.linspace(1.0, 0.0, k)
    return luc * ra / 1.55


# ---------------------------------------------------------------------------
# Sáo trúc
# ---------------------------------------------------------------------------
def sao_truc(not_nhac, dai: float, luc: float = 1.0, rng: np.random.Generator | None = None,
             truot: list[tuple[float, float]] | None = None, hoi: float = 0.12, nha: float = 0.08) -> np.ndarray:
    """Sáo trúc: sin (+ bội 2 nhỏ) + nhiễu hơi lọc dải quanh nốt; rung 5 Hz; tấn công 40 ms."""
    r = rng if rng is not None else np.random.default_rng(7)
    n = so_mau(dai + nha)
    t = thoi_gian(n)
    lech = duong_cong(n, truot) if truot else np.zeros(n)
    do_sau = np.clip((t - 0.2) / 0.25, 0.0, 1.0) * 0.2
    lech = lech + do_sau * np.sin(2 * math.pi * 5.0 * t)
    f0 = hz(not_nhac)
    f = f0 * 2.0 ** (lech / 12.0)
    pha = pha_tu_tan_so(f)
    am = np.sin(pha) + 0.12 * np.sin(2 * pha) + 0.04 * np.sin(3 * pha)
    am *= 1.0 + 0.04 * np.sin(2 * math.pi * 5.0 * t + 1.0)  # rung biên độ theo hơi
    hoi_tho = loc_dai(nhieu(n, r), f0 * 0.8, min(f0 * 1.3, SR * 0.45), 2)
    hoi_tho /= np.max(np.abs(hoi_tho)) + 1e-9
    bao = bao_adsr(n, 0.04, 0.12, 0.85, nha)
    # tiếng "phù" đầu nốt
    k = min(n, so_mau(0.05))
    dau = np.zeros(n)
    dau[:k] = np.hanning(2 * k)[:k][::-1] * np.hanning(2 * k)[:k]
    ra = bao * (am + hoi * hoi_tho) + 0.15 * dau * hoi_tho
    return luc * ra / 1.2


# ---------------------------------------------------------------------------
# Trống đồng
# ---------------------------------------------------------------------------
def trong_dong(luc: float = 1.0, f0: float = 70.0, kim_loai: float = 1.0, f_kl: float = 310.0,
               rng: np.random.Generator | None = None, tat: float = 0.6) -> np.ndarray:
    """Trống đồng: sin 60–80 Hz giảm cao độ 20% trong 0,3 s, tắt 0,6 s
    + vệt kim loại không điều hòa (4 sin tỉ lệ 1 : 2,76 : 5,4 : 8,9) tắt 0,4 s."""
    r = rng if rng is not None else np.random.default_rng(11)
    n = so_mau(tat * 4.0)
    t = thoi_gian(n)
    f = f0 * (0.8 + 0.2 * np.exp(-t / 0.1))  # tụt 20% trong ~0,3 s
    than = np.sin(pha_tu_tan_so(f)) * bao_tat(n, 0.002, tat)
    kl = np.zeros(n)
    for ti_le, bien, tat_rieng in ((1.0, 1.0, 0.4), (2.76, 0.6, 0.3), (5.4, 0.35, 0.2), (8.9, 0.2, 0.12)):
        kl += bien * np.sin(2 * math.pi * f_kl * ti_le * t + ti_le) * np.exp(-t / tat_rieng)
    kl *= bao_tat(n, 0.001, 10.0)
    k = so_mau(0.02)
    go = np.zeros(n)
    go[:k] = loc_thap(nhieu(k, r), 3000.0) * np.linspace(1.0, 0.0, k)
    ra = than + 0.22 * kim_loai * kl + 0.35 * go
    return luc * ra * bao_nha(n, 0.03) / 1.3


# ---------------------------------------------------------------------------
# Cồng chiêng
# ---------------------------------------------------------------------------
def cong(f: float = 150.0, luc: float = 1.0, ngan: float = 2.5, rng: np.random.Generator | None = None) -> np.ndarray:
    """Cồng: FM tỉ lệ 1 : 1,4, chỉ số điều chế giảm dần, ngân 2–3 s. Hai sóng mang lệch nhẹ tạo tiếng "ngân" đập."""
    r = rng if rng is not None else np.random.default_rng(13)
    n = so_mau(ngan * 1.25)
    t = thoi_gian(n)
    chi_so = 0.4 + 3.0 * np.exp(-t / 0.35)
    ra = np.zeros(n)
    for lech, bien in ((1.0, 1.0), (1.004, 0.6)):
        fm = np.sin(2 * math.pi * f * lech * 1.4 * t)
        ra += bien * np.sin(2 * math.pi * f * lech * t + chi_so * fm)
    # tiếng "ừm" trầm nhô lên sau khi đánh (đặc trưng cồng có núm)
    ra += 0.3 * np.sin(2 * math.pi * f * 0.5 * t) * (1 - np.exp(-t / 0.15))
    k = so_mau(0.015)
    go = np.zeros(n)
    go[:k] = loc_dai(nhieu(k, r), 400.0, 2500.0) * np.linspace(1.0, 0.0, k)
    bao = bao_tat(n, 0.004, ngan / 2.3)
    return luc * (ra * bao + 0.3 * go) * bao_nha(n, ngan * 0.25) / 1.9


def chieng_muong(bac: int = 0, luc: float = 1.0, rng: np.random.Generator | None = None,
                 quang8: int = 0) -> np.ndarray:
    """Chiêng Mường — bộ 6 chiếc (bac 0–5, trầm → cao): FM tỉ lệ 1 : 1,5 + vệt kim loại, có núm nên tắt 0,8–1,2 s.
    Cao độ theo ngũ cung của cả bộ (C D F G A): A2 C3 D3 F3 G3 A3 (bậc 3 là F3 chứ không E3 — E ngoài thang).
    `quang8`: dời quãng 8 (1 = bộ chiêng nhỏ cao hơn 1 quãng 8 — lớp đỡ cho loa điện thoại cắt dưới ~400 Hz)."""
    cao_do = [110.0, 131.0, 147.0, 174.6, 196.0, 220.0]  # ≈ A2 C3 D3 F3 G3 A3
    f = cao_do[int(bac) % 6] * 2.0 ** int(quang8)
    r = rng if rng is not None else np.random.default_rng(17 + bac)
    tat = 1.2 - 0.08 * bac
    n = so_mau(tat * 3.0)
    t = thoi_gian(n)
    chi_so = 0.3 + 2.2 * np.exp(-t / 0.2)
    ra = np.sin(2 * math.pi * f * t + chi_so * np.sin(2 * math.pi * f * 1.5 * t))
    kl = sum(b * np.sin(2 * math.pi * f * k * t) * np.exp(-t / 0.15) for k, b in ((2.76, 0.4), (5.4, 0.2)))
    k = so_mau(0.01)
    go = np.zeros(n)
    go[:k] = loc_dai(nhieu(k, r), 500.0, 3000.0) * np.linspace(1.0, 0.0, k)
    return luc * ((ra + 0.5 * kl) * bao_tat(n, 0.003, tat / 2.0) + 0.3 * go) * bao_nha(n, 0.03) / 1.5


# ---------------------------------------------------------------------------
# Đàn đá, chuông
# ---------------------------------------------------------------------------
def dan_da(not_nhac, luc: float = 1.0) -> np.ndarray:
    """Đàn đá: sin + bội 4, tắt nhanh 0,25 s — âm sắc "cổ xưa" điểm xuyết."""
    f = hz(not_nhac)
    n = so_mau(1.0)
    t = thoi_gian(n)
    ra = np.sin(2 * math.pi * f * t) + 0.35 * np.sin(2 * math.pi * 4 * f * t) * np.exp(-t / 0.08)
    return luc * ra * bao_tat(n, 0.0015, 0.25) / 1.2


def chuong(f: float, luc: float = 1.0, tat: float = 0.8) -> np.ndarray:
    """Chuông nhỏ đồng: các bội không điều hòa 1 : 2,0 : 3,0 : 4,2 : 5,4 tắt dần (bội cao tắt nhanh)."""
    n = so_mau(tat * 4.0)
    t = thoi_gian(n)
    ra = np.zeros(n)
    for ti_le, bien, tl in ((1.0, 1.0, 1.0), (2.0, 0.5, 0.6), (3.0, 0.25, 0.4), (4.2, 0.2, 0.25), (5.4, 0.12, 0.15)):
        if f * ti_le < SR * 0.45:
            ra += bien * np.sin(2 * math.pi * f * ti_le * t) * np.exp(-t / (tat * tl))
    return luc * ra * bao_tat(n, 0.001, 10.0) * bao_nha(n, 0.02) / 1.6


# ---------------------------------------------------------------------------
# Gõ gỗ/tre: trống cơm, mõ, phách
# ---------------------------------------------------------------------------
def trong_com(cao: bool = True, luc: float = 1.0, rng: np.random.Generator | None = None, than_bien: float = 1.0,
              go_bien: float = 0.6) -> np.ndarray:
    """Trống cơm (hai mặt: "tình" cao, "tùng" trầm): sin ngắn trượt xuống + nhiễu lọc.
    `than_bien`/`go_bien`: biên độ phần thân (sin) / phần gõ (nhiễu 0,3–2,2 kHz) — vỗ "tình" giòn hơn khi gõ nhiều hơn."""
    r = rng if rng is not None else np.random.default_rng(19)
    f0 = 240.0 if cao else 150.0
    tat = 0.09 if cao else 0.16
    n = so_mau(tat * 5)
    t = thoi_gian(n)
    f = f0 * (1.0 + 0.5 * np.exp(-t / 0.012))
    than = np.sin(pha_tu_tan_so(f)) * bao_tat(n, 0.001, tat)
    nh = loc_dai(nhieu(n, r), 300.0, 2200.0) * bao_tat(n, 0.0005, 0.025)
    return luc * (than_bien * than + go_bien * nh) * bao_nha(n, 0.01) / 1.3


def mo(f: float = 820.0, luc: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Mõ gỗ: hai cộng hưởng gần nhau (f, 2,63 f) tắt rất nhanh + tiếng gõ."""
    r = rng if rng is not None else np.random.default_rng(23)
    n = so_mau(0.25)
    t = thoi_gian(n)
    ra = np.sin(2 * math.pi * f * t) * np.exp(-t / 0.045) + 0.35 * np.sin(2 * math.pi * f * 2.63 * t) * np.exp(-t / 0.015)
    k = so_mau(0.004)
    ra[:k] += 0.5 * loc_cao(nhieu(k, r), 1500.0)
    return luc * ra * bao_tat(n, 0.0008, 10.0) * bao_nha(n, 0.01) / 1.3


def phach(luc: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Phách tre: nhiễu dải 2–5 kHz tắt 30 ms + sin 1,8 kHz ngắn."""
    r = rng if rng is not None else np.random.default_rng(29)
    n = so_mau(0.12)
    t = thoi_gian(n)
    nh = loc_dai(nhieu(n, r), 2000.0, 5000.0) * np.exp(-t / 0.018)
    nh /= np.max(np.abs(nh)) + 1e-9
    ra = nh + 0.5 * np.sin(2 * math.pi * 1800.0 * t) * np.exp(-t / 0.012)
    return luc * ra * bao_tat(n, 0.0005, 10.0) * bao_nha(n, 0.01) / 1.4


# ---------------------------------------------------------------------------
# Tù và
# ---------------------------------------------------------------------------
def tu_va(not_nhac, dai: float, luc: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Tù và: răng cưa lọc thông thấp, trượt lên 1 cung (2 nửa cung) ở đầu nốt."""
    r = rng if rng is not None else np.random.default_rng(31)
    n = so_mau(dai + 0.15)
    t = thoi_gian(n)
    lech = duong_cong(n, [(0.0, -2.0), (min(0.25, dai * 0.4), 0.0)])
    lech += 0.08 * np.sin(2 * math.pi * 4.5 * t) * np.clip((t - 0.3) / 0.3, 0, 1)
    f = hz(not_nhac) * 2.0 ** (lech / 12.0)
    pha = pha_tu_tan_so(f)
    s = rang_cua_bl(pha, f, 30)
    s = loc_thap(s, 900.0, 2)
    s += 0.05 * loc_dai(nhieu(n, r), 300.0, 1500.0)
    bao = bao_adsr(n, 0.08, 0.1, 0.9, 0.15)
    ra = s * bao
    return luc * ra / (np.max(np.abs(ra)) + 1e-9)


# ---------------------------------------------------------------------------
# Dây gảy (Karplus–Strong)
# ---------------------------------------------------------------------------
def day_gay(not_nhac, dai: float = 0.6, luc: float = 1.0, sang: float = 0.5,
            rng: np.random.Generator | None = None) -> np.ndarray:
    """Dây gảy Karplus–Strong: bè trầm kiểu đàn đáy, tiếng bật dây của nỏ.
    `sang` 0–1: độ sáng tiếng gảy (lọc kích thích)."""
    r = rng if rng is not None else np.random.default_rng(37)
    f = hz(not_nhac) if not isinstance(not_nhac, float) else not_nhac
    n = so_mau(dai)
    p = max(2, int(round(SR / f)))
    kich = loc_thap(nhieu(p * 2, r), 800.0 + 6000.0 * sang)[-p:]
    kich -= kich.mean()
    buf = np.zeros(n + p)
    buf[:p] = kich
    he_so = 0.996 - 0.01 * (1.0 - sang)
    # vòng lặp theo khối chu kỳ (vector hóa từng chu kỳ p mẫu)
    for i in range(p, n + p, p):
        j = min(i + p, n + p)
        a = buf[i - p:j - p]
        b = buf[i - p - 1:j - p - 1] if i - p - 1 >= 0 else np.concatenate([[0.0], buf[:j - p - 1]])
        buf[i:j] = he_so * 0.5 * (a + b[:len(a)])
    ra = buf[p:p + n]
    ra = loc_thap(ra, 2500.0 + 3000 * sang)
    ra *= bao_nha(n, 0.03)
    return luc * ra / (np.max(np.abs(ra)) + 1e-9)


# ---------------------------------------------------------------------------
# Sóng biển nền (tuần hoàn)
# ---------------------------------------------------------------------------
def song_nen(n: int, rng: np.random.Generator, chu_ky_mau: float, sau: float = 0.7) -> np.ndarray:
    """Tiếng sóng nền dài đúng n mẫu, **tuần hoàn** (dùng cho nhạc lặp): nhiễu trầm tuần hoàn × đường bao sóng vỗ
    có chu kỳ `chu_ky_mau` mẫu (n / chu_ky_mau phải là số nguyên để nối đuôi–đầu không tách)."""
    tram = nhieu_tuan_hoan(n, rng, 120.0, 900.0, doc=-3.0)
    bot = nhieu_tuan_hoan(n, rng, 1500.0, 6000.0, doc=-4.0)
    t = np.arange(n) / chu_ky_mau
    vo = 0.5 - 0.5 * np.cos(2 * math.pi * t)
    vo = vo ** 1.6
    bot_bao = np.clip(np.sin(2 * math.pi * (t - 0.08)), 0, 1) ** 3
    ra = (1 - sau) * tram + sau * tram * vo + 0.25 * bot * bot_bao
    return ra / (np.max(np.abs(ra)) + 1e-9)
