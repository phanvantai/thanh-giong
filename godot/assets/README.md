# Hình — `godot/assets/` (trừ `am/`)

**SINH RA bằng code — không sửa tay** (07 §13.4). Nguồn: `tools/sinh_hinh/`, `tools/sinh_phong_so.py` (06). Chủ: luồng D.

```bash
python3 tools/sinh_hinh/tat_ca.py          # (từ games/lac-long-quan/) sinh lại mọi hình + tờ tổng hợp + kiểm màu
python3 tools/kiem_mau.py                  # chỉ kiểm màu đạn dành riêng (CIEDE2000 ≥ 20, 06 §2); --json cho test
```
Tất định (seed cố định): chạy lại ra đúng file cũ. Tờ tổng hợp để soát mắt: `tools/out/tong_hop.png` (chung) và
`tools/out/tong_hop_<nhóm>.png`, phòng mẫu `tools/out/xem_phong_c1.png`, cảnh trận trùm phụ dựng thử `tools/out/xem_phong_c1_phu.png` (cỡ thật / ×2 / thu 50%, `xem_tran.py`), so sánh tranh `tools/out/so_sanh_t2.png` (thư mục `out/` không commit).
Test Godot: `tests/test_hinh.gd` (nạp đủ, đúng kích thước, `bang_mau.png` đúng 32 màu theo thứ tự, chỉ số khung/ô trong `khung_hinh.json` nằm trong tờ, vùng bóng nằm trong ảnh, phông đủ dấu, gọi `kiem_mau.py`;
M1: đủ 6 quái chương 1 đúng cỡ 06 §3.3, mảnh chuỗi Thuồng Luồng/rồng 16 hướng không chạm mép khung, 40 ô biểu tượng có đủ 15 Kim/Thủy/Hỏa, thẻ kỹ năng, shader nạp được).
Shader (`godot/shaders/`, luồng D): `tinh_anh.gdshader`, `chop_trang.gdshader` — cách gắn ghi ở đầu mỗi file.

**Số liệu khung cho view** (kích thước khung, chỉ số hoạt cảnh, điểm neo, tâm hitbox, luật chọn tile) nằm ở
**`khung_hinh.json`** — đọc file này, đừng viết cứng. Lọc texture: Nearest (project setting `default_texture_filter=0`).

## Danh sách file (mốc M0b)

