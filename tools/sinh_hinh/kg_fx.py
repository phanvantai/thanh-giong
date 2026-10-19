#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hiệu ứng HD kiểu khắc gỗ (luồng D) → godot/assets/fx/*.png, vat_pham/vo_so.png, ho_ve/*.png.

Luật (HUONG §6, 06 §0.1): không phát sáng kỹ thuật số, không gradient mịn. Đòn/kỹ năng của người chơi = **sao gãy khúc vàng nghệ,
lõi trắng điệp, vành mực răng cưa**; nguy hiểm = son; chết/hiện = **mực loang**; Hóa Rồng/bậc Thần = **nhũ vàng** (≤ 5% màn).
Mọi tờ là lưới khung đều (khung px texture ×4, `ti_le` 0,25); tâm hiệu ứng = tâm khung trừ khi ghi `tam_px`.
Hàm vẽ dùng lại được trên tờ đặc (mockup) lẫn lớp trong suốt (sprite): muc_loang, no_sao, sao_trung, bao_truoc_lan, bao_truoc_vong.
"""
from __future__ import annotations

import math
import random

import numpy as np
from scipy import ndimage

import chung
import kg_khung as KK
from kg_hinh import Hinh, mat_son
from kg_khac import Bien, K, cung, muot, net_poly, nhieu_muot, sao_poly, tron, vong_tiep_tuyen, xoan
from kg_mau import CHAM, CHAM_NHAT, CHAM_SANG, MUC, NGHE, NGHE_NHAT, NHU, NHU_SANG, SON, TRANG

TI = KK.TI_LE
CHAM_MEP: list[str] = []     # khung chạm mép (sinh() báo lỗi ở cuối)


def _dk(rel, khung, cot, hang=1, **kw):
    chung.dang_ky(rel, khung=list(khung), khung_px=list(khung), ti_le=TI, cot=cot, hang=hang, **kw)


# ---------------------------------------------------------------- mực loang (chết / hiện)

def muc_loang(tr, cx, cy, R, seed=0, a=1.0, mau=MUC, giot=14, tua_n=9, khac=0, mo=1.0):
    """Vết mực loang: khối nhiễu NGƯỠNG CỨNG + tua + giọt bắn. Mép sần bằng nhiễu mịn cộng vào ngưỡng (gãy 1–2 px, không dốc mềm),
    lỗ mực là lỗ thủng thật (alpha 0), không phải mực mờ. mo = phần mực còn lại (1 = đủ; < 1 = khung tan: mực bị ĂN MÒN thành lỗ
    lớn dần theo nhiễu, phần còn lại vẫn đặc — ván khắc không in được mực mờ dần, 06 §0.1). khac = số vết nứt đục trắng."""
    rnd = random.Random(seed)
    n = max(8, int(R * 2.8))
    x0, y0 = int(cx - n / 2), int(cy - n / 2)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    d = np.sqrt((xx - n / 2) ** 2 + (yy - n / 2) ** 2) / max(R, 1e-6)
    ang = np.arctan2(yy - n / 2, xx - n / 2)
    no = nhieu_muot(n, n, max(1.5, R * 0.08), seed) - 0.5
    san = nhieu_muot(n, n, 0.9, seed + 7) - 0.5          # mép sần: nhiễu mịn ~1 px
    tua = np.zeros_like(d)
    for _ in range(tua_n):
        a0 = rnd.uniform(-3.14, 3.14)
        w = rnd.uniform(0.08, 0.22)
        L = rnd.uniform(0.9, 1.25)
        da = np.angle(np.exp(1j * (ang - a0)))
        tua = np.maximum(tua, np.clip(1 - np.abs(da) / w, 0, 1) * L * (1 - d / 1.3))
    f = (0.72 - d) + no * 0.55 + tua * 0.5 + san * (2.4 / max(R, 1e-6))
    doc = max(1.2, R * 1.2)                              # df/dpx ≈ 1/R → chuyển 0→1 trong < 1 px (chỉ khử răng cưa)
    m = np.clip(f * doc + 0.5, 0, 1)
    lo = nhieu_muot(n, n, 1.0, seed + 9)                 # lỗ mực ~3%: thủng hẳn
    m *= 1 - np.clip((lo - 0.86) * 30, 0, 1)
    if mo < 1.0:   # tan: ăn mòn theo nhiễu, lỗ to dần, phần còn lại giữ độ đặc 1
        an = nhieu_muot(n, n, max(1.2, R * 0.05), seed + 1)
        m *= np.clip((an - (1 - mo) * 0.95) * 30, 0, 1)
    tr.nhan(m, x0, y0, mau, a)
    if khac:
        def g(v):
            for i in range(khac):
                aa = rnd.uniform(0, 6.28)
                v.net([(cx + math.cos(aa) * R * 0.12, cy + math.sin(aa) * R * 0.12),
                       (cx + math.cos(aa + 0.2) * R * 0.45, cy + math.sin(aa + 0.2) * R * 0.45)], 0, wfn=lambda t: R * 0.07 * math.sin(math.pi * t))
        mk, kx, ky = tr.mat_na(g, (x0, y0, x0 + n, y0 + n))
        h, w = min(mk.shape[0], n), min(mk.shape[1], n)
        tr.phu(mk[:h, :w] * (m[:h, :w] > 0.5), kx, ky, TRANG, 1.0)   # nứt đục chỉ trên mực còn lại

    def gi(v):
        for _ in range(giot):
            aa = rnd.uniform(0, 6.28)
            rr = R * rnd.uniform(0.9, 1.35)
            v.tron(cx + math.cos(aa) * rr, cy + math.sin(aa) * rr, max(1.4, rnd.uniform(1.5, 5.0) * R / 40))
    if giot:
        mg, gx, gy = tr.mat_na(gi, (cx - R * 1.6, cy - R * 1.6, cx + R * 1.6, cy + R * 1.6))
        tr.nhan(mg, gx, gy, mau, a)


# ---------------------------------------------------------------- sao nổ (đòn người chơi)

def no_sao(tr, cx, cy, R, seed=0, mau_chinh=NGHE, vong=True, tia=12, nhu=False, mo=1.0, ti_vong=1.48, tia_xa=(1.25, 1.95), vo=0.0):
    """Nổ kỹ năng: sao gãy khúc nghệ, lõi trắng điệp, vành mực răng cưa, vòng tiếp tuyến, tia thoi.

    nhu = bản NHŨ in THÊM (06 §0.2, bậc Thần / Song Kỹ / Hóa Rồng): sao vẫn nghệ + lõi trắng như bản thường; nhũ là một đĩa dát
    sau sao (lộ giữa các tia, viền mực, hạt sáng) + tia thoi nhũ có lõi sáng + hạt lấp lánh NHU_SANG to, đổi chỗ theo khung (seed)
    → sáng và "đã" hơn bản thường, không đục. vo = mức VỠ của khung tan (0 = nguyên; tới 1 = gần hết): mọi bản giữ độ đặc 1, sao bị ăn thủng thành lỗ
    theo nhiễu (từ tâm ra), lõi trắng co lại, vòng tiếp tuyến đứt từng cung, tia thoi bay xa ra (ván khắc không in được mực mờ).
    mo (độ đặc) chỉ còn cho tờ đặc/mockup cũ — sprite dùng vo."""
    rnd = random.Random(seed)
    pts = []
    n = 18
    for i in range(n * 2):
        a = i / (n * 2) * 6.2832 + rnd.uniform(-0.05, 0.05)
        r = R * (rnd.uniform(0.95, 1.25) if i % 2 == 0 else rnd.uniform(0.52, 0.62))
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    bb = (cx - R * 1.8, cy - R * 1.8, cx + R * 1.8, cy + R * 1.8)
    bb2 = (cx - R * 2.2, cy - R * 2.2, cx + R * 2.2, cy + R * 2.2)

    def co(ti):
        return [(cx + (x - cx) * ti, cy + (y - cy) * ti) for x, y in pts]
    # vành mực ngoài (nhũ: nới thêm để vành dát nằm giữa mực và sao nghệ)
    if nhu:   # đĩa dát nhũ sau sao (như mặt trời giữa trống đồng / vầng dát vàng tranh Tết): lộ ra giữa các tia, có hạt sáng
        from kg_khac import run
        dia = run(tron(cx, cy, R * 0.98, n=48), R * 0.02, 5, seed)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(dia), bb)
        vd = int(max(3, round(R * 0.08)))
        tr.phu(np.clip(ndimage.grey_dilation(m, size=(vd, vd)), 0, 1), x0, y0, MUC, mo, mep=0.3)
        tr.phu(m, x0, y0, NHU, mo)

        def hat(v):
            r_h = random.Random(seed + 5)
            for _ in range(int(R * 2.2)):
                a = r_h.uniform(0, 6.28)
                rr = R * math.sqrt(r_h.uniform(0.25, 0.92))
                v.tron(cx + math.cos(a) * rr, cy + math.sin(a) * rr, R * r_h.uniform(0.018, 0.038))
        mh, hx, hy = tr.mat_na(hat, bb)
        h_, w_ = min(mh.shape[0], m.shape[0]), min(mh.shape[1], m.shape[1])
        tr.phu(mh[:h_, :w_] * m[:h_, :w_], hx, hy, NHU_SANG, mo)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(co(1.09)), bb)
    tr.phu(m, x0, y0, MUC, mo, mep=0.4)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(co(1.0)), bb)
    tr.phu(m, x0, y0, mau_chinh, mo)
    r_loi = (1.14 if nhu else 1.0) - 0.45 * vo      # nhũ: lõi trắng to hơn chút (sáng hơn bản thường)
    inner = sao_poly(cx, cy, 9, R * 0.55 * r_loi, R * 0.32 * r_loi, rnd.uniform(0, 1))
    if vo < 0.85:
        m, x0, y0 = tr.mat_na(lambda v: v.poly(muot(inner, 2, kin=True)), bb)
        tr.phu(m, x0, y0, TRANG, mo)

    def kk(v):
        for i in range(0, n * 2, 2):
            x, y = pts[i]
            v.net([(cx + (x - cx) * 0.62, cy + (y - cy) * 0.62), (cx + (x - cx) * 0.93, cy + (y - cy) * 0.93)], 0,
                  wfn=lambda t: R * 0.05 * math.sin(math.pi * t))
    m, x0, y0 = tr.mat_na(kk, bb)
    tr.nhan(m, x0, y0, MUC, mo)
    if vong:
        m, x0, y0 = tr.mat_na(lambda v: vong_tiep_tuyen(v, cx, cy, R * ti_vong, 14, R * 0.085, R * 0.028, cham=True), bb2)
        if vo > 0:   # vòng đứt: bỏ từng cung theo góc (cắt thẳng, mực còn lại vẫn đặc)
            hh, ww = m.shape
            yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32)
            goc = (np.arctan2(yy + y0 - cy, xx + x0 - cx) + math.pi) / math.tau
            r_cung = random.Random(seed + 3)
            giu = np.array([r_cung.random() > vo * 1.1 for _ in range(14)])   # mỗi cung đúng một vòng nhỏ (cắt giữa hai vòng)
            m = m * giu[(np.floor(goc * 14 + 0.5).astype(int)) % 14]
        tr.nhan(m, x0, y0, MUC, mo)
    xa = 1.0 + 0.3 * vo                      # tia thoi bay ra xa dần khi vỡ
    for k in range(tia):
        a = rnd.uniform(0, 6.28)
        r = R * rnd.uniform(*tia_xa) * xa
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        s = R * rnd.uniform(0.07, 0.13) * (1.0 + 0.2 * vo)
        th = [(x + math.cos(a) * s * 2.2, y + math.sin(a) * s * 2.2), (x - math.sin(a) * s * 0.7, y + math.cos(a) * s * 0.7),
              (x - math.cos(a) * s * 1.2, y - math.sin(a) * s * 1.2), (x + math.sin(a) * s * 0.7, y - math.cos(a) * s * 0.7)]
        big = [(x + (px - x) * 1.45, y + (py - y) * 1.45) for px, py in th]
        m, x0, y0 = tr.mat_na(lambda v: v.poly(big), bb2)
        tr.phu(m, x0, y0, MUC, mo)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(th), bb2)
        tr.phu(m, x0, y0, NHU if (nhu and k % 2 == 0) else mau_chinh, mo)
        if nhu and k % 2 == 0:
            m, x0, y0 = tr.mat_na(lambda v: v.poly([(x + (px - x) * 0.4, y + (py - y) * 0.4) for px, py in th]), bb2)
            tr.phu(m, x0, y0, NHU_SANG, mo)
    if vo > 0:
        # mảnh sao vỡ: thoi nghệ viền mực văng ra từ đỉnh sao (vỡ càng nhiều càng xa)
        for i in range(0, n * 2, 4):
            x, y = pts[i]
            a = math.atan2(y - cy, x - cx)
            r = math.hypot(x - cx, y - cy) * (1.0 + 0.4 * vo)
            x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
            s = R * 0.11 * (1.15 - 0.5 * vo)
            th = [(x + math.cos(a) * s * 2.0, y + math.sin(a) * s * 2.0), (x - math.sin(a) * s * 0.8, y + math.cos(a) * s * 0.8),
                  (x - math.cos(a) * s * 1.3, y - math.sin(a) * s * 1.3), (x + math.sin(a) * s * 0.8, y - math.cos(a) * s * 0.8)]
            m, x0, y0 = tr.mat_na(lambda v: v.poly([(x + (px - x) * 1.5, y + (py - y) * 1.5) for px, py in th]), bb2)
            tr.phu(m, x0, y0, MUC, 1.0)
            m, x0, y0 = tr.mat_na(lambda v: v.poly(th), bb2)
            tr.phu(m, x0, y0, NHU if nhu else mau_chinh, 1.0)
        # ăn thủng sao + vòng theo nhiễu, từ tâm ra (lỗ thủng thật: alpha 0, mép 1 px)
        x0, y0 = int(bb2[0]), int(bb2[1])
        S2 = int(bb2[2] - bb2[0])
        yy, xx = np.mgrid[0:S2, 0:S2].astype(np.float32)
        d = np.hypot(xx + x0 - cx, yy + y0 - cy) / (R * 1.25)
        an = nhieu_muot(S2, S2, max(2.0, R * 0.07), seed + 11)
        f = an * 0.75 + np.clip(d, 0, 1.2) * 0.45
        tr.xoa(np.clip((0.15 + vo * 0.62 - f) * 90, 0, 1), x0, y0)
    if nhu:   # hạt lấp lánh của bản nhũ: thập tự 4 cánh NHU_SANG trên vành dát và tia — to, nhấp theo khung (seed đổi mỗi khung)
        def h(v):
            for j in range(9):
                a = rnd.uniform(0, 6.28)
                rr = R * (rnd.uniform(1.0, 1.12) if j < 6 else rnd.uniform(1.25, 1.42) * xa)
                x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr
                s = R * rnd.uniform(0.09, 0.16)
                v.poly([(x - s, y), (x - s * 0.18, y - s * 0.18), (x, y - s), (x + s * 0.18, y - s * 0.18), (x + s, y),
                        (x + s * 0.18, y + s * 0.18), (x, y + s), (x - s * 0.18, y + s * 0.18)])
        mh, hx, hy = tr.mat_na(h, bb2)
        vg = 4 if R > 50 else 3
        tr.phu(np.clip(ndimage.grey_dilation(mh, size=(vg, vg)), 0, 1), hx, hy, MUC, 1.0)
        tr.phu(mh, hx, hy, NHU_SANG, 1.0)


def sao_trung(tr, cx, cy, R, so_tia=4, mau=NGHE, seed=0, goc=0.0, vien=3.0):
    """Sao trúng đòn: n tia nhọn gãy, lõi trắng, vành mực (đọc rõ trên cát và nước)."""
    rnd = random.Random(seed)
    pts = []
    for i in range(so_tia * 2):
        a = goc + i * math.pi / so_tia
        r = R * (rnd.uniform(0.92, 1.08) if i % 2 == 0 else rnd.uniform(0.28, 0.36))
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    bb = (cx - R * 1.5, cy - R * 1.5, cx + R * 1.5, cy + R * 1.5)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(pts), bb)
    mm = np.clip(ndimage.grey_dilation(m, size=(int(vien * 2 + 1),) * 2), 0, 1)
    tr.phu(mm, x0, y0, MUC, 1.0, mep=0.3)
    tr.phu(m, x0, y0, mau, 1.0)
    inner = [(cx + (x - cx) * 0.55, cy + (y - cy) * 0.55) for x, y in pts]
    m2, x0, y0 = tr.mat_na(lambda v: v.poly(inner), bb)
    tr.phu(m2, x0, y0, TRANG, 1.0)


# ---------------------------------------------------------------- báo trước (dùng cho mockup / xem thử; view vẽ bằng code)

def bao_truoc_lan(tr, p0, p1, rong, a=0.55, mui=True):
    """Làn húc: gạch son 45° + viền son nét đứt + mũi tên chữ V (HUONG §6.2)."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    h = rong / 2
    poly = [(p0[0] + nx * h, p0[1] + ny * h), (p1[0] + nx * h, p1[1] + ny * h), (p1[0] - nx * h, p1[1] - ny * h), (p0[0] - nx * h, p0[1] - ny * h)]
    bb = (min(p[0] for p in poly) - 10, min(p[1] for p in poly) - 10, max(p[0] for p in poly) + 10, max(p[1] for p in poly) + 10)
    tr.gach(lambda v: v.poly(poly), bb, goc=math.atan2(uy, ux) + 0.785, khoang=13, day=4.0, mau=SON, a=a + 0.2)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(poly), bb)
    tr.nhan(m, x0, y0, SON, a * 0.4)

    def g(v):
        for s in (1, -1):
            t = 0
            while t < L:
                t1 = min(L, t + 22)
                v.duong([(p0[0] + ux * t + nx * h * s, p0[1] + uy * t + ny * h * s), (p0[0] + ux * t1 + nx * h * s, p0[1] + uy * t1 + ny * h * s)], 4.4)
                t += 34
        if mui:
            for t in (L * 0.3, L * 0.55, L * 0.8):
                c = (p0[0] + ux * t, p0[1] + uy * t)
                v.duong([(c[0] - ux * 14 + nx * h * 0.55, c[1] - uy * 14 + ny * h * 0.55), c,
                         (c[0] - ux * 14 - nx * h * 0.55, c[1] - uy * 14 - ny * h * 0.55)], 6)
    m, x0, y0 = tr.mat_na(g, bb)
    tr.phu(m, x0, y0, SON, 0.95)


