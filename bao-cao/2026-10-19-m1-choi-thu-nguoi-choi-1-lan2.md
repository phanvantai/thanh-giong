# Chơi thử M1, người chơi 1, lượt 2 (19/10/2026, 21:01–21:20), trên Pixel 3 thật

> **Không chạy game có cửa sổ trên Mac.** Lượt này mọi hình, chạm và video đều làm trên **Pixel 3 thật** (`89NX0C3U2`) qua
> `godot/tools/pixel3.sh`. Trên Mac tôi chỉ chạy `--headless` (`tools/mo_phong.gd`). Lúc viết báo cáo, tiến trình Godot có cửa sổ duy nhất
> trên Mac là `/Users/november/Developer/mistmarch/build/Mistmarch.app`. Đó là một dự án khác, đã mở từ 19:49, trước lượt này, và tôi không đụng tới.
> Godot đang chạy headless (`campaign_bot.gd`) cũng thuộc một agent khác.

Bản: APK debug build lúc 20:18 (agent thiết bị Q build và cài). Sau giờ đó không có file `.gd/.tscn/.png/.json` nào của game đổi,
chỉ có `tests/kich_ban/*.txt`. Người chơi: nguoi-choi-1, mê game hành động (đã chơi Archero, Soul Knight). Tôi không phải lập trình viên và không sửa code.
Giữ máy: `giu nguoi-choi-1 15` từ 21:01:30 tới 21:14 (`tha` ngay sau đó). Máy cắm sạc, lúc bắt đầu `throttle=1`, vỏ 40,6 °C.
Ảnh: `bao-cao/anh-2026-10-19-m1-choi-thu-nc1-lan2-p3/` (13 JPG). Script chạm: `bao-cao/choi-thu/nc1_l2_*.sh`.

```
Đã tay: 6/10   Đọc được: 7/10   Công bằng khi chết: 5/10   Đẹp/cá tính: 7/10
Nhịp phòng: ~14–15 s mỗi phòng (bot); phòng 1 nhanh (~8 s)
Độ khó cảm nhận: phòng 1–3 GẮT với người mới (tôi mất 32 máu trong 4 s đầu phòng 1, chết ở phòng 3 sau 2:20);
                 Thuồng Luồng vẫn là bức tường (chết ở 0:42, trùm còn ~1/3 máu; đòn kết liễu 28 → 0 trong < 1 s)
Lỗi chặn: 3 (Thuồng Luồng chênh, Hóa Rồng xong bị thả ngay chỗ trùm trồi, Hóa Rồng không có cao trào)
Lỗi thường: 5   Lỗi nhỏ: 4
Kết luận: CHƯA ĐẠT (07 §9.7: "Công bằng" và "Đã tay" dưới 7, còn lỗi chặn). Hình đã lên 7 và tiến bộ rõ so với lượt 1.
```

**Giới hạn của cách chơi.** "Chạm tay" ở đây là lệnh `adb shell input swipe/tap`. Tôi gửi lệnh rồi mới xem ảnh, nên
**né theo nhịp, không né theo mắt** như người cầm máy. Vì vậy số máu mất trong lượt tay của tôi **cao hơn** một người thật có phản xạ.
Tôi đối chiếu với bot headless (§5) để tách hai thứ: lỗi do game và lỗi do cách chạm của tôi.

## 1. Tôi đã chơi gì (tất cả trên Pixel 3)

