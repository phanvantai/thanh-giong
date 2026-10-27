# Chơi thử story 001 — người chơi B (27/10/2026)

Người chơi: agent chơi thử độc lập "playtest-b" (không viết code). Vai: người chơi roguelite lâu năm (Archero, bullet hell), khó tính.
Máy: Pixel 3 thật qua USB, APK đã cài sẵn (không build lại), chỉ dùng `tools/pixel3.sh chay` / `quay` / `lay_anh`. Giữ máy bằng
`giu playtest-b`, đã `tha`. **Máy đang nóng (thermal status 3)**: không đo fps; video nhìn mượt nhưng tôi không chấm độ mượt.

Phiếu: `docs/07-ky-thuat.md` §9.7. Story: `production/epics/lac-long-quan-tru-yeu/story-001-loi-choi-mot-ngon.md`, tiêu chí 3–5.
Ảnh: `bao-cao/anh-2026-10-27-choi-thu-story001-b/`.

## 1. Đã chơi những gì

| Lượt | Cờ | Cách chơi | Kết quả chính |
|---|---|---|---|
| Trùm 1 | `--seed=3 --phong=10 --long-khi=100` | Kịch bản chạm của tôi: đứng ô P 3 s, `cham_dup`, để rồng tự lao, chụp 0 / 0,2 / 0,5 / 0,9 / 1,4 / 2,0 / 3,0 s sau khi đáp | Đáp ở **(56, 40)** = góc trên-trái phòng. Máu 100 → 100 suốt 3 s sau đáp. Trùm 1186 → 1067 |
| Trùm 2 | `--seed=7`, đứng 7 s rồi Hóa Rồng | như trên | Mất 8 máu trước khi hóa (`boi_vong` từ đuôi). Đáp ở **(40, 56)** = lại góc trên-trái. Máu 92 → 92. Trùm 1159 → 990 |
| Trùm 3 | `--seed=11`, đứng 11 s rồi Hóa Rồng | như trên | Mất 24 máu trước khi hóa. Đáp ở **(40, 360)** = hốc dưới-trái, kẹp giữa tường trái, tường đáy và bậc đá. Máu 76 → 76. Trùm 1081 → 956 |
| Trùm 4 | `--seed=21 --tu-dong=gioi` (bot giỏi, không bất tử), quay 75 s | bot tự chơi, tự Hóa Rồng 2 lần | Máu 100/100 suốt 70 s; trùm chưa chết sau ~70 s. Có nhiều lúc Long Quân chồng lên thân trùm |
| Phòng 7 | `--seed=4 --phong=7 --long-khi=100` (5 quái) | kịch bản như trên | Đáp ở (56, 200) sát tường trái. Máu 100 tới 0,9 s sau đáp, **93 lúc 1,4 s** (trúng đạn hồng khi đang nhấp nháy), 77 lúc 3,0 s |

Không lượt nào chết. Không dùng `--bat-tu`. Không có `SCRIPT ERROR` trong log các lượt.

## 2. Ba kiểm tra của story

### Kiểm tra 1 — Sau Hóa Rồng: đáp xa đầu trùm và quái, không góc kẹt, nhấp nháy bất tử → **FAIL**

