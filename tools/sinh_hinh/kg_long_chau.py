#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Long Châu (vũ khí mở khi thắng chương 3, 02 §6: cầu nước 160 px/s tự tìm mục tiêu) — hình dùng chung cho mọi chỗ (luồng D, M4):

  - `long_chau(H, ...)`  hình gốc: VUỐT RỒNG đồng ba móng (nghệ, khắc vảy, vòng tiếp tuyến ở cổ vuốt) trên cán gỗ ngắn quấn dây son,
                         ôm viên NGỌC NƯỚC (chàm sáng, xoáy nước giấy khắc, chấm sáng điệp) — "ngọc rồng trong móng".
  - `dan/long_chau.png`  đạn ta: viên ngọc nước bay, 4 khung xoáy quay (view lặp `fps_goi_y`, không chọn theo hướng — đạn lái liên tục),
                         vành mực + hai giọt nước bám quỹ đạo. Màu nước của người chơi (chàm sáng, điệp) — không bao giờ hồng / chanh.
  - hàng `long_chau` của nhan_vat/vu_khi_tay.png (kg_nhan_vat gọi `ve_tay`): cầm (vuốt dựng, ngọc trên) / ném (vuốt đẩy tới, ngọc rời móng).
  - ô `long_chau_mo` / `long_chau_khoa` của ui/man/vu_khi_lon.png (kgd_man gọi `long_chau` ở cỡ lớn).
