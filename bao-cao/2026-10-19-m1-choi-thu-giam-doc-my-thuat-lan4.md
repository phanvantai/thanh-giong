# Chơi thử M1: giám đốc mỹ thuật, lượt 4 (20/10/2026 01:00, chấm trên hình Pixel 3 thật)

Bản: `8ec5b88` cộng cây làm việc, **APK debug build lúc 00:27** (luồng Q, `2026-10-19-m1-pixel3-lan4.md`). Máy: Pixel 3 `89NX0C3U2`, 1080 × 2160.
Tôi chấm độc lập, không đọc code và không sửa code.

## 0. Trả lời chủ dự án: "sao tao vẫn thấy chạy game trên máy mac??"

**Lượt này tôi không chạy Godot trên Mac, kể cả bản headless.** Tôi không mở editor, không dùng `--always-on-top` hay `--write-movie`.
Tôi cũng **không giữ Pixel 3**, vì ảnh và video gốc của Q (61 JPG cùng các video 250–260 s) đã đủ để chấm. Trên Mac tôi chỉ làm ba việc:
xem ảnh, trích khung từ video Pixel 3 của Q bằng `ffmpeg`, và ghép ảnh bằng Pillow.

Tôi chạy `ps` lúc **01:02**. Trên Mac có những tiến trình Godot sau:

| PID | Mở lúc | Là gì | Có cửa sổ? |
|---|---|---|---|
| **70620** | 19/10 **19:49** | `/Users/november/Developer/mistmarch/build/Mistmarch.app`, tức **game Mistmarch, một dự án khác** | **Có. Đây là cửa sổ anh đang thấy** |
| 18790 / 18791 | 19/10 21:40 | Lạc Long Quân `--headless -s res://tools/mo_phong.gd -- --lan=1 --phut=0.5 --seed=3 --kiem-phat-lai`, đã treo hơn **3 giờ 20 phút** | Không |

`project.godot` của Lạc Long Quân đã ép driver `headless` trên macOS, nên game này không bật được cửa sổ trên Mac.
Tôi không tắt Mistmarch, vì app đó không thuộc dự án này. Muốn tắt: Cmd+Q trên cửa sổ đó, hoặc chạy `kill 70620`.
Tiến trình 18791 không có cửa sổ nhưng vẫn ăn CPU. Việc này thuộc **C** (chủ của `mo_phong.gd`): kiểm vì sao lượt 0,5 phút bị treo, rồi `kill 18791`.

---

```
Đã tay: 8,5/10      Đọc được: 8/10      Công bằng khi chết: 8/10      Đẹp/cá tính: 9/10
Nhịp phòng: bot hoàn hảo qua 10 phòng trong 3:32 (khoảng 21 s mỗi phòng), bot trung bình trong 4:02. Hai bot đều hạ Thuồng Luồng
Lỗi chặn (phiếu 07 §9.7): 0      Lỗi thường: 5      Lỗi nhỏ: 7
Kết luận: ĐẠT theo phiếu docs/07 §9.7 (ba mục ≥ 7, 0 lỗi chặn).
           Về mỹ thuật: ở ảnh 100%, mọi cảnh bằng hoặc hơn mockup. Hóa Rồng nay gần như trùng bố cục mockup_trum.
           Hạ trùm đã có cao trào (khựng, nổ, đóng triện TRỪ YÊU). Thuồng Luồng vẫn nhỏ hơn mockup khi xem ở 33%.
           Ngoài phiếu: Q ghi perf_pass trên máy thật là CHẶN (p99 32,9 ms, bộ nhớ 432 MB). Đó là chỉ tiêu M5, không tính vào phiếu này,
           nhưng một phần nằm ở chi phí của lớp hình (xem T5).
```

---

## 1. Đã xem những gì

