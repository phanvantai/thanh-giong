# 04 — Tiến trình và kinh tế

Nguyên tắc: **hai loại tiền, không thể lực, không gacha, không lịch đăng nhập, không bán chỉ số.** Mọi thứ mua được bằng tiền thật đều là
tiện lợi hoặc hình thức; mọi sức mạnh đều chơi ra được. Số liệu nằm trong `assets/data/kinh_te.json`, `assets/data/mat_trong.json`.

## 1. Vòng meta

Chết hoặc thắng → màn kết quả (vỏ sò mang về) → **Làng** (màn hình chính, 05 §4.2): khắc Mặt Trống, nâng vũ khí, xem Thư Tịch, thành tựu,
trang phục → chọn chương, độ khó, vũ khí → vào lượt mới.

## 2. Tiền tệ và thu nhập

| Tiền | id | Nguồn | Dùng cho |
|---|---|---|---|
| **Vỏ Sò** | `vo_so` | Nhặt trong lượt, thưởng cuối lượt, thử thách ngày, rương ngày | Mặt Trống, nâng vũ khí, Chợ phiên (trong lượt) |
| **Ngọc Trai** | `ngoc_trai` | Thành tựu, lần đầu hạ trùm, Ác Mộng, Thư Tịch, thử thách ngày, rương ngày, mua | Trang phục, hồi sinh (30), lượt đổi thẻ trả phí (10) — cả hai vẫn chịu giới hạn mỗi lượt như quảng cáo |

Tên "Vỏ Sò" là cách gọi quen trong tiếng Việt ("tiền vỏ sò"); hình vẽ là **con ốc tiền** (ốc sứ nhỏ, một mảnh), tiếng Anh "Shells".
Không viết "vỏ sò là tiền thật của người Việt". Trang Thư Tịch "Ốc tiền" (nhãn `khao_co`, ⚠ luồng R đối chiếu) viết theo hướng: ốc tiền từng được dùng
làm vật trao đổi ở nhiều vùng châu Á thời cổ; khảo cổ tìm thấy ở một số di chỉ — chỉ ghi điều có nguồn.

### 2.1. Vỏ Sò trong một lượt

| Nguồn | Số |
|---|---|
| Hạ quái thường `gia` ≤ 2 / ≥ 3 | 1 / 2 (quái phụ: 0) |
| Tinh Anh | +5 |
| Sạch một phòng chiến đấu (1–19) | +10 |
| Trùm phụ / trùm chương | 25 / 60 |

Tất cả nhân **hệ số chương** (1: ×1,0 · 2: ×1,4 · 3: ×1,8), **Ác Mộng ×1,25** (29/10, trước ×1,5 — xem dưới), rồi các % nhặt thêm (Mặt Trống,
Ngọc Biển Đông) — **áp ngay lúc nhặt** (số trên HUD đã nhân). Giá Chợ phiên cũng nhân hệ số chương × Ác Mộng (02 §1.3), nên sức mua ở Chợ như nhau
mọi chương. Vỏ sò mang về = vỏ sò nhặt trong lượt còn lại sau Chợ phiên. **Lượt đầu tiên đời người chơi mang về tối thiểu 150** (đủ khắc ô đầu tiên;
`MatTrong.shells_home`, sàn = giá ô vòng 1 rẻ nhất).

**29/10 (story 006 AC5, `bao-cao/2026-10-29-kinh-te-story006.md`)**:
- **Bỏ** hai dòng "Thưởng cuối lượt Đường xa (8 × số phòng)" và "Thắng chương +200": chưa từng có trong game (màn Kết quả chỉ cộng vỏ sò nhặt), và chỉ
  với vỏ sò nhặt, thu nhập đã khớp ước tính dưới đây (bot: thắng chương 1 ≈ 600–720) nhưng thu mỗi giờ đã gấp ≈ 2× giả định §9. Thêm hai dòng đó là
  thêm ≈ 30–40% thu nhập.
- **Ác Mộng ×1,5 → ×1,25**: chương 3 × Ác Mộng = ×2,7 làm lượt *thua sớm* Ác Mộng chương 3 (≈ 3,6 phút, phòng 8–9) thu ≈ 9.300 vỏ sò/giờ — gấp 1,9×
  chương 3 Thường, 2,3× chương 1: chết nhanh ở chế độ khó nhất là cách cày tốt nhất. ×1,25 còn ≈ 7.700/giờ, vẫn hơn Thường.
- **Sàn 150 của lượt đầu đời có trong code từ 29/10** (trước đó chỉ ghi ở đây): 6/60 lượt đầu bot `trung_binh` và 1/40 lượt đầu bot `de` mang về < 150
  (thấp nhất 61).
