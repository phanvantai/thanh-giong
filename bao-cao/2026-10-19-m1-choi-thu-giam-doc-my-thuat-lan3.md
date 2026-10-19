# Chơi thử M1: giám đốc mỹ thuật, lượt 3 (19/10/2026, Pixel 3 thật)

Bản: `8ec5b88` cộng cây làm việc, **APK debug build lúc 22:33** (luồng Q, `2026-10-19-m1-pixel3-lan3.md`). Máy: Pixel 3 `89NX0C3U2`, 1080 × 2160.
Tôi chấm độc lập, không đọc và không sửa code.

## 0. Trả lời chủ dự án: "sao tao vẫn thấy chạy game trên máy mac??"

**Luồng này không mở cửa sổ Godot nào trên Mac.** Tôi không mở editor, không dùng `--always-on-top`, không dùng `--write-movie`. Trên Mac tôi chỉ xem ảnh,
trích khung bằng ffmpeg, ghép ảnh bằng Pillow, và gọi `tools/pixel3.sh`.

Lúc 23:24 tôi kiểm `ps`. Trên Mac có đúng **một** cửa sổ game Godot:
**`/Users/november/Developer/mistmarch/build/Mistmarch.app` (PID 70620, mở lúc 19:49)**. Đây là game **Mistmarch, một dự án khác**, không phải
Lạc Long Quân. Nó đã mở từ trước mọi lượt M1 hôm nay. Báo cáo Pixel 3 của Q (lượt 2, lượt 3) và báo cáo lượt 2 của tôi cũng thấy nó.
Cửa sổ anh đang thấy rất có thể là cái này. Tôi **không tắt nó** vì nó không thuộc dự án này. Muốn tắt thì đóng app hoặc chạy `kill 70620`.

Các tiến trình Godot khác của Lạc Long Quân trên Mac đều có cờ `--headless`, nên không có cửa sổ. Còn một tiến trình đáng để ý:
`mo_phong.gd --lan=1 --phut=0.5 --seed=3 --kiem-phat-lai` (PID 18791, chạy từ **21:40**, tức đã hơn 1 giờ 40 phút cho một lượt 0,5 phút).
Có vẻ nó bị treo. Đây là việc của **C**: kiểm rồi tắt nó.

Tôi giữ máy tên `gdmt3` từ **23:21:49 đến 23:23:11** (khoảng 1,5 phút, sau khi chờ `nguoi-choi-1` trả máy) rồi `tha` ngay.

---

```
Đã tay: 7,5/10      Đọc được: 7,5/10      Công bằng khi chết: 8/10      Đẹp/cá tính: 8,5/10
Nhịp phòng: hai bot qua 10 phòng đều trong 3:45 (khoảng 22 s mỗi phòng). Tôi đứng yên ở Thuồng Luồng thì chết sau khoảng 40 s (có một lần Hóa Rồng)
Lỗi chặn: 0      Lỗi thường: 6      Lỗi nhỏ: 7
Kết luận: ĐẠT theo phiếu docs/07 §9.7 (ba mục ≥ 7, 0 lỗi chặn). Lỗi chặn C1 của lượt 2 (trùm vẽ đè lên người chơi) đã sửa.
           Về mỹ thuật: ở ảnh 100%, bản này bằng hoặc hơn mockup ở mọi cảnh. Ở ảnh 33%, phòng thường và màn thẻ đã ngang mockup.
           Cảnh trùm vẫn thua mockup_trum về độ to của trùm. Khoảnh khắc hạ trùm chưa có cao trào.
```

---

## 1. Đã xem và chơi những gì

