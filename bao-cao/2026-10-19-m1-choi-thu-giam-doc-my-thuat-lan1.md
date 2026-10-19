# Chơi thử M1: giám đốc mỹ thuật, lượt 1 (19/10/2026, bản chơi lại trên Pixel 3)

Bản: `8ec5b88` cộng các thay đổi chưa commit trong worktree `lac-long-quan`, APK debug build lúc 16:54. Sau 16:54 chỉ có chú thích và
kịch bản đổi, mã không đổi. Máy: **Pixel 3 thật** (89NX0C3U2, 1080 × 2160, Android 12) qua `tools/pixel3.sh`. Tôi giữ máy với tên `gdmt`
và đã trả máy.
**Không mở cửa sổ Godot nào trên Mac.** Trên Mac tôi chỉ chạy `--headless` (test và export APK). Lúc kết thúc, tôi đã kiểm `ps`: 0 tiến trình Godot có cửa sổ.

Người chấm: giám đốc mỹ thuật, tác giả hướng Khắc gỗ & Mực. Tôi chấm độc lập, không đọc code và không sửa code.
Tôi so với mockup ở `bao-cao/phong-cach/khac-go-muc/` và luật bản sắc ở docs/06 §0.1.

> Bản trước của file này (15:15) chấm trên **cửa sổ Mac**, với nền pixel cũ. Bản đó **đã bị thay** bằng bản này, vì hai lý do:
> chủ dự án không cho chạy game trên Mac nữa, và nền HD nướng mới đã vào game. Ảnh cũ vẫn ở `anh-2026-10-19-m1-choi-thu-gdmt/` để
> so trước và sau. Không dùng ảnh cũ làm dẫn chứng.

Ảnh dẫn chứng nằm ở `bao-cao/anh-2026-10-19-m1-choi-thu-gdmt-pixel3/`. Phần dưới gọi ảnh bằng số đầu tên file, ví dụ [01].

```
Đã tay: 7/10      Đọc được: 6/10      Công bằng khi chết: 7/10      Đẹp/cá tính: 7/10
Nhịp phòng: bot giỏi qua 10 phòng trong 3:39, hạ 50 quái (≈ 15–25 s/phòng); Thuồng Luồng ≈ 25 s với bot giỏi
Độ khó cảm nhận: đứng yên ở phòng 2 thì mất 64 máu trong 12 s nhưng vẫn sống, vì tự đánh dọn được phòng;
                 trận Thuồng Luồng không bất tử, né trái phải thô, còn 60/100 sau ≈ 50 s
Lỗi chặn: 3 (mục 3)      Lỗi thường: 8      Lỗi nhỏ: 6
Kết luận: CHƯA ĐẠT. Mục Đọc được vẫn dưới 7 và còn 3 lỗi chặn. Riêng mỹ thuật thì đã lên hẳn một bậc so với bản 15:15.
```

---

## 1. Đã chơi những gì (tất cả trên Pixel 3)

