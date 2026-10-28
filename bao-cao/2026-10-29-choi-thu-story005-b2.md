# Chơi thử story 005 (chương 2 "Long Biên (đêm)") lượt 2 — người chơi B (29/10/2026)

Người chơi: agent chơi thử độc lập "nguoi-b" (vai người chơi Archero-like / roguelite di động lâu năm, khó tính). Tôi không viết mã game.
Tiêu chí: story 005 tiêu chí 7 (`production/epics/lac-long-quan-tru-yeu/story-005-chuong-2.md`), phiếu `docs/07 §9.7`.
Lượt 1 của tôi: `bao-cao/2026-10-29-choi-thu-story005-b.md` (7 / 7 / 6). Bản lượt này: HEAD `76914e6` (sửa theo lượt 1).
Không sửa mã hay dữ liệu game. File mới: báo cáo này và `bao-cao/anh-2026-10-29-choi-thu-story005-b2/` (12 ảnh JPG 540 px + `.gdignore`).

## 0. Lượt này chạy thế nào (đọc trước)

- **Máy: Pixel 3 thật qua USB** (Android 12, 1080 × 2160, serial 89NX0C3U2). Nhiệt lúc nhận máy cpu 46,4 °C, `throttle=3` (máy nóng sau lượt của A).
  **Không mở cửa sổ Godot nào trên Mac.** Trên Mac chỉ chạy Godot `--headless` với kịch bản `kiem so_do` để tìm seed ra đúng sơ đồ (không có hình).
- APK trên máy: A build lúc 02:58, sau commit `76914e6` (02:57) → tôi không build lại, chỉ `chay`.
- Giữ máy `giu nguoi-b 60` (chờ A trả, nhận ~03:28), gia hạn `giu nguoi-b 45` lúc ~03:50, trả `tha nguoi-b` lúc ~04:02. Chỉ đụng gói `com.example.laclongquan`.
  Xóa file quay của tôi trên `/sdcard` (một file quay hỏng `llq_quay_71117.mp4` tôi kéo về rồi xóa); các file `llq_quay_*` còn lại không phải của tôi, để nguyên.
- Cách chơi: kéo thật qua `vuot` (adb) theo nhịp né 6 hướng, đứng yên để tự đánh; quay `screenrecord`, cắt khung bằng ffmpeg.
- **Giới hạn:** adb trễ ~0,4 s mỗi lệnh và tôi không nhìn màn lúc kéo — vẫn chơi "mù". Rung, trễ chạm, nhạc: NOT ASSESSED.
  Một lần quay hỏng (Hồ Tinh tay, 100 s đầu) — chỉ có ảnh chụp cuối và màn THUA.

