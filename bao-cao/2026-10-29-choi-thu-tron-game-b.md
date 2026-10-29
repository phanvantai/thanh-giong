# Chơi thử trọn game (story 006 AC7) — người chơi B (29/10/2026)

Người chơi: agent chơi thử độc lập "nguoi-b". Tôi không viết mã game. Vai: người chơi lâu năm thể loại Archero-like / roguelite di động, khó tính.
Tiêu chí: story 006 AC7, phiếu docs/07 §9.7, chấm cho **cả game** (chương 1 → lời kết), có ghi chú từng chương.
Bản: HEAD `5cc5b20` (đã sửa lỗi chặn Hành Trang của A). Báo cáo của A: `bao-cao/2026-10-29-choi-thu-tron-game-a.md`.
Không sửa mã hay dữ liệu game. File mới: báo cáo này và `bao-cao/anh-2026-10-29-choi-thu-tron-game-b/` (14 ảnh JPG 540 px, kèm `.gdignore`).

## 0. Lượt này chạy thế nào

- **Máy: Pixel 3 thật qua USB** (Android 12, 1080 × 2160, serial 89NX0C3U2). Lúc nhận máy: cpu 39,9 °C, `throttle=0`.
  **Không mở cửa sổ Godot nào trên Mac.** Godot trên Mac chạy đúng một lần, `--headless`, để xuất APK (`pixel3.sh choi`, 15 s, APK debug 266 MB).
  Không chạy test headless, không chạy bot mô phỏng.
- Giữ máy `giu nguoi-b 90` lúc 16:24, trả `tha nguoi-b` lúc ~17:10 (giờ Mac). Chỉ đụng gói `com.example.laclongquan`.
  Các file `llq_quay_*.mp4` còn lại trên `/sdcard` không phải của tôi (lệnh `quay` của tôi đều kéo về rồi xóa), để nguyên.
- Cách chơi: kéo thật qua `adb input swipe` / `pixel3.sh vuot`, đứng yên để tự đánh, `cham_dup` để Hóa Rồng. Quay `screenrecord`, cắt khung bằng ffmpeg.
- **Giới hạn:** mỗi lệnh adb trễ ≈ 0,4 s, cộng 1–2 s chụp/xem ảnh. Tôi chơi gần như "mù": né theo nhịp, không theo phản xạ, nên trận trùm
  chơi tay thua nhanh hơn người thật nhiều. Tiếng, rung, độ trễ chạm của ngón thật: NOT ASSESSED (chỉ đọc dòng `AM` trong log).
- Cờ kiểm thử ghi trong `user://co_thu.txt` còn hiệu lực suốt phiên app: lượt mở từ Làng sau một lần `chay --phong=20 ...` cũng vào thẳng
  phòng 20. Đây là hành vi của cờ, không phải lỗi game; tôi chạy lại `chay` cho mỗi việc.

