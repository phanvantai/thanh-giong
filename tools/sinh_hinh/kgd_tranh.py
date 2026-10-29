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
import kgd_dao_cu_c3 as D3  # noqa: E402
import kgd_man as M  # noqa: E402
from kg_hinh import Hinh  # noqa: E402
from kg_khac import Bien, Tranh, cung, khoi_tron, muot, net_poly, nhieu_muot, run, sao_poly, tron, xoan  # noqa: E402
from kg_mau import (CHAM, CHAM_NHAT, CHAM_SANG, GIAY, GIAY_TOI, GO_SANG, LUC, MUC, NGHE, NGHE_NHAT, REU, SON, SON_NHAT,  # noqa: E402
                    TRANG)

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


# ---------------------------------------------------------------- t5–t8 (chương 3 + lời kết, story 006, M4)
# Mộc Tinh ghép từ CHÍNH tờ trum/moc_tinh.png (than_gam, than_chay_a, re_*), Long Quân từ nhan_vat/long_quan.png (+ dùi nhan_vat/dui_trong.png),
# trống đồng vẽ bằng CHÍNH hàm kg_trum_c3.trong_dong (cùng hình vat_the/trong_dong.png, in to hơn cho nét sắc). Riêng t8: Long Quân "hóa
# làm chàng trai tuấn tú" (03 §1.3, doi-chieu-lncq §9.2 dòng 13) nên vẽ dáng người lớn (không phải hình chibi người chơi), giữ đúng bộ màu
# và mũ lông nghệ của Long Quân; Âu Cơ áo lông chim trắng, mũ lông, tóc dài, kín đáo, dáng đứng thẳng (03 §1.4, 06 §4 — không dục hóa).
# Mặt người lớn để giấy trơn + hai nét mắt khép (06 §5: không vẽ chi tiết mặt). Không mái cong Hoa-Nhật, không chữ Hán, không áo Hán.

def _manh_moc_tinh():
    k = _khung().get("trum/moc_tinh.png")
    p = os.path.join(chung.DIR_ASSETS, "trum/moc_tinh.png")
    if not k or not os.path.exists(p):
        return None
    sh = Image.open(p).convert("RGBA")

    def manh(ten):
        e = k["manh"][ten]
        w, h = e["khung"]
        return sh.crop((e["x"], e["y"], e["x"] + w, e["y"] + h)), e["tam"]
    return manh


def _troi(tr, y_chan, seed, cham=0.5, mau=CHAM):
    """Dải trời in một bản (chàm loãng) ở mép trên, mép dưới lượn (như t4)."""
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    nn = nhieu_muot(h, w, 50, seed) - 0.5
    C.in_vung(tr, (yy < y_chan + nn * 40).astype(np.float32), mau, cham, van=0.05)


def _may(tr, pts):
    for (cx, cy, s) in pts:
        tr.muc(lambda v, cx=cx, cy=cy, s=s: v.net(xoan(cx, cy, 26 * s, 1.6, 40), 4.0 * s, 1.0), (cx - 60, cy - 60, cx + 60, cy + 60), a=0.6)
        tr.muc(lambda v, cx=cx, cy=cy, s=s: v.duong([(cx + 10, cy + 22 * s), (cx + 140 * s, cy + 18 * s)], 3.0),
               (cx - 10, cy - 10, cx + 160, cy + 40), a=0.5)


def _tan(tr, cx, cy, rx, ry, seed, mau=REU, a=1.0, vien=True, chu_v=True):
    """Tán lá khắc: cụm khối tròn méo in màu, viền mực sần, gạch bóng phía phải dưới, dấu lá chữ V đục giấy (như tán Mộc Tinh)."""
    rnd = random.Random(seed)
    bb = (cx - rx * 1.6, cy - ry * 1.6, cx + rx * 1.6, cy + ry * 1.6)
    cum = [(cx + rnd.uniform(-rx, rx) * 0.75, cy + rnd.uniform(-ry, ry) * 0.6, rx * rnd.uniform(0.38, 0.55), ry * rnd.uniform(0.45, 0.6))
           for _ in range(7)]
    cum.append((cx, cy, rx * 0.7, ry * 0.7))
    for j, (x, y, r1, r2) in enumerate(sorted(cum, key=lambda c: c[1])):
        P = khoi_tron(x, y, r1, r2, n=11, meo=0.22, seed=seed * 7 + j)
        m, x0, y0 = tr.mat_na(lambda v, P=P: v.poly(P), bb)
        tr.phu(m, x0, y0, mau, a, mep=0.3)
        if vien:
            tr.muc(lambda v, P=P: v.duong(P + [P[0]], 3.0), bb, a=0.9 * a)
        tr.gach(lambda v, P=P, x=x, y=y, r1=r1, r2=r2: v.poly([p for p in P if p[0] + p[1] > x + y] or P), bb,
                goc=-0.785, khoang=8, day=1.8, a=0.45 * a, seed=j)
        if chu_v:
            for _ in range(3):
                px, py = x + rnd.uniform(-r1, r1) * 0.6, y + rnd.uniform(-r2, r2) * 0.5
                tr.sang(lambda v, px=px, py=py: v.net([(px - 7, py - 5), (px, py + 2), (px + 7, py - 5)], 2.0, 1.2),
                        (px - 12, py - 10, px + 12, py + 8), mau=GIAY, a=0.75 * a)


def _rung_xa(tr, y_chan, seed, y_tan=300, toi=0.75, n=12, mau_tan=REU):
    """Bìa rừng xa: lòng rừng tối (chàm + mực nhân) từ dưới tán tới đường chân y_chan, thân cây gỗ sáng viền mực đứng lệch nhau, dải tán
    khắc liền (khối tròn méo rêu, viền mực, dấu lá) dọc y_tan. toi = độ tối lòng rừng."""
    rnd = random.Random(seed)
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    nn = nhieu_muot(h, w, 30, seed) - 0.5
    m = ((yy > y_tan + nn * 40) & (yy < y_chan + 6)).astype(np.float32)
    C.in_vung(tr, m, CHAM, 0.9 * toi, van=0.1)
    C.in_vung(tr, m, MUC, 0.45 * toi, van=0.1)
    for i in range(n):
        x = (i + rnd.uniform(0.1, 0.9)) * w / n
        r = rnd.uniform(9, 17)
        x1 = x + rnd.uniform(-10, 10)
        P = [(x - r - 3, y_chan + 4), (x - r * 0.7, y_tan + 20), (x1 - r * 0.6, y_tan - 20), (x1 + r * 0.6, y_tan - 20), (x + r * 0.7, y_tan + 20),
             (x + r + 3, y_chan + 4)]
        bb = (x - 40, y_tan - 30, x + 40, y_chan + 8)
        tr.mau(lambda v, P=P: v.poly(P), bb, GO_SANG if i % 3 else GIAY_TOI, a=0.9 * (0.55 + 0.45 * toi), lech=(0, 0), van=0.3)
        tr.muc(lambda v, P=P: v.duong(P, 3.0), bb, a=0.85)
        tr.gach(lambda v, P=P, x=x: v.poly([p for p in P if p[0] >= x] or P), bb, goc=-0.785, khoang=6, day=1.4, a=0.5, seed=i)
    for i in range(int(w / 70) + 2):
        x = i * 70 + rnd.uniform(-20, 20)
        _tan(tr, x, y_tan + rnd.uniform(-30, 10), rnd.uniform(70, 96), rnd.uniform(40, 56), seed * 3 + i, mau=mau_tan, a=1.0, vien=True,
             chu_v=(i % 2 == 0))