**"+50% vỏ sò" bằng quảng cáo** (`thuong_them`): cộng thêm 50% tổng vỏ sò mang về của lượt (không cộng ngọc), **1 lần mỗi lượt cho mọi người** (kể cả người có
Ấn Thủy Phủ). Không nhân đôi: quảng cáo này là tiện lợi, không thành thứ "ai cũng phải bấm" (mốc tiến độ §9 tính cho người **không** xem quảng cáo).

Ước tính: chết ở phòng 12 chương 1 ≈ 230; thắng chương 1 ≈ 670; thắng chương 3 ≈ 1.200; thắng Ác Mộng chương 3 ≈ 2.000–2.700 (29/10: đo ở ×1,5 là 2.450–3.200, nhân 1,25 / 1,5).

### 2.2. Ngọc Trai miễn phí

| Nguồn | Số |
|---|---|
| Thành tựu (25 cái, §5.2) | 455 tổng |
| Lần đầu hạ trùm phụ / trùm (mọi độ khó, mỗi con một lần) | 20 / 50 (tổng 210) |
| Lần đầu thắng Ác Mộng mỗi chương | 100 (tổng 300); chương 3 **thêm** trang phục Hắc Long (§6) |
| Thư Tịch: mỗi 10 trang | 30 (tổng 90) |
| Thử thách ngày (thắng) | 10 / ngày |
| Rương ngày | 5–10 vào 2 ngày trong tuần |

Người không trả tiền có ≈ 1.050 ngọc từ nội dung + ≈ 15/ngày khi chơi đều — đủ mua cả 2 trang phục bán bằng ngọc trong tháng đầu.

## 3. Mặt Trống Đồng (cây nâng cấp)

Màn hình là mặt trống Đông Sơn: **4 vòng hoa văn đồng tâm**, mỗi ô là một ô khắc trên vòng; khắc xong ô sáng màu đồng vàng. Khi đủ 28 ô,
**mặt trời 14 cánh** ở tâm bừng sáng (thành tựu "Mặt trời 14 cánh"). Thứ tự vòng từ ngoài vào trong:

| Vòng | Hoa văn | Số ô × cấp | Giá mỗi cấp | Mở khi |
|---|---|---|---|---|
| 1 | Vòng tròn tiếp tuyến | 8 × 3 | 150 / 300 / 500 | Có sẵn |
| 2 | Chim Lạc bay | 8 × 2 | 1.100 / 1.900 | Tổng cấp vòng 1 ≥ 12 |
| 3 | Người đội lông chim | 8 × 1 | 3.400 | Tổng cấp vòng 2 ≥ 10 |
| 4 | Tia mặt trời | 4 × 1 | 8.000 | Tổng cấp vòng 3 ≥ 6 |

Tổng: 7.600 + 24.000 + 27.200 + 32.000 = **90.800 vỏ sò** (29/10 story 006 AC5: vòng 2–4 từ 800 / 1.400, 2.500, 6.000 — tổng cũ 69.200; vòng 1 giữ
nguyên, xem §9). Không có nút "đặt lại"; mọi ô đều có ích nên không cần.

