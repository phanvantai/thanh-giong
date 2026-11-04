# Âm thanh — `assets/am/`

**SINH RA bằng code** — không sửa tay. Nguồn: `tools/sinh_am/` (06 §7). Chạy lại:

```bash
python3 tools/sinh_am/tat_ca.py      # sinh + kiểm (từ gốc repo)
python3 tools/sinh_am/kiem_am.py     # chỉ kiểm: đỉnh, RMS, LUFS, clipping, chỗ nối lặp
```

Cách dùng trong game: autoload `AmThanh` (`src/audio.gd`) **tự nghe** mọi `RunController` vào cây cảnh (`events_emitted`): hiệu ứng theo sự kiện, đổi nhạc theo loại phòng, lớp 2 nhạc trùm, Ác Mộng, cận chết — lớp view không cần chuyển sự kiện. Lớp ui gọi `AmThanh.play("sfx_ui_cham")`, `AmThanh.play_card_flip(bac)`; Cài đặt gọi `AmThanh.set_music_volume(x)` / `set_sfx_volume(x)`; thoát gọi `AmThanh.shutdown()`. Siêu dữ liệu (bus, số tiếng tối đa, khoảng tối thiểu, đổi cao độ, ưu tiên, sự kiện) ở `danh_sach.json`.

## Nhạc (OGG Vorbis q4, 44,1 kHz mono, lặp liền mạch)

| id | Tên | Nhịp | Ô nhịp | Dài (s) | LUFS | Đỉnh thật (dBTP) | KB | Nối lặp |
|---|---|---|---|---|---|---|---|---|
| `nhac/nh_c1.ogg` | Biển Đông Dậy Sóng | 110.0 | 36 | 78.55 | -18.0 | -2.5 | 536 | đạt |
| `nhac/nh_c2.ogg` | Hang Cáo Đêm | 96.0 | 32 | 80.00 | -18.0 | -1.6 | 476 | đạt |
| `nhac/nh_trum.ogg` | Trừ Yêu | 132.0 | 36 | 65.45 | -18.1 | -3.4 | 495 | đạt |
| `nhac/nh_trum_lop2.ogg` | lớp lop2: trống dồn gấp đôi, bật khi trùm < 30% máu | 132.0 | 36 | 65.45 | -20.5 | -5.6 | 639 | đạt |
| `nhac/nh_lang.ogg` | Làng Ven Biển | 72.0 | 20 | 66.67 | -18.0 | -1.6 | 383 | đạt |
| `nhac/st_thang.ogg` | Thắng lượt (đoạn ngắn) | 120.0 | 2 | 4.00 | -18.0 | -2.1 | 26 | — (đoạn ngắn, không lặp) |
| `nhac/st_thua.ogg` | Thua (đoạn ngắn) | 80.0 | 1 | 3.00 | -17.9 | -5.7 | 16 | — (đoạn ngắn, không lặp) |
| `nhac/nh_c3.ogg` | Rừng Thiêng | 104.0 | 34 | 78.46 | -18.0 | -1.6 | 544 | đạt |
| `nhac/nh_ket.ogg` | Rồng Tiên | 60.0 | 18 | 72.00 | -18.0 | -3.6 | 425 | đạt |
| `nhac/nh_c4.ogg` | Bến Phong Châu | 90.0 | 30 | 80.00 | -18.0 | -2.0 | 563 | đạt |
| `nhac/nh_c5.ogg` | Trâu Sơn | 96.0 | 32 | 80.00 | -18.0 | -1.6 | 526 | đạt |

Lặp: độ dài = số nguyên ô nhịp, điểm lặp ở đầu ô 1; phần ngân vượt cuối bản được cộng vòng vào đầu bản, nền sóng tạo tuần hoàn → mẫu cuối nối mẫu đầu liền mạch (kiểm trên bản OGG đã giải mã). Ác Mộng dùng cùng bản: `AmThanh.set_nightmare(true)` hạ cao độ 1 nửa cung + lọc thông thấp nhẹ. **Cao độ hạ bằng `pitch_scale` 0,944 nên nhịp cũng chậm 5,6%** (nh_c1 110 → 103,8 BPM, nh_c2 96 → 90,6 BPM, nh_c3 104 → 98,2 BPM, nh_c4 90 → 85,0 BPM, nh_c5 96 → 90,6 BPM, nh_trum 132 → 124,6 BPM; lớp 2 vẫn đồng bộ) — cố ý: nặng nề hơn hợp Ác Mộng, không tốn CPU như `AudioEffectPitchShift` (FFT) trên điện thoại. Muốn giữ nhịp thì sinh sẵn bản Ác Mộng (thêm ~1 MB OGG mỗi bản).

