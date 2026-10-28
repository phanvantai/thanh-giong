# Story 003: Ngũ hành: 30 kỹ năng, 5 Song Kỹ, 5 Thần khí

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-28

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 3 (Ngũ hành)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*Từ brief (MVP 3), `docs/01 §4`, `docs/02 §1.1`, `docs/08 §5` (rủi ro "cân bằng 40 kỹ năng"):*

- [x] Mỗi id trong `ky_nang.json` (30), `song_ky.json` (5), `than_khi.json` (5) có hiệu ứng đăng ký trong `skill_effects.gd` và ≥ 1 test khẳng định hiệu ứng đó. (27/10: cả 40 id đều xuất hiện trong `skill_effects.gd`; chưa kiểm test từng id.)
- [x] Mỗi Song Kỹ chỉ mở khi có đủ hai hành tương sinh (Kim→Thủy→Mộc→Hỏa→Thổ→Kim); có test cho cả 5.
- [x] Biểu tượng hành hiện sẵn trên thẻ chọn.
- [x] Rút thẻ theo bậc (`ti_le_bac`) và đổi thẻ đúng luật; trùm phụ cho 3 thẻ từ bậc Quý trở lên.
- [x] Miếu cho chọn hồi 40% máu tối đa hoặc 1 Thần khí chưa có.
- [x] Báo cáo cân bằng theo từng kỹ năng từ 500 lượt bot (`tools/tong_hop_mo_phong.py`): tỉ lệ chọn và tỉ lệ thắng của cả 30 + 5 + 5, các điểm lệch nhất được liệt kê cho lane C quyết định.
- [x] Sau mọi chỉnh số, tiêu chí thắng 25–35% của story 002 vẫn đạt.

---

## Implementation Notes

- Dữ liệu hóa: số liệu nằm trong `assets/data/*.json`, không viết cứng trong code (`.claude/docs/coding-standards.md`).
- Test hiện có: `tests/test_ky_nang.gd`, `tests/test_ky_nang_m2.gd`.
- Cờ lệnh `mo_phong.gd`: đầu file `tools/mo_phong.gd`; chạy headless.
- Từ story 002 (28/10, `bao-cao/2026-10-28-can-bang-c1-story002.md`): ba tiêu chí chương 1 (thắng 25–35%, phòng chết trung vị 11–14, qua phòng 10 45–65%) chỉ cùng đạt ở khe hẹp (qua phòng 10 ≈ 63–65%, thắng ≈ 25–29%; hiện 64,4% / 26,2%). Mỗi lần chỉnh kỹ năng phải đo lại cả ba bằng 500 lượt. Ngư Tinh hạ trung vị 160 s với `trung_binh` (mục tiêu 90–150 s), 210 s / 357 s với `hoan_hao` build ngẫu nhiên Thường / Ác Mộng. Kỹ năng lệch quá ±15 điểm: `kim_lien_xa`, `kim_ban_cheo`, `thuy_ne_don`, `thuy_ran_nuoc`, `sk_kim_thuy`.

---

## Out of Scope

- Story 002: số kiểm tra đỏ còn lại của chương 1.
- Story 006: vũ khí Long Châu, cân bằng chương 3.

---

## Files

- `src/core/ai/khien.gd` (Xuyên Giáp xuyên vỏ Cua Đá)
- `tests/test_ky_nang_phu.gd` (mới, 18 hàm)
- `tests/phat_lai/m0b_c1.json`, `m1_c1.json`, `m2_c1.json` (ghi lại sau sửa luật)
- `docs/02-loi-choi.md` (§7.2/§7.4 theo số dữ liệu)
- `bao-cao/2026-10-28-story003-phu-test.md`, `bao-cao/2026-10-28-can-bang-ky-nang-story003.md`, `bao-cao/2026-10-28-mp-c1-sau-sua-ky-nang.json`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: test tự động trong `tests/` (khuyến nghị ở `qa.level: minimal`) + báo cáo cân bằng trong `bao-cao/`.

**Status**: [x] `tests/test_ky_nang_phu.gd` (18 hàm) + `test_ky_nang.gd`, `test_ky_nang_m2.gd`; báo cáo `bao-cao/2026-10-28-can-bang-ky-nang-story003.md`

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-002-chuong-1-tron.md`
- Unlocks: None

---

## Completion Notes

**Completed**: 2026-10-28 · **Verdict**: COMPLETE WITH NOTES · **Reviewed by**: self, no independent review (solo)

| Tiêu chí | Bằng chứng | Trạng thái |
|---|---|---|
| AC1 40 id có hiệu ứng + test khẳng định số | `bao-cao/2026-10-28-story003-phu-test.md` (bảng id → hàm test); 10 id trước chỉ kiểm một phần, nay đủ | COVERED |
| AC2 Song Kỹ mở đúng cặp tương sinh | `test_ky_nang_phu.gd::test_song_ky_ca_5_mo_khi_du_hai_hanh_khong_khi_mot`, `test_song_ky_cap_khong_tuong_sinh_khong_mo` | COVERED |
| AC3 biểu tượng hành trên thẻ | `production/qa/evidence/story-002-chuong-1-tron/c1-11-cho-the-quy.jpg` (Pixel 3: biểu tượng + "Hành Thủy" / "Hành Hỏa") | COVERED |
| AC4 rút theo bậc, đổi thẻ, trùm phụ ≥ Quý | `test_ti_le_bac_doc_tu_data`, `test_rut_the_theo_bac_moi_o_khop_data`, `test_trum_phu_*`, `test_doi_the_thu_tu_va_toi_da_4` | COVERED |
| AC5 Miếu hồi 40% / Thần khí chưa có | `test_mieu_hoi_40_phan_tram_mau_toi_da`, `test_mieu_than_khi_chua_co_khong_bao_gio_bay_cai_da_co` | COVERED |
| AC6 báo cáo 30 + 5 + 5 | `bao-cao/2026-10-28-can-bang-ky-nang-story003.md` | COVERED |
| AC7 thắng 25–35% sau chỉnh | 28,4%, phòng chết trung vị 12; qua phòng 10 65,2% (seed 1–500) / 64,6% (seed 1001–1500) | COVERED |

Suite: `498 test, 59379 kiểm tra, 0 lỗi`; phát lại khớp 9/9.

**Ghi chú (advisory):**
- Lỗi thật tìm bằng test mới: `ShellAI.damage_factor` bỏ qua `kim_xuyen_giap.xuyen_khien` → vỏ Cua Đá vẫn giảm 40% → sửa; ghi lại phát lại.
- `tk_chieng_dong` lệch −18,7 (vượt ±15), chưa chỉnh vì mọi tăng sẽ đẩy "qua phòng 10" vượt 65% (khe hẹp) → cân lại cùng chương 2 ở story 005.
- Docs 02 §7.2/§7.4 còn số trước cân bằng 20/10 → sửa theo dữ liệu.
