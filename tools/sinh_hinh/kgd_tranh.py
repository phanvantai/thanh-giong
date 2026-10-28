#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""TRANH TRUYỆN t1–t4 + TỜ HÌNH THƯ TỊCH chương 1 — Khắc gỗ & Mực HD (luồng D2; 05 §4.11, §4.13; 06 §0; mốc M2).

Review chéo M2: t1 chưa có hình; t2 còn là pixel 256 × 192 của M0b (lệch chất khung Thư Tịch HD); thiếu `thu_tich/van_hoa.png`.

  tranh/t1_len_bo.png    1024 × 768 (256 × 192 logic ×4, ti_le 0,25) — "Lên bờ": theo tích (doi-chieu-lncq §3), Ngư Tinh mình rắn
                         nhiều chân như rết, ở hang dưới mỏm đá răng lởm chởm sát bờ, thuyền chài bị hại; Long Quân từ thủy phủ
                         trồi trên ngọn sóng (trái) đi trừ yêu.
  tranh/t2_ba_khuc.png   1024 × 768 — "Ba khúc": Long Quân trên thuyền Đông Sơn ném khối sắt nung đỏ vào miệng Ngư Tinh; thân trùm
                         đứt ba khúc (đầu | thân | đuôi, hai vệt chém), đuôi vắt lên núi (da phủ núi, nay gọi Bạch Long Vĩ).
  tranh/t3_hang_cao.png  1024 × 768 — "Hang cáo" (story 005): đêm Long Biên dưới trăng; Hồ Tinh hóa người áo trắng (áo lông chim)
                         thổi khèn dẫn trai gái về hang đá — bóng nó trên đường là con cáo chín đuôi; mắt yêu + lửa cáo trong hang;
                         Long Quân trồi trên sóng sông (phải dưới).
  tranh/t4_dam_xac_cao.png 1024 × 768 — "Đầm Xác Cáo": quân thủy phủ (thuyền Đông Sơn) cưỡi sóng dâng nước phá hang, vách đá đổ;
                         Hồ Tinh chìm giữa xoáy, đuôi tắt lửa; bờ xa có đền trấn yêu (nhà sàn Đông Sơn, cột chim Lạc), mặt trời mọc.
  thu_tich/van_hoa.png   6 ô 512 × 512 (128 logic, 3 × 2, nền trong suốt) theo thứ tự assets/data/thu_tich.json (R): 0 Lạc Long Quân,
                         1 Trống đồng, 2 Chim Lạc, 3 Hồ Tây, 4 Ốc tiền, 5 trang mở đầu ("Về những truyền thuyết này").

Ngư Tinh, Long Quân, khối sắt nung, vệt chém ghép từ CHÍNH tờ của luồng D (trum/ngu_tinh.png, nhan_vat/long_quan.png, dan/sat_nung.png,
fx/chem.png) — cùng con trùm người chơi gặp. Luật: cái gì không in được bằng ván khắc gỗ lên giấy thì không đưa vào (không quầng
mềm, không chuyển sắc); bảng màu của kg_mau; pixel pha sát lõi đạn → giữ cách (kg_khung.giu_cach_dan).
Chạy: python3 tools/sinh_hinh/kgd_tranh.py [--chi=t3,t4]   (tat_ca.py --chi=D2 gọi `sinh`). Xem thử: tools/out/kgd_tranh_*.png (100% + 33%).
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
from kg_mau import CHAM, CHAM_NHAT, CHAM_SANG, GIAY, GIAY_TOI, LUC, MUC, NGHE, NGHE_NHAT, SON, SON_NHAT, TRANG  # noqa: E402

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


# ---------------------------------------------------------------- t3 Hang cáo, t4 Đầm Xác Cáo (chương 2, story 005)
# Hồ Tinh ghép từ CHÍNH tờ trum/ho_tinh.png (thân cáo già, 9 đuôi × 3 đốt, chóp lửa cáo, dáng người áo lông chim trắng) — cùng con trùm
# người chơi gặp. 06 §4 mục 6: cáo già hoang trong hang đá, không mặt nạ / trang sức / áo lụa, không mái cong Hoa-Nhật, không chữ Hán.
# Kiến trúc duy nhất: nhà sàn mái yên ngựa Đông Sơn (kgd_man.nha_san). Đêm in bằng chàm + mực NHÂN lên giấy (không chuyển sắc mềm).

