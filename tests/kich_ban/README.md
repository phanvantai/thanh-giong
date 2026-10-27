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
| 40 | ky_nang | `tr_chi_mang:1` (bể thẻ M1 của C; Mộc không ra thẻ ở M1) |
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

## chon_the_nut.txt — `--seed=5 --bat-tu` (từ luồng F)

| Dòng | Mục | Mong đợi |
|---|---|---|
| 4 | man_hinh | `chon_the` |
| 6 | man_hinh | `phong` |
| 7 | ky_nang | `thuy_song_cham:1` (thẻ phòng 1 seed 5: Chí Mạng / Sóng Chậm / Bắn Chéo) |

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

## hoa_rong.txt — `--seed=5 --long-khi=100 --phong=10` (KHÔNG bất tử; Q, M1 lượt 1)

Hóa Rồng trọn vòng ở phòng Thuồng Luồng: bất tử khi hóa, tự lao, gây sát thương, **3,0 s** (lượt 3; trước 2,0 s), Long Khí về 0. Đứng tự đánh 8 s trước (ở 1,2 s / 3 s
rồng dừng ở bờ hồ y = 293 và trúng **0** — báo cáo mục Hóa Rồng).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 9 | loai_phong | `phu` |
| 10 | long_khi | `100` |
| 11 | so_quai | `1` |
| 12 | trum_mau | `1145/1200` (lượt 2: 1139; lượt 1: 1147) |
| 13 | mau | `84/100` (đứng yên 8 s ăn đạn; 20 s đầu chỉ đòn A, B 21:55; lượt 2: 64; lượt 1: 30) |
| 14 | vi_tri | `136,392` |
| 19, 23 | trang_thai | `dragon` |
| 20 | long_khi | `0` |
| 21, 24, 31 | mau | `84/100` (bất tử trong lúc hóa + 1,0 s sau) |
| 25 | vi_tri | `123,217` (tự lao về trùm, trên hồ cạnh đầu B; lượt 2: `129,329`; lượt 1: `85,293`) |
| 28 | trang_thai | không `dragon` (`windup`; 3,15 s) |
| 29 | trum_mau | `1055/1200` (−90 trong lúc hóa; lượt 2: −98; lượt 1: −63) |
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
| 22, 35 | than_khi | `tk_vay_rong` |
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

## vo_dau.txt — `--seed=5 --phong=3` (KHÔNG bất tử; Q, M1 lượt 1, viết lại lượt 2)

Sơ đồ `c1_03` (vò dầu (11,6) tâm (184,104), (3,13) tâm (56,216) và từ lượt 3 (11,18) của G — toạ độ trong phòng như `vi_tri`). Người chơi đứng ở (45,328), cách vò
(3,13) ≈ 113 px, tự đánh; vò ăn 1 đòn, đòn 2 → cháy → nổ hạ quái, **không** trúng người chơi. Kiểm trực tiếp bằng `kiem vo_dau` / `kiem vat_the` (A).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 11 | so_do | `c1_03` |
| 12 | vo_dau | `11,6:2 3,13:2 11,18:2` |
| 13 | so_quai | `4` (G 22:50: `tom_binh 3` + `oc_muon_hon 1`; lượt 2: 5) |
| 18 | vi_tri | `45,328` |
| 22 | vo_dau | `11,6:1 3,13:1 11,18:2` |
| 24 | vo_dau | `11,6:1 3,13:chay 11,18:2` |
| 25 | vat_the | `vo:3 vo_dau:2 chay:1` |
| 27 | so_quai | `3` (trước nổ) |
| 28, 34 | mau | `60/100` (đạn Tôm Binh trước nổ; nổ không trúng người chơi) |
| 32 | vo_dau | `11,6:1 11,18:2` (vò (3,13) đã nổ) |
| 33 | so_quai | `2` (nổ hạ 1) |

Ảnh: `vo_dau_chay.png` (vòng đỏ quanh vò trái), `vo_dau_sau_no.png`.

## vo_dau_phia_minh.txt — `--seed=5 --phong=3` (KHÔNG bất tử; Q, M1 lượt 2)

