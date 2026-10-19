# -*- coding: utf-8 -*-
"""mockup_tran.png 1080×1920 — phòng "Bến Thuyền Đắm" chương 1, một khoảnh khắc giữa trận."""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dh_loi import (SS, T, Tranh, ap_giay, catmull, da_giac, hx, luu, net, run, soc, thon, tron_mask, vong)  # noqa
from dh_nhan_vat import long_quan, hinh_tron, kin, nt, du
from dh_quai import tom_binh, cua_da, sua_lua, ca_kiem, oc_muon_hon, oc_con
from dh_canh import (con_co, vung_nong, van_cat, thuyen_thung, bong_la_dua, muong_bien, bien, bien_cuon, ghenh, bot_bo, da, thuyen_dam, coc_tre, luoi, san_ho, san_ho_nao, hai_quy, sao_bien, vo_oc_tien,
                     vo_so, cong_dong, cot_dong_son, lap_lanh_nuoc)
from dh_fx import (dan_dich, lao_bay, bao_vach, bao_tron, bao_ngam, so_sat_thuong, chim_lac_lua, no_lua, ran_nuoc, gon_nuoc)
from dh_ui import hud, can_dieu_khien

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
W, H = 1080, 1920
HUD_TOP, HUD_CAO = 88, 140

# đường bờ trên (trái → phải)
BO_TREN = [(-20, 640), (70, 600), (190, 628), (300, 586), (420, 566), (540, 580), (660, 560), (780, 590), (900, 566), (1000, 596), (1100, 580)]
# bờ dưới-phải (đầm nông cạnh rạn san hô)
BO_DUOI = [(1100, 1600), (1010, 1650), (940, 1740), (900, 1840), (880, 1940)]


def mat_dat():
    top = catmull(BO_TREN, False, 10)
    bot = catmull(BO_DUOI, False, 10)
    poly = np.vstack([top, bot, [(-20, 1940)]])
    return da_giac(poly), top


def anh_sang(tv, manh=1.0):
    """Nắng xiên từ trên-trái: nhân tông ấm/sáng → mát/tối + tối góc. Một lớp, không gradient trên nhân vật riêng."""
    Hc, Wc = tv.px.shape[:2]
    ys, xs = np.mgrid[0:Hc, 0:Wc].astype(np.float32)
    u = (xs / Wc * 0.45 + ys / Hc * 0.75)
    warm = np.array([1.06, 1.03, 0.96], np.float32)
    cool = np.array([0.84, 0.88, 0.98], np.float32)
    g = np.clip((u - 0.2) / 1.0, 0, 1)[..., None]
    mul = warm * (1 - g) + cool * g
    dx = xs / Wc - 0.5; dy = ys / Hc - 0.48
    vig = 1 - np.clip((dx * dx * 1.6 + dy * dy * 1.1) - 0.08, 0, 1) * 0.55
    tv.px[..., :3] *= (1 + (mul - 1) * manh) * vig[..., None]


