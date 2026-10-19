# 06 — Mỹ thuật và âm thanh

**Mọi hình và âm thanh sinh bằng code** (Python 3 + Pillow 12 + numpy 2; scipy cho lọc âm). Không hoạ sĩ, không mua asset, không ảnh AI.
Script nằm ở `tools/sinh_hinh/` và `tools/sinh_am/`, xuất thẳng vào `godot/assets/`; chạy lại là ra đúng file cũ (seed cố định).
Tham khảo cách làm: `games/diet-rong/generate_assets.py`, `generate_sounds.py` (chuyển sang numpy).

## 0. Hướng mỹ thuật chính thức: Khắc gỗ & Mực HD (chốt 19/10/2026)

> **Mục này thay mọi quy định pixel art ở §1, §2, §4 khi hai bên mâu thuẫn.** §1–§4 cũ chỉ còn giá trị cho danh sách asset (cái gì cần vẽ),
> không còn giá trị cho cách vẽ. Âm thanh (§7) không đổi.

**Lý do đổi.** Chủ dự án chơi thử bản M0b và đánh giá: *"thiết kế màn chơi nhìn chán quá, asset thiếu chi tiết so với 1 game production...
không cần chi tiết quá nhưng phải có cá tính, đặc điểm nổi bật"*. Ba hướng HD đã được vẽ thử bằng code và chấm điểm
(`bao-cao/phong-cach/`, tờ so sánh `so_sanh_tran.png`, `so_sanh_trum.png`, `so_sanh_the.png`): Khắc gỗ & Mực được 97 điểm, Sơn mài 90, Đông Hồ 86.
Chủ dự án chọn **Khắc gỗ & Mực**.

**Tài liệu gốc của hướng.** `bao-cao/phong-cach/khac-go-muc/HUONG.md` mô tả quy trình in 4 bản, bảng màu hex, luật đạn, tỉ lệ nhân vật, độ phân giải
và chi phí. Mã mẫu ở `bao-cao/phong-cach/khac-go-muc/sinh/`. Mockup chuẩn: `mockup_tran.png`, `mockup_trum.png`, `mockup_the.png`,
`bang_nhan_vat.png`, `bang_bieu_tuong.png`. Asset thật phải đạt **ít nhất bằng** mockup khi so ảnh 100% và ảnh 33%.

### 0.1. Luật bản sắc (luật duy nhất, xét trước mọi luật khác)

> **Cái gì không in được bằng ván khắc gỗ lên giấy thì không đưa vào game.**

Có ba câu hỏi để duyệt mỗi asset hoặc hiệu ứng mới:
1. **Chất liệu.** Có giống mực, giấy, nét dao đục, màu in lệch bản, nhũ in không? Nếu là bloom, gradient mịn, bóng 3D hay quầng sáng kỹ thuật số thì **không đạt**.
2. **Hình bóng.** Tô đen toàn bộ thì còn nhận ra là ai, là gì không? Phải nhận ra được ở ảnh 33%.
3. **Màu.** Có nằm trong bảng của HUONG.md không (giấy, mực, chàm, đỏ son, vàng nghệ, nhũ vàng)? Có màu nào ngoài bảng thì **không đạt**.

### 0.2. Mượn ý từ hai hướng kia, nhưng dịch sang ngôn ngữ khắc gỗ

Không bê nguyên thứ gì từ hai hướng bị loại. Chỉ lấy **ý**, rồi vẽ lại bằng chất liệu in.

| Ý muốn mượn | Không làm (làm loãng bản sắc) | Làm (giữ chất khắc gỗ) |
|---|---|---|
| Nhân vật biểu cảm, dễ mến (từ Đông Hồ) | Mắt to bóng, má hồng, mảng màu tươi kiểu tranh Đông Hồ | Mắt **khắc chừa trắng** trên mảng mực, mày là một vết dao sắc, có miệng; biểu cảm nằm ở hình bóng và tư thế. Mũ lông chim Lạc cao là chữ ký hình bóng của Long Quân |
| Khoảnh khắc "đã" (từ Sơn mài) | Bloom, quầng phát sáng, nền tối | **In nhũ vàng** (kiểu tranh Tết in kim nhũ): bản nhũ có lấp lánh nhẹ, không có quầng. Chỉ dùng cho Hóa Rồng, nổ kỹ năng bậc Thần, Song Kỹ, miệng lò trùm và vành thẻ bậc Thần. **≤ 5% diện tích màn hình** ở mọi khung hình |
| Ba chương mỗi chương một không khí | Đổi phong cách theo chương | **Đổi màu giấy**: chương 1 giấy dó ngà (biển ngày), chương 2 giấy nhuộm chàm (đêm đầm cáo; ánh sáng chỉ nhân vào nền, tối nhất 0,5), chương 3 giấy lục (rừng thiêng). Mực và ba màu nhấn giữ nguyên |
| UI chọn kỹ năng rõ ràng (từ Đông Hồ) | Khung thẻ màu tươi kiểu Đông Hồ | Giữ **bố cục**: bánh xe Ngũ hành, 3 bậc thẻ, băng chữ. Vẽ lại bằng nét mực, dấu triện đỏ son, nhũ vàng cho bậc Thần |
| Bố cục ảnh store (từ Sơn mài) | Nền đen sơn mài | Giữ bố cục: trùm to phía trên, rồng chéo lao lên, chữ HÓA RỒNG lớn ở đáy. In bằng chất khắc gỗ |
| Sóng biển | Sóng vảy cá kiểu seigaiha Nhật | Mô-típ **Đông Sơn**: vòng tròn tiếp tuyến, sóng chữ S có chấm |