def _manh_ho_tinh():
    k = _khung().get("trum/ho_tinh.png")
    p = os.path.join(chung.DIR_ASSETS, "trum/ho_tinh.png")
    if not k or not os.path.exists(p):
        return None
    sh = Image.open(p).convert("RGBA")

    def manh(ten):
        e = k["manh"][ten]
        w, h = e["khung"]
        return sh.crop((e["x"], e["y"], e["x"] + w, e["y"] + h)), e["tam"]
    return manh


def _ghep(tr, lop):
    al = lop.a[..., None]
    tr.img = tr.img * (1 - al) + lop.img * al


def duoi_cao(tr, pts, ti, lua=0, tat=False):
    """Một đuôi cáo dọc đường `pts` (gốc → chóp): đốt gốc, đốt giữa, chóp lửa cáo (`lua` 0/1) hoặc chóp tắt (`tat`)."""
    manh = _manh_ho_tinh()
    if manh is None:
        return
    tai, tong = _duong(pts)
    chop = "duoi_chop" if tat else f"duoi_chop_lua_{lua}"
    # 5 mảnh chồng mép (tờ game có 3 đốt rời; tranh cần đuôi liền một khối lông)
    for j, (t, ten) in enumerate(((0.1, "duoi_goc"), (0.3, "duoi_goc"), (0.5, "duoi_giua"), (0.68, "duoi_giua"), (0.86, chop))):
        x, y, g = tai(tong * t)
        im, tm = manh(ten)
        # mảnh vẽ chóp về −x (gốc về +x): xoay để +x chỉ NGƯỢC hướng đuôi (về phía gốc)
        _dan(tr, im, x, y, -(g + 180.0), ti * (1.0 - 0.04 * j), tm)


def ho_tinh(tr, x, y, ti, tu_the="than_di_a", lat=False, duoi=9, xoe=(200.0, 330.0), dai=1.0, seed=0, tat=False, goc=0.0):
    """Hồ Tinh cáo già chín đuôi: đuôi xoè sau mông (vẽ trước), thân đè lên. (x, y) = tâm thân; xoe = khoảng góc (độ, ảnh) của đuôi
    khi thân nhìn phải (lật thì đối xứng)."""
    manh = _manh_ho_tinh()
    if manh is None:
        return
    rnd = random.Random(seed)
    sx = -1 if lat else 1
    ca, sa = math.cos(math.radians(-goc)), math.sin(math.radians(-goc))
    ox, oy = -sx * 92 * ti, -8 * ti                 # gốc đuôi trên mông (so với tâm thân), xoay theo thân
    gx, gy = x + ox * ca - oy * sa, y + ox * sa + oy * ca
    for i in range(duoi):
        a = math.radians(xoe[0] + (xoe[1] - xoe[0]) * (i + 0.5) / duoi + rnd.uniform(-4, 4))
        L = (230 + rnd.uniform(-25, 25)) * ti * dai
        ux, uy = math.cos(a) * sx, math.sin(a)
        cong = rnd.choice((-1, 1)) * 0.28
        pts = [(gx, gy), (gx + ux * L * 0.35 - uy * L * cong * 0.3, gy + uy * L * 0.35 + ux * L * cong * 0.3),
               (gx + ux * L * 0.7 - uy * L * cong * 0.15, gy + uy * L * 0.7 + ux * L * cong * 0.15), (gx + ux * L, gy + uy * L)]
        duoi_cao(tr, pts, ti, lua=i % 2, tat=tat)
    im, tm = manh(tu_the)
    _dan(tr, im, x, y, goc, ti, tm, lat=lat)


def _dem(tr, y_chan: float, seed: int, toi=0.55):
    """Trời đêm in hai bản: chàm nhân dày + mực nhân mỏng, mép chân trời lượn; sao = chấm giấy đục."""
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    nn = nhieu_muot(h, w, 50, seed) - 0.5
    m = (yy < y_chan + nn * 30).astype(np.float32)
    C.in_vung(tr, m, CHAM, 0.95, van=0.06)
    C.in_vung(tr, m, MUC, toi, van=0.08)
    rnd = random.Random(seed)
    for _ in range(46):
        x, y = rnd.uniform(0, w), rnd.uniform(10, y_chan - 60)
        r = rnd.choice((1.4, 1.8, 2.4, 3.2))
        tr.sang(lambda v, x=x, y=y, r=r: v.tron(x, y, r), (x - 6, y - 6, x + 6, y + 6), mau=GIAY, a=0.85)
    return m


