# Hiệu năng story 007 (AC4–AC6, docs/07 §10) — 29/10

Người làm: agent hiệu năng (luồng texture / export / src/view). Máy: Pixel 3 (89NX0C3U2, Android 12), dùng chung (khóa `giu hieu-nang`).
**Máy không rút sạc được** (cắm AC, pin 100% — sạc nhỏ giọt); mọi số đo bắt đầu khi `thong_tin` báo throttle 0–1, ghi nhiệt độ từng lần.
Máy nóng nhanh: chơi liên tục ~2 phút là throttle 2, ~5 phút throttle 3 (vỏ 44–46 °C).

## 1. Bảng ngân sách (trước → sau)

Trước = bản debug từ cây mã 21:12 (APK `truoc_debug`), đo 21:14 (bắt đầu throttle 0, vỏ 38 °C → throttle 2 sau 110 s).
Sau = bản **release đo** (`build_do`, cây mã 23:06), đo 23:46 (bắt đầu throttle 0, vỏ 36,9 °C → throttle 1, vỏ ≤ 42 °C). Cùng bot / seed / phòng.

| Chỉ tiêu (07 §10, AC4–AC6) | Ngân sách | Trước | Sau | Đạt? |
|---|---|---|---|---|
| p99 khung, chơi thật phòng 1–10 (SurfaceFlinger) | ≤ 20 ms | 32,92 ms; 4,19% khung > 25 ms | **16,49 ms**; 0,16% khung > 25 ms | ĐẠT (máy nguội) |
| fps chơi thật | 60 ổn định | 58,2 (phòng 7–9: 49–57) | **60,6** (mọi phòng ≥ 60,1) | ĐẠT khi máy nguội; máy nóng (throttle 2–3, soak) phòng 9–12 quái còn 31–55 fps |
| Cảnh xấu nhất PerfProbe (12 quái + trùm + 256 đạn + 300 hạt) | p99 ≤ 20, dc ≤ 60 | p99 18,79 ms (throttle 0); dc tối đa 64 | p99 20,16 ms (throttle 1); dc trung vị 52, tối đa 66 | CHƯA (sát; dc) |
| Draw call trong trận | ≤ 60 | tối đa 89 (bảng Miếu); phòng thường 35–55 | phòng 1–10: trung vị 42, p95 56, tối đa 86 (bảng Miếu). Soak (đủ 20 phòng, bot giỏi): phòng thường p95 66 → 58, khung > 60 dc 10,7% → 3,8%; phòng trùm khi build nhiều đạn ta 100–270 | CHƯA |
| Bộ nhớ (TOTAL PSS) | ≤ 250 MB | 394 MB (debug, cuối phòng 10) | **release** 391 MB cuối phòng 10 (debug cùng mã 406); Làng release 250,5 MB; soak 347–439 MB | CHƯA |
| Dung lượng app (APK arm64) | ≤ 80 MB | 270,5 MB debug | **185,5 MB release**, 187,3 MB debug (gzip ≈ 160 MB) | CHƯA |
| Khởi động lạnh tới Làng | ≤ 3 s | 3,6–3,7 s (debug) | release 3,53–3,60 s; debug 3,6–4,2 s | CHƯA |
| `do_hieu_nang.gd` trên Mac | bước ≤ 500 µs; 10 phút < 20 s | 421 / 431 µs, 5,43 s (load 7–9) | 405 / 429 µs, 4,36 s (load 3,6) | ĐẠT |
| Chạy liên tục 30 phút | 0 lỗi | chưa đo | **30 phút, một tiến trình**, 2 lượt thắng chương 1 (730 s, 871 s) + lượt 3, 0 SCRIPT ERROR / E/godot / crash / ANR; PSS dao động 347–439 MB, về ~400 MB sau mỗi lượt (không rò) | ĐẠT |

Ảnh trước / sau 4 cảnh (Làng, phòng chương 1 c1_04, Miếu, trùm Thuồng Luồng; game tự chụp `--anh`, Pixel 3, bản debug):
`production/qa/evidence/story-007/hieu-nang/{truoc,sau_cuoi}/*.png`, ghép cạnh nhau `so_sanh_*.jpg`; cắt 1 : 1 không thấy khác ở nền, đạo cụ,
tờ quái / trùm (khác nhau chỉ là vị trí quái / thần khí — mã lõi của luồng khác đổi giữa hai lần chụp). Log: `.../hieu-nang/log/`.


## 2. Cách đo

