# Chơi thử M1, người chơi 1, lượt 1 làm lại (19/10/2026, 17:14–18:45)

> **Vì sao làm lại.** Chủ dự án hỏi *"sao tao vẫn thấy chạy game trên máy mac??"*. Lượt này **không mở cửa sổ Godot nào trên Mac**:
> trên Mac chỉ chạy `--headless` (mô phỏng bot, kịch bản chạm không ảnh, export APK). Phần có hình định làm trên Pixel 3 (`tools/pixel3.sh`).
> Bản 15:07 (chạy cửa sổ trên Mac) bị thay bằng bản này. Ảnh cũ ở `anh-2026-10-19-m1-choi-thu-nguoi-choi-1-lan1/` chỉ còn để đối chiếu.

Bản: `worktree-lac-long-quan` @ `8ec5b88` cộng các thay đổi chưa commit lúc 17:19 (APK debug tôi export headless lúc 17:19).
Người chơi: nguoi-choi-1, mê game hành động (đã chơi Archero, Soul Knight). Tôi không phải lập trình viên và không sửa file nào.
Ảnh dẫn chứng: `bao-cao/anh-2026-10-19-m1-choi-thu-nc1-lan1-p3/`. Kịch bản chạm: `bao-cao/choi-thu/nc1_l1_*.txt`.

```
Đã tay: 6/10 (tạm)   Đọc được: 6/10 (tạm)   Công bằng khi chết: 6/10   Đẹp/cá tính: 6/10 (tạm)
Nhịp phòng: 13–15 s mỗi phòng (bot, trung vị); c1_01 nhanh hơn hẳn (≈ 9 s)
Độ khó cảm nhận: phòng 1–9 vừa, phòng 1 dễ hơn bản 15:07; Thuồng Luồng vẫn là bức tường (tôi chết ở giây ≈ 30, trùm còn 733/1200)
Lỗi chặn người chơi: 0 đã xác nhận (đứng hình phòng 6 của bản 15:07 chưa kiểm lại được)
Lỗi chặn kiểm thử: 1 (Pixel 3 mất khỏi USB, cả lượt không có ảnh của chính tôi)
Lỗi thường: 6   Lỗi nhỏ: 4
Kết luận: CHƯA ĐẠT (cả ba mục của phiếu 07 §9.7 đều dưới 7)
```

"(tạm)": tôi chưa tự chạm trên máy, nên điểm hình và cảm giác chấm qua ảnh Pixel 3 thật của agent khác (§1). Lượt 2 phải chấm lại trên máy.

## 1. Lượt này bị chặn: Pixel 3 không có trên USB

- 17:14 tôi xếp hàng `giu nguoi-choi-1`. Máy do `gdmt` giữ tới 17:46, rồi `nguoi-choi-2` giữ tới 18:33. 18:33 tới lượt tôi.
- Lúc đó `adb devices` rỗng. `system_profiler SPUSBHostDataType` và `ioreg -p IOUSB` không thấy thiết bị USB nào, tức là cáp bị rút hoặc máy tắt hay hết pin.
  Người chơi 2 ghi máy mất từ khoảng 17:50. Tôi chờ thêm 10 phút (tới 18:43), máy không quay lại. Tôi đã `tha nguoi-choi-1` để khóa không chặn người khác.
- Vì vậy tôi **không** quay video, không chạm tay qua `adb`, không nghe âm thanh. Tôi thay bằng ba nguồn sau:
  1. **Kịch bản chạm của tôi chạy headless** (bỏ các dòng `anh`; dưới `--headless` lệnh `anh` treo). Các dòng `KIỂM` cho máu, vị trí, Long Khí, trạng thái vò dầu.
  2. **Mô phỏng bot headless** `tools/mo_phong.gd`, 20 lượt cho mỗi mức `de`, `trung_binh`, `gioi`, và 20 lượt `hoan_hao --luyen-trum`.
  3. **Ảnh Pixel 3 thật của gdmt (17:13–17:46) và của agent tích hợp (17:10)**, đặt cạnh mockup. Đây là ảnh của người khác.

## 2. Tôi đã chơi gì

