# TESTING — Lạc Long Quân: Trừ Yêu

Dành cho **agent kiểm thử** (luồng Q) và chủ dự án khi chơi thử. Khung đầu do luồng A viết ở M0b; chủ file: luồng Q (cập nhật mỗi mốc).
Mọi lệnh chạy trong `games/lac-long-quan/godot/`; `GODOT` = `/Applications/Godot.app/Contents/MacOS/Godot`. Báo cáo vào `../bao-cao/YYYY-MM-DD-<việc>.md`.

## 1. Kiểm thử tự động (headless)

| # | Lệnh | Mong đợi |
|---|---|---|
| 1 | `GODOT --headless --path . --import` | Không `SCRIPT ERROR` (lần đầu / sau khi có asset mới) |
| 2 | `GODOT --headless --path . -s res://tests/run_tests.gd` | Dòng cuối `N test, M kiểm tra, 0 lỗi`, mã thoát 0. Lọc: `-- --loc=test_core_input` |
| 3 | `GODOT --headless --path . -s res://tools/phat_lai.gd` | Mỗi `tests/phat_lai/*.json`: 3 dòng `lần 1/2/3` cùng băm và chữ `khớp` (tiêu chí M0b (2)) |
| 4 | `GODOT --headless --path . -s res://tools/do_hieu_nang.gd` | `Cảnh xấu nhất ... ĐẠT` (bước TB ≤ 500 µs) và `Mô phỏng 10 phút ... ĐẠT` (< 20 s, tiêu chí M0b (3)) |
| 5 | `GODOT --headless --path . -s res://tools/mo_phong.gd -- --tong-phut=10` | Dòng `Tiêu chí M0b (3) … ĐẠT` (10 phút < 20 s; đo 18/10: ≈ 4,8 s) |
| 6 | `GODOT --headless --path . -s res://tools/mo_phong.gd -- --lan=20 --seed=1 --kiem-phat-lai` | Mọi dòng `phát lại khớp`, mã thoát 0. `KẸT` / `LỖI` = lỗi thật (báo luồng C). Cờ đầy đủ ở đầu `tools/mo_phong.gd` |

Các dòng `KIỂM dòng N: ...` / `LỖI kịch bản dòng N: ...` in ra trong lúc chạy (2) là của test kịch bản cố ý sai — chỉ dòng `FAIL` mới là lỗi.
Rò rỉ lúc thoát (`ObjectDB instances were leaked`, `resources still in use`): lõi `scripts/core/` đã hết (18/10) — nay **thấy là lỗi thật**,
chạy lại với `--verbose` để biết tài nguyên nào rồi báo luồng sở hữu file. Ngoại lệ đã biết: dưới `--headless` (driver âm Dummy) tiến trình có
phát âm có thể in hai dòng này khi thoát (hành vi engine, luồng E) — bot/Q lọc log chỉ coi `SCRIPT ERROR` là lỗi.

Bộ test lõi (luồng A): `tests/test_core.gd` (RNG tách luồng, lưới/đường bắn/va tường, công thức sát thương 02 §11 với ví dụ tính tay,
đạn và trần đạn, đi/dừng 0,06/0,04 s, tự đánh 0,08 + 0,10 s, hủy đòn, chọn mục tiêu, xuyên, đạn chạm đá, bất tử 0,6 s, "Né!", chạm thân,
gai, luồng phòng → thẻ → cửa, đổi thẻ, chết/hồi sinh, nạp lại lúc chờ hồi sinh, rút thẻ, ngân sách/Tinh Anh, đợt 2),
`tests/test_core_input.gd` (cần nổi, vùng chết, chạm đúp đúng/sai luật 07 §7, InputFrame, bàn phím, chạm vùng HUD, kịch bản chạm),
`tests/test_core_replay.gd` (tất định 3 lần, ghi → JSON → phát lại 3 lần cùng băm, seed 64 bit, lưu đầu phòng → tải → chơi tiếp cùng băm,
SaveIO `.bak`, mọi bản ghi `tests/phat_lai/`).

