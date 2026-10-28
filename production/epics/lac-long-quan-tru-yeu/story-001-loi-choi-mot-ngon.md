# Story 001: Lối chơi một ngón: đã tay, đọc được, hết tồn M1

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Complete
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-28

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

- [x] Agent chơi thử (không phải agent lập trình) chấm theo phiếu `docs/07 §9.7` trên Pixel 3: "đã tay" ≥ 7/10 và "đọc được" ≥ 7/10.
- [x] Chủ dự án không chơi thử (27/10: "tôi không biết gì về làm game"). Thay bằng hai agent chơi thử độc lập, mỗi agent chơi tay trên Pixel 3 nhiều lượt và gửi phản hồi theo phiếu. Chưa đạt thì sửa cảm giác, không thêm nội dung (M1 (5)).
- [x] Sau Hóa Rồng, người chơi đáp cách đầu trùm ≥ 96 px, cách mọi quái ≥ 40 px, không ở góc kẹt, và được thêm ≥ 0,5 s bất tử nhấp nháy sau khi đáp (cộng 1,0 s bất tử sau Hóa Rồng của `docs/02 §3`; 27/10: sửa câu chữ, trước ghi lệch "0,5–1,0 s"). Kịch bản kiểm khoảng cách tới đầu trùm trong 1,5 s đầu là bằng chứng test, được miễn ở `qa.level: minimal`.
- [x] Trong 2 s sau khi đáp ở phòng trùm, trùm không bắn `boi_vong` khi đầu trùm trong 80 px quanh chỗ đáp; hitbox đầu và đốt khớp hình.
- [x] Long Quân luôn được vẽ lại đủ màu, viền nghệ khi chồng lên trùm.
- [x] Mở app không còn màn đen trơn 6–7 s: hiện ngay tờ giấy dó tĩnh có triện và chữ "đang in…" (splash Android dùng cùng ảnh).
- [x] 100 lượt bot không có `SCRIPT ERROR`; bot `trung_binh` hồ sơ trống qua phòng 10 trong 45–65% lượt (đo 20/10: 63,9% ± 1,8, sát trần); bot `hoan_hao` không chết ở Thuồng Luồng trong 20 seed.
- [x] Mọi kịch bản chạm trong `tests/kich_ban/` còn đạt headless ở `--toc=1` và `--toc=4`.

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

- `project.godot` (boot splash: bật ảnh `assets/ui/man/khoi_dong.png`, Cover, nền giấy)
- `export_presets.cfg` (splash Android 12: nền giấy, biểu tượng, nhãn)
- `assets/data/nguoi_choi.json` (`long_khi`: `dap_cach_quai`, `dap_cach_dau_trum`, `dap_o_thoang`, `bat_tu_sau_dap` — đưa số ra dữ liệu, giá trị không đổi)
- `tools/sinh_hinh/kgd_khoi_dong_android.py` (mới)
- `assets/ui/man/khoi_dong_android_trien.png`, `assets/ui/man/khoi_dong_android_chu.png` (mới, + `.import`)
- Không đổi code GDScript: tiêu chí 3–5 đã có sẵn trong `src/core/long_khi.gd`, `src/core/boss/thuong_luong.gd`, `src/view/world_view.gd`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: ảnh chụp giữ lại trong `production/qa/evidence/` (chụp trên Pixel 3) + ghi chú duyệt ở `production/qa/evidence/story-001-evidence.md`. Ở `qa.level: minimal` test tự động là khuyến nghị, không bắt buộc.

**Status**: [x] Ảnh Pixel 3 lượt 4 trong `production/qa/evidence/story-001-loi-choi-mot-ngon/`, duyệt trong `story-001-loi-choi-mot-ngon-evidence.md`

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/lac-long-quan-tru-yeu/story-002-chuong-1-tron.md`

---

## Completion Notes

**Completed**: 2026-10-28 · **Verdict**: COMPLETE WITH NOTES · **Reviewed by**: self, no independent review (solo)

| Tiêu chí | Bằng chứng | Trạng thái |
|---|---|---|
| AC1 đã tay, đọc được ≥ 7 trên Pixel 3 | A4 7/8/7, B4 7/8/8 — `bao-cao/2026-10-28-choi-thu-story001-a4.md`, `-b4.md` | COVERED |
| AC2 hai agent chơi thử độc lập | như trên (4 lượt mỗi agent, 27–28/10) | COVERED |
| AC3 chỗ đáp + bất tử sau đáp | `tests/test_core_m1.gd` (sóng, chỗ đáp); A4: mọi lần đáp ở (120,376), xa đầu trùm; B4: 0 sát thương 1,6–2 s đầu | COVERED |
| AC4 không `boi_vong` sau đáp; hitbox khớp hình | `tests/test_trum.gd`; A4, B4 | COVERED |
| AC5 Long Quân đủ màu, viền nghệ trên trùm | `production/qa/evidence/story-001-loi-choi-mot-ngon/luot4-07-chong-trum-vien-nghe.jpg`, `luot4-08-…` | COVERED |
| AC6 giấy dó thay màn đen | `luot4-01-mo-app-giay-do.jpg` (≈ 1,4 s đen hệ thống rồi giấy dó ≈ 3 s) | COVERED |
| AC7 bot | 600 lượt `--dung-phong=11` 0 `SCRIPT ERROR`; qua phòng 10: 64,4% (seed 1–500), 63,2% (seed 1001–1500) sau cân bằng story 002; `hoan_hao` Thuồng Luồng 20/20 Thường và Ác Mộng | COVERED |
| AC8 kịch bản chạm ×1 và ×4 | 19/19 đạt, khớp mọi giá trị mong đợi `tests/kich_ban/README.md` (28/10) | COVERED |

**Ghi chú (advisory):**
- Sát thương Thuồng Luồng ×1,25 (cân bằng story 002, 28/10) đổi **sau** lượt chơi thử 4; "công bằng khi chết" chấm trên số cũ. Chơi thử chương 1 của story 002 / 007 chấm lại.
- Để story 007 (hoàn thiện), từ A4 + B4: sóng Cú Đáp Rồng chỉ trúng trùm khi trùm ở gần (đầu trùm thường cách chỗ đáp ≈ 250 px); rồng chồng lên trùm thành khối tối, số chồng nhau; vạch son của trùm nhắm chỗ đáp 0,25 s sau khi đáp; vòng đỏ `lan_troi` bị cần điều khiển che; chữ "Né!" bị đạn đè; đi thẳng lên cửa kẹt đá phòng 1–2; phòng 1–2 quá dễ; game mở tiếng Anh khi máy để tiếng Anh; lệnh `anh` đứng hình 2–4 s trên Pixel 3 (công cụ).
- Rung, tiếng thật và độ trễ ngón tay thật: chưa chấm (adb chạm trễ ≈ 0,4 s).
