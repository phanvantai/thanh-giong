# Checklist phát hành 1.0 — Lạc Long Quân: Trừ Yêu

Story 008 (`production/epics/lac-long-quan-tru-yeu/story-008-phat-hanh.md`). Soạn 30/10/2026 (luồng phát hành). Lệnh build: `docs/BUILD.md` §6.2–6.4.
Quyết định của chủ dự án (docs/08 §6, 30/10): mã ứng dụng `studio.boolery.laclongquan`; team Apple `K6GZTHQ9Z5`; **1.0 không quảng cáo, không
mua trong app** (Cửa hàng "Sắp có"; AdMob + IAP ở 1.0.1); trang chính sách / hỗ trợ ở `laclongquan.taiphanvan.dev`; email hỗ trợ
`taipv.swe@gmail.com`.

Ký hiệu: **[x] đã xong (agent)** · **[ ] CHỦ** = việc cần tài khoản / quyết định / tải lên của chủ dự án · **[ ] AGENT** = agent làm được, chưa làm.

---

## 1. Bản build

| | Mục | Trạng thái |
|---|---|---|
| [x] | Mã ứng dụng `studio.boolery.laclongquan` ở mọi preset; phiên bản 1.0.0, mã build 1 | `export_presets.cfg`, `project.godot` |
| [x] | Bản release không có quảng cáo / mua giả lập (KiemTien, `tests/test_phat_hanh.gd`) | đã kiểm trên Pixel 3 bản release (`production/qa/evidence/story-008/pixel3-release/`) |
| [x] | Android: preset "Android Release" Gradle → AAB, arm64 + armv7, min SDK 24, target SDK 36, thư viện căn trang 16 KB, chỉ quyền `VIBRATE` | AAB thử ký khóa debug: `export/android/KHONG_NOP_STORE_lac_long_quan_release.aab` (131,5 MB) — **không nộp bản này** |
| [ ] CHỦ | Tạo upload key: `tools/tao_keystore.sh` → `~/keys/laclongquan-upload.jks`, mật khẩu vào Keychain; **sao lưu** file + mật khẩu ở 2 nơi ngoài máy | |
| [ ] CHỦ | `tools/build_phat_hanh.sh aab` → `export/android/lac_long_quan.aab` (ký upload key) | sau khi có upload key |
| [x] | iOS: preset "iOS", archive + IPA ký tự động team K6GZTHQ9Z5 ("Apple Distribution", hồ sơ "iOS Team Store Provisioning Profile: studio.boolery.laclongquan" do Xcode tự tạo 30/10) | `export/ios/LacLongQuan.xcarchive`, `LacLongQuan.ipa` (109 MB) |
| [ ] CHỦ | Tải IPA lên App Store Connect (Xcode Organizer › Distribute App, hoặc lệnh ở BUILD.md §6.4) — **sau khi đã tạo app trên App Store Connect** | |
| [ ] CHỦ | Chạy thử bản TestFlight trên iPhone thật (chưa ai chạy game trên iOS: simulator iOS 27 không chạy được template chính thức) | |
| [ ] AGENT | `tools/kiem_du_lieu.gd --release` (07 §9.1: lỗi nếu còn `chua_doi_chieu`, chuỗi cấm store) — chưa có trong repo (ghi chú story 005) | trước khi nộp |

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
| [x] | Email hỗ trợ / liên hệ | taipv.swe@gmail.com |
| [x] | Trang web | https://laclongquan.taiphanvan.dev |
| [ ] CHỦ | **Trang web phải chạy được trước khi nộp**: 30/10 07:46 tên miền `laclongquan.taiphanvan.dev` còn trỏ về trang đỗ của Porkbun (Chrome báo `ERR_CERT_DATE_INVALID`) — trang riêng do agent khác dựng (`laclongquan-landing/`); cần đăng lên GitHub Pages + CNAME DNS + chờ chứng chỉ HTTPS | cả hai store kiểm URL chính sách |
| [x] | Bản quyền (App Store "Copyright") | `© 2026 Tai Phan Van` (sửa nếu nhà phát triển hiển thị là tên khác — "như các app khác của chủ dự án") |
| [x] | Ghi công trong game | Cài đặt › Giới thiệu: Lĩnh Nam chích quái, Be Vietnam Pro (SIL OFL 1.1), Godot Engine (MIT) |

## 3. Phân loại nội dung

Game: hành động giả tưởng, Long Quân đánh quái / yêu tinh trong truyền thuyết; không máu, không người thật bị hại, không chữ tục, không tình dục,
không chất kích thích, không cờ bạc (rương ngày là quà miễn phí, không mua, không quay ngẫu nhiên bằng tiền), không trò chuyện / chia sẻ giữa
người chơi, không vị trí, không mua hàng, không quảng cáo (1.0). Trùm Hồ Tinh / Mộc Tinh hơi rợn (yêu quái) — mức nhẹ.

