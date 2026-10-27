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
