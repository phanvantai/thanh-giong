#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Tờ tổng hợp duyệt mỹ thuật (06 §4 "Cổng duyệt ở M3": agent mỹ thuật duyệt tools/out/tong_hop_trum.png và tong_hop_quai.png theo danh
sách cấm) — ghép từ asset THẬT trong assets/ (chạy sau tat_ca.py --chi=D):

  tools/out/tong_hop_quai.png (+ _33)   mọi quái chương 1–2 (mọi khung, kể bóng giả Hồ Ly) cỡ thật trên giấy ngày / giấy đêm chương 2
  tools/out/tong_hop_trum.png (+ _33)   Thuồng Luồng, Ngư Tinh (ô mảnh), Cáo Ba Đuôi + Hồ Tinh GHÉP như trong trận (thân + đuôi chuỗi
                                        xoè, mọi tư thế, bản thật / bản giả, hóa người 3 bản: chỉ bản thật có đuôi lửa) + Rìu Xéo
  Chương 3 (story 006, M4): khối thêm ở ĐÁY mỗi tờ — quái chương 3 (mọi khung) và Rết Tinh (chuỗi uốn ghép như ChainView: chân bước, 3 đốt
  cuối nháy, đầu ngẩng, ụ đất khi chui), Mộc Tinh (mọi tư thế + cành + giáp vỡ, rễ trồi, mảnh vỏ), 4 trạng thái trống đồng trên giá, dùi,
  Long Châu (đạn, tay cầm, ô Lò Đúc). Nền = sàn THẬT `nen_phong/c3_*` khi đã nướng; chưa có (pha A) thì giấy lục chương 3 (06 §0.2:
  CHUONG[3] giấy + mảng rêu nền in lệch, đúng màu kg_mau) — có ghi rõ trên tờ.
