# -*- coding: utf-8 -*-
"""Cảnh chương 1 — Bờ biển Ngư Tinh. Mọi thứ là hàm có tham số + seed → sinh lặp lại cho 12 sơ đồ phòng."""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

from dh_loi import (BANG, K, M, R, T, catmull, da_giac, hx, net, run, soc, thon, tron, tron_mask, vong)
from dh_nhan_vat import kin, nt, du, hinh_tron


# ---------------------------------------------------------------- nước kiểu Đông Hồ: vảy sóng
def bien(tv, x0, y0, x1, y1, seed=3, r=30, nen="cham", vay="cham_dam", vach="cham_nhat", sang_=None, sau=None):
    """Sóng vảy cá: hàng cung tròn chồng lên nhau, mỗi vảy 3 vòng vạch. sau(y)->0..1 độ sâu để pha màu."""
    rng = np.random.default_rng(seed)
    dy = r * 0.62
    dx = r * 1.55
    rows = int((y1 - y0) / dy) + 3
    cols = int((x1 - x0) / dx) + 3
    # vẽ thẳng bằng PIL theo từng màu cho nhanh: 3 lớp mask
    W = int((x1 - x0) * R); H = int((y1 - y0) * R)
    ox, oy = int(x0 * R), int(y0 * R)
    ox -= ox % K; oy -= oy % K
    lop_nen = Image.new("L", (W, H), 0)
    # mỗi hàng: vảy đặc (che hàng trên) + vạch
    ink = Image.new("L", (W, H), 0)
    lines = Image.new("L", (W, H), 0)
    hi = Image.new("L", (W, H), 0)
    dI, dL, dH, dN = (ImageDraw.Draw(x) for x in (ink, lines, hi, lop_nen))
    lw = max(2, int(3.2 * R * r / 30))
    for j in range(rows):
        cy = (j * dy) * R
        off = (j % 2) * dx * 0.5
        for i in range(cols):
            cx = (i * dx + off - dx + rng.uniform(-1.5, 1.5)) * R
            rr = r * R
            box = [cx - rr, cy - rr, cx + rr, cy + rr]
            # đè: xoá vạch cũ trong vùng vảy mới
            for d in (dL, dH):
                d.pieslice(box, 180, 360, fill=0)
            dI.pieslice(box, 180, 360, fill=0)
            dI.arc(box, 180, 360, fill=255, width=lw)
            for k, f in enumerate((0.72, 0.46)):
                b2 = [cx - rr * f, cy - rr * f, cx + rr * f, cy + rr * f]
                dL.arc(b2, 195, 345, fill=255, width=max(2, int(lw * 0.7)))
            if rng.random() < 0.10:
                # sóng cuộn bọt trắng
                b3 = [cx - rr * 0.32, cy - rr * 0.92, cx + rr * 0.12, cy - rr * 0.48]
                dH.ellipse(b3, fill=255)
    to = lambda im: M(np.asarray(im, np.float32) / 255.0, ox, oy).chuan()
    if sau is None:
        tv.to(M(np.ones((H, W), np.float32), ox, oy).chuan(), nen)
    else:
        ys = np.linspace(y0, y1, H)[:, None]
        sv = np.vectorize(sau)(ys).astype(np.float32)
        a = np.broadcast_to(sv, (H, W)).copy()
        tv.to(M(np.ones((H, W), np.float32), ox, oy).chuan(), nen)
        tv.to(M(a, ox, oy).chuan(), "cham_dam")
    tv.to(to(lines), vach, a=0.85)
    tv.to(to(ink), vay)
    if sang_ is not None:
        tv.to(to(hi), sang_)


