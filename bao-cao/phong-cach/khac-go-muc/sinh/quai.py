"""Quái chương 1 (Biển Ngư Tinh) kiểu khắc gỗ. Luật chung cho mọi quái:
  - khối mực + đỏ son là "yêu" (người chơi là chàm + vàng nghệ): phân biệt phe bằng màu nhấn, không cần đọc chi tiết;
  - mỗi loài có MỘT nét hình bóng chữ ký: râu tôm cong vút, càng cua to lệch, chuông sứa sáng, mỏ kiếm dài, vỏ ốc xoắn;
  - mắt luôn là chấm son trong vòng giấy trắng (nhìn thấy hướng quái nhìn);
  - nét đục trắng theo khối (đốt, vảy, vân đá) thay cho tô bóng mịn.
Đơn vị: px logic; gốc (0,0) ở chân/đáy."""
import math

from khac import Bien, net_poly, muot, xoan, cung, sao_poly
from hinh import Hinh, bong_dat, la_long
from mau import MUC, CHAM, SON, NGHE, TRANG, NGHE_NHAT, SON_NHAT, GIAY_TOI


def tron(cx, cy, rx, ry=None, n=14, goc=0.0):
    ry = rx if ry is None else ry
    return [(cx + math.cos(goc + i / n * 6.2832) * rx, cy + math.sin(goc + i / n * 6.2832) * ry) for i in range(n)]


def mat(H, x, y, r=1.6, nhin=(-0.4, 0.2)):
    H.phan(tron(x, y, r), TRANG, vien=0.6)
    H.khoi(tron(x + nhin[0] * r * 0.4, y + nhin[1] * r * 0.4, r * 0.55, n=10))
    H.sang_poly(tron(x + nhin[0] * r * 0.4 - r * 0.18, y + nhin[1] * r * 0.4 - r * 0.18, r * 0.2, n=8))


def mat_son(H, x, y, r=1.6):
    """Mắt yêu: vòng giấy, tròng son, con ngươi mực."""
    H.phan(tron(x, y, r), TRANG, vien=0.55)
    H.phan(tron(x, y, r * 0.66), SON, vien=0.0)
    H.khoi(tron(x - r * 0.1, y, r * 0.3, n=8))


def doc_cong(pts, w0, w1, n=6):
    return net_poly(pts, w0, w1, muot_n=n)


# ---------------------------------------------------------------- Tôm Binh

