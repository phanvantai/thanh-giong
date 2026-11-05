# Checklist chơi thử 1.1 "Bọc trăm trứng" trên Pixel 3 — cho chủ dự án (04/11/2026)

Bản này để chủ dự án tự kéo code, build trên Mac và chơi trên Pixel 3 để chốt 1.1 (docs/10 §10 tiêu chí 7: hình trên máy và AAB **NOT ASSESSED**
tới buổi này). Phần kiểm được trong container (bot, test, kịch bản headless, `.pck`) đã chạy; số ở `bao-cao/2026-11-04-can-bang-c4-1.1.md`.
Chấm theo phiếu `docs/TESTING.md` §4 (0–10, **đạt khi ba mục ≥ 7 và 0 lỗi chặn**), như các buổi trước (`bao-cao/2026-10-29-choi-thu-tron-game-a.md`).

## 0. Trước khi build

```bash
git pull                                     # nhánh 1.1 (xem hash trong báo cáo QA)
GODOT --headless --path . --import           # có hình / âm c4 mới (vài phút lần đầu)
GODOT --headless --path . -s res://tests/run_tests.gd    # dòng cuối "N test, M kiểm tra, 0 lỗi"
GODOT --headless --path . -s res://tools/phat_lai.gd     # mọi bản ghi c1–c3 "khớp" (docs/10 §10 #1)
```
`GODOT` = `/Applications/Godot.app/Contents/MacOS/Godot`. **Chỉ `--headless` trên Mac**, không mở cửa sổ (`.claude/rules/llq-project-overrides.md` §1).

## 0b. Bản mở rộng là TÍNH NĂNG BETA — mặc định TẮT (docs/10 §11)

Bản build không cờ chạy y như 1.0 (3 chương, 30 trang Thư Tịch, 25 thành tựu). Cách bật:

| Cách | Làm gì | Ghi chú |
|---|---|---|
| Trong game (mọi bản, kể cả release) | **Cài đặt → nhóm Giới thiệu → chạm 7 lần liên tiếp vào dòng "Phiên bản …"** (mỗi lần cách ≤ 1,5 s) | Hiện thông báo + dòng chàm "Tính năng beta: BẬT — chương 4 Phong Châu". Chạm 7 lần nữa để tắt. Lưu trong hồ sơ (`cai_dat.beta`); "Xóa dữ liệu" đưa về tắt |
| Cờ thử (máy tính / bản debug qua pixel3.sh) | `--beta` bật · `--beta=0` tắt | `--chuong=4` tự bật. Cờ thắng thiết lập trong hồ sơ |
| Bật sẵn cho mọi bản build | `project.godot` › `[llq]` `tinh_nang_beta=true` | Chỉ đổi khi chốt phát hành 1.1 |

## 1. Build, cài, chạy trên Pixel 3 (BUILD.md §6.1, `bao-cao/choi-thu/PIXEL3.md`)

```bash
tools/pixel3.sh giu chu-du-an 90                          # giữ máy (dùng chung)
LLQ_P3=chu-du-an tools/pixel3.sh choi --lang --ho-so=res://tests/ho_so/day_du.json --beta   # build APK debug + cài + mở ở Làng
LLQ_P3=chu-du-an tools/pixel3.sh chay --kich-ban=res://tests/kich_ban/c4_au_co_phong1.txt --seed=5 --chuong=4 --phong=1 --long-khi=94 --bat-tu
LLQ_P3=chu-du-an tools/pixel3.sh doi                      # chờ app tự thoát, in các dòng KIỂM
LLQ_P3=chu-du-an tools/pixel3.sh lay_anh production/qa/evidence/1.1-bo-trung/c4_au_co/
tools/pixel3.sh tha chu-du-an                             # LUÔN trả máy
```
Đã cài bản mới thì chỉ cần `chay` (vài giây). `chay` không cờ = chơi như người thật (hồ sơ thật, không cờ kiểm thử).
Chỉ đụng gói `studio.boolery.laclongquan`; không gỡ / xóa `com.example.tayson`, `studio.boolery.bachdang`.

## 2. Tới chương 4 nhanh

