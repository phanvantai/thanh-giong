"""Biểu tượng kỹ năng sinh theo luật (30 kỹ năng + 5 Song Kỹ + 5 hành):
   đĩa màu hành (in vân gỗ)  +  chỉ giấy trong vành  +  hình khắc trắng điệp viền mực  +  vành theo bậc.
Mỗi hình chỉ là vài nét nguyên thuỷ (lao, lửa, sóng, lá, núi, khiên, chim, rắn, xoắn...) trên hệ toạ độ [-1,1]."""
import math

import numpy as np

from khac import net_poly, muot, xoan, cung, sao_poly, run, vong_tiep_tuyen
from mau import MUC, CHAM, SON, NGHE, TRANG, LUC, BAC, GIAY, GIAY_TOI, HANH, NGHE_NHAT


class Glyph:
    def __init__(self):
        self.ops = []

    def net(self, pts, w0, w1=None, mau=TRANG, muot_n=0):
        self.ops.append(("net", pts, w0, w0 if w1 is None else w1, mau, muot_n))

    def poly(self, pts, mau=TRANG):
        self.ops.append(("poly", pts, mau))

    def tron(self, x, y, r, mau=TRANG):
        self.ops.append(("poly", [(x + math.cos(i / 20 * 6.2832) * r, y + math.sin(i / 20 * 6.2832) * r) for i in range(20)], mau))

    def vong(self, x, y, r, w, mau=TRANG, a0=0, a1=6.2832):
        self.ops.append(("net", cung(x, y, r, a0, a1, 30), w, w, mau, 0))


# ---------------------------------------------------------------- nét nguyên thuỷ (đơn vị [-1,1])

def lao(G, x, y, ang, L=1.4, w=0.11, mau_mui=NGHE):
    ca, sa = math.cos(ang), math.sin(ang)
    p0 = (x - ca * L / 2, y - sa * L / 2)
    p1 = (x + ca * L * 0.22, y + sa * L * 0.22)
    G.net([p0, p1], w)
    nx, ny = -sa, ca
    tip = (x + ca * L / 2, y + sa * L / 2)
    m = (x + ca * L * 0.3, y + sa * L * 0.3)
    G.poly([p1, (m[0] + nx * w * 1.6, m[1] + ny * w * 1.6), tip, (m[0] - nx * w * 1.6, m[1] - ny * w * 1.6)], mau_mui)


def lua(G, x, y, s=1.0, mau=NGHE, loi=TRANG):
    o = [(-0.5, 0.5), (-0.62, 0.0), (-0.3, -0.42), (-0.34, -0.8), (-0.04, -0.5), (0.06, -1.0), (0.3, -0.5), (0.48, -0.72), (0.6, -0.1), (0.5, 0.5)]
    G.poly(muot([(x + a * s, y + b * s) for a, b in o], 3, kin=True), mau)
    i = [(-0.26, 0.48), (-0.3, 0.1), (-0.06, -0.3), (0.12, 0.0), (0.28, -0.12), (0.28, 0.48)]
    G.poly(muot([(x + a * s, y + b * s) for a, b in i], 3, kin=True), loi)


def song(G, y, x0=-0.8, x1=0.8, bien=0.16, w=0.13, mau=TRANG, n=2):
    pts = []
    for i in range(41):
        t = i / 40
        pts.append((x0 + (x1 - x0) * t, y - bien * math.sin(t * n * 2 * math.pi)))
    G.net(pts, w)


def la(G, x, y, ang, s=1.0, mau=TRANG, gan=True):
    pts = [(x + math.cos(ang) * s * t, y + math.sin(ang) * s * t) for t in [i / 10 for i in range(11)]]
    G.poly(net_poly(pts, 0, wfn=lambda t: 0.42 * s * math.sin(math.pi * t) ** 0.8 + 0.01), mau)


def nui(G, x, y, s=1.0, mau=TRANG):
    G.poly([(x - 0.9 * s, y + 0.5 * s), (x - 0.3 * s, y - 0.45 * s), (x - 0.05 * s, y - 0.1 * s), (x + 0.3 * s, y - 0.7 * s), (x + 0.9 * s, y + 0.5 * s)], mau)


