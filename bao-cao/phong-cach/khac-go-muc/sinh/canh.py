"""Đạo cụ và nền chương 1 kiểu khắc gỗ: biển chàm đục sóng, bọt điệp, cát vân gỗ, ghềnh đá mực,
thuyền Đông Sơn đắm, lưới chài cọc tre, san hô, cột chim Lạc, cửa mặt trống, lò lửa."""
import math
import random

from khac import Bien, net_poly, muot, xoan, cung, sao_poly, khoi_tron, run, vong_tiep_tuyen, rang_cua
from hinh import Hinh, bong_dat, la_long
from mau import MUC, CHAM, SON, NGHE, TRANG, NGHE_NHAT, CHAM_NHAT, GIAY_TOI, SON_NHAT


def tron(cx, cy, rx, ry=None, n=16, goc=0.0):
    ry = rx if ry is None else ry
    return [(cx + math.cos(goc + i / n * 6.2832) * rx, cy + math.sin(goc + i / n * 6.2832) * ry) for i in range(n)]


# ---------------------------------------------------------------- biển

def bien(tr, bo, khoet=(), seed=3, dam_tren=True, song_buoc=(64, 30), toi_y=None):
    """bo: đa giác vùng biển (pixel). khoet: các đa giác cắt khỏi bản chàm (đảo đá, bậc đá...)."""
    rnd = random.Random(seed)
    bb = (0, 0, tr.w, tr.h)

    def f(v):
        v.poly(bo)
        for k in khoet:
            v.poly(k, 0)
        # đục sóng vảy: hàng cung lệch nhau (sóng nước trên trống đồng / tranh khắc)
        sx, sy = song_buoc
        y = -sy
        row = 0
        while y < tr.h + sy:
            x = -sx + (sx / 2 if row % 2 else 0) + rnd.uniform(-6, 6)
            while x < tr.w + sx:
                r = sx * 0.55
                pts = cung(x, y + r * 0.65, r, math.radians(205), math.radians(335), 12)
                v.net(pts, 2.2, 1.2, muot_n=0, v=0)
                if rnd.random() < 0.16:
                    v.net(xoan(x + r * 0.4, y + 2, r * 0.38, 1.5, 22), 2.0, v=0)
                x += sx
            y += sy
            row += 1
    tr.mau(f, bb, CHAM, a=0.93, lech=(0, 0), van=0.28)
    # bản mực: gạch ngang dày dần lên phía xa (chiều sâu)
    ytop = min(p[1] for p in bo)
    ybot = toi_y or max(p[1] for p in bo)

    def g(v):
        y = ytop
        while y < ybot:
            t = (y - ytop) / max(1, (ybot - ytop))
            if rnd.random() < 0.9 - t * 0.9:
                x0 = rnd.uniform(-40, tr.w)
                L = rnd.uniform(60, 260) * (1.2 - t)
                v.net([(x0, y), (x0 + L / 2, y + rnd.uniform(-2, 2)), (x0 + L, y)], 0, wfn=lambda s: 2.6 * (1 - t * 0.7) * math.sin(math.pi * s) ** 0.6)
            y += 9 + t * 10

    def clip(v):
        v.poly(bo)
        for k in khoet:
            v.poly(k, 0)
    m1, x0, y0 = tr.mat_na(g, bb)
    m2, _, _ = tr.mat_na(clip, bb)
    tr.nhan(m1 * m2, x0, y0, MUC, 0.75, mep=0.3, lo=0.4)


def bot_bo(tr, duong, seed=5, day=26):
    """Dải bọt điệp dọc mép nước: viền vỏ sò trắng + mép mực + xoắn bọt."""
    rnd = random.Random(seed)
    P = muot(duong, 8)
    # dải cát ướt dưới mép nước
    def uot(v):
        L = net_poly(P, day * 2.6, day * 2.6)
        v.poly(L)
    tr.mau(uot, (0, 0, tr.w, tr.h), GIAY_TOI, a=0.55, lech=(0, 0), van=0.3)

    def trang(v):
        pts = []
        for i, p in enumerate(P):
            pts.append(p)
        v.net(pts, day * 0.9, day * 0.9)
    m, x0, y0 = tr.mat_na(trang, (0, 0, tr.w, tr.h))
    tr.phu(m, x0, y0, TRANG, 0.92, mep=0.5)

    def muc(v):
        # mép sóng vỏ sò: chuỗi cung nhỏ phía dưới
        step = 30
        acc = 0
        for i in range(1, len(P)):
            a, b = P[i - 1], P[i]
            seg = math.hypot(b[0] - a[0], b[1] - a[1])
            acc += seg
            if acc > step:
                acc = 0
                dx, dy = (b[0] - a[0]) / seg, (b[1] - a[1]) / seg
                nx, ny = -dy, dx
                cx, cy = b[0] + nx * day * 0.45, b[1] + ny * day * 0.45
                arc = [(cx + dx * step * 0.5 * math.cos(t) + nx * step * 0.32 * math.sin(t),
                        cy + dy * step * 0.5 * math.cos(t) + ny * step * 0.32 * math.sin(t)) for t in [j / 10 * math.pi for j in range(11)]]
                v.net(arc, 3.2, 3.2)
        # đường mép trên
        top = [(p[0], p[1]) for p in P]
        v.net(run([(p[0], p[1] - day * 0.46) for p in P][::3], 1.2, 7, seed, kin=False), 3.6, 2.4)
        # gợn cát ướt
        for i in range(0, len(P) - 6, 9):
            p = P[i]
            q = P[i + 6]
            off = day * rnd.uniform(1.05, 1.9)
            v.net([(p[0], p[1] + off), ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 + off + 3), (q[0], q[1] + off)], 0, wfn=lambda t: 2.4 * math.sin(math.pi * t))
    tr.muc(muc, (0, 0, tr.w, tr.h), a=0.95)


