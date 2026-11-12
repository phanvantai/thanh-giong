# Story 009: Mở Âu Cơ và chương 4 cho người chơi — bản 1.1.0

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương (story thêm sau phát hành)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-13

## Context

Chủ dự án yêu cầu 11/11/2026: thêm story về Âu Cơ để phát hành cùng bản 1.1.0, gộp các thay đổi đang có.

Nội dung bản mở rộng 1.1 "Bọc trăm trứng" đã nằm trong `main` từ 04–05/11 nhưng **ẩn sau công tắc tính năng beta, mặc định tắt**
(`docs/10 §11`, `src/meta/tinh_nang_beta.gd`). Gồm: chương 4 Phong Châu (20 phòng, trùm Ngạc Ngư và Giao Long), Âu Cơ chơi được (Tiên Khí,
Lông Vũ, tuyệt chiêu Áo Lông Tiên, suy từ chương: chương 4 luôn là Âu Cơ), tranh t9–t12, 11 trang Thư Tịch, thành tựu tt26–tt28.
Cân bằng đã đạt `docs/10 §10` tiêu chí 3–5 (`bao-cao/2026-11-04-can-bang-c4-1.1.md`: thắng 32,0%, phòng chết trung vị 12).
Tiêu chí 7 (hình trên Pixel 3, AAB ≤ 150 MB) lúc đó còn NOT ASSESSED; story này kiểm 11/11 (mục Kiểm trên máy thật).

Story này là việc **mở** nội dung đó cho mọi người chơi, không viết lại. Bản 1.2 (chương 5, Thánh Gióng) **vẫn tắt**.

**Tên phiên bản:** **1.1.0** (mã build 4). Ban đầu gọi là 1.0.2; chủ dự án đổi thành 1.1.0 ngày 11/11 vì đây là bản cập nhật nội dung lớn. Khớp với tên bản mở rộng "1.1" trong tài liệu thiết kế.

**GDD**: `docs/10-ban-mo-rong-1-1.md` (nội dung 1.1), `docs/03 §8` (tóm tắt nội dung)
**ADR Governing Implementation**: N/A (minimal — no ADRs)
**Engine**: Godot 4.7.2 | **Risk**: MEDIUM (nội dung đã có test; rủi ro nằm ở công tắc, hồ sơ cũ và build store)

---

## Acceptance Criteria

**Mở nội dung 1.1**

- [x] Bản release bật sẵn "1.1": `project.godot` `llq/tinh_nang_beta="1.1"`; "1.2" vẫn tắt. Người chơi mới và người chơi 1.0.1 nâng cấp đều thấy thẻ chương 4 (khóa tới khi thắng chương 3 Thường, theo `Unlocks.chapter_unlocked`). *(11/11: `TinhNangBeta.da_phat_hanh()`; `test_du_an_phat_hanh_1_1`)*
- [x] Hồ sơ 1.0.1 nạp lên 1.1.0 không mất gì. Ai đã thắng chương 3 thì chương 4 mở ngay. *(Không đổi `save_version`, không đổi lược đồ hồ sơ; `test_ban_da_phat_hanh_luon_bat`: hồ sơ `chuong_thang [1,2,3]` → chương 4 "mo")*
- [x] Nhóm "Tính năng beta" ẩn không còn tắt được "1.1". Hồ sơ đã ghi `cai_dat.beta["1.1"] = false` (hoặc bool cũ) cũng không làm ẩn chương 4. *(Thứ tự mới: ép test → cờ lệnh → project.godot (bản đã phát hành) → hồ sơ; menu ẩn chỉ còn công tắc 1.2 — `TinhNangBeta.ban_menu()`; `test_cai_dat_khong_co_cong_tac_ban_da_phat_hanh`)*
- [x] Lời kết chương 3 dẫn sang chương 4: vi "Truyện còn tiếp ở chương 4: Phong Châu.", en "Continued in Chapter 4: Phong Châu." (`truyen.json`, `test_truyen.gd`, docs/03).
- [x] `tests/test_tinh_nang_beta.gd` cập nhật; `tests/run_tests.gd` **972 test, 0 lỗi**; `tools/phat_lai.gd` 3 bản ghi (m0b, m1, m2 — chỉ có c1) khớp băm 3/3 lần.
- [x] `kiem_du_lieu --release` ĐẠT: 0 lỗi, 0 cảnh báo (gồm `truyen.json` 19 mục, `chuoi.csv` 778 dòng, `mo-ta-store.md`).

