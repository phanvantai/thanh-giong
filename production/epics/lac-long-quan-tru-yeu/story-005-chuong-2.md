# Story 005: Chương 2 — Long Biên (M3)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-28

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 5 (chương 2)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*Từ brief (MVP 5), `docs/03 §4`, `docs/08 §1` (nội dung và tiêu chí M3):*

- [ ] 5 quái chương 2, 12 sơ đồ và 2 phòng đặc biệt, theo `docs/03 §4.1`.
- [ ] Trùm phụ Cáo Ba Đuôi (phòng 10) và trùm Hồ Tinh chín đuôi (phòng 20: 9 đốt máu, hóa người, nước dâng) theo `docs/03 §4.2–4.3`; vũ khí Rìu Xéo.
- [ ] Ác Mộng chương 1–2 có shader; nhạc `nh_c2`; tranh t3–t4; Thư Tịch chương 2.
- [ ] Bot `trung_binh` hồ sơ `vong1_day`: chương 1 thắng 75–90% (28/10 lượt 2: từ 55–70%, quyết định thiết kế 02 §13 / 04 §3, `bao-cao/2026-10-28-can-bang-c2-story005.md` §8), chương 2 thắng 25–35%.
- [ ] Bot `hoan_hao` không chết ở hai trùm mới, và ở trùm phụ + trùm Ác Mộng chương 1–2 (20 seed mỗi trùm).
- [ ] Kịch bản `trum_ho_tinh` đạt; `kiem_doc_duoc.py` đạt ảnh Hồ Tinh pha 2 ở Thường và Ác Mộng.
- [ ] Agent chơi thử chương 2: "đã tay", "đọc được", "công bằng" đều ≥ 7/10, 0 lỗi chặn.
- [ ] Agent mỹ thuật duyệt `tong_hop_trum.png`, `tong_hop_quai.png` theo danh sách cấm `docs/06 §4`: 0 vi phạm.

---

## Implementation Notes

- 27/10: `chuong.json` chỉ có chương 1; `assets/data/trum/` mới có `thuong_luong`, `ngu_tinh`; `src/core/boss/` chưa có trùm chương 2.
- Số liệu trùm: `docs/03 §6`. Trùm nạp theo mẫu `boss_base.gd`; số liệu trong JSON.
- Phải mở chương 2 qua màn chọn chương (story 004).
- Từ story 003 (28/10, `bao-cao/2026-10-28-can-bang-ky-nang-story003.md`): `tk_chieng_dong` yếu (−18,7 điểm thắng, vượt ±15) — chưa chỉnh vì khe cân bằng chương 1 hẹp; cân lại khi chuyển mục tiêu chương 1 sang hồ sơ `vong1_day` (75–90% từ 28/10 lượt 2). Sát ngưỡng: `thuy_ne_don` −14,8, `kim_lien_xa` +13,9.

---

## Out of Scope

- Story 006: chương 3 và Long Châu.
- Story 007: Ác Mộng chương 3, thành tựu, tiếng Anh.

---

## Files

- `assets/data/chuong.json`, `quai.json`, `vu_khi.json`, `assets/data/trum/cao_ba_duoi.json`, `ho_tinh.json`, `assets/data/phong/c2_*.json`
- `src/core/boss/cao_ba_duoi.gd`, `ho_tinh.gd`, `src/core/ai/`
- `tools/sinh_hinh/` (quái, trùm, tranh t3–t4), `tools/sinh_am/` (`nh_c2`)
- `tests/test_trum.gd`, `tests/kich_ban/trum_ho_tinh.txt`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `run_tests.gd` 0 lỗi + báo cáo bot và báo cáo chơi thử trong `bao-cao/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-004-meta-lang-mat-trong.md`
- Unlocks: `story-006-chuong-3.md`
