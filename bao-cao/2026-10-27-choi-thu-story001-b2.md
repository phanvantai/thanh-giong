# Chơi thử story 001 — người chơi B, lượt 2 (27/10/2026)

Người chơi: agent chơi thử độc lập "playtest-b2" (không viết code, không sửa file nào ngoài báo cáo này và thư mục ảnh). Vai giống lượt 1:
người chơi roguelite / bullet hell lâu năm, khó tính. Lượt 1: `bao-cao/2026-10-27-choi-thu-story001-b.md` (6 / 7 / 6).
Máy: Pixel 3 thật qua USB, APK có sẵn (build 17:12, không build lại), chỉ dùng `chay` / `quay` / `doi` / `lay_anh` / `log`.
Giữ máy `giu playtest-b2` (chờ ~10 phút vì `playtest-a2` đang giữ), đã `tha`. Không có dòng `SCRIPT ERROR` / `ERROR:` trong log.
Ảnh: `bao-cao/anh-2026-10-27-choi-thu-story001-b2/` (6 ảnh, đều là ảnh ghép).

## 1. Đã chơi những gì

Kịch bản chạm của tôi (giống lượt 1, thêm mốc): đứng ở ô P W giây, `cham_dup 135 300`, không chạm cần (rồng tự lao), rồi chụp + `kiem mau`
ở 0 / 0,3 / 0,7 / 1,3 / 1,6 / 2,1 / 3,1 s sau khi hết rồng. `cho` trong kịch bản tính theo **thời gian mô phỏng**, nên mốc giờ lần này
chính xác (lượt 1 tôi đọc giờ từ ảnh màn hình, lệch vài khung). Đồng thời quay video 20–22 s mỗi lượt.

| Lượt | Cờ | Chỗ đáp (px phòng → ô) | Máu sau đáp (0 → 3,1 s) | Trùm |
|---|---|---|---|---|
| Trùm 1 | `--seed=3 --phong=10 --long-khi=100`, W = 3 | (168, 376) → ô (10, 23) | 100 tới 2,1 s; **92 lúc 3,1 s** | 1186 → 1042 |
| Trùm 2 | `--seed=7`, W = 7 | (200, 392) → ô (12, 24) | 100 suốt | 1159 → 1002 |
| Trùm 3 | `--seed=11`, W = 11 | (88, 376) → ô (5, 23) | 100 suốt | 1081 → 949 |
| Phòng 7 (5 quái) | `--seed=4 --phong=7 --long-khi=100`, W = 3 | (56, 200) → ô (3, 12) | 100 tới 1,3 s; **93 lúc 1,6 s**; 77 lúc 3,1 s | — |
| Bot trùm | `--seed=21 --phong=10 --long-khi=100 --tu-dong=gioi` (không bất tử), quay 90 s | — | 100 → 92 sớm, rồi 92 tới hết | chưa chết sau ~85 s |

Không lượt nào dùng `--bat-tu`. Không lượt nào chết. Đáng chú ý: lần này đứng ở ô P 7 s và 11 s trước khi hóa **không mất máu**
(lượt 1 mất 8 và 24): vạch đỏ báo trước làm đòn đuôi né được, và chỗ đứng P không còn bị bắn trúng trong lúc chờ.

## 2. Bốn kiểm tra

### Kiểm tra 1 — Sau Hóa Rồng: đáp xa đầu trùm và quái, không góc / hốc, nhấp nháy bất tử → **FAIL** (2/4 lần đáp vẫn là hốc theo đúng luật mới)

- **Xa đầu trùm ≥ 96 px: đạt** ở cả 3 lượt trùm. Gần nhất là seed 7: đầu trùm ở khoảng (108, 358) màn logic, người ở (207, 432) → ~120 px
  (ước từ ảnh). Ảnh `tru_3luot.jpg`, ô thứ 3 mỗi hàng.