| # | Cách chơi | Lệnh (trong `godot/`, luôn `--headless`) | Kết quả |
|---|---|---|---|
| 1 | Tay, phòng 1: đứng bắn, né trái/phải, chọn thẻ 2 | `-- --kich-ban=…/nc1_l1_phong1.txt --seed=5` | 3 quái (bản 15:07 có 5). Sạch phòng, mất 8 máu (bản cũ mất 24). Chọn Sóng Chậm |
| 2 | Tay, phòng vò dầu: đứng cạnh vò trái, né qua lại 25 s | `nc1_l1_vo_dau.txt` + `kiem vo_dau` sau mỗi nhịp, `--seed=5 --phong=3 --bat-tu` | Vò (3,13) bị bắn 1 lần (máu 2 → 1), **không nổ**. Vò (11,6) nguyên. Phòng sạch, 0 lần nổ |
| 2b | Như #2 nhưng `--seed=7 --phong=4` (lệnh cũ) | | Phòng này không có vò dầu nào (`vo_dau = -`). Sơ đồ rút đã đổi |
| 3 | Tay, Miếu: đi thẳng lên bàn thờ, chọn lựa chọn 1 | `nc1_l1_mieu.txt --seed=7 --phong=5` | Vào Miếu đúng, màn chọn hiện. Chọn 1: máu vẫn 100/100, không Thần khí (hồi máu khi đã đầy, như N3 bản cũ) |
| 4 | Tay, Thuồng Luồng, 5 kỹ năng: đứng bắn 1,4 s, né 0,35 s, cứ 3 nhịp gõ đúp | `nc1_l1_trum.txt` (+ `kiem mau/vi_tri/so_dan` mỗi nhịp) `--seed=5 --phong=10 --ky-nang=…` | **Chết ở giây ≈ 30**, trùm còn 733/1200. Máu 100 → 80 → 60 → 40 → 30 → 0, mỗi lần trúng mất 10–30. Long Khí đầy (100) **đúng lúc chết**, nên không Hóa Rồng được lần nào |
| 5 | Đứng yên ở phòng trùm tới chết, bỏ Hồi sinh | `nc1_l1_chet.txt --seed=5 --phong=10` | `hoi_sinh` → `ket_qua`, đúng luồng màn |
| 6 | Bot 20 lượt mỗi mức, dừng ở phòng 11 | `-s res://tools/mo_phong.gd -- --lan=20 --seed=1 --bot=<mức> --dung-phong=11` | §5 |
| 7 | Luyện trùm, bot hoàn hảo | `… --lan=20 --bot=hoan_hao --luyen-trum` | 20/20 hạ, 0 lần trúng, hạ trung vị 55 s |

Không thấy Tinh Anh trong dữ liệu của tôi. Ảnh của gdmt (`21_canh_tinh_anh_bao_truoc_the.jpg`, khung trái) có Tinh Anh viền đỏ kèm dấu trạng thái trên đầu.

## 3. Chấm điểm

### Đã tay: 6/10 (tạm)
- **Tốt.** Ảnh máy thật có đủ số sát thương, "Né!", viền đỏ mép màn khi trúng đòn, màn nhuốm đỏ khi máu thấp (gdmt 20, khung 2–3).
  Vò dầu nổ có chùm tia vàng, số 60 và khói mực, rất "đã" (gdmt 17). Kịch bản #1: thả tay là bắn ngay.
- **Chưa tốt.** (1) **Hóa Rồng vẫn không có cao trào** (ảnh `01_…`, khung 2). Rồng chỉ cao khoảng 1,3 lần Long Quân, không có chữ "HÓA RỒNG",
  nhũ vàng gần như không thấy. Trong mockup_trum, rồng chiếm nửa màn. (2) Ở trận trùm #4, Long Khí lên 63 → 77 → 90 → 100 trong 30 s,
  và đầy đúng lúc tôi chết. Người mới đánh trùm có thể không bao giờ được dùng nút "đã" duy nhất của game.
- Muốn đạt 7 thì phải sửa Hóa Rồng (T1). Chưa chấm được độ trễ chạm và âm thanh trên máy thật.

### Đọc được: 6/10 (tạm)
- **Tốt.** Vạch báo trước gạch son (hình quạt, chữ nhật, vòng) rất rõ trên cát (gdmt 21, khung giữa). Đạn hồng vành mực nổi trên cát và nước.
  Vò dầu khi bắt lửa có bấc cháy và vòng son gạch chéo (gdmt 17). Đây là phần bản cũ thiếu (T5 cũ), nay đã đọc được.