| Chỉ tiêu | Lệnh / nguồn số |
|---|---|
| Khung (p99, fps) chơi thật | `tools/pixel3.sh hieu_nang 600 --seed=1` (bot trung_binh bất tử phòng 1 → 10 chương 1). `SF-TONG` = thời điểm hiện hình thật của SurfaceFlinger; `HN-TONG` = khung đo trong game. |
| Khung cảnh xấu nhất | `tools/pixel3.sh chay --do-hieu-nang --khung=900` (PerfProbe: 12 quái + trùm Thuồng Luồng + 256 đạn + 300 hạt + 20 số nổi, vsync máy ép). Dòng mới `Story 007 (p99 ≤ 20 ms, draw call ≤ 60)` in p99, draw call trung vị / tối đa. |
| Draw call | `dc=` mỗi giây của dòng `HN` (Performance RENDER_TOTAL_DRAW_CALLS_IN_FRAME), `dc_max` của `HN-TONG`; cảnh xấu nhất như trên. |
| Bộ nhớ | `dumpsys meminfo` TOTAL PSS (cuối lượt `hieu_nang`; trong soak mỗi 60 s). |
| Dung lượng app | cỡ byte của APK arm64 (`stat`), debug và release. |
| Khởi động | `tools/pixel3.sh khoi_dong 3` (mới): logcat `START u0` → `OnGodotMainLoopStarted` (main.tscn đã `_ready`, Làng dựng xong, khung đầu ngay sau). |
| Mô phỏng (Mac) | `GODOT --headless --path . -s res://tools/do_hieu_nang.gd` |
| Soak 30 phút | bản release đo (`build_do`), cờ `--tu-dong=gioi --log-hieu-nang --hn-lap --het-sau=0` (bot giỏi, đủ 20 phòng, hết lượt tự vào lượt mới), PSS + nhiệt mỗi 60 s, log godot/crash. |

**Bản release để đo** (mới): preset `Android HieuNang` = template release + thẻ tính năng `hieu_nang`; `tools/pixel3.sh build_do`.
Bản release không `run-as` được nên cờ thử đi qua `/sdcard/Android/data/com.example.laclongquan/files/co_thu.txt` (src/co_thu.gd chỉ đọc
file này khi có thẻ `hieu_nang` — preset phát hành "Android" không có thẻ, không mở đường gian lận). Số đo debug cao hơn release ~65 MB
Native + ~10 MB Code (đo cùng màn Làng: debug 350 MB, release 250,5 MB).

## 3. Đã sửa

