# Story 002: Chương 1 trọn 20 phòng (hoàn tất M2)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-28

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

- [x] 18 kiểm tra đỏ ngoài `test_hinh_man` về 0: replay 12 (ghi lại `m0b_c1`, `m1_c1`, `m2_c1` bằng `phat_lai.gd -- --ghi-lai`, ghi lý do trong commit), `test_hinh_phong` 4 + `test_giao_dien_kg` 1 (nướng lại nền `c1_10`, `c1_11`, `c1_12`, `c1_phu` bằng `kgd_phong.py <id>`), `test_core` 1 (chia đợt phòng 12: được [10, 9], cần [9, 8] — quyết định số hay test, ghi lý do).
- [x] 500 lượt bot `trung_binh` chương 1, hồ sơ trống: thắng 25–35%, phòng chết trung vị 11–14.
- [x] Bot `hoan_hao` không chết ở Ngư Tinh trong 20 seed, kể cả đòn Ác Mộng.
- [x] Kịch bản chạm `mieu_cho`, `luu_giua_luot`, `chet_tat_app`, `trum_ngu_tinh` được viết và đạt (hiện chưa có file; đã có `mieu.txt`, `mieu_dia.txt`).
- [x] `chon_the_nut.txt` đạt lại: bộ thẻ M2 (`54b5e25`) làm seed 5 phòng 1 không còn ra "Sóng Chậm" (lỗi `không thấy nút 'Sóng Chậm'`, phát hiện 27/10 khi làm story 001).
- [x] Viết `tools/kiem_doc_duoc.py` (hiện chưa có) và đạt trên 10 ảnh trận trùm.
- [x] Phát lại trọn một lượt chương 1 ra cùng mã băm ba lần.
- [x] Chơi trên Pixel 3 từ phòng 1 đến thắng Ngư Tinh: Miếu (5, 15), Chợ phiên (11), Tinh Anh (19), trùm phụ (10), trùm (20) chạy được; ảnh giữ lại.
- [x] Tranh t1–t2 đã đối chiếu (luồng R ký, nhãn hết `chua_doi_chieu`).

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

- `tests/phat_lai/m0b_c1.json`
- `tests/phat_lai/m1_c1.json`
- `tests/phat_lai/m2_c1.json`
- `tests/test_core.gd`
- `tests/test_core_m1.gd`
- `tests/test_phong.gd`
- `tests/test_trum.gd`
- `tests/test_sat_nung_view.gd`
- `assets/data/ngan_sach.json`
- `assets/data/trum/thuong_luong.json`
- `src/input/script_input.gd`
- `src/main.gd`
- `src/core/world.gd`
- `src/ui/run_overlay.gd`
- `src/ui/market_pick.gd`
- `src/ui/card_pick.gd`
- `src/ui/hud.gd`
- `src/view/forge_view.gd`
- `src/view/world_view.gd`
- `src/view/chain_view.gd`
- `src/view/juice.gd`
- `localization/chuoi.csv`
- `tools/kiem_doc_duoc.py`
- `tests/kich_ban/{mieu_cho,luu_giua_luot,chet_tat_app,trum_ngu_tinh,cho_nut}.txt (mới), chon_the_nut / chon_the_doi / chon_the_som / vo_dau.txt (sửa)`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `docs/TESTING.md` — `run_tests.gd` 0 lỗi, kịch bản chạm đạt, báo cáo bot trong `bao-cao/`.

**Status**: [x] `run_tests.gd` 34 lỗi (đều `test_hinh_man`, story 004), 20 kịch bản chạm đạt, báo cáo bot `bao-cao/2026-10-28-can-bang-c1-story002.md`, ảnh Pixel 3 `production/qa/evidence/story-002-chuong-1-tron/`

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-001-loi-choi-mot-ngon.md`
- Unlocks: `story-003-ngu-hanh-ky-nang.md`, `story-004-meta-lang-mat-trong.md`

---

## Completion Notes

**Completed**: 2026-10-28 · **Verdict**: COMPLETE WITH NOTES · **Reviewed by**: self, no independent review (solo)

| Tiêu chí | Bằng chứng | Trạng thái |
|---|---|---|
| AC1 đỏ ngoài `test_hinh_man` về 0 | `run_tests.gd`: 480 test, 34 lỗi đều `test_hinh_man`. `test_spawner_budget`: test cũ ghi 0,8/0,7; dữ liệu đã cố ý đổi 0,9/0,8 (20/10 M2) → sửa test + 02 §4.4 theo dữ liệu | COVERED |
| AC2 500 lượt bot | thắng 26,2%, phòng chết trung vị 12, qua phòng 10 64,4% — `bao-cao/2026-10-28-mp-c1-trung-binh-sau-can-bang.json`, `bao-cao/2026-10-28-can-bang-c1-story002.md` | COVERED |
| AC3 `hoan_hao` Ngư Tinh | 20/20 Thường, 20/20 Ác Mộng, sắt nung ném trúng 100% — `bao-cao/2026-10-28-mp-hoan-hao-ngu-tinh*.json` | COVERED |
| AC4 bốn kịch bản chạm | `tests/kich_ban/{mieu_cho,luu_giua_luot,chet_tat_app,trum_ngu_tinh}.txt` + `cho_nut.txt`; 20/20 kịch bản ×1 = ×4, 0 lệch README | COVERED |
| AC5 `chon_the_nut` | seed 5 → 2 | COVERED |
| AC6 `kiem_doc_duoc.py` | 10/10 ảnh trận trùm Pixel 3 đạt — `production/qa/evidence/story-002-chuong-1-tron/doc-duoc/` | COVERED |
| AC7 phát lại cùng băm | `m2_c1` (thắng phòng 20) khớp 3/3; lượt bot mới ghi 3 lần cùng `bam_cuoi` | COVERED |
| AC8 chơi trên Pixel 3 | bot thắng chương 1 seed 4; Miếu 5/15, Chợ 11 (chạm tay), 10, 19, 20 — `c1-*.jpg`, `bao-cao/2026-10-28-kiem-c1-pixel3.md` | COVERED |
| AC9 t1–t2 | `assets/data/truyen.json`: t1, t2 hết `chua_doi_chieu` (R ký 20/10); còn lại thuộc chương 2–3 | COVERED |

**Lỗi tìm được khi chơi trên Pixel 3 và đã sửa trong story:** Chợ phiên không có màn hình (người chơi kẹt cứng ở sạp; test và bot mua bằng lệnh nên không bắt được) → `src/ui/market_pick.gd` + `cho_nut.txt`; Khối Sắt Nung không được vẽ → `src/view/forge_view.gd`, đầu Ngư Tinh đúng hình theo miệng/pha (`chain_view.gd`), gợi ý `ui.goi_y.sat_nung`.

**Ghi chú (advisory):**
- Cân bằng: sát thương Thuồng Luồng ×1,25 (A 10, B 25, C 27); Tinh Anh Thường phòng 6/7/8–9/12–14/16–18/19 = 30/45/80/60/70/80%. Ba tiêu chí bot chỉ cùng đạt ở khe hẹp → ghi ở story 003.
- Kịch bản cũ có giá trị mong đợi lỗi thời từ M2 / story 001 (thẻ, chỗ đáp, Thần khí, nhịp vò dầu) — đã cập nhật README; `vo_dau.txt` chờ 7,0 s thay 6,0 s.
- Để story 007: Ông Lão Chài chưa vẽ ở sạp; đạn hồng bị thanh máu trùm che.
- Công cụ mới cho kịch bản: lệnh `mo_lai`, cờ `--vo-so`, `kiem sat_nung`.