| # | Cờ (đều có `--chuong=2 --ngon-ngu=vi`) | Làm gì | Kết quả chính |
|---|---|---|---|
| 1 | `--phong=10 --het-sau=0 --the-tu-dong=trung_binh --ho-so=vong1_day --vu-khi=riu_xeo --seed=8` | chơi tay Cáo Ba Đuôi, quay 85 s | Chết 0:30 — **"Cáo Ba Đuôi (chạm thân)"** + mẹo đúng đòn (ảnh 01, 02) |
| 2 | như 1 + `--tu-dong=gioi --the-tu-dong=gioi` | bot giỏi, có và không có `--het-sau=0` | Hạ trùm 1:31, triện "TRỪ YÊU", màn **"Hết bản thử — Cáo Ba Đuôi đã bị trừ"** (ảnh 03) |
| 3 | kịch bản `trum_ho_tinh.txt` (cờ trong `docs/TESTING.md`) | Hồ Tinh tới pha 3, quay 175 s | `trum_pha = 3`, `ho_tinh = duoi:3 … nuoc:2`; ảnh pha 2 + pha 3 (ảnh 04–06) |
| 4 | `--phong=20 --seed=5 --bat-tu --ky-nang=<12 thẻ của trum_ho_tinh>` | đứng tự đánh, quay 150 s từ giây 95 | Pha 3 từ 1:55 tới khi hạ trùm 2:32: nước dâng 3 cột, **bão lửa F xoắn 2 nhánh** (ảnh 07), màn THẮNG |
| 5 | `--phong=20 --seed=5 --het-sau=0 --the-tu-dong=trung_binh --ho-so=vong1_day --vu-khi=riu_xeo` | chơi tay Hồ Tinh (không bất tử) | Sống qua pha 1 → pha 2 (64/184 máu ở 1:40), chết 2:09 — **"Hồ Tinh (mưa lửa)"** + mẹo đúng (ảnh 08) |
| 6 | `--phong=4 --seed=1 --the-tu-dong=trung_binh --ho-so=vong1_day --vu-khi=riu_xeo` (sơ đồ c2_06, bẫy kẹp) | chơi tay, quay 45 s | Sạch phòng 120 → 58 máu. **Yêu Binh: khiên quay về phía tôi, vạch giáo đỏ trước cú đâm** (ảnh 09) |
| 7 | kịch bản `cong_lang.txt --seed=10 --phong=4 --bat-tu` | cống làng | `cong:vo nuoc:dang`, đứng ruộng ngập `toc_danh:1.20`, quái chậm (ảnh 10) |
| 8 | `--phong=19 --seed=1 …` bot `trung_binh` bất tử / chơi tay (Lao Đồng) / đứng yên bất tử | Bãi Lau (c2_09) | Đèn dầu vỡ → **lau cháy lan theo ô** (ảnh 11); chơi tay sạch phòng 160 → 67 máu. Bầy cáo + biểu tượng hiệu ứng che người (ảnh 12) |
| 9 | `--phong=10 --seed=8 --bat-tu --do-kho=ac_mong …` | Cáo Ba Đuôi Ác Mộng, quay 35 s | Sàn chàm đậm, lửa cáo hồng và vạch vồ vẫn nổi |
| – | `--phong=4 --seed=2/4`, `--phong=7 --seed=7` bất tử | tìm Yêu Binh | Không gặp Yêu Binh (phòng ít quái) — bỏ, gặp ở lượt 6 |

`log`: 0 dòng `SCRIPT ERROR` / crash / ANR trong phần tôi đọc; các dòng `KIỂM` của hai kịch bản đúng giá trị mong đợi.

## 1. Lượt 1 → lượt 2 (từng lỗi của lượt 1)

| # lượt 1 | Lỗi lượt 1 | Lượt 2 trên Pixel 3 | Kết luận |
|---|---|---|---|
| 1 | Lửa cáo nhỏ, cùng tông vàng cam với rìu / lao, giết tôi 3/3 lần ở trùm | Lửa cáo giờ là **quả lõi hồng ~10 px, vành lửa cáo cam + đuôi**; đứng cạnh rìu vàng vẫn tách ngay, ở 50% vẫn thấy (ảnh 01, 07). Ác Mộng cũng nổi. Lượt này không lần chết nào do lửa cáo | **Đã sửa** |
| 2 | Màn THUA hiện id thô `(lua_cao)` + mẹo chung sai | "Bị hạ bởi: Cáo Ba Đuôi (chạm thân)" + "Đừng đứng sát Cáo Ba Đuôi — giữ xa, chờ nó vồ hụt vào tường rồi đánh." (ảnh 02); "Hồ Tinh (mưa lửa)" + "Sáu vòng đỏ rơi quanh bạn sau 0,8 s — chạy ra khỏi mọi vòng ngay khi thấy, đừng đứng yên." (ảnh 08) | **Đã sửa** |
| 3 | Mẹo mở đầu trùm phụ là câu Thuồng Luồng ("trồi lên") | Cáo Ba Đuôi: "Bản thật có lửa ở 3 chóp đuôi — đánh bản giả là nổ lửa" (ảnh 01). Hồ Tinh: "Lửa cáo đuổi theo nhưng quay chậm — chạy vòng, dụ nó đâm cột" | **Đã sửa** |
| 4 | "QUA PHÒNG 10" chương 2 ghi Thuồng Luồng | "Hết bản thử — Cáo Ba Đuôi đã bị trừ" (ảnh 03) | **Đã sửa** |
| 5 | Vạch vồ quá ngắn khi trùm ở sát | Vạch vồ đi hết đường lao, dấu "!" đỏ trên thân cáo; ở khoảng cách ~40 px (ảnh 01, và Ác Mộng) vạch vẫn dài qua người tôi tới tường | **Đã sửa** |
| 6 | Ma Trơi nhạt nhất trên sàn chàm | Ma Trơi có quầng ngọc + viền cam, ở phòng 19 đông quái vẫn đếm được từng con (ảnh 11) | **Đã sửa** |
| NA | Hồ Tinh pha 3 (nước dâng + bão lửa F) | Xem §2.2: nước dâng vẽ ra, có báo trước (nhạt), F đọc được | **Đã chấm** (bằng kịch bản + bất tử; chưa chết tay ở pha 3) |
| NA | Yêu Binh hướng khiên + vạch giáo 0,5 s | Xem §2.3: khiên tròn trắng mắt đỏ quay về phía tôi; vạch giáo đỏ nét đứt trước cú đâm | **Đã chấm** (vạch nằm dưới thân người chơi khi sát — lỗi 3 bên dưới) |
| NA | Cống / kẹp / lau cháy | Xem §2.4 | **Đã chấm** |

