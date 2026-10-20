#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Tờ xem thử hình HD của luồng D (chỉ để soát mắt, không phải asset) → tools/out/:

  tong_hop_kg_<nhóm>.png (+ _33.png)  mọi tờ của nhóm trên nền giấy, cỡ thật (1 px texture = 1 px máy 1080) và thu 33%
  so_sanh_bang_nhan_vat.png (+ _33)   hàng trên: mẫu đã duyệt `bao-cao/phong-cach/khac-go-muc/bang_nhan_vat.png` (cỡ thật ×4);
                                       hàng dưới: sprite thật trong godot/assets ở cùng cỡ — phải bằng hoặc hơn (06 §0)
  xem_tran_kg.png (+ _33)             một khoảnh khắc trận 1080 × 1920 ghép từ sprite thật: Long Quân + vòng chân, 6 quái,
                                       Tinh Anh (mô phỏng shader), Thuồng Luồng + rồng nước ghép chuỗi theo đường cong, đạn địch 3 cỡ
                                       trên cát và nước, lao, trúng/nổ/mực loang, báo trước gạch son — nền tạm (nền thật là của D2)
Đọc hình từ godot/assets + chung._KHUNG (chạy sau các module kg_*).
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import chung
import kg_khung as KK
from kg_khac import K, PHONG_DAM, Tranh, muot
from kg_mau import CHAM, MUC, NGHE_NHAT, SON, TRANG, hex_rgb

DIR_MAU = os.path.join(chung.DIR_GAME, "bao-cao", "phong-cach", "khac-go-muc")


def _anh(rel: str) -> np.ndarray:
    return np.asarray(Image.open(os.path.join(chung.DIR_ASSETS, rel)).convert("RGBA")).copy()


