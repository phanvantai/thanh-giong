# -*- coding: utf-8 -*-
"""Hiệu ứng âm thanh (06 §7.3). Mỗi hiệu ứng là một hàm `(rng) -> np.ndarray` đăng ký bằng @hieu_ung(...).

Siêu dữ liệu đi kèm (ghi vào godot/assets/am/danh_sach.json, scripts/audio.gd đọc):
- `bus`: "HieuUng" hoặc "GiaoDien" (06 §7.4)
- `toi_da`: số tiếng cùng lúc tối đa (mặc định 4; sfx_dan_dich 3)
- `dinh_db`: đỉnh chuẩn hóa (dBFS; mục tiêu hiệu ứng −3 dBFS, tiếng dày đặc để thấp hơn)
- `cach_ms`: khoảng tối thiểu giữa hai lần phát cùng id (chống chồng pha khi nhiều sự kiện cùng khung)
- `cao_do`: biên đổi cao độ ngẫu nhiên (06 §7.4: ±5%). **Ngoại lệ có chủ ý** (ghi ở `cao_do_ly_do`, in ra README):
  tiếng mang cao độ ngũ cung/nhạc cụ (chuông, cồng, chiêng, sáo, đàn bầu, trống đồng) để 0 hoặc ±2–3% — đổi ±5%
  (≈ ±0,85 nửa cung) làm lệch thang Hò–Xự–Xang–Xê–Cống và đánh nhau với nhạc nền cùng điệu; tiếng một lần, hiếm
  (Hóa Rồng, cửa mở, trùm) không cần chống lặp nên để 0.
- `nhom`: "m1" (20 hiệu ứng ưu tiên của M1), "m1_them" (cần cho nội dung M1: Cá Kiếm húc, Miếu hồi máu),
  "m2" (Ngư Tinh: chuyển pha, gầm — sinh sẵn, chấm ở M2)
- `su_kien`: sự kiện mô phỏng (hằng `Events.*` ở scripts/core/events.gd) tự phát âm này qua `AmThanh.play_sim_event(e)`;
  điều kiện là các trường phải bằng (vd. enemy_hit có crit = true → sfx_chi_mang). Âm giao diện không gắn sự kiện —
  lớp ui gọi `AmThanh.play(id)` trực tiếp.

Thêm hiệu ứng ở mốc sau: viết thêm một hàm có @hieu_ung, chạy lại tat_ca.py.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Callable

import numpy as np

import nhac_cu as nc
from chung import (SR, bao_hoa_mem, bao_nha, bao_tat, cat_lang, duong_cong, ghep, hz, loc_cao, loc_dai, loc_thap,
                   mo_dau, nhieu, pha_tu_tan_so, so_mau, svf, thoi_gian, tron)


@dataclass
class HieuUng:
    id: str
    mo_ta: str
    ham: Callable[[np.random.Generator], np.ndarray]
    bus: str = "HieuUng"
    toi_da: int = 4
    dinh_db: float = -3.0
    cach_ms: int = 0
    cao_do: float = 0.05
    nhom: str = "m1"
    lap: bool = False
    su_kien: list[tuple[str, dict]] = field(default_factory=list)  # [(loại sự kiện Events.*, điều kiện trường)]


DANH_SACH: list[HieuUng] = []


def hieu_ung(id: str, mo_ta: str, **kw):
    def boc(ham):
        DANH_SACH.append(HieuUng(id=id, mo_ta=mo_ta, ham=ham, **kw))
        return ham
    return boc


# ---------------------------------------------------------------------------
# Mảnh ghép dùng lại
# ---------------------------------------------------------------------------
def vut(rng, dai: float, f_dau: float, f_cuoi: float, q: float = 2.0, tan_cong: float = 0.01) -> np.ndarray:
    """Tiếng vút: nhiễu qua lọc dải có tần số quét (theo hàm mũ) từ f_dau → f_cuoi."""
    n = so_mau(dai)
    t = thoi_gian(n)
    fc = f_dau * (f_cuoi / f_dau) ** (t / dai)
    x = svf(nhieu(n, rng), fc, q, "dai")
    bao = np.sin(math.pi * np.clip(t / dai, 0, 1)) ** 0.7
    bao *= np.clip(t / tan_cong, 0, 1)
    return x * bao


def thich(f_dau: float, f_cuoi: float, tat: float, dai: float | None = None) -> np.ndarray:
    """Tiếng "thịch/bụp": sin trượt xuống nhanh, tắt hàm mũ."""
    d = dai if dai is not None else tat * 5
    n = so_mau(d)
    t = thoi_gian(n)
    f = f_cuoi + (f_dau - f_cuoi) * np.exp(-t / (tat * 0.35))
    return np.sin(pha_tu_tan_so(f)) * bao_tat(n, 0.001, tat)


def no(rng, dai: float, fc_dau: float, fc_cuoi: float, tat: float) -> np.ndarray:
    """Tiếng nổ: nhiễu lọc thấp với tần số cắt giảm dần + đường bao tắt."""
    n = so_mau(dai)
    t = thoi_gian(n)
    fc = fc_cuoi + (fc_dau - fc_cuoi) * np.exp(-t / (dai * 0.25))
    x = svf(nhieu(n, rng), fc, 0.7, "thap")
    return x * bao_tat(n, 0.002, tat)


def kich_hai(x: np.ndarray, do: float = 6.0, f_thap: float = 500.0, f_cao: float = 3000.0) -> np.ndarray:
    """Sinh hài cho phần trầm (bão hòa song song): méo tanh mạnh rồi chỉ giữ dải trung `f_thap`–`f_cao`.
    Trả phần hài đã chuẩn hóa đỉnh 1 để trộn thêm — tiếng "thịch" 60–120 Hz nghe được trên loa điện thoại
    (loa nhỏ cắt dưới ~300–400 Hz; tai tự "nghe ra" gốc trầm từ chuỗi hài)."""
    p = float(np.max(np.abs(x))) + 1e-9
    y = loc_dai(np.tanh(do * x / p), f_thap, f_cao)
    return y / (float(np.max(np.abs(y))) + 1e-9)


def tach(rng, f_thap: float = 800.0, f_cao: float = 3000.0, tat: float = 0.012, dai: float = 0.06) -> np.ndarray:
    """Tiếng tách/giòn dải trung (nhiễu lọc dải, tắt rất nhanh) — mép tấn công đọc được trên loa nhỏ."""
    n = so_mau(dai)
    x = loc_dai(nhieu(n, rng), f_thap, f_cao) * bao_tat(n, 0.0005, tat)
    return x / (float(np.max(np.abs(x))) + 1e-9)


def kim_loai(f: float, tat: float, ti_le=(1.0, 2.76, 5.4, 8.9), bien=(1.0, 0.6, 0.35, 0.2)) -> np.ndarray:
    n = so_mau(tat * 5)
    t = thoi_gian(n)
    ra = np.zeros(n)
    for k, (r, b) in enumerate(zip(ti_le, bien)):
        if f * r < SR * 0.45:
            ra += b * np.sin(2 * math.pi * f * r * t + k) * np.exp(-t / (tat / (1 + 0.6 * k)))
    return ra * bao_tat(n, 0.0005, 10.0)


# ---------------------------------------------------------------------------
# M1 — 20 hiệu ứng ưu tiên
# ---------------------------------------------------------------------------
@hieu_ung("sfx_lao_nem", "Vút ngắn (nhiễu dải quét xuống) — ném Lao Đồng", dinh_db=-10.0, cach_ms=40, toi_da=3,
          su_kien=[("attack_fired", {})])
def _lao_nem(rng):
    x = vut(rng, 0.14, 4200.0, 900.0, q=2.5, tan_cong=0.004)
    x /= np.max(np.abs(x)) + 1e-9
    # lá đồng rung nhẹ khi rời tay
    ding = nc.chuong(2400.0, 0.12, 0.05)
    return tron((x, 1.0), (ding, 0.08))


@hieu_ung("sfx_trung_quai", "Bịch + tách kim loại — đạn ta trúng quái", dinh_db=-6.0, cach_ms=35, toi_da=4,
          su_kien=[("enemy_hit", {})])
def _trung_quai(rng):
    # "bịch" kết thúc ở 130 Hz (không xuống 70 Hz: loa điện thoại không phát được) + hài dải trung của chính nó
    bich = thich(240.0, 130.0, 0.045, 0.25)
    nh = loc_thap(nhieu(so_mau(0.06), rng), 1800.0) * bao_tat(so_mau(0.06), 0.0005, 0.015)
    kl = kim_loai(2600.0, 0.03, (1.0, 1.43, 2.1), (1.0, 0.7, 0.4))
    return ghep((0.0, bich, 0.7), (0.0, kich_hai(bich, 5.0, 400.0, 2500.0), 0.5), (0.0, tach(rng, 900.0, 3200.0), 0.6),
                (0.0, nh, 0.4), (0.002, kl, 0.4))


@hieu_ung("sfx_chi_mang", "Keng cao — chí mạng", dinh_db=-5.0, cach_ms=50, toi_da=3, su_kien=[("enemy_hit", {"crit": True})])
def _chi_mang(rng):
    keng = kim_loai(1870.0, 0.22, (1.0, 2.32, 4.25, 6.63), (1.0, 0.55, 0.3, 0.15))
    go = loc_cao(nhieu(so_mau(0.01), rng), 3000.0) * np.linspace(1, 0, so_mau(0.01))
    bich = thich(220.0, 90.0, 0.04, 0.2)
    return ghep((0.0, keng, 1.0), (0.0, go, 0.5), (0.0, bich, 0.5))


@hieu_ung("sfx_quai_chet", "Bụp + nhiễu ngắn — hạ quái thường", dinh_db=-5.0, cach_ms=30, su_kien=[("enemy_killed", {})])
def _quai_chet(rng):
    # "bụp" kết thúc ở 140 Hz + hài dải trung + tiếng vỡ giòn 0,6–2,5 kHz (đọc được trên loa nhỏ)
    bup = thich(320.0, 140.0, 0.06, 0.4)
    nh = no(rng, 0.22, 3500.0, 600.0, 0.06)
    nh /= np.max(np.abs(nh)) + 1e-9
    vo = tach(rng, 600.0, 2500.0, 0.025, 0.12)
    return ghep((0.0, bup, 0.65), (0.0, kich_hai(bup, 6.0, 400.0, 2500.0), 0.6), (0.0, vo, 0.6), (0.0, nh, 0.55))


@hieu_ung("sfx_trum_chet", "Nổ lớn + cồng ngân — hạ trùm phụ (Thuồng Luồng) / trùm", dinh_db=-3.0, toi_da=1, cao_do=0.0,
          su_kien=[("enemy_killed", {"boss": True})])
def _trum_chet(rng):
    # (định nghĩa trước sfx_tinh_anh_chet: luật boss=true đứng trước luật elite=true trong bảng sự kiện)
    nh = no(rng, 1.6, 4500.0, 300.0, 0.45)
    nh /= np.max(np.abs(nh)) + 1e-9
    tram = thich(130.0, 50.0, 0.3, 1.5)
    cong = nc.cong(196.0, 1.0, 3.6, rng)
    cong2 = nc.cong(294.0, 0.6, 3.0, rng)
    cong_tram = nc.cong(98.0, 0.6, 3.6, rng)
    return ghep((0.0, nh, 0.75), (0.0, tram, 0.8), (0.0, kich_hai(tram, 6.0, 400.0, 2500.0), 0.35),
                (0.0, tach(rng, 600.0, 2500.0, 0.04, 0.2), 0.4),
                (0.25, cong, 0.8), (0.25, cong2, 0.4), (0.25, cong_tram, 0.4))


@hieu_ung("sfx_tinh_anh_chet", "Nổ lớn + chuông nhỏ — hạ Tinh Anh", dinh_db=-3.0, toi_da=2,
          su_kien=[("enemy_killed", {"elite": True})])
def _tinh_anh_chet(rng):
    nh = no(rng, 1.1, 5000.0, 400.0, 0.28)
    nh /= np.max(np.abs(nh)) + 1e-9
    tram = thich(150.0, 60.0, 0.18, 0.9)
    chuong = nc.chuong(hz("C6"), 1.0, 0.5)
    chuong2 = nc.chuong(hz("G6"), 1.0, 0.4)
    return ghep((0.0, nh, 0.8), (0.0, tram, 0.8), (0.0, kich_hai(tram, 6.0, 400.0, 2500.0), 0.35),
                (0.0, tach(rng, 700.0, 3000.0, 0.03, 0.15), 0.4), (0.06, chuong, 0.4), (0.16, chuong2, 0.3))


@hieu_ung("sfx_nguoi_trung", "Thịch trầm + đàn bầu trượt xuống ngắn — Long Quân trúng đòn", dinh_db=-3.0, toi_da=2,
          cach_ms=80, cao_do=0.02, su_kien=[("player_hit", {})])
def _nguoi_trung(rng):
    th = thich(160.0, 80.0, 0.1, 0.5)
    bau = nc.dan_bau("G4", 0.22, 1.0, truot=[(0.0, 0.0), (0.04, 0.6), (0.24, -4.0)], rung=False, tat=0.3, ngan=0.12,
                     rng=rng)
    bau = bao_hoa_mem(bau * 1.4, 1.2)
    nh = loc_dai(nhieu(so_mau(0.08), rng), 300.0, 2000.0) * bao_tat(so_mau(0.08), 0.0005, 0.02)
    return ghep((0.0, th, 0.8), (0.0, kich_hai(th, 5.0, 400.0, 2500.0), 0.35), (0.0, nh, 0.6), (0.015, bau, 0.8))


@hieu_ung("sfx_ne", "Xẹt cao, rất ngắn — né sát (\"Né!\")", dinh_db=-10.0, cach_ms=60, toi_da=2, su_kien=[("near_miss", {})])
def _ne(rng):
    # quét 3 → 6 kHz (không lên 9 kHz: phát dày trong đoạn nhiều đạn sẽ thành tiếng xì chói trên loa điện thoại)
    x = vut(rng, 0.085, 3000.0, 6000.0, q=1.6, tan_cong=0.003)
    x = loc_thap(x, 7000.0)
    x /= np.max(np.abs(x)) + 1e-9
    n = so_mau(0.07)
    t = thoi_gian(n)
    chirp = np.sin(pha_tu_tan_so(1800.0 * (2.0 ** (t / 0.07)))) * bao_tat(n, 0.002, 0.03)
    return tron((x, 1.0), (chirp, 0.3))


@hieu_ung("sfx_hoa_rong", "Gầm: đàn bầu trượt xuống + sóng ào — kích hoạt Hóa Rồng", dinh_db=-3.0, toi_da=1, cao_do=0.0,
          su_kien=[("dragon_started", {})])
def _hoa_rong(rng):
    dai = 1.5
    # đàn bầu trầm: hất lên rồi trượt xuống sâu, rung mạnh — "tiếng rồng"
    bau1 = nc.dan_bau("A3", dai, 1.0, truot=[(0.0, -2.0), (0.12, 3.0), (0.5, 2.0), (1.4, -7.0)], rung=True,
                      tat=1.6, ngan=0.4, rng=rng)
    bau2 = nc.dan_bau("A2", dai, 1.0, truot=[(0.0, -2.0), (0.12, 3.0), (0.5, 2.0), (1.4, -7.0)], rung=True,
                      tat=1.6, ngan=0.4, rng=rng)
    gam = bao_hoa_mem((bau1 + 0.8 * bau2) * 1.8, 2.0)
    n = so_mau(2.0)
    t = thoi_gian(n)
    fc = 300.0 + 3200.0 * np.exp(-((t - 0.55) / 0.35) ** 2)  # sóng dâng rồi rút
    song = svf(nhieu(n, rng), fc, 0.8, "thap")
    song *= np.clip(t / 0.25, 0, 1) * np.exp(-np.maximum(t - 0.6, 0) / 0.5)
    song = song / (np.max(np.abs(song)) + 1e-9)
    trong = nc.trong_dong(1.0, 62.0, 2.0, rng=rng)
    # hài dải trung của tiếng gầm: giữ "tiếng rồng" trên loa điện thoại (gốc A2/A3 = 110/220 Hz bị loa nhỏ cắt)
    return ghep((0.0, trong, 0.7), (0.02, gam, 0.75), (0.02, kich_hai(gam, 3.0, 450.0, 3000.0), 0.6),
                (0.0, tach(rng, 600.0, 2500.0, 0.03, 0.15), 0.35), (0.0, song, 0.7))


@hieu_ung("sfx_hoa_rong_ket", "Sóng vỡ — hết Hóa Rồng", dinh_db=-4.0, toi_da=1, su_kien=[("dragon_ended", {})])
def _hoa_rong_ket(rng):
    n = so_mau(1.3)
    t = thoi_gian(n)
    fc = 350.0 + 5500.0 * np.exp(-t / 0.25)
    x = svf(nhieu(n, rng), fc, 0.9, "thap")
    x *= np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.45)
    x /= np.max(np.abs(x)) + 1e-9
    # bọt tung: những tiếng tách nhỏ thưa dần
    bot = np.zeros(n)
    for _ in range(70):
        vt = int(abs(rng.normal(0.25, 0.3)) * SR)
        if vt < n - 200:
            k = 60 + int(rng.integers(0, 80))
            bot[vt:vt + k] += rng.uniform(0.3, 1.0) * loc_cao(nhieu(k, rng), 3500.0) * np.hanning(k)
    bot *= np.exp(-t / 0.6)
    return tron((x, 1.0), (bot, 0.35)) * bao_nha(n, 0.05)


@hieu_ung("sfx_long_khi_day", "Chuông ngũ cung đi lên 3 nốt — Long Khí đầy", dinh_db=-5.0, toi_da=1, cao_do=0.0,
          su_kien=[("long_khi_full", {})])
def _long_khi_day(rng):
    return ghep((0.0, nc.chuong(hz("G5"), 1.0, 0.45), 0.8),
                (0.09, nc.chuong(hz("A5"), 1.0, 0.45), 0.85),
                (0.18, nc.chuong(hz("C6"), 1.0, 0.7), 1.0),
                (0.18, nc.dan_da("C5", 1.0), 0.3))


@hieu_ung("sfx_nhat_so", "Lách cách vỏ sò — nhặt vỏ sò", dinh_db=-10.0, cach_ms=30, toi_da=3, su_kien=[("pickup_collected", {"kind": "vo_so"})])
def _nhat_so(rng):
    doan = []
    t = 0.0
    for i in range(3):
        k = so_mau(0.018)
        nh = loc_dai(nhieu(k, rng), 2800.0, 7000.0) * np.exp(-np.arange(k) / (k * 0.25))
        f = float(rng.uniform(3000.0, 4200.0))
        ton = np.sin(2 * math.pi * f * np.arange(k) / SR) * np.exp(-np.arange(k) / (k * 0.3))
        doan.append((t, nh + 0.6 * ton, 1.0 - 0.25 * i))
        t += float(rng.uniform(0.028, 0.042))
    return ghep(*doan)


@hieu_ung("sfx_the_lat", "Lật thẻ (phát 3 lần cách 0,08 s)", bus="GiaoDien", dinh_db=-9.0, cach_ms=40, toi_da=3)
def _the_lat(rng):
    k1, k2 = so_mau(0.025), so_mau(0.035)
    a = loc_dai(nhieu(k1, rng), 1500.0, 5000.0) * np.hanning(k1)
    b = loc_dai(nhieu(k2, rng), 900.0, 3500.0) * np.hanning(k2) ** 0.5 * np.linspace(1, 0, k2)
    tap = thich(300.0, 160.0, 0.02, 0.08)
    return ghep((0.0, a, 0.7), (0.022, b, 1.0), (0.03, tap, 0.25))


@hieu_ung("sfx_the_hiem", "Trống đồng \"tùng\" — thẻ Quý/Thần lật ra", bus="GiaoDien", dinh_db=-3.0, toi_da=2,
          cao_do=0.02)
def _the_hiem(rng):
    # Trống đồng: thân 66 Hz (loa lớn/tai nghe) + vệt kim loại và tiếng gõ mặt trống to hơn bản nhạc,
    # + hài của thân → loa điện thoại vẫn nghe ra "tùng" chứ không chỉ một vệt kim loại mỏng.
    tung = nc.trong_dong(1.0, 66.0, 3.0, f_kl=330.0, rng=rng, tat=0.7)
    than = thich(132.0, 100.0, 0.25, 1.2)
    vang = nc.chuong(hz("A5"), 1.0, 0.6)
    return ghep((0.0, tung, 0.85), (0.0, than, 0.4), (0.0, kich_hai(than, 5.0, 400.0, 2000.0), 0.5),
                (0.0, tach(rng, 500.0, 2500.0, 0.02, 0.1), 0.6), (0.01, vang, 0.3))


@hieu_ung("sfx_chon_the", "Mõ — chọn thẻ", bus="GiaoDien", dinh_db=-5.0, toi_da=2, cao_do=0.02)
def _chon_the(rng):
    return ghep((0.0, nc.mo(760.0, 1.0, rng), 1.0), (0.0, thich(400.0, 300.0, 0.03, 0.12), 0.3))


@hieu_ung("sfx_cua_mo", "Chiêng — sạch phòng, cửa đồng mở", dinh_db=-4.0, toi_da=1, cao_do=0.0, su_kien=[("door_opened", {})])
def _cua_mo(rng):
    chieng = nc.cong(196.0, 1.0, 2.4, rng)
    tram = nc.cong(98.0, 0.5, 2.0, rng)
    # tiếng cửa đồng trượt: nhiễu trầm lọc dải
    n = so_mau(0.7)
    keo = loc_dai(nhieu(n, rng), 120.0, 600.0) * bao_tat(n, 0.15, 0.3)
    keo /= np.max(np.abs(keo)) + 1e-9
    return ghep((0.0, chieng, 1.0), (0.0, tram, 0.5), (0.15, keo, 0.18))


@hieu_ung("sfx_quai_hien", "Lấp lánh — quái hiện (vòng sáng 0,6 s)", dinh_db=-11.0, cach_ms=120, toi_da=2,
          su_kien=[("enemy_spawn_started", {})])
def _quai_hien(rng):
    doan = []
    ngu_cung = ["C7", "D7", "F7", "G7", "A7", "C8"]
    for i in range(9):
        t = 0.03 + i * 0.055 + float(rng.uniform(-0.01, 0.01))
        f = hz(ngu_cung[int(rng.integers(0, len(ngu_cung)))])
        n = so_mau(0.18)
        tt = thoi_gian(n)
        p = np.sin(2 * math.pi * f * tt) * bao_tat(n, 0.002, 0.05)
        doan.append((t, p, 1.0 - i * 0.07))
    x = ghep(*doan)
    n = len(x)
    t = thoi_gian(n)
    shimmer = loc_dai(nhieu(n, rng), 6000.0, 12000.0) * np.sin(math.pi * np.clip(t / (n / SR), 0, 1)) ** 2
    return tron((x, 1.0), (shimmer, 0.15))


@hieu_ung("sfx_dan_dich", "\"Píu\" nhỏ, âm lượng thấp — quái bắn", dinh_db=-15.0, toi_da=3, cach_ms=60,
          su_kien=[("bullet_spawned", {"side": "enemy"})])
def _dan_dich(rng):
    n = so_mau(0.09)
    t = thoi_gian(n)
    f = 700.0 + 900.0 * np.exp(-t / 0.025)
    x = np.sin(pha_tu_tan_so(f)) * bao_tat(n, 0.002, 0.035)
    return x + 0.1 * np.sin(2 * pha_tu_tan_so(f)) * bao_tat(n, 0.002, 0.02)


@hieu_ung("sfx_bao_truoc", "Tiếng cảnh báo ngắn — vạch/vòng báo trước xuất hiện", dinh_db=-8.0, cach_ms=150, toi_da=2,
          cao_do=0.0, su_kien=[("telegraph_started", {})])
def _bao_truoc(rng):
    def xung(f):
        n = so_mau(0.07)
        t = thoi_gian(n)
        tam_giac = 2.0 / math.pi * np.arcsin(np.sin(2 * math.pi * f * t))
        return tam_giac * bao_tat(n, 0.003, 0.05) * bao_nha(n, 0.01)
    # hai xung đi xuống một quãng 4 (A6 → E6) — đọc ngay là "chú ý"
    return ghep((0.0, xung(hz("A5")), 1.0), (0.0, xung(hz("A6")), 0.3),
                (0.1, xung(hz("E5")), 1.0), (0.1, xung(hz("E6")), 0.3))


@hieu_ung("sfx_ui_cham", "Mõ nhỏ — chạm nút", bus="GiaoDien", dinh_db=-10.0, cach_ms=40, toi_da=2, cao_do=0.03)
def _ui_cham(rng):
    return nc.mo(1250.0, 1.0, rng)


# ---------------------------------------------------------------------------
# Bổ sung cho nội dung M1 (Cá Kiếm húc; Miếu hồi máu). Thuồng Luồng (03 §3.2) không húc, không gầm, không chuyển pha.
# ---------------------------------------------------------------------------
@hieu_ung("sfx_huc", "Vút mạnh — quái húc (Cá Kiếm)", dinh_db=-5.0, cach_ms=100, toi_da=2, nhom="m1_them",
          su_kien=[("enemy_dash", {})])
def _huc(rng):
    n = so_mau(0.4)
    t = thoi_gian(n)
    fc = 500.0 + 2600.0 * np.sin(math.pi * np.clip(t / 0.4, 0, 1)) ** 1.5
    x = svf(nhieu(n, rng), fc, 1.4, "dai") * np.sin(math.pi * np.clip(t / 0.4, 0, 1)) ** 0.8
    x /= np.max(np.abs(x)) + 1e-9
    am = loc_thap(nhieu(n, rng), 200.0) * np.sin(math.pi * np.clip(t / 0.4, 0, 1))
    am /= np.max(np.abs(am)) + 1e-9
    return tron((x, 1.0), (am, 0.5))


@hieu_ung("sfx_hoi_mau", "Sáo đi lên nhẹ — hồi máu (Miếu, thẻ Hồi 15%)", dinh_db=-6.0, toi_da=1, cao_do=0.0,
          nhom="m1_them", su_kien=[("player_healed", {})])
def _hoi_mau(rng):
    doan = []
    for i, (ten, dai) in enumerate((("C5", 0.11), ("D5", 0.11), ("F5", 0.11), ("G5", 0.55))):
        doan.append((i * 0.1, nc.sao_truc(ten, dai, 1.0, rng, nha=0.12 if i < 3 else 0.25), 0.75 + 0.08 * i))
    return ghep(*doan)


# ---------------------------------------------------------------------------
# M2 — Ngư Tinh (trùm chương 1, phòng 20): chuyển pha 66%/33%, đòn C "há miệng + tiếng gầm" (03 §3.3).
# Thuồng Luồng (M1) không chuyển pha, không gầm (03 §3.2) → hai tiếng này không thuộc 20 hiệu ứng M1.
# Đã sinh sẵn (luật sự kiện đã nối) để M2 chỉ cần chấm lại, không phải viết mới.
# ---------------------------------------------------------------------------
@hieu_ung("sfx_trum_chuyen_pha", "Cồng lớn — trùm chuyển pha", dinh_db=-3.0, toi_da=1, cao_do=0.0, nhom="m2",
          su_kien=[("phase_changed", {})])
def _trum_chuyen_pha(rng):
    lon = nc.cong(110.0, 1.0, 3.0, rng)
    tren = nc.cong(220.0, 0.7, 2.2, rng)
    trong = nc.trong_dong(1.0, 58.0, 2.5, rng=rng, tat=0.8)
    return ghep((0.0, trong, 0.7), (0.0, lon, 0.9), (0.0, kich_hai(lon, 4.0, 400.0, 2500.0), 0.3), (0.0, tren, 0.5),
                (0.0, tach(rng, 500.0, 2500.0, 0.03, 0.15), 0.4))


@hieu_ung("sfx_trum_gam", "Gầm (nhiễu + FM trầm) — trùm gầm (Ngư Tinh đòn C)", dinh_db=-3.0, toi_da=1, cao_do=0.03,
          nhom="m2", su_kien=[("boss_roar", {})])
def _trum_gam(rng):
    dai = 1.3
    n = so_mau(dai)
    t = thoi_gian(n)
    f = 110.0 * 2 ** (duong_cong(n, [(0.0, -3.0), (0.25, 2.0), (1.0, 0.0), (dai, -5.0)]) / 12)
    pha = pha_tu_tan_so(f)
    chi_so = 4.0 + 2.0 * np.sin(2 * math.pi * 7.0 * t)
    fm = np.sin(pha + chi_so * np.sin(pha * 0.5))
    # tiếng khàn (nhiễu dải 400–2500 Hz rung 31 Hz) là phần nghe được trên loa nhỏ → to hơn phần FM trầm
    hat = loc_dai(nhieu(n, rng), 400.0, 2500.0) * (0.6 + 0.4 * np.sin(2 * math.pi * 31.0 * t))
    hat /= np.max(np.abs(hat)) + 1e-9
    bao = bao_tat(n, 0.12, 2.0) * bao_nha(n, 0.35)
    x = bao_hoa_mem((fm + 1.0 * hat) * bao * 1.3, 1.5)
    x = x + 0.6 * kich_hai(fm * bao, 4.0, 400.0, 2500.0) * bao
    return mo_dau(x, 0.02)


# ---------------------------------------------------------------------------
# Ngoại lệ đổi cao độ (06 §7.4 quy định ±5%) — lý do in vào README và danh_sach.json (`cao_do_ly_do`).
# kiem_am.py báo lỗi nếu một id có cao_do < 0,05 mà không có lý do ở đây.
# ---------------------------------------------------------------------------
_NGU_CUNG = "mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền"
CAO_DO_LY_DO: dict[str, str] = {
    "sfx_nguoi_trung": "đàn bầu trượt từ G4 — " + _NGU_CUNG + "; giữ ±2% để vẫn chống lặp",
    "sfx_hoa_rong": "tiếng gầm đàn bầu A2/A3 trùng điệu nhạc chương; một lần mỗi Hóa Rồng, không cần chống lặp",
    "sfx_long_khi_day": "chuông G5–A5–C6 — " + _NGU_CUNG,
    "sfx_the_hiem": "trống đồng + chuông A5; giữ ±2%",
    "sfx_chon_the": "mõ ở cao độ của bộ gõ trong nhạc; giữ ±2%",
    "sfx_cua_mo": "chiêng G3 + cồng G2 — " + _NGU_CUNG + "; một lần mỗi phòng",
    "sfx_bao_truoc": "hai xung A–E là tín hiệu cảnh báo phải nhận ra ngay; đổi cao độ làm mất tính nhất quán",
    "sfx_ui_cham": "mõ nhỏ giao diện; giữ ±3%",
    "sfx_hoi_mau": "sáo C5–D5–F5–G5 — " + _NGU_CUNG,
    "sfx_trum_chet": "cồng G2/G3/D4 — " + _NGU_CUNG + "; một lần mỗi trùm",
    "sfx_trum_chuyen_pha": "cồng A2/A3 — " + _NGU_CUNG + "; một lần mỗi pha",
    "sfx_trum_gam": "gầm của trùm, một lần mỗi đòn; giữ ±3%",
}


def sinh(hu: HieuUng, seed: int) -> np.ndarray:
    """Tạo tín hiệu cuối của một hiệu ứng: gọi hàm, bỏ DC, lọc cao 25 Hz, cắt lặng đuôi, chuẩn hóa đỉnh thật."""
    from chung import chuan_hoa_dinh
    rng = np.random.default_rng(seed)
    x = np.asarray(hu.ham(rng), dtype=np.float64)
    x = loc_cao(x - x.mean(), 25.0)
    x = mo_dau(x, 0.0015)
    x = cat_lang(x, -66.0)
    return chuan_hoa_dinh(x, hu.dinh_db)
