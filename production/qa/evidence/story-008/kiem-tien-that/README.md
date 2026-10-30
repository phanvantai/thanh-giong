# Bằng chứng Pixel 3 — kiếm tiền thật 1.0.1 (story 008)

30/10/2026 08:55–09:08, Pixel 3 (Android 12), APK THỬ `export/android/KHONG_NOP_STORE_kiem_tien_thu.apk` (preset "Android KiemTienThu":
Gradle **release**, AdMob Poing 5.1.0 + GMA Next-Gen SDK 1.4.0, Play Billing 3.3.0 / Billing 9.1.0, **mã THỬ của Google**
`ca-app-pub-3940256099942544~3347511713` / rewarded `…/5224354917`, ký khóa debug, tên app "LLQ THỬ — KHÔNG NỘP STORE"). Build:
`tools/build_phat_hanh.sh thu_qc`. Giữ máy `kiem-tien` (khóa của worktree + khóa chung ở checkout chính), đã trả.

Lượt 1 — kịch bản `tests/kich_ban/quang_cao_that.txt` (`--seed=5 --lang --phong=10 --ho-so=res://tests/ho_so/cua_hang.json`, đẩy file
lên `/sdcard/Android/data/studio.boolery.laclongquan/files/`), lượt 2–3 chạm tay bằng `adb shell input tap`.

| Ảnh | Thấy gì |
|---|---|
| `01_hoi_sinh_nut_quang_cao_that_da_tai.png` | Bảng Hồi sinh? có "Xem quảng cáo · hồi 50%" — nút chỉ hiện vì AdMob đã qua UMP và **tải xong** một quảng cáo (`kiem kiem_tien` = `ads=admob store=play_billing \| admob san_sang tai=co loi=0`) |
| `02_quang_cao_thu_google.png` | Quảng cáo thưởng THỬ thật của Google ("Test Ad", "Reward in 5 seconds") toàn màn, sau khi bấm nút |
| `03_quang_cao_thu_da_nhan_thuong.png` | Hết đếm ngược: "Reward granted ✕" |
| `04_sau_hoi_sinh_50_mau_bo_luot.png` | Đóng quảng cáo → hồi sinh 50/100 máu (HUD), kịch bản đi tiếp (Bỏ lượt). Log: `mau = 50/100`, `hoi_sinh = tra_phi:co`, `quang_cao = hom_nay:1`, tải sẵn quảng cáo kế |
| `05_cua_hang_play_billing_app_chua_len_play.png` | Cửa hàng với Play Billing THẬT: không dải "Bản thử"; giá "…" và nút khóa vì Play **không trả sản phẩm nào** cho app chưa có trên Play Console (`play_billing_logcat.txt`: kết nối OK, `query_purchases` mã 0, `query_product_details` mã 0, 0 sản phẩm) |
| `05b_cua_hang_khoi_phuc_giao_dich.png` | Khôi phục giao dịch → "Đã khôi phục 0 giao dịch" |
| `06_cai_dat_khoi_phuc_lua_chon_quang_cao.png` | Cài đặt bản 1.0.1 release: nhóm Mua hàng (Khôi phục giao dịch) và "Lựa chọn quảng cáo" có mặt; "Phiên bản 1.0.1" (không "· debug") |
| `07_ump_form_eea.png` | Lượt 2 với `--ump-eea --ump-thiet-bi=E38E333320FF3CB10EECC82ECFCEE4D3` (mã băm UMP in ra logcat): form đồng ý GDPR của Google hiện **trước** mọi yêu cầu quảng cáo. Bấm "Do not consent" → `consentStatus: 3` (OBTAINED) → rồi mới `loading rewarded ad` |
| `08_lua_chon_quang_cao_form_ump.png` | Cài đặt › Lựa chọn quảng cáo → form tùy chọn quyền riêng tư của UMP (EEA) |

Trình tự logcat lượt 1 (tag `poing-godot-admob`, `godot`; trích):

```
08:56:05 godot  KIỂM dòng 18: kiem_tien = ads=admob store=play_billing | admob san_sang tai=chua loi=0
08:57:23 godot  KIỂM dòng 27: kiem_tien = ads=admob store=play_billing | admob san_sang tai=co loi=0
08:57:29 ActivityTaskManager START …/com.google.android.libraries.ads.mobile.sdk.common.AdActivity
08:57:29 poing-godot-admob: Ad showed fullscreen content.
08:57:29 poing-godot-admob: Ad recorded an impression.
08:57:37 poing-godot-admob: User earned the reward.
08:58:05 poing-godot-admob: Ad dismissed fullscreen content.
08:58:05 poing-godot-admob: DESTROYING PoingGodotAdMobRewardedAd
08:58:05 poing-godot-admob: loading rewarded ad
08:58:06 godot  KIỂM dòng 30: man_hinh = phong
08:58:06 godot  KIỂM dòng 31: mau = 50/100
08:58:06 godot  KIỂM dòng 32: hoi_sinh = tra_phi:co long_mach:chua
08:58:06 godot  KIỂM dòng 33: quang_cao = hom_nay:1
```

Lỗi tìm thấy trên máy và đã sửa: `PlayBillingStore` gọi `initPlugin` sau `has_method("initPlugin")` — JNISingleton không báo has_method
cho hàm Java → không bao giờ kết nối Play (bản build 09:05). Sửa: gọi thẳng như `BillingClient.gd` của plugin; bản 09:07 kết nối được.

Không thử được: mua thật qua Play Billing (cần app + sản phẩm trên Play Console và bản cài từ track thử nghiệm — docs/07 §14.6);
StoreKit / AdMob iOS (không có iPhone chạy bản build; plugin StoreKit 2 chưa có bản cho Godot 4.7 — docs/07 §14.2).
