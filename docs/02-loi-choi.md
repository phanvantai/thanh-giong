# 02 — Lối chơi

Đơn vị: khoảng cách tính bằng **điểm ảnh logic** (px, theo khung gốc 270 × 480; 1 ô = 16 px), thời gian bằng giây (s), tốc độ px/s.
Mọi con số ở đây là **số khởi điểm**: nằm trong `assets/data/*.json` (07 §5), cân bằng lại bằng bot (07 §9) và lượt chơi thử của chủ dự án.
Mô phỏng chạy bước cố định **60 bước/giây**.

## 1. Vòng lặp

| Vòng | Thời lượng | Nội dung |
|---|---|---|
| Ngắn | 30–45 s | Vào phòng → quái hiện có vòng báo trước 0,6 s → né và bắn → sạch phòng: cửa đồng mở, vỏ sò bay về người → chọn 1 trong 3 kỹ năng → đi vào cửa |
| Vừa | 12–15 phút | Một **lượt chơi** = một chương 20 phòng, kết bằng trùm. Chết là mất toàn bộ kỹ năng của lượt; **giữ** vỏ sò đã nhặt |
| Dài | nhiều ngày | Khắc Mặt Trống Đồng, nâng vũ khí, mở chương sau, Ác Mộng, thử thách ngày, Thư Tịch, thành tựu (04) |

### 1.1. Thứ tự phòng (cố định, mọi chương)

| Phòng | Loại | Sau khi xong |
|---|---|---|
| 1–4 | Chiến đấu: phòng 1 một đợt, 2–4 hai đợt (29/10 story 007) | Chọn 1 trong 3 kỹ năng |
| 5 | **Miếu** | Chọn: hồi 40% máu tối đa **hoặc** 1 Thần khí ngẫu nhiên chưa có |
| 6–9 | Chiến đấu, 2 đợt | Chọn kỹ năng |
| 10 | **Trùm phụ** | Chọn kỹ năng, cả 3 thẻ bậc Quý trở lên; hồi 20% máu |
| 11 | **Chợ phiên** (Ông Lão Chài) | Tiêu vỏ sò nhặt trong lượt (§1.3) |
| 12–14 | Chiến đấu, 3 đợt | Chọn kỹ năng |
| 15 | **Miếu** | Như phòng 5 |
| 16–18 | Chiến đấu, 3 đợt | Chọn kỹ năng |
| 19 | **Phòng tinh anh**: 3 đợt, 80% quái là Tinh Anh | Chọn kỹ năng |
| 20 | **Trùm chương** | Thắng lượt: tranh kết chương, màn kết quả |

Mỗi lượt có **16 lần chọn kỹ năng** (14 phòng chiến đấu + phòng 19 + trùm phụ) và 2 lần ở Miếu.
Phòng 1 luôn dùng sơ đồ `so_do_phong_1` của chương (`c{n}_01`, dễ). Các phòng chiến đấu khác (2–4, 6–9, 12–19) lấy ngẫu nhiên (luồng RNG `map`)
trong 12 sơ đồ của chương, **gồm cả 01**, với luật: không trùng **5 sơ đồ chiến đấu gần nhất** (07 §6). Miếu, Chợ, trùm phụ, trùm dùng sơ đồ riêng.

### 1.2. Nhịp một phòng chiến đấu

1. Màn chuyển (mờ đen 0,3 s). Người chơi đứng ở giữa mép dưới phòng (ô `P` của sơ đồ).
2. Quái của đợt 1 hiện: vòng sáng tại chỗ 0,6 s, trong lúc đó quái **không gây sát thương và không nhận sát thương**.
   Phòng 1–4: mỗi quái mới hiện chờ thêm `hien_quai.tre_don_dau` (1,0 s) mới ra đòn đầu (vẫn đi, chạm vẫn đau; trùm không áp dụng) — story 001 lượt 3: người mới mất máu khi chưa kịp nhìn.
   Không điểm hiện nào cách người chơi dưới **48 px** (bỏ điểm đó, lấy điểm khác của sơ đồ).
3. Phòng nhiều đợt (2–4, 6–9, 12–19): đợt kế hiện khi **hết quái** của đợt trước rồi **nghỉ 2 s** (khoảng thở: đạn tan dần, người chơi
   đứng lại chỗ), hoặc sau **12 s** kể từ đợt trước, tùy cái nào đến trước; phòng 19: còn ≤ 1 quái + nghỉ 1 s, hoặc sau 10 s
   (`ngan_sach.json › dot_ke_theo_phong`). 29/10 tối (story 007): trước đó chỉ phòng 12–19 có đợt 2, hiện khi còn ≤ 2 quái hoặc sau 6 s —
   phòng chiến đấu trung vị 20–24 s, lượt thắng 8–12 phút, dưới §13; đo ở `bao-cao/2026-10-29-nhip-story007.md`.
4. Hết quái (gồm quái phụ như Ốc Con) → **khoảnh khắc thở**: đạn địch còn trên màn tan, nhạc giảm 6 dB trong 2 s, cửa đồng ở mép trên mở (tiếng chiêng), mọi vỏ sò
   trên sàn bay về người chơi theo đường cong trong 0,6 s.
5. 0,4 s sau khi hút xong: 3 thẻ kỹ năng lật ra (05 §4.5). Chọn xong → đi vào cửa (chạm cửa là sang phòng).

### 1.3. Chợ phiên (phòng 11)

Ông Lão Chài bày 3 món, mỗi món mua tối đa 1 lần, trả bằng **vỏ sò nhặt trong lượt này** (số đó bị trừ khỏi phần mang về):

| Món | Giá |
|---|---|
| 1 kỹ năng ngẫu nhiên bậc Quý (chọn 1 trong 2 thẻ) | 60 |
| Hồi 30% máu tối đa | 40 |
| +1 lượt đổi thẻ trong lượt này | 30 |

Giá trên là của chương 1 Thường; giá thật = giá × hệ số chương × hệ số Ác Mộng, đúng như vỏ sò nhặt được (04 §2.1), nên sức mua ở mọi chương như nhau.
Mặt Trống ô "Bạn Chài" giảm giá (04 §3). Trung bình người chơi có ≈ 110–150 vỏ sò khi tới phòng 11 (chương 1 Thường).

## 2. Điều khiển chạm

### 2.1. Cần điều khiển nổi

| Thông số | Giá trị |
|---|---|
| Vùng nhận chạm | Toàn màn hình **trừ** dải HUD trên cùng (**40 px** tính từ mép trên vùng an toàn, 05 §3) và ô nút tạm dừng |
| Gốc cần | Đặt tại chỗ ngón cái chạm xuống |
| Bán kính R | **28 px** (≈ 112 px vật lý trên máy 1080p); Cài đặt chỉnh 24–40, bước 2 |
| Vùng chết | 3 px |
| Tốc độ | `hệ_số = clamp((d − 3) / (0,6R − 3), 0, 1)`; đạt tốc tối đa khi kéo tới 60% R |
| Kéo quá R | Gốc trượt theo ngón để núm luôn cách gốc đúng R (cần "đi theo" ngón) |
| Tăng tốc / dừng | Đạt tốc độ mục tiêu sau 0,06 s; nhả tay thì dừng trong 0,04 s (gần như dừng ngay để né chính xác) |
| Hiện cần | Gốc + núm mờ (alpha 0,45) khi đang chạm; Cài đặt có "Ẩn cần" |
| Nhiều ngón | Chỉ ngón chạm đầu tiên điều khiển; ngón khác bỏ qua |

### 2.2. Thả tay là đánh

- Người chơi coi là **đứng yên** khi không có chạm điều khiển, hoặc hệ số tốc = 0 (trong vùng chết).
- Đứng yên liên tục **0,08 s** thì bắt đầu tự đánh. Mỗi đòn có **0,10 s ra tay** (hoạt cảnh giơ lao). Di chuyển trong lúc ra tay thì **hủy** đòn đó
  (không tốn thời gian hồi). Đạn đã rời tay thì bay tiếp.
- Thời gian hồi đòn (`1 / tốc_đánh`) **vẫn chạy trong lúc chạy**, nên dừng lại là bắn ngay nếu đã hồi xong.
- **Chọn mục tiêu** (mỗi đòn chọn lại): quái gần nhất **có đường bắn thẳng** (tia trên lưới ô không cắt ô tường); không có thì quái gần nhất.
  Điểm yếu đang mở (miệng Ngư Tinh, lõi Mộc Tinh khi phá giáp) luôn được ưu tiên nếu có đường bắn. Quái đang hiện (0,6 s đầu) và bóng giả
  đang tan (0,2 s sau khi trúng) không được chọn. Bóng giả còn nguyên (Hồ Ly, Cáo Ba Đuôi, Hồ Tinh pha 2) **được chọn như quái thường**:
  bắn trúng thì nó tan và nổ lửa cáo (03 §2.2, §4.3), nên người chơi phải đứng sao cho bản thật là mục tiêu gần nhất.