Đổi luật có chủ ý làm lệch `bam_cuoi`: `GODOT --headless --path . -s res://tools/phat_lai.gd -- --ghi-lai` (ghi rõ lý do trong commit).
Tạo bản ghi mới: `... -s res://tools/phat_lai.gd -- --tao=res://tests/phat_lai/<tên>.json --seed=N --giay=150 --bat-tu`.

## 2. Kịch bản chạm (có hình, macOS) — docs/07 §9.4

```bash
GODOT --path . --always-on-top -- --kich-ban=res://tests/kich_ban/co_ban.txt --seed=5
```
Lệnh kịch bản: `cham X Y`, `giu X Y`, `keo DX DY GIAY`, `nha`, `cham_dup X Y`, `cho GIAY`, `cho_the`, `cho_phong`, `cho_ket_qua`, `chon N` (N từ 1),
`nut <chữ>`, `anh <file.png>`, `kiem <muc>`, `thoat`. Tọa độ px logic màn hình 270 × 480 (dải HUD y < 40 không nhận chạm điều khiển).
Bộ đọc lệnh: `scripts/input/script_input.gd`; sự kiện chạm đi qua `JoystickLogic` thật (`cham_dup` = 2 cú gõ giữ 50 ms cách 83 ms).
Giá trị mong đợi của từng file: `tests/kich_ban/README.md`. Hiện có (M0b, 18/10 đều đạt):

| File | Cờ | Kiểm |
|---|---|---|
| `co_ban.txt` | `--seed=5` | Đi, chạm dải HUD bị bỏ, đứng yên tự đánh, chọn thẻ, đi qua cửa sang phòng 2 |
| `cham_dup.txt` | `--seed=5 --bat-tu` | Chạm đúp khi chưa đầy bị bỏ; 5 cách sai luật (giữ > 150 ms, xê dịch > 6 px, cách > 250 ms, xa > 24 px, kéo giữa hai cú) không Hóa Rồng; đúng luật khi đầy → `dragon`, Long Khí 0 |
| `chon_the_nut.txt` | `--seed=5 --bat-tu` | Chạm thẻ bằng nút (chống chạm nhầm 0,3 s) |
| `tam_dung_bo_luot.txt` | `--seed=5 --bat-tu` | Tạm dừng → Tiếp tục → Bỏ lượt hai bước → Kết quả |
| `goc_da.txt` | `--seed=5 --bat-tu` | Lệch vào góc đá 1 px rồi đi thẳng lên → trượt qua góc, không kẹt (lỗi lượt kiểm 1, đã sửa) |

Thêm: xong kịch bản tự thoát, mã 1 nếu có lỗi kịch bản (lệnh lạ, `nut` không thấy nút, `chon` khi không có thẻ, hết giờ chờ 120 s).
`nut <chữ>` khớp chữ nút **hoặc** tooltip (`nut ≡` = tạm dừng; `nut <tên thẻ>`). `kiem man_hinh` ∈ `phong, chon_the, hoi_sinh, tam_dung, ket_qua, kiem_chu`;
`kiem trang_thai` ∈ `standing, moving, windup, attacking, dragon, dead`. Chụp: `-- --seed=5 --cho=3 --anh=/đường/dẫn.png` (kèm `.json` vị trí đạn);
máy tự chơi `-- --tu-dong[=mức] --toc=4`; hiệu năng có vẽ `-- --do-hieu-nang [--khung=900]` (tiêu chí M0b (5)); ảnh chữ `-- --kiem-chu --cho=1 --anh=...`
(tiêu chí M0b (6)).

