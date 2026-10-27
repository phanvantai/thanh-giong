#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""TRANH TRUYỆN t1–t2 + TỜ HÌNH THƯ TỊCH chương 1 — Khắc gỗ & Mực HD (luồng D2; 05 §4.11, §4.13; 06 §0; mốc M2).

Review chéo M2: t1 chưa có hình; t2 còn là pixel 256 × 192 của M0b (lệch chất khung Thư Tịch HD); thiếu `thu_tich/van_hoa.png`.

  tranh/t1_len_bo.png    1024 × 768 (256 × 192 logic ×4, ti_le 0,25) — "Lên bờ": theo tích (doi-chieu-lncq §3), Ngư Tinh mình rắn
                         nhiều chân như rết, ở hang dưới mỏm đá răng lởm chởm sát bờ, thuyền chài bị hại; Long Quân từ thủy phủ
                         trồi trên ngọn sóng (trái) đi trừ yêu.
  tranh/t2_ba_khuc.png   1024 × 768 — "Ba khúc": Long Quân trên thuyền Đông Sơn ném khối sắt nung đỏ vào miệng Ngư Tinh; thân trùm
                         đứt ba khúc (đầu | thân | đuôi, hai vệt chém), đuôi vắt lên núi (da phủ núi, nay gọi Bạch Long Vĩ).
  thu_tich/van_hoa.png   6 ô 512 × 512 (128 logic, 3 × 2, nền trong suốt) theo thứ tự assets/data/thu_tich.json (R): 0 Lạc Long Quân,
                         1 Trống đồng, 2 Chim Lạc, 3 Hồ Tây, 4 Ốc tiền, 5 trang mở đầu ("Về những truyền thuyết này").