# ---------------------------------------------------------------- cát

def cat(tr, vung, seed=7):
    rnd = random.Random(seed)

    def f(v):
        v.poly(vung)
    tr.mau(f, (0, 0, tr.w, tr.h), NGHE_NHAT, a=0.55, lech=(0, 0), van=0.35)

    def cham(v):
        xs = [p[0] for p in vung]
        ys = [p[1] for p in vung]
        for _ in range(int((max(xs) - min(xs)) * (max(ys) - min(ys)) / 1100)):
            x, y = rnd.uniform(min(xs), max(xs)), rnd.uniform(min(ys), max(ys))
            r = rnd.choice([1.1, 1.3, 1.6, 2.2])
            v.tron(x, y, r)
        # gợn cát gió (nét cong mảnh)
        for _ in range(int((max(xs) - min(xs)) * (max(ys) - min(ys)) / 26000)):
            x, y = rnd.uniform(min(xs), max(xs)), rnd.uniform(min(ys), max(ys))
            L = rnd.uniform(40, 110)
            v.net([(x, y), (x + L * 0.5, y - 6), (x + L, y)], 0, wfn=lambda t: 2.4 * math.sin(math.pi * t) ** 0.7, muot_n=4)

    def clip(v):
        v.poly(vung)
    m1, x0, y0 = tr.mat_na(cham, (0, 0, tr.w, tr.h))
    m2, _, _ = tr.mat_na(clip, (0, 0, tr.w, tr.h))
    tr.nhan(m1 * m2, x0, y0, MUC, 0.42, mep=0.2, lo=0.3)


# ---------------------------------------------------------------- ghềnh đá