| File | Ảnh (px) | Khung | Nội dung, cách dùng |
|---|---|---|---|
| `bang_mau.png` | 32 × 1 | — | 32 màu bảng chủ theo thứ tự 06 §2 (`tools/sinh_hinh/bang_mau.py`) |
| `nhan_vat/long_quan.png` | 240 × 72 | 24 × 24, lưới 10 cột × 3 hàng | Hàng 0 = hướng xuống, hàng 1 = hướng lên: khung 0–1 đứng, 2–5 chạy, 6–8 ném (gồng/buông/theo đà), 9 trúng. Hàng 2: 0–3 chết (quỳ, ngã, tan bọt, còn bọt). **Nhún**: khung chạy không vẽ sẵn nhún — view nhún 1 px bằng code theo nhịp chạy (06 §1); khung đứng thứ hai (chỉ số 1 và 11) đã vẽ sẵn thở (thân hạ 1 px), không nhún thêm (`nhun` trong json). Trái/phải = lật ngang. `tam_hitbox` (12, 14) bán kính 4 (mặt dây đồng giữa ngực), `chan` (12, 22) đặt bóng; `neo_tay[i]` bàn tay phải cho vũ khí. 8 màu |
| `quai/c1_tom_binh.png` | 48 × 16 | 16 × 16 × 3 | 0–1 đi, 2 ra đòn = ngắm (đầu cúi, càng giơ cao trên đỉnh đầu, kìm mở). Vẽ nhìn PHẢI, lật khi đi trái. `neo_ban` (14, 1) = mũi kìm ở khung 2, nơi sinh đạn (lật: x = 15 − 14); `mau_hat` cho nổ hạt khi chết |
| `dan/dan_dich_a.png` | 20 × 30 | ô 10 × 10, 2 cột × 3 hàng | Đạn thường (lõi hồng tươi `#FF3C8E`). Hàng = cỡ 6 / 8 / 10 px (hình giữa ô, tâm (5, 5)); cột = 2 khung nhấp. Lớp: viền sáng hồng ngà + viền tối + lõi; cỡ 6 lõi 4 × 4, viền tối chỉ cung dưới-phải; cỡ 8 viền tối nửa dưới-phải (thu 50% vẫn ra màu lõi — `dan.py` tự kiểm ΔE) |
| `dan/dan_dich_b.png` | 20 × 30 | như trên | Đạn loại B (lõi xanh chanh `#B8FF2E`) |
| `dan/lao.png` | 192 × 12 | 12 × 12 × 16 | Lao đồng xoay sẵn: khung i = hướng i × 22,5° (0 sang phải, tăng theo chiều kim đồng hồ màn hình) |
| `tiles/c1_tiles.png` | 128 × 96 | ô 16, 8 cột × 6 hàng | 0–3 sàn cát (biến thể = `chon_san_bang[bam_o(x,y) % 8]`), 4–7 nước `~` (6 khung/s), 8–23 tường `#` = 8 + mặt nạ (1 Bắc, 2 Đông, 4 Nam, 8 Tây; bit bật khi láng giềng là tường; ngoài lưới và `D` tính là tường), 24–27 góc trong ĐB/ĐN/TN/TB (lớp phủ), 28–29 gai `^` nhím biển, 30–33 viền trang trí ngoài phòng chương 1 = sóng nước (vảy sóng màu biển, mép răng cưa đồng; ngang, dọc, góc, nền; lặp 16 px), 34–37 mép nước B/Đ/N/T (lớp phủ), **38–41 sàn Miếu** (sân gạch thẻ lát so le; M1): phòng `loai = "mieu"` vẽ mọi ô sàn bằng `san_mieu[chon_san_mieu_bang[bam_o(x,y) % 8]]`. Mọi ô nền đặc — mỗi ô lưới vẽ một ô (+ lớp phủ) |
| `tiles/cua_dong.png` | 192 × 24 | 48 × 24 × 4 | Cửa đồng đóng → mở (khung 0 đóng, 3 mở hẳn). Đáy khung trùng đáy hàng tường 0 ở 3 ô `D`; dầm nhô 8 px lên trên |
| `fx/bong.png` | 122 × 16 | 4 cỡ | Elip đen alpha 35%: 10×4 ở x 0, 16×6 ở x 10, 32×10 ở x 26, 64×16 ở x 58 (y 0). `vung` trong json |
| `ui/num_can.png` | 10 × 10 | 1 | Núm cần (vẽ alpha 0,45). Vòng gốc R vẽ bằng `draw_arc` |
| `ui/khung_9.png` | 72 × 24 | 24 × 24 × 3 | 9-slice lề 8 mọi phía: đồng / xanh ngọc / vàng. `NinePatchRect` `axis_stretch = TILE` (hoa văn chu kỳ 8 px) |
| `tranh/t2_ba_khuc.png` | 256 × 192 | 1 | Mẫu tranh duyệt M0b, lối **khắc gỗ** (`LOI_TRANH` trong `tranh.py`). Phương án bóng đen: `tools/out/t2_ba_khuc_bong_den.png` |
| `phong/so.png` + `so.fnt` | 128 × 32 | BMFont | Phông số pixel 5 × 7 viền 1 px: `0–9 + - / % × .` và `N é ! Đ ộ n` (cho "Né!", "Độn!"). Chữ trắng ngà — tô màu bằng `modulate` |
| `phong/BeVietnamPro-Regular.ttf`, `-Bold.ttf`, `OFL.txt` | — | — | Be Vietnam Pro (SIL OFL 1.1, tải từ Google Fonts). Import: hinting Light, subpixel positioning **một nửa px** (`=2`; tắt thì 8 px hở chữ, đã đề nghị sửa 05 §8) |
| `khung_hinh.json` | — | — | Số liệu khung của mọi tờ trên |

## Danh sách file thêm ở mốc M1

