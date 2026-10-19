# Chơi thử M1: người chơi 2, lượt 2 (19/10/2026, 21:00–21:30)

> **Không mở cửa sổ Godot nào trên Mac.** Chủ dự án đã cấm ("sao tao vẫn thấy chạy game trên máy mac??"). Lượt này trên Mac tôi chỉ chạy
> `--headless`: phần `kiem` của kịch bản chạm và `mo_phong`. Mọi thứ cần **nhìn** đều lấy từ **Pixel 3 thật**, gồm hai nguồn:
> ảnh và video của luồng Q (`bao-cao/anh-2026-10-19-pixel3-lan2/`, báo cáo `2026-10-19-m1-pixel3-lan2.md`), và lượt máy riêng của tôi (§1, mục 7–8).
> Tôi giữ máy bằng `pixel3.sh giu nguoi-choi-2 12` lúc 21:19:30 (sau khi chờ người chơi 1) và trả máy bằng `tha` lúc 21:22, tức giữ khoảng 2,5 phút.
> Lúc tôi bắt đầu, tiến trình Godot có cửa sổ duy nhất trên Mac là `Mistmarch.app`. Đó là một dự án khác, không phải Lạc Long Quân, và không do tôi mở.

**Bản thử**: `worktree-lac-long-quan` @ `8ec5b88` + cây làm việc. APK debug build lúc 20:18. Lúc tôi chơi, không có file `.gd` hay `.json` nào của game mới hơn APK.
**Người chấm**: người chơi 2. Tôi mới chơi game mobile, không phải lập trình viên, và không sửa code.
**Dẫn chứng**: ảnh ở `bao-cao/anh-2026-10-19-m1-choi-thu-nc2-lan2/`, kịch bản ở `bao-cao/choi-thu/nc2_l1_*.txt` (dùng lại bản cũ, không đổi).
Video gốc mp4 (69 MB và 33 MB) không đưa vào repo.

```
Đã tay: 6,5/10    Đọc được: 6,5/10    Công bằng khi chết: 6,5/10    Đẹp / cá tính: 7/10
Nhịp phòng: sạch phòng trung vị 13,7 s (bot de) và 14,9 s (bot trung_binh). Phòng 1 chỉ 8,7–9,4 s. (02 §13 muốn 25–45 s)
Độ khó cảm nhận: phòng 1–9 dễ hơn lượt 1. Phòng 3 đứng yên vẫn mất 56 máu. Thuồng Luồng là bức tường duy nhất với người mới.
Lỗi chặn: 3   Lỗi thường: 8   Lỗi nhỏ: 6
Đạt phiếu 07 §9.7? KHÔNG: cả ba mục chấm vẫn dưới 7, và còn lỗi chặn.
```

Lượt 1 được 6 / 6 / 5,5 / 6,5. Lượt này **mục nào cũng lên**, rõ nhất là hình phòng, đầu Thuồng Luồng và màn Kết quả. Nhưng chưa mục nào lên tới 7.

## 1. Đã chơi và xem những gì

| # | Nguồn | Cờ | Kết quả |
|---|---|---|---|
| 1 | Video Pixel 3 của Q: bot `trung_binh --bat-tu --seed=2` đi từ phòng 1 tới phòng 10 (khung `tb_*.jpg`) | — | Qua Thuồng Luồng lúc 3:41. Mười phòng, mỗi phòng một hình riêng |
| 2 | Video Pixel 3 của Q: bot `hoan_hao --seed=1`, không bất tử (`hh_*.jpg`) | — | Qua lúc 3:46, mất 6 máu, Hóa Rồng ở phòng trùm. Băng chữ "HÓA RỒNG" rơi xuống dải tối dưới đáy màn |
| 3 | Kịch bản chạm và chạm tay adb trên máy, do Q chạy (`kb_*.jpg`, `tay_*.jpg`) | — | Vò dầu nổ trúng cả mình (100 → 86), Miếu, đổi thẻ, Hóa Rồng bằng chạm đúp: tất cả chạy được |
| 4 | **Headless trên Mac**: `nc2_l1_thuong_luong_b.txt`. Người mới đứng yên, lắc qua lại, chạm đúp liên tục | `--seed=5 --phong=10 --long-khi=60` | Máu 100 → 92 → 64, `dragon` ở ~17 s, rồi 36 → 28 → **0** ở ~38 s. Lượt 1 chết ở ~25 s |
| 5 | **Headless**: `mo_phong`, bot `de`, 30 lượt, hồ sơ trống | `--seed=101 --dung-phong=11` | Qua phòng 10: **23,3 %** (lượt 1: 13,3 %). 21/30 lượt tới được trùm, hạ được 7. **14 trong 23 lần chết là do Thuồng Luồng** (`boi_vong` 7, `lan_troi` 7) |
| 6 | **Headless**: `mo_phong`, bot `trung_binh`, 30 lượt | như trên | Qua phòng 10: **83,3 %** (M1 muốn 45–65 %). Vò dầu nổ 95 lần, 0 lần trúng người chơi |
| 7 | **Pixel 3, lượt máy của tôi**: kịch bản ở mục 4, quay video 75 s cùng lúc | như mục 4 | Mọi dòng KIỂM có chạy. Máu 64 → `dragon` → **44** → 28 → 0, Hồi sinh → "Thôi" → THUA 0:38. Số máu khác headless (44 so với 36), xem lỗi nhỏ 6 |
| 8 | **Pixel 3**: `nc2_l1_vo_dau.txt`, người mới ở phòng 3, quay 45 s | `--seed=5 --phong=3` | Vò (3,13) cháy rồi nổ, hạ 2 Tôm Binh (số "60" "60"). Máu 100 → 84 → 60 → **44**, sạch phòng ở ~24 s. 0 lỗi, 0 crash |

