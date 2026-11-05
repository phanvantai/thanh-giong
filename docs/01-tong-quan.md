# 01 — Tổng quan

## 1. Ý tưởng một câu

Chơi bằng một ngón cái: **chạy để né, đứng yên là Lạc Long Quân tự phóng lao**, đánh qua 20 phòng mỗi chương, ghép kỹ năng Ngũ hành tương sinh,
rồi hạ ba yêu tinh trong truyền thuyết bằng cách lấy từ tích — ném khối sắt nung vào miệng Ngư Tinh, dâng nước phá hang Hồ Tinh (hai việc
Long Quân làm trong *Lĩnh Nam chích quái*), đánh trống đồng đuổi Mộc Tinh (trong tích, chiêng trống là trò của pháp sư thời Đinh; cảnh Long Quân
dùng trống là sáng tạo của game, doi-chieu-lncq.md §9).

Mô tả store (ngắn ≤ 80 ký tự và dài, vi + en) **đã khóa lời ở M4** (29/10/2026, luồng R): bản gốc ở `production/release/mo-ta-store.md`
(`tools/kiem_du_lieu.gd --release` quét tệp này), căn cứ ở doi-chieu-lncq.md §9.5. Bản nháp cũ ở đây đã bỏ: câu en "a dragon princess **of the sea**"
sai (mẹ Long Quân là con gái Long Vương hồ Động Đình, không phải biển).

**Không** dùng chữ "Archero" hay tên game khác ở bất kỳ đâu trong metadata, mô tả, từ khóa (vi phạm chính sách metadata của Google Play và
Guideline 4.1 của App Store).

## 2. Trụ cột thiết kế

Mọi quyết định khi phân vân đều so với bốn trụ cột này, theo thứ tự ưu tiên:

1. **Đã tay trong 3 giây đầu.** Trúng đòn có chớp trắng, khựng hình, số nổi, tiếng đồng; né sát có chữ "Né!". Vertical slice không đạt
   "đã tay" ≥ 7/10 (agent chơi thử chấm) thì không làm thêm nội dung.
2. **Đọc được trên màn 6 inch.** Đạn địch có màu riêng và viền sáng; đòn mạnh luôn báo trước; không camera cuộn; hitbox người chơi nhỏ
   hơn hình. Chết phải là lỗi của người chơi, không phải của màn hình.
3. **Trùm là truyền thuyết.** Cơ chế đặc trưng của mỗi trùm lấy thẳng từ tích, người chơi *làm* điều Long Quân đã làm. Chương 1–2 kết bằng sự
   tích địa danh (ba khúc Ngư Tinh, Đầm Xác Cáo – Hồ Tây) để người Việt muốn kể lại; chương 3 kết bằng cảnh đuổi Mộc Tinh đi và lời kết gặp Âu Cơ.
4. **Công bằng với người không trả tiền.** Không thể lực, không quảng cáo bắt buộc, không bán chỉ số; phá được cả Ác Mộng mà không xem quảng
   cáo hay mua gì (bot kiểm chứng, 07 §9).

## 3. Người chơi mục tiêu

- **Chính**: người Việt 14–35 tuổi, chơi game ngắn khi đi xe, nghỉ trưa, chờ đợi; đã quen kiểu "một tay, tự bắn" trên điện thoại.
  Một phòng 30–45 giây, một lượt 12–15 phút, dừng lúc nào cũng được (tự lưu đầu mỗi phòng).
- **Phụ**: người chơi quốc tế thích roguelite mobile và chủ đề thần thoại châu Á — lý do có tiếng Anh ngay từ 1.0 (eCPM quảng cáo ở Việt Nam thấp).
- Phân loại tuổi dự kiến: **12+** (IARC/App Store) vì bạo lực giả tưởng, không máu. Đối tượng trên Google Play khai **13+** vì nhóm chính là 14–35 tuổi;
  store listing không nhắm trẻ em, quảng cáo giới hạn nội dung PG và chặn nhóm nhạy cảm. Có phương án dự phòng nếu Google xếp vào nhóm "hấp dẫn trẻ em"
  (08 §4).

## 4. Khác biệt

| Điểm | Cách làm |
|---|---|
| Hóa Rồng | Tuyệt chiêu chủ động duy nhất: chạm đúp, lướt thành rồng nước 2 giây, bất tử, xóa đạn, gây sát thương — quyết định "lúc nào xả" mà game cùng thể loại không có |
| Ngũ hành tương sinh | Kỹ năng gắn 5 hành; có đủ hai hành tương sinh (Kim→Thủy→Mộc→Hỏa→Thổ→Kim) thì mở Song Kỹ. Biểu tượng hành hiện sẵn trên thẻ chọn |
| Trùm theo tích | Lò rèn và khối sắt nung (Ngư Tinh); 9 đuôi là 9 đốt máu và nước dâng (Hồ Tinh); 4 trống đồng trên giá phá giáp (Mộc Tinh) |
| Mặt Trống Đồng | Cây nâng cấp vẽ thành mặt trống Đông Sơn: sao 14 cánh, 4 vòng hoa văn (vòng tròn tiếp tuyến, chim Lạc, người đội lông chim, tia mặt trời; 04 §3). Ảnh store số 2 |
| Sự tích địa danh | Kết chương 1–2: Ngư Tinh bị chém ba khúc (địa danh ven biển, ⚠ đối chiếu); Đầm Xác Cáo thành Hồ Tây. Chương 3: Mộc Tinh khiếp tiếng trống đồng bỏ chạy khỏi rừng (sáng tạo của game; tích gốc ở trang Thư Tịch Mộc Tinh, 03 §1.3) |
| Âm thanh | Đàn bầu trượt cao độ (tổng hợp bằng code) là chữ ký âm thanh; trống đồng, cồng chiêng, sáo trúc |

