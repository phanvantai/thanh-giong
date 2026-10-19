# Chơi thử M1: giám đốc mỹ thuật, lượt 2 (19/10/2026, Pixel 3 thật)

Bản: `8ec5b88` cộng cây làm việc, **APK debug build lúc 20:18** (luồng Q). Từ 20:18 đến lúc tôi chơi, không có file `.gd/.tscn/.png/.json/.tres`
nào của game đổi, nên ảnh của Q và ảnh của tôi cùng một bản. Máy: Pixel 3 `89NX0C3U2`, 1080 × 2160, Android 12. Lúc tôi dùng máy, máy đang
nóng (throttle 5, vỏ 49 °C), nên lượt này tôi không chấm hiệu năng.

**Không chạy cửa sổ Godot nào trên Mac.** Tôi không mở editor, không dùng `--always-on-top`, không dùng `--write-movie`. Trên Mac tôi chỉ xem ảnh,
ghép ảnh (Pillow/ffmpeg) và gọi `tools/pixel3.sh`. Tôi giữ máy tên `gdmt` từ **21:13:56 đến 21:19:23** (≈ 5,5 phút) và đã `tha`.
Lúc 21:24 tôi kiểm `ps`. Trên Mac có hai tiến trình Godot:
- `Godot --headless … campaign_bot.gd` (headless, không có cửa sổ, của luồng khác);
- **`/Users/november/Developer/mistmarch/build/Mistmarch.app` (PID 70620, mở lúc 19:49)**. Đây là game của **một dự án khác**, không phải Lạc Long Quân,
  và không do luồng này mở. Báo cáo Pixel 3 của Q cũng thấy nó. Nếu chủ dự án đang thấy một cửa sổ game trên Mac, rất có thể là cửa sổ này.

Tôi chấm độc lập, không đọc code và không sửa code. Tôi chấm chủ yếu trên khung hình của Q ở `bao-cao/anh-2026-10-19-pixel3-lan2/` (gọi tắt là **[Q:tên]**),
cộng một lượt tự chơi ngắn trên máy. Ảnh của tôi ở `bao-cao/anh-2026-10-19-m1-choi-thu-gdmt-lan2/`, gọi tắt là **[01]…[10]**.

```
Đã tay: 7/10      Đọc được: 6,5/10      Công bằng khi chết: 7/10      Đẹp/cá tính: 8/10
Nhịp phòng: bot trung_binh qua 10 phòng trong 3:41, bot hoan_hao trong 3:46 (≈ 20 s mỗi phòng); tôi chết ở Thuồng Luồng sau 25 s khi đứng yên
Độ khó cảm nhận: không né thì trùm hạ mình trong ≈ 25 s (100 → 0, có một lần Hóa Rồng), vừa với trùm phụ cuối chương
Lỗi chặn: 1 (mục 3)      Lỗi thường: 7      Lỗi nhỏ: 7
Kết luận: CHƯA ĐẠT. Còn mục Đọc được dưới 7 và 1 lỗi chặn (trùm vẽ đè lên người chơi). Riêng mỹ thuật thì đã lên thêm một bậc:
           ở ảnh 100% bản này bằng hoặc hơn mockup; ở ảnh 33% còn thua mockup ở hai chỗ là độ to của rồng/trùm và dải nền chết dưới đáy.
```

---

## 1. Đã chơi và xem những gì

| # | Nguồn | Cách | Thấy gì |
|---|---|---|---|
| 1 | [Q:tb_*] | bot `trung_binh --bat-tu --seed=2`, phòng 1 → 10, video 300 s | đủ 10 phòng, Miếu, Thuồng Luồng, màn "QUA PHÒNG 10" |
| 2 | [Q:hh_*] | bot `hoan_hao --seed=1`, không bất tử | Hóa Rồng ở trùm, băng chữ, màn Kết quả |
| 3 | [Q:kb_*], [Q:tay_*] | kịch bản chạm và chạm tay qua adb | vò dầu cháy và nổ (hai phe), Miếu, chọn thẻ và đổi thẻ, chạm đúp Hóa Rồng, kéo 4 hướng |
| 4 | **tôi** | `bao-cao/choi-thu/gdmt_l2_trum.txt`, `--seed=5 --phong=10 --long-khi=95`, **không bất tử**, quay 75 s rồi trích khung 15 và 30 fps | Hóa Rồng trọn vẹn [03]; trúng đòn và bất tử [05]; **trùm đè lên người chơi** [04]; bảng Hồi sinh [06]; màn THUA [07]. Mọi dòng KIỂM chạy: `long_khi=100`, `dragon`, `mau=48/100`, `hoi_sinh`, `ket_qua` |
| 5 | **tôi** | `bao-cao/choi-thu/gdmt_l2_nuoc.txt`, `--seed=2 --bat-tu --phong=4`, screencap 1080 × 2160 | Ảnh 100% của phòng 1 (`--phong=4` cùng seed lại rút sơ đồ mỏ neo, không phải phòng nước nông) [08][09][10] |
| 6 | tôi | ghép ảnh 33% với mockup | [01] trận thường, [02] trùm |

