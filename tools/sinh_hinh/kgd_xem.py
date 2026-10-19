#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Dựng thử CẢ PHÒNG (luồng D2) bằng asset thật trong godot/assets — nền nướng sẵn + mảnh xếp theo y + vật tương tác + lớp trước
(D2) với nhân vật / quái / đạn / hiệu ứng HD của luồng D, HUD + thẻ (D2) — rồi đặt cạnh mockup đã duyệt ở 100% và 33% (06 §0:
"asset trong game phải đạt ít nhất bằng mockup"). Chỉ để soát mắt; không phải asset.

Ra tools/out/:
  kgd_tran_<id>.png (+ _33)      khung máy 1080 × 1920 (270 × 480 px logic, đệm an toàn 24 px logic như mockup), phòng đặt như
                                 world_view._layout (x = floor((270 − 256) / 2), y = 40 + đệm)
  kgd_the.png (+ _33)            màn chọn thẻ trên phòng tối 68% (như mockup_the)
  kgd_so_sanh_tran.png           trái: mockup_tran.png · phải: kgd_tran — hàng trên 33%, hàng dưới cắt 100% cùng vùng
  kgd_so_sanh_the.png            như trên cho mockup_the.png
Chạy (sau kgd_phong / kgd_vat_the / kgd_giao_dien / kgd_bieu_tuong và hình của luồng D):
    python3 tools/sinh_hinh/kgd_xem.py [id_phong]      (mặc định c1_01)
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)

import chung  # noqa: E402

A = chung.DIR_ASSETS
OUT = chung.DIR_OUT
MAU = os.path.join(chung.DIR_GAME, "bao-cao", "phong-cach", "khac-go-muc")
PHONG = os.path.join(A, "phong", "BeVietnamPro-Bold.ttf")
PHONG_T = os.path.join(A, "phong", "BeVietnamPro-Regular.ttf")
K = 4
VW, VH = 270, 480
DEM = 24                       # đệm an toàn trên (px logic) như mockup (96 px máy)
HUD_H = 40
RX = (VW - 256) // 2
RY = HUD_H + DEM


def _k():
    with open(os.path.join(A, "khung_hinh.json"), encoding="utf-8") as f:
        return json.load(f)


KH = _k()


def anh(rel):
    return Image.open(os.path.join(A, rel)).convert("RGBA")


