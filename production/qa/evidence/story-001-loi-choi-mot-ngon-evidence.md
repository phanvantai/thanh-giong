# Story 001 — bằng chứng và duyệt (lượt 1, 27/10/2026)

**Kết luận: CHƯA ĐẠT.** Hai agent chơi thử độc lập trên Pixel 3 (máy ấm, nhiệt 3), chấm theo phiếu `docs/07 §9.7`:

| Agent | Đã tay | Đọc được | Công bằng khi chết | Lỗi chặn |
|---|---|---|---|---|
| A — người mới, lượt đầu, phòng 1–10 | 6 | 6 | 6 | 0 |
| B — người chơi roguelite, trùm phụ + Hóa Rồng | 6 | 7 | 6 | 0 |

Đạt khi ba mục ≥ 7 và 0 lỗi chặn. Báo cáo đầy đủ: `bao-cao/2026-10-27-choi-thu-story001-a.md`, `bao-cao/2026-10-27-choi-thu-story001-b.md` (ảnh trong các thư mục `anh-…` cùng tên).

## Theo tiêu chí

| # | Tiêu chí | Kết quả lượt 1 |
|---|---|---|
| 1 | Agent chơi thử ≥ 7/10 đã tay và đọc được | **Chưa đạt** (6/6 và 6/7) |
| 2 | Hai agent chơi thử thay chủ dự án | Đã chạy; chưa đạt |
| 3 | Chỗ đáp sau Hóa Rồng | **Chưa đạt**: B — cả 3 lần đáp ở phòng trùm đều vào góc/hốc phòng; phòng 7 bị trúng đòn 0,9–1,4 s sau khi đáp lúc còn nhấp nháy. A — đáp cạnh quái còn sống, mất ~30 máu trong 6 s. Khoảng cách tới đầu trùm (130–220 px) và tới quái (~60 px) lúc đáp thì đạt |
| 4 | Trùm không bắn `boi_vong` sát chỗ đáp 2 s | Đạt (B), nhưng chưa gặp ca đầu trùm trong 80 px |
| 5 | Long Quân luôn rõ khi chồng lên trùm | Đạt (B, bot 25–31 s) |
| 6 | Không còn màn đen 6–7 s | Đạt một phần: ảnh `khoi_dong_1…6.png` — khung tối < 1 s, rồi splash giấy dó (triện, "Trừ Yêu", "đang in…" đúng dấu), vào phòng 1 sau ~1,5 s (máy nguội). Splash hệ thống Android: có trong APK, **chưa thấy trên ảnh** |
| 7 | Bot | 0 `SCRIPT ERROR`; `trung_binh` qua phòng 10: 65,0% (seed 1–100), **66,0% (1–200), vượt trần 65%**; `hoan_hao` 0 lần chết ở Thuồng Luồng (20 seed) |
| 8 | Kịch bản chạm | 13/14 đạt; `chon_the_nut.txt` hỏng từ trước do bộ thẻ M2, chuyển sang story 002 |

## Việc sửa cho lượt 2 (theo mức độ)

1. **Chỗ đáp**: không chọn góc/hốc phòng; đáp gần chỗ rồng kết thúc nếu an toàn (B: hiện rồng biến mất rồi người chơi hiện ở góc xa → mất cao trào, góc thành chỗ trốn quá mạnh). Kiểm vì sao bất tử thực tế ~1,0 s chứ không phải 1,5 s.
2. **Sạch phòng không có tín hiệu** (A: lạc ~4 phút sau phòng 1): cửa mở phải thấy rõ (đổi hình cửa, mũi tên, tiếng chiêng). Kiểm vì sao phòng 1 với hồ sơ mới không ra thẻ kỹ năng.
3. **`boi_vong` không báo trước** (B): đứng ô đầu mất 8–24 máu trong 7–11 s, không rõ nguồn.
4. **Số sát thương thường quá nhỏ** trên màn 6" (A).
5. **Tương phản**: hang tối phòng 9 (A); cầu gai đen trên cát phòng 7 trông như bẫy/đạn (B).

Ngoài phạm vi story 001: chưa có hướng dẫn điều khiển cho hồ sơ mới → story 004 (phòng 0 hướng dẫn).

## Duyệt

Chưa duyệt — lượt 1 chưa đạt. Âm thanh chưa chấm được (quay màn bằng adb không có tiếng).

---

# Lượt 2 (27/10/2026, máy nguội, nhiệt 0)

**Kết luận: CHƯA ĐẠT** (đã tay vẫn 6 ở cả hai), tiến bộ rõ.

| Agent | Đã tay | Đọc được | Công bằng khi chết | Lỗi chặn |
|---|---|---|---|---|
| A2 — người mới | 6 | 7 (từ 6) | 6 | 0 |
| B2 — người chơi roguelite | 6 | 8 (từ 7) | 7 (từ 6) | 0 |