**Gộp các thay đổi đang có**

- [x] Email hỗ trợ `hello@taiphanvan.dev` trong game, landing, tài liệu (commit 1b33ca3); landing deploy 11/11, site thật đã hiện email mới (trang chủ, support, privacy). **Còn CHỦ:** sửa email liên hệ ở App Store Connect và Play Console.
- [x] *(Chủ dự án duyệt cùng story 11/11)* Chọn chương: chạm vũ khí chưa mở mà **đã đủ điều kiện** thì dòng mô tả nói "vào Lò Đúc để mở", không lặp lại "thắng chương 1 để mở" Phát hiện khi chủ dự án chơi xong chương 1 mà không biết mở Nỏ Đồng ở đâu. *(`ChapterSelect.locked_weapon_hint`, khóa `ui.chon_chuong.vk_mo_duoc`; `test_lang.gd::test_chon_chuong_goi_y_mo_vu_khi`)*

**Kiểm trên máy thật và phát hành**

- [x] Pixel 3 (11/11, bản debug 1.1.0 cài sau khi gỡ bản Play 1.0.1 theo đồng ý của chủ dự án): 4 kịch bản chạm, ảnh ở `production/qa/evidence/story-009/`. `c4_au_co_phong1` 14/14 khớp (Tiên Khí, Áo Lông Tiên, Cánh Hạ); `c4_long_vu` 11/11 (Né! → Lông Vũ, +4 Tiên Khí); `c4_giao_long` 11/12, dòng 49 máu trùm 5534 so với 5544 trong README (lệch 10 = một đòn, chạy thời gian thực trên máy); `c4_tranh` **chạy KHÔNG có `--beta`** 18/18: thẻ IV "mo" từ Làng, t9 → t10 → hạ Giao Long → t11 → t12 → ket_2 → Làng. Đây là `docs/10 §10` tiêu chí 7.
- [~] AAB 1.1.0 ≤ 150 MB; hiệu năng chương 4 trên Pixel 3. *(11/11: AAB 1.1.0 có thẻ IV mới, ký upload key 153.059.849 byte = **146,0 MiB / 153,1 MB** (base nén 57,9 MiB, asset pack 87,0 MiB) — dưới trần nếu tính MiB, vượt 3,1 MB nếu tính MB thập phân; phần chênh so với 1.0 chủ yếu là tài nguyên 1.2 vẫn trong gói. Hiệu năng bản release đo, phòng 1 → 10 chương 4: SurfaceFlinger **p99 16,49 ms**, 60,5 fps, 0,32% khung rớt (ngân sách ≤ 20 ms: ĐẠT, bằng chương 1 ở story 007); PSS lúc đánh Giao Long **401.295 kB** (391,9 MiB / 401,3 MB) — sát trần 400 như chương 1 (391 MB ở story 007). `production/qa/evidence/story-009/hieu-nang-c4.txt`.)*
- [x] Phiên bản 1.1.0, mã build 4 (`export_presets.cfg` mọi preset "1.1.0"; Android Release `version/code` 4; iOS `application/version` 4; `project.godot` `config/version`).
- [x] Cửa hàng (11/11, chủ dự án duyệt chữ và cho nộp, qua Shipdeck): **Google Play** — AAB 1.1.0 (versionCode 4) lên production (completed, chờ Google duyệt), ghi chú phát hành vi + en, mô tả dài vi + en-US mới, email liên hệ `hello@taiphanvan.dev`. **App Store** — tạo phiên bản 1.1.0, IPA 1.1.0 (4) tải lên không lỗi, What's New / mô tả / chữ quảng bá vi + en-US, email liên hệ App Review, ghi chú xét duyệt có mục "HOW TO REACH CHAPTER 4" (bài học từ lần từ chối 2.1(b) của 1.0.1). Landing có chương 4, đã deploy. Ảnh store chưa thêm Âu Cơ (giữ 8 ảnh cũ). **Đã nộp 11/11:** App Store 1.1.0 (build 4) WAITING_FOR_REVIEW, phát hành tự động khi duyệt xong (AFTER_APPROVAL); Play production 1.1.0 (4) completed, chờ Google duyệt.