def da(tr, pts, seed=0, k=4.0, rong_bong=1.0, cao=34, lat_da=False, mat_tren=None):
    """Ghềnh đá nhìn 3/4 từ trên: mặt trên giấy sáng (gạch thưa phía tối), mặt trước khối mực đục vân dọc,
    bóng gạch đổ xuống dưới phải. cao = chiều cao mặt trước (px)."""
    rnd = random.Random(seed)
    P = run(muot(pts, 4, kin=True), 2.2, 7, seed)
    xs = [p[0] for p in P]
    ys = [p[1] for p in P]
    cx, cy = sum(xs) / len(xs), sum(ys) / len(ys)
    sh = [(x + 18 * rong_bong, y + cao + 12 * rong_bong) for x, y in P]
    tr.gach(lambda v: v.poly(sh), bbox_pad(sh, 6), goc=-0.785, khoang=7, day=2.6, a=0.7, seed=seed)
    bb = (min(xs) - 10, min(ys) - 10, max(xs) + 10, max(ys) + cao + 14)
    # đáy mép dưới mặt trên (để đục vân mặt trước)
    bins = {}
    for x, y in P:
        b = int(x // 9)
        bins[b] = max(bins.get(b, -1e9), y)

    def f(v):
        t = 0
        while t <= cao:
            v.poly([(x, y + t) for x, y in P])
            t += 2
        v.poly(P, 0)
        # vân dọc mặt trước (nét đục trắng thuôn)
        for b, yb in sorted(bins.items()):
            if rnd.random() < 0.55:
                x = b * 9 + 4.5 + rnd.uniform(-2, 2)
                L = cao * rnd.uniform(0.35, 0.85)
                v.net([(x, yb + 5), (x + rnd.uniform(-2, 2), yb + 5 + L)], 0, wfn=lambda s: 3.0 * (1 - s) ** 0.7, v=0)
        # mép mặt trên
        v.duong(P + [P[0]], 3.4)
        # vết nứt trên mặt trên
        for _ in range(3 + len(P) // 40):
            i = rnd.randrange(len(P))
            p = P[i]
            q = (p[0] + (cx - p[0]) * rnd.uniform(0.3, 0.55), p[1] + (cy - p[1]) * rnd.uniform(0.3, 0.55))
            v.net([p, ((p[0] + q[0]) / 2 + rnd.uniform(-6, 6), (p[1] + q[1]) / 2 + rnd.uniform(-6, 6)), q], 0,
                  wfn=lambda s: 3.0 * (1 - s) ** 0.8)
    m, x0, y0 = tr.mat_na(f, bb)
    tr.nhan(m, x0, y0, MUC, 1.0, mep=0.35, lo=0.5)
    if mat_tren:
        mt, x1_, y1_ = tr.mat_na(lambda v: v.poly(P), bb)
        tr.nhan(mt, x1_, y1_, mat_tren, 0.5, van=0.4)
    if lat_da:
        def lat(v):
            y = min(ys) + 30
            row = 0
            while y < max(ys) - 10:
                v.net([(min(xs) - 10, y + rnd.uniform(-3, 3)), (max(xs) + 10, y + rnd.uniform(-3, 3))], 2.4, 2.4)
                x = min(xs) + (40 if row % 2 else 0) + rnd.uniform(0, 30)
                while x < max(xs):
                    v.net([(x, y), (x + rnd.uniform(-4, 4), y + 34)], 2.2, 2.2)
                    x += rnd.uniform(60, 95)
                y += 34
                row += 1
        ml, _, _ = tr.mat_na(lat, bb)
        mp, _, _ = tr.mat_na(lambda v: v.poly([(cx + (x - cx) * 0.96, cy + (y - cy) * 0.96) for x, y in P]), bb)
        tr.nhan(ml * mp, x0, y0, MUC, 0.8, mep=0.3, lo=0.4)
    # gạch bóng nửa dưới-phải mặt trên
    w_, h_ = max(xs) - min(xs), max(ys) - min(ys)

    def bong_mat(v):
        v.poly([(cx + (x - cx) * 0.94, cy + (y - cy) * 0.94) for x, y in P])
        v.poly([(x - w_ * 0.22, y - h_ * 0.3) for x, y in P], 0)
    tr.gach(bong_mat, bb, goc=-0.785, khoang=8, day=2.2, a=0.8, seed=seed + 1)


def vach_da(tr, pts, ben="trai", seed=0, rong_tuong=78):
    """Vách đá mép phòng: cao nguyên mực ở rìa ngoài, vách đứng đục vân ngang ở rìa trong."""
    rnd = random.Random(seed)
    P = run(muot(pts, 4, kin=True), 2.5, 7, seed)
    s = -1 if ben == "trai" else 1
    top = [(x + s * rong_tuong, y - 10) for x, y in P]
    sh = [(x - s * 22, y + 16) for x, y in P]
    tr.gach(lambda v: v.poly(sh), bbox_pad(sh, 6), goc=-0.785, khoang=7, day=2.6, a=0.6, seed=seed)
    bb = bbox_pad(P, 60)

    def f(v):
        v.poly(P)
        v.poly(top, 0)
        v.duong([p for p in top], 3.4)
        # vân ngang vách
        for x, y in P[::3]:
            if rnd.random() < 0.7:
                L = rong_tuong * rnd.uniform(0.4, 0.9)
                v.net([(x + s * 4, y), (x + s * (4 + L), y + rnd.uniform(-4, 6))], 0, wfn=lambda t: 3.0 * (1 - t) ** 0.7, v=0)
    m, x0, y0 = tr.mat_na(f, bb)
    clip, _, _ = tr.mat_na(lambda v: v.poly(P), bb)
    tr.nhan(m * clip, x0, y0, MUC, 1.0, mep=0.35, lo=0.5)
    # mặt cao nguyên: giấy ố + gạch thưa + bụi cỏ mực
    def g(v):
        v.poly(top)
    mt, _, _ = tr.mat_na(g, bb)
    tr.nhan(mt * clip, x0, y0, GIAY_TOI, 0.8, van=0.5)
    tr.gach(lambda v: v.poly(top), bb, goc=-0.785, khoang=9, day=2.0, a=0.55, seed=seed + 3)

    def co(v):
        ys = [p[1] for p in top]
        for _ in range(int((max(ys) - min(ys)) / 70)):
            i = rnd.randrange(len(top))
            x, y = top[i]
            x += s * rnd.uniform(14, 40)
            for j in range(5):
                a = -math.pi / 2 + (j - 2) * 0.35
                v.net([(x, y), (x + math.cos(a) * 16, y + math.sin(a) * 16)], 3.0, 0.5)
    mc, _, _ = tr.mat_na(co, bb)
    tr.nhan(mc * clip, x0, y0, MUC, 0.95)


def bbox_pad(P, pad):
    xs = [p[0] for p in P]
    ys = [p[1] for p in P]
    return (min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad)


# ---------------------------------------------------------------- thuyền Đông Sơn đắm

def thuyen_dam(tr, cx, cy, k=4.0, goc=-0.12, lat=False):
    T = Bien(cx, cy, k, lat, goc)
    # bóng
    sh = T.ds([(-40, 2), (40, 2), (34, 9), (-34, 9)])
    tr.gach(lambda v: v.poly(muot(sh, 4, kin=True)), bbox_pad(sh, 10), goc=-0.785, khoang=7, day=2.4, a=0.7)
    H = Hinh(T, 0.9)
    # buồm rách son vắt ngang
    H.phan([(-6, -12), (14, -22), (20, -10), (12, -7), (16, -2), (2, -4), (-4, -1)], SON)
    H.gach([(-6, -12), (14, -22), (20, -10), (12, -7), (16, -2), (2, -4), (-4, -1)], goc=-0.785, khoang=1.1, day=0.42, tu=0.5)
    H.net([(-6, -12), (18, -27)], 1.2)  # cột buồm gãy
    # thân thuyền cong hình lưỡi liềm
    hull = muot([(-44, -15), (-36, -5), (-20, 1), (0, 3), (20, 1), (36, -5), (42, -14), (36, -9), (20, -6), (0, -5), (-20, -6), (-36, -9)], 5, kin=True)
    H.khoi(hull)
    # dải trang trí răng cưa + vòng tròn (đục trắng)
    band = [(-34, -6.5), (-20, -2.6), (0, -1.6), (20, -2.6), (34, -6.5)]
    H.khac(band, 0.6, het=True)
    S = muot(band, 6)
    for i in range(2, len(S) - 2, 3):
        x, y = S[i]
        H.khac_poly([(x - 1.3, y + 0.6), (x + 1.3, y + 0.6), (x, y + 2.2)], het=True)
    for x in (-24, -12, 0, 12, 24):
        y = -0.6 + abs(x) * 0.05
        H.khac(tron(x, y - 3.6, 0.9, n=10) + [tron(x, y - 3.6, 0.9, n=10)[0]], 0.35, het=True)
    # chỗ vỡ: sườn thuyền lộ
    H.khac_poly([(4, -4.8), (12, -5.6), (10, 1.8), (6, 2.2)], het=True)
    for x in (5.5, 8.0, 10.5):
        H.net([(x, -5.6), (x - 0.6, 2.4)], 0.8)
    # mũi: đầu chim Lạc mỏ dài
    H.net([(-44, -15), (-48, -21), (-46, -25)], 2.6, 1.8, muot_n=3)
    H.khoi(tron(-46.5, -25.5, 2.4))
    H.khoi([(-48.5, -26.0), (-58, -23.5), (-48.4, -24.2)])
    H.phan(tron(-46.2, -26.0, 0.8, n=8), TRANG, vien=0.3)
    # đuôi: lông đuôi chim
    for a in (-60, -40, -20):
        r = math.radians(a)
        H.net([(42, -14), (42 + math.cos(r) * 9, -14 + math.sin(r) * 9)], 1.8, 0.4)
    H.in_len(tr)


# ---------------------------------------------------------------- lưới chài & cọc tre

def coc_tre(H, x, y0, y1, nghieng=0.0, rong=1.6):
    H.net([(x, y0), (x + nghieng, y1)], rong, rong * 0.85)
    n = int(abs(y1 - y0) / 5)
    for i in range(1, n):
        t = i / n
        xx = x + nghieng * t
        yy = y0 + (y1 - y0) * t
        H.khac([(xx - rong * 0.5, yy), (xx + rong * 0.5, yy)], 0.35, het=True)
    H.khac([(x + 0.3, y0 - 0.5), (x + nghieng * 0.9 + 0.3, y1 + 2)], 0.3, het=True)


def luoi_chai(tr, cx, cy, k=4.0, lat=False):
    """Ba cọc tre, lưới võng giữa, phao nghệ. cy là chân cọc giữa."""
    T = Bien(cx, cy, k, lat)
    poles = [(-26, 2, -24), (0, 0, -30), (24, 3, -22)]
    for (x, yb, h) in poles:
        sh = T.ds([(x - 1, yb), (x + 1, yb), (x + 12, yb + 8), (x + 10, yb + 9)])
        tr.gach(lambda v, sh=sh: v.poly(sh), bbox_pad(sh, 6), goc=-0.785, khoang=6, day=2.0, a=0.6)
    bong_dat(tr, *T(0, 6), 30 * k, 4 * k, a=0.18)
    H = Hinh(T, 0.8)
    # lưới: dây trên võng, mắt lưới chéo
    tops = [(x + 0.4, yb + h + 3) for (x, yb, h) in poles]
    for (a, b) in ((tops[0], tops[1]), (tops[1], tops[2])):
        sag = 6
        pts = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + sag * math.sin(math.pi * t)) for t in [i / 12 for i in range(13)]]
        H.net(pts, 0.7)
        bot = [(p[0], p[1] + 12 + 3 * math.sin(math.pi * i / 12)) for i, p in enumerate(pts)]
        H.net(bot, 0.5)
        for i in range(0, 13, 1):
            p, q = pts[i], bot[min(12, i + 2)]
            H.net([p, q], 0.32)
            p2, q2 = pts[i], bot[max(0, i - 2)]
            H.net([p2, q2], 0.32)
        for i in (3, 6, 9):
            H.phan(tron(pts[i][0], pts[i][1] + 0.4, 1.4, n=10), NGHE, vien=0.45)
    for (x, yb, h) in poles:
        coc_tre(H, x, yb, yb + h, nghieng=0.6, rong=1.8)
    H.in_len(tr)


