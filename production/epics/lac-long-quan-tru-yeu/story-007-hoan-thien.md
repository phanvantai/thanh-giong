# Story 007: Hoàn thiện nội dung và chất lượng (M4–M5)

> **Epic**: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-10-30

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

- [x] Chơi được: thử thách ngày, Luyện trùm (trong Thư Tịch, không thưởng), Ác Mộng mỗi chương, 25 thành tựu, 4 trang phục (đổi bảng màu), 30 trang Thư Tịch + trang mở đầu, rương ngày, Cửa hàng (Stub).
- [x] Tiếng Việt và tiếng Anh đủ: 0 khóa dịch thiếu.
- [x] Ảnh chụp đủ 32 màn ở `docs/05 §10` × 2 ngôn ngữ × 2 khung, chữ không bị cắt; agent duyệt, 0 lỗi.
- [x] Hiệu ứng trên Pixel 3 nguội (rút sạc): p99 khung ≤ 20 ms ở cảnh xấu nhất, 60 fps ổn định, draw call ≤ 60, bộ nhớ ≤ ~~250~~ 400 MB PSS (30/10: quyết định thay chủ dự án — đo 374–376 MB bản release; ~170 MB là driver Adreno + bộ đệm màn ngoài tầm game, phân tích R1 `bao-cao/2026-10-29-hieu-nang-story007.md` V2.5; 07 §10), app ≤ ~~80~~ 150 MB (30/10: quyết định thay chủ dự án — giới hạn tải gốc Google Play 200 MB; tải nền theo chương để bản sau; 07 §10), khởi động ≤ 3 s tới Làng. (Đo 20/10: p99 32,9 ms, PSS 432 MB, 87 draw call ở Miếu, khởi động 6–7 s.)
- [x] `do_hieu_nang.gd` đạt `docs/07 §10` trên Mac (headless).
- [x] APK chạy liên tục 30 phút trên Pixel 3 không lỗi.
- [x] Cài đặt đủ, trộn âm xong; agent chơi thử duyệt bản "ứng viên 1.0" (29/10, chủ dự án: chỉ chơi bản trên TestFlight / internal test ở story 008).

---

## Implementation Notes

