#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Tranh truyện 256 × 192 (06 §5). M0b: mẫu t2_ba_khuc — cổng duyệt lối tranh.

Lối KHẮC GỖ (mặc định): bóng đen than in trên nền giấy điệp, mảng phẳng đỏ son / vàng hoa hoè /
xanh chàm, nét viền 2 px, nhiễu hạt giấy điệp 4% + ánh nhũ nhẹ, mực in mòn (vài hạt giấy lộ
trong mảng đen). Nhân vật dạng BÓNG, không vẽ chi tiết mặt người.
Phương án BÓNG ĐEN THUẦN: chỉ den_than + do_son trên giấy điệp — để so (06 §5: nếu khắc gỗ
trông như clip-art thì chuyển hẳn sang bóng đen).

Hàm vẽ mảnh hình học: giay_diep, khung_in, mat_troi, may, nui, song, ca_tinh, bong_nguoi,
khoi_sat_nung, ghenh_da (cay_co_thu để dành cho t5–t8, M4).

Đầu ra: godot/assets/tranh/t2_ba_khuc.png (lối đang chọn LOI_TRANH)
        tools/out/t2_ba_khuc_khac_go.png, tools/out/t2_ba_khuc_bong_den.png, tools/out/so_sanh_t2.png
"""
from __future__ import annotations

import math

from dataclasses import dataclass

import numpy as np
from scipy import ndimage

import chung
from bang_mau import M, hex_rgb

W, H = 256, 192
LOI_TRANH = "khac_go"     # "khac_go" | "bong_den" — đổi sau khi agent mỹ thuật + chủ dự án chốt (M0b)

GIAY_TOI = (226, 214, 186, 255)   # hạt giấy sẫm (nhiễu)
NHU = M("trang_nga")               # ánh nhũ vỏ điệp


@dataclass
class BangTranh:
    """Màu theo lối tranh. None = để giấy."""
    muc: tuple
    do: tuple
    vang: tuple | None
    cham: tuple | None
    giay: tuple


def bang(loi: str) -> BangTranh:
    if loi == "bong_den":
        return BangTranh(M("den_than"), M("do_son"), None, None, M("giay_diep"))
    return BangTranh(M("den_than"), M("do_son"), M("vang_hoa_hoe"), M("xanh_cham"), M("giay_diep"))


# ---------------------------------------------------------------------------
# Tiện ích mặt nạ
# ---------------------------------------------------------------------------
def mn() -> np.ndarray:
    return np.zeros((H, W), dtype=bool)


def vien_mask(m: np.ndarray, day: int = 2) -> np.ndarray:
    """Phần viền dày `day` px phía trong mặt nạ."""
    return m & ~ndimage.binary_erosion(m, iterations=day, border_value=1)


def da_giac(diem) -> np.ndarray:
    return chung.da_giac_mask(W, H, diem)


def ong(diem: list[tuple[float, float]], ban_kinh) -> np.ndarray:
    """Ống tròn dọc đường gấp khúc (hợp các đĩa), bán kính theo tham số t∈[0,1] hoặc số."""
    m = mn()
    yy, xx = np.mgrid[0:H, 0:W]
    dai = [0.0]
    for i in range(1, len(diem)):
        dai.append(dai[-1] + math.dist(diem[i - 1], diem[i]))
    tong = dai[-1] or 1.0
    for i in range(len(diem) - 1):
        (x0, y0), (x1, y1) = diem[i], diem[i + 1]
        n = max(2, int(math.dist(diem[i], diem[i + 1]) / 1.0))
        for k in range(n + 1):
            u = k / n
            x, y = x0 + (x1 - x0) * u, y0 + (y1 - y0) * u
            t = (dai[i] + u * (dai[i + 1] - dai[i])) / tong
            r = ban_kinh(t) if callable(ban_kinh) else ban_kinh
            m |= (xx + 0.5 - x) ** 2 + (yy + 0.5 - y) ** 2 <= r * r
    return m


def bezier(p: list[tuple[float, float]], n: int = 40) -> list[tuple[float, float]]:
    """Đường Bézier bậc tuỳ ý (de Casteljau)."""
    out = []
    for i in range(n + 1):
        t = i / n
        q = list(p)
        while len(q) > 1:
            q = [((1 - t) * a[0] + t * b[0], (1 - t) * a[1] + t * b[1]) for a, b in zip(q, q[1:])]
        out.append(q[0])
    return out


def net(diem, day: float = 2.0) -> np.ndarray:
    return chung.doan_day_mask(W, H, diem, day)


def tron(cx: float, cy: float, r: float, ry: float | None = None) -> np.ndarray:
    return chung.hinh_tron_mask(W, H, cx, cy, r, ry)


def rung(diem, bien_do: float, seed: int) -> list[tuple[float, float]]:
    """Làm rung nhẹ mép (nét khắc tay, không thẳng như máy)."""
    g = chung.rng(seed)
    return [(x + g.uniform(-bien_do, bien_do), y + g.uniform(-bien_do, bien_do)) for x, y in diem]


class Tranh:
    def __init__(self, b: BangTranh, trong_suot: bool = False):
        self.b = b
        self.a = chung.moi(W, H) if trong_suot else chung.moi(W, H, b.giay)

    def to(self, m: np.ndarray, mau) -> None:
        if mau is not None:
            self.a[m] = mau

    def mang(self, m: np.ndarray, mau, day: int = 2) -> None:
        """Mảng phẳng màu (hoặc giấy nếu None) + viền mực `day` px."""
        if mau is None:
            mau = self.b.giay
        self.a[m] = mau
        self.a[vien_mask(m, day)] = self.b.muc

    def muc(self, m: np.ndarray) -> None:
        self.a[m] = self.b.muc

    def khac(self, m: np.ndarray) -> None:
        """Khắc: đục giấy lộ ra."""
        self.a[m] = self.b.giay


# ---------------------------------------------------------------------------
# Mảnh hình
# ---------------------------------------------------------------------------
def giay_diep(t: Tranh, seed: int = 1) -> None:
    """Nhiễu hạt giấy điệp 4% + ánh nhũ (vảy điệp lấp lánh) thưa — chỉ trên phần giấy."""
    g = chung.rng(seed)
    giay = np.all(t.a == t.b.giay, axis=2)
    r = g.random((H, W))
    t.a[giay & (r < 0.04)] = GIAY_TOI
    nhu = giay & (r > 0.985)
    t.a[nhu] = NHU
    # mực in mòn: vài hạt giấy lộ trong mảng đen, mảng màu
    r2 = g.random((H, W))
    muc = np.all(t.a == t.b.muc, axis=2)
    t.a[muc & (r2 < 0.018)] = GIAY_TOI


def khung_in(t: Tranh) -> None:
    """Khung bản in: viền ngoài 2 px + chỉ trong 1 px."""
    m = mn()
    m[3:5, 3:W - 3] = m[H - 5:H - 3, 3:W - 3] = True
    m[3:H - 3, 3:5] = m[3:H - 3, W - 5:W - 3] = True
    m[7, 7:W - 7] = m[H - 8, 7:W - 7] = True
    m[7:H - 7, 7] = m[7:H - 7, W - 8] = True
    t.muc(m)


def mat_troi(t: Tranh, cx: float, cy: float, r: float) -> None:
    """Mặt trời đỏ son, giữa khắc sao 14 cánh (hoa văn mặt trống), vành tia răng cưa."""
    import hoa_van
    tia = mn()
    for i in range(28):
        g = i * math.pi / 14
        r1 = r + (5 if i % 2 == 0 else 2.5)
        tia |= da_giac([(cx + math.cos(g - 0.06) * (r - 1), cy + math.sin(g - 0.06) * (r - 1)),
                        (cx + math.cos(g) * r1, cy + math.sin(g) * r1),
                        (cx + math.cos(g + 0.06) * (r - 1), cy + math.sin(g + 0.06) * (r - 1))])
    t.muc(tia)
    dia = tron(cx, cy, r)
    t.mang(dia, t.b.do, 2)
    s = hoa_van.sao(14, r * 0.28, r * 0.72)
    n = s.shape[0]
    x0, y0 = int(round(cx - n / 2)), int(round(cy - n / 2))
    m = mn()
    m[y0:y0 + n, x0:x0 + n] = s
    t.to(m & dia, t.b.vang if t.b.vang is not None else t.b.giay)
    t.muc(tron(cx, cy, r * 0.2))


def may(t: Tranh, cx: float, cy: float, k: float = 1.0) -> None:
    """Mây cuộn kiểu tranh dân gian: ba cụm tròn trên chân phẳng, hai cụm có xoắn; lòng giấy, viền mực."""
    cum = [(-11, -1, 6.0), (0, -4, 8.0), (11, -1, 6.0)]
    m = tron(cx, cy + 2 * k, 17 * k, 4.5 * k)
    for dx, dy, r in cum:
        m |= tron(cx + dx * k, cy + dy * k, r * k)
    m &= ~(np.mgrid[0:H, 0:W][0] > cy + 4 * k)        # chân mây phẳng
    t.mang(m, None, 2)
    for dx, dy, r in (cum[0], cum[1]):
        x, y, rr = cx + dx * k, cy + dy * k, r * k * 0.62
        xo = [(x + math.cos(a) * rr * (1 - a / 9), y + math.sin(a) * rr * (1 - a / 9))
              for a in np.linspace(-math.pi * 0.9, math.pi * 1.4, 16)]
        t.muc(net(xo, 1.5) & m)


def nui(t: Tranh, dinh: list[tuple[float, float]], day_y: float, seed: int = 3) -> np.ndarray:
    """Dãy núi phẳng màu chàm, viền mực, khắc vân núi song song sườn."""
    diem = [(dinh[0][0] - 14, day_y)] + dinh + [(dinh[-1][0] + 14, day_y)]
    m = da_giac(rung(diem, 0.6, seed))
    t.mang(m, t.b.cham if t.b.cham is not None else t.b.muc, 2)
    # vân núi: vạch chéo giấy (lối khắc) hoặc mực (khi núi là mảng giấy)
    van = mn()
    for (x, y) in dinh:
        for k in range(1, 4):
            van |= net([(x - 2, y + 4 * k), (x - 5 - 2 * k, y + 7 + 4 * k)], 1.2)
            van |= net([(x + 2, y + 4 * k), (x + 4 + 2 * k, y + 8 + 4 * k)], 1.2)
    van &= ndimage.binary_erosion(m, iterations=2)
    t.khac(van)
    return m


def song(t: Tranh, y_mat: float, y_day: float, seed: int = 5) -> np.ndarray:
    """Biển: các hàng sóng lượn, đỉnh sóng có móc cuộn xoắn (gần thì to, xa thì nhỏ).
    Khắc gỗ: lòng biển chàm, vạch sóng mực, bọt giấy dưới móc. Bóng đen: lòng giấy, vạch mực."""
    yy, xx = np.mgrid[0:H, 0:W]
    mat = y_mat + 1.5 * np.sin(xx / 9.0)
    m = (yy >= mat) & (yy < y_day)
    t.to(m, t.b.cham if t.b.cham is not None else t.b.giay)
    vach = mn()
    bot = mn()
    hang = 0
    y = y_mat + 5
    while y < y_day + 8:
        bien_do = 1.6 + hang * 0.7
        chu_ky = 22 + hang * 6
        pha = hang * 2.3
        diem = [(x, y + bien_do * math.sin(2 * math.pi * x / chu_ky + pha)) for x in range(-4, W + 5, 2)]
        vach |= net(diem, 1.6 + min(hang, 3) * 0.15)
        # móc cuộn ở đỉnh sóng (điểm sin = -1)
        r = 2.4 + hang * 0.55
        x0 = (-pha - math.pi / 2) * chu_ky / (2 * math.pi)
        while x0 < W + chu_ky:
            if x0 > -chu_ky:
                yc = y - bien_do
                xo = [(x0 + r * 0.9 + r * math.cos(a) * (1.15 - a / 8), yc - r + r * math.sin(a) * (1.15 - a / 8))
                      for a in np.linspace(math.pi * 0.95, math.pi * 2.9, 14)]
                vach |= net([(x0 - r * 0.6, yc + 0.6)] + xo, 1.5)
                bot |= tron(x0 + r * 0.9, yc - r * 0.95, r * 0.55)
            x0 += chu_ky
        y += 7 + hang * 2.6
        hang += 1
    if t.b.cham is not None:
        t.khac(bot & m)
    t.muc(vach & m)
    t.muc(net([(x, y_mat + 1.5 * math.sin(x / 9.0)) for x in range(-2, W + 3, 2)], 2.0))
    return m


def ghenh_da(t: Tranh, diem: list[tuple[float, float]], seed: int = 9) -> np.ndarray:
    """Ghềnh đá: khối mực, khắc vân đá ngang."""
    m = da_giac(rung(diem, 0.8, seed))
    t.muc(m)
    van = mn()
    g = chung.rng(seed)
    ys, xs = np.nonzero(m)
    for _ in range(9):
        x = g.uniform(xs.min() + 6, xs.max() - 10)
        y = g.uniform(ys.min() + 5, ys.max() - 4)
        van |= net([(x, y), (x + g.uniform(6, 14), y + g.uniform(-1.5, 1.5))], 1.2)
    t.khac(van & ndimage.binary_erosion(m, iterations=2))
    return m


XUONG_CA = bezier([(122, 96), (150, 68), (172, 62), (192, 90), (210, 104), (228, 90), (236, 54)], 80)
CHEM_CA = (32, 56)          # chỉ số điểm xương ở hai nhát chém
DICH_KHUC = ((0, 0), (4, -6), (8, -13))   # dời ba khúc rời nhau (đầu, thân, đuôi)


def _r_ca(tt: float) -> float:
    if tt < 0.10:
        return 15.0
    return 12.5 * (1 - tt) ** 0.8 + 3.0


def ca_tinh(t: Tranh, y_nuoc: float, khuc: bool = True) -> dict:
    """Ngư Tinh: cá thành tinh mình dài, thân nhiều đốt như rết, vây lưng gai, chân rết dưới bụng,
    đầu há miệng quay sang trái. khuc=True: bị chém làm ba khúc rời nhau, mặt cắt đỏ son.
    Vẽ lên lớp riêng rồi tách khúc theo xương, dời từng khúc, cắt phần chìm dưới nước."""
    xuong = XUONG_CA
    L = Tranh(t.b, trong_suot=True)
    than = ong(xuong[6:], _r_ca)
    # vây lưng: gai tam giác dọc sống lưng
    vay = mn()
    for i in range(10, len(xuong) - 6, 5):
        (x0, y0), (x1, y1) = xuong[i], xuong[i + 2]
        dx, dy = x1 - x0, y1 - y0
        Ld = math.hypot(dx, dy) or 1
        nx, ny = dy / Ld, -dx / Ld
        if ny > 0:
            nx, ny = -nx, -ny
        rr = _r_ca(i / len(xuong))
        h = rr * 0.9 + 3
        vay |= da_giac([(x0 + nx * rr * 0.7, y0 + ny * rr * 0.7),
                        (x0 + nx * (rr + h) - dx * 0.6, y0 + ny * (rr + h) - dy * 0.6),
                        (x1 + nx * rr * 0.7, y1 + ny * rr * 0.7)])
    xe, ye = xuong[-1]
    duoi = da_giac([(xe - 5, ye + 6), (xe - 17, ye - 14), (xe - 3, ye - 5), (xe + 1, ye - 20), (xe + 5, ye + 4)])
    ham_tren = da_giac([(152, 70), (138, 72), (106, 80), (100, 84), (112, 88), (130, 89), (150, 88)])
    ham_duoi = da_giac([(150, 92), (130, 94), (114, 98), (102, 108), (110, 110), (134, 106), (152, 104)])
    dau = ham_tren | ham_duoi | tron(146, 88, 14, 15)
    khoang_mieng = da_giac([(98, 86), (134, 90), (98, 102)])
    dau &= ~khoang_mieng
    toan = than | vay | duoi | dau
    L.muc(toan)
    # lòng miệng đỏ rực
    L.mang(da_giac([(108, 86), (134, 90), (110, 101)]) & ~toan, t.b.do, 1)
    rang = mn()
    for x in range(104, 132, 5):
        y_tren = 84 + (x - 104) * 0.17
        rang |= da_giac([(x, y_tren + 1), (x + 3.5, y_tren + 1.6), (x + 1.8, y_tren + 5)])
        y_duoi = 103 - (x - 104) * 0.4
        rang |= da_giac([(x + 1, y_duoi), (x + 4.5, y_duoi - 0.6), (x + 2.4, y_duoi - 4.4)])
    L.khac(rang)
    # mắt
    L.khac(tron(144, 80, 4.6))
    L.to(tron(144, 80, 3.0), t.b.do)
    L.muc(tron(144.6, 80, 1.3))
    # mang: ba vạch cong sau đầu
    for k in range(3):
        cx = 156 + k * 4
        L.khac(net([(cx + 2.2 * math.cos(a), 86 + 9 * math.sin(a)) for a in np.linspace(-1.3, 1.3, 9)], 1.3) & toan)
    # đốt thân: vạch khắc ngang thân mỗi 4 điểm xương + đường sườn dọc
    dot = mn()
    for i in range(16, len(xuong) - 3, 4):
        (x0, y0), (x1, y1) = xuong[i], xuong[i + 1]
        dx, dy = x1 - x0, y1 - y0
        Ld = math.hypot(dx, dy) or 1
        nx, ny = -dy / Ld, dx / Ld
        rr = _r_ca(i / len(xuong)) - 2.5
        # vạch cong nhẹ về phía đầu
        dot |= net([(x0 - nx * rr + dx / Ld * 1.2, y0 - ny * rr + dy / Ld * 1.2), (x0, y0),
                    (x0 + nx * rr + dx / Ld * 1.2, y0 + ny * rr + dy / Ld * 1.2)], 1.2)
    suon = []
    for i in range(14, len(xuong) - 2):
        (x0, y0), (x1, y1) = xuong[i], xuong[i + 1]
        dx, dy = x1 - x0, y1 - y0
        Ld = math.hypot(dx, dy) or 1
        nx, ny = -dy / Ld, dx / Ld
        if ny > 0:
            nx, ny = -nx, -ny
        rr = _r_ca(i / len(xuong)) * 0.45
        suon.append((x0 + nx * rr, y0 + ny * rr))
    dot |= net(suon, 1.1)
    L.khac(dot & ndimage.binary_erosion(than, iterations=2))
    # chân rết: vạch mực mảnh dưới bụng
    chan = mn()
    for i in range(18, len(xuong) - 6, 3):
        (x0, y0), (x1, y1) = xuong[i], xuong[i + 1]
        dx, dy = x1 - x0, y1 - y0
        Ld = math.hypot(dx, dy) or 1
        nx, ny = -dy / Ld, dx / Ld
        if ny < 0:
            nx, ny = -nx, -ny
        rr = _r_ca(i / len(xuong))
        bx, by = x0 + nx * rr * 0.9, y0 + ny * rr * 0.9
        chan |= net([(bx, by), (bx + nx * 6 - dx / Ld * 3, by + ny * 6 - dy / Ld * 3),
                     (bx + nx * 8 - dx / Ld * 7, by + ny * 9)], 1.3)
    L.muc(chan)

    # --- tách khúc theo xương
    dac = L.a[:, :, 3] > 0
    ys, xs = np.nonzero(dac)
    pts = np.array(xuong)
    nhan = np.zeros((H, W), dtype=int)
    d2 = (xs[:, None] + 0.5 - pts[None, :, 0]) ** 2 + (ys[:, None] + 0.5 - pts[None, :, 1]) ** 2
    gan = d2.argmin(axis=1)
    k1, k2 = CHEM_CA if khuc else (10 ** 6, 10 ** 6)
    nhan[ys, xs] = np.where(gan < k1, 0, np.where(gan < k2, 1, 2))
    yy, xx = np.mgrid[0:H, 0:W]
    duoi_nuoc = yy > (y_nuoc + 1.5 * np.sin(xx / 9.0))
    ve = mn()
    for kh in range(3):
        m_kh = dac & (nhan == kh)
        if not m_kh.any():
            continue
        dx, dy = DICH_KHUC[kh] if khuc else (0, 0)
        lop = np.zeros_like(L.a)
        lop[m_kh] = L.a[m_kh]
        if khuc:
            # mặt cắt đỏ son: dải 2 px sát mép cắt của khúc
            for kc, ben in ((k1, 1 if kh == 1 else (0 if kh == 0 else -1)), (k2, 1 if kh == 2 else (0 if kh == 1 else -1))):
                if ben < 0:
                    continue
                (x0, y0) = xuong[kc]
                (x1, y1) = xuong[kc + 1]
                ux, uy = x1 - x0, y1 - y0
                Ld = math.hypot(ux, uy) or 1
                ux, uy = ux / Ld, uy / Ld
                sd = (xx + 0.5 - x0) * ux + (yy + 0.5 - y0) * uy     # khoảng cách có dấu tới mặt cắt
                khe = np.abs(sd) < 1.6
                lop[khe & m_kh] = 0                                     # khe chém
                mat_cat = m_kh & ~khe & (np.abs(sd) < 4.0) & (lop[:, :, 3] > 0)
                lop[mat_cat] = t.b.do
        lop = np.roll(np.roll(lop, dy, axis=0), dx, axis=1)
        m_moi = (lop[:, :, 3] > 0) & ~duoi_nuoc & ~ve
        t.a[m_moi] = lop[m_moi]
        ve |= m_moi
    if khuc:
        # vệt chém: hai đường mực vút chéo qua khe, như nét kiếm
        for kc in (k1, k2):
            (x0, y0) = xuong[kc]
            (x1, y1) = xuong[kc + 1]
            ux, uy = x1 - x0, y1 - y0
            Ld = math.hypot(ux, uy) or 1
            nx, ny = -uy / Ld, ux / Ld
            rr = _r_ca(kc / len(xuong)) + 6
            cx, cy = x0 + 2, y0 - 3
            for s_ in (-1, 1):
                a0 = (cx + s_ * nx * rr, cy + s_ * ny * rr)
                a1 = (cx + s_ * nx * (rr + 9), cy + s_ * ny * (rr + 9))
                t.muc(net([a0, a1], 1.6) & ~ve)
    return {"mieng": (118, 92), "ve": ve}


def bong_nguoi(t: Tranh, tu_the: str, goc: tuple[float, float], k: float = 1.0) -> dict:
    """Bóng người kiểu người Đông Sơn: tóc búi cắm lông chim, áo choàng lông vũ xẻ tua,
    váy lông chim viền răng cưa. tu_the: 'nem' (vừa ném, tay trước duỗi, tay sau giơ kiếm).
    goc = điểm giữa hai bàn chân. Trả toạ độ bàn tay trước."""
    ox, oy = goc

    def P(x: float, y: float) -> tuple[float, float]:
        return (ox + x * k, oy + y * k)

    m = mn()
    # chân: chân trước co (lao người), chân sau duỗi
    m |= ong([P(4, -24), P(14, -14), P(18, 0)], 2.8 * k)
    m |= ong([P(-3, -24), P(-13, -12), P(-24, 0)], 2.6 * k)
    m |= da_giac([P(14, 0), P(23, 0), P(22, -2.5), P(15, -3)])
    m |= da_giac([P(-27, 0), P(-19, 0), P(-21, -3), P(-27, -2)])
    # váy lông chim: hình thang loe, mép dưới răng cưa
    vay = [P(-8, -38), P(8, -40)]
    for i in range(7):
        x = 12 - i * 4.2
        vay.append(P(x, -24 + (2.5 if i % 2 == 0 else -1.5)))
    vay.append(P(-14, -25))
    m |= da_giac(vay)
    # thân nghiêng về trước
    m |= da_giac([P(-7, -39), P(8, -41), P(12, -58), P(-2, -60)])
    # đầu + búi + lông chim cắm búi
    m |= tron(*P(6, -66), 6.2 * k)
    m |= tron(*P(1, -73), 3.6 * k)
    # ba lông chim dài cong ra sau (hình lá thon, giữa phình)
    for (dx, dy) in ((-17, -90), (-9, -96), (-1, -96)):
        m |= ong(bezier([P(1, -74), P(dx * 0.4 + 1, (dy - 74) * 0.55 - 8 * 0), P(dx, dy)], 16),
                 lambda tt: (1.2 + 2.0 * math.sin(math.pi * min(1.0, tt * 1.1))) * k)
    # áo choàng lông vũ bay ra sau
    choang = [P(-1, -58), P(-14, -55), P(-26, -50), P(-23, -47), P(-32, -44), P(-25, -42), P(-31, -37),
              P(-21, -37), P(-24, -32), P(-12, -36), P(-6, -40)]
    m |= da_giac(choang)
    # tay trước duỗi về phía trước-trên (vừa buông khối sắt)
    m |= ong([P(9, -56), P(21, -60), P(33, -66)], 2.4 * k)
    m |= tron(*P(34.5, -67), 2.8 * k)
    # tay sau giơ cao cầm kiếm đồng
    m |= ong([P(-1, -56), P(-10, -64), P(-12, -76)], 2.4 * k)
    m |= tron(*P(-12, -77), 2.8 * k)
    kiem = ong([P(-12, -78), P(-17, -104)], 1.6 * k) | da_giac([P(-15.5, -104), P(-18.5, -110), P(-19, -103)])
    chuoi = net([P(-17, -80), P(-7, -76)], 2.0 * k)
    m |= kiem | chuoi
    t.muc(m)
    # dải đai đỏ son ở thắt lưng + vòng đồng tay (mảng phẳng màu trong bóng)
    dai = da_giac([P(-8, -36), P(9, -38), P(10, -42), P(-7, -40)])
    t.to(dai, t.b.do)
    vong = ong([P(24, -61.5), P(26, -62.6)], 1.9 * k)
    t.to(vong, t.b.vang if t.b.vang is not None else t.b.do)
    # khắc: sống kiếm + đường lông áo choàng
    t.khac(net([P(-12.6, -82), P(-16.4, -102)], 0.9))
    for i in range(3):
        t.khac(net([P(-6 - i * 5, -52 + i * 1), P(-14 - i * 5, -46 + i * 2)], 1.0) & m)
    return {"tay": P(35, -67)}


def khoi_sat_nung(t: Tranh, x: float, y: float, tu: tuple[float, float]) -> None:
    """Khối sắt nung đã bay vào miệng: lõi vàng, vành đỏ son, viền mực, tia nóng toả;
    vệt bay chấm gạch vồng từ tay người ném tới miệng."""
    (x0, y0) = tu
    # vệt gió: ba vạch ngắn song song phía sau khối (hướng về tay người ném)
    for k in range(3):
        dy = (k - 1) * 4
        t.muc(net([(x - 22 - 3 * abs(k - 1), y + dy - 1), (x - 13, y + dy)], 1.6))
    tia = mn()
    for i in range(8):
        g = i * math.pi / 4 + 0.3
        tia |= net([(x + math.cos(g) * 8, y + math.sin(g) * 8), (x + math.cos(g) * 12, y + math.sin(g) * 12)], 1.6)
    t.to(tia, t.b.vang if t.b.vang is not None else t.b.do)
    khoi = da_giac([(x - 6, y - 5), (x + 5, y - 6), (x + 7, y + 4), (x - 4, y + 6)])
    t.mang(khoi, t.b.do, 2)
    loi = da_giac([(x - 2.5, y - 2.5), (x + 2.5, y - 3), (x + 3.5, y + 1.5), (x - 1.5, y + 2.5)])
    t.to(loi, t.b.vang if t.b.vang is not None else t.b.giay)


def bot_song(t: Tranh, cx: float, cy: float, rong: float, seed: int) -> None:
    """Bọt tung quanh chỗ thân cá nhô lên khỏi nước: các lưỡi bọt giấy viền mực."""
    g = chung.rng(seed)
    m = mn()
    for i in range(5):
        x = cx - rong / 2 + rong * (i + 0.5) / 5 + g.uniform(-1.5, 1.5)
        h = g.uniform(5, 9)
        m |= da_giac([(x - 3.2, cy + 1), (x - 1, cy - h), (x + 0.5, cy - h * 0.6), (x + 3.2, cy + 1)])
    m |= tron(cx, cy + 1, rong / 2 + 1, 3.0)
    t.mang(m, None, 1)


# ---------------------------------------------------------------------------
# Tranh t2
# ---------------------------------------------------------------------------
Y_NUOC = 112


def t2_ba_khuc(loi: str) -> np.ndarray:
    t = Tranh(bang(loi))
    mat_troi(t, 190, 33, 12)
    may(t, 54, 32, 1.0)
    may(t, 124, 24, 0.7)
    song(t, Y_NUOC, H, seed=5)
    ca = ca_tinh(t, Y_NUOC, khuc=True)
    # bọt ở các chỗ thân trồi khỏi nước
    for (cx, w, s) in ((170, 18, 1), (214, 16, 2), (238, 10, 3)):
        bot_song(t, cx, Y_NUOC + 1, w, s)
    ghenh_da(t, [(8, 158), (18, 150), (40, 146), (70, 148), (92, 156), (98, 184), (8, 184)], seed=9)
    # Long Quân: viền giấy 1 px quanh bóng để tách khỏi ghềnh đá (lối in khắc)
    tam = Tranh(t.b, trong_suot=True)
    nv = bong_nguoi(tam, "nem", (46, 148), 0.95)
    bong = tam.a[:, :, 3] > 0
    halo = ndimage.binary_dilation(bong, iterations=1) & ~bong
    t.khac(halo & np.all(t.a == t.b.muc, axis=2))
    t.a[bong] = tam.a[bong]
    khoi_sat_nung(t, ca["mieng"][0], ca["mieng"][1], nv["tay"])
    bot_song(t, 97, 162, 12, 7)
    # ngoài khung in là lề giấy
    le = np.ones((H, W), dtype=bool)
    le[8:H - 8, 8:W - 8] = False
    t.a[le] = t.b.giay
    giay_diep(t, seed=11)
    khung_in(t)
    return t.a


def sinh() -> list[tuple]:
    out = []
    anh = {}
    for loi in ("khac_go", "bong_den"):
        a = t2_ba_khuc(loi)
        anh[loi] = a
        chung.luu_out(a, f"t2_ba_khuc_{loi}.png")
        out.append((f"t2_ba_khuc — {loi} (×2)", a, 2))
    chung.luu(anh[LOI_TRANH], "tranh/t2_ba_khuc.png")
    chung.dang_ky("tranh/t2_ba_khuc.png", khung=[W, H], loi=LOI_TRANH,
                  ghi_chu="mẫu duyệt M0b; phương án còn lại ở tools/out/t2_ba_khuc_<loi>.png")
    ss = np.concatenate([anh["khac_go"], chung.moi(8, H), anh["bong_den"]], axis=1)
    chung.luu_out(chung.phong_to(ss, 2), "so_sanh_t2.png")
    out.append(("cỡ thật", ss, 1))
    return out


if __name__ == "__main__":
    m = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("tranh", m, rong_toi_da=1100))