- **Chưa tốt.** (1) **Thuồng Luồng ở ảnh 33% chỉ là một vệt đen mảnh quanh mép hồ chữ nhật** (ảnh `02_…`, gdmt 15). Người mới không biết đầu nó ở đâu,
  sắp trồi chỗ nào. (2) Trên Pixel 3 (logic 270 × 540) còn **dải cát khoảng 90 px dưới hàng đá đáy**, có đá và vũng nước (ảnh `01_…`, khung 2 và 4).
  Trông như đi được nhưng không đi được. (3) gdmt ghi nhân vật mất hình lúc bất tử (gdmt 08, 09). Tôi chưa tự thấy, chỉ ghi lại.

### Công bằng khi chết: 6/10
- **Tốt.** Màn Thua ghi "Bị hạ bởi: Tôm Binh (bắn)" kèm mẹo "Đứng sau đá để chặn đạn" (gdmt 22). Mẹo khớp với cảnh, hơn Archero.
- **Chưa tốt.** (1) **Thuồng Luồng chênh quá xa phần còn lại của chương.** Bot `trung_binh` mất trung bình 28,5 máu ở phòng 10, trong khi phòng 7–9 chỉ mất 2–6.
  `thuong_luong:boi_vong` là nguồn trúng đòn số 1 (40 lần trong 20 lượt). Bot `de` chỉ hạ trùm 2/8 trận (25%). Chính tôi chơi né theo nhịp đều mà chết sau 30 s.
  Mỗi lần trúng mất 20 máu, nên chỉ 5 lần sai là hết lượt. (2) Người chơi 2 thấy Thuồng Luồng phục kích ngay sau Hóa Rồng (40 → rồng → 20 → 0).
  Bản 15:07 của tôi cũng thấy vậy (T2 cũ). Lỗi này chưa được sửa.
- Đứng yên ở phòng trùm thì chết, như vậy là công bằng.

### Đẹp/cá tính (so với mockup và luật bản sắc 06 §0): 6/10 (tạm)
- **Đạt luật bản sắc.** Mọi thứ tôi thấy trong ảnh máy đều in được bằng ván khắc: nét dao, gạch mực, giấy dó, đỏ son, chàm. Không có bloom hay gradient.
  Ở ảnh 100%, nhân vật, Tôm Binh, Cua, vò và tảng đá **ngang mockup** (gdmt 02). Mỏ neo, thuyền bị cắn đôi, hang tối có cột sáng (phòng 9) và Miếu hình hồ lô
  là những điểm nhấn có cá tính thật (gdmt 03). Bản này không còn "nhạt" như bản pixel cũ.
- **Kém mockup ở ảnh 33%, rõ nhất ở phòng trùm** (ảnh `02_…`). mockup_trum có trùm to chiếm 1/3 màn, sóng, mây, lò lửa.
  Phòng Thuồng Luồng trong game là **cái hồ chữ nhật giữa bãi cát** với con rắn mảnh bò quanh mép. Đây là phòng người chơi nhớ nhất của chương, nhưng lại nhạt nhất.
  Các phòng thường ở 33% thì gần đạt: có biển, bờ, điểm nhấn, nhưng ít đạo cụ và lửa hơn mockup_tran. Hóa Rồng cũng thua mockup.
  Tôi hạ từ 7 (bản 15:07) xuống 6 vì lần này so trên màn máy thật, mà phòng trùm với dải cát thừa ở đáy lộ rõ hơn.

## 4. Lỗi chặn

**K1. (Chặn kiểm thử, không chặn người chơi) Pixel 3 `89NX0C3U2` mất khỏi USB từ khoảng 17:50.** Người chịu trách nhiệm: chủ dự án / trưởng nhóm (cắm lại cáp, kiểm pin,
có thể phải bấm lại "Cho phép gỡ lỗi USB"). Luồng **Q** (`tools/pixel3.sh`): `giu` nên báo ngay khi `adb` không thấy máy, để agent khỏi chờ 80 phút trong hàng
rồi mới biết máy không có. Từ khi cấm cửa sổ trên Mac, đây là đường duy nhất để chơi có hình. Mất máy là mọi lượt chơi thử và đo hiệu năng đều đứng.

**C1 cũ (đứng hình vĩnh viễn ở phòng 6, bản 15:07): chưa kiểm lại được.** Lỗi chỉ xảy ra ở chế độ có cửa sổ, nay bị cấm trên Mac. Lượt 2 trên Pixel 3: bot `gioi --seed=7`
chạy hết lượt 3 lần. **A/F**: xin giữ đề xuất chốt "mô phỏng không tiến quá 2 s khi đang PLAYING thì in trạng thái ra log".

