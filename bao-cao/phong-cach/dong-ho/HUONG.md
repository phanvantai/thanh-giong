# Hướng "Đông Hồ sống động" — tuyên ngôn phong cách

> **Trận đấu là một bức tranh Đông Hồ đang chuyển động.**
> Giấy điệp lấp lánh, ván nét đen than, năm màu tự nhiên in phẳng. Nhân vật bầu bĩnh mà oai.
> Tranh in thì phẳng và tĩnh: **chỉ yêu khí và phép của Long Quân được phát sáng.**

Ảnh trong thư mục này đều sinh bằng code (Python + Pillow + numpy + scipy), không ảnh nguồn, không AI tạo ảnh:

| File | Nội dung |
|---|---|
| `mockup_tran.png` | 1080×1920: phòng "Bến Thuyền Đắm" chương 1, giữa trận: 7 quái, đạn, Chim Lạc Lửa nổ, số sát thương, HUD, vùng tai thỏ |
| `mockup_the.png` | 1080×1920: chọn 1 trong 3 kỹ năng: bánh xe Ngũ hành, 3 bậc Thường/Quý/Thần, dấu "Song Kỹ" |
| `mockup_trum.png` | 1080×1920: Ngư Tinh pha 3 + Long Quân Hóa Rồng. Dùng làm ảnh store số 1 (có băng chữ) |
| `bang_nhan_vat.png` | Long Quân (đứng, ném, Hóa Rồng), 5 quái chương 1 + Ốc Con, Thuồng Luồng: phóng to, cỡ thật, hình bóng; bảng màu |
| `xem_33.png` | 3 mockup thu còn 33%, để xem như trên điện thoại hoặc ảnh store nhỏ |
| `sinh/` | Toàn bộ script. Chạy `python3 sinh/sinh_tat_ca.py` (~90 s) để tạo lại mọi ảnh trên, kết quả lần nào cũng giống nhau |

---

## 1. Năm nguyên tắc

1. **In hai ván.** Mỗi mảng hình in ván nét đen trước, lan ra ngoài mảng đúng một độ dày nét, rồi in ván màu phẳng đè vào trong.
   Vì vậy mảng nào cũng có viền riêng, và mảng trên đè lên mảng dưới, giống tranh in thật (`Tranh.in_()` trong `dh_loi.py`).
2. **Hình bóng trước, chi tiết sau.** Mỗi nhân vật có một nét bóng phóng đại, tô đen thui vẫn nhận ra:
   mũ ba lông chim Lạc của Long Quân, râu dài của Tôm Binh, càng to của Cua Đá, chuông và xúc tu của Sứa, mỏ kiếm của Cá Kiếm, vỏ xoắn của Ốc.
   `bang_nhan_vat.png` có cột "hình bóng" để kiểm điều này.
3. **Chất Việt nằm ở vật thể, không nằm ở chữ.** Thuyền Đông Sơn mũi chim, cột đá răng cưa, mặt trống đồng trên cửa, chim Lạc đồng, lưới chài,
   cọc tre, thúng chai, rau muống biển. Không có mái cong, torii hay chữ Hán (danh sách cấm ở 06 §4). Sóng nước vẽ theo lối
   "Lý ngư vọng nguyệt": sóng lượn có vệt bạc đầu. **Không** dùng vảy sóng tròn đồng tâm (seigaiha) vì dễ bị đọc thành hoa văn Nhật.
4. **Phòng là một bức tranh có bố cục**, không phải hộp gạch. Mỗi phòng có một điểm nhấn trên (cổng đồng và 2 cột lửa),
   một khối nặng mỗi bên (ghềnh đá / xác thuyền), mép tự nhiên (bờ sóng, cồn cỏ, đầm san hô) và giữa phòng để trống cho trận đánh.
5. **Đọc được trước, đẹp sau.** Đạn địch, vạch báo trước và số sát thương nằm ở tầng trên cùng, dùng màu và cấu trúc riêng (§6).
   Nền giữ tương phản thấp: vân cát in cùng tông, bóng lá dừa mờ.

