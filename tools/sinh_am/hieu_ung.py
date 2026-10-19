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
- `nhom`: "m1" (20 hiệu ứng ưu tiên của M1), "m1_them" (cần cho nội dung M1: Cá Kiếm húc, hồi máu, Thuồng Luồng,
  Hóa Rồng, Miếu, kỹ năng theo bậc, cận chết), "m2" (Ngư Tinh: chuyển pha — sinh sẵn, chấm ở M2)
- `su_kien`: sự kiện mô phỏng (hằng `Events.*` ở scripts/core/events.gd) tự phát âm này — audio.gd tự nghe
  RunController (`events_emitted`) và bổ sung trường đọc từ World (kind/boss của quái, `soft` của báo trước, `bac` của
  kỹ năng...). Điều kiện là các trường phải bằng (vd. enemy_hit có crit = true → sfx_chi_mang); phần tử thứ ba (tùy chọn)
  `{"db", "cao_do"}` đổi âm lượng/cao độ cho riêng luật đó (một file, nhiều biến thể). Âm giao diện không gắn sự kiện —
  lớp ui gọi `AmThanh.play(id)` / `AmThanh.play_card_flip(bac)`.
- `uu_tien` (0–3): hết kênh thì cướp kênh ưu tiên thấp nhất; tiếng ưu tiên ≥ 2 không bị trần số tiếng mới mỗi khung.
- `nhuong_nhac` (dB, giây): bus Nhac lùi xuống chừng đó khi tiếng này phát (trùm chết, Hóa Rồng, trúng đòn).
- `chuoi`: cao độ leo dần khi cùng id phát liên tiếp (vỏ sò bay về sau khi sạch phòng).

Thêm hiệu ứng ở mốc sau: viết thêm một hàm có @hieu_ung, chạy lại tat_ca.py.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Callable

import numpy as np

import nhac_cu as nc
from chung import (SR, bao_hoa_mem, bao_nha, bao_tat, cat_lang, dat, duong_cong, ghep, hz, loc_cao, loc_dai,
                   loc_thap, mo_dau, nhieu, pha_tu_tan_so, so_mau, svf, thoi_gian, tron)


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
    # [(loại sự kiện, điều kiện trường)] hoặc [(loại, điều kiện, {"db": cộng dB, "cao_do": nhân cao độ})]
    su_kien: list[tuple] = field(default_factory=list)
    uu_tien: int = 1               # 0 nền dày (píu, vỏ sò) · 1 thường · 2 quan trọng · 3 không bao giờ bị cướp kênh
    nhuong_nhac: tuple[float, float] | None = None  # (dB, giây): nhạc nhường chỗ khi tiếng này phát (trộn bus)
    chuoi: dict | None = None      # cao độ leo dần khi phát liên tiếp: {"buoc", "toi_da", "ngat_ms"}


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
          uu_tien=0, su_kien=[("attack_fired", {})])
def _lao_nem(rng):
    x = vut(rng, 0.14, 4200.0, 900.0, q=2.5, tan_cong=0.004)
    x /= np.max(np.abs(x)) + 1e-9
    # lá đồng rung nhẹ khi rời tay
    ding = nc.chuong(2400.0, 0.12, 0.05)
    return tron((x, 1.0), (ding, 0.08))


@hieu_ung("sfx_trung_quai", "Bịch + tách kim loại — đạn ta trúng quái", dinh_db=-6.0, cach_ms=35, toi_da=4,
          su_kien=[("enemy_hit", {}),
                   # trúng đốt thân trùm (Chain, nhận ×0,5): đục và trầm hơn đầu — tai biết "đánh chỗ yếu kém"
                   ("enemy_hit", {"boss": True, "manh": "dot", "crit": False}, {"db": -4.0, "cao_do": 0.8}),
                   ("enemy_hit", {"boss": True, "manh": "duoi", "crit": False}, {"db": -4.0, "cao_do": 0.8}),
                   # trúng đầu trùm: nặng hơn quái thường một chút
                   ("enemy_hit", {"boss": True, "crit": False}, {"cao_do": 0.9}),
                   ("enemy_hit", {"source": "thuy_ran_nuoc"}, {"db": -6.0, "cao_do": 1.15}),
                   ("enemy_hit", {"source": "hoa_chim_lac"}, {"db": -3.0, "cao_do": 1.1})])
def _trung_quai(rng):
    # "bịch" kết thúc ở 130 Hz (không xuống 70 Hz: loa điện thoại không phát được) + hài dải trung của chính nó
    bich = thich(240.0, 130.0, 0.045, 0.25)
    nh = loc_thap(nhieu(so_mau(0.06), rng), 1800.0) * bao_tat(so_mau(0.06), 0.0005, 0.015)
    kl = kim_loai(2600.0, 0.03, (1.0, 1.43, 2.1), (1.0, 0.7, 0.4))
    return ghep((0.0, bich, 0.7), (0.0, kich_hai(bich, 5.0, 400.0, 2500.0), 0.5), (0.0, tach(rng, 900.0, 3200.0), 0.6),
                (0.0, nh, 0.4), (0.002, kl, 0.4))