| id | Vòng | Tên | Mỗi cấp |
|---|---|---|---|
| `mt_mau` | 1 | Thân Rồng | +10 / +15 / +20 máu tối đa (cấp 1 / 2 / 3, tổng; 28/10 lượt 2; gốc +10 mỗi cấp = 10 / 20 / 30, lượt 1 10 / 11 / 12) |
| `mt_cong` | 1 | Mũi Đồng | +2% công (28/10 lượt 2; gốc +4%, lượt 1 +1%) |
| `mt_toc_danh` | 1 | Tay Nhanh | +2% tốc đánh (28/10 lượt 2; gốc +4%, lượt 1 +1%) |
| `mt_toc_chay` | 1 | Chân Sóng | +3% tốc chạy (gốc; lượt 1 từng hạ còn +2%) |
| `mt_giap` | 1 | Vảy Cứng | −2% sát thương nhận (28/10 lượt 2; gốc −3%, lượt 1 −1%) |
| `mt_hoi_phong` | 1 | Hơi Biển | Sạch phòng chiến đấu hồi 2 / 3 / 4 máu (cấp 1 / 2 / 3; 28/10 lượt 2; gốc 2 / 4 / 6, lượt 1 2 / 2 / 2) |
| `mt_nhat_so` | 1 | Lưới Chài | +6% vỏ sò |
| `mt_chi_mang` | 1 | Mắt Rồng | +1,5% chí mạng (28/10 lượt 2; gốc +2%, lượt 1 +1%) |
| `mt_doi_the` | 2 | Gieo Quẻ | +1 lượt đổi thẻ miễn phí mỗi lượt |
| `mt_khoi_dau` | 2 | Hành Trang | Đầu lượt chọn 1 trong 3 kỹ năng: cấp 1 bậc Thường, cấp 2 bậc Quý |
| `mt_long_khi_dau` | 2 | Rồng Thức | Long Khí đầu lượt +20 (cấp 2: +40) |
| `mt_phuc_mieu` | 2 | Hương Khói | Miếu hồi thêm 10% (cấp 2: 20%), tức 50% / 60% |
| `mt_cho_re` | 2 | Bạn Chài | Chợ phiên giảm 15% (cấp 2: 30%) |
| `mt_sat_trum` | 2 | Trảm Tinh | +8% sát thương lên trùm phụ/trùm (cấp 2: 16%) |
| `mt_rua_che` | 2 | Rùa Che | Đòn đầu tiên trúng người chơi mỗi phòng giảm 50% (cấp 2: 100%) |
| `mt_ne_sat` | 2 | Nước Lách | Đệm "Né!" 6 → 8 → 10 px (02 §4.3); mỗi "Né!" +3 / +4 Long Khí |
| `mt_the_than` | 3 | Thiên Cơ | Tỉ lệ thẻ Thần +4% |
| `mt_bon_the` | 3 | Bốn Phương | Sau trùm phụ chọn 1 trong 4 thẻ |
| `mt_rong_lau` | 3 | Rồng Lâu | Hóa Rồng +0,5 s |
| `mt_mau_lon` | 3 | Núi Thân | Máu tối đa +15% |
| `mt_cong_lon` | 3 | Lưỡi Rìu | Công +10% |
| `mt_hoi_trum_phu` | 3 | Nghỉ Chân | Hạ trùm phụ hồi thêm 30% (tổng 50%) |
| `mt_tinh_anh_so` | 3 | Săn Yêu | Tinh Anh rơi gấp đôi vỏ sò |
| `mt_cho_them` | 3 | Chợ Lớn | Chợ phiên có món thứ 4: 1 Thần khí ngẫu nhiên chưa có, giá 120 |
| `mt_long_mach` | 4 | Long Mạch Hộ Mệnh | Tự hồi sinh 1 lần mỗi lượt với 40% máu (02 §10) |
| `mt_ngu_hanh` | 4 | Ngũ Hành Tương Sinh | Song Kỹ mạnh thêm 25% (sát thương, thời gian hiệu lực) |
| `mt_trong_ho_menh` | 4 | Trống Hộ Mệnh | Vào phòng trùm phụ/trùm có khiên chặn 2 đòn |
| `mt_long_huyet` | 4 | Long Huyết | Dưới 30% máu: +20% công, +10% tốc chạy |

**28/10 (story 005, cân bằng `bao-cao/2026-10-28-can-bang-c2-story005.md`)**: vòng 1 giảm còn khoảng một phần ba số cũ. Với số cũ, bot `trung_binh` hồ sơ `vong1_day` thắng chương 1 **97,4%** (500 lượt), trong khi mục tiêu 02 §13 là 55–70% (hồ sơ trống: 26%). Đo tách: chỉ ba ô đánh (Mũi Đồng, Tay Nhanh, Mắt Rồng) 63,5%; chỉ ba ô thủ (Thân Rồng, Vảy Cứng, Hơi Biển) 77,5%; cả vòng giảm một nửa vẫn 75,5%. Số mới cho 60,8% (500 lượt, `--du-lieu-thu`). Cấp 1 của Thân Rồng (+10) và Hơi Biển (2) giữ nguyên để bản phát lại `m2_c1` (có hai ô này cấp 1) vẫn khớp. Hồ sơ trống không đổi gì. Số nằm ở `mat_trong.json › tham_so`; `MetaEffects.DEFAULTS` vẫn là số cũ cho file thiếu khóa.

**28/10 lượt 2 (quyết định thiết kế, `bao-cao/2026-10-28-can-bang-c2-story005.md` §8)**: vòng ⅓ ở trên làm mỗi cấp chỉ +1% — 950 vỏ sò cho +3% công
(≈ 317 vỏ sò cho 1%), người chơi khắc xong không thấy khác. Lỗi nằm ở mục tiêu, không ở trống: hồ sơ `vong1_day` là người chơi ở mốc "thắng chương 2"
(§9: 2,5–4 giờ, ≈ 7.000 vỏ sò đã tiêu; vòng 1 đầy = 7.600 là thực tế ở mốc đó — lúc **mới vào** chương 2, sau khi thắng chương 1 ở ≈ 1.000 vỏ sò, người
chơi chỉ có khoảng 6–7 cấp vòng 1), nên đòi chương 1 chỉ 55–70% với chừng ấy meta là đòi meta gần như không có tác dụng. Chọn: nâng vòng 1 lên khoảng ½ số gốc
(bảng trên: +2% công / +2% tốc đánh / +1,5% chí mạng / +3% chạy / −2% nhận mỗi cấp, Thân Rồng 10 / 15 / 20, Hơi Biển 2 / 3 / 4) và sửa mục tiêu chương 1
`vong1_day` ở 02 §13 thành 75–90%. Cả vòng 1: +6% công, +6% tốc đánh, +4,5% chí mạng, +9% chạy, −6% nhận, +20 máu, hồi 4 máu mỗi phòng — ≈ 158 vỏ sò cho 1% công
(gốc 79, lượt 1 317). Đo (bot `trung_binh`, 500 lượt): chương 1 **85,4%** (hồ sơ trống 26% → mỗi cấp khắc ≈ +2,5 điểm thắng), chương 2 **36,2%**
(cùng nhịp quái chương 2 mới, 03 §2.2). Cấp 1 Thân Rồng / Hơi Biển vẫn 10 / 2 (`m2_c1` khớp).