- **Trùm ghép mảnh** (Thuồng Luồng, Ngư Tinh, Cáo Ba Đuôi, Hồ Tinh, Rết Tinh, Mộc Tinh) là **một** mục tiêu: điểm ngắm là **mảnh chính**
  (đầu chuỗi; thân Cáo/Hồ Tinh/Mộc Tinh) nếu có đường bắn, không thì đốt gần nhất có đường bắn, không nữa thì mảnh chính. Đuôi và đốt không phải
  mục tiêu riêng. **Mỗi viên đạn gây sát thương cho cùng một trùm tối đa một lần** (đạn xuyên qua nhiều đốt vẫn tính một lần, lấy hệ số của mảnh trúng
  đầu tiên); Rìu Xéo tối đa 2 lần (đi, về) như với quái thường (07 §8, `Chain`).

### 2.3. Chạm đúp (Hóa Rồng)

Chỉ nhận khi **thanh Long Khí đầy**; chưa đầy thì bỏ qua (thanh rung nhẹ 0,15 s để báo). Luật nhận diện chặt để không bấm nhầm khi người chơi
nhấc ngón và đặt lại liên tục:

1. Mỗi lần chạm là một **cú gõ**: thời gian giữ ≤ **150 ms** và xê dịch ≤ **6 px**.
2. Cú gõ thứ hai chạm xuống trong vòng **250 ms** sau khi cú thứ nhất nhấc lên, cách điểm cú thứ nhất ≤ 24 px.
3. Giữa hai cú không có lần kéo nào vượt vùng chết.

Cài đặt **"Hóa Rồng tự động"**: bật thì Hóa Rồng tự kích hoạt khi thanh đầy và có ≥ 3 quái trong 96 px hoặc đang đánh trùm.

**Cửa sổ bảo vệ khi hết rồng:** Long Quân hiện lại có **1,0 s bất tử** (`nguoi_choi.long_khi.bat_tu_sau_hoa_rong`, bảng §3), lớn hơn mức tối thiểu
0,4–0,5 s mà chơi thử M1 lượt 1 đề nghị. Trong lúc đó vẫn nhấp nháy (không ẩn hình, §12), để người chơi định hướng lại chỗ vừa đáp xuống.
**Chỗ đáp ở phòng trùm** (chơi thử M1 lượt 2): Long Quân đáp cách mép nước sâu và mọi mảnh trùm **≥ 48 px** (`long_khi.dap_cach_trum`);
đầu rồng hết ở chỗ gần hơn thì Long Quân được kéo về ô đi được gần nhất đủ xa — không đáp sát mép hồ, đúng chỗ Thuồng Luồng trồi / quét đuôi.

### 2.4. Bàn phím (kiểm thử trên máy tính)

WASD / phím mũi tên: đi 8 hướng tốc tối đa · Space: Hóa Rồng · Esc: tạm dừng · 1/2/3: chọn thẻ 1/2/3 · F12: chụp ảnh (bản dev).
Bàn phím, chạm thật, kịch bản chạm và bot đều đi qua lớp `InputSource` (07 §7).

### 2.5. Rung

Bật/tắt trong Cài đặt (mặc định bật). Trúng đòn: 15 ms; Hóa Rồng: 30 ms; trùm chết: 40 ms. Không rung khi bắn.

## 3. Long Khí và Hóa Rồng

| Thông số | Giá trị |
|---|---|
| Thanh Long Khí | 0–100, giữ qua các phòng trong lượt; đầu lượt = 0 (Mặt Trống ô "Rồng Thức" +20/+40) |
| Tăng | +3/s khi đang ở trạng thái tự đánh và còn quái sống; +2 mỗi lần "Né!" (nội nghỉ 0,5 s); +4 mỗi Tinh Anh bị hạ. Mọi nguồn nhân `(1 + Σ%nhanh)` (§11) |
| Thời gian đầy | ≈ 33 s đứng đánh (2–3 phòng) |
| Phòng trùm phụ, trùm | Vào phòng thì Long Khí = max(hiện tại, 50) |
| Thời lượng | **3,0 s** (+0,5 s mỗi lần lấy kỹ năng Hơi Rồng; Mặt Trống ô "Rồng Lâu" +0,5 s). Chơi thử M1 lượt 2: 2,0 s quá ngắn, không thành cao trào |
| Di chuyển | Thành rồng nước dài 4 đốt, tốc 170 px/s, lái bằng cần; không chạm cần thì tự lao về chỗ đông quái nhất (tính lại mỗi 0,3 s). Trượt dọc tường, không xuyên tường |
| Sát thương | 150% ATK mỗi 0,25 s lên mỗi quái chạm vào (bán kính 14 px); kết thúc bằng sóng nước **nổ tại chỗ đáp** đúng bước hiện lại, bán kính 64 (phòng có trùm 120 — lượt 4) gây 400% ATK, đẩy quái thường ra 24 px, xóa đạn địch trong bán kính ("Cú Đáp Rồng", story 001 lượt 3, 27/10; trước: 40 px, 300% ở đầu rồng — chỗ đáp cách quái ≥ 40 px nên gần như không trúng). Không nhân hệ số vũ khí, không chí mạng (§11). Đầu rồng chạm trống đồng của Mộc Tinh thì đánh trống (03 §5.3) |
| Phòng thủ | Bất tử; xóa đạn địch trong bán kính 16 px quanh đầu rồng; thêm 1,0 s bất tử sau khi kết thúc (để thoát khỏi thân trùm / bầy quái mà rồng vừa lao vào) |
| Trong lúc hóa | Không tự đánh bằng vũ khí; kỹ năng hộ vệ (rắn, chim, rùa) vẫn chạy |

Dùng chung hệ thống "chuỗi đốt" với Ngư Tinh, Thuồng Luồng, Rết Tinh (07 §8).

## 4. Chiến đấu cơ bản

### 4.1. Chỉ số gốc Lạc Long Quân

| Chỉ số | Giá trị |
|---|---|
| Máu tối đa | 100 |
| Công (ATK gốc) | 10 |
| Tốc đánh gốc | 1,2 đòn/s (nhân hệ số vũ khí) |
| Tốc chạy | 72 px/s (băng ngang sàn 224 px ≈ 3,1 s) |
| Chí mạng | 5%, sát thương chí mạng ×2,0 |
| Hitbox nhận đạn | Tròn bán kính **4 px** (hình 24 × 24, cố ý rộng lượng) |
| Hitbox va tường | Tròn bán kính 5 px |
| Bất tử sau khi trúng | 0,6 s (nhấp nháy 10 Hz); đòn **≥ 15** sát thương: **1,0 s** (`bat_tu_sau_trung_nang`, `nguong_trung_nang`) — đủ để vòng đạn tỏa ra từ cùng chỗ vượt qua người (chơi thử M1 lượt 2: trồi −20 rồi vòng đạn −8 trong < 1 s) |
| Giảm sát thương | 0%, trần tổng **60%** |

### 4.2. Va chạm và tường

- Không dùng engine vật lý: tròn–tròn cho đạn/thân, tròn–lưới ô cho tường (07 §8).
- **Tường chặn đạn của cả hai bên.** Ô `#` (tường, cột đá) chặn đi và chặn đạn; ô `~` (nước sâu, vực) chặn đi nhưng **không** chặn đạn;
  ô `^` (gai) không chặn, đứng lên mất 8 sát thương mỗi 0,5 s (chương 3: 12). Quái bay (Sứa Lửa, Dơi, Ong) bay qua `~` và `^`, không qua `#`.
- Quái chạm thân người chơi gây **sát thương chạm** của nó (bảng quái, 03) rồi người chơi vào bất tử 0,6 s.

### 4.3. "Né!"

Đạn trúng khi khoảng cách tâm–tâm ≤ `4 + r_đạn` (4 = hitbox người chơi). Đạn địch đi qua với khoảng cách nhỏ nhất ≤ `4 + r_đạn + đệm_né`
(**đệm_né = 6 px**, Mặt Trống "Nước Lách" 8 / 10) mà không trúng → chữ "Né!" 16 px xanh ngọc viền mực (bằng số sát thương, story 001 lượt 3: trước là chữ nhỏ không ai thấy) + vòng chớp 6 px 0,1 s, +2 Long Khí, tiếng "xẹt" nhẹ.
Mỗi viên đạn chỉ tính một lần; nội nghỉ 0,5 s. Không tính "Né!" khi đang bất tử hoặc đang Hóa Rồng.

