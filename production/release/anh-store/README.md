# Ảnh store 1.0 — Lạc Long Quân: Trừ Yêu

Story 008 (`production/epics/lac-long-quan-tru-yeu/story-008-phat-hanh.md`), checklist `../checklist-1.0.md` §5. Dựng 30/10/2026.
**Chưa tải lên store nào** — phiên chính tải qua Shipdeck. Thư mục có `.gdignore` (Godot không import).

Thứ tự ảnh theo docs/08 §4 (Ngư Tinh + Hóa Rồng; Mặt Trống Đồng; Hồ Tinh hóa người; chọn kỹ năng Ngũ hành; tranh Đầm Xác Cáo), thêm
Ngư Tinh sắt nung, Mộc Tinh bốn trống, trang Thư Tịch có nhãn nguồn. Mỗi bộ có bản `vi/` và `en/` cùng tên tệp, cùng khoảnh khắc.

## Tệp và ô store

| Tệp | Cỡ (px) | Kiểu | Ô store |
|---|---|---|---|
| `play/vi/*.png`, `play/en/*.png` (8 + 8) | 1080 × 2160 | PNG RGB, không alpha, ≤ 3 MB | Google Play › Ảnh chụp màn hình điện thoại (2–8 ảnh, tỉ lệ 1:2 — đúng mức tối đa; ≥ 1080 px nên đủ điều kiện đề xuất) |
| `ios/vi/*.png`, `ios/en/*.png` (8 + 8) | **1320 × 2868** | PNG RGB, không alpha, ≤ 4 MB | App Store Connect › iPhone 6,9" (bộ bắt buộc; App Store tự thu cho máy nhỏ hơn) |
| `feature_graphic_vi.png` | 1024 × 500 | PNG RGB 24-bit, không alpha, 0.76 MB | Google Play › Đồ họa nổi bật (tiếng Việt): "Lạc Long Quân: Trừ Yêu" |
| `feature_graphic_en.png` | 1024 × 500 | PNG RGB 24-bit, không alpha, 0.76 MB | Google Play › Feature graphic (en-US): triện "LẠC LONG QUÂN" + "Trừ Yêu" (một tên Việt mọi nơi, 30/10), dòng phụ tiếng Anh |
| `icon_play_512.png` | 512 × 512 | PNG 32-bit RGBA (alpha đặc 255), 0.43 MB | Google Play › Biểu tượng ứng dụng (thu Lanczos từ `assets/bieu_tuong_app/icon_1024.png`, cùng hình với icon trong app) |
| `*/*/bang_tiep_xuc.png` | ~1140 × 1200 | PNG | Bảng tiếp xúc để duyệt — **không tải lên** |
| `kich_ban/` | | | Cách dựng lại (dưới) — không tải lên |

### Ảnh điện thoại — Play (1080 × 2160) và iPhone 6,9" (1320 × 2868)

Play:

| Tệp | Ảnh cho thấy | vi | en |
|---|---|---|---|
| `01_hoa_rong.png` | Hóa Rồng trước Ngư Tinh (phòng 20 chương 1): rồng nước vừa hiện, băng HÓA RỒNG + triện TRỪ YÊU | 2.69 MB | 2.69 MB |
| `02_mat_trong_dong.png` | Mặt Trống Đồng: vòng 1 đầy, vòng 2 một nửa; chọn ô Rồng Lâu, nút Khắc (giá vỏ sò, không tiền thật) | 1.47 MB | 1.47 MB |
| `03_ho_tinh.png` | Hồ Tinh pha 2 "Hồ Tinh hóa người!": ba bóng người, Long Quân bắn | 2.57 MB | 2.56 MB |
| `04_chon_ky_nang_song_ky.png` | Chọn kỹ năng: thẻ Song Kỹ Mưa Bạc (bậc Thần), Rùa Vàng (Quý, » đủ cặp Dung Nham), Bắn Chéo; Đổi thẻ miễn phí | 2.05 MB | 2.05 MB |
| `05_tranh_dam_xac_cao.png` | Tranh truyện t4 Đầm Xác Cáo (nhãn Tương truyền), mở từ Thư Tịch | 1.06 MB | 1.06 MB |
| `06_ngu_tinh_sat_nung.png` | Ngư Tinh pha 3: hai lò bật, Long Quân cầm Khối Sắt Nung, Ngư Tinh há miệng trên bờ | 2.97 MB | 2.97 MB |
| `07_moc_tinh_trong_dong.png` | Mộc Tinh: ba trống đồng đã đánh, HUD "Trống 3/4", cần điều khiển một ngón | 2.87 MB | 2.87 MB |
| `08_thu_tich_ngu_tinh.png` | Thư Tịch, trang Ngư Tinh: tranh, nhãn nguồn "Tương truyền", lời theo Lĩnh Nam chích quái, Luyện trùm | 0.71 MB | 0.69 MB |