Báo cáo: `bao-cao/2026-10-27-choi-thu-story001-a2.md`, `-b2.md`.

## Đã sửa ở lượt 2 và kết quả
- Chỗ đáp: luật hốc / góc mới (dò thẳng 3 ô, ≥ 2 hướng chặn) + dư 16 px quanh đầu trùm (`long_khi.dap_goc_*`, `dap_cach_dau_du`). Hết "luôn góc trên trái"; **còn** 2/4 lần đáp vào hốc (phòng 7 seed 4 ô (3,12); phòng trùm seed 7 ô (12,24)) — chưa rõ vì sao.
- Bất tử 1,5 s sau khi đáp: **không có lỗi** (A, B đo lại theo giờ trong game: trúng ở 1,50 s do viên đạn đè sẵn lên người chơi).
- `boi_vong` có vạch báo 0,6 s: đạt (B); đứng ô P 7–11 s không còn mất máu.
- Cửa mở có vầng nghệ + mũi tên: tìm lối ra từ ~4 phút còn ~15 s (A).
- Số sát thương 16 / 22 / ~33 px: đọc rõ (A, B).
- Nền HD phòng trùm phụ + c1_10–12: đạt (A, B).

## Việc cho lượt 3
1. Chỗ đáp vẫn vào hốc 2/4 lần (B) — tìm nguyên nhân.
2. Hết bất tử mà viên đạn đè sẵn trúng ngay (B, nhỏ nhưng thấy bất công) — gỡ đạn đè người lúc hết bất tử.
3. Đã tay 6: hết Hóa Rồng thiếu cao trào; chưa thấy "Né!" lần nào; phòng 1 tự sạch trong 9 s khi chưa chạm; trùm phụ đánh lâu, lặp (bot giỏi chưa thắng sau 85 s).
4. Vào phòng 2 mất 6 máu trong ~3 s đầu (A).
5. Đường tới cửa phòng 1 bị xương cá voi + đá mỏ neo chắn; mũi tên đè lên mỏ neo (A).
6. Hang tối phòng 9 khó thấy quái nhỏ; cầu gai đen phòng 7 trông như bẫy (A, B); 2–3 vạch cùng hướng chập thành một dải (B).

---

# Lượt 3 — cài đặt (27/10/2026), chờ chơi thử

Theo `bao-cao/2026-10-27-de-xuat-luot3-story001.md` (game-designer), đo nền `bao-cao/2026-10-27-luot3-do-nen.md`.

| Việc | Kết quả |
|---|---|
| T1 Cú Đáp Rồng | Sóng nổ tại chỗ đáp, 64 px, ×4, xóa đạn trong bán kính; khựng 80 ms, rung màn 4 px, rung máy 30 ms, vòng nước 0,25 s |
| T6 chỗ đáp | Phòng 7 seed 4: không phải hốc (người chấm đọc nhầm lưới). Phòng trùm seed 7: ô góc gần nhất không phải hốc ≥ 3 phía → (14, 18) thay (12, 24) |
| T2 "Né!" | 16 px xanh ngọc viền mực + vòng chớp; `tests/kich_ban/ne_sat.txt`; đo nền trung vị 1 lần né / phòng → giữ `dem_ne` 6 |
| T3 trùm phụ | Mở đầu chỉ đòn A 20 → 12 s. **Giữ máu 1.200** (đo nền: trung vị trận 59,7 s đã giữa 45–75 s; giảm máu chỉ làm dễ thêm). Cờ `--the-tu-dong` cho thẻ khi vào thẳng phòng N |
| T4 | `day_lui` 3 → 4; nhật ký âm `AM <id> t=` ở bản dev. Test riêng từng hàng 02 §12: dời sang story 007 |
| T5 | Phòng 1–4 quái thêm 1,0 s mới ra đòn đầu; mẹo phòng 1 lượt đầu; mũi tên cửa không đè ô chặn; hang tối `c1_05` `toi` 0,55 → 0,75 |
| Phát lại | Ghi lại 3 bản (`m0b_c1`, `m1_c1`, `m2_c1`), mỗi bản 3 lần cùng băm |

**Đo lại (headless):** `trung_binh` 200 seed qua phòng 10 **76,5%** (nền 71,5%; trần M1 65% — **tiêu chí 7 chưa đạt**, cân bằng chương 1 làm ở story 002/003 theo mục tiêu M2); trận Thuồng Luồng trung vị 61,8 s; `hoan_hao` 0/20 chết (Thường 71,5 s, Ác Mộng 108,4 s).

**Test:** 476 test, 35 lỗi — chỉ lỗi đã biết (`test_hinh_man` 34 → story 004, `test_spawner_budget` 1 → story 002), 0 SCRIPT ERROR.
