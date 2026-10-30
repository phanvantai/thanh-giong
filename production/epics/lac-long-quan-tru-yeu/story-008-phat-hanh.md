# Story 008: Phát hành Android + iOS (M6)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: In Progress
> **Layer**: Presentation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-30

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

- [ ] Biểu tượng 512 px (Play) và 1024 px (App Store) + biểu tượng thích ứng; ≥ 4 ảnh store vi + en; feature graphic 1024 × 500.
- [ ] Mô tả ngắn (≤ 80 ký tự) và dài, vi + en, không nhắc tên game khác (kể cả "Archero"), đã khóa lời sau đối chiếu truyền thuyết; chính sách quyền riêng tư có URL công khai và email hỗ trợ.
- [ ] Phân loại nội dung IARC / App Store ≈ 12+; Google Play khai đối tượng 13+; Data Safety và App Privacy + privacy manifest khai đúng.
- [ ] Android: `package/unique_name` thật (hiện `com.example.laclongquan`), keystore phát hành cất ngoài repo có sao lưu, AAB 64-bit, target API theo yêu cầu hiện hành, Play App Signing; lên track thử nghiệm nội bộ.
- [ ] Plugin AdMob + UMP: quảng cáo thử (ad unit test) trả thưởng chạy trên Android và iOS; `max_ad_content_rating = PG`.
- [ ] Mua trong app `llq_an_thuy_phu`, `llq_ngoc_120`, `llq_ngoc_650`: mua sandbox và khôi phục giao dịch chạy trên cả hai nền tảng.
- [ ] Build iOS (Xcode) + template simulator arm64; TestFlight; nộp duyệt.
- [ ] Game có mặt trên Google Play và App Store.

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

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-007-hoan-thien.md`
- Unlocks: None