# ---------------------------------------------------------------- san hô

def san_ho(tr, cx, cy, k=4.0, seed=0, mau=SON_NHAT):
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.7)

    def nhanh(x, y, a, L, w, d):
        x2, y2 = x + math.cos(a) * L, y + math.sin(a) * L
        H.net([(x, y), ((x + x2) / 2 + rnd.uniform(-1, 1), (y + y2) / 2), (x2, y2)], w, w * 0.7)
        if d > 0:
            for da_ in (-0.55, 0.5):
                nhanh(x2, y2, a + da_ + rnd.uniform(-0.15, 0.15), L * 0.7, w * 0.75, d - 1)
        else:
            H.phan(tron(x2, y2, w * 1.25, n=8), NGHE if rnd.random() < 0.6 else TRANG, vien=0.45)
    for a in (-2.2, -1.75, -1.35, -0.95):
        nhanh(0, 0, a + rnd.uniform(-0.1, 0.1), 5.5, 2.6, 2)
    H.khoi(tron(0, 0.5, 4.5, 1.8))
    H.in_len(tr)


# ---------------------------------------------------------------- cột chim Lạc & cửa mặt trống

def chim_lac(H, x, y, s=1.0, lat=False):
    d = -1 if lat else 1
    body = [(x - 4 * s * d, y), (x + 3 * s * d, y - 2.2 * s), (x + 6 * s * d, y - 1 * s), (x + 3 * s * d, y + 1.6 * s)]
    H.khoi(muot(body, 3, kin=True))
    H.net([(x + 5 * s * d, y - 1.6 * s), (x + 7 * s * d, y - 4.2 * s), (x + 8.5 * s * d, y - 4.5 * s)], 1.6 * s, 1.0 * s)
    H.khoi([(x + 8.2 * s * d, y - 5.2 * s), (x + 17 * s * d, y - 3.0 * s), (x + 8.4 * s * d, y - 3.8 * s)])
    H.net([(x + 7.6 * s * d, y - 6.0 * s), (x + 4.6 * s * d, y - 9.5 * s)], 0.8 * s, 0.2 * s)
    for a in (150, 170, 190):
        r = math.radians(a)
        H.net([(x - 3.5 * s * d, y), (x - 3.5 * s * d + math.cos(r) * 7 * s * d, y + math.sin(r) * 7 * s)], 1.3 * s, 0.3 * s)
    H.net([(x, y - 1), (x - 2 * s * d, y - 7 * s), (x - 6 * s * d, y - 9 * s)], 1.4 * s, 0.4 * s, muot_n=3)
    H.khac([(x + 1 * s * d, y - 0.4 * s), (x - 2.4 * s * d, y + 0.2 * s)], 0.35 * s, het=True)


