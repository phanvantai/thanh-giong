# Kịch bản chạm (docs/07 §9.4) — giá trị mong đợi

Chủ thư mục: luồng Q. Chạy trong `games/lac-long-quan/godot/`, `GODOT` = `/Applications/Godot.app/Contents/MacOS/Godot`:

```bash
GODOT --path . --always-on-top -- --kich-ban=res://tests/kich_ban/<file>.txt <cờ> [--toc=4]
```

**Đạt** khi: mã thoát 0, không dòng `LỖI kịch bản`, và mọi dòng `KIỂM dòng N: ...` khớp bảng dưới. Kết quả không phụ thuộc `--toc`
(đã chạy cả `--toc=1` và `--toc=4`, cùng giá trị). Ảnh `anh <file>` lưu ở
`~/Library/Application Support/Godot/app_userdata/Lạc Long Quân- Trừ Yêu/anh/`.
Kịch bản phụ thuộc sơ đồ `c1_01` (vị trí tảng đá) và luật/AI hiện tại: đổi sơ đồ, AI Tôm Binh, tốc chạy hay luật Long Khí thì số ở đây đổi —
chạy lại, xem lại ảnh, cập nhật bảng (luồng Q), giống `phat_lai.gd --ghi-lai`.

Đo lần cuối: 18/10/2026, M0b lượt kiểm 3, Mac M1 Pro — cả 5 file đạt (`co_ban`, `cham_dup` ở `--toc=1` và `--toc=4`, ba file còn lại ở `--toc=4`), mọi bảng dưới không đổi số
(lượt 2 thêm `goc_da.txt` sau khi A sửa va góc).

## co_ban.txt — `--seed=5` (không bất tử)

Đi, chạm vùng HUD bị bỏ, đứng yên tự đánh, chọn thẻ, đi qua cửa sang phòng 2.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 6 | man_hinh | `phong` |
| 7 | phong | `1` |
| 8 | mau | `100/100` |
| 9 | vi_tri | `136,392` (ô P) |
| 10 | trang_thai | `standing` |
| 16 | trang_thai | `moving` |
| 19 | vi_tri | `159,392` |
| 20 | trang_thai | `attacking` (hoặc `windup`) |
| 26 | vi_tri | `159,392` (chạm y = 20 trong dải HUD bị bỏ; log cuối có dòng "nằm ngoài vùng nhận chạm — bị bỏ như chạm thật") |
| 30 | trang_thai | `attacking` (hoặc `windup`) |
| 32 | so_quai | `5` (≥ 1) |
| 36 | man_hinh | `chon_the` |
| 39 | man_hinh | `phong` |
| 40 | ky_nang | `moc_hut_nhua:1` |
| 41 | so_quai | `0` |
| 50 | vi_tri | `165,392` |
| 55 | vi_tri | `165,21` |
| 60 | phong | `2` |
| 61 | vi_tri | `136,392` |

Ảnh: `co_ban_chon_the.png` (chụp ngay lúc World chờ thẻ — thẻ đang lật, có thể chỉ thấy tiêu đề + nút Đổi), `co_ban_phong_2.png`.

## cham_dup.txt — `--seed=5 --bat-tu`

Luật chạm đúp 02 §2.3. Long Khí chỉ đầy ở phòng 3 (≈ 33 s đứng đánh).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 10 | long_khi | `1` (chưa đầy) |
| 13 | trang_thai | **không** `dragon` (`attacking`) — chạm đúp đúng luật nhưng chưa đầy |
| 19 | long_khi | `41` |
| 26, 44 | vi_tri | `160,392` |
| 35 | phong | `2` |
| 37 | long_khi | `83` |
| 53 | phong | `3` |
| 55 | long_khi | `100` |
| 56 | so_quai | `4` (≥ 1) |
| 65, 74, 82, 89, 98 | trang_thai | **không** `dragon` (3a giữ 200 ms; 3b xê dịch 8 px; 3c cách 300 ms; 3d cách 30 px; 3e cú 2 kéo 4 px) |
| 66, 75, 83, 90, 99 | long_khi | `100` (không bị tiêu) |
| 105 | trang_thai | `dragon` |
| 106 | long_khi | `0` |
| 109 | trang_thai | không `dragon` (hết 2,0 s) |
| 113 | trang_thai | không `dragon` (Long Khí chưa đầy lại) |

Ảnh: `cham_dup_hoa_rong.png`. (M0b chưa có hình rồng nước — `Chain` là M1; Long Quân chỉ đổi màu.)

## chon_the_nut.txt — `--seed=5 --bat-tu` (từ luồng F)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 4 | man_hinh | `chon_the` |
| 6 | man_hinh | `phong` |
| 7 | ky_nang | `moc_hut_nhua:1` |

## tam_dung_bo_luot.txt — `--seed=5 --bat-tu` (từ luồng F)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 5 | man_hinh | `tam_dung` |
| 7 | man_hinh | `phong` |
| 11 | man_hinh | `ket_qua` (ảnh `tam_dung_ket_qua.png`: bảng "BỎ LƯỢT", "Chương 1 · phòng 1", nút "Chơi lại") |

## goc_da.txt — `--seed=5 --bat-tu` (Q, lượt kiểm 2)

Lỗi kẹt góc ở lượt kiểm 1: ở x = 148 hình tròn bán kính 5 chồng góc đá hàng 12 (x 112–144) 1 px. Trước khi sửa: đứng mãi ở `148,210`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 9 | man_hinh | `phong` |
| 10 | vi_tri | `136,392` |
| 18 | vi_tri | `148,392` |
| 24 | vi_tri | `148,283` (chưa tới đá) |
| 26 | vi_tri | `148,211` (đang vòng góc) |
| 28 | vi_tri | `149,103` (đã qua góc; **không** được là `148,21x`) |

Ảnh: `goc_da.png`.

## Ghi chú viết kịch bản

- Tọa độ px logic màn 270 × 480; phòng lệch (7, 40), ô 16 px. Chạm điều khiển phải ở y ≥ 40 (dải HUD bị bỏ).
- `keo DX DY GIAY` giữ ngón ở cuối đoạn kéo → nhân vật đi tiếp tới khi `nha`. Kéo ≥ 17 px (0,6R) là tốc tối đa 72 px/s.
- Va tường đẩy ra theo pháp tuyến từ điểm gần nhất (A sửa sau lượt kiểm 1): lệch vào góc đá thì **trượt qua góc** (chậm lại một chút khi
  vòng góc); chỉ đi thẳng vào mặt đá (tâm nằm trong bề ngang đá) mới bị chặn. Xem `goc_da.txt`.
- `cho_the` / `cho_phong` hết giờ 120 s mô phỏng thì báo lỗi; `cho` lúc đang chọn thẻ / tạm dừng trôi theo thời gian thật × `--toc`.
