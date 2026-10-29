# 05 — Giao diện

## 1. Khung màn hình

- **Dọc**, khóa hướng. Kích thước gốc **270 × 480** px logic; `stretch_mode = canvas_items`, `aspect = expand`, `scale_mode = integer`.
  Hình pixel art vẽ bằng texture filter **Nearest**; chữ dùng phông vector nên sắc ở độ phân giải thật của máy.
- Vùng logic thật theo máy (×4 trên máy rộng 1080):

  | Máy | Hệ số | Vùng logic |
  |---|---|---|
  | 1080 × 1920 | ×4 | 270 × 480 |
  | 1080 × 2400 (Android phổ biến) | ×4 | 270 × 600 |
  | 1170 × 2532 (iPhone) | ×4 | 292 × 633 |
  | 1290 × 2796 (iPhone Pro Max) | ×4 | 322 × 699 |
  | Cửa sổ thử trên Mac 540 × 960 | ×2 | 270 × 480 |

- Vùng an toàn: đọc `DisplayServer.get_display_safe_area()`, đệm HUD trên và nút dưới; tai thỏ/đảo động không che HUD.
- **Bố cục phòng**: phòng 16 × 26 ô = 256 × 416 px (kể cả tường), đặt **giữa theo chiều ngang**, mép trên sát dưới dải HUD. Phần dư (dọc trên máy dài,
  ngang trên máy rộng) vẽ viền trang trí theo chương (sóng nước, đá hang, rễ cây). **Không cuộn camera**; chỉ rung màn.
- Kích thước chữ (px logic): 8 (chú thích), 10 (thường), 12 (nút, thẻ), 16 (tiêu đề), 24 (tên trùm, THẮNG/THUA). Nút bấm tối thiểu **36 × 36** px
  logic (≈ 48 pt trên iPhone).

## 2. Luồng màn hình

```
Khởi động ─┬─ lần đầu ──► Tranh t1 ──► Phòng 0 (hướng dẫn) ──► Lượt 1 chương 1 ──► Kết quả ──► Làng
           └─ đã chơi ──► Làng
Làng ──► Chọn chương ──► (Tranh mở chương, lần đầu) ──► Lượt chơi ──► Kết quả ──► (Tranh kết chương) ──► Làng
Làng ──► Mặt Trống │ Lò Đúc │ Thư Tịch │ Thành tựu │ Trang phục │ Thử thách ngày │ Rương ngày │ Cửa hàng │ Cài đặt
Lượt chơi: Phòng ──► Chọn kỹ năng ──► Phòng ... (Miếu, Chợ, Trùm phụ, Trùm) ; ≡ ──► Tạm dừng ; chết ──► Hồi sinh? ──► Kết quả
Thư Tịch ──► trang trùm ──► Luyện trùm ──► (trận trùm) ──► Thư Tịch
Khởi động có lượt chờ hồi sinh (cho_hoi_sinh, 04 §8) ──► Làng ──► "Tiếp tục" ──► Hồi sinh? / Kết quả
```

Nút **Back** Android: lùi một màn hình; trong lượt mở Tạm dừng; ở Làng hỏi "Thoát game?". Chuyển màn: mờ đen 0,2 s.

## 3. HUD trong lượt

Dải trên cao **40 px** cộng đệm vùng an toàn (con số chuẩn duy nhất; 02 §2.1 vùng nhận chạm trừ đúng dải này). Trên khung gốc 270 × 480:
dải HUD y 0–40, phòng y 40–456, dư 24 px dưới cùng vẽ viền trang trí.

| Vị trí | Thành phần |
|---|---|
| Trái, hàng 1 | Thanh máu 84 × 8 (đỏ son, viền đồng) + số "72/120" (8 px) |
| Trái, hàng 2 | Thanh Long Khí 84 × 5 (xanh ngọc); đầy thì nhấp sáng + biểu tượng rồng nhỏ "×2" (gợi ý chạm đúp) |
| Giữa | "Phòng 7/20" (10 px) và biểu tượng chương; ở phòng trống đồng của Mộc Tinh: bộ đếm "Trống 2/4" |
| Phải | Vỏ sò trong lượt (biểu tượng + số), nút **≡** tạm dừng (vùng chạm 36 × 36) |

