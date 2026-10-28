# Chơi thử story-001 — người chơi A, lượt 4 (28/10/2026)

Người chơi: agent chơi thử độc lập (không viết mã), cùng vai lượt 1–3: người 20 tuổi, mở game lần đầu. So với
`bao-cao/2026-10-27-choi-thu-story001-a.md` (6 / 6 / 6), `-a2.md` (6 / 7 / 6), `-a3.md` (7 / 7 / 7, trên cửa sổ Mac).

**Máy: Pixel 3 thật qua USB (Android 12, 1080 × 2160), APK lượt 4 (commit `e97ea0c`) đã cài sẵn.** Không build lại, không mở cửa sổ
Godot trên Mac. Dùng `pixel3.sh` của worktree sạch (`chay`, `doi`, `lay_anh`, `cham`, `vuot`, `anh`, `quay`, `log`), giữ máy bằng
`giu nguoi-a` (07:43) và trả bằng `tha nguoi-a` (08:09). Lúc nhận máy: CPU 49,7 °C, `throttle=2` (máy còn nóng từ người chơi B).
Chạm tay thật = `adb input swipe/tap` gọi từng lệnh (mỗi lệnh trễ ≈ 0,4 s, nên né "theo phản xạ" không chấm được như ngón thật).
Không nghe được tiếng (chấm tiếng qua dòng `AM` trong log). Rung máy: không đo được.
Ảnh: `bao-cao/anh-2026-10-28-choi-thu-story001-a4/` (11 ảnh). Kịch bản chạm của mình nằm ngoài repo (scratchpad).

## Đã chơi những gì

| Lượt | Cờ | Nội dung |
|---|---|---|
| 1 | `--moi --menu` + `quay` từ màn hình chính | Mở app nguội: đo màn đen / giấy dó. Không `--ngon-ngu` → game ra tiếng Anh (máy để tiếng Anh). |
| 2 | `--moi --luot-dau --seed=7` + kịch bản `meo1` (đứng yên, `kiem huong_dan`, 5 ảnh) | Mẹo phòng 1 đứng bao lâu. |
| 3 | `--moi --luot-dau --seed=7` + **chạm tay qua adb** (vuot / cham) | Phòng 1 → thẻ → cửa → phòng 2 → thẻ → cửa → phòng 3 → thẻ. |
| 4 | `--seed=5/3/11 --long-khi=100 --phong=10 --the-tu-dong` + kịch bản `rong_trum` / `rong_trum2` | Hóa Rồng ở phòng Thuồng Luồng: rồng chồng lên trùm, chỗ đáp, vòng nước, sóng có tới trùm không, trùm có bắn ngay không. |
| 5 | `--seed=3 --long-khi=100 --phong=7 --the-tu-dong` + kịch bản `rong_thuong` | Cú Đáp Rồng ở phòng thường: đẩy quái 24 px. |
| 6 | `--seed=5` + `ne_sat` (bỏ dòng `anh`) + `quay` | Vòng quanh chữ "Né!" ở mật độ điểm ảnh điện thoại. |
| 7 | `--seed=2 --phong=10 --the-tu-dong --tu-dong=de --do-kho=ac_mong` | Bot dễ chết ở Thuồng Luồng Ác Mộng: màn THUA. |
| 8 | `--moi --luot-dau --seed=7 --tu-dong=trung_binh` + `quay 175` | Lượt đầu trọn vẹn: phòng 1 → 10, **thắng Thuồng Luồng ở 3:32**. |
| 9 | 18 lần `--tu-dong=hoan_hao --bat-tu --cho= --anh=` ở phòng 10 và 20 | Ảnh "đọc được" cho story 002 AC6 (mục cuối). |

Log: **0 `SCRIPT ERROR` / `E/godot`** trong mọi lần chạy; không crash, không ANR.

## Thay đổi lượt 4 + tiêu chí story 001: có thấy không, có giúp không

