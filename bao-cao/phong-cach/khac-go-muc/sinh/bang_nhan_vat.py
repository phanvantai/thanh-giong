"""bang_nhan_vat.png — Lạc Long Quân (đứng, đánh, trong trận, Hóa Rồng), quái chương 1, đầu Thuồng Luồng.
Mỗi mẫu in ở CỠ THẬT trên máy 1080 px (1 px logic = 4 px) và PHÓNG ×3 (vẽ lại bằng vector, không phóng điểm ảnh).
Hàng cuối: kiểm hình bóng — mọi nhân vật tô đen tuyền ở cỡ thật, phải nhận ra từng loài chỉ bằng hình bóng."""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from khac import Tranh, PHONG_DAM, PHONG_THUONG, run
from mau import *
from fx import chu_vien
from nhan_vat import long_quan, vong_nguoi_choi
import quai as Q
import trum as R

OUT = os.path.join(os.path.dirname(__file__), "..")


def o_mau(tr, x, y, w, h, ten, ghi=""):
    def f(v):
        v.poly(run([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], 1.2, 9, int(x + y)))
        v.poly([(x + 5, y + 5), (x + w - 5, y + 5), (x + w - 5, y + h - 5), (x + 5, y + h - 5)], 0)
    tr.muc(f, (x - 6, y - 6, x + w + 6, y + h + 6), a=0.9)
    chu_vien(tr, ten, x + 22, y + 34, 32, mau=MUC, vien=None, neo="lm")
    if ghi:
        chu_vien(tr, ghi, x + 22, y + 70, 22, mau="#6D5F45", vien=None, neo="lm", phong=PHONG_THUONG)


def mau_nen_cat(tr, x, y, w, h):
    m, x0, y0 = tr.mat_na(lambda v: v.chu_nhat(x, y, x + w, y + h), (x, y, x + w, y + h))
    tr.nhan(m, x0, y0, NGHE_NHAT, 0.5, van=0.4)


def bong_den(ve_fn, w, h):
    """Vẽ nhân vật lên giấy trơn, lấy hình bóng = chỗ khác nền."""
    t = Tranh(w, h, ss=3, seed=1, toi_mep=0.0)
    t.img[:] = 1.0
    ve_fn(t)
    d = 1.0 - t.img.min(axis=2)
    return np.clip(d * 6, 0, 1)


