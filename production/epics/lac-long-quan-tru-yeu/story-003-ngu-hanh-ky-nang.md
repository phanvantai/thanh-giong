# Story 003: Ngũ hành: 30 kỹ năng, 5 Song Kỹ, 5 Thần khí

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: —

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

- [ ] Mỗi id trong `ky_nang.json` (30), `song_ky.json` (5), `than_khi.json` (5) có hiệu ứng đăng ký trong `skill_effects.gd` và ≥ 1 test khẳng định hiệu ứng đó. (27/10: cả 40 id đều xuất hiện trong `skill_effects.gd`; chưa kiểm test từng id.)
- [ ] Mỗi Song Kỹ chỉ mở khi có đủ hai hành tương sinh (Kim→Thủy→Mộc→Hỏa→Thổ→Kim); có test cho cả 5.
- [ ] Biểu tượng hành hiện sẵn trên thẻ chọn.
- [ ] Rút thẻ theo bậc (`ti_le_bac`) và đổi thẻ đúng luật; trùm phụ cho 3 thẻ từ bậc Quý trở lên.
- [ ] Miếu cho chọn hồi 40% máu tối đa hoặc 1 Thần khí chưa có.
- [ ] Báo cáo cân bằng theo từng kỹ năng từ 500 lượt bot (`tools/tong_hop_mo_phong.py`): tỉ lệ chọn và tỉ lệ thắng của cả 30 + 5 + 5, các điểm lệch nhất được liệt kê cho lane C quyết định.
- [ ] Sau mọi chỉnh số, tiêu chí thắng 25–35% của story 002 vẫn đạt.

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

- `src/core/skill_effects.gd`, `assets/data/ky_nang.json`, `song_ky.json`, `than_khi.json`
- `tests/test_ky_nang.gd`, `tests/test_ky_nang_m2.gd`
- `bao-cao/` (báo cáo cân bằng)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: test tự động trong `tests/` (khuyến nghị ở `qa.level: minimal`) + báo cáo cân bằng trong `bao-cao/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-002-chuong-1-tron.md`
- Unlocks: None
