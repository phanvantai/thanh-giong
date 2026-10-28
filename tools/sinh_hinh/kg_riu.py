#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Rìu Xéo (vũ khí mở khi thắng chương 2, 02 §6, 04 §4) — hình dùng chung cho mọi chỗ (luồng D, M3):

  - `riu_xeo(H, ...)`  hình gốc: rìu lưỡi xéo đồng Đông Sơn (03 §7 "rìu lưỡi xéo", khảo cổ): họng tra cán đồng ôm cán gỗ, lưỡi hình
                       HIA lệch — sừng trên ngắn, sừng dưới dài cong quặp về cán, lưỡi cắt cong lồi; mặt lưỡi khắc vòng tròn tiếp
                       tuyến + chim Lạc mỏ dài; vệt mài sáng dọc lưỡi cắt. Đồng = nghệ (đòn của người chơi), vành mực, gạch bóng dưới-phải.
  - `dan/riu.png`      đạn ta: rìu bay XOAY (8 khung × 45°, view lặp `fps_goi_y` khi rìu đang bay đi / về; không xoay sprite theo hướng),
                       kèm hai vệt xoáy mực ngắn — đòn ta đọc ra bằng HÌNH (06 §2: đạn ta không bao giờ hồng/chanh).
  - hàng `riu_xeo` của nhan_vat/vu_khi_tay.png (kg_nhan_vat gọi `ve_tay`): cầm (cán dựng, lưỡi trên) / ném (vung chéo qua vai).
  - ô `riu_xeo_mo` / `riu_xeo_khoa` của ui/man/vu_khi_lon.png (kgd_man gọi `riu_xeo` ở cỡ lớn).