### 4.4. Trạng thái

| Trạng thái | Tác dụng | Ghi chú |
|---|---|---|
| Chậm | Giảm tốc chạy và tốc bắn của quái theo % | Trần 50% (trùm 25%); không cộng dồn, lấy giá trị lớn nhất, làm mới thời gian |
| Cháy | Sát thương mỗi 0,5 s | Không cộng dồn lớp; làm mới thời gian, lấy hệ số lớn nhất |
| Độc | Sát thương mỗi 1 s | Như Cháy; Cháy và Độc tồn tại cùng lúc được |
| Trói | Không di chuyển, vẫn bắn | Trùm tối đa 0,3 s; mỗi mục tiêu nội nghỉ 3 s |
| Choáng | Không làm gì | Trùm chỉ bị choáng bởi cơ chế trùm (sắt nung, trống) |

## 5. Luật đọc được (bắt buộc, có test)

1. Báo trước (vạch, vòng, bóng, chớp sáng), tính trên sát thương trước nhân độ khó:
   - Đòn của **trùm chương** gây > 15 sát thương: báo ≥ **0,6 s**.
   - Mọi đòn khác gây > 15 (quái thường, trùm phụ): báo ≥ **0,45 s**.
   - Mọi đòn ≤ 15 **có** báo trước: báo ≥ 0,45 s (đòn ≤ 15 được phép không báo; Thuồng Luồng A nay có vạch 0,6 s — chơi thử story 001 lượt 1, 27/10: mất máu không rõ nguồn).
   Sát thương chạm thân không cần báo trước, nhưng mảnh/quái có sát thương chạm > 15 phải chạy ≤ 40 px/s (Mộc Nhân, Mộc Tinh pha 3) hoặc chỉ gây
   chạm trong đòn đã báo (húc, vồ). Sát thương chạm của từng trùm và từng mảnh ở 03 §6.
2. Đạn địch dùng **2 màu lõi dành riêng** (hồng tươi, xanh chanh) không có trong bảng màu nền, có viền sáng 1 px (06 §2), vẽ ở lớp trên cùng (trên quái, dưới HUD).
3. Tốc đạn quái thường ≤ 110 px/s, trùm ≤ 140 px/s (Ác Mộng nhân 1,2 nhưng trần 130 / 160).
4. Trần số đạn địch cùng lúc: chương 1 = **30**, chương 2 = **45**, chương 3 = **60** (đòn mới bị cắt bớt viên nếu chạm trần).
5. Quái đang hiện (0,6 s) không gây sát thương. Không hiện trong 48 px quanh người chơi.
6. Ảnh chụp mọi trận trùm thu nhỏ 50% vẫn phân biệt được đạn địch với nền (07 §9.5).
7. Số quái sống cùng lúc tối đa 12 (không kể Ong và quái phụ; tổng thực thể ≤ 16).

## 6. Vũ khí

Mang 1 vũ khí mỗi lượt, chọn trước khi vào lượt (05 §4.3). "Đòn chính" = một lần vũ khí ra đòn (có thể nhiều tia do kỹ năng).

| id | Vũ khí | Hệ số sát thương | Hệ số tốc đánh | Đạn | Đặc tính cấp 3 | Đặc tính cấp 5 | Mở khóa |
|---|---|---|---|---|---|---|---|
| `lao_dong` | Lao Đồng | ×1,3 | ×0,85 | Bay thẳng 220 px/s, **xuyên 1** quái (trúng tối đa 2) | Xuyên 2 | Đòn chí mạng +50% sát thương | Có sẵn |
| `no_dong` | Nỏ Đồng | ×0,7 | ×1,5 | Bay thẳng 280 px/s | +5% chí mạng | Mỗi đòn chính thứ 3 bắn 2 tên song song | Thắng chương 1 (Thường) |
| `riu_xeo` | Rìu Xéo | ×1,1 | ×0,9 | Bay vòng cung ra 96 px rồi quay về tay, 150 px/s; xuyên mọi quái, mỗi quái trúng tối đa 2 lần (đi, về); chạm tường thì quay về ngay; chỉ một loạt rìu bay cùng lúc (§14) | Tầm +24 px | Khi quay về nảy sang 1 quái khác trong 48 px | Thắng chương 2 (Thường) |
| `long_chau` | Long Châu | ×0,8 | ×1,0 | Cầu nước 160 px/s tự tìm mục tiêu (quay tối đa 180°/s), làm chậm 15% 1 s | Chậm 25% | Nảy sang 2 mục tiêu nữa (mỗi lần −20%) | Thắng chương 3 (Thường) |

Mỗi cấp vũ khí (2–5) +8% sát thương (cấp 5 = ×1,32). Giá nâng ở 04 §4.
Tương tác kỹ năng: Đa Tia/Bắn Chéo/Bắn Ngược áp cho mọi vũ khí; Nảy Tường với Rìu Xéo đổi thành +16 px tầm mỗi lần lấy; Xuyên Giáp với Rìu Xéo
và Long Châu đổi thành +15% sát thương.

## 7. Kỹ năng trong lượt

### 7.1. Luật rút thẻ

- Mỗi lần chọn: rút 3 thẻ **khác nhau**; mỗi ô thẻ rút bậc trước: **Thường 62% · Quý 30% · Thần 8%** (Mặt Trống ô "Thiên Cơ" +4% lấy từ Thường).
  Bậc Thần = Song Kỹ đang đủ điều kiện; không có thì ô đó rút bậc Quý. Trong bậc, rút theo trường `trong_so` (mặc định 10).
- Kỹ năng đã đủ số lần chồng tối đa thì không xuất hiện nữa. Kỹ năng chưa mở khóa (§7.3) không xuất hiện.
- Trùm phụ: 3 thẻ đều bậc Quý trở lên.
- **Lượt đầu tiên** trong đời người chơi: lần chọn ở phòng 0 là bộ cố định *Đa Tia · Tốc Đánh · Máu Cây* (mang sang lượt 1, §14); phòng 2 có ít nhất 1 thẻ Quý.
- **Đổi thẻ**: rút lại cả 3 thẻ. Thứ tự dùng: hết **lượt miễn phí** trước (1 gốc + Mặt Trống "Gieo Quẻ" + mua ở Chợ + lượt dự trữ từ rương ngày),
  rồi mới tới **1 lượt trả phí** mỗi lượt chơi (quảng cáo thưởng hoặc 10 Ngọc Trai, không cả hai). Tổng tối đa **4** lần đổi mỗi lượt chơi (§14).
- Trên mỗi thẻ có biểu tượng hành (06 §4.6). Thẻ mà nếu lấy sẽ làm đủ một cặp tương sinh có thêm dấu nối sáng "→ Song Kỹ".

### 7.2. Danh sách 30 kỹ năng

Cột "Mỗi lần lấy" mô tả hiệu ứng một lần chồng; "Chồng" là số lần lấy tối đa. ATK = công hiện tại (§11).

**Kim** (đòn bắn)

| id | Tên | Bậc | Chồng | Mỗi lần lấy |
|---|---|---|---|---|
| `kim_da_tia` | Đa Tia | Thường | 3 | +1 tia song song phía trước (cách 6 px); sát thương mọi tia của đòn chính ×0,65 (nhân dồn) |
| `kim_ban_cheo` | Bắn Chéo | Thường | 2 | Lần 1: +2 tia ±30°; lần 2: +2 tia ±60°. Tia chéo 50% sát thương (20/10 M2: từ 70%, `ky_nang.json`) |
| `kim_ban_nguoc` | Bắn Ngược | Thường | 1 | +1 tia phía sau lưng, 120% sát thương |
| `kim_xuyen_giap` | Xuyên Giáp | Quý | 1 | Đạn xuyên mọi quái, mỗi lần xuyên −30% sát thương (tối thiểu 40%); xuyên khiên Yêu Binh và vỏ Cua Đá |
| `kim_lien_xa` | Liên Xạ | Quý | 2 | Mỗi đòn chính bắn thêm một loạt y hệt sau 0,12 s, loạt thêm 25% sát thương |

**Thủy** (khống chế)