| # | Cách chơi | Lệnh `tools/pixel3.sh …` | Kết quả |
|---|---|---|---|
| 1 | Bot `gioi`, tốc 1, `screenrecord` 2 × 178 s, trích khung mỗi 6 s và từng khung | `chay --tu-dong=gioi --seed=11 --dem-an-toan=24` | **QUA PHÒNG 10** trong 3:39, hạ 50 quái, Miếu ở phòng 5, hạ Thuồng Luồng [03][23]. App không tự thoát sau màn Kết quả |
| 2 | Kịch bản chạm `bao-cao/choi-thu/gdmt_phong1_2.txt`, không bất tử | `chay --kich-ban=<file> --seed=5`, `quay 90` | Phòng 1 (c1_01): né, đứng đánh, chọn Sóng Chậm, đi cửa. Phòng 2 (c1_08, lưới): né, chọn Hỏa Thiêu, máu 100 → 46, sang phòng 3 [06][07] |
| 3 | Kịch bản mới `gdmt_chet.txt`: đứng yên ở phòng 2 tới chết | `chay --kich-ban=<file> --seed=5 --phong=2`, `quay 70` | Máu 84 → 60 → 36 trong 12 s, rồi tự đánh dọn xong phòng, **không chết**. Lần chạy này phát hiện lỗi C1 (nhân vật mất hình) [08][09] |
| 4 | `gdmt_hoa_rong.txt`, không bất tử | `--seed=5 --phong=10 --long-khi=95` | Long Khí 100, chạm đúp chuyển sang `dragon`, lái 2 s, máu vẫn 100. Lúc kết thúc có nổ nhũ vàng [12][13] |
| 5 | `gdmt_thuong_luong.txt`, không bất tử | `--seed=5 --phong=10 --long-khi=60`, `quay 75` | Có dải tên "THUỒNG LUỒNG", lặn và trồi, quạt báo trước, vòng đạn. Máu còn 60/100, Long Khí 91 [15] |
| 6 | `gdmt_mieu.txt` | `--seed=5 --bat-tu --phong=5` | Đi tới bàn thờ, chọn thẻ Thần khí Vảy Rồng Mẹ, máu 100 → 120/120 [19] |
| 7 | `res://tests/kich_ban/vo_dau.txt` | `--seed=5 --phong=3`, `quay 20` | Ngòi lửa, vòng son gạch chéo, rồi nổ vàng nghệ hạ 2 quái. Vò vỡ thành mảnh mực [16][17] |
| 8 | Cảnh trưng bày | `--canh=rong / can_chet / ket_qua / tinh_anh / bao_truoc / the` + `--anh` | [20][21][22] |

Headless trên Mac: `run_tests.gd` cho kết quả **354 test, 28.509 kiểm tra, 0 lỗi** (71 s).
Âm thanh tôi không chấm, vì âm lượng media của máy đang là 0 (giao-viec ghi lúc 17:15).

---

## 2. Chấm điểm

### 2.1. Đẹp/cá tính: 7/10 (so mockup và luật bản sắc)

**Đã đạt hoặc gần đạt mockup**
- **Ảnh 100%** [02]: Tôm Binh, đá (mặt trên để giấy có chấm, gạch chéo ở cạnh dưới), vò sành, rong và sao biển đều ngang `mockup_tran` về nét, màu và chất in. Lỗi nhỏ "đá gạch kín mặt" của bản 15:15 đã sửa.
- **Nền HD nướng có điểm nhấn kể chuyện** ở gần như mọi phòng:
  - phòng 1: mỏ neo xích trên ghềnh, xương cá [06]
  - phòng 2 và 3: thuyền bị cắn đôi, có hàng răng [03][18]
  - phòng 6: hồ ngọc trai có con trai há miệng [05]
  - phòng 8: bộ xương cá lớn và cầu đá giữa các vũng [04]
  - phòng 9: hang thạch nhũ có vệt sáng [04]
  - Miếu: hòn đảo hình bầu, có đường đá dẫn tới bàn thờ và hai cột lửa [19]
- **Bờ nước** [11]: có vạch bọt trắng, nét mực vỏ sò và băng cát ướt sắc mép kèm chấm. **Quầng mờ airbrush của bản cũ đã hết.** Xoáy hồ Thuồng Luồng nay là vòng mực đồng tâm. Lỗi chặn C2 cũ coi như đã sửa.
- **Màn chọn thẻ, Miếu, thẻ Thần có vành nhũ** bám sát `mockup_the`. Có bánh xe Ngũ hành góc dưới phải [06][19][21].
- **Màn Kết quả** có triện son và viền nét đứt. Có dòng "Bị hạ bởi: Tôm Binh (bắn)" kèm mẹo [22].
- **Cận chết** nay là vết son loang ở hai góc, đúng HUONG §7 [20].
- **Thuồng Luồng** là con lươn mực có vây son và răng giấy, đọc được ở 33% [14][15].