| # | Mục | Thấy không | Có giúp không | Ảnh |
|---|---|---|---|---|
| 1 | Mở app không còn màn đen 6–7 s | **Có.** Video 10 khung/s: chạm biểu tượng → **đen ≈ 1,4 s** → tờ giấy dó có triện "LẠC LONG QUÂN · Trừ Yêu", chữ "đang in…" **≈ 3,0 s** → phòng 1. Từ chạm tới chơi được ≈ 4,7 s (máy nóng, `throttle=2`). | **Có.** Biết ngay app đang mở; 1,4 s đen là mức bình thường của Android. | `01-…` |
| 2 | Mẹo phòng 1 đứng 5 s | **Có.** "Thả tay là phóng lao. Kéo để chạy, né đạn hồng." còn ở giây 0,5 / 2,5 / 4,5; giây 5,5 đổi sang "Đứng sau đá để chặn đạn". | **Có.** Lượt 3 chỉ 2,5 s; giờ đọc kịp hai câu. Phòng 1 vẫn sạch sau ≈ 6–7 s nếu đứng yên (mất 12 máu khi đứng yên — tốt, dạy phải né). | `02-…` |
| 3 | Sóng Cú Đáp Rồng tới trùm (bán kính 120) | **Không thấy rõ.** 3 lần đáp (seed 5, 11; seed 3 kiểm hụt mốc) đều đáp ở (120, 376) — dưới đáy hồ, còn đầu Thuồng Luồng ở nửa trên hồ (cách ~250 px). Máu trùm tụt 14 đúng lúc đáp ở seed 11 (có thể là sóng), nhưng trên màn chỉ có số nhỏ "2"/"3" quanh đầu trùm, không có số to như ở phòng thường. | **Chưa.** Người chơi không cảm được "cú chốt" lên trùm — xem lỗi 1. | `04-…`, `05-…` |
| 4 | Sóng đẩy quái thường 24 px | **Có.** Phòng 7: số **40 / 40 / 30** khung đỏ to, nổ vàng, vòng nước lớn, 5 quái → 3; tôm và sứa còn sống bị đẩy ra khỏi chỗ đáp. Máu 100/100. | **Có, đã tay.** Đây là khoảnh khắc thích nhất buổi chơi. | `06-…` |
| 5 | Vòng nước khi đáp to / lâu hơn | **Có.** Vòng xanh nước rõ, rộng gần nửa bề ngang phòng, thấy trên cả ảnh 50%. Lượt 3 mình chê "đọc như nổ vàng" — giờ hết. | **Có.** | `05-…`, `06-…` |
| 6 | Vòng quanh "Né!" to / lâu hơn | **Có.** Chữ "Né!" ngọc viền mực rất rõ ở mật độ điện thoại; vòng ngọc quanh người thấy được ở 1–2 khung 8 khung/s (lượt 3: gần như không thấy). | **Có.** | `07-…` |
| 7 | Long Quân đủ màu, viền nghệ khi chồng lên trùm | **Có.** Lúc là rồng: rồng xanh vẽ đè lên thân/đầu Thuồng Luồng. Đi bộ sát / chồng vào đầu trùm: Long Quân giữ đủ màu, có viền nghệ, vạch son đỏ vẽ đè lên vẫn nhìn ra người. | **Có.** Không lần nào mất dấu nhân vật. | `04-…`, `08-…` |
| 8 | Chỗ đáp xa đầu trùm | **Có.** Mọi lần đáp ở (120, 376): dưới hồ, xa đầu trùm ≫ 96 px, không ở góc kẹt; bất tử nhấp nháy sau khi đáp (máu 120/120 rồi 100/100 không đổi tới hết bất tử). | **Có.** | `04-…`, `05-…` |
| 9 | Trùm không bắn `boi_vong` ngay sau khi đáp gần đầu | **Đạt theo nghĩa đen** (đầu trùm chưa bao giờ trong 80 px quanh chỗ đáp, không thấy `boi_vong`). Nhưng seed 5: **0,25 s sau khi đáp**, Thuồng Luồng đã kéo **vạch son** (đòn phun nước) đúng vào chỗ đáp; đòn rơi trong lúc bất tử nên không mất máu. | Không hại, nhưng nhìn hơi "trùm chực sẵn" — lỗi 3. | `04-…` hàng 2 |

## Âm thanh (theo log `AM`, docs/02 §12)

