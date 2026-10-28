#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Vật tương tác CHƯƠNG 2 (đêm Long Biên, hang cáo) kiểu khắc gỗ — lớp vỏ chương 2 của sáu kiểu vật thể dùng chung
(THIET_KE_MAN §4.1, §4.3; luật §3.4). Cùng quy ước kgd_vat_the: texture ×4, `ti_le` 0,25, `chan_px` = giữa đáy ô trong khung,
`hoat_canh` TRÙNG tên tờ chương 1 mà mỗi tờ thay (world_view `_update_props` chọn khung theo tên).

Tờ (assets/vat_the/):
  c2_thung_tre.png `o` thúng tre đậy rơm (thay vo_sanh):      0 nguyên · 1 rách (hp 2) · 2 rách nặng (hp 1) · 3 nan vỡ + rơm rải sàn
  c2_den_dau.png   `x` đèn dầu đất nung đổ (thay vo_dau):     0 nguyên · 1 nứt rỉ dầu · 2–3 cháy âm ỉ (nhấp) · 4 vết cháy sau nổ
  c2_long_chim.png `z` lồng chim cáo nhốt (thay so_tai_tuong): 0–2 lồng nguyên có chim (2: chim vỗ cánh, cửa hé — "bắn đi") ·
                   3 lồng vỡ toang, chim đã bay (vẫn đứng: vẫn chặn)
  c2_cong.png      `=` cửa cống làng:                         0 nguyên · 1 nứt rỉ nước · 2 toác ván · 3 vỡ, nước tràn qua
  c2_bay_kep.png   `k` bẫy kẹp thú của thợ săn (nằm bẹp):     0 giương hàm · 1 sập hàm
  c2_tro_lau.png   ô cỏ lau `^` cháy rụi (lớp sàn, phủ đúng 1 ô): 0 than hồng · 1 tro nguội

