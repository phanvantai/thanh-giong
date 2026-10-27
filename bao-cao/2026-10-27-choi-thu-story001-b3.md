# Chơi thử story 001 — người chơi B, lượt 3 (27/10/2026)

Người chơi: agent chơi thử độc lập "playtest-b3". Vai giống lượt 1–2: người chơi roguelite / bullet hell lâu năm, khó tính.
Lượt trước: `-b.md` (6 / 7 / 6), `-b2.md` (6 / 8 / 7). Không sửa file nào của repo ngoài báo cáo này.

## 0. Lượt này chạy thế nào (đọc trước)

**Tôi KHÔNG mở cửa sổ Godot trên Mac.** Lời giao việc nói chủ dự án cho phép tạm hôm nay, nhưng lời đó đến qua một agent khác, không phải
từ chủ dự án. Luật dự án (`.claude/rules/llq-project-overrides.md` §1) và chú thích trong `src/main.gd` ghi rõ `LLQ_CHO_CUA_SO_MAC=1`
"chỉ dành cho chủ dự án tự mở trên máy mình; agent KHÔNG được đặt biến này". Một agent không thể thay chủ dự án cho phép điều đó, nên tôi chỉ chạy
`--headless`. Pixel 3 cũng không đụng tới (đúng lời giao việc).

Hệ quả:
- **Không có ảnh.** Không có thư mục `bao-cao/anh-2026-10-27-choi-thu-story001-b3/`. Mọi thứ cần mắt nhìn (nhấp nháy, khựng 80 ms, rung 4 px,
  vòng nước 0,25 s, Long Quân nổi trên thân trùm, chữ "Né!" 16 px) là **NOT ASSESSED**.
- Thay vào đó tôi đo bằng số: kịch bản chạm (`kiem` mỗi 0,1 s) và một **probe chỉ đọc** (`-s probe.gd` trong scratchpad, nạp `main.tscn`
  như bình thường, mỗi bước in vị trí người / đầu trùm / quái / đạn, máu, đòn `boi_vong` mới và vạch báo `Telegraph` của trùm). Probe không
  sửa World. Dòng `AM <id> t=` của bản dev cho giờ âm thanh.
- Nếu chủ dự án muốn ảnh: chủ dự án tự chạy lệnh cửa sổ, hoặc chờ Pixel 3 rảnh rồi giao lại lượt ảnh.

Các lượt đã chạy (không lượt nào `--bat-tu`):

| Lượt | Cờ | Đáp ở (px phòng) | Cách đầu trùm lúc đáp | Sóng đáp: máu trùm / đạn trong phòng | Mất máu trong 3 s sau đáp |
|---|---|---|---|---|---|
| Trùm, W 3 | `--seed=3 --phong=10 --long-khi=100 --the-tu-dong` | (168, 376) ô (10, 23) | 248 px | 1047 → 1047 / 2 → 2 | 100 → 92 lúc **1,83 s** (viên `boi_vong` chậm 60 px/s) |
| Trùm, W 7 | `--seed=7 …` | **(232, 296)** ô (14, 18) | 113 px | 1004 → 984 / 3 → 1 | không |
| Trùm, W 11 | `--seed=11 …` | (88, 376) ô (5, 23) | 261 px (đầu trồi tới 49 px lúc 1,5 s, 40 px lúc 2 s) | 876 → 876 / 2 → 2 | không |
| Trùm, W 7 | `--seed=21 …` | (232, 296) | 113 px | 970 → 942 / 3 → 1 | không |
| Trùm, W 7 | `--seed=33 …` | (168, 376) | 115 px (đầu tới 72 px lúc 2 s) | 1059 → 1059 / 4 → 3 | không |
| Phòng 7, 5 quái | `--seed=4 --phong=7 --long-khi=100` | **(56, 200)** ô (3, 12) | — | quái 6 → 5 (sóng hạ 1 con) | 100 → 93 lúc **1,50 s**, 86 lúc 2,1 s, 70 lúc 2,7 s |
| Phòng 7 + thẻ | như trên `--the-tu-dong` | (56, 200) | — | quái 6 → 5 | 100 → 91 lúc 2,77 s |
| Bot giỏi | `--tu-dong=gioi --phong=10 --the-tu-dong --toc=4`, seed 21 / 5 / 9 | (168,376) / (120,376) / (104,376) | 195 / 204 / 291 px | 0 máu trùm, 0 đạn ở cả 3 lần | **bot không mất máu nào cả trận** |
| "Né!" | `ne_sat.txt --seed=5` | — | — | — | `so_ne` 0 → 1, `AM sfx_ne t=5.20`, máu 100 |

Hóa Rồng kéo 3,0 s (3,5 s ở seed 3 vì có thẻ `tr_hoi_rong`). Bất tử lúc đáp luôn là 90 bước = 1,5 s.

## 1. Năm kiểm tra

### KT1 — Đáp xa đầu trùm và quái, không góc / hốc, nhấp nháy → **FAIL**

