# Âm thanh — `godot/assets/am/`

**SINH RA bằng code** — không sửa tay. Nguồn: `tools/sinh_am/` (06 §7). Chạy lại:

```bash
python3 tools/sinh_am/tat_ca.py      # sinh + kiểm (từ games/lac-long-quan/)
python3 tools/sinh_am/kiem_am.py     # chỉ kiểm: đỉnh, RMS, LUFS, clipping, chỗ nối lặp
```

Cách dùng trong game: autoload `AmThanh` (`scripts/audio.gd`) — `AmThanh.play("sfx_trung_quai")`, `AmThanh.play_sim_event(e)`, `AmThanh.play_music("nh_c1")`, `AmThanh.set_boss_layer(true)`, `AmThanh.duck_music(true)`, `AmThanh.set_nightmare(true)`. Siêu dữ liệu (bus, số tiếng tối đa, khoảng tối thiểu, đổi cao độ, sự kiện gợi ý) ở `danh_sach.json`.

## Nhạc (OGG Vorbis q4, 44,1 kHz mono, lặp liền mạch)

| id | Tên | Nhịp | Ô nhịp | Dài (s) | LUFS | Đỉnh thật (dBTP) | KB | Nối lặp |
|---|---|---|---|---|---|---|---|---|
| `nhac/nh_c1.ogg` | Biển Đông Dậy Sóng | 110.0 | 36 | 78.55 | -18.0 | -2.5 | 536 | đạt |
| `nhac/nh_trum.ogg` | Trừ Yêu | 132.0 | 36 | 65.45 | -18.1 | -3.4 | 495 | đạt |
| `nhac/nh_trum_lop2.ogg` | lớp lop2: trống dồn gấp đôi, bật khi trùm < 30% máu | 132.0 | 36 | 65.45 | -20.5 | -5.6 | 639 | đạt |

Lặp: độ dài = số nguyên ô nhịp, điểm lặp ở đầu ô 1; phần ngân vượt cuối bản được cộng vòng vào đầu bản, nền sóng tạo tuần hoàn → mẫu cuối nối mẫu đầu liền mạch (kiểm trên bản OGG đã giải mã). Ác Mộng dùng cùng bản: `AmThanh.set_nightmare(true)` hạ cao độ 1 nửa cung + lọc thông thấp nhẹ. **Cao độ hạ bằng `pitch_scale` 0,944 nên nhịp cũng chậm 5,6%** (nh_c1 110 → 103,8 BPM, nh_trum 132 → 124,6 BPM; lớp 2 vẫn đồng bộ) — cố ý: nặng nề hơn hợp Ác Mộng, không tốn CPU như `AudioEffectPitchShift` (FFT) trên điện thoại. Muốn giữ nhịp thì sinh sẵn bản Ác Mộng (thêm ~1 MB OGG mỗi bản).

Lớp 2 của `nh_trum` lọc cao 200 Hz, nén đỉnh mềm và dồn phách/mõ/trống cơm "tình" (1–4 kHz) để vẫn nghe rõ trên loa điện thoại; `kiem_am.py` bắt buộc bật lớp 2 làm bản to thêm ≥ 2 LU sau lọc thông cao 400 Hz (giả lập loa nhỏ).

## Hiệu ứng (WAV 16-bit, 44,1 kHz mono)

Nhóm `m1` = 20 hiệu ứng ưu tiên của M1; `m1_them` = cần cho nội dung M1 (Cá Kiếm húc, Miếu hồi máu). Cột *Sự kiện* là loại sự kiện mô phỏng (`Events.*`, scripts/core/events.gd) tự phát âm đó khi lớp view chuyển sự kiện vào `AmThanh.play_sim_event(e)` (điều kiện xem `su_kien` trong danh_sach.json). Âm giao diện (thẻ, nút) do lớp ui gọi `AmThanh.play(id)`.