## 4. Vũ khí

Mở khóa bằng cách chơi (02 §6); **không bán**. Cấp 1 khi mở; nâng bằng vỏ sò:

| Lên cấp | 2 | 3 | 4 | 5 | Tổng |
|---|---|---|---|---|---|
| Giá | 600 | 1.600 | 3.000 | 4.700 | 9.900 / vũ khí (39.600 cả 4) |

29/10 (story 006 AC5, §9): cấp 3–5 từ 1.200 / 2.200 / 3.500 (7.500 / vũ khí). Cấp 2 giữ 600 (Lò Đúc hiện ở Làng từ 600 vỏ sò).

## 5. Sưu tập

### 5.1. Thư Tịch (30 trang)

Mỗi trang: hình (sprite phóng ×4 trên nền giấy điệp), tên, 2–4 câu, nhãn nguồn (03 §1.2). Mở khi gặp lần đầu (quái), hạ lần đầu (trùm),
mở vũ khí, hoặc xem tranh truyện.

| Nhóm | Trang |
|---|---|
| Quái thường (15) | Tôm Binh, Cua Đá, Sứa Lửa, Cá Kiếm, Ốc Mượn Hồn, Cáo Lửa, Ma Trơi, Dơi Đêm, Hồ Ly Ảo Ảnh, Yêu Binh Khiên, Nấm Độc, Rễ Quỷ, Ong Vò Vẽ, Khỉ Ném Quả, Mộc Nhân |
| Trùm phụ (3) | Thuồng Luồng, Cáo Ba Đuôi, Rết Tinh |
| Trùm (3) | Ngư Tinh, Hồ Tinh, Mộc Tinh |
| Vũ khí (4) | Lao Đồng, Nỏ Đồng, Rìu Xéo, Long Châu |
| Truyền thuyết và văn hóa (5) | Bảng dưới |

| Trang (văn hóa) | Nhãn | Mở khi |
|---|---|---|
| Lạc Long Quân | tuong_truyen | Xem tranh t1 |
| Hồ Tây – Đầm Xác Cáo | tuong_truyen | Xem tranh t4 |
| Trống đồng Đông Sơn | khao_co | Lần đầu khắc một ô Mặt Trống |
| Ốc tiền | khao_co | Lần đầu nhặt vỏ sò (phòng 0 hoặc phòng 1) |
| Chim Lạc | khao_co | Lần đầu lấy Chim Lạc Lửa **hoặc** lần đầu mở vòng 2 Mặt Trống (vòng chim Lạc) |

Ngoài 30 trang còn một **trang mở đầu không đánh số** "Về những truyền thuyết này" (luôn mở, không tính vào 30 trang, không thưởng ngọc):
*Lĩnh Nam chích quái* là sách sưu tập truyện dân gian từ khoảng thế kỷ 15; truyền thuyết khác lịch sử; game có thêm phần sáng tạo, phân biệt bằng nhãn
*Tương truyền / Theo khảo cổ / Sáng tạo của game*. Trang trùm có nút **Luyện trùm** sau lần đầu gặp trùm đó (02 §9).

### 5.2. Thành tựu (25)

