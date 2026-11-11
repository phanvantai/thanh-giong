# Checklist phát hành 1.0 — Lạc Long Quân: Trừ Yêu

Story 008 (`production/epics/lac-long-quan-tru-yeu/story-008-phat-hanh.md`). Soạn 30/10/2026 (luồng phát hành). Lệnh build: `docs/BUILD.md` §6.2–6.4.
**Trạng thái 04/11/2026: 1.0.0 đã phát hành trên cả hai store.** Ô của CHỦ được đánh dấu theo App Store Connect, Google Play và ghi chép phiên 30/10. Còn trống: sao lưu upload key (§1), tìm trùng tên (§2), video xem trước (§5, bỏ qua cho 1.0).

Quyết định của chủ dự án (docs/08 §6, 30/10): mã ứng dụng `studio.boolery.laclongquan`; team Apple `K6GZTHQ9Z5`; **1.0 không quảng cáo, không
mua trong app** (Cửa hàng "Sắp có"; AdMob + IAP ở 1.0.1); trang chính sách / hỗ trợ ở `laclongquan.taiphanvan.dev`; email hỗ trợ
`hello@taiphanvan.dev`.

Ký hiệu: **[x] đã xong (agent)** · **[ ] CHỦ** = việc cần tài khoản / quyết định / tải lên của chủ dự án · **[ ] AGENT** = agent làm được, chưa làm.

---

## 1. Bản build

| | Mục | Trạng thái |
|---|---|---|
| [x] | Mã ứng dụng `studio.boolery.laclongquan` ở mọi preset; phiên bản 1.0.0, mã build 1 | `export_presets.cfg`, `project.godot` |
| [x] | Bản release không có quảng cáo / mua giả lập (KiemTien, `tests/test_phat_hanh.gd`) | đã kiểm trên Pixel 3 bản release (`production/qa/evidence/story-008/pixel3-release/`) |
| [x] | Android: preset "Android Release" Gradle → AAB, arm64 + armv7, min SDK 24, target SDK 36, thư viện căn trang 16 KB, chỉ quyền `VIBRATE` | AAB thử ký khóa debug: `export/android/KHONG_NOP_STORE_lac_long_quan_release.aab` (131,5 MB) — **không nộp bản này** |
| [ ] CHỦ | Tạo upload key: `tools/tao_keystore.sh` → `~/keys/laclongquan-upload.jks`, mật khẩu vào Keychain; **sao lưu** file + mật khẩu ở 2 nơi ngoài máy | Khóa đã có từ 30/10; chưa kiểm được đã sao lưu 2 nơi ngoài máy hay chưa |
| [x] | `tools/build_phat_hanh.sh aab` → `export/android/lac_long_quan.aab` (ký upload key) | sau khi có upload key |
| [x] | iOS: preset "iOS", archive + IPA ký tự động team K6GZTHQ9Z5 ("Apple Distribution", hồ sơ "iOS Team Store Provisioning Profile: studio.boolery.laclongquan" do Xcode tự tạo 30/10) | `export/ios/LacLongQuan.xcarchive`, `LacLongQuan.ipa` (109 MB) |
| [x] | Tải IPA lên App Store Connect (Xcode Organizer › Distribute App, hoặc lệnh ở BUILD.md §6.4) — **sau khi đã tạo app trên App Store Connect** | |
| [x] | Chạy thử bản TestFlight trên iPhone thật (chưa ai chạy game trên iOS: simulator iOS 27 không chạy được template chính thức) | Đã cài qua TestFlight; video gửi App Review quay trên iPhone 15, iOS 27 |
| [x] | `tools/kiem_du_lieu.gd --release` (07 §9.1: lỗi nếu còn `chua_doi_chieu`, chuỗi cấm store) | Đạt 04/11/2026: 0 lỗi, 0 cảnh báo |

## 2. Thông tin chung (cả hai store)