def bao_truoc_vong(tr, cx, cy, r, a=0.55):
    """Vòng đánh: gạch son + vòng son nét đứt."""
    bb = (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6)
    tr.gach(lambda v: v.tron(cx, cy, r), bb, goc=0.785, khoang=13, day=4.0, mau=SON, a=a + 0.2)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, r), bb)
    tr.nhan(m, x0, y0, SON, a * 0.4)

    def g(v):
        n = max(6, int(2 * math.pi * r / 34))
        for i in range(n):
            a0 = i / n * 6.2832
            v.duong(cung(cx, cy, r, a0, a0 + 0.62 * 6.2832 / n, 6), 5)
    m, x0, y0 = tr.mat_na(g, bb)
    tr.phu(m, x0, y0, SON, 0.95)


# ---------------------------------------------------------------- các tờ hiệu ứng

def _to(rel, w, h, fns, cot=None, seed=1, **meta):
    ks = [KK.khung(w, h, f, seed=seed + i) for i, f in enumerate(fns)]
    for i, k in enumerate(ks):
        if KK.cham_mep(k, 24):
            CHAM_MEP.append(f"{rel} khung {i} {KK.bao(k, 24)} / {w}×{h}")
    cot = cot or len(ks)
    t = KK.to(ks, cot)
    chung.luu(t, rel)
    _dk(rel, (w, h), cot, (len(ks) + cot - 1) // cot, **meta)
    return t


def sinh_trung():
    """fx/trung.png: hàng 0 = trúng thường (sao 4 tia nghệ, lõi trắng, vành mực); hàng 1 = chí mạng (6 tia, son trong vành)."""
    S = 112
    c = S / 2
    fns = []
    for hang, (n_tia, mau, R0) in enumerate(((4, NGHE, 22.0), (6, SON, 28.0))):
        for i, (ti, mo) in enumerate(((0.55, 1.0), (1.0, 1.0), (0.85, 0.7), (0.55, 0.4))):
            def f(tr, ti=ti, mo=mo, i=i, n_tia=n_tia, mau=mau, R0=R0, hang=hang):
                R = R0 * ti
                if i < 3:
                    sao_trung(tr, c, c, R, so_tia=n_tia, mau=mau, seed=hang * 10 + i, goc=0.785 * (i % 2) * 0.25, vien=3.0)
                # mảnh văng (thoi mực + lõi màu) ở khung 2–3
                if i >= 2:
                    rnd = random.Random(5 + hang)
                    for j in range(5 + hang):
                        a = j / (5 + hang) * 6.283 + rnd.uniform(-0.3, 0.3)
                        r = R0 * (0.6 + 0.3 * i)
                        x, y = c + math.cos(a) * r, c + math.sin(a) * r
                        s = 3.2 * mo + 1.0
                        th = [(x + math.cos(a) * s * 2, y + math.sin(a) * s * 2), (x - math.sin(a) * s * 0.7, y + math.cos(a) * s * 0.7),
                              (x - math.cos(a) * s, y - math.sin(a) * s), (x + math.sin(a) * s * 0.7, y - math.cos(a) * s * 0.7)]
                        m, x0, y0 = tr.mat_na(lambda v, th=th: v.poly(th), (0, 0, S, S))
                        tr.phu(np.clip(ndimage.grey_dilation(m, size=(5, 5)), 0, 1), x0, y0, MUC, 1.0)
                        tr.phu(m, x0, y0, mau if i == 2 else TRANG, 1.0)
            fns.append(f)
    return _to("fx/trung.png", S, S, fns, cot=4, fps_goi_y=30,
               hoat_canh={"chay": [0, 1, 2, 3], "chi_mang": [4, 5, 6, 7]},
               ghi_chu="tâm khung tại điểm trúng; hàng 0 trúng thường (nghệ = đòn ta), hàng 1 chí mạng (son trong vành mực). Xoay 0/90/180/270 ngẫu nhiên.")


def sinh_chet():
    """fx/chet.png: quái chết = MỰC LOANG (6 khung: bắn → loang → nứt đục → tan). Mực luôn đặc (alpha 1, mép cứng sần);
    khung tan bị ăn thành lỗ lớn dần + giọt ít dần — không mờ dần (06 §0.1)."""
    S = 256      # lượt 3 ("thêm mực văng khi quái chết"; quái ×1,6): vết to 1,4 lần, giọt bắn nhiều + xa hơn
    c = S / 2
    fns = []
    for i, (R, mo, giot) in enumerate(((25, 1.0, 16), (42, 1.0, 22), (50, 1.0, 18), (53, 0.66, 12), (55, 0.42, 7), (56, 0.2, 3))):
        def f(tr, R=R, mo=mo, giot=giot, i=i):
            muc_loang(tr, c, c, R, seed=33, a=1.0, giot=giot, khac=4 if i >= 2 else 0, mo=mo)
            if 1 <= i <= 3:   # tia mực văng xa (vệt thoi thuôn hướng ra ngoài, như mực vẩy khỏi bút lông)
                rnd = random.Random(61)
                xa = 1.0 + 0.12 * (i - 1)

                def tia_v(v):
                    for _ in range(7):
                        aa = rnd.uniform(0, 6.283)
                        r0, r1 = R * 1.05 * xa, R * rnd.uniform(1.45, 1.75) * xa
                        w = R * rnd.uniform(0.05, 0.08)
                        p0 = (c + math.cos(aa) * r0, c + math.sin(aa) * r0)
                        p1 = (c + math.cos(aa) * r1, c + math.sin(aa) * r1)
                        rm = (r0 + r1) / 2
                        v.poly([p0, (c + math.cos(aa + 0.06) * rm, c + math.sin(aa + 0.06) * rm), p1,
                                (c + math.cos(aa - 0.06) * rm, c + math.sin(aa - 0.06) * rm)])
                        v.tron(p1[0], p1[1], w * 1.4)
                m, x0, y0 = tr.mat_na(tia_v, (0, 0, S, S))
                tr.nhan(m, x0, y0, MUC, 1.0)
            if i <= 1:   # chớp son ở lõi lúc vỡ (máu yêu)
                m, x0, y0 = tr.mat_na(lambda v: v.poly(muot(sao_poly(c, c, 7, R * 0.55, R * 0.25, 0.3), 2, kin=True)), (0, 0, S, S))
                tr.phu(m, x0, y0, SON, 1.0)
        fns.append(f)
    return _to("fx/chet.png", S, S, fns, fps_goi_y=18, hoat_canh={"chay": [0, 1, 2, 3, 4, 5]},
               ghi_chu=("tâm = tâm quái; vẽ dưới hạt màu quái (mau_hat_hex) và trên nền. Cỡ cho quái thường; trùm phụ: scale × 2. "
                        "Mực đặc mọi khung (khung tan = lỗ thủng lớn dần) — view KHÔNG nhân thêm alpha mờ dần."))


def sinh_no():
    """fx/no.png: hàng 0 nổ thường (nghệ) — Lửa Lan R 24 logic, Tinh Anh chết, vò dầu; hàng 1 bậc Thần: cùng sao nghệ + bản NHŨ in
    thêm (vành dát, tia nhũ, hạt lấp lánh to — 06 §0.2). Khung 3–5 tan bằng VỠ (lỗ thủng, vòng đứt, mảnh thoi bay), không mờ."""
    S = 304      # 6 × 304 = 1824 ≤ 2048; khung tan có mảnh văng xa hơn sao
    c = S / 2
    fns = []
    for hang, nhu in enumerate((False, True)):
        for i, (ti, vo, vong) in enumerate(((0.45, 0.0, False), (0.85, 0.0, True), (1.0, 0.0, True),
                                            (1.0, 0.3, True), (1.0, 0.58, True), (0.98, 0.85, True))):
            def f(tr, ti=ti, vo=vo, vong=vong, nhu=nhu, i=i):
                R = 19.0 * K * ti        # đỉnh sao ≈ 1,25 R ≈ 24 logic = bán kính nổ Lửa Lan
                no_sao(tr, c, c, R, seed=7 + i, nhu=nhu, vong=vong, tia=10 if i < 4 else 7, ti_vong=1.2, tia_xa=(1.08, 1.28), vo=vo)
            fns.append(f)
    return _to("fx/no.png", S, S, fns, cot=6, fps_goi_y=18, ban_kinh=24, ban_kinh_px=88,
               hoat_canh={"chay": [0, 1, 2, 3, 4, 5], "than": [6, 7, 8, 9, 10, 11]},
               ghi_chu=("Lửa Lan bán kính 24 logic = cỡ thật (scale ti_le); Tinh Anh chết ×1, trùm phụ ×2 (scale 1,4). Hàng 'than' = sao nghệ + "
                        "bản nhũ in thêm: CHỈ cho kỹ năng bậc Thần / Song Kỹ / Hóa Rồng (06 §0.2, ≤ 5% màn: tối đa 2 cái cùng lúc). "
                        "Mọi khung đặc (khung 3–5 tan bằng vỡ) — view KHÔNG nhân alpha mờ dần."))


def sinh_no_vo_dau():
    """fx/no_vo_dau.png — vò dầu rái nổ (GĐMT lượt 3 T4: "1 khung, nhỏ hơn vòng báo"): 6 khung, 10 fps (0,6 s — ≥ 3 khung ở video
    5 fps). Khối nổ PHỦ KÍN vòng báo r 28 logic: sao gãy SON ngoài (nổ hại cả hai phe = son), sao nghệ trong, lõi trắng, vòng tiếp
    tuyến mực đúng r 28 (trùng vòng báo), mảnh sành văng; khung 2–5 có cụm khói mực tròn, 3–5 tan bằng VỠ (đặc, không mờ — 06 §0.1).
    Tâm khung = tâm vò; cỡ thật ở scale ti_le (view nhân radius / 28)."""
    S = 416
    c = S / 2
    R28 = 28.0 * K
    fns = []
    for i, (ti, vo, khoi) in enumerate(((0.62, 0.0, 0), (0.95, 0.0, 0), (1.0, 0.12, 3), (1.0, 0.38, 6), (0.98, 0.62, 8), (0.95, 0.85, 7))):
        def f(tr, ti=ti, vo=vo, khoi=khoi, i=i):
            R = 27.0 * K * ti          # đỉnh sao son ≈ 1,25 R ≈ 34 logic > vòng báo 28
            if khoi:   # khói mực: cụm tròn mực đặc viền sần quanh mép, dưới sao
                rnd = random.Random(90 + i)

                def kh(v):
                    for j in range(khoi):
                        aa = j / khoi * 6.283 + rnd.uniform(-0.3, 0.3)
                        rr = R28 * rnd.uniform(0.62, 0.95)
                        v.tron(c + math.cos(aa) * rr, c + math.sin(aa) * rr, R28 * rnd.uniform(0.22, 0.34) * (0.7 + 0.3 * vo))
                m, x0, y0 = tr.mat_na(kh, (0, 0, S, S))
                tr.phu(np.clip(ndimage.grey_dilation(m, size=(7, 7)), 0, 1), x0, y0, MUC, 1.0, mep=0.4)
                tr.phu(m, x0, y0, SON if vo < 0.5 else MUC, 1.0, mep=0.3)
            no_sao(tr, c, c, R, seed=21 + i, mau_chinh=SON, vong=i >= 1, tia=12 if i < 4 else 8,
                   ti_vong=(R28 / max(R, 1.0)) if i >= 1 else 1.2, tia_xa=(1.02, 1.18), vo=vo)
            if vo < 0.7:
                no_sao(tr, c, c, R * 0.62, seed=41 + i, mau_chinh=NGHE, vong=False, tia=0, vo=vo * 0.8)
            if 1 <= i <= 4:   # mảnh sành văng (thoi giấy ố viền mực)
                rnd2 = random.Random(7)
                for j in range(9):
                    aa = j / 9 * 6.283 + rnd2.uniform(-0.25, 0.25)
                    r = R28 * (0.95 + 0.16 * i) * rnd2.uniform(0.92, 1.08)
                    x, y = c + math.cos(aa) * r, c + math.sin(aa) * r
                    sz = K * rnd2.uniform(1.4, 2.2)
                    th = [(x + math.cos(aa) * sz * 1.8, y + math.sin(aa) * sz * 1.8), (x - math.sin(aa) * sz, y + math.cos(aa) * sz),
                          (x - math.cos(aa) * sz * 1.4, y - math.sin(aa) * sz * 1.4), (x + math.sin(aa) * sz, y - math.cos(aa) * sz)]
                    m, x0, y0 = tr.mat_na(lambda v, th=th: v.poly(th), (0, 0, S, S))
                    tr.phu(np.clip(ndimage.grey_dilation(m, size=(7, 7)), 0, 1), x0, y0, MUC, 1.0)
                    tr.phu(m, x0, y0, NGHE_NHAT, 1.0)
        fns.append(f)
    return _to("fx/no_vo_dau.png", S, S, fns, cot=3, fps_goi_y=10, ban_kinh=28, hoat_canh={"chay": [0, 1, 2, 3, 4, 5]},
               ghi_chu=("Vò dầu rái nổ: tâm = tâm vò, cỡ thật = vòng báo r 28 logic ở scale ti_le (view nhân radius / 28). 6 khung 10 fps = 0,6 s; "
                        "khung 1–3 khối nổ son + nghệ PHỦ KÍN vòng báo, vòng tiếp tuyến mực đúng r 28. Đặc mọi khung — không nhân alpha. "
                        "Sau nổ: fx/chay_sem.png (vết cháy sém) dưới đất 4 s."))


def sinh_chay_sem():
    """fx/chay_sem.png — vết cháy sém mực trên sàn sau vò dầu nổ (GĐMT lượt 3 T4: "giữ 3–5 s"). 3 khung: 0 = vết đủ + than hồng
    (chấm son lõi nghệ), 1–2 = mực bị ĂN MÒN thành lỗ lớn dần (tan kiểu ván khắc, không mờ dần). Hoạt cảnh `chay` 2,5 fps: khung 0 giữ
    3,2 s rồi 1, 2 → hết lúc 4,0 s. Mực pha (a 0,78): sàn lộ qua như mực in mỏng, vẫn đều một mức (không gradient)."""
    S = 320
    c = S / 2
    fns = []
    for i, mo in enumerate((1.0, 0.55, 0.25)):
        def f(tr, mo=mo, i=i):
            muc_loang(tr, c, c, 23.0 * K, seed=77, a=0.78, giot=12, tua_n=14, khac=6, mo=mo)
            if i == 0:   # than hồng còn cháy
                diem = []
                rnd = random.Random(5)
                for _ in range(9):
                    aa = rnd.uniform(0, 6.283)
                    rr = 23.0 * K * math.sqrt(rnd.uniform(0.04, 0.5))
                    diem.append((c + math.cos(aa) * rr, c + math.sin(aa) * rr))
                m, x0, y0 = tr.mat_na(lambda v: [v.tron(x, y, K * 1.1) for x, y in diem], (0, 0, S, S))
                tr.phu(m, x0, y0, SON, 1.0)
                m, x0, y0 = tr.mat_na(lambda v: [v.tron(x, y, K * 0.5) for x, y in diem], (0, 0, S, S))
                tr.phu(m, x0, y0, NGHE, 1.0)
        fns.append(f)
    return _to("fx/chay_sem.png", S, S, fns, cot=3, fps_goi_y=2.5, ban_kinh=28,
               hoat_canh={"chay": [0, 0, 0, 0, 0, 0, 0, 0, 1, 2]},
               ghi_chu=("Vết cháy sém sau vò dầu nổ: tâm = tâm vò, vẽ lớp DƯỚI nhân vật (fx_under), scale radius / 28; xoay ngẫu nhiên. "
                        "Hoạt cảnh 'chay' 10 bước ở 2,5 fps = 4,0 s (khung 0 giữ 3,2 s, rồi ăn mòn 1 → 2). Mực một mức, không nhân alpha mờ."))


def sinh_bot_troi():
    """fx/bot_troi.png — bọt sóng XOẮN ĐÔNG SƠN quanh chỗ Thuồng Luồng trồi (lượt 3: "chưa có bọt sóng khi trồi"): vòng ngọn sóng
    cuộn to (lưỡi sóng giấy viền mực chĩa RA NGOÀI, đầu cuộn xoắn mực như sóng trống đồng), nở r 14 → 36 logic, giọt văng; khung 4–5
    vỡ thành xoắn nhỏ + giọt. 6 khung 9 fps ≈ 0,67 s. Đặc mọi khung (không mờ dần)."""
    S = 448
    c = S / 2
    fns = []
    for i in range(6):
        def f(tr, i=i):
            rnd = random.Random(13)
            H = Hinh(Bien(c, c, K), vien=0.85, seed=31 + i)
            R = 14.0 + i * 4.4
            n = 8
            vo = i >= 4
            for rr_k in (0.9,):
                for j in range(n):
                    a = (j + 0.5) / n * math.tau
                    H.net(cung(0, 0, R * rr_k, a - 0.2, a + 0.2, 7), 0.0, wfn=lambda t: 1.3 * math.sin(math.pi * t) ** 0.6)
            for j in range(n):
                a = j / n * math.tau + rnd.uniform(-0.1, 0.1)
                x, y = math.cos(a) * R, math.sin(a) * R * 0.86
                rr = (8.0 - (2.4 if vo else 0.0) - i * 0.35) * rnd.uniform(0.85, 1.15)
                ox, oy = math.cos(a), math.sin(a) * 0.86
                if not vo:
                    tx, ty = -oy, ox
                    lu = [(x - tx * rr * 1.1, y - ty * rr * 1.1), (x + ox * rr * 0.9 - tx * rr * 0.3, y + oy * rr * 0.9 - ty * rr * 0.3),
                          (x + ox * rr * 1.5 + tx * rr * 0.5, y + oy * rr * 1.5 + ty * rr * 0.5), (x + tx * rr * 1.1, y + ty * rr * 1.1)]
                    H.phan(muot(lu, 2, kin=True), TRANG, vien=0.6)
                    cx2, cy2 = x + ox * rr * 0.7, y + oy * rr * 0.7
                    H.phan(tron(cx2, cy2, rr * 0.72, rr * 0.66, n=14), TRANG, vien=0.6)
                    H.net(xoan(cx2, cy2, rr * 0.55, 1.6, 22, goc=a + 1.2), 0.5, 0.2)
                else:
                    H.phan(tron(x, y, rr * 0.7, rr * 0.62, n=10), TRANG, vien=0.55)
                    H.net(xoan(x, y, rr * 0.45, 1.3, 14, goc=a), 0.4, 0.16)
                for g in range(2 if not vo else 3):
                    ag = a + rnd.uniform(-0.3, 0.3)
                    d = R + rr * 1.6 + 1.0 + rnd.uniform(0.0, 2.4)
                    H.phan(tron(math.cos(ag) * d, math.sin(ag) * d * 0.86, rnd.uniform(0.55, 1.0), n=8), TRANG, vien=0.45)
            H.in_len(tr)
        fns.append(f)
    return _to("fx/bot_troi.png", S, S, fns, cot=3, fps_goi_y=9, hoat_canh={"chay": [0, 1, 2, 3, 4, 5]},
               ghi_chu=("Bọt sóng xoắn Đông Sơn quanh chỗ trùm TRỒI (ChainView, lớp dưới, tâm = đầu trùm): vòng ngọn sóng cuộn nở 14 → 36 logic "
                        "ở scale 1; 6 khung 9 fps. Đặc mọi khung, không nhân alpha."))

def sinh_long_khi():
    """fx/long_khi.png: Long Khí đầy — vòng sóng xoáy Đông Sơn (sóng chữ S có chấm) chàm sáng + bọt điệp, quay 4 khung."""
    S = 160
    c = S / 2
    fns = []
    for i in range(4):
        def f(tr, i=i):
            a0 = i * (math.tau / 4) / 3
            R = 15.5 * K

            def vong(v, w):
                for j in range(6):
                    a = a0 + j / 6 * math.tau
                    p = [(c + math.cos(a + t * 0.9) * (R - 6 * math.sin(t * 3.14)), c + math.sin(a + t * 0.9) * (R - 6 * math.sin(t * 3.14)))
                         for t in [k / 10 for k in range(11)]]
                    v.net(p, 0, wfn=lambda t: w * (0.4 + 0.6 * math.sin(math.pi * t)))
                    e = p[-1]
                    v.net(xoan(e[0], e[1], 7.0, 1.3, 16, goc=a + 1.2), w * 0.45)
            tr.muc(lambda v: vong(v, 9.0), (0, 0, S, S), a=1.0, lo=0.2)
            m, x0, y0 = tr.mat_na(lambda v: vong(v, 5.0), (0, 0, S, S))
            tr.phu(m, x0, y0, CHAM_SANG, 1.0)

            def bot(v):
                for j in range(6):
                    a = a0 + j / 6 * math.tau + 0.45
                    v.tron(c + math.cos(a) * (R + 3), c + math.sin(a) * (R + 3), 2.6)
            m, x0, y0 = tr.mat_na(bot, (0, 0, S, S))
            tr.phu(np.clip(ndimage.grey_dilation(m, size=(5, 5)), 0, 1), x0, y0, MUC, 1.0)
            tr.phu(m, x0, y0, TRANG, 1.0)
        fns.append(f)
    return _to("fx/long_khi.png", S, S, fns, fps_goi_y=8, hoat_canh={"chay": [0, 1, 2, 3]},
               ghi_chu="Long Khí đầy: tâm khung = tam_hitbox Long Quân, lặp, alpha 0,8. Không quầng sáng (06 §0.1).")


def sinh_nhat():
    """fx/nhat.png: nhặt vỏ sò — 4 thoi nghệ viền mực bung ra + chấm trắng."""
    S = 64
    c = S / 2
    fns = []
    for i in range(4):
        def f(tr, i=i):
            r = 6 + i * 6.5
            s = 6.0 - i * 1.1

            def th(v, k):
                for j in range(4):
                    a = j / 4 * math.tau + 0.785 * (i % 2) * 0.3
                    x, y = c + math.cos(a) * r, c + math.sin(a) * r
                    v.poly([(x + math.cos(a) * s * k * 1.6, y + math.sin(a) * s * k * 1.6), (x - math.sin(a) * s * k * 0.6, y + math.cos(a) * s * k * 0.6),
                            (x - math.cos(a) * s * k, y - math.sin(a) * s * k), (x + math.sin(a) * s * k * 0.6, y - math.cos(a) * s * k * 0.6)])
            tr.muc(lambda v: th(v, 1.45), (0, 0, S, S), a=1.0, lo=0.1)
            m, x0, y0 = tr.mat_na(lambda v: th(v, 1.0), (0, 0, S, S))
            tr.phu(m, x0, y0, NGHE, 1.0)
            if i < 2:
                m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, 5 - i * 2), (0, 0, S, S))
                tr.phu(m, x0, y0, TRANG, 1.0)
        fns.append(f)
    return _to("fx/nhat.png", S, S, fns, fps_goi_y=16, hoat_canh={"chay": [0, 1, 2, 3]}, ghi_chu="nhặt vỏ sò: tại chỗ vỏ biến mất")


