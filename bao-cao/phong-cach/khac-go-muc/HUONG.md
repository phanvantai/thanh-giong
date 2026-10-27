# Hướng "Khắc gỗ & Mực": tuyên ngôn phong cách

> Trận đánh trông như một tờ tranh khắc gỗ đang chuyển động. Nền là giấy dó quét điệp, khối là mực than in đậm có nét đục trắng,
> và chỉ có ba màu nhấn in lệch bản: **chàm, đỏ son, vàng nghệ**. Màu rực nhất trên màn hình là đạn và kỹ năng.

Mọi ảnh trong thư mục này đều sinh bằng code (Python 3, Pillow, numpy, scipy). Không có hoạ sĩ, không mua asset, không dùng AI tạo ảnh.
Chạy lại thì ra đúng ảnh cũ (seed cố định):

```
python3 bao-cao/phong-cach/khac-go-muc/sinh/sinh_tat_ca.py      # khoảng 21 s, ra 5 ảnh, ảnh thu nhỏ 33% và kết quả kiểm màu
```

| File | Nội dung |
|---|---|
| `mockup_tran.png` | Phòng chương 1 "Bến Thuyền Đắm" đã thiết kế lại, khoảnh khắc đang đánh |
| `mockup_the.png` | Màn chọn 1 trong 3 kỹ năng (Thường / Quý / Thần, hệ Ngũ hành) |
| `mockup_trum.png` | Hóa Rồng lao vào miệng Ngư Tinh. Dùng làm ảnh store số 1 (có băng chữ quảng cáo) |
| `bang_nhan_vat.png` | Lạc Long Quân (đứng, đánh, trong trận, Hóa Rồng), 5 quái chương 1, Thuồng Luồng. Mỗi mẫu có cỡ thật và bản phóng ×3, kèm phần kiểm hình bóng |
| `bang_bieu_tuong.png` | Thêm phần này để chứng minh luật dùng lặp lại được: đủ **30 kỹ năng + 5 Song Kỹ + 6 ký hiệu hành**, tất cả sinh từ một luật |
| `xem_nho/*_33.png` | Ảnh thu nhỏ 33%, tương đương nhìn trên điện thoại hoặc trong trang store |
| `sinh/` | Mã nguồn (xem §9) |

---

## 1. Cá tính: vì sao hướng này không nhạt

1. **Một chất liệu, không lẫn với game nào khác**: giấy dó, mực đen và nét đục. Các game roguelite mobile phổ biến dùng 3D bóng bẩy hoặc pixel art,
   còn tranh khắc gỗ thì đã có sẵn trong tranh truyện của game (`tools/out/so_sanh_t2.png`). Vì vậy trận đánh và tranh truyện thành **một thế giới liền mạch**.
2. **Chữ ký Việt nằm ngay trong hình bóng, không chỉ trong hoa văn**: mũ lông chim Lạc cao của Lạc Long Quân, thuyền Đông Sơn mũi đầu chim, cột chim Lạc,
   cửa phòng là mặt trống đồng 14 cánh, sóng kiểu vảy cá cuộn xoắn, vỏ ốc xoắn Đông Sơn, rìu xéo (biểu tượng Trảm Yêu) và hình xăm xoắn
   (tục xăm mình của người Lạc Việt để tránh thuồng luồng).
3. **Phòng có địa hình chứ không phải hộp**: mép nước chéo, đảo đá có cửa, bậc đá qua nước, vách đá hai bên, xác thuyền, lưới chài trên cọc tre,
   rạn san hô, bếp lửa, vũng triều, tàu lá dừa che góc làm tiền cảnh. Cảnh có ánh sáng (quầng lửa và quầng mặt trống), có bóng gạch đổ chéo,
   có mặt trước của đá in đậm để tạo chiều sâu.

## 2. Quy trình in (luật gốc, mọi hình đều đi qua)

Hình được in như in một tờ khắc gỗ thật, gồm 4 bản theo thứ tự:

