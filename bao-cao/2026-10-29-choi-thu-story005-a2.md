# Chơi thử story-005 (chương 2 "Long Biên (đêm)") lượt 2 — người chơi A (29/10/2026)

Người chơi: agent chơi thử độc lập (không viết mã), vai người 20 tuổi chơi giải trí, giống lượt 1
(`bao-cao/2026-10-29-choi-thu-story005-a.md`, 7 / 6 / 6). Chấm theo phiếu docs/07 §9.7.

**Máy: Pixel 3 thật qua USB (Android 12, 1080 × 2160).** Build + cài APK từ HEAD `76914e6` một lần (`pixel3.sh choi`, export 14 s,
APK debug vẫn 203 MB), các lần sau dùng `chay`. Không mở cửa sổ Godot nào trên Mac (lượt này không chạy cả headless).
Giữ máy bằng `giu nguoi-a 60` lúc 02:58, trả bằng `tha nguoi-a` lúc ~03:30. Lúc nhận máy: CPU 38,6 °C, `throttle=0`; lúc trả: 53,9 °C,
`throttle=3`. Chạm tay vẫn là `adb input` từng lệnh (trễ ≈ 0,4 s mỗi lệnh + 1–2 s chụp/xem), nên né theo phản xạ gần như không làm được.
Không nghe tiếng (đọc dòng `AM` trong log), không đo rung. Ảnh: `bao-cao/anh-2026-10-29-choi-thu-story005-a2/` (12 ảnh).
Video và log nằm trong scratchpad, không đưa vào repo.

## Đã chơi những gì

| Lượt | Cờ (đều có `--ngon-ngu=vi`; `vong1_day` = `--ho-so=res://tests/ho_so/vong1_day.json`) | Nội dung |
|---|---|---|
| 1 | `--chuong=2 vong1_day --het-sau=0 --seed=1` | **Chơi tay** phòng 1 → 2 (Đường Làng Đêm, Cầu Tre): Cáo Lửa, Dơi Đêm. |
| 2 | `--phong=20 --the-tu-dong vong1_day --het-sau=0 --seed=8` | **Chơi tay Hồ Tinh** (18 thẻ tự chọn, như lượt 1): **thua ở 0:34**, màn THUA "Hồ Tinh (móng vuốt)". |
| 3 | kịch bản `trum_ho_tinh.txt` (cờ docs/TESTING.md) + quay 145 s | Mọi dòng `KIỂM` đúng tới pha 3 (`nuoc:2`); ảnh pha 3 có nước; xem khung 4 hình/giây lúc nước dâng. |
| 4 | `--phong=20 --the-tu-dong --tu-dong=gioi vong1_day --het-sau=0 --seed=3`, quay 180 s | **Bot giỏi hạ Hồ Tinh đủ 3 pha tới hết** (2:34, không mất máu), Hóa Rồng "quật Hồ Tinh giữa sóng", màn THẮNG. |
| 5 | `--chuong=2 vong1_day --het-sau=0 --tu-dong=trung_binh --seed=2` | Bot cả lượt: **chết phòng 9 lúc 2:38**, "Ma Trơi (bắn quạt)". |
| 6 | như trên `--seed=1` (cùng seed bot lượt 1) | Bot cả lượt: Miếu 1:10, **Cáo Ba Đuôi 2:49 → hạ 3:51**, Miếu 5:37, **chết phòng 17 lúc 6:20**, "Ma Trơi (bắn quạt)" (lượt 1: phòng 17, 6:37). |
| 7 | `--phong=7 --do-kho=ac_mong --bat-tu`, seed 1/2/3; `--phong=3/4/6/8 --seed=4` cùng cờ | **Ác Mộng**: xem 7 sơ đồ; phòng 3 seed 4 có **bẫy kẹp + ô bùn**. Cùng N khác seed giờ ra sơ đồ khác nhau. |
| 8 | kịch bản `cong_lang.txt --seed=10 --chuong=2 --phong=4 --bat-tu`; rồi `--phong=4 --seed=10 --bat-tu` không kịch bản | **Cống làng**: mọi `KIỂM` đúng (`cong:3` → `vo`, `cham:2/2 toc_danh:1.20`); chụp nhanh 6 khung lúc vào phòng xem lóe sáng + gợi ý. |
| 9 | `--chuong=2 --seed=7 --phong=6` (chơi thường, lưu được) → Tạm dừng › Lưu và về Làng → Làng › Bỏ lượt (2 bước) → Về Làng | **Bỏ lượt ở Làng**: thẻ "Tiếp tục" **biến mất**; xem Thư Tịch. |
| 10 | `--phong=20 --the-tu-dong --tu-dong=gioi --do-kho=ac_mong --seed=3`, quay 100 s | **Hồ Tinh Ác Mộng** tới đầu pha 2. |
| 11 | `--phong=12 --the-tu-dong vong1_day --het-sau=0 --seed=5` | Đứng yên tay ở phòng 12 xem độ dốc: sạch phòng nhưng 144 → 34 máu. |