- **Xa quái ≥ 40 px: đạt** ở phòng 7 (quái gần nhất ~50–60 px lúc đáp). Ảnh `phong7.jpg` ô 3.
- **Nhấp nháy: đạt.** Long Quân mờ ở 0 s (seed 7), 0,7 s (seed 11, phòng 7). Ảnh `zoom_dap.jpg`, `phong7_zoom.jpg` ô 1.
- **Góc / hốc: không đạt ở 2/4 lần.** Tôi dò theo đúng luật đã mô tả (dò thẳng 4 hướng, gặp tường hoặc nước sâu trong 3 ô ở ≥ 2 hướng là góc),
  trên lưới `assets/data/phong/c1_phu.json` và `c1_07.json`:
  - Trùm seed 3, ô (10, 23): chỉ tường đáy (hàng 25) → 1 hướng. **Hợp lệ.** Bờ dưới, giữa phòng, thoáng ba phía.
  - Trùm seed 11, ô (5, 23): chỉ tường đáy → 1 hướng. **Hợp lệ.**
  - **Trùm seed 7, ô (12, 24): trên gặp `#` hàng 22 (cách 2 ô), dưới gặp tường đáy (1 ô), phải gặp tường cột 15 (3 ô) → 3 hướng = hốc.**
    Đây đúng là cái túi dưới khối đá `####` hàng 20–22 bên phải, chỉ thoát được sang trái. Ảnh `zoom_dap.jpg` hàng 2: đá phía trên, vách phải,
    tường đáy sát chân.
  - **Phòng 7, ô (3, 12): trái gặp tường cột 0 (3 ô), phải gặp khối đá `####` cột 5 (2 ô) → 2 hướng = hốc.** Đây **đúng chỗ đáp của lượt 1**
    (56, 200): một hành lang hẹp giữa vách trái và khối đá. Ảnh `phong7.jpg` ô 3, `phong7_zoom.jpg`.
  - Tôi không đọc kỹ code. Chỉ thấy lựa chọn có nhiều "bậc" (ô góc là bậc 1, chỉ dùng khi hết ô bậc 0). Ở cả hai phòng còn nhiều ô sàn thoáng,
    nên hoặc luật chưa chạy trong bản này, hoặc các ô thoáng bị loại vì lý do khác (gần đầu trùm, trên đường đạn) rồi rơi về bậc góc.
    Lập trình viên cần xem.
- So với lượt 1: ở phòng trùm, hết cảnh "luôn về góc trên-trái" (3/3 lần lượt 1). Giờ đáp ở bờ dưới gần chỗ rồng kết thúc, gần trận hơn. Đó là
  tiến bộ thật. Nhưng phòng 7 không đổi gì.

**Bất tử 1,5 s — tôi đồng ý với phân tích code.** Phòng 7 lần này: máu 100 lúc **1,3 s** sau đáp, 93 lúc **1,6 s** (giờ mô phỏng, không lệch).
Trúng đòn rơi vào 1,3–1,6 s, khớp mốc 1,50 s. Ảnh `phong7_zoom.jpg`: 0,7 s mờ, có viên đạn hồng đi xuyên qua người mà không trúng; 1,3 s đủ màu
(pha sáng của nhịp nháy), viên đạn hồng trên đầu; 1,6 s mờ lại + thanh máu đỏ (nháy sau khi trúng). Lượt 1 tôi ghi "0,9–1,4 s" vì đọc giờ
từ ảnh `anh` (mỗi lần chụp tốn một khung), nên mốc đó sai. Nhận xét người chơi: đạn đã nằm trên người lúc bất tử rồi trúng đúng lúc hết bất tử
vẫn là cảm giác "đang nháy mà mất máu". Đáp vào hành lang hẹp có quái bắn làm việc này dễ xảy ra hơn.

### Kiểm tra 2 — Không có phát `boi_vong` sát mặt trong 2 s sau đáp → **PASS**

- 4 lần đáp: máu không đổi trong 2,1 s đầu ở cả 3 lượt trùm.
- Seed 3: lúc 0,7 s và 1,6 s có một vạch đỏ từ đuôi chạy thẳng xuống đúng chỗ đứng (`zoom_dap.jpg` hàng 1, ô 2–3). Vậy là trùm **có** ngắm
  vào chỗ đáp trong 2 s đầu, nhưng từ đuôi ở mép trên hồ, cách ~200 px, có vạch 0,6 s. Đó không phải phát sát mặt, và không trúng.
- Seed 3 mất 8 máu ở 2,1–3,1 s: một viên xanh chậm (~60 px/s) đã bay sẵn lúc đáp từ (131, 284), lại gần dần và tới người ở ~2,2 s
  (tọa độ đạn trong `d*.json`). Viên này nhìn thấy suốt 2 s. Người chơi thật bước một bước là né được; kịch bản tôi đứng yên. Hợp lệ.