| Bản | Cách in | Ghi chú |
|---|---|---|
| 0. Giấy | Màu `GIAY` + lốm đốm tầng thấp ±5% + hạt mịn + xơ dó (nét ngắn cong) + tối mép 10% | Một texture giấy 512×512 lát lặp, dùng chung toàn game |
| 1. Bản màu | Kiểu **nhân** (multiply), có **vân gỗ** (sọc uốn theo nhiễu, cường độ 18–35%), **lệch bản** (2, 1) px | Chàm, son, nghệ; mỗi bản một lượt in |
| 2. Bản mực | Nhân `MUC`, **mép sần** (nhiễu ở vùng mép), **lỗ mực** (chỗ mực không ăn, khoảng 3% diện tích) | Khối, viền, nét đục (xoá mực, lộ giấy hoặc lộ màu) |
| 3. Điểm sáng | Phủ thường (normal) `TRANG` hoặc màu đạn | Đạn, nét sáng điệp, số sát thương |

Nhân vật in thêm **đế giấy đục** dưới bản màu, để khi đứng trên nước chàm hay trên giao diện mực vẫn nổi như con dấu dán lên.

## 3. Quy tắc nét

| Mục | Quy định (px logic, 1 px logic = 4 px trên máy 1080) |
|---|---|
| Viền mực nhân vật/quái | 0,85–0,95 px logic (3,4–3,8 px máy), nối tròn, mép run 0,16 px logic |
| Viền đạo cụ lớn (đá, thuyền) | 3,4 px máy (cố định, không phụ thuộc cỡ) |
| Nét đục trắng | Thuôn hai đầu, 0,35–0,6 px logic; chạy **theo khối** (đốt tôm, vảy, vân đá dọc, lông vũ), không chạy ngẫu nhiên |
| Gạch bóng | Đường chéo "/" (−45°), cách 1,0 px logic trên nhân vật và 7–8 px máy trên cảnh; chỉ phủ phần **dưới phải** của khối (ánh sáng từ trên trái) |
| Bóng đổ | Đạo cụ có bóng gạch đổ xuống dưới phải (lệch +18, +12 px). Nhân vật có elip mực 30% |
| Không dùng | Gradient mịn trên nhân vật, viền phát sáng neon, dithering kiểu pixel, đổ bóng mềm kiểu 3D |
| Chiều sâu | Đá nhìn 3/4: mặt trên để giấy sáng, **mặt trước là khối mực có vân dọc đục trắng** (cao 16–58 px máy). Biển càng xa càng nhiều gạch mực |

## 4. Bảng màu

Ba màu nhấn của thế giới cộng với các bản pha loãng của chúng (cùng sắc, in mỏng), hai màu chỉ dùng mã hoá hành trên giao diện, và hai màu đạn dành riêng.

| Vai | Tên trong code | Hex | Dùng cho |
|---|---|---|---|
| Nền | `GIAY` giấy dó quét điệp | `#EEE3C8` | Giấy, mặt trên của đá, thẻ |
| | `GIAY_TOI` giấy ố | `#D9C9A3` | Cát ướt, cao nguyên, phiến đá ố |
| | `TRANG` trắng điệp | `#FAF4E4` | Bọt sóng, nét sáng, răng, vòng mắt |
| | `MUC` mực than | `#1C1814` | Mọi khối và viền (không dùng đen tuyền `#000`) |
| **Nhấn 1** | `CHAM` xanh chàm | `#24506A` | Nước, áo choàng Long Quân, thanh Long Khí, phe ta |
| | `CHAM_NHAT` / `CHAM_SANG` | `#7FA3AD` / `#5F98A8` | Vũng nước nông; **thân rồng nước** (in một lượt nên nổi trên nước chàm đậm) |
| **Nhấn 2** | `SON` đỏ son | `#BE3A26` | **Nguy hiểm**: báo trước, mắt yêu, vây yêu, máu; thẻ chí mạng |
| | `SON_NHAT` | `#E3A08A` | Nét phụ hiếm (không dùng diện rộng) |
| **Nhấn 3** | `NGHE` vàng nghệ | `#E7A321` | Ánh sáng (lửa, quầng), đồng (giáo, mặt trống), **đòn của người chơi**, bậc Thần |
| | `NGHE_NHAT` | `#F0D9A0` | Cát, vỏ ốc, bụng rồng |
| Mã hoá hành (chỉ giao diện) | `LUC` Mộc / `BAC` Kim / `THO` Thổ | `#5E8B3A` / `#9B988F` / `#A9782F` | Đĩa biểu tượng; Thủy = chàm, Hỏa = son, Trung tính = giấy ố |
| **Đạn địch** (dành riêng) | `DAN_A` / `DAN_B` / `DAN_VIEN` | `#FF3C8E` / `#B8FF2E` / `#FFE3F0` | Giữ nguyên luật 06 §2: không dùng ở bất kỳ chỗ nào khác |

