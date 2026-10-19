# Hướng mỹ thuật "Sơn mài phát sáng"

*Lạc Long Quân: Trừ Yêu* · đề xuất của giám đốc mỹ thuật hướng `son-mai` · 18/10/2026

Mọi ảnh trong thư mục này sinh bằng code (Python 3.13, Pillow 12, numpy 2, scipy, OpenCV đã có sẵn trên máy). Không có họa sĩ, không mua asset, không dùng AI tạo ảnh. Lệnh sinh lại toàn bộ (≈ 4 phút, seed cố định nên lần nào cũng ra đúng ảnh cũ):

```
python3 bao-cao/phong-cach/son-mai/sinh/tat_ca.py
```

| File | Nội dung |
|---|---|
| `mockup_tran.png` | 1080×1920. Phòng chương 1 "Vịnh Thuyền Đắm" đã thiết kế lại, đang giữa trận |
| `mockup_the.png` | 1080×1920. Màn chọn 1 trong 3 kỹ năng, có đủ ba bậc Thường, Quý, Thần |
| `mockup_trum.png` | 1080×1920. Hóa Rồng đánh Ngư Tinh ở pha 2. Dùng làm ảnh store số 1, có dải phụ đề |
| `bang_nhan_vat.png` | Long Quân (đứng, đánh, đánh quay lưng, Hóa Rồng), 5 quái chương 1, Thuồng Luồng (ngậm và há), đầu Ngư Tinh. Mỗi hình có bản phóng to, bản cỡ thật trên máy và bóng hình. Cuối bảng là phần thử đọc đạn trên nền 3 chương |
| `bang_bieu_tuong.png` | Đủ 30 biểu tượng kỹ năng, 5 Song Kỹ và 5 biểu tượng hành, sinh từ một quy tắc |
| `xem_33.png` | Ba mockup thu nhỏ còn 33% để kiểm như khi nhìn trên điện thoại hoặc trang store |
| `sinh/` | Script: `sm_core` (lõi vẽ và chất liệu), `sm_nv` (nhân vật, quái, trùm, đạn), `sm_canh` (nền và đạo cụ), `sm_fx` (hiệu ứng), `sm_ui` (HUD và khung), `sm_icon` (biểu tượng), 5 script ảnh, `tat_ca.py`, `kiem_mau_son_mai.py` |

---

## 1. Tuyên ngôn

**Mỗi màn chơi là một bức tranh sơn mài đang sống.** Nền là lớp then đen và nâu cánh gián đã mài bóng. Trên đó, vàng lá, bạc lá, vỏ trứng và son đỏ được dát vào như cách các họa sĩ Việt làm tranh sơn mài. Chỉ có ba thứ được tự phát sáng: **đạn địch**, **kỹ năng và Long Khí**, **vạch báo trước**. Nhờ vậy màn hình tối, sang và tương phản cao, nhưng người chơi luôn đọc được tình huống.

Ba nét làm nên cá tính, để người xem nhận ra game ngay cả khi ảnh chỉ còn 300 px:

1. **Đường đồng mức sơn mài.** Nước biển gồm nhiều tầng sơn, mỗi ranh tầng là một đường chỉ vàng. Cát có đường triều chạy song song bờ. Đá có vân tầng. Cả màn chơi dùng chung một ngôn ngữ "lớp sơn được mài lộ".
2. **Khảm vỏ trứng.** Bọt sóng, lông chim trên mũ Long Quân, răng quái, vỏ ốc và mảnh vỡ khi nổ đều là vỏ trứng vỡ (sinh bằng Voronoi). Đây là chất liệu chỉ tranh sơn mài mới có.
3. **Nổ kỹ năng là một mặt trống đồng phát sáng**, gồm sao 14 cánh, vòng tròn tiếp tuyến và sóng xung kích. Chữ ký Đông Sơn hiện ra ở đúng khoảnh khắc đã tay nhất của trận.

Bản sắc Việt nằm trong đồ vật chứ không chỉ trong hoa văn: thuyền Đông Sơn mũi đầu chim Lạc, buồm cánh dơi, cọc đăng tre, lưới chài phơi, cột đồng cắm lửa, cửa đồng mặt trống, "tôm binh cua tướng", rồng thời Lý với môi cuộn.

## 2. Quy tắc hình khối và nét

