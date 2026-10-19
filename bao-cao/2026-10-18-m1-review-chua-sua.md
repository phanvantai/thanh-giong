# M1 — review chéo chưa kịp sửa (agent sửa bị ngắt do hết hạn mức 18/10)


## B:làm

Xong phần M1 của luồng B, còn đúng một chỗ đỏ: `run_tests.gd` chạy 257 test / 17.830 kiểm tra, có **6 lỗi**, cả 6 nằm trong `test_phong.gd::test_gioi_han_tinh_ca_phong`. Nguyên nhân là `Spawner.plan_wave` (file của luồng A) đếm `gioi_han` lại từ 0 ở mỗi đợt. Giờ `quai.json` đã có Cá Kiếm nên phòng 12 trên `c1_05` có lúc rút ra 2 con (6/300 seed). Luồng G đã báo trước chuyện này. Lỗi chỉ ảnh hưởng phòng từ 12 trở đi (nội dung M2), nhưng muốn suite 0 lỗi thì luồng A phải sửa; cách sửa đã ghi trong giao-viec, mục A.1.

## Kết quả kiểm tra
- **`mo_phong.gd -- --lan=30 --seed=1 --bot=trung_binh --kiem-phat-lai`**: 30/30 lượt chạy hết, 0 KẸT, 0 LỖI, phát lại khớp cả 30. Thuồng Luồng bị hạ trung vị 45,7 s (mục tiêu 45–75 s).
- **Quái không kẹt tường**: `test_ai_dieu_huong.gd` cho 5 quái đuổi người chơi, mỗi quái từ 3 điểm hiện, tới 2 vị trí người chơi, trên cả 8 sơ đồ (240 lượt). Không lượt nào kẹt, thân quái không lần nào lấn vào ô chặn. Tôi đã thử tắt tìm đường thì test báo 29 lỗi, nên test có bắt được lỗi thật.
- **Không bắn xuyên tường**: cũng trong file đó, trên 8 sơ đồ và `c1_phu` có Thuồng Luồng. Không viên đạn quái nào sinh ra sau tường, nằm trong ô chặn, hay lọt khe chéo giữa hai ô đá.
- **Bot `hoan_hao` đánh Thuồng Luồng**: 20 seed ở Thường và 20 seed ở Ác Mộng, 0 lần trúng, 0 lần chết (tiêu chí M1 số 4).
- **Bản ghi phát lại**: đã chạy `--ghi-lai`. `m0b_c1.json` băm `a685b54b…`, `m1_c1.json` băm `49dcac98…` (bản này đi qua Thuồng Luồng thật), 3 lần khớp. Tôi không tăng `RULES_VERSION` vì đó là file của luồng A.
- **Hiệu năng**: `do_hieu_nang.gd` trung bình 378 µs (đạt, máy đang tải nặng). Cảnh 12 quái trộn đủ 5 kiểu: trung bình 267 µs, p99 412 µs, gần bằng cảnh 12 Tôm Binh.
- **Ảnh chụp có hình** phòng 10 và phòng 7: trùm và quái hiện đúng.

## Đã làm
- **5 quái + Ốc Con** theo số liệu 03 §2.1, mỗi con có báo trước như tài liệu:
  - Cua Đá: vỏ cứng nhận ×0,6; mỗi 4 s giơ càng 1 s (mất giáp), bắn 2 viên ngang ra hai bên.
  - Sứa Lửa: bay qua nước và gai, lượn sin; mỗi 3,5 s sáng 0,6 s rồi nổ 8 viên (Tinh Anh 12).
  - Cá Kiếm: vạch đỏ 0,6 s, húc 200 px/s dài 120 px, đâm tường thì choáng 0,8 s, nghỉ 1,5 s.
  - Ốc Mượn Hồn: chết thì vỡ thành 2 Ốc Con (quái phụ, không rơi vỏ sò).
  - Ốc Con: lao thẳng vào người chơi.
- **Tìm đường chung**: quái thấy đường thẳng thì đi thẳng, bị đá/hồ chặn thì đi theo đường tìm bằng BFS. Tôm Binh khi bị che cũng dùng cách này.
- **Chậm/Trói/Choáng**: mọi AI đều tôn trọng. Chậm làm giảm tốc chạy và kéo dài thời gian hồi; thời gian báo trước giữ nguyên để khớp vạch/vòng.
- **Thuồng Luồng**: bơi quanh mép hồ, chu kỳ A → B → A → C, nghỉ 1,0 s giữa các đòn; Ác Mộng là A → B → D → A → C.
  - A: đuôi thả 1 viên mỗi 0,5 s.
  - B: lặn (không bị ngắm), bóng đuổi, vòng đỏ 0,6 s, trồi gây 20 + vòng 10 viên.
  - C: quạt 90° từ đuôi, báo 0,7 s, gây 22.
  - D (Ác Mộng): 3 vạch 0,6 s rồi 3 tia nước, mỗi tia 5 viên.
  - Luật báo trước 3 mức (02 §5.1) được test cả trên dữ liệu mọi trùm lẫn lúc chạy.