| # | Nguồn | Thấy gì |
|---|---|---|
| 1 | Ảnh của Q `anh-2026-10-19-pixel3-lan4/` (gọi tắt **[Q:tên]**) | 10 phòng của hai bot, Miếu, Thuồng Luồng, chọn thẻ / đổi thẻ, vò dầu nổ cả hai phe, Hóa Rồng bằng chạm đúp tay |
| 2 | **Video gốc Pixel 3 của Q**, tôi tự trích khung | `hh_b.mp4` 26–40 s mỗi 0,4 s, từ trùm tới màn Kết quả [10]; `hh_b.mp4` 31,6–33,6 s mỗi 0,2 s, khoảnh khắc hạ trùm [11]; `tay5_vo_dau.mp4` 14,2–17,4 s mỗi 0,2 s, vò dầu nổ [12]; `kb4_vo_dau.mp4` cả video mỗi 0,5 s [13] |
| 3 | Ghép ảnh cao 640 px trên 2160 px gốc (khoảng 30%), đặt cạnh mockup | [01][02] trận thường, [03] trùm, [04] thẻ, Miếu và Kết quả |
| 4 | Ảnh 100% | [05] băng HÓA RỒNG, [06] trùm, [07] vò dầu, [08][09] |

Lượt này tôi không tự chơi trên máy, nên không có lượt chết của chính tôi. Mục Công bằng dựa trên lượt chết ở lượt 3 và trên cú nổ vò dầu
trúng phe mình [Q:kb_vo_dau_minh_chay], [Q:kb_vo_dau_minh_sau_no]. Tôi cũng không nghe được âm, nên chủ dự án cần nghe thử trên máy (**E**).

---

## 2. Lỗi lượt 3: đã sửa chưa

| Lỗi lượt 3 | Bây giờ | Dẫn chứng |
|---|---|---|
| **T1**: hạ Thuồng Luồng không có cao trào | **Đã sửa.** Ở 31,8 s trùm gục. Ở 32,0 s cả màn chớp giấy sáng và nổ son–nghệ ngay ở đầu trùm. Ở 32,2 s có hai vòng sóng mực lan ra, thân trùm tối dần và chìm xuống hồ. Từ 32,4 s triện son **"TRỪ YÊU"** đóng xuống và đứng khoảng **1,4 s**. Ở 33,6 s hiện bảng QUA PHÒNG 10, số Vỏ sò đếm lên 26 → 182 | [11], [10] |
| **T2**: trùm ở 33% chỉ chiếm 8–10% màn | **Sửa một phần.** Đầu trùm nay khoảng 4 ô, có mào son to, và thân dài nửa hồ. Ở 33% trùm chiếm khoảng **14–16%** màn. Mockup là khoảng 35%. Quanh hồ đã có lưới, cọc, xương, đá sọc, nhưng nửa dưới phòng vẫn là cát trống | [03], [Q:kb_hoa_rong_giua] |
| **T3**: màn QUA PHÒNG 10 có nền phòng khác | **Đã sửa.** Nền là phòng trùm, phủ tối. Không thấy máu nhảy trước khi bảng hiện | [10], [04] ảnh cuối |
| **T4**: vò dầu nổ 1 khung, nhỏ hơn vòng báo | **Đã sửa.** Chùm nổ sao son đứng **3 khung ở 5 fps** (khoảng 0,6 s) và phủ hết vòng báo. Sau đó còn khói mực, rồi một **vết cháy sém mực trên sàn ít nhất 2,4 s**. Đúng chất in | [12], [07] |
| **T5**: lá dừa và vách tiền cảnh che người chơi | **Sửa phần lớn.** Long Quân nay được vẽ trên lớp lá dừa [07] ảnh 2. Còn một chỗ: khi đứng trên tán lá dừa hay vách đá mực, nhân vật áo chàm mực lẫn vào nền tối (xem T3 mới) | [12] mọi khung, [07] |
| **T6**: băng tên trùm là hộp xám trong suốt | **Đã sửa.** Băng "THUỒNG LUỒNG" nay là dải giấy dó có mép xé, chữ mực to, triện son ở góc. Thanh máu trùm là dải giấy ở đỉnh màn | [03] ảnh 2 |
| T6 (tiếp): Miếu không mở khi nhả ngón | **Đã sửa** (Q đã kiểm). Có vòng chấm dâng hương nét đứt trên lối đá lát | [05] ảnh 4 |
| Nhỏ 1: cột sáng hang phòng 9 là băng trong suốt | **Chưa sửa** | [02] ảnh cuối, [09] ảnh 2 |
| Nhỏ 2: vệt tối mờ trong biển | **Chưa sửa.** Vẫn có những mảng tối dọc dạng alpha phẳng trong biển ở phòng 1–3 | [07] góc trên phải, [01] ảnh 4 |
| Nhỏ 3: đá phòng 7 màu hồng đất | **Chưa sửa** (ở seed 2). Lượt này đạn địch phòng 7 là đạn chanh, nên chưa lẫn. Nhưng cứ đạn hồng bay qua đá này là sẽ lẫn | [09] ảnh 1 |
| Nhỏ 4: chân tranh giống nhau ở mọi màn | Chưa đổi. Trong lúc Hóa Rồng, băng chữ phủ lên chân tranh, nên chân tranh nay có việc làm | [05] |
| Nhỏ 5: Hồi sinh chưa có nút quảng cáo giả lập | Không kiểm được lượt này (không có lượt chết) | — |
| Nhỏ 6: Thuồng Luồng trồi trên cát | Không thấy lượt này: trong mọi khung đã xem, trùm ở trong hồ hoặc ở mép hồ | [10] |
| Nhỏ 7: `MUC_LUC.md` ghi nhầm số phòng | **Vẫn còn ở ảnh khác**: `hh_p04_ho_nuoc.jpg` có HUD "Phòng 3/10" và cùng bố cục với `hh_p03.jpg`, nên đó không phải phòng 4 | [01] ảnh 4 và 5 |

