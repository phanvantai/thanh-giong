# Story 003 — bảng phủ test từng id (28/10)

Story: `production/epics/lac-long-quan-tru-yeu/story-003-ngu-hanh-ky-nang.md`, tiêu chí 1, 2, 4, 5.
Test mới: `tests/test_ky_nang_phu.gd` (18 hàm). File cũ: `tests/test_ky_nang.gd` (K), `tests/test_ky_nang_m2.gd` (M2).

Cách chấm "trước": **đủ** = có ít nhất một assert so hiệu ứng với số trong data; **một phần** = có test nhưng chỉ kiểm cờ, trường
hoặc "có xảy ra", chưa kiểm đúng số / đúng luật của dòng data. Không id nào **chưa có test** (cả 40 id đều đã có ít nhất một assert
hiệu ứng). 10 id chỉ được kiểm một phần, nay đã đủ cả 10. Một lỗi thật lộ ra (Xuyên Giáp không xuyên vỏ Cua Đá), đã sửa.

## Kỹ năng (30)

| id | Test khẳng định hiệu ứng | Trước | Nay |
|---|---|---|---|
| `kim_da_tia` | K `test_da_tia` (số tia, ×he_so_st^n, cách 6 px) | đủ | đủ |
| `kim_ban_cheo` | K `test_ban_cheo_va_ban_nguoc` (±30°/±60°, ×0,5) | đủ | đủ |
| `kim_ban_nguoc` | K `test_ban_cheo_va_ban_nguoc` (chỉ trong bộ ghép); **phu** `test_ban_nguoc_mot_minh_ban_sau_lung_120` (một mình: 2 tia, ×1,2, trúng thật quái sau lưng) | một phần | đủ |
| `kim_xuyen_giap` | K `test_xuyen_giap` (×0,7/lần, sàn 40%); **phu** `test_xuyen_giap_xuyen_vo_cua_da` (`xuyen_khien`) | một phần — **lỗi** | đủ (đã sửa) |
| `kim_lien_xa` | K `test_lien_xa`, K `test_sat_nung` | đủ | đủ |
| `thuy_song_cham` | K `test_song_cham_va_lua_thieu` | đủ | đủ |
| `thuy_ne_don` | K `test_thuy_don` (3000 lần, ±2%) | đủ | đủ |
| `thuy_nay_tuong` | K `test_nay_tuong` (chỉ trường `bounces`); **phu** `test_nay_tuong_nay_that_dung_so_lan_khong_giam` (nảy thật 2/3 lần, lần sau mất, đạn nảy về trúng quái không giảm) | một phần | đủ |
| `thuy_ran_nuoc` | K `test_ran_nuoc` | đủ | đủ |
| `thuy_nuoc_xoay` | K `test_nuoc_xoay` (số lần, hút); **phu** `test_so_chinh_xac_xoay_lua_lan_rung_dat_chieng_trong` (30% ATK mỗi nhịp) | một phần | đủ |
| `moc_hoi_xuan` | M2 `test_hoi_xuan` | đủ | đủ |
| `moc_mau_cay` | M2 `test_mau_cay_va_nui_vung` | đủ | đủ |
| `moc_gai_doc` | M2 `test_gai_doc` | đủ | đủ |
| `moc_hut_nhua` | M2 `test_hut_nhua` | đủ | đủ |
| `moc_re_troi` | M2 `test_re_troi` | đủ | đủ |
| `hoa_lua_thieu` | K `test_song_cham_va_lua_thieu` | đủ | đủ |
| `hoa_hoa_khi` | K `test_stat_skills` (ATK 12,4) | đủ | đủ |
| `hoa_sat_nung` | K `test_sat_nung` | đủ | đủ |
| `hoa_chim_lac` | K `test_chim_lac` (có lao, có Cháy, tầm 120); **phu** `test_chim_lac_dung_he_so_chay_va_nhip` (50% ATK, Cháy 18% đúng 2 s, lao cách đúng 1,6 s) | một phần | đủ |
| `hoa_lua_lan` | K `test_lua_lan` (có nổ, bán kính); **phu** `test_so_chinh_xac_…` (80% ATK, lan Cháy 2 s) | một phần | đủ |
| `tho_khien_dat` | M2 `test_khien_dat` | đủ | đủ |
| `tho_da_dong` | M2 `test_da_dong` | đủ | đủ |
| `tho_nui_vung` | M2 `test_mau_cay_va_nui_vung` | đủ | đủ |
| `tho_rua_vang` | M2 `test_rua_vang` | đủ | đủ |
| `tho_rung_dat` | M2 `test_rung_dat` (Choáng > 0); **phu** `test_so_chinh_xac_…` (Choáng đúng 0,4 s) | một phần | đủ |
| `tr_toc_danh` | K `test_stat_skills` | đủ | đủ |
| `tr_chi_mang` | K `test_stat_skills` (chỉ số); **phu** `test_chi_mang_tang_sat_thuong_don_chi_mang_that` (đòn chí mạng thật × (2,0 + n × 0,25), n = 0/1/3) | một phần | đủ |
| `tr_buoc_nhanh` | K `test_stat_skills`, M2 `test_long_chim_lac_ngoc_bien` | đủ | đủ |
| `tr_hoi_rong` | K `test_stat_skills` | đủ | đủ |
| `tr_tram_yeu` | K `test_tram_yeu` | đủ | đủ |

