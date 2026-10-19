#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Lõi vẽ "Sơn mài phát sáng" — mọi hình sinh bằng code (Pillow + numpy + scipy + OpenCV).

Mô hình:
  * Canvas: ảnh float32 RGB *premultiplied* + alpha. Pha trộn: thường / cộng (phát sáng) / screen / nhân.
  * Mặt nạ (mask): float32 (H, W) 0..1, rasterize đa giác bằng supersampling ×4 TRONG KHUNG BAO (nhanh, khử răng cưa).
  * Pen: phép biến đổi (dịch, tỉ lệ, xoay, lật) — nhân vật/quái/đạo cụ vẽ bằng đơn vị "px logic" (khung 270×480)
    rồi render ở bất kỳ tỉ lệ nào (×4 = máy 1080 px). Vector thủ tục ⇒ xuất lại được ở mọi độ phân giải.
  * Chất liệu sơn mài: then đen, son đỏ, vàng lá, bạc lá, vỏ trứng (Voronoi), rắc bột vàng, mài lộ lớp (fbm).
  * Hiệu ứng: bóng đổ, phát sáng (Gauss cộng), bóng sơn (highlight sắc từ trường khoảng cách), viền then tự động.
"""
from __future__ import annotations

import math
import os
from functools import lru_cache

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.spatial import cKDTree

SS = 4  # supersampling cho rasterize
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.dirname(HERE)
PHONG = os.path.abspath(os.path.join(HERE, '..', '..', '..', '..', 'godot', 'assets', 'phong'))
FONT_BOLD = os.path.join(PHONG, 'BeVietnamPro-Bold.ttf')
FONT_REG = os.path.join(PHONG, 'BeVietnamPro-Regular.ttf')


# ───────────────────────────── màu ─────────────────────────────
def hx(h: str, a: float | None = None):
    h = h.lstrip('#')
    c = np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)
    return c


def mix(a, b, t):
    return np.asarray(a, np.float32) * (1 - t) + np.asarray(b, np.float32) * t


# Bảng màu chuẩn (xem HUONG.md §3). Mỗi chất liệu là một DẢI (ramp) 4–5 nấc.
P = {
    # then / nền
    'then': hx('#0B0807'), 'then2': hx('#17100C'), 'canh_gian': hx('#2E1A10'), 'nau': hx('#4A2C18'),
    # son
    'son_tham': hx('#5E120E'), 'son': hx('#A8231B'), 'son_tuoi': hx('#D8432A'), 'son_sang': hx('#F2734A'),
    # vàng lá
    'vang0': hx('#5A3510'), 'vang1': hx('#9A6A22'), 'vang2': hx('#D4A23F'), 'vang3': hx('#F3D27A'), 'vang4': hx('#FFF2C4'),
    # bạc lá
    'bac0': hx('#2E3740'), 'bac1': hx('#6D7A84'), 'bac2': hx('#AEB9BE'), 'bac3': hx('#E4EAEA'),
    # vỏ trứng
    'trung': hx('#EFE6D2'), 'trung_toi': hx('#C9B996'), 'trung_am': hx('#F6EBD0'),
    # ngọc (xanh lục bảo sơn mài) — Long Quân, nước phát sáng
    'ngoc0': hx('#06302F'), 'ngoc1': hx('#0F5B55'), 'ngoc2': hx('#1E8C7C'), 'ngoc3': hx('#46CDB5'), 'ngoc4': hx('#A8FFE9'),
    # biển chương 1
    'bien0': hx('#03121A'), 'bien1': hx('#082A36'), 'bien2': hx('#0D4652'), 'bien3': hx('#17707A'),
    # cát (sơn mài cát: nâu cánh gián mài lộ vàng)
    'cat0': hx('#1E130C'), 'cat1': hx('#3A2416'), 'cat2': hx('#5B3B22'), 'cat3': hx('#86603A'),
    # da
    'da': hx('#E3AE84'), 'da_toi': hx('#B47652'), 'da_sang': hx('#F6D2AE'),
    # san hô (son cam — KHÔNG hồng)
    'sanho': hx('#E0623A'), 'sanho_toi': hx('#8E2A18'),
    # ĐẠN ĐỊCH — chỉ dùng cho đạn địch
    'danA': hx('#FF3C8E'), 'danA_vien': hx('#FFE3F0'), 'danB': hx('#B8FF2E'),
    # báo trước
    'bao': hx('#FF5A3C'),
    'trang': hx('#FFFFFF'),
}

# Màu hành (Ngũ hành) cho thẻ/biểu tượng
HANH = {
    'kim': dict(ten='Kim', nen=hx('#3B4650'), sang=hx('#DDE6EA'), vien=hx('#AEB9BE')),
    'thuy': dict(ten='Thủy', nen=hx('#0B3F4A'), sang=hx('#7FF3DC'), vien=hx('#46CDB5')),
    'moc': dict(ten='Mộc', nen=hx('#1F4A1E'), sang=hx('#5FB070'), vien=hx('#5E9A44')),
    'hoa': dict(ten='Hỏa', nen=hx('#6A1410'), sang=hx('#FFB070'), vien=hx('#D8432A')),
    'tho': dict(ten='Thổ', nen=hx('#4A2E14'), sang=hx('#F3D27A'), vien=hx('#B8862F')),
    'tr': dict(ten='Trung tính', nen=hx('#3A3128'), sang=hx('#EFE6D2'), vien=hx('#C9B996')),
}
BAC = {  # bậc thẻ
    'thuong': dict(ten='THƯỜNG', c=hx('#B07A45'), c2=hx('#5A3510')),
    'quy': dict(ten='QUÝ', c=hx('#46CDB5'), c2=hx('#0F5B55')),
    'than': dict(ten='THẦN', c=hx('#F3D27A'), c2=hx('#9A6A22')),
}


def ramp(t, stops):
    """t (mảng 0..1) → màu theo dải stops [(vị trí, màu), ...]."""
    t = np.clip(np.asarray(t, np.float32), 0, 1)
    out = np.zeros(t.shape + (3,), np.float32)
    pos = [s[0] for s in stops]
    cols = [np.asarray(s[1], np.float32) for s in stops]
    for ch in range(3):
        out[..., ch] = np.interp(t, pos, [c[ch] for c in cols])
    return out


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0 + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


# ───────────────────────────── hình học ─────────────────────────────
def catmull(pts, n=10, closed=True):
    """Đường cong Catmull–Rom qua các điểm → danh sách điểm dày."""
    p = [np.array(q, np.float64) for q in pts]
    out = []
    L = len(p)
    rng = range(L) if closed else range(L - 1)
    for i in rng:
        p0 = p[(i - 1) % L] if closed or i > 0 else p[0]
        p1 = p[i]
        p2 = p[(i + 1) % L]
        p3 = p[(i + 2) % L] if closed or i + 2 < L else p[-1]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            q = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
            out.append(tuple(q))
    if not closed:
        out.append(tuple(p[-1]))
    return out


def bezier(p0, p1, p2, p3, n=16):
    out = []
    for k in range(n + 1):
        t = k / n
        u = 1 - t
        out.append(tuple(u ** 3 * np.array(p0) + 3 * u * u * t * np.array(p1) + 3 * u * t * t * np.array(p2) + t ** 3 * np.array(p3)))
    return out


def ellipse_pts(cx, cy, rx, ry, rot=0.0, n=48, a0=0.0, a1=2 * math.pi):
    out = []
    c, s = math.cos(rot), math.sin(rot)
    for k in range(n):
        a = a0 + (a1 - a0) * k / n
        x, y = rx * math.cos(a), ry * math.sin(a)
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


def star_pts(cx, cy, r1, r2, n, rot=-math.pi / 2):
    out = []
    for k in range(2 * n):
        r = r2 if k % 2 == 0 else r1
        a = rot + math.pi * k / n
        out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return out


def offset_poly(pts, d):
    """Đẩy đường cong (mở) sang hai bên d → đa giác dải (stroke có độ dày thay đổi nếu d là list)."""
    pts = np.array(pts, np.float64)
    n = len(pts)
    if np.isscalar(d):
        d = [d] * n
    left, right = [], []
    for i in range(n):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        t = b - a
        t = t / (np.linalg.norm(t) + 1e-9)
        nrm = np.array([-t[1], t[0]])
        left.append(tuple(pts[i] + nrm * d[i]))
        right.append(tuple(pts[i] - nrm * d[i]))
    return left + right[::-1]


def taper(n, w0, w1, w_mid=None, p=1.0):
    out = []
    for i in range(n):
        t = i / max(n - 1, 1)
        if w_mid is None:
            out.append(w0 + (w1 - w0) * t ** p)
        else:
            out.append((w0 * (1 - t) + w1 * t) + (w_mid - (w0 + w1) / 2) * math.sin(math.pi * t))
    return out


# ───────────────────────────── nhiễu / chất liệu ─────────────────────────────
def fbm(h, w, scale=64.0, octaves=4, seed=0, persist=0.5):
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    s = scale
    for _ in range(octaves):
        gh, gw = max(2, int(h / s) + 2), max(2, int(w / s) + 2)
        g = rng.random((gh, gw)).astype(np.float32)
        up = cv2.resize(g, (int(gw * s), int(gh * s)), interpolation=cv2.INTER_CUBIC)[:h, :w]
        if up.shape != (h, w):
            up = cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)
        out += up * amp
        tot += amp
        amp *= persist
        s /= 2.0
        if s < 1.5:
            break
    out /= tot
    out = (out - out.min()) / (out.max() - out.min() + 1e-9)
    return out


def voronoi(h, w, cell=14.0, seed=1, jitter=1.0):
    """Trả (id ô, khoảng cách tới biên ô) — dùng cho vỏ trứng, đá, vảy."""
    rng = np.random.default_rng(seed)
    nx, ny = int(w / cell) + 3, int(h / cell) + 3
    gx, gy = np.meshgrid(np.arange(nx), np.arange(ny))
    pts = np.stack([(gx.ravel() - 1 + 0.5 + (rng.random(gx.size) - 0.5) * jitter) * cell,
                    (gy.ravel() - 1 + 0.5 + (rng.random(gx.size) - 0.5) * jitter) * cell], 1)
    tree = cKDTree(pts)
    yy, xx = np.mgrid[0:h, 0:w]
    q = np.stack([xx.ravel() + 0.5, yy.ravel() + 0.5], 1)
    d, idx = tree.query(q, k=2)
    edge = (d[:, 1] - d[:, 0]).reshape(h, w).astype(np.float32)
    return idx[:, 0].reshape(h, w), edge


def tex_trung(h, w, cell=12.0, gap=1.2, seed=3, sang=1.0):
    """Khảm vỏ trứng: mảnh ngà vỡ (Voronoi to + nứt phụ nhỏ), khe then mảnh giữa các mảnh.
    Trả (RGB, mặt nạ mảnh)."""
    idx, edge = voronoi(h, w, cell, seed, jitter=0.95)
    idx2, edge2 = voronoi(h, w, cell * 0.55, seed + 1, jitter=1.0)
    rng = np.random.default_rng(seed + 7)
    tone = rng.random(idx.max() + 1).astype(np.float32)[idx]
    frag = smooth(gap * 0.45, gap * 1.15, edge)
    crack = 1 - (1 - smooth(gap * 0.2, gap * 0.7, edge2)) * 0.45
    base = ramp(0.45 + 0.45 * tone, [(0, P['trung_toi']), (0.6, P['trung']), (1, P['trung_am'])])
    n = fbm(h, w, cell * 0.8, 2, seed + 11)
    base = base * (0.9 + 0.12 * n[..., None]) * sang * crack[..., None]
    col = base * frag[..., None] + P['then2'] * (1 - frag[..., None])
    return np.clip(col, 0, 1), frag


def tex_vang(h, w, sheet=26.0, seed=5, kind='vang'):
    """Vàng/bạc lá: tờ lá vuông lệch tông nhẹ, mép tờ chồng hơi tối, ánh mài loang."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    ox = (yy // sheet) * sheet * 0.37
    cx = ((xx + ox) // sheet)
    cy = (yy // sheet)
    hid = (cx * 73856093 + cy * 19349663).astype(np.int64) % 1000
    tone = (rng.random(1000).astype(np.float32))[hid]
    fx = ((xx + ox) % sheet) / sheet
    fy = (yy % sheet) / sheet
    seam = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy))
    seam = smooth(0.0, 0.04, seam)
    n = fbm(h, w, max(8, sheet * 2.5), 4, seed + 1)
    n2 = fbm(h, w, max(3, sheet * 0.3), 2, seed + 2)
    t = 0.55 + 0.12 * (tone - 0.5) + 0.42 * (n - 0.5) + 0.10 * (n2 - 0.5)
    t = t * (0.9 + 0.1 * seam)
    if kind == 'vang':
        stops = [(0, P['vang0']), (0.3, P['vang1']), (0.6, P['vang2']), (0.85, P['vang3']), (1, P['vang4'])]
    else:
        stops = [(0, P['bac0']), (0.35, P['bac1']), (0.7, P['bac2']), (1, P['bac3'])]
    return ramp(t, stops)


