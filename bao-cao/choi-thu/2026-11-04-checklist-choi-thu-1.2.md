# Checklist chơi thử 1.2 "Ngựa sắt" trên Pixel 3 — cho chủ dự án (04/11/2026)

Bản này để chủ dự án tự kéo code, build trên Mac và chơi trên Pixel 3 để chốt 1.2 (docs/11 §6 tiêu chí 4: hình trên máy và AAB **NOT ASSESSED**
tới buổi này). Phần kiểm được trong container (bot, test, kịch bản headless, `.pck`) đã chạy; số ở `bao-cao/2026-11-04-can-bang-c5-1.2.md`.
Chấm theo phiếu `docs/TESTING.md` §4 (0–10, **đạt khi ba mục ≥ 7 và 0 lỗi chặn**), như buổi 1.1
(`bao-cao/choi-thu/2026-11-04-checklist-choi-thu-1.1.md` — các bước build / cài / `pixel3.sh` y hệt, không chép lại).

## 0. Trước khi build

```bash
git pull                                     # nhánh 1.2 (xem hash trong báo cáo cân bằng)
GODOT --headless --path . --import           # hình / âm c5 mới (vài phút lần đầu)
GODOT --headless --path . -s res://tests/run_tests.gd    # dòng cuối "N test, M kiểm tra, K lỗi" (xem báo cáo: test_thu_tich_hinh còn đỏ
                                                         # tới khi agent hình vẽ xong 8 tờ c5)
GODOT --headless --path . -s res://tools/phat_lai.gd     # mọi bản ghi c1–c4 "khớp" (docs/11 §6 #1)
```
`GODOT` = `/Applications/Godot.app/Contents/MacOS/Godot`. **Chỉ `--headless` trên Mac**, không mở cửa sổ (`.claude/rules/llq-project-overrides.md` §1).

## 0b. Bật 1.2 — TÍNH NĂNG BETA, mặc định TẮT (docs/11 §2 #1, #10)

Bản build không cờ chạy như cũ (1.1 và 1.2 đều tắt = 1.0). Hai bản bật / tắt **độc lập**.

| Cách | Làm gì | Ghi chú |
|---|---|---|
| Trong game (mọi bản, kể cả release) | **Cài đặt → chạm 7 lần liên tiếp vào dòng "Phiên bản …"** (mỗi lần cách ≤ 1,5 s) → hiện nhóm **"Tính năng beta"** → bật công tắc **"Ngựa sắt — Thánh Gióng (chương 5)"** | Công tắc "Bọc trăm trứng (chương 4)" là của 1.1, bật hay tắt tùy. Lưu trong hồ sơ (`cai_dat.beta`); "Xóa dữ liệu" đưa về tắt |
| Cờ thử (máy tính / bản debug qua pixel3.sh) | `--beta=1.2` (chỉ 1.2) · `--beta=1.1,1.2` (cả hai) · `--beta` (mọi bản) · `--beta=0` (tắt) | `--chuong=5` tự bật 1.2 |
| Bật sẵn cho mọi bản build | `project.godot` › `[llq]` `tinh_nang_beta` | Chỉ đổi khi chốt phát hành |

Chương 5 mở khi thắng **chương có nội dung liền trước** (chương 4 nếu 1.1 bật, chương 3 nếu tắt) hoặc đã thắng chương 5. Thẻ ghi "V" kể cả khi
1.1 tắt. Kiểm cả hai: (a) chỉ 1.2 → chọn chương thấy I, II, III, V; (b) 1.1 + 1.2 → I…V, chương 5 cần thắng chương 4.

## 1. Tới chương 5 nhanh

| Cách | Cờ | Ghi chú |
|---|---|---|
| Đường người chơi (có tranh t13 → t14) | `--lang --ho-so=res://tests/ho_so/day_du.json --beta=1.2` → Lên đường → thẻ V Vũ Ninh → VÀO | `day_du` đã thắng chương 1–3 nên (chỉ 1.2) chương 5 mở. Hồ sơ mạnh nhất — Thường sẽ dễ |
| Hồ sơ chuẩn cân bằng | `--ho-so=res://tests/ho_so/giua_game.json --chuong=5` | Hồ sơ bot đo tỉ lệ thắng Thường (báo cáo cân bằng) |
| Vào thẳng một phòng | `--chuong=5 --phong=N [--the-tu-dong]` | `--the-tu-dong` cho N−2 thẻ như người thật |
| Châu Chấu Chúa | `--chuong=5 --phong=10 --the-tu-dong --het-sau=0 --seed=3` | trùm phụ |
| Yêu Khói Binh | `--chuong=5 --phong=20 --the-tu-dong --het-sau=0 --seed=3` | trùm, 4 bụi tre |
| Ác Mộng | thêm `--do-kho=ac_mong` | Yêu Khói Binh pha 3 đòn E (vòng khói hai lần) |
| Long Quân ở chương 5 (chỉ để so cảm giác, không phải luật) | không có cờ trong game; bot dùng `mo_phong --nhan-vat=lac_long_quan` | docs/11 §2 #2: Long Quân không chơi chương 5 |
| Tiếng Anh | thêm `--ngon-ngu=en` | |

