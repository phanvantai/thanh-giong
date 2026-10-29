# TESTING — Lạc Long Quân: Trừ Yêu

Dành cho **agent kiểm thử** (luồng Q) và chủ dự án khi chơi thử. Khung đầu do luồng A viết ở M0b; chủ file: luồng Q (cập nhật mỗi mốc).
Mọi lệnh chạy ở gốc repo; `GODOT` = `/Applications/Godot.app/Contents/MacOS/Godot`. Báo cáo vào `bao-cao/YYYY-MM-DD-<việc>.md`.

## 1. Kiểm thử tự động (headless)

| # | Lệnh | Mong đợi |
|---|---|---|
| 1 | `GODOT --headless --path . --import` | Không `SCRIPT ERROR` (lần đầu / sau khi có asset mới) |
| 2 | `GODOT --headless --path . -s res://tests/run_tests.gd` | Dòng cuối `N test, M kiểm tra, 0 lỗi`, mã thoát 0. Lọc: `-- --loc=test_core_input` |
| 3 | `GODOT --headless --path . -s res://tools/phat_lai.gd` | Mỗi `tests/phat_lai/*.json`: 3 dòng `lần 1/2/3` cùng băm và chữ `khớp` (tiêu chí M0b (2)) |
| 4 | `GODOT --headless --path . -s res://tools/do_hieu_nang.gd` | `Cảnh xấu nhất ... ĐẠT` (bước TB ≤ 500 µs) và `Mô phỏng 10 phút ... ĐẠT` (< 20 s, tiêu chí M0b (3)) |
| 5 | `GODOT --headless --path . -s res://tools/mo_phong.gd -- --tong-phut=10` | Dòng `Tiêu chí M0b (3) … ĐẠT` (10 phút < 20 s; đo 18/10: ≈ 4,8 s) |
| 6 | `GODOT --headless --path . -s res://tools/mo_phong.gd -- --lan=20 --seed=1 --kiem-phat-lai` | Mọi dòng `phát lại khớp`, mã thoát 0. `KẸT` / `LỖI` = lỗi thật (báo luồng C). Cờ đầy đủ ở đầu `tools/mo_phong.gd` |
| 7 | `GODOT --headless --path . -s res://tools/mo_phong.gd -- --chuong=2 --lan=20 --bot=trung_binh --bat-tu --dung-phong=10` | (story 005) Chương 2 phòng 1–9: 20 dòng `dừng phòng 10`, 0 `KẸT` / `LỖI` / `SCRIPT ERROR`, "Quái kẹt" ≈ 1%. Thêm `--vu-khi=riu_xeo` để chạy bằng Rìu Xéo. Đo 28/10: 20/20 dừng phòng 10, phòng sạch trung vị 25 s, quái kẹt 0,7% |
| 8 | `GODOT --headless --path . -s res://tools/mo_phong.gd -- --chuoi-luot=400 --tieu-tien=tham_lam --quang-cao=khong --bot=trung_binh --seed-dau=1 --im` | (story 006 AC5, 29/10) Mô phỏng chuỗi lượt 04 §9 / 07 §9.3: lượt nối nhau từ hồ sơ trống, tiêu tham lam, in giờ chơi tới từng mốc (`thang_c1` … `day_du`) và lệch so với khoảng mục tiêu (≤ 30%). `--quang-cao=moi_luot` = +50% vỏ sò mọi lượt + hồi sinh bằng quảng cáo (so với `khong`: nhanh hơn ≤ 35%). Luật giữa lượt ở `src/bot/chuoi_luot.gd`, test `tests/test_chuoi_luot.gd`. Một chuỗi chạy tuần tự (thời gian chưa đo, 29/10) — chạy nhiều seed song song bằng nhiều tiến trình, lấy trung vị |

Các dòng `KIỂM dòng N: ...` / `LỖI kịch bản dòng N: ...` in ra trong lúc chạy (2) là của test kịch bản cố ý sai — chỉ dòng `FAIL` mới là lỗi.
Rò rỉ lúc thoát (`ObjectDB instances were leaked`, `resources still in use`): lõi `src/core/` đã hết (18/10) — nay **thấy là lỗi thật**,
chạy lại với `--verbose` để biết tài nguyên nào rồi báo luồng sở hữu file. Ngoại lệ đã biết: dưới `--headless` (driver âm Dummy) tiến trình có
phát âm có thể in hai dòng này khi thoát (hành vi engine, luồng E) — bot/Q lọc log chỉ coi `SCRIPT ERROR` là lỗi.