Đọc được trên sàn đêm (nền tối 0,6–0,7): vật CÓ LUẬT có viền mực ngoài ≈ 2 px logic (viền trong 1,0 của Hinh + vành mực 1 px logic
ở mép bóng hình, `_vien_ngoai`) + bóng đổ; thân sáng (giấy ố / nghệ nhạt) để tách khỏi sàn tối. Vật nguy hiểm (đèn dầu, bẫy kẹp)
mang SON; vật che trung tính (thúng, cống, lồng) mang giấy ố / nghệ nhạt. Trang trí sau luật (tro lau, mảnh vỡ) không viền.
Màu chỉ từ kg_mau (không màu mới; không bao giờ DAN_A / DAN_B); LUA_CAO chỉ cho tàn lửa.
Chạy: python3 tools/sinh_hinh/kgd_vat_the_c2.py   (tờ xem: tools/out/kgd_vat_the_c2.png, trên sàn đêm c2_03)
"""
from __future__ import annotations

import math
import os
import random
import sys

import numpy as np
from scipy import ndimage

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import chung  # noqa: E402
import kg_khung as KK  # noqa: E402
import kgd_dao_cu as D  # noqa: E402
from kg_hinh import Hinh, bong_dat  # noqa: E402
from kg_khac import Bien, K, khoi_tron, muot, tron, xoay  # noqa: E402
from kg_mau import (CHAM_NHAT, CHUONG, GIAY, GIAY_TOI, LUA_CAO, MUC, NGHE, NGHE_NHAT, SON, SON_NHAT, TRANG,  # noqa: E402
                    hex_rgb)
from kgd_dao_cu import bong_gach  # noqa: E402

TI_LE = 1.0 / K
VIEN = 1.0           # viền trong của Hinh (px logic) — dày hơn chương 1 (0,9) vì sàn đêm tối
VIEN_NGOAI = 4       # vành mực ngoài (px texture = 1 px logic) → tổng viền tối ≈ 2 px logic (THIET_KE_MAN §3.4)


# ---------------------------------------------------------------- ghép lớp + viền ngoài

def _chong(duoi: np.ndarray, tren: np.ndarray) -> np.ndarray:
    """Phủ `tren` lên `duoi` (RGBA uint8, alpha thẳng) — phép "over"."""
    a1 = tren[..., 3:4].astype(np.float32) / 255
    a0 = duoi[..., 3:4].astype(np.float32) / 255
    a = a1 + a0 * (1 - a1)
    rgb = (tren[..., :3].astype(np.float32) * a1 + duoi[..., :3].astype(np.float32) * a0 * (1 - a1)) / np.maximum(a, 1e-6)
    out = np.zeros_like(duoi)
    out[..., :3] = np.clip(np.round(rgb), 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(np.round(a[..., 0] * 255), 0, 255).astype(np.uint8)
    return out


def _vien_ngoai(vat: np.ndarray, day: float = VIEN_NGOAI, seed: int = 0) -> np.ndarray:
    """Vành mực quanh bóng hình (alpha ≥ 0,5): dày `day` px texture, mép sần theo nhiễu mượt ±0,8 px (bản khắc, không đều tăm tắp)."""
    m = vat[..., 3] >= 128
    d = ndimage.distance_transform_edt(~m)
    r = np.random.default_rng(seed)
    n = ndimage.gaussian_filter(r.standard_normal(m.shape).astype(np.float32), 3.0)
    n = n / (np.abs(n).max() + 1e-6) * 0.8
    a = np.clip(day + 0.5 + n - d, 0.0, 1.0)
    out = np.zeros_like(vat)
    out[..., :3] = hex_rgb(MUC)
    out[..., 3] = np.round(a * 255).astype(np.uint8)
    return out


def _quang_sang(vat: np.ndarray, trong: float = VIEN_NGOAI, day: float = 3.0, a_max: float = 0.85) -> np.ndarray:
    """Quầng sáng giấy ố NGOÀI vành mực (bẫy kẹp, 29/10): đọc thành "vật nguy hiểm có viền" trên sàn đêm thay vì một đốm nâu.
    Từ mép bóng hình cách `trong` (= vành mực) ra thêm `day` px texture, alpha `a_max` mờ dần về ngoài. Màu GIAY_TOI (kg_mau; không DAN_*)."""
    m = vat[..., 3] >= 128
    d = ndimage.distance_transform_edt(~m)
    a = np.clip((trong + day + 0.5 - d) / day, 0.0, 1.0) * (d > trong - 0.5) * a_max
    out = np.zeros_like(vat)
    out[..., :3] = hex_rgb(GIAY_TOI)
    out[..., 3] = np.round(a * 255).astype(np.uint8)
    return out


def _khung(W: int, H: int, ve_vat, ve_bong=None, ve_tren=None, seed: int = 1, vien: bool = True, quang: bool = False) -> np.ndarray:
    """Một khung: bóng đổ (dưới) → vành mực ngoài → vật → lớp trên (lửa: không viền ngoài)."""
    vat = KK.khung(W, H, ve_vat, seed=seed)
    out = KK.khung(W, H, ve_bong, seed=seed + 1) if ve_bong else np.zeros_like(vat)
    if quang:
        out = _chong(out, _quang_sang(vat))
    if vien:
        out = _chong(out, _vien_ngoai(vat, seed=seed))
    out = _chong(out, vat)
    if ve_tren:
        out = _chong(out, KK.khung(W, H, ve_tren, seed=seed + 2))
    return out


def _dich(P, dx=0.0, dy=0.0):
    return [(x + dx, y + dy) for x, y in P]


# ---------------------------------------------------------------- `o` thúng tre đậy rơm

def _bong_dung(tr, cx, cy, rx, ry, k=K):
    """Bóng đổ vật đứng: elip mực dưới chân + gạch "/" dưới-phải (cùng kiểu đạo cụ chương 2)."""
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-rx * 0.8, -1.2), (rx * 0.9, -1.2), (min(rx + 2.5, 10.5), 1.4), (-rx * 0.3, 1.4)]), khoang=6, day=2.0, a=0.5)
    bong_dat(tr, cx + 1.0 * k, cy, rx * k, min(ry, 1.6) * k, a=0.36)


def ve_thung(tr, cx, cy, nut=0, seed=0):
    """Thúng tre đậy bó rơm (che tạm, vỡ được): thân nan đan giấy ố (gạch chéo hai chiều = mắt đan), vành cạp tre, nắp rơm nghệ nhạt
    buộc lạt, cọc bù nhìn cắm chéo có túm rơm. nut 1 = thủng một mảng (nan đứt chĩa ra), 2 = thủng hai mảng, vành gãy, nắp rơm xô lệch."""
    rnd = random.Random(seed + nut * 13)
    T = Bien(cx, cy, K)
    H = Hinh(T, VIEN, seed)
    # cọc bù nhìn (sau thân): sào tre chéo + túm rơm + mảnh áo tơi
    goc_coc = 0.0 if nut < 2 else -1.6   # rách nặng: cọc ngả vào trong (không ra khỏi khung)
    H.net([(3.6, -10.0), (7.2 + goc_coc, -23.5 + goc_coc * 0.6)], 0.9, 0.75)
    H.phan(muot([(5.6 + goc_coc, -19.5), (9.4 + goc_coc, -21.0), (9.0 + goc_coc, -16.2), (6.4 + goc_coc, -15.8)], 2, kin=True),
           NGHE_NHAT, vien=0.6)
    for i in range(4):
        H.net([(6.2 + goc_coc + i * 0.8, -16.4), (6.0 + goc_coc + i * 0.9, -14.2 + (i % 2) * 0.8)], 0.3, 0.15)
    # thân thúng
    than = muot([(-6.0, 0.0), (-7.6, -3.0), (-8.3, -7.0), (-8.0, -11.0), (-7.6, -12.6), (7.6, -12.6), (8.0, -11.0), (8.3, -7.0),
                 (7.6, -3.0), (6.0, 0.0)], 3, kin=True)
    H.phan(than, GIAY_TOI)
    H.gach(than, goc=0.785, khoang=1.7, day=0.32)
    H.gach(than, goc=-0.785, khoang=1.7, day=0.32)
    H.gach(than, khoang=1.0, day=0.4, tu=0.62)
    # nẹp ngang (đục sáng) + vành cạp
    for y, w in ((-4.0, 7.9), (-8.4, 8.3)):
        H.sang([(-w + 0.4, y), (w - 0.4, y + 0.2)], 0.45, mau=GIAY)
    vanh = [(-8.4, -11.6), (8.4, -11.6), (8.2, -13.8), (-8.2, -13.8)]
    if nut >= 2:
        vanh = [(-8.4, -11.6), (3.0, -11.6), (3.6, -13.0), (2.6, -13.8), (-8.2, -13.8)]
        H.net([(4.4, -12.0), (6.8, -13.4), (8.2, -12.6)], 0.55)         # khúc vành gãy chĩa ra
    H.phan(vanh, GIAY_TOI, vien=0.8)
    H.khac([(-7.6, -12.7), (2.6 if nut >= 2 else 7.6, -12.7)], 0.35)
    # nắp rơm
    lech = 0.5 if nut >= 2 else 0.0
    nap = muot([(-8.6, -13.6), (-7.4, -16.8), (-3.0, -19.6), (2.6, -19.9), (6.8, -17.4), (8.6, -13.6)], 3, kin=True)
    nap = xoay(nap, 0, -13.6, -0.12) if nut >= 2 else nap
    nap = _dich(nap, lech, 0.0)
    H.phan(nap, NGHE_NHAT)
    for i in range(13):
        t = -0.92 + i * 0.153
        x0, y0 = 0.4 + lech + t * 2.0, -19.0
        x1 = lech + t * 8.6
        H.net([(x0, y0), (x1 + rnd.uniform(-0.4, 0.4), -14.0 + abs(t) * 0.5)], 0.28, 0.18)
    H.gach(nap, khoang=1.0, day=0.38, tu=0.6)
    H.phan([(-1.2 + lech, -19.2), (1.6 + lech, -19.4), (1.8 + lech, -17.6), (-1.0 + lech, -17.4)], GIAY_TOI, vien=0.5)   # nút lạt
    H.sang([(-5.6 + lech, -15.6), (-2.8 + lech, -18.4)], 0.55, 0.2)
    H.sang([(-6.8, -3.0), (-7.4, -9.6)], 0.6, 0.2)
    # rách
    if nut >= 1:
        lo = muot(khoi_tron(4.2, -6.0, 2.4, 2.0, 9, 0.35, seed + 3), 2, kin=True)
        H.khoi(lo)
        for _ in range(5):
            a = rnd.uniform(0, 6.28)
            H.net([(4.2 + math.cos(a) * 2.0, -6.0 + math.sin(a) * 1.6), (4.2 + math.cos(a) * 3.8, -6.0 + math.sin(a) * 2.8)], 0.35, 0.15)
        for _ in range(3):
            H.net([(4.2 + rnd.uniform(-1, 1), -6.0 + rnd.uniform(-0.5, 0.8)), (4.6 + rnd.uniform(-1.8, 1.8), -4.0 + rnd.uniform(0, 1.6))],
                  0.3, 0.15)
    if nut >= 2:
        lo2 = muot(khoi_tron(-3.8, -8.6, 2.8, 2.4, 9, 0.4, seed + 5), 2, kin=True)
        H.khoi(lo2)
        for _ in range(6):
            a = rnd.uniform(0, 6.28)
            H.net([(-3.8 + math.cos(a) * 2.4, -8.6 + math.sin(a) * 2.0), (-3.8 + math.cos(a) * 4.4, -8.6 + math.sin(a) * 3.3)], 0.35, 0.15)
        # rơm tuột rơi dưới chân
        for _ in range(5):
            x = rnd.uniform(-6, 7)
            H.net([(x, -0.6), (x + rnd.uniform(-2.5, 2.5), 0.3)], 0.35, 0.2)
    H.in_len(tr)


def ve_thung_vo(tr, cx, cy, seed=0):
    """Thúng vỡ (sau prop_broken — ô thành sàn, trang trí): vành cạp bẹp nằm sàn, nan gãy rải, rơm tung. Không viền ngoài, viền trong mảnh."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, K)
    tr.mau(lambda v: v.poly(khoi_tron(cx, cy - 2 * K, 10 * K, 4.2 * K, 12, 0.3, seed)), (cx - 56, cy - 40, cx + 56, cy + 30),
           MUC, a=0.3, lech=(0, 0))
    H = Hinh(T, 0.6, seed)
    # vành cạp bẹp (nửa vòng nằm)
    cung_ = [(math.cos(a) * 8.0 - 1.0, -2.6 + math.sin(a) * 2.6) for a in np.linspace(3.5, 6.0, 9)]
    H.net(cung_, 1.3, 1.1)
    H.sang(_dich(cung_, 0, -0.2), 0.45, mau=GIAY_TOI)
    # nan gãy: mảnh đan nhỏ
    for i in range(5):
        a = i / 5 * 6.283 + rnd.uniform(-0.4, 0.4)
        d = rnd.uniform(3.0, 7.0)
        x, y = math.cos(a) * d, -1.8 + math.sin(a) * d * 0.45
        s = rnd.uniform(1.6, 2.6)
        P = [(x - s, y - 0.3), (x - s * 0.2, y - s * 0.7), (x + s, y - 0.2), (x + s * 0.3, y + s * 0.5)]
        H.phan(P, GIAY_TOI)
        H.gach(P, goc=0.785, khoang=1.2, day=0.3)
    # rơm
    for _ in range(22):
        x, y = rnd.uniform(-7.5, 7.5), rnd.uniform(-4.5, 0.5)
        a = rnd.uniform(-0.5, 0.5) + (math.pi if rnd.random() < 0.5 else 0)
        L = rnd.uniform(1.8, 3.6)
        H.sang([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L * 0.5)], 0.32, 0.18, mau=NGHE_NHAT)
    H.in_len(tr)