Lượt bot trung bình: `nh_c1` từ 0 s, `sfx_cua_mo` đúng mỗi lần sạch phòng (6,3 / 22,0 / 39,1 / 52,7 / 57,6 / 71,9 / 97,2 / 124,6 / 143,7 s),
`sfx_ne` 13 lần, `sfx_tinh_anh_chet` khi hạ tinh anh, `nh_trum` + `sfx_trum_gam` lúc vào trùm (148,5 s), `sfx_trum_chet` 212,0 s. Trận chết
Ác Mộng: `sfx_bao_truoc` → `sfx_song_quet` → chuỗi `sfx_dan_dich` → `sfx_nguoi_trung` đúng thứ tự. Không nghe được tiếng thật.

## Điểm (phiếu docs/07 §9.7)

| Mục | Lượt 1 | Lượt 2 | Lượt 3 (Mac) | **Lượt 4 (Pixel 3)** | Lý do |
|---|---|---|---|---|---|
| **Đã tay** | 6 | 6 | 7 | **7** | Trên điện thoại: "Né!" + vòng ngọc rõ; Cú Đáp Rồng ở phòng thường có cao trào thật (40/40/30, nổ, vòng nước, quái văng ra). Chạm adb: kéo là chạy ngay, thả là đứng ném ngay, chạm thẻ nhận ngay. Chưa 8: Cú Đáp Rồng ở phòng trùm không thấy trúng trùm (đoạn kết rồng ở trận quan trọng nhất lại nhạt); không chấm được rung, tiếng, né bằng ngón thật. |
| **Đọc được** | 6 | 7 | 7 | **8** | Đạn hồng/chanh, vạch son, vòng báo nổ đọc được ở mật độ Pixel 3, kể cả khi vạch đè lên người; 10/10 ảnh trận trùm ĐẠT `kiem_doc_duoc.py` ở 50%. Mẹo phòng 1 đủ lâu. Nhân vật không bao giờ lẫn vào trùm. Trừ điểm: lối đi thẳng lên cửa phòng 1 và 2 vẫn bị đá / lưới chặn (3 lần kẹt trong lượt tay). |
| **Công bằng khi chết** | 6 | 6 | 7 | **7** | Màn THUA Ác Mộng: "Bị hạ bởi: Thuồng Luồng (phun nước) — Ba vạch đỏ là ba tia nước — đứng giữa hai vạch." Chỉ đúng đòn và cách né. Đáp rồng an toàn (bất tử che đòn vạch son tới ngay sau). Chưa 8: phòng 3 tay mình mất 21 máu trong ~6 s mà không chỉ được viên nào (có phần do trễ adb). |

**Kết luận theo §9.7: ĐẠT** — 7 / 8 / 7, cả ba ≥ 7, **0 lỗi chặn**. Lần này chấm trên Pixel 3 thật nên bỏ chữ "tạm" của lượt 3.
Phần chưa đánh giá: rung 15/30 ms, tiếng thật, cảm giác ngón tay người thật (adb không thay được).

**Nhịp phòng (bot trung bình, seed 7, lượt đầu):** phòng 1 6,3 s · phòng 2 15,7 s · phòng 3 17,1 s · phòng 4 13,6 s · Miếu ~5 s ·
phòng 6 14,3 s · phòng 7 25,3 s · phòng 8 (hang) 27,4 s · phòng 9 19,2 s · vào Thuồng Luồng 2:28, hạ ở 3:32 (64 s trận trùm).
Phòng 2–9 đều, đổi cảnh tốt (bãi cát → xác thuyền → hang cột đá → bậc thang đá). Phòng 1 vẫn ngắn nhưng nay mẹo đủ thời gian đọc.

**Độ khó cảm nhận:** vừa với lượt đầu. Chơi tay phòng 1–2 mất 6 máu, phòng 3 mất 21 (né bằng adb trễ). Bot trung bình thắng
lượt đầu; bot dễ thua Thuồng Luồng Ác Mộng ở 1:27 — đúng là Ác Mộng.

## Danh sách lỗi