| # | Cờ | Làm gì | Kết quả chính |
|---|---|---|---|
| 1 | `--ho-so=giua_game --lang --seed=7` | **Kiểm lỗi chặn của A**: Làng › Lên đường › Rừng Thiêng › VÀO → t5 → Hành Trang; Back → Tạm dừng › Lưu và về Làng → Tiếp tục; chọn tay Khiên Đất | **Đã sửa** (mục 1). Chơi tay phòng 1–2 |
| 2 | `--moi --menu --seed=3` | Mở app lần đầu: t1 → phòng 0 (tay) → phòng 1 chương 1 | Đúng luồng; bước Hóa Rồng vẫn bị qua (lỗi nhỏ 5) |
| 3 | `--tu-dong=gioi --seed=21 --het-sau=0 --toc=3` (hồ sơ trống) | Bot giỏi cả chương 1, quay 180 s | **THẮNG 8:52**, 167 quái, còn 50/120. Thuồng Luồng phòng 10, Ngư Tinh phòng 20 |
| 4 | `--phong=20 --the-tu-dong --het-sau=0 --seed=5 --ho-so=sau_c1` | **Chơi tay Ngư Tinh** | Qua pha 1–2, chết đầu pha 3 lúc 1:07 — "Ngư Tinh (há miệng)", mẹo chung (lỗi 4) |
| 5 | `--chuong=2 --tu-dong=trung_binh --seed=9 --het-sau=0 --toc=3 --ho-so=vong1_day` | Bot trung bình chương 2 | Hạ Cáo Ba Đuôi, chết phòng 12 lúc 3:34 — "Ma Trơi (bắn quạt)" + mẹo đúng đòn |
| 6 | `--chuong=2 --phong=20 --the-tu-dong --het-sau=0 --seed=6 --ho-so=vong1_day` | **Chơi tay Hồ Tinh** | Chết 0:58 — "Hồ Tinh (móng vuốt)" + mẹo 5 vạch. Bảng Hồi sinh bị bỏ qua vì cú chạm đúp của tôi (lỗi 1) |
| 7 | `--chuong=3 --tu-dong=trung_binh --seed=13 --het-sau=0 --toc=3 --ho-so=giua_game` | Bot trung bình chương 3 | Qua Rết Tinh phòng 10, chết phòng 12 lúc 4:37 — "Mộc Nhân (chạm thân)" + mẹo đúng |
| 8 | `--chuong=3 --phong=10 --the-tu-dong --het-sau=0 --seed=4 --ho-so=giua_game` | **Chơi tay Rết Tinh** (Hành Trang hiện cả khi vào thẳng phòng 10) | Chết 1:25 (có một lần hồi sinh quảng cáo giả) — "Rết Tinh (chạm thân)" + mẹo đúng |
| 9 | `--chuong=3 --do-kho=ac_mong --phong=12 --the-tu-dong --het-sau=0 --seed=8 --ho-so=giua_game` | **Ác Mộng chương 3**, chơi tay | Chết 0:12 — "Rễ Quỷ (bắn gai rễ)" + mẹo đúng; quái dồn quanh người (mục 3) |
| 10 | `--chuong=3 --phong=20 --the-tu-dong --het-sau=0 --seed=5 --ho-so=chuong_3` | **Chơi tay Mộc Tinh** (không bất tử) | Đánh sáng 1/4 trống, chết 0:38 — "Mộc Tinh (mưa lá)" + mẹo đúng. Bảng Hồi sinh lại bị chạm đúp bỏ qua (lỗi 1) |
| 11 | cờ của `ket_thuc.txt` (bất tử, 12 kỹ năng, `chuong_3`) | **Chơi tay Mộc Tinh tới thắng → kết** | Đi vòng trống (3/4 nhiều lần, adb không kịp 18 s), THẮNG 3:18 → t6 → t7 → t8 → Lời kết → Làng → Lò Đúc: Long Châu Mở → Cấp 1 |
| 12 | (cùng phiên) Làng › Lên đường | Chọn chương sau khi thắng | Rừng Thiêng "Xa nhất: phòng 20", có thanh Ác Mộng, ô Long Châu cấp 1 chọn được |
| 13 | `--chuong=3 --vu-khi=long_chau --seed=17 --het-sau=0 --ho-so=chuong_3` | **Long Châu**, chơi tay phòng 1–2 | Phòng 1 sạch 100/100; phòng 2 chết 0:45 — "Rễ Quỷ (chạm thân)" (lỗi 2) |

Log: trong mọi đoạn log tôi đọc (mỗi lần chạy, lọc `SCRIPT ERROR|E/godot|F/DEBUG|AndroidRuntime|ANR`): **0 dòng**, không crash, không app khác chen lên.

## 1. Lỗi chặn của A (Hành Trang) — ĐÃ SỬA

Hồ sơ `giua_game` (có `mt_khoi_dau: 1`), đi đường người chơi thật qua Làng:

1. VÀO Rừng Thiêng → tranh t5 → **màn "Hành Trang — mang theo một phép"**, dòng phụ "Mặt Trống ban 3 phép bậc Thường · mang vào lượt này",
   ba thẻ Tốc Đánh / Khiên Đất / Núi Vững, không có nút Đổi thẻ (ảnh `01`).
2. Nút Back của Android → bảng Tạm dừng → **Lưu và về Làng** → Làng có thẻ **"Tiếp tục · Chương 3 · Phòng 1"** + Bỏ lượt (ảnh `02`).
3. Tiếp tục → **cùng màn Hành Trang, cùng ba thẻ** (không rút lại).
4. Chạm tay thẻ Khiên Đất → phòng 1 dựng đủ: Nấm Độc, Rễ Quỷ, cửa, dải "Đứng sau đá để chặn đạn", tự đánh ngay (ảnh `03`).
   Phòng 1 sạch, Chọn kỹ năng, đi tiếp phòng 2. Vào thẳng phòng 10 / 12 bằng `--phong` cũng hiện Hành Trang trước.