Đơn vị cục bộ: 1 = 1 px logic ở cỡ cầm tay; gốc = chỗ NẮM trên cán; cán dọc trục y (đầu cán −y), lưỡi về +x.
"""
from __future__ import annotations

import math

import chung
import kg_khung as KK
from kg_hinh import Hinh
from kg_khac import Bien, K, cung, muot, net_poly, tron
from kg_mau import GIAY_TOI, MUC, NGHE, NGHE_NHAT, SON, TRANG


def _chim_lac_khac(H, x, y, s):
    """Chim Lạc mỏ dài khắc chìm (nét đục lộ giấy) trên mặt lưỡi."""
    H.khac([(x - 2.2 * s, y + 0.2 * s), (x - 0.4 * s, y - 0.4 * s), (x + 1.2 * s, y - 0.2 * s), (x + 3.4 * s, y - 0.9 * s)], 0.42 * s, 0.15 * s,
           het=True)
    H.khac([(x - 0.6 * s, y - 0.3 * s), (x - 1.4 * s, y - 1.8 * s), (x - 2.6 * s, y - 2.4 * s)], 0.38 * s, 0.12 * s, het=True)
    H.khac([(x - 0.2 * s, y - 0.2 * s), (x + 0.4 * s, y - 1.9 * s), (x + 1.4 * s, y - 2.8 * s)], 0.38 * s, 0.12 * s, het=True)
    H.khac([(x - 2.0 * s, y + 0.2 * s), (x - 3.0 * s, y + 1.0 * s)], 0.3 * s, 0.1 * s, het=True)


def riu_xeo(H, ti=1.0, dx=0.0, dy=0.0, can=True, hoa_van=True, vien=0.85):
    """Vẽ rìu lên H. ti = hệ số cỡ (1 ≈ rìu cầm tay dài 34 logic). Trả điểm trọng tâm lưỡi (cục bộ, đã nhân ti)."""
    def P(pts):
        return [(x * ti + dx, y * ti + dy) for x, y in pts]
    w = ti ** 0.6
    if can:   # cán gỗ hơi cong, chuôi bịt đồng
        cs = muot([(0.4, 15.0), (0.0, 6.0), (-0.3, -4.0), (0.2, -14.6)], 4)
        H.phan(net_poly(P(cs), 2.4 * ti, 2.0 * ti), GIAY_TOI, vien=vien)
        for t in range(3, len(cs) - 2, 3):
            q = P([cs[t]])[0]
            H.net([(q[0] - 0.9 * ti, q[1] - 0.3 * ti), (q[0] + 0.9 * ti, q[1] + 0.5 * ti)], 0.32 * w)
        H.phan(P(tron(0.4, 15.6, 1.6, 1.3, n=10)), NGHE, vien=vien * 0.7)
        # quấn dây son dưới họng
        for y in (-5.2, -3.9):
            H.phan(P([(-1.6, y - 0.5), (1.6, y - 0.4), (1.6, y + 0.5), (-1.6, y + 0.4)]), SON, vien=0.45 * w)
    # họng tra cán (đồng) — ống ôm đầu cán, gờ mực
    hong = [(-2.0, -16.6), (2.4, -16.8), (2.6, -7.2), (-2.0, -7.0)]
    H.phan(P(hong), NGHE, vien=vien)
    for y in (-15.0, -8.6):
        H.net(P([(-2.0, y), (2.5, y)]), 0.5 * w)
    # lưỡi hia lệch: sừng trên ngắn, sừng dưới dài quặp về cán
    luoi = [(2.4, -15.8), (7.0, -17.0), (12.6, -19.6), (15.4, -17.6), (17.0, -12.0), (16.6, -5.0), (14.6, 1.0), (11.0, 5.6), (7.2, 6.4),
            (8.6, 3.6), (8.4, -1.2), (5.6, -6.0), (2.6, -8.2)]
    vl = muot(luoi, 3, kin=True)
    H.phan(P(vl), NGHE, vien=vien)
    # vệt mài sáng dọc lưỡi cắt
    ma = [(14.0, -18.0), (15.6, -12.0), (15.2, -5.0), (13.2, 0.6), (10.2, 4.4)]
    H.phan(P(net_poly(muot(ma, 3), 1.6, 0.9)), NGHE_NHAT, vien=0.0)
    H.khac(P(muot([(13.0, -17.6), (14.4, -11.8), (14.0, -4.8), (12.0, 0.6), (9.4, 4.0)], 3)), 0.32 * w, 0.2 * w)
    if hoa_van:
        # vòng tròn tiếp tuyến dọc gờ trong + chim Lạc giữa mặt lưỡi
        for i, (x, y) in enumerate(((4.6, -13.2), (7.0, -13.8), (9.4, -14.8))):
            H.khac(P(tron(x, y, 0.95, n=10) + [tron(x, y, 0.95, n=10)[0]]), 0.32 * w, het=True)
        _chim_lac_khac(_Ti(H, ti, dx, dy), 10.2, -6.0, 1.45)
    H.gach(P(vl), khoang=1.0 * max(1.0, ti * 0.6), day=0.38 * w, tu=0.6)
    H.sang_poly(P([(11.6, -18.4), (13.4, -18.6), (12.4, -17.6)]))
    return (10.0 * ti + dx, -7.0 * ti + dy)


class _Ti:
    """Bọc Hinh: nhân toạ độ (không nhân bề rộng — nơi gọi tự nhân) cho hàm khắc dùng toạ độ cục bộ."""

    def __init__(self, H, ti, dx, dy):
        self.H, self.ti, self.dx, self.dy = H, ti, dx, dy

    def khac(self, pts, w0, w1=None, wfn=None, muot_n=0, het=False):
        w = self.ti ** 0.6
        self.H.khac([(x * self.ti + self.dx, y * self.ti + self.dy) for x, y in pts], w0 * w, None if w1 is None else w1 * w, wfn, muot_n, het)


# ---------------------------------------------------------------- đạn rìu bay (xoay)

DAN_O = 112           # ô 112 px = 28 logic: rìu bay ≈ 16 logic + vệt xoáy
DAN_SO_KHUNG = 8
DAN_TI = 0.5          # rìu bay = rìu cầm tay × 0,5 (≈ 17 logic cả cán)


def _ve_dan(tr, i):
    goc = i * math.tau / DAN_SO_KHUNG
    c = DAN_O / 2
    # trọng tâm hình ≈ (6, −6) cục bộ × DAN_TI → dời để xoay quanh tâm khung
    T = Bien(c, c, K, goc=goc)
    H = Hinh(T, 0.9, seed=60 + i)
    # hai vệt xoáy mực (cung) phía sau chiều quay
    for j, r in enumerate((9.6, 7.4)):
        H.net(cung(0, 0, r, math.radians(120 + j * 180), math.radians(205 + j * 180), 10), 0, wfn=lambda t: 1.1 * math.sin(math.pi * t) ** 0.8)
    riu_xeo(H, ti=DAN_TI, dx=-7.0 * DAN_TI, dy=5.0 * DAN_TI, hoa_van=False, vien=0.8)
    H.in_len(tr)


def sinh_dan():
    ks = [KK.khung(DAN_O, DAN_O, lambda tr, i=i: _ve_dan(tr, i), seed=21) for i in range(DAN_SO_KHUNG)]
    for i, k in enumerate(ks):
        assert not KK.cham_mep(k), f"dan/riu khung {i} chạm mép"
    to = KK.to(ks, DAN_SO_KHUNG)
    rel = "dan/riu.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, khung=[DAN_O, DAN_O], khung_px=[DAN_O, DAN_O], ti_le=KK.TI_LE, cot=DAN_SO_KHUNG, hang=1, tam=[DAN_O // 2, DAN_O // 2],
                  tam_px=[DAN_O // 2, DAN_O // 2], so_khung=DAN_SO_KHUNG, hoat_canh={"xoay": list(range(DAN_SO_KHUNG))}, fps_goi_y=16,
                  ghi_chu=("Rìu Xéo bay (đạn ta, 02 §6 riu_xeo: vòng cung ra 96 px rồi về tay). Khung i = rìu xoay i × 45° theo chiều kim đồng hồ; "
                           "view lặp xoay ở fps_goi_y (16 ≈ 2 vòng/s), KHÔNG chọn khung theo hướng bay; tâm khung = vị trí đạn. Lượt về: cùng "
                           "khung (quay tiếp). MultiMesh scale ti_le như dan/lao.png. vu_khi.json riu_xeo `dan.hinh` trỏ tờ này (view chưa đọc "
                           "`hinh` — luồng C/F nối)."))
    return to


# ---------------------------------------------------------------- rìu cầm tay (vu_khi_tay hàng riu_xeo)

def ve_tay(H, cot):
    """Ô cầm tay (gốc Bien = neo_cam): cột 0 cầm — cán dựng, lưỡi trên hướng ra trước; cột 1 ném — vung chéo qua vai (lưỡi sau đầu)."""
    if cot == 0:
        riu_xeo(_Xoay(H, 0.08), ti=0.62, dx=0.0, dy=0.0, hoa_van=False, vien=0.85)
    else:
        riu_xeo(_Xoay(H, -1.05), ti=0.62, dx=0.0, dy=0.0, hoa_van=False, vien=0.85)


class _Xoay:
    """Bọc Hinh: xoay toạ độ quanh gốc (chỗ nắm)."""

    def __init__(self, H, goc):
        self.H, self.c, self.s = H, math.cos(goc), math.sin(goc)

    def _p(self, pts):
        return [(x * self.c - y * self.s, x * self.s + y * self.c) for x, y in pts]

    def phan(self, pts, mau=None, vien=None, muot_n=0):
        self.H.phan(self._p(pts), mau, vien, muot_n)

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


def sinh() -> list:
    return [("dan/riu.png", sinh_dan(), 1)]


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