def ve():
    W, H = 2400, 2560
    tr = Tranh(W, H, ss=3, seed=21, toi_mep=0.08)
    chu_vien(tr, "Bảng nhân vật — Khắc gỗ & Mực", 70, 80, 60, mau=MUC, vien=None, neo="lm")
    chu_vien(tr, "Mỗi mẫu: CỠ THẬT trên điện thoại 1080 px (1 px logic = 4 px)  ·  PHÓNG ×3 vẽ lại bằng vector (không phóng điểm ảnh)",
             70, 150, 28, mau="#5A4E3C", vien=None, neo="lm", phong=PHONG_THUONG)
    # ---- hàng 1: Lạc Long Quân
    y = 210
    o_mau(tr, 50, y, 2300, 760, "Lạc Long Quân", "mũ lông chim Lạc cao = chữ ký hình bóng · chàm + vàng nghệ = phe ta · da giấy trần xăm xoắn · khố son · giáo đồng")
    poses = [("dung", "đứng"), ("nem", "đánh (ném giáo)"), ("nem_sau", "trong trận (quay lưng)")]
    for i, (p, ten) in enumerate(poses):
        bx = 90 + i * 560
        mau_nen_cat(tr, bx, y + 110, 520, 620)
        vong_nguoi_choi(tr, bx + 80, y + 650, 4.0)
        long_quan(tr, bx + 80, y + 650, 4.0, p)
        long_quan(tr, bx + 330, y + 680, 12.0, p)
        chu_vien(tr, ten, bx + 260, y + 140, 28, mau=MUC, vien=None)
        chu_vien(tr, "×4", bx + 80, y + 700, 22, mau="#6D5F45", vien=None)
    # Hóa Rồng
    bx = 90 + 3 * 560
    m, x0, y0 = tr.mat_na(lambda v: v.chu_nhat(bx, y + 110, bx + 580, y + 730), (bx, y + 110, bx + 580, y + 730))
    tr.nhan(m, x0, y0, CHAM, 0.85, van=0.3)
    R.rong_nuoc(tr, [(bx + 80, y + 250), (bx + 60, y + 330), (bx + 100, y + 400), (bx + 70, y + 470)], k=3.2, to_dau=1.5)
    chu_vien(tr, "×4", bx + 80, y + 540, 22, mau=GIAY, vien=None)
    R.rong_nuoc(tr, [(bx + 330, y + 300), (bx + 250, y + 420), (bx + 330, y + 540), (bx + 440, y + 580), (bx + 480, y + 640)], k=6.2, to_dau=1.4)
    R.bot_nuoc(tr, bx + 470, y + 300, 46, seed=3, so=5)
    chu_vien(tr, "Hóa Rồng (4 đốt, trên nước)", bx + 290, y + 140, 28, mau=GIAY, vien=None)
    # ---- hàng 2: quái chương 1
    y = 1010
    o_mau(tr, 50, y, 2300, 700, "Quái chương 1 — Biển Ngư Tinh", "mực + đỏ son = phe yêu · mắt son trong vòng giấy · mỗi loài một nét hình bóng: râu tôm, càng lệch, chuông sáng, mỏ kiếm, vỏ xoắn")
    qs = [("Tôm Binh", lambda t, x, yy, k: Q.tom_binh(t, x, yy, k, lat=True), 0.0),
          ("Cua Đá", lambda t, x, yy, k: Q.cua_da(t, x, yy, k, gio_cang=True), 0.0),
          ("Sứa Lửa", lambda t, x, yy, k: Q.sua_lua(t, x, yy, k, sang_len=0.6), -6.0),
          ("Cá Kiếm", lambda t, x, yy, k: Q.ca_kiem(t, x, yy, k, lat=True), 0.0),
          ("Ốc Mượn Hồn", lambda t, x, yy, k: Q.oc_muon_hon(t, x, yy, k, lat=True), 0.0)]
    for i, (ten, f, dy) in enumerate(qs):
        bx = 90 + i * 452
        mau_nen_cat(tr, bx, y + 110, 420, 560)
        f(tr, bx + 60 if ten != "Cá Kiếm" else bx + 110, y + 270 + dy * 4, 4.0)
        k = 11.0 if ten != "Cá Kiếm" else 7.6
        f(tr, bx + 200 if ten != "Cá Kiếm" else bx + 230, y + 630 + dy * k, k)
        chu_vien(tr, ten, bx + 290, y + 150, 28, mau=MUC, vien=None)
        chu_vien(tr, "×4", bx + 60 if ten != "Cá Kiếm" else bx + 110, y + 300, 22, mau="#6D5F45", vien=None)
    # ---- hàng 3: Thuồng Luồng + kiểm hình bóng
    y = 1750
    o_mau(tr, 50, y, 1000, 760, "Trùm phụ — Thuồng Luồng", "đầu 24×24 logic · đen bóng vảy đục · vây son gai mực · nanh giấy")
    m, x0, y0 = tr.mat_na(lambda v: v.chu_nhat(90, y + 110, 1010, y + 730), (90, y + 110, 1010, y + 730))
    tr.nhan(m, x0, y0, CHAM, 0.85, van=0.3)
    R.thuong_luong_dau(tr, 170, y + 220, 4.0)
    chu_vien(tr, "×4", 170, y + 290, 22, mau=GIAY, vien=None)
    R.thuong_luong(tr, [(500, y + 390), (640, y + 470), (760, y + 400), (880, y + 520), (960, y + 680)], k=7.5, ha=0.9)
    R.bot_nuoc(tr, 880, y + 560, 60, seed=5, so=5)
    o_mau(tr, 1090, y, 1260, 760, "Kiểm hình bóng (cỡ thật, tô đen)", "nhận ra từng loài khi chỉ còn bóng → đọc được trên mọi nền")
    sil = [
        (lambda t: long_quan(t, 70, 200, 4.0, "nem_sau", bong=False), 140, 220, "Long Quân"),
        (lambda t: Q.tom_binh(t, 70, 200, 4.0, lat=True, bong=False), 150, 220, "Tôm Binh"),
        (lambda t: Q.cua_da(t, 80, 200, 4.0, gio_cang=True, bong=False), 160, 220, "Cua Đá"),
        (lambda t: Q.sua_lua(t, 70, 200, 4.0, bong=False, quang=False), 140, 220, "Sứa Lửa"),
        (lambda t: Q.ca_kiem(t, 120, 180, 4.0, lat=True, bong=False), 230, 220, "Cá Kiếm"),
        (lambda t: Q.oc_muon_hon(t, 80, 200, 4.0, lat=True, bong=False), 150, 220, "Ốc Mượn Hồn"),
        (lambda t: Q.oc_con(t, 50, 200, 4.0, lat=True, bong=False), 100, 220, "Ốc Con"),
        (lambda t: R.thuong_luong_dau(t, 80, 150, 4.0), 180, 220, "Thuồng Luồng"),
    ]
    x = 1130
    yy = y + 140
    for i, (f, w, h, ten) in enumerate(sil):
        if i == 4:
            x = 1130
            yy += 300
        m = bong_den(f, w, h)
        tr.nhan(m, x, yy, MUC, 1.0)
        chu_vien(tr, ten, x + w / 2, yy + h + 30, 22, mau="#4A3F31", vien=None)
        x += w + 70
    return tr.luu(os.path.join(OUT, "bang_nhan_vat.png"))


if __name__ == "__main__":
    im = ve()
    im.resize((im.width // 3, im.height // 3), 1).save(os.path.join(OUT, "xem_nho", "bang_nhan_vat_33.png"))
