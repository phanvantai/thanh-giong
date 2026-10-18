#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Kiểm màu đạn địch dành riêng (docs/06 §2), khoảng cách CIEDE2000.

Luật:
  1. LÕI (dan_a_loi, dan_b_loi) so với MỌI màu của: 32 màu bảng chủ, mọi pixel tile/quái/trùm/
     vật thể/nhân vật/hộ vệ/đạn người chơi trong godot/assets, viền shader Tinh Anh, và các màu đó
     sau shader Ác Mộng → mỗi khoảng cách ≥ 20; hai lõi cách nhau ≥ 20.
  2. VIỀN SÁNG (dan_vien) so với 18 màu nhóm chương + mọi pixel tile thực tế, và các màu đó sau
     Ác Mộng → ≥ 20. Viền không so với màu giao diện (đạn không vẽ trên giao diện).
  3. Màu dành riêng không xuất hiện trong bất kỳ asset nào ngoài đạn địch.

Chạy:  python3 tools/kiem_mau.py            (in bảng, mã thoát 0 = đạt, 1 = trượt)
       python3 tools/kiem_mau.py --json     (in kết quả JSON một dòng cho run_tests.gd)
       python3 tools/kiem_mau.py --chi-bang (bỏ quét asset, chỉ kiểm bảng màu)
Chỉ cần Python 3 + Pillow + numpy.
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(DIR, "sinh_hinh"))

from bang_mau import (AC_MONG_GIAM_BAO_HOA, AC_MONG_NHAN, BANG_CHU, DAN_RIENG,  # noqa: E402
                      VIEN_TINH_ANH, hex_rgb, mau_chuong)

DIR_ASSETS = os.path.join(os.path.dirname(DIR), "godot", "assets")
NGUONG = 20.0

# Luật 1 quét MỌI thư mục con của godot/assets (tile, quái, trùm, vật thể, vật phẩm, nhân vật, hộ vệ,
# đạn người chơi, ... kể cả thư mục mới thêm sau) TRỪ các thư mục không bao giờ vẽ trong sàn đấu dưới
# đạn: giao diện, tranh, cửa hàng, Thư Tịch, âm thanh, phông, hiệu ứng (bóng đổ alpha 35% không tính).
# Thư mục bị loại vẫn bị luật 3 quét (không được chứa màu dành riêng).
# Đạn địch nằm trong dan/ nhưng bị loại theo tên file.
KHONG_QUET_LOI = ("ui", "tranh", "store", "thu_tich", "am", "phong", "fx")
DAN_DICH = ("dan_dich_a.png", "dan_dich_b.png", "la_cay.png", "bao_tu.png", "lua_cao.png")
THU_MUC_TILE = ("tiles",)


def thu_muc_con() -> tuple[str, ...]:
    """Các thư mục con cấp 1 của godot/assets (sắp xếp)."""
    if not os.path.isdir(DIR_ASSETS):
        return ()
    return tuple(sorted(d for d in os.listdir(DIR_ASSETS)
                        if os.path.isdir(os.path.join(DIR_ASSETS, d)) and not d.startswith(".")))


def thu_muc_loi() -> tuple[str, ...]:
    """Thư mục luật 1 quét (= mọi thư mục con trừ KHONG_QUET_LOI)."""
    return tuple(d for d in thu_muc_con() if d not in KHONG_QUET_LOI)


THU_MUC_LOI = thu_muc_loi()


# ---------------------------------------------------------------------------
# sRGB → Lab (D65) và CIEDE2000 (Sharma, Wu, Dalal 2005)
# ---------------------------------------------------------------------------
def srgb_lab(rgb: np.ndarray) -> np.ndarray:
    c = np.asarray(rgb, dtype=np.float64) / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    m = np.array([[0.4124564, 0.3575761, 0.1804375],
                  [0.2126729, 0.7151522, 0.0721750],
                  [0.0193339, 0.1191920, 0.9503041]])
    xyz = c @ m.T
    xyz = xyz / np.array([0.95047, 1.0, 1.08883])
    e = 216 / 24389
    k = 24389 / 27
    f = np.where(xyz > e, np.cbrt(xyz), (k * xyz + 16) / 116)
    L = 116 * f[..., 1] - 16
    a = 500 * (f[..., 0] - f[..., 1])
    b = 200 * (f[..., 1] - f[..., 2])
    return np.stack([L, a, b], axis=-1)