def _trang(tr, cx, cy, r, seed):
    """Trăng: đĩa giấy đục khắc vòng tiếp tuyến nhạt (trống đồng in mờ), viền mực sần; mây cuộn mực vắt ngang."""
    P = run(tron(cx, cy, r, r, 36), 1.4, 8, seed)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(P), (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6))
    tr.phu(m, x0, y0, GIAY, 1.0, mep=0.3)
    tr.nhan(m, x0, y0, NGHE_NHAT, 0.35, van=1.0)
    tr.muc(lambda v: (v.duong(P + [P[0]], 3.2), v.vong(cx, cy, r * 0.72, 1.6), v.vong(cx, cy, r * 0.3, 1.4)),
           (cx - r - 8, cy - r - 8, cx + r + 8, cy + r + 8), a=0.55)
    for i in range(10):
        a = i * math.pi / 5
        tr.muc(lambda v, a=a: v.vong(cx + math.cos(a) * r * 0.51, cy + math.sin(a) * r * 0.51, r * 0.14, 1.2),
               (cx - r, cy - r, cx + r, cy + r), a=0.4)
    for (dx, dy, s) in ((-r * 1.6, r * 0.55, 1.0), (r * 0.9, r * 0.9, 0.8)):
        x, y = cx + dx, cy + dy
        tr.muc(lambda v, x=x, y=y, s=s: (v.net(xoan(x, y, 18 * s, 1.6, 36), 3.4 * s, 1.0),
                                       v.duong([(x + 8, y + 16 * s), (x + 150 * s, y + 13 * s)], 3.0)),
               (x - 40, y - 40, x + 170, y + 40), a=0.85)


def _nguoi_dan(tr, x, y, k, i, lat=False, mau=MUC):
    """Dân làng đội mũ lông chim (vũ công trên trống đồng) — bóng mực; i chẵn cầm khèn (hát ca), lẻ cầm lao."""
    H = Hinh(Bien(x, y, k, lat=lat), 0.0)
    M._nguoi_long_chim(H, i)
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)


def _bong_cao(tr, x, y, ti, lat, dai=1.6, det=0.42, a=0.85):
    """Bóng đổ của "người áo trắng" là bóng CON CÁO chín đuôi (lộ hình yêu): in mực nhân, thân nhìn theo `lat`, ép dẹt, kéo dài."""
    lop = Tranh(TW, TH, ss=1, seed=1390, giay=None, toi_mep=0.0, ket_cau=False)
    ho_tinh(lop, TW / 2, TH / 2, ti, lat=lat, xoe=(212.0, 262.0), dai=0.8, seed=7)
    al = Image.fromarray((np.clip(lop.a, 0, 1) * 255).astype(np.uint8), "L")
    bb = al.getbbox()
    if bb is None:
        return
    al = al.crop(bb)
    w, h = al.size
    al = al.resize((max(1, int(w * dai)), max(1, int(h * det))), Image.LANCZOS)
    m = np.asarray(al, np.float32) / 255.0
    # bóng kéo về phía sau lưng người (phía nhìn = trái khi lat): mép phải bóng ở chân người
    tr.nhan(m, int(x - m.shape[1]) if lat else int(x), int(y - m.shape[0] * 0.92), MUC, a, mep=0.2, lo=0.3)


def _lau(tr, x0, y0, seed):
    """Khóm lau đêm tiền cảnh: lá mực thuôn xoè + 2–3 bông lau giấy đục."""
    rnd = random.Random(seed)
    for _ in range(9):
        a = -math.pi / 2 + rnd.uniform(-0.8, 0.8)
        L = rnd.uniform(90, 160)
        x = x0 + rnd.uniform(-20, 20)
        q = (x + math.cos(a) * L, y0 + math.sin(a) * L)
        m = ((x + q[0]) / 2 + rnd.uniform(-14, 14), (y0 + q[1]) / 2)
        tr.muc(lambda v, x=x, q=q, m=m: v.net(muot([(x, y0), m, q], 4), 7.0, 0.6), (x0 - 200, y0 - 200, x0 + 200, y0 + 4), a=1.0)
    for _ in range(rnd.randint(2, 3)):
        x = x0 + rnd.uniform(-24, 24)
        hh = rnd.uniform(150, 200)
        tr.muc(lambda v, x=x, hh=hh: v.duong([(x, y0), (x + 6, y0 - hh)], 2.4), (x - 20, y0 - hh - 10, x + 20, y0 + 4), a=1.0)
        P = muot([(x + 2, y0 - hh + 6), (x - 6, y0 - hh - 16), (x + 8, y0 - hh - 46), (x + 16, y0 - hh - 14), (x + 10, y0 - hh + 6)], 3, kin=True)
        tr.sang(lambda v, P=P: v.poly(P), (x - 20, y0 - hh - 60, x + 30, y0 - hh + 12), mau=GIAY, a=0.95)
        tr.muc(lambda v, P=P: v.duong(P + [P[0]], 2.0), (x - 20, y0 - hh - 60, x + 30, y0 - hh + 12), a=0.9)


