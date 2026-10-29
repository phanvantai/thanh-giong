# Biểu tượng app — 3 phương án (29/10/2026)

Sinh bằng `python3 tools/sinh_hinh/kgd_bieu_tuong_app.py`. Chủ dự án giữ cả ba; **đang dùng A** (tạm thời).

- `a_mat_long_quan/` — Mặt Long Quân (đang dùng: chép sang `assets/bieu_tuong_app/`, nối trong `export_presets.cfg` › `launcher_icons/*` và `project.godot` › `config/icon`)
- `b_rong_trong_dong/` — Rồng cuộn Trống Đồng
- `c_trien_son/` — Triện Son
- `so_sanh.png`, `so_sanh_48_x4.png` — bảng so sánh 180 / 96 / 48 px, màn sáng / tối

Mỗi thư mục: `icon_1024.png` (App Store, RGB, không bo góc), `icon_512.png` (Google Play, RGBA đặc), `icon_192.png`, `android_fg.png` + `android_bg.png` (adaptive 432), `xem_thich_ung.png` (kiểm vùng an toàn).
Đổi sang B hoặc C: chép 4 tệp `icon_192`, `icon_1024`, `android_fg`, `android_bg` của phương án đó vào `assets/bieu_tuong_app/`. Chưa có lớp monochrome (Android 13 themed icon).
