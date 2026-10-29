# 09 — Biên bản thiết kế (18/10/2026)

Thành phần: 3 agent đề xuất (gameplay, giữ chân/kinh tế, văn hóa), 2 agent phản biện (người chơi – thị trường, sản xuất – kỹ thuật), 1 trưởng thiết kế chốt.
Đầu vào chung: hướng A của chủ dự án — roguelite đánh từng phòng một ngón cái, chọn 1 trong 3 kỹ năng mỗi phòng, trùm mỗi chương, chủ đề Lạc Long Quân
diệt Ngư Tinh, Hồ Tinh, Mộc Tinh; hình và âm thanh sinh bằng code; Godot 4.7.2; phát hành Android + iOS.

## 1. Tóm tắt ba đề xuất

| | ĐX1 – Gameplay ("Long Quân Trảm Yêu") | ĐX2 – Giữ chân ("Lạc Long Quân: Trừ Tam Tinh") | ĐX3 – Văn hóa ("Lạc Long Trừ Yêu") |
|---|---|---|---|
| Điểm nhấn | Thông số điều khiển, cảm giác đánh, luật đọc được bằng số; Hóa Rồng chạm đúp; "Né!" cộng Long Khí; ô phòng cố định | Lưu giữa lượt; onboarding không menu; mở dần tính năng; kiến trúc Monetization/Stub/Analytics; kỷ luật phạm vi | Mặt Trống Đồng làm cây nâng cấp; sự tích địa danh kết chương; trùm tương tác theo tích (lò rèn, 4 trống); âm thanh đàn bầu; trùm ghép mảnh; vertical slice |
| Phạm vi | 40 kỹ năng, 18 quái + 18 tinh anh vẽ riêng, Ấn Rồng 8 × 10, 8 nhạc | 30 kỹ năng, 15 quái, 36 sơ đồ, 3 loại tiền, vũ khí 10 cấp | 42 kỹ năng + 6 phúc thần, 18 quái, 2 nhân vật, 3 độ khó, 20 tranh, 10 nhạc, 60 hiệu ứng |
| Lỗi đáng kể | Tên xuyên tường; "Ngũ hành" có Lôi; camera cuộn; tên store > 30 ký tự; bán gói mở binh khí | Ba loại tiền; gói đếm ngược 72 giờ; lịch đăng nhập; +20% sò trả tiền; câu định vị dùng tên game khác | Phạm vi phình; Âu Cơ chơi được; "16 trong 14 bố cục"; lên cấp bằng kinh nghiệm; "Ngũ hành" có Lôi; bán gói vỏ sò |

## 2. Tóm tắt hai phản biện

- **Người chơi – thị trường** (ĐX1 7,5 · ĐX2 7 · ĐX3 8): khung ba đề xuất giống nhau, rủi ro là "lại một bản sao"; thứ làm người ta tải và kể lại là
  trùm theo tích, Mặt Trống Đồng, sự tích địa danh. Siết luật chạm đúp, Hóa Rồng 2,5 s, tường chặn đạn hai bên, hai loại tiền, không lịch đăng nhập/đếm ngược,
  vertical slice có cổng "đã tay" ≥ 7/10.
- **Sản xuất – kỹ thuật** (ĐX1 7 · ĐX2 7,5 · ĐX3 6): làm được bằng agent nếu mọi thứ là dữ liệu; mô phỏng tất định + bot headless; đạn không dùng `Area2D`
  mà mảng + MultiMesh; quái 2 khung + chuyển động thủ tục; một hệ "chuỗi đốt" cho 4 nhu cầu; phòng cố định không cuộn; rủi ro store (ATT, UMP, Families,
  Guideline 4.1, NĐ 147, plugin Godot lệch phiên bản); mốc M0–M5.

## 3. Quyết định chốt

**Nền**: lõi chơi và nhịp chương của **ĐX1** (thông số điều khiển, luật đọc được, cảm giác đánh, ô phòng cố định) — vì cụ thể nhất, đưa thẳng vào code và test.
Ghép **kỷ luật phạm vi và kiến trúc kiếm tiền của ĐX2** và **bản sắc của ĐX3** (Mặt Trống, sự tích, trùm theo tích, âm thanh, tranh). Xử lý mọi điểm phản biện hợp lý.