@hieu_ung("sfx_chi_mang", "Keng cao — chí mạng", dinh_db=-5.0, cach_ms=50, toi_da=3, uu_tien=2,
          su_kien=[("enemy_hit", {"crit": True})])
def _chi_mang(rng):
    keng = kim_loai(1870.0, 0.22, (1.0, 2.32, 4.25, 6.63), (1.0, 0.55, 0.3, 0.15))
    go = loc_cao(nhieu(so_mau(0.01), rng), 3000.0) * np.linspace(1, 0, so_mau(0.01))
    bich = thich(220.0, 90.0, 0.04, 0.2)
    return ghep((0.0, keng, 1.0), (0.0, go, 0.5), (0.0, bich, 0.5))


@hieu_ung("sfx_quai_chet", "Bụp + nhiễu ngắn — hạ quái thường", dinh_db=-5.0, cach_ms=30,
          su_kien=[("enemy_killed", {}),
                   # Ốc Mượn Hồn vỡ vỏ thành 2 Ốc Con: bụp trầm hơn (vỏ to)
                   ("enemy_killed", {"kind": "oc_muon_hon", "elite": False}, {"cao_do": 0.8})])
def _quai_chet(rng):
    # "bụp" kết thúc ở 140 Hz + hài dải trung + tiếng vỡ giòn 0,6–2,5 kHz (đọc được trên loa nhỏ)
    bup = thich(320.0, 140.0, 0.06, 0.4)
    nh = no(rng, 0.22, 3500.0, 600.0, 0.06)
    nh /= np.max(np.abs(nh)) + 1e-9
    vo = tach(rng, 600.0, 2500.0, 0.025, 0.12)
    return ghep((0.0, bup, 0.65), (0.0, kich_hai(bup, 6.0, 400.0, 2500.0), 0.6), (0.0, vo, 0.6), (0.0, nh, 0.55))


@hieu_ung("sfx_trum_chet", "Nổ lớn + cồng ngân — hạ trùm phụ (Thuồng Luồng) / trùm", dinh_db=-3.0, toi_da=1, cao_do=0.0,
          uu_tien=3, nhuong_nhac=(-8.0, 3.0), su_kien=[("enemy_killed", {"boss": True})])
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


@hieu_ung("sfx_tinh_anh_chet", "Nổ lớn + chuông nhỏ — hạ Tinh Anh", dinh_db=-3.0, toi_da=2, uu_tien=2,
          nhuong_nhac=(-3.0, 1.0), su_kien=[("enemy_killed", {"elite": True})])
def _tinh_anh_chet(rng):
    nh = no(rng, 1.1, 5000.0, 400.0, 0.28)
    nh /= np.max(np.abs(nh)) + 1e-9
    tram = thich(150.0, 60.0, 0.18, 0.9)
    chuong = nc.chuong(hz("C6"), 1.0, 0.5)
    chuong2 = nc.chuong(hz("G6"), 1.0, 0.4)
    return ghep((0.0, nh, 0.8), (0.0, tram, 0.8), (0.0, kich_hai(tram, 6.0, 400.0, 2500.0), 0.35),
                (0.0, tach(rng, 700.0, 3000.0, 0.03, 0.15), 0.4), (0.06, chuong, 0.4), (0.16, chuong2, 0.3))


@hieu_ung("sfx_nguoi_trung", "Thịch trầm + đàn bầu trượt xuống ngắn — Long Quân trúng đòn", dinh_db=-3.0, toi_da=2,
          cach_ms=80, cao_do=0.02, uu_tien=3, nhuong_nhac=(-3.0, 0.3), su_kien=[("player_hit", {})])
def _nguoi_trung(rng):
    th = thich(160.0, 80.0, 0.1, 0.5)
    bau = nc.dan_bau("G4", 0.22, 1.0, truot=[(0.0, 0.0), (0.04, 0.6), (0.24, -4.0)], rung=False, tat=0.3, ngan=0.12,
                     rng=rng)
    bau = bao_hoa_mem(bau * 1.4, 1.2)
    nh = loc_dai(nhieu(so_mau(0.08), rng), 300.0, 2000.0) * bao_tat(so_mau(0.08), 0.0005, 0.02)
    return ghep((0.0, th, 0.8), (0.0, kich_hai(th, 5.0, 400.0, 2500.0), 0.35), (0.0, nh, 0.6), (0.015, bau, 0.8))


@hieu_ung("sfx_ne", "Xẹt cao, rất ngắn — né sát (\"Né!\")", dinh_db=-10.0, cach_ms=60, toi_da=2,
          su_kien=[("near_miss", {}),
                   # Thủy Độn né hẳn đòn ("Độn!"): cùng họ tiếng né, trầm hơn để phân biệt
                   ("player_dodged", {}, {"cao_do": 0.8})])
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
          uu_tien=3, nhuong_nhac=(-5.0, 1.6), su_kien=[("dragon_started", {})])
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


