# -*- coding: utf-8 -*-
"""mockup_the.png 1080×1920 — chọn 1 trong 3 kỹ năng (docs/05 §4.5): nền trận tối 60%, 3 thẻ dọc 220×72 logic (880×288 px)."""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dh_loi import lam_mo_toan, T, Tranh, ap_giay, catmull, chu, da_giac, luu, net, run, soc, tron_mask, vong, FONT_THUONG, FONT_DAM  # noqa
from dh_ui import hud, bang_chu, bieu_tuong_hanh, HANH
from dh_bieu_tuong import bieu_tuong, KY_NANG
from dh_canh import sao_canh, mat_trong
import mockup_tran

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
W, H = 1080, 1920

BAC = {
    "thuong": dict(ten="THƯỜNG", vien="dong", vien2="dong_sang", nen="giay"),
    "quy":    dict(ten="QUÝ", vien="cham", vien2="ngoc_sang", nen="giay"),
    "than":   dict(ten="THẦN", vien="hoe", vien2="bot", nen="#FBF0D2"),
}


def the(tv, x0, y0, kid, bac, mo_ta, lan=None, song_ky=None, hanh_txt=None):
    w, h = 880, 288
    B = BAC[bac]
    box = da_giac(run(np.array([(x0, y0), (x0 + w, y0), (x0 + w, y0 + h), (x0, y0 + h)], float), 0.6, 3))
    if bac == "than":
        tv.sang(box, "hoe", 40, 0.55)
    tv.bong(box, 0, 18, 22, 0.55, mau="#000000")
    tv.to(box.gian(16), "muc")
    tv.to(box.gian(12), B["vien"])
    # hoa văn trên viền theo bậc
    if bac == "thuong":
        for i in range(int(w / 22)):
            x = x0 + i * 22 + 4
            for yy, s in ((y0 - 6, -1), (y0 + h + 6, 1)):
                tv.to(da_giac(np.array([(x, yy), (x + 9, yy + s * 6), (x + 18, yy)], float)), "#7A5524")
    elif bac == "quy":
        for i in range(int(w / 34)):
            x = x0 + 14 + i * 34
            for yy in (y0 - 6, y0 + h + 6):
                tv.to(net(vong(x, yy, 6, 4.4, 14), 2.0), B["vien2"])
    else:
        for i in range(int(w / 40)):
            x = x0 + 20 + i * 40
            for yy in (y0 - 6, y0 + h + 6):
                tv.to(da_giac(sao_canh(4, 7, 2.6, x, yy)), "bot")
    tv.to(box.gian(4), "muc")
    tv.to(box, B["nen"])
    # icon
    ix, iy = x0 + 150, y0 + h / 2
    bieu_tuong(tv, ix, iy, 92, kid, bac)
    # nhãn bậc (ấn)
    ten, hanh, _ = KY_NANG[kid]
    seal = da_giac(np.array([(x0 + w - 182, y0 - 26), (x0 + w - 24, y0 - 26), (x0 + w - 24, y0 + 30), (x0 + w - 182, y0 + 30)], float))
    tv.in_(seal, B["vien"], 4)
    tv.to(chu(B["ten"], x0 + w - 103, y0 + 2, 30), "muc" if bac == "than" else "giay")
    # tên + mô tả
    tx = x0 + 290
    m = chu(ten, tx, y0 + 74, 56, neo="lm")
    tv.to(m, "muc")
    if hanh_txt:
        tv.to(chu(hanh_txt, tx, y0 + 124, 26, neo="lm"), "son_dam" if bac != "quy" else "cham")
    for i, line in enumerate(mo_ta):
        tv.to(chu(line, tx, y0 + 176 + i * 42, 30, font=FONT_THUONG, neo="lm"), "muc")
    if lan:
        tv.to(chu(lan, x0 + w - 30, y0 + 64, 26, neo="rm"), "son_dam")
    if song_ky:
        # dấu nối sáng "→ Song Kỹ": lấy thẻ này sẽ đủ cặp tương sinh
        yt = y0 + h - 4
        tag = da_giac(np.array([(x0 + w - 330, yt - 22), (x0 + w - 60, yt - 22), (x0 + w - 36, yt + 4),
                                (x0 + w - 60, yt + 30), (x0 + w - 330, yt + 30)], float))
        tv.sang(tag, "hoe", 20, 0.6)
        tv.in_(tag, "hoe", 3.5)
        tv.to(chu("thêm Mộc = SONG KỸ", x0 + w - 190, yt + 4, 24), "muc")