Tôi không chơi lại phòng nước nông trên máy, mà chấm nước nông bằng [Q:tb_p04] và [Q:hh_p06]. Âm thanh tôi không chấm.

---

## 2. Lỗi của lượt 1: đã sửa chưa

| Lỗi lượt 1 | Bây giờ | Dẫn chứng |
|---|---|---|
| **C1** Long Quân mất hình khi nhấp nháy bất tử | **Đã sửa.** Sau chớp trắng, nhân vật nhấp nháy nửa trong suốt (khoảng 35–50%) và vẫn còn nét mực. Ở 30 fps không có khung nào mất hẳn hình | [05] hàng 2 |
| **C2** Hóa Rồng không có cao trào, rồng giống cá | **Sửa được phần lớn.** Có băng giấy "HÓA RỒNG" + triện son "TRỪ YÊU" ở đáy màn đúng như `mockup_trum`. Có nổ nhũ vàng khi kích hoạt và khi kết thúc. Rồng có sừng, mắt khắc, gai nghệ, thân chàm có đốt và thân **cong** khi lượn. Phần còn thiếu là **độ to** (xem T1) | [03], [Q:kb_cham_dup_hoa_rong] |
| **C3** Nước nông có mép bậc thang, viền bóng mờ | **Đã sửa.** Vũng nước có bao hữu cơ, viền bọt trắng, vỏ sò nét mực, sóng Đông Sơn, màu chàm nhạt `#728E92` (nằm trong bảng màu) | [Q:tb_p04], [Q:hh_p06] |
| T1 Hồ Thuồng Luồng chữ nhật, thân trùm gãy 90° | **Đã sửa.** Hồ hình hạt đậu, có xoáy mực đồng tâm, thân trùm uốn theo đường bơi | [Q:tb_p10_*] |
| T2 Vách hang bậc thang | **Đã sửa.** Hang phòng 9 có vách hữu cơ, sàn đá lát nứt, thạch nhũ thành khối mực | [Q:tb_p09] |
| T3 Dải thừa dưới đáy trông như sân cát | **Sửa một nửa.** Dải này nay là nền mực tối, không còn trông như đi được. Nhưng đó là **≈ 15% màn hình để trống** ở mọi phòng (xem T2 mới) | [01] |
| T4 Viền đỏ gradient khi trúng đòn | Không thấy nữa trong 120 khung 30 fps lúc trúng đòn. Cận chết là vết son loang ở góc, đúng luật | [05], [06] |
| T5 Cần điều khiển là widget xám | **Đã sửa.** Vòng nét đứt mực cùng núm giấy viền mực | [08] |
| T6 Lưới là ô gạch phẳng | **Sửa ở phòng 6** (lưới căng trên cọc đáy chữ V, có cờ). **Phòng 2 vẫn là hai chữ nhật gạch chéo phẳng** | [Q:tb_p06] vs [Q:tb_p02] |
| T7 Thiếu điểm nhấn giữa khung | Phòng 1 có mỏ neo, phòng 3 có thuyền gãy đôi, phòng 7 có vỏ sò khổng lồ giữa hồ: đạt. **Bàn thờ Miếu vẫn chỉ khoảng 3 ô** | [Q:tb_p05] |
| Nhỏ 1: vây rồng kiểu cá rô | Đã sửa (gai nghệ, sừng) | [03] |

---

## 3. Lỗi chặn

