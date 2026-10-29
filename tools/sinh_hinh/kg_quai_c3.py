#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Quái chương 3 — Rừng Thiêng HD kiểu khắc gỗ (luồng D, M4, story 006) → assets/quai/c3_*.png (docs/03 §2.3, 06 §3.3).

Cùng luật và cùng hợp đồng tờ với chương 1–2 (`kg_quai._sinh_mot`): vẽ NHÌN PHẢI, hình to Q_TI (1,6) × PHONG_THEM lần khung logic, tâm
khung giữa theo chiều ngang, `khung`/`tam`/`neo_ban` là toạ độ LOGIC cho lõi (assets/data/quai.json chép), `*_px` là px texture.
View (`WorldView._info_for`) tự tìm `quai/c3_<id>.png` — không cần ánh xạ.

Luật hình chương 3 (06 §0.2 "chương 3 giấy lục, rừng thiêng"; §4.2 "rừng xanh rêu, nấm vàng, đom đóm"): sàn sẽ là giấy lục sáng + mảng rêu
tối, nên mỗi loài là KHỐI MỰC / GỖ / SON lớn có vành giấy (in_len nen_giay) — tô đen vẫn nhận ra (06 §0.1), không loài nào chủ đạo xanh
(xanh là màu sàn, và lõi đạn lá / bào tử là chanh #B8FF2E). Rêu REU chỉ là điểm nhấn nhỏ. Mỗi loài một chữ ký hình bóng:
  nam_doc    nấm độc mũ son chấm giấy rộng vành, cuống giấy có MẶT cau có, hai nấm con dưới chân; ra đòn = mũ phồng, lỗ mũ phun khói bào tử
  re_quy     gốc rễ quỷ vặn xoắn trồi khỏi ụ đất nứt, MỘT mắt son trong mắt gỗ, miệng nứt răng giấy, hai roi rễ móng mực; ra đòn = trồi
             vọt (rễ xoè cao, miệng há, đất văng); khung 3 = CHUI (chỉ ụ đất nứt + 3 chóp rễ + mắt son le lói trong khe)
  ong_vo_ve  ong vò vẽ: bụng khoang son–mực ngòi giấy, cánh giấy gân mực; khung 0/1 vỗ cánh; ra đòn = chúc ngòi lao tới, cánh xếp sau
  khi_nem    khỉ lông mực xù, mặt giấy, đuôi dài cuộn xoắn (chữ ký), ôm quả mít gai; ra đòn = vươn tay quá đầu ném quả
  moc_nhan   người gỗ: thân khúc gỗ khắc thớ, mặt khắc (mắt son trong khe), mũ rêu, tay cành rễ thõng tới gối, vòng tiếp tuyến khắc ngực;
             ra đòn = dậm: co gối cao, hai nắm gỗ giơ đầu
  mam_go     mầm gỗ (quái phụ Mộc Tinh): củ gỗ có mặt son, hai lá rêu gân giấy trên đầu, chân rễ lon ton
"""
from __future__ import annotations

import math

import chung
import kg_quai as KQU
from kg_hinh import Hinh, mat_son
from kg_khac import Bien, K, cung, muot, net_poly, tron, xoan
from kg_mau import GIAY_TOI, GO, GO_SANG, MUC, REU, SON, TRANG

VIEN = 0.85
KQU.MAU_HEX.update({"go": GO, "go_sang": GO_SANG, "reu": REU})


# ---------------------------------------------------------------- Nấm Độc (đứng yên, phun bào tử tỏa)

def nam_doc(tr, cx, cy, k=K, khung=0, seed=0):
    """0/1 = thở (mũ nhún nhẹ); 2 = phồng: mũ to + nhô, vành lật, lỗ mũ phả 4 cụm khói bào tử (giấy viền mực — KHÔNG màu chanh của đạn),
    mắt nheo giận. Báo trước 0,5 s của lõi dùng khung 2."""
    T = Bien(cx, cy, k)
    H = Hinh(T, VIEN, seed=seed)
    ph = khung == 2
    b = (0.0, 0.5, 0.0)[khung]
    s = 1.16 if ph else 1.0
    # nấm con dưới chân (hai bên) — chân rộng đọc ra "bãi nấm"
    for x0, r, h in ((-7.2, 2.0, 3.4), (7.0, 1.6, 2.8)):
        H.phan(muot([(x0 - 0.6, 0.0), (x0 - 0.5, -h), (x0 + 0.5, -h), (x0 + 0.6, 0.0)], 2, kin=True), GIAY_TOI, vien=0.6)
        mu = muot([(x0 - r, -h + 0.2), (x0 - r * 0.6, -h - r * 0.8), (x0 + r * 0.6, -h - r * 0.8), (x0 + r, -h + 0.2)], 3, kin=True)
        H.phan(mu, SON, vien=0.6)
        H.phan(tron(x0 - r * 0.25, -h - r * 0.45, 0.42, 0.35, n=8), TRANG, vien=0.0)
    # cuống: giấy ố, phình gốc, thớ khắc dọc
    cuong = muot([(-3.6, 0.0), (-4.2, -1.6), (-3.0, -4.4), (-2.6, -7.4 - b * 0.3), (2.6, -7.4 - b * 0.3), (3.0, -4.4), (4.4, -1.4),
                  (3.8, 0.0)], 3, kin=True)
    H.phan(cuong, GIAY_TOI)
    for x in (-1.8, 1.9):
        H.net([(x, -1.0), (x * 0.9, -2.2)], 0.25)
    H.gach(cuong, khoang=1.0, day=0.36, tu=0.62)
    # mặt trên cuống: mày xếch mực, mắt son, miệng méo
    ey = -4.6 - b * 0.15
    nh = 0.75 if ph else 1.0
    mat_son(H, -1.25, ey, 0.95 * nh)
    mat_son(H, 1.35, ey - 0.1, 0.95 * nh)
    H.net([(-2.5, ey - 1.6), (-0.4, ey - 0.9)], 0.5, 0.22)
    H.net([(2.6, ey - 1.7), (0.5, ey - 1.0)], 0.5, 0.22)
    if ph:
        H.khoi(tron(0.1, ey + 2.1, 1.2, 0.8, n=10))
    else:
        H.net([(-1.2, ey + 2.2), (-0.2, ey + 1.7), (1.3, ey + 2.3)], 0.45, 0.3)
    # vành váy giấy dưới mũ
    H.phan(muot([(-3.4, -7.0), (-2.2, -8.2), (2.2, -8.2), (3.4, -7.0), (2.0, -6.4), (0.0, -6.9), (-2.0, -6.4)], 2, kin=True), TRANG, vien=0.55)
    # mũ: vòm son rộng vành (chữ ký), mặt dưới mũ mực có phiến giấy
    y0 = -8.0 - b * 0.4
    R = 8.6 * s
    Hm = 7.2 * s + (0.8 if ph else 0.0)
    duoi = [(-R, y0 + 0.6), (-R * 0.5, y0 - 0.2), (R * 0.5, y0 - 0.2), (R, y0 + 0.6)]
    mu = muot([(-R, y0 + 0.6), (-R * 1.02, y0 - Hm * 0.35), (-R * 0.7, y0 - Hm * 0.82), (0.0, y0 - Hm), (R * 0.7, y0 - Hm * 0.82),
               (R * 1.02, y0 - Hm * 0.35), (R, y0 + 0.6), (R * 0.4, y0 + 0.1), (-R * 0.4, y0 + 0.1)], 3, kin=True)
    H.khoi(muot([(-R * 0.94, y0 + 0.4), (R * 0.94, y0 + 0.4), (R * 0.6, y0 + 1.6), (-R * 0.6, y0 + 1.6)], 2, kin=True))
    for i in range(7):
        x = -R * 0.75 + i * R * 0.25
        H.khac([(x, y0 + 0.5), (x * 0.86, y0 + 1.4)], 0.3, 0.15, het=True)
    H.phan(mu, SON)
    # chấm giấy (mụn mũ) — khi phồng là lỗ mũ mực hé
    cham = [(-4.8, -2.4, 1.3), (-1.2, -4.6, 1.1), (2.8, -3.4, 1.4), (5.6, -1.6, 0.9), (0.4, -1.4, 0.8), (-6.2, -0.4, 0.7), (4.2, -5.4, 0.75)]
    for x, y, r in cham:
        px, py = x * s, y0 + y * s * (Hm / (7.2 * s))
        H.phan(tron(px, py, r * s, r * 0.8 * s, n=10), TRANG, vien=0.45)
        if ph and r > 1.0:
            H.khoi(tron(px + 0.1, py + 0.1, r * 0.45 * s, r * 0.35 * s, n=8))
    H.gach(mu, khoang=1.0, day=0.38, tu=0.58)
    H.khac(cung(-R * 0.15, y0 - Hm * 0.25, R * 0.62, math.radians(200), math.radians(258), 8), 0.42, 0.2, het=True)
    if ph:   # khói bào tử: cụm mây giấy cuộn (xoắn mực) phả từ lỗ mũ — báo trước, không phải đạn
        for j, (x, y, r) in enumerate(((-6.0, -6.2, 1.9), (-1.0, -9.6, 2.2), (4.4, -8.2, 2.0), (8.8, -4.4, 1.6))):
            px, py = x * s, y0 + y
            may = muot([(px - r, py + 0.4), (px - r * 0.8, py - r * 0.7), (px, py - r), (px + r * 0.9, py - r * 0.6), (px + r, py + 0.3),
                        (px, py + r * 0.6)], 3, kin=True)
            H.phan(may, TRANG, vien=0.5)
            H.net(xoan(px + 0.1, py - 0.2, r * 0.6, 1.3, 18, goc=j * 1.3), 0.32)
    H.in_len(tr)


# ---------------------------------------------------------------- Rễ Quỷ (chui đất, trồi lên, bắn 1 viên)

def _u_dat(H, rong=7.6, cao=2.6, nut=True):
    """Ụ đất nứt dưới gốc: khối mực, vân nứt giấy khắc, vài hòn đất."""
    u = muot([(-rong, 0.4), (-rong * 0.7, -cao * 0.7), (-rong * 0.2, -cao), (rong * 0.35, -cao * 0.9), (rong * 0.8, -cao * 0.5), (rong, 0.4)],
             3, kin=True)
    H.phan(u, GO)
    H.gach(u, khoang=0.9, day=0.42, tu=0.3)
    if nut:
        for a, b, c in (((-5.0, -1.2), (-3.0, -0.4), (-1.6, -1.8)), ((1.6, -2.0), (3.4, -0.8), (5.6, -1.0)), ((-0.6, -0.2), (0.4, -1.2), (0.0, -2.2))):
            H.khac([a, b, c], 0.4, 0.15, het=True)
    for x, y, r in ((-8.6, 0.0, 0.7), (8.4, -0.2, 0.6), (9.6, 0.1, 0.4)):
        H.khoi(tron(x, y, r, r * 0.8, n=8))


def re_quy(tr, cx, cy, k=K, khung=0, seed=0):
    """0/1 = đứng trên mặt (thân rễ đung đưa); 2 = trồi / bắn (rễ xoè cao, miệng há, đất văng); 3 = chui (chỉ ụ đất + chóp rễ + mắt le lói)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed=seed)
    if khung == 3:
        _u_dat(H, 7.8, 3.4)
        for x, h, g in ((-3.6, 3.6, -0.5), (0.8, 4.8, 0.15), (4.4, 3.2, 0.6)):
            goc = [(x - 0.9, -2.2), (x + math.sin(g) * h * 0.5, -2.2 - h * 0.6), (x + math.sin(g) * h, -2.2 - h)]
            H.phan(net_poly(muot(goc, 3), 1.8, 0.2), GO_SANG, vien=0.6)
            H.khac(muot(goc, 3)[1:-2], 0.25, 0.1)
        # khe nứt có mắt son le lói
        H.khoi(muot([(-2.6, -1.8), (-0.4, -2.6), (2.0, -2.2), (0.2, -1.4)], 2, kin=True))
        H.phan(tron(-0.2, -2.0, 0.9, 0.5, n=10), SON, vien=0.0)
        H.in_len(tr)
        return
    troi = khung == 2
    b = (0.0, 1.0, 0.0)[khung]
    lift = 2.2 if troi else 0.0
    _u_dat(H, 7.6 + (1.2 if troi else 0.0), 2.6)
    if troi:   # đất văng
        for x, y, r in ((-9.0, -6.0, 0.8), (-7.0, -9.4, 0.6), (8.6, -7.6, 0.75), (10.4, -4.0, 0.55), (6.6, -11.0, 0.5)):
            H.khoi(tron(x, y, r, r * 0.8, n=8, goc=x))
    # rễ phụ bò dưới chân
    for pts in ([(-1.6, -1.2), (-4.4, -0.6), (-6.4, 0.2)], [(1.4, -1.0), (4.0, -0.4), (6.8, 0.3)]):
        H.phan(net_poly(muot(pts, 3), 1.4, 0.3), GO, vien=0.55)
    # hai roi rễ tay (móng mực ở chóp)
    if troi:
        tay = [[(-2.2, -9.0), (-6.4, -12.4), (-8.4, -17.0), (-7.0, -20.4)], [(2.6, -9.4), (6.4, -13.6), (7.6, -18.6), (5.8, -21.6)]]
    else:
        tay = [[(-2.2, -7.4), (-5.6, -8.4 - b * 0.4), (-7.6, -6.0 - b * 0.6), (-8.8, -3.2)],
               [(2.6, -8.2), (6.0, -10.6 + b * 0.4), (8.4, -9.6), (9.4, -6.6 + b * 0.4)]]
    for t in tay:
        S = muot(t, 4)
        H.phan(net_poly(S, 2.6, 0.6), GO, vien=0.75)
        H.khac(S[2:-3], 0.28, 0.12)
        e, f = S[-1], S[-3]
        dx, dy = e[0] - f[0], e[1] - f[1]
        L = math.hypot(dx, dy) or 1
        ux, uy = dx / L, dy / L
        for a in (-0.7, 0.0, 0.7):
            ca, sa = math.cos(a), math.sin(a)
            vx, vy = ux * ca - uy * sa, ux * sa + uy * ca
            H.net([e, (e[0] + vx * 2.0, e[1] + vy * 2.0)], 0.5, 0.1)
    # thân: rễ vặn xoắn (hai sợi bện) từ ụ lên cục u đầu
    sw = 0.6 * b - 0.3
    S1 = muot([(-2.6, -1.0), (-1.2, -4.6), (-2.6 + sw, -8.4 - lift), (-0.6 + sw, -12.0 - lift)], 4)
    S2 = muot([(2.4, -1.0), (1.6, -5.0), (2.4 + sw, -8.8 - lift), (0.8 + sw, -12.4 - lift)], 4)
    for S in (S1, S2):
        H.phan(net_poly(S, 3.6, 2.6), GO)
    for S in (S1, S2):
        for j in range(2, len(S) - 2, 3):
            p = S[j]
            H.khac([(p[0] - 1.0, p[1] + 0.3), (p[0] + 0.8, p[1] - 0.5)], 0.3, 0.12, het=True)
    H.gach(net_poly(S2, 3.6, 2.6), khoang=1.0, day=0.4, tu=0.45)
    # đầu: cục u gỗ có mắt gỗ to (một mắt son) + miệng nứt răng giấy
    hx, hy = 0.2 + sw, -15.0 - lift
    dau = muot([(hx - 4.6, hy + 2.4), (hx - 5.0, hy - 1.0), (hx - 3.0, hy - 4.0), (hx - 0.4, hy - 4.8), (hx + 2.8, hy - 4.0),
                (hx + 4.8, hy - 1.4), (hx + 4.4, hy + 2.2), (hx + 0.0, hy + 3.4)], 3, kin=True)
    H.phan(dau, GO)
    # sừng rễ cụt trên đầu
    for x, d in ((-3.0, -1.0), (2.2, 0.8)):
        H.phan(net_poly(muot([(hx + x, hy - 3.6), (hx + x + d, hy - 5.8), (hx + x + d * 2.2, hy - 6.6)], 3), 1.6, 0.25), GO, vien=0.6)
    # vân mắt gỗ (vòng khắc) quanh mắt
    for r in (2.4, 1.7):
        H.khac(tron(hx + 0.8, hy - 1.2, r, r * 0.85, n=16) + [tron(hx + 0.8, hy - 1.2, r, r * 0.85, n=16)[0]], 0.28, het=True)
    mat_son(H, hx + 0.8, hy - 1.2, 1.25 if not troi else 1.45)
    H.net([(hx - 1.6, hy - 3.0), (hx + 2.8, hy - 2.4)], 0.6, 0.25)
    m0, m1 = (hx - 2.6, hy + 1.2), (hx + 3.6, hy + 0.6)
    mo = 1.6 if troi else 0.8
    H.khoi(muot([m0, (hx + 0.6, hy + 0.6), m1, (hx + 3.0, hy + 1.0 + mo), (hx + 0.4, hy + 1.6 + mo), (hx - 2.2, hy + 1.6)], 2, kin=True))
    for i in range(4):
        x = hx - 1.8 + i * 1.4
        H.sang_poly([(x, hy + 0.9), (x + 0.8, hy + 0.85), (x + 0.4, hy + 1.8 + (0.4 if troi else 0.0))])
    H.gach(dau, khoang=1.0, day=0.38, tu=0.6)
    H.in_len(tr)