| # | Nguồn | Thấy gì |
|---|---|---|
| 1 | Ảnh của Q `anh-2026-10-19-pixel3-lan3/` (53 JPG, gọi tắt **[Q:tên]**) | Đủ 10 phòng của hai bot, Miếu, Thuồng Luồng, chọn thẻ, đổi thẻ, vò dầu, chạm tay |
| 2 | **Video gốc của Q** (`hh_b.mp4`, `tb_a.mp4`, `tay.mp4`), tôi tự trích khung | Hóa Rồng mỗi 0,2 s [10]; vò dầu nổ mỗi 0,2 s [11]; trùm mỗi 1 s [12]; **hạ trùm** mỗi 0,2 s [16]; từ lúc hạ trùm tới màn Kết quả [13] |
| 3 | **Tôi chơi trên máy**: `bao-cao/choi-thu/gdmt_l3_chet.txt`, `--seed=5 --phong=10 --long-khi=95`, **không bất tử**, quay 60 s | Hóa Rồng, đứng yên tới chết, bảng Hồi sinh, màn THUA [14][15]. Các dòng KIỂM: `long_khi = 100`, `trang_thai = dragon`, `mau = 60/100`, `man_hinh = hoi_sinh`, `man_hinh = ket_qua`. Không có `LỖI kịch bản` |
| 4 | Ghép ảnh khoảng 33% (cao 640 px trên 2160 px gốc) cạnh mockup | [01][02] trận thường, [03] trùm, [04] thẻ, Miếu và Kết quả |

Âm thanh tôi không nghe được. Chủ dự án cần nghe thử trên máy (**E**).

---

## 2. Lỗi của lượt 2: đã sửa chưa

| Lỗi lượt 2 | Bây giờ | Dẫn chứng |
|---|---|---|
| **C1 (chặn)**: trùm vẽ đè lên Long Quân | **Đã sửa.** Khi Thuồng Luồng trồi lên sát người chơi, Long Quân vẫn được vẽ **trên** trùm, có viền nghệ. Tôi xem mọi khung 0,2 s lúc trùm cắn sát và không khung nào mất hình | [Q:hh_p10_trum_lao], [12] giây 4–6, [16] giây 34,6–35,4 |
| T1: rồng nhỏ, 3–4 ô | **Đã sửa.** Rồng dài khoảng 6–8 ô, có đầu sừng, bờm nghệ, thân đốt chàm, cong khi lượn, dài ngang thân trùm | [10], [Q:kb_hoa_rong_giua], [Q:tay_p10_hoa_rong_lao_trum] |
| T2: dải mực chết khoảng 15% dưới đáy | **Đã sửa.** Dải này nay là **chân tranh**: lề giấy có hoa văn trống đồng (vòng tròn đồng tâm nối dải chéo), đúng chất in | mọi ảnh |
| T3: băng HÓA RỒNG chỉ đứng 0,5 s, thiếu dòng phụ | **Đã sửa.** Băng đứng khoảng **0,8 s** (4 khung ở 5 fps). Có dòng phụ son ("cuộn sóng Biển Đông", "quật Thuồng Luồng giữa sóng"), mép giấy xé và triện TRỪ YÊU, khớp `mockup_trum` | [10] giây 66,2–66,8 |
| T4: trùm nhỏ, dưới 15% màn | **Sửa một phần.** Thuồng Luồng to hơn: đầu khoảng 2,5 ô, thân khoảng 6 ô, mào son. Ở 33% nó vẫn chỉ chiếm khoảng 8–10% màn, trong khi mockup là khoảng 35% (xem T1 mới) | [03] |
| T5: bàn thờ Miếu khoảng 3 ô | **Đã sửa.** Trống đồng thờ khoảng 8 ô làm tâm hòn đảo hình bầu, hai đuốc. Đẹp | [08] |
| T6: lưới phòng 2 là chữ nhật phẳng | **Đã sửa.** Lưới căng trên cọc, có mắt lưới | [09] `tb_p02` |
| T7: màn QUA PHÒNG 10 có nền của phòng khác | **Chưa sửa** (xem T3 mới) | [13], [04] ảnh cuối |
| Nhỏ: "×2" sát "Biển Đông" | Đã sửa: "×2" nằm trong đầu phải thanh Long Khí | [05] |
| Nhỏ: cột sáng hang phòng 9 là băng trong suốt | **Chưa sửa** | [02] ảnh cuối |
| Nhỏ: mảng bóng mềm trong nước và dải xám dưới bọt | **Chưa sửa.** Ở phòng 1–3 vẫn có một vệt tối mờ trong biển góc trên phải | [11] mọi khung, [07] |
| Nhỏ: bảng Hồi sinh không có nút quảng cáo giả lập | **Chưa có.** Chỉ có "30 Ngọc" và "Thôi" | [15] |

