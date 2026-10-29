# Chơi thử trọn game (story 006 AC7) — người chơi A (29/10/2026)

Người chơi: agent chơi thử độc lập (không viết mã), vai người 20 tuổi chơi giải trí, như `bao-cao/2026-10-29-choi-thu-story005-a2.md`.
Chấm theo phiếu docs/07 §9.7 cho **cả game** (chương 1 → lời kết), có ghi chú từng chương.

**Máy: Pixel 3 thật qua USB (Android 12, 1080 × 2160).** Build + cài APK từ HEAD `358ac16` đúng một lần (`pixel3.sh choi --moi --menu`,
export 17 s, **APK debug 266 MB**), các lần sau chỉ `chay`. Không mở cửa sổ Godot nào trên Mac, không chạy Godot headless, không chạy bot mô phỏng.
Giữ máy `giu nguoi-a 90` lúc 14:47, trả `tha nguoi-a` lúc ~15:39. Lúc nhận máy CPU 38,6 °C, `throttle=0`.
Chạm tay là `adb input` từng lệnh: trễ ≈ 0,4 s mỗi lệnh, cộng 1–2 s chụp/xem ảnh và thời gian mình suy nghĩ giữa hai lệnh (game vẫn chạy) —
né theo phản xạ gần như không làm được, nên trận trùm chơi tay thua nhanh hơn người thật nhiều. Không nghe tiếng (đọc dòng `AM` trong log),
không đo rung. Video và log nằm trong scratchpad, không đưa vào repo. Ảnh: `bao-cao/anh-2026-10-29-choi-thu-tron-game-a/` (14 ảnh).

## Đã chơi những gì

