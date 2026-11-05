# Lạc Long Quân: Trừ Yêu

Roguelite hành động trên điện thoại (màn hình dọc, chơi một tay): Lạc Long Quân lên bờ Lĩnh Nam, đánh qua từng phòng để trừ
**Ngư Tinh** ngoài Biển Đông, **Hồ Tinh** chín đuôi ở Long Biên và **Mộc Tinh** trong rừng núi phía tây. Kéo để chạy né, thả tay là tự đánh;
mỗi phòng xong chọn 1 trong 3 kỹ năng Ngũ hành; mỗi chương kết bằng một trận trùm theo đúng tích — chương 1–2 thêm một sự tích địa danh
(ba khúc Ngư Tinh, Đầm Xác Cáo – Hồ Tây), chương 3 là cảnh tiếng chiêng trống đuổi Mộc Tinh đi.

Làm bằng **Godot 4.7.2**, phát hành Google Play và App Store, **miễn phí; từ 1.0.1 thêm quảng cáo có thưởng do người chơi tự chọn + một gói mua một lần**.
Toàn bộ hình (khắc gỗ & mực HD) và âm thanh sinh bằng code. Thư mục tên `lac-long-quan` (tên mã dự án).

Tên trên store: **Lạc Long Quân: Trừ Yêu** (22 ký tự). Từ 1.0.1: tên tiếng Anh **Lạc Long Quân: Dragon Legend**, phụ đề *Hành động chơi một tay* / *Vietnam Myth Roguelite Action* ([mô tả store](production/release/mo-ta-store.md)).

