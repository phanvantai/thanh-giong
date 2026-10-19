"""Lõi "khắc gỗ & mực": vẽ vector khử răng cưa (supersampling) + in nhiều bản khắc lên giấy dó.

Quy trình giống in tranh khắc gỗ thật:
  giấy dó  ->  bản màu (chàm / son / nghệ, in kiểu nhân, có vân gỗ, lệch bản vài px)
           ->  bản mực đen (khối + nét đục trắng, mép sần, chỗ mực ăn không đều)
           ->  điểm sáng điệp + hiệu ứng rực (đạn, kỹ năng) in phủ.
Mọi toạ độ là pixel ảnh cuối. Mỗi hình được vẽ trong khung bao riêng ở độ phân giải ss lần rồi thu nhỏ.
"""
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

from mau import GIAY, MUC, TRANG

PHONG_DAM = "/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/godot/assets/phong/BeVietnamPro-Bold.ttf"
PHONG_THUONG = "/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/godot/assets/phong/BeVietnamPro-Regular.ttf"


def hex2f(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


# ---------------------------------------------------------------- hình học

def muot(pts, n=6, kin=False):
    """Catmull-Rom: làm mượt đường gấp khúc."""
    p = list(pts)
    if len(p) < 3:
        return p
    if kin:
        p = [p[-1]] + p + [p[0], p[1]]
    else:
        p = [p[0]] + p + [p[-1]]
    out = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2
                       + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2
                       + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    if not kin:
        out.append(p[-2])
    return out


def run(pts, bien=1.5, buoc=5.0, seed=0, kin=True):
    """Làm mép run tay: chia nhỏ cạnh, đẩy pháp tuyến theo nhiễu mượt."""
    rnd = random.Random(seed)
    ph = [rnd.random() * 6.28 for _ in range(4)]
    out = []
    m = len(pts)
    rng = range(m) if kin else range(m - 1)
    s = 0.0
    for i in rng:
        a, b = pts[i], pts[(i + 1) % m]
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy) or 1e-6
        nx, ny = -dy / L, dx / L
        k = max(1, int(L / buoc))
        for j in range(k):
            t = j / k
            ss = s + L * t
            d = bien * (0.55 * math.sin(ss * 0.09 + ph[0]) + 0.3 * math.sin(ss * 0.23 + ph[1])
                        + 0.15 * math.sin(ss * 0.61 + ph[2])) + bien * 0.25 * (rnd.random() - 0.5)
            out.append((a[0] + dx * t + nx * d, a[1] + dy * t + ny * d))
        s += L
    if not kin:
        out.append(pts[-1])
    return out


def khoi_tron(cx, cy, rx, ry, n=12, meo=0.25, seed=0, goc=0.0):
    """Khối tròn méo (đá, bụi, mây...)."""
    rnd = random.Random(seed)
    pts = []
    for i in range(n):
        a = goc + i / n * 6.2832
        r = 1 + meo * (rnd.random() - 0.5) * 2
        pts.append((cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r))
    return muot(pts, 6, kin=True)