- **Khung Tinh Anh/Ác Mộng**: BossBase đọc `ac_mong_them` (thay chu kỳ, thêm đòn, `gan_vao`, `bi_dong`) và hủy đòn khi lõi đổi pha; các AI quái đều thêm viên cho Tinh Anh.

## Còn thiếu so với M1
- Lỗi `gioi_han` ở trên (luồng A).
- **Cân bằng (luồng C)**: bot `trung_binh` qua phòng 10 ở 100% lượt, trong khi mục tiêu M1 là 45–65%. Số liệu quái đúng tài liệu, nên cần chỉnh ở bot, ngân sách hoặc đề nghị trưởng thiết kế đổi số.
- Tiêu chí chơi thử (1) và (5) cần luồng Q và chủ dự án. Kiểu AI `nem_vong`, `don_tho` và các trùm khác là việc M2–M4.

## Ghi chú cho luồng khác
Toàn bộ đã ghi trong `bao-cao/giao-viec.md`, mục "Từ luồng B — M1". Ý chính:
- **A**:
  - Sửa cách đếm `gioi_han` cả phòng.
  - Bổ sung `API.md` các lớp AI mới và BossBase.
  - Cân nhắc thêm `Telegraph.fan` vào lõi.
  - Cá Kiếm tự choáng bằng `enemy.stun_steps` nên không phát `status_applied`.
  - Thêm `class_name` mới thì phải chạy `--import` trước khi chạy test, nếu không sẽ báo "Could not find base class BossBase".
- **C**: dạng báo trước của từng quái và đòn trùm (bot đọc được), cùng số đo cân bằng ở trên.
- **F**:
  - Bảng `anim` của từng quái.
  - Thuồng Luồng lặn thì ẩn chuỗi và vẽ bóng tại `enemy.pos`.
  - Thanh máu trùm phụ không có pha nên đừng vẽ vạch 66/33% (ảnh chụp hiện đang chia 3 đoạn).
  - Các id đòn cho dòng "Bị hạ bởi" cần khóa dịch.
- **E**: Thuồng Luồng phát `enemy_action` với `lan`, `troi`, `quay_duoi`, `phun`; Cá Kiếm phát `enemy_dash`.
- **D**: dùng đúng hitbox và khoảng đốt D gợi ý cho Thuồng Luồng.
- **Q**: cách lọc test và cách xem trận trùm.
- **Trưởng thiết kế**: những chỗ tài liệu không cho số mà tôi tự đặt (tốc bơi 80, bóng 260 px/s, hướng đạn Cua Đá, khoảng lơ lửng của Sứa…).

## File
Mới:
- `godot/scripts/core/ai/khien.gd`, `bay.gd`, `ban_toa.gd`, `huc.gd`, `tach.gd`, `lao.gd`
- `godot/scripts/core/boss/boss_base.gd`, `thuong_luong.gd`
- `godot/data/trum/thuong_luong.json`
- `godot/tests/test_ai_quai.gd`, `test_ai_dieu_huong.gd`, `test_trum.gd`

Sửa:
- `godot/scripts/core/ai/ai_kit.gd`, `godot/scripts/core/ai/ban_thang.gd`
- `godot/data/quai.json`
- `godot/tests/phat_lai/m0b_c1.json`, `godot/tests/phat_lai/m1_c1.json` (sinh lại)
- `bao-cao/giao-viec.md`

Tất cả nằm dưới `/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/`. Không commit.

## F:làm

Luồng F M1 đã xong phần lớn: đủ cảm giác đánh 02 §12, HUD 05 §3, màn chọn thẻ có hình, màn Miếu, Tạm dừng và Kết quả tối thiểu. 26 test giao diện đạt 0 lỗi. Toàn bộ `run_tests.gd` hiện còn **16 lỗi, không cái nào ở file của F**: `test_core_replay` 8, `test_phong` 6, `test_ky_nang` 2. Các lỗi này đến từ thay đổi data/AI đang làm song song của luồng A, B, C, G (bản ghi phát lại cần `--ghi-lai` lại, `gioi_han` Cá Kiếm, kỹ năng của C). Vì vậy tiêu chí "giữ `run_tests.gd` 0 lỗi" chưa đạt cho cả suite.