def cot_chim(tr, cx, cy, k=4.0, lat=False, cao=34):
    """Cột gỗ khắc hoa văn, chim Lạc trên đỉnh. cy = chân cột."""
    T = Bien(cx, cy, k, lat)
    sh = T.ds([(-3, 0), (3, 0), (16, 10), (11, 11)])
    tr.gach(lambda v: v.poly(sh), bbox_pad(sh, 6), goc=-0.785, khoang=6, day=2.2, a=0.7)
    H = Hinh(T, 0.85)
    H.khoi([(-3.2, 0), (3.2, 0), (2.6, -cao), (-2.6, -cao)])
    for i in range(int(cao / 6)):
        y = -3 - i * 6
        H.khac([(-2.4, y), (2.4, y)], 0.45, het=True)
        H.khac_poly([(-1.6, y - 1), (1.6, y - 1), (0, y - 4.2)], het=True)
    H.phan([(-4.6, -cao), (4.6, -cao), (3.6, -cao - 2.6), (-3.6, -cao - 2.6)], NGHE, vien=0.6)
    chim_lac(H, 0, -cao - 4.0, 1.25, lat)
    H.in_len(tr)


def mat_trong(tr, cx, cy, r, sang=0.4, n_canh=14, rong=1.0):
    """Mặt trống đồng (cửa phòng / biểu tượng): sao 14 cánh, vòng tiếp tuyến, răng cưa, chim Lạc bay vòng."""
    tr.quang(cx, cy, r * 1.9, NGHE, a=0.35 + 0.4 * sang, kieu="nhan", mu=2.0)

    def m(v):
        v.tron(cx, cy, r)
    tr.mau(m, (cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6), NGHE, a=0.95, lech=(2, 1))

    def f(v):
        v.vong(cx, cy, r, r * 0.07)
        v.vong(cx, cy, r * 0.86, r * 0.025)
        v.vong(cx, cy, r * 0.62, r * 0.025)
        v.vong(cx, cy, r * 0.42, r * 0.025)
        # răng cưa vòng ngoài
        for i in range(48):
            a = i / 48 * 6.2832
            a2 = (i + 0.5) / 48 * 6.2832
            a3 = (i + 1) / 48 * 6.2832
            v.poly([(cx + math.cos(a) * r * 0.86, cy + math.sin(a) * r * 0.86),
                    (cx + math.cos(a2) * r * 0.93, cy + math.sin(a2) * r * 0.93),
                    (cx + math.cos(a3) * r * 0.86, cy + math.sin(a3) * r * 0.86)])
        # vòng tiếp tuyến giữa
        vong_tiep_tuyen(v, cx, cy, r * 0.52, 16, r * 0.075, r * 0.02)
        # sao giữa
        v.poly(sao_poly(cx, cy, n_canh, r * 0.4, r * 0.13))
        v.tron(cx, cy, r * 0.12, 0)
        v.tron(cx, cy, r * 0.06)
        # chim Lạc giữa vòng 0.62-0.86: vạch đơn giản
        for i in range(6):
            a = i / 6 * 6.2832 + 0.3
            x, y = cx + math.cos(a) * r * 0.74, cy + math.sin(a) * r * 0.74
            ta = a + math.pi / 2
            v.net([(x - math.cos(ta) * r * 0.09, y - math.sin(ta) * r * 0.09), (x + math.cos(ta) * r * 0.09, y + math.sin(ta) * r * 0.09)],
                  r * 0.035, r * 0.01)
            v.net([(x + math.cos(ta) * r * 0.06, y + math.sin(ta) * r * 0.06), (x + math.cos(ta) * r * 0.14 + math.cos(a) * r * 0.02, y + math.sin(ta) * r * 0.14 + math.sin(a) * r * 0.02)],
                  r * 0.015, r * 0.005)
    tr.muc(f, (cx - r - 4, cy - r - 4, cx + r + 4, cy + r + 4), a=1.0, lo=0.35)