| File | Ảnh (px) | Khung | Nội dung, cách dùng |
|---|---|---|---|
| `quai/c1_cua_da.png` | 60 × 16 | 20 × 16 × 3 | Cua Đá: mai đá xám bẹt + càng đỏ. 0–1 đi, 2 giơ càng (mai hếch lộ thịt = mất giáp, kìm há). `neo_ban_ds` = 2 mũi kìm (2 viên ra hai bên) |
| `quai/c1_sua_lua.png` | 48 × 16 | 16 × 16 × 3 | Sứa Lửa: chuông cam lửa + tua. 0–1 trôi, 2 sáng lên (0,6 s trước khi nổ 8 viên từ `neo_ban`). `bay = true` |
| `quai/c1_ca_kiem.png` | 72 × 12 | 24 × 12 × 3 | Cá Kiếm: lưng xanh biển bụng bọt, kiếm bạc. 0–1 bơi, 2 húc (thân duỗi, vây cụp, vệt bọt) |
| `quai/c1_oc_muon_hon.png` | 48 × 16 | 16 × 16 × 3 | Ốc Mượn Hồn: vỏ ốc tháp đồng nhọn đỉnh + thân tím. 0–1 bò, 2 vươn càng. Chết: hạt đồng + 2 Ốc Con (`chet_tach`) |
| `quai/c1_oc_con.png` | 20 × 10 | 10 × 10 × 2 | Ốc Con: ốc mượn hồn mất vỏ (tím, đuôi san hô). 2 khung đi, 8 fps |
| `trum/thuong_luong.png` | 384 × 80 | 4 hàng × 16 hướng | Thuồng Luồng (03 §3.2): `manh` = `dau_ngam`/`dau_ha` 24 × 24, `dot` 16 × 16 (7 đốt dùng chung), `duoi` 16 × 16. Cột i = hướng i × 22,5° (0 sang phải, chiều kim đồng hồ). Lưng xanh chàm sẫm, mép bụng vàng cát lộ hai bên (tách khỏi nước), vây đỏ son. 12 màu. Gợi ý khoảng đốt `khoang_dot_goi_y`, bán kính `ban_kinh_goi_y` |
| `nhan_vat/rong_nuoc.png` | 256 × 56 | 4 hàng × 16 hướng | Rồng nước Hóa Rồng (02 §3): `dau_ngam`/`dau_gam` 16 × 16, `than` 12 × 12 (2 đốt), `duoi` 12 × 12. Thân sáng (bọt/trắng ngà) + bờm vây xanh ngọc + sừng đồng — khối sáng, tách Thuồng Luồng (khối tối) cùng hồ. 8 màu |
| `nhan_vat/vu_khi_tay.png` | 32 × 16 | 16 × 16, hàng = vũ khí, cột = cầm/ném | M1: hàng 0 = Lao Đồng. Ghép: `neo_cam[cột]` trùng `neo_tay[khung]` của Long Quân; khung ném 1–2 ẩn (lao đã bay = `dan/lao.png`) |
| `vat_pham/vo_so.png` | 16 × 8 | 8 × 8 × 2 | Vỏ sò = ốc tiền rơi trên sàn (04 §2); khung 1 lấp lánh |
| `vat_the/mieu.png` | 64 × 32 | 32 × 32 × 2 | Bàn thờ đá phủ đúng khối 2 × 2 ô `M`; bát hương đồng, 3 nén nhang (đầu nhấp 2 fps). Khói = hạt từ `neo_khoi`. ≤ 8 màu/khung |
| `vat_the/den_da.png` | 32 × 24 | 16 × 24 × 2 | Cột đá đặt bát dầu đồng, thay hình ô `#` đứng riêng trong phòng Miếu (đáy trùng đáy ô, nhô 8 px). Lửa lay 4 fps, `neo_lua`. ≤ 8 màu/khung |
| `fx/trung.png` | 48 × 12 | 12 × 12 × 4 | Tia đồng khi đạn ta trúng (30 fps) |
| `fx/chet.png` | 120 × 24 | 24 × 24 × 5 | Vòng khói tan khi quái thường chết (kèm hạt `mau_hat_hex`) |
| `fx/no.png` | 288 × 48 | 48 × 48 × 6 | Nổ lửa: Lửa Lan (bán kính 24 = cỡ thật), Tinh Anh chết, trùm phụ chết (×2) |
| `fx/vet_nuoc.png` | 32 × 8 | 8 × 8 × 4 | Vệt bọt thả sau đuôi chuỗi bơi (rồng, Thuồng Luồng) |
| `fx/song_nuoc.png` | 128 × 32 | 32 × 32 × 4 | Vòng sóng loang: Thuồng Luồng lặn/trồi, Hóa Rồng bắt đầu/kết thúc |
| `fx/bong_lan.png` | 64 × 16 | 32 × 16 × 2 | Bóng đen dưới nước của Thuồng Luồng khi lặn (đòn B báo trước 1,0 s), alpha sẵn |
| `fx/long_khi.png` | 128 × 32 | 32 × 32 × 4 | Vòng nước xoáy quanh Long Quân khi Long Khí đầy (gợi ý chạm đúp) |
| `fx/nhat.png` | 48 × 12 | 12 × 12 × 4 | Lấp lánh khi nhặt vỏ sò |
| `fx/bao_truoc.png` | 96 × 16 | 16 × 16 × 6 | Bổ trợ Telegraph vẽ bằng code: `cham_than` [0,1] trên đầu quái sắp ra đòn > 15 · `mui_huc` [2,3] đầu vạch húc (vẽ chĩa phải, xoay) · `vong_hien` [4,5] chỗ quái sắp hiện |
| `fx/the_hoi_mau.png` | 32 × 32 | 1 | Thẻ "Hồi máu" ở Miếu (cùng kiểu biểu tượng kỹ năng, nền giấy điệp) |
| `ui/bieu_tuong_ky_nang.png` | 256 × 160 | 32 × 32, 8 × 5 = 40 ô | Thứ tự CỐ ĐỊNH `chi_so` (30 kỹ năng 02 §7.2 → 5 Song Kỹ → 5 Thần khí). M1 vẽ 15 Kim/Thủy/Hỏa + `tk_trong_dong`, `tk_vay_rong` (`da_ve`); ô khác trong suốt. Nền tròn màu hành, viền theo bậc (đồng/xanh ngọc/vàng) — 06 §4.6; Thủy bậc Quý nền hạ một bậc tối + vòng tối 1 px để viền Quý không hoà nền; Thần khí đặt hình thẳng lên nền vàng hoa hòe |
| `ui/bieu_tuong_hanh.png` | 60 × 12 | 12 × 12 × 5 | Kim (vòng bạc), Thủy (sóng), Mộc (lá), Hỏa (lửa), Thổ (núi) — góc thẻ |
| `ui/the_ky_nang.png` | 220 × 216 | 220 × 72 × 3 (dọc) | Thẻ kỹ năng đúng cỡ 05 §4.5: hàng 0 Thường (đồng), 1 Quý (xanh ngọc), 2 Thần (sơn son thếp vàng, sao + chim Lạc ở lề phải). `o_bieu_tuong`, `o_hanh`, `vung_chu` trong json; trong `vung_chu` chỉ có màu lòng thẻ (test) |
| `ui/bang_tieu_de.png` | 96 × 24 | 1 | Dải tiêu đề "Chọn kỹ năng" (9-slice lề 16/8, giãn ngang) |
| `ui/tien.png` | 24 × 12 | 12 × 12 × 2 | Vỏ sò (ốc tiền), ngọc trai — HUD |
| `ui/hud.png` | 32 × 16 | 16 × 16 × 2 | Rồng nhỏ (cạnh "×2" khi Long Khí đầy), biểu tượng chương 1 |
| `ui/nut_nho.png` | 80 × 16 | 16 × 16 × 5 | Bánh răng, ≡ (tạm dừng), quay lại, đóng, chấm đỏ "mới" |
| `../shaders/tinh_anh.gdshader` | — | — | Viền 1 px vàng hoa hòe #E0A93A nhấp 2 Hz (không tắt hẳn) + hào quang 1–2 px; instance uniform `khung_px` (cỡ một khung), `chop` (chớp trắng), `pha`. Quad tự nới 2 px mỗi phía (quái chạm mép khung vẫn đủ hào quang); gốc Sprite2D phải nằm trong khung (centered, hoặc offset = −tam) |
| `../shaders/chop_trang.gdshader` | — | — | Chớp trắng 90% giữ alpha + modulate (thay `FLASH_SHADER` tạm của view) |

