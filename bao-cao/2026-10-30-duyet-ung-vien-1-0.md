# Duyệt bản ứng viên 1.0 (story 007 AC7) — 30/10/2026

Người duyệt: agent chơi thử độc lập "rc1" (không viết mã game). Vai: người chơi khó tính + QA trước khi phát hành.
Bản: HEAD `f60fb76` · **Máy: Pixel 3** (Android 12, 1080 × 2160, serial 89NX0C3U2), tiếng máy `en-US`.
Không sửa mã / dữ liệu game, không commit. File mới: báo cáo này + `bao-cao/anh-2026-10-30-ung-vien-1-0/` (16 JPG 540 px, kèm `.gdignore`).

## Kết luận

| Mục (docs/07 §9.7) | Điểm |
|---|---|
| Đã tay | **7/10** |
| Đọc được | **7/10** |
| Công bằng khi chết | **7/10** |

**PHÁN QUYẾT: GO WITH FIXES** — 0 lỗi chặn, 0 crash / `SCRIPT ERROR` trong ~36 phút chơi trộn. Ba việc phải xử lý trước khi đẩy lên
store (mục 3): (1) màn Cài đặt không kéo lên được bằng ngón, (2) chữ chân thẻ kỹ năng đè nhau, (3) chốt quyết định bộ nhớ 376 MB so với
mục tiêu 250 MB.

## 0. Cách chạy

- Build **một lần** từ `f60fb76`, mỗi loại một bản, mỗi lần chỉ một tiến trình Godot `--headless` trên Mac:
  bản debug `export/android/rc1_debug.apk` (119 MB, 11 s) và bản **release đo** `export/android/rc1_release.apk` (`build_do`, 117 MB, 14 s).
  Không mở cửa sổ Godot nào trên Mac, không chạy bot mô phỏng trên Mac.
- Giữ máy `giu rc1 120` lúc 03:20, trả `tha rc1` lúc 03:56. Chỉ đụng gói `com.example.laclongquan`.
- Chơi bằng `adb input` (trễ ≈ 0,4 s mỗi lệnh + 1–2 s chụp / xem ảnh): né theo nhịp, không theo phản xạ. Cảm giác ngón thật, tiếng và
  rung thật: **NOT ASSESSED** (xem rung qua `dumpsys vibrator_manager`).
- Theo dõi lỗi suốt phiên bằng logcat lọc `SCRIPT ERROR|E/godot|USER ERROR|F/DEBUG|FATAL|ANR`: **0 dòng**. Các dòng "app died" đều do
  `chay` / `dung` force-stop hoặc kịch bản `ket_thuc` tự thoát sau dòng cuối.

| # | Bản | Cờ | Việc |
|---|---|---|---|
| 1 | release | `--moi --menu` | Mở app lần đầu: t1 → phòng 0 → phòng 1–3 → Tạm dừng › Lưu và về Làng → Tiếp tục → Bỏ lượt → Làng |
| 2 | release | (không cờ) `khoi_dong 3` | Khởi động lạnh tới Làng |
| 3 | release | `hieu_nang 240 --seed=3` | Bot trung bình bất tử chương 1 phòng 1–10, đo SurfaceFlinger + PSS |
| 4 | debug | `--lang --ngay=20261030 --ho-so=meta_007` | Mặt Trống (khắc), Lò Đúc, Thư Tịch › Luyện trùm Thuồng Luồng (tay), Thành tựu (nhận), Trang phục (mua + khoác Hắc Long), Rương ngày, Cửa hàng, Thử thách ngày (chơi), Cài đặt (mọi mục), đổi tiếng vi ↔ en, Xóa dữ liệu 3 chạm |
| 5 | debug | `--chuong=2 --phong=10 --the-tu-dong --het-sau=0 --seed=11 --ho-so=giua_game` | Hành Trang + Cáo Ba Đuôi chơi tay → THUA |
| 6 | debug | `--chuong=3 --phong=10 --the-tu-dong --het-sau=0 --seed=4 --ngon-ngu=en --ho-so=giua_game` | Rết Tinh tiếng Anh: Hồi sinh quảng cáo → chết lần 2 → DEFEAT |
| 7 | debug | `--do-kho=ac_mong --phong=6 --the-tu-dong --het-sau=0 --seed=8 --ho-so=vong1_day` | Ác Mộng chương 1 chơi tay → THUA |
| 8 | debug | cờ của `ket_thuc.txt` (`--ho-so=chuong_3`) | Mộc Tinh → t6 → t7 → t8 → Lời kết → Làng → chương 3 → t5: mọi dòng `KIỂM` đúng, 0 lỗi |
| 9 | debug | `--lang --ngon-ngu=en --ho-so=chuong_3` | Codex › Story Paintings (xem lại t1), Choose a chapter › Sacred Forest › GO → t5 → phòng 1 chơi tay |

