# Hình — `godot/assets/` (trừ `am/`)

**SINH RA bằng code — không sửa tay** (07 §13.4). Nguồn: `tools/sinh_hinh/`, `tools/sinh_phong_so.py` (06). Chủ: luồng D (nhân vật,
quái, trùm, đạn, hiệu ứng, shader) và luồng D2 (nền phòng, vật tương tác, giao diện — `nen_phong/`, `vat_the/`, `ui/`, `phong/so_vien.*`, tile cũ).

```bash
python3 tools/sinh_hinh/tat_ca.py              # (từ games/lac-long-quan/) sinh lại mọi hình + tờ xem thử + kiểm màu
python3 tools/sinh_hinh/tat_ca.py --chi=D      # chỉ nhóm luồng D (giữ mục khung_hinh.json của D2)
python3 tools/sinh_hinh/kg_import.py           # bật mipmap cho tờ HD + nén VRAM tờ của D (sau lần --import đầu), rồi --import lại
python3 tools/kiem_mau.py                      # kiểm màu đạn dành riêng (06 §2, HUONG §6.1); --json cho test
```
Tất định (seed cố định). Tờ xem thử (thư mục `tools/out/`, không commit): `tong_hop_kg_<nhóm>.png` (+ `_33.png`) cỡ thật trên giấy,
`so_sanh_bang_nhan_vat.png` (+ `_33`: trên = bảng mẫu đã duyệt, dưới = sprite thật cùng cỡ), `xem_tran_kg.png` (+ `_33`: khoảnh khắc trận
1080 × 1920 ghép từ sprite thật). Test Godot: `tests/test_hinh_kg.gd` (HD của D), `tests/test_hinh.gd` + `tests/test_hinh_phong.gd` (tile/UI/nền phòng/phông — D2).

## Hướng mỹ thuật: Khắc gỗ & Mực HD (06 §0, `bao-cao/phong-cach/khac-go-muc/HUONG.md`)

- Mọi hình HD in theo **4 bản**: đế giấy → bản màu (nhân, vân gỗ, lệch bản (2, 1) px) → bản mực (mép sần, lỗ mực, nét đục) → điểm sáng.
  Bảng màu duy nhất `tools/sinh_hinh/kg_mau.py` (giấy, mực, chàm, son, nghệ + pha loãng, nhũ vàng; hai màu đạn dành riêng).
- **Texture ×4**: 1 px logic = 4 px texture (ô 16 = 64 px). Mô phỏng vẫn 270 × 480 logic. Mỗi tờ HD trong `khung_hinh.json` có
  **`ti_le: 0.25`** → view đặt `Sprite2D.scale = ti_le` (nhân thêm nhún/bẹp), lọc **Linear + mipmap** (project `default_texture_filter=3`;
  `.import` của tờ HD bật `mipmaps/generate=true` bằng `kg_import.py`). Tờ của D (trừ `dan/`) nhập **nén VRAM chất lượng cao**
  (`compress/mode=2`, `high_quality`: BPTC trên máy tính, ASTC 4×4 trên điện thoại) — 8 bit/px thay vì 32; đọc pixel lúc chạy thì
  `decompress()` trước. Trần cạnh tờ 2048 (HUONG §11): mọi tờ của D ≤ 2048 (lao / tên nỏ / mảnh đồng 8 × 2, view đọc `cot`/`hang`; rồng,
  Thuồng Luồng, Ngư Tinh là tờ MỘT HƯỚNG `kieu: "xoay"`). M2: nền phòng `nen.png` + `dao_cu.png` chọn kiểu nén THEO BẢN ĐÃ GIẢI
  (kg_import mục 5: ETC2 → ASTC 4×4 → lossless, lấy kiểu đầu tiên mà kiem_mau vẫn ĐẠT trên ảnh giải từ texture nén; review chéo M2: ETC2
  kéo lõi đạn A từ ΔE00 26,6 xuống 14,8). `tests/test_hinh_kg.gd::test_nen_phong_vram_giai` giải `.ctex` điện thoại và kiểm lại.