def _o(rel: str, i: int, hang: int = 0) -> np.ndarray:
    """Khung i (theo lưới khung_px/cot) của tờ rel."""
    e = chung._KHUNG[rel]
    w, h = e.get("khung_px", e["khung"])
    a = _anh(rel)
    cot = e.get("cot", 1)
    x, y = (i % cot) * w, (i // cot + hang) * h
    return a[y:y + h, x:x + w]


def _manh(rel: str, ten: str, huong: int) -> np.ndarray:
    """Ô hướng `huong` của mảnh `ten` (lưới `cot` của mảnh), đổi về K px/logic nếu tờ in ở px/logic khác (ti_le ≠ 1/K)."""
    e = chung._KHUNG[rel]
    m = e["manh"][ten]
    w, h = m["khung"]
    cot = int(m.get("cot", 16))
    a = _anh(rel)
    x, y = m["x"] + (huong % cot) * w, m["y"] + (huong // cot) * h
    o = a[y:y + h, x:x + w]
    ti = float(e.get("ti_le", 1.0 / K)) * K
    return o if abs(ti - 1.0) < 1e-3 else KK.thu_nho(o, ti)


def _chu(img: Image.Image, text: str, xy, co=26, mau=(28, 24, 20)):
    from PIL import ImageFont
    d = ImageDraw.Draw(img)
    d.text(xy, text, font=ImageFont.truetype(PHONG_DAM, co), fill=mau)


def _dat(dst: np.ndarray, src: np.ndarray, cx: float, cy: float, tam=None):
    """Đặt src sao cho điểm tam (mặc định tâm) trùng (cx, cy)."""
    h, w = src.shape[:2]
    tx, ty = tam if tam is not None else (w / 2, h / 2)
    chung.chong_pha(dst, src, int(round(cx - tx)), int(round(cy - ty)))


# ---------------------------------------------------------------- tờ tổng hợp

def tong_hop(nhom: str, muc) -> str:
    le, khe = 24, 28
    rong = max(1600, max(a.shape[1] for _, a, *_ in muc) + 2 * le)
    vi, x, y, cao = [], le, 70, 0
    for ten, a, *_ in muc:
        h, w = a.shape[:2]
        if x + w > rong - le and x > le:
            x, y, cao = le, y + cao + khe + 34, 0
        vi.append((x, y))
        x += w + khe
        cao = max(cao, h)
    H = y + cao + 34 + le
    nen = KK.nen(rong, H, "giay", seed=9)
    for (ten, a, *_), (px, py) in zip(muc, vi):
        chung.chong_pha(nen, a, px, py)
    im = Image.fromarray(nen)
    _chu(im, f"Hình HD Khắc gỗ & Mực — {nhom} (cỡ thật: 1 px texture = 1 px máy 1080; view scale 0,25)", (le, 18), 28)
    for (ten, a, *_), (px, py) in zip(muc, vi):
        _chu(im, ten, (px, py + a.shape[0] + 4), 20, (90, 76, 58))
    p = chung.luu_out(im, f"tong_hop_kg_{nhom}.png")
    im.resize((im.width // 3, im.height // 3), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    return p


# ---------------------------------------------------------------- so sánh với bảng mẫu

def so_sanh() -> str:
    mau = Image.open(os.path.join(DIR_MAU, "bang_nhan_vat.png")).convert("RGBA")
    # vùng cỡ thật (×4) trong bảng mẫu (toạ độ theo bang_nhan_vat.py): Long Quân 3 tư thế, 5 quái
    cat_mau = [(110, 660, 230, 880), (670, 660, 790, 880), (1230, 660, 1350, 880),
               (60, 1140, 230, 1320), (515, 1140, 690, 1320), (975, 1120, 1135, 1320), (1440, 1170, 1690, 1320), (1890, 1170, 2030, 1320)]
    W, H = 2000, 700
    nen = KK.nen(W, H, "cat", seed=4)
    im = Image.fromarray(nen)
    x = 30
    for b in cat_mau:
        c = mau.crop(b)
        im.alpha_composite(c, (x, 60))
        x += c.width + 20
    # hàng dưới: sprite thật (cỡ thật) — Long Quân đứng / ném / quay lưng ném, 5 quái (khung đi 0 hoặc ra đòn)
    a = np.asarray(im).copy()
    lq = "nhan_vat/long_quan.png"
    e = chung._KHUNG[lq]
    x = 30
    for i in (0, 6, 16):
        o = _o(lq, i)
        _dat(a, _anh("fx/vong_nguoi_choi.png"), x + 60, 600, chung._KHUNG["fx/vong_nguoi_choi.png"]["tam_px"])
        _dat(a, o, x + 60, 600, e["chan"])
        col = 1 if i in (6, 16) else 0      # khung ném gồng → lao cột "nem"
        hx, hy = e["neo_tay"][i]
        gx, gy = chung._KHUNG["nhan_vat/vu_khi_tay.png"]["neo_cam"][col]
        _dat(a, _o("nhan_vat/vu_khi_tay.png", col), x + 60 + (hx - e["chan"][0]), 600 + (hy - e["chan"][1]), (gx, gy))
        x += 140
    for ten, f in (("tom_binh", 0), ("cua_da", 2), ("sua_lua", 2), ("ca_kiem", 0), ("oc_muon_hon", 0)):
        rel = f"quai/c1_{ten}.png"
        q = chung._KHUNG[rel]
        o = _o(rel, f)
        w = o.shape[1]
        _dat(a, o, x + w / 2, 600, q["chan_px"])
        x += w + 20
    im = Image.fromarray(a)
    _chu(im, "Trên: bảng mẫu đã duyệt (cỡ thật ×4)  ·  Dưới: sprite thật godot/assets (cỡ thật) — Long Quân đứng / ném / quay lưng, "
             "Tôm Binh, Cua Đá giơ càng, Sứa sắp nổ, Cá Kiếm, Ốc Mượn Hồn", (30, 14), 22)
    p = chung.luu_out(im, "so_sanh_bang_nhan_vat.png")
    im.resize((im.width // 3, im.height // 3), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    return p


# ---------------------------------------------------------------- dựng thử trận

def _duong(p0, p1, p2, p3, n=200):
    out = []
    for i in range(n):
        t = i / (n - 1)
        out.append(tuple((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d for a, b, c, d in zip(p0, p1, p2, p3)))
    return out


def _vet(duong_px):
    """(hàm điểm theo quãng px dọc đường, tổng dài)."""
    L = [0.0]
    for i in range(1, len(duong_px)):
        L.append(L[-1] + math.dist(duong_px[i], duong_px[i - 1]))

    def tai(s):
        if s <= 0:
            return duong_px[0]
        for i in range(1, len(L)):
            if L[i] >= s:
                u = (s - L[i - 1]) / max(1e-6, L[i] - L[i - 1])
                return (duong_px[i - 1][0] + (duong_px[i][0] - duong_px[i - 1][0]) * u,
                        duong_px[i - 1][1] + (duong_px[i][1] - duong_px[i - 1][1]) * u)
        # nối dài đoạn cuối
        (x0, y0), (x1, y1) = duong_px[-2], duong_px[-1]
        d = math.hypot(x1 - x0, y1 - y0) or 1.0
        return (x1 + (x1 - x0) / d * (s - L[-1]), y1 + (y1 - y0) / d * (s - L[-1]))
    return tai, L[-1]


def _o_xoay(rel: str, ten: str, goc: float, k: float = 1.0) -> tuple[np.ndarray, tuple[float, float]]:
    """Ô của mảnh tờ một hướng (kieu "xoay") xoay góc `goc` (rad, chiều kim đồng hồ màn), lật dọc nếu `lat` và sang trái, phóng k.
    Trả (ảnh, điểm gốc mảnh trong ảnh) — y như ChainView._add_rot_piece."""
    m = chung._KHUNG[rel]["manh"][ten]
    w, h = m["khung"]
    tx, ty = m["tam"]
    o = _anh(rel)[m["y"]:m["y"] + h, m["x"]:m["x"] + w].copy()
    if m.get("lat") and math.cos(goc) < 0:
        o = o[::-1].copy()
        ty = h - ty
    R = int(math.ceil(max(math.hypot(tx, ty), math.hypot(w - tx, ty), math.hypot(tx, h - ty), math.hypot(w - tx, h - ty)))) + 2
    pad = np.zeros((2 * R, 2 * R, 4), np.uint8)
    pad[R - int(ty):R - int(ty) + h, R - int(tx):R - int(tx) + w] = o
    im = Image.fromarray(pad).rotate(-math.degrees(goc), resample=Image.BICUBIC)
    if abs(k - 1.0) > 1e-3:
        im = im.resize((max(1, int(2 * R * k)), max(1, int(2 * R * k))), Image.LANCZOS)
    return np.asarray(im).copy(), (im.width / 2, im.height / 2)


def _chuoi(a, rel, duong_px, khoang_px, ten_dau, ten_dot, ten_duoi, so_dot, ti=None):
    """Ghép chuỗi theo vết: đầu ở duong[0], các mảnh sau cách khoang_px theo cung (tờ một hướng: xoay theo hướng tới mảnh trước,
    như ChainView). ten_dot: tên mảnh đốt (hoặc danh sách, lặp phần tử cuối)."""
    tai, _ = _vet(duong_px)
    k0, k1 = khoang_px if isinstance(khoang_px, tuple) else (khoang_px, khoang_px)
    diem = [tai(0.0 if i == 0 else k0 + (i - 1) * k1) for i in range(so_dot + 2)]
    dot = [ten_dot] * so_dot if isinstance(ten_dot, str) else [ten_dot[min(i, len(ten_dot) - 1)] for i in range(so_dot)]
    ten = [ten_dau] + dot + [ten_duoi]
    xoay = chung._KHUNG[rel].get("kieu") == "xoay"
    for i in range(len(diem) - 1, -1, -1):
        p = diem[i]
        q = diem[i - 1] if i > 0 else (2 * diem[0][0] - diem[1][0], 2 * diem[0][1] - diem[1][1])
        g = math.atan2(q[1] - p[1], q[0] - p[0])
        if xoay:
            o, tam = _o_xoay(rel, ten[i], g, ti[i] if ti else 1.0)
            _dat(a, o, p[0], p[1], tam)
        else:
            _dat(a, _manh(rel, ten[i], int(round(g / (math.tau / 16))) % 16), p[0], p[1])


def _rong(a, duong_px, t: float = 0.0, e: float = 1.0):
    """Rồng Hóa Rồng bản 3 ghép như ChainView._add_dragon_path: đầu ở duong[0] (px, 4 px/logic), mảnh `chuoi_ve` theo quãng s dọc
    vết + sóng chữ S (`song`) ở thời điểm t, mây Đông Sơn `may`; e = hệ số phóng (bật ra lúc kích hoạt)."""
    rel = "nhan_vat/rong_nuoc.png"
    meta = chung._KHUNG[rel]
    tai, _ = _vet(duong_px)
    sg = meta["song"]
    A, lam, f, s0, s1 = sg["bien_do"] * e, sg["buoc_song"] * e, sg["tan_so"], sg["tu_s"] * e, sg["du_s"] * e

    def ss(x):
        u = min(1.0, max(0.0, (x - s0) / max(1e-6, s1 - s0)))
        return u * u * (3 - 2 * u)

    def than(s):   # s logic
        p = tai(s * K)
        q0, q1 = tai((s - 2) * K), tai((s + 2) * K)
        tx, ty = q0[0] - q1[0], q0[1] - q1[1]
        d = math.hypot(tx, ty) or 1.0
        nx, ny = ty / d, -tx / d          # = Vector2.orthogonal() của Godot
        o = A * ss(s) * math.sin(math.tau * (s / lam - f * t)) * K
        return (p[0] + nx * o, p[1] + ny * o), (tx / d, ty / d)

    def dat(ten, at, d, kk=e):
        o, tam = _o_xoay(rel, ten, math.atan2(d[1], d[0]), kk)
        _dat(a, o, at[0], at[1], tam)

    mui = meta["mui_duoi_s"]

    def may(lon):
        for m in meta["may"]:
            if (m["s"] >= mui * 0.5) == lon:
                s = m["s"] * e
                (x, y), (tx, ty) = than(s)
                o = m["o"] * e * K
                dat(m["manh"], (x + ty * o, y - tx * o), (tx, ty))
    # dải thân liền uốn theo vết: cắt lát 8 px (chồng 2 px), mỗi lát xoay theo tiếp tuyến tại quãng của nó (ChainView dùng lưới tam giác)
    td = meta["than_dai"]
    m = meta["manh"][td["manh"]]
    w, h = m["khung"]
    tx, ty = m["tam"]
    dai = _anh(rel)[m["y"]:m["y"] + h, m["x"]:m["x"] + w]
    s = td["s_cuoi"]
    while s >= td["s_dau"] - 0.01:
        xc = tx - s * K
        x0, x1 = int(max(0, xc - 4)), int(min(w, xc + 4))
        if x1 > x0:
            sl = dai[:, x0:x1].copy()
            se = s * e
            p0, _ = than(se - 1.5)
            p1, _ = than(se + 1.5)
            g = math.atan2(p0[1] - p1[1], p0[0] - p1[0])
            R = int(math.hypot(max(xc - x0, x1 - xc), max(ty, h - ty))) + 2
            pad = np.zeros((2 * R, 2 * R, 4), np.uint8)
            pad[R - int(ty):R - int(ty) + h, R - int(xc - x0):R - int(xc - x0) + (x1 - x0)] = sl
            im = Image.fromarray(pad).rotate(-math.degrees(g), resample=Image.BICUBIC)
            if abs(e - 1.0) > 1e-3:
                im = im.resize((int(2 * R * e), int(2 * R * e)), Image.LANCZOS)
            at, _ = than(se)
            _dat(a, np.asarray(im), at[0], at[1], (im.width / 2, im.height / 2))
        s -= 1.5
    may(True)
    may(False)
    at, _ = than(0.0)
    b, _ = than(6.0 * e)
    dat("dau_ngam", at, (at[0] - b[0], at[1] - b[1]))


# Tham số khớp godot/shaders/tinh_anh.gdshader (đổi một bên thì đổi cả hai).
TA_KHE, TA_VIEN, TA_TOI_THIEU, TA_MUC = 6.5, 5.0, 0.6, 2.5
TA_LECH = (2.0, 1.0)
TA_LOD, TA_NGUONG = 3, 0.62
TA_HUONG, TA_BUOC, TA_SO_BK = 16, 1.5, 10
TA_NOI = 18


def _mip(al: np.ndarray, lod: int) -> np.ndarray:
    """Mip mức lod của kênh alpha (trung bình khối 2 × 2 lặp lại — như Image.generate_mipmaps)."""
    a = al
    for _ in range(lod):
        h, w = a.shape
        h2, w2 = max(1, h // 2), max(1, w // 2)
        a = a[:h2 * 2, :w2 * 2].reshape(h2, 2, w2, 2).mean(axis=(1, 3))
    return a


def _song_tuyen(a: np.ndarray, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """Lấy mẫu song tuyến (kẹp mép) tại toạ độ texel của mức (tâm texel ở i + 0,5)."""
    h, w = a.shape
    x, y = x - 0.5, y - 0.5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0

    def g(yy, xx):
        return a[np.clip(yy, 0, h - 1), np.clip(xx, 0, w - 1)]
    return (g(y0, x0) * (1 - fx) * (1 - fy) + g(y0, x0 + 1) * fx * (1 - fy)
            + g(y0 + 1, x0) * (1 - fx) * fy + g(y0 + 1, x0 + 1) * fx * fy)


def _tinh_anh(o: np.ndarray, nhip: float = 1.0) -> np.ndarray:
    """Mô phỏng tinh_anh.gdshader trên CPU (cùng thuật toán lấy mẫu): hình → khe trắng điệp → viền son lệch bản → nét mực,
    đo từ hình bóng làm mịn (mip TA_LOD > TA_NGUONG — nét mảnh như râu, chân không có viền). Trả ảnh nới TA_NOI px mỗi phía."""
    al = o[:, :, 3].astype(np.float64) / 255.0
    H, W = al.shape
    mip = _mip(al, TA_LOD)
    s = 2 ** TA_LOD

    def mo(x, y):
        x, y = np.floor(x), np.floor(y)
        trong = (x >= 0) & (y >= 0) & (x < W) & (y < H)
        return trong & (_song_tuyen(mip, (x + 0.5) / s, (y + 0.5) / s) > TA_NGUONG)

    def kc(X, Y):
        d = np.where(mo(X, Y), 0.0, 99.0)
        for j in range(1, TA_SO_BK + 1):
            r = j * TA_BUOC
            thay = np.zeros(X.shape, bool)
            for i in range(TA_HUONG):
                a = i * math.tau / TA_HUONG
                thay |= mo(X + math.cos(a) * r, Y + math.sin(a) * r)
            d[thay & (d > 98)] = r
        return d
    n = TA_NOI
    Y, X = np.mgrid[-n:H + n, -n:W + n].astype(np.float64)
    d = kc(X, Y)
    ds = kc(X - TA_LECH[0], Y - TA_LECH[1])
    gx, gy = np.floor(X / 6.0), np.floor(Y / 6.0)
    san = 0.8 + 0.4 * np.mod(np.sin(gx * 12.9898 + gy * 78.233) * 43758.5453, 1.0)
    r_son = TA_KHE + TA_VIEN * (TA_TOI_THIEU + (1 - TA_TOI_THIEU) * nhip) * san
    out = np.zeros(X.shape + (4,), np.uint8)
    out[np.minimum(d, ds) < r_son + TA_MUC] = hex_rgb(MUC) + (255,)
    out[ds < r_son] = hex_rgb(SON) + (255,)
    out[d < TA_KHE] = hex_rgb(TRANG) + (255,)
    chung.chong_pha(out, o, n, n)
    return out


def xem_rong() -> str:
    """Tờ soát rồng Hóa Rồng bản 3 (chơi thử lượt 2: "rồng 3–4 ô, thua mockup_trum ở 33%"): trái = mockup_trum (cùng 4 px/logic),
    phải = rồng thật ghép như ChainView._add_dragon_path theo 4 vết (lướt ngang, lướt lên, cong, quẹo gắt) ở các pha sóng khác nhau,
    Long Quân + đầu Thuồng Luồng đứng cạnh để so cỡ, khung 1 ô = 16 logic; kèm _33."""
    mau = Image.open(os.path.join(DIR_MAU, "mockup_trum.png")).convert("RGBA")
    c = np.asarray(mau.crop((150, 930, 730, 1700)))
    W, H = 1960, 1100
    a = KK.nen(W, H, "cham", seed=6)
    chung.chong_pha(a, c, 10, 40)
    for (p0, p1, p2, p3), t in ((((1450, 170), (1100, 170), (900, 170), (640, 170)), 0.0),
                                (((760, 420), (760, 640), (760, 860), (760, 1100)), 0.3),
                                (((1100, 420), (1000, 700), (1150, 850), (1000, 1100)), 0.55),
                                (((1600, 420), (1350, 560), (1500, 980), (1880, 860)), 0.8)):
        _rong(a, _duong(p0, p1, p2, p3), t)
    lq = _o("nhan_vat/long_quan.png", 0)
    _dat(a, lq, 1800, 1050)
    tl, tam = _o_xoay("trum/thuong_luong.png", "dau_ha", math.pi)
    _dat(a, tl, 1780, 300, tam)
    im = Image.fromarray(a)
    _chu(im, "Trái: mockup_trum (4 px/logic)  ·  Phải: rồng thật bản 3 theo vết lướt + sóng chữ S (4 vết, 4 pha)  ·  Long Quân, đầu Thuồng Luồng so cỡ",
         (16, 8), 22, (250, 244, 228))
    p = chung.luu_out(im, "xem_rong_kg.png")
    im.resize((W // 3, H // 3), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    return p


def xem_tinh_anh() -> str:
    """Tờ soát Tinh Anh (review 19/10): mỗi quái chương 1 — thường / Tinh Anh trên cát / Tinh Anh trên gạch son / thường trên
    gạch son, cỡ thật và _33. Cùng thuật toán + hằng số với shaders/tinh_anh.gdshader (test_hinh_kg so hằng); ảnh GPU thật chụp trên
    Pixel 3 (godot/tools/pixel3.sh choi --canh=tinh_anh --anh=...), không mở cửa sổ Godot trên Mac."""
    ds = [("tom_binh", 0), ("tom_binh", 2), ("cua_da", 2), ("ca_kiem", 0), ("ca_kiem", 2), ("sua_lua", 0), ("oc_muon_hon", 0), ("oc_con", 0)]
    mau = [(_o(f"quai/c1_{t}.png", f), _tinh_anh(_o(f"quai/c1_{t}.png", f))) for t, f in ds]
    W = sum(b.shape[1] for _, b in mau) + 12 * (len(mau) + 1)
    hh = max(b.shape[0] for _, b in mau) + 8
    H = 4 * hh + 20
    a = KK.nen(W, H, "cat", seed=4)
    gach = _anh("fx/gach_son.png")
    lat = np.tile(gach, (H // gach.shape[0] + 1, W // gach.shape[1] + 1, 1))[:H, :W].copy()
    lat[:2 * hh + 10] = 0
    lat[:, :, 3] = (lat[:, :, 3].astype(np.float32) * 0.8).astype(np.uint8)
    chung.chong_pha(a, lat, 0, 0)
    x = 12
    for o, t in mau:
        for hang, anh, lech in ((0, o, TA_NOI), (1, t, 0), (2, t, 0), (3, o, TA_NOI)):
            chung.chong_pha(a, anh, x + lech, 10 + hang * hh + lech)
        x += t.shape[1] + 12
    im = Image.fromarray(a)
    p = chung.luu_out(im, "xem_tinh_anh_cpu.png")
    im.resize((im.width // 3, im.height // 3), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    return p


def xem_tran() -> str:
    W, H = 1080, 1920
    tr = Tranh(W, H, ss=2, seed=12, giay="#EEE3C8", toi_mep=0.12)
    # nền tạm: biển chàm phía trên (đường bờ cong), cát phía dưới, bọt bờ
    bo = [(0, 780), (300, 700), (620, 760), (1080, 600), (1080, 0), (0, 0)]
    m, x0, y0 = tr.mat_na(lambda v: v.poly(muot(bo, 8, kin=False) + [(1080, 0), (0, 0)]), (0, 0, W, H))
    tr.nhan(m, x0, y0, CHAM, 0.9, van=0.3)
    m2 = 1 - m
    tr.nhan(m2, 0, 0, NGHE_NHAT, 0.45, van=0.4)
    tr.muc(lambda v: v.duong(muot(bo[:4], 8), 14), (0, 0, W, H), a=0.9)
    tr.sang(lambda v: v.duong(muot(bo[:4], 8), 7), (0, 0, W, H), mau=TRANG)
    a = tr.rgba()
    # Thuồng Luồng trong nước + rồng nước lao tới
    tl = [(p[0], p[1]) for p in _duong((760, 330), (520, 140), (300, 520), (80, 300))]
    _chuoi(a, "trum/thuong_luong.png", tl, (12 * K, 9 * K), "dau_ha", "dot", "duoi", 7)
    rg = [(p[0], p[1]) for p in _duong((640, 560), (720, 760), (980, 700), (1000, 1100))]
    _rong(a, rg, 0.2)
    # báo trước làn húc Cá Kiếm (gạch son lát + viền nét đứt)
    gach = _anh("fx/gach_son.png")
    lan = Image.new("L", (W, H), 0)
    ImageDraw.Draw(lan).polygon([(820, 940), (880, 960), (700, 1420), (640, 1400)], fill=255)
    lan = np.asarray(lan) > 0
    lop = np.zeros((H, W, 4), np.uint8)
    lat = np.tile(gach, (H // 128 + 1, W // 128 + 1, 1))[:H, :W]
    lop[lan] = lat[lan]
    lop[lan, 3] = (lop[lan, 3].astype(np.float32) * 0.8).astype(np.uint8)
    chung.chong_pha(a, lop, 0, 0)
    # quái trên cát
    quai = [("tom_binh", 2, 250, 1180, False), ("tom_binh", 0, 820, 1260, True), ("cua_da", 2, 820, 1600, False),
            ("sua_lua", 0, 330, 560, False), ("ca_kiem", 2, 860, 930, True), ("oc_muon_hon", 0, 200, 1640, False),
            ("oc_con", 0, 330, 1760, False)]
    bong = _anh("fx/bong.png")
    for ten, f, x, y, lat_ in quai:
        rel = f"quai/c1_{ten}.png"
        q = chung._KHUNG[rel]
        o = _o(rel, f)
        if lat_:
            o = o[:, ::-1].copy()
        cx, cy = q["chan_px"]
        if lat_:
            cx = o.shape[1] - 1 - cx
        b = bong[4:28, 48:112].copy()
        b[:, :, 3] = (b[:, :, 3] * 0.3).astype(np.uint8)
        _dat(a, b, x, y + (16 if ten == "sua_lua" else 0))
        if ten == "tom_binh" and f == 0:
            o = _tinh_anh(o)
            cx, cy = cx + TA_NOI, cy + TA_NOI
        _dat(a, o, x, y, (cx, cy))
    # Long Quân quay lưng ném + vòng chân + lao đang bay
    lq = "nhan_vat/long_quan.png"
    e = chung._KHUNG[lq]
    px, py = 540, 1560
    vc = chung._KHUNG["fx/vong_nguoi_choi.png"]
    _dat(a, _anh("fx/vong_nguoi_choi.png"), px, py, vc["tam_px"])
    _dat(a, _o(lq, 16), px, py, e["chan"])
    hx, hy = e["neo_tay"][16]
    gx, gy = chung._KHUNG["nhan_vat/vu_khi_tay.png"]["neo_cam"][1]
    _dat(a, _o("nhan_vat/vu_khi_tay.png", 1), px + hx - e["chan"][0], py + hy - e["chan"][1], (gx, gy))
    for i, (x, y) in enumerate(((590, 1330), (630, 1180), (670, 1030))):
        _dat(a, _o("dan/lao.png", 13), x, y)
    # đạn địch: 3 cỡ × 2 loại, trên cát và trên nước
    for j, (x, y) in enumerate(((300, 1300), (380, 1250), (460, 1210), (720, 1500), (760, 1450), (900, 1380),
                                (180, 420), (250, 470), (420, 300), (600, 440), (900, 300), (980, 480))):
        rel = "dan/dan_dich_a.png" if j % 4 != 3 else "dan/dan_dich_b.png"
        _dat(a, _o(rel, (j % 3) * 2), x, y)
    # hiệu ứng: trúng, nổ, mực loang
    _dat(a, _o("fx/trung.png", 1), 820, 1225)
    _dat(a, _o("fx/trung.png", 5), 260, 1150)
    _dat(a, _o("fx/no.png", 2), 470, 1000)
    _dat(a, _o("fx/chet.png", 2), 620, 1760)
    _dat(a, _o("fx/dau_trang_thai.png", 0), 820, 1180)
    _dat(a, _o("fx/bao_truoc.png", 0), 250, 1060)
    im = Image.fromarray(a)
    p = chung.luu_out(im, "xem_tran_kg.png")
    im.resize((360, 640), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    return p


def xem_ngu_tinh() -> str:
    """Tờ soát Ngư Tinh (M2) cạnh mockup_trum ở CÙNG cỡ (1 px = 1 px máy 1080, 4 px/logic): trái = mockup_trum; giữa = khoảnh khắc trận ghép từ
    sprite thật (biển chàm + bờ cát, Ngư Tinh pha 2 há miệng + 10 đốt chân rết theo vết, rồng Hóa Rồng lao vào, 2 lò rèn, Long Quân);
    phải = ba pha (đầu khép/hé/há, đốt, đuôi) + choáng + Ác Mộng G + lò rèn 4 khung + khối sắt nung. Kèm _33 (cỡ trang store / điện thoại)."""
    rel = "trum/ngu_tinh.png"
    if rel not in chung._KHUNG:
        return ""
    mau = Image.open(os.path.join(DIR_MAU, "mockup_trum.png")).convert("RGBA")
    W, H = 1080 * 2 + 980, 1920
    a = KK.nen(W, H, "giay", seed=12)
    chung.chong_pha(a, np.asarray(mau), 0, 0)
    # cảnh giữa: biển chàm trên, cát dưới
    x0 = 1100
    bien = KK.nen(1080, 900, "cham", seed=7)
    cat = KK.nen(1080, 1020, "cat", seed=8)
    chung.chong_pha(a, bien, x0, 0)
    chung.chong_pha(a, cat, x0, 900)
    ve = chung._KHUNG[rel]
    kd = ve["khoang_dot_goi_y"]
    for lx in (x0 + 200, x0 + 880):
        lo = _o("vat_the/lo_ren.png", 1)
        _dat(a, lo, lx, 1640)
    duong = _duong((x0 + 640, 760), (x0 + 900, 560), (x0 + 300, 380), (x0 + 120, 520))
    _chuoi(a, rel, duong, (kd["dau_dot"] * K, kd["dot_dot"] * K), "dau_ha_p2", ["dot_a_p2", "dot_b_p2"] * 5, "duoi_p2", 10,
           ti=[1.0] + ve["ti_ve_dot"] + [ve["ti_ve_duoi"]])
    _rong(a, _duong((x0 + 520, 1020), (x0 + 300, 1250), (x0 + 700, 1450), (x0 + 380, 1700)), 0.3)
    _dat(a, _o("nhan_vat/long_quan.png", 0), x0 + 860, 1400)
    # bảng mảnh bên phải
    x1, y = x0 + 1100, 30
    hang = [["dau_khep", "dau_he", "dau_ha", "dau_ha_bao"], ["dau_khep_p2", "dau_ha_p2", "dau_ha_bao_p2", "dau_choang_p2"],
            ["dau_khep_p3", "dau_ha_p3", "dau_ha_bao_p3", "dau_choang_p3"]]
    vong = []    # (x, y, r px) — vòng hitbox lõi vẽ đè (review chéo M2: hình đầu phải khớp hitbox)
    hb = ve.get("ban_kinh_goi_y", {})
    for hh in hang:
        x = x1
        for ten in hh:
            o, tam = _o_xoay(rel, ten, 0.0, 0.62)
            _dat(a, o, x + 110, y + 130, tam)
            vong.append((x + 110, y + 130, hb.get("dau", 20) * K * 0.62))
            x += 235
        y += 290
    x = x1
    for ten in ("dot_a", "dot_b", "dot_a_p2", "dot_a_p3", "dot_nhay"):
        o, tam = _o_xoay(rel, ten, 0.0, 0.62)
        _dat(a, o, x + 70, y + 90, tam)
        vong.append((x + 70, y + 90, hb.get("dot", 12) * K * 0.62))
        x += 185
    y += 230
    x = x1
    for ten in ("duoi", "duoi_p2", "duoi_p3"):
        o, tam = _o_xoay(rel, ten, 0.0, 0.8)
        _dat(a, o, x + 120, y + 90, tam)
        x += 300
    y += 220
    for i in range(4):
        _dat(a, _o("vat_the/lo_ren.png", i), x1 + 110 + i * 215, y + 110)
    y += 260
    for i in range(6):
        _dat(a, _o("dan/sat_nung.png", i), x1 + 70 + i * 150, y + 60)
    im = Image.fromarray(a)
    from PIL import ImageDraw
    dv = ImageDraw.Draw(im)
    for vx, vy, vr in vong:
        dv.ellipse((vx - vr, vy - vr, vx + vr, vy + vr), outline=(0, 160, 255), width=2)
    _chu(im, "mockup_trum", (16, 1880), 26, (250, 244, 228))
    _chu(im, "sprite thật (cùng cỡ): Ngư Tinh pha 2 + rồng + lò rèn", (x0 + 16, 1880), 26, (28, 24, 20))
    _chu(im, "khép · há · báo C · choáng × pha 1/2/3 · đốt a/b/p2/p3/Ác Mộng G · đuôi · lò · sắt (×0,62; vòng xanh = hitbox lõi)", (x1, 8), 20, (28, 24, 20))
    p = chung.luu_out(im, "xem_ngu_tinh_kg.png")
    im.resize((W // 3, H // 3), Image.LANCZOS).save(p.replace(".png", "_33.png"))
    return p


def sinh(nhom_muc: dict) -> list[str]:
    out = [tong_hop(n, m) for n, m in nhom_muc.items()]
    out.append(so_sanh())
    out.append(xem_tran())
    out.append(xem_tinh_anh())
    out.append(xem_rong())
    out.append(xem_ngu_tinh())
    return out
