# Chơi thử M1: người chơi 2, lượt 3 (19/10/2026, 23:10–23:30), trên Pixel 3 thật

> **Lượt này không mở cửa sổ Godot nào trên Mac.** Không dùng `--always-on-top`, không `--write-movie`, không mở editor.
> Trên Mac tôi chỉ chạy `--headless`: `tools/mo_phong.gd` (60 lượt bot) và phần `kiem` của một kịch bản chạm. Mọi thứ cần **nhìn** đều lấy từ
> **Pixel 3 thật** (`89NX0C3U2`). Có hai nguồn: ảnh và video của luồng Q (`bao-cao/anh-2026-10-19-pixel3-lan3/`, báo cáo `2026-10-19-m1-pixel3-lan3.md`),
> và lượt máy riêng của tôi. Tôi gọi `pixel3.sh giu nguoi-choi-2 10`, phải chờ người chơi 1 rồi tới gdmt3, và nhận máy lúc **23:23:26**.
> Tôi gọi `tha` lúc **23:26:21**, tức giữ máy khoảng 3 phút.
>
> **Cửa sổ chủ dự án đang thấy trên Mac không phải Lạc Long Quân.** Lúc 23:13 và 23:29 tôi chạy `ps`. Trên Mac chỉ có hai tiến trình Godot:
> - pid **70620** `/Users/november/Developer/mistmarch/build/Mistmarch.app`. Đây là một **dự án khác (Mistmarch)**, mở từ 19:49 và **có cửa sổ**.
>   Không agent nào của Lạc Long Quân mở nó, và tôi không đụng tới nó.
> - pid **18791** `Godot --headless … mo_phong.gd -- --lan=1 --phut=0.5 --seed=3 --kiem-phat-lai`. Tiến trình này **không có cửa sổ**, do agent khác chạy từ 21:40.
>   Lệnh chỉ mô phỏng 0,5 phút mà đã chạy 1 giờ 48 phút, nên nhiều khả năng bị treo (luồng C/Q nên xem lại rồi tắt).

**Bản thử**: APK debug build lúc 22:33 (Q build). Sau giờ đó không file `.gd/.json/.png/.tscn` nào đổi, nên máy chạy đúng mã hiện tại.
**Người chấm**: người chơi 2. Tôi mới chơi game mobile, không phải lập trình viên, và không sửa code.
**Ảnh**: `bao-cao/anh-2026-10-19-m1-choi-thu-nc2-lan3-p3/` (15 JPG). **Kịch bản**: `bao-cao/choi-thu/nc2_l3_nguoi_moi.txt` (mới) và `nc2_l1_thuong_luong_b.txt` (dùng lại).
Video gốc (`p6.mp4` 37 MB, `p10.mp4` 73 MB) nằm trong scratchpad và không đưa vào repo.

```
Đã tay: 7/10    Đọc được: 7/10    Công bằng khi chết: 6/10    Đẹp / cá tính: 7,5/10
Nhịp phòng: sạch phòng trung vị 14,3 s (bot de) và 15,6 s (bot trung_binh). Phòng 1 chỉ 9,2 s. (02 §13 muốn 25–45 s)
Độ khó cảm nhận: Thuồng Luồng không còn là bức tường duy nhất. Bức tường mới là phòng 4–6: bot de chỉ còn 3,3 % qua phòng 10 (lượt 2: 23,3 %).
Lỗi chặn: 3   Lỗi thường: 7   Lỗi nhỏ: 5
Đạt phiếu 07 §9.7? KHÔNG: "Công bằng" 6 < 7, và còn lỗi chặn.
```

Lượt 2 được 6,5 / 6,5 / 6,5 / 7. Lượt này "Đã tay" và "Đọc được" lên **7**, và "Đẹp" lên 7,5. "Công bằng" lại **tụt** xuống 6, vì độ khó dồn sang phòng 4–6.

## 1. Đã chơi và xem những gì