def tex_then(h, w, seed=9, base=None, lop=None, amt=0.55):
    """Nền then mài: then đen + lớp nâu cánh gián lộ ra theo fbm (vết mài), vân dài."""
    base = P['then'] if base is None else base
    lop = P['canh_gian'] if lop is None else lop
    n = fbm(h, w, 160, 5, seed)
    streak = fbm(max(2, h // 6), w, 60, 3, seed + 3)
    streak = cv2.resize(streak, (w, h), interpolation=cv2.INTER_CUBIC)
    t = smooth(0.35, 0.95, n * 0.7 + streak * 0.3) * amt
    return mix(base, lop, t[..., None])


def rac_vang(h, w, dens=0.0025, seed=4, rmin=0.4, rmax=1.6, cluster=0.55):
    """Rắc bột vàng: hạt li ti, dày theo cụm. Trả mặt nạ 0..1."""
    rng = np.random.default_rng(seed)
    cl = fbm(h, w, 90, 3, seed + 5)
    n = int(h * w * dens)
    xs = rng.random(n) * w
    ys = rng.random(n) * h
    keep = rng.random(n) < (smooth(cluster - 0.25, cluster + 0.25, cl[ys.astype(int), xs.astype(int)]) * 0.9 + 0.1)
    img = Image.new('L', (w * 2, h * 2), 0)
    d = ImageDraw.Draw(img)
    for x, y in zip(xs[keep], ys[keep]):
        r = (rmin + (rmax - rmin) * rng.random() ** 3) * 2
        d.ellipse([x * 2 - r, y * 2 - r, x * 2 + r, y * 2 + r], fill=int(150 + 105 * rng.random()))
    return np.asarray(img.resize((w, h), Image.BOX), np.float32) / 255.0


# ───────────────────────────── canvas ─────────────────────────────
class Canvas:
    def __init__(self, w, h, bg=None):
        self.w, self.h = int(w), int(h)
        self.c = np.zeros((self.h, self.w, 3), np.float32)
        self.a = np.zeros((self.h, self.w), np.float32)
        if bg is not None:
            self.c[:] = bg
            self.a[:] = 1
        self._tex = {}

    # ---- mặt nạ ----
    def mask(self, polys, holes=(), ss=SS, ellipses=(), lines=()):
        """polys: list đa giác (list điểm, toạ độ canvas). holes: đa giác trừ ra.
        lines: (list điểm, độ rộng) nét tròn đầu."""
        allp = [p for p in polys] + [p for p in holes]
        xs, ys = [], []
        for p in allp:
            for q in p:
                xs.append(q[0]); ys.append(q[1])
        for (pts, wid) in lines:
            for q in pts:
                xs += [q[0] - wid, q[0] + wid]; ys += [q[1] - wid, q[1] + wid]
        m = np.zeros((self.h, self.w), np.float32)
        if not xs:
            return m
        x0 = max(0, int(math.floor(min(xs))) - 2); x1 = min(self.w, int(math.ceil(max(xs))) + 2)
        y0 = max(0, int(math.floor(min(ys))) - 2); y1 = min(self.h, int(math.ceil(max(ys))) + 2)
        if x1 <= x0 or y1 <= y0:
            return m
        bw, bh = x1 - x0, y1 - y0
        img = Image.new('L', (bw * ss, bh * ss), 0)
        d = ImageDraw.Draw(img)

        def tr(p):
            return [((q[0] - x0) * ss, (q[1] - y0) * ss) for q in p]
        for p in polys:
            if len(p) >= 3:
                d.polygon(tr(p), fill=255)
        for (pts, wid) in lines:
            tp = tr(pts)
            ww = max(1, int(round(wid * ss)))
            if len(tp) >= 2:
                d.line(tp, fill=255, width=ww, joint='curve')
            r = wid * ss / 2
            for q in (tp[0], tp[-1]):
                d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=255)
        for p in holes:
            if len(p) >= 3:
                d.polygon(tr(p), fill=0)
        arr = np.asarray(img, np.float32).reshape(bh, ss, bw, ss).mean(axis=(1, 3)) / 255.0
        m[y0:y1, x0:x1] = arr
        return m

    # ---- tô ----
    def fill(self, m, col, op=1.0, mode='normal'):
        if m is None:
            return
        a = (m * op).astype(np.float32)
        col = np.asarray(col, np.float32)
        if col.ndim == 1:
            col = col[None, None, :]
        if mode == 'normal':
            self.c = col * a[..., None] + self.c * (1 - a[..., None])
            self.a = a + self.a * (1 - a)
        elif mode == 'add':
            self.c = self.c + col * a[..., None]
        elif mode == 'screen':
            pc = col * a[..., None]
            self.c = 1 - (1 - self.c) * (1 - pc)
            self.a = a + self.a * (1 - a)
        elif mode == 'multiply':
            self.c = self.c * (1 - a[..., None]) + self.c * col * a[..., None]

    def glow(self, m, col, radius, strength=1.0, mode='add'):
        if radius <= 0:
            return
        k = int(radius * 3) | 1
        b = cv2.GaussianBlur(m.astype(np.float32), (k, k), radius)
        self.fill(np.clip(b * strength, 0, 4), col, 1.0, mode)

    def shadow(self, m, dx=0, dy=0, blur=4.0, op=0.5, col=None):
        col = P['then'] if col is None else col
        M = np.float32([[1, 0, dx], [0, 1, dy]])
        s = cv2.warpAffine(m.astype(np.float32), M, (self.w, self.h))
        if blur > 0:
            k = int(blur * 3) | 1
            s = cv2.GaussianBlur(s, (k, k), blur)
        self.fill(s, col, op)

    def tex(self, name, fn):
        if name not in self._tex:
            self._tex[name] = fn(self.h, self.w)
        return self._tex[name]

    # ---- ghép ảnh con ----
    # .c là màu PREMULTIPLIED (fill 'normal' = over premul; 'add' cộng ánh sáng, không đổi alpha ⇒ phát sáng thật khi ghép).
    def blit(self, spr: 'Canvas', x, y, op=1.0, mode='normal'):
        x, y = int(round(x)), int(round(y))
        sx0, sy0 = max(0, -x), max(0, -y)
        dx0, dy0 = max(0, x), max(0, y)
        w = min(spr.w - sx0, self.w - dx0)
        h = min(spr.h - sy0, self.h - dy0)
        if w <= 0 or h <= 0:
            return
        sc = spr.c[sy0:sy0 + h, sx0:sx0 + w] * op
        sa = spr.a[sy0:sy0 + h, sx0:sx0 + w] * op
        dc = self.c[dy0:dy0 + h, dx0:dx0 + w]
        da = self.a[dy0:dy0 + h, dx0:dx0 + w]
        if mode == 'normal':
            self.c[dy0:dy0 + h, dx0:dx0 + w] = sc + dc * (1 - sa[..., None])
            self.a[dy0:dy0 + h, dx0:dx0 + w] = sa + da * (1 - sa)
        else:
            self.c[dy0:dy0 + h, dx0:dx0 + w] = dc + sc

    def blit_center(self, spr, cx, cy, op=1.0, mode='normal'):
        self.blit(spr, cx - spr.w / 2, cy - spr.h / 2, op, mode)

    def transformed(self, scale=1.0, rot_deg=0.0, flip=False):
        c = self.c; a = self.a
        if flip:
            c = c[:, ::-1]; a = a[:, ::-1]
        D = int(math.ceil(math.hypot(self.w, self.h) * scale)) + 4
        M = cv2.getRotationMatrix2D((self.w / 2, self.h / 2), rot_deg, scale)
        M[0, 2] += D / 2 - self.w / 2
        M[1, 2] += D / 2 - self.h / 2
        pm = np.ascontiguousarray(np.dstack([c, a]))
        out = cv2.warpAffine(pm, M, (D, D), flags=cv2.INTER_AREA if scale < 0.7 else cv2.INTER_LINEAR)
        n = Canvas(D, D)
        n.c = out[..., :3].copy(); n.a = np.clip(out[..., 3], 0, 1)
        return n

    def to_image(self, bg=None):
        if bg is not None:
            c = self.c + np.asarray(bg, np.float32) * (1 - self.a[..., None])
            return Image.fromarray((np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGB')
        a = self.a
        c = self.c / np.maximum(a[..., None], 1e-6)
        return Image.fromarray(np.dstack([(np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8),
                                          (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)]), 'RGBA')

    def save(self, path, bg=None):
        self.to_image(bg).save(path, optimize=True)


# ───────────────────────────── Pen (biến đổi) ─────────────────────────────
class Pen:
    """Vẽ bằng đơn vị logic. (ox, oy) = gốc trên canvas, s = px canvas mỗi đơn vị, rot (độ), flip ngang."""

    def __init__(self, cv: Canvas, ox, oy, s, rot=0.0, flip=False):
        self.cv, self.ox, self.oy, self.s = cv, ox, oy, s
        self.rot = math.radians(rot)
        self.flip = flip

    def T(self, pts):
        c, s_ = math.cos(self.rot), math.sin(self.rot)
        out = []
        for (x, y) in pts:
            if self.flip:
                x = -x
            xr, yr = x * c - y * s_, x * s_ + y * c
            out.append((self.ox + xr * self.s, self.oy + yr * self.s))
        return out

    def pt(self, x, y):
        return self.T([(x, y)])[0]

    def poly(self, *polys, holes=()):
        return self.cv.mask([self.T(p) for p in polys], holes=[self.T(h) for h in holes])

    def blob(self, pts, holes=(), n=10):
        return self.cv.mask([self.T(catmull(pts, n))], holes=[self.T(catmull(h, n)) for h in holes])

    def ell(self, cx, cy, rx, ry, rot=0.0, n=56):
        return self.cv.mask([self.T(ellipse_pts(cx, cy, rx, ry, math.radians(rot), n))])

    def line(self, pts, wid, smooth_n=0):
        if smooth_n:
            pts = catmull(pts, smooth_n, closed=False)
        return self.cv.mask([], lines=[(self.T(pts), wid * self.s)])

    def stroke(self, pts, widths, smooth_n=8):
        """Nét có độ dày thay đổi (đơn vị logic)."""
        if smooth_n:
            pts = catmull(pts, smooth_n, closed=False)
        if np.isscalar(widths):
            widths = [widths] * len(pts)
        elif len(widths) != len(pts):
            widths = list(np.interp(np.linspace(0, 1, len(pts)), np.linspace(0, 1, len(widths)), widths))
        return self.cv.mask([self.T(offset_poly(pts, [w / 2 for w in widths]))])

    def u(self, v):
        return v * self.s


# ───────────────────────────── shading sơn mài ─────────────────────────────
def dist_in(m, thr=0.5):
    b = (m > thr).astype(np.uint8)
    if b.sum() == 0:
        return np.zeros_like(m)
    return cv2.distanceTransform(b, cv2.DIST_L2, 5).astype(np.float32)


def lacquer(cv: Canvas, m, dark, mid, light=None, r=None, gloss=0.9, lx=-0.6, ly=-0.8, crisp=True,
            spec_col=None, tex=None, tex_amt=0.0, rim=None):
    """Tô một mảng theo luật sơn mài:
    – thân: dải 2–3 nấc theo chiều sáng (trên-trái sáng, dưới-phải tối) + mép trong tối (độ dày lớp sơn);
    – bóng sơn: vệt highlight SẮC hình lưỡi liềm ở mép trên-trái (crisp) — dấu hiệu "bề mặt sơn bóng";
    – rim: viền sáng mảnh phía dưới-phải (ánh phản xạ) tuỳ chọn."""
    if m.max() <= 0:
        return
    ys, xs = np.nonzero(m > 0.02)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    pad = 4
    y0, x0 = max(0, y0 - pad), max(0, x0 - pad)
    y1, x1 = min(cv.h, y1 + pad), min(cv.w, x1 + pad)
    mm = m[y0:y1, x0:x1]
    H, W = mm.shape
    d = dist_in(mm)
    R = r if r is not None else max(2.0, 0.35 * min(H, W) / 2)
    hgt = np.clip(d / R, 0, 1)
    hgt = 1 - (1 - hgt) ** 2
    hs = cv2.GaussianBlur(hgt, (0, 0), max(0.8, R * 0.25))
    gy, gx = np.gradient(hs)
    k = R * 0.9
    nx, ny, nz = -gx * k, -gy * k, np.ones_like(gx)
    nl = np.sqrt(nx * nx + ny * ny + nz * nz)
    nx, ny, nz = nx / nl, ny / nl, nz / nl
    L = np.array([lx, ly, 0.9]); L = L / np.linalg.norm(L)
    dif = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
    # gradient toàn mảng theo hướng sáng
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    proj = (xx * lx + yy * ly)
    proj = (proj - proj[mm > 0.5].min()) / (np.ptp(proj[mm > 0.5]) + 1e-6) if (mm > 0.5).any() else proj * 0
    t = np.clip(0.55 * dif + 0.45 * proj, 0, 1)
    stops = [(0, dark), (0.55, mid)] + ([(1, light)] if light is not None else [(1, mid)])
    col = ramp(t, stops)
    if tex is not None:
        col = mix(col, tex[y0:y1, x0:x1], tex_amt)
    # specular: phản xạ hướng nhìn (0,0,1)
    hv = L + np.array([0, 0, 1.0]); hv = hv / np.linalg.norm(hv)
    sp = np.clip(nx * hv[0] + ny * hv[1] + nz * hv[2], 0, 1) ** 24
    if crisp:
        sp = smooth(0.35, 0.5, sp)
    sc = P['trang'] if spec_col is None else spec_col
    col = col + (np.asarray(sc) - col) * (sp * gloss)[..., None]
    if rim is not None:
        rr = np.clip(-(nx * L[0] + ny * L[1]), 0, 1) * smooth(0.0, 0.25, 1 - hgt)
        col = col + (np.asarray(rim) - col) * (rr * 0.8)[..., None]
    full = np.zeros((cv.h, cv.w, 3), np.float32)
    full[y0:y1, x0:x1] = col
    cv.fill(m, full)


def _ring(a, width, thr=0.5):
    b = (a > thr).astype(np.uint8)
    d = cv2.distanceTransform(1 - b, cv2.DIST_L2, 5).astype(np.float32)
    return np.clip(1 - (d - width) / 0.9, 0, 1)


def outline_under(cv: Canvas, width, col=None):
    """Viền then quanh toàn bộ hình hiện có (vẽ DƯỚI). Luật: mọi nhân vật/quái có viền then ≥ 3 px máy."""
    col = P['then'] if col is None else col
    om = _ring(cv.a, width)
    oa = om * (1 - cv.a)
    cv.c = cv.c + np.asarray(col, np.float32)[None, None, :] * oa[..., None]
    cv.a = np.clip(cv.a + oa, 0, 1)


def rim_outer(cv: Canvas, width, col, op=1.0, thr=0.4):
    """Viền sáng ngoài (đạn địch, tinh anh)."""
    om = _ring(cv.a, width, thr) * op
    oa = om * (1 - cv.a)
    cv.c = cv.c + np.asarray(col, np.float32)[None, None, :] * oa[..., None]
    cv.a = np.clip(cv.a + oa, 0, 1)


# ───────────────────────────── chữ ─────────────────────────────
@lru_cache(maxsize=64)
def font(size, bold=True):
    return ImageFont.truetype(FONT_BOLD if bold else FONT_REG, int(size))


def text_mask(cv: Canvas, s, x, y, size, bold=True, anchor='la', ss=3, spacing=0, tracking=0):
    f = font(size * ss, bold)
    tmp = Image.new('L', (cv.w * 0 + 10, 10))
    d = ImageDraw.Draw(tmp)
    if tracking:
        # vẽ từng chữ
        widths = [d.textlength(ch, font=f) + tracking * ss for ch in s]
        tw = sum(widths)
    bb = d.textbbox((0, 0), s, font=f, anchor=anchor)
    if tracking:
        bb = (bb[0], bb[1], bb[0] + tw, bb[3])
        if anchor[0] == 'm':
            bb = (-tw / 2, bb[1], tw / 2, bb[3])
    W = int(bb[2] - bb[0]) + 8 * ss
    H = int(bb[3] - bb[1]) + 8 * ss
    img = Image.new('L', (W, H), 0)
    d2 = ImageDraw.Draw(img)
    if tracking:
        cx = 4 * ss
        for ch, wd in zip(s, widths):
            d2.text((cx, -bb[1] + 4 * ss), ch, font=f, fill=255, anchor='l' + anchor[1])
            cx += wd
    else:
        d2.text((-bb[0] + 4 * ss, -bb[1] + 4 * ss), s, font=f, fill=255, anchor=anchor)
    w2, h2 = (W + ss - 1) // ss, (H + ss - 1) // ss
    img = img.resize((w2, h2), Image.BOX)
    arr = np.asarray(img, np.float32) / 255
    m = np.zeros((cv.h, cv.w), np.float32)
    px = int(round(x + bb[0] / ss - 4))
    py = int(round(y + bb[1] / ss - 4))
    sx0, sy0 = max(0, -px), max(0, -py)
    dx0, dy0 = max(0, px), max(0, py)
    ww = min(w2 - sx0, cv.w - dx0); hh = min(h2 - sy0, cv.h - dy0)
    if ww > 0 and hh > 0:
        m[dy0:dy0 + hh, dx0:dx0 + ww] = arr[sy0:sy0 + hh, sx0:sx0 + ww]
    return m


def dilate(m, r):
    if r <= 0:
        return m
    b = (m > 0.5).astype(np.uint8)
    d = cv2.distanceTransform(1 - b, cv2.DIST_L2, 5).astype(np.float32)
    return np.maximum(m, np.clip(1 - (d - r) / 0.9, 0, 1))


def text(cv: Canvas, s, x, y, size, col, bold=True, anchor='la', outline=0, ocol=None, shadow=0, glow=0,
         gcol=None, tex=None, tracking=0, op=1.0):
    m = text_mask(cv, s, x, y, size, bold, anchor, tracking=tracking)
    if glow:
        cv.glow(m, gcol if gcol is not None else col, glow, 0.9)
    if shadow:
        cv.shadow(dilate(m, outline), 0, shadow, shadow * 0.6, 0.7)
    if outline:
        cv.fill(dilate(m, outline), P['then'] if ocol is None else ocol, op)
    if tex is not None:
        cv.fill(m, tex, op)
    else:
        cv.fill(m, col, op)
    return m


def downscale(img: Image.Image, f):
    return img.resize((int(img.width * f), int(img.height * f)), Image.LANCZOS)