## Song Kỹ (5)

| id | Test hiệu ứng | Test điều kiện mở (tiêu chí 2) |
|---|---|---|
| `sk_kim_thuy` | M2 `test_mua_bac` | **phu** `test_song_ky_ca_5_mo_khi_du_hai_hanh_khong_khi_mot`, `test_song_ky_cap_khong_tuong_sinh_khong_mo`, `test_song_ky_data_dung_vong_tuong_sinh`; M2 `test_song_ky_dieu_kien` |
| `sk_thuy_moc` | M2 `test_rung_ngap_man` | như trên |
| `sk_moc_hoa` | M2 `test_duoc_rung` | như trên |
| `sk_hoa_tho` | M2 `test_dung_nham` | như trên |
| `sk_tho_kim` | M2 `test_giap_dong`, `test_ngu_hanh_giap_dong` | như trên |

Trước: hiệu ứng cả 5 đã đủ. Điều kiện mở chỉ có test cho Kim–Thủy (và Mộc–Hỏa qua `completes_twin`); nay có cả 5 cặp: đủ hai hành thì
mở (cả hai thứ tự), một hành thì không, hai kỹ năng cùng hành thì không, hành + Trung tính thì không, đã lấy thì không ra lại,
dấu "→ Song Kỹ" đúng; 5 cặp tương khắc (Kim–Mộc, Thủy–Hỏa, Mộc–Thổ, Hỏa–Kim, Thổ–Thủy) không mở; rút thẻ 400 lần/cặp: một hành
thì Song Kỹ không ra, đủ cặp thì ra.

## Thần khí (5)

| id | Test khẳng định hiệu ứng | Trước | Nay |
|---|---|---|---|
| `tk_trong_dong` | K `test_trong_dong`; **phu** `test_so_chinh_xac_…` (đúng 200% ATK) | đủ | đủ |
| `tk_vay_rong` | K `test_vay_rong`; **phu** `test_mieu_than_khi_chua_co_…` (nhận ở Miếu áp ngay +20) | đủ | đủ |
| `tk_chieng_dong` | M2 `test_chieng_dong` (mức Chậm); **phu** `test_so_chinh_xac_…` (Chậm đúng 2 s) | một phần | đủ |
| `tk_long_chim_lac` | M2 `test_long_chim_lac_ngoc_bien` | đủ | đủ |
| `tk_ngoc_bien` | M2 `test_long_chim_lac_ngoc_bien` (hồi 8%, `shell_pct`); **phu** `test_ngoc_bien_vo_so_nhan_them_20` (hệ số vỏ sò lúc nhặt ×1,2) | một phần | đủ |

## Tiêu chí 4 — rút thẻ, đổi thẻ, trùm phụ

| Luật | Test |
|---|---|
| `tier_rates` = `ky_nang.json › ti_le_bac`, đổi data thì đổi theo; Thiên Cơ +4% lấy từ Thường | **phu** `test_ti_le_bac_doc_tu_data` |
| Mọi ô (18 000 ô, seed cố định) khớp tỉ lệ bậc ±1,5 điểm, với data thật và data giả 20/30/50; 3 thẻ luôn khác nhau | **phu** `test_rut_the_theo_bac_moi_o_khop_data`; M1 `test_tier_distribution` (ô đầu, data giả) |
| Trong bậc rút theo `trong_so` (0 không ra, ×4 ra ×4) | **phu** `test_rut_trong_bac_theo_trong_so` |
| Trùm phụ: 3 thẻ Quý trở lên, Thần ≈ 8/38 (data thật) | **phu** `test_trum_phu_ba_the_quy_tro_len_data_that`; M1 `test_min_tier_guarantee_and_twins` |
| Trùm phụ thật phòng 10 (Thuồng Luồng, data mặc định) + đổi thẻ giữ luật | **phu** `test_trum_phu_that_phong_10_va_doi_the_giu_bac`; M1 `test_sub_boss_cards_and_reroll_keep_tier` (trùm giả) |
| Đổi thẻ: miễn phí → dự trữ → 1 lượt trả phí; tối đa 4 (thừa thì mất); mỗi lần rút lại bộ mới | **phu** `test_doi_the_thu_tu_va_toi_da_4`; `test_core::test_reroll_rules`, `test_core_m2` (dự trữ) |

