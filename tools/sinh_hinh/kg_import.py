#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Đặt tham số nhập cho texture HD: mipmap (06 §0.3: lọc Linear + mipmap; view thu ×0,25 nên KHÔNG có mipmap thì răng cưa/nhấp nháy)
và NÉN VRAM (HUONG §11; review 19/10 mục 8: tờ của D ~39 MB RGBA + mip, Pixel 3 khựng 120–216 ms lần Hóa Rồng đầu).

1. `mipmaps/generate=true` cho mọi tờ HD (mục khung_hinh.json có `ti_le`) — D và D2.
2. `compress/mode=2` (VRAM) + `compress/high_quality=true` (BPTC trên máy tính, ASTC 4×4 trên điện thoại; project.godot đã bật
   `import_etc2_astc`) cho tờ HD trong NEN_VRAM_THU_MUC (thư mục của luồng D), TRỪ `dan/` (đạn: view cắt từng khung thành ImageTexture
   — nén không lợi gì, còn làm lệch màu lõi đạn dành riêng). 8 bit/px thay vì 32 → bộ nhớ texture ÷ 4. Đọc pixel lúc chạy: view đã
   `decompress()` (bullet_view, world_view, test_giao_dien_m1). D2 muốn nén tờ của mình: thêm thư mục vào NEN_VRAM_THU_MUC.
File `.import` do Godot tạo khi nhập lần đầu → quy trình:
    GODOT --headless --path godot --import          # nhập ảnh mới (tạo .import)
    python3 tools/sinh_hinh/kg_import.py            # bật mipmap (in số file đã sửa)
    GODOT --headless --path godot --import          # nhập lại với mipmap
3. Nền phòng nướng sẵn `nen_phong/<map_id>/nen.png` (D2, không có mục khung_hinh.json): `compress/mode=1` (WebP lossy,
   `compress/lossy_quality=0.9`). Lossless cũ ~3,2 MB/tấm, 12 tấm = 40% APK (94,6 MB > 80 MB của 07 §10, Pixel 3 lượt 2) → ~1,3 MB/tấm
   kể cả mip; APK debug 67,7 → ~70 MB, release ~68 MB. So 100% / 33% / 300%: không thấy vệt khối ở mực phẳng hay vân giấy.
   CÁI GIÁ (chờ trưởng nhóm / 06 §2 chốt): WebP lossy lấy mẫu sắc độ 4:2:0 → vài trăm–4.700 px lẻ (≤ 0,15%) ở mép nước xám-lam / mực
   cách lõi đạn A chỉ ΔE00 13,9 (luật 1 của kiem_mau đòi ≥ 20; q 1,0 vẫn 13,9). kiem_mau quét PNG gốc nên vẫn ĐẠT; luật 2 (tách nền
   bằng vành mực / quầng) trên bản đã giải vẫn ≥ 33. Pha song tuyến ½ px của bản lossless cũng đã xuống 14,8 (trieu.png).
   Lớp nhỏ (`dao_cu`, `truoc`, `trieu`, `trieu_bot`) GIỮ lossless: `dao_cu` phải trùng từng pixel với nền, `trieu` sát lõi A nhất (20,5).
   Bộ nhớ lúc chạy không đổi (giải về RGBA như lossless).
