# Chơi thử story 001 — người chơi B, lượt 4 (28/10/2026)

Người chơi: agent chơi thử độc lập "nguoi-b" (vai như lượt 1–3: người chơi roguelite / bullet hell di động lâu năm, khó tính). Tôi không viết mã game.
Lượt trước: `-b.md` (6 / 7 / 6), `-b2.md` (6 / 8 / 7), `-b3.md` (6 / 8 / 7, chỉ headless, không có hình).
Không sửa mã hay dữ liệu game. File mới duy nhất: báo cáo này và thư mục ảnh `bao-cao/anh-2026-10-28-choi-thu-story001-b4/`.

## 0. Lượt này chạy thế nào (đọc trước)

- **Máy: Pixel 3 thật qua USB** (Android 12, 1080 × 2160, serial 89NX0C3U2). Bản cài sẵn: APK lượt 4 (commit `e97ea0c`), chạy bằng
  `pixel3.sh` của worktree sạch `llq-luot4`. Không `build` / `cai` / `choi`. **Không mở cửa sổ Godot nào trên Mac.**
- Giữ máy bằng `giu nguoi-b 60` (07:27), trả máy bằng `tha nguoi-b` (07:43). Chỉ đụng gói `com.example.laclongquan`. Nhiệt lúc đầu: cpu 45 °C, `throttle=1`.
- Cách chơi: chạm / kéo thật qua `vuot` / `cham` / `cham_dup` (adb), kịch bản chạm cho các mốc cần đúng giờ, `quay` (screenrecord) để xem từng khung,
  `anh` để chụp. Mọi ảnh trong báo cáo là ảnh màn Pixel 3.
- **Giới hạn phải nói rõ:**
  - Chạm qua adb trễ ~0,4 s mỗi lệnh và tôi không nhìn màn hình lúc chơi. "Độ nhạy tay" (trễ giữa ngón và nhân vật) **không chấm được như người cầm máy**.
    Tôi chỉ thấy được trên video: cần ảo hiện đúng chỗ đặt ngón, thả tay là đánh ngay.
  - **Rung: không cảm được** (tôi không cầm máy). NOT ASSESSED.
  - Khựng 80 ms và rung màn 4 px: video screenrecord ~59 fps, nhưng xem theo khung tôi không phân biệt được chắc chắn. Coi là NOT ASSESSED.
  - Lệnh `anh` trong kịch bản làm màn đứng ~3,5 s trên Pixel 3 (giờ game không chạy), nên các lần đo quanh lúc đáp tôi dùng video, không dùng `anh`.
  - Sau khi app thoát, `quay` vẫn ghi tiếp app khác trên máy. Tôi đã xóa các video đó, không giữ khung nào ngoài game.

Các lượt đã chạy:

| # | Cờ | Làm gì | Kết quả chính |
|---|---|---|---|
| 1 | `--moi --luot-dau --seed=5` | chơi tay phòng 1 → 2, quay 75 s | Phòng 1 sạch sau ~7 s đứng yên (mất 12 máu). Phòng 2 sạch ~3 s. Bị kẹt vào tảng đá (đẩy thẳng lên không trượt) |
| 2 | `--seed=3 --phong=10 --long-khi=100 --the-tu-dong` + kịch bản có `anh` | chụp trước / giữa / sau Hóa Rồng | 8 thẻ có `tr_hoi_rong` → rồng 3,5 s. Ảnh 03, 04, 06 |
| 3 | như #2, kịch bản không `anh`, quay | đo máu trùm quanh lúc đáp | Đáp ở (232, 296). Máu trùm 965 → 928 lúc đáp, hiện số **50** của sóng. 2 s sau đáp: 100/100 |
| 4 | `--seed=7 --phong=10 --the-tu-dong --long-khi=60`, chơi tay, quay 110 s | trận Thuồng Luồng thật, không bất tử | Hóa Rồng 1 lần (~23 s). Sóng đáp **không trúng** (trùm đã lặn xa). **Chết lúc 1:17** do "lặn – trồi" |
| 5 | `ne_sat.txt --seed=5`, quay | xem "Né!" | `so_ne` 0 → 1, máu 100. Chữ "Né!" + vòng xanh hiện rõ |
| 6 | `--seed=4 --phong=7 --long-khi=100 --the-tu-dong` + kịch bản, quay | đáp ở phòng thường | Đáp ở **(136, 200)** (lượt 3: (56, 200) trong hành lang). Sóng hạ quái, số **45**. Không mất máu 1,6 s sau đáp, mất 9 lúc ~2,7 s |
| 7 | `--moi --luot-dau --seed=9 --do-kho=ac_mong` | mẹo phòng 1 | Mẹo đầu hiện 5 s rồi đổi sang "Đứng sau đá để chặn đạn" |
| 8 | `--do-kho=ac_mong --phong=10 --the-tu-dong --seed=5 --long-khi=50`, chơi tay 60 s | Thuồng Luồng Ác Mộng | Còn sống sau 60 s (120 → ~37 máu). Đạn vẫn đọc được. Long Quân vẽ trên trùm có viền nghệ (ảnh 12) |