def _hac(tr, x, y, k, lat=False, goc=0.0, canh=0):
    """Hạc trắng bay (Bạch Hạc — hạc làm tổ trên cây chiên đàn): thân giấy trắng, cổ vươn, mỏ dài mực, đỉnh đầu son, cánh trắng mút lông
    mực, chân mực duỗi sau. canh 0 = cánh giương, 1 = cánh đập xuống. Đầu về +x."""
    H = Hinh(Bien(x, y, k, lat=lat, goc=goc), 0.8)
    s = 1 if canh == 0 else -1
    # cánh xa (vẽ trước)
    cx = [(-2, -1), (3, -1.5), (-1, -10 * s), (-6, -13 * s), (-10, -12 * s), (-7, -5 * s)]
    H.phan(muot(cx, 2, kin=True), GIAY_TOI, vien=0.7)
    for j in range(4):
        H.net([(-4 - j * 1.5, -8 * s - j * 0.9 * s), (-7 - j * 1.6, -12.5 * s - j * 0.3 * s)], 0.9, 0.3)
    # thân + đuôi
    H.phan(muot([(-11, 0.5), (-6, -2.4), (2, -2.6), (7, -1.2), (8, 0.6), (2, 2.4), (-6, 2.4)], 3, kin=True), TRANG, vien=0.8)
    H.net([(-11, 0.4), (-16, 0.2)], 0.9, 0.3)                    # đuôi ngắn
    for d in (-0.6, 0.6):                                       # chân duỗi sau
        H.net([(-8, 1.2), (-21, 1.6 + d)], 0.45, 0.35)
    # cổ dài vươn trước, đầu, mỏ
    H.net([(6.5, -0.6), (12, -1.6), (17, -1.2)], 1.5, 1.1, muot_n=3)
    H.net([(9.5, -1.4), (14, -1.6)], 0.7, 0.5)                  # cổ mực (hạc đầu đỏ cổ đen)
    H.phan(tron(18, -1.3, 1.6, 1.3, n=10), TRANG, vien=0.6)
    H.phan(tron(18.2, -2.4, 0.8, 0.5, n=8), SON, vien=0.0)
    H.net([(19.4, -1.2), (25.5, -0.2)], 0.6, 0.2)
    # cánh gần
    cg = [(-3, 0), (3, -0.5), (0, -11 * s), (-5, -15 * s), (-10, -14.5 * s), (-6, -6 * s)]
    H.phan(muot(cg, 2, kin=True), TRANG, vien=0.8)
    for j in range(5):
        H.net([(-3.5 - j * 1.4, -9 * s - j * 1.0 * s), (-6 - j * 1.5, -14.6 * s - j * 0.1 * s)], 1.0, 0.3)
    H.khac([(1, -1.2 * s), (-3, -8 * s)], 0.3, het=True)
    H.in_len(tr, nen_giay=True, lech=(0, 0), lo=0.3)


def _la_roi(tr, pts, seed, n=34, k=4.0, mau=(REU, LUC, NGHE, GO_SANG)):
    """Lá rụng rắc dọc đường `pts` (khắc: lá bầu dục viền mực, gân đục; xoay ngẫu nhiên; thưa dần ở đầu cuối)."""
    from kgd_dao_cu_c3 import _la
    rnd = random.Random(seed)
    tai, tong = _duong(pts, 6)
    for i in range(n):
        t = (i + rnd.random()) / n
        x, y, _ = tai(tong * t)
        x += rnd.uniform(-60, 60) * (0.4 + t)
        y += rnd.uniform(-70, 40) * (0.4 + t)
        H = Hinh(Bien(x, y, k * rnd.uniform(1.0, 1.5)), 0.0, seed + i)
        _la(H, 0, 0, rnd.uniform(0, 6.28), dai=rnd.uniform(5.5, 8), rong=rnd.uniform(2.6, 3.4), mau=rnd.choice(mau), vien=0.5)
        H.in_len(tr, nen_giay=True, lech=(0, 0), lo=0.25)


def _co(tr, y0, seed, x0=0, x1=TW, n=70, a=0.95, cao=(30, 70)):
    """Hàng cỏ mực tiền cảnh: lá cỏ thuôn cong."""
    rnd = random.Random(seed)

    def f(v):
        for _ in range(n):
            x = rnd.uniform(x0, x1)
            L = rnd.uniform(*cao)
            g = -math.pi / 2 + rnd.uniform(-0.6, 0.6)
            q = (x + math.cos(g) * L, y0 + math.sin(g) * L)
            m = ((x + q[0]) / 2 + rnd.uniform(-8, 8), (y0 + q[1]) / 2)
            v.net(muot([(x, y0 + 4), m, q], 4), 5.0, 0.5)
    tr.muc(f, (x0 - 80, y0 - cao[1] - 10, x1 + 80, y0 + 8), a=a)


def _dat(tr, y, seed, mau=GIAY_TOI, a=0.9, cham=0.0):
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    nn = nhieu_muot(h, w, 50, seed) - 0.5
    m = (yy >= y + nn * 24).astype(np.float32)
    C.in_vung(tr, m, mau, a, van=0.1)
    if cham:
        C.in_vung(tr, m, CHAM, cham, van=0.1)
    return m


# ---------------------------------------------------------------- t5 Cây quỷ

def t5_cay_quy() -> np.ndarray:
    """Cây quỷ (03 §1.3, lời khóa M4): đất Phong Châu chạng vạng; cây chiên đàn cao vút đã mục hóa yêu — chính Mộc Tinh người chơi gặp
    (than_gam, mắt son, nanh), cành khô trơ chĩa khỏi tán, tổ hạc bỏ hoang; đàn hạc trắng hoảng bay khỏi cây (tên đất Bạch Hạc). Đường mòn
    vào rừng có ngọn lao gãy, nón rơi (yêu hay giết người — gợi, không tả). Long Quân quay lưng bước vào rừng trừ yêu."""
    tr = Tranh(TW, TH, ss=2, seed=1501, giay=GIAY, toi_mep=0.2)
    _troi(tr, 230, 1502, cham=0.6)
    D.mat_trong(tr, 150, 236, 58, sang=0.15, quang=False)          # mặt trời trống lặn sau rừng
    _may(tr, ((330, 120, 0.9), (80, 70, 0.7)))
    _rung_xa(tr, 470, 1503, y_tan=280, toi=0.85, n=13)
    _dat(tr, 462, 1504, cham=0.22)
    # đường mòn sáng từ góc trái dưới vào gốc cây
    duong = muot([(60, 768), (170, 700), (300, 640), (430, 600), (560, 580), (600, 600), (470, 640), (330, 700), (250, 768)], 4, kin=True)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(duong), (40, 560, 620, 768))
    tr.phu(m, x0, y0, GIAY, 0.85, mep=0.3)
    tr.muc(lambda v: [v.duong([(x, 650 + (x * 37 % 90)), (x + 18, 652 + (x * 37 % 90))], 2.0) for x in range(150, 560, 40)],
           (120, 600, 600, 760), a=0.3)
    # bóng cây đổ dài trên đất (gạch mực)
    tr.gach(lambda v: v.poly(muot([(380, 560), (1024, 560), (1024, 768), (620, 768), (420, 640)], 3, kin=True)), (370, 540, 1024, 768),
            goc=-0.785, khoang=9, day=1.8, a=0.4, seed=8)
    # MỘC TINH — cây chiên đàn hóa yêu (gầm), to như cả khu rừng
    cx, cy, ti = 650, 448, 1.22
    manh = _manh_moc_tinh()
    if manh is not None:
        lop = Tranh(TW, TH, ss=2, seed=1505, giay=None, toi_mep=0.0)
        im, tm = manh("than_gam")
        _dan(lop, im, cx, cy, 0.0, ti, tm)
        _ghep(tr, lop)
    # CÀNH KHÔ trơ chĩa khỏi tán (đè lên mép tán) + tổ hạc bỏ hoang
    canh = [([(cx - 150, cy - 250), (cx - 230, cy - 320), (cx - 262, cy - 372)], 15), ([(cx - 228, cy - 318), (cx - 300, cy - 330)], 7),
            ([(cx + 150, cy - 260), (cx + 230, cy - 330), (cx + 250, cy - 384)], 15), ([(cx + 228, cy - 328), (cx + 300, cy - 352)], 7),
            ([(cx + 10, cy - 300), (cx + 30, cy - 390), (cx + 14, cy - 424)], 12)]
    for (c, wd) in canh:
        P = muot(c, 4)
        tr.muc(lambda v, P=P, wd=wd: v.net(P, wd, 2), (cx - 360, 0, cx + 380, cy), a=1.0)
        tr.sang(lambda v, P=P, wd=wd: v.net([(x + 2, y) for x, y in P[:-2]], wd * 0.2, 0.6), (cx - 360, 0, cx + 380, cy), mau=GO_SANG, a=0.9)
    for (nx, ny) in ((cx - 256, cy - 366), (cx + 246, cy - 376)):
        P = run(tron(nx, ny, 34, 13, 14), 2.0, 6, int(nx))
        tr.mau(lambda v, P=P: v.poly(P), (nx - 44, ny - 24, nx + 44, ny + 24), GO_SANG, a=1.0, lech=(0, 0))
        tr.muc(lambda v, nx=nx, ny=ny: [v.duong([(nx - 32 + i * 9, ny - 8 + (i % 2) * 6), (nx - 18 + i * 9, ny + 10 - (i % 3) * 4)], 2.2)
                                        for i in range(7)], (nx - 44, ny - 24, nx + 44, ny + 24), a=0.9)
    # đàn hạc trắng hoảng bay khỏi cây về trái trên
    for (x, y, k, g, c) in ((400, 196, 4.4, -0.25, 0), (285, 140, 3.6, -0.2, 1), (500, 92, 3.2, -0.35, 1), (170, 96, 2.8, -0.15, 0),
                            (720, 40, 2.6, -0.3, 0)):
        _hac(tr, x, y, k, lat=True, goc=g, canh=c)
    # dấu yêu hại người trên đường: ngọn lao gãy đôi (gợi, không tả)
    for (a_, b_) in (((300, 690), (372, 664)), ((392, 664), (436, 646))):
        tr.mau(lambda v, a_=a_, b_=b_: v.net([a_, b_], 6.0, 5.0), (280, 630, 450, 700), GO_SANG, a=1.0, lech=(0, 0))
        tr.muc(lambda v, a_=a_, b_=b_: v.net([a_, b_], 2.0, 2.0), (280, 630, 450, 700), a=0.9)
    tr.muc(lambda v: v.poly([(436, 646), (466, 630), (452, 652)]), (430, 624, 472, 658), a=1.0)
    _la_roi(tr, [(260, 720), (420, 660), (520, 620)], 1507, n=8)
    # Long Quân quay lưng bước vào rừng (trái dưới, trên đường mòn)
    lq = Tranh(TW, TH, ss=2, seed=1506, giay=None, toi_mep=0.0)
    long_quan(lq, 176, 750, 1.05, i=12)
    _ghep(tr, lq)
    # khung tiền cảnh: bụi trúc trái, dương xỉ
    D3.bui_truc(tr, 30, 768, k=5.4, seed=3, cao=1.5)
    D3.duong_xi(tr, 960, 772, k=5.0, seed=9, a=0.95, co=1.3)
    D3.duong_xi(tr, 580, 776, k=4.0, seed=10, a=0.85)
    return tr.rgba()