| # | Cách chơi | Lệnh | Kết quả |
|---|---|---|---|
| 1 | **Tay, một lượt từ phòng 1, không bất tử**: vừa vào trận là kéo né trái/phải theo nhịp 1,2 s; xem ảnh rồi kéo dần tới cửa; chọn thẻ bằng chạm | `nc1_l2_tay_luot.sh tay_p1 110 9 --seed=5`, rồi `nc1_l2_tay_lenh.sh` (vuot/cham) | **Phòng 1: 100 → 68 trong 4 s đầu** (4 viên đạn Tôm Binh, mỗi viên 8). Phòng 2 (4 Tôm Binh + Ốc Con, lưới, vò): tôi đứng yên tự đánh ~40 s, máu còn **14/100**. Chọn Chim Lạc Lửa. **Chết ở phòng 3 "Thuyền Bị Nuốt" lúc 2:20**, 11 quái. Màn Thua: "Bị hạ bởi: Tôm Binh (bắn)" |
| 2 | **Tay, Thuồng Luồng**, có build giữa lượt (Đá Tia, Sóng Chậm, Lửa Thiêu, Chí Mạng), Long Khí 50, không bất tử. Mỗi nhịp đứng bắn 1,2 s rồi né 0,4 s, cứ 3 nhịp chạm đúp | `nc1_l2_tay_luot.sh tay_trum 90 32 --seed=5 --phong=10 --long-khi=50 --ky-nang=…` | Máu 100 → 92 → 72 → 52 → 44 (**Hóa Rồng bằng chạm đúp ở ~giây 35**) → 36 → 28 → **0 ở giây 42**. Trùm còn ~1/3. Màn Thua: "Thuồng Luồng (bơi vòng)" |
| 3 | **Tay, Hóa Rồng**: Long Khí 100, bất tử, chạm đúp một lần | `… --seed=5 --phong=10 --long-khi=100 --bat-tu`, `cham_dup 135 330` | Rồng ra ngay, đúng luật chạm đúp. Rồng lao từ chân màn vào trùm trong ~2 s, có chùm vàng ở đầu, băng "HÓA RỒNG" + triện TRỪ YÊU ở đáy màn. **Hết rồng: Long Quân đứng ngay mép hồ chỗ trùm, vòng đỏ báo trước hiện dưới chân, trùm trồi lên kèm vòng đạn hồng** |
| 4 | **Tay, vò dầu**: phòng 3, bất tử, kéo chéo lên trái 1,55 s như `vo_dau.txt`, rồi đứng tự đánh | `… --seed=5 --phong=3 --bat-tu` | Phòng sạch sau ~15 s. **Không vò nào nổ**: tôi đứng thấp hơn kịch bản (kéo bằng adb đi ngắn hơn `keo` của kịch bản) nên đạn tự ngắm đi thẳng vào quái |
| 5 | **Bot `gioi --seed=7 --toc=2`, cả lượt** (kiểm lại lỗi "đứng hình phòng 6" C1 của bản 15:07) | `nc1_l2_bot_quay.sh bot_gioi7 150 150 --tu-dong=gioi --seed=7 --toc=2`, quay 150 s | **"QUA PHÒNG 10"**, thời gian trận 3:35, 54 quái, 163 vỏ sò, máu còn 77/100. **Không đứng hình**: C1 không tái hiện. Giữa trận Android hiện thông báo **"Phone is getting warm"** đè lên HUD |
| 6 | Mô phỏng headless trên Mac: 20 lượt mỗi mức `de/trung_binh/gioi` (`--dung-phong=11`), cộng `--luyen-trum` cho `de` và `trung_binh` | `-s res://tools/mo_phong.gd` | §5 |

Miếu: lượt này tôi không tự vào Miếu (máy chỉ giữ 15 phút, và lượt tay của tôi chết ở phòng 3). Agent thiết bị đã chạm Miếu bằng tay trên máy
(`anh-2026-10-19-pixel3-lan2/tay_mieu_man_sau_chon_than_khi.jpg`: Thần khí Vảy Rồng Mẹ, máu 100 → 120). Bot `gioi` đi qua Miếu hồ lô ở phòng 5 (ảnh 11).

## 2. Chấm điểm

### Đã tay: 6/10 (giữ như lượt 1)
- **Tốt, cảm nhận trên máy thật.** Kéo là chạy ngay, nhả là đứng bắn ngay, không trôi. Chim Lạc Lửa bay ra kèm số sát thương. Số nổi, "Né!", viền đỏ khi trúng đòn đều có.
  Chạm đúp ra Hóa Rồng **lần nào cũng ăn**. Màn chọn thẻ hiện nhanh và đẹp (ảnh 02).