def bien_cuon(tv, x0, y0, x1, y1, seed=3, buoc=54, bien_do=12, chu_ky=190, nen="cham", vach="cham_nhat",
              vach_toi="cham_dam", bot="bot", sau=None, pha=0.0):
    """Sóng cuộn kiểu tranh "Lý ngư vọng nguyệt": hàng sóng lượn, mỗi đỉnh một xoáy cuộn trắng,
    dưới mỗi hàng 2 vạch mảnh. Trong game: mỗi hàng trôi ngang ngược chiều nhau (shader cuộn UV)."""
    rng = np.random.default_rng(seed)
    W = int((x1 - x0) * R); H = int((y1 - y0) * R)
    ox, oy = int(x0 * R), int(y0 * R)
    ox -= ox % K; oy -= oy % K
    im_l = Image.new("L", (W, H), 0); im_t = Image.new("L", (W, H), 0); im_b = Image.new("L", (W, H), 0)
    dl, dt, db = ImageDraw.Draw(im_l), ImageDraw.Draw(im_t), ImageDraw.Draw(im_b)
    rows = int((y1 - y0) / buoc) + 2
    for j in range(rows):
        yb = j * buoc
        ph = rng.uniform(0, chu_ky) + pha * (1 if j % 2 else -1)
        xs = np.arange(-chu_ky, (x1 - x0) + chu_ky, 4.0)
        ys = yb + np.sin((xs + ph) / chu_ky * 2 * math.pi) * bien_do
        pts = np.stack([xs, ys], 1) * R
        dl.line(pts.ravel().tolist(), fill=255, width=int(4.0 * R), joint="curve")
        # đoạn bạc đầu: nét trắng ngắn bám đỉnh sóng
        for i in range(int((x1 - x0 + 2 * chu_ky) / chu_ky)):
            if rng.random() < 0.45:
                xc = -ph + (i + 0.75) * chu_ky
                xs2 = np.linspace(xc - chu_ky * 0.22, xc + chu_ky * 0.12, 12)
                ys2 = yb + np.sin((xs2 + ph) / chu_ky * 2 * math.pi) * bien_do - 2.5
                db.line((np.stack([xs2, ys2], 1) * R).ravel().tolist(), fill=255, width=int(5.5 * R), joint="curve")
        for k, dd in enumerate((9, 16)):
            q = np.stack([xs, ys + dd], 1) * R
            dt.line(q.ravel().tolist(), fill=255, width=int((2.0 - k * 0.5) * R))
        # xoáy cuộn ở đỉnh sóng (cách quãng)
        n_peak = int((x1 - x0 + 2 * chu_ky) / chu_ky)
        for i in range(n_peak):
            if rng.random() > 0.0:   # (bỏ mào rời: trông như vật trôi, dễ lẫn với đạn)
                continue
            xp = -ph + (i + 0.75) * chu_ky - chu_ky * 0.0
            yp = yb - bien_do
            r0 = rng.uniform(12, 17)
            crest = [(xp - r0 * 2.2, yp + 3), (xp - r0 * 0.9, yp - r0 * 0.5), (xp + r0 * 0.1, yp - r0 * 1.25),
                     (xp + r0 * 0.95, yp - r0 * 0.85), (xp + r0 * 0.75, yp - r0 * 0.15), (xp + r0 * 0.2, yp - r0 * 0.35),
                     (xp + r0 * 0.25, yp + 1)]
            cp = catmull(crest, True, 6) * R
            db.polygon(cp.ravel().tolist(), fill=255)
    to = lambda im: M(np.asarray(im, np.float32) / 255.0, ox, oy).chuan()
    full = M(np.ones((H, W), np.float32), ox, oy).chuan()
    tv.to(full, nen)
    if sau is not None:
        ys = np.linspace(y0, y1, full.a.shape[0])[:, None].astype(np.float32)
        sv = np.vectorize(sau)(ys).astype(np.float32)
        tv.to(M(np.broadcast_to(sv, full.a.shape).copy(), full.ox, full.oy), "cham_dam")
    tv.to(to(im_t), vach_toi, a=0.9)
    tv.to(to(im_l), vach)
    mb = to(im_b)
    tv.to(mb.gian(2.0), "muc")
    tv.to(mb, bot)


def lap_lanh_nuoc(tv, x0, y0, x1, y1, n=40, seed=5):
    rng = np.random.default_rng(seed)
    for _ in range(n):
        x = rng.uniform(x0, x1); y = rng.uniform(y0, y1); s = rng.uniform(4, 10)
        m = da_giac(np.array([(x - s, y), (x - s * 0.18, y - s * 0.18), (x, y - s * 0.7), (x + s * 0.18, y - s * 0.18),
                              (x + s, y), (x + s * 0.18, y + s * 0.18), (x, y + s * 0.7), (x - s * 0.18, y + s * 0.18)]))
        tv.to(m, "bot", a=rng.uniform(0.5, 0.95))


# ---------------------------------------------------------------- bờ: bọt sóng vỏ sò
def bot_bo(tv, duong, ben=1, r=16, seed=4, w=4.0):
    """Dải bọt hình vỏ sò dọc đường bờ. ben=+1: vỏ sò quay về phía pháp tuyến trái."""
    p = catmull(np.asarray(duong, float), False, 20)
    seglen = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    total = seglen[-1]
    rng = np.random.default_rng(seed)
    s = 0.0
    while s < total:
        rr = r * rng.uniform(0.75, 1.25)
        i = np.searchsorted(seglen, s)
        i = min(i, len(p) - 2)
        c = p[i]; d = p[i + 1] - p[i]; d /= np.linalg.norm(d) + 1e-9
        nrm = np.array([-d[1], d[0]]) * ben
        ang = math.atan2(nrm[1], nrm[0])
        arc = vong(c[0], c[1], rr, rr * 0.8, 20, goc=ang + math.pi / 2, a0=math.pi, a1=2 * math.pi)
        m = da_giac(np.vstack([arc, [c]]))
        tv.in_(m, "bot", w)
        tv.to(net(vong(c[0], c[1], rr * 0.55, rr * 0.44, 12, goc=ang + math.pi / 2, a0=math.pi + 0.3, a1=2 * math.pi - 0.3), 1.8), "cham_nhat")
        s += rr * 1.5


# ---------------------------------------------------------------- đá ghềnh
def da(tv, cx, cy, rx, ry, seed=0, mau="da_xam", w=5.0, bong_=True, rong_bien=True):
    rng = np.random.default_rng(seed)
    n = 9
    pts = []
    for i in range(n):
        a = i / n * 2 * math.pi + rng.uniform(-0.15, 0.15)
        f = rng.uniform(0.82, 1.08)
        pts.append((cx + math.cos(a) * rx * f, cy + math.sin(a) * ry * f))
    poly = run(catmull(pts, True, 6), 1.0, seed)
    m = da_giac(poly)
    if bong_:
        tv.bong(m, rx * 0.22, ry * 0.35, 10, 0.38)
    tv.in_(m, mau, w, toi="da_xam_toi", sang_="#9AA7A2", k=min(rx, ry) * 0.35)
    # vân đá khắc (đường cong song song mép trên)
    for k in range(2):
        f = 0.55 - k * 0.2
        a0 = math.pi * (1.05 + rng.uniform(0, 0.1)); a1 = math.pi * (1.65 + rng.uniform(0, 0.15))
        arc = vong(cx + rx * 0.05, cy + ry * 0.12, rx * f, ry * f, 16, a0=a0, a1=a1)
        tv.to(net(arc, 2.0), "muc")
    # khía trắng (dao khắc)
    for _ in range(3):
        x = cx + rng.uniform(-0.5, 0.4) * rx; y = cy + rng.uniform(0.1, 0.5) * ry
        tv.to(net(np.array([(x, y), (x + rx * 0.18, y + ry * 0.05)]), 2.2), "#C9D3CF", a=0.9)
    # hà bám
    for _ in range(int(rx / 12)):
        a = rng.uniform(0.2, 1.2) * math.pi
        x = cx + math.cos(a) * rx * 0.8; y = cy + math.sin(a) * ry * 0.8
        tv.in_(tron_mask(x, y, 3.2), "bot", 1.6)
    if rong_bien:
        for _ in range(2):
            a = rng.uniform(0.15, 0.85) * math.pi
            x = cx + math.cos(a) * rx * 0.9; y = cy + math.sin(a) * ry * 0.9
            pts = [(x, y), (x + rng.uniform(-6, 6), y + 10), (x + rng.uniform(-8, 8), y + 22)]
            tv.in_(da_giac(thon(pts, 6, 1.5)), "la", 2.2)
    return m