Mã thoát 0; in "cần nhập lại" nếu có file vừa sửa. Dùng chung cho D2 (tờ HD nào có `ti_le` trong khung_hinh.json đều được bật).
Đề nghị luồng A: đặt mặc định nhập texture trong project.godot (`importer_defaults/texture` › mipmaps/generate=true) thì không cần bước này.
"""
from __future__ import annotations

import json
import os
import re
import sys

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)

import chung  # noqa: E402


def danh_sach_hd() -> list[str]:
    if not os.path.exists(chung.FILE_KHUNG):
        return []
    with open(chung.FILE_KHUNG, encoding="utf-8") as f:
        k = json.load(f)
    return sorted(rel for rel, e in k.items() if isinstance(e, dict) and "ti_le" in e)


# Pixel 3 lượt 2 (PSS 403–500 MB, Graphics 286 > 250): thêm `ui/` (thẻ, bánh xe Ngũ hành, HUD ~17 MB RGBA) và `vat_the/` (cửa, vò, lưới)
# — không view nào đọc pixel của hai thư mục này (get_image chỉ ở dan/ và nen_phong/*/dao_cu).
NEN_VRAM_THU_MUC = ("nhan_vat", "quai", "trum", "fx", "ho_ve", "vat_pham", "ui", "vat_the")


def can_nen(rel: str) -> bool:
    return rel.split("/", 1)[0] in NEN_VRAM_THU_MUC


def _xoa_md5(s: str) -> None:
    """Xoá .md5 của bản nhập cũ để `--import` nhập lại ngay (Godot không luôn nhận ra .import vừa đổi tham số)."""
    m = re.search(r'path(?:\.\w+)?="res://(\.godot/imported/[^"]+?)(?:\.(?:s3tc|etc2|bptc|astc))?\.ctex"', s)
    if m:
        p = os.path.join(os.path.dirname(chung.DIR_ASSETS), m.group(1) + ".md5")
        if os.path.exists(p):
            os.remove(p)


def bat_mipmap(rels: list[str]) -> tuple[int, list[str]]:
    sua, thieu = 0, []
    for rel in rels:
        p = os.path.join(chung.DIR_ASSETS, rel + ".import")
        if not os.path.exists(p):
            thieu.append(rel)
            continue
        s = open(p, encoding="utf-8").read()
        moi = s.replace("mipmaps/generate=false", "mipmaps/generate=true")
        if can_nen(rel):
            moi = moi.replace("compress/mode=0", "compress/mode=2").replace("compress/high_quality=false", "compress/high_quality=true")
        if moi != s:
            open(p, "w", encoding="utf-8").write(moi)
            _xoa_md5(s)
            sua += 1
    return sua, thieu


NEN_PHONG_CHAT_LUONG = "0.9"


def danh_sach_nen_phong() -> list[str]:
    goc = os.path.join(chung.DIR_ASSETS, "nen_phong")
    if not os.path.isdir(goc):
        return []
    return sorted(f"nen_phong/{d}/{f}" for d in os.listdir(goc) if os.path.isdir(os.path.join(goc, d))
                  for f in os.listdir(os.path.join(goc, d)) if f.endswith(".png"))


def la_nen_lossy(rel: str) -> bool:
    return os.path.basename(rel) == "nen.png"


def nen_lossy(rels: list[str]) -> tuple[int, list[str]]:
    """Nền phòng: `nen.png` WebP lossy, lớp khác lossless (mục 3). TẮT mipmap mọi lớp (vẽ 1 : 1, không cuộn — D lượt 2)."""
    sua, thieu = 0, []
    for rel in rels:
        p = os.path.join(chung.DIR_ASSETS, rel + ".import")
        if not os.path.exists(p):
            thieu.append(rel)
            continue
        s = open(p, encoding="utf-8").read()
        if la_nen_lossy(rel):
            moi = re.sub(r"compress/mode=\d+", "compress/mode=1", s)
            moi = re.sub(r"compress/lossy_quality=[0-9.]+", "compress/lossy_quality=" + NEN_PHONG_CHAT_LUONG, moi)
        else:
            moi = s.replace("compress/mode=1", "compress/mode=0")
        # D lượt 2 (PSS Pixel 3 > 250 MB): nền phòng đứng yên, vẽ 1 : 1 trên máy 1080 (ti_le 0,25 × 4) → mipmap chỉ tốn +33% VRAM
        # (≈ 4 MB / tấm nen, ×2 phòng thường trú). Máy nhỏ hơn (0,67×) lọc Linear vẫn mịn vì nền không cuộn.
        moi = moi.replace("mipmaps/generate=true", "mipmaps/generate=false")
        if moi != s:
            open(p, "w", encoding="utf-8").write(moi)
            _xoa_md5(s)
            sua += 1
    return sua, thieu


def main() -> int:
    sua, thieu = bat_mipmap(danh_sach_hd())
    sua_n, thieu_n = nen_lossy(danh_sach_nen_phong())
    sua += sua_n
    thieu += thieu_n
    print(f"kg_import: sửa tham số nhập (mipmap / nén VRAM / nền phòng WebP) {sua} file" + (" — cần nhập lại (GODOT --headless --path godot --import)" if sua else ""))
    if thieu:
        print("  chưa có .import (chạy --import trước):", ", ".join(thieu))
    return 0


if __name__ == "__main__":
    sys.exit(main())