# ---------------------------------------------------------------- t6 Chiêng trống (sang_tao)

def _trong(tr, x, y, k, kieu="sang", vong=True, seed=0):
    """Trống đồng trên giá (kg_trum_c3.trong_dong — cùng hình vat_the/trong_dong.png) ở chân (x, y), cỡ k; vong = tiếng trống: ba cung in
    (nghệ lõi, mực viền) toả lên hai bên mặt trống như sóng âm khắc (không quầng)."""
    import kg_trum_c3 as T3
    H = Hinh(Bien(x, y, k), 0.9, seed=70 + seed)
    T3.trong_dong(H, kieu)
    H.in_len(tr, nen_giay=True)
    if not vong:
        return
    my = y - 19 * k
    for s_ in (-1, 1):
        for j in range(3):
            r = (13 + j * 4.2) * k
            g0 = math.radians(-90 + s_ * 25)
            arc = [(x + math.cos(g0 + s_ * t) * r, my + math.sin(g0 + s_ * t) * r * 0.85) for t in np.linspace(0.05, 0.75, 16)]
            bb = (x - r - 20, my - r - 20, x + r + 20, my + 20)
            wd = (2.3 - j * 0.45) * k
            tr.mau(lambda v, arc=arc, wd=wd: v.net(arc, 0, wfn=lambda t: wd * math.sin(math.pi * t) ** 0.6), bb, NGHE, a=1.0, lech=(0, 0),
                   van=0.1)
            tr.muc(lambda v, arc=arc, wd=wd: v.net(arc, 0, wfn=lambda t: wd * 0.32 * math.sin(math.pi * t) ** 0.6), bb, a=0.9)


def t6_chieng_trong() -> np.ndarray:
    """Chiêng trống (03 §1.3, sang_tao — cảnh trận của game): khoảng rừng trống, bốn trống đồng trên giá cùng rền (sóng tiếng khắc toả lên);
    Long Quân giơ dùi đánh trống gần nhất; Mộc Tinh khiếp, tự nhổ gốc, chạy bằng rễ về phải ra khỏi tranh, vệt lá rụng dài sau lưng, hố
    gốc trống hoác + rễ đứt ở chỗ nó đứng. Trời rạng: mặt trời trống đồng lên sau rừng (rừng lại yên)."""
    tr = Tranh(TW, TH, ss=2, seed=1601, giay=GIAY, toi_mep=0.12)
    _troi(tr, 110, 1602, cham=0.35)
    D.mat_trong(tr, 430, 230, 74, sang=0.4, quang=False)
    _may(tr, ((620, 100, 0.9), (180, 130, 0.8)))
    _rung_xa(tr, 430, 1603, y_tan=290, toi=0.55, n=11)
    _dat(tr, 420, 1604)
    tr.muc(lambda v: [v.duong([(x, 470 + (x * 53 % 260)), (x + 20, 472 + (x * 53 % 260))], 2.0) for x in range(20, 1000, 34)],
           (0, 440, 1024, 768), a=0.25)
    # HỐ GỐC chỗ Mộc Tinh vừa đứng (giữa khoảng rừng): miệng hố mực, rễ đứt chĩa, đất vỡ
    hx, hy = 520, 560
    P = run(tron(hx, hy, 120, 34, 22), 3.0, 8, 61)
    tr.muc(lambda v: v.poly(P), (hx - 140, hy - 50, hx + 140, hy + 50), a=1.0)
    for (x, y, r) in ((hx - 150, hy - 6, 20), (hx + 150, hy + 4, 16), (hx - 60, hy - 40, 12), (hx + 80, hy - 38, 14)):
        Q = run(tron(x, y, r, r * 0.6, 7), 2.0, 5, int(x))
        tr.mau(lambda v, Q=Q: v.poly(Q), (x - r - 6, y - r - 6, x + r + 6, y + r + 6), GO_SANG, a=1.0, lech=(0, 0))
        tr.muc(lambda v, Q=Q: v.duong(Q + [Q[0]], 2.6), (x - r - 6, y - r - 6, x + r + 6, y + r + 6), a=1.0)
    for j in range(6):
        a = math.radians(200 + j * 28)
        x0_, y0_ = hx + math.cos(a) * 90, hy + math.sin(a) * 22
        x1_, y1_ = hx + math.cos(a) * 128, hy + math.sin(a) * 30 - 30
        tr.mau(lambda v, x0_=x0_, y0_=y0_, x1_=x1_, y1_=y1_: v.net(muot([(x0_, y0_), ((x0_ + x1_) / 2, (y0_ + y1_) / 2 - 10), (x1_, y1_)], 3),
                                                                  8, 2), (hx - 200, hy - 120, hx + 200, hy + 60), GO_SANG, a=1.0, lech=(0, 0))
        tr.muc(lambda v, x0_=x0_, y0_=y0_, x1_=x1_, y1_=y1_: v.duong(muot([(x0_, y0_), ((x0_ + x1_) / 2, (y0_ + y1_) / 2 - 10), (x1_, y1_)], 3),
                                                                     2.2), (hx - 200, hy - 120, hx + 200, hy + 60), a=1.0)
    # VỆT CHẠY: hai rãnh rễ cào đất + lá rụng từ hố về phải trên (ra khỏi tranh)
    duong = [(hx + 60, hy - 20), (680, 500), (780, 450), (880, 400)]
    for d in (-16, 16):
        tr.muc(lambda v, d=d: v.net(muot([(x, y + d) for x, y in duong], 6), 4.0, 1.4), (hx, 360, 1024, hy + 40), a=0.6)
    _la_roi(tr, [(hx + 20, hy - 70), (660, 470), (760, 380), (840, 300)], 1605, n=44)
    manh = _manh_moc_tinh()
    mx, my_, mt = 840, 340, 0.68
    if manh is not None:
        for j in range(4):                                         # nét tốc độ sau lưng
            y = my_ - 60 + j * 46
            tr.muc(lambda v, y=y, j=j: v.net([(mx - 190 - j * 10, y), (mx - 300 - j * 26, y + 26)], 5.0, 0.8), (mx - 360, y - 20, mx - 150, y + 40),
                   a=0.75)
        lop = Tranh(TW, TH, ss=2, seed=1606, giay=None, toi_mep=0.0)
        im, tm = manh("than_chay_a")
        _dan(lop, im, mx, my_, -14.0, mt, tm)
        _ghep(tr, lop)
        # giọt mồ hôi khiếp (giấy trắng viền mực) bắn quanh đầu
        for (x, y) in ((mx - 120, my_ - 20), (mx - 140, my_ + 30), (mx + 150, my_ - 40), (mx - 100, my_ - 80)):
            P = muot([(x, y - 16), (x + 7, y), (x, y + 6), (x - 7, y)], 2, kin=True)
            tr.sang(lambda v, P=P: v.poly(P), (x - 12, y - 20, x + 12, y + 10), mau=TRANG)
            tr.muc(lambda v, P=P: v.duong(P + [P[0]], 2.0), (x - 12, y - 20, x + 12, y + 10), a=0.9)
    # BỐN TRỐNG ĐỒNG rền (sau → trước)
    _trong(tr, 200, 488, 5.0, "sang", seed=1)
    _trong(tr, 700, 530, 5.2, "sang", seed=2)
    _trong(tr, 860, 760, 7.6, "sang", seed=3)
    # Long Quân giơ dùi (khung ném đầu: tay giơ cao) sau trống trước trái
    lq = Tranh(TW, TH, ss=2, seed=1607, giay=None, toi_mep=0.0)
    ti = 1.05
    lx, ly, i_lq = 196, 712, 6
    long_quan(lq, lx, ly, ti, i=i_lq)
    try:
        dui, ed = _khung_to("nhan_vat/dui_trong.png", 0)
        e_lq = _khung()["nhan_vat/long_quan.png"]
        nx, ny = e_lq["neo_tay"][i_lq]
        ch = e_lq["chan"]
        _dan(lq, dui, lx + (nx - ch[0]) * ti, ly + (ny - ch[1]) * ti, -150.0, ti * 1.3, tuple(ed["neo_cam"][0]))
    except (KeyError, OSError, IndexError):
        pass
    _ghep(tr, lq)
    _trong(tr, 360, 778, 7.8, "sang", seed=4)
    D3.duong_xi(tr, 30, 776, k=5.0, seed=21, a=0.85, co=1.1)
    D3.duong_xi(tr, 620, 776, k=4.4, seed=22, a=0.8)
    D3.canh_la(tr, -10, 10, k=3.6, goc=0.45, dai=70, seed=23, cong=0.3)
    return tr.rgba()


