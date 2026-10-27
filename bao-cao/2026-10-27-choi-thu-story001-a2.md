# Chơi thử story-001 — người chơi A, lượt 2 (27/10/2026)

Người chơi: agent chơi thử độc lập (không viết mã), cùng vai lượt 1: người 20 tuổi, mở game lần đầu trên xe buýt, quen game hành động
điện thoại ("chạy để né, đứng yên để bắn"). So với lượt 1: `bao-cao/2026-10-27-choi-thu-story001-a.md` (6 / 6 / 6).
Máy: Pixel 3 thật qua USB, giữ máy tên `playtest-a2`, **đã trả máy** (`tha`). APK cài sẵn, chỉ dùng `chay`. Máy mát hơn lượt 1:
throttle 0, CPU 41 °C, vỏ 36 °C. Ảnh: `bao-cao/anh-2026-10-27-choi-thu-story001-a2/` (9 ảnh, đều là tờ tổng hợp hoặc dải ảnh).

## Đã chơi những gì

| Lượt | Lệnh | Nội dung |
|---|---|---|
| 1 | `dung` → `chay --ngon-ngu=vi --moi` | Mở lạnh, hồ sơ mới, chơi tay phòng 1 → tìm cửa → vào phòng 2. |
| 2 | `chay --ngon-ngu=vi --moi --tu-dong=de --seed=3` | Bot dễ có hình (cùng seed lượt 1): phòng 1 → chết ở phòng 9 (2:29). |
| 3 | `chay --ngon-ngu=vi --phong=3 --long-khi=100 --seed=3` + `cham_dup` | Hóa Rồng ở phòng thường. |
| 4 | `chay --ngon-ngu=vi --phong=10 --tu-dong=de --seed=3` | Trùm phụ Thuồng Luồng, quay 80 s (bot đánh, có Hóa Rồng giữa trận). |

Log các lượt: không có `SCRIPT ERROR`, `E/godot`, `FATAL` hay ANR.

## 5 thay đổi: người chơi thường có thấy không, có giúp không

| # | Thay đổi | Thấy không | Có giúp không | Ảnh |
|---|---|---|---|---|
| 1 | Cửa trên sáng vàng nghệ + mũi tên khi phòng sạch | **Có.** Vòng vàng ở cửa giữa trên nổi rõ trên nền cát, mũi tên nhấp nháy ngay dưới. Lượt 1 không biết đi đâu, lượt này biết ngay đích là cửa trên. | **Giúp một nửa.** Biết đi đâu, nhưng không biết đi đường nào: ngay dưới cửa là tảng đá mỏ neo, giữa phòng là bộ xương cá voi chắn ngang. Kéo thẳng lên thì kẹt dưới xương cá; phải vòng sang phải, lên, rồi sang trái mới vào được (3 lần thử). Mũi tên nhỏ (~8 px logic) và nằm đè lên tảng mỏ neo nên trông như chỉ vào hòn đá. Từ lúc chọn thẻ tới phòng 2 mất ~15 s thời gian kéo, so với ~4 phút ở lượt 1. | `02-…`, `03-…`, `04-…` |
| 2 | Số sát thương to hơn (16 / chí mạng 22 / Hóa Rồng ~33 px) | **Có.** 13, 15, 21, 24 đọc được ngay cả trên tờ tổng hợp thu nhỏ. Số Hóa Rồng 30, 45 có khung đỏ, rất đã. | **Có.** Hết lời phàn nàn "số bé như con kiến" của lượt 1. | `05-…` (phòng 6–9), `07-…`, `09-…` |
| 3 | Vạch đỏ báo trước 0,6 s cho đạn đuôi Thuồng Luồng | **Có.** Vạch son kẻ sọc từ đuôi tới chỗ nhân vật, dễ thấy trên nền cát. Có thêm dòng mẹo "Trùm phụ: né vạch son, đánh lúc nó trồi lên". | **Có** (đọc được). Chỉ xem bot đánh nên **chưa chấm** cảm giác né 0,6 s bằng tay. | `08-…`, `09-…` |
| 4 | Sau Hóa Rồng không đáp vào góc / hốc | **Có.** Phòng 3: đáp giữa phòng, cạnh tấm chiếu. Phòng trùm: đáp bên phải, không mất máu. | **Giúp một phần.** Không còn bị nhét vào góc, nhưng ở phòng 3 còn một con cá kiếm sống sát chỗ đáp, máu 100 → 85 trong ~3 s (lượt 1: mất 31). | `07-…` (hàng 2), `09-…` (hàng 2) |
| 5 | Nền HD cho phòng 10–12 và phòng trùm phụ | Phòng trùm phụ (`c1_phu`): **có**, nền khắc gỗ đầy đủ (hồ, xoáy nước, xương cá, cát), không còn ô pixel. Sơ đồ `c1_10`–`c1_12` chỉ được rút từ phòng 12 trở đi, lượt chạy 1–10 không gặp. | Phòng trùm phụ: đẹp, cùng phong cách với các phòng khác. `c1_10`–`c1_12`: **CHƯA ĐÁNH GIÁ**. | `08-…` |