`log` sau các lượt: 0 dòng `SCRIPT ERROR` / `E/godot` / crash / ANR.

## 1. Năm kiểm tra (theo lượt 3, nay có hình)

### KT1 — Đáp xa đầu trùm và quái, không góc / hốc, nhấp nháy → **PASS có lưu ý**

- Phòng 7 seed 4 **đã sửa**: đáp ở (136, 200), giữa phòng, không còn hành lang. 1,6 s đầu không mất máu, viên đầu trúng lúc ~2,7 s (91/100). Ảnh 11.
- Nhấp nháy bất tử sau đáp **thấy rõ** trên video: Long Quân chớp trắng / trong suốt xen kẽ ~1,5 s (lượt 4, khung 26,1–27,5 s).
- Lưu ý: seed 3 vẫn đáp ở (232, 296), dải đất hẹp giữa hồ và vách phải. Trên màn, Long Quân **đứng chồng lên đuôi trùm** (ảnh 05, 06).
  Không mất máu vì thế, nhưng nhìn như đáp lên người trùm. Đầu trùm thì xa.

### KT2 — Không có phát đuôi sát mặt trong 2 s sau đáp → **PASS**

Cả 4 lần đáp (seed 3 ×2, seed 7, phòng 7 seed 4) không mất máu trong 1,6–2 s đầu. Seed 3 đứng yên: 100/100 lúc +2 s, 80/100 lúc +6 s.

### KT3 — Long Quân luôn hiện rõ trên thân trùm → **PASS**

Ảnh 12 (Ác Mộng, đầu trùm há miệng ngay trên người): Long Quân vẽ trên hàm trùm, đủ màu, viền nghệ. Ảnh 07 (lúc chết): mặt Long Quân vẫn
nổi trên đầu trùm.

### KT4 — Mỗi viên đuôi có vạch báo → **PASS (bằng mắt)**

- Vạch son đỏ của cú đớp hiện rõ, nối từ đầu trùm tới chỗ người đứng (ảnh 03).
- "Lặn – trồi": vòng đỏ gạch chéo + dấu "!" đỏ trên đầu Long Quân, hiện ~1 s trước khi trồi (ảnh 08). Đọc được ở cỡ thật.
  Nhưng vòng nằm **dưới** hình Long Quân, và vòng cần ảo (nét đứt) vẽ đè lên nó. Ở 50% chỉ còn thấy dấu "!".
- Đạn hồng (tròn, viền trắng) và gai vàng của Thuồng Luồng đọc được trên nền cát, cả ở tờ tổng quan cỡ ~11%. Gai vàng trên cát vàng là cặp kém tương phản nhất.

### KT5 — Kết thúc rồng có thành cao trào không → **PASS một nửa**

- **Đã khác hẳn lượt 3.** Seed 3: lúc đáp có vòng nước xanh loang ra ~0,3 s, mây cuộn trắng, tia vàng, số **50** to trên trùm (ảnh 05). Máu trùm
  965 → 928. Phòng 7: số **45**, quái quanh chỗ đáp bị hạ (5 → 2 con sau 2,7 s). Lần này thấy được là "cú đáp" có sức.
- Banner "HÓA RỒNG — quật Thuồng Luồng giữa sóng" và mẹo "Long Khí đầy — chạm nhanh hai lần để Hóa Rồng" rõ.
- **Chưa ổn định ở trận trùm:** lượt 4 (seed 7, chơi tay) rồng đáp ở góc dưới trái khi trùm đã lặn lên phía trên hồ, cách ~200 px. Vòng nước nổ vào khoảng không, không có số.
  Vậy 1/2 lần đáp ở trận trùm có sóng trúng.
- **Lúc đang là rồng**, rồng và trùm chồng lên nhau thành một khối đen–xanh–cam (ảnh 04). Không biết rồng đang cắn đốt nào, chỉ thấy số nhảy.
- Khựng / rung màn: không xác nhận được trên video. Rung máy: không cảm được.

## 2. Chấm điểm (07 §9.7)