# ---------------------------------------------------------------- `x` đèn dầu đất nung đổ

DEN_MIENG = (5.0, -5.0)     # miệng đèn (px logic, gốc = chân) — bấc + lửa
DEN_VUNG = (6.2, -1.1)      # tâm vũng dầu


def _than_den():
    """Thân đèn đất nung nằm nghiêng (đáy bên trái, cổ + miệng bên phải)."""
    return muot([(-8.8, -1.0), (-9.4, -5.2), (-8.8, -9.4), (-5.0, -11.2), (-0.6, -11.0), (2.4, -9.2), (3.4, -7.6), (5.0, -7.2),
                 (5.0, -2.8), (3.4, -2.4), (2.4, -1.2), (-0.6, -0.4), (-5.0, -0.3)], 3, kin=True)


def ve_den_dau(tr, cx, cy, trang_thai=0, seed=0):
    """Đèn dầu đất nung đổ nghiêng (dầu lạc): thân giấy ố gạch bóng, ĐAI SON rộng + dây buộc (nguy hiểm), đế đĩa lăn bên cạnh, bấc
    thò ở miệng, vũng dầu đen bóng loang. 1 = nứt + dầu rỉ thêm; 2–3 = khe nứt son sáng (lửa vẽ ở lớp trên)."""
    T = Bien(cx, cy, K)
    H = Hinh(T, VIEN, seed)
    # đế đĩa (chân đèn) văng ra sau-trái
    de = muot([(-6.8, -10.4), (-2.6, -13.6), (-1.6, -12.6), (-5.6, -9.8)], 2, kin=True)
    H.phan(de, GIAY_TOI, vien=0.7)
    # vũng dầu (dưới thân)
    vung = muot(khoi_tron(DEN_VUNG[0], DEN_VUNG[1], 3.0 + 0.4 * min(1, trang_thai), 1.2, 10, 0.25, seed + 1), 2, kin=True)
    H.khoi(vung)
    H.sang([(DEN_VUNG[0] - 2.4, DEN_VUNG[1] - 0.5), (DEN_VUNG[0] + 0.6, DEN_VUNG[1] - 0.9)], 0.4, 0.15)
    H.sang_poly(tron(DEN_VUNG[0] + 1.6, DEN_VUNG[1] - 0.2, 0.5, 0.3, n=6))
    th = _than_den()
    H.phan(th, GIAY_TOI)
    H.gach(th, khoang=1.0, day=0.42, tu=0.55)
    # đai son rộng (khúc giữa thân) + dây chéo
    dai = muot([(-5.0, -0.3), (-5.8, -5.4), (-5.0, -11.2), (-1.4, -11.2), (-2.2, -5.4), (-1.4, -0.4)], 2, kin=True)
    H.phan(dai, SON, vien=0.7)
    for y in (-9.0, -5.4, -1.8):
        H.net([(-5.4, y + 1.2), (-1.9, y - 1.2)], 0.4)
    # vân khắc vai + miệng
    H.khac([(0.8, -9.8), (1.8, -1.8)], 0.4)
    H.khac([(-7.2, -9.4), (-7.9, -3.8)], 0.45, het=True)
    H.phan(tron(DEN_MIENG[0] + 0.1, DEN_MIENG[1], 1.2, 2.5, n=12), GIAY_TOI, vien=0.6)
    H.khoi(tron(DEN_MIENG[0] + 0.3, DEN_MIENG[1], 0.6, 1.5, n=10))
    H.net([(DEN_MIENG[0] + 0.4, DEN_MIENG[1] + 0.2), (DEN_MIENG[0] + 2.4, DEN_MIENG[1] - 0.6)], 0.55, 0.4)   # bấc
    # dầu chảy từ miệng xuống vũng
    H.net([(DEN_MIENG[0] + 0.6, DEN_MIENG[1] + 2.2), (DEN_MIENG[0] + 1.2, -1.0), (DEN_VUNG[0], DEN_VUNG[1] - 0.6)], 0.7, 0.9)
    H.sang([(-7.6, -9.2), (-5.4, -10.6)], 0.6, 0.25)
    if trang_thai >= 1:
        H.khac([(0.0, -10.8), (1.0, -8.2), (0.2, -6.2), (1.4, -3.2)], 0.5, het=True)
        H.khac([(-7.4, -1.2), (-6.4, -3.4), (-7.2, -5.0)], 0.45, het=True)
        H.net([(1.4, -2.8), (1.8, 0.6)], 0.5, 0.7)     # dầu rỉ qua khe nứt
    if trang_thai >= 2:
        H.nen([(-0.1, -10.6), (0.9, -8.2), (0.1, -6.2), (1.3, -3.2), (1.8, -3.2), (0.6, -6.2), (1.4, -8.2), (0.4, -10.6)], SON)
        H.nen([(-7.4, -1.2), (-6.4, -3.4), (-7.2, -5.0), (-6.7, -5.0), (-5.9, -3.4), (-6.9, -1.2)], SON)
    H.in_len(tr)


