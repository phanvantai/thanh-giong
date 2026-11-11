# Story 008: Phát hành Android + iOS (M6)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-11

## Trạng thái 11/11/2026 — đóng story

**1.0.1 đã lên cả hai store.** App Store: 1.0.1 phát hành 06/11 (iTunes lookup app 6828667077, 11/11). Google Play: chủ dự án xác nhận 11/11 là đã lên. Chủ dự án yêu cầu đóng story 11/11. Hai mục còn mở chuyển sang story 009 (bản 1.0.2): mua thử Play bằng license tester, và template simulator arm64 (không chặn).

## Trạng thái 05/11/2026

**1.0.1 đã nộp duyệt cả hai store** (iOS 1.0.1 (3) + 3 IAP: Waiting for Review; Play production 1.0.1 versionCode 3 + IARC / Ads / Data safety: in review). Mã AdMob thật, StoreKit qua IOSInAppPurchase, chính sách quyền riêng tư 1.0.1 đã đăng. Story đóng khi: (1) hai store duyệt xong và 1.0.1 lên; (2) mua thử Play bằng license tester từ track nội bộ; (3) kiểm template simulator arm64 (hoặc chủ dự án bỏ mục này).

## Trạng thái 04/11/2026

**1.0.0 đang bán trên cả hai store** (App Store từ 02/11, app 6828667077; Google Play production, versionCode 2), không quảng cáo, không mua hàng (Stub, quyết định chủ dự án 30/10). Story còn mở vì phần AdMob + mua trong app thuộc 1.0.1:

- Code đã gộp vào `main` (04/11), phiên bản 1.0.1, mã build 3; còn dùng mã quảng cáo thử trong `assets/data/kiem_tien.json`. Tài khoản AdMob có thể bị vô hiệu khoảng cuối 11/2026.
- App Store Connect đã có phiên bản 1.0.1 với tên, phụ đề, từ khóa, mô tả mới; còn thiếu build, What's New vi + en, và phải sửa ghi chú App Review (đang ghi không có quảng cáo, không mua hàng).

---

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 7 (phát hành)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*Từ brief (MVP 7, Build order 5), `docs/08 §1` (M5–M6), `§4` (checklist store), `§6` (câu hỏi mở):*

- [x] Biểu tượng 512 px (Play) và 1024 px (App Store) + biểu tượng thích ứng; ≥ 4 ảnh store vi + en; feature graphic 1024 × 500.
- [x] Mô tả ngắn (≤ 80 ký tự) và dài, vi + en, không nhắc tên game khác (kể cả "Archero"), đã khóa lời sau đối chiếu truyền thuyết; chính sách quyền riêng tư có URL công khai và email hỗ trợ.
- [x] Phân loại nội dung IARC / App Store ≈ 12+; Google Play khai đối tượng 13+; Data Safety và App Privacy + privacy manifest khai đúng.
- [x] Android: `package/unique_name` thật (`studio.boolery.laclongquan`), keystore phát hành cất ngoài repo có sao lưu, AAB 64-bit, target API theo yêu cầu hiện hành, Play App Signing; lên track thử nghiệm nội bộ.
- [x] Plugin AdMob + UMP: quảng cáo thử (ad unit test) trả thưởng chạy trên Android và iOS; `max_ad_content_rating = PG`. *(05/11: Pixel 3 trên `main` — `production/qa/evidence/story-008/sau-gop-1.1-1.2/quang-cao/`; iPhone 15 bản `ios_thu` tải được quảng cáo thưởng thử)*
- [ ] Mua trong app `llq_an_thuy_phu`, `llq_ngoc_120`, `llq_ngoc_650`: mua sandbox và khôi phục giao dịch chạy trên cả hai nền tảng. *(iOS xong 05/11: 3 gói sandbox, chống cấp trùng, khôi phục — `production/qa/evidence/story-008/ios-storekit/`. Android: sản phẩm Play đã ACTIVE, còn mua thử license tester từ track nội bộ → **chuyển story 009**)*
- [ ] Build iOS (Xcode) + template simulator arm64; TestFlight; nộp duyệt. *(1.0.0 và 1.0.1 (3) đã build, TestFlight, nộp duyệt; template simulator arm64 chưa kiểm lại → **chuyển story 009**, không chặn.)*
- [x] Game có mặt trên Google Play và App Store.

---

## Implementation Notes