| # | Nguồn | Cờ | Kết quả |
|---|---|---|---|
| 1 | Video Pixel 3 của Q: bot `hoan_hao --seed=1`, không bất tử (`hh_*.jpg`) | — | Đi 10 phòng, qua Thuồng Luồng lúc 3:45, máu cuối 88 |
| 2 | Video Pixel 3 của Q: bot `trung_binh --bat-tu --seed=2` (`tb_*.jpg`) | — | Hóa Rồng 3 lần (phòng 4, phòng 8, trùm). Miếu chọn Vảy Rồng Mẹ, máu 120 |
| 3 | Chạm tay và kịch bản của Q trên máy (`tay_*.jpg`, `kb_*.jpg`) | — | Chọn thẻ, đổi thẻ, Miếu, vò dầu nổ trúng cả hai phe, chạm đúp Hóa Rồng: tất cả chạy được |
| 4 | **Pixel 3, lượt máy của tôi**: `nc2_l3_nguoi_moi.txt`, người mới ở **phòng 6**, không bất tử, quay 50 s | `--seed=21 --phong=6` | 6 quái, có 1 Tinh Anh. Máu 100 → 91 → 75 → 50 → 19 → **0 lúc ~22 s**, mới hạ được 2 quái. Hiện màn Hồi sinh. Số giống hệt headless trên Mac |
| 5 | **Pixel 3, lượt máy của tôi**: `nc2_l1_thuong_luong_b.txt` (người mới đứng yên, lắc, chạm đúp) ở Thuồng Luồng, quay 80 s | `--seed=5 --phong=10 --long-khi=60` | Máu 100 → 92 → 84 → `dragon` → 76 → 40 → **0**. THUA lúc **0:43** (lượt 2: 0:38; lượt 1: 0:25). "Bị hạ bởi: Thuồng Luồng (bơi vòng)" |
| 6 | Headless trên Mac: `nc2_l3_nguoi_moi.txt` ở phòng 4 | `--seed=21 --phong=4` | Máu 100 → 60, còn 1 quái sau 30 s, không chết |
| 7 | Headless: `mo_phong`, bot `de`, 30 lượt, hồ sơ trống | `--seed=101 --dung-phong=11` | Qua phòng 10: **3,3 %** (lượt 2: 23,3 %). Chết 26 % ở **c1_04, c1_05, c1_06** mỗi sơ đồ. Thuồng Luồng: 11 trận, hạ 1 |
| 8 | Headless: `mo_phong`, bot `trung_binh`, 30 lượt | như trên | Qua phòng 10: **50 %** (lượt 2: 83 %; M1 muốn 45–65 %: **đạt**). Thuồng Luồng: hạ 15/19 |

Lưu ý với mục 4: `--phong=6` vào phòng mà **chưa có kỹ năng nào**, nên khó hơn một lượt thật. Nhưng ở mục 7, bot `de` có đủ 4–5 kỹ năng
mà vẫn chết 26 % ở c1_06, nên đây không chỉ là do cờ.

**Ảnh dẫn chứng** (thư mục `anh-2026-10-19-m1-choi-thu-nc2-lan3-p3/`, tất cả lấy từ màn máy thật):
- `so_sanh_mockup_tran_vs_p1_p3_p6_33pt.jpg`: mockup trận cạnh phòng 1, phòng 3 và phòng 6, thu về 33 %.
- `so_sanh_mockup_trum_vs_hoa_rong_tl_33pt.jpg`: mockup trùm cạnh Hóa Rồng phòng 4, rồng ở hồ Thuồng Luồng và trùm trồi sát người chơi, 33 %.
- `so_sanh_mockup_trum_vs_bang_hoa_rong_100pt.jpg`: băng "HÓA RỒNG" của mockup cạnh băng trong game, 100 %.
- `so_sanh_mockup_the_vs_chon_the_100pt.jpg`: mockup thẻ cạnh màn Chọn kỹ năng sau khi đổi, 100 %.
- `nc2_p6_tong.jpg`: tờ khung phòng 6, mỗi 2 s một khung, từ lúc vào phòng tới màn Hồi sinh.
- `nc2_p6_6s.jpg`: gợi ý "Quái viền son là Tinh Anh: khỏe hơn, rơi nhiều sò hơn", Tôm Binh Tinh Anh có viền son.
- `nc2_p6_17s.jpg`, `nc2_p6_21s.jpg`: Cua Đá đứng **đè lên** Long Quân ở góc dưới trái, 39 rồi 19 máu.
- `nc2_p10_tong.jpg`: tờ khung trận Thuồng Luồng, mỗi 2 s một khung, tới màn THUA.
- `nc2_p10_38_5s.jpg`: lúc vừa Hóa Rồng. Băng chữ lớn nằm ở chân tranh, đúng bố cục mockup.
- `nc2_p10_42s.jpg`, `nc2_p10_43_47.jpg`: hết rồng, Long Quân được đặt ở bờ trái phía trên, cách mép hồ một khoảng (A đã sửa chỗ đáp).
- `nc2_p10_69s.jpg`, `nc2_p10_73s.jpg`: Thuồng Luồng trồi sát người chơi. Lần này Long Quân **được vẽ đè lên trùm**, vẫn thấy rõ (F đã sửa).