@hieu_ung("sfx_hoa_rong_ket", "Sóng vỡ — hết Hóa Rồng (sóng nước bán kính 40)", dinh_db=-4.0, toi_da=1, uu_tien=2,
          su_kien=[("dragon_wave", {})])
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
          uu_tien=2, su_kien=[("long_khi_full", {})])
def _long_khi_day(rng):
    return ghep((0.0, nc.chuong(hz("G5"), 1.0, 0.45), 0.8),
                (0.09, nc.chuong(hz("A5"), 1.0, 0.45), 0.85),
                (0.18, nc.chuong(hz("C6"), 1.0, 0.7), 1.0),
                (0.18, nc.dan_da("C5", 1.0), 0.3))


@hieu_ung("sfx_nhat_so", "Lách cách vỏ sò — nhặt vỏ sò", dinh_db=-10.0, cach_ms=30, toi_da=3, uu_tien=0,
          # sạch phòng: mọi vỏ sò bay về trong 0,6 s (02 §1.2) → nhặt liên tiếp thì cao độ leo dần (như chuỗi đồng xu)
          chuoi={"buoc": 0.035, "toi_da": 8, "ngat_ms": 350},
          su_kien=[("pickup_collected", {"kind": "vo_so"})])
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


@hieu_ung("sfx_the_hiem", "Trống đồng \"tùng\" — thẻ Thần lật ra (02 §12: chỉ Thần có trống đồng)", bus="GiaoDien", dinh_db=-3.0, toi_da=2,
          cao_do=0.02)
def _the_hiem(rng):
    # Trống đồng: thân 66 Hz (loa lớn/tai nghe) + vệt kim loại và tiếng gõ mặt trống to hơn bản nhạc,
    # + hài của thân → loa điện thoại vẫn nghe ra "tùng" chứ không chỉ một vệt kim loại mỏng.
    tung = nc.trong_dong(1.0, 66.0, 3.0, f_kl=330.0, rng=rng, tat=0.7)
    than = thich(132.0, 100.0, 0.25, 1.2)
    vang = nc.chuong(hz("A5"), 1.0, 0.6)
    return ghep((0.0, tung, 0.85), (0.0, than, 0.4), (0.0, kich_hai(than, 5.0, 400.0, 2000.0), 0.5),
                (0.0, tach(rng, 500.0, 2500.0, 0.02, 0.1), 0.6), (0.01, vang, 0.3))


@hieu_ung("sfx_the_quy", "Chuông ngọc nhỏ — thẻ Quý lật ra (không trống đồng: 02 §12 dành trống đồng cho Thần)",
          bus="GiaoDien", dinh_db=-8.0, toi_da=3, cach_ms=40, cao_do=0.02, nhom="m1_them")
def _the_quy(rng):
    # hai chuông ngắn A5 → E6 (ngũ cung, cùng màu với sfx_ky_nang_quy nhưng nhỏ và ngắn hơn) + tách nhẹ để bắt tai
    return ghep((0.0, tach(rng, 1500.0, 5000.0, 0.01, 0.05), 0.35), (0.0, nc.chuong(hz("A5"), 1.0, 0.35), 0.8),
                (0.05, nc.chuong(hz("E6"), 1.0, 0.4), 0.6))


@hieu_ung("sfx_chon_the", "Mõ — chọn thẻ", bus="GiaoDien", dinh_db=-5.0, toi_da=2, cao_do=0.02)
def _chon_the(rng):
    return ghep((0.0, nc.mo(760.0, 1.0, rng), 1.0), (0.0, thich(400.0, 300.0, 0.03, 0.12), 0.3))


@hieu_ung("sfx_cua_mo", "Chiêng — sạch phòng, cửa đồng mở; tiếng chiêng của Thần khí Chiêng Đồng", dinh_db=-4.0, toi_da=1,
          cao_do=0.0, uu_tien=2,
          su_kien=[("door_opened", {}), ("skill_proc", {"id": "tk_chieng_dong"}, {"db": -6.0})])
def _cua_mo(rng):
    chieng = nc.cong(196.0, 1.0, 2.4, rng)
    tram = nc.cong(98.0, 0.5, 2.0, rng)
    # tiếng cửa đồng trượt: nhiễu trầm lọc dải
    n = so_mau(0.7)
    keo = loc_dai(nhieu(n, rng), 120.0, 600.0) * bao_tat(n, 0.15, 0.3)
    keo /= np.max(np.abs(keo)) + 1e-9
    return ghep((0.0, chieng, 1.0), (0.0, tram, 0.5), (0.15, keo, 0.18))


