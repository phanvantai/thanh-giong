# Cân bằng chương 3 — story 006 AC4 (29/10/2026, luồng C)

Lượt này nhận lại việc dở của lượt cân bằng trước (bị dừng vì làm quá tải máy). Thay đổi của lượt đó chưa commit và chưa kiểm.
Lượt này **dừng sớm theo luật tải máy của chủ dự án**. Đo được 1 lần (200 lượt). Sau đó tải 1 phút của máy lên 136 vì các dự án khác
chạy iOS simulator, rustc, swift-frontend và node. Đã chờ 4 phút rồi kiểm một lần: tải còn 29, sau đó 25, vẫn trên 12. Theo luật, không
chạy thêm mô phỏng nào.

## 1. Việc nhận lại từ lượt trước

| Phần | Quyết định | Cơ sở |
|---|---|---|
| `src/bot/bot_brain.gd` `_shot_clear` (đường bắn thật của Đa Tia) | giữ | suite 0 lỗi |
| `src/bot/bot_sim.gd` (chẩn đoán phòng kẹt, `vo_so_cuoi`) | giữ | suite 0 lỗi |
| `tools/mo_phong.gd --chuoi-luot / --tieu-tien / --quang-cao`, `src/bot/chuoi_luot.gd`, `tests/test_chuoi_luot.gd` | giữ | suite 0 lỗi (5 test chuỗi lượt). Sửa: chú thích `## Lỗi cờ…` bị dính vào `_run_chain`, đã trả về `_check_options` |
| Máu quái chương 3 ×≈0,53 (`quai.json`) | giữ | **đo lại**, 28,5% (§2) |
| Rết Tinh Ác Mộng D `song` 1,5 → 2,5 s | giữ (sửa hiển thị theo lệnh) | chưa kiểm `hoan_hao` (§3) |
| Số trong docs 02 / 03 / 04 và các `_ghi_chu` trỏ tới `bao-cao/2026-10-29-can-bang-toan-game-story006.md` | **sửa** | báo cáo đó không có. Số "500 lượt 25,6%", "57,4 s", "116,0 s" không kiểm được. Đã thay bằng số đo của lượt này, và ghi các số thử của lượt trước là "không đo lại" |
| `tests/kich_ban/README.md` dòng 48 `gai:3 → gai:1` | giữ, **chưa kiểm** | lượt trước ghi là đã đo ở `--toc=1/4`; lượt này chưa chạy lại được (§5) |

Suite đầy đủ chạy trên trạng thái nhận lại: **737 test, 90.458 kiểm tra, 0 lỗi** (280,5 s). Sau đó lượt này chỉ đổi chuỗi `_ghi_chu`,
chú thích và docs. Không đổi số nào.

## 2. Mục tiêu 02 §13 cho chương 3 → đo → đạt / chưa

Lệnh đo (4 tiến trình, seed 1–200):
`tools/mo_phong_song_song.sh 4 --lan=200 --bot=trung_binh --chuong=3 --ho-so=res://tests/ho_so/giua_game.json --seed-dau=1`

| Mục tiêu §13 | Khoảng | Đo (200 lượt, `giua_game`, Thường) | Kết quả |
|---|---|---|---|
| Thắng chương 3, `trung_binh`, vòng 1 đầy + vòng 2 một nửa, vũ khí cấp 3 | 25–35% | **28,5%** (57/200); qua phòng 10: 76,5%; phòng chết trung vị 13 | ĐẠT (200 lượt; **chưa có lượt xác nhận 300**) |
| Trùm phụ Rết Tinh, thời gian hạ | 45–75 s | hạ 87%, trung vị **56,9 s** (p25 49,7 · p75 67,5), DPS 33,4 | ĐẠT |
| Trùm Mộc Tinh, thời gian hạ | 90–150 s | hạ 84%, trung vị **110,6 s** (p25 96,2 · p75 127,6), DPS 38,9 | ĐẠT |
| Mộc Tinh phá giáp | trung vị ≥ 3 / trận, ≥ 2 lần ở ≥ 70% trận | trung vị **6,5**, ≥ 2 lần ở **100%** trận | ĐẠT |
| DPS hiệu dụng phòng 10 / 20 so với bảng §11.1 (31 / 70) | lệch ≤ 25% | Rết 33,4 (+8%). Mộc 38,9 so với 70 là −44%, nhưng 03 §6 đặt máu Mộc Tinh theo số đo (V ≈ 0,4) | Rết ĐẠT · Mộc: bảng đã ghi "theo đo" |
| Ác Mộng chương 3, `day_du`, vũ khí cấp 5, không quảng cáo / ngọc | 30–45% | — | **CHƯA ĐO** (dừng vì tải) |
| `hoan_hao` luyện trùm Rết Tinh / Mộc Tinh, Thường + Ác Mộng, 20 seed | 0 chết | — | **CHƯA ĐO** (4 lượt nhỏ, dừng vì tải) |
| Phòng chiến đấu trung vị | 25–45 s | 20,0 s | CHƯA (ghi nhận, không chỉnh) |
| Cả lượt | 12–15 phút | lượt thắng trung vị 9,5 phút | CHƯA (ghi nhận, không chỉnh) |
| Sát thương nhận chương 3 | 15–30 mỗi đòn | không tính trong lượt này (lượt trước ghi TB 17,6, chưa kiểm) | CHƯA ĐO |