## 2. Kịch bản chạm mới (đã đạt phần `kiem` headless, `--toc=4`, 04/11)

| File | Cờ | Ảnh (`lay_anh`) |
|---|---|---|
| `c5_giong_phong1.txt` | `--seed=5 --chuong=5 --phong=1 --long-khi=94 --bat-tu` | `c5_p1_dau`, `c5_p1_khi_day`, `c5_ngua_sat`, `c5_ngua_sat_2`, `c5_lon_bong_2` |
| `c5_yeu_khoi_binh.txt` | `--seed=5 --bat-tu --chuong=5 --phong=20 --het-sau=0 --ky-nang=<12 thẻ như trum_moc_tinh>` | `c5_ykb_dau`, `c5_bui_sang`, `c5_tre_nga`, `c5_bui_2_sang`, `c5_tre_nga_2` |
| `c5_tranh.txt` | `--seed=5 --bat-tu --lang --phong=20 --het-sau=0 --ky-nang=<12 thẻ> --ho-so=res://tests/ho_so/day_du.json --beta=1.2` | `c5_chon_chuong_5`, t13, t14, `c5_ket_qua`, t15, t16, `ket_3` |

Cờ đầy đủ ở dòng `# Chạy:` đầu mỗi file; giá trị mong đợi ở `tests/kich_ban/README.md` mục Chương 5. Ảnh để vào
`production/qa/evidence/1.2-ngua-sat/<tên>/`:

```bash
tools/pixel3.sh giu chu-du-an 90
LLQ_P3=chu-du-an tools/pixel3.sh choi --kich-ban=res://tests/kich_ban/c5_giong_phong1.txt --seed=5 --chuong=5 --phong=1 --long-khi=94 --bat-tu
LLQ_P3=chu-du-an tools/pixel3.sh doi
LLQ_P3=chu-du-an tools/pixel3.sh lay_anh production/qa/evidence/1.2-ngua-sat/c5_giong/
tools/pixel3.sh tha chu-du-an
```

## 3. Điều cần cảm nhận và chấm

Ghi **Có / Chưa / Lỗi** + một câu cho mỗi dòng.