def sinh_song_nuoc():
    """fx/song_nuoc.png: sóng trồi/lặn (Thuồng Luồng trồi, lặn; Hóa Rồng; rồng tan) — vòng BỌT CUỘN ĐÔNG SƠN: cụm xoắn giấy viền mực
    (như bot_nuoc của mockup_trum, mô-típ sóng cuộn trống đồng) xếp vòng nở dần, cung sóng mực giữa các cụm, giọt văng. Chơi thử lượt 1:
    "Thuồng Luồng trồi lên không có bọt sóng Đông Sơn". Khung cuối: cụm vỡ thành xoắn nhỏ + giọt (đặc, không mờ dần — 06 §0.1)."""
    S = 192
    c = S / 2
    fns = []
    for i in range(4):
        def f(tr, i=i):
            rnd = random.Random(7)
            H = Hinh(Bien(c, c, K), vien=0.7, seed=11 + i)
            R = 6.0 + i * 3.9                      # bán kính vòng (logic)
            n = 7
            # cung sóng mực mảnh giữa các cụm (vòng nước loang)
            for j in range(n):
                a = (j + 0.5) / n * math.tau
                H.net(cung(0, 0, R * 0.92, a - 0.22, a + 0.22, 7), 0.0, wfn=lambda t: 0.9 * math.sin(math.pi * t) ** 0.6)
            for j in range(n):
                a = j / n * math.tau + rnd.uniform(-0.12, 0.12)
                rr = (3.7 - i * 0.55) * rnd.uniform(0.85, 1.15)
                x, y = math.cos(a) * R, math.sin(a) * R * 0.86
                if i < 3:
                    # cụm bọt: 2 cuộn giấy chồng nhau, mỗi cuộn một xoắn mực (cuộn theo chiều vòng)
                    for k, (dx, dy, kr) in enumerate(((0.0, 0.0, 1.0), (-math.sin(a) * rr * 0.9, math.cos(a) * rr * 0.9, 0.7))):
                        H.phan(tron(x + dx, y + dy, rr * kr, rr * kr * 0.9, n=12), TRANG, vien=0.6)
                        H.net(xoan(x + dx + rr * kr * 0.08, y + dy, rr * kr * 0.62, 1.3, 18, goc=a), 0.42, 0.18)
                else:
                    # vỡ: xoắn nhỏ rời + giọt
                    H.phan(tron(x, y, rr * 0.7, rr * 0.62, n=10), TRANG, vien=0.55)
                    H.net(xoan(x, y, rr * 0.42, 1.2, 14, goc=a), 0.36, 0.15)
                # giọt văng ngoài vòng
                for g in range(2 if i < 3 else 3):
                    ag = a + rnd.uniform(-0.3, 0.3)
                    d = R + rr + 1.0 + rnd.uniform(0.0, 2.0) + i * 0.3
                    H.phan(tron(math.cos(ag) * d, math.sin(ag) * d * 0.86, rnd.uniform(0.45, 0.8), n=8), TRANG, vien=0.45)
            H.in_len(tr)
        fns.append(f)
    return _to("fx/song_nuoc.png", S, S, fns, fps_goi_y=12, hoat_canh={"chay": [0, 1, 2, 3]},
               ghi_chu=("bọt cuộn Đông Sơn nở vòng (lặn, trồi, hóa rồng, rồng tan); vẽ dưới nhân vật. Cỡ thật ~44 logic ở khung cuối. "
                        "Đặc mọi khung (khung cuối = cụm vỡ + giọt), không nhân alpha mờ dần."))