**Còn dưới mockup**
1. **Hóa Rồng vẫn là con cá** [12][13][20]. Rồng dài khoảng 4–5 ô và **thẳng đơ**, vây giống cá rô, không cong chữ S, không có 4 đốt như `mockup_trum` và `bang_nhan_vat`. Kích hoạt và lái không có khoảnh khắc nào: không băng chữ "HÓA RỒNG", không chậm khung, không in nhũ. Chỉ lúc kết thúc mới có một tia nhũ vàng. Đây là hình ảnh store số 1 và là cao trào của cảm giác đánh.
2. **Nước nông `,` là ô xanh nhạt bậc thang** [04][10]. Mép theo từng ô vuông, kể cả lỗ hổng một ô ở giữa vũng. Viền là bóng xám mờ, không có bọt hay nét mực như bờ hồ. Ở 33% nó trông như lớp phủ giao diện đặt lên nền nướng chứ không phải nước. Đây là thứ lạc chất nhất còn lại trên sân.
3. **Hồ Thuồng Luồng vẫn là chữ nhật bo góc** [14], và trùm chạy theo mép nên **thân gãy góc 90°**. Phòng trùm còn khoảng 60% là cát trống [15]. Mockup trùm cho trùm chiếm cả nửa trên khung.
4. **Vách hang và mép tường ngoài là bậc thang theo ô** [04][10]. Ở 33%, phòng 9 thành các khối mực hình thoi lặp lại [03]. Mảng tối của hang là lớp nhân mờ đục, nên đá lát trông bẩn. Mockup dùng vách chéo gạch tay hữu cơ.
5. **Dải thừa dưới hàng đá đáy** cao khoảng 60 px logic trên màn 2:1. Ở mọi phòng, dải này là cát sáng có đá và vũng, trông như đi được [03][06][07]. Máy 19,5:9 sẽ còn thừa nhiều hơn. Mockup cho cát chạy tới mép màn và đóng khung bằng lá dừa.
6. **Lưới (c1_08) là ô gạch chéo phẳng hình chữ nhật** [07]. Mockup có lưới căng trên cọc, có phao và võng xuống. Đá kê lưới cũng là một khối vuông lớn.
7. **Phòng 1, 10 và Miếu thiếu điểm nhấn lớn ở giữa khung.** Mỏ neo phòng 1 vẫn dính góc trên trái. Bàn thờ Miếu chỉ khoảng 3 ô [19], trong khi mockup đặt trống đồng thờ 8 ô làm trung tâm.

**Vi phạm luật bản sắc còn lại**
- **Viền đỏ gradient toàn màn khi trúng đòn** [18 trái]: một dải đỏ mờ chạy quanh 4 mép màn. Ảnh cận chết đã đúng luật, nhưng chớp khi trúng đòn thì chưa.
- **Cần điều khiển**: vòng nét đứt xám và núm xám bán trong suốt [14 dưới][16 ảnh đầu của 18]. Đã đỡ hơn đĩa cũ, nhưng vẫn là widget kỹ thuật số.
- Bóng mờ mềm của nước nông (mục 2).

### 2.2. Đã tay: 7/10
- Có đủ chớp trắng khi trúng, số nổi, "Né!", vệt son của Cá Kiếm, lao vàng có vệt, vỏ sò bay [04][07][09].
- **Vò dầu rái rất đã**: ngòi lửa → vòng son → nổ nghệ có mảnh vỡ, số 60, vò vỡ để lại mảnh mực [16][17]. Đây là khoảnh khắc đẹp nhất của bản này.
- Hạ Thuồng Luồng có tia nhũ, nhưng **Hóa Rồng chưa phải cao trào** (2.1.1). Vì vậy mục này chưa lên 8.

