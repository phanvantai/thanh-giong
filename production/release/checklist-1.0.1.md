# Checklist phát hành 1.0.1 — quảng cáo thưởng + mua trong app

Story 008 (`production/epics/lac-long-quan-tru-yeu/story-008-phat-hanh.md`), đã gộp vào `main` 04/11/2026. Soạn 30/10/2026. Kỹ thuật: `docs/07` §14.
Bổ sung cho `checklist-1.0.md` (mọi mục 1.0 vẫn áp dụng; dưới đây chỉ phần **đổi** khi có AdMob + IAP).

Ký hiệu: **[x] đã xong (agent)** · **[ ] CHỦ** = việc cần tài khoản / quyết định / tải lên của chủ dự án · **[ ] AGENT** = agent làm được, chưa làm.

---

## 1. Bản build

| | Mục | Ghi chú |
|---|---|---|
| [x] | Provider thật: AdMobAds (Poing 5.1.0, GMA Next-Gen 1.4.0, UMP), PlayBillingStore (Billing 9.1.0), StoreKitStore (plugin IOSInAppPurchase v0.4.0, 05/11) | `src/monetization/`, `tests/test_kiem_tien_that.gd` |
| [x] | Một file cấu hình `assets/data/kiem_tien.json`; `kiem_tien_that` = true, `iap_tat_o_vn` = false | đang là **mã THỬ** của Google |
| [x] | Phiên bản 1.0.1, mã build Android 3, iOS 3 (mã 2 đã dùng cho 1.0.0) | `export_presets.cfg`, `project.godot` |
| [x] | APK THỬ release trên Pixel 3: quảng cáo thử của Google xem hết → hồi sinh; UMP EEA; Cài đặt có Khôi phục + Lựa chọn quảng cáo | `production/qa/evidence/story-008/kiem-tien-that/` |
| [x] | Điền App ID + ad unit rewarded thật (Android, iOS) vào `kiem_tien.json` (05/11, AdMob `pub-8555407335287438`; bản thử `thu`/`thu_qc`/`ios_thu` tự đổi về mã thử của Google) | `tools/build_phat_hanh.sh aab/ios` từ chối khi còn mã thử |
| [~] | (05/11: AAB 1.0.1 build 3 đã lên track nội bộ, completed; track chưa có người thử — CHỦ thêm email + license tester rồi thử mua) `tools/build_phat_hanh.sh aab` (upload key) → track **thử nghiệm nội bộ** → cài từ Play → thử mua bằng tài khoản license tester (thẻ thử, "luôn chấp nhận", "chậm" = PENDING, "từ chối") | mua thật chưa thử được (app chưa có trên Play) |
| [x] | iOS StoreKit: plugin `IOSInAppPurchase` (hrk4649 v0.4.0, bản dựng Godot 4.7.2 của Mistmarch) + StoreKitStore viết lại, test plugin giả | 07 §14.2 |
| [x] | Mua thử sandbox trên iPhone 15 (05/11): Ấn Thủy Phủ, 120, 650 Ngọc thành công; Apple báo trùng giao dịch qua updateTask (chống cấp trùng theo transactionId); Khôi phục hủy mật khẩu → lỗi đúng luồng | `production/qa/evidence/story-008/ios-storekit/` |
| [x] | (05/11: `ios` nộp store đã build + tải lên App Store Connect, 1.0.1 build 3, mã AdMob iOS thật, có IOSInAppPurchase) Build iOS với plugin Poing iOS (SPM GoogleMobileAds) + IOSInAppPurchase: `ios_thu` 05/11 chạy trên iPhone 15, quảng cáo thưởng thử tải được | `ios` (nộp store) chưa chạy |
| [ ] CHỦ | TestFlight: quảng cáo thử trên iPhone, form UMP (thiết bị thử EEA) | |
| [x] | (05/11: đã đăng + deploy, hiệu lực 05/11/2026) Đăng `privacy-1.0.1.html` thành `privacy.html` (bỏ noindex + dải BẢN NHÁP, điền ngày) **cùng ngày** 1.0.1 lên store | bản nháp: `laclongquan-landing/privacy-1.0.1.html` |
| [x] | `app-ads.txt` (05/11, đã deploy; AdMob xác minh có thể mất tới 24 giờ) ở gốc trang nhà phát triển (`https://laclongquan.taiphanvan.dev/app-ads.txt`, dòng do AdMob cấp; trang web nhà phát triển trong store listing phải trùng tên miền) | |

