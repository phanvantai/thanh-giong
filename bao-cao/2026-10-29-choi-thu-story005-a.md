# Chơi thử story-005 (chương 2 "Long Biên (đêm)") — người chơi A (29/10/2026)

Người chơi: agent chơi thử độc lập (không viết mã), cùng vai các lượt story 001 (`bao-cao/2026-10-28-choi-thu-story001-a4.md`): người
20 tuổi chơi giải trí. Chấm theo tiêu chí 7 của `production/epics/lac-long-quan-tru-yeu/story-005-chuong-2.md`.

**Máy: Pixel 3 thật qua USB (Android 12, 1080 × 2160).** Build + cài APK từ HEAD `f42c12a` một lần (`pixel3.sh choi`, export 42 s,
APK 203 MB bản debug), các lần sau dùng `chay`. Không mở cửa sổ Godot trên Mac (chỉ chạy `--headless` để tra sơ đồ phòng theo seed và
đếm cột nước, xem mục "Lỗi" 1). Giữ máy bằng `giu nguoi-a 60` (nhận máy lúc 00:56 sau khi người chơi B trả), trả bằng `tha nguoi-a`.
Lúc nhận máy: CPU 60 °C, **`throttle=3`** (máy nóng từ lượt trước) — thời gian tải bên dưới đo trong điều kiện này.
Chạm tay = `adb input` từng lệnh (trễ ≈ 0,4 s mỗi lệnh, cộng ≈ 1–2 s để chụp và xem ảnh) — né "theo phản xạ" gần như không làm được,
nên phần chơi tay chủ yếu là đi lại, đứng tự đánh và né theo nhịp. Không nghe được tiếng (chấm tiếng qua dòng `AM` trong log), không đo rung.
Ảnh: `bao-cao/anh-2026-10-29-choi-thu-story005-a/` (12 ảnh). Video và kịch bản của mình nằm trong scratchpad, không đưa vào repo.

## Đã chơi những gì

| Lượt | Cờ (đều có `--ngon-ngu=vi`) | Nội dung |
|---|---|---|
| 1 | `--chuong=2 --ho-so=vong1_day --het-sau=0 --seed=1` | **Chơi tay** phòng 1 → 4 (Đường Làng Đêm, Cầu Tre, Đầm Sương, Rừng Tre): Cáo Lửa, Dơi Đêm, Ma Trơi. |
| 2 | như trên + `--tu-dong=trung_binh`, quay 3 × 180 s | Bot cả lượt từ phòng 1: **hạ Cáo Ba Đuôi** (phòng 10, ~40 s, Hóa Rồng kết liễu), Miếu, phòng 12–16, **chết ở phòng 17** lúc 6:37. |
| 3 | `--phong=20 --the-tu-dong --ho-so=vong1_day --tu-dong=gioi --seed=3`, quay 175 s | Bot giỏi hạ Hồ Tinh đủ 3 pha (2:27, không mất máu). |
| 4 | kịch bản `trum_ho_tinh.txt` (cờ docs/TESTING.md) | Ảnh pha 2 sạch; mọi dòng `KIỂM` đúng; `kiem_doc_duoc.py --ho-tinh` **ĐẠT** (215 px lửa cáo trên lưng bản thật, 0 px ở 2 bản giả). |
| 5 | `--phong=20 --the-tu-dong --ho-so=vong1_day --seed=8` | **Chơi tay Hồ Tinh** (18 thẻ tự chọn): tới pha 2, thấy bản thật có lửa cáo; **thua ở 1:39** (mưa lửa). |
| 6 | `--phong=3 --seed=4 --do-kho=ac_mong --bat-tu` | Ác Mộng phòng Đầm Sương (`c2_06`), tay bước vào **bẫy kẹp**. |
| 7 | kịch bản `cong_lang.txt` `--seed=7 --chuong=2 --phong=4 --bat-tu` | **Cống làng** vỡ → ruộng ngập; mọi dòng `KIỂM` đúng (`toc_danh:1.20`, quái chậm 2/2 rồi 1/1). Chụp lại bằng chứng. |
| 8 | `--phong=19 --seed=1 --vu-khi=riu_xeo --the-tu-dong --tu-dong=trung_binh --bat-tu` | **Bãi Lau** (`c2_09`): đèn dầu nổ → **lau cháy lan**; **Rìu Xéo**; qua phòng 20. |
| 9 | `--phong=3 --seed=6 --vu-khi=riu_xeo --bat-tu` | Cửa Hang (`c2_04`) có **lồng chim**; xem Rìu Xéo bay vòng cung rồi về. |
| 10 | `--phong=10 --the-tu-dong --do-kho=ac_mong --tu-dong=trung_binh --seed=2` | **Cáo Ba Đuôi Ác Mộng** (đòn D: 8 viên tỏa tròn sau cú vồ). |
| 11 | `--lang --ho-so=day_du`, rồi `--phong=19 --seed=1 --tu-dong=gioi --bat-tu` (không `--ho-so`) → Về Làng | Làng, Thư Tịch (trang Rìu Xéo; sau lượt: Cáo Lửa, Ma Trơi, Dơi Đêm), Bỏ lượt. |