def ghenh(tv, cx, cy, rx, ry, cao=40, seed=0, re=True, bong_=True):
    """Khối đá ghềnh nhìn 3/4 từ trên: mặt trên sáng + vách đứng tối khắc sọc dọc. (cx, cy) = tâm mặt trên."""
    rng = np.random.default_rng(seed)
    n = 7
    pts = []
    for i in range(n):
        a = i / n * 2 * math.pi + rng.uniform(-0.25, 0.25)
        f = rng.uniform(0.8, 1.08)
        pts.append((cx + math.cos(a) * rx * f, cy + math.sin(a) * ry * f))
    # cạnh gần thẳng (đá vỡ), góc bo nhẹ
    dense = []
    for i in range(n):
        p0 = np.array(pts[i]); p1 = np.array(pts[(i + 1) % n])
        for f in np.linspace(0, 1, 8, endpoint=False):
            dense.append(p0 * (1 - f) + p1 * f)
    top = run(np.array(dense), 1.2, seed, tan=0.3)
    top = np.vstack([np.convolve(top[:, 0], np.ones(3) / 3, "same"), np.convolve(top[:, 1], np.ones(3) / 3, "same")]).T[1:-1]
    # vách: nửa dưới mép + kéo xuống 'cao'
    ang = np.arctan2(top[:, 1] - cy, top[:, 0] - cx)
    i0 = int(np.argmax(top[:, 0])); i1 = int(np.argmin(top[:, 0]))
    idx = []
    i = i0
    while True:
        idx.append(i)
        if i == i1:
            break
        i = (i + 1) % len(top)
    low = top[idx]
    side = np.vstack([low, (low + [0, cao])[::-1]])
    m_top = da_giac(top)
    m_side = da_giac(side)
    m_all = m_top | m_side
    if bong_:
        tv.bong(m_all, rx * 0.25, cao * 0.5 + 8, 12, 0.42)
    tv.in_(m_all, "da_xam_toi", 5.0)
    # sọc dọc khắc trên vách
    for k in range(int(rx / 9)):
        x = cx - rx + (k + 0.5) * (2 * rx) / int(rx / 9) + rng.uniform(-2, 2)
        yy = np.interp(x, low[::-1, 0], low[::-1, 1]) if low[0, 0] > low[-1, 0] else np.interp(x, low[:, 0], low[:, 1])
        L = rng.uniform(0.35, 0.85) * cao
        tv.to(net(np.array([(x, yy + 6), (x + rng.uniform(-2, 2), yy + 6 + L)]), 2.2), "muc", a=0.85)
    tv.to(m_top.gian(3.0), "muc")
    tv.in_(m_top, "da_xam", 0, toi="#4F5E63", sang_="#9AA7A2", k=min(rx, ry) * 0.3)
    for k in range(2):
        f = 0.55 - k * 0.22
        a0 = math.pi * (1.0 + rng.uniform(0, 0.15)); a1 = math.pi * (1.7 + rng.uniform(0, 0.2))
        tv.to(net(vong(cx + rx * 0.05, cy + ry * 0.1, rx * f, ry * f, 16, a0=a0, a1=a1), 2.0), "muc")
    for _ in range(int(rx / 14) + 1):
        a = rng.uniform(0.15, 0.85) * math.pi
        x = cx + math.cos(a) * rx * 0.85; y = cy + math.sin(a) * ry * 0.85 + cao * rng.uniform(0.2, 0.7)
        tv.in_(tron_mask(x, y, 3.0), "bot", 1.6)
    if re:
        # rêu xanh trên đỉnh
        a = rng.uniform(1.05, 1.4) * math.pi
        x = cx + math.cos(a) * rx * 0.62; y = cy + math.sin(a) * ry * 0.62
        moss = run(vong(x, y, rx * 0.26, ry * 0.2, 20), 2.0, seed + 3, tan=0.5)
        tv.in_(da_giac(moss), "la", 2.2, toi="#2F6E35", sang_="la_non", k=3)
        # vết nứt
        x = cx + rng.uniform(-0.3, 0.3) * rx
        tv.to(net(np.array([(x, cy - ry * 0.5), (x + rx * 0.12, cy - ry * 0.1), (x + rx * 0.05, cy + ry * 0.4)]), 2.0, smooth=False), "muc")
        for _ in range(2):
            x = cx + rng.uniform(-0.7, 0.7) * rx
            yy = cy + ry * 0.8 + cao
            pts = [(x, yy - 6), (x + rng.uniform(-6, 6), yy + 8), (x + rng.uniform(-8, 8), yy + 20)]
            tv.in_(da_giac(thon(pts, 7, 1.5)), "la", 2.2)
    return m_all