| id | Tên | Điều kiện | Ngọc |
|---|---|---|---|
| `tt01` | Lên bờ | Xong phòng 0 | 10 |
| `tt02` | Trừ Ngư Tinh | Thắng chương 1 | 20 |
| `tt03` | Phá hang cáo | Thắng chương 2 | 20 |
| `tt04` | Đuổi Mộc Tinh | Thắng chương 3 | 30 |
| `tt05` | Ác mộng biển | Thắng chương 1 Ác Mộng | 20 |
| `tt06` | Ác mộng hang | Thắng chương 2 Ác Mộng | 25 |
| `tt07` | Ác mộng rừng | Thắng chương 3 Ác Mộng | 30 |
| `tt08` | Sắt nung | Ném trúng miệng Ngư Tinh 3 lần trong một trận | 15 |
| `tt09` | Chín đuôi | Hạ Hồ Tinh mà không trúng đòn nào ở pha 3 | 20 |
| `tt10` | Bốn trống | Phá giáp Mộc Tinh 3 lần trong một trận | 15 |
| `tt11` | Tương sinh | Lấy một Song Kỹ | 10 |
| `tt12` | Ngũ hành viên mãn | Có kỹ năng của cả 5 hành trong một lượt | 15 |
| `tt13` | Long hóa | Hóa Rồng 50 lần (cộng dồn) | 10 |
| `tt14` | Né như nước | 100 lần "Né!" trong một lượt | 15 |
| `tt15` | Không xước | Sạch 10 phòng chiến đấu liền không mất máu | 20 |
| `tt16` | Trăm yêu | Hạ 1.000 quái (cộng dồn) | 10 |
| `tt17` | Nghìn yêu | Hạ 10.000 quái (cộng dồn) | 20 |
| `tt18` | Khắc trống | Khắc đủ vòng 1 Mặt Trống | 10 |
| `tt19` | Mặt trời 14 cánh | Khắc đủ 28 ô | 30 |
| `tt20` | Thợ đúc đồng | Một vũ khí lên cấp 5 | 15 |
| `tt21` | Đủ binh khí | Mở cả 4 vũ khí | 15 |
| `tt22` | Người mê truyền thuyết | Mở đủ 30 trang Thư Tịch | 20 |
| `tt23` | Bảy ngày thử thách | Thắng 7 thử thách ngày (không cần liền) | 20 |
| `tt24` | Một lao | Thắng chương 1 bằng Lao Đồng mà không lấy kỹ năng Kim nào | 20 |
| `tt25` | Không cần phúc | Thắng một chương không hồi sinh và chọn Thần khí ở cả hai Miếu | 20 |

Thành tựu của game (không dùng Game Center / Play Games ở 1.0; để 1.1).

## 6. Trang phục (chỉ đổi bảng màu, kể cả dạng rồng)

| id | Tên | Cách có |
|---|---|---|
| `tp_mac_dinh` | Áo Lông Vũ Xanh | Có sẵn |
| `tp_long_vuong` | Long Vương Giáp (vàng đồng) | Gói **Ấn Thủy Phủ** (§7.2) |
| `tp_dong_son` | Áo Lông Vũ Đông Sơn (đỏ son, đen) | 300 Ngọc Trai |
| `tp_hac_long` | Hắc Long (đen, xanh ma trơi) | 300 Ngọc Trai, **hoặc** miễn phí khi thắng Ác Mộng chương 3 |

## 7. Kiếm tiền

### 7.1. Quảng cáo thưởng (người chơi tự bấm)

| Điểm đặt | id (`AdsProvider.show_rewarded(id)`) | Giới hạn | Thay thế không quảng cáo |
|---|---|---|---|
| Hồi sinh 50% máu | `hoi_sinh` | 1/lượt (chung với hồi sinh bằng ngọc); **không có ở thử thách ngày và Luyện trùm** | 30 Ngọc Trai |
| +50% vỏ sò cuối lượt | `thuong_them` | 1/lượt (cả người có Ấn Thủy Phủ) | — |
| Lượt đổi thẻ trả phí (sau khi hết lượt miễn phí, 02 §7.1) | `doi_the` | 1/lượt (chung với 10 ngọc) | 10 Ngọc Trai |
| Rương ngày | `ruong_ngay` | 1/ngày | Khi quảng cáo không khả dụng (chưa có SDK, không mạng): mở miễn phí |

- **Trần 8 quảng cáo mỗi ngày** (theo ngày giờ máy). Hết trần thì nút quảng cáo mờ, ghi "Hết lượt hôm nay".
- **Không** quảng cáo xen ngang, **không** banner, **không** quảng cáo khi mở app.
- **Nội dung quảng cáo** (khi có AdMob, 07 §11): `max_ad_content_rating = PG`; chặn các nhóm nhạy cảm cờ bạc/cá cược, hẹn hò, rượu bia, vay tiêu dùng,
  chính trị, tôn giáo, nội dung gợi dục. Game về di sản dân tộc nên một quảng cáo lệch tông là rủi ro uy tín lớn hơn phần eCPM mất đi.