def khien(G, x, y, s=1.0, mau=TRANG):
    G.poly(muot([(x - 0.6 * s, y - 0.62 * s), (x, y - 0.8 * s), (x + 0.6 * s, y - 0.62 * s), (x + 0.55 * s, y + 0.1 * s), (x, y + 0.82 * s), (x - 0.55 * s, y + 0.1 * s)], 3, kin=True), mau)


def tim(G, x, y, s=1.0, mau=TRANG):
    pts = []
    for i in range(36):
        t = i / 36 * 6.2832
        pts.append((x + 16 * math.sin(t) ** 3 / 17 * s, y - (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17 * s))
    G.poly(pts, mau)


def giot(G, x, y, s=1.0, mau=TRANG):
    pts = [(x, y - s)] + [(x + math.cos(a) * s * 0.55, y + 0.25 * s + math.sin(a) * s * 0.55) for a in [(-0.2 + i / 12 * 3.54) for i in range(13)]]
    G.poly(muot(pts, 3, kin=True), mau)


def chim(G, x, y, s=1.0, mau=TRANG):
    G.poly(muot([(x - 0.5 * s, y), (x + 0.2 * s, y - 0.22 * s), (x + 0.45 * s, y - 0.1 * s), (x + 0.2 * s, y + 0.15 * s)], 3, kin=True), mau)
    G.poly([(x + 0.38 * s, y - 0.22 * s), (x + 1.0 * s, y - 0.06 * s), (x + 0.4 * s, y - 0.08 * s)], mau)
    G.net([(x - 0.1 * s, y - 0.1 * s), (x - 0.35 * s, y - 0.7 * s), (x - 0.75 * s, y - 0.85 * s)], 0.14 * s, 0.04 * s, muot_n=3)
    G.net([(x - 0.45 * s, y), (x - 0.95 * s, y + 0.22 * s)], 0.12 * s, 0.03 * s)


def ran(G, cx, cy, r, mau=TRANG):
    pts = [(cx + math.cos(a) * r * (1 + 0.12 * math.sin(a * 5)), cy + math.sin(a) * r * (1 + 0.12 * math.sin(a * 5))) for a in [0.5 + i / 30 * 5.3 for i in range(31)]]
    G.net(pts, 0.2, 0.06)
    hx, hy = pts[0]
    G.tron(hx, hy, 0.16)


def rua(G, x, y, s=1.0, mau=NGHE):
    G.poly(muot([(x + math.cos(a) * 0.62 * s, y + math.sin(a) * 0.5 * s) for a in [i / 10 * 6.2832 for i in range(10)]], 3, kin=True), mau)
    for a in (0, 1.57, 3.14, 4.71):
        G.tron(x + math.cos(a + 0.785) * 0.62 * s, y + math.sin(a + 0.785) * 0.5 * s, 0.14 * s)
    G.tron(x + 0.75 * s, y, 0.17 * s)


def riu(G, x, y, s=1.0):
    """Rìu xéo Đông Sơn (lưỡi cong hình hia)."""
    G.net([(x - 0.55 * s, y + 0.75 * s), (x + 0.3 * s, y - 0.6 * s)], 0.13 * s)
    G.poly(muot([(x + 0.05 * s, y - 0.25 * s), (x + 0.75 * s, y - 0.75 * s), (x + 0.85 * s, y - 0.1 * s), (x + 0.45 * s, y + 0.3 * s), (x + 0.32 * s, y - 0.02 * s)], 3, kin=True), NGHE)


def chan(G, x, y, s=1.0):
    G.poly(muot([(x + math.cos(a) * 0.28 * s, y + math.sin(a) * 0.45 * s) for a in [i / 10 * 6.2832 for i in range(10)]], 3, kin=True))
    for i, (dx, dy) in enumerate(((-0.25, -0.62), (-0.05, -0.72), (0.15, -0.68), (0.3, -0.55))):
        G.tron(x + dx * s, y + dy * s, 0.08 * s)


# ---------------------------------------------------------------- 40 hình

def _gl(id_):
    G = Glyph()
    if id_ == "kim_da_tia":
        for x in (-0.42, 0, 0.42):
            lao(G, x, 0.05, -math.pi / 2, 1.45)
    elif id_ == "kim_ban_cheo":
        for a in (-0.6, 0, 0.6):
            lao(G, math.sin(a) * 0.3, 0.1 - math.cos(a) * 0.15, -math.pi / 2 + a, 1.3)
    elif id_ == "kim_ban_nguoc":
        lao(G, -0.25, -0.1, -math.pi / 2, 1.3)
        lao(G, 0.25, 0.1, math.pi / 2, 1.3)
    elif id_ == "kim_xuyen_giap":
        khien(G, 0, 0.05, 0.8, mau=GIAY_TOI)
        lao(G, 0, 0, -math.pi / 2 - 0.5, 1.9)
    elif id_ == "kim_lien_xa":
        lao(G, -0.2, 0.25, -math.pi / 4, 1.1)
        lao(G, 0.22, -0.2, -math.pi / 4, 1.1)
        G.net([(-0.85, 0.3), (-0.55, 0.0)], 0.07)
        G.net([(-0.6, 0.65), (-0.3, 0.35)], 0.07)
    elif id_ == "thuy_song_cham":
        song(G, -0.25, n=2)
        song(G, 0.2, x0=-0.6, x1=0.6, n=2, w=0.1)
        G.tron(0.55, 0.62, 0.1); G.tron(0.25, 0.62, 0.08); G.tron(0.0, 0.62, 0.06)
    elif id_ == "thuy_ne_don":
        giot(G, 0.15, 0.05, 0.75)
        for y in (-0.3, 0.05, 0.4):
            G.net([(-0.9, y), (-0.45, y)], 0.08)
    elif id_ == "thuy_nay_tuong":
        G.poly([(0.62, -0.85), (0.82, -0.85), (0.82, 0.85), (0.62, 0.85)], GIAY_TOI)
        G.net([(-0.75, 0.7), (0.5, -0.05), (-0.65, -0.7)], 0.12)
        G.poly([(-0.65, -0.7), (-0.35, -0.85), (-0.42, -0.52)], NGHE)
    elif id_ == "thuy_ran_nuoc":
        pts = [(-0.75 + 1.4 * t, 0.15 + 0.38 * math.sin(t * 2.2 * math.pi)) for t in [i / 30 for i in range(31)]]
        G.net(pts[::-1], 0.24, 0.06)
        hx, hy = pts[-1]
        G.poly(muot([(hx - 0.12, hy - 0.16), (hx + 0.28, hy - 0.12), (hx + 0.32, hy + 0.08), (hx - 0.1, hy + 0.16)], 2, kin=True))
        G.tron(hx + 0.1, hy - 0.04, 0.05, MUC)
    elif id_ == "thuy_nuoc_xoay":
        G.net(xoan(0, 0, 0.82, 2.4, 60), 0.14, 0.05)
    elif id_ == "moc_hoi_xuan":
        G.net([(0, 0.8), (0, -0.1)], 0.12)
        la(G, 0, 0.0, -2.4, 0.75)
        la(G, 0, -0.1, -0.7, 0.75)
    elif id_ == "moc_mau_cay":
        tim(G, 0, 0.1, 0.8, mau=SON)
        la(G, 0.05, -0.35, -1.0, 0.6)
    elif id_ == "moc_gai_doc":
        G.net([(-0.7, 0.7), (0.7, -0.7)], 0.13)
        for t in (-0.4, 0.0, 0.4):
            G.poly([(t * 0.9 - 0.05, -t * 0.9 - 0.05), (t * 0.9 - 0.4, -t * 0.9 - 0.25), (t * 0.9 + 0.05, -t * 0.9 + 0.05)])
        giot(G, 0.45, 0.45, 0.3, mau=NGHE)
    elif id_ == "moc_hut_nhua":
        la(G, -0.6, 0.6, -0.8, 1.4)
        giot(G, 0.45, 0.35, 0.32, mau=SON)
    elif id_ == "moc_re_troi":
        for a in (-0.6, 0, 0.6):
            G.net([(a * 0.5, -0.8), (a * 0.8, 0.0), (a * 0.3 + 0.2, 0.4), (a * 0.9, 0.8)], 0.14, 0.05, muot_n=4)
        G.vong(0, 0.1, 0.5, 0.09)
    elif id_ == "hoa_lua_thieu":
        lua(G, 0, 0.1, 0.95)
    elif id_ == "hoa_hoa_khi":
        lua(G, -0.15, 0.2, 0.75)
        G.poly([(0.55, -0.8), (0.85, -0.4), (0.65, -0.4), (0.65, 0.2), (0.45, 0.2), (0.45, -0.4), (0.25, -0.4)], NGHE)
    elif id_ == "hoa_sat_nung":
        G.poly([(-0.6, 0.1), (0.6, 0.1), (0.7, 0.55), (-0.7, 0.55)], SON)
        G.poly([(-0.35, 0.18), (0.35, 0.18), (0.4, 0.45), (-0.4, 0.45)], NGHE)
        lua(G, 0, -0.3, 0.45)
    elif id_ == "hoa_chim_lac":
        chim(G, -0.1, 0.05, 0.85)
        lua(G, -0.62, 0.45, 0.3)
    elif id_ == "hoa_lua_lan":
        G.poly(sao_poly(0, 0, 8, 0.85, 0.4), NGHE)
        G.tron(0, 0, 0.28)
    elif id_ == "tho_khien_dat":
        khien(G, 0, 0, 0.95)
        nui(G, 0, 0.12, 0.4, mau=NGHE)
    elif id_ == "tho_da_dong":
        khien(G, 0, 0, 0.95, mau=NGHE)
        G.vong(0, -0.05, 0.4, 0.09)
        G.tron(0, -0.05, 0.12)
    elif id_ == "tho_nui_vung":
        nui(G, 0, 0.15, 0.95)
        G.poly([(-0.85, 0.55), (0.85, 0.55), (0.85, 0.72), (-0.85, 0.72)], NGHE)
    elif id_ == "tho_rua_vang":
        rua(G, -0.05, 0.05, 1.05)
    elif id_ == "tho_rung_dat":
        for r in (0.35, 0.62, 0.86):
            G.vong(0, 0.25, r, 0.09, a0=3.4, a1=6.0)
        G.net([(-0.25, 0.75), (0, 0.35), (0.2, 0.6), (0.4, 0.25)], 0.1)
    elif id_ == "tr_toc_danh":
        for y in (-0.15, 0.35):
            G.net([(-0.55, y + 0.3), (0, y - 0.2), (0.55, y + 0.3)], 0.17)
    elif id_ == "tr_chi_mang":
        G.vong(0, 0, 0.55, 0.12)
        for a in (0, 1.57, 3.14, 4.71):
            G.net([(math.cos(a) * 0.35, math.sin(a) * 0.35), (math.cos(a) * 0.9, math.sin(a) * 0.9)], 0.12)
        G.tron(0, 0, 0.16, SON)
    elif id_ == "tr_buoc_nhanh":
        chan(G, 0.2, 0.15, 1.1)
        for y in (-0.2, 0.1, 0.4):
            G.net([(-0.9, y), (-0.45, y)], 0.07)
    elif id_ == "tr_hoi_rong":
        G.net(xoan(0.05, 0.05, 0.75, 1.6, 40, goc=2.0), 0.17, 0.05)
        G.tron(0.42, -0.45, 0.12, NGHE)
    elif id_ == "tr_tram_yeu":
        riu(G, 0, 0, 1.0)
    # Song Kỹ
    elif id_ == "sk_kim_thuy":
        for x, y in ((-0.45, -0.3), (0.05, -0.55), (0.5, -0.2), (-0.2, 0.35), (0.3, 0.45)):
            G.poly([(x, y - 0.32), (x + 0.1, y), (x, y + 0.12), (x - 0.1, y)], GIAY_TOI)
    elif id_ == "sk_thuy_moc":
        song(G, 0.45, n=2, w=0.1)
        for x in (-0.4, 0.0, 0.4):
            G.net([(x, 0.4), (x - 0.15, 0.05), (x, -0.3)], 0.1)
        la(G, 0, -0.3, -2.3, 0.5)
        la(G, 0, -0.3, -0.8, 0.5)
    elif id_ == "sk_moc_hoa":
        G.net([(0, 0.85), (0, -0.05)], 0.16)
        lua(G, 0, -0.25, 0.6)
        la(G, 0.05, 0.4, -0.5, 0.45)
    elif id_ == "sk_hoa_tho":
        G.poly(muot([(-0.8, 0.4), (-0.3, 0.2), (0.3, 0.25), (0.8, 0.45), (0.5, 0.7), (-0.5, 0.7)], 3, kin=True), SON)
        lua(G, 0, -0.1, 0.55)
    elif id_ == "sk_tho_kim":
        G.poly(sao_poly(0, 0, 14, 0.85, 0.45), NGHE)
        G.tron(0, 0, 0.3)
    elif id_ in ("kim", "thuy", "moc", "hoa", "tho", "tr"):
        ky_hieu_hanh(G, id_, 0, 0, 1.0)
    return G


def ky_hieu_hanh(G, hanh, x, y, s):
    if hanh == "kim":
        G.vong(x, y, 0.55 * s, 0.2 * s)
        G.tron(x, y, 0.16 * s)
    elif hanh == "thuy":
        for dy in (-0.35, 0.0, 0.35):
            song(G, y + dy * s, x - 0.7 * s, x + 0.7 * s, 0.12 * s, 0.13 * s)
    elif hanh == "moc":
        la(G, x - 0.45 * s, y + 0.55 * s, -0.9, 1.25 * s)
    elif hanh == "hoa":
        lua(G, x, y + 0.15 * s, 0.9 * s, mau=TRANG, loi=TRANG)
    elif hanh == "tho":
        nui(G, x, y + 0.1 * s, 0.85 * s)
    else:
        G.poly(sao_poly(x, y, 8, 0.75 * s, 0.32 * s))


# ---------------------------------------------------------------- in biểu tượng

def _in_glyph(tr, G, cx, cy, s, vien=0.075):
    U = lambda p: (cx + p[0] * s, cy + p[1] * s)
    bb = (cx - s * 1.3, cy - s * 1.3, cx + s * 1.3, cy + s * 1.3)
    e = vien

    def ink(v):
        for op in G.ops:
            if op[0] == "net":
                _, pts, w0, w1, mau, mn = op
                v.net([U(p) for p in (muot(pts, mn) if mn else pts)], (w0 + 2 * e) * s, (w1 + 2 * e) * s)
                ends = muot(pts, mn) if mn else pts
                for p in (ends[0], ends[-1]):
                    v.tron(*U(p), (max(w0, w1) / 2 + e) * s * 0.9)
            else:
                P = [U(p) for p in op[1]]
                v.poly(P)
                v.duong(P + [P[0]], 2 * e * s)
    m, x0, y0 = tr.mat_na(ink, bb)
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.3)
    colors = []
    for op in G.ops:
        c = op[4] if op[0] == "net" else op[2]
        if c not in colors:
            colors.append(c)
    for c in colors:
        def f(v, c=c):
            for op in G.ops:
                if op[0] == "net" and op[4] == c:
                    _, pts, w0, w1, mau, mn = op
                    v.net([U(p) for p in (muot(pts, mn) if mn else pts)], w0 * s, w1 * s)
                elif op[0] == "poly" and op[2] == c:
                    v.poly([U(p) for p in op[1]])
        m, x0, y0 = tr.mat_na(f, bb)
        tr.phu(m, x0, y0, c, 1.0)