## 2. Quy tắc nét

| Đối tượng | Nét ngoài (px ảnh @1080 rộng) | Nét trong |
|---|---|---|
| Long Quân, quái thường | 4 đơn vị × tỉ lệ ≈ **5–6 px** | 1,2–2,4 đơn vị (vảy, lông, khía) |
| Quái nhỏ (Ốc Con, Ong) | 3,6 đơn vị ≈ **4 px** | 1–1,6 |
| Trùm (Ngư Tinh, Mộc Tinh) | 5 đơn vị × 1,85 ≈ **9 px** | 2–2,6, **vạch khắc trắng ngà** `#E9E2CF` trên thân đen (nối với tranh khắc gỗ t2) |
| Vật thể cảnh | 4–5,5 px | 2 px |
| Giao diện | 4–6 px | 2 px |

- Màu nét là **đen than `#1A1410`**, không dùng đen tuyền. Riêng đạn địch có vòng mực bao ngoài (§6).
- Mép nét được làm rung nhẹ (`run()`, ±0,6–1,2 px, tần số thấp) cho giống nét dao khắc tay. Không làm rung trên mặt nhân vật.
- Nét rộng đều cho thân, **nét thon** (`thon()`) cho lông, râu, vây, ngọn lửa. Đầu nét tròn.

## 3. Bảng màu

Năm màu tự nhiên của tranh Đông Hồ, bão hòa nâng khoảng 15% cho màn hình, cộng màu chất liệu. Mã hex chuẩn nằm trong `BANG` của `dh_loi.py`.

| Nhóm | Tên | Hex | Dùng cho |
|---|---|---|---|
| Ván nét | đen than | `#1A1410` | mọi nét |
| Giấy | giấy điệp · sáng · tối | `#F2E8CF` · `#FBF5E6` · `#DCCDA8` | HUD, thẻ, tranh truyện |
| Đông Hồ | đỏ son · đậm | `#C8402A` · `#8E2A1A` | khố Long Quân, Tôm, vây Ngư Tinh, ấn son HUD |
| | vàng hoa hòe · đậm | `#F0B534` · `#C2861E` | vây rồng, chim Lạc Lửa, chí mạng |
| | xanh chàm · đậm · nhạt | `#2B5F80` · `#183A55` · `#6E9DB4` | biển, áo choàng, Cá Kiếm |
| | xanh lá · lá non | `#4E9A47` · `#97AE5E` | rêu, Thuồng Luồng, muống biển |
| | hồng gỗ vang · nhạt | `#E6A39A` · `#F6C9C3` | má hồng, Sứa, hoa muống |
| Chất liệu | da · tối | `#F0BA8E` · `#CF8E62` | |
| | gỗ · sáng | `#7C4A2A` · `#AE7442` | thuyền, cán lao |
| | đồng · sáng | `#BC8A3A` · `#EBCB78` | trống, cửa, nút HUD |
| | đá ghềnh · tối | `#5E6E73` · `#3A484E` | ghềnh, cột |
| | cát · tối | `#EBD5A0` · `#D6B87C` | sàn chương 1 (giấy điệp nhuộm vàng) |
| **Phe Long Quân** | ngọc · sáng | `#36B7A6` · `#A6EBDD` | **chỉ** dùng cho Long Khí, rồng nước, Rắn Nước, đạn nước |
| **Dành riêng cho đạn địch** | lõi A · lõi B · viền | `#FF2E88` · `#B8FF2E` · `#FFE3F0` | không dùng ở bất kỳ chỗ nào khác |
| Báo trước | đỏ báo | `#E8352A` | vạch, vòng, quạt báo đòn |

**Ba ván màu, không gradient.** Mỗi mảng lớn có thêm tối đa hai "ván" phẳng: một mảng tối hình lưỡi liềm ở phía dưới-phải
(tạo bằng `mask − mask dịch lên-trái`) và một vệt sáng điệp ở phía trên-trái. Không gradient mịn trên nhân vật.