Bộ test lõi (luồng A): `tests/test_core.gd` (RNG tách luồng, lưới/đường bắn/va tường, công thức sát thương 02 §11 với ví dụ tính tay,
đạn và trần đạn, đi/dừng 0,06/0,04 s, tự đánh 0,08 + 0,10 s, hủy đòn, chọn mục tiêu, xuyên, đạn chạm đá, bất tử 0,6 s, "Né!", chạm thân,
gai, luồng phòng → thẻ → cửa, đổi thẻ, chết/hồi sinh, nạp lại lúc chờ hồi sinh, rút thẻ, ngân sách/Tinh Anh, đợt 2),
`tests/test_core_input.gd` (cần nổi, vùng chết, chạm đúp đúng/sai luật 07 §7, InputFrame, bàn phím, chạm vùng HUD, kịch bản chạm),
`tests/test_chuong_2.gd` (story 005: 5 quái chương 2 theo 03 §2.2 — bầy Cáo Lửa, Ma Trơi mờ/ẩn/hiện bắn quạt, Dơi bật lùi và không dính người,
bóng giả Hồ Ly, khiên + đâm giáo Yêu Binh; 14 sơ đồ c2_* theo luật thiết kế màn (dùng lại `test_phong.gd::kiem_thiet_ke_man` /
`kiem_be_da_dang`, lối ≥ 3 ô bắt buộc), chuong.json chương 2, chuỗi rút sơ đồ 200 lượt, bể quái theo phòng, bot qua phòng 1–4; Rìu Xéo: tầm 96 / 120,
về tay ≈ 1,28 s, xuyên + 2 lần mỗi quái, chạm tường quay về, một loạt bay cùng lúc, cấp 5 nảy, Nảy Tường / Xuyên Giáp),
`tests/test_chuong_3.gd` (story 006: 5 quái chương 3 + Mầm Gỗ theo 03 §2.3 — Nấm Độc phun 6 bào tử + mây độc khi chết (chỉ hại người chơi),
Rễ Quỷ bắn → chui → vòng đỏ dưới chân → trồi 25, Ong bầy 5 vòng 60 px rồi lao từng con cách 0,3 s (vạch ≥ 0,45 s, ngoài trần quái), Khỉ chỉ ở sơ đồ ≥ 3
điểm `h` + nhảy lên điểm cao + vòng quả 16 px 0,9 s → 22, Mộc Nhân dậm đất vòng 32 px → 28 + 12 viên, tên đòn / mẹo; vật chương 3: nấm phấn → mây độc hai
phía, rễ trồi thành tường tạm 3 s sau vạch nứt 0,8 s (không trồi dưới người), tổ ong mật hồi 5%, chiêng rừng đẩy lùi + choáng, nghỉ 12 s, băm chương 1–2 không
đổi; 14 sơ đồ c3_* (luật thiết kế màn, lối ≥ 3 ô, điểm s đứng vừa hb 9, rễ trồi không cắt phòng / chặn cửa), chuong.json chương 3, chuỗi rút 200 lượt (phòng 19
cấp 3, phần lớn Vòng Cây Cổ), bể quái, `--phong=N`, bot qua phòng 1–4; Long Châu: dữ liệu + Lò Đúc, lái ≤ 180°/s, Chậm 15% / 25%, cấp 5 nảy 2 lần giảm dần,
khiên Yêu Binh không chặn; hàng vũ khí cầm tay `WorldView.weapon_row`),
`tests/test_core_replay.gd` (tất định 3 lần, ghi → JSON → phát lại 3 lần cùng băm, seed 64 bit, lưu đầu phòng → tải → chơi tiếp cùng băm,
SaveIO `.bak`, mọi bản ghi `tests/phat_lai/`).
Story 005 sửa chơi thử (giao diện): `tests/test_bi_ha.gd` (mọi id đòn gây chết chương 1–2 — rút từ `assets/data/trum/*.json` + mã `src/core/ai/*.gd`,
`props.gd` — có tên `don.*` vi + en; "Bị hạ bởi" không in mã thô; mẹo riêng cho từng đòn của Cáo Ba Đuôi / Hồ Tinh và 5 quái chương 2),
`tests/test_goi_y_c2.gd` (gợi ý trùm theo `meo.json › goi_y_trum`, Hồ Tinh pha 2/3, gợi ý cống `=`, "Hết bản thử — Cáo Ba Đuôi đã bị trừ").

Đổi luật có chủ ý làm lệch `bam_cuoi`: `GODOT --headless --path . -s res://tools/phat_lai.gd -- --ghi-lai` (ghi rõ lý do trong commit).
Tạo bản ghi mới: `... -s res://tools/phat_lai.gd -- --tao=res://tests/phat_lai/<tên>.json --seed=N --giay=150 --bat-tu`.

## 2. Kịch bản chạm (có hình) — docs/07 §9.4

> **CẤM chạy Godot có cửa sổ trên Mac** (không `GODOT --path .` trần, không `--always-on-top`, không `--write-movie`) — chủ dự án
> đã phàn nàn 19/10 ("sao tao vẫn thấy chạy game trên máy mac??"). Trên Mac chỉ `--headless`. Mọi việc cần hình / chạm / quay khung:
> Pixel 3 qua `tools/pixel3.sh` (`giu <tên>` → `chay <cờ>` / `quay` / `anh` / `lay_anh` → `tha <tên>`, §5).
> Từ 19/10 22:00 `project.godot` ép `display/display_server/driver.macos="headless"` + âm `Dummy` (luồng A): mọi lần chạy Godot trên macOS,
> kể cả quên `--headless`, dùng display server headless từ đầu — không cửa sổ nào kịp chớp. Lớp thứ hai: `main.gd::cam_cua_so_mac` thoát
> **mã 4**. Agent **không** được dùng `--display-driver macos` hay `LLQ_CHO_CUA_SO_MAC=1` (chỉ chủ dự án). Vẫn ghi `--headless` cho rõ.

```bash
tools/pixel3.sh chay --kich-ban=res://tests/kich_ban/co_ban.txt --seed=5 && tools/pixel3.sh doi   # Pixel 3 (có ảnh)
# Phần `kiem` chạy được HEADLESS trên Mac (lệnh `anh` tự bỏ qua + cảnh báo, từ 19/10 18:48) — không mở cửa sổ:
GODOT --headless --path . -- --kich-ban=res://tests/kich_ban/co_ban.txt --seed=5 --toc=4
```
Lệnh kịch bản: `cham X Y`, `giu X Y`, `keo DX DY GIAY`, `nha`, `cham_dup X Y` (lúc bảng Hồi sinh? mở: chạm vào giao diện; `cham @<chữ nút>` / `cham_dup @<chữ nút>` = giữa nút đó), `cho GIAY`, `cho_the`, `cho_phong`, `cho_ket_qua`, `chon N` (N từ 1),
`nut <chữ>`, `anh <file.png>`, `kiem <muc>`, `thoat`, M2 `mo_lai` (tắt app rồi mở lại: bỏ lượt đang chạy, đọc lại hồ sơ + lượt lưu từ đĩa,
tiếp tục như người chơi mở app — đầu phòng đã lưu, hoặc bảng Hồi sinh? nếu chết chưa chọn). Tọa độ px logic màn hình 270 × 480 (dải HUD y < 40 không nhận chạm điều khiển).
Bộ đọc lệnh: `src/input/script_input.gd`; sự kiện chạm đi qua `JoystickLogic` thật (`cham_dup` = 2 cú gõ giữ 50 ms cách 83 ms).
Giá trị mong đợi của từng file: `tests/kich_ban/README.md`. Hiện có (29/10 tối story 007 W3: cả 36 file trong bảng đạt headless ở `--toc=1` và `--toc=4`, cùng số, khớp README — đổi có chủ ý: `vo_dau` seed 5 → 38 + mốc chờ, `vo_dau_phia_minh` mốc chờ, `luu_giua_luot` dòng 55 (phòng 2–4 hai đợt), `thu_thach_ngay` ngày 29/10 → 30/12 + `meta_007` dòng 71 (8 luật lõi thử thách bật), `lang_luot` dòng 44 (sàn 150 vỏ sò lượt đầu đời của story 006); 28/10 story 004 phần 1: thêm `lang_luot`; 28/10 story 002: cả 19 file đạt headless ở `--toc=1` và `--toc=4`, cùng số, khớp mọi giá trị mong đợi trong README; `luu_giua_luot` và `chet_tat_app` chạy riêng, không song song):