# ---------------------------------------------------------------- Ong Vò Vẽ (bầy 5, bay vòng rồi lao)

def ong_vo_ve(tr, cx, cy, k=K, khung=0, seed=0):
    """Ong vò vẽ nhìn nghiêng phải (đầu +x): bụng khoang son–mực, ngòi giấy; cánh giấy gân mực. 0 = cánh giơ, 1 = cánh hạ;
    2 = lao: thân chúc xuống trước, bụng cong ngòi chĩa tới, cánh xếp ra sau (dùng suốt nháy 0,45 s + lao)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.8, seed=seed)
    lao = khung == 2
    by = -5.0
    goc = 0.35 if lao else 0.0
    ca, sa = math.cos(goc), math.sin(goc)

    def R(x, y):
        return (x * ca - y * sa, by + x * sa + y * ca)

    def RS(pts):
        return [R(x, y) for x, y in pts]
    # cánh sau (vẽ trước)
    if lao:
        canh = [[(0.4, -1.2), (-3.6, -3.4), (-7.2, -3.0), (-4.6, -1.4)], [(0.8, -1.0), (-2.6, -2.2), (-6.0, -1.0), (-3.0, -0.4)]]
    elif khung == 0:
        canh = [[(0.4, -1.4), (-1.6, -6.0), (-4.2, -7.4), (-3.4, -3.6)], [(0.9, -1.3), (1.4, -5.6), (-0.4, -7.0), (-1.4, -3.4)]]
    else:   # cánh hạ: xoè ngang ra sau, nằm TRÊN lưng (còn thấy được — chỉ đổi dáng, không biến mất)
        canh = [[(0.4, -1.4), (-3.4, -4.0), (-7.4, -4.2), (-4.4, -2.0)], [(0.9, -1.3), (-1.6, -3.4), (-5.2, -3.0), (-2.4, -1.4)]]
    for c in canh:
        poly = muot(RS(c), 3, kin=True)
        H.phan(poly, TRANG, vien=0.5)
        H.net(muot(RS([c[0], ((c[1][0] + c[2][0]) / 2, (c[1][1] + c[2][1]) / 2)]), 2), 0.25)
    # chân thõng
    for x in (-0.4, 0.6, 1.6):
        H.net(RS([(x, 1.0), (x - 0.6, 2.6), (x - 0.2, 3.4)]), 0.32, 0.2)
    # bụng: khoang son–mực, ngòi giấy
    if lao:
        bung = [(-0.6, 0.0), (-3.0, 0.6), (-4.8, 2.4), (-5.2, 4.4)]
    else:
        bung = [(-0.6, 0.0), (-3.0, -0.2), (-5.4, 0.6), (-7.0, 1.6)]
    S = muot(bung, 5)
    vo = net_poly(S, 3.6, 1.2, wfn=lambda t: 1.4 + 2.5 * math.sin(math.pi * min(1.0, t * 1.1 + 0.15)) ** 0.7)
    H.phan(RS(vo), SON)
    for j in (len(S) // 3, len(S) * 3 // 5, len(S) * 4 // 5):
        p, q = S[j], S[min(len(S) - 1, j + 1)]
        dx, dy = q[0] - p[0], q[1] - p[1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        w = 1.9 if j < len(S) * 3 // 4 else 1.4
        H.khoi(RS(net_poly([(p[0] + nx * w, p[1] + ny * w), (p[0] - nx * w, p[1] - ny * w)], 0.85)))
    H.gach(RS(vo), khoang=0.9, day=0.3, tu=0.6)
    e, f = S[-1], S[-3]
    dx, dy = e[0] - f[0], e[1] - f[1]
    L = math.hypot(dx, dy) or 1
    tip = (e[0] + dx / L * 2.4, e[1] + dy / L * 2.4)
    H.phan(RS([(e[0] - dy / L * 0.6, e[1] + dx / L * 0.6), tip, (e[0] + dy / L * 0.6, e[1] - dx / L * 0.6)]), TRANG, vien=0.4)
    # ngực + đầu mực, mắt son to, hàm giấy
    H.khoi(RS(tron(0.6, -0.2, 1.7, 1.5, n=12)))
    H.khoi(RS(tron(2.9, -0.2, 1.5, 1.4, n=12)))
    mat_son(_HR(H, R), 3.3, -0.6, 0.75)
    H.sang_poly(RS([(4.1, 0.6), (4.8, 0.9), (4.0, 1.2)]))
    H.net(RS([(3.4, -1.4), (4.4, -3.0), (5.6, -3.4)]), 0.3, 0.12)
    H.in_len(tr)


class _HR:
    """Bọc Hinh để mat_son vẽ trong hệ đã xoay (R)."""

    def __init__(self, H, R):
        self.H, self.R = H, R

    def phan(self, pts, mau=None, vien=None, muot_n=0):
        self.H.phan([self.R(x, y) for x, y in pts], mau, vien, muot_n)

    def khoi(self, pts, muot_n=0):
        self.H.khoi([self.R(x, y) for x, y in pts], muot_n)

    def sang_poly(self, pts, mau=TRANG):
        self.H.sang_poly([self.R(x, y) for x, y in pts], mau)


# ---------------------------------------------------------------- Khỉ Ném Quả (nhảy điểm cao, ném quả)

def _qua_mit(H, x, y, r=2.2):
    q = tron(x, y, r, r * 1.1, n=14)
    H.phan(q, GO_SANG, vien=0.6)
    for i in range(6):
        a = i / 6 * math.tau + 0.4
        H.khoi(tron(x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.6, 0.32, 0.32, n=6))
    H.gach(q, khoang=0.8, day=0.3, tu=0.55)
    H.phan([(x - 0.3, y - r * 1.05), (x + 1.6, y - r * 1.7), (x + 0.8, y - r * 1.0)], REU, vien=0.4)


def khi_nem(tr, cx, cy, k=K, khung=0, seed=0):
    """0 = ngồi chồm ôm quả; 1 = nhún (thân thấp, đuôi lắc); 2 = ném: vươn tay quá đầu cầm quả, thân ngả sau, miệng há."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.9, seed=seed)
    nem = khung == 2
    b = (0.0, 1.0, 0.0)[khung]
    nh = 0.8 * b
    # đuôi dài cuộn xoắn (chữ ký) — vẽ trước
    goc_duoi = (-4.6, -4.0 + nh)
    duoi = [goc_duoi, (-8.0, -4.8 + nh), (-10.2, -8.6 - b * 0.6), (-9.6, -13.0 - b * 0.4), (-7.2, -14.4)]
    S = muot(duoi, 4)
    H.khoi(net_poly(S, 1.7, 1.2))
    H.net(xoan(-7.0, -12.4 - b * 0.4, 2.2, 1.6, 26, goc=2.2 + b * 0.4, chieu=-1), 1.1, 0.5)
    # chân sau co
    for x, s in ((-2.6, 1), (1.8, -1)):
        H.khoi(muot([(x - 2.0, -0.2), (x - 2.4, -3.0 + nh), (x + 0.2, -5.6 + nh), (x + 1.8, -3.4 + nh), (x + 1.2, -0.2)], 2, kin=True))
        H.khoi([(x - 2.2, 0.3), (x - 2.0, -0.8), (x + 1.4, -0.8), (x + 2.0, 0.3)])
    # thân lông xù (mép răng cưa) mực, ngả sau khi ném
    ng = -1.0 if nem else 0.0
    than = []
    for i in range(18):
        a = i / 18 * math.tau
        rr = 1.0 + (0.12 if i % 2 else 0.0)
        than.append((ng * 0.6 + math.cos(a) * 4.4 * rr, -7.4 + nh + math.sin(a) * 4.6 * rr))
    H.khoi(than)
    for i in range(4):
        H.khac([(-2.4 + i * 1.4 + ng * 0.5, -9.6 + nh), (-1.8 + i * 1.4 + ng * 0.5, -8.2 + nh)], 0.36, 0.14, het=True)
    # ngực giấy
    H.phan(tron(1.8 + ng * 0.5, -6.6 + nh, 1.8, 2.4, n=12), GIAY_TOI, vien=0.0)
    if nem:   # tay ném vươn quá đầu từ vai SAU (vẽ trước đầu — không che mặt)
        H.khoi(net_poly([(-2.0, -10.4), (-4.2, -14.6), (-4.6, -19.0)], 1.6, 1.2))
        _qua_mit(H, -4.8, -21.0, 2.3)
        H.khoi(tron(-4.5, -19.2, 0.9, n=8))
    # đầu
    hx, hy = (2.4 + ng * 1.6, -13.4 + nh) if not nem else (1.6, -13.8)
    dau = []
    for i in range(16):
        a = i / 16 * math.tau
        rr = 1.0 + (0.1 if i % 2 else 0.0)
        dau.append((hx + math.cos(a) * 3.6 * rr, hy + math.sin(a) * 3.4 * rr))
    H.khoi(dau)
    for ex in (-3.6, 3.4):
        H.phan(tron(hx + ex * 0.9, hy - 0.4, 1.2, 1.4, n=10), GIAY_TOI, vien=0.6)
    # mặt giấy (vùng da mặt khỉ — hình trái tim lộn, không phải mặt nạ: liền mõm, có lông viền)
    mat = muot([(hx - 1.8, hy - 2.0), (hx + 0.2, hy - 1.2), (hx + 2.4, hy - 2.0), (hx + 3.0, hy + 0.4), (hx + 1.6, hy + 2.6),
                (hx - 0.6, hy + 2.8), (hx - 2.4, hy + 0.6)], 3, kin=True)
    H.phan(mat, GIAY_TOI, vien=0.0)
    mat_son(H, hx - 0.4, hy - 0.5, 0.85)
    mat_son(H, hx + 1.7, hy - 0.6, 0.85)
    H.net([(hx - 1.6, hy - 1.9), (hx + 0.4, hy - 1.4)], 0.45, 0.2)
    H.net([(hx + 2.8, hy - 1.9), (hx + 1.0, hy - 1.4)], 0.45, 0.2)
    if nem:
        H.khoi(tron(hx + 0.8, hy + 1.6, 1.1, 0.8, n=10))
        H.sang_poly([(hx + 0.2, hy + 1.0), (hx + 0.7, hy + 1.0), (hx + 0.45, hy + 1.6)])
    else:
        H.net([(hx - 0.6, hy + 1.4), (hx + 0.8, hy + 1.9), (hx + 2.0, hy + 1.3)], 0.4, 0.3)
    # tay + quả
    if nem:
        H.khoi(net_poly([(3.4, -8.0), (6.0, -9.0), (7.4, -10.8)], 1.4, 1.0))
    else:
        _qua_mit(H, 5.6, -6.0 + nh, 2.2)
        H.khoi(net_poly([(2.6, -9.0 + nh), (5.0, -8.4 + nh), (6.4, -6.6 + nh)], 1.4, 1.0))
        H.khoi(net_poly([(3.0, -5.6 + nh), (4.6, -4.4 + nh)], 1.4, 1.0))
    H.in_len(tr)