- **Chưa tốt.**
  1. **Hóa Rồng vẫn chưa có cao trào** (ảnh 08, 09, 12). Rồng nước chỉ to khoảng 1,5–2 lần Long Quân và lao 2 s ở nửa dưới phòng.
     Trong `mockup_trum`, rồng uốn chữ S chiếm nửa màn, có mây cuộn và số 450. Lượt này đã có băng chữ "HÓA RỒNG" kèm triện, nên khá hơn lượt 1, nhưng thân rồng vẫn nhỏ.
  2. **Hóa Rồng xong bị phạt ngay** (ảnh 09, hàng 3). Rồng tan, Long Quân đứng ngay chỗ Thuồng Luồng sắp trồi. Vòng đỏ hiện dưới chân, trùm trồi lên kèm vòng đạn.
     Khoảnh khắc "đã" nhất game kết thúc bằng việc phải chạy thoát thân. Lỗi này lượt 1 tôi đã báo (T3), giờ vẫn còn.
  3. Mới vào phòng 1 đã ăn 4 viên trong 4 s (ảnh 01). Người mới chưa kịp thấy mình "mạnh" thì đã mất 1/3 máu.

### Đọc được: 7/10 (lượt 1: 6)
- **Tốt.** Ảnh 05, 06 và 33%: **Thuồng Luồng nay đọc được**. Đầu to, mang vây đỏ son, thân đốt đen vảy khắc, hồ hình tự nhiên chữ S có xoáy ở giữa.
  Nhìn là biết đầu nó ở đâu. Vạch báo trước hình quạt son gạch chéo và vòng đỏ dưới chân rất rõ trên cát. Đạn hồng và đạn chanh có viền nổi trên cả cát lẫn nước.
  Vò dầu đen có đai đỏ, nhìn khác hẳn vò đất thường (ảnh 03). Màn Thua nói đúng đòn và cho một mẹo khớp với cảnh.
- **Chưa tốt.** (1) Đòn kết liễu trùm (ảnh 06): vòng đỏ dưới chân chỉ hiện **~0,75 s** rồi trùm trồi lên và **hai cú trúng liền nhau** (28 → 8 → 0).
  Tôi đọc được vòng đỏ, nhưng không biết là còn có cú thứ hai. (2) Dải nền tối 60–85 px logic dưới tường đáy vẫn còn. Vệt đỏ "trúng đòn" ở góc màn có lúc vẽ
  **vào dải thừa này** (ảnh 01, 03, 09), tách khỏi phòng.

### Công bằng khi chết: 5/10 (lượt 1: 6)
- **Tốt.** Cả hai lần chết, màn Thua đều ghi đúng: "Tôm Binh (bắn)", kèm mẹo "kéo ngang để lách giữa hai viên". Lần còn lại ghi "Thuồng Luồng (bơi vòng)",
  kèm mẹo "nấp sau mỏm đá nhô ra hai bên vách". Phần này hơn Archero.
- **Chưa tốt.**
  1. **Khoảng cách độ khó giữa người mới và người chơi vừa quá lớn** (§5). Bot `de` chỉ qua phòng 10 ở **10%** và hạ trùm **2/16 (12%)**.
     Bot `trung_binh` qua phòng 10 ở **90%** (lượt 1: 45%), vượt xa khoảng 45–65% của 08 §1 (3). Như vậy tầng giữa đã dễ hơn hẳn, nhưng người mới vẫn chết ở Thuồng Luồng.
     Ở mọi mức trừ `gioi`, phòng 10 chiếm phần máu mất lớn nhất (26 máu với `de` và `trung_binh`).
  2. **Đòn trồi lên của Thuồng Luồng trúng hai lần trong < 1 s** (ảnh 06: 28 → 8 khi trồi, rồi vòng đạn hồng → 0).
     Người chơi đã trúng thì phải có khoảng bất tử đủ để thoát vòng đạn.
  3. **Sau Hóa Rồng, người chơi bị thả ngay cạnh chỗ trùm trồi** (ảnh 09). Người né đúng mọi thứ trước đó vẫn bị phạt chỉ vì vừa dùng kỹ năng.
  4. Phòng 2 có **4 Tôm Binh** bắn từ ba hướng, đứng tự đánh thì mất 38 máu (ảnh 02). Bot `de` cũng mất 16,8 máu ở phòng 2 và 22,7 ở phòng 3, tức phòng 2–3 nặng hơn phòng 7–9 (~8).
     Đường độ khó đang **đi ngược**: đầu chương khó hơn giữa chương.