| File | Cờ | Kiểm |
|---|---|---|
| `co_ban.txt` | `--seed=5` | Đi, chạm dải HUD bị bỏ, đứng yên tự đánh, chọn thẻ, đi qua cửa sang phòng 2 |
| `cham_dup.txt` | `--seed=5 --bat-tu --long-khi=90 --phong=10` | Chạm đúp khi chưa đầy bị bỏ; 5 cách sai luật (giữ > 150 ms, xê dịch > 6 px, cách > 250 ms, xa > 24 px, kéo giữa hai cú) không Hóa Rồng; đúng luật khi đầy → `dragon`, Long Khí 0 |
| `chon_the_nut.txt` | `--seed=2 --bat-tu` | Chạm thẻ bằng nút (chống chạm nhầm 0,3 s) |
| `tam_dung_bo_luot.txt` | `--seed=5 --bat-tu` | Tạm dừng → Tiếp tục → Bỏ lượt hai bước → Kết quả |
| `goc_da.txt` | `--seed=5 --bat-tu` | Lệch vào góc đá 1 px rồi đi thẳng lên → trượt qua góc, không kẹt (lỗi lượt kiểm 1, đã sửa) |
| `hoa_rong.txt` | `--seed=5 --long-khi=100 --phong=10` | (M1) Hóa Rồng ở phòng Thuồng Luồng: bất tử trong lúc hóa (máu không đổi, không `--bat-tu`), tự lao, trùm mất máu, hết sau 3,0 s (A 22:00; trước 2,0 s) |
| `hoa_rong_hoi_rong.txt` | `--seed=5 --bat-tu --long-khi=100 --phong=10 --ky-nang=tr_hoi_rong` | (M1) Hơi Rồng: còn rồng ở 3,3 s, hết ở 3,7 s |
| `mieu.txt` | `--seed=5 --bat-tu --phong=5` | (M1) Miếu: tới bàn thờ → màn Miếu → Thần khí (seed 5: `tk_chieng_dong`) → cửa mở sẵn → phòng 6 giữ Thần khí |
| `vo_dau.txt` | `--seed=38 --phong=3` | (M1) Vò dầu rái `c1_03`: tự ngắm chọn vò khi 2 quái quanh vò, vòng cháy 0,6 s, nổ hạ 2 quái, người chơi ngoài vòng không mất máu |
| `chon_the_doi.txt` | `--seed=5 --bat-tu` | (M1) Đổi thẻ miễn phí ra 3 thẻ mới, `chon 3`, nút Đổi ẩn khi hết lượt |
| `chon_the_som.txt` | `--seed=5 --bat-tu` | (M1, lượt 2) Bấm Đổi thẻ ngay khi thẻ còn lật, `chon 3` ngay khi thẻ mới còn lật: không bị bỏ im lặng |
| `vo_dau_phia_minh.txt` | `--seed=5 --phong=3` | (M1, lượt 2) Bẫy hai phía: đứng trong vòng 28 px của vò, vò bị bắn vỡ → nổ trúng người chơi −14 |
| `hoa_rong_lai_dap.txt` | `--seed=5 --long-khi=100 --phong=10` | (M1, lượt 3) Lái rồng bằng cần, thả cần thì tự lao về trùm; hết rồng đáp cách hồ / trùm ≥ 48 px, bất tử thêm 1,0 s |
| `mieu_dia.txt` | `--seed=5 --bat-tu --phong=5` | (M1, lượt 4) Vùng dâng hương 54 px quanh tâm bàn thờ: dừng ngoài vòng (≈ 63 px) chưa mở; bước vào vòng thì mở; dùng xong quay lại không mở lần hai |
| `ne_sat.txt` | `--seed=5` | (story 001 lượt 3) Một viên Tôm Binh đi qua cách 11 px → đúng một lần "Né!" (`kiem so_ne` = 1), máu không đổi |
| `mieu_cho.txt` | `--seed=5 --bat-tu --phong=11 --het-sau=0 --vo-so=150` | (M2, story 002) Chợ phiên phòng 11: tới sạp → bảng Chợ mở; mua Đổi thẻ / Kỹ năng Quý (2 thẻ, quay lại Chợ) / Hồi máu, mỗi món trừ đúng giá vỏ sò (150 → 120 → 60 → 20); Đi tiếp → phòng 12 giữ vỏ sò + kỹ năng; lượt đổi thẻ mua được dùng ở phòng 12 |
| `cho_nut.txt` | `--seed=5 --bat-tu --phong=11 --het-sau=0 --vo-so=150` | (M2, story 002) Chợ phiên bằng nút trên màn: tới sạp → bảng Chợ (Ông Lão Chài + câu thoại, giá, Mua / Đi tiếp); `nut <tên món>` mua Đổi thẻ / Kỹ năng Quý (`nut <tên thẻ>`, quay lại Chợ) / Hồi máu (150 → 120 → 60 → 20); `nut Đi tiếp` → phòng 12 |
| `luu_giua_luot.txt` | `--seed=5 --moi` | (M2, story 002) Vào phòng 2, đánh dở, `mo_lai` (tắt app, mở lại) → tiếp tục đúng phòng 2 từ đầu phòng: ô P, đủ quái, giữ kỹ năng / vỏ sò / máu lúc vào phòng; chơi tiếp tới chọn thẻ |
| `chet_tat_app.txt` | `--seed=5 --moi --phong=10` | (M2, story 002) Chết ở Thuồng Luồng (không bất tử) → bảng Hồi sinh? → `mo_lai` → vẫn bảng Hồi sinh? (không vào phòng), máu 0, quyền hồi sinh chưa dùng → Thôi → Kết quả |
| `hoi_sinh_cham_dup.txt` | `--seed=5 --moi --phong=10` | (chơi thử B 29/10 lỗi 1) Chết ở Thuồng Luồng → bảng Hồi sinh? → `cham_dup @Thôi` ngay lúc bảng mở → vẫn bảng Hồi sinh?, quyền chưa dùng (TapGuard 0,45 s) → `cho 2` → `cham @Thôi` (duyệt RC 30/10 N1: Thôi ở đáy màn, chạm 1 chỉ hỏi lại) → `cho 2` → `cham @Thôi` → Kết quả. Lúc chờ Hồi sinh `cham` / `cham_dup` đi vào giao diện (chuột thật qua Viewport). Chạy một mình (`--moi`) |
| `trum_ngu_tinh.txt` | `--seed=5 --bat-tu --phong=20 --het-sau=0 --ky-nang=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu` | (M2, story 002) Ngư Tinh: tới pha 3 → 2 lò bật; đi tới lò nhặt Khối Sắt Nung, đứng yên ném trúng miệng (`kiem sat_nung` trung:1); hạ trùm → Kết quả (≈ 150 s mô phỏng) |
| `trum_ho_tinh.txt` | `--seed=5 --bat-tu --chuong=2 --phong=20 --het-sau=0 --ky-nang=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu` | (story 005 tiêu chí 6) Hồ Tinh: đứng tự đánh tới pha 2 (đuôi 9 → 6) → 3 bóng người (`kiem ho_tinh` nguoi:co ban:3), chụp `trum_ho_tinh_pha2.png` (cho `kiem_doc_duoc.py --ho-tinh`); đi về phía bản thật → trúng 3 đòn → hiện hình, bản giả tan, không hồi máu; (29/10) đứng tự đánh tới pha 3 → nước dâng 2 cột, chụp `trum_ho_tinh_pha3.png` (≈ 126 s mô phỏng) |
| `trum_moc_tinh.txt` | `--seed=5 --bat-tu --chuong=3 --phong=20 --het-sau=0 --ky-nang=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu` | (story 006) Mộc Tinh: đi đánh đủ 4 trống đồng (`kiem moc_tinh` trong:N/4) → phá giáp + Choáng, chụp `trum_moc_tinh_pha_giap.png`; đứng tự đánh tới pha 3 (nhổ gốc, đuổi, vệt rễ gai), chụp `trum_moc_tinh_pha3.png` (≈ 140 s mô phỏng) |
| `cong_lang.txt` | `--seed=10 --chuong=2 --phong=4 --bat-tu` | (story 005, cơ chế chương 2) Cống làng `c2_03`: đứng sát cống → tự ngắm bắn vỡ (3 đòn) → ruộng `t` báo trước 0,5 s rồi ngập → đứng ruộng ngập +20% tốc đánh, quái đi bộ trong ruộng chậm 40% (`kiem cong`) |
| `lang_luot.txt` | `--seed=5 --bat-tu --moi --lang` | (story 004 phần 1) Làng → Lên đường → Chọn chương (thẻ chương 2 khóa) → VÀO → lượt → Tạm dừng › Bỏ lượt hai bước → Kết quả → Về Làng (mở thêm Mặt Trống + Thư Tịch; Mặt Trống → màn Mặt Trống → Quay lại); lượt 2: Tạm dừng › Lưu và về Làng → thẻ Tiếp tục → Tiếp tục (đầu phòng 1) → Lưu và về Làng → Làng › Bỏ lượt → Kết quả → Làng (lưới dưới có Thành tựu / Trang phục / Thử thách). Chạy một mình (`--moi`) |
| `mat_trong.txt` | `--seed=5 --bat-tu --lang --ho-so=res://tests/ho_so/lang_mat_trong.json` | (story 004 phần 2) Mặt Trống: chọn Thân Rồng → Khắc trừ 150 vỏ sò (1000 → 850), ô vòng 4 khóa; Lò Đúc: Nâng Lao Đồng trừ 600 (→ 250), Mở Nỏ Đồng miễn phí (đã thắng chương 1); Mặt Trống: thiếu sò thì Khắc không trừ; lượt sau máu 110/110 + Lao Đồng cấp 2. Chạy một mình |
| `cua_hang_stub.txt` | `--seed=5 --lang --phong=10 --vo-so=40 --ho-so=res://tests/ho_so/cua_hang.json` | (story 004 phần 4) Monetization Stub: chết ở phòng 10 → Hồi sinh? → "Xem quảng cáo · hồi 50%" (hộp [Quảng cáo giả lập] 1 s) → 50/100, đếm 1 quảng cáo; Bỏ lượt → Kết quả → "+50% vỏ sò (quảng cáo)" (40 → 60); lượt 2 chết → Thôi → Kết quả THUA; Cửa hàng: dải BẢN THỬ, mua 120 Ngọc (Đồng ý → 120), Ấn Thủy Phủ Hủy (không đổi) rồi Đồng ý (quyền + 300 → 420), Khôi phục giao dịch. Chạy một mình |
| `thu_tich.txt` | `--seed=5 --lang --ho-so=res://tests/ho_so/thu_tich.json` | (story 004 phần 4) Thư Tịch: Làng (chấm đỏ) → 6/30 → trang Tôm Binh (Sáng tạo của game) → trang Thuồng Luồng (bỏ chấm mới) → ô "?" Cáo Lửa (gợi ý, nhãn `chua_doi_chieu`) → trang mở đầu → Quay lại |
| `huong_dan.txt` | `--seed=5 --moi --menu` | (story 004; story 006: trước phòng 0 là tranh t1 → `nut Bỏ qua`) Lần mở app đầu tiên: phòng 0 "Bãi Biển" (05 §7.1) — dải "Kéo ở đâu cũng được" → đi 64 px → 3 Tôm Binh + "Thả tay ra" → thẻ cố định (Đa Tia) → Cá Kiếm: cú húc đầu trúng thì **vẫn bước vạch đỏ** (3b), né cú sau → bước 4 Long Khí đầy + 4 Ốc Con + "Chạm nhanh hai lần" → Hóa Rồng → "Vào Biển Đông" → cửa → phòng 1 (kỹ năng mang sang, máu đầy, Long Khí 0, không lặp mẹo phòng 1) → Tạm dừng › Gợi ý → `mo_lai`: phòng 1, không phòng 0 → Bỏ lượt → Làng → `mo_lai`: Làng. Chạy một mình (`--moi`) |
| `tranh.txt` | `--seed=5 --moi --menu` | (story 006) Tranh truyện lần mở đầu (05 §7.1 bước 1, §4.13): t1 "Lên bờ" có hình + nhãn Tương truyền + Bỏ qua, nhạc `nh_ket`; Bỏ qua → `tranh_da_xem` = t1, mở trang văn hóa Lạc Long Quân → phòng 0 → Bỏ lượt → Làng → Thư Tịch › Tranh truyện › Lên bờ (xem lại) → Tiếp → Thư Tịch → `mo_lai`: Làng, không hiện lại t1. Chạy một mình (`--moi`) |
| `ket_thuc.txt` | `--seed=5 --bat-tu --chuong=3 --phong=20 --het-sau=0 --ky-nang=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu --ho-so=res://tests/ho_so/chuong_3.json` | (story 006 AC2/AC3) Đánh 4 trống → hạ Mộc Tinh → Kết quả → Về Làng → t6 → t7 → t8 → lời kết gặp Âu Cơ (`man_hinh` = `ket`, nhạc `nh_ket`) → Về Làng (`tranh_da_xem` thêm t6–t8 + `ket`) → Chọn chương: chương 3 `mo` → VÀO → t5 (thẻ chữ khi chưa có hình) → lượt (≈ 150 s mô phỏng). Cờ chép nguyên văn — 29/10 ô này từng ghi `--ky-nang=<như trum_moc_tinh>`, chạy theo chữ thì vào trận tay trắng, Mộc Tinh kẹt pha 1 (nay main.gd báo `LỖI: id lạ …`) |
| `hanh_trang.txt` | `--seed=5 --bat-tu --lang --ho-so=res://tests/ho_so/hanh_trang.json` | (story 006, lỗi chặn chơi thử 29/10) Hành Trang (Mặt Trống `mt_khoi_dau` cấp 1): Làng → Lên đường → VÀO → màn `hanh_trang` (3 phép bậc Thường, `kiem the_hien` = `start_bonus:hoa_lua_thieu,tr_toc_danh,kim_ban_cheo`, phòng chưa dựng: 0 quái) → ≡ › Lưu và về Làng → Làng có `tiep_tuc` → Tiếp tục → vẫn màn `hanh_trang`, cùng bộ thẻ → `nut Tốc Đánh` (chạm nút thẻ thật, không `chon`) → phòng 1: 3 quái, `tr_toc_danh:1`, nhạc `nh_c1`, kéo cần đi được. Chạy một mình |
| `meta_007.txt` | `--seed=5 --lang --ngay=20261029 --ho-so=res://tests/ho_so/meta_007.json` | (story 007 AC1) Làng đủ ô, không "sắp có" → Thành tựu (Nhận Lên bờ +10) → Trang phục (xem Hắc Long, mua Đông Sơn hai chạm −300, khoác) → Làng (Long Quân đỏ son) → Rương thứ Năm (quảng cáo giả lập → +150 vỏ sò, +1 đổi thẻ dự trữ) → Thử thách ngày → Cài đặt (Giảm chuyển động, Nhạc 60%, English ↔ Tiếng Việt). Chạy một mình |
| `meta_007_en.txt` | `--seed=5 --lang --ngay=20261029 --ngon-ngu=en --ho-so=res://tests/ho_so/meta_007.json` | (story 007) Cùng các màn bằng tiếng Anh (Feats, Outfits, Daily chest, Daily trial, Settings, Codex › River Wyrm › Boss practice) — ảnh `meta_en_*.png` |
| `luyen_trum.txt` | `--seed=5 --lang --ho-so=res://tests/ho_so/meta_007.json` | (story 007) Thư Tịch › Thuồng Luồng › Luyện trùm → phòng 10, 8 kỹ năng theo seed, máu đầy, không Hồi sinh? → Kết quả không thưởng → Về Thư Tịch |
| `thu_thach_ngay.txt` | `--lang --ngay=20261230 --ho-so=res://tests/ho_so/meta_007.json` | (story 007) Thử thách 30/12/2026 (29/10 tối: đổi từ 29/10 — 8 luật lõi bật làm đổi bể luật): chương 2, Chỉ Rìu + Phúc trời (3 kỹ năng Quý) → VÀO → lượt seed 20261029 → Bỏ lượt → Kết quả "Thử thách ngày" → Làng, chưa nhận |
| `cai_dat_cuon.txt` | `--seed=5 --lang --ngay=20261029 --ho-so=res://tests/ho_so/meta_007.json` | (duyệt RC 30/10 S1) Cài đặt: `vuot` (kéo ngón thật qua Viewport) lên từ cột công tắc / nút − / chữ → `kiem cuon` = `cuoi,day=NutChinhSach` (Ngôn ngữ, Xóa dữ liệu, Chính sách quyền riêng tư tới được), kéo không bấm nhầm nút; English → cuộn lại tới đáy. Ảnh `cai_dat_cuoi_vi.png`, `cai_dat_cuoi_en.png` |