**Phe nhận ra bằng màu nhấn**: phe ta là chàm + nghệ, phe yêu là mực + son. Người chơi không phải đọc chi tiết vẫn biết ai là ai.

**Kiểm màu** (`sinh/kiem_mau_khac_go.py`, dùng lại `de2000` của `tools/kiem_mau.py`): kết quả hiện tại **ĐẠT**.
Lõi A cách màu gần nhất (son) 26,9; lõi B cách màu gần nhất (nghệ nhạt) 23,5; sau Ác Mộng thì ≥ 33,5; hai lõi cách nhau 86,4. Viền đạn cách giấy 21,3.
Viền đạn đứng sát giấy (21,3) nhưng không đáng lo, vì trên nền giấy đạn còn có **vành mực 3 px** bên ngoài (xem §6).

**Chương 2 và 3 dùng cùng luật, chỉ đổi giấy và màu nền** (`mau.CHUONG`):
- C2 Đầm cáo Hồ Tinh (đêm): giấy nhuộm xám `#D7CDB8` được phủ một lượt chàm tím `#2B2540` ở 60–70%, nên giấy thành "đêm". Lửa cáo là đạn loại B
  (xanh chanh), sáng nhất màn. Son dùng cho mắt cáo và đuốc. Sương là nét đục trắng loãng.
- C3 Rừng thiêng Mộc Tinh: giấy hơi lục `#E4E0C2` + bản rêu `#2F4A2A` thay cho bản chàm. Gỗ và rễ là khối mực có vân gỗ đục. Nấm và đom đóm dùng nghệ.

## 5. Tỉ lệ nhân vật và cỡ sprite

Vẫn dùng **khung logic 270 × 480 và hitbox cũ** (không đổi mô phỏng). Hình vẽ được phép **lớn hơn khung pixel cũ** để đọc rõ. Hitbox giữ nguyên.

| Đối tượng | Cao/dài hình (px logic) | Hitbox | Texture nướng sẵn ×4 | Ghi chú |
|---|---|---|---|---|
| Lạc Long Quân | 40 (kể cả mũ lông 13) | r 4 ở ngực | 192 × 192 / khung | Chibi: đầu 10, thân 8, chân 7; mũ lông là chữ ký hình bóng |
| Tôm Binh | 32 (kể cả râu) | r 6 | 160 × 160 | Râu cong vút ra sau |
| Cua Đá | 30 rộng | r 8 | 160 × 128 | Càng trái to hơn càng phải |
| Sứa Lửa | 22 | r 6 | 128 × 128 + quầng shader | Chuông nghệ, lõi son, sáng lên trước khi nổ |
| Cá Kiếm | 45 dài | r 6 | 192 × 96 | Mỏ kiếm, vây buồm son |
| Ốc Mượn Hồn / Ốc Con | 20 / 11 | r 7 / r 4 | 112 / 64 | Vỏ xoắn Đông Sơn |
| Thuồng Luồng đầu | 30 | theo 03 | 160 × 160 | Thân đốt vẽ theo đường cong |
| Ngư Tinh đầu | 60 × 50 | theo 03 | 512 × 448 (×4 đã đủ cho ảnh store) | 10 đốt tròn có chân rết + đuôi chẻ |
| Đạn địch | 6–10 (lõi 3,75 + vành) | không đổi | **vẽ bằng shader** (đĩa 3 vòng), không cần sprite | |
| Biểu tượng kỹ năng | 32 | | 128 × 128 | `bieu_tuong.py` |

