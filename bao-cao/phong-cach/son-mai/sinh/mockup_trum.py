#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""mockup_trum.png 1080×1920 — phòng 20 "Cửa Biển": Long Quân HÓA RỒNG lao vào hàm Ngư Tinh (pha 2). Ảnh store số 1.

Sơ đồ c1_tru: hàng 1–8 là biển, bờ đá 9–24, 2 lò rèn L ở góc dưới. Ngư Tinh trồi đầu lên bờ (đòn B), thân có chân rết
uốn sau lưng trong biển. Rồng nước 4 đốt + đuôi, xóa đạn trong 16 px quanh đầu.
"""
from __future__ import annotations

import math
import os
import sys

import cv2
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sm_core import P, Canvas, Pen, catmull, hx, smooth, mix, dilate, text, tex_vang, tex_then, rac_vang, OUT, bezier
import sm_canh as C
import sm_fx as F
import sm_nv as N
from sm_ui import UI, rrect, rang_cua

S = 4
W, H = 1080, 1920
TOP_SAFE = 18
ROOM_X, ROOM_Y = 7, TOP_SAFE + 40


def chuoi(points, spacing):
    """Lấy các điểm cách đều dọc đường cong (cho chuỗi đốt)."""
    pts = catmull(points, 20, closed=False)
    out = [pts[0]]
    acc = 0.0
    for i in range(1, len(pts)):
        d = math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1])
        acc += d
        if acc >= spacing:
            out.append(pts[i])
            acc = 0.0
    return out


def goc(a, b):
    return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))


def ve_phong_trum(cv, pen, tx):
    shore = [(-14, -40), (284, -40), (284, 136), (246, 134), (206, 146), (166, 140), (126, 150), (86, 144), (46, 152), (-14, 144)]
    sea_bot = [(-14, 406), (60, 400), (130, 410), (200, 402), (284, 408), (284, 470), (-14, 470)]
    m_nuoc = cv.mask([pen.T(catmull(shore, 8)), pen.T(catmull(sea_bot, 8))])
    yy = np.mgrid[0:cv.h, 0:cv.w][0]
    vung = (yy >= pen.oy - 30 * S).astype(np.float32)
    m_nuoc *= vung
    m_cat = np.clip(vung - m_nuoc, 0, 1)
    C.ve_nuoc(cv, tx, m_nuoc, S, band=16.0)
    C.ve_cat(cv, tx, m_cat, m_nuoc, S)
    # phiến đá bờ (sàn đá thay cát ở giữa bãi — sân trận trùm)
    for i, box in enumerate(((40, 200, 50, 60), (170, 260, 50, 60), (60, 330, 40, 40))):
        C.ve_soi(cv, pen, tx, box, seed=i + 20, n=10)
    C.ve_sao_bien(cv, pen, tx, 74, 262, 3.0, 0.5)
    C.ve_sao_bien(cv, pen, tx, 204, 376, 2.6, 1.1)
    C.ve_manh_vo_trung(cv, pen, tx, (20, 170, 220, 220), seed=13, n=50, r=1.0, op=0.75)
    for (x, y, a) in ((30, 162, -2.0), (90, 160, -1.6), (200, 158, -1.3), (240, 150, -1.8), (70, 398, -1.5), (180, 398, -1.6)):
        C.ve_rong_bien(cv, pen, tx, x, y, seed=int(x * 3 + y), n=5, L=10, ang=a)
    # ánh đỏ từ hàm + lửa
    C.den(cv, pen, 104, 200, 120, P['son_tuoi'] * 0.45)
    C.den(cv, pen, 150, 240, 110, P['ngoc3'] * 0.3)
    for (x, y) in ((26, 336), (230, 336)):
        C.den(cv, pen, x, y, 70, P['son_tuoi'] * 0.5)
    # vách đá hai bên bờ
    rng = np.random.default_rng(4)
    rocks = []
    for y in range(150, 400, 20):
        rocks.append(((-4 + rng.random() * 6, y), (11 + rng.random() * 5, 9 + rng.random() * 4)))
        rocks.append(((266 + rng.random() * 6, y), (12 + rng.random() * 5, 9 + rng.random() * 4)))
    # đá ngầm nhô trong biển
    rocks += [((24, 60), (13, 9)), ((246, 96), (11, 8)), ((60, 112), (8, 6))]
    rocks.sort(key=lambda r: r[0][1])
    for i, (c, r) in enumerate(rocks):
        C.ve_da(cv, pen, tx, c=c, r=r, seed=200 + i, cao=0.8, ha=c[1] > 140)
    for x in (44, 212):
        C.ve_cot_dong(cv, pen, tx, x, 176, seed=x)
    return m_nuoc


def chim(cv, pen, x, y, r, op=0.8):
    """Vòng bọt vỏ trứng nơi thân trùm xuyên mặt nước."""
    s = pen.s
    ring = np.clip(pen.ell(x, y + r * 0.15, r * 1.2, r * 0.55) - pen.ell(x, y - r * 0.05, r * 1.0, r * 0.45), 0, 1)
    n = C.fbm(cv.h, cv.w, 1.6 * s, 2, int(x + y))
    cv.fill(ring * smooth(0.45, 0.6, n), P['trung'], op * 0.75)


def ve_trum(cv, pen, tx, m_nuoc):
    s = S
    # ── thân Ngư Tinh: chuỗi đốt cong từ đầu (trên bờ) ra biển; đốt xa dần chìm dưới nước ──
    path = [(104, 150), (126, 120), (150, 104), (176, 96), (198, 82), (214, 62), (220, 40), (206, 22), (184, 14)]
    segs = chuoi(path, 15.5)[1:11]
    dot = N.ve_ngu_tinh_dot(3.4, r=12.0, seed=1)
    for i in range(len(segs) - 1, -1, -1):
        a = segs[i]
        b = segs[i - 1] if i > 0 else (104, 150)
        ang = goc(a, b)
        sub = i >= 3
        F.dat_sprite(cv, pen, N.ve_ngu_tinh_dot(3.4, r=12.0 - i * 0.35, seed=i, chan=i * 0.9), a[0], a[1], rot=-ang)
        if sub:
            # phủ lớp nước (chìm một phần) + vòng bọt
            m = pen.ell(a[0], a[1] + 4, 14, 9)
            cv.fill(m * m_nuoc, P['bien1'], 0.35 + 0.06 * i)
            chim(cv, pen, a[0], a[1] + 2, 12)
    tail = segs[-1]
    F.dat_sprite(cv, pen, N.ve_ngu_tinh_duoi(3.6), tail[0] - 6, tail[1] - 6, rot=-goc(segs[-2], segs[-1]))
    chim(cv, pen, tail[0], tail[1], 10)
    # vòng bọt nơi cổ trườn lên bờ
    chim(cv, pen, 112, 146, 22, 0.9)
    # ── đầu Ngư Tinh há miệng (trườn lên bờ) ──
    F.bong_chan(cv, pen, 104, 206, 40, 13, 0.7)
    head = N.ve_ngu_tinh_dau(4.4, ha=1.0, seed=3)
    F.dat_sprite(cv, pen, head, 102, 150, rot=-8)
    # bọt văng khi trườn lên bờ: giọt vỏ trứng + bụi nước ngọc
    rng = np.random.default_rng(12)
    for i in range(46):
        a = rng.uniform(math.pi * 0.95, math.pi * 2.05)
        r = rng.uniform(34, 62)
        x, y = 106 + math.cos(a) * r, 150 + math.sin(a) * r * 0.55
        rr = rng.uniform(0.6, 1.9)
        m = pen.ell(x, y, rr, rr * 0.8)
        cv.fill(dilate(m, 0.3 * s), P['then'], 0.8)
        cv.fill(m, P['trung'])
        if i % 3 == 0:
            cv.glow(m, P['ngoc3'], 1.5 * s, 0.5)
    return (104 + 4, 200)


def ve_rong(cv, pen, tx, mieng):
    s = S
    # vệt nước sau rồng (dải ngọc phát sáng, mép bọt trứng)
    trail = [(282, 452), (262, 404), (236, 352), (226, 320), (204, 300), (190, 272), (170, 250)]
    tp = catmull(trail, 12, closed=False)
    rib = pen.stroke(tp, [2, 8, 14, 18, 20, 18, 14], 0)
    cv.glow(rib, P['ngoc3'], 6 * s, 0.45)
    cv.fill(rib, P['ngoc2'], 0.3, 'add')
    core = pen.stroke(tp, [0.5, 2, 3.5, 4.5, 5, 4.5, 4], 0)
    cv.fill(core, P['ngoc4'], 0.35, 'add')
    # xoáy bọt trứng dọc vệt
    for i in range(6, len(tp) - 4, 9):
        x, y = tp[i]
        sp = []
        for k in range(26):
            t = k / 25
            a = t * 3.2 * math.pi + i
            rr = 5.5 * (1 - t) + 0.6
            sp.append((x + math.cos(a) * rr, y + math.sin(a) * rr * 0.7))
        m = pen.stroke(sp, [1.2, 0.3], 0)
        cv.fill(dilate(m, 0.25 * s), P['bien0'], 0.5)
        cv.fill(m, P['trung'], 0.85)
    edge = np.clip(rib - cv2.GaussianBlur(rib, (0, 0), 1.2 * s) * 1.3, 0, 1)
    n = C.fbm(cv.h, cv.w, 2 * s, 2, 9)
    cv.fill(edge * (n > 0.45), P['trung'], 0.9)
    # sóng nước tròn (kết thúc Hóa Rồng sẽ nổ ra) — đang tụ quanh đầu
    # chuỗi đốt rồng
    body_path = [(146, 232), (166, 244), (184, 262), (190, 284), (204, 302), (226, 314), (244, 336), (252, 362)]
    pts = chuoi(body_path, 17.0)
    nseg = min(6, len(pts) - 1)
    for i in range(nseg, 0, -1):
        a, b = pts[i], pts[i - 1]
        duoi = (i == nseg)
        spr = N.ve_rong_dot(5.2, r=7.4 - i * 0.45, seed=i, duoi=duoi)
        cv.glow(pen.ell(a[0], a[1], 10, 10), P['ngoc3'], 4 * s, 0.35)
        F.dat_sprite(cv, pen, spr, a[0], a[1], rot=-goc(a, b))
    hx_, hy_ = pts[0]
    ang = goc((hx_, hy_), mieng)
    cv.glow(pen.ell(hx_, hy_, 18, 18), P['ngoc3'], 8 * s, 0.7)
    rd = N.ve_rong_dau(6.4, ha=0.9)
    flip = abs(ang) > 90
    F.dat_sprite(cv, pen, rd, hx_, hy_, rot=-(ang - 180) if flip else -ang, flip=flip)
    # vùng xóa đạn 16 px quanh đầu: vòng sáng mảnh
    ring = np.clip(pen.ell(hx_ - 4, hy_ - 3, 22, 20) - pen.ell(hx_ - 4, hy_ - 3, 21.2, 19.2), 0, 1)
    cv.fill(ring, P['ngoc4'], 0.45, 'add')
    return (hx_, hy_)


def ve_dan_va_so(cv, pen, mieng, dau_rong):
    s = S
    dA = N.ve_dan_dich(s, 'A', 3.1)
    mx, my = mieng
    # 2 loạt phun nước quạt 5 viên (60°)
    for r in (36, 70):
        for k in range(5):
            a = math.radians(90 + (k - 2) * 15 + (6 if r > 40 else 0))
            x, y = mx + math.cos(a) * r, my + math.sin(a) * r
            if math.hypot(x - dau_rong[0], y - dau_rong[1]) < 30:
                # bị rồng xóa: tia sáng vỡ
                for j in range(6):
                    b = j / 6 * 2 * math.pi
                    m = pen.stroke([(x + math.cos(b) * 1.5, y + math.sin(b) * 1.5), (x + math.cos(b) * 5, y + math.sin(b) * 5)], [0.8, 0.1], 0)
                    cv.fill(m, P['ngoc4'], 0.9, 'add')
                cv.fill(pen.ell(x, y, 2, 2), P['trang'], 0.6, 'add')
                continue
            F.dat_sprite(cv, pen, dA, x, y)
    # đòn rồng trúng hàm: tia va chạm
    F.so_sat_thuong(cv, pen, 164, 176, '318', 'chi_mang', 17)
    F.so_sat_thuong(cv, pen, 66, 128, '159', 'thuong', 11)
    F.so_sat_thuong(cv, pen, 200, 214, '159', 'thuong', 10)
    # nhãn điểm yếu
    text(cv, 'ĐIỂM YẾU ×3', pen.pt(56, 214)[0], pen.pt(56, 214)[1], 6.5 * s, P['vang3'], anchor='mm', outline=0.7 * s,
         glow=1.5 * s, gcol=P['son_tuoi'])


def thanh_mau_trum(cv, ui, pen, frac=0.58):
    s = S
    x0, y0 = ROOM_X + 8, ROOM_Y + 1
    w = 240
    band = pen.poly([(-10, -2), (266, -2), (266, 17), (-10, 17)])
    cv.fill(band, P['then'], 0.55)
    text(cv, 'NGƯ TINH', (ROOM_X + 128) * s, (ROOM_Y + 4.2) * s, 8 * s, P['trung_am'], anchor='mm', outline=0.6 * s, tracking=1.2 * s)
    ui.thanh(x0, ROOM_Y + 9, w, 6.5, frac, P['son_tham'], P['son'], P['son_sang'])
    for f in (0.66, 0.33):
        xx = x0 + w * f
        d = ui.pen.poly([(xx, ROOM_Y + 7.6), (xx + 1.4, ROOM_Y + 9.4), (xx, ROOM_Y + 11.2), (xx - 1.4, ROOM_Y + 9.4)])
        cv.fill(dilate(d, 0.3 * s), P['then'])
        cv.fill(d, ui.gold())
    # biểu tượng pha 2
    text(cv, 'II', (x0 - 3.5) * s, (ROOM_Y + 12.2) * s, 6 * s, P['vang3'], anchor='rm', outline=0.5 * s)


def phu_de(cv, ui):
    """Dải phụ đề ảnh store (khung then–vàng, răng cưa, chữ vàng lá)."""
    s = S
    p = ui.pen
    y0, y1 = 420, 470
    band = p.poly([(0, y0), (270, y0), (270, y1 + 10), (0, y1 + 10)])
    tt = tex_then(cv.h, cv.w, seed=41, amt=0.45)
    sh = cv2.GaussianBlur(band, (0, 0), 6 * s)
    cv.fill(sh, P['then'], 0.7)
    cv.fill(band, tt, 0.94)
    cv.fill(p.poly([(0, y0), (270, y0), (270, y0 + 1.3), (0, y0 + 1.3)]), ui.gold())
    rang_cua(cv, p, 0, 270, y0, 2.4, 4.8, ui.gold(), dao=False)
    g = tex_vang(cv.h, cv.w, sheet=4 * s, seed=12)
    text(cv, 'HÓA RỒNG', 135 * s, (y0 + 17) * s, 22 * s, P['vang3'], anchor='mm', outline=1.0 * s, shadow=1.0 * s, glow=3 * s,
         gcol=P['son_tuoi'], tex=g, tracking=1.5 * s)
    text(cv, 'Trừ Ngư Tinh biển Đông · roguelite thần thoại Việt', 135 * s, (y0 + 35) * s, 7.2 * s, P['trung'], anchor='mm', outline=0.5 * s)
    # vòng tiếp tuyến trang trí hai bên tiêu đề
    for sx in (-1, 1):
        for k in range(3):
            cx = 135 + sx * (74 + k * 8)
            ring = np.clip(p.ell(cx, y0 + 17, 2.6, 2.6) - p.ell(cx, y0 + 17, 1.8, 1.8), 0, 1)
            cv.fill(ring, ui.gold())
            cv.fill(p.ell(cx, y0 + 17, 0.7, 0.7), P['vang3'])


def main(out=None, phu=True):
    cv = Canvas(W, H, P['then'])
    pen = Pen(cv, ROOM_X * S, ROOM_Y * S, S)
    tx = C.Tex(cv, S, seed=7)
    m_nuoc = ve_phong_trum(cv, pen, tx)
    for (x, y) in ((26, 336), (230, 336)):
        F.dat_sprite(cv, pen, N.ve_lo_ren(3.6, seed=x), x, y)
        C.ve_lua(cv, pen, x, y - 10.5, 2.6, seed=x)
    F.vach_bao(cv, pen, (40, 300), (150, 360), w=6.0)
    F.dat_sprite(cv, pen, N.ve_ca_kiem(3.8, seed=4), 36, 296, rot=-goc((36, 296), (150, 360)))
    F.bong_chan(cv, pen, 36, 302, 9)
    mieng = ve_trum(cv, pen, tx, m_nuoc)
    F.no_mat_trong(cv, pen, 126, 212, R=22, k=0.95, seed=5)
    dau = ve_rong(cv, pen, tx, mieng)
    ve_dan_va_so(cv, pen, mieng, dau)
    C.bloom(cv, 0.68, 0.5)
    C.grade(cv)
    C.vignette(cv, 0.4, 0.5, 0.5)
    ui = UI(cv, S)
    thanh_mau_trum(cv, ui, pen)
    ui.hud(top=TOP_SAFE, hp=(64, 120), lk=0.42, phong=(20, 20), so=342, lk_day=True)
    if phu:
        phu_de(cv, ui)
    out = out or os.path.join(OUT, 'mockup_trum.png')
    cv.save(out, bg=P['then'])
    return cv


if __name__ == '__main__':
    import time
    t = time.time()
    main(sys.argv[1] if len(sys.argv) > 1 else None)
    print('xong', time.time() - t)
