# Chơi thử M1: người chơi 2, lượt 4 (20/10/2026, 01:05–01:25), trên Pixel 3 thật

> **Lượt này tôi không mở cửa sổ Godot nào trên Mac.** Không `--always-on-top`, không `--write-movie`, không editor. Trên Mac tôi chỉ chạy
> `--headless`: `tools/mo_phong.gd` (60 lượt bot `de`) và kiểm số hai kịch bản chạm. Mọi thứ cần **nhìn** đều lấy từ **Pixel 3 thật** (`89NX0C3U2`).
> Có hai nguồn: ảnh và video của luồng Q (`bao-cao/anh-2026-10-19-pixel3-lan4/`, báo cáo `2026-10-19-m1-pixel3-lan4.md`), và lượt máy riêng của tôi.
> Tôi gọi `pixel3.sh giu nguoi-choi-2 12`, chờ người chơi 1 trả máy, nhận máy lúc khoảng **01:13**, gọi `tha` lúc **01:18:56**. Tôi giữ máy khoảng 6 phút.
> Tôi không gỡ, không xóa dữ liệu app nào.
>
> **Cửa sổ chủ dự án thấy trên Mac không phải Lạc Long Quân.** `ps` lúc 01:05 và 01:21 cho thấy chỉ có **một** tiến trình Godot không `--headless`:
> pid **70620** `/Users/november/Developer/mistmarch/build/Mistmarch.app`. Đây là **dự án khác (Mistmarch)**, mở từ 19/10 19:49 và có cửa sổ.
> Tôi không đụng tới nó. Muốn hết cửa sổ thì bấm Cmd+Q trong Mistmarch, hoặc chạy `kill 70620`.
> Tiến trình headless mồ côi pid 18791 (`mo_phong.gd --phut=0.5`, chạy từ 21:40) vẫn còn. Nó không có cửa sổ, chủ của nó là luồng C.

**Bản thử**: APK debug build lúc 00:27 (Q). Sau giờ đó không file nào trong `scripts/ data/ assets/ scenes/` đổi, nên máy chạy đúng mã hiện tại.
**Người chấm**: người chơi 2. Tôi mới chơi game mobile, không phải lập trình viên, và không sửa code.
**Ảnh**: `bao-cao/anh-2026-10-20-m1-choi-thu-nc2-lan4-p3/` (22 JPG, 4,3 MB). **Kịch bản mới**: `bao-cao/choi-thu/nc2_l4_phut_dau.txt`.
Video gốc (`phut_dau.mp4` 57 MB, `de103.mp4` 169 MB) nằm trong scratchpad, không đưa vào repo:
`/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad/nc2l4/vid/`.

```
Đã tay: 7,5/10    Đọc được: 7,5/10    Công bằng khi chết: 7/10    Đẹp / cá tính: 8/10
Nhịp phòng: sạch phòng trung vị 14,4 s (bot de, 60 lượt). Phòng 1 chỉ 8,6 s. (02 §13 muốn 25–45 s)
Độ khó cảm nhận: hết bức tường phòng 4–6. Bot de qua phòng 10 được 15 % (lượt 3: 3,3 %). Chỗ khó nhất giờ là phòng 8 và Thuồng Luồng, tăng dần, hợp lý.
Lỗi chặn M1: 0   Lỗi thường: 7   Lỗi nhỏ: 5   (thêm 1 lỗi chặn M5 về máy nóng / tụt khung, dẫn lại từ Q)
Đạt phiếu 07 §9.7? ĐẠT ở mức sát: cả ba mục ≥ 7 và không có lỗi chặn M1.
```

Lượt 3 được 7 / 7 / 6 / 7,5. Lượt này cả bốn mục đều lên. "Công bằng" lên nhiều nhất (6 → 7), vì độ khó không còn dồn vào phòng 4–6.

## 1. Đã chơi và xem những gì

