#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Bộ dựng hình kiểu khắc gỗ — MODULE DÙNG CHUNG (luồng D, D2). Port từ `bao-cao/phong-cach/khac-go-muc/sinh/hinh.py`.

Mỗi hình là danh sách lệnh trên toạ độ cục bộ (đơn vị = 1 px logic của game; nhân vật: chân ở gốc (0, 0), y hướng xuống),
đưa qua `Bien` (tâm, hệ số k = 4 cho texture ×4, lật, xoay). In ra theo đúng thứ tự bản khắc (HUONG.md §2):
đế giấy → bản màu (lệch bản, vân gỗ) → bản mực (mép sần, lỗ mực) → nhũ → điểm sáng.

Lệnh:
  phan(đa giác, màu)   mảng có viền mực, che các mảng vẽ trước (màu None = để giấy trần)
  nen(đa giác, màu)    mảng màu không viền, không xoá mực
  khoi(đa giác)        khối mực đặc
  net(đường, w0, w1)   nét mực thuôn
  khac(đường, w0, w1)  nét ĐỤC: xoá mực (het=True: xoá cả màu, lộ giấy)
  gach(vùng, ...)      gạch bóng "/" — tính trong toạ độ MÀN (hình xoay vẫn giữ bóng dưới-phải, ánh sáng trên-trái)
  nhu(đa giác)         bản nhũ vàng (06 §0.2: chỉ Hóa Rồng, bậc Thần, Song Kỹ, miệng lò trùm) — phủ NHU + hạt lấp lánh
  sang(đường, w0, w1)  nét sáng điệp in phủ cuối
