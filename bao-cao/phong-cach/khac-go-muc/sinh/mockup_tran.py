"""mockup_tran.png 1080x1920 — phòng chương 1 "Bến Thuyền Đắm" thiết kế lại, kiểu khắc gỗ & mực.
1 px logic = 4 px ảnh (khung gốc 270x480 của game)."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from khac import Tranh, muot, run, khoi_tron
from mau import *
import canh as C
import quai as Q
import fx as F
from nhan_vat import long_quan, vong_nguoi_choi
from giao_dien import hud_tran

OUT = os.path.join(os.path.dirname(__file__), "..")
K = 4.0


def bo_bien():
    return [(-20, 940), (90, 910), (190, 862), (300, 808), (410, 780), (470, 772), (540, 790), (610, 772), (690, 742),
            (790, 700), (890, 648), (990, 606), (1100, 590)]


def nen_phong(tr, top=230):
    """Nền chung chương 1 (dùng lại ở mockup thẻ)."""
    shore = bo_bien()
    sea = [(-20, top), (1100, top)] + shore[::-1]
    sand = shore + [(1100, 1950), (-20, 1950)]
    C.cat(tr, sand, seed=11)
    islet = [(352, 486), (340, 400), (372, 318), (470, 286), (610, 284), (712, 318), (738, 404), (722, 486), (620, 512), (460, 512)]
    stones = [C.khoi_tron(540, 572, 44, 24, 10, 0.2, 1), C.khoi_tron(500, 646, 40, 22, 10, 0.2, 2),
              C.khoi_tron(566, 716, 42, 22, 10, 0.2, 3)]
    stones = [muot(s, 1, kin=True) for s in stones]
    C.bien(tr, sea, khoet=[muot(islet, 4, kin=True)] + stones, seed=4, toi_y=820)
    C.bot_bo(tr, shore, seed=6)
    # đảo đá và bậc đá
    C.da(tr, islet, seed=21, rong_bong=0.8, cao=58, lat_da=True)
    for i, s in enumerate(stones):
        C.da(tr, s, seed=30 + i, rong_bong=0.4, cao=16)
    # san hô dưới nước nông
    for (x, y, sd) in ((110, 800, 1), (190, 760, 2), (930, 560, 3), (1010, 520, 4), (260, 720, 5), (850, 610, 6)):
        C.san_ho(tr, x, y, 3.4, sd)
    # ghềnh đá hai mép
    left = [(-40, 860), (40, 876), (92, 960), (70, 1080), (118, 1210), (84, 1330), (64, 1440), (112, 1560), (90, 1700),
            (136, 1830), (120, 1960), (-40, 1960)]
    right = [(1120, 600), (1050, 630), (1010, 720), (1036, 830), (996, 960), (1028, 1100), (1004, 1240), (1040, 1380),
             (990, 1520), (1020, 1650), (970, 1790), (1000, 1960), (1120, 1960)]
    C.vach_da(tr, left, 'trai', seed=41)
    C.vach_da(tr, right, 'phai', seed=42)
    # đá chắn trong phòng
    C.da(tr, C.khoi_tron(430, 1312, 74, 46, 9, 0.42, 17), seed=51)
    C.da(tr, C.khoi_tron(160, 1240, 52, 34, 8, 0.45, 18), seed=52)
    C.da(tr, C.khoi_tron(890, 1660, 60, 38, 8, 0.45, 19), seed=53)
    C.vung_trieu(tr, 330, 1830, 92, 40, seed=3)
    for (x, y, g) in ((660, 1730, 0.3), (150, 1110, -0.4), (960, 1190, 0.9), (720, 900, 0.2)):
        C.sao_bien(tr, x, y, 3.6, g)
    # rong biển, vỏ sò rải, dấu chân
    for (x, y, sd) in ((120, 1500, 1), (980, 1300, 2), (150, 1860, 3), (900, 1880, 4), (320, 930, 5), (760, 860, 6)):
        C.rong_bien(tr, x, y, 3.6, sd)
    C.dau_chan(tr, [(540 + math.sin(i) * 8, 1700 + i * 44) for i in range(6)])
    # lưới chài cọc tre (phải giữa) + thuyền đắm (trái giữa)
    C.luoi_chai(tr, 820, 1080, K)
    C.thuyen_dam(tr, 260, 1010, 4.4, goc=-0.16)
    # bếp lửa dân chài
    C.lo_lua(tr, 900, 1400, 4.0, seed=2)
    # cửa: cột chim Lạc + mặt trống
    C.cot_chim(tr, 418, 470, K)
    C.cot_chim(tr, 662, 470, K, lat=True)
    C.mat_trong(tr, 540, 386, 70, sang=0.25)
    C.ngon_lua(tr, 380, 492, 3.4, 0.9, seed=4)
    C.ngon_lua(tr, 700, 492, 3.4, 0.9, seed=5)


def mockup(path):
    tr = Tranh(1080, 1920, ss=3, seed=7)
    nen_phong(tr)
    # ---- khoảnh khắc trận
    P = (540, 1590)
    # báo trước: Cá Kiếm sắp húc (làn son), Tôm Binh ngắm (vạch)
    F.bao_truoc_lan(tr, (742, 806), (742 + (P[0] - 742) * 0.62, 806 + (P[1] - 806) * 0.62), 76)
    F.vach_ngam(tr, (372, 1168), (P[0] - 20, P[1] - 60))
    # quái vừa chết: mực loang + vỏ sò rơi
    F.muc_loang(tr, 590, 1062, 62, seed=3, a=0.85)
    for (x, y, g) in ((640, 1120, 0.4), (668, 1074, -0.5), (614, 1150, 1.1)):
        C.vo_so(tr, x, y, 4.0, g)
    vong_nguoi_choi(tr, *P, 4.7)
    actors = [
        (742, lambda: Q.ca_kiem(tr, 760, 790, K, lat=False, goc=-1.31)),
        (650, lambda: Q.sua_lua(tr, 300, 650, K, sang_len=1.0)),
        (1180, lambda: Q.tom_binh(tr, 330, 1200, K, lat=True, ngam=True)),
        (1262, lambda: Q.tom_binh(tr, 810, 1262, K, lat=False)),
        (1530, lambda: Q.cua_da(tr, 850, 1530, K, gio_cang=True)),
        (1560, lambda: Q.oc_muon_hon(tr, 205, 1570, K, lat=True)),
        (1680, lambda: Q.oc_con(tr, 330, 1700, K, lat=True)),
        (P[1], lambda: long_quan(tr, P[0], P[1], 4.7, "nem_sau")),
    ]
    for _, f in sorted(actors, key=lambda a: a[0]):
        f()
    # trạng thái Cháy trên Tôm Binh (Lửa Lan lan sang)
    C.ngon_lua(tr, 812, 1180, 2.0, 0.8, seed=9, quang=False)
    # lao đồng (Đa Tia 3 tia) bay về Tôm Binh 2
    tx, ty = 800, 1230
    a = math.atan2(ty - (P[1] - 90), tx - P[0])
    nx, ny = -math.sin(a), math.cos(a)
    for d, o in ((150, -26), (150, 0), (150, 26), (290, -26), (290, 0), (290, 26)):
        x = P[0] + math.cos(a) * d + nx * o
        y = P[1] - 90 + math.sin(a) * d + ny * o
        F.lao_dong(tr, x, y, a, dai=54, rong=12, vet=0.8 if d > 200 else 0.5)
    # đạn địch: vòng 8 viên của Sứa Lửa (trên nước + bờ), Tôm Binh, Cua Đá
    for i in range(8):
        aa = i / 8 * 6.2832 + 0.2
        r = 150
        F.dan_dich(tr, 300 + math.cos(aa) * r, 590 + math.sin(aa) * r, 15, huong=(math.cos(aa), math.sin(aa)))
    for (x, y, hx, hy) in ((470, 1380, 0.3, 1), (660, 1430, -0.6, 1), (720, 1505, -1, 0.05), (985, 1500, 1, 0.05), (590, 1260, -0.3, 1)):
        F.dan_dich(tr, x, y, 15, huong=(hx, hy))
    # kỹ năng nổ: Lửa Lan
    F.no_ky_nang(tr, 590, 1050, 82, seed=5)
    # số sát thương
    F.so_sat_thuong(tr, "142", 600, 920, 58, "chi_mang", goc=-0.08)
    F.so_sat_thuong(tr, "38", 870, 1150, 46)
    F.so_sat_thuong(tr, "38", 790, 1100, 40)
    F.so_sat_thuong(tr, "21", 935, 1440, 42)
    F.so_sat_thuong(tr, "Cháy", 500, 980, 30, "vang")
    # tối mép phòng (mực loang nhẹ hai góc dưới)
    tr.quang(0, 1920, 520, MUC, a=0.32, mu=1.4)
    tr.quang(1080, 1920, 520, MUC, a=0.32, mu=1.4)
    # tiền cảnh: tàu lá dừa che góc (chiều sâu)
    C.la_dua(tr, -30, 1990, 5.0, goc=-1.05, dai=56, seed=1)
    C.la_dua(tr, -40, 1900, 5.0, goc=-0.55, dai=50, seed=2, cong=0.45)
    C.la_dua(tr, 1110, 1990, 5.0, goc=-2.2, dai=52, seed=3, cong=-0.35)
    C.la_dua(tr, 1120, 700, 4.4, goc=2.75, dai=48, seed=4, cong=-0.4)
    hud_tran(tr)
    im = tr.luu(path)
    return im


if __name__ == "__main__":
    p = os.path.join(OUT, "mockup_tran.png")
    im = mockup(p)
    im.resize((360, 640), 1).save(os.path.join(OUT, "xem_nho", "mockup_tran_33.png"))
    print(p)
