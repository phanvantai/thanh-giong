# -*- coding: utf-8 -*-
"""Kiểm đạn đọc được cho bảng màu Đông Hồ (CIEDE2000, như tools/kiem_mau.py của dự án).
Luật: lõi đạn A/B cách MỌI màu cảnh/nhân vật ≥ 20; viền ngà cách màu nền ≥ 20. Thêm: tương phản độ sáng
của vòng mực đen (L≈7) so với nền sáng và vòng ngà (L≈92) so với nền tối — một trong hai luôn ≥ 40 L*.
Chạy: python3 kiem_mau_dh.py  (mã thoát 1 nếu trượt)"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dh_loi import BANG  # noqa


def lab(hexs):
    h = hexs.lstrip("#")
    rgb = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    rgb = np.where(rgb > 0.04045, ((rgb + 0.055) / 1.055) ** 2.4, rgb / 12.92)
    M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = M @ rgb / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.array([116 * f[1] - 16, 500 * (f[0] - f[1]), 200 * (f[1] - f[2])])


def de2000(l1, l2):
    L1, a1, b1 = l1; L2, a2, b2 = l2
    C1 = math.hypot(a1, b1); C2 = math.hypot(a2, b2); Cb = (C1 + C2) / 2
    G = 0.5 * (1 - math.sqrt(Cb ** 7 / (Cb ** 7 + 25 ** 7)))
    a1p, a2p = a1 * (1 + G), a2 * (1 + G)
    C1p, C2p = math.hypot(a1p, b1), math.hypot(a2p, b2)
    h1p = math.degrees(math.atan2(b1, a1p)) % 360; h2p = math.degrees(math.atan2(b2, a2p)) % 360
    dLp = L2 - L1; dCp = C2p - C1p
    dh = h2p - h1p
    if C1p * C2p == 0:
        dh = 0
    elif dh > 180:
        dh -= 360
    elif dh < -180:
        dh += 360
    dHp = 2 * math.sqrt(C1p * C2p) * math.sin(math.radians(dh / 2))
    Lbp = (L1 + L2) / 2; Cbp = (C1p + C2p) / 2
    if C1p * C2p == 0:
        hbp = h1p + h2p
    elif abs(h1p - h2p) <= 180:
        hbp = (h1p + h2p) / 2
    else:
        hbp = (h1p + h2p + 360) / 2 if h1p + h2p < 360 else (h1p + h2p - 360) / 2
    Tt = (1 - 0.17 * math.cos(math.radians(hbp - 30)) + 0.24 * math.cos(math.radians(2 * hbp))
          + 0.32 * math.cos(math.radians(3 * hbp + 6)) - 0.20 * math.cos(math.radians(4 * hbp - 63)))
    dth = 30 * math.exp(-((hbp - 275) / 25) ** 2)
    Rc = 2 * math.sqrt(Cbp ** 7 / (Cbp ** 7 + 25 ** 7))
    Sl = 1 + 0.015 * (Lbp - 50) ** 2 / math.sqrt(20 + (Lbp - 50) ** 2)
    Sc = 1 + 0.045 * Cbp; Sh = 1 + 0.015 * Cbp * Tt
    Rt = -math.sin(math.radians(2 * dth)) * Rc
    return math.sqrt((dLp / Sl) ** 2 + (dCp / Sc) ** 2 + (dHp / Sh) ** 2 + Rt * (dCp / Sc) * (dHp / Sh))


DANH_RIENG = ("dan_a", "dan_b", "dan_vien", "bao")
CANH = [k for k in BANG if k not in DANH_RIENG]
# + mọi mã hex viết thẳng trong script vẽ (bóng, ván tối...) trừ màu sáng FX và nền tối HUD
import glob, re
_bo = {"#FFFFFF", "#000000", "#FF9A3A", "#FF7A1A", "#FF8A2A", "#FF8A3A", "#FF5A1A", "#FFB04A", "#FF7A2A", "#7FE8D6", "#9FB7FF", "#0A0806"}
for f in glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), "dh_*.py")):
    for h in re.findall(r'"(#[0-9A-Fa-f]{6})"', open(f, encoding="utf-8").read()):
        if h.upper() not in _bo and h.upper() not in (BANG[k].upper() for k in DANH_RIENG):
            BANG.setdefault(h, h); CANH.append(h)
CANH = sorted(set(CANH))
NEN = ["giay", "cat", "cat_toi", "cham", "cham_dam", "cham_nhat", "da_xam", "da_xam_toi", "la", "go", "#CDB07A"]


def main():
    ok = True
    print(f"{'màu':10s} 3 màu gần nhất (ΔE00)")
    for loi in ("dan_a", "dan_b"):
        L = lab(BANG[loi])
        ds = sorted((de2000(L, lab(BANG[k])), k) for k in CANH)
        print(f"{loi:10s} " + " · ".join(f"{k} {d:.1f}" for d, k in ds[:3]))
        ok &= ds[0][0] >= 20
    d_ab = de2000(lab(BANG["dan_a"]), lab(BANG["dan_b"]))
    print(f"A–B       {d_ab:.1f}")
    ok &= d_ab >= 20
    Lv = lab(BANG["dan_vien"])
    ds = sorted((de2000(Lv, lab(BANG.get(k, k))), k) for k in NEN)
    print("dan_vien   " + " · ".join(f"{k} {d:.1f}" for d, k in ds[:3]))
    ok &= ds[0][0] >= 20
    print("\nĐộ sáng: vòng mực L*=%.0f, vòng ngà L*=%.0f" % (lab(BANG["muc"])[0], Lv[0]))
    for k in NEN:
        Ln = lab(BANG.get(k, k))[0]
        best = max(abs(Ln - lab(BANG["muc"])[0]), abs(Ln - Lv[0]))
        print(f"  nền {k:11s} L*={Ln:5.1f}  vòng tương phản tốt nhất ΔL*={best:5.1f}")
        ok &= best >= 40
    print("\nĐẠT" if ok else "\nTRƯỢT")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
