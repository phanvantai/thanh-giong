# Phương án repo mới — game Thánh Gióng

Soạn 02/12/2026 (Lead Engineer) cho dự thảo kỳ 05/12–18/12. Chưa có code
game; repo mới chỉ là khung xương local tại VM (`~/workspace/repos/thanh-giong/`).

## 1. Điểm xuất phát: chương 5 Gióng đã làm xong trong repo `lac-long-quan`

Đối chiếu lại ngày 02/12 tại HEAD `f841901` (không đổi từ 28/11):

- Trùm Yêu Khói Binh: `src/core/boss/yeu_khoi_binh.gd` 459 dòng, đầy đủ
  (4 bụi tre, Tre Ngà 7 s, `bot_goal` đã nối, sự kiện `TRE_NGA_TAKEN`,
  3 pha, Ác Mộng) — commit `c6a173f` (04/11).
- Dữ liệu chương 5 đầy đủ: `assets/data/chuong.json` (10 sơ đồ `c5_01`–`c5_10`,
  `c5_phu`, `c5_tru`), `assets/data/trum/yeu_khoi_binh.json` +
  `chau_chau_chua.json`, `thanh_giong` trong `assets/data/nguoi_choi.json`,
  4 tranh `t13`–`t16`, thành tựu `tt29`–`tt31`, nhạc `nh_c5` (96 BPM, 32 ô).
- Cân bằng bằng bot xong 04/11 (`bao-cao/2026-11-04-can-bang-c5-1.2.md`):
  thắng Thường 28,5% (tiêu chí 25–35%), phòng chết trung vị 12 (11–14),
  trùm phụ 60,5 s (45–75 s), trùm 116,1 s (90–150 s), Tre Ngà trung vị 8,5
  (≥ 3), Ác Mộng 42,0% (30–45%). Chỉ 1 mục chưa đạt: Gióng thắng hơn Long
  Quân cùng chương 5 là +9,5 điểm (tiêu chí lệch ≤ ±8).
- Kiểm chứng lại hôm nay (Godot 4.7.2 headless, repo không đổi):
  `test_chuong_5` 22 test / 705 kiểm tra / 0 lỗi; `test_trum_c5` 10 test /
  70 kiểm tra / 0 lỗi; `test_mo_khoa_c5` 16 test / 151 kiểm tra / 0 lỗi.
  **Tổng: 48 test, 926 kiểm tra, 0 lỗi.**
- Nhưng: chương 5 vẫn đang **tắt mặc định** — `project.godot`
  `tinh_nang_beta="1.1"` (chỉ 1.1 được ghi là đã phát hành; 1.2 bật thử qua
  Cài đặt → chạm 7 lần vào dòng Phiên bản). Bật chính thức = thêm `"1.2"`
  vào setting đó + build phát hành.
- Chưa đánh giá: docs/11 §6 tiêu chí 4 (chơi thử trên Pixel 3 + AAB ≤ 150 MB)
  — cần Tai chơi thử trên máy.