| # | Mức | Lỗi | Ảnh |
|---|---|---|---|
| 1 | **thường** | Cú Đáp Rồng ở phòng Thuồng Luồng không thấy trúng trùm. Chỗ đáp luôn (120, 376) dưới đáy hồ (luật ≥ 96 px đầu + ≥ 48 px hồ) trong khi đầu trùm ở nửa trên hồ; bán kính 120 không tới đầu, chỉ có thể tới đốt thân gần đáy hồ. Seed 11 máu trùm −14 lúc đáp (số nhỏ, không nổi), seed 5 không thấy gì. Người chơi thấy vòng nước to nhưng trùm "không hề hấn". Gợi ý: luôn cho sóng chạm đốt gần nhất, hoặc số sát thương sóng lên trùm hiện to/khung đỏ như ở phòng thường. | `04-…`, `05-…` |
| 2 | nhỏ | Lối thẳng lên cửa vẫn bị chặn: phòng 1 kéo thẳng lên từ ô P đứng lại dưới tảng đá giữa phòng (lỗi lượt 3 còn); phòng 2 kẹt sau lưới rồi sau tảng đá trên phải (2 lần). Không trượt dọc mép vật cản nên phải kéo chéo nhiều lần. | `03-…` |
| 3 | nhỏ | Seed 5: 0,25 s sau khi đáp, Thuồng Luồng kéo vạch son ngay vào chỗ đáp. Không gây sát thương (bất tử) và không phải `boi_vong`, nên tiêu chí story 001 vẫn đạt, nhưng cảm giác là trùm chờ sẵn ở chỗ đáp. | `04-…` hàng 2 |
| 4 | nhỏ | Phòng 7 sau Cú Đáp Rồng ≈ 1,1 s: vòng báo nổ đỏ của Sứa Lửa phủ ngay chỗ người vừa đáp (còn bất tử, không mất máu). Đẩy 24 px chưa đủ xa cho sứa nổ tỏa. | `06-…` ảnh 4 |
| 5 | nhỏ | Ngư Tinh (phòng 20, bot hoàn hảo 18 thẻ) bắn ít: 9/14 khoảnh khắc chụp ngẫu nhiên có 0 viên đạn địch trên màn — phải chụp lại nhiều lần mới đủ 5 ảnh có đạn cho AC6. Có thể là ý đồ (trùm cận chiến), ghi lại để người thiết kế biết. | `10-…` |
| 6 | nhỏ (công cụ) | Lệnh `anh` trong kịch bản làm game đứng 2–4 s trên Pixel 3 (thời gian thật giữa hai dòng `kiem` cách `cho 2.0` là 4–5 s); `quay 170` dừng ở 98 s và không kéo file về (file còn ở `/sdcard/llq_quay_97223.mp4`, mình đã kéo tay rồi xóa). | — |
| 7 | nhỏ | Mở app ở máy để tiếng Anh: game ra tiếng Anh (đúng theo ngôn ngữ máy). Nhắc lại vì mọi báo cáo khác dùng `--ngon-ngu=vi`. | `01-…` |

Lỗi lượt 3 đã hết: lỗi 1 (mẹo phòng 1 chỉ 2,5 s — giờ 5 s), lỗi 3 (vòng nước mờ), lỗi 5 (vòng "Né!" không thấy). Lỗi 2 (đường ra
cửa) còn. Lỗi 6 (mô tả Nảy Tường) còn y nguyên ("Đạn nảy tường 2 lần (lần 2: 3), mỗi lần +1"). Lỗi 4 (tiếng Chiêng Đồng) chưa nghe được.

## Cái vui
- Cú Đáp Rồng ở phòng thường: 40 / 40 / 30, nổ vàng, vòng nước, quái văng ra — đã tay thật.
- Mở app thấy ngay tờ giấy dó có triện, không còn đen dài.
- "Né!" ngọc + vòng ngọc rõ trên điện thoại.
- Màn THUA nói đúng đòn và cách né ("đứng giữa hai vạch").

## Cái bực
- Đáp rồng ở trận trùm không thấy đánh trúng trùm.
- Đi thẳng lên cửa vẫn đâm vào đá.

## Ảnh

