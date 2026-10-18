#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Sinh lại TOÀN BỘ hình (07 §13.4: đổi script sinh → chạy lại tat_ca.py, commit cả kết quả).

    python3 tools/sinh_hinh/tat_ca.py           # sinh mọi asset + tờ tổng hợp + kiểm màu
    python3 tools/sinh_hinh/tat_ca.py --nhanh   # bỏ kiểm màu

Đầu ra: godot/assets/... , godot/assets/khung_hinh.json, tools/out/tong_hop.png (tờ tổng hợp chung)
và tools/out/tong_hop_<nhóm>.png. Tất định: chạy lại ra đúng file cũ.
"""
from __future__ import annotations

import os
import subprocess
import sys

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import bang_mau  # noqa: E402
import chung  # noqa: E402
import dan  # noqa: E402
import fx  # noqa: E402
import hoa_van  # noqa: E402
import nhan_vat  # noqa: E402
import quai  # noqa: E402
import tiles  # noqa: E402
import tranh  # noqa: E402
import ui  # noqa: E402


def main() -> int:
    # xoá mục cũ của khung_hinh.json để không giữ mục rác
    if os.path.exists(chung.FILE_KHUNG):
        os.remove(chung.FILE_KHUNG)
    bang_mau.xuat_png()
    nhom = [
        ("Hoa văn Đông Sơn (hoa_van.py)", hoa_van.mau_thu(), "hoa_van"),
        ("Nhân vật (nhan_vat.py)", nhan_vat.sinh(), "nhan_vat"),
        ("Quái (quai.py)", quai.sinh(), "quai"),
        ("Đạn (dan.py)", dan.sinh(), "dan"),
        ("Tile chương 1 + cửa đồng (tiles.py)", tiles.sinh(), "tiles"),
        ("Bóng đổ (fx.py)", fx.sinh(), "fx"),
        ("Giao diện (ui.py)", ui.sinh(), "ui"),
        ("Tranh truyện (tranh.py)", tranh.sinh(), "tranh"),
    ]
    chung.ghi_khung_json()
    # phông số (script riêng ở tools/)
    r = subprocess.run([sys.executable, os.path.join(chung.DIR_TOOLS, "sinh_phong_so.py")],
                       capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout, r.stderr)
        return 1
    anh = []
    for tieu_de, muc, ten in nhom:
        chung.tong_hop(ten, muc)
        anh.append(chung.anh_tong_hop(tieu_de, muc))
    # bảng màu
    bm = chung.moi(32, 1)
    for i, (_, c) in enumerate(bang_mau.mau_bang_chu()):
        bm[0, i] = c + (255,)
    anh.insert(0, chung.anh_tong_hop("Bảng màu 32 (bang_mau.png) — ×24", [("bang_mau.png", bm, 24)]))
    from PIL import Image
    p_so = os.path.join(chung.DIR_OUT, "tong_hop_phong_so.png")
    if os.path.exists(p_so):
        anh.append(Image.open(p_so).convert("RGBA"))
    p = chung.luu_out(chung.ghep_doc(anh), "tong_hop.png")
    print("tờ tổng hợp:", p)
    if "--nhanh" not in sys.argv:
        r = subprocess.run([sys.executable, os.path.join(chung.DIR_TOOLS, "kiem_mau.py")])
        return r.returncode
    return 0


if __name__ == "__main__":
    sys.exit(main())
