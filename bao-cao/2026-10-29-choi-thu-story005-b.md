# Chơi thử story 005 (chương 2 "Long Biên (đêm)") — người chơi B (29/10/2026)

Người chơi: agent chơi thử độc lập "nguoi-b" (vai như các lượt story 001: người chơi Archero-like / roguelite di động lâu năm, khó tính). Tôi không viết mã game.
Tiêu chí: story 005 tiêu chí 7 (`production/epics/lac-long-quan-tru-yeu/story-005-chuong-2.md`), phiếu `docs/07 §9.7`.
Không sửa mã hay dữ liệu game. File mới: báo cáo này và `bao-cao/anh-2026-10-29-choi-thu-story005-b/` (12 ảnh JPG 540 px + `.gdignore`).

## 0. Lượt này chạy thế nào (đọc trước)

- **Máy: Pixel 3 thật qua USB** (Android 12, 1080 × 2160, serial 89NX0C3U2). Nhiệt lúc đầu cpu 54,6 °C, `throttle=1`.
  **Không mở cửa sổ Godot nào trên Mac.**
- APK trên máy là bản 28/10 20:17 (cũ hơn HEAD), nên tôi chạy `choi` một lần: build HEAD `f42c12a` (21 s) + cài + mở.
- Giữ máy `giu nguoi-b 60` (00:29), trả `tha nguoi-b` (00:55). Chỉ đụng gói `com.example.laclongquan`. Xóa các file `llq_quay_*.mp4` của tôi trên máy.
- Cách chơi: chạm / kéo thật qua `vuot` / `cham` (adb), bot `trung_binh` có hình, kịch bản `trum_ho_tinh`, quay `screenrecord`, cắt khung bằng ffmpeg.
- **Giới hạn:** adb trễ ~0,4 s mỗi lệnh và tôi không nhìn màn lúc kéo; tôi chơi "mù" theo nhịp né trái–phải–lên–xuống. Rung và trễ chạm: NOT ASSESSED.
  Nhạc `nh_c2`: không nghe được (không có âm thanh trong bản quay). Tỉ lệ thắng 25–35% của bot: tôi chỉ chạy 2 lượt bot có hình, không đo lại số thống kê.

| # | Cờ | Làm gì | Kết quả chính |
|---|---|---|---|
| 1 | `--chuong=2 --phong=1 --ho-so=vong1_day --seed=11` | chơi tay phòng 1–2, quay 100 s | Phòng 1–2 sạch, 2 lần chọn thẻ. Không mất máu đáng kể |
| 2 | `--chuong=2 --ho-so=vong1_day --tu-dong=trung_binh --seed=21` | bot cả chương (bản thử dừng ở phòng 10), quay | **Qua phòng 10 lúc 3:46**, 44 quái, thắng Cáo Ba Đuôi với **1/140 → 9/140 máu**. Hóa Rồng ở phòng 4, Miếu phòng 5 (Vảy Rồng Mẹ) |
| 3 | `--phong=16 --the-tu-dong --het-sau=0 --vu-khi=riu_xeo --tu-dong=trung_binh --seed=23` | bot phòng 16 → 20 bằng Rìu Xéo | **Chết ở phòng 18 lúc 1:20** — "Dơi Đêm (chạm thân)". Phòng 17 (lồng chim, cáo bầy) mất 49 → 23 máu |
| 4 | `--phong=20 --het-sau=0 --vu-khi=riu_xeo --seed=5 --ky-nang=<8 thẻ>` | chơi tay Hồ Tinh | Chết 0:53 (lần 1), hồi sinh bằng quảng cáo giả, chết lần 2 — "Hồ Tinh (lua_cao)". Trùm còn ~6/9 đốt |
| 5 | kịch bản `trum_ho_tinh.txt` `--do-kho=ac_mong` | Hồ Tinh Ác Mộng, quay 21 s | Hình Ác Mộng chàm đậm hơn, đọc được. Kịch bản (viết cho máu 5.500) chưa tới pha 2 ở 8.800 máu — đúng, không phải lỗi |
| 6 | kịch bản `trum_ho_tinh.txt` (Thường) | pha 2: 3 bóng người | `ho_tinh = duoi:6 nguoi:co ban:3` → đi về bản thật → `nguoi:khong ban:1`, `trum_gia = 0`. Ảnh `trum_ho_tinh_pha2.png` (ảnh 10) |
| 7 | `--phong=10 --het-sau=0 --the-tu-dong=trung_binh --ho-so=vong1_day --vu-khi=riu_xeo --seed=8` | chơi tay Cáo Ba Đuôi, quay 95 s | **Chết 1:09** — "Cáo Ba Đuôi (lua_cao)". Trùm còn ~10% máu |