Máy lúc chơi đang ấm: CPU 48 °C, vỏ 43 °C, `throttle=2`.

**Ảnh dẫn chứng** (tất cả lấy từ ảnh màn hình máy thật):
- `so_sanh_mockup_tran_vs_p1_p3_p7_33pt.jpg`: mockup trận, phòng 1, phòng 3, phòng 7, thu về 33 %.
- `so_sanh_mockup_trum_vs_tl_hoa_rong_33pt.jpg`: mockup trùm, Thuồng Luồng trồi, Hóa Rồng của bot, Hóa Rồng khi chạm tay, 33 %.
- `so_sanh_mockup_trum_vs_hoa_rong_100pt.jpg`: như trên ở 100 %, chỉ có ba khung rồng.
- `so_sanh_mockup_the_vs_chon_the_50pt.jpg`: mockup thẻ đặt cạnh màn Chọn kỹ năng thật.
- `p3_tl_quanh_hoa_rong_37_49s.jpg`: tờ khung mỗi 0,5 s, từ lúc Hóa Rồng tới lúc bị đánh sau rồng (lượt máy của tôi).
- `p3_tl_23s.jpg`: Thuồng Luồng trồi **đè lên người chơi**. Chỉ còn thấy thanh đỏ nhỏ của Long Quân.
- `p3_tl_truoc_chet_56_69s.jpg`: 13 s trước khi chết, có màn Hồi sinh.
- `p3_tl_ket_qua_thua.jpg`: màn THUA ghi "Bị hạ bởi: Thuồng Luồng (lặn – trồi)" và mẹo né.
- `p3_vo_dau_phong3_9_21s.jpg`, `p3_vo_dau_chay_14s.jpg`: vò dầu cháy, có vòng đỏ, rồi nổ.
- `p3_la_che_vien_trang_18s.jpg`: Long Quân đứng sau lá dừa thì hiện viền trắng. Chi tiết này tốt.

## 2. Chấm điểm (phiếu 07 §9.7, thêm mục đẹp / cá tính)

### Đã tay: 6,5/10 (lượt 1: 6)
**Có**:
- Số sát thương nổi. Chí mạng giờ có **ô triện đỏ** (số "9" và "26" trong ô đỏ, `tb_p07`, `tb_p10_179s`), giống mockup.
- Vò nổ ra hình sao vàng kèm số "60" (`p3_vo_dau_phong3_9_21s.jpg`).
- Trúng đòn thì góc màn chớp đỏ.
- Tôm Binh có vạch ngắm đứt nét trước khi bắn.
- Kéo tay thật điều khiển đúng hướng, nhả tay là tự đánh (Q đã đo).

**Chưa tới 7**:
1. **Hóa Rồng không có cao trào** (lỗi chặn 1). Rồng nhỏ, chỉ khoảng 4 ô, trườn dọc bờ hồ chừng **2,5 s** rồi hết (`p3_tl_quanh_hoa_rong_37_49s.jpg`, hàng 1).
   Khi rồng chạy, màn không tối đi, không giật khung. Băng chữ "HÓA RỒNG" lại hiện trong dải tối dưới đáy, ngay dưới ngón cái, nên mắt không thấy.
