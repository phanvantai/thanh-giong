#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""mockup_tran.png 1080×1920 — phòng chương 1 "Vịnh Thuyền Đắm" đã thiết kế lại, khoảnh khắc giữa trận.

Bố cục phòng vẫn là lưới 16×26 ô (16 px logic): biển `~` lấn góc trên trái, ghềnh đá `#` mép phải/trên, xác thuyền `#` chéo,
2 cọc phơi lưới `#`, rạn san hô `#`, 3 tảng ghềnh; cửa đồng `D` giữa mép trên. Toạ độ dưới đây = px logic trong phòng.
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sm_core import P, Canvas, Pen, catmull, hx, smooth, mix, OUT
import sm_canh as C
import sm_fx as F
import sm_nv as N
from sm_ui import UI

S = 4                       # px máy / px logic (máy 1080 px)
W, H = 1080, 1920
TOP_SAFE = 18               # đệm vùng an toàn (lỗ camera) — logic
ROOM_X, ROOM_Y = 7, TOP_SAFE + 40   # góc phòng (logic)
PLAYER = (128, 362)


def ve_phong(cv: Canvas, pen: Pen, tx: C.Tex, seed=0, cua_mo=0.0):
    """Nền + đạo cụ phòng Vịnh Thuyền Đắm. Trả mặt nạ nước (cho hiệu ứng)."""
    # ── vùng nước ──
    sea_tl = [(-14, -24), (44, -24), (50, 10), (64, 32), (79, 60), (76, 96), (63, 128), (47, 156), (30, 182), (12, 198), (-14, 204)]
    sea_bot = [(-14, 404), (40, 398), (96, 409), (150, 402), (204, 406), (240, 398), (280, 404), (280, 470), (-14, 470)]
    sea_left = [(-14, 190), (-1, 190), (-3, 300), (-1, 420), (-14, 420)]
    m_nuoc = cv.mask([pen.T(catmull(sea_tl, 8)), pen.T(catmull(sea_bot, 8)), pen.T(sea_left)])
    yy = np.mgrid[0:cv.h, 0:cv.w][0]
    vung = (yy >= pen.oy - 30 * S).astype(np.float32)
    m_nuoc = m_nuoc * vung
    m_cat = np.clip(vung - m_nuoc, 0, 1)
    C.ve_nuoc(cv, tx, m_nuoc, S)
    C.ve_cat(cv, tx, m_cat, m_nuoc, S)
    # ── lối đá cổ từ cửa đồng xuống bãi ──
    C.ve_loi_da(cv, pen, tx, [(128, 24), (120, 80), (128, 150), (148, 220), (140, 290), (120, 360), (126, 430)], 26, 8.5, seed=2, phu=0.42, mask=m_cat)
    # ── trang trí sàn ──
    C.ve_manh_vo_trung(cv, pen, tx, (90, 250, 70, 60), seed=3, n=26, r=1.0, op=0.8)
    C.ve_manh_vo_trung(cv, pen, tx, (150, 320, 70, 60), seed=4, n=18, r=0.9, op=0.7)
    C.ve_manh_vo_trung(cv, pen, tx, (20, 330, 90, 60), seed=5, n=20, r=1.0, op=0.7)
    C.ve_sao_bien(cv, pen, tx, 104, 392, 3.2, 0.3)
    C.ve_sao_bien(cv, pen, tx, 226, 250, 2.6, 1.0)
    C.ve_sao_bien(cv, pen, tx, 170, 66, 2.4, 0.6)
    # lưới phơi giữa 2 cọc (lưới nằm trên cát, phần trên vắt lên cọc)
    C.ve_luoi(cv, pen, tx, [(54, 236), (76, 241), (100, 246), (106, 262), (92, 280), (70, 284), (50, 270), (46, 252)], seed=2)
    for (x, y, a) in ((86, 78, -2.6), (74, 132, -2.4), (58, 166, -2.3), (24, 210, -2.0), (60, 398, -1.4), (150, 400, -1.7), (236, 402, -1.9)):
        C.ve_rong_bien(cv, pen, tx, x, y, seed=int(x + y), n=5, L=10, ang=a)
    for i, box in enumerate(((140, 296, 44, 30), (60, 346, 40, 34), (196, 56, 40, 40), (20, 250, 20, 40))):
        C.ve_soi(cv, pen, tx, box, seed=i + 1, n=10)
    # ── đèn sàn (vũng sáng ấm từ cột lửa, lạnh từ nước) ──
    C.den(cv, pen, 140, 230, 175, P['cat3'] * 0.16)
    for (x, y) in ((92, 4), (164, 4)):
        C.den(cv, pen, x, y + 10, 80, P['son_tuoi'] * 0.55)
        C.den(cv, pen, x, y + 8, 36, P['vang3'] * 0.35)
    C.den(cv, pen, 34, 118, 60, P['son_sang'] * 0.40)   # Sứa Lửa
    C.den(cv, pen, PLAYER[0], PLAYER[1], 58, P['ngoc3'] * 0.22)
    # ── đạo cụ ──
    # cọc tre đăng cá trong nước
    for (x, y, h) in ((14, 44, 12), (24, 66, 13), (34, 88, 12), (44, 110, 11), (52, 132, 10)):
        C.ve_coc_tre(cv, pen, tx, x, y, h, 1.6, nuoc=True)
    # ghềnh đá: vách phải (cụm khối cắt to nhỏ xen nhau, vẽ từ trên xuống để khối dưới đè khối trên)
    rng = np.random.default_rng(seed + 9)
    rocks = []
    for y in range(-14, 416, 20):
        rocks.append(((266 + rng.random() * 6, y + rng.random() * 6), (14 + rng.random() * 6, 12 + rng.random() * 5)))
        if rng.random() < 0.55:
            rocks.append(((246 + rng.random() * 6, y + 8 + rng.random() * 8), (7 + rng.random() * 6, 6 + rng.random() * 4)))
    # vách trên (trừ chỗ cửa)
    for x in list(range(30, 104, 15)) + list(range(156, 262, 15)):
        rocks.append(((x + rng.random() * 4, -6 + rng.random() * 6), (10 + rng.random() * 4, 8 + rng.random() * 4)))
    # vách trái dưới
    for y in range(206, 404, 18):
        rocks.append(((-4 + rng.random() * 8, y + rng.random() * 6), (9 + rng.random() * 6, 9 + rng.random() * 4)))
    rocks.sort(key=lambda r: r[0][1])
    for i, (c, r) in enumerate(rocks):
        C.ve_da(cv, pen, tx, c=c, r=r, seed=100 + i, cao=0.8)
    C.ve_cua_dong(cv, pen, tx, 128, -2, 44, 26, mo=cua_mo)
    for x in (92, 164):
        C.ve_cot_dong(cv, pen, tx, x, 26, seed=x)
    # tảng ghềnh giữa phòng (chặn đạn) — mỗi tảng ≈ 1–2 ô
    C.ve_da(cv, pen, tx, c=(99, 99), r=(13, 10), seed=5)
    C.ve_da(cv, pen, tx, c=(110, 108), r=(6, 5), seed=15)
    C.ve_da(cv, pen, tx, c=(44, 313), r=(14, 10), seed=6)
    C.ve_da(cv, pen, tx, c=(198, 388), r=(14, 9), seed=7)
    # cọc phơi lưới
    C.ve_coc_tre(cv, pen, tx, 54, 240, 18, 2.0)
    C.ve_coc_tre(cv, pen, tx, 102, 250, 18, 2.0)
    # dây lưới vắt giữa 2 cọc
    for k in range(3):
        sag = 6 + k * 3
        m = pen.stroke(catmull([(54, 223 + k * 2), (78, 228 + sag + k * 2), (102, 233 + k * 2)], 8, closed=False), 0.35, 0)
        cv.fill(m, tx.get('vang'), 0.9)
    # xác thuyền
    C.ve_thuyen_dam(cv, pen, tx, 190, 150, rot=-24)
    # san hô
    C.ve_san_ho(cv, pen, tx, 222, 352, seed=3, size=1.1)
    C.ve_san_ho(cv, pen, tx, 238, 330, seed=8, size=0.8)
    C.ve_san_ho(cv, pen, tx, 22, 226, seed=11, size=0.7)
    return m_nuoc


