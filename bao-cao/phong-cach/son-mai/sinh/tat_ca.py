#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Sinh lại TOÀN BỘ ảnh hướng "Sơn mài phát sáng" (≈ 4–5 phút trên Mac M-series):

    python3 bao-cao/phong-cach/son-mai/sinh/tat_ca.py

Ra: mockup_tran.png, mockup_the.png, mockup_trum.png, bang_nhan_vat.png, bang_bieu_tuong.png, xem_33.png
(ba mockup thu 33% đặt cạnh nhau — kiểm như nhìn trên điện thoại / ảnh store), rồi chạy kiểm màu đạn.
Seed cố định ⇒ chạy lại ra đúng ảnh cũ."""
from __future__ import annotations

import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from PIL import Image  # noqa: E402

import mockup_tran  # noqa: E402
import mockup_the  # noqa: E402
import mockup_trum  # noqa: E402
import bang_nhan_vat  # noqa: E402
import bang_bieu_tuong  # noqa: E402
import kiem_mau_son_mai  # noqa: E402
from sm_core import OUT  # noqa: E402


def xem_33():
    ims = [Image.open(os.path.join(OUT, n)).convert('RGB') for n in ('mockup_tran.png', 'mockup_the.png', 'mockup_trum.png')]
    ims = [im.resize((im.width * 33 // 100, im.height * 33 // 100), Image.LANCZOS) for im in ims]
    g = 16
    W = sum(i.width for i in ims) + g * (len(ims) + 1)
    H = max(i.height for i in ims) + 2 * g
    out = Image.new('RGB', (W, H), (11, 8, 7))
    x = g
    for im in ims:
        out.paste(im, (x, g))
        x += im.width + g
    out.save(os.path.join(OUT, 'xem_33.png'), optimize=True)


def main():
    t0 = time.time()
    for name, fn in (('mockup_tran', mockup_tran.main), ('mockup_the', mockup_the.main), ('mockup_trum', mockup_trum.main),
                     ('bang_nhan_vat', bang_nhan_vat.main), ('bang_bieu_tuong', bang_bieu_tuong.main), ('xem_33', xem_33)):
        t = time.time()
        fn()
        print(f'{name}: {time.time() - t:.1f} s')
    rc = kiem_mau_son_mai.main()
    print(f'tổng {time.time() - t0:.1f} s')
    return rc


if __name__ == '__main__':
    sys.exit(main())
