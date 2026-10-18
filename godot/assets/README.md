# Hình — `godot/assets/` (trừ `am/`)

**SINH RA bằng code — không sửa tay** (07 §13.4). Nguồn: `tools/sinh_hinh/`, `tools/sinh_phong_so.py` (06). Chủ: luồng D.

```bash
python3 tools/sinh_hinh/tat_ca.py          # (từ games/lac-long-quan/) sinh lại mọi hình + tờ tổng hợp + kiểm màu
python3 tools/kiem_mau.py                  # chỉ kiểm màu đạn dành riêng (CIEDE2000 ≥ 20, 06 §2); --json cho test
```
Tất định (seed cố định): chạy lại ra đúng file cũ. Tờ tổng hợp để soát mắt: `tools/out/tong_hop.png` (chung) và
`tools/out/tong_hop_<nhóm>.png`, phòng mẫu `tools/out/xem_phong_c1.png`, so sánh tranh `tools/out/so_sanh_t2.png` (thư mục `out/` không commit).
Test Godot: `tests/test_hinh.gd` (nạp đủ, đúng kích thước, `bang_mau.png` đúng 32 màu theo thứ tự, chỉ số khung/ô trong `khung_hinh.json` nằm trong tờ, vùng bóng nằm trong ảnh, phông đủ dấu, gọi `kiem_mau.py`).

**Số liệu khung cho view** (kích thước khung, chỉ số hoạt cảnh, điểm neo, tâm hitbox, luật chọn tile) nằm ở
**`khung_hinh.json`** — đọc file này, đừng viết cứng. Lọc texture: Nearest (project setting `default_texture_filter=0`).

## Danh sách file (mốc M0b)

| File | Ảnh (px) | Khung | Nội dung, cách dùng |
|---|---|---|---|
| `bang_mau.png` | 32 × 1 | — | 32 màu bảng chủ theo thứ tự 06 §2 (`tools/sinh_hinh/bang_mau.py`) |
| `nhan_vat/long_quan.png` | 240 × 72 | 24 × 24, lưới 10 cột × 3 hàng | Hàng 0 = hướng xuống, hàng 1 = hướng lên: khung 0–1 đứng, 2–5 chạy, 6–8 ném (gồng/buông/theo đà), 9 trúng. Hàng 2: 0–3 chết (quỳ, ngã, tan bọt, còn bọt). **Nhún**: khung chạy không vẽ sẵn nhún — view nhún 1 px bằng code theo nhịp chạy (06 §1); khung đứng thứ hai (chỉ số 1 và 11) đã vẽ sẵn thở (thân hạ 1 px), không nhún thêm (`nhun` trong json). Trái/phải = lật ngang. `tam_hitbox` (12, 14) bán kính 4 (mặt dây đồng giữa ngực), `chan` (12, 22) đặt bóng; `neo_tay[i]` bàn tay phải cho vũ khí. 8 màu |
| `quai/c1_tom_binh.png` | 48 × 16 | 16 × 16 × 3 | 0–1 đi, 2 ra đòn = ngắm (đầu cúi, càng giơ cao trên đỉnh đầu, kìm mở). Vẽ nhìn PHẢI, lật khi đi trái. `neo_ban` (14, 1) = mũi kìm ở khung 2, nơi sinh đạn (lật: x = 15 − 14); `mau_hat` cho nổ hạt khi chết |
| `dan/dan_dich_a.png` | 20 × 30 | ô 10 × 10, 2 cột × 3 hàng | Đạn thường (lõi hồng tươi `#FF3C8E`). Hàng = cỡ 6 / 8 / 10 px (hình giữa ô, tâm (5, 5)); cột = 2 khung nhấp. Lớp: viền sáng hồng ngà + viền tối + lõi |
| `dan/dan_dich_b.png` | 20 × 30 | như trên | Đạn loại B (lõi xanh chanh `#B8FF2E`) |
| `dan/lao.png` | 192 × 12 | 12 × 12 × 16 | Lao đồng xoay sẵn: khung i = hướng i × 22,5° (0 sang phải, tăng theo chiều kim đồng hồ màn hình) |
| `tiles/c1_tiles.png` | 128 × 80 | ô 16, 8 cột × 5 hàng | 0–3 sàn cát (biến thể = `chon_san_bang[bam_o(x,y) % 8]`), 4–7 nước `~` (6 khung/s), 8–23 tường `#` = 8 + mặt nạ (1 Bắc, 2 Đông, 4 Nam, 8 Tây; bit bật khi láng giềng là tường; ngoài lưới và `D` tính là tường), 24–27 góc trong ĐB/ĐN/TN/TB (lớp phủ), 28–29 gai `^` nhím biển, 30–33 viền trang trí ngoài phòng chương 1 = sóng nước (vảy sóng màu biển, mép răng cưa đồng; ngang, dọc, góc, nền; lặp 16 px), 34–37 mép nước B/Đ/N/T (lớp phủ). Mọi ô nền đặc — mỗi ô lưới vẽ một ô (+ lớp phủ) |
| `tiles/cua_dong.png` | 192 × 24 | 48 × 24 × 4 | Cửa đồng đóng → mở (khung 0 đóng, 3 mở hẳn). Đáy khung trùng đáy hàng tường 0 ở 3 ô `D`; dầm nhô 8 px lên trên |
| `fx/bong.png` | 122 × 16 | 4 cỡ | Elip đen alpha 35%: 10×4 ở x 0, 16×6 ở x 10, 32×10 ở x 26, 64×16 ở x 58 (y 0). `vung` trong json |
| `ui/num_can.png` | 10 × 10 | 1 | Núm cần (vẽ alpha 0,45). Vòng gốc R vẽ bằng `draw_arc` |
| `ui/khung_9.png` | 72 × 24 | 24 × 24 × 3 | 9-slice lề 8 mọi phía: đồng / xanh ngọc / vàng. `NinePatchRect` `axis_stretch = TILE` (hoa văn chu kỳ 8 px) |
| `tranh/t2_ba_khuc.png` | 256 × 192 | 1 | Mẫu tranh duyệt M0b, lối **khắc gỗ** (`LOI_TRANH` trong `tranh.py`). Phương án bóng đen: `tools/out/t2_ba_khuc_bong_den.png` |
| `phong/so.png` + `so.fnt` | 128 × 32 | BMFont | Phông số pixel 5 × 7 viền 1 px: `0–9 + - / % × .` và `N é ! Đ ộ n` (cho "Né!", "Độn!"). Chữ trắng ngà — tô màu bằng `modulate` |
| `phong/BeVietnamPro-Regular.ttf`, `-Bold.ttf`, `OFL.txt` | — | — | Be Vietnam Pro (SIL OFL 1.1, tải từ Google Fonts). Import: hinting Light, subpixel tắt (05 §8) |
| `khung_hinh.json` | — | — | Số liệu khung của mọi tờ trên |

