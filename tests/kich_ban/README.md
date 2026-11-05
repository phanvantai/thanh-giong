# Kịch bản chạm (docs/07 §9.4) — giá trị mong đợi

Chủ thư mục: luồng Q. Chạy ở gốc repo, `GODOT` = `/Applications/Godot.app/Contents/MacOS/Godot`:

```bash
tools/pixel3.sh chay --kich-ban=res://tests/kich_ban/<file>.txt <cờ> [--toc=4] && tools/pixel3.sh doi
```
> **CẤM chạy Godot có cửa sổ trên Mac** (không `GODOT --path .` trần, không `--always-on-top`, không `--write-movie`) — chủ dự án
> đã phàn nàn 19/10 ("sao tao vẫn thấy chạy game trên máy mac??"). Trên Mac chỉ `--headless`. Mọi việc cần hình / chạm / quay khung:
> Pixel 3 qua `tools/pixel3.sh` (`giu <tên>` → `chay <cờ>` / `quay` / `anh` / `lay_anh` → `tha <tên>`, TESTING.md §5).

**Đạt** khi: mã thoát 0, không dòng `LỖI kịch bản`, và mọi dòng `KIỂM dòng N: ...` khớp bảng dưới. Kết quả không phụ thuộc `--toc`
(đã chạy cả `--toc=1` và `--toc=4`, cùng giá trị). Ảnh `anh <file>` lưu ở
`~/Library/Application Support/Godot/app_userdata/Lạc Long Quân- Trừ Yêu/anh/`.
Kịch bản phụ thuộc sơ đồ `c1_01` (vị trí tảng đá) và luật/AI hiện tại: đổi sơ đồ, AI Tôm Binh, tốc chạy hay luật Long Khí thì số ở đây đổi —
chạy lại, xem lại ảnh, cập nhật bảng (luồng Q), giống `phat_lai.gd --ghi-lai`.

**29/10/2026 tối (story 007, W3 — nhịp phòng + thử thách ngày): HEADLESS trên Mac**, cả **36 file** trong bảng docs/TESTING.md đạt ở
`--toc=1` và `--toc=4`, cùng số, mã 0, 0 `LỖI kịch bản`. Đổi có chủ ý (lý do ở từng mục): `vo_dau` (seed 38, mốc chờ), `vo_dau_phia_minh`
(mốc chờ), `luu_giua_luot` dòng 55, `thu_thach_ngay` (ngày 30/12/2026), `meta_007` dòng 71, `lang_luot` dòng 44 (sàn 150 vỏ sò của story 006).

**Đo lần cuối: 20/10/2026 00:30–00:46, M1 bot lượt 4 (Q) — HEADLESS trên Mac**: cả **14 file đạt ở `--toc=1` và `--toc=4`, cùng số**, 0 dòng
`leaked` (kể cả `chon_the_som` `--toc=4` 6/6 lần). Đổi lượt 4: `mieu` dòng 25 `136,142` → **`136,164`** (A: Miếu mở khi vào vòng 54 px quanh tâm
bàn thờ, không cần tới sát bàn thờ). **Mới** `mieu_dia` (vòng dâng hương), chạy lại trên Pixel 3 (APK 00:27): cùng mọi dòng `KIỂM`.
Lượt 3: **19/10/2026 22:35–22:45, M1 bot lượt 3 (Q) — HEADLESS trên Mac** (`project.godot` ép display server headless trên macOS từ
22:00, A): cả **13 file đạt ở `--toc=1` và `--toc=4`, cùng số**. Đổi lượt 3: Hóa Rồng 2,0 → **3,0 s** (A) nên `cham_dup`, `hoa_rong`,
`hoa_rong_hoi_rong` dời mốc giờ; `vo_dau_phia_minh` dời mốc giờ (G: điểm hiện c1_03 + Tôm Binh `hoi_dau` [1,0; 2,0]); `vo_dau` đổi số
(vò thứ 3 (11,18) của G, 4 quái); **mới** `hoa_rong_lai_dap` (lái rồng + chỗ đáp ≥ 48 px khỏi hồ). `hoa_rong_lai_dap` và `vo_dau_phia_minh`
chạy lại trên Pixel 3 (APK 22:33): cùng số (khác 1 px `vi_tri` dòng 33 do `anh` trên máy chiếm 1 khung).
Lượt 2 (19/10 20:30): cả **12 file đạt ở `--toc=1` và `--toc=4`, cùng số** (thêm `vo_dau_phia_minh`, `chon_the_som`; `vo_dau` viết lại bằng `kiem vo_dau`;
`chon_the_doi` bỏ `cho 2.0`; `hoa_rong` đổi số theo hồ chữ S + số trùm/kỹ năng mới). Chạy headless:
`GODOT --headless --path . -- --kich-ban=res://tests/kich_ban/<file>.txt <cờ> --toc=4`. Ảnh: Pixel 3. Pixel 3 có vùng logic 270 × 540
(khác 270 × 480) — số `vi_tri` trên máy có thể lệch; bảng dưới là số headless (270 × 480).
Trước đó: **19/10/2026, M1 bot lượt 1 (Q)** — 5 file cũ đạt ở `--toc=4`, không đổi số; 5 file mới (`hoa_rong`, `hoa_rong_hoi_rong`, `mieu`,
`vo_dau`, `chon_the_doi`) đạt ở **cả `--toc=1` và `--toc=4`**, cùng số (báo cáo `bao-cao/2026-10-19-m1-bot-lan1.md`). Trước đó: 19/10/2026, M1
(agent tích hợp, sơ đồ c1 mới + gai với quái bật), Mac M1 Pro, `--toc=4` — cả 5 file đạt. Trước đó nữa: 18/10/2026, M0b lượt kiểm 3 — cả 5 file đạt (`co_ban`, `cham_dup` ở `--toc=1` và `--toc=4`, ba file còn lại ở `--toc=4`), mọi bảng dưới không đổi số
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
| 32 | so_quai | `3` (≥ 1; lượt 2: 5) |
| 36 | man_hinh | `chon_the` |
| 39 | man_hinh | `phong` |
| 40 | ky_nang | `tr_toc_danh:1` (28/10 story 002: bộ thẻ M2 `54b5e25`; M1: `tr_chi_mang:1`) |
| 41 | so_quai | `0` |
| 50 | vi_tri | `165,392` |
| 55 | vi_tri | `165,21` |
| 60 | phong | `2` |
| 61 | vi_tri | `88,392` (phòng 2 rút `c1_08`, P (5, 24)) |

Ảnh: `co_ban_chon_the.png` (chụp ngay lúc World chờ thẻ — thẻ đang lật, có thể chỉ thấy tiêu đề + nút Đổi), `co_ban_phong_2.png`.

## cham_dup.txt — `--seed=5 --bat-tu --long-khi=90 --phong=10`

Luật chạm đúp 02 §2.3. Bắt đầu thẳng ở phòng trùm phụ (Thuồng Luồng không chết trong một lần Hóa Rồng — rồng không làm sạch phòng
giữa chừng) với Long Khí 90; đứng tự đánh ≈ 3 s là đầy. (Bản 18/10 đi bộ qua phòng 1–2 theo sơ đồ c1 cũ — treo ở phòng 2 trên sơ đồ mới.)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | long_khi | `91` (chưa đầy) |
| 15 | trang_thai | **không** `dragon` (`attacking`) — chạm đúp đúng luật nhưng chưa đầy |
| 20 | long_khi | `100` |
| 21 | so_quai | `1` (trùm phụ, ≥ 1) |
| 30, 39, 47, 54, 63 | trang_thai | **không** `dragon` (3a giữ 200 ms; 3b xê dịch 8 px; 3c cách 300 ms; 3d cách 30 px; 3e cú 2 kéo 4 px) |
| 31, 40, 48, 55, 64 | long_khi | `100` (không bị tiêu) |
| 70 | trang_thai | `dragon` |
| 71 | long_khi | `0` |
| 74 | trang_thai | không `dragon` (`attacking`; `cho 3.2` — hết 3,0 s; lượt 2: `cho 2.2`) |
| 78 | trang_thai | không `dragon` (Long Khí chưa đầy lại) |

Ảnh: `cham_dup_hoa_rong.png` (rồng nước HD có nhũ vàng, cạnh Thuồng Luồng).

## chon_the_nut.txt — `--seed=2 --bat-tu` (từ luồng F; 28/10 story 002: seed 5 → 2 vì bộ thẻ M2)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 4 | man_hinh | `chon_the` |
| 6 | man_hinh | `phong` |
| 7 | ky_nang | `thuy_song_cham:1` (thẻ phòng 1 seed 2 có Sóng Chậm) |

## tam_dung_bo_luot.txt — `--seed=5 --bat-tu` (từ luồng F)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 5 | man_hinh | `tam_dung` |
| 7 | man_hinh | `phong` |
| 11 | man_hinh | `ket_qua` (ảnh `tam_dung_ket_qua.png`: bảng "BỎ LƯỢT", "Chương 1 · phòng 1", nút "Về Làng" — story 004; trước là "Chơi lại") |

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

## hoa_rong.txt — `--seed=5 --long-khi=100 --phong=10` (KHÔNG bất tử; Q, M1 lượt 1)

Hóa Rồng trọn vòng ở phòng Thuồng Luồng: bất tử khi hóa, tự lao, gây sát thương, **3,0 s** (lượt 3; trước 2,0 s), Long Khí về 0. Đứng tự đánh 8 s trước (ở 1,2 s / 3 s
rồng dừng ở bờ hồ y = 293 và trúng **0** — báo cáo mục Hóa Rồng).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 9 | loai_phong | `phu` |
| 10 | long_khi | `100` |
| 11 | so_quai | `1` |
| 12 | trum_mau | `1146/1200` (28/10; M1 lượt 3: 1145; lượt 2: 1139; lượt 1: 1147) |
| 13 | mau | `100/100` (28/10: đứng yên 8 s không trúng — vạch báo `boi_vong` 0,6 s và mở đầu 12 s của story 001; M1 lượt 3: 84; lượt 2: 64; lượt 1: 30) |
| 14 | vi_tri | `136,392` |
| 19, 23 | trang_thai | `dragon` |
| 20 | long_khi | `0` |
| 21, 24, 31 | mau | `100/100` (bất tử trong lúc hóa + 1,0 s sau; = dòng 13 — 28/10 story 004: bảng cũ còn `84/100` của M1 lượt 3, số đo bản HEAD dc41bd6 cũng là `100/100`) |
| 25 | vi_tri | `153,308` (tự lao về trùm, mép dưới phải hồ; M1 lượt 3: `123,217`; lượt 2: `129,329`; lượt 1: `85,293`) |
| 28 | trang_thai | không `dragon` (`windup`; 3,15 s) |
| 29 | trum_mau | `991/1200` (−155: trong lúc hóa + Cú Đáp Rồng bán kính 120 ở phòng trùm, story 001 lượt 4; M1 lượt 3: −90; lượt 2: −98; lượt 1: −63) |
| 30 | long_khi | `0` |

Ảnh: `hoa_rong_giua.png`.

## hoa_rong_hoi_rong.txt — `--seed=5 --bat-tu --long-khi=100 --phong=10 --ky-nang=tr_hoi_rong` (Q, M1 lượt 1)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 5 | ky_nang | `tr_hoi_rong:1` |
| 6 | long_khi | `100` |
| 9 | trang_thai | `dragon` |
| 11 | trang_thai | `dragon` (3,3 s: gốc 3,0 + Hơi Rồng 0,5; lượt 2: 2,3 s) |
| 13 | trang_thai | không `dragon` (`attacking`, 3,7 s) |

## mieu.txt — `--seed=5 --bat-tu --phong=5` (Q, M1 lượt 1)

Miếu phòng 5: tới bàn thờ → màn Miếu → `chon 2` (Thần khí) → vòng qua bàn thờ (chặn lối thẳng) → cửa mở sẵn → phòng 6.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 7 | loai_phong | `mieu` |
| 8 | so_quai | `0` |
| 9 | than_khi | (trống) |
| 10 | man_hinh | `phong` |
| 17 | man_hinh | `mieu` |
| 21 | man_hinh | `phong` |
| 22, 35 | than_khi | `tk_chieng_dong` (28/10 story 002: bể Thần khí M2 đủ 5 món; M1: `tk_vay_rong`) |
| 25 | vi_tri | `136,164` (dừng ở mép vòng dâng hương 54 px quanh tâm bàn thờ (144,112); lượt 1–3: `136,142` sát bàn thờ) |
| 33 | phong | `6` |
| 34 | loai_phong | `chien_dau` (phòng 6 seed 5 rút `c1_09`) |

