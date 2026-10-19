"""Bộ dựng nhân vật kiểu khắc gỗ: mỗi nhân vật là danh sách lệnh trên toạ độ logic (đơn vị = 1 px logic của game,
chân ở gốc 0,0, trục y hướng xuống). In ra theo đúng thứ tự bản khắc: bản màu (lệch bản) -> bản mực -> điểm sáng.

Lệnh:
  phan(đa giác, màu)   mảng có viền mực, che các mảng vẽ trước (màu None = để giấy trần)
  khoi(đa giác)        khối mực đặc
  net(đường, w0, w1)   nét mực thuôn
  khac(đường, w0, w1)  nét đục: xoá mực (het=True: xoá cả màu, lộ giấy)
  sang(đường, w0, w1)  nét sáng điệp in phủ cuối
"""
import math

import numpy as np
from PIL import Image, ImageDraw

from khac import Bien, net_poly, muot, hex2f, run
from mau import MUC, TRANG


class Hinh:
    def __init__(self, T, vien=1.0):
        self.T = T
        self.vien = vien
        self.cmds = []

    # --- lệnh
    def phan(self, pts, mau=None, vien=None, muot_n=0):
        if muot_n:
            pts = muot(pts, muot_n, kin=True)
        self.cmds.append(("phan", pts, mau, self.vien if vien is None else vien))

    def nen(self, pts, mau, muot_n=0):
        """Mảng màu không viền, không xoá mực (ánh, vệt)."""
        if muot_n:
            pts = muot(pts, muot_n, kin=True)
        self.cmds.append(("nen", pts, mau))

    def khoi(self, pts, muot_n=0):
        if muot_n:
            pts = muot(pts, muot_n, kin=True)
        self.cmds.append(("khoi", pts))

    def net(self, pts, w0, w1=None, wfn=None, muot_n=0):
        self.cmds.append(("khoi", net_poly(pts, w0, w1, wfn, muot_n)))

    def khac(self, pts, w0, w1=None, wfn=None, muot_n=0, het=False):
        self.cmds.append(("khac", net_poly(pts, w0, w1, wfn, muot_n), het))

    def khac_poly(self, pts, het=False):
        self.cmds.append(("khac", pts, het))

    def sang(self, pts, w0, w1=None, wfn=None, muot_n=0, mau=TRANG):
        self.cmds.append(("sang", net_poly(pts, w0, w1, wfn, muot_n), mau))

    def gach(self, vung, goc=0.75, khoang=1.1, day=0.42, tu=0.0, den=1.0, muot_n=0):
        """Nét gạch song song (bóng khối) cắt theo vùng; chỉ phần dải [tu, den] theo phương vuông góc."""
        if muot_n:
            vung = muot(vung, muot_n, kin=True)
        self.cmds.append(("gach", vung, goc, khoang, day, tu, den))

    def sang_poly(self, pts, mau=TRANG):
        self.cmds.append(("sang", pts, mau))

    # --- in
    def in_len(self, tr, lech=(2.2, 1.4), a_mau=0.95, mep=0.3, lo=0.45, ss=4, nen_giay=True, giay=None):
        T = self.T
        allp = []
        for c in self.cmds:
            allp += c[1]
        if not allp:
            return
        P = T.ds(allp)
        pad = T.k * 3 + 8
        x0 = int(min(p[0] for p in P) - pad)
        y0 = int(min(p[1] for p in P) - pad)
        x1 = int(max(p[0] for p in P) + pad)
        y1 = int(max(p[1] for p in P) + pad)
        W, H = (x1 - x0) * ss, (y1 - y0) * ss
        ink = Image.new("L", (W, H), 0)
        lab = Image.new("L", (W, H), 0)
        sng = Image.new("L", (W, H), 0)
        sng_lab = Image.new("L", (W, H), 0)
        sil = Image.new("L", (W, H), 0)
        dsil = ImageDraw.Draw(sil)
        di, dl, ds_, dsl = ImageDraw.Draw(ink), ImageDraw.Draw(lab), ImageDraw.Draw(sng), ImageDraw.Draw(sng_lab)
        mau_id = {}
        sang_id = {}

        def tf(pts, rung=False):
            P = T.ds(pts)
            if rung and len(P) > 2:
                P = run(P, bien=0.16 * T.k, buoc=max(2.0, 0.9 * T.k), seed=len(P))
            return [((x - x0) * ss, (y - y0) * ss) for x, y in P]

        for c in self.cmds:
            k = c[0]
            if k == "phan":
                _, pts, mau, vw = c
                q = tf(pts, True)
                if len(q) < 3:
                    continue
                cid = 0
                if mau is not None:
                    cid = mau_id.setdefault(mau, len(mau_id) + 1)
                dl.polygon(q, fill=cid)
                di.polygon(q, fill=0)
                dsil.polygon(q, fill=255)
                if vw > 0:
                    w = max(1, int(vw * T.k * ss))
                    di.line(q + [q[0], q[1]], fill=255, width=w, joint="curve")
            elif k == "nen":
                _, pts, mau = c
                q = tf(pts)
                if len(q) >= 3:
                    dl.polygon(q, fill=mau_id.setdefault(mau, len(mau_id) + 1))
            elif k == "khoi":
                q = tf(c[1], True)
                if len(q) >= 3:
                    di.polygon(q, fill=255)
                    dsil.polygon(q, fill=255)
            elif k == "khac":
                q = tf(c[1])
                if len(q) >= 3:
                    di.polygon(q, fill=0)
                    if c[2]:
                        dl.polygon(q, fill=0)
            elif k == "gach":
                _, vung, goc, kh, day, tu, den = c
                q = tf(vung)
                if len(q) < 3:
                    continue
                tmp = Image.new("L", (W, H), 0)
                dt = ImageDraw.Draw(tmp)
                xs = [p[0] for p in vung]; ys = [p[1] for p in vung]
                cxl, cyl = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
                R = math.hypot(max(xs) - min(xs), max(ys) - min(ys)) / 2 + 1
                ca, sa = math.cos(goc), math.sin(goc)
                n = int(2 * R / kh) + 1
                for i in range(n):
                    o = -R + i * kh
                    t = (o + R) / (2 * R)
                    if t < tu or t > den:
                        continue
                    p0 = (cxl - ca * R - sa * o, cyl - sa * R + ca * o)
                    p1 = (cxl + ca * R - sa * o, cyl + sa * R + ca * o)
                    pp = net_poly([p0, ((p0[0]+p1[0])/2, (p0[1]+p1[1])/2), p1], 0, wfn=lambda t: day * (0.35 + 0.65 * math.sin(math.pi * t) ** 0.5))
                    dt.polygon(tf(pp), fill=255)
                vm = Image.new("L", (W, H), 0)
                ImageDraw.Draw(vm).polygon(q, fill=255)
                from PIL import ImageChops
                ink.paste(ImageChops.lighter(ink, ImageChops.multiply(tmp, vm)))
                di = ImageDraw.Draw(ink)
            elif k == "sang":
                q = tf(c[1])
                if len(q) >= 3:
                    ds_.polygon(q, fill=255)
                    dsl.polygon(q, fill=sang_id.setdefault(c[2], len(sang_id) + 1))

        def red(im):
            return np.asarray(im.reduce(ss), np.float32) / 255.0

        if nen_giay:
            from mau import GIAY
            tr.phu(red(sil), x0, y0, giay or GIAY, 1.0)
        la = np.asarray(lab)
        dx, dy = int(round(lech[0])), int(round(lech[1]))
        for mau, cid in mau_id.items():
            m = (la == cid).astype(np.uint8) * 255
            m = red(Image.fromarray(m))
            m = np.roll(np.roll(m, dy, 0), dx, 1)
            if mau == TRANG:
                tr.phu(m, x0, y0, mau, 1.0)
            else:
                tr.nhan(m, x0, y0, mau, a_mau, van=0.18, mep=0.2)
        tr.nhan(red(ink), x0, y0, MUC, 1.0, mep=mep, lo=lo)
        sl = np.asarray(sng_lab)
        sm = red(sng)
        for mau, cid in sang_id.items():
            m = red(Image.fromarray((sl == cid).astype(np.uint8) * 255))
            tr.phu(np.minimum(m, sm), x0, y0, mau, 1.0)


def bong_dat(tr, x, y, rx, ry, a=0.30):
    """Bóng đổ dưới chân: elip mực mỏng, mép sần."""
    def f(v):
        v.elip(x, y, rx, ry)
    tr.muc(f, (x - rx - 6, y - ry - 6, x + rx + 6, y + ry + 6), a=a, lo=0.2)


def la_long(t, rong=3.2):
    """Hàm bề rộng hình lông vũ / lá."""
    return rong * (math.sin(math.pi * min(1, t * 1.05)) ** 0.7) + 0.2