def ve_lua_den(tr, cx, cy, pha=0.0, seed=0):
    """Lửa cháy âm ỉ: ngọn ở bấc miệng đèn + ngọn nhỏ trên vũng dầu (D.ngon_lua — son/nghệ, không quầng)."""
    D.ngon_lua(tr, cx + (DEN_MIENG[0] + 2.0) * K, cy + (DEN_MIENG[1] + 0.8) * K, K * 0.62, 1.0, seed, quang=False, pha=pha)
    D.ngon_lua(tr, cx + (DEN_VUNG[0] + 0.6) * K, cy + (DEN_VUNG[1] + 0.6) * K, K * 0.4, 1.0, seed + 1, quang=False, pha=(pha + 0.4) % 1.0)


def ve_den_chay_xem(tr, cx, cy, seed=0):
    """Vết cháy sau nổ (lớp sàn): loang mực cháy, mảnh đất nung có khúc đai son, tàn tro trắng."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, K)
    tr.muc(lambda v: v.poly(khoi_tron(cx, cy - 2 * K, 10.5 * K, 3.8 * K, 12, 0.35, seed)), (cx - 60, cy - 50, cx + 60, cy + 30), a=0.55, lo=0.4)
    H = Hinh(T, 0.6, seed)
    for i in range(6):
        a = i / 6 * 6.283 + rnd.uniform(-0.3, 0.3)
        d = rnd.uniform(4.0, 9.0)
        x, y = math.cos(a) * d, -2 + math.sin(a) * d * 0.5
        s = rnd.uniform(1.4, 2.6)
        P = [(x - s, y), (x - s * 0.3, y - s * 0.8), (x + s, y - s * 0.4), (x + s * 0.6, y + s * 0.5)]
        H.phan(P, SON if i % 3 == 0 else GIAY_TOI)
    for _ in range(14):
        x, y = rnd.uniform(-9, 9), rnd.uniform(-5, 1)
        H.sang_poly(tron(x, y, rnd.uniform(0.25, 0.5), n=5), mau=GIAY_TOI if rnd.random() < 0.6 else TRANG)
    H.in_len(tr)


# ---------------------------------------------------------------- `z` lồng chim

LONG_BONG = muot([(-7.4, -2.2), (-7.6, -16.6), (-6.2, -21.0), (-3.2, -23.8), (0.0, -24.6), (3.2, -23.8), (6.2, -21.0), (7.6, -16.6),
                  (7.4, -2.2)], 3, kin=True)


def _chim(H, x, y, khung=0):
    """Chim trắng (cò con) đậu cầu: thân trắng điệp viền mực, mỏ nghệ, mắt mực. khung 1 = quay đầu, 2 = xoè cánh vỗ."""
    lat = -1.0 if khung == 1 else 1.0
    if khung == 2:
        for s in (-1, 1):
            H.phan(muot([(x + s * 0.8, y - 1.2), (x + s * 4.6, y - 5.8), (x + s * 5.4, y - 3.6), (x + s * 3.2, y - 0.6)], 2, kin=True),
                   TRANG, vien=0.55)
            H.net([(x + s * 2.2, y - 2.0), (x + s * 4.4, y - 4.2)], 0.3)
    H.phan(muot([(x - 3.6 * lat, y + 0.6), (x - 2.0 * lat, y - 1.6), (x + 1.2 * lat, y - 1.8), (x + 2.4 * lat, y - 0.2),
                 (x + 0.6 * lat, y + 1.6), (x - 2.4 * lat, y + 1.4)], 2, kin=True), TRANG, vien=0.6)
    H.phan(tron(x + 2.4 * lat, y - 2.4, 1.35, n=10), TRANG, vien=0.6)
    H.phan([(x + 3.5 * lat, y - 2.8), (x + 5.2 * lat, y - 2.2), (x + 3.5 * lat, y - 1.9)], NGHE, vien=0.35)
    H.khoi(tron(x + 2.7 * lat, y - 2.6, 0.35, n=6))
    if khung != 2:
        H.net([(x - 1.6 * lat, y - 0.6), (x + 1.0 * lat, y - 0.9)], 0.3)
    H.net([(x - 0.4, y + 1.5), (x - 0.4, y + 2.6)], 0.28)
    H.net([(x + 0.6, y + 1.5), (x + 0.6, y + 2.6)], 0.28)


def ve_long(tr, cx, cy, khung=0, seed=0):
    """Lồng chim tre (thưởng phụ, chặn đi + đạn): đế gỗ, lòng tối, nan tre sáng in phủ (nan TRƯỚC chim), ba vành, móc treo; chim trắng
    đậu cầu. 2 = chim vỗ cánh + cửa hé (đọc như "bắn đi"); 3 = nan trước gãy toác, cửa lủng lẳng, lồng trống — vẫn đứng."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, K)
    H = Hinh(T, VIEN, seed)
    vo = khung == 3
    H.khoi(LONG_BONG)
    # đế gỗ
    de = [(-8.6, -0.1), (8.6, -0.1), (8.2, -2.8), (-8.2, -2.8)]
    H.phan(de, GIAY_TOI, vien=0.8)
    H.gach(de, khoang=1.0, day=0.4, tu=0.5)
    H.khac([(-7.8, -1.4), (7.8, -1.4)], 0.3)
    # cầu đậu
    H.net([(-6.6, -8.6), (6.6, -8.6)], 0.7)
    if not vo:
        _chim(H, 0.0, -11.2, khung)
    else:
        H.sang_poly(muot([(-2.0, -3.4), (0.6, -4.4), (2.2, -3.8), (0.0, -3.0)], 2, kin=True), mau=TRANG)   # lông rơi
        H.net([(-2.0, -3.4), (2.2, -3.8)], 0.2)
    # móc treo
    H.net([(0.0, -24.4), (0.0, -25.9)], 0.6)
    vong = [(math.cos(a) * 1.3, -26.9 + math.sin(a) * 1.0) for a in np.linspace(0, 6.283, 14)]
    H.net(vong, 0.55)
    H.in_len(tr)
    # lớp nan sáng (Hinh thứ hai: in sau cùng = nan nằm TRƯỚC chim)
    N = Hinh(T, 0.0, seed + 1)
    xs = [-7.4 * math.cos(math.pi * i / 10) for i in range(11)]
    gay = {4, 5, 6} if vo else set()
    for i, x in enumerate(xs):
        if i in (0, 10):
            pts = [(x, -2.4), (x * 1.02, -16.6), (x * 0.85, -20.6)]
        else:
            pts = [(x, -2.4), (x * 1.02, -16.6), (x * 0.78, -21.0), (x * 0.4, -23.6), (0.0, -24.4)]
        if i in gay:
            # nan gãy: còn khúc dưới chĩa nghiêng + khúc trên
            g = rnd.uniform(-1.5, 1.5)
            N.sang([(x, -2.4), (x + g, -6.5 - rnd.uniform(0, 2))], 0.62, 0.4, mau=GIAY_TOI)
            N.sang([(x * 0.78 + g * 0.6, -15.0 - rnd.uniform(0, 2)), (x * 0.78, -21.0), (x * 0.4, -23.6), (0.0, -24.4)], 0.4, 0.62, mau=GIAY_TOI)
            continue
        N.sang(pts, 0.62, 0.5, mau=GIAY_TOI, muot_n=3)
    # vành ngang
    for y, w in ((-2.6, 7.6), (-9.6, 7.8), (-16.6, 7.8)):
        if vo and y == -9.6:
            N.sang([(-w, y), (-2.8, y + 0.3)], 0.7, mau=GIAY)
            N.sang([(2.6, y + 0.6), (w, y)], 0.7, mau=GIAY)
            continue
        N.sang([(-w, y), (w, y)], 0.75, mau=GIAY)
    # cửa lồng
    if khung == 2:
        cua = [(-3.0, -3.0), (2.6, -3.4), (2.8, -9.8), (-3.0, -9.2)]   # hé: lệch, chốt tuột
    elif vo:
        cua = [(-3.0, -3.0), (-3.6, -9.0), (-8.6, -7.4), (-7.8, -1.4)]  # bung, lủng lẳng bản lề trái
    else:
        cua = [(-3.0, -3.0), (3.0, -3.0), (3.0, -9.4), (-3.0, -9.4)]
    for a, b in zip(cua, cua[1:] + cua[:1]):
        N.sang([a, b], 0.55, mau=NGHE_NHAT)
    if khung != 3:
        N.sang([((cua[1][0] + cua[2][0]) / 2, (cua[1][1] + cua[2][1]) / 2 - 0.4),
                ((cua[1][0] + cua[2][0]) / 2 + 1.6, (cua[1][1] + cua[2][1]) / 2 + 0.4)], 0.5, mau=NGHE)   # chốt
    if khung == 2:
        for a in (-2.4, -1.6, -0.8):    # nét gợi "vỗ cánh" (đục nghệ, không quầng)
            N.sang([(math.cos(a) * 9.2, -11 + math.sin(a) * 8.0), (math.cos(a) * 10.8, -11 + math.sin(a) * 9.4)], 0.45, 0.25, mau=NGHE)
            N.sang([(-math.cos(a) * 9.2, -11 + math.sin(a) * 8.0), (-math.cos(a) * 10.8, -11 + math.sin(a) * 9.4)], 0.45, 0.25, mau=NGHE)
    if vo:
        for _ in range(4):    # dằm tre văng
            x, y = rnd.uniform(-5, 5), rnd.uniform(-1.4, 1.4)
            a = rnd.uniform(-0.6, 0.6)
            N.sang([(x, y), (x + math.cos(a) * 2.4, y + math.sin(a) * 0.8)], 0.35, 0.2, mau=GIAY_TOI)
    N.in_len(tr, nen_giay=False)