## 2. Chấm điểm (phiếu 07 §9.7, thêm mục đẹp / cá tính)

### Đã tay: 7/10 (lượt 2: 6,5)
**Lên rõ**:
- **Hóa Rồng đã có cao trào.** Rồng to hơn hẳn: dài khoảng 7 ô, cuộn thân, bờm vàng nghệ, mây Đông Sơn bám đuôi (`tb_p04_hoa_rong_lao.jpg`).
  Hóa Rồng giờ kéo dài 3,0 s (lượt 2: 2,0 s). Băng chữ "HÓA RỒNG — cuộn sóng Biển Đông" to, có dấu TRỪ YÊU, đặt ở chân tranh như mockup
  (`so_sanh_mockup_trum_vs_bang_hoa_rong_100pt.jpg`).
- Số sát thương liên tiếp nay **lệch nhau theo chiều dọc** ("15 / 9 / 15", `tb_p04_hoa_rong_lao.jpg`). Lượt 2 chúng chồng lên nhau.
- Khựng 404–640 ms lúc quái cuối phòng 1 chết đã hết. Q đo còn 61 ms, nên khoảnh khắc thưởng đầu tiên không còn bị "đơ".
- Vò dầu cháy có vòng đỏ, rồi nổ ra sao vàng, hạ được Tôm Binh (`tay_p03_vo_dau_chay_vong_do.jpg`, `tay_p03_vo_dau_da_no_vo_2_chay.jpg`).
- Chạm thẻ có dấu đỏ xác nhận, và thẻ được chọn thu nhỏ lại (`tay_p01_cham_the_2_song_cham_dong_dau.jpg`).

**Chưa tới 8**:
1. Trong 0,1 s đầu Hóa Rồng màn **không tối đi**, cũng không thấy rung. Nền phòng giữ nguyên độ sáng (`tb_p04_hoa_rong_bang_chu_day.jpg`).
2. Hạ Thuồng Luồng xong chỉ hiện bảng giấy trơn "QUA PHÒNG 10". Nền sau bảng lại là **một phòng khác** (lỗi chặn 2). Không có khoảnh khắc trùm gục.
3. Âm thanh: video screenrecord không có tiếng, nên tôi không nghe được. **Chủ dự án cần tự nghe trên máy** (luồng E).

### Đọc được: 7/10 (lượt 2: 6,5)
**Tốt**:
- **Long Quân giờ được vẽ đè lên Thuồng Luồng.** Trùm trồi sát bên mà vẫn thấy rõ người (`nc2_p10_73s.jpg`). Lượt 2 tôi chỉ còn thấy thanh máu.
- Sau Hóa Rồng, người chơi được đặt xuống bờ cát trống, cách mép hồ (`nc2_p10_42s.jpg`). Lượt 2 người bị thả sát mỏm đá, đúng chỗ trùm trồi.
- Lần đầu gặp Tinh Anh có câu gợi ý ngắn, và quái Tinh Anh có viền son dễ thấy (`nc2_p6_6s.jpg`).
- Đạn xanh chanh của trùm nổi rõ trên nước chàm. Đạn hồng có vành mực. Vòng đỏ của vò dầu rõ.
- Dải trống dưới đáy màn nay là **chân tranh** có hoa văn trống đồng. Nó không còn trông như ô đen chưa làm xong.
- Nhân vật và quái đã to gần bằng mockup. Ở ảnh 33 %, Tôm Binh và Long Quân cỡ khoảng 85–90 % mockup (`so_sanh_mockup_tran_vs_p1_p3_p6_33pt.jpg`).
- Màn THUA ghi đúng tên đòn và cách né: "Khi Thuồng Luồng bơi vòng, đuôi nhả đạn chậm — nấp sau mỏm đá nhô ra hai bên vách".