- Thanh máu trùm: **ngoài** dải HUD, vẽ đè lên **hàng tường 0** của phòng (16 px: tên trùm 10 px + thanh rộng 240 cao 6), nền đen 50%.
  Chỉ hiện khi trùm/trùm phụ còn sống; lúc đó cửa `D` còn đóng nên không che gì chơi được (phòng 20 không có cửa; phòng 10 mở cửa sau khi trùm phụ chết,
  thanh đã ẩn). Hồ Tinh chia 9 đốt bằng vạch đồng; dấu vạch ở 66% và 33% cho trùm khác.
- Thanh máu nhỏ trên đầu Long Quân (16 × 2) chỉ hiện khi máu < 100% (mắt người chơi luôn ở nhân vật).
- Cần điều khiển: gốc tròn R + núm 10 px, alpha 0,45, chỉ hiện khi chạm.
- Dải chữ thông báo (gợi ý, "Kỹ năng mới vào bộ thẻ", tên pha trùm): giữa màn, 12 px, nền đen 60%, tự tắt sau 2,5 s, không chặn chạm.
- Không có nút nào khác trong lúc đánh.

## 4. Từng màn hình

### 4.1. Khởi động
Nền đen → mặt trống đồng xoay chậm, chữ **LẠC LONG QUÂN** / *Trừ Yêu* hiện dần, tiếng cồng (1,5 s). Không logo Godot (thay boot splash).

### 4.2. Làng (màn hình chính)
- Nền: làng ven biển pixel art (nhà sàn, thuyền), sóng động nhẹ, Long Quân đứng giữa (mặc trang phục đang chọn).
- Trên: vỏ sò, ngọc trai, nút Cài đặt (bánh răng).
- Giữa: nút to **LÊN ĐƯỜNG** (chương đang chọn, độ khó); nếu có lượt dở: thẻ **"Tiếp tục: Chương 1 · Phòng 7"** to hơn, ở trên, nút nhỏ "Bỏ lượt" (hỏi xác nhận).
- Dưới: lưới 2 hàng × 4 ô biểu tượng: Mặt Trống · Lò Đúc · Thư Tịch · Thành tựu / Trang phục · Thử thách ngày · Rương ngày · Cửa hàng.
  Ô chưa mở không hiện (không hiện ổ khóa để khỏi rối). Chấm đỏ nhỏ khi có thứ mới (đủ tiền khắc ô, trang Thư Tịch mới, rương chưa mở).

### 4.3. Chọn chương
- Vuốt ngang 3 thẻ chương: tranh trùm (bóng), tên chương, kỷ lục phòng xa nhất, dấu ✓ đã thắng Thường / Ác Mộng. Chương chưa mở: bóng mờ, dòng "Thắng chương trước để mở".
- Công tắc **Thường / Ác Mộng** (chỉ hiện khi chương đã thắng Thường).
- Hàng vũ khí: 4 ô (đã mở có cấp, chưa mở là bóng); chạm để chọn; dòng mô tả ngắn.
- Nút **VÀO**.

### 4.4. Phòng 0 và lượt chơi
Xem §7 (hướng dẫn) và §3 (HUD).

### 4.5. Chọn kỹ năng
- Nền tối 60%, trận đứng yên. 3 thẻ dọc nhau rộng 220 × 72 (dọc cho ngón cái dễ chạm), lật lần lượt.
- Mỗi thẻ: biểu tượng 32 × 32, tên (12 px), mô tả 1–2 dòng (10 px), biểu tượng hành ở góc, "Lần 2/3" nếu đã có, viền theo bậc (đồng / xanh ngọc / vàng),
  dấu nối "→ Song Kỹ" nếu lấy sẽ đủ cặp.
- Dưới: nút **Đổi** (số lượt miễn phí còn); khi hết lượt miễn phí và chưa dùng lượt trả phí: "Đổi (xem quảng cáo)" / "Đổi (10 ngọc)" (02 §7.1).
- Chạm thẻ một lần là chọn (không hỏi lại); có chống chạm nhầm 0,3 s sau khi thẻ hiện.

### 4.6. Miếu, Chợ phiên
- **Miếu**: bàn thờ đá giữa phòng, khói hương. Đi tới gần (24 px) → bảng 2 thẻ: "Hồi 40% máu" / Thần khí. Không có quái.
- **Chợ phiên**: Ông Lão Chài ngồi bên thúng; đi tới gần → bảng 3–4 món, giá, nút Mua (mờ nếu thiếu sò), nút Đi tiếp. Một câu thoại của ông (8 câu xoay vòng, có câu tục ngữ).