Thêm: xong kịch bản tự thoát, mã 1 nếu có lỗi kịch bản (lệnh lạ, `nut` không thấy nút, `chon` khi không có thẻ, hết giờ chờ 120 s).
`nut <chữ>` khớp chữ nút **hoặc** tooltip (`nut ≡` = tạm dừng; `nut <tên thẻ>`). `kiem man_hinh` ∈ `phong, chon_the, mieu, cho, hanh_trang, hoi_sinh, tam_dung, ket_qua, kiem_chu`, story 004 `lang, chon_chuong`
(ở Làng / Chọn chương kịch bản chỉ nhận `cho GIAY`, `nut`, `kiem`, `anh`, `thoat`, `mo_lai`, `vuot X1 Y1 X2 Y2 [GIAY]` (30/10: kéo ngón qua Viewport, chờ cuộn đứng; `kiem cuon` = `dau|giua|cuoi,day=<nút thấp nhất thấy trọn>`); thêm `kiem lang` = tính năng đang hiện ở Làng + `tiep_tuc`,
`kiem thong_bao` = dải "…: sắp có", `kiem lua_chon` = `the=<n>:<mo|khoa|sap_co>,do_kho=…,vu_khi=…`; story 004 phần 2: `man_hinh` thêm `mat_trong, lo_duc`,
`kiem mat_trong` = ô đã khắc `mt_mau:1,…` hoặc `-`, `kiem o_chon` = `<id>:cap=n/tối đa,gia=<giá|->,trang_thai=<du_tien|thieu_so|khoa|toi_da>`,
`kiem vu_khi_ho_so` = `lao_dong:2,no_dong:1`, `kiem vk_chon` = `<id>:cap=n/5,gia=…,trang_thai=<nang_duoc|thieu_so|toi_da|mo_duoc|khoa|sap_co>`;
trong lượt `kiem vu_khi` = `<vũ khí>:<cấp>`; story 004 phòng 0: `kiem huong_dan` = bước `di|ban|vach_do|hoa_rong|ra_cua|-`,
`kiem huong_dan_ca` = `trung:N,qua:co|chua`, `kiem dai_huong_dan` = khóa dải hướng dẫn đang hiện (`+` dòng phụ) hoặc `-`, `kiem dai_thong_bao`,
`kiem goi_y` = gợi ý đã hiện / đã dạy, `man_hinh` thêm `goi_y` (Tạm dừng › Gợi ý); lệnh chờ `cho_vach`, `cho_huong_dan <bước>`; story 006: `man_hinh` thêm `tranh` (Tranh truyện) và `ket` (lời kết),
`kiem tranh` = `<id>:<i>/<n>,nhan=<nhãn>,hinh=co|khong` của thẻ đang hiện (`-` ngoài màn), `kiem tranh_da_xem` = tranh đã xem trong hồ sơ (`-`),
`kiem nhac` = bản nhạc đang phát; `kiem the_hien` = `<loại quyết định>:<id thẻ,…>` của màn chọn thẻ đang hiện (`card` / `start_bonus`; `-` khi đóng); ở màn Tranh truyện `nut Tiếp` / `nut Bỏ qua` / `nut Về Làng` (thẻ lời kết) bỏ lọc chạm như `chon`);
`kiem trang_thai` ∈ `standing, moving, windup, attacking, dragon, dead`. Chụp: `-- --seed=5 --cho=3 --anh=/đường/dẫn.png` (kèm `.json` vị trí đạn);
máy tự chơi `-- --tu-dong[=mức] --toc=4`; hiệu năng có vẽ `-- --do-hieu-nang [--khung=900]` (tiêu chí M0b (5)); ảnh chữ `-- --kiem-chu --cho=1 --anh=...`
(tiêu chí M0b (6)).

