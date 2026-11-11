# 03 — Thế giới và nội dung

## 1. Cốt truyện

### 1.1. Mạch truyện

Một mạch duy nhất: **Lạc Long Quân trừ ba yêu tinh** theo thứ tự Ngư Tinh → Hồ Tinh → Mộc Tinh, rồi dạy dân làm ăn và gặp Âu Cơ
(móc nối sang bản 1.1 "Bọc trăm trứng"). Không đưa Thánh Gióng, Sơn Tinh – Thủy Tinh, An Dương Vương vào 1.0.

Game là hành động: **không có hội thoại dài**. Truyện kể bằng **8 tranh** khắc gỗ (06 §5), mỗi tranh ≤ 40 chữ, chạm để sang, có nút Bỏ qua.
Phần văn hóa sâu nằm trong **Thư Tịch** (04 §5) cho người tò mò.

### 1.2. Nhãn nguồn

Mỗi chi tiết truyện, mỗi trang Thư Tịch mang một nhãn (trường `nhan` trong dữ liệu):

| Nhãn | Nghĩa | Hiển thị |
|---|---|---|
| `tuong_truyen` | Có trong truyền thuyết: *Lĩnh Nam chích quái* (LNCQ) hoặc bản kể phổ biến "Con Rồng cháu Tiên", **đã đối chiếu** | Chữ nhỏ *Tương truyền* |
| `khao_co` | Hiện vật, văn hóa có thật theo khảo cổ (trống đồng, chim Lạc, đồ đồng Đông Sơn, ốc tiền); niên đại có thể muộn hơn thời truyền thuyết | Chữ nhỏ *Theo khảo cổ* |
| `sang_tao` | Game tự thêm cho lối chơi (quái thường, Miếu, Ông Lão Chài, cơ chế đòn đánh...) | Chữ nhỏ *Sáng tạo của game* |
| `chua_doi_chieu` | Bản nháp, luồng R chưa đối chiếu | Bản dev: chữ đỏ *Bản nháp*. **Build release lỗi** nếu còn mục mang nhãn này (test `kiem_du_lieu.gd --release`) |

Nhãn hiển thị đọc theo **từng mục** trong dữ liệu (`truyen.json`, `thu_tich.json`), không in cố định.

### 1.3. Tám tranh truyện

**Cả 8 tranh và lời kết đã ký** (t1–t2 M2, t3–t4 M3, t5–t8 + lời kết M4 ngày 29/10/2026). Lời khóa, bản en, nhãn và nguồn nằm trong `assets/data/truyen.json` (bản gốc); bảng dưới chép lại lời vi để rà, kèm chỗ đã sửa so với nháp (doi-chieu-lncq.md §4, §8, §9).
**Lịch**: t1–t2 đối chiếu xong **trước M2** (M2 hiện t1–t2 cho chủ dự án); t3–t8, 30 trang Thư Tịch và mô tả store xong **trước khi khóa lời ở M4**.

**Nguồn, theo thứ tự ưu tiên**: (1) bản dịch in (Đinh Gia Khánh – Nguyễn Ngọc San, NXB Văn học) nếu chủ dự án cung cấp được bản chụp;
(2) bản điện tử công khai của bản dịch LNCQ (ghi URL, tên người dịch, ngày truy cập; trích nguyên văn đoạn liên quan);
(3) bản kể phổ biến trong sách giáo khoa / từ điển văn học (ghi nguồn). **Không tìm được nguồn cho một chi tiết** thì đổi nhãn sang `sang_tao`,
viết lại lời theo hướng "dựa theo bản kể phổ biến" hoặc bỏ chi tiết đó — **không chặn M4**.

Cột "Nhãn" là nhãn đã ký trong dữ liệu.

| id | Lúc hiện | Tên | Lời (vi) | Nhãn |
|---|---|---|---|---|
| `t1_len_bo` | Trước chương 1 (lần đầu) | Lên bờ | **Đã ký M2 (20/10/2026)**: Lạc Long Quân quen ở thủy phủ. Biển Đông có Ngư Tinh dài hơn năm mươi trượng, chân như rết, hại thuyền, ăn người. Long Quân thương dân, đi trừ yêu. *(Sửa so với nháp: "hại thuyền, ăn người" thay "nuốt thuyền"; cha mẹ Long Quân chuyển sang trang Thư Tịch `van_hoa_lac_long_quan` cho vừa 4 dòng — doi-chieu-lncq.md §3 dòng 1–5, §4.)* | tuong_truyen |
| `t2_ba_khuc` | Thắng chương 1 | Ba khúc | **Đã ký M2 (20/10/2026)**: Long Quân ném sắt nung đỏ vào miệng Ngư Tinh, chặt đuôi, phủ da lên núi, nay gọi Bạch Long Vĩ. Đầu hóa chó, bị chém, thành núi Cẩu Đầu; thân trôi tới Mạn Cầu. *(Sửa so với nháp: không chém một lần thành ba khúc mà chặt đuôi rồi chém đầu; da phủ lên **núi**, không phải đảo; **Mạn Cầu**, không phải Mạn Cấu — doi-chieu-lncq.md §3 dòng 6–10.)* | tuong_truyen |
| `t3_hang_cao` | Trước chương 2 | Hang cáo | **Đã ký M3 (28/10/2026)**, lời khóa trong `truyen.json`: Ở đất Long Biên, phía tây thành, cáo chín đuôi hơn nghìn năm sống trong hang đá. Nó hóa người áo trắng, cùng dân hát ca, dụ trai gái về hang. Long Quân bèn ra tay. *(Sửa so với nháp: nguồn không có "dân kêu cứu"; nó dụ trai gái về hang chứ không "bắt người đem đi"; "thành" là thành Thăng Long đời Lý, đất ấy xưa gọi Long Biên — doi-chieu-lncq.md §8.)* | tuong_truyen |
| `t4_dam_xac_cao` | Thắng chương 2 | Đầm Xác Cáo | **Đã ký M3 (28/10/2026)**: Long Quân sai quân thủy phủ dâng nước phá hang, bắt Hồ Tinh. Hang vỡ thành vực sâu, gọi là Đầm Xác Cáo, nay là Hồ Tây. Người ta lập đền ở đó để trấn yêu. *(Sửa so với nháp: Long Quân **sai quân thủy phủ** dâng nước; bỏ "giữa Hà Nội" vì Hồ Tây ở phía tây bắc Hà Nội; thêm đền trấn yêu có trong cả ba bản — doi-chieu-lncq.md §8.)* | tuong_truyen |
| `t5_cay_quy` | Trước chương 3 | Cây quỷ | **Đã ký M4 (29/10/2026)**: Thuở xưa, đất Phong Châu có cây chiên đàn cao vút, hạc về làm tổ nên gọi là Bạch Hạc. Mấy nghìn năm sau cây mục, hóa yêu, hay giết người. Long Quân vào rừng trừ yêu. *(Sửa so với nháp: nguồn ghi **đất Phong Châu, chỗ gọi Bạch Hạc**, không phải "rừng núi phía tây"; bỏ "rễ lan khắp nơi, cây con theo hầu" (không có nguồn; Rễ Quỷ, Mầm Gỗ là `sang_tao`). Câu cuối theo bản kể phổ biến (Long Quân diệt Mộc Tinh) — doi-chieu-lncq.md §9.2 dòng 1–4, 9.)* | tuong_truyen |
| `t6_chieng_trong` | Thắng chương 3 | Chiêng trống | **Đã ký M4 (29/10/2026)**: Bốn trống đồng cùng rền vang. Mộc Tinh khiếp tiếng trống, tự nhổ gốc, bỏ chạy khỏi Rừng Thiêng, lá rụng theo vệt chạy. Rừng lại yên. *(Đổi nhãn sang `sang_tao`: trong LNCQ, chiêng trống ca múa là trò của **pháp sư Văn Du Tường thời Đinh Tiên Hoàng** để dụ rồi giết Mộc Tinh, không phải quân Long Quân; "chạy về tây nam" không có nguồn (câu 西南 nói về biên giới) nên bỏ — doi-chieu-lncq.md §9.2 dòng 5–8.)* | sang_tao |
| `t7_day_dan` | Sau t6 | Dạy dân | **Đã ký M4 (29/10/2026)**: Yêu đã trừ, Long Quân dạy dân cày cấy, trồng dâu, cách ăn ở, rồi về thủy phủ. Hễ dân có việc, gọi to: “Bố ơi!”, là Ngài hiện về ngay. *(Sửa so với nháp: bỏ "Ngài dặn" (ghép hai chỗ của nguồn); dân tự gọi "Bố ơi" như LNCQ 逋乎何在 và bản phổ biến "khi có việc cần, thần mới hiện lên" — doi-chieu-lncq.md §9.2 dòng 9–11.)* | tuong_truyen |
| `t8_au_co` | Sau t7 | Gặp Âu Cơ | **Đã ký M4 (29/10/2026)**: Nàng Âu Cơ từ phương Bắc tới phương Nam, nơi nhiều hoa thơm cỏ lạ. Long Quân hóa làm chàng trai tuấn tú, ca hát, đánh trống đến đón. Hai người nên vợ chồng. *(Sửa so với nháp: bỏ "giữa núi rừng" (không có nguồn); "Còn tiếp" chuyển sang thẻ lời kết `ket` — doi-chieu-lncq.md §9.2 dòng 12–15.)* | tuong_truyen |