Ảnh: `mieu_chon.png` (chụp lúc thẻ còn lật — có thể chỉ thấy thẻ Hồi 40% máu).

## mieu_dia.txt — `--seed=5 --bat-tu --phong=5` (Q, M1 lượt 4)

Vùng dâng hương (A 20/10: `nguoi_choi.mieu.ban_kinh` = 54 px quanh tâm bàn thờ (144,112); đứng trên đĩa là mở — Pixel 3 lượt 3 §4 số 7).
Đi thẳng lên ở x = 136 (lệch tâm 8 px) → vào vòng khi y ≤ ≈ 165.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 10 | loai_phong | `mieu` |
| 11, 20 | man_hinh | `phong` (20: dừng ngoài vòng, chưa mở) |
| 19 | vi_tri | `136,175` (cách tâm 63,5 px > 54) |
| 27 | man_hinh | `mieu` (bước tiếp vào vòng → mở) |
| 28 | vi_tri | `136,165` (cách tâm 53,6 px, đúng mép vòng) |
| 32 | man_hinh | `phong` (sau `chon 1` hồi máu) |
| 33 | than_khi | (trống) |
| 43 | vi_tri | `136,164` (lùi xuống rồi quay lại vào vòng) |
| 44 | man_hinh | `phong` (**không** mở lần hai) |

Ảnh (Pixel 3): `mieu_dia_mo.png` (màn Miếu lúc vừa mở, thẻ còn lật). Lưu ý `keo DX DY` tính từ chỗ ngón **đang** ở (dòng 39 `keo 0 -60` = đổi từ +30 sang −30).

## vo_dau.txt — `--seed=38 --phong=3` (KHÔNG bất tử; Q, M1 lượt 1, viết lại lượt 2; story 007 đổi seed)

Sơ đồ `c1_03` (vò dầu (11,6) tâm (184,104), (3,13) tâm (56,216) và từ lượt 3 (11,18) của G — toạ độ trong phòng như `vi_tri`). Người chơi đứng ở (45,328), cách vò
(3,13) ≈ 113 px, tự đánh; vò ăn 1 đòn, đòn 2 → cháy → nổ hạ quái, **không** trúng người chơi. Kiểm trực tiếp bằng `kiem vo_dau` / `kiem vat_the` (A).
**29/10 tối (story 007, nhịp phòng — có chủ ý):** phòng 2–4 hai đợt, đợt 1 = 70% B(3) → với seed 5 không quái nào đứng quanh vò (3,13), vò không ăn
đòn nào trong 12 s. Đổi seed 5 → **38** (cũng `c1_03`, đo dò 0,1 s/lần ở `--toc=1` và `--toc=4`: ăn đòn 1,7–2,6 s → cháy 2,7–3,2 s → nổ 3,3 s),
chờ 7,0 / 1,0 / 0,5 → 2,2 / 0,8 / 0,5; dòng +2 (chú thích). Máu sau nổ 92 = một viên Tôm Binh (−8) ở 3,2 s, không phải nổ (−14).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 13 | so_do | `c1_03` |
| 14 | vo_dau | `11,6:2 3,13:2 11,18:2` |
| 15 | so_quai | `3` (đợt 1 của 2; trước story 007: 4) |
| 20 | vi_tri | `45,328` |
| 26 | vo_dau | `11,6:2 3,13:1 11,18:2` |
| 28 | vo_dau | `11,6:2 3,13:chay 11,18:2` |
| 29 | vat_the | `vo:3 vo_dau:2 chay:1` |
| 31 | so_quai | `3` (trước nổ) |
| 32 | mau | `100/100` (trước nổ) |
| 36 | vo_dau | `11,6:2 11,18:2` (vò (3,13) đã nổ) |
| 37 | so_quai | `2` (nổ hạ 1) |
| 38 | mau | `92/100` (một viên Tôm Binh −8 lúc 3,2 s; nổ không trúng người chơi) |

Ảnh: `vo_dau_chay.png` (vòng đỏ quanh vò trái), `vo_dau_sau_no.png`.

## vo_dau_phia_minh.txt — `--seed=5 --phong=3` (KHÔNG bất tử; Q, M1 lượt 2)

Mặt "phía mình" của bẫy hai phía: người chơi đứng (56,239), cách tâm vò (3,13) 23 px (trong 28 + hb 4), vò bị bắn vỡ → nổ trúng người chơi.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 13 | so_do | `c1_03` |
| 23 | vi_tri | `55,240` |
| 27 | mau | `100/100` |
| 31 | vo_dau | `11,6:2 3,13:1 11,18:2` (4,7 s sau khi tới chỗ) |
| 32, 35 | mau | `84/100` (2 viên Tôm Binh −8, chưa nổ) |
| 34 | vo_dau | `11,6:2 3,13:chay 11,18:2` |
| 38 | vo_dau | `11,6:2 11,18:2` (đã nổ) |
| 39 | mau | `70/100` (nổ trúng người chơi −14) |
| 40 | vi_tri | `56,239` |

**29/10 tối (story 007, nhịp phòng — có chủ ý):** phòng 3 hai đợt nên vò ăn đòn muộn hơn: đo dò 0,1 s/lần ở `--toc=1/4` — ăn đòn 4,4 s → cháy 5,1 s →
nổ 5,7 s; chờ 4,05 / 0,4 / 0,6 → 4,45 / 0,75 / 0,55, dòng +2 (chú thích). Giá trị (máu 84 → 70, −14 khi đứng trong vòng) không đổi.

Lượt 3: bản lượt 2 hết khớp vì vò (3,13) chỉ ăn đòn ở ≈ 4,2 s (G dời điểm hiện + `hoi_dau` Tôm Binh). Đo dò 0,1 s/lần: ăn đòn 4,2 s →
cháy 4,5 s → nổ 5,0–5,1 s; các mốc mới nằm giữa các bước đổi trạng thái. Luật "phía mình" vẫn đúng (−14 khi đứng trong vòng).

Ảnh: `vo_dau_minh_chay.png` (người chơi đứng trong vòng đỏ), `vo_dau_minh_sau_no.png`.

## hoa_rong_lai_dap.txt — `--seed=5 --long-khi=100 --phong=10` (KHÔNG bất tử; Q, M1 lượt 3)

Lái rồng bằng cần (02 §3), thả cần thì tự lao về trùm, và chỗ đáp khi hết rồng ở phòng trùm phụ cách mép hồ `~` + mảnh trùm ≥ 48 px
(A 22:00, lỗi chặn chơi thử lượt 2). Hồ `c1_phu` cột 2–12, hàng 4–20 (px phòng x 32–208, y 64–336) → dưới hồ, đạt luật ⇔ y ≥ 384.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | loai_phong | `phu` |
| 13 | long_khi | `100` |
| 14, 34, 40, 43 | mau | `100/100` (3,0 s hóa + 1,0 s bất tử sau; 43 ở 3,9 s) |
| 15 | vi_tri | `136,392` |
| 16 | trum_mau | `1200/1200` |
| 21, 26, 32 | trang_thai | `dragon` (32 ở 2,3 s) |
| 25 | vi_tri | `21,358` (lái trái 0,8 s, sát tường trái; không bị kéo về hồ) |
| 33 | vi_tri | `64,284` (thả cần → tự lao về trùm, mép trái hồ; 28/10, M1 lượt 3: `153,303`) |
| 38 | trang_thai | `attacking` (3,2 s, hết rồng) |
| 39 | vi_tri | `88,376` (chỗ đáp theo luật tầng / hốc / lề đầu trùm của story 001: cách đầu trùm ≥ 96 px, không ở hốc ≥ 3 phía; M1 lượt 3: `104,392`) |
| 44 | trum_mau | `1193/1200` (−7: rồng lái xa trùm, sóng đáp không với tới; M1 lượt 3: 1124) |

Ảnh (Pixel 3): `hoa_rong_lai.png` (rồng to bên trái, đi theo cần), `hoa_rong_dap.png` (chỗ đáp + sóng kết thúc).

## chon_the_doi.txt — `--seed=5 --bat-tu` (Q, M1 lượt 1)

Đổi thẻ miễn phí rồi `chon 3`. Lượt 2 bỏ `cho 2.0` (F sửa: `nut Đổi thẻ` chờ World nhận, không nhận thì `LỖI kịch bản`).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 5, 10 | man_hinh | `chon_the` |
| 14 | man_hinh | `phong` |
| 15 | ky_nang | `tho_rua_vang:1` (28/10, bộ thẻ M2: thẻ 3 sau đổi; `kim_ban_nguoc:1` = Đổi thẻ không ăn. M1: `hoa_chim_lac:1` / `kim_ban_cheo:1`) |
| 24 | phong | `2` |

Ảnh: `chon_the_truoc_doi.png` (Chí Mạng / Sóng Chậm / Bắn Chéo, "còn 1 lượt miễn phí"), `chon_the_sau_doi.png` (3 thẻ mới, nút Đổi thẻ ẩn:
hết lượt miễn phí, hồ sơ kiểm thử 0 ngọc, quảng cáo Stub).

## chon_the_som.txt — `--seed=5 --bat-tu` (Q, M1 lượt 2)

Bấm Đổi thẻ ngay khi màn chọn thẻ hiện (thẻ còn lật), `chon 3` ngay khi 3 thẻ mới còn lật. Không được có dòng `LỖI kịch bản`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 8, 10 | man_hinh | `chon_the` |
| 13 | man_hinh | `phong` |
| 14 | ky_nang | `tho_rua_vang:1` (Đổi thẻ đã ăn; `kim_ban_nguoc:1` = không ăn — 28/10 bộ thẻ M2; M1: `hoa_chim_lac:1` / `kim_ban_cheo:1`) |

## ne_sat.txt — `--seed=5` (KHÔNG bất tử; Q, đề xuất lượt 3 story 001 T2, 27/10/2026)

Chứng minh "Né!" có bắn ra: đứng ở P tự đánh, viên đầu tiên của Tôm Binh (bước ≈ 301) rơi gần thẳng đứng xuống x ≈ 136; bước ngang 11 px
ngay trước khi nó tới → làn đạn cách tâm **11,1 px** (trúng ≤ 7, "Né!" ≤ 13), sự kiện NEAR_MISS ở bước ≈ 311. Dừng trước viên thứ hai
(bước ≈ 352) để số lần né đúng 1. Mục `kiem so_ne` = số sự kiện NEAR_MISS từ đầu lượt (`World.near_miss_count`). Trên Pixel 3 nhìn thấy
chữ "Né!" 16 px ngọc trên đầu Long Quân + vòng ngọc chớp 0,1 s ngay sau dòng 19. Phụ thuộc nhịp bắn Tôm Binh ở `c1_01` (kể cả
`hien_quai.tre_don_dau` của T5): đổi AI / ngân sách hiện quái thì dời `cho 4.5` theo bước viên đầu tới.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 8 | phong | `1` |
| 9, 11 | so_ne | `0` |
| 19 | vi_tri | `147,392` |
| 23 | so_ne | `1` (đúng một lần) |
| 24 | mau | `100/100` (không trúng) |

## mieu_cho.txt — `--seed=5 --bat-tu --phong=11 --het-sau=0 --vo-so=150` (story 002, 28/10/2026)