Những thứ bỏ hẳn: bảng màu tươi của Đông Hồ, nền tối toàn màn của Sơn mài, mọi hiệu ứng phát sáng kỹ thuật số.

### 0.3. Hệ quả kỹ thuật (chi tiết do luồng A, D, F chốt vào 07)

- **Mô phỏng không đổi**: đơn vị logic vẫn là 270 × 480, phòng 16 × 26 ô, hitbox, bot, phát lại, băm. Chỉ đổi lớp hiển thị.
- **Hiển thị HD**: texture vẽ ở ×4 (một ô logic 16 tương ứng 64 px texture). `scale_mode` từ `integer` sang `fractional`, lọc Linear có mipmap,
  tắt `snap_2d_transforms_to_pixel` và `snap_2d_vertices_to_pixel`.
- **Nền phòng nướng sẵn** từ JSON sơ đồ bằng bộ sinh khắc gỗ: có lớp nền, lớp trước (đỉnh đá, lá, cột) và đạo cụ cao xếp theo y. Trang trí theo seed:
  cụm `#` thành ghềnh hoặc xác thuyền, `~` có bọt bờ tự động, phần dư làm phông cảnh. Mỗi phòng phải có điểm nhấn lớn, chiếm 8–12 ô.
- **Giấy toàn màn**: một lượt shader nhân giấy (rẻ, không bloom). Đạn vẫn vẽ bằng MultiMesh, chỉ đổi texture.
- **Chữ**: số dùng phông vector có viền (MSDF) thay phông số pixel. Be Vietnam Pro giữ nguyên.
- **Thiết kế màn** theo `bao-cao/phong-cach/thiet-ke-man/THIET_KE_MAN.md`: mỗi phòng một câu (hình bóng, cơ chế, điểm nhấn), có vật tương tác
  (vò dầu rái, lưới, cọc đáy, nước nông, bãi triều), tối đa 3 loại vật tương tác mỗi phòng, cửa lệch theo sơ đồ.
  AI quái chuyển sang **trường dòng BFS** (đo được 0% kẹt so với 16–34% của cách lái thẳng); phải làm trước khi làm phòng mới.

## 1. Thông số pixel art (cũ, đã thay bằng §0)

| Mục | Quy định |
|---|---|
| Ô nền | 16 × 16 |
| Lạc Long Quân | Khung **24 × 24** (thân ≈ 12 × 20), hitbox bán kính 4 px vẽ ở giữa ngực |
| Quái thường | Khung 10–24 px (03 §2) |
| Trùm phụ / trùm | Ghép mảnh: mảnh 10–48 px; thân Mộc Tinh 96 × 96 |
| Đạn | 4–10 px |
| Viền | 1 px màu tối nhất của bảng (không đen tuyền `#000`) quanh mọi nhân vật, quái, đạn người chơi; đạn địch có thêm viền sáng ngoài |
| Ánh sáng | Từ trên trái; 3 bậc sáng mỗi mảng màu (tối, giữa, sáng), không gradient mịn, không dithering trên nhân vật (dithering cho nền được) |
| Màu mỗi sprite | ≤ 8 màu (trùm ≤ 12) |
| Hướng | Nhân vật: hướng "xuống" và "lên", lật ngang cho trái/phải. Quái: một hướng, lật ngang |
| Chuyển động thủ tục (code, không vẽ khung) | Nhún (co giãn 1 px theo nhịp chạy), nghiêng 1 px, chớp trắng (shader), viền Tinh Anh (shader), đổ bóng elip dưới chân (sprite chung 4 cỡ) |
| Bóng đổ | `fx/bong.png`: elip đen alpha 35%, **4 cỡ**: 10 × 4, 16 × 6, 32 × 10, 64 × 16 (trùm). Mọi nhân vật, quái và bóng giả đều có bóng (bóng **không** dùng để phân biệt bản thật; dấu hiệu bản thật là lửa cáo, 03 §2.2, §4.3) |

## 2. Bảng màu

Bảng chủ **32 màu** (`tools/sinh_hinh/bang_mau.py`, cũng xuất `godot/assets/bang_mau.png` 32 × 1):

