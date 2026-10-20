#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hiệu ứng HD mốc M2 (luồng D): kỹ năng Mộc / Thổ / Song Kỹ / Thần khí mới + đòn Ngư Tinh. Cùng luật kg_fx (HUONG §6):
đòn TA = nghệ (+ nhũ chỉ cho Song Kỹ bậc Thần), không bao giờ son diện rộng (son = nguy hiểm); không quầng mịn; mọi khung đặc, mép sần.
Màu hành LUC / BAC / THO chỉ dùng trên giao diện (kg_mau) → Mộc in bằng giấy + mực + nghệ, Kim (bạc) = trắng điệp + chàm sáng, Thổ = giấy ố + mực.

Tờ (godot/assets/, ti_le 0,25, tâm khung = pos trừ khi ghi khác):
  ho_ve/rua_vang.png   Rùa Vàng (tho_rua_vang): mai rùa nghệ vảy lục giác đục, nhìn từ trên, đầu chĩa PHẢI; 2 khung bơi
  fx/khien_dat.png     Khiên Đất (tho_khien_dat): vòng 7 phiến đá 3/4 quanh người — `co` [0, 1] lặp, `vo` [2, 3, 4] khi chặn đòn
  fx/rung_dat.png      Rung Đất (tho_rung_dat, R 40 logic): đất nứt toả + vòng đất văng + vành nghệ; 5 khung một lần
  fx/hoi_mau.png       hồi máu kỹ năng (moc_hoi_xuan, moc_mau_cay, moc_hut_nhua, tho_nui_vung, tk_ngoc_bien): lá giấy gân nghệ + thoi nghệ bay lên
  fx/re_troi.png       Rễ Trói / Rừng Ngập Mặn (moc_re_troi, sk_thuy_moc): rễ mực đục vân trồi lên quấn quái — `troi` [0, 1], `giu` [2], `tan` [3]
  fx/mua_bac.png       Mưa Bạc (sk_kim_thuy): khung 0 = mũi nước bạc đang rơi (mũi xuống), 1–3 = vỡ toé khi chạm
  fx/dung_nham.png     Dung Nham (sk_hoa_tho, R 24 logic): vũng nghệ + bọt NHŨ + vỏ mực nứt — `chay` [0, 1, 2] lặp, `tan` [3, 4]
  dan/manh_dong.png    Giáp Đồng Đông Sơn (sk_tho_kim): mảnh đồng thoi nghệ sống trắng, 16 hướng 8 × 2 (như lao)
  fx/hut.png           Ngư Tinh C/C' "há miệng hút": vệt nước mực + điệp cong chụm về miệng — tâm khung = mieng; 4 khung lặp
  fx/song_quet.png     Ngư Tinh D "sóng quét": dải sóng Đông Sơn lát ngang (1024 px = 256 logic), thân KHỐI MỰC gạch giấy, mép quét răng cưa
                       vành SON (nguy hiểm; chàm để riêng cho khe an toàn), đỉnh bọt cuộn — 2 khung, đáy răng = mép sóng
  fx/gach_cham.png     khe an toàn của D (03: "khe an toàn tô xanh"): gạch chàm 45° ngược chiều gạch son, lát lặp
  fx/chem.png          chém ba khúc (Ngư Tinh chết, mockup_trum "chém Ngư Tinh làm ba khúc"): vệt chém nghệ lõi trắng vành mực răng cưa,
                       vẽ ngang (+x), view xoay theo đường chém; 4 khung