| # | Lỗi | Dẫn chứng | Luồng |
|---|---|---|---|
| **C1** | **Thuồng Luồng được vẽ đè lên Long Quân.** Khi trùm trồi lên mép hồ ngay cạnh người chơi, đầu và thân trùm che kín nhân vật. Trong [04], từ khung 2 đến khung 6 (≈ 2 s liền) chỉ còn thấy vòng nghệ dưới chân và thanh máu nhỏ. Đây lại đúng là lúc người chơi mất máu nhiều nhất (64 → 48 trong lượt của tôi). Lỗi này vi phạm HUONG §6.4 ("tìm ra nhân vật trong 0,2 s"), và nó thay chỗ cho lỗi C1 cũ: không còn nhấp nháy mất hình, nhưng lại bị trùm che mất hình | [04], [Q:tb_p10_thuong_luong_179s] (đầu trùm sát người chơi) | **F** (`scripts/view/`): luôn vẽ người chơi **trên** quái và trùm. Hoặc khi bị che, in **hình bóng nét mực + viền nghệ** của Long Quân lên trên (kiểu "x-quang" của game hành động). Thêm test hình: z của người chơi > z của mọi quái và trùm |

---

## 4. Chấm điểm

### 4.1. Đẹp/cá tính: 8/10 (so mockup, luật bản sắc)

**Ảnh 100%: bằng hoặc hơn mockup** ([08][10]):
- Tôm Binh, Cua Đá, Ốc Mượn Hồn, đá có mặt giấy chấm và cạnh gạch chéo, vò sành, xương cá, mỏ neo và rong đều đúng nét dao, đúng mực, đúng giấy.
  Mép vách có gạch tay. Mức chi tiết ngang `mockup_tran`, riêng nền thì nhiều chi tiết hơn.
- Long Quân quay lưng: mũ lông chim Lạc, áo chàm có hoa văn răng cưa, giáo đồng. Khớp `bang_nhan_vat` bản "trong trận".
- Vạch ngắm son nét đứt của Cua Đá đọc rõ mà vẫn là nét in.

**Ảnh 33%: đạt về chất, còn thua mockup về độ "ồn ào"** ([01][02]):
- Mỗi phòng đã có một câu chuyện và một điểm nhấn lớn: mỏ neo, thuyền bị cắn đôi, hồ có cầu vò, cọc đáy chữ V có lưới, vỏ sò khổng lồ, bãi triều có cầu gai, hang thạch nhũ, hòn đảo Miếu hình bầu, hồ trùm hạt đậu.
  Đây đúng là thứ chủ dự án chê bản pixel thiếu. Không còn ai có thể gọi bản này là "nhạt".
- Bảng màu đúng luật: giấy, mực, chàm, son, nghệ. Hồng và chanh chỉ dùng cho đạn địch. Không có bloom, không có gradient mịn.
- Màn chọn thẻ, Miếu, Hồi sinh, THUA và QUA PHÒNG 10 đều là giấy viền nét đứt, có triện son. Màn chọn thẻ bám sát `mockup_the` ([Q:kb_chon_the_*], [06][07]).

**Còn dưới mockup** (chi tiết ở mục 5):
1. **Rồng và trùm quá nhỏ so với khung** [02]. Rồng dài khoảng 3–4 ô, ngắn hơn cả đầu cộng nửa thân Thuồng Luồng. Trong `mockup_trum`, rồng chạy chéo gần hết nửa dưới màn và trùm chiếm nửa trên. Ở 33%, khoảnh khắc Hóa Rồng của bản này chỉ là một con vật nhỏ màu chàm trong một hồ lớn.
2. **Dải mực chết dưới đáy ≈ 15% màn** ở mọi phòng. Băng HÓA RỒNG dùng dải này rất đẹp, nhưng chỉ trong 0,5 s.
3. Bàn thờ Miếu nhỏ. Lưới phòng 2 phẳng. Cột sáng trong hang vẫn là băng trong suốt.
4. Dưới vạch bọt bờ nước có một **dải xám trong suốt**, và trong nước có **mảng bóng tối mềm** [09]. Đó là lớp alpha phẳng chứ không phải nét in. Lỗi nhỏ, nhưng có ở mọi phòng có bờ biển.

### 4.2. Đã tay: 7/10
- Chớp trắng khi trúng, số nổi (kể cả số đỏ khung son như mockup), "Né!", lao vàng có vệt, vỏ sò bay, vò dầu rái cháy ngòi rồi nổ hai phe ([Q:kb_vo_dau_*]) đều có mặt và khớp nhịp.
- Hóa Rồng nay đã có nhịp: nổ nhũ ở chân, băng chữ, rồng lượn chừng 1,7–2 s rồi nổ nhũ kết thúc [03]. Hạ trùm có màn QUA PHÒNG 10 có triện.
- Chưa lên 8, vì rồng nhỏ và băng chữ chỉ đứng khoảng 0,5 s (7 khung ở 15 fps). Mắt chưa kịp đọc chữ thì nó đã đi.