| # | Nguồn | Cờ | Kết quả |
|---|---|---|---|
| 1 | Video Pixel 3 của Q: bot `hoan_hao --seed=1`, không bất tử (`hh_*.jpg`) | — | Đi 10 phòng, hạ Thuồng Luồng, "QUA PHÒNG 10" lúc 3:32, máu cuối 94 |
| 2 | Video Pixel 3 của Q: bot `trung_binh --bat-tu --seed=2` (`tb_*.jpg`) | — | Hóa Rồng 4 lần, Miếu chọn Vảy Rồng Mẹ, qua phòng 10 lúc 4:02 |
| 3 | Chạm tay và kịch bản của Q trên máy (`tay_*.jpg`, `kb_*.jpg`) | — | Chọn thẻ, đổi thẻ, Miếu, vò dầu nổ trúng cả hai phe, chạm đúp Hóa Rồng: tất cả chạy được |
| 4 | Video gốc `hh_b.mp4` của Q, 26–41 s, tôi tự cắt mỗi 0,5 s | — | Khoảnh khắc hạ trùm: nổ, trùm chìm, dấu son TRỪ YÊU khoảng 1,5 s, rồi mới hiện bảng (`q_hh_b_trum_guc_0_5s.jpg`) |
| 5 | **Pixel 3, lượt máy của tôi**: `nc2_l4_phut_dau.txt`, phút đầu một lượt thật, không bất tử, không `--phong`, quay 67 s | `--seed=5` | Phòng 1: máu 100 → 84, chọn Sóng Chậm. Đi qua cửa. Phòng 2: 84 → 68 → 60 → 54, sạch phòng, ra màn Chọn kỹ năng. Không chết |
| 6 | **Pixel 3, lượt máy của tôi**: bot `de` (người chơi yếu) từ phòng 1, quay 170 s | `--tu-dong=de --seed=103` | Qua Miếu (Vảy Rồng Mẹ), chết ở **phòng 8** lúc **2:28**, 39 quái hạ. Màn THUA: "Bị hạ bởi: Cua Đá (kẹp càng)". Khớp từng số với headless trên Mac |
| 7 | Headless trên Mac: `mo_phong`, bot `de`, 60 lượt, hồ sơ trống | `--seed=101 --dung-phong=11` | Qua phòng 10: **15,0 %** (lượt 3: 3,3 %). Chết ở phòng 8: 18 lượt, phòng 10: 20 lượt. Thuồng Luồng: 29 trận, hạ 9 |
| 8 | Headless trên Mac: `nc2_l3_nguoi_moi.txt` (kịch bản lượt 3) | `--seed=21 --phong=6` | Vẫn chết ở phòng 6, nhưng chậm hơn một chút (dòng 40: 41 máu, lượt 3: 19). `--phong=6` vào phòng mà chưa có kỹ năng nên chỉ để so |

**Ảnh dẫn chứng** (thư mục `anh-2026-10-20-m1-choi-thu-nc2-lan4-p3/`, tất cả từ màn máy thật):
- `so_sanh_mockup_tran_vs_p1_p6_p8_33pt.jpg`: mockup trận cạnh phòng 1, phòng 6 và phòng 8, thu về 33 %.
- `so_sanh_mockup_tran_vs_p2_100pt.jpg`: cắt 600 × 600 px ở 100 %, mockup bên trái, phòng 2 trên máy bên phải (từ ảnh `anh` của kịch bản).
- `so_sanh_mockup_trum_vs_tl_rong_33pt.jpg`: mockup trùm cạnh Thuồng Luồng trồi, Hóa Rồng ở trùm, rồng giữa đòn, 33 %.
- `so_sanh_mockup_the_vs_chon_the_100pt.jpg`: mockup thẻ cạnh màn Chọn kỹ năng phòng 2 trên máy.
- `nc2_l4_p1_giua.jpg`, `nc2_l4_p1_chon_the.jpg`, `nc2_l4_p2_vao.jpg`, `nc2_l4_p2_giua.jpg`, `nc2_l4_p2_sau.jpg`, `nc2_l4_p2_cuoi.jpg`: ảnh `anh` của kịch bản phút đầu.
- `de103_tong_3s.jpg`: tờ toàn bộ lượt bot `de`, 3 s một khung, phòng 1 → THUA.
- `de103_66s.jpg`: phòng 4, dòng gợi ý **"Chạm đúp để Hóa Rồng"** hiện khi Long Khí đầy.
- `de103_118s.jpg`: phòng 7, **Android hiện thông báo "Phone is getting warm — Some features limited"** đè lên HUD.
- `de103_chet_phong8_tong.jpg` (và `de103_141s` … `de103_163s`): phòng 8 từ 48 máu tới THUA, gồm Hóa Rồng lúc 20 máu.
- `q_hh_b_trum_guc_0_5s.jpg`: khoảnh khắc hạ Thuồng Luồng, 0,5 s một khung.

## 2. Chấm điểm (phiếu 07 §9.7, thêm mục đẹp / cá tính)

