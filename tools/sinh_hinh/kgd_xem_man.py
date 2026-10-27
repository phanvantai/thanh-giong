#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Ảnh XEM THỬ các màn meta M2 (luồng D, phần UI) — dựng bằng chính tờ trong assets/ui/man/* + ui/* + sprite thật,
chữ Be Vietnam Pro đặt theo bố cục 05 §4 (gợi ý cho F: cỡ chữ, vị trí, màu). KHÔNG vào game; chỉ để soát ảnh 100% và 33%.

    python3 tools/sinh_hinh/kgd_xem_man.py [ten ...]     → tools/out/man_xem_<ten>.png + _33.png, man_xem_tong.png (ghép 33%)
Khung máy 1080 × 2400 (270 × 600 logic, 20:9 như Pixel 3 dài), đệm an toàn trên 24 logic như mockup.
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)

import chung  # noqa: E402
from kgd_xem import PHONG, PHONG_T, anh, chu_vien, ghep  # noqa: E402

A = chung.DIR_ASSETS
W, H = 1080, 2400
DEM = 24 * 4
MUC = (28, 24, 20, 255)
GIAY = (238, 227, 200)
NGHE = (231, 163, 33)
SON = (190, 58, 38)


def KH():
    with open(os.path.join(A, "khung_hinh.json"), encoding="utf-8") as f:
        return json.load(f)


def o(rel, i=0, ten=None):
    e = KH()[rel]
    w, h = e.get("khung_px", e["khung"])
    if ten is not None:
        i = e["thu_tu"].index(ten)
    cot = e.get("cot", 1)
    x, y = (i % cot) * w, (i // cot) * h
    return anh(rel).crop((x, y, x + w, y + h))


def vung(rel, v):
    x, y, w, h = v
    return anh(rel).crop((x, y, x + w, y + h))


def nine(im: Image.Image, w: int, h: int, L: int, T: int | None = None, R: int | None = None, B: int | None = None) -> Image.Image:
    T = L if T is None else T
    R = L if R is None else R
    B = T if B is None else B
    kw, kh = im.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for (sx0, sx1, dx0, dx1) in ((0, L, 0, L), (L, kw - R, L, w - R), (kw - R, kw, w - R, w)):
        for (sy0, sy1, dy0, dy1) in ((0, T, 0, T), (T, kh - B, T, h - B), (kh - B, kh, h - B, h)):
            if dx1 > dx0 and dy1 > dy0 and sx1 > sx0 and sy1 > sy0:
                out.alpha_composite(im.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS), (dx0, dy0))
    return out