**Vào thẳng phòng N có build như người chơi thật**: `--phong=N` trần vào phòng N **tay trắng** (giữ nguyên cho kịch bản và bản phát lại).
Chương ≥ 2 (29/10): sơ đồ phòng N được rút **sau khi rút trước sơ đồ cho phòng 2..N−1** (`World._preroll_maps`, cùng luồng `map` + danh sách
sơ đồ gần đây) — cùng seed, mỗi N ra sơ đồ riêng (trước đó mọi N ≥ 3 ra một sơ đồ). Chương 1 giữ cách cũ (bản phát lại / kịch bản chương 1
không đổi), nên ở chương 1 cùng seed vẫn có thể ra cùng sơ đồ cho các N liền nhau.
Thêm `--the-tu-dong[=mức]` thì trước khi vào phòng N áp **N−2 lần chọn thẻ tự động** (phòng 10 = 8 thẻ, 02 §11.1): bộ chọn thẻ của bot
(`BotBrain.auto_picks`, mức = giá trị cờ, không có thì mức của `--tu-dong`, rồi `trung_binh`) chọn trên một World nháp qua `RunDecision` /
`World.apply_decision`, tất định theo seed; danh sách nối sau `--ky-nang` vào `go_loi.ky_nang` (nằm trong bản phát lại). Log in
`the-tu-dong: 8/8 lần chọn trước phòng 10 (seed 7): ...`. Không kèm `--phong` thì bỏ qua. Ví dụ trên Mac (headless, bot):
`GODOT --headless --path . -- --seed=7 --phong=10 --the-tu-dong --tu-dong=trung_binh --toc=8 --thoat-sau-ket-qua`.