### 4.7. Tạm dừng
Danh sách kỹ năng đang có (lưới biểu tượng, chạm xem mô tả), Thần khí, chỉ số (công, tốc đánh, chí mạng, giảm sát thương); nút Tiếp tục,
Cài đặt, **Lưu và về Làng** (lượt được giữ ở đầu phòng hiện tại), Bỏ lượt (xác nhận; vẫn nhận vỏ sò như khi chết). App xuống nền → tự mở Tạm dừng.

### 4.8. Hồi sinh và Kết quả
- **Hồi sinh?**: Long Quân quỳ, nước dâng quanh; nút [Xem quảng cáo · hồi 50%], [30 Ngọc], [Thôi]. Không đếm ngược. Không có ở thử thách ngày, Luyện trùm.
- **Kết quả**: THẮNG / THUA, chương, phòng xa nhất, thời gian, quái hạ, vỏ sò (nhặt + đường xa + thắng, chạy số), nút **+50% vỏ sò (quảng cáo)**,
  nút **Về Làng**. Trang Thư Tịch mới, kỹ năng mới mở, thành tựu mới hiện dạng thẻ nhỏ.
- Khi thua: dòng **"Bị hạ bởi: Cá Kiếm (húc)"** (tên quái/trùm + tên đòn, lấy từ sự kiện `PlayerHit` cuối cùng) và **một mẹo theo nguyên nhân**
  (bảng `assets/data/meo.json`, xoay vòng): đòn có vạch/vòng đỏ → "Vạch đỏ là đòn sắp tới — chạy khỏi vạch"; đạn → "Đứng sau đá để chặn đạn";
  chạm thân → "Giữ khoảng cách, quái chạm vào cũng mất máu"; gai/mây độc → "Ô gai và mây độc gây sát thương liên tục"; trùm → cơ chế của trùm đó
  (sắt nung, nước dâng, bốn trống).

### 4.9. Mặt Trống Đồng
Mặt trống tròn đường kính 256 chiếm giữa màn; 4 vòng ô (ô 24 × 24). Chạm ô → bảng dưới: tên, mô tả, cấp, giá, nút **Khắc** (tiếng đục đồng,
hoa văn ô sáng dần 0,4 s). Vòng chưa mở tối, ghi điều kiện. Kéo hai ngón để phóng ×2 (tùy chọn); mặc định vừa màn.

### 4.10. Lò Đúc
4 vũ khí dạng thẻ; chọn → hình phóng ×4, chỉ số, đặc tính cấp 3/5, nút **Nâng** (giá). Lửa lò động.

### 4.11. Thư Tịch, Thành tựu, Trang phục
- Thư Tịch: trang mở đầu "Về những truyền thuyết này" (04 §5.1) ở trên cùng; lưới 5 nhóm; trang chưa mở là "?" và gợi ý cách mở; trang mở: hình, chữ,
  nhãn nguồn. Trang trùm/trùm phụ đã gặp có nút **Luyện trùm** (02 §9; dòng phụ "Không nhận thưởng").
- Thành tựu: danh sách, thanh tiến độ, ngọc thưởng, nút "Nhận" khi xong.
- Trang phục: Long Quân xoay 4 hướng + dạng rồng; nút Dùng / Mua (ngọc) / "Có trong Ấn Thủy Phủ".

### 4.12. Thử thách ngày, Rương ngày, Cửa hàng
- Thử thách ngày: ngày, chương, 2 luật biến đổi (biểu tượng + mô tả), thưởng, trạng thái "Đã nhận hôm nay"; nút Vào.
- Rương ngày: rương đồng; nội dung hôm nay hiện **trước** khi mở; nút "Mở (xem quảng cáo)" / "Mở" (Ấn Thủy Phủ hoặc không có quảng cáo).
- Cửa hàng: thẻ Ấn Thủy Phủ (liệt kê rõ nội dung, ghi "Không cộng chỉ số"), 2 gói ngọc, nút **Khôi phục giao dịch**, liên kết Chính sách quyền riêng tư.

### 4.13. Tranh truyện
Toàn màn: tranh 256 × 192 ở giữa, lời dưới (12 px, tối đa 4 dòng), **nhãn của chính tranh đó** đọc từ `truyen.json` (*Tương truyền* / *Sáng tạo của game*;
bản dev hiện *Bản nháp* đỏ nếu `chua_doi_chieu`, 03 §1.2) ở góc dưới; chạm để sang; nút Bỏ qua góc trên phải.

## 5. Cài đặt

