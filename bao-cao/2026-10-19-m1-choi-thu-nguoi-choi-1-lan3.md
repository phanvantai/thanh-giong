# Chơi thử M1, người chơi 1, lượt 3 (19/10/2026, 23:11–23:25), trên Pixel 3 thật

> **Lượt này không mở cửa sổ game nào trên Mac.** Hình, chạm và video đều làm trên **Pixel 3 thật** (`89NX0C3U2`) qua
> `godot/tools/pixel3.sh`. Trên Mac tôi chỉ chạy `--headless` (`tools/mo_phong.gd`, 110 lượt bot).
> Lúc 23:11 tôi kiểm `ps` trên Mac. Có hai tiến trình Godot. Một là `godot … --headless … mo_phong.gd` của agent khác, không có cửa sổ.
> Hai là **`/Users/november/Developer/mistmarch/build/Mistmarch.app`** (pid 70620, mở lúc 19:49). Đây là dự án khác, không phải Lạc Long Quân.
> Nếu chủ dự án đang thấy một cửa sổ game trên Mac thì đó là Mistmarch. Tôi không đụng tới nó.

Bản chơi: APK debug build lúc 22:33 (agent thiết bị Q build và cài). Sau giờ đó không file `.gd/.tscn/.png/.json/.wav` nào của game đổi, nên máy chạy đúng mã hiện tại.
Người chơi: nguoi-choi-1, mê game hành động (đã chơi Archero, Soul Knight). Tôi không phải lập trình viên và không sửa code.
Giữ máy: `giu nguoi-choi-1 15` từ **23:12:18 tới 23:21:43** (gọi `tha` ngay sau đó). Máy cắm sạc. Lúc đầu throttle 0, vỏ 36,6 °C.
Lúc trả máy throttle 3, vỏ 45,2 °C.
Ảnh: `bao-cao/anh-2026-10-19-m1-choi-thu-nc1-lan3-p3/` (15 JPG). Script: `bao-cao/choi-thu/nc1_l3_*.sh`, `nc1_l3_*.txt`.

```
Đã tay: 7/10   Đọc được: 7/10   Công bằng khi chết: 6/10   Đẹp/cá tính: 7/10
Nhịp phòng: 14–16 s mỗi phòng (bot), phòng 1 ~9–12 s; cả lượt bot giỏi 3:36
Độ khó cảm nhận: phòng 1–3 vừa (tay: phòng 1 mất 8 máu). Phòng 4–6 là bức tường mới với người yếu (bot `de` chết 26% ở c1_04/05/06).
                 Thuồng Luồng hết là bức tường: tay tôi chết khi trùm còn ~1/4 (lượt 2: ~1/3); bot `de` luyện trùm hạ 80%
Lỗi chặn: 2 (màn Chọn kỹ năng ăn chạm đang né; hạ trùm xong game nạp phòng 11 + hồi đầy máu sau bảng Kết quả)
Lỗi thường: 4   Lỗi nhỏ: 4
Kết luận: CHƯA ĐẠT (07 §9.7: "Công bằng" 6 < 7, còn 2 lỗi chặn). Đã tay lên 7. Hóa Rồng đã có cao trào.
```

**Cách chạm lượt này khác lượt 2.** Tôi dùng `adb shell input motionevent DOWN … MOVE … sleep … UP` (`nc1_l3_tay.sh`) nên **giữ ngón thật**
khi chạy và nhấc ngón thật khi muốn đánh. Lượt 2 chỉ có `input swipe`, kéo xong là nhấc ngón. Cảm giác vì vậy gần người cầm máy hơn.
Tôi vẫn gửi lệnh trước rồi mới xem video, nên **né theo nhịp, không né theo mắt**. Số máu tôi mất cao hơn người thật có phản xạ.

## 1. Tôi đã chơi gì (tất cả trên Pixel 3)