Phần **kiểm hình bóng** trong `bang_nhan_vat.png` tô đen tuyền 8 nhân vật ở cỡ thật. Loài nào cũng nhận ra được chỉ bằng bóng. Luật này phải
chạy lại cho từng quái mới (cổng duyệt M3).

## 6. Giữ trận đọc được (luật bắt buộc)

1. **Đạn địch** là đĩa 3 vòng: vành mực 3 px, rồi quầng điệp `DAN_VIEN` 3,5 px, rồi lõi hồng hoặc chanh, cộng chấm sáng và đuôi mờ theo hướng bay.
   Trên giấy và cát, vành mực tách đạn khỏi nền. Trên nước chàm và trên khối mực, quầng điệp tách đạn khỏi nền. Đạn luôn tròn, còn đòn của người chơi
   luôn **dài** (lao đồng hình thoi vàng nghệ có vệt tốc độ), nên phân biệt được bằng hình dạng chứ không chỉ bằng màu.
2. **Báo trước** = **gạch son 45° + viền son nét đứt + mũi tên chữ V** (làn húc), hoặc vòng nét đứt (vòng đánh). Gạch bóng của cảnh là mực xiên "/",
   còn báo trước là son, xiên ngược theo hướng làn. Hai loại không lẫn được.
3. Kỹ năng của người chơi nổ ra **sao gãy khúc vàng nghệ, lõi trắng, vành mực răng cưa**, không bao giờ dùng son diện rộng.
   Son dành cho nguy hiểm.
4. Người chơi có **vòng nghệ dưới chân** với 4 hạt thoi, cộng một quầng sáng nhẹ. Tìm ra nhân vật trong 0,2 giây trên mọi nền.
5. Cảnh **không bao giờ dùng hồng/chanh rực**. Màu bão hoà mạnh nhất của cảnh là nghệ (lửa), mà lửa luôn đứng yên trên đạo cụ.
6. Hạt và hiệu ứng nền (bọt, khói, xơ giấy) có độ tương phản thấp hơn nhân vật. Gạch bóng chỉ dùng ở ×4 trở lên, ở cỡ nhỏ hơn thì bỏ.

## 7. Ánh sáng

- Nguồn chính: **trên trái** (ánh trời), thể hiện bằng mặt trên của đá để giấy và gạch bóng dưới phải.
- **Quầng nghệ** là nguồn sáng cục bộ: bếp lửa, lò rèn, cửa mặt trống, miệng Ngư Tinh. Vẽ bằng multiply nghệ (bán kính 30–40 px logic) cộng lõi screen trắng.
  Trong game, phần này là `PointLight2D` hoặc sprite quầng cộng màu (additive), nhấp nhẹ 2–3 Hz.
- Tối mép giấy 10–16%. Trùm và Ác Mộng có thêm vệt mực loang ở hai góc.
- Biển: càng xa (lên trên) càng nhiều gạch mực, để tạo chiều sâu.

## 8. Độ phân giải gốc và cách scale

- **Mô phỏng giữ 270 × 480 logic** (mọi số trong 02/03/07 giữ nguyên).
- **Hình chuyển từ pixel art sang "vector nướng sẵn"**: script vẽ ở ×4 (tức 1080 px ngang) với khử răng cưa ss×3–4, rồi xuất texture.
  Trong Godot đổi `scale_mode = fractional`, `texture_filter = linear + mipmap`. Bỏ `integer` và `Nearest`, vì đây không còn là pixel art.
- Trên mọi máy: `stretch_mode = canvas_items`, `aspect = expand`. Máy rộng 1170 hoặc 1290 px phóng texture ×1,08–1,19 (vẫn sắc, vì nét dày ≥ 3 px).
  Máy 720 px thu ×0,67 qua mipmap. Máy tính bảng (≥ 1536 px) dùng bộ texture **×6** xuất thêm (cùng code, chỉ đổi `k`).
- Chữ là phông vector Be Vietnam Pro (giữ nguyên 05 §8).
- **Nền phòng nướng thành ảnh theo từng sơ đồ** (16 × 26 ô ra 1024 × 1664 px, kèm phần viền dư theo chương). Bộ sinh đọc `assets/data/phong/*.json`:
  ô `#` thành đá 3/4, `~` thành nước chàm đục sóng, mép nước có bọt điệp, rìa phòng là vách đá. Đạo cụ trang trí được rải theo seed vào ô không đi được.
  Mỗi sơ đồ ra 3 lớp: **nền** (sàn, nước, bóng), **trước** (đỉnh đá, lá dừa, cột, để vẽ đè lên nhân vật) và **động** (sóng, lửa).