# ---------------------------------------------------------------- t7 Dạy dân

def _nguoi_lam(tr, x, y, k, tu_the, lat=False):
    """Người làm ruộng / hái dâu — bóng mực đội mũ lông chim thấp (người trên trống đồng), (x, y) = chân. tu_the: cay (cúi cấy mạ),
    cuoc (giơ cuốc), hai (hái dâu, gùi sau lưng), goi (hai tay khum miệng gọi), nhin (đứng nhìn, tay chỉ)."""
    H = Hinh(Bien(x, y, k, lat=lat), 0.0)
    if tu_the == "cay":
        H.net([(-1.5, -11), (-4.5, -5), (-4.2, 0)], 1.6, 1.2)              # chân sau
        H.net([(-0.5, -11), (1.5, -5), (2.6, 0)], 1.6, 1.2)                # chân trước
        H.net([(-1.8, -11.5), (2.4, -14.6), (5.6, -15.4)], 3.4, 2.6, muot_n=3)   # lưng cúi
        H.khoi(tron(-1.2, -10.6, 2.6, 2.2))                                # hông (váy ngắn)
        H.khoi(tron(8.2, -14.4, 2.2, 2.0))                                 # đầu cúi
        for j in range(5):                                                  # mũ lông chim toả lên sau
            a = math.radians(-150 + j * 16)
            H.net([(8.0, -16.0), (8.0 + math.cos(a) * 9, -16.0 + math.sin(a) * 9)], 0.8, 0.2)
        H.net([(5.0, -14.6), (6.6, -9.0), (7.6, -3.6)], 1.0, 0.8)          # tay cắm mạ xuống nước
        H.net([(4.0, -14.0), (2.6, -9.6), (4.6, -8.0)], 1.0, 0.8)          # tay ôm bó mạ
        for d in (-1.2, 0, 1.2):
            H.net([(7.6 + d * 0.3, -3.4), (7.6 + d, -7.0)], 0.5, 0.2)
        H.khac([(-0.4, -12.6), (4.2, -15.0)], 0.3, het=True)
    elif tu_the == "cuoc":
        H.khoi(muot([(-2.6, -2), (-3, -10), (-1.6, -15), (2, -15), (3, -10), (2.6, -2)], 3, kin=True))
        H.khoi(tron(0.3, -17.5, 2.3))
        for j in range(5):
            a = math.radians(-150 + j * 18)
            H.net([(0.5, -19.5), (0.5 + math.cos(a) * 9, -19.5 + math.sin(a) * 9)], 0.8, 0.2)
        H.net([(-2, -2), (-3.5, 0)], 1.2)
        H.net([(2, -2), (3.5, 0)], 1.2)
        H.net([(1.5, -13), (6, -18), (10, -24)], 0.9, 0.7)          # cán cuốc giơ cao
        H.khoi([(9, -25.5), (14, -24), (13.5, -21), (10.5, -22.5)])
        H.khac([(-1.6, -9), (1.6, -9)], 0.3, het=True)
    elif tu_the == "hai":
        H.khoi(muot([(-2.6, -2), (-3, -10), (-1.6, -15), (2, -15), (3, -10), (2.6, -2)], 3, kin=True))
        H.khoi(tron(0.3, -17.5, 2.3))
        for j in range(5):
            a = math.radians(-150 + j * 18)
            H.net([(0.5, -19.5), (0.5 + math.cos(a) * 9, -19.5 + math.sin(a) * 9)], 0.8, 0.2)
        H.phan([(-7.5, -14), (-3, -14), (-3.4, -5), (-7, -5)], GO_SANG, vien=0.6)     # gùi
        for yy in (-12, -9.5, -7):
            H.net([(-7.3, yy), (-3.2, yy)], 0.3)
        H.net([(-2, -2), (-3.5, 0)], 1.2)
        H.net([(2, -2), (3.5, 0)], 1.2)
        H.net([(2, -13), (6, -15), (8, -18)], 0.9, 0.7)
        H.khac([(-1.6, -9), (1.6, -9)], 0.3, het=True)
    elif tu_the == "goi":
        H.khoi(muot([(-2.6, -2), (-3, -10), (-1.6, -15), (2, -15), (3, -10), (2.6, -2)], 3, kin=True))
        H.khoi(tron(0.6, -17.5, 2.3))
        for j in range(5):
            a = math.radians(-150 + j * 18)
            H.net([(0.5, -19.5), (0.5 + math.cos(a) * 9, -19.5 + math.sin(a) * 9)], 0.8, 0.2)
        H.net([(-2, -2), (-3.5, 0)], 1.2)
        H.net([(2, -2), (3.5, 0)], 1.2)
        for d in (-1.0, 1.0):                                      # hai tay khum quanh miệng
            H.net([(1.5, -13.5 + d), (3.6, -16.5 + d * 0.6), (3.4, -17.6 + d * 1.2)], 0.9, 0.7)
        H.khac([(-1.6, -9), (1.6, -9)], 0.3, het=True)
    else:
        H.khoi(muot([(-2.6, -2), (-3, -10), (-1.6, -15), (2, -15), (3, -10), (2.6, -2)], 3, kin=True))
        H.khoi(tron(0.3, -17.5, 2.3))
        for j in range(5):
            a = math.radians(-150 + j * 18)
            H.net([(0.5, -19.5), (0.5 + math.cos(a) * 9, -19.5 + math.sin(a) * 9)], 0.8, 0.2)
        H.net([(-2, -2), (-3.5, 0)], 1.2)
        H.net([(2, -2), (3.5, 0)], 1.2)
        H.net([(2, -13), (7, -12), (10, -13)], 0.9, 0.7)
        H.khac([(-1.6, -9), (1.6, -9)], 0.3, het=True)
    H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)


