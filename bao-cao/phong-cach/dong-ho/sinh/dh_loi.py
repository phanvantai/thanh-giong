# -*- coding: utf-8 -*-
"""Lõi vẽ "Đông Hồ sống động" — mọi hình đều là toán, không ảnh vẽ tay.

Mô hình: một bức tranh = nhiều MẢNG (mask) chồng lên nhau, mỗi mảng in theo đúng trình tự in ván
Đông Hồ: (1) ván nét đen than in lan ra ngoài mảng một khoảng = độ dày nét, (2) ván màu phẳng in
đè vào trong. Vì thế mỗi mảng tự có viền đen riêng, chồng lên mảng dưới — đúng chất tranh in.

Độ phân giải:
  - Toạ độ API = pixel ẢNH CUỐI (vd 1080×1920).
  - Canvas nội bộ = ×SS (2); mask = ×SS×K (×4) → mép khử răng cưa 16 mức.
  - Mọi hình đều vector (đa giác, đường cong Catmull–Rom, nét thon) nên vẽ lại ở cỡ nào cũng sắc.
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

# ---------------------------------------------------------------- bảng màu (mã hex = chuẩn)
BANG = {
    # ván nét + giấy
    "muc":        "#1A1410",   # đen than lá tre — MỌI nét viền
    "giay":       "#F2E8CF",   # giấy điệp
    "giay_sang":  "#FBF5E6",
    "giay_toi":   "#DCCDA8",
    # năm màu tự nhiên Đông Hồ (bão hoà nâng ~15% cho màn hình)
    "son":        "#C8402A",   # đỏ son (sỏi son)
    "son_dam":    "#8E2A1A",
    "hoe":        "#F0B534",   # vàng hoa hoè
    "hoe_dam":    "#C2861E",
    "cham":       "#2B5F80",   # xanh chàm
    "cham_dam":   "#183A55",
    "cham_nhat":  "#6E9DB4",
    "la":         "#4E9A47",   # xanh lá (lá chàm, gỉ đồng)
    "la_non":     "#97AE5E",
    "hong":       "#E6A39A",   # hồng gỗ vang
    "hong_nhat":  "#F6C9C3",
    # chất liệu dùng lại
    "da":         "#F0BA8E",   # da người
    "da_toi":     "#CF8E62",
    "go":         "#7C4A2A",   # gỗ thuyền, cọc
    "go_sang":    "#AE7442",
    "tre":        "#B9B04A",   # thân tre già
    "dong":       "#BC8A3A",   # đồng Đông Sơn
    "dong_sang":  "#EBCB78",
    "da_xam":     "#5E6E73",   # đá ghềnh (xám chàm)
    "da_xam_toi": "#3A484E",
    "cat":        "#EBD5A0",   # giấy điệp nhuộm vàng = bãi cát
    "cat_toi":    "#D6B87C",
    "bot":        "#FFF8EA",   # bọt sóng / trắng điệp
    "ngoc":       "#36B7A6",   # xanh ngọc — CHỈ phe Long Quân (Long Khí, rồng nước, đạn nước)
    "ngoc_sang":  "#A6EBDD",
    # DÀNH RIÊNG cho yêu khí (đạn địch) — không dùng ở đâu khác
    "dan_a":      "#FF2E88",
    "dan_b":      "#B8FF2E",
    "dan_vien":   "#FFE3F0",
    # báo trước đòn
    "bao":        "#E8352A",
}


def hx(c, a=None):
    if isinstance(c, str):
        c = BANG.get(c, c)
        c = c.lstrip("#")
        v = np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)
    else:
        v = np.asarray(c, np.float32)
    return v


def tron(c1, c2, t):
    return hx(c1) * (1 - t) + hx(c2) * t


SS = 2          # canvas ×2
K = 2           # mask ×2 nữa
R = SS * K      # mask px / px ảnh cuối
NET = 5.0       # độ dày nét chuẩn (px ảnh cuối) cho nhân vật cỡ ~120 px

DIR = os.path.dirname(os.path.abspath(__file__))
GODOT_FONT = os.path.join(DIR, "..", "..", "..", "..", "godot", "assets", "phong")
FONT_DAM = os.path.normpath(os.path.join(GODOT_FONT, "BeVietnamPro-Bold.ttf"))
FONT_THUONG = os.path.normpath(os.path.join(GODOT_FONT, "BeVietnamPro-Regular.ttf"))


# ---------------------------------------------------------------- hình học
def catmull(pts, closed=False, n=10):
    p = np.asarray(pts, np.float64)
    if len(p) < 3:
        return p
    if closed:
        P = np.vstack([p[-1:], p, p[:2]])
        segs = len(p)
    else:
        P = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
        segs = len(p) - 1
    out = []
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    for i in range(segs):
        p0, p1, p2, p3 = P[i], P[i + 1], P[i + 2], P[i + 3]
        a = 2 * p1
        b = p2 - p0
        c = 2 * p0 - 5 * p1 + 4 * p2 - p3
        d = -p0 + 3 * p1 - 3 * p2 + p3
        out.append(0.5 * (a + b * t + c * t * t + d * t * t * t))
    if not closed:
        out.append(p[-1:])
    return np.vstack(out)


def vong(cx, cy, rx, ry=None, n=72, goc=0.0, a0=0.0, a1=2 * math.pi):
    ry = rx if ry is None else ry
    t = np.linspace(a0, a1, n, endpoint=(a1 - a0) < 2 * math.pi - 1e-6)
    x = np.cos(t) * rx
    y = np.sin(t) * ry
    c, s = math.cos(goc), math.sin(goc)
    return np.stack([cx + x * c - y * s, cy + x * s + y * c], 1)


def run(pts, bien=0.6, seed=0, tan=0.15):
    """Rung nhẹ đường viền như dao khắc tay (nhiễu tần thấp dọc đường)."""
    p = np.asarray(pts, np.float64)
    rng = np.random.default_rng(seed)
    n = len(p)
    k = max(3, int(n * tan))
    noise = rng.normal(0, 1, (k, 2))
    xs = np.linspace(0, k - 1, n)
    nx = np.interp(xs, np.arange(k), noise[:, 0])
    ny = np.interp(xs, np.arange(k), noise[:, 1])
    return p + np.stack([nx, ny], 1) * bien


def thon(pts, w0, w1=None, prof=None, n=8, smooth=True):
    """Nét thon: đường tâm + bề rộng biến thiên → đa giác. prof(t)->hệ số bề rộng."""
    w1 = w0 if w1 is None else w1
    c = catmull(pts, False, n) if smooth and len(pts) > 2 else np.asarray(pts, np.float64)
    m = len(c)
    t = np.linspace(0, 1, m)
    w = w0 + (w1 - w0) * t
    if prof is not None:
        w = w * np.array([prof(x) for x in t])
    d = np.gradient(c, axis=0)
    ln = np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
    nrm = np.stack([-d[:, 1], d[:, 0]], 1) / ln
    L = c + nrm * (w[:, None] / 2)
    Rr = c - nrm * (w[:, None] / 2)
    return np.vstack([L, Rr[::-1]])


class T:
    """Biến đổi affine cục bộ → ảnh cuối. Hình nhân vật vẽ trong hệ đơn vị riêng."""

    def __init__(self, x=0.0, y=0.0, s=1.0, goc=0.0, lat=False, sy=None):
        self.x, self.y, self.s, self.goc, self.lat = x, y, s, goc, lat
        self.sy = s if sy is None else sy

    def __call__(self, pts):
        p = np.asarray(pts, np.float64).reshape(-1, 2).copy()
        if self.lat:
            p[:, 0] = -p[:, 0]
        p[:, 0] *= self.s
        p[:, 1] *= self.sy
        c, s = math.cos(self.goc), math.sin(self.goc)
        x = p[:, 0] * c - p[:, 1] * s
        y = p[:, 0] * s + p[:, 1] * c
        return np.stack([x + self.x, y + self.y], 1)

    def w(self, v):
        return v * abs(self.s)

    def con(self, x=0, y=0, s=1.0, goc=0.0, lat=False):
        """Biến đổi con (khớp xương): đặt trong hệ của cha."""
        px, py = self([(x, y)])[0]
        g = self.goc + (-goc if self.lat else goc)
        return T(px, py, self.s * s, g, self.lat ^ lat, self.sy * s)


# ---------------------------------------------------------------- mask
class M:
    """Mask nội bộ ở độ phân giải R px/px-ảnh, có gốc toạ độ (ox, oy) theo px mask."""
    __slots__ = ("a", "ox", "oy")

    def __init__(self, a, ox, oy):
        self.a, self.ox, self.oy = a, int(ox), int(oy)

    @staticmethod
    def rong():
        return M(np.zeros((K, K), np.float32), 0, 0)

    def bbox(self):
        return self.ox, self.oy, self.ox + self.a.shape[1], self.oy + self.a.shape[0]

    def _cung(self, o):
        x0 = min(self.ox, o.ox); y0 = min(self.oy, o.oy)
        x1 = max(self.bbox()[2], o.bbox()[2]); y1 = max(self.bbox()[3], o.bbox()[3])
        x0 -= x0 % K; y0 -= y0 % K
        x1 += (-x1) % K; y1 += (-y1) % K
        A = np.zeros((y1 - y0, x1 - x0), np.float32)
        B = np.zeros_like(A)
        A[self.oy - y0:self.oy - y0 + self.a.shape[0], self.ox - x0:self.ox - x0 + self.a.shape[1]] = self.a
        B[o.oy - y0:o.oy - y0 + o.a.shape[0], o.ox - x0:o.ox - x0 + o.a.shape[1]] = o.a
        return A, B, x0, y0

    def __or__(self, o):
        A, B, x0, y0 = self._cung(o)
        return M(np.maximum(A, B), x0, y0)

    def __and__(self, o):
        A, B, x0, y0 = self._cung(o)
        return M(np.minimum(A, B), x0, y0)

    def __sub__(self, o):
        A, B, x0, y0 = self._cung(o)
        return M(np.clip(A - B, 0, 1), x0, y0)

    def gian(self, r):
        """Giãn mask r px ảnh (khoảng cách Euclid, tròn đều)."""
        rr = int(math.ceil(r * R)) + 2
        a = np.pad(self.a > 0.5, rr)
        d = ndimage.distance_transform_edt(~a)
        out = np.clip((r * R) - d + 0.5, 0, 1).astype(np.float32)
        return M(out, self.ox - rr, self.oy - rr).chuan()

    def co(self, r):
        rr = 2
        a = np.pad(self.a > 0.5, rr)
        d = ndimage.distance_transform_edt(a)
        out = np.clip(d - r * R + 0.5, 0, 1).astype(np.float32)
        return M(out, self.ox - rr, self.oy - rr).chuan()

    def doi(self, dx, dy):
        return M(self.a, self.ox + round(dx * R), self.oy + round(dy * R)).chuan()

    def chuan(self):
        """Căn gốc theo bội K để hạ mẫu khớp lưới canvas."""
        px = self.ox % K; py = self.oy % K
        a = self.a
        if px or py:
            a = np.pad(a, ((py, 0), (px, 0)))
        h, w = a.shape
        a = np.pad(a, ((0, (-h) % K), (0, (-w) % K)))
        return M(a, self.ox - px, self.oy - py)

    def nhan(self, v):
        return M(self.a * v, self.ox, self.oy)


def _bbox_pts(p, pad=2):
    x0 = int(math.floor(p[:, 0].min() * R)) - pad
    y0 = int(math.floor(p[:, 1].min() * R)) - pad
    x1 = int(math.ceil(p[:, 0].max() * R)) + pad
    y1 = int(math.ceil(p[:, 1].max() * R)) + pad
    x0 -= x0 % K; y0 -= y0 % K
    return x0, y0, max(x1, x0 + K), max(y1, y0 + K)


def da_giac(pts):
    p = np.asarray(pts, np.float64)
    x0, y0, x1, y1 = _bbox_pts(p)
    im = Image.new("L", (x1 - x0, y1 - y0), 0)
    q = (p * R - [x0, y0]).ravel().tolist()
    ImageDraw.Draw(im).polygon(q, fill=255)
    return M(np.asarray(im, np.float32) / 255.0, x0, y0).chuan()


def nhieu_da_giac(list_pts):
    m = None
    for p in list_pts:
        q = da_giac(p)
        m = q if m is None else m | q
    return m if m is not None else M.rong()


def tron_mask(cx, cy, rx, ry=None, goc=0.0):
    return da_giac(vong(cx, cy, rx, ry, n=max(24, int(rx * 2)), goc=goc))


def net(pts, w, smooth=True, dau_tron=True):
    """Nét đều bề rộng w (px ảnh), đầu tròn."""
    p = np.asarray(pts, np.float64)
    c = catmull(p, False, 8) if smooth and len(p) > 2 else p
    x0, y0, x1, y1 = _bbox_pts(c, pad=int(w * R) + 4)
    im = Image.new("L", (x1 - x0, y1 - y0), 0)
    d = ImageDraw.Draw(im)
    q = c * R - [x0, y0]
    d.line(q.ravel().tolist(), fill=255, width=max(1, int(round(w * R))), joint="curve")
    if dau_tron:
        r = w * R / 2
        for (x, y) in (q[0], q[-1]):
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return M(np.asarray(im, np.float32) / 255.0, x0, y0).chuan()


def chu(txt, x, y, co, font=None, neo="mm", khoang=0):
    f = ImageFont.truetype(font or FONT_DAM, int(co * R))
    tmp = ImageDraw.Draw(Image.new("L", (1, 1)))
    l, t, r_, b = tmp.textbbox((0, 0), txt, font=f, anchor=neo)
    pad = 8
    im = Image.new("L", (r_ - l + 2 * pad, b - t + 2 * pad), 0)
    ImageDraw.Draw(im).text((-l + pad, -t + pad), txt, font=f, fill=255, anchor=neo)
    return M(np.asarray(im, np.float32) / 255.0, int(x * R) + l - pad, int(y * R) + t - pad).chuan()


def soc(m, khoang, rong, goc=0.0, lech=0.0):
    """Vạch song song (khắc gỗ) cắt trong mask m. khoang/rong theo px ảnh."""
    x0, y0, x1, y1 = m.bbox()
    W, H = x1 - x0, y1 - y0
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)
    L = math.hypot(W, H)
    c, s = math.cos(goc), math.sin(goc)
    k = khoang * R
    n = int(L / k) + 2
    for i in range(-n, n + 1):
        o = i * k + lech * R
        cx, cy = W / 2 - s * o, H / 2 + c * o
        d.line([cx - c * L, cy - s * L, cx + c * L, cy + s * L], fill=255, width=max(1, int(rong * R)))
    a = np.asarray(im, np.float32) / 255.0
    return M(np.minimum(a, m.a), x0, y0)


# ---------------------------------------------------------------- canvas
class Tranh:
    def __init__(self, w, h, nen=None):
        self.w, self.h = w, h
        self.px = np.zeros((h * SS, w * SS, 4), np.float32)
        if nen is not None:
            self.px[..., :3] = hx(nen)
            self.px[..., 3] = 1
        self.lem = None   # trường "lem màu" (mực in không đều) — bật bằng bat_lem()

    def bat_lem(self, manh=0.07, seed=7):
        """Mực màu in tay không đều: nhân màu tô với nhiễu tần thấp ~±manh. Nét đen không bị ảnh hưởng."""
        rng = np.random.default_rng(seed)
        H, W = self.px.shape[:2]
        a = ndimage.zoom(rng.normal(0, 1, (H // 24 + 2, W // 24 + 2)), 24, order=3)[:H, :W]
        b = ndimage.zoom(rng.normal(0, 1, (H // 6 + 2, W // 6 + 2)), 6, order=1)[:H, :W]
        self.lem = (1 + manh * (0.7 * a + 0.45 * b)).astype(np.float32)

    def lop(self):
        """Canvas rỗng cùng cỡ (để vẽ một lớp rồi ghép)."""
        c = Tranh.__new__(Tranh)
        c.w, c.h, c.lem = self.w, self.h, self.lem
        c.px = np.zeros_like(self.px)
        return c

    def ghep(self, lop, a=1.0):
        A = lop.px[..., 3:] * a
        self.px[..., :3] = lop.px[..., :3] * a + self.px[..., :3] * (1 - A)
        self.px[..., 3:] = A + self.px[..., 3:] * (1 - A)

    # -- hạ mask về lưới canvas
    def _ha(self, m):
        a = m.a
        h, w = a.shape
        a = a[: h - h % K, : w - w % K].reshape(h // K, K, w // K, K).mean((1, 3))
        x0, y0 = m.ox // K, m.oy // K
        X0, Y0 = max(0, x0), max(0, y0)
        X1 = min(self.px.shape[1], x0 + a.shape[1]); Y1 = min(self.px.shape[0], y0 + a.shape[0])
        if X1 <= X0 or Y1 <= Y0:
            return None, None
        return a[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0], (slice(Y0, Y1), slice(X0, X1))

    def to(self, m, mau, a=1.0, che="thuong"):
        """Tô mask. che: thuong | cong (cộng sáng) | nhan (nhân tối) | man (screen)."""
        if m is None:
            return
        al, sl = self._ha(m)
        if al is None:
            return
        al = al * a
        P = self.px[sl]
        if callable(mau):
            ys, xs = np.mgrid[sl[0], sl[1]]
            col = mau(xs / SS, ys / SS)  # HxWx3
        else:
            col = hx(mau)[None, None, :]
            if self.lem is not None and che == "thuong" and not (isinstance(mau, str) and mau == "muc"):
                col = col * self.lem[sl][..., None]
        A = al[..., None]
        if che == "thuong":
            P[..., :3] = col * A + P[..., :3] * (1 - A)
            P[..., 3:] = A + P[..., 3:] * (1 - A)
        elif che == "cong":
            P[..., :3] = P[..., :3] + col * A
        elif che == "nhan":
            P[..., :3] = P[..., :3] * (1 - A * (1 - col))
        elif che == "man":
            P[..., :3] = 1 - (1 - P[..., :3]) * (1 - col * A)
        self.px[sl] = P

    def in_(self, m, mau, net_=NET, mau_net="muc", toi=None, sang_=None, k=None):
        """In một mảng theo lối ván Đông Hồ: ván nét đen lan ra, ván màu đè vào trong.
        toi/sang_: màu 'ván thứ hai' — mảng tối phẳng phía dưới-phải, vệt sáng phía trên-trái
        (nắng từ trên-trái). k = độ lệch ván (px ảnh), mặc định theo cỡ mảng."""
        if net_ > 0:
            self.to(m.gian(net_), mau_net)
        if mau is not None:
            self.to(m, mau)
        if toi is not None or sang_ is not None:
            if k is None:
                x0, y0, x1, y1 = m.bbox()
                k = max(1.5, min(x1 - x0, y1 - y0) / R * 0.16)
            if toi is not None:
                self.to(m - m.doi(-k, -k * 1.2), toi)
            if sang_ is not None:
                self.to(m - m.doi(k * 0.45, k * 0.55), sang_)

    def _mo(self, m, sigma_px, pad_px):
        """Hạ mask + đệm + làm mờ Gauss; trả (g, slice) ở lưới canvas."""
        p = int(pad_px * R) + K
        p += (-p) % K
        mp = M(np.pad(m.a, p), m.ox - p, m.oy - p)
        al, sl = self._ha(mp)
        if al is None:
            return None, None
        return ndimage.gaussian_filter(al, sigma_px * SS), sl

    def sang(self, m, mau, ban_kinh, manh=1.0, che="cong"):
        """Hào quang: làm mờ mask rồi cộng sáng (bloom giả)."""
        g, sl = self._mo(m, ban_kinh / 2.0, ban_kinh * 1.6)
        if g is None:
            return
        g = g * manh
        P = self.px[sl]
        col = hx(mau)[None, None, :]
        if che == "cong":
            P[..., :3] += col * g[..., None]
        elif che == "man":
            P[..., :3] = 1 - (1 - P[..., :3]) * (1 - col * np.clip(g, 0, 1)[..., None])
        else:
            A = np.clip(g, 0, 1)[..., None]
            P[..., :3] = P[..., :3] * (1 - A * (1 - col))
        self.px[sl] = P

    def bong(self, m, dx, dy, mo, a=0.35, mau="#2A1E14"):
        """Bóng đổ nhân (multiply), mềm theo 'mo' px."""
        g, sl = self._mo(m.doi(dx, dy), mo / 2.5, mo * 1.4)
        if g is None:
            return
        g = np.clip(g, 0, 1) * a
        P = self.px[sl]
        col = hx(mau)[None, None, :]
        P[..., :3] = P[..., :3] * (1 - g[..., None] * (1 - col))
        self.px[sl] = P

    def ap_lop(self, fn):
        """fn(rgb HxWx3 canvas-res, xs, ys) -> rgb; áp lên toàn ảnh."""
        self.px[..., :3] = fn(self.px[..., :3])

    def anh(self):
        h, w = self.h, self.w
        p = self.px.reshape(h, SS, w, SS, 4).mean((1, 3))
        rgb = np.clip(p[..., :3], 0, 1)
        return Image.fromarray((rgb * 255 + 0.5).astype(np.uint8), "RGB")

    def anh_rgba(self):
        h, w = self.h, self.w
        p = self.px.reshape(h, SS, w, SS, 4).mean((1, 3))
        a = np.clip(p[..., 3:], 1e-6, 1)
        rgb = np.clip(p[..., :3] / a, 0, 1)
        out = np.concatenate([rgb, np.clip(p[..., 3:], 0, 1)], 2)
        return Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")

    def dan_anh(self, im, x, y):
        """Dán ảnh RGBA (px ảnh cuối) vào canvas."""
        im = im.convert("RGBA").resize((im.width * SS, im.height * SS), Image.LANCZOS)
        a = np.asarray(im, np.float32) / 255.0
        X, Y = int(x * SS), int(y * SS)
        h, w = a.shape[:2]
        X0, Y0 = max(0, X), max(0, Y)
        X1 = min(self.px.shape[1], X + w); Y1 = min(self.px.shape[0], Y + h)
        s = a[Y0 - Y:Y1 - Y, X0 - X:X1 - X]
        P = self.px[Y0:Y1, X0:X1]
        A = s[..., 3:]
        P[..., :3] = s[..., :3] * A + P[..., :3] * (1 - A)
        P[..., 3:] = A + P[..., 3:] * (1 - A)


# ---------------------------------------------------------------- giấy điệp
def giay_diep(w, h, seed=1, hat=1.0):
    """Trả (nhân HxWx1, cộng HxWx3) ở độ phân giải canvas: thớ giấy + vảy điệp lấp lánh.
    Trong game: lớp 'nhân' là texture tĩnh; lớp 'cộng' nhân với sin(thời gian + pha) trong shader."""
    rng = np.random.default_rng(seed)
    H, W = h * SS, w * SS
    # thớ giấy: nhiễu tần thấp + sợi ngang mảnh
    lo = ndimage.zoom(rng.normal(0, 1, (H // 64 + 2, W // 64 + 2)), 64, order=3)[:H, :W]
    mid = ndimage.zoom(rng.normal(0, 1, (H // 8 + 2, W // 8 + 2)), 8, order=1)[:H, :W]
    fib = ndimage.gaussian_filter(rng.normal(0, 1, (H, W)), (0.6, 6.0))
    nhan = 1.0 - (0.014 * lo + 0.010 * mid + 0.045 * fib) * hat
    # đốm lấm tấm (bụi than trong bột điệp)
    d = rng.random((H, W)) < 0.0012 * hat
    d = ndimage.binary_dilation(d, iterations=1)
    nhan = nhan - d * 0.10
    # vảy điệp: chấm sáng nhỏ ánh ngọc trai
    cong = np.zeros((H, W, 3), np.float32)
    n = int(W * H * 0.0009 * hat)
    ys = rng.integers(0, H, n); xs = rng.integers(0, W, n)
    hue = rng.random(n)
    tint = np.stack([0.95 + 0.05 * np.cos(hue * 6.28), 0.95 + 0.05 * np.cos(hue * 6.28 + 2.1),
                     0.97 + 0.03 * np.cos(hue * 6.28 + 4.2)], 1)
    br = rng.random(n) ** 3 * 0.55 + 0.05
    cong[ys, xs] = tint * br[:, None]
    cong = ndimage.gaussian_filter(cong, (0.7, 0.7, 0))
    cong *= 2.2
    return nhan[..., None].astype(np.float32), cong.astype(np.float32)


def ap_giay(tr, seed=1, hat=1.0, lap_lanh=1.0, vung=None):
    nhan, cong = giay_diep(tr.w, tr.h, seed, hat)
    rgb = tr.px[..., :3]
    out = rgb * nhan + cong * lap_lanh * (0.35 + 0.65 * rgb.mean(2, keepdims=True))
    if vung is not None:
        v = vung[..., None]
        out = rgb * (1 - v) + out * v
    tr.px[..., :3] = out


def lam_mo_toan(tr, sigma):
    for c in range(3):
        tr.px[..., c] = ndimage.gaussian_filter(tr.px[..., c], sigma * SS)


def luu(im, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)
    return path