- Không bao giờ hiện quảng cáo trong 3 lượt đầu tiên trừ khi người chơi bấm; nút quảng cáo đầu tiên có chú thích "(tùy chọn)".
- Rương ngày có **nội dung cố định theo thứ trong tuần** (không ngẫu nhiên → không phải hộp may rủi):

  | T2 | T3 | T4 | T5 | T6 | T7 | CN |
  |---|---|---|---|---|---|---|
  | 150 vỏ sò | 5 Ngọc | 200 vỏ sò | 150 vỏ sò + 1 lượt đổi thẻ dự trữ (dùng ở lượt sau) | 250 vỏ sò | 10 Ngọc | 300 vỏ sò |

### 7.2. Mua trong app

| id sản phẩm | Loại | Giá (VN / US) | Nội dung |
|---|---|---|---|
| `llq_an_thuy_phu` | Không tiêu hao | 79.000đ / US$2.99 (bậc giá tương đương) | Gói **Ấn Thủy Phủ**: mọi phần thưởng quảng cáo nhận ngay không cần xem (vẫn theo giới hạn mỗi lượt/ngày — "+50% vỏ sò" vẫn 1/lượt; chỉ bỏ trần 8 quảng cáo/ngày), trang phục Long Vương Giáp, 300 Ngọc Trai. **Không cộng chỉ số** |
| `llq_ngoc_120` | Tiêu hao | 25.000đ / US$0.99 | 120 Ngọc Trai |
| `llq_ngoc_650` | Tiêu hao | 129.000đ / US$4.99 | 650 Ngọc Trai |

- **Khôi phục giao dịch** (bắt buộc với App Store): nút trong Cài đặt và trong Cửa hàng.
- Cửa hàng hiện từ **sau lượt thứ 3**; trước đó nút Cửa hàng không có trên Làng. **Không bao giờ có pop-up bán hàng tự bật**.
- Không gói đếm ngược, không gói "chỉ hôm nay", không giá gạch.
- Nếu chưa có SDK billing ở bản release: nút Cửa hàng ghi "Sắp có" và không bấm được; ngọc trai vẫn kiếm được bằng chơi.
- **Việt Nam (NĐ 147/2024)**: cờ `iap_tat_o_vn` trong `assets/data/kiem_tien.json`: `true` → storefront VN thì ẩn Cửa hàng IAP, giữ quảng cáo
  thưởng. **Chủ dự án 30/10/2026: bán cả ở Việt Nam → `false`** (giữ cờ để bật lại nếu cần). Storefront suy từ tiền tệ giá store (VND → VN; 07 §14).

### 7.3. Chỉ số tham khảo

1.0 không gửi dữ liệu phân tích (07 §11). Chỉ xem được số liệu tổng của Play Console / App Store Connect. Mức kỳ vọng thực tế cho game indie không
mua người dùng: giữ chân ngày 1 ≈ 30–35%, ngày 7 ≈ 10–12%; tỉ lệ người trả tiền 1–2%.

## 8. Lưu game

| File | Định dạng | Nội dung | Khi ghi |
|---|---|---|---|
| `user://ho_so.json` | JSON (chỉ chuỗi, bool, số nhỏ) | Bảng trường dưới; mẫu chuẩn `tests/ho_so/trong.json` (luồng A và F dùng chung) | Sau mỗi thay đổi tiền/mở khóa, kết thúc lượt, đổi cài đặt, app xuống nền |
| `user://luot_choi.txt` | `var_to_str` (giữ đúng `int` 64 bit cho seed) | Trạng thái lượt ở **đầu phòng**: seed lượt, chương, độ khó, thử thách ngày (nếu có), cài đặt ảnh hưởng luật lúc bắt đầu lượt (Hóa Rồng tự động), chỉ số phòng, vũ khí + cấp, danh sách kỹ năng (id, số chồng), Thần khí, máu hiện tại / tối đa, Long Khí, vỏ sò trong lượt, lượt đổi thẻ còn lại (miễn phí / trả phí), đã hồi sinh chưa (2 loại), món đã mua ở Chợ, sơ đồ đã dùng gần đây, trạng thái RNG; **`cho_hoi_sinh: bool`** | Đầu mỗi phòng (sau màn chuyển); **ngay khi máu về 0** (ghi `cho_hoi_sinh = true`, giữ trạng thái đầu phòng); xóa khi lượt kết thúc |

Trường của `ho_so.json` (`save_version` = 2 từ story 007 — 1 → 2: id trang phục `long_vuong_giap` → `tp_long_vuong`, `trum_da_gap` bù từ `trum_da_ha`, thêm `thu_tich_moc`, `cai_dat.giam_chuyen_dong`):