| Luật | Giá trị (đv = 1 px logic của khung 270×480; ×4 ra px máy 1080) |
|---|---|
| Khối sơn | Mỗi mảng màu là một khối có 3 nấc (tối, giữa, sáng) theo hướng sáng trên-trái, cộng **một vệt bóng sắc hình lưỡi liềm** ở mép trên-trái. Đây là dấu hiệu của bề mặt sơn bóng. Hàm `lacquer()` tính tự động từ trường khoảng cách của mặt nạ |
| Viền ngoài | Then `#0B0807`, dày **0,9 đv** (≈ 3,6 px máy). Mọi nhân vật, quái và đạo cụ đều có viền ngoài. Hàm `outline_under()` |
| Nét trong | Then 0,35 đv giữa các mảng (`Ve.part`) |
| Chỉ vàng | 0,3 đv. Chỉ dùng cho phe người chơi, trùm, đồ thờ và đồ Đông Sơn. Quái thường dùng chỉ then hoặc bạc, để mắt phân phe ngay |
| Vỏ trứng | Chỉ dùng cho mảng ≥ 6 đv. Mảnh nhỏ hơn sẽ rối thành nhiễu |
| Mắt quái | Lòng ngà, con ngươi then, chấm trắng. Đọc được ở 16 đv |
| Hình bóng | Mỗi quái có một nét bóng hình riêng: râu dài và kích (Tôm Binh), mai rộng và càng lệch (Cua Đá), chuông và tua (Sứa), buồm và mỏ kiếm (Cá Kiếm), vỏ xoắn (Ốc). Phần bóng hình trong `bang_nhan_vat.png` chứng minh điều này |
| Cấm | Theo danh sách ở 06 §4. Mũ của Long Quân là **chùm lông vút ngược ra sau như người trên trống đồng**, không vẽ vòng quạt kiểu mũ thổ dân châu Mỹ |

## 3. Bảng màu

Mỗi chất liệu là một dải màu, không phải một màu lẻ. Định nghĩa gốc nằm ở `sm_core.P`.

| Nhóm | Màu |
|---|---|
| Then | `#0B0807` then · `#17100C` then 2 · `#2E1A10` nâu cánh gián · `#4A2C18` nâu |
| Son | `#5E120E` son thẫm · `#A8231B` son · `#D8432A` son tươi · `#F2734A` son sáng |
| Vàng lá | `#5A3510` · `#9A6A22` · `#D4A23F` · `#F3D27A` · `#FFF2C4` |
| Bạc lá | `#2E3740` · `#6D7A84` · `#AEB9BE` · `#E4EAEA` |
| Vỏ trứng | `#C9B996` · `#EFE6D2` · `#F6EBD0` |
| Ngọc (Long Quân, rồng, nước sáng) | `#06302F` · `#0F5B55` · `#1E8C7C` · `#46CDB5` · `#A8FFE9` |
| Biển chương 1 | `#03121A` · `#082A36` · `#0D4652` · `#17707A` · lân tinh `#A6E4FF` |
| Cát chương 1 | `#1E130C` · `#3A2416` · `#5B3B22` · `#86603A` · lớp son mài lộ `#5A2216` |
| Đá ghềnh | `#080B0D` · `#1C282E` · `#4A626A` + chỉ vàng tầng + bạc đỉnh |
| Da | `#B47652` · `#E3AE84` · `#F6D2AE` |
| San hô (son cam, **không hồng**) | `#8E2A18` · `#E0623A` |
| **Đạn địch A** (chỉ dùng cho đạn) | lõi `#FF3C8E`, viền `#FFE3F0` |
| **Đạn địch B** (chỉ dùng cho đạn) | lõi `#B8FF2E`, viền `#FFE3F0` |
| Báo trước | `#FF5A3C` (dải 30%, mép đặc, có mũi tên chạy dọc) |
| Hành | Kim `#3B4650`/`#DDE6EA` · Thủy `#0B3F4A`/`#7FF3DC` · Mộc `#1F4A1E`/`#5FB070` · Hỏa `#6A1410`/`#FFB070` · Thổ `#4A2E14`/`#F3D27A` |
| Bậc | Thường đồng `#B07A45` · Quý ngọc `#46CDB5` · Thần vàng `#F3D27A` |

Ba chương dùng chung các dải vật liệu (then, vàng, bạc, vỏ trứng, son), chỉ đổi **dải nền**:

- **Chương 2, Long Biên (đêm):** then tím `#0E0B1A` mài lộ `#3A2A5C`. Đường đồng mức dùng **bạc lá** thay vàng (ánh trăng). Lửa cáo trang trí lấy từ dải son. Ma trơi là ngọc lạnh.
- **Chương 3, Rừng Thiêng:** then lục `#0B160C` mài lộ `#34552A`. Đường đồng mức vàng như vân gỗ. Nấm dùng vàng lá, đom đóm là chấm vàng cộng sáng.

