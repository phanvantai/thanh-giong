# Story 009: Mở Âu Cơ và chương 4 cho người chơi — bản 1.0.2

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương (story thêm sau phát hành)
> **Status**: In Progress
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

- [x] Bản release bật sẵn "1.1": `project.godot` `llq/tinh_nang_beta="1.1"`; "1.2" vẫn tắt. Người chơi mới và người chơi 1.0.1 nâng cấp đều thấy thẻ chương 4 (khóa tới khi thắng chương 3 Thường, theo `Unlocks.chapter_unlocked`). *(11/11: `TinhNangBeta.da_phat_hanh()`; `test_du_an_phat_hanh_1_1`)*
- [x] Hồ sơ 1.0.1 nạp lên 1.0.2 không mất gì. Ai đã thắng chương 3 thì chương 4 mở ngay. *(Không đổi `save_version`, không đổi lược đồ hồ sơ; `test_ban_da_phat_hanh_luon_bat`: hồ sơ `chuong_thang [1,2,3]` → chương 4 "mo")*
- [x] Nhóm "Tính năng beta" ẩn không còn tắt được "1.1". Hồ sơ đã ghi `cai_dat.beta["1.1"] = false` (hoặc bool cũ) cũng không làm ẩn chương 4. *(Thứ tự mới: ép test → cờ lệnh → project.godot (bản đã phát hành) → hồ sơ; menu ẩn chỉ còn công tắc 1.2 — `TinhNangBeta.ban_menu()`; `test_cai_dat_khong_co_cong_tac_ban_da_phat_hanh`)*
- [x] Lời kết chương 3 dẫn sang chương 4: vi "Truyện còn tiếp ở chương 4: Phong Châu.", en "Continued in Chapter 4: Phong Châu." (`truyen.json`, `test_truyen.gd`, docs/03).
- [x] `tests/test_tinh_nang_beta.gd` cập nhật; `tests/run_tests.gd` **972 test, 0 lỗi**; `tools/phat_lai.gd` 3 bản ghi (m0b, m1, m2 — chỉ có c1) khớp băm 3/3 lần.
- [x] `kiem_du_lieu --release` ĐẠT: 0 lỗi, 0 cảnh báo (gồm `truyen.json` 19 mục, `chuoi.csv` 778 dòng, `mo-ta-store.md`).

**Gộp các thay đổi đang có**

- [x] Email hỗ trợ `hello@taiphanvan.dev` trong game, landing, tài liệu (commit 1b33ca3); landing deploy 11/11, site thật đã hiện email mới (trang chủ, support, privacy). **Còn CHỦ:** sửa email liên hệ ở App Store Connect và Play Console.
- [x] *(Chủ dự án duyệt cùng story 11/11)* Chọn chương: chạm vũ khí chưa mở mà **đã đủ điều kiện** thì dòng mô tả nói "vào Lò Đúc để mở", không lặp lại "thắng chương 1 để mở" Phát hiện khi chủ dự án chơi xong chương 1 mà không biết mở Nỏ Đồng ở đâu. *(`ChapterSelect.locked_weapon_hint`, khóa `ui.chon_chuong.vk_mo_duoc`; `test_lang.gd::test_chon_chuong_goi_y_mo_vu_khi`)*

**Kiểm trên máy thật và phát hành**

- [ ] Pixel 3, bản release 1.0.2: chơi chương 4 bằng Âu Cơ (phòng 1, Lông Vũ, Áo Lông Tiên, Ngạc Ngư, Giao Long, tranh t9–t12). Ảnh lưu ở `production/qa/evidence/story-009/`. Đây là `docs/10 §10` tiêu chí 7. *(11/11: **NOT ASSESSED** — `adb devices` trống, Pixel 3 chưa cắm)*
- [~] AAB 1.0.2 ≤ 150 MB; hiệu năng chương 4 trên Pixel 3 trong ngân sách story 007. *(11/11: AAB ký upload key 152.497.811 byte = **145,4 MiB / 152,5 MB** — dưới trần nếu tính MiB, vượt 2,5 MB nếu tính MB thập phân. Gói base nén 57,9 MiB, asset pack install-time 87,0 MiB, xa giới hạn base 200 MB của Play. Phần lớn chênh so với 1.0 (131,5) là tài nguyên chương 5 / Thánh Gióng (1.2) vẫn nằm trong gói dù đang tắt. Hiệu năng Pixel 3: NOT ASSESSED.)*
- [x] Phiên bản 1.0.2, mã build 4 (`export_presets.cfg` mọi preset "1.0.2"; Android Release `version/code` 4; iOS `application/version` 4; `project.godot` `config/version`).
- [~] Cửa hàng: What's New vi (446 ký tự) + en (490) và mô tả dài 1.0.2 trong `production/release/mo-ta-store.md` (chờ chủ duyệt chữ); landing có mục chương 4 + số mới (4 chương, 12 tranh, 41 trang), đã deploy. Ảnh store có Âu Cơ: cần Pixel 3. Nộp duyệt: **chỉ khi chủ dự án cho phép**.

*Bỏ theo chủ dự án 11/11: mua thử Play bằng license tester, template iOS simulator arm64 ("tập trung vào nội dung").*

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
**Required evidence**: `tests/run_tests.gd` 0 lỗi; ảnh Pixel 3 chương 4 / Âu Cơ trong `production/qa/evidence/story-009/`; trang store 1.0.2 sau khi lên.

**Status**: [~] Test + dữ liệu xong (11/11); thiếu ảnh Pixel 3 chương 4 (máy chưa cắm) và trang store 1.0.2

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-008-phat-hanh.md` (1.0.1 đã lên), nội dung 1.1 trong `main` (`docs/10`)
- Unlocks: None