def ve_tran(cv: Canvas, pen: Pen):
    s = S
    # ── báo trước (dưới nhân vật) ──
    F.vach_bao(cv, pen, (204, 300), (104, 364), w=7.0)                     # Cá Kiếm sắp húc
    F.vach_ngam(cv, pen, (116, 140), PLAYER[0:1] + (PLAYER[1] - 14,), 0.55)  # Tôm Binh ngắm
    F.no_mat_trong(cv, pen, 132, 222, R=27, k=1.0, seed=3, lop='duoi')
    # ── vòng chân + bóng ──
    F.vong_nguoi_choi(cv, pen, *PLAYER, r=9.5)
    sprites = []
    sk = 3.8  # cỡ quái (px máy / đv) — quái vẽ to hơn hitbox ~1,3× cho đọc hình
    sprites.append((150, lambda: F.dat_sprite(cv, pen, N.ve_tom_binh(sk, ngam=True, seed=1), 116, 150)))
    sprites.append((236, lambda: F.dat_sprite(cv, pen, N.ve_cua_da(sk * 1.05, seed=2), 132, 226)))
    sprites.append((214, lambda: F.dat_sprite(cv, pen, N.ve_tom_binh(sk, seed=3), 214, 214)))
    sprites.append((300, lambda: F.dat_sprite(cv, pen, N.ve_ca_kiem(sk * 1.05, seed=4), 210, 300, rot=-148 + 180, flip=True)))
    sprites.append((290, lambda: F.dat_sprite(cv, pen, N.ve_oc_muon_hon(sk, seed=5), 70, 286)))
    sprites.append((306, lambda: F.dat_sprite(cv, pen, N.ve_oc_muon_hon(sk, seed=6, nho=True), 90, 306)))
    sprites.append((PLAYER[1], lambda: F.dat_sprite(cv, pen, N.ve_long_quan(4.2, 'lung', seed=7), *PLAYER)))
    shadows = [(116, 152, 6), (132, 232, 9), (214, 216, 6), (210, 304, 8), (70, 290, 7), (90, 309, 4.5), (PLAYER[0], PLAYER[1] + 1, 7)]
    for (x, y, r) in shadows:
        F.bong_chan(cv, pen, x, y, r)
    # Sứa bay trên nước: bóng mờ dưới xa
    F.bong_chan(cv, pen, 36, 140, 6, op=0.35)
    # ── rắn nước (sau người) ──
    F.ran_nuoc(cv, pen, PLAYER[0], PLAYER[1] - 6, 19, math.radians(-160))
    for y, fn in sorted(sprites, key=lambda t: t[0]):
        fn()
    F.ran_nuoc(cv, pen, PLAYER[0], PLAYER[1] - 6, 19, math.radians(20), n=0)
    # Sứa Lửa sắp nổ (sáng lên)
    sua = N.ve_sua_lua(sk, sang=1.0, seed=8)
    F.dat_sprite(cv, pen, sua, 34, 118)
    cv.glow(pen.ell(34, 114, 10, 10), P['son_sang'], 6 * s, 0.25)
    # ── lao Đa Tia (3 tia song song) ──
    lao = N.ve_lao(s * 0.85)
    lao.anchor = (lao.w / 2, 4 * s * 0.85)
    for dx, y in ((-6, 288), (0, 280), (6, 288)):
        F.vet_lao(cv, pen, PLAYER[0] + dx, y, -90, 30)
        F.dat_sprite(cv, pen, lao, PLAYER[0] + dx, y)
    # một tia vừa trúng Tôm Binh A
    F.vet_lao(cv, pen, 117, 160, -96, 24)
    cv.fill(pen.ell(117, 156, 3.0, 2.5), P['vang4'], 0.9, 'add')
    cv.glow(pen.ell(117, 156, 2.5, 2.2), P['vang3'], 2.0 * s, 1.0)
    # ── kỹ năng: Chim Lạc Lửa lao xuống Cua Đá → nổ "mặt trống" ──
    F.no_mat_trong(cv, pen, 132, 222, R=27, k=1.0, seed=3, lop='tren')
    chim = F.ve_chim_lac_lua(3.4)
    trail = pen.stroke(catmull([(196, 150), (176, 176), (158, 198)], 8, closed=False), [0.5, 3.5, 5.0], 0)
    cv.glow(trail, P['son_sang'], 3 * s, 0.6)
    cv.fill(trail, P['vang3'], 0.35, 'add')
    F.dat_sprite(cv, pen, chim, 160, 196, rot=-(180 - 52))
    # ── đạn địch ──
    dA = N.ve_dan_dich(s, 'A', 3.1)
    dB = N.ve_dan_dich(s, 'B', 2.7)
    ux, uy = (PLAYER[0] - 214), (PLAYER[1] - 12 - 214)
    L = math.hypot(ux, uy); ux, uy = ux / L, uy / L
    for t in (26, 50, 74):
        F.dat_sprite(cv, pen, dA, 214 + ux * t, 214 + uy * t)
    F.dat_sprite(cv, pen, dA, 145, 330)       # viên vừa sượt qua → "Né!"
    for k in range(8):
        a = k / 8 * 2 * math.pi + 0.2
        F.dat_sprite(cv, pen, dB, 34 + math.cos(a) * 19, 114 + math.sin(a) * 17)
    # ── vỏ sò rơi ──
    for (x, y) in ((176, 318), (186, 326), (171, 331)):
        F.dat_sprite(cv, pen, N.ve_vo_so(s * 0.9, seed=x), x, y)
    # ── số sát thương ──
    F.so_sat_thuong(cv, pen, 146, 192, '126', 'chi_mang', 15)
    F.so_sat_thuong(cv, pen, 128, 120, "42", "thuong", 10)
    F.so_sat_thuong(cv, pen, 156, 344, 'Né!', 'ne', 9)


def main(out=None, luu=True):
    cv = Canvas(W, H, P['then'])
    pen = Pen(cv, ROOM_X * S, ROOM_Y * S, S)
    tx = C.Tex(cv, S, seed=1)
    ve_phong(cv, pen, tx)
    ve_tran(cv, pen)
    C.bloom(cv, 0.7, 0.45)
    C.grade(cv)
    C.vignette(cv, 0.42, 0.5, 0.55)
    ui = UI(cv, S)
    ui.hud(top=TOP_SAFE, hp=(86, 120), lk=1.0, phong=(7, 20), so=128)
    if luu:
        out = out or os.path.join(OUT, 'mockup_tran.png')
        cv.save(out, bg=P['then'])
    return cv


if __name__ == '__main__':
    import time
    t = time.time()
    main(sys.argv[1] if len(sys.argv) > 1 else None)
    print('xong', time.time() - t)