# ---------------------------------------------------------------- lửa

def ngon_lua(tr, cx, cy, k=4.0, cao=1.0, seed=0, quang=True):
    rnd = random.Random(seed)
    if quang:
        tr.quang(cx, cy - 4 * k, 34 * k * cao, NGHE, a=0.5, kieu="nhan", mu=1.4)
        tr.quang(cx, cy - 4 * k, 14 * k * cao, "#FFF3C4", a=0.5, kieu="cong", mu=1.5)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.7)
    s = cao
    outer = [(-5 * s, 0), (-6 * s, -5 * s), (-3 * s, -9 * s), (-3.6 * s, -13 * s), (-0.6 * s, -10 * s), (0.4 * s, -17 * s),
             (2.8 * s, -10.5 * s), (4.6 * s, -13 * s), (5.6 * s, -6 * s), (5 * s, 0)]
    H.phan(muot(outer, 3, kin=True), SON)
    inner = [(-3 * s, 0), (-3.4 * s, -4 * s), (-1.2 * s, -7 * s), (0.4 * s, -11 * s), (1.8 * s, -6.5 * s), (3.4 * s, -4.4 * s), (3 * s, 0)]
    H.phan(muot(inner, 3, kin=True), NGHE, vien=0.5)
    H.sang_poly(muot([(-1.4 * s, -0.5), (-1.2 * s, -3.4 * s), (0.3 * s, -5.6 * s), (1.4 * s, -3 * s), (1.4 * s, -0.5)], 3, kin=True))
    # khói xoắn
    H.net(xoan(1.0 * s, -22 * s, 3 * s, 1.3, 20), 0.5)
    H.in_len(tr)


