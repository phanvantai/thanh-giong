# Cân bằng chương 1 — story 002 AC2 (+ story 001 AC7), 28/10/2026

Mục tiêu (500 lượt bot `trung_binh`, chương 1 Thường, hồ sơ trống `tests/ho_so/trong.json`):
thắng chương **25–35%**, phòng chết trung vị **11–14** (story 002 AC2, 08 M2 (1), 02 §13), qua phòng 10 **45–65%** (story 001 AC7, M1 (3)).

Chỉ đổi data, không đổi mã. Không đổi phòng 1–4, máu / sát thương người chơi, Hóa Rồng / Long Khí, máu Thuồng Luồng (1.200),
`mo_dau.giay` 12 s, `nghi_giua_don` 1,3 s.

## 1. Trước khi đổi

`bao-cao/2026-10-28-mp-c1-trung-binh.json`: thắng 39,2%, qua phòng 10 74,6%, phòng chết trung vị 13,0. Thuồng Luồng 399 trận, hạ 93%,
trung vị 62,1 s; Ngư Tinh 214 trận, hạ 92%, trung vị 163,7 s. Thua theo chặng: ≤ 10: 127 (42%), 11–19: 159, 20: 18.
Cả hai nửa chương đều dễ quá: nửa đầu (qua phòng 10 cao 10 điểm) và nửa sau (thắng khi đã tới phòng 11: 53%).

## 2. Cửa hẹp của ba tiêu chí

Phòng chết trung vị chỉ tính lượt thua. Muốn trung vị ≥ 11 thì số lượt chết ở phòng ≤ 10 phải dưới nửa số lượt thua:
`(1 − qua10) < (1 − thắng) / 2`. Với qua phòng 10 ≤ 65% (chết ≤ 10 ≥ 35%), điều này cần **thắng < 30%**; với thắng ≥ 25% thì cần
qua phòng 10 > 62,5%. Vậy ba tiêu chí cùng đạt chỉ trong khoảng **qua phòng 10 ≈ 63–65%, thắng ≈ 25–29%**. Ở 500 lượt, nhiễu là ±2 điểm,
nên khoảng này chỉ rộng khoảng hai lần nhiễu. Biến thể v11 cho thấy rõ: thắng 28,8% thì trung vị đã rơi về đúng 11,0 (chết ≤ 10 = 50% số lượt thua).

## 3. Các biến thể đã thử

Thử bằng `--du-lieu-thu` (Tinh Anh, chia đợt), riêng sát thương Thuồng Luồng thì sửa file (cờ đó không nhận dữ liệu trùm). Seed 1..N cùng dải, nên các
biến thể so được với nhau theo cặp. "Gốc 200" = seed 1–200 cắt từ lần đo 500 lượt trước khi đổi.
Tinh Anh ghi theo thứ tự phòng 6 / 7 / 8–9 / 12–14 / 16–18 / 19 (Thường); TL = Thuồng Luồng, NT = Ngư Tinh (hạ % / trung vị giây hạ).

| Biến thể | Lượt | Thắng % | Phòng chết trung vị | Qua phòng 10 % | TL | NT |
|---|---|---|---|---|---|---|
| Gốc (20/30/60/50/60/50) | 500 | 39,2 | 13,0 | 74,6 | 93% / 62,1 s | 92% / 163,7 s |
| Gốc 200 | 200 | 41,0 | 13,0 | 74,5 | 97% / 60,7 s | 95% / 164,1 s |
| v1: 6–9 → 30/45/80 | 200 | 35,0 | **10,0** | 66,5 | 92% / 61,4 s | 85% / 155,9 s |
| v2: v1 + 12–14 70, 16–18 80, 19 70 | 200 | 28,0 | 12,0 | 66,5 | 92% / 61,4 s | 92% / 151,7 s |
| v3: v1 + chia_dot 1,0/0,9 + dot2_sau_giay 4 | 200 | 31,0 | 12,0 | 66,5 | 92% / 61,4 s | 89% / 155,0 s |
| v4: v2 + v3 | 200 | 23,5 | 12 | 66,5 | 92% / 61,4 s | 92% / 156,8 s |
| v5: 6–9 → 30/50/85, sau như v2 | 200 | 27,5 | 13 | 67,5 | 94% / 61,9 s | 87% / 158,3 s |
| v6: v5 + 12–14 80 | 200 | 23,5 | 13 | 67,5 | 94% / 61,9 s | 90% / 155,8 s |
| v7: v2 + TL sát thương ×1,25 | 200 | 27,5 | 12 | 64,5 | 89% / 61,6 s | 93% / 150,6 s |
| v8: v7 + 12–14 75, 16–18 85 | 200 | 22,0 | 12,0 | 64,5 | 89% / 61,6 s | 90% / 153,4 s |
| v7 (data thật) | 500 | 24,0 | 12,0 | 64,4 | 91% / 63,4 s | 90% / 157,1 s |
| v9: v7, 16–18 70 | 500 | 24,8 | 12,0 | 64,4 | 91% / 63,4 s | 87% / 155,3 s |
| v10: v7, 12–14 65, 16–18 70 | 500 | 25,2 | 12,0 | 64,4 | 91% / 63,4 s | 83% / 157,3 s |
| v11: v7, 12–14 60, 16–18 70 | 500 | 28,8 | **11,0** | 64,4 | 91% / 63,4 s | 87% / 158,9 s |
| **v13 (chọn): v7, 12–14 60, 16–18 70, 19 80** | 500 | **26,2** | **12** | **64,4** | 91% / 63,4 s | 86% / 160,1 s |