# ---------------------------------------------------------------- Mộc Nhân (đi chậm, dậm đất)

def moc_nhan(tr, cx, cy, k=K, khung=0, seed=0):
    """Người gỗ khúc cây: 0/1 = bước nặng; 2 = dậm: co gối phải cao, hai nắm gỗ giơ quá đầu (báo trước 0,7 s → giậm)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.95, seed=seed)
    dam = khung == 2
    b = (0.0, 1.0, 0.0)[khung]
    # chân gốc cây
    if dam:
        chan = [((-4.0, -8.0), (-4.6, -3.6), (-4.4, 0.0)), ((3.6, -8.2), (6.2, -11.0), (6.4, -7.0))]
    else:
        chan = [((-4.0, -8.0), (-4.4 - b * 0.8, -3.8), (-4.6 - b * 1.2, 0.0)), ((3.6, -8.0), (4.2 + b * 0.6, -4.0), (4.8 + b * 1.0, 0.0))]
    for c in chan:
        H.phan(net_poly(list(c), 4.6, 5.0), GO)
        H.khac([(c[0][0] - 0.8, c[0][1] + 1.4), (c[1][0] - 0.6, c[1][1])], 0.3, 0.12, het=True)
        e = c[2]
        H.khoi(muot([(e[0] - 3.2, e[1] + 0.4), (e[0] - 2.4, e[1] - 1.2), (e[0] + 2.4, e[1] - 1.2), (e[0] + 3.4, e[1] + 0.4)], 2, kin=True))
        for dx in (-2.6, 0.0, 2.6):
            H.net([(e[0] + dx * 0.6, e[1]), (e[0] + dx * 1.2, e[1] + 0.6)], 0.5, 0.2)
    # thân khúc gỗ
    rise = 1.2 if dam else 0.0
    than = muot([(-6.6, -7.0), (-7.4, -14.0 - rise), (-6.6, -22.0 - rise), (-3.0, -24.6 - rise), (3.4, -24.4 - rise), (7.2, -21.6 - rise),
                 (7.6, -13.6 - rise), (6.6, -6.8), (0.0, -6.0)], 3, kin=True)
    H.phan(than, GO)
    # thớ gỗ khắc dọc + mắt gỗ
    for x0 in (-4.6, -1.6, 4.6):
        H.khac(muot([(x0, -8.0), (x0 + 0.6, -12.0 - rise), (x0 - 0.4, -15.4 - rise)], 3), 0.3, 0.12, het=True)
    H.khac(tron(-3.6, -11.6 - rise * 0.5, 1.1, 1.6, n=12) + [tron(-3.6, -11.6 - rise * 0.5, 1.1, 1.6, n=12)[0]], 0.3, het=True)
    # bùa ngực: mặt sao Đông Sơn khắc chìm (vòng + 8 tia) — một dấu, không đọc thành chữ
    sx, sy = 2.4, -12.4 - rise * 0.6
    c = tron(sx, sy, 2.4, n=18)
    H.khac(c + [c[0]], 0.34, het=True)
    for i in range(8):
        a = i / 8 * math.tau
        H.khac([(sx + math.cos(a) * 0.5, sy + math.sin(a) * 0.5), (sx + math.cos(a) * 1.9, sy + math.sin(a) * 1.9)], 0.42, 0.12, het=True)
    H.gach(than, khoang=1.0, day=0.42, tu=0.55)
    # đai mây buộc eo (son)
    H.phan(muot([(-7.2, -9.0), (7.4, -9.2), (7.2, -7.6), (-7.0, -7.4)], 2, kin=True), SON, vien=0.6)
    # mặt khắc: khe mắt son, mày gồ, miệng khe
    fy = -19.0 - rise
    H.net([(-5.4, fy - 2.6), (-1.2, fy - 1.6)], 1.0, 0.6)
    H.net([(5.8, fy - 2.8), (1.6, fy - 1.8)], 1.0, 0.6)
    for x in (-3.0, 3.4):
        H.khoi(tron(x, fy, 1.7, 1.0, n=10))
        H.phan(tron(x + 0.3, fy, 1.05, 0.62, n=10), SON, vien=0.0)
        H.sang_poly(tron(x - 0.3, fy - 0.25, 0.3, 0.22, n=6))
    H.khoi(muot([(-2.6, fy + 3.2), (0.4, fy + 2.6 + (0.0 if not dam else -0.4)), (3.2, fy + 3.0), (2.4, fy + 4.4 + (1.0 if dam else 0.0)),
                 (-1.8, fy + 4.4 + (1.0 if dam else 0.0))], 2, kin=True))
    # mũ rêu + nấm nhỏ
    reu = muot([(-6.4, -22.4 - rise), (-5.0, -25.6 - rise), (-1.6, -26.8 - rise), (2.4, -26.6 - rise), (5.8, -25.0 - rise),
                (7.0, -22.0 - rise), (4.0, -23.6 - rise), (0.4, -22.8 - rise), (-3.6, -23.6 - rise)], 3, kin=True)
    H.phan(reu, REU, vien=0.7)
    for x in (-4.4, -1.8, 1.0, 3.8):
        H.khac([(x, -23.4 - rise), (x + 0.4, -25.4 - rise)], 0.3, 0.12, het=True)
    H.phan(muot([(4.0, -26.0 - rise), (4.4, -28.2 - rise), (6.6, -28.6 - rise), (7.2, -27.4 - rise), (5.2, -26.8 - rise)], 2, kin=True),
           TRANG, vien=0.5)
    # tay cành rễ thõng (nắm gỗ)
    if dam:
        tay = [[(-6.4, -19.0 - rise), (-9.6, -24.4), (-8.0, -29.6)], [(6.8, -19.0 - rise), (10.4, -24.6), (8.8, -29.8)]]
    else:
        tay = [[(-6.6, -19.4), (-10.0, -15.0 + b * 0.6), (-10.6, -9.0 + b * 0.4)], [(7.0, -19.2), (10.4, -14.8 - b * 0.6), (11.2, -9.2 - b * 0.4)]]
    for t in tay:
        S = muot(t, 3)
        H.phan(net_poly(S, 3.4, 2.6), GO)
        H.khac(S[1:-2], 0.28, 0.12, het=True)
        e = S[-1]
        H.phan(tron(e[0], e[1], 2.2, 2.0, n=12), GO, vien=0.85)
        for a in (-0.5, 0.4, 1.3) if not dam else (-2.2, -1.6, -0.9):
            H.net([(e[0] + math.cos(a + math.pi / 2) * 1.6, e[1] + math.sin(a + math.pi / 2) * 1.6),
                   (e[0] + math.cos(a + math.pi / 2) * 3.4, e[1] + math.sin(a + math.pi / 2) * 3.4)], 0.6, 0.15)
        # chồi lá non trên cành
        q = S[len(S) // 3]
        H.phan([(q[0], q[1] - 0.6), (q[0] - 1.6, q[1] - 2.8), (q[0] + 0.6, q[1] - 1.8)], REU, vien=0.4)
    H.in_len(tr)


# ---------------------------------------------------------------- Mầm Gỗ (quái phụ của Mộc Tinh)

def mam_go(tr, cx, cy, k=K, khung=0, seed=0):
    """Củ gỗ non có mặt, hai lá rêu trên đầu, chân rễ lon ton. 0/1 = bước (lá vẫy)."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.85, seed=seed)
    b = (0.0, 1.0)[khung]
    for x, s in ((-2.0, 1), (2.0, -1)):
        d = b * s * 1.0
        H.net([(x, -2.4), (x + d * 0.6, -1.0), (x + d + s * 0.6, 0.0)], 1.1, 0.6)
        H.net([(x + d + s * 0.6 - 1.0, 0.1), (x + d + s * 0.6 + 1.0, 0.1)], 0.5)
    cu = muot([(-3.6, -2.4), (-4.2, -5.2), (-2.6, -8.0), (0.0, -8.8), (2.8, -8.0), (4.2, -5.2), (3.6, -2.4), (0.0, -1.6)], 3, kin=True)
    H.phan(cu, GO_SANG)
    H.gach(cu, khoang=0.9, day=0.36, tu=0.55)
    for x in (-2.4, 2.6):
        H.net([(x, -3.0), (x * 0.9, -4.2)], 0.28)
    mat_son(H, -1.0, -5.2, 0.8)
    mat_son(H, 1.4, -5.3, 0.8)
    H.net([(-0.8, -3.4), (0.4, -3.0), (1.4, -3.5)], 0.38, 0.3)
    # cuống + hai lá
    H.net([(0.2, -8.6), (0.0, -10.4)], 0.6)
    for s, a in ((-1, 0.9 + b * 0.18), (1, 0.7 - b * 0.18)):
        base = (0.0, -10.2)
        tip = (s * 5.6, -10.2 - 3.8 * a)
        la = muot([base, (s * 1.8, -12.6 - a * 1.2), tip, (s * 3.2, -9.6 - a * 0.6)], 3, kin=True)
        H.phan(la, REU, vien=0.6)
        H.khac([base, ((base[0] + tip[0]) / 2, (base[1] + tip[1]) / 2 - 0.4), tip], 0.28, 0.1, het=True)
    H.in_len(tr)