`log` các lượt: 0 dòng `SCRIPT ERROR` / crash / ANR thấy trong phần tôi đọc (dòng `KIỂM` của kịch bản đều chạy).

## 1. Nhận xét theo trọng tâm

### Đọc được trên sàn chàm đêm — **tốt, hơn chương 1 ở phần quái**
- Sàn chàm đá lát + viền mực đậm làm mọi thứ nổi: đạn hồng viền trắng và xanh chanh đọc rất rõ, cả ở ảnh nhỏ (ảnh 01, 02, 05).
- Cáo Lửa, Hồ Ly, Dơi Đêm màu cam đỏ / kem viền mực, tách nền tốt. Tinh Anh có viền son, có mẹo "Quái viền son là Tinh Anh" (ảnh 02).
- Ma Trơi (xanh ngọc nhạt, mặt trắng) đọc được ở cỡ thật. Ở ảnh 50% vẫn thấy, nhưng nhạt nhất trong bầy.
- Vạch vồ (dải đỏ trong suốt) của Cáo Ba Đuôi và Hồ Tinh đọc được khi đứng xa (ảnh 08). **Khi trùm ở sát người (≤ 40 px) thì vạch quá ngắn,
  gần như nằm dưới thân cáo** (ảnh 05, Cáo Ba Đuôi vồ khi người chơi ở 1 máu) — không còn là báo trước.
- Yêu Binh khiên / giáo: chỉ thấy lướt trong video bot, **chưa đủ khung để chấm riêng hướng khiên và vạch giáo 0,5 s** — NOT ASSESSED riêng mục này.

### Cáo Ba Đuôi (phòng 10) — **đọc được, vui, nhưng mẹo mở đầu sai và màn thua không chỉ đòn**
- Phân thân **đọc được ngay**: bản thật có lửa hồng tụ ở 3 chóp đuôi, bản giả đuôi trắng trơn (ảnh 04). Đúng thiết kế.
- Lửa cáo đuổi (A) và vồ chéo (B) có nhịp rõ. Hạ trùm có dấu triện "TRỪ YÊU" to giữa màn (ảnh 06) — cao trào tốt.
- **Mẹo mở đầu ghi "Trùm phụ: né vạch son, đánh lúc nó trồi lên"** (ảnh 03) — câu của Thuồng Luồng. Cáo không lặn / trồi. Người mới sẽ chờ một thứ không có.
- **Màn "QUA PHÒNG 10" chương 2 ghi "Hết bản thử — Thuồng Luồng đã bị trừ"** (ảnh 07) dù vừa hạ Cáo Ba Đuôi.

### Hồ Tinh (phòng 20) — **đẹp, pha 2 công bằng; lửa cáo là điểm yếu lớn nhất của chương**
- Pha 1: hình cáo trắng 9 đuôi chóp lửa, cỡ lớn, đọc ngay. Vạch vồ đỏ rõ (ảnh 08).
- **Pha 2 (3 bóng người) — tìm được bản thật**: bản thật có **3 lưỡi lửa cam sau lưng + vòng tròn trắng có ngọn lửa** trên đầu,
  hai bản giả chỉ là áo lông chim trắng (ảnh 10). Ở cỡ 540 px vẫn thấy ngay. Kịch bản xác nhận: đi về bản thật → hiện hình, bản giả tan, `trum_gia = 0`.
  Đây là cơ chế hay nhất của chương.
- **Lửa cáo (A) giết tôi 3/3 lần ở hai trùm.** Lý do tôi thấy trên video:
  1. Quả lửa cáo nhỏ (≈ 6–8 px), màu cam–vàng, **cùng tông với Rìu Xéo / Lao của người chơi** (cũng vàng cam). Giữa 4–6 vật bay vàng quanh người,
     tôi không tách được cái nào là của địch trên khung hình nhỏ.
  2. Màn THUA ghi **"Bị hạ bởi: Hồ Tinh (lua_cao)"** — lộ id thô — và mẹo chung **"Đạn hồng và xanh chanh là đạn địch — kéo ngang để lách giữa hai viên"** (ảnh 09).
     Mẹo này **sai cho đúng đòn vừa giết**: lửa cáo không hồng, không xanh chanh, và đạn đuổi thì không "lách giữa hai viên" được.
     Tôi biết mình chết vì gì (lửa cáo), nhưng màn Kết quả không dạy cách né (chạy vòng để nó quay 60°/s không kịp, hoặc dụ đâm cột).
- Pha 3 (nước dâng, bão lửa F xoắn): **không tới được** (chơi tay chết ở pha 1–2; bot hồ sơ `vong1_day` chết ở phòng 18). NOT ASSESSED bằng mắt.
- Ác Mộng (ảnh 11): sàn chuyển chàm đậm, giảm bão hòa, Hồ Tinh và đạn hồng vẫn nổi. Đọc được.