def bieu_tuong(tr, id_, hanh, bac, cx, cy, r, hanh2=None):
    """bac: thuong | quy | than. hanh2: Song Kỹ (đĩa chia đôi)."""
    if bac == "than":
        tr.quang(cx, cy, r * 1.9, NGHE, a=0.55, kieu="nhan", mu=1.4)
        tr.quang(cx, cy, r * 1.5, "#FFF0C0", a=0.35, kieu="cong", mu=1.6)

    def vanh(v):
        v.tron(cx, cy, r * 1.08)
        if bac == "than":
            n = 28
            for i in range(n):
                a0, a1, a2 = i / n * 6.2832, (i + 0.5) / n * 6.2832, (i + 1) / n * 6.2832
                v.poly([(cx + math.cos(a0) * r * 1.05, cy + math.sin(a0) * r * 1.05), (cx + math.cos(a1) * r * 1.24, cy + math.sin(a1) * r * 1.24),
                        (cx + math.cos(a2) * r * 1.05, cy + math.sin(a2) * r * 1.05)])
    m, x0, y0 = tr.mat_na(vanh, (cx - r * 1.4, cy - r * 1.4, cx + r * 1.4, cy + r * 1.4))
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.5)
    if bac in ("quy", "than"):
        def v2(v):
            v.vong(cx, cy, r * 1.0, r * 0.07)
        m, x0, y0 = tr.mat_na(v2, (cx - r * 1.4, cy - r * 1.4, cx + r * 1.4, cy + r * 1.4))
        tr.phu(m, x0, y0, NGHE if bac == "than" else "#5F93A8", 1.0)
    # đĩa màu hành
    c1 = HANH[hanh]

    def dia(v):
        v.tron(cx, cy, r * 0.92)
    m, x0, y0 = tr.mat_na(dia, (cx - r, cy - r, cx + r, cy + r))
    tr.phu(m, x0, y0, c1, 1.0)
    if hanh2:
        def nua(v):
            v.poly([(cx + math.cos(a) * r * 0.92, cy + math.sin(a) * r * 0.92) for a in [math.pi * 0.25 + i / 30 * math.pi for i in range(31)]])
        m, x0, y0 = tr.mat_na(nua, (cx - r, cy - r, cx + r, cy + r))
        tr.phu(m, x0, y0, HANH[hanh2], 1.0)
    m, x0, y0 = tr.mat_na(dia, (cx - r, cy - r, cx + r, cy + r))
    tr.nhan(m, x0, y0, "#B9A882", 0.35, van=1.0)

    def chi(v):
        v.vong(cx, cy, r * 0.8, r * 0.03)
        for i in range(24):
            a = i / 24 * 6.2832
            v.tron(cx + math.cos(a) * r * 0.86, cy + math.sin(a) * r * 0.86, r * 0.022)
    m, x0, y0 = tr.mat_na(chi, (cx - r, cy - r, cx + r, cy + r))
    tr.phu(m, x0, y0, TRANG, 0.55)
    _in_glyph(tr, _gl(id_), cx, cy, r * 0.56)