**Thư mục kiểm thử**: có bất kỳ cờ kiểm thử nào (`--seed, --kich-ban, --anh, --tu-dong, --bat-tu, --do-hieu-nang, --kiem-chu, --ho-so`) thì hồ sơ + lượt lưu
nằm ở `user://kiem_thu/`, không đụng hồ sơ thật; `--moi` khi đó chỉ xóa thư mục kiểm thử; ngôn ngữ mặc định `vi` (`--ngon-ngu=en` để thử tiếng Anh).
Kịch bản lưu/tải (`luu_giua_luot`, `chet_tat_app`, M2) chạy với `--moi` (thư mục kiểm thử sạch) và mở lại bằng lệnh `mo_lai` trong cùng một
lần chạy; `--tiep-tuc` vẫn dùng được khi muốn chạy hai lần Godot liên tiếp (lần sau tiếp tục ngay lượt lần trước đã lưu). Story 004:
`--menu` = đường người chơi mở app (chưa chơi lượt nào và không lượt dở → vào thẳng lượt, 05 §7.1; còn lại → Làng, lượt dở hiện thẻ Tiếp tục);
`--lang` = mở thẳng Làng (kịch bản `lang_luot`, ảnh chụp Làng). `mo_lai` trong lượt vẫn tiếp tục ngay (như mở app rồi bấm Tiếp tục).
Kịch bản chạy song song cùng lúc dùng chung `user://kiem_thu/` → chạy `luu_giua_luot` / `chet_tat_app` / `lang_luot` **một mình** (`--moi` xóa lượt lưu của lần chạy khác).
**Lượt bot / ảnh chụp không ghi hồ sơ** (`--tu-dong`, `--anh`, `--do-hieu-nang` → `main.gd::run_saves` = false): không tăng `so_luot`, không ghi
thắng chương, **không mở trang Thư Tịch**, không có dòng "Thư Tịch mới" ở Kết quả — thắng Hồ Tinh bằng bot rồi về Làng thì trang Hồ Tinh vẫn "?"
(chơi thử story 005, người A lỗi 6: đúng thiết kế, không phải lỗi). Muốn kiểm mở trang thì chạy kịch bản chạm (lưu được) hoặc chơi tay. Riêng lượt
dở **nạp lại từ đĩa** (Làng › Tiếp tục / Bỏ lượt) luôn lưu, kể cả trong lần chạy có `--tu-dong` (sửa 29/10: trước đó Bỏ lượt ở Làng trong lần
chạy bot không xóa `luot_choi.txt` → kẹt thẻ "Tiếp tục", `tests/test_luu.gd::test_bo_luot_o_lang_khi_chay_co_bot_xoa_luot_do`).
Tranh truyện (t1–t8, kể cả t4 khi thắng chương 2) **chưa có màn xem** — story 007 (05 §4.13); trang `van_hoa_ho_tay` (mở khi xem t4) vì thế chưa mở được.
**`--ho-so=<file>` không dính** (sửa 28/10): lần chạy có `--ho-so` dùng thư mục riêng `user://kiem_thu_ho_so/`, **xóa sạch đầu mỗi lần
chạy**, rồi ghi hồ sơ mẫu vào đó. Mọi thứ lần chạy đó lưu (kết thúc lượt, cài đặt, lượt dở) cũng nằm ở đó, nên `mo_lai` trong cùng lần chạy vẫn
đọc lại đúng mẫu; còn `user://kiem_thu/` không bị đụng — lần chạy kiểm thử sau (không `--ho-so`, không `--moi`) đọc hồ sơ kiểm thử của chính
nó, không phải mẫu. Hệ quả: `--tiep-tuc` ở lần Godot sau không thấy lượt dở của một lần chạy `--ho-so` (muốn vậy thì truyền lại cùng `--ho-so`
— nhưng thư mục bị xóa đầu lần chạy, nên lưu/tải hai lần Godot với hồ sơ mẫu thì dùng `mo_lai` trong một lần chạy). Trước đây `--ho-so` ghi đè
`user://kiem_thu/ho_so.json` và làm hỏng `trum_ngu_tinh` / `cho_nut` của lần chạy sau. Chọn thư mục: `main.gd::save_dir_for`, test `tests/test_luu.gd`.
**Bản lưu hỏng**: bản chính hỏng (rỗng, cụt, rác) → đọc `.bak` và cảnh báo `SaveIO: ... hỏng → đọc ....bak`; bản hỏng cất sang `<file>.hong`
(không bao giờ bị xoay thành `.bak`); hỏng cả hai → hồ sơ trống / không có lượt dở, rác cất ở `*.hong` và `*.bak.hong` (`SaveIO.read_safe`).