---

## 3. Lỗi chặn

Không có.

---

## 4. Chấm điểm

### 4.1. Đẹp/cá tính: 8,5/10 (so mockup, luật bản sắc docs/06 §0)

**Ảnh 100%: bằng hoặc hơn mockup** ([Q:hh_p10_trum_lao], [Q:kb_vo_dau_chay], [Q:hh_p09]):
- Nét dao, nền giấy, mực, chàm, son, nghệ đều đúng. Tôm Binh, Cua Đá, Ốc Mượn Hồn, Cá Kiếm, vò sành, vò dầu rái quai son, xác thuyền
  có mạn răng cưa Đông Sơn, mỏ neo, nhím biển, nhũ đá: tất cả đều "in được bằng ván khắc gỗ".
- Vòng báo nổ của vò dầu và quạt báo trước của trùm là **nét gạch son**, không phải gradient. Đúng luật.
- Thuồng Luồng mới (thân đốt đen vảy khắc, mào và vây son, mắt tròn trắng đồng tâm, răng trắng) có cá tính rõ và đọc ngay là yêu nước.
- Màn chọn thẻ ([04]) bám `mockup_the` rất sát: viền nét đứt, khung QUÝ chàm, huy hiệu tròn theo hành, tia sáng in sau bảng.
  Màn Miếu, Hồi sinh, THUA và QUA PHÒNG 10 cùng một bộ giấy, có triện.

**Ảnh 33%: phòng thường ngang mockup, cảnh trùm còn thua** ([01][02][03]):
- Mỗi phòng có hình dạng riêng và một điểm nhấn lớn: mỏ neo (phòng 1), hai xác thuyền (2, 3), hồ nông có giếng tối (4), trống đồng Miếu (5),
  lối đá giữa hai dải nước (6), cọc đáy chữ V có lưới (7), bãi nhím (8), hang nhũ (9), hồ hạt đậu (10). Không ai gọi bản này là "nhạt" được nữa.
- Chân tranh trống đồng giải quyết dải chết của lượt 2.
- **Còn thua ở cảnh trùm**: trong `mockup_trum`, trùm chiếm nửa trên màn và rồng chạy chéo hết nửa dưới. Ở bản này, hồ chiếm khoảng 45% sân,
  trùm là một con rắn dài khoảng 6 ô bơi trong hồ, và quanh hồ là cát trống. Ở 33%, ảnh trùm chưa phải ảnh store.
- Mật độ ở 33% thấp hơn mockup: mockup có 7 quái và khoảng 15 viên đạn cùng lúc. Bản này thường chỉ có 3–5 quái, và giữa nhiều phòng là một mảng cát trống lớn
  (phòng 1, 8 và nửa dưới phòng 5). Đây là chuyện nhịp chơi nhiều hơn là chuyện hình, nên tôi chỉ trừ ít.

**Trừ điểm**: các lớp alpha phẳng còn sót lại (cột sáng hang, vệt tối trong biển, nền băng tên trùm). Ngoài ra, đá phòng 7 có màu hồng đất,
gần màu hồng chỉ dành cho đạn địch. Chi tiết ở mục 6.

