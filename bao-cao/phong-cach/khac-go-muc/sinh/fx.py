"""Hiệu ứng trận kiểu khắc gỗ: đạn địch (ngọc hồng viền mực + quầng điệp), lao đồng, báo trước son gạch,
mực loang (quái hiện/chết), nổ kỹ năng (sao đồng rực), số sát thương (chữ mực / dấu son chí mạng)."""
import math
import random

import numpy as np
from scipy import ndimage

from khac import net_poly, muot, sao_poly, cung, run, nhieu_muot, PHONG_DAM, hex2f, vong_tiep_tuyen
from mau import MUC, SON, NGHE, TRANG, CHAM, DAN_A, DAN_B, DAN_VIEN, NGHE_NHAT


def tron(cx, cy, r, n=20):
    return [(cx + math.cos(i / n * 6.2832) * r, cy + math.sin(i / n * 6.2832) * r) for i in range(n)]


# ---------------------------------------------------------------- đạn địch

def dan_dich(tr, x, y, r=14, huong=None, loai="a", duoi=1.0):
    """Ngọc hồng: vành mực 3 px -> quầng điệp 4 px -> lõi hồng rực -> chấm sáng. Đọc được trên giấy, cát, chàm, mực."""
    loi = DAN_A if loai == "a" else DAN_B
    if huong is not None and duoi > 0:
        hx, hy = huong
        L = math.hypot(hx, hy) or 1
        hx, hy = hx / L, hy / L
        tail = [(x - hx * r * 3.2 * duoi, y - hy * r * 3.2 * duoi), (x, y)]

        def t(v):
            v.net(tail, 0, wfn=lambda s: r * 1.5 * s ** 1.2)
        m, x0, y0 = tr.mat_na(t, (x - r * 5, y - r * 5, x + r * 5, y + r * 5))
        tr.phu(m, x0, y0, loi, 0.45)
    tr.quang(x, y, r * 2.4, loi, a=0.45, kieu="nhan", mu=2.0)

    def a(v):
        v.tron(x, y, r + 7)
    m, x0, y0 = tr.mat_na(a, (x - r - 10, y - r - 10, x + r + 10, y + r + 10))
    tr.phu(m, x0, y0, MUC, 1.0)

    def b(v):
        v.tron(x, y, r + 3.6)
    m, x0, y0 = tr.mat_na(b, (x - r - 10, y - r - 10, x + r + 10, y + r + 10))
    tr.phu(m, x0, y0, DAN_VIEN, 1.0)

    def c(v):
        v.tron(x, y, r)
    m, x0, y0 = tr.mat_na(c, (x - r - 4, y - r - 4, x + r + 4, y + r + 4))
    tr.phu(m, x0, y0, loi, 1.0)

    def d(v):
        v.elip(x - r * 0.32, y - r * 0.34, r * 0.34, r * 0.24)
    m, x0, y0 = tr.mat_na(d, (x - r, y - r, x + r, y + r))
    tr.phu(m, x0, y0, "#FFFFFF", 0.95)


# ---------------------------------------------------------------- lao đồng người chơi