Chợ phiên phòng 11 (02 §1.3): tới sạp → bảng Chợ mở; mua cả ba món, mỗi món trừ đúng giá; Đi tiếp → cửa → phòng 12; lượt đổi thẻ mua
ở Chợ dùng được ở phòng 12. `--vo-so=150` mới (go_loi.vo_so). Phần Miếu: `mieu.txt`, `mieu_dia.txt`. Đạt headless `--toc=1` và `--toc=4`, cùng số.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 13 | phong | `11` |
| 14 | loai_phong | `cho` |
| 15 | so_quai | `0` |
| 16 | vo_so | `150` |
| 17 | cho | `chua_ghe:` |
| 18 | man_hinh | `phong` |
| 29 | vi_tri | `129,116` (trong 48 px quanh tâm sạp (160, 80)) |
| 30 | man_hinh | `cho` |
| 31 | cho | `mo:` |
| 36 | vo_so | `120` (Đổi thẻ 30) |
| 37 | doi_the | `mien_phi:2 du_tru:0 tra_phi:chua da_dung:0` |
| 38 | cho | `mo:doi_the` |
| 43 | man_hinh | `chon_the` (2 thẻ Quý) |
| 44 | vo_so | `60` (Kỹ năng Quý 60) |
| 47 | ky_nang | `thuy_ran_nuoc:1` |
| 48 | man_hinh | `cho` (chọn xong quay lại Chợ) |
| 49 | cho | `mo:doi_the,ky_nang_quy` |
| 54 | vo_so | `20` (Hồi máu 40) |
| 55 | cho | `mo:doi_the,ky_nang_quy,hoi_mau` |
| 56 | mau | `100/100` |
| 61 | man_hinh | `phong` |
| 62 | cho | `da_roi:doi_the,ky_nang_quy,hoi_mau` |
| 68 | vi_tri | `205,116` |
| 71 | vi_tri | `206,40` |
| 76 | phong | `12` |
| 77 | loai_phong | `chien_dau` |
| 78 | vo_so | `20` |
| 79 | ky_nang | `thuy_ran_nuoc:1` |
| 80 | doi_the | `mien_phi:2 du_tru:0 tra_phi:chua da_dung:0` |
| 84 | so_quai | `0` |
| 87 | doi_the | `mien_phi:1 du_tru:0 tra_phi:chua da_dung:1` |

## cho_nut.txt — `--seed=5 --bat-tu --phong=11 --het-sau=0 --vo-so=150` (story 002, 28/10/2026)

Như `mieu_cho.txt` nhưng đi đường chạm thật: bảng Chợ (`src/ui/market_pick.gd`, 05 §4.6) mua bằng `nut <tên món>` ("+1 lượt đổi thẻ",
"Kỹ năng Quý", "Hồi 30% máu" — tooltip của hàng món), chọn thẻ Quý bằng `nut Rắn Nước`, rời bằng `nut Đi tiếp`; không dùng `mua` /
`roi_cho`. `nut` chờ hết chống chạm nhầm của bảng (0,42 s lúc mở, 0,25 s sau mỗi lần mua) — World đứng yên khi chờ Chợ nên số không đổi
theo `--toc`. Đạt headless `--toc=1` và `--toc=4`, cùng số. Chạy với tiếng Việt (tên nút). Sửa lỗi Pixel 3 28/10 (Chợ không có bảng → kẹt).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 11 | phong | `11` |
| 12 | vo_so | `150` |
| 13 | cho | `chua_ghe:` |
| 14 | man_hinh | `phong` |
| 25 | man_hinh | `cho` (tới sạp → bảng mở) |
| 26 | cho | `mo:` |
| 32 | vo_so | `120` (chạm "+1 lượt đổi thẻ", 30) |
| 33 | cho | `mo:doi_the` |
| 34 | man_hinh | `cho` (bảng dựng lại, món đã mua đóng dấu "Đã mua") |
| 35 | doi_the | `mien_phi:2 du_tru:0 tra_phi:chua da_dung:0` |
| 40 | man_hinh | `chon_the` (chạm "Kỹ năng Quý" → 2 thẻ Quý, dòng phụ "Ông Lão Chài bày 2 phép Quý · chọn một") |
| 41 | vo_so | `60` |
| 46 | ky_nang | `thuy_ran_nuoc:1` |
| 47 | man_hinh | `cho` (chọn thẻ xong quay lại Chợ) |
| 48 | cho | `mo:doi_the,ky_nang_quy` |
| 52 | vo_so | `20` (chạm "Hồi 30% máu", 40) |
| 53 | cho | `mo:doi_the,ky_nang_quy,hoi_mau` |
| 60 | man_hinh | `phong` (chạm "Đi tiếp") |
| 61 | cho | `da_roi:doi_the,ky_nang_quy,hoi_mau` |
| 75 | phong | `12` |
| 76 | vo_so | `20` |

Ảnh (Pixel 3): `cho_nut_mo.png` (bảng vừa mở), `cho_nut_the_quy.png`, `cho_nut_da_mua.png` (ba món đóng dấu), `cho_nut_roi.png`.

## luu_giua_luot.txt — `--seed=5 --moi` (KHÔNG bất tử; story 002, 28/10/2026)

Vào phòng 2 (tự lưu đầu phòng), đánh dở, lệnh `mo_lai` (tắt app, mở lại — đọc lượt lưu từ `user://kiem_thu/`) → tiếp tục **đúng phòng 2 từ đầu
phòng**. Log có `dòng 51: mo_lai — tiếp tục lượt đã lưu`. Chạy một mình (`--moi` xóa thư mục kiểm thử chung). Chưa có Làng → không có bước
"Lưu và về Làng" (thêm khi Tạm dừng có nút đó, story 004). Đạt headless `--toc=1` và `--toc=4`, cùng số.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 15 | vi_tri | `159,392` |
| 18 | ky_nang | `tr_toc_danh:1` |
| 34 | phong | `2` |
| 35 | vi_tri | `88,392` (ô P của `c1_08`) |
| 36 | vo_so | `13` |
| 37 | mau | `76/100` (máu lúc vào phòng 2) |
| 46 | vi_tri | `126,392` (đã rời ô P) |
| 47 | so_quai | `3` |
| 48 | mau | `76/100` |
| 52 | man_hinh | `phong` |
| 53 | phong | `2` (đúng phòng) |
| 54 | vi_tri | `88,392` (về ô P — đầu phòng) |
| 55 | so_quai | `3` (đủ quái đầu phòng — đợt 1 của 2; 29/10 tối story 007: phòng 2 hai đợt 70% / 60% B(2), trước 1 đợt: 4) |
| 56 | ky_nang | `tr_toc_danh:1` |
| 57 | vo_so | `13` |
| 58 | mau | `76/100` (= dòng 37) |
| 62 | man_hinh | `chon_the` (chơi tiếp được tới sạch phòng 2) |
| 63 | phong | `2` |

## chet_tat_app.txt — `--seed=5 --moi --phong=10` (KHÔNG bất tử; story 002, 28/10/2026)

Đứng yên ở phòng Thuồng Luồng tới chết → bảng Hồi sinh? (lượt lưu có `cho_hoi_sinh = true`) → `mo_lai` → **vẫn bảng Hồi sinh?**, không vào
phòng, máu không hồi → Thôi → Kết quả (docs/07 §9.4, §9.6). Log có `dòng 19: mo_lai — tiếp tục lượt đã lưu`. Chạy một mình. Đạt headless
`--toc=1` và `--toc=4`, cùng số.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 10 | phong | `10` |
| 11 | mau | `100/100` |
| 13 | man_hinh | `hoi_sinh` |
| 14 | mau | `0/100` |
| 15 | trang_thai | `dead` |
| 16 | hoi_sinh | `tra_phi:chua long_mach:chua` |
| 20 | man_hinh | `hoi_sinh` (sau `mo_lai`: **không** `phong`) |
| 21 | phong | `10` |
| 22 | mau | `0/100` (máu không hồi) |
| 23 | trang_thai | `dead` |
| 24 | hoi_sinh | `tra_phi:chua long_mach:chua` |
| 29 | man_hinh | `ket_qua` |

`cho 1` trước `thoat`: thoát ngay khi Kết quả vừa hiện thỉnh thoảng in `2 ObjectDB instances were leaked` (AudioStreamPlaybackWAV, `--toc=4`,
cả khi bỏ `mo_lai` — lỗi thoát đã biết, không do `mo_lai`); chờ 1 s thì 0 dòng `leaked`.

## hoi_sinh_cham_dup.txt — `--seed=5 --moi --phong=10` (KHÔNG bất tử; chơi thử B 29/10/2026 lỗi 1)

Chạm đúp Hóa Rồng đúng lúc chết không bấm hộ nút Thôi: đứng yên ở phòng Thuồng Luồng tới chết → bảng Hồi sinh? → **ngay lúc bảng mở**
`cham_dup @Thôi` (hai cú gõ vào giữa nút Thôi, ≈ 0,05 s ở `--toc=4`, 0,18 s ở `--toc=1` — trong 0,45 s chống chạm nhầm `RunOverlay.PANEL_TAP_GUARD`)
→ vẫn bảng Hồi sinh?, quyền hồi sinh chưa dùng → `cho 2` (≥ 0,45 s thật) → `cham @Thôi` (chạm 1: hỏi lại) → `cho 2` → `cham @Thôi` → Kết quả
(**30/10, duyệt RC N1 — có chủ ý:** Thôi rời giữa bảng xuống đáy màn và cần hai chạm; dòng 25–27 thêm chạm 1 + chờ). Lúc World chờ Hồi sinh, `cham` / `cham_dup`
của kịch bản đi vào **giao diện** (ScriptInput `gui_touch` → main.gd đẩy chuột trái thật qua Viewport → `_input` của lớp phủ (TapGuard) →
nút) — `@<chữ nút>` chạm vào giữa nút đó (bố cục bảng khác nhau giữa Mac headless 480 × 480 và điện thoại). Trước khi sửa: dòng 19 =
`ket_qua` (cú gõ đầu bấm Thôi), dòng 25 báo `LỖI … cham @nút chỉ dùng được lúc bảng Hồi sinh? đang mở`. Chạy một mình (`--moi`).
Đạt headless `--toc=1` và `--toc=4`, cùng số.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | phong | `10` |
| 14 | man_hinh | `hoi_sinh` |
| 15 | trang_thai | `dead` |
| 19 | man_hinh | `hoi_sinh` (chạm đúp lúc bảng mở **không** bấm Thôi) |
| 20 | hoi_sinh | `tra_phi:chua long_mach:chua` |
| 21 | trang_thai | `dead` |
| 26 | man_hinh | `hoi_sinh` (30/10 duyệt RC N1: Thôi ở đáy màn, chạm 1 chỉ đổi chữ "Chạm lần nữa để bỏ hồi sinh"; trước: dòng 26 = `ket_qua`) |
| 29 | man_hinh | `ket_qua` (chạm 2 riêng — cách chạm 1 ≥ 0,3 s — thì bỏ hồi sinh) |
| 30 | trang_thai | `dead` |

## lang_luot.txt — `--seed=5 --bat-tu --moi --lang` (story 004 phần 1, 28/10/2026)

Làng → Chọn chương → lượt → Kết quả → Làng (05 §2, §4.2, §4.3, §4.7, §4.8; tiêu chí 1 story 004). `--lang` mở thẳng Làng (đường người chơi lần
đầu vào thẳng lượt, 05 §7.1 — kiểm bằng `--menu --moi`); `--moi` xóa `user://kiem_thu/` → hồ sơ trống, **chạy một mình**. Ở Làng / Chọn chương
kịch bản chỉ dùng `cho`, `nut`, `kiem`, `anh` (đồng hồ của main.gd, thời gian thật × `--toc`); `nut` theo chữ hoặc tooltip (nhà trong Làng:
`Lên đường`, `Mặt Trống`...; thẻ chương: tên chương). Đổi màn giữ kịch bản tới khi màn mới dựng xong → cùng số ở mọi `--toc`.
Đạt headless `--toc=1` và `--toc=4`, cùng số; Pixel 3 (APK 28/10 12:01) cùng mọi dòng `KIỂM`. Ảnh: `production/qa/evidence/story-004-meta-lang-mat-trong/`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 13 | man_hinh | `lang` |
| 14 | lang | `chon_chuong` (hồ sơ trống: chỉ thuyền; nhà khác vẽ bản khóa, không lưới ô) |
| 15 | tien | `vo_so=0,ngoc_trai=0` |
| 20 | man_hinh | `chon_chuong` |
| 21 | lua_chon | `the=1:mo,do_kho=thuong,vu_khi=lao_dong` |
| 23 | lua_chon | `the=2:khoa,do_kho=thuong,vu_khi=lao_dong` (VÀO tắt) |
| 25 | lua_chon | `the=1:mo,do_kho=thuong,vu_khi=lao_dong` |
| 31 | man_hinh | `phong` |
| 32 | phong | `1` |
| 35 | man_hinh | `tam_dung` |
| 38 | man_hinh | `ket_qua` (ảnh `ket_qua.png`: "BỎ LƯỢT", nút "Về Làng") |
| 42 | man_hinh | `lang` |
| 43 | lang | `chon_chuong,mat_trong,thu_tich` (sau lượt 1, 05 §7.2) |
| 44 | tien | `vo_so=150,ngoc_trai=0` (bỏ lượt sau 1 s: chưa nhặt sò, nhưng lượt đầu đời mang về tối thiểu 150 — sàn `MatTrong.shells_home`, story 006 29/10, 04 §2.1; bảng này chưa cập nhật lúc đó — đo lại 29/10 tối story 007) |
| 46 | man_hinh | `mat_trong` (story 004 phần 2: nhà Mặt Trống mở màn Mặt Trống; trước là dải "Mặt Trống: sắp có") |
| 48 | man_hinh | `lang` (Quay lại) |
| 55 | man_hinh | `phong` |
| 59 | man_hinh | `lang` (Tạm dừng › Lưu và về Làng) |
| 60 | lang | `chon_chuong,mat_trong,thu_tich,tiep_tuc` |
| 63 | man_hinh | `phong` (Tiếp tục) |
| 64 | phong | `1` (đầu phòng đã lưu) |
| 68 | man_hinh | `lang` |
| 71 | man_hinh | `ket_qua` (Làng › Bỏ lượt hai bước) |
| 74 | man_hinh | `lang` |
| 75 | lang | `chon_chuong,mat_trong,thu_tich,thanh_tuu,trang_phuc,thu_thach` (sau lượt 2) |

