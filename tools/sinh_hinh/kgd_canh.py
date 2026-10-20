#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Cảnh khắc gỗ cho nền phòng (luồng D2) — công cụ RASTER: mặt nạ mềm theo ô, khối 3/4 (đá, vách), nước chàm đục sóng
Đông Sơn, bọt bờ, cát, gạch bóng. Dùng lõi in chung `kg_khac.Tranh` (luồng D), không sửa lõi.

Quy ước: toạ độ là px texture của tờ nền (×4 so với px logic). Mặt nạ là mảng float32 [0, 1] cỡ cả tờ.
Mọi ngẫu nhiên theo seed — chạy lại ra đúng ảnh cũ.
"""
from __future__ import annotations

import math
import random

import cv2
import numpy as np
from scipy import ndimage

from kg_khac import Ve, cung, muot, net_poly, nhieu_muot, run, xoan
from kg_mau import CHAM, CHAM_NHAT, GIAY, GIAY_TOI, MUC, NGHE_NHAT, TRANG

GACH = -0.785   # nét gạch "/" (HUONG §3: bóng dưới-phải, ánh sáng trên-trái)


# ---------------------------------------------------------------- mặt nạ

def nguong_mem(b: np.ndarray, sigma: float, muc: float = 0.5) -> np.ndarray:
    """Ngưỡng mềm của ảnh đã làm mờ (khử răng cưa ~1,5 px)."""
    k = sigma * 2.5066 / 1.5
    return np.clip((b - muc) * k + 0.5, 0, 1).astype(np.float32)


def mem(m: np.ndarray, sigma: float, nhieu: np.ndarray | None = None, bien: float = 0.0, muc: float = 0.5) -> np.ndarray:
    """Làm mép hữu cơ: mờ Gauss + nhiễu tầng thấp rồi ngưỡng. Mép thẳng giữ nguyên chỗ, góc lồi tròn lại."""
    b = ndimage.gaussian_filter(m.astype(np.float32), sigma, mode="nearest")
    if nhieu is not None and bien:
        b = b + (nhieu - 0.5) * bien * 4 * b * (1 - b)
    return nguong_mem(b, sigma, muc)


def dich(m: np.ndarray, dx: int, dy: int, lap: bool = True) -> np.ndarray:
    """out[y, x] = m[y − dy, x − dx] (dời nội dung +dx, +dy); mép lặp lại giá trị biên (lap) hoặc 0."""
    h, w = m.shape[:2]
    pad = ((abs(dy), abs(dy)), (abs(dx), abs(dx))) + (((0, 0),) if m.ndim == 3 else ())
    p = np.pad(m, pad, mode="edge" if lap else "constant")
    y0 = abs(dy) - dy
    x0 = abs(dx) - dx
    return p[y0:y0 + h, x0:x0 + w]


def keo_len(m: np.ndarray, cao: int) -> np.ndarray:
    """S[y] = max(m[y .. y+cao]) — khối kéo dài lên trên `cao` px (mặt trước khối 3/4)."""
    if cao <= 0:
        return m.copy()
    n = cao + 1
    return ndimage.maximum_filter1d(m, size=n, axis=0, origin=-(n // 2), mode="nearest")


def co_lai(m: np.ndarray, r: int) -> np.ndarray:
    if r <= 0:
        return m
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    fp = (xx * xx + yy * yy) <= r * r
    return ndimage.grey_erosion(m, footprint=fp, mode="nearest")


def no_ra(m: np.ndarray, r: int) -> np.ndarray:
    if r <= 0:
        return m
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    fp = (xx * xx + yy * yy) <= r * r
    return ndimage.grey_dilation(m, footprint=fp, mode="nearest")


def vien_trong(m: np.ndarray, day: float) -> np.ndarray:
    """Dải viền phía TRONG mép mặt nạ, dày `day` px (đường mực mép)."""
    d = ndimage.distance_transform_edt(m > 0.5)
    return (np.clip(day + 0.5 - d, 0, 1) * np.clip(m * 2, 0, 1)).astype(np.float32)


_GACH_CACHE: dict = {}


def van_gach(h: int, w: int, khoang: float = 8.0, day: float = 2.2, goc: float = GACH, seed: int = 0) -> np.ndarray:
    """Tờ nét gạch song song cỡ cả tờ (nét thuôn hai đầu đứt quãng nhẹ) — nhân với vùng để ra bóng gạch."""
    key = (h, w, khoang, day, goc, seed)
    if key in _GACH_CACHE:
        return _GACH_CACHE[key]
    rnd = random.Random(seed)
    ss = 2
    im = np.zeros((h * ss, w * ss), np.uint8)
    ca, sa = math.cos(goc), math.sin(goc)
    R = math.hypot(w, h)
    cx, cy = w / 2, h / 2
    k = -R
    while k < R:
        p0 = (cx - ca * R - sa * k, cy - sa * R + ca * k)
        p1 = (cx + ca * R - sa * k, cy + sa * R + ca * k)
        t = max(1, int(round(day * rnd.uniform(0.75, 1.15) * ss)))
        cv2.line(im, (int(p0[0] * ss), int(p0[1] * ss)), (int(p1[0] * ss), int(p1[1] * ss)), 255, t, cv2.LINE_AA)
        k += khoang * rnd.uniform(0.85, 1.15)
    m = cv2.resize(im, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
    # đứt quãng: nhiễu nhỏ làm nét mực ăn không đều
    n = nhieu_muot(h, w, 3.0, seed + 11)
    m *= np.clip((n - 0.18) * 3.0, 0, 1)
    _GACH_CACHE[key] = m
    return m


def vung_duoi_phai(m: np.ndarray, dx: int, dy: int) -> np.ndarray:
    """Phần của vùng m nằm sát mép dưới-phải (ánh sáng trên-trái): m(p) và không m(p + (dx, dy))."""
    return np.clip(m - dich(m, -dx, -dy), 0, 1)


def huu_co(m: np.ndarray, seed: int, bo_goc: float = 22.0, bien: float = 16.0, bien_nho: float = 5.0) -> np.ndarray:
    """Mặt nạ ô cứng → mép HỮU CƠ sắc (bờ hồ, vũng — review GĐMT lượt 1: hồ không được là chữ nhật bo góc): bo góc bằng ngưỡng
    ảnh mờ (bán kính ~bo_goc px), rồi đẩy mép theo trường khoảng cách có dấu + nhiễu hai tầng (sóng dài ±bien, run nhỏ ±bien_nho px).
    Kết quả là mép SẮC (khử răng cưa 1,5 px), không dải mờ. Lệch tối đa so với ô ≈ bien + bien_nho px texture (~5 px logic)."""
    if m.max() <= 0:
        return m.astype(np.float32)
    b = ndimage.gaussian_filter(m.astype(np.float32), bo_goc, mode="nearest") > 0.5
    sd = ndimage.distance_transform_edt(b) - ndimage.distance_transform_edt(~b)
    n1 = nhieu_muot(m.shape[0], m.shape[1], 46, seed + 1)
    n2 = nhieu_muot(m.shape[0], m.shape[1], 9, seed + 2)
    sd = sd + (n1 - 0.5) * 2 * bien + (n2 - 0.5) * 2 * bien_nho
    return np.clip(sd / 1.5 + 0.5, 0, 1).astype(np.float32)


def in_nuoc_nong(tr, m: np.ndarray, seed: int, bot: bool = True, bo: bool = False):
    """Nước nông / bãi triều ngập (THIET_KE_MAN §3.4): bản CHÀM NHẠT #7FA3AD in PHỦ lên giấy (không nhân lên cát — nhân ra xanh rêu
    #8C8D69, review GĐMT lượt 1), đục sóng chữ S mảnh + vài xoắn bọt.
    bo=False (bãi triều — lớp phủ theo pha): mép là nét bọt trắng đứt + nét mực đứt mảnh.
    bo=True (vũng nước nông `,` nướng vào nền — chơi thử lượt 1 "lớp ô phủ có bóng mờ"): cùng ngôn ngữ BỜ HỒ (in_bot_bo thu nhỏ): băng
    cát ướt sắc mép + chấm in phía bờ, bọt điệp trùm mép, nét mực liền đứt run tay, chuỗi cung vỏ sò, xoắn bọt; thêm vân gỗ chàm."""
    rnd = random.Random(seed)
    if bo:
        in_vung(tr, m, GIAY, 0.7, kieu="phu")
        duc = hoa_van_song(tr, seed, 84.0, 40.0)
        in_vung(tr, m * (1 - duc * 0.9), CHAM_NHAT, 0.86, kieu="phu")
        in_vung(tr, m * (1 - duc), CHAM, 0.22, van=0.55)
        in_vung(tr, m * duc, TRANG, 0.6, kieu="phu")
        if bot:
            in_bot_bo(tr, m, seed + 1, day=13.0, cat_uot=True, ink=0.9)
        return
    in_vung(tr, m, GIAY, 0.85, kieu="phu")
    duc = hoa_van_song(tr, seed, 92.0, 46.0)
    in_vung(tr, m * (1 - duc * 0.9), CHAM_NHAT, 0.82, kieu="phu")
    in_vung(tr, m * duc, TRANG, 0.55, kieu="phu")
    if not bot:
        return
    nm = ndimage.gaussian_filter(m, 1.0)
    duong = duong_vien(nm, 0.5, 5.0, 30.0)

    def trang(v):
        for P in duong:
            Q = []
            for p in P:
                nx, ny = phap_tuyen_ra(nm, p)
                Q.append((p[0] - nx * 3.0, p[1] - ny * 3.0))
            i = rnd.randint(0, 5)
            while i < len(Q) - 3:
                L = rnd.randint(6, 16)
                seg = Q[i:i + L]
                if len(seg) >= 3:
                    v.net(seg, 2.2, 4.2)
                i += L + rnd.randint(1, 4)

    def muc(v):
        for P in duong:
            Q = []
            for p in P:
                nx, ny = phap_tuyen_ra(nm, p)
                Q.append((p[0] + nx * 2.5, p[1] + ny * 2.5))
            i = rnd.randint(0, 5)
            while i < len(Q) - 3:
                L = rnd.randint(5, 14)
                seg = Q[i:i + L]
                if len(seg) >= 3:
                    v.net(seg, 2.4, 1.4)
                i += L + rnd.randint(2, 6)
            # xoắn bọt nhỏ phía trong mép
            for j in range(rnd.randint(0, 20), len(P), rnd.randint(30, 46)):
                p = P[j]
                nx, ny = phap_tuyen_ra(nm, p)
                cx, cy = p[0] - nx * 16, p[1] - ny * 16
                v.net(xoan(cx, cy, rnd.uniform(5, 8), 1.3, 18, goc=rnd.uniform(0, 6.28)), 1.8, 0.6)
    in_vung(tr, ve_ca_to(tr, trang, 2) * no_ra((m > 0.5).astype(np.float32), 4), TRANG, 0.9, kieu="phu")
    in_vung(tr, ve_ca_to(tr, muc, 2), MUC, 0.6, mep=0.3, lo=0.35)


# ---------------------------------------------------------------- đường viền vector

def duong_vien(m: np.ndarray, muc: float = 0.5, buoc: float = 6.0, min_dai: float = 40.0) -> list[list[tuple[float, float]]]:
    """Đường mép (cv2.findContours) → các đường gấp khúc đã lấy mẫu đều `buoc` px. Mép trùng mép tờ bị cắt bỏ."""
    h, w = m.shape
    b = (m > muc).astype(np.uint8)
    cs, _ = cv2.findContours(b, cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)
    out = []
    for c in cs:
        p = c[:, 0, :].astype(np.float32)
        if len(p) < 8:
            continue
        # tách thành đoạn không chạm mép tờ
        trong = (p[:, 0] > 2) & (p[:, 0] < w - 3) & (p[:, 1] > 2) & (p[:, 1] < h - 3)
        doan = []
        cur = []
        for q, ok in zip(p, trong):
            if ok:
                cur.append((float(q[0]), float(q[1])))
            elif cur:
                doan.append(cur)
                cur = []
        if cur:
            if doan and trong[0]:
                doan[0] = cur + doan[0]
            else:
                doan.append(cur)
        for d in doan:
            L = _lay_mau(d, buoc)
            if len(L) * buoc >= min_dai:
                out.append(L)
    return out


def _lay_mau(pts, buoc):
    if len(pts) < 2:
        return pts
    out = [pts[0]]
    acc = 0.0
    for a, b in zip(pts, pts[1:]):
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        acc += d
        if acc >= buoc:
            out.append(b)
            acc = 0.0
    # làm mượt nhẹ (trung bình trượt 3)
    if len(out) > 4:
        sm = [out[0]]
        for i in range(1, len(out) - 1):
            sm.append(((out[i - 1][0] + out[i][0] * 2 + out[i + 1][0]) / 4, (out[i - 1][1] + out[i][1] * 2 + out[i + 1][1]) / 4))
        sm.append(out[-1])
        out = sm
    return out


def phap_tuyen_ra(m: np.ndarray, p, d: float = 6.0) -> tuple[float, float]:
    """Pháp tuyến đơn vị tại p hướng RA KHỎI vùng m (theo gradient của m đã mờ)."""
    h, w = m.shape
    x, y = int(min(w - 2, max(1, p[0]))), int(min(h - 2, max(1, p[1])))
    gx = float(m[y, min(w - 1, x + 3)] - m[y, max(0, x - 3)])
    gy = float(m[min(h - 1, y + 3), x] - m[max(0, y - 3), x])
    L = math.hypot(gx, gy)
    if L < 1e-5:
        return (0.0, 1.0)
    return (-gx / L, -gy / L)


# ---------------------------------------------------------------- bản in theo vùng

def in_vung(tr, m: np.ndarray, mau: str, a: float = 1.0, van: float = 0.0, mep: float = 0.0, lo: float = 0.0, kieu: str = "nhan"):
    """In một mặt nạ cả tờ (chỉ phần hộp bao có hình để nhanh)."""
    ys, xs = np.nonzero(m > 0.003)
    if len(xs) == 0:
        return
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    sub = np.ascontiguousarray(m[y0:y1, x0:x1])
    if kieu == "nhan":
        tr.nhan(sub, int(x0), int(y0), mau, a, van=van, mep=mep, lo=lo)
    else:
        tr.phu(sub, int(x0), int(y0), mau, a, mep=mep)


def ve_ca_to(tr, fn, ss: int = 2) -> np.ndarray:
    """Vẽ vector lên mặt nạ cả tờ (ss thấp cho nhanh) → float32 cỡ tờ."""
    v = Ve((0, 0, tr.w, tr.h), ss)
    fn(v)
    return v.mat_na()


# ---------------------------------------------------------------- nước chàm, sóng Đông Sơn

def _chuoi_vong(v, rnd, y: float, w: float, buoc_x: float):
    """Một hàng KÍN chuỗi vòng tròn tiếp tuyến có chấm tâm (dải hoa văn mặt trống đồng), nối nhau bằng nét tiếp tuyến chéo;
    đứt quãng ngắn theo seed (như ván khắc mòn) — kiểu mockup_tran: mô-típ phủ kín mặt nước."""
    x = rnd.uniform(-buoc_x, 0)
    while x < w + buoc_x:
        n = rnd.randint(6, 12)
        r = rnd.uniform(7.5, 9.0)
        prev = None
        for i in range(n):
            cx, cy = x + i * r * 2.55, y + rnd.uniform(-1.2, 1.2)
            v.vong(cx, cy, r, 1.7)
            v.tron(cx, cy, r * 0.28)
            if prev is not None:
                v.net([(prev[0] + r * 0.72, prev[1] + r * 0.62), (cx - r * 0.72, cy - r * 0.62)], 1.5, 1.5)
            prev = (cx, cy)
        x += n * r * 2.55 + rnd.uniform(r * 1.5, r * 4.5)


def hoa_van_song(tr, seed: int, buoc_x: float = 120.0, buoc_y: float = 54.0, y_bat_dau: float = 0.0,
                 vong_day: bool = False) -> np.ndarray:
    """Mặt nạ ĐỤC (xoá chàm, lộ giấy) hoa văn sóng Đông Sơn — KHÔNG phải vảy cá seigaiha:
    các ngọn sóng chữ S (nét thuôn uốn lên rồi cuộn móc xoắn ở đầu, chấm tròn trong lòng sóng) xếp so le có lệch ngẫu nhiên;
    thỉnh thoảng một đoạn chuỗi vòng tròn tiếp tuyến có chấm tâm (dải hoa văn mặt trống đồng). Nét mảnh để nước vẫn đậm
    (30% vách + nước đậm, THIET_KE_MAN §3.5).
    `vong_day`: nước sâu kiểu mockup_tran — hàng chuỗi vòng tiếp tuyến KÍN xen MỖI hàng sóng chữ S (mô-típ phủ kín mặt nước,
    review M1: biển thưa)."""
    rnd = random.Random(seed)

    def f(v):
        y = y_bat_dau - buoc_y
        hang = 0
        while y < tr.h + buoc_y:
            if vong_day and hang % 2 == 1:
                _chuoi_vong(v, rnd, y, tr.w, buoc_x)
            elif not vong_day and hang % 4 == 3:
                # đoạn chuỗi vòng tiếp tuyến (3–5 vòng), cách quãng
                x = rnd.uniform(-buoc_x, buoc_x)
                while x < tr.w + buoc_x:
                    n = rnd.randint(3, 5)
                    r = rnd.uniform(8.5, 10.5)
                    prev = None
                    for i in range(n):
                        cx, cy = x + i * r * 2.9, y + rnd.uniform(-2, 2)
                        v.vong(cx, cy, r, 2.0)
                        v.tron(cx, cy, r * 0.3)
                        if prev is not None:
                            v.net([(prev[0] + r * 0.7, prev[1] + r * 0.7), (cx - r * 0.7, cy - r * 0.7)], 1.8, 1.8)
                        prev = (cx, cy)
                    x += n * r * 2.9 + rnd.uniform(buoc_x * 1.2, buoc_x * 2.6)
            else:
                x = -buoc_x + (buoc_x * 0.5 if hang % 2 else 0) + rnd.uniform(-20, 20)
                while x < tr.w + buoc_x:
                    L = buoc_x * rnd.uniform(0.62, 0.95)
                    cao = buoc_y * rnd.uniform(0.26, 0.36)
                    yy = y + rnd.uniform(-4, 4)
                    # thân sóng: nửa chữ S (lõm rồi vồng lên), dày dần về đầu sóng
                    pts = [(x + L * t, yy - cao * math.sin(t * math.pi * 0.85) + cao * 0.25 * math.sin(t * math.pi * 2))
                           for t in [i / 18 for i in range(19)]]
                    v.net(pts, 1.2, 3.8)
                    hx, hy = pts[-1]
                    # móc xoắn ở đầu sóng
                    v.net(xoan(hx - cao * 0.35, hy + cao * 0.15, cao * 0.6, 1.2, 18, goc=-math.pi * 0.3), 3.4, 1.0)
                    # nét sóng phụ song song phía dưới (dày hoa văn như bản khắc)
                    v.net([(px_, py_ + cao * 0.55) for px_, py_ in pts[3:15]], 0.6, 1.8)
                    if rnd.random() < 0.8:
                        v.tron(x + L * 0.42, yy + cao * 0.12, 3.0)
                    x += L + rnd.uniform(4, 18)
            y += buoc_y * rnd.uniform(0.9, 1.1)
            hang += 1
    return ve_ca_to(tr, f, 2)


def in_nuoc(tr, m: np.ndarray, seed: int, sau: bool = True, xa_tren: tuple[float, float] | None = None):
    """Nước: bản chàm (nhân, vân gỗ) đã đục hoa văn sóng Đông Sơn; nước sâu thêm bản mực gạch ngang (xa = nhiều gạch)."""
    mau = CHAM if sau else CHAM_NHAT
    duc = hoa_van_song(tr, seed, 96.0 if sau else 84.0, 36.0 if sau else 40.0, vong_day=sau)
    # nước nông: hoa văn mảnh hơn, lộ nhiều giấy hơn
    k = 0.92 if sau else 0.75
    in_vung(tr, m * (1 - duc * k), mau, 0.93 if sau else 0.8, van=0.28)
    if sau:
        # gạch mực ngang mảnh ở chỗ xa (trên) + chỗ sâu (xa mép)
        d_in = ndimage.distance_transform_edt(m > 0.5)
        sau_k = np.clip(d_in / 220.0, 0, 1)
        rnd = random.Random(seed + 3)

        def g(v):
            y = 0
            while y < tr.h:
                x0 = rnd.uniform(-60, tr.w)
                L = rnd.uniform(50, 200)
                v.net([(x0, y), (x0 + L / 2, y + rnd.uniform(-2, 2)), (x0 + L, y)], 0,
                      wfn=lambda s: 2.4 * math.sin(math.pi * s) ** 0.6)
                y += rnd.uniform(6, 13)
        gm = ve_ca_to(tr, g, 2)
        xa = np.ones_like(m)
        if xa_tren is not None:
            y0, y1 = xa_tren
            yy = np.arange(tr.h, dtype=np.float32)[:, None]
            xa = np.clip((y1 - yy) / max(1.0, y1 - y0), 0, 1) * np.ones((1, tr.w), np.float32)
        in_vung(tr, m * gm * np.clip(sau_k * 0.65 + xa * 0.6, 0, 1), MUC, 0.7, mep=0.3, lo=0.4)


def in_bot_bo(tr, m_nuoc: np.ndarray, seed: int, day: float = 22.0, cat_uot: bool = True, ink: float = 0.95,
              tren_nen: np.ndarray | None = None):
    """Bọt bờ tự động quanh mặt nạ nước: dải cát ướt (phía bờ), dải bọt điệp trắng trùm mép, mép mực đứt quãng phía bờ,
    chuỗi cung vỏ sò mực phía nước, xoắn bọt nhỏ. `tren_nen` = vùng được phép vẽ bọt (vd. bỏ phần nước dưới vách)."""
    rnd = random.Random(seed)
    nm = ndimage.gaussian_filter(m_nuoc, 1.0)
    d_out = ndimage.distance_transform_edt(m_nuoc < 0.5)
    d_in = ndimage.distance_transform_edt(m_nuoc >= 0.5)
    n = nhieu_muot(tr.h, tr.w, 9, seed + 5)
    cho = np.ones_like(m_nuoc) if tren_nen is None else tren_nen
    if cat_uot:
        # cát ướt = 2 BĂNG SẮC mép run (in được bằng ván, không dải mờ — 06 §0.1 / review GĐMT lượt 1): băng ngoài nhạt, băng sát nước
        # đậm hơn; mép mỗi băng run theo nhiễu riêng; mép băng ngoài có nét mực đứt mảnh (như mép biển mockup_tran).
        n2 = nhieu_muot(tr.h, tr.w, 5, seed + 9)
        b_ngoai = day * 2.3 + (n - 0.5) * 26 + (n2 - 0.5) * 9
        b_trong = day * 1.15 + (n2 - 0.5) * 8
        ngoai = np.clip((b_ngoai - d_out) / 1.2 + 0.5, 0, 1) * (m_nuoc < 0.5) * cho
        trong = np.clip((b_trong - d_out) / 1.2 + 0.5, 0, 1) * (m_nuoc < 0.5) * cho
        # băng trong: mảng giấy ố ĐẶC mép cứng (không vân loang); băng ngoài: CHẤM IN dày dần về phía nước (in được bằng
        # ván — review M1: cát ướt là mảng tô mép mờ, gần gradient)
        in_vung(tr, trong, GIAY_TOI, 0.62)
        gan = np.clip(1.0 - d_out / max(1.0, day * 2.6), 0, 1)
        in_vung(tr, cham_in(tr, ngoai * (1 - trong), seed + 11, 9.0, 1.3, 2.6, gan) * cho, MUC, 0.42, lo=0.25)
        mep_ngoai = duong_vien(ngoai, 0.5, 5.0, 40.0)

        def net_dut(v):
            for P in mep_ngoai:
                i = rnd.randint(0, 6)
                while i < len(P) - 3:
                    L = rnd.randint(4, 12)
                    seg = P[i:i + L]
                    if len(seg) >= 3:
                        v.net(seg, 1.4, 2.2)
                    i += L + rnd.randint(3, 9)
        in_vung(tr, ve_ca_to(tr, net_dut, 2) * cho, MUC, 0.6, mep=0.3, lo=0.35)
    bot = np.clip((day * 0.55 + (n - 0.5) * 14 - d_in) / 2.0, 0, 1) * np.clip((day * 0.35 - d_out) / 2.0, 0, 1) * cho
    in_vung(tr, bot, TRANG, 0.92, kieu="phu", mep=0.5)
    duong = duong_vien(nm, 0.5, 5.0, 60.0)

    def muc(v):
        for P in duong:
            # mép mực phía bờ (đứt quãng)
            Q = []
            for p in P:
                nx, ny = phap_tuyen_ra(nm, p)
                Q.append((p[0] + nx * day * 0.42, p[1] + ny * day * 0.42))
            i = 0
            while i < len(Q) - 3:
                L = rnd.randint(8, 22)
                seg = Q[i:i + L]
                if len(seg) >= 3:
                    v.net(seg, 3.4, 2.2)
                i += L + rnd.randint(0, 3)
            # chuỗi cung vỏ sò phía nước
            acc = 0.0
            for j in range(1, len(P)):
                a, b = P[j - 1], P[j]
                acc += math.hypot(b[0] - a[0], b[1] - a[1])
                if acc < 30:
                    continue
                acc = 0.0
                sx, sy = b[0] - a[0], b[1] - a[1]
                L = math.hypot(sx, sy) or 1
                tx, ty = sx / L, sy / L
                nx, ny = phap_tuyen_ra(nm, b)
                cx, cy = b[0] - nx * day * 0.62, b[1] - ny * day * 0.62
                arc = [(cx + tx * 15 * math.cos(t) - nx * 9 * math.sin(t), cy + ty * 15 * math.cos(t) - ny * 9 * math.sin(t))
                       for t in [k / 10 * math.pi for k in range(11)]]
                v.net(arc, 3.0, 3.0)
            # gợn cát ướt phía bờ
            for j in range(0, len(P) - 8, 11):
                p, q = P[j], P[j + 7]
                nx, ny = phap_tuyen_ra(nm, p)
                off = day * rnd.uniform(1.2, 2.1)
                v.net([(p[0] + nx * off, p[1] + ny * off), ((p[0] + q[0]) / 2 + nx * (off + 3), (p[1] + q[1]) / 2 + ny * (off + 3)),
                       (q[0] + nx * off, q[1] + ny * off)], 0, wfn=lambda t: 2.2 * math.sin(math.pi * t))
    mm = ve_ca_to(tr, muc, 2)
    in_vung(tr, mm * cho, MUC, ink, mep=0.3, lo=0.35)

    # xoắn bọt điệp nhỏ trên nước sát mép
    def xo(v):
        for P in duong:
            for j in range(rnd.randint(0, 20), len(P), rnd.randint(26, 40)):
                p = P[j]
                nx, ny = phap_tuyen_ra(nm, p)
                cx, cy = p[0] - nx * day * 1.6, p[1] - ny * day * 1.6
                v.net(xoan(cx, cy, rnd.uniform(7, 11), 1.4, 20, goc=rnd.uniform(0, 6.28)), 2.4, 0.8)
    xm = ve_ca_to(tr, xo, 2)
    in_vung(tr, xm * (m_nuoc > 0.5) * cho, TRANG, 0.85, kieu="phu")


# ---------------------------------------------------------------- cát và sàn

def cham_in(tr, m: np.ndarray, seed: int, buoc: float = 9.0, r0: float = 1.2, r1: float = 2.6,
            dam: np.ndarray | None = None) -> np.ndarray:
    """Mặt nạ CHẤM IN (stipple của ván khắc) trong vùng `m`: lưới so le có lệch theo seed, bán kính r0..r1 theo `dam` (0..1,
    mặc định = m) — thay mảng tô mép mờ bằng hạt in được (06 §0.1)."""
    rnd = random.Random(seed)
    ys, xs = np.nonzero(m > 0.5)
    if len(xs) == 0:
        return np.zeros_like(m)
    x0, x1, y0, y1 = float(xs.min()), float(xs.max()), float(ys.min()), float(ys.max())
    D = m if dam is None else dam

    def f(v):
        y = y0
        hang = 0
        while y <= y1:
            x = x0 + (buoc * 0.5 if hang % 2 else 0.0)
            while x <= x1:
                px, py = x + rnd.uniform(-buoc * 0.35, buoc * 0.35), y + rnd.uniform(-buoc * 0.35, buoc * 0.35)
                ix, iy = int(px), int(py)
                if 0 <= iy < m.shape[0] and 0 <= ix < m.shape[1] and m[iy, ix] > 0.5:
                    k = float(D[iy, ix])
                    if rnd.random() < 0.35 + 0.65 * k:
                        v.tron(px, py, r0 + (r1 - r0) * k * rnd.uniform(0.7, 1.0))
                x += buoc
            y += buoc * 0.87
            hang += 1
    return ve_ca_to(tr, f, 2) * (m > 0.5)


def in_cat(tr, m: np.ndarray, seed: int, mat_do: float = 1.0):
    """Sàn cát: bản nghệ nhạt vân gỗ + hạt mực + gợn gió (tương phản thấp, sàn giữ thưa để đạn nổi — 60/30/10)."""
    rnd = random.Random(seed)
    in_vung(tr, m, NGHE_NHAT, 0.55, van=0.35)
    ys, xs = np.nonzero(m > 0.5)
    if len(xs) == 0:
        return
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    S = (x1 - x0) * (y1 - y0)

    def cham(v):
        for _ in range(int(S / 850 * mat_do)):
            x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
            v.tron(x, y, rnd.choice([1.1, 1.3, 1.6, 2.1]))
        for _ in range(int(S / 30000 * mat_do)):
            x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
            L = rnd.uniform(40, 110)
            v.net([(x, y), (x + L * 0.5, y - 6), (x + L, y)], 0, wfn=lambda t: 2.3 * math.sin(math.pi * t) ** 0.7, muot_n=4)
    cm = ve_ca_to(tr, cham, 2)
    in_vung(tr, cm * m, MUC, 0.38, mep=0.2, lo=0.3)


KHE_NHAT = "#A38F69"     # khe đá in giấy tối (không mực) — vùng đi lại sàn tro (THIET_KE_MAN §3.5: sàn sáng vừa, tương phản thấp)


def in_san_da(tr, m: np.ndarray, seed: int, o: float = 110.0, toi: bool = False, nhat: bool = False):
    """Sàn đá phiến (Voronoi méo, mép mực dưới-phải đậm) — sàn hang, sân Miếu, sàn tro.
    `nhat` (review chéo M2, c1_12): bản TƯƠNG PHẢN THẤP cho vùng đi lại — ít phiến tô, khe mảnh in giấy tối KHE_NHAT thay mực.
    Cùng seed + `o` thì lưới phiến trùng bản đậm → ghép hai bản theo hai mặt nạ không lệch khe."""
    from scipy.spatial import Voronoi
    rnd = random.Random(seed)
    ys, xs = np.nonzero(m > 0.5)
    if len(xs) == 0:
        return
    x0, x1, y0, y1 = xs.min() - o, xs.max() + o, ys.min() - o, ys.max() + o
    pts = []
    y = y0
    row = 0
    while y < y1:
        x = x0 + (o / 2 if row % 2 else 0)
        while x < x1:
            pts.append((x + rnd.uniform(-0.33, 0.33) * o, y + rnd.uniform(-0.25, 0.25) * o * 0.7))
            x += o
        y += o * 0.74
        row += 1
    vor = Voronoi(np.array(pts))
    cells = []
    dt_max = 2.2 * o * o * 0.74   # ô đều ≈ o × 0,74·o; ô mép lưới điểm có đỉnh ở rất xa → cạnh thành vạch thẳng cắt cả phòng
    for ri in vor.point_region:
        reg = vor.regions[ri]
        if -1 in reg or len(reg) < 3:
            continue
        poly = [tuple(vor.vertices[i]) for i in reg]
        if any(not (x0 <= x <= x1 and y0 <= y <= y1) for x, y in poly):
            continue
        dt = 0.5 * abs(sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
                           for i in range(len(poly))))
        if dt > dt_max:
            continue
        cx = sum(p[0] for p in poly) / len(poly)
        cy = sum(p[1] for p in poly) / len(poly)
        poly = [(cx + (x - cx) * 0.94, cy + (y - cy) * 0.94) for x, y in poly]
        cells.append((poly, cx, cy))

    def to(v):
        for poly, cx, cy in cells:
            if rnd.random() < (0.22 if nhat else 0.4):
                v.poly(muot(poly, 2, kin=True))
    tm = ve_ca_to(tr, to, 2)
    in_vung(tr, tm * m, GIAY_TOI, 0.45 if nhat else 0.65, van=0.5)

    def khe(v):
        for poly, cx, cy in cells:
            P = run(muot(poly, 2, kin=True), 2.0, 7, rnd.randint(0, 999))
            for i in range(len(P)):
                p, q = P[i], P[(i + 1) % len(P)]
                mx, my = (p[0] + q[0]) / 2 - cx, (p[1] + q[1]) / 2 - cy
                if mx * 0.7 + my * 0.7 > 0:
                    v.duong([p, q], 2.0 if nhat else 4.2)
                elif rnd.random() < (0.3 if nhat else 0.55):
                    v.duong([p, q], 1.0 if nhat else 1.8)
    km = ve_ca_to(tr, khe, 2)
    if nhat:
        in_vung(tr, km * m, KHE_NHAT, 0.7, mep=0.3, lo=0.3)
    else:
        in_vung(tr, km * m, MUC, 0.85 if not toi else 0.7, mep=0.4, lo=0.4)


# ---------------------------------------------------------------- khối 3/4 (đá, vách)

def khoi_3_4(tr, F: np.ndarray, cao: int, seed: int, kieu: str = "da", bong: bool = True,
             mat_mau: str | None = None, bong_dx: int = 72, bong_dy: int = 48, cho_bong: np.ndarray | None = None) -> dict:
    """Khối nhìn 3/4 trên mặt nạ chân F (đúng ô va chạm): mặt trên = F dời lên `cao` px (giấy sáng, mép mực, gạch bóng
    dưới-phải, vết nứt), mặt trước = khối mực đục vân dọc trắng; vách mép phòng (kieu="vach") thêm dải mặt bên đục vân ngang,
    mặt trên giấy ố + cỏ mực. Trả {"S": vùng đặc (để tách lớp xếp theo y), "T": mặt trên}."""
    rnd = random.Random(seed)
    T = dich(F, 0, -cao)
    S = np.maximum(keo_len(F, cao), T)
    mat_truoc = np.clip(S - T, 0, 1)
    # bóng gạch đổ xuống dưới-phải
    if bong:
        sh = np.clip(dich(S, bong_dx, bong_dy, lap=False) - S, 0, 1)
        sh = mem(sh, 3.0)
        if cho_bong is not None:
            sh = sh * cho_bong
        in_vung(tr, sh * van_gach(tr.h, tr.w, 7.0, 2.6, seed=seed % 7), MUC, 0.7, mep=0.3, lo=0.3)
    # mặt trên
    if kieu == "vach":
        in_vung(tr, T, mat_mau or GIAY_TOI, 0.85, van=0.5)
    elif mat_mau:
        in_vung(tr, T, mat_mau, 0.55, van=0.4)
    # gạch bóng mặt trên (dưới-phải)
    # mặt trên ĐỂ GIẤY, gạch chỉ dải sát mép dưới-phải (HUONG §3; review GĐMT: gạch kín mặt trên làm đá xám đục ở 33%)
    dp = vung_duoi_phai(T, 20, 28) if kieu != "vach" else vung_duoi_phai(T, 40, 60)
    in_vung(tr, mem(dp, 2.0) * T * van_gach(tr.h, tr.w, 8.0, 2.2, seed=seed % 5 + 1), MUC, 0.78, mep=0.3, lo=0.3)
    # mặt trước: mực đặc
    in_vung(tr, mat_truoc, MUC, 1.0, mep=0.35, lo=0.5)
    # mặt bên (vách): dải mực dọc mép trong theo phương ngang
    if kieu == "vach":
        dx = ndimage.distance_transform_edt(T > 0.5, sampling=(6.0, 1.0))
        ben = np.clip((26 - dx) / 2.0, 0, 1) * T
        in_vung(tr, ben, MUC, 1.0, mep=0.35, lo=0.5)
    # mép mặt trên
    in_vung(tr, vien_trong(T, 3.4), MUC, 1.0, mep=0.35, lo=0.4)

    # nét đục: vân dọc mặt trước, vân ngang mặt bên, vết nứt mặt trên
    h, w = F.shape
    Tb = T > 0.5
    Fb = mat_truoc > 0.5

    def duc(v):
        # vân dọc: quét cột, tìm mép dưới mặt trên có mặt trước bên dưới
        for x in range(4, w - 4, 9):
            col_t = Tb[:, x]
            col_f = Fb[:, x]
            idx = np.nonzero(col_t[:-1] & ~col_t[1:])[0]
            for yb in idx:
                yb = int(yb)
                if yb + 6 < h and col_f[min(h - 1, yb + 4)] and rnd.random() < 0.55:
                    L = cao * rnd.uniform(0.35, 0.85)
                    xx = x + rnd.uniform(-2, 2)
                    v.net([(xx, yb + 5), (xx + rnd.uniform(-2, 2), yb + 5 + L)], 0, wfn=lambda s: 3.0 * (1 - s) ** 0.7)
        if kieu == "vach":
            Bn = ben > 0.5
            for y in range(6, h - 6, 15):
                row = Bn[y]
                st = np.nonzero(row[1:] & ~row[:-1])[0]
                for x in st:
                    if rnd.random() < 0.7:
                        L = rnd.uniform(8, 22)
                        # vân ngang ăn vào từ mép (hướng vào trong vách)
                        sgn = 1 if (x + 30 < w and Tb[y, min(w - 1, x + 30)]) else -1
                        v.net([(x + sgn * 3, y), (x + sgn * (3 + L), y + rnd.uniform(-3, 4))], 0, wfn=lambda s: 2.8 * (1 - s) ** 0.7)
    dm = ve_ca_to(tr, duc, 2)
    # đục = xoá mực: in lại giấy (phủ) đúng vùng mực
    mau_duc = GIAY_TOI if kieu == "vach" else GIAY
    in_vung(tr, dm * np.clip(mat_truoc + (ben if kieu == "vach" else 0), 0, 1), mau_duc, 0.9, kieu="phu")

    # vết nứt trên mặt trên (đá trong phòng)
    if kieu != "vach":
        vi = duong_vien(T, 0.5, 8.0, 30.0)
        cy_, cx_ = ndimage.center_of_mass(T) if T.sum() > 0 else (0, 0)

        def nut(v):
            for P in vi:
                for _ in range(max(1, len(P) // 30)):
                    p = P[rnd.randrange(len(P))]
                    nx, ny = phap_tuyen_ra(T, p)
                    L = rnd.uniform(14, 30)
                    q = (p[0] - nx * L, p[1] - ny * L)
                    v.net([p, ((p[0] + q[0]) / 2 + rnd.uniform(-5, 5), (p[1] + q[1]) / 2 + rnd.uniform(-5, 5)), q], 0,
                          wfn=lambda s: 3.0 * (1 - s) ** 0.8)
        nm = ve_ca_to(tr, nut, 2)
        in_vung(tr, nm * T, MUC, 0.95, mep=0.3, lo=0.3)
    return {"S": S, "T": T}


def co_muc(tr, m: np.ndarray, seed: int, mat_do: float = 1.0, a: float = 0.9):
    """Bụi cỏ mực (5 lá thuôn) rải trên vùng m (cao nguyên vách)."""
    rnd = random.Random(seed)
    ys, xs = np.nonzero(m > 0.7)
    if len(xs) == 0:
        return

    def f(v):
        n = int(len(xs) / 9000 * mat_do)
        for _ in range(n):
            i = rnd.randrange(len(xs))
            x, y = float(xs[i]), float(ys[i])
            s = rnd.uniform(0.7, 1.2)
            for j in range(5):
                aa = -math.pi / 2 + (j - 2) * 0.36 + rnd.uniform(-0.1, 0.1)
                v.net([(x, y), (x + math.cos(aa) * 17 * s, y + math.sin(aa) * 17 * s)], 3.0, 0.5)
    cm = ve_ca_to(tr, f, 2)
    in_vung(tr, cm * m, MUC, a, mep=0.3)


def lam_toi(tr, toi: float, sang: np.ndarray | None = None, mau: str = "#1C2430"):
    """Ánh sáng chỉ nhân vào lớp nền (THIET_KE_MAN §3.5): tối `toi` (≥ 0,5), vùng `sang` [0,1] giữ sáng."""
    toi = max(0.5, min(1.0, toi))
    if toi >= 0.999:
        return
    L = np.full((tr.h, tr.w), 1.0 - toi, np.float32)
    if sang is not None:
        L = L * (1 - np.clip(sang, 0, 1))
    # nhân về màu mực lạnh (không xám đều): màu * (1 − L + L·mau_toi)
    tr.nhan(L, 0, 0, mau, 1.0)


def mep_lom_chom(F0: np.ndarray, seed: int, lui_min: float = 3.0, lui_max: float = 26.0, buoc: float = 34.0,
                 cam: np.ndarray | None = None) -> np.ndarray:
    """Mép vách đá LỞM CHỞM kiểu nét dao (mockup_tran): mặt nạ ô vách cứng F0 → mép trong lùi vào 0..lui_max px theo từng
    'mảnh đẽo' (vùng gần nhất của các điểm rải dọc mép, mỗi mảnh một độ sâu → bậc gãy góc, không lượn đều) + nhô thụt tầng
    thấp theo seed. Chỉ lùi vào trong F0 (không bao giờ lấn ra sàn). `cam` > 0.5: chỗ không được lùi (mép giữ sát ô, vd. quanh cửa)."""
    rnd = np.random.default_rng(seed)
    d = ndimage.distance_transform_edt(F0 > 0.5)
    h, w = F0.shape
    # điểm mảnh đẽo: lưới thưa rung theo seed, chỉ giữ điểm gần mép
    gy, gx = np.mgrid[0:h:buoc, 0:w:buoc].astype(np.float32)
    gx = gx + rnd.uniform(-0.45, 0.45, gx.shape) * buoc
    gy = gy + rnd.uniform(-0.45, 0.45, gy.shape) * buoc
    hat = np.zeros((h, w), bool)
    xi = np.clip(gx.astype(int), 0, w - 1)
    yi = np.clip(gy.astype(int), 0, h - 1)
    hat[yi, xi] = True
    sau = rnd.uniform(0, 1, (h, w)).astype(np.float32)    # độ sâu từng mảnh (đọc tại điểm hạt)
    _, (iy, ix) = ndimage.distance_transform_edt(~hat, return_indices=True)
    manh = sau[iy, ix] ** 1.4                              # đa số mảnh nông, vài mảnh khoét sâu
    tang = nhieu_muot(h, w, 46, seed + 11)                 # nhô thụt tầng thấp (bước sóng ~ 3 ô)
    z = (tang - tang.mean()) / (tang.std() + 1e-6)         # nhieu_muot dồn quanh 0,5 → chuẩn hoá để nhô thụt rõ
    nho = np.clip(0.5 + 0.38 * z, 0, 1)
    lui = lui_min + (lui_max - lui_min) * np.clip(0.5 * nho + 0.55 * manh, 0, 1)
    if cam is not None:
        lui = lui * (1 - np.clip(cam, 0, 1))
    F = (d > lui).astype(np.float32)
    return nguong_mem(ndimage.gaussian_filter(F, 1.2), 1.2)


def rang_cua_vien(tr, T: np.ndarray, seed: int, gan: np.ndarray | None = None, buoc: float = 30.0, co: float = 7.5,
                  mau: str = GIAY_TOI, a: float = 0.7):
    """Hoa văn RĂNG CƯA Đông Sơn chạy dọc mép vách (THIET_KE_MAN §3.5 'nét khắc làm chữ ký'): hàng tam giác đục chừa giấy,
    đáy nằm trên đường song song mép (cách mép 5 px), mũi chỉ vào lòng vách. `gan` > 0.5: chỉ in đoạn mép gần vùng chơi."""
    rnd = random.Random(seed)
    vi = duong_vien(T, 0.5, 4.0, 60.0)

    def f(v):
        for P in vi:
            acc = rnd.uniform(0, buoc)
            for i in range(1, len(P)):
                p, q = P[i - 1], P[i]
                L = math.hypot(q[0] - p[0], q[1] - p[1])
                acc += L
                if acc < buoc or L < 1e-6:
                    continue
                acc = 0.0
                if gan is not None and gan[int(min(gan.shape[0] - 1, max(0, q[1]))), int(min(gan.shape[1] - 1, max(0, q[0])))] < 0.5:
                    continue
                tx, ty = (q[0] - p[0]) / L, (q[1] - p[1]) / L
                nx, ny = phap_tuyen_ra(T, q)
                c = (q[0] - nx * 6.0, q[1] - ny * 6.0)
                s = co * rnd.uniform(0.85, 1.1)
                v.poly([(c[0] - tx * s * 0.6, c[1] - ty * s * 0.6), (c[0] + tx * s * 0.6, c[1] + ty * s * 0.6),
                        (c[0] - nx * s, c[1] - ny * s)])
    m = ve_ca_to(tr, f, 2) * (T > 0.5)
    in_vung(tr, m, mau, a, kieu="phu", mep=0.3)


def vach_3_4(tr, F: np.ndarray, cao: int, seed: int, cho_bong: np.ndarray | None = None, bong_dx: int = 26, bong_dy: int = 18,
             hang: bool = False, rang_cua: np.ndarray | None = None, lom_chom: tuple | None = None) -> dict:
    """Vách đá mép phòng kiểu mockup_tran: khối MỰC đặc (vách + nước = 30% đậm), mép lởm chởm (mep_lom_chom), nét đục NGANG
    trắng ngả giấy dày gần mép thưa dần vào trong (như mockup), răng cưa Đông Sơn dọc mép trên chỗ gần vùng chơi (`rang_cua`),
    mặt vách đứng đục vân ngang (mép dọc) / vân dọc (mép quay xuống nam), cỏ đục trắng; gạch chéo sáng chỉ còn ở lề xa."""
    rnd = random.Random(seed)
    T = dich(F, 0, -cao)
    S = np.maximum(keo_len(F, cao), T)
    if lom_chom is not None:
        # khoét mép lởm chởm SAU khi dựng khối (dựng trước thì phép kéo lên 'cao' px lấp hết các khấc trên mép dọc)
        S = mep_lom_chom(S, *lom_chom)
        T = T * S
    mat_truoc = np.clip(S - T, 0, 1)
    if cho_bong is not None:
        sh = np.clip(dich(S, bong_dx, bong_dy, lap=False) - S, 0, 1)
        in_vung(tr, mem(sh, 3.0) * cho_bong * van_gach(tr.h, tr.w, 7.0, 2.6, seed=seed % 7), MUC, 0.7, mep=0.3, lo=0.3)
    in_vung(tr, S, MUC, 0.97, mep=0.35, lo=0.45)
    dT = ndimage.distance_transform_edt(T > 0.5)
    n = nhieu_muot(tr.h, tr.w, 30, seed + 3)
    # gạch đục chéo sáng chỉ ở lề xa (ngoài màn) — trên màn vách là khối mực đặc như mockup
    sau = np.clip((dT - 120) / 30, 0, 1) * np.clip((n - 0.32) * 2.2, 0, 1)
    in_vung(tr, sau * van_gach(tr.h, tr.w, 15.0, 2.2, goc=GACH, seed=seed % 9 + 2), GIAY_TOI, 0.35, kieu="phu")
    # nét đục ngang (vết dao bào ván): dài 10–36 px, đầu thuôn, dày gần mép (dT 12–70) thưa dần tới dT 160
    ys, xs = np.nonzero((dT > 12) & (dT < 160))
    if len(xs):
        def dao(v):
            for _ in range(int(len(xs) / 1500)):
                j = rnd.randrange(len(xs))
                x, y = float(xs[j]), float(ys[j])
                if rnd.random() > 1.25 - dT[int(y), int(x)] / 110:
                    continue
                L = rnd.uniform(10, 36)
                sgn = rnd.choice((-1, 1))
                v.net([(x, y), (x + sgn * L * 0.5, y + rnd.uniform(-1.5, 1.5)), (x + sgn * L, y + rnd.uniform(-3, 3))], 0,
                      wfn=lambda s: 2.6 * (1 - s) ** 0.8 + 0.3)
        in_vung(tr, ve_ca_to(tr, dao, 2) * (T > 0.5), GIAY_TOI, 0.8, kieu="phu", mep=0.3)
    # viền giấy mảnh sát mép trên vách (tách vách khỏi bóng gạch trên sàn) + răng cưa Đông Sơn
    rim = np.clip(1 - np.abs(dT - 3.0) / 1.6, 0, 1) * (T > 0.5)
    in_vung(tr, rim, GIAY_TOI, 0.7, kieu="phu", mep=0.4)
    if rang_cua is not None and not hang:
        rang_cua_vien(tr, T, seed + 5, rang_cua)
    dx = ndimage.distance_transform_edt(T > 0.5, sampling=(6.0, 1.0))
    ben = np.clip((30 - dx) / 2.0, 0, 1) * (dT > 11)
    Tb = T > 0.5
    Fb = mat_truoc > 0.5
    h, w = F.shape

    def duc(v):
        for x in range(4, w - 4, 10):
            col_t = Tb[:, x]
            idx = np.nonzero(col_t[:-1] & ~col_t[1:])[0]
            for yb in idx:
                yb = int(yb)
                if yb + 6 < h and Fb[min(h - 1, yb + 4), x] and rnd.random() < 0.6:
                    L = cao * rnd.uniform(0.4, 0.85)
                    xx = x + rnd.uniform(-2, 2)
                    v.net([(xx, yb + 5), (xx + rnd.uniform(-2, 2), yb + 5 + L)], 0, wfn=lambda s: 3.0 * (1 - s) ** 0.7)
        Bn = ben > 0.5
        for y in range(8, h - 8, 13):
            row = Bn[y]
            for x in np.nonzero(row[1:] & ~row[:-1])[0].tolist() + np.nonzero(~row[1:] & row[:-1])[0].tolist():
                if rnd.random() < 0.75:
                    L = rnd.uniform(10, 26)
                    sgn = 1 if (x + 3 < w and Bn[y, min(w - 1, x + 3)]) else -1
                    v.net([(x + sgn * 2, y), (x + sgn * (2 + L), y + rnd.uniform(-3, 4))], 0, wfn=lambda s: 2.8 * (1 - s) ** 0.7)
        # cỏ đục trắng trên cao nguyên
        ys, xs = np.nonzero((dT > 30) & (dT < 120))
        if len(xs) and not hang:
            for _ in range(int(len(xs) / 14000)):
                j = rnd.randrange(len(xs))
                gx, gy = float(xs[j]), float(ys[j])
                s = rnd.uniform(0.7, 1.15)
                for k in range(5):
                    aa = -math.pi / 2 + (k - 2) * 0.36 + rnd.uniform(-0.1, 0.1)
                    v.net([(gx, gy), (gx + math.cos(aa) * 16 * s, gy + math.sin(aa) * 16 * s)], 2.6, 0.4)
    dm = ve_ca_to(tr, duc, 2)
    in_vung(tr, dm * S, GIAY_TOI, 0.85, kieu="phu")
    return {"S": S, "T": T}