def sinh_vet_nuoc():
    """fx/vet_nuoc.png: vệt nước sau đuôi chuỗi — bọt cuộn điệp tan dần."""
    S = 48
    c = S / 2
    fns = []
    for i in range(4):
        def f(tr, i=i):
            r = 7 + i * 2.2
            mo = 1.0 - i * 0.22
            m, x0, y0 = tr.mat_na(lambda v: v.elip(c, c, r + 3, (r + 3) * 0.75), (0, 0, S, S))
            tr.phu(m, x0, y0, MUC, mo)
            m, x0, y0 = tr.mat_na(lambda v: v.elip(c, c, r, r * 0.75), (0, 0, S, S))
            tr.phu(m, x0, y0, TRANG, mo)
            tr.muc(lambda v: v.net(xoan(c + 1, c, r * 0.7, 1.2, 16), 2.0), (0, 0, S, S), a=mo, lo=0.1)
            if i >= 1:
                tr.xoa(nhieu_muot(S, S, 2.0, 40 + i) > (1.05 - i * 0.18), 0, 0)
        fns.append(f)
    return _to("fx/vet_nuoc.png", S, S, fns, fps_goi_y=10, hoat_canh={"chay": [0, 1, 2, 3]},
               ghi_chu="thả một vệt tại đuôi chuỗi mỗi 0,05 s, chạy hết 4 khung rồi xoá")