**Lem màu.** Màu tô nhân với một nhiễu tần số thấp ±6% (`bat_lem()`), giống mực in tay ăn giấy không đều. Nét đen và giao diện không bị lem.

**Giấy điệp.** Áp lên toàn cảnh sau khi vẽ: thớ giấy (lớp nhân) và vảy điệp (chấm sáng ánh ngọc trai, lớp cộng).
Trong game, lớp vảy điệp là một texture riêng, nhân với `0,5 + 0,5·sin(t·1,3 + pha)` trong shader, nên giấy lấp lánh nhẹ khi chơi.

**Kiểm màu (`sinh/kiem_mau_dh.py`, đã chạy, ĐẠT).** Dùng CIEDE2000 như `tools/kiem_mau.py`, và quét cả các mã hex viết thẳng trong script.

| | 3 màu gần nhất (ΔE00) |
|---|---|
| Lõi A `#FF2E88` | hồng tối 21,3 · hồng vang 24,1 · … |
| Lõi B `#B8FF2E` | lá non 21,3 · thân tre 21,6 · … |
| A – B | 87,3 |
| Viền `#FFE3F0` so với nền | giấy 20,8 · cát 27,4 |
| Vòng tương phản tốt nhất (mực L\*7 hoặc ngà L\*93) so với 11 nền | ΔL\* ≥ 47 trên mọi nền |

Lần chạy đầu, công cụ bắt được hai màu tôi chọn bằng mắt bị trượt: hồng `#E9909C` cách lõi A 16,7, và lá non `#A2C95A` cách lõi B 13,6.
Cả hai đã được đổi sang màu hiện tại. Mọi màu mới thêm sau này đều phải qua công cụ này.

## 4. Tỉ lệ nhân vật

- **Long Quân:** đầu cao bằng 0,44 thân (tỉ lệ bầu bĩnh 1 : 2,3). Mũ ba lông chim Lạc vuốt ngược ra sau, cao thêm 35%.
  Mày rậm xếch cho vẻ oai, má hồng tròn như trẻ em trong tranh Đông Hồ. Tóc ngắn búi, dải trán bằng đồng, hình xăm sóng trên cánh tay
  (người Lạc Việt xăm mình), áo lông vũ màu ngọc, khố đỏ son viền răng cưa, lao đồng mũi lá có tua đỏ.
- **Quái:** mắt to tròn trắng và đen (dễ thương), nhưng mỗi con có một chi tiết hung như mày cau, răng hay nanh.
  Thân chiếm 60–70% khung, phần còn lại dành cho chi tiết bóng.
- **Trùm:** mặt nhìn chính diện, to bằng 45% bề ngang màn hình, mắt vàng hòe phát sáng, thân đen chàm khắc vạch trắng.

**Kích thước hiển thị đề xuất** (hitbox và luật chơi giữ nguyên như 03 / 07; chỉ hình vẽ lớn hơn):

| Đối tượng | Hiện tại (06 §1) | Đề xuất (logic) | Texture vẽ ở ×4 |
|---|---|---|---|
| Long Quân | 24×24 | **40×44** (kể cả mũ lông) | 160×176 |
| Quái thường | 10–24 | **24–40** | 96–160 |
| Quái nhỏ (Ốc Con, Ong, Mầm Gỗ) | 10–12 | 16–20 | 64–80 |
| Đầu Thuồng Luồng / đốt | 24 / 16 | 40 / 28 | 160 / 112 |
| Đầu Ngư Tinh / đốt | 48×40 / 24 | 120×100 / 44 | 480×400 / 176 |
| Rồng nước (Hóa Rồng) | 16 + 3×12 | đầu 40, thân rộng 24→6 | vẽ theo chuỗi đốt |
| Đạn địch | 6–10 | 7–9 (đường kính lõi) | 28–36 + quầng |
| Biểu tượng kỹ năng | 32 | 32 (thẻ), 16 (danh sách) | 128 / 64 |

