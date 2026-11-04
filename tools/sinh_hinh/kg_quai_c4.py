#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Quái chương 4 — Phong Châu (1.1 "Bọc trăm trứng", docs/10 §6) → assets/quai/<id>.png + mục khung_hinh.json.

**BẢN TẠM** (chưa có bộ vẽ khắc gỗ riêng cho chương 4): mỗi tờ là tờ quái có sẵn cùng kiểu hình bóng / cùng khung logic, **nhuộm lại**
theo bảng nhuộm c4 (`NHUOM_C4` dưới): chỉ xoay sắc độ (hue) + chỉnh bão hòa các pixel có màu (son, nghệ, chàm...), giữ nguyên mực và giấy
(06 §0.1: tô đen vẫn nhận ra). Mục khung_hinh.json chép từ tờ nguồn (khung_px, tam_px, hoạt cảnh), `khung`/`tam`/`neo_ban` logic khớp
assets/data/quai.json. View (`WorldView._info_for`) tìm `quai/<id>.png` (không tiền tố chương) — không cần ánh xạ.
Khi luồng mỹ thuật vẽ bản thật: thay hàm `sinh()` bằng bộ vẽ như kg_quai_c3.py, giữ đúng tên tờ.

  ran_suoi       ← c1_ca_kiem   (thân dài 24 × 12, húc)            xanh rêu sẫm
  dia_trau       ← c1_oc_muon_hon (16 × 16, tách đôi khi chết)    nâu bùn
  dia_con        ← c1_oc_con    (10 × 10)                          nâu bùn nhạt
  cua_suoi       ← c1_cua_da    (20 × 16, càng hai bên)            xanh chàm suối
  ca_tre_gai     ← c1_tom_binh  (16 × 16, bắn tỏa từ thân)        nâu vàng đất sẫm
  chuon_chuon_ot ← c3_ong_vo_ve (10 × 10, bầy lượn vòng)          đỏ ớt (giữ son, tăng bão hòa)