## 2. Nhận xét theo trọng tâm

### 2.1 Cáo Ba Đuôi (phòng 10) — **giờ công bằng**
- Mở trận: dải tên "CÁO BA ĐUÔI", rồi mẹo đúng trùm. Phân thân vẫn đọc như lượt 1 (lửa ở chóp đuôi bản thật).
- Lửa cáo hồng giữa bầy rìu vàng: không còn nhầm. Vạch vồ đỏ dài + "!" trên lưng cáo: thấy trước khi nó lao, kể cả khi nó nằm sát người.
- Tôi chết 0:30 vì **chạm thân** — tôi kéo mù vào sát cáo. Màn THUA nói đúng đòn và đúng cách tránh ("giữ xa, chờ nó vồ hụt vào tường"). Đây là lỗi của tôi.
- Bot `gioi` hạ trùm 1:31 không mất máu; Hóa Rồng "quật Cáo Ba Đuôi giữa sóng" và triện "TRỪ YÊU" vẫn là cao trào tốt.

### 2.2 Hồ Tinh (phòng 20) — **pha 3 đã thấy: nước dâng đọc được, bão lửa F đẹp**
- Pha 2 (ảnh 04): như lượt 1 — bản thật có lửa sau lưng; kịch bản xác nhận đi về bản thật → hiện hình, `trum_gia = 0`. Chơi tay tôi cũng tìm được bản thật (đứng cạnh nó ở 1:40, ảnh chụp cuối).
- **Vào pha 3**: dải "Hồ Tinh nổi giận!" rồi "Long Quân dâng nước phá hang!". Cột nước mép trái/phải hiện **mờ trước** (ảnh 05) rồi ngập xanh nhạt
  có gợn sóng (ảnh 06); 7 s sau thêm cột. Nước nông xanh xám trên sàn chàm: rõ, không lẫn với đạn. Hồ Tinh pha 3 đổi hình (lông tối, 3 đuôi).
  **Trừ:** khung báo trước 0,5 s rất nhạt (dải xám mỏng sát tường) — khó thấy nếu đang nhìn trùm. Không nguy hiểm (nước không gây sát thương), nên chỉ là nhỏ (lỗi 4).
- **Bão lửa F** (ảnh 07): 2 nhánh hạt hồng xoắn ra từ thân, nhìn ra ngay là "xoắn ốc, chạy theo chiều quay". Đọc được ở 540 px và 50%.
  Tâm xoáy nằm dưới thân trùm + số sát thương, nên 0,3 s đầu khó thấy nhánh nào đi về phía mình — chấp nhận được vì đạn chậm (90 px/s).