"""
from __future__ import annotations

import math
import random

import numpy as np
from scipy import ndimage

import chung
import kg_khung as KK
from kg_fx import _to, CHAM_MEP, muc_loang, no_sao
from kg_hinh import Hinh
from kg_khac import Bien, K, cung, muot, net_poly, sao_poly, tron, xoan
from kg_mau import CHAM, CHAM_SANG, GIAY, GIAY_TOI, MUC, NGHE, NGHE_NHAT, NHU, NHU_SANG, SON, TRANG


def _thoi(v, x, y, a, s):
    v.poly([(x + math.cos(a) * s * 2, y + math.sin(a) * s * 2), (x - math.sin(a) * s * 0.7, y + math.cos(a) * s * 0.7),
            (x - math.cos(a) * s, y - math.sin(a) * s), (x + math.sin(a) * s * 0.7, y - math.cos(a) * s * 0.7)])


def _in_vien(tr, fn, bb, mau, vien=5, a=1.0):
    """In hình `fn` màu `mau` có vành mực nở `vien` px (lối in hạt/mảnh của kg_fx)."""
    m, x0, y0 = tr.mat_na(fn, bb)
    tr.phu(np.clip(ndimage.grey_dilation(m, size=(vien, vien)), 0, 1), x0, y0, MUC, a)
    tr.phu(m, x0, y0, mau, a)


# ---------------------------------------------------------------- Rùa Vàng

def sinh_rua_vang():
    S = 96
    fns = []
    for i in range(2):
        def f(tr, i=i):
            H = Hinh(Bien(S / 2, S / 2, K), vien=0.75, seed=3)
            sw = 1 if i == 0 else -1
            # 4 chân chèo + đuôi (dưới mai)
            for (x, y, g) in ((3.2, -4.4, -0.9), (3.2, 4.4, 0.9), (-3.6, -4.0, -2.3), (-3.6, 4.0, 2.3)):
                g2 = g + sw * 0.35 * (1 if x > 0 else -1)
                e = (x + math.cos(g2) * 3.2, y + math.sin(g2) * 3.2)
                H.phan(net_poly([(x, y), e], 1.9, 1.1), NGHE_NHAT, vien=0.55)
            H.phan([(-6.6, -0.8), (-9.2, 0.0), (-6.6, 0.8)], NGHE_NHAT, vien=0.5)
            # đầu
            H.phan(muot(tron(7.6, 0.0, 2.0, 1.6, n=10), 2, kin=True), NGHE_NHAT, vien=0.6)
            H.khoi(tron(8.4, -0.9, 0.38, n=6))
            H.khoi(tron(8.4, 0.9, 0.38, n=6))
            # mai: nghệ, vành mực, vảy lục giác đục, chấm nhũ ở giữa (bậc Quý: không nhũ — giữ nghệ)
            mai = tron(0, 0, 6.2, 5.2, n=20)
            H.phan(mai, NGHE, vien=0.85)
            hx = [(0, 0)] + [(math.cos(a) * 3.6, math.sin(a) * 3.0) for a in [k * math.tau / 6 for k in range(6)]]
            for (cx, cy) in hx:
                H.khac(tron(cx, cy, 1.35, 1.15, n=6) + [tron(cx, cy, 1.35, 1.15, n=6)[0]], 0.3, 0.3)
            H.khac(cung(0, 0, 4.9, math.radians(190), math.radians(290), 8), 0.55, 0.25, het=True)
            H.gach(mai, khoang=1.0, day=0.35, tu=0.66)
            H.in_len(tr)
        fns.append(f)
    return _to("ho_ve/rua_vang.png", S, S, fns, fps_goi_y=5, hoat_canh={"boi": [0, 1]}, ban_kinh_chan=4,
               ghi_chu=("Rùa Vàng hộ vệ (tho_rua_vang; Kim Quy): mai nghệ ≈ 12 × 10 logic (hitbox chặn đạn 8 × 8), vẽ nhìn PHẢI — xoay theo "
                        "tiếp tuyến quỹ đạo quanh người như ran_nuoc; tâm khung = pos."))


# ---------------------------------------------------------------- Khiên Đất

def _phien(H, cx, cy, goc, s=1.0, lech=0.0):
    """Một phiến đá 3/4: mặt trên giấy ố, mặt trước khối mực vân đục."""
    ca, sa = math.cos(goc), math.sin(goc)
    P = lambda u, v: (cx + (u * ca - v * sa) * s, cy + (u * sa + v * ca) * s)
    tren = [P(-2.6, -1.6), P(2.4, -1.9), P(2.9, 0.9), P(-2.2, 1.4)]
    truoc = [P(-2.2, 1.4), P(2.9, 0.9), (P(2.9, 0.9)[0], P(2.9, 0.9)[1] + 2.2 * s), (P(-2.2, 1.4)[0], P(-2.2, 1.4)[1] + 2.0 * s)]
    H.khoi(truoc)
    H.khac([(truoc[0][0] + 1.2 * s, truoc[0][1] + 0.5 * s), (truoc[0][0] + 1.2 * s, truoc[0][1] + 1.6 * s)], 0.35, 0.2)
    H.phan(tren, GIAY_TOI, vien=0.7)
    H.gach(tren, khoang=1.0, day=0.35, tu=0.6)


def sinh_khien_dat():
    S = 240
    c = S / 2
    fns = []
    R = 13.0
    for i in range(5):
        def f(tr, i=i):
            H = Hinh(Bien(c, c, K), vien=0.8, seed=7 + i)
            vo = i >= 2
            t = (i - 2) / 2.0 if vo else 0.0
            for j in range(7):
                a = j / 7 * math.tau + (0.08 if i == 1 else 0.0)
                r = R * (1.0 + 0.55 * t) if vo else R
                x, y = math.cos(a) * r, math.sin(a) * r * 0.62
                if vo and i == 4 and j % 2:
                    continue
                _phien(H, x, y + (1.4 * t * t * 6 if vo else 0.0), a * 0.3 + (t * 1.2 * (1 if j % 2 else -1)), s=(1.0 - 0.35 * t) * 1.1)
            if not vo:   # dây nghệ nối các phiến (khiên đang bật)
                pts = [(math.cos(a) * R, math.sin(a) * R * 0.62) for a in [k / 28 * math.tau for k in range(29)]]
                H.phan(net_poly(pts, 0.55, 0.55), NGHE, vien=0.35)
            H.in_len(tr)
            if vo:   # bụi đất văng (thoi giấy ố vành mực)
                rnd = random.Random(30 + i)

                def bui(v):
                    for _ in range(10):
                        a = rnd.uniform(0, math.tau)
                        d = (R + 4 + 6 * t) * K
                        _thoi(v, c + math.cos(a) * d, c + math.sin(a) * d * 0.62, a, 2.4 * (1.2 - t * 0.5))
                _in_vien(tr, bui, (0, 0, S, S), GIAY_TOI)
        fns.append(f)
    return _to("fx/khien_dat.png", S, S, fns, fps_goi_y={"co": 3, "vo": 12}, hoat_canh={"co": [0, 1], "vo": [2, 3, 4]}, ban_kinh=13,
               ghi_chu=("Khiên Đất (tho_khien_dat): tâm khung = tam_hitbox Long Quân; `co` lặp khi khiên sẵn sàng (vẽ SAU nhân vật — vòng "
                        "dẹt 3/4 quanh chân/ngực), `vo` một lần khi khiên chặn đòn (rồi ẩn tới lúc hồi). Đá giấy ố + mực, dây nghệ = phe ta."))


# ---------------------------------------------------------------- Rung Đất

def sinh_rung_dat():
    R = 40.0 * K
    S = int(2 * R + 64)
    c = S / 2
    fns = []
    rnd0 = random.Random(9)
    nut = []
    for j in range(9):
        a = j / 9 * math.tau + rnd0.uniform(-0.2, 0.2)
        pts = [(0.0, 0.0)]
        for k in range(1, 6):
            d = k / 5
            pts.append((math.cos(a + rnd0.uniform(-0.18, 0.18)) * d, math.sin(a + rnd0.uniform(-0.18, 0.18)) * d))
        nut.append(pts)
    for i in range(5):
        def f(tr, i=i):
            e = [0.35, 0.65, 0.9, 1.0, 1.05][i]
            mo = [1.0, 1.0, 1.0, 0.75, 0.45][i]
            bb = (0, 0, S, S)

            def ve_nut(v, w):
                for pts in nut:
                    v.net([(c + x * R * e * 0.92, c + y * R * e * 0.92) for x, y in pts], 0, wfn=lambda t: w * (1 - t) ** 0.7)
            tr.muc(lambda v: ve_nut(v, 17.0 * mo), bb, a=1.0, lo=0.3)
            m, x0, y0 = tr.mat_na(lambda v: ve_nut(v, 8.0 * mo), bb)
            tr.phu(m, x0, y0, NGHE, 1.0)
            if i <= 3:   # vành sóng đất: cung nghệ đứt khúc vành mực ở bán kính hiện tại
                def vanh(v, w):
                    n = 14
                    for j in range(n):
                        a0 = j / n * math.tau
                        v.duong(cung(c, c, R * e, a0, a0 + 0.7 * math.tau / n, 6), w)
                tr.muc(lambda v: vanh(v, 13 * mo), bb, a=1.0, lo=0.2)
                m, x0, y0 = tr.mat_na(lambda v: vanh(v, 6 * mo), bb)
                tr.phu(m, x0, y0, NGHE, 1.0)
            rnd = random.Random(50 + i)

            def dat(v):
                for _ in range(16):
                    a = rnd.uniform(0, math.tau)
                    d = R * e * rnd.uniform(0.75, 1.08)
                    _thoi(v, c + math.cos(a) * d, c + math.sin(a) * d, a, rnd.uniform(3.0, 5.5) * mo)
            _in_vien(tr, dat, bb, GIAY_TOI, vien=7)
        fns.append(f)
    return _to("fx/rung_dat.png", S, S, fns, cot=5, fps_goi_y=16, hoat_canh={"no": [0, 1, 2, 3, 4]}, ban_kinh=40,
               ghi_chu=("Rung Đất (tho_rung_dat, bán kính 40 logic): tâm = Long Quân, một lần 16 fps, vẽ lớp dưới (sàn). Đất nứt toả mực lõi "
                        "nghệ + vành nghệ đứt khúc + đất văng giấy ố. scale = radius / 40. Dung Nham (sk_hoa_tho) để thêm fx/dung_nham.png."))


# ---------------------------------------------------------------- hồi máu

def sinh_hoi_mau():
    S = 240
    c = S / 2
    fns = []
    rnd0 = random.Random(4)
    la = [(rnd0.uniform(-14, 14), rnd0.uniform(-2, 10), rnd0.uniform(-0.6, 0.6), rnd0.uniform(1.3, 1.8)) for _ in range(5)]
    thoi = [(rnd0.uniform(-16, 16), rnd0.uniform(-6, 12), rnd0.uniform(0.6, 1.1)) for _ in range(7)]
    for i in range(6):
        def f(tr, i=i):
            t = i / 5
            H = Hinh(Bien(c, c + 12 * K, K), vien=0.8, seed=12)
            for j, (x, y, g, s) in enumerate(la):
                if t > 0.8 and j % 2:
                    continue
                yy = y - 18 * t * s
                g2 = -math.pi / 2 + g + 0.5 * math.sin(t * 5 + j)
                p0 = (x, yy)
                p1 = (x + math.cos(g2) * 6.5 * s, yy + math.sin(g2) * 6.5 * s)
                pts = [(p0[0] + (p1[0] - p0[0]) * u, p0[1] + (p1[1] - p0[1]) * u) for u in [k / 8 for k in range(9)]]
                H.phan(net_poly(pts, 0, wfn=lambda u: 2.2 * s * math.sin(math.pi * u) ** 0.8 + 0.05), GIAY, vien=0.6)
                H.phan(net_poly(pts[1:7], 0.35, 0.2), NGHE, vien=0.0)
            H.in_len(tr)

            def th(v):
                for j, (x, y, s) in enumerate(thoi):
                    if (j + i) % 3 == 0 and i > 0:
                        continue
                    yy = (y - 22 * t) * K
                    sz = 4.2 * s * (1.0 - 0.45 * t) * K / 4
                    v.poly([(c + x * K, c + 12 * K + yy - sz * 3), (c + x * K + sz, c + 12 * K + yy), (c + x * K, c + 12 * K + yy + sz * 3),
                            (c + x * K - sz, c + 12 * K + yy)])
                    v.poly([(c + x * K - sz * 3, c + 12 * K + yy), (c + x * K, c + 12 * K + yy - sz), (c + x * K + sz * 3, c + 12 * K + yy),
                            (c + x * K, c + 12 * K + yy + sz)])
            _in_vien(tr, th, (0, 0, S, S), NGHE, vien=5)
        fns.append(f)
    return _to("fx/hoi_mau.png", S, S, fns, fps_goi_y=10, hoat_canh={"hoi": [0, 1, 2, 3, 4, 5]},
               ghi_chu=("Hồi máu của kỹ năng/Thần khí (Hồi Xuân, Máu Cây, Hút Nhựa, Núi Vững, Ngọc Biển Đông): tâm = tam_hitbox Long Quân, "
                        "một lần 10 fps, lá giấy gân nghệ + sao thoi nghệ bay lên. Không dùng màu lục (LUC chỉ cho giao diện)."))


# ---------------------------------------------------------------- Rễ Trói

def sinh_re_troi():
    S = 144
    c = S / 2
    fns = []
    re = [(-1, 0.0), (1, 0.7), (-1, 2.1), (1, 3.0), (-1, 4.3)]
    for i in range(4):
        def f(tr, i=i):
            e = [0.45, 1.0, 1.0, 0.7][i]
            H = Hinh(Bien(c, c + 3 * K, K), vien=0.7, seed=21 + i)
            # gò đất nứt dưới quái
            H.phan(muot([(-11, 3.5), (-6, 1.5), (0, 2.2), (7, 1.2), (11, 3.6), (5, 6.0), (-6, 6.0)], 3, kin=True), GIAY_TOI, vien=0.6)
            H.gach(muot([(-11, 3.5), (-6, 1.5), (0, 2.2), (7, 1.2), (11, 3.6), (5, 6.0), (-6, 6.0)], 3, kin=True), khoang=1.0, day=0.35, tu=0.5)
            for k, (s_, a0) in enumerate(re):
                cao = 13.0 * e * (0.8 + 0.08 * k)
                pts = []
                for u in [j / 12 for j in range(13)]:
                    a = a0 + u * 3.4 * s_
                    rx = (8.5 - 2.5 * u) * (1.0 if i < 3 else 1.25)
                    pts.append((math.cos(a) * rx, 3.0 - cao * u + math.sin(a) * 1.2))
                H.net(pts, 2.8 * (1.0 if i < 3 else 0.7), 0.6)
                H.khac(pts[1:9], 0.7, 0.2, het=True)
                if i == 2:   # giữ: gai rễ nghệ nhỏ = phe ta
                    x, y = pts[8]
                    H.phan([(x, y - 1.2), (x + 1.4, y), (x, y + 1.2), (x - 1.4, y)], NGHE, vien=0.45)
            H.in_len(tr)
        fns.append(f)
    return _to("fx/re_troi.png", S, S, fns, fps_goi_y={"troi": 14, "tan": 8}, hoat_canh={"troi": [0, 1], "giu": [2], "tan": [3]}, ban_kinh=10,
               ghi_chu=("Rễ Trói (moc_re_troi) / Rừng Ngập Mặn (sk_thuy_moc): tâm khung = chân quái (pos + bán kính), trồi 2 khung rồi `giu` suốt "
                        "thời gian Trói, `tan` lúc hết. Vẽ TRÊN quái (rễ quấn trước thân). scale theo cỡ quái / 10 logic."))


# ---------------------------------------------------------------- Mưa Bạc

def sinh_mua_bac():
    S = 128
    c = S / 2
    fns = []

    def kim(tr):
        H = Hinh(Bien(c, c, K), vien=0.75, seed=31)
        than = [(0, 8.5), (2.0, -1.0), (1.2, -8.5), (0, -11), (-1.2, -8.5), (-2.0, -1.0)]
        H.phan(than, CHAM_SANG, vien=0.85)
        H.phan([(0, 7.0), (0.8, -1.0), (0, -7.5), (-0.8, -1.0)], TRANG, vien=0.0)
        for y in (-12.5, -14.5):
            H.net([(-1.6, y), (1.6, y - 0.4)], 0.5, 0.5)
        H.in_len(tr)
    fns.append(kim)
    for i in range(3):
        def f(tr, i=i):
            t = (i + 1) / 3
            bb = (0, 0, S, S)

            def vong(v, w):
                v.vong(c, c + 2 * K, (5 + 8 * t) * K, w)
            tr.muc(lambda v: vong(v, 15 * (1.2 - t)), bb, a=1.0, lo=0.2)
            m, x0, y0 = tr.mat_na(lambda v: vong(v, 7 * (1.2 - t)), bb)
            tr.phu(m, x0, y0, TRANG, 1.0)
            rnd = random.Random(60)

            def giot(v):
                for _ in range(7):
                    a = rnd.uniform(math.pi * 1.05, math.pi * 1.95)
                    d = (3 + 11 * t) * K
                    _thoi(v, c + math.cos(a) * d, c + 2 * K + math.sin(a) * d * 0.8 + 6 * t * t * K, a, 4.2 * (1.15 - t * 0.6))
            _in_vien(tr, giot, bb, CHAM_SANG, vien=5)
        fns.append(f)
    return _to("fx/mua_bac.png", S, S, fns, fps_goi_y=14, hoat_canh={"roi": [0], "vo": [1, 2, 3]},
               ghi_chu=("Mưa Bạc (sk_kim_thuy): `roi` khung 0 = mũi nước bạc mũi CHĨA XUỐNG (tâm khung = mũi − 8 logic), view thả từ trên xuống "
                        "quái (~0,25 s); `vo` một lần 14 fps tại điểm chạm (tâm = điểm chạm). Bạc = trắng điệp + chàm sáng (BAC chỉ cho giao diện)."))


# ---------------------------------------------------------------- Dung Nham (Song Kỹ: được nhũ)

def sinh_dung_nham():
    R = 24.0 * K
    S = int(2 * R + 48)
    c = S / 2
    fns = []
    rnd0 = random.Random(77)
    bo = [(math.cos(a) * (1 + rnd0.uniform(-0.12, 0.1)), math.sin(a) * 0.72 * (1 + rnd0.uniform(-0.12, 0.1))) for a in
          [k / 22 * math.tau for k in range(22)]]
    # lưới nứt cố định (vỏ dung nham), khung chỉ đổi bề rộng khe + bọt
    tam = [(-14 + 7 * (k % 5) + rnd0.uniform(-2, 2), -12 + 8 * (k // 5) + rnd0.uniform(-2, 2)) for k in range(20)]
    tam = [(x, y) for x, y in tam if (x / 20) ** 2 + (y / 15) ** 2 < 1.0]
    nut = []
    for (x, y) in tam:
        for _ in range(3):
            a = rnd0.uniform(0, math.tau)
            L = rnd0.uniform(6, 11)
            m = (x + math.cos(a) * L * 0.5 + rnd0.uniform(-1.5, 1.5), y + math.sin(a) * L * 0.5 * 0.72 + rnd0.uniform(-1.5, 1.5))
            nut.append([(x, y * 0.72), m, (x + math.cos(a) * L, (y + math.sin(a) * L) * 0.72)])
    for i in range(5):
        def f(tr, i=i):
            tan = max(0, i - 2)
            H = Hinh(Bien(c, c, K), vien=0.85, seed=40 + i)
            vung = muot([(x * 24, y * 24) for x, y in bo], 2, kin=True)
            H.phan(vung, NGHE, vien=1.2)
            H.khoi(muot([(x * 19.5, y * 19.5) for x, y in bo], 2, kin=True))
            w = [2.8, 3.2, 2.6, 1.6, 0.8][i]
            for k, pts in enumerate(nut):
                H.khac(pts, w * (0.8 + 0.4 * ((k * 0.37 + i * 0.2) % 1)), 0.25)
            if tan < 2:   # bọt nhũ sôi ở chỗ nứt giao nhau
                for k, (x, y) in enumerate(tam):
                    if (k + i) % 3 == 0:
                        H.nhu(tron(x, y * 0.72, 2.3 - 0.6 * tan, n=10), hat=1.2)
                        H.sang_poly(tron(x - 0.6, y * 0.72 - 0.6, 0.6, n=6))
            H.in_len(tr)
        fns.append(f)
    return _to("fx/dung_nham.png", S, S, fns, cot=5, fps_goi_y={"chay": 6, "tan": 4}, hoat_canh={"chay": [0, 1, 2], "tan": [3, 4]},
               ban_kinh=24,
               ghi_chu=("Dung Nham (sk_hoa_tho, bán kính 24 logic, 3 s): vẽ lớp SÀN dưới nhân vật; `chay` lặp 6 fps, 0,5 s cuối `tan` (khe nứt khép). "
                        "Đòn ta: vỏ mực nứt lộ lòng NGHỆ + bọt NHŨ (Song Kỹ bậc Thần, ≤ 5% màn) — KHÔNG son (son = nguy hiểm của yêu)."))


# ---------------------------------------------------------------- mảnh đồng (Giáp Đồng Đông Sơn)

def sinh_manh_dong():
    S = 64
    ks = []
    for i in range(16):
        def f(tr, i=i):
            g = KK.huong16(i)
            ca, sa = math.cos(g), math.sin(g)
            nx, ny = -sa, ca
            c = S / 2
            P = lambda u, v: (c + ca * u + nx * v, c + sa * u + ny * v)
            body = [P(14, 0), P(1, 6.2), P(-11, 0), P(1, -6.2)]
            bb = (0, 0, S, S)
            m, x0, y0 = tr.mat_na(lambda v: v.net([P(-11, 3.5), P(-20, 4.0)], 3.0, 0.5), bb)
            tr.nhan(m, x0, y0, MUC, 1.0)
            _in_vien(tr, lambda v: v.poly(body), bb, NGHE, vien=7)
            m, x0, y0 = tr.mat_na(lambda v: v.net([P(10, 0), P(-6, 0)], 0, wfn=lambda t: 2.4 * math.sin(math.pi * t) ** 0.7), bb)
            tr.phu(m, x0, y0, TRANG, 1.0)
        a = KK.khung(S, S, f, seed=8)
        assert not KK.cham_mep(a), f"manh_dong {i} chạm mép"
        ks.append(a)
    to = KK.to(ks, 8)
    rel = "dan/manh_dong.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, khung=[S, S], khung_px=[S, S], ti_le=KK.TI_LE, cot=8, hang=2, tam=[S // 2, S // 2], tam_px=[S // 2, S // 2], so_huong=16,
                  dai_logic=6, rong_logic=3,
                  ghi_chu=("Mảnh đồng Giáp Đồng Đông Sơn (sk_tho_kim): 8 mảnh toả tròn khi trúng đòn / khiên chặn. Cùng hợp đồng dan/lao.png "
                           "(khung i = hướng i × 22,5°, ô (i % cot, i / cot)). Thoi nghệ sống trắng, vệt mực: đòn ta DÀI, không tròn."))
    return to


# ---------------------------------------------------------------- Ngư Tinh: hút, sóng quét, khe an toàn, chém

def sinh_hut():
    R = 46.0 * K
    S = int(2 * R + 32)
    c = S / 2
    fns = []
    for i in range(4):
        def f(tr, i=i):
            bb = (0, 0, S, S)

            def vet(v, w):
                for j in range(12):
                    a0 = j / 12 * math.tau + i * 0.13
                    u0 = ((i * 0.25 + j * 0.37) % 1.0)
                    r0 = R * (1.0 - 0.55 * u0)
                    pts = []
                    for k in range(9):
                        u = k / 8
                        r = r0 * (1 - 0.42 * u)
                        a = a0 + 0.55 * u
                        pts.append((c + math.cos(a) * r, c + math.sin(a) * r))
                    v.net(pts, 0, wfn=lambda t: w * math.sin(math.pi * t) ** 0.6 + 0.3)
            tr.muc(lambda v: vet(v, 11.0), bb, a=1.0, lo=0.25)
            m, x0, y0 = tr.mat_na(lambda v: vet(v, 4.5), bb)
            tr.phu(m, x0, y0, TRANG, 1.0)
            rnd = random.Random(20 + i)

            def bot(v):
                for _ in range(10):
                    a = rnd.uniform(0, math.tau)
                    d = R * rnd.uniform(0.25, 0.9)
                    v.tron(c + math.cos(a) * d, c + math.sin(a) * d, rnd.uniform(2.4, 4.4))
            _in_vien(tr, bot, bb, TRANG, vien=5)
        fns.append(f)
    return _to("fx/hut.png", S, S, fns, fps_goi_y=10, hoat_canh={"hut": [0, 1, 2, 3]}, ban_kinh=46,
               ghi_chu=("Ngư Tinh đòn C / C' (há miệng hút người chơi): tâm khung = điểm yếu miệng (trum/ngu_tinh.png › mieng_logic), lặp suốt 2,5–3 s "
                        "há, vẽ lớp DƯỚI nhân vật; vệt nước mực-điệp cong chụm vào tâm + bọt. Không son (báo trước của C là miệng đỏ rực + gầm)."))


def sinh_song_quet():
    """Dải lát ngang: chạm mép trái/phải là CỐ Ý (lát liền) — bỏ khỏi kiểm chạm mép."""
    W, Hh = 1024, 160
    fns = []
    for i in range(2):
        def f(tr, i=i):
            bb = (0, 0, W, Hh)
            day = Hh - 8
            dinh = 56
            # thân sóng = KHỐI MỰC (review chéo M2: bản chàm cũ trùng màu khe an toàn fx/gach_cham và chìm vào biển chàm — HUONG §4/§6:
            # chàm = phe ta / an toàn, son = nguy hiểm). Gạch giấy ố "\\" khắc trong khối cho chiều sâu (không phải gạch son báo trước).
            def than(v):
                pts = [(x, dinh + 10 * math.sin(x / 64 * math.pi + i * math.pi / 2)) for x in range(-8, W + 9, 8)]
                v.poly(pts + [(W + 8, day - 14), (-8, day - 14)])
            tr.mau(than, bb, MUC, a=0.96, lech=(0, 0), van=0.3)
            tr.gach(than, bb, goc=-0.785, khoang=16, day=2.2, mau=GIAY_TOI, a=0.35, seed=i)
            # mép quét RĂNG CƯA có vành son (đọc được trên nước chàm lẫn cát): dải son răng cưa viền mực, đáy răng = mep_quet_px
            def rang(v):
                pts = [(-8, day - 18)]
                for k in range(-1, W // 32 + 2):
                    x = k * 32 + (16 if i else 0)
                    pts += [(x, day - 18), (x + 10, day - 2), (x + 16, day - 12), (x + 24, day + 1), (x + 32, day - 18)]
                v.poly(pts + [(W + 8, day - 18), (W + 8, day - 24), (-8, day - 24)])
            _in_vien(tr, rang, bb, SON, vien=7)
            # đỉnh bọt cuộn xoắn Đông Sơn: cuộn giấy viền mực mỗi 64 px
            def cuon(v, w):
                for k in range(-1, W // 64 + 1):
                    x = k * 64 + 32 + (16 if i else 0)
                    y = dinh + 10 * math.sin(x / 64 * math.pi + i * math.pi / 2) - 2
                    v.net(xoan(x, y, 15, 1.4, 22, goc=2.2), w)
            tr.muc(lambda v: cuon(v, 9), bb, a=1.0, lo=0.2)
            m, x0, y0 = tr.mat_na(lambda v: cuon(v, 4.4), bb)
            tr.phu(m, x0, y0, TRANG, 1.0)
            rnd = random.Random(5 + i)

            def bot(v):
                for _ in range(40):
                    x = rnd.uniform(0, W)
                    y = rnd.uniform(16, dinh - 12)
                    v.tron(x, y, rnd.uniform(2.2, 4.4))
            _in_vien(tr, bot, bb, TRANG, vien=5)
        fns.append(f)
    n0 = len(CHAM_MEP)
    t = _to("fx/song_quet.png", W, Hh, fns, cot=1, fps_goi_y=6, hoat_canh={"quet": [0, 1]}, rong_logic=256, mep_quet_px=Hh - 8,
               ghi_chu=("Ngư Tinh đòn D (sóng quét 120 px/s từ trên xuống): dải ngang 256 logic (vừa bề rộng phòng; `texture_repeat` nếu rộng hơn), "
                        "thân khối mực + mép răng cưa vành son (không chàm: chàm = khe an toàn); mép quét (hitbox sóng) ở y = mep_quet_px của khung; khe an toàn = cắt dải đúng 32 logic (view vẽ hai đoạn). Báo trước 1,0 s: "
                        "sàn gạch son (fx/gach_son.png) + khe tô fx/gach_cham.png."))
    del CHAM_MEP[n0:]
    return t


def sinh_gach_cham():
    S = 128
    from kg_khac import Tranh
    tr = Tranh(S, S, ss=3, seed=3, giay=None, toi_mep=0.0)

    def g(v):
        for k in range(-2, 10):   # chu kỳ 16 px, chiều "\" (ngược gạch son "/") — lát kín
            o = k * 16
            v.poly([(o, 0), (o + 6, 0), (o + 6 + S, S), (o + S, S)])
            v.poly([(o - S, 0), (o - S + 6, 0), (o + 6, S), (o, S)])
    m, x0, y0 = tr.mat_na(g, (0, 0, S, S), ss=1)
    tr.phu(m, x0, y0, CHAM, 1.0)
    a = tr.rgba()
    chung.luu(a, "fx/gach_cham.png")
    chung.dang_ky("fx/gach_cham.png", khung=[S, S], khung_px=[S, S], ti_le=KK.TI_LE, cot=1, hang=1, lat_lap=True, chu_ky_px=16,
                  ghi_chu=("Gạch chàm 45° ngược chiều gach_son (lát lặp, texture_repeat, alpha 0,35 → 0,6): tô KHE AN TOÀN 32 logic của sóng quét "
                           "Ngư Tinh (03 §3.3 D). Chàm = phe ta / an toàn; son = nguy hiểm — hai gạch không lẫn hướng, không lẫn màu."))
    return a


def sinh_chem():
    W, Hh = 640, 160
    fns = []
    for i in range(4):
        def f(tr, i=i):
            t = [0.35, 1.0, 1.0, 0.8][i]
            mo = [1.0, 1.0, 0.75, 0.4][i]
            cy = Hh / 2
            x0_, x1_ = 40, 40 + (W - 80) * t
            bb = (0, 0, W, Hh)
            if i == 3:
                x0_ = 40 + (W - 80) * 0.45

            def vet(v, w, rc=False):
                pts = [(x0_ + (x1_ - x0_) * u, cy + 6 * math.sin(u * 3.0)) for u in [k / 20 for k in range(21)]]
                v.net(pts, 0, wfn=lambda u: w * math.sin(math.pi * u) ** 0.5 + 0.5)
                if rc:   # răng cưa vành mực
                    for k in range(1, 20, 2):
                        x, y = pts[k]
                        ww = w * math.sin(math.pi * k / 20) ** 0.5
                        v.poly([(x - 6, y - ww * 0.5), (x, y - ww * 0.5 - 9), (x + 6, y - ww * 0.5)])
                        v.poly([(x - 6, y + ww * 0.5), (x, y + ww * 0.5 + 9), (x + 6, y + ww * 0.5)])
            tr.muc(lambda v: vet(v, 44 * mo, True), bb, a=1.0, lo=0.2)
            m, x0, y0 = tr.mat_na(lambda v: vet(v, 30 * mo), bb)
            tr.phu(m, x0, y0, NGHE, 1.0)
            m, x0, y0 = tr.mat_na(lambda v: vet(v, 11 * mo), bb)
            tr.phu(m, x0, y0, TRANG, 1.0)
            if i >= 1:   # nhũ dọc lõi (đòn kết Hóa Rồng)
                m, x0, y0 = tr.mat_na(lambda v: vet(v, 5 * mo), bb)
                tr.phu(m, x0, y0, NHU_SANG, 0.9)
        fns.append(f)
    return _to("fx/chem.png", W, Hh, fns, cot=2, fps_goi_y=14, hoat_canh={"chem": [0, 1, 2, 3]}, dai_logic=140,
               ghi_chu=("Chém ba khúc (Ngư Tinh chết, 03 §3.3 + mockup_trum): hai vệt chém nối đuôi qua thân (giữa đầu–thân và thân–đuôi), "
                        "tâm khung = giữa vết, vẽ NGANG (+x) → view xoay theo đường cắt, phóng theo dài vết / dai_logic. Nghệ lõi trắng + dải nhũ, "
                        "vành mực răng cưa (sao gãy khúc kéo dài — đòn ta). Một lần 14 fps, lúc chậm thời gian 1,2 s."))


def sinh() -> list:
    muc = [("ho_ve/rua_vang.png", sinh_rua_vang()), ("fx/khien_dat.png", sinh_khien_dat()), ("fx/rung_dat.png", sinh_rung_dat()),
           ("fx/hoi_mau.png", sinh_hoi_mau()), ("fx/re_troi.png", sinh_re_troi()), ("fx/mua_bac.png", sinh_mua_bac()),
           ("fx/dung_nham.png", sinh_dung_nham()), ("dan/manh_dong.png", sinh_manh_dong()), ("fx/hut.png", sinh_hut()),
           ("fx/song_quet.png", sinh_song_quet()), ("fx/gach_cham.png", sinh_gach_cham()), ("fx/chem.png", sinh_chem())]
    if CHAM_MEP:
        raise SystemExit("kg_fx_m2: khung chạm mép:\n  " + "\n  ".join(CHAM_MEP))
    return [(t, a, 1) for t, a in muc]


if __name__ == "__main__":
    import time
    t0 = time.time()
    sinh()
    chung.ghi_khung_json()
    print(f"kg_fx_m2 xong {time.time() - t0:.1f} s")