Lý do tăng cỡ: trên máy 1080p, con tôm 16 logic chỉ cao 64 px. Ở cỡ đó không chứa nổi hình bóng có cá tính, và đây chính là lời chê
"quái nhỏ nhạt" của chủ dự án. Cỡ mới tương đương Archero: nhân vật chiếm khoảng 1/7 bề ngang màn hình.

## 5. Ánh sáng và chiều sâu

- **Một nắng chung từ trên-trái** cho mọi chương. Ván tối của nhân vật nằm dưới-phải. Bóng đổ của vật thể là một lớp nhân
  màu nâu-chàm `#2A1E14`, mờ 10–16 px, đổ xuống-phải theo chiều cao vật. Cọc tre đổ bóng dài, ghềnh đá có vách đứng khắc sọc dọc.
- **Lớp nắng toàn cảnh:** góc trên-trái ấm ×1,06, góc dưới-phải mát ×0,86, cộng tối viền nhẹ. Áp lên cảnh và nhân vật, không áp lên đạn và HUD.
- **Nguồn sáng điểm:** lửa trên cột, lò rèn, miệng trùm, Long Khí. Vẽ bằng quầng cộng sáng (pre-baked sprite trong game).
- **Bóng lá dừa** của cây đứng ngoài khung đổ lên cát, lắc nhẹ theo gió (shader dịch UV). Lớp này tạo chiều sâu và cảm giác trưa nắng
  miền biển mà không chiếm ô nào của sàn.
- **Theo chương:** chương 1 là trưa nắng. Chương 2 (đêm) hạ nền ×0,58 rồi trả sáng theo nguồn lửa cáo và ma trơi (`chieu_sang()` trong
  `mockup_trum.py`; pha 3 Ngư Tinh đã dùng cách này). Chương 3 là rừng xanh rêu, nắng xuyên tán thành vệt và có đom đóm.

## 6. Giữ đạn đọc được

1. **Bốn lớp cố định** cho mọi đạn địch: quầng mờ cùng màu lõi, rồi **vòng mực đen** 3 px, rồi **vòng ngà** `#FFE3F0` 4 px, rồi lõi màu
   dành riêng, rồi chấm sáng trắng. Vòng đen nổi trên nền sáng (cát, giấy), vòng ngà nổi trên nền tối (biển, hang, đêm).
   Trên mọi nền thử, luôn có một vòng tương phản ΔL\* ≥ 47.
2. **Chỉ yêu khí phát sáng.** Cảnh và nhân vật không có quầng sáng nào cùng màu hồng hay xanh chanh. Lửa trang trí dùng đỏ son và vàng hòe.
3. **Không chấm trắng rời trên nền.** Bản mockup đầu có bọt sóng là các chấm trắng nhỏ và bị lẫn với đạn. Bây giờ bọt luôn là vệt dài bám đỉnh sóng
   hoặc hình vỏ sò bám bờ.
4. **Báo trước đòn:** dải đỏ `#E8352A` alpha 0,2–0,45, có **sọc chéo** (người mù màu vẫn đọc được), viền đứt đỏ đậm và mũi tên chữ V
   chỉ hướng húc. Vòng báo có vòng trong thu dần (đếm ngược). Vạch ngắm của Tôm Binh là chấm son đứt.
5. **Đạn của Long Quân** chỉ dùng đồng, vàng và ngọc, có vệt gió trắng phía sau, không bao giờ là chấm tròn. Phân biệt với đạn địch bằng cả hình lẫn màu.
6. **Số sát thương** in chữ đậm, viền mực 6 px. Thường màu trắng ngà. Chí mạng màu vàng hòe trên dấu nổ răng cưa đỏ son.
7. **Thứ tự lớp vẽ:** nền → bóng → vật thể → báo trước → nhân vật (theo y) → giấy + nắng → phép và nổ → **đạn địch** → số → HUD.