### 4.3. Đọc được: 6,5/10
- Tốt: đạn hồng và chanh có vành mực đọc được trên cát, trên nước chàm, trên khối mực trùm và ở 33%. Quạt báo trước son của trùm, vòng son của vò dầu và làn son của Cá Kiếm đều rõ.
- Bất tử nửa trong suốt vẫn thấy được người chơi [05] (C1 cũ đã hết).
- **Trừ nặng**: trùm vẽ đè lên người chơi (lỗi chặn C1) đúng ở cảnh trùm. Ngoài ra, ở [Q:tb_p10_thuong_luong_204s] người chơi đứng sát mỏm đá có lá dừa phía trước, và hình bóng bị lá cắt mất một phần.
- Ở khung màn Miếu [Q:kb_mieu_chon], cần điều khiển vẫn vẽ chồng lên bảng. Ở 33%, trông như một vòng ngắm.

### 4.4. Công bằng khi chết: 7/10
- Màn THUA nói đúng nguyên nhân: "Bị hạ bởi: Thuồng Luồng (bơi vòng)". Mẹo cụ thể: "đuôi nhả đạn chậm — nấp sau mỏm đá nhô ra hai bên vách" [07]. Bảng Hồi sinh rõ ràng, có báo thiếu Ngọc [06].
- Báo trước của trùm đủ sớm. Tôi chết vì đứng yên, và đó là lỗi của tôi.
- Bị trừ vì lúc mất máu nặng nhất thì không thấy mình (C1). Người chơi sẽ cảm thấy "bị che rồi chết".

---

## 5. Lỗi thường

| # | Lỗi | Dẫn chứng | Luồng |
|---|---|---|---|
| T1 | **Rồng Hóa Rồng nhỏ (≈ 3–4 ô) và ngắn hơn trùm.** Cao trào cần rồng 8–10 ô, thân 4 đốt cong chữ S theo lịch sử đường lướt, đầu to cỡ đầu trùm | [03], [02] so `mockup_trum` | **D** (hình rồng lớn, các đốt) + **F** (vẽ thân theo spline dài hơn, scale ×1,5–2 khi kích hoạt) |
| T2 | **Dải mực trống ≈ 85 px logic (15% màn) dưới hàng đá đáy** ở mọi phòng trên máy 18:9 (máy 19,5:9 còn dài hơn) | [01], mọi ảnh [Q:tb_*] | **F** + **D**: nối sân xuống tới mép màn bằng một lề in (bãi đá, lá dừa, rễ đước như `mockup_tran`), hoặc làm "lề giấy" in thanh Long Khí và biểu tượng kỹ năng đang có. Giữ chỗ cho băng HÓA RỒNG |
| T3 | Băng HÓA RỒNG chỉ đứng ≈ 0,5 s và thiếu dòng phụ đỏ son như mockup ("chém … làm ba khúc"). **Không đồng ý** với số 8 trong báo cáo Pixel 3 của Q: đặt băng ở đáy màn là **đúng** `mockup_trum` và 06 §0.2 ("chữ HÓA RỒNG lớn ở đáy"). Không nên dời nó vào trong khung phòng | [03] khung 1, [Q:hh_p10_hoa_rong_bang_chu_day] | **F**: giữ ở đáy, giữ băng 0,8–1,0 s, thêm dòng phụ, có thể kèm chậm khung 0,15 s |
| T4 | Thuồng Luồng chiếm < 15% màn. Phòng trùm vẫn khoảng 55% là cát trống quanh hồ | [02], [Q:tb_p10_*] | **D** (trùm to hơn ×1,3, thêm đạo cụ quanh hồ như xác thuyền, cọc gãy) + **G** |
| T5 | Bàn thờ Miếu khoảng 3 ô, nhỏ giữa hòn đảo hình bầu. Mockup đặt trống đồng thờ khoảng 8 ô làm tâm | [Q:tb_p05_mieu_84s] | **D** + **G** |
| T6 | Lưới phòng 2 (sơ đồ `c1_08`) vẫn là hai chữ nhật gạch chéo phẳng, trong khi phòng 6 đã có lưới căng cọc đẹp | [Q:tb_p02_24s] vs [Q:tb_p06_coc_day_96s] | **D** (dùng cùng bộ lưới-cọc của phòng 6) |
| T7 | Màn "QUA PHÒNG 10" hiện **nền của phòng khác** (xương cá, 2 tảng đá, Tôm Binh mờ), không phải hồ Thuồng Luồng vừa thắng | [Q:tb_ket_qua_234s] | **F** (giữ cảnh phòng 10 sau lưng bảng) |