Log 4 lượt dài (2, 4, 5, 6) lưu lại và đọc hết: **0 `SCRIPT ERROR` / `E/godot` / `F/DEBUG` / ANR**, không crash. Không app khác nhảy lên trước.

## Lượt 1 → lượt 2

| # lượt 1 | Lỗi lượt 1 | Lượt 2 thấy gì | Kết quả |
|---|---|---|---|
| 1 (thường, sát chặn) | Pha 3 Hồ Tinh: nước dâng không vẽ | **Có nước**: hai cột xanh xám có sóng nhỏ ở hai mép ngay khi vào pha 3, rộng dần ra 2–3 cột mỗi bên (ảnh `03`, `05`). Khung 4 hình/giây lúc chuyển pha: một khung chớp sáng cả phòng rồi cột mép hiện vạch sáng mảnh trước khi đầy (báo trước có, nhưng ngắn và mờ). Gợi ý pha 3 "Đứng trong nước đánh nhanh hơn — dụ Hồ Tinh xuống nước…" có (ảnh `04`). | **Đã sửa.** Còn nhỏ: màu nước nhạt, gần màu sàn ở Ác Mộng; vạch báo trước cột kế rất mảnh. |
| 2 (thường) | Màn THUA in mã thô, mẹo không khớp đòn | "Bị hạ bởi: **Hồ Tinh (móng vuốt)**" + "Giỏ vuốt là 5 vạch mảnh chỉ đường 5 viên — đứng vào khe giữa hai vạch hoặc ra ngoài quạt." (ảnh `02`); "**Ma Trơi (bắn quạt)**" + "thấy vòng xanh thì tránh xa, kéo ngang lách giữa hai viên" (ảnh `07`). | **Đã sửa.** Mẹo khớp đòn, nói được phải né thế nào. |
| 3 (thường) | Bỏ lượt ở Làng không xóa lượt dở | Lưu và về Làng → "Tiếp tục · Chương 2 · Phòng 6" → Bỏ lượt → "Chắc chắn bỏ lượt" → màn BỎ LƯỢT → Về Làng: **thẻ Tiếp tục mất**, "Lên đường" mở (ảnh `11`). | **Đã sửa.** Nhỏ: lúc bỏ, màn BỎ LƯỢT hiện đè lên cảnh phòng 6 vừa tải (thấy "Phòng 6/10" phía sau) — hơi lạ nhưng vô hại. |
| 4 (nhỏ) | Bẫy kẹp giống vỏ sò; ô bùn như bóng ao | Bẫy: vòng răng **trắng**, tâm đỏ, viền sáng — nhìn là biết bẫy, không còn giống đồ nhặt. Ô bùn: khung đứt nét + hoa văn sậy/bọt, khác hẳn ao (ảnh `08`, Ác Mộng). | **Đã sửa.** |
| 5 (nhỏ) | Cống không gợi ý bắn được | Cửa cống giờ là khung gỗ có viền, có **vệt sáng quét chéo** và giọt nước (ảnh `09`, phóng to thấy rõ). Gợi ý chữ "Bắn vỡ cống…" **không thấy**: vào thẳng `--phong=4` thì gợi ý "Đứng sau đá để chặn đạn" hiện trước, phòng sạch sau ~2,5 s nên gợi ý cống chưa kịp lên. | **Phần lớn đã sửa.** Gợi ý chữ: KHÔNG ĐÁNH GIÁ được (người chơi thật đi từ phòng 1 sẽ thấy "sau đá" trước ở phòng 1–2, nên có lẽ không gặp). |
| 6 (nhỏ, cần xác nhận) | Thư Tịch Hồ Ly / Yêu Binh / Hồ Tinh, tranh t4 không mở | Tay mình không thắng được Hồ Tinh (lượt bot không lưu theo thiết kế). Thư Tịch: Quái 5/15, Trùm phụ 1/3 (Cáo Ba Đuôi), Trùm 1/3 (Ngư Tinh) (ảnh trong scratchpad). Màn thua tay ghi "Thư Tịch mới: Cáo Lửa". | **KHÔNG ĐÁNH GIÁ** lại được. |
| 7 (nhỏ) | Phòng 1–9 quá dễ, dốc đứng từ 12 | Vẫn vậy: phòng 1 đứng yên sạch ~8 s, phòng 2 ~4 s (tay, mất 16 máu); phòng 12 đứng yên sạch nhưng **144 → 34 máu** (ảnh `12`). Nhưng bot trung bình seed 2 lại chết ngay **phòng 9** (2:38), seed 1 chết phòng 17. | **Chưa đổi** (có thể là ý đồ cân bằng; 300 lượt thắng 32,3% theo commit). |
| 8 (nhỏ) | Hồ Tinh đứng ì ở mép trong nước | Bot giỏi pha 3: trùm chạy khắp phòng, vồ nhiều hướng, vào cả vùng giữa; không thấy đứng ì (video 180 s). | **Đã sửa.** |
| 9 (nhỏ) | Tải 6–11 s, APK 203 MB | Máy nguội (`throttle=0`): màn "đang in…" ~7–8 s mỗi lần mở; APK vẫn 203 MB. | **Chưa đổi** (ngoài phạm vi lượt sửa). |
| 10 (nhỏ, công cụ) | `--phong=N` cùng seed ra cùng sơ đồ | `--phong=7` seed 1/2/3 ra 3 sơ đồ khác nhau; seed 4 phòng 3/4/6/8 ra 4 sơ đồ khác nhau. | **Đã sửa.** |