| Nhóm | Màu (tên: hex) |
|---|---|
| Đông Hồ (giao diện, tranh truyện) | giấy điệp `#EFE6CF` · đen than `#1E1A16` · đỏ son `#B23A2A` · vàng hoa hòe `#E0A93A` · xanh chàm `#3F6E6A` |
| Đồng Đông Sơn | đồng tối `#4A3524` · đồng xỉn `#8C6A3F` · đồng sáng `#C9A25A` · đồng bóng `#F0D58C` · gỉ đồng `#4E8C7E` |
| Trung tính | trắng ngà `#F7F3EA` · xám sáng `#A9A39A` · xám tối `#5B5650` · da người `#D9A27A` |
| Chương 1 Biển Đông | biển sâu `#12395B` · biển `#1F6F8B` · ngọc `#3FB5A8` · bọt `#CDEFE7` · cát `#E3C98F` · san hô `#D97A63` |
| Chương 2 Long Biên | đêm `#1B1530` · tím than `#3A2A5C` · tím `#6B4C8F` · sương `#9C93B8` · lửa cáo `#D8642E` · ma trơi `#7CF2C8` |
| Chương 3 Rừng Thiêng | rêu tối `#1F3B24` · rêu `#3E6B35` · lá `#7FA645` · gỗ `#6B4A2E` · nhựa cây `#9E3B2A` · nấm `#E8C547` |

**Màu dành riêng cho đạn địch** (không dùng ở bất kỳ đâu khác, kể cả giao diện):

| Đạn | Lõi | Viền sáng 1 px |
|---|---|---|
| Loại A (đạn thường) | hồng tươi `#FF3C8E` | hồng ngà `#FFE3F0` |
| Loại B (lửa cáo, lá, bào tử, đạn nổ) | **xanh chanh `#B8FF2E`** | hồng ngà `#FFE3F0` (dùng chung với A) |

Bỏ màu cam `#FF9A1F` cũ: nó nằm trong dải vàng–đồng–cam của bảng chủ (cách vàng hoa hòe 10,9, da người 13,5, đồng sáng 13,9 — dễ lẫn với đạn đồng của người
chơi và viền Tinh Anh). Lửa cáo và lửa ma trong game vì vậy có **màu xanh chanh** khi là đạn; lửa trang trí (lò rèn, đuốc) vẫn dùng màu bảng chủ.
Đạn người chơi dùng màu đồng (đồng sáng, đồng bóng) và nước (ngọc, bọt) — không bao giờ hồng/xanh chanh.

**Luật kiểm** `tools/kiem_mau.py` (chạy trong test CI, 07 §9), CIEDE2000:
- **Lõi** (2 màu) so với **mọi** màu của: 32 màu bảng chủ, mọi pixel tile/quái/trùm/vật thể/đạn người chơi, màu viền shader Tinh Anh, và các màu đó **sau
  shader Ác Mộng** → mỗi khoảng cách ≥ **20**; hai lõi cách nhau ≥ 20.
- **Viền** so với màu nền/tile của 3 chương (18 màu nhóm chương + pixel tile thực tế) và các màu đó sau shader Ác Mộng → ≥ **20**. Viền **không** so với màu
  giao diện (giấy điệp, trắng ngà): đạn không bao giờ vẽ trên giao diện.

Kết quả tính sẵn trên bảng 32 màu (trưởng thiết kế, 18/10/2026; script ở `tools/kiem_mau.py` phải cho cùng số):

| Màu | 3 màu gần nhất (ΔE00) | Đạt |
|---|---|---|
| Lõi A `#FF3C8E` | san hô 22,7 · sương 27,1 · đỏ son 27,1 | ✓ (sau Ác Mộng: ≥ 33,1) |
| Lõi B `#B8FF2E` | đồng bóng 22,7 · lá 22,7 · nấm 23,0 | ✓ (sau Ác Mộng: ≥ 48,0) |
| Lõi A – lõi B | 86,4 | ✓ |
| Viền `#FFE3F0` (so 18 màu chương) | sương 23,7 · cát 28,6 · bọt 28,9 | ✓ (sau Ác Mộng: ≥ 36,0) |
| Viền Tinh Anh vàng hoa hòe `#E0A93A` | cách lõi B 31,9, lõi A 52,8 | ✓ (giữ nguyên) |

Thêm màu vào bảng chủ thì chạy lại kiểm; màu mới không được gần lõi dưới 20.

**Shader**: `chop_trang.gdshader` (chớp trắng khi trúng), `tinh_anh.gdshader` (viền 1 px vàng hoa hòe nhấp 2 Hz + hào quang),
`ac_mong.gdshader` (lớp nền: giảm bão hòa 30%, nhân `#6E7FB0`; **không** áp lên đạn và HUD), `bang_mau_trang_phuc.gdshader` (đổi bảng màu trang phục
bằng ảnh tra 8 × 2).

## 3. Danh sách asset hình

Đường dẫn trong `godot/assets/`. "Khung" = số khung hoạt cảnh. Mỗi script xuất kèm **tờ tổng hợp** `tools/out/tong_hop_<nhóm>.png` (phóng ×4, nền xám,
ghi tên) để agent xem lại.

### 3.1. Nhân vật và người chơi