## 3. Chơi thử trên Mac (M0b — ĐÃ BỎ từ 19/10: chơi thử trên Pixel 3, §5; bảng giữ để tra mong đợi)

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

## 5. Chơi thử trên Pixel 3 thật (USB, serial 89NX0C3U2) — có từ 19/10

Hướng dẫn đủ: `bao-cao/choi-thu/PIXEL3.md`. Script: `tools/pixel3.sh` (chạy không đối số để xem mọi lệnh).
Bản debug trên điện thoại đọc cờ từ `user://co_thu.txt` (`src/co_thu.gd`) — cùng bộ cờ như §2 / docs/07 §9.5.

| # | Lệnh | Mong đợi |
|---|---|---|
| 1 | `tools/pixel3.sh choi --tu-dong=trung_binh --seed=1` | Build (~65 s) + cài + mở; bot tự chơi; `tools/pixel3.sh log` có dòng `CoThu: thêm cờ ...` |
| 2 | `tools/pixel3.sh chay --kich-ban=res://tests/kich_ban/co_ban.txt --seed=5` rồi `tools/pixel3.sh doi` | Các dòng `KIỂM dòng N` như trên Mac, app tự thoát; `tools/pixel3.sh lay_anh <thư mục>` kéo ảnh của lệnh `anh` về |
| 3 | `tools/pixel3.sh chay --kich-ban=<file .txt trên Mac> ...` | Script tự đẩy file lên `user://kich_ban/`, đổi `anh /đường/dẫn/x.png` → `anh x.png` |
| 4 | `tools/pixel3.sh chay --seed=5 --bat-tu` rồi `vuot 135 300 175 300 1000` / `cham X Y` / `cham_dup X Y` | Chạm thật qua `adb shell input`; toạ độ logic 270 × 540 (×4 = px màn) |
| 5 | `tools/pixel3.sh hieu_nang` | Bot trung_binh bất tử phòng 1 → 10; in `HN-PHONG` mỗi phòng, `HN-TONG`, `SF-TONG` (khung hiện hình thật, SurfaceFlinger), nhiệt, PSS |
| 6 | `tools/pixel3.sh quay 60 /tmp/a.mp4`, `tools/pixel3.sh anh /tmp/a.png` | Video / ảnh màn thật 1080 × 2160 |
| 7 | `tools/pixel3.sh khoi_dong 3` | Khởi động lạnh tới Làng (logcat `START u0` → `OnGodotMainLoopStarted`), 3 lần, `KHOI-DONG lần N: tới Làng X s` (07 §10 ≤ 3 s) |
| 8 | `tools/pixel3.sh build_do` rồi `LLQ_APK=export/android/lac_long_quan_hieu_nang.apk tools/pixel3.sh cai`, `hieu_nang` | Bản **release** đo hiệu năng (preset `Android HieuNang`, thẻ `hieu_nang`): số khung / bộ nhớ của bản phát hành (debug tốn thêm ~65 MB Native, ~10 MB Code). Cờ qua `/sdcard/Android/data/<gói>/files/co_thu.txt` (story 007) |
| 9 | `chay ... --log-hieu-nang --hn-lap` (+ `--an-lop=Ten1,Ten2`, `--hn-tai-nguyen`) | Soak: hết lượt 3 s thì tự vào lượt mới (`HN-LAP`); `xl=` / `ve=` ms xử lý script / CPU dựng hình mỗi dòng HN; ẩn lớp vẽ để tách draw call (src/view/perf_log.gd) |

Chỉ coi `SCRIPT ERROR` / `E/godot` / `F/DEBUG` (crash) trong `log` là lỗi. Đo hiệu năng khi máy nguội (`thong_tin`: `throttle=0`); máy nóng
(throttle ≥ 2) thì ghi rõ trong báo cáo. Không gỡ / xóa dữ liệu app khác trên máy (có `com.example.tayson` của quang-trung).

