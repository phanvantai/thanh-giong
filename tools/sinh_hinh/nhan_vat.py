#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Nhân vật người chơi: Lạc Long Quân (06 §3.1, 03 §1.4).

`nhan_vat/long_quan.png`: khung 24 × 24, lưới 10 cột × 3 hàng.
  Hàng 0 (hướng xuống) và hàng 1 (hướng lên), mỗi hàng 10 khung:
    0–1 đứng · 2–5 chạy · 6–8 ném (gồng, buông, theo đà) · 9 trúng
  Hàng 2: 0–3 chết (quỳ, ngã, tan thành bọt, còn bọt).
Trái/phải: lật ngang khung xuống/lên (06 §1). Thân ≈ 12 × 20, đầu to (chibi),
tóc búi cài đồng, áo lông vũ ngắn xanh ngọc viền lông trắng, khố, vòng đồng tay,
mặt dây đồng giữa ngực = tâm hitbox (bán kính 4 px).
Vũ khí vẽ riêng (vu_khi_tay.png, M1) và ghép theo `neo_tay` từng khung.
≤ 8 màu: den_than, dong_toi, dong_sang, da_nguoi, da_toi, bien, ngoc, bot.
"""
from __future__ import annotations

import numpy as np

import chung
from bang_mau import M

W = H = 24

BANG = {
    "o": M("den_than"),
    "h": M("dong_toi"),
    "b": M("dong_sang"),
    "s": M("da_nguoi"),
    "S": M("da_toi"),
    "t": M("bien"),
    "T": M("ngoc"),
    "w": M("bot"),
}

# --- Đầu (cột 7–16, hàng 1–11): búi tóc nhô 2 px trên đỉnh, cài vòng đồng --------------------------------------------
DAU_XUONG = [
    "....hh....",
    "...hhhh...",
    "...hbbh...",
    ".hhhhhhhh.",
    "hhhhhhhhho",
    "hhhhhhhhoo",
    "hhsssssshh",
    "hssossosSh",
    "hssossosSh",
    "hsssssssSh",
    ".ssssssSS.",
]
DAU_XUONG_NHAM = [  # mắt nhắm (trúng / chết)
    "....hh....",
    "...hhhh...",
    "...hbbh...",
    ".hhhhhhhh.",
    "hhhhhhhhho",
    "hhhhhhhhoo",
    "hhsssssshh",
    "hsssssssSh",
    "hssossosSh",
    "hsssssssSh",
    ".ssssssSS.",
]
DAU_LEN = [
    "....hh....",
    "...hhhh...",
    "...hbbh...",
    ".hhhhhhhh.",
    "hhhhhhhhho",
    "hhhhhhhhho",
    "hhhhhhhhoo",
    "hhhhhhhhoo",
    "hhhhhhhhoo",
    ".hhhhhhoo.",
    "..ssssSS..",
]
# --- Thân: áo lông vũ + đai đồng (cột 6–17, hàng 12–17) ---------------------
# Mép lông xoè: mũi lông trắng nhô ở hai vai (cột 6, 17) và vạt răng cưa trắng trên đai.
THAN_XUONG = [
    "wwwTTTTTTTtw",
    ".wTwTTTTTtt.",
    "..TTTbbTTt..",
    "..wTTTTTtt..",
    "..wTwTwTwt..",
    "..bbbbbbbb..",
]
THAN_LEN = [
    "wwwTTTTTTTtw",
    ".wTwTTTTwtt.",
    "..TTwTTwTt..",
    "..TTTwwTtt..",
    "..wTwTwTwt..",
    "..bbbbbbbb..",
]
# --- Khố (cột 8–15, hàng 18–19) ---------------------------------------------
KHO = [
    ".tttttt.",
    "...tt...",
]


def _ve_tay(a: np.ndarray, duong: list[tuple[int, int]]) -> tuple[int, int]:
    """Tay dày 2 px theo đường `duong` (vai → bàn tay). Vòng đồng ở điểm áp chót.
    Trả toạ độ bàn tay (điểm neo vũ khí)."""
    n = len(duong)
    for i, (x, y) in enumerate(duong):
        mau = BANG["b"] if i == n - 2 else BANG["s"]
        chung.dat(a, x, y, mau)
        chung.dat(a, x + 1, y, BANG["S"] if mau == BANG["s"] else mau)
    hx, hy = duong[-1]
    return (hx + 1, hy)


def _tay_doc(x: int, y0: int, y1: int) -> list[tuple[int, int]]:
    return [(x, y) for y in range(y0, y1 + 1)] if y1 >= y0 else [(x, y) for y in range(y0, y1 - 1, -1)]


def _ve_chan(a: np.ndarray, x: int, y0: int, y1: int) -> None:
    """Chân 2 px từ hông y0 tới bàn chân y1 (bàn chân tô bóng da)."""
    for y in range(y0, y1 + 1):
        mau_t, mau_p = (BANG["S"], BANG["S"]) if y == y1 else (BANG["s"], BANG["S"])
        chung.dat(a, x, y, mau_t)
        chung.dat(a, x + 1, y, mau_p)


def _khung(huong: str, dy_than: int = 0, chan_t: tuple[int, int] = (21, 21),
           tay_t: list[tuple[int, int]] | None = None,
           tay_p: list[tuple[int, int]] | None = None,
           nham: bool = False, tay_p_truoc: bool = False, dx_than: int = 0) -> tuple[np.ndarray, tuple[int, int]]:
    """Dựng một khung. chan_t = (hàng bàn chân trái, phải). Trả (ảnh, neo tay phải)."""
    a = chung.moi(W, H)
    # chân (sau cùng) — hông ở hàng 19
    _ve_chan(a, 9 + dx_than, 19 + min(dy_than, 1), chan_t[0])
    _ve_chan(a, 13 + dx_than, 19 + min(dy_than, 1), chan_t[1])
    if tay_t is None:
        tay_t = _tay_doc(6, 13, 16)
    if tay_p is None:
        tay_p = _tay_doc(16, 13, 16)
    tay_t = [(x + dx_than, y + dy_than) for x, y in tay_t]
    tay_p = [(x + dx_than, y + dy_than) for x, y in tay_p]
    _ve_tay(a, tay_t)
    neo = (0, 0)
    if not tay_p_truoc:
        neo = _ve_tay(a, tay_p)
    chung.ve_ascii(a, 8 + dx_than, 18 + dy_than, KHO, BANG)
    chung.ve_ascii(a, 6 + dx_than, 12 + dy_than, THAN_XUONG if huong == "xuong" else THAN_LEN, BANG)
    dau = (DAU_XUONG_NHAM if nham else DAU_XUONG) if huong == "xuong" else DAU_LEN
    chung.ve_ascii(a, 7 + dx_than, 1 + dy_than, dau, BANG)
    if tay_p_truoc:
        neo = _ve_tay(a, tay_p)
    return chung.vien(a), neo


def tao_long_quan() -> tuple[np.ndarray, dict]:
    khung: list[np.ndarray] = []
    neo: list[list[int]] = []

    def them(k: tuple[np.ndarray, tuple[int, int]]) -> None:
        khung.append(k[0])
        neo.append([k[1][0], k[1][1]])

    for huong in ("xuong", "len"):
        # đứng: thở (thân hạ 1 px ở khung 2) — vẽ sẵn; code KHÔNG nhún thêm khi đứng
        them(_khung(huong))
        them(_khung(huong, dy_than=1, chan_t=(21, 21)))
        # chạy: 4 khung — chân luân phiên nhấc, tay đánh ngược chân. KHÔNG vẽ nhún thân: nhún 1 px
        # theo nhịp chạy là chuyển động thủ tục do code làm (06 §1) — khung_hinh.json "nhun".
        them(_khung(huong, chan_t=(19, 21), tay_t=_tay_doc(6, 14, 17), tay_p=_tay_doc(16, 12, 15)))
        them(_khung(huong, chan_t=(20, 21)))
        them(_khung(huong, chan_t=(21, 19), tay_t=_tay_doc(6, 12, 15), tay_p=_tay_doc(16, 14, 17)))
        them(_khung(huong, chan_t=(21, 20)))
        if huong == "xuong":
            # ném hướng xuống: gồng tay lên quá đầu → buông chéo xuống trước → theo đà ngang thân
            them(_khung(huong, tay_p=[(16, 12), (16, 11), (17, 10), (17, 9), (17, 8)]))
            them(_khung(huong, tay_p=[(16, 13), (17, 14), (17, 15), (18, 16), (18, 17)]))
            them(_khung(huong, dx_than=-1, tay_p=[(15, 14), (14, 15), (13, 16), (12, 17)],
                        tay_p_truoc=True))
        else:
            # ném hướng lên: kéo tay ra sau (xuống) → vung lên trước đầu → theo đà sang trái
            them(_khung(huong, tay_p=[(16, 13), (17, 14), (17, 15), (18, 16), (18, 17)]))
            them(_khung(huong, tay_p=[(16, 12), (16, 11), (16, 10), (16, 9), (16, 8), (16, 7)]))
            them(_khung(huong, dx_than=-1, tay_p=[(15, 12), (14, 11), (13, 10), (12, 9)],
                        tay_p_truoc=True))
        # trúng: bật ngửa (hai chân nhấc 1 px), hai tay dang, mắt nhắm
        them(_khung(huong, chan_t=(20, 20), nham=True,
                    tay_t=[(6, 13), (5, 13), (5, 14), (4, 15)],
                    tay_p=[(16, 13), (17, 13), (17, 14), (18, 15)]))
    # chết: 4 khung
    quy, _ = _khung("xuong", dy_than=3, chan_t=(21, 21), nham=True,
                    tay_t=_tay_doc(6, 14, 16), tay_p=_tay_doc(16, 14, 16))
    # quỳ: xoá phần chân thò dưới khố, vẽ cẳng chân gập
    quy = _quy(quy)
    khung.append(quy)
    neo.append([0, 0])
    nam, _ = _khung("xuong", nham=True, chan_t=(21, 21))
    nam = _nam(nam)
    khung.append(nam)
    neo.append([0, 0])
    khung.append(_tan_bot(nam, 0.45, seed=11))
    neo.append([0, 0])
    khung.append(_tan_bot(nam, 0.85, seed=12))
    neo.append([0, 0])

    to = chung.luoi(khung, 10)
    info = {
        "khung": [W, H],
        "cot": 10,
        "hang": 3,
        "tam_hitbox": [12, 14],
        "ban_kinh_hitbox": 4,
        "chan": [12, 22],
        "lat_ngang_cho_trai_phai": True,
        "hoat_canh": {
            "dung_xuong": [0, 1], "chay_xuong": [2, 3, 4, 5], "nem_xuong": [6, 7, 8], "trung_xuong": [9],
            "dung_len": [10, 11], "chay_len": [12, 13, 14, 15], "nem_len": [16, 17, 18], "trung_len": [19],
            "chet": [20, 21, 22, 23],
        },
        "fps_goi_y": {"dung": 2, "chay": 10, "nem": 16, "chet": 6},
        "neo_tay": neo,
        "nhun": {"dung": "ve_san", "chay": "thu_tuc"},
        "nhun_ghi_chu": "06 §1: chạy KHÔNG vẽ sẵn nhún — view nhún 1 px theo nhịp chạy bằng code; đứng đã vẽ sẵn thở (khung đứng thứ hai — chỉ số 1, 11 — hạ thân 1 px) — không nhún thêm",
        "ghi_chu": "chỉ số khung đánh theo hàng (cot 10); neo_tay = bàn tay phải (toạ độ trong khung) để ghép vũ khí",
    }
    return to, info


def _quy(a: np.ndarray) -> np.ndarray:
    """Khung quỳ: thân đã hạ 3 px (khố ở hàng 21–22); thay chân bằng cẳng chân gập."""
    b = _bo_vien(a)
    b[23:, :] = 0
    for x in range(8, 16):
        if b[22, x, 3] == 0:
            chung.dat(b, x, 22, BANG["S"] if x in (8, 15) else BANG["s"])
    return chung.vien(b)


def _bo_vien(a: np.ndarray) -> np.ndarray:
    """Xoá các pixel viền ngoài (den_than chạm ô trong suốt) để viền lại sau khi sửa hình."""
    b = a.copy()
    o = np.array(BANG["o"][:3], dtype=np.uint8)
    la_o = np.all(b[:, :, :3] == o, axis=2) & (b[:, :, 3] > 0)
    trong = b[:, :, 3] == 0
    ke = np.zeros_like(trong)
    ke[1:, :] |= trong[:-1, :]
    ke[:-1, :] |= trong[1:, :]
    ke[:, 1:] |= trong[:, :-1]
    ke[:, :-1] |= trong[:, 1:]
    ke[0, :] = True
    ke[-1, :] = True
    ke[:, 0] = True
    ke[:, -1] = True
    b[la_o & ke] = 0
    return b


def _nam(a: np.ndarray) -> np.ndarray:
    """Nằm ngã: xoay khung đứng 90° (xoay vuông góc giữ nguyên pixel), đặt sát đáy."""
    b = _bo_vien(a)
    r = np.rot90(b, k=-1).copy()          # đầu sang trái → nằm nghiêng
    ys, xs = np.nonzero(r[:, :, 3])
    r = r[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    out = chung.moi(W, H)
    h, w = r.shape[:2]
    chung.chong(out, r, (W - w) // 2, H - 2 - h)
    return chung.vien(out)


def _tan_bot(a: np.ndarray, ti_le: float, seed: int) -> np.ndarray:
    """Tan thành bọt biển: một phần pixel thành bọt, phần còn lại biến mất dần."""
    g = chung.rng(seed)
    b = _bo_vien(a)
    m = b[:, :, 3] > 0
    ys, xs = np.nonzero(m)
    out = chung.moi(W, H)
    for x, y in zip(xs, ys):
        r = g.random()
        if r < ti_le * 0.75:
            continue                      # tan mất
        if r < ti_le:
            out[y - int(g.integers(0, 3)), x] = BANG["w"]  # bọt nổi lên
        else:
            out[y, x] = b[y, x]
    return chung.vien(out)


def sinh() -> list[tuple[str, np.ndarray]]:
    to, info = tao_long_quan()
    rel = "nhan_vat/long_quan.png"
    chung.luu(to, rel)
    chung.dang_ky(rel, **info)
    so_mau = chung.dem_mau(to)
    assert so_mau <= 8, f"long_quan dùng {so_mau} màu (> 8)"
    # Xem trước: phóng to + bản lật cho trái/phải
    hang0 = to[0:48, :]
    return [("long_quan.png (10×3 khung 24×24)", to),
            ("lật ngang từng khung (trái)", chung.lat_tung_khung(hang0, W, H)),
            ("cỡ thật trên cát", chung.tren_nen(hang0, M("cat")), 1),
            ("×2 trên cát", chung.tren_nen(hang0, M("cat")), 2),
            ("×2 trên biển", chung.tren_nen(hang0, M("bien_sau")), 2)]


if __name__ == "__main__":
    muc = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("nhan_vat", muc, k=4))