def t3_hang_cao() -> np.ndarray:
    """Hang cáo (03 §1.3, lời khóa M3): đêm Long Biên, hang đá phía tây; Hồ Tinh hóa NGƯỜI ÁO TRẮNG (áo lông chim, 03 §1.4) thổi khèn
    hát dẫn trai gái về hang — dưới trăng, bóng nó đổ trên đường là con cáo chín đuôi; trong miệng hang lửa cáo + mắt yêu son.
    Long Quân trồi trên sóng sông (phải dưới), sắp ra tay."""
    rnd = random.Random(301)
    tr = Tranh(TW, TH, ss=2, seed=1301, giay=GIAY, toi_mep=0.14)
    _dem(tr, 452, 1302)
    _trang(tr, 846, 112, 58, 1303)
    # núi xa + làng nhà sàn Đông Sơn trên gò (phải)
    tr.muc(lambda v: v.poly([(380, 452), (470, 404), (560, 430), (650, 384), (760, 420), (860, 396), (1024, 424), (1024, 470),
                             (380, 470)]), (370, 380, 1024, 472), a=0.6)
    for (x, y, k) in ((760, 470, 1.7), (900, 462, 2.0)):
        M.nha_san(tr, x, y, k=k, rong=0.9, kieu="mat_trong", bong=False, seed=int(x))
    # mặt đất đêm: giấy ố in chàm mỏng; đường đất sáng từ làng (phải) cong về hang (trái)
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    dat = (yy >= 452).astype(np.float32)
    C.in_vung(tr, dat, GIAY_TOI, 0.9, van=0.1)
    C.in_vung(tr, dat, CHAM, 0.32, van=0.1)
    duong = [(1024, 520), (860, 540), (700, 600), (560, 630), (420, 628), (330, 600)]
    tr.sang(lambda v: v.net(muot(duong + [(330, 660), (430, 676), (580, 690), (760, 650), (900, 580), (1024, 566)], 4), 1, 1),
            (300, 500, 1024, 700), mau=GIAY, a=0.0)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(muot(duong + [(330, 650), (440, 690), (600, 706), (760, 664), (900, 590), (1024, 572)],
                                               4, kin=True)), (300, 500, 1024, 720))
    tr.phu(m, x0, y0, GIAY, 0.92, mep=0.3)
    tr.muc(lambda v: [v.duong([(x, 600 + (x * 37 % 70)), (x + 22, 602 + (x * 37 % 70))], 2.0) for x in range(380, 980, 46)],
           (360, 560, 1024, 720), a=0.35)
    # NÚI ĐÁ VÔI bên trái + miệng hang
    nui = [(0, 768), (0, 150), (40, 110), (90, 132), (120, 80), (170, 104), (230, 70), (270, 120), (330, 140), (360, 210), (400, 260),
           (380, 330), (430, 400), (420, 470), (380, 560), (330, 640), (300, 768)]
    _nui(tr, nui, 1304, mau=GIAY_TOI)
    P = run(muot(nui, 2, kin=True), 2.6, 9, 1304)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(P), (0, 60, 440, 768))
    tr.nhan(m, x0, y0, CHAM, 0.45, van=0.1)
    for i in range(8):
        x = 60 + i * 40
        y = 160 + (i % 3) * 40
        tr.sang(lambda v, x=x, y=y: v.net([(x, y), (x - 20, y + 110 + rnd.uniform(0, 60))], 2.2, 0.5), (x - 50, y - 10, x + 20, y + 200),
                mau=GIAY, a=0.6)
    hang = run(muot([(150, 640), (160, 520), (210, 440), (290, 430), (340, 480), (350, 600), (320, 660), (170, 660)], 3, kin=True), 2.2, 8, 9)
    tr.muc(lambda v: v.poly(hang), (130, 410, 370, 680), a=1.0)
    tr.muc(lambda v: [v.poly([(x, 446 + (x % 3) * 4), (x + 14, 446), (x + 7, 488 + (x % 5) * 7)]) for x in range(190, 330, 24)],
           (170, 420, 350, 510), a=1.0)
    lop = Tranh(TW, TH, ss=2, seed=1305, giay=None, toi_mep=0.0)
    manh = _manh_ho_tinh()
    if manh is not None:
        for j, (x, y, ti) in enumerate(((200, 560, 0.32), (300, 540, 0.26), (245, 610, 0.24))):
            im, tm = manh(f"lua_lung_{j}")
            _dan(lop, im, x, y, 0.0, ti, tm)
    _ghep(tr, lop)
    for (x, y) in ((236, 520), (268, 522)):        # mắt yêu son trong bóng hang
        tr.sang(lambda v, x=x, y=y: v.elip(x, y, 9, 6), (x - 12, y - 10, x + 12, y + 10), mau=TRANG, a=1.0)
        tr.sang(lambda v, x=x, y=y: v.elip(x, y, 6, 4.5), (x - 10, y - 8, x + 10, y + 8), mau=SON, a=1.0)
        tr.muc(lambda v, x=x, y=y: v.elip(x + 0.5, y, 1.6, 4.2), (x - 4, y - 6, x + 4, y + 6), a=1.0)
    # bóng đổ dưới trăng (trăng phải trên → bóng về trái): người áo trắng đổ bóng CÁO chín đuôi lên đường
    nx, ny = 560, 652
    _bong_cao(tr, nx - 4, ny + 4, 0.56, lat=True, dai=1.1, det=0.62, a=0.95)
    # dân làng theo sau (bóng mực trên đường sáng), người đi đầu thổi khèn
    for j, (x, y, k) in enumerate(((672, 640, 4.6), (742, 618, 4.3), (812, 592, 4.0), (872, 566, 3.7))):
        _nguoi_dan(tr, x, y - 13 * k, k, (0, 1, 2, 0)[j], lat=True)
    # NGƯỜI ÁO TRẮNG (Hồ Tinh hóa người) dẫn đường về hang, lửa cáo thấp thoáng sau lưng
    lop = Tranh(TW, TH, ss=2, seed=1306, giay=None, toi_mep=0.0)
    if manh is not None:
        im, tm = manh("lua_lung_1")
        _dan(lop, im, nx + 26, ny - 112, 0.0, 0.72, tm, lat=True)
        im, tm = manh("nguoi_a")
        _dan(lop, im, nx, ny - 110, 0.0, 1.25, tm, lat=True)
    _ghep(tr, lop)
    # sông Hồng (phải dưới) + Long Quân trồi trên sóng nhìn về hang
    m_s = (yy > 690 + 30 * np.sin(np.arange(w, dtype=np.float32)[None, :] / 70.0)) * (np.arange(w)[None, :] > 640)
    m_s = m_s.astype(np.float32)
    duc = C.hoa_van_song(tr, 1307, 80.0, 30.0, vong_day=True)
    C.in_vung(tr, m_s * (1 - duc * 0.8), CHAM, 0.95, van=0.3)
    tr.muc(lambda v: v.poly(muot([(820, 768), (840, 700), (890, 668), (950, 666), (990, 696), (970, 716), (940, 708), (930, 740),
                                  (980, 768)], 4, kin=True)), (800, 640, 1010, 768), a=1.0)
    tr.sang(lambda v: v.net(xoan(944, 698, 20, 1.4, 30, goc=0.4), 3.2, 1.0), (900, 660, 990, 740), mau=TRANG, a=1.0)
    lq = Tranh(TW, TH, ss=2, seed=1308, giay=None, toi_mep=0.0)
    long_quan(lq, 915, 700, 0.82, i=0)
    _ghep(tr, lq)
    # lau đêm khung tiền cảnh trái
    for (x0, sd) in ((18, 1), (86, 2)):
        _lau(tr, x0, 768, sd)
    return tr.rgba()