### Đã tay: 7,5/10 (lượt 3: 7)
**Lên rõ**:
- **Hạ trùm đã có cao trào.** Đòn cuối nổ sao son, Thuồng Luồng chìm xuống hồ, dấu son "TRỪ YÊU" đóng giữa hồ khoảng 1,5 s, rồi bảng "QUA PHÒNG 10"
  mới hiện, số Vỏ sò đếm lên 132 → 182 (`q_hh_b_trum_guc_0_5s.jpg`). Lượt 3 chỉ có bảng giấy trơn trên nền phòng khác.
- Bị đánh thì góc màn loang **vết mực đỏ** (`nc2_l4_p2_giua.jpg`, `de103_151s.jpg`), và Long Quân chớp trắng. Không nghe tiếng vẫn biết mình vừa trúng.
- Hóa Rồng vẫn có băng "HÓA RỒNG" to ở chân tranh, kèm dấu TRỪ YÊU. Số sát thương gộp to dần (19 → 33, `hh_p06_hoa_rong_2.jpg`).
- Chạm thẻ trên máy thật được nhận ngay, màn đóng gọn (`tay_p01_cham_the_2.jpg`). Miếu mở khi vừa bước vào vòng chấm (`tay_p05_mieu_mo_khi_toi_ban_tho.jpg`).

**Chưa tới 8**:
1. Lúc bắt đầu Hóa Rồng màn vẫn **không tối đi** (02 §12 muốn tối 30 % trong 0,1 s). Nền phòng giữ nguyên độ sáng (`hh_p06_hoa_rong.jpg`, `tay_p10_cham_dup_hoa_rong.jpg`).
2. **Máy nóng và tụt khung khi chơi lâu.** Ở phút thứ 2 của lượt bot `de`, Android hiện "Phone is getting warm" đè lên HUD (`de103_118s.jpg`).
   Q đo phòng 8 tụt 48–54 fps lúc đông quái, và p99 khung 32,9 ms. Máy đang sạc và đã nóng sẵn (throttle 4 lúc tôi nhận, throttle 5 lúc trả).
   Người chơi thật sẽ thấy thông báo này và thấy game giật ở phòng 8.
3. Âm thanh: video screenrecord không có tiếng, nên tôi không nghe được. **Chủ dự án cần tự nghe trên máy** (luồng E).

### Đọc được: 7,5/10 (lượt 3: 7)
**Tốt**:
- **Lần đầu Long Khí đầy có dòng "Chạm đúp để Hóa Rồng"** ngay cạnh người chơi (`de103_66s.jpg`). Đây là lỗi thường số 2 lượt 3, F đã sửa.
  Thanh Long Khí khi đầy chuyển sang màu vàng nhũ có "×2" ở cuối, dễ thấy hơn màu chàm cũ (`hh_p05_mieu.jpg`).
- Long Quân được vẽ đè lên Cua Đá và Thuồng Luồng. Lúc bị kẹp ở góc vẫn thấy người, có viền đỏ khi trúng (`de103_156s.jpg`, `hh_p10_tru_yeu.jpg`).
- Màn THUA ghi đúng tên đòn và cách tránh: "Bị hạ bởi: Cua Đá (kẹp càng) — Đừng đứng sát quái, thả tay ở xa để tự đánh" (`de103_163s.jpg`).
- Đạn hồng có vành mực, đạn xanh chanh của Ốc / Sứa và đạn trùm nổi rõ. Vòng đỏ vò dầu và vạch húc đỏ của Cá Kiếm rõ ở 33 %.
- Nước nông (xanh nhạt) khác hẳn nước sâu (chàm sọc), nhìn là biết đi được (`hh_p06.jpg`, phòng 1 của `de103_tong_3s.jpg`).

**Chưa đạt**:
1. **Thanh máu đỏ nhỏ trên đầu Long Quân vẫn còn** (`nc2_l4_p2_giua.jpg`, `kb_vo_dau_chay.jpg`). Mockup không có, HUD đã có thanh máu. Lỗi này còn từ lượt 1.
2. Thông báo "Phone is getting warm" của Android che HUD (máu, số phòng) mấy giây. Đây không phải lỗi giao diện game, nhưng là hậu quả của việc máy nóng (lỗi chặn M5 bên dưới).
3. Miếu đưa thẻ "Hồi 40% máu — Máu đã đầy, không hồi thêm" khi máu đang 100/100 (`kb_mieu_chon.jpg`). Đọc thì hiểu, nhưng người mới vẫn có thể bấm nhầm và mất lượt chọn.

