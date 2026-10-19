#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Kiểm khoảng cách màu (CIEDE2000, dùng lại tools/kiem_mau.py) giữa lõi đạn địch và mọi màu của bảng sơn mài,
cộng thêm các pixel thật của nền cảnh mockup_tran.png (cát, nước, đá). Luật 06 §2: lõi ≥ 20 với mọi màu khác."""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.abspath(os.path.join(HERE, '..', '..', '..', '..', 'tools')))
from sm_core import P, HANH, BAC, OUT  # noqa: E402
import kiem_mau as K  # noqa: E402


def to255(c):
    return tuple(int(round(float(v) * 255)) for v in c)


def main():
    rieng = {'danA', 'danA_vien', 'danB'}
    bang = {k: to255(v) for k, v in P.items() if k not in rieng and k != 'trang'}
    for h, d in HANH.items():
        for kk in ('nen', 'sang', 'vien'):
            bang[f'hanh_{h}_{kk}'] = to255(d[kk])
    for b, d in BAC.items():
        bang[f'bac_{b}'] = to255(d['c'])
    # pixel nền thật (lấy mẫu vùng không có nhân vật/đạn: viền trái/phải và cát giữa phòng)
    path = os.path.join(OUT, 'mockup_tran.png')
    if os.path.exists(path):
        im = np.asarray(Image.open(path).convert('RGB'))
        rng = np.random.default_rng(0)
        for name, (x0, y0, x1, y1) in {'nuoc': (0, 260, 140, 560), 'bien_duoi': (300, 1880, 900, 1920), 'cat': (650, 380, 950, 700), 'da': (980, 300, 1080, 1800),
                                       'cat_duoi': (150, 1700, 450, 1820)}.items():
            ys = rng.integers(y0, y1, 400); xs = rng.integers(x0, x1, 400)
            for i, (y, x) in enumerate(zip(ys, xs)):
                bang[f'px_{name}_{i}'] = tuple(int(v) for v in im[y, x])
    print(f'{len(bang)} màu đối chiếu')
    ok = True
    for core in ('danA', 'danB'):
        c = to255(P[core])
        ds = sorted((K.de(c, v), k) for k, v in bang.items())
        print(f'{core} #{"%02X%02X%02X" % c}: gần nhất ' + ' · '.join(f'{k} {d:.1f}' for d, k in ds[:3]))
        ok &= ds[0][0] >= 20
    print('Lõi A–B', round(K.de(to255(P['danA']), to255(P['danB'])), 1))
    print('ĐẠT' if ok else 'KHÔNG ĐẠT')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
