# Chơi thử trên Pixel 3 thật (USB)

Dành cho agent chơi thử và chủ dự án. Máy: Pixel 3 (Android 12, 1080 × 2160, không tai thỏ), adb serial `89NX0C3U2`.
Mọi lệnh gọi `tools/pixel3.sh` (gọi từ thư mục nào cũng được; dưới đây viết tắt `P3=.../tools/pixel3.sh`).
Chạy `$P3` không đối số để in danh sách lệnh. Đổi máy: `ADB_SERIAL=<serial> $P3 ...`.

**Không** gỡ / xóa dữ liệu app khác trên máy (đang có `com.example.tayson` của quang-trung và app Godot khác). Script chỉ đụng gói
`studio.boolery.laclongquan` (mã ứng dụng thật từ 30/10, story 008; bản cài cũ `com.example.laclongquan` cũng là game này — gỡ được, hồ sơ
không chuyển sang gói mới). Mỗi lần chỉ một agent dùng máy.

## 1. Một lệnh: build + cài + chơi

```bash
$P3 choi --tu-dong=trung_binh --seed=1        # export APK debug (~65 s) → adb install -r → mở app với cờ
$P3 choi                                      # không cờ = chơi thường (người chạm tay)
```
Đã cài bản mới rồi thì chỉ cần `$P3 chay <cờ>` (vài giây). Chỉ cài: `$P3 build`, `$P3 cai`.
APK: `export/android/lac_long_quan_debug.apk` (arm64, ~80 MB vì thư viện Godot debug; bản phát hành nhỏ hơn nhiều).

## 2. Cờ trên điện thoại

Android không có dòng lệnh. Bản **debug** trên điện thoại đọc thêm cờ từ `user://co_thu.txt` (`src/co_thu.gd`); `$P3 chay <cờ...>`
ghi file đó qua `adb shell run-as` rồi mở app. `$P3 chay` không cờ thì xóa file → app chạy như người chơi thật. Bản release bỏ qua file.
(Intent extra `command_line_params` không dùng được: activity launcher của template không chuyển tiếp extra, `GodotApp` không export.)

Cờ giống trên Mac (docs/07 §9.5, `docs/TESTING.md` §2): `--seed=`, `--tu-dong[=de|trung_binh|gioi|hoan_hao]`, `--toc=`, `--bat-tu`, `--phong=`,
`--long-khi=`, `--ky-nang=`, `--the-tu-dong[=mức]`, `--kich-ban=`, `--anh=` + `--cho=`, `--moi`, `--menu`, `--ngon-ngu=en`... Thêm:
`--log-hieu-nang[=giây]` (mục 6).
Có cờ kiểm thử thì hồ sơ + lượt lưu nằm ở `user://kiem_thu/`, không đụng hồ sơ thật.

**Chấm trận trùm thì thêm `--the-tu-dong`.** `--phong=N` trần vào phòng N tay trắng (0 thẻ), nên trận Thuồng Luồng dài hơn thật nhiều.
`--phong=N --the-tu-dong` vào phòng N sau **N−2 lần chọn thẻ tự động** (phòng 10 = 8 thẻ, như người chơi thật). Thẻ do bộ chọn của bot
chọn (mức = giá trị cờ, không có thì mức của `--tu-dong`, rồi `trung_binh`), tất định theo seed. `$P3 log` có dòng
`the-tu-dong: 8/8 lần chọn trước phòng 10 (seed N): <id,...>`. Không kèm `--phong` thì cờ bị bỏ qua. `chay` ghi cờ nguyên văn vào
`co_thu.txt`, nên không cần sửa `pixel3.sh`.

```bash
$P3 chay --tu-dong=trung_binh --seed=1                     # bot tự chơi
$P3 chay --tu-dong=trung_binh --bat-tu --phong=10 --long-khi=60   # vào thẳng Thuồng Luồng, Long Khí gần đầy
$P3 chay --seed=3 --phong=10 --the-tu-dong                  # Thuồng Luồng với 8 thẻ tự chọn (người chơi / agent chạm tay)
$P3 chay --seed=5 --bat-tu                                  # người (agent) chạm tay qua adb, mục 4
```