---

## 3. Lỗi chặn

Không có lỗi chặn theo phiếu 07 §9.7.

Ngoài phiếu: Q xếp **perf_pass trên máy thật** vào loại chặn (p99 SurfaceFlinger 32,93 ms so với ngưỡng 20 ms, phòng 8 tụt còn 48–54 fps, cảnh xấu nhất ≈ 37 fps,
PSS 432 MB so với ngân sách 250 MB, draw call 87 ở Miếu). Theo docs/07 §10, đo trên máy thật là việc của M5. Tôi ghi lại ở đây vì có hai lý do.
Thứ nhất, người chơi **thấy** được hiện tượng này: khựng 145 ms khi vào phòng trùm, và phòng 8 giật nhẹ.
Thứ hai, một phần chi phí đến từ các lớp hình HD mới (xem T5).

---

## 4. Chấm điểm

### 4.1. Đẹp/cá tính: 9/10 (so với mockup và luật bản sắc docs/06 §0)

**Ảnh 100%: bằng hoặc hơn mockup ở mọi cảnh.**
- **Hóa Rồng** [05]: rồng chàm đầu nghệ có bờm sóng trắng lượn chéo lên. Băng giấy dưới đáy ghi "HÓA RỒNG" chữ mực to, có dòng phụ son
  ("cuộn sóng Biển Đông" / "quật Thuồng Luồng giữa sóng") và triện TRỪ YÊU ở góc phải. Bố cục gần như trùng `mockup_trum`. Đây đã là ảnh dùng được cho store.
- **Thuồng Luồng** [06]: thân đốt đen có vảy khắc, mào và vây son, mắt tròn đồng tâm, răng trắng. Nó đọc ngay là yêu nước, và có cá tính hơn Ngư Tinh trong mockup.
- **Hạ trùm** [11]: chớp giấy, vòng sóng mực, xác chìm thành bóng mực rồi đóng triện. Mọi bước đều "in được bằng ván khắc gỗ". Không có gradient hay glow.
- **Vò dầu** [07][12]: vòng báo nổ là nét gạch son. Chùm nổ là sao son cánh nhọn có khói mực, và vết sém là mảng mực loang. Đúng luật bản sắc.
- **Nhân vật ×1,6**: Long Quân, Tôm Binh, Cua Đá, Ốc Mượn Hồn, Cá Kiếm nay đã ngang cỡ mockup. Ở 33% vẫn nhận ra từng loài [01][02].
- **Màn thẻ** [04]: bám `mockup_the` rất sát (viền đứt, khung QUÝ chàm, huy hiệu tròn theo hành, tia sáng in sau bảng). Màn Miếu dùng trống đồng thờ làm phông, đẹp.

