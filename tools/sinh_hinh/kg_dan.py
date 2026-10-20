#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Đạn HD (luồng D) → godot/assets/dan/dan_dich_a.png, dan_dich_b.png, lao.png, lao_sat_nung.png.

(`dan/sat_nung.png` để dành cho "Khối sắt nung" ném vào miệng Ngư Tinh — 06 §3.2, M2; lao kỹ năng Sắt Nung là `lao_sat_nung.png`.)

Luật đạn (HUONG §6.1, 06 §2):
  - ĐẠN ĐỊCH luôn TRÒN: đĩa 3 vòng — vành mực 3 px → quầng điệp DAN_VIEN 3,5 px → lõi hồng DAN_A / chanh DAN_B → chấm sáng.
    Trên giấy/cát vành mực tách đạn khỏi nền; trên nước chàm/khối mực quầng điệp tách đạn. Màu dành riêng không dùng ở đâu khác.
    Đuôi mờ theo hướng bay: view vẽ (đạn không xoay), sprite không có đuôi.
  - ĐÒN NGƯỜI CHƠI luôn DÀI: lao đồng hình thoi vàng nghệ, viền mực, sống trắng điệp, vệt tốc độ mực phía sau. Phân biệt bằng HÌNH, không chỉ màu.
Cỡ: hàng = bán kính mô phỏng 3 / 4 / 5 px logic (đường kính 6 / 8 / 10 như tờ cũ). Đĩa vẽ theo cỡ MOCKUP (mockup_tran: lõi r 15 px,
vành ngoài 22 px với đạn thường): bán kính ngoài = 4 × r + 6 px → lõi ≈ đúng hitbox, vành mực 3 px + quầng điệp 3,5 px nằm NGOÀI
hitbox (cỡ cố định, không phóng theo hệ số). View vẽ đúng 1 : 1 (BulletView.ENEMY_VIS_SCALE = 1). Ô đều 56 px; `khung_theo_hang`
= ô vừa khít từng hàng (cắt giữa ô) để quad nhỏ, đỡ overdraw.
"""
from __future__ import annotations

import math

import numpy as np
from scipy import ndimage

import chung
import kg_khung as KK
from kg_khac import K, muot
from kg_mau import DAN_A, DAN_B, DAN_VIEN, GIAY, MUC, NGHE, TRANG

O = 56                      # ô đạn địch (px texture), đều cho cả 3 hàng (view cắt ô vừa khít theo khung_theo_hang)
CO = (3, 4, 5)              # bán kính mô phỏng (px logic) theo hàng
VANH, QUANG = 3.0, 3.5      # px texture


def dia(tr, cx, cy, r_ngoai, loi, nhap=0):
    """Đĩa 3 vòng. r_ngoai = bán kính ngoài (px texture)."""
    rq = r_ngoai - VANH
    rl = rq - QUANG
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, r_ngoai + 0.5 * nhap), (0, 0, tr.w, tr.h))
    tr.phu(m, x0, y0, MUC, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, rq + 0.5 * nhap), (0, 0, tr.w, tr.h))
    tr.phu(m, x0, y0, DAN_VIEN, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(cx, cy, rl), (0, 0, tr.w, tr.h))
    tr.phu(m, x0, y0, loi, 1.0)
    s = rl * (0.36 if nhap == 0 else 0.42)
    m, x0, y0 = tr.mat_na(lambda v: v.elip(cx - rl * 0.32, cy - rl * 0.34, s, s * 0.72), (0, 0, tr.w, tr.h))
    tr.phu(m, x0, y0, "#FFFFFF", 0.95)


def r_ngoai(r: int) -> float:
    """Bán kính ngoài của đĩa (px texture) cho đạn bán kính mô phỏng r (logic)."""
    return r * K + 6.0


def sinh_dan_dich():
    out = []
    vua = [int(math.ceil((2 * r_ngoai(r) + 4) / 4) * 4) for r in CO]   # ô vừa khít từng hàng (bội 4): 40, 48, 56
    for ten, loi in (("dan_dich_a", DAN_A), ("dan_dich_b", DAN_B)):
        ks = []
        for r in CO:
            for f in range(2):
                ks.append(KK.khung(O, O, lambda tr, r=r, f=f: dia(tr, O / 2, O / 2, r_ngoai(r), loi, f), seed=3))
                assert not KK.cham_mep(ks[-1]), f"{ten} r {r} chạm mép"
        to = KK.to(ks, 2)
        rel = f"dan/{ten}.png"
        chung.luu(to, rel)
        chung.dang_ky(rel, khung=[O, O], khung_px=[O, O], ti_le=KK.TI_LE, cot=2, hang=3, co_theo_hang=[2 * c for c in CO],
                      ban_kinh_theo_hang=list(CO), ban_kinh_ngoai_px_theo_hang=[r_ngoai(c) for c in CO], khung_theo_hang=vua,
                      vanh_px=VANH, quang_px=QUANG, ti_le_hien=1.0,
                      tam=[O // 2, O // 2], tam_px=[O // 2, O // 2], hoat_canh={"nhap": [0, 1]}, fps_goi_y=6,
                      ghi_chu=("hàng = cỡ (bán kính mô phỏng 3/4/5 px logic = đường kính 6/8/10), cột = khung nhấp; đĩa 3 vòng cỡ mockup "
                               "(bán kính ngoài 4r + 6 px: lõi ≈ hitbox, vành mực 3 px, quầng điệp 3,5 px, chấm sáng) giữa ô 56 px đều. "
                               "Vẽ 1 : 1 (scale ti_le, KHÔNG nhân thêm — ti_le_hien 1). khung_theo_hang = ô vừa khít [40, 48, 56] px cắt "
                               "giữa ô (quad nhỏ hơn cho đạn nhỏ). Đuôi theo hướng bay: view vẽ."))
        out.append((rel, to, 1))
    return out


def lao(tr, cx, cy, goc, dai=56.0, rong=17.0, vet=0.8, mui=NGHE, tia=False, truoc=8.0):
    """Lao đồng bay (HUONG fx.lao_dong, mockup_tran: dai 54, vet 0,5–0,8): thân thoi `mui` dày (rong 17 ≈ 1,4 × mẫu), vành mực,
    sống trắng điệp, BA VỆT TỐC ĐỘ mực dài như mẫu (1,0 / 1,5 / 0,9 × dai × vet) và bản in mỏng nghệ quanh thân (quầng của mẫu,
    in phẳng mép sần — không dốc sáng). `truoc` = dời thân lên trước tâm khung (px) để vệt phía sau có chỗ trong ô; tâm khung vẫn
    là vị trí đạn của lõi (lệch 2 logic, nhỏ hơn bán kính chạm)."""
    ca, sa = math.cos(goc), math.sin(goc)
    nx, ny = -sa, ca
    cx, cy = cx + ca * truoc, cy + sa * truoc
    tip = (cx + ca * dai * 0.5, cy + sa * dai * 0.5)
    back = (cx - ca * dai * 0.5, cy - sa * dai * 0.5)
    mid = (cx + ca * dai * 0.05, cy + sa * dai * 0.05)
    body = [tip, (mid[0] + nx * rong / 2, mid[1] + ny * rong / 2), back, (mid[0] - nx * rong / 2, mid[1] - ny * rong / 2)]
    bb = (0, 0, tr.w, tr.h)
    if vet:
        # bản in mỏng nghệ (quầng mẫu): thoi lớn quanh thân, mép sần, alpha phẳng
        from kg_khac import run
        q = [(cx + ca * dai * 0.62, cy + sa * dai * 0.62), (cx + nx * rong * 1.25, cy + ny * rong * 1.25),
             (cx - ca * dai * 0.85, cy - sa * dai * 0.85), (cx - nx * rong * 1.25, cy - ny * rong * 1.25)]
        m, x0, y0 = tr.mat_na(lambda v: v.poly(muot(run(q, 1.6, 6, 3), 2, kin=True)), bb)
        tr.nhan(m, x0, y0, NGHE, 0.42)

        def s(v):
            for o, L in ((-0.32, 1.0), (0.0, 1.5), (0.32, 0.9)):
                b0 = (back[0] + nx * rong * o, back[1] + ny * rong * o)
                v.net([b0, (b0[0] - ca * dai * L * vet, b0[1] - sa * dai * L * vet)], 0, wfn=lambda t: 4.2 * (1 - t) ** 0.8)
        m, x0, y0 = tr.mat_na(s, bb)
        tr.nhan(m, x0, y0, MUC, 1.0)
    # vành mực đều ~3,5 px quanh thân (nở mặt nạ — phóng theo tâm thì sườn thoi chỉ còn 1,5 px)
    big = [(px + (px - cx) * 0.1, py + (py - cy) * 0.1) for px, py in body]
    m, x0, y0 = tr.mat_na(lambda v: v.poly(big), bb)
    tr.phu(np.clip(ndimage.grey_dilation(m, size=(7, 7)), 0, 1), x0, y0, MUC, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(body), bb)
    tr.phu(m, x0, y0, mui, 1.0)
    if tia:   # sắt nung: mũi nung TRẮNG ĐIỆP (sắt nóng trắng — đòn ta không dùng son, HUONG §4/§6.3), hai vạch nung mực, tia nghệ
        front = [tip, (mid[0] + nx * rong / 2, mid[1] + ny * rong / 2), (cx - ca * dai * 0.05, cy - sa * dai * 0.05),
                 (mid[0] - nx * rong / 2, mid[1] - ny * rong / 2)]
        m, x0, y0 = tr.mat_na(lambda v: v.poly(front), bb)
        tr.phu(m, x0, y0, TRANG, 1.0)
        for o in (-0.02, -0.16):   # vạch nung: nét mực ngang thân ngay sau mũi (đọc như sắt rèn, không như sống lao)
            b = (cx + ca * dai * o, cy + sa * dai * o)
            w = rong * 0.5 * (1 - abs(o) * 1.6)
            m, x0, y0 = tr.mat_na(lambda v, b=b, w=w: v.net([(b[0] + nx * w, b[1] + ny * w), (b[0] - nx * w, b[1] - ny * w)], 2.4), bb)
            tr.phu(m, x0, y0, MUC, 1.0)
    if not tia:   # sống trắng điệp (lao thường); lao sắt nung có mũi trắng thay sống
        m, x0, y0 = tr.mat_na(lambda v: v.net([(cx + ca * dai * 0.38, cy + sa * dai * 0.38), (cx - ca * dai * 0.3, cy - sa * dai * 0.3)], 0,
                                              wfn=lambda t: rong * 0.32 * math.sin(math.pi * t) ** 0.7), bb)
        tr.phu(m, x0, y0, TRANG, 1.0)
    if tia:
        for k, (o, L) in enumerate(((-0.95, 0.42), (0.9, 0.3), (-0.35, 0.72), (0.5, 0.62))):
            x = cx - ca * dai * L + nx * rong * o
            y = cy - sa * dai * L + ny * rong * o
            th = [(x + ca * 6, y + sa * 6), (x - sa * 2.4, y + ca * 2.4), (x - ca * 3.5, y - sa * 3.5), (x + sa * 2.4, y - ca * 2.4)]
            m, x0, y0 = tr.mat_na(lambda v: v.poly([(px + (px - x) * 0.6, py + (py - y) * 0.6) for px, py in th]), bb)
            tr.phu(m, x0, y0, MUC, 1.0)
            m, x0, y0 = tr.mat_na(lambda v: v.poly(th), bb)
            tr.phu(m, x0, y0, NGHE, 1.0)


def sinh_lao():
    S = 192      # ô 192 (48 logic): đủ cho vệt tốc độ dài như mẫu; xếp 8 × 2 (1536 × 384 ≤ 2048 — F đọc `cot`/`hang`)
    out = []
    for ten, kw, ghi in (("lao", {}, "Lao Đồng (đạn người chơi)"),
                         ("lao_sat_nung", {"tia": True}, "Sắt Nung (hoa_sat_nung): lao nung — mũi trắng điệp, vạch nung mực, tia lửa nghệ "
                                                         "(không son: son là màu nguy hiểm). dan/sat_nung.png để dành cho khối sắt Ngư Tinh (M2)")):
        ks = []
        for i in range(16):
            a = KK.khung(S, S, lambda tr, i=i: lao(tr, S / 2, S / 2, KK.huong16(i), **kw), seed=5)
            assert not KK.cham_mep(a), f"{ten} hướng {i} chạm mép"
            ks.append(a)
        to = KK.to(ks, 8)
        rel = f"dan/{ten}.png"
        chung.luu(to, rel)
        chung.dang_ky(rel, khung=[S, S], khung_px=[S, S], ti_le=KK.TI_LE, cot=8, hang=2, tam=[S // 2, S // 2], tam_px=[S // 2, S // 2],
                      so_huong=16, dai_logic=14, rong_logic=4,
                      ghi_chu=(f"{ghi}. Khung i (ô (i % cot, i / cot)) = hướng i × 22,5° (0 sang phải, tăng theo chiều kim đồng hồ màn hình); tâm khung = vị trí đạn "
                               "(thân dời lên trước 2 logic, vệt tốc độ ~22 logic phía sau). Đòn ta luôn DÀI, đạn địch luôn TRÒN (HUONG §6.1). MultiMesh scale ti_le."))
        out.append((rel, to, 1))
    return out


def ten_no(tr, cx, cy, goc, dai=64.0, nung=False, truoc=8.0, W=1.45):
    """Tên Nỏ Đồng bay (02 §6 `no_dong`, 280 px/s; M2): cán mực mảnh, MŨI ĐỒNG BA CẠNH kiểu mũi tên Cổ Loa (thoi nghệ có ngạnh, sống trắng
    điệp), đuôi hai cánh giấy viền mực, hai vệt tốc độ mực ngắn. Vẫn DÀI (đòn ta) — nhỏ và mảnh hơn lao (×0,7 sát thương, ×1,5 tốc đánh).
    nung: Sắt Nung — mũi trắng điệp + vạch nung mực + 3 tia nghệ (như lao_sat_nung)."""
    ca, sa = math.cos(goc), math.sin(goc)
    nx, ny = -sa, ca
    cx, cy = cx + ca * truoc, cy + sa * truoc
    P = lambda u, v: (cx + ca * u + nx * v * W, cy + sa * u + ny * v * W)
    bb = (0, 0, tr.w, tr.h)
    L = dai / 2

    def nen_mo(v):   # bản in mỏng nghệ quanh tên (như lao), nhỏ hơn
        v.poly(muot([P(L * 1.05, 0), P(0, 7.5), P(-L * 1.2, 0), P(0, -7.5)], 2, kin=True))
    m, x0, y0 = tr.mat_na(nen_mo, bb)
    tr.nhan(m, x0, y0, NGHE, 0.34)

    def vet(v):
        for o, k in ((-3.2, 0.9), (3.2, 0.65)):
            b0 = P(-L * 0.9, o)
            v.net([b0, P(-L * 0.9 - dai * k * 0.55, o)], 0, wfn=lambda t: 3.2 * W * (1 - t) ** 0.8)
    m, x0, y0 = tr.mat_na(vet, bb)
    tr.nhan(m, x0, y0, MUC, 1.0)
    # cánh đuôi giấy viền mực
    for sgn in (1, -1):
        canh = [P(-L * 0.55, 0), P(-L * 0.95, sgn * 6.5), P(-L * 1.05, sgn * 5.5), P(-L * 0.9, 0)]
        big = [(x + (x - cx) * 0.0, y) for x, y in canh]
        m, x0, y0 = tr.mat_na(lambda v, c=big: v.poly(c), bb)
        tr.phu(np.clip(ndimage.grey_dilation(m, size=(9, 9)), 0, 1), x0, y0, MUC, 1.0)
        m, x0, y0 = tr.mat_na(lambda v, c=canh: v.poly(c), bb)
        tr.phu(m, x0, y0, GIAY, 1.0)
    # cán
    m, x0, y0 = tr.mat_na(lambda v: v.net([P(-L * 1.0, 0), P(L * 0.35, 0)], 4.2 * W, 3.6 * W), bb)
    tr.phu(m, x0, y0, MUC, 1.0)
    # mũi đồng ba cạnh có ngạnh
    mui = [P(L * 1.02, 0), P(L * 0.45, 5.6), P(L * 0.3, 7.4), P(L * 0.36, 3.2), P(L * 0.2, 0), P(L * 0.36, -3.2), P(L * 0.3, -7.4), P(L * 0.45, -5.6)]
    m, x0, y0 = tr.mat_na(lambda v: v.poly(mui), bb)
    tr.phu(np.clip(ndimage.grey_dilation(m, size=(9, 9)), 0, 1), x0, y0, MUC, 1.0)
    tr.phu(m, x0, y0, TRANG if nung else NGHE, 1.0)
    if nung:
        for o in (0.32, 0.18):
            m, x0, y0 = tr.mat_na(lambda v, o=o: v.net([P(L * o, 3.4), P(L * o, -3.4)], 2.2 * W), bb)
            tr.phu(m, x0, y0, MUC, 1.0)
        for (u, v_, k) in ((-0.3, 7.5, 1.0), (-0.65, -7.0, 0.8), (0.05, -8.5, 0.9)):
            x, y = P(L * u, v_)
            th = [(x + ca * 5 * k, y + sa * 5 * k), (x - sa * 2 * k, y + ca * 2 * k), (x - ca * 3 * k, y - sa * 3 * k), (x + sa * 2 * k, y - ca * 2 * k)]
            m, x0, y0 = tr.mat_na(lambda v, th=th, x=x, y=y: v.poly([(px + (px - x) * 0.6, py + (py - y) * 0.6) for px, py in th]), bb)
            tr.phu(m, x0, y0, MUC, 1.0)
            m, x0, y0 = tr.mat_na(lambda v, th=th: v.poly(th), bb)
            tr.phu(m, x0, y0, NGHE, 1.0)
    else:
        m, x0, y0 = tr.mat_na(lambda v: v.net([P(L * 0.9, 0), P(L * 0.42, 0)], 0, wfn=lambda t: 2.4 * W * math.sin(math.pi * t) ** 0.7), bb)
        tr.phu(m, x0, y0, TRANG, 1.0)


def sinh_no():
    S = 176      # ô 44 logic; 8 × 2 = 1408 × 352
    out = []
    for ten, nung, ghi in (("no", False, "Tên Nỏ Đồng (đạn người chơi, no_dong 02 §6)"),
                           ("no_sat_nung", True, "Sắt Nung (hoa_sat_nung) khi cầm Nỏ: mũi trắng điệp, vạch nung mực, tia nghệ (không son)")):
        ks = []
        for i in range(16):
            a = KK.khung(S, S, lambda tr, i=i: ten_no(tr, S / 2, S / 2, KK.huong16(i), nung=nung), seed=6)
            assert not KK.cham_mep(a), f"{ten} hướng {i} chạm mép"
            ks.append(a)
        to = KK.to(ks, 8)
        rel = f"dan/{ten}.png"
        chung.luu(to, rel)
        chung.dang_ky(rel, khung=[S, S], khung_px=[S, S], ti_le=KK.TI_LE, cot=8, hang=2, tam=[S // 2, S // 2], tam_px=[S // 2, S // 2],
                      so_huong=16, dai_logic=16, rong_logic=3.5,
                      ghi_chu=(f"{ghi}. Cùng hợp đồng dan/lao.png: khung i (ô (i % cot, i / cot)) = hướng i × 22,5°; tâm khung = vị trí đạn "
                               "(thân dời lên trước 2 logic). Mảnh hơn lao để đọc ra vũ khí; vẫn DÀI (đòn ta)."))
        out.append((rel, to, 1))
    return out


def sinh() -> list:
    # (19/10 đã đổi tên dan/sat_nung.png cũ → lao_sat_nung; từ M2 dan/sat_nung.png là Khối Sắt Nung của kg_ngu_tinh — KHÔNG bo_dang_ky nữa)
    return sinh_dan_dich() + sinh_lao() + sinh_no()


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