| # | Vấn đề | Chốt | Nguồn | Lý do |
|---|---|---|---|---|
| 1 | Tên | "Lạc Long Quân: Trừ Yêu" (22 ký tự), phụ đề "Truyền thuyết Việt", tiếng Anh "Lac Long Quan: Dragon Lord" | PB1, PB2 | Tìm được ngay, dưới 30 ký tự; tên tiếng Anh giữ thương hiệu nhân vật, không dấu |
| 2 | Màn hình | 270 × 480, phóng nguyên số, **phòng cố định 16 × 26 ô, không cuộn** | ĐX1/3 + PB2 | Quái luôn trên màn, ảnh chụp kiểm thử cố định |
| 3 | Cần điều khiển | Toàn màn trừ dải HUD **40 px** (+ vùng an toàn; sửa ở rà soát §7); R = 28 (chỉnh 24–40); vùng chết 3; tốc tối đa ở 60% R | ĐX1, PB1, PB2 | Hai phiếu cho 28, cộng tùy chỉnh của PB2 |
| 4 | Chạm đúp | Mỗi cú gõ ≤ 150 ms và ≤ 6 px; cú hai trong 250 ms, cách ≤ 24 px; chỉ khi đầy | PB1 (+ PB2) | Chống bấm nhầm khi nhấc–đặt ngón |
| 5 | Hóa Rồng | **2,0 s**, lướt bất tử, xóa đạn, tự lao nếu không lái; đầy ≈ 33 s; vào phòng trùm ≥ 50; có tùy chọn tự kích hoạt | ĐX1 + PB1 + PB2 | Dung hòa 1,5 s (rẻ) và 2,5 s ("đã"): đủ dài để cảm nhận, vẫn là dạng lướt rẻ; meta/kỹ năng kéo tới 3 s |
| 6 | Tường | Chặn đạn **cả hai bên** | PB1 | Tường có ý nghĩa chiến thuật |
| 7 | Chọn kỹ năng | Sau mỗi phòng chiến đấu, không dùng kinh nghiệm | ĐX1/2, PB1 | Nhịp dễ đoán, bot dễ cân bằng |
| 8 | Ô phòng | 1–4, 6–9, 12–14, 16–18 đánh; 5, 15 Miếu; 10 trùm phụ; 11 Chợ; **19 tinh anh**; 20 trùm | ĐX1, PB1 | Giữ phòng 19 (PB2 bỏ): cao trào trước trùm, chỉ là dữ liệu |
| 9 | Kỹ năng | 30 (Kim, Thủy, Mộc, Hỏa, Thổ × 5 + 5 trung tính) + **5 Song Kỹ** theo vòng tương sinh + 5 Thần khí ở Miếu | ĐX2, PB2 + ĐX3 + ĐX1 | Ngũ hành đúng khái niệm (bỏ Lôi); Song Kỹ không cần hình riêng ngoài biểu tượng |
| 10 | Quái | 15 thường (5/chương, 9 kiểu AI dùng lại) + Tinh Anh dùng chung bằng shader; 3 trùm phụ (Thuồng Luồng, Cáo Ba Đuôi, Rết Tinh); 3 trùm 3 pha | ĐX2, PB2, ĐX3 | Rết Tinh thay Hổ Tinh để dùng lại hệ chuỗi đốt |
| 11 | Trùm | Ngư Tinh: há miệng ×3 + **lò rèn – khối sắt nung** pha 3, chết vỡ ba khúc; Hồ Tinh: **9 đốt máu = 9 đuôi** rụng thành Cáo Lửa, hóa người (bản thật lộ đuôi lửa cáo; sửa ở §7), **nước dâng** pha 3 (có lợi cho người chơi); Mộc Tinh: **4 trống đồng trên giá** phá giáp, pha 3 nhổ gốc đuổi | ĐX1 + ĐX3 | Cơ chế người chơi *làm* điều Long Quân làm |
| 12 | Nhân vật | Một (Lạc Long Quân); Âu Cơ ở tranh lời kết, chơi được ở 1.1 | Hai PB | Tiết kiệm bộ hình và một lần cân bằng |
| 13 | Vũ khí | 4: Lao Đồng, Nỏ Đồng, Rìu Xéo, **Long Châu**; 5 cấp; mở bằng thắng chương | PB1, PB2 | Long Châu hợp nòi rồng, tự tìm mục tiêu giúp người mới; trống đồng để dành cho cơ chế Mộc Tinh, Thần khí, Mặt Trống |
| 14 | Độ khó | Thường, Ác Mộng mở theo từng chương, Thử thách ngày offline (10 luật biến đổi) | ĐX1, PB1, PB2 | Nội dung chơi lại rẻ nhất |
| 15 | Meta | **Mặt Trống Đồng 28 ô / 4 vòng** (8 × 3, 8 × 2, 8 × 1, 4 × 1), tổng 69.200 vỏ sò (29/10 story 006 AC5: 90.800, 04 §3) | ĐX3, PB1 | Mỗi ô có tác dụng nhớ được, ít điểm cân bằng hơn 40 nút của PB2 |
| 16 | Tiền | Hai: Vỏ Sò, Ngọc Trai | Hai PB | Bỏ "Đồng/Mảnh Đồng" |
| 17 | Quảng cáo | Chỉ thưởng tự chọn: hồi sinh, **+50% vỏ sò** (thay nhân đôi, §7), lượt đổi thẻ trả phí, rương ngày (nội dung cố định theo thứ); trần 8/ngày; nội dung quảng cáo PG | ĐX2, PB1 | Xem §4 về trần |
| 18 | IAP | **"Ấn Thủy Phủ"** (đổi tên từ "Hội Lạc Hồng", §7) mua một lần 79.000đ / US$2.99 (bỏ xem quảng cáo, trang phục, 300 ngọc, không cộng chỉ số) + 2 gói ngọc | ĐX2, PB1, PB2 | Một gói dễ mua; giá theo bậc 79.000đ cho thị trường Việt |
| 19 | Lưu | Tự lưu đầu mỗi phòng; tiếp tục từ Làng | ĐX2 | Bắt buộc trên mobile |
| 20 | Onboarding | Không menu: tranh t1 → phòng 0 → lượt 1 (−20%); mở dần; không bao giờ pop-up bán hàng | ĐX2 | |
| 21 | Truyện | 8 tranh khắc gỗ (bóng đen trên giấy điệp, không vẽ mặt chi tiết), duyệt ở M0b, phương án bóng đen thuần; nhãn *Tương truyền / Sáng tạo*; agent đối chiếu LNCQ | PB1, PB2, ĐX3 | Rủi ro hình người là điểm yếu nhất của hình sinh bằng code |
| 22 | Kỹ thuật | Mô phỏng thuần tất định 60 bước/s, RNG tách luồng, `BulletManager` mảng + MultiMesh, `Chain`, `InputSource`, bot 4 mức, kịch bản chạm, kiểm đọc được 50% | PB2, ĐX1, ĐX3 | Test và cân bằng được bằng máy, chạy trên Mac |
| 23 | Kiếm tiền – kỹ thuật | `AdsProvider` / `StoreProvider` + Stub; release chưa SDK thì ẩn nút; khôi phục giao dịch; không ATT, quảng cáo không cá nhân hóa, UMP khi có AdMob; cờ `iap_tat_o_vn` | ĐX2, PB2 | Phát hành được khi plugin chưa sẵn |
| 24 | Nhạc / âm | 6 bản + 2 đoạn ngắn; 42 hiệu ứng; đàn bầu chữ ký | PB1, PB2, ĐX3 | Cắt từ 10/60 |
| 25 | Phông | Be Vietnam Pro cho chữ; phông pixel tự sinh chỉ cho số | PB2, ĐX2 | Tránh làm phông pixel có dấu |
| 26 | Mốc | M0a tài liệu, M0b nền tảng, M1 vertical slice có cổng "đã tay", M2 chương 1 + meta, M3, M4, M5 hoàn thiện, M6 plugin + phát hành | PB2 + PB1 | Tách plugin khỏi gameplay |