| id | Tên | Bậc | Chồng | Mỗi lần lấy |
|---|---|---|---|---|
| `thuy_song_cham` | Sóng Chậm | Thường | 2 | Trúng làm Chậm 20% (lần 2: 35%) trong 1,5 s |
| `thuy_ne_don` | Thủy Độn | Thường | 2 | 22% né đòn (lần 2: 35%); né thì không mất máu, hiện "Độn!" |
| `thuy_nay_tuong` | Nảy Tường | Quý | 2 | Đạn nảy khỏi tường 2 lần (lần 2: 3), nảy không giảm sát thương |
| `thuy_ran_nuoc` | Rắn Nước | Quý | 2 | 1 rắn nước bơi vòng bán kính 26 px quanh người (1 vòng/1,6 s), chạm quái 70% ATK (mỗi quái tối đa 1 lần/0,4 s); lần 2 thêm 1 rắn đối xứng |
| `thuy_nuoc_xoay` | Nước Xoáy | Quý | 1 | Quái chết để lại xoáy bán kính 18 px trong 1,5 s: hút quái 20 px/s, 30% ATK mỗi 0,5 s |

**Mộc** (hồi phục, độc)

| id | Tên | Bậc | Chồng | Mỗi lần lấy |
|---|---|---|---|---|
| `moc_hoi_xuan` | Hồi Xuân | Thường | 3 | Sạch phòng hồi 6% máu tối đa |
| `moc_mau_cay` | Máu Cây | Thường | 3 | Máu tối đa +20% (của máu gốc + Mặt Trống) và hồi đúng lượng đó |
| `moc_gai_doc` | Gai Độc | Thường | 2 | Trúng gây Độc 25% ATK/s trong 3 s (lần 2: 35%) (20/10 M2: từ 20/30%, `ky_nang.json`) |
| `moc_hut_nhua` | Hút Nhựa | Quý | 2 | Hạ quái hồi 1,5% máu tối đa (lần 2: 2,5%); không tính trùm; mỗi phòng tối đa 15% |
| `moc_re_troi` | Rễ Trói | Quý | 1 | Trúng có 10% gây Trói 1,0 s (trùm 0,3 s) |

**Hỏa** (sát thương)

| id | Tên | Bậc | Chồng | Mỗi lần lấy |
|---|---|---|---|---|
| `hoa_lua_thieu` | Lửa Thiêu | Thường | 2 | Trúng gây Cháy 24% ATK mỗi 0,5 s trong 2 s (lần 2: 34%) |
| `hoa_hoa_khi` | Hỏa Khí | Thường | 4 | Công +12% |
| `hoa_sat_nung` | Sắt Nung | Quý | 1 | Mỗi đòn chính thứ 4 là "sắt nung": ×2,5 sát thương và gây Cháy (theo tích diệt Ngư Tinh) |
| `hoa_chim_lac` | Chim Lạc Lửa | Quý | 2 | 1 chim Lạc bay quanh; mỗi 1,6 s lao vào quái gần nhất trong 120 px: 50% ATK + Cháy; lần 2 thêm 1 chim |
| `hoa_lua_lan` | Lửa Lan | Quý | 1 | Quái đang Cháy mà chết thì nổ bán kính 24 px: 80% ATK, lan Cháy |

**Thổ** (phòng thủ)

| id | Tên | Bậc | Chồng | Mỗi lần lấy |
|---|---|---|---|---|
| `tho_khien_dat` | Khiên Đất | Thường | 2 | Có khiên chặn trọn 1 đòn; khiên hồi sau 12 s (lần 2: 8 s) |
| `tho_da_dong` | Da Đồng | Thường | 3 | Giảm 10% sát thương nhận (20/10 M2: từ 8%, `ky_nang.json`) |
| `tho_nui_vung` | Núi Vững | Thường | 1 | +40 máu tối đa và hồi 40 |
| `tho_rua_vang` | Rùa Vàng | Quý | 2 | 1 mai rùa vàng (8 × 8 px) xoay quanh bán kính 18 px (1 vòng/2 s), chặn đạn địch chạm vào; lần 2 thêm 1 mai đối xứng |
| `tho_rung_dat` | Rung Đất | Quý | 1 | Đứng yên liên tục 1,5 s thì phát sóng đất bán kính 40 px: 100% ATK, Choáng quái thường 0,4 s; nội nghỉ 4 s |

**Trung tính** (tiền tố `tr_`; tiền tố `tt` chỉ dùng cho thành tựu)

| id | Tên | Bậc | Chồng | Mỗi lần lấy |
|---|---|---|---|---|
| `tr_toc_danh` | Tốc Đánh | Thường | 4 | +15% tốc đánh |
| `tr_chi_mang` | Chí Mạng | Thường | 3 | +10% tỉ lệ chí mạng, +25% sát thương chí mạng |
| `tr_buoc_nhanh` | Bước Nhanh | Thường | 2 | +15% tốc chạy |
| `tr_hoi_rong` | Hơi Rồng | Thường | 2 | Long Khí +40% nhanh (§11); Hóa Rồng +0,5 s |
| `tr_tram_yeu` | Trảm Yêu | Quý | 1 | Quái thường còn dưới 15% máu sau đòn trúng thì chết ngay; trùm/trùm phụ nhận +12% sát thương khi dưới 30% máu |

### 7.3. Mở khóa kỹ năng

24 kỹ năng mở sẵn. 6 kỹ năng mở khi **lần đầu** hạ một trùm (ở bất kỳ độ khó nào), hiện thông báo "Kỹ năng mới vào bộ thẻ":

| Hạ lần đầu | Mở |
|---|---|
| Thuồng Luồng (trùm phụ chương 1) | `thuy_nuoc_xoay` |
| Ngư Tinh | `hoa_sat_nung` |
| Cáo Ba Đuôi | `hoa_lua_lan` |
| Hồ Tinh | `moc_re_troi` |
| Rết Tinh | `tho_rung_dat` |
| Mộc Tinh | `tr_tram_yeu` |

### 7.4. Song Kỹ tương sinh (bậc Thần)

Đủ điều kiện khi đang có **ít nhất 1 kỹ năng của mỗi hành** trong cặp. Mỗi Song Kỹ lấy 1 lần.

| id | Cặp | Tên | Hiệu ứng |
|---|---|---|---|
| `sk_kim_thuy` | Kim sinh Thủy | Mưa Bạc | Mỗi 4 s, 6 mũi nước bạc rơi xuống 6 quái (ít quái thì lặp), mỗi mũi **50% ATK** + Chậm 30% 1 s (20/10 M2, luồng C: 150% → 100% — bot 300 lượt +36 điểm, 02 §13 ±15; 20/10 sáng 100% → 50%, `song_ky.json`) |
| `sk_thuy_moc` | Thủy sinh Mộc | Rừng Ngập Mặn | Quái đang Chậm mà trúng đòn bị Trói 0,5 s (mỗi quái nội nghỉ 2,5 s); quái bị Trói nhận +25% sát thương |
| `sk_moc_hoa` | Mộc sinh Hỏa | Đuốc Rừng | Đòn chính gây Cháy và Độc nhẹ (10% ATK mỗi loại nếu chưa có mức cao hơn); quái vừa Cháy vừa Độc nhận gấp đôi sát thương theo thời gian; chết thì lây cả hai sang quái trong 32 px |
| `sk_hoa_tho` | Hỏa sinh Thổ | Dung Nham | Mỗi 4 s để lại vũng dung nham bán kính 24 px dưới chân trong 3 s: 50% ATK mỗi 0,5 s + Cháy (20/10 M2: từ 5 s / 40%, `song_ky.json`); sóng Rung Đất cũng để lại dung nham |
| `sk_tho_kim` | Thổ sinh Kim | Giáp Đồng Đông Sơn | Mỗi lần trúng đòn hoặc khiên chặn đòn: bắn 8 mảnh đồng tỏa tròn, mỗi mảnh 100% ATK; giảm thêm 10% sát thương nhận |

### 7.5. Thần khí (chỉ ở Miếu)

Miếu bày 2 lựa chọn: **Hồi 40% máu** hoặc **1 Thần khí** ngẫu nhiên chưa có. Thần khí không chồng.

| id | Tên | Hiệu ứng |
|---|---|---|
| `tk_trong_dong` | Trống Đồng | Mỗi 6 s sóng âm bán kính 64 px: 200% ATK, đẩy lùi 16 px, xóa đạn địch trong 32 px |
| `tk_vay_rong` | Vảy Rồng Mẹ | Giảm 20% sát thương nhận, +20 máu tối đa |
| `tk_chieng_dong` | Chiêng Đồng | Vào phòng, mọi quái Choáng 1,5 s (trùm: Chậm 25% 1,5 s); mỗi 10 s tiếng chiêng làm Chậm mọi quái 30% trong 2 s |
| `tk_long_chim_lac` | Lông Chim Lạc | Tốc chạy +15%, Long Khí +50% nhanh (§11) |
| `tk_ngoc_bien` | Ngọc Biển Đông | Sạch mỗi phòng chiến đấu hồi 8% máu; vỏ sò nhặt +20% |

