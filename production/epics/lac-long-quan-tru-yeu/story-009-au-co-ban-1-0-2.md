# Story 009: Mở Âu Cơ và chương 4 cho người chơi — bản 1.0.2

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương (story thêm sau phát hành)
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-11

## Context

Chủ dự án yêu cầu 11/11/2026: thêm story về Âu Cơ để phát hành cùng bản 1.0.2, gộp các thay đổi đang có.

Nội dung bản mở rộng 1.1 "Bọc trăm trứng" đã nằm trong `main` từ 04–05/11 nhưng **ẩn sau công tắc tính năng beta, mặc định tắt**
(`docs/10 §11`, `src/meta/tinh_nang_beta.gd`). Gồm: chương 4 Phong Châu (20 phòng, trùm Ngạc Ngư và Giao Long), Âu Cơ chơi được (Tiên Khí,
Lông Vũ, tuyệt chiêu Áo Lông Tiên, suy từ chương: chương 4 luôn là Âu Cơ), tranh t9–t12, 11 trang Thư Tịch, thành tựu tt26–tt28.
Cân bằng đã đạt `docs/10 §10` tiêu chí 3–5 (`bao-cao/2026-11-04-can-bang-c4-1.1.md`: thắng 32,0%, phòng chết trung vị 12).
Tiêu chí 7 (hình trên Pixel 3, AAB ≤ 150 MB) còn **NOT ASSESSED**.

Story này là việc **mở** nội dung đó cho mọi người chơi, không viết lại. Bản 1.2 (chương 5, Thánh Gióng) **vẫn tắt**.

**Tên phiên bản:** chủ dự án gọi bản này là **1.0.2** (mã build 4). Tài liệu thiết kế gọi bản mở rộng là "1.1". Hai tên chỉ cùng một nội dung.

**GDD**: `docs/10-ban-mo-rong-1-1.md` (nội dung 1.1), `docs/03 §8` (tóm tắt nội dung)
**ADR Governing Implementation**: N/A (minimal — no ADRs)
**Engine**: Godot 4.7.2 | **Risk**: MEDIUM (nội dung đã có test; rủi ro nằm ở công tắc, hồ sơ cũ và build store)

---

## Acceptance Criteria

**Mở nội dung 1.1**