def _bui_dau(tr, x, y, k, seed):
    """Bụi dâu tằm: gốc mực + chùm lá tim rêu/lục viền mực, quả dâu chín mực + son."""
    rnd = random.Random(seed)
    H = Hinh(Bien(x, y, k), 0.6, seed)
    for s in (-1, 0, 1):
        H.net([(s * 1.2, 0), (s * 4.5, -9), (s * 5.5, -14)], 0.9, 0.5)
    for _ in range(14):
        a = rnd.uniform(-math.pi, 0)
        r = rnd.uniform(3, 8)
        lx, ly = math.cos(a) * r * 1.1, -10 + math.sin(a) * r * 0.8
        g = rnd.uniform(0, 6.28)
        c, s_ = math.cos(g), math.sin(g)
        tim = [(0, 2.6), (2.6, 0.2), (2.2, -1.8), (0.8, -2.2), (0, -1.0), (-0.8, -2.2), (-2.2, -1.8), (-2.6, 0.2)]
        H.phan(muot([(lx + px * c - py * s_, ly + px * s_ + py * c) for px, py in tim], 2, kin=True), rnd.choice((REU, LUC)), vien=0.45)
    for _ in range(6):
        bx, by = rnd.uniform(-6, 6), rnd.uniform(-14, -5)
        H.phan(tron(bx, by, 0.9, 1.3, n=8), rnd.choice((MUC, SON)), vien=0.3)
    H.in_len(tr, nen_giay=True, lech=(0, 0), lo=0.3)


def t7_day_dan() -> np.ndarray:
    """Dạy dân (03 §1.3, lời khóa M4): ngày yên; ruộng nước mới cấy (mạ lục trong ô chàm nhạt), dân đội mũ lông chim cấy, cuốc, hái dâu;
    nương dâu tằm; làng nhà sàn Đông Sơn trên gò. Long Quân đứng trên ngọn sóng ở bến sông (phải), giơ tay dạy rồi trở về thủy phủ (xoáy
    nước rồng dưới chân); trên bờ một người khum tay gọi "Bố ơi!" (vòng tiếng in)."""
    tr = Tranh(TW, TH, ss=2, seed=1701, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 150, 130, 66, sang=0.4, quang=False)
    _may(tr, ((380, 90, 1.0), (600, 140, 0.8)))
    for (x, y, k, g) in ((520, 200, 3.4, -0.1), (600, 170, 2.8, -0.15), (680, 210, 2.6, -0.05)):
        H = Hinh(Bien(x, y, k, goc=g), 0.0)
        M._chim_bay(H)
        H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    tr.muc(lambda v: v.poly([(0, 330), (120, 270), (230, 300), (330, 250), (450, 296), (560, 270), (700, 316), (820, 286), (1024, 320),
                             (1024, 350), (0, 350)]), (0, 240, 1024, 354), a=0.35)
    # gò làng (trái) + nhà sàn
    _nui(tr, [(0, 420), (60, 360), (180, 330), (330, 350), (430, 400), (460, 430), (0, 440)], 1702, mau=GIAY_TOI, gach=True)
    M.nha_san(tr, 140, 372, k=2.2, rong=1.0, kieu="mat_trong", bong=False, seed=71)
    M.nha_san(tr, 300, 376, k=1.9, rong=0.8, kieu="mat_trong", bong=False, seed=72)
    D.cot_chim(tr, 400, 410, k=2.0, bong=False)
    _dat(tr, 352, 1703, mau=GIAY_TOI, a=0.85)
    # RUỘNG NƯỚC: các ô chàm nhạt bờ mực, hàng mạ lục
    h, w = tr.h, tr.w
    o = [[(20, 470), (330, 450), (360, 540), (20, 580)], [(350, 450), (640, 440), (650, 530), (370, 540)],
         [(20, 600), (370, 560), (400, 690), (20, 730)], [(390, 560), (660, 550), (680, 680), (420, 690)]]
    for j, P in enumerate(o):
        Q = run(P, 1.4, 10, 70 + j)
        m, x0, y0 = tr.mat_na(lambda v, Q=Q: v.poly(Q), (0, 420, 700, 760))
        tr.phu(m, x0, y0, CHAM_NHAT, 0.85, mep=0.3)
        tr.muc(lambda v, Q=Q: v.duong(Q + [Q[0]], 5.0), (0, 420, 700, 760), a=1.0)
        ys = [p[1] for p in P]
        xs = [p[0] for p in P]
        hang = 4 if j < 2 else 5
        for r in range(hang):
            yy = min(ys) + 20 + r * (max(ys) - min(ys) - 30) / hang
            for xx in range(int(min(xs)) + 24, int(max(xs)) - 20, 26):
                if not (j in (1, 3) and xx > max(xs) - 140 and r < 2):   # ô đang cấy dở
                    tr.mau(lambda v, xx=xx, yy=yy: (v.net([(xx, yy), (xx - 5, yy - 14)], 2.6, 0.6), v.net([(xx, yy), (xx + 5, yy - 13)], 2.6, 0.6),
                                                    v.net([(xx, yy), (xx, yy - 16)], 2.6, 0.6)), (xx - 10, yy - 20, xx + 10, yy + 4), LUC,
                           a=1.0, lech=(0, 0), van=0.1)
    # người cấy, cuốc
    _nguoi_lam(tr, 560, 500, 4.0, "cay", lat=True)
    _nguoi_lam(tr, 590, 650, 5.0, "cay", lat=True)
    _nguoi_lam(tr, 230, 690, 5.2, "cay")
    _nguoi_lam(tr, 120, 560, 4.4, "cuoc")
    # NƯƠNG DÂU (giữa phải) + người hái
    for j, (x, y, k) in enumerate(((700, 450, 3.6), (790, 440, 3.4), (870, 420, 3.0), (720, 520, 4.4), (840, 505, 4.0))):
        _bui_dau(tr, x, y, k, 80 + j)
    _nguoi_lam(tr, 780, 520, 4.4, "hai")
    # SÔNG (phải dưới) + Long Quân trên sóng trở về thủy phủ
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    xx = np.arange(w, dtype=np.float32)[None, :] * np.ones((h, 1), np.float32)
    nn = nhieu_muot(h, w, 40, 1704) - 0.5
    m_s = ((xx + (yy - 400) * 0.5 > 940 + nn * 40) & (yy > 370)).astype(np.float32)
    duc = C.hoa_van_song(tr, 1705, 80.0, 30.0, vong_day=True)
    C.in_vung(tr, m_s * (1 - duc * 0.8), CHAM, 0.95, van=0.3)
    tr.muc(lambda v: v.poly(muot([(820, 768), (840, 710), (890, 680), (950, 674), (1000, 700), (985, 726), (955, 718), (945, 744),
                                  (990, 768)], 4, kin=True)), (800, 650, 1020, 768), a=1.0)
    tr.sang(lambda v: v.net(xoan(950, 712, 22, 1.6, 36, goc=0.4), 3.2, 1.0), (910, 670, 1000, 750), mau=TRANG, a=1.0)
    for i in range(5):
        tr.sang(lambda v, i=i: v.net([(840 + i * 20, 732 + i * 4), (864 + i * 20, 712 + i * 3), (880 + i * 22, 722 + i * 4)], 2.4, 0.6),
                (820, 680, 1000, 760), mau=GIAY, a=0.9)
    lq = Tranh(TW, TH, ss=2, seed=1706, giay=None, toi_mep=0.0)
    long_quan(lq, 912, 694, 0.82, i=6, lat=True)
    _ghep(tr, lq)
    # người gọi "Bố ơi!" trên bờ sông, vòng tiếng in hướng ra sông
    gx, gy = 712, 690
    _nguoi_lam(tr, gx, gy, 5.0, "goi")
    for j in range(3):
        r = 26 + j * 18
        arc = [(gx + 18 + math.cos(a) * r, gy - 80 + math.sin(a) * r) for a in np.linspace(-0.7, 0.7, 14)]
        tr.muc(lambda v, arc=arc: v.net(arc, 0, wfn=lambda t: 3.6 * math.sin(math.pi * t) ** 0.6), (gx, gy - 150, gx + 120, gy), a=0.9)
    _co(tr, 768, 1708, x0=0, x1=760, n=70, cao=(30, 64))
    return tr.rgba()