(v12, v11 + 16–18 75, bị dừng giữa chừng khi v13 đã vào giữa cửa.)

Rút ra:
- Tinh Anh phòng 6–9 hạ được qua phòng 10 từ 74,5% xuống 66,5%, rồi bão hòa: nâng tiếp 8–9 lên 85%, 7 lên 50% cũng không giảm thêm (v5 67,5%).
  Lượt chết ở phòng 10 gần hết do `lan_troi` (v2: 10/12), nên phần còn thiếu lấy từ sát thương Thuồng Luồng. Máu, báo trước và nhịp đòn giữ nguyên,
  nên thời gian hạ gần như không đổi (61,4 → 61,6 s, 200 lượt).
- Chia đợt (`chia_dot` 1,0/0,9, `dot2_sau_giay` 4) yếu hơn Tinh Anh (v3 31% so với v2 28%) và đẩy thêm quái cùng lúc ở 12–18, nên không dùng.
- Tinh Anh 12–14 là cần gạt mạnh nhất của nửa sau: mỗi 5–10 điểm làm thắng đổi 3–5 điểm. Lượt chết ở 12–14 cũng giữ phòng chết trung vị ở 12.
  Phòng 19 (phòng tinh anh) thì đẩy lượt chết về cuối chương mà không kéo trung vị xuống.

## 4. Chọn v13, và vì sao

Số đổi (28/10):

| File | Khóa | Từ → tới |
|---|---|---|
| `assets/data/ngan_sach.json` | `tinh_anh.ti_le.thuong` 6 / 7 / 8–9 | 20 / 30 / 60% → **30 / 45 / 80%** |
| | 12–14 / 16–18 / 19 | 50 / 60 / 50% → **60 / 70 / 80%** |
| | `tinh_anh.ti_le.ac_mong` (giữ +10 điểm) | 30 / 40 / 70 / 60 / 70 / 60% → 40 / 55 / 90 / 70 / 80 / 90% (1–4 giữ 10%) |
| `assets/data/trum/thuong_luong.json` | `don.A.st` / `B.st` / `B.st_vien` / `C.st` | 8 / 20 / 10 / 22 → **10 / 25 / 12 / 27** (×1,25; Ác Mộng D giữ 12) |

Lý do: v13 nằm giữa cửa hẹp ở mục 2 (thắng 26,2% cách sàn 1,2 điểm và cách điểm vỡ trung vị ≈ 29% khoảng 2,6 điểm), và qua phòng 10 là 64,4%, trong 45–65%.
Đây là bố trí đều nhất trong các biến thể đã thử. Phòng 1–4 không đổi: máu mất trung bình 0,7 / 4,9 / 7,6 / 7,5, y như trước.
Trùm phụ 63,4 s nằm trong 45–75 s. Ngư Tinh 160,1 s, nhanh hơn trước (163,7 s) nhưng vẫn trên trần 150 s của 02 §13 như trước khi đổi; số này không do lượt đổi này gây ra.

## 5. Kết quả xác nhận (500 lượt, data đã ghi)

`bao-cao/2026-10-28-mp-c1-trung-binh-sau-can-bang.json` (`tools/tong_hop_mo_phong.py`):
**thắng 26,2% · phòng chết trung vị 12 · qua phòng 10 64,4%**. Thuồng Luồng 354 trận, hạ 91%, trung vị 63,4 s; Ngư Tinh 153 trận, hạ 86%, trung vị 160,1 s.
Thua theo chặng: ≤ 10: 178 (48%), 11–19: 169, 20: 22. Khối Sắt Nung: 99% trận tới pha 3 ném trúng ≥ 1 lần.
Máu mất trung bình theo phòng: 6:22,7 7:18,0 8:22,4 9:19,5 10:10,2 12:24,8 13:18,6 14:18,2 16:15,8 17:12,1 18:11,7 19:12,2 20:11,2.

Bot `hoan_hao`, 20 seed, luyện trùm: Ngư Tinh Thường 20/20 thắng (210,4 s), Ngư Tinh Ác Mộng 20/20 (357,0 s), Thuồng Luồng Thường 20/20 (71,5 s),
Thuồng Luồng Ác Mộng 20/20 (109,7 s). Không chết lần nào.

## 6. Còn lại / lưu ý

- Thắng 26,2% chỉ cách sàn 25% khoảng một lần nhiễu. Mọi thay đổi sau này ở nửa sau chương (kỹ năng, Chợ, Ngư Tinh) cần đo lại cả ba số.
  Đẩy thắng lên trên ≈ 29% sẽ làm phòng chết trung vị rơi về 10–11.
- Lệch theo kỹ năng vượt ±15 điểm (`kim_lien_xa`, `kim_ban_cheo`, Song Kỹ, `thuy_ne_don`) thuộc story 003. Lượt này không sửa.
- Ngư Tinh trung vị 160 s, trên mục tiêu 90–150 s (02 §13). Số này đã trên trần từ trước lượt này.