- Xa đầu trùm ≥ 96 px: **đạt** ở cả 3 lượt trùm (ước từ ảnh: đầu trùm cách chỗ đáp ~130–220 px logic). Ảnh `tru1_seed3_dap.png`, `tru2_seed7_dap.png`, `tru3_seed11_dap.png` (ô 3 = lúc đáp).
- Xa quái ≥ 40 px (phòng 7): lúc đáp quái gần nhất ~60 px. **Đạt**. Ảnh `phong7_seed4_dap.png` ô 3.
- Nhấp nháy: **thấy rõ** (Long Quân mờ ở ảnh 0 s, 0,2 s, 0,9 s). Ảnh `tru1_d00_goc_tren_trai.png`, `zoom_tru3_phong7_trung_don.png` (giữa).
- **Góc kẹt: không đạt.** 3/3 lần ở phòng trùm, tôi đáp ở góc hoặc hốc của phòng: (56, 40) và (40, 56) là góc trên-trái, chỉ có hai lối thoát là hai dải cát rộng ~1,5 ô giữa tường và hồ. (40, 360) là hốc dưới-trái dưới bậc đá, chỉ thoát được sang phải. Thuật toán có vẻ chọn "điểm xa trùm nhất", và điểm đó luôn là góc. Lúc đáp chưa nguy hiểm, nhưng đúng là góc kẹt, và tiêu chí ghi rõ "không ở góc kẹt". Ảnh `tru1_d00_goc_tren_trai.png`, `zoom_tru3_phong7_trung_don.png` (trái).
- **Bất tử sau đáp ngắn hơn lời hứa.** Story hứa 1,0 s + ≥ 0,5 s = ≥ 1,5 s (code `long_khi.gd:149` cũng ghi vậy). Ở phòng 7, máu vẫn 100 lúc 0,9 s sau đáp nhưng **93 lúc 1,4 s**. Trúng một viên đạn hồng trong khoảng 0,9–1,4 s, lúc nhân vật còn đang nhấp nháy. Mốc giờ có sai số vài khung, vì mỗi `anh` tốn 1 khung. Ảnh `phong7_d14_trung_7.png`, `zoom_tru3_phong7_trung_don.png` (phải: viền đỏ trúng đòn).

### Kiểm tra 2 — 2 s sau đáp, trùm không bắn `boi_vong` sát chỗ đáp → **PASS** (có ghi chú)

Ở 3 lần đáp phòng trùm và 2 lần Hóa Rồng của bot, máu không đổi suốt 3 s sau khi đáp. Ảnh 0,2–2,0 s không có đạn xanh nào cách chỗ đáp dưới ~80 px. Ghi chú: vì chỗ đáp luôn ở góc xa, đầu trùm chưa lần nào vào vùng 80 px quanh chỗ đáp. Tức là luật "không bắn" chưa bị thử ở ca khó. Ảnh `tru1_seed3_dap.png`, `tru2_seed7_dap.png`, `tru3_seed11_dap.png` (ô 3–8).

### Kiểm tra 3 — Chồng lên trùm thì Long Quân đủ màu, viền nghệ → **PASS**

Bot seed 21, các giây 25,5 / 26,2 / 30,4 / 31,0: Long Quân đứng đè lên thân và miệng Thuồng Luồng nhưng vẫn vẽ trên cùng, đủ màu, có viền vàng nghệ rõ. Đạn xanh trên thân đen cũng còn đọc được. Ảnh `chong_len_trum.png`.

## 3. Chấm điểm (phiếu 07 §9.7)

| Mục | Điểm | Vì sao |
|---|---|---|
| **Đã tay** | **6** | Hóa Rồng có băng chữ "HÓA RỒNG — quật Thuồng Luồng giữa sông", số sát thương to (38, 53), viền đỏ khi trúng. Nhưng rồng hết là "rơi" về một góc xa trùm, đứng tự bắn từ xa: cao trào tắt ngúm, không có cú đáp, không muốn chơi lại chỉ vì cảm giác. Tôi chơi chủ yếu bằng kịch bản và bot, chạm tay ít nên chưa chấm được cảm giác cần. |
| **Đọc được** | **7** | Đạn xanh của trùm đọc được trên cát, trên nước và cả trên thân đen. Đạn hồng phòng 7 rõ. Long Quân luôn nổi khi đè lên trùm. Trừ điểm: nhím biển đen trang trí trên cát phòng 7 trông như bẫy hoặc đạn. |
| **Công bằng khi chết** | **6** | Không chết lần nào, nhưng có hai lúc thấy bất công. (a) Đứng ô P vẫn mất 8–24 máu vì `boi_vong` từ đuôi, không báo trước (thiết kế cho phép, nhưng người mới khó hiểu đòn từ đâu tới). (b) Phòng 7 trúng đòn khi nhân vật đang nhấp nháy. Nhấp nháy mà vẫn mất máu là phá luật ngầm của thể loại. |