Mọi quái trong `khung_hinh.json` có thêm `mau_hat_hex` (hex của `mau_hat`) — view khỏi chép bảng màu.

## Màu

- Mọi sprite dùng màu ở `tools/sinh_hinh/bang_mau.py`: 32 màu bảng chủ + 5 màu phụ (bậc sáng/tối): `da_toi`, `cat_toi`, `cat_sang`, `da_tang`, `tom_sang`.
- Màu đạn địch (`#FF3C8E`, `#B8FF2E`, viền `#FFE3F0`) chỉ có trong `dan_dich_*.png`; `kiem_mau.py` báo lỗi nếu xuất hiện ở chỗ khác.
- `kiem_mau.py` mô phỏng shader Ác Mộng bằng: `c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), 0.3) * #6E7FB0` —
  `ac_mong.gdshader` phải dùng đúng công thức này để số kiểm khớp.
- Kết quả `python3 tools/kiem_mau.py` hiện tại (có quét asset — thư mục quét luật 1 = mọi thư mục con trừ `ui tranh store thu_tich am phong fx`):
  lõi A gần nhất san hô 22,7 (sau Ác Mộng ≥ **32,8** — pixel tôm sáng `#EBA488`, ở Tôm Binh và càng Cua Đá); lõi B gần nhất đồng bóng 22,7 (sau Ác Mộng ≥ 48,1);
  viền gần nhất là pixel tile xám sáng `#A9A39A` (gờ sáng tường đá) **23,0**, sau đó sương 23,7 (sau Ác Mộng ≥ 36,0). Mọi mục ≥ 20 — đạt.
- Bảng 06 §2 tính **chỉ trên 32 màu bảng chủ** (không có pixel asset): `python3 tools/kiem_mau.py --chi-bang` ra đúng số tài liệu
  (lõi A sau Ác Mộng ≥ 33,1, viền sương 23,7). Chênh với lần quét asset là do 5 màu phụ và pixel tile — vẫn trên ngưỡng.