2. **Khựng 404–640 ms đúng lúc quái cuối phòng 1 chết** (Q đo, §4 số 2). Đây là khoảnh khắc thưởng đầu tiên của cả game, nên người mới cảm thấy game "đơ".
   Vào phòng Thuồng Luồng cũng khựng 222–419 ms.
3. Số sát thương vẫn chồng lên nhau: "15" đè lên "15" ngay trên đầu rồng (`kb_hoa_rong_giua.jpg`).
4. Hạ Thuồng Luồng chỉ hiện một bảng "QUA PHÒNG 10" trơn (`tb_ket_qua_234s.jpg`). Không có khoảnh khắc trùm gục hay con dấu "TRỪ YÊU".
5. Âm thanh: tôi không nghe được qua video screenrecord. **Chủ dự án cần tự nghe** (luồng E).

### Đọc được: 6,5/10 (lượt 1: 6)
**Tốt**:
- Đạn hồng và đạn chanh có vành mực, đọc rõ cả trên cát lẫn trên nước chàm.
- Quạt vạch son đỏ của Thuồng Luồng rõ (`tb_p10_thuong_luong_204s.jpg`). Vòng đỏ của vò dầu rõ (`p3_vo_dau_chay_14s.jpg`).
- **Thuồng Luồng giờ có đầu**: hàm đỏ son, răng, mắt khắc chừa trắng, mào đỏ. Làm phép thử tô đen toàn bộ (06 §0.1 câu 2) thì vẫn nhận ra. Lỗi 4.2 của lượt 1 đã sửa được một nửa.
- Long Quân đứng sau lá dừa thì hiện viền trắng (`p3_la_che_vien_trang_18s.jpg`).
- Màn Kết quả nói đúng đòn và cách né.

**Chưa đạt**:
1. **Thuồng Luồng trồi lên đè đúng chỗ người chơi** (lỗi chặn 2). Lúc đó đầu trùm cộng vòng 12 viên đạn che kín Long Quân,
   chỉ còn thấy thanh máu nhỏ (`p3_tl_23s.jpg`). Tôi không biết mình đang đứng đâu.
2. **Nhân vật quá nhỏ so với khung.** Long Quân và quái cao chừng 1,5 ô, còn mockup khoảng 2,5 ô. Ở ảnh 33 %, Tôm Binh chỉ còn là một chấm đỏ cam
   (`so_sanh_mockup_tran_vs_p1_p3_p7_33pt.jpg`).
3. **Dải tối thừa khoảng 20 % đáy màn** ở mọi khung trên máy 18:9 (lỗi chặn 3). Băng HÓA RỒNG và vệt đỏ khi trúng đòn đều tràn xuống dải này.
4. Thanh đỏ nhỏ trên đầu Long Quân (đã có từ lượt 1) làm rối, và chính nó là thứ duy nhất còn thấy khi trùm che người.

### Công bằng khi chết: 6,5/10 (lượt 1: 5,5)
**Tốt hơn**:
- Sau Hóa Rồng, vòng đỏ đầu tiên giờ hiện khoảng **1,5–2,5 s** sau khi hết rồng. Lượt 1 chỉ 0,98 s, và lúc đó vòng còn hiện khi đang là rồng.
- Người mới đứng yên giờ chết ở **0:38** thay vì 0:25.
- Đòn kết liễu (`lan_troi`, 20 máu) có vòng đỏ và bóng đuổi. Màn THUA ghi đúng tên đòn kèm câu "chạy khỏi vòng, rồi né vòng đạn tỏa qua khe hở"
  (`p3_tl_ket_qua_thua.jpg`). Với cách chơi đứng yên thì cái chết này **là lỗi của tôi**, đúng mức 7 của phiếu.
- Cua Đá giờ giơ càng có báo trước rồi mới kẹp. Bot `de` không còn chết vì `cham` (chạm thân) của Cua và Cá Kiếm.

**Còn trừ điểm**:
1. **Hóa Rồng thả người chơi xuống sát mỏm đá bờ phải, đúng chỗ trùm hay trồi.** Hết rồng chưa tới 3 s đã mất 20 máu (64 → 44),
   và người chơi bị trùm che mất (lỗi chặn 2). Người mới vừa "đã" xong lại bị phạt ngay, mà không thấy mình đứng đâu.