def lao_dong(tr, x, y, goc, dai=58, rong=13, vet=1.0):
    ca, sa = math.cos(goc), math.sin(goc)
    nx, ny = -sa, ca
    tip = (x + ca * dai * 0.5, y + sa * dai * 0.5)
    back = (x - ca * dai * 0.5, y - sa * dai * 0.5)
    mid = (x + ca * dai * 0.05, y + sa * dai * 0.05)
    body = [tip, (mid[0] + nx * rong / 2, mid[1] + ny * rong / 2), back, (mid[0] - nx * rong / 2, mid[1] - ny * rong / 2)]
    if vet:
        def s(v):
            for o, L in ((-0.32, 1.0), (0.0, 1.5), (0.32, 0.9)):
                b0 = (back[0] + nx * rong * o, back[1] + ny * rong * o)
                v.net([b0, (b0[0] - ca * dai * L * vet, b0[1] - sa * dai * L * vet)], 0, wfn=lambda t: 3.4 * (1 - t))
        tr.muc(s, (x - dai * 3, y - dai * 3, x + dai * 3, y + dai * 3), a=0.8)
        tr.quang(x, y, dai * 0.8, NGHE, a=0.35, kieu="nhan", mu=2)

    def a(v):
        v.poly([(px + (px - x) * 0.18 + 0, py + (py - y) * 0.18) for px, py in body])
    m, x0, y0 = tr.mat_na(a, (x - dai, y - dai, x + dai, y + dai))
    tr.phu(m, x0, y0, MUC, 1.0)

    def b(v):
        v.poly(body)
    m, x0, y0 = tr.mat_na(b, (x - dai, y - dai, x + dai, y + dai))
    tr.phu(m, x0, y0, NGHE, 1.0)

    def c(v):
        v.net([(x + ca * dai * 0.38, y + sa * dai * 0.38), (x - ca * dai * 0.3, y - sa * dai * 0.3)], 0, wfn=lambda t: 3.2 * math.sin(math.pi * t))
    m, x0, y0 = tr.mat_na(c, (x - dai, y - dai, x + dai, y + dai))
    tr.phu(m, x0, y0, TRANG, 1.0)


# ---------------------------------------------------------------- báo trước