Đơn vị cục bộ: 1 = 1 px logic ở cỡ cầm tay; gốc = chỗ NẮM trên cán; cán dọc trục y (đầu cán −y), ngọc ở đầu trên.
"""
from __future__ import annotations

import math

import chung
import kg_khung as KK
from kg_hinh import Hinh
from kg_khac import Bien, K, cung, muot, net_poly, tron, xoan
from kg_mau import CHAM, CHAM_NHAT, CHAM_SANG, GIAY_TOI, NGHE, NGHE_NHAT, SON, TRANG


def ngoc(H, x, y, r, quay=0.0, vien=0.85):
    """Viên ngọc nước: đĩa chàm sáng viền mực, xoáy nước giấy khắc (xoắn ốc), vệt chàm đậm dưới-phải, chấm sáng điệp trên-trái."""
    H.phan(tron(x, y, r, n=24), CHAM_SANG, vien=vien)
    H.nen(muot([(x + r * 0.15, y + r * 0.9), (x + r * 0.85, y + r * 0.35), (x + r * 0.7, y - r * 0.2), (x + r * 0.2, y + r * 0.45)], 3, kin=True),
          CHAM)
    H.khac(xoan(x, y, r * 0.72, 1.6, 34, goc=quay), max(0.28, r * 0.09), max(0.12, r * 0.04), het=True)
    H.sang_poly(tron(x - r * 0.42, y - r * 0.45, r * 0.2, r * 0.15, n=8))


def long_chau(H, ti=1.0, dx=0.0, dy=0.0, can=True, ngoc_on=True, quay=0.0, vien=0.85):
    """Vẽ vuốt rồng ôm ngọc lên H. ti = hệ số cỡ (1 ≈ cầm tay dài ~30 logic). Trả tâm ngọc (cục bộ đã nhân ti)."""
    def P(pts):
        return [(x * ti + dx, y * ti + dy) for x, y in pts]
    w = ti ** 0.6
    if can:   # cán gỗ ngắn, chuôi đồng, dây son quấn
        cs = [(0.0, 12.0), (0.0, -4.0)]
        H.phan(net_poly(P(cs), 2.4 * ti, 2.2 * ti), GIAY_TOI, vien=vien)
        H.phan(P(tron(0.0, 12.6, 1.7, 1.3, n=10)), NGHE, vien=vien * 0.7)
        for y in (2.0, 3.4, 4.8):
            H.phan(P([(-1.5, y - 0.5), (1.5, y - 0.3), (1.5, y + 0.5), (-1.5, y + 0.3)]), SON, vien=0.4 * w)
    # cổ vuốt (đồng): vảy cung khắc + băng vòng tròn tiếp tuyến có chấm tâm, nối bằng tiếp tuyến (Đông Sơn)
    co = muot([(-2.8, -3.4), (-3.8, -8.0), (-3.0, -11.4), (3.0, -11.4), (3.8, -8.0), (2.8, -3.4)], 2, kin=True)
    H.phan(P(co), NGHE, vien=vien)
    for i in range(3):
        c = tron(-1.7 + i * 1.7, -5.6, 0.75, n=12)
        H.khac(P(c + [c[0]]), 0.26 * w, het=True)
        H.khac(P([(-1.75 + i * 1.7, -5.6), (-1.65 + i * 1.7, -5.6)]), 0.4 * w, het=True)
    H.khac(P([(-2.45, -4.85), (0.95, -4.85)]), 0.22 * w, het=True)
    for y in (-8.4, -10.2):
        for x in (-1.6, 0.0, 1.6):
            H.khac(P(cung(x, y, 0.85, math.radians(20), math.radians(160), 6)), 0.26 * w, het=True)
    H.gach(P(co), khoang=1.0 * max(1.0, ti * 0.6), day=0.36 * w, tu=0.62)
    gy = -19.6
    gr = 6.2
    # móng sau (sau ngọc)
    H.phan(P(net_poly(muot([(0.0, -10.8), (0.8, -16.0), (0.2, gy - gr - 0.6), (-1.6, gy - gr - 2.4)], 3), 2.8, 0.4)), NGHE, vien=vien)
    if ngoc_on:
        ngoc(_P(H, ti, dx, dy), 0.0, gy, gr, quay=quay, vien=vien)
    # hai ngón vuốt trước ôm ngọc: 2 đốt khớp gồ (đồng, vảy ngang khắc) + MÓNG mực cong nhọn quặp vào ngọc
    for s in (-1, 1):
        k1, k2, k3 = (s * 2.4, -11.0), (s * 7.0, -14.6), (s * 7.6, gy - 1.0)
        H.phan(P(net_poly([k1, k2], 3.6, 3.0)), NGHE, vien=vien)
        H.phan(P(net_poly([k2, k3], 3.0, 2.4)), NGHE, vien=vien)
        for kk in (k2, k3):
            H.phan(P(tron(kk[0], kk[1], 1.7, 1.5, n=12)), NGHE, vien=vien * 0.8)
        for t in (0.35, 0.7):
            p = (k1[0] + (k2[0] - k1[0]) * t, k1[1] + (k2[1] - k1[1]) * t)
            H.khac(P([(p[0] - 1.0, p[1] - 0.4 * s), (p[0] + 1.0, p[1] + 0.4 * s)]), 0.26 * w, het=True)
        mong = muot([(k3[0] - s * 0.6, k3[1] - 0.6), (s * 6.6, gy - 5.0), (s * 3.6, gy - 7.4), (s * 2.0, gy - 6.0)], 3)
        H.khoi(P(net_poly(mong, 2.2, 0.15)))
        H.sang_poly(P([(k3[0] - s * 0.6, k3[1] - 1.6), (k3[0] - s * 0.2, k3[1] - 2.6), (k3[0] + s * 0.4, k3[1] - 1.6)]))
    return (dx, gy * ti + dy)


class _P:
    """Bọc Hinh: nhân toạ độ (bề rộng nét giữ nguyên, nơi gọi tự nhân)."""

    def __init__(self, H, ti, dx, dy):
        self.H, self.ti, self.dx, self.dy = H, ti, dx, dy

    def _p(self, pts):
        return [(x * self.ti + self.dx, y * self.ti + self.dy) for x, y in pts]

    def phan(self, pts, mau=None, vien=None, muot_n=0):
        self.H.phan(self._p(pts), mau, vien, muot_n)

    def nen(self, pts, mau, muot_n=0):
        self.H.nen(self._p(pts), mau, muot_n)

    def khac(self, pts, w0, w1=None, wfn=None, muot_n=0, het=False):
        w = self.ti ** 0.6
        self.H.khac(self._p(pts), w0 * w, None if w1 is None else w1 * w, wfn, muot_n, het)

    def sang_poly(self, pts, mau=TRANG):
        self.H.sang_poly(self._p(pts), mau)


# ---------------------------------------------------------------- đạn ngọc nước

DAN_O = 72            # ô 72 px = 18 logic: ngọc ≈ 10 logic + giọt nước quỹ đạo
DAN_SO_KHUNG = 4
DAN_R = 4.6           # bán kính ngọc (logic) — lõi `dan.ban_kinh` nhỏ hơn; hình to để đọc được là "viên ngọc"


def _ve_dan(tr, i):
    c = DAN_O / 2
    T = Bien(c, c, K)
    H = Hinh(T, 0.85, seed=90 + i)
    q = i * math.tau / DAN_SO_KHUNG
    for j in range(2):   # hai giọt nước quay quanh (vệt cung mực mảnh + giọt điệp viền chàm)
        a = q + j * math.pi
        H.net(cung(0, 0, DAN_R + 2.6, a - 0.9, a - 0.1, 8), 0, wfn=lambda t: 0.8 * math.sin(math.pi * t) ** 0.8)
        H.phan(tron(math.cos(a) * (DAN_R + 2.6), math.sin(a) * (DAN_R + 2.6), 0.95, n=10), CHAM_NHAT, vien=0.45)
    ngoc(H, 0.0, 0.0, DAN_R, quay=q, vien=0.9)
    H.in_len(tr)


def sinh_dan():
    ks = [KK.khung(DAN_O, DAN_O, lambda tr, i=i: _ve_dan(tr, i), seed=23) for i in range(DAN_SO_KHUNG)]
    for i, k in enumerate(ks):
        assert not KK.cham_mep(k), f"dan/long_chau khung {i} chạm mép"
    to = KK.to(ks, DAN_SO_KHUNG)
    rel = "dan/long_chau.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, khung=[DAN_O, DAN_O], khung_px=[DAN_O, DAN_O], ti_le=KK.TI_LE, cot=DAN_SO_KHUNG, hang=1, tam=[DAN_O // 2, DAN_O // 2],
                  tam_px=[DAN_O // 2, DAN_O // 2], so_khung=DAN_SO_KHUNG, hoat_canh={"xoay": list(range(DAN_SO_KHUNG))}, fps_goi_y=12,
                  ghi_chu=("Long Châu bay (đạn ta, 02 §6 long_chau: cầu nước tự tìm mục tiêu, cờ BulletManager.F_HOMING trên đạn TA). Khung i = "
                           "xoáy nước + hai giọt quay i × 90°; view lặp ở fps_goi_y, KHÔNG chọn khung theo hướng; tâm khung = vị trí đạn. "
                           "MultiMesh scale ti_le như dan/riu.png. Màu nước của người chơi (chàm sáng, điệp) — không hồng / chanh."))
    return to


# ---------------------------------------------------------------- cầm tay (vu_khi_tay hàng long_chau)

def ve_tay(H, cot):
    """Ô cầm tay (gốc Bien = neo_cam): cột 0 cầm — vuốt dựng, ngọc trên; cột 1 ném — vuốt đẩy chếch tới, ngọc đã rời móng (đạn bay)."""
    if cot == 0:
        long_chau(_Xoay(H, 0.1), ti=0.62, vien=0.85)
    else:
        long_chau(_Xoay(H, 1.0), ti=0.62, ngoc_on=False, vien=0.85)


class _Xoay:
    """Bọc Hinh: xoay toạ độ quanh gốc (chỗ nắm)."""

    def __init__(self, H, goc):
        self.H, self.c, self.s = H, math.cos(goc), math.sin(goc)

    def _p(self, pts):
        return [(x * self.c - y * self.s, x * self.s + y * self.c) for x, y in pts]

    def phan(self, pts, mau=None, vien=None, muot_n=0):
        self.H.phan(self._p(pts), mau, vien, muot_n)

    def nen(self, pts, mau, muot_n=0):
        self.H.nen(self._p(pts), mau, muot_n)

    def net(self, pts, w0, w1=None, wfn=None, muot_n=0):
        self.H.net(self._p(pts), w0, w1, wfn, muot_n)

    def khac(self, pts, w0, w1=None, wfn=None, muot_n=0, het=False):
        self.H.khac(self._p(pts), w0, w1, wfn, muot_n, het)

    def khoi(self, pts, muot_n=0):
        self.H.khoi(self._p(pts), muot_n)

    def gach(self, vung, *a, **kw):
        self.H.gach(self._p(vung), *a, **kw)

    def sang_poly(self, pts, mau=TRANG):
        self.H.sang_poly(self._p(pts), mau)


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
    to = sinh_dan()
    giu_cach_dan_to("dan/long_chau.png")
    return [("dan/long_chau.png", to, 1)]


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