| File | Kích thước | Khung | Ghi chú |
|---|---|---|---|
| `nhan_vat/long_quan.png` | 24 × 24 | Mỗi hướng (xuống, lên): đứng 2, chạy 4, ném 3, trúng 1 → 20; chết 4 → **24** | Tóc búi, áo lông vũ ngắn, khố, vòng đồng tay; giáo/vũ khí vẽ riêng |
| `nhan_vat/vu_khi_tay.png` | 16 × 16 | 4 vũ khí × 2 (cầm, ném) | Ghép lên tay theo điểm neo |
| `nhan_vat/rong_nuoc.png` | đầu 16 × 16 (2 khung), thân 12 × 12, đuôi 12 × 12 | 4 mảnh | Dạng Hóa Rồng, chuỗi 4 đốt |
| `nhan_vat/bang_mau_trang_phuc.png` | 8 × 2 mỗi trang phục | 4 trang phục | Ảnh tra cho shader |
| `nhan_vat/ong_lao_chai.png` | 16 × 24 | 2 | Chợ phiên |
| `nhan_vat/dui_trong.png` | 8 × 8 | 2 (giơ, gõ) | Dùi đánh trống đồng (Mộc Tinh), ghép lên tay theo điểm neo, dùng khung "ném" của Long Quân |

### 3.2. Đạn và vật phẩm

| File | Kích thước | Khung | Ghi chú |
|---|---|---|---|
| `dan/lao.png` | 12 × 12 | 16 hướng xoay sẵn | Lao đồng |
| `dan/ten_no.png` | 10 × 10 | 16 hướng | |
| `dan/riu.png` | 12 × 12 | 4 (xoay) | |
| `dan/long_chau.png` | 8 × 8 | 2 | |
| `dan/dan_dich_a.png`, `dan_dich_b.png` | 6 × 6, 8 × 8, 10 × 10 | 2 (nhấp) | 3 cỡ mỗi loại |
| `dan/sat_nung.png` | 10 × 10 | 2 | Khối sắt nung |
| `dan/la_cay.png`, `bao_tu.png`, `lua_cao.png` | 8 × 8 | 2 | Biến thể đạn địch (vẫn dùng màu dành riêng) |
| `vat_pham/vo_so.png` | 8 × 8 | 2 | Hình **con ốc tiền** (ốc sứ một mảnh, có khe răng), không phải vỏ sò hai mảnh (04 §2) |
| `ho_ve/ran_nuoc.png`, `chim_lac.png`, `mai_rua.png` | 10 × 10, 12 × 12, 8 × 8 | 2 | Linh thú hộ vệ |

### 3.3. Quái

| File | Kích thước khung | Khung |
|---|---|---|
| `quai/c1_tom_binh.png`, `c1_sua_lua.png`, `c1_oc_muon_hon.png` | 16 × 16 | đi 2 + ra đòn 1 |
| `quai/c1_cua_da.png` | 20 × 16 | đi 2 + giơ càng 1 |
| `quai/c1_ca_kiem.png` | 24 × 12 | bơi 2 + húc 1 |
| `quai/c1_oc_con.png` | 10 × 10 | 2 |
| `quai/c2_cao_lua.png`, `c2_doi_dem.png` | 16 × 12 | 2 + 1 |
| `quai/c2_ma_troi.png` | 12 × 16 | 2 + 1 |
| `quai/c2_ho_ly.png` | 16 × 16 | 2 + 1 |
| `quai/c2_yeu_binh.png` | 16 × 20 | 2 + đâm 1 |
| `quai/c3_nam_doc.png`, `c3_re_quy.png`, `c3_khi_nem.png` | 16 × 16 | 2 + 1 (Rễ Quỷ: thêm 1 khung chui) |
| `quai/c3_ong_vo_ve.png` | 10 × 10 | 2 |
| `quai/c3_moc_nhan.png` | 24 × 24 | 2 + dậm 1 |
| `quai/c3_mam_go.png` | 12 × 12 | 2 |

Chết của quái thường: không có khung; nổ hạt theo 2 màu chính của quái.

### 3.4. Trùm (ghép mảnh, 07 §8)

| File | Mảnh |
|---|---|
| `trum/thuong_luong.png` | đầu 24 × 24 (2 khung: ngậm, há), đốt 16 × 16, đuôi 16 × 16 |
| `trum/ngu_tinh.png` | đầu 48 × 40 (3 khung miệng), đốt thân 24 × 24 (2 khung chân rết), đuôi 32 × 24, mảnh vỡ 3 khúc |
| `trum/cao_ba_duoi.png` | thân 32 × 32 (2 khung + vồ 1), đốt đuôi 10 × 10 |
| `trum/ho_tinh.png` | thân 64 × 48 (2 khung + vồ 1 + giơ vuốt 1), đốt đuôi 12 × 12, bóng người áo lông chim trắng kiểu Đông Sơn, tóc xõa, mặt để trống 16 × 24 (2 khung) + lớp đuôi lửa cáo sau lưng 12 × 12 (3 khung nhấp, chỉ bản thật) |
| `trum/ret_tinh.png` | đầu 24 × 24 (2 khung), đốt 14 × 14 (2 khung chân) |
| `trum/moc_tinh.png` | thân 96 × 96 (mắt 2 khung, nhổ gốc 2 khung), đốt cành 16 × 16, rễ 16 × 16 (3 khung trồi), mảnh vỏ vỡ |