*Bỏ theo chủ dự án 11/11: mua thử Play bằng license tester, template iOS simulator arm64 ("tập trung vào nội dung").*

---

- [x] *(Thêm 11/11, chủ dự án duyệt: "vẽ thẻ chương IV riêng")* Thẻ chương IV có hình riêng thay cho hình thẻ III (cây Mộc Tinh) nhuộm chàm: Giao Long thật (ghép từ `trum/giao_long.png`, như thẻ I dùng Ngư Tinh thật) há miệng trồi khỏi bến sông dưới hai dải đồi bát úp trung du, mặt trống, lau. Tờ riêng `assets/ui/man/chon_chuong_them.png` (640 × 1920, 2 ô mở / khóa) vì thêm cột vào `chon_chuong.png` sẽ vượt trần 2048 px (`test_hinh_man`). Ba thẻ cũ giữ nguyên từng pixel (`_giu_the_cu`; chạy lại bộ sinh sẽ cho Ngư Tinh thẻ I nhỏ hơn bản đã phát hành). Màn Chọn chương giờ chọn hình theo **số chương**, không theo vị trí thẻ (trước đây khi chỉ bật 1.2, thẻ V sẽ lấy nhầm ô thứ 4). Ảnh Pixel 3: `production/qa/evidence/story-009/the-iv/` (mở, khóa, thẻ bên). `test_mo_khoa_c4`, `test_mo_khoa_c5`, `test_hinh_man`; toàn bộ 972 test 0 lỗi.

## Implementation Notes

