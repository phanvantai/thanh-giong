# Story 007: Hoàn thiện nội dung và chất lượng (M4–M5)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: —

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 6 (hoàn thiện nội dung)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*Từ brief (MVP 6, Build order 4), `docs/01 §5`, `docs/07 §10`, `docs/08 §1` (M4–M5):*

- [ ] Chơi được: thử thách ngày, Luyện trùm (trong Thư Tịch, không thưởng), Ác Mộng mỗi chương, 25 thành tựu, 4 trang phục (đổi bảng màu), 30 trang Thư Tịch + trang mở đầu, rương ngày, Cửa hàng (Stub).
- [ ] Tiếng Việt và tiếng Anh đủ: 0 khóa dịch thiếu.
- [ ] Ảnh chụp đủ 32 màn ở `docs/05 §10` × 2 ngôn ngữ × 2 khung, chữ không bị cắt; agent duyệt, 0 lỗi.
- [ ] Hiệu ứng trên Pixel 3 nguội (rút sạc): p99 khung ≤ 20 ms ở cảnh xấu nhất, 60 fps ổn định, draw call ≤ 60, bộ nhớ ≤ 250 MB, app ≤ 80 MB, khởi động ≤ 3 s tới Làng. (Đo 20/10: p99 32,9 ms, PSS 432 MB, 87 draw call ở Miếu, khởi động 6–7 s.)
- [ ] `do_hieu_nang.gd` đạt `docs/07 §10` trên Mac (headless).
- [ ] APK chạy liên tục 30 phút trên Pixel 3 không lỗi.
- [ ] Cài đặt đủ, trộn âm xong; chủ dự án duyệt bản "ứng viên 1.0".

---

## Implementation Notes

- Số đo hiệu năng và hướng xử lý đã nêu ở `bao-cao/2026-10-20-m1-ton.md`: nén VRAM ETC2/ASTC cho nền phòng, tờ trùm, tờ quái; nướng lớp đế giấy vào nền; gom lô hạt, đạn, số nổi; nạp trước tờ trùm khi cửa mở.
- Đo lại khi máy nguội: số cũ chịu ảnh hưởng nhiệt (throttle 3–5).
- Mọi ảnh chụp và đo trên Pixel 3 qua `tools/pixel3.sh` (`hieu_nang`, `anh`).

---

## Out of Scope

- Story 008: biểu tượng, ảnh store, mô tả store, chính sách quyền riêng tư, plugin, nộp duyệt.

---

## Files

- `src/ui/`, `src/meta/`, `localization/chuoi.csv`, `assets/data/thanh_tuu.json`, `trang_phuc.json`, `thu_tich.json`
- `src/view/`, `assets/` (nén VRAM), `tools/sinh_hinh/`, `tools/do_hieu_nang.gd`
- `production/qa/evidence/`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: ảnh chụp từng màn, giữ trong `production/qa/evidence/` (chụp trên Pixel 3), cộng báo cáo đo hiệu năng.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-006-chuong-3.md`
- Unlocks: `story-008-phat-hanh.md`
