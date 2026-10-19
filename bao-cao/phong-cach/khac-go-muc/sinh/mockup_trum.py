"""mockup_trum.png 1080x1920 — Phòng 20 "Cửa Biển": Lạc Long Quân Hóa Rồng lao vào miệng Ngư Tinh. Ảnh store số 1."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from khac import Tranh, muot, run, khoi_tron, cung, PHONG_DAM, PHONG_THUONG
from mau import *
import canh as C
import fx as F
import trum as R
from giao_dien import hud_tran, thanh_trum
from fx import chu_vien

OUT = os.path.join(os.path.dirname(__file__), "..")


def mockup(path, chu_quang_cao=True):
    tr = Tranh(1080, 1920, ss=3, seed=12, toi_mep=0.16)
    shore = [(-20, 930), (120, 905), (260, 930), (400, 900), (540, 925), (680, 896), (820, 924), (960, 900), (1100, 915)]
    sea = [(-20, 230), (1100, 230)] + shore[::-1]
    land = shore + [(1100, 1950), (-20, 1950)]
    # bờ đá lát (bãi bờ Cửa Biển)
    C.cat(tr, land, seed=5)

    C.da_lat(tr, land, seed=4, o=130)
    C.bien(tr, sea, seed=9, song_buoc=(70, 32), toi_y=900)
    # mây giông mực phía xa (đỉnh màn) + vệt sáng
    tr.quang(540, 230, 700, MUC, a=0.45, mu=1.2)
    C.bot_bo(tr, shore, seed=4, day=30)
    # vách đá hai bên bờ
    C.vach_da(tr, [(-40, 880), (60, 900), (100, 1100), (70, 1300), (110, 1500), (80, 1700), (120, 1960), (-40, 1960)], "trai", seed=3)
    C.vach_da(tr, [(1120, 880), (1020, 900), (985, 1100), (1010, 1300), (975, 1500), (1005, 1700), (970, 1960), (1120, 1960)], "phai", seed=4)
    # lò rèn hai góc dưới (pha 3)
    C.lo_ren(tr, 200, 1640, 4.0)
    C.lo_ren(tr, 880, 1640, 4.0)
    # Ngư Tinh: thân rết uốn trong biển, đầu lao lên bờ
    # thân trồi lên thành ba vòng khỏi mặt nước, bọt ở chỗ lặn/trồi
    R.ngu_tinh_than(tr, [(300, 560), (220, 470), (120, 480), (40, 420)], k=4.2)
    R.bot_nuoc(tr, 310, 575, 66, seed=11)
    R.ngu_tinh_than(tr, [(520, 560), (590, 470), (700, 450), (780, 540)], k=4.8, chan=True)
    R.bot_nuoc(tr, 510, 575, 70, seed=12)
    R.bot_nuoc(tr, 790, 560, 70, seed=13)
    R.ngu_tinh_than(tr, [(840, 700), (930, 620), (990, 560), (1040, 520)], k=5.4)
    R.bot_nuoc(tr, 1040, 540, 70, seed=14)
    R.bot_nuoc(tr, 640, 900, 110, seed=2, so=9)
    R.ngu_tinh_dau(tr, 690, 730, 7.4, ha=1.0, lat=True, sang_mieng=1.0)
    # đòn phun nước: quạt 5 viên x 2 loạt
    mx, my = 470, 800
    for d, angs in ((290, (52, 68, 84, 100, 116)), (470, (60, 76, 92, 108))):
        for g in angs:
            a = math.radians(g)
            x, y = mx + math.cos(a) * d, my + math.sin(a) * d
            if math.hypot(x - 370, y - 1080) < 170:
                F.muc_loang(tr, x, y, 24, seed=int(x), a=0.95, mau=DAN_A, giot=9)
            else:
                F.dan_dich(tr, x, y, 16, huong=(math.cos(a), math.sin(a)))
    # Hóa Rồng: rồng nước lao vào miệng, quét đạn
    dpath = [(370, 1080), (300, 1210), (400, 1330), (560, 1390), (610, 1520), (500, 1620), (330, 1615)]
    # vệt nước sau rồng
    def vet(v):
        P = muot(dpath, 8)
        v.net(P[::-1], 0, wfn=lambda t: 90 * t ** 1.4)
    m, x0, y0 = tr.mat_na(vet, (0, 900, 1080, 1920))
    tr.nhan(m, x0, y0, CHAM, 0.35)
    F.song_trong(tr, 380, 1030, 150, a=0.85, mau=TRANG, day=9)
    F.song_trong(tr, 380, 1030, 205, a=0.45, mau=TRANG, day=6)
    R.rong_nuoc(tr, dpath, k=5.4, mieng=1.0, to_dau=1.8)
    R.bot_nuoc(tr, 430, 905, 78, seed=21, so=9)
    for (x, y, sd, r) in ((520, 1370, 1, 60), (330, 1600, 2, 70), (640, 1500, 3, 50)):
        R.bot_nuoc(tr, x, y, r, seed=sd, so=5)
    # số sát thương
    F.so_sat_thuong(tr, "450", 240, 820, 72, "chi_mang", goc=-0.1)
    F.so_sat_thuong(tr, "150", 700, 1000, 50)
    F.so_sat_thuong(tr, "150", 820, 560, 46)
    F.so_sat_thuong(tr, "75", 610, 470, 42)
    hud_tran(tr, mau=(74, 120), long_khi=0.35, phong="Phòng 20/20", so=342)
    thanh_trum(tr, 262, "NGƯ TINH", 0.47, pha="Pha 2 · Nổi giận")
    if chu_quang_cao:
        # băng chữ quảng cáo: giấy dó viền mực, chữ khắc
        y0 = 1712

        def bang(v):
            v.poly(run([(-10, y0), (1090, y0 - 18), (1090, 1930), (-10, 1930)], 3, 9, 2))
        m, x0, yy = tr.mat_na(bang, (0, y0 - 40, 1080, 1920))
        tr.phu(m, x0, yy, MUC, 1.0, mep=0.5)

        def bang2(v):
            v.poly(run([(-10, y0 + 14), (1090, y0 - 4), (1090, 1930), (-10, 1930)], 3, 9, 3))
        m, x0, yy = tr.mat_na(bang2, (0, y0 - 40, 1080, 1920))
        tr.phu(m, x0, yy, GIAY, 1.0, mep=0.5)
        tr.nhan(m, x0, yy, "#D8C59A", 0.35, van=1.0)
        chu_vien(tr, "HÓA RỒNG", 450, 1790, 92, mau=MUC, vien=None)
        chu_vien(tr, "chém Ngư Tinh làm ba khúc", 450, 1872, 40, mau=SON, vien=None, phong=PHONG_THUONG)
        # mộc đỏ: Trừ Yêu
        def moc(v):
            v.poly(run([(890, 1740), (1040, 1734), (1046, 1890), (884, 1896)], 2.5, 6, 5))
        m, x0, yy = tr.mat_na(moc, (860, 1700, 1080, 1920))
        tr.phu(m, x0, yy, SON, 0.95, mep=0.8)
        def moc2(v):
            v.poly(run([(902, 1752), (1028, 1748), (1033, 1878), (896, 1883)], 1.5, 6, 6))
            v.poly(run([(910, 1760), (1020, 1756), (1025, 1870), (904, 1875)], 1.5, 6, 7), 0)
        m, x0, yy = tr.mat_na(moc2, (860, 1700, 1080, 1920))
        tr.phu(m, x0, yy, GIAY, 0.9, mep=0.6)
        chu_vien(tr, "TRỪ", 965, 1786, 46, mau=GIAY, vien=None)
        chu_vien(tr, "YÊU", 965, 1844, 46, mau=GIAY, vien=None)
    im = tr.luu(path)
    return im


if __name__ == "__main__":
    p = os.path.join(OUT, "mockup_trum.png")
    im = mockup(p)
    im.resize((360, 640), 1).save(os.path.join(OUT, "xem_nho", "mockup_trum_33.png"))
    print(p)