| # | Cờ (đều `--ngon-ngu=vi` trừ lần 0) | Nội dung |
|---|---|---|
| 0 | `--moi --menu` (máy tiếng Anh) | Mở app lần đầu: tranh t1 **bằng tiếng Anh** ("Ashore", "over fifty trượng long") vì không cờ kiểm thử thì ngôn ngữ theo máy. Chạy lại bằng tiếng Việt. |
| 1 | `--moi --menu` | **Chơi tay đường người mới**: tranh t1 "Lên bờ" → phòng 0 Bãi Biển (kéo đi, thả tay tự đánh, thẻ Đa Tia, Cá Kiếm, Hóa Rồng, "Vào Biển Đông") → phòng 1–4 chương 1 → Tạm dừng › Bỏ lượt (2 bước) → màn BỎ LƯỢT (5:04, 27 quái, "Thư Tịch mới: Tôm Binh, Cá Kiếm, Ốc tiền, Ốc Mượn Hồn, Cua Đá") → **Làng**: mũi tên vàng nhấp nháy dưới Mặt Trống, Thư Tịch 7/30, Mặt Trống Đồng (chạm ô xem, Khắc). |
| 2 | `--tu-dong=trung_binh --seed=2 --het-sau=0 --toc=3` (hồ sơ trống) | Bot cả chương 1, quay 170 s: Miếu phòng 6, **Thuồng Luồng hạ** (Hóa Rồng "quật Thuồng Luồng giữa sóng"), **chết phòng 12 lúc 4:59**, "Sứa Lửa (nổ tỏa)". |
| 3 | `--phong=20 --the-tu-dong --het-sau=0 --seed=3 --ho-so=sau_c1` | **Chơi tay Ngư Tinh**: thua 1:12, "Ngư Tinh (sóng quét)" + "Vạch đỏ là đòn sắp tới — chạy khỏi vạch!". |
| 4 | như 3 + `--tu-dong=gioi --toc=2` | Bot giỏi hạ Ngư Tinh 3:45, không mất máu, có "Ngư Tinh nổi giận!". |
| 5 | `--lang --ho-so=vong1_day` → Lên đường → Chọn chương → thẻ II → VÀO | **Tranh t3 "Hang cáo"** hiện trước chương 2, có hình + "Tương truyền" → chơi tay phòng 1 Long Biên (sạch trong vài giây, không mất máu). |
| 6 | `--chuong=2 --tu-dong=gioi --seed=4 --het-sau=0 --toc=3 --ho-so=vong1_day` | Bot giỏi **thắng cả chương 2** 8:18 (Cáo Ba Đuôi phòng 10, Hồ Tinh 3 pha, nước dâng), 142 quái. |
| 7 | `--lang --het-sau=0 --ho-so=giua_game` → Chọn chương → thẻ III → VÀO | **Tranh t5 "Cây quỷ"** hiện đúng → vào lượt: **phòng trống, đứng hình** (lỗi chặn 1). Lặp lại 4 lần để khoanh vùng (bảng dưới). |
| 8 | `--chuong=3 --het-sau=0 --seed=11 --ho-so=<giua_game bỏ mt_khoi_dau>` | Hồ sơ mẫu chép ra `user://mau/` (đã xóa sau), chỉ bỏ ô Hành Trang → **chơi tay Rừng Thiêng phòng 1–2**: Nấm Độc (bào tử chanh, mây phấn tím), Ong Vò Vẽ (vạch húc đỏ đứt nét). Phòng 1 mất 44/120 máu trong 6 s đầu, phòng 2 mất thêm 29. |
| 9 | `--chuong=3 --tu-dong=trung_binh --seed=5 --het-sau=0 --toc=3 --ho-so=giua_game` | Bot trung bình (bot tự chọn Hành Trang nên không kẹt) **thắng chương 3 lúc 9:28**, 159 quái: Miếu phòng 5, Rết Tinh phòng 10 (Hóa Rồng "quật Rết Tinh giữa sóng"), Khỉ Ném + mây phấn phòng 12, rễ trồi phòng 16, khúc gỗ phòng 18, Mộc Tinh phòng 20. |
| 10 | `--chuong=3 --phong=10 --the-tu-dong --het-sau=0 --seed=4 --ho-so=<như 8>` | **Chơi tay Rết Tinh**: thua 0:29, "Rết Tinh (phun độc)" + mẹo 5 vạch. |
| 11 | `--chuong=3 --phong=20 --the-tu-dong --het-sau=0 --seed=5 --bat-tu --ho-so=chuong_3` | **Chơi tay Mộc Tinh tới thắng** (bất tử, lượt có lưu): gợi ý "Đánh đủ bốn trống đồng để phá giáp Mộc Tinh!", đi vòng 4 trống → "Phá giáp! 6 s" + Choáng, qua pha 3, THẮNG 2:58 ("Thư Tịch mới: Mộc Tinh") → Về Làng → **t6 Chiêng trống (1/4, "Sáng tạo của game") → t7 Dạy dân → t8 Gặp Âu Cơ → Lời kết** (nhạc `nh_ket`) → Về Làng → **Lò Đúc: Long Châu "Mở" → Cấp 1**. |
| 12 | `--chuong=3 --do-kho=ac_mong --phong=6 --the-tu-dong --bat-tu --het-sau=0 --seed=6 --ho-so=<như 8>` | **Ác Mộng chương 3** một phòng: nền tối xanh xám, Nấm Độc tinh anh viền son, bào tử chanh vẫn nổi. |
| 13 | kịch bản `trum_moc_tinh.txt` (cờ y như docs/TESTING.md) | Mọi `KIỂM` đúng: trống 1→2→3/4 → `giap:vo pha_giap:1 choang:co` → pha 3 `duoi:co gai:1`; lấy ảnh pha 3 (Mộc Tinh nhổ gốc đuổi). |

Log mọi lần chạy: **0 `SCRIPT ERROR` / `E/godot` / `F/DEBUG` / ANR**, không crash. Không app khác nhảy lên trước.

## Lỗi chặn 1 — Hành Trang (Mặt Trống `mt_khoi_dau`) không có giao diện → mọi lượt người chơi đứng hình ở phòng 1

**Thấy gì.** Hồ sơ `giua_game` (mốc chuẩn cho chương 3 của 02 §13): Làng › Lên đường › Rừng Thiêng › VÀO → tranh t5 → vào lượt: HUD
"Phòng 1/20 · Rừng Thiêng · 120/120", nhưng sân là **nền nước trống, không sàn, không quái, không cửa**; kéo không đi, không tự đánh,
nhạc vẫn là `nh_ket` của tranh (không có `AM nh_c3`). Tạm dừng mở được; Tiếp tục vẫn trống; "Lưu và về Làng" → Làng **không có thẻ Tiếp tục**
(lượt dở mất). Vào lại → trống lần nữa (ảnh `07`).