def sinh_bong_lan():
    """fx/bong_lan.png: bóng Thuồng Luồng lặn dưới nước — khối chàm-mực thuôn mép rõ + gạch, đầu nhọn chĩa PHẢI (xoay theo hướng)."""
    W, H = 160, 72
    fns = []
    for i in range(2):
        def f(tr, i=i):
            cy = H / 2
            pts = []
            for j in range(15):
                t = j / 14
                x = 18 + t * 124
                y = cy + math.sin(t * 6 + i * 1.6) * 6
                pts.append((x, y))
            body = net_poly(pts, 0, wfn=lambda t: 6 + 26 * math.sin(math.pi * min(1, t * 0.95 + 0.05)) ** 0.7 * (0.55 + 0.45 * t))
            m, x0, y0 = tr.mat_na(lambda v: v.poly(body), (0, 0, W, H))
            tr.nhan(m, x0, y0, CHAM, 1.0, mep=0.3)
            tr.nhan(m, x0, y0, MUC, 0.55, mep=0.3, lo=0.3)
            tr.gach(lambda v: v.poly(body), (0, 0, W, H), goc=-0.785, khoang=9, day=2.6, mau=MUC, a=0.7)
            # mép: viền điệp đứt (nước trên lưng bóng)
            def ve_mep(v):
                for j in range(0, 14, 2):
                    v.duong(pts[j:j + 2], 2.5)
            m2, x0, y0 = tr.mat_na(lambda v: v.net([(p[0], p[1] - 14 * math.sin(math.pi * k / 14)) for k, p in enumerate(pts)], 3.0), (0, 0, W, H))
            tr.phu(m2, x0, y0, CHAM_NHAT, 0.9)
        fns.append(f)
    return _to("fx/bong_lan.png", W, H, fns, fps_goi_y=4, hoat_canh={"chay": [0, 1]},
               ghi_chu="bóng Thuồng Luồng dưới nước khi lặn (đòn B), tâm = vị trí bóng; đầu chĩa PHẢI — xoay theo hướng đuổi.")