### 3.5. Nền và vật thể (mỗi chương một bộ)

| File | Nội dung |
|---|---|
| `tiles/c{1,2,3}_tiles.png` | Sàn 4 biến thể; tường bộ 16 mảnh (mặt nạ 4 hướng) + 4 góc trong; nước `~` 4 khung động; nước nông `,` (chương 2) 4 khung; gai `^` 2 khung; viền trang trí ngoài phòng 4 mảnh lặp |
| `tiles/cua_dong.png` | Cửa đồng 48 × 24, 4 khung mở, hoa văn trống |
| `vat_the/lo_ren.png` | 16 × 16, 2 khung lửa (tắt/cháy) |
| `vat_the/trong_dong.png` | 16 × 24: trống đồng **đặt trên giá gỗ** (mặt trống nhìn nghiêng có sao, thân và giá), 2 khung (tắt/sáng) + 1 khung rung. Là vật thể đứng ở ô `T`, không phải ô sàn (03 §1.4) |
| `vat_the/mieu.png` | 32 × 32 bàn thờ đá, hương (khói là hạt) |
| `vat_the/thung_cho.png` | 16 × 16 |

### 3.6. Giao diện

| File | Kích thước | Ghi chú |
|---|---|---|
| `ui/khung_9.png` | 24 × 24 (9-slice viền 8) | Viền đồng hoa văn răng cưa; 3 biến thể (đồng, xanh ngọc, vàng) |
| `ui/the_ky_nang.png` | 220 × 72 (9-slice) | 3 viền bậc |
| `ui/bieu_tuong_ky_nang.png` | 32 × 32 × **40** | 30 kỹ năng + 5 Song Kỹ + 5 Thần khí |
| `ui/bieu_tuong_hanh.png` | 12 × 12 × 5 | Kim (vòng bạc), Thủy (sóng), Mộc (lá), Hỏa (lửa), Thổ (núi) |
| `ui/tien.png` | 12 × 12 × 2 | Vỏ sò, ngọc trai |
| `ui/hud.png` | Thanh máu, Long Khí, khung máu trùm, nút ≡ | |
| `ui/num_can.png` | 10 × 10 | Núm cần. **Vòng gốc không dùng sprite**: vẽ bằng `draw_arc` theo R (24–40 px) để không phải phóng không nguyên số |
| `ui/mat_trong.png` | 256 × 256 | Mặt trống: 4 vòng hoa văn + sao 14 cánh; lớp "sáng" riêng cho từng ô |
| `ui/o_mat_trong.png` | 24 × 24 × 28 | Biểu tượng từng ô |
| `ui/lang_nen.png` | 324 × 704 | Làng ven biển (cắt theo vùng logic thật), sóng là lớp riêng 4 khung |
| `ui/the_chuong.png` | 200 × 260 × 3 | Bóng trùm trên nền chương |
| `ui/khoi_dong.png` | 128 × 128 | Mặt trống xoay (xoay bằng code) |
| `ui/vu_khi_to.png` | 64 × 64 × 4 | Lò Đúc, Thư Tịch |
| `phong/so.png` + `phong/so.fnt` | phông số pixel 5 × 7, BMFont (§6) | Tên duy nhất của phông số |

### 3.7. Tranh truyện (§5)

`tranh/t1_len_bo.png` … `tranh/t8_au_co.png`, mỗi tranh **256 × 192**.

### 3.8. Biểu tượng app và store (08 §4)

