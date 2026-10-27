#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Sinh `duong_boi` (vòng bơi của trùm quanh mép hồ) cho sơ đồ phòng có hồ `~` nằm trong phòng (luồng G; THIET_KE_MAN §3.8).

Đường = đường đồng mức cách mép `--cach` px (mặc định 8) bên trong mặt nạ ô `~`/`B` đã làm mượt Gauss σ `--mo` px (mặc định 7; cùng ý với bờ
hữu cơ của bộ nướng `sinh_hinh/kgd_canh.huu_co`, nên thân trùm đi theo đúng bờ người chơi thấy), rút gọn Douglas–Peucker 0,4 px, làm tròn
0,5 px, khép kín, **chiều kim đồng hồ trên màn hình**, bắt đầu ở đỉnh trên cùng (rồi trái nhất). Đơn vị: px logic tính từ góc trên trái phòng.

Kiểm (in ra, sai thì thoát mã 1): mọi điểm lấy mẫu mỗi 0,5 px nằm trên ô `~`/`B` và cách ô không phải nước ≥ 2 px; góc gãy mỗi đỉnh ≤ 35°.
`tests/test_phong.gd` kiểm lại cùng luật trong Godot.

Chạy:  python3 tools/sinh_duong_boi.py c1_phu [--mo 7] [--cach 8] [--ghi]
       (không --ghi: chỉ in số liệu; --ghi: viết khối "duong_boi" vào assets/data/phong/<id>.json, giữ nguyên phần còn lại của file)
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

import cv2
import numpy as np
from scipy import ndimage

DIR_GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR_PHONG = os.path.join(DIR_GAME, "assets", "data", "phong")
W, H, O = 16, 26, 16
NUOC = "~B"


def sinh(luoi: list[str], mo: float, cach: float) -> np.ndarray:
    deep = np.array([[c in NUOC for c in r] for r in luoi])
    m = np.kron(deep.astype(np.float32), np.ones((O, O), np.float32))
    vung = ndimage.gaussian_filter(m, mo, mode="nearest") > 0.5
    dt = ndimage.gaussian_filter(ndimage.distance_transform_edt(vung), 1.0).astype(np.float32)
    S = 4
    lon = cv2.resize(dt, (W * O * S, H * O * S), interpolation=cv2.INTER_LINEAR)
    cs, _ = cv2.findContours((lon >= cach).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    if not cs:
        raise SystemExit("không có hồ đủ rộng")
    c = max(cs, key=len)
    pts = c[:, 0, :].astype(np.float32) / S + 0.5 / S
    pts = cv2.approxPolyDP(pts.reshape(-1, 1, 2), 0.4, True)[:, 0, :].astype(np.float64)
    if np.sum(pts[:, 0] * np.roll(pts[:, 1], -1) - np.roll(pts[:, 0], -1) * pts[:, 1]) < 0:
        pts = pts[::-1]
    pts = np.round(pts * 2) / 2
    i0 = np.lexsort((pts[:, 0], pts[:, 1]))[0]
    return np.roll(pts, -i0, axis=0)


def kiem(luoi: list[str], pts: np.ndarray) -> tuple[bool, str]:
    deep = np.array([[c in NUOC for c in r] for r in luoi])
    n = len(pts)
    ngoai, gan, xa, gay = 0, 1e9, 0.0, 0.0
    for i in range(n):
        p, q = pts[i], pts[(i + 1) % n]
        k = max(1, int(np.linalg.norm(q - p) * 2))
        for t in range(k):
            s = p + (q - p) * t / k
            cy, cx = int(s[1] // O), int(s[0] // O)
            if not deep[cy, cx]:
                ngoai += 1
                continue
            d = 1e9
            for yy in range(max(0, cy - 2), min(H, cy + 3)):
                for xx in range(max(0, cx - 2), min(W, cx + 3)):
                    if not deep[yy, xx]:
                        d = min(d, math.hypot(max(xx * O - s[0], 0, s[0] - xx * O - O), max(yy * O - s[1], 0, s[1] - yy * O - O)))
            gan, xa = min(gan, d), max(xa, d)
    for i in range(n):
        a1, a2 = pts[i] - pts[i - 1], pts[(i + 1) % n] - pts[i]
        gay = max(gay, abs(math.degrees(math.atan2(a1[0] * a2[1] - a1[1] * a2[0], a1 @ a2))))
    chu_vi = sum(np.linalg.norm(pts[(i + 1) % n] - pts[i]) for i in range(n))
    ok = ngoai == 0 and gan >= 2.0 and gay <= 35.0
    return ok, f"{n} đỉnh, chu vi {chu_vi:.1f} px, điểm ngoài nước {ngoai}, cách mép {gan:.2f}–{xa:.2f} px, góc gãy lớn nhất {gay:.1f}°"


def ghi(path: str, pts: np.ndarray) -> None:
    txt = open(path, encoding="utf-8").read()
    cap = [f"[{x:g}, {y:g}]" for x, y in pts]
    dong = ["    " + ", ".join(cap[k:k + 8]) + ("," if k + 8 < len(cap) else "") for k in range(0, len(cap), 8)]
    khoi = '"duong_boi": [\n' + "\n".join(dong) + "\n  ]"
    if '"duong_boi"' in txt:
        txt = re.sub(r'"duong_boi": \[.*?\n  \]', lambda _m: khoi, txt, count=1, flags=re.S)
    else:
        txt = re.sub(r'("luoi": \[.*?\n  \]),', lambda m_: m_.group(1) + ",\n  " + khoi + ",", txt, count=1, flags=re.S)
    json.loads(txt)
    open(path, "w", encoding="utf-8").write(txt)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("id")
    ap.add_argument("--mo", type=float, default=7.0)
    ap.add_argument("--cach", type=float, default=8.0)
    ap.add_argument("--ghi", action="store_true")
    a = ap.parse_args()
    path = os.path.join(DIR_PHONG, a.id + ".json")
    luoi = json.load(open(path, encoding="utf-8"))["luoi"]
    pts = sinh(luoi, a.mo, a.cach)
    ok, tin = kiem(luoi, pts)
    print(("ĐẠT  " if ok else "SAI  ") + tin)
    if not ok:
        sys.exit(1)
    if a.ghi:
        ghi(path, pts)
        print("đã ghi", path)


if __name__ == "__main__":
    main()
