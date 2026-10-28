# Cân bằng chương 2 — story 005 AC4 + AC5, 28/10/2026

Mục tiêu (story 005, 02 §13):
- **AC4**: bot `trung_binh`, hồ sơ `tests/ho_so/vong1_day.json`, 500 lượt: chương 1 thắng **55–70%**, chương 2 thắng **25–35%**.
- **AC5**: bot `hoan_hao`, luyện trùm 20 seed: không chết ở Cáo Ba Đuôi, Hồ Tinh, và trùm phụ + trùm chương 1–2 ở Ác Mộng.
- Thời gian trùm (02 §13, 03 §6): trùm phụ 45–75 s, trùm 90–150 s.
- Không đổi số chương 1. Mục tiêu chương 1 của story 002 (hồ sơ trống: thắng 25–35%, phòng chết trung vị 11–14, qua phòng 10 45–65%)
  phải giữ, bản phát lại chương 1 phải "khớp".

Kết quả ngắn: **chương 1 đạt (60,8%)**, **chương 2 chưa đạt (18,8%, thiếu 6,2 điểm so với sàn 25%)**, AC5 đạt (0 chết ở cả 8 trận, mỗi trận 20 seed;
Hồ Tinh Ác Mộng nay hạ 20/20), thời gian trùm trong lượt chương 2 thật: Cáo Ba Đuôi 64,5 s, Hồ Tinh 140,3 s, đều trong khoảng.

**Lượt 2 (§8)**: vòng 1 Mặt Trống nâng lên ≈ ½ số gốc, mục tiêu chương 1 `vong1_day` sửa thành 75–90%; chương 1 **85,4%** (đạt), chương 2 **36,2%** (trên trần 1,2 điểm), Cáo Ba Đuôi 60,0 s, Hồ Tinh 139,2 s, `hoan_hao` 0 chết.

## 1. Đo cái gì cho thời gian trùm

02 §11.1 định nghĩa DPS hiệu dụng là DPS của bot `trung_binh` trong trận trùm, với hồ sơ meta của §13 (chương 2: `vong1_day`).
Vậy thời gian mục tiêu 90–150 s / 45–75 s là của **bot `trung_binh` trong lượt chương 2 thật, hồ sơ `vong1_day`**. Số của
`--luyen-trum` bot `hoan_hao` không dùng để so: build ngẫu nhiên, máu đầy, bot né nhiều hơn bắn. Ví dụ Ngư Tinh: 210 s ở luyện trùm
`hoan_hao` (hồ sơ trống), nhưng 160 s trong lượt thật (story 002). Số 347,6 s của Hồ Tinh mà agent trùm đo là luyện trùm `hoan_hao`
**không có hồ sơ** (thiếu hệ số meta).
Từ đây, mọi số "Trùm" bên dưới là trung vị thời gian hạ trong lượt thật (`tools/tong_hop_mo_phong.py`). Cột luyện trùm chỉ dùng cho AC5.

## 2. Trước khi đổi (data sau 68537d8, cơ chế phòng chương 2 đã có)

| Lần đo | Lượt | Thắng % | Qua phòng 10 % | Phòng chết trung vị | Cáo Ba Đuôi | Hồ Tinh |
|---|---|---|---|---|---|---|
| Chương 1, `vong1_day` | 500 | **97,4** | 99,4 | 14 | (Thuồng Luồng 100% / 49,9 s) | (Ngư Tinh 100% / 128,3 s) |
| Chương 2, `vong1_day` | 500 | **0,0** | 1,6 | **3** | 10 trận, hạ 80% / 55,7 s | 0 trận |

Chương 2: máu mất trung bình ở phòng 1 / 2 là 46 / 64 (chương 1: 0,1 / 3,3). Đòn trúng nhiều nhất: `cao_lua:cham` 3.670, `doi_dem:cham` 2.570.
Bot `hoan_hao` (60 lượt, phòng 1–4) cũng chết 9/60 và mất 33 máu ở phòng 1, phần lớn do Dơi Đêm (380 lần chạm). Dơi Đêm bay thẳng
vào người (`gan` 0) với tốc 60 px/s, trong khi người chơi đứng yên để bắn. Còn một bầy Cáo Lửa 2–3 con (110–165 máu) chỉ tốn 2 điểm
ngân sách, rẻ gấp đôi quái chương 1 tính theo máu.

