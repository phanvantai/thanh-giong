#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Sinh lại TOÀN BỘ hình (07 §13.4: đổi script sinh → chạy lại tat_ca.py, commit cả kết quả).

    python3 tools/sinh_hinh/tat_ca.py             # mọi nhóm + tờ xem thử + kiểm màu
    python3 tools/sinh_hinh/tat_ca.py --chi=D     # chỉ nhóm của luồng D (giữ mục khung_hinh.json của nhóm khác)
    python3 tools/sinh_hinh/tat_ca.py --chi=D2    # chỉ nhóm của luồng D2
    python3 tools/sinh_hinh/tat_ca.py --nhanh     # bỏ kiểm màu + tờ xem thử
    python3 tools/sinh_hinh/tat_ca.py --chi=D2 --kiem-tat-dinh   # + nướng lại c1_06 vào thư mục tạm, so md5 (tất định bộ nướng)

Hai danh sách: NHOM_D (luồng D: nhân vật, quái, trùm, đạn, hiệu ứng — HD Khắc gỗ, module kg_*) và NHOM_D2 (luồng D2: nền phòng,
đạo cụ, giao diện — D2 tự sửa danh sách của mình). Đầu ra: assets/..., assets/khung_hinh.json, tools/out/.
Tất định: chạy lại ra đúng file cũ.
"""
from __future__ import annotations

import importlib
import os
import subprocess
import sys
import time

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import chung  # noqa: E402

# (tên nhóm, module, hàm) — hàm trả list[(tên, ảnh RGBA, ...)]
NHOM_D = [
    ("nhan_vat", "kg_nhan_vat", "sinh"),      # Long Quân 24 khung, lao cầm tay, vòng chân
    ("trum", "kg_trum", "sinh"),              # Thuồng Luồng + rồng nước (16 hướng)
    ("quai", "kg_quai", "sinh"),              # 5 quái chương 1 + Ốc Con
    ("dan", "kg_dan", "sinh"),                # đạn địch đĩa 3 vòng, lao, sắt nung
    ("fx", "kg_fx", "sinh"),                  # trúng, mực loang, nổ (+ nhũ), Long Khí, sóng, báo trước, hộ vệ, ốc tiền...
    ("ngu_tinh", "kg_ngu_tinh", "sinh"),      # M2: Ngư Tinh 3 pha (đầu khép/hé/há, đốt chân rết, đuôi), lò rèn, Khối Sắt Nung
    ("fx_m2", "kg_fx_m2", "sinh"),            # M2: Rùa Vàng, Khiên Đất, Rung Đất, hồi máu, Rễ Trói, Mưa Bạc, Dung Nham, mảnh đồng, đòn Ngư Tinh
    ("quai_c2", "kg_quai_c2", "sinh"),        # M3: 5 quái chương 2 + bóng giả Hồ Ly
    ("trum_c2", "kg_ho_tinh", "sinh"),        # M3: Cáo Ba Đuôi, Hồ Tinh chín đuôi (thân không xoay + đốt đuôi, hóa người, đuôi lửa)
    ("riu", "kg_riu", "sinh"),                # M3: Rìu Xéo bay (8 khung xoay); tay cầm ở kg_nhan_vat, ô lớn ở kgd_man, biểu tượng ở kgd_bieu_tuong
    ("quai_c3", "kg_quai_c3", "sinh"),        # M4: 5 quái chương 3 + Mầm Gỗ (Rễ Quỷ thêm khung chui)
    ("trum_c3", "kg_trum_c3", "sinh"),        # M4: Rết Tinh (chuỗi chân bước), Mộc Tinh (thân phẳng + cành + giáp vỡ + rễ), trống đồng trên giá, dùi
    ("long_chau", "kg_long_chau", "sinh"),    # M4: Long Châu bay (4 khung xoáy); tay cầm ở kg_nhan_vat, ô lớn ở kgd_man, biểu tượng ở kgd_bieu_tuong
    ("quai_c4", "kg_quai_c4", "sinh"),        # 1.1: 6 quái chương 4 bản thật (Rắn Suối, Đỉa Trâu + Đỉa Con, Cua Suối, Cá Trê Gai, Chuồn Chuồn Ớt)
    ("trum_c4", "kg_trum_c4", "sinh"),        # 1.1: Ngạc Ngư (trùm phụ) + Giao Long (trùm) — chuỗi đốt kiểu "xoay" như Thuồng Luồng
    ("chum_muc", "kg_chum_muc", "sinh"),
    ("quai_c5", "kg_quai_c5", "sinh"),        # 1.2: 6 quái chương 5 (Lốc Lửa, Bù Nhìn Rơm + Rơm Cháy, Châu Chấu Lửa, Quạ Khói, Mối Đất)
    ("trum_c5", "kg_trum_c5", "sinh"),        # 1.2: Châu Chấu Chúa (trùm phụ) + Yêu Khói Binh (trùm) — kiểu "cao" như Cáo Ba Đuôi      # 1.1: chum mực trận Giao Long (ô T của c4_tru); Âu Cơ + lông bay ở kg_nhan_vat
]

# Luồng D2 sửa danh sách này (đang là bộ pixel M0b/M1 cũ cho tile/UI/tranh tới khi D2 thay).
NHOM_D2 = [
    ("bang_mau", "bang_mau", "xuat_png"),
    ("tiles", "tiles", "sinh"),               # tile pixel cũ: chỉ còn làm dự phòng khi sơ đồ chưa có nen_phong/<id>
    # ("vat_the", "vat_the", "sinh") — bỏ 19/10: mieu/den_da nay HD trong kgd_vat_the (review M1)
    ("tranh", "tranh", "sinh"),
    # HD Khắc gỗ (D2): ui/* và vat_the/* HD ghi đè đúng tên cũ của ui.py/ui_icon.py (bỏ hẳn ui.py khỏi danh sách)
    ("vat_the_hd", "kgd_vat_the", "sinh"),    # vò sành, vò dầu, sò, lưới, cửa trống đồng, lửa, bóng Ngư Tinh, Miếu + đèn đá (dự phòng)
    ("vat_the_c2", "kgd_vat_the_c2", "sinh"), # M3: vỏ chương 2 — thúng tre, đèn dầu đổ, lồng chim, cửa cống, bẫy kẹp, ô lau cháy
    ("bieu_tuong", "kgd_bieu_tuong", "sinh"), # M2 (luồng D sửa): đủ 40 ô (30 kỹ năng + 5 Song Kỹ + 5 Thần khí), vũ khí, ký hiệu hành, hồi máu
    ("giao_dien", "kgd_giao_dien", "sinh"),   # thẻ 3 bậc, HUD, thanh, nút, bánh xe Ngũ hành, dấu triện
    ("hud_atlas", "kgd_hud_atlas", "sinh"),   # story 007 vòng 2: atlas xà HUD (dải, thanh, biểu tượng, ốc tiền, nút, ô trắng) — sau giao_dien
    ("phong_so", "kgd_so", "main"),           # phông số MSDF có viền + LabelSettings
    ("man_meta", "kgd_man", "sinh"),          # M2: Làng, Mặt Trống 28 ô, Lò Đúc, Chợ + Ông Lão Chài, Kết quả, Hồi sinh, Chọn chương, Thư Tịch, khởi động
    ("nen_phong", "kgd_phong", "sinh"),       # nền phòng nướng sẵn mọi sơ đồ assets/data/phong (bỏ qua sơ đồ không đổi)
    ("xem_d2", "kgd_xem", "sinh_xem"),        # dựng lại ảnh so mockup tools/out/kgd_* (luôn chạy sau cùng — ảnh bằng chứng không cũ)
    ("xem_man", "kgd_xem_man", "sinh_xem"),   # M2: ảnh xem thử 10 màn meta tools/out/man_xem_* (100% + 33%)
]


def _chay(ds) -> dict:
    ket = {}
    for ten, mod, ham in ds:
        t = time.time()
        m = importlib.import_module(mod)
        ket[ten] = getattr(m, ham)()
        print(f"  {ten:10s} {mod}.{ham}  {time.time() - t:5.1f} s")
    return ket


def _giu_cach_dan(cac_to) -> None:
    """Tờ HD của D (trừ đạn địch): pixel pha mép quá gần lõi đạn theo ΔE00 thuần → in đậm về mực (kg_khung.giu_cach_dan)."""
    import numpy as np
    from PIL import Image
    import kg_khung
    for rel in sorted(cac_to):
        if "ti_le" not in chung._KHUNG.get(rel, {}) or rel.startswith("dan/dan_dich"):
            continue
        p = os.path.join(chung.DIR_ASSETS, rel)
        a = np.asarray(Image.open(p).convert("RGBA")).copy()
        n = kg_khung.giu_cach_dan(a)
        if n:
            chung.luu(a, rel)
            print(f"  giữ cách lõi đạn: {rel} {n} px")


def main() -> int:
    chi = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--chi=")), "")
    if not chi and os.path.exists(chung.FILE_KHUNG):
        os.remove(chung.FILE_KHUNG)          # sinh lại tất cả: không giữ mục rác
    truoc = set(chung._KHUNG)
    ket_d = _chay(NHOM_D) if chi in ("", "D") else {}
    if ket_d:
        _giu_cach_dan(set(chung._KHUNG) - truoc)
    if chi in ("", "D2"):
        _chay(NHOM_D2)
        r = subprocess.run([sys.executable, os.path.join(chung.DIR_TOOLS, "sinh_phong_so.py")], capture_output=True, text=True)
        if r.returncode != 0:
            print(r.stdout, r.stderr)
            return 1
        if "--kiem-tat-dinh" in sys.argv:
            import kgd_phong
            if not kgd_phong.kiem_tat_dinh():
                return 1
    chung.ghi_khung_json()
    import kg_import
    kg_import.main()                         # bật mipmap trong .import đã có của mọi tờ HD (tờ mới: --import rồi chạy lại)
    import kgd_astc8
    kgd_astc8.main([])                       # story 007 vòng 2: nen.png → ASTC 8×8 + vá khối (llq.astc8; kg_import bỏ qua các tấm này)
    import kgd_man
    kgd_man.nhap_man()                       # D2: ui/man tắt mipmap, tờ kín ETC2 RGB (sau kg_import, ghi đè riêng ui/man)
    if "--nhanh" in sys.argv:
        return 0
    if ket_d:
        import kg_xem
        for p in kg_xem.sinh(ket_d):
            print("  xem thử:", p)
    r = subprocess.run([sys.executable, os.path.join(chung.DIR_TOOLS, "kiem_mau.py")])
    return r.returncode


if __name__ == "__main__":
    sys.exit(main())