### Công bằng khi chết: 7/10 (lượt 3: 6)
**Tốt hơn**:
- **Hết bức tường phòng 4–6.** Bot `de` chết ở c1_04 12,5 %, c1_05 16,7 %, c1_06 19,6 % (lượt 3: 26 % mỗi sơ đồ). Qua phòng 10 lên **15 %** (lượt 3: 3,3 %).
  Máu mất mỗi phòng tăng dần: phòng 2 mất 11,2, phòng 6 mất 17,6, phòng 8 mất 20,5. Người yếu thấy game khó lên từ từ, không bị chặn đột ngột.
- Bot `trung_binh` qua phòng 10 trong **63,9 %** (Q, 700 lượt), trong khoảng M1 muốn (45–65 %), nhưng sát trần.
- Kịch bản phút đầu của tôi: người mới chỉ đứng bắn và lắc ngang vẫn qua phòng 1–2, còn 54 máu. Mất máu vì đứng yên giữa đạn, tôi thấy là lỗi của tôi.
- Cái chết ở phòng 8 của bot `de` (`de103_chet_phong8_tong.jpg`) đọc được. Người chơi bị dồn vào góc dưới phải, có Cua Đá và Tôm Binh, rồi màn THUA chỉ đúng đòn.

**Trừ điểm**:
1. **Hết Hóa Rồng, người chơi đáp ngay cạnh quái.** Bot `de` Hóa Rồng lúc 20/120 máu ở phòng 8. Rồng bay ra góc dưới phải, và Long Quân được đặt lại đúng chỗ đó,
   sát Cua Đá. Trong khoảng 4 s sau đó máu tụt 20 → 6 → 0 (`de103_154s.jpg`, `de103_156s.jpg`, `de103_158s.jpg`).
   Với trùm, A đã đặt chỗ đáp cách hồ ≥ 48 px, nhưng phòng thường thì chưa có luật cách quái. Người mới dùng rồng để thoát hiểm mà lại chết ngay sau đó thì sẽ thấy oan.
2. `cua_da:kep` vẫn là đòn kết liễu nhiều nhất ở phòng thường (11/51 lượt chết của bot `de`), cùng hạng với `thuong_luong:boi_vong`.
3. Bot `de` hạ Thuồng Luồng 9/29 trận (31 %). Thuồng Luồng vẫn là chỗ khó nhất với người yếu, nhưng đây là trùm nên tôi thấy chấp nhận được.

### Đẹp / cá tính: 8/10 (lượt 3: 7,5)
**Lên rõ**:
- Ở 100 % (`so_sanh_mockup_tran_vs_p2_100pt.jpg`), nét khắc trong game **ngang mockup**: Tôm Binh có râu, đốt vỏ, bóng gạch chéo; tảng đá có lỗ rỗ và mảng đen khắc;
  vò, lưới phao, khúc gỗ đều có nét dao và bóng sọc. Theo luật 06 §0, tôi không thấy chi tiết nào "không in được bằng ván khắc" (không bloom, không gradient mềm).
- Ở 33 % (`so_sanh_mockup_tran_vs_p1_p6_p8_33pt.jpg`), game và mockup cùng một họ. Mười phòng là mười cảnh: mỏ neo và xương cá, xác thuyền, hồ nông và hố tối,
  Miếu hình bầu với mặt trống đồng, lối đá giữa hai hồ, cọc đáy chữ V, bãi nhím biển, hang nhũ đá có cột sáng, hồ chữ S của Thuồng Luồng.
- Thuồng Luồng ở 33 % đã **đủ to và có tính cách**: đầu chiếm gần nửa bề ngang phòng, mào son, răng trắng, mắt khắc chừa trắng, vảy khắc (`so_sanh_mockup_trum_vs_tl_rong_33pt.jpg`).
  Lượt 3 tôi chê trùm còn mảnh, lượt này hết.
- Thẻ kỹ năng và màn Miếu ngang mockup: khung Thường / Quý / Thần, biểu tượng tròn HD, bánh xe Ngũ hành, tia nắng phía sau (`so_sanh_mockup_the_vs_chon_the_100pt.jpg`).
- Dấu son TRỪ YÊU khi trùm gục, vết mực đỏ khi trúng đòn: hai chi tiết nhỏ nhưng rất "tranh khắc", có cá tính riêng.