## 8. Quái: luật chung

- Chỉ số từng quái ở 03. Máu và sát thương theo **chỉ số phòng r** (1–20) trong chương:
  `máu = máu_gốc × (1 + 0,03 × (r − 1))`, `sát_thương = st_gốc × (1 + 0,015 × (r − 1))`.
- **Ngân sách phòng** (điểm): `B(r) = 5 + 0,5 × r` (làm tròn xuống). Mỗi **đơn vị hiện** có `gia` nguyên 1–4 (03): thường là một con; quái hiện
  theo bầy thì `gia` tính cho **cả bầy** (bầy Ong Vò Vẽ 5 con = 3, bầy Cáo Lửa 2–3 con = 2). Phòng 1 đợt dùng trọn B. 29/10 tối (story 007, nhịp phòng — `ngan_sach.json › chia_dot_theo_phong`, chương có bảng riêng cùng khóa
  ở `chuong.json` thì thắng): phòng 2–4 và 6–9 hai đợt **70% / 60%** (chương 2: 80 / 70% cả hai dải; chương 3: 90 / 80% ở 2–4, 80 / 70% ở 6–9 —
  quái chương 2–3 chết nhanh hơn); phòng 12–18 ba đợt **60 / 55 / 50%** (165% B; trước: hai đợt 90 / 80%, 20/10 M2); phòng 19 ba đợt, mỗi
  đợt **70%** B(19) (trước hai đợt B(19)). `chia_dot` 90 / 80% còn dùng cho phòng 2 đợt không có hàng nào. Bảng đợt của từng sơ đồ phòng chỉ định loại quái được phép và vị trí hiện (07 §6).
- Trọng số rút loại quái mặc định 10; `uu_tien` của sơ đồ nhân trọng số loại đó (mặc định ×3) và có thể chỉ định loại điểm hiện (07 §6).
- **Tinh Anh** (biến thể chung, không vẽ riêng): máu ×2,5, sát thương ×1,3, tốc ×1,1, mỗi loạt đạn +1 viên (quạt) hoặc +4 viên (tỏa tròn),
  shader viền vàng nhấp nháy + hào quang. Rơi thêm 5 vỏ sò và +4 Long Khí. Quái phụ (Ốc Con, Mầm Gỗ) và quái do trùm gọi ra (Cá Kiếm, Cáo Lửa,
  Mầm Gỗ) **không bao giờ** là Tinh Anh. Tỉ lệ một quái là Tinh Anh:

  | Phòng | 1–4 | 6 | 7 | 8–9 | 12–14 | 16–18 | 19 |
  |---|---|---|---|---|---|---|---|
  | Thường | 0% | 15% | 25% | 35% | 75% | 85% | 80% |
  | Ác Mộng | 10% | 25% | 35% | 45% | 85% | 95% | 90% |

  (29/10 tối, story 007 — nhịp phòng: 6–9 hai đợt nối nhau thì 30 / 45 / 80% làm phòng 6–9 mất 27–37 máu và phòng chết trung vị chương 1
  rơi về 8–9; hạ 6–9 về 15 / 25 / 35%, nâng 12–14 / 16–18 lên 75 / 85% để nửa sau gánh độ khó → chương 1 trống thắng 28,5%, phòng chết trung vị
  13 (200 lượt; xác nhận 300 lượt ở báo cáo). Ác Mộng giữ +10 điểm mỗi bậc. Bảng cũ và lý do cũ ở dưới.)

  (19/10 tối, luồng C: phòng 6–9 nâng từ 8% / 18% để bù độ khó **có báo** — Cua Đá, Cá Kiếm thôi chạm thân không báo, bot `trung_binh` qua phòng 10
  từ 77% về 45–65% của M1 (3). Cột 12–18 thuộc M2: trưởng thiết kế xem lại để tỉ lệ không giảm khi sang nửa sau chương. 20/10, luồng C: 30% bật ngay từ phòng 6 thành bậc nhảy (chơi thử lượt 3: bot `de` mất 28–30 máu ở phòng 6), nên đổi thành bậc thang 10/20/45%; bot `trung_binh` giữ trong 45–65%. 20/10 M2, luồng C: cột 12–18 15% → 50% (12–14) / 25% (16–18), 19 giữ 50%, 6/7/8–9 → 20/30/60%; đợt 2 hiện sau 6 s (trước 10 s) — để
phòng chết trung vị về 11–14 (M2 (1)); số đo ở `bao-cao/2026-10-20-m2-can-bang.md`. 20/10 sáng: 16–18 → 60% (Ác Mộng 70%) sau khi bot biết lực hút + Khối Sắt Nung của Ngư Tinh. 28/10 (story 002): 500 lượt bot `trung_binh` hồ sơ trống thắng 39,2%, qua phòng 10 74,6% — 6 / 7 / 8–9 → 30 / 45 / 80%, 12–14 → 60%, 16–18 → 70%, 19 → 80% (Ác Mộng +10 điểm), cùng sát thương Thuồng Luồng ×1,25 (03 §3.2); phòng 1–4 không đổi. Sau khi đổi (500 lượt): thắng 26,2%, qua phòng 10 64,4%, phòng chết trung vị 12. Qua phòng 10 ≤ 65% và phòng chết trung vị ≥ 11 chỉ cùng đạt được khi thắng < 30% (lượt chết ≤ 10 phải dưới nửa số lượt thua); số đo ở `bao-cao/2026-10-28-can-bang-c1-story002.md`.)

- Rơi vỏ sò: quái thường 1–2 (theo `gia`), Tinh Anh +5, trùm phụ 25, trùm chương 60 (04 §2). Quái theo bầy rơi một lần cho cả bầy, ở chỗ con cuối cùng chết.

## 9. Độ khó và chế độ

| Chế độ | Mở khi | Luật |
|---|---|---|
| **Thường** | Chương 1 có sẵn; chương n+1 mở khi thắng chương n (Thường) | Như tài liệu |
| **Lượt đầu tiên** | Chỉ lượt đầu đời | Quái −20% máu và sát thương |
| **Ác Mộng** (từng chương) | Thắng chương đó ở Thường | Quái +60% máu, +25% sát thương; đạn +20% tốc (trần 130 / trùm 160); tỉ lệ Tinh Anh như bảng §8; mỗi trùm phụ/trùm thêm 1 đòn (03); bảng màu đêm (shader); vỏ sò ×1,25 (29/10, trước ×1,5 — 04 §2.1); lần đầu thắng mỗi chương: **100 Ngọc Trai**; chương 3 thêm trang phục **Hắc Long** (04 §2.2, §6) |
| **Thử thách ngày** | Sau khi xong 2 lượt | Seed = `YYYYMMDD` theo giờ máy; chương = `1 + seed % 3`, nếu chưa mở thì lấy chương cao nhất đã mở; 2 luật biến đổi rút theo seed (bảng dưới); vũ khí theo luật hoặc tự chọn; **không có bảng Hồi sinh?** (không quảng cáo, không ngọc; ô Mặt Trống "Long Mạch Hộ Mệnh" vẫn có tác dụng vì chơi ra được). Thưởng lần thắng đầu trong ngày: 300 vỏ sò + 10 Ngọc Trai; tới phòng 10: 100 vỏ sò. Chơi lại được, không thưởng thêm |
| **Luyện trùm** | Thư Tịch, trang của trùm/trùm phụ đã gặp ít nhất một lần | Vào thẳng phòng trùm với build ngẫu nhiên theo seed: số kỹ năng như khi tới phòng đó (8 cho trùm phụ, 16 cho trùm), rút theo `trong_so_bot`, máu đầy, Long Khí 50, Mặt Trống và vũ khí đang có. **Không** thưởng vỏ sò/ngọc, không tính thành tựu, không tính "lần đầu hạ trùm", không mở kỹ năng. Thắng/thua về lại Thư Tịch |

Luật biến đổi của thử thách ngày (`assets/data/thu_thach.json`):

| id | Tên | Tác dụng |
|---|---|---|
| `dan_nhanh` | Sóng dữ | Đạn địch +30% tốc (bỏ trần) |
| `chi_riu` | Chỉ Rìu | Bắt buộc Rìu Xéo (chưa mở thì Lao Đồng) |
| `mot_hanh` | Nhất hành | Chỉ ra kỹ năng của 1 hành (rút theo seed) + trung tính; bể thiếu thẻ thì bù thẻ "Hồi 15% máu" (§14) |
| `tinh_anh` | Đêm yêu | Tỉ lệ Tinh Anh ×2 |
| `khong_hoi` | Hạn hán | Kỹ năng không hồi máu (Miếu vẫn hồi) |
| `rong_gian` | Rồng giận | Long Khí +100% nhanh (§11) |
| `bay_dong` | Bầy đông | Ngân sách +40%, quái −30% máu |
| `khoi_dau` | Phúc trời | Bắt đầu với 3 kỹ năng Quý ngẫu nhiên |
| `mau_mong` | Liều mạng | Máu tối đa −30%, công +30% |
| `no_chet` | Yêu nổ | Quái chết nổ 4 viên đạn chậm 60 px/s |