- Vùng an toàn: dải HUD đệm theo `get_display_safe_area()`. Mockup dùng đệm 96 px máy cho đảo động hoặc tai thỏ. Dải HUD là xà mực mép răng cưa,
  nên tai thỏ chìm vào nền mực.

## 9. Sinh bằng code thế nào (`sinh/`)

| Module | Vai |
|---|---|
| `khac.py` | Lõi: `Tranh` (giấy, vân gỗ, lỗ mực, in nhân/phủ/cộng, gạch bóng), `Ve` (vẽ vector ss×3 rồi thu nhỏ), làm mượt Catmull-Rom, mép run, nét thuôn, hoa văn (sao, vòng tiếp tuyến, răng cưa, xoắn) |
| `hinh.py` | Bộ dựng nhân vật bằng lệnh `phan / khoi / net / khac / gach / sang`, in đúng thứ tự bản (màu lệch, rồi mực, rồi sáng) |
| `nhan_vat.py`, `quai.py`, `trum.py` | Lạc Long Quân (4 tư thế), 6 quái C1; rồng nước, Thuồng Luồng, Ngư Tinh theo **đường cong bất kỳ** (chuỗi đốt) |
| `canh.py` | Biển, bọt, cát, đá 3/4, vách đá, bãi đá Voronoi, thuyền Đông Sơn, lưới chài, san hô, cột chim Lạc, mặt trống, lửa, lò rèn, lá dừa, vũng triều |
| `fx.py` | Đạn địch, lao đồng, báo trước, mực loang, nổ kỹ năng, sóng vòng, số sát thương |
| `giao_dien.py`, `bieu_tuong.py` | HUD, thanh máu trùm, nút con dấu; 40 biểu tượng sinh theo luật |
| `mockup_*.py`, `bang_nhan_vat.py`, `sinh_tat_ca.py`, `kiem_mau_khac_go.py` | Dựng ảnh, chạy tất cả, kiểm màu |

**Chuyển vào game** (đề xuất `tools/sinh_hinh_kg/`):
- Mỗi nhân vật là một hàm có tham số tư thế (góc tay, chân, miệng). Một khung hình là một lần gọi hàm, xuất atlas.
  Long Quân cần khoảng 24 khung như 06 §3.1 (đứng 2, chạy 4, ném 3, trúng 1, chết 4, mỗi hướng). Chuyển động phụ làm bằng thủ tục (nhún, nghiêng, chớp trắng).
- Thân đốt (rồng, Ngư Tinh, Thuồng Luồng, Rết Tinh) nướng **từng đốt** (đầu, đốt, đuôi) rồi ghép theo hệ chuỗi đốt có sẵn (07 §8). Hàm `trum.py` đã vẽ theo đường cong.
- Shader dùng chung: `giay.gdshader` (nhân texture giấy và xơ lên toàn cảnh), `muc_loang.gdshader` (ngưỡng nhiễu có bán kính tăng dần, cho quái hiện ra hoặc chết),
  `song_cham.gdshader` (cuộn hàng cung sóng 4 px/s, lấp lánh điệp), `dan.gdshader` (đĩa 3 vòng, không sprite). Giữ shader Ác Mộng cũ.

## 10. Ước lượng chi phí làm đủ game (agent viết code, người duyệt)