def o(rel, i, hang=0):
    e = KH[rel]
    w, h = e.get("khung_px", e["khung"])
    cot = e.get("cot", 1)
    x, y = (i % cot) * w, (i // cot + hang) * h
    return anh(rel).crop((x, y, x + w, y + h))


def ghep(dst: Image.Image, im: Image.Image, x: int, y: int):
    """alpha_composite cho phép toạ độ âm / tràn mép."""
    x0, y0 = max(0, -x), max(0, -y)
    x1, y1 = min(im.width, dst.width - x), min(im.height, dst.height - y)
    if x1 <= x0 or y1 <= y0:
        return
    dst.alpha_composite(im.crop((x0, y0, x1, y1)), (x + x0, y + y0))


class Man:
    """Khung máy 1080 × 1920; toạ độ đặt hình theo px LOGIC của phòng (gốc ô (0,0))."""

    def __init__(self, id_):
        self.id = id_
        d = os.path.join(A, "nen_phong", id_)
        self.meta = json.load(open(os.path.join(d, "phong.json"), encoding="utf-8"))
        self.dir = d
        gx, gy = self.meta["goc"]
        nen = Image.open(os.path.join(d, self.meta.get("nen", "nen.png"))).convert("RGBA")
        # tờ nền bắt đầu ở (gx, gy) px logic so với phòng; phòng nằm ở (RX, RY) trên màn
        self.ox = (RX + gx) * K
        self.oy = (RY + gy) * K
        self.img = Image.new("RGBA", (VW * K, VH * K), (28, 24, 20, 255))
        ghep(self.img, nen, self.ox, self.oy)
        self.ve = []          # (y_sap, hàm)
        self.luoi = json.load(open(os.path.join(chung.DIR_GAME, "godot", "data", "phong", id_ + ".json"), encoding="utf-8"))["luoi"]

    def px(self, x, y):
        return ((RX + x) * K, (RY + y) * K)

    def dat(self, im, x, y, neo):
        """Đặt ảnh im sao cho điểm neo (px trong ảnh) trùng điểm logic (x, y) của phòng."""
        X, Y = self.px(x, y)
        ghep(self.img, im, int(round(X - neo[0])), int(round(Y - neo[1])))

    def them(self, y_sap, fn):
        self.ve.append((y_sap, len(self.ve), fn))

    def man_chi(self):
        # vật tương tác theo lưới
        for gy, row in enumerate(self.luoi):
            for gx, ch in enumerate(row):
                if ch == "o":
                    e = KH["vat_the/vo_sanh.png"]
                    self.them((gy + 1) * 16 - 2, lambda gx=gx, gy=gy, e=e: self.dat(o("vat_the/vo_sanh.png", 0), (gx + .5) * 16, (gy + 1) * 16 - 2, e["chan_px"]))
                elif ch == "x":
                    e = KH["vat_the/vo_dau.png"]
                    self.them((gy + 1) * 16 - 2, lambda gx=gx, gy=gy, e=e: self.dat(o("vat_the/vo_dau.png", 0), (gx + .5) * 16, (gy + 1) * 16 - 2, e["chan_px"]))
                elif ch == "z":
                    e = KH["vat_the/so_tai_tuong.png"]
                    self.them((gy + 1) * 16 - 2, lambda gx=gx, gy=gy, e=e: self.dat(o("vat_the/so_tai_tuong.png", 2), (gx + .5) * 16, (gy + 1) * 16 - 2, e["chan_px"]))
                elif ch == "n":
                    m = 0
                    for bit, (dx, dy) in ((1, (0, -1)), (2, (1, 0)), (4, (0, 1)), (8, (-1, 0))):
                        xx, yy = gx + dx, gy + dy
                        if 0 <= yy < len(self.luoi) and 0 <= xx < 16 and self.luoi[yy][xx] == "n":
                            m |= bit
                    self.dat(o("vat_the/luoi.png", m), gx * 16, gy * 16, (0, 0))
        # cửa
        # cửa: theo phong.json › cua (x, y, y_sap = 17 — TRÊN mảnh hàng 0, cùng luật với F)
        cua = self.meta.get("cua")
        dcols = [x for x, ch in enumerate(self.luoi[0]) if ch == "D"]
        if cua or dcols:
            e = KH["vat_the/cua_trong.png"]
            cx = float(cua["x"]) if cua else (sum(dcols) / len(dcols) + 0.5) * 16
            cy = float(cua["y"]) if cua else 16.0
            self.them(float(cua["y_sap"]) if cua else 17.0, lambda: self.dat(o("vat_the/cua_trong.png", 0), cx, cy, e["chan_px"]))
        # điểm nhấn động: bóng Ngư Tinh (một khung đứng yên giữa vùng lướt, chỉ trên ô nước `~`) — lớp sàn
        for dn in self.meta.get("dong", []):
            if dn.get("loai") == "bong_ngu_tinh" and os.path.exists(os.path.join(A, dn["anh"])):
                vx, vy, vw, vh = dn["vung"]
                bn = anh(dn["anh"])
                bn = bn.resize((int(bn.width * min(1.0, vw * K / bn.width)), int(bn.height * min(1.0, vw * K / bn.width))), Image.LANCZOS)
                nuoc = Image.new("L", self.img.size, 0)
                dn_ = ImageDraw.Draw(nuoc)
                for gy, row in enumerate(self.luoi):
                    for gx, ch in enumerate(row):
                        if ch == "~":
                            X, Y = self.px(gx * 16, gy * 16)
                            dn_.rectangle([X, Y, X + 64, Y + 64], fill=255)
                lop = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
                X, Y = self.px(vx + vw / 2, vy + vh / 2)
                ghep(lop, bn, int(X - bn.width / 2), int(Y - bn.height / 2))
                lop.putalpha(Image.fromarray(np.minimum(np.asarray(lop)[..., 3], np.asarray(nuoc))))
                self.img.alpha_composite(lop)
        # lửa động
        for f in self.meta.get("lua", []):
            e = KH["vat_the/lua.png"]
            im = o("vat_the/lua.png", 1)
            s = f.get("co", 1.0)
            im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.LANCZOS)
            self.them(f["y"] + 2, lambda f=f, im=im, s=s, e=e: self.dat(im, f["x"], f["y"], (e["chan_px"][0] * s, e["chan_px"][1] * s)))
        # mảnh xếp theo y
        if self.meta.get("dao_cu"):
            at = Image.open(os.path.join(self.dir, self.meta["dao_cu"])).convert("RGBA")
            for m in self.meta["manh"]:
                x, y, w, h = m["vung"]
                p = at.crop((x, y, x + w, y + h))
                self.them(m["y_sap"], lambda p=p, m=m: self.dat(p, m["vi_tri"][0], m["vi_tri"][1], (0, 0)))

    def ket(self):
        for _, _, fn in sorted(self.ve, key=lambda t: (t[0], t[1])):
            fn()
        if self.meta.get("truoc"):
            tr = Image.open(os.path.join(self.dir, self.meta["truoc"])).convert("RGBA")
            gx, gy = self.meta.get("truoc_goc") or self.meta["goc"]      # lớp trước đã cắt theo hộp bao
            ghep(self.img, tr, (RX + gx) * K, (RY + gy) * K)