Các số khác từ cùng lần đo:
- Máu mất trung bình theo phòng: 1: 2,6 · 6: 11,6 · 8: 27,0 · 10: 28,0 · 12: 41,5 · 19: 28,9 · 20: 17,2.
- Thua theo chặng: phòng ≤ 10: 47 lượt (33%) · 11–19: 85 · 20: 11.
- Đòn kết liễu nhiều nhất: `khi_nem:qua_roi` 39 lượt.
- Theo sơ đồ: `c3_12` khó nhất, sạch 32,0 s, mất 61,3 máu, chết 16,1%. `c3_01` / `c3_09` / `c3_11` / `c3_12` lệch quá 30% so với trung vị
  bể 17,3 s.
- **Quái kẹt 9,87%**, so với 0,7% ở chương 2. Phần lớn có thể do Nấm Độc / Rễ Quỷ đứng yên (tốc 0) không có đường bắn, nhưng chưa tách số theo loại quái.

## 3. Thay đổi (từ → tới)

| File | Khóa | Từ → tới | Đo |
|---|---|---|---|
| `assets/data/quai.json` | `nam_doc.mau` / `re_quy.mau` / `ong_vo_ve.mau` / `khi_nem.mau` / `moc_nhan.mau` / `mam_go.mau` | 90 / 120 / 25 / 100 / 300 / 60 → **48 / 64 / 13 / 52 / 160 / 32** | thắng chương 3 28,5% (200 lượt). Trước khi đổi là 0,7% (số của lượt trước, không đo lại) |
| `assets/data/trum/ret_tinh.json` | `ac_mong_them.don.D.song` | 1,5 → **2,5 s** | sửa để vệt độc nhìn thấy được. Kiểm `hoan_hao` Ác Mộng chưa chạy |

Lượt này không đổi thêm số nào: 28,5% đã nằm trong khoảng, và tải máy không cho đo thêm. Không đổi gì ở chương 1–2.
Docs và `_ghi_chu` đã khớp với số đo: 02 §11.1 (đoạn 29/10 lượt 2) và §13 hàng chương 3; 03 §2.3 (đoạn máu 29/10) và §6 (Rết / Mộc);
04 §9 (ghi chú chuỗi lượt); `quai.json`; `ret_tinh.json`; `tests/test_chuong_3.gd` (chú thích); `docs/TESTING.md` dòng 8.

## 4. Công cụ chuỗi lượt (`--chuoi-luot`)

- Có mã, có 5 test đạt (`tests/test_chuoi_luot.gd`: chọn chương, vỏ sò + quảng cáo, mở chương / vũ khí / kỹ năng, tiêu tham lam, mốc).
- **Chưa chạy lần kiểm ngắn** (≤ 60 lượt, 2 tiến trình), vì tải máy. Chưa có số lệch mốc nào so với 04 §9.
- Lượt trước ghi trong 04 §9 rằng "bot tới mốc nhanh hơn nhiều". Không có báo cáo nào đi kèm, nên đã bỏ câu đó.

## 5. Kiểm

- Suite: 737 test, 0 lỗi, chạy trước các thay đổi chuỗi chú thích. JSON của `quai.json` / `ret_tinh.json` vẫn đọc được sau khi sửa `_ghi_chu`.
- Bản phát lại chương 1: `test_core_replay.gd::test_replay_files` trong suite phát lại mọi `tests/phat_lai/*.json` và đều khớp băm.
  Chưa chạy riêng `tools/phat_lai.gd`.
- Kịch bản `trum_moc_tinh.txt` / `trum_ho_tinh.txt` / `ket_thuc.txt` ở `--toc=1/4`: **CHƯA CHẠY** (dừng vì tải).

## 6. Còn lại

1. Xác nhận 300 lượt chương 3 Thường `giua_game` (seed 201–500), để đủ 500 lượt AC4.
2. 200 lượt Ác Mộng chương 3 `day_du` (30–45%), rồi 300 lượt xác nhận.
3. `hoan_hao --luyen-trum` 20 seed: Rết Tinh (phòng 10) và Mộc Tinh (phòng 20), Thường và Ác Mộng.
4. Chuỗi lượt ngắn ≤ 60 lượt (2 tiến trình), đọc lệch mốc 04 §9.
5. 3 kịch bản ở `--toc=1` và `--toc=4`, chạy từng cái một.
6. Đợt chạy ngoài giờ (chủ dự án lên lịch): chuỗi 400 lượt (cả `khong` và `moi_luot`), 1.000 lượt bot 0 lỗi.
7. Đã ghi nhận nhưng chưa chỉnh: phòng sạch 20 s và lượt 9,5 phút dưới khoảng §13; quái kẹt 9,9%; độ khó của `c3_12`.