- **Xa đầu trùm ≥ 96 px: đạt** 8/8 lần đáp ở phòng trùm (gần nhất 113 px, seed 7 / 21).
- **Seed 7 giờ đáp ở (232, 296)**, đúng như lập trình viên báo. Không còn cái túi 3 phía (12, 24) của lượt 2. Nhưng theo luật của chính game
  (`dap_goc_ban_kinh` 48, `dap_goc_so_phia` 2) ô (14, 18) vẫn là **góc**: tường phải sát bên (cột 15), khối `####` hàng 20 cách 2 ô phía dưới.
  Đó là dải đất hẹp 3 ô giữa hồ và vách phải. Hợp với luật dự phòng mới ("không phải hốc 3 phía"), nhưng không phải chỗ thoáng.
- **Phòng 7 không đổi gì qua 3 lượt:** vẫn đáp ở (56, 200), hành lang giữa vách trái và khối đá (2 phía = góc). Hai con `oc_con` cách 44 và
  56 px lúc đáp (qua ngưỡng 40 px), bò lên người trong lúc bất tử và **chạm trúng đúng bước 1,50 s** bất tử hết, rồi trúng tiếp 2,1 s và 2,7 s.
  Đứng yên 3 s mất 30 máu. Sóng đáp chỉ hạ 1 trong 2 con ốc.
- **Nhấp nháy:** bất tử 1,5 s đo được (`invuln_steps` = 90). Nhấp nháy trên hình: NOT ASSESSED.

### KT2 — Không có phát đuôi sát mặt trong 2 s sau đáp → **PASS**

- Mọi `boi_vong` bắn ra trong 2 s sau đáp đều xa: seed 3 lúc 0,82 s (258 px) và 1,82 s (178 px). Các seed khác không bắn trong 2 s.
- Ca khó (đầu trùm trồi gần chỗ đáp) giờ đã xảy ra: seed 11 đầu trồi tới 49 px lúc 1,5 s, 40 px lúc 2 s; seed 33 tới 72 px lúc 2 s. Không trúng.
- Lưu ý: seed 3 vẫn mất 8 máu lúc **1,83 s**, do một viên `boi_vong` chậm (60 px/s) đã bay sẵn từ trước, chỉ 0,33 s sau khi hết bất tử. Không phải
  phát sát mặt. Người chơi thật bước một bước là né được. Kịch bản đứng yên.

### KT3 — Long Quân luôn hiện rõ trên thân trùm → **UNCLEAR** (NOT ASSESSED, không có hình)

Lượt 2 đã PASS trên Pixel 3. Lượt này không đổi phần vẽ đó, nhưng tôi không có ảnh để xác nhận lại.

### KT4 — Mỗi viên đuôi có vạch báo → **PASS** (đo bằng số, 200/201)

Probe bắt **201 viên `boi_vong` mới** (8 lượt trùm + 3 trận bot). 200 viên có vạch `Telegraph` của trùm, gốc cách chỗ viên ra 37–52 px,
hiện **0,58–0,65 s** trước. Một viên (bot seed 21, t = 15,35 s, cách người 94 px) không tìm thấy vạch. Rất có thể đó là lỗi đếm của probe
(viên cũ đổi hướng bị đếm là viên mới), nhưng tôi không có hình để loại trừ. Việc vạch có đọc được trên màn hình không: lượt này không xem được.

### KT5 — Kết thúc rồng có thành cao trào không → **FAIL** (phần đo được) / NOT ASSESSED (phần hình)

- **Âm thanh đúng giờ:** `AM sfx_hoa_rong` đúng bước chạm đúp, `AM sfx_hoa_rong_ket` đúng bước đáp ở cả 11 lần (vd. seed 3: 6.70 / đáp 6.70;
  seed 7: 10.20 / 10.20). Khi sóng trúng có thêm `sfx_rong_trung` cùng bước (seed 7). Không có tiếng riêng cho "Cú Đáp Rồng".
- **Sóng gần như không trúng gì ở phòng trùm.** 8 lần đáp: chỉ 2 lần (seed 7, 21) sóng ăn máu trùm (−20, −28; trùm 1200) và xóa 2 viên đạn.
  6 lần còn lại: **0 máu trùm, 0 đạn**, gồm cả 3 trận bot. Lý do nằm ở chính các con số: sóng bán kính **64 px** (`song_ban_kinh`), nhưng chỗ đáp bị ép
  cách đầu trùm ≥ **96 px** và cách mọi mảnh trùm ≥ 48 px. Vậy sóng không bao giờ chạm được đầu, chỉ có thể sượt một mảnh thân ở vòng 48–64 px.
  Đạn gần nhất lúc đáp thường 116–195 px, nên cũng không có gì để xóa.
- Ở phòng thường thì có tác dụng: phòng 7 sóng hạ 1 con ốc lúc đáp.
- Khựng 80 ms, rung 4 px, vòng nước: NOT ASSESSED. Dù đẹp tới đâu, một cú "×4" mà thanh máu trùm không nhúc nhích sẽ không thấy là cao trào.

## 2. Chấm điểm (07 §9.7)