- Chơi tay (không bất tử) tôi chết 2:09 ở pha 2 vì **mưa lửa** (6 vòng đỏ 0,8 s). Vòng đỏ có trên video lượt 1 và lượt này đều thấy rõ; tôi chết vì kéo mù.
  Màn THUA nói đúng đòn và cách né (ảnh 08). Còn có dòng "Thư Tịch mới: Cáo Lửa" — thưởng nhỏ dễ chịu khi thua.

### 2.3 Yêu Binh — **khiên đọc được, vạch giáo có nhưng bị che khi sát**
- Thân giáp đen, **khiên tròn trắng có mắt đỏ** — nổi trên sàn chàm. Khiên luôn quay về phía tôi (ảnh 09 trái phần khiên), nên "vòng ra sau
  mà đánh" là lối chơi nhìn ra được. Lúc đâm khiên hạ xuống (đặt ngang đất) — cửa sổ đánh trả thấy được.
- **Vạch giáo**: dải đỏ nét đứt ngang từ mũi giáo, rồi đâm (−13). Vì Yêu Binh đâm khi cách ~40 px, nửa vạch nằm **dưới thân người chơi**
  (người chơi vẽ đè lên vạch); tôi thấy vạch ở mép phải người, không thấy phần dưới chân (ảnh 09). Vẫn đọc được nếu nhìn kỹ, nhưng không "thấy ngay" — lỗi 3.

### 2.4 Cơ chế phòng
- **Cống làng** (ảnh 10): cống vỡ → ruộng ngập xanh nhạt, viền sáng; đứng trong nước người có viền vàng (+20% tốc đánh, `toc_danh:1.20`). Rõ.
- **Bẫy kẹp** (c2_06): vòng răng trắng, viền vàng, ~16 px logic. Thấy được ở cỡ thật; ở ảnh 50% chỉ còn chấm nâu nhỏ giữa các rổ / sọt. Tôi không giẫm vào lần nào
  nên chưa chấm được "kẹp có báo không". Lỗi 5 (nhỏ).
- **Lau cháy** (ảnh 11): đèn dầu vỡ nổ, lửa lan theo ô vuông cam có ngọn lửa, đi theo đường chéo bụi lau, để lại đất cháy đen. Đọc rất rõ, vui — bot né được.

### 2.5 Phòng 19 (Bãi Lau, Tinh Anh + bầy Cáo Lửa) — **chỗ khó đọc nhất của chương bây giờ**
- 5–6 Cáo Lửa + Ma Trơi + Yêu Binh dồn vào người chơi. Mỗi quái trúng Hỏa / Thủy / Mộc có **một hàng 2–4 biểu tượng tròn** (lửa, giọt nước, xoáy)
  trên đầu, cộng số sát thương 3 / 6 / 8 chồng nhau. Khi bầy dồn lại, các hàng này tạo thành **một mảng trắng** phủ lên quái, vạch giáo, vạch lao của
  Cáo Lửa và cả người chơi (ảnh 12). Khi đứng yên (bất tử) người chơi gần như chìm trong bầy.
- Tôi vẫn sống (160 → 67) và biết mình mất máu vì chạm / lao cáo, nhưng ở cảnh này **không thấy được vạch báo trước của từng con** — lỗi 1.

### 2.6 Nhịp và độ khó với `vong1_day`
- Phòng 4 (chơi tay mù): mất gần nửa máu (120 → 58) — áp lực vừa. Phòng 19: 160 → 67. Hồ Tinh: tay qua được pha 1, chết pha 2 ở 2:09.
  Với người chơi giỏi nhìn màn (tôi kéo mù), cảm giác "khó nhưng công bằng" đúng. Bot `gioi` thắng Cáo Ba Đuôi không mất máu — đúng kỳ vọng mức giỏi.

## 3. Chấm điểm (07 §9.7)