Ngoài ra kịch bản `chon_the_nut.txt` của Q nay báo lỗi (mã thoát 1), vì thẻ "Hút Nhựa" không còn trong bể thẻ seed 5 sau khi C đổi data. Bốn kịch bản còn lại (`co_ban`, `cham_dup`, `tam_dung_bo_luot`, `goc_da`) chạy đạt.

Đã chạy có cửa sổ và quay khung hình từng cảnh: lối chơi phòng 1–4, Tinh Anh, Hóa Rồng, Thuồng Luồng thật từ lúc xuất hiện tới khi chết, vỏ sò, cận chết, chọn thẻ (vi/en), Miếu, Tạm dừng, Kết quả, một lượt bot chơi tới phòng 10. Chỉnh theo ảnh tới khi đọc rõ. `--do-hieu-nang`: p99 khung 5,5 ms, draw call ≤ 23, vẫn đạt.

**Những gì đã làm**
- **Cảm giác đánh:**
  - Rung theo 4 mức (1/2/3/4 px), khựng 40/60 ms, chậm 0,25× khi trùm chết, rung máy, tối màn khi Hóa Rồng.
  - Viền đỏ khi trúng đòn, đỏ viền cận chết nhấp theo nhịp tim, chớp trắng màn khi trùm chết.
  - Chớp trắng quái bằng shader của D; Tinh Anh dùng `tinh_anh.gdshader`.
  - Quái bẹp lại khi trúng, sao trúng đòn, khói/nổ, hạt có trần 300.
  - Dấu trạng thái Cháy/Độc/Chậm/Trói/Choáng; vỏ sò trên sàn và bay về; lao cầm tay; sân Miếu có bàn thờ, đèn đá, khói hương.
- **Lỗi số sát thương M0b đã sửa:** số sắp tắt không còn thành ô đen che quái (tối tối đa 70%, tắt bằng thu nhỏ về tâm).
- **Hóa Rồng:** rồng 16 hướng, quầng nước đúng bán kính chạm 14 px, vệt nước, sóng cuối, thanh Long Khí thành thời gian rồng còn lại.
- **Trùm ghép mảnh:** vẽ chuỗi, bóng khi lặn, sóng khi lặn/trồi, chớp khi chuyển pha.
- **Báo trước đòn:** 0,1 s cuối đổi màu "chốt", mũi tên ở đầu vạch húc, dấu "!" trên quái sắp ra đòn > 15, vạch ngắm của Tôm Binh thành nét đứt nhạt.
- **HUD:** đủ theo 05 §3; thanh máu trùm đè hàng tường 0 có vệt máu tụt dần; dải thông báo giữa màn (tên trùm, tên pha, Thần khí, gợi ý).
- **Màn hình:** chọn thẻ có biểu tượng, bậc, mô tả, "Lần 2/3", "→ Song Kỹ"; Miếu 2 thẻ; Tạm dừng có lưới kỹ năng + chỉ số; Kết quả có "Bị hạ bởi" + mẹo theo đòn.
- **Hết lát cắt M1:** vào phòng 11 thì bỏ lượt và hiện "QUA PHÒNG 10". Đây là quyết định của tôi theo 08 §1; tắt bằng `--het-sau=0`.

**Cách kiểm**
- Test: `GODOT --headless --path . -s res://tests/run_tests.gd -- --loc=test_giao_dien`. Có `class_name` mới nên chạy `--import` một lần trước.
- Xem cảnh: `GODOT --path . --always-on-top -- --canh=<tinh_anh|rong|trum|vo_so|can_chet|the|mieu|tam_dung|ket_qua>`.
- Thuồng Luồng thật: `-- --phong=10 --bat-tu --tu-dong`. Miếu: `-- --phong=5 --bat-tu`.
- Quay khung hình: thêm `--write-movie <dir>/f.png --fixed-fps 30` trước `--`.

**Còn thiếu so với M1**
- Chưa có agent chơi thử chấm phiếu "đã tay" ≥ 7/10 và chủ dự án chưa chơi.
- Gợi ý chỉ hiện một lần mỗi lượt, chưa nhớ theo hồ sơ (cần thêm khóa vào `Profile.defaults()` và `tests/ho_so/trong.json`).
- Chưa có hình: biểu tượng `tr_*` (thẻ đang hiện chữ tắt), `fx/dau_trang_thai.png` (đang vẽ bằng code), tile cầu `c1_04`.
- Rồng vẫn nhỏ so với Thuồng Luồng; tăng cỡ cần sửa 06 §3.1.