| Mục | Giá trị | Mặc định |
|---|---|---|
| Nhạc | 0–100% | 70% |
| Hiệu ứng | 0–100% | 90% |
| Rung | Bật/Tắt | Bật |
| Bán kính cần | 24–40 px, bước 2 | 28 |
| Ẩn cần | Bật/Tắt | Tắt |
| Hóa Rồng tự động | Bật/Tắt | Tắt |
| Hiện số sát thương | Bật/Tắt | Bật |
| Rung màn | 0 / 50 / 100% | 100% |
| Ngôn ngữ | Tiếng Việt / English | Theo máy (vi → Tiếng Việt, khác → English) |
| Khôi phục giao dịch | Nút | |
| Quyền riêng tư (quảng cáo) | Nút mở lại form đồng ý (khi có SDK UMP) | |
| Dữ liệu | Ghi chú "Tiến trình lưu trên máy này"; nút Xóa dữ liệu (xác nhận hai lần) | |
| Giới thiệu | Phiên bản, ghi công (phông OFL, Godot MIT), Chính sách quyền riêng tư | |

## 6. Phản hồi âm thanh giao diện

Chạm nút: tiếng mõ nhỏ; mở bảng: tiếng gió đồng; không đủ tiền: tiếng trầm ngắn + nút rung ngang 3 px; nhận thưởng: tiếng đồng xu vỏ sò rơi.

## 7. Hướng dẫn người chơi mới

### 7.1. Lần mở đầu tiên (không menu)
1. Khởi động → tranh `t1_len_bo` (có Bỏ qua) → **Phòng 0 "Bãi Biển"** (sơ đồ riêng `c0_huong_dan`, không trong 20 phòng).
2. Long Quân trồi lên từ sóng. Dải chữ + bàn tay động: **"Kéo ở đâu cũng được để đi"**. Đi đủ 64 px → xong.
3. 3 Tôm Binh hiện (máu 10, đạn 4). Dải chữ **"Thả tay ra để tự đánh"**. Một tảng đá giữa phòng; lần đầu một viên đạn chạm đá, dải chữ một lần
   **"Đứng sau đá để chặn đạn"**. Hạ hết → chọn kỹ năng lần đầu: bộ cố định *Đa Tia · Tốc Đánh · Máu Cây* (mang sang lượt 1).
3b. 1 Cá Kiếm hiện (máu 20, chạm 4, vạch đỏ 1,0 s thay vì 0,6 s). Trận dừng lại 0,3 s khi vạch đỏ đầu tiên hiện, dải chữ
   **"Vạch đỏ là đòn sắp tới — chạy khỏi vạch!"**. Tiếp tục khi người chơi **né thành công 1 lần** (cú húc kết thúc mà không trúng); trúng thì Cá Kiếm
   húc lại (tối đa 3 lần, sau đó cho qua). Hạ Cá Kiếm → bước 4.
4. Long Khí đầy sẵn, 4 Ốc Con hiện. Dải chữ **"Chạm nhanh hai lần để Hóa Rồng"** + biểu tượng nhấp ở thanh Long Khí. Hóa Rồng xong (hoặc hạ hết) → cửa mở.
5. Dải chữ "Vào Biển Đông" → lượt 1 chương 1 phòng 1, độ khó −20% (02 §9).
6. Thua (thường ở phòng 11–14, 04 §9) → Kết quả (có "Bị hạ bởi" + mẹo, §4.8; "Bạn mang về 240 vỏ sò") → Làng với mũi tên chỉ **Mặt Trống**,
   ô `mt_mau` nhấp sáng (giá 150, chắc chắn đủ).

Kịch bản `huong_dan.txt` (07 §9.4) kiểm đủ các bước 2, 3, 3b (né thành công thì sang bước 4), 4, 5.

### 7.2. Mở dần tính năng

| Sau | Hiện thêm |
|---|---|
| Lượt 1 | Mặt Trống, Thư Tịch |
| Lượt 2 | Thử thách ngày, Thành tựu, Trang phục |
| Lượt 3 | Cửa hàng, Rương ngày |
| Lần đầu có thể nâng vũ khí (mở Nỏ, hoặc có ≥ 600 sò) | Lò Đúc |
| Thắng một chương | Công tắc Ác Mộng của chương đó |