def ngu_hanh(tv, cx, cy, R=150, so=None):
    """Bánh xe Ngũ hành tương sinh: Kim → Thủy → Mộc → Hỏa → Thổ → Kim. Số = kỹ năng đang có mỗi hành."""
    thu_tu = ["kim", "thuy", "moc", "hoa", "tho"]
    pos = [(cx + math.cos(-math.pi / 2 + i * 2 * math.pi / 5) * R, cy + math.sin(-math.pi / 2 + i * 2 * math.pi / 5) * R * 0.62) for i in range(5)]
    for i in range(5):
        a = np.array(pos[i]); b = np.array(pos[(i + 1) % 5])
        d = b - a; u = d / np.linalg.norm(d)
        p0 = a + u * 52; p1 = b - u * 56
        mid = (p0 + p1) / 2 + np.array([u[1], -u[0]]) * -14
        c = catmull([p0, mid, p1], False, 10)
        tv.to(net(c, 8), "muc")
        tv.to(net(c, 3.6), "hoe")
        v = np.array([-u[1], u[0]])
        tip = c[-1]; dd = c[-1] - c[-3]; dd = dd / np.linalg.norm(dd); vv = np.array([-dd[1], dd[0]])
        tv.in_(da_giac(np.array([tip + dd * 14, tip - dd * 6 + vv * 11, tip - dd * 6 - vv * 11])), "hoe", 3)
    for i, h in enumerate(thu_tu):
        x, y = pos[i]
        bieu_tuong_hanh(tv, x, y, 40, h, 4)
        n = (so or {}).get(h, 0)
        tv.to(chu(HANH[h]["ten"], x, y + 62, 26), "giay")
        if n:
            b = tron_mask(x + 34, y - 30, 17)
            tv.in_(b, "son", 3)
            tv.to(chu(str(n), x + 34, y - 31, 22), "giay")


def ve(path=None):
    tv = mockup_tran.ve(giu_tv=True)
    tv.lem = None
    hud(tv)
    # nền tối 60% + hơi lạnh + mờ nhẹ để thẻ nổi
    lam_mo_toan(tv, 2.5)
    tv.px[..., :3] *= np.array([0.32, 0.34, 0.40], np.float32)
    # tiêu đề
    bang_chu(tv, "CHỌN KỸ NĂNG", 540, 330, 560, co=56)
    tv.to(chu("Phòng 7 đã sạch · chạm một thẻ", 540, 420, 28, font=FONT_THUONG), "giay")
    ngu_hanh(tv, 540, 590, 190, so={"kim": 1, "thuy": 1, "moc": 1, "hoa": 2})
    # 3 thẻ (lật lần lượt: thẻ 3 đang lật, nghiêng nhẹ)
    the(tv, 100, 800, "hoa_chim_lac", "quy",
        ["Chim Lạc lửa bay quanh, mỗi 1,4 s lao", "vào quái gần nhất: 120% công + Cháy"],
        lan="Lần 1/2", song_ky="→ Song Kỹ", hanh_txt="HỎA · sát thương")
    the(tv, 100, 1150, "sk_kim_thuy", "than",
        ["Mỗi 4 s, 6 mũi nước bạc rơi xuống", "6 quái: 150% công + Chậm 30% 1 s"],
        hanh_txt="SONG KỸ · Kim sinh Thủy")
    the(tv, 100, 1500, "thuy_song_cham", "thuong",
        ["Đòn trúng làm Chậm 35% trong 1,5 s", "(lần trước: 20%)"],
        lan="Lần 2/2", hanh_txt="THỦY · khống chế")
    # kỹ năng đang có
    y = 1858
    have = ["kim_da_tia", "hoa_hoa_khi", "hoa_hoa_khi", "moc_mau_cay", "thuy_ran_nuoc", "tr_toc_danh"]
    for i, k in enumerate(have):
        bieu_tuong(tv, 84 + i * 84, y, 32, k, "thuong" if i != 4 else "quy", huy_hieu=False)
    # nút đổi
    b = da_giac(np.array([(720, y - 44), (1020, y - 44), (1020, y + 40), (720, y + 40)], float))
    tv.in_(b, "dong", 5, toi="#7A5524", sang_="dong_sang", k=6)
    tv.to(chu("ĐỔI (1)", 870, y - 2, 36), "muc")
    im = tv.anh()
    if path:
        luu(im, path)
    return im


if __name__ == "__main__":
    p = os.path.join(OUT, "mockup_the.png")
    ve(p)
    print(p)