# ---------------------------------------------------------------- tờ

# (id, hàm, số khung, tâm cục bộ (logic, so với gốc chân), khoá logic cho lõi, màu hạt, ghi chú, hoat_canh, fps, thêm)
# `tam`/`khung`/`neo_ban` logic là số ĐỀ XUẤT cho lõi (quai.json `tham_so_ai` của luồng B chép đúng; test_hinh_c3 kiểm khớp nếu có).
QUAI_C3 = [
    ("nam_doc", nam_doc, 3, (0.0, -8.0), dict(tam=[8, 9], khung=[16, 16], neo_ban=[8, 2]), ("son", "trang"),
     "đứng yên (Tốc 0); khung 2 = phồng 0,5 s (mũ to, lỗ mũ phả khói bào tử giấy) rồi phun 6 bào tử tỏa từ neo_ban = đỉnh mũ. "
     "Chết để lại mây độc fx/may_doc.png (không thuộc tờ này)", None, None, None),
    ("re_quy", re_quy, 4, (0.0, -8.0), dict(tam=[8, 9], khung=[16, 16], neo_ban=[9, 2]), ("go", "son"),
     "don_tho: khung 0/1 = đứng trên mặt (2 s, bắn 1 viên từ neo_ban = miệng), khung 2 = trồi lên (sát thương bán kính 12) / bắn; "
     "khung 3 = CHUI (ụ đất nứt + chóp rễ): view vẽ khi kẻ địch ẩn (`anim` 'an' — như Ma Trơi nhưng KHÔNG giấu hình) và lúc chui xuống",
     {"di": [0, 1], "ra_don": [2], "chui": [3]}, None, None),
    ("ong_vo_ve", ong_vo_ve, 3, (0.0, -5.0), dict(tam=[5, 5], khung=[10, 10]), ("son", "muc"),
     "bầy 5, bay; khung 0/1 = vỗ cánh (8 fps), khung 2 = nháy 0,45 s + lao (thân chúc, ngòi chĩa tới)", None, {"di": 8}, {"bay": True}),
    ("khi_nem", khi_nem, 3, (0.0, -8.0), dict(tam=[8, 9], khung=[16, 16], neo_ban=[7, 0]), ("muc", "go_sang"),
     "nem_vong: khung 0/1 = ngồi chồm / nhún (nhảy giữa điểm cao `h`); khung 2 = vươn tay ném quả mít (quả rơi vào vòng đỏ là việc của "
     "lớp hiệu ứng); neo_ban = quả trên tay", None, None, None),
    ("moc_nhan", moc_nhan, 3, (0.0, -12.0), dict(tam=[12, 13], khung=[24, 24]), ("go", "reu"),
     "đi chậm; khung 2 = dậm (co gối, hai nắm giơ đầu) dùng suốt vòng đỏ 0,7 s; 12 viên tỏa sinh ở tâm", None, {"di": 3}, None),
    ("mam_go", mam_go, 2, (0.0, -5.0), dict(tam=[6, 7], khung=[12, 12]), ("go_sang", "reu"),
     "quái phụ của Mộc Tinh (03 §5.3 C): lao về người chơi, không rơi vỏ sò", None, {"di": 6}, None),
]

