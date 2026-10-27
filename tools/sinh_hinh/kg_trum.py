#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Thân chuỗi đốt HD (luồng D): trùm phụ Thuồng Luồng → trum/thuong_luong.png, rồng nước Hóa Rồng → nhan_vat/rong_nuoc.png.

Theo mã mẫu `bao-cao/phong-cach/khac-go-muc/sinh/trum.py`. Luật (HUONG §9): nướng TỪNG MẢNH (đầu, đốt, đuôi) rồi view ghép theo
hệ `Chain` (07 §8). Mỗi mảnh 16 hướng xoay sẵn (cột i = i × 22,5°, 0 = sang phải, tăng theo chiều kim đồng hồ màn hình; hướng = vector
từ mảnh tới mảnh phía trước); ô của hướng i = (x + (i % cot) × w, y + (i / cot) × h) — mỗi mảnh tự chọn `cot` để tờ ≤ 2048 (HUONG §11).
Gạch bóng tính trên màn nên ánh sáng luôn từ trên-trái.

Thuồng Luồng (03 §3.2, assets/data/trum/thuong_luong.json của B): đen bóng vảy đục, vây son gai mực, nanh giấy, râu dài; hb đầu 9 / đốt 6 / đuôi 5,
khoảng đầu–đốt 12, đốt–đốt 9. Chơi thử lượt 1 (19/10): "không có đầu, thân mảnh, thành chấm ở 33%" → đầu + mào vẽ 1,9 lần hitbox, mắt KHẮC
CHỪA TRẮNG (vòng giấy đục quanh mắt son), hàm dưới SON; thân ống mực dày ~19 logic (≈ 1,2 ô; kể vây ≈ 1,5 ô). Hướng sang trái vẽ LẬT
(vây lưng luôn ở trên).