## 5. Số liệu bot (headless, 20 lượt mỗi mức, seed 1–20)

| Mức | Qua phòng 10 | Phòng chết trung vị | Máu mất/lượt | Trùm: hạ | Hạ trùm trung vị | Máu mất ở phòng 10 |
|---|---|---|---|---|---|---|
| de | 10% | 7 | 117 | 2/8 (25%) | 36,6 s | 17,8 |
| trung_binh | 45% | 9 | 94 | 9/14 (64%) | 45,3 s | 28,5 |
| gioi | 100% | — | 31 | 20/20 | 49,9 s | 1,4 |
| hoan_hao (luyện trùm) | 100% | — | 0 | 20/20 | 55,4 s | 0 |

- `trung_binh` qua phòng 10 ở **45%**, đúng mép dưới của tiêu chí 45–65% (08 §1 (3)).
- Sơ đồ `c1_01` sạch trong 8,9 s, **lệch quá 30%** so với trung vị bể 14 s (THIET_KE_MAN §7.3). Đây là phòng đầu, nên dễ là có chủ ý, nhưng công cụ vẫn gắn cờ.
- Vò dầu: 46 lần nổ trong 20 lượt `trung_binh` (36 do đạn ta, 10 do đạn quái), 5 lần trúng ≥ 2 quái, 0 lần trúng người chơi. Người chơi 2 đo 0/214 lần trúng người chơi.
  Luật "nổ cả hai phe" (THIET_KE_MAN) chưa bao giờ làm người chơi phải sợ vò.
- Kỹ năng lệch nhiều (02 §13 yêu cầu ±15 điểm %): `kim_da_tia` +42,5, `thuy_song_cham` +32,8, `hoa_chim_lac` +26,4; `tr_hoi_rong` −28,3, `tr_toc_danh` −20.
  Mỗi kỹ năng chỉ có 4–14 lượt nên còn nhiễu, cần 100 lượt mới kết luận được.
- Quái kẹt: 0/895 = 0%. Trường dòng BFS làm tốt.

## 6. Lỗi thường

| # | Lỗi | Dẫn chứng | Luồng | Đề xuất |
|---|---|---|---|---|
| T1 | Hóa Rồng không có cao trào: rồng cỡ người, không có chữ, nhũ vàng không thấy | `01_so_mockup_vs_pixel3_100pt.jpg` khung 1–2; gdmt 12, 13 | **D** (hình rồng), **F** (hiệu ứng, chữ) | Phóng hình rồng ở lớp view (không đổi hitbox): đầu ≥ 2,5 lần Long Quân, thân uốn S dài. Băng chữ "HÓA RỒNG" in khắc 0,6 s, nhũ vàng (≤ 5% diện tích) |
| T2 | Thuồng Luồng chênh độ khó: phòng 10 chiếm phần lớn máu mất; 20 máu mỗi đòn; người né đều chết sau 30 s | §2 #4, §5 | **B** (nhịp đòn trùm), **C** (sát thương) | Đòn bơi vòng còn 12–14 máu, hoặc khoảng nghỉ ≥ 1,2 s giữa hai đòn có hitbox thân. Mục tiêu: `de` hạ trùm ≥ 40%, `trung_binh` mất ≤ 20 máu ở phòng 10 |
| T3 | Sau Hóa Rồng bị thả cạnh trùm và bị đánh ngay (bản 15:07, người chơi 2 xác nhận lại) | báo cáo người chơi 2 §4.1 | **C**, **B** | Hết Hóa Rồng ở phòng trùm: đẩy người chơi lùi 24–32 px khỏi trùm, hoặc bất tử 1,0 s thay vì 0,4 s |
| T4 | Phòng Thuồng Luồng nhạt nhất chương: hồ chữ nhật giữa cát, trùm mảnh, ảnh 33% không thấy trùm | `02_so_mockup_vs_pixel3_33pt.jpg`; gdmt 14, 15 | **G** (hình phòng `c1_phu`), **D** (hình trùm) | Hồ hình tự nhiên, chiếm ≥ 1/3 phòng, có sóng Đông Sơn và bọt bờ. Đầu Thuồng Luồng to ≥ 1,5 lần hiện tại, có mang đỏ son. Thân để vệt sóng mực khi bơi. Gầm nổi đầu trận 1 s cho người chơi nhìn rõ |
| T5 | Trên Pixel 3, dải cát 90 px dưới hàng đá đáy trông như đi được | `01_…` khung 2 và 4 | **F** (khung view), **D2** | Phủ mực hoặc giấy tối vùng ngoài phòng. Hoặc kéo HUD dưới (bánh xe Ngũ hành, thông tin) xuống đó |
| T6 | Tay chơi gần như không bao giờ làm nổ vò dầu (25 s đứng cạnh vò, 0 lần nổ); vò không bao giờ trúng người chơi | §2 #2, §5 | **A** (`select_aim`), **G** (vị trí vò) | Tự ngắm ưu tiên vò khi có ≥ 1 quái trong 28 px của vò. Đặt vò trên lối quái đi theo trường dòng. Nếu muốn "nổ cả hai phe" có nghĩa, Tôm Binh nên bắn vỡ vò khi người chơi đứng cạnh |

