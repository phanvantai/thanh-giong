# Story 001: Lối chơi một ngón: đã tay, đọc được, hết tồn M1

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Ready
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: —

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 1 (lối chơi một ngón cái)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*Từ brief (Player goal & fail state, MVP 1), `docs/08 §1` (tiêu chí M1) và `bao-cao/2026-10-20-m1-ton.md`:*

- [ ] Agent chơi thử (không phải agent lập trình) chấm theo phiếu `docs/07 §9.7` trên Pixel 3: "đã tay" ≥ 7/10 và "đọc được" ≥ 7/10.
- [ ] Chủ dự án chơi trên Pixel 3 và đồng ý làm tiếp. Chưa đạt thì sửa cảm giác, không thêm nội dung (M1 (5)).
- [ ] Sau Hóa Rồng, người chơi đáp cách đầu trùm ≥ 96 px, cách mọi quái ≥ 40 px, không ở góc kẹt, có 0,5–1,0 s bất tử nhấp nháy sau khi đáp; có kịch bản kiểm khoảng cách trong 1,5 s đầu.
- [ ] Trong 2 s sau khi đáp ở phòng trùm, trùm không bắn `boi_vong` khi đầu trùm trong 80 px quanh chỗ đáp; hitbox đầu và đốt khớp hình.
- [ ] Long Quân luôn được vẽ lại đủ màu, viền nghệ khi chồng lên trùm.
- [ ] Mở app không còn màn đen trơn 6–7 s: hiện ngay tờ giấy dó tĩnh có triện và chữ "đang in…" (splash Android dùng cùng ảnh).
- [ ] 100 lượt bot không có `SCRIPT ERROR`; bot `trung_binh` hồ sơ trống qua phòng 10 trong 45–65% lượt (đo 20/10: 63,9% ± 1,8, sát trần); bot `hoan_hao` không chết ở Thuồng Luồng trong 20 seed.
- [ ] Mọi kịch bản chạm trong `tests/kich_ban/` còn đạt headless ở `--toc=1` và `--toc=4`.

---

## Implementation Notes

- Nguồn lỗi: `bao-cao/2026-10-20-m1-ton.md` (mục [A], [B], [F]). Code có ghi chú một phần đã sửa ở `src/core/long_khi.gd:132` và có sẵn kịch bản `hoa_rong_lai_dap.txt`: kiểm trạng thái hiện tại trước khi sửa, đừng sửa lại cái đã xong.
- Chỗ đáp: `long_khi.gd::land_player`; né đạn sau khi đáp: `tranh_diem_dap`.
- Mọi lần xem hình và chơi thử chạy trên Pixel 3 qua `tools/pixel3.sh` (`giu` / `tha`); không mở cửa sổ Godot trên Mac.

---

## Out of Scope

- Story 002: hoàn tất chương 1 và đưa số kiểm tra đỏ về 0.
- Story 007: ngân sách hiệu năng (p99, bộ nhớ, draw call).

---

## Files

- `src/core/long_khi.gd`, `src/core/boss/thuong_luong.gd`, `src/view/chain_view.gd`
- `src/main.gd` (màn khởi động), splash trong `export_presets.cfg` / `project.godot`
- `tests/kich_ban/hoa_rong_lai_dap.txt`, `tests/test_ai_ban_thang.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: ảnh chụp giữ lại trong `production/qa/evidence/` (chụp trên Pixel 3) + ghi chú duyệt ở `production/qa/evidence/story-001-evidence.md`. Ở `qa.level: minimal` test tự động là khuyến nghị, không bắt buộc.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/lac-long-quan-tru-yeu/story-002-chuong-1-tron.md`