### 3.1 Dung lượng (APK 270,5 → 187 MB debug / 185,5 MB release)
- **Basis Universal UASTC cho mọi tờ HD có alpha** (nhân vật, quái, trùm, fx, vật thể, hộ vệ, vật phẩm, ui/*, ui/man có alpha):
  `tools/sinh_hinh/kg_import.py` mục 6 (`dat_basis`, uastc_level 2, RDO 1,0), `kgd_man.nhap_man` (tờ kín ui/man giữ ETC2 RGB). Trên máy
  Godot chuyển mã UASTC → ASTC 4×4 lúc nạp: **bộ nhớ GPU không đổi** (8 bit/px như ASTC cũ), tệp nhỏ 3–10 lần (.ctex không được zip trong APK).
  Chất lượng (PSNR premultiplied so với PNG gốc): moc_tinh 44,3 dB, chon_chuong 44,0, dao_cu c1_07 41,4 (ASTC cũ 47–53) — trên 40 dB.
- **Nền phòng chọn kiểu nén theo bản ĐÃ GIẢI có thêm "basis"** (`chon_kieu_nen`): nen.png thử ETC2 → basis → ASTC → lossless; dao_cu
  basis → ETC2 → ASTC → lossless; đạt = `kiem_mau` luật 1 + 2 trên bản giải (`_thu_basis` nhập thật trong project tạm, giải bằng
  `giai_vram.gd`, nay đọc được mode 4). Kết quả: nen 14 ETC2 / 12 basis / 18 ASTC / 1 lossless; dao_cu 28 basis / 1 ETC2 / 5 ASTC / 11 lossless.
- **3 nền lossless (12 MB VRAM mỗi tấm) → ASTC (3 MB)**: c1_08, c1_09, chung_mieu chưa từng qua bước giữ cách màu VRAM (`bang_mau_vram`
  trống). Chạy đúng bước kgd_vram như mọi phòng khác (dịch bảng màu tối đa 4,4 ΔE76, trung bình 2,4 — dưới ngưỡng mắt thấy), đổi cùng
  màu trong dao_cu (giữ trùng từng pixel với nền). chung_cho để nguyên lossless (bước đó phải dịch 15 ΔE76 một màu — thấy được).
- Boot splash: `khoi_dong_splash.png` bảng 256 màu (1,9 MB thay PNG RGBA 3,4 MB thô trong APK; PSNR 41,8 dB; Godot chỉ nhận PNG).
- Sửa tồn story 005: kg_import không còn ghi đè `.import` của tranh/ và thu_tich/, kgd_man không đụng khoi_dong_android_*.
- `giai_vram.gd` giải được Basis; test `test_hinh_kg` (mipmap, nen_phong_vram, nen_phong_vram_giai) nhận mode 4 và kiểm bản basis đã giải.

### 3.2 Khung / draw call / CPU (src/view)
- Lớp **Shadows**: bóng người chơi + mọi bóng quái liền nhau (một texture → một lô); quầng Ma Trơi (3 đĩa + 1 vòng polygon = 4 draw call
  mỗi con) thay bằng MỘT texture dựng sẵn cùng hình (`wisp_glow_texture`, dựng lúc dựng phòng chương 2, ~3 ms Mac).
- Lớp **Overlay**: khiên Cua Đá (2 `draw_arc` = 2 polygon = 2 draw call mỗi con) vẽ bằng đoạn `draw_line` có bề rộng (primitive, gom lô)
  và vẽ khiên của mọi quái trước, dấu trạng thái sau (trước xen từng quái → 3–4 lần đổi lô mỗi quái).
- **Nhìn xuyên đạo cụ**: đo che dừng sớm khi đủ / không thể đủ ngưỡng (kết quả y hệt) và mỗi quái chỉ đo lại 1/3 khung (bật / tắt trễ
  tối đa 2 khung) — Mac: lượt `wv._process` phòng 17 (12 quái) 392 → 256 µs.
- **Nạp trước tờ trùm khi cửa mở** (`door_opened.next_boss` → `trum/<id>.png` nạp nền, giữ tới lần mở cửa sau) — tồn M1 (khựng 145 ms vào phòng trùm).

### 3.3 Đo đạc (công cụ)
- `src/view/perf_log.gd`: `xl=` / `ve=` (ms script / CPU dựng hình mỗi khung), `map=` trong HN-PHONG, `HN-DUNG-PHONG` (ms dựng phòng),
  `HN-KHUNG-DAU`, `--an-lop=` (ẩn lớp để tách draw call), `--hn-lap` (soak: tự vào lượt mới), `--hn-tai-nguyen`, `--hn-truc-tiep` (thử
  vẽ thẳng lên màn).
- `src/view/perf_probe.gd`: dòng `Story 007 (p99 ≤ 20 ms, draw call ≤ 60)` + draw call trung vị.
- `tools/pixel3.sh`: `LLQ_APK`, `build_do` (release đo), `khoi_dong` (khởi động lạnh), `chay` tự đi đường file ngoài cho bản release.
- Preset `Android HieuNang` + `src/co_thu.gd` (`FILE_HIEU_NANG`, chỉ khi có thẻ `hieu_nang`).

### 3.4 Móc của main session (W1, 29/10 22:1x)
- `WorldView.costume_material` (trang phục): gắn lên Long Quân (thay `null` khi không chớp trúng đòn), bản in lại "trên" (khi có trang phục:
  in bằng material trang phục, bỏ viền nghệ của bản in lại) và thân rồng — ChainView có nút `Rong` riêng cho thân rồng; vòng chấm vùng
  chạm giữ màu chàm. Không trang phục: y như cũ. (Ác Mộng: Long Quân đang mặc trang phục giữ màu trang phục, không nhận shader Ác Mộng.)
- Giảm chuyển động (`Profile.reduced_motion()`): Juice không rung màn, không chớp trắng hạ trùm; WorldView đứng yên các vòng lặp trang trí
  (mũi tên cửa nhấp nhô, bọt bùn, vật trôi trong nước, quầng Ma Trơi phập phồng). Báo trước / nhấp nháy bất tử không đổi.
- Test: `tests/test_trang_phuc_view.gd` (2 test).

## 4. Còn thiếu (chưa đạt) — nguyên nhân đo được và hướng xử lý

### 4.1 Dung lượng app: 185,5 MB release (ngân sách 80)
Phần còn lại: engine ~27 MB (libgodot release arm64 24 MB nén + dex + libc++), âm thanh 4,5 MB, **nền phòng nen.png 99 MB + dao_cu
18 MB** (45 phòng × 1216 × 2496 khác nhau), texture khác ~27 MB, splash / icon / script ~5 MB. Nén nền bằng định dạng đạt luật màu đạn
(`kiem_mau` trên bản đã giải) thì nhỏ nhất là ETC2 1,5 MB / basis 1,8–2,0 MB / ASTC 3,0 MB mỗi tấm — 45 tấm không thể dưới ~70 MB.
Hướng (cần chủ dự án chọn, đều đổi thứ khác ngoài "không đổi hình"):
1. **Gói tài nguyên theo chương** (Play Asset Delivery: chương 2–3 là gói install-time / fast-follow; cần Gradle build + AAB) — APK gốc ~100 MB.
2. Nền ASTC 8×8 (2 bit/px, ~0,76 MB/tấm) qua tài nguyên `.res` riêng (Godot không nhập 8×8): −50 MB, chất lượng ≈ ETC2 đang dùng ở 14
   phòng, phải qua lại luật màu đạn.
3. Template export tự build (tắt 3D / module thừa, `optimize=size`): libgodot 24 → ~10–12 MB nén.
4. Sửa bảng màu chương 3 cho bản basis (như đã làm cho ASTC): 15 nền ASTC → basis, −15 MB.
5. Nền ×3 thay ×4: −44% nền nhưng mềm thấy rõ trên máy 1080p (Pixel 3 vẽ 1 : 1).
Kể cả 2 + 3 + 4 vẫn ~100 MB; xuống 80 MB cần 1 hoặc 5.

### 4.2 Bộ nhớ: release trong trận ~350–430 MB (ngân sách 250); Làng 250,5 MB
Phân rã release trong trận (soak): EGL mtrack 55 MB (bộ đệm màn 1080 × 2160, cố định), Code ~42, Native ~100–118, GL mtrack ~105–125,
Gfx dev ~40–50. Godot tự đếm VRAM chỉ 67–75 MB (texture 49–66) trong khi GL + Gfx dev của driver là ~165 MB — phần chênh là của driver Adreno
(đệm lệnh, bộ đệm canvas, chuyển mã), chưa đo được thêm khi không có root / công cụ GPU. Bản debug cộng thêm ~65 MB Native + ~10 MB Code.
Đã làm: 3 nền lossless 12 MB → ASTC 3 MB (phòng c1_08 / c1_09 / Miếu). Hướng tiếp: giảm số tờ HD nạp cùng lúc (tờ quái / trùm giữ suốt
lượt trong `_enemy_info` / `_sheets`), UiKit `_cache` giữ mọi tờ đã dùng tới hết app; thử `--hn-truc-tiep` (bỏ render target trung gian).

### 4.3 Khởi động: release 3,50 s (debug 3,6–4,2) tới Làng (ngân sách 3 s)
Engine lên trong 0,2–0,5 s; ~3 s còn lại là **biên dịch GDScript**: `main.gd` và autoload `audio.gd` tham chiếu kiểu tới gần như mọi
class (RunController, World, WorldView, Hud, BotBrain, mọi màn meta...) nên khởi động biên dịch cả 42 nghìn dòng. Đo trên Mac: riêng
cụm Làng (`village.gd` + phụ thuộc) chỉ ~7% thời gian biên dịch của `main.gd`. Splash nhỏ hơn không giúp (đo: như cũ).
Hướng (file của W1 / chủ audio): `main.gd` chỉ giữ đường Làng, phần lượt / bot / màn meta nạp bằng `load()` khi cần (biến kiểu `Node`), và
`ResourceLoader.load_threaded_request("res://scenes/run.tscn")` ngay khi Làng hiện để biên dịch phần lượt ở luồng nền trong lúc người
chơi ở Làng; `audio.gd` bỏ kiểu RunController / World / Enemy (dùng Node / Object). Ước tính tới Làng ~1,8–2,2 s.

### 4.4 Khung hình: phòng 7–12 quái khi máy đã nóng
Máy nguội: 60 fps ở mọi phòng chương 1 có ≤ 6 quái (p99 khung trong game 21–24 ms vì nhịp vsync lệch, SF 16,5). Sau ~2 phút máy lên
throttle 2–3 (máy cắm sạc), phòng 12–19 có 9–12 quái + 30 đạn tụt 31–55 fps: `xl` (script) lên 15–19 ms, `ve` (dựng hình) ~5 ms —
**giới hạn CPU**, chi phí script tăng ~1 ms / quái (lõi + AI + view). Bot tự chơi cộng ~25% phần lõi (người thật không có).
Đã làm: nhìn xuyên đạo cụ rẻ hơn, gom lô bóng / khiên / quầng. Hướng tiếp: lõi AI (src/core, W3) đo theo quái; gom tờ quái mỗi chương
thành một atlas (y-sort Entities xen kẽ texture quái / mảnh đạo cụ = mỗi quái ~2 lô).

### 4.5 Draw call
Trong trận (soak): trung vị 45; ≤ 5 quái tối đa ~74; 9–14 quái 60–122 (Entities xếp theo y xen texture; HUD ~10 lô: nhiều phông + nhiều
texture biểu tượng — `src/ui/hud.gd` của W3, gom biểu tượng HUD vào một atlas sẽ bớt ~5); phòng trùm Thuồng Luồng có đỉnh 250–270 lặp
mỗi ~21 s (chu kỳ lặn / trồi) — đỉnh này đi cùng 12–29 đạn ta của build cuối lượt (bot giỏi): mỗi loại đạn ta là 16 MultiMesh theo hướng (`bullet_view._make_dir_set`, mỗi hướng có đạn = một draw call) cộng hiệu ứng kỹ năng; Luyện trùm Thuồng Luồng không build: tối đa 58. Hướng: một atlas 16 hướng + UV theo INSTANCE_CUSTOM → một MultiMesh mỗi loại đạn (giữ nguyên khung hình, cần đệm mép chống loang mipmap). Cảnh xấu nhất PerfProbe: dc trung vị 52, tối đa 66 (trước: tối đa 64 — dao động ±2 giữa các lần chạy); HUD ~9–10 lô, Entities ~12.



## 5. Kiểm

- Bộ test đầy đủ (29/10, sau mọi sửa): **803 test, 92 772 kiểm tra, 0 lỗi** (234,8 s). (Lần chạy 22:57: 19 lỗi replay / test_ngu_tinh do
  luồng W3 đang sửa data + lõi — W3 đã ghi lại sau đó. test_luu chỉ lỗi khi chạy song song với bộ test của agent khác, chung user://.)
  Gồm test_hinh_kg (nen_phong_vram_giai trên bản basis đã giải), test_hinh_man, test_tranh_hinh, test_trang_phuc_view (mới).
- `tools/phat_lai.gd`: m0b_c1 / m1_c1 / m2_c1 **khớp** (3 lần mỗi bản).
- `tools/do_hieu_nang.gd`: lưới chuẩn 405 µs, phòng 1 429 µs, 10 phút 4,36 s — ĐẠT (load 3,6).
- Ảnh trước / sau: mục 1.


# Vòng 2 — 30/10 (agent hiệu năng 2)

Máy: Pixel 3 (khóa `giu hieu-nang2`, dùng chung với agent `dich` — trả máy giữa các phiên). Vẫn cắm sạc; mọi lần đo ghi nhiệt (`thong_tin`).
Bản đo: release `build_do` (preset `Android HieuNang`). **Trước** = cây mã HEAD 2d2f910 (`hn2_truoc.apk`, đo 30/10 00:45–01:05, bắt đầu
throttle 0, CPU 37,6 °C); **sau** = cây mã cuối vòng 2 (`hn2_f.apk`, 01:59–02:05, bắt đầu throttle 0, CPU 53,9 °C → throttle 1, vỏ 41,7 °C).

**Quyết định của chủ dự án (qua main session, 30/10):** ngân sách app bản 1.0 = **≤ 150 MB** (Play giới hạn phần tải gốc 200 MB; Play Asset
Delivery theo chương hoãn sang bản sau) — đã ghi vào `docs/07-ky-thuat.md` §10 (80 MB gạch bỏ).

## V2.1 Bảng ngân sách (trước → sau)

| Chỉ tiêu (07 §10, AC4) | Ngân sách | Trước (HEAD, 30/10) | Sau (vòng 2) | Đạt? |
|---|---|---|---|---|
| Khởi động lạnh tới Làng (`khoi_dong`, release) | ≤ 3 s | 2,83–2,98 s (lần đầu sau khi cài 4,62 s); vòng 1 đo 3,53 s | **0,98–1,02 s** (lần đầu sau cài 1,52–1,71 s; máy nóng throttle 1: 1,21–1,24 s) | ĐẠT |
| Dung lượng APK release arm64 | ≤ 150 MB (cũ 80) | 185,5 MB (185 523 432 B) | **117,3 MB** (117 289 408 B) | ĐẠT |
| Draw call trong trận (bot phòng 1–10, seed 1, `hieu_nang 600`) | ≤ 60 | vòng 1: trung vị 42, p95 56, tối đa 86 (mở bảng Miếu) | trung vị **33**, p95 **45**, tối đa 81 (MỘT khung lúc bảng Miếu mở-rồi-đóng trong cùng giây do bot chọn ngay; mọi giây khác ≤ 56) | ĐẠT trừ 1 khung chuyển cảnh |
| Draw call cảnh xấu nhất PerfProbe (12 quái + trùm + 256 đạn + 300 hạt) | ≤ 60 | trung vị 51, tối đa 64 | trung vị **40–41**, tối đa **53–56** (3 lần) | ĐẠT |
| Bảng chọn thẻ 3 thẻ (`--canh=the`) / bảng Miếu (`--canh=mieu`) | ≤ 60 | 70 / 57 | **50 / 50** | ĐẠT |
| Khung hình chơi thật (SurfaceFlinger) | p99 ≤ 20 ms, 60 fps | vòng 1: p99 16,49, 60,6 fps | p99 **16,50**, **60,6 fps**, 0,18% khung rớt vsync (trong game p99 22,4 như vòng 1) | ĐẠT (không đổi) |
| PerfProbe p99 khung | ≤ 20 ms | 18,18 ms (1 lần) | 18,50 / 20,23 / 18,57 ms (dao động giữa các lần; lần đầu sau khi cài 31–38 ms — biên dịch shader lần đầu) | sát ngưỡng như vòng 1 |
| Bộ nhớ TOTAL PSS cuối phòng 10 (release) | ≤ 250 MB | 391 MB (vòng 1) | **374 MB** (Graphics 231 → 220 MB) | CHƯA (xem V2.5) |
| `run_tests.gd` | 0 lỗi | — | **809 test, 108 442 kiểm tra, 0 lỗi** (484,7 s) | ĐẠT |
| `phat_lai.gd` | khớp | — | m0b_c1 / m1_c1 / m2_c1 **khớp** 3/3 | ĐẠT |

Ảnh trước / sau (Pixel 3, `screencap`, cùng cờ `--chuong=N --phong=4 --seed=3 --bat-tu --moi`, cài lần lượt hai APK trong cùng phiên):
`production/qa/evidence/story-007/hieu-nang-2/{truoc,sau}/c{1,2,3}_phong4.png`, ghép `so_sanh_c*_phong4.jpg` (cả màn) và
`so_sanh_1x1_c*_phong4.jpg` (cắt 540 × 540 px 1 : 1). Ở cỡ điện thoại không thấy khác ở nền (cát, đá, nước, rừng tre chương 3); khác nhau
chỉ là vị trí quái / số sát thương và lớp triều chương 1 (động theo thời gian). Bảng Miếu: `{truoc,sau}/mieu_canh.png` (giống hệt).
HUD + đạn sau đổi atlas: `sau_hud/{canh_rong,trum_c1,perf_probe_dan}.png`.

## V2.2 Khởi động lạnh (2,86 → 1,0 s)

Nguyên nhân (vòng 1): biên dịch GDScript. Đo trên Mac (`load()` từng script trong tiến trình mới): `main.gd` 1 098 ms, `audio.gd` 366 ms vì ghi
tên lớp của gần như mọi phần game; riêng `CoThu` (main.gd gọi lúc khởi động) kéo `PerfLog` → RunController / World / WorldView: 670 ms.
- `src/main.gd`: biến của phần lượt / màn meta khai báo kiểu cơ sở (`Node`, `CanvasLayer`, `Control`, `RefCounted`); lớp của phần lượt / bot /
  màn meta lấy qua `lop("TenLop")` (đường dẫn từ `ProjectSettings.get_global_class_list()`, `load()` khi cần) — không còn ghi tên lớp nặng.
  `RulesData.get_default()` (đọc mọi JSON luật) chỉ chạy khi có cờ `--ky-nang` / `--than-khi`. Làng hiện → `_preload_run()` (khung sau)
  `ResourceLoader.load_threaded_request("res://scenes/run.tscn")`: lõi + view + HUD biên dịch ở luồng nền trong lúc người chơi ở Làng;
  `_start_run` lấy kết quả (chờ nếu chưa xong); thoát app giữa chừng thì lấy kết quả trước khi quit (không rò).
- `src/audio.gd`: `_rc: Node`, `w: Object` (World), `Enemy` / `Player` → `Object`; nhận RunController bằng `Script.get_global_name()`;
  `Player.State` đọc từ script của người chơi khi đã có lượt.
- `src/co_thu.gd`: `PerfLog` nạp bằng `load()`.
- Mac sau sửa: `audio.gd` 47 ms + `monetization.gd` 32 ms + `main.gd` 116 ms (gồm Làng) — trước ~1 500 ms. Pixel 3: 2,86 → 1,0 s.
- Kịch bản / test đi qua main.gd: `lang_luot` headless khớp README; full suite 0 lỗi; bảng kịch bản V2.6.

## V2.3 Dung lượng (185,5 → 117,3 MB): nền phòng ASTC 8×8 + vá khối

`nen.png` (45 tấm 1216 × 2496) chiếm 102,5 MB của APK (ETC2 1,5 MB / basis ~2 MB / ASTC 4×4 3,0 MB / 1 tấm lossless). ASTC 8×8 = 2 bit/px
= 0,76 MB mỗi tấm, trong APK **và** trong bộ nhớ GPU (Adreno 630 nạp thẳng, đo: nen 0,7 MB thay 2,9 MB).
- Trình nhập Godot chỉ có ASTC 4×4 → **trình nhập riêng `llq.astc8`** (`addons/llq_astc8/`: plugin.cfg, plugin.gd, importer.gd, astc8.gd; bật
  ở `project.godot › [editor_plugins]`; export bỏ `addons/*`). Ra `.ctex` GST2 dữ liệu thô `FORMAT_ASTC_8x8`, không mipmap — game nạp như
  CompressedTexture2D thường (không đổi mã game). Đã thử xóa bản nhập rồi `--import`: nhập lại đúng từng byte.
- Luật màu đạn trên bản ĐÃ GIẢI (`kiem_mau` luật 1 + 2): chương 2 đạt nguyên vẹn; chương 1 / 3 / phòng chung trượt 3–3 196 px mỗi tấm (khối
  8 × 8 nội suy son ↔ giấy ra hồng gần lõi A, lục ↔ sáng ra gần lõi B). Dịch bảng màu như vòng 1 (`kgd_vram`) KHÔNG hội tụ ở 8 × 8 (thử c1_01:
  dịch 83 màu tới 46,6 ΔE76 vẫn trượt — bỏ). Cách dùng: **vá từng khối** (`tools/sinh_hinh/kgd_astc8.py`): nén cả tấm, tìm khối có điểm trượt,
  dựng vài biến thể của khối gốc chỉ bằng màu bảng (giữ 4 / 3 / 2 màu nhiều nhất, bỏ màu ở chỗ trượt, một màu), nén thử tất cả trong một ảnh
  thử (khối ASTC nén độc lập → khối thử = khối trong tấm), chọn biến thể ĐẠT có sai khác nhỏ nhất, ghi 16 byte khối vào `.import`
  (`[params] va` base64 + `md5` PNG). Ghép vá → giải → `kiem_mau.kiem_tep` lần cuối: **45/45 tấm đạt** (px trượt 0). Số khối vá: chương 2
  0; chương 1: 3–137 / tấm; chương 3: 6–151; chung_mieu 417; chung_cho 1 458 (3% số khối). Sai khác trung bình của khối vá 3,8–8,5 ΔE76
  (ngang sai số ASTC 8×8 thường). PNG đổi mà chưa tính lại vá → trình nhập bỏ vá + cảnh báo, test `nen_phong_vram` trượt (md5).
- `tools/sinh_hinh/giai_vram.gd`: chế độ `astc8` (nén như trình nhập → khối thô `.bin` + PNG giải) và `giai_bin`; `giai_ctex` đọc được `.ctex`
  của `llq.astc8`. `kg_import.py` mục 7: bỏ qua `.import` đã là `llq.astc8` (tấm không đạt vẫn qua bộ chọn ETC2/basis/ASTC/lossless cũ).
  `tat_ca.py` chạy `kgd_astc8.main` sau `kg_import`. Cache: `tools/out/astc8_nen.json` (md5 PNG + md5 luật).
- Tests: `test_hinh_kg::test_nen_phong_vram` nhận `llq.astc8` + kiểm md5 vá; `test_nen_phong_vram_giai` giải `.ctex` ASTC 8×8 đã vá và chạy
  `kiem_mau --tep` (đạt).
- APK sau: libgodot 24 MB, nền 34 MB (45 × 0,76), đạo cụ ~18 MB, texture khác ~27 MB, âm thanh 4,5 MB. Không đụng `dao_cu` (17,7 MB; 11 tấm
  lossless) — còn chỗ nếu cần: cùng cách vá cho tờ có alpha. Basis bảng màu chương 3 không cần nữa (nền ASTC 8×8 nhỏ hơn basis).

## V2.4 Draw call

- **Đạn** (`src/view/bullet_view.gd`): mỗi nhóm đạn là MỘT MultiMesh trên một atlas dựng lúc chạy (`build_atlas`: mỗi khung giữ nguyên pixel,
  đệm 4 px chép mép, ô bội 4 px, chọn bề rộng atlas có diện tích nhỏ nhất) + shader `ATLAS_SHADER_CODE` tra ô UV theo `INSTANCE_CUSTOM.x`
  (mảng uniform 64 ô). Trước: 16 MultiMesh lao theo hướng + 16 lao Sắt Nung + 8 rìu + 4 ngọc + 6 đĩa địch + 2 đuôi + 2 vầng lửa cáo (mỗi cái có
  viên = 1 draw call; soak vòng 1: phòng trùm 100–270). Nay tối đa **4**: đuôi địch, vầng lửa cáo, đĩa địch, mọi đạn ta. Kiểm trên máy:
  đĩa hồng / lục 3 cỡ, đuôi, lao theo hướng đúng (`sau_hud/perf_probe_dan.png`, `trum_c1.png`). Atlas đạn ta 5,8 MB RGBA + mip (riêng lẻ trước ~6,3).
  `disc_group()` tách ra để test (renderer headless không giữ dữ liệu instance).
- **HUD** (`src/ui/hud.gd` + `tools/sinh_hinh/kgd_hud_atlas.py` → `assets/ui/hud_atlas.png`, Basis + mip như tờ gốc, `khung_hinh.json ›
  ui/hud_atlas.png › vung`): dải, thanh, biểu tượng `hud.png`, ốc tiền, nút con dấu + một ô trắng trong một tờ (chép nguyên pixel, đệm 8 px).
  Xà HUD (hình chữ nhật trơn vẽ bằng ô trắng nhuộm màu) + nút ≡ + thanh máu trùm = một lô. HUD 10 → 5 draw call (PerfProbe ẩn `HUD`: 45 → 35
  trước, 40 → 35 sau). Thiếu atlas thì vẽ bằng tờ gốc như cũ.
- **Thẻ** (`src/ui/card_pick.gd › make_card`): z_index tương đối theo lớp (`CARD_Z`: bóng, nền thẻ, biểu tượng, hành, chữ đậm 6, tên, mô tả)
  → các thẻ đang hiện gom lô theo texture / phông thay ~8 lô mỗi thẻ; bảng của RunOverlay (`_open_panel`: tạm dừng, hồi sinh, kết quả) đặt
  z 20 (`CardPick.PANEL_Z`) nên vẫn trên thẻ. Chọn thẻ 70 → 50, Miếu 57 → 50 (cả cảnh). **Lưu ý cho main session:** `card_pick.gd` /
  `run_overlay.gd` là file R2 đang sửa chữ — hai thay đổi nhỏ của tôi nằm ở cuối `make_card` (+ hằng `CARD_Z`, `PANEL_Z`) và một dòng trong `_open_panel`.
- Còn: khung bảng Miếu mở-rồi-đóng ngay (bot chọn trong cùng khung) đo 81–84 — một khung chuyển cảnh (ẩn lớp Overlay thì hết); người chơi
  thật thấy bảng ổn định ở ~50. Entities ~13 lô (y-sort xen kẽ tờ quái / mảnh đạo cụ) chưa đụng.

## V2.5 Bộ nhớ (điều tra)

- Công cụ mới: `--hn-tai-nguyen` in thêm `HN-TEX` / `HN-TEX-NHOM` (`PerfLog.print_textures`: Godot 4.7 KHÔNG có
  `RenderingServer.texture_debug_usage` → gom texture từ bộ đệm UiKit + thuộc tính mọi nút + bộ đệm tờ của view, cỡ theo định dạng GPU). Chạy
  tốn ~100 ms mỗi phòng (khung giật trong log khi bật cờ — chỉ để đo).
- Kết quả (release, phòng 1–5): texture đếm được 17–19 MB (atlas đạn 5,8; Long Quân 4,1; ui 2–4,2; triều 2 × 1,7 lossless; nền ASTC 8×8 0,7;
  đạo cụ 0,6–2,2); Godot `RENDER_TEXTURE_MEM_USED` 47–57 MB (thêm phông, render target, tờ quái trong bộ đệm). Driver: Graphics 220 MB = GL
  mtrack 114 + EGL mtrack 55 (bộ đệm màn) + Gfx dev 50. Nền ASTC 8×8 bớt ~4,5 MB GPU (2 tấm đang giữ: phòng này + phòng kế) — PSS cuối phòng 10
  391 → 374 MB, Graphics 231 → 220 MB.
- Gỡ tờ chương không dùng / tờ trùm sau trận: không làm — texture của game chỉ ~20–55 MB trên tổng Graphics 220 MB; tờ trùm 1–3 MB; lợi ít,
  rủi ro khựng khi nạp lại.
- Thử **vẽ thẳng lên màn** (`viewport_set_render_direct_to_screen`, bỏ render target trung gian): Graphics 220 → **195 MB**, PSS 369 → 343 MB,
  khung không đổi — NHƯNG Godot 4.7.2 GL Compatibility trên Android **vẽ lộn ngược theo chiều dọc** (ảnh `sau/THU_ve_thang_LON_NGUOC_*.png`)
  → đã bỏ, không đưa vào game. Hướng: báo lỗi engine (bản nháp `/bug-report`, chủ dự án gửi) hoặc lật lại bằng canvas transform (cần đổi cả
  toạ độ chạm — chưa làm).
- 250 MB vẫn CHƯA đạt: ~170 MB là bộ nhớ driver Adreno + bộ đệm màn 1080 × 2160 không giảm được từ phía game khi không có root / công cụ GPU.

## V2.6 Kiểm

- `run_tests.gd` đầy đủ (30/10 ~02:00, gồm thay đổi đang làm của R2 lúc đó): **809 test, 108 442 kiểm tra, 0 lỗi**.
- `phat_lai.gd`: m0b_c1 / m1_c1 / m2_c1 khớp 3/3.
- `python3 tools/kiem_mau.py`: ĐẠT (PNG gốc; `hud_atlas.png` chỉ chép tờ cũ).
- Kịch bản chạm (cả 36 file của bảng docs/TESTING.md, headless, chạy lần lượt từng file, so mọi dòng `KIỂM` với tests/kich_ban/README.md):
  `--toc=4` **36/36 mã thoát 0, 0 `LỖI` / `SCRIPT ERROR`, khớp README**. Chạy thêm ở `--toc=1` 14 file đi qua khởi động / Làng / mở lại app (co_ban, lang_luot,
  mat_trong, cua_hang_stub, thu_tich, huong_dan, tranh, hanh_trang, meta_007, meta_007_en, luyen_trum, thu_thach_ngay, luu_giua_luot,
  chet_tat_app): **14/14 đạt, cùng số với `--toc=4`**. (meta_007 dòng 85 / 88: README ghi tắt `nhac=0.6,…` — giá trị thật đủ, khớp.)

## V2.7 File

Mới: `addons/llq_astc8/{plugin.cfg,plugin.gd,importer.gd,astc8.gd}`, `tools/sinh_hinh/kgd_astc8.py`, `tools/sinh_hinh/kgd_hud_atlas.py`,
`assets/ui/hud_atlas.png(.import)`. Sửa: `src/main.gd`, `src/audio.gd`, `src/co_thu.gd`, `src/view/bullet_view.gd`, `src/view/perf_log.gd`,
`src/ui/hud.gd`, `src/ui/card_pick.gd` (cuối `make_card`), `src/ui/run_overlay.gd` (`_open_panel` z), `project.godot` ([editor_plugins]),
`export_presets.cfg` (bỏ `addons/*`), `assets/khung_hinh.json` (mục `ui/hud_atlas.png`), 45 × `assets/nen_phong/*/nen.png.import`,
`tools/sinh_hinh/{giai_vram.gd,kg_import.py,tat_ca.py}`, `tests/{test_hinh_kg,test_giao_dien,test_giao_dien_kg,test_sua_choi_thu_c2}.gd`,
`docs/07-ky-thuat.md` §10.
