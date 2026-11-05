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
`GODOT` = `/Applications/Godot.app/Contents/MacOS/Godot`. Mọi lệnh chạy ở gốc repo.

## 2. Lần đầu / sau khi thêm asset: nhập tài nguyên

```bash
GODOT --headless --path . --import
```
Asset trong `assets/` **sinh bằng code** (docs/07 §13.4) và đã commit; chỉ cần Python khi sửa script sinh:
`python3 tools/sinh_hinh/tat_ca.py`, `python3 tools/sinh_am/tat_ca.py` (Python 3 + Pillow + numpy + scipy, `oggenc`).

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
Cờ dòng lệnh (`--seed`, `--phong`, `--tu-dong`, `--anh`, ...) do `src/main.gd` (luồng F) đọc — danh sách đầy đủ ở docs/07 §9.5.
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
| Autoload | `AmThanh` (`src/audio.gd`), `Monetization` (`src/monetization/monetization.gd`) |
| GDScript | cảnh báo `untyped_declaration` = Error (mọi biến/tham số/vòng `for` phải có kiểu) |
| Màn khởi động | nền `#1E1A16`, chưa có ảnh (`assets/ui/khoi_dong.png` — luồng D) |

Chưa đặt (chờ file của luồng khác): `run/main_scene` trỏ `res://scenes/main.tscn` (luồng F tạo), dịch `localization/chuoi.csv`
(luồng F — khi có file thì thêm `internationalization/locale/translations`), ảnh màn khởi động.

## 6. Android / iOS

### 6.1. Bản debug chơi thử trên Pixel 3 (có từ 19/10)

`export_presets.cfg` có preset **"Android"**: debug, `arm64-v8a`, không Gradle (template `android_debug.apk` dựng sẵn), package
`studio.boolery.laclongquan` (mã thật từ 30/10, story 008; bản cài cũ `com.example.laclongquan` trên Pixel 3 cũng là game này), 1.0.0 / mã 1, dọc (theo `handheld/orientation`), immersive, quyền rung. `include_filter="*.json, tests/kich_ban/*.txt"`
(dữ liệu JSON đọc bằng FileAccess + kịch bản chạm), `exclude_filter="tests/*.gd, tools/*"`. Android bắt buộc
`rendering/textures/vram_compression/import_etc2_astc=true` trong `project.godot` (không có thì export báo lỗi; ảnh hiện đều lossless nên không phải import lại).

```bash
tools/pixel3.sh choi [cờ...]     # = build + cai + chay — một lệnh cho agent chơi thử (serial 89NX0C3U2, đổi bằng ADB_SERIAL=)
tools/pixel3.sh build            # GODOT --headless --export-debug "Android" export/android/lac_long_quan_debug.apk (~20–65 s; 19/10 21:57: debug 65,0 MB, release 63,2 MB — `ls -l`, không dùng `du`: du báo 62–98 M lệch; engine nén 25,5 MB, nền phòng WebP 15,2 MB)
tools/pixel3.sh cai              # adb install -r --no-incremental
```
Ký bằng `~/.android/debug.keystore` (alias `androiddebugkey`, mật khẩu `android`; script tạo nếu chưa có) qua biến môi trường
`GODOT_ANDROID_KEYSTORE_DEBUG_*` — không ghi mật khẩu vào repo. SDK / JDK lấy từ editor settings (`~/Library/Android/sdk`, JBR của Android Studio).
**Cờ thử trên điện thoại**: bản debug trên điện thoại đọc thêm cờ từ `user://co_thu.txt` (`src/co_thu.gd`, gọi ở chỗ `main.gd` đọc
`OS.get_cmdline_user_args`); `pixel3.sh chay <cờ>` ghi file qua `adb shell run-as`. Bản release và máy tính bỏ qua file này.
Hướng dẫn đủ (kịch bản chạm, chạm tay qua adb, quay video, log, đo hiệu năng): `bao-cao/choi-thu/PIXEL3.md`.

### 6.2. Phát hành 1.0 — tổng quan (story 008)

Quyết định của chủ dự án (30/10, docs/08 §6): mã ứng dụng `studio.boolery.laclongquan` (Android + iOS), team Apple `K6GZTHQ9Z5`, **1.0 phát hành với
Stub tắt** — không quảng cáo, không mua trong app, Cửa hàng "Sắp có"; AdMob + IAP ở 1.0.1. Bản 1.0.0 đã phát hành (mã build 2); `main` hiện là 1.0.1, mã build 3 (`project.godot`
`application/config/version`, `export_presets.cfg` `version/code` / `application/version` — **tăng mã build trước mỗi lần tải lên**).