def sinh_bao_truoc():
    """fx/bao_truoc.png: cham_than (dấu triện son "!") · mui_huc (chữ V son) · vong_hien (vòng mực loang nơi quái sắp hiện)."""
    S = 80
    c = S / 2
    fns = []
    for i in range(2):   # cham_than
        def f(tr, i=i):
            s = 1.0 + 0.12 * i
            box = [(c - 13 * s, c - 17 * s), (c + 13 * s, c - 17 * s), (c + 13 * s, c + 17 * s), (c - 13 * s, c + 17 * s)]
            from kg_khac import run
            m, x0, y0 = tr.mat_na(lambda v: v.poly(run(box, 1.4, 5, 3)), (0, 0, S, S))
            tr.phu(np.clip(ndimage.grey_dilation(m, size=(7, 7)), 0, 1), x0, y0, MUC, 1.0, mep=0.4)
            tr.phu(m, x0, y0, SON, 1.0, mep=0.4)
            m, x0, y0 = tr.mat_na(lambda v: (v.net([(c, c - 11 * s), (c, c + 4 * s)], 7 * s, 4 * s), v.tron(c, c + 10 * s, 3.6 * s)), (0, 0, S, S))
            tr.phu(m, x0, y0, TRANG, 1.0)
        fns.append(f)
    for i in range(2):   # mui_huc chĩa phải
        def f(tr, i=i):
            def v_(v, w):
                for k in range(2):
                    x = c - 12 + k * 16 + i * 4
                    v.duong([(x - 10, c - 16), (x + 6, c), (x - 10, c + 16)], w)
            tr.muc(lambda v: v_(v, 13), (0, 0, S, S), a=1.0, lo=0.1)
            m, x0, y0 = tr.mat_na(lambda v: v_(v, 7), (0, 0, S, S))
            tr.phu(m, x0, y0, SON, 1.0)
        fns.append(f)
    for i in range(2):   # vong_hien: vòng mực loang nét đứt + chấm son
        def f(tr, i=i):
            R = 26 + i * 4
            tr.muc(lambda v: [v.duong(cung(c, c, R, a0, a0 + 0.5, 6), 4.5) for a0 in [j / 10 * math.tau + i * 0.3 for j in range(10)]],
                   (0, 0, S, S), a=0.9, lo=0.3)
            muc_loang(tr, c, c, 8 + i * 4, seed=12, a=1.0, giot=4, tua_n=5)
        fns.append(f)
    return _to("fx/bao_truoc.png", S, S, fns, cot=6, fps_goi_y=8,
               hoat_canh={"cham_than": [0, 1], "mui_huc": [2, 3], "vong_hien": [4, 5]},
               ghi_chu=("bổ trợ Telegraph vẽ bằng code (HUONG §6.2: gạch son 45° + viền son nét đứt + mũi V): cham_than (dấu triện son) nhấp "
                        "trên đầu quái sắp ra đòn > 15; mui_huc đặt ở đầu làn húc (chĩa PHẢI, xoay theo dir); vong_hien tại nơi quái sắp hiện 0,6 s. "
                        "Nền gạch son lát lặp: fx/gach_son.png."))


def sinh_gach_son():
    """fx/gach_son.png: texture lát lặp 128 × 128 nét gạch son 45° (nét thuôn, mép sần) để view tô làn/vòng báo trước (HUONG §6.2)."""
    S = 128

    def f(tr):
        def g(v):
            # đường x − y = const, chu kỳ 16 px theo x → lát lặp liền 128
            for k in range(-12, 14):
                o = k * 16
                for dx in (-S, 0, S):
                    v.net([(o + dx - 8, -8), (o + dx + S + 8, S + 8)], 0, wfn=lambda t: 3.6 * (0.6 + 0.4 * math.sin(t * 9.4 + k)))
        m, x0, y0 = tr.mat_na(g, (0, 0, S, S))
        tr.phu(m, x0, y0, SON, 1.0, mep=0.25)
    a = KK.khung(S, S, f, seed=21)
    chung.luu(a, "fx/gach_son.png")
    _dk("fx/gach_son.png", (S, S), 1, lat_lap=True,
        ghi_chu=("Lát lặp (texture_repeat): gạch son 45°, chu kỳ 16 px texture theo x. View tô vùng báo trước bằng texture này (xoay UV theo làn, "
                 "alpha 0,35 → 0,6 nhấp) + viền son nét đứt + mũi V (fx/bao_truoc.png). Gạch cảnh là mực '/', báo trước là son — không lẫn."))
    return a