Nền chương 2 = Ô CẮT TỪ SÀN THẬT `assets/nen_phong/c2_*/nen.png` (duyệt mỹ thuật 28/10 mục 7: trước đây là "giấy chàm × 0,82" đồng
màu, không đúng nền thật), lát kín tờ; thêm một cột / một bảng cùng ô sàn đó sau shader Ác Mộng chương 2 (thông số chuong.json, CPU =
kiem_mau.ac_mong_nhieu; chương 2 `ap_quai: false` nên chỉ NỀN nhuộm, quái / trùm giữ màu như trong game). Chỉ để soát mắt, không phải asset.
"""
from __future__ import annotations

import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import chung
import kg_khung as KK
from kg_khac import PHONG_DAM, Tranh
from kg_mau import CHUONG

A = chung.DIR_ASSETS


def _d():
    with open(chung.FILE_KHUNG, encoding="utf-8") as f:
        return json.load(f)


PHONG_C2 = ("c2_01", "c2_02", "c2_03", "c2_04", "c2_05", "c2_06", "c2_07", "c2_08", "c2_09", "c2_10", "c2_11", "c2_12", "c2_phu", "c2_tru")


def _o_san(rel_dir, o=512):
    """Ô o × o px của nền phòng có nhiều SÀN nhất (ít vách / mực đặc) trong vùng chơi — cắt từ nen.png thật."""
    a = np.asarray(Image.open(os.path.join(A, "nen_phong", rel_dir, "nen.png")).convert("RGB"))
    y = a.astype(np.float32) @ np.array([0.2126, 0.7152, 0.0722], np.float32) / 255.0
    tot, chon = -1.0, (0, 0)
    for yy in range(256, 256 + 1664 - o + 1, 128):
        for xx in range(96, 96 + 1024 - o + 1, 128):
            f = float((y[yy:yy + o, xx:xx + o] > 0.2).mean())
            if f > tot:
                tot, chon = f, (xx, yy)
    return a[chon[1]:chon[1] + o, chon[0]:chon[0] + o]


def nen_san_c2(w, h, am=False):
    """Tờ w × h lát ô sàn thật của 14 phòng chương 2 (lần lượt); am=True: sau shader Ác Mộng chương 2 (chỉ nền)."""
    o = 512
    ds = [_o_san(r, o) for r in PHONG_C2 if os.path.exists(os.path.join(A, "nen_phong", r, "nen.png"))]
    out = np.zeros((h, w, 3), np.uint8)
    i = 0
    for y in range(0, h, o):
        for x in range(0, w, o):
            t = ds[i % len(ds)]
            i += 1
            out[y:y + o, x:x + o] = t[:min(o, h - y), :min(o, w - x)]
    if am:
        import sys
        sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
        import kiem_mau as KM
        g, n = KM.ac_mong_theo_chuong().get(2, (KM.AC_MONG_GIAM_BAO_HOA, KM.AC_MONG_NHAN))
        out = KM.ac_mong_nhieu(out.reshape(-1, 3), g, n).reshape(out.shape)
    return np.dstack([out, np.full((h, w), 255, np.uint8)])


PHONG_C3 = ("c3_01", "c3_02", "c3_03", "c3_04", "c3_05", "c3_06", "c3_07", "c3_08", "c3_09", "c3_10", "c3_11", "c3_12", "c3_phu", "c3_tru")


def co_san_c3() -> bool:
    return any(os.path.exists(os.path.join(A, "nen_phong", r, "nen.png")) for r in PHONG_C3)


def nen_san_c3(w, h, am=False):
    """Sàn chương 3: ô cắt từ nen_phong/c3_* thật nếu đã nướng; chưa thì giấy lục chương 3 (giấy CHUONG[3] + mảng rêu nền in lệch
    từng vạt, như sàn rừng có rêu). am=True: sau shader Ác Mộng chương 3 (chuong.json; chưa khai chương 3 thì bộ mặc định)."""
    if co_san_c3():
        o = 512
        ds = [_o_san(r, o) for r in PHONG_C3 if os.path.exists(os.path.join(A, "nen_phong", r, "nen.png"))]
        out = np.zeros((h, w, 3), np.uint8)
        i = 0
        for y in range(0, h, o):
            for x in range(0, w, o):
                t = ds[i % len(ds)]
                i += 1
                out[y:y + o, x:x + o] = t[:min(o, h - y), :min(o, w - x)]
    else:
        tr = Tranh(w, h, ss=2, seed=13, giay=CHUONG[3]["giay"], toi_mep=0.0)
        rnd = np.random.default_rng(3)
        m = np.zeros((h, w), np.float32)
        yy, xx = np.mgrid[0:h, 0:w]
        for _ in range(max(6, w * h // 220000)):
            cx, cy = rnd.uniform(0, w), rnd.uniform(0, h)
            rx, ry = rnd.uniform(140, 420), rnd.uniform(90, 260)
            m = np.maximum(m, (((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 < 1.0).astype(np.float32))
        tr.nhan(m, 0, 0, CHUONG[3]["nen"], 0.55, van=0.4)
        out = tr.rgba()[:, :, :3].copy()
    if am:
        import sys
        sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
        import kiem_mau as KM
        g, n = KM.ac_mong_theo_chuong().get(3, (KM.AC_MONG_GIAM_BAO_HOA, KM.AC_MONG_NHAN))
        out = KM.ac_mong_nhieu(out.reshape(-1, 3), g, n).reshape(out.shape)
    return np.dstack([out, np.full((h, w), 255, np.uint8)])


def nen_dem(w, h, a=0.82):
    tr = Tranh(w, h, ss=2, seed=5, giay=CHUONG[2]["giay"], toi_mep=0.0)
    tr.nhan(np.ones((h, w), np.float32), 0, 0, CHUONG[2]["nen"], a, van=0.3)
    return tr.rgba()


def _chu(im, text, xy, co=22, mau=(240, 232, 214)):
    ImageDraw.Draw(im).text(xy, text, font=ImageFont.truetype(PHONG_DAM, co), fill=mau, stroke_width=2, stroke_fill=(28, 24, 20))


_cache = {}


def _anh(rel):
    if rel not in _cache:
        _cache[rel] = Image.open(os.path.join(A, rel)).convert("RGBA")
    return _cache[rel]


def _manh(D, rel, ten, at, d=(1.0, 0.0), flip=False, xoay=True):
    m = D[rel]["manh"][ten]
    w, h = m["khung"]
    tx, ty = m["tam"]
    im = _anh(rel).crop((m["x"], m["y"], m["x"] + w, m["y"] + h))
    ang = math.degrees(math.atan2(d[1], d[0])) if xoay else 0.0
    if xoay and m.get("lat") and math.cos(math.radians(ang)) < 0:
        im = im.transpose(Image.FLIP_TOP_BOTTOM)
        ty = h - ty
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
        tx = w - tx
    if ang:
        S = 2 * max(w, h) * 2
        big = Image.new("RGBA", (S, S))
        big.alpha_composite(im, (int(S / 2 - tx), int(S / 2 - ty)))
        im = big.rotate(-ang, resample=Image.BICUBIC)
        tx = ty = S / 2
    return im, (int(at[0] - tx), int(at[1] - ty))


def cao(D, cv, rel, c, tu_the="di_a", flip=False, that=True, tu=False, nhip=0, nguoi=False):
    """Ghép trùm cáo như ChainView._add_fox: đuôi xoè từ neo_duoi_logic (đốt cách khung_dot_logic), rồi thân / bóng người."""
    e = D[rel]
    so = e["so_duoi"]
    gap = e["khung_dot_logic"][0] * 0.85 * 4
    sg = -1 if flip else 1
    nd = e["neo_duoi_logic"]
    items = []
    if not nguoi:
        root = (c[0] + sg * nd[0] * 4, c[1] + nd[1] * 4)
        for k in range(so):
            a0 = math.radians(-155 + (k / max(1, so - 1)) * 120) if so > 1 else math.radians(-150)
            a = a0 if not flip else math.pi - a0
            pts, pos = [], root
            for j in range(1, 4):
                aa = a + 0.16 * math.sin(j * 1.3 + k) * sg
                pos = (pos[0] + math.cos(aa) * gap * (0.4 if j == 1 else 1.0), pos[1] + math.sin(aa) * gap * (0.4 if j == 1 else 1.0))
                pts.append(pos)
            for j in (3, 2, 1):
                p = pts[j - 1]
                par = c if j == 1 else pts[j - 2]
                dm = e["duoi_manh"]
                ten = dm[str(j)] if j < 3 else (dm["3_tu"] if tu else (dm["3_that"][(nhip + k) % 2] if that else dm["3"]))
                items.append(_manh(D, rel, ten, p, (par[0] - p[0], par[1] - p[1])))
        items.append(_manh(D, rel, "than_" + tu_the, c, xoay=False, flip=flip))
    else:
        n = e["nguoi"]
        if that:
            nl = n["neo_lua_lung"]
            items.append(_manh(D, rel, n["lua_lung"][nhip % 3], (c[0] + sg * nl[0] * 4, c[1] + nl[1] * 4), xoay=False, flip=flip))
        items.append(_manh(D, rel, "nguoi_a" if nhip % 2 == 0 else "nguoi_b", c, xoay=False, flip=flip))
    for im, xy in items:
        cv.alpha_composite(im, xy)


def _luu(im, ten):
    p = chung.luu_out(im, ten)
    im.resize((im.width // 3, im.height // 3), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    return p


def tong_hop_quai():
    D = _d()
    ds = [r for r in sorted(D) if r.startswith("quai/c1_")] + [f"quai/c2_{i}.png" for i in
                                                             ("cao_lua", "ma_troi", "doi_dem", "ho_ly", "ho_ly_gia", "yeu_binh")]
    ds = [r for r in ds if r in D]
    W = 2000
    hang = []
    for r in ds:
        hang.append((r, _anh(r)))
    H = sum(a.height + 46 for _, a in hang) + 80
    out = Image.new("RGBA", (W * 3 + 80, H), (110, 106, 102, 255))
    nen_ds = (Image.fromarray(KK.nen(W, H, "giay", seed=9)), Image.fromarray(nen_san_c2(W, H)), Image.fromarray(nen_san_c2(W, H, am=True)))
    ten_cot = ("Quái — nền giấy ngày (chương 1)", "Quái — sàn THẬT chương 2 (ô cắt nen_phong/c2_*) · Thường",
               "Quái — sàn THẬT chương 2 · Ác Mộng (shader chỉ nhuộm nền)")
    for col, nen in enumerate(nen_ds):
        y = 60
        for r, a in hang:
            nen.alpha_composite(a, (20, y + 30))
            _chu(nen, r + ("  (bóng giả: không lửa cáo)" if "gia" in r else ""), (20, y), 22)
            y += a.height + 46
        _chu(nen, ten_cot[col], (20, 14), 28)
        out.alpha_composite(nen, (col * (W + 40), 0))
    return _luu(_ghep_doc_anh(out, khoi_quai_c3(D, out.width)), "tong_hop_quai.png")


QUAI_C3 = ("nam_doc", "re_quy", "ong_vo_ve", "khi_nem", "moc_nhan", "mam_go")


def _ghep_doc_anh(a, b):
    if b is None:
        return a
    out = Image.new("RGBA", (max(a.width, b.width), a.height + b.height), (110, 106, 102, 255))
    out.alpha_composite(a, (0, 0))
    out.alpha_composite(b, (0, a.height))
    return out


def khoi_quai_c3(D, W_tong):
    """Khối quái chương 3: hai cột (Thường · Ác Mộng) trên sàn chương 3, mỗi tờ đủ khung, tên + ghi khung."""
    ds = [f"quai/c3_{i}.png" for i in QUAI_C3 if f"quai/c3_{i}.png" in D]
    if not ds:
        return None
    W = (W_tong - 40) // 2
    hang = [(r, _anh(r)) for r in ds]
    H = sum(a.height + 46 for _, a in hang) + 80
    out = Image.new("RGBA", (W_tong, H), (110, 106, 102, 255))
    that = co_san_c3()
    for col, am in enumerate((False, True)):
        nen = Image.fromarray(nen_san_c3(W, H, am=am))
        y = 60
        for r, a in hang:
            nen.alpha_composite(a, (20, y + 30))
            hc = D[r].get("hoat_canh", {})
            _chu(nen, r + "  " + " · ".join(f"{k} {v}" for k, v in hc.items()), (20, y), 22)
            y += a.height + 46
        _chu(nen, ("Quái CHƯƠNG 3 — " + ("sàn THẬT c3_*" if that else "giấy lục chương 3 (06 §0.2; sàn c3_* chưa nướng — pha B)")
                   + (" · Ác Mộng" if am else " · Thường")), (20, 14), 28)
        out.alpha_composite(nen, (col * (W + 40), 0))
    return out


def tong_hop_trum():
    D = _d()
    W, H = 2400, 2100
    out = []
    for nen, ten in ((Image.fromarray(nen_san_c2(W, H)), "Thường"), (Image.fromarray(nen_san_c2(W, H, am=True)), "Ác Mộng")):
        cv = nen
        _chu(cv, f"[sàn thật chương 2 — {ten}]", (W - 520, 14), 26)
        _chu(cv, "Trùm phụ Cáo Ba Đuôi — di_a · di_b · vo · tu_lua (chóp tụ lửa) · choang", (20, 14), 26)
        for i, t in enumerate(("di_a", "di_b", "vo", "tu_lua", "choang")):
            cao(D, cv, "trum/cao_ba_duoi.png", (260 + i * 450, 330), t, tu=(t == "tu_lua"), nhip=i)
        _chu(cv, "Cáo Ba Đuôi bản thật (lửa ở 3 chóp) · bản giả (chóp giấy, không lửa) · nhìn trái", (20, 520), 26)
        cao(D, cv, "trum/cao_ba_duoi.png", (260, 760), "di_a")
        cao(D, cv, "trum/cao_ba_duoi.png", (710, 760), "di_a", that=False)
        cao(D, cv, "trum/cao_ba_duoi.png", (1220, 760), "di_b", flip=True)
        _chu(cv, "Hồ Tinh chín đuôi — di_a · vo · tu_lua · gio_vuot", (20, 960), 26)
        for i, t in enumerate(("di_a", "vo", "tu_lua", "gio_vuot")):
            cao(D, cv, "trum/ho_tinh.png", (330 + i * 560, 1330), t, tu=(t == "tu_lua"), nhip=i)
        _chu(cv, "Hồ Tinh pha 2 hóa người: bản THẬT (đuôi lửa cáo sau lưng) · 2 bản giả", (20, 1560), 26)
        for i in range(3):
            cao(D, cv, "trum/ho_tinh.png", (200 + i * 260, 1820), nhip=i, that=(i == 0), nguoi=True, flip=(i == 2))
        # trùm chương 1 (ô mảnh) + Rìu Xéo
        x = 1000
        for rel, ten in (("trum/thuong_luong.png", "dau_ngam"), ("trum/ngu_tinh.png", "dau_ha")):
            im, _ = _manh(D, rel, ten, (0, 0), xoay=False)
            cv.alpha_composite(im, (x, 1640))
            _chu(cv, f"{rel} › {ten}", (x, 1600), 20)
            x += im.width + 30
        riu = _anh("dan/riu.png")
        cv.alpha_composite(riu, (1000, 1980 - riu.height // 2 + 40))
        _chu(cv, "dan/riu.png (Rìu Xéo bay, 8 khung xoay)", (1000, 1940), 20)
        out.append(cv)
    big = Image.new("RGBA", (W, H * 2), (110, 106, 102, 255))
    big.alpha_composite(out[0], (0, 0))
    big.alpha_composite(out[1], (0, H))
    for am in (False, True):
        big = _ghep_doc_anh(big, khoi_trum_c3(D, W, am))
    return _luu(big, "tong_hop_trum.png")


def ret(D, cv, c, pha=0.0, bao=False, ha=False, nhip=0, rel="trum/ret_tinh.png"):
    """Ghép Rết Tinh như ChainView._add_centipede: đầu + 10 đốt + đuôi theo đường sin (khoảng 14 rồi 11 logic), chân theo nhịp."""
    e = D[rel]
    kd = e.get("khoang_dot_goi_y", {"dau_dot": 14, "dot_dot": 11})
    pts = [c]
    s = 0.0
    for i in range(1, 12):
        s += (kd["dau_dot"] if i == 1 else kd["dot_dot"]) * 4
        pts.append((c[0] - s, c[1] + math.sin(s / 150.0 + pha) * 80 - math.sin(pha) * 80))
    chan = e["chan"]["manh"]
    items = []
    for i in range(11, -1, -1):
        p = pts[i]
        q = pts[i - 1] if i > 0 else (p[0] + 12, p[1] + (pts[0][1] - pts[1][1]) * 0.3)
        if i == 0:
            ten = e["tu_the"]["ngang"] if ha else e["tu_the"]["bo"]
        elif i == 11:
            ten = "duoi"
        elif bao and i >= 8:
            ten = e["nhay"]["manh"]
        else:
            ten = chan[(nhip + i) % len(chan)]
        items.append(_manh(D, rel, ten, p, (q[0] - p[0], q[1] - p[1])))
    for im, xy in items:
        cv.alpha_composite(im, xy)


def cay(D, cv, c, tu="than_dung_a", giap=False, vuon=0.0, rel="trum/moc_tinh.png"):
    """Ghép Mộc Tinh như ChainView._add_tree: 2 cành × 4 đốt (đốt j xoay về cha) → thân phẳng → giap_vo."""
    e = D[rel]
    for sg in (-1, 1):
        pts = []
        goc = (c[0] + sg * 30 * 4, c[1] - 6 * 4)
        for j in range(1, 5):
            pts.append((goc[0] + sg * j * 14 * 4 * (0.9 + vuon * 0.3), goc[1] + j * 14 * 4 * (0.5 - vuon * 0.9)))
        for j in range(4, 0, -1):
            p = pts[j - 1]
            par = c if j == 1 else pts[j - 2]
            im, xy = _manh(D, rel, e["canh_manh"][str(j)], p, (par[0] - p[0], par[1] - p[1]))
            cv.alpha_composite(im, xy)
    im, xy = _manh(D, rel, tu, c, xoay=False)
    cv.alpha_composite(im, xy)
    if giap:
        im, xy = _manh(D, rel, e["giap_vo"], c, xoay=False)
        cv.alpha_composite(im, xy)


def khoi_trum_c3(D, W, am=False):
    if "trum/ret_tinh.png" not in D or "trum/moc_tinh.png" not in D:
        return None
    H = 2500
    cv = Image.fromarray(nen_san_c3(W, H, am=am))
    nhan = ("sàn THẬT c3_*" if co_san_c3() else "giấy lục chương 3, sàn c3_* chưa nướng") + (" — Ác Mộng" if am else " — Thường")
    _chu(cv, f"[CHƯƠNG 3 · {nhan}]", (W - 760, 14), 26)
    _chu(cv, "Trùm phụ Rết Tinh — bò (chân bước) · 3 đốt cuối NHÁY trước khi rẽ + đầu ngẩng (phun độc) · chui: ụ đất (u_dat)", (20, 14), 26)
    ret(D, cv, (980, 260), 0.0)
    ret(D, cv, (2160, 300), 1.6, bao=True, ha=True, nhip=1)
    im, xy = _manh(D, "trum/ret_tinh.png", "u_dat", (300, 470), xoay=False)
    cv.alpha_composite(im, xy)
    _chu(cv, "Trùm Mộc Tinh — dung · rung (tán rung, lá bứt) · gam (quét / gầm) · nho_goc · chay (pha 3) · choang + GIÁP VỠ (6 s)", (20, 560), 26)
    for i, (tu, gp, v) in enumerate((("than_dung_a", False, 0.0), ("than_rung", False, 0.0), ("than_gam", False, 0.7))):
        cay(D, cv, (420 + i * 790, 900), tu, gp, v)
    for i, (tu, gp, v) in enumerate((("than_nho_b", False, 0.0), ("than_chay_a", True, 0.0), ("than_choang", True, 0.0))):
        cay(D, cv, (420 + i * 790, 1520), tu, gp, v)
    _chu(cv, "Rễ trồi re_0 · re_1 · re_2 · mảnh vỏ · trống đồng trên giá: tat · sang (vòng in) · rung · nghi · dùi giơ / gõ", (20, 1900), 26)
    x = 60
    for t in ("re_0", "re_1", "re_2", "manh_vo_0", "manh_vo_1", "manh_vo_2"):
        im, xy = _manh(D, "trum/moc_tinh.png", t, (x + 60, 2080), xoay=False)
        cv.alpha_composite(im, xy)
        x += 150
    if "vat_the/trong_dong.png" in D:
        td = _anh("vat_the/trong_dong.png")
        cv.alpha_composite(td, (980, 1960))
    if "nhan_vat/dui_trong.png" in D:
        cv.alpha_composite(_anh("nhan_vat/dui_trong.png"), (1820, 1980))
    _chu(cv, "Long Châu — đạn (4 khung xoáy) · cầm / ném (vu_khi_tay hàng 3) · ô Lò Đúc long_chau_mo / _khoa", (20, 2190), 26)
    if "dan/long_chau.png" in D:
        cv.alpha_composite(_anh("dan/long_chau.png"), (40, 2300))
    if "nhan_vat/vu_khi_tay.png" in D:
        vt = _anh("nhan_vat/vu_khi_tay.png")
        cv.alpha_composite(vt.crop((0, vt.height - 320, vt.width, vt.height)).resize((480, 240)), (380, 2230))
    if "ui/man/vu_khi_lon.png" in D:
        vl = _anh("ui/man/vu_khi_lon.png")
        cv.alpha_composite(vl.crop((1024, 512, 2048, 1024)).resize((520, 260)), (900, 2220))
    return cv


def sinh_xem() -> list:
    return [tong_hop_quai(), tong_hop_trum()]


if __name__ == "__main__":
    for p in sinh_xem():
        print(p)