**Chưa đạt**:
1. **Cua Đá đứng đè lên Long Quân** thì người chơi gần như biến mất trong thân cua (`nc2_p6_17s.jpg`, `nc2_p6_21s.jpg`). Cách vẽ người lên trên đã làm cho
   trùm, nhưng chưa làm cho quái thường.
2. Thanh Long Khí màu chàm trên nền tối khó thấy là đang đầy hay chưa. Người mới không biết khi nào nên chạm đúp, vì chưa có lời nhắc bằng chữ
   (chỉ có "×2" nhỏ trong đầu thanh và vòng sóng quanh người).
3. Thanh đỏ nhỏ trên đầu Long Quân vẫn còn (từ lượt 1). Mockup không có thanh này.
4. Ở Miếu, chữ "Lại gần để dâng hương" in đè lên tranh bàn thờ, trong khi người chơi **đã đứng trên** đĩa bàn thờ (`tay_p05_mieu_dung_sat_ban_tho_khong_mo.jpg`).
   Người mới sẽ không hiểu phải làm gì nữa (lỗi chặn 3).

### Công bằng khi chết: 6/10 (lượt 2: 6,5)
**Tốt hơn**:
- Cái chết ở Thuồng Luồng giờ **là lỗi của tôi**. Tôi đứng yên sát bờ hồ, trùm trồi lên và bơi vòng, và màn THUA nói đúng phải nấp ở đâu.
  Người mới đứng yên giờ trụ được tới **0:43** (lượt 2: 0:38). Hết rồng thì 5–7 s sau mới bị đánh mạnh (76 → 48 ở giây 46–48). Lượt 2 chưa tới 3 s đã bị.
- Bot `trung_binh` qua phòng 10 trong **50 %** lượt, đúng khoảng M1 muốn (45–65 %). Lượt 2 là 83 %.
- Vò dầu nổ trúng người khi đứng trong vòng đỏ (84 → 70, `kb_vo_dau_minh_sau_no.jpg`), và có vòng báo trước. Như vậy là công bằng.

**Trừ điểm**:
1. **Phòng 4–6 thành bức tường mới với người chơi yếu** (lỗi chặn 1). Bot `de` chỉ qua phòng 10 trong **3,3 %** lượt, trong khi lượt 2 là 23,3 %.
   Bot `de` chết 26,1 % ở c1_04, 26,3 % ở c1_05 và 26,1 % ở c1_06. Ở c1_06 nó mất trung bình 29,8 máu.
   Tôi tự chơi phòng 6 trên máy theo kiểu người mới và chết sau **~22 s**, mới hạ được 2 trên 6 quái (`nc2_p6_tong.jpg`).
   Cả 6 quái dồn về góc dưới trái, nơi người chơi xuất phát, và gần chỗ đó không có tảng đá nào để nấp.
2. **Chạm thân lại là nguồn mất máu lớn.** Bot `de` bị `oc_con:cham` 46 lần và `oc_muon_hon:cham` 39 lần. `oc_muon_hon:cham` kết liễu 4 lượt,
   `cua_da:kep` kết liễu 5 lượt, `ca_kiem:huc` kết liễu 5 lượt. Lượt 2 bot `de` không còn chết vì `cham`.
3. Màn Hồi sinh vẫn mời "30 Ngọc", ngay dưới lại ghi "Đang có 0 Ngọc — cần 30" (`nc2_p6_tong.jpg`, `nc2_p10_tong.jpg`). Lỗi này còn từ lượt 2.
4. Bot `hoan_hao`: máu nhảy từ 88 lên 100 ngay sau khi hạ trùm, vì game nạp tiếp phòng 11 (lỗi chặn 2). Hiện chỉ làm sai số trên màn Kết quả,
   nhưng nếu sau này có điểm hay thành tựu tính theo máu thì sẽ thành gian lận.

