# Story 006: Chương 3 — Rừng Thiêng (M4)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-29

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 5 (chương 3)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*Từ brief (MVP 5), `docs/03 §5` và `docs/08 §1` (nội dung và tiêu chí M4):*

- [ ] 5 quái chương 3, 12 sơ đồ và 2 phòng đặc biệt; trùm phụ Rết Tinh (phòng 10); trùm Mộc Tinh (phòng 20, 4 trống đồng trên giá phá giáp) theo `docs/03 §5`; vũ khí Long Châu.
- [ ] Tranh t5–t8; nhạc `nh_c3` và `nh_ket`; lời kết gặp Âu Cơ.
- [ ] Chơi được từ lần mở đầu tới lời kết.
- [ ] Mọi mục tiêu ở `docs/02 §13` đạt (500 lượt mỗi cấu hình bot).
- [ ] `mo_phong.gd --chuoi-luot=400 --tieu-tien=tham_lam --quang-cao=khong`: mốc tiến độ `docs/04 §9` lệch ≤ 30%; bản `--quang-cao=moi_luot` nhanh hơn không quá 35%.
- [ ] 1.000 lượt bot, 0 lỗi.
- [ ] Agent chơi thử trọn game: "đã tay", "đọc được", "công bằng" đều ≥ 7/10, 0 lỗi chặn. (29/10, chủ dự án: thay phần "chủ dự án chơi tới thắng chương 3" bằng một agent chơi thử chuyên biệt; chủ dự án chỉ chơi bản đã lên TestFlight / internal test — story 008.)
- [ ] Viết `tools/kiem_du_lieu.gd --release` (hiện chưa có) và đạt: 0 mục `chua_doi_chieu`.
- [ ] Đối chiếu truyền thuyết (luồng R) xong và khóa lời tiếng Việt cho tranh, Thư Tịch, mô tả store (`docs/08 §3`).

---

## Implementation Notes

- 27/10: chưa có dữ liệu hay code cho chương 3 (`chuong.json` chỉ có chương 1).
- Nguồn truyền thuyết và nhãn ⚠: `docs/03 §1.3, §7`, `docs/nghien-cuu/doi-chieu-lncq.md`. Không tìm được nguồn thì đổi nhãn sang `sang_tao`, không chặn mốc.
- 29/10 chơi thử trọn game A (`bao-cao/2026-10-29-choi-thu-tron-game-a.md`): 7/7/7 nhưng **1 LỖI CHẶN** — ô Mặt Trống vòng 2 `mt_khoi_dau` (Hành Trang) không có giao diện: `World._begin_start_bonus()` chờ quyết định `RunDecision.START_BONUS`, `src/ui/run_overlay.gd::_on_decision` không có nhánh này, `card_pick.gd` cứng `RunDecision.CARD` → lượt kẹt ở phòng 1 (trống, không đi được), "Lưu và về Làng" mất lượt. Bot / kịch bản (`chon`) tự trả lời nên không bắt được. Sửa: nhánh START_BONUS mở card_pick (tham số kind, tiêu đề "Hành Trang — mang theo một phép", ẩn Đổi thẻ), test không bot với hồ sơ `mt_khoi_dau: 1`, kịch bản `hanh_trang.txt` chạm nút thật. Nhỏ: bước Hóa Rồng phòng 0 bị bỏ nếu tự đánh giết Ốc Con trước; mẹo chết Sứa Lửa (nổ tỏa) chung chung; độc không có dấu; phun độc Rết Tinh dày; cửa phải đẩy tiếp; thẻ chương đã thắng ghi "Chưa đi lần nào"; lời kết chỉ chữ trên nền đen; APK debug 266 MB, tải 7–15 s; lượt 8–9,5 phút (< 12–15).
- 29/10 tối kinh tế AC5 + AC4 còn lại (`bao-cao/2026-10-29-kinh-te-story006.md`): Ác Mộng vỏ sò ×1,5 → ×1,25; Mặt Trống vòng 2–4 và Lò Đúc cấp 3–5 đắt ≈ 1,35× (tổng đủ 99.200 → 130.400); sàn 150 vỏ sò lượt đầu đời có trong code (`MatTrong.shells_home`); chuỗi lượt 3 lượt đầu là bot `de` (`--nguoi-moi`). Chuỗi 400 lượt, trung vị 6 seed: thắng c1 −4%, c3 −21%, Ác Mộng c3 −16%, đủ −23% (ĐẠT); **thắng c2 −65% (CHƯA — do nhịp lượt, không do kinh tế)**. "+50% vỏ sò" nhanh hơn ≤ 33% mọi mốc (ĐẠT; cộng hồi sinh quảng cáo thì c3 45%). Ác Mộng c3 `day_du` 46,0% / 500 lượt (sát trần 45%). `hoan_hao` Rết Tinh / Mộc Tinh × Thường / Ác Mộng 20 seed: 0 chết.

---

## Out of Scope

- Story 007: Ác Mộng chương 3, thử thách ngày, thành tựu, 30 trang Thư Tịch, tiếng Anh, hiệu năng.
- Story 008: cửa hàng thật.

---

## Files

- `assets/data/chuong.json`, `quai.json`, `vu_khi.json`, `assets/data/trum/ret_tinh.json`, `moc_tinh.json`, `assets/data/phong/c3_*.json`
- `src/core/boss/ret_tinh.gd`, `moc_tinh.gd`, `src/core/ai/`
- `tools/sinh_hinh/`, `tools/sinh_am/`, `tools/kiem_du_lieu.gd`
- `docs/nghien-cuu/doi-chieu-lncq.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `run_tests.gd` 0 lỗi + báo cáo bot, báo cáo chơi thử và `kiem_du_lieu.gd --release` trong `bao-cao/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-005-chuong-2.md`
- Unlocks: `story-007-hoan-thien.md`