iPhone 6,9":

| Tệp | Ảnh cho thấy | vi | en |
|---|---|---|---|
| `01_hoa_rong.png` | Hóa Rồng trước Ngư Tinh (phòng 20 chương 1): rồng nước vừa hiện, băng HÓA RỒNG + triện TRỪ YÊU | 3.48 MB | 3.49 MB |
| `02_mat_trong_dong.png` | Mặt Trống Đồng: vòng 1 đầy, vòng 2 một nửa; chọn ô Rồng Lâu, nút Khắc (giá vỏ sò, không tiền thật) | 1.66 MB | 1.66 MB |
| `03_ho_tinh.png` | Hồ Tinh pha 2 "Hồ Tinh hóa người!": ba bóng người, Long Quân bắn | 3.43 MB | 3.42 MB |
| `04_chon_ky_nang_song_ky.png` | Chọn kỹ năng: thẻ Song Kỹ Mưa Bạc (bậc Thần), Rùa Vàng (Quý, » đủ cặp Dung Nham), Bắn Chéo; Đổi thẻ miễn phí | 2.61 MB | 2.60 MB |
| `05_tranh_dam_xac_cao.png` | Tranh truyện t4 Đầm Xác Cáo (nhãn Tương truyền), mở từ Thư Tịch | 1.21 MB | 1.21 MB |
| `06_ngu_tinh_sat_nung.png` | Ngư Tinh pha 3: hai lò bật, Long Quân cầm Khối Sắt Nung, Ngư Tinh há miệng trên bờ | 3.95 MB | 3.95 MB |
| `07_moc_tinh_trong_dong.png` | Mộc Tinh: ba trống đồng đã đánh, HUD "Trống 3/4", cần điều khiển một ngón | 3.81 MB | 3.81 MB |
| `08_thu_tich_ngu_tinh.png` | Thư Tịch, trang Ngư Tinh: tranh, nhãn nguồn "Tương truyền", lời theo Lĩnh Nam chích quái, Luyện trùm | 0.86 MB | 0.85 MB |

## Cách chụp

- **Máy thật Pixel 3** (`tools/pixel3.sh`, khóa `anh-store`), APK debug dựng từ HEAD `b9e19f1` (`export/android/anh_store.apk`). Ảnh do
  **game** chụp (lệnh `anh` của kịch bản chạm = khung hình Viewport): không có thanh trạng thái / thanh điều hướng Android, không chữ FPS.
  Bản debug khác bản phát hành chỉ ở nút quảng cáo / mua giả lập (`src/monetization/kiem_tien.gd`) và chữ "· debug" ở Cài đặt — không ảnh
  nào chụp các màn đó (không Hồi sinh, không Kết quả, không Cửa hàng, không Cài đặt; nút Đổi thẻ ở ảnh 04 là lượt **miễn phí**).
