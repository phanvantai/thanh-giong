"""Giao diện kiểu khắc gỗ: dải HUD như xà gỗ khắc mực (mép răng cưa Đông Sơn), thanh máu son / Long Khí chàm
in vân gỗ, chữ Be Vietnam Pro viền mực, nút tạm dừng là con dấu tròn."""
import math

import numpy as np

from khac import net_poly, muot, run, sao_poly, cung, xoan, PHONG_DAM, PHONG_THUONG, vong_tiep_tuyen, rang_cua
from fx import chu_vien
from canh import vo_so, tron
from mau import MUC, SON, NGHE, TRANG, CHAM, GIAY, NGHE_NHAT, CHAM_NHAT, GIAY_TOI


def dai_hud(tr, y_an_toan=96, cao=150, gio="9:41"):
    """Dải trên: xà mực + mép răng cưa. Trả về y đáy (mép trên vùng phòng)."""
    yb = y_an_toan + cao
    W = tr.w

    def f(v):
        v.chu_nhat(-10, -10, W + 10, yb)
        rang_cua(v, -10, yb - 1, W + 10, 16, 26, up=False)
        # nét đục trang trí: chỉ kép + vòng nhỏ
        v.duong([(0, yb - 14), (W, yb - 14)], 2.2, 0)
        for i in range(int(W / 52) + 1):
            x = 26 + i * 52
            v.vong(x, yb - 30, 6.5, 2.0, 0)
            v.tron(x, yb - 30, 2.0, 0)
        v.duong([(0, yb - 46), (W, yb - 46)], 2.0, 0)
    tr.muc(f, (0, 0, W, yb + 24), a=1.0, lo=0.25)
    # đảo động / tai thỏ (vùng an toàn)
    m, x0, y0 = tr.mat_na(lambda v: (v.chu_nhat(434, 22, 646, 84), v.tron(434, 53, 31), v.tron(646, 53, 31)), (380, 10, 700, 100))
    tr.phu(m, x0, y0, "#000000", 1.0)
    chu_vien(tr, gio, 96, 54, 30, mau=GIAY, vien=None)

    def pin(v):
        v.vong(960, 54, 0, 0)
        v.poly([(930, 42), (976, 42), (976, 66), (930, 66)])
        v.poly([(934, 46), (972, 46), (972, 62), (934, 62)], 0)
        v.poly([(937, 49), (962, 49), (962, 59), (937, 59)])
        v.poly([(978, 49), (982, 49), (982, 59), (978, 59)])
        for i, h in enumerate((8, 12, 16, 20)):
            v.poly([(860 + i * 11, 64 - h), (867 + i * 11, 64 - h), (867 + i * 11, 64), (860 + i * 11, 64)])
    m, x0, y0 = tr.mat_na(pin, (850, 30, 990, 80))
    tr.phu(m, x0, y0, GIAY, 1.0)
    return yb


def thanh(tr, x, y, w, h, ti_le, mau, mau_rong=MUC, so=None, nhap=False):
    """Thanh in khắc: khung mực, chỉ giấy, ruột màu vân gỗ, nét đục sáng trên đỉnh."""
    def khung(v):
        v.poly(run([(x - 6, y - 6), (x + w + 6, y - 6), (x + w + 6, y + h + 6), (x - 6, y + h + 6)], 0.8, 8, 2))
    tr.muc(khung, (x - 12, y - 12, x + w + 12, y + h + 12), a=1.0)

    def chi(v):
        v.chu_nhat(x - 3, y - 3, x + w + 3, y + h + 3)
        v.chu_nhat(x - 0.5, y - 0.5, x + w + 0.5, y + h + 0.5, 0)
    m, x0, y0 = tr.mat_na(chi, (x - 12, y - 12, x + w + 12, y + h + 12))
    tr.phu(m, x0, y0, "#8C7A58", 1.0)
    fw = w * ti_le

    def ruot(v):
        v.chu_nhat(x, y, x + fw, y + h)
    m, x0, y0 = tr.mat_na(ruot, (x - 4, y - 4, x + w + 4, y + h + 4))
    tr.phu(m, x0, y0, mau, 1.0)
    tr.nhan(m, x0, y0, "#C9B98F", 0.25, van=1.0)

    def sang(v):
        v.net([(x + 6, y + h * 0.28), (x + fw - 6, y + h * 0.28)], 0, wfn=lambda t: h * 0.18 * math.sin(math.pi * t) ** 0.3)
        # vạch chia mỗi 20%
        for i in range(1, 5):
            xx = x + w * i / 5
            if xx < x + fw:
                v.duong([(xx, y + 2), (xx, y + h - 2)], 1.6, 0)
    m, x0, y0 = tr.mat_na(sang, (x - 4, y - 4, x + w + 4, y + h + 4))
    tr.phu(m, x0, y0, TRANG, 0.5)
    if nhap:
        tr.quang(x + fw, y + h / 2, h * 3.4, "#FFFFFF", a=0.4, kieu="cong")
    if so:
        chu_vien(tr, so, x + w - 10, y + h / 2 + 1, h * 0.78, mau=TRANG, vien=MUC, day=0.16, neo="rm")


def bieu_tuong_tim(tr, cx, cy, r):
    pts = []
    for i in range(40):
        t = i / 40 * 6.2832
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((cx + x * r / 17, cy + y * r / 17))
    big = [(cx + (x - cx) * 1.25, cy + (y - cy) * 1.25 + 1) for x, y in pts]
    m, x0, y0 = tr.mat_na(lambda v: v.poly(big), (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2))
    tr.phu(m, x0, y0, MUC, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(pts), (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2))
    tr.phu(m, x0, y0, SON, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.net(cung(cx - r * 0.45, cy - r * 0.3, r * 0.3, 3.4, 4.6, 6), r * 0.13, r * 0.05), (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2))
    tr.phu(m, x0, y0, TRANG, 0.9)