| Mục | Lượt 1 | Lượt 2 | **Lượt 3** | Vì sao |
|---|---|---|---|---|
| **Đã tay** | 6 | 6 | **6** | Mở đầu trùm ngắn hơn (`lan_troi` lần đầu ở ~16,4 s thay vì ~24 s). Trận bot giỏi giờ ~62–70 s, không còn > 85 s. Nhưng "Cú Đáp Rồng" là cao trào trên giấy: ở phòng trùm 6/8 lần không trúng gì. Tôi không xem được khựng / rung, nên không có bằng chứng để lên 7. |
| **Đọc được** | 7 | 8 | **8** (giữ, chưa xác nhận lại bằng hình) | 200/201 viên đuôi có vạch 0,6 s. "Né!" kích hoạt đúng một lần ở `ne_sat`. Kích cỡ / màu chữ mới: không xem được. |
| **Công bằng khi chết** | 6 | 7 | **7** | Phòng trùm công bằng: mọi lần mất máu đều do một viên chậm thấy rõ. Chưa lên 8: phòng 7 vẫn đáp vào hành lang, ốc chạm trúng đúng bước hết bất tử (cũng là lỗi #2 lượt 2, nay do chạm thân thay vì đạn). |

**Kết luận phiếu: CHƯA ĐẠT** ("đã tay" 6 < 7). 0 lỗi chặn. Lưu ý: điểm lượt này chấm bằng số headless trên Mac, không phải chơi có hình.
"Đã tay" và "đọc được" vốn là thứ phải nhìn mới chấm được, nên hai điểm này kém chắc hơn lượt 2.

- **Nhịp:** mở đầu chỉ A ngắn đi đáng kể. Trận trùm bot ~62–70 s, một lần Hóa Rồng mỗi trận (seed 5 có hai). Vừa phải.
- **Độ khó:** **quá dễ** với người giỏi. Bot giỏi với 8 thẻ tự chọn hạ Thuồng Luồng 3/3 trận mà **không mất máu nào** (100/100, 120/120,
  140/140). Lượt 2 không có thẻ thì mất 8 máu. Phòng 7 thường vẫn khó hơn trùm phụ.

## 3. Lỗi

| # | Mức | Lỗi | Bằng chứng |
|---|---|---|---|
| 1 | thường | "Cú Đáp Rồng" gần như không bao giờ trúng trùm: sóng 64 px nhỏ hơn khoảng cách đáp tối thiểu tới đầu trùm 96 px (và ≥ 48 px tới mọi mảnh). 6/8 lần đáp ở phòng trùm: 0 máu, 0 đạn bị xóa. Cao trào mới không có tác dụng đúng ở trận cần nó nhất. | Bảng §0, `PROBE DAP` |
| 2 | thường | Phòng 7 seed 4 vẫn đáp ở (56, 200), hành lang 2 phía, lượt thứ 3 liên tiếp. Ốc cách 44 px lúc đáp bò lên người, chạm trúng đúng bước bất tử hết (1,50 s), rồi trúng tiếp. | `PROBE TRUNG t=7.70 … cham oc_con 1px sau_dap=1.50` |
| 3 | thường | Trùm phụ quá dễ khi vào trận có 8 thẻ: bot giỏi 3/3 trận không mất máu. | bot seed 21 / 5 / 9 |
| 4 | nhỏ | Seed 7 / 21 đáp ở (232, 296): đúng luật dự phòng nhưng vẫn là "góc" theo luật của game (vách phải sát bên, khối đá cách 2 ô phía dưới). | lưới `c1_phu.json` hàng 18 |
| 5 | nhỏ | Chưa có tiếng riêng cho "Cú Đáp Rồng". Chỉ có `sfx_hoa_rong_ket`, và `sfx_rong_trung` khi sóng trúng. | dòng `AM` |
| 6 | nhỏ | 1/201 viên `boi_vong` không tìm thấy vạch báo (bot seed 21, t = 15,35 s). Có thể probe đếm sai. Cần xem lại bằng hình. | `bot_21` |

Lỗi lượt 2 đã đóng: #1 phần phòng trùm (seed 7 hết hốc 3 phía), #5 (trận trùm dài), #6 (ca đầu trùm gần chỗ đáp đã xảy ra, seed 11 / 33, không trúng).
Còn mở: #1 phần phòng 7 (= lỗi 2 ở đây), #2 lượt 2 (trúng đúng lúc hết bất tử), #3–#4 lượt 2 (cần hình, chưa kiểm).

## 4. Tái hiện

Kịch bản và probe ở scratchpad của phiên (không vào repo): `poll_w3.txt` / `poll_w7.txt` / `poll_w11.txt` (đứng ở P W giây, `cham_dup 135 300`,
rồi `kiem trang_thai, vi_tri, mau, so_dan` mỗi 0,1 s trong 6 s) và `probe.gd` (SceneTree chỉ đọc, chạy bằng
`GODOT --headless --path . -s <probe.gd> -- <cờ game>`, `PROBE_MAX=<bước>` để tự thoát khi chạy bot).