- Nhiều việc cần chủ dự án (`docs/08 §6`): tài khoản Apple Developer, AdMob, Play Console, hồ sơ thuế, quyết định NĐ 147/2024 và cờ `iap_tat_o_vn`, keystore. Agent soạn nội dung và lệnh, chủ dự án đăng ký và giữ file.
- `docs/08 §1` M6: nếu plugin trục trặc, phát hành 1.0 với Stub (không quảng cáo, Cửa hàng "Sắp có") và gắn plugin ở 1.0.1. Đó là đổi phạm vi: phải hỏi chủ dự án, không tự quyết.
- iOS: `docs/08 §1` M6 cần "template simulator arm64" tự build. Kiểm tra template chính thức 4.7.2 có chạy trên simulator iOS đang cài không trước khi tự build.
- Từ story 004 (28/10): quảng cáo / mua hàng giả lập (`src/monetization/stub_ads.gd`, `stub_store.gd`) bật ở mọi bản debug, kể cả APK Pixel 3 — bản release phải dùng plugin thật và **không** còn đường giả lập; link chính sách quyền riêng tư trong Cửa hàng đang "sắp có"; trang Thư Tịch văn hóa Lạc Long Quân chỉ mở khi có trình xem tranh truyện ghi `tranh_da_xem`.
- Từ story 005 (28/10, luồng R): công cụ kiểm phát hành `kiem_du_lieu.gd --release` (07 §9.1: lỗi nếu còn `chua_doi_chieu`, chuỗi cấm store) chưa có trong repo — phải viết trước khi nộp; tên tiếng Anh quái chương 2 / Cáo Ba Đuôi mới ở `thu_tich.json`, chưa có khóa `quai.<id>.ten` trong `chuoi.csv`; cân nhắc đổi "Crescent Axe" → "Slant Axe"; xem lại trang Bách khoa "Hồ Tây" bản sống trước M4.

---

## Out of Scope

- Nội dung game và hiệu năng: story 001–007.
- Bản 1.1 trở đi (Âu Cơ, chương 4, Tháp Trống Đồng).

---

## Files

- `export_presets.cfg`, `features.cfg`, `addons/` (plugin), `src/monetization/`
- `docs/BUILD.md`, tài liệu store và chính sách quyền riêng tư (mới)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: báo cáo trong `bao-cao/` cho từng mục: quảng cáo thử, mua sandbox, TestFlight, track nội bộ Play; ảnh chụp trang store khi đã lên.

**Status**: [x] Đủ để đóng (11/11): `production/qa/evidence/story-008/` (Pixel 3 release + quảng cáo thử sau gộp, mua sandbox iOS). Mua thử Play (license tester) chuyển story 009; trang store 1.0.1 đã lên (App Store 06/11, Play chủ dự án xác nhận 11/11).

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-007-hoan-thien.md`
- Unlocks: `production/epics/lac-long-quan-tru-yeu/story-009-au-co-ban-1-0-2.md`

---

## Completion Notes

**Completed**: 2026-11-11 · **Verdict**: COMPLETE WITH NOTES · **Đóng theo**: yêu cầu chủ dự án 11/11 (1.0.1 đã lên cả hai store)

| Tiêu chí | Bằng chứng | Trạng thái |
|---|---|---|
| AC1 biểu tượng, ảnh store, feature graphic | `production/release/`, trang store đang chạy | COVERED |
| AC2 mô tả vi + en, chính sách quyền riêng tư | `laclongquan.taiphanvan.dev/privacy.html`, `kiem_du_lieu --release` | COVERED |
| AC3 phân loại, Data Safety, App Privacy | Play IARC / Data safety, ASC App Privacy (05/11) | COVERED |
| AC4 Android phát hành | AAB 1.0.1 build 3 trên Play production | COVERED |
| AC5 AdMob + UMP | `production/qa/evidence/story-008/sau-gop-1.1-1.2/quang-cao/`, iPhone 15 | COVERED |
| AC6 mua trong app hai nền tảng | iOS sandbox: `production/qa/evidence/story-008/ios-storekit/` | PARTIAL: Android license tester → story 009 |
| AC7 iOS build, TestFlight, nộp duyệt | 1.0.0 và 1.0.1 (3) đã duyệt, đang bán | PARTIAL: template simulator arm64 → story 009 (không chặn) |
| AC8 có mặt trên hai store | App Store 1.0.1 (06/11), Google Play 1.0.1 | COVERED |