**Ảnh 33%: phòng thường và Hóa Rồng ngang mockup. Cảnh trùm chưa ngang.**
- Mỗi phòng có hình dạng riêng và một điểm nhấn lớn: mỏ neo, xác thuyền chéo, lưới căng cọc, lối đá giữa hai hồ, cọc đáy chữ V, hang nhũ, đảo hình bầu
  của Miếu, hồ chữ S của trùm. Chủ dự án không thể gọi bản này là "nhạt" nữa.
- **Trừ 1 điểm** vì ba chuyện:
  1. Thuồng Luồng vẫn chỉ chiếm khoảng 15% màn ở 33%, so với khoảng 35% trong mockup. Nửa dưới phòng trùm vẫn là cát trống.
  2. Mật độ trận thấp hơn mockup: mockup có 7 quái, khoảng 15 viên đạn, số 142 / 38 / 21 và tia lửa cùng lúc. Ảnh thật thường chỉ có 3–5 quái, ít đạn, và nhiều mảng cát trống.
  3. Vẫn còn ba lớp alpha phẳng trái luật in: cột sáng hang, vệt tối trong biển, và toast "Thần khí: …" là hộp nâu đen chữ vàng [09] ảnh 4 (nó nên là băng giấy như băng tên trùm).
  Thêm vào đó, **màn đen trơn 6–7 s lúc mở app** [13]. Đó là ấn tượng đầu tiên của người chơi, mà lại không có gì để xem.

### 4.2. Đã tay: 8,5/10
- Mọi phản hồi của 02 §12 đều có mặt: chớp trắng khi trúng, số nổi, số chí mạng khung son, "Né!" [08] ảnh 3, vỏ sò bay, vò cháy ngòi rồi nổ cả hai phe.
- Hai cao trào của mức 10 nay đều có: **Hóa Rồng** (băng chữ, rồng lượn, số gộp 19 → 33) và **hạ trùm** (khựng, nổ, đóng triện, Vỏ sò đếm lên).
- Vò dầu nổ đủ to và đủ lâu để người chơi thấy "mình vừa làm nổ một thứ" [12].
- **Chưa lên 9** vì hai lý do:
  1. Trên máy thật có khựng thấy được: vào phòng trùm khựng 145,8 ms, phòng 8 lúc đông quái tụt 48–54 fps trong 9 s (Q §4 số 2 và 4).
     Cảm giác đánh mượt ở mọi chỗ khác, nên hai chỗ này càng lộ.
  2. Lúc trùm sắp chết, bot đứng sát chạm thân, đầu trùm và Long Quân chồng lên nhau trong khoảng 1,5 s [10] 30,4–31,8 s. Khung đó rối,
     vì mào son, răng trắng, viền nghệ của nhân vật và số nổi dồn vào một chỗ chừng 3 ô.

### 4.3. Đọc được: 8/10
- Tốt: đạn hồng và đạn chanh có vành mực, đọc rõ trên cát, trên nước và trên đá hang ở 33%. Vòng báo vò dầu, vòng chấm Miếu, và băng tên trùm đều rõ.
  Người chơi luôn được vẽ trên trùm và trên lá dừa.
- Trừ:
  1. **Long Quân lẫn vào tiền cảnh tối.** Khi đứng ở góc dưới trái phòng 3 (trên tán lá dừa và vách mực), nhân vật áo chàm mực gần như mất hút ở 33% [12] mọi khung.
     Đế giấy sáng dưới chân nhỏ, và bị lá che.
  2. Ở cảnh trùm sắp chết [10] 30,4–31,8 s, số sát thương nổi và đạn chanh nằm đè lên đầu trùm và đầu nhân vật, nên khó thấy đạn trùm trong khoảng 3 ô đó.
  3. Đá phòng 7 màu hồng đất (xem mục 2) là rủi ro lẫn với đạn hồng.