| | Trường | Giá trị |
|---|---|---|
| [x] | Tên app (≤ 30 ký tự) | vi **Lạc Long Quân: Trừ Yêu** (22) · en cùng tên (30/10: một tên Việt mọi nơi) — tên dưới biểu tượng trên máy: "Lạc Long Quân" |
| [x] | Mô tả ngắn (Play, ≤ 80) | `production/release/mo-ta-store.md` § Mô tả ngắn (vi 75, en 74) |
| [x] | Mô tả dài | `mo-ta-store.md` § Mô tả dài vi / en (khóa lời M4). Câu "Không thể lực, không quảng cáo bắt buộc, không bán chỉ số" vẫn đúng với 1.0 (1.0 không có quảng cáo nào) |
| [ ] CHỦ | Đã tìm trùng tên trên cả hai store (08 §4) | tìm "Lạc Long Quân" / "Lac Long Quan" trên Play và App Store trước khi tạo app |
| [x] | Thể loại | Play: **Trò chơi › Hành động**. App Store: chính **Games › Action**, phụ **Games › Adventure** |
| [x] | Giá | Miễn phí, không mua trong app (1.0) |
| [x] | Chính sách quyền riêng tư (URL) | https://laclongquan.taiphanvan.dev/privacy.html (game mở link này ở Cài đặt và Cửa hàng) |
| [x] | Hỗ trợ (URL) | https://laclongquan.taiphanvan.dev/support.html (nút Hỗ trợ trong Cài đặt) |
| [x] | Email hỗ trợ / liên hệ | hello@taiphanvan.dev |
| [x] | Trang web | https://laclongquan.taiphanvan.dev |
| [x] | **Trang web chạy được trước khi nộp** | Chạy trên VPS examino-dev (`trien-khai-web/deploy.sh`), https://laclongquan.taiphanvan.dev |
| [x] | Bản quyền (App Store "Copyright") | `© 2026 Tai Phan Van` (sửa nếu nhà phát triển hiển thị là tên khác — "như các app khác của chủ dự án") |
| [x] | Ghi công trong game | Cài đặt › Giới thiệu: Lĩnh Nam chích quái, Be Vietnam Pro (SIL OFL 1.1), Godot Engine (MIT) |

## 3. Phân loại nội dung

Game: hành động giả tưởng, Long Quân đánh quái / yêu tinh trong truyền thuyết; không máu, không người thật bị hại, không chữ tục, không tình dục,
không chất kích thích, không cờ bạc (rương ngày là quà miễn phí, không mua, không quay ngẫu nhiên bằng tiền), không trò chuyện / chia sẻ giữa
người chơi, không vị trí, không mua hàng, không quảng cáo (1.0). Trùm Hồ Tinh / Mộc Tinh hơi rợn (yêu quái) — mức nhẹ.

| | Bảng hỏi | Trả lời đề xuất (khai đúng sự thật) | Kết quả dự kiến |
|---|---|---|---|
| [x] | **IARC** (Play Console › Phân loại nội dung), loại "Trò chơi" | Bạo lực: **có — bạo lực giả tưởng với nhân vật không giống người thật / quái vật**, không máu, không chi tiết; Sợ hãi: nhân vật / cảnh có thể làm trẻ nhỏ sợ — **nhẹ**; Tình dục, ngôn từ tục, chất kích thích, cờ bạc (thật hoặc mô phỏng): **không**; Người dùng tương tác / chia sẻ nội dung / chia sẻ vị trí: **không**; Mua hàng số: **không**; Có quảng cáo: **không** | PEGI 7, ESRB E10+ (Fantasy Violence), USK 6–12 — docs/01 dự kiến ≈ 12+; IARC tự tính, chấp nhận kết quả |
| [x] | **App Store** › Age Rating (thang 2025: 4+ / 9+ / 13+ / 16+ / 18+) | Cartoon or Fantasy Violence: **Frequent/Intense** (đánh quái liên tục suốt trận); Horror/Fear Themes: **Infrequent/Mild**; mọi mục khác **None**; Unrestricted web access: **No** (link chính sách mở Safari, không có trình duyệt trong app); Gambling / Contests / User-generated content / Messaging: **No**; Made for Kids: **No** | ≈ **13+** (khớp ý docs/01 "12+") |
| [x] | **Play › Đối tượng mục tiêu** | **13–15, 16–17, 18+** (nhóm chính 14–35 tuổi, docs/01 §3); "Có hấp dẫn trẻ em không": **không** (store listing không nhắm trẻ em, 08 §4) | Nếu Google yêu cầu đối tượng hỗn hợp: xem 08 §4 (việc của 1.0.1 khi có quảng cáo) |

## 4. Quyền riêng tư — không thu thập dữ liệu

Cơ sở: bản 1.0 không có SDK nào ngoài Godot; không quyền INTERNET trên Android (`aapt dump`: chỉ `VIBRATE`); không tài khoản; tiến trình lưu trên
máy (`user://ho_so.json`); không phân tích, không báo lỗi gửi đi (07 §11). Link chính sách / hỗ trợ mở bằng trình duyệt của máy.

