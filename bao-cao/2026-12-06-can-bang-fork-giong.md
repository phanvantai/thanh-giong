# Đo lại cân bằng chương 5 sau fork — bản Thánh Gióng (06/12/2026, ngày 2 fork)

Đo lại bot 200 lượt/độ khó trên repo fork `thanh-giong` (nhánh `feat/fork-cat-chuong-1-4`, sau commit
`a6458fb`), đối chiếu tiêu chí tuyệt đối docs/11 §6 — **không so Long Quân nữa** (tiêu chí lệch ≤ ±8 đã vô hiệu
trong fork; cân bằng +9,5 giữ nguyên theo quyết đã chốt, checklist fork §6). Lệnh khớp đúng bản gốc 04/11
(`bao-cao/2026-11-04-can-bang-c5-1.2.md`): `tools/mo_phong_song_song.sh 2 --lan=200 --seed-dau=1
--bot=trung_binh --chuong=5`, Thường dùng `--ho-so=res://tests/ho_so/giua_game.json`, Ác Mộng dùng
`--ho-so=res://tests/ho_so/day_du.json --do-kho=ac_mong`. Mô phỏng tất định, cùng seed.

## Kết quả — TRÙNG KHÍT từng con số với 04/11: fork không đổi cân bằng

| Tiêu chí (docs/11 §6) | Khoảng | 04/11 (LLQ) | 06/12 (fork) | Kết quả |
|---|---|---|---|---|
| Thắng chương 5, Thường `trung_binh` + `giua_game` | 25–35% | 28,5% (57/200) | **28,5% (57/200)** | ĐẠT |
| Phòng chết trung vị (Thường) | 11–14 | 12 | **12** | ĐẠT |
| Trùm phụ Châu Chấu Chúa (Thường) | 45–75 s | 60,5 s (hạ 93%) | **60,5 s (hạ 92%)** | ĐẠT |
| Trùm Yêu Khói Binh (Thường) | 90–150 s | 116,1 s (hạ 71%) | **116,1 s (hạ 71%)** | ĐẠT |
| Tre Ngà mỗi trận (tới trùm) | trung vị ≥ 3 | 8,5 (≥ 3 ở 98,8%) | **8,5 (≥ 3 ở 98,8%)** | ĐẠT |
| Ác Mộng `day_du` | 30–45% | 42,0% (84/200) | **42,0% (84/200)** | ĐẠT |
| Ác Mộng: phòng chết TV / trùm phụ / trùm cuối / Tre Ngà | — | 8 / 59,5 s / 115,7 s / TV 9 | **8 / 59,5 s / 115,7 s / TV 9** | ĐẠT |

Số phụ khác cũng trùng: qua P10 Thường 67,5% / Ác Mộng 61,0%; thua theo chặng Thường 65/55/23, Ác Mộng 78/27/11;
quái kẹt Thường 0,05%, Ác Mộng 0,07%; 0 `SCRIPT ERROR`, 0 lượt lỗi/kẹt. Số liệu thô:
`bao-cao/mp-2026-12-06-thuong.json`, `bao-cao/mp-2026-12-06-ac-mong.json` (mỗi file 200 lượt).

## Ghi chú (không phải tiêu chí §6 — quan sát cũ, không chặn fork)

- Vài kỹ năng lệch qua P10 / thắng chương vượt ±15 điểm % (02 §13) ở mẫu nhỏ, cả hai độ khó
  (vd. Thường: `tho_rua_vang` −33,2; Ác Mộng: `kim_ban_nguoc` −34,5) — cùng nhóm quan sát đã có từ 04/11.
- 3 sơ đồ lệch thời gian sạch > 30% so với trung vị bể (c5_01 nhanh hơn; c5_08/c5_09 chậm hơn) — như 04/11.
- Khối Sắt Nung: bot không nhặt/ném (0% — tiêu chí 02 §13 ≥ 60%) — như 04/11; bot chưa có chuẩn dùng Khối Sắt Nung.
- Cả 3 ghi lại để R&D/CEO đối chiếu khi rà cân bằng kỹ năng/sơ đồ ở kỳ sau; không chỉnh số trong kỳ này.

## Kết luận

**Giữ nguyên toàn bộ số cân bằng chương 5.** Không áp phương án (a)/(b) của báo cáo 04/11 (chỉnh `lon_bong`),
vì tiêu chí so sánh với Long Quân đã vô hiệu trong fork và mọi chỉ số tuyệt đối đều ĐẠT.
