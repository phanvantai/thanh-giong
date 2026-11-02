#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Feature graphic Google Play 1024 × 500 (story 008, production/release/checklist-1.0.md §5) — vi + en.

Bố cục khắc gỗ theo boot splash (`assets/ui/man/khoi_dong.png`, kgd_man.py::khoi_dong): nền giấy dó bên trái, triện son tên game
(vân gỗ đồng tâm, chữ giấy, viền trong), dòng phụ mực, dải vòng tròn tiếp tuyến Đông Sơn (hoa_van.vong_tiep_tuyen); bên phải tranh
truyện t2 "Ba khúc" (assets/tranh/t2_ba_khuc.png — Long Quân ném khối sắt nung vào miệng Ngư Tinh), mép trái tranh cắt răng cưa
như mép bản khắc. Màu chỉ lấy từ kg_mau.py (giấy, mực, son, nghệ, chàm). Phông Be Vietnam Pro trong assets/phong.

Ra: production/release/anh-store/feature_graphic_vi.png, feature_graphic_en.png (RGB, không alpha, đúng 1024 × 500).
Chạy: python3 tools/sinh_hinh/kgd_feature_graphic.py
Google Play có thể phủ nút Phát video / cắt mép: chữ và mặt nhân vật nằm trong vùng an toàn (cách mép ≥ 40 px).
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

import hoa_van
import kg_mau as KM

W, H = 1024, 500
GOC = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TRANH = os.path.join(GOC, "assets", "tranh", "t2_ba_khuc.png")
PHONG_DAM = os.path.join(GOC, "assets", "phong", "BeVietnamPro-Bold.ttf")
PHONG_THUONG = os.path.join(GOC, "assets", "phong", "BeVietnamPro-Regular.ttf")
RA = os.path.join(GOC, "production", "release", "anh-store")

# Tranh bên phải: cao 500 (tranh 1024 × 768 thu 0,651 → 667 × 500); đặt từ X_TRANH, cắt bớt phần trái của tranh.
X_TRANH = 392
CAT_TRAI = 36          # px tranh đã thu, bỏ ở mép trái (biển trống)

CHU = {
    "vi": {"trien": ["LẠC", "LONG", "QUÂN"], "phu": "Trừ Yêu", "dong": "Hành động chơi một tay · truyền thuyết Việt"},
    # 30/10/2026 chủ dự án: một tên Việt mọi nơi — bản en giữ triện + "Trừ Yêu", chỉ dòng phụ dịch.
    "en": {"trien": ["LẠC", "LONG", "QUÂN"], "phu": "Trừ Yêu", "dong": "One-thumb action from Vietnamese legend"},
}


def rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def giay(w: int, h: int, seed: int = 3) -> Image.Image:
    """Giấy dó: nền GIAY + thớ xơ ngang mảnh + hạt điệp, tất định theo seed."""
    r = np.random.default_rng(seed)
    nen = np.zeros((h, w, 3), np.float32) + np.array(rgb(KM.GIAY), np.float32)
    hat = r.normal(0, 1, (h, w)).astype(np.float32)
    xo = np.array(Image.fromarray(((hat * 40) + 128).clip(0, 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(0))
                  .resize((w // 6, h), Image.BILINEAR).resize((w, h), Image.BILINEAR), np.float32) - 128
    nen += (hat * 3.0 + xo * 0.18)[..., None]
    # quầng ố nhẹ về các góc
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot((xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2))
    nen -= (np.clip(d - 0.55, 0, 1) * 26)[..., None]
    return Image.fromarray(nen.clip(0, 255).astype(np.uint8), "RGB")


def trien(chu: list[str], co: int = 300) -> Image.Image:
    """Triện son vuông: vân gỗ đồng tâm (son đậm / son), viền trong màu giấy, ba dòng chữ giấy; mép mòn như bản in."""
    r = np.random.default_rng(7)
    yy, xx = np.mgrid[0:co, 0:co].astype(np.float32)
    cx, cy = co * 0.38, co * 0.62
    goc = np.arctan2(yy - cy, xx - cx)
    rr = np.hypot(xx - cx, yy - cy) * (1 + 0.06 * np.sin(goc * 3 + 1.3)) + 4 * np.sin(yy / 23.0)
    van = (np.sin(rr / 3.1) > 0.72)
    son = np.array(rgb(KM.SON), np.float32)
    toi = son * 0.84
    a = np.where(van[..., None], toi, son)
    a += r.normal(0, 4, (co, co, 1))
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")
    ve = ImageDraw.Draw(im)
    g = rgb(KM.TRANG)
    le = co * 0.055
    ve.rectangle((le, le, co - le, co - le), outline=g + (255,), width=max(3, co // 70))
    f = ImageFont.truetype(PHONG_DAM, int(co * 0.235))
    cao = co * 0.255
    y0 = co / 2 - cao * (len(chu) - 1) / 2
    for i, dong in enumerate(chu):
        ve.text((co / 2, y0 + i * cao + co * 0.012), dong, font=f, fill=g + (255,), anchor="mm")
    # mép mòn: khoét vài vết nhỏ trên viền ngoài
    na = Image.new("L", (co, co), 255)
    vn = ImageDraw.Draw(na)
    for _ in range(28):
        canh = r.integers(4)
        t = float(r.uniform(0, co))
        d = float(r.uniform(0, 3.5))
        x, y = [(t, d), (co - d, t), (t, co - d), (d, t)][canh]
        rad = float(r.uniform(0.6, 1.8))
        vn.ellipse((x - rad, y - rad, x + rad, y + rad), fill=0)
    im.putalpha(na)
    return im


def mat_trong_mo(r_ngoai: int) -> Image.Image:
    """Vành mặt trống mờ sau triện (như boot splash): vòng răng cưa + vòng chấm, mực rất nhạt."""
    co = 2 * r_ngoai + 2
    na = np.zeros((co, co), bool)
    for ro, ri in ((r_ngoai, r_ngoai - 5), (r_ngoai - 34, r_ngoai - 38), (r_ngoai - 66, r_ngoai - 69)):
        m = hoa_van.vanh_tron(ro, ri, co)
        na |= m[:co, :co]
    yy, xx = np.mgrid[0:co, 0:co]
    c = co / 2
    goc = np.arctan2(yy - c, xx - c)
    rr = np.hypot(xx - c, yy - c)
    # răng cưa giữa hai vòng ngoài
    rang = (rr < r_ngoai - 6) & (rr > r_ngoai - 33) & (((goc * 48 / math.pi) % 2) < (2 * (r_ngoai - 6 - rr) / 27))
    na |= rang
    # chấm giữa vòng 2 và 3
    for k in range(36):
        g = k * 2 * math.pi / 36
        x, y = c + (r_ngoai - 52) * math.cos(g), c + (r_ngoai - 52) * math.sin(g)
        na |= (xx - x) ** 2 + (yy - y) ** 2 < 16
    im = Image.new("RGBA", (co, co), (0, 0, 0, 0))
    mau = rgb(KM.GIAY_TOI)
    arr = np.zeros((co, co, 4), np.uint8)
    arr[na] = mau + (210,)
    return Image.fromarray(arr, "RGBA")


def dai_vong(n: int) -> Image.Image:
    """Dải n vòng tròn tiếp tuyến Đông Sơn màu mực (trọn vòng, không cắt)."""
    m = hoa_van.vong_tiep_tuyen(7, n)
    cot = np.where(m.any(axis=0))[0]
    m = m[:, cot[0]:cot[-1] + 1]
    arr = np.zeros(m.shape + (4,), np.uint8)
    arr[m] = rgb(KM.MUC) + (255,)
    return Image.fromarray(arr, "RGBA")


def tranh_phai() -> Image.Image:
    t = Image.open(TRANH).convert("RGBA")
    nen = Image.new("RGBA", t.size, rgb(KM.GIAY) + (255,))
    nen.alpha_composite(t)
    k = H / t.height
    t = nen.resize((round(t.width * k), H), Image.LANCZOS)
    t = t.crop((CAT_TRAI, 0, CAT_TRAI + (W - X_TRANH), H))
    # mép trái răng cưa (bản khắc) + nét mực 3 px
    na = Image.new("L", t.size, 255)
    vn = ImageDraw.Draw(na)
    rang = 18
    diem = [(0, 0)]
    for i, y in enumerate(range(0, H + rang, rang)):
        diem.append((14 if i % 2 == 0 else 0, y))
    diem += [(0, H)]
    vn.polygon(diem, fill=0)
    t.putalpha(na)
    vien = Image.new("RGBA", t.size, (0, 0, 0, 0))
    vv = ImageDraw.Draw(vien)
    vv.line(diem[1:-1], fill=rgb(KM.MUC) + (255,), width=4, joint="curve")
    t.alpha_composite(vien)
    return t


def vua(phong: str, chu: str, co: int, rong: int) -> ImageFont.FreeTypeFont:
    """Phông cỡ `co`, thu dần tới khi chữ rộng ≤ `rong` px (giữ chữ trong vùng an toàn của Play)."""
    while co > 8:
        f = ImageFont.truetype(phong, co)
        if f.getbbox(chu)[2] <= rong:
            return f
        co -= 1
    return ImageFont.truetype(phong, co)


RONG_CHU = X_TRANH - 2 * 44   # chữ cách mép trái ≥ 44 px và cách mép tranh ≥ 44 px


def ve(lang: str) -> Image.Image:
    c = CHU[lang]
    im = giay(W, H).convert("RGBA")
    # vành trống mờ + triện
    cx_trai = X_TRANH // 2 + 6
    mt = mat_trong_mo(158)
    im.alpha_composite(mt, (cx_trai - mt.width // 2, 168 - mt.height // 2))
    tr = trien(c["trien"], 232)
    # bóng mực in lệch
    bong = Image.new("RGBA", tr.size, rgb(KM.MUC) + (0,))
    bong.putalpha(tr.getchannel("A").point(lambda v: v * 0.18))
    im.alpha_composite(bong, (cx_trai - tr.width // 2 + 5, 52 + 5))
    im.alpha_composite(tr, (cx_trai - tr.width // 2, 52))
    ve_ = ImageDraw.Draw(im)
    ve_.text((cx_trai, 338), c["phu"], font=vua(PHONG_DAM, c["phu"], 58, RONG_CHU), fill=rgb(KM.MUC), anchor="mm")
    # dải chấm như splash
    for i in range(11):
        x = cx_trai + (i - 5) * 22
        ve_.ellipse((x - 6, 380 - 6, x + 6, 380 + 6), outline=rgb(KM.MUC), width=2)
        ve_.ellipse((x - 2, 378, x + 2, 382), fill=rgb(KM.MUC))
    ve_.text((cx_trai, 418), c["dong"], font=vua(PHONG_THUONG, c["dong"], 16, RONG_CHU), fill=rgb(KM.MUC), anchor="mm")
    dv = dai_vong(14)
    im.alpha_composite(dv, (cx_trai - dv.width // 2, 452))
    # tranh
    im.alpha_composite(tranh_phai(), (X_TRANH, 0))
    # khung mực ngoài
    ve_ = ImageDraw.Draw(im)
    ve_.rectangle((0, 0, W - 1, H - 1), outline=rgb(KM.MUC), width=6)
    return im.convert("RGB")


def main() -> int:
    os.makedirs(RA, exist_ok=True)
    for lang in ("vi", "en"):
        p = os.path.join(RA, f"feature_graphic_{lang}.png")
        out = ve(lang)
        assert out.size == (W, H) and out.mode == "RGB"
        out.save(p, optimize=True)
        print("ghi", os.path.relpath(p, GOC), out.size, out.mode)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