2. **Thuồng Luồng là bức tường duy nhất.** Bot `de` mất trung bình 35 máu ở phòng 10, so với 6–18 ở các phòng khác. 14/23 lượt chết là do trùm.
   Bot `trung_binh` lại qua 83 %. Chênh lệch giữa hai mức quá xa, và chín phòng đầu không dạy người mới né vòng đỏ dưới đất.
3. **Phòng 3 đứng yên mất 56 máu** (100 → 44 trên máy, `p3_vo_dau_phong3_9_21s.jpg`), hầu hết do đạn Tôm Binh chứ không phải do vò.
   Lượt 1 cũng mất 56. Đã có `gioi_han tom_binh 4` mà người mới vẫn thấy rất đau.
4. Màn Hồi sinh mời "30 Ngọc", nhưng ngay dưới ghi "Đang có 0 Ngọc — cần 30" (`p3_tl_truoc_chet_56_69s.jpg`). Mời một thứ không mua được thì người chơi thấy bị trêu.

### Đẹp / cá tính: 7/10 (lượt 1: 6,5 tạm)
**Lên rõ**. Mười phòng là mười "câu" khác nhau:
- mỏ neo cùng bộ xương cá và bãi triều (p1),
- xác thuyền bị cắn đôi chéo phòng (p3),
- hàng cọc đáy hình chữ V có lưới (p6),
- vỏ sò khổng lồ giữa vòng đá (p7),
- hang có cột sáng và nhũ đá (p9),
- Miếu hình bầu với lối đá lát (p5),
- hồ chữ S của Thuồng Luồng có xoáy nước, lưới phơi và mỏm "đầu rắn" (p10).

Chất mực, nét dao và giấy dó đều đúng luật bản sắc: không bloom, màu nằm trong bảng. Cạnh mockup ở 33 %, khung phòng đã **cùng một họ**.
Thẻ kỹ năng gần như bằng mockup (`so_sanh_mockup_the_vs_chon_the_50pt.jpg`): khung bậc Thường / Quý, biểu tượng HD, bánh xe Ngũ hành, nút Đổi thẻ.

**Còn thiếu so với mockup**. Đây đúng là những chỗ chủ dự án chê "nhạt, thiếu chi tiết so với game production":
1. **Hóa Rồng là khoảnh khắc store, nhưng hiện chỉ bằng khoảng 1/10 rồng trong mockup** (`so_sanh_mockup_trum_vs_hoa_rong_100pt.jpg`).
   Mockup có rồng cuộn chữ S chiếm 2/3 màn, bờm nghệ, mây Đông Sơn và chữ HÓA RỒNG lớn. Trong game là một con rồng mảnh dài 4 ô nằm dưới mép hồ.
2. Thuồng Luồng ở 33 % vẫn là một thân dài mảnh. Đầu chỉ cỡ 2 ô, và chưa có bọt sóng Đông Sơn khi trồi như Ngư Tinh trong mockup.
3. Nhân vật nhỏ, cát trống nhiều. Mockup đặt đồ vật dày hơn: lửa trại, lưới phao, sò, sao biển.
4. Dải tối 20 % đáy màn làm khung hình trông như chưa xong.
5. Màn QUA PHÒNG 10 và THUA là hộp giấy trơn, chưa có tranh khắc. Mới chỉ có con dấu chim Lạc nhỏ ở góc.

## 3. Lỗi chặn

### 3.1. Hóa Rồng chưa đạt mockup và không có cao trào (Đã tay, Đẹp)
Dẫn chứng: `so_sanh_mockup_trum_vs_hoa_rong_100pt.jpg`, `p3_tl_quanh_hoa_rong_37_49s.jpg`, `hh_p10_hoa_rong_bang_chu_day.jpg`.
- **D** (`godot/assets/`, `tools/sinh_hinh/`): sprite rồng cao ít nhất 6 ô, cuộn chữ S, bờm vàng nghệ, nhũ vàng ≤ 5 % màn. Thêm vệt sóng mực hoặc mây Đông Sơn bám theo thân.
- **F** (`scripts/view/`): mở đầu Hóa Rồng bằng 0,1 s màn tối 30 % (02 §12), rồi rung nhẹ. Đặt **băng HÓA RỒNG trong khung phòng**, neo theo đáy phòng y = 480 chứ không theo đáy màn,
  và giữ băng ít nhất 1 s.
- **A / trưởng thiết kế**: cân nhắc kéo dài Hóa Rồng từ 2,5 s lên khoảng 3,5–4 s. Hiện rồng vừa hiện đã hết.