Phần cuối `bang_nhan_vat.png` có đủ ba nền này, đặt cạnh đạn A và B ở 3 cỡ.

**Kiểm màu:** `sinh/kiem_mau_son_mai.py` dùng lại `tools/kiem_mau.py` (CIEDE2000). Script so lõi đạn với toàn bộ bảng màu trên, cộng 2.000 pixel thật lấy từ nền `mockup_tran.png`. Kết quả hiện tại: lõi A gần nhất là màu báo trước, cách 24,6. Lõi B gần nhất là vàng 4, cách 22,6. A và B cách nhau 86,4. **Đạt ngưỡng ≥ 20.**

Bài học trong lúc làm: lần chạy đầu lõi B **không đạt**. Ánh lân tinh màu ngọc cộng lên chỉ vàng và bọt biển đã tạo ra màu vàng chanh, chỉ cách lõi B 14,6. Màu sáng hành Mộc cũ `#B9E86A` cũng chỉ cách 7,7. Đã sửa bằng ba việc: lân tinh đổi sang xanh lam, không cộng sáng lên chỉ vàng và bọt, màu sáng hành Mộc đổi sang `#5FB070`. Luật rút ra: **không cộng ánh sáng xanh lá hay ngọc lên mảng vàng.** Phải giữ luật này khi làm chương 3.

## 4. Tỉ lệ và kích thước

| Đối tượng | Hitbox (giữ nguyên dữ liệu 03) | Hình vẽ | Texture ở ×4 |
|---|---|---|---|
| Long Quân | r 4 | Cao ≈ 40 đv tính cả mào lông. Đầu : thân ≈ 1 : 1,9 (chibi anh hùng) | Khung 176×216 |
| Quái thường | r 4–9 | **Vẽ to hơn hitbox khoảng 1,3 lần** (Tôm Binh cao ≈ 30 đv, Cua Đá rộng ≈ 34 đv) | 100–160 px |
| Trùm phụ (đầu) | r ~10 | Thuồng Luồng ≈ 52×56 đv | ≈ 210×225 |
| Ngư Tinh (đầu) | điểm yếu miệng | ≈ 96×92 đv, gấp đôi spec 48×40 vì đây là khoảnh khắc store | ≈ 420×400 |
| Đạn địch | r 2–3,1 | Lõi, thêm vành ngà 1,18r, quầng then 1,55r, quầng sáng | 6–10 đv thành 25–40 px |
| Biểu tượng kỹ năng | | 32×32 | 128×128 |

Hình to hơn hitbox nhưng **hitbox vẫn vẽ ở giữa ngực hoặc thân** như cũ. Vòng chân ngọc của Long Quân luôn cho biết anh đứng ở đâu.

## 5. Ánh sáng

1. **Hướng sáng chung: trên-trái.** Mọi khối sơn, đá và chỉ vàng mép sáng đều theo hướng này.
2. **Vũng sáng màu.** Cột lửa và lò rèn cho vũng ấm, nước và Long Quân cho vũng ngọc lạnh, hàm Ngư Tinh cho vũng son. Trong game làm bằng sprite gradient cộng màu (`den()`), rẻ hơn Light2D.
3. **Phát sáng có kỷ luật.** Chỉ đạn địch, kỹ năng, Long Khí, báo trước, lửa và lân tinh được cộng sáng. Nền chỉ có bóng sơn.
4. **Hậu kỳ:** bloom với ngưỡng 0,7, grade (vùng sáng ấm, vùng tối hơi lạnh), vignette khoảng 0,4. Trên máy yếu thì tắt bloom, quầng vẫn có sẵn trong sprite.

## 6. Giữ đạn đọc được

- **Độ sáng có tầng.** Nền ở L* 8–35. Nhân vật ở L* 40–80 và có viền then. Đạn ở L* 60–95, thêm quầng. Đạn luôn là thứ sáng nhất trong vùng của nó.
- **Cấu trúc đạn cố định,** từ ngoài vào trong: quầng then 55% (tách khỏi nền sáng như bọt và lửa), vành ngà, lõi màu dành riêng, tâm gần trắng, chấm bóng. Dù đặt trên nền tối hay sáng, đạn vẫn có một vòng tương phản.
- **Hình khác nhau cho việc khác nhau:** đạn là tròn, báo trước là dải hoặc vòng có mép đặc và mũi tên, đạn ta là thuôn dài với vệt vàng ấm. Không loại nào mượn hình của loại khác.
- **Màu dành riêng** được kiểm bằng script ở §3. Mỗi khi thêm chất liệu hoặc chương mới thì chạy lại.
- **Phép thử 33%:** xem `xem_33.png`. Đạn hồng, đạn xanh chanh, vạch đỏ và vị trí Long Quân vẫn nhận ra được.