| Mục | Lượt 1 | Lượt 2 | Lượt 3 | **Lượt 4** | Vì sao |
|---|---|---|---|---|---|
| **Đã tay** | 6 | 6 | 6 | **7** | Mọi phản hồi nhìn thấy được đều có và đúng nhịp trên máy thật: chớp trắng quái khi trúng, số sát thương to, "Né!" + vòng xanh, vòng nước + mây + số khi đáp, nhấp nháy bất tử, viền đỏ khi máu thấp. Thả tay là đánh ngay. Cú Đáp Rồng giờ có sức (50 / 45). Chưa lên 8: sóng chỉ trúng trùm 1/2 lần, rồng chồng lên trùm thành một khối khó đọc, và tôi không cảm được rung / trễ chạm (adb). |
| **Đọc được** | 7 | 8 | 8 | **8** | Vạch son, vòng đỏ + "!", đạn hồng, gai vàng, chữ "Né!" đều đọc được trên Pixel 3, cả ở Ác Mộng. Trừ điểm: vòng đỏ lặn – trồi bị hình người và vòng cần ảo che, viên đạn bay ngang chữ "Né!", rồng + trùm chồng nhau. |
| **Công bằng khi chết** | 6 | 7 | 7 | **8** | Một lần chết thật (trùm thường, 1:17). Xem lại video thì thấy rõ: vòng đỏ + "!" dưới chân ~1 s, tôi đứng yên (do adb). Màn THUA ghi đúng "Bị hạ bởi: Thuồng Luồng (lặn – trồi)" và cách né ("chạy khỏi vòng, rồi né vòng đạn tỏa qua khe hở", ảnh 09). Sau mọi lần đáp: không mất máu ≥ 1,6 s. Phòng 7 hết lỗi đáp vào hành lang. |

**Kết luận phiếu (người B): ĐẠT** — 7 / 8 / 8, 0 lỗi chặn. Lưu ý: "đã tay" 7 chấm bằng mắt trên video máy thật, không cầm máy. Rung và trễ chạm là NOT ASSESSED.

- **Nhịp phòng:** phòng 1 sạch ~7–9 s kể cả đứng yên, phòng 2 ~3 s. Đầu lượt nhanh, gần như không cần làm gì. Trận Thuồng Luồng có 8 thẻ:
  mở đầu "THUỒNG LUỒNG" + mẹo "né vạch son, đánh lúc nó trồi lên" ~4 s, rồi vào đánh ngay. Một lần Hóa Rồng mỗi ~60 s. Vừa.
- **Độ khó cảm nhận:** phòng 1–2 quá dễ. Thuồng Luồng thường có thẻ: đứng yên mất 20 máu trong 6 s sau đáp, chơi mù qua adb thì chết lúc 1:17. Người
  chơi thật chạy khỏi vòng đỏ là sống, nên vừa. Ác Mộng: chơi mù 60 s còn 37/120. Áp lực có, chưa thấy bất công.

## 3. Lỗi

| # | Mức | Lỗi | Bằng chứng | Đề xuất sửa |
|---|---|---|---|---|
| 1 | thường | Cú Đáp Rồng ở trận trùm chỉ trúng khi trùm còn ở gần: seed 3 trúng (số 50), seed 7 chơi tay thì đáp góc dưới trái, trùm cách ~200 px, sóng không trúng gì. | video lượt 4, 26,0–27,5 s | Khi Hóa Rồng hết giờ mà đang ở phòng trùm, cho rồng **lao một cú cuối về đốt / đầu trùm gần nhất** rồi mới chọn chỗ đáp trong vòng 120 px quanh điểm đó (vẫn giữ ≥ 96 px tới đầu). Hoặc: sóng luôn gây sát thương lên đốt trùm gần nhất trong 160 px. |
| 2 | thường | Lúc Hóa Rồng, rồng vẽ chồng lên trùm thành một khối (ảnh 04). Không đọc được rồng đang cắn đâu, số nhảy đè lên nhau. | ảnh 04, A.jpg | Làm tối / giảm bão hòa trùm 30% khi rồng chồng lên, hoặc vẽ rồng lượn quanh thân thay vì xuyên qua. Gộp số sát thương của rồng thành một số cộng dồn mỗi 0,5 s. |
| 3 | nhỏ | Seed 3 đáp ở (232, 296), hình Long Quân chồng lên đuôi trùm (ảnh 05–06). Không mất máu, nhưng nhìn như đáp lên trùm. | ảnh 05, 06 | Thêm điều kiện chỗ đáp cách mọi đốt ≥ 48 px **tính cả hình** (bán kính sprite), hoặc đẩy đốt đuôi ra như đẩy quái thường. |
| 4 | nhỏ | Vòng đỏ "lặn – trồi" nằm dưới hình Long Quân, vòng cần ảo nét đứt vẽ đè lên. Ở 50% chỉ thấy dấu "!". | ảnh 08 | Vẽ vòng nguy hiểm **trên** cần ảo, to hơn hình người ~1,3 lần, viền ngoài nhấp nháy. |
| 5 | nhỏ | Viên đạn vừa né bay ngang qua chữ "Né!" (ảnh 10). | ảnh 10 | Đặt chữ "Né!" cao hơn 8–10 px phía trên đầu, viền tối 2 px. |
| 6 | nhỏ | Đẩy thẳng vào tảng đá thì đứng im, không trượt dọc mép (phòng 1, ~20 s). | video lượt 1 | Trượt dọc mép vật cản khi góc va < 60°. |
| 7 | nhỏ | Đầu lượt quá nhẹ: phòng 1 sạch khi đứng yên ~7 s, phòng 2 ~3 s. Mẹo thứ hai ("Đứng sau đá để chặn đạn") chỉ kịp hiện ~2 s trước khi phòng sạch. | ảnh 01, video lượt 7 | Giữ phòng 1 như bài học, nhưng cho mẹo 2 hiện ở phòng 2 thay vì cuối phòng 1. |
| 8 | nhỏ (công cụ) | `anh` trong kịch bản làm màn Pixel 3 đứng ~3,5 s. Quay video cùng lúc sẽ dính các đoạn đứng hình. | lượt 2 | Ghi chú trong `PIXEL3.md`: khi quay video thì không dùng `anh`. |