| Mục | Lượt 1 | Lượt 2 | Vì sao |
|---|---|---|---|
| **Đã tay** | 7 | **7** | Số sát thương, "Né!", chớp trắng, Hóa Rồng "cuộn sóng", triện "TRỪ YÊU", "Hồ Tinh nổi giận!", nước dâng — đều khớp nhịp. Chưa 8: rìu bay để lại khoảng "đứng không"; rung / tiếng: không cảm được qua adb. |
| **Đọc được** | 7 | **7** | Lỗi lửa cáo / vạch vồ / Ma Trơi đã hết; pha 3, F, Yêu Binh, cống, lau cháy, Ác Mộng đọc được. Chưa 8: phòng 19 hàng biểu tượng hiệu ứng che vạch báo trước khi bầy dồn (lỗi 1); vạch giáo nằm dưới người (lỗi 3). |
| **Công bằng khi chết** | 6 | **7** | 2 lần chết tay (Cáo Ba Đuôi chạm thân, Hồ Tinh mưa lửa): mỗi lần màn THUA nói **đúng đòn bằng tiếng Việt và cách né cụ thể**; cả hai đòn đều có báo trước tôi thấy lại trên video. Chưa 8–10 vì phòng 19 mất máu trong mảng biểu tượng mà không chỉ ra được con nào. |

**Kết luận phiếu (người B, lượt 2): ĐẠT** — 7 / 7 / 7, **0 lỗi chặn**.

## 4. Lỗi còn lại

| # | Mức | Lỗi | Bằng chứng | Đề xuất sửa |
|---|---|---|---|---|
| 1 | thường | Hàng biểu tượng hiệu ứng (lửa / giọt nước / xoáy, 2–4 cái mỗi quái) + số sát thương nhỏ chồng nhau tạo mảng trắng phủ quái, vạch báo trước và người chơi khi bầy dồn (phòng 19, Tinh Anh + bầy Cáo Lửa) | ảnh 12; video phòng 19 giây 26–28 | Mỗi quái tối đa **1 biểu tượng** (hiệu ứng mạnh nhất, nhỏ 6 px) hoặc chỉ tô màu viền; ẩn biểu tượng của quái trong bán kính ~24 px quanh người chơi; gộp số sát thương nhỏ (< 10) cùng một quái trong 0,3 s; **vẽ lớp vạch báo trước trên lớp biểu tượng / số**. |
| 2 | nhỏ | Bão lửa F: tâm xoáy nằm dưới thân Hồ Tinh + số sát thương, 0,3 s đầu không thấy nhánh nào đi về phía mình | ảnh 07 | Vòng tụ lửa `ban_kinh_tu` vẽ trên thân trùm (như mũi tên vồ), hoặc tắt số sát thương lên trùm trong 0,8 s tụ lửa. |
| 3 | nhỏ | Vạch giáo Yêu Binh dài hb + 32 px; đâm khi cách ~40 px nên nửa vạch nằm dưới sprite người chơi | ảnh 09 | Vẽ vạch giáo ở lớp trên nhân vật (như vạch vồ trùm), hoặc thêm dấu "!" trên đầu Yêu Binh lúc giơ giáo. |
| 4 | nhỏ | Báo trước nước dâng pha 3 (0,5 s) là dải xám rất nhạt sát tường | ảnh 05 | Viền sáng / gợn trắng nhấp nháy ở cột sắp ngập; không cần mạnh vì nước không gây sát thương. |
| 5 | nhỏ | Bẫy kẹp ~16 px, ở 50% chỉ là chấm nâu giữa rổ / sọt; chưa thấy lúc sập | khung video c2_06 | Tăng lên ~20 px hoặc vòng răng trắng dày hơn; khi người chơi cách ≤ 32 px thì răng nhấp nháy. |

Không lỗi chặn. Không crash, kẹt, ANR, hay chết không rõ nguyên nhân.

## 5. Tiêu chí 7 của story 005 (phần nhìn được)