## Điểm (phiếu docs/07 §9.7)

| Mục | Lượt 1 | **Lượt 2** | Lý do / cái làm điểm đổi |
|---|---|---|---|
| **Đã tay** | 6 | **6** | Lên: số sát thương giờ to, đọc được, Hóa Rồng có số khung đỏ 30/45 và băng chữ "quật Thuồng Luồng giữa sóng" ở phòng trùm, tức có cao trào. Chưa lên được 7 vì: (a) phòng 1 **tự sạch trong ≤ 9 s khi mình chưa chạm gì**, màn Chọn kỹ năng hiện ra luôn, nên vẫn thấy "game tự chơi"; (b) cả buổi không thấy chữ "Né!" lần nào (mốc 7 đòi có); (c) âm thanh không chấm được (adb quay không có tiếng). Sát 7 hơn lượt 1. |
| **Đọc được** | 6 | **7** | Lên 1 nhờ ba thứ: cửa ra có tín hiệu, số sát thương đọc được, vạch son của trùm phụ rõ. Chưa hơn 7 vì: đường tới cửa phòng 1 bị vật cản che, mũi tên nằm đè lên tảng mỏ neo; phòng 9 (hang tối) vẫn tối, quái lẫn vào nền đá xám, bot lại chết vì một con ốc không nhìn ra. |
| **Công bằng khi chết** | 6 | **6** | Màn THUA vẫn tốt ("Bị hạ bởi: Ốc Con (chạm thân)" + mẹo). Sau Hóa Rồng mất ít máu hơn (15 thay vì 31). Nhưng: mở game lần đầu, 9 s, chưa chạm gì, máu đã 94/100; bước sang phòng 2 mất ngay 6 máu (94 → 88) trong ~3 s đầu, chưa kịp nhìn. Cả hai lỗi lượt 1 vẫn còn. Bot dễ chết ở phòng 9 vì chạm thân, y như lượt 1. |

**Kết luận theo §9.7: CHƯA ĐẠT** (cần cả ba ≥ 7 và 0 lỗi chặn). Không có lỗi chặn. "Đọc được" đã đạt 7; "đã tay" và "công bằng khi chết" vẫn 6.

**Nhịp phòng:** vẫn nhanh và gọn, ~15–20 s một phòng. Bot cùng seed: phòng 3 lúc ~0:40, phòng 5 (Miếu, hồi máu 28 → 68) đúng chỗ để thở, chết ở phòng 9 lúc 2:29 (lượt 1: 2:26). Phòng 6–8 (cầu đá, lưới, cầu tàu) đổi cảnh tốt. Trùm phụ ở phòng 10 có băng tên "THUỒNG LUỒNG", thanh máu trùm và dòng mẹo, nên cao trào rõ. Phòng 1 vẫn quá ngắn: trận chưa bắt đầu đã hết.

**Độ khó cảm nhận:** vẫn hơi khó cho lượt đầu, không đổi so với lượt 1. Bot dễ: 100 → 68 (phòng 3) → 28 (phòng 4) → Miếu 68 → 37 (phòng 6–7) → 17 (phòng 8) → chết phòng 9. Ở trùm phụ, bot từ 100 xuống 40 trong 80 s. Người mới chắc chết ở phòng 7–9 hoặc ở Thuồng Luồng.

**Độ mượt:** nhìn video không thấy giật. Máy mát (throttle 0). Tờ tổng hợp không đủ để đo fps: **chưa đánh giá**.

## Danh sách lỗi