## 5. Phạm vi 1.0 (chốt cứng)

| Hạng mục | Số lượng | Chi tiết ở |
|---|---|---|
| Chương | 3 × 20 phòng; mỗi lượt chơi = 1 chương | 03 |
| Phòng 0 hướng dẫn | 1 (chỉ lần đầu mở game) | 05 §7 |
| Sơ đồ phòng chiến đấu | 36 (12/chương) + 1 sơ đồ trùm phụ và 1 sơ đồ trùm mỗi chương (6) + Miếu, Chợ dùng chung (2) | 03, 07 §6 |
| Quái thường | 15 (5/chương) + Ốc Con, Mầm Gỗ (quái phụ do quái/trùm sinh ra) | 03 |
| Tinh Anh | 1 biến thể dùng chung (shader viền vàng, chỉ số nhân) | 02 §8 |
| Trùm phụ / trùm chương | 3 / 3 (trùm chương 3 pha, ghép nhiều mảnh) | 03 |
| Nhân vật | 1 (Lạc Long Quân) + 3 trang phục chỉ đổi bảng màu | 04 §6 |
| Vũ khí | 4 (Lao Đồng, Nỏ Đồng, Rìu Xéo, Long Châu) × 5 cấp | 02 §6, 04 §4 |
| Kỹ năng | 30 thường + 5 Song Kỹ + 5 Thần khí | 02 §7 |
| Meta | Mặt Trống Đồng 28 ô | 04 §3 |
| Chế độ | Thường, Ác Mộng (mỗi chương), Thử thách ngày, Luyện trùm (trong Thư Tịch, không thưởng) | 02 §9 |
| Thư Tịch | 30 trang | 04 §5 |
| Thành tựu | 25 | 04 §5 |
| Tranh truyện | 8 | 03 §1 |
| Nhạc | 6 bản lặp + 2 đoạn ngắn (thắng/thua) | 06 §7 |
| Hiệu ứng âm thanh | 42 | 06 §7 |
| Ngôn ngữ | Tiếng Việt, tiếng Anh | 05 §9 |
| Thời lượng | Lượt đầu ≈ 8–12 phút (chết khoảng phòng 11–14); phá đảo Thường 6–8 giờ; hết Mặt Trống + Ác Mộng ≈ 25–30 giờ (bảng chuẩn 04 §9) | 04 §9 |

**Để sau 1.0**: Âu Cơ chơi được và chương 4 "Bọc trăm trứng" (1.1); chế độ vô tận "Tháp Trống Đồng" (1.2); Thánh Gióng, Sơn Tinh – Thủy Tinh
(2.0); bảng xếp hạng trực tuyến. Mạch truyện nối tiếp được vì lời kết 1.0 là cảnh Long Quân gặp Âu Cơ.

**1.1 "Bọc trăm trứng" — đã làm (04/11/2026, biên bản `docs/10-ban-mo-rong-1-1.md`)**. Thêm vào bảng trên, phần còn lại giữ nguyên:

| Hạng mục | 1.1 thêm | Chi tiết ở |
|---|---|---|
| Chương | Chương 4 **Phong Châu** (20 phòng, nhịp cũ); mở khi thắng chương 3 Thường. Thử thách ngày vẫn `1 + seed % 3` | 03 §8, 10 §4 |
| Sơ đồ | 10 sơ đồ `c4_01`–`c4_10` dùng lại bố cục / nền c3 (nhuộm `c4`), `c4_phu` dùng lại nền `c1_phu`, nền mới duy nhất `c4_tru` Bến Nước | 03 §8.1 |
| Quái | 5 quái nước (+ Đỉa Con), đều `sang_tao` | 03 §8.2 |
| Trùm phụ / trùm | **Ngạc Ngư** (phòng 10) / **Giao Long** + chum mực → Hình Rồng (phòng 20; lặn đi, không chết) | 03 §8.3–8.4 |
| Nhân vật | **Âu Cơ** chơi được, suy từ chương (chương 4 luôn là Âu Cơ; không màn chọn nhân vật, không `save_version` mới): Tiên Khí, Lông Vũ, Áo Lông Tiên | 10 §7 |
| Tranh truyện | 8 → **12** + lời kết `ket_2` (t9–t12) | 03 §8.5 |
| Thư Tịch / thành tựu | 30 → **41** trang (6 trang chương 4 + quái); thành tựu chương 4 (tt26–tt28) | 03 §8.6, 04 §5 |
| Nhạc | `nh_c4` (sinh bằng `tools/sinh_am`, hợp nhất ở nhánh chính; thiếu thì dùng `nh_c3` — 10 §4 #15) | 06 §7 |

Không đổi: Hóa Rồng của Long Quân (giữ nguyên từng dòng — bản phát lại 1.0 khớp băm), số chương 1–3, `src/monetization/` (1.0.1 làm riêng).
"Gọi Bố ơi" cắt khỏi 1.1. Hình trên Pixel 3 và AAB ≤ 150 MB: chờ buổi chơi thử của chủ dự án
(`bao-cao/choi-thu/2026-11-04-checklist-choi-thu-1.1.md`).

## 6. Điều không làm ở 1.0

Không máy chủ, không tài khoản, không PvP, không thể lực, không gacha/hộp may rủi, không lịch đăng nhập, không nhiệm vụ hằng ngày, không
quảng cáo xen ngang/banner, không gói đếm ngược, không nhân vật thứ hai, không camera cuộn, không lướt né riêng ngoài Hóa Rồng.