Quy tắc nét (HUONG §3): viền nhân vật/quái 0,85–0,95 px logic, nét đục 0,35–0,6, gạch cách 1,0.
"""
from __future__ import annotations

import math
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw

from kg_khac import Bien, hex2f, muot, net_poly, run, la_long  # noqa: F401  (la_long tái xuất cho nơi gọi)
from kg_mau import GIAY, MUC, NHU, NHU_SANG, TRANG

GACH_MAN = -0.785   # hướng nét gạch trên màn: "/" (HUONG §3)


class Hinh:
    def __init__(self, T: Bien, vien: float = 0.9, seed: int = 0):
        self.T = T
        self.vien = vien
        self.seed = seed
        self.cmds: list = []

    # --- lệnh
    def phan(self, pts, mau=None, vien=None, muot_n=0):
        if muot_n:
            pts = muot(pts, muot_n, kin=True)
        self.cmds.append(("phan", pts, mau, self.vien if vien is None else vien))

    def nen(self, pts, mau, muot_n=0):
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

    def sang_poly(self, pts, mau=TRANG):
        self.cmds.append(("sang", pts, mau))

    def nhu(self, pts, muot_n=0, hat=1.0):
        """Bản nhũ vàng (phủ, có hạt lấp lánh). hat = mật độ hạt."""
        if muot_n:
            pts = muot(pts, muot_n, kin=True)
        self.cmds.append(("nhu", pts, hat))

    def gach(self, vung, goc=GACH_MAN, khoang=1.0, day=0.42, tu=0.0, den=1.0, muot_n=0):
        """Gạch song song (bóng khối) cắt theo vùng; chỉ dải [tu, den] theo phương vuông góc (0 = trên-trái, 1 = dưới-phải).
        `goc`, `tu`, `den` tính trên MÀN (không xoay theo hình). khoang/day theo px logic."""
        if muot_n:
            vung = muot(vung, muot_n, kin=True)
        self.cmds.append(("gach", vung, goc, khoang, day, tu, den))

    # --- in
    def diem(self):
        P = []
        for c in self.cmds:
            P += self.T.ds(c[1])
        return P

    def in_len(self, tr, lech=(2.2, 1.4), a_mau=0.95, mep=0.3, lo=0.45, ss=4, nen_giay=True, giay=None):
        """In lên Tranh `tr`. lech = độ lệch bản màu (px ảnh; HUONG §2: (2, 1))."""
        T = self.T
        P = self.diem()
        if not P:
            return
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
        nhu = Image.new("L", (W, H), 0)
        nhu_hat = Image.new("L", (W, H), 0)
        dsil = ImageDraw.Draw(sil)
        di, dl, ds_, dsl = ImageDraw.Draw(ink), ImageDraw.Draw(lab), ImageDraw.Draw(sng), ImageDraw.Draw(sng_lab)
        dn, dnh = ImageDraw.Draw(nhu), ImageDraw.Draw(nhu_hat)
        mau_id: dict = {}
        sang_id: dict = {}
        rnd = random.Random(self.seed + 7)

        def tf(pts, rung=False):
            Q = T.ds(pts)
            if rung and len(Q) > 2:
                Q = run(Q, bien=0.16 * T.k, buoc=max(2.0, 0.9 * T.k), seed=len(Q))
            return [((x - x0) * ss, (y - y0) * ss) for x, y in Q]

        for c in self.cmds:
            k = c[0]
            if k == "phan":
                _, pts, mau, vw = c
                q = tf(pts, True)
                if len(q) < 3:
                    continue
                cid = mau_id.setdefault(mau, len(mau_id) + 1) if mau is not None else 0
                dl.polygon(q, fill=cid)
                di.polygon(q, fill=0)
                dn.polygon(q, fill=0)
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
                    dn.polygon(q, fill=0)
            elif k == "khac":
                q = tf(c[1])
                if len(q) >= 3:
                    di.polygon(q, fill=0)
                    if c[2]:
                        dl.polygon(q, fill=0)
                        dn.polygon(q, fill=0)
            elif k == "nhu":
                _, pts, hat = c
                q = tf(pts, True)
                if len(q) < 3:
                    continue
                dn.polygon(q, fill=255)
                di.polygon(q, fill=0)
                dsil.polygon(q, fill=255)
                xs = [p[0] for p in q]
                ys = [p[1] for p in q]
                dien = (max(xs) - min(xs)) * (max(ys) - min(ys)) / (ss * ss)
                n = int(dien / 110 * hat) + 2
                for _ in range(n):
                    px = rnd.uniform(min(xs), max(xs))
                    py = rnd.uniform(min(ys), max(ys))
                    r = rnd.uniform(0.25, 0.55) * T.k * ss
                    dnh.polygon([(px - r, py), (px, py - r * 0.35), (px + r, py), (px, py + r * 0.35)], fill=255)
                    dnh.polygon([(px, py - r), (px + r * 0.35, py), (px, py + r), (px - r * 0.35, py)], fill=255)
            elif k == "gach":
                _, vung, goc, kh, day, tu, den = c
                q = tf(vung)
                if len(q) < 3:
                    continue
                # toạ độ màn (đã nhân ss): gạch không xoay theo hình
                xs = [p[0] for p in q]
                ys = [p[1] for p in q]
                cxl, cyl = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
                R = math.hypot(max(xs) - min(xs), max(ys) - min(ys)) / 2 + 1
                ca, sa = math.cos(goc), math.sin(goc)
                buoc = kh * T.k * ss
                dd = day * T.k * ss
                tmp = Image.new("L", (W, H), 0)
                dt = ImageDraw.Draw(tmp)
                n = int(2 * R / buoc) + 1
                for i in range(n):
                    o = -R + i * buoc
                    t = (o + R) / (2 * R)
                    if t < tu or t > den:
                        continue
                    p0 = (cxl - ca * R - sa * o, cyl - sa * R + ca * o)
                    p1 = (cxl + ca * R - sa * o, cyl + sa * R + ca * o)
                    pm = ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2)
                    pp = net_poly([p0, pm, p1], 0, wfn=lambda s: dd * (0.35 + 0.65 * math.sin(math.pi * s) ** 0.5))
                    dt.polygon(pp, fill=255)
                vm = Image.new("L", (W, H), 0)
                ImageDraw.Draw(vm).polygon(q, fill=255)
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
            tr.phu(red(sil), x0, y0, giay or GIAY, 1.0)
        la = np.asarray(lab)
        dx, dy = int(round(lech[0])), int(round(lech[1]))
        for mau, cid in mau_id.items():
            m = red(Image.fromarray((la == cid).astype(np.uint8) * 255))
            m = np.roll(np.roll(m, dy, 0), dx, 1)
            if mau == TRANG:
                tr.phu(m, x0, y0, mau, 1.0)
            else:
                tr.nhan(m, x0, y0, mau, a_mau, van=0.18, mep=0.2)
        tr.nhan(red(ink), x0, y0, MUC, 1.0, mep=mep, lo=lo)
        mn = red(nhu)
        if mn.max() > 0:
            tr.phu(mn, x0, y0, NHU, 1.0, mep=0.2)
            tr.phu(np.minimum(red(nhu_hat), mn), x0, y0, NHU_SANG, 0.95)
        sl = np.asarray(sng_lab)
        sm = red(sng)
        for mau, cid in sang_id.items():
            m = red(Image.fromarray((sl == cid).astype(np.uint8) * 255))
            tr.phu(np.minimum(m, sm), x0, y0, mau, 1.0)


def bong_dat(tr, x, y, rx, ry, a=0.30):
    """Bóng đổ dưới chân: elip mực mỏng, mép sần (HUONG §3: nhân vật có elip mực 30%)."""
    tr.muc(lambda v: v.elip(x, y, rx, ry), (x - rx - 6, y - ry - 6, x + rx + 6, y + ry + 6), a=a, lo=0.2)


def huong(S, i):
    """Vector đơn vị tiếp tuyến tại điểm i của đường S."""
    a = S[max(0, i - 1)]
    b = S[min(len(S) - 1, i + 1)]
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy) or 1
    return dx / L, dy / L


def mat_son(H: Hinh, x, y, r=1.6):
    """Mắt yêu: vòng giấy, tròng son, con ngươi mực (luật quái HUONG/quai.py: mắt son trong vòng giấy)."""
    from kg_khac import tron
    from kg_mau import SON
    H.phan(tron(x, y, r), TRANG, vien=0.55)
    H.phan(tron(x, y, r * 0.66), SON, vien=0.0)
    H.khoi(tron(x - r * 0.1, y, r * 0.3, n=8))


def hex_np(h: str) -> np.ndarray:
    return hex2f(h)
