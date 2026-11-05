#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Ảnh xem thử 8 tờ quái / trùm chương 5 (1.2, docs/11 §2 #6–#9, §3) → production/qa/evidence/1.2-hinh-c5/.

  xem_<id>.png     cả tờ ở 100 % texture (×4 logic — "phóng to") trên nền giấy dó, khung ô kẻ mực mảnh + dưới đó cùng tờ ở cỡ màn
                   Pixel 3 (25 % texture = 1 px logic × 1, rồi phóng ×4 lân cận) để thấy hình còn đọc được ở 270 × 480.
  man_270x480.png  một màn logic 270 × 480 (×4 = 1080 × 1920, đúng cỡ Pixel 3) nền giấy: 6 quái khung 0 + hai trùm kiểu `cao` (thân di + đuôi
                   xòe như CaoChungAI._lay_chain) ở đúng tỉ lệ hiển thị (ti_le 0,25) — kiểm "đọc được ở cỡ màn".
  man_33.png       cùng màn thu 33 % (luật 06 §0.1: tô đen vẫn nhận ra ở 33 %).
Chỉ đọc assets + khung_hinh.json; không ghi assets. Chạy: python3 tools/sinh_hinh/kg_xem_c5.py
"""
from __future__ import annotations

import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

import chung
import kg_khung as KK

GOC = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RA = os.path.join(GOC, "production", "qa", "evidence", "1.2-hinh-c5")
QUAI = ["loc_lua", "bu_nhin_rom", "rom_chay", "chau_chau_lua", "qua_khoi", "moi_dat"]
TRUM = ["chau_chau_chua", "yeu_khoi_binh"]


def _doc(rel):
    return np.asarray(Image.open(os.path.join(chung.DIR_ASSETS, rel)).convert("RGBA"))


def _ghep(dst, src, x, y):
    KK.dat_len(dst, src, int(round(x)), int(round(y)))


def xem_to(rel, info, ten):
    a = _doc(rel)
    h, w = a.shape[:2]
    nho = KK.thu_nho(a, 0.25)
    nho4 = np.asarray(Image.fromarray(nho, "RGBA").resize((nho.shape[1] * 4, nho.shape[0] * 4), Image.NEAREST))
    W = max(w, nho4.shape[1]) + 40
    H = h + nho4.shape[0] + 60
    out = KK.nen(W, H, "giay")
    _ghep(out, a, 20, 20)
    im = Image.fromarray(out, "RGBA")
    d = ImageDraw.Draw(im)
    if "khung_px" in info:   # ô quái
        kw, kh = info["khung_px"]
        for i in range(info.get("cot", 1)):
            d.rectangle([20 + i * kw, 20, 20 + (i + 1) * kw - 1, 20 + kh - 1], outline=(28, 24, 20, 90))
    else:                     # mảnh trùm
        for m in info.get("manh", {}).values():
            x, y = m["x"], m["y"]
            kw, kh = m["khung"]
            d.rectangle([20 + x, 20 + y, 20 + x + kw - 1, 20 + y + kh - 1], outline=(28, 24, 20, 90))
            tx, ty = 20 + x + m["tam"][0], 20 + y + m["tam"][1]
            d.line([tx - 6, ty, tx + 6, ty], fill=(190, 58, 38, 200))
            d.line([tx, ty - 6, tx, ty + 6], fill=(190, 58, 38, 200))
    out = np.asarray(im).copy()
    _ghep(out, nho4, 20, h + 40)
    p = os.path.join(RA, f"xem_{ten}.png")
    Image.fromarray(out, "RGBA").convert("RGB").save(p, optimize=True)
    return p


def _chuoi(dst, rel, info, x0, y0, s, so_dot):
    """Ghép chuỗi thẳng nhìn phải: đầu ở (x0, y0) px màn ×s; đốt lùi khoảng đầu–đốt 12, đốt–đốt 9 logic (như lõi); vẽ đuôi → đầu."""
    a = _doc(rel)
    mh = info["manh"]
    kd = info.get("khoang_dot_goi_y", {"dau_dot": 12, "dot_dot": 9})
    ds = [("dau_ngam", 0.0)]
    x = float(kd["dau_dot"])
    for _ in range(so_dot):
        ds.append(("dot", x))
        x += float(kd["dot_dot"])
    ds.append(("duoi", x))
    k = 0.25 * s
    for ten, lui in reversed(ds):
        m = mh[ten]
        o = a[m["y"]:m["y"] + m["khung"][1], m["x"]:m["x"] + m["khung"][0]]
        o = KK.thu_nho(o, k)
        _ghep(dst, o, x0 - lui * s - m["tam"][0] * k, y0 - m["tam"][1] * k)


def _cao(dst, rel, info, x0, y0, s, data):
    """Ghép trùm kiểu `cao` nhìn phải ở (x0, y0) px màn ×s như CaoChungAI._lay_chain (t = 0): thân tư thế di khung 0; đuôi `so_duoi`
    × `dot_moi_duoi` đốt cách `khoang` logic, xòe `goc_xoe`° quanh hướng (−1, −0,35) từ `neo`; đốt xoay theo vector tới cha; vẽ đuôi → thân."""
    a = _doc(rel)
    mh = info["manh"]
    dm = info["duoi_manh"]
    du = data["duoi"]
    n, segs, gap = int(du["so_duoi"]), int(du["dot_moi_duoi"]), float(du["khoang"])
    spread = math.radians(float(du["goc_xoe"]))
    base = (float(du["neo"][0]), float(du["neo"][1]))
    bl = math.hypot(1.0, 0.35)
    back = (-1.0 / bl, -0.35 / bl)
    k = 0.25 * s

    def dan(ten, px, py, goc):
        m = mh[ten]
        o = a[m["y"]:m["y"] + m["khung"][1], m["x"]:m["x"] + m["khung"][0]]
        im = Image.fromarray(o, "RGBA")
        if m.get("lat") and math.cos(goc) < 0:
            im = im.transpose(Image.FLIP_TOP_BOTTOM)
            tx, ty = m["tam"][0], m["khung"][1] - m["tam"][1]
        else:
            tx, ty = m["tam"]
        w, h = im.size
        R = int(math.hypot(w, h)) + 4
        c = Image.new("RGBA", (2 * R, 2 * R))
        c.paste(im, (R - tx, R - ty))
        c = c.rotate(-math.degrees(goc), resample=Image.BICUBIC)
        c = c.resize((max(1, int(2 * R * k)), max(1, int(2 * R * k))), Image.LANCZOS)
        _ghep(dst, np.asarray(c), x0 + px * s - R * k, y0 + py * s - R * k)
    pts = {}
    for i in range(n):
        g = -spread * 0.5 + spread * i / (n - 1) if n > 1 else 0.0
        d = (back[0] * math.cos(g) - back[1] * math.sin(g), back[0] * math.sin(g) + back[1] * math.cos(g))
        for j in range(segs):
            pts[(i, j)] = (base[0] + d[0] * gap * (j + 1), base[1] + d[1] * gap * (j + 1))
    for i in range(n):
        for j in range(segs - 1, -1, -1):
            p = pts[(i, j)]
            q = pts[(i, j - 1)] if j > 0 else (0.0, 0.0)
            ten = dm["3_that"][0] if j == segs - 1 else dm[str(j + 1)]
            dan(ten, p[0], p[1], math.atan2(q[1] - p[1], q[0] - p[0]))
    m = mh[info["tu_the"]["di"][0]]
    o = KK.thu_nho(a[m["y"]:m["y"] + m["khung"][1], m["x"]:m["x"] + m["khung"][0]], k)
    _ghep(dst, o, x0 - m["tam"][0] * k, y0 - m["tam"][1] * k)


def xem_man(kh):
    s = 4
    W, H = 270 * s, 480 * s
    out = KK.nen(W, H, "giay", seed=9)
    o = 0
    cho = [(60, 70), (190, 70), (60, 150), (190, 150), (70, 235), (200, 235)]
    for ten, (x, y) in zip(QUAI, cho):
        rel = f"quai/{ten}.png"
        info = kh[rel]
        kw, khh = info["khung_px"]
        a = _doc(rel)[:, :kw]
        k = 0.25 * s
        o = KK.thu_nho(a, k)
        _ghep(out, o, x * s - info["tam_px"][0] * k, y * s - info["tam_px"][1] * k)
    for ten, (x, y) in (("chau_chau_chua", (150, 320)), ("yeu_khoi_binh", (160, 420))):
        with open(os.path.join(GOC, "assets", "data", "trum", f"{ten}.json"), encoding="utf-8") as f:
            data = json.load(f)
        _cao(out, f"trum/{ten}.png", kh[f"trum/{ten}.png"], x * s, y * s, s, data)
    p = os.path.join(RA, "man_270x480.png")
    Image.fromarray(out, "RGBA").convert("RGB").save(p, optimize=True)
    p33 = os.path.join(RA, "man_33.png")
    Image.fromarray(KK.thu_nho(out, 0.33), "RGBA").convert("RGB").save(p33, optimize=True)
    return [p, p33]


def sinh_xem() -> list:
    os.makedirs(RA, exist_ok=True)
    with open(chung.FILE_KHUNG, encoding="utf-8") as f:
        kh = json.load(f)
    ra = [xem_to(f"quai/{t}.png", kh[f"quai/{t}.png"], t) for t in QUAI]
    ra += [xem_to(f"trum/{t}.png", kh[f"trum/{t}.png"], t) for t in TRUM]
    ra += xem_man(kh)
    return ra


if __name__ == "__main__":
    for p in sinh_xem():
        print(p)