@hieu_ung("sfx_quai_hien", "Lấp lánh — quái hiện (vòng sáng 0,6 s)", dinh_db=-11.0, cach_ms=120, toi_da=2, uu_tien=0,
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


@hieu_ung("sfx_dan_dich", "\"Píu\" nhỏ, âm lượng thấp — quái bắn", dinh_db=-15.0, toi_da=3, cach_ms=60, uu_tien=0,
          su_kien=[("bullet_spawned", {"side": "enemy"})])
def _dan_dich(rng):
    n = so_mau(0.09)
    t = thoi_gian(n)
    f = 700.0 + 900.0 * np.exp(-t / 0.025)
    x = np.sin(pha_tu_tan_so(f)) * bao_tat(n, 0.002, 0.035)
    return x + 0.1 * np.sin(2 * pha_tu_tan_so(f)) * bao_tat(n, 0.002, 0.02)


@hieu_ung("sfx_bao_truoc", "Tiếng cảnh báo ngắn — vạch/vòng báo trước xuất hiện", dinh_db=-8.0, cach_ms=150, toi_da=2,
          cao_do=0.0, uu_tien=2, su_kien=[("telegraph_started", {})])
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
# Bổ sung cho nội dung M1 (nhóm m1_them): Cá Kiếm húc, hồi máu, Thuồng Luồng (xuất hiện gầm, lặn, trồi, quẫy đuôi),
# Hóa Rồng (thân rồng trúng quái), Miếu, kỹ năng theo bậc, Lửa Lan, cận chết.
# Thuồng Luồng (03 §3.2) không húc, không chuyển pha; tiếng gầm chỉ lúc xuất hiện và lúc trồi lên (đòn B).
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
          nhom="m1_them", uu_tien=2, cach_ms=400, su_kien=[("player_healed", {})])
def _hoi_mau(rng):
    doan = []
    for i, (ten, dai) in enumerate((("C5", 0.11), ("D5", 0.11), ("F5", 0.11), ("G5", 0.55))):
        doan.append((i * 0.1, nc.sao_truc(ten, dai, 1.0, rng, nha=0.12 if i < 3 else 0.25), 0.75 + 0.08 * i))
    return ghep(*doan)


def giot(rng, n: int, so: int, tam: float, tan: float, f_thap: float = 2500.0) -> np.ndarray:
    """Bọt/giọt nước tung: `so` tiếng tách nhỏ rải quanh `tam` s (độ lệch `tan` s), thưa dần."""
    ra = np.zeros(n)
    for _ in range(so):
        vt = int(abs(rng.normal(tam, tan)) * SR)
        if vt < n - 200:
            k = 50 + int(rng.integers(0, 90))
            ra[vt:vt + k] += rng.uniform(0.3, 1.0) * loc_cao(nhieu(k, rng), f_thap) * np.hanning(k)
    return ra


def bloop(f_dau: float, f_cuoi: float, dai: float) -> np.ndarray:
    """Bọt khí vỡ: sin trượt lên nhanh (tiếng "lục"), tắt nhanh."""
    n = so_mau(dai)
    t = thoi_gian(n)
    f = f_dau * (f_cuoi / f_dau) ** np.clip(t / dai, 0, 1)
    return np.sin(pha_tu_tan_so(f)) * bao_tat(n, 0.002, dai * 0.35)


@hieu_ung("sfx_song_quet", "Sóng ào ngang — Thuồng Luồng quẫy đuôi (đòn C), phun tia nước (Ác Mộng D)", dinh_db=-4.0,
          toi_da=1, cach_ms=200, nhom="m1_them", uu_tien=2,
          su_kien=[("enemy_action", {"action": "quay_duoi"}),
                   ("enemy_action", {"action": "phun"}, {"db": -2.0, "cao_do": 1.2}),
                   ("telegraph_ended", {"owner_kind": "thuong_luong", "kind": "quat"}),
                   ("telegraph_ended", {"owner_kind": "thuong_luong", "kind": "vach"}, {"db": -2.0, "cao_do": 1.2})])
def _song_quet(rng):
    dai = 0.95
    n = so_mau(dai)
    t = thoi_gian(n)
    # khối nước quét qua: lọc thấp mở lên rồi khép lại (dâng – vỡ – rút)
    fc = 450.0 + 3600.0 * np.exp(-((t - 0.22) / 0.16) ** 2) + 900.0 * np.exp(-t / 0.5)
    ao = svf(nhieu(n, rng), fc, 0.9, "thap")
    ao *= np.clip(t / 0.06, 0, 1) * np.exp(-np.maximum(t - 0.25, 0) / 0.28)
    ao /= np.max(np.abs(ao)) + 1e-9
    # đuôi vút qua (đọc được hướng quét) + bọt tung + "bịch" thân đuôi
    vu = vut(rng, 0.32, 2600.0, 600.0, q=1.8, tan_cong=0.02)
    vu /= np.max(np.abs(vu)) + 1e-9
    bot = giot(rng, n, 45, 0.3, 0.15) * np.exp(-t / 0.45)
    bich = thich(150.0, 80.0, 0.08, 0.4)
    x = ghep((0.0, ao, 1.0), (0.04, vu, 0.55), (0.0, bot, 0.3), (0.12, bich, 0.5),
             (0.12, kich_hai(bich, 5.0, 400.0, 2500.0), 0.4))
    return x * bao_nha(len(x), 0.08)


@hieu_ung("sfx_nuoc_lan", "Tõm + bọt sủi — Thuồng Luồng lặn xuống (đầu đòn B)", dinh_db=-6.0, toi_da=1, cach_ms=300,
          nhom="m1_them", uu_tien=2, su_kien=[("enemy_action", {"action": "lan"})])