### 7.3. Gợi ý theo ngữ cảnh (mỗi gợi ý hiện 1 lần, xem lại trong Tạm dừng › Gợi ý)
Lần đầu: vào Miếu, vào Chợ phiên, gặp trùm phụ, Song Kỹ đầu tiên đủ điều kiện, Ngư Tinh pha 3 (sắt nung), Hồ Tinh pha 2 (bản thật lộ đuôi lửa),
Hồ Tinh pha 3 (nước dâng có lợi), Mộc Tinh (bốn trống), lần đầu bị Tinh Anh đánh ("Quái viền vàng là Tinh Anh: khỏe hơn, rơi nhiều sò hơn"),
phòng chiến đấu đầu tiên có tường ở lượt 1 ("Đứng sau đá để chặn đạn", nếu phòng 0 bị bỏ qua).

## 8. Phông chữ

- **Be Vietnam Pro** (SIL OFL 1.1, đủ dấu tiếng Việt) cho mọi chữ: Regular và Bold; nhúng file `.ttf`, kèm `OFL.txt`. Bật subpixel positioning tắt, hinting nhẹ.
- **Phông số pixel** tự sinh (`tools/sinh_phong_so.py`): chữ số 0–9, `+ - / % × .` và chữ "Né!" "Độn!" — ô 5 × 7, viền 1 px; dùng cho số sát thương nổi và bộ đếm.
  Không làm phông pixel có dấu cho chữ dài.
- Kiểm ngay ở M0: "Thủy, Hỏa, Ngư Tinh, Mộc Tinh, Lạc Long Quân, Trừ Yêu, Đầm Xác Cáo" hiển thị đúng dấu ở 8 px và 10 px.

## 9. Đa ngôn ngữ (Việt / Anh)

- Mọi chuỗi qua `tr("khoa")`; không chữ cứng trong cảnh/code. File chuẩn `localization/chuoi.csv` (`keys,vi,en`, Godot nhập thành `.translation`).
  Khóa đặt theo nhóm: `ui.lang.len_duong`, `kn.kim_da_tia.ten`, `kn.kim_da_tia.mo_ta`, `quai.tom_binh.ten`, `truyen.t1.loi`, `tt.tt01.ten`...
- Mô tả kỹ năng dùng **tham số** từ dữ liệu: `"Công +{pct}%"` để số liệu đổi trong JSON không phải sửa chữ.
- Tiếng Anh dài hơn tới 30%: mọi ô chữ phải chứa được bản Anh (test chụp ảnh cả hai ngôn ngữ, 07 §9).
- Thuật ngữ cố định:

  | Tiếng Việt | English |
  |---|---|
  | Lạc Long Quân | **Lạc Long Quân** (giữ dấu trong game, phông đủ dấu); chỉ tên app trên store viết "Lac Long Quan" |
  | Biển Đông | **the East Sea** — **cấm** "South China Sea" (test grep chặn chuỗi này trong `chuoi.csv` và mô tả store) |
  | Long Biên / Hồ Tây / Đầm Xác Cáo | Long Biên / West Lake (Hồ Tây) / Fox Corpse Marsh (Đầm Xác Cáo) — địa danh giữ dấu |
  | Hóa Rồng / Long Khí | Dragon Form / Dragon Qi |
  | Vỏ Sò / Ngọc Trai | Shells / Pearls |
  | Ấn Thủy Phủ | Water Palace Seal |
  | Mặt Trống Đồng | Bronze Drum |
  | Kim, Thủy, Mộc, Hỏa, Thổ | Metal, Water, Wood, Fire, Earth |
  | Song Kỹ / Thần khí | Twin Art / Relic |
  | Miếu / Chợ phiên / Ông Lão Chài | Shrine / Village Market / Old Fisherman |
  | Thư Tịch | Codex |
  | Ngư Tinh / Hồ Tinh / Mộc Tinh | Fish Demon / Nine-Tailed Fox / Tree Demon |
  | Tinh Anh | Elite |
  | Ác Mộng | Nightmare |
  | Tương truyền / Theo khảo cổ / Sáng tạo của game | Legend says / Archaeology / Created for the game |
  | Trùm / Trùm phụ | Boss / **Mini-boss** (không "Sub boss") |
  | Kỹ năng / phép (thẻ) | **skill** — "art" chỉ trong Twin Art (Song Kỹ) |
  | Lao Đồng / Nỏ Đồng / Rìu Xéo / Long Châu | **Bronze Javelin** (lao là để ném — không "Spear") / Bronze Crossbow / **Crescent Axe** (lưỡi xéo hình thuyền, bay vòng cung rồi về tay — không "Slant Axe") / Dragon Pearl |
  | Thành tựu / Trang phục / Thử thách ngày / Rương ngày / Luyện trùm / Tranh truyện | Feats / Outfits / Daily Trial / Daily Chest / Boss Practice / Story Paintings (tên màn viết hoa từng chữ) |
  | Cấp (vũ khí, ô Mặt Trống) | Lv |

  Chính tả Anh–Anh (Armour, colour, Armoury). Vỏ Sò / Ngọc Trai là tên tiền: viết hoa **Shells / Pearls** ở chữ giao diện; lời văn (`*.loi`,
  thoại Ông Lão Chài, lời rương) giữ chữ thường. Tên riêng giữ dấu cả trong bản Anh: Lạc Long Quân, Long Quân, Âu Cơ, Đông Sơn, Long Biên,
  Lĩnh Nam chích quái; tên quái / trùm luôn dịch nghĩa (Fish Demon, không "Ngư Tinh"). `tests/test_ngon_ngu.gd` chặn chữ Việt ngoài các tên này.