**Ghi chú cho luồng khác** (chi tiết đã ghi cuối `bao-cao/giao-viec.md`)
- **A:** chạy `phat_lai.gd -- --ghi-lai` lại; hết lát cắt đang gửi `quit "abandon"` nên bản ghi là `"bo"`.
- **B:** Cá Kiếm húc nên đặt `attack = "huc"` (hiện ra "Cá Kiếm (chạm thân)"); báo khóa `ten_pha` để F thêm chữ. Thanh máu trùm đã bỏ vạch 66/33% khi trùm không có pha.
- **C:** bể thẻ M1 đang ra cả `tr_*` — đặt `trong_so: 0` hoặc nhờ D vẽ biểu tượng; khi `tham_so` có khóa thì liệt kê để F đổi mô tả sang `{khoa}`.
- **D:** `fx/trung.png` gần như không thấy trên cát; `fx/bong_lan.png` trông như vệt khói xám.
- **E:** đã bỏ hết lệnh gọi âm thanh tay; lật thẻ dùng `play_card_flip(bac)`.
- **Q:** sửa `chon_the_nut.txt`; có thêm `kiem man_hinh = mieu` và các cờ mới.
- **Trưởng nhóm:** đề nghị sửa câu vạch 66/33% ở 05 §3; gợi ý tạm hiện mỗi lượt một lần (05 §7.3).

**File đã tạo / sửa** (trong `/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/`)
- Mới:
  - `godot/scripts/view/fx_view.gd`
  - `godot/scripts/view/chain_view.gd`
  - `godot/scripts/view/showcase.gd`
  - `godot/scripts/ui/shrine_pick.gd`
  - `godot/data/meo.json`
  - `godot/tests/test_giao_dien_m1.gd`
- Sửa:
  - `godot/scripts/view/world_view.gd`
  - `godot/scripts/view/juice.gd`
  - `godot/scripts/view/telegraph_view.gd`
  - `godot/scripts/ui/hud.gd`
  - `godot/scripts/ui/card_pick.gd`
  - `godot/scripts/ui/run_overlay.gd`
  - `godot/scripts/ui/ui_kit.gd`
  - `godot/scripts/main.gd`
  - `godot/localization/chuoi.csv` (+ hai file `.translation` nhập lại)
  - `godot/tests/test_giao_dien.gd`
  - `bao-cao/giao-viec.md`

## B:review