# Phóng thêm hình (ngoài Q_TI chung) — cùng "khối lượng" trên màn với chương 1–2 ở 33%.
PHONG_THEM = {"nam_doc": 1.12, "re_quy": 1.18, "ong_vo_ve": 1.45, "khi_nem": 1.2, "moc_nhan": 1.08, "mam_go": 1.3}


def _phong(fn, b):
    return lambda tr, cx, cy, k=KQU.KQ, khung=0, seed=0: fn(tr, cx, cy, k=k * b, khung=khung, seed=seed)


def giu_cach_dan_to(rel: str) -> int:
    """Hậu kỳ tờ chương 3 (06 §2): pixel pha mép quá gần lõi đạn địch — cả SAU mọi bộ Ác Mộng (kiem_mau.py kiểm quái / trùm với mọi chương)
    — in đậm về mực (kg_khung.giu_cach_dan ac_mong=True). Ghi đè tờ nếu đổi; trả số pixel."""
    import os
    import sys
    import numpy as np
    from PIL import Image
    import kg_khung as KK_
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    p = os.path.join(chung.DIR_ASSETS, rel)
    a = np.asarray(Image.open(p).convert("RGBA")).copy()
    n = KK_.giu_cach_dan(a, ac_mong=True)
    if n:
        chung.luu(a, rel)
    return n


def sinh() -> list:
    out = []
    for ten, fn, n, tcb, logic, mau, ghi, hc, fps, them in QUAI_C3:
        them = dict(them or {})
        b = PHONG_THEM[ten]
        them["ti_hinh_them"] = b
        to, _ = KQU._sinh_mot(ten, _phong(fn, b), n, (tcb[0] * b, tcb[1] * b), logic, mau, ghi, chuong=3, hoat_canh=hc, fps=fps, them=them)
        giu_cach_dan_to(f"quai/c3_{ten}.png")
        out.append((f"quai/c3_{ten}.png", to, 1))
    return out


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
