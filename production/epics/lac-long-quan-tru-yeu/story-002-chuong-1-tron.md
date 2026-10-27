# Story 002: Chương 1 trọn 20 phòng (hoàn tất M2)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: —

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 2 (chương 1 trọn 20 phòng)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*Từ brief (MVP 2, Player goal & fail state) và `docs/08 §1` (tiêu chí M2):*

- [ ] 18 kiểm tra đỏ ngoài `test_hinh_man` về 0: replay 12 (ghi lại `m0b_c1`, `m1_c1`, `m2_c1` bằng `phat_lai.gd -- --ghi-lai`, ghi lý do trong commit), `test_hinh_phong` 4 + `test_giao_dien_kg` 1 (nướng lại nền `c1_10`, `c1_11`, `c1_12`, `c1_phu` bằng `kgd_phong.py <id>`), `test_core` 1 (chia đợt phòng 12: được [10, 9], cần [9, 8] — quyết định số hay test, ghi lý do).
- [ ] 500 lượt bot `trung_binh` chương 1, hồ sơ trống: thắng 25–35%, phòng chết trung vị 11–14.
- [ ] Bot `hoan_hao` không chết ở Ngư Tinh trong 20 seed, kể cả đòn Ác Mộng.
- [ ] Kịch bản chạm `mieu_cho`, `luu_giua_luot`, `chet_tat_app`, `trum_ngu_tinh` được viết và đạt (hiện chưa có file; đã có `mieu.txt`, `mieu_dia.txt`).
- [ ] `chon_the_nut.txt` đạt lại: bộ thẻ M2 (`54b5e25`) làm seed 5 phòng 1 không còn ra "Sóng Chậm" (lỗi `không thấy nút 'Sóng Chậm'`, phát hiện 27/10 khi làm story 001).
- [ ] Viết `tools/kiem_doc_duoc.py` (hiện chưa có) và đạt trên 10 ảnh trận trùm.
- [ ] Phát lại trọn một lượt chương 1 ra cùng mã băm ba lần.
- [ ] Chơi trên Pixel 3 từ phòng 1 đến thắng Ngư Tinh: Miếu (5, 15), Chợ phiên (11), Tinh Anh (19), trùm phụ (10), trùm (20) chạy được; ảnh giữ lại.
- [ ] Tranh t1–t2 đã đối chiếu (luồng R ký, nhãn hết `chua_doi_chieu`).

---

## Implementation Notes

- 52 kiểm tra đỏ tại 27/10: replay 12, `test_hinh_man` 34 (thuộc story 004), `test_hinh_phong` 4, `test_core` 1, `test_giao_dien_kg` 1.
- M2 dở theo commit `54b5e25`: lane C, G, D2 dừng giữa chừng. Dữ liệu chương 1 (12 sơ đồ, trùm, Miếu, Chợ) đã có trong `assets/data/`.
- Đổi luật có chủ ý làm lệch `bam_cuoi` thì mới ghi lại phát lại (`docs/TESTING.md §1`).
- Ảnh và chơi thử qua `tools/pixel3.sh`; chỉ `--headless` trên Mac.

---

## Out of Scope

- Story 004: màn hình meta, Mặt Trống (gồm 34 kiểm tra `test_hinh_man`), kịch bản `huong_dan`, `mat_trong`, `cua_hang_stub`.
- Story 003: cân bằng từng kỹ năng.

---

## Files

- `tests/phat_lai/*.json`, `tests/test_core.gd`, `src/core/spawner.gd`
- `assets/nen_phong/c1_10…c1_phu/` (sinh bởi `tools/sinh_hinh/kgd_phong.py`)
- `tests/kich_ban/mieu_cho.txt`, `luu_giua_luot.txt`, `chet_tat_app.txt`, `trum_ngu_tinh.txt`
- `tools/kiem_doc_duoc.py`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `docs/TESTING.md` — `run_tests.gd` 0 lỗi, kịch bản chạm đạt, báo cáo bot trong `bao-cao/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-001-loi-choi-mot-ngon.md`
- Unlocks: `story-003-ngu-hanh-ky-nang.md`, `story-004-meta-lang-mat-trong.md`
