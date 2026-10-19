"""Lạc Long Quân kiểu khắc gỗ: mũ lông chim Lạc cao (chữ ký hình bóng), áo choàng lông chàm, khố đỏ son,
da để giấy trần có hình xăm xoắn (tục xăm mình của người Lạc Việt), vòng đồng vàng nghệ, giáo đồng."""
import math

from khac import Bien, net_poly, muot, xoan, cung
from hinh import Hinh, bong_dat, la_long
from mau import MUC, CHAM, SON, NGHE, TRANG


def _long_vu(H, goc_list, goc_x, goc_y, mau_ngon=NGHE, rong=3.4, uon=0.18):
    for i, (deg, L) in enumerate(goc_list):
        a = math.radians(deg)
        pts = []
        for j in range(9):
            t = j / 8
            aa = a + uon * t * (1 if deg > -90 else -1 if deg < -90 else 0)
            pts.append((goc_x + math.cos(aa) * L * t, goc_y + math.sin(aa) * L * t))
        poly = net_poly(pts, 0, wfn=lambda t: la_long(t, rong))
        H.khoi(poly)
        H.phan(net_poly(pts[5:], 0, wfn=lambda t: la_long(0.62 + t * 0.38, rong) * 0.92), mau_ngon, vien=0.55)
        H.khac(pts[1:6], 0.55, 0.35, het=True)


def _ao_choang(H, sau=False):
    top = -16.6
    bot = -5.8 if not sau else -4.8
    pts = [(-5.6, top), (5.6, top)]
    n = 7
    for i in range(n + 1):
        t = i / n
        x = 9.6 - 19.2 * t
        y = bot - (0 if i % 2 == 0 else 2.0)
        pts.append((x, y + 0.6 * math.sin(t * 3.14)))
    H.phan(pts, CHAM, muot_n=3)
    H.gach(pts, goc=-0.785, khoang=1.05, day=0.45, tu=0.62)
    for i in range(0, n + 1, 2):
        t = i / n
        x = 9.6 - 19.2 * t
        H.net([(x * 0.35, top + 1.2), (x * 0.8, bot - 2.5), (x, bot + 0.2)], 0.55, 0.25, muot_n=4)
    if sau:
        # lưng áo: hàng răng cưa đục trắng (hoa văn Đông Sơn)
        for i in range(6):
            x = -6.5 + i * 2.6
            H.khac_poly([(x, -12.5), (x + 2.2, -12.5), (x + 1.1, -14.4)], het=True)
        H.net([(-7.6, -12.2), (7.6, -12.2)], 0.6)