| | Bảng hỏi | Trả lời đề xuất (khai đúng sự thật) | Kết quả dự kiến |
|---|---|---|---|
| [ ] CHỦ | **IARC** (Play Console › Phân loại nội dung), loại "Trò chơi" | Bạo lực: **có — bạo lực giả tưởng với nhân vật không giống người thật / quái vật**, không máu, không chi tiết; Sợ hãi: nhân vật / cảnh có thể làm trẻ nhỏ sợ — **nhẹ**; Tình dục, ngôn từ tục, chất kích thích, cờ bạc (thật hoặc mô phỏng): **không**; Người dùng tương tác / chia sẻ nội dung / chia sẻ vị trí: **không**; Mua hàng số: **không**; Có quảng cáo: **không** | PEGI 7, ESRB E10+ (Fantasy Violence), USK 6–12 — docs/01 dự kiến ≈ 12+; IARC tự tính, chấp nhận kết quả |
| [ ] CHỦ | **App Store** › Age Rating (thang 2025: 4+ / 9+ / 13+ / 16+ / 18+) | Cartoon or Fantasy Violence: **Frequent/Intense** (đánh quái liên tục suốt trận); Horror/Fear Themes: **Infrequent/Mild**; mọi mục khác **None**; Unrestricted web access: **No** (link chính sách mở Safari, không có trình duyệt trong app); Gambling / Contests / User-generated content / Messaging: **No**; Made for Kids: **No** | ≈ **13+** (khớp ý docs/01 "12+") |
| [ ] CHỦ | **Play › Đối tượng mục tiêu** | **13–15, 16–17, 18+** (nhóm chính 14–35 tuổi, docs/01 §3); "Có hấp dẫn trẻ em không": **không** (store listing không nhắm trẻ em, 08 §4) | Nếu Google yêu cầu đối tượng hỗn hợp: xem 08 §4 (việc của 1.0.1 khi có quảng cáo) |

## 4. Quyền riêng tư — không thu thập dữ liệu

Cơ sở: bản 1.0 không có SDK nào ngoài Godot; không quyền INTERNET trên Android (`aapt dump`: chỉ `VIBRATE`); không tài khoản; tiến trình lưu trên
máy (`user://ho_so.json`); không phân tích, không báo lỗi gửi đi (07 §11). Link chính sách / hỗ trợ mở bằng trình duyệt của máy.

| | Trường | Trả lời |
|---|---|---|
| [ ] CHỦ | **Play › Bảo mật dữ liệu (Data Safety)** | "Ứng dụng có thu thập hoặc chia sẻ loại dữ liệu người dùng bắt buộc nào không?" → **Không**. (Mã hóa khi truyền, yêu cầu xóa dữ liệu: không áp dụng — không gửi dữ liệu, không tài khoản.) |
| [ ] CHỦ | **Play › Quảng cáo** | "Ứng dụng có chứa quảng cáo không?" → **Không** (1.0) |
| [ ] CHỦ | **Play › Quyền truy cập ứng dụng** | Mọi chức năng dùng được không cần đăng nhập / quyền đặc biệt |
| [ ] CHỦ | Play › các khai báo khác | Ứng dụng tin tức: không · Ứng dụng chính phủ: không · Tính năng tài chính: không · Sức khỏe: không · Ứng dụng VPN / theo dõi: không |
| [ ] CHỦ | **App Store › App Privacy** | "Do you or your third-party partners collect data from this app?" → **No, we do not collect data from this app** → nhãn "Data Not Collected" |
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
| [ ] AGENT | **Feature graphic** (Play) | **1024 × 500**, JPEG hoặc PNG 24-bit không alpha | **chưa làm** |
| [ ] AGENT | Ảnh điện thoại Android | 2–8 ảnh, dọc, cạnh ngắn ≥ 320 px, cạnh dài ≤ 2 × cạnh ngắn; nên ≥ 4 ảnh 1080 px trở lên (đủ điều kiện đề xuất). Pixel 3 chụp 1080 × 2160 (đúng tỉ lệ 1:2 tối đa) — dùng được thẳng | **chưa làm** bộ ảnh store (có ảnh duyệt 32 màn ở `production/qa/evidence/` nhưng là ảnh kiểm thử, cần chọn / chụp lại theo thứ tự trên, vi + en) |
| [ ] CHỦ / AGENT | Ảnh iPhone | **6,9"** (1320 × 2868 hoặc 1290 × 2796 dọc) — bộ bắt buộc; 6,5" (1284 × 2778 / 1242 × 2688) tùy chọn; App Store tự thu nhỏ cho máy nhỏ hơn. 1–10 ảnh mỗi ngôn ngữ | **chưa làm**. Không chụp được trên simulator (template iOS chính thức không chạy trên simulator iOS 27) và không mở cửa sổ Godot trên Mac → cần iPhone thật chạy bản TestFlight (iPhone 15 của chủ dự án cho 2556 × 1179 = 6,1"; cỡ 6,9" cần máy Pro Max hoặc dựng khung từ ảnh Pixel 3 — tỉ lệ khác, phải chụp lại) |
| [x] | Ảnh iPad | **Không cần**: preset iOS chỉ iPhone (`targeted_device_family=0`); iPad chạy app ở chế độ tương thích iPhone | |
| [ ] CHỦ | Video xem trước | Tùy chọn (Play: link YouTube; App Store: app preview 15–30 s) | bỏ qua cho 1.0 |