DANH_SACH = [
    ("kim_da_tia", "kim", "thuong", "Đa Tia"), ("kim_ban_cheo", "kim", "thuong", "Bắn Chéo"), ("kim_ban_nguoc", "kim", "thuong", "Bắn Ngược"),
    ("kim_xuyen_giap", "kim", "quy", "Xuyên Giáp"), ("kim_lien_xa", "kim", "quy", "Liên Xạ"),
    ("thuy_song_cham", "thuy", "thuong", "Sóng Chậm"), ("thuy_ne_don", "thuy", "thuong", "Thủy Độn"), ("thuy_nay_tuong", "thuy", "quy", "Nảy Tường"),
    ("thuy_ran_nuoc", "thuy", "quy", "Rắn Nước"), ("thuy_nuoc_xoay", "thuy", "quy", "Nước Xoáy"),
    ("moc_hoi_xuan", "moc", "thuong", "Hồi Xuân"), ("moc_mau_cay", "moc", "thuong", "Máu Cây"), ("moc_gai_doc", "moc", "thuong", "Gai Độc"),
    ("moc_hut_nhua", "moc", "quy", "Hút Nhựa"), ("moc_re_troi", "moc", "quy", "Rễ Trói"),
    ("hoa_lua_thieu", "hoa", "thuong", "Lửa Thiêu"), ("hoa_hoa_khi", "hoa", "thuong", "Hỏa Khí"), ("hoa_sat_nung", "hoa", "quy", "Sắt Nung"),
    ("hoa_chim_lac", "hoa", "quy", "Chim Lạc Lửa"), ("hoa_lua_lan", "hoa", "quy", "Lửa Lan"),
    ("tho_khien_dat", "tho", "thuong", "Khiên Đất"), ("tho_da_dong", "tho", "thuong", "Da Đồng"), ("tho_nui_vung", "tho", "thuong", "Núi Vững"),
    ("tho_rua_vang", "tho", "quy", "Rùa Vàng"), ("tho_rung_dat", "tho", "quy", "Rung Đất"),
    ("tr_toc_danh", "tr", "thuong", "Tốc Đánh"), ("tr_chi_mang", "tr", "thuong", "Chí Mạng"), ("tr_buoc_nhanh", "tr", "thuong", "Bước Nhanh"),
    ("tr_hoi_rong", "tr", "thuong", "Hơi Rồng"), ("tr_tram_yeu", "tr", "quy", "Trảm Yêu"),
]
SONG_KY = [("sk_kim_thuy", "kim", "thuy", "Mưa Bạc"), ("sk_thuy_moc", "thuy", "moc", "Rừng Ngập Mặn"), ("sk_moc_hoa", "moc", "hoa", "Đuốc Rừng"),
           ("sk_hoa_tho", "hoa", "tho", "Dung Nham"), ("sk_tho_kim", "tho", "kim", "Giáp Đồng Đông Sơn")]
TEN_HANH = {"kim": "Kim", "thuy": "Thủy", "moc": "Mộc", "hoa": "Hỏa", "tho": "Thổ", "tr": "Trung tính"}