**Trạng thái (04/11/2026): 1.0.0 đang bán** trên [Google Play](https://play.google.com/store/apps/details?id=studio.boolery.laclongquan) và [App Store](https://apps.apple.com/app/id6828667077), miễn phí, chưa có quảng cáo và mua hàng. Tiếp theo: **1.0.1** (AdMob + mua trong app, code đã ở `main`, còn dùng mã quảng cáo thử), xem [story 008](production/epics/lac-long-quan-tru-yeu/story-008-phat-hanh.md).
**1.1 "Bọc trăm trứng"** (chương 4 + Âu Cơ) đã code xong, gộp vào `main` (PR #1) (881 test 0 lỗi, cân bằng bot đạt docs/10 §10); còn chơi thử Pixel 3, đo AAB, hình quái/trùm c4 vẽ thật (đang là bản nhuộm tạm), nhạc `nh_c4`.
**1.2 "Ngựa sắt"** (chương 5 + Thánh Gióng) cũng đã code, gộp vào `main`. Hai bản mở rộng nằm sau **công tắc beta riêng, mặc định tắt** (docs/10 §11): Cài đặt → chạm 7 lần vào dòng "Phiên bản" → nhóm "Tính năng beta"; cờ `--beta`, `--beta=1.1,1.2`, `--chuong=4|5`.
Project Godot nằm ở gốc repo theo bố cục Claude Code Game Studios: code `src/`, asset + dữ liệu `assets/`, test `tests/` (cách build: `docs/BUILD.md`, kiểm thử: `docs/TESTING.md`).

## Tài liệu

| Tài liệu | Nội dung |
|---|---|
| [01 – Tổng quan](docs/01-tong-quan.md) | Ý tưởng, trụ cột thiết kế, người chơi mục tiêu, khác biệt, phạm vi 1.0 |
| [02 – Lối chơi](docs/02-loi-choi.md) | Vòng lặp, điều khiển chạm, Hóa Rồng, combat, công thức sát thương, 30 kỹ năng + 5 Song Kỹ + 5 Thần khí, độ khó, hồi sinh |
| [03 – Thế giới và nội dung](docs/03-the-gioi-noi-dung.md) | Cốt truyện, nhân vật, 3 chương: phòng, 15 quái, 3 trùm phụ, 3 trùm với từng pha; nguồn truyền thuyết và nhãn *Sáng tạo* |
| [04 – Tiến trình và kinh tế](docs/04-tien-trinh-kinh-te.md) | Mặt Trống Đồng 28 ô, vũ khí, tiền tệ, thu nhập, thành tựu, thử thách ngày, quảng cáo/IAP, lưu game |
| [05 – Giao diện](docs/05-giao-dien.md) | Khung màn hình, độ phân giải, từng màn hình và luồng, HUD, onboarding, cài đặt, Việt/Anh |
| [06 – Mỹ thuật và âm thanh](docs/06-mi-thuat-am-thanh.md) | Thông số pixel art, bảng màu, danh sách asset đầy đủ, hiệu ứng, nhạc và âm thanh — tất cả sinh bằng code |
| [07 – Kỹ thuật](docs/07-ky-thuat.md) | Kiến trúc Godot, mô phỏng tất định, dữ liệu, phòng, AI, đạn, kiểm thử, hiệu năng, export, lớp ads/IAP |
| [08 – Kế hoạch](docs/08-ke-hoach.md) | Mốc M0–M6 với tiêu chí xong đo được, chia việc song song, checklist phát hành, câu hỏi mở |
| [09 – Biên bản thiết kế](docs/09-bien-ban-thiet-ke.md) | Tóm tắt 3 đề xuất, 2 phản biện, quyết định chốt và lý do, ý bị bác |
| [10 – Bản mở rộng 1.1](docs/10-ban-mo-rong-1-1.md) | "Bọc trăm trứng": chương 4 Phong Châu (Ngạc Ngư, Giao Long + chum mực / Hình Rồng), Âu Cơ chơi được, tranh t9–t12; biên bản 3 agent |
| [11 – Bản mở rộng 1.2](docs/11-ban-mo-rong-1-2.md) | "Ngựa sắt": chương 5 Vũ Ninh, Thánh Gióng chơi được (Ngựa Sắt, Lớn Bổng), Châu Chấu Chúa, Yêu Khói Binh + bụi tre / Tre Ngà, tranh t13–t16; đối chiếu LNCQ Đổng Thiên Vương truyện + bản Nguyễn Đổng Chi |

Người mới đọc theo thứ tự: 01 → 02 → 03; người lập trình đọc thêm 07 rồi 08; người làm hình/âm thanh đọc 06.

## Quyết định đã chốt

| Vấn đề | Quyết định | Ở đâu |
|---|---|---|
| Engine | Godot 4.7.2-stable (ghim cứng), GDScript có kiểu, renderer Compatibility | 07 §1 |
| Thể loại | Roguelite đánh từng phòng, chơi một tay: kéo để chạy, thả tay thì sau 0,08 giây tự đánh | 02 §2 |
| Tuyệt chiêu | **Hóa Rồng**: chạm đúp (luật chặt) khi thanh Long Khí đầy, lướt 2,0 giây bất tử; có tùy chọn tự kích hoạt | 02 §3 |
| Màn hình | Dọc; **đơn vị logic 270 × 480** (mô phỏng, phòng 16 × 26 ô, không cuộn camera); **hiển thị HD**: texture ×4, scale `fractional`, lọc Linear (đổi 19/10/2026) | 05 §1, 06 §0.3, 07 §4 |
| Nhân vật | Một: Lạc Long Quân. Âu Cơ chơi được để bản 1.1 | 01 §5 |
| Cấu trúc | 3 chương × 20 phòng thứ tự cố định; mỗi lượt chơi là một chương; tự lưu đầu mỗi phòng | 02 §1, 03 |
| Chọn kỹ năng | Sau mỗi phòng chiến đấu chọn 1 trong 3 (không dùng kinh nghiệm/lên cấp) | 02 §7 |
| Kỹ năng | 30 kỹ năng (5 hành Kim–Thủy–Mộc–Hỏa–Thổ × 5 + 5 trung tính) + 5 Song Kỹ tương sinh + 5 Thần khí | 02 §7 |
| Quái | 15 quái thường (5/chương) + biến thể Tinh Anh dùng chung bằng shader, 3 trùm phụ, 3 trùm chương 3 pha | 03 |
| Trùm theo tích | Ngư Tinh: khối sắt nung ném vào miệng; Hồ Tinh: 9 đốt máu = 9 đuôi, nước dâng; Mộc Tinh: 4 trống đồng phá giáp | 03 |
| Tường | Tường chặn đạn của **cả hai bên** | 02 §4 |
| Độ khó | Thường + Ác Mộng (mở theo từng chương) + Thử thách ngày (seed theo ngày, chạy offline) | 02 §9 |
| Meta | **Mặt Trống Đồng** 28 ô (4 vòng) + 4 vũ khí × 5 cấp; không thể lực, không lịch đăng nhập | 04 |
| Tiền tệ | Hai loại: **Vỏ Sò** (chơi ra) và **Ngọc Trai** (kiếm miễn phí, mua được) | 04 §2 |
| Kiếm tiền | Chỉ quảng cáo thưởng tự chọn (tối đa 8/ngày) + gói **Ấn Thủy Phủ** mua một lần + 2 gói ngọc trai. Không xen ngang, không banner, không gacha, không đếm ngược, không bán chỉ số | 04 §7 |
| SDK | Lớp `AdsProvider` / `StoreProvider` có bản Stub mặc định; release chưa có SDK thì ẩn nút; không xin ATT, quảng cáo không cá nhân hoá | 07 §11 |
| Hình | **Khắc gỗ & Mực HD** (chốt 19/10/2026, thay pixel art): giấy dó, mực, 3 màu nhấn chàm / son / nghệ, nhũ vàng ≤ 5% màn. Luật: *cái gì không in được bằng ván khắc lên giấy thì không đưa vào game*. Sinh bằng Python; trùm ghép nhiều mảnh | 06 §0 |
| Đọc được | Đòn > 15 sát thương phải báo trước ≥ 0,45 giây; đạn địch 2 màu riêng có viền sáng; trần số đạn mỗi chương | 02 §5 |
| Chữ | Be Vietnam Pro (OFL) cho mọi chữ; phông pixel tự sinh chỉ cho số | 05 §8, 06 §6 |
| Ngôn ngữ | Tiếng Việt (mặc định) + tiếng Anh ngay từ 1.0 | 05 §9 |
| Truyện | 8 tranh khắc gỗ (bóng đen trên giấy điệp); mọi chi tiết gắn nhãn *Tương truyền* hoặc *Sáng tạo* | 03 §1, 06 §5 |
| Kiểm thử | Mô phỏng tất định chạy headless, bot né 16 hướng, kịch bản chạm giả lập, chụp ảnh trên macOS; vertical slice phải đạt "đã tay" ≥ 7/10 | 07 §9, 08 |
| Chơi thử | Từ 19/10: trên **Pixel 3 thật** (`tools/pixel3.sh`: bot, kịch bản chạm, quay màn); trên Mac **chỉ headless**, không mở cửa sổ Godot. iOS simulator cần tự build template arm64 (làm ở M6) | 07 §9, 08 |
| Người làm | Claude (các agent) làm toàn bộ sản xuất; chủ dự án định hướng, chơi thử, lo tài khoản store, ID quảng cáo/IAP, pháp lý | 08 |

## Câu hỏi còn mở

Chỉ những việc cần chủ dự án: xem [08 mục 6](docs/08-ke-hoach.md#6-câu-hỏi-mở-chỉ-chủ-dự-án-trả-lời-được).