### 3.2. Sau Hóa Rồng, người chơi bị đặt xuống chỗ trùm trồi và bị trùm che mất (Công bằng, Đọc được)
Dẫn chứng: `p3_tl_quanh_hoa_rong_37_49s.jpg` (hàng 2), `p3_tl_23s.jpg`. Kịch bản `nc2_l1_thuong_luong_b.txt --seed=5 --phong=10 --long-khi=60`:
máu 64 → 44 trong khoảng 3 s sau khi hết rồng.
- **A** (`scripts/core/`): chỗ đáp khi hết rồng không được nằm trong khoảng 48 px quanh mép hồ hay quanh đầu trùm. Trả người chơi về điểm gần nhất trên cát trống, ví dụ phía dưới phòng.
- **B** (`scripts/core/boss/`): đòn `lan_troi` không chọn điểm trồi trùng chỗ người chơi vừa đáp trong 2 s đầu. Có thể dùng `World.dragon_ended_step` mà A đã đề nghị.
- **F** (`scripts/view/`): khi Long Quân bị trùm hoặc đạn che, vẽ viền trắng như lúc đứng sau lá. Viền đó đã có cho lá dừa, chỉ cần áp cho cả đầu trùm.
  Hoặc vẽ Long Quân lên lớp trên đầu trùm.

### 3.3. Dải tối thừa khoảng 20 % đáy màn trên máy 18:9 (Đẹp, Đọc được)
Dẫn chứng: thấy ở mọi khung `tb_*`. Trên Pixel 3, vùng logic là 270 × 540, phòng chỉ chiếm 480, nên còn 60 px logic (240 px màn) bỏ trống.
- **F** (`scripts/view/`, `scripts/ui/`): dùng dải này. Đặt căn phòng ở giữa với viền khắc gỗ trên dưới, hoặc kéo nền phòng (vách, lá, sóng) phủ xuống,
  hoặc chuyển thanh Long Khí / nút Hóa Rồng xuống đây cho gần ngón cái.
- **D**: vẽ dải nền "chân tranh" (mép ván khắc, hoa văn Đông Sơn) cho phần thừa, để không còn là ô đen trống.

> Lỗi chặn từ báo cáo máy của Q, tôi chỉ dẫn lại, không tính vào 3 lỗi của tôi: perf_pass KHÔNG ĐẠT (khựng vào phòng 10 là 222–419 ms), PSS 390–500 MB > 250 MB (A/D/F).

## 4. Lỗi thường

1. **Nhân vật và quái quá nhỏ so với mockup** (khoảng 1,5 ô so với 2,5 ô). *D*: vẽ lại sprite to gấp 1,4–1,6 lần, giữ hitbox (đơn vị logic không đổi).
   *F*: tỉ lệ vẽ nhân vật. Dẫn chứng: `so_sanh_mockup_tran_vs_p1_p3_p7_33pt.jpg`.
2. **Thuồng Luồng là bức tường, khó lệch hẳn giữa các mức bot.** `de` qua 23 %, `trung_binh` qua 83 % (M1 muốn 45–65 %).
   *C*: chỉnh `ngan_sach` và bot cho `trung_binh` về khoảng 55 %. *B*: để Thuồng Luồng mềm ở 20 giây đầu (chỉ đòn A, rồi mới tới B).
   *G*: cho một phòng 6–9 dạy né vòng đỏ dưới đất trước trùm (ví dụ Sứa Lửa nổ toả hoặc vạch báo dưới đất).
3. **Phòng 3 đứng yên mất 56 máu** (trên máy, `--seed=5`). *G* (`c1_03`): bớt điểm hiện Tôm Binh có đường bắn thẳng tới ô P, hoặc thêm chỗ nấp gần P.
   *C*: ngân sách phòng 3.
4. **Nhịp phòng ngắn**: 13,7–14,9 s so với 25–45 s; phòng 1 chỉ 8,7–9,4 s. *C / G*.
5. **Khựng 404–640 ms khi quái cuối phòng 1 chết**, đúng lúc lần đầu có hạt chết, số nổi và màn chọn thẻ (Q §4 số 2). *D / F*: làm nóng shader và texture ở màn tải.
6. **Khởi động 3,9–5,4 s, và chạm trong 5 s đầu bị mất** (Q §4 số 7). *A / F*: nạp nền HD dần, chặn nhận chạm cho tới khi vào trận và báo bằng hình.
7. **Số sát thương chồng nhau** ("15" đè "15", `kb_hoa_rong_giua.jpg`). *F*: lệch ngang các số liên tiếp trúng cùng một mục tiêu trong 0,15 s, hoặc gộp số.
8. **Kỹ năng lệch quá ±15 điểm %** (02 §13, bot `de` 30 lượt): `kim_da_tia` +26,7, `tr_hoi_rong` +22,1; `thuy_ne_don` −23,3, `kim_xuyen_giap` −15,6, `thuy_ran_nuoc` −15,0.
   Mẫu còn nhỏ, nhưng lượt 1 cũng thấy `kim_da_tia` +26,7. *C*.