- Ca khó (đầu trùm trồi trong 80 px quanh chỗ đáp) vẫn chưa xảy ra. Gần nhất là seed 7 (~120 px). Ở seed 3 lúc 3,1 s đầu trùm trồi sát người
  (~50 px) nhưng đã quá 2 s.

### Kiểm tra 3 — Chồng lên trùm thì Long Quân đủ màu, viền nghệ → **PASS**

Bot seed 21, giây ~71 và ~77: Long Quân đứng trên thân và ngay dưới hàm Thuồng Luồng, vẫn vẽ trên cùng, đủ màu, viền vàng nghệ rõ. Ở giây 71
còn có vạch đỏ đuôi chạy xuyên qua người mà nhân vật vẫn đọc được. Ảnh `bot_chong.jpg` ô 1 và 5.

### Kiểm tra 4 — Mỗi viên `boi_vong` có vạch báo trước đọc được → **PASS** (lấy mẫu)

Mọi phát đuôi tôi thấy (3 lượt trùm × 9 ảnh, video bot cắt mỗi 1,5 s) đều có vạch đỏ sọc trắng từ đuôi, dài tới vách hoặc ô chặn đạn. Đọc được
trên cát, trên nước xanh và cả khi chạy qua thân đen của trùm. Vạch bám theo đuôi lúc bơi. Ảnh `tru_3luot.jpg` (hàng 1 ô 1–2, 5–6; hàng 2 ô 7–9;
hàng 3 ô 2, 6–9), `bot_tong.jpg`. Hạn chế: ảnh cách nhau 0,3–1,5 s nên không chứng minh được *từng* viên đều có vạch. Video không thấy viên
nào bay ra mà thiếu vạch. Một điểm hơi rối: khi 2–3 vạch cùng chĩa vào một chỗ (seed 11, ô 7–9) thì chúng chồng lên nhau thành một dải đỏ dày,
khó đếm sẽ ra mấy viên.

### Ngoài 4 kiểm tra

- **Số sát thương to hơn:** đạt. 13 / 26 / 45 đọc ngay ở ảnh thu nhỏ 200 px. Số Hóa Rồng (45, 30) to và có khung. Ảnh `tru_3luot.jpg`,
  `phong7.jpg`.
- **Nền HD phòng trùm:** đạt. Hồ hạt đậu, vân nước, khắc gỗ; hết hồ và tường pixel cũ. Ảnh `tru_3luot.jpg`.
- **Cổng sáng + mũi tên sau khi sạch phòng:** **NOT ASSESSED**. Không lượt nào dọn xong phòng: trùm chưa chết, kịch bản phòng 7 thoát trước khi
  hết quái.

## 3. Chấm điểm (phiếu 07 §9.7)

| Mục | Lượt 1 | Lượt 2 | Vì sao đổi / không đổi |
|---|---|---|---|
| **Đã tay** | 6 | **6** | Khá hơn: số to, đáp ở bờ dưới gần trận thay vì góc xa, cú rồng ăn 45 / 30 trông "đã". Chưa lên 7: vẫn chưa thấy cao trào khi rồng kết thúc, chỉ là người hiện ra đứng tự bắn. Trận trùm vẫn dài (bot giỏi ~85 s chưa hạ). Tôi chơi bằng kịch bản và bot, chưa thấy "Né!" và chưa thử chạm tay chạy–bắn, nên không đủ bằng chứng cho mức 7 của phiếu. |
| **Đọc được** | 7 | **8** | Đòn đuôi giờ có vạch, đó là chỗ trừ điểm lớn nhất lượt 1. Nền HD tách đạn xanh / hồng rõ. Long Quân nổi trên thân trùm. Trừ: vạch chồng nhau khó đếm; nhím biển đen trang trí ở phòng 7 vẫn trông như bẫy (`phong7_zoom.jpg`). |
| **Công bằng khi chết** | 6 | **7** | Mỗi lần mất máu lần này đều chỉ ra được nguyên nhân: viên xanh chậm thấy 2 s (seed 3), đạn hồng trong hành lang hẹp lúc hết bất tử (phòng 7). Đứng ở P 7–11 s không còn mất máu "không rõ từ đâu". Chưa lên 8: vẫn đáp vào hốc ở phòng 7, và đạn nằm sẵn trên người trúng đúng lúc hết nháy, cảm giác vẫn hơi ăn gian. |