**Còn thiếu so với mockup** (chỗ chủ dự án từng chê "nhạt, thiếu chi tiết so với game production"):
1. **Chân tranh vẫn chiếm khoảng 17 % đáy màn**, chỉ là một hàng hoa văn lặp. Mockup cho cảnh tràn xuống tận đáy. Trên mọi ảnh 33 %, dải này là chỗ trông "chưa xong" nhất.
2. **Rồng vẫn nhỏ hơn mockup.** Rồng mockup cuộn chữ S, cao khoảng 60 % màn, đầu đâm vào miệng trùm. Rồng trong game cao khoảng 35–40 % màn, thân gần thẳng (`so_sanh_mockup_trum_vs_tl_rong_33pt.jpg`).
3. **Trận trong game "yên" hơn mockup.** Mockup có vệt lao vàng bay thành chùm, lửa trại, vùng báo trước gạch đỏ, số to "142" khung đỏ. Lao trong game mảnh và nhỏ,
   ít vệt; khung trận ở 33 % trông thưa hơn mockup dù đồ vật đã đủ.
4. Thuồng Luồng trồi lên chưa có **bọt sóng xoắn Đông Sơn** quanh chỗ trồi như Ngư Tinh trong mockup. Chỉ có rồng mới có mây xoắn.
5. Bảng "QUA PHÒNG 10" và THUA vẫn là hộp giấy trơn, chỉ có con dấu nhỏ ở góc. Dấu TRỪ YÊU lúc trùm gục khá nhỏ (khoảng 2 ô).

## 3. Lỗi chặn

**Lỗi chặn M1: không có** (theo phiếu 07 §9.7 của tôi).

Dẫn lại từ báo cáo máy của Q, **chặn M5, không chặn M1**, chủ **D / F**:
- Pixel 3 nóng nhanh: Android hiện "Phone is getting warm" ở phút thứ 2 (`de103_118s.jpg`), throttle 5, vỏ 51 °C. Phòng 8 tụt 48–54 fps, p99 khung 32,9 ms (ngưỡng 20),
  cảnh xấu nhất ≈ 37 fps, PSS 432 MB (ngưỡng 250). Lượt này máy đang sạc và đã nóng từ trước, nên cần đo lại khi máy nguội và rút sạc.
  Gợi ý của Q: gom lô đạn / hạt / lớp giấy (F), nén VRAM cho nền phòng và tờ quái (D), nạp trước hình trùm (A/F).

## 4. Lỗi thường

1. **Hết Hóa Rồng thì đáp sát quái ở phòng thường** (`de103_154s` → `de103_158s`). *A* (`scripts/core/`, phần chỗ đáp sau rồng): chọn ô đáp cách mọi quái ≥ 40 px
   và không ở góc kẹt, như đã làm cho hồ trùm. Có thể thêm 0,5 s bất tử sau khi đáp. *Q*: thêm một kịch bản `hoa_rong_dap_phong_thuong`.
2. **Màn không tối lúc bắt đầu Hóa Rồng** (02 §12). *F* (`scripts/view/`): phủ tối 30 % trong 0,1 s rồi mờ dần, rung nhẹ khi rồng chạm quái lớn.
3. **Chân tranh trống 17 % đáy màn.** *D / F*: cho cảnh phòng tràn xuống (lá dừa, sóng, lưới), hoặc dùng dải này cho thứ có ích như thanh Long Khí to, tên kỹ năng đang có.
   Mockup không có dải này.
4. **Rồng nhỏ hơn mockup.** *D* (`tools/sinh_hinh/`, `assets/`): rồng cuộn chữ S cao 9–10 ô, thêm mây xoắn dọc thân. Lỗi này còn từ lượt 2.
5. **Thuồng Luồng trồi chưa có bọt sóng xoắn.** *D*: thêm hình bọt sóng Đông Sơn. *F*: hiện bọt quanh chỗ trồi và chỗ lặn.
6. **Nhịp phòng ngắn**: bot `de` sạch phòng trung vị 14,4 s, phòng 1 chỉ 8,6 s. 02 §13 muốn 25–45 s. Q đo theo THIET_KE_MAN §7.3 (±30 % trung vị) thì đạt,
   nhưng so với 02 §13 thì vẫn ngắn. *C / G*: quyết định chốt theo tiêu chí nào và ghi lại vào docs/02 §13. Lỗi này còn từ lượt 1.
7. **Máy nóng, tụt khung ở phòng 8**: như mục 3. *D / F*. Tôi xếp vào lỗi thường cho M1 vì làm mất cảm giác "đã tay" khi chơi lâu.

## 5. Lỗi nhỏ

