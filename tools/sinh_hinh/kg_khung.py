#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Xuất khung hình HD — MODULE DÙNG CHUNG (luồng D, D2): vẽ một khung lên lớp trong suốt, ghép tờ, xoay 16 hướng,
kiểm chạm mép, dựng ảnh xem thử 100% / 33% trên nền giấy, cát, nước chàm.

Quy ước khung_hinh.json cho tờ HD (README assets, mục "HD"):
  - `ti_le`: 0.25 — 1 px texture = 0,25 px logic (texture ×4). View đặt Sprite2D.scale = ti_le (nhân thêm nhún/bẹp).
  - `khung` (tờ không phải quai/*) và `khung_px` (mọi tờ HD): cỡ MỘT khung bằng px texture; tờ = khung × cot / hang.
  - Điểm neo hậu tố `_px` (tam_px, chan_px, neo_ban_px...) = px texture trong khung, vẽ nhìn phải.
  - quai/*: `khung`, `tam`, `neo_ban`, `neo_ban_ds` giữ toạ độ LOGIC cũ (hợp đồng lõi + assets/data/quai.json của luồng B, test_ai_quai kiểm),
    hình HD đặt sao cho neo_ban_px − tam_px = 4 × (neo_ban − tam) — mũi kìm vẽ đúng chỗ lõi sinh đạn.
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image

import chung
from kg_khac import K, Tranh
from kg_mau import CHAM, GIAY, MUC, NGHE_NHAT, hex_rgb

TI_LE = 1.0 / K   # 0.25


def khung(w: int, h: int, ve, seed: int = 1, ss: int = 3) -> np.ndarray:
    """Vẽ một khung w × h px (texture) bằng hàm ve(tr) trên lớp trong suốt → RGBA uint8."""
    tr = Tranh(w, h, ss=ss, seed=seed, giay=None, toi_mep=0.0)
    ve(tr)
    return tr.rgba()


def to(khung_ds, cot: int) -> np.ndarray:
    """Ghép các khung cùng cỡ thành tờ lưới `cot` cột (theo hàng)."""
    h, w = khung_ds[0].shape[:2]
    hang = (len(khung_ds) + cot - 1) // cot
    t = np.zeros((hang * h, cot * w, 4), np.uint8)
    for i, k in enumerate(khung_ds):
        x, y = (i % cot) * w, (i // cot) * h
        t[y:y + h, x:x + w] = k
    return t


def ghep_doc(to_ds) -> tuple[np.ndarray, list[int]]:
    """Xếp các tờ dọc (căn trái). Trả (tờ, danh sách y bắt đầu)."""
    W = max(t.shape[1] for t in to_ds)
    H = sum(t.shape[0] for t in to_ds)
    out = np.zeros((H, W, 4), np.uint8)
    ys, y = [], 0
    for t in to_ds:
        out[y:y + t.shape[0], :t.shape[1]] = t
        ys.append(y)
        y += t.shape[0]
    return out, ys


def cham_mep(a: np.ndarray, nguong: int = 8) -> bool:
    """Hình chạm mép khung (alpha > nguong ở hàng/cột biên)?"""
    al = a[:, :, 3]
    return bool((al[0] > nguong).any() or (al[-1] > nguong).any() or (al[:, 0] > nguong).any() or (al[:, -1] > nguong).any())


def bao(a: np.ndarray, nguong: int = 8) -> tuple[int, int, int, int]:
    """Hộp bao phần có hình (x0, y0, x1, y1) theo px."""
    ys, xs = np.nonzero(a[:, :, 3] > nguong)
    if len(xs) == 0:
        return (0, 0, 0, 0)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def huong16(i: int) -> float:
    """Góc (radian) của cột i trong tờ 16 hướng: 0 sang phải, tăng theo chiều kim đồng hồ màn hình (y xuống)."""
    return i * math.tau / 16


# ---------------------------------------------------------------- xem thử

def nen(w: int, h: int, loai: str = "giay", seed: int = 3) -> np.ndarray:
    """Nền xem thử: giấy (giay), cát (cat: giấy + bản nghệ nhạt), nước chàm (cham), mực (muc)."""
    tr = Tranh(w, h, ss=2, seed=seed, giay=GIAY, toi_mep=0.0)
    m = np.ones((h, w), np.float32)
    if loai == "cat":
        tr.nhan(m, 0, 0, NGHE_NHAT, 0.55, van=0.4)
    elif loai == "cham":
        tr.nhan(m, 0, 0, CHAM, 0.88, van=0.3)
    elif loai == "muc":
        tr.nhan(m, 0, 0, MUC, 0.92, van=0.2)
    return tr.rgba()


def dat_len(dst: np.ndarray, src: np.ndarray, x: int, y: int) -> None:
    """Ghép src (RGBA) lên dst (RGBA đặc) tại (x, y), pha alpha."""
    chung.chong_pha(dst, src, x, y)


def thu_nho(a: np.ndarray, ti: float) -> np.ndarray:
    """Thu ảnh RGBA theo tỉ lệ (LANCZOS, như mipmap/ảnh store thu nhỏ)."""
    im = Image.fromarray(a, "RGBA")
    w, h = max(1, round(im.width * ti)), max(1, round(im.height * ti))
    return np.asarray(im.resize((w, h), Image.LANCZOS))


def giu_cach_dan(a: np.ndarray, nguong: float = 20.5, ac_mong: bool = False) -> int:
    """Luật màu dành riêng (06 §2, ΔE00 THUẦN): pixel đặc (alpha ≥ 128) nào cách lõi đạn địch DAN_A / DAN_B < nguong — thường là
    pixel pha mép giữa chàm và giấy, xám ngả lam đối sắc với hồng — được in đậm thêm về MỰC (30% mỗi lượt, ≤ 4 lượt). Sửa tại chỗ,
    trả số pixel đã đổi. Ngưỡng 20,5 chừa 0,5 cho làm tròn. Không đụng pixel đạn địch (tờ đạn địch không gọi hàm này).
    ac_mong=True (tờ chương 3+, story 006): kiểm cả màu SAU mọi bộ Ác Mộng của chuong.json (luật kiem_mau.py) — mép pha rêu–giấy xám lục
    sau shader chương 2 rơi sát lõi hồng."""
    import kiem_mau as KM
    from kg_mau import DAN_A, DAN_B
    m = a[:, :, 3] >= 128
    if not m.any():
        return 0
    px = a[m][:, :3].astype(np.float64)
    muc = np.array(hex_rgb(MUC), np.float64)
    doi = np.zeros(len(px), bool)
    for _ in range(4):
        q = np.clip(np.round(px), 0, 255).astype(np.uint8)
        gan = np.zeros(len(px), bool)
        for loi in (DAN_A, DAN_B):
            gan |= KM.de00_nhieu(hex_rgb(loi), q) < nguong
            if ac_mong:
                for g, n in KM._bo_ac_mong():
                    gan |= KM.de00_nhieu(hex_rgb(loi), KM.ac_mong_nhieu(q, g, n)) < nguong
        if not gan.any():
            break
        px[gan] = px[gan] * 0.7 + muc * 0.3
        doi |= gan
    if doi.any():
        sub = a[m]
        sub[:, :3] = np.clip(np.round(px), 0, 255).astype(np.uint8)
        a[m] = sub
    return int(doi.sum())


def mau_hex(h: str) -> tuple[int, int, int, int]:
    r, g, b = hex_rgb(h)
    return (r, g, b, 255)


def luu_out(a, ten: str) -> str:
    return chung.luu_out(a, ten)


def DIR_OUT() -> str:
    return chung.DIR_OUT


def duong_out(ten: str) -> str:
    return os.path.join(chung.DIR_OUT, ten)