### Đẹp/cá tính (so với mockup và luật bản sắc 06 §0): 7/10 (lượt 1: 6)
- **Đạt luật bản sắc.** Mọi thứ tôi thấy trên màn 1080 × 2160 đều in được bằng ván khắc: nét dao, giấy dó, mực, chàm, son, nghệ.
  Không thấy bloom hay gradient nào. Đạn chanh và đạn hồng là màu dành riêng cho đạn (HUONG.md, 06 §2), nên đúng luật.
- **Ảnh 100% (ảnh 12, khung 2): phòng 3 "Thuyền Bị Nuốt" ngang mockup_tran**: hai nửa thuyền bị cắn, vò dầu đai đỏ, Tôm Binh, Chim Lạc Lửa, bọt bờ.
  Ảnh 11 cho thấy cả lượt **mỗi phòng một hình**: mỏ neo, xương cá, thuyền, Miếu hồ lô lát đá, đá vòng quanh vỏ sò, cầu đá giữa hai vũng, hang đá có cột sáng, cọc đáy chữ V, hồ Thuồng Luồng.
  Đây đúng là "có cá tính, có đặc điểm nổi bật" như chủ dự án muốn. Bản pixel cũ không có được điều này.
- **Còn kém mockup** (ảnh 12, 13):
  1. **Hóa Rồng**: mockup rồng to nửa màn, có mây cuộn Đông Sơn và số 450. Game: rồng nhỏ, không mây, số nhỏ.
  2. **Phòng trùm ở 33%**: hồ đẹp hơn lượt 1 nhiều, nhưng ngoài hồ là cát trống, chỉ có lưới và hai mỏm đá. Mockup_trum có lò lửa, sóng, mây.
  3. **Mockup_tran dày cảnh hơn**: có lửa đuốc, hiệu ứng "Cháy", số 142 to. Phòng game thường thưa hơn, nhất là phòng 1.
  4. Dải tối thừa dưới đáy (60–85 px logic) chiếm ~12% màn mà không có gì. Mockup dùng chỗ này cho băng chữ và chân cảnh.

## 3. Lỗi chặn

| # | Lỗi | Dẫn chứng | Luồng | Đề xuất cụ thể |
|---|---|---|---|---|
| K1 | **Thuồng Luồng chênh quá xa với người mới**: bot `de` hạ trùm 12%, `trung_binh` 95%. Tay tôi chết ở 0:42 (lượt 1 chết ở 0:30), trùm còn ~1/3 | §5, ảnh 05–07 | **B** (nhịp đòn `data/trum/`), **C** (sát thương, `mo_phong`) | Đòn `boi_vong` (nguồn trúng số 1 ở mọi mức: 33 / 43 / 115 lần) giảm từ 20 xuống 12–14 máu, hoặc có ≥ 1,2 s nghỉ giữa hai đòn có hitbox thân. Mục tiêu: `de --luyen-trum` hạ ≥ 40%. Song song, làm phòng 1–6 khó hơn chút để `trung_binh` về lại 45–65% (đang 90%) |
| K2 | **Hóa Rồng xong bị thả ngay chỗ trùm trồi**, vòng đỏ hiện dưới chân, trùm trồi kèm vòng đạn (T3 lượt 1, chưa sửa) | ảnh 09 hàng 3 | **C** (`skill_effects.gd`, kết thúc rồng), **B** (chọn điểm trồi) | Hết Hóa Rồng: trả Long Quân về **chỗ lúc bắt đầu** Hóa Rồng hoặc đẩy lùi ≥ 32 px khỏi trùm, và cho bất tử 1,0 s. B: đòn trồi không chọn điểm trong 40 px quanh người chơi ở 1,5 s đầu sau Hóa Rồng |
| K3 | **Hóa Rồng không có cao trào**: rồng to ~1,5–2 lần Long Quân, lao 2 s ở nửa dưới phòng; mockup rồng chiếm nửa màn | ảnh 08, 12 (khung 3 và 4) | **D** (hình rồng), **F** (`scripts/view/`, cách vẽ đường rồng) | Chỉ phóng ở lớp view (hitbox giữ nguyên): đầu rồng ≥ 2,5 lần Long Quân, thân uốn S dài ≥ 1/2 chiều cao phòng, mây cuộn Đông Sơn ở đầu và đuôi, số sát thương cỡ 2× khi trúng trùm. Nhũ vàng ≤ 5% diện tích |

