# Chơi thử story-001 — người chơi A, lượt 3 (27/10/2026)

Người chơi: agent chơi thử độc lập (không viết mã), cùng vai lượt 1–2: người 20 tuổi, mở game lần đầu. So với
`bao-cao/2026-10-27-choi-thu-story001-a.md` (6 / 6 / 6) và `-a2.md` (6 / 7 / 6).

**Máy: cửa sổ Godot trên Mac (M1 Pro), KHÔNG phải điện thoại.** Chủ dự án cho phép riêng hôm nay vì Pixel 3 đang bận; không đụng
Pixel 3 / adb. Mỗi lần chạy đều tự thoát (`thoat`, `--quit-after`). Không có tiếng (driver Dummy): âm thanh chấm qua dòng `AM <id> t=`.
Quay bằng `--write-movie` (file ra 540 × 960 dù đặt `--resolution 540x1080`). Cảm giác ngón tay thật, độ mượt, rung máy: **chưa đánh giá**.
Ảnh: `bao-cao/anh-2026-10-27-choi-thu-story001-a3/` (10 tờ tổng hợp). Kịch bản chạm của mình nằm ngoài repo (scratchpad).

## Đã chơi những gì

| Lượt | Cờ | Nội dung |
|---|---|---|
| 1 | `--moi --luot-dau --seed=3` + kịch bản tay `p1` | Phòng 1: né trái/phải/lên/xuống, chọn thẻ, tự tìm đường ra cửa (đi thẳng lên ở x 141 → kẹt). |
| 2 | `--moi --luot-dau --seed=3` + kịch bản tay `p2` | Phòng 1 → cửa (lối vòng phải) → phòng 2 (`c1_08`) né tay 4 lần → sạch → chọn thẻ. |
| 3 | `--seed=5` + `tests/kich_ban/ne_sat.txt` | Chắc chắn thấy "Né!". |
| 4 | `--moi --seed=3 --phong=3 --long-khi=100` + kịch bản tay `p4` | Phòng 3 (`c1_07`): né, chạm đúp Hóa Rồng, lái lên, xem Cú Đáp Rồng, chọn thẻ. |
| 5 | `--moi --seed=3 --phong=9 --tu-dong=de` | Bắt đầu thẳng phòng 9 (ra sơ đồ xác tàu, không phải hang) — chết 0:25. Chỉ để xem màn THUA. |
| 6 | `--moi --luot-dau --seed=3 --tu-dong=de --toc=1` | Bot dễ, lượt đầu trọn vẹn: phòng 1 → 9 (hang) → **thắng Thuồng Luồng ở 3:29**. |

Không có `SCRIPT ERROR` / `ERROR` của game. Log chỉ có cảnh báo `BPTC_RGBA not supported` của trình điều khiển GL trên Mac.

## 6 thay đổi lượt 3: có thấy không, có giúp không