# ---------------------------------------------------------------- xác thuyền Đông Sơn
def thuyen_dam(tv, t):
    """Thuyền Đông Sơn mũi chim (theo hình khắc trên trống đồng), vỡ nằm nghiêng. Dài ~300 đơn vị."""
    L = t.w(5.0)
    hull_top = [(-150, -30), (-100, -20), (0, -16), (100, -22), (150, -40)]
    hull_bot = [(160, -8), (100, 26), (0, 34), (-100, 26), (-160, -6)]
    m_hull = da_giac(t(catmull(hull_top + hull_bot, True, 8)))
    tv.bong(m_hull, t.w(18), t.w(26), 16, 0.42)
    # lòng thuyền (trong, tối)
    tv.in_(m_hull, "go", L, toi="#55301A", sang_="go_sang", k=t.w(6))
    inner = [(-128, -22), (0, -10), (128, -28), (100, 4), (0, 12), (-100, 4)]
    tv.to(da_giac(t(catmull(inner, True, 8))), "#4A2A16")
    # sườn thuyền lộ ra
    for x in np.linspace(-90, 90, 7):
        tv.in_(nt(t, [(x, -14), (x + 4, 2), (x, 16)], 5, 5), "go_sang", t.w(2.4))
    # ván mạn + đinh
    for k, y in enumerate((14, 22)):
        tv.to(du(t, [(-140, y - 16 + k * 4), (-60, y), (60, y), (140, y - 18 + k * 4)], 1.8), "muc")
    # lỗ vỡ
    hole = [(10, 8), (30, 0), (48, 10), (40, 26), (22, 30), (12, 20)]
    tv.in_(da_giac(t(np.array(hole, float))), "#2A170C", t.w(2.2))
    for a, b in (((14, 12), (4, 30)), ((40, 4), (52, 28))):
        tv.in_(nt(t, [a, b], 4, 2), "go_sang", t.w(2.0))
    # mũi chim Lạc (phía -x), đuôi cong (phía +x)
    neck = [(-150, -26), (-176, -60), (-178, -86)]
    tv.in_(nt(t, neck, 18, 12), "go", L, toi="#55301A")
    hd = t.con(-178, -94)
    tv.in_(kin(hd, [(-14, 4), (-10, -10), (4, -14), (14, -6), (8, 6)], 6), "go", L, toi="#55301A")
    tv.in_(nt(hd, [(-10, -4), (-40, 2), (-56, 10)], 8, 1), "dong", L)        # mỏ dài
    tv.in_(tron_mask(*hd([(2, -4)])[0], hd.w(4)), "hoe", t.w(2.0))
    tv.to(tron_mask(*hd([(3, -4)])[0], hd.w(2)), "muc")
    for k in range(3):                                                           # mào lông
        tv.in_(nt(hd, [(6, -12), (14 + k * 6, -30 - k * 4), (26 + k * 8, -34 - k * 2)], 4, 1), "son", t.w(2.2))
    tv.in_(nt(t, [(150, -36), (172, -66), (186, -76)], 14, 6), "go", L, toi="#55301A")
    # hoa văn răng cưa + vòng tròn tiếp tuyến dọc mạn
    for x in np.linspace(-120, 120, 9):
        y = -18 + (x / 150) ** 2 * -10
        tv.in_(tron_mask(*t([(x, y + 6)])[0], t.w(4.2)), "hoe", t.w(1.8))
        tv.to(tron_mask(*t([(x, y + 6)])[0], t.w(1.4)), "muc")
    # cột buồm gãy + buồm rách đỏ son rủ xuống mạn
    tv.in_(nt(t, [(-10, -12), (-30, -96)], 8, 7), "go_sang", L)
    tv.in_(nt(t, [(-34, -88), (60, -100)], 6, 5), "go_sang", L)
    sail = [(-28, -88), (58, -98), (64, -70), (52, -62), (60, -40), (40, -30), (30, -44), (14, -24), (2, -40), (-14, -22), (-20, -50)]
    m_s = da_giac(t(np.array(sail, float)))
    tv.bong(m_s, t.w(10), t.w(14), 10, 0.3)
    tv.in_(m_s, "son", L, toi="son_dam")
    for k in range(4):
        tv.to(du(t, [(-18 + k * 20, -84 - k * 2), (-12 + k * 20, -40 + (k % 2) * 8)], 1.6), "son_dam")
    tv.in_(tron_mask(*t([(22, -66)])[0], t.w(9)), "hoe", t.w(2.0))      # mặt trời in trên buồm
    for a_ in np.linspace(0, 2 * math.pi, 10, endpoint=False):
        c = t([(22 + math.cos(a_) * 14, -66 + math.sin(a_) * 14)])[0]
        tv.to(tron_mask(c[0], c[1], t.w(2.0)), "hoe")
    # cuộn thừng
    for k in range(3):
        tv.to(net(t(vong(-70, 2, 16 - k * 4, 9 - k * 2.4, 30)), t.w(3.2)), "muc")
        tv.to(net(t(vong(-70, 2, 16 - k * 4, 9 - k * 2.4, 30)), t.w(1.6)), "hoe_dam")
    return m_hull