## 1. Từng phần

### 1.1 Mở app lần đầu (bản release, máy tiếng Anh)

- **Khởi động lạnh:** `am start` → khung đầu tiên (tranh t1) ≈ 1,3 s (logcat: engine 0,24 s, cờ đọc lúc 1,29 s). `khoi_dong 3` tới Làng:
  **1,61 / 1,21 / 1,22 s** (mục tiêu ≤ 3 s, đạt). Máy để `en-US` nên game mở tiếng Anh — đúng theo ngôn ngữ máy.
- **t1 "Ashore"**: hình đẹp, nhãn "Legend says", Skip. Cú chạm đầu "Tap to continue" (~2 s sau khi hiện) bị bỏ, cú thứ hai mới qua.
  Câu đầu tiên người chơi tiếng Anh đọc có chữ **"over fifty trượng long"** — đơn vị Việt không giải thích (ảnh `01`).
- **Phòng 0 (The Beach)**: đúng thứ tự kéo → "Let go to attack on your own" → thẻ → Cá Kiếm → "Tap twice quickly for Dragon Form" →
  Hóa Rồng ("DRAGON FORM · the East Sea surges" + triện SLAY EVIL) → "Into the East Sea" (dải đã xuống nửa dưới, không che người — lỗi nhỏ 7
  của B đã sửa). Bước Hóa Rồng **không bị bỏ** nữa. Nhưng:
  - Trong lúc chờ người chơi chạm đúp, Ốc Con + Cá Kiếm rút máu **100 → 37 → 1/100** trong ~3 s, viền màn đỏ. Luật phòng 0 kẹp máu ở 1 nên
    không thua, nhưng người mới thấy mình "suýt chết ở bài hướng dẫn" (ảnh `03`).
  - "Ngón tay" hướng dẫn là một khối trắng bo tròn trơn, đè lên người chơi — trông như bia mộ trống (ảnh `02`).
  - Vào cửa phải căn đúng giữa khung: hai lần đẩy lệch sang phải khung cửa thì đứng yên ở vách (nhỏ).
- **Phòng 1–3**: vào phòng 1 máu đầy 100/100. Phòng 1 và 2 sạch trong **~4 s đứng yên** (vẫn quá dễ, như các lượt trước).
  Tạm dừng › Save & go to village → Làng có thẻ "Resume · Chapter 1 · Room 3" → Resume vào lại **đầu** phòng 3 với máu / vỏ sò lúc vào phòng
  (đúng). Abandon run hai bước → "ABANDONED … Shells: 150" (sàn 150 lượt đầu) → Làng mở thêm Bronze Drum + Codex (ảnh `05`).

### 1.2 Làng — từng tính năng (hồ sơ `meta_007`, tiếng Việt)

