#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Vẽ mảnh "chuỗi đốt" xoay sẵn nhiều hướng (07 §8 `Chain`; 06 §4.4).

Trùm đốt (Thuồng Luồng, sau này Ngư Tinh, Rết Tinh) và rồng Hóa Rồng bơi theo mọi hướng. Xoay sprite pixel bằng
`rotation` làm vỡ nét, nên mỗi mảnh được DỰNG LẠI ở từng hướng từ hình học trong hệ toạ độ cục bộ:
    u = trục dọc thân (dương = hướng bơi, về phía đầu), v = trục ngang (dương = bên phải khi nhìn theo hướng bơi).
Sau khi xoay, mỗi lớp được tô 3 bậc theo pháp tuyến TRONG KHÔNG GIAN MÀN HÌNH (ánh sáng luôn từ trên-trái,
06 §1) rồi viền 1 px den_than. Hướng i = i × 360°/so_huong, 0 = sang phải, tăng theo chiều kim đồng hồ màn hình
(trục y hướng xuống) — cùng quy ước với dan/lao.png.

Một mảnh = danh sách lớp vẽ theo thứ tự; mỗi lớp:
    (ham_mat_na(u, v) -> bool[...], mau)          mau = (tối, giữa, sáng) tô khối, hoặc một màu đặc