## 5. Lỗi nhỏ

1. Thanh đỏ nhỏ trên đầu Long Quân vẫn còn (từ lượt 1), mockup không có. *F*: bỏ đi, hoặc chỉ hiện khi máu < 30 %.
2. Màn Hồi sinh mời "30 Ngọc" khi đang có 0 Ngọc. *F* (`scripts/ui/`, `kinh_te.json`): không đủ Ngọc thì ẩn nút, hoặc làm mờ và gợi ý nguồn kiếm Ngọc.
3. Biểu tượng "×2" vẫn dính sát chữ "Biển Đông" trên HUD. *F*.
4. Vệt đỏ khi trúng đòn tràn xuống dải tối dưới đáy (`p3_tl_quanh_hoa_rong_37_49s.jpg`, hàng 3). *F*: cắt hiệu ứng theo khung phòng.
5. Màn QUA PHÒNG 10 / THUA là hộp giấy trơn. *D / F*: thêm tranh khắc nhỏ (Thuồng Luồng bị chém, con dấu TRỪ YÊU) để thắng trùm có cao trào.
6. **Cùng kịch bản và seed mà ra số khác nhau giữa headless trên Mac và máy thật**: dòng 79 ra `mau = 36/100` trên Mac và `44/100` trên Pixel 3.
   Chỗ lệch nằm sau dòng `cham_dup` (dòng 66). Nghi do bước chạm đúp khác nhau giữa hai nền. *A* (`scripts/input/`) và *Q*: kiểm tính tất định của `cham_dup` trong kịch bản.

## 6. Đối chiếu với lượt 1

| Lượt 1 | Bây giờ |
|---|---|
| Vòng phục kích hiện khi còn là rồng, người mới chết ở 0:25 | **Đã sửa một phần**: vòng hiện khoảng 1,5–2,5 s sau rồng, chết ở 0:38. Còn lỗi chỗ đáp và trùm che người (§3.2) |
| Thuồng Luồng là dải đen không có đầu | **Đã sửa**: đầu hàm đỏ, mắt chừa trắng, mào đỏ. Thân vẫn mảnh |
| Hồ chữ nhật bo góc | **Đã sửa**: hồ chữ S, xoáy nước, mỏm đá |
| Rồng nhỏ, không cao trào | **Còn** (§3.1) |
| Chạm thân là đòn kết liễu chính | **Đã sửa**: Cua kẹp có báo, Cá Kiếm giữ khoảng; bot `de` không còn chết vì `cham` |
| Vò dầu 0 lần trúng người chơi | Có trường hợp trúng (`kb_vo_dau_minh_sau_no.jpg`: 100 → 86). Bot vẫn gần như không dính (0–1 / 30 lượt) |
| Dải cát khoảng 90 px dưới đáy trông như đi được | Nay là dải tối. Không còn gây hiểu nhầm, nhưng là khoảng chết 20 % màn (§3.3) |
| Phòng 1 mỏ neo chắn cửa | **Đã sửa** (G lùi neo sang cột 5–7) |
| `anh` treo khi chạy headless | **Đã sửa**: lệnh được bỏ qua, có in cảnh báo |
| Pixel 3 mất USB | Máy có lại. Giữ máy qua `giu` / `tha` chạy tốt |
| Phòng 3 người mới mất 56 máu | **Còn** (lỗi thường 3) |

## 7. Lượt sau nên làm
- Chạm tay thật cả lượt chơi, không bất tử, `--seed=21`, đi từ phòng 1 tới phòng 10, và ghi độ trễ chạm. Lượt này tôi chỉ giữ máy 2,5 phút vì người chơi 1 đang chờ.
- Đo nước nông làm chậm, lưới, bãi triều, Tinh Anh và nâng cấp Lao Đồng trên máy. Video bot chỉ cho thấy những thứ này có hình, chưa cho biết cảm giác.
- Chủ dự án nghe âm thanh trên máy (luồng E). Agent không chấm được phần âm.