Rồng nước Hóa Rồng (02 §3, mockup_trum, bang_nhan_vat "Hóa Rồng 4 đốt"): chơi thử lượt 1 "rồng thẳng, vây cá rô, nhỏ — như con cá" →
vẽ lại theo mockup: MỘT thân rồng liền dài ~108 logic (≈ 6,8 ô, đầu sừng + râu + bờm nghệ, mắt khắc chừa trắng, thân chàm vảy giấy, gai nghệ
ở lưng khúc cong, đuôi vây nghệ chẻ) có ĐƯỜNG CONG CHỮ S NƯỚNG SẴN, rồi cắt thành 4 mảnh đúng 4 đốt của lõi (khoảng RG_G = 10 =
assets/data/nguoi_choi.json hoa_rong_khoang_dot). Khi chuỗi thẳng, 4 mảnh ghép lại đúng thân chữ S; khi lái, chữ S uốn thêm theo vết. Vì chữ S nướng
sẵn, mảnh THÂN và ĐUÔI KHÔNG LẬT (lật làm đứt đường cong giữa hai mảnh lệch hướng trái/phải) — trang trí thân đối xứng qua sống (gai ở
lưng khúc cong cả hai phía, dải vảy bụng giấy ở giữa) nên quay 180° vẫn đúng; chỉ mảnh ĐẦU lật (cổ thẳng, đối xứng). Hitbox lõi giữ nguyên
(bán kính chạm 14 quanh 4 đốt); phần đuôi dài là hình. Tờ in ở RG_K px/logic (ti_le = 1 / RG_K) để vừa 2048².
"""
from __future__ import annotations

import itertools
import math

import chung
import kg_khung as KK
from kg_hinh import Hinh, mat_son
from kg_khac import Bien, K, cung, muot, net_poly, tron, xoan
from kg_mau import CHAM_SANG, GIAY, MUC, NGHE, NGHE_NHAT, SON, TRANG

PAD = 6
TRAN_TO = 2048          # HUONG §11: cạnh tờ tối đa
COT_THU = (4, 8, 16, 3, 5, 6, 2)


def _xoay16(fn, S, seed=0, k=K, lat_ok=True):
    """16 khung S × S px: fn(H) vẽ mảnh trong toạ độ cục bộ (logic, +x = phía trước, tâm mảnh ở gốc), k px/logic.
    lat_ok: hướng sang trái vẽ lật (vây lưng ở trên); False = chỉ xoay (mảnh có đường cong nướng sẵn phải liền với mảnh bên cạnh).
    S = cỡ tối thiểu; nếu hình chạm mép ở hướng nào thì nới S thêm 16 px rồi vẽ lại (mọi hướng cùng cỡ). Trả (16 khung, S)."""
    while True:
        t = _xoay16_thu(fn, S, seed, k, lat_ok)
        if t is not None:
            return t, S
        S += 16


def _xoay16_thu(fn, S, seed, k, lat_ok):
    ks = []
    for i in range(16):
        th = KK.huong16(i)
        lat = lat_ok and math.cos(th) < -1e-6

        def ve(tr, th=th, lat=lat):
            T = Bien(S / 2, S / 2, k, lat=lat, goc=(th - math.pi) if lat else th)
            H = Hinh(T, 0.9, seed=seed + i)
            fn(H)
            H.in_len(tr)
        a = KK.khung(S, S, ve, seed=seed + 101)
        if KK.cham_mep(a):
            return None
        ks.append(a)
    return ks


def _ban_kinh(fn, lat_ok=True) -> float:
    """Bán kính bao (logic) lớn nhất của mảnh qua 16 hướng — để ước cỡ khung trước khi vẽ (chọn px/logic cho tờ vừa 2048²)."""
    R = 0.0
    for i in range(16):
        th = KK.huong16(i)
        lat = lat_ok and math.cos(th) < -1e-6
        H = Hinh(Bien(0, 0, 1.0, lat=lat, goc=(th - math.pi) if lat else th), 0.9)
        fn(H)
        for x, y in H.diem():
            R = max(R, math.hypot(x, y))
    return R + 1.6           # viền mực + rung mép


def _co_khung(R: float, k: float) -> int:
    pad = k * 3 + 8 + 4
    return int(math.ceil((2 * R * k + pad) / 16.0) * 16)


def _xep(cac_o: list[tuple[str, int]], tran: int = TRAN_TO):
    """Xếp các mảnh (tên, cỡ ô S) — mỗi mảnh là khối cot × ceil(16 / cot) ô — vào tờ ≤ tran × tran: thử mọi bộ `cot` (COT_THU),
    đặt kiểu dưới-trái (điểm ứng viên = góc các khối đã đặt). Trả (cạnh lớn nhất, {tên: (x, y, cot, hang)}) hoặc (None, None)."""
    tot = (None, None)
    for cots in itertools.product(COT_THU, repeat=len(cac_o)):
        khoi = []
        for (ten, S), c in zip(cac_o, cots):
            h = (16 + c - 1) // c
            khoi.append((ten, c * S, h * S, c, h))
        khoi.sort(key=lambda b: (-b[2], -b[1]))
        dat: list[tuple[int, int, int, int]] = []
        vi_tri = {}
        ok = True
        for ten, w, h, c, hh in khoi:
            ung = sorted({(0, 0)} | {(x + ww, y) for x, y, ww, _ in dat} | {(x, y + h2) for x, y, _, h2 in dat}, key=lambda p: (p[1], p[0]))
            chon = None
            for x, y in ung:
                if x + w > tran or y + h > tran:
                    continue
                if any(x < x2 + w2 and x2 < x + w and y < y2 + h2 and y2 < y + h for x2, y2, w2, h2 in dat):
                    continue
                chon = (x, y)
                break
            if chon is None:
                ok = False
                break
            dat.append((chon[0], chon[1], w, h))
            vi_tri[ten] = (chon[0], chon[1], c, hh)
        if not ok:
            continue
        canh = max(max(x + w for x, _, w, _ in dat), max(y + h for _, y, _, h in dat))
        if tot[0] is None or canh < tot[0]:
            tot = (canh, vi_tri)
    return tot


# ---------------------------------------------------------------- Thuồng Luồng

def tl_dau(H: Hinh, ha=0.0):
    """Đầu Thuồng Luồng (mã mẫu thuong_luong_dau, dời tâm về gốc): sọ dẹt mực, vây đầu son gai mực, hàm dưới viền son, nanh giấy,
    mắt son trong vòng giấy KHẮC CHỪA TRẮNG (đọc được ở 33%), râu dài."""
    ox, oy = -2.0, 0.6     # dời để tâm mảnh (tâm hitbox) ≈ giữa sọ

    def P(pts):
        return [(x + ox, y + oy) for x, y in pts]
    fin = [(-6, -6), (-8, -13), (-4, -11.5), (-2.5, -16), (0.5, -12), (3, -15), (4, -9), (2, -5)]
    H.phan(P(muot(fin, 2, kin=True)), SON)
    for x, y in ((-7, -12.5), (-2.5, -15.5), (2.8, -14.5)):
        H.net(P([(x * 0.4, -6), (x, y)]), 0.6, 0.25)
    ham = muot([(-3, 2), (6, 3 + ha * 3), (11, 4 + ha * 5), (10, 6.5 + ha * 5), (3, 7 + ha * 2), (-4, 5)], 3, kin=True)
    H.khoi(P(ham))
    # hàm dưới SON: dải son dày dọc hàm (lộ ra cả khi ngậm) — "vermilion jaw" (chơi thử lượt 1)
    H.phan(P(muot([(-2.0, 3.4), (5.5, 4.4 + ha * 3), (10.2, 5.2 + ha * 5), (9.6, 6.0 + ha * 5), (3.0, 6.2 + ha * 2), (-3.0, 4.8)], 3, kin=True)),
           SON, vien=0.0)
    H.phan(P([(0, 1.2), (11.5, -1.0), (10.5, 4 + ha * 4.6), (4, 3 + ha * 2)]), SON, vien=0.5)
    for i in range(4):
        x = 3.5 + i * 2.0
        H.sang_poly(P([(x, 0.6 - i * 0.4), (x + 1.1, 0.4 - i * 0.4), (x + 0.6, 3.2 - i * 0.2)]))
        H.sang_poly(P([(x, 4.4 + ha * (1.0 + i * 0.7)), (x + 1.1, 4.4 + ha * (1.0 + i * 0.7)), (x + 0.6, 2.0 + ha * (1.0 + i * 0.7))]))
    skull = muot([(-9, 0), (-7, -5.5), (0, -7), (7, -4.6), (12.5, -2.8), (13, -0.4), (8, 1.2), (0, 2.2), (-8, 4)], 3, kin=True)
    H.khoi(P(skull))
    for x in (-5.5, 3.5, 7.0):
        H.khac(P(cung(x, -2.0, 1.6, math.radians(200), math.radians(330), 6)), 0.5, 0.2, het=True)
    H.khac(P([(-7, -4.6), (-4.6, -5.4)]), 0.4, 0.2, het=True)
    # mắt: đục một vòng giấy quanh mắt (khắc chừa trắng), rồi mắt son vòng giấy viền mực
    ex, ey = -1.0, -3.2
    H.khac_poly(P(tron(ex, ey, 3.3, 3.0, n=16)), het=True)
    mat_son(H, ex + ox, ey + oy, 2.3)
    H.phan(P([(-1.6, -6.9), (2.6, -5.8), (-0.4, -5.3)]), SON, vien=0.4)
    H.net(P([(12, -0.8), (13, 5), (9, 11), (2, 13), (-3, 11)]), 0.85, 0.15, muot_n=5)
    H.net(P([(12, -2.4), (16, -7), (14, -12), (9, -14)]), 0.75, 0.15, muot_n=5)


class _Phong:
    """Bọc Hinh: phóng TOẠ ĐỘ hình theo ti (đầu to hơn hitbox) và dời (dx, dy) nhưng giữ bề rộng nét (viền 0,9 logic như mọi quái)."""

    def __init__(self, H: Hinh, ti: float, dx: float = 0.0, dy: float = 0.0):
        self.H, self.ti, self.dx, self.dy = H, ti, dx, dy

    def _p(self, pts):
        return [(x * self.ti + self.dx, y * self.ti + self.dy) for x, y in pts]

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


TL_DAU_TI = 2.5        # đầu + mào Thuồng Luồng 2,5 lần (lượt 1: "không có đầu" → 1,9; lượt 3: "đầu to 3–4 ô" → 2,5) — hitbox lõi giữ hb 9
TL_R = 11.5            # bán kính ống thân (logic; hb đốt 6) — lượt 3: 9,4 → 11,5 (× TL_TI 1,5: thân ≈ 34 logic ≈ 2,2 ô, gần mockup)
TL_DUOI_DAI = 12.0     # đuôi dài thêm (đơn vị s = TL_R / 6,8 logic ≈ 1,4) → mũi đuôi lùi ≈ 16 logic × TL_TI
TL_K = 4.0             # px/logic tờ Thuồng Luồng (hạ dần nếu không vừa 2048², xem _to_manh)


def tl_dau_to(H: Hinh, ha=0.0):
    tl_dau(_Phong(H, TL_DAU_TI), ha)


def _tl_ong(H: Hinh, x0, x1, r0, r1, n=14):
    """Đoạn ống thân mực HỞ ĐẦU (đầu trước bo tròn, nằm dưới mảnh phía trước; không vành), đuôi đoạn lõm cong, vảy cung đục
    trắng chạy theo thân (cung mở về đuôi), nét đục nối đốt ở đuôi đoạn. Trả đa giác ống."""
    def r(x):
        return r0 + (r1 - r0) * (x0 - x) / (x0 - x1)
    xs = [x0 + (x1 - x0) * i / (n - 1) for i in range(n)]
    nap = [(x0 + r0 * 0.55 * math.cos(t), r0 * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 8 for k in range(9)]]
    lom = 0.4 * r1
    cung_sau = [(x1 - lom * math.sin(math.pi * t), r1 - 2 * r1 * t) for t in [k / 8 for k in range(9)]]
    ong = nap + [(x, r(x)) for x in xs[1:]] + cung_sau[1:-1] + [(x, -r(x)) for x in xs[::-1][:-1]]
    H.khoi(ong)
    # vảy: bốn hàng cung đục, so le, mở về phía đuôi (thân dày → thêm hàng để không thành mảng mực trơn)
    for o, lech in ((-0.62, 0.0), (-0.2, -1.7), (0.22, 0.0), (0.62, -1.7)):
        x = x0 - 2.4 + lech
        while x - 1.2 > x1 - lom * 0.5:
            rr = r(x)
            H.khac(cung(x, o * rr, rr * 0.24, math.radians(115), math.radians(245), 7), 0.5, 0.22, het=True)
            x -= 3.4
    # nét đục nối đốt: cung song song vành đuôi đoạn
    H.khac([(p[0] + 1.3, p[1] * 0.86) for p in cung_sau[1:-1]], 0.42, 0.42, het=True)
    return ong


def tl_dot(H: Hinh):
    """Đốt thân: ỐNG mực liền dày (đầu ống tròn nằm dưới mảnh trước, vảy cung đục trắng chạy theo thân), hai vây son lưng dọc sống."""
    for xf, cao in ((4.4, 3.2), (-1.4, 2.6)):
        H.phan([(xf + 2.4, -TL_R * 0.78), (xf + 0.2, -TL_R - cao), (xf - 1.2, -TL_R - cao * 0.55), (xf - 2.4, -TL_R * 0.78)], SON, vien=0.55)
    _tl_ong(H, 9.0, -6.0, TL_R, TL_R)


def tl_duoi(H: Hinh):
    """Đuôi: ống thuôn từ cỡ đốt về mũi nhọn + vây đuôi son chẻ đôi to, gai mực."""
    s = TL_R / 6.8
    d = TL_DUOI_DAI * s          # đuôi DÀI thêm (lượt 3: "trùm chỉ chiếm 8–10% màn"): ống thuôn kéo dài, vây chẻ lùi theo
    H.phan(muot([(-8.5 * s - d, -0.6), (-15.5 * s - d, -8.0 * s), (-12.6 * s - d, -1.2), (-16.5 * s - d, 0.6), (-12.6 * s - d, 1.8),
                 (-15.0 * s - d, 7.8 * s), (-8.5 * s - d, 0.9)], 2, kin=True), SON, vien=0.6)
    H.net([(-9.0 * s - d, -0.2), (-14.6 * s - d, -7.0 * s)], 0.4, 0.15)
    H.net([(-9.0 * s - d, 0.4), (-14.2 * s - d, 6.8 * s)], 0.4, 0.15)
    H.phan([(3.6, -TL_R * 0.7), (1.8, -TL_R - 2.4), (-0.2, -TL_R * 0.66)], SON, vien=0.55)
    n = 14
    x_cuoi = -10.0 * s - d
    xs = [9.0 + (x_cuoi - 9.0) * i / (n - 1) for i in range(n)]
    rr = [TL_R * (1 - (max(0.0, 5.0 - x) / (5.0 - x_cuoi + 1.0)) ** 1.4) + 0.4 for x in xs]
    nap = [(9.0 + rr[0] * 0.55 * math.cos(t), rr[0] * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 8 for k in range(9)]]
    than = nap + [(x, r) for x, r in zip(xs[1:], rr[1:])] + [(x, -r) for x, r in zip(xs[::-1][:-1], rr[::-1][:-1])]
    H.khoi(than)
    for x, o in ((5.2, -0.5), (1.8, -0.45), (5.2, 0.4), (1.6, 0.35), (-1.6, -0.1), (-4.4, 0.1)):
        H.khac(cung(x, o * TL_R, TL_R * 0.24, math.radians(115), math.radians(245), 7), 0.45, 0.2, het=True)
    # vảy dọc phần đuôi kéo dài (nhỏ dần theo độ thuôn) + vây son lưng thứ hai
    x = -7.6
    while x > x_cuoi + 3.0:
        r_x = TL_R * (1 - (max(0.0, 5.0 - x) / (5.0 - x_cuoi + 1.0)) ** 1.4) + 0.4
        H.khac(cung(x, 0.0, r_x * 0.32, math.radians(115), math.radians(245), 7), 0.4, 0.18, het=True)
        x -= 3.6
    H.phan([(-5.0, -TL_R * 0.55), (-6.8, -TL_R - 1.4), (-8.4, -TL_R * 0.5)], SON, vien=0.5)


# ---------------------------------------------------------------- rồng nước (Hóa Rồng)
# Chơi thử lượt 2 (19/10): "rồng 3–4 ô, mảnh, thua mockup_trum ở 33%; ảnh store số 1" → bản 3: rồng dài ≈ 150 logic (≈ 9 ô), thân dày
# ≈ 23 logic, đầu ≈ 55 logic. Tờ MỘT HƯỚNG (kieu "xoay"): mỗi mảnh vẽ nhìn phải, view xoay theo tiếp tuyến VẾT LƯỚT của đầu và đặt mảnh
# theo quãng `s` dọc vết (ChainView), cộng sóng chữ S chạy dọc thân — chữ S không còn nướng sẵn nên không phụ thuộc số / khoảng đốt lõi.
# Toạ độ vẽ: đơn vị u (RG_TI u = 1,5 logic; Bien k = K × RG_TI px/u, ti_le 0,25), s = quãng (u) tính từ tâm ĐẦU lùi về đuôi.
# Mảnh i (tâm s_c = i × RG_G) vẽ đoạn ống thẳng [s_c − RG_G/2 − RG_CHONG, s_c + RG_G/2]: đầu đoạn hở (chui dưới mảnh trước), đuôi đoạn là
# VÀNH MỰC cong chia đốt (như mẫu bang_nhan_vat); mảnh cuối là đuôi tới RG_S_DUOI + vây chẻ.

RG_TI = 1.5               # u → logic (rồng to 1,5 lần bản 2 ở cùng mã hình; nét in dày theo — vẫn đúng tỉ lệ khắc)
RG_G = 8.0                # khoảng mảnh dọc vết (u) = 12 logic
RG_SO = 9                 # số mảnh hình: đầu + 7 thân + đuôi (KHÔNG phải số đốt lõi — lõi vẫn 4 đốt khoảng 10, bán kính chạm 14)
RG_CHONG = 4.0            # đầu đoạn hở chui dưới mảnh trước (đủ che khe ở mặt lồi khi thân uốn ≤ 18° / mảnh)
RG_S_DUOI = 82.0          # mũi ống đuôi (u); vây chẻ tới ≈ s 91 (mõm ≈ +20,6 → dài ≈ 112 u ≈ 168 logic ≈ 10,5 ô; uốn chữ S còn ≈ 9–10 ô — lượt 3)
RG_A, RG_L, RG_S0 = 0.0, 50.0, 20.0   # chữ S nướng sẵn: TẮT (biên độ 0) — sóng do view chạy dọc vết
RG_R0 = 8.2               # bán kính ống ở cổ/ngực (u) → thân ≈ 25 logic, giữ dày tới s 26 rồi thuôn (mockup_trum)
RG_DAU_TI = 1.6           # đầu rồng (đầu ≈ 37 u ≈ 55 logic kể bờm, cỡ đầu Thuồng Luồng)
RG_K = K * RG_TI          # px/u của tờ rồng (= 4 px/logic: nét đúng 1 : 1 trên Pixel 3)
RG_MIENG = 0.85           # rồng LUÔN há miệng lao tới (mockup_trum); dau_gam = cùng ô dau_ngam


def _ss(a: float, b: float, s: float) -> float:
    t = min(1.0, max(0.0, (s - a) / (b - a)))
    return t * t * (3 - 2 * t)


def rg_tam(s: float) -> float:
    """Độ lệch sống rồng khỏi trục chuỗi tại s: cổ gần thẳng, rồi một bước sóng trọn từ s 20 tới đuôi = chữ S."""
    return RG_A * _ss(6.0, 26.0, s) * math.sin(math.tau * (s - RG_S0) / RG_L)


def rg_r(s: float) -> float:
    """Bán kính ống: RG_R0 ở cổ/ngực (thân dày như mockup_trum), thuôn về 1,2 ở mũi đuôi."""
    if s <= 26.0:
        return RG_R0
    u = min(1.0, (s - 26.0) / (RG_S_DUOI - 26.0))
    return 1.4 + (RG_R0 - 1.4) * (1.0 - u) ** 0.62


def _rg_khung(s: float):
    """(tâm sống tại s trong toạ độ chuỗi thẳng có đầu ở gốc, vector đơn vị tiếp tuyến hướng về đuôi ≈ (−1, 0))."""
    e = 0.25
    y0, y1 = rg_tam(s - e), rg_tam(s + e)
    tx, ty = -2 * e, y1 - y0
    L = math.hypot(tx, ty) or 1.0
    return (-s, rg_tam(s)), (tx / L, ty / L)


def rg_p(s: float, o: float, s_c: float) -> tuple[float, float]:
    """Điểm trên thân tại s, lệch o (logic, + = sườn +y) khỏi sống, trong toạ độ mảnh có tâm ở s_c (+x = phía trước)."""
    (cx, cy), (tx, ty) = _rg_khung(s)
    nx, ny = ty, -tx           # tiếp tuyến (−1, 0) → pháp tuyến (0, +1)
    return (cx + s_c + nx * o, cy + ny * o)


def _rg_tiep(s: float) -> tuple[float, float]:
    return _rg_khung(s)[1]


def _rg_ong(H: Hinh, s_c: float, s0: float, s1: float, vanh=True, mui=False):
    """Đoạn thân từ s0 (trước, hở) tới s1 (sau): mảng chàm sáng, dải vảy bụng giấy giữa sống, vảy cung đục hai sườn, gạch bóng, viền mực
    hai sườn, vành mực cong ở s1 (mui=True: khép thành mũi đuôi thay vành)."""
    n = max(8, int((s1 - s0) / 0.8))
    ss = [s0 + (s1 - s0) * i / (n - 1) for i in range(n)]
    tren = [rg_p(s, -rg_r(s), s_c) for s in ss]
    duoi = [rg_p(s, rg_r(s), s_c) for s in ss]
    if mui:
        cap = [rg_p(s1 + 0.6, 0.0, s_c)]
    elif vanh:
        r1 = rg_r(s1)
        tx, ty = _rg_tiep(s1)
        lom = 0.38 * r1
        cap = []
        for k in range(1, 8):
            u = k / 8
            x, y = rg_p(s1, -r1 + 2 * r1 * u, s_c)
            cap.append((x + tx * lom * math.sin(math.pi * u), y + ty * lom * math.sin(math.pi * u)))
    else:
        cap = []
    ong = tren + cap + duoi[::-1]
    H.phan(ong, CHAM_SANG, vien=0.0)
    # dải vảy bụng giấy giữa sống (đối xứng → mảnh không lật vẫn đúng khi quay 180°)
    bs = [s for s in ss if s < RG_S_DUOI - 6.0]
    if len(bs) >= 2:
        b_tren = [rg_p(s, -rg_r(s) * 0.3, s_c) for s in bs]
        b_duoi = [rg_p(s, rg_r(s) * 0.3, s_c) for s in bs]
        H.nen(b_tren + b_duoi[::-1], GIAY)
        H.net(b_tren, 0.36)
        H.net(b_duoi, 0.36)
        s = math.ceil(bs[0] / 2.4) * 2.4
        while s < bs[-1]:
            H.net([rg_p(s, -rg_r(s) * 0.3, s_c), rg_p(s + 0.5, rg_r(s) * 0.3, s_c)], 0.34)
            s += 2.4
    # vảy cung đục hai sườn (so le), mở về phía đuôi
    for o, lech in ((-0.66, 0.0), (0.66, 1.6)):
        s = math.ceil((s0 + 1.0 - lech) / 3.2) * 3.2 + lech
        while s < s1 - 0.8 and s < RG_S_DUOI - 3.0:
            r = rg_r(s)
            cx, cy = rg_p(s, o * r, s_c)
            tx, ty = _rg_tiep(s)
            a0 = math.atan2(ty, tx)
            H.khac(cung(cx, cy, r * 0.26, a0 + 1.9, a0 + 4.4, 7), 0.5, 0.24, het=True)
            s += 3.2
    H.gach(ong, khoang=1.0, day=0.42, tu=0.7)
    H.net(tren, 0.9, 0.9 if not mui else 0.5)
    H.net(duoi, 0.9, 0.9 if not mui else 0.5)
    if vanh and not mui:
        H.net([tren[-1]] + cap + [duoi[-1]], 0.8, 0.8)
    return ong


def _gai(H: Hinh, goc_tr, goc_sau, dinh, giua=None):
    """Gai/vây nghệ đặc viền mực + dải nhũ mỏng dọc sống gai."""
    mid = giua or ((goc_tr[0] + dinh[0]) / 2 + 0.6, (goc_tr[1] + dinh[1]) / 2 + 0.3)
    poly = muot([goc_tr, mid, dinh, goc_sau], 2, kin=True)
    H.phan(poly, NGHE, vien=0.7)
    cx, cy = (goc_tr[0] + goc_sau[0]) / 2, (goc_tr[1] + goc_sau[1]) / 2
    H.nhu(net_poly([(cx * 0.9 + dinh[0] * 0.1, cy * 0.9 + dinh[1] * 0.1), (cx * 0.25 + dinh[0] * 0.75, cy * 0.25 + dinh[1] * 0.75)], 0.9, 0.2), hat=1.2)
    return poly


# Gai nghệ thân (s, phía ±1, dài): mọc ở LƯNG KHÚC CONG (phía lồi của chữ S), dồn ngọn về đuôi — không còn vây cá rô.
RG_GAI = [(29.0, 1, 8.0), (36.5, 1, 7.5), (53.0, -1, 6.5), (60.5, -1, 5.5)]
RG_CHAN = [(13.0, 1), (43.0, -1)]   # chân có vuốt (s, phía)


def _rg_gai(H: Hinh, s_c, s, phia, dai):
    r = rg_r(s)
    g0 = rg_p(s - 2.0, phia * r * 0.7, s_c)
    g1 = rg_p(s + 2.2, phia * r * 0.7, s_c)
    tip = rg_p(s + dai * 0.75, phia * (r + dai), s_c)
    giua = rg_p(s + dai * 0.25, phia * (r + dai * 0.62), s_c)
    _gai(H, g0, g1, tip, giua)


def _rg_chan(H: Hinh, s_c, s, phia):
    r = rg_r(s)
    b = rg_p(s, phia * r * 0.55, s_c)
    e = rg_p(s + 3.0, phia * (r + 4.6), s_c)
    H.phan(net_poly([b, e], 3.4, 2.2), CHAM_SANG, vien=0.75)
    for o in (-1.4, 0.0, 1.4):
        q = rg_p(s + 3.0 + o, phia * (r + 6.6), s_c)
        H.net([e, q], 0.9, 0.25)


def _rg_doan(H: Hinh, i: int, s_ve: float | None = None):
    """Đoạn thân/đuôi thứ i (1..RG_SO−1). s_ve = quãng đặt ở gốc toạ độ (mặc định tâm đoạn i × RG_G; 0 = vẽ vào dải thân liền)."""
    s_m = i * RG_G
    s_c = s_m if s_ve is None else s_ve
    s0 = s_m - RG_G / 2 - RG_CHONG
    duoi = i == RG_SO - 1
    s1 = RG_S_DUOI if duoi else s_m + RG_G / 2
    for s, phia, dai in RG_GAI:
        if s0 + RG_CHONG <= s < s1:
            _rg_gai(H, s_c, s, phia, dai)
    for s, phia in RG_CHAN:
        if s0 + RG_CHONG <= s < s1:
            _rg_chan(H, s_c, s, phia)
    if duoi:
        # vây đuôi nghệ chẻ đôi dài (+ dải nhũ)
        se = RG_S_DUOI
        for phia in (-1, 1):
            _gai(H, rg_p(se - 6.0, phia * 0.4, s_c), rg_p(se - 1.0, phia * 2.2, s_c), rg_p(se + 9.0, phia * 8.5, s_c),
                 rg_p(se + 3.5, phia * 7.0, s_c))
    _rg_ong(H, s_c, s0, s1, vanh=not duoi, mui=duoi)


RG_GAI_LUNG = [(13.0, 7.0), (21.0, 8.6), (29.5, 8.4), (38.0, 7.8), (46.5, 7.0), (54.5, 6.4), (62.0, 5.6), (69.0, 4.6), (75.0, 3.6)]   # gai lưng (s, dài u)
RG_CHAN_BUNG = [11.0, 40.0]                                                                            # chân vuốt phía bụng (s)


def rong_than_dai(H: Hinh):
    """DẢI THÂN LIỀN (cổ → mũi vây đuôi) thẳng, gốc = sống ở s 0, +x = về phía đầu (x = −s): view uốn dải này theo vết + sóng chữ S
    (lưới tam giác, ChainView). Một ống liền như mockup_trum (không cắt đốt): chàm sáng, DẢI VẢY BỤNG GIẤY LIỀN có vạch ngang, vảy cung đục
    hai sườn, gai nghệ một hàng ở LƯNG (−y), hai chân vuốt ở bụng (+y), gạch bóng nửa sau, vây đuôi nghệ chẻ đôi."""
    s0, s1 = 0.0, RG_S_DUOI
    # gai lưng + chân (vẽ trước: thân đè chân gai)
    for sg, dai in RG_GAI_LUNG:
        _rg_gai(H, 0.0, sg, -1, dai)
    for sc in RG_CHAN_BUNG:
        _rg_chan(H, 0.0, sc, 1)
    se = RG_S_DUOI
    for phia in (-1, 1):
        _gai(H, rg_p(se - 6.0, phia * 0.4, 0.0), rg_p(se - 1.0, phia * 2.2, 0.0), rg_p(se + 9.0, phia * 8.5, 0.0),
             rg_p(se + 3.5, phia * 7.0, 0.0))
    n = 90
    ss = [s0 + (s1 - s0) * i / (n - 1) for i in range(n)]
    tren = [rg_p(s, -rg_r(s), 0.0) for s in ss]
    duoi = [rg_p(s, rg_r(s), 0.0) for s in ss]
    nap = [(1.2 + rg_r(0.0) * 0.5 * math.cos(t), rg_r(0.0) * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 8 for k in range(9)]]
    ong = nap[::-1] + tren + [rg_p(s1 + 0.6, 0.0, 0.0)] + duoi[::-1]
    H.phan(ong, CHAM_SANG, vien=0.0)
    # dải vảy bụng giấy liền, vạch ngang mỗi 2,6 u
    bs = [s for s in ss if s < RG_S_DUOI - 7.0]
    b_tren = [rg_p(s, rg_r(s) * 0.02, 0.0) for s in bs]
    b_duoi = [rg_p(s, rg_r(s) * 0.56, 0.0) for s in bs]
    H.nen(b_tren + b_duoi[::-1], GIAY)
    H.net(b_tren, 0.4)
    H.net(b_duoi, 0.4)
    s = 1.6
    while s < bs[-1]:
        H.net([rg_p(s, rg_r(s) * 0.02, 0.0), rg_p(s + 0.6, rg_r(s) * 0.56, 0.0)], 0.36)
        s += 2.6
    # vảy cung đục: hai hàng ở lưng, so le, mở về phía đuôi
    for o, lech in ((-0.72, 0.0), (-0.36, 1.7)):
        s = 2.0 + lech
        while s < RG_S_DUOI - 4.0:
            r = rg_r(s)
            cx, cy = rg_p(s, o * r, 0.0)
            H.khac(cung(cx, cy, r * 0.24, math.radians(115), math.radians(245), 7), 0.5, 0.22, het=True)
            s += 3.4
    # gạch bóng nửa sau (tối dần về đuôi như mockup) + viền mực
    duoi_ong = [rg_p(x, -rg_r(x), 0.0) for x in ss if x >= 46.0] + [rg_p(s1 + 0.6, 0.0, 0.0)] + \
        [rg_p(x, rg_r(x), 0.0) for x in ss[::-1] if x >= 46.0]
    H.gach(duoi_ong, khoang=1.1, day=0.4, tu=0.0)
    H.gach(ong, khoang=1.1, day=0.4, tu=0.78)
    H.net(tren, 0.95, 0.5)
    H.net(duoi, 0.95, 0.5)


def rong_doan(i: int):
    """Hàm vẽ mảnh thân thứ i (1..RG_SO − 1; mảnh cuối là đuôi)."""
    return lambda H: _rg_doan(H, i)


def may_dong_son(H: Hinh, bien_the: int = 0):
    """Mây Đông Sơn bám đầu / đuôi rồng (mockup_trum: cụm bọt cuộn giấy quanh hàm và vây đuôi): 3–4 cuộn giấy viền mực chồng nhau,
    mỗi cuộn một xoắn mực, đuôi mây là nét cuộn thuôn. +x = phía trước (mây trôi về −x). Chỉ mực + giấy (in được bằng ván)."""
    cuon = ([(0.0, 0.0, 4.4), (-5.6, 1.6, 3.4), (4.6, 2.2, 2.9), (-1.4, 4.4, 2.6)] if bien_the == 0 else
            [(0.0, 0.0, 3.9), (5.0, 1.0, 3.2), (-4.6, 2.4, 3.0)])
    # đuôi mây: nét mực cuộn thuôn kéo về phía sau
    y_d = 3.0 if bien_the == 0 else 2.0
    H.net([(-4.0, y_d + 2.6), (-9.0, y_d + 3.4), (-13.0, y_d + 1.6), (-12.2, y_d - 0.6), (-10.4, y_d + 0.4)], 0.95, 0.25, muot_n=4)
    for j, (x, y, r) in enumerate(sorted(cuon, key=lambda c: -c[1])):
        H.phan(tron(x, y, r, r * 0.88, n=16), TRANG, vien=0.75)
        H.net(xoan(x + r * 0.1, y - r * 0.05, r * 0.62, 1.4, 20, goc=0.6 * j), 0.5, 0.2)


def _manh_xoay(fn, k: float, seed: int):
    """Vẽ một mảnh nhìn phải (một hướng) ở k px/đơn vị: khung vừa khít + lề in. Trả (RGBA, (tâm x, tâm y) px trong khung)."""
    H0 = Hinh(Bien(0, 0, k), 0.9)
    fn(H0)
    P = H0.diem()
    x0, x1 = min(p[0] for p in P), max(p[0] for p in P)
    y0, y1 = min(p[1] for p in P), max(p[1] for p in P)
    pad = k * 3 + 14
    while True:
        w = int(math.ceil((x1 - x0 + 2 * pad) / 4.0) * 4)
        h = int(math.ceil((y1 - y0 + 2 * pad) / 4.0) * 4)
        cx, cy = round(-x0 + pad), round(-y0 + pad)

        def ve(tr, cx=cx, cy=cy):
            H = Hinh(Bien(cx, cy, k), 0.9, seed=seed)
            fn(H)
            H.in_len(tr)
        a = KK.khung(w, h, ve, seed=seed + 101)
        if not KK.cham_mep(a):
            return a, (cx, cy)
        pad += 8


def _to_xoay(rel: str, manh, k: float, bi_danh=None, **meta):
    """Tờ MỘT HƯỚNG (kieu "xoay"): manh = [(tên, hàm vẽ, lat)] — mỗi mảnh một ô nhìn phải, xếp kệ (hàng cao giảm dần) trong ≤ 2048 rộng.
    View: draw_set_transform(vị trí, góc hướng, (ti_le, ±ti_le)) rồi vẽ ô với gốc = −tam (px). lat = true: hướng sang trái (cos < 0)
    thì lật dọc (scale y âm) để vây lưng / mắt luôn ở trên — như bản 16 hướng cũ."""
    import numpy as np
    o = []
    for i, (ten, fn, lat) in enumerate(manh):
        a, tam = _manh_xoay(fn, k, 17 * (i + 1))
        o.append((ten, a, tam, lat))
    thu_tu = sorted(range(len(o)), key=lambda j: -o[j][1].shape[0])
    vt = {}
    x = y = hang_h = 0
    W = 0
    for j in thu_tu:
        a = o[j][1]
        if x + a.shape[1] > TRAN_TO:
            x, y = 0, y + hang_h
            hang_h = 0
        vt[j] = (x, y)
        x += a.shape[1]
        W = max(W, x)
        hang_h = max(hang_h, a.shape[0])
    Hh = y + hang_h
    if Hh > TRAN_TO:
        raise RuntimeError(f"{rel}: tờ một hướng cao {Hh} > {TRAN_TO}")
    to = np.zeros((Hh, W, 4), np.uint8)
    info = {}
    for j, (ten, a, tam, lat) in enumerate(o):
        x, y = vt[j]
        to[y:y + a.shape[0], x:x + a.shape[1]] = a
        info[ten] = {"x": x, "y": y, "khung": [a.shape[1], a.shape[0]], "tam": [tam[0], tam[1]], "lat": bool(lat)}
    for ten, goc in (bi_danh or {}).items():
        info[ten] = dict(info[goc])
    chung.luu(to, rel)
    chung.dang_ky(rel, kieu="xoay", ti_le=0.25, px_logic=K,
                  huong=("MỘT hướng: mảnh vẽ nhìn phải (+x = phía trước). View xoay theo hướng mảnh (draw_set_transform góc = atan2 hướng), "
                         "scale (ti_le, ti_le) — lật dọc (ti_le, −ti_le) khi `lat` và hướng sang trái; ô (x, y, khung) px, gốc mảnh = tam px trong ô"),
                  manh=info, **meta)
    return to


def _dau_rong_hinh(H, mieng=0.3):
    """Đầu rồng (toạ độ mẫu _dau_rong, +x = mõm): bờm lửa nghệ hất ra sau, SỪNG giấy phân nhánh, mõm cong, hàm há lòng son,
    răng điệp, mắt to KHẮC CHỪA TRẮNG (vòng giấy viền mực, tròng nghệ phe ta, con ngươi mực), lỗ mũi xoắn, râu dài uốn."""
    # bờm: 3 ngọn lửa nghệ to hất ra sau (trên + dưới cổ), dải nhũ mỏng
    for tip, by in (((-14.5, -9.5), -3.6), ((-17.5, -1.2), -0.4), ((-12.5, 6.8), 2.8)):
        _gai(H, (-1.0, by - 3.8), (-0.4, by + 3.6), tip)
    # sừng sau (thấp) + sừng trước phân nhánh — giấy viền mực
    for dx, dy in ((2.2, 1.6), (0.0, 0.0)):
        goc = [(-0.6 + dx, -5.2 + dy), (-5.5 + dx, -9.6 + dy), (-11.5 + dx, -12.6 + dy)]
        H.phan(net_poly(goc, 2.4, 0.7, muot_n=3), TRANG, vien=0.6)
        H.phan(net_poly([(-4.6 + dx, -9.0 + dy), (-4.0 + dx, -13.6 + dy)], 1.4, 0.5), TRANG, vien=0.55)
        H.phan(net_poly([(-8.6 + dx, -11.4 + dy), (-9.4 + dx, -15.4 + dy)], 1.2, 0.45), TRANG, vien=0.5)
    o = mieng
    H.phan(muot([(1.5, 2.0), (8, 3.0 + o * 3.0), (13.5, 3.6 + o * 4.6), (13.0, 5.6 + o * 4.6), (7, 6.0 + o * 2.6), (0.5, 5.2)], 3, kin=True), CHAM_SANG)
    H.phan([(3, 1.6), (13.5, -1.0), (13.0, 3.6 + o * 4.4), (6, 3.6 + o * 2)], SON, vien=0.5)
    for i in range(4):
        x = 5.5 + i * 2.0
        H.sang_poly([(x, 0.3 - i * 0.6), (x + 1.0, 0.0 - i * 0.6), (x + 0.5, 2.2 - i * 0.6)])
        H.sang_poly([(x, 4.0 + o * (1.4 + i * 0.6)), (x + 1.0, 4.0 + o * (1.4 + i * 0.6)), (x + 0.5, 2.2 + o * (1.4 + i * 0.6))])
    so = muot([(-6, -1), (-4.5, -5.6), (1, -6.6), (7, -4.2), (13, -3.6), (16.2, -5.6), (16.8, -3.0), (14.5, -0.6), (8, 0.6), (2, 1.6), (-4, 3.4)], 3, kin=True)
    H.phan(so, CHAM_SANG)
    H.gach(so, khoang=1.0, day=0.4, tu=0.66)
    H.net(xoan(15.6, -4.6, 1.6, 1.4, 16), 0.45)
    for x in (6, 9, 12):
        H.khac(cung(x, -2.0, 1.4, math.radians(200), math.radians(320), 6), 0.45, 0.2, het=True)
    # mày gồ mực trên mắt
    H.net([(-3.4, -6.0), (0.6, -6.9), (3.8, -5.6)], 0.9, 0.5, muot_n=3)
    # mắt khắc chừa trắng
    H.phan(tron(0.6, -3.1, 2.7), TRANG, vien=0.7)
    H.phan(tron(0.9, -3.1, 1.55), NGHE, vien=0.0)
    H.khoi(tron(1.1, -3.1, 0.75, n=10))
    H.sang_poly(tron(0.3, -3.8, 0.35, n=6))
    # râu dài uốn (rồng = có râu; dài hơn mẫu)
    H.net([(13.5, -1.2), (10, 5.5), (4, 10), (-4, 11.5), (-10, 9.0), (-13, 10.5)], 0.85, 0.18, muot_n=5)
    H.net([(14.2, -3.8), (12, -10), (6, -14), (-1, -13.5), (-5, -16)], 0.75, 0.18, muot_n=5)


def rong_dau(H: Hinh, mieng=0.3):
    """Mảnh ĐẦU (tâm = tâm hitbox đầu): cổ thẳng s −3..RG_G/2 (vành nối thân 1) rồi đầu phóng RG_DAU_TI, mõm về +x."""
    _rg_ong(H, 0.0, -3.0, RG_G / 2, vanh=True)
    _dau_rong_hinh(_Phong(H, 0.96 * RG_DAU_TI, -2.6, 0.0), mieng)


# ---------------------------------------------------------------- tờ

def _to_manh(rel, manh, k=K, lat_khong=(), bi_danh=None, **meta):
    """manh: [(tên, hàm vẽ)] → một tờ (mỗi mảnh một khối 16 hướng, `cot` riêng) + mục khung_hinh.json. k = px/logic mong muốn: nếu
    các khối không xếp vừa 2048² thì hạ k từng 0,25 (giữ ≥ 3). lat_khong = tên mảnh không lật (đường cong nướng sẵn)."""
    R = {ten: _ban_kinh(fn, ten not in lat_khong) for ten, fn in manh}
    while True:
        co = [(ten, _co_khung(R[ten], k)) for ten, _ in manh]
        canh, _ = _xep(co)
        if canh is not None or k <= 3.0:
            break
        k -= 0.25
    while True:
        cac = {}
        for i, (ten, fn) in enumerate(manh):
            S0 = dict(co)[ten]
            ks, S = _xoay16(fn, S0, seed=17 * (i + 1), k=k, lat_ok=ten not in lat_khong)
            cac[ten] = (ks, S)
        canh, vt = _xep([(ten, cac[ten][1]) for ten, _ in manh])
        if canh is not None:
            break
        if k <= 3.0:
            raise RuntimeError(f"{rel}: không xếp vừa {TRAN_TO}² cả ở 3 px/logic")
        k -= 0.25
        co = [(ten, _co_khung(R[ten], k)) for ten, _ in manh]
    W = max(vt[t][0] + vt[t][2] * cac[t][1] for t in vt)
    Hh = max(vt[t][1] + vt[t][3] * cac[t][1] for t in vt)
    import numpy as np
    to = np.zeros((Hh, W, 4), np.uint8)
    info = {}
    for ten, _ in manh:
        x, y, c, h = vt[ten]
        ks, S = cac[ten]
        b = KK.to(ks, c)
        to[y:y + b.shape[0], x:x + b.shape[1]] = b
        info[ten] = {"x": x, "y": y, "khung": [S, S], "so_khung": 16, "cot": c, "hang": h}
    for ten, goc in (bi_danh or {}).items():
        info[ten] = dict(info[goc])        # mảnh dùng chung ô với mảnh khác (cùng hình)
    chung.luu(to, rel)
    chung.dang_ky(rel, so_huong=16, ti_le=round(1.0 / k, 6), px_logic=k,
                  huong=("hướng i × 22,5° (0 sang phải, tăng theo chiều kim đồng hồ màn hình) ở ô (x + (i % cot) × w, y + (i / cot) × h) "
                         "của mảnh; tâm mảnh = tâm khung; px texture; vẽ scale = ti_le"),
                  manh=info, **meta)
    return to


TL_TI = 1.5   # lượt 2: "Thuồng Luồng < 15% màn" → 1,3; lượt 3: "8–10% màn, mockup ~35%" → 1,5 (hitbox lõi giữ nguyên — B chỉnh)


def sinh_thuong_luong():
    """Tờ MỘT HƯỚNG (kieu "xoay", view xoay + lật dọc khi sang trái): nhẹ hơn 16 hướng ~10 lần nên in được ở 4 px/logic và to 1,3 lần."""
    return _to_xoay("trum/thuong_luong.png",
                    [("dau_ngam", lambda H: tl_dau_to(H, 0.0), True), ("dau_ha", lambda H: tl_dau_to(H, 1.0), True), ("dot", tl_dot, True),
                     ("duoi", tl_duoi, True)],
                    TL_K * TL_TI, ti_hinh=TL_TI, so_dot=7, ban_kinh_goi_y={"dau": 9, "dot": 6, "duoi": 5}, khoang_dot_goi_y={"dau_dot": 12, "dot_dot": 9},
                    ti_dau=TL_DAU_TI, ban_kinh_ve={"dot": TL_R}, mau_hat=["muc", "son"], mau_hat_hex=[MUC, SON],
                    ghi_chu=("chuỗi: đầu + 7 đốt + đuôi (03 §3.2). Vẽ đuôi → đốt (từ cuối lên) → đầu. Mỗi mảnh XOAY theo hướng của chính nó "
                             "(vector tới mảnh trước), lật dọc khi hướng sang trái (lat) để vây lưng ở trên; gốc = tam. Lặn (đòn B): ẩn chuỗi, vẽ "
                             "fx/bong_lan.png; trồi: dau_ha + fx/song_nuoc.png (bọt cuộn Đông Sơn). Chớp trắng: shader như quái. Hình to ti_hinh "
                             "(1,5) lần bản lượt 1, đầu thêm ti_dau (2,5): đầu + mào ≈ 3,5–4 ô, thân ống ≈ 28 logic (hb 6), đuôi dài thêm TL_DUOI_DAI — cả con ≈ 9 ô. Chỉ là hình."))


RG_SONG = {"bien_do": 18.0, "buoc_song": 120.0, "tan_so": 1.1, "tu_s": 12.0, "du_s": 46.0}   # sóng chữ S gợi ý cho view (logic, Hz)


def sinh_rong_nuoc():
    """Bản 3 (chơi thử lượt 2): tờ một hướng — đầu (sprite xoay), DẢI THÂN LIỀN (view uốn theo vết + sóng chữ S), 2 mây Đông Sơn."""
    manh = [("dau_ngam", lambda H: rong_dau(H, RG_MIENG), True), ("than_dai", rong_than_dai, False),
            ("may_a", lambda H: may_dong_son(H, 0), True), ("may_b", lambda H: may_dong_son(H, 1), True)]
    mui_s = (RG_S_DUOI + 9.0) * RG_TI
    return _to_xoay("nhan_vat/rong_nuoc.png", manh, RG_K, bi_danh={"dau_gam": "dau_ngam"},
                    than_dai={"manh": "than_dai", "s_dau": 0.0, "s_cuoi": round(mui_s + 3.0, 1), "so_doan": 30},
                    ban_kinh_cham=14, dai_logic=round(mui_s + 20.6 * RG_TI, 1), mui_duoi_s=round(mui_s, 1),
                    ban_kinh_than=round(RG_R0 * RG_TI, 1), song=RG_SONG,
                    may=[{"manh": "may_a", "s": 9.0, "o": -18.0}, {"manh": "may_b", "s": 16.0, "o": 16.0},
                         {"manh": "may_b", "s": round(mui_s - 8.0, 1), "o": -10.0}, {"manh": "may_a", "s": round(mui_s + 1.0, 1), "o": 9.0}],
                    ghi_chu=("Hóa Rồng bản 3 (chơi thử lượt 2): rồng dài ≈ dai_logic (≈ 9 ô), thân ≈ 2 × ban_kinh_than. HÌNH chỉ ở view: lõi giữ "
                             "4 đốt khoảng 10, bán kính chạm 14 (vòng chấm in quanh đốt lõi = vùng chạm thật). Thân = mảnh `than_dai` (dải thẳng, "
                             "+x = về đầu, gốc tam = sống ở s 0; điểm quãng s logic ở x = tam.x − s × px_logic) UỐN theo VẾT LƯỚT của đầu: "
                             "so_doan đoạn từ s_dau tới s_cuoi, mỗi điểm = vết(s) + pháp tuyến × o, o = bien_do × smoothstep(tu_s, du_s, s) × "
                             "sin(2π (s / buoc_song − tan_so × t)); lưới tam giác ánh UV dải. Đầu `dau_ngam`/`dau_gam` (cùng ô, há miệng) xoay theo "
                             "hướng vết, lật dọc khi sang trái, vẽ SAU thân. `may` = mây Đông Sơn (s, lệch ngang o) bám đầu và vây đuôi. "
                             "fx/vet_nuoc.png thả ở mui_duoi_s. Nhũ chỉ dải mỏng trong gai/bờm (≤ 5% màn). Không bóng đổ, không modulate màu."))


def sinh() -> list:
    return [("trum/thuong_luong.png", sinh_thuong_luong(), 1), ("nhan_vat/rong_nuoc.png", sinh_rong_nuoc(), 1)]


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
