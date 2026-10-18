#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hoa văn Đông Sơn — hàm có tham số (06 §4.1).

Mọi hàm trả **mặt nạ** numpy bool (cao, rộng) để nơi gọi tô màu theo ngữ cảnh
(cửa phòng, khung, thẻ, Mặt Trống, biểu tượng app, tranh truyện).

    vong_tiep_tuyen(r, n)        dải n vòng tròn đồng tâm nối tiếp tuyến
    rang_cua(rong, cao, buoc)    dải răng cưa (tam giác liền nhau)
    chim_lac(dai, goc)           chim Lạc mỏ dài, mào, đuôi dài, bay
    sao(n_canh, r1, r2)          sao n cánh (r1 bán kính trong, r2 ngoài)
    vanh_tron(r_ngoai, r_trong)  vành tròn (dùng xếp vòng hoa văn mặt trống)
    vach_ke(rong, cao, buoc)     các vạch song song (đường kẻ chia vành)
"""
from __future__ import annotations

import math

import numpy as np

import chung


def vong_tiep_tuyen(r: int, n: int, vong_trong: bool = True, cham: bool = True,
                    khoang: int | None = None) -> np.ndarray:
    """n vòng tròn bán kính r (px) đặt liền nhau theo chiều ngang, nối nhau bằng
    đường tiếp tuyến chéo (từ đỉnh vòng này xuống đáy vòng kế), có vòng trong
    và chấm tâm như trên trống đồng. Cao 2r+1, rộng n*(2r+1+khoang)."""
    if khoang is None:
        khoang = max(2, r)
    d = 2 * r + 1
    buoc = d + khoang
    W, H = n * buoc, d
    m = np.zeros((H, W), dtype=bool)
    trong_vong = np.zeros((H, W), dtype=bool)
    yy, xx = np.mgrid[0:H, 0:W]
    for i in range(n):
        cx = i * buoc + r + 0.5
        cy = r + 0.5
        dist = np.sqrt((xx + 0.5 - cx) ** 2 + (yy + 0.5 - cy) ** 2)
        m |= np.abs(dist - r) < 0.55
        trong_vong |= dist < r - 0.45
        if vong_trong and r >= 4:
            m |= np.abs(dist - (r - 2.2)) < 0.5
        if cham:
            m |= dist < (0.9 if r < 4 else 1.2)
    # tiếp tuyến: từ đỉnh vòng i xuống đáy vòng i+1, chỉ phần nằm ngoài lòng vòng
    a = chung.moi(W, H)
    for i in range(n - 1):
        x0 = i * buoc + r
        x1 = (i + 1) * buoc + r
        chung.duong(a, x0, 0, x1, H - 1, (255, 255, 255, 255))
    m |= (a[:, :, 3] > 0) & ~trong_vong
    return m


def rang_cua(rong: int, cao: int, buoc: int | None = None, dac: bool = True,
             dao: bool = False) -> np.ndarray:
    """Dải răng cưa: tam giác đáy `buoc`, cao `cao`, mũi chỉ lên (dao=True: chỉ xuống).
    dac=False: chỉ vẽ cạnh (nét 1 px)."""
    if buoc is None:
        buoc = cao * 2
    m = np.zeros((cao, rong), dtype=bool)
    for x in range(rong):
        t = (x % buoc) / buoc            # 0..1 trong một răng
        tam = 1.0 - abs(2 * t - 1.0)      # 0 ở mép, 1 ở mũi
        h = int(round(tam * (cao - 1))) + 1
        for y in range(cao):
            yy = y if dao else cao - 1 - y
            if dac:
                if y < h:
                    m[yy, x] = True
            else:
                if y == h - 1:
                    m[yy, x] = True
    if not dac:
        m[cao - 1 if not dao else 0, :] = True
    return m


def sao(n_canh: int, r1: float, r2: float, xoay: float = -math.pi / 2) -> np.ndarray:
    """Sao n cánh: điểm cánh ở bán kính r2, chân cánh ở r1. Tâm ở giữa ảnh vuông 2*ceil(r2)+1."""
    s = 2 * int(math.ceil(r2)) + 1
    c = s / 2.0
    diem = []
    for i in range(2 * n_canh):
        rr = r2 if i % 2 == 0 else r1
        g = xoay + i * math.pi / n_canh
        diem.append((c + rr * math.cos(g), c + rr * math.sin(g)))
    return chung.da_giac_mask(s, s, diem)


def vanh_tron(r_ngoai: float, r_trong: float, kich_thuoc: int | None = None) -> np.ndarray:
    s = kich_thuoc or (2 * int(math.ceil(r_ngoai)) + 1)
    yy, xx = np.mgrid[0:s, 0:s]
    d = np.sqrt((xx + 0.5 - s / 2) ** 2 + (yy + 0.5 - s / 2) ** 2)
    return (d <= r_ngoai) & (d > r_trong)


def vach_ke(rong: int, cao: int, buoc: int = 2, doc: bool = True) -> np.ndarray:
    m = np.zeros((cao, rong), dtype=bool)
    if doc:
        m[:, ::buoc] = True
    else:
        m[::buoc, :] = True
    return m


# ---------------------------------------------------------------------------
# Chim Lạc: dựng trong hệ toạ độ đơn vị (đuôi x=-0.5, mũi mỏ x=+0.5, mỏ hướng +x)
# rồi xoay/co theo dai. Thân thon, cổ dài, mỏ rất dài, mào lông sau đầu,
# hai cánh xoè vuốt ra sau, đuôi dài chẻ đôi — như chim Lạc bay trên trống đồng.
# ---------------------------------------------------------------------------
_CHIM_LAC_DA_GIAC: list[list[tuple[float, float]]] = [
    # thân (thoi)
    [(-0.22, 0.0), (-0.12, -0.05), (0.02, -0.055), (0.12, -0.03), (0.13, 0.01), (0.02, 0.05), (-0.12, 0.045)],
    # đầu
    [(0.20, -0.075), (0.27, -0.08), (0.30, -0.055), (0.27, -0.03), (0.20, -0.03)],
    # mỏ dài
    [(0.28, -0.07), (0.50, -0.045), (0.28, -0.035)],
    # cánh trên: mép trước cong, vuốt ngược ra sau
    [(0.06, -0.04), (0.03, -0.17), (-0.06, -0.29), (-0.20, -0.37), (-0.15, -0.26),
     (-0.12, -0.16), (-0.10, -0.05)],
    # cánh dưới (nhỏ hơn)
    [(0.04, 0.03), (0.0, 0.13), (-0.08, 0.22), (-0.19, 0.27), (-0.14, 0.17), (-0.11, 0.04)],
    # đuôi chẻ đôi
    [(-0.18, -0.02), (-0.50, -0.09), (-0.42, -0.02), (-0.20, 0.02)],
    [(-0.18, 0.0), (-0.48, 0.08), (-0.40, 0.09), (-0.16, 0.035)],
]
# Nét dày: cổ, mào (đường gấp khúc, độ dày theo đơn vị)
_CHIM_LAC_NET: list[tuple[list[tuple[float, float]], float]] = [
    ([(0.10, -0.02), (0.17, -0.045), (0.23, -0.055)], 0.045),
    ([(0.22, -0.07), (0.15, -0.13), (0.08, -0.16)], 0.022),
    ([(0.21, -0.06), (0.12, -0.10), (0.05, -0.11)], 0.022),
]


def chim_lac(dai: int, goc: float = 0.0, day: float = 1.0) -> np.ndarray:
    """Chim Lạc dài `dai` px (từ đuôi tới mũi mỏ), xoay `goc` radian (0 = bay sang phải).
    day > 1 làm hình mập lên theo chiều ngang thân (dùng khi vẽ rất nhỏ)."""
    s = int(dai * 1.2) + 4
    c = s / 2.0
    cg, sg = math.cos(goc), math.sin(goc)
    k = float(dai)

    def bien(x: float, y: float) -> tuple[float, float]:
        x0, y0 = x * k, (y + 0.03) * k * day
        return (c + x0 * cg - y0 * sg, c + x0 * sg + y0 * cg)

    m = np.zeros((s, s), dtype=bool)
    for poly in _CHIM_LAC_DA_GIAC:
        m |= chung.da_giac_mask(s, s, [bien(x, y) for x, y in poly])
    for diem, d in _CHIM_LAC_NET:
        m |= chung.doan_day_mask(s, s, [bien(x, y) for x, y in diem], max(1.0, d * k * day))
    return _cat_vua(m)


def _cat_vua(m: np.ndarray) -> np.ndarray:
    ys, xs = np.nonzero(m)
    if len(xs) == 0:
        return m
    return m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def to_mau(m: np.ndarray, mau: tuple[int, int, int, int]) -> np.ndarray:
    a = chung.moi(m.shape[1], m.shape[0])
    a[m] = mau
    return a


def mau_thu() -> list[tuple[str, np.ndarray]]:
    """Các mẫu hoa văn cho tờ tổng hợp."""
    from bang_mau import M
    d = M("dong_sang")
    return [
        ("vong_tiep_tuyen(3,6)", to_mau(vong_tiep_tuyen(3, 6), d)),
        ("vong_tiep_tuyen(6,4)", to_mau(vong_tiep_tuyen(6, 4), d)),
        ("rang_cua(48,4)", to_mau(rang_cua(48, 4), d)),
        ("rang_cua(48,6,nét)", to_mau(rang_cua(48, 6, dac=False), d)),
        ("chim_lac(16,0)", to_mau(chim_lac(16, day=1.3), d)),
        ("chim_lac(32,0)", to_mau(chim_lac(32), d)),
        ("chim_lac(48,-0.3)", to_mau(chim_lac(48, -0.3), d)),
        ("sao(14,6,15)", to_mau(sao(14, 6, 15), M("vang_hoa_hoe"))),
        ("sao(8,2,5)", to_mau(sao(8, 2, 5), M("vang_hoa_hoe"))),
    ]


if __name__ == "__main__":
    print(chung.tong_hop("hoa_van", mau_thu()))
