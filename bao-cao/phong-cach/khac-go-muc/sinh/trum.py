"""Rồng nước (Hóa Rồng), Thuồng Luồng, Ngư Tinh — các thân "chuỗi đốt" vẽ theo đường cong bất kỳ.
Luật: mỗi đốt có viền mực riêng + vảy đục trắng xếp hướng đuôi, để thân uốn luôn đọc được."""
import math

from khac import Bien, net_poly, muot, xoan, cung, run
from hinh import Hinh, bong_dat, la_long
from quai import tron, mat_son
from mau import MUC, CHAM, SON, NGHE, TRANG, NGHE_NHAT, CHAM_NHAT, SON_NHAT, CHAM_SANG


def _huong(S, i):
    a = S[max(0, i - 1)]
    b = S[min(len(S) - 1, i + 1)]
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy) or 1
    return dx / L, dy / L


def _dau_rong(H, mieng=0.8, mau=CHAM):
    """Đầu rồng nước, toạ độ cục bộ (hướng +x)."""
    # bờm lửa nghệ hất ra sau
    for (tip, base_y) in (((-15, -11), -4.5), ((-17, -4), -1.5), ((-14, 4.5), 2.0), ((-9, -13), -5.0)):
        H.phan(muot([(-2, base_y - 2.2), ((tip[0] - 2) / 2, (base_y + tip[1]) / 2 - 2.5), tip, ((tip[0] - 2) / 2 + 1.5, (base_y + tip[1]) / 2 + 1.5), (-1, base_y + 2.0)], 3, kin=True), NGHE, vien=0.7)
    # sừng
    H.phan(net_poly([(0, -4.6), (-5, -9.5), (-9.5, -10.5)], 2.0, 0.4, muot_n=3), TRANG, vien=0.6)
    # hàm dưới (há)
    o = mieng
    H.phan(muot([(1.5, 2.0), (8, 3.0 + o * 3.0), (13.5, 3.6 + o * 4.6), (13.0, 5.6 + o * 4.6), (7, 6.0 + o * 2.6), (0.5, 5.2)], 3, kin=True), mau)
    # lòng miệng
    H.phan([(3, 1.6), (13.5, -1.0), (13.0, 3.6 + o * 4.4), (6, 3.6 + o * 2)], SON, vien=0.5)
    for i in range(4):
        x = 5.5 + i * 2.0
        H.sang_poly([(x, -0.1 + i * -0.6 + 0.4), (x + 1.0, -0.4 + i * -0.6 + 0.4), (x + 0.5, 1.8 + i * -0.6 + 0.4)])
        H.sang_poly([(x, 4.0 + o * (1.4 + i * 0.6)), (x + 1.0, 4.0 + o * (1.4 + i * 0.6)), (x + 0.5, 2.2 + o * (1.4 + i * 0.6))])
    # sọ + mõm trên cong lên
    H.phan(muot([(-6, -1), (-4.5, -5.6), (1, -6.6), (7, -4.2), (13, -3.6), (16.2, -5.6), (16.8, -3.0), (14.5, -0.6), (8, 0.6), (2, 1.6), (-4, 3.4)], 3, kin=True), mau)
    H.gach(muot([(-6, -1), (-4.5, -5.6), (1, -6.6), (7, -4.2), (13, -3.6), (16.2, -5.6), (16.8, -3.0), (14.5, -0.6), (8, 0.6), (2, 1.6), (-4, 3.4)], 3, kin=True), goc=-0.785, khoang=1.0, day=0.4, tu=0.62)
    H.net(xoan(15.6, -4.6, 1.6, 1.4, 16), 0.45)
    # vảy/nếp trên mõm (đục)
    for x in (4, 7, 10):
        H.khac(cung(x, -2.0, 1.6, math.radians(200), math.radians(320), 6), 0.5, 0.2, het=True)
    mat_son(H, 0.6, -3.0, 2.1)
    # râu dài uốn
    H.net([(13.5, -1.5), (9, 5), (3, 10), (-4, 11), (-9, 8.5)], 0.9, 0.2, muot_n=5)
    H.net([(14, -3.8), (11, -10), (5, -13.5), (-1, -12.5)], 0.8, 0.2, muot_n=5)