## 3. Kịch bản chạm

```bash
$P3 chay --kich-ban=res://tests/kich_ban/co_ban.txt --seed=5     # tests/kich_ban/*.txt: script tự đẩy BẢN MAC HIỆN TẠI lên user:// (không dùng bản cũ trong APK)
$P3 chay --kich-ban=/đường/dẫn/trên/Mac/x.txt --seed=5 --phong=10 # file trên Mac: tự đẩy lên user://kich_ban/x.txt
$P3 doi 300                       # chờ app tự thoát (kịch bản xong / --anh), in log: các dòng "KIỂM dòng N", "LỖI kịch bản"
$P3 lay_anh /tmp/anh_p3           # kéo mọi ảnh của lệnh `anh` (user://anh/*.png + .json, 1080 × 2160) về Mac
```
Dòng `anh /đường/dẫn/tuyệt/đối/x.png` trong file kịch bản tự đổi thành `anh x.png` (ghi vào `user://anh/`); `--anh=/a/b.png` cũng vậy.
Mỗi lần `chay` xóa `user://anh/` cũ — lấy ảnh về trước khi chạy lần sau. Toạ độ trong kịch bản là px logic như trên Mac.

## 4. Chạm tay thật qua adb

Pixel 3: hệ số phóng s = min(1080/270, 2160/480) = **4** → vùng logic **270 × 540** (cao hơn Mac 60 px; phòng nằm trên, phần dưới tường đá
là nền thừa). **px màn = px logic × 4**. Lệnh của script nhận toạ độ **logic**:

```bash
$P3 vuot 135 300 175 300 1000    # đặt ngón (135,300), kéo sang phải 40 px trong 1 s = chạy sang phải ~1 s (giữ ngón suốt lúc kéo)
$P3 vuot 135 300 135 250 1200    # chạy lên
$P3 cham 136 296                 # chạm 1 cú (vd. thẻ 2)
$P3 cham_dup 135 325             # chạm đúp = Hóa Rồng khi Long Khí đầy (hai tap trong MỘT lần adb shell, cách ~0,25 s)
adb -s 89NX0C3U2 shell input swipe 540 1200 700 1200 1000    # dạng thô, px màn
```
Gọi `cham` hai lần riêng thì mỗi lần ~0,4 s → quá 250 ms của luật chạm đúp, không Hóa Rồng — dùng `cham_dup`.
`input swipe` kết thúc là nhấc ngón: đứng yên → tự đánh. Dải HUD y < 40 logic (< 160 px) không nhận chạm điều khiển.

Toạ độ logic đọc từ ảnh màn thật 19/10 (1080 × 2160). Đã chạm thử được: thẻ 2, nút ≡, kéo, chạm đúp; các ô khác ước từ ảnh — chụp `anh` kiểm lại
nếu giao diện đổi:

| Chỗ | Logic (x, y) | px màn |
|---|---|---|
| Nút ≡ tạm dừng | (248, 15) | (992, 60) |
| Thẻ 1 / 2 / 3 (màn Chọn kỹ năng) | (136, 217) / (136, 296) / (136, 382) | (544, 868) / (544, 1184) / (544, 1528) |
| Nút Đổi thẻ | (133, 461) | (532, 1844) |
| Tạm dừng: Tiếp tục / Bỏ lượt | (133, 384) / (133, 425) | (532, 1536) / (532, 1700) |
| Ô P đầu phòng (người chơi) | ~(136, 392) | (544, 1568) |

Màn Chọn kỹ năng: thẻ lật lần lượt ~2 s sau khi phòng sạch; chạm thẻ khi cả 3 đã hiện. Nút ≡ không mở được khi đang chọn thẻ.

## 5. Ảnh, video, log