def tom_binh(tr, cx, cy, k=4.0, lat=False, ngam=False, bong=True):
    T = Bien(cx, cy, k, lat)
    if bong:
        bong_dat(tr, cx, cy, 8 * k, 2.4 * k)
    H = Hinh(T, 0.85)
    # râu dài cong vút ra sau — chữ ký hình bóng
    H.net([(-6.5, -19.5), (-6.0, -27), (0, -31.5), (8, -29.5), (13.5, -22.5), (15, -15)], 0.7, 0.18, muot_n=5)
    H.net([(-6.0, -20.0), (-3.5, -26.0), (3.5, -28.5), (10.0, -26.5), (12.8, -20.0)], 0.6, 0.15, muot_n=5)
    # chân bò
    for (a, b) in [((-0.5, -11), (-4.6, 0.2)), ((1.0, -8.5), (-1.6, 0.4)), ((2.2, -6.0), (1.6, 0.3))]:
        H.net([a, ((a[0] + b[0]) / 2 - 1.2, (a[1] + b[1]) / 2), b], 0.7, 0.45, muot_n=3)
    # đuôi quạt: ba lá son xoè ra sau
    for q in ((9.0, -1.2), (8.0, 1.8), (4.8, 2.8)):
        bl = [(2.6, -2.0), ((2.6 + q[0]) / 2, (-2.0 + q[1]) / 2 - 0.3), q]
        H.phan(net_poly(bl, 0, wfn=lambda t: la_long(t, 2.8)), SON, vien=0.65)
        H.net(bl[:2] + [((bl[1][0] + q[0]) / 2, (bl[1][1] + q[1]) / 2)], 0.35, 0.15)
    # thân đốt (cong như dấu hỏi)
    song = [(2.2, -2.6), (4.8, -6.0), (5.2, -10.0), (3.6, -14.0), (0.6, -16.8), (-3.0, -18.0)]
    than = doc_cong(song, 3.4, 8.2)
    H.phan(than, SON)
    S = muot(song, 6)
    for i in range(1, 6):
        j = int(i / 6 * (len(S) - 1))
        p = S[j]
        q = S[min(len(S) - 1, j + 1)]
        dx, dy = q[0] - p[0], q[1] - p[1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        w = (3.4 + (8.2 - 3.4) * j / (len(S) - 1)) / 2
        H.net([(p[0] + nx * w, p[1] + ny * w), (p[0] - nx * w, p[1] - ny * w)], 0.55)
        # nét đục sáng trên lưng đốt
        H.khac([(p[0] - nx * w * 0.75 + dx / L * 0.6, p[1] - ny * w * 0.75 + dy / L * 0.6),
                (p[0] - nx * w * 0.3 + dx / L * 1.2, p[1] - ny * w * 0.3 + dy / L * 1.2)], 0.55, 0.2, het=True)
    H.gach(than, goc=-0.785, khoang=1.0, day=0.4, tu=0.12, den=0.45)
    # đầu giáp
    dau = tron(-3.4, -18.6, 4.6, 3.4, goc=-0.3)
    H.phan(dau, SON)
    H.khac([(-5.6, -20.2), (-1.4, -21.0)], 0.6, 0.2, het=True)
    # mũi kiếm răng cưa
    H.khoi([(-6.8, -19.6), (-13.2, -22.4), (-11.4, -21.0), (-11.8, -22.4), (-9.8, -20.6), (-10.0, -21.8), (-7.6, -18.2)])
    mat(H, -4.8, -21.8, 1.5)
    # càng giơ
    ang = -0.5 if ngam else 0.2
    sh = (-2.2, -13.2)
    el = (-6.6, -12.0)
    ha = (el[0] - 3.6 * math.cos(ang), el[1] - 3.6 * math.sin(ang) - 1.2)
    H.phan(net_poly([sh, el, ha], 2.0, 1.6, muot_n=3), SON, vien=0.7)
    ux, uy = -math.cos(ang - 0.35), -math.sin(ang - 0.35)
    H.phan([(ha[0] + uy * 1.6, ha[1] - ux * 1.6), (ha[0] + ux * 5.0 + uy * 0.6, ha[1] + uy * 5.0 - ux * 0.6),
            (ha[0] + ux * 3.0, ha[1] + uy * 3.0), (ha[0] + ux * 4.4 - uy * 1.6, ha[1] + uy * 4.4 + ux * 1.6),
            (ha[0] - uy * 1.6, ha[1] + ux * 1.6)], SON, vien=0.7)
    H.in_len(tr)


# ---------------------------------------------------------------- Cua Đá

def cua_da(tr, cx, cy, k=4.0, gio_cang=False, bong=True):
    T = Bien(cx, cy, k)
    if bong:
        bong_dat(tr, cx, cy, 13 * k, 3.2 * k)
    H = Hinh(T, 0.9)
    # chân nhện tua tủa
    for s in (-1, 1):
        for i, (a, b, c) in enumerate([((6, -6), (11.5, -9.5), (13.5, -1)), ((7, -4.5), (12.5, -5), (14.2, 0.6)),
                                       ((6, -3.5), (10, -2), (10.6, 1.2))]):
            H.net([(s * a[0], a[1]), (s * b[0], b[1]), (s * c[0], c[1])], 1.25, 0.4, muot_n=0)
            H.khac([(s * (b[0] - 0.6), b[1] - 0.2), (s * (b[0] + 0.6), b[1] + 0.8)], 0.3, het=True)
    # càng to lệch (trái to)
    for s, big in ((-1, 1.3), (1, 0.95)):
        lift = -5 if gio_cang else 0
        arm = [(s * 6.5, -8.5), (s * 10.5, -12.5 + lift * 0.4), (s * 10.5, -16 + lift)]
        H.phan(net_poly(arm, 2.6, 2.2, muot_n=3), SON, vien=0.75)
        bx, by = s * 10.5, -16.5 + lift
        r = 4.2 * big
        claw = [(bx - 2.6 * big, by + 1.4), (bx - 3.6 * big, by - 3.0 * big), (bx - 1.2 * big, by - r - 1.4),
                (bx + 0.2 * big * s, by - 2.4), (bx + 2.6 * big, by - r - 0.6), (bx + 3.8 * big, by - 2.2 * big),
                (bx + 2.6 * big, by + 1.6)]
        H.phan(muot(claw, 3, kin=True), SON)
        H.gach(muot(claw, 3, kin=True), goc=-0.785, khoang=1.0, day=0.4, tu=0.55)
        H.khac([(bx - 1.8 * big, by - 0.5), (bx - 1.6 * big, by - 3.0 * big)], 0.5, 0.2, het=True)
    # mai đá: khối mực, vân đục hoa văn trống đồng
    mai = muot([(-9.5, -6.0), (-8.6, -10.8), (-4.0, -13.4), (0, -13.8), (4.0, -13.4), (8.6, -10.8), (9.5, -6.0),
                (7.0, -3.0), (0, -2.2), (-7.0, -3.0)], 4, kin=True)
    H.khoi(mai)
    for r in (5.6,):
        H.khac(cung(0, -5.2, r, math.radians(200), math.radians(340), 18), 0.55, het=True)
    for i in range(5):
        a = math.radians(205 + i * 32.5)
        x, y = math.cos(a) * 7.0, -5.0 + math.sin(a) * 6.2
        H.khac(tron(x, y, 1.15, n=10) + [tron(x, y, 1.15, n=10)[0]], 0.45, het=True)
    H.khac([(-6.5, -4.4), (6.5, -4.4)], 0.5, het=True)
    for i in range(7):
        x = -5.4 + i * 1.8
        H.khac_poly([(x - 0.6, -4.0), (x + 0.6, -4.0), (x, -2.9)], het=True)
    # mắt cuống
    for s in (-1, 1):
        H.net([(s * 2.6, -13.2), (s * 3.2, -16.4)], 0.8)
        mat_son(H, s * 3.4, -17.2, 1.5)
    H.in_len(tr)


# ---------------------------------------------------------------- Sứa Lửa

def sua_lua(tr, cx, cy, k=4.0, sang_len=0.0, bong=True, t=0.0, quang=True):
    T = Bien(cx, cy, k)
    if bong:
        bong_dat(tr, cx, cy + 5 * k, 6 * k, 1.8 * k, a=0.18)
    # quầng lửa sau lưng (in sáng)
    if quang:
        tr.quang(cx, cy - 15 * k, 13 * k * (1 + 0.4 * sang_len), NGHE, a=0.55 + 0.3 * sang_len, kieu="nhan", mu=2.2)
    H = Hinh(T, 0.85)
    # xúc tu lượn
    for i, x in enumerate([-5.0, -2.4, 0.2, 2.8, 5.2]):
        pts = [(x, -10.5 + abs(x) * 0.1)]
        for j in range(1, 7):
            yy = -10.5 + j * 2.0
            pts.append((x + math.sin(j * 1.1 + i * 1.7 + t) * 1.3 + x * 0.06 * j, yy))
        H.net(pts, 1.0, 0.25, muot_n=4)
    # chuông
    chuong = muot([(-7.6, -11.0), (-7.2, -15.8), (-4.4, -20.2), (0, -21.4), (4.4, -20.2), (7.2, -15.8), (7.6, -11.0),
                   (5.0, -10.0), (2.5, -11.0), (0, -10.0), (-2.5, -11.0), (-5.0, -10.0)], 4, kin=True)
    H.phan(chuong, NGHE)
    # lõi lửa
    loi = muot([(-3.0, -13.0), (-2.6, -16.4), (-0.6, -19.2), (0.2, -17.0), (1.4, -19.6), (2.8, -16.0), (3.0, -13.0), (0, -12.0)], 3, kin=True)
    H.phan(loi, SON, vien=0.55)
    H.sang_poly(muot([(-1.2, -13.2), (-0.8, -15.6), (0.3, -14.6), (1.0, -16.2), (1.4, -13.4), (0, -12.8)], 2, kin=True), mau=TRANG if sang_len > 0.5 else NGHE_NHAT)
    # sọc chuông mực
    for a in (-0.95, -0.55, 0.55, 0.95):
        H.net([(math.sin(a) * 3.0, -20.4 + abs(a) * 1.2), (math.sin(a) * 7.0, -11.6)], 0.7, 0.35, muot_n=0)
    H.khac(cung(0, -11.8, 8.4, math.radians(205), math.radians(240), 8), 0.6, 0.2, het=True)
    H.in_len(tr)


# ---------------------------------------------------------------- Cá Kiếm

def ca_kiem(tr, cx, cy, k=4.0, lat=False, goc=0.0, bong=True, huc=False):
    T = Bien(cx, cy, k, lat, goc)
    if bong:
        bong_dat(tr, cx, cy + 3 * k, 14 * k, 2.4 * k, a=0.22)
    H = Hinh(T, 0.85)
    # vây lưng buồm (chữ ký)
    buom = [(-6, -9.5), (-4, -18.5), (1, -20.5), (6, -17.0), (9, -10.5)]
    H.phan(muot(buom, 4, kin=True), SON)
    for x in (-3.5, -0.5, 2.5, 5.5):
        H.net([(x, -10.0), (x * 0.8 - 0.6, -18.0 + abs(x - 1) * 0.35)], 0.5, 0.2)
    # đuôi chẻ
    H.khoi([(13.5, -6.0), (19.5, -12.5), (17.6, -6.0), (19.8, 0.5)])
    # thân
    than = muot([(-10.0, -6.0), (-6.0, -10.5), (2.0, -11.0), (9.0, -8.6), (14.0, -6.2), (9.0, -3.4), (2.0, -1.8), (-6.0, -2.2)], 5, kin=True)
    H.phan(than, None)
    lung = muot([(-10.0, -6.2), (-6.0, -10.5), (2.0, -11.0), (9.0, -8.6), (14.0, -6.2), (8.0, -6.0), (2.0, -5.0), (-5.0, -5.4)], 5, kin=True)
    H.khoi(lung)
    for i in range(6):
        x = -4.5 + i * 2.8
        H.khac(cung(x, -6.8, 1.6, math.radians(200), math.radians(340), 8), 0.42, het=True)
    H.gach(than, goc=-0.785, khoang=1.0, day=0.38, tu=0.6)
    # mỏ kiếm
    H.khoi([(-9.6, -7.2), (-25.0, -6.4), (-9.6, -5.0)])
    mat_son(H, -7.0, -6.8, 1.45)
    # vây ngực
    H.phan([(-3.0, -4.0), (1.0, -3.6), (-1.4, 0.4)], SON, vien=0.6)
    if huc:
        for j, y in enumerate((-12, -6, -1)):
            H.net([(17 + j * 2, y), (27 + j * 3, y)], 0.7, 0.15)
    H.in_len(tr)


# ---------------------------------------------------------------- Ốc Mượn Hồn

def oc_muon_hon(tr, cx, cy, k=4.0, lat=False, bong=True):
    T = Bien(cx, cy, k, lat)
    if bong:
        bong_dat(tr, cx, cy, 9 * k, 2.6 * k)
    H = Hinh(T, 0.9)
    # chân + càng thò ra trước
    for (a, b) in [((-4, -4), (-8.6, 0.2)), ((-3, -3), (-6.0, 0.6)), ((-1.4, -2.4), (-3.0, 0.6))]:
        H.net([a, ((a[0] + b[0]) / 2, a[1] - 1.5), b], 1.0, 0.4, muot_n=3)
    H.phan(muot([(-5.0, -6.8), (-9.6, -8.6), (-11.4, -6.8), (-10.0, -5.0), (-11.6, -3.6), (-8.6, -3.2), (-4.6, -3.8)], 3, kin=True), SON)
    H.khac([(-6.0, -5.6), (-9.0, -6.6)], 0.45, 0.2, het=True)
    # cuống mắt
    H.net([(-5.0, -8.0), (-6.4, -12.2)], 0.7)
    H.net([(-3.6, -8.4), (-3.8, -12.8)], 0.7)
    mat_son(H, -6.6, -12.9, 1.25)
    mat_son(H, -3.8, -13.6, 1.25)
    # vỏ xoắn ốc (hoa văn xoắn Đông Sơn)
    vo = muot([(-4.8, -2.0), (-5.6, -8.4), (-2.0, -15.2), (4.0, -17.6), (8.6, -13.0), (9.2, -5.6), (6.0, -1.0), (0, -0.4)], 4, kin=True)
    H.phan(vo, NGHE_NHAT)
    H.net(xoan(2.2, -8.6, 7.0, 2.3, 70, goc=0.4), 1.15)
    H.gach(vo, goc=-0.785, khoang=1.0, day=0.42, tu=0.58)
    for i in range(5):
        a = 0.6 + i * 0.55
        H.khoi(tron(2.2 + math.cos(a) * 7.6, -8.6 + math.sin(a) * 7.6, 0.75, n=8))
    H.in_len(tr)


def oc_con(tr, cx, cy, k=4.0, lat=False, bong=True):
    T = Bien(cx, cy, k, lat)
    if bong:
        bong_dat(tr, cx, cy, 5 * k, 1.6 * k)
    H = Hinh(T, 0.8)
    for (a, b) in [((-2, -2), (-4.6, 0.3)), ((-1, -1.6), (-2.6, 0.4))]:
        H.net([a, b], 0.8, 0.35)
    H.phan(tron(-3.2, -3.2, 1.8, 1.2), SON, vien=0.6)
    H.net([(-2.6, -4.2), (-3.4, -6.6)], 0.5)
    mat_son(H, -3.5, -7.0, 0.95)
    vo = tron(1.0, -4.0, 4.2, 3.8)
    H.phan(vo, NGHE_NHAT)
    H.net(xoan(1.0, -4.2, 3.6, 2.0, 40), 0.8)
    H.in_len(tr)