## 4. Chỗ trưởng thiết kế khác phản biện

| Điểm | Phản biện đề nghị | Chốt | Lý do |
|---|---|---|---|
| Thời lượng Hóa Rồng | PB1: 2,5 s; PB2: 1,5 s | 2,0 s | Dung hòa; tăng được qua kỹ năng/meta |
| Bán kính cần | PB2: 32 | 28 (chỉnh 24–40) | Đa số chọn 28; ai cần to hơn thì chỉnh |
| Phòng 19 | PB2 bỏ | Giữ phòng tinh anh | Thêm cao trào, không tốn asset |
| Trần quảng cáo/ngày | PB2: 6 | 8 | Mọi quảng cáo đều do người chơi bấm; 3 lượt/ngày × 3 điểm + rương có thể vượt 6 |
| Mặt Trống | PB2: 40 nút (8 tia × 5 vòng) | 28 ô | Ít điểm cân bằng hơn, mỗi ô nhớ được |
| Giá gói mua một lần (Ấn Thủy Phủ) | PB1: 79.000đ / $3,99 (lệch bậc) | 79.000đ / US$2.99 | Hai giá phải cùng bậc giá store; 79.000đ ≈ bậc US$2.99 |
| Tên tiếng Anh | PB1: "Dragon Lord: Van Lang Legends" | "Lac Long Quan: Dragon Lord" (PB2) | Một thương hiệu cho hai ngôn ngữ |
| Long Châu mua bằng ngọc (ĐX1) | — | Chỉ mở bằng thắng chương 3 | Không bán nội dung/sức mạnh |
| Hồi sinh bằng ngọc | PB1 chấp nhận | Giữ, chung giới hạn 1/lượt với quảng cáo | Thay thế cho người không muốn xem quảng cáo, không thêm sức mạnh |

