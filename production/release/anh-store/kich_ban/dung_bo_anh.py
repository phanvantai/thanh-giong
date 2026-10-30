#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Dựng bộ ảnh store từ ảnh thô của chup_store.sh (story 008, production/release/anh-store/README.md).

    python3 dung_bo_anh.py <thư mục thô> [--icon]

<thư mục thô>/<play|ios>/<vi|en>/<cảnh>/<khung>.png  →  production/release/anh-store/<play|ios>/<vi|en>/NN_<tên>.png
(RGB, không alpha; PNG, nếu > 8 MB thì JPEG q92) + bang_tiep_xuc.png mỗi bộ. Kiểm cỡ đúng: play 1080 × 2160, ios 1320 × 2868.
--icon: thêm icon_play_512.png (512 × 512, PNG 32-bit RGBA) từ assets/bieu_tuong_app/icon_1024.png.
"""
from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw, ImageFont

GOC = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
RA = os.path.join(GOC, "production", "release", "anh-store")
PHONG = os.path.join(GOC, "assets", "phong", "BeVietnamPro-Regular.ttf")

# Thứ tự ảnh: docs/08 §4 (Ngư Tinh + Hóa Rồng; Mặt Trống Đồng; Hồ Tinh hóa người; chọn kỹ năng Ngũ hành; tranh Đầm Xác Cáo) rồi
# Ngư Tinh sắt nung, Mộc Tinh bốn trống, trang Thư Tịch có nhãn nguồn.
BO = [
    ("01_hoa_rong", "hoa_rong", "hr_b"),
    ("02_mat_trong_dong", "meta", "me_mat_trong"),
    ("03_ho_tinh", "ho_tinh", "ht_a"),
    ("04_chon_ky_nang_song_ky", "the", "the_a"),
    ("05_tranh_dam_xac_cao", "meta", "me_tranh"),
    ("06_ngu_tinh_sat_nung", "ngu_tinh", "nt_c"),
    ("07_moc_tinh_trong_dong", "moc_tinh", "mt_b"),
    ("08_thu_tich_ngu_tinh", "meta", "me_trang_nt"),
]
CO = {"play": (1080, 2160), "ios": (1320, 2868)}
TOI_DA = 8 * 1000 * 1000


def luu(im: Image.Image, dich_khong_duoi: str) -> str:
    p = dich_khong_duoi + ".png"
    im.save(p, optimize=True)
    if os.path.getsize(p) > TOI_DA:
        os.remove(p)
        p = dich_khong_duoi + ".jpg"
        im.save(p, quality=92, subsampling=0, optimize=True)
    return p


def bang_tiep_xuc(files: list[str], dich: str, tieu_de: str) -> None:
    rong = 270
    ims = [Image.open(f).convert("RGB") for f in files]
    cao = max(round(i.height * rong / i.width) for i in ims)
    cot = 4
    hang = (len(ims) + cot - 1) // cot
    f = ImageFont.truetype(PHONG, 16)
    sh = Image.new("RGB", (cot * (rong + 12) + 12, 40 + hang * (cao + 34)), (40, 36, 32))
    d = ImageDraw.Draw(sh)
    d.text((12, 10), tieu_de, font=f, fill=(250, 244, 228))
    for i, (p, im) in enumerate(zip(files, ims)):
        x = 12 + (i % cot) * (rong + 12)
        y = 40 + (i // cot) * (cao + 34)
        sh.paste(im.resize((rong, round(im.height * rong / im.width)), Image.LANCZOS), (x, y))
        d.text((x, y + cao + 6), os.path.basename(p), font=f, fill=(250, 244, 228))
    sh.save(dich, optimize=True)


def main(argv: list[str]) -> int:
    tho = argv[1]
    loi = 0
    for khung, co in CO.items():
        for lang in ("vi", "en"):
            thu_muc = os.path.join(tho, khung, lang)
            if not os.path.isdir(thu_muc):
                print("bỏ qua (chưa chụp):", thu_muc)
                continue
            ra = os.path.join(RA, khung, lang)
            os.makedirs(ra, exist_ok=True)
            xong = []
            for ten, canh, khung_hinh in BO:
                src = os.path.join(thu_muc, canh, khung_hinh + ".png")
                im = Image.open(src)
                if im.size != co:
                    print(f"SAI CỠ {src}: {im.size} ≠ {co}")
                    loi += 1
                    continue
                im = im.convert("RGB")
                for cu in (".png", ".jpg"):
                    if os.path.exists(os.path.join(ra, ten + cu)):
                        os.remove(os.path.join(ra, ten + cu))
                p = luu(im, os.path.join(ra, ten))
                xong.append(p)
                print(os.path.relpath(p, GOC), im.size, im.mode, f"{os.path.getsize(p) / 1e6:.2f} MB")
            bang_tiep_xuc(xong, os.path.join(ra, "bang_tiep_xuc.png"), f"{khung} {lang} — {co[0]} × {co[1]}")
    if "--icon" in argv:
        ic = Image.open(os.path.join(GOC, "assets", "bieu_tuong_app", "icon_1024.png")).convert("RGB")
        ic = ic.resize((512, 512), Image.LANCZOS).convert("RGBA")
        p = os.path.join(RA, "icon_play_512.png")
        ic.save(p, optimize=True)
        print(os.path.relpath(p, GOC), ic.size, ic.mode)
    return 1 if loi else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