def canh_phong(tv, seed=11):
    rng = np.random.default_rng(seed)
    tv.bat_lem(0.06)
    # ---- biển toàn màn (đất sẽ đè lên)
    bien_cuon(tv, -40, -40, W + 40, H + 40, seed=3, sau=lambda y: float(np.clip((600 - y) / 600, 0, 0.6)))
    # vệt nước nông sát bờ: sáng hơn
    land, top = mat_dat()
    nong = land.gian(46) - land
    tv.to(nong, "cham_nhat", a=0.55)
    lap_lanh_nuoc(tv, 0, 240, W, 560, 14, seed=5)
    lap_lanh_nuoc(tv, 900, 1680, W, 1920, 4, seed=6)
    # ---- đá ngầm ngoài biển + cổng
    ghenh(tv, 110, 450, 70, 34, 26, seed=21, re=False)
    ghenh(tv, 970, 440, 58, 30, 22, seed=22, re=False)
    bot_bo(tv, [(30, 500), (110, 520), (190, 496)], ben=1, r=10, seed=31, w=3.2)
    bot_bo(tv, [(905, 482), (970, 500), (1035, 480)], ben=1, r=10, seed=32, w=3.2)
    # ---- đất
    tv.bong(land, 0, 14, 16, 0.45, mau="#0E2233")
    tv.in_(land, "cat", 5.5)
    # cát ướt sát mép nước
    uot = land - land.doi(0, 46)
    tv.to(uot, "cat_toi", a=0.75)
    uot2 = land - land.doi(0, 18)
    tv.to(uot2, "#C9A86C", a=0.6)
    # vân cát gợn (ván in thứ hai, cùng tông)
    van_cat(tv, land, 0, 700, W, 1900, 62, seed=2, a=0.6)
    for _ in range(260):
        x = rng.uniform(20, W - 20); y = rng.uniform(640, 1900)
        tv.to(tron_mask(x, y, rng.uniform(1.2, 2.6)), "cat_toi", a=0.8)
    # vũng nước nông + cồn cỏ hai mép (biên phòng rõ, không phải tường hộp)
    vung_nong(tv, 700, 1600, 70, 30, seed=1)
    vung_nong(tv, 320, 1420, 46, 20, seed=2)
    con_co(tv, [(46, 1940), (40, 1700), (52, 1460), (30, 1220)], ben=-1, seed=3)
    con_co(tv, [(1050, 1180), (1036, 1340), (1046, 1520)], ben=-1, seed=4)
    # bọt sóng vỏ sò dọc bờ
    bot_bo(tv, BO_TREN, ben=1, r=17, seed=4)
    bot_bo(tv, BO_DUOI[::-1], ben=1, r=14, seed=8)
    # ---- cầu đá + cổng (điểm nhấn trên)
    for i, y in enumerate((570, 528, 486)):
        for j, x in enumerate(np.linspace(470, 610, 3)):
            m = da_giac(run(catmull([(x - 26, y - 18), (x + 26, y - 20), (x + 28, y + 16), (x - 24, y + 18)], True, 4), 1.2, i * 7 + j))
            tv.bong(m, 6, 10, 6, 0.4, mau="#0E2233")
            tv.in_(m, "da_xam", 4.0, toi="da_xam_toi", sang_="#9AA7A2", k=5)
    bot_bo(tv, [(450, 600), (440, 500), (452, 440)], ben=1, r=11, seed=9, w=3.4)
    bot_bo(tv, [(630, 440), (640, 520), (628, 600)], ben=1, r=11, seed=10, w=3.4)
    cong_dong(tv, 540, 440, w=200, h=118, sang_=0.35)
    cot_dong_son(tv, 360, 520, 120)
    cot_dong_son(tv, 720, 520, 120)
    # ---- ghềnh đá trái + vũng triều
    vung = tron_mask(190, 860, 66, 36)
    tv.in_(vung, "cham_nhat", 4.5)
    tv.to(vung - vung.doi(0, 8), "cham", a=0.8)
    lap_lanh_nuoc(tv, 140, 840, 240, 880, 4, seed=12)
    sao_bien(tv, T(205, 868, 0.8, 0.3), "son")
    ghenh(tv, 70, 660, 110, 62, 54, seed=1)
    ghenh(tv, 236, 700, 62, 36, 34, seed=2)
    ghenh(tv, 30, 840, 74, 70, 60, seed=3)
    ghenh(tv, 150, 968, 98, 50, 46, seed=4)
    ghenh(tv, 24, 1100, 62, 52, 40, seed=5)
    # ---- xác thuyền phải
    thuyen_dam(tv, T(880, 1050, 1.05, -0.62))
    # ---- rạn san hô dưới phải
    san_ho_nao(tv, T(1000, 1560, 1.0))
    san_ho(tv, T(930, 1640, 1.15), seed=2, mau="son")
    san_ho(tv, T(1040, 1700, 1.0), seed=5, mau="hong")
    hai_quy(tv, T(860, 1600, 1.1))
    san_ho(tv, T(880, 1800, 0.9), seed=8, mau="hong")
    sao_bien(tv, T(800, 1700, 1.0, 0.4))
    # ---- cọc tre + lưới chài dưới trái
    stakes = [(110, 1600, 120), (250, 1560, 130), (390, 1600, 116)]
    for x, y, h in stakes:
        coc_tre(tv, x, y, h, seed=x)
    for (a, b) in zip(stakes[:-1], stakes[1:]):
        luoi(tv, (a[0], a[1] - a[2] + 10), (b[0], b[1] - b[2] + 10), sag=26, cao=64)
    thuyen_thung(tv, T(150, 1790, 1.15, -0.2))
    # ---- vụn bãi biển
    for (x, y, k) in ((620, 1180, 0), (300, 1280, 1), (700, 1600, 0), (180, 1420, 1), (980, 1300, 0), (470, 760, 1),
                      (840, 1240, 1), (380, 1720, 0)):
        if k:
            vo_oc_tien(tv, T(x, y, 0.9, rng.uniform(-1, 1)))
        else:
            vo_so(tv, T(x, y, 1.0, rng.uniform(-1, 1)))
    sao_bien(tv, T(660, 1300, 0.8, 1.0))
    # dấu chân Long Quân
    for i in range(6):
        y = 1890 - i * 56; x = 540 + (i % 2) * 22 - 11 + i * -3
        if y < 1560:
            break
        tv.to(tron_mask(x, y, 7, 11, 0.1), "cat_toi", a=0.9)
    # vệt rác triều: rong biển + vỏ vụn chạy song song bờ
    tl = catmull([(p[0], p[1] + 96) for p in BO_TREN], False, 10)
    for i in range(0, len(tl), 3):
        x, y = tl[i]
        if 430 < x < 650 or x < 260:
            continue
        y += rng.uniform(-10, 10)
        if rng.random() < 0.5:
            q = [(x - 12, y), (x - 2, y - 4 + rng.uniform(-3, 3)), (x + 12, y + rng.uniform(-3, 3))]
            tv.in_(da_giac(thon(q, 4.5, 1.5)), "la", 2.0)
        else:
            tv.to(tron_mask(x, y, rng.uniform(2, 3.6)), "giay_sang" if rng.random() < 0.5 else "hong_nhat")
    # bóng lá dừa từ cây ngoài khung (trái-dưới, phải-giữa)
    bong_la_dua(tv, -60, 1360, 470, seed=1, a=0.3, goc0=-0.75, goc1=0.75)
    bong_la_dua(tv, 1150, 1420, 400, seed=2, a=0.3, goc0=math.pi - 0.6, goc1=math.pi + 0.7)
    # rau muống biển bò trên cát
    muong_bien(tv, 470, 1870, 220, -0.15, seed=1, hoa=3)
    muong_bien(tv, 1070, 1200, 170, math.pi + 0.5, seed=2, hoa=2)
    muong_bien(tv, 250, 1110, 150, 0.35, seed=3, hoa=2)
    # vũng sáng ấm của lửa trên cột (ánh sáng điểm)
    for x in (360, 720):
        tv.sang(tron_mask(x, 420, 30), "#FFB04A", 120, 0.28)
    return land