## 5. Ý bị bác

| Ý | Từ | Lý do bác |
|---|---|---|
| Tên đã bắn xuyên tường | ĐX1 | Tường mất ý nghĩa |
| Lôi trong "Ngũ hành" | ĐX1, ĐX3 | Sai khái niệm (Kim, Mộc, Thủy, Hỏa, Thổ) |
| Phòng cao 18–26 ô, camera cuộn | ĐX1 | Quái ngoài màn hình, ảnh kiểm thử không cố định |
| 40–42 kỹ năng, 6 phúc thần | ĐX1, ĐX3 | Phình; 30 + 5 + 5 đủ đa dạng |
| 18 bản tinh anh vẽ riêng | ĐX1 | Thay bằng shader dùng chung |
| Ấn Rồng 8 × 10, thiên phú 80 cấp | ĐX1, ĐX2 | "Nâng cho có"; thay bằng Mặt Trống 28 ô |
| Gói "Mở trọn bộ binh khí", gói vỏ sò | ĐX1, ĐX3 | Bán nội dung/tiến độ |
| Tiền thứ ba (Đồng / Mảnh Đồng) | ĐX2, ĐX3 | Rối, cân bằng khó gấp đôi |
| Gói khởi đầu đếm ngược 72 giờ, lịch đăng nhập 7 ngày, +20% sò trả tiền | ĐX2 | Mùi F2P ép tiền, review xấu |
| Bộ "3 kỹ năng cùng hành" | ĐX2 | Ép build đơn hệ; thay bằng cặp tương sinh |
| Câu định vị dùng tên game khác | ĐX2 | Vi phạm chính sách metadata |
| Né lướt riêng (Thủy độn vuốt) | ĐX2 | Thêm thao tác; Hóa Rồng đã là nút chủ động duy nhất |
| Trống đồng làm vũ khí | ĐX2 | Biểu tượng trống dùng cho Mộc Tinh, Thần khí, Mặt Trống; tránh lặp |
| Âu Cơ chơi được, áo tứ thân | ĐX3 | Gấp đôi bộ hình; để 1.1 |
| Độ khó Đêm Rằm | ĐX3 | Đủ với Thường + Ác Mộng + thử thách ngày |
| 20 tranh Đông Hồ có người chi tiết | ĐX3 | Rủi ro clip-art; còn 8 tranh lối khắc gỗ/bóng |
| Lên cấp bằng kinh nghiệm | ĐX3 | Nhịp khó đoán |
| Nhiệm vụ hằng ngày | ĐX3 | Tốn công, ít giá trị; giữ thử thách ngày |
| Hóa Rồng 4 s phun nước theo quạt | ĐX3 | Cả một bộ chiêu thứ hai |
| Ông Lão Chài dẫn chuyện ở phòng nghỉ | ĐX3 | Giữ làm người bán ở Chợ, một câu mỗi lần; không có hội thoại |
| Ngư Tinh pha 3 tách thành ba khúc đánh riêng | ĐX1 | Thay bằng lò rèn – sắt nung (đúng tích hơn); ba khúc thành hoạt cảnh chết |
| Chỉ số D1 ≥ 40% | ĐX2 | Không thực tế cho indie, 1.0 không có analytics; ghi mức tham khảo 30–35% |
| Mục tiêu chỉ số D1/D7 làm tiêu chí mốc | ĐX2 | Không đo được trong sản xuất; tiêu chí mốc dùng bot và chơi thử |