# ---------------------------------------------------------------- `=` cửa cống làng

def ve_cong(tr, cx, cy, hp=3, seed=0):
    """Cửa cống làng chắn nước (một ô; ghép 2–3 ô thành cửa rộng — mỗi ô có hai cột, cột kề nhau thành cột đôi): ngưỡng đá, hai cột gỗ
    buộc lạt, bốn ván giấy ố có đinh mực, thanh giằng chéo, nước chàm nhạt vợi lên mép trên. hp 2 = ván nứt rỉ nước; 1 = ván toác lỗ,
    nước phun; 0 = ván trôi, cột gãy cụt, nước trào qua thành dòng loang ra sàn (bọt trắng)."""
    rnd = random.Random(seed + hp)
    T = Bien(cx, cy, K)
    H = Hinh(T, VIEN, seed)
    # ngưỡng đá (kéo đủ ±8 để ô kề nối liền)
    nguong = [(-8.0, 0.2), (8.0, 0.2), (8.0, -2.8), (-8.0, -2.8)]
    H.phan(nguong, GIAY_TOI, vien=0.8)
    H.gach(nguong, khoang=1.0, day=0.4, tu=0.55)
    for x in (-4.0, 2.4):
        H.net([(x, -2.6), (x + 0.3, 0.0)], 0.4)
    H.net([(-7.6, -1.2), (7.6, -1.0)], 0.3)
    cao_cot = -20.5 if hp > 0 else -12.0
    if hp > 0:
        # nước sau cửa: vợi lên trên mép ván
        nuoc = [(-5.6, -16.6), (5.6, -16.6), (5.6, -19.0), (-5.6, -18.6)]
        H.phan(nuoc, CHAM_NHAT, vien=0.5)
        H.sang([(-4.2, -18.0), (-1.4, -18.3), (1.0, -17.9)], 0.35, mau=TRANG)
        ran = {3: [], 2: [1], 1: [1, 2]}[hp]
        for i, (y0, y1) in enumerate(((-2.2, -5.8), (-6.0, -9.6), (-9.8, -13.4), (-13.6, -17.0))):
            van = [(-5.8, y0), (5.8, y0), (5.8, y1), (-5.8, y1)]
            H.phan(van, GIAY if i % 2 == 0 else GIAY_TOI, vien=0.6)
            H.khac([(-5.0, (y0 + y1) / 2 + 0.3), (-1.0, (y0 + y1) / 2 - 0.1), (4.6, (y0 + y1) / 2 + 0.2)], 0.28)
            for x in (-4.6, 4.6):
                H.khoi(tron(x, (y0 + y1) / 2, 0.42, n=6))
            if i in ran:
                H.net([(-2.4, y0), (-1.2, (y0 + y1) / 2), (-2.0, y1)], 0.45)
        H.gach([(-5.8, -2.2), (5.8, -2.2), (5.8, -17.0), (-5.8, -17.0)], khoang=1.1, day=0.36, tu=0.72)
        # thanh giằng chéo
        H.phan([(-5.6, -3.2), (-4.2, -2.4), (5.6, -15.6), (4.2, -16.4)], GIAY_TOI, vien=0.55)
        # rỉ nước qua mạch ván (chàm nhạt), mạnh dần khi hỏng
        ri = {3: [(2.6, -9.7)], 2: [(2.6, -9.7), (-1.4, -7.8), (-3.6, -13.5)], 1: [(2.6, -9.7), (-1.4, -7.8), (-3.6, -13.5), (3.2, -5.9)]}[hp]
        for x, y in ri:
            H.phan([(x - 0.35, y), (x + 0.35, y), (x + 0.6, -2.0), (x - 0.6, -2.0)], CHAM_NHAT, vien=0.3)
        if hp == 1:
            lo = muot(khoi_tron(-1.6, -11.0, 2.6, 2.0, 9, 0.4, seed + 9), 2, kin=True)
            H.phan(lo, CHAM_NHAT, vien=0.8)
            H.sang_poly(muot(khoi_tron(-1.4, -10.8, 1.2, 0.9, 7, 0.3, seed + 10), 2, kin=True))
            for _ in range(5):    # dằm ván toác
                a = rnd.uniform(0, 6.28)
                H.net([(-1.6 + math.cos(a) * 2.4, -11 + math.sin(a) * 1.9), (-1.6 + math.cos(a) * 3.6, -11 + math.sin(a) * 2.8)], 0.4, 0.15)
            # tia nước phun cong xuống
            H.phan(muot([(-1.0, -10.4), (1.6, -9.0), (3.0, -5.0), (2.6, -2.0), (1.4, -2.0), (1.8, -5.4), (0.2, -8.6)], 2, kin=True),
                   CHAM_NHAT, vien=0.4)
            H.sang([(0.8, -9.0), (2.1, -6.0), (2.0, -3.0)], 0.3, mau=TRANG)
        if hp <= 2:
            for x in (-3.2, 3.0):    # bọt dưới chân ván
                H.sang_poly(tron(x, -1.4, 0.7, 0.4, n=6))
    else:
        # vỡ: ván trôi mất, một mảnh treo lệch trên cột trái; nước trào qua thành dòng loang ra trước
        dong = muot([(-5.8, -11.0), (5.8, -11.0), (6.6, -2.4), (8.0, -0.6), (6.0, 0.2), (0.0, 0.3), (-6.0, 0.2), (-8.0, -0.6), (-6.6, -2.4)],
                    3, kin=True)
        H.phan(dong, CHAM_NHAT, vien=0.6)
        for i in range(6):
            x = -4.6 + i * 1.85
            H.sang([(x, -10.4), (x + 0.4, -6.0), (x + rnd.uniform(-0.6, 0.6), -2.6)], 0.32, 0.2, mau=TRANG)
        for _ in range(9):     # bọt
            x, y = rnd.uniform(-6.5, 6.5), rnd.uniform(-2.6, -0.4)
            H.sang_poly(tron(x, y, rnd.uniform(0.4, 0.8), rnd.uniform(0.3, 0.5), n=6))
        H.phan(xoay([(-5.8, -6.6), (-1.2, -6.6), (-1.2, -9.4), (-5.8, -9.4)], -5.8, -9.4, 0.5), GIAY_TOI, vien=0.6)   # ván treo lệch
        H.net([(-5.8, -9.4), (-5.6, -10.6)], 0.35)
    # hai cột (đầu cột lạt buộc; vỡ: cột gãy cụt, đầu toác)
    for s in (-1, 1):
        x = s * 6.9
        if hp > 0:
            cot = [(x - 1.3, 0.0), (x + 1.3, 0.0), (x + 1.2, cao_cot), (x - 1.2, cao_cot)]
        else:
            cot = [(x - 1.3, 0.0), (x + 1.3, 0.0), (x + 1.2, cao_cot + 0.6 * s), (x + 0.2, cao_cot - 1.2), (x - 1.2, cao_cot - 0.4 * s)]
        H.phan(cot, GIAY_TOI, vien=0.8)
        H.gach(cot, khoang=0.9, day=0.38, tu=0.5)
        H.khac([(x - 0.3, -1.0), (x - 0.4, cao_cot + 1.5)], 0.3, het=True)
        if hp > 0:
            H.phan([(x - 1.5, cao_cot + 1.0), (x + 1.5, cao_cot + 1.0), (x + 1.5, cao_cot + 2.6), (x - 1.5, cao_cot + 2.6)], NGHE_NHAT, vien=0.45)
            H.net([(x - 1.4, cao_cot + 1.8), (x + 1.4, cao_cot + 1.8)], 0.25)
    H.in_len(tr)