Ngư Tinh, Long Quân, khối sắt nung, vệt chém ghép từ CHÍNH tờ của luồng D (trum/ngu_tinh.png, nhan_vat/long_quan.png, dan/sat_nung.png,
fx/chem.png) — cùng con trùm người chơi gặp. Luật: cái gì không in được bằng ván khắc gỗ lên giấy thì không đưa vào (không quầng
mềm, không chuyển sắc); bảng màu của kg_mau; pixel pha sát lõi đạn → giữ cách (kg_khung.giu_cach_dan).
Chạy: python3 tools/sinh_hinh/kgd_tranh.py   (tat_ca.py --chi=D2 gọi `sinh`). Xem thử: tools/out/kgd_tranh_*.png (100% + 33%).
Tất định.
"""
from __future__ import annotations

import json
import math
import os
import random
import sys

import numpy as np
from PIL import Image

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import chung  # noqa: E402
import kg_khung as KK  # noqa: E402
import kgd_canh as C  # noqa: E402
import kgd_dao_cu as D  # noqa: E402
import kgd_man as M  # noqa: E402
from kg_hinh import Hinh  # noqa: E402
from kg_khac import Bien, Tranh, khoi_tron, muot, nhieu_muot, run, tron, xoan  # noqa: E402
from kg_mau import CHAM, CHAM_NHAT, CHAM_SANG, GIAY, GIAY_TOI, LUC, MUC, NGHE, SON, SON_NHAT, TRANG  # noqa: E402

TW, TH = 1024, 768          # tranh 256 × 192 logic ×4
VO = 512                    # ô tờ van_hoa (128 logic)
VAN_HOA = ["van_hoa_lac_long_quan", "van_hoa_trong_dong", "van_hoa_chim_lac", "van_hoa_ho_tay", "van_hoa_oc_tien", "mo_dau"]


# ---------------------------------------------------------------- mảnh ghép từ tờ của luồng D

def _khung() -> dict:
    with open(chung.FILE_KHUNG, encoding="utf-8") as f:
        return json.load(f)


def _manh_ngu_tinh():
    k = _khung().get("trum/ngu_tinh.png")
    p = os.path.join(chung.DIR_ASSETS, "trum/ngu_tinh.png")
    if not k or not os.path.exists(p):
        return None
    sh = Image.open(p).convert("RGBA")

    def manh(ten):
        e = k["manh"][ten]
        w, h = e["khung"]
        return sh.crop((e["x"], e["y"], e["x"] + w, e["y"] + h)), e["tam"]
    return manh


def _khung_to(rel: str, i: int) -> tuple[Image.Image, dict]:
    e = _khung()[rel]
    w, h = e.get("khung_px", e["khung"])
    cot = e.get("cot", 1)
    im = Image.open(os.path.join(chung.DIR_ASSETS, rel)).convert("RGBA")
    x, y = (i % cot) * w, (i // cot) * h
    return im.crop((x, y, x + w, y + h)), e


def _dan(tr, im: Image.Image, x, y, goc_deg=0.0, ti=1.0, tam=None, lat=False):
    """Dán mảnh RGBA lên lớp `tr` (img + a) — tâm mảnh `tam` (px mảnh) tới (x, y)."""
    if lat:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
        if tam is not None:
            tam = (im.width - tam[0], tam[1])
    M._dan_manh(tr.img, tr.a, im, x, y, goc_deg, ti, tam if tam is not None else (im.width / 2, im.height / 2))


def _duong(pts, n=8):
    S = muot(pts, n)
    L = [0.0]
    for a, b in zip(S, S[1:]):
        L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))

    def tai(d):
        d = max(0.0, min(d, L[-1]))
        for i in range(1, len(L)):
            if L[i] >= d:
                t = (d - L[i - 1]) / max(1e-6, L[i] - L[i - 1])
                a, b = S[i - 1], S[i]
                return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        a, b = S[-2], S[-1]
        return b[0], b[1], math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    return tai, L[-1]


def ngu_tinh(tr, pts, ti, dau="dau_he", khuc: tuple[float, ...] = (), ho=26.0, pha="", lat_dau=False,
             goc_dau: float | None = None) -> list[tuple[float, float, float]]:
    """Ghép Ngư Tinh dọc đường `pts` (đuôi → đầu). `khuc` = tỉ lệ dọc thân (0..1) chỗ ĐỨT (ba khúc), mỗi chỗ chừa `ho` px.
    Trả vị trí (x, y, góc) các chỗ đứt (để in vệt chém)."""
    manh = _manh_ngu_tinh()
    if manh is None:
        return []
    tai, tong = _duong(pts)
    duoi, tduoi = manh("duoi" + pha)
    x, y, g = tai(14 * ti / 0.6)
    _dan(tr, duoi, x, y, -g + 180, ti * 0.92, tduoi)
    dut = sorted(khuc)
    cho_dut = [tong * k for k in dut]
    buoc = 44 * ti / 0.6
    d = 52 * ti / 0.6
    i = 0
    out = []
    while d < tong - 64 * ti / 0.6:
        if cho_dut and d >= cho_dut[0] - ho / 2:
            x, y, g = tai(cho_dut[0])
            out.append((x, y, g))
            d = cho_dut.pop(0) + ho
            continue
        x, y, g = tai(d)
        im, tm = manh(("dot_a" if i % 2 == 0 else "dot_b") + pha)
        _dan(tr, im, x, y, -g, ti * (0.8 + 0.2 * d / tong), tm)
        d += buoc
        i += 1
    x, y, g = tai(tong)
    im, td = manh(dau + pha)
    _dan(tr, im, x, y, -g * 0.5 if goc_dau is None else goc_dau, ti * 1.15, td, lat=lat_dau)
    return out


def long_quan(tr, x, y, ti, i=0, lat=False):
    im, e = _khung_to("nhan_vat/long_quan.png", i)
    _dan(tr, im, x, y, 0.0, ti, tuple(e["chan"]), lat=lat)


# ---------------------------------------------------------------- cảnh chung

def _bien(tr, y_mat: float, seed: int, a=0.94, bot=True):
    """Biển chàm khắc hoa văn sóng Đông Sơn từ đường mặt nước y_mat (lượn) xuống đáy tờ; dải bọt giấy đục mép."""
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    nn = nhieu_muot(h, w, 40, seed) - 0.5
    m = (yy > y_mat + nn * 26).astype(np.float32)
    duc = C.hoa_van_song(tr, seed + 1, 92.0, 34.0, vong_day=True)
    C.in_vung(tr, m * (1 - duc * 0.8), CHAM, a, van=0.3)
    if bot:
        b = ((yy > y_mat + nn * 26 - 4) & (yy < y_mat + nn * 26 + 7)).astype(np.float32)
        tr.phu(b, 0, 0, TRANG, 0.9)
    return m


def _song_truoc(tr, y0: float, seed: int, a=0.97):
    """Lớp sóng tiền cảnh (đè chân thân trùm / mạn thuyền): chàm đặc + hoa văn đục giấy + mép bọt răng cưa."""
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    xx = np.arange(w, dtype=np.float32)[None, :] * np.ones((h, 1), np.float32)
    nn = nhieu_muot(h, w, 30, seed) - 0.5
    mep = y0 + 14 * np.sin(xx / 55.0 + seed) + nn * 18
    m = (yy > mep).astype(np.float32)
    duc = C.hoa_van_song(tr, seed + 3, 80.0, 30.0, vong_day=True)
    tr.phu(m * (1 - duc * 0.85), 0, 0, CHAM, a)
    tr.phu(m * duc * 0.85, 0, 0, GIAY, 0.9)
    bot = ((yy > mep - 3) & (yy < mep + 9)).astype(np.float32)
    tr.phu(bot, 0, 0, TRANG, 0.95)


def _nui(tr, pts, seed, mau=GIAY_TOI, gach=True, a=1.0):
    """Núi / mỏm đá khắc: mảng giấy ố viền mực sần, vân đục trắng dọc sườn, gạch bóng phía phải."""
    P = run(muot(pts, 2, kin=True), 2.6, 9, seed)
    xs, ys = [p[0] for p in P], [p[1] for p in P]
    bb = (min(xs) - 12, min(ys) - 12, max(xs) + 12, max(ys) + 12)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(P), bb)
    tr.phu(m, x0, y0, mau, a, mep=0.3)
    tr.muc(lambda v: v.duong(P + [P[0]], 4.2), bb, a=0.95)
    if gach:
        cx = (min(xs) + max(xs)) / 2
        tr.gach(lambda v: v.poly([p for p in P if p[0] >= cx - 20] or P), bb, goc=-0.785, khoang=9, day=2.0, a=0.55)
    return P


# ---------------------------------------------------------------- t1 Lên bờ

def t1_len_bo() -> np.ndarray:
    rnd = random.Random(101)
    tr = Tranh(TW, TH, ss=2, seed=1101, giay=GIAY, toi_mep=0.12)
    # trời: mặt trống mặt trời mờ (bản nghệ loãng) + mây cuộn khắc
    D.mat_trong(tr, 170, 150, 92, sang=0.25, quang=False)
    for (cx, cy, s) in ((420, 110, 1.0), (600, 70, 0.8)):
        tr.muc(lambda v, cx=cx, cy=cy, s=s: v.net(xoan(cx, cy, 26 * s, 1.6, 40), 4.0 * s, 1.0), (cx - 60, cy - 60, cx + 60, cy + 60), a=0.6)
        tr.muc(lambda v, cx=cx, cy=cy, s=s: v.duong([(cx + 10, cy + 22 * s), (cx + 130 * s, cy + 18 * s)], 3.0), (cx - 10, cy - 10, cx + 150, cy + 40), a=0.5)
    # núi xa mờ trên chân trời
    tr.muc(lambda v: v.poly([(0, 330), (90, 296), (170, 318), (240, 288), (330, 326), (330, 340), (0, 340)]), (0, 280, 340, 345), a=0.35)
    # biển
    _bien(tr, 336, 1102)
    # MỎM ĐÁ răng lởm chởm sát bờ (phải) + hang tối dưới chân
    rock = [(560, 768), (585, 600), (610, 520), (596, 470), (640, 420), (628, 360), (690, 300), (676, 250), (740, 196), (760, 120),
            (800, 168), (830, 110), (856, 176), (900, 150), (930, 236), (980, 210), (1024, 260), (1024, 768)]
    _nui(tr, rock, 1103)
    # vân sườn đục trắng
    for i in range(9):
        x = 640 + i * 42
        y = 230 + (i % 3) * 30
        tr.sang(lambda v, x=x, y=y: v.net([(x, y), (x - 26, y + 120 + rnd.uniform(0, 60))], 2.4, 0.6), (x - 60, y - 10, x + 20, y + 220), a=0.8)
    cave = run(muot([(640, 640), (660, 560), (720, 520), (800, 530), (850, 590), (860, 680), (640, 690)], 3, kin=True), 2.2, 8, 7)
    tr.muc(lambda v: v.poly(cave), (620, 500, 880, 700), a=1.0)
    # răng đá thõng xuống miệng hang
    tr.muc(lambda v: [v.poly([(x, 528 + (x % 3) * 4), (x + 14, 530), (x + 7, 570 + (x % 5) * 6)]) for x in range(668, 836, 22)],
           (650, 510, 860, 610), a=1.0)
    # Ngư Tinh trườn ra khỏi hang: đuôi trong hang, thân uốn chữ S trên mặt nước, đầu hé ngẩng về phía làng chài (trái)
    lop = Tranh(TW, TH, ss=2, seed=1104, giay=None, toi_mep=0.0)
    ngu_tinh(lop, [(780, 610), (700, 600), (610, 560), (520, 520), (450, 548), (380, 520), (330, 440), (360, 380)], 0.72, dau="dau_he")
    al = lop.a[..., None]
    tr.img = tr.img * (1 - al) + lop.img * al
    # thuyền chài bị hại: thuyền Đông Sơn chổng mũi giữa biển, sau thân trùm (trước mỏm đá)
    M.thuyen_dong_son(tr, 515, 420, 2.1, lat=True, dai=0.8, buom=True, nguoi=False, bong=False, seed=11, goc=-0.38)
    # Long Quân trồi trên ngọn sóng từ thủy phủ (trái dưới)
    tr.muc(lambda v: v.poly(muot([(40, 768), (60, 690), (110, 650), (170, 646), (210, 676), (190, 700), (160, 690), (150, 720),
                                  (200, 768)], 4, kin=True)), (20, 620, 230, 768), a=1.0)
    tr.sang(lambda v: v.net(xoan(165, 680, 22, 1.4, 30, goc=0.4), 3.4, 1.0), (120, 640, 210, 720), mau=TRANG, a=1.0)
    for i in range(5):
        tr.sang(lambda v, i=i: v.net([(70 + i * 22, 690 + i * 6), (96 + i * 22, 668 + i * 4), (110 + i * 24, 676 + i * 4)], 2.6, 0.6),
                (50, 640, 240, 740), mau=GIAY, a=0.9)
    lq = Tranh(TW, TH, ss=2, seed=1105, giay=None, toi_mep=0.0)
    long_quan(lq, 128, 664, 0.95, i=0)
    al = lq.a[..., None]
    tr.img = tr.img * (1 - al) + lq.img * al
    # sóng tiền cảnh đè chân thân
    _song_truoc(tr, 676, 1106)
    return tr.rgba()


# ---------------------------------------------------------------- t2 Ba khúc

def t2_ba_khuc() -> np.ndarray:
    tr = Tranh(TW, TH, ss=2, seed=1201, giay=GIAY, toi_mep=0.12)
    # trời chiều: dải son nhạt in ngang (bản son loãng) + mặt trời trống
    D.mat_trong(tr, 860, 120, 70, sang=0.35, quang=False)
    for (cx, cy, s) in ((300, 120, 1.0), (520, 80, 0.8), (640, 170, 0.7)):     # mây cuộn khắc (không dải màu phẳng)
        tr.muc(lambda v, cx=cx, cy=cy, s=s: v.net(xoan(cx, cy, 26 * s, 1.6, 40), 4.0 * s, 1.0), (cx - 60, cy - 60, cx + 60, cy + 60), a=0.6)
        tr.muc(lambda v, cx=cx, cy=cy, s=s: v.duong([(cx + 10, cy + 22 * s), (cx + 140 * s, cy + 18 * s)], 3.0), (cx - 10, cy - 10, cx + 160, cy + 40), a=0.5)
    # NÚI phải (da Ngư Tinh phủ lên núi — Bạch Long Vĩ)
    nui = [(600, 420), (660, 330), (700, 300), (760, 250), (810, 270), (860, 220), (930, 280), (1024, 300), (1024, 440), (600, 440)]
    _nui(tr, nui, 1202, mau=GIAY_TOI)
    _bien(tr, 410, 1203)
    lop = Tranh(TW, TH, ss=2, seed=1204, giay=None, toi_mep=0.0)
    # đuôi + da vắt trên sườn núi → thân đứt → đầu há giữa tranh (ăn khối sắt)
    dut = ngu_tinh(lop, [(900, 300), (840, 330), (760, 380), (690, 450), (610, 520), (530, 540), (470, 500), (450, 420), (470, 350)],
                   0.7, dau="dau_ha", khuc=(0.34, 0.68), ho=78.0, lat_dau=True, goc_dau=-12.0)
    al = lop.a[..., None]
    tr.img = tr.img * (1 - al) + lop.img * al
    # hai vệt chém ở chỗ đứt: nét đục trắng thuôn vuông góc thân + chỉ son mảnh (khắc, không quầng)
    for (x, y, g) in dut:
        a = math.radians(g + 90)
        ux, uy = math.cos(a), math.sin(a)
        bb = (x - 130, y - 130, x + 130, y + 130)

        def la(r, w, dx=0.0, dy=0.0, x=x, y=y, ux=ux, uy=uy):
            """vệt hình lá (thuôn hai đầu) dài 2r, bụng rộng w, dọc hướng (ux, uy)."""
            n = 24
            tren = [(x + dx + ux * r * (2 * t / n - 1) - uy * w * math.sin(math.pi * t / n),
                     y + dy + uy * r * (2 * t / n - 1) + ux * w * math.sin(math.pi * t / n)) for t in range(n + 1)]
            duoi = [(x + dx + ux * r * (2 * t / n - 1) + uy * w * math.sin(math.pi * t / n) * 0.35,
                     y + dy + uy * r * (2 * t / n - 1) - ux * w * math.sin(math.pi * t / n) * 0.35) for t in range(n, -1, -1)]
            return tren + duoi
        tr.muc(lambda v: v.poly(la(118, 20)), bb, a=1.0)
        tr.mau(lambda v: v.poly(la(104, 12, 3, 3)), bb, SON, a=0.95, lech=(0, 0), van=0.1)
        tr.sang(lambda v: v.poly(la(96, 7)), bb, mau=TRANG, a=1.0)
    # Long Quân trên thuyền Đông Sơn (trái dưới) ném khối sắt nung đỏ
    M.thuyen_dong_son(tr, 210, 610, 3.0, lat=False, dai=0.95, buom=True, nguoi=False, bong=False, seed=12, goc=-0.05)
    lq = Tranh(TW, TH, ss=2, seed=1206, giay=None, toi_mep=0.0)
    long_quan(lq, 220, 600, 1.0, i=8)
    try:
        sn, es = _khung_to("dan/sat_nung.png", 2)
        # vệt bay: ba nét son/nghệ khắc thuôn dần từ tay tới miệng
        for j, (mau, w) in enumerate(((SON, 7.0), (NGHE, 4.0))):
            lq.mau(lambda v, w=w, j=j: v.net(muot([(262, 470 + j * 6), (320, 400), (380, 372 + j * 4)], 4), 1.0, w), (240, 340, 400, 500),
                   mau, a=0.95, lech=(0, 0), van=0.2)
        _dan(lq, sn, 368, 372, 20.0, 1.1, tuple(es["tam_bay_px"]))
    except (KeyError, OSError):
        pass
    al = lq.a[..., None]
    tr.img = tr.img * (1 - al) + lq.img * al
    _song_truoc(tr, 640, 1207)
    return tr.rgba()


# ---------------------------------------------------------------- 6 ô Thư Tịch: truyền thuyết và văn hóa

def _o_nen(tr, seed, mau=GIAY):
    """Đế tròn giấy viền mực đôi (mộc in) cho ô — hình đặt lên; ngoài vòng trong suốt."""
    c = VO / 2
    P = run(tron(c, c, 236, 236, 40), 2.0, 10, seed)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(P), (0, 0, VO, VO))
    tr.phu(m, x0, y0, mau, 1.0, mep=0.3)
    tr.nhan(m, x0, y0, GIAY_TOI, 0.25, van=1.0)
    tr.muc(lambda v: (v.duong(P + [P[0]], 7), v.vong(c, c, 216, 2.4)), (0, 0, VO, VO), a=1.0)


def o_lac_long_quan(tr):
    _o_nen(tr, 1)
    c = VO / 2
    # sóng thủy phủ dưới chân + mây cuộn (Long Quân giống rồng, ở thủy phủ)
    m = np.zeros((VO, VO), np.float32)
    yy, xx = np.mgrid[0:VO, 0:VO]
    m[(yy > 340) & ((xx - c) ** 2 + (yy - c) ** 2 < 210 ** 2)] = 1
    duc = C.hoa_van_song(tr, 31, 70.0, 28.0, vong_day=True)
    tr.phu(m * (1 - duc * 0.8), 0, 0, CHAM, 0.95)
    tr.sang(lambda v: v.net(xoan(150, 360, 24, 1.4, 30), 3.0, 0.8), (110, 320, 200, 400), mau=TRANG)
    tr.sang(lambda v: v.net(xoan(370, 372, 20, 1.4, 30, goc=2.0), 3.0, 0.8), (330, 330, 420, 410), mau=TRANG)
    for (x, y) in ((130, 150), (390, 130)):
        tr.muc(lambda v, x=x, y=y: v.net(xoan(x, y, 22, 1.5, 36), 3.4, 0.8), (x - 50, y - 50, x + 50, y + 50), a=0.75)
    lq = Tranh(VO, VO, ss=2, seed=41, giay=None, toi_mep=0.0)
    long_quan(lq, c, 372, 1.25, i=0)
    al = lq.a[..., None]
    tr.img = tr.img * (1 - al) + lq.img * al
    tr.a = np.maximum(tr.a, lq.a)


def o_trong_dong(tr):
    c = VO / 2
    D.mat_trong(tr, c, c, 232, sang=0.5, quang=False)


def o_chim_lac(tr):
    _o_nen(tr, 3)
    c = VO / 2
    D.mat_trong(tr, c, c, 200, sang=0.15, quang=False)
    tr.nhan(np.ones((VO, VO), np.float32) * (tr.a > 0.5), 0, 0, GIAY, 0.55)
    H = Hinh(Bien(c + 10, c + 6, 7.0, goc=-0.35), 0.0)
    M._chim_bay(H)
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)


def o_ho_tay(tr):
    _o_nen(tr, 4)
    c = VO / 2
    # núi xa + mặt hồ chàm + sen
    tr.muc(lambda v: v.poly([(40, 250), (120, 196), (190, 230), (260, 170), (340, 224), (420, 188), (480, 250), (480, 262), (40, 262)]),
           (30, 160, 490, 270), a=0.45)
    yy, xx = np.mgrid[0:VO, 0:VO]
    m = ((yy > 262) & ((xx - c) ** 2 + (yy - c) ** 2 < 214 ** 2)).astype(np.float32)
    duc = C.hoa_van_song(tr, 44, 80.0, 30.0, vong_day=False)
    tr.phu(m * (1 - duc * 0.75), 0, 0, CHAM, 0.92)
    rnd = random.Random(45)
    for (x, y, r) in ((150, 360, 46), (300, 330, 36), (360, 420, 50), (210, 440, 30)):
        H = Hinh(Bien(x, y, 1.0), 3.0)
        la = [(x_ * r, y_ * r * 0.45) for x_, y_ in [(-1, 0), (-0.7, -0.7), (0, -1), (0.7, -0.7), (1, 0), (0.7, 0.7), (0.08, 0.95), (0, 0.1),
                                                      (-0.08, 0.95), (-0.7, 0.7)]]
        H.phan(la, LUC, vien=3.0)
        for a in range(0, 360, 45):
            H.khac([(0, 0), (math.cos(math.radians(a)) * r * 0.85, math.sin(math.radians(a)) * r * 0.38)], 1.4)
        H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    # nụ sen son trên cuống mực
    for (x, y) in ((250, 300), (330, 380)):
        tr.muc(lambda v, x=x, y=y: v.duong([(x, y + 60), (x + 4, y)], 4), (x - 10, y - 10, x + 14, y + 70), a=1.0)
        H = Hinh(Bien(x + 4, y, 1.0), 3.0)
        H.phan(muot([(0, -40), (16, -10), (12, 8), (-12, 8), (-16, -10)], 3, kin=True), SON, vien=3.0)
        H.khac([(0, -30), (0, 4)], 2.0)
        H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    _ = rnd


def o_oc_tien(tr):
    """Ốc tiền (vỏ ốc tiền / ốc tiền — tiền tệ cổ): một vỏ lớn nhìn bụng (khe răng) + hai vỏ nhỏ xâu dây gai."""
    c = VO / 2
    tr.muc(lambda v: v.net(muot([(90, 120), (180, 160), (300, 150), (420, 110)], 6), 4, 4), (70, 90, 440, 190), a=0.9)

    def vo(x, y, s, goc):
        T = Bien(x, y, s, goc=goc)
        H = Hinh(T, 0.9)
        H.phan(muot([(0, -26), (13, -20), (17, 0), (13, 20), (0, 26), (-13, 20), (-17, 0), (-13, -20)], 3, kin=True), GIAY)
        H.phan(muot([(0, -22), (9, -17), (12, 0), (9, 17), (0, 22), (-9, 17), (-12, 0), (-9, -17)], 3, kin=True), NGHE)
        H.khoi(muot([(-1.6, -21), (1.6, -21), (2.2, 0), (1.6, 21), (-1.6, 21), (-2.2, 0)], 2, kin=True))
        for t in range(-8, 9, 2):
            H.khac([(-2.2, t * 2.3), (-5.5, t * 2.3)], 0.7)
            H.khac([(2.2, t * 2.3), (5.5, t * 2.3)], 0.7)
        H.gach([(4, -20), (14, -12), (14, 14), (4, 22)], khoang=1.4, day=0.5)
        H.in_len(tr, nen_giay=False, lech=(1.0, 0.6), lo=0.35)
    vo(c, c + 60, 7.0, 0.15)
    vo(150, 170, 2.6, -0.4)
    vo(380, 150, 2.6, 0.5)


def o_mo_dau(tr):
    """Trang mở đầu: sách chép tay mở (cột chữ Hán viết bằng nét cọ trừu tượng — không giả chữ thật), triện son góc."""
    c = VO / 2
    rnd = random.Random(61)
    for s in (-1, 1):
        P = run([(c, 110), (c + s * 210, 92), (c + s * 222, 410), (c, 430)], 1.6, 10, 61 + s)
        m, x0, y0 = tr.mat_na(lambda v, P=P: v.poly(P), (0, 0, VO, VO))
        tr.phu(m, x0, y0, GIAY, 1.0, mep=0.3)
        tr.nhan(m, x0, y0, GIAY_TOI, 0.3, van=1.0)
        tr.muc(lambda v, P=P: v.duong(P + [P[0]], 5), (0, 0, VO, VO), a=1.0)
        for k in range(5):
            x = c + s * (40 + k * 34)
            y = 136
            while y < 380:
                L = rnd.uniform(14, 26)
                tr.muc(lambda v, x=x, y=y, L=L: (v.duong([(x - 7, y), (x + 7, y + 2)], 3), v.duong([(x, y - 3), (x - 2, y + L)], 3)),
                       (x - 12, y - 8, x + 12, y + L + 6), a=0.85)
                y += L + rnd.uniform(10, 16)
    tr.muc(lambda v: v.duong([(c, 110), (c, 430)], 6), (c - 8, 100, c + 8, 440), a=1.0)
    P = run([(380, 330), (440, 326), (444, 392), (378, 396)], 1.4, 8, 66)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(P), (360, 310, 460, 410))
    tr.nhan(m, x0, y0, SON, 0.95, mep=0.6, lo=0.6, van=0.3)


O_VE = [o_lac_long_quan, o_trong_dong, o_chim_lac, o_ho_tay, o_oc_tien, o_mo_dau]


def van_hoa() -> np.ndarray:
    fr = [KK.khung(VO, VO, f, seed=500 + i) for i, f in enumerate(O_VE)]
    return KK.to(fr, 3)


# ---------------------------------------------------------------- xuất

def _giu(a: np.ndarray) -> np.ndarray:
    a = np.ascontiguousarray(a)
    KK.giu_cach_dan(a)
    return a


def sinh() -> list:
    out = []
    for rel, fn, ten in (("tranh/t1_len_bo.png", t1_len_bo, "t1"), ("tranh/t2_ba_khuc.png", t2_ba_khuc, "t2")):
        a = _giu(fn())
        chung.luu(a, rel)
        chung.dang_ky(rel, ti_le=0.25, khung=[TW, TH], khung_px=[TW, TH], cot=1, hang=1, loi="khac_go_hd",
                      ghi_chu=f"tranh truyện {ten} (05 §4.13) 256 × 192 logic ×4, Khắc gỗ & Mực HD (D2, M2); đặt trong lòng "
                              "ui/man/thu_tich.png › khung_tranh (lề 32 px). Ngư Tinh / Long Quân / sắt nung ghép từ tờ của luồng D.")
        M._luu_xem(a, f"kgd_tranh_{ten}")
        out.append((rel, a, 0.5))
    vh = _giu(van_hoa())
    chung.luu(vh, "thu_tich/van_hoa.png")
    chung.dang_ky("thu_tich/van_hoa.png", ti_le=0.25, khung=[VO, VO], khung_px=[VO, VO], cot=3, hang=2, thu_tu=VAN_HOA,
                  ghi_chu="Thư Tịch nhóm van_hoa (04 §5.1): ô 128 logic, nền trong suốt (đế tròn giấy in sẵn), thứ tự = '#n' trong "
                          "assets/data/thu_tich.json (R): 0 Lạc Long Quân, 1 Trống đồng, 2 Chim Lạc, 3 Hồ Tây, 4 Ốc tiền, 5 trang mở đầu.")
    M._luu_xem(vh, "kgd_tranh_van_hoa")
    out.append(("thu_tich/van_hoa.png", vh, 0.5))
    return out


def main() -> int:
    sinh()
    chung.ghi_khung_json()
    return 0


if __name__ == "__main__":
    sys.exit(main())