| | Trường | Trả lời |
|---|---|---|
| [x] | **Play › Bảo mật dữ liệu (Data Safety)** | "Ứng dụng có thu thập hoặc chia sẻ loại dữ liệu người dùng bắt buộc nào không?" → **Không**. (Mã hóa khi truyền, yêu cầu xóa dữ liệu: không áp dụng — không gửi dữ liệu, không tài khoản.) |
| [x] | **Play › Quảng cáo** | "Ứng dụng có chứa quảng cáo không?" → **Không** (1.0) |
| [x] | **Play › Quyền truy cập ứng dụng** | Mọi chức năng dùng được không cần đăng nhập / quyền đặc biệt |
| [x] | Play › các khai báo khác | Ứng dụng tin tức: không · Ứng dụng chính phủ: không · Tính năng tài chính: không · Sức khỏe: không · Ứng dụng VPN / theo dõi: không |
| [x] | **App Store › App Privacy** | "Do you or your third-party partners collect data from this app?" → **No, we do not collect data from this app** → nhãn "Data Not Collected" |
| [x] | Privacy manifest (iOS) | `PrivacyInfo.xcprivacy` Godot tự sinh trong IPA: `NSPrivacyTracking` false, không `NSPrivacyCollectedDataTypes`; API cần lý do của engine: FileTimestamp (DDA9.1, C617.1), SystemBootTime (35F9.1), DiskSpace (E174.1, 85F4.1). Không có SDK bên thứ ba cần manifest riêng |
| [x] | ATT (App Tracking Transparency) | Không xin (không theo dõi) |
| [x] | Mã hóa xuất khẩu (App Store) | `ITSAppUsesNonExemptEncryption` = false trong Info.plist → App Store Connect không hỏi lại |
| [x] | Chuỗi mục đích iOS | Camera / micro / thư viện ảnh: "Lạc Long Quân không dùng …" (engine liên kết API, game không dùng; App Store đòi chuỗi) |

## 5. Đồ họa store

Ảnh / biểu tượng chụp và dựng **không có hình trẻ em**, không nhân vật kiểu hoạt hình thiếu nhi (08 §4). Thứ tự ảnh (08 §4): Ngư Tinh + Hóa Rồng;
Mặt Trống Đồng; Hồ Tinh hóa người; chọn kỹ năng Ngũ hành; tranh Đầm Xác Cáo. Mỗi bộ có bản vi và en.

| | Tài sản | Kích thước / quy định | Trạng thái |
|---|---|---|---|
| [x] | Biểu tượng Play | 512 × 512, PNG 32-bit | `production/release/bieu-tuong/a_mat_long_quan/icon_512.png` (phương án A đang dùng) |
| [x] | Biểu tượng App Store | 1024 × 1024, RGB không alpha, không bo góc | `assets/bieu_tuong_app/icon_1024.png` (đã nằm trong IPA, Xcode sinh đủ cỡ) |
| [x] | Biểu tượng thích ứng Android | nền + tiền cảnh 432 | `assets/bieu_tuong_app/android_fg.png`, `android_bg.png` (chưa có lớp monochrome Android 13 — không bắt buộc) |
| [x] | **Feature graphic** (Play) | **1024 × 500**, JPEG hoặc PNG 24-bit không alpha | `production/release/anh-store/feature_graphic_{vi,en}.png` (kgd_feature_graphic.py; cả hai ghi "Lạc Long Quân: Trừ Yêu") |
| [x] | Ảnh điện thoại Android | 2–8 ảnh, dọc, 1080 × 2160 | `production/release/anh-store/play/{vi,en}/` 8 ảnh mỗi ngôn ngữ (Pixel 3, 30/10) |
| [x] | Ảnh iPhone | **6,9"** 1320 × 2868 dọc | `production/release/anh-store/ios/{vi,en}/` 8 ảnh mỗi ngôn ngữ — Pixel 3 đặt `wm size 1320x2868` + `--dem-an-toan=37` giả vùng Dynamic Island (30/10) |
| [x] | Ảnh iPad | **Không cần**: preset iOS chỉ iPhone (`targeted_device_family=0`); iPad chạy app ở chế độ tương thích iPhone | |
| [ ] CHỦ | Video xem trước | Tùy chọn (Play: link YouTube; App Store: app preview 15–30 s) | bỏ qua cho 1.0 |

## 6. Google Play Console (studio.boolery.laclongquan)

