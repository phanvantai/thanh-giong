#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Ngân sách texture theo thư mục (07 §10: APK ≤ 80 MB, bộ nhớ ≤ 250 MB trên Pixel 3) — luồng D, chỉ đọc, không cần máy.

Đọc mọi `godot/assets/**/*.png.import`, lấy tệp `.ctex` mà ĐIỆN THOẠI dùng (`path.etc2` / `path.astc` nếu nén VRAM, không thì `path`
lossless) trong `godot/.godot/imported/`, rồi cộng theo thư mục cấp 1 (nen_phong, trum, fx, ui, ...):
  dia_mb   = cỡ tệp .ctex (≈ phần texture trong APK trước khi zip nén thêm; VRAM khối nén gần như không nén thêm được)
  vram_mb  = bộ nhớ GPU khi nạp: VRAM khối = phần dữ liệu ctex (kể mip); lossless = rộng × cao × 4 (× 4/3 nếu có mip)
  ram_mb   = như vram_mb với ảnh lossless (Godot giải PNG/WebP về RGBA lúc nạp; bản CPU bị bỏ sau khi tải lên GPU — trừ view gọi get_image)
Nền phòng chỉ nạp MỘT phòng mỗi lúc (world_view) → cột `vram_1_phong_mb` cho nen_phong = trung bình một phòng.
Chạy: python3 tools/sinh_hinh/ngan_sach_tex.py [--json]
"""
from __future__ import annotations

import json
import os
import re
import struct
import sys

DIR = os.path.dirname(os.path.abspath(__file__))
GODOT = os.path.join(os.path.dirname(os.path.dirname(DIR)), "godot")
ASSETS = os.path.join(GODOT, "assets")

# Ngân sách đề xuất (MB, VRAM lúc chạy / đĩa) — README "Ngân sách texture"; texture nạp cùng lúc ≤ ~60 MB VRAM để PSS 250 còn chỗ cho
# phần cố định. nen_phong: VRAM tính cho MỘT phòng (chỉ phòng hiện tại được nạp), đĩa tính cả thư mục.
NGAN_SACH = {"nen_phong": (16, 30), "trum": (12, 8), "fx": (14, 12), "ui": (24, 30), "nhan_vat": (8, 6), "quai": (6, 4),
             "vat_the": (6, 4), "dan": (4, 3), "ho_ve": (2, 2), "vat_pham": (1, 1)}


def _ctex_dien_thoai(imp: str) -> str | None:
    for k in ("etc2", "astc"):
        m = re.search(rf'path\.{k}="res://([^"]+)"', imp)
        if m:
            return m.group(1)
    m = re.search(r'^path="res://([^"]+\.ctex)"', imp, re.M)
    return m.group(1) if m else None


def _doc_ctex(p: str) -> dict:
    with open(p, "rb") as f:
        h = f.read(52)
    if len(h) < 52 or h[:4] != b"GST2":
        return {}
    w, hh = struct.unpack_from("<II", h, 8)
    kieu = struct.unpack_from("<I", h, 36)[0]
    mip = struct.unpack_from("<I", h, 44)[0]
    return {"w": w, "h": hh, "kieu": kieu, "mip": mip, "dia": os.path.getsize(p)}


def do() -> dict:
    tm: dict[str, dict] = {}
    for dp, _, fs in os.walk(ASSETS):
        for f in fs:
            if not f.endswith(".png.import"):
                continue
            rel = os.path.relpath(os.path.join(dp, f), ASSETS)[:-len(".import")]
            goc = rel.split(os.sep, 1)[0] if os.sep in rel else "(gốc)"
            imp = open(os.path.join(dp, f), encoding="utf-8").read()
            c = _ctex_dien_thoai(imp)
            if not c or not os.path.exists(os.path.join(GODOT, c)):
                continue
            t = _doc_ctex(os.path.join(GODOT, c))
            if not t:
                continue
            if t["kieu"] == 0:          # khối VRAM thô
                vram = t["dia"] - 52
            else:                       # PNG / WebP lossless → RGBA khi nạp
                vram = t["w"] * t["h"] * 4 * (4 / 3 if t["mip"] else 1)
            d = tm.setdefault(goc, {"so_tep": 0, "dia": 0, "vram": 0, "vram_tep": []})
            d["so_tep"] += 1
            d["dia"] += t["dia"]
            d["vram"] += vram
            d["vram_tep"].append((vram, rel))
    kq = {}
    for goc, d in sorted(tm.items(), key=lambda kv: -kv[1]["vram"]):
        e = {"so_tep": d["so_tep"], "dia_mb": round(d["dia"] / 1e6, 1), "vram_mb": round(d["vram"] / 1e6, 1),
             "lon_nhat": [[round(v / 1e6, 1), r] for v, r in sorted(d["vram_tep"], reverse=True)[:3]]}
        if goc == "nen_phong":
            phong = {r.split(os.sep)[1] for _, r in d["vram_tep"]}
            e["vram_1_phong_mb"] = round(d["vram"] / 1e6 / max(1, len(phong)), 1)
        if goc in NGAN_SACH:
            e["ngan_sach_vram_mb"], e["ngan_sach_dia_mb"] = NGAN_SACH[goc]
        kq[goc] = e
    return kq


def main() -> int:
    kq = do()
    if "--json" in sys.argv:
        print(json.dumps(kq, ensure_ascii=False))
        return 0
    tong_d = sum(e["dia_mb"] for e in kq.values())
    print(f"{'thư mục':12s} {'tệp':>4s} {'đĩa MB':>7s} {'VRAM MB':>8s}  ngân sách VRAM/đĩa   lớn nhất")
    for goc, e in kq.items():
        ns = f"{e.get('ngan_sach_vram_mb', '-')}/{e.get('ngan_sach_dia_mb', '-')}"
        if "ngan_sach_vram_mb" in e:
            v = e.get("vram_1_phong_mb", e["vram_mb"])
            ns += (" VƯỢT" if v > e["ngan_sach_vram_mb"] or e["dia_mb"] > e["ngan_sach_dia_mb"] else " đạt")
        vr = f"{e['vram_mb']}" + (f" (1 phòng {e['vram_1_phong_mb']})" if "vram_1_phong_mb" in e else "")
        print(f"{goc:12s} {e['so_tep']:4d} {e['dia_mb']:7.1f} {vr:>8s}  {ns:>10s}   " + ", ".join(f"{r} {v}" for v, r in e["lon_nhat"][:2]))
    print(f"tổng đĩa (texture, trước zip) {tong_d:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