def de2000(lab1: np.ndarray, lab2: np.ndarray) -> np.ndarray:
    L1, a1, b1 = lab1[..., 0], lab1[..., 1], lab1[..., 2]
    L2, a2, b2 = lab2[..., 0], lab2[..., 1], lab2[..., 2]
    C1 = np.hypot(a1, b1)
    C2 = np.hypot(a2, b2)
    Cb = (C1 + C2) / 2
    G = 0.5 * (1 - np.sqrt(Cb ** 7 / (Cb ** 7 + 25.0 ** 7)))
    a1p, a2p = (1 + G) * a1, (1 + G) * a2
    C1p, C2p = np.hypot(a1p, b1), np.hypot(a2p, b2)
    h1p = np.degrees(np.arctan2(b1, a1p)) % 360
    h2p = np.degrees(np.arctan2(b2, a2p)) % 360
    dLp = L2 - L1
    dCp = C2p - C1p
    dh = h2p - h1p
    dh = np.where(C1p * C2p == 0, 0, np.where(dh > 180, dh - 360, np.where(dh < -180, dh + 360, dh)))
    dHp = 2 * np.sqrt(C1p * C2p) * np.sin(np.radians(dh / 2))
    Lbp = (L1 + L2) / 2
    Cbp = (C1p + C2p) / 2
    hs = h1p + h2p
    hbp = np.where(C1p * C2p == 0, hs,
                   np.where(np.abs(h1p - h2p) <= 180, hs / 2,
                            np.where(hs < 360, (hs + 360) / 2, (hs - 360) / 2)))
    T = (1 - 0.17 * np.cos(np.radians(hbp - 30)) + 0.24 * np.cos(np.radians(2 * hbp))
         + 0.32 * np.cos(np.radians(3 * hbp + 6)) - 0.20 * np.cos(np.radians(4 * hbp - 63)))
    dth = 30 * np.exp(-(((hbp - 275) / 25) ** 2))
    Rc = 2 * np.sqrt(Cbp ** 7 / (Cbp ** 7 + 25.0 ** 7))
    Sl = 1 + 0.015 * (Lbp - 50) ** 2 / np.sqrt(20 + (Lbp - 50) ** 2)
    Sc = 1 + 0.045 * Cbp
    Sh = 1 + 0.015 * Cbp * T
    Rt = -np.sin(np.radians(2 * dth)) * Rc
    return np.sqrt((dLp / Sl) ** 2 + (dCp / Sc) ** 2 + (dHp / Sh) ** 2 + Rt * (dCp / Sc) * (dHp / Sh))


def de(c1, c2) -> float:
    return float(de2000(srgb_lab(np.array(c1)), srgb_lab(np.array(c2))))


def ac_mong(rgb) -> tuple[int, int, int]:
    """Mô phỏng shader ac_mong.gdshader trên CPU: giảm bão hoà 30% (pha với độ sáng Rec.709)
    rồi nhân màu #6E7FB0. Shader phải dùng đúng công thức này (ghi trong khung_hinh/README)."""
    c = np.asarray(rgb, dtype=np.float64) / 255.0
    y = float(c @ np.array([0.2126, 0.7152, 0.0722]))
    c = c * (1 - AC_MONG_GIAM_BAO_HOA) + y * AC_MONG_GIAM_BAO_HOA
    c = c * (np.array(hex_rgb(AC_MONG_NHAN)) / 255.0)
    return tuple(int(round(v * 255)) for v in np.clip(c, 0, 1))  # type: ignore[return-value]


# ---------------------------------------------------------------------------
# Quét asset
# ---------------------------------------------------------------------------
def mau_trong_thu_muc(thu_muc: tuple[str, ...], bo_qua: tuple[str, ...] = ()) -> dict[tuple, str]:
    """Mọi màu đặc (alpha ≥ 128) trong các PNG của thư mục → tên file đầu tiên chứa nó.
    Thư mục "" = chỉ các PNG nằm ngay gốc godot/assets (không đệ quy)."""
    from PIL import Image
    out: dict[tuple, str] = {}
    for tm in thu_muc:
        goc = os.path.join(DIR_ASSETS, tm)
        if not os.path.isdir(goc):
            continue
        cay = [(goc, [], sorted(os.listdir(goc)))] if tm == "" else os.walk(goc)
        for dp, _, fs in cay:
            for f in sorted(fs):
                if not f.endswith(".png") or f in bo_qua:
                    continue
                p = os.path.join(dp, f)
                a = np.array(Image.open(p).convert("RGBA"))
                px = a[a[:, :, 3] >= 128][:, :3]
                for c in {tuple(int(v) for v in x) for x in px.tolist()}:
                    out.setdefault(c, os.path.relpath(p, DIR_ASSETS))
    return out