## 7. Lỗi nhỏ

| # | Lỗi | Luồng | Đề xuất |
|---|---|---|---|
| N1 | Miếu vẫn cho chọn hồi máu khi máu đầy 100/100 (§2 #3) | **F** / **C** | Máu đầy thì thay bằng lựa chọn khác, hoặc làm mờ kèm chữ "máu đã đầy" |
| N2 | Kịch bản ghi `--seed=7 --phong=4` cho phòng vò dầu giờ rút phòng khác. Kịch bản phụ thuộc thứ tự rút sơ đồ | **Q** (`tests/kich_ban/README.md`) | Thêm cờ `--so-do=c1_03` cho kịch bản, để không gãy khi bể sơ đồ đổi |
| N3 | Kịch bản không có `kiem so_do` (id sơ đồ của phòng hiện tại), nên chơi headless không biết đang ở phòng nào | **A** (`script_input.gd`) | Thêm mục `so_do` vào `check_value` |
| N4 | Lệnh `anh` treo dưới `--headless` (người chơi 2 cũng gặp). Từ khi cấm cửa sổ trên Mac, đây là cách duy nhất để chạy kịch bản lúc mất máy | **F** / **Q** | Dưới headless, `anh` in "bỏ qua (headless)" rồi chạy tiếp |

## 8. So với mockup (ảnh `01_…` 100%, `02_…` 33%)

| Tiêu chí | Mockup | Game (Pixel 3 thật) | Nhận xét |
|---|---|---|---|
| Nhân vật, quái ở 100% | Nét gạch, viền mực, mắt khắc | Như mockup | **Đạt** |
| Phòng thường ở 33% | Biển, bờ, lửa, lưới, thuyền, dày cảnh | Có biển, bờ, điểm nhấn lớn; ít lửa và đạo cụ hơn | **Gần đạt** |
| Phòng trùm ở 33% | Trùm to, sóng, mây, lò | Hồ chữ nhật, trùm mảnh | **Chưa đạt** |
| Hóa Rồng | Rồng chiếm nửa màn, chữ HÓA RỒNG | Rồng cỡ người, không chữ | **Chưa đạt** |
| Báo trước, đạn, vò dầu nổ | Vạch son gạch chéo, đĩa hồng | Như mockup | **Đạt** |
| Thẻ, Kết quả | Khung gỗ, triện, bậc | Như mockup, có bánh xe Ngũ hành | **Đạt** |

## 9. Việc nên làm trước lượt 2

1. Chủ dự án / trưởng nhóm: cắm lại Pixel 3 (K1). Q: `giu` báo ngay khi không thấy máy.
2. D/F: Hóa Rồng có cao trào (T1). G/D: phòng Thuồng Luồng và hình trùm (T4). F: che dải cát thừa (T5).
3. B/C: hạ độ khó Thuồng Luồng cho người mới và chỗ đứng sau Hóa Rồng (T2, T3). Chạy lại `mo_phong` mức `de`/`trung_binh`.
4. A/G: vò dầu nổ được khi chơi tay (T6).
5. Lượt 2 trên Pixel 3: chạy lại `nc1_l1_*.txt` có ảnh, quay `screenrecord` bot `gioi --seed=7` cả lượt (kiểm lại C1), tự chạm tay qua `adb` để chấm độ trễ, bật âm lượng media để chấm âm.