### 4.2. Đã tay: 7,5/10
- Hóa Rồng nay có nhịp đầy đủ: nổ nhũ vàng ở chân, băng chữ 0,8 s có dòng phụ, rồng lượn khoảng 3 s, rồi nổ nhũ khi kết thúc. Số sát thương bay liên tục [10].
- Chớp trắng khi trúng, số nổi, số chí mạng khung son, "Né!", vỏ sò bay, vò cháy ngòi rồi nổ hai phe: đều có mặt.
- **Chưa lên 8 vì hai cao trào còn nhạt**:
  1. **Hạ Thuồng Luồng** [16]: tại giây 36,4 trùm biến mất. Chỗ nó đứng chỉ có một chùm nổ khoảng 3 ô và một vòng tròn lan ra, tất cả trong khoảng 0,6 s.
     Không khựng khung, không thấy thân trùm vỡ ra, không có triện "TRỪ YÊU" đóng xuống. Ngay khung sau, thanh máu trùm tắt, máu người chơi
     nhảy 88 → 100, và bot đi bộ 6 s trong phòng trống tới cửa [13]. Trùm cuối chương mà chết như một con quái thường.
  2. **Vò dầu rái nổ** [11]: chùm nổ chỉ hiện **1 khung ở 5 fps** (khoảng 0,2 s) và nhỏ hơn vòng báo đỏ (chùm khoảng 2 ô, vòng bán kính khoảng 3 ô).
     Sau đó chỉ còn vài mảnh vụn nhỏ. Không có vết cháy sém trên sàn, không rung màn. Người chơi khó thấy "mình vừa làm nổ một thứ".

### 4.3. Đọc được: 7,5/10
- Tốt: đạn hồng và đạn chanh có vành mực, đọc rõ trên cát, trên nước, trên đá hang và ở 33%. Vòng son dưới chân khi trùm "lặn – trồi",
  quạt gạch son trước cú quật, vòng nổ vò dầu: tất cả đều rõ ở 100% và 33% [15].
- Lỗi C1 đã hết: người chơi luôn nằm trên trùm và có viền nghệ.
- Trừ:
  1. **Lá dừa và vách đá tiền cảnh che người chơi.** Trong [Q:kb_vo_dau_chay], Long Quân đứng sát vách trái lúc đang nhấp nháy bất tử, và tán lá dừa
     vẽ đè lên nửa người. Ở 33% gần như không tìm ra nhân vật. Ở phòng trùm, khi người chơi đứng trên mỏm đá sọc bên phải, nhân vật mực tối
     lẫn vào đá sọc mực ([14] giây 17–37).
  2. Băng tên trùm "THUỒNG LUỒNG" là một **hộp xám trong suốt** có chữ vàng [06]. Nó vừa trái luật in, vừa đè lên hồ đúng lúc trùm xuất hiện.
  3. Chữ "Lại gần để dâng hương" là chữ trắng viền đen in thẳng lên tranh trống đồng, khó đọc [08] ảnh 2.

### 4.4. Công bằng khi chết: 8/10
- Lượt tôi chết [14][15]: trước mỗi cú trồi có vòng son dưới chân, trước cú quật có quạt gạch son. Tôi chết vì đứng yên, và đó là lỗi của tôi.
- Màn THUA nói đúng nguyên nhân: "Bị hạ bởi: Thuồng Luồng (lặn – trồi)". Mẹo cụ thể: "Bóng đen đuổi theo rồi dừng dưới vòng đỏ — chạy khỏi vòng,
  rồi né vòng đạn tỏa qua khe hở". Màn THUA giữ đúng phòng trùm làm nền. Có vết son loang ở góc khi cận chết, đúng luật in.
- Bảng Hồi sinh rõ ràng: "Đang có 0 Ngọc — cần 30".
- Chưa lên 9: lúc trùm trồi lên trên cát ngay cạnh mỏm đá, thân nó che một phần vòng son báo trước ([12] giây 4–5). Ngoài ra, chưa có
  lựa chọn hồi sinh bằng quảng cáo như 07 §11 mô tả.

