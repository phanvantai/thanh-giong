# Story 004: Meta: Làng, Mặt Trống Đồng, Lò Đúc, Thư Tịch

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-28

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 4 (meta)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*Từ brief (MVP 4), `docs/08 §1` (nội dung và tiêu chí M2), `docs/04 §3–5`, `docs/05`:*

- [x] Làng và màn chọn chương mở được từ lần mở app đầu; luồng Làng → chọn chương → lượt → kết quả → Làng chạy trọn trên Pixel 3.
- [x] Mặt Trống Đồng 28 ô: khắc được bằng vỏ sò, hiệu ứng ô áp vào lượt sau; kịch bản `mat_trong` đạt; 34 kiểm tra đỏ của `test_hinh_man` về 0 (Mặt Trống thiếu `dai_px`, `thu_tich.png` thiếu các dải `dai_*`).
- [x] Lò Đúc: nâng Lao Đồng, mở Nỏ Đồng.
- [x] Màn kết quả và hồi sinh (Stub) chạy; kịch bản `cua_hang_stub` đạt.
- [x] Hồ sơ (vỏ sò, Mặt Trống, vũ khí) lưu và tải lại đúng sau khi đóng app; hồ sơ hỏng khôi phục từ bản `.bak`.
- [x] Phòng 0 hướng dẫn chỉ hiện lần đầu, mở dần tính năng; kịch bản `huong_dan` đạt.
- [x] Thư Tịch có khung và trang chương 1.
- [x] Có nhạc `nh_lang`, `st_thang`, `st_thua`.
- [x] Ảnh chụp từng màn trên Pixel 3, chữ không bị cắt, giữ lại làm bằng chứng.

---

## Implementation Notes

- 27/10: chưa có màn meta nào. `scenes/` chỉ có `main.tscn`, `run.tscn`; `src/ui/` chỉ có UI trong trận; `src/meta/` mới có `profile.gd`, `save_io.gd`. Tranh vẽ sẵn ở `assets/ui/man/`.
- Luồng màn hình và bố cục: `docs/05`; tiền tệ và Mặt Trống: `docs/04`.
- Story lớn: tách khi bắt đầu `/dev-story` (Làng + chọn chương trước, rồi Mặt Trống, rồi Lò Đúc).

---

## Out of Scope

- Story 007: thành tựu, thử thách ngày, Luyện trùm, trang phục, rương ngày, Cửa hàng thật, tiếng Anh.
- Story 008: quảng cáo và mua hàng thật (ở đây chỉ Stub).

---

## Files

- `scenes/village.tscn`, `scenes/chapter_select.tscn` (mới), `src/ui/village.gd`, `src/ui/drum_tree.gd`, `src/ui/forge.gd`, `src/ui/codex.gd` (mới)
- `src/meta/profile.gd`, `src/meta/save_io.gd`, `src/main.gd`
- `tests/kich_ban/huong_dan.txt`, `mat_trong.txt`, `cua_hang_stub.txt`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: ảnh chụp mỗi màn đã làm, giữ trong `production/qa/evidence/` (chụp trên Pixel 3 bằng `tools/pixel3.sh`).

**Status**: [x] Ảnh Pixel 3 01–48 trong `production/qa/evidence/story-004-meta-lang-mat-trong/`; 550 test 0 lỗi; 25 kịch bản đạt

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-002-chuong-1-tron.md`
- Unlocks: `story-005-chuong-2.md`

---

## Completion Notes

**Completed**: 2026-10-28 · **Verdict**: COMPLETE WITH NOTES · **Reviewed by**: self, no independent review (solo)

| Tiêu chí | Bằng chứng | Trạng thái |
|---|---|---|
| AC1 Làng, chọn chương, vòng Làng → lượt → Kết quả → Làng | `lang_luot.txt`; ảnh 01–10 | COVERED |
| AC2 Mặt Trống 28 ô, `mat_trong`, `test_hinh_man` 0 | `tests/test_mat_trong.gd`, `mat_trong.txt`; ảnh 11–13, 17 | COVERED |
| AC3 Lò Đúc | `tests/test_mat_trong.gd` (vũ khí), `mat_trong.txt`; ảnh 14–16 | COVERED |
| AC4 Kết quả, Hồi sinh (Stub), `cua_hang_stub` | `tests/test_cua_hang.gd`, `cua_hang_stub.txt`; ảnh 26–32 | COVERED |
| AC5 hồ sơ lưu / tải / `.bak` | `tests/test_luu.gd` (10 test) | COVERED |
| AC6 phòng 0 hướng dẫn, mở dần, `huong_dan` | `tests/test_huong_dan.gd`, `huong_dan.txt`, `test_lang.gd::test_lang_mui_ten_buoc_6_chi_mat_trong_sau_luot_dau`; ảnh 40–48 | COVERED |
| AC7 Thư Tịch | `tests/test_thu_tich.gd`, `thu_tich.txt`; ảnh 20–25 | COVERED |
| AC8 nhạc | `tests/test_am_thanh.gd`, `cay_am_thanh.gd`; dòng `AM nh_lang` / `st_thang` / `st_thua` | COVERED |
| AC9 ảnh từng màn trên Pixel 3 | 01–48, đã xem: không cắt chữ | COVERED |

**Lỗi thật tìm được trong story:** hồ sơ chính hỏng bị xoay đè lên `.bak` tốt; không ai ghi `chuong_thang` nên Nỏ Đồng không mở được; hồi sinh bằng quảng cáo nộp thẳng "ad" không qua quảng cáo; `--ho-so` đè hồ sơ kiểm thử chung và nạp bản dịch sai ngôn ngữ; test_hinh_man đọc khóa vòng "1.0".

**Ghi chú (advisory):** bước 1 hướng dẫn (tranh `t1_len_bo` + Bỏ qua) chưa có vì chưa có trình xem tranh truyện → story 007; Luyện trùm, Thành tựu, Trang phục, Thử thách, Rương, Cài đặt hiện "sắp có" → story 007; quảng cáo / mua giả lập ở bản debug → story 008 phải thay bằng plugin thật; ngón tay hướng dẫn vẽ cách điệu, đọc tạm được; số sát thương và rồng đè dải hướng dẫn ở bước 5.