def bieu_tuong_rong(tr, cx, cy, r, mau=CHAM):
    """Đầu rồng nhỏ (Long Khí): xoắn mây + mắt."""
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, r * 1.18), (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2))
    tr.phu(m, x0, y0, MUC, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, r), (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2))
    tr.phu(m, x0, y0, mau, 1.0)

    def f(v):
        v.net(xoan(cx + r * 0.05, cy + r * 0.05, r * 0.72, 1.6, 30, goc=2.2), r * 0.16, v=255)
    m, x0, y0 = tr.mat_na(f, (cx - r * 2, cy - r * 2, cx + r * 2, cy + r * 2))
    tr.phu(m, x0, y0, TRANG, 1.0)


def nut_dau(tr, cx, cy, r, ky="≡", mau_nen=GIAY):
    """Nút con dấu tròn: vành mực răng cưa, nền giấy, ký hiệu khắc."""
    def f(v):
        v.tron(cx, cy, r)
        for i in range(28):
            a0 = i / 28 * 6.2832
            a1 = (i + 0.5) / 28 * 6.2832
            a2 = (i + 1) / 28 * 6.2832
            v.poly([(cx + math.cos(a0) * r * 0.98, cy + math.sin(a0) * r * 0.98), (cx + math.cos(a1) * r * 1.12, cy + math.sin(a1) * r * 1.12),
                    (cx + math.cos(a2) * r * 0.98, cy + math.sin(a2) * r * 0.98)])
    m, x0, y0 = tr.mat_na(f, (cx - r * 1.3, cy - r * 1.3, cx + r * 1.3, cy + r * 1.3))
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.4)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, r * 0.8), (cx - r * 1.3, cy - r * 1.3, cx + r * 1.3, cy + r * 1.3))
    tr.phu(m, x0, y0, mau_nen, 1.0)
    tr.nhan(m, x0, y0, "#CDBB92", 0.3, van=1.0)

    def g(v):
        if ky == "≡":
            for dy in (-0.3, 0, 0.3):
                v.net([(cx - r * 0.4, cy + dy * r), (cx + r * 0.4, cy + dy * r)], r * 0.14, r * 0.12)
        elif ky == "x":
            v.net([(cx - r * 0.35, cy - r * 0.35), (cx + r * 0.35, cy + r * 0.35)], r * 0.14)
            v.net([(cx + r * 0.35, cy - r * 0.35), (cx - r * 0.35, cy + r * 0.35)], r * 0.14)
    tr.muc(g, (cx - r, cy - r, cx + r, cy + r), a=1.0)


def hud_tran(tr, mau=(96, 120), long_khi=0.86, phong="Phòng 7/20", so=128, y_an_toan=96):
    yb = dai_hud(tr, y_an_toan)
    # cột trái: máu + Long Khí
    bieu_tuong_tim(tr, 70, y_an_toan + 40, 24)
    thanh(tr, 112, y_an_toan + 22, 330, 38, mau[0] / mau[1], SON, so=f"{mau[0]}/{mau[1]}")
    bieu_tuong_rong(tr, 70, y_an_toan + 96, 20)
    thanh(tr, 112, y_an_toan + 86, 330, 22, long_khi, CHAM, nhap=long_khi > 0.8)
    # giữa: phòng + chương
    chu_vien(tr, phong, 610, y_an_toan + 40, 38, mau=TRANG, vien=None)
    chu_vien(tr, "Biển Ngư Tinh", 610, y_an_toan + 90, 24, mau=NGHE, vien=None, phong=PHONG_THUONG)
    # phải: vỏ sò + nút tạm dừng
    vo_so(tr, 812, y_an_toan + 44, 5.0, goc=0.3)
    chu_vien(tr, str(so), 846, y_an_toan + 44, 36, mau=TRANG, vien=None, neo="lm")
    nut_dau(tr, 994, y_an_toan + 56, 46)
    return yb


def thanh_trum(tr, y, ten, ti_le, pha="", moc=(0.66, 0.33)):
    """Thanh máu trùm đè lên hàng tường 0: nền mực 50%, tên trùm khắc, thanh son, mốc pha bằng vạch đồng."""
    W = tr.w
    m, x0, y0 = tr.mat_na(lambda v: v.chu_nhat(0, y, W, y + 96), (0, y - 4, W, y + 100))
    tr.nhan(m, x0, y0, MUC, 0.55)
    chu_vien(tr, ten, 60, y + 28, 34, mau=TRANG, vien=MUC, neo="lm")
    if pha:
        chu_vien(tr, pha, W - 60, y + 28, 24, mau=NGHE, vien=MUC, neo="rm", phong=PHONG_THUONG)
    thanh(tr, 60, y + 54, W - 120, 24, ti_le, SON)
    for mk in moc:
        x = 60 + (W - 120) * mk

        def f(v, x=x):
            v.poly([(x - 9, y + 44), (x + 9, y + 44), (x, y + 58)])
            v.chu_nhat(x - 2.5, y + 52, x + 2.5, y + 80)
        mm, x0, y0 = tr.mat_na(f, (x - 14, y + 40, x + 14, y + 84))
        tr.phu(mm, x0, y0, NGHE, 1.0)