Chương 1 với `vong1_day` thì quá dễ. Đo tách (200 lượt, hồ sơ tạm): chỉ ba ô đánh (Mũi Đồng, Tay Nhanh, Mắt Rồng): 63,5%.
Chỉ ba ô thủ (Thân Rồng, Vảy Cứng, Hơi Biển): 77,5%. Chỉ Chân Sóng: 28,0%. Bỏ từng ô thủ khỏi vòng đầy: 92–94,5%.
Không có cách đưa chương 1 về 55–70% mà không đổi Mặt Trống, vì mục tiêu hồ sơ trống (26%) đã nằm sát cửa hẹp (story 002 §2).
Đổi Mặt Trống không chạm hồ sơ trống, nên không làm lệch mục tiêu story 002.

## 3. Công cụ

`tools/mo_phong.gd --du-lieu-thu` nay nhận thêm bảng theo id: `quai`, `trum`, `chuong`, `mat_trong`
(`{"quai": {"doi_dem": {...}}, "trum": {"ho_tinh": {...}}, "mat_trong": {"mt_mau": {"tham_so": {...}}}}`), trộn sâu trong bộ nhớ, không ghi file.
Nhờ vậy mọi biến thể chạy A/B mà không sửa data giữa chừng. Kiểm lại: biến thể M10 qua `--du-lieu-thu` cho 60,8%, đúng bằng lần đo sau khi ghi số vào file
(cùng 500 seed).

## 4. Biến thể đã thử

Seed 1..N cùng dải ở mọi dòng, nên so được theo cặp. Trùm = % hạ / trung vị giây hạ, trong lượt thật.

### 4.1. Mặt Trống vòng 1, chương 1, `vong1_day`

| Biến thể | Lượt | Thắng % | Qua 10 % | Chết trung vị | Thuồng Luồng | Ngư Tinh |
|---|---|---|---|---|---|---|
| Gốc (04 §3 cũ: +10 máu, +4% công, +4% tốc đánh, +3% chạy, −3% nhận, hồi 2, +2% chí mạng mỗi cấp) | 500 | 97,4 | 99,4 | 14 | 100% / 49,9 s | 100% / 128,3 s |
| M1: thủ ~½ (máu 10/13/16, giáp 1/2/3%, hồi 2 mọi cấp) | 200 | 88,0 | 99,0 | 18 | | |
| M2: thủ ~⅓ | 200 | 84,0 | 99,0 | 18,5 | | |
| M3: M1 + đánh ~⅔ | 200 | 79,5 | 94,5 | 18 | 97% / 52,0 s | 94% / 131,2 s |
| M4: mọi ô ~½ | 200 | 75,5 | 94,5 | 14 | 98% / 55,4 s | 94% / 143,4 s |
| M5: bỏ hẳn vòng 1 | 200 | 29,0 | 65,5 | 12 | 90% / 60,0 s | 87% / 160,3 s |
| M6: đánh giữ, thủ tối thiểu | 200 | 81,5 | 99,0 | 19 | | |
| M7: máu 10/11/12, đánh 1,5%, giáp 1%, chí mạng 1%, chạy 2% | 500 | 67,4 | 88,6 | 14 | 98% / 57,7 s | 95% / 145,5 s |
| M8: như M7, đánh 2%, giáp 1,5%, máu 10/12/14 | 200 | 74,5 | 93,0 | 14 | | |
| M9: như M7, đánh 1%, máu 10/12/14 | 200 | 67,0 | 89,5 | 14 | | |
| **M10 (chọn): máu 10/11/12, đánh 1%, tốc đánh 1%, chí mạng 1%, chạy 2%, giáp 1%, hồi 2** | 500 | **60,8** | 87,8 | 14 | 98% / 57,9 s | 93% / 146,9 s |

### 4.2. Chương 2, `vong1_day`

A–H: Mặt Trống cũ. Q1–Q4: M7. Q5–Q6 và xác nhận: M10. Mỗi dòng gồm mọi đổi của dòng nó dựa vào.