## 6. Việc giao tiếp theo

M0b bắt đầu ngay theo 08 §1, chia luồng theo 08 §2. Luồng R mở việc đối chiếu *Lĩnh Nam chích quái* song song từ M0b. Cổng duyệt đầu tiên có chủ dự án: cuối M1.

## 7. Rà soát (18/10/2026)

Hai người rà soát (lối chơi – kỹ thuật; văn hóa – thị trường) báo 43 vấn đề. Trưởng thiết kế sửa trực tiếp vào tài liệu; dưới đây là tóm tắt và các điểm
bác hoặc làm khác đề xuất.

### 7.1. Đã sửa

| Vấn đề | Sửa | Ở đâu |
|---|---|---|
| Màu đạn B (cam) vi phạm chính luật ΔE ≥ 20 | Lõi B đổi sang **xanh chanh `#B8FF2E`**, viền chung `#FFE3F0`; phạm vi kiểm lõi/viền tách rõ; bảng ΔE tính sẵn (cả sau shader Ác Mộng) | 06 §2, 02 §5 |
| Quyết định qua UI không được ghi | `RunDecision {step, kind, value}` + `World.apply_decision()`; file phát lại có tiêu đề lượt + `decisions` từ M0b | 07 §3.1, §7, §9.2, §9.6; 08 M0b |
| Tắt app lúc chết = hồi sinh miễn phí | Cờ `cho_hoi_sinh` ghi ngay khi máu về 0; kịch bản `chet_tat_app.txt` | 04 §8, 02 §10, 05 §2, 07 §9.4 |
| HUD 40 hay 48 px | Chốt **40 px** + vùng an toàn; thanh máu trùm vẽ đè hàng tường 0 khi cửa còn đóng | 05 §3, 02 §2.1, §3 #3 |
| Bốn trống Mộc Tinh gần như bất khả thi (hai người báo) | Trống trên giá thành hình vuông 144 px ở nửa dưới, sáng 18 s, Hóa Rồng đánh được trống; bot phải phá giáp trung vị ≥ 3 lần/trận | 03 §5.1, §5.3, 02 §13 |
| Tự ngắm trùm ghép mảnh | Một trùm = một mục tiêu, ngắm mảnh chính; mỗi viên đạn trúng một trùm tối đa một lần | 02 §2.2, 07 §8 |
| Không có DPS mục tiêu | Bảng DPS thô/hiệu dụng theo chương × phòng 10/20; công thức máu trùm; **máu trùm tính lại**: Ngư Tinh 7.500, Cáo Ba Đuôi 1.700, Hồ Tinh 8.000, Rết Tinh 2.100, Mộc Tinh 6.800 (Thuồng Luồng giữ 1.200); ví dụ §11 sửa theo 16 lần chọn | 02 §11, §11.1, 03 §6 |
| Thiếu sát thương chạm của trùm | Bảng chạm theo mảnh; `manh[].cham` | 03 §6, 07 §5 |
| Công thức thiếu hệ số | Quy ước cộng/nhân; V, M, T; Hóa Rồng/hộ vệ/DoT có nhân W, C hay không; tốc đánh, tốc chạy, Long Khí | 02 §11 |
| Phòng 1 và bể sơ đồ | `so_do_phong_1`; "không trùng 5 sơ đồ chiến đấu gần nhất" | 02 §1.1, 03 §3.1, 07 §5–6 |
| Test sơ đồ áp sai cho Miếu/Chợ/trùm | Luật theo `loai`; id `c0_huong_dan`, `chung_mieu`, `chung_cho`; phòng trùm không có cửa | 07 §6, 03 §3.1 |
| Trường `ho_so.json` thiếu | Bảng khóa + kiểu đầy đủ; mẫu chuẩn `tests/ho_so/trong.json` | 04 §8 |
| Danh sách asset thiếu | §3.9 hiệu ứng/giao diện bổ sung; bóng 4 cỡ; phông số `phong/so.png + so.fnt`; vòng cần vẽ bằng `draw_arc` | 06 §1, §3 |
| Tiêu chí mốc không đo được | Ngưỡng M3 (4), M4 (5); phiếu điểm 0/4/7/10; danh sách 32 màn chụp; cờ chuỗi lượt; chỉ tiêu `trong_so_bot`; `hoan_hao` ở Ác Mộng | 08 §1, 07 §9.3, §9.7, 05 §10, 02 §13 |
| Tên/id lệch | Tên theo 04; `rong_som` → `rong_gian` "Rồng giận"; kỹ năng trung tính `tr_`; `tt_long_mach` → `tr_hoi_rong` "Hơi Rồng"; vòng 1 Mặt Trống "vòng tròn tiếp tuyến" | 02 §3, §7, §9; 01 §4 |
| Đòn Ác Mộng không có chỗ trong chu kỳ | Chu kỳ Ác Mộng hoặc "gắn vào X" cho từng trùm; định dạng `ac_mong_them` | 03 §3–5, 07 §5 |
| Luật biên | 02 §14 mới | 02 §14 |
| `gia` của bầy, `uu_tien`, điểm `h` | `gia` theo đơn vị hiện; `uu_tien` = trọng số ×3 (+ loại điểm); Khỉ cần ≥ 3 `h` | 02 §8, 03 §2, 07 §6 |
| Thưởng Ác Mộng mâu thuẫn; hệ số chương | 100 ngọc mỗi chương, chương 3 thêm Hắc Long; hệ số áp lúc nhặt, giá Chợ nhân theo | 02 §9, §1.3, 04 §2.1–2.2 |
| Trang văn hóa không có điều kiện 1–1 | Bảng 5 trang ↔ điều kiện | 04 §5.1 |
| Luật báo trước mơ hồ | Ba mức rõ ràng; mọi đòn hiện có đã khớp | 02 §5.1 |
| File không có chủ | Gán cho A / C / F; thêm `src/run/` | 08 §2, 07 §2 |
| `max_fps`, mốc đo máy thật, `--anh` | `max_fps = 0`; đo máy thật ở M5; luật đường dẫn `--anh` | 07 §4, §9.5, §10 |
| Phụ thuộc bản in LNCQ; mốc thời gian lệch | Nguồn theo thứ tự ưu tiên + phương án `sang_tao`, không chặn M4; chết phòng 11–14; bảng giờ chơi chuẩn 04 §9 | 03 §1.3, 08 §3, 01 §5, 02 §13, 05 §7.1 |
| Lời kết chương 3 có thể đảo ngược tích | Viết lại t6, bỏ "dân dựng đền thờ"; thêm ⚠ (loại cây, ai đuổi, Xương Cuồng, địa danh); chương 3 đổi tên "Rừng Thiêng", bỏ "Phong Châu" | 03 §1.3, §5, §7; 01 §2, §4; README |
| Quảng cáo nhân đôi = bán tốc độ | **+50%**, 1/lượt cho mọi người kể cả người mua gói; mốc tiến độ tính cho người không xem; bot đo lệch ≤ 35% | 04 §2.1, §7.1, §9, 02 §13 |
| Families Policy | Bỏ lý do "để tránh"; quảng cáo PG + chặn nhóm nhạy cảm; listing không nhắm trẻ em; phương án đối tượng hỗn hợp | 01 §3, 04 §7.1, 07 §11, 08 §4 |
| Bóng giả Hồ Tinh vô nghĩa | Dấu hiệu bản thật là đuôi lửa cáo (đọc được ở nền đêm/Ác Mộng, có kiểm ảnh); bóng giả trúng đòn thì nổ lửa và hồi máu trùm | 03 §2.2, §4.2–4.3, 06 §1, 07 §9.5 |
| Mặt nạ cáo kiểu Nhật | Danh sách cấm hình ảnh + cổng duyệt M3; Hồ Tinh hóa người mặc áo lông chim Đông Sơn | 06 §4, 03 §1.4, 08 M3 |
| Tên gói "Hội Lạc Hồng" | Đổi thành **Ấn Thủy Phủ**, id `llq_an_thuy_phu` | 04 §6–7, 05 §4.11–4.12, 07 §11, 08 §4, README |
| Onboarding không dạy vạch đỏ | Bước 3b Cá Kiếm, dải chữ chặn đạn, "Bị hạ bởi" + mẹo ở Kết quả | 05 §7.1, §4.8 |
| Nhãn cố định *Tương truyền* | Nhãn `chua_doi_chieu` (release lỗi nếu còn) và `khao_co`; tranh đọc nhãn riêng; lịch t1–t2 trước M2 | 03 §1.2–1.3, 05 §4.13, 07 §9.1, 08 |
| Mô tả store | Bỏ Bạch Long Vĩ tới khi xác nhận; câu tiếng Anh "Son of a dragon princess of the sea"; vào danh sách khóa lời M4 | 01 §1, 08 §3 |
| Nhạc chương 3 dùng nhạc cụ Tây Nguyên | Chiêng Mường + trống đồng + sáo; bỏ t'rưng | 06 §7 |
| Hồi sinh ở thử thách ngày chỉ bằng ngọc | Bỏ bảng Hồi sinh? ở thử thách ngày | 02 §9–10, 04 §7.1 |
| "Vỏ sò là tiền thật"; tt22 | Bỏ câu khẳng định; sprite ốc tiền; tiếng Anh "Shells"; tt22 "Người mê truyền thuyết"; trang mở đầu "Về những truyền thuyết này" | 04 §2, §5, 06 §3.2, 05 §9 |
| Giẫm lên trống đồng | Trống là vật thể trên giá, đánh bằng dùi | 03 §1.4, §5.3, 06 §3.1, §3.5, 07 §6 |
| Bảng thuật ngữ tiếng Anh | Giữ dấu "Lạc Long Quân" trong game; "the East Sea", cấm "South China Sea" + test grep | 05 §9, 07 §9.1 |
| Chết ở trùm phải chơi lại 19 phòng | **Luyện trùm** trong Thư Tịch, không thưởng | 02 §9, 04 §5.1, 05 §2, §4.11, 01 §5, 08 M4 |

