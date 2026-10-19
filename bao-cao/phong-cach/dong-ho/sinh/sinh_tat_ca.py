# -*- coding: utf-8 -*-
"""Sinh lại TOÀN BỘ ảnh hướng Đông Hồ từ code (tất định, không ảnh nguồn nào).
Chạy:  python3 sinh_tat_ca.py      (~1 phút trên MacBook; cần Pillow, numpy, scipy + phông Be Vietnam Pro của dự án)"""
from __future__ import annotations

import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image  # noqa

import kiem_mau_dh
import mockup_tran
import mockup_the
import mockup_trum
import bang_nhan_vat

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def main():
    if kiem_mau_dh.main() != 0:
        print("Bảng màu trượt kiểm đạn — dừng.")
        return 1
    t0 = time.time()
    anh = {}
    for ten, mod in (("mockup_tran", mockup_tran), ("mockup_the", mockup_the), ("mockup_trum", mockup_trum),
                     ("bang_nhan_vat", bang_nhan_vat)):
        p = os.path.join(OUT, ten + ".png")
        anh[ten] = mod.ve(p)
        print(f"{p}  ({time.time() - t0:.1f}s)")
    # tờ xem 33% (như nhìn trên điện thoại / ảnh store thu nhỏ)
    nho = [anh[k].resize((356, 634), Image.LANCZOS) for k in ("mockup_tran", "mockup_the", "mockup_trum")]
    to = Image.new("RGB", (356 * 3 + 40, 634 + 20), (40, 34, 28))
    for i, im in enumerate(nho):
        to.paste(im, (10 + i * 366, 10))
    p = os.path.join(OUT, "xem_33.png")
    to.save(p, optimize=True)
    print(p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