| Biến thể | Lượt | Thắng % | Qua 10 % | Chết trung vị | Cáo Ba Đuôi | Hồ Tinh |
|---|---|---|---|---|---|---|
| Gốc | 500 | 0,0 | 1,6 | 3 | 80% / 55,7 s | — |
| A: Dơi `hoi_cham` 2,0, `lui_cham` 1,0 | 200 | 0,0 | 3,0 | 4 | | |
| B: Cáo Lửa giá 4 | 200 | 0,5 | 15,0 | 8 | | |
| C: A + B | 200 | 0,0 | 16,0 | 8 | | |
| D: C + Dơi chạm 8, Cáo Lửa chạm 10 | 200 | 2,5 | 30,5 | 9 | 84% / 52,4 s | 62% / 161,9 s |
| E: D + Dơi tốc 45 | 200 | 2,0 | 45,0 | 10 | 87% / 54,7 s | 22% / 164,9 s |
| F: D + Ma Trơi đạn 9, Yêu Binh giáo 14 | 200 | 4,5 | 44,0 | 9 | | |
| G: E + F | 200 | 4,5 | 63,5 | 13 | 91% / 56,0 s | 26% / 194,5 s |
| H: G + máu 5 quái ×0,8 | 200 | 20,5 | 79,0 | 14 | 92% / 57,1 s | 47% / 185,8 s |
| Q1: H + M7 + Hồ Tinh 6.000, D nhịp 2,5 s / 6 s / hồi 1% | 200 | 3,0 | 28,0 | 9 | 65% / 62,0 s | 75% / 167,2 s (8 trận) |
| Q2: Q1 + Dơi chạm 7, Cáo 9, Hồ Ly đạn 12, Ma Trơi 8, giáo 12 | 200 | 4,0 | 38,0 | 10 | 70% / 64,3 s | 47% / 144,0 s |
| Q3: Q2 + Cáo Lửa nghỉ 2,0, Ma Trơi chu kỳ 4,0, Yêu Binh nghỉ đâm 1,6 / vạch 0,6 | 200 | 12,0 | 59,0 | 12 | 81% / 64,1 s | 51% / 144,3 s |
| Q4: Q3 + Dơi `hoi_cham` 3,0, Cáo chạm 8, giáo 10 | 200 | 13,0 | 61,5 | 12,5 | 81% / 65,3 s | 42% / 143,8 s |
| Q5: Q3 + M10 + Cáo Lửa rung 0,6 / đi chậm 25, Hồ Tinh 5.500, A quay 60 (cả Cáo Ba Đuôi) | 200 | 20,0 | 62,0 | 12 | 81% / 65,2 s | 63% / 132,0 s |
| **Q6 (chọn): Q5 + Hồ Tinh D st 10, Ma Trơi chu kỳ 4,5, Cáo Lửa nghỉ 2,5** | 200 | 19,5 | 68,0 | 13 | 88% / 63,2 s | 60% / 140,6 s |
| **Q6, data thật (xác nhận)** | **500** | **18,8** | **62,8** | **13** | **82% / 64,5 s** | **54% / 140,3 s** |

Luyện trùm Hồ Tinh (`trung_binh`, `vong1_day`, build ngẫu nhiên 16 thẻ, 40 seed, chỉ để so hướng): gốc hạ 38% / 206 s; D nhịp 2,5 + 6 s + hồi 1%: 52% / 209 s;
thêm máu 7.000: 65% / 187 s. Đòn D (`ba_bong`) gây 245 lần trúng trên 40 trận ở bản gốc.

Rút ra:
- Ở chương 2, **nhịp đòn mạnh hơn sát thương**. Q2 → Q3 (chỉ giãn nhịp Cáo Lửa / Ma Trơi / Yêu Binh) đưa thắng từ 4% lên 12%. Q3 → Q4 (giảm thêm sát thương)
  chỉ lên 13%. Cáo Lửa vẫn là nguồn trúng nhiều nhất (3.006 lần / 500 lượt), sau đó là Dơi Đêm (2.868) và Ma Trơi (2.747).
- Mặt Trống yếu đi (M7 → M10) làm chương 2 khó thêm khoảng 6–8 điểm thắng (H 20,5% với Mặt Trống cũ, so với Q2 4% với M7).
- Hồ Tinh là bức tường cuối: 80/406 lượt thua ở phòng 20, chỉ hạ 54% trận. Trước khi đổi, D là đòn kết liễu nhiều nhất (17/46 lượt chết ở phòng 20),
  và người chơi phải gây 8.991–9.249 sát thương cho 8.000 máu vì bản giả hồi máu.

## 5. Số đã đổi (28/10)