Các sửa khác trong `76914e6` đã xem: lửa cáo giờ là viên hồng lõi to có vành (ảnh `03`, `05`), không lẫn với giáo vàng của mình;
vạch vồ đỏ dài có mũi tên (ảnh `03`, `05`); Ma Trơi có quầng ngọc (ảnh `07`, `09`); Tinh Anh viền son ở Ác Mộng.
"Hết bản thử — <trùm> đã bị trừ" chỉ hiện khi chạy với `--het-sau` (đọc `run_overlay.gd`); các lượt mình đều `--het-sau=0` nên chỉ thấy
"THẮNG" — đúng ý đồ. Gợi ý mở đầu trận Hồ Tinh: không bắt được trong ảnh lúc 10 s của lượt tay (có thể đã qua) — chưa đánh giá.

## Điểm (phiếu docs/07 §9.7)

| Mục | Lượt 1 | Lượt 2 | Lý do |
|---|---|---|---|
| **Đã tay** | 7 | **7** | Giữ nguyên: số nổi, khung chí mạng, "Né!", Hóa Rồng "quật Hồ Tinh giữa sóng", Trừ Yêu, nước pha 3 giờ cho trận cuối một cao trào nhìn thấy được. Chưa 8: phòng 1–4 đứng yên vẫn sạch trong vài giây; không chấm được rung, tiếng, ngón thật. |
| **Đọc được** | 6 | **7** | Nước pha 3 có hình; bẫy kẹp, ô bùn, cống đều đọc được; lửa cáo hồng to nổi trên nền tím và cả Ác Mộng; vạch vồ dài có mũi tên. Mọi đạn và vạch báo trước mình gặp đều đọc được. Trừ nhẹ: vạch báo trước cột nước kế tiếp rất mảnh; khung gợi ý ở đỉnh phòng **che mất trùm** khi trùm ở hàng trên (ảnh `04`). |
| **Công bằng khi chết** | 6 | **7** | Mỗi lần chết đều chỉ ra đòn nào (tên tiếng Việt) và mẹo né đúng đòn đó (ảnh `02`, `07`). Trận tay Hồ Tinh 0:34: 10 cú trúng, log cho thấy mỗi cú đi sau `sfx_bao_truoc` ~0,6–1 s — có báo trước, mình thua vì trễ adb chứ không phải vì không biết. Chưa 8: màn thua chỉ nói đòn cuối; bot chết 2/2 lượt vì Ma Trơi bắn quạt ở phòng muộn, người chơi mới có thể thấy đòn này "đến từ đâu không biết" khi Ma Trơi vừa hiện ra. |

