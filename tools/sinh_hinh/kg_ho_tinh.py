#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Trùm chương 2 — trùm phụ Cáo Ba Đuôi (03 §4.2) và trùm Hồ Tinh chín đuôi (03 §4.3) (luồng D, M3) → trum/cao_ba_duoi.png, trum/ho_tinh.png.

Tờ MỘT HƯỚNG (`kieu: "xoay"`, cùng `kg_trum._to_xoay` như Thuồng Luồng / Ngư Tinh): mỗi mảnh một ô vẽ nhìn phải, gốc mảnh = `tam` px.
Khác trùm rắn/cá: THÂN CÁO là con thú bốn chân nhìn nghiêng — KHÔNG xoay theo hướng chạy (xoay thì cáo dựng đứng khi chạy lên), chỉ LẬT
NGANG theo hướng nhìn (`than_khong_xoay`); ĐUÔI là chuỗi đốt (03: "mỗi đuôi chuỗi 3 đốt"), mỗi đốt xoay theo vector từ đốt tới đốt cha
(đốt 1 → thân, đốt j → đốt j − 1) như mảnh của Thuồng Luồng. ChainView vẽ: đuôi (chóp → gốc) → thân (→ đuôi lửa sau lưng khi hóa người).

Mảnh (tên trong `manh`; mọi toạ độ px, +x = phía trước / về phía cha):
  than_di_a, than_di_b   thân chạy 2 khung (fps `fps_than`), cũng là tư thế đứng
  than_vo                vồ / lao (03 §4.2 B, §4.3 C): thân duỗi dài, chân trước vươn vuốt giấy, tai cụp, miệng há
  than_tu_lua            tụ lửa (đòn A; Hồ Tinh cả F): đầu ngửa tru, miệng há — đuôi đổi sang `duoi_chop_tu`
  than_choang            (Cáo Ba Đuôi) choáng 1 s sau khi vồ đâm tường: đầu gục, mắt xoắn giấy, lưỡi thè
  than_gio_vuot          (Hồ Tinh) giơ vuốt 0,5 s (đòn B): chồm hai chân sau, một chân trước giơ cao xoè vuốt
  duoi_goc, duoi_giua    đốt đuôi 1, 2 (lông xù, vành mực)
  duoi_chop              đốt 3 = chóp chổi giấy — BẢN GIẢ (03 §4.2 C: "không có lửa ở 3 chóp đuôi như bản thật")
  duoi_chop_lua_0/1      chóp của BẢN THẬT: chổi + ngọn lửa cáo ba lưỡi (LUA_CAO, viền điệp) nhấp 2 khung
  duoi_chop_tu           chóp khi tụ lửa (A): ngọn lửa to gấp rưỡi + tia
  (Hồ Tinh) nguoi_a, nguoi_b  pha 2 "Hóa người" (03 §1.4, §4.3 D): bóng người áo lông chim trắng kiểu Đông Sơn (tầng lông vũ chĩa xuống như
                         người đội lông chim trên trống đồng), tóc xõa mực tới thắt lưng, mặt để trống (bóng mực, không nét mặt) — không
                         mặt nạ, không trang sức, không áo lụa, không gợi dục (06 §4); 2 khung lắc nhẹ. Bản giả dùng đúng mảnh này.
  (Hồ Tinh) lua_lung_0/1/2  lửa cáo sau lưng CHỈ BẢN THẬT: 3 lưỡi LUA_CAO xòe quạt đối xứng sau vai + đầu, cao vượt đầu ~30%, viền trắng
                         điệp ≥ 1 logic, vỏ mực ngoài; 3 khung nhấp 3 Hz (đọc được trên nền đêm và Ác Mộng — kiem_doc_duoc.py --ho-tinh).
                         Gốc mảnh = gốc lửa giữa hai bả vai; đặt ở `neo_lua_lung` của nguoi_*.
  dau_ngam               bí danh của than_di_a (Thư Tịch lấy mảnh `dau_ngam` làm hình trang trùm)