| File | Kích thước | Cách làm |
|---|---|---|
| `store/icon_128.png` → `icon_1024.png` | Vẽ 128 × 128 pixel art, phóng ×8 | Đầu rồng xanh ngọc trên mặt trống đồng 14 cánh, nền đồng |
| `store/android_fg.png`, `android_bg.png` | 432 × 432 | Biểu tượng thích ứng (vùng an toàn 66%) |
| `store/feature_1024x500.png` | 1024 × 500 | Ngư Tinh + Long Quân hóa rồng + tên game |
| Ảnh chụp store | 1080 × 1920 (Android), 1290 × 2796 (iPhone 6,9") | Chụp từ game bằng kịch bản chạm (07 §9) |

### 3.9. Hiệu ứng và giao diện bổ sung

| File | Kích thước | Khung | Dùng cho |
|---|---|---|---|
| `fx/bong.png` | 10 × 4, 16 × 6, 32 × 10, 64 × 16 | 1 mỗi cỡ | Bóng đổ (§1) |
| `dan/mui_bac.png` | 6 × 10 | 2 | Mũi nước bạc Mưa Bạc (rơi thẳng, không xoay) |
| `dan/manh_dong.png` | 6 × 6 | 8 hướng xoay sẵn | Mảnh đồng Giáp Đồng Đông Sơn |
| `fx/khien.png` | 20 × 20 | 2 (nhấp) + 2 (vỡ) | Khiên Đất, Trống Hộ Mệnh (Trống Hộ Mệnh: thêm hoa văn sao) |
| `fx/dau_trang_thai.png` | 6 × 6 × 5 | 2 mỗi loại | Dấu trên đầu quái: Cháy, Độc, Chậm, Trói, Choáng |
| `fx/may_doc.png`, `fx/dung_nham.png`, `fx/xoay_nuoc.png` | 32 × 32 | 4 mỗi file | Mây độc (Nấm Độc, vệt độc Rết Tinh), vũng dung nham, Nước Xoáy (§6) |
| `fx/the_hoi_mau.png` | 32 × 32 | 1 | Biểu tượng thẻ "Hồi 15% máu" (02 §14) |
| Sóng Trống Đồng, sóng Rung Đất, tiếng Chiêng Đồng, sóng nước Hóa Rồng, sóng xóa đạn | — | — | **Vẽ bằng code** (`draw_arc` nhiều vòng, alpha giảm dần, màu theo nguồn); không sprite |
| `ui/bieu_tuong_lang.png` | 24 × 24 × 8 | 1 | 8 ô Làng: Mặt Trống, Lò Đúc, Thư Tịch, Thành tựu, Trang phục, Thử thách ngày, Rương ngày, Cửa hàng |
| `ui/nut_nho.png` | 16 × 16 × 5 | 1 | Bánh răng (Cài đặt), ≡ (tạm dừng), quay lại, đóng, chấm đỏ "mới" |
| `ui/ruong_dong.png` | 32 × 32 | 3 (đóng, mở, sáng) | Rương ngày (05 §4.12) |
| `ui/bieu_tuong_thanh_tuu.png` | 24 × 24 × 8 | 1 | 8 nhóm thành tựu (truyện, trùm, Ác Mộng, kỹ năng, Hóa Rồng, quái, Mặt Trống/vũ khí, thử thách); mỗi thành tựu dùng biểu tượng nhóm |
| `thu_tich/van_hoa.png` | 64 × 64 × 6 | 1 | 5 trang văn hóa (Lạc Long Quân dạng bóng, Trống đồng, Chim Lạc, Hồ Tây, Ốc tiền) + trang mở đầu "Về những truyền thuyết này" (cuộn sách) |

Trang Thư Tịch của quái, trùm, vũ khí dùng lại sprite đã có phóng ×4 (04 §5.1).

## 4. Hướng nghệ thuật

1. **Họa tiết Đông Sơn là chữ ký**: vòng tròn tiếp tuyến, răng cưa, chim Lạc mỏ dài, người đội lông chim, sao nhiều cánh. Viết thành hàm có tham số
   trong `tools/sinh_hinh/hoa_van.py` (`vong_tiep_tuyen(r, n)`, `rang_cua(...)`, `chim_lac(dai, goc)`, `sao(n_canh, r1, r2)`), dùng cho cửa phòng,
   khung, thẻ, Mặt Trống, biểu tượng app.
2. Mỗi chương một **không khí** rõ: biển sáng (ngày), hang tím (đêm, ánh lửa cáo và ma trơi), rừng xanh rêu (đom đóm, nấm vàng).
3. Nhân vật đọc được ở 24 px: mảng màu lớn, đầu to (tỉ lệ chibi 1 : 1,6), mắt 1–2 px.
4. Trùm "đốt" (Ngư Tinh, Thuồng Luồng, Rết Tinh, rồng): mỗi đốt có viền và sáng/tối riêng để đọc được thân uốn.
5. Đạn địch luôn nổi nhất màn hình (§2).
6. **Danh sách cấm** (mọi hình, tranh, biểu tượng, ảnh store): không mặt nạ cáo kiểu Nhật (kitsune), không cổng torii, không mái cong kiểu chùa
   Trung Hoa hay Nhật, không áo kiểu Hán/kimono, không chữ Hán trang trí, không ảnh trẻ con trong ảnh store. Cáo chín đuôi vẽ là con cáo già
   chín đuôi sống trong hang đá, không theo hình gumiho/hồ ly tinh phim ảnh (không trang sức, không áo lụa). Kiến trúc dùng nhà sàn mái cong hình thuyền **kiểu Đông Sơn** (theo hình trên
   trống đồng). **Cổng duyệt ở M3**: agent mỹ thuật duyệt `tools/out/tong_hop_trum.png` và `tong_hop_quai.png` theo danh sách này; vi phạm là lỗi chặn.

### 4.6. Biểu tượng kỹ năng
Nền tròn theo màu hành (Kim xám bạc, Thủy xanh ngọc, Mộc lá, Hỏa đỏ son, Thổ đồng xỉn, Trung tính giấy điệp), hình vẽ giữa 20 × 20, viền theo bậc.
Song Kỹ: nền chia đôi hai màu hành. Thần khí: nền vàng hoa hòe.

## 5. Tranh truyện

- Lối **khắc gỗ**: bóng đen than in trên nền giấy điệp, mảng phẳng đỏ son / vàng / chàm, nét viền 2 px, nhiễu hạt giả giấy điệp (numpy, mật độ 4%,
  ánh nhũ nhẹ). Bố cục: đường chân trời, sóng/núi hoa văn, nhân vật dạng **bóng** (không vẽ chi tiết mặt người).
- Mỗi tranh dựng từ hàm vẽ mảnh hình học (`tranh.py`: `bong_nguoi(tu_the)`, `song(...)`, `nui(...)`, `ca_tinh(...)`, `cay_co_thu(...)`).
- **Cổng duyệt ở M0**: vẽ mẫu `t2_ba_khuc`, agent mỹ thuật + chủ dự án duyệt. Nếu trông như clip-art → chuyển hẳn sang **bóng đen thuần** (2 màu + nền).

## 6. Hiệu ứng

| Hiệu ứng | Cách làm |
|---|---|
| Vạch / vòng / quạt báo trước | Vẽ bằng code lúc chạy (`draw_*` trên một `Node2D` lớp báo trước), đỏ son alpha 35% → 60% nhấp; viền 1 px; không cần sprite |
| Khe an toàn (sóng quét) | Xanh ngọc alpha 40% |
| Hạt | `CPUParticles2D` dùng chung: tia lửa, bọt nước, khói, lá, bụi đất, lửa nhỏ; trần **300 hạt** toàn màn |
| Mây độc, vũng dung nham, xoáy nước | `fx/may_doc.png`, `fx/dung_nham.png`, `fx/xoay_nuoc.png` (32 × 32, 4 khung, §3.9) phóng theo bán kính |
| Số sát thương | Phông số pixel 5 × 7 (`tools/sinh_phong_so.py` → `assets/phong/so.png` + `so.fnt` BMFont); trắng / vàng (chí mạng) / xanh ngọc ("Né!") |
| Rung màn, khựng hình, chậm thời gian | Code (07 §8) |

## 7. Âm thanh

### 7.1. Cách tổng hợp

`tools/sinh_am/` (numpy, scipy.signal), 44,1 kHz mono. Hiệu ứng xuất **WAV 16-bit**; nhạc xuất WAV rồi mã hóa **OGG Vorbis** bằng `oggenc -q 4`
(đã có trên máy). Mỗi hàm nhạc cụ:

| Nhạc cụ | Tổng hợp |
|---|---|
| **Đàn bầu** (chữ ký) | Sin + bội 2 (0,4) + bội 3 (0,15); **trượt cao độ** theo đường cong (nhấn nhá ±2 nửa cung), rung 5,5 Hz ±15 cent sau 0,15 s; đường bao tắt chậm 1,2 s |
| Sáo trúc | Sin + nhiễu hơi lọc dải (bandpass quanh nốt), rung 5 Hz, tấn công 40 ms |
| Trống đồng | Sin 60–80 Hz giảm cao độ 20% trong 0,3 s, tắt 0,6 s + vệt kim loại không điều hòa (4 sin lệch tỉ lệ 1 : 2,76 : 5,4 : 8,9) tắt 0,4 s |
| Cồng chiêng | FM (tỉ lệ 1 : 1,4), chỉ số điều chế giảm dần, ngân 2–3 s |
| Chiêng Mường | Bộ chiêng nhiều chiếc (6 cao độ), FM tỉ lệ 1 : 1,5 + vệt kim loại, có núm nên tắt nhanh hơn cồng (0,8–1,2 s); đánh ostinato so le như dàn chiêng Mường |
| Đàn đá | Sin + bội 4, tắt nhanh 0,25 s; chỉ dùng làm âm sắc "cổ xưa" điểm xuyết |
| Trống cơm, mõ, phách | Nhiễu lọc + sin ngắn |
| Tù và | Răng cưa lọc thông thấp, trượt lên 1 cung |

Thang âm: ngũ cung Bắc (Hò–Xự–Xang–Xê–Cống ≈ C D F G A) cho menu, chương 1, kết; **điệu Oán** (bậc 2 và 5 nhấn rung, hơi non) cho chương 2;
**chiêng Mường** (vùng trung du – miền núi Bắc Bộ, gần với bối cảnh truyền thuyết Hùng Vương; ostinato so le của bộ chiêng) cùng trống đồng và sáo cho
chương 3. Không dùng nhạc cụ đặc trưng Tây Nguyên (t'rưng, nhịp chiêng Tây Nguyên) để không gộp các vùng văn hóa vào nhau.

### 7.2. Nhạc (6 bản lặp + 2 đoạn ngắn)

| id | Tên | Dùng ở | Nhịp | Dài | Nhạc cụ chính |
|---|---|---|---|---|---|
| `nh_lang` | Làng Ven Biển | Khởi động, Làng, Miếu, Chợ | 72 | 64 s | Đàn bầu, sáo, trống cơm, sóng nền |
| `nh_c1` | Biển Đông Dậy Sóng | Phòng chương 1 | 110 | 80 s | Đàn bầu riff, trống đồng, sóng |
| `nh_c2` | Hang Cáo Đêm | Phòng chương 2 | 96 | 80 s | Sáo điệu Oán, mõ, cồng trầm |
| `nh_c3` | Rừng Thiêng | Phòng chương 3 | 104 | 80 s | Chiêng Mường (ostinato), trống đồng, sáo; đàn đá điểm xuyết |
| `nh_trum` | Trừ Yêu | Trùm phụ, trùm (cả 3 chương) | 132 | 64 s | Trống trận dồn, đàn bầu trượt, cồng; **2 lớp**: lớp 2 (trống dồn gấp đôi) bật khi trùm < 30% máu |
| `nh_ket` | Rồng Tiên | Tranh truyện, lời kết | 60 | 72 s | Đàn bầu độc tấu, sáo |
| `st_thang` | — | Thắng lượt | — | 4 s | Cồng + trống + đàn bầu đi lên |
| `st_thua` | — | Thua | — | 3 s | Đàn bầu trượt xuống, cồng nhỏ |

Lặp không vấp: điểm lặp nằm ở đầu ô nhịp, đuôi bản trộn chéo 50 ms. Ác Mộng dùng cùng bản, lọc thông thấp nhẹ + cao độ −1 nửa cung.

### 7.3. Hiệu ứng âm thanh (42)

| # | id | Mô tả |
|---|---|---|
| 1 | `sfx_lao_nem` | Vút ngắn (nhiễu dải quét xuống) |
| 2 | `sfx_no_ban` | Bật dây (Karplus–Strong ngắn) |
| 3 | `sfx_riu_xoay` | Vù vù lặp |
| 4 | `sfx_long_chau` | Bọt nước (sin chirp lên) |
| 5 | `sfx_trung_quai` | Bịch + tách kim loại |
| 6 | `sfx_chi_mang` | Keng cao |
| 7 | `sfx_quai_chet` | Bụp + nhiễu ngắn |
| 8 | `sfx_tinh_anh_chet` | Nổ lớn + chuông nhỏ |
| 9 | `sfx_nguoi_trung` | Thịch trầm + đàn bầu trượt xuống ngắn |
| 10 | `sfx_ne` | Xẹt cao, rất ngắn |
| 11 | `sfx_khien_chan` | Tiếng cồng nhỏ "tinh" |
| 12 | `sfx_hoa_rong` | Gầm: đàn bầu trượt xuống + sóng ào |
| 13 | `sfx_hoa_rong_ket` | Sóng vỡ |
| 14 | `sfx_long_khi_day` | Chuông ngũ cung đi lên 3 nốt |
| 15 | `sfx_nhat_so` | Lách cách vỏ sò |
| 16 | `sfx_hoi_mau` | Sáo đi lên nhẹ |
| 17 | `sfx_the_lat` | Lật thẻ |
| 18 | `sfx_the_hiem` | Trống đồng "tùng" |
| 19 | `sfx_chon_the` | Mõ |
| 20 | `sfx_cua_mo` | Chiêng |
| 21 | `sfx_quai_hien` | Lấp lánh |
| 22 | `sfx_dan_dich` | "Píu" nhỏ, âm lượng thấp (giới hạn 3 tiếng cùng lúc) |
| 23 | `sfx_bao_truoc` | Tiếng cảnh báo ngắn |
| 24 | `sfx_huc` | Vút mạnh |
| 25 | `sfx_no_toa` | Nổ bụp lan |
| 26 | `sfx_tho_dat` | Ầm đất |
| 27 | `sfx_ong` | Vo ve lặp |
| 28 | `sfx_ma_troi` | Gió ma |
| 29 | `sfx_trum_gam` | Gầm (nhiễu + FM trầm) |
| 30 | `sfx_trum_chuyen_pha` | Cồng lớn |
| 31 | `sfx_trum_chet` | Nổ lớn + cồng ngân |
| 32 | `sfx_song_quet` | Sóng ào ngang |
| 33 | `sfx_sat_nung_nhat` | Xèo xèo |
| 34 | `sfx_sat_nung_trung` | Keng kim loại + hơi nước |
| 35 | `sfx_trong_danh` | Trống đồng (Mộc Tinh) |
| 36 | `sfx_pha_giap` | Gỗ nứt |
| 37 | `sfx_nuoc_dang` | Nước dâng lặp |
| 38 | `sfx_duoi_rung` | Vút + tiếng cáo kêu |
| 39 | `sfx_ui_cham` | Mõ nhỏ |
| 40 | `sfx_ui_khac` | Đục đồng |
| 41 | `sfx_ui_thieu` | Ù trầm ngắn |
| 42 | `sfx_ui_thuong` | Vỏ sò rơi tràn |

### 7.4. Trộn âm
Ba bus: `Nhac`, `HieuUng`, `GiaoDien`. Mỗi id có số tiếng tối đa cùng lúc (mặc định 4; `sfx_trung_quai` 4, `sfx_dan_dich` 3) và đổi cao độ ngẫu nhiên ±5%.
Sạch phòng: bus Nhac giảm 6 dB trong 2 s. Mục tiêu âm lượng: nhạc −18 LUFS, hiệu ứng đỉnh −3 dBFS.
Ngân sách dung lượng: nhạc OGG ≤ 12 MB, hiệu ứng ≤ 6 MB.
