# Duyệt mỹ thuật chương 2 (độc lập) — story 005, tiêu chí 8

Ngày 28/10/2026 · Người duyệt: agent mỹ thuật (art-director), độc lập với người vẽ.
Phạm vi: `tools/out/tong_hop_quai.png`, `tools/out/tong_hop_trum.png` theo danh sách cấm 06 §4.6. Ngoài phạm vi AC8 nhưng có xem: nền phòng
chương 2, Ác Mộng, tranh t3/t4, so với chương 1.

## Kết luận

**AC8: ĐẠT** — hai tờ tổng hợp quái và trùm có **0 vi phạm** danh sách cấm.

Ngoài AC8 có **3 việc CẦN SỬA nặng** (không chặn AC8 nhưng chặn chất lượng chương 2): (1) Ác Mộng chương 2 tối gần đen, trái luật 06 §0.2 "tối nhất 0,5";
(2) sàn chương 2 không phải "giấy nhuộm chàm", và tờ tổng hợp không kiểm trên sàn thật; (3) cổng làng ở `c2_01` có hình bóng sát torii
(hai xà chìa ngoài cột + đèn lồng giấy), nên sửa sang kiểu Đông Sơn trước khi lên ảnh store.

## 1. Danh sách cấm (06 §4.6), từng mục

| Mục cấm | Kết quả | File và điều thấy được |
|---|---|---|
| Mặt nạ cáo kiểu Nhật (kitsune) | **OK** | `tong_hop_quai.png`: Hồ Ly, Hồ Ly giả, Cáo Lửa, Yêu Binh đều là đầu cáo vẽ nét mực, mắt khắc chừa trắng, không có mặt nạ trắng vẽ đỏ. `tong_hop_trum.png`: Hồ Tinh hóa người mặt để trống (bóng tóc đen), không mặt nạ |
| Cổng torii | **OK trên hai tờ** · **CẦN SỬA** ở nền `assets/nen_phong/c2_01/nen.png` | Xem §1.1 |
| Mái cong chùa Trung Hoa/Nhật | **OK** | Không có kiến trúc trên hai tờ. Tranh t3/t4: nhà sàn mái thuyền có chim ở đầu hồi, đúng kiểu trống đồng — đây là mẫu chuẩn cho cả chương. Cổng làng: mái rơm hình thang, không cong vút góc (xem §1.1) |
| Áo kiểu Hán / kimono | **OK** | Hồ Tinh hóa người: áo choàng lông chim trắng hình tam giác, vảy lông khắc, không vạt chéo, không thắt lưng obi, không tay áo rộng. Yêu Binh: thân mực, khố đỏ son, khiên tròn có mắt, không giáp Hán |
| Chữ Hán trang trí | **OK** | Không thấy chữ Hán trên sprite, khiên, tranh, nền |
| Hồ ly tinh gợi dục / gumiho phim ảnh (trang sức, áo lụa) | **OK** | Hồ Tinh là con cáo già gầy, lưng gồ, mõm dài, răng nanh, 9 đuôi xòe chóp lửa — đúng "cáo già nghìn năm trong hang đá". Dạng người: bóng trùm kín, không lộ cơ thể, không trang sức. Tranh t3: nhìn từ sau lưng, bóng cáo đổ trên đất — gợi mà không gợi dục |
| Ảnh trẻ con trong ảnh store | Không áp dụng | Không có ảnh store trong đợt này |

### 1.1. Cổng làng ở `c2_01` (Đường Làng Đêm) — CẦN SỬA (không phải VI PHẠM)

Nguồn: `tools/sinh_hinh/kgd_dao_cu_c2.py::cong_lang` (dòng 105–143). Thấy ở `production/qa/evidence/story-005/nen/pixel3_c2_phong2_duong_lang_dem.jpg`
và `assets/nen_phong/c2_01/nen.png`.

