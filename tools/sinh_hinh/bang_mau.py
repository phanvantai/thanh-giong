#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Bảng màu chủ 32 màu + màu đạn dành riêng (docs/06 §2).

Mọi script sinh hình lấy màu ở đây. Tên màu là tiếng Việt không dấu.
Chạy trực tiếp: xuất godot/assets/bang_mau.png (32 × 1, đúng thứ tự BANG_CHU).
"""
from __future__ import annotations

# ---------------------------------------------------------------------------
# 32 màu bảng chủ, theo đúng thứ tự trong 06 §2 (thứ tự này là thứ tự pixel
# trong bang_mau.png — đừng đổi chỗ, chỉ thêm ở cuối nếu tài liệu đổi).
# ---------------------------------------------------------------------------
BANG_CHU: list[tuple[str, str, str]] = [
    # (id, hex, nhóm)
    ("giay_diep", "#EFE6CF", "dong_ho"),
    ("den_than", "#1E1A16", "dong_ho"),
    ("do_son", "#B23A2A", "dong_ho"),
    ("vang_hoa_hoe", "#E0A93A", "dong_ho"),
    ("xanh_cham", "#3F6E6A", "dong_ho"),
    ("dong_toi", "#4A3524", "dong"),
    ("dong_xin", "#8C6A3F", "dong"),
    ("dong_sang", "#C9A25A", "dong"),
    ("dong_bong", "#F0D58C", "dong"),
    ("gi_dong", "#4E8C7E", "dong"),
    ("trang_nga", "#F7F3EA", "trung_tinh"),
    ("xam_sang", "#A9A39A", "trung_tinh"),
    ("xam_toi", "#5B5650", "trung_tinh"),
    ("da_nguoi", "#D9A27A", "trung_tinh"),
    ("bien_sau", "#12395B", "chuong_1"),
    ("bien", "#1F6F8B", "chuong_1"),
    ("ngoc", "#3FB5A8", "chuong_1"),
    ("bot", "#CDEFE7", "chuong_1"),
    ("cat", "#E3C98F", "chuong_1"),
    ("san_ho", "#D97A63", "chuong_1"),
    ("dem", "#1B1530", "chuong_2"),
    ("tim_than", "#3A2A5C", "chuong_2"),
    ("tim", "#6B4C8F", "chuong_2"),
    ("suong", "#9C93B8", "chuong_2"),
    ("lua_cao", "#D8642E", "chuong_2"),
    ("ma_troi", "#7CF2C8", "chuong_2"),
    ("reu_toi", "#1F3B24", "chuong_3"),
    ("reu", "#3E6B35", "chuong_3"),
    ("la", "#7FA645", "chuong_3"),
    ("go", "#6B4A2E", "chuong_3"),
    ("nhua_cay", "#9E3B2A", "chuong_3"),
    ("nam", "#E8C547", "chuong_3"),
]

# Màu dành riêng cho đạn địch — KHÔNG dùng ở bất kỳ đâu khác (06 §2).
DAN_RIENG: dict[str, str] = {
    "dan_a_loi": "#FF3C8E",   # hồng tươi — đạn thường
    "dan_b_loi": "#B8FF2E",   # xanh chanh — lửa cáo, lá, bào tử, đạn nổ
    "dan_vien": "#FFE3F0",    # hồng ngà — viền sáng 1 px, dùng chung A và B
}

# Màu phụ: sắc độ bậc tối/sáng phái sinh khi bảng chủ thiếu một bậc
# (06 §1: 3 bậc sáng mỗi mảng). Không xuất vào bang_mau.png nhưng mọi pixel
# dùng chúng đều bị tools/kiem_mau.py quét (quét pixel thật của asset).
MAU_PHU: dict[str, str] = {
    "da_toi": "#B07656",      # bóng da người
    "cat_toi": "#CDB07A",     # bóng cát (gợn, hạt)
    "cat_sang": "#EDD9A8",    # sáng cát (đỉnh gợn)
    "da_tang": "#3A3632",     # mặt đứng tảng đá (bóng)
    "tom_sang": "#EBA488",    # bậc sáng vỏ tôm
}

# Viền 1 px quanh nhân vật/quái/đạn ta: màu tối nhất của bảng (không #000).
VIEN = "den_than"
# Viền shader Tinh Anh (06 §2): vàng hoa hòe.
VIEN_TINH_ANH = "vang_hoa_hoe"
# Shader Ác Mộng: giảm bão hòa 30% rồi nhân màu này.
AC_MONG_NHAN = "#6E7FB0"
AC_MONG_GIAM_BAO_HOA = 0.30

NHOM_CHUONG = ("chuong_1", "chuong_2", "chuong_3")


def hex_rgb(h: str) -> tuple[int, int, int]:
    """'#RRGGBB' -> (r, g, b)."""
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


_TAT_CA: dict[str, str] = {k: v for k, v, _ in BANG_CHU}
_TAT_CA.update(DAN_RIENG)
_TAT_CA.update(MAU_PHU)


def M(ten: str, alpha: int = 255) -> tuple[int, int, int, int]:
    """Màu RGBA theo tên (bảng chủ, màu phụ hoặc màu đạn)."""
    if ten not in _TAT_CA:
        raise KeyError(f"không có màu '{ten}' trong bang_mau.py")
    r, g, b = hex_rgb(_TAT_CA[ten])
    return (r, g, b, alpha)


def ten_mau() -> list[str]:
    return list(_TAT_CA.keys())


def mau_bang_chu() -> list[tuple[str, tuple[int, int, int]]]:
    return [(k, hex_rgb(v)) for k, v, _ in BANG_CHU]


def mau_nhom(nhom: str) -> list[tuple[str, tuple[int, int, int]]]:
    return [(k, hex_rgb(v)) for k, v, g in BANG_CHU if g == nhom]


def mau_chuong() -> list[tuple[str, tuple[int, int, int]]]:
    """18 màu nhóm chương (dùng cho luật kiểm viền sáng)."""
    return [(k, hex_rgb(v)) for k, v, g in BANG_CHU if g in NHOM_CHUONG]


def xuat_png() -> str:
    """Xuất godot/assets/bang_mau.png 32 × 1."""
    from PIL import Image
    import chung
    img = Image.new("RGBA", (len(BANG_CHU), 1))
    for i, (_, hx, _) in enumerate(BANG_CHU):
        img.putpixel((i, 0), hex_rgb(hx) + (255,))
    return chung.luu_pil(img, "bang_mau.png")


if __name__ == "__main__":
    assert len(BANG_CHU) == 32, len(BANG_CHU)
    print(xuat_png())