Log: **0 `SCRIPT ERROR` / `E/godot`**, không crash, không ANR trong mọi lần chạy.

## Tiêu chí 7: thấy gì

| Mục | Thấy không | Nhận xét người chơi | Ảnh |
|---|---|---|---|
| 5 quái mới | **Có cả 5.** Cáo Lửa (bầy 2–3, lao), Dơi Đêm, Ma Trơi (mờ đi, vòng xanh, hiện ra bắn quạt), Hồ Ly (bóng giả), Yêu Binh có khiên. | Hình rõ, mỗi con một dáng, nhìn là phân biệt được. Ma Trơi xanh nổi trên nền tím. Yêu Binh 2 con đứng cạnh khiên trông hơi giống nhau với Hồ Ly ở khung nhỏ. | `01`, `03` |
| Cáo Ba Đuôi (phòng 10) | **Có.** Phân thân (2 con cáo), vồ chéo có vạch đỏ, lửa cáo đuổi. Bot trung bình hạ trong ~40 s, máu 79 → 18 rồi Hóa Rồng "quật Cáo Ba Đuôi giữa sóng". | Trận trùm phụ có nhịp tốt và cái kết rồng đã tay. Bản giả không có lửa ở chóp đuôi — ở khung nhỏ khó thấy, nhưng chơi thì bắn trúng cái nào cũng được nên không sao. | `02` |
| Hồ Tinh pha 1 (lửa cáo, vuốt, vồ) | **Có.** | Đạn hồng đọc tốt. | — |
| Hồ Tinh pha 2 (3 bóng người, tìm bản thật qua lửa cáo trên lưng) | **Có.** Ảnh kịch bản: bản thật ở góc dưới trái có 3 lưỡi lửa cam trên lưng, 2 bản giả trắng trơn. Chơi tay: tới lúc mình nhìn thì tự ngắm đã bắn tan 2 bản giả, còn bản thật có lửa cáo rất rõ. | **Đọc được** — đây là phần mình thích nhất về hình. Nhưng tự ngắm bắn bản gần nhất nên bản giả thường tan trước khi mình kịp đi tới bản thật (mỗi bản giả tan hồi cho Hồ Tinh 1% + nổ 4 viên) — người chơi một ngón không chọn được. | `05`, `06` |
| Mưa lửa (E) | **Có.** 6 vòng đỏ quanh người, 0,8 s. | Rõ, nhưng với trễ adb mình không thoát kịp. Một vòng rơi ngoài sàn (dưới tường đáy). | — |
| Hồ Tinh pha 3 — nước dâng | **Dải chữ "Long Quân dâng nước phá hang!" có. Nước thì KHÔNG thấy** ở cả 3 lần xem trên Pixel 3 (bot giỏi, bot `--phong=19`, ảnh tay). Hai mép trái/phải vẫn là sàn đá như cũ. Headless trên Mac cùng seed: `kiem ho_tinh` báo `nuoc:1` → `nuoc:3` — lõi có ngập, chỉ là không vẽ. | Mình bị chậm 25% mà không biết vì sao; trùm "chậm 40%, nhận thêm 20%" cũng không có gì để nhìn. Cơ chế đặc trưng của trận cuối chương mất hẳn. Lỗi 1. | `07` |
| Cơ chế phòng: cống làng | **Có.** Cống vỡ → ruộng ngập xanh nhạt, quái lội ruộng chậm. | Đẹp và dễ hiểu khi đã ngập. Nhưng lúc chưa vỡ, cửa cống chỉ là một ô nhỏ ở mép ao — không có gì gợi ý "bắn vào đây"; người chơi thường sẽ không biết là bắn được. | `04` |
| Bẫy kẹp | **Có** (bước vào → bẫy biến thành sàn). | Bẫy là một vòng răng nhỏ màu nâu, ở Ác Mộng trông giống vỏ sò rơi; dễ tưởng là đồ nhặt. Lỗi 4. | `08` |
| Lau cháy | **Có.** Đèn dầu nổ → ô lau cháy lan chéo, ô sắp cháy có khung đỏ đứt nét, cháy xong còn gốc đen. | Rất đọc được, nhìn là biết né. | `03` |
| Lồng chim | **Thấy lồng** (Cửa Hang) | Không thấy rõ lúc thả chim / +8 Long Khí (khung quay nhỏ). Chưa chấm. | — |
| Rìu Xéo | **Có.** Rìu vàng bay vòng cung rồi về tay, số 23/12. Trang Thư Tịch "Rìu Xéo" (theo khảo cổ, rìu Đông Sơn). | Bay vòng nhìn vui; chưa đủ thời gian tay để chấm cảm giác so với Lao. | `03` |
| Ác Mộng | **Có** ở phòng Đầm Sương và trận Cáo Ba Đuôi: màu tím xanh nhạt đi, dải đáy xám; đạn hồng vẫn nổi. Đòn D (8 viên tỏa tròn sau cú vồ) có. | Đọc được, khác hẳn Thường. | `08`, `09` |
| Nhạc chương 2 | Không nghe được. Log: `nh_c2` từ t = 0, đổi `nh_lang` ở phòng Chợ/Miếu rồi về `nh_c2`; trận Hồ Tinh `nh_trum` + `sfx_trum_gam`. | — | — |
| Thư Tịch chương 2 | **Có**: sau một lượt chương 2, Quái 5/15 mở Cáo Lửa, Ma Trơi, Dơi Đêm (trang Ma Trơi "Sáng tạo của game", có mẹo né vòng xanh). Hồ Ly, Yêu Binh chưa mở dù đã gặp/hạ trong lượt; **trang Hồ Tinh không mở dù đã THẮNG** (Trùm 1/3 vẫn chỉ là Ngư Tinh). | Trang viết hay, có mẹo chơi. Xem lỗi 6. | `11` |
| Tranh t3 / t4 | **Không thấy.** t3 (`truoc_chuong_2`) không hiện vì mình vào chương 2 bằng cờ, và lượt chọn chương ở Làng bị chặn bởi lỗi 3. t4 (`thang_chuong_2`) **không hiện** khi thắng Hồ Tinh (màn THẮNG → Về Làng, không có tranh) — có thể do vào bằng `--phong=20`. | KHÔNG ĐÁNH GIÁ được trong lượt này. | — |

