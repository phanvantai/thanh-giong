#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Chum mực của trận Giao Long (1.1 "Bọc trăm trứng", docs/10 §4 #7, §5 — luồng B) → assets/vat_the/chum_muc.png.

Ô `T` của sơ đồ c4_tru (cùng ô trống đồng của Mộc Tinh: chặn đi, không chặn đạn; script trùm GiaoLongAI quản `drum_cells/drum_until`).
Tích (LNCQ › Hồng Bàng thị): Hùng Vương bảo dân lấy mực châm lên mình hình Long Quân — chum ở đây là CHUM SÀNH ĐỰNG MỰC CHÀM để xăm.
Khung: 0 `tat` = chum sành xỉn, miệng mực phẳng (chưa tới lượt); 1–2 `sang` = mực chàm sáng lên trong miệng chum, vân rồng khắc trắng
trên mặt mực, vành miệng nghệ + vòng in nghệ đồng tâm quanh miệng (2 nhịp — view lặp, nổi rõ giữa trận). Không quầng sáng, không gradient.
Gốc khung = đáy chum (chan_px), đặt như vật thể (WorldView._add_prop). Chạy: python3 tools/sinh_hinh/kg_chum_muc.py
"""
from __future__ import annotations

import math

import chung
import kg_khung as KK
from kg_hinh import Hinh
from kg_khac import Bien, K, cung, muot, net_poly, tron, xoan
from kg_mau import CHAM, CHAM_SANG, GIAY_TOI, GO, GO_SANG, MUC, NGHE, TRANG

CM_TI = 1.3
CM_W, CM_H = 176, 176


def chum(H: Hinh, kieu: str = "tat", nhip: int = 0) -> None:
    """Chum sành bụng phình, cổ thắt, miệng loe; gốc (0, 0) = đáy. `kieu` tat | sang; `nhip` 0/1 = vòng in to / nhỏ khi sáng."""
    sang = kieu == "sang"
    # bụng chum
    bung = muot([(-4.2, 0.0), (-8.6, -4.0), (-9.4, -9.0), (-7.4, -14.0), (-4.6, -16.2), (4.6, -16.2), (7.4, -14.0), (9.4, -9.0),
                 (8.6, -4.0), (4.2, 0.0)], 3, kin=True)
    H.phan(bung, GO_SANG if sang else GIAY_TOI, vien=1.0)
    H.gach(bung, khoang=1.0, day=0.42, tu=0.5)
    # băng răng cưa Đông Sơn ngang vai chum
    H.net([(-8.6, -12.0), (8.6, -12.0)], 0.5)
    for i in range(8):
        x = -7.0 + i * 1.8
        H.khac([(x, -11.6), (x + 0.9, -10.2), (x + 1.8, -11.6)], 0.32, het=True)
    # vân rồng nhỏ trên bụng (dấu "hình rồng" — chàm khi sáng, mực khi tắt)
    H.net(xoan(0.0, -6.0, 2.6, 1.6, 26), 0.5 if sang else 0.42)
    # cổ + miệng loe
    co = muot([(-4.6, -16.2), (-3.8, -17.6), (-5.6, -18.8), (5.6, -18.8), (3.8, -17.6), (4.6, -16.2)], 2, kin=True)
    H.phan(co, NGHE if sang else GO, vien=0.9)
    mieng = tron(0.0, -18.9, 5.4, 1.8, n=24)
    if sang:
        for r, w in (((1.5, 0.55), (1.85, 0.4)) if nhip == 0 else ((1.35, 0.6), (1.65, 0.45))):
            c = tron(0.0, -18.9, 5.4 * r, 1.8 * r, n=32)
            H.phan(net_poly(c + c[:2], w, w), NGHE, vien=0.35)
    H.phan(mieng, CHAM_SANG if sang else MUC, vien=0.8)
    if sang:
        H.khac(xoan(0.0, -18.9, 3.6, 1.4, 24, goc=0.6 * nhip), 0.3, 0.15, het=True)
        H.sang_poly(tron(-2.4, -19.4, 0.7, 0.3, n=8), mau=TRANG)
    else:
        H.net([(-3.6, -18.9), (3.6, -18.9)], 0.3)
    # đế
    H.phan(net_poly([(-4.4, -0.4), (4.4, -0.4)], 1.0), CHAM if sang else GO, vien=0.5)


def sinh():
    ks = []
    for i, (kieu, nhip) in enumerate((("tat", 0), ("sang", 0), ("sang", 1))):
        def ve(tr, kieu=kieu, nhip=nhip, i=i):
            H = Hinh(Bien(CM_W / 2, CM_H - 14, K * CM_TI), 0.9, seed=90 + i)
            chum(H, kieu, nhip)
            H.in_len(tr)
        a = KK.khung(CM_W, CM_H, ve, seed=91)
        assert not KK.cham_mep(a), f"chum_muc {kieu} chạm mép"
        ks.append(a)
    to = KK.to(ks, 3)
    import os
    import sys
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # tools/kiem_mau.py
    KK.giu_cach_dan(to, ac_mong=True)
    rel = "vat_the/chum_muc.png"
    chung.luu(to, rel)
    tam_y = CM_H - 14 - round(18.9 * K * CM_TI)
    chung.dang_ky(rel, khung=[CM_W, CM_H], khung_px=[CM_W, CM_H], ti_le=KK.TI_LE, cot=3, hang=1, chan_px=[CM_W // 2, CM_H - 14],
                  mieng_px=[CM_W // 2, tam_y], hoat_canh={"tat": [0], "sang": [1, 2]}, fps_goi_y={"sang": 3}, ti_hinh=CM_TI,
                  ghi_chu=("1.1 Chum mực (trận Giao Long, docs/10 §5; luồng B): ô `T` của c4_tru (chặn đi, không chặn đạn). Khung theo GiaoLongAI "
                           "(cùng tên trường với trống Mộc Tinh — WorldView.drum_state): drum_lit(i) → sang (lặp 2 khung 3 fps: mực chàm sáng + "
                           "vòng in nghệ quanh miệng), còn lại tat. mieng_px = tâm miệng chum. Gốc = chan_px ở đáy ô (WorldView._add_prop)."))
    return [(rel, to, 1)]


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