## 2. AdMob (console)

| | Mục |
|---|---|
| [x] | (05/11: Android `~8159816681` /3037976198, iOS `~2031007126` /4295575363) Tạo 2 app (Android `studio.boolery.laclongquan`, iOS) → App ID; mỗi app 1 ad unit **Rewarded** (tùy chọn tách theo điểm đặt `hoi_sinh`, `thuong_them`, `doi_the`, `ruong_ngay` → `rewarded_theo_diem`) |
| [ ] CHỦ | Privacy & messaging › **European regulations (GDPR)**: tạo + xuất bản thông điệp cho cả 2 app (không có thì form UMP không hiện ở EEA/UK/CH và không được phục vụ quảng cáo ở đó). US state regulations: tùy chọn |
| [ ] CHỦ | Blocking controls › Sensitive categories: chặn cờ bạc / cá cược, hẹn hò, rượu bia, vay tiêu dùng, chính trị, tôn giáo, gợi dục (04 §7.1); Max ad content rating **PG** (game cũng gửi PG bằng code) |
| [ ] CHỦ | Sau khi app lên store: liên kết app AdMob ↔ store; thanh toán AdMob (thuế, ngân hàng) |

## 3. Google Play Console

| | Mục | Trả lời / ghi chú |
|---|---|---|
| [x] | (05/11: đã tạo + ACTIVE cả 3, tên/mô tả vi + en-US, giá VND 79.000 / 25.000 / 129.000) Kiếm tiền › Sản phẩm › **Sản phẩm trong ứng dụng** | `llq_an_thuy_phu` — Ấn Thủy Phủ — 79.000đ (US$2.99) — một lần (game **acknowledge**, không consume); `llq_ngoc_120` — 120 Ngọc Trai — 25.000đ (US$0.99) — game **consume**; `llq_ngoc_650` — 650 Ngọc Trai — 129.000đ (US$4.99) — consume. Tên / mô tả vi + en lấy từ `localization/chuoi.csv` (`ui.cua_hang.sp.*`, `ui.cua_hang.atp.*`) |
| [x] | (05/11: đã có — Play cho tạo + bật sản phẩm có giá) Hồ sơ thanh toán (merchant) | bắt buộc trước khi tạo sản phẩm có giá |
| [x] | (05/11: đã lưu Có, chờ gửi duyệt cùng 1.0.1) Nội dung ứng dụng › **Quảng cáo** | "Ứng dụng có chứa quảng cáo không?" → **Có** (nhãn "Có quảng cáo" trên store) |
| [x] | (05/11: đã lưu; nằm trong Publishing overview chờ gửi xét duyệt cùng 1.0.1) Nội dung ứng dụng › **Mã nhận dạng quảng cáo** (Advertising ID) | **Có dùng**; mục đích: Quảng cáo hoặc tiếp thị, Phân tích, Ngăn chặn gian lận / bảo mật (do SDK AdMob) |
| [x] | (05/11: chủ nộp lại bảng hỏi; Mua hàng số + Quảng cáo = có) **Phân loại nội dung (IARC)** — làm lại | như 1.0, đổi: **Có quảng cáo: có**; **Mua hàng kỹ thuật số: có** (không loot box, không tiền ảo mua vật phẩm ngẫu nhiên) → store hiện "Mua hàng trong ứng dụng" |
| [ ] CHỦ | **Đối tượng mục tiêu** | giữ 13+ (không nhắm trẻ em) → không thuộc chính sách Gia đình; AdMob `child_directed` = false |
| [x] | (05/11: đã lưu theo mục 5) **Bảo mật dữ liệu (Data Safety)** — làm lại | mục 5 dưới |