# ---------------------------------------------------------------- cọc tre + lưới chài
def coc_tre(tv, x, y, h, w=13, seed=0):
    m = da_giac(np.array([(x - w / 2, y), (x - w / 2, y - h), (x + w / 2, y - h), (x + w / 2, y)], float))
    tv.bong(tron_mask(x, y, w * 0.9, w * 0.4), 0, 0, 6, 0.4)
    # bóng đổ dài theo nắng (xiên xuống phải)
    sh = da_giac(np.array([(x - w / 2, y), (x + w / 2, y), (x + w / 2 + h * 0.55, y + h * 0.32), (x - w / 2 + h * 0.55, y + h * 0.32)], float))
    tv.bong(sh, 0, 0, 8, 0.25)
    tv.in_(m, "tre", 4.0, toi="#8A8236", sang_="#D9CC94", k=w * 0.3)
    for k in range(1, int(h / 30) + 1):
        yy = y - k * 30 + 6
        tv.to(net(np.array([(x - w / 2 - 1, yy), (x + w / 2 + 1, yy)]), 3.0), "muc")
        tv.to(net(np.array([(x + w / 2, yy - 2), (x + w / 2 + 7, yy - 9)]), 2.0), "la")
    tv.in_(tron_mask(x, y - h, w / 2, w / 4), "#8A8236", 3.0)
    return m


def luoi(tv, a, b, sag=40, cao=70, seed=0):
    """Lưới chài võng giữa hai cọc: a, b = đỉnh cọc. Mắt lưới = vạch chéo kép."""
    a = np.array(a, float); b = np.array(b, float)
    top = catmull([a, (a + b) / 2 + [0, sag * 0.4], b], False, 16)
    bot = catmull([b + [0, cao], (a + b) / 2 + [0, cao + sag], a + [0, cao]], False, 16)
    poly = np.vstack([top, bot])
    m = da_giac(poly)
    tv.bong(m, 26, 22, 10, 0.18)
    g1 = soc(m, 11, 1.6, math.radians(52))
    g2 = soc(m, 11, 1.6, math.radians(-52))
    tv.to(g1 | g2, "muc", a=0.9)
    tv.to(net(top, 3.2), "go")
    tv.to(net(top, 1.4), "go_sang")
    # phao đỏ
    for f in (0.2, 0.5, 0.8):
        i = int(f * (len(top) - 1))
        c = top[i]
        tv.in_(tron_mask(c[0], c[1] + 4, 8, 6.5), "son", 3.0, toi="son_dam")
        tv.to(tron_mask(c[0] - 2.5, c[1] + 2, 2.2), "hong_nhat")
    # cá mắc lưới (bạc)
    i = int(0.62 * (len(bot) - 1))
    c = bot[i] + [0, -24]
    t = T(c[0], c[1], 0.5, 0.5)
    tv.in_(kin(t, [(-20, 0), (0, -8), (18, 0), (0, 8)], 6), "cham_nhat", 2.6)
    tv.in_(kin(t, [(18, 0), (30, -9), (28, 9)], 4), "cham_nhat", 2.6)
    return m


# ---------------------------------------------------------------- san hô
def san_ho(tv, t, seed=0, mau="son"):
    rng = np.random.default_rng(seed)
    L = t.w(4.0)

    def nhanh(p, ang, dai, w, d):
        q = (p[0] + math.cos(ang) * dai, p[1] + math.sin(ang) * dai)
        mid = ((p[0] + q[0]) / 2 + rng.uniform(-4, 4), (p[1] + q[1]) / 2)
        m = nt(t, [p, mid, q], w, w * 0.75)
        out = [m]
        if d > 0:
            for da_ in (-0.5, 0.45):
                out += nhanh(q, ang + da_ + rng.uniform(-0.15, 0.15), dai * 0.72, w * 0.75, d - 1)
        else:
            out.append(hinh_tron(t, q[0], q[1], w * 0.62))
        return out

    parts = nhanh((0, 0), -math.pi / 2 + rng.uniform(-0.2, 0.2), 30, 13, 3)
    m = parts[0]
    for q in parts[1:]:
        m = m | q
    tv.bong(m, t.w(14), t.w(10), 8, 0.3)
    tv.in_(m, mau, L, toi="son_dam" if mau == "son" else "#C98478")
    for q in parts[::3]:
        x0, y0, x1, y1 = q.bbox()
        tv.to(tron_mask((x0 + x1) / 2 / R, (y0 + y1) / 2 / R, t.w(1.6)), "hong_nhat")
    return m


def san_ho_nao(tv, t):
    m = hinh_tron(t, 0, 0, 30, 22)
    tv.bong(m, t.w(10), t.w(10), 8, 0.32)
    tv.in_(m, "hoe", t.w(4.2), toi="hoe_dam", sang_="#FAD98A")
    for k in range(4):
        pts = [(-24 + k * 2, -14 + k * 8 + math.sin(i) * 3) if False else (-24 + i * 4, -12 + k * 8 + math.sin(i * 1.3 + k) * 3)
               for i in range(13)]
        tv.to(du(t, pts, 1.8), "hoe_dam")


def hai_quy(tv, t):
    """Hải quỳ hồng."""
    for i in range(9):
        a = -math.pi / 2 + (i - 4) * 0.28
        q = [(0, 0), (math.cos(a) * 14, math.sin(a) * 14 - 2), (math.cos(a) * 26, math.sin(a) * 26 - 4)]
        tv.in_(nt(t, q, 6, 2), "hong", t.w(2.4))
    tv.in_(hinh_tron(t, 0, 2, 12, 7), "hong_nhat", t.w(3.0))


def sao_bien(tv, t, mau="hoe"):
    pts = []
    for i in range(10):
        r = 16 if i % 2 == 0 else 6.5
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((math.cos(a) * r, math.sin(a) * r))
    m = kin(t, pts, 3)
    tv.in_(m, mau, t.w(3.2), toi="hoe_dam" if mau == "hoe" else "son_dam")
    for i in range(5):
        a = -math.pi / 2 + i * 2 * math.pi / 5
        for f in (0.35, 0.6):
            tv.to(hinh_tron(t, math.cos(a) * 16 * f, math.sin(a) * 16 * f, 1.4), "muc")


