#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Bụi tre của trận Yêu Khói Binh (1.2 "Ngựa sắt", docs/11 §2 #8 #9 — luồng B) → assets/vat_the/bui_tre.png.

Ô `T` của sơ đồ c5_tru (bố cục c3_tru; cùng ô trống đồng / chum mực: chặn đi, không chặn đạn, KHÔNG bao giờ bị phá — docs/11 §2 #9;
AI trùm của luồng A quản `drum_cells/drum_until` như GiaoLongAI). Tích (N7, Nguyễn Đổng Chi): Gióng nhổ tre quật giặc, tre bị lửa
ngựa sắt cháy thành **tre đằng ngà** — LNCQ chỉ chép gươm (Thư Tịch `van_hoa_tre_nga` ghi rõ).
Khung: 0 `tat` = bụi tre xanh mực (thân gỗ sẫm, lá mực, chưa tới lượt); 1–2 `sang` = thân tre ngà (nghệ / nghệ nhạt, đốt khắc
trắng), lá rung, vòng in nghệ đồng tâm dưới gốc (2 nhịp — view lặp); 3 `nho` = bụi vừa nhổ (gốc tre gãy, ngọn ngả) — view dùng lúc
Tre Ngà đang mang. Không quầng sáng, không gradient. Gốc khung = gốc bụi (chan_px), đặt như vật thể (WorldView._add_prop).
Chạy: python3 tools/sinh_hinh/kg_bui_tre.py
"""
from __future__ import annotations

import math

import chung
import kg_khung as KK
from kg_hinh import Hinh
from kg_khac import Bien, K, muot, net_poly, tron
from kg_mau import GO, GO_SANG, MUC, NGHE, NGHE_NHAT, REU, TRANG

BT_TI = 1.3
BT_W, BT_H = 176, 208
# (gốc x, nghiêng, cao) của 5 thân tre — đơn vị hình, gốc (0, 0) = gốc bụi
THAN = [(-3.4, -0.30, 22.0), (-1.4, -0.12, 26.0), (0.6, 0.04, 28.0), (2.4, 0.18, 25.0), (4.0, 0.34, 20.0)]


def _la(H: Hinh, x, y, goc, dai=4.2, mau=None):
    pl = [(x + math.cos(goc) * dai * u, y + math.sin(goc) * dai * u + math.sin(u * math.pi) * 0.5) for u in [t / 6 for t in range(7)]]
    H.phan(net_poly(pl, 0, wfn=lambda u: 1.05 * math.sin(math.pi * u) ** 0.7), mau if mau is not None else REU, vien=0.45)
    H.khac(pl[1:5], 0.14, het=False)


def bui(H: Hinh, kieu: str = "tat", nhip: int = 0) -> None:
    sang = kieu == "sang"
    nho = kieu == "nho"
    if sang:   # vòng in nghệ dưới gốc (chỗ cần tới, ≤ 18 px — luật ở AI của luồng A)
        for r, w in (((5.6, 0.55), (7.2, 0.4)) if nhip == 0 else ((5.0, 0.6), (6.6, 0.45))):
            c = tron(0.0, -0.6, r, r * 0.42, n=32)
            H.phan(net_poly(c + c[:2], w, w), NGHE, vien=0.35)
    # ụ đất gốc
    H.phan(muot([(-6.2, 0.4), (-4.0, -1.6), (4.2, -1.6), (6.4, 0.4)], 2, kin=True), GO, vien=0.8)
    for i, (gx, ng, cao) in enumerate(THAN):
        if nho and i in (1, 2):   # bụi vừa nhổ: hai thân giữa chỉ còn gốc gãy
            H.phan(net_poly([(gx, -1.0), (gx + ng * 2.0, -4.2)], 1.25, 1.1), GO_SANG, vien=0.6)
            H.khac_poly([(gx - 0.8, -4.2), (gx + 0.2, -5.0), (gx + 1.0, -4.0)], het=True)
            continue
        cao_i = cao * (0.92 if nho else 1.0) + (0.4 * nhip if sang else 0.0)
        top = (gx + math.sin(ng) * cao_i, -1.0 - math.cos(ng) * cao_i)
        pts = [(gx, -1.0), ((gx + top[0]) / 2 + ng * 0.6, (top[1] - 1.0) / 2), top]
        H.phan(net_poly(pts, 1.25, 0.8, muot_n=3), NGHE if sang else GO_SANG if nho else GO, vien=0.7)
        if sang:
            H.phan(net_poly(pts, 0.42, 0.28, muot_n=3), NGHE_NHAT, vien=0.0)
        # đốt tre: vạch khắc ngang
        for t in [k / 6 for k in range(1, 6)]:
            x = gx + (top[0] - gx) * t
            y = -1.0 + (top[1] + 1.0) * t
            H.khac([(x - 1.2, y + 0.1), (x + 1.2, y - 0.1)], 0.22, het=False)
            if sang and t > 0.3:
                H.sang([(x - 0.5, y - 0.35), (x + 0.5, y - 0.45)], 0.18, mau=TRANG)
        # lá ở ngọn + hai cành
        for j in range(3):
            _la(H, top[0], top[1], math.radians(-150 + 60 * j + 15 * ng + (6 * nhip if sang else 0)), 4.6, None if not sang else REU)
        mid = (gx + (top[0] - gx) * 0.62, -1.0 + (top[1] + 1.0) * 0.62)
        _la(H, mid[0], mid[1], math.radians(-20 if ng >= 0 else -160), 3.8)
    if nho:   # thân vừa nhổ ngả xuống đất (ngọn sang phải)
        H.phan(net_poly([(-1.0, -2.6), (8.0, -6.0), (14.0, -7.2)], 1.1, 0.7, muot_n=3), NGHE, vien=0.6)
        for x in (2.0, 5.0, 8.5, 11.5):
            H.khac([(x, -3.0 - x * 0.3), (x + 0.5, -4.6 - x * 0.3)], 0.2, het=False)


def sinh():
    ks = []
    for i, (kieu, nhip) in enumerate((("tat", 0), ("sang", 0), ("sang", 1), ("nho", 0))):
        def ve(tr, kieu=kieu, nhip=nhip, i=i):
            H = Hinh(Bien(BT_W / 2 - 12, BT_H - 18, K * BT_TI), 0.9, seed=140 + i)
            bui(H, kieu, nhip)
            H.in_len(tr)
        a = KK.khung(BT_W, BT_H, ve, seed=141)
        assert not KK.cham_mep(a), f"bui_tre {kieu} chạm mép {KK.bao(a)}"
        ks.append(a)
    to = KK.to(ks, 4)
    import os
    import sys
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # tools/kiem_mau.py
    KK.giu_cach_dan(to, ac_mong=True)
    rel = "vat_the/bui_tre.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, khung=[BT_W, BT_H], khung_px=[BT_W, BT_H], ti_le=KK.TI_LE, cot=4, hang=1, chan_px=[BT_W // 2 - 12, BT_H - 18],
                  hoat_canh={"tat": [0], "sang": [1, 2], "nghi": [0], "rung": [1, 2], "nho": [3]}, fps_goi_y={"sang": 3}, ti_hinh=BT_TI,
                  beta="1.2",
                  ghi_chu=("1.2 Bụi tre (trận Yêu Khói Binh, docs/11 §2 #8 #9; luồng B): ô `T` của c5_tru (chặn đi, không chặn đạn, không "
                           "bao giờ bị phá). Khung theo AI trùm (cùng tên trường drum_cells / drum_until — WorldView.drum_state): bụi đang "
                           "sáng → sang (tre ngà nghệ + vòng in nghệ dưới gốc, 2 khung 3 fps); bụi vừa nhổ, đang mang Tre Ngà → nho; còn "
                           "lại tat. Gốc = chan_px (WorldView._add_prop). Tre đằng ngà theo N7 (bản kể phổ biến) — LNCQ chép gươm."))
    return [(rel, to, 1)]


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
