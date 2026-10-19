# Mục lục ảnh — Pixel 3 thật, M1 lượt 4 (2026-10-20 00:27–00:59, luồng Q)

Mọi ảnh ở đây chụp **trên Pixel 3 thật** (`89NX0C3U2`, 1080 × 2160). Không ảnh nào lấy từ Godot có cửa sổ trên Mac.
Ảnh JPG rộng 540 px, đến từ hai nguồn:
- `hh_*`, `tb_*`, `tay_*`: khung trích từ video `adb screenrecord` (8 Mbps, `pixel3.sh quay`) bằng ffmpeg `-ss`.
  screenrecord ghi khung theo nhịp thay đổi màn hình, không đều, nên "giây video" chỉ là mốc gần đúng.
- `kb_*`: ảnh do lệnh `anh` trong kịch bản chạm tự chụp (`user://anh/*.png`, lấy về bằng `pixel3.sh lay_anh`), đổi sang JPG.

Báo cáo: `bao-cao/2026-10-19-m1-pixel3-lan4.md`. APK debug build lúc 00:27 (67 MB), cài lúc 00:28.

Video gốc không commit (mỗi file 20–180 MB). Chúng nằm trong thư mục `vid/` của scratchpad phiên Q:
`/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad/vid/`.
Gồm: `hh_a.mp4` + `hh_b.mp4` (bot hoàn hảo, 250 s), `tb_a.mp4` + `tb_b.mp4` (bot trung bình, 260 s), `kb4_*.mp4` (5 kịch bản, 25–30 s mỗi file),
`tay4_*.mp4` và `tay5_*.mp4` (chạm tay, 22–40 s mỗi file). Tờ tổng quan 1 khung/giây nằm cạnh mỗi video (`*_1s.png`).

## 1. Bot `--tu-dong=hoan_hao --seed=1` (không bất tử), phòng 1 → Thuồng Luồng (hh_a 0–180 s, hh_b 0–70 s)

Lượt qua phòng 10 hết **3:32**, hạ 52 quái, nhặt 182 Vỏ sò, máu cuối 94/100. Màn đen lúc khởi động kéo dài khoảng 5 s.

| Ảnh | Giây video | Nội dung |
|---|---|---|
| `hh_p01_vao_phong.jpg` | a 8 | Phòng 1: mỏ neo, xương cá, dải nước sọc khắc bên phải, 3 Tôm Binh |
| `hh_p02_xac_thuyen.jpg` | a 20 | Phòng 2: xác thuyền chéo (điểm nhấn lớn), vò dầu, Tôm Binh |
| `hh_p02_no.jpg` | a 28 | Phòng 2: vò dầu cháy, vòng đỏ quanh Tôm Binh |
| `hh_p03.jpg` | a 38 | Phòng 3: tảng đá có lưới, cửa lệch trái, Cá Kiếm |
| `hh_p04_ho_nuoc.jpg` | a 52 | Phòng 4: hai vũng nước nông, hố tối giữa phòng |
| `hh_p05_mieu.jpg` | a 74 | Phòng 5 Miếu: cổ chai, mặt trống đồng, lối đá lát |
| `hh_p05_mieu_than_khi.jpg` | a 77 | Miếu: bot dâng hương, băng "Thần khí: Trống Đồng" đang mờ dần (bản rõ: `tay_p05_cham_the_2_vay_rong_me.jpg`), bông sáng ở chân bàn thờ |
| `hh_p06.jpg` | a 82 | Phòng 6: lối đá giữa hai hồ, nước nông xanh nhạt, Cua Đá, lưới |
| `hh_p06_hoa_rong.jpg` / `_2.jpg` | a 91 / 92,5 | Hóa Rồng của bot: băng "HÓA RỒNG — cuộn sóng Biển Đông" + triện TRỪ YÊU, rồng nhũ vàng, số 19 → 33 gộp |
| `hh_p07_coc_day.jpg` | a 100 | Phòng 7: hàng cọc đáy hình chữ V, Cá Kiếm, Cua Đá, đường húc báo trước |
| `hh_p08.jpg` | a 130 | Phòng 8: hố nước, Ốc Mượn Hồn, đạn xanh |
| `hh_p09_hang.jpg` | a 152 | Phòng 9 hang: sàn lát xám, nhũ đá, chùm sáng từ trên |
| `hh_p09_hoa_rong.jpg` | a 158 | Phòng 9: Hóa Rồng lần 2 |
| `hh_p09_no.jpg` | a 162,5 | Phòng 9: vò dầu nổ (sao son + khói mực) |
| `hh_p10_bang_ten_trum.jpg` | a 167 | Vào phòng 10: băng giấy dó "THUỒNG LUỒNG", thanh máu trùm ở trên |
| `hh_p10_trum.jpg` / `hh_p10_trum_2.jpg` | a 176 / b 15 | Thuồng Luồng trồi khỏi hồ chữ S, đốt đen vây đỏ |
| `hh_p10_tru_yeu.jpg` | b 31 | Trùm gục: triện son "TRỪ YÊU" |
| `hh_ket_qua_qua_phong_10.jpg` | b 40 | "QUA PHÒNG 10 — Hết bản thử · Thuồng Luồng đã bị trừ", 3:32 / 52 / 182. **Nền là phòng trùm** (lượt 3 nền là phòng khác: đã sửa) |