## 6. Kiểm đọc được đạn trên ảnh chụp — `tools/kiem_doc_duoc.py` (docs/07 §9.5)

Ảnh phải do **game** chụp (`--anh=<tên> --cho=N` hoặc lệnh `anh` của kịch bản chạm), vì `src/main.gd::_capture` ghi kèm `<tên>.json`
`{anh, rong, cao, ti_le, dan: [[x, y, r, loai], ...]}` (px ảnh; `loai` 0 = A hồng, 1 = B chanh). Ảnh `tools/pixel3.sh anh` (screencap) không có
json → KHÔNG ĐÁNH GIÁ. Trên Mac headless không chụp được (lệnh `anh` tự bỏ qua) — chụp trên Pixel 3 rồi `lay_anh` (kéo cả `.json`).

```bash
python3 tools/kiem_doc_duoc.py <thư mục>/*.png [--do-kho=thuong|ac_mong] [--ho-tinh]
python3 tools/kiem_doc_duoc.py --tu-kiem      # sinh ảnh mẫu vào tools/out/kiem_doc_duoc_mau/ rồi kiểm — phải ra "ĐÚNG MONG ĐỢI", mã 0
```
Luật: thu nhỏ 50% (lọc hộp 2 × 2), mỗi viên trong json phải còn ≥ 1 pixel cách lõi dành riêng (`#FF3C8E` / `#B8FF2E`, 06 §2) < 10 ΔE00
(nửa ngưỡng tách 20 của 06 §2) trong vòng tròn bán kính r/2 + 1 px quanh tâm. Mỗi ảnh in ĐẠT / KHÔNG ĐÁNH GIÁ (thiếu json, `dan` rỗng, mọi
viên ngoài ảnh, luật chưa chạy được) / TRƯỢT kèm từng viên trượt (loại, toạ độ, màu gần lõi nhất). Mã thoát: 0 mọi ảnh ĐẠT, 1 có TRƯỢT,
2 có KHÔNG ĐÁNH GIÁ mà không TRƯỢT. `--do-kho=ac_mong` chỉ ghi nhãn: shader Ác Mộng không áp lên đạn (06 §2) nên lõi giữ nguyên.
`--ho-tinh` (đuôi lửa cáo Hồ Tinh pha 2, 07 §9.5; làm 28/10 story 005): đọc khóa `trum` của json (`src/main.gd::_boss_sidecar`) — thiếu `trum` / không phải `ho_tinh` / `nguoi` = false → KHÔNG ĐÁNH GIÁ; `lua_duoi` = false → TRƯỢT; còn lại đếm pixel cách lửa cáo `#D8642E` (kg_mau.LUA_CAO) < 10 ΔE00 ở ảnh 50% trong hộp mảnh `lua_lung_*` quanh mỗi neo `lua` ([−28, +28] × [−31, +11] px logic) — ≥ 2 → ĐẠT. Ghi chú thêm số pixel lửa cáo quanh từng bản giả (mong 0). Kết quả ảnh = tệ nhất của luật đạn và luật Hồ Tinh; ảnh không có đạn thì luật Hồ Tinh quyết định. Bằng chứng Pixel 3: `production/qa/evidence/story-005/doc-duoc/`.
Ảnh dùng làm dẫn chứng (M2 (4): 10 ảnh trận trùm) phải chụp lúc **đang đánh**: ảnh sau màn Hồi sinh? / Kết quả có lớp tối phủ lên đạn → TRƯỢT đúng luật.

## 7. Kiểm dữ liệu phát hành — `tools/kiem_du_lieu.gd --release` (docs/07 §9.1; story 006 AC8)

```bash
GODOT --headless --path . -s res://tools/kiem_du_lieu.gd -- --release        # bước build release (bắt buộc trước khi nộp store)
GODOT --headless --path . -s res://tools/kiem_du_lieu.gd                     # bản dev: chua_doi_chieu chỉ CẢNH BÁO
# cờ: --mo-ta-store=<tệp> (mặc định production/release/mo-ta-store.md, rồi docs/store/mo-ta-store.md), --du-lieu=<thư mục>, --chuoi=<csv>
```
Kiểm (1) **nhãn nguồn** (03 §1.2) của mọi tệp dữ liệu mang nhãn: `truyen.json` (8 tranh + lời kết `ket`), `thu_tich.json` (bắt buộc) và mọi
`.json` dưới `assets/data/` có trường `nhan` là nhãn nguồn (`trum/*.json`; `chuong.json` dùng `nhan` cho hệ số / màu → bỏ) — nhãn phải thuộc
`tuong_truyen | khao_co | sang_tao | chua_doi_chieu`, `--release` còn `chua_doi_chieu` là LỖI từng mục (in đường dẫn, vd.
`assets/data/truyen.json › tranh[4] (t5_cay_quy) › nhan = chua_doi_chieu`); (2) **chuỗi cấm** (01 §1, 08 §4: `South China Sea`, `Archero`,
không phân biệt hoa thường) trong `localization/chuoi.csv`, mô tả store và chữ của tệp dữ liệu mang nhãn (bỏ khóa ghi chú `_...`).
Mỗi phần in `ĐẠT` / `LỖI` / `KHÔNG ĐÁNH GIÁ` / `CẢNH BÁO`; dòng cuối `KẾT QUẢ: …`. **Thiếu đầu vào** (thư mục / tệp bắt buộc, chuoi.csv, mô tả store)
→ `KHÔNG ĐÁNH GIÁ` cho phần đó, không bao giờ in ĐẠT cho phần chưa chạy được. Mã thoát: 0 mọi phần ĐẠT · 1 có LỖI · 2 có KHÔNG ĐÁNH GIÁ mà
không LỖI. Tự kiểm: `tests/test_kiem_du_lieu.gd` trên mẫu `tests/kiem_du_lieu/{dat,truot,thieu}/` (README ở đó).
Kết quả 29/10 (story 006): lần đầu mã 2 (mô tả store chưa có tệp → KHÔNG ĐÁNH GIÁ); sau khi luồng R viết `production/release/mo-ta-store.md`: **mã 0, ĐẠT** — 0 `chua_doi_chieu` (t1–t8 + `ket`, 30 trang Thư Tịch, 6 trang trùm), 0 chuỗi cấm trong chuoi.csv và mô tả store.