**Kết luận:** bracket Gióng ~1,5–2,5 tuần (xác nhận 25/11) đã **lỗi thời** —
nó tính như thể chương 5 chưa được làm, trong khi bản 1.2 đã merge vào
`main` từ 04/11 (PR #1, merge `7d42bd2`). Việc còn lại cho hướng "chương 5
của LLQ" chỉ là bật cờ + xử lý 1 lệch cân bằng nhỏ + kiểm Pixel 3/AAB.

## 2. Hai phương án cho "game mới, repo mới" (quyết định của Tai 01/12)

### A. Fork repo `lac-long-quan` → repo mới (KHUYẾN NGHỊ)

- Cách làm: `git clone --no-local lac-long-quan thanh-giong` (mang cả lịch
  sử + toàn bộ code/test/dữ liệu đã kiểm chứng), đổi tên project + package
  id (**`studio.boolery.thanhgiong` / tên hiển thị "Thánh Gióng" — Tai ĐÃ
  CHỐT 04/12 08:29**, theo đề xuất LE), đổi màn hình đầu /
  tên game / listing, quyết định số phận chương 1–4 (giữ làm nội dung mở
  rộng, hay tách ra để game chỉ có Gióng + nhẹ pck).
- Kế thừa: khung roguelite theo phòng, bot + `bot_goal`, boss Yêu Khói
  Binh, dữ liệu chương 5, 48 test chương 5, nhạc `nh_c5`, hệ beta.
- Bracket còn lại: **~2–4 ngày** (fork + đổi thương hiệu + kiểm toàn bộ test
  + build thử), chưa tính art/listing store và thời gian chờ App Review.
- Rủi ro: repo fork mang cả 562 MB (assets + lịch sử); cần dọn `.godot/`
  (112 MB, sinh lại được) và ảnh dẫn chứng trước khi push lần đầu.
  Cần Tai tạo repo GitHub + cấp key ghi khi tới lúc push.

### B. Project Godot mới hoàn toàn (kiểu game-portal)

- Cách làm: project mới, copy có chọn lọc hệ từ LLQ (World/bot/boss…).
- Bracket: **~4–6 tuần** — dựng lại khung phòng, tích hợp bot + trùm,
  cân bằng lại bằng bot từ đầu. Bracket ~1,5–2,5 tuần KHÔNG áp dụng.
- Không khuyến nghị: làm lại việc đã có sẵn và đã kiểm chứng.

## 3. Câu hỏi cần CEO/Tai chốt cùng dự thảo kỳ (không phải việc LE tự quyết)

1. **Chọn phương án A hay B?** (LE khuyến nghị A.)
2. Nếu A: **chương 1–4 trong game mới giữ hay tách?** Giữ = game đầy đủ
   5 chương ngay từ đầu (nặng pck, nhiều nội dung); tách = game chỉ có
   Gióng (nhẹ, tập trung, nhưng phải làm lại màn mở đầu/hướng dẫn).
3. **Tên repo GitHub + package id — ĐÃ CHỐT 04/12 08:29 (Tai):**
   `thanh-giong` / `studio.boolery.thanhgiong` / "Thánh Gióng" (phương án
   (a) LE đề xuất). Áp dụng khi rebrand ngày 1 fork (05/12).
4. Lang Liêu (chương 6) làm tiếp trong repo mới này (thành chương 2 của
   game Gióng) hay ở lại LLQ? Bracket Lang Liêu không đổi theo cả hai
   hướng (xem §4).

## 4. Lang Liêu — bracket giữ nguyên

- Đối chiếu 02/12: **không có code/dữ liệu chương 6 nào trong repo**
  (grep `lang_lieu` = 0 kết quả) — Lang Liêu vẫn là việc mới hoàn toàn.
- Bracket **~1–2 tuần (sát trần trên) + đệm 1–2 ngày** (xác nhận 28/11):
  4 minigame 4–6 ngày (đường găng, tái dùng chỉ ~20–30%), bản đồ 4 mùa
  2–3 ngày, judging 2–3 ngày, cảnh mộng + tranh + Thư Tịch 2–3 ngày,
  tích hợp 2–3 ngày. Prototype gói bánh ngày 1–2 của kỳ, tiêu chí
  pass/fail do design + R&D chốt trước.
- Quyết định pck **ĐÃ CHỐT (Tai, 02/12 11:06): ≤ +10 MB** (2 nền full mới
  được phép) — art chương 6 vẽ theo trần này.

## 5. Quy ước nhánh / test (áp dụng khi kỳ được duyệt)

- Nhánh: `main` luôn build được; tính năng trên `feat/<ten>`; merge sau
  review ngắn. Không commit thẳng `main` giữa kỳ.
- Test: hệ mới phải có test trong `tests/`, chạy headless bằng
  `tests/run_tests.gd`; tiêu chí xong theo chuẩn docs/11 §6 (0 lỗi,
  `phat_lai` khớp, bot trong khoảng, không thiếu khóa dịch, không từ cấm).
- Godot 4.7.2; binary VM: `~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64`
  (không có trên PATH — gọi đường dẫn đầy đủ).
- Không commit secret (xem `.gitignore`); không submit store khi chưa duyệt.

## Fork log

- **05/12/2026:** fork thực hiện — `git clone --no-local` từ repo
  `lac-long-quan` tại HEAD `f841901` (không đổi từ 28/11), kèm sửa
  `src/main.gd` 24/11 chưa commit ở LLQ (đồng bộ lát cắt overlay/HUD theo
  tiêu đề lượt Luyện trùm, code generic dùng cho cả trùm c5). Tai chốt
  phương án A (fork chỉ lấy chương 5) 02/12; package id
  `studio.boolery.thanhgiong` / tên hiển thị "Thánh Gióng" chốt 04/12;
  Tai cho phép tiếp tục xử lý repo đã fork 05/12 10:31 (đóng ESCALATIONS
  #13). Việc cắt chương 1–4 + đổi thương hiệu làm trên nhánh
  `feat/fork-cat-chuong-1-4` theo checklist
  `~/workspace/boolery-org/agents/lead-engineer/checklist-fork-giong-2026-12-03.md`.
