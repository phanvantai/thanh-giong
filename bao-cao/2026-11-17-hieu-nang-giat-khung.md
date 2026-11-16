# Hiệu năng — giật khung (perf/giat-khung) — 16–17/11

Người làm: Hermes (mini PC Linux, Godot 4.7.2 Linux + export template, adb). Máy: Pixel 3 (89NX0C3U2), bản release đo (`build_do`).
Lý do: người chơi kêu "lag ở một số đoạn". Đo gốc: 60 fps trung bình nhưng cứ ~10 s lại một khung 40–150 ms.

## 1. Kết quả A/B (cùng bot `trung_binh`, seed 1, 300 s, máy nguội < 45 °C trước mỗi lượt)

| Chỉ tiêu | Bản gốc (main) | Bản mới | |
|---|---|---|---|
| Chương 1: khung > 33 ms | 29 | **19** | −34% |
| Chương 1: khung chậm nhất | 152,4 ms | **50,5 ms** | |
| Chương 4: khung > 33 ms (phòng 1–9) | 30 | **21** | −30% |
| Chương 4: khung chậm nhất | 117,7 ms | **71,7 ms** | |
| PerfProbe cảnh xấu nhất: p99 / max | 19,62 / 50,76 ms | **17,84 / 38,30 ms** | |
| Draw call PerfProbe (trung vị / tối đa) | 42 / 55 | 41 / 55 | |
| fps trung bình | 60,5 | 60,7 | |

Khung giật GIỮA TRẬN (số sát thương đầu, "Né!", quái mới hiện, biến rồng, vào phòng trùm) đã hết. Khung > 33 ms còn lại nằm ở hai lúc
chuyển cảnh: dựng phòng mới (cắt cảnh tức thì, 30–45 ms = 1 khung rớt) và mở bảng chọn thẻ (một phần là thời gian bot quyết định).

## 2. Nguyên nhân đo được (SpikeTrace trên máy) → sửa

| Lúc | Đo (Pixel 3) | Sửa |
|---|---|---|
| Vào phòng trùm | 148 ms: nạp OGG nhạc trùm 74 ms, meo.json 24 ms, tờ trùm | `audio.gd`: nạp nền nhạc của chương lúc vào lượt; `hud.gd`: đọc meo.json lúc dựng màn |
| Số nổi / "Né!" lần đầu | 20–35 ms (nạp LabelSettings + dựng glyph + viền) | `world_view.gd`: `_warm_popup_fonts` + vẽ chữ mẫu ngoài màn ở khung đầu |
| Quái / rồng / ngựa / lửa lau lần đầu | 5–30 ms (Basis chuyển mã) | `_preload_run_assets`: nạp nền mọi tờ của chương lúc vào lượt |
| Dựng phòng: `get_image()` tờ đạo cụ | 6–16 ms (đọc ngược GPU) | Mặt nạ che nướng sẵn `dao_cu_che.res` (`tools/sinh_mat_na_che.gd`), nạp nền lúc mở cửa; khác ảnh GPU 0,026% px ở mép |
| Dựng phòng: phong.json | 1,5–2 ms | dùng lại bản đã phân tích lúc mở cửa |
| Lưu hồ sơ / lượt giữa trận | 5–25 ms | `SaveIO.write_async` (WorkerThreadPool, giữ thứ tự bằng mutex; `flush()` khi thoát / xuống nền) |
| Mở bảng chọn thẻ | 11–19 ms | CHƯA sửa: dựng thẻ dần mỗi khung làm kịch bản `hanh_trang` không thấy nút thẻ 2 → đã bỏ (giữ như cũ) |
| Shader lần đầu | 10–60 ms (lần đầu sau cài) | `_warm_shaders`: vẽ 3 khung chấm gần trong suốt với mọi material lúc dựng view |

## 3. Chi phí đều (agent phụ, kiểm bằng so sánh cũ/mới + replay)
- Lõi (`src/core`): bước mô phỏng −23–25% TB, −40–45% p99 (`do_hieu_nang`): nav field / clear_line / move_circle nhanh, va chạm đạn loại sớm,
  bớt cấp phát mỗi bước. **Replay m0b_c1 / m1_c1 / m2_c1 khớp 3/3, cùng bam_cuoi.**
- View: `_update_pieces` theo lưới ô, nhìn xuyên người chơi tính một lần / khung + dừng sớm, `_update_enemies` chỉ gán khi đổi, các lớp vẽ tay
  (sàn, đạn ta, vật nhặt, số nổi, chuỗi, báo trước, fx, hộ vệ, HUD) chỉ vẽ lại khi có nội dung / đổi. So sánh cũ/mới: 0 khác biệt trên
  143 040 lần đo che.

## 4. Kiểm
- `run_tests.gd`: 976 test, 136 256 kiểm tra, 3 lỗi — cả 3 có sẵn ở main (máy Linux thiếu numpy: test_ac_mong ×2, test_am_thanh).
- Test mới: `test_hinh_kg::test_mat_na_che_khop`, `test_ai_kit` (bảng ô, trường dòng, chi phí). Kịch bản chạm headless: cả 37 file trong docs/TESTING.md chạy trên main cũ (70a0e8c) và bản mới — mọi dòng KIỂM / LỖI / mã thoát giống hệt
  (cho_nut lỗi sẵn có ở cả hai), không thêm cảnh báo rò khi thoát.
- Công cụ: `src/view/spike_trace.gd` (chỉ bật cùng `--log-hieu-nang`, in `HN-GIAT` khi khung script > 20 ms).

## 5. Còn lại
- Khung dựng phòng 30–45 ms (lõi dựng phòng ~9 ms + view ~15–20 ms) — cắt cảnh tức thì nên chỉ 1 khung; muốn hết phải dựng phòng kế trước
  ở luồng nền / qua nhiều khung.
- Mở bảng chọn thẻ 11–19 ms (lúc sạch phòng, game đang chờ chọn).
- Đổi `dao_cu.png` phải chạy lại `tools/sinh_mat_na_che.gd` (test chốt md5).