| Tính năng | Kết quả |
|---|---|
| Mặt Trống | Chạm nhà mở màn; ô Thân Rồng → Khắc: 700 → 550, cấp 1/3, giá lên 300 (ảnh `06`). Chạm **nhãn** "Mặt Trống" không mở (chỉ chạm nhà) — vẫn như B lỗi 11 |
| Lò Đúc | Lao Đồng cấp 2 (Nâng · 1600), Nỏ Đồng (Nâng · 600), Rìu Xéo "Thắng chương 2 (Thường) để mở" + "Chưa mở". Nút "Nâng · 600" khi chỉ có 550 trông như bấm được, bấm không có phản hồi |
| Thư Tịch | 8/30, Tranh truyện 0/8, trang Thuồng Luồng (nhãn "Sáng tạo của game") → **Luyện trùm** → phòng 10, 110/110, thắng 0:51 → "LUYỆN XONG · không nhận thưởng · Vỏ sò: 0" → Về Thư Tịch (ảnh `09`). Xem lại tranh (Codex › Story Paintings › t1, tiếng Anh) chạy đúng |
| Thành tựu | 2 ô Nhận: +10 → 340, +20 → 360 Ngọc, toast "Trừ Ngư Tinh: +20 Ngọc Trai". Sau cú Nhận đầu danh sách **đổi chỗ** (ô đã nhận tụt xuống) nên cú chạm thứ hai rơi trúng ô khác |
| Trang phục | Xem Hắc Long → "Mua · 300 Ngọc" → "Chắc chắn mua?" → mua, 360 → 60, "Đã có Hắc Long — đang khoác" (ảnh `07`). Long Quân ở Làng và **trong trận** mặc đồ đen viền xanh (ảnh `08`) |
| Rương ngày | Thứ Sáu 30/10: 250 vỏ sò → "Mở (xem quảng cáo)" → [Quảng cáo giả lập] → 550 → 800, "Đã mở hôm nay — mai quay lại" |
| Cửa hàng | Dải "BẢN THỬ — mua giả lập", Ấn Thủy Phủ 79.000đ, 120 / 650 Ngọc, Khôi phục giao dịch, Chính sách quyền riêng tư |
| Thử thách ngày | 30/10: Chương 2, Chỉ Rìu + Yêu nổ (quái chết bắn 4 viên), thưởng 300 vỏ sò + 10 Ngọc. VÀO → Long Biên phòng 1, quái nổ đạn hồng đúng luật → Bỏ lượt → "BỎ LƯỢT · Thử thách ngày · 30/10/2026" + Thư Tịch mới + thành tựu "Trăm yêu" |
| Cài đặt | Xem 1.3 |

### 1.3 Cài đặt — từng mục có tác dụng thật không

| Mục | Thử | Kết quả |
|---|---|---|
| Nhạc / Hiệu ứng | Nhạc 70 → 0% rồi về 70% | Giá trị đổi, giữ khi mở lại màn. Nghe được hay không: NOT ASSESSED |
| Rung | Tắt → vào trận, bị đánh trúng nhiều lần | `dumpsys vibrator_manager`: **không có lần rung mới** của gói (trước đó có, 15 ms). Bật lại được. Ghi chú: mọi lần rung của game gửi với `Usage=TOUCH` và bị Android bỏ (`ignored_for_settings`) vì máy này tắt rung chạm hệ thống — người tắt rung chạm sẽ không bao giờ thấy game rung |
| Bán kính cần | 28 → 40 px | Đổi giá trị; trong trận cần ẩn nên không xem được cỡ |
| Ẩn cần | Bật → trận | Không thấy vòng cần khi kéo; vẫn đi được |
| Hiện số sát thương | Tắt → trận | Không còn số nổi (máu 110 → 86 không có số nào) |
| Rung màn | 100 → 0% | Đổi; cảm nhận NOT ASSESSED |
| Giảm chuyển động | Bật → Làng | Mũi tên nhảy trên Mặt Trống biến mất |
| Ngôn ngữ | Tiếng Việt → English | **Đổi ngay**, màn dựng lại "Settings", Làng / mọi màn sau tiếng Anh |
| Xóa dữ liệu | 3 chạm (hồ sơ kiểm thử) | "Xóa dữ liệu" → "Really erase?" → "Erase all — this cannot be undone" → xóa → về luồng lần đầu (t1). Đúng |
| **Cuộn danh sách** | Kéo nội dung **lên** (để xem phần dưới) | **Không cuộn — 6/6 lần** (các điểm bắt đầu khác nhau, 300–1200 ms). Kéo xuống thì cuộn; kéo thanh cuộn mảnh bên phải thì cuộn. Cùng lệnh kéo lên ở màn Thành tựu cuộn bình thường. Hệ quả: Ngôn ngữ, Mua hàng, Quyền riêng tư, Xóa dữ liệu, Giới thiệu, **Chính sách quyền riêng tư** gần như không tới được bằng ngón (ảnh `10`) |

