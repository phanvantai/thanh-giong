# BUILD — Lạc Long Quân: Trừ Yêu (Godot)

Hướng dẫn cho **session Claude Code chạy trên máy chủ dự án** (và cho người). Làm theo đúng thứ tự.
Khung đầu do luồng A viết ở M0b; chủ file từ M2: luồng M (xuất bản, docs/08 §2) — luồng M bổ sung mục Android/iOS khi có `export_presets.cfg`.

## 1. Phiên bản Godot (ghim cứng)

**Godot 4.7.2-stable** (bản thường, không .NET). Renderer **Compatibility** (`gl_compatibility`) cho mọi nền tảng.

| Máy | File | Nguồn |
|---|---|---|
| macOS | `Godot_v4.7.2-stable_macos.universal.zip` | https://github.com/godotengine/godot/releases/tag/4.7.2-stable |
| Export templates | `Godot_v4.7.2-stable_export_templates.tpz` (đã cài ở `~/Library/Application Support/Godot/export_templates/4.7.2.stable`) | như trên |

Kiểm tra: `GODOT --version` phải in `4.7.2.stable.official.ed1daf0bf`.
`GODOT` = `/Applications/Godot.app/Contents/MacOS/Godot`. Mọi lệnh chạy trong `games/lac-long-quan/godot/`.

## 2. Lần đầu / sau khi thêm asset: nhập tài nguyên

```bash
GODOT --headless --path . --import
```
Asset trong `assets/` **sinh bằng code** (docs/07 §13.4) và đã commit; chỉ cần Python khi sửa script sinh:
`python3 ../tools/sinh_hinh/tat_ca.py`, `python3 ../tools/sinh_am/tat_ca.py` (Python 3 + Pillow + numpy + scipy, `oggenc`).

## 3. Test (bắt buộc trước mỗi commit / build)

```bash
GODOT --headless --path . -s res://tests/run_tests.gd          # phải in "N test, M kiểm tra, 0 lỗi", mã thoát 0
GODOT --headless --path . -s res://tools/phat_lai.gd           # phát lại tests/phat_lai/*.json 3 lần, băm phải "khớp"
GODOT --headless --path . -s res://tools/do_hieu_nang.gd       # bước mô phỏng ≤ 0,5 ms; 10 phút mô phỏng < 20 s
```
Có `FAIL` thì **không build**, báo lại nguyên văn các dòng `FAIL`. Lúc thoát có thể có dòng `WARNING: … ObjectDB instances were leaked`
/ `ERROR: … resources still in use at exit` — đã biết (lớp script tham chiếu vòng khi thoát từ `_init`), không ảnh hưởng kết quả.

## 4. Chạy trên máy tính

> **CẤM chạy Godot có cửa sổ trên Mac** (không `GODOT --path .` trần, không `--always-on-top`, không `--write-movie`) — chủ dự án
> đã phàn nàn 19/10 ("sao tao vẫn thấy chạy game trên máy mac??"). Trên Mac chỉ `--headless`. Mọi việc cần hình / chạm / quay khung:
> Pixel 3 qua `tools/pixel3.sh` (`giu <tên>` → `chay <cờ>` / `quay` / `anh` / `lay_anh` → `tha <tên>`, TESTING.md §5).

```bash
GODOT --path .                                   # cửa sổ 540 × 960 (viewport 270 × 480, phóng nguyên ×2)
GODOT --path . --always-on-top -- --kich-ban=res://tests/kich_ban/co_ban.txt --seed=5
```
Cờ dòng lệnh (`--seed`, `--phong`, `--tu-dong`, `--anh`, ...) do `scripts/main.gd` (luồng F) đọc — danh sách đầy đủ ở docs/07 §9.5.
`--always-on-top` vì trên macOS cửa sổ bị che thì Godot ngừng vẽ.
Bàn phím thử: WASD/mũi tên đi, Space Hóa Rồng, 1/2/3 chọn thẻ, Esc tạm dừng, F12 chụp ảnh (input map trong `project.godot`).

## 5. Thiết lập project (`project.godot`, docs/07 §4)