## 4. Lỗi thường

| # | Lỗi | Dẫn chứng | Luồng | Đề xuất |
|---|---|---|---|---|
| T1 | Đòn trồi lên của Thuồng Luồng trúng **hai lần trong < 1 s** (thân trồi −20, rồi vòng đạn), không có khoảng bất tử sau cú đầu | ảnh 06 (28 → 8 → 0) | **A** (bất tử sau trúng đòn), **B** | Sau một cú trúng ≥ 15 máu: bất tử ≥ 0,6 s. Hoặc vòng đạn trồi bắt đầu ngoài bán kính thân 16 px |
| T2 | Đường độ khó đi ngược: phòng 2–3 nặng hơn phòng 7–9 (bot `de` mất 16,8 / 22,7 máu ở p2/p3, so với ~8 ở p7–9). Tay tôi mất 32 máu trong 4 s đầu phòng 1, còn 14 máu sau phòng 2 | §5; ảnh 01, 02 | **G** (`data/phong/`, số quái theo cấp), **C** | Phòng 2–3 tối đa 3 Tôm Binh (đang 4). Tôm Binh có khoảng chờ 0,8–1,0 s trước phát bắn đầu khi người chơi vừa vào phòng |
| T3 | Vò dầu vẫn **0 lần nổ trúng người chơi** ở mọi mức (`de` 75 lần nổ, `trung_binh` 59, `gioi` 51). Trên máy, tay tôi cũng không làm nổ được vò nào. Luật "nổ cả hai phe" chưa tạo ra cảm giác sợ vò | §1 #4; §5; ảnh 10 | **G** (đặt vò trên lối quái đi), **B** (Tôm Binh nhắm vò khi người chơi đứng cạnh) | Đặt ≥ 1 vò trên lối mà trường dòng BFS đưa quái tới người chơi. Tôm Binh ưu tiên bắn vò khi người chơi ở trong 28 px của vò |
| T4 | Thông báo Android **"Phone is getting warm"** bật lên đè HUD giữa lượt bot (máy đang sạc). Agent thiết bị đo được throttle 4 và khựng vào phòng Thuồng Luồng 222–419 ms | ảnh 11 hàng 3; `2026-10-19-m1-pixel3-lan2.md` §2 | **D/F** (giảm tải GPU), **A** (nạp trước phòng 10) | Theo báo cáo thiết bị: nén VRAM, nạp trước nền phòng trùm khi cửa phòng 9 mở. Đo lại khi rút sạc |
| T5 | Dải nền tối thừa 60–85 px logic dưới tường đáy trên màn 18:9. Vệt đỏ "trúng đòn" và băng chữ HÓA RỒNG vẽ vào đó, tách khỏi trận | ảnh 01, 03, 08, 09 | **F** (`scripts/view/`), **D** | Vẽ chân cảnh in khắc (đá, sóng Đông Sơn) phủ kín dải này. Vệt đỏ góc màn neo theo khung phòng, không theo khung màn. Băng HÓA RỒNG có thể giữ ở đáy như mockup, nhưng phải đè lên chân cảnh, không nằm trên nền trống |

## 5. Số liệu bot headless (Mac, `--headless`, 20 lượt mỗi mức, seed 1–20)

| Mức | Qua phòng 10 | Máu mất/lượt | Trùm: hạ | Hạ trùm trung vị | Máu mất ở phòng 10 | Lượt 1 (qua p10) |
|---|---|---|---|---|---|---|
| de | **10%** | 122 | 2/16 (12%) | 44,8 s | 26,0 | 10% |
| trung_binh | **90%** | 79 | 18/19 (95%) | 51,4 s | 26,4 | 45% |
| gioi | 100% | 13 | 20/20 | 50,4 s | 0,4 | 100% |
| de `--luyen-trum` (máu đầy, build ngẫu nhiên) | 50% | 90 | 10/20 | 53,5 s | 89,7 | — |
| trung_binh `--luyen-trum` | 100% | 37 | 20/20 | 62,0 s | 37,1 | — |