| # | Mức | Lỗi | Ảnh |
|---|---|---|---|
| 1 | **thường** | Phòng 1 tự sạch trong ≤ 9 s khi người chơi chưa chạm gì, và máu đã 94/100. Người mới vừa qua màn khởi động đã bị đẩy vào màn Chọn kỹ năng, chưa hiểu mình vừa làm gì và vì sao mất máu. (Lỗi 3 lượt 1, nửa đầu vẫn còn.) | `01-phong1-tu-sach-9giay-chon-the.jpg` |
| 2 | **thường** | Đường ra cửa phòng 1 bị chặn: bộ xương cá voi chắn ngang giữa phòng, tảng mỏ neo nằm ngay dưới cửa. Kéo thẳng về phía mũi tên thì kẹt dưới xương cá. Mũi tên nhỏ và vẽ đè lên mỏ neo. Gợi ý: dời mỏ neo khỏi trục cửa, hoặc cho phòng làm quen một lối thẳng tới cửa. | `02-cua-sang-mui-ten-ket-sau-xuong-ca.jpg`, `03-phong1-75giay-ket.jpg` |
| 3 | **thường** | Vào phòng 2 mất ngay 6 máu (94 → 88) trong ~3 s đầu, trước khi kịp nhìn (tôm ở gần cửa vào). Lỗi 3 lượt 1 vẫn còn. | `04-vao-phong2-mat-6-mau.jpg` |
| 4 | **thường** | Phòng 9 (hang tối): bot dễ lại chết vì "Ốc Con (chạm thân)". Nền đá xám tối cộng viền đỏ máu thấp làm quái nhỏ lẫn vào nền. Lỗi 5 lượt 1 vẫn còn. | `05-bot-de-phong3-9.jpg` (2 khung cuối), `06-chet-phong9-oc-con.jpg` |
| 5 | nhỏ | Hóa Rồng ở phòng 3: chỗ đáp đã hết góc/hốc, nhưng cạnh đó còn một con cá kiếm sống, máu 100 → 85 trong ~3 s. Rồng không dọn hết phòng. | `07-hoa-rong-phong3.jpg` (hàng 2) |
| 6 | nhỏ | Cả buổi không thấy chữ "Né!" (cả lúc chơi tay lẫn lúc bot chơi). | — |
| 7 | nhỏ | Mô tả thẻ "Nảy Tường: Đạn nảy tường 2 lần (lần 2: 3), mỗi lần +1" vẫn khó hiểu. Lỗi 6 lượt 1 vẫn còn. | `07-hoa-rong-phong3.jpg` (hàng 3) |
| 8 | nhỏ (công cụ, không phải game) | `pixel3.sh quay` hai lần không kéo được video về: lần đầu `quay` bị cắt ngắn, lần sau `adb pull` hỏng, file nằm lại `/sdcard`. Mình kéo tay rồi xóa file của mình. Hai lần lỗi bị nuốt mất vì mình lọc output bằng `tail`. | — |

Lỗi lượt 1 đã hết: lỗi 1 (không biết cửa ở đâu; nay còn lỗi 2 ở trên, nhẹ hơn), lỗi 4 (số bé), lỗi 7 (phòng 1 không có Chọn kỹ năng; nay có).

## Cái vui
- Hóa Rồng trong phòng trùm: băng chữ "quật Thuồng Luồng giữa sóng", rồng quấn quanh trùm, số 30/24/16 nổi to. Khoảnh khắc đẹp nhất của buổi chơi.
- Thuồng Luồng có bản sắc: con cá đen răng đỏ trồi lên lặn xuống quanh hồ xoáy, vạch son báo đòn, có mẹo ngay khi vào trận.
- Số sát thương giờ "đã mắt".

## Cái bực
- Vừa vào game thì trận đã xong, rồi bị mất máu khó hiểu.
- Thấy cửa sáng mà đi thẳng lên thì kẹt sau xương cá.
- Lại chết ở hang tối phòng 9 vì một con ốc nhìn không ra.

## Ảnh

| File | Là gì |
|---|---|
| `01-phong1-tu-sach-9giay-chon-the.jpg` | Giây 9 → 65 sau khi mở game: màn Chọn kỹ năng phòng 1 đã hiện, máu 94/100, chưa chạm gì. |
| `02-cua-sang-mui-ten-ket-sau-xuong-ca.jpg` | Sau khi chọn thẻ: cửa trên sáng vàng, mũi tên dưới cửa (đè lên mỏ neo); kéo thẳng lên thì kẹt dưới xương cá. |
| `03-phong1-75giay-ket.jpg` | 75 s quay, mỗi 3 s một khung: mũi tên nhấp nháy; nhân vật đứng dưới xương cá (lúc này mình ngồi chờ quay, không kéo). |
| `04-vao-phong2-mat-6-mau.jpg` | Vòng phải → lên → trái → vào cửa; phòng 2: 94 → 88 ngay đầu phòng. |
| `05-bot-de-phong3-9.jpg` | Bot dễ seed 3, mỗi 6 s một khung, phòng 3 → 9: số sát thương to, cửa sáng ở phòng 4, Miếu phòng 5, chết phòng 9. |
| `06-chet-phong9-oc-con.jpg` | Phòng 2, phòng 3 và màn THUA (phòng 9, 2:29, Ốc Con chạm thân). |
| `07-hoa-rong-phong3.jpg` | Hóa Rồng phòng 3, mỗi 0,5 s: băng chữ, số 30/45/15, chỗ đáp giữa phòng, cá kiếm làm mất 15 máu, màn Chọn kỹ năng. |
| `08-thuong-luong.jpg` | Trùm phụ, mỗi 2,5 s một khung trong 80 s: băng tên, mẹo "né vạch son", vạch đỏ đạn đuôi, Hóa Rồng, nền HD. |
| `09-thuong-luong-can.jpg` | Cận cảnh 6 s ở trùm phụ: vạch son báo đòn, Hóa Rồng, chỗ đáp an toàn. |