def _nuoc_lan(rng):
    tom = thich(420.0, 140.0, 0.07, 0.4)
    nh = loc_dai(nhieu(so_mau(0.25), rng), 300.0, 1800.0) * bao_tat(so_mau(0.25), 0.003, 0.06)
    nh /= np.max(np.abs(nh)) + 1e-9
    doan = [(0.0, tom, 0.8), (0.0, kich_hai(tom, 5.0, 400.0, 2500.0), 0.5), (0.0, nh, 0.5)]
    # bọt sủi lên sau khi chìm: chuỗi "lục" cao dần, thưa dần
    t = 0.12
    for i in range(7):
        f0 = float(rng.uniform(260.0, 420.0)) * (1.0 + 0.12 * i)
        doan.append((t, bloop(f0, f0 * 2.4, float(rng.uniform(0.035, 0.06))), 0.55 - 0.05 * i))
        t += float(rng.uniform(0.05, 0.11))
    return ghep(*doan)


@hieu_ung("sfx_nuoc_troi", "Ầm nước tung + gầm ngắn — Thuồng Luồng trồi lên (đòn B)", dinh_db=-3.0, toi_da=1, cach_ms=300,
          cao_do=0.03, nhom="m1_them", uu_tien=3, nhuong_nhac=(-3.0, 0.8),
          su_kien=[("enemy_action", {"action": "troi"}),
                   ("telegraph_ended", {"owner_kind": "thuong_luong", "kind": "vong"})])
def _nuoc_troi(rng):
    dai = 1.4
    n = so_mau(dai)
    t = thoi_gian(n)
    tung = no(rng, dai, 5200.0, 420.0, 0.38)
    tung /= np.max(np.abs(tung)) + 1e-9
    am = thich(130.0, 55.0, 0.2, 1.0)
    # gầm ngắn: FM trầm + tiếng khàn dải trung (cùng họ với sfx_trum_gam)
    k = so_mau(0.6)
    tk = thoi_gian(k)
    f = 98.0 * 2 ** (duong_cong(k, [(0.0, -2.0), (0.12, 2.0), (0.6, -4.0)]) / 12)
    pha = pha_tu_tan_so(f)
    gam = np.sin(pha + (3.0 + 1.5 * np.sin(2 * math.pi * 6.0 * tk)) * np.sin(pha * 0.5))
    hat = loc_dai(nhieu(k, rng), 450.0, 2400.0) * (0.6 + 0.4 * np.sin(2 * math.pi * 29.0 * tk))
    hat /= np.max(np.abs(hat)) + 1e-9
    gam = bao_hoa_mem((gam + hat) * bao_tat(k, 0.05, 0.4) * 1.2, 1.4)
    bot = giot(rng, n, 80, 0.35, 0.3) * np.exp(-t / 0.7)
    return ghep((0.0, tung, 0.9), (0.0, am, 0.8), (0.0, kich_hai(am, 6.0, 400.0, 2500.0), 0.4),
                (0.0, tach(rng, 600.0, 2600.0, 0.03, 0.15), 0.5), (0.05, gam, 0.6), (0.0, bot, 0.35))


@hieu_ung("sfx_rong_trung", "Nước quất + bịch — thân rồng (Hóa Rồng) trúng quái, sóng nước kết thúc", dinh_db=-8.0,
          toi_da=3, cach_ms=70, cao_do=0.06, nhom="m1_them",
          su_kien=[("enemy_hit", {"source": "hoa_rong"}),
                   ("enemy_hit", {"source": "song_rong"}, {"db": 2.0, "cao_do": 0.85})])
def _rong_trung(rng):
    k = so_mau(0.18)
    quat = loc_dai(nhieu(k, rng), 700.0, 3800.0) * bao_tat(k, 0.001, 0.035)
    quat /= np.max(np.abs(quat)) + 1e-9
    bich = thich(210.0, 115.0, 0.04, 0.22)
    return ghep((0.0, quat, 0.9), (0.0, bich, 0.7), (0.0, kich_hai(bich, 5.0, 400.0, 2500.0), 0.45),
                (0.02, bloop(500.0, 1300.0, 0.05), 0.3))


@hieu_ung("sfx_no_toa", "Nổ bụp lan — Lửa Lan (quái đang Cháy chết thì nổ)", dinh_db=-5.0, toi_da=2, cach_ms=80,
          nhom="m1_them", su_kien=[("skill_proc", {"id": "hoa_lua_lan"}), ("enemy_hit", {"source": "hoa_lua_lan"})])
def _no_toa(rng):
    dai = 0.6
    n = so_mau(dai)
    t = thoi_gian(n)
    bup = thich(260.0, 80.0, 0.08, 0.5)
    nh = no(rng, dai, 4200.0, 500.0, 0.12)
    nh /= np.max(np.abs(nh)) + 1e-9
    # lửa lách tách lan ra
    lach = giot(rng, n, 40, 0.18, 0.12, 1800.0) * np.exp(-t / 0.3)
    return ghep((0.0, bup, 0.7), (0.0, kich_hai(bup, 6.0, 400.0, 2500.0), 0.5), (0.0, nh, 0.7), (0.02, lach, 0.4))