def net_poly(pts, w0, w1=None, wfn=None, muot_n=0):
    """Nét thuôn: đa giác bao quanh đường pts, bề rộng nội suy w0->w1 hoặc theo wfn(t)."""
    if muot_n:
        pts = muot(pts, muot_n)
    if w1 is None:
        w1 = w0
    n = len(pts)
    if n < 2:
        return []
    L, R = [], []
    for i in range(n):
        a = pts[max(0, i - 1)]
        b = pts[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        d = math.hypot(dx, dy) or 1e-6
        nx, ny = -dy / d, dx / d
        t = i / (n - 1)
        w = wfn(t) if wfn else w0 + (w1 - w0) * t
        w *= 0.5
        L.append((pts[i][0] + nx * w, pts[i][1] + ny * w))
        R.append((pts[i][0] - nx * w, pts[i][1] - ny * w))
    return L + R[::-1]


def cung(cx, cy, r, a0, a1, n=24):
    return [(cx + math.cos(a0 + (a1 - a0) * i / (n - 1)) * r, cy + math.sin(a0 + (a1 - a0) * i / (n - 1)) * r)
            for i in range(n)]


def xoay(pts, cx, cy, a):
    c, s = math.cos(a), math.sin(a)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


def bbox_of(pts, pad=4):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return (min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad)


class Bien:
    """Phép biến đổi toạ độ cục bộ (đơn vị logic) -> pixel ảnh: cx, cy, hệ số k, lật ngang."""

    def __init__(self, cx, cy, k, lat=False, goc=0.0):
        self.cx, self.cy, self.k, self.lat, self.goc = cx, cy, k, lat, goc
        self.c, self.s = math.cos(goc), math.sin(goc)

    def __call__(self, x, y=None):
        if y is None:
            x, y = x
        if self.lat:
            x = -x
        x, y = x * self.c - y * self.s, x * self.s + y * self.c
        return (self.cx + x * self.k, self.cy + y * self.k)

    def ds(self, pts):
        return [self(p) for p in pts]

    def r(self, v):
        return v * self.k


# ---------------------------------------------------------------- bút vẽ mặt nạ

class Ve:
    """Bút vẽ lên một mặt nạ L ở độ phân giải ss lần; toạ độ đưa vào là toạ độ ảnh cuối."""

    def __init__(self, bbox, ss=3, lech=(0, 0)):
        x0, y0, x1, y1 = [int(math.floor(v)) for v in bbox[:2]] + [int(math.ceil(v)) for v in bbox[2:]]
        self.x0, self.y0 = x0, y0
        self.w, self.h = max(1, x1 - x0), max(1, y1 - y0)
        self.ss = ss
        self.dx, self.dy = lech
        self.im = Image.new("L", (self.w * ss, self.h * ss), 0)
        self.d = ImageDraw.Draw(self.im)

    def _p(self, pts):
        s = self.ss
        return [((x - self.x0 + self.dx) * s, (y - self.y0 + self.dy) * s) for x, y in pts]

    def poly(self, pts, v=255):
        if len(pts) >= 3:
            self.d.polygon(self._p(pts), fill=v)

    def elip(self, cx, cy, rx, ry, v=255):
        (a, b), = self._p([(cx - rx, cy - ry)])
        (c, d), = self._p([(cx + rx, cy + ry)])
        self.d.ellipse([a, b, c, d], fill=v)

    def tron(self, cx, cy, r, v=255):
        self.elip(cx, cy, r, r, v)

    def vong(self, cx, cy, r, w, v=255):
        (a, b), = self._p([(cx - r, cy - r)])
        (c, d), = self._p([(cx + r, cy + r)])
        self.d.ellipse([a, b, c, d], outline=v, width=max(1, int(w * self.ss)))

    def duong(self, pts, w, v=255, tron_dau=True):
        p = self._p(pts)
        ww = max(1, int(round(w * self.ss)))
        self.d.line(p, fill=v, width=ww, joint="curve")
        if tron_dau:
            r = ww / 2
            for x, y in (p[0], p[-1]):
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=v)

    def net(self, pts, w0, w1=None, wfn=None, v=255, muot_n=0):
        self.poly(net_poly(pts, w0, w1, wfn, muot_n), v)

    def chu_nhat(self, x0, y0, x1, y1, v=255):
        self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], v)

    def chu(self, text, x, y, co, phong=PHONG_DAM, v=255, neo="mm", vien=0):
        f = ImageFont.truetype(phong, int(co * self.ss))
        (px, py), = self._p([(x, y)])
        self.d.text((px, py), text, font=f, fill=v, anchor=neo, stroke_width=int(vien * self.ss), stroke_fill=v)

    def mat_na(self):
        im = self.im.reduce(self.ss) if self.ss > 1 else self.im
        return np.asarray(im, np.float32) / 255.0


# ---------------------------------------------------------------- nhiễu

def nhieu_muot(h, w, sigma, seed):
    r = np.random.default_rng(seed)
    a = r.standard_normal((h, w)).astype(np.float32)
    a = ndimage.gaussian_filter(a, sigma)
    a -= a.min()
    a /= (a.max() + 1e-6)
    return a


# ---------------------------------------------------------------- bức tranh