| Cách | Cờ | Ghi chú |
|---|---|---|
| Đường người chơi (có tranh t9 → t10) | `--lang --ho-so=res://tests/ho_so/day_du.json --beta` → Lên đường → thẻ IV Phong Châu → VÀO | `day_du` đã thắng chương 1–3 nên chương 4 mở (docs/10 §4 #3). Hồ sơ mạnh nhất (Mặt Trống đủ, vũ khí cấp 5) — chương 4 Thường sẽ dễ |
| Hồ sơ chuẩn cân bằng | thêm `--ho-so=res://tests/ho_so/giua_game.json --chuong=4` | Hồ sơ bot đo 32,0% Thường. `giua_game` chưa thắng chương 3 nên đi qua Chọn chương thì chương 4 còn khóa; cờ `--chuong=4` vào thẳng |
| Vào thẳng một phòng | `--chuong=4 --phong=N [--the-tu-dong]` | **Cờ có sẵn** (`src/main.gd`, `--chuong` + `--phong`); `--the-tu-dong` cho N−2 thẻ như người thật (phòng 10 = 8 thẻ, phòng 20 = 18) |
| Ngạc Ngư | `--chuong=4 --phong=10 --the-tu-dong --het-sau=0 --seed=3` | trùm phụ |
| Giao Long | `--chuong=4 --phong=20 --the-tu-dong --het-sau=0 --seed=3` | trùm |
| Ác Mộng | thêm `--do-kho=ac_mong` | nhuộm đêm + đòn thêm (Ngạc Ngư D đớp hai lần, Giao Long E cắn hai lần) |
| Tiếng Anh | thêm `--ngon-ngu=en` | |

## 3. Kịch bản chạm mới (đã đạt phần `kiem` headless, `--toc=4`, 04/11)

| File | Cờ | Ảnh (`lay_anh`) |
|---|---|---|
| `c4_au_co_phong1.txt` | `--seed=5 --chuong=4 --phong=1 --long-khi=94 --bat-tu` | `c4_p1_dau`, `c4_p1_tien_khi_day`, `c4_ao_long_tien`, `c4_canh_ha` |
| `c4_long_vu.txt` | `--seed=5 --chuong=4 --phong=4 --bat-tu` | `c4_long_vu_truoc`, `c4_long_vu_sau` (phòng 1 không có quái bắn nên không có "Né!") |
| `c4_giao_long.txt` | `--seed=5 --bat-tu --chuong=4 --phong=20 --het-sau=0 --ky-nang=<12 thẻ như trum_moc_tinh>` | `c4_giao_long_dau`, `c4_chum_sang`, `c4_hinh_rong`, `c4_chum_2_sang`, `c4_hinh_rong_2` |
| `c4_tranh.txt` | xem đầu file | t9, t10 (VÀO chương 4), t11, t12, `ket_2` (thắng Giao Long) |

Cờ đầy đủ chép ở đầu mỗi file. Ảnh để vào `production/qa/evidence/1.1-bo-trung/<tên>/`.

## 4. Điều cần cảm nhận và chấm

Ghi **Có / Chưa / Lỗi** + một câu cho mỗi dòng.

| # | Hạng mục | Câu hỏi | Chỗ xem |
|---|---|---|---|
| 1 | Âu Cơ đã tay? | 85 máu, chạy 80 px/s, hitbox 4 px: đi–dừng–bắn có mượt như Long Quân không? Có thấy "mỏng" quá không? | chương 4 phòng 1–4 chơi tay |
| 2 | Tiên Khí | Thanh Tiên Khí thay Long Khí đọc được; đầy thì biết là chạm đúp được | HUD, `c4_p1_tien_khi_day` |
| 3 | Lông Vũ đọc được? | Mỗi "Né!" thấy một chiếc lông bay tìm quái; lông **không** lẫn với đạn địch (màu, cỡ) | `c4_long_vu_sau`, chơi tay phòng 4+ |
| 4 | Áo Lông Tiên | Hình là **áo lông chim xòe** (không phải cánh bướm / chuồn — docs/10 §4 #9); đi bộ, không bay; lông tự bắn; Cánh Hạ kết có cao trào, xóa đạn | `c4_ao_long_tien`, `c4_canh_ha` |
| 5 | Chum mực dễ hiểu? | Lần đầu vào Giao Long có biết phải chạm chum đang sáng không (mẹo "Chạm chum mực đang sáng…")? Chum sáng có nổi trên nền cát? | `c4_chum_sang`, chơi tay |
| 6 | Hình Rồng | Biết mình đang mang Hình Rồng (hình trên người, thời gian 7 s); Giao Long nổi lên thấy rõ là "đánh được mạnh hơn" | `c4_hinh_rong` |
| 7 | Giao Long lặn / nổi rõ? | Lúc lặn (×0,5) mờ trong khe nước, lúc nổi (×1,5) rõ hẳn; không nhầm đốt với nền | cả trận |
| 8 | Đòn báo trước | Mọi đòn > 15 sát thương có vạch / vòng ≥ 0,6 s: Rình cắn (vòng 0,8 s), Sóng (dải 0,7 s), Trườn lên bờ (vạch 0,8 s), Ngạc Ngư Đớp bờ / Quẫy đuôi (0,6 s); Rắn Suối vạch 0,6 s | chết lần nào ghi đòn nào |
| 9 | Nhuộm nền c4 | 10 sơ đồ dùng lại nền c3 nhưng nhuộm bảng `c4`: có thấy là "nơi khác" (Phong Châu, ven sông) chứ không phải Rừng Thiêng lặp lại? Ác Mộng c4 còn đọc được đạn? | phòng 1–19, `--do-kho=ac_mong` |
| 10 | Quái nước | Rắn Suối, Đỉa Trâu (đứt làm 2), Cua Suối (giơ càng), Cá Trê Gai (xù gai), Chuồn Chuồn Ớt: phân biệt được, báo trước rõ | chơi tay |
| 11 | Chữ tranh vừa khung | t9, t10, t11, t12, `ket_2` ở **vi và en**: không cắt chữ, ≤ 4 dòng, nhãn Tương truyền / Sáng tạo đúng (t11, `ket_2` là Sáng tạo) | `c4_tranh.txt` ×2 (`--ngon-ngu=en`) |
| 12 | Thư Tịch | 6 trang mới (Âu Cơ, Chia con, Văn Lang, Xăm mình, Giao Long, Ngạc Ngư) mở đúng lúc, trang Âu Cơ nói rõ trong tích nàng không đánh nhau | Làng › Thư Tịch |
| 13 | Nhạc | Chương 4 có `nh_c4` (nhánh chính đã thêm) — hợp không, lặp có nhàm không | |
| 14 | Dung lượng / bộ nhớ | APK debug cài được; `tools/pixel3.sh hieu_nang 600 --chuong=4` (hoặc `build_do` + bản release): `TOTAL PSS` trong `.mem` **≤ 400 MB** ở trận Giao Long; khung p99 ≤ 20 ms | `export/hieu_nang_<giờ>.mem` |
| 15 | Chương 1–3 không đổi | Chơi 1 lượt chương 1 bằng Long Quân: Hóa Rồng như 1.0, không thấy Âu Cơ / Tiên Khí | |

Về dung lượng AAB: xem `bao-cao/2026-11-04-can-bang-c4-1.1.md` mục dung lượng (ước từ `.pck`); số thật chỉ có sau
`tools/build_phat_hanh.sh thu` trên Mac — trần store 150 MB (docs/10 §10 #7).

## 5. Mẫu điểm (dán vào `bao-cao/2026-11-0X-choi-thu-1.1.md`)

```
# Chơi thử 1.1 "Bọc trăm trứng" — YYYY-MM-DD
Bản: <commit>  ·  Máy: Pixel 3 (Android 12)  ·  APK debug <MB>
Đã tay: x/10 — ...      Đọc được: x/10 — ...      Công bằng khi chết: x/10 — ...
Nhịp phòng: ...         Độ khó cảm nhận: Thường c4 ... / Ác Mộng c4 ...
Âu Cơ so với Long Quân: ...
Mục 1–15 ở trên: 1 Có/Chưa · 2 … · 15 …
PSS Giao Long: ... MB   ·  p99 khung: ... ms  ·  AAB (nếu build): ... MB
Lỗi chặn: ...           Lỗi thường: ...           Lỗi nhỏ: ...
```
**Đạt 1.1** khi: ba mục ≥ 7/10, 0 lỗi chặn, mục 4 (hình áo lông) và 11 (chữ tranh) đều "Có", PSS ≤ 400 MB, AAB ≤ 150 MB.

## 6. Đề nghị số phiên bản

**Không đổi trong nhánh này** (`export_presets.cfg` đang 1.0.0 / mã 1–2; nhánh 1.0.1 kiếm tiền dùng số riêng).
Đề nghị khi hợp nhất: **1.1.0**, mã build = mã cao nhất đã tải lên (của 1.0.1) **+ 1** — nếu 1.0.1 là mã 3 thì 1.1.0 là **mã 4**. Đổi đồng thời
`project.godot` `application/config/version`, `export_presets.cfg` `version/name` + `version/code` ở preset `Android Release` và `iOS`
(`application/short_version`, `application/version`), như BUILD.md §6.2. Nếu 1.1 lên store **trước** 1.0.1 thì 1.0.1 phải nhảy lên mã cao hơn.

## 7. Đề nghị cho lập trình (không chặn buổi chơi)

- Thêm `kiem giao_long` vào `src/input/script_input.gd` (như `kiem moc_tinh`): `chum:<i>|- hinh_rong:co|khong lan:N noi:co|khong`. Hiện kịch bản
  chỉ đọc được Hình Rồng gián tiếp qua máu trùm.
- Thêm `kiem long_vu` (số lông đã bắn) và `kiem nhan_vat` (`au_co` / `lac_long_quan`).