@hieu_ung("sfx_mieu", "Chuông đồng ngân + gió hương — vào Miếu (phòng 5, 15)", dinh_db=-6.0, toi_da=1, cao_do=0.0,
          nhom="m1_them", uu_tien=2, su_kien=[("room_started", {"room_type": "mieu"})])
def _mieu(rng):
    dai = 3.6
    n = so_mau(dai)
    t = thoi_gian(n)
    gio = loc_dai(nhieu(n, rng), 350.0, 1600.0) * np.sin(math.pi * np.clip(t / dai, 0, 1)) ** 2
    gio /= np.max(np.abs(gio)) + 1e-9
    x = ghep((0.0, nc.chuong(hz("C5"), 1.0, 0.9), 0.8), (0.0, nc.chuong(hz("C6"), 1.0, 0.6), 0.25),
             (0.55, nc.chuong(hz("G5"), 1.0, 0.7), 0.55),
             (0.0, nc.mo(620.0, 1.0, rng), 0.35), (1.1, nc.mo(620.0, 0.8, rng), 0.25),
             (0.0, gio, 0.12))
    return x[:so_mau(4.6)] * bao_nha(min(len(x), so_mau(4.6)), 0.4)


@hieu_ung("sfx_ky_nang_quy", "Chuông ngọc 2 nốt — nhận kỹ năng bậc Quý", bus="GiaoDien", dinh_db=-7.0, toi_da=1,
          cao_do=0.0, nhom="m1_them", uu_tien=2, su_kien=[("skill_taken", {"bac": "quy"})])
def _ky_nang_quy(rng):
    return ghep((0.0, nc.chuong(hz("A5"), 1.0, 0.5), 0.8), (0.07, nc.chuong(hz("D6"), 1.0, 0.6), 0.9),
                (0.0, nc.phach(0.6, rng), 0.3))


@hieu_ung("sfx_ky_nang_than", "Trống đồng + chuông ngũ cung đi lên — nhận kỹ năng bậc Thần / Song Kỹ / Thần khí",
          bus="GiaoDien", dinh_db=-3.0, toi_da=1, cao_do=0.0, nhom="m1_them", uu_tien=3, nhuong_nhac=(-4.0, 1.4),
          su_kien=[("skill_taken", {"bac": "than"}), ("skill_taken", {"than_khi": True}), ("relic_gained", {})])
def _ky_nang_than(rng):
    tung = nc.trong_dong(1.0, 64.0, 2.5, f_kl=320.0, rng=rng, tat=0.7)
    than = thich(128.0, 96.0, 0.22, 1.0)
    doan = [(0.0, tung, 0.8), (0.0, than, 0.35), (0.0, kich_hai(than, 5.0, 400.0, 2000.0), 0.45),
            (0.0, tach(rng, 500.0, 2500.0, 0.02, 0.1), 0.5)]
    for i, ten in enumerate(("G5", "A5", "C6", "D6")):
        doan.append((0.08 + 0.075 * i, nc.chuong(hz(ten), 1.0, 0.45 + 0.15 * i), 0.45 + 0.08 * i))
    doan.append((0.08, nc.cong(196.0, 0.5, 1.8, rng), 0.3))
    return ghep(*doan)


@hieu_ung("sfx_trong_danh", "Trống đồng \"tùng\" vang — Thần khí Trống Đồng (sóng âm mỗi 6 s); Mộc Tinh (M4)",
          dinh_db=-4.0, toi_da=2, cach_ms=150, cao_do=0.02, nhom="m1_them", uu_tien=2,
          su_kien=[("skill_proc", {"id": "tk_trong_dong"}),
                   # Chiêng Đồng: tiếng chiêng mỗi 10 s (cùng họ chiêng cửa mở, nhỏ hơn) — xem luật của sfx_cua_mo
                   ])
def _trong_danh(rng):
    tung = nc.trong_dong(1.0, 72.0, 1.6, f_kl=300.0, rng=rng, tat=0.55)
    than = thich(144.0, 104.0, 0.18, 0.9)
    # vòng sóng âm lan ra: nhiễu dải trung nở rồi tắt (đọc được trên loa nhỏ)
    n = so_mau(0.6)
    t = thoi_gian(n)
    vong = loc_dai(nhieu(n, rng), 500.0, 2200.0) * np.sin(math.pi * np.clip(t / 0.6, 0, 1)) ** 2 * np.exp(-t / 0.25)
    vong /= np.max(np.abs(vong)) + 1e-9
    return ghep((0.0, tung, 0.75), (0.0, than, 0.3), (0.0, kich_hai(tung, 4.0, 400.0, 2200.0), 0.45),
                (0.0, kich_hai(than, 5.0, 400.0, 2200.0), 0.55),
                (0.0, tach(rng, 500.0, 2500.0, 0.02, 0.1), 0.7), (0.03, vong, 0.35))


CAN_CHET_CHU_KY = 0.72   # giây mỗi nhịp tim (≈ 83 BPM) — file dài đúng một chu kỳ để lặp liền