## Điểm (phiếu docs/07 §9.7)

| Mục | Điểm | Lý do |
|---|---|---|
| **Đã tay** | **7** | Phản hồi đủ: số nổi, khung đỏ chí mạng, "Né!", Hóa Rồng có dải "quật Cáo Ba Đuôi / Hồ Tinh giữa sóng", lau cháy, cống vỡ, Rìu Xéo bay vòng. Cáo Ba Đuôi là trận đã tay nhất buổi. Chưa 8: phòng 1–4 với `vong1_day` đứng yên vẫn sạch trong 5–10 s (gần như không cần làm gì); trận Hồ Tinh mất cao trào ở pha 3 vì không thấy nước; giáo/tia vàng của người chơi phủ kín màn khi nhiều thẻ Kim. Không chấm được rung, tiếng, ngón thật. |
| **Đọc được** | **6** | Tốt: lửa cáo trên lưng bản thật (công cụ ĐẠT, mắt thường cũng thấy), Ác Mộng giữ đạn hồng/chanh nổi, lau cháy, vòng mưa lửa, vạch vồ. Trừ: **nước dâng pha 3 không vẽ** (cơ chế chính của trùm cuối chương vô hình), ô `n` chậm của Đầm Sương trông như bóng của ao, bẫy kẹp giống đồ nhặt, cửa cống không gợi ý bắn được. Tiêu chí 7 điểm là "mọi vạch báo trước đọc được ở mọi cảnh" — vùng nước pha 3 thì không. |
| **Công bằng khi chết** | **6** | Màn THUA nói đúng trùm/quái và đòn, nhưng: in **mã thô** trong ngoặc "Yêu Binh Khiên (dam_giao)", "Hồ Tinh (mua_lua)"; mẹo dưới mưa lửa lại là "Vạch đỏ sáng trắng là đòn ra ngay" — mưa lửa là **vòng đỏ**, không phải vạch, nên mẹo không khớp đòn. Phòng 3 (Đầm Sương) tay mình mất 35 máu trong vài giây mà không chỉ được viên nào. Trận Hồ Tinh tay: 12 cú trúng trong 99 s — phần lớn do trễ adb, mình nhận lỗi; nhưng ở pha 3 chậm 25% vì nước vô hình thì không phải lỗi người chơi. |