def sinh_bong():
    """fx/bong.png: bóng đổ elip mực 30% mép sần, 4 cỡ ×4 (HUONG §3)."""
    co = [(40, 16), (64, 24), (128, 40), (256, 64)]
    W = sum(w for w, _ in co) + 8 * len(co)
    Hh = max(h for _, h in co) + 8
    tr = KK.Tranh(W, Hh, ss=3, seed=5, giay=None, toi_mep=0.0)
    vung = []
    x = 4
    for w, h in co:
        def f(v, x=x, w=w, h=h):
            v.elip(x + w / 2, 4 + h / 2, w / 2 - 2, h / 2 - 2)
        m, x0, y0 = tr.mat_na(f, (x, 4, x + w, 4 + h))
        tr.nhan(m, x0, y0, MUC, 1.0, mep=0.35, lo=0.15)
        vung.append([x, 4, w, h])
        x += w + 8
    a = tr.rgba()
    chung.luu(a, "fx/bong.png")
    chung.dang_ky("fx/bong.png", vung=vung, co=[list(c) for c in co], alpha=0.3, ti_le=TI,
                  ghi_chu="vung = [x, y, rộng, cao] px texture từng cỡ (logic: 10×4, 16×6, 32×10, 64×16); modulate alpha 0,3; scale ti_le")
    return a


def sinh_dau_trang_thai():
    """fx/dau_trang_thai.png: dấu trên đầu quái — Cháy, Độc, Chậm, Trói, Choáng (06 §3.9), mỗi loại 2 khung nhấp. Ô 48 px (12 logic)."""
    S = 48
    c = S / 2
    fns = []

    def nen_dau(tr, i):
        m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, 19), (0, 0, S, S))
        tr.phu(m, x0, y0, MUC, 1.0, mep=0.3)
        m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, 15.5), (0, 0, S, S))
        tr.phu(m, x0, y0, TRANG, 1.0)

    def chay(tr, i):
        nen_dau(tr, i)
        s = 1 + 0.08 * i
        lua = muot([(c, c - 12 * s), (c + 7, c - 2), (c + 6, c + 6), (c, c + 10), (c - 6, c + 6), (c - 7, c - 3), (c - 3, c - 6)], 3, kin=True)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(lua), (0, 0, S, S))
        tr.phu(m, x0, y0, SON, 1.0)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(muot([(c, c - 4), (c + 3.5, c + 3), (c, c + 7), (c - 3.5, c + 3)], 2, kin=True)), (0, 0, S, S))
        tr.phu(m, x0, y0, NGHE, 1.0)

    def doc(tr, i):
        nen_dau(tr, i)
        giot = muot([(c, c - 11), (c + 6.5, c + 1), (c + 5, c + 8), (c, c + 10), (c - 5, c + 8), (c - 6.5, c + 1)], 3, kin=True)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(giot), (0, 0, S, S))
        tr.phu(m, x0, y0, MUC, 1.0)
        m, x0, y0 = tr.mat_na(lambda v: (v.tron(c - 2, c + 2 - i, 1.8), v.tron(c + 2.5, c + 5, 1.2)), (0, 0, S, S))
        tr.phu(m, x0, y0, TRANG, 1.0)

    def cham(tr, i):
        nen_dau(tr, i)
        tr.muc(lambda v: v.net(xoan(c, c, 10, 2.0 + 0.2 * i, 40), 3.0), (0, 0, S, S), a=1.0, mau=CHAM, lo=0.0)

    def troi(tr, i):
        nen_dau(tr, i)
        for s in (-1, 1):
            tr.muc(lambda v, s=s: v.net([(c - 11, c + s * 4 - i), (c, c - s * 3), (c + 11, c + s * 4 + i)], 3.4, muot_n=4), (0, 0, S, S), a=1.0, lo=0.0)
        m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, 4), (0, 0, S, S))
        tr.phu(m, x0, y0, NGHE, 1.0)

    def choang(tr, i):
        nen_dau(tr, i)
        for j in range(3):
            a = j / 3 * math.tau + i * 0.5
            x, y = c + math.cos(a) * 8, c + math.sin(a) * 5
            m, x0, y0 = tr.mat_na(lambda v, x=x, y=y: v.poly(sao_poly(x, y, 4, 5.5, 2.0, 0.0)), (0, 0, S, S))
            tr.phu(np.clip(ndimage.grey_dilation(m, size=(3, 3)), 0, 1), x0, y0, MUC, 1.0)
            tr.phu(m, x0, y0, NGHE, 1.0)

    for fn in (chay, doc, cham, troi, choang):
        for i in range(2):
            fns.append(lambda tr, fn=fn, i=i: fn(tr, i))
    return _to("fx/dau_trang_thai.png", S, S, fns, cot=2, fps_goi_y=3,
               thu_tu=["chay", "doc", "cham", "troi", "choang"],
               ghi_chu="hàng = loại (thu_tu: Cháy, Độc, Chậm, Trói, Choáng), cột = khung nhấp; đặt trên đầu quái, scale ti_le.")


# ---------------------------------------------------------------- vật phẩm + hộ vệ

def sinh_vo_so():
    """vat_pham/vo_so.png: ỐC TIỀN (ốc sứ một mảnh có khe răng, 04 §2), 2 khung (khung 1 lấp lánh)."""
    S = 56
    c = S / 2
    fns = []
    for i in range(2):
        def f(tr, i=i):
            T = Bien(c, c + 2, K)
            H = Hinh(T, vien=0.8, seed=3)
            vo = muot(tron(0, 0, 4.6, 3.3, n=12, goc=-0.35), 3, kin=True)
            H.phan(vo, NGHE_NHAT)
            H.gach(vo, khoang=1.0, day=0.38, tu=0.6)
            # khe răng giữa
            H.khoi(net_poly([(-3.0, 1.1), (0, 0.2), (3.0, -0.9)], 1.3, muot_n=3))
            for j in range(5):
                x = -2.2 + j * 1.1
                y = 0.85 - j * 0.42
                H.khac([(x, y - 0.5), (x, y + 0.5)], 0.32, het=True)
            H.phan(net_poly([(-3.5, -1.6), (-1.0, -2.6), (2.0, -2.9)], 0.75, muot_n=3), NGHE, vien=0.0)
            if i == 1:
                H.sang_poly([(-1.6, -3.2), (-1.2, -2.2), (-0.2, -1.9), (-1.2, -1.6), (-1.6, -0.6), (-2.0, -1.6), (-3.0, -1.9), (-2.0, -2.2)])
            H.in_len(tr)
        fns.append(f)
    return _to("vat_pham/vo_so.png", S, S, fns, fps_goi_y=3, hoat_canh={"nhap": [0, 1]},
               ghi_chu="ốc tiền (04 §2) rơi trên sàn; khung 1 lấp lánh; nhặt → fx/nhat.png. Tâm khung = vị trí.")