**Kết luận phiếu: CHƯA ĐẠT.** Cần cả ba mục ≥ 7 và 0 lỗi chặn; ở đây "đã tay" 6 và "công bằng" 6, 0 lỗi chặn.

- **Nhịp phòng:** vào trùm có băng tên "THUỒNG LUỒNG" và gợi ý "né vạch son, đánh lúc nó trồi lên" (tốt). Trận trùm dài: bot giỏi đánh ~70 s vẫn chưa hạ được trùm 1200 máu, và 20 s đầu chỉ có đòn bơi vòng nên hơi lặp. Một lần Hóa Rồng lấy ~120–170 máu trùm.
- **Độ khó cảm nhận:** dễ–vừa. Đứng yên ở góc phòng trùm gần như không bị đánh, nên góc vừa là chỗ đáp vừa là chỗ "núp" an toàn. Với người chơi khó tính, đây là chiến thuật lười quá mạnh. Phòng 7 đông và khó hơn trùm.
- **Màn khởi động:** tờ giấy dó "LẠC LONG QUÂN — Trừ Yêu — đang in…" hiện ngay, ~4 s, không còn màn đen trơn (ảnh `bot_gioi_seed21_tung_giay.png`, hàng 1).

## 4. Lỗi

| # | Mức | Lỗi | Ảnh |
|---|---|---|---|
| 1 | thường | Hết Hóa Rồng ở phòng trùm luôn đáp vào góc hoặc hốc phòng: (56,40), (40,56), (40,360). Trái tiêu chí 3 "không ở góc kẹt". | `tru1_d00_goc_tren_trai.png`, `zoom_tru3_phong7_trung_don.png` |
| 2 | thường | Phòng 7: mất 7 máu trong 0,9–1,4 s sau khi đáp, lúc còn nhấp nháy. Bất tử thực tế có vẻ chỉ ~1,0 s, không phải ≥ 1,5 s như story hứa (hoặc nhấp nháy dài hơn bất tử). Trái tiêu chí 3. | `phong7_d14_trung_7.png`, `phong7_seed4_dap.png` |
| 3 | thường | Hết rồng thì cao trào tắt: rồng lao tới trùm nhưng người lại hiện ở góc xa, phải đi bộ về. Thêm vào đó, góc là chỗ núp gần như không bị đánh, thành chiến thuật lười. | `tru2_seed7_dap.png` |
| 4 | nhỏ | `boi_vong` bắn từ đuôi không báo trước: đứng yên ở ô P mất 8–24 máu trong 7–11 giây đầu, người mới không biết đòn từ đâu tới. | `tru3_seed11_dap.png` ô 1 (76/100) |
| 5 | nhỏ | Phòng 7: nhím biển đen trang trí trên cát dễ đọc nhầm thành bẫy hoặc đạn. | `zoom_tru3_phong7_trung_don.png` (giữa, phải) |
| 6 | nhỏ | Kiểm tra 2 chưa bị thử ở ca khó vì chỗ đáp luôn xa đầu trùm. Cần một kịch bản ép đầu trùm vào trong 80 px quanh chỗ đáp. | — |

## 5. Ảnh

- `tru1_seed3_dap.png`, `tru2_seed7_dap.png`, `tru3_seed11_dap.png`, `phong7_seed4_dap.png`: lưới 8 ô (trước hóa, giữa rồng, 0, 0,2, 0,5, 0,9, 1,4, 2,0 s sau đáp).
- `zoom_tru3_phong7_trung_don.png`: chỗ đáp trùm 3; phòng 7 lúc 0,9 s và 1,4 s (trúng).
- `chong_len_trum.png`: Long Quân chồng lên trùm (bot seed 21).
- `bot_gioi_seed21_tung_giay.png`: 70 giây đầu, mỗi ô 1 s (splash, 2 lần Hóa Rồng).