## 10. Chết và hồi sinh

1. Máu về 0 → nếu có ô Mặt Trống **"Long Mạch hộ mệnh"** và chưa dùng trong lượt: tự hồi sinh 40% máu, bất tử 1,5 s, sóng xóa mọi đạn địch.
2. Nếu không (hoặc đã dùng): bảng **"Hồi sinh?"** (không đếm ngược) với [Xem quảng cáo] / [30 Ngọc Trai] / [Thôi]. Chỉ **1 lần** loại này mỗi lượt
   (quảng cáo hoặc ngọc, không cả hai). Hồi 50% máu, bất tử 2 s, xóa mọi đạn. Release chưa có SDK quảng cáo thì chỉ còn nút Ngọc Trai.
   Thử thách ngày và Luyện trùm: không có bảng này (§9).
3. Không hồi sinh → màn kết quả: phòng đã qua, nguyên nhân chết (05 §4.8), vỏ sò mang về (04 §2), nút "+50% vỏ sò" bằng quảng cáo.

Tối đa 2 lần hồi sinh mỗi lượt (1 Mặt Trống + 1 quảng cáo/ngọc).
**Chết rồi tắt app không phải là hồi sinh**: ngay khi máu về 0, lượt được ghi với cờ `cho_hoi_sinh = true` (04 §8); mở lại app thì vào thẳng bảng
"Hồi sinh?" (nếu còn quyền) hoặc màn Kết quả, không bao giờ vào lại phòng.

## 11. Công thức sát thương

Quy ước chung: mọi phần trăm **cùng nhóm thì cộng** (Σ%), **khác nhóm thì nhân**. Mọi hệ số dưới đây nằm trong `data/` (07 §5).

**Công hiện tại**
```
ATK = (10 + cộng_phẳng) × (1 + Σ%công) × (1 + 0,08 × (cấp_vũ_khí − 1))
Σ%công = Hỏa Khí + Mặt Trống (Mũi Đồng, Lưỡi Rìu, Long Huyết khi < 30% máu) + luật thử thách (Liều mạng)
```

**Tốc độ**
```
tốc_đánh  = 1,2 × W_tốc × (1 + Σ%tốc_đánh)              Σ: Tốc Đánh, Tay Nhanh, nước nông Hồ Tinh (+20%)
tốc_chạy  = 72 × (1 + Σ%tốc_chạy) × (1 − chậm) × N       Σ: Bước Nhanh, Chân Sóng, Lông Chim Lạc, Long Huyết; N = 0,75 trong nước nông, ngược lại 1
Long Khí nhận = lượng_gốc × (1 + Σ%nhanh)                lượng_gốc: 3/s, +2 mỗi "Né!" (Nước Lách: +3/+4), +4 mỗi Tinh Anh
                                                        Σ%nhanh: Hơi Rồng 40%/lần, Lông Chim Lạc 50%, luật Rồng giận 100%
```
Ví dụ: Hơi Rồng ×2 + Lông Chim Lạc → ×2,3 (đầy sau ≈ 14 s thay vì 33 s).

**Một tia đạn của người chơi trúng quái**
```
ST = ATK × W × K × C × M × V      → làm tròn, tối thiểu 1
W = hệ số sát thương vũ khí (§6)
K = Π hệ số kỹ năng của tia: Đa Tia ×0,65^n, tia chéo ×0,7, tia Bắn Ngược ×1,2, loạt Liên Xạ ×0,25, sắt nung ×2,5, xuyên ×0,7 mỗi lần (tối thiểu 0,4),
    nảy ×1,0 mỗi lần (Nảy Tường), Long Châu nảy ×0,8 mỗi lần
C = 2,0 + Σ%st_chí_mạng nếu chí mạng (luồng RNG combat), ngược lại 1
M = 1 + Σ%tăng_sát_thương_theo_mục_tiêu (cộng):
    Mặt Trống Trảm Tinh (trùm/trùm phụ) · Trảm Yêu +12% (trùm/trùm phụ dưới 30% máu) · Rừng Ngập Mặn +25% (mục tiêu đang Trói)
V = Π hệ số trạng thái mục tiêu (nhân): miệng Ngư Tinh đang há ×3 · Ngư Tinh choáng ×2 · Mộc Tinh có giáp ×0,5 / phá giáp ×1,5 ·
    vỏ Cua Đá ×0,6 (khi không giơ càng) · đốt/đuôi của trùm ghép mảnh ×0,5 (mảnh chính ×1) · Hồ Tinh đứng trong nước nông ×1,2
    Ví dụ: đốt Ngư Tinh lúc choáng = 2 × 0,5 = ×1; miệng lúc choáng = ×6.
```

**Đòn không phải của vũ khí**

| Nguồn | Công thức | W | C (chí mạng) |
|---|---|---|---|
| Hóa Rồng (chạm 150%, sóng 300%) | `ATK × hệ_số × M × V` | Không | Không |
| Hộ vệ đánh trúng (Rắn Nước, Chim Lạc Lửa), mũi Mưa Bạc, mảnh Giáp Đồng, sóng Trống Đồng, sóng Rung Đất, nổ Lửa Lan | `ATK × hệ_số × C × M × V` | Không | Có |
| Sát thương theo thời gian và vùng: Cháy, Độc, Nước Xoáy, Dung Nham | `ATK × hệ_số × T × M × V` | Không | Không |

`T` = 2 nếu mục tiêu vừa Cháy vừa Độc và người chơi có Đuốc Rừng (nhân, áp cho cả Cháy và Độc), ngược lại 1.
Mặt Trống **Ngũ Hành Tương Sinh**: nhân ×1,25 lên hệ số sát thương, phần trăm hiệu ứng và thời gian hiệu lực của **5 Song Kỹ**
(ví dụ Rừng Ngập Mặn: Trói 0,625 s, +31% sát thương; Đuốc Rừng: `T` = 2,5); không áp cho kỹ năng thường và Thần khí.
ATK luôn lấy giá trị **lúc gây sát thương** (Cháy đang chạy tăng theo khi ATK tăng).

**Địch đánh người chơi**
```
ST_nhận = st_quái(r) × D × E × (1 − min(0,6; Σ%giảm))      → làm tròn, tối thiểu 1
D = 1,25 nếu Ác Mộng; 0,8 nếu lượt đầu tiên; ngược lại 1
E = 1,3 nếu Tinh Anh
Σ%giảm = Da Đồng + Vảy Cứng + Vảy Rồng Mẹ + Giáp Đồng Đông Sơn (cộng, trần 60%)
```
Thứ tự: khiên (Khiên Đất, Trống Hộ Mệnh) chặn trọn đòn trước; rồi rút né (Thủy Độn); rồi Rùa Che; rồi mới tính công thức.

**Ví dụ**
- Đầu lượt, Lao Đồng cấp 1, Cá Kiếm phòng 1 (máu 45): 10 × 1,3 = 13 → 4 đòn (≈ 3,9 s ở 1,02 đòn/s). DPS thô ≈ 13,9 (tính cả 5% chí mạng).
- **Phòng 20, đã chọn 16 lần**, build trung bình của bot: Hỏa Khí ×2, Tốc Đánh ×2, Đa Tia ×2, Chí Mạng ×1, Lửa Thiêu ×1 và 8 kỹ năng phòng thủ/tiện ích.
  ATK = 10 × 1,24 = 12,4 → mỗi tia 12,4 × 1,3 × 0,65² ≈ 6,8 × 3 tia ≈ 20,4 mỗi đòn × 1,326 đòn/s ≈ 27,1 × chí mạng (15%, ×2,25 → ×1,19) ≈ 32,2
  + Cháy 0,48 × 12,4 ≈ 6,0 → **≈ 38 DPS thô**. Có thêm Liên Xạ ×1 (loạt thêm 25%): ≈ 46. Trung bình bot (nửa số lượt có Liên Xạ) ≈ **42**.
  (Cân bằng kỹ năng 19/10 tối, luồng C: trước đó ví dụ này ra 58 / 98 / 80 với Đa Tia ×0,85, Liên Xạ 75%; lượt 1 ra 43 / 60 / 52 với Đa Tia ×0,7,
  Liên Xạ 45%. Cột "Phòng 20" của bảng §11.1 và máu
  Ngư Tinh (M2) cần trưởng thiết kế / luồng B tính lại theo DPS bot đo được ở phòng 20; phòng 10 nay đo 21,9 hiệu dụng, khớp bảng 21.)