def _dau_truoc(H, cx=0.0, cy=-20.8):
    mat = muot([(cx + math.cos(a) * 5.1, cy + math.sin(a) * 5.0) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True)
    H.phan(mat, None)
    H.gach(mat, goc=-0.785, khoang=1.0, day=0.42, tu=0.72)
    toc = cung(cx, cy, 5.5, math.radians(186), math.radians(354), 16)
    toc += [(cx + 4.6, cy - 0.5), (cx + 2.0, cy - 2.0), (cx, cy - 1.0), (cx - 2.0, cy - 2.0), (cx - 4.6, cy - 0.5)]
    H.khoi(muot(toc, 3, kin=True))
    H.net([(cx - 4.9, cy - 1.0), (cx - 5.6, cy + 2.5), (cx - 5.0, cy + 5.0)], 1.3, 0.3, muot_n=4)
    H.net([(cx + 4.9, cy - 1.0), (cx + 5.6, cy + 2.5), (cx + 5.0, cy + 5.0)], 1.3, 0.3, muot_n=4)
    H.khoi(muot([(cx + math.cos(a) * 2.3, cy - 6.0 + math.sin(a) * 2.0) for a in [i / 10 * 6.283 for i in range(10)]], 3, kin=True))
    H.phan(net_poly([(cx - 5.3, cy - 1.6), (cx, cy - 2.7), (cx + 5.3, cy - 1.6)], 1.25, muot_n=4), NGHE, vien=0.5)
    # mắt: hai vạch xếch, chấm son giữa trán (hình xăm)
    H.net([(cx - 3.0, cy + 1.0), (cx - 1.0, cy + 1.5)], 0.95, 0.7)
    H.net([(cx + 1.0, cy + 1.5), (cx + 3.0, cy + 1.0)], 0.7, 0.95)
    H.net([(cx - 0.9, cy + 3.8), (cx + 0.9, cy + 3.8)], 0.45)


def _dau_sau(H, cx=0.0, cy=-20.8):
    H.khoi(muot([(cx + math.cos(a) * 5.3, cy + math.sin(a) * 5.1) for a in [i / 12 * 6.283 for i in range(12)]], 4, kin=True))
    H.khoi(muot([(cx + math.cos(a) * 2.4, cy - 5.6 + math.sin(a) * 2.1) for a in [i / 10 * 6.283 for i in range(10)]], 3, kin=True))
    H.phan(net_poly([(cx - 5.4, cy - 1.4), (cx, cy - 0.6), (cx + 5.4, cy - 1.4)], 1.3, muot_n=4), NGHE, vien=0.5)
    # vệt tóc đục trắng
    for dx in (-2.6, 0.0, 2.6):
        H.khac([(cx + dx * 0.6, cy + 1.2), (cx + dx, cy + 3.6)], 0.45, 0.2, het=True)


def _tay(H, pts, rong=2.5, vong_dong=None):
    tp = net_poly(pts, rong, rong * 0.85, muot_n=4)
    H.phan(tp, None)
    H.gach(tp, goc=-0.785, khoang=1.0, day=0.4, tu=0.52)
    e = pts[-1]
    H.phan(muot([(e[0] + math.cos(a) * 1.35, e[1] + math.sin(a) * 1.35) for a in [i / 8 * 6.283 for i in range(8)]], 3, kin=True), None, vien=0.7)
    if vong_dong is not None:
        t = vong_dong
        a, b = pts[-2], pts[-1]
        x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        dx, dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(dx, dy)
        nx, ny = -dy / L * 1.6, dx / L * 1.6
        H.phan(net_poly([(x - nx, y - ny), (x + nx, y + ny)], 1.25), NGHE, vien=0.45)
    # hình xăm xoắn trên bắp tay
    a, b = pts[0], pts[1]
    H.net(xoan((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.9, 1.4, 16), 0.32)


def _giao(H, p0, p1, tua=True):
    H.net([p0, p1], 1.25)
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    tip = (p1[0] + ux * 7.8, p1[1] + uy * 7.8)
    mid = (p1[0] + ux * 2.6, p1[1] + uy * 2.6)
    H.phan([p1, (mid[0] + nx * 2.1, mid[1] + ny * 2.1), tip, (mid[0] - nx * 2.1, mid[1] - ny * 2.1)], NGHE, vien=0.7)
    H.khac([(p1[0] + ux * 0.8, p1[1] + uy * 0.8), (p1[0] + ux * 6.2, p1[1] + uy * 6.2)], 0.5, 0.2)
    if tua:
        b = (p1[0] - ux * 0.6, p1[1] - uy * 0.6)
        H.phan([b, (b[0] + nx * 1.8 - ux * 2.5, b[1] + ny * 1.8 - uy * 2.5), (b[0] - ux * 3.6, b[1] - uy * 3.6),
                (b[0] - nx * 1.8 - ux * 2.5, b[1] - ny * 1.8 - uy * 2.5)], SON, vien=0.5)


def _chan(H, trai=(-2.4, 0), phai=(2.4, 0), goi_trai=None, goi_phai=None):
    for (fx, fy), g in ((trai, goi_trai), (phai, goi_phai)):
        hx = -2.3 if fx < 0 else 2.3
        hip = (hx, -7.8)
        knee = g or ((hip[0] + fx) / 2, (hip[1] + fy) / 2 - 0.5)
        lp = net_poly([hip, knee, (fx, fy - 1.0)], 2.7, 2.1, muot_n=3)
        H.phan(lp, None, vien=0.8)
        H.gach(lp, goc=-0.785, khoang=1.0, day=0.42, tu=0.5)
        H.net([(knee[0] - 1.3, knee[1] + 1.4), (knee[0] + 1.3, knee[1] + 1.4)], 0.5)
        H.khoi(muot([(fx + math.cos(a) * 2.0 + (0.5 if fx > 0 else -0.5), fy - 0.8 + math.sin(a) * 1.05)
                     for a in [i / 8 * 6.283 for i in range(8)]], 3, kin=True))


def _than_truoc(H):
    H.phan([(-5.0, -16.2), (5.0, -16.2), (4.3, -9.0), (-4.3, -9.0)], None)
    H.gach([(-5.0, -16.2), (5.0, -16.2), (4.3, -9.0), (-4.3, -9.0)], goc=-0.785, khoang=1.0, day=0.42, tu=0.5)
    H.net(xoan(-2.0, -12.9, 1.6, 1.6, 22), 0.42)
    H.net(xoan(2.0, -12.9, 1.6, 1.6, 22, chieu=-1), 0.42)
    # khố
    H.phan([(-4.4, -9.4), (4.4, -9.4), (2.7, -3.2), (0, -2.3), (-2.7, -3.2)], SON)
    H.gach([(-4.4, -9.4), (4.4, -9.4), (2.7, -3.2), (0, -2.3), (-2.7, -3.2)], goc=-0.785, khoang=1.0, day=0.4, tu=0.55)
    for i in range(4):
        x = -2.2 + i * 1.45
        H.khac_poly([(x - 0.55, -4.6 + abs(i - 1.5) * 0.25), (x + 0.55, -4.6 + abs(i - 1.5) * 0.25),
                     (x, -5.7 + abs(i - 1.5) * 0.25)], het=True)
    H.net([(-4.8, -9.4), (4.8, -9.4)], 1.5)
    for x in (-2.8, 0, 2.8):
        H.sang([(x - 0.45, -9.4), (x + 0.45, -9.4)], 0.8, mau=NGHE)
    # vòng cổ đồng
    H.phan(net_poly([(-3.6, -16.2), (-1.8, -15.0), (0, -14.6), (1.8, -15.0), (3.6, -16.2)], 1.15, muot_n=4), NGHE, vien=0.45)


def long_quan(tr, cx, cy, k=4.0, tu_the="dung", lat=False, bong=True, vien=0.9):
    """tu_the: dung (nhìn xuống), nem (nhìn xuống, ném giáo), nem_sau (quay lưng, ném lên — trong trận)."""
    T = Bien(cx, cy, k, lat)
    if bong:
        bong_dat(tr, cx, cy, 8.8 * k, 2.8 * k, a=0.32)
    H = Hinh(T, vien=vien)
    if tu_the == "dung":
        _giao(H, (8.6, 1.5), (8.6, -30.5))
        _long_vu(H, [(-138, 11.5), (-114, 13.5), (-90, 15.0), (-66, 13.5), (-42, 11.5)], 0, -25.5)
        _ao_choang(H)
        _chan(H)
        _than_truoc(H)
        _tay(H, [(-5.0, -15.2), (-6.6, -11.8), (-6.9, -8.4)], vong_dong=0.55)
        _tay(H, [(5.0, -15.2), (7.9, -12.6), (8.6, -15.6)], vong_dong=0.45)
        _dau_truoc(H)
    elif tu_the == "nem":
        _giao(H, (-3.5, -14.0), (11.0, -33.5))
        _long_vu(H, [(-150, 11.0), (-126, 13.0), (-102, 14.5), (-78, 13.0), (-56, 11.0)], -0.5, -25.5, uon=0.25)
        _ao_choang(H)
        _chan(H, trai=(-5.4, 0.2), phai=(4.0, -0.2), goi_trai=(-4.9, -4.3), goi_phai=(3.0, -4.0))
        _than_truoc(H)
        _tay(H, [(-5.0, -15.4), (-8.6, -15.2), (-12.0, -16.8)], vong_dong=0.6)
        _tay(H, [(5.0, -15.4), (8.4, -18.6), (6.6, -23.2)], vong_dong=0.55)
        _dau_truoc(H)
    elif tu_the == "nem_sau":
        _chan(H, trai=(-3.4, 0.2), phai=(3.2, -0.6), goi_trai=(-3.3, -4.2), goi_phai=(2.8, -4.4))
        H.phan([(-4.4, -9.6), (4.4, -9.6), (3.6, -5.2), (-3.6, -5.2)], SON)
        _ao_choang(H, sau=True)
        _tay(H, [(-5.2, -15.6), (-8.0, -13.0), (-8.6, -10.0)], vong_dong=0.55)
        _tay(H, [(5.2, -16.0), (8.4, -20.0), (7.2, -24.6)], vong_dong=0.55)
        _giao(H, (4.6, -15.5), (9.4, -33.0))
        _dau_sau(H)
        _long_vu(H, [(-140, 10.5), (-115, 12.5), (-90, 14.0), (-65, 12.5), (-40, 10.5)], 0, -24.0)
    H.in_len(tr)
    return T


def vong_nguoi_choi(tr, cx, cy, k=4.0):
    """Vòng vàng nghệ dưới chân người chơi: nhận ra mình trong 0,2 s ở mọi nền."""
    def f(v):
        v.vong(cx, cy, 10.5 * k, 1.1 * k)
        for i in range(12):
            a = i / 12 * 6.283
            x, y = cx + math.cos(a) * 10.5 * k, cy + math.sin(a) * 10.5 * k * 0.36
    r = 10.5 * k

    def g(v):
        v.elip(cx, cy, r, r * 0.36)
        v.elip(cx, cy, r - 1.5 * k, r * 0.36 - 1.5 * k, 0)
    tr.quang(cx, cy - 10 * k, 22 * k, "#FFF4D0", a=0.45, kieu="cong", mu=1.6)
    tr.mau(g, (cx - r - 8, cy - r, cx + r + 8, cy + r), NGHE, a=1.0, lech=(0, 0))

    def h(v):
        for i in range(4):
            a = i / 4 * 6.2832 + 0.785
            x, y = cx + math.cos(a) * r, cy + math.sin(a) * r * 0.36
            v.poly([(x - 2.2 * k, y), (x, y - 1.2 * k), (x + 2.2 * k, y), (x, y + 1.2 * k)])
    m, x0, y0 = tr.mat_na(h, (cx - r - 30, cy - r, cx + r + 30, cy + r))
    tr.phu(m, x0, y0, NGHE, 1.0)