def thanh_tren(img, vo_so="2.340", ngoc="45", tieu_de=None):
    """Dải trên các màn meta: cùng xà mực răng cưa của HUD M1 (ui/hud_dai.png), vỏ sò + ngọc trai + nút."""
    band = anh("ui/hud_dai.png")
    y0 = DEM + 40 * 4 + 16 - band.height
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, W, y0 + 4), fill=MUC)
    ghep(img, band.crop(((band.width - W) // 2, 0, (band.width - W) // 2 + W, band.height)), 0, y0)
    yb = DEM
    if tieu_de:
        ghep(img, o("ui/nut_nho.png", 2).resize((116, 116), Image.LANCZOS), 28, yb - 2)
        chu_vien(img, tieu_de, 540, yb + 56, 52, mau=GIAY, day=0.0)
        ghep(img, o("ui/tien.png", 0).resize((60, 60), Image.LANCZOS), 790, yb + 26)
        chu_vien(img, vo_so, 860, yb + 56, 36, neo="lm", day=0.0)
        return
    ghep(img, o("ui/tien.png", 0).resize((64, 64), Image.LANCZOS), 40, yb + 24)
    chu_vien(img, vo_so, 116, yb + 56, 38, neo="lm", day=0.0)
    ghep(img, o("ui/tien.png", 1).resize((64, 64), Image.LANCZOS), 360, yb + 24)
    chu_vien(img, ngoc, 436, yb + 56, 38, neo="lm", day=0.0)
    ghep(img, o("ui/nut_nho.png", 0).resize((116, 116), Image.LANCZOS), 936, yb - 2)


def nut(img, x, y, w, h, chu, phu=None, nhan=False, co=40):
    b = o("ui/nut.png", 1 if nhan else 0)
    ghep(img, nine(b, w, h, 28), x, y)
    if phu:
        chu_vien(img, chu, x + w / 2, y + h / 2 - 14, co, mau=MUC[:3], day=0.0)
        chu_vien(img, phu, x + w / 2, y + h / 2 + 26, 24, mau=(109, 95, 69), day=0.0, phong=PHONG_T)
    else:
        chu_vien(img, chu, x + w / 2, y + h / 2, co, mau=MUC[:3], day=0.0)


def long_quan(img, x, y, i=0, ti=1.0):
    e = KH()["nhan_vat/long_quan.png"]
    f = o("nhan_vat/long_quan.png", i)
    v = anh("fx/vong_nguoi_choi.png") if os.path.exists(os.path.join(A, "fx/vong_nguoi_choi.png")) else None
    if v is not None:
        ev = KH().get("fx/vong_nguoi_choi.png", {})
        vw = ev.get("khung_px", [v.width, v.height])
        vv = v.crop((0, 0, vw[0], vw[1]))
        ghep(img, vv, int(x - vw[0] / 2), int(y - vw[1] / 2))
    cx, cy = e["chan"]
    if ti != 1.0:
        f = f.resize((int(f.width * ti), int(f.height * ti)), Image.LANCZOS)
    ghep(img, f, int(x - cx * ti), int(y - cy * ti))


# ---------------------------------------------------------------- Làng

def lang() -> Image.Image:
    img = Image.new("RGBA", (W, H), MUC)
    e = KH()["ui/man/lang_nen.png"]
    bg = anh("ui/man/lang_nen.png")
    gx = e["goc_man_px"][0]
    oy = bg.height - H
    ghep(img, bg, -gx, -oy)
    nh = KH()["ui/man/lang_nha.png"]["nha"]
    # Lò Đúc chưa mở (khoa), Mặt Trống đang chạm (sang) — minh hoạ trạng thái
    for ten, tt in (("lo_duc", "khoa"), ("mat_trong", "sang")):
        m = nh[ten]
        ghep(img, vung("ui/man/lang_nha.png", m[f"vung_{tt}_px"]), m["vi_tri_px"][0] - gx, m["vi_tri_px"][1] - oy)
    lq = e["lq_chan_px"]
    long_quan(img, lq[0] - gx, lq[1] - oy, 0)
    bien = anh("ui/man/lang_bien.png")
    for ten, chu, cham in (("chon_chuong", "Lên đường", False), ("mat_trong", "Mặt Trống", True), ("lo_duc", "Lò Đúc", False),
                           ("thu_tich", "Thư Tịch", True)):
        m = nh[ten]
        bx, by = m["bien_px"]
        d = ImageDraw.Draw(img)
        from PIL import ImageFont
        f = ImageFont.truetype(PHONG, 34)
        tw = d.textlength(chu, font=f)
        phu = "Chương 1 · Thường" if ten == "chon_chuong" else None
        if phu:   # review chéo M2: dòng phụ cũ nằm DƯỚI biển, đè buồm thuyền → đọc không ra ở 33%; nay trong biển (biển cao hơn)
            tw = max(tw, ImageDraw.Draw(img).textlength(phu, font=ImageFont.truetype(PHONG_T, 24)))
        bw = int(tw + 110)
        bh = 146 if phu else 104
        b = nine(bien, bw, bh, 64, 36, 64, 24)
        X, Y = int(bx - gx - bw / 2), int(by - oy - 20)
        ghep(img, b, X, Y)
        chu_vien(img, chu, X + bw / 2, Y + 62, 34, mau=MUC[:3], day=0.0)
        if phu:
            chu_vien(img, phu, X + bw / 2, Y + 106, 24, mau=(74, 63, 49), day=0.0, phong=PHONG_T)
        if cham:
            ghep(img, o("ui/nut_nho.png", 4).resize((64, 64), Image.LANCZOS), X + bw - 44, Y + 2)
    # thẻ Tiếp tục (lượt dở) — 05 §4.2
    tx, ty, tw_, th_ = 160, 300, 760, 150
    k9 = o("ui/khung_9.png", 1)
    ghep(img, nine(k9, tw_, th_, 32), tx, ty)
    chu_vien(img, "Tiếp tục", tx + 40, ty + 56, 44, mau=MUC[:3], day=0.0, neo="lm")
    chu_vien(img, "Chương 1 · Phòng 7 · 64/120 máu", tx + 40, ty + 106, 28, mau=(74, 63, 49), day=0.0, neo="lm", phong=PHONG_T)
    chu_vien(img, "Bỏ lượt", tx + tw_ - 40, ty + 106, 24, mau=SON, day=0.0, neo="rm", phong=PHONG_T)
    # dải ô dưới (F): giấy + 5 ô
    yb = H - 96 * 4
    d = ImageDraw.Draw(img)
    lo = o("ui/man/lang_o.png", 0) if "ui/man/lang_o.png" in KH() else None
    pa = anh("ui/man/lang_dai.png") if os.path.exists(os.path.join(A, "ui/man/lang_dai.png")) else None
    if pa is not None:
        ghep(img, pa.crop(((pa.width - W) // 2, 0, (pa.width - W) // 2 + W, pa.height)), 0, yb - 40)
    ten_o = ["Thành tựu", "Trang phục", "Thử thách", "Rương ngày", "Cửa hàng"]
    for i, t in enumerate(ten_o):
        cx = 108 + i * 216
        if lo is not None:
            ghep(img, o("ui/man/lang_o.png", i).resize((176, 176), Image.LANCZOS), cx - 88, yb + 40)
        chu_vien(img, t, cx, yb + 250, 28, mau=MUC[:3], day=0.0)
    ghep(img, o("ui/nut_nho.png", 4).resize((56, 56), Image.LANCZOS), 108 + 4 * 216 + 40, yb + 40)
    thanh_tren(img)
    return img


# ---------------------------------------------------------------- Mặt Trống

def mat_trong() -> Image.Image:
    img = Image.new("RGBA", (W, H), MUC)
    nen = anh("ui/man/man_nen.png") if os.path.exists(os.path.join(A, "ui/man/man_nen.png")) else None
    if nen is not None:
        ghep(img, nen.resize((W, H), Image.LANCZOS), 0, 0)
    e = KH()["ui/man/mat_trong.png"]
    dr = anh("ui/man/mat_trong.png")
    X0, Y0 = (W - dr.width) // 2, 420
    ghep(img, dr, X0, Y0)
    cap = {"mt_mau": 3, "mt_cong": 2, "mt_toc_danh": 3, "mt_toc_chay": 1, "mt_giap": 3, "mt_hoi_phong": 3, "mt_nhat_so": 2, "mt_chi_mang": 1,
           "mt_doi_the": 1, "mt_long_khi_dau": 2}
    for id_, oo in e["o"].items():
        x, y = oo["tam_px"]
        X, Y = X0 + x - 64, Y0 + y - 64
        vg = oo["vong"]
        ti = float(oo.get("r_px", 46)) / 46.0          # vòng 4: hốc nhỏ hơn → khung ô phóng theo
        if vg >= 3:
            f = o("ui/man/mat_trong_o.png", ten="khoa")
            if ti != 1.0:
                n_ = int(round(128 * ti))
                f = f.resize((n_, n_), Image.LANCZOS)
            ghep(img, f, int(X0 + x - f.width / 2), int(Y0 + y - f.height / 2))
            continue
        if id_ in cap:
            ghep(img, o("ui/man/mat_trong_o.png", ten="khac_" + id_), X, Y)
            ghep(img, o("ui/man/mat_trong_o.png", ten=f"cap_{cap[id_]}"), X, Y)
        else:
            ghep(img, o("ui/man/mat_trong_o.png", ten="phac_" + id_), X, Y)
            if id_ in ("mt_cho_re", "mt_sat_trum"):
                ghep(img, o("ui/man/mat_trong_o.png", ten="du_tien"), X, Y)
    ph = anh("ui/man/mat_trong_phu.png")
    for vg in (3, 4):
        f = o("ui/man/mat_trong_phu.png", ten=f"vong_{vg}_khoa").resize((1024, 1024), Image.LANCZOS)
        ghep(img, f, X0, Y0)
    sel = e["o"]["mt_sat_trum"]["tam_px"]
    ghep(img, o("ui/man/mat_trong_o.png", ten="dang_chon"), X0 + sel[0] - 64, Y0 + sel[1] - 64)
    chu_vien(img, "Vòng 3 mở khi tổng cấp vòng 2 ≥ 10", 540, Y0 + 512 + 236, 26, mau=GIAY, day=0.0, phong=PHONG_T)
    # bảng ô dưới
    py = Y0 + 1024 + 70
    k9 = o("ui/khung_9.png", 0)
    ghep(img, nine(k9, 960, 520, 32), 60, py)
    ghep(img, o("ui/man/mat_trong_o.png", ten="khac_mt_sat_trum").resize((200, 200), Image.LANCZOS), 90, py + 40)
    chu_vien(img, "Trảm Tinh", 300, py + 90, 52, mau=MUC[:3], day=0.0, neo="lm")
    chu_vien(img, "Vòng 2 · Chim Lạc bay · cấp 0/2", 300, py + 150, 28, mau=(109, 95, 69), day=0.0, neo="lm", phong=PHONG_T)
    chu_vien(img, "+8% sát thương lên trùm phụ và trùm", 110, py + 270, 32, mau=(58, 49, 39), day=0.0, neo="lm", phong=PHONG_T)
    chu_vien(img, "(cấp 2: +16%)", 110, py + 320, 28, mau=(109, 95, 69), day=0.0, neo="lm", phong=PHONG_T)
    nut(img, 560, py + 370, 420, 120, "Khắc · 800", "tiếng đục đồng", co=40)
    ghep(img, o("ui/tien.png", 0).resize((48, 48), Image.LANCZOS), 600, py + 395)
    thanh_tren(img, tieu_de="Mặt Trống")
    return img


def _nen_meta(img):
    nen = anh("ui/man/man_nen.png")
    ghep(img, nen.resize((nen.width * 2, nen.height * 2), Image.LANCZOS), -(nen.width * 2 - W) // 2, -(nen.height * 2 - H) // 2)


def lo_duc() -> Image.Image:
    img = Image.new("RGBA", (W, H), MUC)
    _nen_meta(img)
    e = KH()["ui/man/lo_duc_nen.png"]
    bg = anh("ui/man/lo_duc_nen.png")
    gx = e["goc_man_px"][0]
    Y0 = DEM + 44 * 4 - 40
    ghep(img, bg, -gx, Y0)
    lua = anh("vat_the/lua.png")
    el = KH()["vat_the/lua.png"]
    fw = el.get("khung_px", el.get("khung"))
    f0 = lua.crop((0, 0, fw[0], fw[1])).resize((int(fw[0] * 1.8), int(fw[1] * 1.8)), Image.LANCZOS)
    lx, ly = e["lua_px"][0]
    ch = el.get("chan_px", [fw[0] / 2, fw[1]])
    ghep(img, f0, int(lx - gx - ch[0] * 1.8), int(Y0 + ly - ch[1] * 1.8))
    # 4 thẻ vũ khí
    ty = Y0 + bg.height + 30
    ten = [("lao_dong", "Lao Đồng", "Cấp 3", "dang_chon"), ("no_dong", "Nỏ Đồng", "Cấp 1", "thuong"), ("riu_xeo", "Rìu Xéo", "?", "khoa"),
           ("long_chau", "Long Châu", "?", "khoa")]
    et = KH()["ui/man/lo_duc.png"]
    for i, (id_, t, cap, tt) in enumerate(ten):
        x = 28 + i * 262
        ghep(img, o("ui/man/lo_duc.png", ten=tt), x, ty)
        oh = et["o_hinh_px"]
        ghep(img, o("ui/man/vu_khi_lon.png", ten=f"{id_}_{'khoa' if tt == 'khoa' else 'mo'}").resize((oh[2], oh[3]), Image.LANCZOS), x + oh[0], ty + oh[1])
        vc = et["vung_chu_px"]
        chu_vien(img, t, x + 128, ty + vc[1] + 26, 28, mau=GIAY, day=0.0)
        chu_vien(img, cap, x + 128, ty + vc[1] + 56, 22, mau=NGHE, day=0.0, phong=PHONG_T)
    # bảng chỉ số
    py = ty + 360
    ghep(img, nine(o("ui/khung_9.png", 0), 1000, H - py - 40, 32), 40, py)
    ghep(img, o("ui/man/vu_khi_lon.png", ten="lao_dong_mo").resize((300, 300), Image.LANCZOS), 60, py + 30)
    chu_vien(img, "Lao Đồng · cấp 3", 380, py + 80, 44, mau=MUC[:3], day=0.0, neo="lm")
    for j, ln in enumerate(["Sát thương ×1,30 (+16%)", "Tốc đánh ×0,85", "Xuyên 2 quái (đặc tính cấp 3)", "Cấp 5: chí mạng +50% sát thương"]):
        chu_vien(img, ln, 380, py + 150 + j * 46, 30, mau=(58, 49, 39), day=0.0, neo="lm", phong=PHONG_T)
    nut(img, 560, py + 360, 420, 120, "Nâng · 2.200", "lên cấp 4")
    thanh_tren(img, tieu_de="Lò Đúc")
    return img


def cho() -> Image.Image:
    img = Image.new("RGBA", (W, H), MUC)
    p = os.path.join(A, "nen_phong/chung_cho/nen.png")
    if os.path.exists(p):
        bg = Image.open(p).convert("RGBA")
        ghep(img, bg, -(bg.width - W) // 2, DEM + 44 * 4 - 64 * 4)
    toi = Image.new("RGBA", (W, H), (14, 12, 10, 150))
    ghep(img, toi, 0, 0)
    ek = KH()["ui/man/ket_qua.png"]
    tg = vung("ui/man/ket_qua.png", ek["vung"]["to_giay"])
    py = 760
    ghep(img, nine(tg, 1000, 1180, 64), 40, py)
    ghep(img, anh("ui/man/cho_ong_lao.png").resize((340, 340), Image.LANCZOS), 40, py - 280)
    ec = KH()["ui/man/cho.png"]
    bt = vung("ui/man/cho.png", ec["vung"]["bong_thoai"])
    ghep(img, nine(bt, 640, 190, 64, 30, 64, 46), 380, py - 250)
    chu_vien(img, "“Có công mài sắt,", 420, py - 190, 30, mau=MUC[:3], day=0.0, neo="lm", phong=PHONG_T)
    chu_vien(img, "có ngày nên kim.”", 420, py - 145, 30, mau=MUC[:3], day=0.0, neo="lm", phong=PHONG_T)
    chu_vien(img, "Chợ phiên", 540, py + 90, 52, mau=MUC[:3], day=0.0)
    # review chéo M2: bản 2 cột để icon cột phải (cx − 120) đè tên + thẻ giá cột trái (cx + 150) → MỖI MÓN MỘT HÀNG:
    # mẹt + hình bên trái (x 80–280), tên + phụ đề giữa (x 310), thẻ giá sát phải (x 760–960) — chữ không bao giờ chồng icon.
    mon = [("ky_nang_quy", "Kỹ năng Quý", "chọn 1 trong 3", "60", "met"), ("hoi_mau", "Hồi 30% máu", "một lần", "40", "met"),
           ("doi_the", "+1 lượt đổi thẻ", "hết vỏ sò", "30", "met_het_tien"), ("than_khi", "Thần khí", "đã mua", "120", "met_da_mua")]
    g = vung("ui/man/cho.png", ec["vung"]["the_gia"])
    for i, (id_, t, phu, gia, tt) in enumerate(mon):
        cy = py + 270 + i * 205
        ghep(img, o("ui/man/cho.png", ten=tt).resize((200, 200), Image.LANCZOS), 80, cy - 100)
        ghep(img, o("ui/man/cho.png", ten=id_).resize((160, 160), Image.LANCZOS), 100, cy - 88)
        chu_vien(img, t, 310, cy - 18, 34, mau=MUC[:3], day=0.0, neo="lm")
        chu_vien(img, phu, 310, cy + 30, 24, mau=(109, 95, 69), day=0.0, neo="lm", phong=PHONG_T)
        ghep(img, nine(g, 200, 64, 24), 760, cy - 32)
        ghep(img, o("ui/tien.png", 0).resize((44, 44), Image.LANCZOS), 790, cy - 22)
        chu_vien(img, gia, 850, cy, 30, mau=MUC[:3], day=0.0, neo="lm")
    nut(img, 560, py + 1020, 420, 120, "Đi tiếp")
    thanh_tren(img, vo_so="86", tieu_de="Phòng 11/20")
    return img


def ket_qua(thang=False) -> Image.Image:
    img = Image.new("RGBA", (W, H), MUC)
    p = os.path.join(A, "nen_phong/c1_phu/nen.png")
    bg = Image.open(p).convert("RGBA")
    ghep(img, bg, -(bg.width - W) // 2, DEM + 44 * 4 - 64 * 4)
    ghep(img, Image.new("RGBA", (W, H), (14, 12, 10, 170)), 0, 0)
    ek = KH()["ui/man/ket_qua.png"]
    b = vung("ui/man/ket_qua.png", ek["vung"]["bang_thang" if thang else "bang_thua"])
    ghep(img, b, 40, 300)
    chu_vien(img, "THẮNG" if thang else "THUA", 540, 440, 96, mau=GIAY, day=0.0)
    if thang:
        ghep(img, o("ui/dau_trien.png", 0).resize((190, 190), Image.LANCZOS).rotate(-8, resample=Image.BICUBIC), 820, 230)
    tg = vung("ui/man/ket_qua.png", ek["vung"]["to_giay"])
    # review chéo M2: tờ cũ cố định 1.200 px để trống ~40% dưới mẹo → co theo nội dung (thua: + thẻ trang mới; thắng: trang + kỹ năng
    # + thành tựu), nút đặt ngay dưới tờ
    so_the = 3 if thang else 1
    cao = 100 + 4 * 64 + 70 + 90 + (100 if not thang else 0) + so_the * 120 + 40
    ghep(img, nine(tg, 960, cao, 64), 60, 620)
    rows = [("Chương 1 · Biển Đông", ""), ("Phòng xa nhất", "20/20" if thang else "13/20"), ("Thời gian", "17:42" if thang else "11:05"),
            ("Quái hạ", "214" if thang else "141")]
    y = 720
    for t, v in rows:
        chu_vien(img, t, 130, y, 32, mau=(58, 49, 39), day=0.0, neo="lm", phong=PHONG_T)
        chu_vien(img, v, 950, y, 34, mau=MUC[:3], day=0.0, neo="rm")
        y += 64
    vc = vung("ui/man/ket_qua.png", ek["vung"]["vach_chia"])
    ghep(img, vc, 100, y)
    y += 70
    ghep(img, o("ui/tien.png", 0).resize((64, 64), Image.LANCZOS), 130, y - 32)
    chu_vien(img, "Vỏ sò mang về", 210, y, 34, mau=MUC[:3], day=0.0, neo="lm")
    chu_vien(img, "1.240" if thang else "386", 950, y, 44, mau=MUC[:3], day=0.0, neo="rm")
    y += 90
    if not thang:
        chu_vien(img, "Bị hạ bởi: Cá Kiếm (húc)", 130, y, 32, mau=SON, day=0.0, neo="lm")
        chu_vien(img, "Vạch đỏ là đòn sắp tới — chạy khỏi vạch.", 130, y + 50, 28, mau=(109, 95, 69), day=0.0, neo="lm", phong=PHONG_T)
        y += 100
    the = ["Trang mới: Ngư Tinh", "Kỹ năng mới: Rừng Ngập Mặn", "Thành tựu: Ba khúc"] if thang else ["Trang mới: Cá Kiếm"]
    for i, t in enumerate(the):
        ghep(img, nine(o("ui/khung_9.png", 2 if i else 1), 820, 100, 32), 130, y - 40 + i * 120)
        chu_vien(img, t, 170, y + 10 + i * 120, 30, mau=MUC[:3], day=0.0, neo="lm")
    yn = 620 + cao + 50
    nut(img, 100, yn, 420, 120, "+50% vỏ sò", "xem quảng cáo", co=34)
    nut(img, 560, yn, 420, 120, "Về Làng")
    return img


def ket_qua_thang():
    return ket_qua(True)


def hoi_sinh() -> Image.Image:
    img = ket_qua(False)
    img = Image.new("RGBA", (W, H), MUC)
    p = os.path.join(A, "nen_phong/c1_08/nen.png")
    bg = Image.open(p).convert("RGBA")
    ghep(img, bg, -(bg.width - W) // 2, DEM + 44 * 4 - 64 * 4)
    ghep(img, Image.new("RGBA", (W, H), (14, 12, 10, 160)), 0, 0)
    hs = o("ui/man/hoi_sinh.png", 0)
    ghep(img, hs, (W - 1024) // 2 + 104, 420 + 168)
    chu_vien(img, "Hồi sinh?", 540, 400, 80, mau=GIAY, day=0.0)
    nut(img, 140, 1500, 800, 130, "Xem quảng cáo · hồi 50%")
    nut(img, 140, 1660, 800, 130, "30 Ngọc")
    # review chéo M2: "Thôi" chữ sáng trên gờ đá → nút viền giấy (cùng ui/nut.png), nhỏ hơn hai nút chính
    nut(img, 340, 1830, 400, 100, "Thôi", co=34)
    hud_man = None
    thanh_tren(img, vo_so="86", tieu_de="Phòng 8/20")
    return img


def chon_chuong() -> Image.Image:
    img = Image.new("RGBA", (W, H), MUC)
    _nen_meta(img)
    ec = KH()["ui/man/chon_chuong.png"]
    c1 = o("ui/man/chon_chuong.png", ten="chuong_1")
    c2 = o("ui/man/chon_chuong.png", ten="chuong_2_khoa").resize((int(640 * 0.82), int(960 * 0.82)), Image.LANCZOS)
    ghep(img, c2, 540 + 300, 420)
    ghep(img, c1, 220, 360)
    vc = ec["vung_chu_px"]
    chu_vien(img, "I", 220 + 99, 360 + 97, 64, mau=GIAY, day=0.0)
    chu_vien(img, "Biển Ngư Tinh", 220 + 320, 360 + vc[1] + 66, 50, mau=GIAY, day=0.0)
    chu_vien(img, "Xa nhất: phòng 13", 220 + 320, 360 + vc[1] + 126, 30, mau=NGHE, day=0.0, phong=PHONG_T)
    ep = KH()["ui/man/chon_chuong_phu.png"]["vung"]
    ghep(img, vung("ui/man/chon_chuong_phu.png", ep["tick_thuong"]), 220 + 640 - 150, 360 + 30)
    chu_vien(img, "Thắng chương trước để mở", 540 + 300 + 262, 420 + 820, 22, mau=GIAY, day=0.0, phong=PHONG_T)
    ghep(img, vung("ui/man/chon_chuong_phu.png", ep["cong_tac_thuong"]), 360, 1380)
    chu_vien(img, "Thường", 330, 1440, 32, mau=GIAY, day=0.0, neo="rm")
    chu_vien(img, "Ác Mộng", 750, 1440, 32, mau=(150, 140, 120), day=0.0, neo="lm")
    for i in range(4):
        x = 120 + i * 220
        ghep(img, nine(o("ui/khung_9.png", 1 if i == 0 else 0), 180, 180, 32), x, 1560)
        if "ui/bieu_tuong_vu_khi.png" in KH() and i < 2:
            ghep(img, o("ui/bieu_tuong_vu_khi.png", i).resize((140, 140), Image.LANCZOS), x + 20, 1580)
    chu_vien(img, "Lao Đồng · cấp 3 — xuyên 2 quái", 540, 1800, 30, mau=GIAY, day=0.0, phong=PHONG_T)
    nut(img, 300, 1900, 480, 140, "VÀO", co=56)
    thanh_tren(img, tieu_de="Chọn chương")
    return img


def thu_tich() -> Image.Image:
    img = Image.new("RGBA", (W, H), MUC)
    _nen_meta(img)
    et = KH()["ui/man/thu_tich.png"]["vung"]
    tr_ = vung("ui/man/thu_tich.png", et["trang"])
    ghep(img, nine(tr_, 1000, 1960, 96, 48, 48, 48), 40, 340)
    # 5 nhóm của assets/data/thu_tich.json (04 §5.1); nhãn trong lòng dải, chữ giấy trên dải tối (review chéo M2)
    nhom = [("quai", ["Quái"]), ("trum_phu", ["Trùm", "phụ"]), ("trum", ["Trùm"]), ("vu_khi", ["Vũ", "khí"]), ("van_hoa", ["Văn", "hóa"])]
    for i, (k_, dong) in enumerate(nhom):
        ghep(img, vung("ui/man/thu_tich.png", et[f"dai_{k_}"]), 170 + i * 170, 330)
        mau = MUC[:3] if k_ == "vu_khi" else GIAY
        for j, t in enumerate(dong):
            chu_vien(img, t, 218 + i * 170, 330 + 120 + (j - (len(dong) - 1) / 2) * 34, 28, mau=mau, day=0.0)
    ten_o = ["mo", "mo", "moi", "chua_mo", "mo", "chua_mo", "chua_mo", "mo", "chua_mo", "chua_mo", "mo", "moi"]
    for j, k_ in enumerate(ten_o):
        x = 150 + (j % 4) * 210
        y = 580 + (j // 4) * 230
        ghep(img, vung("ui/man/thu_tich.png", et[f"o_{k_}"]), x, y)
        if k_ == "chua_mo":
            chu_vien(img, "?", x + 96, y + 96, 80, mau=GIAY_TOI_RGB, day=0.0)
    # một trang mở (nửa dưới)
    kt = vung("ui/man/thu_tich.png", et["khung_tranh"])
    p = os.path.join(A, "tranh/t2_ba_khuc.png")
    y0 = 1300
    if os.path.exists(p):
        t2 = Image.open(p).convert("RGBA")
        t2 = t2.resize((660, int(660 * t2.height / t2.width)), Image.LANCZOS)
        ghep(img, t2.crop((0, 0, 660, min(t2.height, 470))), 210, y0 + 45)
    ghep(img, kt.resize((740, 566), Image.LANCZOS), 170, y0 + 10)
    ghep(img, vung("ui/man/thu_tich.png", et["nhan_tuong_truyen"]).resize((300, 84), Image.LANCZOS), 170, y0 + 600)
    chu_vien(img, "Tương truyền", 320, y0 + 642, 30, mau=GIAY, day=0.0)
    nut(img, 560, y0 + 590, 360, 110, "Luyện trùm", "không nhận thưởng", co=34)
    thanh_tren(img, tieu_de="Thư Tịch")
    return img


GIAY_TOI_RGB = (217, 201, 163)


def khoi_dong() -> Image.Image:
    return anh("ui/man/khoi_dong.png")


MAN = {"khoi_dong": khoi_dong, "lang": lang, "chon_chuong": chon_chuong, "mat_trong": mat_trong, "lo_duc": lo_duc, "thu_tich": thu_tich,
       "cho": cho, "hoi_sinh": hoi_sinh, "ket_qua": ket_qua, "ket_qua_thang": ket_qua_thang}


def sinh_xem() -> list:
    """Cho tat_ca.py (NHOM_D2): dựng lại mọi ảnh xem thử màn meta."""
    main([])
    return []


def main(argv) -> int:
    ids = [a for a in argv if not a.startswith("--")] or list(MAN)
    nho = []
    for t in ids:
        im = MAN[t]().convert("RGB")
        p = chung.luu_out(im, f"man_xem_{t}.png")
        n = im.resize((W // 3, H // 3), Image.LANCZOS)
        chung.luu_out(n, f"man_xem_{t}_33.png")
        nho.append(n)
        print(p)
    if len(nho) > 1:
        S = Image.new("RGB", (sum(n.width + 8 for n in nho), H // 3), (60, 60, 60))
        x = 0
        for n in nho:
            S.paste(n, (x, 0))
            x += n.width + 8
        print(chung.luu_out(S, "man_xem_tong.png"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