| Mục | Giá trị |
|---|---|
| Viewport / cửa sổ Mac | 270 × 480 / 540 × 960; `canvas_items` + `expand` + `integer` |
| Hướng | dọc (`handheld/orientation=1`) |
| Renderer | `gl_compatibility` (cả `.mobile`) |
| Lọc texture | Nearest; snap 2D transform/vertex theo pixel |
| FPS | `max_fps=0`, vsync bật; mô phỏng luôn 60 bước/s (RunController) |
| Chạm | `emulate_touch_from_mouse=true` |
| Autoload | `AmThanh` (`scripts/audio.gd`), `Monetization` (`scripts/monetization/monetization.gd`) |
| GDScript | cảnh báo `untyped_declaration` = Error (mọi biến/tham số/vòng `for` phải có kiểu) |
| Màn khởi động | nền `#1E1A16`, chưa có ảnh (`assets/ui/khoi_dong.png` — luồng D) |

Chưa đặt (chờ file của luồng khác): `run/main_scene` trỏ `res://scenes/main.tscn` (luồng F tạo), dịch `localization/chuoi.csv`
(luồng F — khi có file thì thêm `internationalization/locale/translations`), ảnh màn khởi động.

## 6. Android / iOS

### 6.1. Bản debug chơi thử trên Pixel 3 (có từ 19/10)

`export_presets.cfg` có preset **"Android"**: debug, `arm64-v8a`, không Gradle (template `android_debug.apk` dựng sẵn), package
`com.example.laclongquan` (docs/07 §12), dọc (theo `handheld/orientation`), immersive, quyền rung. `include_filter="*.json, tests/kich_ban/*.txt"`
(dữ liệu JSON đọc bằng FileAccess + kịch bản chạm), `exclude_filter="tests/*.gd, tools/*"`. Android bắt buộc
`rendering/textures/vram_compression/import_etc2_astc=true` trong `project.godot` (không có thì export báo lỗi; ảnh hiện đều lossless nên không phải import lại).

```bash
tools/pixel3.sh choi [cờ...]     # = build + cai + chay — một lệnh cho agent chơi thử (serial 89NX0C3U2, đổi bằng ADB_SERIAL=)
tools/pixel3.sh build            # GODOT --headless --export-debug "Android" export/android/lac_long_quan_debug.apk (~20–65 s; 19/10 21:57: debug 65,0 MB, release 63,2 MB — `ls -l`, không dùng `du`: du báo 62–98 M lệch; engine nén 25,5 MB, nền phòng WebP 15,2 MB)
tools/pixel3.sh cai              # adb install -r --no-incremental
```
Ký bằng `~/.android/debug.keystore` (alias `androiddebugkey`, mật khẩu `android`; script tạo nếu chưa có) qua biến môi trường
`GODOT_ANDROID_KEYSTORE_DEBUG_*` — không ghi mật khẩu vào repo. SDK / JDK lấy từ editor settings (`~/Library/Android/sdk`, JBR của Android Studio).
**Cờ thử trên điện thoại**: bản debug trên điện thoại đọc thêm cờ từ `user://co_thu.txt` (`scripts/co_thu.gd`, gọi ở chỗ `main.gd` đọc
`OS.get_cmdline_user_args`); `pixel3.sh chay <cờ>` ghi file qua `adb shell run-as`. Bản release và máy tính bỏ qua file này.
Hướng dẫn đủ (kịch bản chạm, chạm tay qua adb, quay video, log, đo hiệu năng): `../bao-cao/choi-thu/PIXEL3.md`.

### 6.2. Phát hành

Làm ở M5–M6 (docs/07 §12, docs/08). Luồng M thêm `export_presets.cfg` và các bước ở đây, theo khuôn `games/quang-trung/godot/BUILD.md`.
Ghi chú sẵn: package tạm `com.example.laclongquan`; min SDK 24; `arm64-v8a` + `armeabi-v7a`; iOS simulator trên máy M1 cần tự build
template arm64 (`scons platform=ios target=template_debug arch=arm64 simulator=yes`); mở cửa sổ simulator bằng `open -a DeviceHub`.