def nhan_vat_va_quai(tv, px=520, py=1480):
    # báo trước dưới chân
    bao_vach(tv, (200, 1200), (px - 30, py - 40), 40)
    bao_ngam(tv, (345, 760), (px - 6, py - 60))
    # quái (sau → trước theo y)
    sua_lua(tv, T(820, 770, 1.5), sang_len=0.9)
    tom_binh(tv, T(650, 740, 1.4, lat=True))
    tom_binh(tv, T(340, 830, 1.4), ngam=True)
    cua_da(tv, T(420, 1110, 1.35), gio_cang=True)
    ca_kiem(tv, T(180, 1220, 1.15, -0.26 + 0.55))
    oc_muon_hon(tv, T(770, 1420, 1.15, lat=True))
    oc_con(tv, T(880, 1480, 1.1, lat=True))
    # người chơi (rắn nước: nửa sau vòng vẽ trước, nửa trước vẽ sau)
    long_quan(tv, T(px, py, 1.45), "nem")
    ran_nuoc(tv, px, py - 50, 104, 0.6, dai=1.7)
    gon_nuoc(tv, px, py + 2, 46, 8, mau="cat_toi")


def fx_va_dan(tv, px=520, py=1480):
    # kỹ năng: Chim Lạc Lửa lao vào Cua Đá → hoa lửa
    no_lua(tv, 500, 1030, 72, seed=3)
    chim_lac_lua(tv, T(400, 970, 1.15, 0.55))
    # Đa Tia: 3 lao đồng bay về Tôm Binh phải
    tx, ty = 650, 690
    ang = math.atan2(ty - (py - 90), tx - px)
    ux, uy = math.cos(ang), math.sin(ang)
    vx, vy = -uy, ux
    for d in (300,):
        for o in (-30, 0, 30):
            lao_bay(tv, px + ux * d + vx * o, py - 90 + uy * d + vy * o, ang)
    # đạn địch
    cx, cy = 820, 700
    for i in range(8):
        a = i * math.pi / 4 + 0.2
        dan_dich(tv, cx + math.cos(a) * 112, cy + math.sin(a) * 100, 15, "b", huong=a, vet=2.2)
    for (x, y, hg) in ((596, 900, 1.95), (566, 1110, 1.9), (300, 1040, 0.9), (720, 1270, 2.3), (930, 1000, 2.0)):
        dan_dich(tv, x, y, 15, "a", huong=hg, vet=2.4)
    # số sát thương
    so_sat_thuong(tv, "128", 560, 900, 60, chi_mang=True)
    so_sat_thuong(tv, "36", 720, 560, 46)
    so_sat_thuong(tv, "36", 610, 600, 40)
    so_sat_thuong(tv, "18", 820, 1340, 40)


def ve(path=None, giu_tv=False):
    tv = Tranh(W, H, nen="cham")
    canh_phong(tv)
    nhan_vat_va_quai(tv)
    ap_giay(tv, seed=2, hat=1.0, lap_lanh=1.0)
    anh_sang(tv)
    fx_va_dan(tv)
    if giu_tv:
        return tv
    tv.lem = None
    hud(tv, top=HUD_TOP, cao=HUD_CAO)
    can_dieu_khien(tv, 560, 1730)
    im = tv.anh()
    if path:
        luu(im, path)
    return im


if __name__ == "__main__":
    p = os.path.join(OUT, "mockup_tran.png")
    ve(p)
    print(p)