**Kết luận phiếu: CHƯA ĐẠT** ("đã tay" 6 < 7), dù "đọc được" và "công bằng" đã ≥ 7 và 0 lỗi chặn.

- **Nhịp phòng:** vào trùm có băng tên và gợi ý. Trận trùm với bot giỏi vẫn quá 85 s và đòn lặp (bơi vòng + đuôi). Nhịp chưa tốt hơn lượt 1.
  Một lần Hóa Rồng lấy ~130–160 máu trùm, có vẻ đều tay.
- **Độ khó cảm nhận:** dễ–vừa. Bot giỏi chỉ mất 8 máu trong 90 s. Phòng 7 (5 quái) vẫn khó hơn trùm: đứng yên 3 s sau đáp mất 23 máu.
  "Núp góc" ở phòng trùm không còn quá mạnh như lượt 1, vì đuôi có vạch và ngắm tới góc.

## 4. Lỗi

| # | Mức | Lỗi | Ảnh |
|---|---|---|---|
| 1 | thường | Chỗ đáp sau Hóa Rồng vẫn rơi vào hốc theo đúng luật mới ở 2/4 lần: phòng 7 ô (3, 12) (giữa vách trái và khối đá, **y hệt lượt 1**), phòng trùm seed 7 ô (12, 24) (dưới khối đá phải, tường 3 phía). Trái tiêu chí "không góc kẹt". | `phong7.jpg` ô 3, `zoom_dap.jpg` hàng 2 |
| 2 | nhỏ | Hết bất tử đúng 1,5 s (đồng ý với phân tích code) nhưng đạn đã nằm trên người lúc bất tử thì trúng ngay khi hết nháy. Người chơi thấy "đang nháy mà mất máu". Gợi ý: đạn đè lên người lúc bất tử thì xóa, hoặc kéo dài nháy cho khớp. Lỗi #1 làm việc này dễ xảy ra hơn. | `phong7_zoom.jpg` |
| 3 | nhỏ | 2–3 vạch `boi_vong` chĩa cùng một hướng chồng thành một dải đỏ dày, khó biết sẽ ra mấy viên. | `tru_3luot.jpg` hàng 3, ô 7–9 |
| 4 | nhỏ | Nhím biển đen trang trí trên cát phòng 7 vẫn trông như bẫy hoặc đạn (lỗi #5 của lượt 1, chưa đổi). | `phong7_zoom.jpg` |
| 5 | nhỏ | Trận trùm dài và lặp: bot giỏi ~85 s chưa hạ được Thuồng Luồng. | `bot_tong.jpg` |
| 6 | nhỏ | Kiểm tra 2 vẫn chưa bị thử ở ca khó (đầu trùm trong 80 px lúc đáp). Cần một kịch bản ép ca đó (lỗi #6 của lượt 1, còn mở). | — |

Lỗi của lượt 1 đã đóng: #1 phòng trùm (luôn về góc trên-trái), #3 (đáp xa, phải đi bộ về), #4 (`boi_vong` không báo trước).

## 5. Ảnh (`bao-cao/anh-2026-10-27-choi-thu-story001-b2/`)

- `tru_3luot.jpg`: 3 hàng = seed 3 / 7 / 11. Mỗi hàng 9 ô: trước khi hóa, giữa rồng (1,5 s), sau đáp 0 / 0,3 / 0,7 / 1,3 / 1,6 / 2,1 / 3,1 s.
- `zoom_dap.jpg`: phóng to chỗ đáp (3 hàng như trên; ô = 0 / 0,7 / 1,6 / 2,1 / 3,1 s).
- `phong7.jpg`: phòng 7 seed 4, 8 ô (trước, giữa rồng, 0 / 0,7 / 1,3 / 1,6 / 2,1 / 3,1 s). `phong7_zoom.jpg`: phóng to 0,7 / 1,3 / 1,6 / 2,1 s.
- `bot_tong.jpg`: bot giỏi seed 21, 90 s, mỗi ô 1,5 s (splash, 2 lần Hóa Rồng, vạch đuôi). `bot_chong.jpg`: giây ~71–77, Long Quân chồng lên trùm.