### Rìu Xéo — **có lực, nhưng màu trùng với lửa địch**
- Vòng cung đi–về thấy rõ, số sát thương to (21, 42 khi chí mạng), chỉ một loạt bay cùng lúc — đúng luật, không rối.
- Cảm giác "boomerang" có, nhưng lúc rìu đang bay thì người đứng không đánh, nên khi trùm chạy xa người chơi thấy "đứng không" ~1 s. Chấp nhận được với vũ khí này.
- Màu vàng cam của rìu (và lao) trùng với lửa cáo — xem lỗi 1.

### Cơ chế phòng
- Thấy: lò gạch, rổ / sọt (vật phá), lồng chim, cống, gai lau, đầm. Lồng chim + bầy Cáo Lửa ở phòng 17 làm bot mất 26 máu trong ~10 s — dày nhưng đọc được.
- Cống ngập, kẹp, lau cháy lan: **không bắt được khung báo trước đủ rõ** trong video bot để chấm "vui hay nhiễu". NOT ASSESSED riêng.
  Không thấy cơ chế nào gây chết khó hiểu.

### Nhịp phòng 1–20 và độ khó với `vong1_day`
- Phòng 1–4 nhanh (bot ~20–30 s / phòng). Phòng 6 trở đi có Tinh Anh + bầy cáo, áp lực rõ. Miếu phòng 5 nghỉ tay đúng chỗ.
- Bot tới Cáo Ba Đuôi ở 3:46 và thắng với 1 máu; bot từ phòng 16 chết ở phòng 18 (Dơi Đêm chạm thân, giữa bầy 5–6 con). Hai lượt này
  hợp với mục tiêu 25–35% thắng: **khó, có lúc sát nút**. Với người chơi Archero-like, cảm giác "khó nhưng công bằng" đúng ở phòng thường;
  ở hai trùm thì khó **vì lửa cáo khó nhìn**, không chỉ vì đòn khó.
- So với chương 1: hình đẹp hơn và đủ chất (sàn đêm, cáo, Hồ Tinh hóa người). Chương 1 có mẹo + màn thua viết riêng cho Thuồng Luồng; chương 2 chưa có (lỗi 2, 3).

## 2. Chấm điểm (07 §9.7)

| Mục | Điểm | Vì sao |
|---|---|---|
| **Đã tay** | **7** | Số sát thương to, chớp trắng quái, "Né!", Hóa Rồng "cuộn sóng Long Biên", triện "TRỪ YÊU" khi hạ trùm phụ đều có và đúng nhịp trên Pixel 3. Rìu Xéo đi–về có lực. Chưa 8: rìu bay làm khoảng "đứng không"; rung / trễ chạm không cảm được. |
| **Đọc được** | **7** | Đạn hồng / xanh chanh, quái, vạch vồ khi xa, phân thân Cáo Ba Đuôi, bản thật Hồ Tinh pha 2, Ác Mộng: đều đọc được, kể cả 50%. Trừ: **lửa cáo nhỏ cùng tông vàng cam với vũ khí người chơi**; vạch vồ quá ngắn khi trùm ở sát. |
| **Công bằng khi chết** | **6** | 5 lần chết (3 tay, 1 bot ở phòng 18, 1 hồi sinh): đều chỉ ra được đòn. Nhưng 3/3 lần chết ở trùm là lửa cáo, màn Kết quả hiện id thô `lua_cao` và **mẹo sai** (đạn hồng / xanh chanh, lách giữa hai viên). Mốc 7 cần "lẽ ra phải né thế nào" — chương 2 chưa nói được. |

**Kết luận phiếu (người B): CHƯA ĐẠT** — 7 / 7 / **6**, 0 lỗi chặn. Mục "công bằng" lên 7 khi sửa lỗi 1 + 2 (đều nhỏ, không đổi luật chơi).

## 3. Lỗi

