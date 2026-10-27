# Chơi thử story-001 — người chơi A (27/10/2026)

Người chơi: agent chơi thử độc lập (không viết mã). Vai: người 20 tuổi, mở game lần đầu trên xe buýt, quen game hành động điện thoại
("chạy để né, đứng yên để bắn") nhưng chưa biết game này.
Máy: Pixel 3 thật qua USB (`tools/pixel3.sh`, giữ máy tên `playtest-a`, đã trả máy). APK đã cài sẵn, chỉ dùng `chay`.
**Máy đang nóng: throttle = 3 (nặng), CPU 56 °C, vỏ 47 °C** lúc bắt đầu. Có quay màn hình suốt buổi (quay làm tụt khung nhẹ).
Ảnh: `bao-cao/anh-2026-10-27-choi-thu-story001-a/`.

## Đã chơi những gì

| Lượt | Lệnh | Nội dung |
|---|---|---|
| 1 | `dung` → `chay --ngon-ngu=vi --moi` | Mở lạnh, hồ sơ mới. Chơi tay (kéo né, chạm) ~5 phút: phòng 1 → vào được phòng 2. |
| 2 | `chay --ngon-ngu=vi --moi --tu-dong=de --seed=3` | Bot mức dễ có hình, quay 170 s: phòng 1 → chết ở phòng 9 (2:26). |
| 3 | `chay --ngon-ngu=vi --phong=3 --long-khi=100 --seed=3` | Hóa Rồng bằng chạm đúp ở phòng thường, rồi để phòng sạch → màn Chọn kỹ năng. |

Log cả ba lượt: không có `SCRIPT ERROR`, `E/godot`, crash hay ANR.

## Điểm (phiếu docs/07 §9.7)

| Mục | Điểm | Lý do ngắn |
|---|---|---|
| **Đã tay** | **6** | Hóa Rồng đã: băng chữ "HÓA RỒNG — cuộn sóng Biển Đông", con rồng quét ngang, số 30/45 to rõ (ảnh 08). Bắn tự động khi đứng yên chạy ổn. Nhưng đòn thường nhạt: số sát thương bé tí (4, 15 — ảnh 06), và phòng 1 tự sạch khi mình chưa làm gì nên cảm giác "game tự chơi". Không thấy chữ "Né!" lần nào. Âm thanh không chấm được (bản quay adb không có tiếng). |
| **Đọc được** | **6** | Ở bãi cát: đạn hồng đọc được, quái hiện bóng mờ trước khi ra (ảnh 06, phòng 1) — tốt. Chữ trên thẻ kỹ năng rõ (ảnh 10). Nhưng: **cửa ra phòng không đọc được** (lỗi 1), số sát thương quá nhỏ trên màn 6", phòng 9 (hang tối) quái và đạn lẫn vào nền đá xám + viền đỏ máu thấp (ảnh 06 khung 4, ảnh 07). |
| **Công bằng khi chết** | **6** | Màn THUA nói đúng nguyên nhân: "Bị hạ bởi: Ốc Mượn Hồn (chạm thân)" + mẹo "Giữ khoảng cách, quái chạm vào cũng mất máu" (ảnh 05) — điểm cộng lớn. Nhưng máu bị gặm mà không rõ vì sao: mất 6 máu trong 7 giây đầu khi chưa chạm tay (ảnh 01), mất 6 máu ngay lúc bước qua cửa sang phòng 2 (ảnh 04), và sau Hóa Rồng bị đặt sát quái, mất 31 máu trong ~6 s (ảnh 08). |

Kết luận theo ngưỡng §9.7 (cả ba ≥ 7 và 0 lỗi chặn): **CHƯA ĐẠT** — ba mục đều 6. Không có lỗi chặn cứng, nhưng lỗi 1 gần chặn với người mới.

**Nhịp phòng:** nhanh và gọn — bot dễ qua 8 phòng trong ~2 phút 20 (15–20 s một phòng). Phòng 5 là phòng nghỉ (bàn thờ tròn, hồi máu 28 → 68) đặt đúng chỗ để thở. Phòng 6, 8 đông quái, có trụ/lưới làm khác cảnh — đổi cảnh đủ để không chán. Phòng 1 thì ngược lại: sạch trong vài giây rồi... không có gì xảy ra (lỗi 1).

**Độ khó cảm nhận:** hơi khó cho lượt đầu. Bot mức dễ mất máu đều đặn 100 → 64 (phòng 3) → 28 (phòng 4) → 17 (phòng 8) → chết phòng 9, chưa tới trùm. Người mới chắc chết ở phòng 6–9 lượt đầu. Chấp nhận được với roguelite, nhưng nên có cảm giác "chết vì mình" rõ hơn (xem lỗi 2, 3).

**Độ mượt:** nhìn video không thấy giật rõ, nhưng máy đang throttle 3 và đang quay màn, tờ tổng hợp 1 khung/giây không đủ để chấm fps — **chưa đánh giá**.

## Cái vui
- Hóa Rồng là khoảnh khắc đẹp nhất: banner, rồng uốn qua màn, số sát thương to. Muốn làm lại.
- Nét vẽ khắc gỗ/hoa văn trống đồng đẹp, có bản sắc, HUD gọn (máu, phòng x/10, tiền, nút ≡).
- Màn Chọn kỹ năng đẹp, chữ to, có hệ (Hành Kim / Thủy / Hỏa) và độ hiếm (QUÝ / THƯỜNG), có nút Đổi thẻ.
- Màn THUA nói thẳng con gì giết mình và cách tránh.