| File | Khóa | Từ → tới |
|---|---|---|
| `assets/data/mat_trong.json` (`tham_so` mới) | `mt_mau.mau` | 10/cấp → **[10, 11, 12]** |
| | `mt_cong.cong` | 0,04 → **0,01** /cấp |
| | `mt_toc_danh.toc_danh` | 0,04 → **0,01** |
| | `mt_toc_chay.toc_chay` | 0,03 → **0,02** |
| | `mt_giap.giam` | 0,03 → **0,01** |
| | `mt_hoi_phong.hoi` | 2/cấp → **[2, 2, 2]** |
| | `mt_chi_mang.chi_mang` | 0,02 → **0,01** |
| `assets/data/quai.json` | `cao_lua` mau / cham / gia | 55 / 14 / 2 → **44 / 9 / 4** |
| | `cao_lua.tham_so_ai` rung / nghi / toc_nghi | 0,45 / 1,2 / 40 → **0,6 / 2,5 / 25** |
| | `doi_dem` mau / cham / toc | 35 / 12 / 60 → **28 / 7 / 45** |
| | `doi_dem.tham_so_ai` hoi_cham / lui_cham | 0,8 / 0,4 → **2,0 / 1,0** |
| | `ma_troi` mau / dan; `chu_ky` | 50 / 12; 3,0 → **40 / 8; 4,5** |
| | `ho_ly` mau / dan | 70 / 14 → **56 / 12** |
| | `yeu_binh` mau; bao_dam / st_giao / nghi_dam | 110; 0,5 / 20 / 1,0 → **88; 0,6 / 12 / 1,6** |
| `assets/data/trum/ho_tinh.json` | mau | 8.000 → **5.500** (Ác Mộng 12.800 → 8.800) |
| | D nhip / thoi_gian / st / hoi_mau | 1,5 / 8 / 14 / 0,02 → **2,5 / 6 / 10 / 0,01** |
| | A quay | 90 → **60** °/s |
| `assets/data/trum/cao_ba_duoi.json` | A quay | 90 → **60** °/s (máu 1.700 giữ) |

Ngoài data: `localization/chuoi.csv` (mô tả 7 ô vòng 1; `.translation` sinh lại bằng `--headless --import`), docs/04 §3 (bảng + đoạn lý do),
docs/02 §11.1 (hàng chương 2: ×1,09, đo 26 / 40; ghi chú chương 3 phải tính lại), docs/03 §2.2 (bảng 5 quái), §4.2 A, §4.3 (máu, đốt, D), §6 (bảng trùm).
Mỗi file data có câu `_ghi_chu` 28/10. Không đổi số chương 1. Cấp 1 của Thân Rồng (10) và Hơi Biển (2) giữ nguyên vì `tests/phat_lai/m2_c1.json`
dùng hai ô này ở cấp 1.

Vì sao chọn:
- **M10**: 60,8%, gần giữa khoảng 55–70%. M7 (67,4%) chỉ cách trần 2,6 điểm, khoảng một lần nhiễu. Cái giá: mỗi ô vòng 1 nay rất nhỏ
  (+1% mỗi cấp; Thân Rồng cấp 2–3 chỉ +1 máu). Mục tiêu 02 §13 buộc vòng 1 đầy chỉ bằng khoảng ⅓ sức cũ, vì tỉ lệ thắng của bot rất nhạy:
  0 ô 29%, ½ sức 75%, đầy 97%. Đây là quyết định thiết kế lớn (xem mục 7).
- **Q6**: thắng cao nhất trong các biến thể đã đo (19,5% / 18,8% ở 500 lượt) với phân bố chết hợp lý (trung vị 13; ≤ 10: 46%, 11–19: 34%, 20: 20%).
  Thời gian trùm trong khoảng: Cáo Ba Đuôi 64,5 s, Hồ Tinh 140,3 s. Q5 (20,0%) gần bằng nhưng Cáo Ba Đuôi chỉ hạ 81%, Q6 hạ 88%.
- **Hồ Tinh 5.500**: theo công thức 02 §11.1 với DPS đo được. DPS hiệu dụng 40 (bảng mới 52, lệch −23%, trong ±25% của §13) × 120 s × V_tb ≈ 1,15 ≈ 5.500.

## 6. Kết quả xác nhận (data đã ghi)