### Đẹp / cá tính: 7,5/10 (lượt 2: 7)
**Lên rõ**:
- Ở ảnh 33 %, khung trận trong game và mockup đã **cùng một họ**: nét dao khắc, giấy dó, nước sọc, hoa văn trống đồng ở cửa, cùng một bảng màu.
  Theo luật bản sắc ở 06 §0, tôi không thấy chi tiết nào "không in được bằng ván khắc": không bloom, không gradient mềm.
- Mười phòng là mười cảnh khác nhau: mỏ neo và xương cá, xác thuyền bị cắn đôi, hồ nông và hố tối, Miếu hình bầu, cọc đáy chữ V, bãi nhím biển,
  hang nhũ đá có cột sáng, và hồ chữ S của Thuồng Luồng.
- Thẻ kỹ năng **ngang mockup**: khung bậc Thường / Quý / Thần, biểu tượng tròn HD, bánh xe Ngũ hành, nút Đổi thẻ (`so_sanh_mockup_the_vs_chon_the_100pt.jpg`).
  Thẻ Vảy Rồng Mẹ (THẦN) có viền răng cưa vàng, đẹp.
- Rồng nước to hơn, có bờm nghệ, có mây Đông Sơn. Băng HÓA RỒNG kèm dấu TRỪ YÊU giống hệt bố cục mockup.
- Thuồng Luồng có đầu rõ: hàm đỏ son, răng, mắt khắc chừa trắng, mào đỏ, vảy khắc. Tô đen toàn bộ thì vẫn nhận ra.

**Còn thiếu so với mockup**. Đây là những chỗ chủ dự án chê "nhạt, thiếu chi tiết so với game production":
1. **Rồng vẫn chỉ cỡ một nửa mockup.** Rồng mockup cuộn chữ S, cao khoảng 2/3 màn. Rồng trong game dài khoảng 7 ô, nằm gọn trong một góc hồ (`so_sanh_mockup_trum_vs_hoa_rong_tl_33pt.jpg`).
2. Thuồng Luồng ở 33 % vẫn mảnh. Đầu chỉ cỡ 2–3 ô, và khi trồi chưa có bọt sóng xoắn Đông Sơn như Ngư Tinh trong mockup.
3. Mật độ đồ vật vẫn thưa hơn mockup. Mockup có lửa trại, lưới phao, sò, sao biển, ốc ở khắp nơi. Phòng 4, phòng 6 và phòng 8 còn nhiều mảng cát trống.
4. Chân tranh chiếm khoảng 17 % đáy màn, và chỉ là một hàng hoa văn lặp lại. Mockup cho nền phòng tràn xuống tới mép (lá dừa, sóng).
5. Màn QUA PHÒNG 10 và THUA vẫn là hộp giấy trơn, mới có con dấu nhỏ ở góc. Chưa có tranh khắc trùm bị chém.

## 3. Lỗi chặn

### 3.1. Phòng 4–6 là bức tường với người mới, bot `de` chỉ còn 3,3 % qua phòng 10 (Công bằng)
Dẫn chứng: `mo_phong --bot=de --lan=30 --seed=101 --ho-so=res://tests/ho_so/trong.json --dung-phong=11`. Kết quả: c1_04 chết 26,1 %, c1_05 chết 26,3 %,
c1_06 chết 26,1 % (máu mất TB 27,5 / 28,3 / 24,1). Phòng 6 trên máy: `nc2_p6_tong.jpg`, chết sau ~22 s.
- **C** (`data/ngan_sach.json`, `scripts/bot/`): ngân sách phòng 4 và phòng 6 đang cao so với phòng 2–3. Nên giảm khoảng 15–20 %, hoặc dời Tinh Anh đầu tiên ra sau Miếu
  (phòng 6 trở đi), để `de` quay về khoảng 20–25 % mà `trung_binh` vẫn giữ 45–65 %. Xem lại cả đòn chạm thân `oc_con` / `oc_muon_hon`.
- **G** (`data/phong/` c1_04, c1_05, c1_06): đặt một tảng đá chắn hoặc một hàng cọc trong khoảng 3–4 ô quanh ô P xuất phát. Bớt các điểm hiện quái
  có đường bắn thẳng tới P. Ở c1_06, cả 6 quái dồn về góc dưới trái mà không có chỗ nấp.
