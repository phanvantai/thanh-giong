"""Kiểm CIEDE2000: hai lõi đạn địch so với mọi màu của bảng Khắc gỗ & Mực (và sau shader Ác Mộng), viền đạn so với màu nền.
Dùng lại hàm de2000 của tools/kiem_mau.py. Chạy: python3 kiem_mau_khac_go.py"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "..", "..", "tools"))
from kiem_mau import de, ac_mong  # noqa: E402

import mau as M  # noqa: E402

def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

BANG = {k: v for k, v in vars(M).items() if isinstance(v, str) and v.startswith("#") and k not in ("DAN_A", "DAN_B", "DAN_VIEN")}
NEN = {k: BANG[k] for k in ("GIAY", "GIAY_TOI", "CHAM", "CHAM_NHAT", "NGHE_NHAT", "MUC", "TRANG", "CHAM_SANG")}

def main():
    ok = True
    for ten, loi in (("DAN_A", M.DAN_A), ("DAN_B", M.DAN_B)):
        ds = sorted((de(rgb(loi), rgb(c)), k) for k, c in BANG.items())
        ds_am = sorted((de(rgb(loi), ac_mong(rgb(c))), k) for k, c in BANG.items())
        print(f"{ten} {loi}: gần nhất " + ", ".join(f"{k} {d:.1f}" for d, k in ds[:3]) + f" | sau Ác Mộng ≥ {ds_am[0][0]:.1f}")
        ok &= ds[0][0] >= 20 and ds_am[0][0] >= 20
    d = de(rgb(M.DAN_A), rgb(M.DAN_B))
    print(f"DAN_A–DAN_B: {d:.1f}")
    ds = sorted((de(rgb(M.DAN_VIEN), rgb(c)), k) for k, c in NEN.items() if k != "TRANG")
    print("DAN_VIEN so nền: " + ", ".join(f"{k} {d:.1f}" for d, k in ds[:3]))
    print("ĐẠT" if ok else "KHÔNG ĐẠT")
    return 0 if ok else 1

if __name__ == "__main__":
    sys.exit(main())
