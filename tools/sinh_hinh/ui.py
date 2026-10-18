#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hình giao diện tối thiểu cho M0b (06 §3.6).

ui/num_can.png  10 × 10   Núm cần điều khiển (vòng gốc vẽ bằng draw_arc theo R, không sprite).
ui/khung_9.png  3 ô 24 × 24 ngang (đồng, xanh ngọc, vàng) — 9-slice lề 8 px mỗi phía,
                cạnh có hoa văn chu kỳ 8 px: dùng NinePatchRect axis_stretch = TILE.
"""
from __future__ import annotations

import numpy as np

import chung
import hoa_van
from bang_mau import M


def tao_num_can() -> np.ndarray:
    a = chung.moi(10, 10)
    than = chung.hinh_tron_mask(10, 10, 5, 5, 4.0)
    a[than] = M("dong_sang")
    toi = than & ~chung.hinh_tron_mask(10, 10, 4.4, 4.4, 3.6)
    a[toi] = M("dong_xin")
    sang = chung.hinh_tron_mask(10, 10, 3.6, 3.6, 1.5)
    a[sang & than] = M("dong_bong")
    # sao nhỏ giữa núm (mặt trống)
    for x, y in ((5, 4), (4, 5), (5, 5), (4, 4)):
        chung.dat(a, x, y, M("dong_bong"))
    for x, y in ((4, 3), (3, 4), (6, 4), (4, 6), (5, 3), (3, 5), (6, 5), (5, 6)):
        chung.dat(a, x, y, M("dong_xin"))
    return chung.vien(a)


BIEN_THE_KHUNG = {
    # (tối, giữa, sáng, bóng[, răng cưa + vòng góc]) — răng/vòng mặc định = sáng.
    "dong": ("dong_toi", "dong_xin", "dong_sang", "dong_bong"),
    "xanh_ngoc": ("bien_sau", "bien", "ngoc", "bot"),
    # Vàng (Thần, nút được nhấn): "sơn son thếp vàng" — răng cưa + vòng góc vàng hoa hòe trên nền đỏ son,
    # mép sáng trắng ngà. Nền đỏ (đồng: nâu tối) → phân biệt với khung đồng ngay ở cỡ thẻ (báo cáo M0b).
    "vang": ("do_son", "dong_bong", "dong_bong", "trang_nga", "vang_hoa_hoe"),
}


def _khung_9(toi: str, giua: str, sang: str, bong: str, rang: str | None = None) -> np.ndarray:
    rang = rang or sang
    S, L = 24, 8
    a = chung.moi(S, S)
    # lòng khung: tối trong suốt nhẹ (đè lên trận / màn hình)
    r, g, b, _ = M("den_than")
    a[L - 1:S - L + 1, L - 1:S - L + 1] = (r, g, b, 225)
    # dải viền: vẽ cạnh trên rồi xoay cho 4 cạnh
    canh = chung.moi(S, L)
    canh[0, :] = M("den_than")
    canh[1, :] = M(bong)
    canh[2, :] = M(sang)
    canh[3:6, :] = M(toi)
    rc = hoa_van.rang_cua(S, 3, 8)           # răng cưa chu kỳ 8 px = phần giữa → lặp liền khi TILE
    canh[3:6][rc] = M(rang)
    canh[6, :] = M(giua)
    canh[7, :] = M("den_than")
    for k in range(4):
        tam = np.rot90(np.pad(canh, ((0, S - L), (0, 0), (0, 0))), k=-k).copy()
        m = tam[:, :, 3] > 0
        a[m] = tam[m]
    # 4 góc: ô 8 × 8 vòng tròn đồng tâm (hoa văn vòng tròn tiếp tuyến)
    goc = chung.moi(L, L, M(toi))
    goc[0, :] = goc[:, 0] = M("den_than")
    vong = hoa_van.vong_tiep_tuyen(3, 1, khoang=0)
    goc[1:8, 1:8][vong] = M(rang)
    chung.dat(goc, 4, 4, M(bong))
    for k, (x, y) in enumerate(((0, 0), (S - L, 0), (S - L, S - L), (0, S - L))):
        o = np.rot90(goc, k=-k).copy()
        a[y:y + L, x:x + L] = o
    return a


def tao_khung_9() -> np.ndarray:
    return chung.luoi([_khung_9(*v) for v in BIEN_THE_KHUNG.values()], 3)


def sinh() -> list[tuple]:
    nc = tao_num_can()
    chung.luu(nc, "ui/num_can.png")
    chung.dang_ky("ui/num_can.png", khung=[10, 10], cot=1, hang=1, tam=[5, 5],
                  ghi_chu="alpha 0,45 khi vẽ (05 §3); vòng gốc R vẽ bằng draw_arc")
    k9 = tao_khung_9()
    chung.luu(k9, "ui/khung_9.png")
    chung.dang_ky("ui/khung_9.png", khung=[24, 24], cot=3, hang=1, le_9_slice=8,
                  bien_the=list(BIEN_THE_KHUNG.keys()), axis_stretch="TILE",
                  ghi_chu="ô i = biến thể i; NinePatchRect patch_margin 8 mọi phía, region_rect = ô")
    # xem thử khung giãn 120 × 56 (lặp cạnh)
    xem = []
    for i in range(3):
        o = k9[:, i * 24:(i + 1) * 24]
        xem.append(_gian_9(o, 120, 56))
    return [("num_can.png", nc, 8), ("khung_9.png (3 biến thể)", k9, 6),
            ("khung_9 giãn 120×56 ×2", np.concatenate(xem, axis=1), 2)]


def _gian_9(o: np.ndarray, w: int, h: int, L: int = 8) -> np.ndarray:
    """Mô phỏng NinePatchRect TILE để xem."""
    S = o.shape[0]
    out = chung.moi(w, h)
    for y in range(h):
        for x in range(w):
            sx = x if x < L else (S - (w - x) if x >= w - L else L + (x - L) % (S - 2 * L))
            sy = y if y < L else (S - (h - y) if y >= h - L else L + (y - L) % (S - 2 * L))
            out[y, x] = o[sy, sx]
    return out


if __name__ == "__main__":
    m = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("ui", m))