- **B** (`scripts/core/ai/`, `data/quai.json`): Cua Đá và Ốc Mượn Hồn bám sát người rồi gây sát thương chạm thân liên tục. Nên thêm thời gian hồi
  sau mỗi lần chạm thân (ví dụ 0,8 s), hoặc cho quái lùi lại sau khi chạm, như đã làm với Cua kẹp ở lượt 2.

### 3.2. Hạ Thuồng Luồng xong, game nạp phòng 11 làm nền màn Kết quả và hồi đầy máu (Đã tay, Công bằng)
Dẫn chứng: `hh_ket_qua_qua_phong_10.jpg` (nền có vò, đá và cửa trên, không phải hồ chữ S; máu 88 → 100), log Q `HN-PHONG phong=11 man=ket_qua`.
Người chơi 1 lượt 3 cũng xếp đây là lỗi chặn.
- **A** (`scripts/run/run_controller.gd`): khi hết lát cắt M1 (phòng 10), không dựng phòng 11 và không hồi máu.
- **F** (`scripts/view/`, `scripts/ui/`): giữ phòng trùm làm nền màn Kết quả. Thêm 1–1,5 s cho trùm gục: chớp trắng, trùm chìm xuống hồ, dấu TRỪ YÊU đóng xuống,
  rồi mới hiện bảng.

### 3.3. Miếu chỉ mở khi người chơi giữ ngón dí vào bàn thờ (Đọc được, Đã tay)
Dẫn chứng: `tay_p05_mieu_dung_sat_ban_tho_khong_mo.jpg` (Q §4 số 7). `vuot 136 400 136 360 4200` rồi nhả ngón: người chơi đứng **trên** đĩa bàn thờ,
có chữ "Lại gần để dâng hương", nhưng màn Miếu không mở. Phải kéo tiếp 7 s mới mở.
Người mới chạy tới, nhả tay đứng chờ, sẽ nghĩ Miếu bị hỏng. Miếu là một tính năng của M1.
- **F / A**: mở màn Miếu khi người chơi **đứng yên** trong vùng đĩa bàn thờ, không bắt phải đang di chuyển. Hoặc nới vùng kích hoạt ra tới mép đĩa.
  Đặt chữ gợi ý **dưới** đĩa, đừng đè lên tranh.

> Lỗi từ báo cáo máy của Q, tôi chỉ dẫn lại, không tính vào 3 lỗi của tôi: PSS 407 MB > 250 MB, và cảnh xấu nhất ≈ 45 fps (A/D/F).
> Khựng vào phòng 10 là 147,8 ms, sát ngưỡng 150 ms.

## 4. Lỗi thường

1. **Quái thường che mất Long Quân** (Cua Đá ở `nc2_p6_17s.jpg`, `nc2_p6_21s.jpg`). *F* (`scripts/view/`): vẽ Long Quân lên lớp trên quái thường như đã làm với
   trùm, hoặc vẽ viền trắng khi bị che như lúc đứng sau lá.
2. **Người mới không biết khi nào Hóa Rồng.** *F* (`scripts/ui/hud.gd`): khi Long Khí đầy lần đầu, hiện một dòng "Chạm đúp để Hóa Rồng" trong 2 s.
   Làm thanh Long Khí sáng hơn trên nền tối (ruột chàm đầy nên chuyển sang chàm sáng hoặc nhũ vàng).
3. **Rồng vẫn chỉ cỡ một nửa mockup.** *D* (`godot/assets/`, `tools/sinh_hinh/`): sprite rồng cao 9–10 ô, cuộn chữ S. *F*: 0,1 s màn tối 30 % lúc bắt đầu
   (02 §12), và rung nhẹ khi rồng chạm trùm.
4. **Chạm thân lại thành nguồn sát thương lớn** (`oc_con:cham` 46, `oc_muon_hon:cham` 39 lần ở bot `de`). *B*: hồi chiêu chạm thân. *C*: bot `de` né chạm.
5. **Nhịp phòng ngắn**: 14,3–15,6 s so với 25–45 s ở 02 §13. Phòng 1 chỉ 9,2 s. *C / G*. Lỗi này còn từ lượt 1.
6. **Kỹ năng lệch quá ±15 điểm %** (bot `trung_binh`, 30 lượt): `hoa_lua_thieu` +25,0, `kim_da_tia` +22,7, `tr_buoc_nhanh` +21,4, `kim_lien_xa` +18,8.
   Mẫu còn nhỏ, nhưng `kim_da_tia` đã lệch ở cả ba lượt. *C*.