**Thư mục kiểm thử**: có bất kỳ cờ kiểm thử nào (`--seed, --kich-ban, --anh, --tu-dong, --bat-tu, --do-hieu-nang, --kiem-chu, --ho-so`) thì hồ sơ + lượt lưu
nằm ở `user://kiem_thu/`, không đụng hồ sơ thật; `--moi` khi đó chỉ xóa thư mục kiểm thử; ngôn ngữ mặc định `vi` (`--ngon-ngu=en` để thử tiếng Anh).
Kịch bản lưu/tải (`luu_giua_luot`, `chet_tat_app`, M2) thêm `--menu` (hoặc `--tiep-tuc`) để đi đường người chơi.

## 3. Chơi thử trên Mac (M0b)

| # | Việc | Mong đợi |
|---|---|---|
| 1 | `GODOT --path .` | Cửa sổ dọc 540 × 960, nền `#1E1A16` lúc khởi động, không logo Godot |
| 2 | Kéo chuột ở bất kỳ đâu dưới dải HUD | Long Quân chạy theo hướng kéo; kéo ≥ 17 px là tốc tối đa; kéo quá 28 px gốc cần trượt theo |
| 3 | Thả chuột | Dừng gần như ngay; sau ~0,2 s tự ném lao vào Tôm Binh gần nhất có đường bắn |
| 4 | Chạm nhanh hai lần | Long Khí chưa đầy: thanh rung; đầy: Hóa Rồng 2 s |
| 5 | Hạ hết quái | Cửa đồng mở, 1 s sau 3 thẻ hiện; chọn thẻ (chạm hoặc phím 1/2/3), đi vào cửa → phòng 2 |
| 6 | Tắt app giữa phòng 2, mở lại | (Khi có Làng — luồng F) "Tiếp tục lượt" vào lại **đầu** phòng 2 |

## 4. Phiếu chấm agent chơi thử (docs/07 §9.7)

Ở cuối M1, M2, M3, M4, M5: một agent **khác** agent lập trình chơi bằng kịch bản chạm + bot có hình + xem ảnh. Chấm 0–10 mỗi mục, kèm nhịp phòng,
độ khó cảm nhận, danh sách lỗi (chặn / thường / nhỏ). Báo cáo `bao-cao/YYYY-MM-DD-choi-thu-<mốc>.md`. **Đạt** khi ba mục đều ≥ 7 và 0 lỗi chặn.

| Điểm | Đã tay | Đọc được | Công bằng khi chết |
|---|---|---|---|
| 0 | Trúng đòn không có phản hồi thấy/nghe được; điều khiển trễ hoặc trôi | Không phân biệt được đạn địch với nền ở nhiều cảnh | Chết mà không biết vì sao |
| 4 | Có chớp trắng/số nổi/tiếng nhưng nhạt hoặc lệch nhịp; dừng tay không bắn ngay | Đạn đọc được ở cảnh thường, lẫn ở cảnh trùm hoặc Ác Mộng | Biết vì sao nhưng nhiều lần không né được dù đã đọc đúng |
| 7 | Mọi phản hồi 02 §12 có mặt và khớp nhịp; né sát có "Né!"; chuyển chạy–bắn không vướng | Mọi đạn và vạch báo trước đọc được ở mọi cảnh đã chơi, kể cả ảnh 50% | Mỗi lần chết đều chỉ ra được đòn nào và lẽ ra phải né thế nào |
| 10 | Muốn chơi tiếp chỉ vì cảm giác đánh; Hóa Rồng và hạ trùm có cao trào rõ | Đọc được ngay lần đầu thấy đòn mới, không cần học | Chết luôn thấy là lỗi của mình; màn Kết quả nói đúng nguyên nhân |

Mẫu báo cáo:
```
# Chơi thử <mốc> — YYYY-MM-DD
Bản: <commit>  ·  Máy: Mac / <điện thoại>
Đã tay: x/10 — ...      Đọc được: x/10 — ...      Công bằng khi chết: x/10 — ...
Nhịp phòng: ...         Độ khó cảm nhận: ...
Lỗi chặn: ...           Lỗi thường: ...           Lỗi nhỏ: ...
```