class Tranh:
    def __init__(self, w, h, ss=3, seed=1, giay=GIAY, toi_mep=0.10):
        self.w, self.h, self.ss = w, h, ss
        self.seed = seed
        self.rnd = random.Random(seed)
        r = np.random.default_rng(seed)
        g = hex2f(giay)
        # mảng giấy: lốm đốm tầng thấp + hạt mịn + xơ dó
        lo = nhieu_muot(h, w, 60, seed + 1) - 0.5
        mi = nhieu_muot(h, w, 6, seed + 2) - 0.5
        hat = r.standard_normal((h, w)).astype(np.float32) * 0.012
        sang = (lo * 0.05 + mi * 0.025 + hat)
        img = np.ones((h, w, 3), np.float32) * g
        img *= (1 + sang)[..., None]
        # xơ dó: nét ngắn cong, đậm nhạt
        xo = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(xo)
        n = int(w * h / 900)
        for _ in range(n):
            x, y = r.uniform(0, w), r.uniform(0, h)
            a = r.uniform(0, 6.28)
            L = r.uniform(6, 26)
            cv = r.uniform(-0.4, 0.4)
            pts = []
            for k in range(5):
                t = k / 4
                aa = a + cv * t
                pts.append((x + math.cos(aa) * L * t, y + math.sin(aa) * L * t))
            d.line(pts, fill=int(r.uniform(40, 140)), width=1)
        xo = np.asarray(xo, np.float32) / 255.0
        xo = ndimage.gaussian_filter(xo, 0.5)
        img *= (1 - xo[..., None] * 0.10 * np.array([1.0, 1.05, 1.25], np.float32))
        # tối mép (giấy cũ)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        dx = (xx / w - 0.5) * 2
        dy = (yy / h - 0.5) * 2
        vg = np.clip((dx ** 2 + dy ** 2) ** 0.5 - 0.55, 0, 1)
        img *= (1 - vg[..., None] * toi_mep * np.array([0.9, 1.0, 1.3], np.float32))
        self.img = np.clip(img, 0, 1)
        # vân gỗ cho bản màu: sọc dọc uốn theo nhiễu
        uon = nhieu_muot(h, w, 40, seed + 3)
        van = np.sin((xx * 0.55 + uon * 60 + yy * 0.04) * 0.9)
        van2 = nhieu_muot(h, w, 1.2, seed + 4)
        self.van = (0.5 + 0.5 * van) * 0.6 + van2 * 0.4
        # kết cấu mực: lỗ nhỏ chỗ mực không ăn
        lo2 = nhieu_muot(h, w, 1.0, seed + 5)
        lo3 = nhieu_muot(h, w, 8, seed + 6)
        self.lo_muc = np.clip(1 - np.clip((lo2 + lo3 * 0.35 - 0.86) * 9, 0, 1), 0, 1)
        self.nhieu_mep = nhieu_muot(h, w, 1.4, seed + 7) - 0.5

    # ---- tiện ích
    def ve(self, bbox, ss=None, lech=(0, 0)):
        return Ve(bbox, ss or self.ss, lech)

    def _cat(self, m, x0, y0):
        h, w = m.shape
        ax0, ay0 = max(0, x0), max(0, y0)
        ax1, ay1 = min(self.w, x0 + w), min(self.h, y0 + h)
        if ax0 >= ax1 or ay0 >= ay1:
            return None
        return m[ay0 - y0:ay1 - y0, ax0 - x0:ax1 - x0], (slice(ay0, ay1), slice(ax0, ax1))

    def _mep(self, m, sl, do):
        """Mép sần: chỉ tác động vùng mép (0<m<1) + nở mực."""
        if do <= 0:
            return m
        e = 4 * m * (1 - m)
        m = np.clip(m + self.nhieu_mep[sl] * do * (e + 0.15 * (m > 0.02)), 0, 1)
        return m

    def nhan(self, m, x0, y0, mau, a=1.0, van=0.0, mep=0.0, lo=0.0):
        """In kiểu nhân (mực/màu thấm giấy)."""
        r = self._cat(m, x0, y0)
        if r is None:
            return
        m, sl = r
        m = self._mep(m, sl, mep)
        if van:
            m = m * (1 - van + van * self.van[sl])
        if lo:
            m = m * (1 - lo + lo * self.lo_muc[sl])
        aa = (m * a)[..., None]
        c = hex2f(mau) if isinstance(mau, str) else mau
        self.img[sl] = self.img[sl] * (1 - aa + aa * c)

    def phu(self, m, x0, y0, mau, a=1.0, mep=0.0):
        r = self._cat(m, x0, y0)
        if r is None:
            return
        m, sl = r
        m = self._mep(m, sl, mep)
        aa = (m * a)[..., None]
        c = hex2f(mau) if isinstance(mau, str) else mau
        self.img[sl] = self.img[sl] * (1 - aa) + c * aa

    def cong(self, m, x0, y0, mau, a=1.0):
        """Sáng cộng kiểu màn (screen) cho ánh rực."""
        r = self._cat(m, x0, y0)
        if r is None:
            return
        m, sl = r
        aa = (m * a)[..., None]
        c = hex2f(mau) if isinstance(mau, str) else mau
        self.img[sl] = 1 - (1 - self.img[sl]) * (1 - aa * c)

    # ---- cách in chuẩn của phong cách
    def muc(self, fn, bbox, a=1.0, mep=0.35, lo=0.55, mau=MUC, ss=None):
        v = self.ve(bbox, ss)
        fn(v)
        self.nhan(v.mat_na(), v.x0, v.y0, mau, a, mep=mep, lo=lo)

    def mau(self, fn, bbox, mau, a=0.92, lech=(2.5, 1.5), van=0.22, ss=None, mep=0.25):
        v = self.ve(bbox, ss, lech)
        fn(v)
        self.nhan(v.mat_na(), v.x0, v.y0, mau, a, van=van, mep=mep)

    def sang(self, fn, bbox, mau=TRANG, a=1.0, ss=None):
        v = self.ve(bbox, ss)
        fn(v)
        self.phu(v.mat_na(), v.x0, v.y0, mau, a)

    def mat_na(self, fn, bbox, ss=None, lech=(0, 0)):
        v = self.ve(bbox, ss, lech)
        fn(v)
        return v.mat_na(), v.x0, v.y0

    def quang(self, cx, cy, r, mau, a=0.5, kieu="nhan", mu=1.6):
        """Quầng sáng/tối tròn mềm."""
        x0, y0 = int(cx - r), int(cy - r)
        n = int(2 * r)
        yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
        d = np.sqrt((xx - r) ** 2 + (yy - r) ** 2) / r
        m = np.clip(1 - d, 0, 1) ** mu
        if kieu == "nhan":
            self.nhan(m, x0, y0, mau, a)
        elif kieu == "cong":
            self.cong(m, x0, y0, mau, a)
        else:
            self.phu(m, x0, y0, mau, a)

    def gach(self, vung_fn, bbox, goc=0.7, khoang=6.0, day=1.6, mau=MUC, a=0.85, thuon=True, seed=0):
        """Nét gạch song song cắt theo vùng (bóng đổ, chiều sâu)."""
        vm, x0, y0 = self.mat_na(vung_fn, bbox)
        rnd = random.Random(seed)

        def lines(v):
            w, h = v.w, v.h
            cx, cy = x0 + w / 2, y0 + h / 2
            R = math.hypot(w, h) / 2 + 4
            ca, sa = math.cos(goc), math.sin(goc)
            k = -R
            while k < R:
                p0 = (cx + ca * -R - sa * k, cy + sa * -R + ca * k)
                p1 = (cx + ca * R - sa * k, cy + sa * R + ca * k)
                if thuon:
                    v.net([p0, p1], day * rnd.uniform(0.7, 1.1), day * rnd.uniform(0.7, 1.1), muot_n=0)
                else:
                    v.duong([p0, p1], day)
                k += khoang * rnd.uniform(0.85, 1.15)

        lm, _, _ = self.mat_na(lines, bbox)
        h = min(vm.shape[0], lm.shape[0])
        w = min(vm.shape[1], lm.shape[1])
        self.nhan(vm[:h, :w] * lm[:h, :w], x0, y0, mau, a, mep=0.3, lo=0.3)

    def luu(self, path, co=None):
        im = Image.fromarray((np.clip(self.img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")
        if co:
            im = im.resize(co, Image.LANCZOS)
        im.save(path, optimize=True)
        return im

    def anh(self):
        return Image.fromarray((np.clip(self.img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")


# ---------------------------------------------------------------- hoa văn Đông Sơn

def sao_poly(cx, cy, n, r1, r2, goc=-math.pi / 2):
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = goc + i * math.pi / n
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts


def rang_cua(v, x0, y0, x1, h, buoc, val=255, up=True):
    """Dải răng cưa (tam giác) dọc đoạn ngang."""
    x = x0
    while x < x1 - 0.1:
        xb = min(x1, x + buoc)
        if up:
            v.poly([(x, y0), (xb, y0), ((x + xb) / 2, y0 - h)], val)
        else:
            v.poly([(x, y0), (xb, y0), ((x + xb) / 2, y0 + h)], val)
        x += buoc


def vong_tiep_tuyen(v, cx, cy, R, n, r, w, val=255, cham=True):
    """Chuỗi vòng tròn tiếp tuyến quanh tâm (hoa văn trống đồng)."""
    for i in range(n):
        a = i / n * 6.2832
        x, y = cx + math.cos(a) * R, cy + math.sin(a) * R
        v.vong(x, y, r, w, val)
        if cham:
            v.tron(x, y, r * 0.28, val)
    # tiếp tuyến nối
    for i in range(n):
        a = (i + 0.5) / n * 6.2832
        a0, a1 = a - 0.5 / n * 6.2832, a + 0.5 / n * 6.2832
        p0 = (cx + math.cos(a0) * (R + r * 0.95), cy + math.sin(a0) * (R + r * 0.95))
        p1 = (cx + math.cos(a1) * (R - r * 0.95), cy + math.sin(a1) * (R - r * 0.95))
        v.duong([p0, p1], w * 0.8, val)


def xoan(cx, cy, r, vong=2.2, n=60, goc=0.0, chieu=1):
    """Đường xoắn ốc (sóng, ốc, mây)."""
    pts = []
    for i in range(n):
        t = i / (n - 1)
        a = goc + chieu * t * vong * 6.2832
        rr = r * (1 - t) ** 0.9
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return pts[::-1]