- **Mái**: đa giác hình thang làm mượt (`muot(...)`, dòng 135), mái rơm bốn mái thấp, **không** cong vút góc. Đây không phải mái chùa Trung Hoa/Nhật.
  Nhưng cũng **không** phải mái thuyền Đông Sơn mà §4.6 yêu cầu ("kiến trúc dùng nhà sàn mái cong hình thuyền kiểu Đông Sơn").
- **Khung**: hai cột + **hai xà ngang chìa ra ngoài cột** (dòng 130–131, `-cot - 4 … cot + 4`). Hai xà chìa ngoài cột là đặc điểm nhận diện mạnh nhất
  của torii (kasagi + nuki). Ở 33% trên điện thoại, cổng đọc thành "cổng Á Đông có đèn lồng" và dễ bị hiểu là torii có mái.
- **Đèn lồng giấy đỏ treo giữa** (`den_long`, dòng 141): mã hình Trung Hoa/Nhật, lệch thời Hùng Vương.
- **Quầng sáng đèn**: đĩa sáng tròn phẳng, viền cứng, rất to quanh cổng. Ở cỡ điện thoại trông như vòng chọn của giao diện, không giống mảng in.

Vì sao chưa tính là VI PHẠM: mái không cong kiểu chùa, không có xà cong vút đầu, có rơm và tre buộc lạt. Nhưng nó nằm sát ranh và §4.6 quy định
hướng kiến trúc là Đông Sơn, nên **phải sửa trước khi ảnh chụp chương 2 đi vào store**.

## 2. Nhất quán phong cách với chương 1

| Mục | Kết quả | Ghi chú |
|---|---|---|
| Nét, độ dày viền, mắt khắc chừa trắng | **OK** | Quái và trùm chương 2 cùng tay nghề với chương 1: nét mực dao đục, gạch chéo, đỏ son, giấy. Cáo Lửa, Dơi Đêm, Yêu Binh và Cáo Ba Đuôi có cá tính rõ (tư thế vồ, nanh, mắt) |
| Bảng màu quái/trùm | **OK, có lưu ý** | Thân Hồ Tinh màu giấy ngà và đuôi màu giấy là hợp lệ. Ma Trơi đang xanh chàm xỉn, không phải ma trơi `#7CF2C8` sáng như bảng §2 — chấp nhận được vì đó là mực in, nhưng nên sáng hơn một bậc để làm điểm nhấn "xanh ma trơi" của chương |
| Sàn chương 2 | **CẦN SỬA** | Chương 1 là giấy ngà, đá lát nứt, có điểm nhấn. Chương 2 (`c2_02/05/08/12/tru`) **dùng lại cùng mô-típ đá lát nứt, đổi sang xám nâu**, rồi phủ **lớp gạch chéo toàn sàn**. `c2_01` thì sàn **nâu kaki**. Không phòng nào ra "giấy nhuộm chàm" như §0.2 và cũng không có tím than `#3A2A5C`. Kết quả là đêm đọc thành "bùn xám" chứ không ra "đêm tím, sương, lửa cáo" |
| Họa tiết Đông Sơn | **OK** | Cửa đồng, mép HUD, mặt trống ở tranh t4 đều nhất quán |
| Tranh t3, t4 | **OK** | Ngang tầm tranh chương 1. t3 có bố cục mạnh (trăng hoa văn, nhà sàn mái thuyền, đám rước bóng người lông chim). t4 có một **elip xanh phẳng** nằm đè lên sóng dưới Hồ Tinh: trông như hình vector trong suốt, nên đổi thành vệt sóng xoáy in (vòng tiếp tuyến) |

## 3. Đọc được ở cỡ điện thoại