"""
from __future__ import annotations

import math
from typing import Callable, Sequence

import numpy as np

import chung

HamMatNa = Callable[[np.ndarray, np.ndarray], np.ndarray]
Lop = tuple  # (HamMatNa, mau | (toi, giua, sang)[, sigma])


def toa_do(w: int, h: int, goc: float, tam: tuple[float, float] | None = None
           ) -> tuple[np.ndarray, np.ndarray]:
    """Toạ độ cục bộ (u, v) của tâm từng pixel trong khung w × h khi mảnh quay `goc` (radian)."""
    cx, cy = (w / 2.0, h / 2.0) if tam is None else tam
    yy, xx = np.mgrid[0:h, 0:w]
    dx, dy = xx + 0.5 - cx, yy + 0.5 - cy
    c, s = math.cos(goc), math.sin(goc)
    u = dx * c + dy * s
    v = -dx * s + dy * c
    return u, v


def dung_manh(w: int, h: int, goc: float, lop: Sequence[Lop], vien: bool = True,
              ty_le: float = 1.0) -> np.ndarray:
    u, v = toa_do(w, h, goc)
    u, v = u / ty_le, v / ty_le
    a = chung.moi(w, h)
    for l in lop:
        ham, mau = l[0], l[1]
        sigma = l[2] if len(l) > 2 else 1.0
        m = ham(u, v)
        if not m.any():
            continue
        if isinstance(mau, tuple) and len(mau) == 3 and isinstance(mau[0], tuple):
            o = chung.moi(w, h)
            chung.to_khoi(o, m, mau[0], mau[1], mau[2], sigma=sigma, nguong=0.3)
            chung.chong(a, o)
        else:
            a[m] = mau
    return chung.vien(a) if vien else a


def cham_mep(a: np.ndarray) -> bool:
    """Có pixel đặc nằm trên mép khung không (viền bị cắt → mảnh phải thu nhỏ)."""
    m = a[:, :, 3] > 0
    return bool(m[0, :].any() or m[-1, :].any() or m[:, 0].any() or m[:, -1].any())


def to_huong(w: int, h: int, lop: Sequence[Lop], so_huong: int = 16, ten: str = "") -> list[np.ndarray]:
    """Dựng mảnh ở `so_huong` hướng. Nếu ở hướng nào đó hình chạm mép khung (viền sẽ bị cắt) thì thu nhỏ
    đều cả mảnh (bước 3%) cho tới khi mọi hướng lọt khung — cùng một tỉ lệ cho mọi hướng để đốt không 'thở'."""
    ty_le = 1.0
    while ty_le > 0.6:
        out = [dung_manh(w, h, i * 2 * math.pi / so_huong, lop, ty_le=ty_le) for i in range(so_huong)]
        if not any(cham_mep(k) for k in out):
            if ty_le < 0.995:
                print(f"  (chuoi) mảnh {ten} {w}×{h}: thu nhỏ còn {ty_le:.2f} để lọt khung")
            return out
        ty_le -= 0.03
    raise AssertionError(f"mảnh {ten} không lọt khung {w}×{h}")


# --- hình học cục bộ -------------------------------------------------------------------------
def elip(u0: float, v0: float, ru: float, rv: float) -> HamMatNa:
    return lambda u, v: ((u - u0) / ru) ** 2 + ((v - v0) / rv) ** 2 <= 1.0


def da_giac(diem: Sequence[tuple[float, float]]) -> HamMatNa:
    """Đa giác lồi hoặc lõm (kiểm chẵn-lẻ) trong toạ độ (u, v)."""
    pts = list(diem)

    def ham(u: np.ndarray, v: np.ndarray) -> np.ndarray:
        trong = np.zeros(u.shape, dtype=bool)
        n = len(pts)
        for i in range(n):
            u1, v1 = pts[i]
            u2, v2 = pts[(i + 1) % n]
            cat = ((v1 > v) != (v2 > v))
            with np.errstate(divide="ignore", invalid="ignore"):
                ux = (u2 - u1) * (v - v1) / (v2 - v1 + 1e-12) + u1
            trong ^= cat & (u < ux)
        return trong
    return ham


def doan(u1: float, v1: float, u2: float, v2: float, r: float) -> HamMatNa:
    """Đoạn thẳng dày (bán kính r) từ (u1, v1) tới (u2, v2)."""
    def ham(u: np.ndarray, v: np.ndarray) -> np.ndarray:
        du, dv = u2 - u1, v2 - v1
        L2 = du * du + dv * dv
        t = np.clip(((u - u1) * du + (v - v1) * dv) / max(L2, 1e-9), 0.0, 1.0)
        return (u - (u1 + t * du)) ** 2 + (v - (v1 + t * dv)) ** 2 <= r * r
    return ham


def hop(*ham: HamMatNa) -> HamMatNa:
    def h(u: np.ndarray, v: np.ndarray) -> np.ndarray:
        m = ham[0](u, v)
        for f in ham[1:]:
            m = m | f(u, v)
        return m
    return h


def tru(a: HamMatNa, b: HamMatNa) -> HamMatNa:
    return lambda u, v: a(u, v) & ~b(u, v)


def giao(a: HamMatNa, b: HamMatNa) -> HamMatNa:
    return lambda u, v: a(u, v) & b(u, v)


def doi_xung(f: Callable[[float], HamMatNa]) -> HamMatNa:
    """Hợp hai bản đối xứng qua trục u: f(+1) | f(-1) (f nhận dấu của v)."""
    return hop(f(1.0), f(-1.0))


def cham(u0: float, v0: float, r: float = 0.75) -> HamMatNa:
    return lambda u, v: (u - u0) ** 2 + (v - v0) ** 2 <= r * r


def to_ghep(hang: Sequence[Sequence[np.ndarray]]) -> tuple[np.ndarray, list[int]]:
    """Ghép nhiều hàng khung (mỗi hàng cùng cỡ, có thể khác cỡ giữa các hàng) thành một tờ; trả (tờ, y từng hàng)."""
    W = max(sum(k.shape[1] for k in r) for r in hang)
    H = sum(r[0].shape[0] for r in hang)
    to = chung.moi(W, H)
    ys = []
    y = 0
    for r in hang:
        ys.append(y)
        x = 0
        for k in r:
            chung.chong(to, k, x, y)
            x += k.shape[1]
        y += r[0].shape[0]
    return to, ys


def cat_manh(to: np.ndarray, manh: dict, ten: str, i: int) -> np.ndarray:
    e = manh[ten]
    w, h = e["khung"]
    return to[e["y"]:e["y"] + h, e["x"] + i * w:e["x"] + (i + 1) * w]


def dat_chuoi(nen: np.ndarray, to: np.ndarray, manh: dict, thu_tu: Sequence[str],
              khoang: Sequence[float], duong: Callable[[float], tuple[float, float]],
              so_huong: int = 16, t0: float = 0.0) -> None:
    """Đặt chuỗi đốt lên `nen` dọc đường cong duong(t) (t tăng = về phía đuôi), cách nhau `khoang[k]` px theo
    độ dài cung — như Chain của lõi (đốt bám vết đầu). Vẽ từ đuôi lên đầu. Chỉ để xem thử."""
    # lấy mẫu dày đường cong rồi đo độ dài cung
    ts = np.linspace(t0, t0 + 400.0, 8000)
    pts = np.array([duong(t) for t in ts])
    seg = np.hypot(np.diff(pts[:, 0]), np.diff(pts[:, 1]))
    cung = np.concatenate([[0.0], np.cumsum(seg)])
    vi_tri = []
    d = 0.0
    for k in range(len(thu_tu)):
        if k > 0:
            d += khoang[k - 1]
        j = int(np.searchsorted(cung, d))
        vi_tri.append((pts[j], pts[max(j - 5, 0)]))   # điểm và điểm hơi phía trước (hướng bơi)
    for k in range(len(thu_tu) - 1, -1, -1):
        (x, y), (px, py) = vi_tri[k]
        g = math.atan2(py - y, px - x)
        i = int(round(g / (2 * math.pi / so_huong))) % so_huong
        o = cat_manh(to, manh, thu_tu[k], i)
        chung.chong(nen, o, int(round(x - o.shape[1] / 2)), int(round(y - o.shape[0] / 2)))
