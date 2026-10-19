#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Dựng thử một cảnh trận trùm phụ c1_phu để soát mắt độ đọc được (02 §12 mục 6, 07 §9.5). Chỉ để xem — không phải asset.

Ghi `tools/out/xem_phong_c1_phu.png`: cùng một cảnh ở cỡ thật, ×2 và thu 50% (song tuyến, như ảnh chụp trận thu nhỏ).
Cảnh: sơ đồ `data/phong/c1_phu.json` (luồng G, chỉ đọc; ô `B` giữa hồ vẽ là nước), cửa đồng đóng, Thuồng Luồng uốn trong hồ,
rồng nước (Hóa Rồng) bơi cạnh nó, Long Quân, 6 quái chương 1 trên cát, và đạn địch A/B đủ 3 cỡ (6, 8, 10 px) rải trên cát,
trên nước và sát thân trùm. Đọc mọi hình từ godot/assets + thông tin khung đã đăng ký (chạy sau các script sinh hình).
"""
from __future__ import annotations

import json
import math
import os

import numpy as np
from PIL import Image

import chung
import chuoi as C
import tiles

QUAI = (("c1_tom_binh", 3, 3), ("c1_cua_da", 12, 3), ("c1_sua_lua", 4, 20), ("c1_ca_kiem", 12, 21),
        ("c1_oc_muon_hon", 3, 6), ("c1_oc_con", 13, 6))     # (tên, cột ô, hàng ô) — tâm quái ở giữa ô


def _info(rel: str) -> dict:
    if rel in chung._KHUNG:
        return chung._KHUNG[rel]
    with open(chung.FILE_KHUNG, encoding="utf-8") as f:
        return json.load(f)[rel]


def _anh(rel: str) -> np.ndarray:
    return np.array(Image.open(os.path.join(chung.DIR_ASSETS, rel)).convert("RGBA"))


def _dat_khung(nen: np.ndarray, rel: str, khung: int, x: float, y: float) -> None:
    """Đặt khung số `khung` của tờ `rel` sao cho điểm `tam` (hoặc `chan`, hoặc tâm khung) trùng (x, y)."""
    e = _info(rel)
    to = _anh(rel)
    w, h = e["khung"]
    cot = e.get("cot", 1)
    o = to[(khung // cot) * h:(khung // cot + 1) * h, (khung % cot) * w:(khung % cot + 1) * w]
    tx, ty = e.get("tam", e.get("chan", [w // 2, h // 2]))
    chung.chong(nen, o, int(round(x - tx)), int(round(y - ty)))


def _dan(nen: np.ndarray, ten: str, hang: int, x: float, y: float) -> None:
    to = _anh(f"dan/{ten}.png")
    o = to[hang * 10:(hang + 1) * 10, 0:10]
    chung.chong(nen, o, int(round(x - 5)), int(round(y - 5)))


def dung_canh() -> np.ndarray | None:
    p = os.path.join(chung.DIR_GAME, "godot", "data", "phong", "c1_phu.json")
    if not os.path.exists(p):
        return None
    with open(p, encoding="utf-8") as f:
        luoi = [r.replace("B", "~") for r in json.load(f)["luoi"]]
    T = tiles.T
    to_tile = _anh("tiles/c1_tiles.png")
    phong = tiles.ve_phong(luoi, to_tile)
    img = chung.moi(phong.shape[1], phong.shape[0] + 8)
    chung.chong(img, phong, 0, 8)
    cua = _anh("tiles/cua_dong.png")
    chung.chong(img, cua[:, 0:48], luoi[0].index("D") * T, 0)
    oy = 8                                              # phòng lệch 8 px xuống (phần cửa nhô)
    # hồ: cột 5–10, hàng 8–17 → tâm ~ (128, 208)
    hx, hy = 8 * T, 13 * T + oy
    tl = _info("trum/thuong_luong.png")
    kh = tl["khoang_dot_goi_y"]
    C.dat_chuoi(img, _anh("trum/thuong_luong.png"), tl["manh"], ["dau_ngam"] + ["dot"] * 7 + ["duoi"],
                [kh["dau_dot"]] + [kh["dot_dot"]] * 7,
                lambda t: (hx + 22 * math.sin(t / 16.0), hy - 52 + t * 0.95))
    rn = _info("nhan_vat/rong_nuoc.png")
    kr = rn["khoang_dot_goi_y"]
    C.dat_chuoi(img, _anh("nhan_vat/rong_nuoc.png"), rn["manh"], ["dau_ngam", "than", "than", "duoi"],
                [kr["dau_than"], kr["than_than"], kr["than_duoi"]],
                lambda t: (hx - 30 + t * 0.9, hy + 44 + 6 * math.sin(t / 6.0)))
    _dat_khung(img, "nhan_vat/long_quan.png", 10, 8.5 * T, 22.5 * T + oy)
    for ten, cx, cy in QUAI:
        _dat_khung(img, f"quai/{ten}.png", 0, (cx + 0.5) * T, (cy + 0.5) * T + oy)
    # đạn: trên cát (hàng 5–6), trên nước (trong hồ), sát thân trùm; A và B, cỡ 6 / 8 / 10
    rng = chung.rng(7)
    for k in range(3):
        for j, ten in enumerate(("dan_dich_a", "dan_dich_b")):
            _dan(img, ten, k, 2 * T + k * 22 + j * 11, 6 * T + oy + j * 10)            # cát trên
            _dan(img, ten, k, 10 * T + k * 22 + j * 11, 19 * T + oy + j * 10)          # cát dưới
            _dan(img, ten, k, 5.6 * T + k * 14, 9.2 * T + oy + j * 14)                 # nước
            _dan(img, ten, k, hx + 4 + k * 12 + j * 6, hy + 4 + j * 12)                 # sát thân trùm
    for i in range(24):                                                                 # một vòng tỏa đạn 6 px
        g = 2 * math.pi * i / 24
        r = 40 + 4 * float(rng.random())
        _dan(img, "dan_dich_a" if i % 2 == 0 else "dan_dich_b", 0, hx + r * math.cos(g), hy - 20 + r * math.sin(g))
    return img


def sinh() -> list[tuple]:
    img = dung_canh()
    if img is None:
        return []
    nua = np.array(Image.fromarray(img, "RGBA").resize((img.shape[1] // 2, img.shape[0] // 2), Image.BILINEAR))
    x1, x2 = chung.phong_to(img, 1), chung.phong_to(img, 2)
    khe = 16
    W = x1.shape[1] + x2.shape[1] + nua.shape[1] + 2 * khe
    H = x2.shape[0]
    out = chung.moi(W, H, chung.NEN_TONG_HOP)
    chung.chong(out, x1, 0, 0)
    chung.chong(out, x2, x1.shape[1] + khe, 0)
    chung.chong(out, nua, x1.shape[1] + x2.shape[1] + 2 * khe, 0)
    chung.luu_out(out, "xem_phong_c1_phu.png")
    return [("c1_phu dựng thử: trùm phụ + rồng + quái + đạn 6/8/10 px ×1", img, 1), ("×2", img, 2),
            ("thu 50% (song tuyến) ×1", nua, 1), ("thu 50% phóng ×2 để soi", nua, 2)]


if __name__ == "__main__":
    m = sinh()
    print(chung.tong_hop("tran", m))