| # | Thay đổi | Thấy không | Có giúp không | Ảnh |
|---|---|---|---|---|
| 1 | Phòng 1–4: quái mới chờ thêm 1 s mới đánh | **Có (qua log + máu).** Phòng 2: vào lúc 13,5 s, viên đạn địch đầu tiên 18,55 s, trúng đòn đầu tiên 24,87 s; máu 100/100 suốt 10 s đầu (lượt 1–2: mất 6 máu trong 3 s đầu). Phòng 1: 0 sát thương. Phòng 3 (tay): 100/100 tới hết phòng. | **Có, rõ.** Lỗi "vừa vào phòng 2 đã mất máu" của lượt 1–2 hết. | `03-…`, `06-…` |
| 2 | Mẹo phòng 1 "Thả tay là phóng lao. Kéo để chạy, né đạn hồng." | **Có**, khung chữ trên đầu màn ngay giây 0. | **Một nửa.** Câu đúng ý, dễ hiểu. Nhưng chỉ đứng **≈ 2,5 s** rồi bị thay bằng "Đứng sau đá để chặn đạn"; lúc mình còn đang nhìn quái thì mẹo đã đổi. Phòng 1 cũng xong trước khi mình kịp làm theo. | `01-…`, `02-…` |
| 3 | Mũi tên cửa không còn nằm trên tảng đá | **Có.** Mũi tên cam giờ nằm bên **phải** mỏ neo, đúng làn trống dẫn lên cửa. | **Có.** Đi theo mũi tên (lên dọc bên phải, x ≈ 163) là vào cửa trơn tru. Nhưng đi thẳng từ chỗ đứng (x 141) thì vẫn kẹt sau tảng đá giữa phòng (y 213), rồi trượt vào góc trên trái. | `02-…`, `03-…`, `04-…` |
| 4 | "Né!" 16 px xanh ngọc + vòng chớp | **Có, rõ.** `ne_sat`: chữ "Né!" ngọc viền mực ngay trên đầu Long Quân, to bằng số "13", đứng ≈ 0,5 s. Bot cũng ra "Né!" 9 lần, thấy được cả trong hang tối. Vòng chớp 0,1 s quá nhanh, trên tờ ảnh gần như không thấy. `AM sfx_ne` kêu cách sự kiện 0,02 s. | **Có.** Lượt 2 cả buổi không thấy chữ nào; giờ né được là biết mình né. | `05-…`, `09-…` |
| 5 | Cú Đáp Rồng (sóng 64 px, khựng, rung, vòng nước) | **Có.** Lúc đáp: số **70** khung đỏ to nhất trận, chùm tia vàng nổ quanh chỗ đáp, 2 quái chết đúng khung đó (`sfx_hoa_rong_ket` + `sfx_quai_chet` cùng 5,75 s). Rung màn / khựng: không đo được trên ảnh tĩnh. | **Có, đã tay.** Rồng giờ có "cú chốt". Phòng 3 từ 4 quái còn 1 sau rồng; không mất máu lúc đáp (lượt 2: −15). Chê nhẹ: vòng nước mờ, nhìn giống nổ vàng hơn sóng nước; chuỗi số "15" chồng thành cột chạy ra khỏi mép trên. | `06-…`, `07-…` |
| 6 | Hang tối phòng 9 sáng hơn | **Có.** Nền đá lát giờ xám be sáng, có vệt nắng chiếu từ trên; tôm đỏ, sứa, ốc, cua đọc được, chữ "Né!" và số nổi rõ. | **Có.** Bot dễ qua phòng 9 lần đầu tiên (lượt 1–2 đều chết ở đây vì ốc không nhìn ra). Ốc màu be vẫn hơi chìm khi đứng cạnh cột đá. | `08-…` hàng 3, `09-…` |

## Âm thanh (theo log `AM`, docs/02 §12)

Đúng chỗ: `sfx_lao_nem` mỗi đòn ném, `sfx_trung_quai` khi trúng, `sfx_quai_chet`, `sfx_cua_mo` (chiêng) đúng lúc sạch phòng,
`sfx_the_lat`/`sfx_the_quy`/`sfx_ky_nang_quy` ở màn chọn thẻ, `sfx_ne`, `sfx_hoa_rong` + `sfx_nhu_vang` lúc hóa, `sfx_rong_trung` mỗi
0,25 s, `sfx_hoa_rong_ket` lúc đáp, `sfx_bao_truoc` trước đòn, `sfx_mieu`, nhạc `nh_c1` → `nh_trum` + `sfx_trum_gam` khi vào trùm,
`sfx_trum_chet`. Tiếng thủy triều (`sfx_trieu_*`) đi cùng nước dâng/rút ở phòng 1. Nghi vấn duy nhất: lỗi 4 bên dưới.

## Điểm (phiếu docs/07 §9.7)