# ---------------------------------------------------------------- t8 Gặp Âu Cơ

def _au_co(tr, x, y, k, lat=False):
    """Âu Cơ (03 §1.4): dáng người lớn đứng thẳng, áo lông chim trắng dài kín tới mắt cá (tầng lông chĩa xuống), đai nghệ răng cưa, mũ
    lông chim trắng cao, tóc mực dài sau lưng, mặt giấy trơn (hai nét mắt khép), tay trước cầm một bông hoa son dâng ra — trang nghiêm,
    không dục hóa. (x, y) = chân; mặt nhìn +x."""
    H = Hinh(Bien(x, y, k, lat=lat), 0.8)

    def long_vu(x0, y0, x1, y1, w, mau=TRANG):
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L * w, dx / L * w
        H.phan([(x0, y0), (x0 + dx * 0.35 + nx, y0 + dy * 0.35 + ny), (x1, y1), (x0 + dx * 0.35 - nx, y0 + dy * 0.35 - ny)], mau, vien=0.45)
        H.net([(x0, y0), (x0 + dx * 0.85, y0 + dy * 0.85)], 0.25, 0.1)
    # mũ lông (sau đầu)
    for j in range(7):
        a = math.radians(-128 + j * 12)
        L = 15 - abs(j - 3) * 1.2
        long_vu(-0.5, -52, -0.5 + math.cos(a) * L, -52 + math.sin(a) * L, 1.3, TRANG if j % 2 else GIAY)
    # tóc dài sau lưng
    H.khoi(muot([(1.5, -54), (-3.5, -54), (-5.8, -48), (-6.6, -36), (-7.4, -26), (-5.4, -24), (-3.4, -32), (-1.6, -44)], 3, kin=True))
    # tay sau
    H.phan(net_poly([(-2.0, -40), (-4.6, -32), (-4.0, -25)], 2.4, 1.8), TRANG, vien=0.6)
    # thân áo dài: hẹp vai, loe gấu, kín tới mắt cá
    ao = muot([(-3.6, -42), (3.4, -42), (4.4, -34), (5.4, -18), (7.6, -2), (5.2, 0.6), (-5.6, 0.6), (-8.6, -1.4), (-6.0, -18), (-4.8, -34)],
              3, kin=True)
    H.phan(ao, TRANG)
    H.gach(ao, khoang=1.1, day=0.34, tu=0.7)
    for t, yy in enumerate((-32, -24, -16, -8)):
        wv = 4.0 + t * 1.4
        n = 4 + t
        for i in range(n):
            xx = -wv + 2 * wv * (i + 0.5) / n
            long_vu(xx + 0.3, yy, xx - 0.3 - t * 0.2, yy + 5.4, 0.8, TRANG if (i + t) % 2 else GIAY)
    # đai nghệ răng cưa + vạt son
    H.phan([(-4.6, -31), (4.6, -31), (4.8, -28.6), (-4.8, -28.6)], NGHE, vien=0.5)
    for i in range(6):
        xx = -4.2 + i * 1.6
        H.khac([(xx, -28.8), (xx + 0.8, -30.6), (xx + 1.6, -28.8)], 0.25, het=True)
    # vai lông
    H.phan(muot([(-4.4, -43), (4.0, -43), (5.2, -39), (0, -37.6), (-5.4, -39)], 2, kin=True), GIAY, vien=0.6)
    for xx in (-3, -1, 1, 3):
        H.net([(xx, -42.4), (xx - 0.3, -39)], 0.28, 0.1)
    # chân (mắt cá) dưới gấu
    for xx in (-1.6, 2.0):
        H.khoi([(xx - 0.8, 0.4), (xx + 1.0, 0.4), (xx + 1.6, 2.0), (xx - 1.0, 2.0)])
    # cổ + đầu (mặt giấy trơn nhìn nghiêng phải), tóc mái ôm mặt
    H.phan([(-0.8, -46), (1.6, -46), (1.4, -42.6), (-1.0, -42.6)], GIAY, vien=0.5)
    H.phan(tron(0.8, -49.6, 3.0, 3.6, n=18, goc=0.15), GIAY, vien=0.8)
    H.khoi(muot([(-2.4, -50), (-1.8, -53), (1.0, -53.8), (3.6, -52.4), (3.8, -51), (1.0, -51.8), (-1.0, -50.6), (-1.6, -46.6)], 2, kin=True))
    H.net(cung(2.4, -49.6, 0.7, math.radians(20), math.radians(160), 6), 0.35)       # mắt khép
    H.phan(tron(2.9, -47.4, 0.45, 0.28, n=8), SON, vien=0.0)
    H.phan([(-3.0, -53.6), (3.4, -53.6), (3.6, -52.2), (-3.2, -52.2)], NGHE, vien=0.45)  # vòng trán nghệ
    # tay trước dâng hoa
    vai, khuyu, tay = (2.6, -40), (6.6, -33), (10.6, -36)
    H.phan(net_poly([vai, khuyu, tay], 2.4, 1.6), TRANG, vien=0.6)
    for j in range(4):
        t = 0.2 + j * 0.2
        px, py = vai[0] + (khuyu[0] - vai[0]) * t, vai[1] + (khuyu[1] - vai[1]) * t
        long_vu(px, py + 1, px - 0.6, py + 5.4, 0.7)
    H.phan(tron(tay[0] + 0.4, tay[1], 0.9, n=8), GIAY, vien=0.5)
    H.net([(tay[0] + 0.6, tay[1]), (tay[0] + 1.8, tay[1] - 4.5)], 0.35)
    for i in range(6):
        a = i / 6 * math.tau
        H.phan(tron(tay[0] + 1.8 + math.cos(a) * 1.5, tay[1] - 5.6 + math.sin(a) * 1.5, 1.1, 0.8, n=8, goc=a), SON, vien=0.35)
    H.phan(tron(tay[0] + 1.8, tay[1] - 5.6, 0.7, n=8), NGHE, vien=0.3)
    H.in_len(tr, nen_giay=True, lech=(1.2, 0.8), lo=0.3)