def vo_oc_tien(tv, t):
    """Ốc tiền (ốc sứ) — cũng là biểu tượng tiền tệ vỏ sò trong game."""
    m = hinh_tron(t, 0, 0, 10, 13)
    tv.in_(m, "bot", t.w(3.0), toi="#D8CBB0")
    tv.to(du(t, [(0, -10), (1.2, -3), (-1.2, 3), (0, 10)], 2.4), "muc")
    for y in (-6, -2, 2, 6):
        tv.to(du(t, [(-3, y), (-1, y)], 1.2), "muc")
        tv.to(du(t, [(1, y + 1), (3, y + 1)], 1.2), "muc")
    tv.to(hinh_tron(t, -5, -6, 1.6), "hoe")


def vo_so(tv, t, mau="hong_nhat"):
    m = kin(t, [(-12, 4), (-10, -6), (0, -12), (10, -6), (12, 4), (0, 8)], 6)
    tv.in_(m, mau, t.w(2.6))
    for x in (-6, 0, 6):
        tv.to(du(t, [(0, 6), (x * 1.4, -8)], 1.2), "son")


# ---------------------------------------------------------------- cổng đồng + cột Đông Sơn
def sao_canh(n, r1, r2, cx=0, cy=0):
    pts = []
    for i in range(2 * n):
        r = r1 if i % 2 == 0 else r2
        a = -math.pi / 2 + i * math.pi / n
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return np.array(pts)


def mat_trong(tv, t, r=60, sang_=0.0):
    """Mặt trống đồng: sao 14 cánh giữa + vòng tròn tiếp tuyến + chim Lạc bay vòng."""
    L = t.w(4)
    tv.in_(hinh_tron(t, 0, 0, r), "dong", L, toi=None)
    tv.to(hinh_tron(t, 0, 0, r * 0.92), "dong_sang")
    if sang_:
        tv.sang(hinh_tron(t, 0, 0, r * 0.5), "hoe", t.w(r * 0.5), sang_)
    tv.in_(da_giac(t(sao_canh(14, r * 0.34, r * 0.15))), "hoe", t.w(2))
    tv.to(hinh_tron(t, 0, 0, r * 0.08), "muc")
    for f in (0.42, 0.62, 0.86):
        tv.to(net(t(vong(0, 0, r * f, r * f, 64)), t.w(1.8)), "dong")
    n = 12
    for i in range(n):
        a = i * 2 * math.pi / n
        c = (math.cos(a) * r * 0.52, math.sin(a) * r * 0.52)
        tv.to(net(t(vong(c[0], c[1], r * 0.07, r * 0.07, 16)), t.w(1.4)), "dong")
        tv.to(hinh_tron(t, c[0], c[1], r * 0.025), "dong")
    for i in range(6):   # chim Lạc
        a = i * 2 * math.pi / 6 + 0.3
        c = (math.cos(a) * r * 0.74, math.sin(a) * r * 0.74)
        tb = t.con(c[0], c[1], r / 60, a + math.pi / 2)
        tv.to(da_giac(tb(np.array([(-9, 0), (-2, -2), (6, -6), (4, -1), (12, 0), (2, 2), (-4, 3)], float))), "dong")


def cot_dong_son(tv, x, y, h=150, lua=True):
    """Cột đá đầu đồng có đĩa lửa (nguồn sáng ấm), thân khắc răng cưa."""
    w = 30
    m = da_giac(np.array([(x - w / 2, y), (x - w / 2 + 3, y - h), (x + w / 2 - 3, y - h), (x + w / 2, y)], float))
    tv.bong(m, h * 0.35, h * 0.12, 14, 0.30)
    tv.in_(m, "da_xam", 4.5, toi="da_xam_toi", sang_="#9AA7A2", k=8)
    for k in range(4):
        yy = y - 26 - k * 30
        for i in range(3):
            xa = x - 10 + i * 7
            tv.to(da_giac(np.array([(xa, yy), (xa + 3.5, yy - 7), (xa + 7, yy)], float)), "muc")
    tv.in_(tron_mask(x, y - h, w * 0.85, 9), "dong", 4.0, toi=None)
    tv.to(tron_mask(x, y - h - 2, w * 0.7, 6), "dong_sang")
    if lua:
        lua_chay(tv, x, y - h - 6, 26)


def lua_chay(tv, x, y, s=26, seed=0):
    rng = np.random.default_rng(seed)
    outer = [(x - s * 0.7, y), (x - s * 0.8, y - s * 0.7), (x - s * 0.3, y - s * 0.9), (x - s * 0.2, y - s * 1.6),
             (x + s * 0.2, y - s * 1.0), (x + s * 0.5, y - s * 1.4), (x + s * 0.75, y - s * 0.6), (x + s * 0.7, y)]
    m = da_giac(catmull(outer, True, 6))
    tv.sang(m, "#FF9A3A", s * 2.6, 0.55)
    tv.in_(m, "son", 3.5)
    inner = [(x - s * 0.4, y), (x - s * 0.35, y - s * 0.6), (x, y - s * 1.05), (x + s * 0.35, y - s * 0.55), (x + s * 0.4, y)]
    tv.to(da_giac(catmull(inner, True, 6)), "hoe")
    tv.to(da_giac(catmull([(x - s * 0.18, y), (x, y - s * 0.55), (x + s * 0.18, y)], True, 6)), "bot")