### 11.1. DPS kỳ vọng và máu trùm

Mốc khởi điểm cho luồng C (cân bằng) và luồng B (trùm). **DPS thô** = đứng yên bắn liên tục một mục tiêu, không điểm yếu/giáp.
**DPS hiệu dụng** = thô × **0,6** (tỉ lệ thời gian bot `trung_binh` đứng bắn trúng mục tiêu trong trận trùm; đo lại ở M1 và sửa số này trước).

| Chương (hồ sơ meta của §13) | Hệ số meta | Phòng 10: thô / hiệu dụng | Phòng 20: thô / hiệu dụng |
|---|---|---|---|
| 1 (`trong`) | ×1,00 | 35 / 21 | 80 / 48 |
| 2 (`vong1_day`: Mũi Đồng +6%, Tay Nhanh +6%, Mắt Rồng +4,5% → 1,06 × 1,06 × 1,045; 28/10 lượt 2, lượt 1 ×1,09, gốc ×1,33) | ×1,17 | 41 / 25 — **đo 28** | 94 / 56 — **đo 41** |
| 3 (`giua_game`: thêm vũ khí cấp 3 ×1,16, Trảm Tinh cấp 1 ×1,08; 29/10 tính lại từ ×1,17: 1,17 × 1,16 × 1,08; cũ ×1,67 → 58 / 35, 134 / 80) | ×1,47 | 51 / 31 — **đo 28,5** | 117 / 70 — **đo 27 (sau giáp, xem dưới)** |
| Ác Mộng 3 (`day_du`: vũ khí cấp 5 ×1,32, Lưỡi Rìu ×1,10, Trảm Tinh cấp 2 ×1,16; 29/10 từ ×1,17; cũ ×2,24 → 78 / 47, 179 / 108) | ×1,97 | 69 / 41 — **đo 41** | 158 / 95 — **đo 42 (sau giáp)** |

Phòng 10 tính với 8 lần chọn (khoảng 4–5 kỹ năng đánh), phòng 20 với 16 lần chọn (ví dụ trên).

```
máu_trùm = DPS_hiệu_dụng(chương, phòng) × T_giữa × V_tb
T_giữa = 60 s (trùm phụ, mục tiêu 45–75 s) · 120 s (trùm, mục tiêu 90–150 s)
V_tb   = hệ số V trung bình theo thời gian của trận (cơ chế điểm yếu/giáp), ghi cho từng trùm ở 03 §6
```
**28/10 (story 005, `bao-cao/2026-10-28-can-bang-c2-story005.md`)**: Mặt Trống vòng 1 giảm (04 §3) nên hệ số meta chương 2 còn ×1,09. Bot `trung_binh` hồ sơ `vong1_day` trong lượt chương 2 thật đo DPS hiệu dụng 26 ở Cáo Ba Đuôi (+13% so với bảng) và 40 ở Hồ Tinh (−23%, trong ±25% của §13; Hồ Tinh thấp hơn vì đốt máu bất tử 1 s × 8, pha 2 phải tìm bản thật và Cáo Lửa rơi ra). Máu Hồ Tinh tính theo số đo: 40 × 120 × 1,15 ≈ 5.500. Hai dòng chương 3 (đã tính lại 29/10, xem dưới bảng).
**28/10 lượt 2**: vòng 1 nâng lên khoảng ½ số gốc (04 §3) → hệ số ×1,17. Đo lại (500 lượt chương 2): DPS hiệu dụng 28,4 ở Cáo Ba Đuôi (+14% so với bảng 25) và 41,2 ở Hồ Tinh (−26% so với 56 — lệch hơn ±25% của §13 một điểm, cùng lý do trên). Không đổi máu trùm: thời gian hạ vẫn giữa khoảng (Cáo Ba Đuôi 60,0 s, Hồ Tinh 139,2 s), nên bảng giữ số theo công thức, số đo ghi bên cạnh. Story 006 tính hai dòng chương 3 từ ×1,17.

**29/10 (story 006, chương 3)**: hai dòng chương 3 tính lại từ ×1,17 → Rết Tinh 31 × 60 × 1,0 ≈ 1.900; Mộc Tinh theo công thức 70 × 120 × 0,71 ≈ 6.000.
Bot đo (luyện trùm, `tests/test_trum_c3.gd` › `rules_c3`, 30–40 trận mỗi cấu hình; chương 3 chưa có trong `chuong.json` lúc đo nên chưa có số lượt
thật): Rết Tinh `trung_binh` `giua_game` hạ 30/30, trung vị 67,2 s, DPS hiệu dụng 28,5 (−8% so với 31) → giữ 1.900. Mộc Tinh: DPS hiệu dụng
**đo sau giáp** chỉ 26 (theo công thức 70 × 0,71 = 50): V_tb 0,71 của 03 §5.3 tính 22 s × 0,5 trong mỗi chu kỳ 28 s như thể người chơi vẫn bắn
lúc đi đánh trống, nhưng "thả tay là đánh" — đi là không bắn. Bot đánh trống ngay khi hết nghỉ: chu kỳ ≈ 18 s, ≈ 43% thời gian trận là đi tới
trống (không bắn); bỏ trống thì DPS sau giáp ≈ 27 (×0,5 suốt) nhưng thua gần hết. Với 6.000 máu: hạ 37–47%, trung vị 173–196 s. Máu đặt theo số
đo: **4.300** (≈ DPS đo 27 × 160 s luyện trùm; Hồ Tinh luyện trùm 167 s ↔ lượt thật 139 s) → `trung_binh` `giua_game` hạ 31/40, trung vị 139,3 s,
phá giáp trung vị 9 lần/trận (§13: ≥ 3). Đo lại trong lượt chương 3 thật khi luồng G xong `chuong.json`.
Kiểm tra Ác Mộng (29/10): Mộc Tinh 4.300 × 1,6 = 6.880 máu; `day_du` `trung_binh` luyện trùm hạ 16/20, trung vị 163,6 s (DPS sau giáp 42); Rết Tinh
1.900 × 1,6 = 3.040, trung vị 75,7 s (DPS 41 = bảng). (Cũ: Mộc Tinh 6.800 × 1,6 = 10.880; `day_du` 108 × 0,71 → ≈ 142 s.)
Bot đo thời gian thật; lệch khỏi khoảng mục tiêu thì chỉnh máu trùm theo công thức này (không chỉnh DPS người chơi).
**29/10 lượt 2 (story 006 AC4, lượt chương 3 thật, `bao-cao/2026-10-29-can-bang-c3-story006.md`)**: sau khi giảm máu **quái thường chương 3**
(03 §2.3: ×≈0,53 — trước đó thắng chương chỉ 0,7%), đo 200 lượt `trung_binh` `giua_game`: Rết Tinh hạ 87%, trung vị 56,9 s, DPS hiệu dụng
33,4 (+8% so với 31); Mộc Tinh hạ 84%, trung vị 110,6 s, DPS hiệu dụng (máu thật mất ÷ thời gian trận) 38,9, phá giáp trung vị 6,5 lần/trận,
≥ 2 lần ở 100% trận. Không đổi máu hai trùm (thời gian trong khoảng).

## 12. Cảm giác đánh

| Sự kiện | Phản hồi |
|---|---|
| Đạn trúng quái | Quái chớp trắng 2 khung hình (shader), đẩy lùi 4 px (trùm 0; story 001 lượt 3: từ 3), số sát thương trắng nổi lên 16 px trong 0,5 s (MSDF viền mực; story 001 lượt 2: từ 12) |
| Chí mạng | Số vàng to hơn (×1,5), khựng hình 40 ms |
| Hạ quái | Khựng hình 60 ms (không cộng dồn quá 100 ms/giây), nổ 6–10 hạt theo màu quái; Tinh Anh/trùm phụ: rung màn 2 px 0,15 s |
| Người chơi trúng đòn | Rung màn 3 px 0,2 s, viền đỏ mép màn 0,2 s, nhấp nháy suốt thời gian bất tử, rung máy 15 ms |
| Sạch phòng | "Khoảnh khắc thở" (§1.2), cửa đồng mở + chiêng |
| Chọn kỹ năng | 3 thẻ lật lần lượt cách 0,08 s; thẻ Quý viền xanh ngọc, Thần viền vàng + tiếng trống đồng |
| Né sát | "Né!" (§4.3) |
| Hóa Rồng | Màn tối 30% 0,1 s, tiếng gầm (đàn bầu trượt xuống + sóng), vệt nước sau đuôi rồng |
| Kết thúc Hóa Rồng (Cú Đáp Rồng) | Khựng 80 ms, rung màn 4 px 0,2 s, rung máy 30 ms, vòng nước 0,25 s tại chỗ đáp (story 001 lượt 3) |
| Trùm chuyển pha | Trùm bất tử 1,5 s, chớp, rung 4 px, xóa đạn trên màn, tên pha hiện giữa màn (ví dụ "Ngư Tinh nổi giận") |
| Trùm chết | Chậm thời gian 0,25× trong 1,2 s, rung 4 px, 40 hạt, rung máy 40 ms |

