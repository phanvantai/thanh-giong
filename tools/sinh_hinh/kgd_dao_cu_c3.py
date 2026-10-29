#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Đạo cụ cảnh CHƯƠNG 3 kiểu khắc gỗ (luồng D2; docs/03 §5, docs/06 §2 nhóm "Chương 3 Rừng Thiêng", THIET_KE_MAN §4.4):
rừng thiêng Mộc Tinh — gốc cây cổ (thân KHOÉT TRONG: viền mực + ruột gỗ sáng gạch thưa, không khối mực đặc che quái), gốc sét đánh,
bụi trúc vàng, rễ phụ cây đa buông `|`, bụi gai `^`, chòi canh lúa mái thuyền Đông Sơn, thác nhỏ, dương xỉ, nấm, lá rụng, cành lá tiền cảnh,
cây chiên đàn khổng lồ ở phông cảnh.

Cùng quy ước kgd_dao_cu / kgd_dao_cu_c2: vẽ lên `tr` (kg_khac.Tranh) tại toạ độ px texture; `k` = px texture / px logic (4); (cx, cy) =
giữa CHÂN vật. Vật CÓ LUẬT (chặn, gây hại) có viền mực + bóng gạch; trang trí thuần không viền khép, in mờ (THIET_KE_MAN §3.3–3.5).
Màu chỉ từ kg_mau: giấy, mực, gỗ GO / GO_SANG, rêu REU, son (quả gai, nhựa), nghệ (trúc, nấm) — không bao giờ DAN_A / DAN_B.
"""
from __future__ import annotations

import math
import random

from kg_hinh import Hinh, bong_dat
from kg_khac import Bien, khoi_tron, muot, tron
from kg_mau import CHAM_NHAT, GIAY, GIAY_TOI, GO, GO_SANG, MUC, NGHE, NGHE_NHAT, REU, SON, TRANG

from kgd_dao_cu import _bb, bong_gach


# ---------------------------------------------------------------- mảnh dùng chung

def _la(H, x, y, goc, dai=6.0, rong=2.2, mau=None, vien=0.45):
    """Một lá rừng bầu dục nhọn (gân giữa đục), mau=None → mực đặc."""
    c, s = math.cos(goc), math.sin(goc)
    pts = []
    for t in (0.0, 0.2, 0.45, 0.7, 0.9, 1.0):
        w = rong * math.sin(math.pi * min(1.0, t * 1.05)) ** 0.8 * 0.5
        pts.append((x + c * dai * t - s * w, y + s * dai * t + c * w))
    for t in (0.9, 0.7, 0.45, 0.2):
        w = rong * math.sin(math.pi * min(1.0, t * 1.05)) ** 0.8 * 0.5
        pts.append((x + c * dai * t + s * w, y + s * dai * t - c * w))
    if mau is None:
        H.khoi(pts)
    else:
        H.phan(pts, mau, vien=vien)
    H.khac([(x + c * dai * 0.15, y + s * dai * 0.15), (x + c * dai * 0.8, y + s * dai * 0.8)], 0.25, het=True)


def _ong_than(H, x, y0, cao, rong, nghieng=0.0, mau=GO_SANG, vien=1.0, seed=0):
    """Thân cây khoét trong: viền mực dày + ruột gỗ sáng gạch thưa, vân vỏ dọc đục — nhìn xuyên được (không khối mực đặc)."""
    rnd = random.Random(seed)
    x1 = x + nghieng
    P = muot([(x - rong / 2 - 1.2, y0), (x - rong / 2, y0 - cao * 0.3), (x1 - rong * 0.42, y0 - cao), (x1 + rong * 0.42, y0 - cao),
              (x + rong / 2, y0 - cao * 0.3), (x + rong / 2 + 1.2, y0)], 3, kin=True)
    H.phan(P, mau, vien=vien)
    H.gach(P, khoang=1.6, day=0.35, tu=0.55)
    for i in range(max(2, int(rong / 3.2))):
        xx = x - rong * 0.32 + i * 3.2 + rnd.uniform(-0.6, 0.6)
        H.net([(xx, y0 - rnd.uniform(1, 4)), (xx + nghieng * 0.6 + rnd.uniform(-0.8, 0.8), y0 - cao * rnd.uniform(0.55, 0.95))], 0.5, 0.25)
    return P


def _reu(H, x, y, rong, rnd, n=5):
    """Mảng rêu (rêu in phẳng, viền mực mảnh) bám mép thân / đá."""
    for _ in range(n):
        xx = x + rnd.uniform(-rong / 2, rong / 2)
        P = khoi_tron(xx, y + rnd.uniform(-1, 1), rnd.uniform(1.4, 2.6), rnd.uniform(0.9, 1.5), 8, 0.35, rnd.randint(0, 9999))
        H.phan(P, REU, vien=0.35)


# ---------------------------------------------------------------- khối chặn (ô `#`)

def goc_cay(tr, cx, cy, rong_u, k=4.0, seed=0, set_danh=False, cao=1.0, nam=False):
    """Gốc cây cổ trên cụm ô `#` (chặn đi + chặn đạn): rễ bạnh ôm đất (gỗ viền mực), thân KHOÉT TRONG cụt ngọn cao ~1,6 ô (mép cưa
    mòn có vòng tuổi, hoặc ngọn gãy lởm chởm cháy sém khi `set_danh` — 03 §5.1 c3_01 "gốc chiên đàn bị sét đánh"), rêu bám, nấm tai mèo
    (`nam`). (cx, cy) = giữa đáy cụm ô; rong_u = bề ngang cụm px logic."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = rong_u / 2
    bong_gach(tr, T.ds([(-w2, -2), (w2, -2), (w2 + 18, 9), (-w2 + 12, 10)]), khoang=7, day=2.4, a=0.7, seed=seed)
    H = Hinh(T, 0.9, seed)
    rong = min(rong_u * 0.62, 30.0)
    h = 26.0 * cao
    # rễ bạnh (chân) — phủ ngang cụm ô
    for s in (-1, 1):
        for j in range(2):
            x0 = s * rong * 0.32
            x1 = s * (w2 - 1.0 - j * rnd.uniform(3, 6))
            y1 = -0.5 - j * 2.2
            R = muot([(x0, -h * 0.28), (x0 + (x1 - x0) * 0.45, -6.0 - j), (x1, y1), (x1 - s * 3.2, y1 + 0.2), (x0 - s * 2.0, -h * 0.12)], 3,
                     kin=True)
            H.phan(R, GO, vien=0.8)
            H.khac([(x0 + (x1 - x0) * 0.2, -h * 0.2 + 1.5), (x1 - s * 1.5, y1 - 0.8)], 0.35, het=True)
    P = _ong_than(H, 0.0, -1.5, h, rong, nghieng=rnd.uniform(-1.5, 1.5), seed=seed)
    top = -1.5 - h
    if set_danh:
        # ngọn gãy lởm chởm (sét đánh): răng gỗ, lõi cháy sém mực, một vệt nứt dọc đục trắng
        rang = [(-rong * 0.42, top + 1.5)]
        n = 6
        for i in range(1, n):
            t = i / n
            rang.append((-rong * 0.42 + rong * 0.84 * t, top - (rnd.uniform(4, 11) if i % 2 else rnd.uniform(-1, 2))))
        rang.append((rong * 0.42, top + 1.5))
        H.phan(rang + [(rong * 0.3, top + 3.5), (-rong * 0.3, top + 3.5)], GO_SANG, vien=0.9)
        H.khoi(muot([(-rong * 0.25, top + 2.5), (0, top - 4), (rong * 0.22, top + 2.5), (0, top + 6)], 2, kin=True))
        H.khac([(rong * 0.05, top + 4), (rong * 0.12, top + h * 0.55), (rong * 0.02, top + h * 0.8)], 0.7, 0.3, het=True)
    else:
        # mặt cưa mòn: elip gỗ sáng, 3 vòng tuổi, vết nứt toả
        E = tron(0, top, rong * 0.44, rong * 0.17, n=18)
        H.phan(E, GIAY_TOI, vien=0.9)
        for f in (0.72, 0.46, 0.22):
            H.net(tron(0, top, rong * 0.44 * f, rong * 0.17 * f, n=16) + [tron(0, top, rong * 0.44 * f, rong * 0.17 * f, n=16)[0]], 0.32)
        for _ in range(3):
            a = rnd.uniform(0, 6.28)
            H.net([(0, top), (math.cos(a) * rong * 0.4, top + math.sin(a) * rong * 0.15)], 0.35, 0.1)
    _reu(H, 0.0, -h * 0.35, rong * 0.9, rnd, n=4)
    if nam:
        for j in range(3):
            x = rnd.choice((-1, 1)) * rong * 0.46
            y = -h * rnd.uniform(0.35, 0.75)
            H.phan(muot([(x, y - 1.2), (x + (2.8 if x > 0 else -2.8), y - 0.4), (x, y + 1.0)], 2, kin=True), NGHE_NHAT, vien=0.4)
    H.in_len(tr)