## 7. Độ phân giải gốc và cách scale

- **Luật chơi giữ khung logic 270×480** (07 không đổi: va chạm, sơ đồ 16×26, bot, replay).
- **Hình vẽ ở 4 px cho mỗi px logic** (1080 rộng). Đổi Godot sang `stretch_mode = canvas_items`, `scale_mode = fractional`, texture filter
  **Linear + mipmap**. Sprite đặt `scale = 0.25` trong hệ logic. Vì hình mềm (không phải pixel art) nên scale lẻ như ×4,33 (1170) hay
  ×4,78 (1290) vẫn sắc. Không còn ràng buộc scale nguyên.
- **Hai bộ xuất:** ×4 (mặc định) và ×6 (máy ≥ 1290 rộng và iPad). Hình là vector sinh bằng code nên xuất bộ mới chỉ tốn thời gian chạy lại
  script, không phải vẽ lại.
- **Máy dài (20:9):** phần dư trên và dưới vẽ tiếp biển hoặc cồn cát của chương (đã vẽ tràn trong mockup). Biển chạy lên sau HUD,
  nên phòng không bị cắt cụt thành hộp.
- **Vùng an toàn:** HUD là dải giấy điệp, đặt dưới `safe_area.top`. Trên máy có tai thỏ, phần giấy phía trên chỉ chứa giờ và pin của hệ thống.
  Nút ≡ có vùng chạm 144×144 px (36 logic).

## 8. Sinh bằng code thế nào

```
dh_loi.py        mask khử răng cưa (×4), in 2 ván, nét thon, Catmull-Rom, bóng, quầng, giấy điệp, lem màu
dh_nhan_vat.py   Long Quân (tham số tư thế), rồng nước theo đường cong (chuỗi đốt bất kỳ)
dh_quai.py       5 quái + Ốc Con + Thuồng Luồng (đầu, đốt, đuôi)
dh_trum.py       Ngư Tinh: đầu (tham số há 0..1, sáng miệng), đốt chân rết (pha chân), đuôi; lò rèn
dh_canh.py       bộ cảnh chương 1: sóng cuộn, bờ bọt, ghềnh 3/4, thuyền Đông Sơn, cọc tre, lưới, san hô, thúng chai,
                 muống biển, cồn cỏ, vũng nông, cổng đồng, cột lửa, mặt trống đồng, bóng lá dừa, vân cát
dh_fx.py         đạn địch 4 lớp, lao đồng, vạch/vòng báo, số, Chim Lạc Lửa, nổ hoa lửa, Rắn Nước
dh_ui.py         HUD, thanh, huy hiệu Ngũ hành, thanh máu trùm, băng chữ
dh_bieu_tuong.py quy tắc biểu tượng kỹ năng (xu màu hành + hình in + vành bậc); 16 kỹ năng đã có hình
kiem_mau_dh.py   kiểm đạn đọc được (CIEDE2000 + ΔL*)
```

- **Mọi hình là hàm có tham số và seed:** `ghenh(cx, cy, rx, ry, cao, seed)` sinh ra vô số khối đá khác nhau, cùng một luật.
  Một chương = một **bộ đồ nghề** khoảng 12 vật thể + 1 vân sàn + 1 kiểu nước. Ô `#` trong sơ đồ 16×26 được gán vật thể theo seed của
  phòng: cụm `#` lớn thành ghềnh hoặc thuyền, `#` lẻ thành cọc tre hoặc san hô. Ô `~` thành sóng cuộn có bọt bờ tự động theo đường viền.
  Nền mỗi phòng được nướng (bake) thành một texture 1024×1664, còn biển là một lớp riêng cuộn UV.