## 2. Bot `--tu-dong=trung_binh --bat-tu --seed=2`, phòng 1 → Thuồng Luồng (tb_a 0–180 s, tb_b 0–80 s)

Lượt qua phòng 10 hết **4:02**, hạ 50 quái, nhặt 156 Vỏ sò, máu 120/120 (có Vảy Rồng Mẹ). Hóa Rồng 4 lần: phòng 4, phòng 8 và 2 lần ở trùm.

| Ảnh | Giây video | Nội dung |
|---|---|---|
| `tb_p01_vao_phong.jpg` | a 10 | Phòng 1 (seed 2) |
| `tb_p02.jpg` | a 26 | Phòng 2: tảng đá có lưới, mỏm đá |
| `tb_p03_xac_thuyen.jpg` | a 44 | Phòng 3: xác thuyền, vò dầu |
| `tb_p04_hoa_rong.jpg` | a 64 | Phòng 4: Hóa Rồng, băng "HÓA RỒNG" phủ chân tranh |
| `tb_p05_mieu.jpg` | a 77 | Miếu |
| `tb_p06_coc_day.jpg` | a 90 | Phòng 6: cọc đáy chữ V, Cua Đá |
| `tb_p07.jpg` | a 122 | Phòng 7: đá rải, hồ nhỏ, Ốc Mượn Hồn, đạn xanh |
| `tb_p08_hoa_rong.jpg` / `tb_p08.jpg` | a 142 / 146 | Phòng 8: Hóa Rồng, số gộp 15 |
| `tb_p09_hang.jpg` | a 160 | Phòng 9 hang |
| `tb_p10_bang_ten_trum.jpg` | a 178,5 | Băng tên "THUỒNG LUỒNG" |
| `tb_p10_hoa_rong_1.jpg` | b 4 | Hóa Rồng ở trùm. Băng "HÓA RỒNG" đang trượt vào ở mép dưới |
| `tb_p10_trum.jpg`, `_2.jpg`, `_3.jpg` | b 26 / 44 / 58 | Thuồng Luồng trồi, đạn trùm, số nổi |
| `tb_ket_qua_qua_phong_10.jpg` | b 66 | "QUA PHÒNG 10" 4:02 / 50 / 156, nền phòng trùm |

## 3. Kịch bản chạm (`--kich-ban=res://tests/kich_ban/*.txt`, ảnh từ lệnh `anh`)

Mọi dòng `KIỂM` trên máy đều khớp `tests/kich_ban/README.md` bản 00:46. Không có dòng `LỖI kịch bản`. Bảng số nằm trong báo cáo §1.

| Ảnh | Kịch bản | Nội dung |
|---|---|---|
| `kb_hoa_rong_giua.jpg` | `hoa_rong` `--seed=5 --long-khi=100 --phong=10` | Giữa Hóa Rồng: rồng lao lên hồ, cạnh đầu Thuồng Luồng. Máu 84/100 |
| `kb_chon_the_truoc_doi.jpg` | `chon_the_doi` `--seed=5 --bat-tu` | Chí Mạng / Sóng Chậm (thẻ 3 chưa lật), "Đổi thẻ — còn 1 lượt miễn phí" |
| `kb_chon_the_sau_doi.jpg` | `chon_the_doi` | Sau khi đổi: Lửa Thiêu / Thủy Độn / Chim Lạc Lửa (QUÝ). Nút Đổi ẩn |
| `kb_mieu_chon.jpg` | `mieu` `--seed=5 --bat-tu --phong=5` | Màn Miếu "Dâng hương · chọn một", thẻ Hồi 40% máu đang lật. Vòng chấm dâng hương ở dưới |
| `kb_vo_dau_chay.jpg` | `vo_dau` `--seed=5 --phong=3` | Vò dầu (3,13) cháy: vòng đỏ 28 px, Tôm Binh trong vòng. Máu 60/100 |
| `kb_vo_dau_sau_no.jpg` | `vo_dau` | Sau nổ: vết cháy sém mực, quái trong vòng chết, người chơi đứng ngoài không mất máu |
| `kb_vo_dau_minh_chay.jpg` | `vo_dau_phia_minh` | Người chơi đứng TRONG vòng đỏ của vò đang cháy. Máu 84/100 |
| `kb_vo_dau_minh_sau_no.jpg` | `vo_dau_phia_minh` | Nổ trúng cả người chơi: máu 70/100 (−14), sao son nổ ngay trên Long Quân |