| # | Cách chơi | Lệnh | Kết quả |
|---|---|---|---|
| A | **Tay, phòng 1, không bất tử**, seed 11. Né trái/phải theo nhịp (giữ ngón 0,5 s), giữa hai lần né đứng yên 1 s để tự đánh | `nc1_l3_doan.sh a_p1 32 nc1_l3_a_phong1.txt --seed=11` | Sạch phòng sau ~12 s, máu **100 → 92**. Màn Chọn kỹ năng hiện (Sóng Chậm / Bước Nhanh / Chim Lạc Lửa). **Chưa tới 1 s sau thẻ "Chim Lạc Lửa" đã bị chọn**, dù tôi không chạm thẻ nào: một cú né của tôi đặt ngón ở (135, 420), đúng mép dưới thẻ 3 (ảnh 02) |
| B | **Tay, Miếu** phòng 5, seed 5, bất tử. Giữ ngón kéo lên 4,5 s rồi nhấc | `nc1_l3_doan.sh b_mieu 26 nc1_l3_b_mieu.txt --seed=5 --bat-tu --phong=5` | Màn Miếu **mở ngay lúc tôi tới bàn thờ**, không cần dí thêm (ảnh 04). Lỗi agent thiết bị báo (kéo bằng `swipe` 4,2 s rồi nhả thì không mở) tôi không gặp khi giữ ngón thật. Chạm thẻ 2 → **Thần khí Vảy Rồng Mẹ, máu 100 → 120/120** (ảnh 05) |
| C | **Tay, Thuồng Luồng, không bất tử**, build Đá Tia / Sóng Chậm / Lửa Thiêu / Chí Mạng, Long Khí 50. Mỗi nhịp đứng bắn 1,0 s, né 0,45 s, cứ 3 nhịp chạm đúp | `nc1_l3_doan.sh c_trum 80 nc1_l3_c_trum.txt --seed=5 --phong=10 --long-khi=50 --ky-nang=…` | Máu 100 → 92 → 84 → 76. **Hóa Rồng bằng chạm đúp ở ~giây 28.** Sau đó 68 → 60 → 52 → 32 → 12 → 4 → **0 ở giây ~64**. Lúc chết thanh trùm còn **~1/4** (ảnh 10). Bảng "Hồi sinh?" hiện dù tôi có 0 Ngọc |
| D | **Bot `gioi --seed=13 --toc=2`, cả lượt**, quay 150 s | `nc1_l3_doan.sh d_bot_gioi 150 nc1_l3_cho.txt --tu-dong=gioi --seed=13 --toc=2` | Đi đủ phòng 1 → 10: neo, lưới, thuyền bị nuốt, ao, Miếu hồ lô, cầu đá, hồ giữa, hang nhũ đá, Thuồng Luồng. Hóa Rồng 3 lần (phòng 6, 8, 10). **"QUA PHÒNG 10", 3:36, 46 quái.** Nhưng sau khi trùm chết: máu **98 → 120/120**, và nền sau bảng là **một phòng khác** (hang đá, cột nhũ, cửa trên), không phải hồ Thuồng Luồng (ảnh 12, 13) |
| E | **Tay, vò dầu** phòng 3, seed 5, bất tử. Chạy chéo lên trái 2,3 s tới sát vò (3,13), nhấc ngón, đứng tự đánh | `nc1_l3_doan.sh e_vo 22 nc1_l3_e_vo_dau.txt --seed=5 --phong=3 --bat-tu` | Vò bị bắn cháy, **vòng đỏ gạch chéo bao quanh tôi ~0,6 s, rồi nổ ngay trên người tôi** (ảnh 11). Luật "nổ cả hai phe" thấy được bằng mắt. Lượt 2 tôi không làm nổ được vò nào |
| F | Mô phỏng **headless** trên Mac: 30 lượt mỗi mức `de / trung_binh / gioi` (hồ sơ trống, `--dung-phong=11`, seed 101–130), cộng 20 lượt `de --luyen-trum` | `bash bao-cao/choi-thu/nc1_l3_mo_phong.sh <thư mục>` | §5 |

## 2. Chấm điểm

### Đã tay: 7/10 (lượt 2: 6)
- **Tốt, cảm nhận trên máy thật.**
  1. Giữ ngón là chạy ngay, nhấc ngón là đứng bắn ngay, không trôi.
  2. Số sát thương nổi rõ (13, 26, 38). Viền đỏ góc màn khi máu thấp.
  3. Chạm đúp ra Hóa Rồng lần nào cũng ăn.
  4. **Hóa Rồng nay có cao trào** (ảnh 07, 08). Rồng nước to bằng ~1/3 bề ngang phòng, đầu có sừng vàng, mây cuộn trắng ở đuôi, bông nổ vàng khi chạm trùm. Băng giấy **"HÓA RỒNG — quật Thuồng Luồng giữa sóng"** kèm triện TRỪ YÊU ở đáy màn. Cảm giác "đây là chiêu cuối" đã có.
  5. Khi rồng hết, tôi đáp ở bờ trái, xa hồ. Lỗi lượt 2 (đáp ngay chỗ trùm trồi) không còn.