def bao_truoc_lan(tr, p0, p1, rong, a=0.55, mui=True):
    """Làn húc: gạch son 45° + viền son nét đứt + mũi tên chữ V."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    h = rong / 2
    poly = [(p0[0] + nx * h, p0[1] + ny * h), (p1[0] + nx * h, p1[1] + ny * h), (p1[0] - nx * h, p1[1] - ny * h), (p0[0] - nx * h, p0[1] - ny * h)]
    bb = (min(p[0] for p in poly) - 10, min(p[1] for p in poly) - 10, max(p[0] for p in poly) + 10, max(p[1] for p in poly) + 10)
    tr.gach(lambda v: v.poly(poly), bb, goc=math.atan2(uy, ux) + 0.785, khoang=13, day=4.0, mau=SON, a=a + 0.2)

    def f(v):
        v.poly(poly)
    m, x0, y0 = tr.mat_na(f, bb)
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


def vach_ngam(tr, p0, p1, w=3.0, a=0.8):
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L

    def g(v):
        t = 0
        while t < L:
            t1 = min(L, t + 14)
            v.duong([(p0[0] + ux * t, p0[1] + uy * t), (p0[0] + ux * t1, p0[1] + uy * t1)], w)
            t += 26
    bb = (min(p0[0], p1[0]) - 8, min(p0[1], p1[1]) - 8, max(p0[0], p1[0]) + 8, max(p0[1], p1[1]) + 8)
    m, x0, y0 = tr.mat_na(g, bb)
    tr.phu(m, x0, y0, SON, a)


def bao_truoc_vong(tr, cx, cy, r, a=0.55):
    tr.gach(lambda v: v.tron(cx, cy, r), (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6), goc=0.785, khoang=13, day=4.0, mau=SON, a=a + 0.2)

    def f(v):
        v.tron(cx, cy, r)
    m, x0, y0 = tr.mat_na(f, (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6))
    tr.nhan(m, x0, y0, SON, a * 0.4)

    def g(v):
        n = int(2 * math.pi * r / 34)
        for i in range(n):
            a0 = i / n * 6.2832
            v.duong(cung(cx, cy, r, a0, a0 + 0.62 * 6.2832 / n, 6), 5)
    m, x0, y0 = tr.mat_na(g, (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6))
    tr.phu(m, x0, y0, SON, 0.95)


# ---------------------------------------------------------------- mực loang

def muc_loang(tr, cx, cy, R, seed=0, a=0.9, mau=MUC, giot=14):
    """Vết mực loang: khối nhiễu ngưỡng + tua + giọt bắn. Quái chết / quái hiện ra."""
    rnd = random.Random(seed)
    n = int(R * 2.6)
    x0, y0 = int(cx - n / 2), int(cy - n / 2)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    d = np.sqrt((xx - n / 2) ** 2 + (yy - n / 2) ** 2) / R
    ang = np.arctan2(yy - n / 2, xx - n / 2)
    no = nhieu_muot(n, n, max(1.5, R * 0.08), seed) - 0.5
    tua = np.zeros_like(d)
    for i in range(9):
        a0 = rnd.uniform(-3.14, 3.14)
        w = rnd.uniform(0.08, 0.22)
        L = rnd.uniform(0.9, 1.25)
        da = np.angle(np.exp(1j * (ang - a0)))
        tua = np.maximum(tua, np.clip(1 - np.abs(da) / w, 0, 1) * L * (1 - d / 1.3))
    f = (0.72 - d) + no * 0.55 + tua * 0.5
    m = np.clip(f * 6, 0, 1)
    m = ndimage.gaussian_filter(m, 0.6)
    tr.nhan(m, x0, y0, mau, a, mep=0.3, lo=0.25)

    def g(v):
        for i in range(giot):
            aa = rnd.uniform(0, 6.28)
            rr = R * rnd.uniform(0.9, 1.35)
            v.tron(cx + math.cos(aa) * rr, cy + math.sin(aa) * rr, rnd.uniform(1.5, 5.0) * R / 40)
    tr.muc(g, (cx - R * 1.6, cy - R * 1.6, cx + R * 1.6, cy + R * 1.6), a=a, mau=mau)


# ---------------------------------------------------------------- nổ kỹ năng

def no_ky_nang(tr, cx, cy, R, seed=0, mau_chinh=NGHE):
    """Nổ đồng rực (Lửa Lan / đòn kỹ năng): sao gãy khúc vàng nghệ, lõi trắng điệp, viền mực răng cưa,
    vòng tiếp tuyến bung ra, tia lửa hình thoi."""
    rnd = random.Random(seed)
    tr.quang(cx, cy, R * 2.2, mau_chinh, a=0.55, kieu="nhan", mu=1.5)
    tr.quang(cx, cy, R * 1.3, "#FFF6D8", a=0.55, kieu="cong", mu=1.4)
    pts = []
    n = 18
    for i in range(n * 2):
        a = i / (n * 2) * 6.2832 + rnd.uniform(-0.05, 0.05)
        r = R * (rnd.uniform(0.95, 1.25) if i % 2 == 0 else rnd.uniform(0.52, 0.62))
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    bb = (cx - R * 1.8, cy - R * 1.8, cx + R * 1.8, cy + R * 1.8)
    # vành mực ngoài
    outer = [(cx + (x - cx) * 1.09, cy + (y - cy) * 1.09) for x, y in pts]
    m, x0, y0 = tr.mat_na(lambda v: v.poly(outer), bb)
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.4)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(pts), bb)
    tr.phu(m, x0, y0, mau_chinh, 1.0)
    inner = sao_poly(cx, cy, 9, R * 0.55, R * 0.32, rnd.uniform(0, 1))
    m, x0, y0 = tr.mat_na(lambda v: v.poly(muot(inner, 2, kin=True)), bb)
    tr.phu(m, x0, y0, "#FFF2C8", 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, R * 0.22), bb)
    tr.phu(m, x0, y0, "#FFFFFF", 1.0)

    # đục: tia mực trong sao (như nét khắc)
    def k(v):
        for i in range(0, n * 2, 2):
            x, y = pts[i]
            v.net([(cx + (x - cx) * 0.62, cy + (y - cy) * 0.62), (cx + (x - cx) * 0.93, cy + (y - cy) * 0.93)], 0,
                  wfn=lambda t: R * 0.05 * math.sin(math.pi * t))
    tr.muc(k, bb, a=0.85)
    # vòng tiếp tuyến bung + tia lửa thoi
    bb2 = (cx - R * 2.2, cy - R * 2.2, cx + R * 2.2, cy + R * 2.2)

    def g(v):
        vong_tiep_tuyen(v, cx, cy, R * 1.48, 14, R * 0.085, R * 0.028, cham=True)
    tr.muc(g, bb2, a=0.9)
    for i in range(12):
        a = rnd.uniform(0, 6.28)
        r = R * rnd.uniform(1.25, 1.95)
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        s = R * rnd.uniform(0.07, 0.13)
        th = [(x + math.cos(a) * s * 2.2, y + math.sin(a) * s * 2.2), (x - math.sin(a) * s * 0.7, y + math.cos(a) * s * 0.7),
              (x - math.cos(a) * s * 1.2, y - math.sin(a) * s * 1.2), (x + math.sin(a) * s * 0.7, y - math.cos(a) * s * 0.7)]
        big = [(x + (px - x) * 1.45, y + (py - y) * 1.45) for px, py in th]
        m, x0, y0 = tr.mat_na(lambda v: v.poly(big), bb2)
        tr.phu(m, x0, y0, MUC, 1.0)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(th), bb2)
        tr.phu(m, x0, y0, mau_chinh, 1.0)


def song_trong(tr, cx, cy, R, a=0.9, mau=NGHE, day=10):
    """Sóng vòng (sóng Hóa Rồng / trống đồng): hai vòng răng cưa."""
    def f(v):
        v.vong(cx, cy, R, day)
        for i in range(60):
            a0 = i / 60 * 6.2832
            a1 = (i + 0.5) / 60 * 6.2832
            a2 = (i + 1) / 60 * 6.2832
            v.poly([(cx + math.cos(a0) * (R + day / 2), cy + math.sin(a0) * (R + day / 2)),
                    (cx + math.cos(a1) * (R + day * 1.9), cy + math.sin(a1) * (R + day * 1.9)),
                    (cx + math.cos(a2) * (R + day / 2), cy + math.sin(a2) * (R + day / 2))])
    bb = (cx - R - day * 3, cy - R - day * 3, cx + R + day * 3, cy + R + day * 3)
    m, x0, y0 = tr.mat_na(f, bb)
    tr.phu(m, x0, y0, mau, a)


# ---------------------------------------------------------------- số sát thương

def so_sat_thuong(tr, text, x, y, co=54, kieu="thuong", goc=0.0):
    if kieu == "chi_mang":
        w = co * (0.62 * len(text) + 0.7)
        h = co * 1.25
        ca, sa = math.cos(goc), math.sin(goc)
        box = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
        box = [(x + px * ca - py * sa, y + px * sa + py * ca) for px, py in box]
        bb = (x - w, y - h * 1.5, x + w, y + h * 1.5)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(run(box, 2.0, 5, 3)), bb)
        tr.phu(m, x0, y0, SON, 1.0, mep=0.6)
        m, x0, y0 = tr.mat_na(lambda v: v.poly(run([(x + (px - x) * 0.86, y + (py - y) * 0.8) for px, py in box], 1.2, 5, 4)), bb)
        m2, _, _ = tr.mat_na(lambda v: v.poly(run([(x + (px - x) * 0.8, y + (py - y) * 0.7) for px, py in box], 1.2, 5, 4)), bb)
        tr.phu(np.clip(m - m2, 0, 1), x0, y0, "#F6D9C0", 0.9)
        m, x0, y0 = tr.mat_na(lambda v: v.chu(text, x, y + co * 0.02, co), bb)
        tr.phu(m, x0, y0, TRANG, 1.0, mep=0.5)
        return
    bb = (x - co * len(text), y - co * 1.5, x + co * len(text), y + co * 1.5)
    m, x0, y0 = tr.mat_na(lambda v: v.chu(text, x, y, co, vien=co * 0.14), bb)
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.4)
    m, x0, y0 = tr.mat_na(lambda v: v.chu(text, x, y, co), bb)
    tr.phu(m, x0, y0, NGHE_NHAT if kieu == "vang" else TRANG, 1.0)


def chu_vien(tr, text, x, y, co, mau=TRANG, vien=MUC, day=0.13, neo="mm", phong=PHONG_DAM, a=1.0):
    bb = (x - co * len(text) * 1.2 - 20, y - co * 1.6, x + co * len(text) * 1.2 + 20, y + co * 1.6)
    if vien:
        m, x0, y0 = tr.mat_na(lambda v: v.chu(text, x, y, co, phong=phong, neo=neo, vien=co * day), bb)
        tr.phu(m, x0, y0, vien, a, mep=0.3)
    m, x0, y0 = tr.mat_na(lambda v: v.chu(text, x, y, co, phong=phong, neo=neo), bb)
    tr.phu(m, x0, y0, mau, a)