### 7.2. Bác hoặc làm khác đề xuất

| Đề xuất | Quyết định | Lý do |
|---|---|---|
| Đổi tiền tệ thành "Ốc Tiền" | **Giữ tên "Vỏ Sò"**, sửa phần còn lại (hình ốc tiền, tiếng Anh "Shells", bỏ câu khẳng định, trang Thư Tịch "Ốc tiền" nhãn `khao_co`) | "Tiền vỏ sò" là cách nói quen của người Việt, dễ hiểu ngay; người rà soát cũng chấp nhận phương án này. Đổi tên ở hàng trăm chỗ không thêm giá trị bằng việc sửa lời khẳng định sai |
| Rìu Xéo: hồi đòn bắt đầu khi rìu về tay | Bác. Hồi đòn tính từ lúc ném, chỉ chặn ném lại khi rìu chưa về | Đề xuất làm chu kỳ ≈ 2,2 s (1,28 + 0,93), Rìu thành vũ khí yếu nhất; luật "một loạt rìu bay cùng lúc" đã đủ trả lời câu hỏi |
| Tự ngắm bỏ qua bóng giả (rà soát luật biên) / tự ngắm ưu tiên quái có bóng (rà soát Hồ Tinh) | Bác cả hai. Bóng giả được ngắm như quái thường, nhưng bắn trúng có hậu quả (nổ lửa, hồi máu Hồ Tinh) | Bỏ qua bóng giả thì cơ chế biến mất; ưu tiên bản thật thì máy chơi thay người. Hậu quả khi bắn nhầm buộc người chơi *di chuyển* để bản thật là mục tiêu gần nhất — đúng điều khiển một ngón |
| Bốn trống: (a) sáng tới khi đủ + đòn "Rễ dập trống"; (c) chỉ cần 3/4 | Chọn (b) đặt lại vị trí **và** tăng thời gian sáng 12 → 18 s, cho Hóa Rồng đánh trống | (a) thêm một đòn mới cần báo trước và cân bằng; (c) làm mất hình ảnh "đánh đủ bốn trống". (b) giữ luật cũ, đường đi còn ≈ 6 s, đủ né |
| Phòng 1: hoặc 01 ra khỏi bể (M1 ≥ 7 sơ đồ), hoặc 01 chỉ trong bể | Phương án thứ ba: phòng 1 luôn là 01 **và** 01 vẫn trong bể cho các phòng sau | Giữ phòng 1 dễ cho người mới mà không phải nâng tiêu chí M1; với 6 sơ đồ, luật "không trùng 5 gần nhất" vẫn thỏa |
| Quảng cáo chỉ nhân phần "Đường xa" + "Thắng chương" | Chọn +50% toàn bộ vỏ sò mang về, 1/lượt | Một con số dễ hiểu trên nút; +50% đủ hạ chênh lệch xuống mục tiêu ≤ 35% (bot kiểm, chỉnh nếu không đạt) |
| `max_ad_content_rating = G` | Chọn **PG** + chặn nhóm nhạy cảm | Game 12+ có bạo lực giả tưởng; G làm giảm mạnh lượng quảng cáo có sẵn mà không an toàn hơn đáng kể so với PG + chặn nhóm. Nếu chuyển sang đối tượng hỗn hợp thì người dưới 13 nhận G (08 §4) |
| Bỏ hẳn hồi sinh ở thử thách ngày | Đồng ý bỏ bảng Hồi sinh?, nhưng **giữ** ô Mặt Trống "Long Mạch Hộ Mệnh" | Ô này chơi ra được, ai cũng có thể có; thử thách ngày vẫn dùng toàn bộ Mặt Trống |
| Hồ Tinh hóa người: "áo dài trắng" | Dùng **áo lông chim trắng kiểu Đông Sơn** | Áo dài là trang phục muộn hơn rất nhiều, đặt vào thời truyền thuyết là lỗi thời đại |
| "Biển Đông → the Eastern Sea" | Dùng **"the East Sea"** | Cách gọi tiếng Anh chính thức của Việt Nam, người chơi Việt quen |
| Biểu tượng riêng cho từng thành tựu | 8 biểu tượng nhóm dùng chung | 25 biểu tượng riêng tốn công vẽ mà không giúp đọc hơn; mỗi thành tựu đã có tên và mô tả |
| Tên gói "Lễ vật Long Cung" / "Gói Người Đi Biển" | Chọn "Ấn Thủy Phủ" | Gắn với lời t7 ("về thủy phủ"), ngắn, nghe như một vật phẩm trong thế giới game, không gợi "mua danh phận" |
| Thêm 1 trang Thư Tịch "Về những truyền thuyết này" (thành 31 trang) | Làm thành **trang mở đầu không đánh số** | Giữ 30 trang để không đổi thưởng ngọc mỗi 10 trang và thành tựu tt22 |