- **Chưa tới 10.**
  1. Trong lúc Hóa Rồng, số sát thương rồng chỉ là "8" nhỏ, cỡ đòn thường (ảnh 08). Mockup ghi "450" to giữa màn. Người chơi không thấy rồng mạnh hơn lao.
  2. Hạ trùm (bot) không có khoảnh khắc riêng. Trùm biến mất, máu bơm đầy, bảng Kết quả hiện ngay (ảnh 12 hàng 4).
  3. Thẻ bị chọn hộ ngay sau khi phòng sạch (lỗi chặn C1) làm mất cảm giác "mình tự chọn".

### Đọc được: 7/10 (giữ như lượt 2)
- Đạn hồng/chanh nổi trên cát và trên nước. Vòng đỏ gạch chéo báo trước (vò dầu, chỗ trùm trồi) đọc được ở 100% và cả trong tờ tổng quan cỡ ~17% (ảnh 06, 11).
- Thanh máu trùm nằm trên đỉnh phòng, dài, có tên "Thuồng Luồng". Đọc được nhưng mảnh (6–8 px màn). Lúc né tôi không liếc kịp xem trùm còn bao nhiêu.
- **Vò dầu đang cháy bị chính nhân vật che** khi tôi đứng sát (ảnh 11 khung 1–3). Chỉ còn vòng đỏ là thấy, không thấy vò.
- Khi Thuồng Luồng trồi lên sát bờ, đầu trùm đè lên người chơi. Lúc 32 → 12 máu tôi phải xem chậm mới biết mình đứng đâu (ảnh 09 hàng 2).

### Công bằng khi chết: 6/10 (lượt 2: 5)
- Lần chết ở trùm tôi **biết vì sao**. Tôi né đều trái/phải nên trôi dần lên bờ trái, sát mép hồ. Trùm trồi đúng chỗ tôi, có vòng đỏ báo trước, và một cú lấy 20 máu (52 → 32). Lẽ ra tôi phải lùi xuống bờ dưới. Đây là lỗi của tôi, không phải của game.
- Trùm đã vừa sức hơn. Tay tôi đánh xuống còn ~1/4, bot `de` luyện trùm hạ **80%** (lượt 2: 50%).
- Chưa lên 7 vì hai việc:
  1. Thẻ bị chọn hộ (C1). Đó là quyết định build tôi không được tự làm.
  2. Bậc độ khó dồn sang phòng 4–6 (§5). Bot `de` chết 26% ở mỗi sơ đồ c1_04/05/06, và phòng 6 mất 29,8 máu, gấp đôi phòng 3. Người mới sẽ thấy "vừa qua Miếu xong thì bị đánh sập", chưa kịp học.
- Bảng "Hồi sinh?" vẫn hiện nút "30 Ngọc" mờ khi có 0 Ngọc. Nay có thêm dòng "Đang có 0 Ngọc — cần 30", rõ hơn lượt 2 nhưng vẫn là một bước thừa.

### Đẹp / cá tính: 7/10 (giữ như lượt 2)
- **Ở 100% (ảnh 03, 08, 14) đạt mockup.** Tôm Binh đỏ có râu dài, nét mực. Neo khắc gỗ, xương cá, sóng Đông Sơn chạy thành dải ở chân màn. Hồ có sóng chấm tròn kiểu ván in. Mỗi phòng có điểm nhấn lớn riêng: neo, thuyền bị nuốt, Miếu hồ lô có đĩa trống đồng, cầu đá, hang nhũ đá. Hóa Rồng có rồng xanh, sừng vàng, mây cuộn.
- **Ở 33% (ảnh 15) vẫn nhạt hơn mockup.**
  1. Người chơi và quái trong game nhỏ hơn mockup ~30%. Cát chiếm phần lớn màn.
  2. Mockup có đuốc lửa, lưới, số đỏ to, mảnh vỡ dày. Game ít lửa, ít mảnh vỡ, số nhỏ.
  3. Phòng trùm của mockup có đầu trùm khổng lồ chiếm nửa màn. Thuồng Luồng trong game là một dải thân mảnh trong hồ.
  4. Đây đúng là chỗ chủ dự án từng chê "thiếu chi tiết so với game production". Đã tiến bộ, nhưng chưa bằng mockup ở 33%.
