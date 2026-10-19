"""Sinh lại toàn bộ ảnh của hướng Khắc gỗ & Mực (seed cố định → ra đúng ảnh cũ).
Chạy: python3 bao-cao/phong-cach/khac-go-muc/sinh/sinh_tat_ca.py   (Python 3 + Pillow + numpy + scipy, ~20 s)"""
import os
import sys
import time

D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
OUT = os.path.join(D, "..")
os.makedirs(os.path.join(OUT, "xem_nho"), exist_ok=True)

import mockup_tran, mockup_the, mockup_trum, bang_nhan_vat, kiem_mau_khac_go  # noqa: E402

t = time.time()
for ten, f in (("mockup_tran", mockup_tran.mockup), ("mockup_the", mockup_the.mockup), ("mockup_trum", mockup_trum.mockup)):
    im = f(os.path.join(OUT, ten + ".png"))
    im.resize((360, 640), 1).save(os.path.join(OUT, "xem_nho", ten + "_33.png"))
    print(ten, f"{time.time() - t:.1f}s")
mockup_the.bang_bieu_tuong(os.path.join(OUT, "bang_bieu_tuong.png"))
im = bang_nhan_vat.ve()
im.resize((im.width // 3, im.height // 3), 1).save(os.path.join(OUT, "xem_nho", "bang_nhan_vat_33.png"))
print("xong", f"{time.time() - t:.1f}s")
kiem_mau_khac_go.main()
