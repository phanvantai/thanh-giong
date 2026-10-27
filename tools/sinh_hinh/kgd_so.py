#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Phông số VECTOR CÓ VIỀN cho HD (luồng D2; 06 §0.3 "số dùng phông vector có viền (MSDF) thay phông số pixel").

Không vẽ bitmap: dùng Be Vietnam Pro Bold dựng MSDF trong Godot (sắc ở mọi tỉ lệ, viền do Godot dựng từ trường khoảng cách) +
LabelSettings viền mực sẵn theo mockup_tran.png (số trắng điệp viền mực; chí mạng to hơn; chữ trạng thái vàng nghệ).
Xuất:
  assets/phong/so_vien.ttf (+ .import: multichannel_signed_distance_field = true, msdf_pixel_range 16, msdf_size 64)
  assets/phong/so_vien_thuong.tres     LabelSettings: 16 px, TRANG, viền 4 px MUC          — số sát thương thường (story 001 chơi thử lượt 1: 12 px nhỏ trên màn 6")
  assets/phong/so_vien_chi_mang.tres   LabelSettings: 22 px, TRANG, viền 5 px MUC          — chí mạng (đặt trên mộc son của F)
  assets/phong/so_vien_vang.tres       LabelSettings: 11 px, NGHE, viền 3 px MUC           — chữ trạng thái "Cháy", "Độn!"
  assets/phong/so_vien_ne.tres         LabelSettings: 16 px, NGỌC #3FB5A8, viền 4 px MUC  — "Né!" (đề xuất lượt 3 T2: bằng số sát thương;
                                       viền 4 ở MSDF 64 ≈ 1 px tối ở cỡ 16 — như số thường)
  assets/phong/so_vien_hud.tres        LabelSettings: 10 px, TRANG, viền 3 px MUC          — 96/120, 128 trên HUD
Cỡ là px LOGIC (canvas_items stretch phóng lên); MSDF giữ nét ở mọi cỡ, outline_size ≤ msdf_pixel_range / 2.
Chạy: python3 tools/sinh_hinh/kgd_so.py   rồi mở Godot / `--import` một lần.
"""
from __future__ import annotations

import os
import shutil
import sys

DIR = os.path.dirname(os.path.abspath(__file__))
DIR_PHONG = os.path.join(os.path.dirname(os.path.dirname(DIR)), "assets", "phong")
NGUON = os.path.join(DIR_PHONG, "BeVietnamPro-Bold.ttf")
DICH = os.path.join(DIR_PHONG, "so_vien.ttf")

IMPORT = """[remap]

importer="font_data_dynamic"
type="FontFile"

[deps]

source_file="res://assets/phong/so_vien.ttf"

[params]

Rendering=null
antialiasing=1
generate_mipmaps=true
disable_embedded_bitmaps=true
multichannel_signed_distance_field=true
msdf_pixel_range=16
msdf_size=64
allow_system_fallback=false
force_autohinter=false
modulate_color_glyphs=false
hinting=0
subpixel_positioning=0
keep_rounding_remainders=true
oversampling=0.0
Fallbacks=null
fallbacks=[]
Compress=null
compress=true
preload=[]
language_support={}
script_support={}
opentype_features={}
"""


def _mau(h: str) -> str:
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return f"Color({r:.4f}, {g:.4f}, {b:.4f}, 1)"


def _nhan(ten: str, co: int, mau: str, vien: int, mau_vien: str = "#1C1814", bong: int = 0) -> None:
    s = f"""[gd_resource type="LabelSettings" load_steps=2 format=3]

[ext_resource type="FontFile" path="res://assets/phong/so_vien.ttf" id="1_so"]

[resource]
font = ExtResource("1_so")
font_size = {co}
font_color = {_mau(mau)}
outline_size = {vien}
outline_color = {_mau(mau_vien)}
shadow_size = {bong}
shadow_color = Color(0.1098, 0.0941, 0.0784, 0.6)
shadow_offset = Vector2(1, 1)
"""
    with open(os.path.join(DIR_PHONG, ten), "w", encoding="utf-8") as f:
        f.write(s)


def main() -> int:
    shutil.copyfile(NGUON, DICH)
    p = DICH + ".import"
    # giữ uid/đường dẫn Godot đã sinh (nếu có), chỉ đặt lại [params]
    cu = open(p, encoding="utf-8").read() if os.path.exists(p) else ""
    if "multichannel_signed_distance_field=true" not in cu:
        with open(p, "w", encoding="utf-8") as f:
            f.write(IMPORT)
    _nhan("so_vien_thuong.tres", 16, "#FAF4E4", 4)
    _nhan("so_vien_chi_mang.tres", 22, "#FAF4E4", 5, bong=1)
    _nhan("so_vien_vang.tres", 11, "#E7A321", 3)
    _nhan("so_vien_ne.tres", 16, "#3FB5A8", 4)
    _nhan("so_vien_hud.tres", 10, "#FAF4E4", 3)
    print(DICH)
    return 0


if __name__ == "__main__":
    sys.exit(main())