## Tiêu chí 5 — Miếu

| Luật | Test |
|---|---|
| Hồi 40% máu tối đa (data `mieu/hoi_mau`), đúng cả khi máu tối đa đã tăng, không quá trần | **phu** `test_mieu_hoi_40_phan_tram_mau_toi_da` |
| Thần khí bày ra luôn chưa có: cả 32 tập đã có × 12 seed; còn 1 thì luôn là nó; đủ 5 thì chỉ còn hồi máu và "relic" bị từ chối; chọn thì nhận đúng cái đã bày | **phu** `test_mieu_than_khi_chua_co_khong_bao_gio_bay_cai_da_co` |

## Lỗi tìm thấy và đã sửa

1. **Xuyên Giáp không xuyên vỏ Cua Đá.** Data `kim_xuyen_giap.tham_so.xuyen_khien = true`, 02 §7.2 "xuyên khiên Yêu Binh và vỏ Cua
   Đá", nhưng `src/core/ai/khien.gd::damage_factor` luôn trả `he_so_vo` (0,6) khi vỏ đóng. Đề nghị sửa đã nằm ở
   `bao-cao/giao-viec.md` (→ Luồng B mục 1) mà chưa làm. Test `test_xuyen_giap_xuyen_vo_cua_da` đỏ trước khi sửa (V 0,6, đạn 8),
   xanh sau khi sửa (V 1, đạn 13). Sửa: vỏ đóng trả 1,0 khi `world.skills.has("kim_xuyen_giap")` và `xuyen_khien` bật (đọc từ data).
   Đổi luật lõi → bản phát lại `tests/phat_lai/m2_c1.json` lệch ở bước 4015 (bản cũ khớp lại khi bỏ sửa) → đã `--ghi-lai`.

## Tài liệu sửa theo data (02 §7.2 / §7.4 chưa theo kịp lần chỉnh 20/10, data là nguồn chuẩn)

- `kim_ban_cheo` tia chéo 70% → 50%; `moc_gai_doc` Độc 20/30% → 25/35%; `tho_da_dong` 8% → 10%;
  `sk_kim_thuy` mỗi mũi 100% → 50% ATK; `sk_hoa_tho` mỗi 5 s / 40% → mỗi 4 s / 50%.
  (`_ghi_chu` của data và hằng ghim số trong test đã ghi số mới từ 20/10; chỉ dòng bảng ở docs/02 còn số cũ.)

## Cân bằng sau sửa (500 lượt, `trung_binh`, chương 1, hồ sơ trống)

Lệnh: `tools/mo_phong_song_song.sh 8 --lan=500 --bot=trung_binh --chuong=1 --ho-so=res://tests/ho_so/trong.json --im
--ra=bao-cao/2026-10-28-mp-c1-sau-sua-ky-nang.json`.

| Chỉ số | Mục tiêu | Trước (story 002) | Sau sửa Xuyên Giáp |
|---|---|---|---|
| Thắng chương | 25–35% | 26,2% | **28,4%** (đạt) |
| Phòng chết trung vị | 11–14 | 12 | **12,0** (đạt) |
| Qua phòng 10 | 45–65% | 64,4% | **65,2%** (vượt trần 0,2 điểm) |

Qua phòng 10 vượt trần 0,2 điểm (≈ 1 lượt / 500, trong nhiễu đo; khe hẹp đã ghi ở story 002). Không chỉnh số ở lượt này — để lane C
quyết định có kéo lại không (ví dụ đo thêm một seed khác trước). Kỹ năng lệch nhất (thắng chương, có − không): `kim_lien_xa` +13,9,
`thuy_ne_don` −14,8, `tho_rua_vang` −12,2 — vẫn trong ±15.