## 4. App Store Connect

| | Mục | Ghi chú |
|---|---|---|
| [ ] CHỦ | Agreements, Tax, and Banking: **Paid Apps Agreement** | bắt buộc để bán IAP |
| [x] | (05/11: ảnh xét duyệt 1179×2556, Availability mọi nước, gom cùng 1.0.1 trong đợt nộp) (05/11: đã tạo 3 IAP, tên vi + en, giá US$2.99 / 0.99 / 4.99, ghi chú xét duyệt; còn ảnh xét duyệt + gắn vào 1.0.1) In-App Purchases: `llq_an_thuy_phu` (**Non-Consumable**), `llq_ngoc_120`, `llq_ngoc_650` (**Consumable**); bậc giá tương đương 79.000đ / 25.000đ / 129.000đ; tên hiển thị + mô tả vi / en; ảnh chụp màn Cửa hàng cho xét duyệt; gắn vào phiên bản 1.0.1 khi nộp | StoreKit đã có (07 §14.2) |
| [x] | (05/11: đã publish theo mục 6) **App Privacy** — làm lại | mục 6 dưới |
| [x] | (05/11: advertising = có, lootBox = không) Age Rating — làm lại | thêm: "Advertising" / quảng cáo: có (quảng cáo PG, không nhắm trẻ em); "In-App Purchases": có. Kết quả dự kiến vẫn ≈ 13+ |
| [x] | (05/11: đã viết lại toàn bộ ghi chú 1.0.1) App Review Information › Notes | "Rewarded ads only appear when the player taps an ad button (revive, +50% shells, daily chest, card reroll); max 8/day. Non-personalised ads, no ATT prompt (no tracking). Restore Purchases: Settings › Purchases and Shop." |
| [x] | ATT | **Không xin** — preset `privacy/tracking_enabled=false`, không `NSUserTrackingUsageDescription` (07 §14.4) |
| [ ] CHỦ | Privacy manifest | GoogleMobileAds (SPM) có `PrivacyInfo.xcprivacy` riêng; Godot tự sinh của app — kiểm trong IPA sau khi build iOS 1.0.1 |

## 5. Play — Bảo mật dữ liệu (Data Safety) cho 1.0.1

Nguồn: Google "GMA Next-Gen SDK — Play data disclosure" (developers.google.com/admob/android/next-gen/privacy/play-data-disclosure, xem
30/10/2026): SDK tự **thu thập và chia sẻ** IP, tương tác sản phẩm, chẩn đoán, mã thiết bị, cho mục đích quảng cáo, phân tích, chống gian lận;
mã hóa khi truyền. Game không gửi dữ liệu nào khác (không máy chủ, không phân tích riêng). **Chủ dự án là người chịu trách nhiệm cuối cùng —
đối chiếu lại trang của Google lúc nộp.**

| Câu hỏi | Trả lời |
|---|---|
| Ứng dụng thu thập hoặc chia sẻ loại dữ liệu bắt buộc nào không? | **Có** |
| Mọi dữ liệu người dùng được mã hóa khi truyền? | **Có** (TLS — SDK Google, Play Billing) |
| Có cách để người dùng yêu cầu xóa dữ liệu? | **Không** (không tài khoản; dữ liệu do SDK Google xử lý; người dùng đặt lại / xóa mã quảng cáo trong cài đặt máy) |
| **Vị trí › Vị trí gần đúng** | Thu thập **và** chia sẻ (ước tính từ địa chỉ IP); không tạm thời; bắt buộc; mục đích: Quảng cáo hoặc tiếp thị, Phân tích, Ngăn chặn gian lận |
| **Hoạt động trong ứng dụng › Tương tác với ứng dụng** | Thu thập và chia sẻ; bắt buộc; Quảng cáo hoặc tiếp thị, Phân tích, Ngăn chặn gian lận |
| **Thông tin và hiệu suất ứng dụng › Chẩn đoán** | Thu thập và chia sẻ; bắt buộc; Phân tích, Quảng cáo hoặc tiếp thị, Ngăn chặn gian lận |
| **Mã thiết bị hoặc mã khác** | Thu thập và chia sẻ (mã quảng cáo Android, app set ID); bắt buộc; Quảng cáo hoặc tiếp thị, Phân tích, Ngăn chặn gian lận |
| Thông tin tài chính › Lịch sử mua hàng | **Không khai** — game chỉ lưu id sản phẩm / mã giao dịch trên máy, không gửi đi; thanh toán do Google Play xử lý. (Đối chiếu hướng dẫn Play về dữ liệu do Google Play Billing xử lý lúc nộp) |
| Thông tin cá nhân, tin nhắn, ảnh, tệp, danh bạ, sức khỏe, vị trí chính xác… | **Không** |