| Mục | Kết quả | Bằng chứng |
|---|---|---|
| Đạn địch so với mọi thứ | **OK** | Đạn hồng A và xanh chanh B nổi rõ trên sàn đêm và trên Ác Mộng (`pixel3_c2_phong2…`, `c2_phu_am_12.jpg`, `c2_tru_am_12.jpg`). `kiem_doc_duoc.txt`: 9/9 đạt |
| Quái so với sàn đêm (thường) | **OK, có lưu ý** | `pixel3_c2_phong2`: Cáo Lửa đỏ, Ma Trơi, Hồ Ly có viền giấy đều đọc được. Hồ Ly thân mực đen đứng trên sàn tối thì chỉ còn nhờ viền giấy |
| Quái so với sàn **Ác Mộng** | **CẦN SỬA** | `c2_phu_am_9.jpg`, `c2_phu_am_12.jpg`: Cáo Ba Đuôi đỏ nâu tối trên nền xanh đen **gần như biến mất**. Nghĩa là shader đang ăn cả vào lớp quái (thân Hồ Tinh từ ngà thành xám xanh ở `c2_tru_am_4.jpg`) |
| Che khuất do đạo cụ cao | **CẦN SỬA** | `mac_ghep_c2_05_hang_thach_nhu.jpg`: khối thạch nhũ đen đặc che mất Cá Kiếm, chỉ còn ló mũi. `mac_ghep_c2_02_rung_tre.jpg`: bụi tre đen dày, ở 33% thành nhiễu, quái lẫn vào |
| Vạch báo trước | **OK** | Vạch đỏ gạch chéo đọc được trên sàn xám (ảnh ghép Mac) |
| Vực `c2_12` | **Lưu ý** | Mảng vực đen đặc rất lớn; quái thân đen (Hồ Ly, Yêu Binh) đứng sát mép vực sẽ chìm. Thêm mép giấy sáng 1–2 nét quanh vực |

**Lỗ hổng bằng chứng**: 5 ảnh `mac_ghep_c2_*` ghép **quái và HUD chương 1** ("Biển Ngư Tinh", tôm, cua, cá kiếm) lên nền chương 2, nên chưa
chứng minh được quái **chương 2** đọc được trên sàn **chương 2**. Còn `p3_quai_c2_phong3.png` và `p3_ho_tinh.png` thì chụp ở **phòng tile pixel
cũ** (sàn nâu, tường gạch pixel), từ trước khi có nền khắc gỗ, nên đã cũ. Trong số ảnh đã xem, chỉ `pixel3_c2_phong2_duong_lang_dem.jpg` là quái
chương 2 trên nền chương 2 thật. Tờ tổng hợp kiểm trên "giấy chàm × 0,82" tím xám đồng màu, trong khi sàn thật là kaki hoặc xám nâu có gạch chéo,
tức là kiểm không đúng nền.

## 4. Khoảng cách chất lượng so với chương 1

1. **Ác Mộng chương 2 quá tối — CẦN SỬA (trái 06 §0.2).** `c2_tru_am_4.jpg`, `c2_tru_am_12.jpg`, `c2_phu_am_9.jpg`: sàn gần xanh đen, độ sáng ước chừng
   0,15–0,2, tối hơn hẳn Ác Mộng chương 1 (`c1_tru_am_4.jpg` vẫn ra đá xám xanh trung tính). Lý do: `assets/data/chuong.json` chương 2 dùng **cùng**
   `ac_mong: { giam_bao_hoa: 0.30, nhan: "#6E7FB0" }` như chương 1, nhân chồng lên giấy đêm vốn đã tối. §0.2 ghi "ánh sáng chỉ nhân vào nền, tối nhất 0,5"
   và §0 cấm "nền tối toàn màn của Sơn mài". **Không chấp nhận được.**
2. **Sàn đêm phẳng và đục** so với chương 1. Chương 1 có giấy sáng, đá nứt tương phản, điểm nhấn rõ. Chương 2 là cùng đá nứt bị dìm tối, thêm lớp gạch
   chéo đều toàn sàn làm phẳng mọi thứ, và thiếu màu chương (tím than, sương, đốm lửa cáo, ma trơi trên sàn). Điểm nhấn từng phòng có (lò gạch, thạch nhũ,
   vực, cổng làng) nhưng bị mảng mực đen đặc nuốt.