Không còn lỗi chặn nào khác tôi gặp.

## 2. Điểm (phiếu docs/07 §9.7) — cả game

| Mục | Điểm | Lý do |
|---|---|---|
| **Đã tay** | **7** | Đủ phản hồi 02 §12: số nổi, chí mạng, "Né!", chớp trúng, Long Khí đầy có dải nhắc "chạm nhanh hai lần", Hóa Rồng có băng chữ riêng mỗi trùm, hạ trùm có triện "TRỪ YÊU". Long Châu (cầu nước tự tìm mục tiêu) khác hẳn Lao: phòng 1 chương 3 sạch không mất máu. Mộc Tinh vẫn là trận đã nhất (trống sáng vàng, đếm "Trống n/4", cây nhổ gốc đuổi). Chưa 8 vì hai chỗ làm mất nhịp: đứng yên tự đánh là tư thế gốc của game, nhưng Rễ Quỷ trồi lên dưới chân rồi **cắn chạm liên tục** khi mình đứng yên (lỗi 2); và một con Ong Vò Vẽ kẹt sau khúc gỗ làm phòng 2 đứng ~45 s (lỗi 3). Tiếng / rung không chấm được. |
| **Đọc được** | **7** | Thu ảnh về 270 px rộng (bằng ảnh 50% của bản 540): bào tử chanh trên nền rừng, phun độc hồng 5 viên của Rết Tinh (ảnh `08`), dải đỏ kẻ sọc cành quét của Mộc Tinh (ảnh `10`), quạt vạch đỏ pha 3 Ngư Tinh, vạch húc Ong, đạn Ác Mộng trên nền xanh xám đều tách khỏi nền. Trừ: Ác Mộng chương 3 khi Khỉ Ném + bầy Ong + số sát thương dồn đúng chỗ người chơi thì không nhìn ra đòn nào đang trúng (ảnh `09`); dải hướng dẫn phòng 0 "Vào Biển Đông" đè lên người chơi khi đi tới cửa. |
| **Công bằng khi chết** | **7** | 8 màn THUA (5 của tôi, 2 của bot, 1 Ác Mộng): cả 8 ghi đúng tên đòn bằng tiếng Việt; 7/8 có mẹo đúng đòn (Rết Tinh chạm thân, Hồ Tinh móng vuốt, Mộc Tinh mưa lá, Rễ Quỷ gai rễ / chạm thân, Ma Trơi, Mộc Nhân). Lần chết Ngư Tinh "há miệng" chỉ có mẹo chung "Đừng đứng sát quái" — **Ngư Tinh, trùm cuối chương 1, không có mẹo riêng nào trong `meo.json`** (lỗi 4). Hai lần bảng Hồi sinh mở đúng lúc tôi chạm đúp Hóa Rồng giữa màn và cú chạm rơi vào nút **Thôi** → mất quyền hồi sinh mà không kịp thấy bảng (lỗi 1); không phải lỗi hiểu cái chết, nhưng cảm giác rất oan. |

**Kết luận theo §9.7: ĐẠT** — 7 / 7 / 7, **0 lỗi chặn**. Cả ba mục đều sát ngưỡng; 4 lỗi thường ở mục 4 nên sửa trước khi phát hành
(lỗi 1 và 2 người chơi thật sẽ gặp trong vài lượt đầu chương 3).

### Ghi chú từng chương

- **Mở app lần đầu + phòng 0.** t1 "Lên bờ" có hình, Tương truyền, Bỏ qua. Phòng 0 dạy đúng thứ tự: kéo → thả tay tự đánh → thẻ → Cá Kiếm →
  "Chạm nhanh hai lần để Hóa Rồng". Ốc Con chết vì tự đánh trong ~2 s, dải chuyển sang "Vào Biển Đông" trước khi tôi kịp chạm đúp (ảnh `04`).
  Long Khí vẫn đầy nên chạm đúp sau đó vẫn Hóa Rồng được ("HÓA RỒNG · cuộn sóng Biển Đông") — người mới vẫn có thể tự khám phá, nhưng mất
  khoảnh khắc được dạy. Phải đẩy thêm khi đứng trong khung cửa mới qua phòng (gặp 3 lần trong lượt, như A).