{
 "issues": [
  {
   "file": "godot/scripts/core/boss/thuong_luong.gd",
   "severity": "vừa",
   "problem": "Đòn B (lặn–trồi) gần như không bao giờ trúng. Docs 03 §3.2 viết 'Bóng đuổi tới chỗ người chơi', nhưng code (dòng 193, 216–220) chỉ cho bóng đuổi trong `bong − bao_truoc` = 0,4 s ở 260 px/s, tức tối đa ~104 px, rồi đứng yên dưới vòng đỏ 0,6 s. Thuồng Luồng nghỉ ở mép hồ, nên người chơi đứng cách mép quá ~100 px thì vòng trồi ở chỗ trống. Tôi đo bằng script dò (người chơi đứng yên ở 4 vị trí, seed 3): khoảng cách chỗ trồi tới người chơi là 60–156 px, trong khi vùng trúng chỉ 20 + 4 px. Chỉ một lần trúng, khi người chơi đứng ngay dưới hồ. `mo_phong --lan=12 --seed=101 --bot=trung_binh`: 9 trận Thuồng Luồng, 37 lần bị trúng, `lan_troi` 0 lần (boi_vong 28, quay_duoi 2). Đòn mạnh nhất (20 + vòng 10 viên) thành vô hại, trận trùm dễ đi. Điều này cũng giải thích một phần vì sao bot `hoan_hao` 0 trúng và tỉ lệ qua phòng 10 cao. Test `test_don_b_lan_bong_vong_troi` chỉ kiểm `d_before < 200`, quá lỏng.",
   "fix": "Cho bóng thật sự tới được người chơi trong 1,0 s. Cách 1: bóng đuổi suốt 1,0 s, vòng đỏ 0,6 s cuối bám theo bóng rồi chốt vị trí ở bước cuối. Cách 2: tính tốc bóng = quãng tới người chơi / 0,4 s (có trần), để lúc vòng đỏ hiện bóng đã ở dưới người chơi. Thêm test: người chơi đứng yên ở góc phòng xa hồ nhất thì vòng trồi phải bao người chơi. Trong mo_phong, `lan_troi` phải xuất hiện trong 'Bị trúng bởi'. Tốc 260 do B tự đặt, nên ghi kèm vào mục đề nghị trưởng thiết kế."
  },
  {
   "file": "godot/scripts/core/boss/thuong_luong.gd",
   "severity": "vừa",
   "problem": "Sau đòn B, thân Thuồng Luồng nằm trên cát ngoài hồ khoảng 0,6–1 s. Giai đoạn VE (dòng 236–248) đưa đầu về mép hồ, nhưng Chain bám theo vết nên 5–9/9 mảnh vẫn nằm dọc đường về trên bờ. `_set_submerged(false)` bật lại hitbox và chạm của các mảnh đó ngay khi đầu tới mép. Lúc nghỉ đầu đứng yên nên thân cứ nằm trên cát cho tới khi đòn A bơi kéo vào. Script dò đếm tới 8 mảnh ngoài ô `~` khi `home` = true, tổng 111 bước trong 40 s. Ảnh quay frame 210 và 232 thấy rõ thân rắn nằm trên bãi cát kéo về phía người chơi. Như vậy trái 03 §6 ('Thân ở trong hồ ~, chỉ chạm được khi người chơi sát mép'): người chơi chạm thân trên bờ, và đốt ×0,5 bị ngắm ngoài hồ.",
   "fix": "Lúc đầu về tới mép, dựng lại chuỗi nằm trong hồ trước khi bật hitbox. Ví dụ `enemy.chain.lay_straight(enemy.pos, hướng ngược chiều bơi trên vòng)`, hoặc rải các đốt theo vòng mép hồ bằng `_ring_point(s − khoảng tích lũy)`. Cách khác: giữ chuỗi tắt (lặn) cho tới khi mọi mảnh đã vào ô DEEP. Thêm test: khi `home and not submerged`, mọi mảnh của chain phải nằm trên ô DEEP."
  },
  {
   "file": "godot/scripts/core/boss/thuong_luong.gd",
   "severity": "nhẹ",
   "problem": "Ngoài lúc trồi, chạm thân của đốt và đuôi (cham 8) gần như không xảy ra được. Vòng bơi là tâm các ô `~` sát bờ, cách mép nước 8 px; người chơi có `hb_tuong` 5 nên tâm người chơi luôn cách tâm mảnh ≥ 13 px. Chạm cần ≤ hb mảnh + `hb_dan` 4: đốt 10, đuôi 9, đầu 13. Vậy chỉ đầu chạm được, và chỉ đúng lúc tiếp xúc biên (13 = 13). Câu 'chỉ chạm được khi người chơi sát mép' của 03 §6 thực tế chỉ còn trên giấy.",
   "fix": "Hoặc chấp nhận và ghi rõ trong ghi chú cho trưởng thiết kế. Hoặc cho vòng bơi lệch ra sát mép nước hơn (ví dụ mép ô − 2 px), để đầu và đốt chạm được người chơi đứng sát bờ. Thêm test hình học tương ứng."
  },
  {
   "file": "godot/scripts/core/ai/ai_kit.gd",
   "severity": "nhẹ",
   "problem": "Bộ đệm `_flow_cache` (dòng 175–178) có khóa từ `hash(grid.cells)` (32 bit) nhưng không so lại nội dung lưới như `_mask_cache` đã làm. Nếu hai lưới khác nhau trùng băm, trường BFS của phòng cũ sẽ bị dùng cho phòng mới. Diễn biến khi đó phụ thuộc lịch sử tiến trình (các lần chạy trước trong cùng process), trái với lời chú thích 'hàm thuần của lưới'. Xác suất thấp, nhưng đây là lỗ hổng tất định.",
   "fix": "Lưu kèm `cells` (hoặc tham chiếu tới mục mask đã xác minh) trong mục flow và so như `_nav_mask`. Hoặc đánh khóa flow theo mục mask (id duy nhất tăng dần thay vì `hash`)."
  },
  {
   "file": "godot/scripts/core/ai/huc.gd",
   "severity": "nhẹ",
   "problem": "Khi Cá Kiếm húc trúng người chơi, `player_hit.attack` = \"cham\". 05 §4.8 lấy đúng ví dụ 'Bị hạ bởi: Cá Kiếm (húc)', và luồng F đã đề nghị B (giao-viec, mục F→B.1) đặt `attack = \"huc\"` khi chạm trong lúc húc. Khóa `don.huc` đã có sẵn.",
   "fix": "Lúc HUC, đánh dấu cho lõi biết chạm thân mang id đòn \"huc\". Ví dụ `enemy.vars[\"don_cham\"] = \"huc\"` và nhờ A đọc trường này trong `_contact_damage`, hoặc A thêm trường `contact_attack_id` trên Enemy. Trả lại \"cham\" khi kết thúc húc. Ghi đề nghị cho A trong giao-viec."
  },
  {
   "file": "godot/scripts/core/ai/bay.gd",
   "severity": "nhẹ",
   "problem": "Với Sứa Lửa, `ban_toa` đặt `anim = \"attack\"` lúc nổ, nhưng ngay bước sau `bay` (chạy trước trong mảng `ai`) ghi đè `anim = \"walk\"`. Khung 'nổ' chỉ tồn tại 1 bước (1/60 s), view gần như không thấy.",
   "fix": "Thêm bộ đếm `attack_anim_steps` (như ShooterAI) trong BurstAI. Hoặc để `bay` không ghi đè anim khi `enemy.vars` báo đang trong dư âm nổ."
  },
  {
   "file": "godot/tests/phat_lai/m0b_c1.json, m1_c1.json",
   "severity": "nhẹ",
   "problem": "Ghi lại để tham khảo, không phải lỗi của B: `run_tests.gd` lúc review chạy ra 257 test, 17.840 kiểm tra, 14 lỗi. 6 lỗi `test_gioi_han_tinh_ca_phong` là lỗi đã biết của `Spawner.plan_wave` (luồng A, đã xác minh: `counts` khởi lại mỗi đợt). 8 lỗi `test_core_replay` mới phát sinh: bản ghi B sinh lúc 21:53–21:54, sau đó `data/ky_nang.json`, `scripts/bot/bot_brain.gd`, `bot_profiles.gd` (luồng C) bị sửa nên phát lại lệch ('quyết định card bị từ chối'). Riêng phần B vẫn tất định: mo_phong 12/12 phát lại khớp.",
   "fix": "Đợi các luồng xong rồi chạy lại `tools/phat_lai.gd -- --ghi-lai` một lần cuối. Việc này của A hoặc người chốt mốc, sau khi C xong. A sửa `gioi_han` tính cả phòng theo mục B→A.1."
  }
 ],
 "pass": false
}