Mỗi lần Làng mở, log có dòng `AM nh_lang` (nhạc Làng, AmThanh.play_village_music — 28/10 phần 2).

## mat_trong.txt — `--seed=5 --bat-tu --lang --ho-so=res://tests/ho_so/lang_mat_trong.json` (story 004 phần 2, 28/10/2026)

Mặt Trống Đồng + Lò Đúc (04 §3, §4; 05 §4.9, §4.10; 07 §9.4 "khắc ô, trừ tiền"). Hồ sơ mẫu `lang_mat_trong.json`: sau lượt 1, 1.000 vỏ sò,
đã thắng chương 1 (Nỏ Đồng mở được), chưa khắc ô, Lao Đồng cấp 1. Làng → Mặt Trống: Thân Rồng → Khắc (−150) → ô vòng 4 khóa → Làng → Lò Đúc:
Nâng Lao Đồng (−600) → Nỏ Đồng → Mở (miễn phí) → Làng → Mặt Trống: Thân Rồng cấp 2 giá 300 > 250 → Khắc không trừ → Làng → Lên đường →
VÀO: lượt mới máu 110/110 (Thân Rồng +10) với Lao Đồng cấp 2. `--ho-so` chạy trong thư mục riêng `user://kiem_thu_ho_so/` (xóa đầu mỗi
lần chạy) — không ảnh hưởng kịch bản khác; vẫn chạy một mình (ghi hồ sơ). `nut` theo tooltip: ô = tên ô (`Thân Rồng`), thẻ vũ khí = tên
vũ khí, nút `Khắc`, `Nâng` (chữ trên nút là "Nâng · 600"), `Mở`, `Quay lại`. Mục `kiem` mới: `mat_trong`, `o_chon`, `vu_khi_ho_so`,
`vk_chon` (màn ngoài lượt), `vu_khi` (trong lượt). Đạt headless `--toc=1` và `--toc=4`, cùng số.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 11 | man_hinh | `lang` |
| 12 | lang | `chon_chuong,mat_trong,lo_duc,thu_tich` (Lò Đúc hiện: ≥ 600 sò / Nỏ mở được) |
| 13 | tien | `vo_so=1000,ngoc_trai=0` |
| 17 | man_hinh | `mat_trong` |
| 18 | o_chon | `-` (chưa chọn ô) |
| 20 | o_chon | `mt_mau:cap=0/3,gia=150,trang_thai=du_tien` |
| 24 | tien | `vo_so=850,ngoc_trai=0` (Khắc trừ 150) |
| 25 | mat_trong | `mt_mau:1` |
| 26 | o_chon | `mt_mau:cap=1/3,gia=300,trang_thai=du_tien` |
| 30 | o_chon | `mt_long_mach:cap=0/1,gia=8000,trang_thai=khoa` (vòng 4 chưa mở; nút Khắc tắt; 29/10 story 006 AC5: giá 6000 → 8000, 04 §3) |
| 36 | man_hinh | `lang` |
| 38 | man_hinh | `lo_duc` |
| 39 | vk_chon | `lao_dong:cap=1/5,gia=600,trang_thai=nang_duoc` |
| 43 | tien | `vo_so=250,ngoc_trai=0` (Nâng trừ 600) |
| 44 | vk_chon | `lao_dong:cap=2/5,gia=1600,trang_thai=thieu_so` (29/10 story 006 AC5: giá cấp 3 1200 → 1600, 04 §4) |
| 48 | vk_chon | `no_dong:cap=0/5,gia=-,trang_thai=mo_duoc` |
| 50 | vu_khi_ho_so | `lao_dong:2,no_dong:1` |
| 51 | tien | `vo_so=250,ngoc_trai=0` (mở vũ khí không tốn sò — 04 §4 "không bán") |
| 59 | o_chon | `mt_mau:cap=1/3,gia=300,trang_thai=thieu_so` |
| 61 | tien | `vo_so=250,ngoc_trai=0` (thiếu sò: Khắc không trừ, nút rung) |
| 62 | mat_trong | `mt_mau:1` |
| 69 | lua_chon | `the=1:mo,do_kho=thuong,vu_khi=lao_dong` |
| 71 | man_hinh | `phong` |
| 72 | mau | `110/110` (Thân Rồng cấp 1 vào lượt sau) |
| 73 | vu_khi | `lao_dong:2` (cấp Lò Đúc vào lượt sau) |

Ảnh: `mat_trong_truoc.png`, `mat_trong_sau.png`, `mat_trong_vong_khoa.png`, `lo_duc_truoc.png`, `lo_duc_nang.png`, `lo_duc_mo_no.png`,
`mat_trong_thieu_so.png`.

## trum_ngu_tinh.txt — `--seed=5 --bat-tu --phong=20 --het-sau=0 --ky-nang=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu` (story 002, 28/10/2026)

Ngư Tinh (03 §3.3): đứng tự đánh tới pha 3 (≈ 100 s) → 2 lò L bật; đi tới lò phải (200, 344) nhặt Khối Sắt Nung; đứng yên → đòn kế lúc miệng
há là ném → trúng (`kiem sat_nung` mới: `lo:S/N mang bay trung`); hạ trùm → Kết quả. ≈ 150 s mô phỏng (`--toc=1` ≈ 150 s thật). Phụ thuộc
máu / chu kỳ đòn / lực hút Ngư Tinh và bộ 12 kỹ năng: đổi số trùm thì dời `cho 104` (tới pha 3) và hướng `keo 6 19` (từ chỗ bị hút tới lò).
Đạt headless `--toc=1` và `--toc=4`, cùng số.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 10 | loai_phong | `trum` |
| 11 | trum_pha | `1` |
| 12 | sat_nung | `lo:0/2 mang:khong bay:khong trung:0` (lò nguội ở pha 1–2) |
| 16 | trum_pha | `3` |
| 17 | trum_mau | `2418/7500` (< 33%) |
| 18 | sat_nung | `lo:2/2 mang:khong bay:khong trung:0` |
| 19 | vi_tri | `136,149` (bị hút lên mép nước) |
| 26 | vi_tri | `203,341` (≤ 10 px tâm lò (200, 344)) |
| 27 | sat_nung | `lo:1/2 mang:co bay:khong trung:0` |
| 31 | sat_nung | `lo:2/2 mang:khong bay:khong trung:1` (ném trúng miệng; lò đã hồi 6 s) |
| 32 | trum_mau | `1314/7500` |
| 37 | man_hinh | `ket_qua` |
| 38 | trum_pha | `-` (trùm đã chết) |

## trum_ho_tinh.txt — `--seed=5 --bat-tu --chuong=2 --phong=20 --het-sau=0 --ky-nang=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu` (story 005 tiêu chí 6, 28/10/2026; 29/10 thêm pha 3)

Hồ Tinh chín đuôi (03 §4.3, `src/core/boss/ho_tinh.gd`): đứng tự đánh qua 3 đốt máu (≈ 42 s; 28/10 máu 8.000 → 5.500, `cho` 56,25 → 40,25 — cân bằng story 005, `bao-cao/2026-10-28-can-bang-c2-story005.md`) → pha 2 "Hóa người": khói 0,6 s rồi 3 bóng người
cách nhau ≥ 96 px, chỉ bản thật có lửa cáo (`kiem ho_tinh` mới: `duoi nguoi ban that lua nuoc`; `kiem trum_gia` = số bản giả) → ảnh
`trum_ho_tinh_pha2.png` (bằng chứng `kiem_doc_duoc.py --ho-tinh`; sidecar `.json` có thêm khóa `trum` {kind, nguoi, lua_duoi, that, lua, gia}) →
đi chéo về phía bản thật 1 s rồi đứng: tự ngắm chọn bản thật (gần nhất) → trúng 3 đòn (loạt Đa Tia tính một đòn) → hiện hình cáo, 2 bản giả
tan, không bản giả nào nổ (máu không được hồi 2%). Chỗ bản thật theo seed + chỗ người chơi lúc đòn D bắt đầu: đổi máu / chu kỳ / bộ kỹ năng /
sơ đồ `c2_tru` thì chạy lại, đọc dòng 19, sửa hướng `keo -12 -10`. Đạt headless `--toc=1` và `--toc=4`, cùng số (28/10, B). Ác Mộng: chưa có
bảng (máu 12.800 → pha 2 muộn hơn; cần mốc `cho` riêng).
(28/10: `ChainView.boss_rects` lấy trị tuyệt đối khi thân cáo lật trái — hết `Rect2 size is negative`.)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | loai_phong | `trum` |
| 13 | trum_pha | `1` |
| 14 | ho_tinh | `duoi:9 nguoi:khong ban:1 that:120,72 lua:co nuoc:0` |
| 18 | trum_pha | `2` |
| 19 | ho_tinh | `duoi:6 nguoi:co ban:3 that:40,312 lua:co nuoc:0` |
| 20 | trum_gia | `2` |
| 28 | vi_tri | `85,350` |
| 29 | ho_tinh | `duoi:6 nguoi:co ban:3 that:40,312 lua:co nuoc:0` (chưa đủ 3 đòn) |
| 33 | ho_tinh | `duoi:6 nguoi:khong ban:1 that:39,301 lua:co nuoc:0` (hiện hình; thân dời ra chỗ trống cho hb cáo; 29/10, trước `32,304`) |
| 34 | trum_gia | `0` |
| 35 | trum_mau | `3597/5500` (< 3667 = ranh đốt 6: không hồi; 29/10, trước `3534/5500`, 28/10 `5218/8000`) |
| 39 | trum_pha | `3` (29/10, dòng mới: đứng tự đánh thêm 80 s) |
| 40 | ho_tinh | `duoi:3 nguoi:khong ban:1 that:47,226 lua:co nuoc:2` → ảnh `trum_ho_tinh_pha3.png`: cột 1 và 2 hai mép là nước dâng (view vẽ như ruộng ngập c2_03) |

29/10 (sửa sau chơi thử Pixel 3, `bao-cao/2026-10-29-choi-thu-story005-a.md` lỗi 1 và 8): trùm cáo chống kẹt lúc nghỉ (`CaoChungAI._wander`
đổi chỗ khi đứng yên 0,6 s / Hồ Tinh rời nước khi nước dâng) làm pha 2 tới muộn hơn — `cho` dòng 17: 40,25 → 41,9 (hóa người ở 42,4 s,
cùng chỗ bản thật `40,312`). Thêm bước 5 (pha 3, nước dâng) ≈ 126 s mô phỏng.

## trum_moc_tinh.txt — `--seed=5 --bat-tu --chuong=3 --phong=20 --het-sau=0 --ky-nang=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu` (story 006, 29/10/2026)