### 4.4. Công bằng khi chết: 8/10
- Vò dầu nổ trúng phe mình: vòng gạch son hiện quanh Long Quân khoảng 5 s trước khi nổ (ngòi cháy từ 15,5 s tới 21 s trong [13]),
  rồi nổ −14 máu [Q:kb_vo_dau_minh_sau_no]. Người chơi đã được báo đủ lâu. Công bằng.
- Bot hoàn hảo (không bất tử) qua chương chỉ mất 6 máu. Đòn trùm đều có báo trước, và đã kiểm ở lượt 3 (vòng son trước cú trồi, quạt gạch trước cú quật).
- Chưa lên 9: lượt này không có lượt chết thật để kiểm lại màn THUA. Bảng Hồi sinh vẫn chưa có lựa chọn quảng cáo giả lập (07 §11).

---

## 5. Lỗi thường

| # | Lỗi | Dẫn chứng | Luồng |
|---|---|---|---|
| T1 | **Thuồng Luồng ở 33% vẫn nhỏ hơn mockup** (khoảng 15% so với 35%). Nửa dưới phòng trùm là cát trống | [03] | **D**: trùm ×1,3 thêm, đầu to hơn, cho thân cuộn nhô khỏi mép hồ. **B**: vùng va chạm theo hình mới. **G**: đạo cụ ở nửa dưới phòng trùm (xác thuyền gãy, cọc đáy đổ, xương cá lớn) để phòng không còn một mảng cát |
| T2 | **Màn đen trơn 6–7 s lúc mở app** trên máy nóng | [13] 0–7 s | **F**: hiện ngay một khung giấy dó có triện "Lạc Long Quân" và chữ "đang in…" (ảnh tĩnh nạp trước mọi thứ, splash Android dùng cùng ảnh). **A/F**: đo vì sao lâu (Q §4 số 7) |
| T3 | **Long Quân lẫn vào tiền cảnh mực** (lá dừa, vách đá sọc) | [12], [07] ảnh 1 | **F**: khi người chơi đè lên lớp tiền cảnh thì làm lớp đó nhạt còn khoảng 40%. **D**: đế giấy dưới chân to hơn (khoảng 1,2 ô) và viền giấy sáng 1 px quanh Long Quân, chỉ bật khi nền dưới chân tối |
| T4 | **Khung trùm chồng người chơi rất rối** khi đánh sát | [10] 30,4–31,8 s | **F**: khi trùm và người chơi chồng nhau, đẩy số nổi lệch lên trên, ra khỏi đầu trùm, và giảm cỡ số thường. **B**: thêm vùng đẩy lùi nhẹ khi Thuồng Luồng trồi sát người chơi |
| T5 | **Chi phí lớp hình trên máy thật** (Q chặn perf_pass: p99 32,9 ms, PSS 432 MB, draw call 87 ở Miếu, phòng 8 tụt fps) | Q §2, §4 | **D**: nén VRAM (ETC2/ASTC) cho `nen_phong/*`, tờ trùm, tờ quái. Gộp lớp "đế giấy" và lớp lỗ nhạt lá dừa vào nền phòng. **F**: gom lô hạt, đạn, số nổi. Nạp trước tờ trùm khi có `door_opened.next_boss`. Đừng bỏ chi tiết hình để lấy perf: hãy nướng chúng vào nền |

## 6. Lỗi nhỏ