---

## 5. Lỗi thường

| # | Lỗi | Dẫn chứng | Luồng |
|---|---|---|---|
| T1 | **Hạ Thuồng Luồng không có cao trào**: trùm biến mất trong 0,6 s với một chùm nổ khoảng 3 ô, không khựng khung, không có triện | [16] | **F** (`scripts/view/`): khựng 0,2 s, thân trùm vỡ thành từng đốt mực văng ra và chìm xuống hồ, rồi đóng triện son "TRỪ YÊU" lớn giữa hồ và giữ 1,2 s trước khi hiện bảng. **D**: hình các đốt vỡ và vết mực loang |
| T2 | Trùm ở 33% chỉ chiếm khoảng 8–10% màn, kém xa `mockup_trum` (khoảng 35%). Quanh hồ toàn cát trống | [03] | **D** (trùm ×1,3–1,5, đầu to hơn) + **B** (vùng va chạm theo hình mới) + **G** (đạo cụ quanh hồ: xác thuyền, cọc gãy, xương cá to) |
| T3 | Màn "QUA PHÒNG 10" có nền là một phòng khác (vò, đá, cửa trên). Máu nhảy 88 → 100 trước khi bảng hiện, và log ghi `phong=11` | [13], [04] ảnh cuối | **A** (hết lát cắt M1 thì không dựng phòng 11) + **F** (giữ phòng trùm làm nền bảng, như màn THUA đã làm) |
| T4 | Vò dầu nổ quá nhỏ và quá ngắn: 1 khung, nhỏ hơn vòng báo | [11] | **D** (chùm nổ 3–4 khung, phủ hết vòng báo, có vết cháy sém mực trên sàn giữ 3–5 s) + **F** (rung màn 2 px, 0,15 s) |
| T5 | Lá dừa và vách tiền cảnh che người chơi; người chơi lẫn vào đá sọc | [Q:kb_vo_dau_chay], [14] | **F**: khi người chơi ở dưới lớp tiền cảnh thì làm mờ lớp đó xuống khoảng 40%, hoặc luôn vẽ người chơi trên tiền cảnh. **D**: thêm một vệt giấy sáng dưới chân Long Quân (đế giấy) để nhân vật tách khỏi đá mực |
| T6 | Băng tên trùm là hộp xám trong suốt. Chữ "Lại gần để dâng hương" đè lên tranh. Miếu không mở khi nhả ngón trên đĩa bàn thờ (Q §4 số 7) | [06], [08] | **F**: băng tên trùm làm thành dải giấy có mép xé và triện son, như băng HÓA RỒNG; chữ gợi ý in trên một mẩu giấy dưới đĩa. **A/F**: mở Miếu khi người chơi đứng yên trong đĩa |

## 6. Lỗi nhỏ

1. Cột sáng hang phòng 9 vẫn là băng trong suốt. Nên in thành dải giấy sáng mép sần, có nét gạch thưa (**D**) [02].
2. Vệt tối mờ trong biển ở phòng 1–3 và dải xám dưới bọt bờ vẫn là alpha phẳng. Nên in thành nét gạch hoặc chấm mực (**D**) [11].
3. Đá phòng 7 màu hồng đất, gần màu hồng chỉ dành cho đạn địch. Nên đổi sang đất nung tối hoặc son trầm (**D**, nếu đá do sơ đồ chọn thì **G**) [09].
4. Chân tranh trống đồng giống hệt nhau trên mọi màn và chiếm khoảng 13% màn mà không mang thông tin. Có thể đổi hoa văn theo chương, hoặc in nhỏ
   biểu tượng kỹ năng đang có lên đó (**F** + **D**).