def chim_lac_dong(tv, t, mau="dong_sang"):
    """Chim Lạc đứng (tượng đồng): mỏ dài, mào, đuôi dài — mô-típ Đông Sơn."""
    L = t.w(3.2)
    tv.in_(kin(t, [(-14, 0), (-10, -14), (4, -18), (12, -10), (6, 2)], 6), mau, L, toi="dong")
    tv.in_(nt(t, [(10, -14), (34, -8), (44, 0)], 5, 1), mau, L)
    tv.in_(nt(t, [(-12, -4), (-30, -20), (-40, -38)], 7, 1.5), mau, L)
    tv.in_(nt(t, [(2, -18), (0, -30), (-6, -36)], 4, 1), mau, L)
    tv.to(hinh_tron(t, 6, -12, 2.0), "muc")
    tv.in_(nt(t, [(-2, 2), (-2, 14)], 3, 3), "dong", t.w(2))


def cong_dong(tv, cx, cy, w=230, h=150, sang_=0.6):
    """Cổng phòng: 2 trụ đá + xà đá khắc răng cưa/vòng tròn + 2 cánh đồng in mặt trống + chim Lạc đồng trên xà.
    (Không mái cong — danh sách cấm 06 §4.)"""
    pw = 34
    for sx in (-1, 1):
        x = cx + sx * (w / 2 + pw / 2)
        m = da_giac(np.array([(x - pw / 2, cy + 8), (x - pw / 2 + 2, cy - h - 10), (x + pw / 2 - 2, cy - h - 10), (x + pw / 2, cy + 8)], float))
        tv.bong(m, 22, 18, 12, 0.35)
        tv.in_(m, "da_xam", 4.5, toi="da_xam_toi", sang_="#9AA7A2", k=8)
        for k in range(4):
            yy = cy - 18 - k * 26
            tv.to(net(np.array([(x - 10, yy), (x, yy - 8), (x + 10, yy)]), 2.4, smooth=False), "muc")
    lin = da_giac(run(catmull([(cx - w / 2 - 50, cy - h - 4), (cx - w / 2 - 44, cy - h - 40), (cx + w / 2 + 44, cy - h - 40),
                                (cx + w / 2 + 50, cy - h - 4)], True, 3), 0.8, 3))
    tv.bong(lin, 20, 22, 12, 0.35)
    tv.in_(lin, "da_xam", 5, toi="da_xam_toi", sang_="#9AA7A2", k=7)
    # răng cưa + vòng tròn tiếp tuyến khắc trên xà
    y0 = cy - h - 22
    n = 9
    for i in range(n):
        x = cx - w / 2 - 30 + (i + 0.5) * (w + 60) / n
        tv.to(net(vong(x, y0, 9, 9, 24), 2.2), "muc")
        tv.to(tron_mask(x, y0, 2.4), "muc")
    for i in range(int((w + 80) / 14)):
        x = cx - w / 2 - 36 + i * 14
        tv.to(da_giac(np.array([(x, cy - h - 4), (x + 7, cy - h - 11), (x + 14, cy - h - 4)], float)), "muc")
    # chim Lạc đồng trên xà
    for sx in (-1, 1):
        chim_lac_dong(tv, T(cx + sx * 70, cy - h - 42, 1.1, 0, sx > 0))
    door = da_giac(np.array([(cx - w / 2, cy), (cx - w / 2, cy - h + 2), (cx + w / 2, cy - h + 2), (cx + w / 2, cy)], float))
    tv.in_(door, "dong", 4.5, toi=None)
    if sang_:
        tv.sang(door, "hoe", 18, sang_ * 0.6)
    for sx in (-1, 1):
        mat_trong(tv, T(cx + sx * w / 4, cy - h / 2 + 2, 1.0), r=w / 4 - 8, sang_=sang_)
    tv.to(net(np.array([(cx, cy), (cx, cy - h + 2)]), 4.0), "muc")


def bong_la_dua(tv, cx, cy, r=360, seed=0, a=0.24, goc0=-0.9, goc1=0.9):
    """Bóng tàu lá dừa (cây ngoài khung) đổ lên cát — chiều sâu + 'cái nắng' miền biển. Trong game: lắc nhẹ theo gió."""
    rng = np.random.default_rng(seed)
    m = None
    for g in np.linspace(goc0, goc1, 6):
        g += rng.uniform(-0.1, 0.1)
        L = r * rng.uniform(0.75, 1.0)
        spine = [(cx + math.cos(g) * L * f, cy + math.sin(g) * L * f + (f * f) * L * 0.25) for f in np.linspace(0, 1, 12)]
        q = da_giac(thon(spine, 10, 2))
        m = q if m is None else m | q
        sp = catmull(spine, False, 3)
        for i in range(3, len(sp) - 1, 2):
            p = sp[i]; d = sp[i + 1] - sp[i - 1]; d = d / (np.linalg.norm(d) + 1e-9)
            nrm = np.array([-d[1], d[0]])
            ln = 46 * (1 - i / len(sp) * 0.6)
            for sgn in (1, -1):
                tip = p + nrm * sgn * ln + d * ln * 0.5
                m = m | da_giac(np.array([p - d * 6, tip, p + d * 6]))
    tv.bong(m, 0, 0, 7, a, mau="#24324A")


