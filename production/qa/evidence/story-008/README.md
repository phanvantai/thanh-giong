# Story 008 — dẫn chứng phát hành (30/10/2026, Pixel 3 89NX0C3U2, Android 12)

## pixel3-release/ — bản RELEASE 1.0 (Stub tắt), gói `studio.boolery.laclongquan` 1.0.0 (1)

APK `tools/build_phat_hanh.sh thu` (preset "Android Release", ký khóa debug — KHÔNG nộp store), cài đè bản debug; hồ sơ mẫu
`tests/ho_so/cua_hang.json` (sau lượt 3, có ô Cửa hàng); điều khiển bằng `adb shell input tap`.

| Ảnh | Thấy |
|---|---|
| `01_lang.png` | Làng: ô Cửa hàng vẫn có |
| `02_cua_hang_sap_co.png` | Cửa hàng: "Sắp có", "Bản này không có quảng cáo và không bán gì.", liên kết Chính sách quyền riêng tư; không nút mua, không Khôi phục, không dải "Bản thử" (ảnh chụp trước khi nới khung dòng ghi chú — sau đó dòng không còn ngắt "gì.") |
| `03_lien_ket_chinh_sach.png` | Chạm liên kết → Chrome mở `https://laclongquan.taiphanvan.dev/privacy.html` (logcat `act=VIEW dat=https://laclongquan.taiphanvan.dev/...`). Trang báo `ERR_CERT_DATE_INVALID`: tên miền lúc đó còn trỏ về trang đỗ Porkbun — trang chưa đăng (việc của chủ dự án / agent trang web) |
| `04_cai_dat_cuoi.png` | Cài đặt: không nhóm Mua hàng, không "Lựa chọn quảng cáo"; Quyền riêng tư = dòng "Không có quảng cáo. Game không thu thập dữ liệu." + Chính sách; Giới thiệu: "Phiên bản 1.0.0" (không "· debug"), Hỗ trợ |
| `05_ruong_mo_mien_phi.png` | Rương ngày: nút "Mở" (miễn phí), không "Mở (xem quảng cáo)" |

Hồi sinh / +50% vỏ sò / đổi thẻ trả phí ở bản release: `tests/test_phat_hanh.gd` (ép thẻ tính năng release; mỗi kiểm có đối chứng debug).

## pixel3-debug/ — bản DEBUG gói mới, kịch bản chạm `--toc=4`

`tools/pixel3.sh build` + `cai` (gói `studio.boolery.laclongquan`), rồi `chay` / `doi` / `lay_anh`:

- `co_ban/` — 19 dòng `kiem` đúng `tests/kich_ban/README.md` (dòng 61 `88,392` như README).
- `cua_hang_stub/` — Stub còn nguyên ở debug: hồi sinh bằng quảng cáo giả lập (`hom_nay:1`), +50% vỏ sò (`vo_so=60`), mua 120 Ngọc / Ấn Thủy Phủ,
  Khôi phục 1 giao dịch — mọi `kiem` khớp chú thích kịch bản.
- `hoi_sinh_cham_dup/` — chạm đúp lúc chết không bấm Thôi; hai chạm Thôi → Kết quả; mọi `kiem` khớp.