- **Chương 1 (Biển Đông).** Bot giỏi hồ sơ trống thắng cả chương 8:52 (giờ game), còn 50/120: Thuồng Luồng phòng 10, Thần khí Vây Rồng Mẹ,
  Song Kỳ Mưa Bạc, Ngư Tinh phòng 20 có gợi ý "Nhặt sắt nung ở lò, ném vào miệng Ngư Tinh!". Ngư Tinh tay: qua pha 1–2 trong 62 s (thanh máu có
  hai mốc pha rõ), "Ngư Tinh nổi giận!" vào pha 3, quạt 7 vạch đỏ rõ. Tôi chết vì Hóa Rồng hạ cánh sát bờ, ngay trước miệng, rồi há miệng hút
  vào — đọc lại video thì hiểu, nhưng màn THUA không nói gì về sức hút.
- **Chương 2 (Long Biên đêm).** Bot trung bình `vong1_day` hạ Cáo Ba Đuôi, chết phòng 12 lúc 3:34 bởi Ma Trơi — đúng vùng "phòng chết trung vị
  13–14" của 02 §13. Hồ Tinh tay: chết 0:58 bởi móng vuốt, mẹo "đứng vào khe giữa hai vạch hoặc ra ngoài quạt" đúng. Không thấy lỗi mới.