**Kết luận theo §9.7: ĐẠT** — 7 / 7 / 7, **0 lỗi chặn** (vừa đủ ngưỡng).
Chưa đánh giá: tiếng thật, rung, tranh t3/t4, trang Thư Tịch Hồ Tinh khi thắng tay, gợi ý chữ cống, lồng chim, Rìu Xéo bằng tay.

**Nhịp phòng (bot trung bình, `vong1_day`):** seed 1 — Miếu 1:10, vào Cáo Ba Đuôi 2:49, hạ sau ~62 s, Miếu 5:37, chết phòng 17
lúc 6:20 (89 quái hạ); seed 2 — chết phòng 9 lúc 2:38 (29 quái). Hồ Tinh bot giỏi 18 thẻ: pha 2 ở 0:46, pha 3 ở 1:48, hạ 2:33.
Đổi cảnh vẫn tốt; từ phòng 12 toàn tinh anh, phòng dài và đông.

**Độ khó cảm nhận:** đầu chương vẫn **quá dễ** với `vong1_day` (đứng yên sạch phòng 1–2), rồi **dốc đứng** ở phòng 12 (đứng yên mất 110 máu
một phòng). Hồ Tinh tay (trễ adb) thua nhanh hơn lượt 1 (0:34 so với 1:39, cùng seed 8; phần lớn do lượt này mình đứng gần trùm hơn và trễ adb);
bot giỏi thắng không mất máu cả ở Thường lẫn tới pha 2 Ác Mộng. Ác Mộng: nền tối hơn, đạn hồng/chanh vẫn nổi.

## Danh sách lỗi còn lại

| # | Mức | Lỗi | Gợi ý sửa | Ảnh |
|---|---|---|---|---|
| 1 | nhỏ | Khung gợi ý dài 3 dòng ở đỉnh phòng **che trùm** khi trùm đứng hàng trên (pha 3 Hồ Tinh, ảnh `04`); ở Ác Mộng gợi ý pha 2 "Bản thật có lửa cáo sau lưng…" hiện **lúc bản giả đã tan hết** (xếp hàng sau dải "Hồ Tinh nổi giận!"), nên nói chuyện đã qua (ảnh `10`). | Gợi ý trùm hiện ở dải đáy (trên nền đá thừa y > 460) hoặc mờ 50% khi trùm ở dưới khung; gợi ý pha 2 chen trước dải tên pha, hoặc bỏ nếu `trum_gia = 0`. | `04`, `10` |
| 2 | nhỏ | Báo trước cột nước kế tiếp 0,5 s chỉ là vạch sáng mảnh; nước pha 3 màu xám xanh nhạt, ở Ác Mộng gần màu sàn. | Ô sắp ngập: khung đứt nét xanh như ô lau sắp cháy (đã rất đọc được); nước thêm bọt viền trắng đậm hơn. | `03`, `05` |
| 3 | nhỏ | Thứ tự chữ pha 3: nước đã dâng trong lúc dải "Hồ Tinh nổi giận!", câu "Long Quân dâng nước phá hang!" tới sau. | Đổi thứ tự hai dải hoặc cho nước dâng sau câu "Long Quân…". | — |
| 4 | nhỏ | Gợi ý chữ cống bị gợi ý "sau đá" chiếm chỗ khi vào thẳng phòng có cống, phòng sạch trước khi tới lượt. | Gợi ý theo ngữ cảnh (cống) ưu tiên hơn gợi ý chung (sau đá), hoặc giữ hàng chờ sang phòng sau. | `09` |
| 5 | nhỏ | Đường cong độ khó: phòng 1–4 đứng yên vẫn sạch; phòng 12 đứng yên mất 110/144 máu. Ma Trơi bắn quạt là nguyên nhân chết của bot cả 2 lượt (phòng 9 và 17). | Như lượt 1 (thêm ít quái cấp 2 ở 6–9) hoặc ghi là ý đồ; xem Ma Trơi tinh anh ở phòng muộn có cần thêm 0,2 s hiện hình trước khi bắn. | `07`, `12` |
| 6 | nhỏ | Bỏ lượt ở Làng: màn BỎ LƯỢT hiện đè lên cảnh phòng vừa tải ("Phòng 6/10" phía sau). | Bỏ lượt từ Làng không cần dựng cảnh phòng; hiện màn kết quả trên nền Làng. | — |
| 7 | nhỏ | Tải 7–8 s ngay cả khi máy nguội; APK debug 203 MB (07 §10: ≤ 80 MB bản phát hành). | Như lượt 1: đo bản release, tìm tài nguyên chương 2 nặng. | — |
| 8 | (chưa đánh giá) | Thư Tịch Hồ Tinh / Hồ Ly / Yêu Binh và tranh t4 khi thắng tay chương 2. | Cần một lượt tay thật thắng Hồ Tinh (ngón thật, không adb) hoặc kịch bản không cờ bot. | — |