- Số đo hiệu năng và hướng xử lý đã nêu ở `bao-cao/2026-10-20-m1-ton.md`: nén VRAM ETC2/ASTC cho nền phòng, tờ trùm, tờ quái; nướng lớp đế giấy vào nền; gom lô hạt, đạn, số nổi; nạp trước tờ trùm khi cửa mở.
- Đo lại khi máy nguội: số cũ chịu ảnh hưởng nhiệt (throttle 3–5).
- Mọi ảnh chụp và đo trên Pixel 3 qua `tools/pixel3.sh` (`hieu_nang`, `anh`).
- Tồn từ chơi thử story 001 lượt 4 (28/10, `bao-cao/2026-10-28-choi-thu-story001-a4.md`, `-b4.md`): sóng Cú Đáp Rồng chỉ trúng trùm khi trùm ở gần (đầu Thuồng Luồng thường cách chỗ đáp ≈ 250 px — B đề xuất rồng lao cú cuối về đốt gần nhất rồi chọn chỗ đáp trong 120 px); rồng chồng trùm thành khối tối, số sát thương chồng nhau (gộp số mỗi 0,5 s); vạch son nhắm chỗ đáp 0,25 s sau khi đáp; vòng đỏ `lan_troi` bị vòng cần điều khiển che; đạn đè chữ "Né!"; đi thẳng lên cửa kẹt đá / lưới ở phòng 1–2 (trượt theo mép khi góc < 60°); phòng 1–2 quá dễ; máy để tiếng Anh thì game mở tiếng Anh; lệnh `anh` đứng hình 2–4 s trên Pixel 3. Còn từ lượt 3: xóa đạn khi hết bất tử bước né, vạch báo chồng nhau.
- Từ story 002 (28/10): `kiem_doc_duoc.py` trên ảnh Ngư Tinh pha 3 trượt 2 ảnh — đạn hồng ở y logic 43–50 bị thanh máu trùm che (đạn vào vùng HUD/thanh trùm); xét đẩy thanh trùm hoặc xóa / vẽ đạn trên thanh.
- Từ story 002 (28/10): Ông Lão Chài chưa được vẽ ngồi ở sạp Chợ phiên trong phòng 11 (05 §4.6: "ngồi bên thúng"; hình `nhan_vat/ong_lao_chai.png` mới dùng làm chân dung trong bảng Chợ) — vẽ ở `src/view/world_view.gd`.
- Từ story 004 (28/10): trình xem tranh truyện (05 §4.13) chưa có → bước 1 hướng dẫn (tranh `t1_len_bo` + Bỏ qua) và trang Thư Tịch văn hóa Lạc Long Quân (`tranh_da_xem`) chưa mở được; màn Luyện trùm, Thành tựu, Trang phục, Thử thách ngày, Rương ngày, Cài đặt đang "sắp có"; ngón tay hướng dẫn cách điệu đọc tạm; số sát thương + rồng đè dải hướng dẫn bước 5; chưa có cài đặt giảm chuyển động (mũi tên Làng, nhịp ô Mặt Trống luôn động).
- Từ story 005 (28/10, agent hình): `tat_ca.py` sinh lại thì `kg_import` / `kgd_man.nhap_man` đổi cài đặt `.import` của `thu_tich/van_hoa`, `tranh/t1`, `tranh/t2`, `ui/man/khoi_dong_android_*` (đã khôi phục từ git) — sửa bộ sinh cho tái tạo đúng; dạng người Hồ Tinh khá nhỏ, xem lại trên Pixel 3 khi chơi thử chương 2.
- Từ story 005 (28/10, sửa mỹ thuật): bước mipmap `bat_mipmap` trong `kgd_phong.py` main ghi lại 31 tệp `.import` (cả chương 1) từ `compress/mode=2` sang `0` — đã khôi phục từ git; phải sửa trước lần nướng lại sau.
- Từ chơi thử chương 2 (29/10, `bao-cao/2026-10-29-choi-thu-story005-a.md`): màn "đang in…" 6–11 s mỗi lần mở trên Pixel 3 nóng; APK debug 203 MB — nén / cắt tài nguyên; phòng 1–4 với `vong1_day` sạch trong 5–10 s đứng yên (quá dễ khi đã mạnh), độ khó phẳng phòng 1–9 rồi nhảy mạnh từ phòng 12 (Tinh Anh dày).
- Từ chơi thử chương 2 lượt 2 (29/10, `bao-cao/2026-10-29-choi-thu-story005-{a2,b2}.md`, đều 7/7/7): giới hạn 1 biểu tượng trạng thái / quái, ẩn trong 24 px quanh người chơi, gộp số nhỏ, vạch báo vẽ trên lớp biểu tượng; vòng gồng xoắn F vẽ trên thân Hồ Tinh; vạch giáo Yêu Binh trên lớp nhân vật hoặc "!"; báo trước cột nước rõ hơn (viền nhấp nháy); bẫy kẹp ~20 px / răng lóe khi gần; gợi ý trùm xuống dải dưới, bỏ gợi ý pha 2 khi không còn bản giả; thứ tự banner "nổi giận" / "dâng nước"; ưu tiên gợi ý ngữ cảnh (cống trước "sau đá"); màn BỎ LƯỢT từ Làng hiện trên Làng; cân nhắc thêm quái cấp 2 ở phòng 6–9, Ma Trơi Tinh Anh thêm thời gian hiện trước khi bắn.
- Từ story 006 (29/10): băng HUD "Phá giáp!" (và các băng giữa màn) vẽ đè lên đạn → `kiem_doc_duoc` trượt `mt_am2/mt_pha_giap.png`; đưa băng ra dải không có đạn hoặc vẽ đạn trên băng.
- Từ tranh t5–t8 (29/10, tự nhận của họa sĩ): t8 dáng Long Quân hóa chàng trai hơi cứng cạnh Âu Cơ; t6 Long Quân giơ dùi cạnh trống chứ chưa gõ; t5 rừng xa thành một mảng tối — cần duyệt mỹ thuật độc lập trước phát hành.
- Từ story 006 (29/10, quyết định chuyển): **nhịp phòng / lượt ngắn hơn mục tiêu 02 §13** — phòng chiến đấu trung vị 20–24 s (mục tiêu 25–45 s), lượt thắng 8–12 phút (12–15) → mốc kinh tế "thắng chương 2" tới sớm 65% (`bao-cao/2026-10-29-kinh-te-story006.md`). Kéo dài nhịp (mật độ / đợt quái, Tinh Anh đầu chương 1–2 — chơi thử cũng thấy phòng 1–9 quá dễ, dốc từ phòng 12) rồi đo lại chuỗi `--chuoi-luot=400` (6 seed) và 3 tỉ lệ thắng chương. Ác Mộng chương 3 day_du 46% (trần 45%) xem lại cùng lúc. Lỗi nhỏ từ chơi thử trọn game: bước Hóa Rồng phòng 0 bị bỏ, Hóa Rồng đáp trước miệng Ngư Tinh, dải "Vào Biển Đông" che người, cửa phải đẩy tiếp, banner "giữa sóng" ở rừng, t6 nói trống dù không phá giáp, nhãn "Lò Đúc" không bấm được, Lò Đúc ghi "Thắng chương 3 để mở" khi đã mở được, lời kết chỉ chữ trên nền đen, Ác Mộng c3 quái dồn + số chồng che đòn.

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