| Mục | Lượt 1 | Lượt 2 | **Lượt 3** | Lý do |
|---|---|---|---|---|
| **Đã tay** | 6 | 6 | **7** | Lên nhờ "Né!" thấy được (mốc 7 đòi có) và Cú Đáp Rồng có cao trào (số 70, nổ, quái chết đúng lúc đáp). Chưa 8: phòng 1 vẫn tự sạch trong **4,8 s** khi mình đứng yên, chưa kịp "đánh"; cảm giác ngón tay, rung, tiếng thật chưa chấm được trên Mac. |
| **Đọc được** | 6 | 7 | **7** | Lên thêm: mũi tên nằm ở làn trống, hang phòng 9 sáng rõ, "Né!" rõ. Không lên 8 vì mẹo phòng 1 chỉ đứng 2,5 s rồi bị mẹo khác đè; lối thẳng từ chỗ đứng lên cửa vẫn bị đá chặn. |
| **Công bằng khi chết** | 6 | 6 | **7** | Lên: không còn mất máu khi chưa kịp nhìn (phòng 1: 0, phòng 2: 10 s đầu không mất máu), đáp rồng không còn ăn đòn, bot dễ qua hang và thắng trùm phụ. Màn THUA vẫn tốt ("Bị hạ bởi: Sứa Lửa (nổ tỏa)" + mẹo kéo ngang lách giữa hai viên). Chưa có cái chết thật của lượt đầu để chấm thêm. |

**Kết luận theo §9.7: ĐẠT (tạm)** — cả ba = 7, không có lỗi chặn. "Tạm" vì chơi trên cửa sổ Mac: cần một lượt trên Pixel 3 để xác nhận
cảm giác chạm, rung 15/30 ms, tiếng thật và chữ "Né!" ở mật độ điểm ảnh điện thoại.

**Nhịp phòng (bot dễ, seed 3):** phòng 1 4,8 s · phòng 2 ~19 s · phòng 3 ~16 s · phòng 4 ~15 s · Miếu (phòng 5) ~5 s · phòng 6–8
~10–20 s mỗi phòng · hang phòng 9 ~20 s · vào Thuồng Luồng 2:39, hạ ở 3:29. Phòng 2–9 nhịp tốt, đổi cảnh đều. Phòng 1 vẫn quá ngắn.

**Độ khó cảm nhận:** dễ hơn lượt 2, vừa với lượt đầu. Chơi tay mình không mất máu ở phòng 1 và 3, chỉ −6 ở phòng 2. Bot dễ lần đầu
thắng trùm phụ (lượt 1–2: chết phòng 9 ở 2:26 / 2:29). Bắt đầu thẳng ở phòng 9 không có kỹ năng thì chết sau 25 s — hợp lý.

## Danh sách lỗi

| # | Mức | Lỗi | Ảnh |
|---|---|---|---|
| 1 | **thường** | Phòng 1 lượt đầu sạch sau **4,8 s** khi người chơi chưa chạm gì (lượt 2: 9 s — giờ còn nhanh hơn). Mẹo "Thả tay là phóng lao…" chỉ đứng ≈ 2,5 s rồi bị "Đứng sau đá để chặn đạn" thay. Người mới chưa kịp thử kéo / né thì đã sang màn Chọn kỹ năng. Gợi ý: giữ mẹo phòng 1 tới khi người chơi kéo lần đầu, hoặc thêm quái / đợt 2 ở phòng 1. | `01-…`, `02-…`, `03-…` |
| 2 | nhỏ | Lối thẳng từ chỗ đứng lên cửa phòng 1 vẫn bị tảng đá giữa phòng chặn: kéo thẳng lên ở x 141 thì đứng ở y 213, kéo chéo thì trượt vào góc trên trái (21,37). Đi theo mũi tên (làn phải) thì được. Nhẹ hơn lượt 2 nhờ mũi tên đã dời. | `04-…` |
| 3 | nhỏ | Cú Đáp Rồng: vòng nước mờ, đọc như nổ vàng; chuỗi số "15" của rồng chồng thành cột cao chạy ra khỏi mép trên phòng. | `07-…` |
| 4 | nhỏ | Thần khí Chiêng Đồng phát đúng tiếng `sfx_cua_mo` (chiêng mở cửa, −6 dB) mỗi 10 s, kể cả giữa trận trùm (log: 169, 179, 189, 199 s). Nghe như "cửa mở" giữa trận. Theo dữ liệu là cố ý (`danh_sach.json` `skill_proc` `tk_chieng_dong`) — chưa nghe tiếng thật để biết có lẫn không. | — |
| 5 | nhỏ | Vòng chớp quanh người khi "Né!" (0,1 s) gần như không thấy; chữ thì rõ. | `05-…` |
| 6 | nhỏ | Mô tả thẻ "Nảy Tường: Đạn nảy tường 2 lần (lần 2: 3), mỗi lần +1" vẫn khó hiểu (lỗi lượt 1–2 còn). | `01-…` hàng 3 |
| 7 | nhỏ (công cụ) | `--write-movie` ra 540 × 960 dù đặt `--resolution 540x1080`; `--phong=9 --seed=3` ra sơ đồ xác tàu, không phải hang (muốn xem hang phải chạy cả lượt). | `10-…` |