### 2.3. Đọc được: 6/10
- Tốt: đạn hồng và chanh có vành mực, đọc được trên cát, trên nước chàm và ở 33% [01]. Bốn kiểu báo trước gạch son đều rõ [21]. Tinh Anh có viền son và biểu tượng trạng thái [21].
- **Nhân vật biến mất hoàn toàn trong lúc bất tử sau khi trúng đòn** [08][09]. Ở khung 10 fps, có lúc 4–5 khung liền (≈ 0,4–0,5 s) chỉ còn vòng nghệ dưới chân và thanh máu. Hai trong ba ảnh chụp ngẫu nhiên lúc đang bị bắn không thấy Long Quân. Lỗi này vi phạm HUONG §6.4 ("tìm ra nhân vật trong 0,2 s") đúng vào lúc người chơi cần thấy mình nhất.
- Nước nông không cho biết nó làm chậm (2.1.2). Dải thừa dưới đáy trông như sân chơi (2.1.5).

### 2.4. Công bằng khi chết: 7/10
- Báo trước của trùm (quạt son, vòng lặn) và của Cá Kiếm (làn son) đều đủ sớm [15][21]. Tôi mất 40 máu ở trận trùm vì né thô, và đó là lỗi của tôi.
- Màn Kết quả nói đúng nguyên nhân, có mẹo cụ thể ("Đứng sau đá để chặn đạn") [22].
- Điểm trừ: lúc mất máu nhiều nhất thì nhân vật nhấp nháy mất hình (2.3). Kịch bản `cho_ket_qua` của tôi hết giờ ở 120 s vì tôi không chết, nên lần này tôi chưa xem lại bảng Hồi sinh trên máy.

---

## 3. Lỗi chặn

| # | Lỗi | Dẫn chứng | Luồng |
|---|---|---|---|
| C1 | **Long Quân mất hình hoàn toàn khi nhấp nháy bất tử** (ẩn sprite ≈ 0,4–0,5 s liền). Đổi sang nhấp nháy nửa trong suốt, hoặc chớp viền nghệ hoặc trắng; không bao giờ ẩn hẳn. Kiểm thêm trường hợp quái che (C3 cũ) | [08][09] | **F** (`scripts/view/`) |
| C2 | **Hóa Rồng không có cao trào, rồng giống cá**: thân thẳng khoảng 4–5 ô, không có 4 đốt cong chữ S, không băng chữ, không nhũ khi kích hoạt | [12][13][20] | **D** (hình rồng: đầu có sừng và râu, 4 đốt, thân 6–8 ô vẽ theo đường cong lướt) + **F** (chậm khung 0,15 s, băng chữ khắc "HÓA RỒNG" 0,6 s, nhũ ≤ 5% màn) |
| C3 | **Nước nông `,` lạc chất**: mép bậc thang theo ô, viền là bóng mờ, không bọt và không nét mực. Đây là chỗ trái luật bản sắc và tiêu chí "≥ mockup" rõ nhất còn lại trên sân | [04][10] | **D** (nướng nước nông vào nền như bờ hồ: bao hữu cơ, chàm nhạt, sóng chữ S, viền bọt) |

## 4. Lỗi thường

| # | Lỗi | Dẫn chứng | Luồng |
|---|---|---|---|
| T1 | Hồ Thuồng Luồng chữ nhật, thân trùm gãy góc 90°, phòng trùm 60% là cát trống | [14][15] | **G** (hồ hạt đậu hoặc chữ S) + **B** (đường bơi) + **F** (vẽ thân theo spline) |
| T2 | Vách hang và mép tường ngoài bậc thang theo ô. Mảng tối của hang đục | [04][10][03] | **D** (D2: làm mượt đường bao vách, gạch tay) |
| T3 | Dải thừa ≈ 60 px logic dưới hàng đá đáy trông như đi được | [03][06] | **F** (phủ mực, lá dừa hoặc vách tối cho vùng ngoài phòng) + **D** |
| T4 | Viền đỏ gradient toàn màn khi trúng đòn | [18] | **F** |
| T5 | Cần điều khiển: vòng xám và núm xám bán trong suốt. Đổi sang vòng mực mảnh và núm giấy viền mực | [14][18] | **F** (`joystick_view.gd`) |
| T6 | Lưới c1_08 là ô gạch phẳng. Cần cọc, phao, võng | [07] | **D** |
| T7 | Bàn thờ Miếu nhỏ khoảng 3 ô. Mỏ neo phòng 1 dính góc. Phòng 10 không có điểm nhấn giữa | [19][06][15] | **G** + **D** |
| T8 | Bot `--tu-dong` không thoát sau màn "QUA PHÒNG 10", nên `doi` của agent phải chờ hết giờ | [23] | **F** (`main.gd`) hoặc **C** |