```bash
$P3 anh /tmp/p3.png                 # screencap 1080 × 2160
$P3 quay 60 /tmp/p3.mp4             # screenrecord ≤ 180 s, 8 Mbps (lúc quay khung hơi tụt: thêm ~1–2% khung > 20 ms)
ffmpeg -ss 18.5 -i /tmp/p3.mp4 -frames:v 1 -vf scale=540:-1 /tmp/khung.jpg      # trích một khung
ffmpeg -i /tmp/p3.mp4 -vf "fps=1/3,scale=180:-1,tile=9x3" -frames:v 1 /tmp/tong.png   # tờ tổng quan mỗi 3 s
$P3 log            # logcat từ lần `chay` gần nhất: tag godot (print, SCRIPT ERROR), GodotActivity, crash Java/native, ANR
$P3 log -f         # theo dõi tiếp
$P3 lay kiem_thu/luot_choi.txt /tmp/luot.txt    # kéo một file bất kỳ trong user:// về
$P3 dung           # force-stop
$P3 thong_tin      # máy, màn, nhiệt (cpu / gpu / vỏ, throttle 0–6), gói
```
Lỗi thật: `SCRIPT ERROR`, `E/godot`, `F/DEBUG` / `E/AndroidRuntime` (crash), `ANR in studio.boolery.laclongquan`.

## 6. Đo hiệu năng

```bash
$P3 hieu_nang                 # bot trung_binh + --bat-tu + --log-hieu-nang --seed=1, phòng 1 → hết lát cắt phòng 10 (Thuồng Luồng), ~4 phút
$P3 hieu_nang 900 --seed=3    # giới hạn giây + cờ khác
```
In ra (và lưu `export/hieu_nang_<giờ>.log` + `.nhiet` + `.sf` + `.mem`):
- `HN-PHONG phong=N ... fps tb p99 max tre20 tre33 dan_dich_max quai_max` mỗi phòng, `HN-TONG ...` cả lượt (`src/view/perf_log.gd`:
  khoảng cách giữa hai khung `_process` trong game, bỏ 60 khung đầu; `dc_max` = draw call lớn nhất; `rong_giay` = số giây Hóa Rồng).
- `SF-TONG`: khoảng cách giữa hai lần **hiện hình thật** của lớp SurfaceView (lấy `dumpsys SurfaceFlinger --latency` mỗi 2 s) — số này
  là cái người chơi thấy; `tre25` = khung rớt ≥ 1 vsync. (`dumpsys gfxinfo` không dùng được: chỉ đếm khung HWUI, game vẽ bằng GL riêng.)
- `.nhiet`: mỗi 10 s nhiệt CPU / GPU / vỏ, trạng thái ga (`throttle` 0 = không, 2 = vừa, 3 = nặng), `pss_cpu_kb` = PSS tiến trình đọc `/proc/<pid>/smaps_rollup`
  (KHÔNG gồm bộ nhớ GPU/EGL — thấp hơn `TOTAL PSS` của meminfo ~170 MB). Từ 19/10 tối không gọi `dumpsys meminfo` giữa lượt nữa: nó gọi binder vào
  tiến trình game → một khung 70–85 ms mỗi 10 s (nhiễu đo; các log `hieu_nang_*` trước 21:30 19/10 có nhiễu này, cột `pss_kb` = TOTAL PSS).
  `TOTAL PSS` đầy đủ (gồm GPU) lấy một lần sau lượt → `.mem` (so ngưỡng 250 MB của docs/07 §10 bằng số này).
- `chay` cảnh báo nếu APK cũ hơn mã/tài nguyên trên Mac (máy đang chạy mã cũ) → `$P3 build` rồi `$P3 cai`.
- Đo khi máy nguội (`$P3 thong_tin` → `throttle=0`; rút sạc nếu có thể). Ngưỡng: docs/07 §10 (60 fps ổn định, draw call ≤ 60, bộ nhớ ≤ 250 MB).
- Từng dòng mỗi giây (`HN t=...`) nằm trong `.log` — dùng để tìm giây nào tụt (vd. `grep "rong=1"` cho lúc Hóa Rồng).

## 7. Mẫu báo cáo

`bao-cao/YYYY-MM-DD-pixel3-<việc>.md`, ảnh vào `bao-cao/anh-YYYY-MM-DD-pixel3/` (JPG 540 px rộng cho nhẹ repo). Phiếu chấm: `docs/TESTING.md` §4.
Lần đầu (19/10): `bao-cao/2026-10-19-pixel3-lan0.md`.