- **Chương 2, `vong1_day`, 500 lượt** (`bao-cao/2026-10-28-mp-c2-trung-binh-vong1-sau-can-bang.json`): **thắng 18,8%** · qua phòng 10 62,8% ·
  phòng chết trung vị 13 · phòng sạch trung vị 18,9 s. Cáo Ba Đuôi 384 trận, hạ 82%, **64,5 s**, DPS 26,1. Hồ Tinh 174 trận, hạ 54%, **140,3 s**, DPS 39,5.
  Thua theo chặng: ≤ 10: 186 (46%), 11–19: 140, 20: 80. Máu mất TB: 1:8,8 2:12,4 3:9,9 4:8,4 6:17,0 7:22,4 8:25,5 9:21,4 10:22,2 12:28,6 … 20:26,6.
- **Chương 1, `vong1_day`, 500 lượt** (`bao-cao/2026-10-28-mp-c1-trung-binh-vong1-sau-can-bang.json`): **thắng 60,8%** · qua phòng 10 87,8% ·
  phòng chết trung vị 14. Thuồng Luồng hạ 98%, 57,9 s. Ngư Tinh hạ 93%, 146,9 s.
- **Chương 1, hồ sơ trống**: không đo lại. Lượt này không đổi số nào hồ sơ trống dùng: quái chương 1, trùm chương 1, ngân sách và người chơi đều giữ nguyên,
  còn Mặt Trống ở cấp 0 thì không có tác dụng. Bản phát lại xác nhận điều này (bên dưới). Luyện trùm `hoan_hao` chương 1 cho
  đúng từng số của story 002 (Thuồng Luồng 71,5 / 109,7 s, Ngư Tinh 210,4 / 357,0 s).
- **AC5, `hoan_hao`, `--luyen-trum`, 20 seed** (chương 1: hồ sơ trống; chương 2: `vong1_day`; luyện trùm dùng Mặt Trống đang có, 02 §9):

| Trùm | Thường | Ác Mộng |
|---|---|---|
| Thuồng Luồng (c1, phòng 10) | 20/20 hạ, **0 chết**, 71,5 s | 20/20, **0 chết**, 109,7 s |
| Ngư Tinh (c1, phòng 20) | 20/20, **0 chết**, 210,4 s | 20/20, **0 chết**, 357,0 s (tối đa 521,9) |
| Cáo Ba Đuôi (c2, phòng 10) | 20/20, **0 chết**, 74,3 s | 20/20, **0 chết**, 122,8 s |
| Hồ Tinh (c2, phòng 20) | 20/20, **0 chết**, 192,0 s (tối đa 299) | 20/20, **0 chết**, 307,4 s (tối đa 467) |

Trước khi đổi, Hồ Tinh Ác Mộng chỉ hạ 6/20 trong trần 540 s. Nay hạ 20/20.

## 7. Còn lại

1. **Chương 2 chưa đạt 25–35%**: còn thiếu 6,2 điểm (18,8%). Theo lệnh dừng, không thử thêm vòng nào. Các hướng đã có số đo cho bước sau:
   (a) giãn tiếp nhịp đòn quái chương 2, cần gạt mạnh nhất (Q2 → Q3 +8 điểm). Ứng viên: Dơi `hoi_cham` 2 → 3 + `toc` 45 → 40, Ma Trơi chu kỳ 4,5 → 5.
   (b) Hồ Tinh: 80/406 lượt chết ở phòng 20. Hạ thêm máu sẽ làm thời gian dưới 120 s (140 s hiện nay là giữa khoảng), nên ưu tiên giảm sát thương đòn
   (A 16, B 15, C 24) hơn là giảm máu.
   (c) Tinh Anh phòng 6–9 (30/45/80%) dùng chung với chương 1 (`ngan_sach.json` không có khóa theo chương), nên không đụng. Nếu cần, phải thêm khóa
   Tinh Anh theo chương (việc của mã, luồng C).
2. **Quyết định thiết kế cần chủ dự án biết**: Mặt Trống vòng 1 nay chỉ còn khoảng ⅓ sức cũ (7.600 vỏ sò cho +12 máu, +3% công, +3% tốc đánh, +3% chí mạng,
   +6% chạy, −3% nhận, +2 máu mỗi phòng). Người chơi có thể thấy nâng cấp quá nhỏ so với giá. Cách khác là sửa mục tiêu 02 §13 (vd. chương 1 `vong1_day` 75–85%),
   hoặc làm hồ sơ trống khó hơn và chỉnh lại toàn bộ chương 1. Cả hai đều ngoài phạm vi lượt này.