## 7. Độ phân giải gốc và cách scale

Đề xuất thay pixel art 270×480 nguyên bội bằng **"logic 270×480, vẽ hi-res ×4"**:

- **Lối chơi giữ nguyên.** Toạ độ, hitbox, tốc độ và sơ đồ 16×26 ô vẫn tính bằng px logic. Dữ liệu ở 02, 03, 07 không phải đổi.
- **Godot:** `stretch_mode = canvas_items`, `aspect = expand`, **`scale_mode = fractional`**, texture filter **Linear + mipmaps**, tắt pixel snap. Sprite dùng texture ×4 và `scale = 0.25`. Với canvas_items, 2D được vẽ ở độ phân giải thật của máy nên texture ×4 hiện sắc trên máy 1080. Máy 1290 (Pro Max) có hệ số ≈ 4,78, chỉ phóng nhẹ, mipmap lo phần còn lại. Máy tính bảng có thể xuất thêm bộ ×6 bằng chính script đó: hình là vector thủ tục nên chỉ cần đổi `s`.
- **Phần dư màn hình dài** (chẳng hạn 270×600) dùng biển, ghềnh đá hoặc rừng của chương, vẽ tràn ra ngoài phòng như trong mockup. Không còn khung gạch.
- **Vùng an toàn:** HUD bắt đầu dưới phần đệm `get_display_safe_area()`. Mockup chừa 18 đv (72 px) cho lỗ camera.

## 8. Sinh bằng code thế nào

```
sm_core   Canvas premultiplied · mask đa giác supersample ×4 trong khung bao · Pen (đv logic → px, xoay, lật)
          chất liệu: tex_then (fbm mài), tex_vang/tex_bac (tờ lá vuông + loang), tex_trung (Voronoi 2 tầng), rac_vang
          lacquer(): 3 nấc + bóng sắc từ distanceTransform · outline_under() · rim_outer() · chữ Be Vietnam Pro (OFL, có sẵn trong godot/assets/phong)
sm_nv     ve_long_quan(s, tu_the) · ve_rong_dau/dot · 5 quái · ve_thuong_luong_dau(ha) · ve_ngu_tinh_dau/dot/duoi · đạn · vỏ sò · lò rèn
sm_canh   ve_nuoc (tầng + chỉ vàng + bọt trứng + lân tinh) · ve_cat (đường triều) · ve_da (vân tầng) · ve_loi_da · thuyền Đông Sơn ·
          cột đồng + lửa · cửa đồng · cọc tre · lưới · san hô · rong · sỏi · den() · bloom/grade/vignette
sm_fx     vạch/vòng báo trước · vệt lao · no_mat_trong (nổ mặt trống) · chim Lạc lửa · rắn nước · số sát thương
sm_ui     khung then-vàng-then · thanh (máu, Long Khí, máu trùm) · huy chương · HUD đủ
sm_icon   huy_chuong(hành, bậc) + 35 glyph ghép từ khoảng 15 nét (giáo, sóng, lá, lửa, núi, khiên, chim, xoáy...)
```

**Hoạt cảnh:** mỗi hàm nhân vật nhận tham số tư thế (`tu_the`, `ngam`, `gio`, `sang`, `ha`, `chan`, `rung`), nên khung hình được tạo bằng cách quét tham số chứ không vẽ lại. Phần còn lại làm bằng chuyển động thủ tục như 06 §1 đã định (nhún, nghiêng, chớp trắng). Chuỗi đốt (rồng, Ngư Tinh, Thuồng Luồng) xoay theo hướng ngay trong game.

**Nền phòng:** bake mỗi sơ đồ phòng (sàn, nước, đá ghềnh, đạo cụ tĩnh) thành một ảnh 1080×1920 WebP, chừng 300–500 KB. Đạo cụ cao (thuyền, cọc, cột lửa) xuất thêm sprite riêng để y-sort và che quái. Nước động bằng shader dùng một "bản đồ tầng" (distance field 8-bit xuất cùng ảnh) để trượt chỉ vàng và lân tinh.

## 9. Chi phí làm đủ game (giờ làm của agent, có vòng tự xem và sửa)