## 5. Lỗi nhỏ

1. Rồng có vây kiểu cá rô. Theo `bang_nhan_vat`, vây lưng rồng nên là gai nghệ, đầu có sừng (**D**) [13].
2. Vệt sáng trong hang là băng bán trong suốt. Màu thì chấp nhận được, nhưng nên in thành băng giấy sáng có mép sần (**D**) [10].
3. Ốc Con vẫn khó thấy trên cát ở 33% (**D**).
4. Màn chọn thẻ ở phòng 1 khi gọi `--canh=the` không hiện thẻ Thần hay Song Kỹ như chú thích của cảnh. Cần kiểm lại cảnh trưng bày (**F**) [21].
5. Lệnh `anh` trên máy giữ khung khoảng 2–3 s, nên trong bản quay viền đỏ trúng đòn đứng lâu bất thường. Đây là công cụ chụp, không phải game, nhưng **Q** nên ghi vào PIXEL3.md.
6. `gdmt_chet.txt` cho thấy đứng yên ở phòng 2 không chết, vì tự đánh đủ dọn phòng. Nếu muốn có kịch bản "chết chắc", dùng `--phong=10` như `nc1_l1_chet.txt` (**Q**).

---

## 6. Đề xuất (theo thứ tự ưu tiên)

1. **F, cao: sửa C1 trước tiên.** Nhấp nháy bất tử dùng alpha 0,45 hoặc chớp viền, không ẩn hẳn. Thêm test hình: mọi khung trong 0,6 s bất tử phải còn sprite người chơi.
2. **D cùng F, cao: Hóa Rồng là cao trào (C2).** Vẽ rồng theo `mockup_trum`: đầu sừng và râu, mắt khắc chừa trắng, 4 đốt chàm có vảy giấy, gai nghệ, thân cong theo 6–8 điểm lịch sử đường lướt. Khi kích hoạt: chậm khung, băng chữ "HÓA RỒNG" ở đáy màn kiểu `mockup_trum` (chữ mực trên dải giấy, kèm triện son "TRỪ YÊU"), nhũ ≤ 5%.
3. **D, cao: nướng nước nông vào nền (C3)**, cùng ngôn ngữ với bờ hồ đang có [11]. Bỏ lớp ô phủ.
4. **G, B, F, vừa: hồ Thuồng Luồng hữu cơ (T1)**, kèm thân trùm theo spline. Thêm đạo cụ cảnh quanh hồ (cọc đáy gãy, xác thuyền) để phòng trùm không trống.
5. **F, D, vừa: đóng khung màn** (T3, T5, T4). Dải thừa thành vách mực hoặc lá dừa. Cần điều khiển và chớp trúng đòn chuyển sang nét in.
6. **D, G, vừa: vách hang và lưới (T2, T6), điểm nhấn giữa khung (T7).**

## 7. File chơi thử

- Kịch bản chạm: `bao-cao/choi-thu/gdmt_phong1_2.txt`, `gdmt_chet.txt` (mới), `gdmt_mieu.txt`, `gdmt_thuong_luong.txt`, `gdmt_hoa_rong.txt`. Chạy bằng `tools/pixel3.sh chay --kich-ban=<đường dẫn tuyệt đối> …`.
- Ảnh: `bao-cao/anh-2026-10-19-m1-choi-thu-gdmt-pixel3/01…23` (23 ảnh JPEG, khoảng 7 MB). Video gốc ở scratchpad của phiên này (tạm).
- Lượt 2: chơi lại trên Pixel 3 sau khi F sửa C1 và D, F sửa C2, C3. So lại [01] với cùng seed 11 và seed 5.