### 1.4 Chiến đấu chương 1–3, trùm, Ác Mộng, Hồi sinh, màn chết, kết

- **Hành Trang** hiện trước phòng 10 khi có `mt_khoi_dau` ("Hành Trang — mang theo một phép" / "Travel Pack — take one skill along").
- **Cáo Ba Đuôi** (chương 2, tay): gợi ý "Bản thật có lửa ở 3 chóp đuôi — đánh bản giả là nổ lửa", vạch đỏ lao đọc được. Chết 0:32 →
  **bảng Hồi sinh mở ~2,7 s rồi cú chạm đúp Hóa Rồng của tôi giữa màn rơi trúng "Thôi"** (log: `sfx_ui_cham` → `st_thua`). TapGuard 0,45 s
  của lượt trước có tác dụng với cú chạm ngay lúc mở, nhưng nút "Thôi" vẫn nằm đúng chỗ người chơi chạm đúp (y ≈ 330 logic, giữa màn).
  Màn THUA: "Bị hạ bởi: Cáo Ba Đuôi (lửa cáo)" + mẹo đúng đòn.
- **Rết Tinh** (chương 3, tiếng Anh, đứng yên không chạm): Hồi sinh? → "Watch ad · 50% HP" → sống lại 80/160 → chết lần 2 → DEFEAT
  "Defeated by: Centipede Demon (contact) — The head and segments bite on contact — stay off its crawling path and attack from range." (ảnh `11`, `12`).
  Lúc Long Khí đầy có **hai** lời nhắc cùng lúc: nhãn nổi "Double-tap: Dragon Form" và băng "Dragon Qi full — double-tap for Dragon Form".
- **Ác Mộng chương 1** phòng 6 (`vong1_day`, 8 thẻ tự chọn): nền xám đậm, Tinh Anh viền son. Chết 0:20 sau 8 cú trúng (~15 máu / cú)
  → "Bị hạ bởi: Cua Đá (kẹp càng)" nhưng mẹo là câu chung "Giữ khoảng cách, quái chạm vào cũng mất máu" (ảnh `13`).
- **Chương 3 phòng 1** (tiếng Anh, tay): hai Nấm Độc nấp sau gốc cây, đứng yên ở ô P thì ném 24 s không trúng gì; đi sang trái có đường bắn
  thì sạch phòng ngay ("Dodge!" hiện). Hợp ý đồ ("Stand behind rocks to block bullets") nhưng gợi ý nói "rocks" ở rừng toàn gốc cây.
- **Mộc Tinh → kết** (kịch bản `ket_thuc`, bất tử): "Trống 1/4" trên thanh trùm, đạn chanh đọc được trên nền rừng (ảnh `14`); thắng → t6 → t7
  → t8 "Gặp Âu Cơ" → Lời kết (vẫn chỉ chữ trên nền tối, ảnh `15`) → Làng → chương 3 mở → t5 → phòng 20. Mọi dòng `KIỂM` đúng.
- **Thuồng Luồng** (Luyện trùm, 8 kỹ năng): thắng 0:51, còn 55/110; cú lao có vạch đỏ, đầu rõ.

### 1.5 Tiếng Anh từ đầu đến cuối