- **Play**: màn gốc 1080 × 2160 (vùng logic 270 × 540, Pixel 3 không tai thỏ).
- **iPhone 6,9"**: chụp thẳng ở `adb shell wm size 1320x2868` + `wm density 538` — game phóng lẻ s = 1320/270 = 4,889 → vùng logic
  270 × 587, ảnh game ra **đúng 1320 × 2868, không co giãn**. Đảo động giả lập bằng `--dem-an-toan=37` (59 pt × 3 = 177 px ÷ 4,889 ≈ 36,2 → 37
  px logic): dải tối trên cùng là vùng an toàn, HUD nằm dưới như trên iPhone thật. Sau mỗi bộ trả `wm size reset` + `wm density reset`
  (đã kiểm: Physical size 1080x2160, density 440).
- Trong lượt: `--moi --bat-tu` + bộ 12 kỹ năng như kịch bản duyệt (`duyet32_*`), mốc giờ trùm giống `trum_*.txt`; `--bat-tu` không hiện gì
  trên màn (máu 100/100 là máu thật lúc chụp). Màn meta: hồ sơ mẫu `kich_ban/ho_so_store.json` (thắng 3 chương, đủ 30 trang Thư Tịch, 8 tranh,
  Mặt Trống vòng 1 đầy + vòng 2 nửa, 3650 vỏ sò, 0 ngọc trai), đẩy lên `user://anh_store_ho_so.json`.

## Dựng lại

```bash
LLQ_APK=$PWD/export/android/anh_store.apk tools/pixel3.sh build          # APK riêng, không đè APK chung
tools/pixel3.sh giu anh-store 60 && LLQ_P3=anh-store LLQ_APK=$PWD/export/android/anh_store.apk tools/pixel3.sh cai
production/release/anh-store/kich_ban/chup_store.sh play vi <thô>/play/vi    # play|ios × vi|en; cảnh: hoa_rong ngu_tinh ho_tinh moc_tinh the meta
...                                                                            # (≈ 6 phút một bộ; ios tự đặt và tự trả wm size/density)
tools/pixel3.sh tha anh-store
python3 production/release/anh-store/kich_ban/dung_bo_anh.py <thô> --icon     # chọn khung, RGB, kiểm cỡ, bảng tiếp xúc, icon 512
python3 tools/sinh_hinh/kgd_feature_graphic.py                                 # feature graphic vi + en
```

Kịch bản: `kich_ban/store_*.txt` (đã chạy headless `--toc=4` mã 0 trước khi lên máy). Khung chọn trong `dung_bo_anh.py::BO`.
Seed 21 cho ảnh 04: bộ `kim_da_tia, thuy_song_cham, hoa_hoa_khi` → thẻ `sk_kim_thuy, tho_rua_vang, kim_ban_cheo` (tìm headless, `kiem the_hien`).

## Ghi chú

- Feature graphic: bố cục theo boot splash (triện son, "Trừ Yêu" (cả vi và en), dải chấm, dải vòng tròn tiếp tuyến Đông Sơn) + tranh t2
  "Ba khúc" (Long Quân ném sắt nung vào miệng Ngư Tinh); chữ cách mép ≥ 44 px (Play có thể phủ nút / cắt mép). Bản en ghi triện "LAC LONG
  QUAN" không dấu cho khớp tên store en.
- `production/release/bieu-tuong/a_mat_long_quan/icon_512.png` (phương án A) là cùng hình; `icon_play_512.png` ở đây thu thẳng từ icon đang
  nằm trong app để chắc chắn khớp.
- Ảnh trên Pixel 3 là cùng bản dựng hình (Godot Mobile renderer) như iPhone; chữ, bố cục, vùng an toàn theo đúng khung 270 × 587 của iPhone.

## ios61/ — iPhone 6,1" (bắt buộc trên App Store Connect từ 2026)

`ios61/{vi,en}/0*.png` — 1206 × 2622 RGB, thu nhỏ Lanczos đúng tỉ lệ từ `ios/` (1320 × 2868 → 1206 × 2622, cùng tỉ lệ 0,460).
Tải lên 30/10/2026 qua Shipdeck: APP_IPHONE_61 (ios61/) + APP_IPHONE_67 (ios/), vi + en-US; Play: 8 ảnh điện thoại, feature graphic,
icon 512 — vi + en-US.