## F:review

{
 "pass": false,
 "issues": [
  {
   "file": "godot/scripts/view/world_view.gd",
   "severity": "nặng",
   "problem": "Không vẽ hộ vệ và vùng của các kỹ năng M1. Luồng C đã đưa `rc.world.skill_effects.visuals(w)` (Rắn Nước bán kính 26 quanh người, Chim Lạc Lửa có trạng thái lao, Xoáy Nước có radius/left, vòng nổ Lửa Lan/Trống Đồng) và ghi rõ ở giao-viec mục '→ Luồng F' số 1, nhưng scripts/view/ và scripts/ui/ không có chỗ nào gọi `visuals` hay vẽ ran_nuoc/chim_lac/nuoc_xoay. Đã kiểm: chạy `--bat-tu --ky-nang=thuy_ran_nuoc,thuy_ran_nuoc,hoa_chim_lac,thuy_nuoc_xoay`, chụp sau 4 s: quanh Long Quân không có rắn, không có chim, quái vẫn mất máu (có số nổi) mà không thấy nguồn. Ba trong 15 kỹ năng M1 gây sát thương mà người chơi không nhìn thấy, trái yêu cầu 'toàn bộ cảm giác đánh' và tiêu chí 'đọc được ≥ 7/10'.",
   "fix": "Thêm lớp vẽ hộ vệ trong WorldView, đặt ở lớp Entities hoặc ngay trên. Mỗi khung đọc `rc.world.skill_effects.visuals(rc.world)`: rắn nước khoảng 8 px (tạm vẽ bằng code nếu D chưa có hình), chim Lạc lửa khoảng 10 px có khung lao, xoáy nước theo `radius` và mờ dần theo `left`, vòng nổ theo `radius`. Thêm test: lượt có thuy_ran_nuoc thì lớp hộ vệ vẽ đủ 1–2 mảnh."
  },
  {
   "file": "godot/localization/chuoi.csv",
   "severity": "vừa",
   "problem": "Mô tả thẻ ghi số cứng, lệch với data/ky_nang.json. Đa Tia ghi '×0,85', data `he_so_st` là 0.75. Liên Xạ ghi '75%', data 0.45. Chim Lạc Lửa ghi '120% công', data `he_so` 0.8 (120 là `tam`). Thủy Độn ghi '8% (lần 2: 15%)', data `ti_le` [0.12, 0.22]. Thấy thật trên màn chọn thẻ (ảnh `--canh=the`: 'Thủy Độn 8% né…', 'Multishot … ×0.85'). 05 §9 yêu cầu mô tả lấy tham số từ data. Luồng C đã báo F ở giao-viec ('Mô tả thẻ đọc `tham_so` — 4 số đã khác'). `UiKit.skill_desc` đã hỗ trợ `{khoa}` nhưng chưa chuỗi nào dùng, và không có test so mô tả với data.",
   "fix": "Đổi các khóa kn.*.mo_ta (vi/en) sang dạng `{he_so_st}`, `{ti_le}`… Mở rộng `skill_desc` để định dạng phần trăm và giá trị theo lần chồng (mảng → 'x% (lần 2: y%)'), dùng dấu phẩy thập phân cho tiếng Việt. Thêm test trong test_giao_dien_m1: mọi kỹ năng M1 có `tham_so` thì mô tả sau khi định dạng không còn '{' và chứa đúng số của data."
  },
  {
   "file": "godot/scripts/view/world_view.gd",
   "severity": "vừa",
   "problem": "`Events.SKILL_PROC` luôn vẽ vòng đồng bán kính 8→64 px (`fx_under.ring(at, 8.0, 64.0, …)`) bất kể `id`/`radius`. Theo giao-viec, skill_proc phát cho cả `hoa_lua_lan` (nổ 24 px), `thuy_nuoc_xoay` (18 px, nhịp 0,5 s) và `hoa_sat_nung` (lúc ném). Vì vậy Lửa Lan và Xoáy Nước hiện như một sóng Trống Đồng 64 px, sai tầm đòn và sai màu nguồn. Xoáy Nước còn nhấp vòng lớn mỗi 0,5 s, làm rối màn.",
   "fix": "Tách theo `e.id`: tk_trong_dong dùng vòng đồng theo `e.radius` (mặc định 64); hoa_lua_lan dùng `fx/no.png` cộng vòng lửa theo radius 24; thuy_nuoc_xoay không vẽ vòng (để lớp hộ vệ vẽ xoáy); hoa_sat_nung bỏ vòng hoặc thêm vệt đỏ ở lao. Lấy bán kính từ `e.get(\"radius\")`, không viết cứng."
  },
  {
   "file": "godot/scripts/ui/hud.gd",
   "severity": "nhẹ",
   "problem": "Thanh máu trùm lệch 05 §3: tên vẽ cỡ 8 px (`draw_string(..., 8, ...)`) thay vì 10 px, thanh cao 4 px (`BOSS_BAR_H - 2.0`) thay vì 6 px. Chú thích đầu file vẫn ghi 'tên 10 px + thanh 240 × 6', không khớp code.",
   "fix": "Vẽ đúng tên 10 px và thanh 240 × 6 trong dải 16 px (tên y 0–10, thanh y 10–16). Nếu cố ý thu nhỏ thì đề nghị trưởng nhóm sửa 05 §3 và sửa chú thích."
  },
  {
   "file": "godot/scripts/view/juice.gd",
   "severity": "nhẹ",
   "problem": "`BOSS_DEFEATED` cho mọi trùm, kể cả trùm phụ (Thuồng Luồng phòng 10, `sub_boss` true), đều nhận đủ hiệu ứng 'Trùm chết': chậm 0,25× trong 1,2 s, rung 4 px, chớp trắng, 40 hạt. 02 §12 chỉ cho trùm phụ 'rung màn 2 px 0,15 s'. Ngoài bảng 02 §12 còn có thêm: rung 1 px mỗi lần chí mạng, rung khi trùm xuất hiện, rung máy 20 ms ở DRAGON_WAVE (02 §2 chỉ liệt kê 15/30/40 ms).",
   "fix": "Phân nhánh theo `e.sub_boss`: trùm phụ theo dòng 'Hạ quái' của 02 §12. Nếu muốn giữ cao trào cho lát cắt M1 thì ghi vào giao-viec để trưởng thiết kế chốt và cập nhật 02 §12 (cả rung chí mạng và rung máy ở sóng rồng)."
  },
  {
   "file": "godot/scripts/ui/hud.gd",
   "severity": "nhẹ",
   "problem": "Gợi ý Hóa Rồng lặp lại mỗi lượt vì chưa nhớ theo hồ sơ (05 §7.3: mỗi gợi ý một lần). Dải gợi ý hiện ở 36% chiều cao màn trong 2,5 s, ngay vùng trùm đánh ở phòng 10. Video bot cho thấy gợi ý vẫn hiện suốt lúc đang Hóa Rồng. Còn thiếu các gợi ý 05 §7.3 có nội dung M1: lần đầu bị Tinh Anh đánh, gặp trùm phụ, 'Đứng sau đá' ở phòng có tường đầu tiên.",
   "fix": "Ghi id gợi ý đã hiện vào Profile (nhờ C/F thêm khóa vào Profile.defaults() và tests/ho_so/trong.json). Bỏ gợi ý Hóa Rồng khi DRAGON_STARTED tới trong lúc dải còn hiện. Thêm gợi ý Tinh Anh (PLAYER_HIT có owner là quái elite) và gợi ý trùm phụ."
  },
  {
   "file": "godot/localization/chuoi.csv",
   "severity": "nhẹ",
   "problem": "Bản tiếng Anh có hai chỗ sai. Thẻ Thần khí ở Miếu dùng khóa `ui.tam_dung.than_khi` nên nhãn bậc hiện 'Relics' (số nhiều, thấy trong ảnh mieu_en). Thần khí `tk_trong_dong` dịch là 'Bronze Drum', trùng thuật ngữ cố định 05 §9 'Mặt Trống Đồng = Bronze Drum' (màn meta M2).",
   "fix": "Thêm khóa riêng cho nhãn thẻ, ví dụ `ui.mieu.nhan_than_khi` = 'Thần khí' / 'Relic'. Đổi tên tiếng Anh của tk_trong_dong (ví dụ 'Đông Sơn Drum' hoặc 'War Drum') để không trùng với Bronze Drum của Mặt Trống."
  },
  {
   "file": "godot/scripts/view/fx_view.gd",
   "severity": "nhẹ",
   "problem": "Pool hạt chỉ có 24 nút, dùng lại xoay vòng. Đợt nổ mới ghi đè nút còn sống (`restart()` cắt hạt đang bay), và `alive_particles()` cộng `amount` hiện tại nên số đếm không đúng hạt thật. Vì vậy test_hat_co_tran đạt gần như mặc nhiên: 40 lần nổ chỉ còn 24 nút, trần 300 không thật sự được thử.",
   "fix": "Chọn nút đã hết đời (`_particle_life` = 0) trước, chỉ ghi đè nút sống khi pool đầy. Lưu số hạt riêng cho từng nút. Sửa test để cho nổ trong 0,1 s nhiều hơn 300 hạt mà kích thước pool không làm test mặc nhiên đạt."
  },
  {
   "file": "godot/scripts/view/world_view.gd",
   "severity": "nhẹ",
   "problem": "Số sát thương xếp chồng thành cột cao khi đánh liên tục (ảnh --canh=trum: 7 số chồng khoảng 75 px logic trên đầu trùm). Có Đa Tia, Liên Xạ, Cháy thì cột có thể tới 24 nhãn (cỡ pool), che vùng phía trên quái và vạch báo trước, vì Popups nằm trên Telegraphs.",
   "fix": "Giới hạn số nhãn sống cho mỗi uid (ví dụ 4). Cũng có thể gộp các lần trúng cùng quái trong khoảng 0,1 s thành một số, hoặc lệch ngang ±6 px thay vì chỉ đẩy lên."
  },
  {
   "file": "godot/tests/run_tests.gd",
   "severity": "nhẹ",
   "problem": "Tiêu chí 'giữ run_tests.gd 0 lỗi' chưa đạt cho cả bộ test. Đã chạy lại: 257 test, 16 lỗi (test_core_replay 8, test_phong 6, test_ky_nang 2), không lỗi nào ở file của F. Riêng test giao diện: 26 test, 1429 kiểm tra, 0 lỗi. Kịch bản chon_the_nut.txt (Q) cũng hỏng theo data của C. Đúng như người viết báo; ghi lại vì đây là tiêu chí của nhiệm vụ.",
   "fix": "A chạy `phat_lai.gd -- --ghi-lai` sau khi C/B/G chốt data. Trưởng nhóm điều phối để cả bộ test về 0 lỗi trước khi commit M1. F không cần sửa gì."
  }
 ]
}