def muong_bien(tv, x, y, dai=180, goc=0.0, seed=0, hoa=3):
    """Rau muống biển: dây bò trên cát, lá hình tim, hoa kèn hồng — chất bờ biển Việt."""
    rng = np.random.default_rng(seed)
    pts = []
    for i in range(7):
        f = i / 6
        pts.append((x + math.cos(goc) * dai * f + math.sin(f * 7 + seed) * 14 * -math.sin(goc),
                    y + math.sin(goc) * dai * f + math.sin(f * 7 + seed) * 14 * math.cos(goc)))
    c = catmull(pts, False, 8)
    tv.to(net(c, 5.6), "muc")
    tv.to(net(c, 2.6), "la")
    for i in range(4, len(c) - 2, 6):
        p = c[i]
        s_ = rng.uniform(0.8, 1.15)
        t = T(p[0], p[1], s_, rng.uniform(-2.5, 2.5))
        leaf = kin(t, [(0, 0), (-9, -8), (-8, -16), (0, -12), (8, -16), (9, -8)], 5)
        tv.in_(leaf, "la", 2.6, toi="#2F6E35")
        tv.to(du(t, [(0, -1), (0, -11)], 1.0), "#2F6E35")
    for k in range(hoa):
        p = c[int((k + 0.5) / hoa * (len(c) - 1))]
        t = T(p[0] + rng.uniform(-6, 6), p[1] - 10, 1.0, rng.uniform(-0.4, 0.4))
        pet = []
        for i in range(10):
            rr = 13 if i % 2 == 0 else 9.5
            a_ = i * math.pi / 5
            pet.append((math.cos(a_) * rr, math.sin(a_) * rr))
        tv.in_(kin(t, pet, 4), "hong", 2.6, toi="#C98478")
        tv.to(hinh_tron(t, 0, 0, 4.4), "bot")
        tv.to(hinh_tron(t, 0, 0, 1.8), "hoe")


def van_cat(tv, land, x0, y0, x1, y1, buoc=64, seed=0, a=0.55):
    """Vân cát gió: những đường lượn dài đứt quãng, cùng tông cát (ván in thứ hai, tương phản thấp)."""
    rng = np.random.default_rng(seed)
    for j in range(int((y1 - y0) / buoc) + 1):
        yb = y0 + j * buoc + rng.uniform(-8, 8)
        x = x0 + rng.uniform(-40, 40)
        while x < x1:
            L = rng.uniform(90, 260)
            xs = np.linspace(x, x + L, 16)
            ys = yb + np.sin(xs / 70 + j * 1.7) * 9 + (xs - x) * 0.04
            tv.to(net(np.stack([xs, ys], 1), 2.6), "cat_toi", a=a)
            x += L + rng.uniform(30, 120)


def thuyen_thung(tv, t, seed=0):
    """Thuyền thúng (thúng chai) đan tre úp nghiêng trên cát — hình bóng tròn rất Việt."""
    L = t.w(5)
    rim = hinh_tron(t, 0, 0, 64, 46)
    tv.bong(rim, t.w(18), t.w(22), 14, 0.4)
    tv.in_(rim, "go", L, toi="#55301A")
    inner = hinh_tron(t, 2, 4, 54, 37)
    tv.to(inner, "#8E6A3A")
    # nan đan: lưới chéo trong lòng
    g = soc(inner, 9, 2.0, math.radians(40)) | soc(inner, 9, 2.0, math.radians(-40))
    tv.to(g, "#5A3A1C", a=0.85)
    tv.to(inner - inner.doi(0, 10), "#4A2A16", a=0.5)
    # vành tre quấn
    for k in range(18):
        a_ = k / 18 * 2 * math.pi
        c = t([(math.cos(a_) * 60, math.sin(a_) * 42)])[0]
        tv.to(tron_mask(c[0], c[1], t.w(3.2)), "tre")
    tv.to(net(t(vong(0, 0, 60, 42, 80)), t.w(1.6)), "muc")
    # mái chèo
    tv.in_(nt(t, [(-30, 30), (40, 70), (80, 92)], 5, 5), "go_sang", t.w(3))
    tv.in_(kin(t, [(74, 84), (100, 92), (106, 108), (84, 104)], 4), "go_sang", t.w(3), toi="go")


def con_co(tv, duong, ben=1, seed=0, day=40):
    """Cồn cát có cỏ chạy dọc mép phòng — đánh dấu biên đi được bằng hình, không bằng tường gạch.
    duong: đường mép trong; ben=+1 cồn nằm bên trái đường (nhìn theo chiều đi)."""
    rng = np.random.default_rng(seed)
    p = catmull(np.asarray(duong, float), False, 12)
    d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
    nrm = np.stack([-d[:, 1], d[:, 0]], 1) * ben
    outer = p + nrm * 400
    m = da_giac(np.vstack([p, outer[::-1]]))
    tv.bong(m, -ben * 6, 10, 14, 0.3)
    tv.in_(m, "cat_toi", 4.5, toi=None)
    tv.to(m - m.doi(-ben * 14, 0), "#E2C58B")
    for i in range(0, len(p), 5):
        c = p[i] + nrm[i] * rng.uniform(4, day) + np.array([0, 10])
        for k in range(3):
            g = -math.pi / 2 + (k - 1) * 0.45 + rng.uniform(-0.15, 0.15)
            ln = rng.uniform(18, 30)
            tip = c + np.array([math.cos(g), math.sin(g)]) * ln
            tv.in_(da_giac(thon([c, (c + tip) / 2 + [2, 0], tip], 4.5, 0.6)), "la" if k != 1 else "la_non", 2.0)


def vung_nong(tv, cx, cy, rx, ry, seed=0):
    """Vũng nước nông trên cát (đi qua được): phản chiếu trời + 2 vòng gợn."""
    m = da_giac(run(vong(cx, cy, rx, ry, 40), 2.0, seed, tan=0.4))
    tv.in_(m, "cham_nhat", 3.2)
    tv.to(m - m.doi(0, 7), "cham", a=0.7)
    tv.to(net(vong(cx - rx * 0.2, cy - ry * 0.2, rx * 0.35, ry * 0.25, 20, a0=3.4, a1=5.6), 2.4), "bot", a=0.8)
    tv.to(net(vong(cx + rx * 0.3, cy + ry * 0.1, rx * 0.2, ry * 0.14, 16, a0=3.4, a1=5.6), 2.0), "bot", a=0.6)