5. Bảng Hồi sinh chưa có nút quảng cáo giả lập như 07 §11 (**F**, phối hợp **M**) [15].
6. Thuồng Luồng "lặn – trồi" lên cả **trên cát** cạnh mỏm đá, ngoài hồ. Yêu nước mà trồi từ cát thì hơi lạ. Nên để lúc trồi trên cát có vũng nước
   tạm hoặc cát sụt in mực (**D** hình, **B** nếu muốn giới hạn chỗ trồi) [12].
7. `MUC_LUC.md` của Q ghi `hh_p03.jpg` là "Phòng 3", nhưng HUD trong ảnh ghi "Phòng 2/10" (**Q**).

---

## 7. Đề xuất (theo thứ tự ưu tiên)

1. **F + D, cao: cao trào hạ trùm (T1).** Đây là khoảnh khắc người chơi nhớ nhất của chương 1, và cũng là ảnh store số 2 sau Hóa Rồng.
2. **A + F, cao: nền màn Kết quả (T3).** Chủ dự án sẽ thấy lỗi này ở cuối mọi lượt thắng.
3. **D + B + G, vừa: trùm to hơn và phòng trùm có đạo cụ (T2).** Mục tiêu khi so ảnh 33% với `mockup_trum`: trùm chiếm ít nhất 1/4 màn.
4. **D + F, vừa: vò dầu nổ cho đáng (T4), tiền cảnh không che người chơi (T5), băng tên trùm in giấy (T6).**
5. **D, thấp: dọn các lớp alpha còn sót** (cột sáng, vệt tối trong biển) và màu đá phòng 7.

---

## 8. File của lượt này

- Kịch bản chạm (mới): `bao-cao/choi-thu/gdmt_l3_chet.txt`: Hóa Rồng ở Thuồng Luồng rồi đứng yên tới chết, không bất tử. Chạy bằng
  `tools/pixel3.sh chay --kich-ban=<đường dẫn tuyệt đối> --seed=5 --phong=10 --long-khi=95`.
- Ảnh: `bao-cao/anh-2026-10-19-m1-choi-thu-gdmt-lan3/`
  - `01_so_tran_p1_p4.jpg`, `02_so_tran_p6_p9.jpg`: `mockup_tran` so với phòng 1–9, ở khoảng 33%
  - `03_so_trum.jpg`: `mockup_trum` so với Thuồng Luồng và Hóa Rồng ở trùm
  - `04_so_the.jpg`: `mockup_the` so với Chọn kỹ năng, Đổi thẻ, Miếu, QUA PHÒNG 10
  - `05_hoa_rong_phong4.jpg`, `06_hoa_rong_trum.jpg`: Hóa Rồng ở 100%
  - `07_vo_dau.jpg`: vò dầu cháy và nổ (hai phe)
  - `08_mieu_ket_qua.jpg`: Miếu (trống đồng thờ), lỗi nhả ngón, Thần khí, Kết quả
  - `09_phong_tb.jpg`: phòng 2 (lưới cọc), 7 (đá hồng), 6, 9 của bot trung bình
  - `10_hoa_rong_tb_a_65s8_moi_0s2.jpg`: Hóa Rồng mỗi 0,2 s (băng chữ 0,8 s)
  - `11_vo_dau_tay_129s_moi_0s2.jpg`: vò dầu nổ mỗi 0,2 s (chùm nổ 1 khung)
  - `12_trum_hh_b_2s_moi_1s.jpg`: Thuồng Luồng mỗi 1 s, người chơi luôn nằm trên trùm
  - `13_ket_qua_hh_b_36s_moi_1s.jpg`: từ hạ trùm tới QUA PHÒNG 10 (nền sai phòng)
  - `14_chet_moi_1s.jpg`, `15_chet_100.jpg`: lượt tôi chết trên máy, Hồi sinh, THUA
  - `16_trum_chet_moi_0s2.jpg`: khoảnh khắc hạ trùm mỗi 0,2 s
- Video gốc của tôi (60 s, 53 MB) để ở scratchpad của phiên, không đưa vào repo.