def quai(man: Man, ten, f, x, y, lat=False, y_bong=0):
    rel = f"quai/c1_{ten}.png"
    e = KH[rel]
    im = o(rel, f)
    cx, cy = e["chan_px"]
    if lat:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
        cx = im.width - 1 - cx

    def ve():
        b = anh("fx/bong.png").crop((52, 4, 116, 28))
        a = np.asarray(b).copy()
        a[..., 3] = (a[..., 3] * 0.32).astype(np.uint8)
        man.dat(Image.fromarray(a), x, y + y_bong, (32, 12))
        man.dat(im, x, y, (cx, cy))
    man.them(y, ve)


def chu_vien(img, text, X, Y, co, mau=(250, 244, 228), vien=(28, 24, 20), day=0.14, neo="mm", phong=PHONG):
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(phong, int(co))
    d.text((X, Y), text, font=f, fill=mau, anchor=neo, stroke_width=max(0, int(co * day)), stroke_fill=vien)


def hud(img, mau=(96, 120), lk=0.86, phong_so=7, vo_so=128):
    W = img.width
    band = anh("ui/hud_dai.png")
    y0 = DEM * K + HUD_H * K + 16 - band.height
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, W, y0 + 4), fill=(28, 24, 20, 255))
    ghep(img, band.crop(((band.width - W) // 2, 0, (band.width - W) // 2 + W, band.height)), 0, y0)
    th = KH["ui/thanh.png"]["vung"]
    T = anh("ui/thanh.png")

    def thanh(x, y, w, h, ti, ruot):
        rx, ry, rw, rh = th[ruot]
        r = T.crop((rx, ry, rx + rw, ry + rh)).resize((max(1, int(w * ti)), h), Image.LANCZOS)
        d.rectangle((x - 2, y - 2, x + w + 2, y + h + 2), fill=(42, 35, 28, 255))
        ghep(img, r, x, y)
        kx, ky, kw, kh = th["khung"]
        k = T.crop((kx, ky, kx + kw, ky + kh))
        # 9-slice đơn giản lề 20
        L = 20
        tw, thh = w + 24, h + 24
        out = Image.new("RGBA", (tw, thh), (0, 0, 0, 0))
        for (sx0, sx1, dx0, dx1) in ((0, L, 0, L), (L, kw - L, L, tw - L), (kw - L, kw, tw - L, tw)):
            for (sy0, sy1, dy0, dy1) in ((0, L, 0, L), (L, kh - L, L, thh - L), (kh - L, kh, thh - L, thh)):
                p = k.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0))
                out.alpha_composite(p, (dx0, dy0))
        a = np.asarray(out).copy()
        a[12:-12, 12:-12, 3] = 0
        ghep(img, Image.fromarray(a), x - 12, y - 12)
    yb = DEM * K
    ic = KH["ui/hud.png"]
    ghep(img, o("ui/hud.png", 2).resize((76, 76), Image.LANCZOS), 32, yb + 2)
    thanh(112, yb + 22, 330, 38, mau[0] / mau[1], "ruot_mau")
    chu_vien(img, f"{mau[0]}/{mau[1]}", 432, yb + 42, 30, neo="rm")
    ghep(img, o("ui/hud.png", 3).resize((58, 58), Image.LANCZOS), 41, yb + 67)
    thanh(112, yb + 86, 330, 22, lk, "ruot_long_khi")
    chu_vien(img, f"Phòng {phong_so}/20", 610, yb + 40, 38, day=0.0)
    chu_vien(img, "Biển Ngư Tinh", 610, yb + 90, 24, mau=(231, 163, 33), day=0.0, phong=PHONG_T)
    ghep(img, o("ui/tien.png", 0).resize((64, 64), Image.LANCZOS), 780, yb + 12)
    chu_vien(img, str(vo_so), 850, yb + 44, 36, neo="lm", day=0.0)
    ghep(img, o("ui/nut_nho.png", 1).resize((116, 116), Image.LANCZOS), 936, yb - 2)


def so(img, text, X, Y, co, kieu="thuong"):
    if kieu == "chi_mang":
        d = ImageDraw.Draw(img)
        f = ImageFont.truetype(PHONG, int(co))
        bb = d.textbbox((X, Y), text, font=f, anchor="mm")
        d.polygon([(bb[0] - 22, bb[1] - 14), (bb[2] + 22, bb[1] - 18), (bb[2] + 18, bb[3] + 14), (bb[0] - 18, bb[3] + 18)], fill=(28, 24, 20, 255))
        d.polygon([(bb[0] - 14, bb[1] - 6), (bb[2] + 14, bb[1] - 10), (bb[2] + 10, bb[3] + 6), (bb[0] - 10, bb[3] + 10)], fill=(190, 58, 38, 255))
        chu_vien(img, text, X, Y, co, day=0.1)
    elif kieu == "vang":
        chu_vien(img, text, X, Y, co, mau=(231, 163, 33))
    else:
        chu_vien(img, text, X, Y, co)


def tran(id_="c1_01") -> Image.Image:
    m = Man(id_)
    m.man_chi()
    P = (136, 392)   # chỗ P c1_01 (8, 24) → chân Long Quân
    # quái (vị trí logic phòng)
    for (ten, f, x, y, lat) in (("tom_binh", 2, 70, 290, True), ("tom_binh", 0, 196, 300, False), ("cua_da", 2, 205, 368, False),
                                ("oc_muon_hon", 0, 52, 382, True), ("oc_con", 0, 80, 412, True), ("ca_kiem", 2, 186, 190, True)):
        quai(m, ten, f, x, y, lat)
    quai(m, "sua_lua", 0, 228, 150, False, y_bong=6)
    # Long Quân + vòng chân + vũ khí
    lq = KH["nhan_vat/long_quan.png"]
    vc = KH["fx/vong_nguoi_choi.png"]

    def ve_lq():
        m.dat(anh("fx/vong_nguoi_choi.png"), P[0], P[1], vc["tam_px"])
        m.dat(o("nhan_vat/long_quan.png", 16), P[0], P[1], lq["chan"])
        hx, hy = lq["neo_tay"][16]
        gx, gy = KH["nhan_vat/vu_khi_tay.png"]["neo_cam"][1]
        X, Y = m.px(*P)
        ghep(m.img, o("nhan_vat/vu_khi_tay.png", 1), int(X + hx - lq["chan"][0] - gx), int(Y + hy - lq["chan"][1] - gy))
    m.them(P[1], ve_lq)
    m.ket()
    img = m.img
    # báo trước làn húc Cá Kiếm (gạch son)
    gach = anh("fx/gach_son.png")
    lan = Image.new("L", img.size, 0)
    a0 = m.px(186, 196)
    a1 = m.px(150, 330)
    nx, ny = 34, 10
    ImageDraw.Draw(lan).polygon([(a0[0] - nx, a0[1] - ny), (a0[0] + nx, a0[1] + ny), (a1[0] + nx, a1[1] + ny), (a1[0] - nx, a1[1] - ny)], fill=200)
    lat_ = Image.new("RGBA", img.size)
    for yy in range(0, img.height, gach.height):
        for xx in range(0, img.width, gach.width):
            lat_.alpha_composite(gach, (xx, yy))
    lat_.putalpha(Image.fromarray(np.minimum(np.asarray(lat_)[..., 3], np.asarray(lan))))
    ghep(img, lat_, 0, 0)
    # lao đồng bay về Tôm Binh phải
    for i, (x, y) in enumerate(((150, 350), (162, 330), (174, 312))):
        e = KH["dan/lao.png"]
        im = o("dan/lao.png", 13)
        X, Y = m.px(x, y)
        ghep(img, im, int(X - e["tam_px"][0]), int(Y - e["tam_px"][1]))
    # đạn địch: vòng 8 viên của Sứa Lửa + đạn Tôm, Cua
    def dan(x, y, rel="dan/dan_dich_a.png", co=1):
        e = KH[rel]
        im = anh(rel).crop((0, co * 48, 48, co * 48 + 48))
        X, Y = m.px(x, y)
        ghep(img, im, int(X - 24), int(Y - 24))
    for i in range(8):
        a = i / 8 * 6.283 + 0.2
        dan(228 + math.cos(a) * 36, 140 + math.sin(a) * 36, co=2)
    for (x, y) in ((100, 318), (118, 340), (176, 362), (232, 372), (128, 270)):
        dan(x, y, co=1)
    dan(60, 230, "dan/dan_dich_b.png", 1)
    # hiệu ứng: nổ Lửa Lan + trúng + số
    e = KH["fx/no.png"]
    X, Y = m.px(150, 250)
    ghep(img, o("fx/no.png", 2), int(X - 128), int(Y - 128))
    X, Y = m.px(196, 286)
    ghep(img, o("fx/trung.png", 1), int(X - 56), int(Y - 56))
    so(img, "142", *m.px(150, 222), 58, "chi_mang")
    so(img, "38", *m.px(206, 268), 44)
    so(img, "21", *m.px(222, 352), 42)
    so(img, "Cháy", *m.px(118, 240), 30, "vang")
    hud(img)
    return img


def man_the(id_="c1_01") -> Image.Image:
    m = Man(id_)
    m.man_chi()
    m.ket()
    img = m.img
    toi = Image.new("RGBA", img.size, (14, 12, 10, int(255 * 0.68)))
    ghep(img, toi, 0, 0)
    tia = anh("ui/tia_nen.png").resize((1800, 1800), Image.LANCZOS)
    a = np.asarray(tia).copy()
    a[..., 3] = (a[..., 3] * 0.35).astype(np.uint8)
    ghep(img, Image.fromarray(a), 540 - 900, 1434 - 900)
    tt = anh("ui/bang_tieu_de.png")
    ghep(img, tt.resize((tt.width * 2, tt.height), Image.LANCZOS), 540 - tt.width, 370)
    chu_vien(img, "Chọn kỹ năng", 540, 418, 80, mau=(238, 227, 200), day=0.0)
    chu_vien(img, "Phòng 7 đã sạch · lấy một phép cho lượt này", 540, 492, 30, mau=(231, 163, 33), day=0.0, phong=PHONG_T)
    e = KH["ui/the_ky_nang.png"]
    bt = KH["ui/bieu_tuong_ky_nang.png"]["chi_so"]
    the = [("thuong", 0, "kim_da_tia", "Đa Tia", ["Thêm 1 tia lao song song phía trước,", "mỗi tia gây ×0,85 sát thương."], "kim", "Hành Kim", "Lần 2/3"),
           ("quy", 1, "hoa_lua_lan", "Lửa Lan", ["Quái đang Cháy chết thì nổ 80% công,", "lan Cháy sang quái trong 24 px."], "hoa", "Hành Hỏa", ""),
           ("than", 2, "tk_trong_dong", "Trống Đồng", ["Mỗi 6 s trống vang: đẩy lùi quái", "trong 64 px, xoá đạn gần."], "tr", "Thần khí", "")]
    hanh_i = {"kim": 0, "thuy": 1, "moc": 2, "hoa": 3, "tho": 4, "tr": 5}
    for k, (bac, hang, sk, ten, mt, h, th, lan) in enumerate(the):
        x, y = 100, 590 + k * 350 - 24
        fr = o("ui/the_ky_nang.png", 0, hang)
        d = ImageDraw.Draw(img)
        d.polygon([(x + 14, y + 42), (x + 894, y + 42), (x + 894, y + 330), (x + 14, y + 330)], fill=(14, 12, 10, 150))
        ghep(img, fr, x, y)
        cx, cy = e["o_bieu_tuong_tam_px"]
        ob = e["o_bieu_tuong_px"]
        ic = o("ui/bieu_tuong_ky_nang.png", bt[sk]).resize((ob[2], ob[3]), Image.LANCZOS)
        ghep(img, ic, x + ob[0], y + ob[1])
        nh = e["o_nhan_px"][bac]
        chu_vien(img, {"thuong": "THƯỜNG", "quy": "QUÝ", "than": "THẦN"}[bac], x + nh[0] + nh[2] / 2, y + nh[1] + 25, 26, mau=(238, 227, 200), day=0.0)
        chu_vien(img, ten, x + 290, y + 24 + 78, 54, mau=(28, 24, 20), day=0.0, neo="lm")
        for i, ln in enumerate(mt):
            chu_vien(img, ln, x + 292, y + 24 + 136 + i * 40, 28, mau=(58, 49, 39), day=0.0, neo="lm", phong=PHONG_T)
        oh = e["o_hanh_px"]
        ghep(img, o("ui/bieu_tuong_hanh.png", hanh_i[h]).resize((48, 48), Image.LANCZOS), x + oh[0], y + oh[1])
        chu_vien(img, th, x + oh[0] + 60, y + oh[1] + 24, 26, mau=(74, 63, 49), day=0.0, neo="lm")
        if lan:
            chu_vien(img, lan, x + 830, y + oh[1] + 24, 26, mau=(109, 95, 69), day=0.0, neo="rm")
    # dấu triện đóng trên thẻ Thần + nút Đổi thẻ
    ghep(img, o("ui/dau_trien.png", 1).resize((150, 150), Image.LANCZOS).rotate(-8, resample=Image.BICUBIC), 800, 1440)
    nut = KH["ui/nut.png"]
    b = o("ui/nut.png", 0).resize((400, 110), Image.LANCZOS)
    ghep(img, b, 340, 1660)
    ghep(img, o("ui/nut.png", 2).resize((120, 84), Image.LANCZOS), 360, 1673)
    chu_vien(img, "Đổi thẻ", 470, 1700, 40, mau=(28, 24, 20), day=0.0, neo="lm")
    chu_vien(img, "còn 1 lượt miễn phí", 470, 1740, 24, mau=(109, 95, 69), day=0.0, neo="lm", phong=PHONG_T)
    # bánh xe Ngũ hành nhỏ góc dưới-phải (đã có Kim + Hỏa)
    bx = o("ui/banh_xe_ngu_hanh.png", 0)
    for i in (1, 4):
        bx.alpha_composite(o("ui/banh_xe_ngu_hanh.png", i))
    ghep(img, bx.resize((190, 190), Image.LANCZOS), 870, 1650)
    hud(img)
    return img


def so_sanh(mau_p, cua_ta: Image.Image, ten, vung):
    M = Image.open(mau_p).convert("RGB")
    T = cua_ta.convert("RGB")
    a33 = [im.resize((360, 640), Image.LANCZOS) for im in (M, T)]
    x0, y0, x1, y1 = vung
    c100 = [im.crop(vung) for im in (M, T)]
    W = 360 * 2 + 30
    w100 = (x1 - x0)
    S = Image.new("RGB", (max(W, w100 * 2 + 30), 640 + 30 + (y1 - y0) + 60), (60, 60, 60))
    d = ImageDraw.Draw(S)
    f = ImageFont.truetype(PHONG, 22)
    S.paste(a33[0], (0, 30))
    S.paste(a33[1], (390, 30))
    d.text((4, 2), "mockup (33%)", font=f, fill=(240, 240, 240))
    d.text((394, 2), "trong game: asset thật (33%)", font=f, fill=(240, 240, 240))
    yy = 700
    d.text((4, yy - 28), "mockup 100% (cắt)", font=f, fill=(240, 240, 240))
    d.text((w100 + 34, yy - 28), "asset thật 100% (cắt cùng vùng)", font=f, fill=(240, 240, 240))
    S.paste(c100[0], (0, yy))
    S.paste(c100[1], (w100 + 30, yy))
    return chung.luu_out(S, ten)


def sinh_xem() -> list:
    """Cho tat_ca.py (cuối NHOM_D2): dựng lại ảnh bằng chứng sau mỗi lần sinh D2 (khỏi gửi Q / chủ dự án ảnh cũ)."""
    global KH
    chung.ghi_khung_json()          # mục khung của lượt sinh này còn trong bộ nhớ
    KH = _k()
    main([])
    return []


def main(argv) -> int:
    id_ = argv[0] if argv else "c1_01"
    t = tran(id_)
    p = chung.luu_out(t, f"kgd_tran_{id_}.png")
    t.convert("RGB").resize((360, 640), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    print(p)
    print(so_sanh(os.path.join(MAU, "mockup_tran.png"), t, "kgd_so_sanh_tran.png", (300, 900, 1080, 1700)))
    th = man_the(id_)
    p = chung.luu_out(th, "kgd_the.png")
    th.convert("RGB").resize((360, 640), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    print(p)
    print(so_sanh(os.path.join(MAU, "mockup_the.png"), th, "kgd_so_sanh_the.png", (60, 560, 1000, 1260)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