Lỗi lượt 2 đã hết: lỗi 3 (mất máu đầu phòng 2), lỗi 4 (hang tối), lỗi 5 (quái sống sát chỗ đáp rồng), lỗi 6 (không thấy "Né!").
Lỗi 2 (đường ra cửa) nhẹ đi. Lỗi 1 (phòng 1 tự sạch) còn.

## Cái vui
- Cú Đáp Rồng: số 70 khung đỏ, nổ vàng, hai con tôm chết đúng lúc rồng đáp. Rồng giờ có "đoạn kết".
- "Né!" ngọc nổi trên đầu, thấy cả trong hang.
- Bot dễ thắng Thuồng Luồng, dấu "TRỪ YÊU" cuối trận.

## Cái bực
- Lượt đầu vừa mở, chưa kịp làm theo mẹo thì phòng 1 đã xong.
- Kéo thẳng lên cửa vẫn đụng đá.

## Ảnh

| File | Là gì |
|---|---|
| `01-phong1-meo-moi-12giay-dau.jpg` | 12 s đầu lượt đầu (mỗi 0,5 s): mẹo mới 2,5 s → mẹo "Đứng sau đá", tôm hạ, nước dâng/rút, màn Chọn kỹ năng ở ~7 s. |
| `02-meo-phong1-va-mui-ten-canh-mo-neo.jpg` | Cận: mẹo phòng 1; mũi tên cam bên phải mỏ neo. |
| `03-tay-phong1-sang-phong2.jpg` | Chơi tay mỗi 1 s: phòng 1 → đi làn phải lên cửa → phòng 2 né tay, không mất máu đầu phòng. |
| `04-phong1-di-thang-van-ket-mo-neo.jpg` | Đi thẳng lên (không theo mũi tên): kẹt rồi trượt vào góc trên trái. |
| `05-ne-sat-ngoc-16px.jpg` | `ne_sat` seed 5, từng khung 30 fps: chữ "Né!" ngọc. |
| `06-hoa-rong-phong3-tay.jpg` | Phòng 3 chơi tay mỗi 1 s: băng "HÓA RỒNG", rồng lái lên, số 45/30, đáp, sạch phòng. |
| `07-cu-dap-rong-can.jpg` | Cận Cú Đáp Rồng, mỗi 2 khung 30 fps: số 70, nổ vàng, quái chết. |
| `08-bot-de-luot-dau-1-10-thang-trum-phu.jpg` | Bot dễ lượt đầu, mỗi 6 s: phòng 1 → Miếu → hang phòng 9 → Thuồng Luồng → "TRỪ YÊU". |
| `09-phong9-hang-sang-hon.jpg` | Hang phòng 9 mỗi 2,5 s: nền sáng, vệt nắng, "Né!" và số đọc được. |
| `10-bat-dau-phong9-chet-25giay.jpg` | Bắt đầu thẳng phòng 9 không kỹ năng (sơ đồ xác tàu): màn THUA "Bị hạ bởi: Sứa Lửa (nổ tỏa)". |