| id | Mô tả | Nhóm | Bus | Tối đa | Cách (ms) | Dài (s) | Đỉnh (dBFS) | RMS (dB) | Tụt loa nhỏ (dB) | Sự kiện |
|---|---|---|---|---|---|---|---|---|---|---|
| `sfx_lao_nem` | Vút ngắn (nhiễu dải quét xuống) — ném Lao Đồng | m1 | HieuUng | 3 | 40 | 0.15 | -10.2 | -22.5 | 0.0 | attack_fired |
| `sfx_trung_quai` | Bịch + tách kim loại — đạn ta trúng quái | m1 | HieuUng | 4 | 35 | 0.25 | -6.1 | -24.7 | 2.3 | enemy_hit |
| `sfx_chi_mang` | Keng cao — chí mạng | m1 | HieuUng | 3 | 50 | 1.10 | -5.1 | -24.9 | 0.1 | enemy_hit |
| `sfx_quai_chet` | Bụp + nhiễu ngắn — hạ quái thường | m1 | HieuUng | 4 | 30 | 0.39 | -5.0 | -25.0 | 3.1 | enemy_killed |
| `sfx_trum_chet` | Nổ lớn + cồng ngân — hạ trùm phụ (Thuồng Luồng) / trùm | m1 | HieuUng | 1 | 0 | 4.66 | -3.0 | -20.1 | 3.0 | enemy_killed |
| `sfx_tinh_anh_chet` | Nổ lớn + chuông nhỏ — hạ Tinh Anh | m1 | HieuUng | 2 | 0 | 2.06 | -3.5 | -23.3 | 2.9 | enemy_killed |
| `sfx_nguoi_trung` | Thịch trầm + đàn bầu trượt xuống ngắn — Long Quân trúng đòn | m1 | HieuUng | 2 | 80 | 0.50 | -3.0 | -15.3 | 3.6 | player_hit |
| `sfx_ne` | Xẹt cao, rất ngắn — né sát ("Né!") | m1 | HieuUng | 2 | 60 | 0.09 | -10.4 | -22.3 | 0.0 | near_miss |
| `sfx_hoa_rong` | Gầm: đàn bầu trượt xuống + sóng ào — kích hoạt Hóa Rồng | m1 | HieuUng | 1 | 0 | 2.40 | -3.0 | -15.9 | 4.6 | dragon_started |
| `sfx_hoa_rong_ket` | Sóng vỡ — hết Hóa Rồng | m1 | HieuUng | 1 | 0 | 1.30 | -4.0 | -22.2 | 0.1 | dragon_ended |
| `sfx_long_khi_day` | Chuông ngũ cung đi lên 3 nốt — Long Khí đầy | m1 | HieuUng | 1 | 0 | 2.98 | -5.0 | -23.4 | 0.0 | long_khi_full |
| `sfx_nhat_so` | Lách cách vỏ sò — nhặt vỏ sò | m1 | HieuUng | 3 | 30 | 0.08 | -10.5 | -27.4 | 0.0 | pickup_collected |
| `sfx_the_lat` | Lật thẻ (phát 3 lần cách 0,08 s) | m1 | GiaoDien | 3 | 40 | 0.11 | -9.1 | -24.9 | 1.0 |  |
| `sfx_the_hiem` | Trống đồng "tùng" — thẻ Quý/Thần lật ra | m1 | GiaoDien | 2 | 0 | 2.80 | -3.0 | -21.9 | 4.4 |  |
| `sfx_chon_the` | Mõ — chọn thẻ | m1 | GiaoDien | 2 | 0 | 0.25 | -5.0 | -23.3 | 0.3 |  |
| `sfx_cua_mo` | Chiêng — sạch phòng, cửa đồng mở | m1 | HieuUng | 1 | 0 | 2.96 | -4.0 | -18.6 | 2.2 | door_opened |
| `sfx_quai_hien` | Lấp lánh — quái hiện (vòng sáng 0,6 s) | m1 | HieuUng | 2 | 120 | 0.65 | -11.2 | -23.1 | 0.0 | enemy_spawn_started |
| `sfx_dan_dich` | "Píu" nhỏ, âm lượng thấp — quái bắn | m1 | HieuUng | 3 | 60 | 0.09 | -15.0 | -25.2 | 0.0 | bullet_spawned |
| `sfx_bao_truoc` | Tiếng cảnh báo ngắn — vạch/vòng báo trước xuất hiện | m1 | HieuUng | 2 | 150 | 0.17 | -8.0 | -17.9 | 0.0 | telegraph_started |
| `sfx_ui_cham` | Mõ nhỏ — chạm nút | m1 | GiaoDien | 2 | 40 | 0.25 | -10.0 | -28.4 | 0.0 |  |
| `sfx_huc` | Vút mạnh — quái húc (Cá Kiếm) | m1_them | HieuUng | 2 | 100 | 0.40 | -5.4 | -19.3 | 0.3 | enemy_dash |
| `sfx_hoi_mau` | Sáo đi lên nhẹ — hồi máu (Miếu, thẻ Hồi 15%) | m1_them | HieuUng | 1 | 0 | 1.10 | -6.0 | -15.0 | 0.0 | player_healed |
| `sfx_trum_chuyen_pha` | Cồng lớn — trùm chuyển pha | m2 | HieuUng | 1 | 0 | 3.65 | -3.0 | -22.5 | 4.2 | phase_changed |
| `sfx_trum_gam` | Gầm (nhiễu + FM trầm) — trùm gầm (Ngư Tinh đòn C) | m2 | HieuUng | 1 | 0 | 1.30 | -3.0 | -12.0 | 5.2 | boss_roar |