Đi bằng tiếng Anh: t1, phòng 0, thẻ, Tạm dừng, Kết quả, Làng, Feats, Settings, Codex, Choose a chapter, Travel Pack, Revive?, DEFEAT, Sacred Forest.
Thuật ngữ thống nhất (Bronze Javelin, Dragon Form, Dragon Qi, Shells / Pearls, Centipede Demon, Fish Demon, Sacred Forest). Quét dữ liệu:
mọi chữ có dấu tiếng Việt trong cột `en` của `localization/chuoi.csv` (18 / 661) và `assets/data/*.json` là **tên riêng**
(Lạc Long Quân, Âu Cơ, Đông Sơn, Lĩnh Nam chích quái, Long Biên, Hồ Tây…), trừ:
- **"trượng"** (`truyen.json` t1, `thu_tich.json` Ngư Tinh) — đơn vị không giải thích, ngay câu đầu tiên của game;
- "chiên đàn (sandalwood)", "thuồng luồng", "ma trơi", "hồ" có chú giải ngay sau — chấp nhận được.
- Màn chờ nạp "đang in…" vẫn tiếng Việt khi chơi tiếng Anh (thấy ở lần chạy có `--the-tu-dong`; đường người chơi thường qua nhanh ~1 s).
- **Chữ đè nhau ở chân thẻ** (chỉ thấy ở tiếng Anh): "Earth" + "» completes Đông Sơn Bronze Armour" chồng lên nhau ("Eaxthcompletes…"),
  gặp 3 lần trong 3 phòng đầu (Golden Turtle, Bronze Skin) (ảnh `04`). Tiếng Việt "Hành Thổ" + "» đủ cặp Giáp Đồng Đông Sơn" nhiều khả năng
  cũng đè (cùng mã, chưa gặp trên máy).

### 1.6 Ổn định, hiệu năng, cảm giác

- **Ổn định:** ~36 phút liên tục (03:20–03:56) trộn bản release + debug: mở lần đầu, 4 phút bot, Làng đủ tính năng, 6 trận tay, kịch bản kết,
  đổi ngôn ngữ, xóa dữ liệu, ~12 lần force-stop / mở lại. **0** `SCRIPT ERROR` / `E/godot` / crash / ANR. Không app khác chen lên.
- **Release, bot chương 1 phòng 1 → 10, 230 s** (máy ấm: cpu 47–53 °C, `throttle=1`):
  SurfaceFlinger **60,6 fps, p99 16,49 ms, 0,19% khung rớt vsync** (13 508 khung, 26 khung > 25 ms, 9 khung > 33 ms, max 98,8 ms).
  Draw call mỗi giây ≤ 60 (đỉnh tức thời `dc_max` 86). **PSS 376 MB** (mục tiêu 07 §10 ≤ 250 — chưa đạt, như story 007 đã ghi).
- **Khựng:** mỗi lần vào phòng có đúng một khung 45–72 ms (`xl` 40–58 ms: dựng phòng), che phần lớn bởi màn mờ 0,2 s. Lần chọn thẻ đầu
  tiên của lượt có một khung **112 ms** (`xl` 98 ms, `tex` 48,7 → 54,7 MB: nạp texture thẻ) — thấy được như một cú giật nhỏ.
- **Độ trễ chạm:** chỉ đo được qua adb (~0,4 s mỗi lệnh — của adb, không phải game). Trong giới hạn đó, kéo → đi và thả → tự đánh
  phản hồi ngay ở khung kế tiếp trên ảnh. Ngón thật: NOT ASSESSED.

## 2. Điểm (phiếu docs/07 §9.7)