- Luật bản sắc (06 §0, "in được bằng ván khắc gỗ"): mọi thứ tôi thấy đều qua luật này. Hai chỗ lạc là vòng tròn joystick nét đứt và đạn hồng/chanh sáng phẳng. Hai thứ này có lý do (đọc được), tôi chấp nhận.

## 3. Lỗi chặn

| # | Lỗi | Dẫn chứng | Luồng | Đề xuất |
|---|---|---|---|---|
| C1 | **Màn Chọn kỹ năng ăn một chạm đang dùng để né/chạy**, chọn thẻ hộ người chơi. Thẻ đã hiện đủ ~1 s, ngón tôi đặt xuống ở (135, 420) để né (đè ngón + kéo 25 px trong 0,15 s, giữ 0,5 s). Chỗ đó là mép dưới thẻ 3, và "Chim Lạc Lửa" bị chọn. Lượt 2 đã gặp (N1) với chạm đúp. Lượt này là một cú **kéo**, nên lỗi không chỉ do chạm đúp sót | Ảnh 01 (hàng 2 khung 5–6), ảnh 02 (4 khung/s: 3 thẻ hiện → thẻ 3 bị chọn) | **F** (`scripts/ui/` màn chọn thẻ), **A** (`scripts/input/` phân biệt chạm/kéo) | (1) Chỉ chọn thẻ khi chạm đúng nghĩa: nhấc ngón trong ≤ 300 ms và xê dịch ≤ 8 px. Kéo hay giữ thì bỏ. (2) Bỏ mọi ngón đã đặt xuống trước khi thẻ cuối lật xong + 0,4 s. (3) Hoặc chạm lần 1 chỉ làm thẻ sáng lên, chạm lần 2 (hoặc nút "Chọn") mới xác nhận, như Archero |
| C2 | **Hạ Thuồng Luồng xong, game nạp phòng 11 phía sau bảng Kết quả và hồi đầy máu.** Máu 98 → 120/120. Nền sau "QUA PHÒNG 10" là hang đá có cột nhũ và cửa trên, không phải hồ trùm. HUD vẫn ghi "Phòng 10/10". Agent thiết bị đã gặp với `hoan_hao --seed=1` (88 → 100, log `phong=11 man=ket_qua`). Tôi gặp lại độc lập với `gioi --seed=13 --toc=2`, nên lỗi không phụ thuộc seed hay mức bot. Với người chơi, chiến thắng lớn nhất M1 kết thúc bằng một màn lạ. Nếu M2 thêm phòng 11 thì lượt sẽ không dừng | Ảnh 12 (hàng 4 khung 9 → 10), ảnh 13 | **A** (`scripts/run/run_controller.gd`: kết thúc lượt trước khi chuyển phòng), **F** (`scripts/main.gd` / `scripts/view/`: giữ cảnh phòng trùm sau bảng) | Khi trùm cuối của nội dung M1 chết: dừng ở phòng 10, không gọi chuyển phòng, không áp hồi máu qua phòng. Cho 1,5–2 s "trùm chết" (khựng khung + nổ mực + chữ TRỪ YÊU) rồi mới hiện bảng trên nền hồ trùm. Thêm kịch bản Q `ha_trum.txt`: `kiem phong` = 10 và `mau` không đổi sau khi trùm chết |

## 4. Lỗi thường

