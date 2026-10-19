"""Bảng màu hướng Khắc gỗ & Mực. Ba màu nhấn cho thế giới + hai màu mã hoá Ngũ hành chỉ dùng ở giao diện
+ hai màu dành riêng cho đạn địch (không dùng ở đâu khác)."""

# nền và mực
GIAY = "#EEE3C8"        # giấy dó quét điệp
GIAY_TOI = "#D9C9A3"    # giấy ố (bóng nhẹ, vùng xa)
TRANG = "#FAF4E4"       # trắng điệp (điểm sáng, nét đục lộ nền sáng)
MUC = "#1C1814"         # mực than lá tre

# ba màu nhấn của thế giới
CHAM = "#24506A"        # xanh chàm (nước, áo, Long Khí)
SON = "#BE3A26"         # đỏ son (nguy hiểm, máu, mắt yêu quái)
NGHE = "#E7A321"        # vàng nghệ (ánh sáng, đồng, đòn người chơi)

# pha loãng (cùng sắc, in mỏng) - không phải màu mới
CHAM_NHAT = "#7FA3AD"
CHAM_SANG = "#5F98A8"   # thân rồng nước (chàm in một lượt, nổi trên nước chàm đậm)
NGHE_NHAT = "#F0D9A0"
SON_NHAT = "#E3A08A"

# chỉ dùng mã hoá Ngũ hành trên giao diện
LUC = "#5E8B3A"         # Mộc
BAC = "#9B988F"         # Kim
THO = "#A9782F"         # Thổ (đồng xỉn = nghệ in đậm)

# dành riêng cho đạn địch (giữ nguyên luật 06 §2)
DAN_A = "#FF3C8E"
DAN_B = "#B8FF2E"
DAN_VIEN = "#FFE3F0"

HANH = {
    "kim": BAC, "thuy": CHAM, "moc": LUC, "hoa": SON, "tho": THO, "tr": GIAY_TOI,
}

# biến thể chương: (giấy, màu nước/nền phụ, màu nhấn chương)
CHUONG = {
    1: dict(giay=GIAY, nen="#24506A", nhan=NGHE, ten="Biển Ngư Tinh"),
    2: dict(giay="#D7CDB8", nen="#2B2540", nhan=SON, ten="Đầm cáo Hồ Tinh"),
    3: dict(giay="#E4E0C2", nen="#2F4A2A", nhan=NGHE, ten="Rừng thiêng Mộc Tinh"),
}