3. 02 §11.1: hai hàng chương 3 vẫn nhân từ ×1,33 cũ. Story 006 phải tính lại theo vòng 1 mới trước khi đặt máu Rết Tinh / Mộc Tinh.
4. Kịch bản `cong_lang.txt` dòng 36 nay đọc `cham:0/0`. Quái chương 2 yếu hơn nên không còn quái đi bộ trên ruộng ngập lúc đó, và dòng này
   không còn kiểm luật "quái chậm 40%". README đã ghi lại. Cần luồng A sửa kịch bản (vd. dừng sớm hơn hoặc dùng seed khác).
5. `trum_ho_tinh.txt`: `cho` 56,25 → 40,25 (máu 5.500 thì vào pha 2 sớm hơn). Dòng 19 vẫn chụp đúng lúc 3 bóng người (`that:40,312`).
   README dòng 35 → `3534/5500`. Ảnh `trum_ho_tinh_pha2.png` trên Pixel 3 cần chụp lại với số mới (luồng mỹ thuật, `kiem_doc_duoc.py --ho-tinh`).

## 8. Lượt 2 (28/10, tối) — quyết định Mặt Trống, chương 2, `cong_lang.txt`

### 8.1. Quyết định thiết kế: Mặt Trống vòng 1

Ba hướng đã xét:
- (a) Giữ vòng ⅓ (lượt 1). Mỗi cấp +1% công / tốc đánh / chí mạng: 950 vỏ sò cho +3% công, ≈ 317 vỏ sò cho 1%. Người chơi khắc ô mà không thấy khác.
  Bỏ: Mặt Trống là vòng meta chính (04 §1), nó phải có tác dụng thấy được.
- (b) Trả vòng 1 về gần số gốc và coi `vong1_day` là hồ sơ sai. Kiểm 04 §9: `vong1_day` (vòng 1 đầy, 7.600 vỏ sò, 2,5–4 giờ) trùng mốc **"thắng chương 2"**
  (2,5–4 giờ, ≈ 7.000 vỏ sò đã tiêu). Người chơi **mới vào** chương 2 (vừa thắng chương 1, ≈ 1.000 vỏ sò) chỉ có 6–7 cấp vòng 1. Vậy hồ sơ không sai:
  nó là người chơi đang cố thắng chương 2, và 25–35% / lượt là đúng cho người đó (thắng sau 3–4 lượt). Đổi hồ sơ sẽ làm mục tiêu chương 2 lệch nghĩa.
- (c) **Chọn**: nâng vòng 1 lên khoảng ½ số gốc **và** sửa mục tiêu chương 1 `vong1_day` ở 02 §13 từ 55–70% thành **75–90%**. Cái sai nằm ở
  mục tiêu chương 1: với người chơi đã qua chương 1 từ 2–3 giờ trước, 55–70% đòi cả vòng 1 chỉ đáng +35 điểm thắng. 75–90% là "3–4 lần thắng
  trong 4", chương 1 vẫn còn thua được. Trên 90% thì hết thử thách (số gốc: 97,4%).

Số mới (`mat_trong.json › tham_so`), mỗi cấp: Mũi Đồng +2% công, Tay Nhanh +2% tốc đánh, Mắt Rồng +1,5% chí mạng, Chân Sóng +3% chạy (số gốc),
Vảy Cứng −2% nhận, Thân Rồng 10 / 15 / 20 máu (tổng), Hơi Biển 2 / 3 / 4. Cả vòng 1: +6% công, +6% tốc đánh, +4,5% chí mạng, +9% chạy, −6% nhận,
+20 máu, hồi 4 mỗi phòng. **≈ 158 vỏ sò cho 1% công** (gốc 79, lượt 1 317). Chương 1: hồ sơ trống 26% → vòng 1 đầy 85,4%, tức **≈ +2,5 điểm thắng
mỗi cấp khắc** (24 cấp). Cấp 1 Thân Rồng / Hơi Biển vẫn 10 / 2 (`m2_c1` khớp). Hệ số meta chương 2 ở 02 §11.1: ×1,09 → ×1,17.

### 8.2. Biến thể (seed 1..N, bot `trung_binh`, `vong1_day`)