| Preset | Dùng cho | Ra |
|---|---|---|
| `Android` | debug, Pixel 3 (`tools/pixel3.sh build`) | `export/android/lac_long_quan_debug.apk` |
| `Android HieuNang` | release + thẻ `hieu_nang`, đo hiệu năng (`pixel3.sh build_do`) | `export/android/lac_long_quan_hieu_nang.apk` |
| `Android Release` | **Google Play**: Gradle → AAB, arm64-v8a + armeabi-v7a, min SDK 24, target SDK 36, chỉ quyền rung | `export/android/lac_long_quan.aab` |
| `iOS` | **App Store**: bundle `studio.boolery.laclongquan`, chỉ iPhone, dọc, iOS ≥ 15 | `export/ios/` (project Xcode, `.xcarchive`, `.ipa`) |

**Bản phát hành không có đường giả lập nào** (`src/monetization/kiem_tien.gd` — một chỗ quyết định theo thẻ tính năng `debug` / `release`): không nút
quảng cáo (hồi sinh, +50% vỏ sò, rương, đổi thẻ trả phí), không hộp "Giả lập mua", Cửa hàng "Sắp có" + liên kết chính sách, Cài đặt không có "Khôi
phục giao dịch" và "Lựa chọn quảng cáo". Chính sách / Hỗ trợ mở https://laclongquan.taiphanvan.dev/privacy.html, /support.html ở mọi bản.
Bản debug giữ nguyên Stub để thử. Test: `tests/test_phat_hanh.gd`. Bản phát hành không đọc `user://co_thu.txt` (không cờ gian lận).

`export/` có `.gdignore` (pixel3.sh / build_phat_hanh.sh tự tạo) — không thì Godot quét PNG icon trong project Xcode xuất ra.

### 6.3. Android — AAB cho Google Play

Cần: JDK 17 (JBR của Android Studio, đặt trong editor settings `export/android/java_sdk_path`), Android SDK `~/Library/Android/sdk` (build-tools 36,
platform android-36 — đã có), Gradle tải sẵn trong `~/.gradle` (lần đầu cần mạng). Template Gradle cài vào `android/` (gitignore) ở lần xuất đầu
(`--install-android-build-template`, script tự làm).

**Upload key (chủ dự án làm một lần):**
```bash
tools/tao_keystore.sh --in     # đọc hướng dẫn
tools/tao_keystore.sh          # tạo ~/keys/laclongquan-upload.jks (alias "upload", RSA 4096, PKCS12); mật khẩu → Keychain "laclongquan-android-upload"
```
Keystore ở **ngoài repo**; `.gitignore` chặn `*.jks`, `*.keystore`, `export_credentials.cfg` (Godot ghi đường dẫn / mật khẩu khóa vào
`.godot/export_credentials.cfg` nếu nhập trong editor — `.godot/` cũng bị ignore). `export_presets.cfg` **không** chứa đường dẫn hay mật khẩu khóa:
script truyền qua biến môi trường `GODOT_ANDROID_KEYSTORE_RELEASE_PATH` / `_USER` / `_PASSWORD`. Sao lưu `.jks` + mật khẩu ở 2 nơi ngoài máy.
Play App Signing: app mới mặc định bật — Google giữ khóa ký app, upload key mất thì xin Google đặt lại.

```bash
tools/build_phat_hanh.sh aab   # chạy test (0 lỗi) rồi xuất AAB ký bằng upload key → export/android/lac_long_quan.aab
tools/build_phat_hanh.sh thu   # AAB + APK release ký bằng KHÓA DEBUG → export/android/KHONG_NOP_STORE_lac_long_quan_release.{aab,apk}
                               # chỉ để thử trên máy (Play từ chối khóa debug); cài: LLQ_APK=<apk> tools/pixel3.sh cai
```
Đo 30/10: AAB 131,5 MB (tài nguyên trong asset pack install-time, base nhỏ), APK release phổ quát 2 ABI 229 MB; manifest
`studio.boolery.laclongquan` 1.0.0 (1), targetSdk 36, chỉ `VIBRATE` (không INTERNET — link chính sách mở bằng trình duyệt).
Bản release cài trên Pixel 3 (ký khóa debug): Cửa hàng "Sắp có", Cài đặt không Khôi phục / Lựa chọn quảng cáo, rương "Mở" miễn phí, link chính
sách mở Chrome — ảnh ở `production/qa/evidence/story-008/pixel3-release/`.

### 6.4. iOS — Xcode, archive, IPA