| # | Hạng mục | Câu hỏi | Chỗ xem |
|---|---|---|---|
| 1 | **Gióng trang nghiêm?** | Hình Gióng (24 khung) ra dáng Thiên Tướng — không phải trẻ con nghịch, không hài; áo / nón sắt đọc được ở 270 px | `c5_p1_dau`, chơi tay |
| 2 | Gióng đã tay? | 80 máu, chạy 84 px/s, hitbox 4 px, đệm "Né!" 6: đi–dừng–bắn có mượt như Long Quân? Có "mỏng" quá ở phòng 1–4 không? | phòng 1–4 chơi tay |
| 3 | **Ngựa Sắt** | Chạm đúp khi khí đầy → ngựa sắt phun lửa + vệt lửa (thay chuỗi rồng), băng đáy "NGỰA SẮT"; lao như Hóa Rồng, 3 s, bất tử; ngựa **không bao giờ bị thương** (§2 #16); lửa không che đạn địch | `c5_ngua_sat`, `c5_ngua_sat_2` |
| 4 | **Lớn Bổng** | Chữ "Lớn Bổng +N" (vàng nghệ, cùng hàng chữ "Vũ Ninh", sát trái nút ≡) đọc được, không đè số vỏ sò / nút ≡; +2 sau mỗi phòng chiến đấu, dừng ở +30; số máu "82/82" tăng theo. Bản en chỉ hiện "+N" (thiếu chỗ) — có hiểu không? | HUD, `c5_lon_bong_2`, phòng 2–20 |
| 5 | **Bụi tre dễ hiểu?** | Lần đầu vào Yêu Khói Binh có biết phải tới bụi tre đang sáng không (gợi ý "Tới bụi tre đang sáng để nhổ Tre Ngà…")? Bụi sáng có nổi trên nền c5_tru? Bụi không sáng vẫn đứng (tre không bao giờ bị phá) | `c5_bui_sang`, chơi tay |
| 6 | Tre Ngà | Biết mình đang có Tre Ngà (7 s), và Yêu Khói Binh "chịu đòn mạnh hơn" lúc đó; pha 2–3 khói dày chỉ nhận nửa đòn — có thấy cần đi nhổ tre không | `c5_tre_nga`, cả trận |
| 7 | Yêu Khói Binh đọc được | Là yêu vật khói, **không phải người** (§2 #6), không chữ "Ân"; pha 3 câu "Ta là Thiên Tướng!" hiện đúng lúc; hết máu **tan thành khói**, không cảnh chết | cả trận |
| 8 | Đòn báo trước | Mọi đòn > 15 có vạch / vòng ≥ 0,6 s: Vòng khói (0,8 s), Quạt khói (vạch 0,6 s), Lao khói (0,8 s), Sóng khói (dải 0,7 s); Châu Chấu Chúa vồ (0,8 s); Lốc Lửa lao (0,6 s); Mối Đất trồi (vòng 0,7 s). Chết lần nào ghi đòn nào | cả chương |
| 9 | **"Trận chưa thành"** | Thua thì Gióng **mờ dần thành mực** (không ngã, không chết), màn kết quả ghi "Trận chưa thành" (en "The battle is not yet won") — trang nghiêm, không gây hiểu lầm là Gióng chết | để thua một lượt (bỏ `--bat-tu`) |
| 10 | Quái c5 | Lốc Lửa, Bù Nhìn Rơm (bung 2 Rơm Cháy), Châu Chấu Lửa (bầy), Quạ Khói, Mối Đất: phân biệt được, báo trước rõ; không con nào là người / ngựa / tre | chơi tay |
| 11 | Nền c5 | 10 sơ đồ dùng lại nền c1 nhuộm ấm: có thấy là "nơi khác" (Vũ Ninh) chứ không phải Biển Đông lặp lại? `c5_tru` Chân Núi Trâu Sơn (vệt cháy sém, bếp tàn) | phòng 1–20 |
| 12 | Chữ tranh vừa khung | t13–t16, `ket_3` ở **vi và en**: không cắt chữ, ≤ 4 dòng; nhãn Tương truyền (t13–t16) / Sáng tạo (`ket_3`); giặc chỉ là bóng không mặt, tan chạy / quỳ hàng; t16 bay về trời **sáng**, không giống cảnh chết | `c5_tranh.txt` ×2 (`--ngon-ngu=en`) |
| 13 | Thư Tịch | 12 trang mới mở đúng lúc; trang tre ngà ghi rõ LNCQ chép gươm, tre ngà là bản kể phổ biến; trang giặc Ân chốt "đây là truyền thuyết, không phải sử chép" | Làng › Thư Tịch |
| 14 | Thành tựu | tt29 (thắng c5), tt30 (Ác Mộng c5), tt31 (nhổ Tre Ngà 3 lần một lượt) | Làng › Thành tựu |
| 15 | Dung lượng / bộ nhớ | APK debug cài được; `TOTAL PSS` ≤ 400 MB ở trận Yêu Khói Binh; khung p99 ≤ 20 ms (Ngựa Sắt + lửa + Lốc Lửa pha 3) | `tools/pixel3.sh hieu_nang 600 --chuong=5` |
| 16 | Tắt 1.2 không đổi gì | Tắt công tắc "Ngựa sắt": không còn thẻ V, Thư Tịch / thành tựu như cũ; chương 1–4 Long Quân / Âu Cơ như trước | |

Dung lượng AAB: báo cáo cân bằng mục dung lượng (ước từ `.pck`); số thật chỉ có sau `tools/build_phat_hanh.sh thu` trên Mac — trần
store 150 MB (docs/11 §6 #4).

## 4. Mẫu điểm (dán vào `bao-cao/2026-11-0X-choi-thu-1.2.md`)

```
# Chơi thử 1.2 "Ngựa sắt" — YYYY-MM-DD
Bản: <commit>  ·  Máy: Pixel 3 (Android 12)  ·  APK debug <MB>  ·  beta: 1.2 | 1.1+1.2
Đã tay: x/10 — ...      Đọc được: x/10 — ...      Công bằng khi chết: x/10 — ...
Độ khó cảm nhận: Thường c5 ... / Ác Mộng c5 ...   Gióng so với Long Quân / Âu Cơ: ...
Mục 1–16 ở trên: 1 Có/Chưa · 2 … · 16 …
PSS Yêu Khói Binh: ... MB  ·  p99 khung: ... ms  ·  AAB (nếu build): ... MB
Lỗi chặn: ...           Lỗi thường: ...           Lỗi nhỏ: ...
```
**Đạt 1.2** khi: ba mục ≥ 7/10, 0 lỗi chặn, mục 1 (Gióng trang nghiêm), 9 ("Trận chưa thành") và 12 (chữ tranh) đều "Có", PSS ≤ 400 MB,
AAB ≤ 150 MB.

## 5. Đề nghị cho lập trình (không chặn buổi chơi)

- Thêm `kiem yeu_khoi_binh` vào `src/input/script_input.gd` (như `kiem moc_tinh`): `bui:<i>|- tre_nga:co|khong lan:N`. Hiện kịch bản chỉ đọc
  bụi tre gián tiếp qua vị trí + máu trùm.
- Thêm `kiem lon_bong` (N) và `kiem nhan_vat`.
- Khóa dịch ngắn cho HUD bản en (vd. `thanh_giong.lon_bong.hud` = "Mighty +%d") để bản en không phải rút còn "+N".
