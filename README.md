# Thánh Gióng — game độc lập (fork từ Lạc Long Quân)

Game độc lập theo concept Thánh Gióng (ưu tiên 1, kỳ 05/12–18/12 ĐÃ DUYỆT).
Lead Engineer chủ trì.

**Trạng thái: ĐÃ FORK 05/12/2026 từ repo `lac-long-quan` HEAD `f841901`**
(clone `--no-local`, mang cả lịch sử + code/test/dữ liệu chương 5 đã kiểm
chứng + sửa `src/main.gd` 24/11 chưa commit ở LLQ). Đang cắt chương 1–4 +
đổi thương hiệu trên nhánh `feat/fork-cat-chuong-1-4`. Repo local tại VM,
chưa push (deploy key GitHub hiện chỉ đọc; khi tới lúc push lần đầu mới báo
Tai tạo repo GitHub + cấp key ghi).

## Quy ước (dự thảo, chốt cùng kỳ)

- Engine: Godot 4.7.2 (cùng LLQ + game-portal; binary tại
  `~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64`).
- Nhánh: `main` luôn build được; nhánh tính năng `feat/<ten>`; merge qua
  review ngắn (CEO/LE), không commit thẳng `main` khi kỳ đang chạy.
- Test: mọi hệ mới phải có test trong `tests/` chạy bằng
  `tests/run_tests.gd` (headless); tiêu chí xong: `run_tests` 0 lỗi +
  `phat_lai` khớp (theo chuẩn docs/11 §6 của LLQ).
- Không commit secret: keystore, `export_credentials.cfg`, `*.keystore`,
  `*.jks`, `*.p12`, `*.mobileprovision` — xem `.gitignore`.
- Không submit store, không đổi kiến trúc lớn khi chưa được duyệt.
- Bạch Đằng / Lạc Hành Ký: TẠM DỪNG — không đụng vào. Không đụng code/hạ
  tầng Examino.