| Mục | Điểm | Lý do |
|---|---|---|
| **Đã tay** | **7** | Đủ phản hồi 02 §12: số nổi, "Dodge!", viền đỏ khi thấp máu, băng Hóa Rồng + triện SLAY EVIL, Hóa Rồng phòng 0 nay dạy được; 60 fps, p99 16,5 ms trên bản release. Chưa 8: phòng 1–2 chương 1 sạch trong 4 s đứng yên (không có gì để "đã"), cú giật 112 ms ở lần chọn thẻ đầu, cú giật nhẹ mỗi lần vào phòng; tiếng / rung không chấm được (và rung bị Android bỏ khi máy tắt rung chạm). |
| **Đọc được** | **7** | Vạch đỏ lao Thuồng Luồng, quạt vạch Rết Tinh, vạch lao Cáo, đạn hồng "Yêu nổ" trên nền đêm tím, đạn chanh Mộc Tinh trên nền rừng, Ác Mộng nền xám — đều tách khỏi nền ở ảnh 540 px. Trừ: Hắc Long (đồ đen) trên nền đêm chương 2 tương phản thấp hơn đồ mặc định; hai lời nhắc Hóa Rồng hiện chồng cùng lúc; "ngón tay" phòng 0 là khối trắng. |
| **Công bằng khi chết** | **7** | 5 màn THUA / DEFEAT, cả 5 ghi đúng tên quái + tên đòn (vi và en); 4/5 có mẹo đúng đòn (Cáo lửa cáo, Rết Tinh chạm thân, Mộc Tinh, Ngư Tinh nay đã có mẹo riêng trong dữ liệu). Cua Đá "kẹp càng" chỉ có mẹo chung. Một lần mất quyền hồi sinh vì chạm đúp giữa màn rơi vào "Thôi" sau 2,7 s — người nhìn màn sẽ ít gặp hơn tôi, nhưng vị trí nút vẫn oan. |

**Nhịp phòng:** chương 1 phòng 1–2 ~4 s (tay), bot release phòng 1–10 lần lượt 11 / 21 / 25 / 23 / 5 (Miếu) / 29 / 31 / 23 / 25 / 37 s;
chương 3 phòng 1 ~45 s (do phải tìm đường bắn); Luyện trùm Thuồng Luồng 51 s; Mộc Tinh bất tử ~2 phút.
**Độ khó cảm nhận:** đầu chương 1 vẫn quá dễ; chương 3 phòng đầu đòi di chuyển (tốt); Ác Mộng chương 1 với `vong1_day` chết 20 s khi né
bằng adb — gắt nhưng đòn đều có báo trước; trùm chính tay adb đều thua (0:32, 0:43) như các lượt trước.

## 3. Lỗi

**Lỗi chặn: 0.**

### Phải sửa trước khi lên store

| # | Lỗi | Sửa cụ thể | Ảnh |
|---|---|---|---|
| S1 | **Cài đặt: kéo nội dung lên không cuộn** (6/6 lần trên Pixel 3; kéo xuống được; thanh cuộn được; Thành tựu cùng `ManChung.scroll` thì kéo lên được). Ngôn ngữ / Xóa dữ liệu / **Chính sách quyền riêng tư** (store bắt buộc tới được) chỉ tới bằng thanh cuộn 8 px. | Tái hiện: `--lang`, mở Cài đặt, `adb shell input swipe 540 1000 540 300 500`. Soi khác biệt giữa `src/ui/settings.gd` và `achievements.gd` trong cùng ScrollContainer: control con nào nhận kéo dọc (nút −/+ hay hàng bật/tắt dùng `_gui_input` / `mouse_filter = STOP`, hoặc `_wipe_armed` / toast bắt sự kiện), cho hàng `MOUSE_FILTER_PASS`. Thêm kịch bản chạm `vuot` lên ở Cài đặt → `kiem` vị trí cuộn > 0. | `10` |
| S2 | **Chân thẻ kỹ năng chữ đè nhau** — `card_pick.gd` ~dòng 562: nhãn "» completes %s" căn phải không giới hạn trái, đè "Earth" / "Hành …". Gặp mỗi lượt có kỹ năng Kim + Thổ (Song Kỹ dài nhất "Đông Sơn Bronze Armour"). | Nếu `fm.x > foot_r.size.x - label_size(lt).x - 4` thì: bỏ tiền tố ("» Đông Sơn Bronze Armour"), hạ cỡ 6 → 5, hoặc đưa dòng song kỹ lên trên hàng hành (hai dòng). Thêm ca thẻ `kn` Thổ + song kỹ `sk_tho_kim` vào `tests/kiem_chu_man.gd` cho cả vi và en. | `04` |
| S3 | **Bộ nhớ PSS 376 MB > 250 MB** (07 §10, story 007 AC4 chưa tick). Không gây lỗi trong 36 phút trên Pixel 3 (4 GB). | Chủ dự án chốt: hoặc nâng ngân sách bản 1.0 (ghi vào 07 §10 như đã làm với dung lượng 150 MB), hoặc giảm (nạp tờ trùm / nền theo chương, giải phóng tờ chương khác). Đừng nộp với tiêu chí AC bỏ ngỏ. | — |

