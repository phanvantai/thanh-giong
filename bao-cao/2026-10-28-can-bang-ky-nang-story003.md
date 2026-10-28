# Cân bằng từng kỹ năng — story 003 (28/10/2026)

Nguồn: 500 lượt bot `trung_binh`, chương 1, hồ sơ trống, seed 1–500, sau khi sửa Xuyên Giáp xuyên vỏ Cua Đá
(`bao-cao/2026-10-28-mp-c1-sau-sua-ky-nang.json`, tổng hợp bằng `tools/tong_hop_mo_phong.py`). Ngưỡng lệch 02 §13: ±15 điểm.

## Tiêu chí chương 1 sau khi sửa

| Chỉ số | Seed 1–500 | Seed 1001–1500 (`--dung-phong=11`) | Mục tiêu |
|---|---|---|---|
| Thắng chương | 28,4% | — | 25–35% |
| Phòng chết trung vị | 12 | — | 11–14 |
| Qua phòng 10 | 65,2% | 64,6% | 45–65% |

Qua phòng 10 nằm sát trần ở cả hai dải seed (khe hẹp, xem `bao-cao/2026-10-28-can-bang-c1-story002.md`).

## Điểm lệch nhất — cho luồng C quyết định

| Mục | Lệch | Ghi chú |
|---|---|---|
| `tk_chieng_dong` (Thần khí đầu) | **−18,7** thắng; qua phòng 10 53,5% (các món khác 66–73%) | Duy nhất vượt ±15. Đề xuất tăng (thời gian Chậm / tần suất), nhưng mọi tăng sẽ đẩy "qua phòng 10" vượt 65% → phải bù ở phòng 6–10 cùng lúc, đo lại 500 lượt cả ba chỉ số |
| `thuy_ne_don` | −14,8 (có − không, tới phòng 11) | sát ngưỡng |
| `kim_lien_xa` | +13,9 | sát ngưỡng |
| `tho_rua_vang` | −12,2 | |
| `tk_vay_rong` | +9,7 | mạnh nhất trong Thần khí |

Song Kỹ `sk_kim_thuy` (+18,3), `sk_moc_hoa` (+17,8) vượt ±15 ở cột "qua phòng 10 khi có" nhưng đó là lệch do sống sót (cần 2 kỹ năng hai hành → lượt đi xa hơn mới có); cột so cặp [có − không] chỉ +1,8 / −0,1 → không coi là lệch thật.

Chưa chỉnh số trong story 003: mọi chỉnh đều phá khe hẹp của ba tiêu chí chương 1. Để story 005 (chương 2, hồ sơ `vong1_day` đổi mục tiêu chương 1 thành 55–70%) cân lại cùng lúc.

## Thần khí (theo món nhận ở Miếu phòng 5, tránh lệch do sống lâu nhặt thêm món)

```
Thần khí đầu tiên (Miếu phòng 5), 489 lượt có ≥ 1 Thần khí, thắng chung 29.0% (11 lượt chết trước Miếu phòng 5 không tính):
  tk_chieng_dong     99 lượt · qua phòng 10  53.5% · thắng  14.1% · có − không -18.7  ← lệch quá 15
  tk_long_chim_lac   91 lượt · qua phòng 10  67.0% · thắng  29.7% · có − không  +0.8
  tk_ngoc_bien      104 lượt · qua phòng 10  73.1% · thắng  30.8% · có − không  +2.2
  tk_trong_dong     100 lượt · qua phòng 10  66.0% · thắng  34.0% · có − không  +6.2
  tk_vay_rong        95 lượt · qua phòng 10  71.6% · thắng  36.8% · có − không  +9.7
```

## Kỹ năng, Song Kỹ (nguyên văn `tong_hop_mo_phong.py`)

