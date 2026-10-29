#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Atlas HUD trong trận (story 007 vòng 2, 07 §10 draw call ≤ 60): gộp các tờ mà `src/ui/hud.gd` vẽ trên xà HUD — dải `ui/hud_dai.png`,
thanh `ui/thanh.png`, biểu tượng `ui/hud.png`, ốc tiền `ui/tien.png`, nút con dấu `ui/nut_nho.png` — và một ô TRẮNG (hình chữ nhật trơn:
xà mực, lòng thanh, nhũ Long Khí đầy) vào MỘT tờ `ui/hud_atlas.png`. Trước: mỗi lần đổi texture trên xà HUD là một lô vẽ (trắng → dải →
trắng → thanh → biểu tượng → ốc tiền → nút ≡: 6–7 draw call); nay cả xà + nút ≡ là một lô.

Từng tờ chép NGUYÊN pixel vào ô của nó (không đổi hình); quanh mỗi ô đệm DEM px chép mép (như kẹp mép khi lấy mẫu tờ riêng; mipmap mức 0–3
không loang sang ô bên). Ô bắt đầu ở bội của 8 px. khung_hinh.json › ui/hud_atlas.png › vung = {tờ gốc: [x, y, w, h] px trong atlas,
"trang": [x, y, w, h] lòng ô trắng (đã thụt khỏi mép)}. Chạy sau kgd_giao_dien (tat_ca.py, nhóm D2) — tờ gốc đổi thì atlas đổi theo.
    python3 tools/sinh_hinh/kgd_hud_atlas.py      # rồi GODOT --headless --path . --import; python3 tools/sinh_hinh/kg_import.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)

import chung  # noqa: E402

TO = ["ui/hud_dai.png", "ui/thanh.png", "ui/hud.png", "ui/nut_nho.png", "ui/tien.png"]
RA = "ui/hud_atlas.png"
DEM = 8
TRANG = 32          # ô trắng 32 × 32 px; vùng dùng = lòng 16 × 16 (thụt 8 px — lọc song tuyến / mip không chạm mép)
RONG = 2048


def _o(w: int, h: int) -> tuple[int, int]:
    return (-(-(w + 2 * DEM) // 8) * 8, -(-(h + 2 * DEM) // 8) * 8)


def sinh() -> list:
    anh = []
    for rel in TO:
        p = os.path.join(chung.DIR_ASSETS, rel)
        anh.append((rel, np.asarray(Image.open(p).convert("RGBA"))))
    anh.append(("trang", np.full((TRANG, TRANG, 4), 255, np.uint8)))
    # xếp kệ theo thứ tự trên (tờ rộng trước)
    vi_tri = []
    x = y = cao_hang = 0
    for rel, a in anh:
        ow, oh = _o(a.shape[1], a.shape[0])
        if x + ow > RONG:
            x, y, cao_hang = 0, y + cao_hang, 0
        vi_tri.append((x, y))
        x += ow
        cao_hang = max(cao_hang, oh)
    cao = y + cao_hang
    cao = 1 << (cao - 1).bit_length()
    out = np.zeros((cao, RONG, 4), np.uint8)
    vung = {}
    for (rel, a), (ox, oy) in zip(anh, vi_tri):
        h, w = a.shape[:2]
        # đệm chép mép: np.pad "edge"
        pad = np.pad(a, ((DEM, DEM), (DEM, DEM), (0, 0)), mode="edge")
        out[oy:oy + h + 2 * DEM, ox:ox + w + 2 * DEM] = pad
        if rel == "trang":
            vung["trang"] = [ox + DEM + 8, oy + DEM + 8, TRANG - 16, TRANG - 16]
        else:
            vung[rel] = [ox + DEM, oy + DEM, w, h]
    chung.luu_pil(Image.fromarray(out, "RGBA"), RA)
    chung.dang_ky(RA, khung=[RONG, cao], khung_px=[RONG, cao], ti_le=0.25, cot=1, hang=1, vung=vung,
                  ghi_chu="story 007 vòng 2: atlas xà HUD (hud.gd) — mỗi tờ gốc chép nguyên pixel ở `vung[tờ]`, đệm %d px chép mép; "
                          "`vung.trang` = lòng ô trắng cho hình chữ nhật trơn (draw_rect → một lô với texture)" % DEM)
    return [(RA, out, 1.0)]


if __name__ == "__main__":
    sinh()
    print(chung.ghi_khung_json())