1. Thanh đỏ nhỏ trên đầu Long Quân. *F*: bỏ đi, hoặc chỉ hiện khi máu dưới 30 %. Còn từ lượt 1.
2. Miếu đưa thẻ "Hồi 40% máu" khi máu đầy. *A / C* (`data/`, phần bể thẻ Miếu): máu đầy thì thay bằng lựa chọn khác (ví dụ Vỏ sò hoặc +máu tối đa).
3. `thuy_song_cham` (Sóng Chậm): bot `de` có thẻ này qua phòng 10 **0/16 lượt** (−15,0 điểm %). Mẫu nhỏ, và với `trung_binh` Q đo vẫn trong ±15. *C*: theo dõi ở mẫu lớn hơn.
4. Cùng kịch bản `nc2_l4_phut_dau.txt`, `--seed=5`: phòng 1 ra số giống hệt trên Mac và Pixel 3, nhưng **phòng 2 lệch một đòn** (dòng 56: Mac 76, máy 68; dòng 69: Mac 60, máy 54).
   Có thể do lệnh `anh` trên máy chụp mất thời gian (dòng 46 → 50 trên máy mất khoảng 8 s thay vì 3 s). *Q*: kiểm lại `anh` có làm lệch nhịp mô phỏng không. Không ảnh hưởng tới người chơi.
5. Màn THUA và QUA PHÒNG 10 vẫn là hộp giấy trơn. *D / F*: thêm tranh khắc nhỏ (Thuồng Luồng bị chém, hoặc Long Quân ngã), dấu TRỪ YÊU to hơn.

Chưa kiểm lại lượt này: màn Hồi sinh mời "30 Ngọc" khi đang có 0 Ngọc (lỗi nhỏ lượt 3). Bot không dừng ở màn này nên video không có. *F* tự xem lại.

## 6. Đối chiếu với lượt 3

| Lượt 3 | Bây giờ |
|---|---|
| Lỗi chặn 1: phòng 4–6 là bức tường, bot `de` qua phòng 10 chỉ 3,3 % | **Đã sửa**: 15 %, chết ở c1_04–06 còn 12–20 %, độ khó tăng dần tới phòng 8 |
| Lỗi chặn 2: hạ trùm xong nạp phòng 11, hồi đầy máu, không có khoảnh khắc trùm gục | **Đã sửa**: nền là phòng trùm, có nổ, trùm chìm, dấu TRỪ YÊU, đếm Vỏ sò |
| Lỗi chặn 3: Miếu chỉ mở khi dí ngón vào bàn thờ | **Đã sửa**: mở khi bước vào vòng chấm (≈ 3,4 s kéo) |
| Quái thường che mất Long Quân | **Đã sửa**: Long Quân vẽ đè lên Cua Đá, có viền đỏ khi trúng |
| Người mới không biết khi nào Hóa Rồng | **Đã sửa**: dòng "Chạm đúp để Hóa Rồng", thanh Long Khí vàng khi đầy |
| Thuồng Luồng mảnh | **Đã sửa**: đầu to, mào son, đọc được ở 33 % |
| Chạm thân `oc_con` / `oc_muon_hon` là nguồn mất máu lớn | **Đỡ hơn**: Ốc bật lùi sau khi chạm (`oc_con:cham` −29 % mỗi lượt ở `trung_binh`), nhưng vẫn là đòn trúng nhiều thứ 2 ở bot `de` |
| Màn không tối lúc Hóa Rồng | **Còn** |
| Rồng cỡ một nửa mockup | **Còn**, khá hơn chút |
| Chân tranh trống | **Còn** |
| Thanh đỏ trên đầu Long Quân | **Còn** |
| Nhịp phòng 14–16 s | **Còn** (14,4 s) |
| Mac và Pixel 3 ra số giống nhau | **Lệch một đòn** ở phòng 2 trong kịch bản có nhiều lệnh `anh` (lỗi nhỏ 4) |

## 7. Lượt sau nên làm

- Chạm tay cả một lượt từ phòng 1 tới Thuồng Luồng bằng `input motionevent` (Q đề nghị thêm `pixel3.sh giu_keo`), để cảm nhận nước nông làm chậm, lưới và bãi triều bằng tay.
- Đo lại máy nóng và tụt khung ở phòng 8 khi máy nguội, rút sạc, và một agent dùng máy liền 5 phút.
- Chủ dự án nghe âm thanh trên máy (luồng E).
- Kiểm chỗ đáp sau Hóa Rồng ở phòng thường sau khi A sửa.