def lo_lua(tr, cx, cy, k=4.0, seed=0):
    """Bếp lửa đá của dân chài: vòng đá + củi + lửa."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.8)
    for i in range(7):
        a = i / 7 * 6.2832
        x, y = math.cos(a) * 7, math.sin(a) * 3.2
        H.phan(tron(x, y, 2.4, 1.7), None)
        H.gach(tron(x, y, 2.4, 1.7), goc=-0.785, khoang=1.0, day=0.42, tu=0.5)
    H.net([(-5, 0.5), (5, -1.5)], 1.6)
    H.net([(-5, -1.5), (5, 0.8)], 1.6)
    H.in_len(tr)
    ngon_lua(tr, cx, cy - 1 * k, k, 1.0, seed)


# ---------------------------------------------------------------- vụn vặt trang trí

def rong_bien(tr, cx, cy, k=4.0, seed=0, n=4):
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.6)
    for i in range(n):
        x = (i - n / 2) * 2.2
        L = rnd.uniform(6, 11)
        pts = [(x, 0)] + [(x + math.sin(j * 1.3 + i) * 1.6, -L * j / 5) for j in range(1, 6)]
        H.net(pts, 1.6, 0.3, muot_n=4)
    H.in_len(tr)


def vo_so(tr, cx, cy, k=4.0, goc=0.0):
    """Ốc tiền (vỏ sò) — tiền trong lượt: hình trứng giấy, khe răng mực, chấm nghệ."""
    T = Bien(cx, cy, k, False, goc)
    H = Hinh(T, 0.55)
    H.phan(tron(0, 0, 3.2, 4.0), NGHE_NHAT)
    H.net([(0, -3.0), (0.4, 0), (0, 3.0)], 0.9, muot_n=3)
    for y in (-2, -1, 0, 1, 2):
        H.net([(-0.9, y * 1.0), (0.9, y * 1.0 + 0.2)], 0.3)
    H.sang_poly(tron(-1.6, -1.6, 0.8, 1.2, n=8))
    H.in_len(tr)


def dau_chan(tr, pts, k=4.0):
    def f(v):
        for i, (x, y) in enumerate(pts):
            s = -1 if i % 2 else 1
            v.elip(x + s * 5, y, 1.3 * k, 2.2 * k)
    tr.muc(f, bbox_pad(pts, 20), a=0.22, lo=0.2)


def la_dua(tr, x, y, k=4.0, goc=-0.6, dai=60, seed=0, cong=0.35):
    """Tàu lá dừa che tiền cảnh (bóng mực đặc, lá chét thuôn) — tạo chiều sâu, khung hình."""
    T = Bien(x, y, k, False, goc)
    H = Hinh(T, 0.0)
    spine = [(i / 12 * dai, cong * (i / 12 * dai) ** 2 / dai) for i in range(13)]
    H.net(spine, 2.2, 0.6, muot_n=3)
    S = muot(spine, 4)
    for i in range(3, len(S) - 1, 3):
        p = S[i]
        t = i / len(S)
        L = (14 + 10 * math.sin(math.pi * t)) * (1 - 0.3 * t)
        for s in (-1, 1):
            a0 = math.atan2(S[i + 1][1] - p[1], S[i + 1][0] - p[0]) + s * (0.9 - 0.3 * t)
            q = (p[0] + math.cos(a0) * L, p[1] + math.sin(a0) * L + 3)
            m = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 + 2.5)
            H.net([p, m, q], 0, wfn=lambda u: 1.9 * math.sin(math.pi * min(1, u * 1.1)) ** 0.6 + 0.15, muot_n=3)
    H.in_len(tr, nen_giay=False, lo=0.25)


def sao_bien(tr, x, y, k=4.0, goc=0.0):
    T = Bien(x, y, k, False, goc)
    H = Hinh(T, 0.6)
    pts = []
    for i in range(10):
        r = 5.2 if i % 2 == 0 else 2.0
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((math.cos(a) * r, math.sin(a) * r))
    H.phan(muot(pts, 3, kin=True), NGHE)
    for i in range(5):
        a = -math.pi / 2 + i * 2 * math.pi / 5
        H.net([(0, 0), (math.cos(a) * 3.6, math.sin(a) * 3.6)], 0.45, 0.2)
    H.in_len(tr)


def vung_trieu(tr, cx, cy, rx, ry, seed=0):
    """Vũng nước triều: chàm, gợn đục, vành đá."""
    P = khoi_tron(cx, cy, rx, ry, 12, 0.18, seed)

    def f(v):
        v.poly(P)
        for i in range(3):
            v.net(cung(cx - rx * 0.2 + i * rx * 0.2, cy - ry * 0.1 + i * ry * 0.25, rx * (0.35 - i * 0.07), 3.6, 5.8, 10), 3, 2, v=0)
    tr.mau(f, bbox_pad(P, 8), CHAM, a=0.9, lech=(0, 0), van=0.3)
    tr.muc(lambda v: v.duong(P + [P[0]], 4), bbox_pad(P, 10), a=1.0)
    rnd = random.Random(seed)
    for i in range(7):
        a = i / 7 * 6.283 + rnd.uniform(-0.2, 0.2)
        x, y = cx + math.cos(a) * rx * 1.05, cy + math.sin(a) * ry * 1.05
        da(tr, khoi_tron(x, y, rnd.uniform(16, 26), rnd.uniform(10, 15), 8, 0.3, seed + i), seed=seed + i, cao=10, rong_bong=0.25)


def lo_ren(tr, cx, cy, k=4.0, chay=True, sat=True):
    """Lò rèn đá (Khối Sắt Nung): vòm đá xếp, miệng lò đỏ rực, khối sắt nung trên đe."""
    if chay:
        tr.quang(cx, cy - 8 * k, 40 * k, NGHE, a=0.55, kieu="nhan", mu=1.3)
        tr.quang(cx, cy - 6 * k, 16 * k, "#FFE9B0", a=0.5, kieu="cong", mu=1.5)
    T = Bien(cx, cy, k)
    bong_dat(tr, cx + 3 * k, cy + 1 * k, 15 * k, 4 * k, a=0.3)
    H = Hinh(T, 0.85)
    dome = muot([(-13, 0), (-13, -9), (-8, -17), (0, -20), (8, -17), (13, -9), (13, 0)], 4, kin=True)
    H.khoi(dome)
    # đá xếp: đục khe
    for row, y in enumerate((-4, -9, -14)):
        H.khac([(-13 + row * 1.5, y), (13 - row * 1.5, y)], 0.5, het=True)
        for i in range(6 - row):
            x = -11 + row * 2 + i * (22 - row * 4) / (5 - row) + (1.5 if row % 2 else 0)
            H.khac([(x, y), (x, y - 5)], 0.5, het=True)
    mouth = muot([(-6, 0), (-6, -6), (0, -10), (6, -6), (6, 0)], 3, kin=True)
    H.phan(mouth, SON if chay else MUC, vien=0.8)
    if chay:
        H.phan(muot([(-4, 0), (-3.5, -4), (0, -7.5), (3.5, -4), (4, 0)], 3, kin=True), NGHE, vien=0.0)
        H.sang_poly(muot([(-2, 0), (-1.5, -2.5), (0, -4.5), (1.5, -2.5), (2, 0)], 3, kin=True))
    if sat:
        H.phan([(-5, -21), (5, -21), (6, -25.5), (-4, -26)], SON, vien=0.8)
        H.phan([(-3, -22), (3.4, -22), (4.0, -24.6), (-2.4, -24.8)], NGHE, vien=0.0)
    H.in_len(tr)
    if chay:
        import random
        rnd = random.Random(int(cx))
        def f(v):
            for i in range(9):
                x = cx + rnd.uniform(-10, 10) * k
                y = cy - rnd.uniform(24, 40) * k
                s_ = rnd.uniform(0.6, 1.2) * k
                v.poly([(x, y - s_ * 2), (x + s_ * 0.6, y), (x, y + s_ * 2), (x - s_ * 0.6, y)])
        m, x0, y0 = tr.mat_na(f, (cx - 20 * k, cy - 45 * k, cx + 20 * k, cy - 18 * k))
        tr.phu(m, x0, y0, NGHE, 1.0)


def da_lat(tr, vung, seed=0, o=120, a=0.9):
    """Bãi đá phiến tự nhiên: ô Voronoi méo, mép mực đứt quãng, vài phiến ố + gạch bóng mép dưới."""
    import random
    import numpy as np
    from scipy.spatial import Voronoi
    rnd = random.Random(seed)
    xs = [p[0] for p in vung]
    ys = [p[1] for p in vung]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    pts = []
    y = y0 - o
    row = 0
    while y < y1 + o:
        x = x0 - o + (o / 2 if row % 2 else 0)
        while x < x1 + o:
            pts.append((x + rnd.uniform(-0.35, 0.35) * o, y + rnd.uniform(-0.3, 0.3) * o * 0.7))
            x += o
        y += o * 0.72
        row += 1
    vor = Voronoi(np.array(pts))
    cells = []
    for ri in vor.point_region:
        reg = vor.regions[ri]
        if -1 in reg or len(reg) < 3:
            continue
        poly = [tuple(vor.vertices[i]) for i in reg]
        cx = sum(p[0] for p in poly) / len(poly)
        cy = sum(p[1] for p in poly) / len(poly)
        # co lại một chút để thành khe
        poly = [(cx + (x - cx) * 0.93, cy + (y - cy) * 0.93) for x, y in poly]
        cells.append((poly, cx, cy))

    def clip(v):
        v.poly(vung)
    bb = (x0, y0, x1, y1)
    cm, bx, by = tr.mat_na(clip, bb)

    def to(v):
        for poly, cx, cy in cells:
            if rnd.random() < 0.35:
                v.poly(muot(poly, 2, kin=True))
    m, _, _ = tr.mat_na(to, bb)
    tr.nhan(m * cm, bx, by, GIAY_TOI, 0.6, van=0.5)

    def khe(v):
        for poly, cx, cy in cells:
            P = muot(poly, 2, kin=True)
            P = run(P, 2.0, 7, rnd.randint(0, 999))
            n = len(P)
            # mép dưới-phải đậm (bóng khe), mép trên-trái mảnh/đứt
            for i in range(n):
                p, q = P[i], P[(i + 1) % n]
                mx, my = (p[0] + q[0]) / 2 - cx, (p[1] + q[1]) / 2 - cy
                lit = (mx * 0.7 + my * 0.7) > 0
                if lit:
                    v.duong([p, q], 4.6)
                elif rnd.random() < 0.6:
                    v.duong([p, q], 2.0)
    m, _, _ = tr.mat_na(khe, bb)
    tr.nhan(m * cm, bx, by, MUC, a, mep=0.4, lo=0.4)