## 6. Google Play Console (studio.boolery.laclongquan)

| | Bước | Ghi chú |
|---|---|---|
| [ ] CHỦ | Tạo app: tên "Lạc Long Quân: Trừ Yêu", ngôn ngữ mặc định Tiếng Việt, **Trò chơi**, **Miễn phí** | khai báo chính sách nhà phát triển, luật xuất khẩu Mỹ |
| [ ] CHỦ | Bản dịch cửa hàng: vi (mặc định) + en-US — tên, mô tả ngắn, mô tả dài từ `mo-ta-store.md` | |
| [ ] CHỦ | Đồ họa: biểu tượng 512, feature graphic, ảnh điện thoại (mục 5) | |
| [ ] CHỦ | Thông tin liên hệ: email `taipv.swe@gmail.com`, trang web, URL chính sách | |
| [ ] CHỦ | Nội dung ứng dụng: chính sách quyền riêng tư, quyền truy cập, quảng cáo **không**, phân loại IARC, đối tượng mục tiêu 13+, Data Safety **không thu thập** (mục 3–4) | |
| [ ] CHỦ | Play App Signing: chọn **Google tạo và quản lý khóa ký app** (mặc định); tải AAB ký bằng upload key | |
| [ ] CHỦ | Thử nghiệm nội bộ: tạo bản phát hành, tải `export/android/lac_long_quan.aab`, ghi chú phát hành, thêm người thử | story 008: "lên track thử nghiệm nội bộ" |
| [ ] CHỦ | Kiểm tài khoản nhà phát triển: tài khoản **cá nhân** tạo sau 13/11/2023 phải chạy **thử nghiệm kín ≥ 12 người thử trong 14 ngày liên tục** trước khi xin quyền phát hành chính thức (tài khoản tổ chức thì không) | ảnh hưởng ngày lên store |
| [ ] CHỦ | Quốc gia / khu vực; sản xuất → gửi xét duyệt | |
| [ ] CHỦ | Target API: preset đặt **36**; Play Console báo nếu yêu cầu hiện hành khác — sửa `gradle_build/target_sdk` của preset "Android Release" | |

## 7. App Store Connect (studio.boolery.laclongquan, team K6GZTHQ9Z5)

| | Bước | Ghi chú |
|---|---|---|
| [x] | App ID `studio.boolery.laclongquan` trong team | Xcode tự đăng ký khi archive ký tự động (30/10) — kiểm ở developer.apple.com › Identifiers |
| [ ] CHỦ | Tạo app: Name "Lạc Long Quân: Trừ Yêu", Primary language Vietnamese (thêm English (U.S.)), Bundle ID `studio.boolery.laclongquan`, SKU (vd. `laclongquan-1`), User access Full | |
| [ ] CHỦ | Subtitle (≤ 30): vi "Hành động một ngón cái" · en "One-thumb legend action" (đề xuất) | |
| [ ] CHỦ | Promotional text (≤ 170), Description (≤ 4000): từ `mo-ta-store.md`; Keywords (≤ 100, phẩy, không lặp tên app): vi `truyền thuyết,rồng,yêu quái,roguelite,hành động,một tay,trống đồng,Việt Nam,ngũ hành` · en `legend,dragon,roguelite,action,one hand,vietnam,demon,myth,bronze drum` (đề xuất; không tên game khác) | |
| [ ] CHỦ | Support URL, Marketing URL (trang chủ), Privacy Policy URL, Copyright | mục 2 |
| [ ] CHỦ | Category Games › Action / Adventure; Age Rating (mục 3); App Privacy "Data Not Collected" (mục 4); Price Free; Availability | |
| [ ] CHỦ | App Review Information: họ tên, số điện thoại, email liên hệ; Sign-in required **No**; ghi chú: "Free game, no account, no ads, no in-app purchases in 1.0. The Shop screen shows 'Coming soon'." | |
| [ ] CHỦ | Tải build (BUILD.md §6.4) → TestFlight nội bộ → chạy thử trên iPhone → chọn build → Submit for Review | Không cần khai mã hóa (Info.plist đã có) |
| [ ] CHỦ | Ảnh iPhone 6,9" vi + en (mục 5) | |

## 8. Sau 1.0 (không chặn 1.0)

- 1.0.1: AdMob + UMP, Play Billing / StoreKit (`llq_an_thuy_phu`, `llq_ngoc_120`, `llq_ngoc_650`), "Khôi phục giao dịch", đổi Data Safety / App Privacy /
  Ads / phân loại "có mua trong app" theo SDK; quyết định NĐ 147/2024 + `iap_tat_o_vn` (08 §6 câu 5). Bản release khi đó: provider thật thay Stub
  trong `src/monetization/monetization.gd`; `KiemTien` vẫn giữ Stub ngoài bản release.
- Lớp monochrome cho biểu tượng Android 13 (themed icon).
- Cân nhắc đổi "Crescent Axe" → "Slant Axe" trong mô tả en (ghi chú story 005).