**Kết luận theo §9.7: CHƯA ĐẠT** — 7 / 6 / 6, hai mục < 7; **0 lỗi chặn** (lỗi 1 mình xếp "thường", sát mức chặn).
Chưa đánh giá: tiếng thật, rung, tranh t3/t4, lồng chim, cảm giác Rìu Xéo bằng tay.

**Nhịp phòng (bot trung bình, `vong1_day`, seed 1):** phòng 1–4 mỗi phòng ≈ 8–15 s; Miếu nhanh; phòng 6–9 ≈ 20–30 s, đổi cảnh tốt
(cầu tre → đầm sương → rừng tre → hang thạch nhũ → lò gạch → cửa hang); vào Cáo Ba Đuôi ≈ 3:00, hạ sau ≈ 40 s; phòng 12 ≈ 41 s,
13 ≈ 41 s, 14 ≈ 23 s, 16 ≈ 31 s; chết phòng 17 lúc 6:37 (91 quái hạ). Từ phòng 12 mọi quái là tinh anh (log `sfx_tinh_anh_chet` 33 lần,
`sfx_quai_chet` 17) — phòng sau dài và đông, nhịp chậm lại rõ.

**Độ khó cảm nhận:** nửa đầu (phòng 1–9) **quá dễ** với `vong1_day` — đứng yên cũng qua, chơi tay phòng 1–2 chỉ mất 4–5 máu; nửa sau
(từ phòng 12, cấp quái ≥ 2) **dốc đứng**: bot trung bình 60 → 30 máu mỗi phòng và chết ở phòng 17, khớp mục tiêu thắng chương 2 25–35%.
Hồ Tinh: bot giỏi 18 thẻ thắng không mất máu (2:27); tay mình (18 thẻ, trễ adb) thua ở 1:39. Bước nhảy giữa phòng 9 và 12 lớn hơn
cảm giác "lên dần".

## Danh sách lỗi

