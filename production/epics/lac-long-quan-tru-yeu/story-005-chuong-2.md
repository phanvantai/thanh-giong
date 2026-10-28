# Story 005: Chương 2 — Long Biên (M3)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-29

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

- [x] 5 quái chương 2, 12 sơ đồ và 2 phòng đặc biệt, theo `docs/03 §4.1`.
- [x] Trùm phụ Cáo Ba Đuôi (phòng 10) và trùm Hồ Tinh chín đuôi (phòng 20: 9 đốt máu, hóa người, nước dâng) theo `docs/03 §4.2–4.3`; vũ khí Rìu Xéo.
- [x] Ác Mộng chương 1–2 có shader; nhạc `nh_c2`; tranh t3–t4; Thư Tịch chương 2.
- [x] Bot `trung_binh` hồ sơ `vong1_day`: chương 1 thắng 75–90% (28/10 lượt 2: từ 55–70%, quyết định thiết kế 02 §13 / 04 §3, `bao-cao/2026-10-28-can-bang-c2-story005.md` §8), chương 2 thắng 25–35%.
- [x] Bot `hoan_hao` không chết ở hai trùm mới, và ở trùm phụ + trùm Ác Mộng chương 1–2 (20 seed mỗi trùm).
- [x] Kịch bản `trum_ho_tinh` đạt; `kiem_doc_duoc.py` đạt ảnh Hồ Tinh pha 2 ở Thường và Ác Mộng.
- [x] Agent chơi thử chương 2: "đã tay", "đọc được", "công bằng" đều ≥ 7/10, 0 lỗi chặn.
- [x] Agent mỹ thuật duyệt `tong_hop_trum.png`, `tong_hop_quai.png` theo danh sách cấm `docs/06 §4`: 0 vi phạm.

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

**Status**: [x] 649 test 0 lỗi; 27 kịch bản; chơi thử A2 / B2 7/7/7 trên Pixel 3; ảnh `production/qa/evidence/story-005/`

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-004-meta-lang-mat-trong.md`
- Unlocks: `story-006-chuong-3.md`

---

## Completion Notes

**Completed**: 2026-10-29 · **Verdict**: COMPLETE WITH NOTES · **Reviewed by**: self + duyệt mỹ thuật độc lập + review chéo truyền thuyết

| Tiêu chí | Bằng chứng | Trạng thái |
|---|---|---|
| AC1 5 quái, 12 sơ đồ + 2 phòng đặc biệt | `tests/test_chuong_2.gd`, `test_vat_the_c2.gd` (cơ chế cống / bẫy kẹp / đèn dầu + lau cháy / lồng chim); `do_quai_ket` 0 kẹt | COVERED |
| AC2 Cáo Ba Đuôi, Hồ Tinh, Rìu Xéo | `tests/test_trum_c2.gd`, `test_sua_choi_thu_c2.gd`; `trum_ho_tinh.txt` | COVERED |
| AC3 shader Ác Mộng, nh_c2, t3–t4, Thư Tịch c2 | `test_ac_mong.gd`, `test_am_thanh.gd`, `test_tranh_hinh.gd`, `test_thu_tich.gd`; review chéo `doi-chieu-lncq.md` §8.7 | COVERED |
| AC4 bot trung_binh + vong1_day | chương 1 85,4% (mục tiêu mới 75–90%), chương 2 34,0% (500 lượt) — `bao-cao/2026-10-28-can-bang-c2-story005.md` | COVERED |
| AC5 hoan_hao không chết | 8 trận trùm × Thường / Ác Mộng, 20 seed: 0 chết | COVERED |
| AC6 trum_ho_tinh, kiem_doc_duoc Hồ Tinh pha 2 | kịch bản ×1 = ×4; `--ho-tinh` Thường + Ác Mộng ĐẠT — `production/qa/evidence/story-005/sua-mi-thuat/doc_duoc/` | COVERED |
| AC7 chơi thử chương 2 ≥ 7 | lượt 1: A 7/6/6, B 7/7/6 → sửa (76914e6) → lượt 2: A2 7/7/7, B2 7/7/7, 0 lỗi chặn — `bao-cao/2026-10-29-choi-thu-story005-{a2,b2}.md` | COVERED |
| AC8 duyệt mỹ thuật 0 vi phạm | `bao-cao/2026-10-28-duyet-mi-thuat-c2.md` (độc lập; 7 việc sửa đã làm) | COVERED |

**Quyết định thiết kế:** Mặt Trống vòng 1 ≈ ½ số gốc (+2%/cấp), mục tiêu chương 1 + vong1_day 55–70% → 75–90% (02 §13, 04 §3).

**Ghi chú (advisory, chuyển story 007):** chồng biểu tượng trạng thái + số nhỏ che quái khi bầy dồn (phòng 19); tâm xoắn F bị thân Hồ Tinh che; vạch giáo Yêu Binh nửa dưới người chơi; báo trước cột nước 0,5 s mờ; bẫy kẹp nhỏ ở 50%; hộp gợi ý 3 dòng che trùm, gợi ý pha 2 Ác Mộng hiện muộn; nước dâng trước banner; gợi ý "sau đá" chiếm chỗ gợi ý cống; độ khó phẳng đầu chương, dốc từ phòng 12; màn BỎ LƯỢT từ Làng hiện trên phòng vừa nạp. Chưa chấm: tiếng, rung, độ trễ chạm, trình xem tranh t3/t4 (chưa có — story 007).