Mặt "phía mình" của bẫy hai phía: người chơi đứng (56,239), cách tâm vò (3,13) 23 px (trong 28 + hb 4), vò bị bắn vỡ → nổ trúng người chơi.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 13 | so_do | `c1_03` |
| 23 | vi_tri | `55,240` |
| 27 | mau | `100/100` |
| 29 | vo_dau | `11,6:2 3,13:1 11,18:2` (4,3 s sau khi tới chỗ; lượt 2: 2,5 s) |
| 30, 33 | mau | `84/100` (2 viên Tôm Binh −8, chưa nổ) |
| 32 | vo_dau | `11,6:2 3,13:chay 11,18:2` |
| 36 | vo_dau | `11,6:2 11,18:2` (đã nổ) |
| 37 | mau | `70/100` (nổ trúng người chơi −14) |
| 38 | vi_tri | `56,239` |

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
| 33 | vi_tri | `153,303` (thả cần → tự lao về trùm, mép dưới phải hồ) |
| 38 | trang_thai | `attacking` (3,2 s, hết rồng) |
| 39 | vi_tri | `104,392` (chỗ đáp: cách ô `~` gần nhất (hàng 20) 56 px ≥ 48; cách đầu rồng lúc hết ≈ 100 px) |
| 44 | trum_mau | `1124/1200` (−76) |

Ảnh (Pixel 3): `hoa_rong_lai.png` (rồng to bên trái, đi theo cần), `hoa_rong_dap.png` (chỗ đáp + sóng kết thúc).

## chon_the_doi.txt — `--seed=5 --bat-tu` (Q, M1 lượt 1)

Đổi thẻ miễn phí rồi `chon 3`. Lượt 2 bỏ `cho 2.0` (F sửa: `nut Đổi thẻ` chờ World nhận, không nhận thì `LỖI kịch bản`).

| Dòng | Mục | Mong đợi |
|---|---|---|
| 5, 10 | man_hinh | `chon_the` |
| 14 | man_hinh | `phong` |
| 15 | ky_nang | `hoa_chim_lac:1` (sau đổi: Lửa Thiêu / Thủy Độn / Chim Lạc Lửa). `kim_ban_cheo:1` = Đổi thẻ không ăn |
| 24 | phong | `2` |

Ảnh: `chon_the_truoc_doi.png` (Chí Mạng / Sóng Chậm / Bắn Chéo, "còn 1 lượt miễn phí"), `chon_the_sau_doi.png` (3 thẻ mới, nút Đổi thẻ ẩn:
hết lượt miễn phí, hồ sơ kiểm thử 0 ngọc, quảng cáo Stub).

## chon_the_som.txt — `--seed=5 --bat-tu` (Q, M1 lượt 2)

Bấm Đổi thẻ ngay khi màn chọn thẻ hiện (thẻ còn lật), `chon 3` ngay khi 3 thẻ mới còn lật. Không được có dòng `LỖI kịch bản`.

| Dòng | Mục | Mong đợi |
|---|---|---|
| 8, 10 | man_hinh | `chon_the` |
| 13 | man_hinh | `phong` |
| 14 | ky_nang | `hoa_chim_lac:1` (Đổi thẻ đã ăn; `kim_ban_cheo:1` = không ăn) |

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

## Ghi chú viết kịch bản

- Tọa độ px logic màn 270 × 480; phòng lệch (7, 40), ô 16 px. Chạm điều khiển phải ở y ≥ 40 (dải HUD bị bỏ).
- `keo DX DY GIAY` giữ ngón ở cuối đoạn kéo → nhân vật đi tiếp tới khi `nha`. Kéo ≥ 17 px (0,6R) là tốc tối đa 72 px/s.
- Va tường đẩy ra theo pháp tuyến từ điểm gần nhất (A sửa sau lượt kiểm 1): lệch vào góc đá thì **trượt qua góc** (chậm lại một chút khi
  vòng góc); chỉ đi thẳng vào mặt đá (tâm nằm trong bề ngang đá) mới bị chặn. Xem `goc_da.txt`.
- `cho_the` / `cho_phong` hết giờ 120 s mô phỏng thì báo lỗi; `cho` lúc đang chọn thẻ / tạm dừng trôi theo thời gian thật × `--toc`.
