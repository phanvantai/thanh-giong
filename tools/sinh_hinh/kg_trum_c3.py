#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Trùm chương 3 — Rừng Thiêng HD kiểu khắc gỗ (luồng D, M4, story 006): Rết Tinh → trum/ret_tinh.png, Mộc Tinh → trum/moc_tinh.png,
trống đồng trên giá → vat_the/trong_dong.png, dùi trống → nhan_vat/dui_trong.png (docs/03 §5.2, §5.3; 06 §3.1, §3.4, §3.5).

Cùng hợp đồng tờ MỘT HƯỚNG (`kg_trum._to_xoay`, kieu "xoay") với Thuồng Luồng / Cáo Ba Đuôi: mỗi mảnh vẽ nhìn phải (+x = phía trước),
gốc mảnh = `tam` px trong ô; ChainView xoay theo hướng mảnh (lật dọc khi `lat` và sang trái) hoặc vẽ phẳng (mảnh không xoay).

Rết Tinh (03 §5.2, AI src/core/boss/ret_tinh.gd của luồng B): đầu 24 × 24 (hb 12) + 11 đốt 14 × 14 (hb 7, khoảng 14 rồi 11). Hình: rết
khổng lồ thân mực, mép đốt son, CHÂN SON đốt mực (rết rừng Việt), đầu dẹt có cặp NANH ĐỘC son cong (chữ ký), râu dài đốt giấy, mắt son
khắc chừa trắng. Mảnh: dau_ngam (nanh khép) · dau_ha (ngẩng, nanh banh, miệng son — báo trước C / gầm) · dot_a / dot_b (hai nhịp chân —
view đổi theo quãng bò) · dot_bao (đốt NHÁY: mai son viền giấy — 3 đốt cuối trước mỗi lần rẽ, `flash_parts`) · duoi (đốt cuối + đôi chân
đuôi dài) · u_dat (ụ đất nứt + hai chóp râu — vẽ ở enemy.pos khi `submerged`, KHÔNG phải bóng nước).
"""
from __future__ import annotations

import math

import chung
from kg_hinh import Hinh, mat_son
from kg_khac import K, cung, muot, net_poly, tron
from kg_mau import GIAY_TOI, GO, GO_SANG, MUC, NGHE, REU, SON, TRANG
from kg_trum import _to_xoay

# ================================================================ Rết Tinh

RT_TI = 1.25           # hình to hơn hitbox (như quái thường × Q_TI): đầu ≈ 38 logic kể nanh/râu, đốt rộng ≈ 22 logic kể chân ≈ 40
RT_W = 8.6             # nửa bề ngang mai đốt (logic, trước RT_TI) — hb đốt 7
RT_L = 7.6             # nửa dài mai (khoảng đốt 11 → mai chồng mí ~4)


def _chan(H, x0, s, nhip, dai=1.0, w=1.15):
    """Một chân son đốt mực mọc từ mép mai (x0, ±RT_W) quặp ra sau: đùi, khuỷu, vuốt mực. s = ±1 phía; nhip lệch trước / sau."""
    g = 0.55 * nhip
    goc = (x0, s * (RT_W - 1.2))
    khuyu = (x0 - 2.2 + g * 2.4, s * (RT_W + 5.2 * dai))
    mut = (x0 - 6.4 + g * 3.0, s * (RT_W + 8.4 * dai))
    H.phan(net_poly([goc, khuyu], 2.0 * w, 1.6 * w), SON, vien=0.6)
    H.phan(net_poly([khuyu, mut], 1.5 * w, 0.5 * w), SON, vien=0.55)
    H.khoi(tron(khuyu[0], khuyu[1], 0.9 * w, n=8))
    H.net([mut, (mut[0] - 1.4, mut[1] + s * 0.4)], 0.6, 0.1)


def _mai(H, x0=RT_L, x1=-RT_L, w=RT_W, mau=MUC, bao=False):
    """Mai đốt: tấm mực bo, mép trước khuất dưới đốt trước; gờ sống giấy khắc, viền son mép sau (lộ ra giữa hai đốt)."""
    mai = muot([(x0, -w * 0.7), (x0 - 1.0, -w), (x1 + 1.4, -w * 1.02), (x1, -w * 0.6), (x1 - 0.8, 0.0), (x1, w * 0.6), (x1 + 1.4, w * 1.02),
                (x0 - 1.0, w), (x0, w * 0.7), (x0 + 0.6, 0.0)], 3, kin=True)
    if bao:
        H.phan(mai, SON, vien=1.1)
        H.phan(muot([(x0 - 2.0, -w * 0.55), (x1 + 1.6, -w * 0.62), (x1 + 0.6, 0.0), (x1 + 1.6, w * 0.62), (x0 - 2.0, w * 0.55)], 2, kin=True),
               TRANG, vien=0.0)
        H.phan(tron((x0 + x1) / 2, 0.0, 1.8, 1.6, n=12), SON, vien=0.6)
        return mai
    H.khoi(mai)
    # viền son mép sau (dải cong) — đọc ra từng đốt khi thân uốn
    H.phan(muot([(x1 + 2.2, -w * 0.94), (x1 + 0.6, -w * 0.5), (x1 - 0.2, 0.0), (x1 + 0.6, w * 0.5), (x1 + 2.2, w * 0.94), (x1 + 1.2, 0.0)], 3,
                kin=True), SON, vien=0.0)
    # gờ sống + hai rãnh khắc
    H.khac([(x0 - 1.4, 0.0), (x1 + 2.4, 0.0)], 0.7, 0.4, het=True)
    for o in (-0.5, 0.5):
        H.khac(muot([(x0 - 2.0, o * w), ((x0 + x1) / 2, o * w * 1.08), (x1 + 2.6, o * w * 0.95)], 3), 0.32, 0.18, het=True)
    H.gach(mai, khoang=1.0, day=0.4, tu=0.62)
    return mai


def rt_dot(H, nhip=0, bao=False):
    """Đốt thân: 2 cặp chân (trước/sau so le theo nhịp) + mai."""
    n = 1.0 if nhip == 0 else -1.0
    for x0, ln in ((2.6, n), (-3.2, -n)):
        for s in (-1, 1):
            _chan(H, x0, s, ln)
    _mai(H, bao=bao)


def rt_duoi(H):
    """Đốt cuối: mai nhỏ hơn + đôi chân đuôi dài thòng ra sau (son đốt mực) — đuôi rết."""
    for s in (-1, 1):
        S = muot([(-4.0, s * 3.4), (-10.0, s * 6.0), (-16.0, s * 6.4), (-21.0, s * 4.4)], 4)
        H.phan(net_poly(S, 2.2, 0.6), SON, vien=0.65)
        for j in range(3, len(S) - 2, 4):
            p = S[j]
            H.net([(p[0], p[1] - 1.1), (p[0] + 0.4, p[1] + 1.1)], 0.45)
        H.net([S[-1], (S[-1][0] - 1.6, S[-1][1] + s * 1.2)], 0.6, 0.1)
    _chan(H, 2.0, -1, 0.5, dai=0.8)
    _chan(H, 2.0, 1, -0.5, dai=0.8)
    _mai(H, x0=RT_L * 0.9, x1=-RT_L * 0.8, w=RT_W * 0.82)


def rt_dau(H, ha=0.0):
    """Đầu (tâm = tâm hitbox đầu): khiên đầu dẹt mực, mắt son khắc chừa trắng, cặp nanh độc son cong to (chữ ký), râu đốt dài.
    ha 0 = ngậm (nanh khép trước miệng), 1 = ngẩng / banh nanh, miệng son, râu dựng."""
    # râu: hai râu đốt dài vươn trước rồi cong ra hai bên
    for s in (-1, 1):
        rau = muot([(6.0, s * 3.0), (12.0, s * (5.0 + ha * 2.0)), (18.0, s * (9.0 + ha * 5.0)), (21.0, s * (15.0 + ha * 4.0)), (20.0, s * (20.0 + ha * 2.0))], 4)
        H.net(rau, 1.0, 0.45)
        for j in range(3, len(rau) - 1, 3):
            p = rau[j]
            H.khoi(tron(p[0], p[1], 0.55, n=8))
    # cặp chân đầu (ngắn)
    for s in (-1, 1):
        _chan(H, -3.0, s, 0.6, dai=0.7)
    # nanh độc: cung son to, chóp giấy, khớp mực
    for s in (-1, 1):
        mo = 0.6 + ha * 0.9
        S = muot([(4.0, s * 5.0), (9.0, s * (6.4 + mo * 2.2)), (13.0, s * (4.4 + mo * 2.6)), (14.4, s * (0.8 + mo * 2.0))], 4)
        H.phan(net_poly(S, 3.2, 0.8), SON, vien=0.85)
        H.phan(net_poly(S[-4:], 1.2, 0.3), TRANG, vien=0.0)
        H.khoi(tron(4.6, s * 5.0, 1.6, n=10))
    if ha > 0.3:   # miệng son mở giữa hai nanh
        H.phan(muot([(6.4, -2.6), (10.0, -1.6 - ha), (11.0, 0.0), (10.0, 1.6 + ha), (6.4, 2.6)], 2, kin=True), SON, vien=0.7)
        for y in (-1.2, 1.2):
            H.sang_poly([(7.0, y * 1.4), (9.4, y * 1.1), (7.4, y * 0.6)])
    # khiên đầu
    dau = muot([(-7.0, -8.0), (-1.0, -10.2), (5.0, -8.6), (8.0, -4.2), (8.6, 0.0), (8.0, 4.2), (5.0, 8.6), (-1.0, 10.2), (-7.0, 8.0), (-8.2, 0.0)],
               3, kin=True)
    H.khoi(dau)
    H.phan(muot([(-8.0, -7.2), (-6.0, -8.6), (-6.6, 0.0), (-6.0, 8.6), (-8.0, 7.2), (-8.6, 0.0)], 2, kin=True), SON, vien=0.0)
    # hoa văn khắc trên khiên: chữ V gờ + chấm
    H.khac([(5.6, -5.0), (0.0, 0.0), (5.6, 5.0)], 0.5, 0.5, het=True)
    H.khac([(-4.6, 0.0), (1.4, 0.0)], 0.6, 0.3, het=True)
    for y in (-6.4, 6.4):
        H.khac(cung(-1.6, y, 1.4, math.radians(0), math.radians(360), 10), 0.3, het=True)
    H.gach(dau, khoang=1.0, day=0.4, tu=0.65)
    # mắt: khắc chừa trắng + son
    for s in (-1, 1):
        H.khac_poly(tron(3.0, s * 5.0, 2.4, 2.0, n=14), het=True)
        mat_son(H, 3.2, s * 5.0, 1.65 + ha * 0.25)
        H.net([(0.8, s * 7.6), (5.4, s * (6.8 - ha))], 0.8, 0.35)


def rt_u_dat(H):
    """Ụ đất nứt (rết đang chui — enemy.pos chạy dưới đất): đất xới gồ ghề gỗ tối, nắp giấy ố nứt toác ở đỉnh, vết nứt mực toả ra ngoài,
    sỏi văng, hai chóp râu ló."""
    import random
    rnd = random.Random(5)
    vo = []
    for i in range(22):
        a = i / 22 * math.tau
        r = 1.0 + 0.16 * (rnd.random() - 0.5) + (0.12 if i % 3 == 0 else 0.0)
        vo.append((math.cos(a) * 8.6 * r, math.sin(a) * 6.4 * r))
    for i in range(7):   # vết nứt toả ra ngoài ụ
        a = i / 7 * math.tau + 0.3
        p0 = (math.cos(a) * 7.0, math.sin(a) * 5.2)
        p1 = (math.cos(a + 0.12) * 11.0, math.sin(a + 0.12) * 8.4)
        p2 = (math.cos(a - 0.1) * 13.4, math.sin(a - 0.1) * 10.2)
        H.net([p0, p1, p2], 0.8, 0.15)
    H.phan(vo, GO, vien=1.0)
    H.gach(vo, khoang=0.9, day=0.45, tu=0.35)
    nap = muot([(-4.6, -1.0), (-2.6, -3.6), (1.0, -4.0), (3.8, -2.4), (4.2, 0.6), (1.4, 2.2), (-2.4, 1.8)], 3, kin=True)
    H.phan(nap, GIAY_TOI, vien=0.7)
    for a_, b_, c_ in (((-3.6, -0.8), (-1.0, -0.2), (0.2, -3.2)), ((-1.0, -0.2), (1.6, 1.2), (3.4, -0.6)), ((-1.0, -0.2), (-1.6, 1.6), (-0.6, 2.0))):
        H.net([a_, b_, c_], 0.55, 0.2)
    for x, y, r in ((-11.0, -2.0, 0.9), (10.6, 3.0, 0.8), (-8.0, 7.4, 0.6), (11.4, -3.6, 0.6), (2.0, -8.6, 0.7)):
        H.khoi(tron(x, y, r, r * 0.8, n=8))
    for s in (-1, 1):
        H.net(muot([(5.0, s * 1.6), (9.0, s * 3.8), (13.0, s * 6.4)], 3), 1.0, 0.3)


RT_DAU_TI = 1.4       # đầu vẽ to thêm (03: đầu 24 vs đốt 14 — đầu phải đọc ra "cái đầu" ở 33%, như Thuồng Luồng ti_dau)
RT_U_TI = 1.7         # ụ đất to thêm: đọc ra "nó đang ở đây" khi chui


def sinh_ret_tinh():
    def P(fn):
        return lambda H: fn(_Ti(H, RT_TI))
    def PD(fn, ti):
        return lambda H: fn(_Ti(H, RT_TI * ti))
    manh = [("dau_ngam", PD(lambda H: rt_dau(H, 0.0), RT_DAU_TI), True), ("dau_ha", PD(lambda H: rt_dau(H, 1.0), RT_DAU_TI), True),
            ("dot_a", P(lambda H: rt_dot(H, 0)), True), ("dot_b", P(lambda H: rt_dot(H, 1)), True),
            ("dot_bao", P(lambda H: rt_dot(H, 0, bao=True)), True), ("duoi", P(rt_duoi), True), ("u_dat", PD(rt_u_dat, RT_U_TI), False)]
    return _to_xoay("trum/ret_tinh.png", manh, K, bi_danh={"dot": "dot_a"}, kieu_than="ret", ti_hinh=RT_TI, ti_dau=RT_DAU_TI,
                    ban_kinh_goi_y={"dau": 12, "dot": 7}, khoang_dot_goi_y={"dau_dot": 14, "dot_dot": 11}, so_dot=11,
                    khung_dau_logic=[24, 24], khung_dot_logic=[14, 14],
                    chan={"manh": ["dot_a", "dot_b"], "buoc_px": 6.0}, nhay={"manh": "dot_bao", "hz": 8},
                    tu_the={"bo": "dau_ngam", "nghi": "dau_ngam", "ngang": "dau_ha", "chui": "u_dat"}, lan="dat",
                    mau_hat=["muc", "son"], mau_hat_hex=[MUC, SON],
                    ghi_chu=("Rết Tinh (03 §5.2). VIEW (ChainView, kieu_than 'ret'): chuỗi như Thuồng Luồng — mỗi mảnh xoay theo vector tới mảnh "
                             "trước, lật dọc khi sang trái; vẽ đuôi → đốt → đầu. Đầu: AI `head_up` hoặc `hinh` 'ngang' hoặc anim windup/attack → "
                             "dau_ha, còn lại dau_ngam (tu_the). Đốt i: chan.manh[(int(quãng vết tới đốt / buoc_px) + i) % 2] — chân bước theo "
                             "quãng bò, đứng yên thì không đổi. Đốt trong AI `flash_parts`: xen dot_bao / thường ở nhay.hz (nháy 3 đốt cuối 0,5 s "
                             "trước lần rẽ). Đốt cuối = duoi. `submerged` (mọi đốt enabled 0): KHÔNG vẽ bóng nước / sóng (lan = 'dat') — vẽ u_dat "
                             "phẳng ở enemy.pos (vết nứt chạy), hạt bụi đất thay bọt; trồi: nổ bụi đất. Hình to ti_hinh lần; hitbox lõi giữ."))


class _Ti:
    """Bọc Hinh: phóng toạ độ theo ti, giữ bề rộng nét."""

    def __init__(self, H, ti):
        self.H, self.ti = H, ti

    def _p(self, pts):
        return [(x * self.ti, y * self.ti) for x, y in pts]

    def phan(self, pts, mau=None, vien=None, muot_n=0):
        self.H.phan(self._p(pts), mau, vien, muot_n)

    def nen(self, pts, mau, muot_n=0):
        self.H.nen(self._p(pts), mau, muot_n)

    def khoi(self, pts, muot_n=0):
        self.H.khoi(self._p(pts), muot_n)

    def net(self, pts, w0, w1=None, wfn=None, muot_n=0):
        self.H.net(self._p(pts), w0, w1, wfn, muot_n)

    def khac(self, pts, w0, w1=None, wfn=None, muot_n=0, het=False):
        self.H.khac(self._p(pts), w0, w1, wfn, muot_n, het)

    def khac_poly(self, pts, het=False):
        self.H.khac_poly(self._p(pts), het)

    def sang_poly(self, pts, mau=TRANG):
        self.H.sang_poly(self._p(pts), mau)

    def nhu(self, pts, muot_n=0, hat=1.0):
        self.H.nhu(self._p(pts), muot_n, hat)

    def gach(self, vung, *a, **kw):
        self.H.gach(self._p(vung), *a, **kw)



# ================================================================ Mộc Tinh

# Toạ độ mảnh thân: gốc (0, 0) = tâm hitbox (hb 34); thân cây đứng, mặt quỷ ở (0, −2), tán từ y −16 lên −70, rễ xuống y +44. THÂN CÂY và
# MẶT nằm đúng một chỗ ở mọi tư thế (chỉ tán, rễ, mắt, miệng đổi) → lớp `giap_vo` (vỏ nứt khi phá giáp) chồng khít lên mọi tư thế.
MT_TAN = [(-36.0, -30.0, 15.0), (-22.0, -48.0, 16.0), (0.0, -56.0, 17.0), (22.0, -48.0, 16.0), (37.0, -30.0, 15.0), (-12.0, -36.0, 14.0),
          (13.0, -36.0, 14.0), (-47.0, -14.0, 10.0), (47.0, -14.0, 10.0), (0.0, -40.0, 14.0)]
MT_THAN = [(-23.0, 32.0), (-19.0, 18.0), (-16.0, 2.0), (-17.0, -12.0), (-26.0, -24.0), (-14.0, -22.0), (-6.0, -28.0), (6.0, -28.0), (14.0, -22.0),
           (27.0, -25.0), (17.0, -12.0), (16.0, 2.0), (19.0, 18.0), (24.0, 32.0), (0.0, 34.0)]


def _thuy(seed):
    import random
    return random.Random(seed)


def _tan(H, lech=0.0, rung=False, rui=0.0):
    """Tán cổ thụ: cụm thuỳ mực mép răng lá (khắc lá chữ V giấy), bản rêu in lệch ở nửa dưới-phải thuỳ, dây leo thõng."""
    rnd = _thuy(11)
    for i, (x, y, r) in enumerate(MT_TAN):
        dx = (lech * (1 if i % 2 else -1)) if rung else 0.0
        dy = rui * (0.6 + 0.4 * (i % 3) / 2)
        cx, cy = x + dx, y + dy
        vo = []
        for j in range(20):
            a = j / 20 * math.tau
            rr = r * (1.0 + (0.12 if j % 2 else -0.04) + 0.06 * (rnd.random() - 0.5))
            vo.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.86))
        H.khoi(vo)
    # bản rêu: mỗi thuỳ in rêu lệch lên trên-trái (thu 78%) — chừa vành mực dưới-phải làm bóng khối; lá khắc chữ V giấy
    for i, (x, y, r) in enumerate(MT_TAN):
        dx = (lech * (1 if i % 2 else -1)) if rung else 0.0
        dy = rui * (0.6 + 0.4 * (i % 3) / 2)
        cx, cy = x + dx - r * 0.12, y + dy - r * 0.14
        vo = []
        for j in range(20):
            a = j / 20 * math.tau
            rr = r * 0.78 * (1.0 + (0.12 if j % 2 else -0.04))
            vo.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.86))
        H.phan(vo, REU, vien=0.0)
        H.gach(vo, khoang=1.1, day=0.45, tu=0.62)
        for j in range(5):
            a = rnd.random() * math.tau
            rr = r * (0.2 + 0.45 * rnd.random())
            px, py = cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.8
            H.khac([(px - 1.5, py - 1.0), (px, py + 0.5), (px + 1.5, py - 1.0)], 0.55, 0.3, het=True)
    # dây leo thõng
    for x, L in ((-30.0, 18.0), (-8.0, 12.0), (26.0, 16.0), (41.0, 10.0)):
        y0 = -20.0 + rui
        S = muot([(x, y0), (x + 1.4, y0 + L * 0.5), (x - 0.8, y0 + L)], 3)
        H.net(S, 0.9, 0.4)
        for t in (0.4, 0.75):
            p = S[int(t * (len(S) - 1))]
            H.phan([(p[0], p[1]), (p[0] + 2.2, p[1] + 0.6), (p[0] + 0.6, p[1] + 1.8)], REU, vien=0.4)


def _re_dat(H, kieu="dung", nhip=0):
    """Rễ: dung = bám đất toả 6 nhánh + ụ đất; nho = rễ bật khỏi đất, đất văng (nhip 0/1); chay = 4 chân rễ bước (nhip 0/1)."""
    if kieu == "dung":
        H.phan(muot([(-40.0, 40.0), (-26.0, 33.0), (0.0, 31.0), (26.0, 33.0), (40.0, 40.0), (0.0, 44.0)], 3, kin=True), GO, vien=0.9)
        H.gach(muot([(-40.0, 40.0), (-26.0, 33.0), (0.0, 31.0), (26.0, 33.0), (40.0, 40.0), (0.0, 44.0)], 3, kin=True), khoang=1.0, day=0.5, tu=0.0)
        re = [[(-14.0, 30.0), (-30.0, 36.0), (-46.0, 42.0)], [(-8.0, 32.0), (-16.0, 40.0), (-24.0, 46.0)], [(-2.0, 33.0), (2.0, 42.0), (0.0, 48.0)],
              [(8.0, 32.0), (18.0, 40.0), (28.0, 45.0)], [(14.0, 30.0), (32.0, 35.0), (48.0, 40.0)], [(-18.0, 26.0), (-34.0, 28.0), (-44.0, 33.0)]]
    elif kieu == "nho":
        u = 4.0 + nhip * 4.0
        re = [[(-14.0, 30.0), (-28.0, 30.0 - u), (-40.0, 24.0 - u * 1.5)], [(-8.0, 32.0), (-18.0, 42.0 - u * 0.3), (-28.0, 40.0 - u)],
              [(-2.0, 33.0), (-2.0, 44.0), (4.0, 50.0 - u * 0.4)], [(8.0, 32.0), (20.0, 40.0 - u * 0.3), (30.0, 38.0 - u)],
              [(14.0, 30.0), (30.0, 29.0 - u), (42.0, 22.0 - u * 1.5)]]
        for x, y, r in ((-44.0, 30.0 - u * 2.0, 2.2), (40.0, 26.0 - u * 2.2, 1.8), (-30.0, 18.0 - u * 2.4, 1.4), (26.0, 14.0 - u * 2.6, 1.6),
                        (0.0, 52.0, 2.0), (-16.0, 50.0, 1.4), (16.0, 49.0, 1.6)):
            H.phan(tron(x, y, r, r * 0.8, n=10, goc=x), GO, vien=0.7)
    else:
        s = 1.0 if nhip == 0 else -1.0
        re = [[(-12.0, 30.0), (-20.0, 38.0 - s * 3.0), (-22.0 - s * 5.0, 48.0)], [(-4.0, 32.0), (-8.0, 40.0 + s * 2.0), (-8.0 + s * 4.0, 49.0)],
              [(4.0, 32.0), (8.0, 40.0 - s * 2.0), (8.0 - s * 4.0, 49.0)], [(12.0, 30.0), (20.0, 38.0 + s * 3.0), (22.0 + s * 5.0, 48.0)]]
    for i, r in enumerate(re):
        S = muot(r, 4)
        H.phan(net_poly(S, 8.0, 1.6), GO, vien=0.95)
        H.khac(S[1:-3], 0.45, 0.2, het=True)
        if kieu != "dung":
            e = S[-1]
            for a in (-0.6, 0.6):
                H.net([e, (e[0] + math.cos(math.pi / 2 + a) * 3.0, e[1] + math.sin(math.pi / 2 + a) * 3.0)], 0.8, 0.15)


def _than_cay(H):
    """Thân cổ thụ gỗ: mảng vỏ (giáp) nét nứt mực, sáng trên-trái gỗ sáng, gạch bóng phải."""
    than = muot(MT_THAN, 3, kin=True)
    H.phan(than, GO, vien=1.2)
    # vỏ sáng mặt trái (bản gỗ sáng in mỏng)
    H.nen(muot([(-19.0, 26.0), (-16.0, 6.0), (-15.0, -10.0), (-10.0, -20.0), (-8.0, -10.0), (-10.0, 8.0), (-12.0, 26.0)], 3, kin=True), GO_SANG)
    # mảng vỏ: nứt dọc gợn + nứt ngang ngắn (đọc là "giáp")
    for x0, ds in ((-14.0, 1.0), (-6.0, -1.0), (5.0, 1.0), (13.0, -1.0)):
        S = muot([(x0, 30.0), (x0 + ds * 1.6, 18.0), (x0 - ds * 1.2, 8.0), (x0 + ds * 1.0, -6.0), (x0 * 1.1, -18.0)], 4)
        H.net(S, 0.9, 0.5)
    for x, y in ((-10.0, 22.0), (0.0, 26.0), (9.0, 20.0), (-10.0, -12.0), (10.0, -14.0), (-1.0, 18.0)):
        H.net([(x - 3.0, y), (x + 3.0, y + 0.6)], 0.7, 0.4)
    H.gach(than, khoang=1.1, day=0.45, tu=0.62)
    # mắt gỗ (u bướu) trên thân
    for x, y, r in ((-13.0, 14.0, 2.4), (12.0, 22.0, 2.0)):
        c = tron(x, y, r, r * 1.3, n=14)
        H.net(c + [c[0]], 0.5)
        H.khoi(tron(x, y, r * 0.35, r * 0.5, n=8))


def _mat_quy(H, kieu="mo", gam=False, choang=False):
    """Mặt quỷ trên vỏ: hốc mắt mực, mắt son khắc chừa trắng (mo) / nheo (nheo); mày bướu gỗ; miệng hốc nứt răng dằm giấy."""
    for s in (-1, 1):
        ex, ey = s * 8.6, -4.0
        # mày bướu
        H.phan(muot([(ex - s * 7.0, ey - 5.4), (ex - s * 1.0, ey - 8.6), (ex + s * 6.4, ey - 6.6 + (2.0 if not choang else 0.0)), (ex + s * 5.0, ey - 4.4),
                     (ex - s * 5.6, ey - 3.6)], 3, kin=True), GO_SANG, vien=0.9)
        H.khoi(tron(ex, ey, 6.0, 4.6, n=18))
        if choang:
            H.phan(tron(ex, ey, 4.4, 3.0, n=14), GO, vien=0.0)
            H.net(cung(ex, ey - 1.6, 3.4, math.radians(20), math.radians(160), 10), 0.9, 0.9)
            continue
        if kieu == "nheo":
            H.khac_poly(tron(ex, ey + 1.0, 4.6, 1.8, n=14), het=True)
            H.phan(tron(ex + s * 0.4, ey + 1.0, 2.6, 1.3, n=12), SON, vien=0.0)
            H.khoi(tron(ex + s * 0.6, ey + 1.0, 0.9, 0.9, n=8))
        else:
            H.khac_poly(tron(ex, ey, 4.4, 3.6, n=16), het=True)
            mat_son(H, ex + s * 0.4, ey + 0.2, 2.9 if not gam else 3.2)
    # sống mũi gỗ
    H.phan([(-1.6, -6.0), (1.6, -6.0), (2.6, 3.6), (-2.6, 3.6)], GO_SANG, vien=0.7)
    # miệng
    mo = 7.0 if gam else (6.0 if choang else 4.0)
    mieng = muot([(-11.0, 8.0), (-5.0, 6.6), (0.0, 7.4), (5.0, 6.6), (11.0, 8.0), (8.0, 8.0 + mo), (0.0, 9.4 + mo), (-8.0, 8.0 + mo)], 3, kin=True)
    H.khoi(mieng)
    if gam:
        H.phan(muot([(-7.0, 10.0), (0.0, 9.0), (7.0, 10.0), (4.0, 7.0 + mo), (-4.0, 7.0 + mo)], 3, kin=True), SON, vien=0.0)
    for i in range(6):
        x = -9.0 + i * 3.6
        H.sang_poly([(x, 7.6 + abs(x) * 0.05), (x + 2.0, 7.4 + abs(x) * 0.05), (x + 1.0, 10.2 + (1.0 if gam else 0.0))], GIAY_TOI)
    for i in range(4):
        x = -6.0 + i * 4.0
        H.sang_poly([(x, 8.0 + mo + 1.0), (x + 2.0, 8.0 + mo + 1.0), (x + 1.0, 8.0 + mo - 1.6)], GIAY_TOI)


def mt_than(H, tu_the="dung_a"):
    rung = tu_the == "rung"
    gam = tu_the in ("gam", "rung")
    choang = tu_the == "choang"
    rui = 4.0 if choang else 0.0
    if tu_the.startswith("nho"):
        _re_dat(H, "nho", 0 if tu_the.endswith("a") else 1)
    elif tu_the.startswith("chay"):
        _re_dat(H, "chay", 0 if tu_the.endswith("a") else 1)
    else:
        _re_dat(H, "dung")
    _tan(H, lech=3.0, rung=rung, rui=rui)
    _than_cay(H)
    _mat_quy(H, "nheo" if tu_the == "dung_b" else "mo", gam=gam, choang=choang)
    if rung:   # lá bứt khỏi tán (giấy viền mực) — tán rung 0,6 s báo trước mưa lá
        for x, y, a in ((-56.0, -40.0, 0.4), (-44.0, -64.0, -0.6), (-10.0, -76.0, 0.9), (20.0, -72.0, -0.3), (50.0, -58.0, 0.7), (60.0, -26.0, -0.9),
                        (-60.0, -12.0, 0.2)):
            la = [(x + math.cos(a) * 3.0, y + math.sin(a) * 3.0), (x + math.cos(a + 1.9) * 1.4, y + math.sin(a + 1.9) * 1.4),
                  (x - math.cos(a) * 3.0, y - math.sin(a) * 3.0), (x + math.cos(a - 1.9) * 1.4, y + math.sin(a - 1.9) * 1.4)]
            H.phan(la, TRANG, vien=0.6)
            H.net([la[0], la[2]], 0.3)
    if choang:   # nhựa son ứa ở khoé mắt
        for s in (-1, 1):
            H.phan(muot([(s * 11.0, -1.0), (s * 11.8, 3.0), (s * 11.0, 5.6), (s * 10.2, 3.0)], 2, kin=True), SON, vien=0.5)


def mt_giap_vo(H):
    """Lớp phá giáp (chồng lên thân ở mọi tư thế, 6 s): vỏ TOÁC dọc thành khe hình thoi răng cưa lộ lõi gỗ giấy ố, mép mực dày, nhựa son
    ứa chảy xuống — tránh mắt / miệng để mặt quỷ vẫn đọc được."""
    rnd = _thuy(23)
    for (x, y, L, w) in ((-14.0, 22.0, 9.0, 2.6), (13.0, 20.0, 10.0, 2.8), (-1.0, -20.0, 6.0, 2.2), (15.0, -9.0, 6.0, 1.8),
                         (-15.5, -9.0, 6.0, 1.8), (2.0, 26.0, 6.0, 2.0)):
        L_, R_ = [], []
        n = 9
        for j in range(n + 1):
            t = j / n
            yy = y - L + 2 * L * t
            ww = w * math.sin(math.pi * t) * (0.75 + 0.5 * rnd.random())
            jit = 0.6 * (rnd.random() - 0.5)
            L_.append((x - ww + jit, yy))
            R_.append((x + ww + jit, yy))
        khe = L_ + R_[::-1]
        H.phan(khe, GIAY_TOI, vien=1.3)
        H.net([(x, y - L * 0.6), (x + 0.3, y + L * 0.5)], 0.45, 0.2)
        H.phan(muot([(x - 0.9, y + L * 0.7), (x + 0.9, y + L * 0.7), (x + 0.5, y + L + 2.4), (x - 0.3, y + L + 3.0)], 2, kin=True), SON, vien=0.45)
    for S in ([(-18.0, 30.0), (-15.0, 14.0)], [(18.0, 30.0), (16.0, 12.0)], [(-6.0, -24.0), (-2.0, -13.0)]):
        H.net(muot(S, 2), 1.1, 0.3)


def mt_canh(H, j):
    """Đốt cành tay j (1 sát thân … 4 ngọn): khúc gỗ, +x hướng về THÂN (vector tới đốt cha); mắt gỗ, chồi lá rêu; ngọn = vuốt cành 4 ngón."""
    r0 = 6.2 - j * 0.7
    r1 = r0 - 0.7
    S = [(9.0, 0.0), (0.0, 0.6 if j % 2 else -0.6), (-9.0, 0.0)]
    H.phan(tron(9.0, 0.0, r0, n=14), GO, vien=1.0)
    H.phan(net_poly(S, r0 * 2, r1 * 2), GO, vien=1.0)
    H.nen(net_poly([(8.0, -r0 * 0.45), (-8.0, -r1 * 0.45)], r0 * 0.6, r1 * 0.5), GO_SANG)
    for x in (5.0, -3.0):
        H.net([(x, -r0 * 0.8), (x - 2.0, -r0 * 0.1), (x - 1.0, r0 * 0.7)], 0.55, 0.3)
    H.gach(net_poly(S, r0 * 2, r1 * 2), khoang=1.0, day=0.42, tu=0.6)
    # chồi / cành con
    H.phan(net_poly([(-2.0, -r1 * 0.8), (-6.0, -r1 - 4.0)], 2.0, 0.6), GO, vien=0.7)
    H.phan([(-6.0, -r1 - 4.0), (-9.6, -r1 - 6.4), (-6.6, -r1 - 7.6), (-4.6, -r1 - 5.4)], REU, vien=0.55)
    if j == 4:   # ngọn: bàn vuốt cành 4 ngón quặp
        for a, L in ((-0.7, 9.0), (-0.25, 11.0), (0.2, 10.0), (0.65, 8.0)):
            ca, sa = math.cos(math.pi + a), math.sin(math.pi + a)
            p0 = (-8.0, 0.0)
            p1 = (p0[0] + ca * L * 0.6, p0[1] + sa * L * 0.6)
            p2 = (p0[0] + ca * L + sa * 2.0, p0[1] + sa * L - ca * 2.0 * (1 if a > 0 else -1) * 0.0)
            H.phan(net_poly(muot([p0, p1, p2], 3), 3.4, 0.4), GO, vien=0.8)
            H.khoi(tron(p2[0], p2[1], 0.7, n=6))
        for x, y in ((-14.0, -8.0), (-12.0, 8.0)):
            H.phan([(x, y), (x - 3.4, y - 1.6), (x - 2.2, y + 1.6)], REU, vien=0.5)


def mt_re(H, buoc):
    """Rễ trồi (đòn A, vệt rễ pha 3) — gốc (0, 0) = chân ở mặt đất; buoc 0 = nứt + chóp; 1 = trồi nửa; 2 = trồi hẳn, đất văng."""
    cao = (3.0, 8.0, 14.0)[buoc]
    H.phan(muot([(-8.0, 0.6), (-4.0, -1.6), (4.0, -1.6), (8.0, 0.6), (0.0, 1.8)], 2, kin=True), GO, vien=0.8)
    H.net([(-6.0, 0.4), (-2.0, -0.6), (1.0, 0.4), (5.0, -0.4)], 0.5, 0.2)
    for x, h, g in ((-3.0, cao * 0.7, -0.35), (0.6, cao, 0.05), (3.6, cao * 0.6, 0.4)):
        S = muot([(x - 0.6, -0.8), (x + math.sin(g) * h * 0.5, -h * 0.55), (x + math.sin(g) * h, -h)], 3)
        H.phan(net_poly(S, 3.6 if buoc else 2.4, 0.3), GO, vien=0.8)
        if buoc:
            H.khac(S[1:-2], 0.32, 0.12, het=True)
    if buoc == 2:
        for x, y, r in ((-8.0, -6.0, 0.9), (7.0, -9.0, 0.8), (-5.0, -12.0, 0.6), (9.0, -3.0, 0.6)):
            H.khoi(tron(x, y, r, r * 0.8, n=8))


def mt_manh_vo(H, i):
    """Mảnh vỏ cây văng ra lúc phá giáp: tấm vỏ gỗ cong, mặt trong lõi giấy."""
    rnd = _thuy(40 + i)
    vo = []
    for j in range(7):
        a = j / 7 * math.tau
        rr = 1.0 + 0.4 * (rnd.random() - 0.5)
        vo.append((math.cos(a) * 5.0 * rr, math.sin(a) * 3.4 * rr))
    H.phan(vo, GO, vien=0.8)
    H.nen(muot([(-2.0, -0.4), (2.4, -1.0), (1.6, 1.4)], 2, kin=True), GIAY_TOI)
    H.net([(-3.0, 0.6), (3.0, -0.6)], 0.4)


MT_K = K


def sinh_moc_tinh():
    tu = ["dung_a", "dung_b", "rung", "gam", "nho_a", "nho_b", "chay_a", "chay_b", "choang"]
    manh = [(f"than_{t}", (lambda t: lambda H: mt_than(H, t))(t), False) for t in tu]
    manh += [("giap_vo", mt_giap_vo, False)]
    manh += [(f"canh_{j}", (lambda j: lambda H: mt_canh(H, j))(j), True) for j in (1, 2, 3, 4)]
    manh += [(f"re_{b}", (lambda b: lambda H: mt_re(H, b))(b), False) for b in (0, 1, 2)]
    manh += [(f"manh_vo_{i}", (lambda i: lambda H: mt_manh_vo(H, i))(i), False) for i in (0, 1, 2)]
    return _to_xoay("trum/moc_tinh.png", manh, MT_K, bi_danh={"dau_ngam": "than_dung_a"}, kieu_than="cay", than_khong_xoay=True,
                    khung_than_logic=[96, 96], khung_dot_logic=[16, 16], so_canh=2, so_dot_canh=4,
                    tu_the={"dung": ["than_dung_a", "than_dung_a", "than_dung_a", "than_dung_b"], "rung_tan": "than_rung", "quet": "than_gam",
                            "nho_goc": ["than_nho_a", "than_nho_b"], "chay": ["than_chay_a", "than_chay_b"], "choang": "than_choang",
                            "bo_chay": ["than_chay_a", "than_chay_b"], "gam": "than_gam"},
                    fps_than=4, canh_manh={"1": "canh_1", "2": "canh_2", "3": "canh_3", "4": "canh_4"}, giap_vo="giap_vo",
                    re={"khung": ["re_0", "re_1", "re_2"], "khung_logic": [16, 16]}, manh_vo=["manh_vo_0", "manh_vo_1", "manh_vo_2"],
                    mau_hat=["go", "reu"], mau_hat_hex=[GO, REU],
                    ghi_chu=("Mộc Tinh (03 §5.3). VIEW (ChainView, kieu_than 'cay'): THÂN không xoay, không lật (mặt nhìn thẳng) — vẽ ở mảnh chính, "
                             "gốc = tam (tâm hitbox hb 34). Tư thế = AI `hinh` (dung | rung_tan | quet | nho_goc | chay | choang | bo_chay) → tu_the "
                             "(mảng = chạy fps_than; dung: 4 khung ⇒ chớp mắt nheo 1/4 thời gian); Choáng (is_stunned) → choang. `armour_broken(world)` → "
                             "vẽ thêm giap_vo chồng khít lên thân (cùng tam) + lúc vừa phá giáp văng manh_vo_*. Cành: mảnh `canh_<trai|phai>_<j>` "
                             "(role 'canh'), đốt j xoay theo vector tới cha (j = 1 → thân, còn lại canh_<bên>_<j − 1>), +x của mảnh hướng VỀ cha, lật dọc "
                             "khi sang trái; mảnh canh_manh[j]. Vẽ: cành (j 4 → 1) → thân → giap_vo. Rễ trồi (đòn A dọc vạch, vệt gai pha 3 ở "
                             "root_cells): re.khung[0..2] phẳng, gốc = chân mặt đất (tam), mỗi 16 logic một rễ; 0 = báo / nứt, 2 = trồi hẳn."))



# ================================================================ Trống đồng trên giá (vat_the/trong_dong.png) + dùi (nhan_vat/dui_trong.png)

TD_TI = 1.35          # 16 × 24 logic (06 §3.5) vẽ to 1,35 lần — đọc được "trống đồng" ở 33%; ô T vẫn 1 ô chặn đi
TD_W, TD_H = 200, 184


def _sao(n, r1, r2, cx, cy, ry=1.0, goc=-math.pi / 2):
    return [(cx + math.cos(goc + i * math.pi / n) * (r1 if i % 2 == 0 else r2), cy + math.sin(goc + i * math.pi / n) * (r1 if i % 2 == 0 else r2) * ry)
            for i in range(2 * n)]


def trong_dong(H, kieu="tat"):
    """Trống đồng Đông Sơn đặt trên giá gỗ chữ A (03 §1.4: đồ thờ trên giá, đánh bằng dùi — không bao giờ ô sàn). Gốc (0, 0) = chân giá.
    Mặt trống nhìn chếch (elip): sao 12 cánh giữa, vòng tiếp tuyến, vành chim Lạc chấm; tang trống loe, băng hoa văn răng cưa.
    tat = đồng xỉn (gỗ sáng) chờ đánh; sang = đồng nghệ sáng + 2 vòng in đồng tâm quanh mặt (vòng in, KHÔNG đĩa quầng); rung = sáng +
    lệch + vạch rung; nghi = 10 s nghỉ sau phá giáp: đồng xỉn, mặt gạch mực dày (không đánh được)."""
    sang = kieu in ("sang", "rung")
    dong = NGHE if sang else GO_SANG
    lx = 0.9 if kieu == "rung" else 0.0
    # giá gỗ chữ A: 2 chân choãi + xà buộc mây son
    for s in (-1, 1):
        H.phan(net_poly([(s * 4.0, -15.0), (s * 9.6, 0.0)], 2.2, 2.6), GO, vien=0.8)
        H.phan(net_poly([(s * 4.6, -15.0), (s * 7.4, -2.0)], 1.6, 1.8), GO, vien=0.7)
    H.phan(net_poly([(-7.0, -5.0), (7.0, -5.0)], 1.6), GO, vien=0.7)   # xà nằm TRONG hai chân (không chìa ra — bài học torii 28/10)
    for s in (-1, 1):
        H.phan(tron(s * 6.4, -5.0, 1.0, 1.2, n=8), SON, vien=0.4)
    # tang trống
    cy = -17.0
    tang = muot([(-9.4 + lx, cy), (-8.0 + lx, cy + 4.6), (-8.8 + lx, cy + 8.6), (8.8 + lx, cy + 8.6), (8.0 + lx, cy + 4.6), (9.4 + lx, cy)], 2, kin=True)
    H.phan(tang, dong, vien=1.0)
    H.net([(-8.2 + lx, cy + 3.6), (8.2 + lx, cy + 3.6)], 0.5)
    for i in range(9):
        x = -7.2 + i * 1.8 + lx
        H.khac([(x, cy + 4.4), (x + 0.9, cy + 6.0), (x + 1.8, cy + 4.4)], 0.32, het=True)
    H.gach(tang, khoang=1.0, day=0.42, tu=0.55)
    # quai trống
    for s in (-1, 1):
        H.net(cung(s * 9.6 + lx, cy + 3.0, 1.6, math.radians(-90 if s > 0 else 90), math.radians(90 if s > 0 else 270), 8), 0.6)
    # mặt trống (elip chếch)
    rx, ry = 10.2, 4.4
    mat = tron(lx, cy, rx, ry, n=30)
    if kieu == "sang" or kieu == "rung":
        for r in ((1.24, 0.7), (1.46, 0.5)) if kieu == "sang" else ((1.2, 0.8), (1.4, 0.6), (1.6, 0.45)):
            c = tron(lx, cy, rx * r[0], ry * r[0], n=36)
            H.phan(net_poly(c + c[:2], r[1], r[1]), NGHE, vien=0.35)
    H.phan(mat, dong, vien=1.0)
    for r in (0.82, 0.58):
        c = tron(lx, cy, rx * r, ry * r, n=26)
        H.net(c + [c[0]], 0.35)
    for i in range(10):   # vành vòng tiếp tuyến
        a = i / 10 * math.tau
        H.khac(tron(lx + math.cos(a) * rx * 0.7, cy + math.sin(a) * ry * 0.7, 0.7, 0.32, n=8) + [tron(lx + math.cos(a) * rx * 0.7, cy + math.sin(a) * ry * 0.7, 0.7, 0.32, n=8)[0]],
               0.22, het=True)
    sao = _sao(12, 4.4, 1.6, lx, cy, ry=ry / rx)
    H.phan(sao, TRANG if sang else GIAY_TOI, vien=0.4)
    H.khoi(tron(lx, cy, 0.9, 0.4, n=10))
    if kieu == "nghi":
        H.gach(mat, khoang=0.7, day=0.5, tu=0.0)
        H.gach(tang, khoang=0.7, day=0.5, tu=0.0)
    if kieu == "rung":
        for s in (-1, 1):
            for j in range(2):
                H.net(cung(lx + s * (11.4 + j * 1.6), cy + 4.0, 2.6 + j * 1.2, math.radians(-50 if s > 0 else 130), math.radians(50 if s > 0 else 230), 8), 0.55, 0.55)


def dui_trong(H, cot):
    """Dùi trống: cán gỗ, đầu bọc vải son buộc mây. Gốc = chỗ nắm. cot 0 = giơ (đầu dùi sau đầu), 1 = gõ (chúc xuống trước)."""
    g = -2.4 if cot == 0 else 0.7
    ca, sa = math.cos(g), math.sin(g)

    def R(x, y):
        return (x * ca - y * sa, x * sa + y * ca)
    can = [R(-3.0, 0.0), R(12.0, 0.0)]
    H.phan(net_poly(can, 1.8, 1.5), GO_SANG, vien=0.8)
    dau = [R(x, y) for x, y in tron(14.4, 0.0, 3.0, 2.5, n=14)]
    H.phan(dau, SON, vien=0.9)
    H.net([R(12.2, -2.2), R(12.2, 2.2)], 0.5)
    H.sang_poly([R(13.6, -1.6), R(15.0, -1.8), R(14.2, -0.8)])


def sinh_trong_dong():
    import kg_khung as KK
    ks = []
    for i, kieu in enumerate(("tat", "sang", "rung", "nghi")):
        def ve(tr, kieu=kieu, i=i):
            H = Hinh(Bien_(TD_W / 2, TD_H - 14, K * TD_TI), 0.9, seed=70 + i)
            trong_dong(H, kieu)
            H.in_len(tr)
        a = KK.khung(TD_W, TD_H, ve, seed=71)
        assert not KK.cham_mep(a), f"trong_dong {kieu} chạm mép"
        ks.append(a)
    to = KK.to(ks, 4)
    rel = "vat_the/trong_dong.png"
    chung.luu(to, rel)
    tam_y = TD_H - 14 - round(17.0 * K * TD_TI)
    chung.dang_ky(rel, khung=[TD_W, TD_H], khung_px=[TD_W, TD_H], ti_le=KK.TI_LE, cot=4, hang=1, chan_px=[TD_W // 2, TD_H - 14],
                  mat_trong_px=[TD_W // 2, tam_y], hoat_canh={"tat": [0], "sang": [1], "rung": [2], "nghi": [3]}, ti_hinh=TD_TI,
                  ghi_chu=("Trống đồng trên giá (03 §1.4, §5.3; ô `T` = vật chặn đi, không chặn đạn — KHÔNG phải ô sàn). Đặt như vật thể: gốc = "
                           "chan_px ở đáy ô (WorldView._add_prop), scale ti_le. Khung theo MocTinhAI: drums_ready false (nghỉ 10 s sau phá giáp / "
                           "đang phá giáp) → nghi; drum_lit(i) → sang (vòng in đồng tâm quanh mặt, không quầng); swing_drum == i và swing_steps > 0 "
                           "(hoặc 0,25 s sau enemy_action danh_trong) → rung; còn lại tat. mat_trong_px = tâm mặt trống (bắn hạt / vòng sóng trống "
                           "khi đánh)."))
    return to


def sinh_dui_trong():
    import kg_khung as KK
    W = 160
    neo = [W // 2, W // 2]
    ks = []
    for cot in range(2):
        def ve(tr, cot=cot):
            H = Hinh(Bien_(neo[0], neo[1], K), 0.85, seed=80 + cot)
            dui_trong(H, cot)
            H.in_len(tr)
        a = KK.khung(W, W, ve, seed=81)
        assert not KK.cham_mep(a), "dui_trong chạm mép"
        ks.append(a)
    to = KK.to(ks, 2)
    rel = "nhan_vat/dui_trong.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, khung=[W, W], khung_px=[W, W], ti_le=KK.TI_LE, cot=2, hang=1, neo_cam=[neo, neo], cot_ten=["gio", "go"],
                  ghi_chu=("Dùi đánh trống đồng (06 §3.1): ghép lên tay Long Quân như nhan_vat/vu_khi_tay.png — neo_cam (px texture) trùng "
                           "neo_tay của khung 'ném' của Long Quân, lật ngang cùng nhân vật. Vung 0,15 s (MocTinhAI.swing_steps): nửa đầu 'gio', "
                           "nửa sau 'go'; trong lúc vung giấu vũ khí cầm tay."))
    return to


def Bien_(cx, cy, k):
    from kg_khac import Bien
    return Bien(cx, cy, k)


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
    out = [("trum/ret_tinh.png", sinh_ret_tinh(), 1), ("trum/moc_tinh.png", sinh_moc_tinh(), 1),
           ("vat_the/trong_dong.png", sinh_trong_dong(), 1), ("nhan_vat/dui_trong.png", sinh_dui_trong(), 1)]
    for rel, _, _ in out:
        giu_cach_dan_to(rel)
    return out


if __name__ == "__main__":
    import sys
    chi = sys.argv[1] if len(sys.argv) > 1 else ""
    if chi == "":
        sinh()
    if chi == "ret":
        sinh_ret_tinh()
        giu_cach_dan_to("trum/ret_tinh.png")
    if chi == "moc":
        sinh_moc_tinh()
        giu_cach_dan_to("trum/moc_tinh.png")
    if chi == "trong":
        sinh_trong_dong()
        sinh_dui_trong()
    chung.ghi_khung_json()