| # | Lỗi | Dẫn chứng | Luồng | Đề xuất |
|---|---|---|---|---|
| T1 | **Bậc độ khó phòng 4–6** (bot `de`, 30 lượt). Qua phòng 10 chỉ **3,3%**, phòng chết trung vị 9. Máu mất: p4 14,4 · **p6 29,8** · p7 18,3. Sơ đồ c1_04 / c1_05 / c1_06 mỗi cái chết 26%. `trung_binh` qua 50% (đạt khung 45–65% của M1) nhưng chết 15–17% ở c1_05/06/09 | §5 | **C** (Tinh Anh, ngân sách quái), **G** (c1_04–06) | Đúng như ghi chú C đã có trong giao-viec: Tinh Anh 15% ở phòng 6–7, 33% ở 8–9. Đo lại `de` (mục tiêu ≥ 10% qua phòng 10) |
| T2 | Số sát thương lúc Hóa Rồng nhỏ ("8" mỗi nhịp, cỡ chữ đòn thường). Hạ trùm không có khoảnh khắc riêng | Ảnh 08, 12 | **F** (`scripts/view/` số nổi), **D** | Gộp sát thương rồng thành một số to (≥ 2× cỡ thường, viền mực đỏ son như mockup "142/450") mỗi 0,5 s. Trùm chết: khựng 0,15 s + vệt mực tỏa + rung |
| T3 | Đứng sát vò dầu thì sprite người chơi che vò đang cháy. Chỉ còn vòng đỏ, không thấy vò | Ảnh 11 khung 1–3 | **F** (`scripts/view/` thứ tự vẽ), **D** | Vò đang cháy vẽ trên người chơi, hoặc có ngọn lửa cao vượt đầu nhân vật |
| T4 | Ở 33% game vẫn nhạt hơn mockup (§2, ảnh 15). Nhân vật và quái nhỏ, ít lửa và mảnh vỡ, Thuồng Luồng là dải thân mảnh | Ảnh 14, 15 | **D** (`godot/assets/`), **B** (kích thước hộp va trùm nếu phóng to sprite), **G** (đặt đuốc/lưới/xác thuyền) | Phóng sprite người chơi và quái thêm 15–25%, giữ hộp va. Đầu Thuồng Luồng to gấp 1,5 khi trồi. Mỗi phòng ≥ 2 nguồn lửa/đuốc như mockup. Sóng/mảnh mực bắn ra khi quái chết |

## 5. Số liệu bot headless (Mac, `--headless`, hồ sơ trống, seed 101–130)

| Mức | Qua phòng 10 | Phòng chết trung vị | Trùm: hạ | Hạ trùm trung vị | Máu mất ở trùm | Hóa Rồng / trận trùm |
|---|---|---|---|---|---|---|
| de (30) | **3,3%** (lượt 2: 10%) | 9 | 1/11 (9%) | 50,8 s | 40,0 | 1,5 |
| trung_binh (30) | **50%** (lượt 2: 90%, seed khác) | 9 | 15/19 (79%) | 57,8 s | 22,8 | 1,8 |
| gioi (30) | 100% | — | 30/30 | 58,2 s | 1,3 | 2,2 |
| de `--luyen-trum` (20) | 80% (lượt 2: 50%) | — | 16/20 | 57,2 s | 69,2 | 2,1 |

- Máu mất theo phòng (`de`): p1 3,7 · p2 11,8 · p3 12,3 · p4 14,4 · **p6 29,8** · p7 18,3 · p8 12,8 · p9 10,2 · p10 14,7.
- Vò dầu (`de`): nổ 114 lần, quái trúng 62 lượt, **nổ trúng người chơi 1 lần**. Với `trung_binh` và `gioi`: 0 lần. Tay tôi làm nổ trúng mình được (§1 E). Bot thì gần như không bao giờ dính, nên vò chưa phải mối đe dọa với người chơi cẩn thận.
- Quái kẹt: 0,09–0,31%. 0 `SCRIPT ERROR` trong 110 lượt.

## 6. Lỗi nhỏ

| # | Lỗi | Luồng | Đề xuất |
|---|---|---|---|
| N1 | Bảng "Hồi sinh?" vẫn hiện khi có 0 Ngọc (nút "30 Ngọc" mờ + "Đang có 0 Ngọc — cần 30") | **F** | 0 Ngọc và không có quảng cáo thì vào thẳng màn Thua |
| N2 | Thanh máu trùm mảnh, khó liếc lúc né | **F** | Dày gấp đôi, có số % hoặc vạch chia 25% |
| N3 | Bảng Kết quả đếm "Vỏ sò: 169" trong khi HUD đã ghi 183 (đang đếm lên). Ảnh chụp giữa chừng thấy hai số khác nhau | **F** | Làm mờ số HUD khi bảng hiện, hoặc đếm nhanh hơn (≤ 0,8 s) |
| N4 | Video phòng 1 có bảng âm lượng Android hiện ở giây 6–11. Tôi không bấm phím âm lượng, và chưa rõ nguồn (có thể ai đó chạm máy) | — | Chỉ ghi lại. Nếu agent khác cũng thấy thì F kiểm game có gọi đổi âm lượng hệ thống không |

Đã hết so với lượt 2:
- Hóa Rồng xong bị thả ngay chỗ trùm trồi (chặn lượt 2): **hết**, tôi đáp ở bờ trái xa hồ.
- Hóa Rồng không có cao trào (chặn lượt 2): **phần lớn đã có**, còn T2.
- Thuồng Luồng chênh (chặn lượt 2): **hạ xuống thường**, bot `de` luyện trùm 80%.