Mộc Tinh (03 §5.3, `src/core/boss/moc_tinh.gd`): từ ô P (8,24) đi qua 4 trống đồng trên giá theo 3 cạnh hình vuông (≈ 6,5 s; dưới phải →
dưới trái → trên trái → trên phải) → mỗi trống sáng (`kiem moc_tinh` mới: `trong:N/4 giap:co|vo pha_giap:K choang:co|khong duoi:co|khong
gai:G`) → đủ 4 → phá giáp 6 s + Choáng 2 s, 4 trống tắt → ảnh `trum_moc_tinh_pha_giap.png` (view: trống sáng / tắt, thân nứt giáp + choáng)
→ đứng tự đánh 130 s (đứng sát trống trên phải nên mỗi lần hết nghỉ trống đó sáng lại) tới pha 3 → nhổ gốc, đuổi theo, vệt rễ gai →
ảnh `trum_moc_tinh_pha3.png` (≈ 140 s mô phỏng). Đạt headless `--toc=1` và `--toc=4`, cùng số (29/10, B). Đổi máu / chu kỳ / sơ đồ `c3_tru`
thì chạy lại; chỗ đứng sau mỗi đoạn (thêm `kiem vi_tri`): (197,360) (69,350) (57,217) (187,202) — đánh khi tâm cách tâm ô ≤ 18 px.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | loai_phong | `trum` |
| 13 | trum_pha | `1` |
| 14 | moc_tinh | `trong:0/4 giap:co pha_giap:0 choang:khong duoi:khong gai:0` |
| 21 | moc_tinh | `trong:1/4 giap:co pha_giap:0 choang:khong duoi:khong gai:0` |
| 28 | moc_tinh | `trong:2/4 giap:co pha_giap:0 choang:khong duoi:khong gai:0` |
| 35 | moc_tinh | `trong:3/4 giap:co pha_giap:0 choang:khong duoi:khong gai:0` |
| 42 | moc_tinh | `trong:0/4 giap:vo pha_giap:1 choang:co duoi:khong gai:0` → ảnh `trum_moc_tinh_pha_giap.png` |
| 47 | trum_pha | `3` |
| 48 | moc_tinh | `trong:1/4 giap:co pha_giap:1 choang:khong duoi:co gai:1` → ảnh `trum_moc_tinh_pha3.png` (29/10 luồng C: từ `gai:3` — Mầm Gỗ máu 60 → 32, chết sớm hơn nên nhịp pha 3 lệch; đo `--toc=1` và `--toc=4` cùng số) |

## cong_lang.txt — `--seed=10 --chuong=2 --phong=4 --bat-tu` (story 005, cơ chế chương 2, 28/10/2026)

Cống làng (THIET_KE_MAN §4.1, §4.3; `src/core/props.gd`): seed 10 phòng 4 chương 2 rút `c2_03` Ruộng Bỏ Hoang (29/10: `--phong=N` chương 2 rút trước sơ đồ các phòng 2..N−1, `World._preroll_maps` — seed 7 cũ nay ra `c2_11`; seed 10 cho đúng mọi giá trị bảng dưới) (cửa cống `=` (3,11), ruộng khô `t`
hàng 12–14). Đi tới bờ ruộng sát cống (≤ 48 px, `vat_the.tu_ngam.cong_cach`) → tự ngắm bắn cống trước quái, 3 đòn → vỡ → ruộng báo trước 0,5 s
→ ngập (nước nông tới hết phòng) → bước xuống ruộng ngập: +20% tốc đánh; quái đi bộ đứng ruộng ngập chậm 40% (`kiem cong` mới:
`cong:H nuoc:kho|bao_truoc|dang cham:N/M toc_danh:K` — N/M = quái đi bộ trên ô `t` đang chậm / tổng). Đạt headless `--toc=1` và `--toc=4`, cùng
số (28/10, luồng A). Đổi sơ đồ `c2_03`, quái chương 2 hay nhịp tự đánh thì chạy lại, sửa bảng. Ảnh: `cong_lang_ngap.png`, `cong_lang_ruong.png`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | so_do | `c2_03` |
| 13 | cong | `cong:3 nuoc:kho cham:0/0 toc_danh:1.00` |
| 22 | vi_tri | `90,203` (cách tâm cống ≈ 39 px) |
| 26 | cong | `cong:vo nuoc:dang cham:0/0 toc_danh:1.00` (đứng bờ khô) |
| 34 | vi_tri | `60,202` (ô (3,12), ruộng ngập) |
| 36 | cong | `cong:vo nuoc:dang cham:2/2 toc_danh:1.20` (2 quái đi bộ trên ruộng ngập, cả 2 chậm 40%; người chơi +20% tốc đánh) |
| 39 | cong | `cong:vo nuoc:dang cham:2/2 toc_danh:1.20` (dòng mới 28/10 lượt 2: kiểm lần hai 1 s sau — luật quái chậm được thấy ở hai thời điểm, không phải một khung may mắn) |

28/10 lượt 2 (cân bằng chương 2, `bao-cao/2026-10-28-can-bang-c2-story005.md` §8): sau lượt 1, dòng 36 đọc `cham:0/0` (không còn quái đi bộ
trên ruộng lúc đó) nên không kiểm luật quái chậm. Với nhịp quái chương 2 mới (Cáo Lửa nghỉ 1,4 s, Ma Trơi chu kỳ 3,5 s, Yêu Binh nghỉ đâm 1,1 s),
quái đi bộ lội vào ruộng ngập trong khoảng +1,0…+4,0 s sau dòng 34 (đo bằng `kiem cong` mỗi 0,5 s); dòng 36 (+2,5 s) và dòng 39 (+3,5 s) nằm giữa
khoảng đó và đọc `2/2` ở `--toc=1` và `--toc=4`. Đổi nhịp / máu quái chương 2 hay sơ đồ `c2_03` thì đo lại khoảng này (chèn `cho 0.5` + `kiem cong`
sau dòng 34) và dời `cho` dòng 35 vào giữa khoảng; N phải ≥ 1 ở cả hai dòng.

## huong_dan.txt — `--seed=5 --moi --menu` (story 004 tiêu chí 6, 28/10/2026)

Lần mở app đầu tiên (05 §7.1, 07 §9.4): hồ sơ trống, đường người chơi `--menu` → vào thẳng phòng 0 "Bãi Biển" (`c0_huong_dan`, HUD ghi
"Bãi Biển"). Story 006 (29/10): trước phòng 0 là tranh t1 (`kiem man_hinh` = `tranh`) — `nut Bỏ qua`; các dòng sau dời +5. Các bước do lõi (`src/core/tutorial.gd`) quyết; giao diện chỉ hiện dải chữ (`src/ui/tutorial_strip.gd`). Lệnh chờ mới:
`cho_huong_dan <bước>`, `cho_vach` (vạch báo trước mới). Mục `kiem` mới: `huong_dan_ca` (`trung:N,qua:co|chua`), `dai_huong_dan` (khóa dải
đang hiện), `dai_thong_bao`, `goi_y`; `man_hinh` thêm `goi_y`. Bước 3b: cú húc thứ nhất của Cá Kiếm **trúng** (đứng yên) → vẫn `vach_do`
(`qua:chua`); cú thứ hai né (chạy ngang ngay khi vạch hiện) → `qua:co` → hạ cá → bước 4. Sau phòng 1: `mo_lai` tiếp tục phòng 1 (không về
phòng 0; hồ sơ `huong_dan_xong`), Bỏ lượt → Làng, `mo_lai` ở Làng → Làng. Chạy một mình (`--moi`, dùng chung `user://kiem_thu/`).
Đạt headless `--toc=1` và `--toc=4`, cùng số; Pixel 3 (APK 28/10 13:47) cùng mọi dòng, trừ `vi_tri` dòng 85 (trước story 006: 80) lệch 1 px (`119,117` — `anh` trên máy
chiếm khung). Ảnh: `huong_dan_1_di.png` … `huong_dan_8_goi_y.png` (bằng chứng `production/qa/evidence/story-004-meta-lang-mat-trong/40–47`).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | man_hinh | `tranh` (story 006: Khởi động → tranh t1, 05 §7.1 bước 1) |
| 13 | tranh | `t1_len_bo:1/1,nhan=tuong_truyen,hinh=co` → `nut Bỏ qua` (dòng 14) |
| 17 | man_hinh | `phong` (lần đầu: không menu) |
| 18 | phong | `0` |
| 19 | loai_phong | `huong_dan` |
| 20 | huong_dan | `di` |
| 21 | dai_huong_dan | `huong_dan_keo_de_di` |
| 28 | huong_dan | `di` (mới ≈ 40 px < 64) |
| 31 | vi_tri | `136,287` |
| 32 | huong_dan | `ban` |
| 33 | dai_huong_dan | `huong_dan_tha_tay` |
| 34 | so_quai | `3` (Tôm Binh) |
| 39 | man_hinh | `chon_the` (bộ cố định Đa Tia · Tốc Đánh · Máu Cây, không nút Đổi thẻ) |
| 40 | huong_dan | `ban` |
| 43 | ky_nang | `kim_da_tia:1` |
| 47 | dai_huong_dan | `-` (Cá Kiếm hiện, chưa có vạch) |
| 49 | dai_huong_dan | `huong_dan_vach_do` (trận đứng 0,3 s) |
| 52 | huong_dan_ca | `trung:1,qua:chua` (cú húc đầu trúng) |
| 53 | huong_dan | `vach_do` (**chưa né thành công thì chưa sang bước 4**) |
| 54 | mau | `92/100` (1 đạn Tôm Binh + 1 cú húc, mỗi đòn 4) |
| 62 | huong_dan_ca | `trung:1,qua:co` (né cú thứ hai) |
| 63 | dai_huong_dan | `huong_dan_cham_dup` |
| 64 | long_khi | `100` |
| 65 | so_quai | `4` (Ốc Con) |
| 71 | trang_thai | `dragon` |
| 73 | dai_huong_dan | `huong_dan_vao_bien` (cửa mở) |
| 74 | so_quai | `0` |
| 77 | trang_thai | không `dragon` (`attacking`) |
| 78 | vi_tri | `85,117` |
| 85 | vi_tri | `118,117` (giữa cửa x 96–144; Pixel 3: `119,117`) |
| 90 | phong | `1` |
| 91 | huong_dan | `-` |
| 92 | dai_huong_dan | `-` |
| 93 | ky_nang | `kim_da_tia:1` (mang sang) |
| 94 | mau | `100/100` (máu đầy khi vào phòng 1) |
| 95 | long_khi | `0` |
| 96 | dai_thong_bao | `-` (không lặp mẹo phòng 1 / "Đứng sau đá") |
| 97 | goi_y | `phong_1,sau_da,vach_do,hoa_rong` (đã dạy ở phòng 0) |
| 102 | man_hinh | `tam_dung` |
| 104 | man_hinh | `goi_y` (Tạm dừng › Gợi ý) |
| 107 | man_hinh | `tam_dung` |
| 112 | phong | `1` (`mo_lai`: tiếp tục lượt đã lưu — không phòng 0) |
| 113 | huong_dan | `-` |
| 119 | man_hinh | `ket_qua` |
| 121 | man_hinh | `lang` |
| 123 | man_hinh | `lang` (`mo_lai` ở Làng: đã chơi 1 lượt → Làng) |

## cua_hang_stub.txt — `--seed=5 --lang --phong=10 --vo-so=40 --ho-so=res://tests/ho_so/cua_hang.json` (story 004 phần 4, 28/10/2026)

Hồi sinh và Kết quả với quảng cáo Stub, Cửa hàng Stub (05 §4.8, §4.12; 04 §7.1, §7.2; 07 §9.4, §11). Hồ sơ mẫu `cua_hang.json`: sau lượt 3
(có ô Cửa hàng), 0 vỏ sò, 0 ngọc. Quảng cáo / mua giả lập chỉ có ở bản debug (bản release chưa plugin: ẩn nút quảng cáo, Cửa hàng "Sắp có").
`nut Xem quảng cáo · hồi 50%` / `nut +50% vỏ sò (quảng cáo)` giữ kịch bản tới khi hộp "[Quảng cáo giả lập]" (1 s thật) đóng. Sau hồi sinh không
đứng chờ chết lần hai: Long Quân tự đánh hạ Thuồng Luồng → "QUA PHÒNG 10", không phải THUA — THUA lấy ở lượt 2 (Thôi). `quang_cao` đếm theo
ngày máy (hồ sơ mẫu nạp lại mỗi lần chạy nên luôn bắt đầu từ 0).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 18 | man_hinh | `lang` |
| 19 | lang | `chon_chuong,mat_trong,thu_tich,thanh_tuu,trang_phuc,thu_thach,ruong,cua_hang` |
| 20 | tien | `vo_so=0,ngoc_trai=0` |
| 21 | quang_cao | `hom_nay:0` |
| 26 | phong | `10` |
| 27 | vo_so | `40` |
| 29 | man_hinh | `hoi_sinh` |
| 30 | mau | `0/100` |
| 31 | hoi_sinh | `tra_phi:chua long_mach:chua` |
| 35 | man_hinh | `phong` (quảng cáo xong → hồi sinh) |
| 36 | mau | `50/100` |
| 37 | hoi_sinh | `tra_phi:co long_mach:chua` |
| 38 | quang_cao | `hom_nay:1` |
| 44 | man_hinh | `ket_qua` |
| 45 | tien | `vo_so=40,ngoc_trai=0` (vỏ sò lượt về hồ sơ) |
| 47 | tien | `vo_so=60,ngoc_trai=0` (+⌊40 × 0,5⌋) |
| 48 | quang_cao | `hom_nay:2` |
| 54 | man_hinh | `lang` |
| 58 | man_hinh | `hoi_sinh` |
| 61 | man_hinh | `ket_qua` (THUA; 30/10 duyệt RC N1: `nut Thôi` hai lần — dòng 59, 60 — vì Thôi cần hai chạm; trước: dòng 60) |
| 62 | tien | `vo_so=100,ngoc_trai=0` (trước: dòng 61) |
| 67 | man_hinh | `lang` |
| 69 | man_hinh | `cua_hang` |
| 70 | quyen_mua | `-` |
| 77 | tien | `vo_so=100,ngoc_trai=120` |
| 78 | thong_bao | `Đã nhận 120 Ngọc Trai` |
| 81 | tien | `vo_so=100,ngoc_trai=120` (Hủy: không đổi) |
| 82 | quyen_mua | `-` |
| 85 | tien | `vo_so=100,ngoc_trai=420` (Ấn Thủy Phủ +300) |
| 86 | quyen_mua | `llq_an_thuy_phu` |
| 88 | thong_bao | `Đã khôi phục 1 giao dịch` |
| 89 | tien | `vo_so=100,ngoc_trai=420` (khôi phục không cộng lại) |
| 93 | man_hinh | `lang` |

