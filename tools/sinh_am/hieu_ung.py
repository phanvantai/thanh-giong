# -*- coding: utf-8 -*-
"""Hiệu ứng âm thanh (06 §7.3). Mỗi hiệu ứng là một hàm `(rng) -> np.ndarray` đăng ký bằng @hieu_ung(...).

Siêu dữ liệu đi kèm (ghi vào assets/am/danh_sach.json, src/audio.gd đọc):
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
- `su_kien`: sự kiện mô phỏng (hằng `Events.*` ở src/core/events.gd) tự phát âm này — audio.gd tự nghe
  RunController (`events_emitted`) và bổ sung trường đọc từ World (kind/boss của quái, `soft` của báo trước, `bac` của
  kỹ năng...). Điều kiện là các trường phải bằng (vd. enemy_hit có crit = true → sfx_chi_mang); phần tử thứ ba (tùy chọn)
  `{"db", "cao_do"}` đổi âm lượng/cao độ cho riêng luật đó (một file, nhiều biến thể). Âm giao diện không gắn sự kiện —
  lớp ui gọi `AmThanh.play(id)` / `AmThanh.play_card_flip(bac)`.
- `uu_tien` (0–3): hết kênh thì cướp kênh ưu tiên thấp nhất; tiếng ưu tiên ≥ 2 không bị trần số tiếng mới mỗi khung.
- `nhuong_nhac` (dB, giây): bus Nhac lùi xuống chừng đó khi tiếng này phát (trùm chết, Hóa Rồng, trúng đòn).
- `chuoi`: cao độ leo dần khi cùng id phát liên tiếp (vỏ sò bay về sau khi sạch phòng).
- `kem`: tiếng phát kèm (cùng khung) mỗi lần tiếng này phát được — một sự kiện chỉ khớp một luật, nên lớp chung cho nhiều
  tiếng (nhũ vàng của Hóa Rồng / kỹ năng Thần) đi bằng `kem` thay vì nướng vào từng file. Tiếng kèm không kéo kèm tiếp
  và phát ở bus của tiếng chính (bus khai của tiếng kèm chỉ dùng khi gọi riêng).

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
    kem: list | None = None        # tiếng phát kèm mỗi lần tiếng này phát: [[id, cộng dB, nhân cao độ], ...] (vd. nhũ vàng)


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
          uu_tien=3, nhuong_nhac=(-5.0, 1.6), su_kien=[("dragon_started", {})],
          kem=[["sfx_nhu_vang", -1.0, 1.0]])   # 06 §0: khoảnh khắc "đã" = in nhũ vàng → tiếng nhũ đi kèm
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


@hieu_ung("sfx_the_lat", "Lật tờ giấy dó — lật thẻ (phát 3 lần cách 0,08 s)", bus="GiaoDien", dinh_db=-9.0, cach_ms=40,
          toi_da=3)
def _the_lat(rng):
    # Khắc gỗ & Mực (06 §0): thẻ là tờ giấy dó in — lật nghe như giấy dày, xơ, hơi đục (không "tách" nhựa bóng):
    # (a) tiếng sột giấy trượt dưới ngón: nhiễu 1,2–5,5 kHz có nếp nhàu (xung thưa ngẫu nhiên), dâng trong 55 ms;
    # (b) tiếng "phạch" khi mép giấy bật qua: nhiễu 0,7–3 kHz tắt 9 ms + luồng hơi trầm 190 → 120 Hz rất nhỏ;
    # (c) lọc thông thấp 7 kHz — giấy dó mềm, không có sạn cao như giấy couché.
    n = so_mau(0.06)
    t = thoi_gian(n)
    sot = loc_dai(nhieu(n, rng), 1200.0, 5500.0)
    nep = np.zeros(n)
    for _ in range(14):
        vt = int(rng.uniform(0.0, 0.055) * SR)
        k = 30 + int(rng.integers(0, 60))
        if vt + k < n:
            nep[vt:vt + k] += rng.uniform(0.4, 1.0) * np.hanning(k)
    sot = sot * (0.35 + nep) * np.clip(t / 0.055, 0, 1) ** 1.5
    sot /= np.max(np.abs(sot)) + 1e-9
    k = so_mau(0.03)
    phach = loc_dai(nhieu(k, rng), 700.0, 3000.0) * bao_tat(k, 0.0006, 0.009)
    phach /= np.max(np.abs(phach)) + 1e-9
    hoi = thich(190.0, 120.0, 0.025, 0.1)
    x = ghep((0.0, sot, 0.55), (0.052, phach, 1.0), (0.05, hoi, 0.18),
             (0.05, kich_hai(hoi, 4.0, 400.0, 1800.0), 0.12))
    return loc_thap(x, 7000.0)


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


@hieu_ung("sfx_chon_the", "Đóng triện son lên giấy — chọn thẻ, chọn ở Miếu", bus="GiaoDien", dinh_db=-5.0, toi_da=2)
def _chon_the(rng):
    # Dấu triện đỏ son (06 §0, mockup_the): con dấu gỗ ấn xuống tờ giấy trên mặt bàn rồi nhấc lên:
    # (a) "thịch" con dấu chạm bàn qua lớp giấy 170 → 110 Hz + hài dải trung (loa điện thoại);
    # (b) tiếng gỗ chạm — cộng hưởng ngắn 520/1370 Hz của khối gỗ, tắt 25 ms (họ mõ nhưng đục, không "cốc" vang);
    # (c) giấy bị nén: sột ngắn 1,5–5 kHz 30 ms;
    # (d) nhấc dấu lên ở 0,11 s: tiếng "tách" dính của mực son 2–6 kHz rất nhỏ.
    th = thich(170.0, 110.0, 0.035, 0.2)
    go = kim_loai(520.0, 0.025, (1.0, 2.63, 4.1), (1.0, 0.5, 0.2))
    k = so_mau(0.04)
    giay = loc_dai(nhieu(k, rng), 1500.0, 5000.0) * bao_tat(k, 0.002, 0.012)
    giay /= np.max(np.abs(giay)) + 1e-9
    k2 = so_mau(0.025)
    tach_muc = loc_dai(nhieu(k2, rng), 2000.0, 6000.0) * np.hanning(k2)
    tach_muc /= np.max(np.abs(tach_muc)) + 1e-9
    return ghep((0.0, th, 0.8), (0.0, kich_hai(th, 5.0, 400.0, 2200.0), 0.5), (0.0, go, 0.45),
                (0.0, tach(rng, 600.0, 2500.0, 0.008, 0.05), 0.5), (0.004, giay, 0.35), (0.11, tach_muc, 0.18))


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
                   ("enemy_hit", {"source": "song_rong"}, {"db": 2.0, "cao_do": 0.85}),
                   # Cá Kiếm húc lao xuống mép nước sâu `~`: nước quất + bịch, trầm (huc.gd phát enemy_action "dam" + tile;
                   # 2 điều kiện → đứng trước luật chung {action: dam} của sfx_dam_da)
                   ("enemy_action", {"action": "dam", "tile": "nuoc_sau"}, {"db": -1.0, "cao_do": 0.8})])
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
          su_kien=[("skill_taken", {"bac": "than"}), ("skill_taken", {"than_khi": True}), ("relic_gained", {})],
          kem=[["sfx_nhu_vang", -4.0, 1.0]])   # bậc Thần / Song Kỹ in nhũ vàng (06 §0)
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
                   # 1.1 Cánh Hạ (kết Áo Lông Tiên của Âu Cơ, sự kiện dragon_wave kieu "tien"): "tùng" đồng cao hơn — không tiếng sóng rồng
                   ("dragon_wave", {"kieu": "tien"}, {"cao_do": 1.15}),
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


# ---------------------------------------------------------------------------
# M1 Khắc gỗ & thiết kế màn mới (nhóm m1_vat_the): vật tương tác (THIET_KE_MAN §3.4 — vò sành, vò dầu rái nổ, lưới rách,
# cọc đáy, nước nông, bãi triều, sò tai tượng) và nhũ vàng (06 §0: Hóa Rồng, kỹ năng Thần, vành thẻ Thần).
# Chất liệu: gốm sành, gỗ, dây gai, nước — mộc, không tiếng điện tử. Tiếng môi trường lặp theo nhịp phòng (triều 14 s, sò 7,3 s)
# để nhỏ (đỉnh −9…−13 dBFS) và ưu tiên thấp: không được đè tiếng trận.
# ---------------------------------------------------------------------------
def manh_sanh(rng, n: int, so: int, tam: float, tan: float, f_thap: float = 1600.0, f_cao: float = 5200.0) -> np.ndarray:
    """Mảnh sành rơi lách cách: `so` tiếng gõ gốm nhỏ (3 bội không điều hòa, tắt 12–40 ms) rải quanh `tam` s."""
    ra = np.zeros(n)
    for _ in range(so):
        vt = int(abs(rng.normal(tam, tan)) * SR)
        if vt >= n - 400:
            continue
        f = float(rng.uniform(f_thap, f_cao))
        tat = float(rng.uniform(0.012, 0.04))
        g = kim_loai(f, tat, (1.0, 1.52, 2.27), (1.0, 0.5, 0.25))[:so_mau(tat * 4)]
        dat(ra, g * float(rng.uniform(0.25, 1.0)), vt)
    return ra


@hieu_ung("sfx_vo_go", "Cộc gốm sành — đạn trúng vò sành / vò dầu rái (chưa vỡ)", dinh_db=-9.0, cach_ms=45, toi_da=3,
          cao_do=0.06, nhom="m1_vat_the",
          su_kien=[("prop_hit", {"kind": "vo"}),
                   # vò dầu đầy dầu: đục và trầm hơn
                   ("prop_hit", {"kind": "vo_dau"}, {"db": 1.0, "cao_do": 0.78}),
                   # đạn địch đập vào vò (người chơi nấp sau vò): nhỏ hơn 4 dB — báo "vò đang đỡ đạn" mà không lấn tiếng trận
                   ("prop_hit", {"kind": "vo", "side": "enemy"}, {"db": -4.0}),
                   ("prop_hit", {"kind": "vo_dau", "side": "enemy"}, {"db": -3.0, "cao_do": 0.78})])
def _vo_go(rng):
    # thân vò rỗng: cộng hưởng gốm 720 Hz (bội 1,58 / 2,37 / 3,3 — không điều hòa) tắt 50 ms + "bộp" thân 260 → 170 Hz
    gom = kim_loai(720.0, 0.05, (1.0, 1.58, 2.37, 3.3), (1.0, 0.6, 0.4, 0.25))
    than = thich(260.0, 170.0, 0.03, 0.15)
    return ghep((0.0, gom, 0.8), (0.0, than, 0.6), (0.0, kich_hai(than, 5.0, 400.0, 2500.0), 0.35),
                (0.0, tach(rng, 1200.0, 4500.0, 0.006, 0.03), 0.5))


@hieu_ung("sfx_vo_vo", "Sành vỡ loảng xoảng — vò sành vỡ (rơi vỏ sò / Long Khí), vò dầu vỡ", dinh_db=-5.0, cach_ms=60,
          toi_da=2, uu_tien=2, nhom="m1_vat_the",
          su_kien=[("prop_broken", {"kind": "vo"}),
                   ("prop_broken", {"kind": "vo_dau"}, {"db": -2.0, "cao_do": 0.85})])
def _vo_vo(rng):
    dai = 0.75
    n = so_mau(dai)
    t = thoi_gian(n)
    bup = thich(300.0, 150.0, 0.04, 0.3)
    k = so_mau(0.08)
    nut = loc_dai(nhieu(k, rng), 500.0, 5000.0) * bao_tat(k, 0.0005, 0.018)
    nut /= np.max(np.abs(nut)) + 1e-9
    gom = kim_loai(640.0, 0.03, (1.0, 1.58, 2.37, 3.3), (1.0, 0.6, 0.4, 0.25))
    # mảnh văng rồi rơi xuống cát: dày ở 0,05–0,2 s, thưa dần (nảy)
    manh = manh_sanh(rng, n, 34, 0.12, 0.12) * np.exp(-t / 0.35)
    manh /= np.max(np.abs(manh)) + 1e-9
    bui = loc_dai(nhieu(n, rng), 800.0, 3000.0) * np.exp(-t / 0.12) * np.clip(t / 0.01, 0, 1)
    bui /= np.max(np.abs(bui)) + 1e-9
    return ghep((0.0, bup, 0.6), (0.0, kich_hai(bup, 6.0, 400.0, 2500.0), 0.45), (0.0, nut, 0.8), (0.0, gom, 0.5),
                (0.015, manh, 0.6), (0.0, bui, 0.2))


@hieu_ung("sfx_dau_chay", "Xèo dầu rái bắt lửa (0,6 s, dâng dần tới lúc nổ) — vò dầu cháy âm ỉ", dinh_db=-7.0, cach_ms=50,
          toi_da=3, uu_tien=2, nhom="m1_vat_the", su_kien=[("prop_ignited", {})])
def _dau_chay(rng):
    # đúng 0,6 s (= ngòi `vo_dau.chay_giay`, vòng đỏ): xèo cao 2,5–8 kHz + lép bép dày dần + "phừng" trầm dâng; tắt gọn ở
    # cuối để tiếng nổ nối liền (tiếng báo trước chung sfx_bao_truoc vẫn kêu theo vòng đỏ).
    dai = 0.6
    n = so_mau(dai)
    t = thoi_gian(n)
    len_ = np.clip(t / dai, 0, 1)
    xeo = loc_dai(nhieu(n, rng), 2500.0, 8000.0) * (0.25 + 0.75 * len_ ** 1.3)
    xeo /= np.max(np.abs(xeo)) + 1e-9
    lep = np.zeros(n)
    for _ in range(70):
        vt = int(dai * float(rng.uniform(0.0, 1.0)) ** 0.6 * SR)   # dày dần về cuối
        k = 25 + int(rng.integers(0, 70))
        if vt + k < n:
            lep[vt:vt + k] += rng.uniform(0.3, 1.0) * loc_cao(nhieu(k, rng), 1500.0) * np.hanning(k)
    lep /= np.max(np.abs(lep)) + 1e-9
    phung = svf(nhieu(n, rng), 300.0 + 1500.0 * len_ ** 2, 1.2, "dai") * len_ ** 1.5
    phung /= np.max(np.abs(phung)) + 1e-9
    x = tron((xeo, 0.45), (lep, 0.55), (phung, 0.55))
    return x * bao_nha(n, 0.03)


@hieu_ung("sfx_vo_dau_no", "Nổ dầu rái \"ầm — phừng\" + mảnh sành — vò dầu nổ (hai phe)", dinh_db=-3.0, cach_ms=70, toi_da=3,
          uu_tien=3, nhuong_nhac=(-4.0, 0.5), nhom="m1_vat_the",
          su_kien=[("prop_exploded", {}),
                   # 1.2 kết Ngựa Sắt của Thánh Gióng (dragon_wave nhan_vat "thanh_giong"): lửa "ầm — phừng", trầm hơn —
                   # không tiếng sóng vỡ của Hóa Rồng
                   ("dragon_wave", {"nhan_vat": "thanh_giong"}, {"cao_do": 0.9})])
def _vo_dau_no(rng):
    dai = 1.4
    n = so_mau(dai)
    t = thoi_gian(n)
    am = thich(140.0, 48.0, 0.22, 1.2)
    nh = no(rng, dai, 5200.0, 260.0, 0.32)
    nh /= np.max(np.abs(nh)) + 1e-9
    # "phừng": lửa dầu bùng — dải nhiễu quét 400 → 2600 → 700 Hz trong 0,6 s
    k = so_mau(0.7)
    tk = thoi_gian(k)
    fc = 400.0 + 2200.0 * np.exp(-((tk - 0.12) / 0.12) ** 2) + 300.0 * np.exp(-tk / 0.4)
    phung = svf(nhieu(k, rng), fc, 1.0, "dai") * np.clip(tk / 0.03, 0, 1) * np.exp(-np.maximum(tk - 0.15, 0) / 0.22)
    phung /= np.max(np.abs(phung)) + 1e-9
    lach = giot(rng, n, 50, 0.35, 0.3, 1800.0) * np.exp(-t / 0.5)
    manh = manh_sanh(rng, n, 18, 0.18, 0.15, 1400.0, 4200.0) * np.exp(-t / 0.4)
    manh /= np.max(np.abs(manh)) + 1e-9
    return ghep((0.0, am, 0.85), (0.0, kich_hai(am, 6.0, 400.0, 2500.0), 0.45), (0.0, nh, 0.8),
                (0.0, tach(rng, 600.0, 3000.0, 0.03, 0.15), 0.5), (0.02, phung, 0.55), (0.05, lach, 0.3),
                (0.03, manh, 0.35))


@hieu_ung("sfx_luoi_rach", "Dây gai đứt phựt phựt — Hóa Rồng xé lưới chài", dinh_db=-7.0, cach_ms=90, toi_da=2,
          nhom="m1_vat_the", su_kien=[("prop_broken", {"kind": "luoi"})])
def _luoi_rach(rng):
    dai = 0.4
    n = so_mau(dai)
    t = thoi_gian(n)
    # sột soạt của lưới bị kéo căng
    sot = loc_dai(nhieu(n, rng), 1800.0, 6000.0) * (0.5 + 0.5 * np.abs(np.sin(2 * math.pi * 23.0 * t))) \
        * np.sin(math.pi * np.clip(t / dai, 0, 1)) ** 1.5
    sot /= np.max(np.abs(sot)) + 1e-9
    doan = [(0.0, sot, 0.3)]
    vt = 0.03
    for i in range(5):
        # mỗi sợi đứt: "phựt" (nhiễu 1–4 kHz tắt 8 ms) + dây bật ngắn (Karplus–Strong, cao độ ngẫu nhiên)
        k = so_mau(0.04)
        phut = loc_dai(nhieu(k, rng), 1000.0, 4000.0) * bao_tat(k, 0.0004, 0.008)
        phut /= np.max(np.abs(phut)) + 1e-9
        f = float(rng.uniform(320.0, 620.0))
        bat = nc.day_gay(f, 0.12, 1.0, 0.8, rng) * bao_tat(so_mau(0.12), 0.001, 0.03)
        doan.append((vt, phut, 0.9 - 0.1 * i))
        doan.append((vt, bat, 0.35))
        vt += float(rng.uniform(0.035, 0.07))
    return ghep(*doan)


@hieu_ung("sfx_coc", "Cốc gỗ + kẽo kẹt — Cá Kiếm húc trúng cọc đáy (choáng; cọc không gãy)", dinh_db=-5.0, cach_ms=100, toi_da=2,
          uu_tien=2, nhom="m1_vat_the",
          # nguồn: huc.gd `_end_dash` phát `enemy_action` "dam" + `tile` = ô chặn trước mặt (Grid.TILE_NAMES)
          su_kien=[("enemy_action", {"action": "dam", "tile": "coc"})])
def _coc(rng):
    # cọc tre/gỗ đóng sâu: "cốc" rỗng 420/1100 Hz + thân rung kẽo kẹt (dải hẹp quét xuống, rung 38 Hz).
    # Không có lớp "rắc" thớ gỗ: cọc đáy không phá được (THIET_KE_MAN §3.4) — tiếng gãy sẽ báo sai là cọc đã gãy.
    coc = kim_loai(420.0, 0.07, (1.0, 2.62, 4.4), (1.0, 0.55, 0.25))
    than = thich(210.0, 115.0, 0.05, 0.3)
    k = so_mau(0.28)
    tk = thoi_gian(k)
    keo = svf(nhieu(k, rng), 950.0 - 350.0 * tk / 0.28, 8.0, "dai") * (0.55 + 0.45 * np.sin(2 * math.pi * 38.0 * tk)) \
        * bao_tat(k, 0.02, 0.12)
    keo /= np.max(np.abs(keo)) + 1e-9
    return ghep((0.0, coc, 0.8), (0.0, than, 0.6), (0.0, kich_hai(than, 5.0, 400.0, 2500.0), 0.4),
                (0.0, tach(rng, 800.0, 3500.0, 0.006, 0.04), 0.5), (0.04, keo, 0.3))


@hieu_ung("sfx_dam_da", "Rầm đục + sỏi lăn — Cá Kiếm húc vào đá / vách / cửa đóng (choáng)", dinh_db=-6.0, cach_ms=100,
          toi_da=2, uu_tien=1, nhom="m1_vat_the",
          su_kien=[("enemy_action", {"action": "dam"})])   # tuong, cua, ô chặn khác (coc / nuoc_sau có luật riêng)
def _dam_da(rng):
    dai = 0.5
    n = so_mau(dai)
    t = thoi_gian(n)
    th = thich(180.0, 70.0, 0.08, 0.45)
    nh = loc_thap(nhieu(n, rng), 1500.0) * bao_tat(n, 0.001, 0.05)
    nh /= np.max(np.abs(nh)) + 1e-9
    soi = giot(rng, n, 16, 0.12, 0.08, 1300.0) * np.exp(-t / 0.2)
    return ghep((0.0, th, 0.7), (0.0, kich_hai(th, 6.0, 400.0, 2500.0), 0.7), (0.0, nh, 0.5),
                (0.0, tach(rng, 500.0, 2200.0, 0.012, 0.06), 0.6), (0.02, soi, 0.3))


@hieu_ung("sfx_loi_nuoc", "Bì bõm — Long Quân lội nước nông / bãi triều đang dâng (mỗi bước)", dinh_db=-12.0, cach_ms=120,
          toi_da=2, uu_tien=0, cao_do=0.1, nhom="m1_vat_the",
          # audio.gd tự suy `player_waded` (đọc ô dưới chân mỗi khung: `grid.is_shallow`) — mỗi LOI_NUOC.buoc_px px một bước;
          # bước đầu xuống nước (`vao`) to hơn và trầm hơn
          su_kien=[("player_waded", {"vao": True}, {"db": 3.0, "cao_do": 0.88}), ("player_waded", {})])
def _loi_nuoc(rng):
    dai = 0.26
    n = so_mau(dai)
    t = thoi_gian(n)
    k = so_mau(0.12)
    toe = loc_dai(nhieu(k, rng), 500.0, 3500.0) * bao_tat(k, 0.008, 0.045)
    toe /= np.max(np.abs(toe)) + 1e-9
    f0 = float(rng.uniform(320.0, 420.0))
    giot_ = giot(rng, n, 10, 0.09, 0.05, 2500.0) * np.exp(-t / 0.12)
    return ghep((0.0, toe, 0.8), (0.01, bloop(f0, f0 * 2.1, 0.05), 0.45), (0.04, bloop(f0 * 1.4, f0 * 2.6, 0.035), 0.25),
                (0.0, giot_, 0.3))


@hieu_ung("sfx_trieu_bao", "Bọt xô rì rào dâng dần (1 s) — bãi triều sắp dâng", dinh_db=-11.0, toi_da=1, cach_ms=500,
          nhom="m1_vat_the", su_kien=[("tide_changed", {"state": "bao_truoc"})])
def _trieu_bao(rng):
    dai = 1.1
    n = so_mau(dai)
    t = thoi_gian(n)
    len_ = np.clip(t / 1.0, 0, 1)
    xo = svf(nhieu(n, rng), 600.0 + 1900.0 * len_, 0.8, "thap") * len_ ** 1.2
    xo /= np.max(np.abs(xo)) + 1e-9
    bot = np.zeros(n)
    for _ in range(120):
        vt = int(dai * float(rng.uniform(0.0, 1.0)) ** 0.5 * SR)
        k = 20 + int(rng.integers(0, 50))
        if vt + k < n:
            bot[vt:vt + k] += rng.uniform(0.2, 1.0) * loc_cao(nhieu(k, rng), 3000.0) * np.hanning(k)
    bot *= len_
    bot /= np.max(np.abs(bot)) + 1e-9
    x = tron((xo, 0.7), (bot, 0.35))
    return x * bao_nha(n, 0.12)


@hieu_ung("sfx_trieu_dang", "Sóng tràn ào lên bãi — triều dâng (bãi `t` thành nước nông)", dinh_db=-9.0, toi_da=1,
          cach_ms=500, nhom="m1_vat_the", su_kien=[("tide_changed", {"state": "dang"})])
def _trieu_dang(rng):
    dai = 1.6
    n = so_mau(dai)
    t = thoi_gian(n)
    fc = 500.0 + 2700.0 * np.exp(-((t - 0.3) / 0.25) ** 2) + 400.0 * np.exp(-t / 0.8)
    ao = svf(nhieu(n, rng), fc, 0.8, "thap") * np.clip(t / 0.15, 0, 1) * np.exp(-np.maximum(t - 0.35, 0) / 0.45)
    ao /= np.max(np.abs(ao)) + 1e-9
    bot = giot(rng, n, 60, 0.6, 0.35, 2800.0) * np.exp(-np.maximum(t - 0.3, 0) / 0.6)
    bot /= np.max(np.abs(bot)) + 1e-9
    x = tron((ao, 0.85), (bot, 0.3))
    return x * bao_nha(n, 0.2)


@hieu_ung("sfx_trieu_rut", "Nước rút rỉ rả + óc ách — triều rút (cả lúc sạch phòng)", dinh_db=-12.0, toi_da=1, cach_ms=500,
          nhom="m1_vat_the", su_kien=[("tide_changed", {"state": "kho"})])
def _trieu_rut(rng):
    dai = 1.3
    n = so_mau(dai)
    t = thoi_gian(n)
    rut = svf(nhieu(n, rng), 1800.0 * (400.0 / 1800.0) ** np.clip(t / dai, 0, 1), 0.9, "thap") \
        * np.clip(t / 0.08, 0, 1) * np.exp(-t / 0.55)
    rut /= np.max(np.abs(rut)) + 1e-9
    doan = [(0.0, rut, 0.7)]
    vt = 0.1
    for i in range(8):
        f0 = float(rng.uniform(220.0, 480.0))
        doan.append((vt, bloop(f0, f0 * 2.3, float(rng.uniform(0.04, 0.07))), 0.45 - 0.04 * i))
        vt += float(rng.uniform(0.08, 0.15))
    doan.append((0.05, giot(rng, n, 30, 0.45, 0.3, 2600.0) * np.exp(-t / 0.7), 0.25))
    x = ghep(*doan)
    return x * bao_nha(len(x), 0.15)


@hieu_ung("sfx_so_mo", "Vỏ sò kẽo kẹt hé + bọt — sò tai tượng mở (2 s, bắn trúng nhả ngọc)", dinh_db=-13.0, toi_da=1,
          cach_ms=500, uu_tien=0, nhom="m1_vat_the", su_kien=[("clam_changed", {"state": "mo"})])
def _so_mo(rng):
    k = so_mau(0.3)
    tk = thoi_gian(k)
    ket = svf(nhieu(k, rng), 620.0 - 220.0 * tk / 0.3, 9.0, "dai") * (0.5 + 0.5 * np.sign(np.sin(2 * math.pi * 42.0 * tk))) \
        * bao_tat(k, 0.03, 0.15)
    ket = loc_thap(ket, 3000.0)
    ket /= np.max(np.abs(ket)) + 1e-9
    doan = [(0.0, ket, 0.8), (0.0, kich_hai(ket, 3.0, 500.0, 2500.0), 0.2)]
    for i in range(3):
        f0 = float(rng.uniform(400.0, 650.0))
        doan.append((0.18 + 0.07 * i, bloop(f0, f0 * 2.2, 0.04), 0.4))
    return ghep(*doan)


@hieu_ung("sfx_so_ngoc", "Ngọc trai lóc cóc + chuông ngọc — bắn trúng sò đang mở (+8 Long Khí)", dinh_db=-7.0, toi_da=2,
          cach_ms=60, cao_do=0.02, uu_tien=2, nhom="m1_vat_the", su_kien=[("clam_pearl", {})])
def _so_ngoc(rng):
    # ngọc nhả ra: "lục" bọt + hai chuông G6 → C7 (ngũ cung, họ Long Khí) + lóc cóc ngọc lăn
    lan = manh_sanh(rng, so_mau(0.3), 5, 0.12, 0.06, 2500.0, 4000.0)
    lan /= np.max(np.abs(lan)) + 1e-9
    x = ghep((0.0, bloop(500.0, 1300.0, 0.05), 0.5), (0.0, tach(rng, 1500.0, 5000.0, 0.008, 0.04), 0.35),
             (0.03, nc.chuong(hz("G6"), 1.0, 0.35), 0.7), (0.1, nc.chuong(hz("C7"), 1.0, 0.45), 0.6), (0.06, lan, 0.3))
    n = min(len(x), so_mau(1.1))   # đuôi chuông > 1,1 s đã dưới −40 dB: cắt cho gọn ngân sách 6 MB
    return x[:n] * bao_nha(n, 0.3)


@hieu_ung("sfx_nhu_vang", "Nhũ vàng: lá kim nhũ sột soạt + rải chuông đồng lấp lánh — kèm Hóa Rồng, kỹ năng Thần, thẻ Thần",
          dinh_db=-9.0, toi_da=2, cach_ms=150, cao_do=0.0, uu_tien=2, nhom="m1_vat_the",
          # 1.1 Áo Lông Tiên (dragon_started kieu "tien"): nhũ vàng một mình, to hơn — Âu Cơ không gầm rồng
          su_kien=[("dragon_started", {"kieu": "tien"}, {"db": 4.0})])
def _nhu_vang(rng):
    # Khác sfx_quai_hien (sin cao ngẫu nhiên): rải 8 nốt ngũ cung đi lên C6 → F7 nhanh (25 ms) bằng chuông đồng có bội
    # không điều hòa (ấm, "vàng"), + lá nhũ sột soạt (xung thưa 4–10 kHz), + đuôi hai bội lệch nhau đập 6 Hz (lung linh, không
    # có quầng — đúng luật "nhũ in" của 06 §0).
    dai = 1.3
    n = so_mau(dai)
    t = thoi_gian(n)
    doan = []
    for i, ten in enumerate(("C6", "D6", "F6", "G6", "A6", "C7", "D7", "F7")):
        doan.append((0.02 + 0.025 * i, nc.chuong(hz(ten), 1.0, 0.25 + 0.04 * i), 0.55 + 0.04 * i))
    rai = ghep(*doan)
    la = np.zeros(n)
    for _ in range(90):
        vt = int(abs(rng.normal(0.3, 0.28)) * SR)
        k = 15 + int(rng.integers(0, 40))
        if vt + k < n:
            la[vt:vt + k] += rng.uniform(0.2, 1.0) * loc_dai(nhieu(k, rng), 4000.0, 10000.0) * np.hanning(k)
    la *= np.exp(-t / 0.6)
    la /= np.max(np.abs(la)) + 1e-9
    f = hz("C7")
    duoi = (np.sin(2 * math.pi * f * 2.76 * t) + np.sin(2 * math.pi * (f * 2.76 + 6.0) * t)) * 0.5 \
        * np.clip((t - 0.2) / 0.2, 0, 1) * np.exp(-np.maximum(t - 0.4, 0) / 0.35)
    x = ghep((0.0, rai, 0.8), (0.0, la, 0.35), (0.0, duoi, 0.12))
    return x[:n] * bao_nha(n, 0.15)


# Nước nông: AmThanh tự suy `player_waded` mỗi `buoc_px` px Long Quân đi trong ô nước nông (`,`, `t` đang dâng). Tốc chạy
# 72 px/s × 0,75 trong nước = 54 px/s → một tiếng bì bõm ≈ 0,37 s (≈ 2,7 tiếng/s, không thành tiếng ồn liền).
LOI_NUOC = {"buoc_px": 20.0}


# Luật "im lặng" (đứng trước mọi luật cùng loại): sự kiện khớp thì KHÔNG phát gì, kể cả khi có luật chung.
# - sát thương theo thời gian (Cháy, Độc, xoáy nước) nhịp 0,5 s mỗi quái → phát tiếng trúng sẽ thành tiếng ồn liên tục;
# - vạch ngắm mờ (Tôm Binh, `soft`) là gợi ý nhìn, không phải đòn báo trước → không kêu "chú ý" (12 Tôm Binh = kêu liên tục).
LUAT_IM: list[tuple[str, dict]] = [
    ("enemy_hit", {"source": "chay"}),
    ("enemy_hit", {"source": "doc"}),
    ("enemy_hit", {"source": "thuy_nuoc_xoay"}),
    ("telegraph_started", {"soft": True}),
    # vò dầu nổ trúng quái: tiếng nổ sfx_vo_dau_no đã phủ — không thêm 3–6 tiếng trúng chồng lên (tiếng quái chết vẫn kêu)
    ("enemy_hit", {"source": "vo_dau"}),
    # đòn làm vỡ vò: Props phát prop_hit (hp 0) ngay trước prop_broken → chỉ để tiếng vỡ, không "cộc" chồng lên
    ("prop_hit", {"hp": 0}),
]

# Sự kiện luật âm đang dùng nhưng CHƯA có hằng trong src/core/events.gd (đề nghị luồng A, ghi ở bao-cao/giao-viec.md).
# Có hằng rồi thì bỏ khỏi đây (tat_ca.py cũng tự bỏ loại đã có hằng khi sinh danh_sach.json; test chỉ nhắc, không báo lỗi).
# Test chấp nhận các loại này; src/audio.gd chỉ phát khi sự kiện thật tới.
SU_KIEN_DE_NGHI: dict[str, str] = {}   # enemy_action, player_dodged, skill_proc đã có hằng (luồng A, M1)

# Sự kiện do src/audio.gd tự suy ra (không phải Events.*): báo trước hết giờ mà chủ còn sống = đòn vừa ra.
SU_KIEN_TU_SUY: dict[str, str] = {
    "telegraph_ended": "uid, kind, owner, owner_kind, owner_boss — vạch/vòng/quạt hết giờ, chủ còn sống",
    "player_waded": "vao (bước đầu xuống nước), tile — mỗi LOI_NUOC.buoc_px px Long Quân đi trong ô nước nông / triều dâng",
}

# Nhạc theo loại phòng (06 §7.2); id chưa có file thì audio.gd dùng nhạc chương + giảm 6 dB (Miếu/Chợ yên hơn).
NHAC_THEO_PHONG: dict[str, str] = {"phu": "nh_trum", "trum": "nh_trum", "mieu": "nh_lang", "cho": "nh_lang"}
NHAC_MAC_DINH = "nh_c1"
# Màn không có RunController (Khởi động, Làng, Chọn chương — 06 §7.2): AmThanh.play_village_music() phát bản này.
NHAC_LANG = "nh_lang"
# Tranh truyện, lời kết (06 §7.2 "Rồng Tiên", bản lặp): lớp ui gọi AmThanh.play_ending_music() — sau khi lượt cuối đã
# hết (run_ended) hoặc khi không có RunController.
NHAC_KET = "nh_ket"
# Kết quả lượt (sự kiện run_ended, trường result) → đoạn ngắn không lặp (06 §7.2). Hết lát cắt M1 (`het_lat_cat`) là
# "qua phòng" có triện mặt trời như thắng (run_overlay) → cùng st_thang. `bo` (bỏ lượt) không có → nhạc tắt dần.
NHAC_KET_QUA: dict[str, str] = {"thang": "st_thang", "het_lat_cat": "st_thang", "thua": "st_thua"}
PHONG_YEN = ["mieu", "cho"]

# Lật thẻ theo bậc (05 §4.5, 02 §12): [id, cộng dB, nhân cao độ] — lớp ui gọi AmThanh.play_card_flip(bac).
# 02 §12 "Quý viền xanh ngọc, Thần viền vàng + tiếng trống đồng": trống đồng chỉ cho Thần; Quý có chuông ngọc nhỏ riêng.
# play_card_flip phát cả bộ ở bus GiaoDien (kể cả sfx_nhu_vang vốn ở HieuUng) — một thanh âm lượng cho cả thẻ.
# Chọn thẻ: ui phát sfx_chon_the (đóng triện son, phản hồi chạm); audio.gd thêm lớp theo bậc khi skill_taken tới (sfx_ky_nang_*).
THE_THEO_BAC: dict[str, list] = {
    "thuong": [["sfx_the_lat", 0.0, 1.0]],
    "quy": [["sfx_the_lat", 0.0, 1.0], ["sfx_the_quy", 0.0, 1.0]],   # Quý: chuông ngọc nhỏ, KHÔNG trống đồng
    "than": [["sfx_the_lat", 0.0, 1.0], ["sfx_the_hiem", 0.0, 1.0], ["sfx_nhu_vang", -6.0, 1.0]],   # vành nhũ vàng (06 §0)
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
# Bản 1.2 "Ngựa sắt" (docs/11 §2 #3): Ngựa Sắt của Thánh Gióng dùng đúng lõi Hóa Rồng (`kieu` "rong") nên sự kiện
# giống hệt — audio.gd thêm trường `nhan_vat` (đọc từ World) vào dragon_started / dragon_wave khi KHÔNG phải Long Quân,
# luật `{"nhan_vat": "thanh_giong"}` đứng trước luật chung → Gióng không gầm rồng, không sóng vỡ.
# ---------------------------------------------------------------------------
@hieu_ung("sfx_vo_ngua", "Vó ngựa sắt phi \"cộc-cộc-CỘC\" + lửa phụt — Thánh Gióng cưỡi Ngựa Sắt (thay tiếng gầm Hóa Rồng)",
          dinh_db=-3.0, toi_da=1, cao_do=0.03, nhom="m1_them", uu_tien=3, nhuong_nhac=(-5.0, 1.6),
          su_kien=[("dragon_started", {"nhan_vat": "thanh_giong"})],
          kem=[["sfx_nhu_vang", -4.0, 1.0]])   # 06 §0: khoảnh khắc "đã" = in nhũ vàng, như Hóa Rồng
def _vo_ngua(rng):
    dai = 2.0
    n = so_mau(dai)
    t = thoi_gian(n)
    ra = np.zeros(n)
    # 3 nhịp phi nước đại (mỗi nhịp 3 vó so le "cộc-cộc-CỘC"), dồn nhanh dần; vó sắt = thịch trầm + keng sắt không điều
    # hòa (gang đúc: bội 1 : 2,3 : 3,9 : 5,6) + tách giòn — phần nghe được trên loa điện thoại là keng và tách
    vt = 0.0
    for nhip, cach in enumerate((0.30, 0.26, 0.22)):
        for k, luc in enumerate((0.55, 0.7, 1.0)):
            f_keng = 1450.0 + 180.0 * float(rng.uniform(-1, 1)) - 120.0 * k
            vo = tron((thich(150.0, 55.0, 0.05, 0.3), 0.9),
                      (kim_loai(f_keng, 0.06, (1.0, 2.3, 3.9, 5.6), (1.0, 0.55, 0.3, 0.15)), 0.55),
                      (tach(rng, 900.0, 4000.0, 0.008, 0.05), 0.6))
            dat(ra, vo * luc * (0.8 + 0.1 * nhip), so_mau(vt + k * cach * 0.28))
        vt += cach
    # lửa phụt (miệng ngựa sắt phun lửa — N7): dải nhiễu quét 500 → 3200 → 900 Hz bùng ở 0,75 s + lép bép tắt dần
    t0 = 0.72
    k = so_mau(dai - t0)
    tk = thoi_gian(k)
    fc = 500.0 + 2700.0 * np.exp(-((tk - 0.1) / 0.14) ** 2) + 400.0 * np.exp(-tk / 0.5)
    phut = svf(nhieu(k, rng), fc, 0.9, "dai") * np.clip(tk / 0.04, 0, 1) * np.exp(-np.maximum(tk - 0.18, 0) / 0.35)
    phut /= np.max(np.abs(phut)) + 1e-9
    gam = loc_dai(nhieu(k, rng), 150.0, 600.0) * np.clip(tk / 0.05, 0, 1) * np.exp(-tk / 0.4)
    gam /= np.max(np.abs(gam)) + 1e-9
    lep = np.zeros(k)
    for _ in range(45):
        v = int(abs(rng.normal(0.25, 0.3)) * SR)
        m = 25 + int(rng.integers(0, 70))
        if v + m < k:
            lep[v:v + m] += rng.uniform(0.3, 1.0) * loc_cao(nhieu(m, rng), 1500.0) * np.hanning(m)
    lep *= np.exp(-tk / 0.5)
    lep /= np.max(np.abs(lep)) + 1e-9
    lua = tron((phut, 0.8), (gam, 0.35), (lep, 0.35))
    dat(ra, lua, so_mau(t0))
    trong = nc.trong_dong(0.9, 60.0, 1.6, rng=rng)   # một "tùng" đồng cùng lúc lửa bùng: ngựa sắt nặng, đúc đồng
    dat(ra, trong * 0.55, so_mau(t0))
    ra /= np.max(np.abs(ra)) + 1e-9
    return ra * bao_nha(n, 0.2)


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
    "sfx_so_ngoc": "chuông G6–C7 — " + _NGU_CUNG + "; giữ ±2%",
    "sfx_vo_ngua": "keng vó sắt + trống đồng; một lần mỗi Ngựa Sắt; giữ ±3%",
    "sfx_nhu_vang": "rải chuông ngũ cung C6–F7 — " + _NGU_CUNG + "; phát kèm tiếng chính (đã đổi cao độ riêng)",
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