def bui_truc(tr, cx, cy, k=4.0, seed=0, cao=1.0):
    """Bụi trúc vàng một ô `#` (c3_08 Rừng Trúc — chặn đi + đạn): 3–4 thân trúc NGHỆ NHẠT mảnh viền mực có đốt, ngọn nghiêng, ít chùm lá
    rêu — thưa, nhìn xuyên được (duyệt 28/10 mục 6). Gò gốc gỗ phủ đúng ô."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-8, -1), (8, -1), (18, 8), (4, 9)]), khoang=7, day=2.2, a=0.6, seed=seed)
    H = Hinh(T, 0.75, seed)
    for i, x in enumerate(sorted(rnd.sample([-4.5, -1.5, 1.2, 4.0], rnd.randint(3, 4)))):
        h = rnd.uniform(30, 42) * cao
        ng = rnd.uniform(-4, 4)
        r = rnd.uniform(1.8, 2.3)
        P = [(x - r / 2, -2.0), (x + r / 2, -2.0), (x + ng + r * 0.4, -h), (x + ng - r * 0.4, -h)]
        H.phan(P, NGHE_NHAT, vien=0.55)
        for j in range(1, int(h / 6.5)):
            t = j * 6.5 / h
            xx = x + ng * t
            H.net([(xx - r * 0.6, -2.0 - h * t), (xx + r * 0.6, -2.0 - h * t + 0.3)], 0.5)
        H.sang([(x - r * 0.15, -4), (x + ng * 0.8 - r * 0.15, -h * 0.8)], 0.3, 0.15)
        for _ in range(rnd.randint(2, 3)):
            t = rnd.uniform(0.6, 1.0)
            bx, by = x + ng * t, -h * t
            for _ in range(3):
                a = rnd.uniform(-math.pi, 0) if rnd.random() < 0.7 else rnd.uniform(0, math.pi)
                _la(H, bx, by, a, dai=rnd.uniform(5, 7), rong=1.5, mau=REU, vien=0.35)
    go = muot([(-7.8, 1.5), (-6.5, -3.5), (-1, -4.5), (5.5, -4.0), (7.8, 1.5)], 3, kin=True)
    H.phan(go, GO, vien=0.8)
    H.gach(go, khoang=1.0, day=0.4, tu=0.45)
    H.in_len(tr)


def choi_canh(tr, cx, cy, rong_u, k=4.0, seed=0):
    """Chòi canh lúa trên bờ ruộng bậc thang (c3_07; khối `#`): bốn cột tre, sàn nan, mái thuyền yên ngựa Đông Sơn lợp rơm (cùng hàm mái
    nhà sàn tranh t3/t4 — 06 §4.6, KHÔNG mái cong chùa), thang tre, mõ tre treo. Mái là mảng giấy sáng sọc lợp (không khối mực đặc)."""
    from kgd_man import mai_yen_ngua
    from kgd_dao_cu import coc_tre
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = min(rong_u / 2, 26.0)
    bong_gach(tr, T.ds([(-w2, -2), (w2, -2), (w2 + 20, 10), (-w2 + 14, 11)]), seed=seed)
    H = Hinh(T, 0.85, seed)
    cot = w2 * 0.62
    for s in (-1, 1):
        coc_tre(H, s * cot, -1.0, -26, nghieng=0.0, rong=2.2)
        coc_tre(H, s * (cot - 6.5), -4.0, -24, nghieng=0.0, rong=1.8)
    san = [(-cot - 2, -17.5), (cot + 2, -17.5), (cot + 2, -15.0), (-cot - 2, -15.0)]
    H.phan(san, GIAY_TOI, vien=0.6)
    for i in range(int(2 * cot / 2.4)):
        x = -cot + 1 + i * 2.4
        H.net([(x, -17.3), (x + 0.4, -15.2)], 0.3)
    # lan can thấp
    H.net([(-cot - 1, -21.5), (cot + 1, -21.5)], 0.8)
    for i in range(5):
        x = -cot + i * cot / 2
        H.net([(x, -21.5), (x, -17.5)], 0.6)
    # thang tre
    H.net([(cot * 0.15, -1), (cot * 0.35, -16)], 0.8)
    H.net([(cot * 0.45, -1), (cot * 0.62, -16)], 0.8)
    for j in range(4):
        y = -3.5 - j * 3.3
        H.net([(cot * 0.15 + 0.2 * j * 1.3, y), (cot * 0.45 + 0.17 * j * 1.3, y)], 0.5)
    # vách nan đan dưới mái (đọc là NHÀ, không phải cổng): mảng giấy ố gạch chéo hai chiều giữa hai cột trong
    vach = [(-cot + 6.5, -24.5), (cot - 6.5, -24.5), (cot - 6.5, -18.0), (-cot + 6.5, -18.0)]
    H.phan(vach, GIAY_TOI, vien=0.5)
    H.gach(vach, goc=0.785, khoang=1.3, day=0.3)
    H.gach(vach, goc=-0.785, khoang=1.3, day=0.3)
    mai_yen_ngua(H, -cot - 3.5, cot + 3.5, -23.5, 12.0, vuot=3.0)     # mái thuyền mực đục sọc lợp — như nhà sàn tranh t3/t4
    # mõ tre treo dưới mái
    H.net([(-cot * 0.5, -24.5), (-cot * 0.5, -21.0)], 0.3)
    H.phan(tron(-cot * 0.5, -19.8, 1.0, 1.6, n=8), GO_SANG, vien=0.4)
    _ = rnd
    H.in_len(tr)


# ---------------------------------------------------------------- ô luật (`|`, `^`)

def re_phu(tr, cx, cy, k=4.0, seed=0, trai=False, phai=False):
    """Rễ phụ cây đa buông `|` (chặn đi, KHÔNG chặn đạn — THIET_KE_MAN §3.3: mảnh, nhìn xuyên): bó rễ gỗ thắt nút trên cao, 5–7 sợi rễ
    mảnh lượn buông xuống — 3 sợi chạm đất xoè chóp, còn lại lơ lửng; sợi ngang mảnh nối ô kề (trai/phai). (cx, cy) = giữa đáy ô."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_dat(tr, cx, cy, 7 * k, 1.8 * k, a=0.22)
    H = Hinh(T, 0.5, seed)
    y_c = -30.0 + rnd.uniform(-2, 2)
    if trai:
        H.net([(-8.5, y_c - 3.0), (-3.0, y_c + 0.5)], 1.1, 1.6, muot_n=2)
    if phai:
        H.net([(3.0, y_c + 0.5), (8.5, y_c - 2.4)], 1.6, 1.1, muot_n=2)
    H.phan(khoi_tron(0, y_c, 4.2, 2.2, 10, 0.35, seed), GO, vien=0.55)
    n = rnd.randint(5, 7)
    cham = set(rnd.sample(range(n), 3))
    for i in range(n):
        x = -5.4 + i * 10.8 / (n - 1) + rnd.uniform(-0.5, 0.5)
        y_end = -0.8 if i in cham else rnd.uniform(-20, -9)
        L = []
        for j in range(8):
            t = j / 7
            L.append((x * (0.35 + 0.65 * t) + math.sin(t * 6.0 + i * 1.7) * 0.8, y_c + 1.0 + (y_end - y_c - 1.0) * t))
        H.net(L, 1.15, 0.55, muot_n=2)
        if i in cham:
            H.net([(L[-1][0], -1.2), (L[-1][0] - 1.5, 0.3)], 0.45, 0.15)
            H.net([(L[-1][0], -1.2), (L[-1][0] + 1.4, 0.4)], 0.45, 0.15)
    H.in_len(tr)