- [ ] Bản release bật sẵn "1.1": `project.godot` `llq/tinh_nang_beta="1.1"`; "1.2" vẫn tắt. Người chơi mới và người chơi 1.0.1 nâng cấp đều thấy thẻ chương 4 (khóa tới khi thắng chương 3 Thường, theo `Unlocks.chapter_unlocked`).
- [ ] Hồ sơ 1.0.1 nạp lên 1.0.2 không mất gì (sò, ngọc, Mặt Trống, vũ khí, chương đã thắng, trang phục, mua hàng). Ai đã thắng chương 3 thì chương 4 mở ngay.
- [ ] Nhóm "Tính năng beta" ẩn (7 lần chạm "Phiên bản") không còn tắt được "1.1" ở bản release. Hồ sơ đã ghi `cai_dat.beta["1.1"] = false` từ trước cũng không làm ẩn chương 4.
- [ ] Lời kết chương 3 ("Còn tiếp: Bọc trăm trứng", `truyen.json`) dẫn được sang chương 4 khi 1.1 bật: không còn hứa "còn tiếp" cho nội dung đã có.
- [ ] `tests/test_tinh_nang_beta.gd` cập nhật theo mặc định mới; `tests/run_tests.gd` 0 lỗi; các bản ghi `tests/phat_lai/*` c1–c3 phát lại khớp băm.
- [ ] `kiem_du_lieu --release` đạt với dữ liệu 1.1: không thiếu khóa dịch vi / en, không còn `chua_doi_chieu`, không từ cấm (`docs/10 §10` #6).

**Gộp các thay đổi đang có**

- [ ] Email hỗ trợ `hello@taiphanvan.dev` (thay `taipv.swe@gmail.com`) trong game (`KiemTien.SUPPORT_EMAIL`), landing, tài liệu. Landing deploy lại; App Store Connect và Play Console sửa email liên hệ.
- [ ] *(Đề xuất 11/11, chủ dự án duyệt hoặc bỏ)* Chọn chương: chạm vũ khí chưa mở mà **đã đủ điều kiện** thì dòng mô tả nói "vào Lò Đúc để mở", không lặp lại "thắng chương 1 để mở" (`src/ui/chapter_select.gd:352`). Phát hiện khi chủ dự án chơi xong chương 1 mà không biết mở Nỏ Đồng ở đâu.

**Kiểm trên máy thật và phát hành**

- [ ] Pixel 3, bản release 1.0.2: chơi chương 4 bằng Âu Cơ (phòng 1, Lông Vũ, Áo Lông Tiên, Ngạc Ngư, Giao Long, tranh t9–t12). Ảnh lưu ở `production/qa/evidence/story-009/`. Đây là `docs/10 §10` tiêu chí 7.
- [ ] AAB 1.0.2 ≤ 150 MB; hiệu năng chương 4 trên Pixel 3 trong ngân sách story 007 (p99 khung hình, PSS ≤ 400 MB).
- [ ] Mua thử Google Play bằng license tester từ track nội bộ (chuyển từ story 008 AC6).
- [ ] Phiên bản 1.0.2, mã build 4 (`export_presets.cfg`: Android `version/code` 3 → 4, iOS `application/version` 3 → 4, `version/name` / `short_version` "1.0.2").
- [ ] Cửa hàng: What's New vi + en giới thiệu chương 4 và Âu Cơ; cân nhắc thêm 1–2 ảnh store có Âu Cơ; landing nhắc chương 4. Nộp duyệt cả hai store (**chỉ khi chủ dự án cho phép nộp**).
- [ ] *(Không chặn, chuyển từ story 008 AC7)* Template iOS simulator arm64: kiểm lại, hoặc chủ dự án bỏ mục này.

---

## Implementation Notes

- Cách mở: `docs/10 §11` ghi hai đường: đặt `tinh_nang_beta` trong `project.godot`, hoặc xóa khóa `"beta"` khỏi dữ liệu. Nên dùng `project.godot` = `"1.1"`: một dòng, dễ lùi lại, không đụng `chuong.json` / `thu_tich.json` / `thanh_tuu.json` / `truyen.json`, và "1.2" vẫn nằm sau công tắc.
- Thứ tự quyết định của `TinhNangBeta.bat()` hiện tại: hồ sơ (`cai_dat.beta`) **thắng** `project.godot`. Phải có thứ tự ưu tiên mới cho bản release (vd bản đã phát hành coi như luôn bật, hoặc bỏ "1.1" khỏi `TinhNangBeta.BAN` ở menu ẩn), nếu không thì người từng tắt "1.1" bằng menu ẩn sẽ không thấy chương 4.
- Thử thách ngày không có chương 4 (`docs/10 §4 #3`); kiểm lại là các ngày cũ vẫn cho ra cùng chương và cùng seed.
- Tài khoản AdMob: chủ dự án cần bấm tay GDPR message và chặn danh mục nhạy cảm (việc còn treo từ story 008).
- Nhánh hotfix 1.0.0 rẽ từ `3d484b7` không còn cần nếu 1.0.2 đi từ `main`.

---

## Out of Scope

- Bản 1.2 (chương 5 Vũ Ninh, Thánh Gióng): vẫn tắt.
- Viết lại hoặc cân bằng lại chương 4 / Âu Cơ: đã đạt `docs/10 §10` tiêu chí 3–5. Chỉ sửa nếu kiểm trên Pixel 3 thấy lỗi.
- Tháp Trống Đồng, chương mới, trang phục riêng cho Âu Cơ.

---

## Files

- `project.godot` (`llq/tinh_nang_beta`), `src/meta/tinh_nang_beta.gd`, `src/ui/settings.gd` (nhóm beta ẩn), `tests/test_tinh_nang_beta.gd`
- `assets/data/truyen.json` (lời kết chương 3), `src/ui/chapter_select.gd` (gợi ý mở vũ khí)
- `export_presets.cfg` (phiên bản, mã build)
- `src/monetization/kiem_tien.gd`, `laclongquan-landing/*`, `production/release/` (What's New, checklist 1.0.2)

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `tests/run_tests.gd` 0 lỗi; ảnh Pixel 3 chương 4 / Âu Cơ trong `production/qa/evidence/story-009/`; mua thử Play license tester; trang store 1.0.2 sau khi lên.

**Status**: [ ] Chưa bắt đầu

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-008-phat-hanh.md` (1.0.1 đã lên), nội dung 1.1 trong `main` (`docs/10`)
- Unlocks: None