@hieu_ung("sfx_can_chet", "Tim đập \"thịch-thịch\" lặp — cận chết (máu ≤ 25%)", dinh_db=-6.0, toi_da=1, cao_do=0.0,
          nhom="m1_them", lap=True, uu_tien=3)
def _can_chet(rng):
    n = so_mau(CAN_CHET_CHU_KY)
    ra = np.zeros(n)
    for vt, luc in ((0.0, 1.0), (0.17, 0.7)):
        # "thịch" 95→55 Hz cho tai nghe/loa lớn + hài dải trung và tiếng đập màng 400–1500 Hz (loa điện thoại cắt
        # dưới ~400 Hz: tai vẫn nghe ra nhịp tim nhờ phần này)
        th = thich(95.0, 55.0, 0.055, 0.3)
        hai = kich_hai(th, 6.0, 400.0, 1800.0)
        k = so_mau(0.04)
        go = loc_dai(nhieu(k, rng), 400.0, 1500.0) * bao_tat(k, 0.001, 0.012)
        go /= np.max(np.abs(go)) + 1e-9
        dat(ra, (th * 0.55 + hai * 0.9) * luc, so_mau(vt + 0.004))
        dat(ra, go * 0.45 * luc, so_mau(vt + 0.004))
    # mép đầu/cuối về 0 để lặp không tách (đuôi nhịp 2 đã tắt hẳn trước cuối chu kỳ)
    return mo_dau(ra, 0.003) * bao_nha(n, 0.02)


# Luật "im lặng" (đứng trước mọi luật cùng loại): sự kiện khớp thì KHÔNG phát gì, kể cả khi có luật chung.
# - sát thương theo thời gian (Cháy, Độc, xoáy nước) nhịp 0,5 s mỗi quái → phát tiếng trúng sẽ thành tiếng ồn liên tục;
# - vạch ngắm mờ (Tôm Binh, `soft`) là gợi ý nhìn, không phải đòn báo trước → không kêu "chú ý" (12 Tôm Binh = kêu liên tục).
LUAT_IM: list[tuple[str, dict]] = [
    ("enemy_hit", {"source": "chay"}),
    ("enemy_hit", {"source": "doc"}),
    ("enemy_hit", {"source": "thuy_nuoc_xoay"}),
    ("telegraph_started", {"soft": True}),
]

# Sự kiện luật âm đang dùng nhưng CHƯA có hằng trong scripts/core/events.gd (đề nghị luồng A, ghi ở bao-cao/giao-viec.md).
# Có hằng rồi thì bỏ khỏi đây (tat_ca.py cũng tự bỏ loại đã có hằng khi sinh danh_sach.json; test chỉ nhắc, không báo lỗi).
# Test chấp nhận các loại này; scripts/audio.gd chỉ phát khi sự kiện thật tới.
SU_KIEN_DE_NGHI: dict[str, str] = {}   # enemy_action, player_dodged, skill_proc đã có hằng (luồng A, M1)

# Sự kiện do scripts/audio.gd tự suy ra (không phải Events.*): báo trước hết giờ mà chủ còn sống = đòn vừa ra.
SU_KIEN_TU_SUY: dict[str, str] = {
    "telegraph_ended": "uid, kind, owner, owner_kind, owner_boss — vạch/vòng/quạt hết giờ, chủ còn sống",
}

# Nhạc theo loại phòng (06 §7.2); id chưa có file thì audio.gd dùng nhạc chương + giảm 6 dB (Miếu/Chợ yên hơn).
NHAC_THEO_PHONG: dict[str, str] = {"phu": "nh_trum", "trum": "nh_trum", "mieu": "nh_lang", "cho": "nh_lang"}
NHAC_MAC_DINH = "nh_c1"
PHONG_YEN = ["mieu", "cho"]

# Lật thẻ theo bậc (05 §4.5, 02 §12): [id, cộng dB, nhân cao độ] — lớp ui gọi AmThanh.play_card_flip(bac).
# 02 §12 "Quý viền xanh ngọc, Thần viền vàng + tiếng trống đồng": trống đồng chỉ cho Thần; Quý có chuông ngọc nhỏ riêng.
# Chọn thẻ: ui phát sfx_chon_the (mõ, phản hồi chạm); audio.gd thêm lớp theo bậc khi skill_taken tới (sfx_ky_nang_*).
THE_THEO_BAC: dict[str, list] = {
    "thuong": [["sfx_the_lat", 0.0, 1.0]],
    "quy": [["sfx_the_lat", 0.0, 1.0], ["sfx_the_quy", 0.0, 1.0]],   # Quý: chuông ngọc nhỏ, KHÔNG trống đồng
    "than": [["sfx_the_lat", 0.0, 1.0], ["sfx_the_hiem", 0.0, 1.0]],
}

# Cận chết: vào khi máu ≤ vao, ra khi > ra (trễ để không bật tắt liên tục quanh ngưỡng).
CAN_CHET = {"id": "sfx_can_chet", "vao": 0.25, "ra": 0.32, "db": -5.0, "nhac_db": -3.0}