def re_ong(tr, pts, rong, k=4.0, seed=0, nhua=False):
    """Một RỄ KHỔNG LỒ dạng ống (03 §5.1 "rễ cái uốn như lưng rồng gỗ"): ống gỗ viền mực theo đường `pts` (px texture), rộng `rong`
    px logic; mặt dưới dày mực (thân tròn nhìn 3/4), thớ vỏ đục chạy dọc, dải gỗ sáng sống lưng, mắt gỗ, rêu. nhua: giọt nhựa son."""
    rnd = random.Random(seed)
    T = Bien(0, 0, k)
    Q = [(x / k, y / k) for (x, y) in pts]
    H = Hinh(T, 1.0, seed)
    from kg_khac import net_poly
    H.khoi(net_poly([(x, y + rong * 0.28) for (x, y) in Q], rong * 0.95, rong * 0.8, muot_n=3))
    H.phan(net_poly(Q, rong, rong * 0.85, muot_n=3), GO, vien=1.0)
    H.phan(net_poly([(x, y - rong * 0.2) for (x, y) in Q], rong * 0.3, rong * 0.2, muot_n=3), GO_SANG, vien=0.0)
    for j in (-0.28, -0.05, 0.18, 0.34):
        seg = [(x, y + rong * j) for (x, y) in Q]
        n = len(seg)
        i0 = rnd.randint(0, max(0, n // 3))
        H.khac(seg[i0:i0 + max(2, n - n // 4)], 0.4, 0.2, muot_n=2, het=True)
    for _ in range(max(1, len(Q) // 3)):
        x, y = Q[rnd.randrange(len(Q))]
        H.khoi(tron(x + rnd.uniform(-2, 2), y + rnd.uniform(-1, 1), 1.6, 1.0, n=10))
        H.khac_poly(tron(x + rnd.uniform(-2, 2), y + rnd.uniform(-1, 1), 0.6, 0.35, n=8))
    for _ in range(max(2, len(Q) // 2)):
        x, y = Q[rnd.randrange(len(Q))]
        H.phan(khoi_tron(x + rnd.uniform(-2, 2), y - rong * 0.3, rnd.uniform(1.6, 2.6), rnd.uniform(0.9, 1.3), 8, 0.3, rnd.randint(0, 999)),
               REU, vien=0.35)
    if nhua:
        for _ in range(3):
            x, y = Q[rnd.randrange(len(Q))]
            H.phan(muot([(x - 0.8, y), (x + 0.8, y), (x + 0.5, y + rong * 0.5 + 2), (x, y + rong * 0.5 + 3), (x - 0.5, y + rong * 0.5 + 2)], 2,
                        kin=True), SON, vien=0.35)
    H.in_len(tr)


def bui_gai(tr, cx, cy, k=4.0, seed=0):
    """Bụi gai `^` (gây hại — viền mực, nhọn đọc được): 5–6 cành gai cong mực toả, gai móc câu trắng điệp dọc cành, 2–3 quả son nhỏ."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_dat(tr, cx, cy, 7 * k, 2.2 * k, a=0.32)
    H = Hinh(T, 0.7, seed)
    for i in range(rnd.randint(5, 6)):
        a = -math.pi / 2 + (i - 2.5) * 0.42 + rnd.uniform(-0.15, 0.15)
        L = rnd.uniform(9, 13)
        cong = rnd.uniform(-0.5, 0.5)
        pts = [(math.cos(a + cong * t) * L * t + rnd.uniform(-1, 1) * (t == 0), -0.5 + math.sin(a + cong * t) * L * t) for t in (0, 0.33, 0.66, 1.0)]
        H.net(pts, 1.5, 0.4, muot_n=2)
        for t in (0.35, 0.6, 0.85):
            px, py = pts[0][0] + (pts[-1][0] - pts[0][0]) * t, pts[0][1] + (pts[-1][1] - pts[0][1]) * t
            s = 1 if (i + int(t * 10)) % 2 else -1
            n_ = (-math.sin(a) * s, math.cos(a) * s)
            H.phan([(px - math.cos(a) * 0.6, py - math.sin(a) * 0.6), (px + n_[0] * 2.4 - math.cos(a) * 1.2, py + n_[1] * 2.4 - math.sin(a) * 1.2),
                    (px + math.cos(a) * 0.6, py + math.sin(a) * 0.6)], TRANG, vien=0.3)
    for _ in range(rnd.randint(2, 3)):
        x, y = rnd.uniform(-4, 4), rnd.uniform(-9, -4)
        H.phan(tron(x, y, 1.1, 1.1, n=8), SON, vien=0.35)
    H.in_len(tr)


# ---------------------------------------------------------------- bẹp (sàn, nước) — không viền khép

def duong_xi(tr, cx, cy, k=4.0, seed=0, a=0.55, co=1.0):
    """Bụi dương xỉ trang trí (không luật, không viền): 4–6 lá kép cong mực nhạt toả từ gốc."""
    rnd = random.Random(seed)

    def f(v):
        for i in range(rnd.randint(4, 6)):
            g = -math.pi / 2 + (i - 2.5) * 0.45 + rnd.uniform(-0.15, 0.15)
            L = rnd.uniform(12, 18) * co * k
            pts = [(cx + math.cos(g + 0.3 * t) * L * t, cy + math.sin(g + 0.3 * t) * L * t) for t in [j / 8 for j in range(9)]]
            v.duong(pts, 0.8 * k)
            for j in range(1, 8):
                px, py = pts[j]
                for s in (-1, 1):
                    gg = g + 0.3 * j / 8 + s * 1.15
                    ll = (1 - j / 9) * 4.2 * co * k
                    v.duong([(px, py), (px + math.cos(gg) * ll, py + math.sin(gg) * ll)], 0.7 * k)
    r = 24 * k * co
    tr.muc(f, (cx - r, cy - r, cx + r, cy + 4 * k), a=a, mep=0.2, lo=0.3)


def la_rung_net(v, cx, cy, goc, co=1.0):
    """Lá rụng (mặt nạ cho lớp sàn): bầu dục nhọn có cuống, gân giữa để giấy."""
    c, s = math.cos(goc), math.sin(goc)
    L, W = 13 * co, 5.5 * co
    pts = []
    for t in [i / 10 for i in range(11)]:
        w = W * math.sin(math.pi * t) ** 0.8
        pts.append((cx + c * L * (t - 0.5) - s * w, cy + s * L * (t - 0.5) + c * w))
    for t in [i / 10 for i in range(10, -1, -1)]:
        w = W * math.sin(math.pi * t) ** 0.8
        pts.append((cx + c * L * (t - 0.5) + s * w, cy + s * L * (t - 0.5) - c * w))
    v.poly(pts)
    v.duong([(cx - c * L * 0.5, cy - s * L * 0.5), (cx - c * L * 0.75, cy - s * L * 0.75)], 1.2)
    v.duong([(cx - c * L * 0.42, cy - s * L * 0.42), (cx + c * L * 0.42, cy + s * L * 0.42)], 1.0, v=0)


def khuc_go(tr, cx, cy, k=4.0, goc=0.0, dai=1.0, seed=0):
    """Cành khô gãy rải sàn (bẹp, không viền khép): thanh gỗ nhạt + mấu cành + vân dọc."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k, False, goc)
    L = 11 * dai
    P = T.ds([(-L, -1.2), (L, -1.0), (L, 1.0), (-L, 1.3)])
    tr.mau(lambda v: v.poly(P), _bb(P, 6), GO_SANG, a=0.55, lech=(0, 0), van=0.3)
    m1 = T.ds([(-L * 0.2, -0.8), (-L * 0.2 + 3, -4.5)])
    m2 = T.ds([(L * 0.4, 0.8), (L * 0.4 + 2.5, 4.0)])
    tr.muc(lambda v: (v.duong(T.ds([(-L, 0), (L, 0.2)]), 1.0), v.duong(m1, 2.0), v.duong(m2, 1.8),
                      v.duong(T.ds([(-L, -1.2), (L, -1.0)]), 1.4)), _bb(P, 26), a=0.6, mep=0.2, lo=0.3)
    _ = rnd


def nam_nho(tr, cx, cy, k=4.0, seed=0, n=3, a=0.6):
    """Cụm nấm rừng nhỏ trang trí (KHÁC nấm phấn `x`: nhỏ, không viền khép, mũ giấy ố chấm mực) — để sàn có điểm nấm của chương."""
    rnd = random.Random(seed)
    nam = [(cx + rnd.uniform(-5, 5) * k, cy + rnd.uniform(-1.5, 1.5) * k, rnd.uniform(1.4, 2.2) * k) for _ in range(n)]

    def f(v):
        for (x, y, r) in nam:
            v.duong([(x, y), (x, y - r * 1.2)], r * 0.5)
            v.poly([(x - r, y - r * 1.1), (x - r * 0.6, y - r * 1.9), (x + r * 0.6, y - r * 1.9), (x + r, y - r * 1.1)])
    bb = (cx - 9 * k, cy - 8 * k, cx + 9 * k, cy + 3 * k)
    tr.mau(f, bb, NGHE_NHAT, a=a, lech=(0, 0), van=0.2)
    tr.muc(lambda v: [v.duong([(x - r, y - r * 1.1), (x + r, y - r * 1.1)], 0.35 * k) for (x, y, r) in nam], bb, a=a * 0.8, mep=0.2, lo=0.3)


def thac(tr, x0, y0, x1, y1, k=4.0, seed=0):
    """Thác nhỏ đổ từ vách xuống vũng (c3_11; bẹp trên nước + vách): 5–7 dải nước trắng điệp đứt khúc dọc, bọt tròn ở chân thác, cầu vồng
    nhỏ in ba cung mảnh (son, nghệ, chàm nhạt) — bản in, không gradient."""
    rnd = random.Random(seed)
    w = x1 - x0

    def dai(v):
        for i in range(rnd.randint(6, 8)):
            x = x0 + w * (i + 0.5) / 7 + rnd.uniform(-6, 6)
            y = y0
            while y < y1:
                L = rnd.uniform(26, 60)
                v.net([(x, y), (x + rnd.uniform(-2, 2), min(y1, y + L))], 0, wfn=lambda t: (6.5 if i % 2 else 4.5) * math.sin(math.pi * t) ** 0.4)
                y += L + rnd.uniform(6, 14)
    tr.sang(dai, (x0 - 20, y0 - 10, x1 + 20, y1 + 10), mau=TRANG, a=0.9)

    def bot(v):
        for _ in range(16):
            x = x0 + rnd.uniform(0, w)
            v.tron(x, y1 + rnd.uniform(-6, 12), rnd.uniform(4, 9))
    tr.sang(bot, (x0 - 30, y1 - 30, x1 + 30, y1 + 40), mau=TRANG, a=0.85)
    cx, cy = (x0 + x1) / 2, y1 + 4
    for j, mau in enumerate((SON, NGHE, CHAM_NHAT)):
        r = w * 0.55 + j * 7
        pts = [(cx + math.cos(a) * r, cy + math.sin(a) * r * 0.6) for a in [math.pi + i / 20 * math.pi for i in range(21)]]
        tr.mau(lambda v, pts=pts: v.duong(pts, 4.5), _bb(pts, 8), mau, a=0.6, lech=(0, 0), van=0.2)


def canh_la(tr, x, y, k=4.0, goc=-0.6, dai=60, seed=0, cong=0.35):
    """Cành lá rừng tiền cảnh (thay lá dừa chương 1 ở lớp trước): cành gỗ mảnh, lá bầu dục nhọn mực xen hai bên, đầu cành lá non. Cùng
    chữ ký D.la_dua để _lop_truoc dùng chung đường đặt."""
    rnd = random.Random(seed)
    T = Bien(x, y, k, False, goc)
    H = Hinh(T, 0.0, seed)
    spine = [(i / 12 * dai, cong * (i / 12 * dai) ** 2 / dai) for i in range(13)]
    H.net(spine, 1.9, 0.6, muot_n=3)
    S = muot(spine, 4)
    for i in range(2, len(S) - 1, 2):
        p = S[i]
        t = i / len(S)
        a0 = math.atan2(S[i + 1][1] - p[1], S[i + 1][0] - p[0])
        for s in (-1, 1):
            if rnd.random() < 0.8:
                a = a0 + s * rnd.uniform(0.5, 1.0)
                _la(H, p[0], p[1], a, dai=rnd.uniform(9, 13) * (1 - 0.3 * t), rong=rnd.uniform(3.6, 4.6) * (1 - 0.25 * t))
    H.in_len(tr, nen_giay=False, lo=0.25)


def cay_chien_dan(tr, cx, cy_goc, k=4.0, seed=0, cao=120.0, rong=34.0):
    """Cây chiên đàn khổng lồ ở phông cảnh lề trên (03 §5, THIET_KE_MAN §4.4 "bóng cây chiên đàn khổng lồ phía sau phòng"): thân mực
    lớn nhiều múi đục vân dọc trắng, rễ bạnh, chạc cành. (cx, cy_goc) = gốc (px texture)."""
    rnd = random.Random(seed)
    T = Bien(cx, cy_goc, k)
    H = Hinh(T, 0.0, seed)
    than = muot([(-rong * 0.9, 2), (-rong * 0.55, -8), (-rong * 0.42, -cao * 0.5), (-rong * 0.7, -cao * 0.85), (-rong * 1.4, -cao),
                 (rong * 1.3, -cao), (rong * 0.6, -cao * 0.8), (rong * 0.4, -cao * 0.5), (rong * 0.55, -8), (rong * 0.95, 2)], 4, kin=True)
    H.khoi(than)
    for i in range(7):
        x = -rong * 0.36 + i * rong * 0.12 + rnd.uniform(-1, 1)
        H.khac([(x, -2), (x + rnd.uniform(-2, 2), -cao * rnd.uniform(0.45, 0.8))], 0.9, 0.3, het=True)
    H.in_len(tr, nen_giay=False)


def reu_cham(v, cx, cy, r, rnd):
    """Chấm rêu (mặt nạ): cụm 5–9 chấm tròn nhỏ."""
    for _ in range(rnd.randint(5, 9)):
        v.tron(cx + rnd.uniform(-r, r), cy + rnd.uniform(-r * 0.6, r * 0.6), rnd.uniform(1.6, 3.4))
