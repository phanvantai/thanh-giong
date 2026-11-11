#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""MÀN META HD kiểu Khắc gỗ & Mực (luồng D, M2; docs/05 §4, docs/06 §0, HUONG.md, khung HUD/UI M1 = mockup_the.png).

Không có chữ trong ảnh (chữ do F vẽ bằng Be Vietnam Pro để dịch được, 05 §8) — TRỪ màn khởi động `khoi_dong.png`
(ảnh tĩnh cho boot splash Android/iOS, không chạy code nào nên chữ phải in sẵn: triện "LẠC LONG QUÂN" + "đang in…").

Xuất assets/ui/man/ (×4, `ti_le` 0,25; mọi toạ độ trong khung_hinh.json bằng px texture, hậu tố `_px`):
  lang_nen.png      cảnh Làng ven biển 1216 × 2496 (= 304 × 624 px logic, cùng cỡ nen_phong): biển + chân trời, bến thuyền (Chọn chương),
                    đình Mặt Trống, lán Lò Đúc, nhà Thư Tịch, sân giữa cho Long Quân đứng, dừa, lưới phơi. Đặt: căn giữa ngang, ĐÁY tờ
                    trùng đáy màn (màn ngắn thì cắt trời phía trên).
  lang_nha.png      4 nhà × 3 trạng thái (mo / khoa / sang) — mỗi khung trùng từng pixel chỗ nhà trên lang_nen (vẽ đè đúng `vi_tri_px`).
  lang_bien.png     biển gỗ treo tên nhà (9-slice, chữ do F) + chấm đỏ "có thứ mới" dùng ui/nut_nho.png › cham_do.
  mat_trong.png     Mặt Trống Đồng 1024 × 1024 (256 logic): 4 vòng hoa văn Đông Sơn (vòng tiếp tuyến, chim Lạc bay, người đội lông chim,
                    tia mặt trời) + 28 ô khắc + mặt trời 14 cánh; khung 1 = mặt trời bừng sáng (đủ 28 ô).
  mat_trong_o.png   ô 128 × 128: hàng 0 trạng thái (khoa / mo / du_tien / dang_chon / khac_xong), hàng 1–4: hình khắc 28 ô (theo id 04 §3).
  lo_duc.png        nền Lò Đúc (lò, bễ, nồi đồng nấu, lửa) 1216 × 1400 + thẻ vũ khí 4 × (mo, khoa, dang_chon) + hình vũ khí lớn 4.
  cho.png           Chợ trong lượt: bảng hàng (thúng + mẹt), ô món 3 trạng thái, thẻ giá, Ông Lão Chài cỡ bảng.
  ket_qua.png       băng THẮNG (chàm + nhũ) / THUA (son + mực), tờ giấy dó kết quả 9-slice, dòng số, thẻ nhỏ "mới".
  hoi_sinh.png      tranh Hồi sinh: Long Quân quỳ giữa nước dâng (3 khung gợn) 816 × 640 (204 × 160 logic), 3 khung xếp dọc.
  chon_chuong.png   3 thẻ chương (giấy theo chương + trùm) × (mo / khoa); chon_chuong_them.png thẻ 4 (1.1.0), dấu ✓ Thường / Ác Mộng, công tắc Thường/Ác Mộng, ô vũ khí.
  thu_tich.png      khung Thư Tịch: trang giấy 9-slice (gáy khâu chỉ), ô trang 3 trạng thái, 5 dải đánh dấu nhóm, 3 nhãn nguồn, khung tranh trang.
  khoi_dong.png     màn khởi động 1080 × 2400: giấy dó + triện son "LẠC LONG QUÂN" + "đang in…" (boot splash; dùng cả cho splash Android).
  khoi_dong_trong.png  cùng ảnh không chữ "đang in…" (F vẽ chữ dịch được khi đã chạy).