- Tên quái dịch nghĩa (Tôm Binh → Shrimp Soldier). Tranh truyện tiếng Anh dịch sau khi lời tiếng Việt đã khóa (03 §1.3).

## 10. Danh sách màn chụp duyệt (M5)

Agent Q chụp mỗi màn bằng kịch bản chạm (07 §9.4), **cả tiếng Việt và tiếng Anh**, ở 2 khung 270 × 480 và 292 × 633 (iPhone), rồi duyệt: chữ cắt,
nút chồng, chữ tràn ô, vùng an toàn, đạn khó thấy. Tên ảnh `man_<số>_<ngôn ngữ>_<khung>.png`.

| # | Màn | # | Màn |
|---|---|---|---|
| 1 | Khởi động | 17 | Hồ Tinh pha 2 (ba bóng người) |
| 2 | Tranh truyện (t1) | 18 | Mộc Tinh (bốn trống, bộ đếm HUD) |
| 3 | Phòng 0 – bước kéo | 19 | Hóa Rồng |
| 4 | Phòng 0 – bước vạch đỏ | 20 | Tạm dừng (lưới kỹ năng + mô tả) |
| 5 | Làng lần đầu (ít ô) | 21 | Hồi sinh? |
| 6 | Làng đủ ô + thẻ Tiếp tục | 22 | Kết quả thua (Bị hạ bởi + mẹo) |
| 7 | Chọn chương (Thường) | 23 | Kết quả thắng (chạy số + thẻ mới) |
| 8 | Chọn chương (Ác Mộng bật) | 24 | Mặt Trống Đồng (bảng ô) |
| 9 | Phòng chiến đấu chương 1 + HUD | 25 | Lò Đúc |
| 10 | Phòng chương 2 (đêm) | 26 | Thư Tịch – lưới |
| 11 | Phòng chương 3 | 27 | Thư Tịch – một trang + Luyện trùm |
| 12 | Chọn kỹ năng (có "→ Song Kỹ") | 28 | Thành tựu |
| 13 | Chọn kỹ năng (nút đổi trả phí) | 29 | Trang phục |
| 14 | Miếu | 30 | Thử thách ngày |
| 15 | Chợ phiên (4 món) | 31 | Rương ngày |
| 16 | Trùm phụ + thanh máu trùm | 32 | Cửa hàng (Stub) + Cài đặt (2 ảnh) |

**Cách chụp (story 007, 30/10/2026).** Khung thứ hai "292 × 633" ở trên tính theo phóng nguyên ×4 cũ; bản game phóng lẻ (`main.gd::_apply_pixel_scale`,
s = min(rộng/270, cao/480)) nên mọi máy dài hơn 16:9 đều có **bề ngang logic 270**: iPhone 1170 × 2532 → s 4,33 → **270 × 584**. Hai khung chụp
thật: **270 × 480** (Pixel 3 `adb shell wm size 1080x1920`) và **270 × 584 + đệm an toàn 33 px** (tai thỏ iPhone 47 pt; `wm size 1080x2337`
+ `--dem-an-toan=33`), trả `wm size reset` sau khi chụp. Kịch bản `tests/kich_ban/duyet32_*.txt` (`*_en.txt` cho bản Anh, cờ `--ngon-ngu=en`),
ảnh ở `production/qa/evidence/story-007/32-man/<khung>/<vi|en>/NN_<màn>.png`. Soát tự động trước khi chụp: `tests/test_ngon_ngu.gd` (khóa dịch,
chữ cứng, chữ Việt trong bản Anh) và `tests/kiem_chu_man.gd` (chữ tràn khung / khỏi nút / khỏi màn ở cả hai khung, nút < 36 px).