`nh_lang` dài 20 ô (66,7 s) chứ không 64 s như 06 §7.2: 64 s × 72 BPM = 19,2 ô, không đặt điểm lặp ở đầu ô được. Làng / Chọn chương (không có RunController) gọi `AmThanh.play_village_music()`; Miếu, Chợ tự đổi sang `nh_lang` theo `nhac_theo_phong`. Đoạn ngắn (`lap = false`, không lặp, mẫu cuối về 0): sự kiện `run_ended` → `thang` → `st_thang`, `het_lat_cat` → `st_thang`, `thua` → `st_thua` (thay cho tắt nhạc dần); `bo` (bỏ lượt) vẫn tắt nhạc dần. Nhịp của đoạn ngắn chỉ để đặt nốt (st_thang 120 BPM × 2 ô = 4 s, st_thua 80 BPM × 1 ô = 3 s).

`nh_c2` (Hang Cáo Đêm, chương 2 — `chuong.json` → `nhac`): 96 BPM × 32 ô = 80 s đúng 06 §7.2. Cùng ngũ cung C D F G A nhưng hát theo **điệu Oán** (06 §7.1): mọi nốt Xự (D) và Cống (A) vào non −30 cent, nhấn lên rồi rung rộng ±30 cent 4,5 Hz (`giai_dieu(..., oan=True)`). Sáo điệu Oán dẫn, mõ hai tiếng so le, cồng trầm mở mỗi câu (06); thêm đàn bầu đáp và độc tấu trượt (chữ ký cả bộ), trống cơm "tùng" thưa, dây gảy trầm, nền đêm (gió hang, dế, giọt nước) thay sóng; sáo/đàn bầu có vang hang dội vòng (giữ lặp liền). Trùm phụ/trùm chương 2 vẫn `nh_trum`, Miếu/Chợ vẫn `nh_lang`.

`nh_c3` (Rừng Thiêng, chương 3 — `chuong.json` → `nhac`): 104 BPM × 34 ô = 78,5 s (06 §7.2 ghi 80 s: 80 s × 104 BPM = 34,67 ô, không đặt điểm lặp ở đầu ô được) = 2 ô mở (chiêng một mình) + 8 câu × 4 ô. Xoay quanh Xê (G) trên cùng ngũ cung C D F G A. Chiêng Mường ostinato so le (06 §7.1; bộ 6 chiếc A2 C3 D3 F3 G3 A3 — F3 thay E3 để giữ đúng thang), trống đồng Đông Sơn (vệt đồng sáng), sáo dẫn, đàn đá điểm xuyết (06); thêm đàn bầu đáp và độc tấu trượt, dây gảy trầm, phách tre thưa, nền rừng (lá xào xạc, chim gọi). Chiêng con quãng 8 trên đỡ phách lẻ để ostinato còn nghe trên loa điện thoại. Trùm phụ/trùm chương 3 vẫn `nh_trum`, Miếu/Chợ vẫn `nh_lang`.