```bash
tools/build_phat_hanh.sh ios   # = GODOT --headless --path . --export-release "iOS" export/ios/LacLongQuan.ipa
```
Godot sinh project Xcode (`export/ios/LacLongQuan.xcodeproj`), chạy `xcodebuild archive` + `-exportArchive` (method app-store-connect, destination
**export** — không tải lên). Ký tự động team `K6GZTHQ9Z5`: archive ký "Apple Development" (Godot mặc định "Apple Distribution" xung đột với ký tự
động), bước export ký lại "Apple Distribution" bằng tài khoản Apple đã đăng nhập trong Xcode (Xcode › Settings › Accounts). Lần đầu 30/10 Xcode tự
đăng ký App ID `studio.boolery.laclongquan` và hồ sơ "iOS Team Store Provisioning Profile" trong team. Nếu báo "Failed to Use Accounts" / không
có hồ sơ: chủ dự án đăng nhập lại Xcode › Settings › Accounts rồi chạy lại.

Preset "iOS": tên hiển thị "Lạc Long Quân" (`application/config/name_localized` vi + en; tên đầy đủ "Lạc Long Quân: Trừ Yêu" là tên trên
App Store), 1.0.0 (1), chỉ iPhone (`targeted_device_family=0` — iPad chạy chế độ tương thích; không cần ảnh iPad), dọc, iOS ≥ 15, biểu tượng
sinh đủ cỡ từ `assets/bieu_tuong_app/icon_1024.png`, màn khởi động = ảnh splash trên nền `#EFE6CF`, `ITSAppUsesNonExemptEncryption` = false,
chuỗi mục đích camera / micro / thư viện ảnh ghi "không dùng" (engine có liên kết các API này; App Store đòi chuỗi). Privacy manifest
`PrivacyInfo.xcprivacy` Godot tự sinh: API cần lý do của engine — FileTimestamp (DDA9.1, C617.1), SystemBootTime (35F9.1), DiskSpace (E174.1,
85F4.1); `NSPrivacyTracking` false, không khai loại dữ liệu thu thập (game không thu thập).

Tải lên (chủ dự án, sau khi đã tạo app trên App Store Connect):
```bash
xcodebuild -exportArchive -archivePath export/ios/LacLongQuan.xcarchive -exportOptionsPlist <plist có destination=upload, method=app-store-connect,
  teamID=K6GZTHQ9Z5, signingStyle=automatic> -exportPath /tmp/llq_upload -allowProvisioningUpdates
```
hoặc mở `export/ios/LacLongQuan.xcarchive` bằng Xcode › Organizer › Distribute App › App Store Connect. Rồi TestFlight (nhóm nội bộ) → nộp duyệt.

**Simulator**: template chính thức 4.7.2 có lát simulator chỉ x86_64 → không chạy trên simulator iOS 27 (M1). Muốn thử trên simulator phải tự build
template (`scons platform=ios target=template_debug arch=arm64 simulator=yes`); không cần cho nộp store. Mở cửa sổ simulator: `open -a DeviceHub`.
Checklist store: `production/release/checklist-1.0.md`.

### 6.5. 1.0.1 — quảng cáo thật + mua trong app (story 008, docs/07 §14)

```bash
GODOT --headless --path . -s res://tools/dong_bo_kiem_tien.gd    # project.godot [admob] ← assets/data/kiem_tien.json (build_phat_hanh.sh tự chạy)
tools/build_phat_hanh.sh thu_qc   # APK THỬ (preset "Android KiemTienThu"): Gradle release + AdMob/Play Billing, MÃ THỬ Google, khóa debug — KHÔNG NỘP
tools/build_phat_hanh.sh aab      # store: từ chối (mã 2) khi kiem_tien.json còn mã thử của Google
```
Mã AdMob / sản phẩm ở **một** file `assets/data/kiem_tien.json`; `kiem_tien_that: false` = bản như 1.0 (không SDK, không quảng cáo). Android: AAR +
APPLICATION_ID do `addons/llq_kiem_tien` gắn khi preset Gradle + release + cờ bật (preset debug Pixel 3 không đổi). iOS: plugin `addons/admob`
(Poing) thêm GoogleMobileAds qua SPM + `GADApplicationIdentifier` + `SKAdNetworkItems`; StoreKit 2: plugin `ios/plugins/ios-in-app-purchase/` (`IOSInAppPurchase`, bật trong preset "iOS", 07 §14.2).
Thử trên Pixel 3 (bản release không `run-as`): đẩy kịch bản lên thư mục ngoài của app rồi ghi file cờ —
```bash
adb push tests/kich_ban/quang_cao_that.txt /sdcard/Android/data/studio.boolery.laclongquan/files/kich_ban/
adb shell "echo '--kich-ban=/sdcard/Android/data/studio.boolery.laclongquan/files/kich_ban/quang_cao_that.txt --seed=5 --lang --phong=10 \
  --ho-so=res://tests/ho_so/cua_hang.json' > /sdcard/Android/data/studio.boolery.laclongquan/files/co_thu.txt"
```
Form UMP (EEA): thêm `--ump-eea --ump-thiet-bi=<mã>` — mã băm do UMP in ở logcat ("addTestDeviceHashedId(...)"). Checklist: `production/release/checklist-1.0.1.md`.