### Nhỏ (nên sửa, không chặn)

| # | Lỗi | Sửa gợi ý | Ảnh |
|---|---|---|---|
| N1 | Bảng Hồi sinh: nút "Thôi" / "No thanks" ở giữa màn, đúng chỗ người chơi chạm đúp Hóa Rồng; cú chạm 2,7 s sau khi bảng mở bỏ mất quyền hồi sinh. | Đưa "Thôi" xuống đáy bảng cách nút quảng cáo ≥ 60 px, hoặc "Thôi" cần hai chạm như Bỏ lượt. | `11` |
| N2 | Phòng 0: máu tụt 100 → 1 trong ~3 s lúc chờ bước "chạm nhanh hai lần" (kẹp ở 1 nên không thua). | Ở bước Hóa Rồng, Ốc Con không gây sát thương (hoặc ≤ 2) cho tới khi người chơi Hóa Rồng; hồi đầy máu khi xong bước. | `03` |
| N3 | Phòng 0: "ngón tay" hướng dẫn là khối trắng bo tròn trơn, đè lên người. | Vẽ hình ngón tay thật (05 §7.1) hoặc vòng tròn nhấp nháy dưới chân. | `02` |
| N4 | t1 (và tranh truyện): cú chạm "Tap to continue" đầu tiên ~2 s sau khi hiện bị bỏ, không báo. | Hiện chữ "Tap to continue" chỉ khi đã nhận chạm, hoặc rút thời gian khóa. | `01` |
| N5 | Tiếng Anh: "over fifty trượng long" ở câu đầu game (t1) và trang Codex Ngư Tinh. | "over fifty trượng (some 150 m) long" hoặc "hundreds of feet long". | `01` |
| N6 | Màn chờ "đang in…" tiếng Việt khi chơi tiếng Anh. | Chọn chữ theo ngôn ngữ đã lưu / ngôn ngữ máy. | — |
| N7 | Hai lời nhắc Hóa Rồng cùng lúc ("Double-tap: Dragon Form" nổi + băng "Dragon Qi full…"). | Giữ một. | — |
| N8 | Cua Đá "kẹp càng" chỉ có mẹo chung. | Thêm `quai.cua_da.don.kep_cang` vào `meo.json` ("Càng cua giơ lên là sắp kẹp — lùi ra khỏi tầm càng"); test mọi đòn quái thường có mẹo riêng như đã làm cho trùm. | `13` |
| N9 | Cú giật 112 ms ở lần chọn thẻ đầu (nạp texture thẻ); 45–72 ms mỗi lần vào phòng. | Nạp trước atlas thẻ khi vào lượt; dựng phòng kế tiếp trong lúc cửa mở như đã làm với tờ trùm. | — |
| N10 | Rung gửi `Usage=TOUCH` → Android bỏ khi người chơi tắt rung chạm hệ thống. | Ghi chú cho 1.0 (giới hạn `Input.vibrate_handheld`); bản sau dùng plugin rung với `USAGE_MEDIA` / `GAME`. | — |
| N11 | Làng: chạm nhãn tên nhà không mở (còn từ B). | Cho nhãn là vùng chạm của nhà. | — |
| N12 | Lò Đúc: "Nâng · 600" khi thiếu vỏ sò trông như bấm được, bấm im lặng. | Làm mờ nút + "Thiếu N vỏ sò" như Trang phục ("Cần 300 Ngọc"). | — |
| N13 | Thành tựu: nhận xong danh sách đổi chỗ ngay dưới ngón. | Giữ thứ tự tới khi rời màn. | — |
| N14 | Gợi ý "Stand behind rocks to block bullets" ở chương 3 (gốc cây). | Câu riêng chương 3 "…behind stumps". | — |
| N15 | Lời kết chỉ chữ trên nền tối (còn từ A, B). | Nền mờ t8 hoặc hình bọc trăm trứng. | `15` |
| N16 | Thử thách ngày: dòng "Không có Hồi sinh? (ô Long Mạch Hộ Mệnh vẫn có tác dụng)" đọc như câu hỏi. | "Không được hồi sinh (ô Long Mạch Hộ Mệnh vẫn có tác dụng)". | — |
| N17 | Hắc Long trên nền đêm chương 2 tương phản thấp. | Viền sáng 1 px quanh người chơi khi mặc đồ tối. | `08` |