## 6. Lỗi nhỏ

1. Dải xám trong suốt dưới vạch bọt bờ biển và mảng bóng mềm trong nước [09]. Nên in thành nét gạch mực hoặc chấm điệp (**D**).
2. Cột sáng trong hang phòng 9 là băng trong suốt. Nên in thành băng giấy sáng có mép sần (**D**) [Q:tb_p09].
3. Cần điều khiển vẫn hiện trên màn Miếu và màn chọn thẻ. Nên ẩn khi đang mở bảng (**F**) [Q:kb_mieu_chon].
4. Thẻ Miếu nhỏ hơn thẻ Chọn kỹ năng, và dòng phụ "Máu đã đầy — không hồi thêm" rất nhỏ. Nên dùng cùng cỡ thẻ với màn Chọn kỹ năng (**F**) [Q:tay_mieu_man_sau_chon_than_khi].
5. Biểu tượng "×2" vẫn sát chữ "Biển Đông" (**F**) [Q:tb_p04].
6. Bảng Hồi sinh bản debug chỉ có nút "30 Ngọc", không có nút quảng cáo giả lập mà 07 §11 mô tả (**M**/**F**: kiểm lại) [06].
7. `--phong=4 --seed=2` rút sơ đồ mỏ neo, không phải phòng nước nông của bot seed 2. Kịch bản muốn vào thẳng một sơ đồ cần thêm cờ chọn sơ đồ (**A**/**Q**).
   Ghi chú công cụ (**Q**): `pixel3.sh quay` báo thành công mà file không về Mac khi thư mục đích chưa có (`adb pull` lỗi bị nuốt, file nằm lại `/sdcard/llq_quay_<pid>.mp4`). Tôi đã kéo file của mình về và xóa nó trên máy. Trên máy còn một file cũ `/sdcard/llq_quay_39029.mp4` lúc 17:46 không phải của tôi, tôi không đụng vào.

---

## 7. Đề xuất (theo thứ tự ưu tiên)

1. **F, cao: sửa C1.** Thứ tự vẽ là người chơi trên mọi quái và trùm. Nếu muốn giữ chiều sâu, khi bị che thì in hình bóng mực có viền nghệ lên trên. Thêm test hình cho việc này.
2. **D + F, cao: rồng to (T1) và băng chữ đứng lâu hơn (T3).** Đây là ảnh store số 1. Mục tiêu khi so ảnh 33% với `mockup_trum`: rồng chạy chéo ít nhất 1/3 chiều cao sân.
3. **F + D, vừa: biến dải đáy thành lề in (T2).** Đây là thứ duy nhất còn làm bố cục 33% thua mockup ở mọi phòng.
4. **D + G, vừa: trùm và Miếu to hơn, phòng trùm có thêm đạo cụ (T4, T5). Lưới phòng 2 (T6).**
5. **F, thấp: nền màn Kết quả (T7), ẩn cần điều khiển khi mở bảng, cỡ thẻ Miếu.**

## 8. File của lượt này

- Kịch bản chạm (mới): `bao-cao/choi-thu/gdmt_l2_trum.txt` (Hóa Rồng rồi đứng tới chết, không bất tử) và `bao-cao/choi-thu/gdmt_l2_nuoc.txt` (ảnh 100%, lội nước).
  Chạy bằng `tools/pixel3.sh chay --kich-ban=<đường dẫn tuyệt đối> …` cùng cờ ghi ở đầu file.
- Ảnh: `bao-cao/anh-2026-10-19-m1-choi-thu-gdmt-lan2/`
  - `01_so_33_tran.jpg`: mockup_tran so với phòng 1, 3, 6, 8, ở 33%
  - `02_so_33_trum.jpg`: mockup_trum so với Hóa Rồng và Thuồng Luồng, ở 33%
  - `03_hoa_rong_7_khung.jpg`: Hóa Rồng, mỗi 0,4 s
  - `04_trum_de_len_nguoi_choi.jpg`: lỗi chặn C1, mỗi 0,4 s
  - `05_bat_tu_30fps.jpg`: trúng đòn rồi nhấp nháy bất tử, 30 fps
  - `06_hoi_sinh.jpg`, `07_thua.jpg`
  - `08_phong_100.jpg`, `09_bo_nuoc_100.jpg`, `10_so_100_mockup_va_may.jpg`: ảnh 100%
- Video gốc 75 s (42 MB) ở scratchpad của phiên này (tạm), không đưa vào repo.