**Khoanh vùng trên máy** (mỗi dòng một lần `chay`, nhìn ảnh + có/không `AM nh_c*` trong log):

| Cờ | Kết quả |
|---|---|
| `--chuong=3 --seed=1/2 --ho-so=giua_game` (người chơi) | trống, đứng hình |
| `--chuong=2 --seed=2 --ho-so=giua_game` (người chơi) | trống, đứng hình — **không riêng chương 3** |
| `--chuong=3 --seed=2 --ho-so=giua_game --tu-dong=trung_binh` (bot) | bình thường |
| `--chuong=3 --seed=2` (hồ sơ kiểm thử trống, người chơi) | bình thường |
| `--chuong=2` qua Làng với `vong1_day` (người chơi) | bình thường |
| `--chuong=3 --seed=11 --ho-so=<giua_game bỏ riêng ô mt_khoi_dau>` (người chơi) | **bình thường** |

**Nguyên nhân (đọc mã, không sửa).** Có `mt_khoi_dau` ≥ 1 thì `World._begin_start_bonus()` (`src/core/world.gd:127, 177`) để lưới trống và chờ
quyết định `RunDecision.START_BONUS` trước khi dựng phòng 1. `RunController` phát `decision_requested("start_bonus", …)`, nhưng
`src/ui/run_overlay.gd::_on_decision` (dòng 143–154) chỉ xử lý `CARD / SHRINE / MARKET / REVIVE` — **không có nhánh START_BONUS**, và
`src/ui/card_pick.gd` cứng `RunDecision.CARD` (dòng 177, 271). Bot (`bot_brain.gd:1093`), kịch bản (`script_input.gd:411`, lệnh `chon`) và
`demo_pilot` đều tự trả lời START_BONUS, nên test, 1.000 lượt bot và kịch bản không bao giờ thấy lỗi này — chỉ người chơi thật thấy.

**Vì sao là chặn.** Hành Trang là ô vòng 2 của Mặt Trống (800 / 1.400 vỏ sò, `assets/data/mat_trong.json:14`). Người chơi tới được chương 3
theo đường cân bằng (`giua_game`: vòng 2 một nửa) rất có thể đã khắc ô này; khắc xong thì **mọi lượt, mọi chương** đều đứng hình ở phòng 1,
không có cách nào chơi tiếp (chỉ Bỏ lượt). Tiêu chí AC3 "chơi được từ lần mở đầu tới lời kết" không đạt với người đã khắc Hành Trang.

**Sửa gợi ý.**
1. `run_overlay.gd::_on_decision`: thêm `RunDecision.START_BONUS: card_pick.open(options as PackedStringArray, RunDecision.START_BONUS)`.
2. `card_pick.gd`: nhận `kind` ở `open()` (mặc định `CARD`), lưu vào biến, dùng ở `_process` (dòng 177) và `choose()` (dòng 271);
   khi là START_BONUS: tiêu đề "Hành Trang — mang theo một phép", ẩn nút Đổi thẻ (lượt đổi không áp cho Hành Trang), bỏ dòng "Phòng N đã sạch".
3. Test: `tests/test_*.gd` dựng RunController + RunOverlay **không** override_source với hồ sơ có `mt_khoi_dau: 1` → sau `start_new`
   `card_pick.visible` và `screen_name() == "hanh_trang"`; `card_pick.choose(0)` → `world.is_room_pending()` = false, phòng 1 có quái.
   Kịch bản `tests/kich_ban/hanh_trang.txt` (`--seed=5 --ho-so=res://tests/ho_so/giua_game.json`): `kiem man_hinh` = `hanh_trang` →
   `nut <tên thẻ 1>` (chạm nút thật, không dùng `chon` vì `chon` đi tắt qua UI) → `kiem man_hinh` = `phong`.
4. Kiểm lại "Lưu và về Làng" khi đang chờ Hành Trang: phải còn thẻ Tiếp tục (hiện mất lượt).

## Điểm (phiếu docs/07 §9.7) — cả game