def sinh_ho_ve():
    """ho_ve/ran_nuoc.png (rắn nước ~8 logic, 2 khung), ho_ve/chim_lac.png (chim Lạc lửa ~10 logic: bay 2 + lao 1), fx/xoay_nuoc.png."""
    out = []
    # rắn nước: thân chàm sáng uốn S, vảy đục, đầu nhìn phải
    S = 112
    fns = []
    for i in range(2):
        def f(tr, i=i):
            T = Bien(S / 2, S / 2, K)
            H = Hinh(T, vien=0.75, seed=2)
            pts = [(-6.5 + t * 11, math.sin(t * 6.0 + i * 1.6) * 1.8) for t in [k / 10 for k in range(11)]]
            body = net_poly(pts, 0, wfn=lambda t: 0.8 + 2.4 * t ** 0.6)
            H.phan(body, CHAM_SANG)
            for k in range(2, 10, 2):
                H.khac([(pts[k][0] - 0.3, pts[k][1] - 0.6), (pts[k][0] + 0.3, pts[k][1] + 0.6)], 0.35, het=True)
            hx, hy = pts[-1]
            dau = muot(tron(hx + 1.3, hy, 2.2, 1.6, n=10), 2, kin=True)
            H.phan(dau, CHAM_SANG)
            H.phan(tron(hx + 1.6, hy - 0.5, 0.65, n=8), TRANG, vien=0.35)
            H.net([(hx + 3.4, hy + 0.2), (hx + 4.6, hy + 0.9 * (1 if i else -1))], 0.35, 0.2)
            H.in_len(tr)
        fns.append(f)
    out.append(("ho_ve/ran_nuoc.png", _to("ho_ve/ran_nuoc.png", S, S, fns, fps_goi_y=6, hoat_canh={"boi": [0, 1]},
                                        ghi_chu="Rắn Nước hộ vệ (thuy_ran_nuoc): vẽ nhìn PHẢI, xoay theo hướng bơi quanh người; tâm khung = pos.")))
    # chim Lạc lửa theo dáng chim trên mặt trống đồng Đông Sơn (HUONG §1.2, mã mẫu canh.chim_lac): cổ dài cong, MỎ DÀI NHỌN,
    # MÀO lông vuốt ra sau, cánh dang in nghệ có nét đục lông, ĐUÔI DÀI xoè 3 lông. Đòn của ta → nghệ + mực (không son, HUONG §4).
    S = 144
    fns = []
    for i, kieu in enumerate(("bay0", "bay1", "lao")):
        def f(tr, kieu=kieu):
            T = Bien(S / 2 - 0.6 * K, S / 2 + 1.5 * K, K)
            H = Hinh(T, vien=0.75, seed=4)
            lao = kieu == "lao"
            co_x = 1.4 if lao else 0.0          # lao: cổ vươn thẳng ra trước
            # đuôi dài xoè: 3 lông nghệ viền mực, lông giữa dài nhất
            for goc, dai, w in ((-0.28, 7.5, 1.5), (0.0, 9.5, 1.7), (0.3, 7.0, 1.5)):
                g = goc * (0.45 if lao else 1.0)
                e = (-3.2 - dai * math.cos(g), 0.4 + dai * math.sin(g))
                H.phan(net_poly([(-2.6, 0.3), ((-2.6 + e[0]) / 2, (0.3 + e[1]) / 2 - 0.3), e], w, 0.35, muot_n=3), NGHE, vien=0.5)
                H.khac([(-3.4, 0.3 + g), ((-3.0 + e[0]) * 0.55, (0.3 + e[1]) * 0.55)], 0.3, 0.12, het=True)
            # cánh xa (sau thân) khi bay: mảng nghệ nhạt hơn, nhỏ
            if not lao:
                up = 1.0 if kieu == "bay0" else -0.75
                canh_xa = [(-0.4, -0.6), (1.4, -0.9), (0.6, -5.0 * up), (-0.6, -7.4 * up), (-1.6, -5.6 * up), (-2.2, -2.6 * up)]
                H.phan(muot(canh_xa, 2, kin=True), NGHE_NHAT, vien=0.55)
            # thân: giọt mực thuôn
            than = muot([(-3.6, 0.5), (-1.0, -1.5), (2.2, -1.4), (3.4, -0.2), (1.6, 1.4), (-1.6, 1.4)], 3, kin=True)
            H.khoi(than)
            H.khac([(-2.6, 0.2), (1.8, -0.6)], 0.35, 0.15, het=True)
            # cổ dài cong lên + đầu
            cx_, cy_ = (5.4 + co_x, -3.4 + co_x * 1.6)
            H.net([(2.4, -0.9), (3.6 + co_x * 0.6, -2.2 + co_x * 0.8), (cx_ - 0.6, cy_ + 0.6)], 1.7, 1.1, muot_n=3)
            H.khoi(muot(tron(cx_, cy_, 1.35, 1.15, n=10), 2, kin=True))
            # mỏ dài nhọn (chữ ký chim Lạc)
            H.khoi([(cx_ + 0.6, cy_ - 0.95), (cx_ + 8.6, cy_ + 0.45), (cx_ + 0.8, cy_ + 0.75)])
            H.khac([(cx_ + 1.6, cy_ - 0.1), (cx_ + 6.0, cy_ + 0.4)], 0.26, 0.08, het=True)
            # mào lông: 2 nét mực vút lên rồi vuốt ra sau
            H.net([(cx_ - 0.1, cy_ - 1.0), (cx_ - 0.6, cy_ - 3.4), (cx_ - 2.4, cy_ - 4.9)], 0.95, 0.22, muot_n=3)
            H.net([(cx_ - 0.7, cy_ - 0.7), (cx_ - 1.8, cy_ - 2.6), (cx_ - 3.8, cy_ - 3.3)], 0.75, 0.18, muot_n=3)
            # mắt: vòng giấy, tròng nghệ (phe ta), con ngươi mực
            H.phan(tron(cx_ + 0.15, cy_ - 0.2, 0.55, n=8), TRANG, vien=0.0)
            H.khoi(tron(cx_ + 0.25, cy_ - 0.2, 0.24, n=6))
            if lao:
                # cánh khép dọc thân: một dải nghệ, nét đục lông; vệt tốc độ mực phía sau
                canh = muot([(-3.0, -0.6), (1.6, -1.6), (2.8, -1.0), (-0.4, 0.4), (-4.2, 0.6)], 2, kin=True)
                H.phan(canh, NGHE, vien=0.6)
                for x in (-2.4, -0.8, 0.8):
                    H.khac([(x, -0.9 + x * 0.05), (x - 1.2, 0.2)], 0.3, 0.12, het=True)
                for y in (-2.4, 0.2, 2.6):
                    H.net([(-14.5, y), (-11.0, y * 0.8)], 0.5, 0.12)
            else:
                # cánh gần dang rộng: nghệ đặc, viền mực, 3 nét đục lông chéo về sau
                up = 1.0 if kieu == "bay0" else -0.75
                # mép trước cong vút lên-sau, mép sau 4 lông nhọn (răng cưa) như chim trên trống đồng
                canh = [(2.2, -0.8), (1.8, -4.2), (0.4, -8.0), (-2.4, -10.8), (-2.4, -8.4), (-4.2, -8.9), (-3.6, -6.5),
                        (-5.4, -6.6), (-4.2, -4.3), (-5.6, -3.9), (-2.8, -0.6)]
                canh = [(x, y * up) for x, y in canh]
                H.phan(muot(canh, 1, kin=True), NGHE, vien=0.75)
                for (xa, ya), (xb, yb) in (((0.6, -1.6), (-1.8, -9.0)), ((-0.4, -1.4), (-3.2, -7.4)), ((-1.4, -1.2), (-4.2, -4.8))):
                    H.khac([(xa, ya * up), (xb, yb * up)], 0.34, 0.12, het=True)
                H.gach(muot(canh, 1, kin=True), khoang=1.0, day=0.35, tu=0.7)
            H.in_len(tr)
        fns.append(f)
    out.append(("ho_ve/chim_lac.png", _to("ho_ve/chim_lac.png", S, S, fns, fps_goi_y=8, hoat_canh={"bay": [0, 1], "lao": [2]},
                                        ghi_chu=("Chim Lạc Lửa hộ vệ (hoa_chim_lac), dáng chim trống đồng: mỏ dài, mào, cánh dang nghệ, đuôi dài. "
                                                 "Vẽ nhìn PHẢI (lật/xoay theo hướng bay); tâm khung = pos (thân); khung lao khi `lao = true`."))))
    # xoáy nước (Nước Xoáy, bán kính 18 logic): vòng xoắn chàm + bọt
    S = 176
    c = S / 2
    fns = []
    for i in range(4):
        def f(tr, i=i):
            a0 = i * math.tau / 12

            def xo(v, w):
                for j in range(3):
                    v.net(xoan(c, c, 17.5 * K, 1.1, 50, goc=a0 + j * math.tau / 3), w)
            m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, 17.5 * K), (0, 0, S, S))
            tr.nhan(m, x0, y0, CHAM, 0.55, van=0.3)
            tr.muc(lambda v: xo(v, 9), (0, 0, S, S), a=1.0, lo=0.2)
            m, x0, y0 = tr.mat_na(lambda v: xo(v, 4.5), (0, 0, S, S))
            tr.phu(m, x0, y0, TRANG, 1.0)
        fns.append(f)
    out.append(("fx/xoay_nuoc.png", _to("fx/xoay_nuoc.png", S, S, fns, fps_goi_y=10, hoat_canh={"chay": [0, 1, 2, 3]}, ban_kinh=18,
                                        ghi_chu="Nước Xoáy (thuy_nuoc_xoay): tâm = pos, cỡ thật bán kính 18 logic ở scale ti_le; nhân scale theo radius/18; mờ theo `left`.")))
    return out


def sinh() -> list:
    chung.bo_dang_ky("fx/the_hoi_mau.png")   # thẻ Hồi máu pixel cũ: F đã chuyển sang ui/bieu_tuong_hoi_mau.png (HD, D2)
    muc = [("fx/trung.png", sinh_trung()), ("fx/chet.png", sinh_chet()), ("fx/no.png", sinh_no()),
           ("fx/no_vo_dau.png", sinh_no_vo_dau()), ("fx/chay_sem.png", sinh_chay_sem()), ("fx/bot_troi.png", sinh_bot_troi()),
           ("fx/long_khi.png", sinh_long_khi()), ("fx/nhat.png", sinh_nhat()), ("fx/song_nuoc.png", sinh_song_nuoc()),
           ("fx/vet_nuoc.png", sinh_vet_nuoc()), ("fx/bong_lan.png", sinh_bong_lan()), ("fx/bao_truoc.png", sinh_bao_truoc()),
           ("fx/gach_son.png", sinh_gach_son()), ("fx/bong.png", sinh_bong()), ("fx/dau_trang_thai.png", sinh_dau_trang_thai()),
           ("vat_pham/vo_so.png", sinh_vo_so())]
    muc += sinh_ho_ve()
    if CHAM_MEP:
        raise SystemExit("kg_fx: khung chạm mép:\n  " + "\n  ".join(CHAM_MEP))
    return [(t, a, 1) for t, a in muc]


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