def _long_quan_trai(tr, x, y, k, lat=False):
    """Long Quân hóa chàng trai tuấn tú (03 §1.3 t8; 03 §1.4 bộ màu): dáng người lớn bước múa, mũ lông mực mút nghệ + vòng trán nghệ như
    hình người chơi, tóc búi, thân giấy xăm xoắn mực, áo choàng chàm bay sau, khố son tam giác, vòng đồng nghệ; trống đồng nhỏ đeo hông,
    tay giơ dùi đánh. Mặt giấy trơn hai nét mắt. (x, y) = chân sau; mặt nhìn +x."""
    H = Hinh(Bien(x, y, k, lat=lat), 0.8)
    # áo choàng chàm bay sau lưng
    ac = muot([(-1.6, -43), (2.6, -43), (0.4, -30), (-4.0, -16), (-9.0, -8), (-13, -12), (-10.6, -20), (-12.6, -26), (-8.4, -34), (-6, -40)],
              3, kin=True)
    H.phan(ac, CHAM)
    H.gach(ac, khoang=1.0, day=0.36, tu=0.4)
    for i in range(4):
        H.khac([(-3 - i * 2, -38 + i * 3), (-7 - i * 1.6, -22 + i * 3)], 0.3, het=True)
    # mũ lông mực mút nghệ (như mũ người chơi)
    for j in range(7):
        a = math.radians(-138 + j * 16)
        L = 14 - abs(j - 3) * 1.0
        x0_, y0_ = 0.6, -52
        x1_, y1_ = x0_ + math.cos(a) * L, y0_ + math.sin(a) * L
        H.net([(x0_, y0_), (x1_, y1_)], 1.6, 0.8)
        H.phan([(x1_ + math.cos(a) * 3.4, y1_ + math.sin(a) * 3.4), (x1_ - math.sin(a) * 1.3, y1_ + math.cos(a) * 1.3),
                (x1_ + math.sin(a) * 1.3, y1_ - math.cos(a) * 1.3)], NGHE, vien=0.4)
    # chân: sau thẳng, trước co nhấc (bước múa)
    H.phan(net_poly([(-1.2, -20), (-1.8, -10), (-1.4, 0)], 3.4, 2.4), GIAY, vien=0.7)
    H.phan(net_poly([(2.0, -20), (6.2, -12), (4.6, -4.6)], 3.4, 2.4), GIAY, vien=0.7)
    H.khoi([(-3, -0.6), (0.6, -0.6), (1.2, 1.0), (-3, 1.0)])
    H.khoi([(3.2, -5.2), (6.6, -4.4), (6.6, -3.0), (3.0, -3.6)])
    for (px, py) in ((-1.6, -6), (5.0, -8.6)):
        H.phan(tron(px, py, 1.4, 0.7, n=8), NGHE, vien=0.4)
    # thân trần xăm
    than = muot([(-4.6, -42.4), (4.8, -42.4), (4.8, -33), (3.8, -24), (-3.4, -24), (-4.4, -33)], 3, kin=True)
    H.phan(than, GIAY)
    H.khac(xoan(-0.6, -35.5, 2.0, 1.4, 16), 0.32)
    H.khac(xoan(1.6, -29.0, 1.6, 1.3, 14, goc=1.0), 0.32)
    H.phan([(-4.2, -41), (4.2, -41), (3.8, -39), (-3.8, -39)], NGHE, vien=0.45)       # vòng cổ đồng
    # khố son tam giác răng cưa
    kho = [(-3.4, -25), (3.8, -25), (4.2, -19), (2.6, -14.6), (0.4, -17), (-1.6, -14.6), (-3.6, -19)]
    H.phan(kho, SON)
    H.phan([(-3.6, -25.6), (4.0, -25.6), (4.0, -23.6), (-3.6, -23.6)], NGHE, vien=0.45)
    for i in range(4):
        xx = -2.8 + i * 1.7
        H.khac_poly([(xx, -22.6), (xx + 1.4, -22.6), (xx + 0.7, -20.4)], het=True)
    # trống đồng nhỏ đeo hông (trước), dây đeo chéo
    H.net([(-3.2, -41), (4.6, -24)], 0.4)
    tx, ty = 6.4, -22.0
    H.phan([(tx - 3.6, ty - 1), (tx + 3.6, ty - 1), (tx + 3.0, ty + 3.6), (tx - 3.0, ty + 3.6)], NGHE, vien=0.6)
    H.gach([(tx - 3.6, ty - 1), (tx + 3.6, ty - 1), (tx + 3.0, ty + 3.6), (tx - 3.0, ty + 3.6)], khoang=0.7, day=0.3, tu=0.5)
    H.phan(tron(tx, ty - 1, 3.8, 1.5, n=18), NGHE, vien=0.6)
    H.khac(tron(tx, ty - 1, 1.6, 0.6, n=12) + [tron(tx, ty - 1, 1.6, 0.6, n=12)[0]], 0.2, het=True)
    # tay sau đỡ trống, tay trước giơ dùi
    H.phan(net_poly([(-3.6, -40), (-1.6, -31), (3.4, -24.4)], 2.6, 1.9), GIAY, vien=0.6)
    vai, khuyu, tay = (3.6, -40), (8.4, -42.6), (9.8, -48)
    H.phan(net_poly([vai, khuyu, tay], 2.6, 1.9), GIAY, vien=0.6)
    for (px, py) in ((-1.4, -33), (8.0, -42.6)):
        H.phan(tron(px, py, 1.2, 0.8, n=8), NGHE, vien=0.4)
    H.phan(net_poly([(tay[0], tay[1]), (tay[0] + 3.2, tay[1] - 6)], 0.9, 0.7), GO_SANG, vien=0.5)
    H.phan(tron(tay[0] + 3.6, tay[1] - 6.8, 1.6, 1.3, n=10), SON, vien=0.5)
    # cổ + đầu (tóc búi, mặt giấy nhìn phải)
    H.phan([(-0.8, -45.6), (1.6, -45.6), (1.4, -42), (-1.0, -42)], GIAY, vien=0.5)
    H.phan(tron(0.8, -49.4, 3.0, 3.5, n=18, goc=0.15), GIAY, vien=0.8)
    H.khoi(muot([(-2.4, -48), (-2.2, -52.4), (0.8, -53.6), (3.6, -52.4), (3.8, -51), (0.6, -51.4), (-1.2, -49.6)], 2, kin=True))
    H.khoi(tron(-2.2, -53.2, 1.6, 1.3, n=10))
    H.phan([(-3.0, -53.6), (3.6, -53.6), (3.8, -52.0), (-3.2, -52.0)], NGHE, vien=0.45)
    H.phan(tron(1.0, -51.0, 0.35, n=6), SON, vien=0.0)                                  # chấm son giữa trán (như hình người chơi)
    H.net([(1.6, -49.6), (3.2, -49.8)], 0.4)                                             # mắt (nét ngang)
    H.in_len(tr, nen_giay=True, lech=(1.2, 0.8), lo=0.3)


def _hoa(tr, x, y, k, kieu, seed, cao=1.0):
    """Hoa thơm cỏ lạ (khắc): cuống mực + 2–3 lá lục viền mực + bông. kieu: sao (hoa sao tám cánh son, nhụy nghệ — sao trống đồng),
    sen (búp sen son), chuong (chùm chuông nghệ rủ), tuyet (cúc trắng nhiều cánh)."""
    rnd = random.Random(seed)
    H = Hinh(Bien(x, y, k), 0.6, seed)
    hc = -16 * cao
    cong = rnd.uniform(-2.5, 2.5)
    H.net([(0, 0), (cong, hc * 0.5), (cong * 0.6, hc)], 0.7, 0.45, muot_n=3)
    for j in range(rnd.randint(2, 3)):
        yy = hc * rnd.uniform(0.15, 0.6)
        s = 1 if j % 2 else -1
        la = [(cong * 0.4, yy), (s * 3, yy - 2.4), (s * 6.5, yy - 1.5), (s * 3.4, yy + 0.4)]
        H.phan(muot(la, 2, kin=True), LUC if j % 2 else REU, vien=0.45)
        H.khac([(cong * 0.4 + s * 0.6, yy - 0.5), (s * 5.2, yy - 1.5)], 0.2, het=True)
    bx, by = cong * 0.6, hc
    if kieu == "sao":
        H.phan(sao_poly(bx, by, 8, 4.6, 1.8), SON, vien=0.5)
        H.phan(tron(bx, by, 1.4, n=10), NGHE, vien=0.4)
        H.khac(tron(bx, by, 0.5, n=6), 0.2, het=True)
    elif kieu == "sen":
        H.phan(muot([(bx, by - 5.6), (bx + 2.6, by - 1.6), (bx + 1.8, by + 1.6), (bx - 1.8, by + 1.6), (bx - 2.6, by - 1.6)], 3, kin=True),
               SON, vien=0.5)
        H.khac([(bx, by - 4.4), (bx, by + 1.0)], 0.3, het=True)
        H.phan([(bx - 3.6, by + 0.6), (bx - 1.6, by + 1.8), (bx - 2.0, by - 1.6)], SON_NHAT, vien=0.4)
        H.phan([(bx + 3.6, by + 0.6), (bx + 1.6, by + 1.8), (bx + 2.0, by - 1.6)], SON_NHAT, vien=0.4)
    elif kieu == "chuong":
        for j in range(4):
            px, py = bx + (j - 1.5) * 2.2, by + 1.2 + abs(j - 1.5) * 0.8
            H.net([(bx, by), (px, py)], 0.3)
            H.phan([(px - 1.0, py), (px + 1.0, py), (px + 1.4, py + 2.6), (px - 1.4, py + 2.6)], NGHE, vien=0.4)
    else:
        for i in range(12):
            a = i / 12 * math.tau
            H.phan(tron(bx + math.cos(a) * 2.4, by + math.sin(a) * 2.4, 1.6, 0.6, n=8, goc=a), TRANG, vien=0.35)
        H.phan(tron(bx, by, 1.2, n=8), NGHE, vien=0.4)
    H.in_len(tr, nen_giay=True, lech=(0.8, 0.5), lo=0.3)