- **Hoạt cảnh:** cách khuyến nghị là cutout, tức xuất từng bộ phận (đầu, thân, tay, lao, mũ lông, xúc tu…) thành sprite riêng với điểm khớp,
  rồi tween trong Godot. Cách này cho chuyển động mượt mà chỉ cần ít ảnh. Thứ gì có tham số liên tục (miệng há, nhịp chân rết, xúc tu sứa,
  ánh sáng) thì nướng sẵn 4–8 khung bằng chính hàm vẽ.
- **Shader (GLSL ngắn):** cuộn UV sóng (mỗi hàng ngược chiều), lấp lánh vảy điệp, lắc bóng lá dừa, chớp trắng khi trúng, viền Tinh Anh.
- **Chuyển chương:** đổi bộ đồ nghề và bảng chất liệu. Ngũ sắc Đông Hồ và giấy điệp dùng chung cho cả ba chương. Chương 2: tím than,
  lửa cáo, ma trơi, rào tre, lò gạch, hang đá vôi. Chương 3: xanh rêu, rễ, nấm vàng, ruộng bậc thang, trống đồng **đặt trên giá**.

## 9. Ước lượng chi phí làm đủ game

Đơn vị là ngày-agent (một agent mỹ thuật làm và tự duyệt bằng tờ tổng hợp). Lõi vẽ, bảng màu và luật đạn đã xong trong đợt này.

| Hạng mục | Khối lượng | Ngày |
|---|---|---|
| Bộ đồ nghề cảnh: 3 chương × ~12 vật thể + sàn + nước + viền | đã có 70% chương 1 | 6 |
| 15 quái thường + 3 quái phụ: thiết kế + cutout + 3 hoạt cảnh | 0,5 ngày/con | 9 |
| 6 trùm (ghép mảnh, pha, khung miệng, nổ chết) | 2 ngày/trùm | 12 |
| Long Quân: 4 hướng × đứng/chạy/ném/trúng/chết + Hóa Rồng + 4 trang phục (đổi bảng màu) | | 5 |
| 30 kỹ năng + 5 Song Kỹ + 5 Thần khí (luật sẵn có, mỗi hình 5–15 dòng) | 40 biểu tượng | 3 |
| Giao diện đầy đủ (Làng, Mặt Trống, Lò Đúc, Thư Tịch, thẻ chương, cửa hàng…) | ~14 màn | 6 |
| 8 tranh truyện (khớp với lối khắc gỗ t2 hiện có) | | 5 |
| Icon app + feature graphic + 6 ảnh store | | 2 |
| Tích hợp Godot: shader, đổi scale, atlas, đo hiệu năng | | 5 |
| Duyệt văn hóa và chỉnh sửa (danh sách cấm, đối chiếu mô-típ Đông Sơn) | | 3 |
| **Tổng** | | **≈ 56 ngày-agent** (3 agent song song: khoảng 4 tuần) |

Thời gian chạy máy không đáng kể: vẽ lại cả bộ mất vài phút trên laptop.

## 10. Hiệu năng mobile

- **Nền nướng sẵn:** mỗi phòng 1 texture 1024×1664 nén ASTC 6×6 (≈ 0,8 MB), cộng 1 lớp biển 512² cuộn UV, cộng 1 lớp bóng lá.
  Chỉ phòng hiện tại và phòng kế tiếp nằm trong VRAM.
- **Nhân vật và quái:** 1 atlas 2048² mỗi chương (ASTC ≈ 1,9 MB) cộng 1 atlas chung (Long Quân, giao diện, đạn).
- **Đạn:** 1 `MultiMeshInstance2D` dùng 2 texture (A, B) có sẵn 4 lớp. Quầng mờ nướng vào texture, không blur lúc chạy.
  300 viên tương đương 1 draw call.
- **Quầng sáng và nắng:** sprite cộng sáng có sẵn và 1 lớp nhân toàn màn (1 pass). Giấy điệp là 1 texture lặp 512² nhân và cộng trong
  shader nền, không áp lên từng sprite.