| Khóa | Kiểu | Dùng ở |
|---|---|---|
| `save_version` | int | Chuyển đổi |
| `vo_so`, `ngoc_trai` | int | §2 |
| `mat_trong` | `{id: int cấp}` | §3 |
| `vu_khi` | `{id: int cấp}` (có khóa = đã mở) | §4 |
| `chuong_thang`, `ac_mong_thang` | `[int chương]` | 02 §9, 05 §4.3 |
| `ky_luc_phong` | `{"1": int, "2": int, "3": int}` (phòng xa nhất, Thường) | 05 §4.3 |
| `trum_da_ha` | `[id trùm]` (lần đầu hạ, mọi độ khó) — thưởng ngọc §2.2, mở kỹ năng 02 §7.3 | |
| `trum_da_gap` | `[id trùm]` — mở Luyện trùm | 02 §9 |
| `ky_nang_mo` | `[id]` (24 mở sẵn không lưu) | 02 §7.3 |
| `thu_tich` | `[id trang]` | §5.1 |
| `thu_tich_moi` | `[id trang]` chưa xem (chấm đỏ) | 05 §4.2 |
| `thu_tich_moc` | int — số mốc 10 trang đã trả 30 ngọc (§2.2) | §5.1 |
| `thanh_tuu` | `{id: {"xong": bool, "nhan": bool}}` | §5.2 |
| `dem` | `{"quai_ha": int, "hoa_rong": int, "thu_thach_thang": int, "khong_xuoc_lien": int}` | tt13, tt16–17, tt23, tt15 |
| `trang_phuc_co`, `trang_phuc_dung` | `[id]`, `id` | §6 |
| `so_luot` | int (lượt đã kết thúc) | Mở dần 05 §7.2, quảng cáo 3 lượt đầu |
| `huong_dan_xong` | bool (đã xong phòng 0) | 05 §7.1 |
| `tranh_da_xem` | `[id tranh]` | 03 §1.3, 05 §2 |
| `goi_y_da_hien` | `[id gợi ý]` | 05 §7.3 |
| `doi_the_du_tru` | int (từ rương thứ Năm, dùng ở lượt sau) | §7.1 |
| `thu_thach` | `{"ngay_thuong": "YYYYMMDD", "ngay_phong10": "YYYYMMDD"}` | 02 §9 |
| `ruong_ngay` | `"YYYYMMDD"` đã mở | §7.1 |
| `quang_cao_hom_nay` | `{"ngay": "YYYYMMDD", "so": int}` | §7.1 |
| `quyen_mua` | `[id sản phẩm]` (bộ đệm; nguồn chuẩn là store) | §7.2 |
| `cai_dat` | `{"nhac": float, "hieu_ung": float, "rung": bool, "ban_kinh_can": int, "an_can": bool, "hoa_rong_tu_dong": bool, "hien_so": bool, "rung_man": float, "ngon_ngu": "vi"\|"en", "giam_chuyen_dong": bool}` | 05 §5 (Giảm chuyển động: story 007) |

Thêm trường thì tăng `save_version` và viết hàm chuyển đổi; test đọc mẫu cũ (07 §9.6).

- Ghi an toàn: ghi `*.tmp` → đổi tên; giữ một bản `.bak`; đọc lỗi thì lấy `.bak`.
- Mở app có `luot_choi.txt` → Làng hiện thẻ to "Tiếp tục lượt: Chương 1 · Phòng 7" (bấm là vào lại **đầu** phòng đó; tiến độ trong phòng dở dang bị bỏ).
- Nếu `cho_hoi_sinh = true`: **không** vào lại phòng. Bấm "Tiếp tục" mở thẳng bảng "Hồi sinh?" (còn quyền hồi sinh) hoặc màn Kết quả (hết quyền,
  hoặc thử thách ngày). Hồi sinh xong thì vào lại đầu phòng đó với 50% máu (vì trạng thái giữa phòng không được lưu). Nhờ vậy tắt app lúc chết không
  phải là hồi sinh miễn phí. Kịch bản `chet_tat_app.txt` (07 §9.4) kiểm.
- Có `save_version` và hàm chuyển đổi khi đổi cấu trúc.
- Không lưu đám mây ở 1.0 (để 1.1 cùng Play Games / Game Center). Xóa app là mất tiến trình — ghi rõ trong mục Cài đặt › Dữ liệu.
- Không chống gian lận (game offline, không bảng xếp hạng).

## 9. Ước tính tiến độ người chơi không trả tiền

| Mốc | Thời gian chơi | Vỏ sò đã tiêu (ước) |
|---|---|---|
| Thắng chương 1 lần đầu | 30–60 phút (lượt 3–5) | ≈ 1.000 |
| Thắng chương 2 | 2,5–4 giờ | ≈ 7.000 |
| Thắng chương 3 (phá đảo Thường) | 6–8 giờ | ≈ 22.000 + 1 vũ khí cấp 3 (29/10, giá mới; trước ≈ 16.000) |
| Xong Ác Mộng cả 3 chương | 18–24 giờ | ≈ 85.000 (29/10; trước ≈ 70.000) |
| Đủ Mặt Trống + 4 vũ khí cấp 5 | 25–30 giờ | 130.400 (29/10: 90.800 + 39.600; trước 99.200) |