## 4. Chạm tay thật bằng `adb shell input` (không kịch bản)

| Ảnh | Video, giây | Nội dung |
|---|---|---|
| `tay_p10_vao_trum.jpg` | tay4_hoa_rong 5,5 | `chay --seed=5 --bat-tu --phong=10 --long-khi=100`: vào phòng trùm |
| `tay_p10_cham_dup_hoa_rong.jpg` | 7,6 | `pixel3.sh cham_dup 135 325` → Hóa Rồng ngay: băng "HÓA RỒNG — quật Thuồng Luồng giữa sóng" |
| `tay_p10_rong_quat_trum.jpg` | 8,6 | Rồng quật trúng trùm, số 8 → 31 |
| `tay_p10_cham_dup_lan2_khong_hoa.jpg` | 11,5 | Chạm đúp lần 2 lúc Long Khí = 0: không hóa (đúng luật) |
| `tay_p01_dung_tu_danh.jpg` | tay4_chon_the 13 | `chay --seed=5 --bat-tu`: đứng yên tự đánh |
| `tay_p01_chon_ky_nang.jpg` | 20 | Phòng sạch → "Chọn kỹ năng" đủ 3 thẻ (Chí Mạng / Sóng Chậm / Bắn Chéo), nút Đổi thẻ, đĩa Ngũ Hành |
| `tay_p01_cham_the_2.jpg`, `tay_p01_sau_chon_the.jpg` | 30,3 / 32 | `cham 136 296` (thẻ 2) → màn đóng, trở lại phòng. Chạm qua được `tap_guard` mới của F |
| `tay_p05_mieu_mo_sau_keo_lan2.jpg`, `tay_p05_mieu_than_khi_vay_rong.jpg` | tay4_mieu 19,5 / 26,5 | Lần 1: `vuot` lúc game còn đang khởi động (màn đen ~7 s), nên cú kéo đầu hụt. Cú kéo thứ hai mới mở Miếu. Chạm thẻ 2 → Vảy Rồng Mẹ, máu 100 → 120 |
| `tay_p05_giu_ngon_len_ban_tho.jpg` | tay5_mieu 12 | Làm lại, giữ ngón thật (`input motionevent DOWN/MOVE/…/UP`) 3,4 s: đi lên lối đá. Vòng chấm dâng hương hiện quanh đĩa |
| `tay_p05_mieu_mo_khi_toi_ban_tho.jpg` | tay5_mieu 14 | **Miếu mở ngay khi vào vòng** (≈ 3,4 s; lượt 3 phải dí 7 s). Lỗi lượt 3 số 7 đã hết |
| `tay_p05_cham_the_2_vay_rong_me.jpg` | tay5_mieu 27 | Chạm thẻ 2 → "Thần khí: Vảy Rồng Mẹ", máu 120/120 |
| `tay_p03_keo_toi_vo_dau.jpg` | tay5_vo_dau 10,5 | `chay --seed=5 --phong=3 --bat-tu`, giữ ngón trái-lên 1,55 s → tới gần vò (3,13). Vò khác nổ "60" bên phải |
| `tay_p03_vo_dau_chay_vong_do.jpg` | 14 | Đứng tự đánh: vò bên trái cháy (vòng đỏ) |
| `tay_p03_vo_dau_no.jpg` | 15 | Vò nổ "60" hạ Tôm Binh. Người chơi đứng ngoài vòng |
| `tay_p03_sach_phong_chon_the.jpg` | 25 | Phòng 3 sạch → Chọn kỹ năng |