Chương 3 **không** kết bằng sự tích địa danh: trong game Mộc Tinh bị đuổi đi chứ không chết (`sang_tao`). Đã đối chiếu (doi-chieu-lncq.md §9):
trong LNCQ ("Truyện Mộc Tinh") **Long Quân không xuất hiện**; Kinh Dương Vương dùng phép thắng nó nhưng không trừ hẳn, dân lập đền tế nó bằng người
sống mỗi cuối năm và gọi là thần Xương Cuồng; tới thời Đinh Tiên Hoàng, pháp sư Văn Du Tường dùng trò đi dây, chiêng trống, ca múa dụ nó ra rồi giết.
Việc **Long Quân** diệt Mộc Tinh là của bản kể phổ biến "Con Rồng cháu Tiên" (sách Ngữ văn 6). Tích Xương Cuồng chỉ nằm ở trang Thư Tịch
`trum_moc_tinh` (móc truyện, viết nhẹ cho 12+). **Không** dùng câu "dân dựng đền thờ" ở lời kết (đền ấy là nơi thờ chính con yêu bằng tế người).

Lời kết chương 3 = t6 → t7 → t8 → thẻ **`ket`** (khóa `ket` ở gốc `truyen.json`, cùng lược đồ một tranh, không hình: "Từ cuộc gặp ấy mà có bọc trăm
trứng, nở ra trăm người con, nên người Việt vẫn tự gọi mình là con Rồng cháu Tiên. Truyện còn tiếp ở chương 4: Phong Châu.", `tuong_truyen`; tới 1.0.1 là "Còn tiếp: Bọc trăm trứng.", đổi ở 1.1.0 khi chương 4 phát hành, story 009). Hiện ở lần thắng
chương 3 đầu tiên (`TranhTruyen.chain`); xem lại được trong Thư Tịch.

### 1.4. Nhân vật

| Nhân vật | Vai | Hình | Nhãn |
|---|---|---|---|
| **Lạc Long Quân** | Người chơi duy nhất. Nòi rồng, sức mạnh nước (Hóa Rồng, Long Châu) | Tóc búi, áo lông vũ ngắn kiểu Đông Sơn, khố, vòng đồng; màu chủ đạo xanh ngọc + đồng | tuong_truyen (Hóa Rồng là `sang_tao` dựa trên nòi rồng) |
| **Ông Lão Chài** | Người bán ở Chợ phiên, nói 1 câu mỗi lần ghé (8 câu xoay vòng) | Nón lá, lưới, lưng còng; bóng hình đơn giản | sang_tao |
| **Thần Miếu** | Không hiện hình; Miếu là bàn thờ đá có khói hương, đèn | — | sang_tao |
| **Âu Cơ** | Chỉ xuất hiện ở tranh t8 (bóng hình). Chơi được ở 1.1 | Áo lông chim, đứng trên đỉnh núi | tuong_truyen |

Quy tắc hình ảnh tôn trọng: đền, miếu **không bao giờ bị phá** trong game (không có quái ở Miếu, không vỡ đồ thờ); **trống đồng là vật thể đặt
trên giá, đánh bằng dùi, không bao giờ là ô sàn để giẫm lên** (§5.3); Hồ Tinh hóa người là bóng người mặc áo lông chim trắng kiểu Đông Sơn (nguồn chỉ ghi "người áo trắng", 白衣; áo lông chim là chọn lựa mỹ thuật của game, doi-chieu-lncq.md §8),
tóc xõa, mặt để trống (bóng), lộ đuôi lửa cáo sau lưng — **không mặt nạ cáo**, **không gợi dục hóa**; Âu Cơ không gợi dục hóa.
Mọi hình theo danh sách cấm ở 06 §4 (không mặt nạ cáo kiểu Nhật, không torii, không mái cong kiểu chùa Trung Hoa/Nhật).

## 2. Quái thường: bảng chung

Cột: **Hình** = khung sprite (px) · **HB** = bán kính hitbox (px) · **Máu**, **Chạm** (sát thương khi chạm thân) và **Đạn** (sát thương mỗi viên)
ở phòng 1, trước nhân độ khó (02 §8) · **Tốc** = tốc chạy px/s · **Giá** = điểm ngân sách cho **một đơn vị hiện** (một con, hoặc cả bầy với quái
theo bầy). "Ưu tiên" trong ghi chú sơ đồ = trọng số rút loại quái đó ×3 (07 §6). Mọi quái thường là *Sáng tạo của game*.
Hành vi dùng 9 **kiểu AI** dùng lại (07 §8): `lao`, `huc`, `ban_thang`, `ban_toa`, `nem_vong`, `tach`, `bay`, `don_tho`, `khien`.

### 2.1. Chương 1 — Biển Đông

| id | Tên | Hình | HB | Máu | Chạm | Đạn | Tốc | Giá | Kiểu | Hành vi |
|---|---|---|---|---|---|---|---|---|---|---|
| `tom_binh` | Tôm Binh | 16×16 | 6 | 30 | 8 | 8 | 30 | 1 | `ban_thang` | Giữ khoảng cách 64–120 px. Ngắm 0,5 s (càng giơ, vạch mờ hướng bắn), bắn 1 viên 90 px/s, nghỉ 2,0 s |
| `cua_da` | Cua Đá | 20×16 | 8 | 80 | 12 | 10 | 28 | 2 | `khien` | Đi ngang về phía người chơi. Vỏ cứng: nhận ×0,6 sát thương. Mỗi 4 s giơ càng 1 s (mất giáp), bắn 2 viên ra hai bên 80 px/s |
| `sua_lua` | Sứa Lửa | 16×16 | 6 | 40 | 8 | 8 | 20 | 2 | `bay` + `ban_toa` | Bay qua nước/gai, trôi lượn sin. Mỗi 3,5 s sáng lên 0,6 s rồi nổ 8 viên tỏa tròn 70 px/s |
| `ca_kiem` | Cá Kiếm | 24×12 | 6 | 45 | 15 | — | 40 | 2 | `huc` | Vạch đỏ 0,6 s chỉ hướng, húc 200 px/s dài 120 px (chạm 15). Đâm tường thì choáng 0,8 s. Nghỉ 1,5 s |
| `oc_muon_hon` | Ốc Mượn Hồn | 16×16 | 7 | 50 | 10 | — | 24 | 2 | `tach` | Bò về phía người chơi. Chết thì vỡ vỏ thành 2 **Ốc Con** |
| `oc_con` | Ốc Con (quái phụ) | 10×10 | 4 | 12 | 6 | — | 50 | — | `lao` | Lao thẳng vào người chơi; không rơi vỏ sò |

### 2.2. Chương 2 — Long Biên (đêm)

| id | Tên | Hình | HB | Máu | Chạm | Đạn | Tốc | Giá | Kiểu | Hành vi |
|---|---|---|---|---|---|---|---|---|---|---|
| `cao_lua` | Cáo Lửa | 16×12 | 6 | 44 | 9 | — | 140 | 4 (bầy) | `lao` | Hiện theo bầy 2–3 (giá tính cho cả bầy). Rung mình 0,6 s rồi phóng thẳng về người chơi 1,0 s; nghỉ 1,4 s đi chậm 25 px/s (28/10 lượt 2: từ 2,5) |
| `ma_troi` | Ma Trơi | 12×16 | 5 | 40 | 10 | 8 | 0 | 2 | `don_tho` (dịch chuyển) | Mờ đi 0,5 s, vòng xanh báo chỗ mới 0,5 s, hiện ra, bắn quạt 3 viên ±15° 100 px/s; mỗi 3,5 s (28/10 lượt 2: từ 4,5) |
| `doi_dem` | Dơi Đêm | 16×12 | 5 | 28 | 7 | — | 45 | 1 | `bay` | Bay sin về phía người chơi (biên độ 12 px); trúng đòn thì bật lùi 16 px; chạm trúng người chơi thì bay lùi 1,0 s, 1,2 s mới chạm lại được (28/10 lượt 2: từ 2,0) |
| `ho_ly` | Hồ Ly Ảo Ảnh | 16×16 | 6 | 56 | 10 | 12 | 35 | 3 | `ban_thang` | Giữ khoảng cách 80–140. Bắn 2 viên liên tiếp (cách 0,15 s) 100 px/s, nghỉ 2,2 s. Mỗi 6 s tạo 2 bóng giả (máu 1, không bắn) sống 4 s. **Bản thật có đốm lửa cáo nhấp 4 Hz ở chóp đuôi**, bóng giả không có. Bóng giả trúng đòn thì tan và nổ 3 viên lửa cáo (loại B) 60 px/s, 8 |
| `yeu_binh` | Yêu Binh Khiên | 16×20 | 7 | 88 | 12 | — | 30 | 3 | `khien` | Khiên mặt trước (cung 120°) chặn đạn người chơi (trừ Xuyên Giáp, Rìu, Long Châu, đạn nảy). Quay về người chơi 90°/s. Trong 40 px: vạch 0,5 s rồi đâm giáo dài 32 px, sát thương 12; nghỉ 1,0 s giữa hai lần đâm (29/10 lượt 3: 1,1 → 1,0; 28/10 lượt 2: từ 0,6 / 1,6) |

### 2.3. Chương 3 — Rừng Thiêng

**Máu 29/10 (story 006 AC4, `bao-cao/2026-10-29-can-bang-c3-story006.md`)**: số đầu 90 / 120 / 25 / 100 / 300 / 60 cho bot `trung_binh` hồ sơ `giua_game` thắng chương 3 **0,7%** (cần 25–35%; 76% lượt chết trước phòng 10): máu quái chương 3 gấp ≈ 2 lần chương 2 mà hệ số meta chỉ tăng ×1,26 (02 §11.1), phòng dài ra là ăn thêm đạn. Giảm còn ≈ ×0,53 (lượt thử trước: ×0,7 → 7%, ×0,6 → 16%, ×0,6 + sát thương ×0,85 → 22%, ×0,5 + ×0,85 → 41% — số của lượt bị dừng giữa chừng, không đo lại); sát thương giữ nguyên để đòn trúng chương 3 vẫn 15–30 (02 §13). **Đo lại với số mới, 200 lượt: thắng 28,5%, phòng chết trung vị 13, qua phòng 10 76,5%.**

| id | Tên | Hình | HB | Máu | Chạm | Đạn | Tốc | Giá | Kiểu | Hành vi |
|---|---|---|---|---|---|---|---|---|---|---|
| `nam_doc` | Nấm Độc | 16×16 | 6 | 48 | 10 | 15 | 0 | 2 | `ban_toa` | Đứng yên. Mỗi 3 s phồng 0,5 s rồi phun 6 bào tử tỏa 80 px/s. Chết để lại **mây độc** bán kính 20 px trong 3 s (8 mỗi 0,5 s, màu tím xanh rõ) |
| `re_quy` | Rễ Quỷ | 16×16 | 6 | 64 | 12 | 14 | 0 | 3 | `don_tho` | Chui xuống 1 s; vết nứt + vòng đỏ 0,7 s dưới chỗ người chơi; trồi lên bán kính 12 px sát thương 25; đứng trên mặt 2 s, bắn 1 viên 90 px/s |
| `ong_vo_ve` | Ong Vò Vẽ | 10×10 | 4 | 13 | 10 | — | 80 | 3 (bầy) | `bay` + `lao` | Bầy 5 (giá tính cho cả bầy). Bay vòng quanh người chơi bán kính 60 trong 2 s, rồi từng con (cách 0,3 s) nháy 0,45 s và lao 120 px/s |
| `khi_nem` | Khỉ Ném Quả | 16×16 | 6 | 52 | 10 | 22 | 50 | 2 | `nem_vong` | Nhảy giữa các điểm cao `h` của sơ đồ (chỉ hiện ở sơ đồ có ≥ 3 điểm `h`, 07 §6). Ném quả: vòng đỏ bán kính 16 px báo 0,9 s tại chỗ người chơi, quả rơi gây 22. Mỗi 2,5 s |
| `moc_nhan` | Mộc Nhân | 24×24 | 9 | 160 | 18 | 15 | 22 | 4 | `lao` + `ban_toa` | Đi chậm về phía người chơi. Mỗi 4 s dậm đất: vòng đỏ bán kính 32 px 0,7 s → 28 sát thương trong vòng + 12 viên tỏa 70 px/s |
| `mam_go` | Mầm Gỗ (quái phụ của Mộc Tinh) | 12×12 | 5 | 32 | 15 | — | 30 | — | `lao` | Đi về phía người chơi; không rơi vỏ sò |

## 3. Chương 1 — Biển Đông

**Bối cảnh**: bãi cát, rạn san hô, thuyền đắm, hang đá ngầm; trời sáng, nước xanh ngọc, bọt trắng. Bảng màu 06 §2.

### 3.1. Sơ đồ phòng

Mỗi sơ đồ là lưới chữ 16 × 26 (07 §6). Mặc định quái được phép = cả 5 quái của chương. Sơ đồ `c{n}_01` của mỗi chương là `so_do_phong_1`
(luôn dùng cho phòng 1) và **vẫn nằm trong bể ngẫu nhiên** của các phòng sau (02 §1.1).

**Sơ đồ dùng chung** (mọi chương, viền trang trí và tile theo chương):

| id | Loại | Nội dung |
|---|---|---|
| `c0_huong_dan` | `huong_dan` | Phòng 0 "Bãi Biển" (05 §7.1): bãi cát, 1 tảng đá `#` giữa phòng để dạy "đứng sau đá chặn đạn", ≥ 4 điểm `s` |
| `chung_mieu` | `mieu` | Miếu (phòng 5, 15): bàn thờ `M` giữa nửa trên, cửa `D`, không điểm hiện |
| `chung_cho` | `cho` | Chợ phiên (phòng 11): thúng `C` và Ông Lão Chài, cửa `D`, không điểm hiện |

| id | Tên | Địa hình | Ghi chú quái |
|---|---|---|---|
| `c1_01` | Bãi Cát | Trống, 4 tảng đá `#` rải | `so_do_phong_1` (dễ) |
| `c1_02` | Rạn San Hô | 4 cụm san hô `#` 2×2 | |
| `c1_03` | Thuyền Đắm | Thân thuyền `#` chéo giữa phòng | |
| `c1_04` | Lạch Nước | Dải nước `~` ngang giữa, 2 cầu đá | Cá Kiếm không hiện trên cầu |
| `c1_05` | Hang Ngầm | Tường hai bên, hành lang rộng 8 ô | Tối đa 1 Cá Kiếm |
| `c1_06` | Bãi Nhím Biển | 10 ô gai `^` rải | |
| `c1_07` | Vũng Triều | 4 vũng `~` 3×3 | |
| `c1_08` | Cột Đá | Lưới cột `#` 3 × 4 | |
| `c1_09` | Đầm Muối | Tường hình chữ U | |
| `c1_10` | Bến Chài | Chòi, cọc lưới `#` | |
| `c1_11` | Hai Hồ | 2 hồ `~` 4×8 hai bên | Sứa Lửa ưu tiên hiện trên hồ |
| `c1_12` | Mê Cung San Hô | Nhiều `#` ziczac | Không quá 2 Cua Đá |
| `c1_phu` | Hồ Thuồng Luồng | Hồ `~` 6 × 10 giữa phòng | Trùm phụ |
| `c1_tru` | Cửa Biển | Hàng 1–8 là biển `~`, bờ đá hàng 9–24; 2 ô lò rèn `L` ở góc dưới; không có cửa (thắng là sang tranh) | Trùm |

### 3.2. Trùm phụ — Thuồng Luồng (phòng 10)

*Sáng tạo của game* (thuồng luồng là linh vật dân gian vùng sông nước). **Máu 1.200**. Ghép mảnh: đầu 24 × 24 + 7 đốt 16 × 16 + đuôi 16 × 16.
Chỉ đầu nhận ×1; các đốt nhận ×0,5. Chu kỳ đòn: A → B → A → C, nghỉ 1,0 s giữa các đòn. **Ác Mộng**: A → B → D → A → C. 28/10 (story 002, `bao-cao/2026-10-28-can-bang-c1-story002.md`): sát thương A / B / C ×1,25 để bot `trung_binh` qua phòng 10 về ≤ 65% (02 §13); máu và báo trước giữ nguyên.

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| A. Bơi vòng | — (đạn chậm) | Bơi quanh mép hồ 3 s; đuôi thả 1 viên 60 px/s mỗi 0,5 s, sát thương 10 (28/10: data 8 → 10, khớp lại số này) |
| B. Lặn – trồi | Bóng đen 1,0 s, vòng đỏ 0,6 s cuối | Bóng đuổi tới chỗ người chơi; trồi lên bán kính 20 px sát thương 25 + vòng 10 viên 90 px/s (12) (28/10: 20 / 10 → 25 / 12) |
| C. Quẫy đuôi | Hình quạt đỏ 90° bán kính 64 px, 0,7 s | Quét sát thương 27 (28/10: 22 → 27) |
| Ác Mộng D | Vạch 0,6 s | Phun 3 tia nước thẳng 140 px/s, mỗi tia 5 viên nối nhau (12) |

### 3.3. Trùm — Ngư Tinh (phòng 20)

*Tương truyền* (đã ký M2): cá thành tinh ở Biển Đông, mình như rắn, dài hơn năm mươi trượng, nhiều chân như rết, hại thuyền ăn người; Long Quân ném khối sắt nung đỏ vào miệng, chặt đuôi, chém đầu (doi-chieu-lncq.md §3).
**Máu 7.500** (§6); chuyển pha ở 66% (4.950) và 33% (2.475). Ghép mảnh: đầu 48 × 40 (miệng 3 khung: đóng, hé, há), 10 đốt thân 24 × 24 có chân rết
(2 khung), đuôi 32 × 24. **Miệng** là điểm yếu ×3 khi đang há.

**Pha 1 — "Ngư Tinh trồi lên"** (100–66%). Chu kỳ A → B → A → C.

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| A. Phun nước | Miệng hé sáng 0,6 s | 3 loạt cách 0,4 s, mỗi loạt 5 viên quạt 60°, 110 px/s, sát thương 12 |
| B. Trườn lên bờ | Lặn 0,4 s; bóng đen đuổi người chơi 1,4 s (80 px/s); vòng đỏ bán kính 28 px 0,8 s | Trồi lên sát thương 25; đầu nằm trên bờ 2 s (cơ hội đánh đầu) rồi rút về biển |
| C. Há miệng | Miệng đỏ rực + tiếng gầm 0,8 s | Há 2,5 s: hút người chơi về phía miệng 30 px/s; chạm miệng 30 sát thương |

**Pha 2 — "Ngư Tinh nổi giận"** (66–33%). Chu kỳ A → D → B → E → C.

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| D. Sóng quét | 1,0 s: cả sàn tô đỏ nhạt, **khe an toàn** rộng 32 px tô xanh | Sóng ngang quét từ trên xuống 120 px/s qua toàn sàn, sát thương 20; khe không bị trúng. Vị trí khe theo seed |
| E. Gọi cá | Tiếng tù và 0,6 s | 2 Cá Kiếm hiện (vòng 0,6 s), tối đa 4 con sống |

**Pha 3 — "Lò rèn đỏ lửa"** (< 33%). Chu kỳ A' → C' → B → F → C'. A' = A với 7 viên, loạt cách 0,3 s; C' = C há 3,0 s, hút 40 px/s.

| Cơ chế / đòn | Chi tiết |
|---|---|
| **Khối Sắt Nung** | 2 lò rèn `L` ở hai góc dưới bật lửa. Người chơi đi qua lò (bán kính 10 px) → nhặt 1 khối (hiện trên đầu, mang tối đa 1; lò hồi 6 s). Khi đang mang, miệng đang há và có đường bắn thẳng → đòn đánh kế tiếp là **ném sắt nung** (200 px/s) thay đòn vũ khí. Trúng miệng: **240 sát thương cố định** + Ngư Tinh **Choáng 4 s** (mọi đòn trúng thân ×2 trong lúc choáng). Trượt (miệng khép trước khi tới): khối rơi, tan, phải lấy lại |
| F. Vòng sóng | Mỗi lần trồi (B): thêm vòng 16 viên 90 px/s (12) |
| Ác Mộng G. Chân rết | Chỉ ở pha 3, **gắn vào B**: lúc đầu nằm trên bờ, 10 đốt thân nháy 0,5 s rồi mỗi đốt bắn 1 viên thẳng xuống 70 px/s (12). Chu kỳ không đổi |

Gợi ý lần đầu vào pha 3 (dải chữ 3 s): "Nhặt sắt nung ở lò, ném vào miệng Ngư Tinh!". Không bắt buộc dùng sắt nung để thắng.
**Chết**: thân vỡ thành ba khúc (đầu, thân, đuôi văng ba hướng), chậm thời gian 1,2 s → tranh `t2_ba_khuc`.

## 4. Chương 2 — Long Biên, hang cáo

**Bối cảnh**: đêm sương ở vùng Long Biên: đường làng, rừng tre, đầm sương, cửa hang và hang thạch nhũ; tím than, đỏ lửa cáo, xanh ma trơi.

### 4.1. Sơ đồ phòng

| id | Tên | Địa hình | Ghi chú quái |
|---|---|---|---|
| `c2_01` | Đường Làng Đêm | Hai hàng rào tre `#` ngắn | `so_do_phong_1` |
| `c2_02` | Rừng Tre | Bụi tre `#` 1×2 rải dày | |
| `c2_03` | Ruộng Bỏ Hoang | Bờ ruộng `#` thấp chia ô, ô nước `~` | |
| `c2_04` | Cửa Hang | Tường đá hình phễu | |
| `c2_05` | Hang Thạch Nhũ | Cột thạch nhũ `#` 1×1 dày | Không Yêu Binh |
| `c2_06` | Đầm Sương | 3 đầm `~` | Dơi ưu tiên |
| `c2_07` | Cầu Tre | Dải `~` dọc giữa, 3 cầu | |
| `c2_08` | Lò Gạch Cũ | 2 lò `#` 3×3 | |
| `c2_09` | Bãi Lau | Gai lau `^` thành vệt | |
| `c2_10` | Hang Đá Vôi | Tường không đều | |
| `c2_11` | Hai Ngả | Tường giữa chia 2 hành lang, nối ở trên và dưới | Không quá 2 Ma Trơi |
| `c2_12` | Vực Đá | Vực `~` chữ thập | |
| `c2_phu` | Hang Cáo Nhỏ | 4 cột đá | Trùm phụ |
| `c2_tru` | Hang Hồ Tinh | Hang lớn 4 cột `#`; 2 mép trái/phải sẽ ngập ở pha 3; không có cửa | Trùm |

### 4.2. Trùm phụ — Cáo Ba Đuôi (phòng 10)

*Sáng tạo của game*. **Máu 1.700** (§6). Hình 32 × 32 + 3 đuôi (chuỗi 3 đốt 10 × 10 mỗi đuôi). Chu kỳ A → B → A → C (Ác Mộng: không đổi, D gắn vào B).

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| A. Lửa cáo | Tụ lửa ở 3 đuôi 0,5 s | 3 quả lửa đuổi người chơi (quay 60°/s, 60 px/s, sống 4 s), mỗi quả 14 |
| B. Vồ chéo | Vạch đỏ 0,6 s | Lao 220 px/s hết chiều phòng, 22; đâm tường choáng 1 s |
| C. Phân thân | Khói 0,4 s | 1 bản giả 6 s (máu 1, không đánh, **không có lửa ở 3 chóp đuôi** như bản thật). Bản giả trúng đòn: tan, nổ 4 viên lửa cáo (loại B) chéo 60 px/s, 10 |
| Ác Mộng D | Gắn vào B | Sau mỗi lần vồ: 8 viên tỏa tròn 90 px/s (12) |

### 4.3. Trùm — Hồ Tinh chín đuôi (phòng 20)

*Tương truyền* (đã đối chiếu, doi-chieu-lncq.md §8): cáo chín đuôi hơn nghìn năm, hang dưới núi đá nhỏ phía tây thành (Thăng Long, xưa là đất Long Biên), hóa người áo trắng dụ trai gái về hang; Long Quân sai quân thủy phủ dâng nước phá hang. Việc Long Quân tự vào hang đánh là khung của game (`sang_tao`).
**Máu 5.500** (§6; 28/10, trước 8.000), thanh máu chia **9 đốt** (mỗi đốt ≈ 611). Hình: thân cáo 64 × 48 + **9 đuôi** (mỗi đuôi chuỗi 3 đốt 12 × 12). Mất một đốt máu →
một đuôi rụng (bất tử 1 s, rung) và rơi thành 1 **Cáo Lửa** (tối đa 3 Cáo Lửa sống).

**Pha 1 — đuôi 9→7, "Cáo già nghìn năm"**. Chu kỳ A → B → A → C.

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| A. Lửa cáo | Tụ lửa 0,6 s | 3 quả lửa đuổi (như trùm phụ, quay 60°/s), mỗi quả 16 |
| B. Móng vuốt | Giơ vuốt 0,5 s | Quạt 5 viên 100 px/s, 15 |
| C. Vồ | Vạch đỏ 0,6 s | Lao 230 px/s, 24 |

**Pha 2 — đuôi 6→4, "Hóa người"**. Chu kỳ D → A → E → B.

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| D. Ba bóng người | Khói 0,6 s | Hóa 3 bóng người áo lông chim trắng (§1.4) ở 3 chỗ cách nhau ≥ 96 px; **chỉ bản thật lộ đuôi lửa cáo sau lưng** (3 lưỡi lửa màu lửa cáo, viền trắng ngà 1 px, nhấp 3 Hz — đọc được trên nền đêm và Ác Mộng, kiểm bằng `kiem_doc_duoc.py`). Mỗi bản bắn quạt 3 viên 90 px/s (10) mỗi 2,5 s. Bản giả máu 1: trúng đòn thì tan và **nổ 4 viên lửa cáo** chậm 60 px/s (10) **và hồi cho Hồ Tinh 1% máu tối đa** (không vượt mức đốt hiện tại). Tự ngắm chọn bản gần nhất (02 §2.2), nên người chơi phải áp sát bản thật. Kéo dài 6 s hoặc tới khi bản thật trúng 3 đòn |
| E. Mưa lửa | 6 vòng đỏ bán kính 14 px quanh người chơi, 0,8 s | Lửa rơi, 20 mỗi vòng |

**Pha 3 — đuôi 3→1, "Long Quân dâng nước"**. Chu kỳ A → F → C → B.

| Cơ chế / đòn | Chi tiết |
|---|---|
| **Nước dâng** | Bắt đầu pha: dải chữ "Long Quân dâng nước phá hang!". Mỗi 7 s, nước nông `,` lấn thêm 1 cột ô từ mỗi mép trái/phải, tối đa 3 cột mỗi bên (sàn khô còn 8/14 ≈ 57%). Trong nước nông: **người chơi chạy chậm 25% nhưng +20% tốc đánh**; Hồ Tinh trong nước chậm 40% và nhận +20% sát thương |
| F. Bão lửa | Tụ lửa ở tâm 0,8 s; 2 nhánh xoắn, mỗi 0,15 s một viên, quay 90°/s trong 3 s (90 px/s, 14) |
| Ác Mộng G | Bị động, mọi pha: mỗi đuôi rụng sinh 2 Cáo Lửa (tối đa 4). Chu kỳ không đổi |

**Chết**: Hồ Tinh chìm xuống nước, hang sụp, nước tràn → tranh `t4_dam_xac_cao`.

## 5. Chương 3 — Rừng Thiêng

**Bối cảnh**: rừng già (Rừng Thiêng). Đã đối chiếu M4: LNCQ đặt cây Mộc Tinh ở **đất Phong Châu, chỗ gọi Bạch Hạc** (峰州之地 … 白鶴), nên t5 và trang
Mộc Tinh dùng địa danh này; tên chương vẫn là "Rừng Thiêng". Ghi chú cũ "Phong Châu chưa có nguồn / có sau thời Long Quân" là sai: Phong Châu là tên
người chép truyện dùng (như "thành Thăng Long" ở truyện Hồ Tinh), doi-chieu-lncq.md §9.2 dòng 3. Cảnh:
rễ khổng lồ, bãi nấm, suối, ruộng bậc thang; xanh rêu, nâu gỗ, vàng nấm, đom đóm.

### 5.1. Sơ đồ phòng

| id | Tên | Địa hình | Ghi chú quái |
|---|---|---|---|
| `c3_01` | Bìa Rừng | Vài gốc cây `#` | `so_do_phong_1` |
| `c3_02` | Rễ Khổng Lồ | Rễ `#` uốn dài | |
| `c3_03` | Suối Rừng | Suối `~` chéo, 2 đá kê | |
| `c3_04` | Bãi Nấm | Ít tường, rộng | Nấm Độc ưu tiên |
| `c3_05` | Cây Đổ | Thân cây `#` ngang, 2 lối vòng | |
| `c3_06` | Bụi Gai | Gai `^` thành cụm | |
| `c3_07` | Ruộng Bậc Thang | Bờ `#` ngang so le | Khỉ ưu tiên |
| `c3_08` | Rừng Trúc | Trúc `#` 1×1 dày | Không Mộc Nhân |
| `c3_09` | Đầm Lá Mục | 3 vũng `~` + gai | |
| `c3_10` | Vòng Cây Cổ | Vòng cây `#` có 4 lối | |
| `c3_11` | Thác Nhỏ | Vực `~` ở trên, bờ đá | |
| `c3_12` | Lối Rễ | Hành lang rễ ziczac | Không quá 1 Mộc Nhân |
| `c3_phu` | Hang Rết | Đất trống, 6 tảng đá | Trùm phụ |
| `c3_tru` | Gốc Cây Quỷ | Gốc Mộc Tinh ở giữa nửa trên; **4 trống đồng trên giá** `T` thành hình vuông cạnh 144 px ở nửa dưới (cột 3 và 12, hàng 12 và 21); không có cửa | Trùm |

### 5.2. Trùm phụ — Rết Tinh (phòng 10)

*Sáng tạo của game*. **Máu 1.900** (§6; 29/10, trước 2.100). Ghép mảnh: đầu 24 × 24 + 11 đốt 14 × 14 có chân. Đầu ×1, đốt ×0,5. Chu kỳ A → B → A → C (Ác Mộng: không đổi, D gắn vào A).

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| A. Bò ziczac | 3 đốt cuối nháy 0,5 s trước mỗi lần rẽ | Bò quanh phòng 100 px/s 4 s; mỗi lần rẽ, 3 đốt cuối mỗi đốt bắn 2 viên ngang 90 px/s (14). Chạm đầu 14 |
| B. Chui đất | Vết nứt chạy về người chơi 1,2 s, vòng đỏ 0,7 s | Trồi lên bán kính 20 px, 26 |
| C. Phun độc | Đầu ngẩng 0,5 s | Quạt 5 viên 100 px/s (16) |
| Ác Mộng D | Gắn vào A | Khi bò để lại vệt độc 2,5 s (8 mỗi 0,5 s), màu tím xanh như mây độc (29/10: từ 1,5 s — 1,5 s × 100 px/s ≈ chiều dài thân, vệt khuất dưới thân) |

### 5.3. Trùm — Mộc Tinh (phòng 20)

*Tương truyền* (đã ký M4, §1.3): cây chiên đàn ở Phong Châu sống mấy nghìn năm, mục rồi thành tinh (LNCQ). *Sáng tạo của game*: Long Quân dùng bốn trống đồng đuổi nó chạy khỏi rừng — trong LNCQ chiêng trống là trò của pháp sư thời Đinh, và nó bị giết chứ không chạy.
**Máu 4.300** (§6; 29/10 theo bot đo, trước 6.800); chuyển pha ở 66% và 33%. Ghép mảnh: thân 96 × 96 (mặt quỷ trên vỏ, 2 khung mắt), 2 cành tay (chuỗi 4 đốt 16 × 16), rễ 16 × 16 lặp.
**Giáp vỏ cây**: nhận ×0,5 sát thương trừ khi đang phá giáp.

**Cơ chế 4 trống đồng** (mọi pha):
- 4 trống đồng **đặt trên giá** (ô `T`: vật thể chặn đi, không chặn đạn) thành hình vuông cạnh 144 px ở nửa dưới phòng (§5.1). Không phải ô sàn: không ai giẫm lên trống.
- Người chơi tới gần (tâm cách tâm trống ≤ 18 px) → Long Quân **vung dùi đánh** (hoạt cảnh 0,15 s, không chặn di chuyển, không hủy hồi đòn).
  Khi Hóa Rồng, đầu rồng chạm trống cũng đánh.
- Trống sáng **18 s** (tiếng trống, bộ đếm "Trống 2/4" trên HUD). **Đủ 4 trống sáng cùng lúc** → Mộc Tinh **phá giáp 6 s** (nhận ×1,5) và Choáng 2 s đầu;
  4 trống tắt, nghỉ 10 s mới đánh lại được.
- Đi qua 4 trống theo 3 cạnh hình vuông ≈ 432 px ≈ 6 s ở tốc gốc 72 px/s, còn ≥ 12 s để né và bắn. Vệt rễ gai pha 3 không bao giờ phủ ô kề trống.
- Ước tính phá giáp mỗi ≈ 28 s → V_tb ≈ (22 × 0,5 + 6 × 1,5) / 28 ≈ **0,71** (§6). Bot kiểm 02 §13.
- Gợi ý lần đầu (dải chữ): "Đánh đủ bốn trống đồng để phá giáp Mộc Tinh!".

**Pha 1 — "Cây quỷ nghìn năm"** (100–66%). Đứng yên giữa nửa trên. Chu kỳ A → B → C → A.

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| A. Rễ trồi | 3 vạch nứt ngang hoặc dọc, 0,8 s | Rễ trồi dọc vạch rộng 12 px, 24 |
| B. Mưa lá | Tán lá rung 0,6 s | 2 nhánh xoắn, 80 px/s, 4 s (không quá 60 viên trên màn), 14 |
| C. Mọc cây con | Mầm nhú 0,6 s | 2 Mầm Gỗ, tối đa 4 |

**Pha 2 — "Cành quỷ vươn"** (66–33%). Chu kỳ A → D → B' → C → D. B' = B với 3 nhánh.

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| D. Cành quét | Dải đỏ cao 24 px ngang nửa phòng, 0,7 s | Cành tay quét ngang, 28 |

**Pha 3 — "Mộc Tinh bỏ chạy"** (< 33%). Tự nhổ gốc (hoạt cảnh 1,5 s, bất tử), rồi **đuổi theo người chơi** 28 px/s (chạm 30), để lại vệt rễ
(ô gai tạm 4 s). Giáp vẫn còn; 4 trống vẫn dùng được và làm nó Choáng 3 s. Chu kỳ A (rễ trồi theo vết chân) → B → A. **Ác Mộng**: A → B → E → A.

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| Ác Mộng E. Rễ trói | Vòng xanh lá bán kính 12 px dưới chân người chơi, 0,6 s | Trúng: người chơi bị Trói 0,6 s (không mất máu) |

**Thua trận** (máu về 0): Mộc Tinh khiếp tiếng trống, bỏ chạy khỏi phòng qua góc dưới bên trái (tây nam), lá rụng theo vệt chạy — nó bị đuổi đi, không chết (§1.3) → tranh `t6_chieng_trong`, `t7_day_dan`, `t8_au_co`.

## 6. Số liệu trùm tóm tắt

Máu tính theo công thức 02 §11.1: `máu = DPS_hiệu_dụng × T_giữa × V_tb`, làm tròn tới 100.

| Trùm | DPS hiệu dụng (02 §11.1) | T_giữa | V_tb (cơ chế) | Máu | Ác Mộng (×1,6) | Thời lượng mục tiêu | Đạn tối đa |
|---|---|---|---|---|---|---|---|
| Thuồng Luồng | 21 (ch1, phòng 10) | 60 s | 1,0 (ngắm đầu) | 1.200 | 1.920 | 45–75 s | 30 |
| Ngư Tinh | 48 (ch1, phòng 20) | 120 s | ≈ 1,3 (miệng ×3, choáng ×2, sắt nung 240) | 7.500 | 12.000 | 90–150 s | 30 |
| Cáo Ba Đuôi | 28 (ch2, phòng 10; đo 28/10: 26) | 60 s | 1,0 | 1.700 | 2.720 | 45–75 s (đo 28/10: 64,5 s) | 45 |
| Hồ Tinh | 40 (ch2, phòng 20; đo 28/10, bảng cũ 64) | 120 s | ≈ 1,15 (nước dâng ×1,2 ở pha 3; bản giả hồi 1%) | 5.500 | 8.800 | 90–150 s (đo 28/10: 140,3 s) | 45 |
| Rết Tinh | 31 (ch3, phòng 10; 29/10 tính lại ×1,47, bảng cũ 35; đo luyện trùm 28,5) | 60 s | 1,0 | 1.900 | 3.040 | 45–75 s (đo luyện trùm 29/10: 67,2 s; lượt chương 3 thật 29/10 lượt 2, 200 lượt `giua_game`: 56,9 s, hạ 87%; `hoan_hao` luyện trùm 20 seed 29/10 tối: Thường 66,5 s, Ác Mộng 76,0 s, 0 chết) | 60 |
| Mộc Tinh | 70 (ch3, phòng 20; 29/10 tính lại ×1,47, bảng cũ 80) | 120 s | ≈ 0,71 theo công thức; **đo ≈ 0,4** (đi đánh trống là không bắn — 02 §11.1) | 4.300 (theo đo; công thức 6.000) | 6.880 | 90–150 s (đo luyện trùm 29/10: 139,3 s; lượt chương 3 thật 29/10 lượt 2, 200 lượt `giua_game`: 110,6 s, hạ 84%, phá giáp trung vị 6,5; `hoan_hao` luyện trùm 20 seed 29/10 tối: Thường 123,6 s, Ác Mộng 136,1 s, 0 chết) | 60 |

Máu trùm **không** nhân theo chỉ số phòng (02 §8). Bot đo lại thời lượng; lệch thì sửa DPS ở 02 §11.1 rồi tính lại cột Máu.

**Sát thương chạm thân** (trước nhân độ khó; luật 02 §5.1: > 15 thì mảnh đó phải ≤ 40 px/s hoặc chỉ gây chạm trong đòn đã báo):

| Trùm | Mảnh chính | Đốt / đuôi / cành | Ghi chú |
|---|---|---|---|
| Thuồng Luồng | Đầu 12 | Đốt 8, đuôi 8 | Thân ở trong hồ `~`, chỉ chạm được khi người chơi sát mép; trồi lên (B) 25 là đòn đã báo |
| Ngư Tinh | Đầu 14 (khi nằm trên bờ) | Đốt 10, đuôi 10 | Trồi lên (B) 25 và chạm miệng khi há (C) 30 là đòn đã báo; ngoài lúc đó miệng tính như đầu |
| Cáo Ba Đuôi | Thân 12 | Đuôi 0 (không gây chạm) | Vồ (B) 22 là đòn đã báo |
| Hồ Tinh | Thân 14 | Đuôi 0 | Vồ (C) 24 là đòn đã báo; bóng người (pha 2) chạm 0 |
| Rết Tinh | Đầu 14 | Đốt 8 | Trồi lên (B) 26 là đòn đã báo |
| Mộc Tinh | Thân 12 (pha 1–2, đứng yên); **30 ở pha 3** (đuổi 28 px/s ≤ 40) | Cành 0 ngoài đòn D (cành quét 28 là đòn đã báo); rễ trồi chỉ gây sát thương trong đòn A | Mầm Gỗ chạm 15 (bảng §2.3) |

Lược đồ `assets/data/trum/<id>.json` có `manh[].cham` cho từng mảnh (07 §5).

## 7. Nguồn và chỗ sáng tạo

Cột "Nhãn" là nhãn đã ký (M2 chương 1, M3 chương 2, M4 chương 3 và lời kết); trong dữ liệu không còn mục `chua_doi_chieu` (§1.2).

| Chi tiết | Nhãn | Nguồn / lý do |
|---|---|---|
| Lạc Long Quân (Sùng Lãm), con Kinh Dương Vương và Long Nữ, quen ở dưới nước | tuong_truyen | LNCQ, "Truyện Hồng Bàng" |
| Long Quân diệt Ngư Tinh, Hồ Tinh, Mộc Tinh | tuong_truyen (**đã ký M4**) | Ngư Tinh, Hồ Tinh: LNCQ (truyện riêng). Mộc Tinh: **chỉ** bản kể phổ biến "Con Rồng cháu Tiên" (Ngữ văn 6: "Thần giúp nhân dân diệt trừ Ngư tinh, Hồ tinh, Mộc tinh"); LNCQ không có Long Quân trong truyện Mộc Tinh (doi-chieu-lncq.md §9) |
| Khối sắt nung ném vào miệng Ngư Tinh, chém ba khúc | tuong_truyen (**đã ký M2**) | LNCQ. Chính xác: chặt đuôi, rồi chém đầu; thân trôi đi (doi-chieu-lncq.md §3 dòng 6–7) |
| Ba khúc thành địa danh (Cẩu Đầu, Mạn Cầu, Bạch Long Vĩ) | tuong_truyen (**đã ký M2**) | LNCQ. **Mạn Cầu** (không phải Mạn Cấu); da phủ lên **núi**, không phải đảo (doi-chieu-lncq.md §3 dòng 8–10) |
| Ngư Tinh có chân như rết | tuong_truyen (**đã ký M2**) | LNCQ 多足，似蜈蚣形 (doi-chieu-lncq.md §3 dòng 11) |
| Cáo chín đuôi, hang đá tây Long Biên, hóa người bắt dân | tuong_truyen (**đã ký M3**) | LNCQ, "Truyện Hồ Tinh" (N1/N2/N3, doi-chieu-lncq.md §8). Chính xác: hang dưới núi đá nhỏ phía tây **thành Thăng Long** (đất xưa gọi Long Biên); hóa **người áo trắng**, cùng ca hát, **dụ trai gái** về hang |
| Dâng nước phá hang, Đầm Xác Cáo → Hồ Tây | tuong_truyen (**đã ký M3**) | LNCQ, "Truyện Hồ Tinh". Chính xác: Long Quân **sai quân thủy phủ** dâng nước; có lập đền trấn yêu (tên đền khác nhau giữa các bản); Hồ Tây ở **tây bắc** Hà Nội, không phải "giữa Hà Nội" |
| Mộc Tinh là cây chiên đàn mấy nghìn năm thành tinh | tuong_truyen (**đã ký M4**) | LNCQ "Truyện Mộc Tinh" (N1/N2/N3): cây **chiên đàn** (旃檀) ở **đất Phong Châu**, chỗ gọi **Bạch Hạc** (hạc làm tổ). Ghi chú cũ "Phong Châu chưa có nguồn" là sai |
| Chiêng trống đuổi Mộc Tinh chạy về tây nam | sang_tao (**đã ký M4**) | LNCQ: Kinh Dương Vương thắng nó một phần bằng phép; về sau **pháp sư Văn Du Tường** (N1 文俞祥; N2 ghi Du Văn Tường, N3 Dũ Văn Mâu 愈文牟) thời Đinh Tiên Hoàng dùng trò đi dây, **chiêng trống, ca múa ồn ào** dụ nó ra rồi **giết** nó. Không có quân Long Quân, không có "chạy về tây nam". Cơ chế trống và lời t6 là `sang_tao` dựa trên chiêng trống trong tích |
| Kết cục: Mộc Tinh thành yêu Xương Cuồng, tiếp tục hại người, được thờ bằng tế người | tuong_truyen (**đã ký M4**, chỉ ở trang Thư Tịch `trum_moc_tinh`) | LNCQ: dân lập đền, mỗi năm (30 tháng chạp) tế người sống, gọi nó là thần Xương Cuồng (猖狂神) — trước khi bị pháp sư giết, không phải sau khi "chạy". Không vào lời kết |
| Long Quân dạy dân trồng trọt; dân có việc thì gọi "Bố ơi" là Ngài tới | tuong_truyen (**đã ký M4**) | LNCQ "Truyện Hồng Bàng" (教民耕稼農桑; 民有事則揚聲呼龍君曰「逋乎何在」…龍君即來) và bản phổ biến. Không có lời "dặn" (câu 有事相聞 là lời nói với Âu Cơ khi chia con) |
| 9 đốt máu = 9 đuôi; nước dâng làm hẹp sàn | sang_tao | Diễn cơ chế từ tích |
| 4 trống đồng phá giáp; lò rèn | sang_tao | Diễn cơ chế từ tích (trống: từ chiêng trống của pháp sư trong truyện Mộc Tinh) |
| Thuồng Luồng, Cáo Ba Đuôi, Rết Tinh; 15 quái thường | sang_tao | Linh vật/sinh vật dân gian, dựng cho lối chơi. Chương 2 (đã ký M3): truyện Hồ Tinh chỉ có **một** con cáo chín đuôi, không có cáo ba đuôi, cáo con hay lính yêu; ma trơi là lời kể dân gian chung, không thuộc truyện. Chương 3 (đã ký M4): truyện Mộc Tinh không có rết, nấm, ong, khỉ, người gỗ hay rễ yêu; trang Rết Tinh chỉ nối với chân rết của Ngư Tinh |
| Miếu, Ông Lão Chài, Thần khí | sang_tao | |
| Vũ khí đồ đồng (lao, nỏ, rìu lưỡi xéo), trống đồng, chim Lạc | khao_co | Văn hóa Đông Sơn (niên đại muộn hơn thời truyền thuyết; Thư Tịch ghi rõ là cảm hứng) |
| Ốc tiền (vỏ ốc dùng làm vật trao đổi) | khao_co (**đã ký M2**) | Dùng ở nhiều vùng châu Á thời cổ; trang Thư Tịch chỉ viết điều có nguồn khảo cổ (04 §2; doi-chieu-lncq.md §3 dòng 15) |

Việc của agent đối chiếu (luồng R, 08 §2): lập `docs/nghien-cuu/doi-chieu-lncq.md` trích nguyên văn (nguồn theo thứ tự ưu tiên ở §1.3: bản in có số trang,
hoặc bản điện tử có URL + người dịch) cho mỗi dòng ⚠, đề xuất lời sửa cho t1–t8, 30 trang Thư Tịch và mô tả store (01 §1). Dòng nào không tìm được
nguồn thì đổi sang `sang_tao` và viết lại lời theo §1.3 — không chặn M4.

## 8. Chương 4 — Phong Châu (bản 1.1 "Bọc trăm trứng", 04/11/2026)

Biên bản đầy đủ: `docs/10-ban-mo-rong-1-1.md`. Ở đây chỉ tóm phần nội dung, như §3–§5. **Nhân vật suy từ chương**: chương 4 luôn là **Âu Cơ**
(85 máu, Tiên Khí, nội tại Lông Vũ, tuyệt chiêu Áo Lông Tiên — 10 §7), chương 1–3 luôn là Long Quân. Mở khi thắng chương 3 Thường; Ác Mộng
chương 4 mở khi thắng chương 4. Thử thách ngày vẫn chọn chương `1 + seed % 3` (không rơi vào chương 4).

**Bối cảnh**: bến sông Phong Châu (Bạch Hạc), đất trung du, sau khi chia con. *Tương truyền*: Âu Cơ đưa năm mươi con về Phong Châu, con trưởng làm
Hùng Vương; dân chân núi xuống nước bắt cá hay bị giao long hại (LNCQ › Hồng Bàng thị, 10 §3). Chữ 山蠻 trong nguyên văn **không bao giờ** vào game.

### 8.1. Sơ đồ phòng

10 sơ đồ chiến đấu `c4_01`–`c4_10` **dùng lại bố cục và nền** của `c3_01`–`c3_12` (bỏ `c3_06`, `c3_08`), nhuộm bảng màu `c4` lúc chạy (10 §4 #14).
`c4_phu` dùng lại bố cục + nền hồ của `c1_phu`. Chỉ `c4_tru` **Bến Nước** có nền mới: khe nước sâu nửa trên, bãi cát nửa dưới, 3 chum mực `T` ở
(3,15), (12,15), (8,20). Nhịp phòng như chương 3. Hệ số vỏ sò 2,2, trần đạn 60.

### 8.2. Quái thường

Mọi quái chương 4 gắn `sang_tao`, chỉ dùng AI có sẵn. Số đã cân bằng bot 04/11 (`bao-cao/2026-11-04-can-bang-c4-1.1.md`: `trung_binh` +
`giua_game` thắng 32,0%, phòng chết trung vị 12); số ở 10 §6 là số khởi điểm.

| id | Tên vi / en | AI | Máu | Chạm / Đạn | Tốc | Giá | Hành vi |
|---|---|---|---|---|---|---|---|
| `ran_suoi` | Rắn Suối / Stream Snake | `huc` | 72 | 20 **chỉ khi lao** / — | 30 | 2 | Vạch báo 0,6 s, lao 170 px/s dài 120 px; đâm tường choáng 0,8 s |
| `dia_trau` | Đỉa Trâu / Buffalo Leech | `tach` | 84 | 13 / — | 22 | 2 | Chết thì đứt làm 2 `dia_con` (17 máu, chạm 7, tốc 45, `lao`) |
| `cua_suoi` | Cua Suối / Stream Crab | `khien` | 140 | 15 / 22 | 26 | 3 | Vỏ chịu ×0,6; mỗi 4 s giơ càng 0,5 s rồi quạt 3 viên mỗi bên 90 px/s |
| `ca_tre_gai` | Cá Trê Gai / Spiny Catfish | `lao` + `ban_toa` | 85 | 12 / 20 | 20 | 2 | Mỗi 3,5 s xù gai 0,6 s rồi 8 gai tỏa 85 px/s |
| `chuon_chuon_ot` | Chuồn Chuồn Ớt / Red Dragonfly | `bay` | 19 | 12 / — | 70 | 2 (bầy 3) | Lượn vòng 60 px, nháy 0,45 s, lao 130 px/s; không tính vào trần quái sống |

Giới thiệu: Rắn Suối + Đỉa Trâu phòng 1, Chuồn Chuồn Ớt 2, Cá Trê Gai 3, Cua Suối 4. Danh sách cấm (10 §1): rùa, cóc, hạc, chim Lạc, hổ, voi, trứng,
con của Âu Cơ — không bao giờ là quái.

### 8.3. Trùm phụ — Ngạc Ngư (phòng 10)

*Sáng tạo của game* (không lấy Hổ Núi: hổ được thờ nhiều nơi, trận bến nước nên là thủy quái). Khuôn chuỗi đốt của Thuồng Luồng: đầu + 6 đốt + đuôi.
**Máu 2.000** (Ác Mộng 3.200). Chu kỳ C → A → B → A (Ác Mộng C → A → B → D).

| Đòn | Báo trước | Chi tiết |
|---|---|---|
| A. Đớp bờ | Vạch 0,6 s | Lướt theo mép tới gần người chơi rồi đớp, 26 |
| B. Quẫy đuôi | Dải 24 px 0,6 s | 20 |
| C. Phun nước | Báo 0,45 s (14 ≤ 15, 02 §5) | Quạt 7 viên 100 px/s xòe 70°, 14 |
| Ác Mộng D | Vạch 0,6 s | Đớp bờ hai lần liền |

### 8.4. Trùm — Giao Long (phòng 20)

Con vật *tương truyền* (「往往為蛟龍所害」); trận đánh và cơ chế Chum mực → Hình Rồng là *sáng tạo của game*, dựa trên tích xăm mình
(「以墨刺畫其身，為龍君之形」 — có nguồn cho tên "Hình Rồng"). Đầu + 9 đốt bơi trong khe nước nửa trên. **Máu 6.400** (cân bằng bot 04/11, khởi
điểm 4.700; Ác Mộng 10.240). Chuyển pha ở 66% và 33%.

**Chum mực**: mỗi lúc 1 trong 3 chum sáng; tới cách chum đang sáng ≤ 18 px là mang **Hình Rồng 7 s**: Giao Long nổi hẳn, nhận ×1,5, bỏ đòn A, đòn B
thôi nhắm. Ngoài lúc đó nó lặn, chỉ nhận ×0,5. Dùng xong một chum thì 12 s sau chum kế sáng (pha 3: 8 s).

| Pha | Đòn (mọi đòn > 15 báo trước ≥ 0,6 s) |
|---|---|
| 1 (100–66%) | A **Rình cắn**: vòng bán kính 20 dưới chân, báo 0,8 s, 26 · B 3 loạt quạt 5 viên 120 px/s, 16 · C **Sóng**: dải 32 px dọc mép nước, báo 0,7 s, 22 |
| 2 (66–33%) | D **Trườn lên bờ**: vạch 0,8 s, thân quét qua, 28 · B lên 4 loạt |
| 3 (< 33%) | Mỗi 12 s gọi 2 Rắn Suối (tối đa 3); chum sáng lại sau 8 s · Ác Mộng E: cắn hai lần liên tiếp |

Hết máu thì Giao Long **lặn sâu bỏ đi**, không có cảnh chết (trong tích giao long không bị giết). Bọc trứng và các con không bao giờ là mục tiêu
của đòn đánh; Hùng Vương chỉ hiện bằng bóng; không con nào chết trên màn (10 §4 #13).

### 8.5. Tranh truyện chương 4

Chuỗi `truoc_chuong_4` = t9 → t10 (VÀO chương 4 lần đầu); `thang_chuong_4` = t11 → t12 → `ket_2` (thắng chương 4). Thẻ `ket` của 1.0 giữ nguyên.
Chữ vi / en đủ ở 10 §8 (vừa khung 4 dòng, test `test_truyen`).

| id | Tiêu đề vi / en | Nhãn | Nội dung |
|---|---|---|---|
| `t9_chia_con` | Chia con / The Parting | tuong_truyen | "Ta nòi rồng, nàng giống tiên…"; năm mươi con theo cha xuống biển, năm mươi theo mẹ lên núi |
| `t10_phong_chau` | Phong Châu | tuong_truyen | Con trưởng làm Hùng Vương, nước Văn Lang; giao long hại người bắt cá |
| `t11_ben_yen` | Bến yên / Safe Waters | sang_tao | Giao long khiếp hình rồng, lặn sâu; dân lại xuống nước |
| `t12_xam_minh` | Xăm mình / Ink Marks | tuong_truyen | Hùng Vương bảo dân lấy mực **châm** lên mình hình Long Quân và thủy quái (không phải "vẽ mình") |
| `ket_2` | — | sang_tao | "Truyện họ Hồng Bàng xin tạm dừng ở đây." — không hứa bản 2.0 |

### 8.6. Thư Tịch và nhãn

Thêm 6 trang (41 trang): `van_hoa_au_co`, `van_hoa_chia_con`, `van_hoa_van_lang`, `van_hoa_xam_minh` (`tuong_truyen`); `trum_giao_long`
(`tuong_truyen`, ghi rõ trận đánh là của game); `trum_phu_ngac_ngu` (`sang_tao`). Trang Âu Cơ nói rõ: trong tích nàng không đánh nhau; Áo Lông Tiên và
Lông Vũ là của game (`sang_tao`). Âu Cơ không có trang phục riêng; hình cánh là áo lông chim xòe, không phải cánh bướm / chuồn kiểu tiên phương Tây.
Đối chiếu nguồn: `docs/nghien-cuu/doi-chieu-lncq.md` §10. Từ cấm thêm (test): 山蠻, "man di", "mọi rợ", "người man".