Đây là **bảng giờ chơi chuẩn** mà 01 §5, 02 §13, 05 §7.1 tham chiếu. Mốc tính cho người **không xem quảng cáo, không mua**; người xem "+50% vỏ sò"
mọi lượt phải tới mỗi mốc nhanh hơn không quá 35% (02 §13). Lượt đầu tiên: 8–12 phút, chết trung vị phòng 11–14.
Bot kiểm các mốc này (mô phỏng chuỗi lượt, 07 §9.3); lệch quá 30% thì chỉnh giá hoặc thu nhập, không chỉnh độ khó quái.
**29/10 (story 006 AC5)**: công cụ chuỗi lượt `tools/mo_phong.gd --chuoi-luot` (luật giữa lượt `src/bot/chuoi_luot.gd`, test
`tests/test_chuoi_luot.gd`; bot `trung_binh`, tiêu tham lam, giờ chơi = tổng thời gian mô phỏng trong lượt — không tính Làng / menu / tranh / lúc
chọn thẻ). **Đo và chỉnh 29/10 tối (`bao-cao/2026-10-29-kinh-te-story006.md`)**, trung vị 6 seed chuỗi 400 lượt:

| Mốc | Trước (3 seed, giá cũ, cả chuỗi `trung_binh`) | Sau (6 seed) | Lệch sau |
|---|---|---|---|
| Thắng chương 1 | 0,16 giờ (lượt 1 cả 3 seed) | 0,48 giờ (lượt 4–9) | −4% |
| Thắng chương 2 | 0,72 giờ | 0,87 giờ (lượt 5–17) | **−65%** (chưa đạt) |
| Thắng chương 3 | 3,60 giờ | 4,72 giờ | −21% |
| Xong Ác Mộng cả 3 chương | 10,38 giờ | 15,14 giờ | −16% |
| Đủ | 12,66 giờ | 19,26 giờ (277–318 lượt) | −23% |

Ba thay đổi: (1) Ác Mộng vỏ sò ×1,5 → ×1,25 (§2.1); (2) giá Mặt Trống vòng 2–4 (§3) và Lò Đúc cấp 3–5 (§4) lên ≈ 1,35×, vòng 1 giữ; (3) chuỗi lượt
mô phỏng **người mới**: 3 lượt đầu đời chơi bằng bot `de` (`--nguoi-moi`, 07 §9.3) — `trung_binh` thắng lượt đầu đời 58% (35/60), trái với
"lượt đầu chết trung vị phòng 11–14" ở trên; `de` thắng 10% (4/40), chết trung vị phòng 14. Không đổi thu nhập chương 1–3 Thường, không đổi
độ khó quái. Cố ý để các mốc sau ở nửa dưới khoảng (−15…−25%): giờ ở đây là giờ mô phỏng của bot, người thật còn mất thời gian đọc thẻ, Chợ, Làng.

**Thắng chương 2 chưa đạt, và kinh tế không sửa được**: bot thắng chương 2 sau 1–13 lượt chương 2 (lượt 5–17 đời, vỏ sò đã tiêu 2.400–6.100). Số lượt này
khớp giả định của bảng (2,5–4 giờ ≈ 10–16 lượt nếu lượt dài 12–15 phút như 02 §13), nhưng lượt thật ngắn: lượt chương 2 trung bình ≈ 5 phút
(phòng sạch trung vị 20 s so với 25–45 s ở 02 §13). Mốc này do kỹ năng + nhịp lượt quyết định, không do giá: giá chỉ đổi được số lượt thắng chương 2 qua sức mạnh meta (lúc đó mới
2.400–6.100 vỏ sò); muốn gấp đôi số lượt đó bằng kinh tế thì phải cắt thu nhập mạnh ở mọi chương, và các mốc sau (đã ở −16…−23%) sẽ vượt khoảng. Hướng sửa thuộc nhịp phòng (02 §13 "phòng chiến đấu 25–45 s"), không thuộc kinh tế.
**Quảng cáo (29/10, 6 seed)**: "+50% vỏ sò" mọi lượt (`--quang-cao=moi_luot --hoi-sinh=no`) tới các mốc nhanh hơn 28% / 14% / 12% / 31% / 33% — đạt ≤ 35%
(trần lý thuyết của mốc thuần kinh tế là 1 − 1/1,5 = 33%). Thêm hồi sinh bằng quảng cáo mỗi lượt thì thắng chương 3 nhanh hơn 45% (do hồi sinh, không do
vỏ sò; hồi sinh cũng mua được bằng 30 ngọc).