## Cái vui
- Pha 3 Hồ Tinh giờ có nước thật, rộng dần, cộng Hóa Rồng "quật Hồ Tinh giữa sóng" — trận cuối có cao trào.
- Màn thua nói đúng đòn và cách né bằng tiếng Việt dễ hiểu.
- Bẫy kẹp răng trắng nhìn là sợ, ô bùn có hoa văn sậy — không còn đoán mò.
- Cửa cống có vệt sáng quét: nhìn là muốn bắn thử.

## Cái bực
- Khung gợi ý che trùm ở đỉnh phòng.
- Đầu chương vẫn đứng yên là thắng, phòng 12 thì đứng yên gần chết.
- Tay qua adb vẫn không né kịp vuốt Hồ Tinh (lỗi công cụ, không phải game).

## Ảnh

| File | Là gì |
|---|---|
| `01-tay-phong2-cau-tre-cao-lua.jpg` | Chơi tay phòng 2 Cầu Tre: Cáo Lửa, Dơi Đêm, giáo của mình. |
| `02-tay-ho-tinh-thua-mong-vuot-meo.jpg` | Thua tay Hồ Tinh 0:34: "Hồ Tinh (móng vuốt)" + mẹo né riêng đòn. |
| `03-kich-ban-ho-tinh-pha3-nuoc-dang-vach-vo.jpg` | Kịch bản `trum_ho_tinh`, pha 3: hai cột nước hai mép, vạch vồ đỏ, lửa cáo hồng. |
| `04-ho-tinh-pha3-goi-y-nuoc-che-trum.jpg` | Bot giỏi, đầu pha 3: gợi ý nước — khung che trùm ở trên (lỗi 1). |
| `05-ho-tinh-pha3-nuoc-rong-vach-vo-nhieu.jpg` | Cuối pha 3: nước rộng 2–3 cột mỗi bên, vồ nhiều vạch có mũi tên. |
| `06-ho-tinh-thang.jpg` | Màn THẮNG chương 2 (2:34, 12 quái). |
| `07-bot-thua-phong9-ma-troi-ban-quat.jpg` | Bot trung bình seed 2 chết phòng 9: "Ma Trơi (bắn quạt)" + mẹo. |
| `08-ac-mong-bay-kep-rang-trang-o-bun.jpg` | Ác Mộng phòng 3: bẫy kẹp răng trắng, ô bùn đứt nét có sậy. |
| `09-cong-lang-loe-sang-goi-y-sau-da.jpg` | Phòng cống làng: cửa cống gỗ (vệt sáng), gợi ý "Đứng sau đá" thay vì gợi ý cống (lỗi 4). |
| `10-ac-mong-ho-tinh-goi-y-pha2-tre.jpg` | Hồ Tinh Ác Mộng: gợi ý pha 2 hiện khi chỉ còn bản thật (lỗi 1). |
| `11-lang-sau-bo-luot-het-tiep-tuc.jpg` | Làng sau Bỏ lượt: không còn thẻ Tiếp tục (lỗi 3 lượt 1 đã sửa). |
| `12-phong12-dung-yen-con-34-144.jpg` | Phòng 12 đứng yên: sạch phòng nhưng còn 34/144 máu (lỗi 5). |