Ảnh: `hoi_sinh.png`, `ket_qua_thuong_them.png`, `ket_qua_thua.png`, `cua_hang.png`, `cua_hang_gia_lap_mua.png`, `cua_hang_da_mua.png`.

## thu_tich.txt — `--seed=5 --lang --ho-so=res://tests/ho_so/thu_tich.json` (story 004 phần 4, 28/10/2026)

Thư Tịch (05 §4.11, 04 §5.1, 03 §1.2). Hồ sơ mẫu `thu_tich.json`: sau lượt 1, đã mở Tôm Binh (đã xem), Cua Đá, Cá Kiếm, Ốc tiền, Thuồng Luồng
(chưa xem); vào Làng mở thêm Lao Đồng (vũ khí có sẵn) → 6/30. Ô chưa mở bấm bằng id trang (tooltip, không lộ tên).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 11 | man_hinh | `lang` |
| 12 | thu_tich | `6/30,moi:5` |
| 16 | man_hinh | `thu_tich` |
| 17 | trang_tt | `-` |
| 21 | trang_tt | `quai_tom_binh:mo,nhan=sang_tao` |
| 25 | trang_tt | `-` |
| 27 | trang_tt | `trum_phu_thuong_luong:mo,nhan=sang_tao` |
| 28 | thu_tich | `6/30,moi:4` (xem trang → bỏ chấm mới) |
| 33 | trang_tt | `quai_cao_lua:khoa,nhan=sang_tao` (28/10: luồng R ký trang chương 2; trước: `chua_doi_chieu`) |
| 34 | thu_tich | `6/30,moi:4` |
| 39 | trang_tt | `mo_dau:mo,nhan=-` |
| 44 | man_hinh | `lang` |

Ảnh: `thu_tich_lang.png`, `thu_tich_luoi.png`, `thu_tich_tom_binh.png`, `thu_tich_thuong_luong.png`, `thu_tich_chua_mo.png`, `thu_tich_mo_dau.png`.

## tranh.txt — `--seed=5 --moi --menu` (story 006, 29/10/2026)

Tranh truyện lần mở app đầu tiên (05 §7.1 bước 1, §4.13; 03 §1.3): Khởi động → t1 "Lên bờ" (hình, nhãn *Tương truyền* góc dưới, nút Bỏ qua,
nhạc `nh_ket` — 06 §7.2) → `nut Bỏ qua` ghi `tranh_da_xem` + mở trang Thư Tịch văn hóa Lạc Long Quân → phòng 0 → Bỏ lượt → Làng → Thư Tịch ›
hàng Tranh truyện › `nut Lên bờ` (xem lại: không ghi hồ sơ) → `nut Tiếp` → Thư Tịch → `mo_lai` → Làng (không hiện lại t1). Màn Tranh truyện:
`kiem man_hinh` = `tranh`, `kiem tranh` = `<id>:<i>/<n>,nhan=…,hinh=co|khong`; `nut Tiếp` / `nut Bỏ qua` bỏ lọc chạm (người: chạm ngắn sau 0,35 s).
Chạy một mình (`--moi`). Đạt headless `--toc=1` và `--toc=4`, cùng số. Ảnh: `tranh_t1_bo_qua.png`, `tranh_t1_xem_lai.png`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 9 | man_hinh | `tranh` |
| 10 | tranh | `t1_len_bo:1/1,nhan=tuong_truyen,hinh=co` |
| 11 | tranh_da_xem | `-` (ghi khi rời thẻ) |
| 12 | nhac | `nh_ket` |
| 18 | man_hinh | `phong` |
| 19 | phong | `0` |
| 20 | tranh_da_xem | `t1_len_bo` |
| 21 | thu_tich | `2/30,moi:2` (văn hóa Lạc Long Quân + Lao Đồng có sẵn) |
| 25 | man_hinh | `ket_qua` |
| 27 | man_hinh | `lang` (bỏ lượt: không tranh kết chương) |
| 31 | man_hinh | `thu_tich` |
| 33 | man_hinh | `tranh` (xem lại) |
| 34 | tranh | `t1_len_bo:1/1,nhan=tuong_truyen,hinh=co` |
| 38 | man_hinh | `thu_tich` |
| 39 | tranh_da_xem | `t1_len_bo` |
| 43 | man_hinh | `lang` (`mo_lai`: không hiện lại t1) |
| 44 | tranh_da_xem | `t1_len_bo` |

## ket_thuc.txt — `--seed=5 --bat-tu --chuong=3 --phong=20 --het-sau=0 --ky-nang=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu --ho-so=res://tests/ho_so/chuong_3.json` (story 006 AC2/AC3, 29/10/2026)

Thắng chương 3 tới lời kết (03 §1.3, 05 §2, §4.13): hồ sơ mẫu `chuong_3.json` (đã thắng chương 1–2, đã xem t1–t4, chỉ số như hồ sơ trống) →
đánh 4 trống (đường của `trum_moc_tinh.txt`) → phá giáp → đứng tự đánh tới khi hạ Mộc Tinh → Kết quả → `nut Về Làng` → t6 → t7 → t8 → lời kết
gặp Âu Cơ (`man_hinh` = `ket`; lời của luồng R ở khóa `ket` truyen.json, cảm ơn + ghi công) → `nut Về Làng` → Làng → Chọn chương: chương 3
**mở** → VÀO lần đầu → t5 (tranh mở chương) → lượt (cờ `--phong=20` áp cho mọi lượt mới của lần chạy). ≈ 150 s mô phỏng.
**`hinh=co`** ở t5–t8 (hình `assets/tranh/t5…t8`, story 006, 29/10); riêng `ket`: `hinh` null → `khong` (thẻ chữ).
Đạt headless `--toc=1` và `--toc=4`, cùng số. Ảnh: `ket_t8.png`, `ket_loi_ket.png`, `ket_chon_chuong_3.png`, `ket_t5.png`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 10 | loai_phong | `trum` |
| 11 | tranh_da_xem | `t1_len_bo,t2_ba_khuc,t3_hang_cao,t4_dam_xac_cao` |
| 28 | moc_tinh | `trong:0/4 giap:vo pha_giap:1 choang:co duoi:khong gai:0` |
| 32 | trum_pha | `3` |
| 35 | man_hinh | `ket_qua` (THẮNG) |
| 39 | man_hinh | `tranh` |
| 40 | tranh | `t6_chieng_trong:1/4,nhan=sang_tao,hinh=co` |
| 41 | nhac | `nh_ket` |
| 43 | tranh | `t7_day_dan:2/4,nhan=tuong_truyen,hinh=co` |
| 45 | tranh | `t8_au_co:3/4,nhan=tuong_truyen,hinh=co` |
| 49 | man_hinh | `ket` |
| 50 | tranh | `ket:4/4,nhan=tuong_truyen,hinh=khong` |
| 51 | nhac | `nh_ket` |
| 55 | man_hinh | `lang` |
| 56 | tranh_da_xem | `t1_len_bo,t2_ba_khuc,t3_hang_cao,t4_dam_xac_cao,t6_chieng_trong,t7_day_dan,t8_au_co,ket` |
| 62 | lua_chon | `the=3:mo,do_kho=thuong,vu_khi=lao_dong` (chương 3 mở, không còn "Sắp có") |
| 66 | man_hinh | `tranh` |
| 67 | tranh | `t5_cay_quy:1/1,nhan=tuong_truyen,hinh=co` |
| 71 | man_hinh | `phong` |
| 72 | phong | `20` |
| 73 | tranh_da_xem | `t1_len_bo,t2_ba_khuc,t3_hang_cao,t4_dam_xac_cao,t6_chieng_trong,t7_day_dan,t8_au_co,ket,t5_cay_quy` |

## hanh_trang.txt — `--seed=5 --bat-tu --lang --ho-so=res://tests/ho_so/hanh_trang.json` (story 006, lỗi chặn chơi thử 29/10/2026)

Hành Trang (Mặt Trống `mt_khoi_dau`, 04 §3): đầu lượt chọn 1 trong 3 phép bậc Thường **trước** phòng 1. Lỗi chặn của chơi thử trọn game A
(`bao-cao/2026-10-29-choi-thu-tron-game-a.md`): World chờ quyết định `start_bonus` mà lớp phủ không có màn nào → phòng 1 trống, không đi được,
nhạc không lên, "Lưu và về Làng" mất lượt. Kịch bản cũ không thấy vì `chon` trả lời hộ World — ở đây chọn bằng **`nut <tên thẻ>`** (nút thẻ thật
của CardPick, chờ chống chạm nhầm như người). Hồ sơ mẫu `hanh_trang.json`: sau lượt 1 (đã thắng chương 1), `mat_trong` = `{"mt_khoi_dau": 1}`,
200 vỏ sò. `nut ≡` bấm nút Tạm dừng trực tiếp; trên máy, lúc màn thẻ phủ cả màn (che ≡), người chơi mở Tạm dừng bằng nút Back / app xuống
nền (main.gd `_on_back`, `NOTIFICATION_APPLICATION_PAUSED`) — kiểm tay trên Pixel 3. Mục `kiem` mới: `the_hien` = `<loại quyết định>:<id thẻ,…>` của màn chọn thẻ đang hiện (`-` khi đóng). Lưu lượt → chạy một mình.
Đạt headless `--toc=1` và `--toc=4`, cùng mọi dòng `KIỂM` (29/10/2026). Ảnh: `hanh_trang_chon.png`, `hanh_trang_phong_1.png`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | man_hinh | `lang` |
| 15 | man_hinh | `hanh_trang` (màn Hành Trang hiện ngay khi VÀO — trước bản sửa: World chờ, không có màn) |
| 16 | the_hien | `start_bonus:hoa_lua_thieu,tr_toc_danh,kim_ban_cheo` |
| 17 | so_quai | `0` (phòng 1 chưa dựng) |
| 18 | ky_nang | (trống) |
| 24 | man_hinh | `tam_dung` |
| 26 | man_hinh | `lang` (Tạm dừng › Lưu và về Làng lúc đang chọn) |
| 27 | lang | `chon_chuong,mat_trong,lo_duc,thu_tich,tiep_tuc` (lượt được lưu — trước bản sửa: không có `tiep_tuc`) |
| 29 | man_hinh | `hanh_trang` (Tiếp tục: vẫn hỏi Hành Trang) |
| 30 | the_hien | `start_bonus:hoa_lua_thieu,tr_toc_danh,kim_ban_cheo` (= dòng 16: bản lưu giữ rng trước lượt rút, không rút lại) |
| 34 | man_hinh | `phong` |
| 35 | the_hien | `-` |
| 36 | phong | `1` |
| 37 | ky_nang | `tr_toc_danh:1` |
| 38 | so_quai | `3` |
| 39 | nhac | `nh_c1` |
| 40 | vi_tri | `136,392` (ô P) |
| 44 | trang_thai | `moving` |
| 47 | vi_tri | `159,392` |