- **Chương 3 (Rừng Thiêng).** Màu rừng xanh xám dịu, khác hai chương trước. Dải mẹo đầu trùm Rết Tinh rõ ("Rết rẽ là 3 đốt cuối bắn ngang —
  đứng dọc theo thân; thấy vòng đỏ thì chạy ra"). Rết Tinh tay: tôi trụ 1:25 (A 0:29), mất máu chủ yếu vì bò ziczac cán qua chỗ tôi đứng ở mép
  dưới — đòn đọc được, tay adb không kịp. Phun độc 5 viên hồng thưa, đọc được, không thấy "dày" như A tả. Bot trung bình `giua_game` qua Rết Tinh,
  chết phòng 12. Mộc Tinh tay không bất tử: chết 0:38 (100 máu của hồ sơ `chuong_3`). Có bất tử thì qua pha 3 (cây nhổ gốc đuổi), thắng 3:18.
  Trống sáng 18 s — tay adb chỉ giữ được 3/4 cùng lúc; ngón thật làm vòng 4 trống trong ~6 s là đủ.
- **Ác Mộng chương 3** (phòng 12, `giua_game`): nền xanh xám đậm, tinh anh viền son + dải "Quái viền son là Tinh Anh". Chết 12 s: Khỉ Ném nhảy
  xuống sát chỗ người chơi đứng đầu phòng, bầy Ong lao vào, số sát thương chồng lên nhau (ảnh `09`). Hồ sơ `giua_game` không phải mốc Ác Mộng,
  nên tôi không chấm độ khó, chỉ chấm đọc được.
- **Kết thúc.** Thắng Mộc Tinh → "Thư Tịch mới: Mộc Tinh, Ốc tiền" → Về Làng → t6 Chiêng trống (1/4, "Sáng tạo của game") → t7 Dạy dân → t8 Gặp
  Âu Cơ → Lời kết (chữ trên nền tối, "Cảm ơn bạn đã cùng Long Quân trừ yêu", nguồn Lĩnh Nam chích quái, font OFL, Godot) → Về Làng → Lò Đúc:
  Long Châu "Thắng chương 3 (Thường) để mở" + nút **Mở** → Cấp 1 (ảnh `13`, `14`). Chọn chương sau đó: Rừng Thiêng "Xa nhất: phòng 20", có thanh
  Ác Mộng, chọn được Long Châu. Đủ đường AC3.
- **Long Châu.** Cầu nước xanh tự bay tới quái, cả quái nấp sau gốc cây — đổi hẳn cách chơi (không cần ngắm). Phòng 1 chương 3 sạch không mất
  máu. Phòng 2 chết vì Rễ Quỷ (lỗi 2), không liên quan vũ khí.

**Nhịp phòng:** chương 1 phòng thường 5–15 s (bot giỏi cả chương 8:52 giờ game); chương 3 phòng 1–2 tay 20–45 s; Rết Tinh / Mộc Tinh 1–3 phút.
Mỗi lần mở app có `--the-tu-dong` tải 10–15 s ("đang in…").

**Độ khó cảm nhận:** chương 1 đầu chương vẫn dễ (đứng yên sạch phòng); chương 3 vào là đau, nhưng phần lớn cái đau ở phòng 1–2 đến từ Rễ Quỷ
chạm liên tục chứ không phải đòn đọc được. Ba trùm chính tay adb đều thua (1:07, 0:58, 1:25, 0:38) — đòn nào cũng có báo trước; người có ngón
nhanh sẽ khá hơn nhiều.

## 3. Các lỗi nhỏ của A — kiểm lại

| # A | Lỗi của A | Lượt này | Kết luận |
|---|---|---|---|
| 1 | Hành Trang đứng hình (chặn) | Màn chọn có, lưu / tiếp tục giữ thẻ, chạm tay chơi được | **Đã sửa** |
| 2 | Phòng 0: bước Hóa Rồng bị qua | Ốc Con chết ~2 s, dải chuyển "Vào Biển Đông" (ảnh `04`); chạm đúp sau đó vẫn Hóa Rồng | Còn (nhỏ) |
| 5 | Mất máu "độc ngấm" không thấy nguồn | **Tìm ra nguồn**: Rễ Quỷ trồi lên dưới chân rồi bật lại chạm thân, cắn mỗi ~0,6 s khi mình đứng yên (log: 7 nhát `sfx_nguoi_trung` trong 6 s; màn THUA "Rễ Quỷ (chạm thân)"). Người chơi không có trạng thái độc; mây tím của Nấm Độc chết là vùng nhìn thấy được | Còn → lỗi thường 2 |
| 5b | Rết Tinh phun độc dày | Phun 5 viên hồng thưa, đọc được (ảnh `08`); mất máu chính là bò ziczac | Không thấy là lỗi |
| 6 | Phải đẩy thêm trong khung cửa | Gặp lại ở phòng 0 và phòng 1 chương 3 | Còn (nhỏ) |
| 7 | "Chưa đi lần nào" khi đã ✓ thắng | Còn với hồ sơ mẫu (`giua_game` có `ky_luc_phong` 0); sau một lần thắng thật ghi đúng "Xa nhất: phòng 20" | Chỉ do hồ sơ mẫu |
| 8 | Lời kết chỉ có chữ | Vẫn chỉ chữ (ảnh `13`) | Còn (nhỏ) |

## 4. Danh sách lỗi

| # | Mức | Lỗi | Sửa gợi ý | Ảnh |
|---|---|---|---|---|
| 1 | **thường** | **Bảng Hồi sinh nhận chạm ngay khi mở.** Hai lần (Mộc Tinh, Hồ Tinh) tôi chạm đúp giữa màn để Hóa Rồng đúng lúc chết; bảng hiện ra, cú chạm rơi vào **Thôi** (nút Thôi nằm ở y ≈ 332 logic, đúng giữa màn) → mất quyền hồi sinh, vào thẳng THUA. `src/ui/run_overlay.gd::_show_revive` dùng `_add_button` thường, không có `TapGuard` như màn thẻ / Miếu. | Cho ba nút Hồi sinh qua `TapGuard` (`ready_at` = lúc mở + 0,4–0,5 s, ngón đặt xuống trước lúc mở thì bỏ), giống `card_pick.gd`; thêm kịch bản chạm `cham_dup` đúng lúc chết → `kiem man_hinh` vẫn là `hoi_sinh`. | `11` |
| 2 | **thường** | **Rễ Quỷ trồi lên dưới chân rồi cắn chạm liên tục.** `don_tho.gd` (chui_dat): vòng đỏ 0,7 s dưới chân → trồi (25) → `contact_enabled = true` (dòng 327) khi vẫn đè lên người chơi → chạm 12 mỗi lần hết bất tử ngắn. Đứng yên tự đánh (cách chơi gốc) là mất 60–100 máu trong vài giây, không thấy nguồn trên màn. Đây là cái "độc ngấm" A thấy. Chết 2 lần vì nó (Ác Mộng, Long Châu). | Một trong: (a) Rễ Quỷ trồi lên **không** gây chạm thân trong lúc còn chồng lên người chơi (chỉ bật `contact_enabled` khi người chơi đã rời vòng `ban_kinh_troi`); (b) chạm trúng thì đẩy người chơi ra khỏi thân (như `lui_cham` của Ốc / Dơi); (c) trồi trúng thì Rễ Quỷ chui lại ngay. Màn THUA "chạm thân" sau một cú trồi nên ghi "trồi lên". | `12` |
| 3 | **thường** | **Ong Vò Vẽ kẹt sau khúc gỗ → phòng đứng ~45 s.** Phòng 2 chương 3 (sơ đồ có hai khúc gỗ chéo): một con Ong bay vòng không qua được khúc gỗ, cứ nháy + húc tại chỗ (log: `sfx_bao_truoc` → `sfx_huc` mỗi ~3 s suốt 40 s), lao của tôi trúng khúc gỗ. Phải tự đi vòng qua chướng ngại tới gần nó. `bay.gd` nhánh `vong_quanh`: VONG đi thẳng `move_circle_fast` tới điểm trên vòng, LAO bị chặn thì `_back_to_orbit` — không có nhánh gỡ kẹt như `STUCK_FLOW_STEPS` của kiểu bay khác. | Trong VONG: đứng yên quá ~1 s (vị trí không đổi) thì đi theo NavField (dòng chảy) về phía người chơi như nhánh `troi`; hoặc cho Ong (`bay: true`) bay qua khúc gỗ / vật thấp. Thêm test `do_quai_ket` cho `ong_vo_ve` trên các sơ đồ c3 có khúc gỗ. | `05` |
| 4 | **thường** | **Ngư Tinh không có mẹo riêng.** `assets/data/meo.json` › `trum` và `goi_y_trum` có Thuồng Luồng, Cáo Ba Đuôi, Hồ Tinh, Rết Tinh, Mộc Tinh — **thiếu Ngư Tinh** (trùm cuối chương 1, ai cũng gặp). Chết vì "há miệng" (hút 30–40 px/s rồi cắn 30) chỉ có "Đừng đứng sát quái — thả tay ở xa để tự đánh"; A chết vì "sóng quét" cũng chỉ có mẹo chung. | Thêm `trum.ngu_tinh` với `don`: `ha_mieng` ("Ngư Tinh há miệng là hút — chạy ngược ra xa bờ ngay khi thấy, đừng đứng trước miệng"), `song_quet` ("Sóng quét có một khe — chạy vào khe trước khi sóng tới"), `phun_nuoc`, `truon_bo`, `goi_ca`, `cham`; thêm `goi_y_trum.ngu_tinh`. Test: mọi `ten` đòn trong `assets/data/trum/*.json` có mẹo trong `meo.json`. | `06`, `07` |
| 5 | nhỏ | Phòng 0: bước "Chạm nhanh hai lần để Hóa Rồng" qua luôn khi tự đánh giết Ốc Con trong ~2 s (lỗi 2 của A, còn). | Giữ bước tới khi người chơi Hóa Rồng (Ốc Con không chết trước), hoặc chỉ qua bước khi có `sfx_hoa_rong`. | `04` |
| 6 | nhỏ | Hóa Rồng hạ cánh trên bờ, ngay trước miệng Ngư Tinh, đúng lúc vào pha có há miệng hút. | Điểm đáp ở trận Ngư Tinh tránh dải 48 px trước miệng (đã có `cach_diem_dap` cho trườn bò; thêm vùng miệng). | `06` |
| 7 | nhỏ | Dải hướng dẫn phòng 0 "Vào Biển Đông" đè lên người chơi khi đi gần cửa. | Dời dải xuống khi người chơi ở 1/3 trên của phòng (như dải mẹo trùm). | — |
| 8 | nhỏ | Vào cửa phải đẩy tiếp khi đã đứng trong khung (lỗi 6 của A, còn). | Nới vùng cửa 4–6 px. | — |
| 9 | nhỏ | Băng Hóa Rồng ở Rết Tinh ghi "quật Rết Tinh giữa sóng" — giữa rừng không có sóng. | Câu riêng cho chương 3 ("quật Rết Tinh giữa rừng"). | — |
| 10 | nhỏ | t6 "Bốn trống đồng cùng rền vang…" hiện cả khi người chơi thắng Mộc Tinh mà chưa từng phá giáp (tôi thắng ở pha 3 với 3/4 trống). | Chấp nhận được (tranh là truyện), hoặc đổi câu "Trống đồng rền vang…". | — |
| 11 | nhỏ | Làng: chạm chữ "Lò Đúc" không mở, phải chạm vào nhà. | Cho nhãn tên nhà là vùng chạm của nhà. | — |
| 12 | nhỏ | Lò Đúc: ô Long Châu đã mở được nhưng vẫn ghi "Thắng chương 3 (Thường) để mở". | Khi đủ điều kiện: "Đã thắng chương 3 — mở miễn phí". | — |
| 13 | nhỏ | Lời kết chỉ là chữ (lỗi 8 của A, còn). | Nền mờ t8 hoặc hình bọc trăm trứng. | `13` |
| 14 | nhỏ | Ác Mộng chương 3: Khỉ Ném có lúc nhảy tới điểm `h` sát ô P đầu phòng, cùng bầy Ong dồn vào người chơi trong 2–3 s đầu; số sát thương chồng lên che đòn. | Điểm `h` của Khỉ cách ô P ≥ 64 px; gom số sát thương nhận vào một số cộng dồn. | `09` |

## 5. Cái vui
- Mộc Tinh: chạy vòng bốn trống, trống sáng từng cái, cây nhổ gốc đuổi, triện "TRỪ YÊU" khi thắng.
- Long Châu: cầu nước tự tìm quái, cảm giác khác hẳn Lao — đúng kiểu phần thưởng làm muốn chơi lại chương 3.
- Màn THUA gần như luôn nói đúng đòn và cách né bằng tiếng Việt tự nhiên.
- Tranh t5–t8 đẹp, kết bằng gặp Âu Cơ và "Còn tiếp: Bọc trăm trứng".

## 6. Cái bực
- Mất quyền hồi sinh vì cú chạm đúp rơi vào nút Thôi — hai lần trong một buổi.
- Đứng yên đánh (đúng như game dạy) mà Rễ Quỷ dưới chân rút sạch máu.
- Một con Ong nấp sau khúc gỗ, phải đi tìm nó.

## 7. Ảnh (`bao-cao/anh-2026-10-29-choi-thu-tron-game-b/`)

| File | Là gì |
|---|---|
| `01-hanh-trang-man-chon-the.jpg` | Màn Hành Trang (hồ sơ `giua_game`): ba phép bậc Thường, không nút Đổi thẻ. |
| `02-luu-ve-lang-con-the-tiep-tuc.jpg` | Lưu và về Làng khi đang chờ Hành Trang → thẻ "Tiếp tục · Chương 3 · Phòng 1". |
| `03-chon-tay-khien-dat-phong1-choi-duoc.jpg` | Chạm tay Khiên Đất → phòng 1 Rừng Thiêng có quái, tự đánh. |
| `04-phong0-buoc-hoa-rong-oc-con-chet-ngay.jpg` | Phòng 0: "Chạm nhanh hai lần để Hóa Rồng" — Ốc Con chết ngay sau đó (lỗi 5). |
| `05-ong-vo-ve-ket-sau-khuc-go.jpg` | Phòng 2 chương 3: con Ong cuối kẹt trên khúc gỗ, lao của tôi chạm gỗ (lỗi 3). |
| `06-ngu-tinh-ha-mieng-hut-sat-bo.jpg` | Ngư Tinh pha 3: tôi bị hút sát miệng sau khi Hóa Rồng hạ cánh trên bờ. |
| `07-thua-ngu-tinh-ha-mieng-meo-chung.jpg` | THUA "Ngư Tinh (há miệng)" + mẹo chung (lỗi 4). |
| `08-ret-tinh-phun-doc-5-vien-hong.jpg` | Rết Tinh phun độc: 5 viên hồng, rõ trên nền rừng. |
| `09-ac-mong-c3-quai-don-quanh-nguoi.jpg` | Ác Mộng chương 3: Khỉ + bầy Ong + số chồng quanh người chơi. |
| `10-moc-tinh-canh-quet-trong-3-4.jpg` | Mộc Tinh: dải đỏ kẻ sọc cành quét, "Trống 3/4". |
| `11-thua-moc-tinh-cham-dup-trung-nut-thoi.jpg` | THUA Mộc Tinh (mưa lá) — bảng Hồi sinh đã bị chạm đúp bấm Thôi (lỗi 1). |
| `12-thua-re-quy-cham-than-dung-yen.jpg` | THUA phòng 2 chương 3 với Long Châu: "Rễ Quỷ (chạm thân)" (lỗi 2). |
| `13-loi-ket.jpg` | Lời kết sau t6–t8. |
| `14-lo-duc-long-chau-mo.jpg` | Lò Đúc sau khi thắng chương 3: Long Châu cấp 1. |