## Màu

- Mọi sprite dùng màu ở `tools/sinh_hinh/bang_mau.py`: 32 màu bảng chủ + 5 màu phụ (bậc sáng/tối): `da_toi`, `cat_toi`, `cat_sang`, `da_tang`, `tom_sang`.
- Màu đạn địch (`#FF3C8E`, `#B8FF2E`, viền `#FFE3F0`) chỉ có trong `dan_dich_*.png`; `kiem_mau.py` báo lỗi nếu xuất hiện ở chỗ khác.
- `kiem_mau.py` mô phỏng shader Ác Mộng bằng: `c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), 0.3) * #6E7FB0` —
  `ac_mong.gdshader` phải dùng đúng công thức này để số kiểm khớp.
- Kết quả `python3 tools/kiem_mau.py` hiện tại (có quét asset — thư mục quét luật 1 = mọi thư mục con trừ `ui tranh store thu_tich am phong fx`):
  lõi A gần nhất san hô 22,7 (sau Ác Mộng ≥ **32,8** — pixel tôm sáng `#EBA488` của Tôm Binh); lõi B gần nhất đồng bóng 22,7 (sau Ác Mộng ≥ 48,1);
  viền gần nhất là pixel tile xám sáng `#A9A39A` (gờ sáng tường đá) **23,0**, sau đó sương 23,7 (sau Ác Mộng ≥ 36,0). Mọi mục ≥ 20 — đạt.
- Bảng 06 §2 tính **chỉ trên 32 màu bảng chủ** (không có pixel asset): `python3 tools/kiem_mau.py --chi-bang` ra đúng số tài liệu
  (lõi A sau Ác Mộng ≥ 33,1, viền sương 23,7). Chênh với lần quét asset là do 5 màu phụ và pixel tile — vẫn trên ngưỡng.