## 7. So với mockup (ảnh 14 ở 100%, ảnh 15 ở 33%; thứ tự: mockup trận, game phòng 1, mockup trùm, game Thuồng Luồng)

| Tiêu chí | Mockup | Game (Pixel 3 thật) | Nhận xét |
|---|---|---|---|
| Nhân vật, quái ở 100% | Nét gạch, viền mực, mắt khắc | Như mockup | **Đạt** |
| Phòng thường ở 33% | Biển, bờ, lửa, lưới, thuyền, dày cảnh, nhân vật to | Mỗi phòng một điểm nhấn lớn; cát trống nhiều, nhân vật nhỏ, ít lửa | **Gần đạt** (như lượt 2) |
| Phòng trùm ở 33% | Đầu trùm khổng lồ, sóng, mây, lò | Hồ chữ S đẹp; Thuồng Luồng là dải thân mảnh, đầu nhỏ | **Gần đạt** |
| Hóa Rồng | Rồng nửa màn, mây, chữ HÓA RỒNG, số 450 | Rồng ~1/3 bề ngang, mây cuộn, băng chữ + triện; số nhỏ | **Gần đạt** (lượt 2: chưa đạt) |
| Báo trước, đạn, vò dầu | Vạch son gạch chéo, đĩa hồng/chanh | Như mockup | **Đạt** |
| Thẻ, Miếu, Kết quả | Khung gỗ, triện, bậc | Như mockup | **Đạt** |

## 8. Ảnh dẫn chứng (`bao-cao/anh-2026-10-19-m1-choi-thu-nc1-lan3-p3/`, tất cả từ Pixel 3)

| File | Nội dung |
|---|---|
| `01_tay_p1_tong_quan_1s.jpg` | Phòng 1 chạm tay, 1 khung/s: 100 → 92, sạch phòng, màn thẻ hiện rồi tự đóng |
| `02_tay_p1_the_3_bi_chon_khi_dang_ne.jpg` | 4 khung/s: 3 thẻ hiện đủ → "Chim Lạc Lửa" bị chọn do cú né của tôi (C1) |
| `03_tay_p1_100pct.jpg` | Phòng 1 ở 100%: neo, xương cá, Tôm Binh, vò, sóng |
| `04_tay_mieu_giu_ngon_mo_duoc.jpg` | Miếu: giữ ngón kéo lên → màn Miếu mở ngay khi tới bàn thờ |
| `05_tay_mieu_vay_rong_me_120.jpg` | Sau khi chọn Vảy Rồng Mẹ: 120/120 |
| `06_tay_trum_tong_quan_2s.jpg` | Thuồng Luồng chạm tay, 2 s/khung: Hóa Rồng hàng 2, chết, bảng Hồi sinh |
| `07_tay_trum_hoa_rong_2khung_s.jpg` | Hóa Rồng 2 khung/s: chạm đúp → rồng lao, mây cuộn, đáp ở bờ trái |
| `08_tay_trum_hoa_rong_100pct.jpg` | Hóa Rồng ở 100%: rồng xanh sừng vàng, băng "HÓA RỒNG — quật Thuồng Luồng giữa sóng", số "8" nhỏ |
| `09_tay_trum_bi_tron_tai_bo_ho.jpg` | 1,5 khung/s: tôi trôi lên bờ trái, trùm trồi đúng chỗ, 52 → 32 → 12 → 4 |
| `10_tay_trum_59s_trum_con_1_4.jpg` | Giây 59: tôi 32/100, thanh trùm còn ~1/4 |
| `11_tay_vo_dau_no_trung_minh.jpg` | Vò dầu cháy, vòng đỏ bao quanh tôi, nổ trên người tôi (vò bị nhân vật che) |
| `12_bot_gioi_ca_luot_3s.jpg` | Bot `gioi` cả lượt, 3 s/khung: 10 phòng, 3 lần Hóa Rồng, QUA PHÒNG 10 |
| `13_bot_gioi_ket_qua_nen_phong_khac.jpg` | Bảng QUA PHÒNG 10 trên nền một phòng khác, máu 120/120 (C2) |
| `14_so_mockup_100pct.jpg` | Mockup trận, game phòng 1, mockup trùm, game Thuồng Luồng, ở 100% |
| `15_so_mockup_33pct.jpg` | Cùng 4 hình ở 33% |
