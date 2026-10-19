#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""bang_nhan_vat.png — Lạc Long Quân (đứng, đánh, đánh quay lưng, Hóa Rồng), 5 quái chương 1, đầu Thuồng Luồng (+ đầu Ngư Tinh),
mỗi hình: PHÓNG TO (xem chất liệu) + CỠ THẬT trên máy 1080 (đặt trên nền cát chương 1) + BÓNG HÌNH (kiểm đọc hình).
Cuối bảng: thử đạn địch / đạn ta / vạch báo trên nền 3 chương."""
from __future__ import annotations

import math
import os
import sys

import cv2
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sm_core import P, Canvas, Pen, text, tex_then, tex_vang, rac_vang, hx, OUT, mix, smooth, catmull
import sm_nv as N
import sm_fx as F
import sm_canh as C

W = 2000


def bong_hinh(spr):
    b = Canvas(spr.w, spr.h)
    b.a = (spr.a > 0.35).astype(np.float32) * 0.98
    b.c = np.asarray(P['then'], np.float32)[None, None, :] * b.a[..., None]
    b.anchor = getattr(spr, 'anchor', (spr.w / 2, spr.h / 2))
    return b


def nen_cat(w, h, seed=0):
    cv = Canvas(w, h, P['cat1'])
    tx = C.Tex(cv, 4, seed)
    m = np.ones((h, w), np.float32)
    nuoc = np.zeros((h, w), np.float32)
    nuoc[:, :6] = 1
    C.ve_cat(cv, tx, m, nuoc, 4)
    return cv


def nen_chuong(w, h, k, seed=0):
    if k == 1:
        return nen_cat(w, h, seed)
    if k == 2:
        base, lop, dust = hx('#0E0B1A'), hx('#3A2A5C'), P['bac2']
    else:
        base, lop, dust = hx('#0B160C'), hx('#34552A'), P['vang3']
    cv = Canvas(w, h, base)
    cv.fill(np.ones((h, w), np.float32), tex_then(h, w, seed=seed + 2, base=base, lop=lop, amt=0.8))
    yy = np.mgrid[0:h, 0:w][0].astype(np.float32)
    n = C.fbm(h, w, 60, 3, seed)
    f = (yy + n * 120) / 60
    ln = smooth(1.6, 0.4, np.abs(f - np.round(f)) * 60) * smooth(0.3, 0.5, n)
    cv.fill(ln, tex_vang(h, w, 20, seed) if k == 3 else P['bac1'], 0.6)
    cv.fill(rac_vang(h, w, 0.002, seed + 1), dust, 0.7)
    return cv


def o_hinh(cv, x, y, w, h, ten, ghi, big, real, nen_real, chu=True, sh=190):
    """Một ô: phóng to trên nền then (trên) + dải cát với cỡ thật và bóng hình (dưới)."""
    top_h = h - sh
    panel = Canvas(w, top_h, hx('#120D0A'))
    panel.fill(np.ones((top_h, w), np.float32), tex_then(top_h, w, seed=x + y, amt=0.5))
    # sàn đặt chân mờ
    m = np.zeros((top_h, w), np.float32)
    cv2.ellipse(m, (w // 2, int(top_h * 0.86)), (int(w * 0.36), int(top_h * 0.05)), 0, 0, 360, 1.0, -1)
    panel.fill(cv2.GaussianBlur(m, (0, 0), 12), P['then'], 0.6)
    bx = w / 2 - big.w / 2
    by = top_h * 0.88 - getattr(big, 'anchor', (0, big.h * 0.9))[1] if getattr(big, 'feet', True) else (top_h + 70) / 2 - big.h / 2
    by = max(70, min(by, top_h - big.h - 4))
    panel.blit(big, bx, by)
    cv.blit(panel, x, y)
    # khung chỉ vàng
    fr = np.zeros((cv.h, cv.w), np.float32)
    cv2.rectangle(fr, (x, y), (x + w - 1, y + h - 1), 1.0, 2)
    cv.fill(fr, P['vang2'], 0.8)
    # dải cỡ thật
    strip = nen_real(w - 4, sh - 4)
    sx = w * 0.27
    for spr, cx in ((real, sx), (bong_hinh(real), w * 0.74)):
        ax, ay = getattr(spr, 'anchor', (spr.w / 2, spr.h / 2))
        if getattr(real, 'feet', True):
            strip.blit(spr, cx - ax, (sh - 4) * 0.9 - ay)
        else:
            strip.blit(spr, cx - spr.w / 2, (sh - 4) / 2 + 12 - spr.h / 2)
    cv.blit(strip, x + 2, y + top_h)
    text(cv, 'cỡ thật', x + 14, y + top_h + 8, 18, P['trung'], bold=False)
    text(cv, 'bóng hình', x + w - 14, y + top_h + 8, 18, P['trung'], bold=False, anchor='ra')
    if chu:
        text(cv, ten, x + 16, y + 14, 30, P['vang3'], outline=2)
        text(cv, ghi, x + 16, y + 52, 18, P['trung_toi'], bold=False)


def chuoi_rong(s, scale_head=1.0):
    """Ghép rồng nước: đầu + 4 đốt + đuôi dọc đường cong (Hóa Rồng)."""
    Wc, Hc = int(70 * s), int(44 * s)
    cv = Canvas(Wc, Hc)
    pen = Pen(cv, 0, 0, s)
    path = [(58, 20), (46, 26), (34, 22), (24, 16), (14, 20), (6, 28)]
    pts = catmull(path, 10, closed=False)
    # chọn điểm cách đều ~10 đv
    sel = [pts[0]]
    acc = 0
    for i in range(1, len(pts)):
        acc += math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1])
        if acc >= 10.5:
            sel.append(pts[i]); acc = 0
    sel = sel[:6]
    tp = catmull(path, 12, closed=False)
    rib = pen.stroke(tp[::-1], [1, 6, 9, 9, 8, 6], 0)
    cv.glow(rib, P['ngoc3'], 3 * s, 0.35)
    for i in range(len(sel) - 1, 0, -1):
        a, b = sel[i], sel[i - 1]
        ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        spr = N.ve_rong_dot(s, r=6.0 - i * 0.4, seed=i, duoi=(i == len(sel) - 1))
        F.dat_sprite(cv, pen, spr, a[0], a[1], rot=-ang)
    a, b = sel[0], sel[1]
    ang = math.degrees(math.atan2(a[1] - b[1], a[0] - b[0]))
    F.dat_sprite(cv, pen, N.ve_rong_dau(s * scale_head), a[0] + 2, a[1], rot=-ang)
    cv.feet = False
    return cv


def main(out=None):
    H = 3250
    cv = Canvas(W, H, hx('#0B0807'))
    cv.fill(np.ones((H, W), np.float32), tex_then(H, W, seed=1, amt=0.45))
    text(cv, 'Bảng nhân vật — Sơn mài phát sáng', 40, 30, 52, P['vang3'], outline=3, tex=tex_vang(H, W, 24, 3))
    text(cv, 'Luật: khối sơn 3 nấc + vệt bóng sắc · viền then 0,9 đv (≈3,6 px máy) · kẻ chỉ vàng phe ta/trùm · vỏ trứng cho mảng ngà · '
             'quái vẽ to hơn hitbox ×1,3. "Cỡ thật" = đúng số px trên máy 1080×1920.', 40, 100, 22, P['trung_toi'], bold=False)
    # ── A. Long Quân ──
    y = 160
    text(cv, 'LẠC LONG QUÂN', 40, y, 30, P['ngoc4'], outline=2)
    y += 50
    cols = [('Đứng', 'khung 24×24 · hitbox r4', N.ve_long_quan(7.2, 'dung'), N.ve_long_quan(4.2, 'dung')),
            ('Đánh (ném lao)', 'khung "ném" 3', N.ve_long_quan(7.2, 'nem'), N.ve_long_quan(4.2, 'nem')),
            ('Đánh quay lưng', 'khi bắn lên trên (hướng "lên")', N.ve_long_quan(7.2, 'lung'), N.ve_long_quan(4.2, 'lung')),
            ('Hóa Rồng', 'đầu + 4 đốt + đuôi, xoay theo hướng lao', chuoi_rong(5.0), chuoi_rong(2.6))]
    cw = (W - 80 - 3 * 20) // 4
    for i, (ten, ghi, big, real) in enumerate(cols):
        o_hinh(cv, 40 + i * (cw + 20), y, cw, 760, ten, ghi, big, real, lambda w, h: nen_cat(w, h, 3), sh=270)
    # ── B. Quái chương 1 ──
    y += 800
    text(cv, 'QUÁI CHƯƠNG 1 — BIỂN ĐÔNG', 40, y, 30, P['son_sang'], outline=2)
    y += 50
    sk = 3.8
    q = [('Tôm Binh', 'ngắm (càng giơ) · bắn thẳng', N.ve_tom_binh(10, True), N.ve_tom_binh(sk, True)),
         ('Cua Đá', 'mai lát bạc = giáp ×0,6', N.ve_cua_da(9), N.ve_cua_da(sk * 1.05)),
         ('Sứa Lửa', 'sáng lên 0,6 s trước khi nổ', N.ve_sua_lua(10, sang=1.0), N.ve_sua_lua(sk, sang=1.0)),
         ('Cá Kiếm', 'húc theo vạch đỏ', N.ve_ca_kiem(8), N.ve_ca_kiem(sk * 1.05)),
         ('Ốc Mượn Hồn', 'chết: vỡ vỏ thành 2 Ốc Con', N.ve_oc_muon_hon(10), N.ve_oc_muon_hon(sk))]
    cw = (W - 80 - 4 * 20) // 5
    for i, (ten, ghi, big, real) in enumerate(q):
        big.feet = False
        real.feet = False
        o_hinh(cv, 40 + i * (cw + 20), y, cw, 660, ten, ghi, big, real, lambda w, h: nen_cat(w, h, 4), sh=210)
    # ── C. Trùm ──
    y += 700
    text(cv, 'TRÙM PHỤ & TRÙM', 40, y, 30, P['vang3'], outline=2)
    y += 50
    t1 = N.ve_thuong_luong_dau(7, ha=False); t1.feet = False
    t2 = N.ve_thuong_luong_dau(7, ha=True); t2.feet = False
    r1 = N.ve_thuong_luong_dau(4.4, ha=True); r1.feet = False
    ng = N.ve_ngu_tinh_dau(4.6, ha=1.0); ng.feet = False
    rn = N.ve_ngu_tinh_dau(3.6, ha=1.0); rn.feet = False
    cw3 = (W - 80 - 2 * 20) // 3
    rt = N.ve_thuong_luong_dau(4.0, ha=False); rt.feet = False
    r1 = N.ve_thuong_luong_dau(4.0, ha=True); r1.feet = False
    o_hinh(cv, 40, y, cw3, 900, 'Thuồng Luồng — ngậm', 'đầu 24×24 (×1) · đốt nhận ×0,5', t1, rt, lambda w, h: nen_cat(w, h, 5), sh=330)
    o_hinh(cv, 40 + cw3 + 20, y, cw3, 900, 'Thuồng Luồng — há', 'khung đòn B / D', t2, r1, lambda w, h: nen_cat(w, h, 6), sh=330)
    o_hinh(cv, 40 + 2 * (cw3 + 20), y, cw3, 900, 'Ngư Tinh — há (×3)', 'mắt mặt trời · hàm đỏ = điểm yếu', ng, rn, lambda w, h: nen_cat(w, h, 7), sh=360)
    # ── D. Thử đọc đạn trên nền 3 chương ──
    y += 940
    text(cv, 'THỬ ĐỌC ĐẠN TRÊN NỀN 3 CHƯƠNG (cỡ thật)', 40, y, 30, P['danA_vien'], outline=2)
    text(cv, 'Đạn địch: lõi hồng/xanh chanh dành riêng + tâm trắng + viền ngà + vành then + quầng. Đạn ta: đồng/vàng ấm, không bao giờ hồng/chanh.',
         40, y + 44, 20, P['trung_toi'], bold=False)
    y += 80
    cw3 = (W - 80 - 2 * 20) // 3
    names = ['Chương 1 · bãi cát sơn mài', 'Chương 2 · đêm Long Biên', 'Chương 3 · rừng thiêng']
    for k in range(3):
        x = 40 + k * (cw3 + 20)
        sw = nen_chuong(cw3, 300, k + 1, seed=k * 5)
        pen = Pen(sw, 0, 0, 4)
        F.vach_bao(sw, pen, (14, 60), (90, 60), w=6.0)
        F.vong_bao(sw, pen, 130, 52, 14)
        for j, r in enumerate((2.0, 2.6, 3.1)):
            F.dat_sprite(sw, pen, N.ve_dan_dich(4, 'A', r), 20 + j * 16, 26)
            F.dat_sprite(sw, pen, N.ve_dan_dich(4, 'B', r), 20 + j * 16, 46)
        lao = N.ve_lao(3.4); lao.anchor = (lao.w / 2, 4 * 3.4)
        for j in range(3):
            F.vet_lao(sw, pen, 76 + j * 6, 30, -90, 22)
            F.dat_sprite(sw, pen, lao, 76 + j * 6, 30)
        F.dat_sprite(sw, pen, N.ve_vo_so(3.6), 110, 30)
        F.so_sat_thuong(sw, pen, 100, 66, '126', 'chi_mang', 13)
        F.so_sat_thuong(sw, pen, 128, 22, 'Né!', 'ne', 8)
        cv.blit(sw, x, y)
        text(cv, names[k], x + 12, y + 300 - 34, 20, P['trung'], outline=1)
    out = out or os.path.join(OUT, 'bang_nhan_vat.png')
    cv.save(out, bg=P['then'])


if __name__ == '__main__':
    import time
    t = time.time()
    main()
    print('xong', time.time() - t)