| # | Mức | Lỗi | Gợi ý sửa | Ảnh |
|---|---|---|---|---|
| 1 | **thường** (sát chặn) | **Hồ Tinh pha 3: nước dâng không hiện trên màn.** Dải chữ có, lõi có ngập (headless `kiem ho_tinh` `nuoc:1 → 3`; `ho_tinh.gd::_flood` đổi ô thành `SHALLOW`), nhưng 2 mép trái/phải trên Pixel 3 vẫn là sàn đá suốt pha 3 (3 lần xem). Người chơi chậm 25% không rõ vì sao. | Cho lớp vẽ sàn đọc `grid.version` và vẽ lại ô `SHALLOW` mới (như ruộng ngập của cống làng: lớp nước xanh nhạt + bọt viền), có báo trước 0,5 s cho cột sắp ngập. Thêm `anh` vào `trum_ho_tinh.txt` ở pha 3 để kiểm. | `07` |
| 2 | thường | Màn THUA in **mã đòn thô**: "Yêu Binh Khiên (dam_giao)", "Hồ Tinh (mua_lua)". Mẹo dưới mưa lửa ("Vạch đỏ sáng trắng…") không khớp đòn (vòng đỏ). | Dịch mã đòn sang tên ("đâm giáo", "mưa lửa") hoặc bỏ ngoặc; mẹo theo từng đòn: mưa lửa → "Sáu vòng đỏ rơi quanh bạn — chạy ra khỏi vòng ngay khi thấy". | `10` |
| 3 | thường (cần xác nhận ở hồ sơ thật) | **Bỏ lượt không xóa lượt dở**: Làng hiện "Tiếp tục · Chương 2 · Phòng 4" (lượt từ kịch bản cống làng); Bỏ lượt → "Chắc chắn bỏ lượt" → màn BỎ LƯỢT → Về Làng → thẻ Tiếp tục **vẫn còn** (thử 2 lần), và "Lên đường" bị khóa ("Còn lượt dở: Tiếp tục hoặc Bỏ lượt trước"). Thấy ở thư mục hồ sơ kiểm thử `user://kiem_thu/`, có thể do lượt lưu mang cờ `--phong`/kịch bản; nếu xảy ra ở hồ sơ thật thì người chơi kẹt — sẽ là lỗi chặn. | Kiểm đường Bỏ lượt từ Làng xóa đúng file lượt lưu (cả khi lượt được tạo với cờ kiểm thử); thêm bước `kiem lang` sau Bỏ lượt trong `lang_luot.txt` với một lượt lưu chương 2. | `12` |
| 4 | nhỏ | Bẫy kẹp nhỏ, nâu, hình vòng răng — ở Ác Mộng giống vỏ sò rơi; ô `n` (chậm) ở Đầm Sương trông như bóng đổ của ao. | Bẫy: viền sáng/ngà 1 px + răng trắng, to hơn nửa ô; ô `n` chương 2: thêm họa tiết lưới/sậy rõ thay vì chỉ một mảng tối. | `08` |
| 5 | nhỏ | Cửa cống làng không gợi ý bắn được; người chơi chỉ phát hiện nếu tình cờ đứng sát. | Cống nhấp nháy/có vết nứt sau đòn đầu; mẹo lần đầu vào `c2_03`: "Bắn vỡ cống để ngập ruộng". | `04` |
| 6 | nhỏ (cần xác nhận) | Thư Tịch sau một lượt chương 2 đã gặp/hạ cả 5 quái + thắng Hồ Tinh: chỉ mở Cáo Lửa, Ma Trơi, Dơi Đêm; Hồ Ly, Yêu Binh, Hồ Tinh vẫn "?"; màn THẮNG không có dòng "Thư Tịch mới" và không hiện tranh t4. Lượt vào bằng `--phong=19`, nên có thể chỉ là cờ kiểm thử bỏ qua. | Kiểm điều kiện mở trang Hồ Ly / Yêu Binh / Hồ Tinh và tranh `thang_chuong_2` khi thắng bằng `--phong`; nếu cờ cố ý bỏ qua thì ghi vào docs/TESTING.md. | `11` |
| 7 | nhỏ | Phòng 1–9 chương 2 với `vong1_day` quá dễ (đứng yên sạch phòng 5–10 s), rồi dốc đứng từ phòng 12 (toàn tinh anh). | Cho phòng 6–9 một ít quái cấp 2 hoặc thêm đợt 2 ở phòng 8–9 để dốc lên dần; hoặc chấp nhận và ghi là ý đồ (04 §3). | `01` |
| 8 | nhỏ | Hồ Tinh pha 3 đứng yên ở mép trái trong nước (headless seed 1: `that:28,324` qua 4 lần kiểm cách nhau 8 s, ≈ 32 s). Trên Pixel 3 cũng thấy trùm ở góc dưới trái lúc pha 3. | Xem lại AI di chuyển của Hồ Tinh khi đứng trên ô nước (có thể bị kẹt với hệ số chậm 40% + cột đá). | `07` |
| 9 | nhỏ | Tải màn "đang in…" 6–11 s mỗi lần mở (máy `throttle=3`); APK debug 203 MB (story 001 ≈ 80 MB). | Đo lại khi máy nguội; xem tài nguyên chương 2 nào làm APK gấp 2,5 lần (07 §10: ≤ 80 MB bản phát hành). | — |
| 10 | nhỏ (công cụ) | `--chuong=2 --phong=N` với cùng seed cho **cùng một sơ đồ cho mọi N ≥ 3** (seed 3 → luôn `c2_03`, seed 4 → luôn `c2_06`, kiểm headless). Không ảnh hưởng người chơi, nhưng ai muốn xem phòng 6 / 8 khác nhau bằng cờ sẽ bị nhầm. | Rút sơ đồ theo đúng chỉ số phòng khi nhảy `--phong`, hoặc ghi rõ trong docs/TESTING.md. | — |