Quyền trong manifest 1.0.1 (aapt2, APK thử 30/10): VIBRATE, INTERNET, ACCESS_NETWORK_STATE, AD_ID, `com.google.android.gms.permission.AD_ID`,
`com.android.vending.BILLING`, READ_BASIC_PHONE_STATE, WAKE_LOCK, FOREGROUND_SERVICE (ba quyền cuối do SDK Google kéo theo; không quyền nguy hiểm
nào cần hỏi người dùng lúc chạy).

## 6. App Store — App Privacy cho 1.0.1

Nguồn: Google "Prepare for App Store data disclosure" (developers.google.com/admob/ios/privacy/data-disclosure, xem 30/10/2026). Game không xin
ATT, không IDFA, quảng cáo không cá nhân hóa → đề xuất **không "dùng để theo dõi"**; không liên kết với danh tính (không tài khoản).
**Đối chiếu lại trang của Google lúc nộp** (trang ghi rõ nhà phát triển tự chịu trách nhiệm).

| Loại dữ liệu (Apple) | Mục đích | Liên kết người dùng | Theo dõi |
|---|---|---|---|
| Location › **Coarse Location** (IP) | Third-Party Advertising, Analytics | Không | Không |
| Identifiers › **Device ID** (mã gắn app / nhà phát triển; không IDFA) | Third-Party Advertising, Analytics | Không | Không |
| Usage Data › **Product Interaction** | Third-Party Advertising, Analytics | Không | Không |
| Usage Data › **Advertising Data** | Third-Party Advertising | Không | Không |
| Diagnostics › **Crash Data**, **Performance Data** | Analytics, Third-Party Advertising | Không | Không |
| Purchases › Purchase History | **Không khai** (StoreKit do Apple xử lý; game không gửi đi) | — | — |

"Do you or your third-party partners collect data from this app?" → **Yes** (nhãn không còn "Data Not Collected").

## 7. Mô tả store / trang web

| | Mục |
|---|---|
| [ ] CHỦ | `mo-ta-store.md`: câu "Không thể lực, không quảng cáo bắt buộc, không bán chỉ số" vẫn đúng (quảng cáo tự chọn, không bán chỉ số); bỏ mọi câu "không quảng cáo" tuyệt đối nếu có |
| [ ] CHỦ | Trang giới thiệu: thêm "Quảng cáo thưởng tùy chọn · Mua trong ứng dụng không bán chỉ số" khi 1.0.1 phát hành |
| [x] | Bản nháp chính sách quyền riêng tư 1.0.1 (vi + en) | `laclongquan-landing/privacy-1.0.1.html` |


## Nộp 1.0.1 (05/11/2026)

- iOS: 1.0.1 (3) + 3 IAP gom một đợt nộp (IAP đầu tiên phải đi cùng bản app — API Shipdeck nộp riêng bị Apple từ chối; làm qua web App Review › Draft Submission) → **Waiting for Review**.
- Play: production 1.0.1 (versionCode 3, toàn bộ) + IARC + Ads + Data safety (+ Advertising ID đã publish trước) → **Changes in review** (Managed publishing tắt: duyệt xong là lên).