| Biến thể | Chương | Lượt | Thắng % | Qua 10 % | Chết trung vị | Trùm phụ (% hạ / s) | Trùm (% hạ / s) |
|---|---|---|---|---|---|---|---|
| V1: Mặt Trống ½ (số trên), quái chương 2 như lượt 1 | 1 | 300 | 84,0 | 96,0 | 14 | Thuồng Luồng 98% / 55,5 | Ngư Tinh 95% / 133,8 |
| V1 | 2 | 300 | 47,7 | 88,0 | 18 | Cáo Ba Đuôi 94% / 60,1 | Hồ Tinh 73% / 141,2 |
| V2a: V1 + Cáo Lửa nghỉ 2,0, Ma Trơi chu kỳ 4,0, Yêu Binh nghỉ đâm 1,3 | 2 | 300 | 47,3 | 86,0 | 14 | 93% / 60,0 | 75% / 135,3 |
| V2b: V1 + Cáo Lửa nghỉ 1,6, Ma Trơi 3,5, Yêu Binh nghỉ 1,1 + vạch 0,5, Dơi `hoi_cham` 1,4 | 2 | 300 | 35,7 | 79,7 | 14 | 91% / 60,0 | 70% / 136,1 |
| **V3 (ghi vào data)**: V2b + Cáo Lửa nghỉ 1,4, Dơi `hoi_cham` 1,2 | **2** | **500** | **36,2** | 79,0 | 14 | **94% / 60,0 s** (DPS 28,4) | **74% / 139,2 s** (DPS 41,2) |
| **V3, data thật** | **1** | **500** | **85,4** | 96,2 | 14 | Thuồng Luồng 99% / 55,4 s | Ngư Tinh 96% / 135,5 s |

Rút ra:
- Chương 2 rất nhạy với Mặt Trống: chỉ đổi vòng 1 (⅓ → ½) đưa chương 2 từ 18,8% lên 47,7%. Lượt 1 thiếu 6,2 điểm phần lớn vì vòng 1 quá yếu,
  không phải vì quái chương 2 quá mạnh. Nên lượt này **giảm nhẹ lại** quái chương 2 (trả một phần nhịp đòn đã giãn ở lượt 1), không phải giãn thêm.
- Giãn / siết nhịp vừa phải (V2a) không có tác dụng (47,3%). Cái có tác dụng là Yêu Binh (vạch 0,6 → 0,5, nghỉ 1,6 → 1,1) và Dơi hồi chạm:
  ở V3, `yeu_binh:dam_giao` là đòn kết liễu nhiều nhất (76/319 lượt thua), rồi `ma_troi:ban` 58, `cao_lua:cham` 52.
- Thêm Cáo Lửa 1,6 → 1,4 và Dơi 1,4 → 1,2 (V2b → V3) gần như không đổi (35,7 → 36,2, trong nhiễu).
- Hồ Tinh không đổi (máu 5.500, A/B/C 16/15/24): hạ 74%, 139,2 s, trong 90–150 s. Lượt thua ở phòng 20: 64/319 (lượt 1: 80/406).
  Không giảm sát thương Hồ Tinh vì chương 2 đã vượt trần.

Mọi vạch báo (Cáo Lửa rung 0,6, Ma Trơi báo 0,5, Yêu Binh 0,5) vẫn ≥ 0,5 s; các số V3 đều là số gốc trước lượt 1 hoặc nằm giữa gốc và lượt 1.

### 8.3. Kết quả cuối so với mục tiêu

| Kiểm | Mục tiêu | Đo | |
|---|---|---|---|
| Chương 1, `vong1_day`, 500 | 75–90% (02 §13 mới) | **85,4%**, qua 10 96,2%, chết trung vị 14 | ĐẠT |
| Chương 2, `vong1_day`, 500 | 25–35% | **36,2%**, qua 10 79,0%, chết trung vị 14, phòng sạch trung vị 19,7 s | **CHƯA** (trên trần 1,2 điểm) |
| Cáo Ba Đuôi trong lượt thật | 45–75 s | 60,0 s (hạ 94%) | ĐẠT |
| Hồ Tinh trong lượt thật | 90–150 s | 139,2 s (hạ 74%) | ĐẠT |
| DPS hiệu dụng ±25% bảng 02 §11.1 | | Cáo Ba Đuôi 28,4 / 25 (+14%) · Hồ Tinh 41,2 / 56 (−26%) | Hồ Tinh lệch 1 điểm quá ±25% (lý do như §5: bất tử khi rụng đốt, pha 2 tìm bản thật); thời gian vẫn trong khoảng nên không đổi máu |
| Chương 1 hồ sơ trống (story 002) | 25–35%, chết 11–14, qua 10 45–65% | không đo lại: quái / trùm / ngân sách chương 1 không đổi, Mặt Trống cấp 0 không tác dụng; bản phát lại khớp | giữ |