| Hạng mục | Ước lượng |
|---|---|
| Lõi phong cách, chương 1, mockup, 40 biểu tượng (**đã xong ở bước này**) | ~1 ngày |
| 10 quái còn lại của chương 2–3, mỗi con 3–4 khung tham số | 15–20 h |
| 4 trùm còn lại (Cáo Ba Đuôi, Hồ Tinh 9 đuôi, Rết Tinh, Mộc Tinh 96²), ghép mảnh và khung | 25–30 h |
| 2 dải nền chương, đạo cụ chương (tre, hang, lò gạch, rễ, nấm, trống trên giá), ~42 sơ đồ phòng bake | 25–30 h |
| UI còn lại (Làng, Mặt Trống, Lò Đúc, Thư Tịch, Kết quả, Cài đặt...) | 15–20 h |
| 8 tranh truyện (có thể giữ khắc gỗ hoặc chuyển sang sơn mài khổ ngang) | 10–12 h |
| Store: biểu tượng app, feature graphic, ảnh chụp | 4–6 h |
| Tích hợp Godot (import, shader nước, quầng, đổi bảng màu trang phục, bake) | 15–20 h |
| **Tổng** | **≈ 110–140 giờ agent**, khoảng 3–4 tuần lịch nếu chủ dự án duyệt mỗi cổng |

Máy tính chỉ cần chạy dưới 15 phút để sinh toàn bộ asset. Không có chi phí tiền.

## 10. Hiệu năng mobile

- **Draw call:** 1 ảnh nền, 1 lớp nước có shader, khoảng 40 sprite đạo cụ và nhân vật, tối đa 200 đạn trong 1 atlas, tất cả cùng một material cộng sáng nên gom được. Mục tiêu dưới 60 draw call.
- **Quầng nằm sẵn trong texture,** không blur khi chạy. Bloom toàn màn là tùy chọn, chỉ bật ở mức đồ họa "Cao" (Compatibility renderer, mip-glow 1 lượt).
- **VRAM:** mỗi chương 1 atlas 2048² ASTC 6×6, khoảng 1,8 MB, cộng nền phòng hiện tại khoảng 4 MB khi giải nén ASTC. Tổng dưới 40 MB.
- **Dung lượng tải:** khoảng 42 nền × 0,4 MB ≈ 17 MB, cộng atlas, UI và tranh khoảng 10 MB. Gói vẫn dưới 150 MB cùng âm thanh.
- **Shader nước:** 2 lần lấy mẫu texture cộng một phép sin, chạy được trên GPU Mali-G52.

## 11. Rủi ro và cách giảm

| Rủi ro | Cách giảm |
|---|---|
| Màn tối khó xem ngoài trời hoặc trên máy để độ sáng thấp | Giữ sàn ở L* ≥ 18 trong vùng chơi. Có thanh "Độ sáng nền" trong Cài đặt. Đạn có vành ngà nên không phụ thuộc nền |
| Chibi bóng bẩy dễ thành "hoạt hình mobile chung chung" | Giữ luật vỏ trứng, chỉ vàng, mài lộ trên mọi nhân vật. Cổng duyệt: mỗi sprite mới phải có ít nhất 2 trong 3 chất liệu |
| Vỏ trứng thành nhiễu ở cỡ nhỏ | Luật mảng ≥ 6 đv. Ô mảnh vỏ trứng ≥ 1,2 đv |
| Cộng sáng làm lệch màu dành riêng (đã xảy ra, xem §3) | Chạy `kiem_mau_son_mai.py` trong CI trên ảnh chụp từ game |
| Ngư Tinh và Thuồng Luồng nhìn chính diện dễ giống mặt nạ hát bội hoặc Bali | Khi vào game thì cho đầu xoay theo hướng bơi, thân chuỗi đốt luôn hiện. Chủ dự án duyệt văn hóa ở M3 |
| Mũ lông bị đọc thành mũ thổ dân châu Mỹ | Đã chuyển sang chùm vút ngược như trên trống đồng, có đầu chim Lạc ở trán. Giữ luật này |
| Phòng ghép thủ tục kém đẹp hơn mockup chỉnh tay | Mỗi sơ đồ có danh sách đạo cụ "điểm nhấn" bắt buộc (một vật lớn, một nguồn sáng, một mép nước hoặc ghềnh) và bake rồi xem ảnh trước khi duyệt |
| Bake nền làm gói tải phình to | WebP q85. Có thể sinh nền ngay trên máy lần đầu chạy (dùng lõi Python chuyển sang shader), nhưng cách này tốn công nên để sau 1.0 |
| Đổi sang hi-res làm lệch tài liệu 05 §1 và 06 §1 (đang ghi pixel art nguyên bội) | Nếu chọn hướng này, cập nhật hai mục đó cùng `project.godot`. Logic, hitbox và dữ liệu không đổi |