3. **Quầng sáng là đĩa phẳng viền cứng** (đèn cổng `c2_01`, hai lò `c2_08`, đá trăng trong `c2_01`, góc `c2_phu`): to, đồng màu, viền tròn hoàn hảo.
   Trông giống quầng kỹ thuật số hay vòng chọn, không giống bản in. Đổi sang vòng in đồng tâm hoặc chấm hạt (halftone mực trắng ngà) có mép bị dao cắt.
4. **Trăng phản chiếu** ở `c2_01` là 2–3 đĩa xám sáng phẳng: cùng vấn đề với mục 3.

## 5. Hồ Tinh dạng người (pha 2)

| Mục | Kết quả |
|---|---|
| Đúng 03 §1.4 (áo lông chim trắng, tóc xõa, mặt trống, không mặt nạ, không gợi dục) | **OK** (`tong_hop_trum.png`, hàng cuối) |
| Cỡ | **Lưu ý.** 16 × 24 đúng spec, ngang cỡ Long Quân. Đọc được trên đêm thường nhờ áo trắng. Trên Ác Mộng hiện tại áo trắng sẽ thành xám xanh, cần sửa mục 4.1 trước |
| Dấu hiệu bản thật (đuôi lửa cáo sau lưng) | **CẦN SỬA.** Lửa chỉ thò ra **một bên** (bên trái hình), nhỏ, trông như một bàn tay đỏ hay ống tay áo hơn là đuôi lửa. Đây là cơ chế cốt lõi (người chơi phải áp sát bản thật) nên dấu hiệu phải đọc được ngay ở 33% |
| Bằng chứng trong game | **CHƯA XEM**: không có ảnh Pixel 3 nào chụp pha 2 trong phòng `c2_tru` |

## 6. Danh sách sửa theo ưu tiên