| Hạng mục | Khối lượng | Ước lượng |
|---|---|---|
| Lõi in + shader Godot + đổi pipeline hiển thị (bỏ pixel art) | 1 lần | 2 ngày |
| Lạc Long Quân 24 khung + 4 vũ khí + 4 trang phục (đổi bảng màu) | | 2 ngày |
| 15 quái (3 chương), mỗi quái 3 khung | ~1,5 giờ/quái | 3 ngày |
| 6 trùm (đốt/mảnh, khung miệng, mảnh vỡ) | ~0,6 ngày/trùm | 4 ngày |
| Bộ sinh nền phòng theo sơ đồ (3 chương × ~14 sơ đồ) + đạo cụ chương 2, 3 | | 4 ngày |
| 40 biểu tượng (đã có luật và bản nháp) + UI (thẻ, Làng, Mặt Trống, Thư Tịch) | | 3 ngày |
| Hiệu ứng, số, hạt + kiểm đọc được (bot chụp màn, so ảnh 33%) | | 2 ngày |
| **Tổng** | | **khoảng 20 ngày làm việc**, cộng 3–4 vòng duyệt với chủ dự án |

Mỗi hình đã nằm trong code nên sửa một luật (ví dụ dày nét, màu son) là chạy lại cả bộ trong vài phút.

## 11. Hiệu năng mobile

- Nền phòng 1024 × 1664: RGBA thô 6,8 MB, nén ASTC 6×6 hoặc ETC2 còn khoảng 0,8–1,7 MB. Chỉ nạp phòng hiện tại và phòng kế tiếp.
- Nhân vật và quái mỗi chương 1–2 atlas 2048², nén ASTC, khoảng 2–4 MB. Toàn game dưới 60 MB texture trên đĩa.
- Mỗi khung chỉ có vài lượt vẽ: nền, khoảng 2 atlas, đạn (một `MultiMesh` dùng `dan.gdshader`), lớp trước, HUD. Shader giấy là một lượt nhân toàn màn với texture 512² lát.
  Máy tầm trung (Mali-G57 hoặc Adreno 610) giữ được 60 fps. Có tuỳ chọn tắt shader giấy và quầng sáng ở chế độ tiết kiệm pin.
- Không vẽ vector lúc chạy. Mọi thứ nướng sẵn, trừ đạn, sóng vòng và báo trước (dùng `draw_*` giống 06 §6).

## 12. Rủi ro và cách giảm

| Rủi ro | Mức | Cách giảm |
|---|---|---|
| Phải bỏ pipeline pixel art đã làm ở M0b (asset, `scale_mode integer`, test hình) | Cao | Quyết định ngay. Logic không đổi, chỉ thay lớp hình và thiết lập stretch. Test hình đổi sang so ảnh có ngưỡng |
| Hoạt cảnh cứng kiểu "rối giấy", vì mỗi khung là một lần gọi hàm | Trung bình | Tham số hoá xương (góc tay, chân, đầu), nội suy 6–8 khung. Thêm nhún, nghiêng, chớp. Chấp nhận nhịp hoạt cảnh kiểu tranh (ít khung, dứt khoát) như một phần chất liệu |
| Cảnh rối, gạch bóng và hạt giấy làm nhiễu ở cỡ nhỏ | Trung bình | Luật §6.6, kiểm bằng ảnh 33%. Sàn giữ thưa, chi tiết dồn ra mép |
| Đơn điệu qua 3 chương | Thấp–trung bình | Đổi giấy và bản nền theo chương (§4), mỗi chương một bộ đạo cụ chữ ký: C2 hang đá, đuốc, lửa cáo; C3 rễ, trống trên giá, đom đóm |
| Văn hoá: lẫn hoa văn ngoại lai | Thấp | Chỉ dùng mẫu Đông Sơn (sao, vòng tiếp tuyến, răng cưa, chim Lạc, thuyền) và danh sách cấm 06 §4.6. Đã kiểm: không torii, không mặt nạ cáo, không chữ Hán |
| Phông: chỉ có Be Vietnam Pro | Thấp | Tiêu đề lớn có thể thêm mép sần, dùng chung luật in với hình |

## 13. Bước tiếp đề xuất

1. Chủ dự án duyệt hướng qua 3 mockup và ảnh 33%.
2. Dựng **phòng thật đầu tiên** (sơ đồ `c1_01`) từ JSON ra 3 lớp nền và chạy trong Godot cùng Tôm Binh, để đo fps và độ đọc khi chuyển động.
3. Nếu đạt thì chuyển `tools/sinh_hinh/` sang các module ở §9, theo thứ tự: Long Quân, quái C1, trùm C1, rồi tới UI.