| Mục | Điểm | Lý do |
|---|---|---|
| **Đã tay** | **7** | Số nổi, chí mạng, "Né!", chớp trúng, Hóa Rồng có băng chữ riêng mỗi trùm ("quật Thuồng Luồng / Rết Tinh giữa sóng"), trùm có màn tên + gầm. Mộc Tinh là cao trào tốt nhất game: đi vòng 4 trống, trống sáng vàng từng cái, "Phá giáp! 6 s" + vòng choáng vàng, rồi pha 3 cây nhổ gốc đuổi (ảnh `11`, `12`). Chưa 8: chương 1–2 đầu chương đứng yên vẫn sạch phòng trong vài giây; không chấm được tiếng, rung, ngón thật. |
| **Đọc được** | **7** | Đạn hồng / chanh nổi trên cả cát (c1), tím đêm (c2), xanh rừng (c3) và Ác Mộng c3 (ảnh `10`); vạch húc đỏ của Ong và Rết Tinh rõ (ảnh `08`); trống sáng / tắt và đếm "Trống n/4" trên thanh máu trùm rõ; mây phấn tím, gai rễ trồi đọc được (ảnh `09`). Trừ: phòng 1 chương 3 mình mất 44 máu trong 6 s đầu mà từ ảnh không chỉ ra được nguồn (log: 4 nhát cách đều 0,6 s — có vẻ độc ngấm, không có vạch); tia phun độc Rết Tinh 5 vạch mảnh, nhịp 1,3 s một loạt. |
| **Công bằng khi chết** | **7** | 3 lần chết đều có tên đòn tiếng Việt + mẹo: Ngư Tinh (sóng quét) "chạy khỏi vạch", Rết Tinh (phun độc) "đứng vào khe giữa hai vạch", Ma Trơi/Sứa (bot). Log cho thấy mỗi đòn trùm có `sfx_bao_truoc` 0,5 s trước. Mình thua chủ yếu vì trễ adb. Chưa 8: mẹo của "Sứa Lửa (nổ tỏa)" là câu chung "Đạn hồng và xanh chanh là đạn địch…", không nói về vòng nổ; độc ngấm không hiện là nguyên nhân. |

**Kết luận theo §9.7: KHÔNG ĐẠT** — điểm 7 / 7 / 7 (đủ ngưỡng) nhưng **1 lỗi chặn** (Hành Trang đứng hình).

### Ghi chú từng chương

- **Mở app lần đầu + phòng 0 + Làng.** Tranh t1 đẹp, có "Tương truyền", Bỏ qua, "Chạm để tiếp". Phòng 0 dạy từng bước bằng dải chữ đen
  ("Kéo ở đâu cũng được để đi" → "Thả tay ra để tự đánh" → thẻ → Cá Kiếm → "Chạm nhanh hai lần để Hóa Rồng" → "Vào Biển Đông"). Mình chưa kịp
  chạm đúp thì tự đánh đã giết hết Ốc Con, dải chuyển sang "Vào Biển Đông" (lỗi nhỏ 2). Làng sau lượt đầu: mũi tên vàng dưới Mặt Trống,
  Thư Tịch, đủ rõ phải làm gì tiếp (ảnh `03`).
- **Chương 1 (Biển Đông).** Phòng 1–4 tay: đứng yên sạch trong 3–5 s mỗi phòng, mất 12–13 máu mỗi phòng. Bot trung bình hồ sơ trống chết
  phòng 12 lúc 4:59 (đúng vùng "phòng chết trung vị 11–14" của 02 §13). Ngư Tinh tay: thua 1:12 — sóng quét hai bên có vùng đỏ kẻ sọc rất rõ
  nhưng tay adb không kịp; bot giỏi hạ không mất máu.
- **Chương 2 (Long Biên đêm).** t3 hiện đúng lúc vào lần đầu (ảnh `05`). Phòng 1 tay dễ. Bot giỏi thắng trọn 8:18. Không thấy lỗi mới
  (lượt 2 story 005 đã chấm chi tiết).