- **Toạ độ trong `khung_hinh.json`**: `khung` / `khung_px` = cỡ MỘT khung bằng px texture; điểm neo bằng px texture (`tam_hitbox`, `chan`,
  `neo_tay`, `neo_cam`, `tam_px`, `chan_px`, `neo_ban_px`...). **Ngoại lệ `quai/*`**: `khung`, `tam`, `neo_ban`, `neo_ban_ds` không hậu tố là
  toạ độ LOGIC cũ — hợp đồng với lõi (`data/quai.json` của B chép, `test_ai_quai` kiểm); hình HD dùng `khung_px`, `tam_px`, `neo_ban_px`
  (= `tam_px` + 4 × (`neo_ban` − `tam`): mũi kìm vẽ đúng chỗ lõi sinh đạn). Mỗi tờ HD có khoá **`don_vi`**: `"logic"` (quai/*) hoặc
  `"px"` — view đọc cỡ khung qua MỘT hàm chung: `khung_px` nếu có, không thì `khung` (không rẽ nhánh theo thư mục).
- Luật đọc trận (HUONG §6): đạn địch luôn **tròn** (đĩa 3 vòng), đòn ta luôn **dài** (lao thoi nghệ); báo trước = gạch son 45° + viền son
  nét đứt + mũi V; phe ta chàm + nghệ, phe yêu mực + son; không phát sáng kỹ thuật số; nhũ vàng chỉ cho Hóa Rồng / bậc Thần (≤ 5% màn).

## Tờ HD của luồng D (19/10/2026)

| File | Ảnh (px) | Khung (px) | Nội dung, cách dùng |
|---|---|---|---|
| `nhan_vat/long_quan.png` | 1872 × 1248 | 312 × 312, lưới 6 × 4 (hình ×1,6 từ lượt 3) | Chỉ số khung giữ như tờ cũ: hàng 0 nhìn xuống (0–1 đứng, 2–5 chạy, 6–8 ném gồng/buông/theo đà, 9 trúng), hàng 1 nhìn lên (lưng), hàng 2: 20–23 chết (lảo đảo → ngã → nằm + mực loang). Mũ lông chim Lạc 5 lông (chữ ký hình bóng), **mắt khắc chừa trắng** (hốc mực, lòng giấy, con ngươi, mày một vết dao), áo choàng chàm, khố son, da xăm xoắn. `tam_hitbox` (96, 134) = Player.pos, r 4 logic; `chan` (96, 184) đặt vòng chân; `neo_tay` bàn tay phải. Chạy không vẽ sẵn nhún (view nhún); đứng khung 1/11 đã thở |
| `nhan_vat/vu_khi_tay.png` | 640 × 640 | 320 × 320, 2 cột × 2 hàng | hàng = `vu_khi[i]` (0 `lao_dong`, 1 `no_dong` — M2), khung = hàng × 2 + cột. Lao Đồng / Nỏ Đồng (báng mực, cánh cung nghệ, lẫy đồng, tên lắp) cầm (cột 0) / ném · bắn (cột 1). `neo_cam` (96, 120) đặt trùng `neo_tay[khung]`; cán hở đúng chỗ nắm (bàn tay lộ ra). Khung ném 1–2 và chết: ẩn |
| `fx/vong_nguoi_choi.png` | 112 × 48 | 1 | Vòng nghệ + 4 thoi dưới chân người chơi (HUONG §6.4), tâm `tam_px` trùng `chan`, vẽ dưới nhân vật |
| `nhan_vat/rong_nuoc.png` | 1420 × 320 | tờ một hướng (`kieu: "xoay"`) | Rồng nước Hóa Rồng bản 3 (`dau_ngam`/`dau_gam`, dải thân liền `than_dai`, mây `may_a`/`may_b`; xem `ghi_chu` trong json). Mô tả bản 16 hướng cũ: `dau_ngam`/`dau_gam` 176, `than` 144, `than_sau` 112 (thuôn), `duoi` 240 (đuôi DÀI: ống thuôn tới −15,5 logic + vây chẻ tới ≈ −27 — rồng dài ≈ 72 logic ở khoảng đốt 10, ≈ 84 ở 14; hitbox không đổi). Đốt là **ống hở** (đầu ống nằm dưới mảnh trước, chỉ viền hai sườn + vành mực cong ở đuôi đoạn) → thân liền như mẫu; bụng nghệ nhạt chạy liền qua đốt; bờm/vây lưng/vây đuôi chẻ đôi **nghệ đặc** + dải nhũ mỏng; mắt nghệ (phe ta). Mảnh thứ i = `manh[chuoi[i]]` (`dau, than, than_sau, duoi`), khoảng 10 (vẽ kín cả khi 14), chạm 14. Không nhân modulate màu. Soát: `tools/out/xem_rong_kg.png` |
| `trum/thuong_luong.png` | 1556 × 500 | tờ một hướng (`kieu: "xoay"`, lật dọc khi sang trái) | Thuồng Luồng: `dau_ngam`/`dau_ha` 224 (đầu + mào **to 1,5 lần** hitbox, `ti_dau`), `dot` 112 (7 đốt), `duoi` 160. Thân là **ống mực liền** (đầu ống tròn nằm dưới mảnh trước, vảy cung đục trắng chạy theo thân, vây son lưng nhỏ dọc sống — hết dáng chuỗi hạt/rết); sọ mực vảy đục, mào son gai mực, nanh giấy, râu dài; hb gợi ý 9/6/5, khoảng 12/9. Vẽ đuôi → đốt → đầu; cột = hướng tới mảnh trước (0 = phải, chiều kim đồng hồ); hướng trái vẽ lật (vây luôn trên) |
| `quai/c1_tom_binh.png` | 432 × 168 | 144 × 168 × 3 | 0–1 đi, 2 ngắm (đầu cúi, càng vòng qua đỉnh đầu, kìm mở ở `neo_ban_px` (96, 50)). Râu cong vút = chữ ký |
| `quai/c1_cua_da.png` | 480 × 152 | 160 × 152 × 3 | 0–1 bò (càng khép thấp), 2 giơ càng (mất giáp): hai càng dựng cao ≥ 8 logic trên khung đi, dang ra, kìm mở, mai ngửa hở **yếm sáng**; `neo_ban_ds_px` = cổ tay hai càng |
| `quai/c1_sua_lua.png` | 336 × 128 | 112 × 128 × 3 | Chuông nghệ lõi son; 2 = sắp nổ: lõi trắng + vành gai son (báo trước, không quầng sáng). `bay = true` |
| `quai/c1_ca_kiem.png` | 720 × 120 | 240 × 120 × 3 | Mỏ kiếm + vây buồm son; 2 = húc (buồm cụp, vệt tốc độ) |
| `quai/c1_oc_muon_hon.png` | 456 × 96 | 152 × 96 × 3 | Vỏ xoắn Đông Sơn nghệ nhạt, càng son; 2 = vươn càng. Chết: 2 Ốc Con (`chet_tach`) |
| `quai/c1_oc_con.png` | 144 × 56 | 72 × 56 × 2 | Ốc Con, 2 khung đi: vỏ viền mực dày, đỉnh vỏ son, miệng vỏ mực (tách khỏi cát ở 33%) |
| `dan/dan_dich_a.png`, `dan_dich_b.png` | 112 × 168 | 56 × 56, 2 cột × 3 hàng | Đĩa 3 vòng cỡ **mockup**: bán kính ngoài 4r + 6 px (`ban_kinh_ngoai_px_theo_hang` 18/22/26 — lõi ≈ hitbox), vành mực 3 px, quầng điệp `#FFE3F0` 3,5 px (cố định, nằm ngoài hitbox), lõi `#FF3C8E` / `#B8FF2E`, chấm sáng. Hàng = bán kính mô phỏng 3/4/5 (`co_theo_hang` 6/8/10 = đường kính); cột = nhấp. Vẽ **1 : 1** (`ti_le_hien` 1 — không nhân hệ số); `khung_theo_hang` 40/48/56 = ô vừa khít cắt giữa ô. Đuôi theo hướng bay: view vẽ |
| `dan/lao.png`, `dan/lao_sat_nung.png` | 1536 × 384 | 192 × 192 × 16 hướng (8 × 2) | Lao đồng bay: thoi nghệ dày (17 px ≈ 1,4 × mẫu) vành mực 3,5 px, sống trắng, **ba vệt tốc độ mực dài như mẫu** (1,0/1,5/0,9 × dai × 0,8) + bản in mỏng nghệ quanh thân; thân dời lên trước 2 logic để vệt có chỗ / Sắt Nung (mũi **trắng điệp** nung, 2 vạch nung mực, tia lửa nghệ — không son). Tâm khung = vị trí đạn. Khối sắt ném vào miệng Ngư Tinh là `dan/sat_nung.png` (M2, bảng dưới) |
| `fx/trung.png` | 448 × 224 | 112 × 112 × 4 × 2 hàng | Trúng: sao 4 tia nghệ lõi trắng vành mực (`chay`), chí mạng 6 tia son (`chi_mang`) |
| `fx/chet.png` | 960 × 160 | 160 × 160 × 6 | Quái chết = **mực loang** (bắn → loang → nứt đục → tan), chớp son lõi. Mặt nạ **ngưỡng cứng**, mép sần ~1 px, mực đặc mọi khung — khung tan bị ăn thành lỗ thủng (view không nhân alpha mờ) |
| `fx/no.png` | 1824 × 608 | 304 × 304 × 6 × 2 hàng | Nổ sao gãy khúc + vòng tiếp tuyến: hàng `chay` nghệ (Lửa Lan R 24 logic, Tinh Anh chết, vò dầu), hàng `than` = cùng sao nghệ + **bản nhũ in thêm** (đĩa dát nhũ sau sao, tia nhũ lõi sáng, hạt lấp lánh to đổi chỗ mỗi khung — sáng hơn hàng `chay`; bậc Thần/Song Kỹ/Hóa Rồng). Khung 3–5 tan bằng **vỡ** (lỗ thủng từ tâm, vòng đứt từng cung, mảnh thoi văng) — mọi khung đặc |
| `fx/no_vo_dau.png` | 1248 × 832 | 416 × 416 × 6 (3 × 2) | Vò dầu nổ: sao son + nghệ phủ kín vòng báo r 28, vòng tiếp tuyến r 28, mảnh sành, khói mực; 10 fps; scale radius / 28 |
| `fx/chay_sem.png` | 960 × 320 | 320 × 320 × 3 | Vết cháy sém sau nổ (lớp dưới), hoạt cảnh `chay` 10 bước 2,5 fps = 4 s, tan bằng ăn mòn |
| `fx/bot_troi.png` | 1344 × 896 | 448 × 448 × 6 (3 × 2) | Bọt sóng xoắn Đông Sơn quanh đầu Thuồng Luồng lúc trồi, nở r 14 → 36 logic, 9 fps |
| `fx/long_khi.png` | 640 × 160 | 160 × 160 × 4 | Long Khí đầy: vòng sóng xoáy chàm sáng + bọt, quanh tâm hitbox |
| `fx/nhat.png` · `fx/song_nuoc.png` · `fx/vet_nuoc.png` | 256×64 · 768×192 · 192×48 | 64 · 192 · 48 × 4 | Nhặt vỏ sò · vòng sóng loang (lặn/trồi/hóa rồng) · vệt bọt sau đuôi chuỗi |
| `fx/bong_lan.png` | 320 × 72 | 160 × 72 × 2 | Bóng Thuồng Luồng lặn: khối chàm-mực mép rõ, gạch, đầu chĩa PHẢI (xoay theo hướng đuổi) |
| `fx/bao_truoc.png` | 480 × 80 | 80 × 80 × 6 | `cham_than` dấu triện son "!", `mui_huc` chữ V son (chĩa phải), `vong_hien` vòng mực nơi quái sắp hiện |
| `fx/gach_son.png` | 128 × 128 | lát lặp | Gạch son 45° (chu kỳ 16 px) để tô làn/vòng báo trước (`texture_repeat`, alpha 0,35 → 0,6) |
| `fx/bong.png` | 520 × 72 | 4 cỡ (`vung`) | Bóng elip mực mép sần 40×16, 64×24, 128×40, 256×64 px (= 10×4 … 64×16 logic); modulate alpha 0,3 |
| `fx/dau_trang_thai.png` | 96 × 240 | 48 × 48, hàng = loại | Cháy, Độc, Chậm, Trói, Choáng (`thu_tu`), 2 khung nhấp |
| `fx/xoay_nuoc.png` | 704 × 176 | 176 × 176 × 4 | Nước Xoáy (R 18 logic ở scale ti_le) |
| `ho_ve/ran_nuoc.png` · `ho_ve/chim_lac.png` | 224 × 112 · 432 × 144 | 112 × 112 · 144 × 144 | Rắn Nước (2 khung bơi) · Chim Lạc Lửa dáng chim trống đồng: cổ dài, mỏ dài nhọn, mào, cánh dang nghệ có nét đục, đuôi dài xoè (2 khung bay + 1 lao) — vẽ nhìn phải |
| `vat_pham/vo_so.png` | 112 × 56 | 56 × 56 × 2 | Ốc tiền trên sàn (04 §2), khung 1 lấp lánh |
| `../shaders/tinh_anh.gdshader` | — | — | Tinh Anh: từ trong ra **hình → khe trắng điệp → viền son** lệch bản (2, 1), mép sần, nhấp 2 Hz **→ nét mực** ngoài (không phát sáng). Đo từ hình bóng **làm mịn** (mip 3 > 0,62): râu, chân, mỏ kiếm không có viền nên hình bóng loài giữ nguyên. Instance `khung_px`, `chop`, `pha`; quad tự nới 18 px; sprite cần lọc **có mipmap** (`TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`). Soát: `tools/out/xem_tinh_anh_cpu.png` (mô phỏng CPU cùng hằng số — test so); ảnh GPU thật chụp trên Pixel 3 (`godot/tools/pixel3.sh choi --canh=tinh_anh --anh=...`), không mở cửa sổ Godot trên Mac |
| `../shaders/chop_trang.gdshader` | — | — | Chớp trúng đòn = "in bản trắng": phần sáng → trắng điệp, nét mực giữ |

## Tờ HD của luồng D — M2 (20/10/2026): Ngư Tinh, Nỏ, kỹ năng Mộc / Thổ / Song Kỹ / Thần khí

Mã: `tools/sinh_hinh/kg_ngu_tinh.py` (trùm, lò rèn, sắt nung), `kg_fx_m2.py` (hiệu ứng), `kg_dan.py` (tên nỏ), `kg_nhan_vat.py` (nỏ cầm tay),
`kgd_bieu_tuong.py` (biểu tượng). Soát cạnh mockup_trum cùng cỡ 100 % / 33 %: `tools/out/xem_ngu_tinh_kg.png` (+ `_33`). Hợp đồng chi tiết từng tờ: khoá
`ghi_chu` trong `khung_hinh.json`.

| File | Ảnh (px) | Khung | Nội dung, cách dùng |
|---|---|---|---|
| `trum/ngu_tinh.png` | ≤ 2048² | tờ một hướng (`kieu: "xoay"`, lật dọc khi sang trái) | Ngư Tinh 03 §3.3: tên mảnh = gốc + `hau_to_pha` (pha 1 không hậu tố, `_p2` nổi giận: gai cao + vằn son + vành son đốt; `_p3` lò rèn: vết nứt nung son lõi nghệ, miệng há lõi NHŨ, khói mực). Đầu `dau_khep` / `dau_he` (báo trước phun nước: miệng hé sáng + tia nghệ) / `dau_ha` (lúc bắn A, trồi B, C đang há; điểm yếu `mieng_logic`) / **`dau_ha_bao`** (báo trước C 0,8 s: lòng son đặc, tia son, vòng son nét đứt — F dùng thay `dau_ha` cho windup của C) / `dau_choang` (đủ 3 pha — choáng chỉ có ở pha 3 nên dùng `dau_choang_p3`); **cỡ khớp hitbox lõi** (review chéo M2): sọ đặc ≈ 60 × 39 logic quanh hb đầu 20 (≥ 60% mảng mực đặc trong hb, test), đĩa đốt r 14,25 → 11,4 quanh hb 12, gai / vây / râu / chân rết vượt ra ngoài; đốt `dot_a`/`dot_b` (chân rết 2 khung, `chan_fps`), `dot_nhay` (Ác Mộng G), `duoi`. Bí danh `dau_ngam`, `dot` cho ChainView hiện có. `ti_ve_dot[i]` thuôn thân 1 → 0,8; `khoang_dot_goi_y` (28 / 20 / 22), `ban_kinh_goi_y` (20 / 12 / 12) = đúng số lõi của B |
| `vat_the/lo_ren.png` | 768 × 224 | 192 × 224 × 4 | lò rèn `L` (pha 3): `nguoi`, `chay` [1, 2], `hoi`; `chan_px` giữa đáy ô |
| `dan/sat_nung.png` | 768 × 128 | 128 × 128 × 6 | Khối Sắt Nung: `mang` [0, 1] (trên đầu, son + nhũ), `bay` [2] (xoay theo hướng, gốc `tam_bay_px`), `tan` [3–5] |
| `dan/no.png`, `dan/no_sat_nung.png` | 1408 × 352 | 176 × 176 × 16 hướng (8 × 2) | tên Nỏ Đồng: cán mực, mũi đồng ba cạnh có ngạnh, cánh đuôi giấy; Sắt Nung: mũi trắng điệp + tia nghệ. Hợp đồng như `dan/lao.png` |
| `dan/manh_dong.png` | 512 × 128 | 64 × 64 × 16 hướng (8 × 2) | mảnh đồng Giáp Đồng Đông Sơn (sk_tho_kim) |
| `ho_ve/rua_vang.png` | 192 × 96 | 96 × 96 × 2 | Rùa Vàng (tho_rua_vang): mai nghệ vảy lục giác đục, nhìn phải, xoay theo quỹ đạo |
| `fx/khien_dat.png` | 1200 × 240 | 240 × 240 × 5 | Khiên Đất: `co` [0, 1] lặp, `vo` [2–4] khi chặn đòn |
| `fx/rung_dat.png` | 1920 × 384 | 384 × 384 × 5 | Rung Đất R 40: đất nứt + vành nghệ đứt khúc; scale = radius / 40 |
| `fx/hoi_mau.png` | 1440 × 240 | 240 × 240 × 6 | hồi máu kỹ năng / Thần khí: lá giấy gân nghệ + sao thoi nghệ bay lên (không dùng màu lục) |
| `fx/re_troi.png` | 576 × 144 | 144 × 144 × 4 | Rễ Trói / Rừng Ngập Mặn: `troi` [0, 1], `giu` [2], `tan` [3] — tâm = chân quái, vẽ trên quái |
| `fx/mua_bac.png` | 512 × 128 | 128 × 128 × 4 | Mưa Bạc: `roi` [0] mũi nước bạc rơi, `vo` [1–3] toé khi chạm |
| `fx/dung_nham.png` | 1200 × 240 | 240 × 240 × 5 | Dung Nham R 24: vỏ mực nứt lộ lòng nghệ + bọt nhũ; `chay` [0–2] lặp, `tan` [3, 4]; lớp sàn |
| `fx/hut.png` | 1600 × 400 | 400 × 400 × 4 | Ngư Tinh C/C' hút: vệt nước mực-điệp chụm về miệng (tâm = `mieng_logic`) |
| `fx/song_quet.png` | 1024 × 320 | 1024 × 160 × 2 | Ngư Tinh D sóng quét: dải sóng Đông Sơn 256 logic, thân **khối mực** gạch giấy + mép quét **răng cưa vành son** (nguy hiểm; chàm chỉ dành cho khe an toàn `gach_cham`), mép quét ở `mep_quet_px`; khe an toàn = cắt dải |
| `fx/gach_cham.png` | 128 × 128 | lát lặp | gạch chàm 45° ngược gạch son — tô khe an toàn 32 logic của sóng quét |
| `fx/chem.png` | 1280 × 320 | 640 × 160 × 4 | chém ba khúc (Ngư Tinh chết): vệt nghệ lõi trắng + nhũ, vành mực răng cưa; vẽ ngang, view xoay |

## Ngân sách texture theo thư mục (07 §10; review chéo M2) — D, D2, F cùng bám

Đo: `python3 tools/sinh_hinh/ngan_sach_tex.py` (đọc `.ctex` điện thoại trong `godot/.godot/imported/`, không cần máy). Số 20/10 05:10, sau khi
nền phòng chọn nén theo bản đã giải. VRAM `nen_phong` tính MỘT phòng (world_view chỉ nạp phòng hiện tại).

| Thư mục | Chủ | Ngân sách VRAM / đĩa (MB) | Đo VRAM / đĩa | Ghi chú |
|---|---|---|---|---|
| `nen_phong` | D2 (nén: D) | 16 một phòng / 30 | 12,9 / 43,6 — **đĩa vượt** | 21/34 lớp lossless: ETC2 và ASTC đều trượt kiem_mau trên bản đã giải (xám trung tính L ≈ 58 sát lõi A); 11 ASTC, 2 ETC2 |
| `ui` (+ `ui/man`) | D2 | 24 / 30 | 30,0 / 30,1 — vượt | màn meta không nạp cùng trận |
| `dan` | D (view: F) | 4 / 3 | 12,7 / 0,3 — VRAM vượt | lossless + mip (bullet_view cắt khung thành ImageTexture — nên bỏ tham chiếu tờ gốc sau khi cắt) |
| `fx` | D | 14 / 12 | 10,5 / 10,5 | ASTC 4×4 |
| `trum` | D | 12 / 8 | 4,6 / 4,6 | Ngư Tinh 3,5 (tờ 1964 × 1340 sau khi khớp hitbox) |
| `nhan_vat`, `quai`, `vat_the`, `ho_ve`, `vat_pham` | D / D2 | 8+6+6+2+1 / 6+4+4+2+1 | 7,0 / 7,0 | |

Pixel 3 (APK debug của D, bot trung_binh seed 1 phòng 1 → 10, 244 s, throttle 1 → 3): **TOTAL PSS 422 MB** (02:21: 388) — GL mtrack 128, Gfx dev 59,
EGL 55, Native 104, Code 51. APK debug **128,4 MB** (texture trong APK 99 MB, lib debug 78 MB chưa nén). Texture đã gần hết phần nén được; phần cố định
(EGL + Gfx dev + Native + Code ≈ 270 MB) lớn hơn ngân sách 250 → cần đo bản release (A/M) và tách Native/Gfx dev (giao-viec 20/10 D).

## Tờ HD của luồng D2 (19/10/2026) — nền phòng, vật tương tác, giao diện

Mã: `tools/sinh_hinh/kgd_*.py` (dùng lõi chung `kg_khac`/`kg_hinh`/`kg_mau`/`kg_khung` của D). Chạy: `python3 tools/sinh_hinh/tat_ca.py --chi=D2`
hoặc từng module (`kgd_phong.py [id…] [--ep] [--mau]`, `kgd_vat_the.py`, `kgd_bieu_tuong.py`, `kgd_giao_dien.py`, `kgd_so.py`); dựng thử cả phòng với
sprite thật của D + so mockup 100%/33%: `python3 tools/sinh_hinh/kgd_xem.py [id]` → `tools/out/kgd_tran_<id>.png`, `kgd_so_sanh_tran.png`,
`kgd_the.png`, `kgd_so_sanh_the.png`. Test Godot: `tests/test_hinh_phong.gd` (nền phòng, vật, UI HD, phông MSDF) + `tests/test_hinh.gd` (biểu tượng, thẻ).

### Nền phòng nướng sẵn — `nen_phong/<id>/` (một thư mục cho mỗi sơ đồ `data/phong/<id>.json`)

| File | Nội dung, cách dùng |
|---|---|
| `nen.png` | Lớp NỀN đặc (PNG bảng 256 màu, không hoà sắc — bảng đã qua luật màu đạn 06 §2 cả ΔE00 thuần; KHÔNG dùng JPEG: gợn mép son/nghệ ra màu lẻ sát lõi đạn) 1216 × 2496 px = 304 × 624 px logic: phòng 256 × 416 + lề 24 trái/phải, 64 trên, 144 dưới (phông cảnh biển / bãi). Đặt Sprite2D (`centered = false`) tại **`goc` = (−24, −64)** px logic so với góc trên-trái phòng, `scale = ti_le` (0,25). Đã gồm sàn (`san`), nước sâu/nông có hoa văn sóng Đông Sơn (không seigaiha), bọt bờ, cát ướt, vách đá mực, ghềnh, thuyền đắm, cọc đáy, điểm nhấn, bóng gạch, ánh lửa/đèn in bằng vòng chấm nghệ (không quầng mịn), hốc cổng tối sau cửa, độ tối `toi` (chỉ nhân vào nền, ≥ 0,5). **Nhập WebP lossy q 0,9** (`kg_import.py` mục 3, APK ≤ 80 MB 07 §10; PNG gốc vẫn bảng 256 màu cho kiem_mau) — các lớp khác của phòng giữ lossless |
| `dao_cu.png` + `manh[]` | Các MẢNH đạo cụ cao cắt từ chính lớp nền (đỉnh đá, vách, cột, thuyền, cọc, cột chim Lạc...) chỉ ở chỗ có thể chồng lên nhân vật; trùng TỪNG PIXEL với `nen.png` (cắt từ ảnh nền đã lưu); KHÔNG có pixel nào trong khung cửa `cua.vung` (test). Mỗi mảnh: `vung` [x, y, w, h] trong tờ ghép, `vi_tri` px logic phòng (góc trên-trái), `y_sap` = (hàng ô + 1) · 16. View vẽ mảnh trong cùng lớp xếp theo y với nhân vật / quái / vật động (khoá xếp = `y_sap`; nhân vật = y chân) → nhân vật đi sau đá bị che, đi trước thì đè lên |
| `truoc.png` | Lớp TRƯỚC luôn trên cùng (lá dừa dọc vách / chĩa vào vách dày, khe giấy quanh lá để đọc được trên vách mực), **cắt theo hộp bao**: góc trên-trái tại **`truoc_goc`** px logic so với phòng (`scale` 0,25); đã cắt bỏ mọi ô không phải vách + 6 px logic → không che đạn (test); `truoc_thay` = tỉ lệ lọt khung nhìn 270 × 480 (test ≥ 0,3) |
| `trieu.png`, `trieu_bot.png` | Có ô `t`: cắt theo hộp bao chung, góc tại **`trieu_goc`** px logic phòng. Lớp bãi triều NGẬP (alpha = vùng) — `modulate.a` theo `props.tide_state` (khô 0 → ngập 1, rút dần); `trieu_bot` = vạch bọt báo trước (nhấp ~4 Hz trong WARN 1,0 s) |
| `phong.json` | `ti_le`, `goc`, `co`, tên lớp, `truoc_goc`, `trieu_goc`, **`cua`** {x, y = 16, `y_sap` = 17 (cửa vẽ TRÊN mảnh hàng 0), `vung` [x, y, w, h] khung cửa}, `manh[]`, `lua[]` (điểm lửa động: `x, y, co, loai` px logic → `vat_the/lua.png`), `dong[]` (điểm nhấn động: `bong_ngu_tinh` {vung}, `khoi_huong`/`nhang` {x, y} cho hạt khói, `lap_lanh_ngoc`), `san`, `toi`, `so_do` {luoi, diem_nhan} (bản sao sơ đồ lúc nướng — test so với data/phong: sơ đồ đổi mà chưa nướng lại thì ĐỎ), `diem_nhan_tu_sinh` (sơ đồ không có điểm nhấn chính → bộ nướng sinh theo seed), `chan_phu` (tỉ lệ ô `#` được hình khối phủ: cụm trong phòng ≥ 0,7, vách mép ≥ 0,5 — test), `vram_mb` (ước tính, nhập Lossless + mipmap), `bam_nguon` (băm sơ đồ + mã — chạy lại bỏ qua sơ đồ không đổi) |

Luật nướng (06 §0.3, THIET_KE_MAN §3.5): cụm `#` trong phòng → ghềnh đá 3/4 chân hữu cơ (mặt trên giấy, gạch bóng dưới-phải, mặt trước mực đục vân dọc)
hoặc theo `diem_nhan` đè lên cụm (`than_thuyen`/`mui_thuyen_gay` thân thuyền Đông Sơn bị cắn đôi, `mo_neo`, `san_ho_vong`, `ghenh_ha_bam`, `cot_da(_lon)`,
`ghe_lat_up`, `thach_nhu`, `da_hinh_ran`, `lo_ren`, `de_ren`); cụm dính vách mép nằm trong điểm nhấn khối được tách ra vẽ riêng. Vách mép = khối mực đặc, nét đục ngang trắng
dày gần mép thưa dần (như mockup), mép LỞM CHỞM (mảnh đẽo gãy góc + nhô thụt, lùi vào ô vách 0,75–9 px logic, ô vách nhô lùi ít hơn; không bao giờ lấn
ra sàn) + răng cưa Đông Sơn dọc mép gần vùng chơi + đá vụn chân vách. Mọi cụm `#` (cả `thach_nhu`, cột đèn Miếu) có đế khối 3/4 phủ đúng ô va chạm. `~` có bọt bờ tự động; `b`/`B` giữa nước = nước (như `Grid._water_point`).
Điểm nhấn thấp/trang trí: `cau_da`, `cau_tau`, `dam_ngoc_trai`, `vung_sao_bien`, `xoay_nuoc`, `vet_rang`, `coc_day_gay`, `luoi_rach`, `tia_sang`,
`cot_khoi_huong`, `am_da` (Miếu trên ô `M`), `dang_day` (cờ trên cọc), `vach_da_lo`; loại lạ → ghềnh. Trang trí thuần không viền, in mờ ("có viền = có luật").

### Vật tương tác, cửa, lửa — `vat_the/` (HD, `ti_le` 0,25; neo `chan_px` = giữa đáy ô, xếp theo y như quái)

| File | Khung (px) | Hoạt cảnh → trạng thái lõi (API §16) |
|---|---|---|
| `vo_sanh.png` | 96 × 112 × 4 | `hp3` `hp2` `hp1` theo `props.hp`; `vo` = mảnh vỡ dưới đất sau `prop_broken` |
| `vo_dau.png` | 96 × 144 × 5 | `hp2` `hp1`; `chay` [2, 3] 8 fps khi `props.fuse > 0` (vòng đỏ r 28 là Telegraph của lõi); `no` = vết cháy sau `prop_exploded` |
| `so_tai_tuong.png` | 112 × 96 × 4 | `khep` `he` `mo` (có ngọc) `mo_het_ngoc` theo `props.clam_state` + `clam_used` |
| `luoi.png` | 64 × 64, 16 × 2 | ô = mặt nạ láng giềng (1 B, 2 Đ, 4 N, 8 T) + 16 × (0 nguyên / 1 rách); phủ đúng ô `n`, lớp sàn |
| `cua_trong.png` | 320 × 224 × 4 | cửa trống đồng 14 cánh: `dong`, `sang` [1, 2], `mo` [3]; `chan_px` = giữa đáy 3 ô `D` (cột bất kỳ) — **thay `tiles/cua_dong.png`** |
| `lua.png` | 96 × 144 × 4 | lửa nhấp 8 fps tại `phong.json › lua[]` (× `co`) |
| `bong_ngu_tinh.png` | 256 × 1024 | bóng Ngư Tinh dưới nước, đầu lên trên, alpha sẵn ~0,4 — `dong[bong_ngu_tinh]` |
| `mieu.png` | 128 × 128 × 2 | Miếu Bà (am đá mái thuyền, bát hương, nhang `nhang` [0, 1] 2 fps); `chan_px` = giữa đáy khối 2 × 2 ô `M`; `neo_khoi_px` |
| `den_da.png` | 64 × 128 × 2 | cột đèn đá + lửa `lua` [0, 1] 4 fps; `chan_px` = giữa đáy ô `#` đứng riêng của Miếu |

`mieu.png`, `den_da.png` (HD từ 19/10, `kgd_vat_the`; thay tờ pixel của `vat_the.py`, đã bỏ khỏi `NHOM_D2`) chỉ dùng ở đường dự phòng (sơ đồ Miếu chưa nướng): Miếu, đèn đá, cột chim Lạc cạnh cửa đã nướng vào nền `chung_mieu`.

### Giao diện HD — `ui/` (ghi đè đúng tên tờ pixel cũ; chữ KHÔNG nằm trong ảnh — F viết bằng Be Vietnam Pro / phông số viền)

| File | Khung (px) | Nội dung |
|---|---|---|
| `the_ky_nang.png` | 880 × 312 × 4 hàng | thẻ mockup_the: `thuong`, `quy`, `than`, `than_lap_lanh` (luân phiên 2–3 Hz: nhũ lấp lánh, không quầng). Vùng `_px`: `o_the_px`, `o_bieu_tuong_px` (ô 128 → 272 px), `vung_ten_px`, `vung_mo_ta_px`, `o_hanh_px`, `vung_chan_px`, `o_nhan_px[bac]` (mộc nhãn bậc trống chữ), cỡ/màu chữ gợi ý |
| `bieu_tuong_ky_nang.png` | 128 × 128, 8 × 5 | thứ tự cố định `chi_so` (như bản pixel); **M2 (luồng D): đủ 40 ô** — 30 kỹ năng + 5 Song Kỹ + 5 Thần khí (`da_ve`) theo luật bang_bieu_tuong; Thần khí mới: Chiêng Đồng (chiêng treo núm giữa), Lông Chim Lạc, Ngọc Biển Đông |
| `bieu_tuong_vu_khi.png` | 128 × 128 × 2 | `thu_tu` = lao_dong, no_dong (Lò Đúc, chọn vũ khí 05 §4.3): đĩa giấy ố vành mực + hình đồng nghệ (M2, luồng D) |
| `bieu_tuong_hanh.png` | 64 × 64 × 6 | kim, thuy, moc, hoa, tho, tr |
| `bieu_tuong_hoi_mau.png` | 128 × 128 | thẻ Hồi máu ở Miếu (thay `fx/the_hoi_mau.png`) |
| `hud_dai.png` | 1440 × 176 | xà mực mép răng cưa (mockup_tran); đáy răng cưa ở y = safe_top + 44 px logic, cắt ngang theo màn |
| `thanh.png` | `vung{}` | `khung` 9-slice lề 20, `ruot_mau` (son), `ruot_long_khi` (chàm), `ruot_trum`, `moc_pha` (mốc nghệ) |
| `hud.png` | 128 × 128 × 4 | `rong_nho`, `chuong_1`, `tim`, `long_khi` |
| `tien.png` | 48 × 48 × 2 | `vo_so` (ốc tiền), `ngoc_trai` |
| `nut_nho.png` | 96 × 96 × 5 | nút con dấu tròn: `banh_rang`, `ba_vach`, `quay_lai`, `dong`, `cham_do` |
| `nut.png` | 160 × 112 × 3 | nút chữ nhật 9-slice lề 28: `thuong`, `nhan`, `ky_quay` (Đổi thẻ) |
| `bang_tieu_de.png` | 384 × 96 | dải tiêu đề 9-slice (thoi + gạch nghệ) |
| `khung_9.png` | 96 × 96 × 3 | khung 9-slice lề 32: thuong / quy / than |
| `num_can.png` | 64 × 64 | núm cần (alpha 0,45) |
| `banh_xe_ngu_hanh.png` | 512 × 512 × 6 | `nen` + 5 lớp sáng hành (`tam_hanh_px`): vòng tương sinh Hỏa→Thổ→Kim→Thủy→Mộc, sao tương khắc nét đứt |
| `dau_trien.png` | 256 × 256 × 2 | dấu triện son `vuong` (chim Lạc), `tron` (sao 14 cánh) |
| `tia_nen.png` | 512 × 512 | tia nghệ sau màn chọn thẻ (alpha 0,16) |

### Phông số vector có viền — `phong/so_vien.*`

`so_vien.ttf` (Be Vietnam Pro Bold, nhập **MSDF**, `msdf_pixel_range` 16) + `LabelSettings`: `so_vien_thuong.tres` (12 px, trắng điệp, viền mực 3),
`so_vien_chi_mang.tres` (18 px, viền 4 + bóng), `so_vien_vang.tres` (9 px nghệ — "Cháy", "Né!"), `so_vien_hud.tres` (10 px). Cỡ là px logic. Thay `phong/so.fnt`.

## Tờ HD M2 (20/10/2026) — màn meta, Làng, Chợ (luồng D phần UI, gọi tắt D2)

Mã: `tools/sinh_hinh/kgd_man.py [lang mat_trong lo_duc cho ket_qua chon_chuong thu_tich khoi_dong chung]`; ảnh xem thử dựng bằng chính các tờ +
chữ Be Vietnam Pro theo bố cục 05 §4 (gợi ý vị trí / cỡ chữ cho F): `python3 tools/sinh_hinh/kgd_xem_man.py` → `tools/out/man_xem_<man>.png` (100%) +
`_33.png`, `man_xem_tong.png`. Test: `tests/test_hinh_man.gd`. Mọi tờ `ti_le` 0,25 (trừ ghi khác), toạ độ trong `khung_hinh.json` bằng px texture.
Không chữ trong ảnh, trừ màn khởi động (boot splash không chạy code).
Tham số nhập `ui/man/*` (APK 07 §10): `python3 tools/sinh_hinh/kgd_man.py --nhap` (tat_ca.py gọi ngay sau `kg_import`) — **tắt mipmap** (màn vẽ 1 : 1), tờ kín alpha (lang_nen, lo_duc_nen, man_nen, khoi_dong*) VRAM ETC2 RGB 4 bit/px (`high_quality=false`), tờ có alpha ASTC 4×4. Texture ui/man trên điện thoại ≈ 41 → 24 MB.

| File | Nội dung, cách dùng |
|---|---|
| `ui/man/lang_nen.png` | Cảnh Làng ven biển 1216 × 2496 (như nen_phong): biển khắc sóng Đông Sơn, chân trời có mặt trời trống đồng + chim Lạc + thuyền xa, bến + cầu tàu, đường đất nện, nhà nền, giàn phơi cá, lưới, dừa, bếp lửa sân giữa, lá dừa hai góc. Căn giữa ngang (`goc_man_px`), **đáy tờ = đáy màn** (màn ngắn cắt trời). `lq_chan_px` chỗ Long Quân đứng; `lua_px` lửa bếp (vat_the/lua.png); `khoi_px` khói lò; `dai_o_duoi_px` dải lưới ô của F |
| `ui/man/lang_nha.png` | 4 nhà bấm được × `mo` / `khoa` (cửa liếp cài then + gạch mực, 05 §7.2) / `sang` (viền nghệ khi chạm): `chon_chuong` = thuyền Đông Sơn ở bến (LÊN ĐƯỜNG), `mat_trong` = đình mái yên ngựa treo mặt trống nhũ, `lo_duc` = lán lò đúc, `thu_tich` = nhà sàn giá thẻ tre. Mỗi nhà: `vi_tri_px` (vẽ đè đúng chỗ trên lang_nen), `vung_cham_px`, `bien_px`, `cham_do_px` |
| `ui/man/lang_bien.png` | biển gỗ treo tên nhà, 9-slice, `vung_chu_px` |
| `ui/man/lang_dai.png`, `lang_o.png` | dải giấy đáy (mép xé + vòng tiếp tuyến) + 5 ô menu 48 logic: `thanh_tuu`, `trang_phuc`, `thu_thach`, `ruong`, `cua_hang` |
| `ui/man/man_nen.png` | nền chung màn meta (×2, `ti_le` 0,5): biển chàm khắc + mực loang góc (như phông mockup_the) |
| `ui/man/mat_trong.png` | Mặt Trống Đồng 1024² (256 logic): 4 vòng hoa văn Đông Sơn (vòng tiếp tuyến · chim Lạc bay · người đội lông chim · tia mặt trời), sao 14 cánh, 28 hốc ô; `o[id].tam_px` + `vong` theo 04 §3 |
| `ui/man/mat_trong_o.png` | ô 128: `khoa`, `du_tien` (vòng nghệ đứt), `dang_chon` (răng cưa nghệ), `cap_1..3` (vạch nhũ), `phac_<id>` (chưa khắc: nét đồng mờ), `khac_<id>` (đã khắc: lòng nhũ lấp lánh + hình khắc) cho 28 id |
| `ui/man/mat_trong_phu.png` | ×2 (`ti_le` 0,5): `vong_1..4_khoa` (vành tối + gạch của vòng chưa mở), `mat_troi_sang` (đủ 28 ô) |
| `ui/man/lo_duc_nen.png`, `lo_duc.png`, `vu_khi_lon.png` | nửa trên Lò Đúc (hang, lò vòm miệng nhũ, nồi rót đồng, khuôn, bễ, đe, giá vũ khí; `lua_px`, `mieng_lo_px`); thẻ vũ khí `thuong` / `dang_chon` / `khoa`; hình vũ khí lớn 128 logic `<id>_mo` / `<id>_khoa` cho lao_dong, no_dong, riu_xeo, long_chau |
| `ui/man/cho.png`, `cho_ong_lao.png`, `nhan_vat/ong_lao_chai.png` | Chợ: mẹt `met` / `met_het_tien` / `met_da_mua` (triện), hình món `ky_nang_quy` `hoi_mau` `doi_the` `than_khi`, `vung.the_gia` / `vung.bong_thoai` 9-slice; chân dung Ông Lão 128 logic; sprite trong phòng 2 khung (`ngoi`, `rit_dieu`), `chan_px` |
| `ui/man/ket_qua.png` | `bang_thang` (vải chàm vành nhũ + mặt trống), `bang_thua` (giấy son xé, mực loang), `to_giay` 9-slice lề 64 (dùng chung Chợ, Thư Tịch), `vach_chia` |
| `ui/man/hoi_sinh.png` | tranh Hồi sinh 204 × 160 logic (khung 816 × 640, **3 khung xếp dọc**, `cot` 1 `hang` 3 — đổi 20/10 04:50 từ lưới 2 × 2 1024² để bớt APK; `tam_px` (408, 464)): Long Quân quỳ gục giữa nước chàm dâng, 3 khung gợn 4 fps |
| `ui/man/chon_chuong.png`, `chon_chuong_phu.png` | thẻ chương 160 × 240 logic × 3 (+ `_khoa`): giấy theo chương, chương 1 ghép Ngư Tinh THẬT từ `trum/ngu_tinh.png`, 2–3 bóng mực Hồ Tinh / Mộc Tinh; công tắc Thường / Ác Mộng, dấu ✓ |
| `ui/man/thu_tich.png` | trang giấy 9-slice gáy khâu, `o_mo` / `o_chua_mo` / `o_moi`, 5 dải lụa nhóm, `khung_tranh` (lòng trong suốt — cũng cho tranh truyện), nhãn nguồn `nhan_tuong_truyen` / `nhan_khao_co` / `nhan_sang_tao` |
| `ui/man/khoi_dong.png`, `khoi_dong_trong.png` | 1080 × 2400 giấy dó + triện son "LẠC LONG QUÂN" + "Trừ Yêu" (+ "đang in…" ở bản boot splash); nền `#EEE3C8` |

Nền phòng M2 (`kgd_phong.py`): điểm nhấn mới `lo_ren` = **lò gạch lớn** phủ kín khối ô (còn ấm ở c1_12, nguội ở c1_tru — miệng quay về ô `L`
bên cạnh; lửa pha 3 là sprite `vat_the/lo_ren.png` của luồng D), `de_ren` (bệ đá + đe), `dong_xi` (đống xỉ + máng tôi), `kien_hang` (cụm `#` ≤ 6 ô
nằm trên `cau_tau` tự thành bao cói), `sap_cho` (sạp Chợ trên ô `C` — từ 20/10 04:50 là **vật nổi** xếp theo y: sạp tre thấp, chiếu sọc son, 3 thúng 3/4, mẹt ngọc, nón, vò mắm, sào phơi cá khô + cờ son; Ông Lão Chài là sprite riêng), `song_lon` (ngọn sóng khắc gỗ lớn trên biển), phòng `loai: "trum"` thêm bãi
kể chuyện (xương cá, xác thuyền, vết răng, bếp tàn). **Lá dừa (lớp trước) và sắc giấy chương nay in thẳng vào `nen.png`** (`NUONG_TRUOC`;
`phong.json › truoc` rỗng, `truoc_da_nuong`, `giay_da_nuong`, `giay_nhan`) — tồn M1 "bớt lớp vẽ". Lá dừa không đặt / bị cắt quanh điểm nhấn khối LIỀN vách ngoài (lò rèn c1_12 trước đây bị tàu lá che miệng lò).

## Tờ cũ (pixel M0b/M1) còn lại — chỉ dự phòng

`bang_mau.png` (32 màu bảng cũ), `tiles/c1_tiles.png` (khi sơ đồ chưa có `nen_phong/<id>`), `tiles/cua_dong.png`,
`tranh/t2_ba_khuc.png`, `phong/so.*` (`fx/the_hoi_mau.png` đã xoá 19/10 — thẻ Hồi máu dùng `ui/bieu_tuong_hoi_mau.png`): lọc Nearest, toạ độ = px (không có `ti_le`). Phông `phong/BeVietnamPro-*.ttf` (SIL OFL 1.1, `OFL.txt`).

## Màu và kiểm màu

- Màu đạn địch (`#FF3C8E`, `#B8FF2E`, quầng `#FFE3F0`) chỉ có trong `dan/dan_dich_*.png`; `kiem_mau.py` báo lỗi nếu xuất hiện ở chỗ khác.
- Lõi đạn so với `kg_mau.BANG` + mọi pixel asset sàn đấu (mọi thư mục trừ `ui ui_hd tranh store thu_tich am phong`, kể cả `fx/`)
  + viền/khe Tinh Anh (son, trắng điệp), cả sau Ác Mộng (`c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), 0.3) * #6E7FB0`) → ≥ 20.
  Khoảng cách **mặc định = ΔE00 thuần** (06 §2). `--san-de76` bật luật nới D đề xuất max(ΔE00, 0,3 × ΔE76) (CIEDE2000 gãy với cặp gần
  đối sắc mà một màu gần xám) — chưa chốt, chỉ để so; khi bật báo cáo liệt kê "chỉ đạt nhờ sàn ΔE76". `tat_ca.py` in đậm về mực vài pixel
  pha mép quá gần lõi (`kg_khung.giu_cach_dan`).
- Tách nền (HUONG §6.1): mọi màu nền sàn đấu (`kg_mau.NEN_SAN_DAU` + pixel `tiles/`, `nen_phong/`) tách khỏi đạn bằng vành mực HOẶC quầng
  điệp: max(ΔE(MUC, nền), ΔE(quầng, nền)) ≥ 20.
- Kết quả 19/10 16:05 (ΔE00 thuần, mặc định): lõi A gần nhất 20,5 (`nen_phong/c1_01/trieu.png`, `long_quan.png`), sau Ác Mộng ≥ 23,3;
  lõi B gần nhất 21,3 (`fx/no.png`, nhũ sáng); tách nền ≥ 34,4; lõi A – lõi B 86,4; son (Tinh Anh) cách lõi A 26,9 — ĐẠT.