- Máu mất theo phòng (`de`): p1 4,8 · **p2 16,8 · p3 22,7** · p4 7,8 · p6 20,4 · p7–9 ~8 · **p10 26,0**.
- Bị trúng nhiều nhất (`de`): `tom_binh:ban` 85, `oc_con:cham` 54, `oc_muon_hon:cham` 35, `thuong_luong:boi_vong` 33.
- Quái kẹt: 0–0,22%. Trường dòng BFS vẫn tốt.
- Vò dầu: nổ trúng người chơi **0** lần ở cả ba mức.
- Lệch kỹ năng: ở `trung_binh`, `tr_chi_mang` −30 điểm % (5 lượt), `thuy_ran_nuoc` −12. Mẫu còn nhỏ, chỉ ghi lại để C xem.

## 6. Lỗi nhỏ

| # | Lỗi | Luồng | Đề xuất |
|---|---|---|---|
| N1 | Ở phòng 1, nhiều khả năng màn Chọn kỹ năng đã nhận **một cú chạm đúp còn sót từ lúc đánh** (nhịp né của tôi chạm đúp ở (135,330), nằm giữa thẻ 2 và thẻ 3) và chọn thẻ thay tôi. Tôi chưa chủ động chọn gì: ảnh 01 cuối hàng 2 có ba thẻ hiện, rồi ở ảnh chụp sau đó thẻ đã được chọn và cửa đã mở. Người thật vừa đánh xong cũng hay chạm theo quán tính như vậy | **F** (`scripts/ui/`) | Khóa chạm 0,4–0,5 s sau khi **thẻ cuối** lật xong, không tính từ lúc màn hiện. Bỏ mọi chạm đã bắt đầu trước khi màn mở |
| N2 | HUD: biểu tượng "×2" vẫn sát chữ "Biển Đông" (agent thiết bị báo, tôi thấy lại ở ảnh 02, 08) | **F** | Dời biểu tượng sang trái thanh Long Khí |
| N3 | Khởi động tới khi nhận chạm mất ~5–8 s. Chạm gửi trong 5 s đầu bị mất, nên script của tôi phải chờ 8 s | **A/F** | Theo báo cáo thiết bị (07 §10 ≤ 3 s) |
| N4 | Sau khi chết ở phòng 10, bảng "Hồi sinh? 30 Ngọc" vẫn hiện nút mờ dù tôi có 0 Ngọc. Người mới thấy một nút không bấm được ngay lúc đang bực | **F** | Có 0 Ngọc thì bỏ qua bảng và vào thẳng màn Thua, hoặc chỉ hiện "Thôi" kèm dòng gợi ý |

## 7. So với mockup (ảnh 12 ở 100%, ảnh 13 ở 33%)

| Tiêu chí | Mockup | Game (Pixel 3 thật) | Nhận xét |
|---|---|---|---|
| Nhân vật, quái ở 100% | Nét gạch, viền mực, mắt khắc | Như mockup | **Đạt** |
| Phòng thường ở 33% | Biển, bờ, lửa, lưới, thuyền, dày cảnh | Mỗi phòng một hình, điểm nhấn lớn rõ; ít lửa và hiệu ứng hơn | **Gần đạt** (lượt 1: gần đạt) |
| Phòng trùm ở 33% | Trùm to, sóng, mây, lò | Hồ chữ S tự nhiên, Thuồng Luồng đầu to vây son; ngoài hồ còn trống | **Gần đạt** (lượt 1: chưa đạt) |
| Hóa Rồng | Rồng nửa màn, mây, chữ HÓA RỒNG | Có chữ + triện; rồng nhỏ, không mây | **Chưa đạt** |
| Báo trước, đạn, vò dầu | Vạch son gạch chéo, đĩa hồng/chanh | Như mockup | **Đạt** |
| Thẻ, Kết quả | Khung gỗ, triện, bậc | Như mockup, có bánh xe Ngũ hành | **Đạt** |