AC5 (`hoan_hao`, `--luyen-trum`, 20 seed, `vong1_day`, đo lại sau đổi cuối):

| Trùm | Thường | Ác Mộng |
|---|---|---|
| Cáo Ba Đuôi (phòng 10) | 20/20 hạ, **0 chết**, 67,9 s | 20/20, **0 chết**, 110,8 s |
| Hồ Tinh (phòng 20) | 20/20, **0 chết**, 191,1 s (`bao-cao/2026-10-28-mp-hoan-hao-ho-tinh.json`) | 20/20, **0 chết**, 298,1 s (`…-ac-mong.json`) |

Trùm chương 1 không đổi số, không đo lại (§6).

File đo: `bao-cao/2026-10-28-mp-c1-trung-binh-vong1-luot2.json`, `bao-cao/2026-10-28-mp-c2-trung-binh-vong1-luot2.json`.

### 8.4. Số đã đổi (28/10 lượt 2)

| File | Khóa | Từ → tới |
|---|---|---|
| `assets/data/mat_trong.json › tham_so` | `mt_mau.mau` | [10, 11, 12] → **[10, 15, 20]** |
| | `mt_cong.cong` / `mt_toc_danh.toc_danh` | 0,01 → **0,02** |
| | `mt_toc_chay.toc_chay` | 0,02 → **0,03** |
| | `mt_giap.giam` | 0,01 → **0,02** |
| | `mt_hoi_phong.hoi` | [2, 2, 2] → **[2, 3, 4]** |
| | `mt_chi_mang.chi_mang` | 0,01 → **0,015** |
| `assets/data/quai.json` | `cao_lua.tham_so_ai.nghi` | 2,5 → **1,4** |
| | `ma_troi.tham_so_ai.chu_ky` | 4,5 → **3,5** |
| | `doi_dem.tham_so_ai.hoi_cham` | 2,0 → **1,2** |
| | `yeu_binh.tham_so_ai.nghi_dam` / `bao_dam` | 1,6 / 0,6 → **1,1 / 0,5** |

Ngoài data: `localization/chuoi.csv` (mô tả 7 ô vòng 1, `.translation` sinh lại bằng `--headless --import`), docs/02 §11.1 (×1,17, số đo) và §13 (mục tiêu
chương 1 `vong1_day` 75–90% + lý do), docs/03 §2.2 (4 quái), docs/04 §3 (bảng + đoạn quyết định), docs/08 M3 (1), story 005 AC4, `tests/ho_so/vong1_day.json`
`_ghi_chu`, test encoding số cũ (`test_chuong_2.gd`, `test_core_m2.gd`, `test_ky_nang_m2.gd`, `test_mat_trong.gd`).

### 8.5. `cong_lang.txt`

Đo `kiem cong` mỗi 0,5 s sau khi bước xuống ruộng ngập (dòng 34): với nhịp quái mới, quái đi bộ đứng ruộng ngập trong khoảng +1,0…+4,0 s (`cham:1/1`–`2/2`),
rồi +6,5…+8,5 s. Dòng 36 (`cho 2.5`) nay đọc `cham:2/2 toc_danh:1.20`; thêm dòng 39 (`cho 1.0` + `kiem cong`, +3,5 s) cũng `2/2`, để luật quái chậm 40%
được thấy ở hai thời điểm. Đạt `--toc=1` và `--toc=4`, cùng số. README ghi cách đo lại khoảng khi đổi quái chương 2.

### 8.6. Còn lại

1. Chương 2 36,2% — trên trần 35% 1,2 điểm (hết hộp giờ, đã dùng 4 biến thể đo). Hướng có số đo: Yêu Binh là cần gạt mạnh nhất (vạch / nghỉ đâm);
   bước tiếp nhỏ: `yeu_binh.nghi_dam` 1,1 → 1,0 (số gốc) hoặc `ma_troi.chu_ky` 3,5 → 3,2. Cần 500 lượt xác nhận chương 2. Không đụng chương 1.
2. Hồ Tinh DPS hiệu dụng −26% so với bảng: nếu story 006 sửa bảng §11.1 theo số đo thì máu Hồ Tinh vẫn giữ (thời gian 139 s trong khoảng).
3. Ảnh Pixel 3 `cong_lang_ruong.png` nên chụp lại (nay có quái trong ruộng ngập) — luồng mỹ thuật / QA.