# Trộn giữa các bus (dB cộng thêm vào thanh âm lượng của người chơi). Nhạc −18 LUFS; hiệu ứng combat đỉnh −3…−10 dBFS.
# Nhạc mặc định 70% (−3,1 dB) + −2 dB → ≈ −23 LUFS khi đánh: tiếng trúng/chết luôn nổi trên nhạc ở loa điện thoại.
# Giao diện −2 dB: tiếng nút/thẻ không to hơn tiếng trận.
BUS = {"Nhac": {"mac_dinh": 0.7, "tron_db": -2.0},
       "HieuUng": {"mac_dinh": 0.9, "tron_db": 0.0},
       "GiaoDien": {"mac_dinh": 0.9, "tron_db": -2.0}}


# ---------------------------------------------------------------------------
# M2 — Ngư Tinh (trùm chương 1, phòng 20): chuyển pha 66%/33% (03 §3.3). Thuồng Luồng (M1) không chuyển pha.
# Đã sinh sẵn (luật sự kiện đã nối) để M2 chỉ cần chấm lại, không phải viết mới.
# ---------------------------------------------------------------------------
@hieu_ung("sfx_trum_chuyen_pha", "Cồng lớn — trùm chuyển pha", dinh_db=-3.0, toi_da=1, cao_do=0.0, nhom="m2",
          uu_tien=3, nhuong_nhac=(-4.0, 1.5), su_kien=[("phase_changed", {})])
def _trum_chuyen_pha(rng):
    lon = nc.cong(110.0, 1.0, 3.0, rng)
    tren = nc.cong(220.0, 0.7, 2.2, rng)
    trong = nc.trong_dong(1.0, 58.0, 2.5, rng=rng, tat=0.8)
    return ghep((0.0, trong, 0.7), (0.0, lon, 0.9), (0.0, kich_hai(lon, 4.0, 400.0, 2500.0), 0.3), (0.0, tren, 0.5),
                (0.0, tach(rng, 500.0, 2500.0, 0.03, 0.15), 0.4))


@hieu_ung("sfx_trum_gam", "Gầm (nhiễu + FM trầm) — trùm xuất hiện (Thuồng Luồng, Ngư Tinh), đòn có tiếng gầm",
          dinh_db=-3.0, toi_da=1, cao_do=0.03, nhom="m1_them", uu_tien=3, nhuong_nhac=(-5.0, 1.2), cach_ms=800,
          su_kien=[("boss_roar", {}), ("boss_appeared", {}), ("enemy_spawn_started", {"boss": True})])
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
    "sfx_the_quy": "chuông A5–E6 — " + _NGU_CUNG + "; giữ ±2%",
    "sfx_chon_the": "mõ ở cao độ của bộ gõ trong nhạc; giữ ±2%",
    "sfx_cua_mo": "chiêng G3 + cồng G2 — " + _NGU_CUNG + "; một lần mỗi phòng",
    "sfx_bao_truoc": "hai xung A–E là tín hiệu cảnh báo phải nhận ra ngay; đổi cao độ làm mất tính nhất quán",
    "sfx_ui_cham": "mõ nhỏ giao diện; giữ ±3%",
    "sfx_hoi_mau": "sáo C5–D5–F5–G5 — " + _NGU_CUNG,
    "sfx_trum_chet": "cồng G2/G3/D4 — " + _NGU_CUNG + "; một lần mỗi trùm",
    "sfx_trum_chuyen_pha": "cồng A2/A3 — " + _NGU_CUNG + "; một lần mỗi pha",
    "sfx_trum_gam": "gầm của trùm, một lần mỗi đòn; giữ ±3%",
    "sfx_nuoc_troi": "đòn trùm một lần mỗi chu kỳ, có tiếng gầm; giữ ±3%",
    "sfx_mieu": "chuông C5/G5/C6 — " + _NGU_CUNG + "; một lần mỗi Miếu",
    "sfx_ky_nang_quy": "chuông A5–D6 — " + _NGU_CUNG,
    "sfx_ky_nang_than": "trống đồng + chuông G5–A5–C6–D6 — " + _NGU_CUNG,
    "sfx_trong_danh": "trống đồng — cao độ thân trống trùng bộ gõ trong nhạc; giữ ±2%",
    "sfx_can_chet": "nhịp tim lặp liên tục — đổi cao độ mỗi lần bật nghe như đổi người; giữ nguyên",
}


def sinh(hu: HieuUng, seed: int) -> np.ndarray:
    """Tạo tín hiệu cuối của một hiệu ứng: gọi hàm, bỏ DC, lọc cao 25 Hz, cắt lặng đuôi, chuẩn hóa đỉnh thật."""
    from chung import chuan_hoa_dinh
    rng = np.random.default_rng(seed)
    x = np.asarray(hu.ham(rng), dtype=np.float64)
    x = loc_cao(x - x.mean(), 25.0)
    x = mo_dau(x, 0.0015)
    if not hu.lap:
        x = cat_lang(x, -66.0)   # âm lặp giữ đúng độ dài một chu kỳ (không cắt đuôi lặng)
    else:
        x = x * bao_nha(len(x), 0.01)
    return chuan_hoa_dinh(x, hu.dinh_db)