| | Bước | Ghi chú |
|---|---|---|
| [x] | Tạo app: tên "Lạc Long Quân: Trừ Yêu", ngôn ngữ mặc định Tiếng Việt, **Trò chơi**, **Miễn phí** | khai báo chính sách nhà phát triển, luật xuất khẩu Mỹ |
| [x] | Bản dịch cửa hàng: vi (mặc định) + en-US — tên, mô tả ngắn, mô tả dài từ `mo-ta-store.md` | |
| [x] | Đồ họa: biểu tượng 512, feature graphic, ảnh điện thoại (mục 5) | |
| [x] | Thông tin liên hệ: email `hello@taiphanvan.dev`, trang web, URL chính sách | |
| [x] | Nội dung ứng dụng: chính sách quyền riêng tư, quyền truy cập, quảng cáo **không**, phân loại IARC, đối tượng mục tiêu 13+, Data Safety **không thu thập** (mục 3–4) | |
| [x] | Play App Signing: chọn **Google tạo và quản lý khóa ký app** (mặc định); tải AAB ký bằng upload key | |
| [x] | Thử nghiệm nội bộ: tạo bản phát hành, tải `export/android/lac_long_quan.aab`, ghi chú phát hành, thêm người thử | story 008: "lên track thử nghiệm nội bộ" |
| [x] | Kiểm tài khoản nhà phát triển: tài khoản **cá nhân** tạo sau 13/11/2023 phải chạy **thử nghiệm kín ≥ 12 người thử trong 14 ngày liên tục** trước khi xin quyền phát hành chính thức (tài khoản tổ chức thì không) | không còn chặn: bản production đã `completed` |
| [x] | Quốc gia / khu vực; sản xuất → gửi xét duyệt | |
| [x] | Target API: preset đặt **36**; Play Console báo nếu yêu cầu hiện hành khác — sửa `gradle_build/target_sdk` của preset "Android Release" | |

## 7. App Store Connect (studio.boolery.laclongquan, team K6GZTHQ9Z5)

| | Bước | Ghi chú |
|---|---|---|
| [x] | App ID `studio.boolery.laclongquan` trong team | Xcode tự đăng ký khi archive ký tự động (30/10) — kiểm ở developer.apple.com › Identifiers |
| [x] | Tạo app: Name "Lạc Long Quân: Trừ Yêu", Primary language Vietnamese (thêm English (U.S.)), Bundle ID `studio.boolery.laclongquan`, SKU (vd. `laclongquan-1`), User access Full | |
| [x] | Subtitle (≤ 30): vi "Hành động một ngón cái" · en "One-thumb legend action" (đề xuất) | 1.0.0 dùng chữ này. Từ 1.0.1: vi "Hành động chơi một tay", en "Vietnam Myth Roguelite Action" |
| [x] | Promotional text (≤ 170), Description (≤ 4000): từ `mo-ta-store.md`; Keywords (≤ 100, phẩy, không lặp tên app): vi `truyền thuyết,rồng,yêu quái,roguelite,hành động,một tay,trống đồng,Việt Nam,ngũ hành` · en `legend,dragon,roguelite,action,one hand,vietnam,demon,myth,bronze drum` (đề xuất; không tên game khác) | Giá trị từ 1.0.1: `mo-ta-store.md` § ASO 1.0.1 |
| [x] | Support URL, Marketing URL (trang chủ), Privacy Policy URL, Copyright | mục 2 |
| [x] | Category Games › Action / Adventure; Age Rating (mục 3); App Privacy "Data Not Collected" (mục 4); Price Free; Availability | |
| [x] | App Review Information: họ tên, số điện thoại, email liên hệ; Sign-in required **No**; ghi chú: "Free game, no account, no ads, no in-app purchases in 1.0. The Shop screen shows 'Coming soon'." | |
| [x] | Tải build (BUILD.md §6.4) → TestFlight nội bộ → chạy thử trên iPhone → chọn build → Submit for Review | Không cần khai mã hóa (Info.plist đã có) |
| [x] | Ảnh iPhone 6,9" vi + en (mục 5) | |

## 8. Sau 1.0 (không chặn 1.0)

- 1.0.1: AdMob + UMP, Play Billing / StoreKit (`llq_an_thuy_phu`, `llq_ngoc_120`, `llq_ngoc_650`), "Khôi phục giao dịch", đổi Data Safety / App Privacy /
  Ads / phân loại "có mua trong app" theo SDK; quyết định NĐ 147/2024 + `iap_tat_o_vn` (08 §6 câu 5). Bản release khi đó: provider thật thay Stub
  trong `src/monetization/monetization.gd`; `KiemTien` vẫn giữ Stub ngoài bản release.
- Lớp monochrome cho biểu tượng Android 13 (themed icon).
- Cân nhắc đổi "Crescent Axe" → "Slant Axe" trong mô tả en (ghi chú story 005).