1. Cột sáng hang phòng 9 vẫn là băng trong suốt. Nên in thành dải giấy sáng mép sần, có gạch thưa (**D**) [02] ảnh cuối.
2. Vệt tối mờ trong biển ở phòng 1–3 vẫn là alpha phẳng. Nên in thành nét gạch hoặc chấm mực (**D**) [07].
3. Toast "Thần khí: Vảy Rồng Mẹ / Trống Đồng" là hộp nâu đen chữ vàng. Nên làm thành băng giấy mép xé như băng tên trùm (**F**) [09] ảnh 4.
4. Đá phòng 7 màu hồng đất, gần màu hồng chỉ dành cho đạn địch. Đổi sang đất nung tối hoặc xám đá (**D**; nếu màu do sơ đồ phòng chọn thì **G**) [09] ảnh 1.
5. Triện "TRỪ YÊU" lúc hạ trùm hơi nhỏ (khoảng 2,5 ô) và đóng ngay trên đầu Long Quân. Nên to gấp đôi và đóng giữa hồ, rồi rung màn 2 px khi triện chạm giấy (**F**) [11].
6. `MUC_LUC.md` lượt 4: `hh_p04_ho_nuoc.jpg` thật ra là phòng 3, vì HUD ghi "Phòng 3/10" (**Q**) [01].
7. Mật độ trận ở 33% thấp hơn mockup. Đây là chuyện nhịp chơi hơn là chuyện hình, nên chỉ ghi để **C/G** cân nhắc thêm 1–2 quái hoặc bầy Tôm Binh ở phòng 6–9 [01][02].

---

## 7. Đề xuất (theo thứ tự ưu tiên)

1. **D + F, cao: làm perf trên máy thật mà không hy sinh hình (T5).** Nướng các lớp tĩnh vào nền, nén VRAM, gom lô. Đây là việc duy nhất Q đang chặn.
2. **F, cao: màn mở app (T2).** Ấn tượng đầu tiên hiện là 6–7 s màn đen. Một tờ giấy dó có triện là đủ, và gần như không tốn gì.
3. **D + B + G, vừa: Thuồng Luồng to hơn và phòng trùm kín hơn (T1).** Mục tiêu khi so ảnh 33% với `mockup_trum`: trùm chiếm ít nhất 1/4 màn.
4. **F + D, vừa: người chơi không lẫn vào tiền cảnh (T3), khung đánh sát trùm bớt rối (T4).**
5. **D + F, thấp: dọn ba lớp alpha còn sót** (cột sáng, vệt biển, toast Thần khí), màu đá phòng 7, và triện TRỪ YÊU to hơn.

---

## 8. File của lượt này

Ảnh dẫn chứng: `bao-cao/anh-2026-10-19-m1-choi-thu-gdmt-lan4/`. Mọi ảnh đều lấy từ ảnh hoặc video Pixel 3 của Q, không ảnh nào lấy từ Mac.
- `01_so_tran_p1_p4.jpg`, `02_so_tran_p6_p9.jpg`: `mockup_tran` so với phòng 1–9, ở khoảng 30%
- `03_so_trum.jpg`: `mockup_trum` so với băng tên trùm, Thuồng Luồng, và khung lúc trùm gục
- `04_so_the_mieu_ket_qua.jpg`: `mockup_the` so với Chọn kỹ năng (trước và sau khi đổi), Miếu, QUA PHÒNG 10
- `05_hoa_rong_bang.jpg`: băng HÓA RỒNG ở phòng 6, phòng 4, ở trùm, và vòng dâng hương ở Miếu
- `06_trum_100.jpg`, `07_vo_dau_100.jpg`: trùm và vò dầu ở 100%
- `08_hoa_rong_trum_mieu.jpg`, `09_phong_7_9_mieu_the.jpg`: Hóa Rồng, "Né!", Miếu, đá phòng 7, hang phòng 9, toast Thần khí
- `10_ha_trum_toi_ket_qua_moi_0s4.jpg`: `hh_b.mp4` 26–40 s mỗi 0,4 s
- `11_ha_trum_moi_0s2.jpg`: khoảnh khắc hạ trùm, 31,6–33,6 s mỗi 0,2 s
- `12_vo_dau_no_moi_0s2.jpg`: `tay5_vo_dau.mp4` 14,2–17,4 s mỗi 0,2 s
- `13_man_den_khoi_dong_moi_0s5.jpg`: `kb4_vo_dau.mp4` cả video mỗi 0,5 s (màn đen khởi động, ngòi vò cháy khoảng 5 s)

Lượt này không có kịch bản chạm mới, vì tôi không giữ Pixel 3.