`nh_c4` (Bến Phong Châu, chương 4 — bản 1.1 "Bọc trăm trứng", docs/10 §4 #15; `chuong.json` → `nhac`): 90 BPM × 30 ô = 80,0 s = 2 ô mở (nước chảy + dây gảy) + 7 câu × 4 ô. Xoay quanh Cống (A) trên cùng ngũ cung C D F G A. Sáo dẫn (Âu Cơ), trống đồng Đông Sơn (đất Văn Lang), dây gảy cao chạy móc như nước chảy + lướt ngũ cung cuối câu căng, đàn bầu đáp và độc tấu trượt, chiêng Mường chỉ mở câu (không ostinato như nh_c3), cồng thưa, đàn đá điểm xuyết, dây gảy trầm, phách tre ở câu có đà; nền sông (dòng nước + róc rách), chim, giọt nước. Trống đồng nén đỉnh mềm để giữ −18 LUFS ở ≤ −1 dBTP. Trùm phụ (Ngạc Ngư) / trùm (Giao Long) vẫn `nh_trum`, Miếu/Chợ vẫn `nh_lang`.

`nh_c5` (Trâu Sơn, chương 5 — bản 1.2 "Ngựa sắt", docs/11 §2 #17; `chuong.json` → `nhac`): 96 BPM × 32 ô = 80,0 s = 4 ô mở (trống trận + tù và gọi quân) + 7 câu × 4 ô. Xoay quanh Xang (F) trên cùng ngũ cung C D F G A. Trận đánh giặc ở Vũ Ninh, khí thế mà trang nghiêm: trống đồng đi đều mỗi phách, trống cơm "ta-ta" móc kép chen trước phách (vó ngựa phi), chiêng Mường F3 / C3 phách 1 và 3 ở câu có đà, cồng trầm mỗi câu, tù và gọi quân, sáo dẫn, đàn bầu đáp và độc tấu trượt (câu 4 nửa nhịp cho người chơi thở), dây gảy trầm, phách tre ở câu căng; nền gió đồng + rền xa. Trống nén đỉnh mềm để giữ −18 LUFS ở ≤ −1 dBTP. Trùm phụ (Châu Chấu Chúa) / trùm (Yêu Khói Binh) vẫn `nh_trum`, Miếu/Chợ vẫn `nh_lang`.

`nh_ket` (Rồng Tiên — tranh truyện, lời kết): 60 BPM × 18 ô = 72 s đúng 06 §7.2; **bản lặp** (06 xếp trong 6 bản lặp) nên màn lời kết đọc lâu bao nhiêu cũng không tắt giữa chừng. Đàn bầu độc tấu + sáo (06), dây gảy trầm ngân, trống đồng khẽ mở mỗi câu, cồng/chuông đồng, nền biển + gió núi rất khẽ; khép về Hò (C). Lớp ui gọi `AmThanh.play_ending_music()` (trộn chéo 2 s) — sau khi lượt cuối đã hết (`run_ended`) hoặc khi không có RunController; giữa lượt thì bị bỏ như `play_music`.

Lớp 2 của `nh_trum` lọc cao 200 Hz, nén đỉnh mềm và dồn phách/mõ/trống cơm "tình" (1–4 kHz) để vẫn nghe rõ trên loa điện thoại; `kiem_am.py` bắt buộc bật lớp 2 làm bản to thêm ≥ 2 LU sau lọc thông cao 400 Hz (giả lập loa nhỏ).

## Hiệu ứng (WAV 16-bit, 44,1 kHz mono)

Nhóm `m1` = 20 hiệu ứng ưu tiên của M1 (08 §1); `m1_them` = cần cho nội dung M1 (Cá Kiếm húc, hồi máu, Thuồng Luồng, Hóa Rồng, Miếu, kỹ năng theo bậc, Lửa Lan, cận chết); `m1_vat_the` = vật tương tác và địa hình của thiết kế màn mới (vò sành, vò dầu rái, lưới, cọc đáy, nước nông, bãi triều, sò tai tượng) + nhũ vàng (06 §0). Giao diện theo Khắc gỗ & Mực: lật thẻ = lật tờ giấy dó (`sfx_the_lat`), chọn = đóng triện son (`sfx_chon_the`). Cột *Sự kiện* là loại sự kiện mô phỏng (`Events.*`, src/core/events.gd) tự phát âm đó (điều kiện, biến thể âm lượng/cao độ: `su_kien` trong danh_sach.json). *Ưu tiên* 0–3: hết kênh thì cướp kênh ưu tiên thấp nhất; ≥ 2 không bị trần 8 tiếng mới mỗi khung.

| id | Mô tả | Nhóm | Bus | Tối đa | Cách (ms) | Ưu tiên | Dài (s) | Đỉnh (dBFS) | RMS (dB) | Tụt loa nhỏ (dB) | Sự kiện |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `sfx_lao_nem` | Vút ngắn (nhiễu dải quét xuống) — ném Lao Đồng | m1 | HieuUng | 3 | 40 | 0 | 0.15 | -10.2 | -22.5 | 0.0 | attack_fired |
| `sfx_trung_quai` | Bịch + tách kim loại — đạn ta trúng quái | m1 | HieuUng | 4 | 35 | 1 | 0.25 | -6.1 | -24.7 | 2.3 | enemy_hit |
| `sfx_chi_mang` | Keng cao — chí mạng | m1 | HieuUng | 3 | 50 | 2 | 1.10 | -5.1 | -24.9 | 0.1 | enemy_hit |
| `sfx_quai_chet` | Bụp + nhiễu ngắn — hạ quái thường | m1 | HieuUng | 4 | 30 | 1 | 0.39 | -5.0 | -25.0 | 3.1 | enemy_killed |
| `sfx_trum_chet` | Nổ lớn + cồng ngân — hạ trùm phụ (Thuồng Luồng) / trùm | m1 | HieuUng | 1 | 0 | 3 | 4.66 | -3.0 | -20.1 | 3.0 | enemy_killed |
| `sfx_tinh_anh_chet` | Nổ lớn + chuông nhỏ — hạ Tinh Anh | m1 | HieuUng | 2 | 0 | 2 | 2.06 | -3.5 | -23.3 | 2.9 | enemy_killed |
| `sfx_nguoi_trung` | Thịch trầm + đàn bầu trượt xuống ngắn — Long Quân trúng đòn | m1 | HieuUng | 2 | 80 | 3 | 0.50 | -3.0 | -15.3 | 3.6 | player_hit |
| `sfx_ne` | Xẹt cao, rất ngắn — né sát ("Né!") | m1 | HieuUng | 2 | 60 | 1 | 0.09 | -10.4 | -22.3 | 0.0 | near_miss, player_dodged |
| `sfx_hoa_rong` | Gầm: đàn bầu trượt xuống + sóng ào — kích hoạt Hóa Rồng | m1 | HieuUng | 1 | 0 | 3 | 2.40 | -3.0 | -15.9 | 4.6 | dragon_started |
| `sfx_hoa_rong_ket` | Sóng vỡ — hết Hóa Rồng (sóng nước bán kính 40) | m1 | HieuUng | 1 | 0 | 2 | 1.30 | -4.0 | -22.2 | 0.1 | dragon_wave |
| `sfx_long_khi_day` | Chuông ngũ cung đi lên 3 nốt — Long Khí đầy | m1 | HieuUng | 1 | 0 | 2 | 2.98 | -5.0 | -23.4 | 0.0 | long_khi_full |
| `sfx_nhat_so` | Lách cách vỏ sò — nhặt vỏ sò | m1 | HieuUng | 3 | 30 | 0 | 0.08 | -10.5 | -27.4 | 0.0 | pickup_collected |
| `sfx_the_lat` | Lật tờ giấy dó — lật thẻ (phát 3 lần cách 0,08 s) | m1 | GiaoDien | 3 | 40 | 1 | 0.15 | -9.0 | -30.4 | 0.3 |  |
| `sfx_the_hiem` | Trống đồng "tùng" — thẻ Thần lật ra (02 §12: chỉ Thần có trống đồng) | m1 | GiaoDien | 2 | 0 | 1 | 2.80 | -3.0 | -21.9 | 4.4 |  |
| `sfx_the_quy` | Chuông ngọc nhỏ — thẻ Quý lật ra (không trống đồng: 02 §12 dành trống đồng cho Thần) | m1_them | GiaoDien | 3 | 40 | 1 | 1.65 | -8.0 | -25.2 | 0.0 |  |
| `sfx_chon_the` | Đóng triện son lên giấy — chọn thẻ, chọn ở Miếu | m1 | GiaoDien | 2 | 0 | 1 | 0.20 | -5.0 | -23.6 | 3.8 |  |
| `sfx_cua_mo` | Chiêng — sạch phòng, cửa đồng mở; tiếng chiêng của Thần khí Chiêng Đồng | m1 | HieuUng | 1 | 0 | 2 | 2.96 | -4.0 | -18.6 | 2.2 | door_opened, skill_proc |
| `sfx_quai_hien` | Lấp lánh — quái hiện (vòng sáng 0,6 s) | m1 | HieuUng | 2 | 120 | 0 | 0.65 | -11.2 | -23.1 | 0.0 | enemy_spawn_started |
| `sfx_dan_dich` | "Píu" nhỏ, âm lượng thấp — quái bắn | m1 | HieuUng | 3 | 60 | 0 | 0.09 | -15.0 | -25.2 | 0.0 | bullet_spawned |
| `sfx_bao_truoc` | Tiếng cảnh báo ngắn — vạch/vòng báo trước xuất hiện | m1 | HieuUng | 2 | 150 | 2 | 0.17 | -8.0 | -17.9 | 0.0 | telegraph_started |
| `sfx_ui_cham` | Mõ nhỏ — chạm nút | m1 | GiaoDien | 2 | 40 | 1 | 0.25 | -10.0 | -28.4 | 0.0 |  |
| `sfx_huc` | Vút mạnh — quái húc (Cá Kiếm) | m1_them | HieuUng | 2 | 100 | 1 | 0.40 | -5.4 | -19.3 | 0.3 | enemy_dash |
| `sfx_hoi_mau` | Sáo đi lên nhẹ — hồi máu (Miếu, thẻ Hồi 15%) | m1_them | HieuUng | 1 | 400 | 2 | 1.10 | -6.0 | -15.0 | 0.0 | player_healed |
| `sfx_song_quet` | Sóng ào ngang — Thuồng Luồng quẫy đuôi (đòn C), phun tia nước (Ác Mộng D) | m1_them | HieuUng | 1 | 200 | 2 | 0.95 | -4.0 | -20.9 | 0.5 | enemy_action, telegraph_ended |
| `sfx_nuoc_lan` | Tõm + bọt sủi — Thuồng Luồng lặn xuống (đầu đòn B) | m1_them | HieuUng | 1 | 300 | 2 | 0.61 | -6.0 | -22.9 | 5.7 | enemy_action |
| `sfx_nuoc_troi` | Ầm nước tung + gầm ngắn — Thuồng Luồng trồi lên (đòn B) | m1_them | HieuUng | 1 | 300 | 3 | 1.40 | -3.1 | -19.4 | 2.6 | enemy_action, telegraph_ended |
| `sfx_rong_trung` | Nước quất + bịch — thân rồng (Hóa Rồng) trúng quái, sóng nước kết thúc | m1_them | HieuUng | 3 | 70 | 1 | 0.22 | -8.1 | -25.0 | 2.4 | enemy_hit, enemy_action |
| `sfx_no_toa` | Nổ bụp lan — Lửa Lan (quái đang Cháy chết thì nổ) | m1_them | HieuUng | 2 | 80 | 1 | 0.60 | -5.0 | -23.9 | 2.9 | skill_proc, enemy_hit |
| `sfx_mieu` | Chuông đồng ngân + gió hương — vào Miếu (phòng 5, 15) | m1_them | HieuUng | 1 | 0 | 2 | 3.53 | -6.5 | -23.3 | 0.3 | room_started |
| `sfx_ky_nang_quy` | Chuông ngọc 2 nốt — nhận kỹ năng bậc Quý | m1_them | GiaoDien | 1 | 0 | 2 | 2.47 | -7.0 | -24.7 | 0.0 | skill_taken |
| `sfx_ky_nang_than` | Trống đồng + chuông ngũ cung đi lên — nhận kỹ năng bậc Thần / Song Kỹ / Thần khí | m1_them | GiaoDien | 1 | 0 | 3 | 3.90 | -3.0 | -21.6 | 0.5 | skill_taken, relic_gained |
| `sfx_trong_danh` | Trống đồng "tùng" vang — Thần khí Trống Đồng (sóng âm mỗi 6 s); Mộc Tinh (M4) | m1_them | HieuUng | 2 | 150 | 2 | 2.20 | -4.0 | -21.8 | 4.7 | skill_proc, dragon_wave |
| `sfx_can_chet` | Tim đập "thịch-thịch" lặp — cận chết (máu ≤ 25%) | m1_them | HieuUng | 1 | 0 | 3 | 0.72 | -6.0 | -27.7 | 4.6 |  |
| `sfx_vo_go` | Cộc gốm sành — đạn trúng vò sành / vò dầu rái (chưa vỡ) | m1_vat_the | HieuUng | 3 | 45 | 1 | 0.25 | -9.0 | -26.9 | 0.6 | prop_hit |
| `sfx_vo_vo` | Sành vỡ loảng xoảng — vò sành vỡ (rơi vỏ sò / Long Khí), vò dầu vỡ | m1_vat_the | HieuUng | 2 | 60 | 2 | 0.67 | -5.0 | -27.8 | 0.9 | prop_broken |
| `sfx_dau_chay` | Xèo dầu rái bắt lửa (0,6 s, dâng dần tới lúc nổ) — vò dầu cháy âm ỉ | m1_vat_the | HieuUng | 3 | 50 | 2 | 0.60 | -7.0 | -23.5 | 0.0 | prop_ignited |
| `sfx_vo_dau_no` | Nổ dầu rái "ầm — phừng" + mảnh sành — vò dầu nổ (hai phe) | m1_vat_the | HieuUng | 3 | 70 | 3 | 1.40 | -3.8 | -23.0 | 2.9 | prop_exploded, dragon_wave |
| `sfx_luoi_rach` | Dây gai đứt phựt phựt — Hóa Rồng xé lưới chài | m1_vat_the | HieuUng | 2 | 90 | 1 | 0.40 | -7.0 | -25.7 | 0.0 | prop_broken |
| `sfx_coc` | Cốc gỗ + kẽo kẹt — Cá Kiếm húc trúng cọc đáy (choáng; cọc không gãy) | m1_vat_the | HieuUng | 2 | 100 | 2 | 0.35 | -5.0 | -22.6 | 2.3 | enemy_action |
| `sfx_dam_da` | Rầm đục + sỏi lăn — Cá Kiếm húc vào đá / vách / cửa đóng (choáng) | m1_vat_the | HieuUng | 2 | 100 | 1 | 0.45 | -6.0 | -25.2 | 4.5 | enemy_action |
| `sfx_loi_nuoc` | Bì bõm — Long Quân lội nước nông / bãi triều đang dâng (mỗi bước) | m1_vat_the | HieuUng | 2 | 120 | 0 | 0.15 | -12.0 | -29.9 | 0.4 | player_waded |
| `sfx_trieu_bao` | Bọt xô rì rào dâng dần (1 s) — bãi triều sắp dâng | m1_vat_the | HieuUng | 1 | 500 | 1 | 1.10 | -11.0 | -27.1 | 0.3 | tide_changed |
| `sfx_trieu_dang` | Sóng tràn ào lên bãi — triều dâng (bãi `t` thành nước nông) | m1_vat_the | HieuUng | 1 | 500 | 1 | 1.58 | -9.0 | -26.2 | 0.1 | tide_changed |
| `sfx_trieu_rut` | Nước rút rỉ rả + óc ách — triều rút (cả lúc sạch phòng) | m1_vat_the | HieuUng | 1 | 500 | 1 | 1.32 | -12.0 | -28.8 | 0.6 | tide_changed |
| `sfx_so_mo` | Vỏ sò kẽo kẹt hé + bọt — sò tai tượng mở (2 s, bắn trúng nhả ngọc) | m1_vat_the | HieuUng | 1 | 500 | 0 | 0.36 | -13.0 | -29.2 | 0.4 | clam_changed |
| `sfx_so_ngoc` | Ngọc trai lóc cóc + chuông ngọc — bắn trúng sò đang mở (+8 Long Khí) | m1_vat_the | HieuUng | 2 | 60 | 2 | 1.09 | -7.1 | -21.8 | 0.0 | clam_pearl |
| `sfx_nhu_vang` | Nhũ vàng: lá kim nhũ sột soạt + rải chuông đồng lấp lánh — kèm Hóa Rồng, kỹ năng Thần, thẻ Thần | m1_vat_the | HieuUng | 2 | 150 | 2 | 1.29 | -9.0 | -26.1 | -0.0 | dragon_started |
| `sfx_trum_chuyen_pha` | Cồng lớn — trùm chuyển pha | m2 | HieuUng | 1 | 0 | 3 | 3.65 | -3.0 | -22.5 | 4.2 | phase_changed |
| `sfx_trum_gam` | Gầm (nhiễu + FM trầm) — trùm xuất hiện (Thuồng Luồng, Ngư Tinh), đòn có tiếng gầm | m1_them | HieuUng | 1 | 800 | 3 | 1.30 | -3.0 | -12.0 | 5.2 | boss_roar, boss_appeared, enemy_spawn_started |
| `sfx_vo_ngua` | Vó ngựa sắt phi "cộc-cộc-CỘC" + lửa phụt — Thánh Gióng cưỡi Ngựa Sắt (thay tiếng gầm Hóa Rồng) | m1_them | HieuUng | 1 | 0 | 3 | 1.99 | -3.1 | -21.8 | 0.7 | dragon_started |

Nhóm `m2` = sinh sẵn cho Ngư Tinh (M2), chưa dùng ở M1. Trùm phụ (Thuồng Luồng) và trùm chết → `sfx_trum_chet` (sự kiện `enemy_killed` có `boss = true`); Tinh Anh chết → `sfx_tinh_anh_chet`.

### Sự kiện chưa có hằng (đề nghị luồng A) và sự kiện tự suy

- *(không còn sự kiện chờ hằng — mọi loại luật âm dùng đã có trong events.gd)*
- `telegraph_ended` — uid, kind, owner, owner_kind, owner_boss — vạch/vòng/quạt hết giờ, chủ còn sống *(audio.gd tự suy từ `world.telegraphs`)*
- `player_waded` — vao (bước đầu xuống nước), tile — mỗi LOI_NUOC.buoc_px px Long Quân đi trong ô nước nông / triều dâng *(audio.gd tự suy từ `world.telegraphs`)*

Luật im lặng (khớp thì không phát, đứng trước luật chung): `enemy_hit` {"source": "chay"}, `enemy_hit` {"source": "doc"}, `enemy_hit` {"source": "thuy_nuoc_xoay"}, `telegraph_started` {"soft": true}, `enemy_hit` {"source": "vo_dau"}, `prop_hit` {"hp": 0}.

### Trộn âm (06 §7.4)

- Bus (dB cộng vào thanh âm lượng): `Nhac` mặc định 70% -2 dB, `HieuUng` mặc định 90% +0 dB, `GiaoDien` mặc định 90% -2 dB.
- Nhạc nhường (bus Nhac lùi khi tiếng lớn phát): `sfx_trum_chet` -8 dB 3 s, `sfx_tinh_anh_chet` -3 dB 1 s, `sfx_nguoi_trung` -3 dB 0.3 s, `sfx_hoa_rong` -5 dB 1.6 s, `sfx_nuoc_troi` -3 dB 0.8 s, `sfx_ky_nang_than` -4 dB 1.4 s, `sfx_vo_dau_no` -4 dB 0.5 s, `sfx_trum_chuyen_pha` -4 dB 1.5 s, `sfx_trum_gam` -5 dB 1.2 s, `sfx_vo_ngua` -5 dB 1.6 s. Sạch phòng −6 dB trong 2 s; Miếu/Chợ phát `nh_lang` (khi thiếu file thì nhạc chương −6 dB).
- Cận chết: máu ≤ 25% bật `sfx_can_chet` lặp (-5 dB), nhạc -3 dB; tắt khi máu > 32%, chết, hết lượt.
- Nhạc theo phòng: `phu` → `nh_trum`, `trum` → `nh_trum`, `mieu` → `nh_lang`, `cho` → `nh_lang`; còn lại nhạc chương (`chuong.json` → `nhac`, mặc định `nh_c1`). Chết: nhạc tắt dần; hồi sinh: phát lại. Trùm < 30% máu: lớp 2.
- Thẻ theo bậc (`AmThanh.play_card_flip(bac)`): thuong: `sfx_the_lat` +0 dB; quy: `sfx_the_lat` +0 dB + `sfx_the_quy` +0 dB; than: `sfx_the_lat` +0 dB + `sfx_the_hiem` +0 dB + `sfx_nhu_vang` -6 dB. Nhận kỹ năng Quý/Thần (sự kiện `skill_taken`): thêm `sfx_ky_nang_quy` / `sfx_ky_nang_than`.
- Mỗi id đổi cao độ ngẫu nhiên ±`cao_do` và không lặp lại gần đúng cao độ lần trước; tối đa 8 tiếng mới mỗi khung (tiếng ưu tiên ≥ 2 luôn được phát).

**Loa nhỏ**: mỗi hiệu ứng đo độ to ngắn hạn (cửa sổ 100 ms, trọng số K) ở dải đầy đủ và sau lọc thông cao 400 Hz bậc 4 (giả lập loa điện thoại); `kiem_am.py` báo lỗi nếu tụt quá 6 dB. Cột *Tụt loa nhỏ* dưới đây.

### Ngoại lệ đổi cao độ (06 §7.4 quy định ±5%)

- `sfx_trum_chet` ±0% — cồng G2/G3/D4 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; một lần mỗi trùm
- `sfx_nguoi_trung` ±2% — đàn bầu trượt từ G4 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; giữ ±2% để vẫn chống lặp
- `sfx_hoa_rong` ±0% — tiếng gầm đàn bầu A2/A3 trùng điệu nhạc chương; một lần mỗi Hóa Rồng, không cần chống lặp
- `sfx_long_khi_day` ±0% — chuông G5–A5–C6 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền
- `sfx_the_hiem` ±2% — trống đồng + chuông A5; giữ ±2%
- `sfx_the_quy` ±2% — chuông A5–E6 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; giữ ±2%
- `sfx_cua_mo` ±0% — chiêng G3 + cồng G2 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; một lần mỗi phòng
- `sfx_bao_truoc` ±0% — hai xung A–E là tín hiệu cảnh báo phải nhận ra ngay; đổi cao độ làm mất tính nhất quán
- `sfx_ui_cham` ±3% — mõ nhỏ giao diện; giữ ±3%
- `sfx_hoi_mau` ±0% — sáo C5–D5–F5–G5 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền
- `sfx_nuoc_troi` ±3% — đòn trùm một lần mỗi chu kỳ, có tiếng gầm; giữ ±3%
- `sfx_mieu` ±0% — chuông C5/G5/C6 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; một lần mỗi Miếu
- `sfx_ky_nang_quy` ±0% — chuông A5–D6 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền
- `sfx_ky_nang_than` ±0% — trống đồng + chuông G5–A5–C6–D6 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền
- `sfx_trong_danh` ±2% — trống đồng — cao độ thân trống trùng bộ gõ trong nhạc; giữ ±2%
- `sfx_can_chet` ±0% — nhịp tim lặp liên tục — đổi cao độ mỗi lần bật nghe như đổi người; giữ nguyên
- `sfx_so_ngoc` ±2% — chuông G6–C7 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; giữ ±2%
- `sfx_nhu_vang` ±0% — rải chuông ngũ cung C6–F7 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; phát kèm tiếng chính (đã đổi cao độ riêng)
- `sfx_trum_chuyen_pha` ±0% — cồng A2/A3 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; một lần mỗi pha
- `sfx_trum_gam` ±3% — gầm của trùm, một lần mỗi đòn; giữ ±3%
- `sfx_vo_ngua` ±3% — keng vó sắt + trống đồng; một lần mỗi Ngựa Sắt; giữ ±3%

Id mới ngoài danh sách 42 của 06 §7.3 (đề nghị thêm vào tài liệu): `sfx_nuoc_lan`, `sfx_nuoc_troi`, `sfx_rong_trung`, `sfx_mieu`, `sfx_ky_nang_quy`, `sfx_ky_nang_than`, `sfx_can_chet`, `sfx_the_quy`; vật tương tác (THIET_KE_MAN §3.4): `sfx_vo_go`, `sfx_vo_vo`, `sfx_dau_chay`, `sfx_vo_dau_no`, `sfx_luoi_rach`, `sfx_coc`, `sfx_dam_da`, `sfx_loi_nuoc`, `sfx_trieu_bao`, `sfx_trieu_dang`, `sfx_trieu_rut`, `sfx_so_mo`, `sfx_so_ngoc`, `sfx_nhu_vang`.

Tiếng kèm (`kem`, phát cùng lúc mỗi lần tiếng chính phát): `sfx_hoa_rong` + `sfx_nhu_vang` -1 dB; `sfx_ky_nang_than` + `sfx_nhu_vang` -4 dB; `sfx_vo_ngua` + `sfx_nhu_vang` -4 dB.

Tự suy từ trạng thái World (audio.gd `_process`): lội nước nông mỗi 20 px → `player_waded`. Quái húc đâm vật chặn: AI (huc.gd) phát `enemy_action` "dam" + `tile` = ô chặn trước mặt (`coc` → `sfx_coc`, `nuoc_sau` → `sfx_rong_trung`, còn lại → `sfx_dam_da`). Tiếng kèm phát ở bus của tiếng chính; `play_card_flip` phát mọi lớp ở bus GiaoDien. Đòn làm vỡ vò (`prop_hit` hp 0) im — chỉ tiếng vỡ.

Còn lại theo 06 §7.3 (làm ở mốc sau): `sfx_no_ban`, `sfx_riu_xoay`, `sfx_long_chau`, `sfx_khien_chan`, `sfx_tho_dat`, `sfx_ong`, `sfx_ma_troi`, `sfx_sat_nung_nhat`, `sfx_sat_nung_trung`, `sfx_pha_giap`, `sfx_nuoc_dang`, `sfx_duoi_rung`, `sfx_ui_khac`, `sfx_ui_thieu`, `sfx_ui_thuong`.

Dung lượng: hiệu ứng 5.12 MB / 6 MB · nhạc 4.52 MB / 12 MB. Kiểm: 0 lỗi.