- **Chương 3 (Rừng Thiêng).** t5 đúng (ảnh `06`). Màu rừng xanh xám dịu, khác hẳn hai chương trước. Nấm Độc, Ong Vò Vẽ, Khỉ Ném, Mộc Nhân,
  mây phấn, rễ trồi, khúc gỗ, chiêng đều đọc được trong ảnh/video bot. **Dốc độ khó rõ**: hai phòng đầu đã mất 73/120 máu đứng gần như yên;
  Rết Tinh phun độc dày (bot trung bình còn 36/120 sau Rết Tinh). Bot trung bình `giua_game` vẫn thắng chương 3 (một seed). Mộc Tinh hay nhất game.
- **Kết thúc.** Thắng Mộc Tinh → Về Làng → t6 → t7 → t8 (đánh số 1/4 … 3/4) → Lời kết (4/4, chữ trên nền đen, cảm ơn + nguồn Lĩnh Nam chích quái,
  font OFL) → Về Làng → Lò Đúc: Long Châu "Thắng chương 3 (Thường) để mở" → Mở → Cấp 1 (ảnh `13`, `14`). Đủ đường AC3 khi không có Hành Trang.
- **Ác Mộng chương 3** (một phòng, bất tử): đọc được; tinh anh viền son.

**Nhịp:** bot trung bình chương 3 cả lượt 9:28 (giờ game), bot giỏi chương 2 8:18 — ngắn hơn mục tiêu "cả lượt 12–15 phút" của 02 §13
(bot không dừng đọc thẻ; người thật chắc dài hơn ~1–2 phút). Phòng chương 3 tay 40–50 s, phòng chương 1 tay 5–10 s.

**Độ khó cảm nhận:** chương 1–2 đầu chương quá dễ (đứng yên là thắng), chương 3 vào là đau ngay; ba trùm chính tay adb đều thua nhanh (1:12, 0:29)
— người chơi thật có ngón nhanh sẽ khá hơn nhiều, nhưng Rết Tinh 0:29 là con số đáng xem lại.

## Danh sách lỗi

| # | Mức | Lỗi | Gợi ý sửa | Ảnh |
|---|---|---|---|---|
| 1 | **chặn** | Hành Trang (`mt_khoi_dau`) không có màn chọn → mọi lượt người chơi đứng hình ở phòng 1 (mọi chương); Lưu và về Làng làm mất lượt. Chi tiết ở trên. | `run_overlay._on_decision` thêm nhánh START_BONUS, `card_pick` nhận `kind`; test + kịch bản chạm nút thật. | `07` |
| 2 | nhỏ | Phòng 0: bước "Chạm nhanh hai lần để Hóa Rồng" qua luôn khi tự đánh giết hết Ốc Con trước khi người chơi chạm đúp (mình mất ~4 s vì adb) → người mới có thể chưa từng Hóa Rồng. | Ốc Con bước 4 bất tử / không bị tự đánh tới khi Hóa Rồng, hoặc giữ bước tới khi `sfx_hoa_rong`. | `02` |
| 3 | nhỏ | Máy để tiếng Anh thì lần mở đầu ra tiếng Anh; t1 bản Anh còn chữ "trượng". Người Việt dùng máy tiếng Anh sẽ gặp. | Lần đầu hỏi ngôn ngữ (hoặc mặc định vi khi vùng VN); dịch "trượng" (≈ "fathoms"). Thuộc story 007. | — |
| 4 | nhỏ | Mẹo màn THUA của "Sứa Lửa (nổ tỏa)" là câu chung về màu đạn, không nói vòng nổ. | Mẹo riêng: "Sứa phình đỏ là sắp nổ — chạy ra khỏi vòng". | — |
| 5 | nhỏ | Chương 3: mất máu kiểu độc ngấm (4 nhát cách 0,6 s) không thấy nguồn trên màn; 120 máu hết sau 29 s ở Rết Tinh (phun độc mỗi ~1,3 s + ngấm). | Hiện biểu tượng/viền xanh "Trúng độc" trên Long Quân + số độc màu khác; màn THUA ghi "độc" nếu nhát cuối là độc; xem lại nhịp phun Rết Tinh với người thật. | `08` |
| 6 | nhỏ | Vào cửa phải đẩy tiếp sau khi đứng trong khung cửa; dừng ở ngưỡng thì không qua (gặp 3 lần). | Nới vùng cửa xuống 4–6 px hoặc vào khi tâm người chạm khung. | — |
| 7 | nhỏ | Thẻ Chọn chương ghi "Chưa đi lần nào" khi đã có dấu ✓ thắng (hồ sơ mẫu thiếu số lượt từng chương — có thể chỉ do hồ sơ mẫu). | Khi `chuong_thang` có chương mà chưa có số lượt thì ghi "Đã thắng". | — |
| 8 | nhỏ | Lời kết chỉ là chữ trên nền đen sau ba tranh có hình — kết hơi hụt. | Thêm hình (bọc trăm trứng mờ) hoặc dùng lại t8 làm nền mờ. | — |
| 9 | nhỏ | APK debug 266 MB (lượt 2 story 005: 203 MB); tải 7–8 s mỗi lần mở, 15 s khi có `--the-tu-dong`. | Đo bản release; tìm ảnh tranh/nền chương 3 nặng. | — |