### Các lỗi của lượt trước — kiểm lại

| Lỗi | Lượt này |
|---|---|
| B1 Hồi sinh nhận chạm đúp ngay lúc mở | Đã có TapGuard; còn vị trí nút (N1) |
| B4 Ngư Tinh không có mẹo | Đã có `trum.ngu_tinh` trong `meo.json` |
| B5 / A2 Bước Hóa Rồng phòng 0 bị bỏ | **Đã sửa** — bước giữ tới khi Hóa Rồng |
| B7 Dải "Vào Biển Đông" che người | **Đã sửa** — dải xuống nửa dưới |
| B11 Nhãn nhà không bấm được | Còn (N11) |
| B13 Lời kết chỉ chữ | Còn (N15) |

## 4. Ảnh (`bao-cao/anh-2026-10-30-ung-vien-1-0/`, Pixel 3, chỉ màn game)

| Ảnh | Nội dung |
|---|---|
| `01_mo_app_t1_en.jpg` | Mở app lần đầu: t1 "Ashore", "trượng" |
| `02_phong0_ngon_tay_trang.jpg` | Phòng 0: Tôm Binh, "Let go to attack", khối trắng "ngón tay" |
| `03_phong0_con_1_mau.jpg` | Phòng 0 bước Hóa Rồng: 1/100 máu |
| `04_the_chong_chu_en.jpg` | Thẻ Golden Turtle: "Earth" đè "» completes Đông Sơn Bronze Armour" |
| `05_lang_sau_luot_dau.jpg` | Làng sau lượt đầu: mở Bronze Drum + Codex, 150 vỏ sò |
| `06_mat_trong_khac.jpg` | Mặt Trống: khắc Thân Rồng 700 → 550 |
| `07_trang_phuc_hac_long.jpg` | Trang phục: mua + khoác Hắc Long |
| `08_thu_thach_hac_long_trong_tran.jpg` | Thử thách ngày, Long Biên: Hắc Long trong trận, "Yêu nổ" |
| `09_luyen_trum_xong.jpg` | LUYỆN XONG, không nhận thưởng |
| `10_cai_dat_khong_keo_len.jpg` | Cài đặt sau 6 lần kéo lên: không cuộn |
| `11_hoi_sinh_en.jpg` | Revive? (Watch ad / 30 Pearls / No thanks) ở Rết Tinh |
| `12_thua_ret_tinh_en.jpg` | DEFEAT: Centipede Demon (contact) + mẹo |
| `13_ac_mong_thua.jpg` | Ác Mộng chương 1: THUA, Cua Đá (kẹp càng), mẹo chung |
| `14_moc_tinh.jpg` | Mộc Tinh, Trống 1/4, đạn chanh |
| `15_loi_ket.jpg` | Lời kết |
| `16_chuong3_ne_en.jpg` | Chương 3 phòng 1 tiếng Anh: "Dodge!" |

Máy đã trả (`tha rc1` 03:56), app đã dừng, không còn tiến trình nền. APK của lượt này: `export/android/rc1_debug.apk`,
`export/android/rc1_release.apk`; log hiệu năng `export/hieu_nang_20261030_032857.log` (+ `.nhiet`, `.sf`, `.mem`).