## meta_007.txt — `--seed=5 --lang --ngay=20261029 --ho-so=res://tests/ho_so/meta_007.json` (story 007 AC1 + Cài đặt)

Màn meta story 007 (05 §4.11, §4.12, §5): Làng đủ ô — **không còn dải "sắp có"** (test_lang_007 chốt) → Thành tựu (`nut Nhận Lên bờ` +10 ngọc)
→ Trang phục (`nut Xem Hắc Long`, mua Áo Lông Vũ Đông Sơn hai chạm `nut Mua Áo Lông Vũ Đông Sơn` ×2 −300, mua xong khoác luôn) → Làng (Long
Quân đỏ son) → Rương ngày thứ Năm (`nut Mở`: quảng cáo giả lập 1 s → 150 vỏ sò + 1 lượt đổi thẻ dự trữ) → Thử thách ngày (xem) → Cài đặt
(Giảm chuyển động bật, `nut Nhạc -` 70 → 60%, `nut English` dựng lại màn bằng tiếng Anh, `nut Tiếng Việt`). Mục `kiem` mới: `thanh_tuu`,
`trang_phuc` (+`xem=` ở màn Trang phục), `ruong`, `thu_thach`, `cai_dat`, `luyen_trum`, `che_do`; `thong_bao` đọc dải thông báo của mọi màn meta.
`--ngay=YYYYMMDD` ghim "hôm nay" (Lich.ngay_gia) — luật thử thách / thứ của rương tất định. Hồ sơ mẫu ở thư mục riêng (`--ho-so`).
Đạt headless `--toc=1` và `--toc=4`, cùng mọi dòng `KIỂM` (29/10/2026). Ảnh: `meta_lang.png`, `meta_thanh_tuu.png`, `meta_thanh_tuu_nhan.png`,
`meta_trang_phuc.png`, `meta_trang_phuc_hac_long.png`, `meta_trang_phuc_dong_son.png`, `meta_lang_dong_son.png`, `meta_ruong.png`,
`meta_ruong_mo.png`, `meta_thu_thach.png`, `meta_cai_dat.png`, `meta_cai_dat_en.png`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 11 | man_hinh | `lang` |
| 12 | lang | `chon_chuong,mat_trong,lo_duc,thu_tich,thanh_tuu,trang_phuc,thu_thach,ruong,cua_hang` |
| 13 | thanh_tuu | `xong:2/25,nhan:0,cho:tt01+tt02` (Làng sync: hướng dẫn xong, thắng chương 1) |
| 14 | tien | `vo_so=700,ngoc_trai=330` |
| 20 | man_hinh | `thanh_tuu` |
| 24 | tien | `vo_so=700,ngoc_trai=340` |
| 25 | thanh_tuu | `xong:2/25,nhan:1,cho:tt02` |
| 26 | thong_bao | `Lên bờ: +10 Ngọc Trai` |
| 32 | man_hinh | `lang` |
| 34 | man_hinh | `trang_phuc` |
| 35 | trang_phuc | `dung=tp_mac_dinh,co=-,xem=tp_mac_dinh` |
| 39 | trang_phuc | `dung=tp_mac_dinh,co=-,xem=tp_hac_long` |
| 43 | tien | `vo_so=700,ngoc_trai=340` (chạm 1: "Chắc chắn mua?", chưa trừ) |
| 45 | tien | `vo_so=700,ngoc_trai=40` |
| 46 | trang_phuc | `dung=tp_dong_son,co=tp_dong_son,xem=tp_dong_son` |
| 50 | man_hinh | `lang` |
| 56 | man_hinh | `ruong` |
| 57 | ruong | `thu5:vo_so=150+doi_the_du_tru=1,mo=chua` |
| 61 | ruong | `thu5:vo_so=150+doi_the_du_tru=1,mo=co` |
| 62 | tien | `vo_so=850,ngoc_trai=40` |
| 68 | man_hinh | `lang` |
| 70 | man_hinh | `thu_thach` |
| 71 | thu_thach | `ngay=20261029,chuong=2,luat=mau_mong+no_chet,thang=chua` (29/10 tối W3: 8 luật lõi bật → bể luật đổi; trước `chi_riu+khoi_dau`) (pool hiện chỉ 2 luật có hiệu lực — xem thu_thach.json `co_hieu_luc`) |
| 77 | man_hinh | `lang` |
| 79 | man_hinh | `cai_dat` |
| 80 | cai_dat | `nhac=0.7,hieu_ung=0.9,rung=true,ban_kinh_can=28,an_can=false,hoa_rong_tu_dong=false,hien_so=true,rung_man=1.0,ngon_ngu=vi,giam_chuyen_dong=false` |
| 85 | cai_dat | `nhac=0.6,…,ngon_ngu=vi,giam_chuyen_dong=true` |
| 87 | man_hinh | `cai_dat` (dựng lại bằng tiếng Anh) |
| 88 | cai_dat | `nhac=0.6,…,ngon_ngu=en,giam_chuyen_dong=true` |
| 93 | man_hinh | `lang` |

## meta_007_en.txt — `--seed=5 --lang --ngay=20261029 --ngon-ngu=en --ho-so=res://tests/ho_so/meta_007.json` (story 007, ảnh tiếng Anh)

Đi qua cùng các màn bằng nút tiếng Anh (Feats, Outfits, Daily Chest, Daily Trial, Settings, Codex › River Wyrm › Boss Practice), chỉ chụp
(`meta_en_*.png`) + kiểm màn. Đạt headless `--toc=4` (29/10/2026).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 9 | man_hinh | `lang` |
| 13 | man_hinh | `thanh_tuu` |
| 18 | man_hinh | `trang_phuc` |
| 20 | trang_phuc | `dung=tp_mac_dinh,co=-,xem=tp_hac_long` |
| 25 | man_hinh | `ruong` |
| 30 | man_hinh | `thu_thach` |
| 35 | man_hinh | `cai_dat` |
| 40 | man_hinh | `thu_tich` |
| 42 | trang_tt | `trum_phu_thuong_luong:mo,nhan=sang_tao` |
| 47 | man_hinh | `lang` |

## luyen_trum.txt — `--seed=5 --lang --ho-so=res://tests/ho_so/meta_007.json` (story 007, Luyện trùm)

Thư Tịch › trang Thuồng Luồng (đã gặp) → `nut Luyện trùm` → lượt LuyenTrum: vào thẳng phòng 10, máu đầy, Long Khí 50, 8 kỹ năng rút theo
seed (BotBrain.auto_picks — tất định); đứng yên tự đánh tới hết trận (không bảng Hồi sinh?: lớp phủ tự trả "Thôi"); Kết quả LUYỆN XONG / THUA
"không nhận thưởng", vỏ sò / ngọc không đổi, không tính lượt → `nut Về Thư Tịch`. Đạt headless `--toc=1` và `--toc=4`, cùng mọi dòng `KIỂM`
(29/10/2026). Ảnh: `luyen_trum_trang.png`, `luyen_trum_tran.png`, `luyen_trum_ket_qua.png`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 10 | man_hinh | `lang` |
| 11 | luyen_trum | `thuong_luong,ngu_tinh` |
| 12 | tien | `vo_so=700,ngoc_trai=330` |
| 14 | man_hinh | `thu_tich` |
| 16 | trang_tt | `trum_phu_thuong_luong:mo,nhan=sang_tao` |
| 20 | man_hinh | `phong` |
| 21 | che_do | `luyen_trum:thuong_luong` |
| 22 | phong | `10` |
| 23 | mau | `120/120` (máu đầy — Lao Đồng cấp 2 + hồ sơ) |
| 24 | ky_nang | `moc_mau_cay:1,tho_rua_vang:1,thuy_ran_nuoc:1,hoa_hoa_khi:1,sk_hoa_tho:1,kim_lien_xa:1,kim_ban_cheo:1,tho_da_dong:1` (đổi khi bộ thẻ / trọng số bot đổi) |
| 29 | man_hinh | `ket_qua` |
| 30 | tien | `vo_so=700,ngoc_trai=330` (không thưởng) |
| 34 | man_hinh | `thu_tich` |

## thu_thach_ngay.txt — `--lang --ngay=20261230 --ho-so=res://tests/ho_so/meta_007.json` (story 007, Thử thách ngày)

Làng › Thử thách (30/12/2026: chương 2, Phúc trời + Chỉ Rìu) → VÀO → lượt thử thách: seed 20261230 (không cần `--seed`), chương 2, Lao
Đồng (chưa có Rìu Xéo), 3 kỹ năng Quý của Phúc trời; ≡ › Bỏ lượt → Kết quả ("Thử thách ngày · 30/12/2026") → Về Làng: chưa nhận thưởng
(chưa tới phòng 10). Ảnh: `thu_thach_luot.png`, `thu_thach_ket_qua.png`.
**29/10 tối (W3, story 007 — có chủ ý):** 8 luật lõi bật (`thu_thach.json › co_hieu_luc`) nên bể luật đổi và 29/10/2026 nay rút Liều mạng + Yêu nổ;
đổi ngày kiểm sang 30/12/2026 (vẫn chương 2, Chỉ Rìu + Phúc trời), dòng +3 (chú thích). Đạt headless `--toc=1` và `--toc=4`, cùng số.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | man_hinh | `lang` |
| 14 | thu_thach | `ngay=20261230,chuong=2,luat=khoi_dau+chi_riu,thang=chua` |
| 16 | man_hinh | `phong` |
| 17 | che_do | `thu_thach:20261230` |
| 18 | phong | `1` |
| 19 | ky_nang | `tho_rua_vang:1,kim_lien_xa:1,kim_xuyen_giap:1` |
| 25 | man_hinh | `ket_qua` |
| 29 | man_hinh | `lang` |
| 30 | thu_thach | `ngay=20261230,chuong=2,luat=khoi_dau+chi_riu,thang=chua` |

## cai_dat_cuon.txt — `--seed=5 --lang --ngay=20261029 --ho-so=res://tests/ho_so/meta_007.json` (duyệt RC 30/10 S1)

Cài đặt: kéo NỘI DUNG lên phải cuộn (Pixel 3: 6/6 lần không cuộn — khung nhóm PanelContainer + nút mặc định `MOUSE_FILTER_STOP` nuốt cú
kéo trước ScrollContainer; sửa `ManChung.drag_through`). Lệnh mới **`vuot X1 Y1 X2 Y2 [GIAY]`** (màn ngoài lượt): kéo chuột trái thật qua
Viewport trong GIAY giây thật (không nhân `--toc`), nhả, chờ danh sách cuộn đứng yên (quán tính, ≤ 4 s). **`kiem cuon`** = `dau|giua|cuoi`
+ `,day=<tên nút thấp nhất nằm trọn trong khung cuộn>`. Kéo bắt đầu ở ba cột (công tắc x 230, nút − x 135, chữ x 40) — kéo từ nút không bấm
nút (dòng 19 không đổi). Headless (khung hình không giới hạn) một cú kéo đã tới đáy nhờ quán tính; trên Pixel 3 cần 2–3 cú. Trước khi sửa:
dòng 18 và 31 = `dau,day=CongTac_rung_man`. Đạt headless `--toc=1` và `--toc=4`, cùng số. Ảnh: `cai_dat_cuoi_vi.png`, `cai_dat_cuoi_en.png`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 10 | man_hinh | `cai_dat` |
| 12 | cuon | `dau,day=CongTac_rung_man` (Pixel 3 270 × 540: nút thấp nhất có thể khác) |
| 18 | cuon | `cuoi,day=NutHoTro` (Ngôn ngữ, Quyền riêng tư › Chính sách, Xóa dữ liệu, Giới thiệu › Hỗ trợ tới được bằng ngón; trước story 008: `NutChinhSach`) |
| 19 | cai_dat | `nhac=0.7,hieu_ung=0.9,rung=true,ban_kinh_can=28,an_can=false,hoa_rong_tu_dong=false,hien_so=true,rung_man=1.0,ngon_ngu=vi,giam_chuyen_dong=false` |
| 23 | man_hinh | `cai_dat` (English: màn dựng lại, về đầu) |
| 25 | cuon | `dau,day=CongTac_rung_man` |
| 31 | cuon | `cuoi,day=NutHoTro` |

## Ghi chú viết kịch bản