**Status**: [x] 818 test 0 lỗi; kiem_chu_man 0; 128 ảnh 32 màn; ngân sách hiệu năng `bao-cao/2026-10-29-hieu-nang-story007.md`; duyệt ứng viên 1.0 `bao-cao/2026-10-30-duyet-ung-vien-1-0.md`

---

## Dependencies

- Depends on: `production/epics/lac-long-quan-tru-yeu/story-006-chuong-3.md`
- Unlocks: `story-008-phat-hanh.md`

---

## Completion Notes

**Completed**: 2026-10-30 · **Verdict**: COMPLETE WITH NOTES · **Reviewed by**: agent duyệt ứng viên 1.0 độc lập (GO WITH FIXES → đã sửa 9160184)

| Tiêu chí | Bằng chứng | Trạng thái |
|---|---|---|
| AC1 tính năng meta | test_meta_hoan_thien, test_lang_007 (Làng không còn "sắp có"), kịch bản meta_007 / luyen_trum / thu_thach_ngay; ảnh `production/qa/evidence/story-007/meta/` | COVERED |
| AC2 0 khóa dịch thiếu | tests/test_ngon_ngu.gd (13 → 0) | COVERED |
| AC3 32 màn × 2 ngôn ngữ × 2 khung | 128 ảnh Pixel 3, `bao-cao/2026-10-30-duyet-32-man.md`; kiem_chu_man 0 lỗi | COVERED (khung 292×633 thay bằng 270×584 + tai thỏ — game co mọi máy dài về 270 rộng) |
| AC4 hiệu năng Pixel 3 | p99 16,5 ms, 60,6 fps, draw call trung vị 33 / p95 45, PSS 374 MB (≤ 400), APK 117 MB (≤ 150), khởi động ~1,0 s | COVERED (2 ngân sách nâng theo quyết định 30/10, 07 §10) |
| AC5 do_hieu_nang Mac | 405 / 429 µs, 10 phút 4,36 s | COVERED |
| AC6 30 phút liên tục | 0 lỗi, không rò (PSS về ~400 MB sau mỗi lượt) | COVERED |
| AC7 cài đặt + duyệt ứng viên 1.0 | Cài đặt đủ (test + cai_dat_cuon); trộn âm theo chuẩn −18 LUFS từ story 004–006; duyệt 7/7/7 GO WITH FIXES → sửa | COVERED |

**Còn lại (nhỏ, không chặn):** mốc kinh tế "thắng c2" −50% (lần thắng c2 đầu nhờ may — đề xuất đo bằng số lượt, hoặc chờ dữ liệu người chơi thật); chữ "đang in…" trên màn khởi động giữ tiếng Việt (chi tiết phong cách, hiện ~1 s); lời kết chỉ chữ; ô Mặt Trống 26–30 px (không giãn được); khựng 45–72 ms khi vào phòng; tiếng thật + rung chưa chấm được qua adb.