Hiện số sát thương bật/tắt trong Cài đặt.

## 13. Mục tiêu cân bằng (kiểm bằng bot, 07 §9)

| Kiểm tra | Mục tiêu |
|---|---|
| Bot `trung_binh`, Mặt Trống trống, Lao cấp 1, chương 1 Thường (không tính giảm lượt đầu) | Thắng 25–35%; phòng chết trung vị 11–14 (29/10 tối, story 007, sau khi đổi nhịp phòng: 28,0%, phòng chết trung vị 13, 300 lượt — trước 31,0% / 10) |
| Bot `trung_binh`, Mặt Trống vòng 1 đủ 3 cấp mọi ô (≈ 7.600 vỏ sò, ≈ 2,5–4 giờ chơi, 04 §9), chương 1 / chương 2 | **75–90%** / 25–35% (28/10 lượt 2: chương 1 từ 55–70%, xem dưới bảng; 29/10 tối story 007: 84,0% / 29,7%, 300 lượt) |
| Bot `trung_binh`, Mặt Trống vòng 1 đầy + vòng 2 một nửa (≈ 22.400 vỏ sò theo giá 29/10 — trước ≈ 16.000; ≈ 6–8 giờ chơi), vũ khí cấp 3, chương 3 | 25–35% (29/10: đo 28,5%, 200 lượt, phòng chết trung vị 13, sau khi giảm máu quái chương 3 — 03 §2.3; 29/10 tối story 007 nhịp phòng: 27,0%, phòng chết trung vị 14, 300 lượt) |
| Bot `trung_binh`, Mặt Trống đầy, vũ khí cấp 5, Ác Mộng chương 3, **không quảng cáo, không ngọc** | 30–45% (chứng minh phá được Ác Mộng không trả tiền) (29/10 tối: đo **46,0%**, 500 lượt `day_du` — 300 lượt 44,7% + 200 lượt sau khi đổi Ác Mộng vỏ sò ×1,25 48,0%; phòng chết trung vị 13–15; sát trần, trong sai số ±2,2 điểm — chưa chỉnh) |
| Bot `hoan_hao` (biết trước đạn, phản xạ 0) mọi trùm Thường **và Ác Mộng**, 20 seed | Không chết lần nào (mọi đòn đều né được) (29/10 tối, chương 3: Rết Tinh / Mộc Tinh × Thường / Ác Mộng, 20 seed mỗi cặp — **0 chết**, 80/80 hạ; trúng 4 lần chạm Rết Tinh Thường, 1 lần Mưa Lá Mộc Tinh Thường, Ác Mộng 0) |
| Thời gian | Phòng chiến đấu trung vị 25–45 s; trùm phụ 45–75 s; trùm 90–150 s; cả lượt 12–15 phút (29/10 tối, story 007, 300 lượt bot `trung_binh`, giờ mô phỏng — bot chọn thẻ trong 0 s: phòng trung vị c1 trống 26,6 s · c1 `vong1_day` 30,0 · c2 `vong1_day` 24,8 · c3 `giua_game` 25,4; lượt thắng trung vị 12,5 / 11,9 / 11,6 / 11,1 phút — trước 20,4 / 20,9 / 17,9 / 18,4 s và 10,3 / 9,8 / 9,8 / 9,7 phút; `bao-cao/2026-10-29-nhip-story007.md`) |
| DPS | DPS hiệu dụng đo được của bot ở phòng 10 và 20 lệch ≤ 25% so với bảng §11.1; lệch hơn thì sửa bảng rồi tính lại máu trùm |
| Cơ chế trùm | Mộc Tinh: bot `trung_binh` phá giáp trung vị ≥ 3 lần/trận và ≥ 2 lần ở ≥ 70% trận. Ngư Tinh: bot ném trúng sắt nung ≥ 1 lần ở ≥ 60% trận tới pha 3 |
| Kỹ năng | Không kỹ năng nào làm tỉ lệ thắng (khi có trong build) lệch quá ±15 điểm % so với trung bình. `trong_so_bot` của mọi kỹ năng nằm trong [0,5 ; 2] × trung bình (để bot không "che" kỹ năng yếu bằng cách không chọn) |
| Quảng cáo | Mô phỏng chuỗi lượt (07 §9.3): hồ sơ `khong_quang_cao` và `moi_luot` (xem "+50% vỏ sò" mọi lượt) tới mỗi mốc 04 §9 lệch giờ chơi ≤ 35% (29/10 tối, 6 seed: 12–33%, đạt; cộng cả hồi sinh bằng quảng cáo thì thắng chương 3 lệch 45% — 04 §9) |
| Sát thương nhận | Quái chương 1: 8–15 mỗi đòn; chương 3: 15–30 |

**Vì sao chương 1 với `vong1_day` là 75–90% (28/10 lượt 2, `bao-cao/2026-10-28-can-bang-c2-story005.md` §8).** `vong1_day` là người chơi ở mốc
"thắng chương 2" của 04 §9 (2,5–4 giờ, ≈ 7.000 vỏ sò đã tiêu): đúng lúc họ đang đánh chương 2, nên chương 2 25–35% giữ nguyên. Lúc đó chương 1 là
chương họ đã qua từ 2–3 giờ trước. Mục tiêu cũ 55–70% buộc cả vòng 1 (7.600 vỏ sò) chỉ được nâng chương 1 thêm ≈ 35 điểm so với hồ sơ trống
(26%), tức mỗi cấp chỉ +1% (≈ 317 vỏ sò cho 1% công) — khắc ô không thấy khác gì. 75–90% nghĩa là 7.600 vỏ sò đưa chương 1 từ "1 lần thắng
trong 4" lên "3–4 lần trong 4" (≈ +2,4 điểm thắng mỗi cấp khắc), đủ để người chơi thấy Mặt Trống có tác dụng, mà chương 1 vẫn còn thua được.
Trên 90% thì chương 1 hết thử thách (số gốc của vòng 1: 97,4%).

## 14. Luật biên

| Tình huống | Luật |
|---|---|
| Rìu Xéo bay đi–về (≈ 1,28 s) lâu hơn thời gian hồi đòn | Chỉ **một loạt rìu** bay cùng lúc. Hồi đòn tính từ lúc ném (vẫn chạy khi rìu đang bay); ném lại khi **rìu đã về tay và hồi xong**. Đa Tia/Bắn Chéo/Bắn Ngược thêm rìu vào cùng loạt |
| Thứ tự đổi thẻ | Lượt miễn phí trước (1 gốc + Gieo Quẻ + Chợ + dự trữ rương ngày), rồi 1 lượt trả phí (quảng cáo hoặc 10 ngọc). Tối đa 4 lần mỗi lượt chơi; lượt miễn phí thừa quá 4 thì mất. Lượt dự trữ chỉ bị trừ khi thật sự dùng |
| Phòng 0 (hướng dẫn) | Kỹ năng chọn ở phòng 0 **mang sang** lượt 1. Long Khí đặt lại 0, máu đầy khi vào phòng 1 |
| Bóng giả | Được tự ngắm như quái thường (§2.2); đang tan (0,2 s) thì bỏ qua |
| Bể thẻ còn < 3 kỹ năng hợp lệ (luật Nhất hành, đã đủ chồng) | Ô thiếu thay bằng thẻ **"Hồi 15% máu"** (`tr_hoi_15`, không tính là kỹ năng, không chồng, không đếm cho Song Kỹ) |
| Quái do trùm gọi, quái phụ | Không bao giờ là Tinh Anh; không rơi vỏ sò; không tính vào "Sạch phòng" của trùm (trùm chết là sạch, quái còn lại tan) |
| Trúng đòn và "Né!" cùng bước | Trúng được tính, viên đó không tính "Né!" |
| Hai Hóa Rồng liền nhau | Không: Long Khí về 0 khi kích hoạt, cộng lại từ 0 sau khi kết thúc |
| Chết trong lúc chọn thẻ / ở Miếu / Chợ | Không thể: trận đứng yên ở các màn này, đạn địch đã bị xóa khi phòng sạch |