| # | Mức | Việc | Generator / file | Hướng cụ thể |
|---|---|---|---|---|
| 1 | Cao | Ác Mộng chương 2 quá tối | `assets/data/chuong.json` › chương 2 › `ac_mong` (và kiểm `assets/shaders/ac_mong.gdshader`) | Tách giá trị riêng cho chương 2: `nhan` sáng hơn, khoảng `#A4AFD2`–`#B4BCDA` (thay `#6E7FB0`), `giam_bao_hoa` 0,20. Kẹp độ sáng sau shader ≥ 0,5 của sàn gốc (§0.2). Shader **chỉ** áp lớp nền, không áp quái/trùm (thân Hồ Tinh phải giữ màu ngà). Chụp lại `c2_tru_am_*`, `c2_phu_am_*` trên Pixel 3, chạy lại `kiem_doc_duoc.py` và `tools/kiem_mau.py` (lõi đạn so với màu sau Ác Mộng ≥ 20) |
| 2 | Cao | Sàn chương 2 chưa ra "giấy nhuộm chàm" | `tools/sinh_hinh/kgd_phong.py` | Giấy nền chương 2 nghiêng chàm–tím than (khoảng giữa `#3A2A5C` và `#6B4C8F`, pha giấy), không kaki/xám nâu. Bỏ lớp gạch chéo **toàn sàn**, chỉ giữ gạch chéo làm bóng ở chân đạo cụ và mép tường. Đá nứt sáng hơn một bậc để còn tương phản như chương 1. Rải điểm màu chương: đốm sương `#9C93B8`, vài lửa cáo trang trí, ma trơi nhỏ, ≤ 3% diện tích. `c2_01` phải cùng tông với các phòng còn lại |
| 3 | Cao | Cổng làng sát torii | `tools/sinh_hinh/kgd_dao_cu_c2.py::cong_lang` | Bỏ hai xà chìa ngoài cột: xà chỉ nằm **giữa** hai cột, buộc lạt. Mái đổi thành **mái thuyền Đông Sơn**: nóc võng, hai đầu hồi vút cao, đầu hồi có chim, đúng như nhà sàn ở tranh t3/t4 (dùng lại hàm vẽ nhà ở `kgd_tranh.py` cho đồng bộ). Thay đèn lồng giấy bằng **đuốc** hoặc **đèn dầu đất nung** treo dây. Quầng sáng: xem mục 5 |
| 4 | Trung | Dấu hiệu bản thật của Hồ Tinh dạng người | `tools/sinh_hinh/kg_ho_tinh.py` | 3 lưỡi lửa cáo **đối xứng, xòe như quạt sau vai và đầu**, cao vượt đầu khoảng 30%, viền trắng ngà 1 px (03 §4.3), nhấp 3 Hz. Bóng hình bản thật phải khác bản giả khi tô đen (luật §0.1 câu 2). Chụp pha 2 trên Pixel 3, cả thường và Ác Mộng |
| 5 | Trung | Quầng sáng đĩa phẳng | `tools/sinh_hinh/kgd_phong.py` (chỗ nướng quầng), `kgd_dao_cu_c2.py` | Thay đĩa đồng màu viền tròn bằng 2–3 vòng đồng tâm in nhạt, hoặc halftone chấm ngà thưa dần, mép răng cưa dao. Bán kính nhỏ lại khoảng 60%. Trăng phản chiếu: vệt ngang đứt khúc in ngà trên nước, không phải đĩa |
| 6 | Trung | Đạo cụ cao che quái | `kgd_phong.py` (lớp trước), `kgd_dao_cu_c2.py` (thạch nhũ, tre) | Lớp trước (thạch nhũ, tre) vẽ **khoét trong** (chỉ viền, ruột giấy hoặc gạch thưa) hoặc giảm alpha khi có quái hay người chơi phía sau. Bụi tre `c2_02` thưa đi khoảng 30%, mỗi bụi một khối hình bóng rõ thay cho nhiều cọng rời |
| 7 | Trung | Bằng chứng sai nền | `tools/sinh_hinh/kg_quai_c2.py` (tờ tổng hợp), quy trình chụp | Tờ tổng hợp chương 2 kiểm trên **ô cắt từ sàn thật** (`assets/nen_phong/c2_*/nen.png`) và trên bản sau Ác Mộng, thay vì "giấy chàm × 0,82" đồng màu. Chụp lại Pixel 3 ở phòng nền mới với **quái chương 2**, thay `p3_quai_c2_phong3.png` và `p3_ho_tinh.png` (đang là phòng tile pixel cũ) |
| 8 | Thấp | Ma Trơi xỉn | `kg_quai_c2.py` | Lõi sáng lên một bậc về phía `#7CF2C8` (vẫn là mảng in phẳng, không quầng). Kiểm lại ΔE với lõi B `#B8FF2E` ≥ 20 |
| 9 | Thấp | Elip xanh phẳng ở t4 | `tools/sinh_hinh/kgd_tranh.py` | Đổi thành vòng xoáy nước in (vòng tiếp tuyến hoặc sóng chữ S) quanh chỗ Hồ Tinh chìm |
| 10 | Thấp | Mép vực `c2_12` | `kgd_phong.py` | Thêm 1–2 nét giấy sáng hoặc răng cưa quanh mép vực để quái thân đen không chìm |

Ngoài mỹ thuật, chuyển ux/ui: thanh máu trùm hiện "HO_TINH", "CAO_BA_DUOI" **không dấu** (`c2_*_am_*.jpg`), trong khi chương 1 hiện đúng "NGƯ TINH".

## 7. Chưa xem (CHƯA XEM)

- `production/qa/evidence/story-005/mi-thuat/p3_quai_c2_phong6.png`, `p3_cao_ba_duoi_vo.png`
- `production/qa/evidence/story-005/ac-mong/c2_phu_am_4.jpg`, `c1_tru_am_12.jpg`, `c1_phu_am_*.jpg`, `c1_phu_th_9.jpg`
- `assets/shaders/ac_mong.gdshader` (chưa đọc mã, mới suy ra từ ảnh và `chuong.json`)
- Nền chương 2 các phòng `c2_03/04/06/07/09/10/11/phu` dưới dạng ảnh nướng riêng (mới thấy `c2_01` gốc và 5 ảnh ghép)
- Hồ Tinh dạng người trong game trên Pixel 3: không có ảnh