- **Overdraw:** sàn phẳng một lớp, vật thể là sprite cắt sát. Mục tiêu 60 fps trên máy tầm trung 2022 (Adreno 610 hoặc Apple A13).
  Ngân sách khoảng 40 draw call mỗi khung.
- **Dung lượng tải về** cho mọi hình ước khoảng 25–35 MB ở bộ ×4. Bộ ×6 tải thêm theo nhu cầu.

## 11. Rủi ro và cách giảm

| Rủi ro | Mức | Cách giảm |
|---|---|---|
| Bị đọc là "hoạt hình vector chung chung" chứ không phải Đông Hồ | Trung bình | Giữ chặt 3 chữ ký: giấy điệp lấp lánh + lem màu, ngũ sắc tự nhiên (không neon ngoài đạn), mô-típ Đông Sơn trên mọi vật đồng. Tranh truyện dùng lối khắc gỗ t2 làm cầu nối |
| Nhầm lẫn văn hóa (mũ lông giống thổ dân châu Mỹ, sóng giống seigaiha Nhật, rồng giống Trung Hoa) | Cao | Đã sửa trong đợt này: mũ thành 3 lông vuốt ngược kiểu người đội lông chim trên trống đồng; sóng đổi sang lối Lý ngư; cổng bỏ mái cong. Rồng nước: thân ngọc, mõm cuộn, không sừng hươu, không mây Trung Hoa. Cần người Việt duyệt ở M3 |
| Đông quái và nhiều phép làm rối mắt | Trung bình | Luật 4 lớp đạn và thứ tự lớp; nền tương phản thấp; tùy chọn "giảm hiệu ứng" hạ quầng phép xuống 50% |
| ΔE2000 không bắt hết mọi trường hợp lẫn màu | Thấp | Thêm luật ΔL\* của vòng tương phản; chạy `kiem_mau_dh.py` trong CI; xem ảnh 33% |
| 40+ sinh vật vẽ bằng code bị lệch phong cách nhau | Trung bình | Dùng chung `in_()`, `TOI`, độ dày nét theo đơn vị; tờ tổng hợp hình bóng mỗi chương; cổng duyệt M3 |
| Hoạt cảnh làm bằng code bị cứng | Trung bình | Cutout + tween có easing, co giãn kiểu squash-stretch, khung bổ sung cho đòn mạnh. Làm mẫu Tôm Binh trước khi nhân rộng |
| Phông Be Vietnam Pro thiếu glyph (→, ←) | Thấp | Đã tránh trong mockup; mũi tên giao diện vẽ bằng hình |
| Đổi 06 §1 (pixel art 24 px) sang hình mềm | Trung bình | Chỉ là quyết định hiển thị; hitbox, sơ đồ và bot không đổi. Cần sửa `project.godot` (stretch, filter) và `khung_hinh.json` |

---

## Đoạn quảng bá

**"Đông Hồ sống động": trận đánh là một bức tranh làng Hồ đang chuyển động.** Trên nền giấy điệp ánh vảy sò, mọi hình đều được in
bằng ván nét đen than và năm màu tự nhiên: đỏ son, vàng hoa hòe, xanh chàm, xanh lá, hồng gỗ vang. Lạc Long Quân bầu bĩnh mà oai,
đầu đội ba lông chim Lạc. Lũ Tôm Binh, Cua Đá, Sứa Lửa tròn xoe dễ thương nhưng đứa nào cũng có hình bóng riêng.
Bờ biển Ngư Tinh có thuyền Đông Sơn mũi chim, thúng chai, lưới chài, cổng đồng in mặt trống. Trong tranh chỉ hai thứ được phát sáng:
yêu khí của địch và phép của Long Quân, nên đạn luôn nổi trên mọi nền. Mọi nét đều sinh bằng code: vẽ lại ở độ phân giải nào cũng sắc,
nhân ra 15 quái, 6 trùm và 40 biểu tượng bằng cùng một luật. Một phong cách không game nào khác có được, vì nó là tranh của người Việt.