| Tiêu chí | Trên Pixel 3 lượt này |
|---|---|
| "đã tay", "đọc được", "công bằng" ≥ 7 | B: 7 / 7 / 7 → **đạt**. Cần phiếu A lượt 2. |
| 0 lỗi chặn | Đạt (0 chặn, 1 thường, 4 nhỏ). |
| Hồ Tinh pha 2: bản thật tìm được | Đạt (ảnh 04, kịch bản `trum_ho_tinh` + chơi tay). |
| Hồ Tinh pha 3: nước dâng / bão lửa F | Đạt về đọc được (ảnh 05–07). Chưa chơi tay tới pha 3 không bất tử. |
| Yêu Binh khiên / giáo | Đạt về đọc được, trừ lỗi 3 (ảnh 09). |
| Cống / kẹp / lau cháy | Cống, lau cháy: đạt (ảnh 10, 11). Kẹp: thấy được ở cỡ thật, chưa thấy lúc sập (lỗi 5). |
| Ác Mộng đọc được | Đạt (Cáo Ba Đuôi Ác Mộng, lượt 9). |

## 6. Ảnh (Pixel 3, 540 px rộng, chỉ phần game)

`bao-cao/anh-2026-10-29-choi-thu-story005-b2/`:
01 Cáo Ba Đuôi: mẹo đúng trùm, lửa cáo lõi hồng, vạch vồ + "!" · 02 THUA "Cáo Ba Đuôi (chạm thân)" + mẹo riêng ·
03 "QUA PHÒNG 10 — Hết bản thử — Cáo Ba Đuôi đã bị trừ" · 04 Hồ Tinh pha 2 ba bóng người · 05 pha 3: "Hồ Tinh nổi giận!" + báo trước nước (mờ) ·
06 pha 3 nước dâng hai mép · 07 pha 3 bão lửa F xoắn 2 nhánh · 08 THUA "Hồ Tinh (mưa lửa)" + mẹo riêng ·
09 Yêu Binh: khiên quay về người chơi, vạch giáo đỏ (cắt cận, 1:1) · 10 cống làng: ruộng ngập · 11 phòng 19 lau cháy lan · 12 phòng 19 bầy cáo + hàng biểu tượng hiệu ứng che người.

## 7. Tái hiện

- Cáo Ba Đuôi tay: `pixel3.sh chay --chuong=2 --phong=10 --het-sau=0 --the-tu-dong=trung_binh --ho-so=res://tests/ho_so/vong1_day.json --vu-khi=riu_xeo --seed=8 --ngon-ngu=vi`,
  kéo `vuot 135 420 → (±50…60, ±60)` 600–700 ms, nghỉ 0,5 s. Màn "QUA PHÒNG 10": thêm `--tu-dong=gioi --the-tu-dong=gioi`, bỏ `--het-sau=0`.
- Hồ Tinh pha 3: `chay --kich-ban=res://tests/kich_ban/trum_ho_tinh.txt` + cờ trong `docs/TESTING.md`; hoặc cùng cờ không kịch bản, đứng yên ~2 phút (F ở ~1:58–2:00).
- Hồ Tinh tay: `chay --chuong=2 --phong=20 --seed=5 --het-sau=0 --the-tu-dong=trung_binh --ho-so=res://tests/ho_so/vong1_day.json --vu-khi=riu_xeo`.
- Yêu Binh + bẫy kẹp: `chay --chuong=2 --phong=4 --seed=1 --het-sau=0 --the-tu-dong=trung_binh --ho-so=res://tests/ho_so/vong1_day.json --vu-khi=riu_xeo` (sơ đồ c2_06, Yêu Binh ~giây 12–16).
- Phòng 19 lau cháy: `chay --chuong=2 --phong=19 --seed=1 --het-sau=0 --the-tu-dong=trung_binh --tu-dong=trung_binh --bat-tu --ho-so=…/vong1_day.json` (sơ đồ c2_09; seed 1–8 đều ra c2_09).
- Seed → sơ đồ (headless trên Mac, không hình): kịch bản tạm `cho 0.2 / kiem so_do / thoat` với `--chuong=2 --phong=N --seed=S --bat-tu`.
- Video, khung cắt và kịch bản tạm ở scratchpad của phiên (không vào repo).