# ---------------------------------------------------------------- `k` bẫy kẹp thú

def ve_bay(tr, cx, cy, sap=False, seed=0):
    """Bẫy kẹp sắt của thợ săn nằm bẹp (gây hại, KHÔNG nguỵ trang): hai hàm sắt giấy ố gạch dày, răng trắng điệp, đĩa lẫy SON giữa,
    lò xo hai bên, xích mực nối cọc tre buộc dải vải SON (dân làng đánh dấu bẫy). sap = hàm đã dựng đứng khép, răng cài nhau."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, K * 0.86)    # thu 0,86 (29/10, trước 0,82 — chơi thử: bẫy nhỏ như đồ nhặt): lò xo + viền ngoài + quầng sáng vừa ô
    H = Hinh(T, VIEN, seed)
    yc = -5.0
    # xích → cọc (sau thân bẫy)
    coc = (4.8, -0.6)
    for i in range(5):
        t = (i + 0.5) / 5
        x = 1.4 + (coc[0] - 1.4) * t
        y = yc + 1.6 + (coc[1] - 1.2 - yc - 1.6) * t + math.sin(t * math.pi) * 0.8
        H.net(tron(x, y, 0.7 if i % 2 == 0 else 0.45, 0.45 if i % 2 == 0 else 0.7, n=8) + [tron(x, y, 0.7 if i % 2 == 0 else 0.45,
              0.45 if i % 2 == 0 else 0.7, n=8)[0]], 0.32)
    H.phan([(coc[0] - 0.9, coc[1] + 0.8), (coc[0] + 0.9, coc[1] + 0.8), (coc[0] + 0.8, coc[1] - 3.2), (coc[0] - 0.8, coc[1] - 3.2)],
           GIAY_TOI, vien=0.6)
    H.phan(tron(coc[0], coc[1] - 3.2, 0.9, 0.5, n=8), GIAY_TOI, vien=0.5)
    H.phan([(coc[0] + 0.5, coc[1] - 2.6), (coc[0] + 2.2, coc[1] - 1.8), (coc[0] + 1.9, coc[1] - 0.7), (coc[0] + 0.6, coc[1] - 1.4)], SON,
           vien=0.4)
    # lò xo + đế ngang
    for s in (-1, 1):
        lx = [(s * 4.6, yc - 0.9), (s * 7.0, yc - 0.6), (s * 7.0, yc + 0.8), (s * 4.6, yc + 1.0)]
        H.phan(lx, GIAY_TOI, vien=0.6)
        H.khoi(tron(s * 6.1, yc + 0.1, 0.5, 0.4, n=6))
    if not sap:
        ham = tron(0, yc, 5.6, 3.0, n=24)
        H.phan(ham, GIAY_TOI)
        H.gach(ham, khoang=0.9, day=0.42, tu=0.55)
        H.khoi(tron(0, yc, 4.2, 2.0, n=20))
        # răng: 10 tam giác trắng TO chĩa vào trong (29/10: răng dài gần tới đĩa lẫy, chân rộng — chơi thử thấy "vòng răng nhỏ như vỏ sò")
        for i in range(10):
            a = i / 10 * 6.283 + 0.16
            x0, y0 = math.cos(a) * 4.5, yc + math.sin(a) * 2.3
            x1, y1 = math.cos(a) * 2.2, yc + math.sin(a) * 1.0
            n = (-math.sin(a) * 0.95, math.cos(a) * 0.5)
            H.sang_poly([(x0 - n[0], y0 - n[1]), (x0 + n[0], y0 + n[1]), (x1, y1)])
        H.phan(tron(0, yc, 1.7, 0.9, n=12), SON, vien=0.45)        # đĩa lẫy
        H.sang([(-0.8, yc - 0.3), (0.2, yc - 0.5)], 0.25)
        H.net([(-5.6, yc), (5.6, yc)], 0.25)                          # đường bản lề
    else:
        # hai hàm dựng đứng khép: vòm sắt + hàng răng cài răng cưa
        ngoai = [(math.cos(a) * 5.6, yc + 0.4 + math.sin(a) * 6.0) for a in np.linspace(math.pi, 2 * math.pi, 16)]
        trong = [(math.cos(a) * 4.4, yc + 0.4 + math.sin(a) * 4.6) for a in np.linspace(2 * math.pi, math.pi, 16)]
        vom = ngoai + trong
        H.phan(vom, GIAY_TOI)
        H.gach(vom, khoang=0.9, day=0.42, tu=0.55)
        H.khoi(trong[::-1] + [(4.4, yc + 0.4)])
        rang = []
        for i in range(10):
            x = -3.8 + i * 0.84
            ymid = yc + 0.4 - math.sqrt(max(0.0, 1 - (x / 4.4) ** 2)) * 2.4
            rang.append((x, ymid + (0.9 if i % 2 else -0.9)))
        H.sang(rang, 0.45, mau=TRANG)
        H.phan([(-5.8, yc + 0.2), (5.8, yc + 0.2), (5.8, yc + 1.4), (-5.8, yc + 1.4)], GIAY_TOI, vien=0.5)   # đế bản lề
        H.phan(tron(0, yc + 0.8, 1.0, 0.45, n=10), SON, vien=0.35)
        for _ in range(3):   # vụn đất bắn
            x = rnd.uniform(-6, 6)
            H.khoi(tron(x, yc + 2.2 + rnd.uniform(0, 1), 0.35, 0.25, n=5))
    H.in_len(tr)


# ---------------------------------------------------------------- ô lau cháy (lớp sàn)

def ve_tro_lau(tr, chay: bool, seed=0):
    """Ô cỏ lau `^` cháy rụi, phủ đúng 64 × 64 px (góc trên-trái = góc ô): loang tro mực, gốc lau cháy đen đứng lởm chởm (không viền —
    trang trí sau luật). chay = than hồng còn đỏ (đốm son / lửa cáo / nghệ ở gốc lau + sợi khói giấy ố mờ); không = tro nguội."""
    rnd = random.Random(seed)
    S = 64
    tr.muc(lambda v: v.poly(khoi_tron(32, 36, 25, 21, 14, 0.3, seed)), (0, 0, S, S), a=0.5, lo=0.45)
    tr.muc(lambda v: v.poly(khoi_tron(31, 38, 15, 12, 10, 0.35, seed + 1)), (0, 0, S, S), a=0.45, lo=0.5)
    T = Bien(0, 0, K)
    H = Hinh(T, 0.0, seed)
    goc = []
    for _ in range(11):
        x, y = rnd.uniform(3.2, 12.8), rnd.uniform(5.5, 13.5)
        goc.append((x, y))
        L = rnd.uniform(1.6, 3.6)
        a = -math.pi / 2 + rnd.uniform(-0.6, 0.6)
        H.net([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L)], 0.5, 0.2)
    for _ in range(26):
        x, y = rnd.uniform(2.5, 13.5), rnd.uniform(3.5, 14.0)
        if (x - 8) ** 2 / 36 + (y - 9) ** 2 / 25 > 1:
            continue
        H.sang_poly(tron(x, y, rnd.uniform(0.2, 0.45), n=5), mau=GIAY_TOI if rnd.random() < 0.75 else TRANG)
    if chay:
        for i, (x, y) in enumerate(goc[:8]):
            mau = (SON, LUA_CAO, SON, NGHE)[i % 4]
            H.sang_poly(tron(x + rnd.uniform(-0.4, 0.4), y - 0.3, 0.55, 0.4, n=7), mau=mau)
        for _ in range(7):
            x, y = rnd.uniform(4, 12), rnd.uniform(6, 13)
            H.sang_poly(tron(x, y, 0.35, n=5), mau=LUA_CAO if rnd.random() < 0.5 else SON)
        for x0 in (6.0, 10.0):    # sợi khói
            pts = [(x0 + math.sin(t * 2.4) * 0.9, 8.0 - t * 6.5) for t in np.linspace(0, 1, 6)]
            H.sang(pts, 0.35, 0.1, mau=GIAY_TOI)
    H.in_len(tr, nen_giay=False, a_mau=0.8)


# ---------------------------------------------------------------- xuất

def _luu(frames, cot, rel, **thong_tin):
    to = KK.to(frames, cot)
    n = KK.giu_cach_dan(to)
    if n:
        print(f"  giữ cách lõi đạn: {rel} {n} px")
    chung.luu(to, rel)
    chung.dang_ky(rel, ti_le=TI_LE, cot=cot, hang=1, **thong_tin)
    return (rel, to)


def sinh() -> list:
    out = []
    # `o` thúng tre
    W, Hh = 96, 112
    cx, cy = 48, 104
    fr = [_khung(W, Hh, lambda t, n=n: ve_thung(t, cx, cy, n, seed=111), lambda t: _bong_dung(t, cx, cy, 8.5, 2.6), seed=111)
          for n in range(3)]
    fr.append(_khung(W, Hh, lambda t: ve_thung_vo(t, cx, cy - 6, seed=112), seed=112, vien=False))
    out.append(_luu(fr, 4, "vat_the/c2_thung_tre.png", khung=[W, Hh], khung_px=[W, Hh], chan_px=[cx, cy],
                    hoat_canh={"hp3": [0], "hp2": [1], "hp1": [2], "vo": [3]}, thay="vat_the/vo_sanh.png", chuong=2,
                    dat="như vo_sanh: chan_px trùng giữa đáy ô `o` (x = (ô.x + 0,5)·16, y = (ô.y + 1)·16 − 2 px logic); xếp theo y",
                    ghi_chu="lớp vỏ chương 2 của `o` (THIET_KE_MAN §4.1: thúng tre, bù nhìn rơm). Khung theo props.hp 3/2/1; prop_broken → "
                            "khung 3 dưới đất tới hết phòng. Viền mực ngoài ≈ 2 px logic + bóng = có luật (§3.4)"))
    # `x` đèn dầu đổ
    H2 = Hh + 32
    cy2 = cy + 32
    bong = lambda t: _bong_dung(t, cx, cy2, 9.5, 2.0)  # noqa: E731
    fr = [_khung(W, H2, lambda t, s=s: ve_den_dau(t, cx, cy2, s, seed=121), bong, seed=121) for s in (0, 1)]
    fr += [_khung(W, H2, lambda t: ve_den_dau(t, cx, cy2, 2, seed=121), bong,
                  lambda t, p=p: ve_lua_den(t, cx, cy2, pha=p, seed=122), seed=121) for p in (0.0, 0.5)]
    fr.append(_khung(W, H2, lambda t: ve_den_chay_xem(t, cx, cy2 - 6, seed=123), seed=123, vien=False))
    out.append(_luu(fr, 5, "vat_the/c2_den_dau.png", khung=[W, H2], khung_px=[W, H2], chan_px=[cx, cy2],
                    hoat_canh={"hp2": [0], "hp1": [1], "chay": [2, 3], "no": [4]}, fps_goi_y={"chay": 8}, thay="vat_the/vo_dau.png", chuong=2,
                    dat="như vo_dau (khung cao hơn 8 px logic để chứa lửa)",
                    ghi_chu="lớp vỏ chương 2 của `x` (§4.1: đèn dầu đổ, lau quanh cháy lan). props.fuse > 0 → 'chay' 8 fps + vòng đỏ "
                            "Telegraph của lõi; prop_exploded → khung 4 (vết cháy) dưới đất. Đai SON = nguy hiểm"))
    # `z` lồng chim
    H3 = 128
    cy3 = 120
    fr = [_khung(W, H3, lambda t, k=k: ve_long(t, cx, cy3, k, seed=131), lambda t: _bong_dung(t, cx, cy3, 9.0, 2.6), seed=131)
          for k in range(4)]
    out.append(_luu(fr, 4, "vat_the/c2_long_chim.png", khung=[W, H3], khung_px=[W, H3], chan_px=[cx, cy3],
                    hoat_canh={"khep": [0], "he": [1], "mo": [2], "mo_het_ngoc": [3]}, thay="vat_the/so_tai_tuong.png", chuong=2,
                    dat="chan_px trùng giữa đáy ô `z`; lồng cao ~26 px logic nhô lên ô trên (xếp theo y)",
                    ghi_chu="lớp vỏ chương 2 của `z` (§4.1: lồng chim cáo nhốt, bắn vỡ thả chim +8 Long Khí). khep/he = chim đậu, "
                            "mo = chim vỗ cánh + cửa hé (lúc bắn được); mo_het_ngoc = lồng vỡ trống, VẪN ĐỨNG (vẫn chặn)"))
    # `=` cửa cống
    fr = [_khung(W, Hh, lambda t, h=h: ve_cong(t, cx, cy, h, seed=141), lambda t: _bong_dung(t, cx, cy, 8.5, 2.4), seed=141)
          for h in (3, 2, 1, 0)]
    out.append(_luu(fr, 4, "vat_the/c2_cong.png", khung=[W, Hh], khung_px=[W, Hh], chan_px=[cx, cy],
                    hoat_canh={"hp3": [0], "hp2": [1], "hp1": [2], "vo": [3]}, chuong=2,
                    dat="một hình mỗi ô `=` (16 px logic): chan_px trùng giữa đáy ô; cửa rộng 2–3 ô = đặt cạnh nhau (cột kề thành cột đôi, "
                        "ngưỡng đá nối liền ±8 px logic); xếp theo y",
                    ghi_chu="§4.1 'Cống làng': bắn vỡ cửa `=` → nước nông tràn vùng định sẵn. Khung theo máu cửa (3/2/1); vỡ → khung 3 "
                            "(cột cụt + dòng nước chàm nhạt bọt trắng) tới hết phòng"))
    # `k` bẫy kẹp
    fr = [_khung(64, 64, lambda t, s=s: ve_bay(t, 32, 56, s, seed=151), lambda t: bong_dat(t, 32, 56 - 4 * K, 6.0 * K, 2.6 * K, a=0.34),
                 seed=151, quang=True) for s in (False, True)]
    out.append(_luu(fr, 2, "vat_the/c2_bay_kep.png", khung=[64, 64], khung_px=[64, 64], chan_px=[32, 56],
                    hoat_canh={"mo": [0], "sap": [1]}, chuong=2,
                    dat="chan_px trùng giữa đáy ô `k` (như vo_sanh); vật bẹp — vẽ ở lớp sàn hoặc xếp theo y đều được",
                    ghi_chu="§4.1 bẫy riêng chương 2: dẫm vào → Trói 0,6 s + mất 6; Cáo Lửa lao trúng → kẹp 1,5 s. 'mo' giương hàm, "
                            "'sap' khi vừa bắt (giữ tới hết hiệu lực). Viền mực + đĩa lẫy/dải vải SON: luôn đọc được, không nguỵ trang. 29/10 (chơi thử: giống "
                            "đồ nhặt / vỏ sò): to hơn (0,86), 10 răng trắng to, quầng giấy ố ngoài vành mực"))
    # ô lau cháy
    fr = [_khung(64, 64, lambda t, c=c: ve_tro_lau(t, c, seed=161), seed=161, vien=False) for c in (True, False)]
    out.append(_luu(fr, 2, "vat_the/c2_tro_lau.png", khung=[64, 64], khung_px=[64, 64],
                    hoat_canh={"chay": [0], "tro": [1]}, chuong=2,
                    dat="góc trên-trái khung = góc trên-trái ô `^` có cỏ lau nướng sẵn đã cháy (phủ đúng 1 ô); lớp sàn (dưới nhân vật)",
                    ghi_chu="§4.1 lau cháy lan: 'chay' trong 3 s ô cháy đỏ (vòng/ô đỏ cảnh báo do view vẽ), rồi 'tro' tới hết phòng. "
                            "Trang trí sau luật → không viền"))
    return out


def _nen_dem(w: int, h: int) -> "Image.Image":
    """Sàn đêm thật để xem: cắt một mảng sàn trơn (không nước) của nền nướng c2_03, lát lặp; thiếu tệp → màu nền chương 2."""
    from PIL import Image
    p = os.path.join(chung.DIR_ASSETS, "nen_phong", "c2_03", "nen.png")
    if os.path.exists(p):
        src = Image.open(p).convert("RGBA").crop((420, 1050, 620, 1200))
        bg = Image.new("RGBA", (w, h))
        for y in range(0, h, src.height):
            for x in range(0, w, src.width):
                bg.paste(src, (x, y))
        return bg
    return Image.new("RGBA", (w, h), hex_rgb(CHUONG[2]["nen"]) + (255,))


def main() -> int:
    from PIL import Image
    muc = sinh()
    chung.ghi_khung_json()
    # tờ xem: mỗi tờ một hàng — 100% (≈ cỡ trên Pixel 3, 4 px/logic) và 50% bên phải, trên sàn đêm thật; lưới ô 64 px mờ
    rows = []
    for ten, a in muc:
        im = Image.fromarray(a, "RGBA")
        nho = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
        w = im.width + nho.width + 48
        h = im.height + 16
        bg = _nen_dem(w, h)
        bg.alpha_composite(im, (8, 8))
        bg.alpha_composite(nho, (im.width + 32, 8 + im.height - nho.height))
        rows.append(bg)
    W = max(r.width for r in rows)
    S = Image.new("RGBA", (W, sum(r.height + 6 for r in rows)), (40, 40, 40, 255))
    y = 0
    for r in rows:
        S.alpha_composite(r, (0, y))
        y += r.height + 6
    print(chung.luu_out(S, "kgd_vat_the_c2.png"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