## Cái bực
- Vào game là rơi ngay vào trận, không có một câu "kéo để chạy, buông tay để bắn". Chỉ có một dòng "Đứng sau đá để chặn đạn".
- Hết quái ở phòng 1 mà không biết đi đâu — mình đi vòng vòng **gần 4 phút** (ảnh 02, 03). Người thật trên xe buýt sẽ tắt game ở đây.
- Biến rồng xong bị thả ngay cạnh cá kiếm + tôm, máu tụt liền.
- Số sát thương bé như con kiến.

## Danh sách lỗi

| # | Mức | Lỗi | Ảnh |
|---|---|---|---|
| 1 | **thường (gần chặn với người mới)** | Phòng 1 sạch quái nhưng không có tín hiệu gì: không thẻ kỹ năng, không mũi tên, không chữ "đi tiếp", cửa trên trông y như lúc đóng. Mình kéo đi khắp phòng ~4 phút (đứng ngay góc trên phải, sát cửa mà không vào). Chỉ khi cố tình kéo vào đúng ô cửa giữa trên thì mới sang phòng 2. | `02-phong1-sach-khong-biet-di-dau.jpg`, `03-ket-phong1-3-phut.jpg` (24 khung, 2 phút, vẫn "Phòng 1/10"), `04-qua-cua-tren-phong2.jpg` |
| 2 | thường | Hóa Rồng xong, nhân vật đáp xuống mép phải, sát cá kiếm và tôm vẫn còn sống → máu 100 → 85 → 77 → 69 trong ~6 s sau khi hết rồng. Rồng chỉ kéo dài ~3 s và không dọn được hết phòng. | `08-hoa-rong-phong3.jpg` (hàng 2–3) |
| 3 | thường | Mở game lần đầu: 7 giây sau khi vào, chưa chạm gì, máu đã 94/100. Không có màn giới thiệu cách điều khiển. Qua cửa sang phòng 2 cũng mất ngay 6 máu (94 → 88) trước khi kịp nhìn. | `01-mo-dau-7giay.jpg`, `04-qua-cua-tren-phong2.jpg` |
| 4 | nhỏ | Số sát thương đòn thường quá nhỏ trên màn 6" (4, 15), lẫn vào quái. | `06-khung-chinh-p1-p4-p8-p9.jpg` (khung 3, phòng 8) |
| 5 | nhỏ | Phòng 9 (hang tối): nền đá xám + viền đỏ máu thấp làm quái và đạn khó tách khỏi nền; con Ốc Mượn Hồn giết bot đứng lẫn vào nhân vật. | `06-khung-chinh-p1-p4-p8-p9.jpg` (khung 4), `07-chet-phong9-oc-muon-hon.jpg` |
| 6 | nhỏ | Mô tả thẻ "Nảy Tường: Đạn nảy tường 2 lần (lần 2: 3), mỗi lần ×1" khó hiểu với người chơi thường ("lần 2: 3" là gì?). | `10-the-ky-nang-can.jpg` |
| 7 | nhỏ (cần xác nhận) | Hết phòng 1 không có màn Chọn kỹ năng, hết phòng 3 thì có. Nếu cố ý thì nên có gì đó thay cho phòng 1 (vd. chữ "Cửa đã mở"). | `03-ket-phong1-3-phut.jpg`, `09-chon-ky-nang-phong3.jpg` |

## Ảnh

| File | Là gì |
|---|---|
| `01-mo-dau-7giay.jpg` | Màn khởi động "đang in..." và giây thứ 7: đã vào phòng 1, máu 94. |
| `02-phong1-sach-khong-biet-di-dau.jpg` | Phòng 1 sạch, nhân vật đứng góc trên phải, không có chỉ dẫn. |
| `03-ket-phong1-3-phut.jpg` | 24 khung (mỗi 5 s) — 2 phút vẫn ở phòng 1. |
| `04-qua-cua-tren-phong2.jpg` | Vào được phòng 2 qua cửa giữa trên, máu 88. |
| `05-bot-de-phong1-9.jpg` | Bot dễ, mỗi 6 s một khung: phòng 1 → 9, Hóa Rồng ở phòng 8, THUA ở phòng 9. |
| `06-khung-chinh-p1-p4-p8-p9.jpg` | Phòng 1 (gợi ý chặn đạn, bóng quái), phòng 4, phòng 8 (số nhỏ), phòng 9 (2/100, hang tối). |
| `07-chet-phong9-oc-muon-hon.jpg` | 16 giây cuối trước khi chết. |
| `08-hoa-rong-phong3.jpg` | Hóa Rồng ở phòng 3, mỗi 0,5 s: banner, rồng, rồi chỗ đáp và máu tụt. |
| `09-chon-ky-nang-phong3.jpg` | Hết phòng 3 → màn Chọn kỹ năng. |
| `10-the-ky-nang-can.jpg` | Cận cảnh thẻ: chữ rõ, mô tả Nảy Tường khó hiểu. |