| # | Mức | Lỗi | Bằng chứng | Đề xuất sửa |
|---|---|---|---|---|
| 1 | thường | Lửa cáo (đòn A của Cáo Ba Đuôi và Hồ Tinh, đạn đuổi) nhỏ và cùng tông vàng cam với Rìu Xéo / Lao của người chơi. Giết tôi 3/3 lần ở trùm. | ảnh 05, 09; video Hồ Tinh 76–88 s | Đổi lửa cáo sang **hồng–đỏ son có lõi trắng** như họ đạn địch (hoặc viền hồng 2 px), to lên ~10–12 px, để **vệt đuôi 3 khung** cho thấy hướng đuổi. Giữ vàng cam độc quyền cho vũ khí người chơi. |
| 2 | thường | Màn THUA chương 2 hiện id thô `(lua_cao)` và mẹo chung "Đạn hồng và xanh chanh… lách giữa hai viên" — sai cho lửa cáo. `assets/data/meo.json` → `trum` chỉ có `thuong_luong`. | ảnh 09; màn thua phòng 10 | Thêm `trum.cao_ba_duoi` và `trum.ho_tinh` vào `meo.json` (tên đòn tiếng Việt: "lửa cáo", "vồ", "phân thân", "ba bóng người", "mưa lửa", "bão lửa") + câu né, ví dụ lửa cáo: "Lửa cáo quay chậm — chạy vòng hoặc dụ nó đâm cột". Khi thiếu mục, hiện tên đòn chung thay vì id. |
| 3 | thường | Mẹo mở đầu trùm phụ chương 2: "Trùm phụ: né vạch son, đánh lúc nó trồi lên" (câu Thuồng Luồng, `src/ui/hud.gd:42/391`). | ảnh 03 | Mẹo theo trùm: Cáo Ba Đuôi → "Bản thật có lửa ở 3 chóp đuôi — đánh bản giả là nổ lửa". |
| 4 | nhỏ | Màn "QUA PHÒNG 10" chương 2 ghi "Hết bản thử — Thuồng Luồng đã bị trừ" (`src/ui/run_overlay.gd:461`, tên cứng). | ảnh 07 | Lấy tên trùm phụ của chương đang chơi (`chuong.json` → `trum_phu`). |
| 5 | nhỏ | Vạch vồ đỏ dài theo khoảng cách tới người chơi; khi trùm ở sát (≤ 40 px) vạch gần như nằm dưới thân cáo. | ảnh 05 | Vạch tối thiểu 96 px (hết đường lao thật), hoặc thêm dấu "!" trên đầu cáo như đòn của Thuồng Luồng. |
| 6 | nhỏ | Ma Trơi là quái nhạt nhất trên sàn chàm (xanh ngọc nhạt). | ảnh 01 | Viền mực 1 px đậm hơn hoặc quầng xanh nhạt quanh thân. |

Không lỗi chặn. Không thấy crash, kẹt, hay chết không rõ nguyên nhân.

## 4. Tiêu chí 7 của story 005 (phần nhìn được)

| Tiêu chí | Trên Pixel 3 lượt này |
|---|---|
| "đã tay", "đọc được", "công bằng" ≥ 7 | B: 7 / 7 / **6** → chưa đạt. Cần phiếu A. |
| 0 lỗi chặn | Đạt (0 chặn, 3 thường, 3 nhỏ). |
| Hồ Tinh pha 2: bản thật tìm được bằng lửa sau lưng | Đạt (ảnh 10, kịch bản `trum_ho_tinh` trên máy). |
| Ác Mộng đọc được | Đạt ở Hồ Tinh pha 1 (ảnh 11). |
| Pha 3 nước dâng / bão lửa F | NOT ASSESSED (không tới được). |
| Yêu Binh khiên / giáo, cơ chế cống / kẹp / lau cháy | NOT ASSESSED riêng (chỉ thấy lướt trong video bot). |

## 5. Ảnh (Pixel 3, 540 px rộng)

`bao-cao/anh-2026-10-29-choi-thu-story005-b/`:
01 phòng 3 lò gạch, Ma Trơi · 02 phòng 6 Tinh Anh + bầy Cáo Lửa, mẹo viền son · 03 Cáo Ba Đuôi, mẹo sai "trồi lên" ·
04 Cáo Ba Đuôi phân thân (bản thật có lửa ở đuôi) · 05 vồ sát người, vạch ngắn · 06 hạ Cáo Ba Đuôi, triện "TRỪ YÊU" ·
07 "QUA PHÒNG 10" ghi Thuồng Luồng · 08 Hồ Tinh pha 1, vạch vồ · 09 THUA "Hồ Tinh (lua_cao)" + mẹo sai ·
10 Hồ Tinh pha 2, 3 bóng người (bản thật trái dưới, lửa sau lưng) · 11 Hồ Tinh Ác Mộng · 12 THUA phòng 18 "Dơi Đêm (chạm thân)".

## 6. Tái hiện

- Cáo Ba Đuôi: `pixel3.sh chay --chuong=2 --phong=10 --het-sau=0 --the-tu-dong=trung_binh --ho-so=res://tests/ho_so/vong1_day.json --vu-khi=riu_xeo --seed=8`,
  chơi tay vòng `vuot` bốn góc (135,420 → ±50, ±60) mỗi 0,7 s.
- Hồ Tinh: `chay --chuong=2 --phong=20 --het-sau=0 --vu-khi=riu_xeo --seed=5 --ky-nang=tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_xuyen_giap,hoa_lua_thieu`.
- Pha 2: `chay --kich-ban=res://tests/kich_ban/trum_ho_tinh.txt` + cờ trong `docs/TESTING.md`.
- Video và kịch bản chơi tay ở scratchpad của phiên (không vào repo).
