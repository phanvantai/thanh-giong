#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Splash hệ thống Android 12+ (story-001 tiêu chí 6: mở app không còn màn đen 6–7 s; splash Android dùng cùng ảnh với boot splash).

Android 12+ không cho splash hệ thống là ảnh đầy màn: chỉ có màu nền + biểu tượng giữa màn (cắt tròn) + ảnh nhãn nhỏ ở đáy. Hai ảnh
dưới đây CẮT từ chính `assets/ui/man/khoi_dong.png` (kgd_man.py::khoi_dong — boot splash Godot) để hai lớp splash liền mạch:
  ui/man/khoi_dong_android_trien.png  1152 × 1152 (288 dp × 4): triện son "LẠC LONG QUÂN" + mặt trống mờ phía sau. Android chỉ hiện
                                      vòng tròn đường kính 2/3 khung (192 dp) → vòng tròn đó lấy trọn mặt trống quanh triện, phần ngoài
                                      vòng để trong suốt (nền là `splash_screen/background_color` = màu giấy).
  ui/man/khoi_dong_android_chu.png    800 × 320 (200 × 80 dp × 4, cỡ nhãn Android): "đang in…" mực, Be Vietnam Pro thường, chữ cao
                                      ~20 dp — đọc được, đủ dấu.
Dùng trong export_presets.cfg: splash_screen/icon, splash_screen/branding_image. Chạy SAU kgd_man.py khoi_dong:
    python3 tools/sinh_hinh/kgd_khoi_dong_android.py
"""
from __future__ import annotations

import os

from PIL import Image, ImageDraw, ImageFont

import chung
from bang_mau import M
from kg_khac import PHONG_THUONG

GOC = "ui/man/khoi_dong.png"
TAM_TRIEN = (540, 1056)     # = kgd_man.khoi_dong: cx = w/2, cy = h × 0,44
R_TRIEN = 440               # nửa đường chéo triện 620 px (438) — vòng tròn 192 dp phải chứa trọn bốn góc triện
CAT_DUOI = 310 + 30         # nửa cạnh triện + 30 px: phần thấp hơn để trong suốt, bỏ dòng "Trừ Yêu" ngay dưới triện (vòng tròn ăn tới đó)
CO_TRIEN = 1152             # 288 dp × 4
CO_CHU = (800, 320)         # 200 × 80 dp × 4
CO_PHONG_CHU = 80           # px ở ×4 → ~20 dp


def trien(goc: Image.Image) -> Image.Image:
    """Khung biểu tượng: vòng tròn bán kính R_TRIEN quanh triện, đặt giữa khung sao cho đường kính vòng = 2/3 khung (vùng Android hiện)."""
    cx, cy = TAM_TRIEN
    manh = goc.crop((cx - R_TRIEN, cy - R_TRIEN, cx + R_TRIEN, cy + R_TRIEN))
    na = Image.new("L", manh.size, 0)
    ve = ImageDraw.Draw(na)
    ve.ellipse((0, 0, manh.width - 1, manh.height - 1), fill=255)
    ve.rectangle((0, R_TRIEN + CAT_DUOI, manh.width, manh.height), fill=0)
    manh.putalpha(na)
    d = round(CO_TRIEN * 2 / 3)
    manh = manh.resize((d, d), Image.LANCZOS)
    out = Image.new("RGBA", (CO_TRIEN, CO_TRIEN), (0, 0, 0, 0))
    out.alpha_composite(manh, ((CO_TRIEN - d) // 2, (CO_TRIEN - d) // 2))
    return out


def chu_dang_in() -> Image.Image:
    """Nhãn đáy: 'đang in…' màu mực trên nền trong suốt (màu giấy là nền splash)."""
    out = Image.new("RGBA", CO_CHU, (0, 0, 0, 0))
    ImageDraw.Draw(out).text((CO_CHU[0] / 2, CO_CHU[1] / 2), "đang in…", font=ImageFont.truetype(PHONG_THUONG, CO_PHONG_CHU),
                             fill=M("den_than"), anchor="mm")
    return out


def main() -> int:
    goc = Image.open(os.path.join(chung.DIR_ASSETS, GOC)).convert("RGBA")
    for rel, im in (("ui/man/khoi_dong_android_trien.png", trien(goc)), ("ui/man/khoi_dong_android_chu.png", chu_dang_in())):
        print(chung.luu_pil(im, rel), im.size)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