- Tọa độ px logic màn 270 × 480; phòng lệch (7, 40), ô 16 px. Chạm điều khiển phải ở y ≥ 40 (dải HUD bị bỏ).
- `keo DX DY GIAY` giữ ngón ở cuối đoạn kéo → nhân vật đi tiếp tới khi `nha`. Kéo ≥ 17 px (0,6R) là tốc tối đa 72 px/s.
- Va tường đẩy ra theo pháp tuyến từ điểm gần nhất (A sửa sau lượt kiểm 1): lệch vào góc đá thì **trượt qua góc** (chậm lại một chút khi
  vòng góc); chỉ đi thẳng vào mặt đá (tâm nằm trong bề ngang đá) mới bị chặn. Xem `goc_da.txt`.
- `cho_the` / `cho_phong` hết giờ 120 s mô phỏng thì báo lỗi; `cho` lúc đang chọn thẻ / tạm dừng trôi theo thời gian thật × `--toc`.

## duyet32_*.txt — ảnh duyệt 05 §10 (story 007 AC3, 30/10/2026)

Mười kịch bản chỉ để **chụp** 32 màn của docs/05 §10 (không có dòng `kiem` — đường đi chép từ `huong_dan`, `mieu`, `mieu_cho`,
`trum_ho_tinh`, `trum_moc_tinh`, `trum_ngu_tinh`, `chet_tat_app`): `duyet32_mo_dau` (màn 2–4), `duyet32_meta` (6–8, 24–32), `duyet32_luot`
(9, 12, 13, 20), `duyet32_mieu` (14), `duyet32_cho` (15, hồ sơ `tests/ho_so/duyet32_cho.json` có ô Chợ Lớn), `duyet32_trum_phu` (16, 19),
`duyet32_thua` (21, 22), `duyet32_ho_tinh` (17), `duyet32_moc_tinh` (18), `duyet32_thang` (23). Màn 1 (boot splash), 5, 10, 11 chụp bằng
`--anh`. Bản Anh `*_en.txt` (chỉ khác chữ nút) chạy kèm `--ngon-ngu=en`; cờ của từng kịch bản ở dòng `# Chạy:` đầu file. Cả mười (vi + en)
chạy headless `--toc=4` mã 0, 0 `LỖI kịch bản` (30/10/2026). Ảnh: `production/qa/evidence/story-007/32-man/`, báo cáo
`bao-cao/2026-10-30-duyet-32-man.md`.

## quang_cao_that.txt — CHỈ trên Pixel 3 với APK THỬ "Android KiemTienThu" (1.0.1, story 008, docs/07 §14.6)

Không chạy headless (cần AdMob / Play Billing thật). Cờ: `--seed=5 --lang --phong=10 --ho-so=res://tests/ho_so/cua_hang.json`, đẩy qua thư mục
ngoài của app (docs/BUILD.md §6.5). Đạt 30/10/2026 08:56–08:58: dòng 18 `kiem_tien = ads=admob store=play_billing | admob san_sang …`,
dòng 26 `hoi_sinh`, dòng 27 `… tai=co`, (quảng cáo thử của Google — người thử chạm nút đóng sau "Reward granted"), dòng 30 `phong`,
dòng 31 `mau = 50/100`, dòng 32 `hoi_sinh = tra_phi:co long_mach:chua`, dòng 33 `quang_cao = hom_nay:1`, dòng 43 `lang`, dòng 45 `cua_hang`.
Ảnh: `production/qa/evidence/story-008/kiem-tien-that/`.

## Chương 4 (1.1 "Bọc trăm trứng", luồng Q, 04/11/2026)

Bốn file mới cho buổi chơi thử Pixel 3 của chủ dự án (`bao-cao/choi-thu/2026-11-04-checklist-choi-thu-1.1.md`). Cả bốn chạy headless
`--toc=4` mã 0, 0 `LỖI kịch bản`, số dưới đây (Linux headless 270 × 480). Cờ ở dòng `# Chạy:` đầu file. Ảnh để vào
`production/qa/evidence/1.1-bo-trung/<tên>/`. Chưa có mục `kiem` cho chum mực / Hình Rồng / lông đã bắn — đọc gián tiếp (ghi ở đầu từng file).

**c4_au_co_phong1.txt** — `--seed=5 --chuong=4 --phong=1 --long-khi=94 --bat-tu`

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | man_hinh | `phong` |
| 13 | phong | `1` |
| 14 | so_do | `c4_01` |
| 15 | mau | `85/85` (Âu Cơ) |
| 16 | long_khi | `95` |
| 17 | vi_tri | `136,392` |
| 22 | long_khi | `100` |
| 23 | so_quai | `2` |
| 29 | trang_thai | `dragon` (Áo Lông Tiên) |
| 30 | long_khi | `0` |
| 39 | trang_thai | `dragon` |
| 40 | vi_tri | `136,309` (đi bộ ≈ 100 px/s) |
| 44 | trang_thai | `attacking` (hết 3,0 s) |
| 45 | long_khi | `0` |

**c4_long_vu.txt** — `--seed=5 --chuong=4 --phong=4 --bat-tu`

| Dòng | Mục | Mong đợi |
|---|---|---|
| 11 | phong | `4` |
| 12 | so_do | `c4_01` |
| 13 | mau | `85/85` |
| 14 | long_khi | `1` |
| 15, 19 | so_ne | `0` |
| 22 | so_ne | `1` |
| 23 | long_khi | `17` (2/s đánh + 4 của một lần Né) |
| 28 | so_ne | `1` |
| 29 | long_khi | `23` |
| 30 | mau | `85/85` |

**c4_giao_long.txt** — `--seed=5 --bat-tu --chuong=4 --phong=20 --het-sau=0 --ky-nang=<12 thẻ như trum_moc_tinh>`

| Dòng | Mục | Mong đợi |
|---|---|---|
| 13 | loai_phong | `trum` |
| 14 | so_do | `c4_tru` |
| 15 | trum_pha | `1` |
| 16 | trum_mau | `6400/6400` |
| 17 | mau | `85/85` |
| 27 | vi_tri | `58,261` (13 px khỏi tâm chum 56,248 → Hình Rồng) |
| 29 | trum_mau | `6318/6400` |
| 34 | trum_mau | `5916/6400` (−402; đối chứng đứng ở P không chạm chum: −187 cùng quãng) |
| 35 | trum_pha | `1` |
| 36 | mau | `85/85` |
| 45 | vi_tri | `187,247` (13 px khỏi chum 200,248) |
| 49 | trum_mau | `5544/6400` |

**c4_tranh.txt** — `--seed=5 --bat-tu --lang --phong=20 --het-sau=0 --ky-nang=<12 thẻ> --ho-so=res://tests/ho_so/day_du.json --beta` (đi từ Làng nên cần `--beta`; các kịch bản `--chuong=4` tự bật — docs/10 §11)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 10 | man_hinh | `lang` |
| 15 | lua_chon | `the=4:mo,do_kho=thuong,vu_khi=lao_dong` |
| 21 | man_hinh | `tranh` |
| 22 | tranh | `t9_chia_con:1/2,nhan=tuong_truyen,hinh=co` |
| 26 | tranh | `t10_phong_chau:2/2,nhan=tuong_truyen,hinh=co` |
| 30 | man_hinh | `hanh_trang` (ô Hành Trang của `day_du`) |
| 33 | man_hinh | `phong` |
| 34 | phong | `20` |
| 35 | so_do | `c4_tru` |
| 36 | mau | `121/121` |
| 47 | man_hinh | `ket_qua` (hạ Giao Long) |
| 51 | man_hinh | `tranh` |
| 52 | tranh | `t11_ben_yen:1/3,nhan=sang_tao,hinh=co` |
| 56 | tranh | `t12_xam_minh:2/3,nhan=tuong_truyen,hinh=co` |
| 60 | man_hinh | `ket` |
| 61 | tranh | `ket_2:3/3,nhan=sang_tao,hinh=khong` |
| 65 | man_hinh | `lang` |
| 66 | tranh_da_xem | `t9_chia_con,t10_phong_chau,t11_ben_yen,t12_xam_minh,ket_2` |

## Chương 5 (1.2 "Ngựa sắt", luồng cân bằng + QA, 04/11/2026)

Ba file mới cho buổi chơi thử Pixel 3 của chủ dự án (`bao-cao/choi-thu/2026-11-04-checklist-choi-thu-1.2.md`). Cả ba chạy headless
`--toc=4` mã 0, 0 `LỖI kịch bản`, số dưới đây (Linux headless 270 × 480). Đổi máu / đòn Yêu Khói Binh (`bao-cao/2026-11-04-can-bang-c5-1.2.md`)
thì dòng `trum_mau` đổi. Cờ ở dòng `# Chạy:` đầu file. Ảnh để vào `production/qa/evidence/1.2-ngua-sat/<tên>/`.
Chưa có mục `kiem` cho Lớn Bổng / bụi tre / Tre Ngà — đọc gián tiếp qua `mau` (máu tối đa) và `vi_tri` + `trum_mau` (ghi ở đầu từng file).
`--chuong=5` tự bật bản 1.2; `c5_tranh` đi từ Làng nên cần `--beta=1.2` (chỉ 1.2: chương 4 ẩn, chương 5 mở nhờ thắng chương 3).

**c5_giong_phong1.txt** — `--seed=5 --chuong=5 --phong=1 --long-khi=94 --bat-tu`

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | man_hinh | `phong` |
| 13 | phong | `1` |
| 14 | so_do | `c5_01` |
| 15 | mau | `80/80` (Gióng) |
| 16 | long_khi | `96` |
| 17 | vi_tri | `136,392` |
| 22 | long_khi | `100` |
| 23 | so_quai | `2` |
| 29 | trang_thai | `dragon` (Ngựa Sắt = lõi Hóa Rồng) |
| 30 | long_khi | `0` |
| 38 | trang_thai | `attacking` (hết 3,0 s) |
| 39 | mau | `82/82` (Ngựa Sắt quét sạch phòng 1 → Lớn Bổng +2, hồi 2) |
| 43 | man_hinh | `chon_the` |
| 44, 48 | mau | `82/82` |
| 47 | man_hinh | `phong` |

**c5_yeu_khoi_binh.txt** — `--seed=5 --bat-tu --chuong=5 --phong=20 --het-sau=0 --ky-nang=<12 thẻ như trum_moc_tinh>`

| Dòng | Mục | Mong đợi |
|---|---|---|
| 14 | loai_phong | `trum` |
| 15 | so_do | `c5_tru` |
| 16 | trum_pha | `1` |
| 17 | trum_mau | `7000/7000` (máu sau cân bằng; khởi điểm 6.000) |
| 18 | mau | `80/80` |
| 26 | vi_tri | `71,392` |
| 33 | vi_tri | `70,198` (14 px khỏi tâm bụi 56,200 → nhổ tre) |
| 35 | trum_mau | `6853/7000` |
| 40 | trum_mau | `6300/7000` (−553; đối chứng đứng ở P không nhổ tre: −290 cùng quãng) |
| 41 | trum_pha | `1` |
| 42 | mau | `80/80` |
| 51 | vi_tri | `187,197` (13 px khỏi tâm bụi 200,200) |
| 55 | trum_mau | `5832/7000` |

**c5_tranh.txt** — `--seed=5 --bat-tu --lang --phong=20 --het-sau=0 --ky-nang=<12 thẻ> --ho-so=res://tests/ho_so/day_du.json --beta=1.2`

| Dòng | Mục | Mong đợi |
|---|---|---|
| 12 | man_hinh | `lang` |
| 17 | lua_chon | `the=5:mo,do_kho=thuong,vu_khi=lao_dong` |
| 23 | man_hinh | `tranh` |
| 24 | tranh | `t13_ong_lao:1/2,nhan=tuong_truyen,hinh=co` |
| 28 | tranh | `t14_cau_be:2/2,nhan=tuong_truyen,hinh=co` |
| 32 | man_hinh | `hanh_trang` |
| 35 | man_hinh | `phong` |
| 36 | phong | `20` |
| 37 | so_do | `c5_tru` |
| 38 | mau | `115/115` |
| 54 | man_hinh | `ket_qua` (Yêu Khói Binh tan thành khói) |
| 59 | man_hinh | `tranh` |
| 60 | tranh | `t15_thien_tuong:1/3,nhan=tuong_truyen,hinh=co` |
| 64 | tranh | `t16_nui_soc:2/3,nhan=tuong_truyen,hinh=co` |
| 68 | man_hinh | `ket` |
| 69 | tranh | `ket_3:3/3,nhan=sang_tao,hinh=khong` |
| 73 | man_hinh | `lang` |
| 74 | tranh_da_xem | `t13_ong_lao,t14_cau_be,t15_thien_tuong,t16_nui_soc,ket_3` |