def t8_au_co() -> np.ndarray:
    """Gặp Âu Cơ (03 §1.3, lời khóa M4; doi-chieu-lncq §9.2 dòng 12–15): núi cao phương Bắc (trái) — Âu Cơ vừa xuống tới đồng hoa phương
    Nam, tay dâng bông hoa; Long Quân hóa chàng trai tuấn tú (phải) bước múa, đánh trống đồng đeo hông, đoàn người đội lông chim theo sau
    thổi khèn, đánh trống (行歌鼓吹); sông nước quê thủy phủ của chàng ở dải xa bên phải. Tiền cảnh đồng hoa thơm cỏ lạ; mặt trời trống đồng
    giữa trời, đôi chim Lạc bay qua. Trang nghiêm, ấm, không gợi dục."""
    tr = Tranh(TW, TH, ss=2, seed=1801, giay=GIAY, toi_mep=0.12)
    D.mat_trong(tr, 512, 150, 84, sang=0.45, quang=False)
    _may(tr, ((250, 110, 1.0), (720, 80, 0.9), (840, 170, 0.7)))
    for (x, y, k, g, lat) in ((330, 56, 2.8, 0.1, False), (690, 46, 2.8, -0.1, True)):
        H = Hinh(Bien(x, y, k, lat=lat, goc=g), 0.0)
        M._chim_bay(H)
        H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    # núi phương Bắc (trái, cao) + núi xa
    tr.muc(lambda v: v.poly([(300, 380), (420, 330), (540, 350), (660, 316), (800, 350), (1024, 330), (1024, 400), (300, 400)]),
           (290, 300, 1024, 404), a=0.32)
    _nui(tr, [(0, 520), (0, 120), (60, 90), (110, 140), (170, 70), (240, 150), (300, 200), (350, 260), (420, 330), (480, 400), (540, 470),
              (300, 520)], 1802, mau=GIAY_TOI)
    for i in range(7):
        x = 60 + i * 50
        y = 160 + (i % 3) * 30
        tr.sang(lambda v, x=x, y=y: v.net([(x, y), (x - 20, y + 110 + (i * 13 % 50))], 2.2, 0.5), (x - 50, y - 10, x + 20, y + 200),
                mau=GIAY, a=0.6)
    # đồng phương Nam
    _dat(tr, 430, 1803, mau=GIAY_TOI, a=0.55)
    # sông nước quê thủy phủ (dải phải, sau đoàn người)
    h, w = tr.h, tr.w
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    xx = np.arange(w, dtype=np.float32)[None, :] * np.ones((h, 1), np.float32)
    nn = nhieu_muot(h, w, 40, 1804) - 0.5
    m_s = ((yy > 398) & (yy < 476 + nn * 36 - (xx - 1024) * 0.06) & (xx > 790 + nn * 50)).astype(np.float32)
    duc = C.hoa_van_song(tr, 1805, 80.0, 30.0, vong_day=True)
    C.in_vung(tr, m_s * (1 - duc * 0.8), CHAM, 0.95, van=0.3)
    # đoàn người theo Long Quân: thổi khèn, đánh trống (bóng mực, trên bờ sông)
    for j, (x, y, k) in enumerate(((880, 590, 4.8), (950, 560, 4.4), (1000, 530, 4.0), (840, 520, 3.6))):
        _nguoi_dan(tr, x, y - 13 * k, k, (0, 0, 1, 0)[j], lat=True)
    # vòng tiếng trống + nốt khèn (in) giữa hai người
    for j in range(3):
        r = 40 + j * 22
        arc = [(640 + math.cos(a) * r, 470 + math.sin(a) * r) for a in np.linspace(math.pi * 0.75, math.pi * 1.25, 14)]
        tr.mau(lambda v, arc=arc: v.net(arc, 0, wfn=lambda t: 4.0 * math.sin(math.pi * t) ** 0.6), (500, 380, 700, 560), NGHE, a=0.95,
               lech=(0, 0), van=0.1)
        tr.muc(lambda v, arc=arc: v.net(arc, 0, wfn=lambda t: 1.6 * math.sin(math.pi * t) ** 0.6), (500, 380, 700, 560), a=0.8)
    # hai nhân vật
    _au_co(tr, 330, 600, 7.6)
    _long_quan_trai(tr, 700, 610, 7.6, lat=True)
    # đồng hoa tiền cảnh
    rnd = random.Random(1806)
    kieu = ("sao", "sen", "chuong", "tuyet")
    for j in range(26):
        x = rnd.uniform(10, 1010)
        y = rnd.uniform(650, 770)
        if 420 < x < 600 and y < 700:
            continue
        _hoa(tr, x, y, rnd.uniform(3.4, 5.0), kieu[j % 4], 1810 + j, cao=rnd.uniform(0.8, 1.3))
    _co(tr, 768, 1807, n=90, cao=(24, 60), a=0.9)
    for j in range(10):
        x = rnd.uniform(20, 1000)
        y = rnd.uniform(700, 770)
        _hoa(tr, x, y, rnd.uniform(4.6, 6.0), kieu[(j + 1) % 4], 1840 + j, cao=rnd.uniform(0.6, 0.9))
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
         ("tranh/t3_hang_cao.png", "t3_hang_cao", "t3"), ("tranh/t4_dam_xac_cao.png", "t4_dam_xac_cao", "t4"),
         ("tranh/t5_cay_quy.png", "t5_cay_quy", "t5"), ("tranh/t6_chieng_trong.png", "t6_chieng_trong", "t6"),
         ("tranh/t7_day_dan.png", "t7_day_dan", "t7"), ("tranh/t8_au_co.png", "t8_au_co", "t8"))
_NGUON_GHEP = {"t1": "Ngư Tinh / Long Quân / sắt nung", "t2": "Ngư Tinh / Long Quân / sắt nung",
               "t3": "Hồ Tinh (thân, đuôi, người áo trắng, lửa cáo) / Long Quân", "t4": "Hồ Tinh / Long Quân",
               "t5": "Mộc Tinh (than_gam) / Long Quân", "t6": "Mộc Tinh (than_chay_a) / Long Quân / dùi / trống đồng (kg_trum_c3)",
               "t7": "Long Quân", "t8": "Đoàn người lông chim / chim Lạc (Âu Cơ và Long Quân hóa chàng trai vẽ riêng, dáng người lớn)"}
_DOT = {"t1": "D2, M2", "t2": "D2, M2", "t3": "story 005, M3", "t4": "story 005, M3"}


def sinh(chi: set[str] | None = None) -> list:
    """chi = tập mã tranh ('t1'…'t8', 'van_hoa') cần sinh; None = tất cả."""
    out = []
    for rel, fn_ten, ten in TRANH:
        if chi is not None and ten not in chi:
            continue
        fn = globals()[fn_ten]
        a = _giu(fn())
        chung.luu(a, rel)
        chung.dang_ky(rel, ti_le=0.25, khung=[TW, TH], khung_px=[TW, TH], cot=1, hang=1, loi="khac_go_hd",
                      ghi_chu=f"tranh truyện {ten} (05 §4.13) 256 × 192 logic ×4, Khắc gỗ & Mực HD "
                              f"({_DOT.get(ten, 'story 006, M4')}); đặt trong lòng "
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