def rong_nuoc(tr, duong, k=4.0, mieng=0.8, mau=CHAM_SANG, vay=TRANG, bot=True, to_dau=1.5, day=1.0):
    """duong: các điểm pixel từ đầu tới đuôi. Đầu nhìn theo hướng (duong[0]-duong[1]).
    Thân liền một ống, chia 4 đốt bằng vành mực (khớp 4 đốt của game), bụng vảy nghệ nhạt, vảy lưng đục trắng."""
    S = muot(duong, 10)
    n = len(S)
    H = Hinh(Bien(0, 0, 1.0), 0.95 * k)
    W = lambda t: k * day * (19 * (1 - t) ** 0.5 + 2.5)
    # vây lưng lửa (vẽ trước, thân đè gốc)
    for i in range(5, n - 6, 7):
        t = i / (n - 1)
        ux, uy = _huong(S, i)
        nx, ny = -uy, ux
        w = W(t) / 2
        p = S[i]
        L = k * day * (9 * (1 - t) + 3)
        b0 = (p[0] + nx * w * 0.5 + ux * k * 3.2, p[1] + ny * w * 0.5 + uy * k * 3.2)
        b1 = (p[0] + nx * w * 0.5 - ux * k * 3.2, p[1] + ny * w * 0.5 - uy * k * 3.2)
        tip = (p[0] + nx * (w + L) + ux * L * 1.1, p[1] + ny * (w + L) + uy * L * 1.1)
        mid = ((b1[0] + tip[0]) / 2 + nx * L * 0.15, (b1[1] + tip[1]) / 2 + ny * L * 0.15)
        H.phan(muot([b0, tip, mid, b1], 2, kin=True), NGHE, vien=0.6 * k)
    # chân trước nhỏ có vuốt
    for i, s_ in ((int(n * 0.16), -1), (int(n * 0.5), -1)):
        ux, uy = _huong(S, i)
        nx, ny = -uy, ux
        p = S[i]
        w = W(i / (n - 1)) / 2
        b = (p[0] + nx * w * s_ * 0.6, p[1] + ny * w * s_ * 0.6)
        e = (b[0] + nx * s_ * k * 9 + ux * k * 5, b[1] + ny * s_ * k * 9 + uy * k * 5)
        H.phan(net_poly([b, e], k * 4.2, k * 2.6), mau, vien=0.8 * k)
        for o in (-1, 0, 1):
            H.net([e, (e[0] + nx * s_ * k * 3.2 + ux * k * (o * 2.2 + 1), e[1] + ny * s_ * k * 3.2 + uy * k * (o * 2.2 + 1))], k * 1.2, k * 0.3)
    # vây đuôi
    e = S[-1]
    ux, uy = _huong(S, n - 1)
    nx, ny = -uy, ux
    H.phan(muot([(e[0] - ux * k * 3, e[1] - uy * k * 3), (e[0] + ux * k * 13 + nx * k * 10, e[1] + uy * k * 13 + ny * k * 10),
            (e[0] + ux * k * 6, e[1] + uy * k * 6), (e[0] + ux * k * 13 - nx * k * 10, e[1] + uy * k * 13 - ny * k * 10)], 2, kin=True), NGHE, vien=0.6 * k)
    # thân liền
    poly = net_poly(S, 0, wfn=W)
    H.phan(poly, mau)
    # bụng: dải nghệ nhạt phía -n, vạch ngang
    bel = []
    for i, p in enumerate(S):
        ux, uy = _huong(S, i)
        nx, ny = -uy, ux
        w = W(i / (n - 1)) / 2
        bel.append((p[0] - nx * w * 0.55, p[1] - ny * w * 0.55))
    H.phan(net_poly(bel[2:-3], 0, wfn=lambda t: W(t) * 0.36 * math.sin(math.pi * min(1, t * 1.05 + 0.04)) ** 0.4), NGHE_NHAT, vien=0.45 * k)
    for i in range(3, n - 4, 3):
        ux, uy = _huong(S, i)
        nx, ny = -uy, ux
        w = W(i / (n - 1)) / 2
        p = bel[i]
        H.net([(p[0] - nx * w * 0.32, p[1] - ny * w * 0.32), (p[0] + nx * w * 0.32, p[1] + ny * w * 0.32)], 0.4 * k)
    # vảy lưng: cung đục chồng lớp hướng đuôi
    for i in range(3, n - 3, 3):
        t = i / (n - 1)
        px, py = S[i]
        ux, uy = _huong(S, i)
        nx, ny = -uy, ux
        w = W(t) / 2
        for o in ((-0.0, 0.42, 0.82) if (i // 3) % 2 == 0 else (0.2, 0.62)):
            c = (px + nx * w * o, py + ny * w * o)
            a0 = math.atan2(uy, ux)
            H.khac(cung(c[0], c[1], w * 0.24, a0 + 1.75, a0 + 4.55, 8), k * 0.55, k * 0.3, het=True)
    H.gach(poly, goc=-0.785, khoang=1.0 * k, day=0.42 * k, tu=0.62)
    # vành chia 4 đốt
    for f in (0.24, 0.47, 0.7):
        i = int(f * (n - 1))
        ux, uy = _huong(S, i)
        nx, ny = -uy, ux
        w = W(f) / 2
        p = S[i]
        H.net([(p[0] + nx * w + ux * k, p[1] + ny * w + uy * k), (p[0] - ux * k * 1.6, p[1] - uy * k * 1.6), (p[0] - nx * w + ux * k, p[1] - ny * w + uy * k)], 0.75 * k, 0.75 * k, muot_n=3)
    # đầu
    hx, hy = S[0]
    ux, uy = _huong(S, 0)
    goc = math.atan2(-uy, -ux)
    kd = k * to_dau
    Td = Bien(hx - ux * kd * 2, hy - uy * kd * 2, kd, False, goc)
    if math.cos(goc) < 0:
        Td = Bien(hx - ux * kd * 2, hy - uy * kd * 2, kd, True, goc - math.pi)
    Hd = Hinh(Td, 0.75)
    _dau_rong(Hd, mieng, mau)
    H.in_len(tr)
    Hd.in_len(tr)


def bot_nuoc(tr, cx, cy, r, seed=0, so=7):
    """Bọt sóng tung: cụm cuộn trắng điệp viền mực + giọt."""
    import random
    rnd = random.Random(seed)
    T = Bien(0, 0, 1.0)
    H = Hinh(T, r * 0.07)
    for i in range(so):
        a = rnd.uniform(0, 6.28)
        d = r * rnd.uniform(0.2, 0.9)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d * 0.7
        rr = r * rnd.uniform(0.22, 0.4)
        H.phan(tron(x, y, rr, rr * 0.85, n=12), TRANG)
        H.net(xoan(x + rr * 0.1, y, rr * 0.7, 1.2, 18), r * 0.035)
    for i in range(so * 2):
        a = rnd.uniform(0, 6.28)
        d = r * rnd.uniform(1.0, 1.5)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d * 0.8
        rr = r * rnd.uniform(0.04, 0.09)
        H.phan(tron(x, y, rr, n=8), TRANG, vien=r * 0.035)
    H.in_len(tr, nen_giay=False)


# ---------------------------------------------------------------- Thuồng Luồng

def thuong_luong_dau(tr, cx, cy, k=4.0, ha=0.8, lat=False):
    """Đầu Thuồng Luồng 24x24: thuồng luồng đen bóng, vây lưng son có gai, râu dài, nanh giấy."""
    T = Bien(cx, cy, k, lat)
    H = Hinh(T, 0.9)
    # vây đầu son có gai mực
    fin = [(-6, -6), (-8, -13), (-4, -11.5), (-2.5, -16), (0.5, -12), (3, -15), (4, -9), (2, -5)]
    H.phan(muot(fin, 2, kin=True), SON)
    for x, y in ((-7, -12.5), (-2.5, -15.5), (2.8, -14.5)):
        H.net([(x * 0.4, -6), (x, y)], 0.6, 0.25)
    # hàm dưới
    H.phan(muot([(-3, 2), (6, 3 + ha * 3), (11, 4 + ha * 5), (10, 6.5 + ha * 5), (3, 7 + ha * 2), (-4, 5)], 3, kin=True), MUC)
    H.khoi(muot([(-3, 2), (6, 3 + ha * 3), (11, 4 + ha * 5), (10, 6.5 + ha * 5), (3, 7 + ha * 2), (-4, 5)], 3, kin=True))
    H.phan([(0, 1.2), (11.5, -1.0), (10.5, 4 + ha * 4.6), (4, 3 + ha * 2)], SON, vien=0.5)
    for i in range(4):
        x = 3.5 + i * 2.0
        H.sang_poly([(x, 0.6 - i * 0.4), (x + 1.1, 0.4 - i * 0.4), (x + 0.6, 3.2 - i * 0.2)])
        H.sang_poly([(x, 4.4 + ha * (1.0 + i * 0.7)), (x + 1.1, 4.4 + ha * (1.0 + i * 0.7)), (x + 0.6, 2.0 + ha * (1.0 + i * 0.7))])
    # sọ dẹt dài
    skull = muot([(-9, 0), (-7, -5.5), (0, -7), (7, -4.6), (12.5, -2.8), (13, -0.4), (8, 1.2), (0, 2.2), (-8, 4)], 3, kin=True)
    H.khoi(skull)
    for x in (-3, 0.5, 4, 7.5):
        H.khac(cung(x, -2.2, 1.7, math.radians(200), math.radians(330), 6), 0.5, 0.2, het=True)
    H.khac([(-6, -4.4), (6, -4.0)], 0.4, 0.2, het=True)
    mat_son(H, -1.0, -3.4, 2.2)
    H.phan([(-1.2, -6.4), (2.2, -5.4), (-0.6, -4.8)], SON, vien=0.4)
    # râu
    H.net([(12, -0.8), (13, 5), (9, 11), (2, 13), (-3, 11)], 0.85, 0.15, muot_n=5)
    H.net([(12, -2.4), (16, -7), (14, -12), (9, -14)], 0.75, 0.15, muot_n=5)
    H.in_len(tr)


def thuong_luong(tr, duong, k=4.0, ha=0.8):
    """Thân đốt đen vảy trắng + vây son; đầu ở duong[0] nhìn sang trái-xuống."""
    S = muot(duong, 8)
    n = len(S)
    H = Hinh(Bien(0, 0, 1.0), 0.9 * k)
    W = lambda t: k * (13 * (1 - t) ** 0.6 + 3)
    seg = 10
    for j in range(n - 1, 0, -seg):
        i0 = max(0, j - seg - 2)
        part = S[i0:j + 1]
        if len(part) < 2:
            continue
        t0, t1 = i0 / (n - 1), j / (n - 1)
        ux, uy = _huong(S, (i0 + j) // 2)
        nx, ny = -uy, ux
        p = S[(i0 + j) // 2]
        w = W(t0) / 2
        H.phan([(p[0] + nx * w * 0.6 - ux * k * 3, p[1] + ny * w * 0.6 - uy * k * 3), (p[0] + nx * (w + k * 5) + ux * k * 2, p[1] + ny * (w + k * 5) + uy * k * 2),
                (p[0] + nx * w * 0.6 + ux * k * 3, p[1] + ny * w * 0.6 + uy * k * 3)], SON, vien=0.6 * k)
        poly = net_poly(part, 0, wfn=lambda t, t0=t0, t1=t1: W(t0 + (t1 - t0) * t))
        H.khoi(poly)
        for ii in range(i0 + 2, j, 4):
            tt = ii / (n - 1)
            px, py = S[ii]
            ux, uy = _huong(S, ii)
            nx, ny = -uy, ux
            w = W(tt) / 2
            for o in (-0.4, 0.15):
                c = (px + nx * w * o, py + ny * w * o)
                a0 = math.atan2(uy, ux)
                H.khac(cung(c[0], c[1], w * 0.32, a0 + 1.9, a0 + 4.4, 7), k * 0.5, k * 0.2, het=True)
    H.in_len(tr)
    thuong_luong_dau(tr, S[0][0], S[0][1], k, ha, lat=S[1][0] < S[0][0])


# ---------------------------------------------------------------- Ngư Tinh

def ngu_tinh_dau(tr, cx, cy, k=4.0, ha=1.0, lat=False, sang_mieng=1.0):
    """Đầu Ngư Tinh: cá dữ đen gai lưng son, miệng há đỏ rực lõi nghệ (điểm yếu), mắt vòng đồng."""
    if sang_mieng > 0:
        p = Bien(cx, cy, k, lat)(14, 4)
        tr.quang(p[0], p[1], 34 * k, NGHE, a=0.55 * sang_mieng, kieu="nhan", mu=1.5)
        tr.quang(p[0], p[1], 20 * k, "#FFE6A0", a=0.5 * sang_mieng, kieu="cong", mu=1.4)
    T = Bien(cx, cy, k, lat)
    H = Hinh(T, 0.95)
    # gai lưng (vây son giữa các gai mực)
    spines = [(-22, -30), (-14, -34), (-5, -33), (4, -29), (11, -23)]
    base = [(-26, -12), (-18, -17), (-9, -19), (0, -18), (8, -14), (13, -10)]
    mem = [base[0]] + [s for s in spines] + [base[-1]] + base[::-1][1:-1]
    H.phan(muot(mem, 2, kin=True), SON)
    for b, s in zip(base[1:], spines):
        H.net([(b[0] - 3, b[1] + 2), s], 1.6, 0.3)
    H.gach(muot(mem, 2, kin=True), goc=-0.785, khoang=1.1, day=0.45, tu=0.55)
    # hàm dưới (há)
    lower = [(-6, 10), (8, 12 + ha * 6), (22, 12 + ha * 10), (25, 15 + ha * 11), (12, 21 + ha * 5), (-4, 19)]
    H.khoi(muot(lower, 3, kin=True))
    # lòng miệng đỏ + lõi nghệ
    mouth = muot([(0, 3), (24, -1), (28, 2), (24, 13 + ha * 9), (6, 13 + ha * 4)], 3, kin=True)
    H.phan(mouth, SON, vien=0.7)
    H.phan(muot([(8, 5), (20, 3), (22, 9 + ha * 4), (10, 10 + ha * 2)], 3, kin=True), NGHE, vien=0.0)
    H.sang_poly(muot([(12, 6), (18, 5), (18, 8 + ha * 2), (13, 8.5 + ha)], 3, kin=True))
    # răng trên/dưới
    for i in range(7):
        x = 4 + i * 3.4
        yt = 2.4 - i * 0.45
        H.phan([(x - 1.3, yt), (x + 1.3, yt - 0.2), (x + 0.2, yt + 4.2)], TRANG, vien=0.4)
        yb = 13.5 + ha * (4 + i * 0.85)
        H.phan([(x - 1.3, yb), (x + 1.3, yb), (x + 0.2, yb - 4.0)], TRANG, vien=0.4)
    # sọ
    skull = muot([(-30, 2), (-26, -12), (-12, -19), (4, -18), (18, -10), (28, -3), (27, 1), (14, 3), (0, 4), (-6, 10), (-4, 19), (-18, 18), (-28, 10)], 3, kin=True)
    H.khoi(skull)
    # vảy đục khắp sọ sau (lưới cung so le)
    for row in range(-4, 5):
        for col in range(7):
            x = -29 + col * 4.4 + (2.2 if row % 2 else 0)
            y = row * 3.8 + 1
            if x > -5 or (x + 15) ** 2 / 15 ** 2 + (y - 1) ** 2 / 15 ** 2 > 1.0:
                continue
            H.khac(cung(x, y, 2.2, math.radians(100), math.radians(260), 7), 0.55, 0.3, het=True)
    # môi trên (nét đục sáng theo mép miệng)
    H.khac([(1, 3.2), (10, 1.6), (20, -0.6), (27, -2.6)], 0.8, 0.4, het=True)
    # mang (cung đục), vảy, gân
    for r in (14, 17.5):
        H.khac(cung(-14, 2, r, math.radians(-70), math.radians(80), 14), 0.9, 0.3, het=True)
    for (x, y) in ((-24, -4), (-22, 4), (-26, 11), (-18, 12)):
        H.khac(cung(x, y, 2.6, math.radians(110), math.radians(250), 7), 0.6, 0.25, het=True)
    for i in range(4):
        H.khac([(2 + i * 5, -14 + i * 1.6), (6 + i * 5, -10 + i * 1.3)], 0.55, 0.2, het=True)
    H.khac([(0, 5.5), (-2, 14)], 0.5, 0.2, het=True)
    # mắt vòng đồng
    H.phan(tron(4, -9, 5.4), NGHE, vien=0.8)
    H.phan(tron(4, -9, 3.8), TRANG, vien=0.5)
    H.phan(tron(4.6, -9, 2.6), SON, vien=0.0)
    H.khoi(tron(5.0, -9, 1.3))
    H.sang_poly(tron(3.2, -10.2, 0.6, n=8))
    # râu cá
    H.net([(26, 0), (31, 6), (30, 13), (26, 17)], 0.9, 0.2, muot_n=4)
    H.net([(24, 16 + ha * 9), (27, 24 + ha * 8), (22, 30 + ha * 6)], 0.8, 0.2, muot_n=4)
    H.in_len(tr)


def ngu_tinh_than(tr, duong, k=4.0, chan=True):
    """Thân rết cá: đốt tròn đen gai son, chân rết hai bên, đuôi chẻ. duong: từ cổ tới đuôi."""
    S = muot(duong, 6)
    n = len(S)
    pos = []
    acc = 0
    step = 14 * k
    pos.append(0)
    for i in range(1, n):
        acc += math.hypot(S[i][0] - S[i - 1][0], S[i][1] - S[i - 1][1])
        if acc >= step:
            pos.append(i)
            acc = 0
    H = Hinh(Bien(0, 0, 1.0), 0.95 * k)
    # đuôi
    e = S[-1]
    ux, uy = _huong(S, n - 1)
    nx, ny = -uy, ux
    H.khoi([(e[0] - ux * 6 * k, e[1] - uy * 6 * k), (e[0] + ux * 16 * k + nx * 14 * k, e[1] + uy * 16 * k + ny * 14 * k),
            (e[0] + ux * 8 * k, e[1] + uy * 8 * k), (e[0] + ux * 16 * k - nx * 14 * k, e[1] + uy * 16 * k - ny * 14 * k)])
    H.khac([(e[0], e[1]), (e[0] + ux * 13 * k + nx * 10 * k, e[1] + uy * 13 * k + ny * 10 * k)], 0.5 * k, 0.2 * k, het=True)
    H.khac([(e[0], e[1]), (e[0] + ux * 13 * k - nx * 10 * k, e[1] + uy * 13 * k - ny * 10 * k)], 0.5 * k, 0.2 * k, het=True)
    for idx, i in enumerate(pos[::-1]):
        t = i / (n - 1)
        r = k * (15 * (1 - t * 0.5))
        x, y = S[i]
        ux, uy = _huong(S, i)
        nx, ny = -uy, ux
        if chan:
            for s in (1, -1):
                for o in (-0.35, 0.35):
                    b = (x + nx * r * 0.8 * s + ux * r * o, y + ny * r * 0.8 * s + uy * r * o)
                    m = (b[0] + nx * r * 0.7 * s - ux * r * 0.2, b[1] + ny * r * 0.7 * s - uy * r * 0.2)
                    q = (m[0] + nx * r * 0.2 * s - ux * r * 0.55, m[1] + ny * r * 0.2 * s - uy * r * 0.55)
                    H.net([b, m, q], 1.3 * k, 0.4 * k)
        # gai son
        H.phan([(x + nx * r * 0.7 - ux * r * 0.4, y + ny * r * 0.7 - uy * r * 0.4), (x + nx * r * 1.6 - ux * r * 0.2, y + ny * r * 1.6 - uy * r * 0.2),
                (x + nx * r * 0.7 + ux * r * 0.5, y + ny * r * 0.7 + uy * r * 0.5)], SON, vien=0.6 * k)
        disc = tron(x, y, r, r * 0.92, n=18, goc=math.atan2(uy, ux))
        H.khoi(disc)
        a0 = math.atan2(uy, ux)
        H.khac(cung(x, y, r * 0.8, math.radians(170), math.radians(285), 12), 1.1 * k, 0.4 * k, het=True)
        for rr in (0.55, 0.28):
            H.khac(cung(x, y, r * rr, a0 + 1.7, a0 + 4.6, 10), 0.6 * k, 0.25 * k, het=True)
        H.khac([(x + nx * r * 0.85 - ux * r * 0.3, y + ny * r * 0.85 - uy * r * 0.3), (x + nx * r * 0.5 - ux * r * 0.75, y + ny * r * 0.5 - uy * r * 0.75)], 0.6 * k, 0.2 * k, het=True)
    H.in_len(tr)