- Cách mở: `docs/10 §11` ghi hai đường: đặt `tinh_nang_beta` trong `project.godot`, hoặc xóa khóa `"beta"` khỏi dữ liệu. Nên dùng `project.godot` = `"1.1"`: một dòng, dễ lùi lại, không đụng `chuong.json` / `thu_tich.json` / `thanh_tuu.json` / `truyen.json`, và "1.2" vẫn nằm sau công tắc.
- Thứ tự quyết định của `TinhNangBeta.bat()` hiện tại: hồ sơ (`cai_dat.beta`) **thắng** `project.godot`. Phải có thứ tự ưu tiên mới cho bản release (vd bản đã phát hành coi như luôn bật, hoặc bỏ "1.1" khỏi `TinhNangBeta.BAN` ở menu ẩn), nếu không thì người từng tắt "1.1" bằng menu ẩn sẽ không thấy chương 4.
- Thử thách ngày không có chương 4 (`docs/10 §4 #3`); kiểm lại là các ngày cũ vẫn cho ra cùng chương và cùng seed.
- Tài khoản AdMob: chủ dự án cần bấm tay GDPR message và chặn danh mục nhạy cảm (việc còn treo từ story 008).
- Nhánh hotfix 1.0.0 rẽ từ `3d484b7` không còn cần nếu 1.1.0 đi từ `main`.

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
- `src/monetization/kiem_tien.gd`, `laclongquan-landing/*`, `production/release/` (What's New, checklist 1.1.0)

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `tests/run_tests.gd` 0 lỗi; ảnh Pixel 3 chương 4 / Âu Cơ trong `production/qa/evidence/story-009/`; trang store 1.1.0 sau khi lên.

**Status**: [x] 1.1.0 đã lên cả hai store (kiểm 13/11): `production/qa/evidence/story-009/store/app-store-lookup.json` (App Store, phát hành 2026-11-11T23:29:08Z), `production/qa/evidence/story-009/store/google-play.txt` (trang Play có ghi chú "Bọc trăm trứng"). Bằng chứng trang store ở dạng chữ, không phải ảnh chụp.

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-008-phat-hanh.md` (1.0.1 đã lên), nội dung 1.1 trong `main` (`docs/10`)
- Unlocks: None

---

## Completion Notes

**Completed**: 2026-11-13 · **Verdict**: COMPLETE WITH NOTES · **Đóng theo**: job Shipdeck "Đóng story 009 khi 1.1.0 lên cả App Store và Google Play" (1.1.0 đã lên cả hai store)

| Tiêu chí | Bằng chứng | Trạng thái |
|---|---|---|
| AC1 bản release bật sẵn "1.1", "1.2" vẫn tắt | `project.godot` `llq/tinh_nang_beta="1.1"`; `test_du_an_phat_hanh_1_1` | COVERED |
| AC2 hồ sơ 1.0.1 nạp lên 1.1.0 không mất gì | `test_ban_da_phat_hanh_luon_bat` | COVERED |
| AC3 menu beta ẩn không tắt được "1.1" | `test_cai_dat_khong_co_cong_tac_ban_da_phat_hanh` | COVERED |
| AC4 lời kết chương 3 dẫn sang chương 4 | `truyen.json`, `test_truyen.gd` | COVERED |
| AC5 test và phát lại | `tests/run_tests.gd` 972 test 0 lỗi; `tools/phat_lai.gd` khớp băm 3/3 | COVERED |
| AC6 `kiem_du_lieu --release` | ĐẠT, 0 lỗi, 0 cảnh báo (11/11) | COVERED |
| AC7 email hỗ trợ `hello@taiphanvan.dev` | commit 1b33ca3; landing đã deploy; email liên hệ trên hai store đã sửa khi nộp 11/11 | COVERED |
| AC8 gợi ý "vào Lò Đúc để mở" ở Chọn chương | `test_lang.gd::test_chon_chuong_goi_y_mo_vu_khi` | COVERED |
| AC9 Pixel 3: 4 kịch bản chương 4 / Âu Cơ | `production/qa/evidence/story-009/` (`c4_au_co_phong1`, `c4_long_vu`, `c4_giao_long`, `c4_tranh`) | COVERED |
| AC10 AAB ≤ 150 MB; hiệu năng chương 4 | `production/qa/evidence/story-009/hieu-nang-c4.txt` (p99 16,49 ms, PSS 401.295 kB) | PARTIAL: AAB 146,0 MiB = 153,1 MB, vượt 3,1 MB nếu tính MB thập phân (tài nguyên 1.2 còn trong gói); PSS sát trần 400 |
| AC11 phiên bản 1.1.0, mã build 4 | `export_presets.cfg`, `project.godot` | COVERED |
| AC12 có mặt trên hai store | App Store 1.1.0 phát hành 2026-11-11T23:29:08Z (12/11 06:29 giờ Việt Nam): `production/qa/evidence/story-009/store/app-store-lookup.json`; Google Play 1.1.0: `production/qa/evidence/story-009/store/google-play.txt` | COVERED |
| AC13 thẻ chương IV có hình riêng | `production/qa/evidence/story-009/the-iv/`; `test_mo_khoa_c4`, `test_hinh_man` | COVERED |

**Ghi chú:**

- Bằng chứng trang store là chữ (kết quả lookup của Apple, đoạn trích trang Play công khai kiểm 13/11 02:15), không có ảnh chụp trang store.
- Ảnh store chưa thêm Âu Cơ (giữ 8 ảnh cũ).
- Còn treo cho chủ dự án (từ story 008): AdMob GDPR message và chặn danh mục nhạy cảm.
- Bỏ theo chủ dự án 11/11: mua thử Play bằng license tester, template iOS simulator arm64.