## Cái vui
- Mộc Tinh: chạy vòng bốn trống, trống sáng vàng từng cái, "Phá giáp!" và cây khựng lại — muốn chơi lại chỉ vì đoạn này.
- Tranh truyện t1/t3/t5–t8 đẹp, giọng kể ngắn, có nhãn "Tương truyền" / "Sáng tạo của game"; kết bằng gặp Âu Cơ và "Còn tiếp: Bọc trăm trứng".
- Ba chương ba màu rõ: cát vàng, đêm tím, rừng xanh.

## Cái bực
- Khắc Hành Trang xong là không chơi được nữa (lỗi 1).
- Rừng Thiêng vào là đau, chưa hiểu mất máu vì đâu ở phòng 1.
- Chương 1–2 đầu chương đứng yên vẫn thắng.

## Ảnh

| File | Là gì |
|---|---|
| `01-tranh-t1-len-bo-mo-app-lan-dau.jpg` | Mở app lần đầu: tranh t1 "Lên bờ", Bỏ qua, Tương truyền. |
| `02-phong0-huong-dan-hoa-rong.jpg` | Phòng 0: "Chạm nhanh hai lần để Hóa Rồng" + Ốc Con (lỗi 2). |
| `03-lang-sau-luot-dau-mat-trong-thu-tich.jpg` | Làng sau lượt đầu: mũi tên Mặt Trống, Thư Tịch. |
| `04-tay-thua-ngu-tinh-song-quet.jpg` | Thua tay Ngư Tinh 1:12: "sóng quét" + mẹo. |
| `05-tranh-t3-hang-cao-truoc-chuong-2.jpg` | t3 "Hang cáo" trước chương 2. |
| `06-tranh-t5-cay-quy-truoc-chuong-3.jpg` | t5 "Cây quỷ" trước chương 3. |
| `07-LOI-CHAN-hanh-trang-phong-trong-dung-hinh.jpg` | Lỗi chặn 1: phòng 1 Rừng Thiêng trống, đứng hình (hồ sơ `giua_game`). |
| `08-tay-ret-tinh-huc-vach-do.jpg` | Rết Tinh húc: 5 vạch đỏ, 120 → 83 máu. |
| `09-bot-phong12-khi-nem-nam-phan.jpg` | Bot phòng 12: Khỉ Ném, mây phấn tím, nấm nổ. |
| `10-ac-mong-chuong3-nam-doc-tinh-anh.jpg` | Ác Mộng chương 3: Nấm Độc tinh anh, bào tử chanh, chiêng. |
| `11-tay-moc-tinh-du-4-trong-pha-giap.jpg` | Chơi tay: đủ 4 trống → "Phá giáp! 6 s", Mộc Tinh choáng. |
| `12-moc-tinh-pha3-nho-goc-duoi.jpg` | Kịch bản `trum_moc_tinh`: pha 3, Mộc Tinh nhổ gốc đuổi. |
| `13-tranh-t8-gap-au-co.jpg` | t8 "Gặp Âu Cơ" (3/4) trước lời kết. |
| `14-lo-duc-mo-long-chau.jpg` | Lò Đúc sau khi thắng chương 3: Long Châu mở, cấp 1. |