Chạy: python3 tools/sinh_hinh/kg_quai_c4.py  (rồi GODOT --headless --path . --import)
"""
from __future__ import annotations

import copy
import json
import os
import sys

import numpy as np
from PIL import Image

import chung
import kg_khung as KK

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # tools/kiem_mau.py (KK.giu_cach_dan)

## Bảng nhuộm chương 4 (docs/10 §4 #14 "nhuộm màu bảng c4"): Phong Châu trung du, bến nước — rêu, bùn, chàm suối, đất đỏ, ớt.
## Mỗi mục: (xoay hue độ, nhân bão hòa, nhân sáng). Dùng chung cho kg_trum_c4.py. Nhuộm nền lúc chạy: chuong.json › chương 4 › nhuom.
NHUOM_C4: dict[str, tuple[float, float, float]] = {
    "reu": (95.0, 0.85, 0.85),
    "bun": (22.0, 0.70, 0.80),
    "bun_nhat": (25.0, 0.60, 0.95),
    "cham_suoi": (175.0, 0.80, 0.90),
    "vang_dat": (28.0, 0.80, 0.62),   # sẫm: vàng sáng quá gần lõi đạn địch (kiem_mau.py dan_a / dan_b)
    "ot": (0.0, 1.20, 1.0),
    "giao": (160.0, 0.75, 0.80),
    "ngac": (70.0, 0.55, 0.75),
}

QUAI_C4 = [
    # (id, tờ nguồn, nhuộm, khóa logic ghi đè)
    ("ran_suoi", "quai/c1_ca_kiem.png", "reu", {}),
    ("dia_trau", "quai/c1_oc_muon_hon.png", "bun", {}),
    ("dia_con", "quai/c1_oc_con.png", "bun_nhat", {}),
    ("cua_suoi", "quai/c1_cua_da.png", "cham_suoi", {}),
    ("ca_tre_gai", "quai/c1_tom_binh.png", "vang_dat", {"neo_ban": [8, 8]}),
    ("chuon_chuon_ot", "quai/c3_ong_vo_ve.png", "ot", {}),
]


def nhuom(a: np.ndarray, kieu: str) -> np.ndarray:
    """Xoay hue / chỉnh bão hòa các pixel có màu (S > 0,18); mực (tối) và giấy (nhạt, ít màu) giữ nguyên. RGBA uint8 → RGBA uint8."""
    dh, ks, kv = NHUOM_C4[kieu]
    rgb = a[..., :3].astype(np.float32) / 255.0
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0.0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.zeros_like(mx)
    m = d > 1e-6
    rr = m & (mx == r)
    gg = m & (mx == g) & ~rr
    bb = m & ~rr & ~gg
    h[rr] = ((g - b)[rr] / d[rr]) % 6.0
    h[gg] = (b - r)[gg] / d[gg] + 2.0
    h[bb] = (r - g)[bb] / d[bb] + 4.0
    h = h * 60.0
    mau = (s > 0.18) & (mx > 0.12)
    h2 = np.where(mau, (h + dh) % 360.0, h)
    s2 = np.where(mau, np.clip(s * ks, 0.0, 1.0), s)
    v2 = np.where(mau, np.clip(mx * kv, 0.0, 1.0), mx)
    c = v2 * s2
    x = c * (1.0 - np.abs((h2 / 60.0) % 2.0 - 1.0))
    z = np.zeros_like(c)
    k = (h2 // 60.0).astype(np.int32) % 6
    out = np.zeros_like(rgb)
    for i, (p, q, w) in enumerate(((c, x, z), (x, c, z), (z, c, x), (z, x, c), (x, z, c), (c, z, x))):
        sel = k == i
        out[..., 0][sel] = p[sel]
        out[..., 1][sel] = q[sel]
        out[..., 2][sel] = w[sel]
    out += (v2 - c)[..., None]
    res = a.copy()
    res[..., :3] = np.where(mau[..., None], np.clip(out * 255.0 + 0.5, 0, 255), a[..., :3]).astype(np.uint8)
    return res


def _hex(c: tuple[float, float, float]) -> str:
    return "#%02X%02X%02X" % tuple(int(round(v)) for v in c)


def doc_khung() -> dict:
    with open(chung.FILE_KHUNG, encoding="utf-8") as f:
        return json.load(f)


def sinh() -> list:
    khung = doc_khung()
    out = []
    for ten, nguon, kieu, them in QUAI_C4:
        a = np.asarray(Image.open(os.path.join(chung.DIR_ASSETS, nguon)).convert("RGBA")).copy()
        rel = f"quai/{ten}.png"
        b = nhuom(a, kieu)
        KK.giu_cach_dan(b, ac_mong=True)   # 06 §2: mép pha không sát lõi đạn địch, cả sau Ác Mộng (như kg_quai_c3)
        chung.luu(b, rel)
        info = copy.deepcopy(khung[nguon])
        info.update(them)
        lt = info["tam"]
        if "neo_ban" in them:
            nb = them["neo_ban"]
            info["neo_ban_px"] = [info["tam_px"][0] + int((nb[0] - lt[0]) * 4), info["tam_px"][1] + int((nb[1] - lt[1]) * 4)]
        hexes = []
        for hx in info.get("mau_hat_hex", []):
            px = np.array([[[int(hx[1:3], 16), int(hx[3:5], 16), int(hx[5:7], 16), 255]]], np.uint8)
            hexes.append(_hex(tuple(nhuom(px, kieu)[0, 0, :3].astype(float))))
        info["mau_hat_hex"] = hexes
        info["ghi_chu"] = (f"BẢN TẠM chương 4 (docs/10 §6): tờ {nguon} nhuộm '{kieu}' (tools/sinh_hinh/kg_quai_c4.py › NHUOM_C4) — cùng khung, "
                           "cùng hoạt cảnh; chờ bộ vẽ khắc gỗ riêng. " + str(info.get("ghi_chu", "")))
        info["nhuom_tam"] = {"nguon": nguon, "kieu": kieu}
        chung.dang_ky(rel, **info)
        out.append((rel, None, 1))
    return out


if __name__ == "__main__":
    sinh()
    chung.ghi_khung_json()