Chạy: python3 tools/sinh_hinh/kgd_man.py [ten ...]   (ten ∈ lang, mat_trong, lo_duc, cho, ket_qua, hoi_sinh, chon_chuong, thu_tich, khoi_dong)
Tất định (seed cố định).
"""
from __future__ import annotations

import math
import os
import random
import re
import sys

import numpy as np
from PIL import Image

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import chung  # noqa: E402
import kg_khung as KK  # noqa: E402
import kgd_bieu_tuong as BT  # noqa: E402
import kgd_canh as C  # noqa: E402
import kgd_dao_cu as D  # noqa: E402
from kg_hinh import Hinh, bong_dat  # noqa: E402
from kg_khac import (Bien, K, Tranh, cung, khoi_tron, muot, net_poly, nhieu_muot, rang_cua, run, sao_poly, tron,  # noqa: E402
                     vong_tiep_tuyen, xoan)
from kg_mau import (BAC, CHAM, CHAM_NHAT, CHAM_SANG, GIAY, GIAY_TOI, HANH, LUC, MUC, NGHE, NGHE_NHAT, NHU, NHU_SANG,  # noqa: E402
                    SON, SON_NHAT, THO, TRANG)

TI = 1.0 / K
CHI = "#8C7A58"
LONG_GIAY = "#CDB98C"
DONG = "#B98A3E"          # đồng in: nghệ × giấy ố (bản nghệ in mỏng trên giấy ố) — dùng cho mặt trống, đồ đồng (trong bảng: pha nghệ/giấy)
DONG_TOI = "#7A5A2C"


def _j(o):
    """Đổi số numpy → số Python (json)."""
    if isinstance(o, dict):
        return {k: _j(v) for k, v in o.items()}
    if isinstance(o, (list, tuple)):
        return [_j(v) for v in o]
    if isinstance(o, np.integer):
        return int(o)
    if isinstance(o, np.floating):
        return round(float(o), 3)
    return o


def dang_ky(rel, **kw):
    chung.dang_ky(rel, **_j(kw))


def _phu(tr, fn, bb, mau, a=1.0, mep=0.0):
    m, x0, y0 = tr.mat_na(fn, bb)
    tr.phu(m, x0, y0, mau, a, mep=mep)
    return m, x0, y0


def _nhan(tr, fn, bb, mau, a=1.0, van=0.0, mep=0.0, lo=0.0):
    m, x0, y0 = tr.mat_na(fn, bb)
    tr.nhan(m, x0, y0, mau, a, van=van, mep=mep, lo=lo)
    return m, x0, y0


def _bb_pts(P, pad=8):
    xs = [p[0] for p in P]
    ys = [p[1] for p in P]
    return (min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad)


# ================================================================ đồ dựng chung của Làng

def mai_yen_ngua(H: Hinh, x0, x1, y_mai, cao, vuot=10.0, chim=True, mau=None):
    """Mái nhà sàn Đông Sơn (hình trên trống đồng Ngọc Lũ): mái yên ngựa võng giữa, hai đầu vút cong như mũi thuyền, đầu mái
    có đầu chim; mái là khối MỰC đục nét tranh (sọc lợp) trắng. y_mai = mép dưới mái (đơn vị Bien)."""
    w = x1 - x0
    xm = (x0 + x1) / 2
    top = [(x0 - vuot, y_mai - cao - 9), (x0 - vuot * 0.4, y_mai - cao - 2), (x0 + w * 0.2, y_mai - cao + 2.5), (xm, y_mai - cao + 3.5),
           (x1 - w * 0.2, y_mai - cao + 2.5), (x1 + vuot * 0.4, y_mai - cao - 2), (x1 + vuot, y_mai - cao - 9)]
    bot = [(x1 + vuot * 0.7, y_mai - cao - 4), (x1 + vuot * 0.15, y_mai - 1), (xm, y_mai + 1.2), (x0 - vuot * 0.15, y_mai - 1),
           (x0 - vuot * 0.7, y_mai - cao - 4)]
    P = muot(top, 4) + muot(bot, 4)
    if mau is None:
        H.khoi(P)
    else:
        H.phan(P, mau)
    # sọc lợp (đục trắng chạy dọc theo độ dốc mái)
    n = int(w / 3.2)
    for i in range(1, n):
        t = i / n
        xx = x0 + w * t
        ytop = y_mai - cao + 3.5 - 6 * (abs(t - 0.5) * 2) ** 2.2
        H.khac([(xx, ytop + 1.6), (xx + (t - 0.5) * 2.0, y_mai - 1.4)], 0.42, 0.22, het=True)
    # đường nóc + răng cưa nóc
    nm = muot(top, 4)
    H.khac(nm[2:-2], 0.5, het=True)
    if chim:
        for s, xe in ((-1, x0 - vuot), (1, x1 + vuot)):
            ye = y_mai - cao - 9
            H.net([(xe, ye + 1), (xe + s * 1.2, ye - 3.2), (xe + s * 0.2, ye - 6.0)], 1.5, 1.0, muot_n=3)
            H.khoi(tron(xe + s * 0.2, ye - 6.4, 1.6))
            H.khoi([(xe + s * 1.4, ye - 6.8), (xe + s * 7.5, ye - 5.6), (xe + s * 1.3, ye - 5.6)])
            H.phan(tron(xe + s * 0.4, ye - 6.8, 0.55, n=8), TRANG, vien=0.2)
    return P


def nha_san(tr, cx, cy, k=4.0, rong=1.0, kieu="mat_trong", trang_thai="mo", seed=0, bong=True):
    """Nhà sàn mái yên ngựa (Đông Sơn) trên cột cao, thang lên sàn. cy = chân cột (mặt đất). kieu: 'mat_trong' (đình treo mặt trống
    đồng giữa đầu hồi, cột chim Lạc), 'thu_tich' (nhà chứa thẻ tre: giá cuộn sách, đèn dầu, dải lụa son), trang_thai: mo / khoa
    (cửa liếp đóng, gạch mực phủ — "chưa mở") / sang (viền nghệ dày quanh hình bóng — đang chạm)."""
    T = Bien(cx, cy, k)
    r = rong
    W2 = 30 * r                   # nửa bề ngang thân nhà
    y_san = -16                   # mặt sàn
    y_mai = -38                   # mép dưới mái
    if bong:
        bong_gach_vung(tr, T.ds([(-W2 - 4, 0), (W2 + 6, 0), (W2 + 26, 11), (-W2 + 14, 12)]))
        bong_dat(tr, cx + 4 * k, cy + 1 * k, (W2 + 8) * k, 4 * k, a=0.28)
    H = Hinh(T, 0.85, seed)
    # cột sàn
    for x in (-W2 + 2, -W2 * 0.35, W2 * 0.35, W2 - 2):
        H.net([(x, y_san), (x + 0.3, 0)], 2.2, 2.6)
        H.khac([(x - 0.3, y_san + 2), (x - 0.1, -1.5)], 0.32, het=True)
    # dầm sàn + sàn
    san = [(-W2 - 3, y_san - 2.6), (W2 + 3, y_san - 2.6), (W2 + 3, y_san + 0.8), (-W2 - 3, y_san + 0.8)]
    H.phan(san, GIAY_TOI)
    H.gach(san, khoang=0.9, day=0.38, tu=0.55)
    # thân (vách nứa)
    than = [(-W2, y_mai + 1), (W2, y_mai + 1), (W2, y_san - 2.6), (-W2, y_san - 2.6)]
    H.phan(than, GIAY_TOI if kieu != "thu_tich" else NGHE_NHAT)
    for i in range(1, int(2 * W2 / 3.0)):
        x = -W2 + i * 3.0
        H.khac([(x, y_mai + 2), (x, y_san - 3.2)], 0.22, het=False)
    H.gach(than, khoang=1.0, day=0.4, tu=0.62)
    # cửa giữa
    cw = (11.5 if kieu == "mat_trong" else 8.5) * r
    cua = [(-cw, y_mai + 4), (cw, y_mai + 4), (cw, y_san - 2.6), (-cw, y_san - 2.6)]
    if trang_thai == "khoa":
        H.phan(cua, DONG_TOI)
        for x in (-cw * 0.5, 0, cw * 0.5):
            H.net([(x, y_mai + 4.5), (x, y_san - 3)], 0.5)
        H.net([(-cw - 1.5, (y_mai + y_san) / 2 - 1), (cw + 1.5, (y_mai + y_san) / 2 - 1)], 1.6)   # then cài
    else:
        H.khoi(cua)
    # thang
    H.net([(-4.5, y_san + 0.8), (-6.5, 0.6)], 1.0)
    H.net([(1.5, y_san + 0.8), (-0.5, 0.6)], 1.0)
    for i in range(1, 5):
        t = i / 5
        y = y_san + 0.8 + (0.6 - y_san - 0.8) * t
        H.net([(-4.5 - 2 * t, y), (1.5 - 2 * t, y)], 0.7)
    # mái
    mai_yen_ngua(H, -W2 - 2, W2 + 2, y_mai + 1, 17 * (0.9 + 0.1 * r), vuot=11 * r)
    # chi tiết theo kiểu
    if kieu == "mat_trong":
        # cột chim Lạc hai bên
        for s in (-1, 1):
            x = s * (W2 + 9)
            H.khoi([(x - 1.6, 0), (x + 1.6, 0), (x + 1.2, -30), (x - 1.2, -30)])
            for j in range(4):
                H.khac_poly([(x - 0.9, -6 - j * 6), (x + 0.9, -6 - j * 6), (x, -8.6 - j * 6)], het=True)
            D.chim_lac(H, x, -32, 0.85, lat=s > 0)
    elif kieu == "thu_tich":
        # dải lụa son treo hai bên cửa + đèn dầu nghệ
        for s in (-1, 1):
            x = s * (cw + 5)
            H.phan([(x - 1.6, y_mai + 2.5), (x + 1.6, y_mai + 2.5), (x + 1.3, y_san - 6), (x, y_san - 4.2), (x - 1.3, y_san - 6)], SON, vien=0.5)
        H.phan(tron(W2 - 4, y_san - 7, 1.8, 2.2), NGHE, vien=0.5)
        H.net([(W2 - 4, y_mai + 1.5), (W2 - 4, y_san - 9.2)], 0.4)
    H.in_len(tr)
    # nội thất qua cửa (in sau thân để nằm trên khối mực cửa)
    if trang_thai != "khoa":
        if kieu == "mat_trong":
            yc = (y_mai + y_san) / 2 + 0.4
            D.mat_trong(tr, cx, cy + yc * k, 9.6 * k * r, sang=0.8, quang=False, nhu=True)
        elif kieu == "thu_tich":
            _gia_sach(tr, cx, cy + (y_mai + 5) * k, k, cw * 0.95)


def _gia_sach(tr, cx, y_tren, k, nua_w):
    """Giá thẻ tre trong cửa nhà Thư Tịch: 3 tầng cuộn thẻ (đầu cuộn khắc vòng), một cuộn mở rủ xuống."""
    T = Bien(cx, y_tren, k)
    H = Hinh(T, 0.5)
    for j in range(3):
        y = 2.6 + j * 4.6
        H.net([(-nua_w + 0.6, y + 1.9), (nua_w - 0.6, y + 1.9)], 0.5)
        n = int(nua_w * 2 / 3.0)
        for i in range(n):
            x = -nua_w + 1.6 + i * 3.0
            H.phan(tron(x, y, 1.25, 1.6), NGHE_NHAT if (i + j) % 3 else SON_NHAT, vien=0.35)
            H.net([(x - 0.4, y), (x + 0.4, y)], 0.18)
    H.in_len(tr, nen_giay=False, lo=0.2)


def bong_gach_vung(tr, pts, a=0.62):
    D.bong_gach(tr, pts, khoang=7, day=2.4, a=a)


def lan_lo_duc(tr, cx, cy, k=4.0, trang_thai="mo", pha=0.0, seed=0, bong=True):
    """Lán Lò Đúc: mái yên ngựa thấp trên 4 cột (không vách), lò đúc đá vòm cháy nghệ, bễ da thổi lửa, nồi đồng nấu, đe + búa,
    ống khói mực có khói xoắn (khói cuộn chữ S, không quầng). cy = mặt đất."""
    T = Bien(cx, cy, k)
    W2 = 34
    if bong:
        bong_gach_vung(tr, T.ds([(-W2 - 4, 0), (W2 + 4, 0), (W2 + 24, 11), (-W2 + 16, 12)]))
    chay = trang_thai != "khoa"
    H = Hinh(T, 0.85, seed)
    # cột
    for x in (-W2 + 2, W2 - 2):
        H.net([(x, -34), (x, 0)], 2.0, 2.4)
    # ống khói đá sau mái (in trước để mái che chân ống)
    ong = [(10, -40), (18, -40), (17, -64), (11, -64)]
    H.khoi(ong)
    for j in range(5):
        H.khac([(10.6, -44 - j * 4.4), (17.4, -44 - j * 4.4)], 0.35, het=True)
    mai_yen_ngua(H, -W2, W2, -34, 13, vuot=9, chim=True)
    H.in_len(tr)
    # khói xoắn trên ống (mực loãng, nét cuộn — không quầng)
    if chay:
        T2 = Bien(cx + 14 * k, cy - 66 * k, k)
        H2 = Hinh(T2, 0.0, seed + 1)
        for i, (dx, dy, rr) in enumerate([(0, 0, 3.2), (3.5, -7, 4.2), (-1.5, -15, 5.0), (4, -24, 5.6)]):
            H2.net(xoan(dx, dy, rr, 1.1, 22, goc=pha * 6.28 + i), 0.9, 0.3)
        H2.in_len(tr, nen_giay=False, a_mau=0.6, lo=0.4)
    # lò đúc (lò rèn đá) + đe + nồi đồng
    D.lo_ren(tr, cx - 12 * k, cy - 1 * k, k, chay=chay, sat=chay, rong=1.05)
    D.de_ren(tr, cx + 17 * k, cy + 2 * k, k * 0.62, rong=0.8)
    # bễ da (túi da hai tấm gỗ) cạnh lò
    T3 = Bien(cx - 30 * k, cy - 2 * k, k)
    H3 = Hinh(T3, 0.8)
    be = [(-6, -3), (4, -6), (7, -2.5), (4, 1), (-6, 0)]
    H3.phan(be, DONG_TOI)
    H3.gach(be, khoang=0.9, day=0.38, tu=0.5)
    H3.net([(6, -2.5), (13, -4.5)], 1.0)
    H3.net([(-6, -3.4), (-9, -8)], 0.8)
    H3.in_len(tr)


def thuyen_dong_son(tr, cx, cy, k=4.0, lat=False, dai=1.0, buom=True, nguoi=True, bong=True, seed=0, goc=0.0):
    """Thuyền Đông Sơn LÀNH (trên trống đồng): thân cong mũi đầu chim Lạc, đuôi lông chim, dải tam giác đục, mái chèo,
    buồm son vuông có gạch, người chèo đội lông chim (bóng mực). cx, cy = giữa mạn (mặt nước)."""
    T = Bien(cx, cy, k, lat, goc)
    s = dai
    if bong:
        sh = T.ds([(-44 * s, 1), (44 * s, 1), (38 * s, 8), (-38 * s, 8)])
        D.bong_gach(tr, [(x + 14, y + 8) for x, y in sh], khoang=7, day=2.2, a=0.5)
    H = Hinh(T, 0.9, seed)
    if buom:
        H.net([(2 * s, -4), (4 * s, -40)], 1.3)
        sail = [(-8 * s, -36), (16 * s, -38), (19 * s, -12), (-6 * s, -10)]
        H.phan(sail, SON)
        H.gach(sail, khoang=1.1, day=0.42, tu=0.55)
        for t in (0.33, 0.66):
            H.khac([(-8 * s + 2 * t, -36 + 26 * t), (16 * s + 3 * t, -38 + 26 * t)], 0.35)
        # cờ đuôi nheo
        H.phan([(4 * s, -40), (12 * s, -42), (8 * s, -39.5), (13 * s, -37.5), (4 * s, -37.5)], NGHE, vien=0.45)
    hull = muot([(-44 * s, -15), (-36 * s, -5), (-20 * s, 1), (0, 3), (20 * s, 1), (36 * s, -5), (42 * s, -14), (36 * s, -9), (20 * s, -6),
                 (0, -5), (-20 * s, -6), (-36 * s, -9)], 5, kin=True)
    H.khoi(hull)
    band = [(-34 * s, -6.5), (-20 * s, -2.6), (0, -1.6), (20 * s, -2.6), (34 * s, -6.5)]
    H.khac(band, 0.6, het=True)
    B = muot(band, 6)
    for i in range(2, len(B) - 2, 3):
        x, y = B[i]
        H.khac_poly([(x - 1.3, y + 0.6), (x + 1.3, y + 0.6), (x, y + 2.2)], het=True)
    for x in (-24, -12, 0, 12, 24):
        c = tron(x * s, -0.6 + abs(x) * 0.05 - 3.6, 0.9, n=10)
        H.khac(c + [c[0]], 0.35, het=True)
    # mũi đầu chim Lạc
    H.net([(-44 * s, -15), (-48 * s, -21), (-46 * s, -25)], 2.6, 1.8, muot_n=3)
    hx, hy = -46.5 * s, -25.5
    H.khoi(tron(hx, hy, 2.4))
    H.khoi([(hx - 2, hy - 0.5), (hx - 11.5, hy + 2), (hx - 1.9, hy + 1.3)])
    H.phan(tron(hx + 0.3, hy - 0.5, 0.8, n=8), TRANG, vien=0.3)
    for a in (-60, -40, -20):
        rr = math.radians(a)
        p0 = (42 * s, -14)
        H.net([p0, (p0[0] + math.cos(rr) * 9, p0[1] + math.sin(rr) * 9)], 1.8, 0.4)
    if nguoi:
        rnd = random.Random(seed + 3)
        for x in (-26, -14, 22):
            xx = x * s
            yb = -6.5 + abs(x) * 0.03
            H.khoi(tron(xx, yb - 4.5, 1.6))
            H.khoi([(xx - 1.4, yb - 3.5), (xx + 1.4, yb - 3.5), (xx + 1.2, yb), (xx - 1.2, yb)])
            for j in range(3):
                a = math.radians(-120 + j * 25)
                H.net([(xx, yb - 5.6), (xx + math.cos(a) * 5, yb - 5.6 + math.sin(a) * 5)], 0.7, 0.2)
            H.net([(xx + 1, yb - 2.5), (xx + 4.5, yb + 6 + rnd.uniform(-0.5, 0.5))], 0.55)
    H.in_len(tr)


def cau_tau(tr, x0, y0, x1, y1, k=4.0, rong=8.0, seed=0):
    """Cầu tàu gỗ (ván ngang + cọc) từ (x0, y0) ra (x1, y1), px ảnh. rong theo đơn vị logic."""
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    w = rong * k / 2
    P = [(x0 + nx * w, y0 + ny * w), (x1 + nx * w, y1 + ny * w), (x1 - nx * w, y1 - ny * w), (x0 - nx * w, y0 - ny * w)]
    D.bong_gach(tr, [(x + 16, y + 14) for x, y in P], khoang=7, day=2.2, a=0.55)
    rnd = random.Random(seed)
    # cọc
    n = int(L / (12 * k)) + 1
    for i in range(n + 1):
        t = i / n
        for s in (-1, 1):
            cx_, cy_ = x0 + dx * t + nx * w * s * 0.92, y0 + dy * t + ny * w * s * 0.92
            _nhan(tr, lambda v, a=cx_, b=cy_: v.duong([(a, b), (a + 2, b + 26)], 9), (cx_ - 12, cy_ - 8, cx_ + 14, cy_ + 34), MUC, 1.0, mep=0.3)
    _nhan(tr, lambda v: v.poly(P), _bb_pts(P), GIAY_TOI, 0.9, van=0.5)

    def van(v):
        m = int(L / (3.2 * k))
        for i in range(m + 1):
            t = i / m
            a = (x0 + dx * t + nx * w, y0 + dy * t + ny * w)
            b = (x0 + dx * t - nx * w, y0 + dy * t - ny * w)
            v.duong([a, (b[0] + rnd.uniform(-2, 2), b[1] + rnd.uniform(-2, 2))], 2.6)
        v.duong(P + [P[0]], 4.0)
    _nhan(tr, van, _bb_pts(P, 10), MUC, 1.0, mep=0.3, lo=0.4)


def dua(tr, cx, cy, k=4.0, lat=False, cao=60, seed=0):
    """Cây dừa: thân cong khoanh đốt (khối mực đục vòng), tán lá dừa mực, chùm quả nghệ. cy = gốc."""
    rnd = random.Random(seed)
    s = -1 if lat else 1
    T = Bien(cx, cy, k)
    D.bong_gach(tr, T.ds([(-3, 0), (4, 0), (30, 12), (24, 14)]), khoang=7, day=2.2, a=0.5)
    H = Hinh(T, 0.8, seed)
    spine = [(s * (cao * 0.25 * (t ** 1.6)), -cao * t) for t in [i / 10 for i in range(11)]]
    H.net(spine, 3.2, 2.2, muot_n=3)
    S = muot(spine, 3)
    for i in range(2, len(S) - 1, 2):
        x, y = S[i]
        H.khac([(x - 1.3, y), (x + 1.3, y + 0.5)], 0.35, het=True)
    tx, ty = spine[-1]
    for j in range(3):
        H.phan(tron(tx + (j - 1) * 2.2, ty + 2.4, 1.7), NGHE, vien=0.5)
    H.in_len(tr)
    for i in range(7):
        a = -math.pi / 2 + (i - 3) * 0.52 + rnd.uniform(-0.12, 0.12)
        D.la_dua(tr, cx + tx * k, cy + ty * k, k, goc=a, dai=rnd.uniform(26, 34), seed=seed + i, cong=0.5 if abs(i - 3) > 1 else 0.25)


# ================================================================ Làng: cảnh nền

LW, LH = 304 * 4, 624 * 4          # tờ cảnh (px)
LX = 17 * 4                         # cột tờ ứng với x = 0 của màn 270 logic
SHORE_Y = 262                       # mép biển (px logic ở giữa)

# Vị trí 4 nhà (px logic trên tờ; x tính trên tờ 304 rộng). cy = mặt đất. Chọn để: đọc được ở 270 × 480 (cắt 144 logic trời),
# không trùng dải HUD trên (40 logic + đệm) và dải ô dưới (F vẽ lưới 2 × 4 ở 96 logic cuối), sân giữa trống cho Long Quân.
NHA = {
    "chon_chuong": {"loai": "thuyen", "cx": 150, "cy": 246, "ti": 1.3, "tam_bien": [150, 196]},
    "mat_trong": {"loai": "nha_san", "kieu": "mat_trong", "cx": 74, "cy": 372, "rong": 1.0, "ti": 1.42, "tam_bien": [74, 384]},
    "lo_duc": {"loai": "lo_duc", "cx": 236, "cy": 440, "ti": 1.38, "tam_bien": [236, 452]},
    "thu_tich": {"loai": "nha_san", "kieu": "thu_tich", "cx": 76, "cy": 516, "rong": 0.92, "ti": 1.36, "tam_bien": [76, 448]},
}
LQ_DUNG = (164, 500)               # chỗ Long Quân đứng (chân, px logic tờ)


def _ve_nha(tr, ten, trang_thai="mo", pha=0.0, bong=True):
    n = NHA[ten]
    cx, cy = n["cx"] * K, n["cy"] * K
    k = K * n.get("ti", 1.0)
    if n["loai"] == "nha_san":
        nha_san(tr, cx, cy, k, n.get("rong", 1.0), n["kieu"], trang_thai, seed=sum(map(ord, ten)) % 97, bong=bong)
    elif n["loai"] == "lo_duc":
        lan_lo_duc(tr, cx, cy, k, trang_thai, pha, bong=bong)
    else:
        thuyen_dong_son(tr, cx, cy, k, lat=False, dai=1.05, buom=trang_thai != "khoa", seed=11, bong=bong)


def lang_nen(seed=20261020) -> tuple[np.ndarray, dict]:
    tr = Tranh(LW, LH, ss=2, seed=seed % 997 + 11, giay=GIAY, toi_mep=0.10)
    yy = np.arange(LH, dtype=np.float32)[:, None]
    xx = np.arange(LW, dtype=np.float32)[None, :]
    n = nhieu_muot(LH, LW, 30, seed + 1)
    # mép biển: bờ lượn chéo nhẹ (cao bên trái), mũi cát nhô ra chỗ bến
    bo = (SHORE_Y + 10 * np.sin(xx / LW * 5.2 + 0.6) - (xx / LW - 0.5) * 26 + (n - 0.5) * 18) * K
    bien = (yy < bo).astype(np.float32)
    bien = C.mem(bien, 3.0)
    cat = 1 - bien
    C.in_cat(tr, cat, seed + 2, 0.7)
    C.in_nuoc(tr, bien, seed + 3, sau=True, xa_tren=(0, 220 * K))
    # chân trời: mảng mực xa + mặt trời trống đồng (nhũ hạn chế: chỉ vành) + đảo xa
    hz = 64 * K
    m_xa = np.clip((hz + 10 - yy) / 10, 0, 1) * np.ones((1, LW), np.float32)
    C.in_vung(tr, m_xa, GIAY, 1.0, kieu="phu")
    C.in_vung(tr, m_xa, NGHE_NHAT, 0.35, van=0.3)
    D.mat_trong(tr, 226 * K, 40 * K, 17 * K, sang=0.5, quang=True)
    _nhan(tr, lambda v: v.duong([(0, hz), (LW, hz)], 5), (0, hz - 10, LW, hz + 10), MUC, 1.0, mep=0.3)
    # đảo xa (núi mực có vân dọc) trên chân trời
    for (x0, w, h) in ((18, 70, 22), (96, 40, 12), (268, 48, 16)):
        P = [(x0 * K, hz)] + [((x0 + w * t) * K, hz - h * K * (math.sin(math.pi * t) ** 0.8) * (0.85 + 0.15 * math.sin(t * 17)))
                               for t in [i / 16 for i in range(1, 16)]] + [((x0 + w) * K, hz)]
        _nhan(tr, lambda v, P=P: v.poly(P), _bb_pts(P), MUC, 0.95, mep=0.3, lo=0.3)
        _phu(tr, lambda v, P=P, x0=x0, w=w: [v.net([((x0 + w * t) * K, hz - 3), ((x0 + w * t + 2) * K, hz - (6 + 6 * math.sin(math.pi * t)) * K)],
                                                     2.6, 0.6) for t in (0.3, 0.45, 0.6, 0.72)], _bb_pts(P), TRANG, 0.55)
    # chim Lạc bay xa (bầy 5)
    Tb = Bien(0, 0, K)
    Hb = Hinh(Tb, 0.6)
    for (x, y, s) in ((40, 26, 0.7), (58, 18, 0.55), (74, 30, 0.6), (150, 14, 0.5), (168, 22, 0.45)):
        D.chim_lac(Hb, x, y, s, lat=True)
    Hb.in_len(tr, nen_giay=False)
    # thuyền xa
    thuyen_dong_son(tr, 118 * K, 104 * K, K * 0.42, lat=True, dai=0.9, nguoi=True, bong=False, seed=5)
    thuyen_dong_son(tr, 40 * K, 150 * K, K * 0.55, lat=False, dai=0.9, nguoi=True, bong=False, seed=6)
    # bọt bờ
    C.in_bot_bo(tr, bien, seed + 4, day=20.0)
    # đường đất nện (giấy ố mép run + chấm in) nối bến → sân → các nhà: cho cảnh có trục, mắt đi theo
    duong_dat(tr, [(206, 300), (186, 340), (168, 392), (164, 440), (164, 500), (150, 560), (140, 624)], 16, seed + 6)
    duong_dat(tr, [(166, 420), (128, 404), (96, 388)], 11, seed + 7)
    duong_dat(tr, [(166, 470), (204, 462), (228, 452)], 11, seed + 8)
    duong_dat(tr, [(160, 506), (118, 518), (100, 522)], 10, seed + 9)
    # cầu tàu: từ bãi ra nước cạnh thuyền Chọn chương
    cau_tau(tr, 210 * K, 304 * K, 218 * K, 214 * K, K, 11.0, seed + 5)
    # thuyền thúng trên nước + thuyền thúng kéo lên cát
    D.thuyen_thung(tr, 262 * K, 232 * K, K * 0.9, seed + 31)
    D.thuyen_thung(tr, 262 * K, 318 * K, K * 1.0, seed + 32)
    # đá ghềnh mép biển (khối 3/4 thấp)
    for (x, y, rx, ry, s_) in ((24, 286, 15, 8, 1), (44, 296, 8, 5, 2), (292, 270, 13, 7, 3), (116, 290, 6, 3.5, 4), (280, 284, 6, 3.5, 5)):
        D.da_nho(tr, x * K, y * K, rx * K, ry * K, seed + 40 + s_, cao=14)
    # nhà nền (không bấm): túp lều nhỏ mái yên ngựa sau đường, cho làng đông
    for (x, y, ti, sd) in ((150, 322, 0.62, 1), (290, 372, 0.58, 2), (20, 446, 0.55, 3)):
        nha_san(tr, x * K, y * K, K * ti, 0.8, "nen", "mo", seed=sd)
    # giàn phơi cá + lưới phơi + thừng + gỗ trôi + vỏ sò
    gian_phoi_ca(tr, 128 * K, 470 * K, K, seed + 12)
    D.luoi_phoi(tr, 222 * K, 506 * K, 290 * K, 548 * K, K, seed + 13)
    D.luoi_chai(tr, 112 * K, 344 * K, K * 0.85, lat=True, rong=0.85)
    D.cuon_thung(tr, 196 * K, 316 * K, K * 0.9, seed + 14)
    D.go_troi(tr, 70 * K, 300 * K, K, goc=0.25, dai=1.2, seed=seed + 15)
    D.vo_so_vun(tr, 240 * K, 300 * K, K, seed + 16)
    D.vo_so_vun(tr, 34 * K, 574 * K, K, seed + 17)
    for (x, y) in ((196, 360), (203, 366), (118, 556), (276, 474), (282, 480)):
        _vo_sanh(tr, x * K, y * K, K, seed + x)
    # bếp lửa sân giữa (quầng nghệ cục bộ) — điểm ấm của làng, cạnh chỗ Long Quân
    D.lo_lua(tr, 200 * K, 494 * K, K, seed + 9, lua=True)
    # nhà (theo y để xếp đúng trước sau)
    for ten in sorted(NHA, key=lambda t: NHA[t]["cy"]):
        _ve_nha(tr, ten, "mo")
    # dừa: trái trên bờ, phải dưới (khung hình)
    dua(tr, 10 * K, 318 * K, K, lat=False, cao=74, seed=seed + 20)
    dua(tr, 296 * K, 338 * K, K, lat=True, cao=62, seed=seed + 21)
    dua(tr, 300 * K, 600 * K, K, lat=True, cao=96, seed=seed + 22)
    # cột chim Lạc ở đầu làng (bên phải sân, cạnh đường)
    D.cot_chim(tr, 138 * K, 432 * K, K, lat=True, cao=42)
    # tiền cảnh: lá dừa chéo hai góc dưới + mép giấy tối
    tr2 = Tranh(LW, LH, ss=2, seed=seed % 991 + 5, giay=None, toi_mep=0.0)
    for (x, y, g, L) in ((-6, 610, -0.55, 64), (-10, 560, -0.15, 50), (310, 606, -2.55, 66), (314, 556, -2.95, 52)):
        D.la_dua(tr2, x * K, y * K, K, goc=g, dai=L, seed=int(x * 3 + y))
    a = tr2.a[..., None]
    tr.img = tr.img * (1 - a) + tr2.img * a
    meta = {}
    return tr.rgba(), meta


def duong_dat(tr, pts_logic, rong, seed):
    """Đường đất nện trên cát: mảng giấy ố (mép run theo nhiễu) + chấm in thưa + nét mực đứt hai mép. pts_logic: đường giữa."""
    P = [(x * K, y * K) for x, y in pts_logic]
    S = muot(P, 6)
    rnd = random.Random(seed)
    w = rong * K / 2

    def f(v):
        for i in range(len(S) - 1):
            v.duong([S[i], S[i + 1]], 2 * w * rnd.uniform(0.85, 1.1))
    m = C.ve_ca_to(tr, f, 2)
    m = C.mem(m, 2.0, nhieu_muot(tr.h, tr.w, 6, seed), 0.35)
    C.in_vung(tr, m, GIAY_TOI, 0.55, van=0.3)
    C.in_vung(tr, C.cham_in(tr, m, seed + 1, 11.0, 1.0, 2.0), MUC, 0.25, lo=0.25)


def gian_phoi_ca(tr, cx, cy, k=4.0, seed=0):
    """Giàn phơi cá: hai cọc chữ X, sào ngang, 6 con cá khô treo (bóng mực, mắt đục trắng). cy = chân."""
    T = Bien(cx, cy, k)
    D.bong_gach(tr, T.ds([(-16, 0), (16, 0), (30, 9), (-4, 10)]), khoang=7, day=2.2, a=0.5)
    H = Hinh(T, 0.8, seed)
    for x in (-15, 15):
        H.net([(x - 3, 0), (x + 2, -22)], 1.1)
        H.net([(x + 3, 0), (x - 2, -22)], 1.1)
    H.net([(-19, -20), (19, -20.5)], 1.2)
    rnd = random.Random(seed)
    for i in range(6):
        x = -11.5 + i * 4.6
        L = rnd.uniform(7.5, 9.5)
        H.net([(x, -20), (x, -18.2)], 0.3)
        fish = [(x, -18), (x + 1.7, -18 + L * 0.3), (x + 1.1, -18 + L * 0.8), (x + 2.2, -18 + L + 1.4), (x, -18 + L), (x - 2.2, -18 + L + 1.4),
                (x - 1.1, -18 + L * 0.8), (x - 1.7, -18 + L * 0.3)]
        H.phan(muot(fish, 2, kin=True), DONG_TOI if i % 2 else None, vien=0.5)
        H.khac([(x, -17), (x, -18 + L * 0.75)], 0.22, het=True)
        H.phan(tron(x, -16.6, 0.45, n=8), TRANG, vien=0.0)
    H.in_len(tr)


def _vo_sanh(tr, cx, cy, k, seed=0):
    T = Bien(cx, cy, k)
    bong_dat(tr, cx + 1 * k, cy, 5 * k, 1.8 * k, a=0.3)
    H = Hinh(T, 0.7, seed)
    body = muot([(-3.6, 0), (-4.6, -4), (-3.4, -7.4), (-1.6, -8.4), (1.6, -8.4), (3.4, -7.4), (4.6, -4), (3.6, 0)], 3, kin=True)
    H.phan(body, DONG_TOI)
    H.gach(body, khoang=0.9, day=0.38, tu=0.5)
    H.khoi([(-1.9, -8.2), (1.9, -8.2), (1.6, -9.8), (-1.6, -9.8)])
    H.khac([(-3.8, -5), (3.8, -5)], 0.3, het=True)
    H.in_len(tr)


# ================================================================ Mặt Trống Đồng (04 §3, 05 §4.9)

MT = 1024                      # tờ mặt trống (px) = 256 px logic
MT_C = MT / 2
# vòng (từ ngoài vào) — bán kính tâm ô (px), số ô, góc lệch đầu (rad), dải hoa văn [r_trong, r_ngoai]
MT_VONG = [
    {"r": 424, "n": 8, "lech": -math.pi / 2, "dai": (376, 470), "hoa_van": "vong_tiep_tuyen", "o_r": 46},
    {"r": 322, "n": 8, "lech": -math.pi / 2 + math.pi / 8, "dai": (272, 372), "hoa_van": "chim_lac", "o_r": 46},
    {"r": 220, "n": 8, "lech": -math.pi / 2 + math.pi / 8, "dai": (172, 268), "hoa_van": "nguoi_long_chim", "o_r": 46},
    # review chéo M2: ô vòng 4 bán kính 46 ở r = 128 trải 82–174, tràn dải 90–168, chạm mũi sao 14 cánh → vòng 3 + 4 thành cụm 12 đĩa
    # đen sát nhau, không đọc ra 4 vòng đồng tâm (04 §3). Ô vòng 4 thu còn 34 (r 94–162, nằm trong dải; tests/test_hinh_man.gd).
    {"r": 128, "n": 4, "lech": -math.pi / 4, "dai": (90, 168), "hoa_van": "tia_mat_troi", "o_r": 34},
]
MT_O_R = 46                    # bán kính hốc ô vòng 1–3 (px) — ô 24 logic = 96 px; khung mat_trong_o vẽ theo cỡ này (vòng 4: × o_r / 46)
MT_ID = [
    ["mt_mau", "mt_cong", "mt_toc_danh", "mt_toc_chay", "mt_giap", "mt_hoi_phong", "mt_nhat_so", "mt_chi_mang"],
    ["mt_doi_the", "mt_khoi_dau", "mt_long_khi_dau", "mt_phuc_mieu", "mt_cho_re", "mt_sat_trum", "mt_rua_che", "mt_ne_sat"],
    ["mt_the_than", "mt_bon_the", "mt_rong_lau", "mt_mau_lon", "mt_cong_lon", "mt_hoi_trum_phu", "mt_tinh_anh_so", "mt_cho_them"],
    ["mt_long_mach", "mt_ngu_hanh", "mt_trong_ho_menh", "mt_long_huyet"],
]


def mt_tam_o(vong: int, i: int) -> tuple[float, float]:
    V = MT_VONG[vong]
    a = V["lech"] + i * 2 * math.pi / V["n"]
    return MT_C + math.cos(a) * V["r"], MT_C + math.sin(a) * V["r"]


def _goc_o(vong: int) -> list[float]:
    V = MT_VONG[vong]
    return [V["lech"] + i * 2 * math.pi / V["n"] for i in range(V["n"])]


def _xa_o(vong, a, r_px, pad=10):
    """Góc a (rad) trên vòng `vong` có nằm ngoài hốc ô (cộng lề) không — hoa văn chừa chỗ cho ô."""
    for a0 in _goc_o(vong):
        d = math.atan2(math.sin(a - a0), math.cos(a - a0))
        if abs(d) * r_px < MT_VONG[vong]["o_r"] + pad:
            return False
    return True


def mat_trong_nen(tr):
    """Mặt trống Đông Sơn (kiểu Ngọc Lũ) in khắc gỗ: đồng = bản nghệ vân gỗ trên giấy ố, hoa văn = bản mực; 4 dải: vòng tròn tiếp
    tuyến có chấm (vòng 1), chim Lạc bay (vòng 2), người đội lông chim (vòng 3), tia mặt trời tam giác (vòng 4); tâm mặt trời 14 cánh,
    giữa các cánh là tam giác gạch. Hốc ô (28) đục sẵn; hình khắc từng ô là tờ riêng (mat_trong_o)."""
    c = MT_C
    bb = (0, 0, MT, MT)
    R = 506
    _phu(tr, lambda v: v.tron(c, c, R), bb, GIAY_TOI, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, R), bb)
    tr.nhan(m, x0, y0, NGHE, 0.78, van=0.35)
    tr.nhan(m, x0, y0, "#C9B98F", 0.25, van=1.0)

    def ria(v):
        for k_ in range(6):
            v.vong(c, c, R - 3 - k_ * 5, 2.2 - k_ * 0.25)
    _nhan(tr, ria, bb, MUC, 0.55, mep=0.3)

    def hoa_van(v):
        v.vong(c, c, 500, 7)
        v.vong(c, c, 480, 3.5)
        for i in range(120):
            a0, a1, a2 = i / 120 * 6.2832, (i + 0.5) / 120 * 6.2832, (i + 1) / 120 * 6.2832
            v.poly([(c + math.cos(a0) * 480, c + math.sin(a0) * 480), (c + math.cos(a1) * 494, c + math.sin(a1) * 494),
                    (c + math.cos(a2) * 480, c + math.sin(a2) * 480)])
        for r0 in (372, 268, 168, 90):
            v.vong(c, c, r0 + 4, 3.0)
            v.vong(c, c, r0 - 6, 2.0)
            n = int(2 * math.pi * r0 / 9)
            for i in range(n):
                a = i / n * 6.2832
                v.duong([(c + math.cos(a) * (r0 - 4), c + math.sin(a) * (r0 - 4)), (c + math.cos(a) * (r0 + 2), c + math.sin(a) * (r0 + 2))], 1.6)
        for rr, rc, nn in ((452, 13, 96), (400, 12, 84)):
            for i in range(nn):
                a = i / nn * 6.2832
                if not _xa_o(0, a, 424, 8):
                    continue
                x, y = c + math.cos(a) * rr, c + math.sin(a) * rr
                v.vong(x, y, rc, 3.0)
                v.tron(x, y, rc * 0.32)
                a2 = (i + 0.5) / nn * 6.2832
                if _xa_o(0, a2, 424, 8) and _xa_o(0, (i + 1) / nn * 6.2832, 424, 8):
                    v.duong([(c + math.cos(a2) * (rr + rc * 0.8), c + math.sin(a2) * (rr + rc * 0.8)),
                             (c + math.cos(a2 + 0.02) * (rr - rc * 0.8), c + math.sin(a2 + 0.02) * (rr - rc * 0.8))], 2.4)
        for i in range(150):
            a = i / 150 * 6.2832
            if _xa_o(2, a, 220, 12):
                v.tron(c + math.cos(a) * 178, c + math.sin(a) * 178, 2.6)
        for i in range(28):
            a = i / 28 * 6.2832
            if not _xa_o(3, a, 128, 6):
                continue
            w = 0.075
            v.poly([(c + math.cos(a - w) * 96, c + math.sin(a - w) * 96), (c + math.cos(a) * 162, c + math.sin(a) * 162),
                    (c + math.cos(a + w) * 96, c + math.sin(a + w) * 96)])
        v.poly(sao_poly(c, c, 14, 84, 26))
    _nhan(tr, hoa_van, bb, MUC, 1.0, mep=0.3, lo=0.35)

    def gach_sao(v):
        for i in range(14):
            a = -math.pi / 2 + (i + 0.5) / 14 * 6.2832
            p = [(c + math.cos(a - 0.17) * 30, c + math.sin(a - 0.17) * 30), (c + math.cos(a) * 80, c + math.sin(a) * 80),
                 (c + math.cos(a + 0.17) * 30, c + math.sin(a + 0.17) * 30)]
            for t in (0.35, 0.55, 0.75):
                q0 = (p[0][0] + (p[1][0] - p[0][0]) * t, p[0][1] + (p[1][1] - p[0][1]) * t)
                q1 = (p[2][0] + (p[1][0] - p[2][0]) * t, p[2][1] + (p[1][1] - p[2][1]) * t)
                v.duong([q0, q1], 1.6)
    _nhan(tr, gach_sao, bb, MUC, 0.8)
    _phu(tr, lambda v: v.tron(c, c, 24), bb, NGHE_NHAT, 1.0)
    _nhan(tr, lambda v: (v.vong(c, c, 24, 4), v.tron(c, c, 9)), bb, MUC, 1.0)
    # vòng 2: chim Lạc bay ngược chiều kim đồng hồ (mỏ dài, mào, cánh xoè, đuôi lông) — một con giữa mỗi cặp ô
    for j in range(8):
        a = MT_VONG[1]["lech"] + math.pi / 8 + j * math.pi / 4
        x, y = c + math.cos(a) * 322, c + math.sin(a) * 322
        T = Bien(x, y, 2.6, goc=a - math.pi / 2)
        H = Hinh(T, 0.0)
        _chim_bay(H)
        H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    # vòng 3: người đội lông chim (đoàn múa) — hai người giữa mỗi cặp ô, đầu hướng ra ngoài
    for j in range(8):
        for d in (0.0,):
            a = MT_VONG[2]["lech"] + math.pi / 8 + j * math.pi / 4 + d
            x, y = c + math.cos(a) * 220, c + math.sin(a) * 220
            T = Bien(x, y, 2.7, goc=a + math.pi / 2)
            H = Hinh(T, 0.0)
            _nguoi_long_chim(H, j * 2 + (d > 0))
            H.in_len(tr, nen_giay=False, lech=(0, 0), lo=0.3)
    for vg, V in enumerate(MT_VONG):
        for i in range(V["n"]):
            x, y = mt_tam_o(vg, i)
            _o_hoc(tr, x, y, V["o_r"])


def _o_hoc(tr, x, y, r=MT_O_R):
    bb = (x - r - 10, y - r - 10, x + r + 10, y + r + 10)
    _nhan(tr, lambda v: v.tron(x, y, r + 6), bb, MUC, 1.0, mep=0.3)
    m, x0, y0 = _phu(tr, lambda v: v.tron(x, y, r - 2), bb, GIAY_TOI, 1.0)
    tr.nhan(m, x0, y0, NGHE, 0.62, van=0.4)
    tr.nhan(m, x0, y0, DONG_TOI, 0.25, van=0.3)
    _nhan(tr, lambda v: v.vong(x, y, r - 9, 2.2), bb, MUC, 0.7)
    # gạch dưới-phải trong hốc (lõm: ánh sáng trên-trái → bóng phía trên-trái của lòng hốc)
    tr.gach(lambda v: v.poly([(x - r, y - r), (x + r * 0.2, y - r), (x - r, y + r * 0.2)]), bb, goc=-0.785, khoang=6, day=1.6, a=0.45)


def _chim_bay(H: Hinh):
    """Chim Lạc bay (hình trên trống Ngọc Lũ): thân thoi, mỏ rất dài, mào lông, cánh xoè hai bên, đuôi dài chẻ. Vẽ nằm ngang, đầu +x."""
    H.khoi(muot([(-8, 0), (0, -2.6), (6, -1.4), (8, 0), (6, 1.4), (0, 2.6)], 3, kin=True))
    H.net([(7.5, -0.4), (22, 0.6)], 1.2, 0.2)          # mỏ dài
    H.net([(5, -1.6), (3, -6), (-1, -7.5)], 0.9, 0.3, muot_n=3)   # mào
    H.khoi([(-1, -2), (4, -2), (-4, -11), (-8, -12)])   # cánh trên
    H.khoi([(-1, 2), (4, 2), (-4, 11), (-8, 12)])       # cánh dưới
    for s in (-1, 1):
        H.net([(-7.5, 0), (-17, s * 4.5)], 1.1, 0.25)
    H.net([(-7.5, 0), (-18, 0)], 1.0, 0.25)
    H.khac([(-3, -6.5), (-1, -3)], 0.35, het=True)
    H.khac([(-3, 6.5), (-1, 3)], 0.35, het=True)
    H.khac(tron(4.6, -0.5, 0.7, n=8), 0.3, het=True)


def _nguoi_long_chim(H: Hinh, i: int):
    """Người đội mũ lông chim (vũ công Đông Sơn): thân khối mực, mũ lông cao toả ngược, tay cầm khí cụ (lao / khèn) — đứng, đầu −y."""
    H.khoi(muot([(-2.6, 8), (-3.2, 0), (-2, -4), (2, -4), (3.2, 0), (2.6, 8)], 3, kin=True))   # áo lông
    H.khoi(tron(0, -6.2, 2.2))
    for j in range(5):                                # mũ lông chim toả về sau
        a = math.radians(-150 + j * 18)
        H.net([(0.5, -8), (0.5 + math.cos(a) * 11, -8 + math.sin(a) * 11)], 0.9, 0.2)
    H.net([(-2.4, 8), (-3.5, 13)], 1.0)
    H.net([(2.4, 8), (3.5, 13)], 1.0)
    if i % 2:
        H.net([(2.8, -2), (7, -5), (8, -11)], 0.6)     # lao
    else:
        H.net([(2.8, -1), (6.5, 1.5)], 0.9)           # khèn
        H.khoi(tron(7, 1.8, 1.4))
    H.khac([(-1.6, 0), (1.6, 0)], 0.3, het=True)
    H.khac([(-1.8, 3.5), (1.8, 3.5)], 0.3, het=True)


def mt_glyph(id_: str):
    """Hình khắc 28 ô Mặt Trống (đơn vị [-1, 1]) dựng từ nét nguyên thuỷ của bộ biểu tượng (kgd_bieu_tuong) — cùng một luật."""
    G = BT.Glyph()
    if id_ == "mt_mau":
        BT.tim(G, 0, 0.05, 0.9)
    elif id_ == "mt_cong":
        BT.lao(G, 0, 0, -math.pi / 2, 1.8, 0.14)
    elif id_ == "mt_toc_danh":
        for dx in (-0.42, 0, 0.42):
            BT.lao(G, dx, 0.05 + abs(dx) * 0.3, -math.pi / 2, 1.3, 0.1)
    elif id_ == "mt_toc_chay":
        BT.chan(G, 0, -0.15, 1.1)
        BT.song(G, 0.72, -0.75, 0.75, 0.12, 0.11, n=2)
    elif id_ == "mt_giap":
        for (x, y) in ((-0.4, -0.3), (0.4, -0.3), (0, 0.05), (-0.4, 0.42), (0.4, 0.42)):
            G.poly(muot([(x - 0.36, y - 0.1), (x, y - 0.38), (x + 0.36, y - 0.1), (x, y + 0.3)], 2, kin=True))
    elif id_ == "mt_hoi_phong":
        BT.giot(G, 0, -0.25, 0.6)
        BT.song(G, 0.5, -0.8, 0.8, 0.14, 0.11, n=2)
        BT.song(G, 0.82, -0.6, 0.6, 0.1, 0.09, n=2)
    elif id_ == "mt_nhat_so":
        for t in (-0.6, -0.2, 0.2, 0.6):
            G.net([(t - 0.35, -0.75), (t + 0.35, 0.75)], 0.07)
            G.net([(t + 0.35, -0.75), (t - 0.35, 0.75)], 0.07)
        G.net([(-0.85, -0.75), (0.85, -0.75)], 0.12)
        for x in (-0.6, 0, 0.6):
            G.tron(x, -0.75, 0.14, NGHE)
    elif id_ == "mt_chi_mang":
        G.poly(muot([(-0.9, 0), (0, -0.55), (0.9, 0), (0, 0.55)], 3, kin=True))
        G.tron(0, 0, 0.3, SON)
        G.tron(0, 0, 0.12, MUC)
    elif id_ == "mt_doi_the":
        for j, a in enumerate((-0.35, 0, 0.35)):
            x = math.sin(a) * 0.55
            G.poly([(x - 0.28, -0.55 + abs(a) * 0.3), (x + 0.28, -0.55 + abs(a) * 0.3), (x + 0.28, 0.6 + abs(a) * 0.3),
                    (x - 0.28, 0.6 + abs(a) * 0.3)], GIAY if j != 1 else TRANG)
        G.tron(0, 0.05, 0.12, SON)
    elif id_ == "mt_khoi_dau":
        G.poly(muot([(-0.6, -0.1), (0.6, -0.1), (0.7, 0.7), (-0.7, 0.7)], 2, kin=True), GIAY_TOI)
        G.net([(-0.35, -0.1), (-0.2, -0.55), (0.2, -0.55), (0.35, -0.1)], 0.1)
        BT.lao(G, 0.1, 0.25, -0.3, 1.2, 0.08)
    elif id_ == "mt_long_khi_dau":
        G.net(xoan(0, 0.05, 0.78, 1.6, 40, goc=2.2), 0.16, 0.05)
        G.tron(0.62, -0.5, 0.14)
    elif id_ == "mt_phuc_mieu":
        for x in (-0.35, 0, 0.35):
            G.net([(x, 0.75), (x, 0.05)], 0.08)
            G.tron(x, 0.03, 0.08, SON)
            G.net(xoan(x + 0.05, -0.45, 0.28, 1.2, 14, goc=1.0), 0.06, 0.02)
    elif id_ == "mt_cho_re":
        G.poly(muot([(-0.8, 0.05), (0.8, 0.05), (0.55, 0.62), (-0.55, 0.62)], 2, kin=True), GIAY_TOI)
        for x in (-0.4, 0, 0.4):
            G.tron(x, -0.18, 0.2, NGHE)
        G.net([(-0.7, 0.32), (0.7, 0.32)], 0.06, mau=MUC)
    elif id_ == "mt_sat_trum":
        BT.riu(G, -0.05, 0.05, 1.0)
        G.tron(0.55, -0.6, 0.14, SON)
    elif id_ == "mt_rua_che":
        BT.rua(G, -0.05, 0.1, 1.15, mau=TRANG)
    elif id_ == "mt_ne_sat":
        BT.giot(G, -0.25, 0.05, 0.6)
        G.net([(0.2, 0.7), (0.65, 0.1), (0.35, -0.5), (0.7, -0.8)], 0.11, 0.05, muot_n=3)
    elif id_ == "mt_the_than":
        G.poly(sao_poly(0, 0, 8, 0.85, 0.32))
        G.tron(0, 0, 0.18, SON)
    elif id_ == "mt_bon_the":
        for (x, y) in ((0, -0.55), (0.55, 0), (0, 0.55), (-0.55, 0)):
            G.poly([(x, y - 0.3), (x + 0.3, y), (x, y + 0.3), (x - 0.3, y)])
        G.tron(0, 0, 0.12, SON)
    elif id_ == "mt_rong_lau":
        BT.ran(G, 0, 0, 0.6)
        G.vong(0, 0, 0.88, 0.08, a0=0.4, a1=5.6)
    elif id_ == "mt_mau_lon":
        BT.nui(G, 0, 0.1, 1.05)
        BT.tim(G, 0, 0.45, 0.35, mau=SON)
    elif id_ == "mt_cong_lon":
        BT.riu(G, -0.2, 0.1, 1.25)
    elif id_ == "mt_hoi_trum_phu":
        BT.chan(G, -0.25, 0.05, 1.0)
        BT.tim(G, 0.5, -0.45, 0.42, mau=SON)
    elif id_ == "mt_tinh_anh_so":
        G.vong(0, 0, 0.6, 0.1)
        G.poly(sao_poly(0, 0, 4, 0.95, 0.18))
        G.tron(0, 0, 0.16, NGHE)
    elif id_ == "mt_cho_them":
        for x in (-0.42, 0.42):
            G.poly(muot([(x - 0.4, 0.0), (x + 0.4, 0.0), (x + 0.3, 0.55), (x - 0.3, 0.55)], 2, kin=True), GIAY_TOI)
            G.tron(x, -0.22, 0.2, NGHE)
        G.poly(sao_poly(0, -0.62, 4, 0.22, 0.07), SON)
    elif id_ == "mt_long_mach":
        BT.ran(G, 0, 0.05, 0.72)
        BT.tim(G, 0, 0.05, 0.42, mau=SON)
    elif id_ == "mt_ngu_hanh":
        for i, h in enumerate(("hoa", "tho", "kim", "thuy", "moc")):
            a = -math.pi / 2 + i * 2 * math.pi / 5
            G.tron(math.cos(a) * 0.6, math.sin(a) * 0.6, 0.24, HANH[h])
        G.vong(0, 0, 0.6, 0.06)
    elif id_ == "mt_trong_ho_menh":
        BT.khien(G, 0, 0.05, 1.05)
        G.poly(sao_poly(0, 0.0, 8, 0.42, 0.16), NGHE)
    elif id_ == "mt_long_huyet":
        BT.giot(G, 0, 0.0, 0.85, mau=SON)
        G.net([(-0.3, -0.05), (0.15, 0.4)], 0.07)
    return G


MT_O = 128          # ô tờ mat_trong_o (px)


def _o_trang_thai(tr, kieu):
    c = MT_O / 2
    bb = (0, 0, MT_O, MT_O)
    r = MT_O_R
    if kieu == "khoa":
        _nhan(tr, lambda v: v.tron(c, c, r - 1), bb, MUC, 0.82, mep=0.3, lo=0.3)
        tr.gach(lambda v: v.tron(c, c, r - 1), bb, goc=-0.785, khoang=8, day=2.0, a=0.6)
    elif kieu == "du_tien":
        def f(v):
            for i in range(18):
                a0, a1 = i / 18 * 6.2832, (i + 0.55) / 18 * 6.2832
                v.net(cung(c, c, r + 5, a0, a1, 4), 4.5, 4.5)
        _phu(tr, f, bb, NGHE, 1.0, mep=0.3)
    elif kieu == "dang_chon":
        def f(v):
            v.vong(c, c, r + 6, 7)
            for i in range(20):
                a0, a1, a2 = i / 20 * 6.283, (i + 0.5) / 20 * 6.283, (i + 1) / 20 * 6.283
                v.poly([(c + math.cos(a0) * (r + 9), c + math.sin(a0) * (r + 9)), (c + math.cos(a1) * (r + 17), c + math.sin(a1) * (r + 17)),
                        (c + math.cos(a2) * (r + 9), c + math.sin(a2) * (r + 9))])
        _phu(tr, lambda v: v.vong(c, c, r + 6, 12), bb, MUC, 1.0)
        _phu(tr, f, bb, NGHE, 1.0, mep=0.3)
    elif kieu.startswith("cap_"):
        n = int(kieu[-1])

        def f(v):
            for j in range(n):
                a = math.pi / 2 + (j - (n - 1) / 2) * 0.42
                x, y = c + math.cos(a) * (r - 4), c + math.sin(a) * (r - 4)
                v.poly([(x, y - 9), (x + 6, y), (x, y + 9), (x - 6, y)])
        m, x0, y0 = tr.mat_na(f, bb)
        tr.phu(m, x0, y0, MUC, 1.0)
        from scipy import ndimage
        m2 = ndimage.binary_erosion(m > 0.5, iterations=2).astype(np.float32)
        tr.phu(m2, x0, y0, NHU_SANG, 1.0)


def _o_glyph(tr, id_, khac: bool):
    G = mt_glyph(id_)
    if khac:
        # ô đã khắc "sáng màu đồng vàng" (04 §3): lòng hốc in NHŨ (hạt lấp lánh, không quầng) + vành mực, hình khắc trắng điệp viền mực
        c = MT_O / 2
        bb = (0, 0, MT_O, MT_O)
        _phu(tr, lambda v: v.tron(c, c, MT_O_R + 2), bb, MUC, 1.0)
        m, x0, y0 = _phu(tr, lambda v: v.tron(c, c, MT_O_R - 3), bb, NHU, 1.0)
        rnd = random.Random(sum(map(ord, id_)))

        def hat(v):
            for _ in range(46):
                a = rnd.uniform(0, 6.283)
                d = (MT_O_R - 6) * math.sqrt(rnd.random())
                x, y = c + math.cos(a) * d, c + math.sin(a) * d
                q = rnd.uniform(1.2, 2.8)
                v.poly([(x - q, y), (x, y - q * 0.35), (x + q, y), (x, y + q * 0.35)])
                v.poly([(x, y - q), (x + q * 0.35, y), (x, y + q), (x - q * 0.35, y)])
        m2, _, _ = tr.mat_na(hat, bb)
        tr.phu(m2 * m, x0, y0, NHU_SANG, 0.9)
        _nhan(tr, lambda v: v.vong(c, c, MT_O_R - 8, 2.0), bb, MUC, 0.6)
        BT._in_glyph(tr, G, c, c, 29, vien=0.1)
    else:
        for i, op in enumerate(G.ops):
            if op[0] == "net":
                G.ops[i] = op[:4] + ("#8C6A3F",) + op[5:]
            else:
                G.ops[i] = (op[0], op[1], "#8C6A3F")
        BT._in_glyph(tr, G, MT_O / 2, MT_O / 2, 30, vien=0.05)
        tr.a *= 0.62


def mat_trong_o() -> tuple[np.ndarray, list[str]]:
    """Tờ ô: hàng 0 trạng thái; rồi 28 hình 'phac' (chưa khắc: nét đồng tối mờ) + 28 hình 'khac' (đã khắc: nhũ vàng viền mực)."""
    ten = ["khoa", "du_tien", "dang_chon", "cap_1", "cap_2", "cap_3"]
    fr = [KK.khung(MT_O, MT_O, lambda t, k_=k_: _o_trang_thai(t, k_), seed=50 + i) for i, k_ in enumerate(ten)]
    fr += [np.zeros((MT_O, MT_O, 4), np.uint8)] * 2
    ten += ["", ""]
    ids = [i for v in MT_ID for i in v]
    for khac in (False, True):
        for i, id_ in enumerate(ids):
            fr.append(KK.khung(MT_O, MT_O, lambda t, id_=id_, kh=khac: _o_glyph(t, id_, kh), seed=60 + i))
            ten.append(("khac_" if khac else "phac_") + id_)
    return KK.to(fr, 8), ten


def mat_trong_phu() -> np.ndarray:
    """Tờ phủ (512 px/khung, vẽ ×2): khung 0–3 = vòng 1–4 CHƯA MỞ (vành mực 72% + gạch), khung 4 = mặt trời 14 cánh bừng nhũ."""
    S = 512
    c = S / 2
    out = []
    for vg in range(4):
        r0, r1 = MT_VONG[vg]["dai"]

        def f(t, r0=r0, r1=r1):
            def ann(v):
                v.tron(c, c, r1 / 2)
                v.tron(c, c, r0 / 2, 0)
            _nhan(t, ann, (0, 0, S, S), MUC, 0.72, mep=0.3, lo=0.2)
            t.gach(ann, (0, 0, S, S), goc=-0.785, khoang=6, day=1.4, a=0.5)
        out.append(KK.khung(S, S, f, seed=70 + vg))

    def sun(t):
        P = sao_poly(c, c, 14, 42, 13)
        m, x0, y0 = t.mat_na(lambda v: v.poly(P), (0, 0, S, S))
        t.phu(m, x0, y0, NHU, 1.0)
        rnd = random.Random(9)

        def hat(v):
            for _ in range(70):
                a = rnd.uniform(0, 6.283)
                d = rnd.uniform(0, 36)
                x, y = c + math.cos(a) * d, c + math.sin(a) * d
                q = rnd.uniform(1.0, 2.4)
                v.poly([(x - q, y), (x, y - q * 0.35), (x + q, y), (x, y + q * 0.35)])
                v.poly([(x, y - q), (x + q * 0.35, y), (x, y + q), (x - q * 0.35, y)])
        m2, _, _ = t.mat_na(hat, (0, 0, S, S))
        t.phu(m2 * m, x0, y0, NHU_SANG, 1.0)
        _nhan(t, lambda v: (v.duong(P + [P[0]], 1.4), v.tron(c, c, 12, 0)), (0, 0, S, S), MUC, 0.9)
        _phu(t, lambda v: v.tron(c, c, 11), (0, 0, S, S), NHU_SANG, 1.0)
    out.append(KK.khung(S, S, sun, seed=79))
    out.append(np.zeros((S, S, 4), np.uint8))
    return KK.to(out, 3)


def sinh_mat_trong() -> list:
    tr = Tranh(MT, MT, ss=2, seed=1414, giay=None, toi_mep=0.0)
    mat_trong_nen(tr)
    a = tr.rgba()
    chung.luu(a, "ui/man/mat_trong.png")
    o = {}
    for vg, V in enumerate(MT_VONG):
        for i in range(V["n"]):
            x, y = mt_tam_o(vg, i)
            o[MT_ID[vg][i]] = {"vong": vg + 1, "tam_px": [round(x), round(y)], "r_px": V["o_r"]}
    dang_ky("ui/man/mat_trong.png", ti_le=TI, khung=[MT, MT], khung_px=[MT, MT], cot=1, hang=1, tam_px=[MT_C, MT_C], ban_kinh_o_px=MT_O_R,
            o=o, vong={str(i + 1): {"dai_px": list(V["dai"]), "hoa_van": V["hoa_van"], "o_r_px": V["o_r"]} for i, V in enumerate(MT_VONG)},
            ghi_chu="Mặt Trống Đồng (05 §4.9, 04 §3): 256 × 256 px logic giữa màn. 28 hốc ô tại o[id].tam_px (vòng 1 ngoài → 4 trong, "
                    "thứ tự id = bảng 04 §3). Trên mỗi hốc vẽ ui/man/mat_trong_o.png: phac_<id> (chưa khắc) hoặc khac_<id> (đã khắc, ≥ cấp 1) "
                    "+ cap_<n> (vạch cấp nhũ dưới ô) + du_tien (vòng nghệ đứt, nhấp 2 Hz khi đủ vỏ sò) / dang_chon (vòng răng cưa khi chạm) / "
                    "khoa (ô của vòng chưa mở). Cỡ hốc: o[id].r_px (vòng 1–3: 46 = ban_kinh_o_px; vòng 4: 34) — khung mat_trong_o vẽ cho 46, "
                    "ô vòng 4 PHÓNG × r_px / 46 (0,74); ô nằm trọn trong dải vong[n].dai_px. Vòng chưa mở: phủ ui/man/mat_trong_phu.png khung vong_n_khoa (×2, tâm trùng tâm trống). "
                    "Khắc: hình khac_ hiện dần 0,4 s (alpha theo vệt quét tròn, không bloom) + tiếng đục đồng.")
    oo, ten = mat_trong_o()
    chung.luu(oo, "ui/man/mat_trong_o.png")
    dang_ky("ui/man/mat_trong_o.png", ti_le=TI, khung=[MT_O, MT_O], khung_px=[MT_O, MT_O], cot=8, hang=oo.shape[0] // MT_O,
            thu_tu=ten, tam_px=[MT_O / 2, MT_O / 2],
            ghi_chu="ô 128 px (32 logic) — tâm khung = tâm hốc ô trên mat_trong.png. Chỉ số khung = vị trí trong thu_tu (chuỗi rỗng = khung trống).")
    ph = mat_trong_phu()
    chung.luu(ph, "ui/man/mat_trong_phu.png")
    dang_ky("ui/man/mat_trong_phu.png", ti_le=TI * 2, khung=[512, 512], khung_px=[512, 512], cot=3, hang=2,
            thu_tu=["vong_1_khoa", "vong_2_khoa", "vong_3_khoa", "vong_4_khoa", "mat_troi_sang", ""],
            ghi_chu="vẽ ×2 so với tờ khác (ti_le 0,5: 512 px = 256 logic, tâm trùng tâm mặt trống). vong_n_khoa: vành tối + gạch của vòng chưa "
                    "mở (điều kiện mở F viết lên vành); mat_troi_sang: sao 14 cánh nhũ khi đủ 28 ô (thành tựu 'Mặt trời 14 cánh').")
    return [("ui/man/mat_trong.png", a, 0.5), ("ui/man/mat_trong_o.png", oo, 1), ("ui/man/mat_trong_phu.png", ph, 0.5)]


# ================================================================ nền chung các màn meta, dải ô Làng, ô Làng

def man_nen() -> np.ndarray:
    """Nền màn meta (Mặt Trống, Lò Đúc, Thư Tịch, Chọn chương, Kết quả): như nền mockup_the — biển chàm khắc sóng Đông Sơn,
    mực loang hai góc, tối mép; vẽ ×2 (ti_le 0,5: 608 × 1248 px = 304 × 624 logic) vì là phông mờ phía sau, không cần sắc."""
    w, h = 608, 1248
    tr = Tranh(w, h, ss=2, seed=777, giay=GIAY, toi_mep=0.16)
    m = np.ones((h, w), np.float32)
    duc = C.hoa_van_song(tr, 31, 60.0, 24.0, vong_day=True)
    C.in_vung(tr, m * (1 - duc * 0.55), CHAM, 0.93, van=0.28)
    C.in_vung(tr, m, MUC, 0.6)
    n = nhieu_muot(h, w, 40, 5)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    for (cx, cy, r) in ((0, 0, 380), (w, h, 460), (w, 0, 200)):
        d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
        loang = np.clip((1 - d) * 3 + (n - 0.5) * 1.6, 0, 1)
        C.in_vung(tr, loang, MUC, 0.85, mep=0.3)
    return tr.rgba()


def dai_giay(w: int, h: int, seed=5) -> np.ndarray:
    """Dải giấy dó mép trên xé (răng không đều), chỉ mực kép + hàng vòng tròn tiếp tuyến Đông Sơn (như chân tranh M1)."""
    tr = Tranh(w, h, ss=2, seed=seed, giay=None, toi_mep=0.0)
    rnd = random.Random(seed)
    top = [(0, 26)]
    x = 0
    while x < w:
        x += rnd.uniform(14, 40)
        top.append((x, 26 + rnd.uniform(-10, 8)))
    P = top + [(w, h), (0, h)]
    _nhan(tr, lambda v: v.poly([(p[0], p[1] - 6) for p in P]), (0, 0, w, h), MUC, 1.0, mep=0.4)
    m, x0, y0 = _phu(tr, lambda v: v.poly(P), (0, 0, w, h), GIAY, 1.0, mep=0.5)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.35, van=1.0)

    def chi(v):
        v.duong([(0, 52), (w, 52)], 3.4)
        v.duong([(0, 62), (w, 62)], 1.6)
        n = int(w / 40)
        for i in range(n + 1):
            cx = 20 + i * 40
            v.vong(cx, 86, 12, 2.6)
            v.tron(cx, 86, 3.6)
            v.duong([(cx + 9, 94), (cx + 31, 78)], 2.2)
        v.duong([(0, 110), (w, 110)], 1.6)
    _nhan(tr, chi, (0, 0, w, h), MUC, 0.85, mep=0.3)
    return tr.rgba()


def o_lang(tr, kieu: str, S=192):
    """Ô menu Làng (nút con dấu tròn lớn như ui/nut_nho, lòng giấy, hình khắc): thanh_tuu, trang_phuc, thu_thach, ruong, cua_hang."""
    c = S / 2
    r = S * 0.4
    bb = (0, 0, S, S)

    def f(v):
        v.tron(c, c, r)
        for i in range(32):
            a0, a1, a2 = i / 32 * 6.2832, (i + 0.5) / 32 * 6.2832, (i + 1) / 32 * 6.2832
            v.poly([(c + math.cos(a0) * r * 0.98, c + math.sin(a0) * r * 0.98), (c + math.cos(a1) * r * 1.12, c + math.sin(a1) * r * 1.12),
                    (c + math.cos(a2) * r * 0.98, c + math.sin(a2) * r * 0.98)])
    _phu(tr, f, bb, MUC, 1.0, mep=0.4)
    m, x0, y0 = _phu(tr, lambda v: v.tron(c, c, r * 0.82), bb, GIAY, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.3, van=1.0)
    G = BT.Glyph()
    if kieu == "thanh_tuu":            # huy hiệu đồng: đĩa nghệ + sao 8 cánh + dải son
        G.poly([(-0.42, 0.25), (-0.18, 0.95), (0.0, 0.7), (0.18, 0.95), (0.42, 0.25)], SON)
        G.tron(0, -0.15, 0.62, NGHE)
        G.poly(sao_poly(0, -0.15, 8, 0.42, 0.17), TRANG)
    elif kieu == "trang_phuc":         # mũ lông chim Lạc
        for j in range(5):
            a = math.radians(-150 + j * 30)
            G.net([(0, 0.35), (math.cos(a) * 0.95, 0.35 + math.sin(a) * 0.95)], 0.15, 0.05, mau=NGHE if j % 2 else TRANG)
        G.poly(muot([(-0.55, 0.3), (0.55, 0.3), (0.45, 0.62), (-0.45, 0.62)], 2, kin=True), SON)
    elif kieu == "thu_thach":          # mặt trời + 7 vạch ngày
        G.poly(sao_poly(0, -0.12, 12, 0.66, 0.36), NGHE)
        G.tron(0, -0.12, 0.26, TRANG)
        for i in range(7):
            G.net([(-0.6 + i * 0.2, 0.78), (-0.6 + i * 0.2, 0.62)], 0.06, mau=TRANG if i else SON)
    elif kieu == "ruong":              # rương đồng
        G.poly([(-0.7, -0.1), (0.7, -0.1), (0.7, 0.62), (-0.7, 0.62)], NGHE)
        G.poly(muot([(-0.72, -0.1), (-0.6, -0.55), (0.6, -0.55), (0.72, -0.1)], 2, kin=True), NGHE)
        G.net([(-0.72, -0.1), (0.72, -0.1)], 0.08, mau=MUC)
        G.poly([(-0.14, -0.2), (0.14, -0.2), (0.14, 0.12), (-0.14, 0.12)], SON)
        G.net([(-0.4, 0.62), (-0.4, -0.5)], 0.05, mau=MUC)
        G.net([(0.4, 0.62), (0.4, -0.5)], 0.05, mau=MUC)
    elif kieu == "cua_hang":           # ngọc trai trong vỏ sò mở
        G.poly(muot([(-0.8, 0.15), (-0.55, 0.62), (0.0, 0.78), (0.55, 0.62), (0.8, 0.15)], 3, kin=True), GIAY_TOI)
        G.poly(muot([(-0.75, 0.0), (-0.5, -0.5), (0.0, -0.68), (0.5, -0.5), (0.75, 0.0), (0.0, -0.12)], 3, kin=True), GIAY_TOI)
        G.tron(0, 0.16, 0.3)
        G.tron(-0.09, 0.07, 0.07, NGHE)
    BT._in_glyph(tr, G, c, c, r * 0.62, vien=0.09)


LANG_O = ["thanh_tuu", "trang_phuc", "thu_thach", "ruong", "cua_hang"]


def sinh_chung() -> list:
    nn = man_nen()
    chung.luu(nn, "ui/man/man_nen.png")
    dang_ky("ui/man/man_nen.png", ti_le=TI * 2, khung=[608, 1248], khung_px=[608, 1248], cot=1, hang=1,
            ghi_chu="nền chung màn meta (Mặt Trống, Lò Đúc, Thư Tịch, Chọn chương, Kết quả khi không có nền trận): vẽ ×2 (ti_le 0,5) phủ kín "
                    "304 × 624 logic, căn giữa; như phông mockup_the (biển chàm khắc + mực loang góc).")
    dg = dai_giay(1216, 440)
    chung.luu(dg, "ui/man/lang_dai.png")
    dang_ky("ui/man/lang_dai.png", ti_le=TI, khung=[1216, 440], khung_px=[1216, 440], cot=1, hang=1, mep_tren_px=26,
            ghi_chu="dải giấy đáy Làng (mép trên xé + hoa văn trống đồng): đặt đáy dải = đáy màn, cắt bề ngang theo màn (căn giữa); "
                    "lưới ô menu (ui/man/lang_o.png) nằm trên giấy, nhãn chữ mực 7–8 px logic dưới mỗi ô. Cũng dùng làm chân Chợ / Kết quả.")
    ol = KK.to([KK.khung(192, 192, lambda t, k_=k_: o_lang(t, k_), seed=80 + i) for i, k_ in enumerate(LANG_O)], 5)
    chung.luu(ol, "ui/man/lang_o.png")
    dang_ky("ui/man/lang_o.png", ti_le=TI, khung=[192, 192], khung_px=[192, 192], cot=5, hang=1, thu_tu=LANG_O,
            ghi_chu="ô menu Làng 48 px logic (05 §4.2 lưới dưới; Mặt Trống / Lò Đúc / Thư Tịch / Chọn chương là NHÀ trong cảnh). Ô chưa mở "
                    "không hiện (05 §7.2). Chấm đỏ: ui/nut_nho.png › cham_do góc trên-phải.")
    return [("ui/man/man_nen.png", nn, 0.5), ("ui/man/lang_dai.png", dg, 0.5), ("ui/man/lang_o.png", ol, 1)]


# ================================================================ khung giấy chung (Kết quả, Chợ, Thư Tịch)

def to_giay(tr, w, h, seed=3, mep_xe=True, giay=GIAY):
    """Tờ giấy dó 9-slice: mép xé run, viền mực mảnh in lệch, chỉ ố trong, góc son. Lề 9-slice 48 px."""
    rnd = random.Random(seed)

    def bien(x0, y0, x1, y1, b):
        P = []
        for (ax, ay, bx, by) in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
            n = max(4, int(math.hypot(bx - ax, by - ay) / 18))
            for i in range(n):
                t = i / n
                P.append((ax + (bx - ax) * t + rnd.uniform(-b, b), ay + (by - ay) * t + rnd.uniform(-b, b)))
        return P
    P = bien(8, 8, w - 8, h - 8, 3.2 if mep_xe else 0.8)
    _nhan(tr, lambda v: v.poly([(x + 5, y + 6) for x, y in P]), (0, 0, w, h), MUC, 0.85, mep=0.4)   # bóng mực dưới-phải
    m, x0, y0 = _phu(tr, lambda v: v.poly(P), (0, 0, w, h), giay, 1.0, mep=0.5 if mep_xe else 0.2)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.38, van=1.0)

    def chi(v):
        Q = [(26, 26), (w - 26, 26), (w - 26, h - 26), (26, h - 26), (26, 26)]
        v.duong(Q, 3.0)
        Q2 = [(36, 36), (w - 36, 36), (w - 36, h - 36), (36, h - 36), (36, 36)]
        v.duong(Q2, 1.4)
    _nhan(tr, chi, (0, 0, w, h), MUC, 0.85, mep=0.3)
    _phu(tr, lambda v: (v.poly([(26, 26), (60, 26), (26, 60)]), v.poly([(w - 26, h - 26), (w - 60, h - 26), (w - 26, h - 60)])),
         (0, 0, w, h), SON, 1.0)


# ================================================================ Lò Đúc (05 §4.10)

LD_W, LD_H = 1216, 1120


def lo_duc_nen() -> np.ndarray:
    """Cảnh lò đúc đồng (nửa trên màn Lò Đúc): hang đá mực, lò đúc vòm lớn cháy (miệng in nhũ — 06 §0.2 'miệng lò'), quầng nghệ rộng,
    nồi nấu đồng nghiêng rót dòng đồng nghệ vào khuôn đất, bễ da hai tấm, đe + búa, giá treo vũ khí lưỡi nghệ trên vách, thỏi đồng.
    Lửa động: vat_the/lua.png tại lua_px."""
    tr = Tranh(LD_W, LD_H, ss=2, seed=909, giay=GIAY, toi_mep=0.16)
    h, w = LD_H, LD_W
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n = nhieu_muot(h, w, 26, 4)
    cx, cy = w * 0.5, 830
    # sàn đá phiến tối (nửa dưới) + vách hang mực (trên, hai bên) mép đá lởm chởm
    vach = ((yy < 600 + (n - 0.5) * 140 - 120 * np.exp(-((xx - cx) / 360) ** 2) * 0) | (xx < 70 + (n - 0.5) * 70) |
            (xx > w - 70 + (n - 0.5) * 70)).astype(np.float32)
    vach = C.mem(vach, 3.0)
    san = 1 - vach
    C.in_vung(tr, san, GIAY_TOI, 0.85, van=0.4)
    C.in_san_da(tr, san, 6, 52.0, toi=True)
    C.in_vung(tr, san, MUC, 0.32)
    C.in_vung(tr, vach, MUC, 0.92, mep=0.3, lo=0.3)
    C.in_vung(tr, vach * C.van_gach(h, w, 10.0, 2.2, seed=8), GIAY_TOI, 0.16)
    # vân đá dọc đục trên vách (nét trắng mảnh) — khối mực có vân như mặt trước đá 3/4 (HUONG §3)
    rnd = random.Random(5)

    def van(v):
        for _ in range(26):
            x = rnd.uniform(0, w)
            y = rnd.uniform(0, 540)
            L = rnd.uniform(40, 110)
            v.net([(x, y), (x + rnd.uniform(-10, 10), y + L * 0.5), (x + rnd.uniform(-6, 6), y + L)], 3.0, 0.6, muot_n=3)
    vm, _, _ = tr.mat_na(van, (0, 0, w, h))
    tr.phu(vm * vach, 0, 0, GIAY_TOI, 0.35)
    # quầng nghệ của lò (nguồn sáng cục bộ, nhân) — chiếu lên vách và sàn
    tr.quang(cx, cy - 160, 640, NGHE, a=0.62, kieu="nhan", mu=1.2)
    # giá treo vũ khí trên vách: sào gỗ + 5 vũ khí lưỡi nghệ (bản màu lệch) cán mực
    T = Bien(0, 0, K)
    H = Hinh(T, 0.8)
    H.phan([(30, 34), (274, 30), (274, 36), (30, 40)], GIAY_TOI)
    for x in (30, 274):
        H.net([(x, 30), (x, 46)], 1.4)
    for (x, kieu) in ((58, "lao"), (98, "lao"), (146, "no"), (200, "riu"), (246, "lao")):
        if kieu == "lao":
            H.net([(x, 40), (x + 1.5, 120)], 1.3)
            H.phan(muot([(x - 2.4, 44), (x + 0.6, 22), (x + 3.4, 44), (x + 0.6, 49)], 2, kin=True), NGHE, vien=0.7)
            H.phan([(x - 1.2, 49), (x + 2.2, 49), (x + 2.2, 54), (x - 1.2, 54)], SON, vien=0.4)
        elif kieu == "no":
            H.phan([(x - 2.4, 40), (x + 2.4, 40), (x + 2.8, 104), (x - 2.8, 104)], GIAY_TOI)
            H.net([(x - 22, 62), (x - 12, 52), (x, 49), (x + 12, 52), (x + 22, 62)], 2.0, 1.2, muot_n=3)
            H.phan(net_poly(muot([(x - 22, 62), (x - 12, 52), (x, 49), (x + 12, 52), (x + 22, 62)], 3), 1.2, 0.8), NGHE, vien=0.0)
            H.net([(x - 22, 62), (x, 72), (x + 22, 62)], 0.4)
        else:
            H.net([(x, 40), (x + 3, 120)], 1.5)
            H.phan(muot([(x + 1, 48), (x + 16, 40), (x + 19, 58), (x + 6, 64)], 2, kin=True), NGHE, vien=0.7)
    H.in_len(tr)
    # lò đúc vòm lớn giữa + miệng nhũ
    kl = K * 3.3
    D.lo_ren(tr, cx, cy, kl, chay=True, sat=False, rong=1.2)
    Pm = muot([(cx - 6 * kl, cy), (cx - 6 * kl, cy - 6 * kl), (cx, cy - 10 * kl), (cx + 6 * kl, cy - 6 * kl), (cx + 6 * kl, cy)], 3, kin=True)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(Pm), (0, 0, w, h))
    rh = random.Random(3)

    def hat(v):
        for _ in range(160):
            x, y = rh.uniform(cx - 6 * kl, cx + 6 * kl), rh.uniform(cy - 10 * kl, cy)
            q = rh.uniform(2, 5)
            v.poly([(x - q, y), (x, y - q * 0.35), (x + q, y), (x, y + q * 0.35)])
    m2, _, _ = tr.mat_na(hat, (0, 0, w, h))
    tr.phu(m * 0.35, x0, y0, NHU, 1.0)
    tr.phu(m * m2, x0, y0, NHU_SANG, 0.9)
    # nồi nấu đồng trên kiềng (trái) nghiêng rót dòng đồng vào khuôn
    nx, ny = cx - 360, cy + 70
    D.ngon_lua(tr, nx, ny + 54, K * 1.8, 1.0, 7, quang=True)
    T2 = Bien(nx, ny, K * 1.8, goc=0.32)
    H2 = Hinh(T2, 0.85)
    for x in (-10, 0, 10):
        H2.net([(x, 6), (x * 1.4, 22)], 1.6)
    H2.khoi(muot([(-14, -10), (14, -10), (12, 2), (6, 8), (-6, 8), (-12, 2)], 3, kin=True))
    H2.phan(tron(0, -10, 13.5, 3.2), NGHE, vien=0.7)
    H2.sang_poly(tron(-3, -10.5, 5, 1.0))
    H2.khac([(-12, -4), (12, -4)], 0.4, het=True)
    H2.in_len(tr)
    # dòng đồng nóng chảy (nghệ, lõi trắng điệp) từ miệng nồi xuống khuôn
    sx, sy = nx + 13 * K * 1.8, ny - 6 * K * 1.8
    ex, ey = nx + 140, ny + 150
    _nhan(tr, lambda v: v.net([(sx, sy), (sx + 40, sy + 30), (ex, ey)], 18, 10, muot_n=4), (0, 0, w, h), MUC, 1.0)
    _phu(tr, lambda v: v.net([(sx, sy), (sx + 40, sy + 30), (ex, ey)], 12, 6, muot_n=4), (0, 0, w, h), NGHE, 1.0)
    _phu(tr, lambda v: v.net([(sx + 4, sy + 2), (sx + 40, sy + 28), (ex - 4, ey - 4)], 3, 2, muot_n=4), (0, 0, w, h), TRANG, 0.9)
    # khuôn đất (hai nửa) dưới dòng rót
    T4 = Bien(ex + 6, ey + 34, K * 1.6)
    H4 = Hinh(T4, 0.85)
    for dx in (-8, 8):
        k_ = [(dx - 7, 10), (dx + 7, 10), (dx + 6, -12), (dx - 6, -12)]
        H4.phan(k_, GIAY_TOI)
        H4.gach(k_, khoang=0.9, day=0.38, tu=0.55)
    H4.phan(muot([(-2, -12), (2, -12), (1.4, 6), (-1.4, 6)], 2, kin=True), NGHE, vien=0.5)
    H4.in_len(tr)
    # bễ da (trái ngoài) thổi vào lò
    T3 = Bien(cx - 470, cy - 40, K * 1.9)
    H3 = Hinh(T3, 0.8)
    be = [(-10, -5), (7, -10), (12, -4), (7, 2), (-10, 0)]
    H3.phan(be, DONG_TOI)
    H3.gach(be, khoang=0.9, day=0.38, tu=0.45)
    H3.net([(11, -4), (30, -9)], 1.6)
    H3.net([(-10, -5.5), (-16, -14)], 1.1)
    H3.net([(-10, -0.5), (-17, 4)], 1.1)
    H3.in_len(tr)
    # đe + búa (phải), thỏi đồng xếp
    D.de_ren(tr, cx + 360, cy + 150, K * 1.6, rong=0.95)
    for i in range(3):
        T5 = Bien(cx + 200 + i * 34, cy + 240 - (i % 2) * 6, K * 1.8)
        H5 = Hinh(T5, 0.7)
        H5.phan([(-8, -2), (8, -2), (6, 3), (-6, 3)], NGHE)
        H5.gach([(-8, -2), (8, -2), (6, 3), (-6, 3)], khoang=0.9, day=0.35, tu=0.55)
        H5.in_len(tr)
    return tr.rgba()


VK_ID = ["lao_dong", "no_dong", "riu_xeo", "long_chau"]
VK_O = 512


def vu_khi_lon(tr, id_, khoa=False):
    """Hình vũ khí lớn (thẻ chọn / phóng ×4 ở Lò Đúc): Lao Đồng lưỡi lá tre có gân + tua son; Nỏ Đồng (lẫy đồng Cổ Loa, thân gỗ, cánh
    cung nghệ); Rìu Xéo lưỡi hia Đông Sơn khắc chim; Long Châu ngọc rồng trong móng. khoa = bóng mực (chưa mở: chỉ hình bóng, 05 §4.3)."""
    c = VK_O / 2
    T = Bien(c, c, 6.0, goc=0.0)
    H = Hinh(T, 0.9, 3)
    if id_ == "lao_dong":
        T = Bien(c, c, 6.4, goc=-math.pi / 4)
        H = Hinh(T, 0.9, 3)
        H.phan([(-36, -1.2), (14, -1.2), (14, 1.2), (-36, 1.2)], GIAY_TOI)
        for x in range(-34, 12, 5):
            H.net([(x, -1.2), (x + 1.2, 1.2)], 0.3)
        H.phan([(13, -2.6), (17, -2.6), (17, 2.6), (13, 2.6)], NGHE)
        blade = muot([(17, -2.2), (26, -4.6), (36, -3.4), (48, 0), (36, 3.4), (26, 4.6), (17, 2.2)], 3, kin=True)
        H.phan(blade, NGHE)
        H.khac([(18, 0), (45, 0)], 0.5)
        for t in (0.3, 0.55, 0.8):
            x = 17 + 26 * t
            H.khac([(x - 2, -2.6 * (1 - t) - 0.8), (x + 1, 0)], 0.25)
            H.khac([(x - 2, 2.6 * (1 - t) + 0.8), (x + 1, 0)], 0.25)
        H.gach(blade, khoang=0.9, day=0.3, tu=0.6)
        for j in range(4):
            H.net([(14, 0), (8 - j * 0.6, 6 + j * 2.2)], 0.9, 0.3)
        H.phan([(12, 1.5), (14.5, 1.5), (14.5, 5), (12, 5)], SON, vien=0.4)
        H.khoi([(-36, -1.8), (-40, -1.8), (-41, 0), (-40, 1.8), (-36, 1.8)])
    elif id_ == "no_dong":
        stock = [(-4, -32), (4, -32), (5, 28), (2, 34), (-2, 34), (-5, 28)]
        H.phan(stock, GIAY_TOI)
        H.gach(stock, khoang=1.0, day=0.4, tu=0.6)
        H.khac([(0, -28), (0, 24)], 0.4)
        bow = [(-34, -6), (-24, -16), (-10, -21), (0, -22), (10, -21), (24, -16), (34, -6)]
        H.net(bow, 3.2, 1.6, muot_n=4)
        H.phan(net_poly(muot(bow, 4), 2.4, 1.0), NGHE, vien=0.5)
        H.net([(-34, -6), (0, 8), (34, -6)], 0.5)
        # lẫy đồng (Cổ Loa)
        lay = [(-4, 6), (4, 6), (4, 16), (2, 20), (-2, 20), (-4, 16)]
        H.phan(lay, NGHE)
        H.khac([(-2, 10), (2, 10)], 0.4)
        H.net([(0, 8), (0, -40)], 1.0)
        H.khoi([(-2.4, -38), (0, -46), (2.4, -38)])
    elif id_ == "riu_xeo":
        # M3 (luồng D): hình gốc dùng chung kg_riu.riu_xeo (rìu lưỡi hia Đông Sơn: họng tra cán, sừng dưới quặp, vòng tròn tiếp tuyến +
        # chim Lạc khắc) — cùng một con rìu ở đạn bay, tay cầm, biểu tượng nhỏ và ô lớn này
        import kg_riu
        kg_riu.riu_xeo(H, ti=2.05, dx=-16.0, dy=-2.0)
    else:
        # M4 (luồng D, story 006): hình gốc dùng chung kg_long_chau.long_chau (vuốt rồng đồng ôm ngọc nước) — cùng hình đạn / tay cầm /
        # biểu tượng nhỏ
        import kg_long_chau
        kg_long_chau.long_chau(H, ti=1.8, dx=0.0, dy=11.0)
    if khoa:
        H2 = Hinh(H.T, 0.0, 3)
        for cmd in H.cmds:
            if cmd[0] in ("phan", "khoi", "nen"):
                H2.khoi(cmd[1])
        H2.in_len(tr, nen_giay=False, a_mau=0.9, lo=0.3)
    else:
        H.in_len(tr)


THE_VK_W, THE_VK_H = 256, 336


def the_vu_khi(tr, tt="thuong"):
    """Thẻ vũ khí (4 thẻ một hàng): khung gỗ mực + lòng giấy; dang_chon = vành nghệ răng cưa; khoa = lòng mực gạch."""
    w, h = THE_VK_W, THE_VK_H
    box = run([(4, 4), (w - 4, 4), (w - 4, h - 4), (4, h - 4)], 1.3, 9, 5)
    _phu(tr, lambda v: v.poly(box), (0, 0, w, h), MUC, 1.0, mep=0.4)
    if tt == "dang_chon":
        _phu(tr, lambda v: v.poly([(12, 12), (w - 12, 12), (w - 12, h - 12), (12, h - 12)]), (0, 0, w, h), NGHE, 1.0)
        def rc(v):
            for x in range(24, w - 24, 22):
                v.poly([(x, 12), (x + 16, 12), (x + 8, 22)])
                v.poly([(x, h - 12), (x + 16, h - 12), (x + 8, h - 22)])
        _phu(tr, rc, (0, 0, w, h), MUC, 1.0)
    inner = [(22, 22), (w - 22, 22), (w - 22, h - 22), (22, h - 22)]
    m, x0, y0 = _phu(tr, lambda v: v.poly(inner), (0, 0, w, h), GIAY if tt != "khoa" else GIAY_TOI, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.35, van=1.0)
    if tt == "khoa":
        tr.nhan(m, x0, y0, MUC, 0.55)
        tr.gach(lambda v: v.poly(inner), (0, 0, w, h), goc=-0.785, khoang=10, day=2.4, a=0.45)
    # băng chữ dưới (tên + cấp do F)
    _phu(tr, lambda v: v.poly([(22, h - 96), (w - 22, h - 96), (w - 22, h - 22), (22, h - 22)]), (0, 0, w, h), MUC, 0.88)


def sinh_lo_duc() -> list:
    a = lo_duc_nen()
    chung.luu(a, "ui/man/lo_duc_nen.png")
    dang_ky("ui/man/lo_duc_nen.png", ti_le=TI, khung=[LD_W, LD_H], khung_px=[LD_W, LD_H], cot=1, hang=1, goc_man_px=[LX, 0],
            lua_px=[[LD_W // 2 - 300, 820 + 190]], mieng_lo_px=[LD_W // 2, 790],
            ghi_chu="nửa trên màn Lò Đúc (05 §4.10): đặt ngay dưới dải trên (safe_top + 44 logic), căn giữa ngang (cột goc_man_px[0] = x 0 màn "
                    "270). Lửa nồi nấu: vat_the/lua.png ×1,8 tại lua_px nhấp 8 fps; miệng lò (nhũ) nhấp alpha 0,85–1 ở 2 Hz. Dưới: 4 thẻ vũ khí "
                    "(ui/man/lo_duc.png) trên ui/man/man_nen.png, rồi bảng chỉ số + nút Nâng (ui/nut.png).")
    fr = []
    for id_ in VK_ID:
        for kh in (False, True):
            fr.append(KK.khung(VK_O, VK_O, lambda t, id_=id_, kh=kh: vu_khi_lon(t, id_, kh), seed=90))
    vk = KK.to(fr, 4)
    chung.luu(vk, "ui/man/vu_khi_lon.png")
    dang_ky("ui/man/vu_khi_lon.png", ti_le=TI, khung=[VK_O, VK_O], khung_px=[VK_O, VK_O], cot=4, hang=2,
            thu_tu=[f"{i}_{t}" for i in VK_ID for t in ("mo", "khoa")],
            ghi_chu="hình vũ khí lớn 128 logic (thẻ 0,45×; chọn → phóng 1×): <id>_mo / <id>_khoa (bóng mực, chưa mở). M2 dùng lao_dong, no_dong; "
                    "M3: riu_xeo vẽ lại theo kg_riu (cùng hình đạn / tay cầm / biểu tượng); M4: long_chau vẽ theo kg_long_chau.")
    th = KK.to([KK.khung(THE_VK_W, THE_VK_H, lambda t, k_=k_: the_vu_khi(t, k_), seed=95) for k_ in ("thuong", "dang_chon", "khoa")], 3)
    chung.luu(th, "ui/man/lo_duc.png")
    dang_ky("ui/man/lo_duc.png", ti_le=TI, khung=[THE_VK_W, THE_VK_H], khung_px=[THE_VK_W, THE_VK_H], cot=3, hang=1,
            thu_tu=["thuong", "dang_chon", "khoa"], o_hinh_px=[28, 28, 200, 200], vung_chu_px=[22, THE_VK_H - 96, THE_VK_W - 44, 74],
            ghi_chu="thẻ vũ khí 64 × 84 logic, 4 thẻ một hàng: hình (vu_khi_lon thu vào o_hinh_px), tên + 'Cấp n' chữ GIAY trên băng mực "
                    "vung_chu_px. khoa: thẻ chưa mở (hình bóng)")
    return [("ui/man/lo_duc_nen.png", a, 0.25), ("ui/man/vu_khi_lon.png", vk, 0.25), ("ui/man/lo_duc.png", th, 0.5)]


# ================================================================ Chợ phiên (05 §4.6) + Ông Lão Chài (06 §3.1)

OLC = 256


def ong_lao_chai(tr, cx, cy, k, pha=0):
    """Ông Lão Chài ngồi xếp bằng bên thúng (Chợ phiên): nón lá mo cau rộng vành (chữ ký hình bóng), râu dài trắng điệp khắc trên mặt mực,
    áo tơi lá (khối mực đục sọc), tay cầm điếu cày tre (pha 1: rít điếu, khói xoắn). cy = mặt đất."""
    T = Bien(cx, cy, k)
    bong_dat(tr, cx, cy, 13 * k, 3.4 * k, a=0.3)
    H = Hinh(T, 0.9, 7)
    # thân ngồi (áo tơi)
    than = muot([(-12, 0), (-11, -8), (-7, -15), (0, -17), (7, -15), (11, -8), (12, 0)], 3, kin=True)
    H.khoi(than)
    for i in range(7):
        x = -9 + i * 3
        H.khac([(x, -14 + abs(x) * 0.2), (x * 1.08, -1)], 0.35, het=True)
    # chân xếp bằng (vải chàm)
    H.phan(muot([(-13, 0), (-6, -3), (6, -3), (13, 0), (6, 2), (-6, 2)], 3, kin=True), CHAM)
    # mặt + râu (mắt híp cười, mày bạc khắc trên nét mực, má nhăn; râu dê trắng điệp)
    H.phan(tron(0, -21.2, 5.2, 5.0), NGHE_NHAT)
    H.net([(-3.2, -21.8), (-2.2, -22.4), (-1.0, -21.8)], 0.55, 0.45)
    H.net([(1.0, -21.8), (2.2, -22.4), (3.2, -21.8)], 0.55, 0.45)
    H.net([(-3.8, -23.6), (-1.0, -24.2)], 0.7, 0.3)
    H.net([(1.0, -24.2), (3.8, -23.6)], 0.7, 0.3)
    H.net([(-3.6, -20.2), (-2.6, -19.2)], 0.25)
    H.net([(3.6, -20.2), (2.6, -19.2)], 0.25)
    H.net([(-0.4, -20.6), (0.2, -19.6)], 0.35)
    H.phan(muot([(-2.4, -18.4), (2.4, -18.4), (1.4, -14.5), (0, -12.0), (-1.4, -14.5)], 3, kin=True), TRANG, vien=0.5)
    for x in (-0.8, 0, 0.8):
        H.net([(x, -18.0), (x * 0.6, -13.4)], 0.16)
    # nón mo cau rộng vành
    H.khoi(muot([(-13, -24), (-6, -27.5), (0, -31), (6, -27.5), (13, -24), (6, -23), (-6, -23)], 3, kin=True))
    for t in (-0.6, -0.2, 0.2, 0.6):
        H.khac([(t * 13, -24), (t * 2, -30)], 0.3, het=True)
    # tay + điếu cày
    H.net([(7, -12), (11, -9), (9, -6)], 1.6, 1.3)
    dx = 0.0 if pha == 0 else -1.0
    H.phan([(8.5 + dx, -24), (10 + dx, -24), (10.6, -4), (9.2, -4)], NGHE_NHAT, vien=0.5)
    H.phan(tron(10.2, -7, 1.6), DONG_TOI, vien=0.4)
    H.in_len(tr)
    if pha:
        T2 = Bien(cx + 9 * k, cy - 27 * k, k)
        H2 = Hinh(T2, 0.0)
        H2.net(xoan(0, -3, 2.4, 1.1, 18, goc=1.0), 0.5, 0.15)
        H2.net(xoan(2, -9, 3.0, 1.1, 18, goc=2.0), 0.5, 0.15)
        H2.in_len(tr, nen_giay=False, a_mau=0.6)


CHO_MON = ["ky_nang_quy", "hoi_mau", "doi_the", "than_khi"]


def mon_cho(tr, id_, S=192):
    """Hình món hàng trên mẹt (luật biểu tượng): bó thẻ tre buộc chỉ chàm (kỹ năng Quý), bầu nước thuốc + tim (hồi máu), ba thẻ xoè quạt
    (đổi thẻ), đĩa nhũ (Thần khí — chỉ khi có Chợ Lớn)."""
    G = BT.Glyph()
    if id_ == "ky_nang_quy":
        for j in range(5):
            x = -0.5 + j * 0.25
            G.poly([(x - 0.1, -0.75), (x + 0.1, -0.75), (x + 0.1, 0.75), (x - 0.1, 0.75)], GIAY_TOI if j % 2 else GIAY)
        G.net([(-0.65, -0.2), (0.65, -0.2)], 0.12, mau=CHAM)
        G.net([(-0.65, 0.3), (0.65, 0.3)], 0.12, mau=CHAM)
    elif id_ == "hoi_mau":
        G.poly(muot([(-0.15, -0.8), (0.15, -0.8), (0.18, -0.45), (0.6, -0.1), (0.62, 0.55), (0, 0.85), (-0.62, 0.55), (-0.6, -0.1),
                     (-0.18, -0.45)], 2, kin=True), NGHE_NHAT)
        BT.tim(G, 0, 0.2, 0.45, mau=SON)
        G.net([(-0.2, -0.8), (0.2, -0.8)], 0.1, mau=SON)
    elif id_ == "doi_the":
        # ba thẻ chữ nhật xoè quạt quanh một chốt dưới, thẻ giữa có chấm son
        for j, a in enumerate((-0.5, 0.5, 0.0)):
            P = [(-0.32, -0.95), (0.32, -0.95), (0.32, 0.25), (-0.32, 0.25)]
            ca, sa = math.cos(a), math.sin(a)
            G.poly([(x * ca - (y - 0.55) * sa, x * sa + (y - 0.55) * ca + 0.55) for x, y in P], TRANG if j == 2 else GIAY_TOI)
        G.tron(0, -0.35, 0.12, SON)
        G.tron(0, 0.55, 0.08, MUC)
    else:
        G.tron(0, 0, 0.72, NHU)
        G.poly(sao_poly(0, 0, 8, 0.48, 0.2), NHU_SANG)
        G.vong(0, 0, 0.72, 0.06, mau=MUC)
    BT._in_glyph(tr, G, S / 2, S / 2 - 8, S * 0.3, vien=0.09)


def met(tr, S=240, tt="thuong"):
    """Mẹt tre tròn (ô món Chợ): vành mực, đan nong mốt (chéo), lòng giấy ố; het_tien = mẹt gạch mực; da_mua = dấu triện son 'đã bán'."""
    c = S / 2
    bb = (0, 0, S, S)
    _nhan(tr, lambda v: v.tron(c + 4, c + 6, S * 0.45), bb, MUC, 0.6)
    _phu(tr, lambda v: v.tron(c, c, S * 0.45), bb, MUC, 1.0, mep=0.4)
    m, x0, y0 = _phu(tr, lambda v: v.tron(c, c, S * 0.41), bb, NGHE_NHAT, 1.0)
    tr.nhan(m, x0, y0, GIAY_TOI, 0.6, van=0.6)

    def dan(v):
        for i in range(-12, 13):
            v.duong([(c + i * 10 - 120, c - 120), (c + i * 10 + 120, c + 120)], 1.4)
            v.duong([(c + i * 10 + 120, c - 120), (c + i * 10 - 120, c + 120)], 1.4)
    dm, _, _ = tr.mat_na(dan, bb)
    tr.nhan(dm * m, x0, y0, MUC, 0.3)
    _nhan(tr, lambda v: v.vong(c, c, S * 0.41, 4), bb, MUC, 0.9)
    if tt == "het_tien":
        tr.nhan(m, x0, y0, MUC, 0.4)
        tr.gach(lambda v: v.tron(c, c, S * 0.41), bb, goc=-0.785, khoang=11, day=2.6, a=0.5)
    elif tt == "da_mua":
        sub = KK.khung(256, 256, lambda t: _trien_tron(t), seed=6)
        a = sub.astype(np.float32) / 255
        al = a[..., 3:4] * 0.9
        x1, y1 = int(c - 80), int(c - 80)
        sub_s = np.asarray(Image.fromarray(sub).resize((160, 160), Image.LANCZOS)).astype(np.float32) / 255
        tr.img[y1:y1 + 160, x1:x1 + 160] = tr.img[y1:y1 + 160, x1:x1 + 160] * (1 - sub_s[..., 3:4] * 0.9) + sub_s[..., :3] * sub_s[..., 3:4] * 0.9
        tr.a[y1:y1 + 160, x1:x1 + 160] = np.maximum(tr.a[y1:y1 + 160, x1:x1 + 160], sub_s[..., 3] * 0.9)


def _trien_tron(tr):
    import kgd_giao_dien as GD
    GD.dau_trien(tr, "tron")


def the_gia(tr, w=160, h=64):
    """Thẻ giá (thẻ tre buộc dây): 9-slice, lòng nghệ nhạt, lỗ dây trái. Chữ giá + ốc tiền do F."""
    _phu(tr, lambda v: v.poly(run([(4, 6), (w - 4, 4), (w - 2, h - 4), (2, h - 2)], 1.0, 8, 4)), (0, 0, w, h), MUC, 1.0, mep=0.3)
    m, x0, y0 = _phu(tr, lambda v: v.poly([(12, 12), (w - 12, 12), (w - 12, h - 12), (12, h - 12)]), (0, 0, w, h), NGHE_NHAT, 1.0)
    tr.nhan(m, x0, y0, GIAY_TOI, 0.5, van=0.8)
    _phu(tr, lambda v: v.tron(24, h / 2, 6), (0, 0, w, h), MUC, 1.0)


def bong_thoai(tr, w=480, h=176):
    """Lời Ông Lão Chài: mảnh giấy cuộn hai đầu (9-slice ngang), đuôi nhọn chỉ xuống trái."""
    _nhan(tr, lambda v: v.poly([(60, h - 30), (40, h - 4), (96, h - 34)]), (0, 0, w, h), MUC, 1.0)
    P = run([(20, 14), (w - 20, 10), (w - 14, h - 34), (14, h - 30)], 2.0, 12, 8)
    _nhan(tr, lambda v: v.poly([(x + 4, y + 5) for x, y in P]), (0, 0, w, h), MUC, 0.7)
    m, x0, y0 = _phu(tr, lambda v: v.poly(P), (0, 0, w, h), GIAY, 1.0, mep=0.5)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.35, van=1.0)
    _nhan(tr, lambda v: (v.duong([(26, 24), (26, h - 40)], 5), v.duong([(w - 26, 22), (w - 26, h - 42)], 5)), (0, 0, w, h), MUC, 0.9)
    _phu(tr, lambda v: v.poly([(56, h - 33), (44, h - 10), (88, h - 35)]), (0, 0, w, h), GIAY, 1.0)


def sinh_cho() -> list:
    ol = KK.to([KK.khung(OLC, OLC, lambda t, p=p: ong_lao_chai(t, OLC / 2, OLC - 24, K * 1.6, p), seed=100 + p) for p in (0, 1)], 2)
    chung.luu(ol, "nhan_vat/ong_lao_chai.png")
    dang_ky("nhan_vat/ong_lao_chai.png", ti_le=TI, khung=[OLC, OLC], khung_px=[OLC, OLC], cot=2, hang=1, chan_px=[OLC / 2, OLC - 24],
            hoat_canh={"ngoi": [0], "rit_dieu": [1]}, fps_goi_y={"ngoi": 1},
            ghi_chu="Ông Lão Chài (06 §3.1, Chợ phiên 05 §4.6): đặt chân (chan_px) tại giữa đáy ô 'C' (thúng hàng) lệch 1 ô trái, xếp theo y. "
                    "Luân phiên ngoi ↔ rit_dieu mỗi 3–5 s (ngẫu nhiên) — không động liên tục. Cỡ cùng tỉ lệ Long Quân (×1,6).")
    olc_lon = KK.khung(512, 512, lambda t: ong_lao_chai(t, 256, 470, K * 3.4, 0), seed=102)
    chung.luu(olc_lon, "ui/man/cho_ong_lao.png")
    dang_ky("ui/man/cho_ong_lao.png", ti_le=TI, khung=[512, 512], khung_px=[512, 512], cot=1, hang=1, chan_px=[256, 470],
            ghi_chu="chân dung Ông Lão Chài ở bảng Chợ (128 logic, góc trái trên bảng, cạnh bong_thoai)")
    S = 240
    fr = [KK.khung(S, S, lambda t, k_=k_: met(t, S, k_), seed=110) for k_ in ("thuong", "het_tien", "da_mua")]
    fr += [KK.khung(S, S, lambda t, id_=id_: mon_cho(t, id_, S), seed=120 + i) for i, id_ in enumerate(CHO_MON)]
    fr.append(np.zeros((S, S, 4), np.uint8))
    mt = KK.to(fr, 4)
    tg = KK.khung(160, 64, the_gia, seed=130)
    bt = KK.khung(480, 176, bong_thoai, seed=131)
    W_ = mt.shape[1]
    to = np.zeros((mt.shape[0] + 240, W_, 4), np.uint8)       # hàng 3 (240 px) chứa thẻ giá + lời thoại → tờ = khung × 4 cột × 3 hàng
    to[:mt.shape[0]] = mt
    to[mt.shape[0]:mt.shape[0] + 64, 0:160] = tg
    to[mt.shape[0]:mt.shape[0] + 176, 200:680] = bt
    chung.luu(to, "ui/man/cho.png")
    y2 = mt.shape[0]
    dang_ky("ui/man/cho.png", ti_le=TI, khung=[S, S], khung_px=[S, S], cot=4, hang=3,
            thu_tu=["met", "met_het_tien", "met_da_mua"] + CHO_MON + [""],
            vung={"the_gia": [0, y2, 160, 64], "bong_thoai": [200, y2, 480, 176]},
            le_9_slice={"the_gia": 24, "bong_thoai": {"trai": 64, "phai": 64, "tren": 30, "duoi": 46}},
            ghi_chu="Bảng Chợ (05 §4.6): mỗi món = mẹt 60 logic (met / met_het_tien khi thiếu sò / met_da_mua có triện) + hình món (cùng tâm, "
                    "thu ×0,8) + thẻ giá 9-slice dưới (chữ số + ui/tien.png vo_so). Bảng: ui/man/ket_qua.png › to_giay 9-slice; chân dung "
                    "ui/man/cho_ong_lao.png + bong_thoai (câu thoại 8 câu xoay vòng, chữ mực 9 px logic). Nút Mua / Đi tiếp: ui/nut.png.")
    return [("nhan_vat/ong_lao_chai.png", ol, 1), ("ui/man/cho_ong_lao.png", olc_lon, 0.5), ("ui/man/cho.png", to, 0.5)]


# ================================================================ Kết quả, Hồi sinh (05 §4.8)

def bang_ket(tr, thang: bool, w=1000, h=280):
    """Băng tiêu đề THẮNG (vải chàm, vành nhũ, đuôi nheo hai đầu, mặt trống nhỏ hai bên) / THUA (giấy son xé, vết mực loang). Chữ do F
    (24 px logic, GIAY)."""
    rnd = random.Random(7 if thang else 8)
    y0, y1 = 50, h - 50
    if thang:
        tail = [(0, y0 + 10), (110, y0), (110, y1), (0, y1 - 10), (50, (y0 + y1) / 2)]
        tail2 = [(w, y0 + 10), (w - 110, y0), (w - 110, y1), (w, y1 - 10), (w - 50, (y0 + y1) / 2)]
        for P in (tail, tail2):
            _phu(tr, lambda v, P=P: v.poly(P), (0, 0, w, h), MUC, 1.0, mep=0.3)
            m, x0, y0_ = _phu(tr, lambda v, P=P: v.poly([(x * 0.94 + (w * 0.03 if x > w / 2 else 6), y) for x, y in P]), (0, 0, w, h), CHAM, 1.0)
        body = run([(80, y0 - 20), (w - 80, y0 - 20), (w - 80, y1 + 20), (80, y1 + 20)], 1.6, 12, 3)
        _phu(tr, lambda v: v.poly(body), (0, 0, w, h), MUC, 1.0, mep=0.4)
        m, x0, y0_ = _phu(tr, lambda v: v.poly([(96, y0 - 4), (w - 96, y0 - 4), (w - 96, y1 + 4), (96, y1 + 4)]), (0, 0, w, h), NHU, 1.0)
        m, x0, y0_ = _phu(tr, lambda v: v.poly([(110, y0 + 10), (w - 110, y0 + 10), (w - 110, y1 - 10), (110, y1 - 10)]), (0, 0, w, h), CHAM, 1.0)
        tr.nhan(m, x0, y0_, "#C9B98F", 0.25, van=1.0)

        def rc(v):
            for x in range(120, w - 120, 26):
                v.poly([(x, y0 + 10), (x + 18, y0 + 10), (x + 9, y0 + 22)])
                v.poly([(x, y1 - 10), (x + 18, y1 - 10), (x + 9, y1 - 22)])
        _phu(tr, rc, (0, 0, w, h), NHU, 1.0)
        for x in (60, w - 60):
            D.mat_trong(tr, x, h / 2, 64, sang=0.6, quang=False, nhu=True)
    else:
        P = []
        n = 40
        for i in range(n + 1):
            P.append((60 + (w - 120) * i / n, y0 + rnd.uniform(-12, 8)))
        for i in range(n + 1):
            P.append((w - 60 - (w - 120) * i / n, y1 + rnd.uniform(-8, 12)))
        _nhan(tr, lambda v: v.poly([(x + 6, y + 8) for x, y in P]), (0, 0, w, h), MUC, 0.85, mep=0.5)
        m, x0, y0_ = _phu(tr, lambda v: v.poly(P), (0, 0, w, h), SON, 1.0, mep=0.6)
        tr.nhan(m, x0, y0_, "#C9B98F", 0.3, van=1.0)
        n2 = nhieu_muot(h, w, 14, 3)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        for (cx, cy, r) in ((w * 0.12, h * 0.7, 120), (w * 0.86, h * 0.3, 100)):
            d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
            lo = ((1 - d) * 2.5 + (n2 - 0.5) * 2.0 > 0.6).astype(np.float32)
            from scipy import ndimage as _nd
            lo = _nd.gaussian_filter(lo, 0.8)
            tr.nhan(lo * (tr.a > 0.5), 0, 0, MUC, 0.88, mep=0.5, lo=0.4)
        _nhan(tr, lambda v: (v.duong([(90, y0 + 22), (w - 90, y0 + 18)], 3), v.duong([(90, y1 - 20), (w - 90, y1 - 24)], 3)), (0, 0, w, h), MUC, 0.8)


def vach_chia(tr, w=880, h=40):
    """Vạch chia dòng kết quả: chỉ mực + chuỗi chấm tròn tiếp tuyến ở giữa."""
    def f(v):
        v.duong([(10, h / 2), (w / 2 - 70, h / 2)], 2.4)
        v.duong([(w / 2 + 70, h / 2), (w - 10, h / 2)], 2.4)
        for i in range(-2, 3):
            v.vong(w / 2 + i * 28, h / 2, 9, 2.2)
            v.tron(w / 2 + i * 28, h / 2, 3)
    _nhan(tr, f, (0, 0, w, h), MUC, 0.85)


def hoi_sinh(tr, pha=0):
    """Tranh Hồi sinh (05 §4.8: 'Long Quân quỳ, nước dâng quanh'): Long Quân quỳ gục đầu, mắt nhắm, tay buông, nước chàm dâng tới ngực,
    sóng Đông Sơn cuộn quanh, vành bọt điệp; pha 0..2 = gợn nước (4 fps). Nền trong suốt — đặt trên nền trận tối 60%."""
    import kg_nhan_vat as NV
    if "quy_x" not in NV.TU_THE:
        base = dict(NV.TU_THE["dung_x0"])
        base.update(mat="nham", mieng="meo", oy=1.2, lech=-4.0, gio=-0.3,
                    tt=[(-5.0, -14.6), (-6.0, -10.6), (-5.4, -6.8)], tp=[(5.0, -14.6), (6.0, -10.6), (5.4, -6.8)], nam_t=True, nam_p=True)
        NV.TU_THE["quy_x"] = base
    S = 1024
    c = S / 2
    rnd = random.Random(3)
    P = []
    for i in range(72):
        a = i / 72 * 6.2832
        r = 380 + 18 * math.sin(a * 9 + pha * 2.1) + rnd.uniform(-6, 6)
        P.append((c + math.cos(a) * r, c + 120 + math.sin(a) * r * 0.42))
    _phu(tr, lambda v: v.poly(P), (0, 0, S, S), MUC, 1.0, mep=0.4)
    m, x0, y0 = _phu(tr, lambda v: v.poly([(c + (x - c) * 0.96, c + 120 + (y - c - 120) * 0.94) for x, y in P]), (0, 0, S, S), CHAM, 1.0)
    tr.nhan(m, x0, y0, "#C9B98F", 0.25, van=1.0)

    def song(v):
        for j, rr in enumerate((330, 260, 190, 120)):
            for i in range(14):
                a0 = i / 14 * 6.2832 + j * 0.3 + pha * 0.15
                pts = [(c + math.cos(a0 + t * 0.3) * rr, c + 120 + math.sin(a0 + t * 0.3) * rr * 0.42 - 8 * math.sin(t * math.pi)) for t in
                       [k / 8 for k in range(9)]]
                v.net(pts, 1.2, 4.2)
                hx, hy = pts[-1]
                v.net(xoan(hx - 4, hy + 3, 9, 1.2, 14, goc=-1.0), 3.4, 1.0)
    sm, _, _ = tr.mat_na(song, (0, 0, S, S))
    tr.phu(sm * m, x0, y0, TRANG, 0.85)
    lq = KK.khung(S, S, lambda t: NV.ve_long_quan(t, c, c + 250, k=NV.KH * 2.3, tt="quy_x", seed=4), seed=11)
    yy = np.arange(S)[:, None]
    cat = (yy < c + 150 + 10 * np.sin(np.arange(S)[None, :] / 26 + pha)).astype(np.float32)
    al = lq[..., 3].astype(np.float32) / 255 * cat
    rgb = lq[..., :3].astype(np.float32) / 255
    tr.img = tr.img * (1 - al[..., None]) + rgb * al[..., None]
    tr.a = np.maximum(tr.a, al)

    def bot(v):
        for i in range(26):
            a = math.pi + i / 25 * math.pi
            x = c + math.cos(a) * 120
            y = c + 150 - math.sin(a) * 18
            v.tron(x, y + 8, rnd.uniform(5, 10))
        v.net([(c - 130, c + 158), (c, c + 168), (c + 130, c + 158)], 6, 6, muot_n=4)
    _phu(tr, bot, (0, 0, S, S), TRANG, 0.95)
    _nhan(tr, lambda v: v.net([(c - 140, c + 166), (c, c + 178), (c + 140, c + 166)], 3, 3, muot_n=4), (0, 0, S, S), MUC, 0.8)


def sinh_ket_qua() -> list:
    bt = KK.khung(1000, 280, lambda t: bang_ket(t, True), seed=140)
    bs = KK.khung(1000, 280, lambda t: bang_ket(t, False), seed=141)
    tg = KK.khung(384, 384, lambda t: to_giay(t, 384, 384, 3), seed=142)
    vc = KK.khung(880, 40, vach_chia, seed=143)
    W_ = 1000
    H_ = 280 * 2 + 384 + 40
    to = np.zeros((H_, W_, 4), np.uint8)
    to[0:280] = bt
    to[280:560] = bs
    to[560:944, 0:384] = tg
    to[944:984, 0:880] = vc
    chung.luu(to, "ui/man/ket_qua.png")
    dang_ky("ui/man/ket_qua.png", ti_le=TI, khung_px=[W_, H_],
            vung={"bang_thang": [0, 0, 1000, 280], "bang_thua": [0, 280, 1000, 280], "to_giay": [0, 560, 384, 384], "vach_chia": [0, 944, 880, 40]},
            le_9_slice={"to_giay": 64, "bang_thang": {"trai": 200, "phai": 200, "tren": 0, "duoi": 0}, "bang_thua": {"trai": 120, "phai": 120, "tren": 0, "duoi": 0}},
            vung_chu_bang_px=[180, 60, 640, 160],
            ghi_chu="Kết quả (05 §4.8): bang_thang / bang_thua 250 × 70 logic ở trên (chữ THẮNG / THUA 24 px logic GIAY trong vung_chu_bang_px; "
                    "giãn ngang 9-slice nếu tiếng Anh dài); to_giay = tờ giấy dó 9-slice (lề 64) chứa các dòng số (chữ mực), vach_chia giữa các "
                    "nhóm; 'Bị hạ bởi' viết son trên to_giay; thẻ mới dùng ui/khung_9.png; nút Về Làng / +50% vỏ sò: ui/nut.png. Thắng: đóng "
                    "ui/dau_trien.png › vuong cạnh băng. Cũng dùng to_giay cho bảng Chợ, Thư Tịch.")
    # Vẽ trên khung 1024² rồi cắt về vùng có hình (alpha 111–905 × 179–800) → 816 × 640, 3 khung: tờ thay
    # 2048² (khung 4 trống) — xếp DỌC (816 × 1920, ≤ 2048 px của 07 §10): ASTC 4,19 → 1,57 MB (APK). Tâm cũ (512, 632) → (408, 464).
    HX, HY, HW, HH = 104, 168, 816, 640
    fr = [KK.khung(1024, 1024, lambda t, p=p: hoi_sinh(t, p), seed=150)[HY:HY + HH, HX:HX + HW] for p in range(3)]
    hs = np.concatenate(fr, axis=0)
    chung.luu(hs, "ui/man/hoi_sinh.png")
    dang_ky("ui/man/hoi_sinh.png", ti_le=TI, khung=[HW, HH], khung_px=[HW, HH], cot=1, hang=3, hoat_canh={"gon": [0, 1, 2]},
            fps_goi_y={"gon": 4}, tam_px=[512 - HX, 632 - HY],
            ghi_chu="Hồi sinh? (05 §4.8): tranh 204 × 160 logic giữa màn trên nền trận tối 60%, khung 0–2 gợn nước 4 fps; dưới tranh 3 nút (ui/nut.png): "
                    "[Xem quảng cáo · hồi 50%] [30 Ngọc] [Thôi]. Không đếm ngược.")
    return [("ui/man/ket_qua.png", to, 0.5), ("ui/man/hoi_sinh.png", hs, 0.25)]


# ================================================================ Chọn chương (05 §4.3)

CC_W, CC_H = 640, 960
## Thẻ chương 4 Phong Châu (bản 1.1.0, story 009): giấy = màu nhuộm chương 4 (chuong.json › nhuom.nhan), nền = chàm lục bến sông trung du.
## Để riêng ở đây, không thêm vào kg_mau.CHUONG (bảng đó do các tờ chương 1–3 dùng).
CHUONG_THE_4 = {"giay": "#E6E2C8", "nen": "#2E4A44", "nhan": "#E7A321", "ten": "Bến nước Phong Châu"}


def _bong_trum(tr, chuong, cx, cy, k):
    """Bóng trùm trên thẻ chương (khối mực đục trắng, mắt son): 1 Ngư Tinh trồi khỏi sóng (dự phòng khi chưa có tờ trùm thật);
    2 Hồ Tinh cáo chín đuôi ngồi trên gò, đuôi xoè cong; 3 Mộc Tinh cây cổ thụ mặt người, rễ ôm trống."""
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.0, chuong)
    if chuong == 1:
        body = [(-50, 40), (-40, 10), (-24, -6), (-6, -10), (8, -26), (14, -50), (30, -64), (46, -58), (52, -44), (42, -34), (30, -36),
                (24, -18), (16, 2), (0, 14), (-20, 24), (-30, 44)]
        H.khoi(muot(body, 4, kin=True))
        H.khac_poly([(34, -48), (56, -56), (54, -40)], het=True)
        H.phan(tron(36, -58, 2.6), SON, vien=0.6)
    elif chuong == 2:
        # chín đuôi xoè sau lưng (đuôi cong, thuôn, khía lông đục trắng, chóp đuôi son)
        for j in range(9):
            a = math.radians(-168 + j * 19.5)
            L = 64 + 8 * math.cos(j * 1.3)
            pts = [(2, 26)]
            for t in (0.25, 0.5, 0.75, 1.0):
                bend = 9 * math.sin(t * math.pi) * (1 if j < 4.5 else -1)
                pts.append((2 + math.cos(a) * L * t - math.sin(a) * bend, 26 + math.sin(a) * L * t * 0.85 + math.cos(a) * bend))
            H.net(pts, 2.4, 0, wfn=lambda t: 2.0 + 7.5 * math.sin(math.pi * min(1, t * 0.9)) ** 0.7, muot_n=4)
            tip = pts[-1]
            H.phan(tron(tip[0], tip[1], 3.0), SON, vien=0.5)
            mid = pts[2]
            H.khac([(mid[0] - 1.5, mid[1] - 1), (mid[0] + 1.5, mid[1] + 1)], 0.35, het=True)
        H.khoi(muot([(-15, 40), (-16, 14), (-10, -10), (-5, -22), (5, -22), (10, -10), (15, 14), (13, 40)], 3, kin=True))
        H.khoi([(-6, -20), (-10, -37), (-1, -26), (3, -26), (9, -37), (6, -20)])
        H.khoi(muot([(-8, -25), (8, -25), (4, -15), (0, -10), (-4, -15)], 2, kin=True))
        H.khac([(-6, 6), (0, 16), (6, 6)], 0.5, het=True)
        H.phan(tron(-3.4, -19.5, 1.4), SON, vien=0.3)
        H.phan(tron(3.4, -19.5, 1.4), SON, vien=0.3)
        H.khoi(muot([(-46, 40), (46, 40), (38, 50), (-38, 50)], 2, kin=True))
    else:
        trunk = [(-16, 50), (-12, 10), (-18, -20), (-30, -40), (-14, -34), (-6, -52), (4, -36), (20, -50), (16, -26), (12, 10), (18, 50)]
        H.khoi(muot(trunk, 3, kin=True))
        for j in range(6):
            a = math.radians(-160 + j * 28)
            H.net([(0, -40), (math.cos(a) * 46, -40 + math.sin(a) * 36)], 3.0, 0.8, muot_n=3)
        H.khac_poly([(-8, -10), (-3, -12), (-4, -8)], het=True)
        H.khac_poly([(4, -12), (9, -10), (4, -8)], het=True)
        H.khac([(-6, 2), (0, 5), (6, 2)], 0.8, het=True)
        for x in (-10, -4, 4, 10):
            H.khac([(x, 14), (x * 1.1, 44)], 0.4, het=True)
        H.phan(tron(-5, -10, 1.2), SON, vien=0.0)
        H.phan(tron(6, -10, 1.2), SON, vien=0.0)
        for s in (-1, 1):
            H.net([(s * 12, 40), (s * 30, 52), (s * 42, 50)], 2.6, 1.0, muot_n=3)
        # trống đồng nhỏ giữa rễ
        H.phan(tron(26, 46, 7, 2.6), NGHE, vien=0.6)
    H.in_len(tr, nen_giay=False, lo=0.35)


def the_chuong(tr, chuong: int, khoa=False):
    """Thẻ chương 160 × 240 logic: giấy theo chương (06 §0.2), cảnh nền chương (sóng / đầm đêm / rừng / bến sông dưới đồi trung du), trùm
    (chương 1: Ngư Tinh thật của luồng D; 4: Giao Long thật của kg_trum_c4; 2–3: bóng mực), khung mực + mộc son số chương; khoa = chỉ còn
    bóng mực + gạch (05 §4.3 'Thắng chương trước để mở')."""
    from kg_mau import CHUONG
    w, h = CC_W, CC_H
    g = CHUONG[chuong] if chuong in CHUONG else CHUONG_THE_4
    box = run([(6, 6), (w - 6, 6), (w - 6, h - 6), (6, h - 6)], 1.8, 12, chuong)
    _phu(tr, lambda v: v.poly(box), (0, 0, w, h), MUC, 1.0, mep=0.4)
    inner = [(26, 26), (w - 26, 26), (w - 26, h - 26), (26, h - 26)]
    sub = Tranh(w, h, ss=2, seed=200 + chuong, giay=g["giay"], toi_mep=0.15)
    mm = np.zeros((h, w), np.float32)
    mm[26:h - 26, 26:w - 26] = 1
    yy = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    if chuong == 1:
        sea = mm * (yy > 520)
        duc = C.hoa_van_song(sub, 11, 70.0, 28.0, vong_day=True)
        C.in_vung(sub, sea * (1 - duc * 0.8), CHAM, 0.92, van=0.3)
        D.mat_trong(sub, w * 0.24, 150, 56, sang=0.4, quang=True)
        thuyen_dong_son(sub, w * 0.22, 600, K * 0.9, lat=False, dai=0.8, nguoi=True, bong=False, seed=4)
    elif chuong == 2:
        C.in_vung(sub, mm, g["nen"], 0.68, van=0.3)
        C.in_vung(sub, mm * (yy > 640), MUC, 0.55)
        D.mat_trong(sub, w * 0.76, 150, 46, sang=0.2, quang=False)
        for i in range(7):
            x = 50 + i * 90
            sub.muc(lambda v, x=x: v.net([(x, 900), (x + 8, 690 - (i % 3) * 30)], 4, 1.5), (x - 20, 620, x + 30, 910), a=0.9)
    elif chuong == 4:
        # bến sông Phong Châu (docs/10 §4): trời chàm lục nhạt, hai lớp đồi bát úp trung du, mặt trống lặn sau đồi, sông sóng chàm, lau
        C.in_vung(sub, mm, g["nen"], 0.30, van=0.4)
        D.mat_trong(sub, w * 0.27, 176, 48, sang=0.3, quang=False)
        # hai dải đồi bát úp liền nhau (trung du Phong Châu): xa nhạt, gần đậm; mỗi dải = đường viền các bướu nửa elip nối liền
        for y0, buou, a in ((560, ((60, 120, 70), (220, 150, 92), (400, 130, 80), (590, 140, 96)), 0.36),
                            (590, ((0, 110, 52), (150, 120, 66), (330, 110, 58), (500, 130, 74), (660, 120, 60)), 0.68)):
            vien = []
            for xi in range(16, 626, 6):
                cao = max(A * math.sqrt(max(0.0, 1 - ((xi - c) / r) ** 2)) for c, r, A in buou)
                vien.append((xi, y0 - cao))
            pts = vien + [(626, 650), (16, 650)]
            sub.muc(lambda v, pts=pts: v.poly(pts), (0, 380, w, 660), a=a)
        song = mm * (yy > 600)
        duc = C.hoa_van_song(sub, 13, 70.0, 28.0, vong_day=True)
        C.in_vung(sub, song * (1 - duc * 0.8), CHAM, 0.9, van=0.3)
        for i in range(6):
            x = 40 + i * 22
            sub.muc(lambda v, x=x, i=i: v.net([(x, 650), (x + 6 - (i % 2) * 10, 548 + (i % 3) * 20)], 6, 2), (x - 20, 520, x + 24, 660), a=0.95)
    else:
        C.in_vung(sub, mm, g["nen"], 0.42, van=0.4)
        for i in range(5):
            x = 40 + i * 140
            sub.muc(lambda v, x=x: v.net([(x, 940), (x + 20, 300), (x + 4, 0)], 26, 10), (x - 40, 0, x + 60, 940), a=0.85)
    lop = Tranh(w, h, ss=2, seed=300 + chuong, giay=None, toi_mep=0.0)
    trum_that = (chuong == 1 and _ngu_tinh_tranh(lop, w / 2 - 10, 470)) or (chuong == 4 and _giao_long_tranh(lop))
    if not trum_that:
        _bong_trum(lop, chuong, w / 2, 610, 5.6)
    else:
        # sóng trước thân (thân trồi khỏi nước): dải bọt + sóng chàm đè chân
        m2 = (yy > 640).astype(np.float32) * mm
        duc2 = C.hoa_van_song(lop, 12, 70.0, 28.0, vong_day=True)
        lop.phu(m2 * (1 - duc2 * 0.8), 0, 0, CHAM, 0.95)
        lop.phu(m2 * duc2 * 0.8, 0, 0, GIAY, 0.9)
        nn = nhieu_muot(h, w, 6, 9)
        bot = ((yy > 628 + (nn - 0.5) * 16) & (yy < 648 + (nn - 0.5) * 16)).astype(np.float32) * mm
        lop.phu(bot, 0, 0, TRANG, 0.95)
    if khoa:
        # chưa mở: trùm chỉ là bóng mực
        lop.img[:] = np.array([0x1C, 0x18, 0x14], np.float32) / 255
    al = lop.a[..., None] * mm[..., None]
    sub.img = sub.img * (1 - al) + lop.img * al
    m = mm[..., None]
    tr.img = tr.img * (1 - m) + sub.img * m
    tr.a = np.maximum(tr.a, mm)
    _nhan(tr, lambda v: (v.duong(inner + [inner[0]], 4), v.duong([(40, 40), (w - 40, 40), (w - 40, h - 40), (40, h - 40), (40, 40)], 1.6)),
          (0, 0, w, h), MUC, 1.0)
    _phu(tr, lambda v: v.poly([(26, h - 210), (w - 26, h - 210), (w - 26, h - 26), (26, h - 26)]), (0, 0, w, h), MUC, 0.9)
    _phu(tr, lambda v: v.poly(run([(44, 44), (150, 40), (154, 146), (40, 150)], 1.6, 8, chuong)), (0, 0, w, h), SON, 1.0, mep=0.5)
    if khoa:
        tr.nhan(mm, 0, 0, MUC, 0.55)
        tr.gach(lambda v: v.poly(inner), (0, 0, w, h), goc=-0.785, khoang=12, day=2.6, a=0.55)


def cong_tac(tr, ac_mong: bool, w=360, h=120):
    """Công tắc Thường / Ác Mộng: rãnh mực, núm mặt trống trượt (trái = Thường giấy, phải = Ác Mộng son + mực loang)."""
    _phu(tr, lambda v: v.poly(run([(8, 20), (w - 8, 20), (w - 8, h - 20), (8, h - 20)], 1.0, 9, 2)), (0, 0, w, h), MUC, 1.0, mep=0.3)
    m, x0, y0 = _phu(tr, lambda v: v.poly([(20, 32), (w - 20, 32), (w - 20, h - 32), (20, h - 32)]), (0, 0, w, h), SON if ac_mong else GIAY_TOI, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.3, van=1.0)
    x = w - 64 if ac_mong else 64
    _phu(tr, lambda v: v.tron(x, h / 2, 52), (0, 0, w, h), MUC, 1.0)
    D.mat_trong(tr, x, h / 2, 42, sang=0.4, quang=False)


def dau_tick(tr, ac_mong: bool, S=128):
    """Dấu ✓ đã thắng (triện tròn nhỏ): chàm = Thường, son = Ác Mộng; nét ✓ khắc trắng."""
    c = S / 2
    m, x0, y0 = tr.mat_na(lambda v: v.tron(c, c, 50), (0, 0, S, S))
    km, _, _ = tr.mat_na(lambda v: (v.net([(c - 24, c + 2), (c - 6, c + 20), (c + 26, c - 22)], 12, 9), v.vong(c, c, 42, 4)), (0, 0, S, S))
    tr.nhan(np.clip(m - km, 0, 1), x0, y0, SON if ac_mong else CHAM, 0.95, mep=0.6, lo=0.7, van=0.3)


def _giu_the_cu(to: np.ndarray, giu: tuple) -> np.ndarray:
    """Giữ nguyên ô của các thẻ đã phát hành (`giu`, cả hai hàng mo / khoa) từ tờ chon_chuong.png đang có (3 hoặc 4 cột).
    Lý do (story 009, 11/11/2026): thẻ I trong tờ 1.0 sinh lúc tờ trum/ngu_tinh.png còn cỡ cũ — chạy lại ra Ngư Tinh nhỏ hơn hẳn. Thêm thẻ IV
    không được đổi thẻ người chơi đã quen. Muốn vẽ lại hết thì đặt LLQ_VE_LAI_THE=1."""
    if os.environ.get("LLQ_VE_LAI_THE") == "1":
        return to
    p = os.path.join(chung.DIR_ASSETS, "ui/man/chon_chuong.png")
    if not os.path.exists(p):
        return to
    cu = np.asarray(Image.open(p).convert("RGBA"))
    cot_cu = cu.shape[1] // CC_W
    if cu.shape[0] != 2 * CC_H or cot_cu < max(giu):
        return to
    to = to.copy()
    cot_moi = to.shape[1] // CC_W
    for hang in (0, 1):
        for ch in giu:
            o_cu = cu[hang * CC_H:(hang + 1) * CC_H, (ch - 1) * CC_W:ch * CC_W]
            if cot_moi >= ch:
                to[hang * CC_H:(hang + 1) * CC_H, (ch - 1) * CC_W:ch * CC_W] = o_cu
    return to


def sinh_chon_chuong() -> list:
    fr = []
    for kh in (False, True):
        for ch in (1, 2, 3):
            fr.append(KK.khung(CC_W, CC_H, lambda t, ch=ch, kh=kh: the_chuong(t, ch, kh), seed=160 + ch))
    to = KK.to(fr, 3)
    to = _giu_the_cu(to, (1, 2, 3))
    chung.luu(to, "ui/man/chon_chuong.png")
    dang_ky("ui/man/chon_chuong.png", ti_le=TI, khung=[CC_W, CC_H], khung_px=[CC_W, CC_H], cot=3, hang=2,
            thu_tu=["chuong_1", "chuong_2", "chuong_3", "chuong_1_khoa", "chuong_2_khoa", "chuong_3_khoa"],
            o_so_px=[44, 44, 110, 106], vung_chu_px=[26, CC_H - 210, CC_W - 52, 184],
            ghi_chu="Chọn chương (05 §4.3): thẻ 160 × 240 logic, vuốt ngang (thẻ giữa 1×, hai bên 0,82× lệch). Số chương (I, II, III / 1 2 3) chữ "
                    "GIAY trong o_so_px (mộc son); tên chương + 'Xa nhất: phòng n' chữ GIAY trong vung_chu_px (băng mực); dấu ✓ "
                    "(ui/man/chon_chuong_phu.png) góc trên-phải. *_khoa: chưa mở + dòng 'Thắng chương trước để mở'. Thẻ IV trở đi: "
                    "ui/man/chon_chuong_them.png (tờ này đã 1920 px, thêm cột sẽ vượt trần 2048 px).")
    # Thẻ chương 4 trở đi (story 009, 1.1.0): tờ riêng, cùng cỡ ô và cùng vùng chữ; một cột mỗi thẻ, hàng 0 mo / hàng 1 khoa.
    them = [KK.khung(CC_W, CC_H, lambda t, kh=kh: the_chuong(t, 4, kh), seed=164) for kh in (False, True)]
    to2 = KK.to(them, 1)
    chung.luu(to2, "ui/man/chon_chuong_them.png")
    dang_ky("ui/man/chon_chuong_them.png", ti_le=TI, khung=[CC_W, CC_H], khung_px=[CC_W, CC_H], cot=1, hang=2,
            thu_tu=["chuong_4", "chuong_4_khoa"], o_so_px=[44, 44, 110, 106], vung_chu_px=[26, CC_H - 210, CC_W - 52, 184],
            ghi_chu="Thẻ chương 4 Phong Châu (1.1.0, story 009): Giao Long thật (trum/giao_long.png) trồi khỏi bến sông dưới đồi trung du. "
                    "Cùng bố cục ô với ui/man/chon_chuong.png; thêm chương sau thì thêm cột (≤ 3 cột để không vượt 2048 px).")
    ct = [KK.khung(360, 120, lambda t, a=a: cong_tac(t, a), seed=170) for a in (False, True)]
    dt = [KK.khung(128, 128, lambda t, a=a: dau_tick(t, a), seed=171) for a in (False, True)]
    ph = np.zeros((120 + 128, 720, 4), np.uint8)
    ph[0:120, 0:360] = ct[0]
    ph[0:120, 360:720] = ct[1]
    ph[120:248, 0:128] = dt[0]
    ph[120:248, 128:256] = dt[1]
    chung.luu(ph, "ui/man/chon_chuong_phu.png")
    dang_ky("ui/man/chon_chuong_phu.png", ti_le=TI, khung_px=[720, 248],
            vung={"cong_tac_thuong": [0, 0, 360, 120], "cong_tac_ac_mong": [360, 0, 360, 120], "tick_thuong": [0, 120, 128, 128],
                  "tick_ac_mong": [128, 120, 128, 128]},
            ghi_chu="công tắc Thường / Ác Mộng 90 × 30 logic (chỉ hiện khi chương đã thắng Thường; chữ hai bên do F); dấu ✓ đã thắng 32 logic. "
                    "Hàng vũ khí: ui/khung_9.png + ui/bieu_tuong_vu_khi.png (luồng D).")
    return [("ui/man/chon_chuong.png", to, 0.25), ("ui/man/chon_chuong_them.png", to2, 0.25), ("ui/man/chon_chuong_phu.png", ph, 1)]


# ================================================================ Thư Tịch (05 §4.11, §4.13)

def trang_sach(tr, w=512, h=512):
    """Trang Thư Tịch 9-slice: giấy dó, gáy khâu chỉ bên trái (lỗ + mũi chỉ chàm), viền mực kép, góc son."""
    to_giay(tr, w, h, 9, mep_xe=False)
    _phu(tr, lambda v: v.poly([(8, 8), (70, 8), (70, h - 8), (8, h - 8)]), (0, 0, w, h), MUC, 0.92)

    def chi(v):
        for y in range(40, h - 30, 56):
            v.tron(40, y, 6)
            v.duong([(40, y), (40, y + 56)], 3)
            v.duong([(8, y), (40, y)], 3)
    _phu(tr, chi, (0, 0, w, h), CHAM_NHAT, 1.0)


def o_trang(tr, tt="mo", S=192):
    """Ô trang trong lưới Thư Tịch (48 logic): mo = thẻ giấy có khung tranh nhỏ; chua_mo = thẻ mực gạch (F viết '?'); moi = mo + góc gấp son."""
    w = h = S
    box = run([(8, 10), (w - 10, 8), (w - 8, h - 10), (10, h - 8)], 1.0, 9, 3)
    _phu(tr, lambda v: v.poly(box), (0, 0, w, h), MUC, 1.0, mep=0.4)
    inner = [(20, 20), (w - 20, 20), (w - 20, h - 20), (20, h - 20)]
    if tt == "chua_mo":
        m, x0, y0 = _phu(tr, lambda v: v.poly(inner), (0, 0, w, h), GIAY_TOI, 1.0)
        tr.nhan(m, x0, y0, MUC, 0.7)
        tr.gach(lambda v: v.poly(inner), (0, 0, w, h), goc=-0.785, khoang=10, day=2.4, a=0.5)
        return
    m, x0, y0 = _phu(tr, lambda v: v.poly(inner), (0, 0, w, h), GIAY, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.35, van=1.0)
    _nhan(tr, lambda v: v.duong([(34, 34), (w - 34, 34), (w - 34, h - 60), (34, h - 60), (34, 34)], 3), (0, 0, w, h), MUC, 0.85)
    if tt == "moi":
        _phu(tr, lambda v: v.poly([(w - 20, 20), (w - 70, 20), (w - 20, 70)]), (0, 0, w, h), SON, 1.0)


# Review chéo M2: id + thứ tự = `nhom[]` của assets/data/thu_tich.json (04 §5.1) — tests/test_hinh_man.gd › test_thu_tich_dai_khop_nhom.
# Không dải mực (nhãn chữ mực trên dải mực không đọc được); dải tối → chữ giấy, dải nghệ → chữ mực.
DAI_MAU = [("quai", LUC), ("trum_phu", THO), ("trum", SON), ("vu_khi", NGHE), ("van_hoa", CHAM)]


def dai_danh_dau(tr, mau, w=96, h=256):
    """Dải lụa đánh dấu nhóm (treo từ mép trên trang, đuôi chẻ)."""
    P = [(10, 0), (w - 10, 0), (w - 10, h - 10), (w / 2, h - 46), (10, h - 10)]
    _phu(tr, lambda v: v.poly([(x + 4, y + 4) for x, y in P]), (0, 0, w, h), MUC, 0.8)
    m, x0, y0 = _phu(tr, lambda v: v.poly(P), (0, 0, w, h), mau, 1.0, mep=0.3)
    tr.nhan(m, x0, y0, "#C9B98F", 0.25, van=1.0)
    _nhan(tr, lambda v: (v.duong([(18, 30), (w - 18, 30)], 2), v.duong([(18, 40), (w - 18, 40)], 1.2)), (0, 0, w, h), TRANG if mau == MUC else MUC, 0.6)


NHAN = [("tuong_truyen", CHAM), ("khao_co", THO), ("sang_tao", SON)]


def nhan_nguon(tr, mau, w=256, h=72):
    """Nhãn nguồn (03 §1.2): mộc chữ nhật mép sần in màu (chàm = Tương truyền, đồng = Theo khảo cổ, son = Sáng tạo của game); 9-slice."""
    P = run([(6, 8), (w - 6, 6), (w - 4, h - 8), (4, h - 6)], 1.4, 10, 2)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(P), (0, 0, w, h))
    km, _, _ = tr.mat_na(lambda v: v.duong([(14, 14), (w - 14, 14), (w - 14, h - 14), (14, h - 14), (14, 14)], 2.4), (0, 0, w, h))
    tr.nhan(np.clip(m - km, 0, 1), x0, y0, mau, 0.95, mep=0.6, lo=0.6, van=0.3)


def khung_tranh(tr, w=1088, h=832):
    """Khung tranh trang Thư Tịch / tranh truyện (256 × 192 logic + lề): viền mực dày, chỉ nghệ, góc vòng tiếp tuyến; lòng trong suốt."""
    _phu(tr, lambda v: v.poly(run([(6, 6), (w - 6, 6), (w - 6, h - 6), (6, h - 6)], 1.6, 12, 4)), (0, 0, w, h), MUC, 1.0, mep=0.4)
    _phu(tr, lambda v: v.duong([(22, 22), (w - 22, 22), (w - 22, h - 22), (22, h - 22), (22, 22)], 4), (0, 0, w, h), NGHE, 1.0)
    for (x, y) in ((22, 22), (w - 22, 22), (22, h - 22), (w - 22, h - 22)):
        _phu(tr, lambda v, x=x, y=y: v.tron(x, y, 15), (0, 0, w, h), MUC, 1.0)
        _phu(tr, lambda v, x=x, y=y: (v.vong(x, y, 10, 3), v.tron(x, y, 3.4)), (0, 0, w, h), NGHE, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.chu_nhat(32, 32, w - 32, h - 32), (0, 0, w, h))
    tr.xoa(m, x0, y0, 1.0)


def sinh_thu_tich() -> list:
    ts = KK.khung(512, 512, trang_sach, seed=180)
    ot = KK.to([KK.khung(192, 192, lambda t, k_=k_: o_trang(t, k_), seed=181) for k_ in ("mo", "chua_mo", "moi")], 3)
    dd = KK.to([KK.khung(96, 256, lambda t, m_=m_: dai_danh_dau(t, m_), seed=182) for _, m_ in DAI_MAU], 5)
    nn = KK.to([KK.khung(256, 72, lambda t, m_=m_: nhan_nguon(t, m_), seed=183) for _, m_ in NHAN], 3)
    kt = KK.khung(1088, 832, khung_tranh, seed=184)
    W_ = 1104
    H_ = 512 + 832 + 72
    to = np.zeros((H_, W_, 4), np.uint8)
    to[0:512, 0:512] = ts
    to[0:192, 520:520 + 576] = ot
    to[256:512, 520:520 + 480] = dd
    to[512:512 + 832, 0:1088] = kt
    to[1344:1416, 0:768] = nn
    chung.luu(to, "ui/man/thu_tich.png")
    vung_ = {"trang": [0, 0, 512, 512], "khung_tranh": [0, 512, 1088, 832]}
    for i, k_ in enumerate(("mo", "chua_mo", "moi")):
        vung_[f"o_{k_}"] = [520 + i * 192, 0, 192, 192]
    for i, (k_, _) in enumerate(DAI_MAU):
        vung_[f"dai_{k_}"] = [520 + i * 96, 256, 96, 256]
    for i, (k_, _) in enumerate(NHAN):
        vung_[f"nhan_{k_}"] = [i * 256, 1344, 256, 72]
    dang_ky("ui/man/thu_tich.png", ti_le=TI, khung_px=[W_, H_], vung=vung_,
            le_9_slice={"trang": {"trai": 96, "phai": 48, "tren": 48, "duoi": 48}, "nhan": 24, "khung_tranh": 40},
            ghi_chu="Thư Tịch (05 §4.11): trang = giấy 9-slice gáy khâu bên trái (phủ cả màn trên ui/man/man_nen.png). Lưới 5 nhóm: dải lụa "
                    "dai_<nhom> treo từ mép trên, đúng 5 nhóm `nhom[]` của assets/data/thu_tich.json (quai lục, trum_phu đồng, trum son, vu_khi nghệ, van_hoa chàm); "
                    "nhãn nhóm đặt TRONG lòng dải (y 60–200 px tờ), chữ GIAY trên dải tối, chữ MUC trên dải nghệ, ≤ 2 dòng × 5 ký tự + ô "
                    "o_mo / o_chua_mo ('?' + gợi ý chữ F) / o_moi. Một trang: khung_tranh (lòng trong suốt, đặt tranh 256 × 192 logic vào giữa) + "
                    "chữ mực + nhãn nguồn nhan_<loai> (chữ GIAY: 'Tương truyền' / 'Theo khảo cổ' / 'Sáng tạo của game'; bản dev 'Bản nháp' dùng "
                    "nhan_sang_tao). Nút Luyện trùm: ui/nut.png. Khung tranh cũng dùng cho tranh truyện t1–t8 (05 §4.13).")
    return [("ui/man/thu_tich.png", to, 0.5)]


# ================================================================ Màn khởi động (05 §4.1, tồn M1)

def khoi_dong(chu_dang_in=True) -> np.ndarray:
    """Tờ giấy dó tĩnh có triện son 'LẠC LONG QUÂN' + 'Trừ Yêu' + 'đang in…' (chơi thử M1 lượt 4: màn đen 6–7 s lúc mở app). Mặt trống in mờ
    phía sau (bản nghệ loãng), hai cành lá dừa mực ở góc. 1080 × 2400; cùng ảnh cho boot splash Godot (application/boot_splash/image) và
    splash Android. Chữ in sẵn vì boot splash không chạy code."""
    from PIL import ImageDraw, ImageFont
    from kg_khac import PHONG_DAM, PHONG_THUONG
    w, h = 1080, 2400
    tr = Tranh(w, h, ss=2, seed=2026, giay=GIAY, toi_mep=0.14)
    cx, cy = w / 2, h * 0.44
    sub = Tranh(900, 900, ss=2, seed=7, giay=None, toi_mep=0.0)
    D.mat_trong(sub, 450, 450, 420, sang=0.2, quang=False)
    a = sub.a * 0.16
    tr.img[int(cy - 450):int(cy + 450), int(cx - 450):int(cx + 450)] = (tr.img[int(cy - 450):int(cy + 450), int(cx - 450):int(cx + 450)] * (1 - a[..., None])
                                                                         + sub.img * a[..., None])
    for (x, y, g, L) in ((-20, 2420, -0.7, 120), (-30, 2300, -0.25, 96), (1100, 2420, -2.45, 120), (1110, 2300, -2.9, 96),
                         (-20, -20, 0.7, 100), (1100, -20, 2.45, 100)):
        D.la_dua(tr, x, y, K, goc=g, dai=L, seed=int(abs(x) + y))
    # triện son vuông: chữ khắc trắng (âm bản) như dấu thật
    S = 620
    x0, y0 = int(cx - S / 2), int(cy - S / 2)
    P = run([(x0 + 10, y0 + 14), (x0 + S - 8, y0 + 8), (x0 + S - 12, y0 + S - 10), (x0 + 8, y0 + S - 6)], 4.0, 14, 5)
    m, mx, my = tr.mat_na(lambda v: v.poly(P), (x0 - 20, y0 - 20, x0 + S + 20, y0 + S + 20))
    chu = Image.new("L", (S + 40, S + 40), 0)
    d = ImageDraw.Draw(chu)
    d.rectangle((40, 40, S, S), outline=255, width=12)
    f = ImageFont.truetype(PHONG_DAM, 150)
    for i, t in enumerate(("LẠC", "LONG", "QUÂN")):
        d.text(((S + 40) / 2, 150 + i * 168), t, font=f, fill=255, anchor="mm")
    km = np.asarray(chu, np.float32) / 255
    hh, ww = m.shape
    km = km[:hh, :ww]
    tr.nhan(np.clip(m - km, 0, 1), mx, my, SON, 0.95, mep=0.7, lo=0.8, van=0.35)
    # Trừ Yêu (mực, nét cọ) + đang in…
    im = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(im)
    d.text((cx, cy + S / 2 + 130), "Trừ Yêu", font=ImageFont.truetype(PHONG_DAM, 110), fill=255, anchor="mm")
    if chu_dang_in:
        d.text((cx, h - 330), "đang in…", font=ImageFont.truetype(PHONG_THUONG, 46), fill=255, anchor="mm")
    m2 = np.asarray(im, np.float32) / 255
    tr.nhan(m2, 0, 0, MUC, 1.0, mep=0.4, lo=0.4)
    # chuỗi vòng tiếp tuyến dưới chữ
    _nhan(tr, lambda v: [(v.vong(cx + i * 46, cy + S / 2 + 230, 14, 3), v.tron(cx + i * 46, cy + S / 2 + 230, 4)) for i in range(-5, 6)],
          (0, 0, w, h), MUC, 0.8)
    out = tr.rgba()
    return out


SPLASH_PNG = "ui/man/khoi_dong_splash.png"


def luu_splash_png() -> str:
    """Story 007 (07 §10 khởi động ≤ 3 s, APK ≤ 80 MB): bản PNG BẢNG 256 MÀU (không alpha) của khoi_dong.png cho boot splash Godot
    (project.godot application/boot_splash/image — Godot chỉ nhận PNG). Godot xuất ảnh splash THÔ (không qua trình nhập) và giải nó trên
    luồng chính trước khi nạp cảnh chính: RGBA 3,4 MB → bảng màu 1,9 MB (PSNR 41,8 dB — giấy dó + triện, mắt không thấy khác), ít dữ liệu
    phải giải nén hơn. `.import` = skip (không tạo texture trùng). Sinh lại từ PNG mỗi lần `sinh_khoi_dong`;
    `python3 tools/sinh_hinh/kgd_man.py --splash` chỉ làm bước này."""
    # 30/10/2026 (chủ dự án: một tên Việt mọi nơi): splash hiện TRƯỚC khi game biết ngôn ngữ → dùng bản không chữ "đang in…"
    # (khoi_dong_trong.png); chỉ còn triện + "Trừ Yêu" — tên riêng, giống nhau ở cả vi và en.
    src = os.path.join(chung.DIR_ASSETS, "ui", "man", "khoi_dong_trong.png")
    dst = os.path.join(chung.DIR_ASSETS, SPLASH_PNG)
    Image.open(src).convert("RGB").quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(dst, "PNG", optimize=True)
    imp = dst + ".import"
    if not os.path.exists(imp):
        with open(imp, "w", encoding="utf-8") as f:
            f.write('[remap]\n\nimporter="skip"\n')
    return dst


def sinh_khoi_dong() -> list:
    a = khoi_dong(True)
    b = khoi_dong(False)
    chung.luu(a, "ui/man/khoi_dong.png")
    chung.luu(b, "ui/man/khoi_dong_trong.png")
    luu_splash_png()
    for rel in ("ui/man/khoi_dong.png", "ui/man/khoi_dong_trong.png"):
        dang_ky(rel, ti_le=TI, khung=[1080, 2400], khung_px=[1080, 2400], cot=1, hang=1, mau_nen="#EEE3C8",
                ghi_chu="màn khởi động (05 §4.1 + tồn M1): tờ giấy dó có triện 'LẠC LONG QUÂN'. khoi_dong.png (có chữ 'đang in…') = "
                        "boot splash Godot (project.godot application/boot_splash/image, bg_color #EEE3C8, show_image, fullsize=false → "
                        "giữ tỉ lệ, phần dư màu giấy) + splash Android. khoi_dong_trong.png (không 'đang in…') = màn F hiện ngay khi main chạy, "
                        "F tự viết chữ trạng thái dịch được rồi mờ sang Làng / tranh t1.")
    return [("ui/man/khoi_dong.png", a, 0.33)]


def _dan_manh(dst_img, dst_a, src: Image.Image, x, y, goc_deg, ti, tam):
    """Dán một mảnh RGBA (PIL) lên lớp (img float, a float) tại tâm (x, y), xoay goc_deg (độ, ngược kim), co ti; tam = tâm mảnh (px)."""
    w, h = src.size
    im = src.resize((max(1, int(w * ti)), max(1, int(h * ti))), Image.LANCZOS)
    tx, ty = tam[0] * ti, tam[1] * ti
    big = Image.new("RGBA", (im.width * 3, im.height * 3), (0, 0, 0, 0))
    big.alpha_composite(im, (im.width, im.height))
    cx, cy = im.width + tx, im.height + ty
    big = big.rotate(goc_deg, resample=Image.BICUBIC, center=(cx, cy))
    a = np.asarray(big).astype(np.float32) / 255
    X0, Y0 = int(round(x - cx)), int(round(y - cy))
    H_, W_ = dst_a.shape
    xa, ya = max(0, X0), max(0, Y0)
    xb, yb = min(W_, X0 + big.width), min(H_, Y0 + big.height)
    if xb <= xa or yb <= ya:
        return
    sub = a[ya - Y0:yb - Y0, xa - X0:xb - X0]
    al = sub[..., 3:4]
    dst_img[ya:yb, xa:xb] = dst_img[ya:yb, xa:xb] * (1 - al) + sub[..., :3] * al
    dst_a[ya:yb, xa:xb] = np.maximum(dst_a[ya:yb, xa:xb], al[..., 0])


def _giao_long_tranh(tr, ti=0.6) -> bool:
    """Thẻ chương 4: ghép Giao Long THẬT từ tờ kg_trum_c4 (trum/giao_long.png: dau_ha, dot, duoi — vẽ nhìn phải, gốc mảnh = tâm hitbox)
    dọc một đường cong đi lên sang phải: đuôi chìm dưới sông bên trái, thân uốn trồi lên, đầu há trên phải. Đường cong luôn tiến sang phải
    (dx > 0) nên lưng mảnh luôn ở trên, không cần lật. Không có tờ thì trả False (vẽ bóng thay)."""
    p = os.path.join(chung.DIR_ASSETS, "trum/giao_long.png")
    k = chung._KHUNG.get("trum/giao_long.png")
    if k is None:
        import json
        with open(chung.FILE_KHUNG, encoding="utf-8") as f:
            k = json.load(f).get("trum/giao_long.png")
    if not os.path.exists(p) or not k:
        return False
    sh = Image.open(p).convert("RGBA")
    M = k["manh"]

    def manh(ten):
        e = M[ten]
        w, h = e["khung"]
        return sh.crop((e["x"], e["y"], e["x"] + w, e["y"] + h)), e["tam"]
    S = muot([(40, 730), (120, 676), (210, 668), (290, 640), (330, 580), (330, 510), (360, 450), (430, 412), (476, 360), (488, 300)], 8)
    L = [0.0]
    for a, b in zip(S, S[1:]):
        L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))

    def tai(d):
        for i in range(1, len(L)):
            if L[i] >= d:
                t = (d - L[i - 1]) / max(1e-6, L[i] - L[i - 1])
                a, b = S[i - 1], S[i]
                return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        a, b = S[-2], S[-1]
        return b[0], b[1], math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    tong = L[-1]
    kd = k.get("khoang_dot_goi_y", {})
    buoc = float(kd.get("dot_dot", 9) if isinstance(kd, dict) else kd) * float(k.get("px_logic", 4.0)) * ti   # khoảng đốt (logic) → px thẻ
    duoi, tduoi = manh("duoi")
    x, y, g = tai(10)
    _dan_manh(tr.img, tr.a, duoi, x, y, -g, ti, tduoi)
    d = 10 + buoc
    while d < tong - buoc * 0.8:
        x, y, g = tai(d)
        im, tm = manh("dot")
        _dan_manh(tr.img, tr.a, im, x, y, -g, ti * (0.95 + 0.1 * d / tong), tm)
        d += buoc
    x, y, g = tai(tong)
    dau, td = manh("dau_ha")
    _dan_manh(tr.img, tr.a, dau, x, y, -g * 0.6, ti * 1.08, td)
    return True


def _ngu_tinh_tranh(tr, cx, cy, ti=0.62) -> bool:
    """Thẻ chương 1: ghép Ngư Tinh THẬT từ tờ của luồng D (trum/ngu_tinh.png: đầu há, đốt, đuôi) theo đường cong chữ S trồi khỏi sóng —
    cùng một con trùm người chơi sẽ gặp. Không có tờ thì trả False (vẽ bóng thay)."""
    p = os.path.join(chung.DIR_ASSETS, "trum/ngu_tinh.png")
    k = chung._KHUNG.get("trum/ngu_tinh.png")
    if k is None:
        import json
        with open(chung.FILE_KHUNG, encoding="utf-8") as f:
            k = json.load(f).get("trum/ngu_tinh.png")
    if not os.path.exists(p) or not k:
        return False
    sh = Image.open(p).convert("RGBA")
    M = k["manh"]

    def manh(ten):
        e = M[ten]
        w, h = e["khung"]
        return sh.crop((e["x"], e["y"], e["x"] + w, e["y"] + h)), e["tam"]
    # đường cong: đuôi chìm dưới trái → thân uốn → đầu há trên phải
    pts = [(cx - 230, cy + 260), (cx - 170, cy + 200), (cx - 70, cy + 210), (cx + 20, cy + 150), (cx + 30, cy + 40), (cx - 30, cy - 50),
           (cx + 20, cy - 150), (cx + 120, cy - 190)]
    S = muot(pts, 8)
    L = [0.0]
    for a, b in zip(S, S[1:]):
        L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))

    def tai(d):
        for i in range(1, len(L)):
            if L[i] >= d:
                t = (d - L[i - 1]) / max(1e-6, L[i] - L[i - 1])
                a, b = S[i - 1], S[i]
                return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        a, b = S[-2], S[-1]
        return b[0], b[1], math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    tong = L[-1]
    duoi, tduoi = manh("duoi")
    x, y, g = tai(20)
    _dan_manh(tr.img, tr.a, duoi, x, y, -g + 180, ti * 0.9, tduoi)
    buoc = 46 * ti / 0.62
    d = 60
    i = 0
    while d < tong - 70:
        x, y, g = tai(d)
        im, tm = manh("dot_a" if i % 2 == 0 else "dot_b")
        _dan_manh(tr.img, tr.a, im, x, y, -g, ti * (0.8 + 0.2 * d / tong), tm)
        d += buoc
        i += 1
    x, y, g = tai(tong)
    dau, td = manh("dau_he")
    _dan_manh(tr.img, tr.a, dau, x, y, -g * 0.4, ti * 1.15, td)
    return True


# ================================================================ xuất

def _luu_xem(a: np.ndarray, ten: str, ti=(1.0, 0.33)):
    im = Image.fromarray(a, "RGBA")
    out = []
    for t in ti:
        j = im if t == 1 else im.resize((round(im.width * t), round(im.height * t)), Image.LANCZOS)
        p = chung.luu_out(np.asarray(j), f"{ten}{'' if t == 1 else '_33'}.png")
        out.append(p)
    return out


def _vien_theo_alpha(al: np.ndarray, ngoai: int = 12, day: int = 6) -> tuple[np.ndarray, np.ndarray]:
    """Viền 'đang chạm' theo hình bóng: (vành mực ngoài, vành nghệ trong) — nở alpha ra `ngoai` px, vành nghệ dày `day` px."""
    from scipy import ndimage
    m = al > 0.45
    d = ndimage.distance_transform_edt(~m)
    nghe = ((d > ngoai - day) & (d <= ngoai)).astype(np.float32)
    muc = (((d > ngoai) & (d <= ngoai + 4)) | ((d > ngoai - day - 3) & (d <= ngoai - day))).astype(np.float32)
    return ndimage.gaussian_filter(muc.astype(np.float32), 0.7), ndimage.gaussian_filter(nghe, 0.7)


def _gach_khoa(a: np.ndarray, khoang: float = 11.0, day: float = 3.2) -> None:
    """'Chưa mở': in gạch mực "/" dày + tối 18% CHỈ trong hình bóng (alpha), tại chỗ."""
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    t = ((xx + yy) % khoang)
    g = np.clip((day - np.abs(t - khoang / 2)) / 1.2, 0, 1)
    m = (a[..., 3] > 0).astype(np.float32)
    c = a[..., :3].astype(np.float32) / 255
    muc = np.array([0x1C, 0x18, 0x14], np.float32) / 255
    c = c * 0.82
    k = (g * 0.55 * m)[..., None]
    c = c * (1 - k) + c * muc * k
    a[..., :3] = np.clip(c * 255 + 0.5, 0, 255).astype(np.uint8)


def lang_nha() -> tuple[np.ndarray, dict]:
    """Tờ 4 nhà × (mo, khoa, sang). Khung cắt theo hộp bao của nhà trên tờ cảnh, nên đặt khung tại `vi_tri_px` (px tờ cảnh) là trùng
    từng pixel với nhà đã nướng trong lang_nen (không có bóng đổ — bóng đã nướng). sang = chỉ viền nghệ + mực quanh hình bóng (vẽ đè
    lên nhà đã nướng hoặc khung mo)."""
    hang, meta = [], {}
    y = 0
    for ten in ("chon_chuong", "mat_trong", "lo_duc", "thu_tich"):
        lops = {}
        for tt in ("mo", "khoa"):
            t = Tranh(LW, LH, ss=2, seed=31 + len(ten), giay=None, toi_mep=0.0)
            t.quang = lambda *a_, **k_: None          # quầng / bóng đã nướng trong nền — khung đè không in lại (khỏi tối gấp đôi)
            t.gach = lambda *a_, **k_: None
            cu = D.bong_dat, D.bong_gach
            D.bong_dat = D.bong_gach = lambda *a_, **k_: None
            try:
                _ve_nha(t, ten, tt, bong=False)
            finally:
                D.bong_dat, D.bong_gach = cu
            lops[tt] = t.rgba()
            if tt == "khoa":
                _gach_khoa(lops[tt])
        al = np.maximum(lops["mo"][..., 3], lops["khoa"][..., 3]).astype(np.float32) / 255
        ys, xs = np.nonzero(al > 0.03)
        pad = 24
        x0, y0 = max(0, xs.min() - pad), max(0, ys.min() - pad)
        x1, y1 = min(LW, xs.max() + pad + 1), min(LH, ys.max() + pad + 1)
        muc, nghe = _vien_theo_alpha(al[y0:y1, x0:x1])
        sg = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
        a_tong = np.clip(muc * 0.95 + nghe, 0, 1)
        c = np.where(muc[..., None] > nghe[..., None], np.array([0x1C, 0x18, 0x14]), np.array([0xE7, 0xA3, 0x21]))
        sg[..., :3] = c
        sg[..., 3] = (a_tong * 255).astype(np.uint8)
        sg[sg[..., 3] == 0, :3] = 0
        fr = [lops["mo"][y0:y1, x0:x1], lops["khoa"][y0:y1, x0:x1], sg]
        w, h = x1 - x0, y1 - y0
        row = np.zeros((h, 3 * w, 4), np.uint8)
        for i, f in enumerate(fr):
            row[:, i * w:(i + 1) * w] = f
        hang.append(row)
        n = NHA[ten]
        tb = n["tam_bien"]
        meta[ten] = {"vung_mo_px": [0, y, w, h], "vung_khoa_px": [w, y, w, h], "vung_sang_px": [2 * w, y, w, h],
                     "vi_tri_px": [int(x0), int(y0)], "vung_cham_px": [int(xs.min()), int(ys.min()), int(xs.max() - xs.min()), int(ys.max() - ys.min())],
                     "bien_px": [int(tb[0] * K), int(tb[1] * K)], "cham_do_px": [int(xs.max() - 30), int(ys.min() + 30)],
                     "chan_px": [int(n["cx"] * K), int(n["cy"] * K)]}
        y += h
    W = max(r.shape[1] for r in hang)
    to = np.zeros((y, W, 4), np.uint8)
    yy = 0
    for r in hang:
        to[yy:yy + r.shape[0], :r.shape[1]] = r
        yy += r.shape[0]
    return to, meta


def bien_go(tr, w, h):
    """Biển tên treo (9-slice): hai dây treo, tấm gỗ mực mép run, lòng giấy vân gỗ, góc son. Chữ do F (GIAY trên lòng? không: chữ MUC)."""
    _nhan(tr, lambda v: (v.duong([(40, 0), (52, 22)], 4), v.duong([(w - 40, 0), (w - 52, 22)], 4)), (0, 0, w, h), MUC, 1.0)
    box = run([(8, 20), (w - 8, 18), (w - 6, h - 8), (6, h - 6)], 1.6, 9, 3)
    _phu(tr, lambda v: v.poly(box), (0, 0, w, h), MUC, 1.0, mep=0.4)
    inner = [(18, 30), (w - 18, 30), (w - 18, h - 18), (18, h - 18)]
    m, x0, y0 = _phu(tr, lambda v: v.poly(inner), (0, 0, w, h), GIAY, 1.0)
    tr.nhan(m, x0, y0, LONG_GIAY, 0.4, van=1.0)
    _phu(tr, lambda v: v.poly([(18, 30), (40, 30), (18, 52)]), (0, 0, w, h), SON, 1.0)
    _phu(tr, lambda v: (v.tron(52, 22, 5), v.tron(w - 52, 22, 5)), (0, 0, w, h), NGHE, 1.0)


def sinh_lang() -> list:
    a, _ = lang_nen()
    chung.luu(a, "ui/man/lang_nen.png")
    dang_ky("ui/man/lang_nen.png", ti_le=TI, khung=[LW, LH], khung_px=[LW, LH], cot=1, hang=1,
                  goc_man_px=[LX, 0], lq_chan_px=[int(LQ_DUNG[0] * K), int(LQ_DUNG[1] * K)],
                  lua_px=[[200 * K, 494 * K]], khoi_px=[[int(NHA["lo_duc"]["cx"] * K + 14 * K * NHA["lo_duc"]["ti"]),
                                                         int(NHA["lo_duc"]["cy"] * K - 66 * K * NHA["lo_duc"]["ti"])]],
                  dai_o_duoi_px=[0, LH - 96 * 4, LW, 96 * 4],
                  ghi_chu="Làng (05 §4.2): căn giữa ngang (cột goc_man_px[0] = x 0 của màn 270 logic; màn rộng hơn lộ thêm tới 304), ĐÁY tờ = đáy màn "
                          "(màn ngắn cắt trời ở trên; 270 × 480 vẫn thấy cả bến thuyền). Long Quân (trang phục đang chọn) đứng tại lq_chan_px, "
                          "nhìn xuống. dai_o_duoi_px = dải F đặt lưới 2 × 4 ô (Thành tựu, Trang phục, Thử thách, Rương, Cửa hàng...) — cảnh ở đó "
                          "chỉ là cát + lá dừa. Lửa bếp: vat_the/lua.png tại lua_px (quầng đã nướng); khói lò: hạt khói mực tại khoi_px. "
                          "Nhà bấm được: xem ui/man/lang_nha.png")
    nha, meta = lang_nha()
    chung.luu(nha, "ui/man/lang_nha.png")
    dang_ky("ui/man/lang_nha.png", ti_le=TI, khung_px=[nha.shape[1], nha.shape[0]], nha=meta,
                  thu_tu=["chon_chuong", "mat_trong", "lo_duc", "thu_tich"],
                  ghi_chu="Mỗi nhà: vung_{mo,khoa,sang}_px = vùng trên tờ này; vẽ tại vi_tri_px (px tờ lang_nen, trừ goc_man_px ra toạ độ màn) × ti_le. "
                          "mo đã nướng trong lang_nen (chỉ cần khi muốn xếp nhà trên Long Quân); khoa = nhà chưa mở (cửa liếp cài then, gạch mực "
                          "— 05 §7.2 mở dần: Mặt Trống + Thư Tịch sau lượt 1, Lò Đúc khi đủ điều kiện) vẽ ĐÈ lên nền; sang = viền nghệ khi ngón "
                          "đang đặt (chồng lên). vung_cham_px = hộp chạm (px tờ lang_nen). bien_px = tâm biển tên (ui/man/lang_bien.png, chữ F); "
                          "cham_do_px = chấm đỏ 'có thứ mới' (ui/nut_nho.png › cham_do). chon_chuong = thuyền Đông Sơn ở bến (LÊN ĐƯỜNG).")
    bg = KK.khung(320, 112, lambda t: bien_go(t, 320, 112), seed=41)
    chung.luu(bg, "ui/man/lang_bien.png")
    dang_ky("ui/man/lang_bien.png", ti_le=TI, khung=[320, 112], khung_px=[320, 112], cot=1, hang=1,
                  le_9_slice={"trai": 64, "phai": 64, "tren": 36, "duoi": 24}, vung_chu_px=[22, 32, 276, 60], mau_chu="#1C1814",
                  ghi_chu="biển tên nhà treo dây (9-slice ngang): chữ Be Vietnam Pro Bold 10 px logic màu mực trong vung_chu_px, căn giữa bien_px")
    return [("ui/man/lang_nen.png", a, 0.25), ("ui/man/lang_nha.png", nha, 0.25), ("ui/man/lang_bien.png", bg, 1)]


NHOM = {"khoi_dong": sinh_khoi_dong, "thu_tich": sinh_thu_tich, "chon_chuong": sinh_chon_chuong, "ket_qua": sinh_ket_qua, "cho": sinh_cho, "lo_duc": sinh_lo_duc, "chung": sinh_chung, "mat_trong": sinh_mat_trong, "lang": sinh_lang}


def sinh() -> list:
    out = []
    for ten, fn in NHOM.items():
        out += fn()
    return out


def nhap_man() -> int:
    """Tham số nhập cho ui/man/* (APK 126 MB > 80 của 07 §10; ui/man ≈ 41 MB texture — mục D 02:40). Chạy SAU kg_import.main()
    (kg_import bật mipmap + ASTC cho mọi tờ có `ti_le`, ta sửa lại riêng ui/man):
      - TẮT mipmap: màn meta vẽ 1 : 1 trên máy 1080 (ti_le 0,25 × 4), không thu nhỏ → mip chỉ tốn +33%.
      - Tờ KÍN (alpha 255 mọi pixel: lang_nen, lo_duc_nen, man_nen, khoi_dong*) → VRAM `high_quality=false` = ETC2 RGB 4 bit/px
        trên điện thoại (như nen_phong); ASTC 4×4 là 8 bit/px kể cả không alpha.
      - Tờ có alpha: Basis UASTC (story 007, kg_import mục 6) — chuyển mã ASTC 4×4 (8 bit/px) lúc nạp như cũ, tệp APK nhỏ 2–20 lần. khoi_dong.png (boot splash, A bật `boot_splash/image`) cũng VRAM: Godot
        xuất PNG gốc riêng cho splash, bản nhập chỉ để F dùng nếu cần.
    Trả số file .import đã sửa (≠ 0 → cần `GODOT --headless --path . --import`)."""
    import kg_import
    goc = os.path.join(chung.DIR_ASSETS, "ui", "man")
    sua = 0
    for f in sorted(os.listdir(goc)):
        if not f.endswith(".png") or f.startswith("khoi_dong_android_"):
            continue   # khoi_dong_android_*: ảnh splash Android, export_presets đọc PNG gốc — giữ .import do kgd_khoi_dong_android đặt (tồn story 005)
        p = os.path.join(goc, f + ".import")
        if not os.path.exists(p):
            continue
        kin = Image.open(os.path.join(goc, f)).convert("RGBA").getextrema()[3][0] == 255
        s = open(p, encoding="utf-8").read()
        moi = s.replace("mipmaps/generate=true", "mipmaps/generate=false")
        if kin:
            moi = re.sub(r"compress/mode=\d+", "compress/mode=2", moi)
            moi = moi.replace("compress/high_quality=true", "compress/high_quality=false")
        else:
            moi = kg_import.dat_basis(moi)   # story 007 (kg_import mục 6): alpha → Basis UASTC = ASTC 4×4 trên máy, tệp nhỏ 2–20 lần
        if moi != s:
            open(p, "w", encoding="utf-8").write(moi)
            kg_import._xoa_md5(s)
            sua += 1
    print(f"kgd_man.nhap_man: sửa tham số nhập ui/man {sua} file" + (" — cần nhập lại (--import)" if sua else ""))
    return sua


def main(argv) -> int:
    if "--nhap" in argv:
        nhap_man()
        return 0
    if "--splash" in argv:
        print("kgd_man: " + luu_splash_png())
        return 0
    ids = [a for a in argv if not a.startswith("--")] or list(NHOM)
    for ten in ids:
        for rel, a, _ in NHOM[ten]():
            print(rel, a.shape)
            _luu_xem(a, "man_" + os.path.basename(rel)[:-4])
    chung.ghi_khung_json()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
