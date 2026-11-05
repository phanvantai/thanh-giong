#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Trùm chương 5 — Châu Chấu Chúa (trùm phụ, phòng 10) và Yêu Khói Binh (trùm, phòng 20) HD kiểu khắc gỗ (1.2 "Ngựa sắt",
docs/11 §2 #7–#9, §2 #16) → assets/trum/<id>.png + mục khung_hinh.json.

Cả hai dựng kiểu `cao` như Cáo Ba Đuôi (`kg_ho_tinh`, ChainView._add_fox): THÂN phẳng không xoay, lật ngang theo hướng nhìn, tư thế lấy
theo thuộc tính AI `hinh` (CaoChungAI._pose) → `tu_the`; các "đuôi" là chuỗi đốt bám gốc `duoi.neo`, mỗi đốt xoay theo vector tới đốt cha
(+x của mảnh = về phía cha), lật dọc khi sang trái. Chóp (đốt cuối, j = so_dot_duoi): `duoi_manh.3_that` (2 khung, fps_lua), tụ lửa
`3_tu`. Gốc mảnh thân = tâm hitbox (đơn vị vẽ = 1 px logic, k = 4 px/logic, ti_le 0,25).

  chau_chau_chua  CHÂU CHẤU KHỔNG LỒ (sáng tạo, yêu vật sinh từ khói lửa binh đao): đầu + đùi sau MỰC, bụng son khoang mực, khiên ngực
                  gờ gai son (chữ ký "chúa" — gai, không vương miện / biểu tượng triều đại), mắt kép son. Thân 32 × 32 (hb 13) + 2 cánh
                  × 2 đốt 10 × 10 (`chau_chau_chua.json › duoi`): đốt gốc = cánh trước giấy ố chấm mực, đốt chóp = mút cánh + quạt cánh
                  sau lửa cáo gân mực. AI `hinh`: di / vo (vồ, báo 0,8 s) / tu_lua (quạt 7 viên) / choang (đâm tường 1 s) / goi_bay
                  (rung cánh 0,5 s gọi bầy Châu Chấu Lửa).
  yeu_khoi_binh   KHỐI KHÓI ĐEN CUỘN có HAI MẮT LỬA (sáng tạo, §2 #6): đám mây cuộn mực xoắn đục giấy, vài búp khói giấy ố, tàn lửa son;
                  hình dạng MƠ HỒ — không mũ, không giáp, không tay cầm vũ khí, không vai người: KHÔNG thành hình người lính hay vua
                  (§2 #16). Thân 40 × 40 (hb 15) + 3 dải khói × 3 đốt 10 × 10. AI `hinh`: di / tu_lua (báo vòng khói, quạt, sóng khói,
                  loạt) / vo (lao khói) / choang (tản khói sau lao). Hết máu: tan thành khói (`enemy_action "tan_khoi"`; ChainView vỡ mảnh).
Chỉ giấy, mực, son, lửa cáo (trang trí, như chương 2), giấy ố (06 §0.1) — không nhũ, không quầng, không nghệ đậm.

Chạy: python3 tools/sinh_hinh/kg_trum_c5.py  (rồi kg_import.py và GODOT --headless --path . --import)
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image

import chung
import kg_khung as KK
from kg_hinh import Hinh, mat_son  # noqa: F401
from kg_khac import K, cung, muot, net_poly, tron, xoan
from kg_mau import GIAY_TOI, LUA_CAO, MUC, SON, TRANG
from kg_quai_c2 import _lua
from kg_quai_c5 import _chau_chau, _cuon_khoi
from kg_trum import _to_xoay

CCC_TI = 2.4      # Châu Chấu Chúa: châu chấu chuẩn (kg_quai_c5._chau_chau) × 2,4 ≈ 46 × 28 logic (khung thân 32 × 32, hb 13)


# ---------------------------------------------------------------- Châu Chấu Chúa

def ccc_than(H, tu_the="di_a"):
    """Thân châu chấu chúa không cánh (cánh là đốt chuỗi), tâm hitbox ở (0, 0), nhìn phải."""
    a = {"di_a": 0.0, "di_b": -0.03, "vo": 0.16, "tu_lua": -0.06, "choang": -0.22, "goi_bay": 0.0}[tu_the]
    ca, sa = math.cos(a), math.sin(a)
    ox, oy = -1.6, 1.0 + (1.2 if tu_the == "vo" else 0.0)

    def R(x, y):
        return (ox + x * ca - y * sa, oy + x * sa + y * ca)
    if tu_the == "goi_bay":   # rung cánh: cung rung mực sau gốc cánh (cánh thật là đốt chuỗi)
        for j, r in enumerate((6.0, 8.6, 11.2)):
            H.net(cung(-10.0, -4.0, r, math.radians(195), math.radians(255), 8), 0.7 - j * 0.15, 0.2)
    _chau_chau(H, R, CCC_TI, None, lao=tu_the == "vo", chua=True, nhip=2 if tu_the == "tu_lua" else 0,
               chan_dat=tu_the != "vo", buoc=1 if tu_the == "di_b" else 0)
    if tu_the == "choang":   # choáng: ba vòng xoắn mực trên đầu (sao choáng kiểu khắc)
        for j, (x, y) in enumerate(((9.0, -12.0), (13.4, -13.6), (17.0, -11.0))):
            H.net(xoan(x, y, 1.6, 1.3, 18, goc=j * 1.3), 0.45, 0.15)


def ccc_canh(H, chop=False, nhip=0, tu=False):
    """Đốt cánh (+x = về gốc cánh / đốt cha). Gốc: cánh trước giấy ố gân mực chấm mực. Chóp: mút cánh trước + quạt cánh sau lửa cáo."""
    if chop:
        mo = (0.0, 1.4, 0.0)[nhip]
        quat = [(5.0, 0.8)]
        for j in range(8):
            g = math.radians(150 + j * 9.0 + mo * 3)
            r = 12.0 - abs(j - 4) * 0.7
            quat.append((5.0 + math.cos(g) * r, 0.8 + math.sin(g) * r * -1.0 * (0.8 + mo * 0.1)))
        H.phan(muot(quat, 2, kin=True), LUA_CAO, vien=0.75)
        for j in range(1, 8):
            g = math.radians(150 + j * 9.0 + mo * 3)
            r = 11.0 - abs(j - 4) * 0.7
            H.net([(5.0, 0.8), (5.0 + math.cos(g) * r, 0.8 - math.sin(g) * r * (0.8 + mo * 0.1))], 0.32, 0.14)
        vo = muot([(6.6, -2.2), (0.0, -3.0), (-7.6, -2.0), (-9.4, 0.0), (-7.2, 1.6), (6.6, 1.6)], 3, kin=True)
    else:
        vo = muot([(7.4, -2.0), (0.0, -3.2), (-7.4, -2.8), (-7.6, 1.8), (0.0, 2.2), (7.4, 1.4)], 3, kin=True)
    H.phan(vo, GIAY_TOI, vien=0.8)
    H.net([(7.0, -0.2), (-7.0 if chop else -7.4, -0.6)], 0.35, 0.2)
    H.net([(6.0, 0.8), (-6.0, 0.9)], 0.25, 0.15)
    for x, y, r in (((-2.4, -1.6, 0.8), (-5.6, -0.2, 0.7), (1.6, 0.4, 0.6)) if chop else ((-4.0, -1.4, 0.7), (0.0, 0.6, 0.8), (3.8, -1.6, 0.6),
                                                                                              (-5.6, 1.0, 0.55))):
        H.khoi(tron(x, y, r, r * 0.8, n=8))
    H.gach(vo, khoang=1.0, day=0.38, tu=0.62)
    if tu:   # tụ lửa (quạt C): tàn lửa ở mút cánh — chấm lửa cáo viền mực, không quầng
        for j, (x, y) in enumerate(((-11.0, -3.0), (-12.4, 0.6), (-9.6, 3.4), (-13.6, -1.4))):
            H.phan(tron(x, y, 0.75 - 0.1 * (j % 2), n=8), LUA_CAO, vien=0.45)


def sinh_chau_chau_chua():
    manh = [(f"than_{t}", (lambda t: lambda H: ccc_than(H, t))(t), False) for t in ("di_a", "di_b", "vo", "tu_lua", "choang", "goi_bay")]
    manh += [("duoi_goc", lambda H: ccc_canh(H), True),
             ("duoi_chop", lambda H: ccc_canh(H, chop=True), True),
             ("duoi_chop_lua_0", lambda H: ccc_canh(H, chop=True, nhip=0), True),
             ("duoi_chop_lua_1", lambda H: ccc_canh(H, chop=True, nhip=1), True),
             ("duoi_chop_tu", lambda H: ccc_canh(H, chop=True, nhip=0, tu=True), True)]
    return _to_xoay("trum/chau_chau_chua.png", manh, K, bi_danh={"dau_ngam": "than_di_a", "duoi_giua": "duoi_goc"}, **_meta(
        so_duoi=2, so_dot=2, khung_than=[32, 32], neo_duoi=[-10.0, -4.0],
        tu_the={"di": ["than_di_a", "than_di_b"], "vo": "than_vo", "tu_lua": "than_tu_lua", "choang": "than_choang", "goi_bay": "than_goi_bay"},
        duoi_manh={"1": "duoi_goc", "2": "duoi_chop", "3": "duoi_chop", "3_that": ["duoi_chop_lua_0", "duoi_chop_lua_1"], "3_tu": "duoi_chop_tu"},
        fps_lua=10, mau_hat=["son", "muc", "lua_cao"], mau_hat_hex=[SON, MUC, LUA_CAO],
        ghi=("Châu Chấu Chúa (trùm phụ chương 5, sáng tạo — docs/11 §2 #7; tools/sinh_hinh/kg_trum_c5.py): thân 32 × 32 + 2 cánh × 2 đốt 10 × 10 "
             "(đốt 1 = cánh trước, đốt 2 = mút cánh + quạt cánh sau lửa cáo; chóp đập 2 khung ở fps_lua). AI `hinh`: di (2 khung) / vo (vồ 26, "
             "báo 0,8 s) / tu_lua (quạt 7 viên, mút cánh tàn lửa duoi_chop_tu) / choang (đâm tường 1 s, vòng xoắn trên đầu) / goi_bay (rung "
             "cánh 0,5 s gọi bầy Châu Chấu Lửa — cung rung sau gốc cánh).")))


# ---------------------------------------------------------------- Yêu Khói Binh

# Búp khói của thân (x, y, r, màu) — đám cuộn mơ hồ, đỉnh lởm chởm (không vòm mũ, không vai): mực là chính, vài búp giấy ố ở sau.
YKB_BUP = [(-14.0, 4.0, 6.4, GIAY_TOI), (-8.0, -11.0, 6.0, GIAY_TOI), (12.0, 9.0, 5.6, GIAY_TOI),
           (-10.0, 6.0, 7.6, MUC), (0.0, 9.0, 8.4, MUC), (10.0, 4.0, 7.4, MUC), (-4.0, -4.0, 9.6, MUC), (7.0, -7.0, 8.0, MUC),
           (-1.0, -15.0, 5.8, MUC), (13.0, -13.0, 4.4, MUC), (-15.0, -6.0, 5.0, MUC)]


def _mat_lua(H, x, y, r, nghieng=0.25, mo=1.0):
    """Mắt lửa: hạt hạnh nghiêng lửa cáo, viền trắng điệp + vành mực, lõi son, đồng tử mực rạch dọc. mo < 1 = nheo / mờ."""
    def hanh(s):
        pts = []
        for i in range(16):
            t = i / 16 * 2 * math.pi
            px, py = math.cos(t) * r * s, math.sin(t) * r * 0.55 * mo * s
            pts.append((x + px * math.cos(nghieng) - py * math.sin(nghieng), y + px * math.sin(nghieng) + py * math.cos(nghieng)))
        return pts
    H.phan(hanh(1.35), TRANG, vien=0.6)
    H.phan(hanh(1.0), LUA_CAO, vien=0.0)
    H.phan(hanh(0.6), SON, vien=0.0)
    H.khoi([(x - 0.25, y - r * 0.4 * mo), (x + 0.25, y - r * 0.4 * mo), (x + 0.2, y + r * 0.4 * mo), (x - 0.2, y + r * 0.4 * mo)])


def ykb_than(H, tu_the="di_a"):
    """Khối khói cuộn, tâm hitbox ở (0, 0), nhìn phải (mắt lệch về +x)."""
    rng = {"di_a": 0, "di_b": 1, "tu_lua": 2, "vo": 3, "choang": 4}[tu_the]
    to = 1.12 if tu_the == "tu_lua" else 1.0
    bups = []
    for i, (x, y, r, mau) in enumerate(YKB_BUP):
        dx = math.sin(i * 1.7 + rng * 1.1) * (0.9 if tu_the in ("di_a", "di_b") else 0.0)
        dy = math.cos(i * 2.3 + rng * 0.9) * (0.7 if tu_the in ("di_a", "di_b") else 0.0)
        if tu_the == "vo":   # lao: dồn về trước, búp sau kéo dài ra sau
            dx += -0.35 * (x + 16.0) * 0.25 + (4.0 if x > 0 else -4.0 * (1.0 - (x + 16) / 32))
            dy *= 0.6
            y *= 0.8
        if tu_the == "choang":   # tản: búp rời nhau, nhỏ đi
            dx += x * 0.25
            dy += y * 0.25
            r *= 0.82
        bups.append((x * to + dx, y * to + dy, r * to, mau, i))
    # búp giấy ố (sau) → búp mực (trước)
    for x, y, r, mau, i in bups:
        if mau == GIAY_TOI:
            H.phan(tron(x, y, r, r * 0.9, n=18, goc=i), GIAY_TOI, vien=0.8)
            H.net(xoan(x + r * 0.1, y, r * 0.62, 1.2, 20, goc=i * 0.8, chieu=1 if i % 2 else -1), 0.4, 0.12)
            H.gach(tron(x, y, r, r * 0.9, n=18), khoang=1.0, day=0.4, tu=0.4)
    for x, y, r, mau, i in bups:
        if mau == MUC:
            _cuon_khoi(H, x, y, r, chieu=1 if i % 2 else -1, goc=i * 0.9 + rng * 0.4)
    # sợi khói lẻ quấn ngoài (nét mực cong) — đỉnh lởm chởm
    for j, (x0, y0, g) in enumerate(((-6.0, -20.0, -0.6), (6.0, -19.0, 0.5), (16.0, -6.0, 1.2))):
        if tu_the == "choang":
            x0, y0 = x0 * 1.2, y0 * 1.2
        H.net(muot([(x0, y0 + 3.0), (x0 + math.sin(g) * 2.0, y0), (x0 + math.sin(g) * 4.0 + 1.0, y0 - 2.2)], 3), 0.9, 0.2)
    # tàn lửa son lẫn trong khói
    tan = [(-12.0, -1.0), (4.0, 12.0), (-6.0, 13.0), (14.0, -2.0), (-2.0, -21.0)]
    for j, (x, y) in enumerate(tan):
        if tu_the == "tu_lua":   # tụ: tàn lửa xoáy vào sát thân, to hơn
            x, y = x * 0.82, y * 0.82
        H.phan(tron(x, y, 0.8 + (0.35 if tu_the == "tu_lua" else 0.0), n=8), SON, vien=0.4)
    # hai mắt lửa (lệch về trước) — không mũi, không miệng, không mặt người
    ex, ey = 6.0, -5.0
    if tu_the == "vo":
        ex, ey = 9.0, -4.0
    if tu_the == "choang":
        H.phan(tron(ex - 2.8, ey, 0.9, 0.5, n=10), SON, vien=0.35)
        H.phan(tron(ex + 3.4, ey - 0.8, 0.9, 0.5, n=10), SON, vien=0.35)
        return
    mo = {"di_a": 1.0, "di_b": 0.85, "tu_lua": 1.3, "vo": 0.6}[tu_the]
    r = 3.1 if tu_the != "tu_lua" else 3.6
    H.khoi(muot([(ex - 9.0, ey + 1.6), (ex - 4.0, ey - 3.4), (ex + 4.0, ey - 4.4), (ex + 9.4, ey - 1.6), (ex + 6.0, ey + 3.4),
                 (ex - 5.0, ey + 4.0)], 2, kin=True))   # khe khói tối quanh mắt (mắt đọc rõ ở 33 %)
    _mat_lua(H, ex - 4.2, ey + 0.4, r, nghieng=0.32, mo=mo)
    _mat_lua(H, ex + 4.6, ey - 0.8, r, nghieng=-0.32, mo=mo)
    if tu_the == "tu_lua":   # lưỡi lửa liếm ra từ khe khói dưới mắt (miệng lò của khói, không phải miệng người)
        _lua(H, ex + 0.8, ey + 6.0, 1.0, 1, goc=0.25)


def ykb_dai(H, r, chop=False, nhip=0, tu=False, nhat=False):
    """Đốt dải khói (+x = về đốt cha): búp cuộn (gốc mực; nhat = giấy ố, xoắn mực — khói loãng dần ra sau); chóp = hai búp loãng nhỏ
    + sợi xoắn mực mảnh + tàn son (tụ: tàn lửa cáo). Búp tròn chồng mí — đọc là khói tỏa, không thành xúc tu."""
    if not chop:
        H.phan(tron(-r * 0.55, r * 0.35, r * 0.72, r * 0.62, n=14), GIAY_TOI, vien=0.6)
        if nhat:
            H.phan(tron(0.6, 0.0, r, r * 0.9, n=16, goc=0.4), GIAY_TOI, vien=0.7)
            H.net(xoan(0.7, -0.1, r * 0.64, 1.25, 22, goc=0.4, chieu=-1), 0.45, 0.14)
            H.gach(tron(0.6, 0.0, r, r * 0.9, n=16), khoang=1.0, day=0.4, tu=0.5)
        else:
            _cuon_khoi(H, 1.0, 0.0, r, chieu=-1, goc=0.4)
        H.phan(tron(-r * 0.6, -r * 0.7, 0.6, n=8), SON, vien=0.35)
        return
    lac = (0.0, 1.0, 0.0)[nhip] * 1.4 - 0.7
    for x, y, rr in ((2.4, 0.0, r * 0.95), (-2.6, -0.6 + lac * 0.6, r * 0.72)):
        H.phan(tron(x, y, rr, rr * 0.88, n=14, goc=x), GIAY_TOI, vien=0.6)
        H.net(xoan(x + 0.1, y, rr * 0.6, 1.1, 16, goc=nhip + x, chieu=1), 0.38, 0.12)
    H.net(muot([(-4.8, -0.4 + lac * 0.6), (-6.6, 0.6 - lac), (-8.4, -0.4 + lac * 0.4)], 3) + xoan(-9.2, -0.8, 1.2, 1.0, 10, goc=nhip * 1.4),
          0.5, 0.15)
    for j, (x, y) in enumerate(((0.0, -2.8), (-5.0, 2.0)) if not tu else ((0.0, -3.0), (-5.0, 2.4), (-9.0, -2.2), (-3.6, 3.4))):
        H.phan(tron(x, y + lac * 0.4, 0.6 + (0.25 if tu else 0.0), n=8), SON if not tu else LUA_CAO, vien=0.4)


def sinh_yeu_khoi_binh():
    manh = [(f"than_{t}", (lambda t: lambda H: ykb_than(H, t))(t), False) for t in ("di_a", "di_b", "tu_lua", "vo", "choang")]
    manh += [("duoi_goc", lambda H: ykb_dai(H, 5.6), True),
             ("duoi_giua", lambda H: ykb_dai(H, 4.8, nhat=True), True),
             ("duoi_chop", lambda H: ykb_dai(H, 3.6, chop=True), True),
             ("duoi_chop_lua_0", lambda H: ykb_dai(H, 3.6, chop=True, nhip=0), True),
             ("duoi_chop_lua_1", lambda H: ykb_dai(H, 3.6, chop=True, nhip=1), True),
             ("duoi_chop_tu", lambda H: ykb_dai(H, 3.6, chop=True, nhip=0, tu=True), True)]
    return _to_xoay("trum/yeu_khoi_binh.png", manh, K, bi_danh={"dau_ngam": "than_di_a"}, **_meta(
        so_duoi=3, so_dot=3, khung_than=[40, 40], neo_duoi=[-12.0, 2.0],
        tu_the={"di": ["than_di_a", "than_di_b"], "tu_lua": "than_tu_lua", "vo": "than_vo", "choang": "than_choang",
                "tu_khoi": "than_tu_lua", "phun": "than_tu_lua"},
        duoi_manh={"1": "duoi_goc", "2": "duoi_giua", "3": "duoi_chop", "3_that": ["duoi_chop_lua_0", "duoi_chop_lua_1"], "3_tu": "duoi_chop_tu"},
        fps_lua=4, mau_hat=["muc", "giay_toi", "son"], mau_hat_hex=[MUC, GIAY_TOI, SON],
        ghi=("Yêu Khói Binh (trùm chương 5, sáng tạo — docs/11 §2 #8–#9, #16; tools/sinh_hinh/kg_trum_c5.py): khối khói đen cuộn, hai mắt lửa, "
             "hình mơ hồ — không thành hình người lính hay vua. Thân 40 × 40 + 3 dải khói × 3 đốt 10 × 10 (gốc búp mực, giữa búp giấy ố, chóp hai búp "
             "loãng + sợi xoắn, tàn son; tụ = tàn lửa cáo). AI `hinh` (YeuKhoiBinhAI._pose): di (2 khung) / tu_lua (báo vòng khói A, quạt B/B2, sóng khói D, loạt — khói "
             "phồng, mắt mở to, lưỡi lửa) / vo (lao khói C — dồn trước, mắt nheo) / choang (tản khói sau lao — búp rời, mắt tàn). Khoá tu_khoi / "
             "phun trỏ cùng mảnh cho thuộc tính `tu_the` của AI. Hết máu tan thành khói (enemy_action tan_khoi) — không khung chết.")))


# ---------------------------------------------------------------- meta / tờ

def _meta(so_duoi, so_dot, khung_than, neo_duoi, tu_the, duoi_manh, fps_lua, mau_hat, mau_hat_hex, ghi):
    return dict(kieu_than="cao", than_khong_xoay=True, so_duoi=so_duoi, so_dot_duoi=so_dot, khung_than_logic=khung_than,
                khung_dot_logic=[10, 10], neo_duoi_logic=neo_duoi, tu_the=tu_the, fps_than=6, duoi_manh=duoi_manh, fps_lua=fps_lua,
                mau_hat=mau_hat, mau_hat_hex=mau_hat_hex, beta="1.2",
                ghi_chu=(ghi + " VIEW (ChainView, kieu_than 'cao' — như Cáo Ba Đuôi): thân KHÔNG xoay, lật ngang theo e.facing.x (vẽ nhìn phải), "
                         "tư thế theo thuộc tính AI `hinh`, không có thì theo e.anim. Mảnh chuỗi: mảnh chính = thân; mỗi đuôi = so_dot_duoi đốt, id "
                         "`duoi_<k>_<j>` (j 1 sát thân). Đốt j xoay theo vector tới cha, lật dọc khi sang trái; duoi_manh[str(j)] chọn mảnh, chóp "
                         "(j = so_dot_duoi) dùng 3_that (int(t × fps_lua) % 2) / 3_tu khi tụ lửa. neo_duoi_logic = gốc đuôi logic so với tâm thân "
                         "nhìn phải (= duoi.neo của assets/data/trum/<id>.json). Vẽ: đuôi (chóp → gốc) → thân."))


def _hau_ky(rel: str) -> int:
    """06 §2: pixel pha mép quá gần lõi đạn địch (cả sau Ác Mộng) → in đậm về mực (như kg_trum_c4._hau_ky)."""
    p = os.path.join(chung.DIR_ASSETS, rel)
    a = np.asarray(Image.open(p).convert("RGBA")).copy()
    n = KK.giu_cach_dan(a, ac_mong=True)
    if n:
        chung.luu(a, rel)
    return n


def sinh() -> list:
    out = []
    for rel, fn in (("trum/chau_chau_chua.png", sinh_chau_chau_chua), ("trum/yeu_khoi_binh.png", sinh_yeu_khoi_binh)):
        to = fn()
        _hau_ky(rel)
        out.append((rel, to, 1))
    return out


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