def kiem(quet_asset: bool = True) -> dict:
    loi = {k: hex_rgb(DAN_RIENG[k]) for k in ("dan_a_loi", "dan_b_loi")}
    vien = hex_rgb(DAN_RIENG["dan_vien"])
    rieng = set(hex_rgb(v) for v in DAN_RIENG.values())

    # Tập so cho lõi
    tap_loi: dict[tuple, str] = {c: f"bảng:{k}" for k, c in [(k, hex_rgb(v)) for k, v, _ in BANG_CHU]}
    tap_loi[hex_rgb(dict((k, v) for k, v, _ in BANG_CHU)[VIEN_TINH_ANH])] = "tinh_anh"
    tap_vien: dict[tuple, str] = {c: f"chương:{k}" for k, c in mau_chuong()}
    vi_pham_rieng: list[str] = []
    if quet_asset:
        loi_tm = thu_muc_loi()
        for c, f in mau_trong_thu_muc(loi_tm, bo_qua=DAN_DICH).items():
            tap_loi.setdefault(c, f)
            if c in rieng:
                vi_pham_rieng.append(f"{f} dùng màu dành riêng #{c[0]:02X}{c[1]:02X}{c[2]:02X}")
        for c, f in mau_trong_thu_muc(THU_MUC_TILE).items():
            tap_vien.setdefault(c, f)
        # màu dành riêng không được nằm ở bất kỳ đâu khác: các thư mục luật 1 không quét + PNG ở gốc
        con_lai = tuple(d for d in thu_muc_con() if d not in loi_tm) + ("",)
        for c, f in mau_trong_thu_muc(con_lai).items():
            if c in rieng:
                vi_pham_rieng.append(f"{f} dùng màu dành riêng #{c[0]:02X}{c[1]:02X}{c[2]:02X}")

    def bang_khoang_cach(goc: tuple, tap: dict[tuple, str],
                         them_sau_am: dict[tuple, str] | None = None) -> tuple[list, list]:
        thuong = sorted(((de(goc, c), n, c) for c, n in tap.items()), key=lambda t: t[0])
        tap_am = dict(tap)
        if them_sau_am:
            for c, n in them_sau_am.items():
                tap_am.setdefault(c, n)
        sau_am = sorted(((de(goc, ac_mong(c)), n, c) for c, n in tap_am.items()), key=lambda t: t[0])
        return thuong, sau_am

    ket_qua: dict = {"nguong": NGUONG, "muc": [], "dat": True}

    def ghi(ten: str, thuong: list, sau_am: list) -> None:
        dat = thuong[0][0] >= NGUONG and sau_am[0][0] >= NGUONG
        ket_qua["muc"].append({
            "ten": ten, "dat": dat,
            "gan_nhat": [[round(d, 1), n, "#%02X%02X%02X" % c] for d, n, c in thuong[:3]],
            "sau_ac_mong_min": [round(sau_am[0][0], 1), sau_am[0][1]],
            "truot": [[round(d, 1), n, "#%02X%02X%02X" % c] for d, n, c in thuong + sau_am if d < NGUONG][:10],
        })
        if not dat:
            ket_qua["dat"] = False

    for k, c in loi.items():
        ghi(k, *bang_khoang_cach(c, tap_loi))
    d_ab = de(loi["dan_a_loi"], loi["dan_b_loi"])
    ket_qua["loi_a_loi_b"] = round(d_ab, 1)
    if d_ab < NGUONG:
        ket_qua["dat"] = False
    # Sau Ác Mộng: so viền với cả 32 màu bảng chủ (chặt hơn luật, đúng cách tính trong 06 §2 → 36,0)
    ghi("dan_vien", *bang_khoang_cach(vien, tap_vien,
                                      {hex_rgb(v): f"bảng:{k}" for k, v, _ in BANG_CHU}))
    ta = hex_rgb(dict((k, v) for k, v, _ in BANG_CHU)[VIEN_TINH_ANH])
    ket_qua["tinh_anh"] = {"cach_loi_a": round(de(ta, loi["dan_a_loi"]), 1),
                           "cach_loi_b": round(de(ta, loi["dan_b_loi"]), 1)}
    ket_qua["vi_pham_mau_rieng"] = vi_pham_rieng
    if vi_pham_rieng:
        ket_qua["dat"] = False
    ket_qua["so_mau_quet"] = {"loi": len(tap_loi), "vien": len(tap_vien)}
    ket_qua["thu_muc_loi"] = list(thu_muc_loi()) if quet_asset else []
    return ket_qua


def main() -> int:
    quet = "--chi-bang" not in sys.argv
    kq = kiem(quet)
    if "--json" in sys.argv:
        print(json.dumps(kq, ensure_ascii=False))
        return 0 if kq["dat"] else 1
    print(f"KIỂM MÀU ĐẠN (CIEDE2000, ngưỡng {NGUONG}) — quét asset: {'có' if quet else 'không'}"
          f" ({kq['so_mau_quet']['loi']} màu cho lõi, {kq['so_mau_quet']['vien']} màu cho viền)")
    for m in kq["muc"]:
        gan = " · ".join(f"{n} {d}" for d, n, _ in m["gan_nhat"])
        print(f"  {'✓' if m['dat'] else '✗'} {m['ten']:10s} gần nhất: {gan} | sau Ác Mộng ≥ {m['sau_ac_mong_min'][0]}"
              f" ({m['sau_ac_mong_min'][1]})")
        for d, n, h in m["truot"]:
            print(f"      TRƯỢT: {n} {h} = {d}")
    print(f"  {'✓' if kq['loi_a_loi_b'] >= NGUONG else '✗'} lõi A – lõi B = {kq['loi_a_loi_b']}")
    print(f"  · viền Tinh Anh cách lõi B {kq['tinh_anh']['cach_loi_b']}, lõi A {kq['tinh_anh']['cach_loi_a']}")
    for v in kq["vi_pham_mau_rieng"]:
        print(f"  ✗ {v}")
    print("ĐẠT" if kq["dat"] else "KHÔNG ĐẠT")
    return 0 if kq["dat"] else 1


if __name__ == "__main__":
    sys.exit(main())