def t4_dam_xac_cao() -> np.ndarray:
    """Đầm Xác Cáo (03 §1.3, lời khóa M3): Long Quân sai quân thủy phủ dâng nước phá hang; hang vỡ thành vực, Hồ Tinh chìm giữa xoáy
    (đuôi tắt lửa); quân thủy phủ là thuyền Đông Sơn người đội lông chim cưỡi sóng; bên kia hồ, dân lập đền (nhà sàn Đông Sơn, cột chim
    Lạc) trấn yêu. Trời hừng sáng: mặt trống mặt trời mọc."""
    tr = Tranh(TW, TH, ss=2, seed=1401, giay=GIAY, toi_mep=0.12)
    # trời rạng: đêm (chàm) chỉ còn ở dải trên, mặt trời trống đồng mọc sau núi xa
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    nn = nhieu_muot(h, w, 50, 1402) - 0.5
    C.in_vung(tr, (yy < 110 + nn * 40).astype(np.float32), CHAM, 0.5, van=0.05)
    D.mat_trong(tr, 420, 200, 64, sang=0.35, quang=False)
    for (cx, cy, s) in ((560, 110, 1.0), (250, 150, 0.7)):
        tr.muc(lambda v, cx=cx, cy=cy, s=s: v.net(xoan(cx, cy, 26 * s, 1.6, 40), 4.0 * s, 1.0), (cx - 60, cy - 60, cx + 60, cy + 60), a=0.6)
        tr.muc(lambda v, cx=cx, cy=cy, s=s: v.duong([(cx + 10, cy + 22 * s), (cx + 140 * s, cy + 18 * s)], 3.0), (cx - 10, cy - 10, cx + 160, cy + 40), a=0.5)
    tr.muc(lambda v: v.poly([(560, 340), (640, 300), (720, 326), (830, 290), (930, 320), (1024, 300), (1024, 352), (560, 352)]),
           (550, 280, 1024, 356), a=0.4)
    # bờ xa bên kia hồ + ĐỀN trấn yêu (nhà sàn mái yên ngựa, cột chim Lạc)
    tr.muc(lambda v: v.poly(muot([(600, 352), (700, 340), (820, 344), (940, 336), (1024, 340), (1024, 372), (600, 372)], 3, kin=True)),
           (590, 330, 1024, 376), a=0.75)
    M.nha_san(tr, 690, 352, k=2.4, rong=1.0, kieu="mat_trong", bong=False, seed=41)
    D.cot_chim(tr, 790, 354, k=2.4, bong=False)
    D.cot_chim(tr, 600, 354, k=2.0, lat=True, bong=False)
    # hồ: vực nước chàm rộng
    nh = nhieu_muot(h, w, 40, 1403) - 0.5
    m_ho = (yy > 352 + nh * 8).astype(np.float32)
    duc = C.hoa_van_song(tr, 1404, 92.0, 34.0, vong_day=True)
    C.in_vung(tr, m_ho * (1 - duc * 0.8), CHAM, 0.95, van=0.3)
    # vách hang VỠ bên trái: tảng đá đổ, nứt
    vach = [(0, 768), (0, 170), (60, 140), (120, 190), (150, 160), (210, 230), (240, 310), (220, 360), (280, 420), (250, 470),
            (300, 560), (260, 640), (330, 768)]
    _nui(tr, vach, 1405, mau=GIAY_TOI)
    for (a, b) in (((70, 200), (150, 330)), ((150, 330), (120, 430)), ((200, 260), (250, 380))):
        tr.muc(lambda v, a=a, b=b: v.net([a, ((a[0] + b[0]) / 2 + 12, (a[1] + b[1]) / 2), b], 5.0, 1.0), (40, 180, 290, 450), a=1.0)
    for (x, y, r, g) in ((262, 352, 30, 0.3), (310, 372, 20, 1.1), (232, 300, 16, 2.0)):
        P = run(tron(x, y, r, r * 0.8, 7, goc=g), 2.0, 6, int(x))
        tr.mau(lambda v, P=P: v.poly(P), (x - r - 6, y - r - 6, x + r + 6, y + r + 6), GIAY_TOI, a=1.0, lech=(0, 0))
        tr.muc(lambda v, P=P: v.duong(P + [P[0]], 3.4), (x - r - 6, y - r - 6, x + r + 6, y + r + 6), a=1.0)
    for (x, y) in ((262, 400), (312, 410)):      # tảng đá rơi tóe nước ở chân vách
        for j in range(5):
            a = math.radians(-150 + j * 30)
            tr.sang(lambda v, x=x, y=y, a=a: v.net([(x, y), (x + math.cos(a) * 34, y + math.sin(a) * 30)], 5.0, 0.6), (x - 40, y - 40, x + 40, y + 6),
                    mau=TRANG, a=0.95)
    # XOÁY NƯỚC giữa hồ nuốt Hồ Tinh: vòng xoắn trắng đục + mực
    cx, cy = 540, 570
    tr.muc(lambda v: v.net(xoan(cx, cy, 150, 2.6, 120, goc=0.3), 9.0, 2.0), (cx - 200, cy - 200, cx + 200, cy + 200), a=0.9)
    tr.sang(lambda v: v.net(xoan(cx, cy, 136, 2.4, 110, goc=0.6), 4.0, 1.0), (cx - 200, cy - 200, cx + 200, cy + 200), mau=TRANG, a=0.9)
    lop = Tranh(TW, TH, ss=2, seed=1406, giay=None, toi_mep=0.0)
    ho_tinh(lop, cx + 10, cy + 6, 0.78, tu_the="than_tu_lua", lat=True, xoe=(110.0, 200.0), dai=0.9, seed=4, tat=True, goc=-28.0)
    _ghep(tr, lop)
    # nước dâng tràn qua thân dưới (Hồ Tinh đang chìm): XOÁY IN — các dải sóng cong tiếp tuyến lồng nhau (chàm đậm / chàm sáng xen kẽ,
    # mép bọt trắng đứt khúc, mép ngoài răng cưa) thay elip phẳng trong suốt (duyệt mỹ thuật 28/10 mục 9)
    yv, xv = np.mgrid[0:h, 0:w]
    rng = np.random.default_rng(1411)
    bb = (cx - 270, cy - 10, cx + 270, cy + 160)

    def cung_xoay(k):
        rx = 236 - 27 * k
        ry = rx * 0.5
        ox = cx + (k % 2) * 10 - 5
        a0, a1 = 0.04 * math.pi + k * 0.05, 0.96 * math.pi - k * 0.03
        return [(ox + math.cos(a0 + (a1 - a0) * t) * rx, cy + 22 + math.sin(a0 + (a1 - a0) * t) * ry) for t in np.linspace(0, 1, 40)]
    # nền xoáy: nửa elip dưới mép răng cưa (sóng dăm quanh vành) phủ chàm đặc — thân Hồ Tinh chìm hẳn bên dưới
    vanh = [(cx + math.cos(a) * (244 + 9 * math.sin(a * 14)), cy + 22 + math.sin(a) * (124 + 6 * math.sin(a * 14))) for a in np.linspace(0, math.pi, 90)]
    m, x0, y0 = tr.mat_na(lambda v: v.poly([(cx + 244, cy + 14)] + vanh + [(cx - 244, cy + 14)]), bb)
    tr.phu(m, x0, y0, CHAM, 0.97)
    for k in range(7):
        P = cung_xoay(k)
        if k % 2 == 0:
            q = P[int(len(P) * 0.12):int(len(P) * (0.55 + 0.3 * rng.random()))]
            tr.sang(lambda v, q=q: v.net([(x, y - 9) for x, y in q], 0, wfn=lambda t: 3.2 * math.sin(math.pi * t) ** 0.5), bb, mau=TRANG, a=0.9)
            continue
        m, x0, y0 = tr.mat_na(lambda v, P=P, k=k: v.net(P, 0, wfn=lambda t: (13.0 - k * 0.6) * math.sin(math.pi * t) ** 0.3), bb)
        tr.phu(m, x0, y0, CHAM_SANG, 0.97)
        q = P[int(len(P) * 0.12):int(len(P) * (0.55 + 0.3 * rng.random()))]
        tr.sang(lambda v, q=q: v.net([(x, y - 9) for x, y in q], 0, wfn=lambda t: 3.2 * math.sin(math.pi * t) ** 0.5), bb, mau=TRANG, a=0.9)
    # mép trên (mặt nước ngang thân): dải chàm lượn + răng bọt
    m, x0, y0 = tr.mat_na(lambda v: v.poly([(cx - 240, cy + 26)] + [(x, cy + 12 + 10 * math.sin(x / 23.0)) for x in range(int(cx - 236), int(cx + 237), 8)]
                                            + [(cx + 240, cy + 26), (cx + 200, cy + 44), (cx - 200, cy + 44)]), bb)
    tr.phu(m, x0, y0, CHAM, 0.97)
    for x in range(int(cx - 220), int(cx + 221), 22):
        y = cy + 12 + 10 * math.sin(x / 23.0)
        tr.sang(lambda v, x=x, y=y: v.net([(x - 10, y + 2), (x - 2, y - 3), (x + 6, y + 1)], 0, wfn=lambda t: 3.0 * math.sin(math.pi * t) ** 0.5),
                (x - 14, y - 10, x + 14, y + 6), mau=TRANG, a=0.95)
    # SÓNG DÂNG lớn từ phải dưới cuộn vào hang: quân thủy phủ cưỡi sóng trên thuyền Đông Sơn, Long Quân đứng đầu sóng chỉ lao
    song = muot([(1024, 768), (1024, 470), (960, 430), (880, 440), (820, 480), (800, 530), (830, 560), (870, 540), (880, 580),
                 (820, 640), (700, 700), (600, 768)], 4, kin=True)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(song), (580, 420, 1024, 768))
    duc3 = C.hoa_van_song(tr, 1408, 64.0, 26.0, vong_day=True)
    sl = duc3[y0:y0 + m.shape[0], x0:x0 + m.shape[1]]
    tr.phu(m * (1 - sl * 0.85), x0, y0, CHAM_SANG, 1.0)
    tr.nhan(m, x0, y0, CHAM, 0.55, van=0.6)
    tr.muc(lambda v: v.duong(song[:len(song) // 2 + 3], 5.0), (580, 420, 1024, 768), a=1.0)
    tr.sang(lambda v: v.net(xoan(850, 520, 34, 1.6, 50, goc=2.4), 5.0, 1.2), (790, 470, 910, 580), mau=TRANG, a=1.0)
    for i, (x, y) in enumerate(((900, 440), (960, 450), (1000, 470))):           # bọt răng cưa đầu sóng
        tr.sang(lambda v, x=x, y=y: v.poly([(x - 18, y + 6), (x, y - 16), (x + 18, y + 6)]), (x - 20, y - 20, x + 20, y + 10), mau=TRANG)
    M.thuyen_dong_son(tr, 930, 640, 2.4, lat=True, dai=0.8, buom=True, nguoi=True, bong=False, seed=21, goc=0.22)
    M.thuyen_dong_son(tr, 760, 720, 2.2, lat=True, dai=0.7, buom=False, nguoi=True, bong=False, seed=22, goc=0.12)
    lq = Tranh(TW, TH, ss=2, seed=1409, giay=None, toi_mep=0.0)
    long_quan(lq, 930, 452, 0.95, i=8, lat=True)
    _ghep(tr, lq)
    _song_truoc(tr, 712, 1410)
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


TRANH = (("tranh/t1_len_bo.png", "t1_len_bo", "t1"), ("tranh/t2_ba_khuc.png", "t2_ba_khuc", "t2"),
         ("tranh/t3_hang_cao.png", "t3_hang_cao", "t3"), ("tranh/t4_dam_xac_cao.png", "t4_dam_xac_cao", "t4"))
_NGUON_GHEP = {"t1": "Ngư Tinh / Long Quân / sắt nung", "t2": "Ngư Tinh / Long Quân / sắt nung",
               "t3": "Hồ Tinh (thân, đuôi, người áo trắng, lửa cáo) / Long Quân", "t4": "Hồ Tinh / Long Quân"}


def sinh(chi: set[str] | None = None) -> list:
    """chi = tập mã tranh ('t1'…'t4', 'van_hoa') cần sinh; None = tất cả."""
    out = []
    for rel, fn_ten, ten in TRANH:
        if chi is not None and ten not in chi:
            continue
        fn = globals()[fn_ten]
        a = _giu(fn())
        chung.luu(a, rel)
        chung.dang_ky(rel, ti_le=0.25, khung=[TW, TH], khung_px=[TW, TH], cot=1, hang=1, loi="khac_go_hd",
                      ghi_chu=f"tranh truyện {ten} (05 §4.13) 256 × 192 logic ×4, Khắc gỗ & Mực HD "
                              f"({'D2, M2' if ten in ('t1', 't2') else 'story 005, M3'}); đặt trong lòng "
                              f"ui/man/thu_tich.png › khung_tranh (lề 32 px). {_NGUON_GHEP[ten]} ghép từ tờ của luồng D.")
        M._luu_xem(a, f"kgd_tranh_{ten}")
        out.append((rel, a, 0.5))
    if chi is not None and "van_hoa" not in chi:
        return out
    vh = _giu(van_hoa())
    chung.luu(vh, "thu_tich/van_hoa.png")
    chung.dang_ky("thu_tich/van_hoa.png", ti_le=0.25, khung=[VO, VO], khung_px=[VO, VO], cot=3, hang=2, thu_tu=VAN_HOA,
                  ghi_chu="Thư Tịch nhóm van_hoa (04 §5.1): ô 128 logic, nền trong suốt (đế tròn giấy in sẵn), thứ tự = '#n' trong "
                          "assets/data/thu_tich.json (R): 0 Lạc Long Quân, 1 Trống đồng, 2 Chim Lạc, 3 Hồ Tây, 4 Ốc tiền, 5 trang mở đầu.")
    M._luu_xem(vh, "kgd_tranh_van_hoa")
    out.append(("thu_tich/van_hoa.png", vh, 0.5))
    return out


def main() -> int:
    chi = None
    for a in sys.argv[1:]:
        if a.startswith("--chi="):
            chi = set(a[6:].split(","))
    sinh(chi)
    chung.ghi_khung_json()
    return 0


if __name__ == "__main__":
    sys.exit(main())