## Cái vui
- Cáo Ba Đuôi: phân thân, vồ có vạch, Hóa Rồng quật kết liễu — trận trùm phụ hay nhất từ đầu tới giờ.
- Tìm bản thật Hồ Tinh bằng lửa cáo trên lưng: nhìn là thấy, không cần đọc hướng dẫn.
- Lau cháy lan chéo có báo trước — đẹp và dễ hiểu.
- Trang Thư Tịch có mẹo chơi ngay trong lời kể (Ma Trơi: "thấy vòng xanh thì tránh xa").

## Cái bực
- Pha 3 Hồ Tinh: chữ báo nước dâng mà không thấy nước đâu.
- Màn thua in "(dam_giao)", "(mua_lua)".
- Bỏ lượt rồi vẫn bị bắt Tiếp tục.

## Ảnh

| File | Là gì |
|---|---|
| `01-phong4-ma-troi-doi-dem.jpg` | Chơi tay, phòng 4 Rừng Tre: 3 Ma Trơi + Dơi Đêm. |
| `02-cao-ba-duoi-phan-than.jpg` | Bot, Cáo Ba Đuôi phân thân (2 con cáo). |
| `03-bai-lau-chay-yeu-binh-khien-riu-xeo.jpg` | Bãi Lau: lau cháy lan chéo, Yêu Binh khiên, Ma Trơi, Cáo Lửa; người cầm Rìu Xéo. |
| `04-cong-lang-ruong-ngap.jpg` | Kịch bản cống làng: ruộng ngập, người đứng ruộng (`toc_danh:1.20`). |
| `05-ho-tinh-pha2-ba-bong-nguoi.jpg` | Kịch bản `trum_ho_tinh`: 3 bóng người, bản thật góc dưới trái có lửa cáo trên lưng. |
| `06-tay-ho-tinh-ban-that-lua-cao-8-mau.jpg` | Chơi tay: chỉ còn bản thật (lửa cáo rõ), máu mình 8/120. |
| `07-ho-tinh-pha3-khong-thay-nuoc-dang.jpg` | Pha 3 (1 đuôi): hai mép trái/phải không có nước (lỗi 1); trùm ở góc dưới trái. |
| `08-ac-mong-dam-suong-bay-kep.jpg` | Ác Mộng, Đầm Sương: bẫy kẹp nhỏ (giữa trái, phải dưới), ô `n` như bóng ao. |
| `09-ac-mong-cao-ba-duoi-vong-dan-D.jpg` | Cáo Ba Đuôi Ác Mộng: đòn D, vòng đạn hồng sau cú vồ. |
| `10-bot-thua-phong17-dam_giao.jpg` | Bot thua phòng 17: "Bị hạ bởi: Yêu Binh Khiên (dam_giao)". |
| `11-thu-tich-chuong2.jpg` | Thư Tịch sau lượt chương 2: Cáo Lửa, Ma Trơi, Dơi Đêm mở; Trùm 1/3. |
| `12-lang-bo-luot-van-con-tiep-tuc.jpg` | Làng sau Bỏ lượt hai lần: thẻ "Tiếp tục · Chương 2 · Phòng 4" vẫn còn (lỗi 3). |

## Bằng chứng chụp lại

`production/qa/evidence/story-005/co-che-c2/cong_lang_ruong.png` (+ `.json`) chụp lại trên Pixel 3 lúc 01:24 29/10 bằng
`tests/kich_ban/cong_lang.txt` `--seed=7 --chuong=2 --phong=4 --bat-tu --ngon-ngu=vi`: `so_do = c2_03`, `cong:3 nuoc:kho` →
`cong:vo nuoc:dang` → đứng ruộng `cham:2/2 toc_danh:1.20` → `cham:1/1 toc_danh:1.20`. `cong_lang_ngap.png` giữ bản 28/10.
