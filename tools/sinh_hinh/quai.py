#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Quái thường (06 §3.3, 03 §2). M0b: Tôm Binh. M1: 4 quái chương 1 còn lại + Ốc Con (quai_c1.py).

Quái vẽ một hướng (nhìn sang PHẢI), lật ngang khi đi sang trái.
Chết: không có khung — nổ hạt theo `mau_hat` (2 màu chính) ghi trong khung_hinh.json.

`quai/c1_tom_binh.png`: khung 16 × 16, 3 khung ngang: đi 0, đi 1, ra đòn (giơ càng ngắm).
"""
from __future__ import annotations

import numpy as np

import chung
from bang_mau import M

BANG_TOM = {
    "o": M("den_than"),
    "R": M("do_son"),
    "C": M("san_ho"),
    "L": M("tom_sang"),
    "w": M("trang_nga"),
    "b": M("dong_sang"),
    "B": M("dong_xin"),
}

# Tôm lính bò ngang, nhìn phải. Thân dựng theo "xương sống" (chuỗi điểm + bán kính):
# giáp đầu to ở phải, các đốt bụng nhỏ dần cong xuống trái, quạt đuôi xoè. Đốt có vạch
# tối ở chỗ nối; sáng/tối theo pháp tuyến (ánh sáng trên-trái). Đầu đội nón đồng nhỏ.
_XUONG = [  # (x, y, bán kính) — từ đầu tới đuôi; đuôi cuộn chữ C xuống dưới bụng
    (11.0, 7.0, 3.1),
    (8.6, 6.4, 3.0),
    (6.0, 6.9, 2.7),
    (4.0, 8.6, 2.3),
    (3.3, 10.8, 1.9),
    (4.4, 12.5, 1.4),
]
_NOI_DOT = [0.22, 0.40, 0.57, 0.73, 0.87]   # vị trí vạch nối đốt theo tham số t (0 đầu → 1 đuôi)


# Khung ngắm: đầu cúi xuống và lùi về sau (thân co lấy đà), chừa khoảng trống phía trước-trên
# đầu cho càng giơ cao vượt khỏi bóng thân (03 §2: "Ngắm 0,5 s (càng giơ, vạch mờ hướng bắn)").
_XUONG_GIO = [
    (9.6, 8.2, 3.0),
    (7.6, 7.4, 2.9),
    (5.6, 7.6, 2.7),
    (4.0, 8.8, 2.3),
    (3.3, 10.8, 1.9),
    (4.4, 12.5, 1.4),
]


def _than_tom(dy_duoi: float = 0.0, xuong: list[tuple[float, float, float]] | None = None
              ) -> tuple[np.ndarray, np.ndarray]:
    """Trả (ảnh thân đã tô, mặt nạ đầu) — chưa viền."""
    import math
    a = chung.moi(16, 16)
    dau = np.zeros((16, 16), dtype=bool)
    goc = _XUONG if xuong is None else xuong
    xs = [(x, y + (dy_duoi * i / (len(goc) - 1)), r) for i, (x, y, r) in enumerate(goc)]
    # độ dài tích luỹ để ra tham số t
    dai = [0.0]
    for i in range(1, len(xs)):
        dai.append(dai[-1] + math.dist(xs[i - 1][:2], xs[i][:2]))
    tong = dai[-1]
    for py in range(16):
        for px in range(16):
            cx, cy = px + 0.5, py + 0.5
            best = None
            for i in range(len(xs) - 1):
                (x0, y0, r0), (x1, y1, r1) = xs[i], xs[i + 1]
                vx, vy = x1 - x0, y1 - y0
                L2 = vx * vx + vy * vy
                u = max(0.0, min(1.0, ((cx - x0) * vx + (cy - y0) * vy) / L2))
                qx, qy = x0 + u * vx, y0 + u * vy
                d = math.hypot(cx - qx, cy - qy)
                r = r0 + (r1 - r0) * u
                if d <= r and (best is None or d / r < best[0]):
                    t = (dai[i] + u * (dai[i + 1] - dai[i])) / tong
                    best = (d / r, t, (cx - qx) / max(d, 1e-6), (cy - qy) / max(d, 1e-6), i)
            if best is None:
                continue
            k, t, nx, ny, i = best
            sang = (-nx - ny) / math.sqrt(2) * k     # >0: hướng về nguồn sáng
            if any(abs(t - n) < 0.03 for n in _NOI_DOT) and t > 0.12 and sang > 0.0:
                mau = "R"
            elif sang > 0.38:
                mau = "L"
            elif sang < -0.62:
                mau = "R"
            else:
                mau = "C"
            a[py, px] = BANG_TOM[mau]
            if t < 0.2:
                dau[py, px] = True
    return chung.lam_sach(a), dau


# Càng: 3 tư thế (đi 0, đi 1, giơ càng) — vẽ đè sau thân (trước khi viền), toạ độ trong khung.
_CANG = {
    "di0": [(12, 9, "C"), (13, 9, "L"), (13, 10, "C"), (14, 9, "L"), (14, 10, "C"), (14, 11, "R")],
    "di1": [(12, 9, "C"), (13, 10, "L"), (13, 11, "C"), (14, 10, "L"), (14, 11, "C"), (14, 12, "R")],
    # giơ cao: cẳng dựng đứng trước mặt (cột 14) lên trên đỉnh đầu, kìm mở chữ V ở hàng 1–3
    # (khe giữa hai ngón thành viền tối sau khi viền) → bóng càng nhô hẳn ra khỏi thân.
    "gio": [(13, 9, "C"), (14, 8, "C"), (14, 7, "L"), (14, 6, "C"), (14, 5, "L"), (14, 4, "C"),
            (13, 4, "C"), (13, 3, "L"), (14, 3, "C"),
            (12, 2, "L"), (12, 1, "L"), (14, 2, "C"), (14, 1, "L")],
}
# Mũi kìm ở khung giơ càng = nơi đạn sinh (neo_ban, trước khi lật)
NEO_BAN_GIO = (14, 1)
# Chân bò (đổi chỗ giữa hai khung đi)
_CHAN = {
    "di0": [(8, 11), (10, 12), (12, 11)],
    "di1": [(9, 12), (11, 11), (12, 12)],
    "gio": [(7, 12), (9, 12), (11, 12)],
}
# Râu: 2 sợi mảnh vẽ SAU khi viền (không viền), cong ngược ra sau lưng
_RAU = {
    "di0": [(13, 3), (13, 2), (12, 1), (11, 1), (10, 1), (9, 1), (8, 1), (7, 2), (6, 2), (5, 3),
            (14, 4), (14, 3), (15, 2)],
    "di1": [(13, 3), (13, 2), (12, 2), (11, 1), (10, 1), (9, 1), (8, 2), (7, 2), (6, 3), (5, 3),
            (14, 4), (14, 3), (15, 3)],
    # ngắm: râu rạp ra sau lưng (đầu đã cúi), không chạm càng
    "gio": [(10, 3), (9, 2), (8, 2), (7, 2), (6, 2), (5, 3), (4, 3), (3, 4)],
}


def _khung_tom(tu_the: str) -> np.ndarray:
    gio = tu_the == "gio"
    a, dau = _than_tom(dy_duoi=0.6 if tu_the == "di1" else 0.0, xuong=_XUONG_GIO if gio else None)
    # quạt đuôi xoè (cuối đuôi cuộn, chĩa ra trước)
    dyd = 1 if tu_the == "di1" else 0
    for x, y, k in [(6, 12, "C"), (6, 13, "L"), (7, 12, "L"), (7, 13, "C"), (7, 14, "R"), (8, 13, "R"),
                    (6, 14, "R")]:
        chung.dat(a, x, min(y + dyd, 14), BANG_TOM[k])
    # chi tiết đầu: khung ngắm dời (−1, +1) theo đầu cúi; chuỷ giấu sau càng
    dx, dy = (-1, 1) if gio else (0, 0)
    if not gio:
        chung.dat(a, 14, 7, BANG_TOM["L"])   # chuỷ nhọn
        chung.dat(a, 14, 6, BANG_TOM["C"])
    # nón đồng nhỏ trên giáp đầu
    for x, y, k in [(10, 3, "b"), (11, 3, "b"), (9, 4, "b"), (10, 4, "b"), (11, 4, "b"), (12, 4, "B"),
                    (9, 5, "B"), (10, 5, "B"), (11, 5, "B"), (12, 5, "B")]:
        chung.dat(a, x + dx, y + dy, BANG_TOM[k])
    # mắt
    chung.dat(a, 12 + dx, 6 + dy, BANG_TOM["o"])
    chung.dat(a, 13 + dx, 6 + dy, BANG_TOM["w"])
    for x, y, k in _CANG[tu_the]:
        chung.dat(a, x, y, BANG_TOM[k])
    a = chung.vien(a)
    for x, y in _RAU[tu_the]:
        if a[y, x, 3] == 0:
            chung.dat(a, x, y, BANG_TOM["R"])
    for x, y in _CHAN[tu_the]:
        if a[y, x, 3] == 0:
            chung.dat(a, x, y, BANG_TOM["R"])
    return a


def tao_tom_binh() -> tuple[np.ndarray, dict]:
    khung = [_khung_tom("di0"), _khung_tom("di1"), _khung_tom("gio")]
    to = chung.luoi(khung, 3)
    info = {
        "khung": [16, 16], "cot": 3, "hang": 1,
        "huong_ve": "phai",
        "tam": [8, 9],
        "hoat_canh": {"di": [0, 1], "ra_don": [2]},
        "fps_goi_y": {"di": 4},
        "neo_ban": list(NEO_BAN_GIO),
        "mau_hat": ["san_ho", "do_son"],
        "ghi_chu": "khung 2 = ngắm: đầu cúi, càng giơ cao trên đỉnh đầu, kìm mở; neo_ban = mũi kìm ở khung 2 (nơi đạn sinh, trước khi lật: x_lật = 15 - x)",
    }
    return to, info


def _them_hex(info: dict) -> dict:
    """mau_hat_hex: bảng tên màu → hex (luồng F đề nghị, khỏi chép bảng màu sang view)."""
    from bang_mau import _TAT_CA
    info["mau_hat_hex"] = [_TAT_CA[t] for t in info.get("mau_hat", [])]
    return info


def sinh() -> list[tuple]:
    to, info = tao_tom_binh()
    rel = "quai/c1_tom_binh.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, **_them_hex(info))
    muc_m1 = _sinh_m1()
    n = chung.dem_mau(to)
    assert n <= 8, f"c1_tom_binh dùng {n} màu"
    # so khung đi 0 với khung ngắm 2 trên cát (phải phân biệt được ở ×1 và ×2)
    so = chung.moi(16 * 2 + 4, 16)
    chung.chong(so, to[:, 0:16], 0, 0)
    chung.chong(so, to[:, 32:48], 20, 0)
    so_cat = chung.tren_nen(so, M("cat"))
    # neo_ban đánh dấu bằng chấm trắng ngà (chỉ ở tờ xem, không vào asset)
    neo = to[:, 32:48].copy()
    chung.dat(neo, NEO_BAN_GIO[0], NEO_BAN_GIO[1], M("trang_nga"))
    return [("c1_tom_binh.png (3 khung 16×16)", to, 8),
            ("cỡ thật trên cát", chung.tren_nen(to, M("cat")), 1),
            ("×2 trên cát", chung.tren_nen(to, M("cat")), 2),
            ("đi 0 | ngắm 2 trên cát ×1", so_cat, 1),
            ("đi 0 | ngắm 2 trên cát ×2", so_cat, 2),
            ("đi 0 | ngắm 2 trên biển ×2", chung.tren_nen(so, M("bien_sau")), 2),
            ("neo_ban (chấm trắng)", neo, 8)] + muc_m1


def _sinh_m1() -> list[tuple]:
    """5 quái M1 (quai_c1.py): lưu, đăng ký, kiểm ≤ 8 màu, tờ xem cỡ thật/×2 trên cát và nước + hình bóng."""
    import quai_c1
    muc: list[tuple] = []
    to_tat_ca = [("c1_tom_binh", tao_tom_binh()[0])]
    for rel, ham in quai_c1.TAT_CA:
        to, info = ham()
        chung.luu(to, rel)
        chung.dang_ky(rel, **_them_hex(info))
        n = chung.dem_mau(to)
        assert n <= 8, f"{rel} dùng {n} màu (> 8)"
        w, h = info["khung"]
        assert to.shape[1] == w * info["cot"] and to.shape[0] == h, rel
        muc.append((f"{rel.split('/')[1]} ({info['cot']} khung {w}×{h})", to, 8))
        to_tat_ca.append((rel.split("/")[1][:-4], to))
    # hàng đủ 6 quái chương 1: cỡ thật, ×2 trên cát, trên nước; và hình bóng đen (phân biệt bằng dáng)
    W = sum(t.shape[1] + 6 for _, t in to_tat_ca)
    hang = chung.moi(W, 18)
    bong = chung.moi(W, 18)
    x = 0
    for _, t in to_tat_ca:
        chung.chong(hang, t, x, 1)
        b = t.copy()
        b[b[:, :, 3] > 0] = M("den_than")
        chung.chong(bong, b, x, 1)
        x += t.shape[1] + 6
    muc += [("6 quái chương 1 — cỡ thật trên cát", chung.tren_nen(hang, M("cat")), 1),
            ("×2 trên cát", chung.tren_nen(hang, M("cat")), 2),
            ("×2 trên nước", chung.tren_nen(hang, M("bien")), 2),
            ("hình bóng (chỉ dáng) ×2", chung.tren_nen(bong, M("giay_diep")), 2)]
    return muc


if __name__ == "__main__":
    muc = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("quai", muc))