## 8. Ảnh dẫn chứng (`bao-cao/anh-2026-10-19-m1-choi-thu-nc1-lan2-p3/`, tất cả từ Pixel 3)

| File | Nội dung |
|---|---|
| `01_tay_p1_mat_32_mau_4s_dau.jpg` | Video tay phòng 1, 2 khung/s: 100 → 92 → 84 → 76 → 68 trong 4 s đầu; cuối hàng 2 là màn chọn thẻ |
| `02_tay_p2_dung_yen_con_14_mau.jpg` | Hết phòng 2 sau khi đứng tự đánh: 14/100, màn Chọn kỹ năng (Lửa Thiêu / Thủy Độn / Chim Lạc Lửa) |
| `03_tay_p3_thuyen_vo_dau_14_mau.jpg` | Phòng 3 "Thuyền Bị Nuốt": thuyền bị cắn đôi, vò dầu đai đỏ, Chim Lạc Lửa |
| `04_tay_p3_thua_tom_binh.jpg` | Màn THUA phòng 3, 2:20: "Bị hạ bởi: Tôm Binh (bắn)" + mẹo |
| `05_tay_trum_tong_quan_3s.jpg` | Trận Thuồng Luồng chạm tay, 3 s một khung: máu tụt, Hóa Rồng ở hàng 2 khung 2, chết |
| `06_tay_trum_don_ket_lieu_28_ve_0.jpg` | 4 khung/s: vòng đỏ dưới chân ~0,75 s → trùm trồi (28 → 8) → vòng đạn → 0 |
| `07_tay_trum_thua_boi_vong_42s.jpg` | Màn THUA phòng 10, 0:42: "Thuồng Luồng (bơi vòng)" + mẹo nấp sau mỏm đá |
| `08_tay_hoa_rong_cham_dup_rong_nho.jpg` | Ngay sau chạm đúp: rồng nhỏ ở chân phòng, băng HÓA RỒNG + triện ở dải đáy |
| `09_tay_hoa_rong_xong_trum_troi_duoi_chan.jpg` | 3 khung/s: rồng lao vào trùm (hàng 2), tan; hàng 3 vòng đỏ dưới chân Long Quân, trùm trồi kèm vòng đạn |
| `10_tay_vo_dau_khong_no.jpg` | Phòng vò dầu chơi tay: đầu phòng / giữa phòng / sạch phòng, không vò nào nổ |
| `11_bot_gioi_seed7_ca_luot_toc2.jpg` | Bot `gioi --seed=7 --toc=2` cả lượt, 6 s một khung: 10 phòng khác hình, "Phone is getting warm", QUA PHÒNG 10 |
| `12_so_mockup_100.jpg` | mockup_tran · phòng 3 trên máy · mockup_trum · Hóa Rồng trên máy (100%) |
| `13_so_mockup_33.jpg` | Như trên ở 33% |

Video gốc (mp4, không đưa vào repo): `/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad/p3/`
`tay_p1.mp4`, `tay_trum.mp4`, `tay_rong.mp4`, `tay_vo.mp4`, `bot_gioi7.mp4`.

## 9. Việc nên làm trước lượt 3

1. **B/C**: K1 (độ khó Thuồng Luồng) và T1 (hai cú trúng liền nhau). Sau đó chạy lại `mo_phong` cho `de` và `trung_binh`, kể cả `--luyen-trum`.
2. **C/B**: K2. Hóa Rồng xong phải trả người chơi về chỗ an toàn.
3. **D/F**: K3. Rồng to, có mây. Thêm T5: chân cảnh cho dải đáy.
4. **G/C**: T2. Phòng 2–3 nhẹ đi, phòng 7–9 nặng lên, đưa `trung_binh` về 45–65%.
5. **G/B**: T3. Vò dầu phải có lúc làm người chơi sợ.
6. Lượt 3: tôi muốn chơi tay bằng **người thật cầm máy** (chủ dự án), hoặc có công cụ né theo hình (vd. `pixel3.sh` đọc vị trí đạn từ log `--log-hieu-nang`). Né mù theo nhịp làm điểm "Công bằng" bị kéo xuống một phần vì cách chạm của tôi.