| File | Là gì |
|---|---|
| `01-mo-app-den-1s4-giay-do-3s.jpg` | Mở app nguội, mỗi 0,5 s: màn hình chính → đen ~1,4 s → giấy dó "đang in…" ~3 s → phòng 1 (tiếng Anh theo máy). |
| `02-meo-phong1-dung-5s.jpg` | Phòng 1 đứng yên ở 0,5 / 2,5 / 4,5 / 5,5 / 7 s: mẹo mới đứng tới ~5 s rồi đổi mẹo "Đứng sau đá". |
| `03-tay-phong1-ket-da-khi-di-thang.jpg` | Chạm tay: kéo thẳng lên từ ô P, kẹt dưới tảng đá giữa phòng 1. |
| `04-rong-tren-trum-va-dap-trum.jpg` | Seed 5: rồng vẽ đè lên Thuồng Luồng (hàng 1); đáp ở (120, 376), vòng nước, vạch son tới ngay sau, bất tử nhấp nháy (hàng 2). |
| `05-dap-trum-vong-nuoc-to.jpg` | Cận lúc đáp ở phòng trùm: vòng nước to, nổ vàng; đầu trùm ở xa phía trên. |
| `06-dap-phong7-so-40-day-quai.jpg` | Phòng 7: rồng → đáp (40/40/30) → vòng nước → quái bị đẩy; ảnh 4 vòng báo nổ sứa trùm lên chỗ đáp. |
| `07-ne-vong-ngoc.jpg` | Khung video Pixel 3: chữ "Né!" ngọc + vòng ngọc quanh người. |
| `08-chong-trum-vien-nghe.jpg` | Long Quân chồng sát đầu Thuồng Luồng: đủ màu, viền nghệ, vạch son đè lên vẫn thấy người. |
| `09-ac-mong-chet-thua-noi-dung-nguyen-nhan.jpg` | Bot dễ, Ác Mộng, mỗi 12 s: máu 77 → 63 → 26 → THUA "Bị hạ bởi: Thuồng Luồng (phun nước)". |
| `10-anh-doc-duoc-trum.jpg` | 8 ảnh trận trùm đầu tiên cho AC6 (Ngư Tinh + Thuồng Luồng, Thường + Ác Mộng). |
| `11-bot-trung-binh-luot-dau-moi-6s.jpg` | Bot trung bình lượt đầu, mỗi 6 s: phòng 1 → Miếu → hang → bậc đá → Thuồng Luồng. |

## Việc thêm: ảnh "đọc được" cho story 002 AC6

10 ảnh giữa trận trùm (người chơi sống, có đạn địch trên màn, không có lớp phủ chết/kết quả), mỗi ảnh có `.json`, ở
`production/qa/evidence/story-002-chuong-1-tron/doc-duoc/`:
Thuồng Luồng (`--phong=10 --the-tu-dong`) `tl-thuong-s1-8s`, `tl-thuong-s2-12s`, `tl-thuong-s5-20s`, `tl-ac_mong-s3-16s`, `tl-ac_mong-s4-10s`;
Ngư Tinh (`--phong=20 --het-sau=0 --the-tu-dong`) `nt-thuong-s6-5s`, `nt-thuong-s11-13s`, `nt-thuong-s13-15s`, `nt-ac_mong-s2-12s`,
`nt-ac_mong-s12-14s`. Tất cả `--tu-dong=hoan_hao --bat-tu --ngon-ngu=vi`, 1080 × 2160, `ti_le` 4. 8 ảnh Ngư Tinh khác có 0 viên đạn bị bỏ
(lỗi 5). `nt-thuong-s13-15s` chụp lúc đang Hóa Rồng.

`python3 tools/kiem_doc_duoc.py`:
- Thường (6 ảnh): **6 ĐẠT, 0 KHÔNG ĐÁNH GIÁ, 0 TRƯỢT → ĐẠT** (2 + 3 + 2 + 14 + 2 + 8 viên).
- `--do-kho=ac_mong` (4 ảnh): **4 ĐẠT, 0 KHÔNG ĐÁNH GIÁ, 0 TRƯỢT → ĐẠT** (6 + 5 + 1 + 2 viên).
- Tổng **10/10 ĐẠT, 45 viên kiểm**, lõi A `#FF3C8E`, B `#B8FF2E`, ΔE00 < 10, thu nhỏ 50% lọc hộp. Lưu ý: số viên mỗi ảnh ít (1–14); ảnh
  Ác Mộng trông như Thường vì shader `ac_mong` chưa có (như công cụ đã ghi).