7. **Thuồng Luồng mảnh, chưa có bọt sóng khi trồi.** *D*: đầu to hơn (3–4 ô), thêm bọt sóng xoắn Đông Sơn quanh chỗ trồi như mockup trùm.

## 5. Lỗi nhỏ

1. Màn Hồi sinh mời "30 Ngọc" khi đang có 0 Ngọc. *F* (`scripts/ui/`, `kinh_te.json`): không đủ Ngọc thì ẩn nút hoặc làm mờ nút. Lỗi này còn từ lượt 2.
2. Thanh đỏ nhỏ trên đầu Long Quân. *F*: bỏ đi, hoặc chỉ hiện khi máu dưới 30 %.
3. Chữ gợi ý Miếu in đè lên tranh bàn thờ. *F*.
4. Chân tranh chỉ là một hàng hoa văn lặp. *D / F*: thêm lá dừa, sóng hoặc lưới tràn từ phòng xuống, hoặc đặt nút / chữ hướng dẫn vào đây.
5. Màn THUA và QUA PHÒNG 10 là hộp giấy trơn. *D / F*: thêm tranh khắc nhỏ (Thuồng Luồng bị chém, hoặc Long Quân ngã), đóng dấu TRỪ YÊU to.

## 6. Đối chiếu với lượt 2

| Lượt 2 | Bây giờ |
|---|---|
| Hóa Rồng nhỏ (khoảng 4 ô), 2,0 s, băng chữ ở dải tối | **Đã sửa phần lớn**: dài khoảng 7 ô, 3,0 s, băng to kèm dấu TRỪ YÊU ở chân tranh. Còn thiếu màn tối, và rồng còn nhỏ hơn mockup |
| Sau rồng bị thả sát chỗ trùm trồi, mất 20 máu trong 3 s | **Đã sửa**: đáp ở bờ cát trống, 5–7 s sau mới bị đánh mạnh |
| Thuồng Luồng che mất người chơi | **Đã sửa**: Long Quân vẽ đè lên trùm. Quái thường vẫn che (lỗi thường 1) |
| Dải tối khoảng 20 % đáy màn | **Đã sửa**: thành chân tranh hoa văn trống đồng. Vẫn hơi trống (lỗi nhỏ 4) |
| Nhân vật quá nhỏ (khoảng 1,5 ô) | **Đã sửa phần lớn**: khoảng 85–90 % mockup ở ảnh 33 % |
| Số sát thương chồng nhau | **Đã sửa**: các số lệch nhau theo chiều dọc |
| Khựng 404–640 ms ở phòng 1 | **Đã sửa** (Q: 61 ms) |
| "×2" sát chữ "Biển Đông" | **Đã sửa** |
| Bot `trung_binh` qua 83 % | **Đã sửa**: 50 % (đúng khoảng 45–65 %) |
| Bot `de` qua 23 %, Thuồng Luồng là bức tường duy nhất | **Tệ hơn**: `de` qua 3,3 %, bức tường dời sang phòng 4–6 (lỗi chặn 1) |
| Hồi sinh mời 30 Ngọc khi có 0 | **Còn** |
| Thanh đỏ trên đầu Long Quân | **Còn** |
| Cùng kịch bản mà Mac và Pixel 3 ra số khác nhau | **Đã hết**: cả hai kịch bản lượt này ra số giống hệt nhau trên Mac (headless) và Pixel 3 |

## 7. Lượt sau nên làm

- Chạm tay cả một lượt chơi từ phòng 1, không bất tử, có kỹ năng thật (không dùng `--phong=`), để xem phòng 4–6 sau khi C và G sửa.
- Đo cảm giác của nước nông làm chậm, lưới, bãi triều và nâng cấp Lao Đồng trên máy. Video bot chỉ cho thấy những thứ này có hình.
- Chủ dự án nghe âm thanh trên máy (luồng E). Agent không chấm được phần âm.
- Luồng C/Q kiểm tiến trình headless pid 18791 (`mo_phong --phut=0.5`) đã chạy hơn 1 giờ 48 phút.