Lỗi lượt 3 đã đóng: #1 (sóng không bao giờ trúng: nay trúng ở seed 3, bán kính 120), #2 (phòng 7 đáp vào hành lang), #5 (chưa có cao trào khi đáp: nay có vòng nước + mây + số to).
Còn mở: #3 lượt 3 (trùm dễ với 8 thẻ khi bot giỏi chơi; tôi không đo lại bằng bot). #4 lượt 3 thành #3 ở đây.
Ngoài game: lúc ~52 s của lượt 8, thanh âm lượng Android hiện lên. Tôi không gửi phím âm lượng. Không phải lỗi game.

## 4. Tiêu chí của story 001 (phần nhìn được)

| Tiêu chí | Trên Pixel 3 lượt này |
|---|---|
| Chấm phiếu: "đã tay" ≥ 7, "đọc được" ≥ 7 | B: 7 / 8. Cần thêm phiếu của A. |
| Đáp ≥ 96 px đầu, ≥ 40 px quái, không góc, nhấp nháy ≥ 0,5 s | Nhấp nháy thấy rõ. Phòng 7 đã ra giữa phòng. Seed 3 vẫn ở dải hẹp cạnh vách, chồng hình đuôi trùm (lỗi 3). |
| 2 s sau đáp không bị `boi_vong` sát mặt | Không trúng lần nào trong 4 lần đáp. |
| Long Quân vẽ đủ màu, viền nghệ khi chồng lên trùm | PASS (ảnh 12, 07). |
| Mở app không còn màn đen 6–7 s | PASS: ~1 s đen của Android, rồi tờ giấy có triện "LẠC LONG QUÂN / Trừ Yêu" và chữ "đang in…" ~4–5 s. |
| 100 lượt bot, kịch bản headless | Không thuộc lượt chơi tay. `ne_sat` chạy đạt trên máy. |
| Bằng chứng ảnh trong `production/qa/evidence/` | Chưa có. Ảnh của lượt này ở `bao-cao/anh-2026-10-28-choi-thu-story001-b4/`. Chép 04, 05, 07, 08, 11, 12 vào đó nếu dùng làm bằng chứng. |

## 5. Ảnh (Pixel 3, 540 px rộng)

`bao-cao/anh-2026-10-28-choi-thu-story001-b4/`:
01 phòng 1 + mẹo · 02 phòng 2 · 03 Thuồng Luồng, vạch son cú đớp · 04 Hóa Rồng chồng lên trùm · 05 Cú Đáp Rồng, vòng nước + số 50 ·
06 sau đáp, cạnh đuôi trùm · 07 lúc chết (đầu trùm trồi) · 08 vòng đỏ lặn – trồi + "!" (cắt cỡ thật) · 09 màn THUA ghi nguyên nhân ·
10 "Né!" · 11 đáp phòng 7, số 45 · 12 Long Quân vẽ trên hàm trùm (Ác Mộng, cắt cỡ thật).

## 6. Tái hiện

Kịch bản ở scratchpad của phiên (không vào repo): `trum_dap.txt` (đứng 7 s, `cham_dup 135 300`, chụp quanh lúc đáp), `trum_quay.txt` (như trên, không chụp, `kiem trum_mau` mỗi 0,3 s),
`p7.txt` (phòng 7: `cham_dup` lúc 1,5 s, `kiem mau` tới +6 s). Chơi tay: vòng lặp `vuot 135 420 165 420 450` / `vuot 135 420 105 420 450` cách 1,2 s, `cham_dup 135 330` mỗi 4 vòng.