Nhóm `m2` = sinh sẵn cho Ngư Tinh (M2), chưa dùng ở M1. Trùm phụ (Thuồng Luồng) và trùm chết → `sfx_trum_chet` (sự kiện `enemy_killed` có `boss = true`); Tinh Anh chết → `sfx_tinh_anh_chet`.

**Loa nhỏ**: mỗi hiệu ứng đo độ to ngắn hạn (cửa sổ 100 ms, trọng số K) ở dải đầy đủ và sau lọc thông cao 400 Hz bậc 4 (giả lập loa điện thoại); `kiem_am.py` báo lỗi nếu tụt quá 6 dB. Cột *Tụt loa nhỏ* dưới đây.

### Ngoại lệ đổi cao độ (06 §7.4 quy định ±5%)

- `sfx_trum_chet` ±0% — cồng G2/G3/D4 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; một lần mỗi trùm
- `sfx_nguoi_trung` ±2% — đàn bầu trượt từ G4 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; giữ ±2% để vẫn chống lặp
- `sfx_hoa_rong` ±0% — tiếng gầm đàn bầu A2/A3 trùng điệu nhạc chương; một lần mỗi Hóa Rồng, không cần chống lặp
- `sfx_long_khi_day` ±0% — chuông G5–A5–C6 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền
- `sfx_the_hiem` ±2% — trống đồng + chuông A5; giữ ±2%
- `sfx_chon_the` ±2% — mõ ở cao độ của bộ gõ trong nhạc; giữ ±2%
- `sfx_cua_mo` ±0% — chiêng G3 + cồng G2 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; một lần mỗi phòng
- `sfx_bao_truoc` ±0% — hai xung A–E là tín hiệu cảnh báo phải nhận ra ngay; đổi cao độ làm mất tính nhất quán
- `sfx_ui_cham` ±3% — mõ nhỏ giao diện; giữ ±3%
- `sfx_hoi_mau` ±0% — sáo C5–D5–F5–G5 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền
- `sfx_trum_chuyen_pha` ±0% — cồng A2/A3 — mang cao độ ngũ cung; ±5% (≈ ±0,85 nửa cung) làm lệch thang và đánh nhau với nhạc nền; một lần mỗi pha
- `sfx_trum_gam` ±3% — gầm của trùm, một lần mỗi đòn; giữ ±3%

Còn lại theo 06 §7.3 (làm ở mốc sau): `sfx_no_ban`, `sfx_riu_xoay`, `sfx_long_chau`, `sfx_khien_chan`, `sfx_no_toa`, `sfx_tho_dat`, `sfx_ong`, `sfx_ma_troi`, `sfx_song_quet`, `sfx_sat_nung_nhat`, `sfx_sat_nung_trung`, `sfx_trong_danh`, `sfx_pha_giap`, `sfx_nuoc_dang`, `sfx_duoi_rung`, `sfx_ui_khac`, `sfx_ui_thieu`, `sfx_ui_thuong`; nhạc `nh_lang`, `nh_c2`, `nh_c3`, `nh_ket`, `st_thang`, `st_thua`.

Dung lượng: hiệu ứng 2.50 MB / 6 MB · nhạc 1.63 MB / 12 MB. Kiểm: 0 lỗi.
