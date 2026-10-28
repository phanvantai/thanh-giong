#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Bảng màu Khắc gỗ & Mực HD (docs/06 §0, bao-cao/phong-cach/khac-go-muc/HUONG.md §4) — MODULE DÙNG CHUNG (luồng D, D2).

Luật bản sắc (06 §0.1): chỉ giấy, mực, ba màu nhấn (chàm, son, nghệ) + bản pha loãng của chúng, nhũ vàng, hai màu mã hoá hành
chỉ cho giao diện, và hai màu đạn địch dành riêng. Thêm màu mới → chạy lại `python3 tools/kiem_mau.py` (lõi đạn cách ≥ 20 ΔE00).

Mọi tên là tiếng Việt không dấu, viết HOA như trong mã mẫu `sinh/mau.py` (giữ đúng giá trị hex của mã mẫu).
"""
from __future__ import annotations

# ---------------------------------------------------------------- nền và mực
GIAY = "#EEE3C8"        # giấy dó quét điệp
GIAY_TOI = "#D9C9A3"    # giấy ố (cát ướt, vùng xa, phiến đá ố)
TRANG = "#FAF4E4"       # trắng điệp (điểm sáng, nét đục lộ nền sáng, răng, vòng mắt)
MUC = "#1C1814"         # mực than (mọi khối và viền; không dùng #000)

# ---------------------------------------------------------------- ba màu nhấn của thế giới
CHAM = "#24506A"        # xanh chàm: nước, áo choàng Long Quân, Long Khí, phe ta
SON = "#BE3A26"         # đỏ son: NGUY HIỂM — báo trước, mắt yêu, vây yêu, máu
NGHE = "#E7A321"        # vàng nghệ: ánh sáng, đồng, ĐÒN CỦA NGƯỜI CHƠI, bậc Thần

# pha loãng (cùng sắc, in mỏng) — không phải màu mới
CHAM_NHAT = "#7FA3AD"   # vũng nước nông
CHAM_SANG = "#5F98A8"   # thân rồng nước (chàm in một lượt, nổi trên nước chàm đậm)
NGHE_NHAT = "#F0D9A0"   # cát, vỏ ốc, bụng rồng
SON_NHAT = "#E3A08A"    # nét phụ hiếm (không dùng diện rộng)

# ---------------------------------------------------------------- màu nhấn chương 2 (06 §2 nhóm "Chương 2 Long Biên")
# Lửa cáo TRANG TRÍ (không phải đạn): chóp đuôi Hồ Ly / Cáo Ba Đuôi bản thật, đuôi lửa sau lưng Hồ Tinh hóa người (03 §4.3:
# "3 lưỡi lửa màu lửa cáo, viền trắng ngà 1 px"). Cách lõi A 30,9 / lõi B 60,1 ΔE00 (sau Ác Mộng 38,3 / 72,7) — ngoài vùng cấm 20.
# Đạn lửa cáo vẫn là lõi chanh DAN_B (06 §2), không bao giờ màu này.
LUA_CAO = "#D8642E"

# ---------------------------------------------------------------- nhũ vàng (06 §0.2)
# In kim nhũ kiểu tranh Tết: bản nhũ có lấp lánh nhẹ, KHÔNG quầng. Chỉ cho Hóa Rồng, nổ kỹ năng bậc Thần, Song Kỹ, miệng lò trùm,
# vành thẻ Thần; ≤ 5% diện tích màn ở mọi khung hình (luồng hiển thị giữ trần này; hình của D tự giới hạn diện tích nhũ).
NHU = "#C8A251"         # nhũ vàng nền (kim loại xỉn hơn nghệ)
NHU_SANG = "#F4E2A4"    # hạt lấp lánh của bản nhũ

# ---------------------------------------------------------------- chỉ mã hoá Ngũ hành trên giao diện
LUC = "#5E8B3A"         # Mộc
BAC = "#9B988F"         # Kim
THO = "#A9782F"         # Thổ (đồng xỉn = nghệ in đậm)

# ---------------------------------------------------------------- dành riêng cho đạn địch (06 §2, không dùng ở đâu khác)
DAN_A = "#FF3C8E"       # lõi hồng — đạn thường
DAN_B = "#B8FF2E"       # lõi chanh — lửa, lá, bào tử, đạn nổ
DAN_VIEN = "#FFE3F0"    # quầng điệp hồng ngà (vòng giữa của đĩa 3 vòng)

HANH = {"kim": BAC, "thuy": CHAM, "moc": LUC, "hoa": SON, "tho": THO, "tr": GIAY_TOI}

# Biến thể chương (HUONG §4): đổi giấy + bản nền, mực và ba màu nhấn giữ nguyên.
CHUONG = {
    1: dict(giay=GIAY, nen=CHAM, nhan=NGHE, ten="Biển Ngư Tinh"),
    2: dict(giay="#D7CDB8", nen="#2B2540", nhan=SON, ten="Đầm cáo Hồ Tinh"),
    3: dict(giay="#E4E0C2", nen="#2F4A2A", nhan=NGHE, ten="Rừng thiêng Mộc Tinh"),
}

# ---------------------------------------------------------------- bảng cho kiem_mau.py
# (id, hex, vai). Thứ tự cố định — tools/kiem_mau.py và tests đọc theo id.
BANG: list[tuple[str, str, str]] = [
    ("giay", GIAY, "nen"), ("giay_toi", GIAY_TOI, "nen"), ("trang", TRANG, "nen"), ("muc", MUC, "nen"),
    ("cham", CHAM, "nhan"), ("cham_nhat", CHAM_NHAT, "nhan"), ("cham_sang", CHAM_SANG, "nhan"),
    ("son", SON, "nhan"), ("son_nhat", SON_NHAT, "nhan"), ("lua_cao", LUA_CAO, "nhan"),
    ("nghe", NGHE, "nhan"), ("nghe_nhat", NGHE_NHAT, "nhan"),
    ("nhu", NHU, "nhu"), ("nhu_sang", NHU_SANG, "nhu"),
    ("luc", LUC, "giao_dien"), ("bac", BAC, "giao_dien"), ("tho", THO, "giao_dien"),
    ("giay_c2", CHUONG[2]["giay"], "chuong"), ("nen_c2", CHUONG[2]["nen"], "chuong"),
    ("giay_c3", CHUONG[3]["giay"], "chuong"), ("nen_c3", CHUONG[3]["nen"], "chuong"),
]
DAN_RIENG = {"dan_a_loi": DAN_A, "dan_b_loi": DAN_B, "dan_vien": DAN_VIEN}

# Màu nền sàn đấu (đạn bay trên đó) cho luật viền đạn của kiem_mau.py: giấy/cát/nước/mực của 3 chương.
NEN_SAN_DAU = ["giay", "giay_toi", "trang", "muc", "cham", "cham_nhat", "cham_sang", "nghe_nhat",
               "giay_c2", "nen_c2", "giay_c3", "nen_c3"]


def hex_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def bang_dict() -> dict[str, str]:
    return {k: v for k, v, _ in BANG}