```
Theo kỹ năng (tỉ lệ qua phòng 10 khi có · lệch, điểm % — 02 §13: ±15 · [có − không, chỉ lượt vào được phòng 10]):
  sk_kim_thuy        85 lượt ·  83.5% · +18.3 · [ +1.8]  ← lệch quá 15
  sk_moc_hoa         47 lượt ·  83.0% · +17.8 · [ -0.1]  ← lệch quá 15
  kim_lien_xa       139 lượt ·  79.9% · +14.7 · [ +1.4]
  hoa_lua_thieu     109 lượt ·  78.0% · +12.8 · [ +2.1]
  sk_tho_kim         83 lượt ·  77.1% · +11.9 · [ +0.8]
  kim_ban_cheo      119 lượt ·  76.5% · +11.3 · [ -2.2]
  hoa_chim_lac      164 lượt ·  76.2% · +11.0 · [ +2.9]
  kim_da_tia        124 lượt ·  74.2% ·  +9.0 · [ +5.5]
  moc_hut_nhua      174 lượt ·  74.1% ·  +8.9 · [ +5.4]
  tho_nui_vung      136 lượt ·  71.3% ·  +6.1 · [ +1.0]
  thuy_ran_nuoc     154 lượt ·  70.8% ·  +5.6 · [ -4.4]
  thuy_song_cham    109 lượt ·  69.7% ·  +4.5 · [ -0.4]
  sk_hoa_tho         56 lượt ·  69.6% ·  +4.4 · [ -0.1]
  moc_hoi_xuan      138 lượt ·  69.6% ·  +4.4 · [ +2.1]
  moc_gai_doc       130 lượt ·  69.2% ·  +4.0 · [ -3.6]
  tho_khien_dat     138 lượt ·  68.8% ·  +3.6 · [ +2.0]
  moc_mau_cay       124 lượt ·  68.5% ·  +3.3 · [ +0.8]
  thuy_nay_tuong    157 lượt ·  68.2% ·  +3.0 · [ -2.5]
  tr_hoi_rong        91 lượt ·  67.0% ·  +1.8 · [ -1.4]
  tr_buoc_nhanh      99 lượt ·  66.7% ·  +1.5 · [ +7.7]
  tho_da_dong       124 lượt ·  66.1% ·  +0.9 · [ +3.1]
  tho_rua_vang      147 lượt ·  63.3% ·  -1.9 · [ +1.8]
  hoa_hoa_khi       117 lượt ·  63.2% ·  -2.0 · [ -6.3]
  tr_toc_danh        84 lượt ·  63.1% ·  -2.1 · [ -1.2]
  tr_chi_mang        73 lượt ·  63.0% ·  -2.2 · [ -0.7]
  sk_thuy_moc        54 lượt ·  63.0% ·  -2.2 · [ -4.1]
  thuy_ne_don       135 lượt ·  61.5% ·  -3.7 · [ +1.9]
  kim_xuyen_giap    144 lượt ·  59.0% ·  -6.2 · [ -3.1]
  kim_ban_nguoc     131 lượt ·  58.0% ·  -7.2 · [-13.5]
Theo kỹ năng — thắng chương (build lúc vào phòng 11, 326 lượt tới 11; thắng khi có · có − không, 02 §13 ±15):
  kim_lien_xa       129 lượt ·  51.9% · +13.9
  kim_ban_cheo       91 lượt ·  51.6% · +11.2
  kim_da_tia         92 lượt ·  51.1% · +10.5
  hoa_hoa_khi        74 lượt ·  50.0% ·  +8.3
  moc_hut_nhua      162 lượt ·  47.5% ·  +7.9
  tho_khien_dat      95 lượt ·  48.4% ·  +6.9
  tho_nui_vung       97 lượt ·  47.4% ·  +5.5
  moc_hoi_xuan       96 lượt ·  46.9% ·  +4.7
  tr_buoc_nhanh      66 lượt ·  47.0% ·  +4.3
  thuy_nay_tuong    129 lượt ·  45.7% ·  +3.6
  thuy_song_cham     76 lượt ·  44.7% ·  +1.5
  moc_mau_cay        85 lượt ·  43.5% ·  -0.0
  tr_toc_danh        53 lượt ·  39.6% ·  -4.7
  moc_gai_doc        90 lượt ·  40.0% ·  -4.9
  tr_chi_mang        46 lượt ·  39.1% ·  -5.2
  tr_hoi_rong        61 lượt ·  39.3% ·  -5.2
  hoa_chim_lac      141 lượt ·  40.4% ·  -5.5
  tho_da_dong        82 lượt ·  37.8% ·  -7.7
  kim_xuyen_giap    109 lượt ·  37.6% ·  -8.9
  thuy_ran_nuoc     132 lượt ·  37.9% ·  -9.5
  hoa_lua_thieu      85 lượt ·  36.5% ·  -9.6
  kim_ban_nguoc      76 lượt ·  35.5% · -10.5
  tho_rua_vang      115 lượt ·  35.7% · -12.2
  thuy_ne_don        83 lượt ·  32.5% · -14.8
Theo Song Kỹ (lấy · thắng khi lấy · [có − không trong 166 lượt tới phòng 20]):
  sk_hoa_tho   lấy  124 lượt · thắng  49.2% · [ +4.9]
  sk_kim_thuy  lấy  162 lượt · thắng  48.8% · [ -5.6]
  sk_moc_hoa   lấy  115 lượt · thắng  59.1% · [ -3.1]
  sk_tho_kim   lấy  154 lượt · thắng  46.1% · [ -4.1]
  sk_thuy_moc  lấy  139 lượt · thắng  43.2% · [ -1.8]
Khối Sắt Nung: nhặt 606 · ném 546 · trúng 533 · trận tới pha 3: 149, ném trúng ≥ 1 lần 147 (99% — 02 §13: ≥ 60%)
Chợ đã mua: ky_nang_quy 326, doi_the 326, hoi_mau 179
Vỏ sò lúc vào phòng 11 (trung vị, 02 §1.3: ≈ 110–150): 208.0
Lượt thua theo chặng: ≤ 10: 174 (49%) · 11–19: 160 · 20: 24 (trung vị ≥ 11 cần chặng ≤ 10 < 50% lượt thua)
```
