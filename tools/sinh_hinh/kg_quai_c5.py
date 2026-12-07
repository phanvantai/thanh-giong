#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Quái chương 5 — Vũ Ninh (1.2 "Ngựa sắt", docs/11 §2 #6, §3) HD kiểu khắc gỗ → assets/quai/<id>.png + mục khung_hinh.json.

Mọi quái chương 5 là YÊU VẬT SINH TỪ KHÓI LỬA BINH ĐAO (`sang_tao`, §2 #6): không người, không ngựa, không tre, không biểu tượng triều
đại (§2 #16). Cùng luật và hợp đồng tờ với chương 1–4 (`kg_quai._sinh_mot`): vẽ NHÌN PHẢI (+x = phía trước), gốc (0, 0) = chân, đơn vị
= 1 px logic × Q_TI (1,6) × phóng thêm, mắt son trong vòng giấy = phe yêu, nét đục trắng theo khối, gạch bóng dưới-phải. Chỉ giấy, mực,
son, lửa cáo (lửa trang trí, như chương 2), nghệ nhạt, giấy ố, gỗ (06 §0.1) — không nhũ, không quầng, không nghệ đậm (màu đòn ta).
View (`WorldView._info_for`) tìm `quai/<id>.png` (không tiền tố chương). Khoá logic (`tam`, `khung`, `neo_ban`) = đúng
`assets/data/quai.json › tham_so_ai` của luồng A. Mỗi loài MỘT nét hình bóng chữ ký, đọc được ở 270 × 480 logic:
  loc_lua        Lốc Lửa: cột lửa xoáy phễu (hẹp chân, loe đỉnh), lõi mực xoắn dải son, lưỡi lửa liếm hai mép, vành tro dưới chân,
                 hai mắt son trong lõi. 0/1 = xoáy (dải lệch pha, lưỡi lửa đổi bên); 2 = lao: cột nghiêng tới, lửa kéo ra sau, vệt tốc độ.
  bu_nhin_rom    Bù Nhìn Rơm: hình nộm bó rơm buộc dây son trên cọc gỗ, tay là bó rơm ngang tua xơ, đầu là NÚT RƠM (không mặt người:
                 chỉ hai mắt son như than hồng trong khe rơm). 0/1 = lắc; 2 = vươn: chúi tới, rơm xù, tàn lửa ở đầu tay.
  rom_chay       Rơm Cháy: búi rơm nhỏ thắt dây son, ngọn lửa cáo trên chỏm, hai mắt son. 0/1 = nhảy (lửa nhấp).
  chau_chau_lua  Châu Chấu Lửa: châu chấu nhìn nghiêng, thân son khoang mực, mắt kép, đùi sau gai; cánh trước giấy ố chấm mực, cánh
                 sau lửa cáo gân mực (chữ ký), đuôi lửa nhỏ. 0/1 = đập cánh (8 fps); 2 = nháy + lao (cánh xếp, thân chúc).
  qua_khoi       Quạ Khói: quạ mực lông khắc, mỏ mực viền giấy, mắt son; đuôi và chót cánh TAN THÀNH CUỘN KHÓI xoắn (chữ ký).
                 0/1 = vỗ cánh; 2 = xòe cánh há mỏ (bắn tỏa 8 viên từ neo_ban = tâm thân).
  moi_dat        Mối Đất: mối lính đầu gỗ to, HAI HÀM KÉO mực (chữ ký), thân giấy ố đốt khoang, trồi khỏi ụ đất nứt. 0/1 = đứng trên mặt
                 (râu lắc); 2 = trồi (ngóc cao, hàm mở, đất văng); 3 = chui (ụ đất + chóp râu, chóp hàm, mắt son le lói).

Chạy: python3 tools/sinh_hinh/kg_quai_c5.py [--chi=loc_lua,qua_khoi]  (rồi kg_import.py và GODOT --headless --path . --import)
"""
from __future__ import annotations

import math
import os
import sys

import chung
import kg_khung as KK
import kg_quai as KQU
from kg_hinh import Hinh, mat_son
from kg_khac import Bien, K, cung, muot, net_poly, tron, xoan
from kg_mau import GIAY_TOI, GO, GO_SANG, LUA_CAO, MUC, NGHE_NHAT, SON, TRANG
from kg_quai_c2 import _lua
from kg_quai_c3 import _u_dat

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # tools/kiem_mau.py (KK.giu_cach_dan)

VIEN = 0.85


def _theo(S, i):
    """Tiếp tuyến và pháp tuyến đơn vị tại điểm i của đường S."""
    a, b = S[max(0, i - 1)], S[min(len(S) - 1, i + 1)]
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy) or 1e-6
    return (dx / L, dy / L), (-dy / L, dx / L)


def _cuon_khoi(H, x, y, r, chieu=1, goc=0.0, mau=MUC, sang=True):
    """Cuộn khói khắc gỗ: búp tròn (mực hoặc màu), xoắn đục giấy bên trong — mô-típ mây cuộn, không gradient."""
    H.phan(tron(x, y, r, r * 0.9, n=16, goc=goc), mau, vien=0.7)
    if sang:
        H.khac(xoan(x + r * 0.08, y - r * 0.05, r * 0.66, 1.25, 22, goc=goc, chieu=chieu), 0.42, 0.14, het=True)
    else:
        H.net(xoan(x + r * 0.08, y - r * 0.05, r * 0.66, 1.25, 22, goc=goc, chieu=chieu), 0.42, 0.14)


# ---------------------------------------------------------------- Lốc Lửa (huc)

def loc_lua(tr, cx, cy, k=K, khung=0, seed=0):
    """Cột lửa xoáy. 0/1 = xoáy (lệch pha); 2 = lao: nghiêng tới, lửa kéo ra sau, vệt tốc độ."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    lao = khung == 2
    pha = (0.0, math.pi * 0.5, 0.0)[khung]
    cao = 20.0
    nghieng = 0.30 if lao else 0.04 * (1 if khung == 0 else -1)
    n = 14

    def tam(h):           # tâm cột ở độ cao h ∈ [0, 1] (0 = chân)
        return (nghieng * h * cao + 0.6 * math.sin(h * 5.0 + pha), -h * cao)

    def rong(h):
        return 1.1 + 6.4 * h ** 0.85

    trai, phai = [], []
    for i in range(n + 1):
        h = i / n
        c = tam(h)
        w = rong(h) * (1.0 + (0.08 if i % 2 else -0.04))
        trai.append((c[0] - w, c[1]))
        phai.append((c[0] + w, c[1]))
    dinh = tam(1.0)
    vo = muot(trai + [(dinh[0] - rong(1.0) * 0.5, dinh[1] - 1.6), (dinh[0] + rong(1.0) * 0.4, dinh[1] - 2.2)] + phai[::-1], 3, kin=True)
    # vành tro dưới chân
    H.khoi(tron(0.0, 0.2, 5.2, 1.3, n=16))
    for x, y, r in ((-6.4, -0.2, 0.6), (6.0, 0.1, 0.5), (-4.4, -1.8, 0.4), (5.0, -2.2, 0.45)):
        H.khoi(tron(x, y, r, r * 0.8, n=8))
    if lao:   # vệt tốc độ mực phía sau
        for j, y in enumerate((-5.0, -11.0, -16.0)):
            H.net([(-9.6 - j * 0.6, y), (-14.6 - j * 0.4, y + 0.4)], 0.5, 0.15)
    # lưỡi lửa liếm hai mép (lao: kéo hết về sau)
    luoi = []
    for j, h in enumerate((0.42, 0.62, 0.84)):
        c = tam(h)
        w = rong(h)
        ben = (-1 if (j + khung) % 2 == 0 else 1)
        if lao:
            ben = -1
        goc = math.pi + 0.35 if ben < 0 else -0.35
        if lao:
            goc = math.pi - 0.15
        luoi.append((c[0] + ben * (w - 0.6), c[1], 0.75 + 0.1 * j, j % 3, goc))
    for x, y, s, nh, g in luoi:
        _lua(H, x, y, s, nh, goc=g)
    # vương lửa trên miệng lốc (ba lưỡi chĩa lên; lao: ngả ra sau)
    for j, (dx, g) in enumerate(((-3.2, -0.45), (0.2, 0.0), (3.4, 0.4))):
        gg = -math.pi / 2 + g + (-0.7 if lao else 0.0)
        _lua(H, dinh[0] + dx, dinh[1] - 0.4, 0.9 + (0.15 if j == 1 else 0.0), (j + khung) % 3, goc=gg)
    H.phan(vo, LUA_CAO)
    # lõi mực xoắn (hẹp hơn vỏ)
    loi_t, loi_p = [], []
    for i in range(1, n):
        h = i / n
        c = tam(h)
        w = rong(h) * 0.62
        loi_t.append((c[0] - w, c[1]))
        loi_p.append((c[0] + w * 0.9, c[1]))
    loi = muot(loi_t + loi_p[::-1], 2, kin=True)
    H.phan(loi, SON, vien=0.6)
    # dải xoắn mực chéo (xoáy): cung nghiêng, lệch pha theo khung
    for j in range(6):
        h0 = 0.12 + j * 0.14 + (0.07 if khung == 1 else 0.0)
        if h0 > 0.9:
            continue
        c0, c1 = tam(h0), tam(min(1.0, h0 + 0.11))
        w0, w1 = rong(h0) * 0.64, rong(min(1.0, h0 + 0.11)) * 0.64
        S = muot([(c0[0] - w0, c0[1] + 0.4), (c0[0], c0[1] - 0.9), (c1[0] + w1 * 0.9, c1[1] + 0.2)], 3)
        H.net(S, 0.9 + 0.2 * h0, 0.35)
    # miệng lốc: vành mực bầu dục, xoắn đục giấy (nhìn vào lòng phễu)
    wd = rong(1.0)
    H.khoi(tron(dinh[0], dinh[1] - 0.4, wd * 0.82, 1.5, n=18))
    H.khac(cung(dinh[0] + 0.4, dinh[1] - 0.2, wd * 0.5, math.radians(200 + 40 * khung), math.radians(340 + 40 * khung), 10), 0.32, 0.12,
           het=True)
    # mắt: hai mắt son trong khối mực giữa cột
    me = tam(0.6)
    H.khoi(muot([(me[0] - 3.6, me[1] + 0.4), (me[0] - 1.0, me[1] - 2.2), (me[0] + 3.6, me[1] - 1.6), (me[0] + 3.8, me[1] + 1.2),
                 (me[0] - 0.6, me[1] + 1.8)], 2, kin=True))
    mat_son(H, me[0] - 1.2 + (1.2 if lao else 0.0), me[1] - 0.2, 1.05)
    mat_son(H, me[0] + 1.9 + (1.2 if lao else 0.0), me[1] - 0.5, 1.05)
    H.khac([(me[0] - 2.6, me[1] - 1.6), (me[0] - 0.2, me[1] - 1.2)], 0.3, 0.1, het=True)
    H.gach(vo, khoang=1.0, day=0.4, tu=0.6)
    H.in_len(tr)


# ---------------------------------------------------------------- Bù Nhìn Rơm (tach)

def _bo_rom(H, S, w0, w1, mau=NGHE_NHAT, so_xo=5, tua=True, seed=0):
    """Bó rơm dọc đường S (gốc → ngọn): mảng nghệ nhạt viền mực, xơ rơm mực mảnh dọc thớ, ngọn tua xơ."""
    vo = net_poly(S, w0, w1)
    H.phan(vo, mau)
    n = len(S)
    for j in range(so_xo):
        o = -0.7 + 1.4 * (j + 0.5) / so_xo
        pts = []
        for i in range(0, n, 2):
            (tx, ty), (nx, ny) = _theo(S, i)
            w = (w0 + (w1 - w0) * i / max(1, n - 1)) * 0.5
            pts.append((S[i][0] + nx * w * o, S[i][1] + ny * w * o))
        a = (j * 3 + seed) % 4
        H.net(pts[a % 2: len(pts) - (a // 2)], 0.22, 0.12)
    if tua:
        e = S[-1]
        (tx, ty), (nx, ny) = _theo(S, n - 1)
        for o in (-0.9, -0.3, 0.3, 0.9):
            dai = 2.2 + 0.6 * ((o * 7 + seed) % 2)
            q = (e[0] + nx * w1 * 0.5 * o, e[1] + ny * w1 * 0.5 * o)
            H.net([q, (q[0] + tx * dai + nx * o * 0.8, q[1] + ty * dai + ny * o * 0.8)], 0.42, 0.08)
    H.gach(vo, khoang=1.0, day=0.36, tu=0.62)


def _day_buoc(H, S, i, w, mau=SON):
    """Dây buộc son quấn ngang bó rơm tại điểm i của S."""
    (tx, ty), (nx, ny) = _theo(S, i)
    p = S[i]
    a = (p[0] + nx * w * 0.6 - tx * 0.55, p[1] + ny * w * 0.6 - ty * 0.55)
    b = (p[0] - nx * w * 0.6 - tx * 0.55, p[1] - ny * w * 0.6 - ty * 0.55)
    c = (p[0] - nx * w * 0.6 + tx * 0.55, p[1] - ny * w * 0.6 + ty * 0.55)
    d = (p[0] + nx * w * 0.6 + tx * 0.55, p[1] + ny * w * 0.6 + ty * 0.55)
    H.phan([a, b, c, d], mau, vien=0.45)


def bu_nhin_rom(tr, cx, cy, k=K, khung=0, seed=0):
    """Hình nộm rơm trên cọc gỗ. 0/1 = lắc; 2 = vươn (chúi tới, rơm xù, tàn lửa đầu tay). Đầu = nút rơm, không mặt người."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    vuon = khung == 2
    lac = (0.0, 1.0, 0.0)[khung] * 1.4 - 0.7 if not vuon else 2.6
    # cọc gỗ cắm đất + ụ đất nhỏ
    H.khoi(tron(0.0, 0.2, 3.6, 0.9, n=14))
    coc = [(0.0, 0.4), (lac * 0.2, -6.0)]
    H.phan(net_poly(coc, 1.5, 1.2), GO, vien=0.6)
    H.khac([(0.1, -0.8), (lac * 0.15 + 0.1, -4.6)], 0.25, 0.1, het=True)
    # váy rơm xòe dưới bụng (tua xuống)
    yb = -6.0
    vay = [(lac * 0.25 - 4.4, yb + 0.4), (lac * 0.3 - 3.0, yb - 3.4), (lac * 0.3 + 3.0, yb - 3.4), (lac * 0.25 + 4.6, yb + 0.6)]
    for i in range(7):
        x = lac * 0.25 - 4.2 + i * 1.4
        vay.append((x + 0.3, yb + 1.4 + (0.6 if i % 2 else 0.0)))
    H.phan(muot([vay[0], vay[1], vay[2], vay[3]] + vay[4:][::-1], 1, kin=True), GIAY_TOI)
    for i in range(6):
        x = lac * 0.25 - 3.6 + i * 1.45
        H.net([(x, yb - 2.6), (x + 0.2, yb + 1.0)], 0.22, 0.1)
    # thân: bó rơm đứng, buộc dây son ở eo và cổ
    than = muot([(lac * 0.3, yb - 2.0), (lac * 0.6, yb - 6.0), (lac * 0.9, yb - 10.0)], 4)
    _bo_rom(H, than, 6.4, 5.0, so_xo=6, tua=False, seed=seed)
    _day_buoc(H, than, 1, 6.6)
    _day_buoc(H, than, len(than) - 2, 5.2)
    # tay: bó rơm ngang xuyên vai (vươn: cả hai chĩa tới, chúi)
    vy = yb - 8.6
    vx = lac * 0.85
    if vuon:
        tay = [muot([(vx - 1.0, vy), (vx + 4.0, vy + 0.4), (vx + 8.6, vy + 1.6)], 4),
               muot([(vx - 0.4, vy - 1.0), (vx + 4.4, vy - 2.6), (vx + 8.4, vy - 4.4)], 4)]
    else:
        g = 0.4 * (1 if khung == 0 else -1)
        tay = [muot([(vx, vy), (vx - 4.2, vy + 0.6 + g), (vx - 8.0, vy + 2.0 + g * 2)], 4),
               muot([(vx, vy), (vx + 4.2, vy + 0.4 - g), (vx + 8.0, vy + 1.6 - g * 2)], 4)]
    for j, S in enumerate(tay):
        _bo_rom(H, S, 2.6, 2.0, so_xo=3, tua=True, seed=seed + j)
        _day_buoc(H, S, len(S) - 3, 2.4)
    if vuon:   # tàn lửa ở đầu tay (chấm son viền mực — tàn, không quầng)
        for x, y, r in ((vx + 10.6, vy + 1.0, 0.55), (vx + 10.2, vy - 5.4, 0.5), (vx + 11.6, vy - 2.4, 0.4)):
            H.phan(tron(x, y, r, n=8), SON, vien=0.35)
    # đầu: NÚT RƠM (búi tròn buộc chỏm), tua chỏm; khe rơm có hai mắt son (than hồng) — không mũi, không miệng người
    hx, hy = lac * 1.0 + (1.2 if vuon else 0.0), yb - 13.4
    dau = muot([(hx - 3.6, hy + 1.8), (hx - 3.8, hy - 1.2), (hx - 2.0, hy - 3.6), (hx + 0.6, hy - 4.0), (hx + 3.0, hy - 3.0),
                (hx + 4.0, hy - 0.4), (hx + 3.4, hy + 2.2), (hx, hy + 3.0)], 3, kin=True)
    H.phan(dau, NGHE_NHAT)
    for o in (-2.4, -1.0, 0.4, 1.8):
        H.net(muot([(hx + o, hy + 2.4), (hx + o * 1.25 - 0.2, hy - 0.4), (hx + o * 0.9, hy - 3.2)], 3), 0.22, 0.1)
    H.gach(dau, khoang=1.0, day=0.36, tu=0.6)
    # tua chỏm (rơm xù khi vươn)
    for a in ((-0.5, 0.0, 0.5) if not vuon else (-0.9, -0.45, 0.0, 0.45, 0.9)):
        H.net([(hx + 0.3, hy - 3.6), (hx + 0.3 + math.sin(a) * 3.0, hy - 3.6 - math.cos(a) * 3.0)], 0.45, 0.08)
    _day_buoc(H, [(hx, hy - 4.6), (hx, hy - 3.4), (hx, hy - 2.2)], 1, 1.6)
    # khe rơm (khối mực) + hai mắt son
    H.khoi(muot([(hx - 2.6, hy - 0.2), (hx - 0.6, hy - 1.4), (hx + 3.2, hy - 1.0), (hx + 3.0, hy + 0.8), (hx - 1.8, hy + 0.9)], 2, kin=True))
    mat_son(H, hx - 0.4, hy - 0.2, 0.95 if not vuon else 1.1)
    mat_son(H, hx + 2.0, hy - 0.2, 0.95 if not vuon else 1.1)
    H.in_len(tr)


# ---------------------------------------------------------------- Rơm Cháy (lao)

def rom_chay(tr, cx, cy, k=K, khung=0, seed=0):
    """Búi rơm nhỏ thắt dây son, ngọn lửa cáo trên chỏm, hai mắt son. 0/1 = nhảy (lửa nhấp)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    nhay = 0.6 if khung == 1 else 0.0
    H.khoi(tron(0.0, 0.2, 3.0, 0.7, n=12))
    S = muot([(0.0, -0.4 - nhay), (0.2, -3.6 - nhay), (0.5, -7.0 - nhay)], 4)
    # lửa trên chỏm (3 lưỡi) — vẽ trước để búi rơm che gốc lửa
    _lua(H, 0.4, -6.4 - nhay, 0.95, khung % 3, goc=-math.pi / 2 + (0.2 if khung == 1 else -0.1))
    _bo_rom(H, S, 5.6, 4.2, so_xo=4, tua=False, seed=seed)
    _day_buoc(H, S, len(S) // 2, 5.2)
    # tua rơm dưới đáy xòe
    for o in (-2.2, -0.8, 0.8, 2.2):
        H.net([(o * 0.9, -0.8 - nhay), (o * 1.25, 0.3 - nhay * 0.5)], 0.35, 0.08)
    # mắt son trong khe rơm
    H.khoi(muot([(-1.6, -4.8 - nhay), (1.0, -5.6 - nhay), (2.8, -5.0 - nhay), (2.4, -3.9 - nhay), (-1.2, -3.8 - nhay)], 2, kin=True))
    mat_son(H, -0.1, -4.6 - nhay, 0.8)
    mat_son(H, 1.8, -4.7 - nhay, 0.8)
    H.in_len(tr)


# ---------------------------------------------------------------- Châu Chấu Lửa (bay vòng)

def _chau_chau(H, R, ti, canh, lao=False, chua=False, nhip=0, chan_dat=False, buoc=0):
    """Châu chấu nhìn nghiêng (đầu +x) trong hệ R (hàm (x, y) → (x', y')). canh: 'len' / 'xuong' / 'xep' / None (không vẽ cánh)."""
    def P(pts):
        return [R(x * ti, y * ti) for x, y in pts]
    # cánh sau (lửa cáo gân mực, xòe quạt) + cánh trước (giấy ố chấm mực)
    if canh in ("len", "xuong"):
        up = canh == "len"
        goc = (-2.0, -2.6) if up else (-0.9, -0.5)
        quat = [(0.6, -1.2)]
        for j in range(7):
            a = goc[0] + (goc[1] - goc[0]) * j / 6
            r = 9.0 - abs(j - 3) * 0.5
            quat.append((0.6 + math.cos(a) * r, -1.2 + math.sin(a) * r * (1.0 if up else 0.55)))
        H.phan(P(muot(quat, 2, kin=True)), LUA_CAO, vien=0.6)
        for j in range(1, 7, 1):
            a = goc[0] + (goc[1] - goc[0]) * j / 6
            r = 8.4 - abs(j - 3) * 0.5
            H.net(P([(0.6, -1.2), (0.6 + math.cos(a) * r, -1.2 + math.sin(a) * r * (1.0 if up else 0.55))]), 0.28, 0.12)
        tr_ = [(1.8, -1.4), (-4.6, -5.6) if up else (-5.6, -2.2), (-7.6, -7.4) if up else (-8.6, -2.0),
               (-6.0, -7.8) if up else (-8.0, -0.8), (0.6, -0.4)]
        vo = muot(tr_, 2, kin=True)
        H.phan(P(vo), GIAY_TOI, vien=0.6)
        for x, y in (((-3.0, -4.0), (-5.2, -5.6), (-1.4, -2.6)) if up else ((-3.6, -1.6), (-6.2, -1.6), (-1.4, -1.2))):
            H.khoi(P(tron(x, y, 0.55, 0.45, n=8)))
        H.net(P([(1.2, -1.0), (-6.8, -7.0) if up else (-8.0, -1.4)]), 0.25, 0.12)
    elif canh == "xep":
        vo = muot([(2.0, -1.6), (-4.0, -2.6), (-10.0, -1.8), (-9.4, -0.6), (1.6, -0.4)], 2, kin=True)
        H.phan(P(vo), GIAY_TOI, vien=0.6)
        H.phan(P(muot([(-3.0, -2.4), (-9.0, -1.8), (-8.4, -1.0), (-3.0, -1.0)], 2, kin=True)), LUA_CAO, vien=0.4)
        for x in (-2.0, -5.0):
            H.khoi(P(tron(x, -1.6, 0.5, 0.35, n=8)))
    # đùi sau (gai) + cẳng
    if chan_dat:
        dui = [(-0.6, 0.6), (-3.8, -2.4), (-6.0, -2.6)]
        cang = [(-6.0, -2.6), (-6.8, 0.8), (-7.6, 3.0)]
    elif lao:
        dui = [(-0.6, 0.6), (-4.2, -0.4), (-6.8, 0.4)]
        cang = [(-6.8, 0.4), (-9.4, 1.6), (-11.0, 1.4)]
    else:
        dui = [(-0.6, 0.6), (-3.6, -1.6), (-5.8, -1.6)]
        cang = [(-5.8, -1.6), (-5.6, 1.4), (-6.6, 3.0)]
    H.phan(P(net_poly(muot(dui, 3), 2.6, 1.0)), SON if not chua else MUC, vien=0.55)
    for t in (0.3, 0.55, 0.8):   # vân chữ V trên đùi
        i = int(t * 6)
        p = muot(dui, 3)[min(i, len(muot(dui, 3)) - 1)]
        H.khac(P([(p[0] + 0.5, p[1] - 0.7), (p[0] - 0.2, p[1]), (p[0] + 0.5, p[1] + 0.6)]), 0.22, 0.1, het=True)
    H.net(P(cang), 0.55, 0.3)
    for j in range(3):   # gai cẳng
        q = (cang[0][0] + (cang[2][0] - cang[0][0]) * (0.3 + j * 0.25), cang[0][1] + (cang[2][1] - cang[0][1]) * (0.3 + j * 0.25))
        H.net(P([q, (q[0] + 0.7, q[1] + 0.2)]), 0.2, 0.05)
    # bụng đốt (son, khoang mực), chóp hơi cong
    bung = muot([(0.4, 0.0), (-3.0, 0.2), (-6.0, 0.6), (-7.8, 1.4) if not lao else (-8.2, 0.6)], 4)
    vb = net_poly(bung, 3.0, 1.6)
    H.phan(P(vb), SON, vien=0.6)
    for j in range(2, len(bung) - 1, 2):
        (tx, ty), (nx, ny) = _theo(bung, j)
        p = bung[j]
        w = (3.0 - 1.4 * j / (len(bung) - 1)) * 0.5
        H.khoi(P(net_poly([(p[0] + nx * w, p[1] + ny * w), (p[0] - nx * w * 0.1, p[1] - ny * w * 0.1)], 0.42)))
    H.gach(P(vb), khoang=0.9, day=0.3, tu=0.55)
    # ngực (yên ngựa nhọn — khiên ngực) + đầu
    nguc = muot([(-0.6, -1.4), (1.4, -2.2), (3.4, -1.8), (3.8, 0.4), (2.0, 1.4), (-0.6, 1.2)], 2, kin=True)
    H.khoi(P(nguc))
    H.khac(P([(0.2, -1.0), (3.0, -1.2)]), 0.3, 0.12, het=True)
    if chua:   # gờ gai son trên khiên ngực (Chúa)
        for x in (0.2, 1.4, 2.6):
            H.phan(P([(x - 0.5, -1.8), (x + 0.1, -3.2), (x + 0.6, -1.9)]), SON, vien=0.35)
    dau = muot([(3.2, -1.8), (5.0, -2.2), (6.4, -1.0), (6.2, 1.2), (4.8, 2.0), (3.4, 1.2)], 3, kin=True)
    H.phan(P(dau), SON if not chua else MUC, vien=0.6)
    H.gach(P(dau), khoang=0.9, day=0.3, tu=0.6)
    mat_son(_HR(H, R, ti), 4.8, -0.6, 1.05)
    # hàm (mực) + râu ngắn
    H.khoi(P([(5.8, 1.0), (6.8, 1.6), (6.0, 2.2), (5.0, 1.8)]))
    if nhip == 2:   # tụ lửa ở hàm: tàn lửa (chấm lửa cáo viền mực)
        for x, y, r in ((7.6, 1.6, 0.45), (8.2, 0.6, 0.35), (7.4, 2.6, 0.35)):
            H.phan(P(tron(x, y, r, n=8)), LUA_CAO, vien=0.3)
    rau = [(5.4, -2.0), (7.6, -4.6), (9.6, -5.4)] if not lao else [(5.4, -2.0), (8.0, -3.0), (10.4, -3.2)]
    H.net(P(muot(rau, 3)), 0.32, 0.12)
    # chân trước, chân giữa
    for j, (a, b, c) in enumerate((((3.0, 1.0), (4.0, 2.4), (4.6, 3.4)), ((1.2, 1.0), (1.4, 2.6), (0.6, 3.4)))):
        d = (0.7 if j == 0 else -0.7) * buoc   # buoc 1: chân trước lùi, chân giữa tiến (bước đi)
        H.net(P([a, (b[0] + d * 0.5, b[1]), (c[0] + d, c[1])] if not lao else [a, (b[0] - 1.0, b[1] - 0.6), (c[0] - 2.4, c[1] - 1.6)]),
              0.36, 0.18)


class _HR:
    """Bọc Hinh để mat_son vẽ trong hệ R (xoay / phóng ti) — như kg_quai_c4._HR."""

    def __init__(self, H, R, ti=1.0):
        self.H, self.R, self.ti = H, R, ti

    def _p(self, pts):
        return [self.R(x * self.ti, y * self.ti) for x, y in pts]

    def phan(self, pts, mau=None, vien=None, muot_n=0):
        self.H.phan(self._p(pts), mau, vien, muot_n)

    def khoi(self, pts, muot_n=0):
        self.H.khoi(self._p(pts), muot_n)

    def sang_poly(self, pts, mau=TRANG):
        self.H.sang_poly(self._p(pts), mau)


CCL_TI = 0.85   # Châu Chấu Lửa: châu chấu chuẩn × 0,85 (≈ 16 logic dài, ×1,45 phóng thêm — như Chuồn Chuồn Ớt)


def chau_chau_lua(tr, cx, cy, k=K, khung=0, seed=0):
    """Châu chấu lửa bay. 0/1 = đập cánh (lên / xuống); 2 = nháy + lao (cánh xếp, thân chúc tới, vệt tốc độ)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    lao = khung == 2
    a = 0.32 if lao else 0.0
    ca, sa = math.cos(a), math.sin(a)
    oy = -5.0

    def R(x, y):
        return (x * ca - y * sa, oy + x * sa + y * ca)
    ti = CCL_TI
    if lao:
        for j, y in enumerate((-2.4, 0.6)):
            p0, p1 = R((-9.2 - j) * ti, y * ti), R((-13.0 - j) * ti, y * ti)
            H.net([p0, p1], 0.4, 0.12)
    else:   # đuôi lửa nhỏ ở chóp bụng
        p = R(-7.6 * ti, 1.3 * ti)
        _lua(H, p[0], p[1], 0.55, khung, goc=math.pi - 0.3)
    _chau_chau(H, R, ti, "xep" if lao else ("len" if khung == 0 else "xuong"), lao=lao)
    H.in_len(tr)


# ---------------------------------------------------------------- Quạ Khói (bay + bắn tỏa)

def qua_khoi(tr, cx, cy, k=K, khung=0, seed=0):
    """Quạ mực, đuôi và chót cánh tan thành cuộn khói. 0/1 = vỗ cánh; 2 = xòe cánh há mỏ (bắn tỏa từ tâm)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    xoe = khung == 2
    oy = -8.0
    # cánh xa (sau thân): mảng mực, lông khắc
    def canh(goc_goc, dai, xa):
        g = goc_goc
        goc = (-1.2 + (0.4 if xa else 0.0), oy - 1.6)
        mut = (goc[0] + math.cos(g) * dai, goc[1] + math.sin(g) * dai)
        S = muot([goc, ((goc[0] + mut[0]) / 2 - 0.6, (goc[1] + mut[1]) / 2 - 1.0), mut], 4)
        vo = net_poly(S, 4.2, 1.6)
        H.phan(vo, MUC if not xa else GIAY_TOI, vien=0.6)
        if xa:
            H.gach(vo, khoang=0.8, day=0.45, tu=0.0)
        # lông cánh: răng cưa dưới mép (khắc)
        for j in range(2, len(S) - 1, 2):
            (tx, ty), (nx, ny) = _theo(S, j)
            p = S[j]
            H.khac([(p[0] + nx * 0.4, p[1] + ny * 0.4), (p[0] + nx * 1.9 - tx * 0.8, p[1] + ny * 1.9 - ty * 0.8)], 0.32, 0.1,
                   het=not xa)
        # chót cánh tan thành cuộn khói
        _cuon_khoi(H, mut[0], mut[1], 1.5, chieu=1 if xa else -1, mau=MUC)
        e = (mut[0] + math.cos(g) * 1.6, mut[1] + math.sin(g) * 1.6)
        _cuon_khoi(H, e[0], e[1], 1.0, chieu=-1, mau=MUC)
    if xoe:
        canh(-2.3, 9.0, True)
    else:
        canh(-2.0 if khung == 0 else 2.7, 7.0, True)
    # đuôi: ba lông xòe → tan thành cuộn khói
    for j, (dx, dy) in enumerate(((-6.6, -1.4), (-7.4, 0.6), (-6.2, 2.4))):
        S = muot([(-3.0, oy + 0.6), (-3.0 + dx * 0.6, oy + 0.6 + dy * 0.6), (-3.0 + dx, oy + 0.6 + dy)], 3)
        H.phan(net_poly(S, 1.8, 1.0), MUC, vien=0.5)
        _cuon_khoi(H, -3.0 + dx - 0.6, oy + 0.6 + dy, 1.2 - j * 0.1, chieu=1 if j % 2 else -1)
    # thân: khối mực thuôn, ngực phồng
    than = muot([(-4.0, oy + 0.4), (-2.0, oy - 2.4), (2.6, oy - 3.0), (4.8, oy - 1.0), (4.0, oy + 2.0), (0.0, oy + 3.0), (-3.2, oy + 2.0)],
                3, kin=True)
    H.khoi(than)
    for j in range(4):   # vảy lông ngực (đục cung)
        x = -1.4 + j * 1.4
        H.khac(cung(x, oy + 0.6, 1.1, math.radians(20), math.radians(160), 6), 0.26, 0.1, het=True)
    # chân co (bay)
    for x in (-0.4, 1.0):
        H.net([(x, oy + 2.6), (x - 0.6, oy + 4.0), (x - 1.4, oy + 4.4)], 0.32, 0.18)
    # đầu + mỏ (há khi xòe: lòng son)
    hx, hy = 5.4, oy - 2.6
    H.khoi(tron(hx, hy, 2.4, 2.1, n=14))
    ha = 1.2 if xoe else 0.0
    if xoe:
        H.phan([(hx + 1.6, hy + 0.2), (hx + 5.6, hy - 0.6 - ha * 0.4), (hx + 5.2, hy + 1.2 + ha * 0.6), (hx + 1.6, hy + 1.0)], SON, vien=0.4)
    H.phan([(hx + 1.4, hy - 0.8), (hx + 5.8, hy - 0.2 - ha * 0.6), (hx + 1.8, hy + 0.4)], MUC, vien=0.4)
    H.phan([(hx + 1.6, hy + 0.6), (hx + 5.0, hy + 0.8 + ha * 0.9), (hx + 1.6, hy + 1.4)], MUC, vien=0.4)
    H.khac([(hx + 2.0, hy - 0.4), (hx + 4.8, hy - 0.2 - ha * 0.5)], 0.25, 0.1, het=True)   # viền giấy mỏ trên
    mat_son(H, hx + 0.2, hy - 0.6, 1.0)
    H.khac([(hx - 1.6, hy - 1.6), (hx - 0.4, hy - 2.0)], 0.3, 0.1, het=True)
    # cánh gần (trước thân)
    if xoe:
        canh(-0.9, 9.0, False)
    else:
        canh(-1.6 if khung == 0 else 2.4, 7.4, False)
    H.gach(than, khoang=1.0, day=0.38, tu=0.6)
    H.in_len(tr)


# ---------------------------------------------------------------- Binh Khói (ban_thang, Phòng 0 fork Gióng)

def binh_khoi(tr, cx, cy, k=K, khung=0, seed=0):
    """Binh Khói: lính khói nhỏ clone Tôm Binh cho bước `ban` Phòng 0 — thân ba cuộn khói mực, hai mắt son, giáo ngắn
    cầm tay, đầu giáo ở neo_ban. 0/1 = trôi (cuộn lệch pha, nhích lên); 2 = ngắm (chúi tới, giáo ngang)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    ngam = khung == 2
    bob = (0.0, 0.5, 0.0)[khung]
    lean = 1.2 if ngam else 0.0
    oy = -8.0 - bob
    # thân: ba cuộn khói chồng (dưới to, trên nhỏ)
    _cuon_khoi(H, -1.5 + lean, oy + 2.5, 3.4, chieu=1)
    _cuon_khoi(H, 0.5 + lean, oy + 0.5, 3.0, chieu=-1)
    _cuon_khoi(H, -0.5 + lean, oy - 2.0, 2.4, chieu=1)
    # mắt son trên cuộn giữa (nhìn phải)
    mat_son(H, 1.2 + lean, oy - 0.2, 0.9)
    mat_son(H, 3.4 + lean, oy - 0.4, 0.9)
    # giáo ngắn: cán gỗ từ tay tới trước mặt, mũi mực ở neo_ban (ngắm thì giáo ngang, thẳng về phía trước)
    if ngam:
        can = [(1.0 + lean, oy + 1.0), (5.6 + lean, oy - 0.4), (5.9 + lean, oy + 0.2), (1.3 + lean, oy + 1.6)]
        mui = [(5.6 + lean, oy - 0.4), (6.6 + lean, oy - 0.4), (5.9 + lean, oy + 0.2)]
    else:
        can = [(1.0 + lean, oy + 1.0), (5.2 + lean, oy - 1.2), (5.5 + lean, oy - 0.6), (1.3 + lean, oy + 1.6)]
        mui = [(5.2 + lean, oy - 1.2), (6.8 + lean, oy - 2.0), (5.5 + lean, oy - 0.6)]
    H.phan(can, GO, vien=0.35)
    H.phan(mui, MUC, vien=0.35)
    H.in_len(tr)


# ---------------------------------------------------------------- Mối Đất (chui đất)

def _moi(H, lift, ha, rau_g, troi=False):
    """Mối lính đứng nghiêng (đầu +x) trồi trên ụ đất: thân giấy ố đốt khoang, đầu gỗ to, hai hàm kéo mực."""
    # bụng đốt (chìm một phần trong đất) — giấy ố, khoang mực
    bung = muot([(-1.0, -1.2), (-3.4, -2.8 - lift * 0.3), (-5.6, -2.4 - lift * 0.2)], 3)
    vb = net_poly(bung, 5.6, 4.0)
    H.phan(vb, GIAY_TOI)
    for j in range(1, len(bung) - 1, 2):
        (tx, ty), (nx, ny) = _theo(bung, j)
        p = bung[j]
        H.net([(p[0] + nx * 2.6, p[1] + ny * 2.6), (p[0] - nx * 2.6, p[1] - ny * 2.6)], 0.42, 0.42)
    H.gach(vb, khoang=0.9, day=0.38, tu=0.5)
    # ngực + chân (ba đôi, mực)
    ng = (1.4, -4.2 - lift * 0.6)
    for x0, (a, b) in ((0.4, ((-1.4, 1.6), (-2.6, 3.4))), (1.6, ((0.4, 2.0), (0.0, 3.6))), (2.6, ((2.0, 1.6), (3.2, 3.2)))):
        H.net([(x0, ng[1] + 0.8), (x0 + a[0], ng[1] + a[1] + 0.8), (x0 + b[0], min(-0.2, ng[1] + b[1] + 0.8))], 0.42, 0.22)
    H.phan(tron(ng[0], ng[1], 2.6, 2.0, n=12), GIAY_TOI, vien=0.7)
    # đầu gỗ to (chữ ký mối lính), dẹt dài
    hx, hy = 5.6, -6.0 - lift
    dau = muot([(hx - 3.6, hy + 2.0), (hx - 3.8, hy - 1.4), (hx - 1.0, hy - 3.0), (hx + 2.6, hy - 2.6), (hx + 4.0, hy - 0.6),
                (hx + 3.4, hy + 1.8), (hx, hy + 2.8)], 3, kin=True)
    H.phan(dau, GO)
    H.khac([(hx - 2.6, hy - 1.6), (hx + 1.6, hy - 2.0)], 0.35, 0.12, het=True)
    H.khac([(hx - 1.8, hy - 0.2), (hx + 2.2, hy - 0.6)], 0.25, 0.1)
    H.gach(dau, khoang=0.9, day=0.38, tu=0.55)
    mat_son(H, hx + 1.4, hy - 0.8, 0.95 if not troi else 1.15)
    # râu chuỗi hạt
    for j, g in enumerate((rau_g, rau_g + 0.5)):
        x0, y0 = hx + 1.0 - j * 1.2, hy - 2.4
        pts = [(x0 + math.cos(-1.9 + g) * 1.6 * i, y0 + math.sin(-1.9 + g) * 1.6 * i + 0.25 * i * i) for i in range(5)]
        H.net(pts, 0.4, 0.22)
        for p in pts[1::2]:
            H.khoi(tron(p[0], p[1], 0.32, n=6))
    # hai hàm kéo mực (cong vào nhau; ha = độ mở)
    for s in (-1, 1):
        g0 = (hx + 3.4, hy + s * 0.5)
        mo = s * ha
        S = muot([g0, (hx + 6.4, hy + s * 0.9 + mo), (hx + 8.4, hy + s * 0.2 + mo * 1.2), (hx + 8.8, hy - s * 0.9 + mo * 0.6)], 3)
        H.phan(net_poly(S, 1.5, 0.25), MUC, vien=0.5)
        H.khac(S[1:-2], 0.2, 0.08, het=True)
        # răng hàm (giấy)
        p = S[len(S) // 2]
        H.sang_poly([(p[0] - 0.3, p[1] - s * 0.4), (p[0] + 0.4, p[1] - s * 0.5), (p[0] + 0.1, p[1] - s * 1.2)])


def moi_dat(tr, cx, cy, k=K, khung=0, seed=0):
    """0/1 = đứng trên mặt (râu lắc); 2 = trồi (ngóc cao, hàm mở, đất văng); 3 = chui (ụ đất + chóp râu, chóp hàm, mắt le lói)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    if khung == 3:
        _u_dat(H, 7.8, 3.4)
        for x, g in ((1.2, -0.3), (2.6, 0.2)):          # chóp râu
            pts = [(x + math.cos(-1.7 + g) * 1.4 * i, -2.8 + math.sin(-1.7 + g) * 1.4 * i + 0.2 * i * i) for i in range(4)]
            H.net(pts, 0.4, 0.2)
        for s in (-1, 1):                                # chóp hàm nhú khỏi khe
            H.phan(net_poly(muot([(4.0, -2.4), (5.4, -3.4 + s * 0.5), (6.2, -4.0 + s * 0.9)], 3), 1.0, 0.2), MUC, vien=0.45)
        H.khoi(muot([(-2.6, -1.8), (-0.4, -2.6), (2.0, -2.2), (0.2, -1.4)], 2, kin=True))
        H.phan(tron(-0.2, -2.0, 0.9, 0.5, n=10), SON, vien=0.0)
        H.in_len(tr)
        return
    troi = khung == 2
    if troi:   # đất văng
        for x, y, r in ((-9.0, -6.0, 0.8), (-7.0, -9.4, 0.6), (8.6, -9.6, 0.75), (10.4, -4.0, 0.55), (-3.6, -12.0, 0.5)):
            H.khoi(tron(x, y, r, r * 0.8, n=8, goc=x))
    _moi(H, 3.4 if troi else (0.0, 0.5, 0.0)[khung], 1.6 if troi else 0.3, (0.0, 0.35, -0.3)[khung], troi=troi)
    _u_dat(H, 7.6 + (1.2 if troi else 0.0), 2.6)
    H.in_len(tr)


# ---------------------------------------------------------------- tờ

# (id, hàm, số khung, tâm cục bộ logic (so với chân), khoá logic lõi (= quai.json tham_so_ai), màu hạt, ghi chú, hoạt cảnh, fps, thêm, phóng thêm)
QUAI_C5 = [
    ("loc_lua", loc_lua, 3, (0.0, -9.0), dict(tam=[8, 9], khung=[16, 16]), ("lua_cao", "son"),
     "Lốc Lửa (huc, chi_cham_khi_huc): khung 0/1 = xoáy (dải lệch pha), khung 2 = vạch báo 0,6 s + lao (cột nghiêng, lửa kéo sau)",
     None, {"di": 6}, None, 1.12),
    ("bu_nhin_rom", bu_nhin_rom, 3, (0.0, -9.0), dict(tam=[8, 9], khung=[16, 16]), ("nghe_nhat", "son"),
     "Bù Nhìn Rơm (tach): hình nộm rơm trên cọc, đầu nút rơm không mặt người; khung 0/1 = lắc, khung 2 = vươn; chết: bung 2 Rơm Cháy",
     None, {"di": 3}, {"chet_tach": {"quai_con": "rom_chay", "so": 2}}, 1.1),
    ("rom_chay", rom_chay, 2, (0.0, -4.0), dict(tam=[5, 6], khung=[10, 10]), ("lua_cao", "nghe_nhat"),
     "Rơm Cháy: quái phụ của Bù Nhìn Rơm, lao thẳng; khung 0/1 = nhảy, lửa nhấp", None, {"di": 6}, None, 1.15),
    ("chau_chau_lua", chau_chau_lua, 3, (0.0, -5.0), dict(tam=[5, 5], khung=[10, 10]), ("lua_cao", "son"),
     "Châu Chấu Lửa (bay vòng, bầy 3; Châu Chấu Chúa gọi ra): khung 0/1 = đập cánh (8 fps), khung 2 = nháy 0,45 s + lao (cánh xếp)",
     None, {"di": 8}, {"bay": True}, 1.45),
    ("qua_khoi", qua_khoi, 3, (0.0, -8.0), dict(tam=[8, 8], khung=[16, 16], neo_ban=[8, 8]), ("muc", "son"),
     "Quạ Khói (bay trôi + ban_toa): khung 0/1 = vỗ cánh, khung 2 = xòe cánh há mỏ (báo 0,6 s) rồi bắn tỏa 8 viên từ neo_ban = tâm thân",
     None, {"di": 5}, {"bay": True}, 1.15),
    ("moi_dat", moi_dat, 4, (0.0, -8.0), dict(tam=[8, 9], khung=[16, 16], neo_ban=[8, 4]), ("go", "son"),
     "Mối Đất (don_tho chui_dat như Rễ Quỷ): khung 0/1 = đứng trên mặt, khung 2 = trồi (vòng đỏ ≥ 0,6 s trước, sát thương bán kính 12) "
     "/ bắn từ neo_ban = hàm; khung 3 = CHUI (ụ đất nứt + chóp râu, chóp hàm): view vẽ khi ẩn và lúc chui xuống",
     {"di": [0, 1], "ra_don": [2], "chui": [3]}, None, None, 1.15),
    ("binh_khoi", binh_khoi, 3, (0.0, -8.0), dict(tam=[8, 8], khung=[16, 16], neo_ban=[12, 8]), ("muc", "son"),
     "Binh Khói (ban_thang, Phòng 0 fork Gióng — clone Tôm Binh): lính khói nhỏ, khung 0/1 = trôi, khung 2 = ngắm "
     "(chúi tới, giáo ngang); bắn 1 viên thẳng từ neo_ban = đầu giáo",
     None, {"di": 5}, None, 1.15),
]
MAU_HEX = {"son": SON, "muc": MUC, "nghe_nhat": NGHE_NHAT, "giay_toi": GIAY_TOI, "lua_cao": LUA_CAO, "go": GO, "go_sang": GO_SANG}
PAD = KQU.PAD


def _sinh_mot(ten, fn, n, tcb, logic, mau_hat, ghi, hc, fps, them, b):
    """Một tờ quái chương 5 (như kg_quai._sinh_mot, tên quai/<id>.png không tiền tố). Hình phóng KQ × b; ô đo theo hộp bao mọi khung."""
    kq = KQU.KQ * b
    big, ox0, oy0 = 900, 450, 450
    cxp, cyp = ox0 + tcb[0] * kq, oy0 + tcb[1] * kq
    hop = [big, big, 0, 0]
    for f in range(n):
        a = KK.khung(big, big, lambda tr, f=f: fn(tr, ox0, oy0, k=kq, khung=f, seed=f), seed=31)
        x0, y0, x1, y1 = KK.bao(a, 4)
        hop = [min(hop[0], x0), min(hop[1], y0), max(hop[2], x1), max(hop[3], y1)]
    nua_w = max(cxp - hop[0], hop[2] - cxp) + PAD
    W = int(math.ceil(2 * nua_w / 8.0) * 8)
    Hh = int(math.ceil((hop[3] - hop[1] + 2 * PAD) / 8.0) * 8)
    tam_px = [W // 2, int(round(cyp - hop[1] + PAD))]
    goc_x, goc_y = tam_px[0] - tcb[0] * kq, tam_px[1] - tcb[1] * kq
    ks = []
    for f in range(n):
        a = KK.khung(W, Hh, lambda tr, f=f: fn(tr, goc_x, goc_y, k=kq, khung=f, seed=f), seed=31)
        assert not KK.cham_mep(a), f"{ten} khung {f} chạm mép ({W} × {Hh})"
        ks.append(a)
    to = KK.to(ks, n)
    KK.giu_cach_dan(to, ac_mong=True)   # 06 §2: mép pha không sát lõi đạn địch, cả sau Ác Mộng
    rel = f"quai/{ten}.png"
    chung.luu(to, rel)
    info = dict(logic)
    info.update(khung_px=[W, Hh], ti_le=KK.TI_LE, cot=n, hang=1, huong_ve="phai", tam_px=tam_px,
                chan_px=[int(round(goc_x)), int(round(goc_y))],
                hoat_canh=hc or ({"di": [0, 1], "ra_don": [2]} if n == 3 else {"di": [0, 1]}),
                fps_goi_y=fps or {"di": 4}, mau_hat=list(mau_hat), mau_hat_hex=[MAU_HEX[m] for m in mau_hat], ti_hinh=KQU.Q_TI,
                ti_hinh_them=b)
    lt = logic["tam"]
    if "neo_ban" in logic:
        nb = logic["neo_ban"]
        info["neo_ban_px"] = [tam_px[0] + int((nb[0] - lt[0]) * K), tam_px[1] + int((nb[1] - lt[1]) * K)]
    if them:
        info.update(them)
    info["ghi_chu"] = (ghi + ". Yêu vật sinh từ khói lửa binh đao (sang_tao, docs/11 §2 #6; tools/sinh_hinh/kg_quai_c5.py). HD (06 §0): tờ dùng "
                       "khung_px / tam_px / *_px (px texture), Sprite2D.scale = ti_le, offset = −tam_px; khoá khung/tam/neo_ban không hậu tố là toạ "
                       "độ LOGIC cho lõi (assets/data/quai.json) — neo_ban_px = tam_px + 4 × (neo_ban − tam). chan_px = điểm chạm đất (fx/bong.png).")
    chung.dang_ky(rel, **info)
    return to


def sinh() -> list:
    out = []
    for ten, fn, n, tcb, logic, mau, ghi, hc, fps, them, b in QUAI_C5:
        out.append((f"quai/{ten}.png", _sinh_mot(ten, fn, n, (tcb[0] * b, tcb[1] * b), logic, mau, ghi, hc, fps, them, b), 1))
    return out


if __name__ == "__main__":
    chi = [a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--chi=")]
    if chi:
        QUAI_C5[:] = [q for q in QUAI_C5 if q[0] in chi[0].split(",")]
    sinh()
    chung.ghi_khung_json()