"""
from __future__ import annotations

import math

import chung
from kg_hinh import Hinh, mat_son
from kg_khac import K, cung, muot, net_poly, tron, xoan
from kg_mau import GIAY_TOI, LUA_CAO, MUC, SON, TRANG
from kg_quai_c2 import _lua
from kg_trum import _to_xoay


class _Tu:
    """Bọc Hinh: toạ độ hình → (xoay `goc` quanh `tam_xoay`) → × ti → + (dx, dy). Bề rộng nét GIỮ nguyên (viền như mọi quái)."""

    def __init__(self, H, ti=1.0, dx=0.0, dy=0.0, goc=0.0, tam_xoay=(0.0, 0.0), nw=1.0):
        self.H, self.ti, self.dx, self.dy, self.nw = H, ti, dx, dy, nw
        self.c, self.s = math.cos(goc), math.sin(goc)
        self.px, self.py = tam_xoay

    def _p(self, pts):
        out = []
        for x, y in pts:
            x, y = x - self.px, y - self.py
            x, y = x * self.c - y * self.s + self.px, x * self.s + y * self.c + self.py
            out.append((x * self.ti + self.dx, y * self.ti + self.dy))
        return out

    def phan(self, pts, mau=None, vien=None, muot_n=0):
        self.H.phan(self._p(pts), mau, vien, muot_n)

    def nen(self, pts, mau, muot_n=0):
        self.H.nen(self._p(pts), mau, muot_n)

    def khoi(self, pts, muot_n=0):
        self.H.khoi(self._p(pts), muot_n)

    def net(self, pts, w0, w1=None, wfn=None, muot_n=0):
        if muot_n:
            pts = muot(pts, muot_n)
        nw = self.nw
        self.H.net(self._p(pts), w0 * nw, None if w1 is None else w1 * nw, None if wfn is None else (lambda t: wfn(t) * nw))

    def khac(self, pts, w0, w1=None, wfn=None, muot_n=0, het=False):
        if muot_n:
            pts = muot(pts, muot_n)
        self.H.khac(self._p(pts), w0, w1, wfn, 0, het)

    def khac_poly(self, pts, het=False):
        self.H.khac_poly(self._p(pts), het)

    def sang_poly(self, pts, mau=TRANG):
        self.H.sang_poly(self._p(pts), mau)

    def gach(self, vung, *a, **kw):
        self.H.gach(self._p(vung), *a, **kw)


def _xoay_ds(pts, cx, cy, a):
    c, s = math.cos(a), math.sin(a)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


# ---------------------------------------------------------------- bộ màu hai con cáo

CAO = {
    # Cáo Ba Đuôi: cáo son lưng mực (phe yêu), yếm + má giấy
    "ba_duoi": dict(long=SON, yem=TRANG, lung=True, van=False, mat_r=1.7, bom=False, chop=TRANG),
    # Hồ Tinh: cáo già nghìn năm lông bạc màu giấy ố, vằn mực đục, bờm cổ mực xơ giấy, mắt son sâu trong hốc mực
    "ho_tinh": dict(long=GIAY_TOI, yem=TRANG, lung=True, van=True, mat_r=1.55, bom=True, chop=TRANG),
}


def cao_than(H, loai="ba_duoi", tu_the="di_a"):
    """Thân cáo nhìn phải, đơn vị = 1 logic ở cỡ Cáo Ba Đuôi (≈ 34 × 30 kể tai, tâm hitbox ở gốc). Hồ Tinh gọi qua _Tu(ti ≈ 1,9)."""
    P = CAO[loai]
    b = {"di_a": 0.0, "di_b": 1.0}.get(tu_the, 0.0)
    vo = tu_the == "vo"
    gio = tu_the == "gio_vuot"
    tu = tu_the == "tu_lua"
    choang = tu_the == "choang"
    # tư thế: vồ = thân hạ + chúi; giơ vuốt = chồm (xoay ngược quanh hông)
    goc = 0.0
    if vo:
        goc = 0.12
    elif gio:
        goc = -0.42
    G = _Tu(H, goc=goc, tam_xoay=(-9.0, 4.0)) if goc else H
    dy_than = 1.5 if vo else (0.8 * b if tu_the in ("di_a", "di_b") else 0.0)

    # --- chân sau (sau thân): cẳng mực "tất đen" của cáo, đùi là khối lông vẽ đè sau
    if vo:
        sau = [[(-9.0, 2.0), (-14.0, 6.0), (-19.0, 9.0)], [(-7.0, 3.0), (-11.0, 8.0), (-15.5, 11.0)]]
    elif gio:
        sau = [[(-10.0, 2.0), (-8.0, 7.5), (-11.5, 12.5)], [(-7.5, 3.0), (-5.0, 8.0), (-7.5, 13.0)]]
    else:
        sw = 2.2 * (b * 2 - 1)
        sau = [[(-10.0, 1.6), (-12.6 - sw * 0.3, 8.0), (-10.0 - sw, 13.0)], [(-7.4, 2.4), (-9.6 + sw * 0.3, 8.4), (-7.0 + sw, 13.0)]]
    for j, c in enumerate(sau):
        G.net(muot(c, 3), 3.8 if j else 3.4, 1.5)
        bx, by = c[-1]
        G.khoi(tron(bx + 0.8, by - 0.2, 1.7, 1.05, n=10))
    # --- thân: ngực sâu, eo thắt, mông tròn (không phải ống)
    d = dy_than
    than = [(-13.2, -2.4 + d), (-11.6, -6.4 + d), (-6.0, -7.4 + d), (-0.4, -6.4 + d), (4.6, -7.6 + d), (9.2, -6.6), (11.8, -2.0),
            (11.0, 3.0), (6.8, 5.0), (1.6, 3.4 + d * 0.5), (-3.6, 2.8 + d * 0.5), (-8.6, 4.8 + d), (-12.8, 2.8 + d)]
    if vo:
        than = [(x * 1.12, y * 0.82) for x, y in than]
    vt = muot(than, 4, kin=True)
    G.phan(vt, P["long"])
    kv = 1.12 if vo else 1.0
    ky = 0.82 if vo else 1.0
    if P["lung"]:   # lưng mực (yên) mép dưới răng lông
        tren = [(-13.0, -2.6 + d), (-11.4, -6.6 + d), (-6.0, -7.6 + d), (-0.4, -6.6 + d), (4.6, -7.8 + d), (8.8, -6.8)]
        duoi = []
        for i in range(12):
            t = i / 11
            x = 8.4 - t * 21.0
            y = -3.6 + d * (1 - t) * 0.4 + (1.3 if i % 2 else 0.0) + 1.4 * math.sin(t * math.pi) * (-0.6)
            duoi.append((x, y + (d if t > 0.5 else 0)))
        lung = [(x * kv, y * ky) for x, y in tren + duoi]
        G.khoi(lung)
        for i in range(6):
            x = (-10.4 + i * 3.4) * kv
            G.khac([(x, (-5.6 + d) * ky), (x + 1.3, (-3.8 + d) * ky)], 0.55, 0.2, het=True)
    if P["van"]:    # vằn mực thuôn dưới sườn + răng lông xơ dưới bụng (cáo già)
        for i in range(5):
            x = (-9.0 + i * 3.4) * kv
            G.net([(x + 1.0, (-1.8 + d) * ky), (x - 0.2, (0.4 + d * 0.6) * ky), (x + 0.6, 2.2 * ky)], 0.7, 0.18, muot_n=3)
        for i in range(6):
            x = (-8.0 + i * 2.4) * kv
            G.khoi([(x - 0.8, (3.0 + d * 0.5) * ky), (x + 0.1, (4.6 + d * 0.5) * ky), (x + 0.8, (3.1 + d * 0.5) * ky)])
    # đùi sau + vai: khối lông nổi (viền mảnh) — đọc ra thú bốn chân ở 33%
    G.net(cung(-9.0 * kv, (0.8 + d) * ky, 4.4, math.radians(-10), math.radians(120), 10), 0.75, 0.2)
    G.net(cung(7.0 * kv, -1.0, 3.6, math.radians(60), math.radians(170), 8), 0.6, 0.2)
    G.gach(vt, khoang=1.0, day=0.4, tu=0.6)
    # yếm ngực giấy
    G.phan(muot([(6.4 * kv, -4.6), (10.8 * kv, -4.0), (11.4 * kv, 0.8), (8.4 * kv, 4.4 * ky), (6.4 * kv, 2.0)], 3, kin=True), P["yem"], vien=0.0)
    for i in range(3):
        G.net([((7.6 + i * 1.1) * kv, 2.6 - i * 0.6), ((8.4 + i * 1.1) * kv, 4.0 - i * 0.6)], 0.4)

    # --- chân trước
    if vo:
        truoc = [[(7.0, 1.0), (13.0, 3.4), (19.5, 3.2)], [(8.6, 0.0), (14.0, 0.6), (20.5, -0.6)]]
    elif gio:
        truoc = [[(7.0, 1.0), (8.6, 7.0), (7.0, 12.6)], [(8.4, -1.0), (13.0, -6.0), (14.6, -12.5)]]
    elif choang:
        truoc = [[(6.6, 1.6), (8.4, 7.0), (11.0, 12.6)], [(8.4, 1.0), (6.6, 7.4), (4.8, 12.8)]]
    else:
        sw = 2.2 * (b * 2 - 1)
        truoc = [[(6.6, 1.6), (7.4 + sw * 0.3, 7.4), (7.0 + sw, 13.0)], [(8.6, 1.2), (9.6 - sw * 0.3, 7.4), (9.6 - sw, 13.0)]]
    for j, c in enumerate(truoc):
        G.net(muot(c, 3), 3.2 if j else 2.8, 1.6)
        bx, by = c[-1]
        ux, uy = bx - c[-2][0], by - c[-2][1]
        L = math.hypot(ux, uy) or 1
        ux, uy = ux / L, uy / L
        G.khoi(tron(bx + ux * 0.6, by + uy * 0.6, 1.7, 1.2, n=10, goc=math.atan2(uy, ux)))
        if vo or (gio and j == 1):   # vuốt giấy xoè
            nx, ny = -uy, ux
            for t in (-1.0, 0.0, 1.0):
                b0 = (bx + ux * 1.4 + nx * t * 1.1, by + uy * 1.4 + ny * t * 1.1)
                G.phan([(b0[0] - nx * 0.45, b0[1] - ny * 0.45), (b0[0] + ux * 2.6 + nx * t * 0.8, b0[1] + uy * 2.6 + ny * t * 0.8),
                        (b0[0] + nx * 0.45, b0[1] + ny * 0.45)], TRANG, vien=0.45)

    # --- bờm cổ (Hồ Tinh): mực xơ giấy quanh cổ
    if P["bom"]:
        bom = []
        for i in range(11):
            a = math.radians(-150 + i * 22)
            r = 9.4 if i % 2 == 0 else 6.8
            bom.append((7.4 + math.cos(a) * r * 0.75, -5.0 + math.sin(a) * r))
        G.khoi(muot(bom, 2, kin=True))
        for i in range(5):
            a = math.radians(-130 + i * 30)
            G.khac([(7.4 + math.cos(a) * 3.4, -5.0 + math.sin(a) * 4.4), (7.4 + math.cos(a) * 6.4, -5.0 + math.sin(a) * 7.8)], 0.5, 0.15, het=True)

    # --- đầu
    if vo:
        hx, hy, ha_goc = 15.4, -3.6, 0.15
    elif gio:
        hx, hy, ha_goc = 11.6, -10.6, -0.25
    elif tu:
        hx, hy, ha_goc = 11.0, -11.6, -0.85
    elif choang:
        hx, hy, ha_goc = 13.0, -2.6, 0.5
    else:
        hx, hy, ha_goc = 12.6, -9.0 + b * 0.6, 0.0
    ha = 1.0 if (vo or gio or tu) else 0.0
    _dau_cao(G, hx, hy, ha_goc, P, ha=ha, choang=choang, cup=vo)
    if tu:   # tru: ba vệt mực tiếng tru phía trên miệng (âm hình, không quầng)
        for j, (dx, dy) in enumerate(((4.0, -10.0), (6.2, -7.6), (2.0, -12.0))):
            G.net(cung(hx + dx, hy + dy, 2.2 + j * 0.4, math.radians(200), math.radians(300), 6), 0.6, 0.2)


def _dau_cao(H, hx, hy, goc, P, ha=0.0, choang=False, cup=False):
    """Đầu cáo nhìn phải tại (hx, hy), xoay `goc` (âm = ngửa lên). Sọ + mõm dài + tai nhọn; má giấy; mắt son vòng giấy, mày mực."""
    D = _Tu(H, goc=goc, tam_xoay=(hx, hy)) if goc else H
    # tai
    for ex, ey, w in ((-2.4, -8.6, 1.0), (0.8, -9.0, 1.0)):
        if cup:
            tip = (hx + ex - 6.0, hy + ey * 0.35)
        else:
            tip = (hx + ex, hy + ey)
        tai = [(hx + ex - 2.2, hy - 2.0), tip, (hx + ex + 2.4, hy - 2.4)]
        D.phan(tai, P["long"], vien=0.85)
        D.phan([(hx + ex - 1.1, hy - 2.4), (tip[0] * 0.75 + (hx + ex) * 0.25, tip[1] * 0.75 + (hy - 2.0) * 0.25), (hx + ex + 1.2, hy - 2.6)],
               MUC, vien=0.0)
        D.phan([(hx + ex - 0.6, hy - 2.6), (tip[0] * 0.55 + (hx + ex) * 0.45, tip[1] * 0.55 + (hy - 2.2) * 0.45), (hx + ex + 0.6, hy - 2.7)],
               SON, vien=0.0)
    # hàm dưới (há)
    if ha > 0:
        ham = [(hx + 1.0, hy + 1.6), (hx + 9.6, hy + 2.2 + ha * 1.6), (hx + 9.0, hy + 3.6 + ha * 1.8), (hx + 2.0, hy + 4.2)]
        D.phan(muot(ham, 2, kin=True), P["long"])
        D.phan([(hx + 2.4, hy + 1.6), (hx + 9.6, hy + 1.0), (hx + 9.0, hy + 2.6 + ha * 1.5), (hx + 2.6, hy + 3.2)], SON, vien=0.6)
        for i in range(3):
            x = hx + 4.0 + i * 1.8
            D.sang_poly([(x, hy + 0.9), (x + 0.8, hy + 0.9), (x + 0.4, hy + 2.3)])
            D.sang_poly([(x + 0.4, hy + 3.0 + ha * 1.2), (x + 1.1, hy + 3.0 + ha * 1.2), (x + 0.75, hy + 1.9 + ha * 1.2)])
    # sọ + mõm
    so = [(hx - 4.4, hy + 1.6), (hx - 4.8, hy - 2.4), (hx - 1.8, hy - 4.6), (hx + 2.0, hy - 4.2), (hx + 5.0, hy - 2.2), (hx + 10.6, hy - 0.4),
          (hx + 10.8, hy + 1.0), (hx + 5.0, hy + 2.0 if ha else hy + 3.0), (hx - 0.6, hy + 3.6)]
    vs = muot(so, 3, kin=True)
    D.phan(vs, P["long"])
    D.gach(vs, khoang=1.0, day=0.4, tu=0.62)
    # má giấy (khắc chừa trắng theo khối mõm — không vẽ vằn mặt nạ)
    D.phan(muot([(hx - 0.4, hy + 0.8), (hx + 4.0, hy + 0.2), (hx + 9.4, hy + 0.6), (hx + 5.0, hy + 2.0 if ha else hy + 2.6),
                 (hx - 0.2, hy + 3.0)], 2, kin=True), P["yem"], vien=0.0)
    D.khoi(tron(hx + 10.6, hy + 0.2, 1.3, 1.0, n=10))
    if not ha:
        D.net([(hx + 3.0, hy + 2.2), (hx + 9.6, hy + 1.4)], 0.55)
        D.sang_poly([(hx + 6.0, hy + 1.9), (hx + 6.8, hy + 1.8), (hx + 6.4, hy + 3.0)])
    # râu cáo già
    if P["bom"]:
        for dy in (-0.4, 0.8):
            D.net([(hx + 8.0, hy + dy), (hx + 12.4, hy + dy - 1.6), (hx + 15.0, hy + dy - 0.8)], 0.4, 0.15, muot_n=3)
    # mắt
    ex, ey = hx + 1.8, hy - 1.6
    if choang:
        D.phan(tron(ex, ey, P["mat_r"] + 0.4), TRANG, vien=0.6)
        D.net(xoan(ex, ey, P["mat_r"], 1.6, 24), 0.4, 0.2)
    else:
        _mat_xech(D, ex, ey, P["mat_r"], gia=P["bom"])
        D.net([(ex - 2.8, ey - 1.6), (ex + 2.6, ey - 2.4 + (0.6 if ha else 0.0))], 0.9, 0.3)
    if choang:
        D.phan([(hx + 4.0, hy + 2.6), (hx + 6.4, hy + 2.6), (hx + 6.0, hy + 5.2), (hx + 4.6, hy + 5.0)], SON, vien=0.5)


def _mat_xech(D, ex, ey, r, gia=False):
    """Mắt cáo xếch (hạnh nhân nghiêng lên về sau tai): lòng giấy viền mực, tròng son, đồng tử khe dọc mực. Cáo già: hốc mực sâu quanh mắt."""
    hn = [(ex - r * 1.7, ey + r * 0.35), (ex - r * 0.4, ey - r * 0.75), (ex + r * 1.5, ey - r * 0.45), (ex + r * 0.6, ey + r * 0.6)]
    if gia:
        D.khoi([(x + (x - ex) * 0.45, y + (y - ey) * 0.7) for x, y in muot(hn, 3, kin=True)])
    D.phan(muot(hn, 3, kin=True), TRANG, vien=0.55)
    D.phan(tron(ex + r * 0.15, ey - r * 0.05, r * 0.62, r * 0.6, n=12), SON, vien=0.0)
    D.khoi([(ex + r * 0.15, ey - r * 0.6), (ex + r * 0.4, ey), (ex + r * 0.15, ey + r * 0.55), (ex - r * 0.1, ey)])


# ---------------------------------------------------------------- đốt đuôi

def _dot_duoi(H, r, mau, dai, chop=False, mau_chop=TRANG, vanh=True, seed=0):
    """Đốt đuôi lông xù: +x hướng về đốt cha (về thân). r = bán kính, dai = nửa chiều dài; chop = chóp chổi thuôn về −x, đầu giấy."""
    pts = []
    n = 10
    for i in range(n + 1):           # mép trên: từ cha (+x) về sau (−x), lông xù nhẹ; đầu đốt tròn (chồng mí đốt kề)
        t = i / n
        x = dai - t * (2 * dai + (r * 1.4 if chop else 0.0))
        w = r * ((1.0 - (t ** 1.6) * 0.92) if chop else (0.62 + 0.38 * math.sin(math.pi * min(1.0, 0.12 + t * 0.88)) ** 0.5))
        tuft = 0.45 if i % 2 else 0.0
        pts.append((x - (0.6 if i % 2 else 0.0), -w - tuft))
    for i in range(n, -1, -1):
        t = i / n
        x = dai - t * (2 * dai + (r * 1.4 if chop else 0.0))
        w = r * ((1.0 - (t ** 1.6) * 0.92) if chop else (0.62 + 0.38 * math.sin(math.pi * min(1.0, 0.12 + t * 0.88)) ** 0.5))
        tuft = 0.4 if i % 2 == 0 else 0.0
        pts.append((x - (0.6 if i % 2 == 0 else 0.0), w + tuft))
    vo = muot(pts, 2, kin=True)
    H.phan(vo, mau)
    if chop:   # chóp chổi giấy
        x0 = -dai * 0.5
        tipx = dai - (2 * dai + r * 1.4)
        H.phan(muot([(x0, -r * 0.8), (tipx * 0.7, -r * 0.55), (tipx - 0.3, 0.0), (tipx * 0.7, r * 0.55), (x0, r * 0.8), (x0 - 1.0, 0.0)], 3, kin=True),
               mau_chop, vien=0.0)
        for o in (-0.4, 0.0, 0.4):
            H.net([(x0 + 0.4, r * o * 1.2), (tipx * 0.8, r * o * 0.6)], 0.35, 0.1)
    # nét lông đục + vành mực
    for j in range(2):
        x = dai * (0.4 - j * 0.9)
        H.khac([(x + 1.6, -r * 0.6), (x - 0.6, -r * 0.15)], 0.5, 0.15, het=True)
        H.net([(x + 1.4, r * 0.3), (x - 0.6, r * 0.72)], 0.45, 0.15)
    if vanh and not chop:
        H.net(cung(dai + r * 0.15, 0.0, r * 0.95, math.radians(150), math.radians(210), 8), 0.9, 0.9)
    H.gach(vo, khoang=1.0, day=0.4, tu=0.68)


def _chop_lua(H, r, mau, dai, nhip, tu=False):
    _dot_duoi(H, r, mau, dai, chop=True)
    tipx = dai - (2 * dai + r * 1.4)
    s = (r * 0.42) * (1.55 if tu else 1.0)
    _lua(H, tipx + 0.8, 0.0, s, nhip, goc=math.pi)
    if tu:   # tia lửa quanh chóp khi tụ (chấm + nét, không quầng)
        for j, a in enumerate((2.3, 3.0, 3.7, 4.2)):
            d = s * 5.6
            H.phan(tron(tipx + math.cos(a) * d, math.sin(a) * d, 0.55 + 0.2 * (j % 2), n=8), LUA_CAO, vien=0.45)


# ---------------------------------------------------------------- người áo lông chim (Hồ Tinh pha 2)

NG_TI = 1.5    # bóng người vẽ 1,5 lần khung 16 × 24 (như quái thường vẽ to hơn hitbox) — ≈ 2,4 ô cao, đọc được ở 33%


def nguoi(H0, khung=0):
    """Bóng người khung 16 × 24 logic (gốc = tâm hitbox giữa thân), vẽ NG_TI lần: áo choàng lông chim trắng — vai lông, hai tay áo lông
    dang ra như cánh chim Lạc (người lông chim trên trống đồng Đông Sơn), vạt lông dài chĩa xuống, gấu lông bay ra sau; tóc xõa mực dài
    bay ra sau lưng; mặt để trống = bóng mực (không mắt mũi miệng). Không trang sức, không lụa, dáng kín không gợi dục (03 §1.4, 06 §4).
    khung 1: tay áo + tóc + gấu bay lệch (lắc 2 fps)."""
    H = _Tu(H0, ti=NG_TI)
    s = (0.0, 1.0)[khung]

    def long_vu(x0, y0, x1, y1, w):
        """Một lông vũ: phiến giấy hình lá viền mực, cuống mực."""
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L * w, dx / L * w
        H.phan([(x0, y0), (x0 + dx * 0.35 + nx, y0 + dy * 0.35 + ny), (x1, y1), (x0 + dx * 0.35 - nx, y0 + dy * 0.35 - ny)], TRANG, vien=0.5)
        H.net([(x0, y0), (x0 + dx * 0.85, y0 + dy * 0.85)], 0.28, 0.12)

    # tóc xõa bay ra sau (vẽ trước áo)
    toc = [(1.2, -12.6), (-2.4, -12.4), (-5.0, -9.6 - s * 0.4), (-7.6 - s * 0.6, -5.6), (-9.0 - s * 0.8, -1.0), (-7.4 - s * 0.6, 0.4),
           (-5.6, -3.0), (-3.2, -6.4), (-0.4, -8.4)]
    H.khoi(muot(toc, 3, kin=True))
    for i in range(3):
        H.khac([(-2.4 - i * 0.6, -10.6 + i * 0.6), (-6.4 - i * 0.9 - s * 0.5, -3.6 + i * 1.2)], 0.35, 0.1, het=True)
    # tay áo SAU (dang ra sau)
    for j in range(4):
        long_vu(-2.6 - j * 1.3, -5.6 + j * 0.5, -6.6 - j * 1.4 - s * 0.4, -1.0 + j * 1.3 - s * 0.3, 0.9)
    # thân áo choàng: hẹp ở ngực, loe ở gấu, gấu bay ra sau
    ao = muot([(-2.4, -7.6), (2.6, -7.6), (3.6, -3.0), (5.0, 3.0), (6.2, 8.6), (4.4, 10.6), (1.0, 11.2), (-2.6, 11.0), (-5.6 - s * 0.6, 10.4),
               (-7.2 - s * 0.8, 11.6), (-5.2, 6.0), (-3.8, -1.0)], 3, kin=True)
    H.phan(ao, TRANG)
    H.gach(ao, khoang=1.0, day=0.36, tu=0.7)
    # tầng lông chĩa xuống (3 tầng, so le)
    for t, y in enumerate((-4.6, 0.2, 5.0)):
        w = 3.0 + t * 1.3
        n = 4 + t
        for i in range(n):
            x = -w + (2 * w) * (i + 0.5) / n - s * 0.15 * t
            long_vu(x + 0.3, y, x - 0.5 - t * 0.25, y + 4.2 + t * 0.4, 0.75)
    # gấu lông dài bay ra sau
    for j in range(4):
        long_vu(-3.4 + j * 2.0, 9.4, -5.6 + j * 1.6 - s * 0.8, 13.0 + (j % 2) * 0.6, 0.8)
    # vai lông (cổ áo)
    H.phan(muot([(-3.0, -8.0), (3.2, -8.0), (4.0, -5.6), (0.4, -4.6), (-3.6, -5.6)], 2, kin=True), TRANG, vien=0.6)
    for x in (-2.0, 0.0, 2.0):
        H.net([(x, -7.6), (x - 0.4, -5.2)], 0.3, 0.12)
    # tay áo TRƯỚC: dang ra trước-xuống như cánh, lông dài rủ
    vai = (2.6, -6.2)
    tay = (7.6 + s * 0.3, -2.4 + s * 0.4)
    H.phan(net_poly([vai, ((vai[0] + tay[0]) / 2, (vai[1] + tay[1]) / 2 - 0.4), tay], 2.2, 1.4), TRANG, vien=0.6)
    for j in range(5):
        t = 0.25 + j * 0.18
        x0, y0 = vai[0] + (tay[0] - vai[0]) * t, vai[1] + (tay[1] - vai[1]) * t + 0.8
        long_vu(x0, y0, x0 - 0.8 - s * 0.3, y0 + 3.2 + j * 0.5, 0.7)
    H.khoi(tron(tay[0] + 0.5, tay[1] + 0.2, 0.75, n=8))          # bàn tay (bóng)
    # đầu: mặt để trống — bóng mực, vết đục giấy mảnh ở mép trước tách đầu khỏi tóc
    H.khoi(tron(0.8, -10.4, 2.5, 2.9, n=16, goc=0.2))
    H.khac(cung(0.8, -10.4, 2.5, math.radians(-75), math.radians(55), 8), 0.32, 0.1, het=True)
    H.net([(2.6, -12.4), (3.4, -9.4), (3.0, -6.6)], 0.8, 0.3, muot_n=3)   # lọn tóc mái rủ trước vai
    # chân trần (bóng)
    for x in (-0.6, 2.0):
        H.khoi([(x - 0.7, 10.8), (x + 0.8, 10.8), (x + 1.2, 12.4), (x - 0.8, 12.4)])


def _luoi_lua(H, duong, w):
    """Một lưỡi lửa cáo dài cong (đuôi lửa): thuôn từ gốc rộng w tới ngọn nhọn — vỏ mực, viền trắng điệp ≥ 1 logic, thân LUA_CAO, sống son."""
    S = muot(duong, 5)

    def rong(t, k):
        return (w * (1.0 - t) ** 0.45 + 0.05) * k
    H.khoi(net_poly(S, 0, wfn=lambda t: rong(t, 1.0) + 2.6 * (1.0 - t * 0.55)))
    H.phan(net_poly(S, 0, wfn=lambda t: rong(t, 1.0) + 1.9 * (1.0 - t * 0.6)), TRANG, vien=0.0)
    H.phan(net_poly(S, 0, wfn=lambda t: rong(t, 1.0)), LUA_CAO, vien=0.0)
    H.phan(net_poly(S[:int(len(S) * 0.75)], 0, wfn=lambda t: rong(t, 0.36)), SON, vien=0.0)


def lua_lung(H, nhip=0):
    """Lửa cáo sau lưng bản thật (gốc mảnh = gốc lửa giữa hai bả vai, logic; neo `neo_lua_lung`): BA lưỡi lửa XÒE QUẠT ĐỐI XỨNG sau vai
    và đầu (duyệt mỹ thuật 28/10 mục 4; 03 §4.3 "3 lưỡi lửa màu lửa cáo, viền trắng ngà 1 px") — lưỡi giữa vút thẳng sau đầu, cao vượt
    đỉnh đầu ~30% chiều cao người; hai lưỡi bên chĩa chéo lên qua hai vai. Tô đen thì bóng bản thật có vương miện lửa ba ngọn, bản giả
    không (06 §0.1 câu 2). 3 khung nhấp (đổi độ cong + ngọn, đối xứng) — view lặp 3 Hz."""
    q = (0.0, 1.0, -1.0)[nhip % 3]
    luoi = [
        ([(-1.2, 0.0), (-4.4, -4.6), (-7.6 - q * 0.5, -9.4), (-9.6 - q * 0.9, -13.0), (-11.6 + q * 0.6, -15.6 - q * 0.4)], 4.6),
        ([(1.2, 0.0), (4.4, -4.6), (7.6 + q * 0.5, -9.4), (9.6 + q * 0.9, -13.0), (11.6 - q * 0.6, -15.6 + q * 0.4)], 4.6),
        ([(0.0, 0.0), (q * 0.4, -6.0), (-0.6 * q, -12.0), (0.9 * q, -17.0), (-0.4 * q, -21.0)], 5.6),
    ]
    for duong, w in luoi:
        _luoi_lua(H, duong, w)


# ---------------------------------------------------------------- tờ

CB_TI = 1.15                  # thân Cáo Ba Đuôi ≈ 40 × 36 logic kể tai/đuôi chân (khung 32 × 32 — hình vượt nhẹ như quái thường)
CB_R, CB_DAI = 4.2, 5.2       # đốt đuôi Cáo Ba Đuôi: bán kính vẽ / nửa dài (khung đốt 10 × 10 logic, vẽ chồng mí đốt kề)
HT_TI = 1.9                   # thân Hồ Tinh = thân Cáo Ba Đuôi × 1,9 (≈ 64 × 56 logic kể tai — 03: thân cáo 64 × 48)
HT_R, HT_DAI = 5.2, 6.2       # đốt đuôi Hồ Tinh (khung 12 × 12)


def sinh_cao_ba_duoi():
    manh = [(f"than_{t}", (lambda t: lambda H: cao_than(_Tu(H, ti=CB_TI, nw=1.15), "ba_duoi", t))(t), False)
            for t in ("di_a", "di_b", "vo", "tu_lua", "choang")]
    manh += [("duoi_goc", lambda H: _dot_duoi(H, CB_R, SON, CB_DAI), True),
             ("duoi_giua", lambda H: _dot_duoi(H, CB_R * 0.9, SON, CB_DAI), True),
             ("duoi_chop", lambda H: _dot_duoi(H, CB_R * 0.85, SON, CB_DAI, chop=True), True),
             ("duoi_chop_lua_0", lambda H: _chop_lua(H, CB_R * 0.85, SON, CB_DAI, 0), True),
             ("duoi_chop_lua_1", lambda H: _chop_lua(H, CB_R * 0.85, SON, CB_DAI, 1), True),
             ("duoi_chop_tu", lambda H: _chop_lua(H, CB_R * 0.85, SON, CB_DAI, 2, tu=True), True)]
    return _to_xoay("trum/cao_ba_duoi.png", manh, K, bi_danh={"dau_ngam": "than_di_a"}, **_meta_cao(
        so_duoi=3, khung_than=[32, 32], khung_dot=[10, 10], neo_duoi=[round(-13.0 * CB_TI, 1), round(-1.0 * CB_TI, 1)],
        tu_the={"di": ["than_di_a", "than_di_b"], "vo": "than_vo", "tu_lua": "than_tu_lua", "choang": "than_choang"},
        ghi=("Cáo Ba Đuôi (03 §4.2): thân 32 × 32 + 3 đuôi × 3 đốt 10 × 10. Đòn A (tụ lửa 0,5 s ở 3 đuôi) → than_tu_lua + duoi_chop_tu; "
             "B (vồ chéo, vạch 0,6 s) → than_vo; đâm tường choáng 1 s → than_choang; C (phân thân, khói 0,4 s) → bản giả vẽ y hệt nhưng "
             "chóp đuôi là duoi_chop (KHÔNG lửa)."), mau_hat=["son", "muc"], mau_hat_hex=[SON, MUC]))


def sinh_ho_tinh():
    manh = [(f"than_{t}", (lambda t: lambda H: cao_than(_Tu(H, ti=HT_TI, nw=1.7), "ho_tinh", t))(t), False)
            for t in ("di_a", "di_b", "vo", "tu_lua", "gio_vuot")]
    manh += [("duoi_goc", lambda H: _dot_duoi(H, HT_R, GIAY_TOI, HT_DAI), True),
             ("duoi_giua", lambda H: _dot_duoi(H, HT_R * 0.9, GIAY_TOI, HT_DAI), True),
             ("duoi_chop", lambda H: _dot_duoi(H, HT_R * 0.85, GIAY_TOI, HT_DAI, chop=True), True),
             ("duoi_chop_lua_0", lambda H: _chop_lua(H, HT_R * 0.85, GIAY_TOI, HT_DAI, 0), True),
             ("duoi_chop_lua_1", lambda H: _chop_lua(H, HT_R * 0.85, GIAY_TOI, HT_DAI, 1), True),
             ("duoi_chop_tu", lambda H: _chop_lua(H, HT_R * 0.85, GIAY_TOI, HT_DAI, 2, tu=True), True),
             ("nguoi_a", lambda H: nguoi(H, 0), False), ("nguoi_b", lambda H: nguoi(H, 1), False),
             ("lua_lung_0", lambda H: lua_lung(H, 0), False), ("lua_lung_1", lambda H: lua_lung(H, 1), False),
             ("lua_lung_2", lambda H: lua_lung(H, 2), False)]
    return _to_xoay("trum/ho_tinh.png", manh, K, bi_danh={"dau_ngam": "than_di_a"}, **_meta_cao(
        so_duoi=9, khung_than=[64, 48], khung_dot=[12, 12], neo_duoi=[round(-13.0 * HT_TI, 1), round(-1.0 * HT_TI, 1)],
        tu_the={"di": ["than_di_a", "than_di_b"], "vo": "than_vo", "tu_lua": "than_tu_lua", "gio_vuot": "than_gio_vuot",
                "nguoi": ["nguoi_a", "nguoi_b"]},
        them=dict(nguoi={"khung": [16, 24], "fps": 2, "neo_lua_lung": [round(-0.4 * NG_TI, 1), round(-6.0 * NG_TI, 1)], "lua_lung": ["lua_lung_0", "lua_lung_1", "lua_lung_2"],
                         "lua_hz": 3},
                  ho_tinh_ghi=("Pha 2 D (03 §4.3): bản thật + 2 bản giả đều vẽ nguoi_a/nguoi_b (2 fps), ẩn mọi đốt đuôi; CHỈ bản thật vẽ "
                               "lua_lung_<i> (i = int(t × lua_hz × 3) % 3) TRƯỚC thân (sau lưng) tại neo_lua_lung logic so với tâm (lật theo "
                               "hướng nhìn). Đuôi rụng (đốt máu mất): ẩn đuôi đó (enabled 0) — đuôi rơi thành Cáo Lửa (quai/c2_cao_lua.png).")),
        ghi=("Hồ Tinh chín đuôi (03 §4.3): thân cáo già 64 × 48 + 9 đuôi × 3 đốt 12 × 12. A tụ lửa 0,6 s → than_tu_lua + duoi_chop_tu; "
             "B giơ vuốt 0,5 s → than_gio_vuot; C vồ → than_vo; F bão lửa (tụ ở tâm 0,8 s) → than_tu_lua; pha 2 hóa người → nguoi_*; "
             "chóp đuôi thường là duoi_chop_lua_* (cáo nghìn năm luôn có lửa cáo ở chóp)."),
        mau_hat=["giay_toi", "muc", "lua_cao"], mau_hat_hex=[GIAY_TOI, MUC, LUA_CAO]))


def _meta_cao(so_duoi, khung_than, khung_dot, neo_duoi, tu_the, ghi, mau_hat, mau_hat_hex, them=None):
    m = dict(kieu_than="cao", than_khong_xoay=True, so_duoi=so_duoi, so_dot_duoi=3, khung_than_logic=khung_than, khung_dot_logic=khung_dot,
             neo_duoi_logic=neo_duoi, tu_the=tu_the, fps_than=6,
             duoi_manh={"1": "duoi_goc", "2": "duoi_giua", "3": "duoi_chop", "3_that": ["duoi_chop_lua_0", "duoi_chop_lua_1"],
                        "3_tu": "duoi_chop_tu"},
             fps_lua=6, mau_hat=mau_hat, mau_hat_hex=mau_hat_hex,
             ghi_chu=(ghi + " VIEW (ChainView, kieu_than 'cao'): thân KHÔNG xoay — lật ngang theo e.facing.x (vẽ nhìn phải), tư thế lấy theo "
                      "thuộc tính AI `hinh` (chuỗi: di / vo / tu_lua / choang / gio_vuot / nguoi), không có thì theo e.anim (windup/attack → vo, "
                      "stun → choang, còn lại di). Mảnh chuỗi (Chain): mảnh chính = thân; mỗi đuôi = 3 đốt liên tiếp, id `duoi_<k>_<j>` (j 1..3, "
                      "1 sát thân) hoặc thứ tự [thân, đuôi1 đốt1..3, đuôi2 đốt1..3, ...]. Đốt j xoay theo vector tới cha (j = 1 → thân, còn lại "
                      "→ đốt j − 1), lật dọc khi sang trái. Chóp (j = 3): bản thật duoi_chop_lua_<int(t × fps_lua) % 2>, tụ lửa duoi_chop_tu, bản "
                      "giả (Enemy.vars.gia hoặc kind `<id>_gia`) duoi_chop. neo_duoi_logic = chỗ gốc đuôi trên mông (logic so với tâm thân, nhìn "
                      "phải) — gợi ý cho AI đặt đốt 1. Vẽ: đuôi (chóp → gốc) → thân."))
    if them:
        m.update(them)
    return m


def sinh() -> list:
    return [("trum/cao_ba_duoi.png", sinh_cao_ba_duoi(), 1), ("trum/ho_tinh.png", sinh_ho_tinh(), 1)]


if __name__ == "__main__":
    import time
    t = time.time()
    sinh()
    chung.ghi_khung_json()
    print(f"kg_ho_tinh xong {time.time() - t:.1f} s")
