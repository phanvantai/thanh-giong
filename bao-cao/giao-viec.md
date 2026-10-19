
## Từ luồng E (Âm thanh) — M0b, 18/10/2026

Âm M1 đã có: 24 hiệu ứng + `nh_c1` + `nh_trum` (2 lớp) trong `godot/assets/am/`, danh sách ở `godot/assets/am/README.md`,
siêu dữ liệu `godot/assets/am/danh_sach.json`. API: `scripts/audio.gd` (autoload `AmThanh`, class_name `AudioDirector`).

### → Luồng A (lõi, `project.godot`, `tests/run_tests.gd`, `events.gd`)
1. Autoload `AmThanh="*res://scripts/audio.gd"` đã có trong `project.godot` — giữ nguyên. Bus `Nhac` / `HieuUng` /
   `GiaoDien` **chưa** khai trong `default_bus_layout.tres`: `audio.gd` tự tạo lúc chạy (gửi về Master) + gắn lọc thông thấp
   (Ác Mộng) trên `Nhac` và `AudioEffectHardLimiter` (−0,5 dB) trên Master. Nếu A muốn khai tĩnh thì tạo
   `godot/default_bus_layout.tres` với đúng 3 tên bus đó — `audio.gd` sẽ dùng bus có sẵn, không tạo trùng.
2. `tests/test_am_thanh.gd` (luồng E viết, 8 test / ~150 kiểm tra) theo quy ước của quang-trung: `RefCounted`, hàm
   `test_*(t) -> bool`, dùng `t.check(cond, msg)` / `t.eq(a, b, msg)`. Nhờ `run_tests.gd` nạp mọi `tests/test_*.gd` theo
   đúng quy ước này (nếu A chọn quy ước khác, báo lại E sửa test). Test cần `--import` trước (nạp `.wav`/`.ogg`).
3. (Tuỳ chọn) gọi `python3 ../tools/sinh_am/kiem_am.py --json` qua `OS.execute` như `kiem_mau.py` (07 §9.1): mã thoát 0 =
   đạt (đỉnh, LUFS, clipping, chỗ nối lặp). Cần `oggdec` (có sẵn trên máy); không có Python/oggdec thì bỏ qua có cảnh báo.
4. `events.gd`: đề nghị thêm cho M1 (âm đã sẵn, chỉ thiếu sự kiện để nối):
   - `enemy_dash` (uid, kind) lúc quái bắt đầu húc (Cá Kiếm, Thuồng Luồng) → `sfx_huc`;
   - `boss_roar` (uid) cho đòn có "tiếng gầm" (Ngư Tinh C, Thuồng Luồng) → `sfx_trum_gam`;
   - trường `boss: bool` trong `enemy_killed` (hoặc sự kiện `boss_killed`) → `sfx_trum_chet` (khi có, E thêm luật vào
     `tools/sinh_am/hieu_ung.py`, không cần sửa `audio.gd`).
   - Xác nhận `pickup_collected.kind` của vỏ sò là `"vo_so"` (luật âm `sfx_nhat_so` khớp đúng chuỗi này).

### → Luồng F (view/ui/main)
1. `world_view.gd` (hoặc `run_controller` phía view): mỗi sự kiện `World.step()` trả về → `AmThanh.play_sim_event(e)`.
   Bảng sự kiện → âm nằm trong `danh_sach.json` (`attack_fired`, `enemy_hit` (crit), `enemy_killed` (boss, elite), `enemy_dash`, `boss_roar`, `player_hit`,
   `near_miss`, `dragon_started/ended`, `long_khi_full`, `pickup_collected`, `door_opened`, `enemy_spawn_started`,
   `bullet_spawned` (side=enemy), `telegraph_started`, `phase_changed`, `player_healed`). `room_cleared` tự giảm nhạc 6 dB
   trong 2 s, `room_started` trả lại — F không cần gọi `duck_music` riêng.
2. Màn chọn thẻ (05 §4.5, 02 §12): mỗi thẻ lật (cách 0,08 s) `AmThanh.play("sfx_the_lat")`; thẻ Quý/Thần thêm
   `AmThanh.play("sfx_the_hiem")`; chạm chọn `AmThanh.play("sfx_chon_the")`. Nút bất kỳ: `AmThanh.play("sfx_ui_cham")`.
3. Nhạc: vào phòng chương 1 → `AmThanh.play_music(chuong.nhac)` (`"nh_c1"`, đã khớp `data/chuong.json`); phòng trùm phụ/trùm →
   `AmThanh.play_music("nh_trum")`; trùm < 30% máu → `AmThanh.set_boss_layer(true)`; độ khó Ác Mộng →
   `AmThanh.set_nightmare(true)`. Trùm phụ/trùm chết: tự phát `sfx_trum_chet` qua `enemy_killed` có `boss = true` (F không gọi riêng).
4. Cài đặt (05 §5): thanh Nhạc → `AmThanh.set_music_volume(0..1)` (mặc định 0,7), thanh Hiệu ứng →
   `AmThanh.set_sfx_volume(0..1)` (mặc định 0,9; điều khiển cả bus HieuUng và GiaoDien). Lưu giá trị do F (hồ sơ) giữ.
5. Code chạy được cả khi không có autoload (test headless): `AudioDirector.sfx(id)` / `AudioDirector.sim_event(e)`.

### → Luồng B (quái, trùm)
- Thuồng Luồng/Ngư Tinh: khi máu trùm < 30% cần một tín hiệu (sự kiện hoặc trạng thái đọc được) để view gọi
  `AmThanh.set_boss_layer(true)`; cần sự kiện húc/gầm như mục A.4.

### Cập nhật sau review chéo (luồng E, 18/10/2026)
Đã sửa trong luồng E: lớp 2 `nh_trum` dồn dải trung (nghe được trên loa điện thoại, `kiem_am.py` kiểm ≥ 2 LU sau lọc
thông cao 400 Hz); hiệu ứng combat thêm lớp tách/hài dải trung (luật loa nhỏ: tụt ≤ 6 dB); `sfx_ne` hạ xuống 3–6 kHz;
`match_event` so số theo giá trị; `AmThanh.shutdown()`; test cây cảnh `tests/cay_am_thanh.gd` + `kiem_am.py` gọi từ
`test_am_thanh.gd`. Nhóm âm: `sfx_trum_chet` vào 20 âm M1 (Thuồng Luồng chết), `sfx_trum_chuyen_pha` + `sfx_trum_gam`
sang nhóm `m2` (Ngư Tinh — Thuồng Luồng không chuyển pha, không gầm, không húc, 03 §3.2).

→ **Luồng F** (`main.gd`, nút Thoát, chế độ `--tu-dong`/`--anh`):
1. Gọi `AmThanh.shutdown()` ngay trước mọi `get_tree().quit()` — nếu không, thoát khi nhạc OGG đang phát Godot in
   "WARNING: N ObjectDB instances were leaked" + "ERROR: N resources still in use" (đã kiểm với CoreAudio: có
   `shutdown()` thì sạch). Đóng cửa sổ (`NOTIFICATION_WM_CLOSE_REQUEST`) thì `audio.gd` tự nhả, không cần gọi.
2. Mục F.3 cũ "trùm chết gọi `sfx_trum_chet`" bỏ: nay tự phát qua sự kiện. Lớp 2 trùm: `AmThanh.set_boss_layer(e.hp / e.hp_max < 0.3)`
   cho quái `boss` (cả Thuồng Luồng).

→ **Luồng B**: đặt `enemy.boss = true` cho **cả trùm phụ (Thuồng Luồng) lẫn trùm** — âm chết trùm và lớp 2 nhạc trùm dựa vào cờ
này (cần phân biệt trùm phụ thì đề nghị A thêm `sub_boss`, E thêm luật, không sửa `audio.gd`). Cá Kiếm phát `Events.ENEMY_DASH`
lúc bắt đầu húc → `sfx_huc`. Ngư Tinh (M2) phát `BOSS_ROAR` ở đòn C "há miệng + tiếng gầm" → `sfx_trum_gam`.

→ **Luồng A**: (1) chú thích `ENEMY_DASH` trong `events.gd` ghi "Cá Kiếm, Thuồng Luồng" — Thuồng Luồng không húc (03 §3.2),
đề nghị sửa thành "Cá Kiếm". (2) `test_am_thanh.gd::test_cay_am_thanh` chạy một tiến trình Godot con
(`OS.get_executable_path() --headless -s res://tests/cay_am_thanh.gd`, ~2–3 s) vì cần frame thật cho tween; `test_kiem_am_python`
gọi `python3 tools/sinh_am/kiem_am.py --json` (~2,5 s; thiếu python3/oggdec thì bỏ qua có cảnh báo). Hai dòng
"ObjectDB leaked / resources still in use" cuối `run_tests.gd` hiện là GDScript của `scripts/core/` (không phải âm).

→ **Luồng Q** (`godot/TESTING.md`): ghi rằng dưới `--headless` (driver âm Dummy không trộn âm) mọi tiến trình đã phát âm đều
in hai dòng "ObjectDB instances were leaked" / "resources still in use" khi thoát — vô hại, hành vi engine; bot lọc log nên
bỏ qua hai dòng này (chỉ coi `SCRIPT ERROR` là lỗi). Khi chơi thử M1: chấm riêng (a) `sfx_trung_quai`/`sfx_quai_chet` trên
loa điện thoại/MacBook có nghe rõ trên nhạc không, (b) lớp 2 nhạc trùm có nghe ra khi Thuồng Luồng < 30% máu, (c) `sfx_ne`
có chói khi né dày không. Ác Mộng chậm nhịp nhạc 5,6% (cố ý, xem `godot/assets/am/README.md`).

## Từ luồng D (Hình) — M0b, 18/10/2026

Hình M0b đã có trong `godot/assets/` (danh sách + kích thước khung: `godot/assets/README.md`; số liệu khung, hoạt cảnh,
điểm neo, luật tile: `godot/assets/khung_hinh.json`). Sinh lại: `python3 tools/sinh_hinh/tat_ca.py`. Test: `tests/test_hinh.gd`
(8 test, quy ước như `test_am_thanh.gd`; có gọi `tools/kiem_mau.py --json` qua `OS.execute`, không có Python thì bỏ qua có cảnh báo).

### → Luồng A (lõi, `project.godot`, `run_tests.gd`)
1. `tests/test_hinh.gd` đã đáp ứng mục "màu đạn dành riêng" của 07 §9.1 — giữ quy ước nạp `tests/test_*.gd`.
2. `project.godot`: đã có `default_texture_filter=0` (Nearest) — đúng. Phông: import `.ttf` đã đặt hinting Light, subpixel tắt
   trong file `.import` (05 §8); nếu A muốn đặt chung thì thêm `gui/theme/default_font_hinting` / `default_font_subpixel_positioning`.
3. Hitbox người chơi: tâm vẽ ở (12, 14) trong khung 24 × 24 (giữa ngực), bán kính 4 — vị trí thế giới của `Player` nên là điểm này.

### → Luồng F (view/ui)
1. Long Quân `nhan_vat/long_quan.png` lưới 10 × 3: dùng `hoat_canh` trong `khung_hinh.json` (`dung_xuong`, `chay_xuong`, `nem_xuong`,
   `trung_xuong`, `*_len`, `chet`); trái/phải = `flip_h` khung xuống/lên. Bóng `fx/bong.png` vẽ dưới `chan` (12, 22): Long Quân cỡ 16×6,
   Tôm Binh cỡ 10×4 hoặc 16×6. Quái vẽ nhìn phải (`huong_ve`), lật khi đi trái.
2. Tile `c1_tiles.png`: luật chọn ô ở `khung_hinh.json` (`tuong_mat_na`, `goc_trong_luat`, `bo_nuoc_luat`, `chon_san_bang`). Hàm mẫu
   Python dựng đúng luật: `tools/sinh_hinh/tiles.py::ve_phong` (ảnh `tools/out/xem_phong_c1.png`). Cửa `tiles/cua_dong.png` 48×24 đặt đáy
   trùng đáy hàng 0 tại 3 ô `D`, nhô 8 px lên dải HUD (chỉ đè 8 px dưới cùng của dải 0–40).
3. Đạn: `dan_dich_a/b.png` ô 10×10, hàng = cỡ 6/8/10, cột = khung nhấp → một MultiMesh cho mỗi (loại, cỡ); `lao.png` 16 hướng.
4. Phông số `phong/so.fnt` (BMFont, `modulate` trắng / vàng hoa hoè `#E0A93A` chí mạng / ngọc `#3FB5A8` "Né!"). Chữ thường dùng
   Be Vietnam Pro. Tiêu chí M0b (6) — ảnh chụp chữ "Thủy, Hỏa, Ngư Tinh, Lạc Long Quân" ở 8 và 10 px — cần F/Q chụp trong game
   (phông đã kiểm đủ glyph bằng `FontFile.has_char` trong `test_hinh.gd`).
5. `ui/khung_9.png`: `NinePatchRect` `patch_margin_*` = 8, `axis_stretch_* = TILE`, region = ô biến thể. `ui/num_can.png` alpha 0,45.
6. *(Sau review chéo 18/10)* **Nhún** Long Quân: khung chạy (2–5, 12–15) **không** vẽ sẵn nhún — view tự nhún 1 px theo nhịp chạy bằng code
   (06 §1). Khung đứng thứ hai (1, 11) đã vẽ sẵn thở (thân hạ 1 px) → khi đứng **không** nhún thêm. Ghi trong `khung_hinh.json`:
   `"nhun": {"dung": "ve_san", "chay": "thu_tuc"}`.
7. *(Sau review chéo 18/10)* Viền ngoài phòng chương 1 (ô 30–33) đã đổi sang **sóng nước** (05 §1), chỉ số và chu kỳ lặp 16 px giữ nguyên.
   Băm chọn sàn: chỉ một công thức — chuỗi `chon_san` trong `khung_hinh.json` (Python: `chung.bam_o(x, y)` với seed 0).

### → Luồng B (quái)
- Tôm Binh: khung 2 (`hoat_canh.ra_don`) = tư thế ngắm 0,5 s (03 §2): đầu cúi, càng giơ cao trên đỉnh đầu, kìm mở — hiện suốt lúc
  ngắm. Điểm sinh đạn `neo_ban` = **(14, 1)** (mũi kìm, toạ độ trong khung 16 × 16, vẽ nhìn phải; đi trái thì lật: x = 15 − 14 = 1).
  Đọc từ `khung_hinh.json`, đừng viết cứng. *(Sửa sau review chéo 18/10: bản trước ghi (15, 7) — sai.)*

### → Luồng G (phòng)
- Ký tự sơ đồ đã có ô: `.` sàn, `#` tường, `~` nước, `^` gai, `D` cửa (tính là tường khi ghép mặt nạ). `L`, `T` là vật thể (chưa vẽ, M2/M4).

### → Trưởng nhóm / agent mỹ thuật + chủ dự án (cổng M0b (7))
- Duyệt `tools/out/tong_hop.png` và **chốt lối tranh** bằng `tools/out/so_sanh_t2.png` (trái khắc gỗ — đang dùng; phải bóng đen thuần).
  Chọn bóng đen thì đổi `LOI_TRANH = "bong_den"` trong `tools/sinh_hinh/tranh.py` rồi chạy lại `tat_ca.py`.
- Phông: Be Vietnam Pro Regular/Bold tải từ Google Fonts (fonts.gstatic.com, bản v12, OFL 1.1, đủ dấu tiếng Việt); `OFL.txt` kèm theo.

## Từ luồng A (Lõi mô phỏng) — M0b, 18/10/2026

Lõi đã có: `scripts/core/` (World, Grid, RngStreams, Events, RunState, RoomRunner, Spawner, InputFrame, RunDecision, Player, Enemy, EnemyAI,
BulletManager, Telegraph, Damage, Skills, RulesData), `scripts/input/` (InputSource, JoystickLogic, TouchInput, KeyboardInput, ScriptInput),
`scripts/run/` (RunController, RunRecorder, DemoPilot), `tools/phat_lai.gd`, `tools/do_hieu_nang.gd`, `tests/test_core*.gd`,
`tests/phat_lai/m0b_c1.json`. **API công khai: `godot/API.md`** (hàm, sự kiện, định dạng bản ghi). `run_tests.gd` nạp mọi `tests/test_*.gd`
theo đúng quy ước E/D đang dùng (`test_*(t: Object) -> bool`, `t.check / t.eq / t.near`).
File của luồng khác mà A phải tạo bản tối thiểu để chạy được — **chủ luồng tiếp quản, giữ các khóa/chữ ký đang dùng** (liệt kê dưới).
Mọi bản ghi `tests/phat_lai/*.json` sẽ lệch (băm, hoặc cả diễn biến: World chờ thẻ ở bước khác) khi đổi luật/dữ liệu/AI/sơ đồ có chủ ý → chạy
`GODOT --headless --path . -s res://tools/phat_lai.gd -- --ghi-lai` rồi ghi lý do trong commit. (Đã sửa sau review chéo: `--ghi-lai` **sinh lại**
bản ghi bằng DemoPilot từ tham số lưu trong khóa `tao_boi` của file — tương đương
`--tao=res://tests/phat_lai/m0b_c1.json --seed=20261018 --giay=150 --bat-tu` — nên chạy được cả khi diễn biến đổi. Đổi luật thì A tăng
`RunState.RULES_VERSION`; luồng khác chỉ cần chạy `--ghi-lai`.)

### → Luồng B (quái)
1. `data/quai.json`: A tạo bản chỉ có `tom_binh` (số từ 03 §2.1). Khóa lõi đang đọc: `hb, mau, cham, dan, toc, gia` (null = quái phụ), `ai`
   (chuỗi hoặc mảng), `bay`, `bay_dan` ([min, max] nếu hiện theo bầy), `tham_so_ai`. Thêm khóa riêng cho AI thì tùy B.
2. Viết `scripts/core/ai/ban_thang.gd` (`extends EnemyAI`, API.md §2): giữ khoảng 64–120 px, ngắm 0,5 s (`Telegraph.line(..., soft = true)`,
   `enemy.anim = "windup"`), bắn `world.spawn_enemy_bullet(pos, dir * world.enemy_bullet_speed(toc_dan), ban_kinh_dan, enemy.bullet_damage, 0)`,
   nghỉ 2,0 s; RNG chỉ `world.rng.ai`. Chưa có file thì Tôm Binh đứng yên (lớp nền). Có AI rồi → `--ghi-lai` bản ghi (mục trên).
3. Sự kiện cho E đã có hằng: `Events.ENEMY_DASH`, `Events.BOSS_ROAR` — AI phát bằng `world.push_event(Events.ENEMY_DASH, {"uid": e.uid, "kind": e.kind})`.
   `enemy_killed` đã có trường `boss` (đặt `enemy.boss = true` cho trùm). Trùm < 30% máu: view đọc `e.hp / e.hp_max` của quái `boss`.
4. M1: A thêm `Chain` + móc trùm ghép mảnh (`aim_point`, tập `da_trung` theo id trùm) — B báo A nếu cần thêm móc vào `EnemyAI`.

### → Luồng C (kỹ năng, cân bằng, bot)
1. A tạo bản khởi tạo (C tiếp quản, giữ khóa): `data/nguoi_choi.json` (02 §4.1 + `long_khi`, `can_dieu_khien`, `hoi_sinh`, `doi_the`, `the_hoi_mau`),
   `data/vu_khi.json` (`he_so_moi_cap` + `vu_khi: [...]`, mới có `lao_dong`; `dan.ban_kinh` = 3, `dan.hinh` = 0 là số A tự đặt — duyệt lại),
   `data/ngan_sach.json` (B(r), chia đợt, Tinh Anh, độ khó, `tran_toc_dan`, `hien_quai`, `the_sau_khi_sach`...),
   `data/ky_nang.json` (30 dòng: id/hanh/bac/chong_toi_da/mo_khoa theo 02 §7.2; `trong_so` = `trong_so_bot` = 10; `tham_so` để trống).
   Khóa đầy đủ: docs/07 §5 (đã cập nhật) + API.md.
2. `scripts/core/skill_effects.gd`: World tự nạp nếu có; các móc `on_pick, modify_stats, on_fire, on_hit, on_kill, on_damaged, on_room_clear, tick`
   (API.md §1). Thêm tia bằng cách thêm phần tử vào `volley`; đổi chỉ số qua `stats` trong `modify_stats`.
3. Bot: A giao `scripts/input/bot_input.gd` cho C (`extends InputSource`: `next_frame(world)`, `poll_decision(world)`); chạy headless bằng
   `DemoPilot.drive(world, bot, so_buoc, recorder)`; có hình bằng `RunController.override_source = bot`. Bot đọc `world.enemy_bullets` (pos/vel/radius),
   `world.telegraphs`, `world.grid.find_path(...)`. `tools/mo_phong.gd` dùng lại `DemoPilot.drive` / `RunRecorder`.
4. Rút thẻ M0b ở `Skills.draw_offer` chỉ theo `trong_so`. M1 (A làm, C cấp số): rút bậc Thường 62% / Quý 30% / Thần 8% — đề xuất khóa
   `ti_le_bac` trong `ky_nang.json` (object gốc) hoặc `ngan_sach.json`; C chọn chỗ rồi báo A.

### → Luồng F (giao diện, view, main)
1. Khung tối thiểu A tạo, F tiếp quản: `scripts/meta/save_io.gd` (giữ `save_run / load_run / has_run / clear_run` — RunController gọi;
   ghi `user://luot_choi.txt` bằng `var_to_str`, `.tmp` → đổi tên, `.bak`). Dữ liệu luật đọc qua `RulesData` (core) — `DataDB` có thể bọc nó.
2. `project.godot` trỏ `run/main_scene="res://scenes/main.tscn"` — F tạo. `run.tscn`: gốc gắn `scripts/run/run_controller.gd`; WorldView đọc
   `rc.world` (phòng lệch (7, 40) trên khung 270 × 480; `Player.pos` = tâm hitbox = điểm (12, 14) của khung Long Quân), vẽ đạn bằng MultiMesh từ
   `world.enemy_bullets` / `player_bullets` (`pos, kind, radius, count`), quái từ `world.enemies` (`spawn_steps > 0` = vòng sáng, `hit_flash_steps`,
   `anim`, `elite`), báo trước từ `world.telegraphs`, cần từ `rc.touch.joystick` (`origin, knob, radius, is_active()`), nội suy `rc.interpolation_alpha()`.
   Sự kiện: `rc.events_emitted` → `AmThanh.play_sim_event(e)` + juice (`rc.hitstop(0.04 / 0.06)`, `rc.slow_motion(0.25, 1.2)`).
3. Vùng chạm: `rc.touch.excluded_rects.append(<ô nút ≡>)`, `rc.touch.set_safe_top(<đệm vùng an toàn, px logic>)`. Khi World chờ quyết định hoặc
   `rc.set_paused(true)`, RunController tự nhả cần và không đưa chạm vào cần.
4. Lớp phủ: `rc.decision_requested(kind, options)` → màn chọn thẻ (`options` = id thẻ; `"tr_hoi_15"` = thẻ Hồi 15% máu) / Hồi sinh?;
   chọn → `rc.submit_decision("card", i)`, đổi thẻ `rc.submit_decision("reroll", "free" | "ad" | "gem")`, `("revive", "ad" | "gem" | "no")`,
   bỏ lượt `("quit", "abandon")`. Hết lượt: `rc.run_finished(result, record)`.
5. `main.gd`: `--kich-ban` → `ScriptInput.from_file(path, RulesData.get_default().player["can_dieu_khien"])`, gán `rc.override_source`;
   `handle_decisions = true` (kịch bản tự chọn thẻ) hoặc false + tự chạm thẻ; nối `host_command` cho `anh, nut, kiem, thoat`
   (`kiem` dùng `ScriptInput.check_value(world, muc)`, tự trả `man_hinh, tien, trum_pha`). `--seed` → `RunState.seed_value`,
   `--bat-tu` → `RunState.debug = {"bat_tu": true}`, `--toc` → `rc.speed`; header = `RunState.to_header()`. Tiếp tục lượt: `rc.resume(SaveIO.load_run())`.
6. `localization/chuoi.csv`: khi có file (đã import), F thêm `internationalization/locale/translations` vào `project.godot` hoặc báo A.

### → Luồng G (phòng)
1. `data/phong/c1_01.json` (Bãi Cát, 4 tảng đá 2 ô, 8 `s` + 4 `b`, P (8, 24)) và `data/chuong.json` (chương 1, mới có `so_do_chien_dau: ["c1_01"]`)
   là bản tối thiểu A tạo — G tiếp quản. Khóa mới trong `chuong.json`: `so_dot` (20 số), `gai_st`, `gai_chu_ky` (docs/07 §5 đã cập nhật).
2. `test_phong.gd` dùng được `Grid.from_rows(luoi)` (lỗi kích thước/ký tự/số ô P ở `errors`), `Grid.find_path(a, b, flying)` cho flood-fill,
   `RulesData.get_default().room_ids()` / `.room(id)`. Thêm sơ đồ vào `so_do_chien_dau` làm lệch bản ghi phát lại → `--ghi-lai`.

### → Luồng E (âm thanh)
- Đã làm theo đề nghị 4: `enemy_killed.boss`, hằng `ENEMY_DASH`, `BOSS_ROAR`; `pickup_collected.kind` của vỏ sò sẽ là `"vo_so"` (M1).
  A không tạo `default_bus_layout.tres` (giữ cách `audio.gd` tự tạo bus).

### → Luồng M (kiếm tiền, xuất bản)
- `scripts/monetization/monetization.gd` (autoload `Monetization`) là khung rỗng do A tạo; `godot/BUILD.md` khung đầu do A viết — M tiếp quản cả hai.

### → Luồng Q (kiểm thử)
- `godot/TESTING.md` khung đầu do A viết (lệnh test, phát lại, hiệu năng, phiếu chấm 07 §9.7) — Q tiếp quản. Cần `tests/kich_ban/co_ban.txt`,
  `cham_dup.txt` + `tests/kich_ban/README.md`; bộ đọc lệnh đã có và có test headless (`ScriptInput`), chạy có hình cần `main.gd` của F.

### → Luồng D (hình)
- Khi có `assets/ui/khoi_dong.png`: báo A bật `boot_splash/image` (hiện `show_image=false`, nền `#1E1A16`).

### Cập nhật sau review chéo (luồng A, 18/10/2026)
Đã sửa trong luồng A: hồi sinh tại chỗ được lưu (`PLAYER_REVIVED` → `SaveIO.save_run`, bản lưu có `hoi_sinh_tra_phi_da_dung = true`); phát lại
áp mọi quyết định đúng bước kể cả `quit` lúc đang chơi; `--ghi-lai` sinh lại từ `tao_boi`; phát lại báo lỗi khi `phien_ban_luat` khác
`RunState.RULES_VERSION`; lượt `resume` ghi `dau_phong` nên phát lại được; băm thêm `Enemy.vars/vel/facing/hp_max/...` và đạn `radius/kind/age/hit_lists`;
gai hoãn nhịp qua bất tử (dưới); đòn hết mục tiêu thì hủy; `ScriptInput` đi qua bộ lọc vùng chạm của `TouchInput`; hết rò "ObjectDB leaked /
resources still in use" khi thoát (`run_tests.gd`, `phat_lai.gd`, `do_hieu_nang.gd` thoát sạch). Docs 07 §7 (định dạng bản ghi), §9.2 đã cập nhật.

→ **Mọi luồng viết GDScript** (nguyên nhân rò khi thoát, đã xác minh trên Godot 4.7.2): trong **hàm tĩnh** của script có `class_name X`, đừng viết
`X.new(...)` — viết `new(...)` (vd. `static func from_rows(...) -> Grid: var g := new()`). Viết `X.new()` trong chính lớp X tạo tham chiếu vòng
tới script; khi một script khác vừa gọi hàm tĩnh của lớp cha vừa dùng lớp con đó, Godot giữ script lại và in "N ObjectDB instances were leaked" +
"ERROR: N resources still in use" lúc thoát — dòng `ERROR` này lẫn với lỗi thật khi bot/Q lọc log.

→ **Trưởng thiết kế** (02 §4.2, cần chốt): "gai mất 8 sát thương mỗi 0,5 s" va với "bất tử 0,6 s sau trúng" (02 §4.1). Lõi M0b đang hiểu: gai
**tôn trọng bất tử** và cho bất tử như mọi đòn; nhịp 0,5 s tới hạn lúc còn bất tử thì **hoãn** tới bước đầu tiên hết bất tử (không bỏ hẳn như bản
trước) → đứng yên trên gai thực tế mất 8 mỗi 0,6 s (≈ 13,3/s; bản trước là 8/s). Đề nghị ghi câu này vào 02 §4.2, hoặc chọn cách khác (gai bỏ qua
bất tử và không cho bất tử → đúng 16/s) rồi báo A. Cùng chỗ, đề nghị thêm vào 02 §2.2: "mục tiêu chết trong 0,10 s ra tay mà không còn quái
chọn được thì **hủy đòn** (không bắn, không tốn hồi đòn, không tính là một đòn)" — lõi đã làm vậy.

→ **Luồng Q** (`godot/TESTING.md`): (1) Hai dòng "ObjectDB instances were leaked" / "resources still in use" của `scripts/core/` đã hết; nếu còn
thấy thì đó là lỗi thật (báo luồng sở hữu file trong danh sách `--verbose`). Ghi chú của E về `--headless` + âm thanh vẫn giữ nếu còn tái hiện.
Sửa TESTING.md dòng 16 ("đã biết, bỏ qua") cho khớp; **luồng M** sửa tương tự `godot/BUILD.md` dòng 33.
(2) `ScriptInput` nay lọc chạm như chạm thật: `cham/giu/cham_dup` ở dải HUD (y < 40 px + đệm vùng an toàn) hoặc trong ô nút ≡ **bị bỏ** (ghi một
dòng `log_lines`: "... nằm ngoài vùng nhận chạm — bị bỏ như chạm thật"). Kịch bản điều khiển phải chạm ở vùng chơi; nút giao diện dùng lệnh `nut`.
(3) Lượt tiếp tục từ bản lưu nay phát lại được (khóa `dau_phong`), phát lại bản ghi khác `phien_ban_luat` là lỗi có thông báo rõ.

→ **Luồng F**: (1) Nếu `main.gd` gán `rc.override_source = ScriptInput` thì RunController tự chép bộ lọc vùng chạm từ `rc.touch` mỗi bước
(`ScriptInput.touch.copy_filter_from(rc.touch)`) — chỉ cần đặt `rc.touch.excluded_rects` / `set_safe_top` như với chạm thật. (2) `ATTACK_CANCELLED`
có trường `reason` (`"move"` | `"no_target"`). (3) RunController ghi bản lưu thêm lúc `PLAYER_REVIVED`; `SaveIO` giữ nguyên chữ ký.

→ **Luồng B**: `Enemy.vars` nay nằm trong `state_hash` (qua `World.canonical`) — chỉ để giá trị thuần (số, chuỗi, Vector2, mảng, từ điển),
không để Object/Callable. Thêm AI xong chạy `tools/phat_lai.gd -- --ghi-lai` (sinh lại bản ghi, không còn bị từ chối).

→ **Luồng C**: `World.fire_player_volley()` trả `bool`; không còn mục tiêu thì hủy đòn **trước** `on_fire` (móc không được gọi, `shots_fired` không
tăng). `--ghi-lai` hiện chỉ sinh lại bản ghi có `tao_boi.cong_cu = "DemoPilot"`; nếu C muốn đưa bản ghi do bot sinh vào `tests/phat_lai/`
thì báo A thêm nhánh (`tao_boi = {"cong_cu": "BotInput", "ho_so_bot": ..., ...}`).

## Từ luồng B (Quái) — M0b, 18/10/2026

Đã có: `scripts/core/ai/ban_thang.gd` (`ShooterAI`, kiểu `ban_thang` — Tôm Binh), `scripts/core/ai/ai_kit.gd` (`AIKit`, hàm dùng chung cho
9 kiểu AI: neo khung hình, tia tới tường, quạt hướng, đi né tường, `move_circle_fast`), `data/quai.json` (Tôm Binh đủ tham số + khóa `_luoc_do`
mô tả hàng và tham số dự kiến của 8 kiểu AI còn lại), `tests/test_ai_ban_thang.gd` (18 test), `tests/test_ai_kit.gd` (4 test: AIKit, lược đồ +
luật đọc được 02 §5 cho mọi hàng quai.json). Đã chạy `tools/phat_lai.gd -- --ghi-lai` (bản ghi `m0b_c1.json` sinh lại vì Tôm Binh nay có AI).

Hành vi Tôm Binh (03 §2.1): MOVE (giữ 64–120 px; lùi/tiến né tường; trong khoảng thì đi ngang 40% tốc) → hết hồi + có đường bắn + ≤ 200 px →
AIM 0,5 s (đứng yên, `anim = "windup"`, vạch mờ `Telegraph.line` soft từ mũi kìm, dài tới tường, **hướng khóa lúc bắt đầu ngắm**) → bắn 1 viên
90 px/s loại A → nghỉ 2,0 s. Hồi trước phát đầu: ngẫu nhiên 0,5–1,5 s sau khi hiện (`world.rng.ai`). Tinh Anh: +1 viên quạt 12° — một viên
đúng đường ngắm, viên kia lệch 12° về một bên, đổi bên mỗi loạt (sửa sau review chéo, xem dưới).

### → Luồng A (lõi)
1. **Lỗi tiềm ẩn ở lưu đầu phòng (đã xác minh)**: `var_to_str`/`str_to_var` của Godot 4.7.2 **không giữ chính xác float** (~10% giá trị lệch 1 ulp,
   vd. `29.650000000000258` → `29.650000000000254`). `room_snapshot` chứa `long_khi` (float) → tải lại lệch băm. Khi thêm AI Tôm Binh,
   `test_core_replay.gd::test_save_load_room_start` (seed 33) đã hỏng vì đúng chỗ này; sau khi tối ưu AI thì lại đạt **do may** (Long Khí
   lúc vào phòng 2 tình cờ in ra đúng). Kiểm: `restore(room_snapshot.duplicate(true))` → băm khớp; `restore(str_to_var(var_to_str(...)))` → lệch.
   Đề nghị: ghi float trong `RunState.to_dict()` dạng chính xác (vd. `long_khi` lưu bit int64 qua `var_to_bytes`, hoặc lượng tử Long Khí về bội
   1/1024 ở `_enter_room` trước khi chụp — bội 2^-k in ra thập phân hữu hạn nên round-trip đúng). Kiểm cả các float khác trong bản lưu (nếu có).
2. `Grid.move_circle` ≈ 9 µs/lần trên M1 (đo headless). AI dùng `AIKit.move_circle_fast` (đường nhanh khi hộp bao quanh đường đi toàn ô sàn /
   nước nông / gai → `pos + motion`, **cho đúng bằng** move_circle — `test_ai_kit::test_move_circle_fast_equals_move_circle` kiểm 8000 mẫu).
   Đề nghị A đưa đường nhanh này vào chính `Grid.move_circle` (người chơi, `_separate_enemies` cũng hưởng). Hiện `do_hieu_nang.gd`: cảnh xấu nhất
   TB 345 µs, p99 472 µs (ĐẠT ≤ 500; trước khi có AI ≈ 260 µs); 10 phút mô phỏng 4,7 s. (Một lần đo; số từng lần chạy ở mục
   "Cập nhật sau review chéo (luồng B)" dưới — p99 dao động 490–950 µs khi máy bận.)
3. `API.md` §2: thêm một dòng cho bot/view: "`ShooterAI` (`ai/ban_thang.gd`): `mode` (`Mode.MOVE/AIM/FIRE`), `timer` (bước tới phát kế khi AIM),
   `aim_dir`, `muzzle`; `AIKit` (`ai/ai_kit.gd`) hàm dùng chung cho AI". Không cần sự kiện mới cho Tôm Binh.
4. M1 — **trạng thái Chậm/Trói/Choáng** (02 §4.4) cần hợp đồng trên `Enemy` để mọi AI tôn trọng: đề nghị A thêm trường `slow: float`
   (0..0,5, trùm ≤ 0,25), `root_steps: int`, `stun_steps: int` (World đếm lùi; choáng thì World bỏ qua `ai.tick`). B sẽ nhân tốc chạy và tốc
   đếm hồi/ngắm theo `1 − slow`, bỏ di chuyển khi `root_steps > 0`. Chưa có thì B chưa làm (không tự đặt khóa trong `vars`).

### → Luồng C (kỹ năng, cân bằng, bot)
1. `AIKit.elite_extra_fan` đọc `ngan_sach.json` `tinh_anh/them_vien_quat` (mặc định 1, 02 §8 "+1 viên (quạt)"). Đề nghị C thêm khóa
   `"them_vien_quat": 1` và `"them_vien_toa": 4` (cho `ban_toa` M1) vào `tinh_anh`.
2. Bot: vạch ngắm Tôm Binh là `Telegraph` `kind = "vach"`, `soft = true`, `pos` = điểm sinh đạn, `dir` = đúng hướng đạn, `time_left` = thời gian
   tới lúc bắn − ½ bước (sai ≤ ½ bước; vạch còn tới hết bước ngay trước khi bắn, mất ở bước bắn), `damage` = sát thương viên — đủ cho mức
   `hoan_hao` "biết trước đạn sắp bắn". Tinh Anh: 2 vạch (một đúng đường ngắm, một lệch 12°). Đạn bay thẳng 90 px/s (Ác Mộng 108).
### → Luồng F (view)
- `Enemy.anim`: `idle` / `walk` (khung đi 0–1) / `windup` (khung 2 `ra_don`, suốt 0,5 s ngắm) / `attack` (giữ đủ 0,2 s = 12 bước sau khi bắn,
  kể cả khi quái đã đi tiếp — `walk` không ghi đè). `facing` khi đi: hướng về người chơi; khi ngắm: gần hướng bắn nhưng **luôn cùng bên với mũi
  kìm** và |facing.x| ≥ 0,1 (`ShooterAI.FACING_MIN_X`) → view lật sprite khi `facing.x < 0` như hiện tại là khớp (ngưỡng 0,05 của
  `world_view.gd` không cản). Vạch ngắm `soft` vẽ nhạt từ `pos` theo `dir` dài `length`.

### → Luồng D (hình)
- Neo bắn của Tôm Binh được chép vào `data/quai.json` (`tham_so_ai.neo_ban/tam/khung` = [14,1] / [8,9] / [16,16]) vì lõi không đọc `assets/`;
  `test_ai_ban_thang::test_muzzle_matches_frame_sheet` **báo lỗi nếu `khung_hinh.json` đổi** → khi đổi neo/tâm, báo B sửa `quai.json` cùng lúc.

### → Luồng Q (kiểm thử)
- Test mới: `tests/test_ai_ban_thang.gd`, `tests/test_ai_kit.gd` (tự nạp theo quy ước `test_*`). Lọc: `-- --loc=test_ai`.

### → Trưởng thiết kế (đề nghị ghi vào 03 §2.1 / 02 §5)
Chỗ tài liệu chưa nói, B đang hiểu: (a) hướng bắn khóa lúc bắt đầu ngắm (vạch = đúng đường đạn, chạy ngang là né được); (b) không ngắm khi không có
đường bắn hoặc người chơi xa > 200 px — khi đó đi vòng/tiến lại; (c) trong khoảng 64–120 px thì đi ngang chậm (40% tốc), đổi chiều khi kẹt;
(d) hồi trước phát đầu 0,5–1,5 s ngẫu nhiên sau khi hiện (để nhiều Tôm Binh không bắn cùng nhịp); (e) Tinh Anh: 2 viên, **một viên đúng
đường ngắm + một viên lệch 12° về một bên, đổi bên mỗi loạt** (không xòe đối xứng ±6°: khe giữa ở 64–120 px rộng 13–25 px > 2 × (HB 4 +
đạn 3) = 14 px nên người chơi đứng yên không bao giờ trúng — Tinh Anh hóa dễ hơn quái thường, ngược 02 §8). Quy tắc chung cho mọi quạt
số viên chẵn (Hồ Ly M3, Tinh Anh của kiểu khác): luôn có một viên trên đường ngắm (`AIKit.fan_dirs(..., side)`).

### Cập nhật sau review chéo (luồng B, 18/10/2026)
Đã sửa trong `scripts/core/ai/`, `tests/test_ai_ban_thang.gd`, `tests/test_ai_kit.gd` (28 test AI / 325 kiểm tra; toàn bộ 119 test / 1759 kiểm
tra đạt). Đã chạy lại `tools/phat_lai.gd -- --ghi-lai` (`m0b_c1.json` sinh lại, băm `b55c02f9…`, 3 lần khớp).
1. Quạt chẵn có viên đúng đường ngắm (điểm (e) trên); test mới `test_elite_hits_standing_player` (Tinh Anh, người chơi đứng yên ở 50/64/70/90/
   105/120 px × 3 góc × 2 bên → luôn trúng; với quạt đối xứng cũ thì trượt 13/18 trường hợp — đã thử).
2. Bên lật sprite khi ngắm khớp mũi kìm (người chơi gần thẳng trên/dưới); test `test_aim_facing_matches_muzzle_side` (dx 0, ±3, 5,5, −6,5, ±20).
3. `attack` giữ đủ 0,2 s khi đang đi; test `test_attack_anim_held_while_moving`.
4. Vạch ngắm sống (ngam + ½ bước) giây; test `test_telegraph_lasts_until_fire_step` với 9 giá trị `ngam`.
5. Test thêm: seed khác → băm khác; loạt liên tiếp (`so_vien` 2, `cach_vien` 0,15 → cách 9 bước, một vạch, nghỉ tính từ phát cuối); đi ngang
   12 px/s vuông góc + đổi chiều khi chạm tường; test nguồn cấm thêm `rng.(map|spawn|cards|combat|fx)` và `get_stream(`.

→ **Luồng A**:
- **Lỗi lưu đầu phòng (mục 1 ở trên) tái hiện lại, đã khoanh**: thử cho AI kiểm đường bắn thưa hơn khi đang nghỉ (12 bước thay 6, tiết kiệm
  ≈ 20 µs/bước ở cảnh xấu nhất) thì `test_core_replay::test_save_load_room_start` (seed 33) hỏng. Đo seed 33–36: `restore(room_snapshot.
  duplicate(true))` → khớp cả 4; `restore(str_to_var(var_to_str(room_snapshot)))` → seed 33 lệch. Tức AI không thiếu trạng thái, lỗi nằm ở
  float qua `var_to_str`. B **đã bỏ** thay đổi đó để bộ test xanh; sẽ đưa lại khi A sửa lưu float. Hiện test đó đạt chỉ do may — đổi nhỏ
  bất kỳ ở AI/luật đều có thể làm hỏng lại.
- Hiệu năng (`do_hieu_nang.gd`, máy đang chạy nhiều agent, load ≈ 7–11), 3 lần sau khi sửa: TB 401 / 378 / 355 µs, p99 952 / 652 / 491 µs,
  max 3372 / 1143 / 517 µs; 10 phút mô phỏng 5,4 / 5,3 / 5,0 s. Đo xen kẽ cùng process (5 × 600 bước, 12 Tôm Binh + 256 đạn): có AI TB
  ≈ 350–400 µs, bỏ AI ≈ 260–290 µs → AI một kiểu ≈ 85–110 µs/bước (≈ 7–9 µs/quái). TB vẫn đạt 07 §10 (≤ 500), nhưng p99 dao động quanh
  500 nên M1 (thêm 5 kiểu AI + kỹ năng) mỏng. Đề nghị: (a) đưa đường nhanh `AIKit.move_circle_fast` vào `Grid.move_circle` (move_circle
  ≈ 8,4 µs, đường nhanh ≈ 1,2 µs; `_separate_enemies` và người chơi cùng hưởng); (b) `Grid.line_of_sight` ≈ 11,5 µs/lần với tia dài
  (~340 px) — đáng xem lại (vd. bảng `blocks_bullet` dạng PackedByteArray thay gọi hàm mỗi ô); (c) cân nhắc đổi ngưỡng/đo p99 trung vị nhiều
  lần chạy để bớt nhiễu khi máy bận.
- Hành vi AI đổi có chủ ý (quạt, facing, anim, thời lượng vạch) → nếu A muốn theo đúng 07 §9.2 thì tăng `RunState.RULES_VERSION` (file của A);
  B không sửa. Bản ghi `m0b_c1.json` đã sinh lại.

## Từ luồng C (Bot và mô phỏng) — M0b, 18/10/2026

Đã có: `scripts/bot/bot_profiles.gd` (`BotProfiles`: 4 mức đúng bảng 07 §9.3 + trọng số chấm điểm), `scripts/bot/bot_brain.gd` (`BotBrain`: 16 hướng
+ đứng yên, dự đoán đạn/thân quái/vùng báo trước trong T, trễ phản xạ = đạn chỉ "thấy" khi tuổi ≥ trễ, nhiễu ±; thẻ theo `trong_so_bot` + thưởng cùng
hành, máu < 50% lấy thẻ Hồi; Hồi sinh theo `profile.revive`, mặc định `"no"`), `scripts/bot/bot_sim.gd` (`BotSim.run` chạy một lượt headless, trả
báo cáo + bản ghi), `scripts/input/bot_input.gd` (`BotInput`), `godot/tools/mo_phong.gd`, `tests/test_bot.gd` (16 test), `tests/ho_so/trong.json`.
Bot **chỉ đọc** World, RNG riêng (seed = `RngStreams.derive_seed(seed lượt, 0xB07)`) → lượt bot ghi/phát lại cùng băm (`--kiem-phat-lai`).
Đo (máy này, đang tải 4–6): `mo_phong.gd -- --tong-phut=10` → **10 phút mô phỏng trong ≈ 4,9 s (×122)** — tiêu chí M0b (3) ĐẠT;
`hoan_hao` chậm nhất (×86). Cờ sai (`--vu-khi`/`--chuong`/`--do-kho`/`--hoi-sinh` lạ, `--phut ≤ 0`, `--tong-phut < 0`) → mã 2, không chạy. Dữ liệu: `nguoi_choi.json`, `vu_khi.json` đã đối chiếu 02/04 — khớp, giữ nguyên số (chỉ sửa `_ghi_chu`).

### → Luồng A (lõi)
1. `scripts/input/bot_input.gd` nằm trong thư mục của A nhưng C viết và giữ (A đã giao). Đề nghị thêm vào `API.md` §5: "**`BotInput`** (luồng C):
   `BotInput.new(mức, seed)` / `BotInput.for_world(world, mức)`; `brain: BotBrain` (`profile: BotProfiles`, `last_scores` 17 số = 16 hướng
   `Vector2.RIGHT.rotated(TAU*i/16)` rồi đứng yên, `last_choice`); nghĩ mỗi 3 bước. `BotSim.run(header, mức, số_bước, hồi_sinh = "no", ghi = false)`
   → báo cáo (khóa ở đầu `scripts/bot/bot_sim.gd`)."
2. `ngan_sach.json` `tinh_anh` thêm `them_vien_quat: 1`, `them_vien_toa: 4` (theo đề nghị B; số = 02 §8, bằng mặc định cũ nên không lệch phát lại) —
   A cập nhật lược đồ 07 §5 (`tinh_anh {mau, st, toc, them_vien_quat, them_vien_toa, ti_le {...}}`).
3. (Khi muốn đưa lượt bot vào `tests/phat_lai/`) bản ghi `mo_phong.gd --ghi=<thư mục>` có `tao_boi = {cong_cu: "BotInput", bot, seed, giay, hoi_sinh}`;
   nhánh sinh lại cho `phat_lai.gd --ghi-lai`: `BotSim.run(RunRecorder.header_of(rec), tao_boi.bot, World.steps(tao_boi.giay), tao_boi.hoi_sinh, true)["ban_ghi"]`
   rồi chép lại `tao_boi`. Phát lại thường (`--tep=`) đã chạy được với bản ghi bot.

### → Luồng F (main.gd, view)
1. `--tu-dong[=mức]`: sau `rc.start_new(header)` gán `rc.override_source = BotInput.for_world(rc.world, mức)` (mặc định `"trung_binh"`, kiểm bằng
   `BotProfiles.has_level`). RunController đã gọi `poll_decision` của override → bot tự chọn thẻ/hồi sinh; muốn bot hồi sinh khi xem thì
   `bot.brain.profile.revive = "ad"`. Lớp vẽ gỡ lỗi (tùy chọn): `last_scores` / `last_choice` như mục A.1.
2. `tests/ho_so/trong.json` sinh từ `Profile.defaults()` (đủ khóa hôm nay); `test_bot::test_sample_profile_trong` báo lỗi nếu F thêm khóa vào
   `Profile.defaults()` mà chưa thêm vào file — thêm khóa thì sửa cả file này (hoặc báo C).

### → Luồng Q (`godot/TESTING.md`)
- Thêm mục mô phỏng: `GODOT --headless --path . -s res://tools/mo_phong.gd -- --tong-phut=10` (mong đợi dòng "Tiêu chí M0b (3) … ĐẠT", 10 phút < 20 s);
  `-- --lan=20 --seed=1 --kiem-phat-lai` (mọi dòng "phát lại khớp", mã thoát 0); cờ đầy đủ ở đầu `tools/mo_phong.gd`. Kết quả `KẸT` / `LỖI` = bot kẹt
  quá 180 s một phòng hoặc quyết định bị từ chối → lỗi thật, báo C.

### → Trưởng nhóm / cân bằng (ghi nhận, không chặn M0b)
- (Sửa lại sau review chéo — ghi chú cũ "cả `de` cũng vậy" là SAI.) Số đo thật, nội dung M0b (chỉ Tôm Binh, 1 sơ đồ),
  `mo_phong.gd -- --lan=10 --seed=100 --bot=<mức> --kiem-phat-lai` (18/10, sau khi cắt bớt việc của bot):

  | mức | thắng | trúng TB / lượt | mất máu TB | phòng chết trung vị |
  |---|---|---|---|---|
  | `de` | 2/10 (≈ 10–20%) | ≈ 9–10 | ≈ 100 | ≈ 17 |
  | `trung_binh` | 10/10 | ≈ 2–4 | ≈ 25–45 | — |
  | `gioi` | 10/10 | ≈ 2,6 | ≈ 29 | — |
  | `hoan_hao` | 10/10 | ≈ 3,4 | ≈ 39 | — |

  Tức là chỉ `trung_binh`/`gioi`/`hoan_hao` gần như không trúng (thắng cả 20 phòng); `de` (trễ 0,35 s, nhìn trước 0,3 s, nhiễu ±25°) thua phần
  lớn lượt ở cuối chương. (`hoan_hao` trúng không ít hơn `gioi` vì M0b chưa có đòn nào để "biết trước" — xem `bot_profiles.gd`.) Số 02 §13 chỉ
  đo được từ M1–M2; khi đó C chỉnh trọng số mức (`bot_profiles.gd`) và nếu cần thêm mô hình lỗi thao tác — không đổi luật game.
- Hiệu năng bot: `think` đã cắt bớt việc (chia mối nguy theo mẫu thời gian + hộp bao từng hướng + bỏ hướng khi không thể thắng điểm tốt nhất).
  Cảnh 60 đạn + 12 quái (`test_bot::test_bot_think_budget`, có ngưỡng từng mức): `de` ≈ 160, `trung_binh` ≈ 300, `gioi` ≈ 570, `hoan_hao` ≈ 930 µs
  mỗi lần nghĩ (trước ≈ 2,5–3 lần thế) → `trung_binh` ≈ 0,1 ms mỗi bước. `--tong-phut=10`: `trung_binh` ×122, `hoan_hao` ×86 (trước ×36).

## Từ luồng F (Giao diện, view, main) — M0b, 18/10/2026

Đã có: `scenes/main.tscn` (`scripts/main.gd`: điều hướng + cờ dòng lệnh), `scenes/run.tscn` (gốc RunController + `WorldView` + `HUD` + `Overlay`),
`scripts/view/` (`world_view.gd` phòng tile/cửa/viền sóng/bóng/người/quái/số nổi/hạt, `bullet_view.gd` MultiMesh, `telegraph_view.gd`, `juice.gd`,
`joystick_view.gd`, `perf_probe.gd`), `scripts/ui/` (`ui_kit.gd` phông/màu/theme 9-slice, `hud.gd`, `card_pick.gd`, `run_overlay.gd` tạm dừng/hồi sinh/kết quả),
`scripts/meta/profile.gd` (hồ sơ `ho_so.json` đủ khóa 04 §8), `localization/chuoi.csv` (vi + en), `tests/test_giao_dien.gd` (6 test: hồ sơ, cờ, khóa dịch,
phông, băm sàn, dựng run.tscn + chọn thẻ qua UI + MultiMesh). `run_tests.gd` 0 lỗi.
Cảnh đo có vẽ: `GODOT --path . --always-on-top -- --do-hieu-nang` → Mac M1 Pro: 256 đạn + 12 quái, vsync tắt, **khung TB ≈ 1,5 ms, p99 ≈ 4–5 ms,
draw call ≤ 22** — tiêu chí M0b (5) ĐẠT. Ảnh chữ: `-- --kiem-chu --cho=1 --anh=/tmp/chu.png` (8/10/12/16 px thường + đậm, phông số) — tiêu chí (6) chờ người duyệt ảnh.

### → Luồng A (lõi)
1. **`ScriptInput` cần API công khai cho giao diện** — `main.gd` đang chạm biến nội bộ `_wait_until` (đánh dấu "TẠM"):
   (a) `cho GIAY` đếm theo bước mô phỏng nên **treo mãi** nếu World không bước (đang chọn thẻ, tạm dừng, hết lượt) — headless cũng vậy:
   `cho_the` rồi `cho 0.5` là kẹt. main.gd cho `cho` trôi theo thời gian thật × `--toc` khi World đứng. Đề nghị: khi World không bước thì `cho` đếm
   theo số lần `update()`/`poll_decision()`, hoặc thêm `func idle_advance(steps: int)`; (b) `anh` phải giữ kịch bản tới khi chụp xong (chụp bất đồng bộ,
   `frame_post_draw`) — đề nghị `hold()` / `release()`. Có API thì báo F bỏ chỗ "TẠM" trong `main.gd`.
2. `project.godot`: thêm `[internationalization] locale/translations=PackedStringArray("res://localization/chuoi.vi.translation", "res://localization/chuoi.en.translation")`
   và `locale/fallback="vi"` (07 §4). main.gd đang nạp hai file này lúc chạy nên không gấp; có rồi thì F bỏ `_load_translations`.
3. `tools/do_hieu_nang.gd` (ghi chú "Phần khung hình có vẽ … chưa có ở đây"): nay là `main.gd --do-hieu-nang` (`scripts/view/perf_probe.gd`, dựng cảnh
   giống `_worst_scene`). Cần cửa sổ, không chạy `--headless`. A sửa dòng ghi chú khi tiện.
4. Cờ 07 §9.5 chưa làm được vì tiêu đề lượt chưa có chỗ: `--chuong=`, `--phong=`, `--ky-nang=a,b`, `--than-khi=` (bắt đầu ở phòng N với kỹ năng sẵn —
   kịch bản `trum_ngu_tinh` M2 cần). Đề nghị `go_loi.phong_dau`, `go_loi.ky_nang` trong tiêu đề (như `bat_tu`), World áp lúc `start`.
5. "Bị hạ bởi: Cá Kiếm (húc)" (05 §4.8): `player_hit.source` mới có `dan` / `cham:<kind>` / `gai`; đạn không biết chủ. M2 cần `owner_kind` (+ id đòn)
   trong `player_hit` (vd. `spawn_enemy_bullet(..., owner_uid)`).
6. 02 §12 "đẩy lùi 3 px (trùm 0)" khi đạn trúng quái đổi vị trí → luật, lõi làm; view không tự dời sprite.
7. Ghi nhận (Godot 4.7.2): `run_tests.gd` chạy trong `SceneTree._init` nên nút thêm vào `root` **không** nhận `_ready`, `is_inside_tree()` = false.
   `test_giao_dien.gd` gọi `_ready` bằng tay; view/UI có nhánh ngoài cây (`UiKit.view_size`, `UiKit.audio`).

### → Luồng E (âm thanh)
1. Đã nối: mọi sự kiện `rc.events_emitted` → `AmThanh.play_sim_event(e)` (`world_view.gd`); `room_started` → `play_music(chuong.nhac)` (`nh_trum` cho
   phòng `phu`/`trum`); `set_boss_layer(hp/hp_max < 0,3)` theo quái `boss`; `set_nightmare` theo `--do-kho`; thẻ lật `sfx_the_lat` (+ `sfx_the_hiem` Quý/Thần),
   chọn `sfx_chon_the`, nút `sfx_ui_cham`; âm lượng từ hồ sơ (`nhac` 0,7, `hieu_ung` 0,9).
2. **Rò khi thoát còn tái hiện có cửa sổ (CoreAudio)**: `shutdown()` rồi `quit()` cùng khung khi hiệu ứng WAV đang phát → "4 ObjectDB instances were leaked"
   + "resources still in use: sfx_trung_quai.wav, sfx_quai_chet.wav" (`--verbose`: `AudioStreamPlaybackWAV`). main.gd chờ 0,1 s sau `shutdown()` rồi mới
   `quit()` → sạch. Đề nghị ghi vào chú thích `shutdown()` (hoặc cho nó phát tín hiệu "đã nhả" để chờ).

### → Luồng D (hình)
1. Chớp trắng quái dùng shader viết trong `world_view.gd` (`FLASH_SHADER`, trộn 90% trắng). Có `shaders/chop_trang.gdshader` (+ `tinh_anh`) thì báo F đổi.
2. HUD còn vẽ tạm bằng code: biểu tượng vỏ sò, nút ≡ (3 vạch), biểu tượng chương, rồng nhỏ "×2" của Long Khí — cần hình (`ui/`, 10–16 px).
3. Hạt chết đọc `mau_hat` (tên màu) → F chép bảng tên → hex nhỏ trong `WorldView.PALETTE`. Đề nghị `khung_hinh.json` ghi luôn hex (`mau_hat_hex`).
4. Be Vietnam Pro ở 8–10 px logic: dấu cách gốc ≈ 1,5 px, "Chương 1" trông dính → F thêm `FontVariation.spacing_space = 1` (không đổi file phông).
5. Viền ngoài phòng: nền 33 lấp mọi chỗ ngoài phòng, dải dọc 31 sát hai bên, dải ngang 30 sát đáy, góc 32 hai góc dưới (xem `--resolution 600x1200`,
   vùng logic 300 × 600). Dải HUD trên vẽ nền `den_than`. D xem ảnh và báo nếu muốn lắp khác.

### → Luồng C (bot)
- `--tu-dong[=mức]` đã nối `BotInput.for_world(rc.world, mức)` (gọi động: thiếu file thì DemoPilot). `test_giao_dien::test_profile_luu_doc` kiểm
  `Profile.defaults()` ↔ `tests/ho_so/trong.json` cả hai chiều.

### → Luồng M (kiếm tiền)
- Nút quảng cáo (đổi thẻ, hồi sinh) chỉ hiện khi `Monetization.ads_available("doi_the" | "hoi_sinh")` = true; hiện bấm là gửi ngay `"ad"`. M2 cần
  `show_rewarded(placement)` trả kết quả (tín hiệu/await) — F chỉ gửi `RunDecision("ad")` khi kết quả `ok` (07 §7). Ngọc: F trừ `ngoc_trai` trong hồ sơ
  sau khi World nhận quyết định `gem`; M2 chuyển sang `economy.gd`.

### → Luồng Q (kiểm thử, `godot/TESTING.md`, `tests/kich_ban/`)
1. Lệnh: `GODOT --path . --always-on-top -- --kich-ban=res://tests/kich_ban/co_ban.txt --seed=5 [--toc=4] [--bat-tu]` — xong kịch bản tự thoát, mã 1 nếu
   có lỗi kịch bản (lệnh lạ, `nut` không thấy nút, `chon` khi không có thẻ, hết giờ chờ). Chụp: `-- --seed=5 --cho=3 --anh=/tmp/x.png` (kèm `x.json`:
   `{rong, cao, ti_le, dan: [[x, y, r, loai], ...]}` theo px ảnh, cho `kiem_doc_duoc.py`). Máy tự chơi: `-- --tu-dong[=gioi] --toc=4`.
   Hiệu năng có vẽ: `-- --do-hieu-nang [--khung=900]`. Ảnh chữ: `-- --kiem-chu --cho=1 --anh=...`. `--moi` xóa hồ sơ + lượt lưu.
2. Kịch bản có giao diện: `chon N` do ScriptInput tự quyết (không chờ chống chạm nhầm); `nut <chữ>` khớp chữ nút **hoặc tooltip**
   (`nut ≡` = tạm dừng; `nut Đa Tia` = chạm thẻ đó, có chống chạm nhầm 0,3 s sau khi thẻ lật xong ≈ 0,5 s sau `cho_the`); nút: `Đổi (1)`, `Tiếp tục`,
   `Bỏ lượt` → `Chắc chắn bỏ lượt`, `Thôi`, `30 Ngọc`, `Chơi lại`. `cho` lúc đang chọn thẻ / tạm dừng / kết quả trôi theo thời gian thật × `--toc`.
   `anh` giữ kịch bản tới khi chụp xong. `kiem man_hinh` ∈ `phong, chon_the, hoi_sinh, tam_dung, ket_qua, kiem_chu`; `kiem tien` = `vo_so=N,ngoc_trai=N`;
   `kiem trum_pha` = `-` khi không có trùm. Sau `Chơi lại` kịch bản chạy tiếp trên lượt mới.
3. Có cờ kiểm thử (`--seed, --kich-ban, --anh, --tu-dong, --bat-tu, --do-hieu-nang`) thì **không** tiếp tục lượt đang lưu; kịch bản lưu/tải
   (`luu_giua_luot`, `chet_tat_app`) thêm `--menu` (hoặc `--tiep-tuc`). ~~Chạy kịch bản vẫn ghi `user://luot_choi.txt` (đè lượt thật trên máy).~~
   *(Sửa sau review chéo: lần chạy kiểm thử nay lưu ở `user://kiem_thu/` — xem mục "Cập nhật sau review chéo (luồng F)" dưới.)*
4. Chuột trên Mac = chạm (`emulate_touch_from_mouse`): kéo trong vùng chơi để đi, thả để bắn; Esc tạm dừng, F12 chụp vào `user://anh/`.

### → Trưởng nhóm (phần F còn thiếu so với M0b)
- (4) `co_ban.txt`, `cham_dup.txt` chưa có (Q viết) — main.gd đã chạy được kịch bản thử của F (đi, chọn thẻ, tạm dừng, bỏ lượt, chết → Hồi sinh? → Kết quả).
- (6) cần người duyệt ảnh `--kiem-chu`. Làng / Chọn chương / Khởi động / Cài đặt là M2 (05 §2); hết lượt hiện "Chơi lại" thay "Về Làng".

### Cập nhật sau review chéo (luồng F, 18/10/2026)
Đã sửa trong luồng F: mở lại lượt đang chờ hồi sinh vẽ "nước dâng quanh" (05 §4.8) thay vì phòng giả từ lưới trống (Long Quân quỳ ở ô xuất phát, không
ở (0, 0); không cửa/quái/bóng/báo trước; Kết quả khi hết quyền hồi sinh cũng trên nền này); HUD vẽ lại 8 px hoa văn cửa đồng nhô lên dải HUD; số máu
sang phải thanh (không đè thanh), "Phòng N/20" nét thường, tự dịch để không chạm số máu / vỏ sò ở khung 270 px; thẻ Thần thêm viền vàng nhấp 2 Hz;
báo trước đỏ son nền 35% → 60% nhấp (nhanh dần) + viền 1 px cho vạch/dải/quạt/vòng (06 §6); `--do-hieu-nang` tự bất tử; ảnh chụp ghi tọa độ đạn đúng
chỗ vẽ (nội suy + làm tròn); đóng cửa sổ đi qua `_quit` (nhả âm, chờ 0,1 s); ngôn ngữ mặc định theo máy (vi → vi, khác → en, 05 §5);
**lần chạy kiểm thử không chạm hồ sơ/lượt thật** (dưới); `nut <tên thẻ>` chờ hết chống chạm nhầm rồi chọn thật, không nhận thì là lỗi kịch bản.
`tests/test_giao_dien.gd`: 15 test / 626 kiểm tra (thêm: chống chạm nhầm + Đổi, Tạm dừng → Bỏ lượt hai bước, mở lại chờ hồi sinh (còn / hết quyền /
hồi sinh xong), vùng chạm nút ≡, bố cục HUD + cửa, alpha báo trước, tọa độ đạn ảnh chụp, ngôn ngữ, hồ sơ mẫu; khóa dịch chặn "south china sea" và
"archero" ở mọi cột). Toàn bộ `run_tests.gd`: 132 test / 2126 kiểm tra, 0 lỗi.

→ **Luồng A** (lõi):
1. Đề nghị `World.is_room_pending() -> bool` (trả `_pending_room_build`: lượt nạp từ bản lưu `cho_hoi_sinh`, lưới trống, phòng dựng sau khi hồi sinh).
   `WorldView.room_pending(w)` đang gọi `is_room_pending()` nếu có, không thì **TẠM** đọc `w.get("_pending_room_build")`. Có hàm rồi thì F bỏ nhánh TẠM.
   (Cách khác — A dựng sẵn hình học phòng lúc restore để view vẽ phòng thật sau bảng Hồi sinh — cũng được; báo F.)
2. Nhắc lại đề nghị `ScriptInput.hold()` / `release()` (mục A.1(b) trên): nay `main.gd` còn giữ kịch bản ở **hai** chỗ bằng `_wait_until = 1 << 40` —
   lệnh `anh` và `nut <tên thẻ>` (chờ hết 0,3 s chống chạm nhầm).

→ **Luồng D** (hình): khung 9-slice **vàng** (thẻ Thần) và **đồng** (thẻ Thường) trong `ui/khung_9.png` nhìn gần như nhau ở cỡ thẻ 220 × 72 — đề nghị
tăng tương phản biến thể vàng (sáng hơn / dày hơn / có góc nạm khác) để phân bậc bằng viền (02 §12). F đã thêm viền vàng hoa hoè 1 px nhấp 2 Hz cho
thẻ Thần (tạm, giữ lại hay bỏ khi có hình mới tuỳ D). Cửa `cua_dong.png` nhô 8 px lên dải HUD: F đã vẽ phần đó trên dải (giữ nguyên luật của D).

→ **Luồng Q** (`godot/TESTING.md`, `tests/kich_ban/`) — thay mục Q.3 cũ:
1. **Thư mục kiểm thử**: có bất kỳ cờ kiểm thử nào (`--seed, --kich-ban, --anh, --tu-dong, --bat-tu, --do-hieu-nang, --kiem-chu, --ho-so`, kể cả khi kèm
   `--menu`) thì hồ sơ + lượt lưu nằm ở `user://kiem_thu/` (`ho_so.json`, `luot_choi.txt`), không đụng `user://ho_so.json` / `user://luot_choi.txt`
   của người chơi. `--moi` khi đó chỉ xóa thư mục kiểm thử. Lượt không lưu (`--tu-dong`, `--anh`, `--do-hieu-nang`) không cộng `so_luot`.
   Mở game không cờ (hoặc chỉ `--menu`) = đường người chơi thật.
2. `--ho-so=res://tests/ho_so/<mẫu>.json` (07 §9.5): nạp hồ sơ mẫu vào thư mục kiểm thử trước khi chạy (đọc lỗi → mã thoát 1).
3. Ngôn ngữ: lần chạy kiểm thử mặc định **vi** (không theo máy) để `nut <chữ>` ổn định; `--ngon-ngu=en` để thử bản tiếng Anh. Người chơi thật: theo máy.
4. `nut <tên thẻ>` ngay sau `cho_the` nay **chờ** hết chống chạm nhầm (≈ 0,6 s thời gian thật) rồi chọn; thẻ không nhận → `LỖI kịch bản dòng N` (mã 1).
5. Kịch bản thử của F để Q đưa vào `tests/kich_ban/` (hai kịch bản đầu đã chạy đạt trên seed 5; `chet_tat_app`: F mới kiểm bước (2) bằng bản lưu
   `cho_hoi_sinh` tạo tay trong `user://kiem_thu/`, bước (1) Q viết):
   - `chon_the_nut.txt` (`--seed=5 --bat-tu --toc=4`):
     ```
     cho_the
     kiem man_hinh        # chon_the
     nut Hút Nhựa
     kiem man_hinh        # phong
     kiem ky_nang         # moc_hut_nhua:1
     thoat
     ```
   - `tam_dung_bo_luot.txt` (`--seed=5 --bat-tu`): `cho 1` · `nut ≡` · `kiem man_hinh` (tam_dung) · `nut Tiếp tục` · `kiem man_hinh` (phong) · `nut ≡` ·
     `nut Bỏ lượt` · `nut Chắc chắn bỏ lượt` · `kiem man_hinh` (ket_qua) · `thoat`. (Chữ nút đúng theo `localization/chuoi.csv`.)
   - `chet_tat_app` (hai lần chạy, cùng `user://kiem_thu/`): (1) chạy tới khi chết rồi `thoat` ở bảng Hồi sinh (bản lưu có `cho_hoi_sinh = true`;
     không `--bat-tu`, vd. `--do-kho=ac_mong`, đứng yên + `cho_the`/`chon 1` lặp tới khi `kiem man_hinh` = hoi_sinh); (2) `--menu --cho=1.5 --anh=resume.png`
     → bảng "Hồi sinh?" trên nền nước dâng, Long Quân ở ô xuất phát; `--menu --kich-ban=` với `kiem man_hinh` (hoi_sinh) · `nut Thôi` ·
     `kiem man_hinh` (ket_qua). Test headless tương ứng: `test_giao_dien.gd::test_mo_lai_cho_hoi_sinh`.

→ **Luồng C**: `Profile.defaults()["cai_dat"]["ngon_ngu"]` nay theo máy (`"vi"` | `"en"`, khóa không đổi) — `tests/ho_so/trong.json` giữ `"vi"` vẫn hợp lệ.

## Từ luồng Q (Kiểm thử) — M0b lượt kiểm 1, 18/10/2026

Báo cáo đầy đủ: `bao-cao/2026-10-18-m0b.md`. 7/7 tiêu chí M0b đạt; dưới đây là lỗi/đề nghị cho từng luồng (không chặn M0b).
Q đã viết `tests/kich_ban/co_ban.txt`, `cham_dup.txt`, `chon_the_nut.txt`, `tam_dung_bo_luot.txt` + `tests/kich_ban/README.md`, cập nhật `godot/TESTING.md`.

### → Luồng F (view)
1. **(Thường) Số nổi / "Né!" / hạt vẽ ĐÈ lên đạn địch** — trái 02 §5.2 ("đạn địch … vẽ ở lớp trên cùng, trên quái, dưới HUD") và 06 §4 mục 5.
   `world_view.gd::_build_layers` thêm lớp `Popups` (số, "Né!", `CPUParticles2D`) **sau** `EnemyBullets`/`BulletView`. Tái hiện:
   `GODOT --path . --always-on-top -- --seed=3 --tu-dong=de --toc=10 --cho=32 --anh=/tmp/x.png` → nhãn "Né!" che mép viên đạn hồng ngay cạnh
   Long Quân (đúng chỗ người chơi cần nhìn để né). Đề nghị đưa `EnemyBullets` + `BulletView` xuống sau `Popups` (hoặc `z_index` cao hơn), vẫn dưới HUD.
2. (Nhỏ) "Né!" hiện ngay tâm người chơi; né dày thì 2–4 nhãn chồng nhau và che sprite Long Quân. Đề nghị đặt nhãn trên đầu (≈ −14 px) và lệch dần.

### → Luồng A (lõi)
1. **(Thường) Kẹt ở góc đá khi lệch 1 px** — `Grid.move_circle` đẩy ra theo trục nên hình tròn chạm góc ô không trượt qua góc. Tái hiện (kịch bản,
   `--seed=5 --bat-tu`): `cho_the` · `chon 1` · `giu 135 300` · `keo 20 0 0.05` · `cho 0.15` · `nha` (x = 148) · `giu 135 300` · `keo 0 -20 0.05` ·
   `cho 4` → `kiem vi_tri` = `148,210` không đổi (đá hàng 12 phủ x 112–144, bán kính va 5 → chồng 1 px). Với một ngón cái né đạn, kẹt vì 1 px là cảm
   giác "vướng" (cổng "đã tay" M1). Đề nghị đẩy ra theo pháp tuyến từ điểm gần nhất (hoặc nắn ≤ 3 px quanh góc) — rồi `--ghi-lai`; báo Q để cập nhật số
   trong `tests/kich_ban/README.md`.

### → Luồng D (hình)
1. (Nhỏ) Phông số `so.fnt`: viền tối của chữ sau đè lên ruột chữ trước — số "13" có một vạch tối giữa "1" và "3" (ảnh 2×, trên cát). Đề nghị tăng
   `xadvance` 1 px hoặc vẽ viền thành một lượt riêng dưới ruột chữ (`sinh_phong_so.py`).
2. Tranh: **chốt lối khắc gỗ** (lý do: báo cáo §7) — giữ `LOI_TRANH = "khac_go"`, không cần chạy lại. Ghi chú cho t1, t3–t8: hai vệt đỏ chéo trên thân
   Ngư Tinh (ý "ba khúc") đọc giống tia nắng từ mặt trời — tách khúc bằng khe giấy điệp hở giữa các khúc; bọt sóng hình "vương miện" hơi clip-art, nên nhỏ/thưa hơn.
3. Q xác nhận ghi chú của F: viền 9-slice vàng (Thần) và đồng (Thường) gần như nhau ở cỡ thẻ trên ảnh màn chọn thẻ.

### → Luồng C (bot) — ghi nhận, không chặn
- `mo_phong.gd -- --tong-phut=10` (bot `trung_binh`, seed 1): 10 phút, **0 lần trúng**, 155 "Né!"; `de` 6 lượt (seed 40–45): chết phòng 16–20
  (trung vị 18,5), ≈ 9,5 trúng/lượt. Khoảng cách `de` ↔ `trung_binh` rất lớn; chỉnh ở M1 khi có thêm quái (02 §13).

## Từ luồng D (Hình) — trả lời lượt kiểm 1 của Q, 18/10/2026

Đã sửa trong luồng D: khung 9-slice **vàng** (Thần, nút đang nhấn) đổi sang "sơn son thếp vàng" — răng cưa + vòng góc vàng hoa hòe trên
nền đỏ son, mép trắng ngà (`tools/sinh_hinh/ui.py`, `godot/assets/ui/khung_9.png`); đồng và xanh ngọc giữ nguyên. Không đổi kích thước, lề
9-slice hay thứ tự biến thể → không cần sửa code.

### → Luồng F (`scripts/view/world_view.gd`, `scripts/ui/hud.gd`)
1. Vạch tối "13" **không phải** lỗi số liệu phông: ô glyph không đè ruột chữ trước; hai chữ liền nhau dùng chung một cột viền
   (`xadvance` = glyph + 1, cố ý để số gọn). Cột chung có màu đặc nên ở alpha 1 không thấy; khi nhãn mờ (`modulate.a < 1`) Godot trộn từng
   glyph riêng → cột chung tô hai lần, sẫm hơn. Ảnh `z_so.png` chụp lúc số nổi đang mờ. Đã thử tăng `xadvance` 1 px (ô không chồng):
   "120/120" rộng thêm 7 px → `test_hud_bo_cuc_va_cua` lỗi "chữ Phòng không chạm vỏ sò" (room.end.x 207 > 202), nên D giữ phông cũ.
   Đề nghị F: nhãn dùng `UiKit.number()` **không mờ bằng alpha**:
   - Số nổi (`_update_popups`): giữ `modulate.a = 1`, hết 0,5 s thì ẩn (02 §12 chỉ yêu cầu "nổi lên 12 px trong 0,5 s"); nếu muốn có pha tắt
     thì tối dần bằng `modulate = Color(v, v, v, 1)` hoặc thu nhỏ `scale` trong 0,1 s cuối.
   - Gợi ý "×2" Long Khí đầy (`hud.gd`, `_lk_hint.modulate.a = 0.55 + …`): cùng lỗi (cột chung giữa "×" và "2" nhấp nháy sẫm) → nhấp bằng
     độ sáng `_lk_hint.modulate = Color(v, v, v, 1)` với `v = 0.6 + 0.4 * absf(sin(_t * 5.0))`.
2. Ghi chú import: sau khi sinh lại `so.png` + `so.fnt` cùng lúc, một lần `--import` đã tự đặt `so.png.import` thành `importer="skip"`
   (ảnh trang của BMFont) → `test_hinh.gd::test_khung_hinh_nap_duoc` báo "không nạp được phong/so.png". D đã trả về `importer="texture"`.
   Nếu gặp lại: sửa dòng `importer=` trong `godot/assets/phong/so.png.import` về `"texture"` rồi `--import`.

## Từ luồng A (Lõi) — trả lời lượt kiểm 1 của Q, 18/10/2026

Đã sửa trong luồng A:
- **Kẹt góc đá** (`scripts/core/grid.gd`): `Grid.move_circle` bỏ đẩy theo từng trục; mỗi phần bước (≤ 4 px) cộng cả bước rồi `_push_out`
  đẩy hình tròn ra theo pháp tuyến từ điểm gần nhất — lượt "mặt" (tường phẳng, đẩy một trục) trước, lượt "góc" (đẩy xuyên tâm từ góc ô)
  sau, lặp ≤ 4 vòng (góc lõm). Chỗ nối hai ô tường liền nhau không bị lệch. Kịch bản tái hiện của Q (`--seed=5 --bat-tu`, x = 148 đi lên):
  `148,392` → `148,283` → `148,211` (đang vòng góc) → `149,103` (đã qua). Test mới: `test_core.gd::test_grid_move_circle_corner_slide`,
  `test_grid_move_circle_wall_seam`.
- Đường nhanh của B (bước ≤ 4 px, hộp bao toàn sàn / nước nông / gai → `pos + motion`) đã đưa vào chính `Grid.move_circle`
  (người chơi, `_separate_enemies` cùng hưởng). `test_ai_kit::test_move_circle_fast_equals_move_circle` vẫn đạt.
- **Lưu đầu phòng lệch float** (mục 1 của B): `RunState.to_dict()` thêm `long_khi_bit` (bit int64), `from_dict` ưu tiên khóa này →
  `var_to_str`/`str_to_var` giữ đúng băm. `test_save_load_room_start` (seed 33) bị lộ lỗi này sau khi đổi va chạm, nay đạt.
- `tools/phat_lai.gd -- --ghi-lai` đã chạy: `m0b_c1.json` băm mới `5803ce5c…7e231`, phát lại 3 lần khớp.

### → Luồng Q (`tests/kich_ban/README.md`)
1. `co_ban.txt` (`--seed=5`, có cửa sổ, `--toc=4`): mọi dòng KIỂM khớp bảng cũ, không đổi số. `cham_dup.txt` (headless): dòng 10–106 khớp bảng cũ.
2. Bỏ / sửa ghi chú "Va tường đẩy theo trục: … lệch vào góc đá chỉ 1 px là **kẹt**" — nay lệch vào góc thì trượt qua góc (chậm lại một chút
   khi vòng góc); chỉ đi thẳng vào mặt đá (tâm nằm trong bề ngang đá) mới bị chặn.

### → Luồng B
1. `AIKit.move_circle_fast` nay trùng việc với `Grid.move_circle` (cùng điều kiện, cùng kết quả) — B có thể gọi thẳng `grid.move_circle`
   và bỏ hàm (giữ test bằng nhau nếu còn giữ hàm). Lưu float đã sửa → B có thể đưa lại thay đổi đã bỏ (giao-viec mục "Cập nhật sau review chéo").

## Từ luồng Q (Kiểm thử) — M0b lượt kiểm 2, 18/10/2026

Báo cáo: `bao-cao/2026-10-18-m0b-lan2.md`. **7/7 tiêu chí M0b đạt**, không còn lỗi Thường. Đã kiểm lại: đạn địch trên số nổi (F), "Né!" trên đầu (F),
trượt qua góc đá (A, kịch bản mới `tests/kich_ban/goc_da.txt`), khung vàng mới (D). Q đã sửa ghi chú va góc trong `tests/kich_ban/README.md` như A đề nghị;
`co_ban`/`cham_dup` không đổi số.

### → Luồng F (view/ui)
1. (Nhỏ) Chưa làm đề nghị của D: số nổi vẫn mờ bằng alpha (`world_view.gd::_update_popups`, `modulate.a = … (1.0 - k) / 0.3`) và "×2" Long Khí
   (`hud.gd`, `_lk_hint.modulate.a = 0.55 + …`) → vạch sẫm giữa hai chữ số khi mờ. Giữ `a = 1`, tối dần bằng `Color(v, v, v, 1)` hoặc thu `scale`.
2. (Nhỏ) Hai số sát thương trúng cùng quái trong 0,5 s chồng nửa lên nhau (`bao-cao/anh-2026-10-18-m0b-lan2/z_so.png`). Tái hiện:
   `GODOT --path . --always-on-top -- --seed=3 --tu-dong=de --toc=10 --cho=32 --anh=<x>.png`. Đề nghị lệch x ±4 px xen kẽ hoặc đẩy nhãn mới lên trên nhãn còn sống.

### → Luồng D (hình)
1. (Nhỏ) Be Vietnam Pro 8 px thường: "Xác" có khe rộng giữa "á" và "c" (`z8.png`). `assets/phong/BeVietnamPro-*.ttf.import` đang `subpixel_positioning=0`;
   thử `1` (Auto) rồi chụp lại `--kiem-chu` 8/10 px (Q kiểm lại).
2. Tranh: giữ chốt **khắc gỗ**; ghi chú cho t1, t3–t8 như lượt 1 (khe giấy giữa các khúc Ngư Tinh, bọt sóng thưa hơn).

### → Luồng B / C — ghi nhận cho M1, không chặn
- Đạn Tôm Binh `ban_kinh_dan = 3` (6 px) là mép dưới 06 §1 (4–10 px) — đưa vào phiếu "đọc được" cuối M1.
- Sau khi sửa va góc, bot `de` seed 40–45 thắng 3/6 (lượt 1: chết phòng 16–20); `trung_binh` 10 phút vẫn 0 lần trúng.

## Từ luồng D (Hình) — sửa sau M0b lượt kiểm 2, 18/10/2026

Đã sửa mục D.1 của Q: `godot/assets/phong/BeVietnamPro-Regular.ttf.import` và `BeVietnamPro-Bold.ttf.import` đổi `subpixel_positioning=0` → `2`
(**một nửa px**), giữ `hinting=1` (nhẹ). Đã thử các mức ở cửa sổ 540 × 960 (hệ số 2), chụp `--kiem-chu`, phóng to dòng 8/10 px:
- `0` (cũ): "Xá c" hở ở 8 px thường; 8 px đậm "Đầm  Xác" dấu cách rộng.
- `1` (Auto) cho kết quả như `3` (một phần tư) ở cỡ nhỏ: hết khe "Xác" nhưng hở chỗ khác — "Tin h", "Lon g" ở 8 px. Thêm `hinting=0` cũng không khác.
- `2` (một nửa): "Xác", "Tinh", "Long" đều khít ở 8 px thường/đậm; 10/12/16 px không xấu đi → chọn mức này.
`run_tests.gd`: 135 test, 2384 kiểm tra, 0 lỗi.

### → Trưởng nhóm (tài liệu)
1. 05 §8 đang ghi "Bật subpixel positioning tắt, hinting nhẹ" → đề nghị sửa thành "subpixel positioning **một nửa px** (tắt thì 8 px bị hở
   như 'Xá c'), hinting nhẹ". Muốn quay về đúng tài liệu cũ thì đặt lại `subpixel_positioning=0` ở hai file `.import`.

### → Luồng Q
1. Kiểm lại `--kiem-chu` 8/10 px (lệnh như báo cáo lượt 2). Nên thử thêm ở hệ số 3 (cửa sổ 810 × 1440, gần iPhone): hệ số khác
   thì cỡ chữ sau khi nhân cũng khác, nên mức subpixel có thể cho kết quả khác.

## Từ luồng Q (Kiểm thử) — M0b lượt kiểm 3, 18/10/2026

Báo cáo: `bao-cao/2026-10-18-m0b-lan3.md`. **7/7 tiêu chí M0b đạt**, không có lỗi chặn hay lỗi Thường. Đã kiểm lại ba lỗi Nhỏ của lượt 2, cả ba đã sửa:
số nổi thôi mờ bằng alpha (F), số nổi xếp chồng không đè nhau (F), hết khe "Xá c" (D). D.1 đã kiểm ở cả hệ số 2 và hệ số 3 (810 × 1440).
Lối tranh: giữ chốt **khắc gỗ**.

### → Luồng F (`scripts/view/world_view.gd`)
1. (Nhỏ) `popup_tint` tối về 25% nên số nổi gần tắt thành một ô gần đen và đặc (alpha 1), che sprite quái khoảng 0,15 s
   (`bao-cao/anh-2026-10-18-m0b-lan3/z_muon_toi.png`). Tái hiện: `GODOT --path . --always-on-top -- --seed=44 --tu-dong=de --toc=10 --cho=75 --anh=<x>.png`.
   Đề nghị chọn một trong hai cách:
   - chỉ tối tới khoảng 60%, rồi thu `scale` hoặc ẩn ở 0,05 s cuối;
   - tối phần ruột chữ (`font_color`) và giữ viền.

### → Luồng D (hình)
1. (Nhỏ) `tools/out/tong_hop.png` (17:44) chưa sinh lại sau khi sửa khung vàng. Mục "Giao diện" trong tờ chung vẫn là khung vàng cũ
   (`bao-cao/anh-2026-10-18-m0b-lan3/th_ui_cu.png`). Chạy lại `python3 tools/sinh_hinh/tat_ca.py`.

### → Trưởng nhóm
1. 05 §8: Q xác nhận `subpixel_positioning=2` (một nửa px) đẹp hơn ở cả hệ số 2 và hệ số 3. Đề nghị sửa tài liệu theo code, như D đã đề nghị.
2. M0b đủ điều kiện commit.

### → Luồng A — ghi nhận, không chặn
- `do_hieu_nang.gd`: p99 bước headless là 492 µs (lượt 2: 456 µs), sát ngưỡng 500 µs. Lúc đo máy đang tải ≈ 4,9. Đo lại khi máy rảnh, trước khi M1 thêm quái.

### → Luồng B / D — ghi nhận cho M1
- Ở ảnh 50% (`phong_cao_50.png`), đạn Tôm Binh 6 px chỉ còn chấm 1–2 px. Đưa vào phiếu "Đọc được" cuối M1 (cỡ đạn hoặc quầng sáng đậm hơn).

## Từ luồng G (Phòng) — M1, 18/10/2026

Đã có: 8 sơ đồ chiến đấu `c1_01`–`c1_08` (Bãi Cát, Rạn San Hô, Thuyền Đắm, Lạch Nước, Hang Ngầm, Bãi Nhím Biển, Vũng Triều, Cột Đá — 03 §3.1;
`c1_09`–`c1_12` để M2), `chung_mieu` (phòng 5), `c1_phu` (Hồ Thuồng Luồng, phòng 10), `c0_huong_dan` (khung; luồng chạy phòng 0 là M2).
`data/chuong.json`: `so_do_chien_dau` 8 id, `quai` đủ 5 quái chương 1, khóa mới **`quai_tu_phong`** (phòng đầu tiên mỗi loại được rút:
`tom_binh` 1, `oc_muon_hon` 2, `ca_kiem` 3, `cua_da` 4, `sua_lua` 6 — giới thiệu từng quái một; phòng 1 chỉ Tôm Binh). Ngân sách B(r) và tỉ lệ
Tinh Anh vẫn ở `ngan_sach.json` (C) — không chép. `tests/test_phong.gd`: 6 test (luật 07 §6 cho mọi sơ đồ, ghi chú riêng 03 §3.1, chuong.json
phòng 1–10, không trùng 5 sơ đồ chiến đấu gần nhất qua World thật 40 seed, `pick_map` thuần, `gioi_han` tính cả phòng).

**Sau review chéo (18/10):** số `quai_tu_phong` là **đề xuất của G** (docs chưa cho số) — test chỉ kiểm cấu trúc (khóa là quái của chương, phòng
chiến đấu 1–9), đã bỏ luật "phòng 1 chỉ quái giá 1" khỏi test. Test "5 gần nhất" nay đi cả 20 phòng bằng `World._exit_room` (gồm Miếu, trùm phụ,
Chợ/trùm chạy tạm) và kiểm `recent_maps` = đúng 5 sơ đồ chiến đấu đã hiện gần nhất, Miếu/trùm phụ thật không đẩy gì vào. `test_ghi_chu_rieng`
thêm hình c1_01 (4 tảng), c1_02 (4 khối 2×2), c1_03 (thân chéo đều), c1_07 (4 vũng 3×3 rời), c1_08 (12 cột 2×2, lưới 3 × 4), hành lang c1_05 mọi
hàng 1–20. Luật mới cho mọi sơ đồ: điểm `s`/`b` không nằm trong hốc (≥ 3 ô kề thông). Sơ đồ: c1_05 dời 5 điểm `s` ra khỏi hốc một ô; vùng vào
phòng (hàng 19–21) có vật chắn ở c1_03 (ván (12,21)), c1_04 (đá (4,21), (11,21)), c1_06 (gai (8,18) → (5,20)); các sơ đồ khác ghi rõ trong
`_ghi_chu` là trống có chủ ý. Đổi lưới c1_03/04/05/06 làm lệch băm phát lại nếu bản ghi đi qua các sơ đồ này (xem mục A.5).

### → Luồng A (RoomRunner / Spawner / Grid)
1. **`quai_tu_phong`** — **chỉ cài sau khi trưởng nhóm chốt 07 §5** (khóa và số là đề xuất của G, xem mục Trưởng nhóm). Khi đã chốt: `Spawner.allowed_kinds` cần lọc `int(ch.quai_tu_phong.get(id, 1)) <= state.room_index` (thêm tham số phòng). Chưa lọc thì
   khi B thêm 4 quái vào `quai.json`, phòng 1 rút cả Cua Đá / Sứa Lửa và `test_core.gd::test_room_flow` ("B(1) = 5 Tôm Binh") hỏng;
   `test_wave_two` ("đợt 1 = 7") hỏng ngay cả khi đã lọc (phòng 12 có quái giá 2) — sửa số mong đợi theo giá.
2. (Đã thấy trong bản A đang sửa, chưa commit — giữ nguyên) `recent_maps` chỉ append ở `_enter_combat`; Miếu/trùm phụ dùng
   `so_do_mieu` / `so_do_phu` qua `_special_rows`. Lưu ý: phòng `phu` chạy tạm (`placeholder`, chưa có `data/trum/thuong_luong.json`) đang rút
   sơ đồ chiến đấu và đẩy vào `recent_maps` — hết tạm thì hết. Giờ đã có `chung_mieu`, `c1_phu` nên không còn dùng `fallback_rows` cho M1.
3. **`b`/`B` giữa nước**: `Grid.from_rows` đổi mọi ký tự điểm thành `FLOOR`. `c1_phu` có `B` ở (7, 12) giữa hồ → một ô cát giữa hồ (view vẽ sàn,
   AI coi là bờ). Đề nghị: `b`/`B` mà cả 4 ô kề là `~` (hoặc ký tự điểm) → `DEEP`. `test_phong.gd` đã miễn các ô này khỏi luật "bao kín".
4. `c1_phu`: không điểm hiện quái thường; cửa D đóng suốt trận, mở khi trùm phụ chết (03 §3.1, 07 §6 `phu`).
5. Đã chạy `tools/phat_lai.gd -- --ghi-lai` vì bể sơ đồ đổi 1 → 8: `tests/phat_lai/m0b_c1.json` băm mới `df104566…` (3 lần khớp, lúc đó
   `run_tests.gd` 0 lỗi). Sau đó A nâng `RULES_VERSION` lên 2 (đang sửa) → `test_replay_files` và `test_save_load_room_start` lại lệch —
   không do sơ đồ; A chạy `--ghi-lai` khi xong luật M1. (Lúc review chéo, trước khi G sửa gì, `test_replay_files` đã lệch băm sẵn — do luật
   đang dở; sau đó G đổi lưới c1_03/04/05/06 — A gộp vào lần `--ghi-lai` cuối M1.)
6. **`gioi_han` tính cho cả phòng**, không theo từng đợt: 03 §3.1 "c1_05 tối đa 1 Cá Kiếm" là cho phòng. Hiện `Spawner.plan_wave` đếm `counts` mới
   mỗi đợt → phòng 2 đợt (12–19, M2) trên c1_05 có 2 Cá Kiếm (G thử với `ca_kiem` giá 1 chèn tạm: 46/50 lần rút c1_05 ở phòng 12 vượt). Đề nghị
   `plan_wave(..., prior_counts)` hoặc RoomRunner giữ `counts` qua các đợt. `test_phong.gd::test_gioi_han_tinh_ca_phong` đã có sẵn (hiện chưa có
   tác dụng vì `quai.json` chưa có `ca_kiem`) — **B thêm `ca_kiem` trước khi A sửa thì test này hỏng**.

### → Luồng B (quái, trùm)
- Thuồng Luồng (`c1_phu`): hồ `~` cột 5–10, hàng 8–17 (px x 80–176, y 128–288), `B` (7, 12) = px (120, 200). Bờ đi được quanh hồ:
  cột 1–4 và 11–14, hàng 1–7 và 18–24. 4 tảng đá (2,4), (13,4), (2,21), (13,21) để người chơi nấp đòn A. "Bơi quanh mép hồ" = các ô `~` kề ô không phải `~`.
- Id quái dùng: `tom_binh, oc_muon_hon, ca_kiem, cua_da, sua_lua` (03 §2.1). `c1_05` `gioi_han: {"ca_kiem": 1}`; `c1_04` không có điểm `s` trên cầu.
  Điểm `b` đều trên sàn (Sứa Lửa hiện ở đó rồi bay qua `~`/`^`). Test kiểm hình tròn hb lớn nhất (đọc `quai.json`, mặc định 8 = Cua Đá) vừa ô điểm hiện,
  và điểm `s`/`b` không nằm trong hốc một ô (≥ 3 ô kề thông).
- Thêm `ca_kiem` vào `quai.json` cùng lúc hoặc sau khi A sửa `gioi_han` tính cả phòng (mục A.6) — trước đó `test_phong.gd::test_gioi_han_tinh_ca_phong` hỏng.

### → Luồng D (hình) / F (view)
- `world_view.gd` vẽ `M` (bàn thờ), `C`, `L`, `T` như sàn (nhánh mặc định). `chung_mieu` có bàn thờ `M` 2×2 ở cột 7–8, hàng 7–8, 2 cột đèn `#`
  (5,6), (10,6) — cần hình bàn thờ đá có khói hương, đèn (03 §1.4; không phá, không có quái). Hồ 6×10 (`c1_phu`), 4 vũng 3×3 (`c1_07`), lạch + cầu
  (`c1_04`), 10 gai (`c1_06`), thân thuyền chéo (`c1_03`) dùng tile có sẵn — nên chụp duyệt khi bản chạy có hình ổn (lúc G kiểm, `Chain` / `LongKhi`
  đang dở nên `main.gd` không biên dịch, chưa chụp được).
- **Cầu đá `c1_04` (sửa ghi chú trên: chưa có tile cầu).** Ô cầu là `.` nên đang vẽ như cát — ảnh seed 4 phòng 4 chỉ thấy hai khe hở. Cần D: tile cầu đá
  (ván/đá lát, có mép) theo bảng màu c1; F (`world_view.gd`): ô `.` (hoặc điểm) mà trên cùng hàng có `~` ở cả bên trái và bên phải của dải
  không-`~` chứa nó → vẽ tile cầu. c1_04 hiện: cột 3–4 và 11–12, hàng 11–13. Nếu muốn khai báo tường minh thay vì suy ra, G đề nghị khóa tùy chọn
  `"trang_tri": {"cau": [[x, y], ...]}` trong sơ đồ — đổi lược đồ thì A/trưởng nhóm duyệt 07 §6 trước, G thêm dữ liệu sau.

### → Luồng C (bot, cân bằng)
- (Cũ, trước khi có `chung_mieu`) 30 lượt `trung_binh` seed 1–30 trên 8 sơ đồ: 0 KẸT, 0 LỖI. **Hiện tại** `mo_phong --lan=20 --seed=1 --kiem-phat-lai`:
  **20/20 LỖI ở phòng 5** — `quyết định bị từ chối (shrine): Miếu không còn Thần khí` (phát lại vẫn khớp). Không do sơ đồ: từ khi Miếu chạy thật
  (`chung_mieu`), `bot_brain.gd:539` luôn chọn `"relic"` khi máu đủ, kể cả khi `awaiting_options` không có Thần khí (`than_khi.json` chưa có).
  Sửa ở bot (C): chọn `"heal"` khi `awaiting_options.size() < 2` như `demo_pilot.gd:52`; và/hoặc thêm `than_khi.json`. A cân nhắc: Miếu không có
  Thần khí thì chỉ đưa lựa chọn hồi máu (hoặc tự hồi) thay vì để bot/UI chọn được nhánh bị từ chối.
- `quai_tu_phong` (nếu trưởng nhóm chốt) làm phòng 1–5 dễ hơn bể đủ 5 quái — tính vào cân bằng M1.

### → Trưởng nhóm (tài liệu)
- 07 §5 `chuong.json`: chốt hay bỏ khóa đề xuất `quai_tu_phong` ({id: phòng đầu tiên}, vắng = 1). Số hiện có (`tom_binh` 1, `oc_muon_hon` 2,
  `ca_kiem` 3, `cua_da` 4, `sua_lua` 6) và luật "phòng 1 chỉ quái giá 1" (diễn giải ghi chú "dễ" của c1_01) là **đề xuất của G**, docs chưa có —
  chưa đưa vào test; A chỉ cài lọc sau khi chốt. 03 §3.1: ghi M1 dùng `c1_01`–`c1_08`. 03 §3.1 / 07 §6: `gioi_han` là giới hạn cả phòng (mọi đợt).

## Từ luồng E (Âm thanh) — M1, 18/10/2026

Đã có: 20 hiệu ứng `m1` + 13 `m1_them` (Cá Kiếm húc, hồi máu, Thuồng Luồng gầm/lặn/trồi/quẫy đuôi, thân rồng trúng quái, Lửa Lan,
Miếu, kỹ năng Quý/Thần + Thần khí, Trống Đồng, cận chết) + `nh_c1`, `nh_trum` (2 lớp); danh sách + số đo: `godot/assets/am/README.md`.
**`scripts/audio.gd` (AmThanh) nay tự nghe mọi `RunController` vào cây cảnh** (`SceneTree.node_added` → `events_emitted`), bổ sung trường từ
`rc.world` (kind/boss/elite + `hp_ratio` của quái, `manh` từ `part` + `enemy.chain.role`, `soft`/`owner_kind` của báo trước, `bac` của kỹ năng,
`hp_max`), tự đổi nhạc theo `room_type` (`phu`/`trum` → `nh_trum`; `mieu`/`cho` chưa có `nh_lang` → nhạc chương −6 dB), lớp 2 khi trùm < 30%,
Ác Mộng theo `state.difficulty`, tim đập khi máu ≤ 25% (tắt khi > 32%), nhạc tắt dần khi chết / phát lại khi hồi sinh, nhạc nhường chỗ
khi tiếng lớn phát (trùm chết −8 dB 3 s, Hóa Rồng −5 dB...), ưu tiên kênh 0–3 (píu đạn không cướp kênh trúng đòn), trần 8 tiếng mới mỗi khung,
đổi cao độ không lặp lại lần trước, cao độ vỏ sò leo dần khi nhặt liên tiếp. Đòn trùm không có sự kiện riêng thì **tự suy**: báo trước (không
`soft`) hết giờ mà chủ còn sống = đòn vừa ra (`telegraph_ended`, luật cho Thuồng Luồng: `quat` → quẫy đuôi, `vong` → trồi, `vach` → phun).
Test: `tests/test_am_thanh.gd` (12 test) + `tests/cay_am_thanh.gd` (tiến trình con, có gắn RunController thật + DemoPilot).

### → Luồng F (`scripts/view/world_view.gd`, `scripts/ui/card_pick.gd`, `scripts/main.gd`)
1. **Bỏ** ba chỗ nối âm trong `world_view.gd` (nay AmThanh tự làm và là nơi DUY NHẤT điều khiển nhạc trong lượt): `a.call("play_sim_event", e)`
   trong `_on_events`, `a.call("play_music", id)` trong `_on_room_music`, `a.call("set_boss_layer", on)` trong `_update_boss_music`. Từ review
   chéo M1, khi đã gắn RunController cả ba lệnh gọi từ ngoài đều **bị bỏ** (đếm `AmThanh.stats.bo_goi_tay`) — để lại không sai tiếng nhưng là
   code chết; đừng dựa vào chúng để đổi nhạc (vd. ép nh_lang/nhạc chương ở Miếu sẽ không có tác dụng — đổi `NHAC_THEO_PHONG` qua E). `main.gd`
   `set_nightmare(--do-kho)` cũng thừa (AmThanh đọc `rc.world.state.difficulty` ở mỗi `room_started`), giữ hay bỏ đều được.
2. `card_pick.gd::_flip_sound`: thay `sfx_the_lat` + `sfx_the_hiem` bằng **`AmThanh.play_card_flip(bac)`** (`"thuong"|"quy"|"than"`): Quý lật +
   chuông ngọc nhỏ `sfx_the_quy` (**không** trống đồng), Thần lật + trống đồng `sfx_the_hiem` (02 §12: trống đồng chỉ cho Thần). Đừng phát
   `sfx_the_hiem` cho thẻ Quý như mục M0b F.2 cũ. Giữ `sfx_chon_the` khi chạm chọn; lớp theo bậc (`sfx_ky_nang_quy` / `sfx_ky_nang_than`) tự phát khi
   `skill_taken` tới — F không gọi. Thần khí ở Miếu: tự phát `sfx_ky_nang_than` theo `relic_gained`; nút "Hồi 40%": `player_healed` → `sfx_hoi_mau`.
3. Bảng Miếu/các nút: vẫn `UiKit.ui_sound(self)` (`sfx_ui_cham`). Đổi thẻ: phát lại `play_card_flip(bac)` cho 3 thẻ mới như lúc lật.
4. Cài đặt (M2): `AmThanh.set_music_volume(x)` / `set_sfx_volume(x)` không đổi. Dải dB thực = thanh + trộn bus (`tron_db`: Nhạc −2, Giao diện −2).

### → Luồng A (`scripts/core/events.gd`, `godot/API.md`)
1. ~~Thêm hằng~~ **XONG** (A đã thêm cả ba; E đã bỏ khỏi `SU_KIEN_DE_NGHI` và sinh lại `danh_sach.json`). Từ review chéo M1:
   `test_tra_su_kien` chỉ **in nhắc** (không tính lỗi) khi một sự kiện đề nghị đã có hằng, và `tools/sinh_am/tat_ca.py` tự bỏ loại đã có hằng
   (đọc `events.gd`) — A thêm hằng E nhờ sẽ không làm đỏ suite của A. Ba hằng đã nhờ:
   - `ENEMY_ACTION := "enemy_action"` — `uid, kind, action`: hành động có tiếng của AI không có báo trước (B dùng: Thuồng Luồng `lan` lúc bắt đầu
     lặn — đòn B chỉ có bóng đen, không có báo trước ở đoạn đầu; `troi`, `quay_duoi`, `phun` nếu muốn chính xác hơn phần tự suy).
   - `PLAYER_DODGED := "player_dodged"` — `source`: Thủy Độn né hẳn đòn ("Độn!"), hiện `damage_player` trả false không phát gì khi `hit.dodged`.
   - `SKILL_PROC := "skill_proc"` — `id, pos`: kỹ năng/Thần khí kích hoạt theo nhịp (C phát qua `world.push_event`): `tk_trong_dong` (sóng 6 s) →
     `sfx_trong_danh`, `tk_chieng_dong` (chiêng 10 s) → chiêng nhỏ.
2. Hợp đồng chuỗi mà luật âm khớp (đổi thì báo E): `enemy_hit.source` `"dan"`, `"hoa_rong"`, `"song_rong"`, `"chay"`, `"doc"`, id kỹ năng
   (`thuy_ran_nuoc`, `hoa_chim_lac`, `thuy_nuoc_xoay`, `hoa_lua_lan`); `enemy_hit.part` = chỉ số trong `enemy.chain.role` (vai `"dot"`/`"duoi"` →
   tiếng trúng đục/trầm hơn đầu); `room_started.room_type`; `skill_taken.tier`; `pickup_collected.kind = "vo_so"`; `dragon_wave`; `boss_appeared`.
3. `API.md` §6 (RunController): thêm một dòng "AmThanh (luồng E) tự gắn mọi RunController vào cây cảnh và nghe `events_emitted`; view không
   chuyển sự kiện cho âm thanh". §3: thêm `RELIC_GAINED`, `DRAGON_WAVE`, `BOSS_APPEARED`... nếu chưa có (E đã dùng).

### → Luồng B (Thuồng Luồng `data/trum/`, `scripts/core/boss/`; Cá Kiếm, Ốc Mượn Hồn)
1. Âm đòn Thuồng Luồng dựa vào báo trước: B = vòng đỏ `vong` (0,6 s cuối) **hết giờ đúng lúc trồi**; C = quạt `quat` hết giờ đúng lúc quét;
   D (Ác Mộng) = vạch `vach` hết giờ lúc phun. Báo trước của trùm **không** đặt `soft = true` (soft = im, chỉ cho vạch ngắm của quái thường).
   Có `ENEMY_ACTION` (mục A.1) thì phát `{"uid", "kind", "action": "lan"}` lúc bắt đầu lặn (bóng đen) — các `action` khác tùy chọn; khi một trùm đã
   phát `enemy_action` thì AmThanh thôi suy đòn từ báo trước của trùm đó (không phát đôi).
2. Xuất hiện: `boss_appeared` (lõi) → gầm `sfx_trum_gam` (một lần, chặn đôi 0,8 s). `BOSS_ROAR` dành cho đòn có tiếng gầm (Ngư Tinh C, M2).
3. Cá Kiếm: `ENEMY_DASH` lúc bắt đầu húc → `sfx_huc`. Ốc Mượn Hồn: `kind = "oc_muon_hon"` → tiếng vỡ vỏ trầm hơn khi chết.

### → Luồng C (`skill_effects.gd`)
- Sát thương kỹ năng gọi `damage_enemy_other(..., source = id kỹ năng)` như events.gd ghi (luật âm: Rắn Nước nhỏ/cao, Chim Lạc, Lửa Lan nổ
  `sfx_no_toa`; xoáy nước / Cháy / Độc nhịp 0,5 s **im** để không thành tiếng ồn). Khi có `SKILL_PROC` (mục A.1): phát lúc Trống Đồng / Chiêng Đồng
  kích hoạt. Thủy Độn: cần `PLAYER_DODGED` (A) — hiện không có tiếng "Độn!".

### → Luồng Q (chơi thử M1, phiếu 07 §9.7)
Chấm thêm trên loa MacBook (và điện thoại nếu có): (a) Thuồng Luồng: gầm khi xuất hiện, tiếng trồi lên trùng lúc vòng đỏ nổ, quẫy đuôi trùng lúc
quạt quét — lệch nhịp thì báo E (kèm seed); (b) Hóa Rồng: gầm → tiếng nước quất mỗi lần thân rồng chạm → sóng vỡ; (c) máu ≤ 25%: tim đập có
nghe được trên nhạc, có gây khó chịu khi kéo dài không; (d) thẻ Quý/Thần có khác hẳn thẻ Thường; (e) Miếu yên hơn phòng đánh; (f) sạch phòng có
12+ vỏ sò: chuỗi lách cách leo cao dần, không rè. Vạch ngắm mờ của Tôm Binh cố ý **không** kêu (chỉ báo trước thật mới kêu).

### → Trưởng nhóm (tài liệu)
1. 06 §7.3 có 42 id; M1 thêm 8 id ngoài danh sách (đề nghị ghi vào bảng): `sfx_nuoc_lan` (Thuồng Luồng lặn), `sfx_nuoc_troi` (trồi), `sfx_rong_trung`
   (thân rồng trúng quái), `sfx_mieu` (vào Miếu), `sfx_ky_nang_quy`, `sfx_ky_nang_than` (nhận kỹ năng theo bậc / Thần khí), `sfx_can_chet` (tim đập, lặp),
   `sfx_the_quy` (chuông ngọc nhỏ khi lật thẻ Quý).
   Dùng sớm 3 id của danh sách: `sfx_song_quet` (Thuồng Luồng quẫy đuôi), `sfx_no_toa` (Lửa Lan), `sfx_trong_danh` (Thần khí Trống Đồng).
2. 03 §3.2 không nói Thuồng Luồng gầm: E cho gầm **lúc xuất hiện** và một tiếng gầm ngắn trong tiếng trồi lên (đòn B) — không có đòn mới.
3. 06 §7.4 đề nghị thêm: "Trộn: bus Nhạc −2 dB, Giao diện −2 dB so với thanh âm lượng; nhạc nhường chỗ cho tiếng lớn; ưu tiên kênh; cận chết ≤ 25%
   máu: tim đập + nhạc −3 dB". 02 §12 "Thần viền vàng + tiếng trống đồng": sau review chéo E làm đúng chữ — trống đồng **chỉ** cho Thần; Quý có
   chuông ngọc nhỏ riêng (`sfx_the_quy`) để vẫn khác thẻ Thường. Đề nghị 02 §12 ghi thêm "Quý + chuông ngọc nhỏ".

## Từ luồng D (Hình) — M1, 18/10/2026

Hình M1 đã có (danh sách + cỡ: `godot/assets/README.md` mục "M1"; số liệu khung, neo, mảnh, chỉ số: `godot/assets/khung_hinh.json`).
Sinh lại: `python3 tools/sinh_hinh/tat_ca.py` (tất định, đã chạy 2 lần cùng băm; `kiem_mau.py` ĐẠT; `tools/out/tong_hop.png` đã sinh lại — mục D.1 lượt 3 của Q).
Shader: `godot/shaders/tinh_anh.gdshader`, `godot/shaders/chop_trang.gdshader` (đã thử render GL Compatibility: viền vàng + hào quang, chớp trắng giữ alpha).
Test: `tests/test_hinh.gd` 13 test, đạt.

### → Luồng F (view/ui)
1. **Quái**: `quai/c1_{cua_da,sua_lua,ca_kiem,oc_muon_hon,oc_con}.png` khớp `_info_for("c1_" + kind)` sẵn có; hoạt cảnh `di` / `ra_don` như Tôm Binh
   (Ốc Con chỉ `di`). Cá Kiếm: dùng `ra_don` suốt lúc báo trước + lúc húc. Sứa Lửa `bay: true` (có thể vẽ cao hơn bóng 3–4 px).
   Mọi quái có `mau_hat_hex` (hex sẵn) — bỏ được bảng tên → hex trong `WorldView.PALETTE` (mục D.3 cũ).
2. **Thuồng Luồng / rồng nước** (`trum/thuong_luong.png`, `nhan_vat/rong_nuoc.png`): mỗi mảnh 16 hướng xoay sẵn, KHÔNG dùng `rotation`.
   Cột = `posmod(roundi(atan2(dy, dx) / (TAU / 16)), 16)` với (dx, dy) = vector từ mảnh tới mảnh phía trước (đầu: hướng bơi). Vẽ đuôi → đốt → đầu.
   Vùng từng mảnh: `manh.<ten>.{x, y, khung, so_khung}`. Thuồng Luồng: `dau_ha` lúc trồi (đòn B) và quẫy (C), lặn → ẩn chuỗi, vẽ `fx/bong_lan.png`
   ở vị trí bóng + `fx/song_nuoc.png` lúc lặn/trồi. Rồng: `dau_gam` 0,3 s đầu và lúc sóng kết thúc; thả `fx/vet_nuoc.png` ở đuôi mỗi ~0,05 s;
   bỏ tô `#7CF2C8` tạm cho Long Quân khi `DRAGON`.
3. **Lao cầm tay** `nhan_vat/vu_khi_tay.png` (hàng 0 = lao_dong; cột 0 cầm, 1 ném): đặt sao cho `neo_cam[cột]` trùng `neo_tay[khung]` của
   Long Quân, lật cùng nhân vật; khung đứng/chạy/trúng → cột 0, khung ném 0 → cột 1, khung ném 1–2 → ẩn.
4. **Shader**: thay `FLASH_SHADER` bằng `preload("res://shaders/chop_trang.gdshader")`. Tinh Anh: một ShaderMaterial `tinh_anh.gdshader`
   dùng chung, mỗi sprite đặt `set_instance_shader_parameter("khung_px", Vector2(w, h))` (cỡ MỘT khung, để không lấy mẫu sang khung bên) và
   khi trúng đòn `("chop", 1.0)` 2 khung hình rồi `0.0` (đừng đổi sang material chớp, sẽ mất viền vàng). Tuỳ chọn `("pha", ...)` lệch nhịp.
5. **Hiệu ứng ↔ sự kiện** (gợi ý): `enemy_hit` → `fx/trung.png` tại điểm trúng · `enemy_killed` → `fx/chet.png` + hạt `mau_hat_hex`
   (Tinh Anh: `fx/no.png` ×1; trùm phụ: ×2) · Lửa Lan nổ → `fx/no.png` cỡ thật (bán kính 24) · `pickup_collected` vỏ sò → `fx/nhat.png`;
   vỏ sò trên sàn = `vat_pham/vo_so.png` · `long_khi_full` → `fx/long_khi.png` lặp quanh `tam_hitbox`, alpha 0,7 · `dragon_started/ended` →
   `fx/song_nuoc.png` · `enemy_spawn_started` → `fx/bao_truoc.png` `vong_hien` · Telegraph húc → `mui_huc` ở đầu vạch (xoay theo `dir`) ·
   đòn > 15 sát thương → `cham_than` trên đầu quái (tuỳ chọn, bổ trợ vạch/vòng vẽ bằng code).
6. **Màn chọn thẻ**: `ui/the_ky_nang.png` 3 hàng 220 × 72 (Thường/Quý/Thần) vẽ đúng cỡ 05 §4.5 — đặt biểu tượng 32 × 32 tại `o_bieu_tuong`
   [10, 20], biểu tượng hành 12 × 12 tại `o_hanh` [198, 8], chữ trong `vung_chu` [52, 9, 144, 54]. Biểu tượng: `ui/bieu_tuong_ky_nang.png`,
   ô = `chi_so[id]` (40 ô, thứ tự cố định); hành: `ui/bieu_tuong_hanh.png` theo `thu_tu`. Tiêu đề: `ui/bang_tieu_de.png` (9-slice 16/8).
   Viền vàng nhấp 2 Hz tạm của F cho thẻ Thần: giữ hay bỏ tuỳ F (khung Thần mới đã khác hẳn).
   Miếu: thẻ "Hồi 40% máu" dùng biểu tượng `fx/the_hoi_mau.png` + khung Thường; thẻ Thần khí dùng khung hàng 2 (Thần, vàng).
7. **HUD**: vỏ sò `ui/tien.png` ô 0; rồng nhỏ cạnh "×2" `ui/hud.png` ô 0; biểu tượng chương 1 ô 1; nút ≡ `ui/nut_nho.png` ô 1 (mục D.2 cũ).
8. **Miếu** (`loai = "mieu"`): mọi ô sàn vẽ `san_mieu` (tile 38–41, `chon_san_mieu_bang`); `vat_the/mieu.png` phủ đúng khối 2 × 2 ô `M`
   (nhang nhấp 2 fps, khói hương là hạt bốc từ `neo_khoi`); ô `#` đứng riêng (không láng giềng tường) vẽ `vat_the/den_da.png`
   (đáy trùng đáy ô, nhô 8 px; lửa 4 fps, `neo_lua`). Luật ghi ở `khung_hinh.json` › `tiles/c1_tiles.png` › `san_mieu_luat`.
9. `c1_phu`: ô `B` giữa hồ — nếu view coi `B` là sàn sẽ ra một ô cát giữa hồ (thấy khi D dựng thử). Vẽ `B` theo loại ô thật của Grid (nước).

### → Luồng B (quái, trùm)
1. Neo (toạ độ khung, vẽ nhìn phải; lật: x = w − 1 − x): Cua Đá `neo_ban_ds` [[2, 2], [17, 2]] (2 mũi kìm khung 2), `tam` [10, 9];
   Sứa Lửa `neo_ban` [8, 6], `tam` [8, 8]; Cá Kiếm `tam` [12, 6]; Ốc Mượn Hồn `tam` [8, 9]; Ốc Con `tam` [5, 6]. Nếu chép vào `quai.json`
   như Tôm Binh thì đọc từ `khung_hinh.json`.
2. **Cỡ đạn** (cổng "đọc được" M1): ảnh dựng thử thu 50% — đạn 6 px (bán kính 3) còn chấm tím sẫm khó thấy trên cát, đạn 8 px vẫn hồng rõ.
   Đề nghị `ban_kinh_dan = 4` (sprite 8 px) cho mọi đạn quái M1 và Thuồng Luồng; giữ 6 px chỉ cho đạn phụ dày đặc nếu có.
3. Thuồng Luồng: gợi ý `khoang_dot_goi_y` (đầu–đốt 12, đốt–đốt 9 px) và `ban_kinh_goi_y` (đầu 9, đốt 6, đuôi 5) trong json; số ở 03 §6 ưu tiên hơn.

### → Luồng C (kỹ năng)
- Tài liệu chỉ ghi "Miếu phòng 5 (2 Thần khí)" mà không nói hai cái nào. D đã vẽ biểu tượng **`tk_trong_dong`, `tk_vay_rong`** (ô 35, 36).
  Nếu C chọn cặp khác cho M1 → ghi lại đây, D thêm (mỗi biểu tượng một hàm trong `tools/sinh_hinh/ui_icon.py`).

### → Luồng A
- (Ghi nhận) `run_tests.gd` lúc D chạy: 1 lỗi duy nhất là `tests/test_core_m1.gd` không biên dịch ("for iterator variable 'id'/'key' has no
  static type", dòng 60, 785) — file đang làm của luồng khác, không phải của D.

### → Trưởng nhóm / agent mỹ thuật
- Rồng Hóa Rồng theo đúng cỡ 06 §3.1 (đầu 16, thân 12, 4 đốt) ở cỡ thật trông nhỏ hơn Thuồng Luồng nhiều. Nếu muốn "khoảnh khắc rồng" hoành
  tráng hơn cho ảnh store: tăng lên đầu 24, thân 16 (chỉ sửa tham số trong `rong_nuoc.py`, test tự kiểm lọt khung) — cần sửa 06 §3.1 trước.
- Biểu tượng "Hồi máu" cố ý không có dấu thập (tránh giống biểu tượng Chữ thập đỏ).

## Từ luồng A (Lõi mô phỏng) — M1, 18/10/2026

Đã có (hợp đồng đầy đủ: **`godot/API.md`** §1–§14, cập nhật M1): Long Khí + Hóa Rồng đầy đủ (`scripts/core/long_khi.gd`: thân rồng 4 đốt,
chạm 150% ATK mỗi 0,25 s mỗi quái, sóng 300% bán kính 40, xóa đạn 16 px, tự lao về chỗ đông quái, tự Hóa Rồng theo cài đặt, vào phòng trùm ≥ 50),
`Chain` (`chain.gd`), trùm phụ / trùm trong `RoomRunner` (`Spawner.make_boss`, cửa đóng tới khi trùm chết, `boss_appeared`, pha theo `nguong_pha`
+ bất tử 1,5 s + `phase_changed`, quái phụ tan, hồi 20%, thẻ ≥ Quý, phòng 20 thắng lượt), Miếu (`chung_mieu`) + khung Thần khí (`relics.gd`),
vỏ sò rơi/nhặt/bay về (`pickups.gd`), trạng thái Chậm/Cháy/Độc/Trói/Choáng (`status.gd`), rút thẻ theo bậc Thường/Quý/Thần + Song Kỹ + đổi thẻ giữ luật,
Tinh Anh (hệ số + 5 sò + 4 Long Khí), đẩy lùi 3 px, nảy tường / xuyên có giảm cho đạn ta, `damage_enemy_other`, sự kiện mới (API.md §3).
`RunState.RULES_VERSION` = 2; đã `phat_lai.gd -- --ghi-lai`: `m0b_c1.json` băm `279ed94a…`, bản ghi mới `m1_c1.json` (420 s, qua Miếu 5 + 15, 9 lần Hóa Rồng)
băm `0d6606c6…`, 3 lần khớp. `run_tests.gd`: 180 test, 15.789 kiểm tra, **0 lỗi** (lúc A chạy). Test mới: `tests/test_core_m1.gd` (31 test).
`mo_phong.gd -- --lan=6 --seed=1 --kiem-phat-lai`: 6/6 chạy hết 20 phòng, phát lại khớp. `do_hieu_nang.gd`: TB 344 µs, p99 466 µs — ĐẠT.

### → Luồng B (quái, trùm)
1. **Trùm**: tạo `data/trum/thuong_luong.json` (07 §5; thêm tùy chọn `ten_pha` [khóa dịch theo pha], `bat_tu_chuyen_pha`, `manh[].khoang`) và
   `scripts/core/boss/thuong_luong.gd` (`extends EnemyAI`, hoặc BossBase `extends EnemyAI`) — lõi nạp bằng `EnemyAI.create_boss(id, row)`, `params` = cả hàng.
   Có data là phòng 10 hết chạy tạm (`room.placeholder`) → chạy `tools/phat_lai.gd -- --ghi-lai` (m1_c1 đi qua phòng 10).
   Lõi đã làm: `boss/sub_boss`, máu × độ khó (không nhân phòng), `radius/contact_damage` từ mảnh `chinh`, hiện ở `B`, vòng sáng 0,6 s, cửa,
   Long Khí ≥ 50, `boss_appeared`, **đổi pha theo `nguong_pha`** (máu dừng ở ngưỡng, bất tử, xóa đạn + báo trước của trùm, `ai.on_phase_changed`)
   → BossBase **đừng** tự đếm ngưỡng (sẽ đổi pha hai lần); pha theo cơ chế riêng thì gọi `world.change_boss_phase(e)`.
2. **Ghép mảnh**: trong `setup`: `enemy.chain = Chain.from_parts(params["manh"], enemy.pos, <hướng đuôi>, Spawner.boss_damage_scale(world))`, rồi chỉ
   đi `enemy.pos` (đầu) — World kéo các đốt theo vết sau `tick`. Lặn: `enemy.targetable = false` + `enemy.chain.set_all_enabled(false)` (không bị ngắm,
   đạn đi xuyên, không chạm thân); trồi: bật lại. `damage_factor` đọc `enemy.last_hit_part`. Sát thương đòn: `don.st × Spawner.boss_damage_scale(world)`;
   đạn: `world.spawn_enemy_bullet(..., owner_uid = enemy.uid, attack_id = "<id đòn>")`; đòn vùng: `world.damage_player(raw, "<id đòn>", pos, enemy.uid, "<id đòn>")`
   → "Bị hạ bởi" (05 §4.8). Báo trước của trùm **không** `soft`.
3. Ô `B` (7, 12) của `c1_phu` nay là `DEEP` (đề nghị G): trùm không bay bị `Enemy.move` (`flying = false`) chặn trong nước — Thuồng Luồng nên gán thẳng
   `enemy.pos` theo đường bơi, hoặc `enemy.flying = true`.
4. **Trạng thái** (đề nghị B mục 4 M0b, API.md §12): đã có trên `Enemy`. Nhân tốc chạy với `enemy.speed_mult()`, nhịp hồi/ngắm/bắn với `enemy.tempo_mult()`;
   Choáng: World không gọi `tick` (`anim = "stun"`); Trói/Choáng: `Enemy.move` không dời. Cần sửa `ban_thang.gd` + AI M1 (Chậm của Sóng Chậm là kỹ năng M1).
5. Quái do trùm gọi: `Spawner.make_enemy(world, kind, pos, false, true)` + `world.add_enemy(e)` — trùm chết thì lõi cho tan (`enemy_vanished`), không rơi sò.
6. Đẩy lùi 3 px khi trúng đạn ta (quái thường, không trùm/chuỗi): lõi dời `enemy.pos` bằng `move_circle` **trước** `on_damaged` — AI có lưu vị trí neo thì đọc lại `enemy.pos`.
7. Tinh Anh: lõi đã nhân máu ×2,5 / st ×1,3 / tốc ×1,1; AI thêm viên (`AIKit.elite_extra_fan`, `tinh_anh.them_vien_toa`). Hành động có tiếng không báo trước:
   `world.push_event(Events.ENEMY_ACTION, {"uid", "kind", "action"})` (đề nghị E).

### → Luồng C (kỹ năng, cân bằng, bot)
1. Khóa data lõi đang đọc với **mặc định = tài liệu** (bảng API.md §14) — đề nghị C ghi vào file của C (số bằng mặc định → không lệch phát lại):
   `nguoi_choi.json`: `long_khi {hoa_rong_so_dot 4, hoa_rong_khoang_dot 10, hoa_rong_ban_kinh 14, hoa_rong_he_so 1.5, hoa_rong_nhip 0.25, song_ban_kinh 40,
   song_he_so 3.0, xoa_dan_ban_kinh 16, tu_lai_nhip 0.3, tu_lai_cum 48, tu_dong_ban_kinh 96, tu_dong_so_quai 3}`, `day_lui: 3`, `mieu {hoi_mau 0.4, ban_kinh 24}`,
   `trum_phu_hoi_mau: 0.2`; `ngan_sach.json`: `trang_thai {tran_cham 0.5, tran_cham_trum 0.25, troi_trum_toi_da 0.3, troi_noi_nghi 3, chay_chu_ky 0.5,
   doc_chu_ky 1}`, `do_kho.thuong.vo_so 1`, `do_kho.ac_mong.vo_so 1.5`, `trum {bat_tu_chuyen_pha 1.5, thang_sau_giay 1.5}`; `ky_nang.json` khóa gốc
   `ti_le_bac {thuong 0.62, quy 0.30, than 0.08}` (trả lời đề nghị M0b mục C.4: A đọc `ky_nang.json` trước, không có thì `ngan_sach.json`).
2. `than_khi.json` (`than_khi: [{id, trong_so?, tham_so}]`) và `song_ky.json` (`song_ky: [{id, cap [hanh_a, hanh_b], trong_so?, tham_so}]`) là file tùy chọn:
   thiếu thì Miếu chỉ có "Hồi 40%" (quyết định `relic` khi hết Thần khí = hồi máu, bot không kẹt) và không có thẻ Thần. M1 cần ≥ 2 Thần khí.
3. `skill_effects.gd`: móc mới `on_relic(w, id)`, `on_room_start(w)`, `target_bonus(w, e, source) -> float` (M), `dot_mult(w, e, source) -> float` (T),
   `hash_parts(w) -> Array` (trạng thái riêng vào băm); gây sát thương: `world.damage_enemy_other(e, coef, can_crit, "<id kỹ năng>", at, part)`; trạng thái:
   `Status.apply_slow/burn/poison/root/stun`; đạn thêm: `world.fire_extra_bullets(shots)`; khóa tia trong `volley`: `bounce, bounce_k` (Nảy Tường),
   `pierce, pierce_k, pierce_min` (Xuyên Giáp), `speed, radius`. Chỉ số: `stats.lk_mult` + **`stats.dragon_steps += World.steps(0.5)`** mỗi lần Hơi Rồng
   (lõi không tự cộng), `stats.shell_pct` (Ngọc Biển Đông), `stats.knockback`. Hiệu ứng Thần khí viết ở skill_effects (relics.gd chỉ khung rút + `params`).
4. Giới hạn bể M1 (15 kỹ năng Kim/Thủy/Hỏa): `trong_so: 0` → kỹ năng không bao giờ ra (`Skills.pool` bỏ). Với 3 hành đó chỉ Song Kỹ Kim–Thủy đủ được.
5. Bot: Miếu cửa mở sẵn; chạm cửa mà chưa dâng hương thì mở bảng → BotBrain hiện tại qua được (6/6 lượt chạy hết 20 phòng). Muốn tới bàn thờ:
   `world.room.goal_point(world)`. Trùm: `world.get_boss()`. Thẻ: `decision_needed.tiers / twins`. Rồng tự lao khi cần thả → `_dragon_dir` bỏ được.
6. `tools/phat_lai.gd -- --ghi-lai` đã có nhánh `tao_boi.cong_cu = "BotInput"` (gọi `BotSim.run(header, bot, World.steps(giay), hoi_sinh, true)["ban_ghi"]`).
7. API.md §5 đã thêm dòng `BotInput` / `BotSim` (đề nghị C.1 M0b); 07 §5 đã thêm `tinh_anh.them_vien_quat/them_vien_toa` (đề nghị C.2).

### → Luồng F (giao diện, view, main)
1. **Miếu**: `rc.decision_requested("shrine", options)` — options `["heal"]` hoặc `["heal", <id Thần khí>]`, sự kiện có `heal_amount`, `relic` → bảng 2 thẻ
   (05 §4.6) → `rc.submit_decision("shrine", "heal" | "relic")`. `run_overlay.gd` (dòng ~44) đang coi mọi `awaiting_kind` khác `card` là "hoi_sinh" — sửa.
   Phím 1/2 ở Miếu đã chạy (KeyboardInput) để thử trên Mac khi chưa có bảng.
2. **Thanh máu trùm**: `w.get_boss()` (`hp/hp_max`, `phase_thresholds` vạch 66/33%, `kind`, `sub_boss`), hiện từ `boss_appeared`, ẩn khi chết; tên pha:
   `phase_changed.name` (khóa dịch, B điền `ten_pha`) → dải chữ 2,5 s.
3. **Vẽ**: thân rồng `w.player.dragon_chain.pos[i]` (4 đốt, đầu = `player.pos`) khi `state == DRAGON`; sóng `dragon_wave {pos, radius}`; vỏ sò `w.pickups`
   (`count, pos[i], amount[i], flying(i)`) — hiện chưa vẽ; trùm ghép mảnh `enemy.chain.pos/role/enabled`; trạng thái quái (`slow_steps, burn_steps,
   poison_steps, root_steps, stun_steps`, `status_applied`); Tinh Anh `enemy.elite`; `enemy_vanished` (tan, không hạt chết).
4. **Cảm giác đánh**: `enemy_hit.knockback` (lõi đã dời quái — view không dời thêm); `boss_defeated` (Juice đang dùng `enemy_killed.boss` cho chậm thời gian —
   giữ một chỗ); `dragon_started` → tối màn 30% 0,1 s + rung máy 30 ms; `player_dodged` → "Độn!".
5. `main.gd`: bỏ các chỗ **TẠM** `_wait_until` → `script_input.hold()` / `release()`, `idle_advance(world, n)`, `waiting_steps(world)`; bỏ nhánh TẠM
   `_pending_room_build` → `w.is_room_pending()`; `project.godot` đã có `[internationalization] locale/translations` (vi, en) + `fallback="vi"` → `_load_translations`
   bỏ được. Cờ 07 §9.5: `--phong=N --ky-nang=a,b --than-khi=x` → `RunState.debug = {"phong_dau": N, "ky_nang": "a,b", "than_khi": "x"}` (+ `bat_tu`), `--chuong=` → `chapter`.
6. `player_hit.owner_kind / attack` cho "Bị hạ bởi: Cá Kiếm (húc)" (đề nghị F.5 M0b) — có khi AI truyền `owner_uid / attack_id`; chạm thân luôn có.
7. `kiem` mới (`ScriptInput.check_value`): `than_khi, loai_phong, trum_mau, trum_pha, vat_pham`.

### → Luồng E (âm thanh)
- Đã thêm hằng `ENEMY_ACTION`, `PLAYER_DODGED` (`source, how: dodge|block, pos`), `SKILL_PROC`; chuỗi khớp đúng mục E.A.2 (`enemy_hit.source/part`,
  `room_started.room_type`, `skill_taken.tier`, `pickup_collected.kind = "vo_so"`, `dragon_wave`, `boss_appeared`). `pickup_collected` **gộp mọi vỏ sò nhặt trong một
  bước** (`count`). API.md §6 đã ghi "AmThanh tự gắn mọi RunController".

### → Luồng G (phòng)
1. `quai_tu_phong`: đã lọc ở `Spawner.allowed_kinds(rules, chuong, so_do, phong)` (RoomRunner truyền phòng); sơ đồ có `quai_cho_phep` toàn quái chưa tới lượt thì
   lấy bể chương đã lọc (không ra phòng trống). `test_room_flow` / `test_wave_two` nay so **tổng `gia`** với ngân sách.
2. Điểm `b` / `B` giữa nước → `DEEP` (`Grid._water_point`: 4 ô kề là `~` hoặc ký tự điểm, có ít nhất một `~`).
3. Miếu: tới cách một ô `M` ≤ 24 px; cửa mở sẵn. `c1_tru` (phòng 20) chưa có → sơ đồ dự phòng `RoomRunner.fallback_rows("trum")` tới M2.

### → Luồng Q (kiểm thử)
- Kịch bản dùng được: `cho_mieu`, `chon 1|2` ở Miếu; `kiem than_khi / loai_phong / trum_mau / trum_pha / vat_pham`; vào thẳng phòng N khi F nối cờ `--phong=`.
- Bản ghi mới `tests/phat_lai/m1_c1.json`. Phòng 10 trong bản ghi đang chạy tạm cho tới khi B thêm Thuồng Luồng.

### → Trưởng thiết kế (chỗ tài liệu chưa nói, A đang hiểu — đề nghị ghi vào 02)
1. 02 §3 "rồng nước 4 đốt": đốt cách nhau 10 px theo vết đường đi, mỗi đốt hitbox 14 px; "chỗ đông quái nhất" = điểm ngắm của quái có nhiều quái khác trong 48 px nhất
   (hòa: gần rồng nhất); thả cần mà hết quái thì rồng đứng yên.
2. Miếu (02 §1.1, 05 §4.6): cửa mở sẵn; tới gần bàn thờ (24 px) **hoặc** chạm cửa mà chưa chọn thì mở bảng — không bỏ lỡ lần Miếu. Hết Thần khí: chỉ còn hồi máu.
3. Trùm qua ngưỡng pha: máu **dừng ở ngưỡng** (một đòn to không bỏ qua pha). Trùm chương chết → 1,5 s sau thắng lượt (chậm thời gian + vỡ ba khúc).
4. Vỏ sò (04 §2.1): mỗi lần rơi là một đống; bán kính nhặt 12 px; "+10 sạch phòng" rơi ở chỗ con cuối chết rồi bay về cùng các đống khác.
5. Bậc thẻ hết thẻ: Quý → Thường, Thường → Quý, Thần → Quý → Thường; sau trùm phụ mà hết Quý thì ra thẻ Thường (không bù "Hồi 15%" khi còn kỹ năng).

### Từ luồng A — sau review chéo M1 (18/10/2026)
**→ Luồng C** (bot, cân bằng, `ngan_sach.json`)
1. **Miếu**: `BotBrain` (`scripts/bot/bot_brain.gd` ~dòng 539) gửi `"relic"` mà không xem `world.awaiting_options`. Nay World `strict` **từ chối** `"relic"` khi
   options chỉ có `["heal"]`; ngoài strict vẫn áp hồi máu nhưng `push_warning` + `decision_applied {value "heal", requested "relic"}`. Sửa: chỉ chọn `"relic"`
   khi `(world.awaiting_options as PackedStringArray).size() >= 2` (như `DemoPilot`).
2. **Đo DPS trùm** (02 §13): dùng `enemy_hit.dealt` (máu thật mất, sau kẹp ngưỡng pha, không tính phần thừa khi chết) thay cho `amount` (số nổi). Có cả `Damage.Hit.dealt`.
3. `ngan_sach.json`: thay `"the_sau_khi_sach": 1.0` bằng `"the_sau_khi_hut": 0.4` (02 §1.2: thẻ lật 0,4 s sau khi hút vỏ sò xong). Lõi nay tính độ trễ thẻ =
   `kinh_te.vo_so_trong_luot.hut_giay` + `the_sau_khi_hut` (mặc định 0,4); khóa cũ không còn được đọc (07 §5 đã sửa). Diễn biến không đổi (0,6 + 0,4 = 1,0 s).

**→ Luồng F** (view): số nổi vẫn là `enemy_hit.amount`; muốn số khớp máu mất ở đòn qua ngưỡng pha thì đọc `dealt`. Bảng Miếu chỉ cho bấm Thần khí khi options có 2 phần tử
(ScriptInput `chon 2` khi hết Thần khí nay báo lỗi kịch bản).

**→ Luồng B**: `Chain.move_head` nay ghi vết đúng cả khi đầu đi chậm (< 0,5 px/bước) — trùm trườn/nhích chậm vẫn bám góc rẽ. Không đổi API.

## Từ luồng D (Hình) — sửa sau review chéo M1, 18/10/2026

Đã sửa trong luồng D (sinh lại bằng `python3 tools/sinh_hinh/tat_ca.py`, 2 lần cùng băm; `kiem_mau.py` ĐẠT; `test_hinh.gd` 16 test đạt):
đạn địch cỡ 6 px vẽ lại (lõi 4 × 4, viền tối chỉ cung dưới-phải; cỡ 8 viền tối nửa dưới-phải) — `dan.py` tự kiểm thu 50% trên cát/biển/ngọc/xám
vẫn còn màu lõi; `tinh_anh.gdshader` tự nới quad 2 px mỗi phía (hào quang đủ 4 phía kể cả Cá Kiếm chạm 4 mép khung); `mieu.png`, `den_da.png`
xuống ≤ 8 màu/khung; chim Lạc của thẻ Thần ra khỏi `vung_chu` (sao trên/dưới thu 9 × 9); biểu tượng Thủy-Quý nền tối hơn + vòng tối 1 px;
`tk_vay_rong` đặt thẳng lên nền vàng hoa hòe; rồng nước thân sáng (bọt/trắng ngà) + bờm vây ngọc + sừng dày; ảnh dựng thử trận
`tools/out/xem_phong_c1_phu.png` (Thuồng Luồng + rồng + 6 quái + đạn 6/8/10 px, cỡ thật / ×2 / thu 50%) do `tools/sinh_hinh/xem_tran.py` sinh.

### → Luồng F (`scripts/view/world_view.gd`)
1. **Tinh Anh**: `tinh_anh.gdshader` nay nới quad trong `vertex()` dựa vào `VERTEX_ID` + dấu của `VERTEX` → yêu cầu **gốc Sprite2D nằm trong khung**
   (đúng với cách WorldView đang đặt: `centered = false`, `offset = -tam`). Không dùng shader này với `region_enabled` hay AtlasTexture. Cách gắn
   khác giữ nguyên (mục D.F.4 ở trên: `khung_px`, `chop`, `pha`). Đã thử render GL Compatibility: thường + `flip_h`, hào quang đủ 4 phía, không lệch hình.
2. **Rồng**: nhắc lại mục D.F.2 — bỏ `_player.modulate = Color("#7CF2C8")` khi `DRAGON`. Rồng mới tách Thuồng Luồng bằng độ sáng (thân trắng ngà/bọt);
   nhân modulate xanh bạc hà làm thân sáng ngả màu ngọc, kéo hai con lại gần nhau.

### → Luồng B (`data/quai.json`, Thuồng Luồng)
- Sửa mục D.B.2: sprite đạn 6 px nay **tự đạt** 02 §12 mục 6 (thu 50% vẫn ra hồng/xanh chanh trên cát và nước). `ban_kinh_dan = 3` dùng được;
  đổi lên 4 hay không là quyết định cân bằng của B, không còn là điều kiện đọc được.

### → Trưởng nhóm (tài liệu)
- Rồng Hóa Rồng vẫn theo cỡ 06 §3.1 (đầu 16, thân 12): ở cỡ thật đầu rồng ~13 × 12 px, nhỏ hơn bán kính chạm 14 px (02 §3) — quái trúng đòn khi
  chưa thấy chạm. D đã tăng tương phản; đổi cỡ (đầu 24, thân 16) cần sửa 06 §3.1 trước (như đề nghị cũ của D). Hoặc giảm bán kính chạm 02 §3 về ~10 px.
- 06 §1 "≤ 8 màu" đã đạt cho mọi vật thể M1 (bàn thờ 32 × 32 cũng ≤ 8), không cần nới lên 12. `test_hinh.gd::test_so_mau_moi_sprite` kiểm từng khung.

## Từ luồng B (Quái và trùm) — M1, 18/10/2026

Đã có: 5 quái chương 1 + Ốc Con (03 §2.1) trong `data/quai.json` (`tom_binh, cua_da, sua_lua, ca_kiem, oc_muon_hon, oc_con`; neo khung chép từ
`khung_hinh.json`), 6 kiểu AI dùng lại ở `scripts/core/ai/` (`ban_thang` ShooterAI, `khien` ShellAI, `bay` FlyAI, `ban_toa` BurstAI, `huc` ChargeAI,
`tach` SplitAI, `lao` RushAI — `nem_vong`, `don_tho` là M3/M4), `AIKit` thêm tìm đường (`chase_dir/chase_step`: thấy thẳng → đi thẳng, bị
chặn → trường BFS 8 hướng tới ô người chơi; bộ đệm là hàm thuần của lưới, không vào băm), `walk_clear`, `walk_ray_length`, `tempo_ticks`
(Chậm), `fan_telegraph`, `in_ring/in_fan`. Trùm: `scripts/core/boss/boss_base.gd` (BossBase: chu kỳ đòn theo `chu_ky_pha`, nghỉ giữa đòn,
`ac_mong_them` — chu kỳ/đòn thêm/`gan_vao`/`bi_dong`, hủy đòn khi lõi đổi pha) + `thuong_luong.gd` + `data/trum/thuong_luong.json`
(A/B/C, Ác Mộng D). Mọi AI tôn trọng Chậm/Trói/Choáng (tốc × `speed_mult`, hồi × `tempo_mult`; thời gian báo trước theo bước thật).
Test mới: `tests/test_ai_quai.gd` (19), `tests/test_ai_dieu_huong.gd` (4: không kẹt — 5 quái đuổi × 8 sơ đồ × 3 điểm × 2 đích = 240 lượt;
đạn không sinh sau tường, không lọt khe chéo, không nằm trong ô chặn — 8 sơ đồ + c1_phu), `tests/test_trum.gd` (14: số liệu 03 §3.2, luật báo
trước 3 mức trên **dữ liệu mọi trùm** và **lúc chạy**, chu kỳ Thường/Ác Mộng, từng đòn, tất định, lưu/tải đầu phòng 10).
Đã chạy `tools/phat_lai.gd -- --ghi-lai`: `m0b_c1.json` `a685b54b…`, `m1_c1.json` `49dcac98…` (qua Thuồng Luồng thật), 3 lần khớp.
`run_tests.gd`: 257 test / 17.830 kiểm tra, **6 lỗi — đều ở `test_phong.gd::test_gioi_han_tinh_ca_phong`** (mục A.1 dưới, file của A).
`mo_phong.gd -- --lan=30 --seed=1 --bot=trung_binh --kiem-phat-lai`: 30/30 chạy hết, **0 KẸT, 0 LỖI**, phát lại khớp cả 30; Thuồng Luồng
hạ trung vị 45,7 s. Bot `hoan_hao` 20 seed vào thẳng phòng 10: Thường và Ác Mộng đều 0 lần trúng, 0 lần chết (M1 tiêu chí 4).

### → Luồng A (lõi)
1. **Đỏ duy nhất của suite**: `test_phong::test_gioi_han_tinh_ca_phong` (luồng G báo trước ở mục G→A.6) — nay `quai.json` có `ca_kiem` nên
   phòng 12 (2 đợt) trên `c1_05` rút được 2 Cá Kiếm (6/300 seed). `Spawner.plan_wave` đếm `gioi_han` lại từ 0 mỗi đợt. Đề nghị: thêm tham số
   `prior: Dictionary = {}` cho `plan_wave` (khởi `counts = prior.duplicate()`), `RoomRunner` giữ `wave_counts` (đặt lại ở `_enter_combat`,
   cộng sau mỗi `plan_wave`, vào `hash_parts`). Chỉ ảnh hưởng phòng ≥ 12 (M2), không đổi bản ghi M1.
2. `API.md` §2 thêm: kiểu AI M1 (`ShellAI.is_open()`, `ChargeAI.mode` NGAM/HUC, `BurstAI`, `FlyAI`, `SplitAI`, `RushAI`), `BossBase`
   (`current`, `attack_steps`, `cycle_for(pha)`) + `ThuongLuongAI` (`submerged`, `home`, `stage`, `ring_min/ring_max`), `AIKit.chase_dir /
   chase_step / walk_clear / fan_telegraph`. Đề nghị A đưa `Telegraph.fan(...)` (và `band`) vào `telegraph.gd` — B đang dựng quạt bằng
   `AIKit.fan_telegraph` (trường giống bot đọc: `angle` = nửa góc, `length` = bán kính).
3. Cá Kiếm tự choáng khi đâm tường bằng `enemy.stun_steps = 48` (lõi bỏ AI, `anim = "stun"`) — không qua `Status.apply_stun` nên không phát
   `status_applied`. Nếu muốn HUD/âm báo "choáng" thì A cho một hàm `Status.self_stun(...)` (không tính nội nghỉ), B đổi sang gọi.
4. Thêm `class_name` mới → phải chạy `GODOT --headless --path . --import` trước `run_tests.gd` (nếu không: "Could not find base class BossBase"
   và cả `FxView`/`ChainView`/`ShrinePick` của F). Nên ghi một dòng vào `TESTING.md` (Q) / `run_tests.gd` (A).
5. AI đổi diễn biến có chủ ý (6 quái mới, Tôm Binh tìm đường khi bị che + Chậm) — B **không** tăng `RULES_VERSION` (file A); bản ghi đã sinh lại.

### → Luồng C (bot, cân bằng)
1. Báo trước bot đọc được: Cua Đá 2 vạch **soft** nằm ngang từ 2 mũi kìm (0,5 s); Sứa Lửa vòng **soft** quanh thân 0,6 s rồi 8 viên tỏa
   (Tinh Anh 12); Cá Kiếm vạch đỏ **không soft**, dài đúng quãng húc + thân, 0,6 s; Thuồng Luồng: B vòng r 20 (0,6 s, ở chỗ bóng — `enemy.pos`
   khi `targetable = false`), C quạt (`kind "quat"`, gốc ở **đuôi**, nửa góc 45°, r 64, 0,7 s), D 3 vạch (Ác Mộng). Bóng lặn 0,4 s đầu của B
   chưa có báo trước (bóng = `get_boss().pos`, không gây sát thương).
2. Cân bằng (30 lượt `trung_binh` hồ sơ trống, seed 1–30): **qua phòng 10: 100%** (mục tiêu M1 45–65%), trúng TB 2,1 lần/lượt; Thuồng Luồng
   hạ trung vị 45,7 s (mục tiêu 45–75 ✓), DPS hiệu dụng trung vị 26,3 (bảng 02 §11.1: 21). Nguồn trúng nhiều nhất: Ốc Con chạm, A của Thuồng
   Luồng. Số quái đúng 03 §2.1 — chỉnh độ khó qua bot/ngân sách/`quai_tu_phong` hoặc đề nghị trưởng thiết kế đổi số.
3. `tach.gd` có `tran_thuc_the` 16 (02 §5.7, tổng quái sống kể cả quái phụ) trong `tham_so_ai`; nếu C muốn đặt ở `ngan_sach.json` thì báo B đọc.

### → Luồng F (view, HUD)
1. `anim`: Cua Đá `windup` suốt lúc giơ càng tới phát bắn rồi `attack` tới hạ càng (cả 1 s là khung 2; `ShellAI.is_open()` = mất giáp);
   Sứa Lửa `windup` 0,6 s (sáng lên); Cá Kiếm `windup` (vạch) → `attack` (húc) → `stun`; Ốc Mượn Hồn `attack` khi sát người chơi (vươn càng);
   Ốc Con `walk`. Hướng: Cua Đá/Sứa `facing` chỉ ±x (lật); Cá Kiếm `facing` = hướng húc (xoay sprite tùy F).
2. Thuồng Luồng lặn: `enemy.targetable = false` và mọi `chain.enabled = 0` → ẩn chuỗi, vẽ `fx/bong_lan.png` ở `enemy.pos`; trồi: `anim
   "attack"` 0,2 s (khung `dau_ha`). Báo trước: vòng (B), **quạt** (C), 3 vạch (D). **Thanh máu**: Thuồng Luồng không pha — `phase_thresholds`
   rỗng → đừng vẽ vạch 66/33% (ảnh chụp phòng 10 hiện đang chia 3 đoạn).
3. "Bị hạ bởi" (`player_hit.attack`): `boi_vong`, `lan_troi`, `quay_duoi`, `phun_nuoc` (Thuồng Luồng), `ban` (Tôm Binh, Cua Đá), `no_toa`
   (Sứa Lửa), `cham` (chạm thân, cả Cá Kiếm húc) — cần khóa dịch.

### → Luồng E (âm thanh)
- Thuồng Luồng phát `enemy_action`: `lan` (bắt đầu B, và lần lặn về mép sau khi nổi 0,6 s), `troi` (đúng bước vòng hết giờ), `quay_duoi` (đúng
  bước quạt hết giờ), `phun` (D) → AmThanh thôi suy từ báo trước cho trùm này (như E thiết kế). Cá Kiếm: `enemy_dash` lúc bắt đầu húc.

### → Luồng D (hình)
- Thuồng Luồng dùng đúng gợi ý của D: HB đầu 9 / đốt 6 / đuôi 5, khoảng đầu–đốt 12, đốt–đốt 9 (tổng 75 px). Đạn trùm bán kính 4 (8 px);
  đạn quái thường giữ 3 (6 px). Cua Đá đạn ra từ `neo_ban_ds` hai bên (không lật theo hướng).

### → Luồng Q (kiểm thử, chơi thử)
- Lọc: `-- --loc=test_ai_` (quái, tìm đường) và `-- --loc=test_trum`. Xem trận: `GODOT --path . -- --phong=10 --bat-tu --tu-dong` (thêm
  `--do-kho=ac_mong` cho đòn D). Phiếu chơi thử: Cá Kiếm vạch đỏ có đủ đọc không; Cua Đá giơ càng 1 s có thấy là cửa sổ đánh; B Thuồng Luồng
  — bóng lặn 0,4 s rồi vòng đỏ 0,6 s có kịp né (bot `hoan_hao` né 100%).

### → Trưởng thiết kế (chỗ tài liệu chưa nói, B đang hiểu — đề nghị ghi vào 03 §2.1 / §3.2)
1. Cua Đá: 2 viên bay **ngang** trái/phải từ hai kìm, bắn ở 0,5 s của lần giơ càng 1 s (có vạch mờ), đứng yên cả lúc giơ càng; bò về phía
   người chơi theo đường tìm được. Tinh Anh: mỗi bên 2 viên (một viên vẫn nằm ngang).
2. Sứa Lửa: trôi 20 px/s về phía người chơi, thôi tiến khi còn 40 px, lượn sin ±8 px 0,5 Hz; đứng yên lúc sáng; vòng 8 viên xoay nửa khe mỗi lần nổ.
3. Cá Kiếm: chỉ húc khi người chơi ≤ 120 px và có đường bắn; đâm tường, nước sâu hay cửa đóng đều choáng 0,8 s; nghỉ 1,5 s tính từ lúc húc xong
   (vừa nghỉ vừa tiến lại); hồi lần đầu 0,5–1,5 s.
4. Ốc Mượn Hồn: 2 Ốc Con hiện cách xác 6 px, có vòng sáng 0,6 s như mọi quái (02 §5.5) dù sát người chơi; không tách thêm khi đã đủ 16 quái sống.
5. Thuồng Luồng (03 §3.2 không cho số): bơi 80 px/s theo vòng mép hồ chiều kim đồng hồ; A đuôi bắn **nhắm người chơi**; B bóng lao 260 px/s
   trong 0,4 s rồi **đứng yên** dưới vòng đỏ 0,6 s; trồi xong nổi 0,6 s (cơ hội đánh đầu), lặn, về mép gần nhất 200 px/s; vòng 10 viên chừa
   khe hướng về người chơi; C lướt mép 160 px/s tối đa 1,2 s để **đuôi** tới chỗ mép gần người chơi rồi quạt từ đuôi; D 3 tia ±20°, mỗi tia 5 viên
   cách 0,08 s. Chậm làm chậm bơi/nghỉ, không kéo dài báo trước.

## Từ luồng F (Giao diện và cảm giác đánh) — M1, 18/10/2026

Đã có (chỉ `scripts/view/`, `scripts/ui/`, `scripts/main.gd`, `localization/`, `data/meo.json`, test F):
- **Cảm giác đánh 02 §12** — `juice.gd` rung theo **mức** (NHẸ 1 px chí mạng · VỪA 2 px Tinh Anh/trùm phụ chết, Hóa Rồng · MẠNH 3 px trúng đòn, sóng rồng ·
  TRÙM 4 px chuyển pha/trùm chết), khựng 40/60 ms (trần 100 ms/s của RunController), chậm 0,25× 1,2 s theo `boss_defeated`, rung máy 15/30/40 ms,
  tối màn 30% đầu Hóa Rồng, viền đỏ khi trúng, **đỏ viền cận chết** (máu ≤ 25%, nhấp nhịp tim), chớp trắng màn khi trùm chết; Cài đặt Rung màn 0 → không rung.
  `world_view.gd`: chớp trắng `chop_trang.gdshader`, **Tinh Anh `tinh_anh.gdshader`** (instance `khung_px`/`chop`/`pha`), quái bẹp 0,08 s khi trúng,
  sao trúng đòn vẽ bằng code + `fx/trung.png`, số sát thương (trắng / vàng ×1,5 chí mạng / cam Cháy / lá Độc) — **sửa lỗi M0b lần 3**: không còn
  tối thành ô đen (tối tối đa 70%, tắt bằng thu nhỏ về tâm), "Né!", "Độn!", khói `fx/chet.png` + 6–10 hạt `mau_hat_hex`, Tinh Anh `fx/no.png`, trùm
  2 nổ + 40 hạt + vòng sóng, hạt dùng chung trần **300**, vòng hiện quái `vong_hien`, dấu trạng thái (Cháy/Độc/Chậm/Trói/Choáng — vẽ bằng code tới khi
  có `fx/dau_trang_thai.png`), vỏ sò trên sàn + bay về + lấp lánh `fx/nhat.png`, lao cầm tay `vu_khi_tay.png`, người chớp trắng 60 ms khi trúng,
  Miếu (sân gạch, `mieu.png`, `den_da.png`, khói hương), vòng Long Khí đầy `fx/long_khi.png`.
  `chain_view.gd`: **rồng Hóa Rồng** (`rong_nuoc.png` 16 hướng, `dau_gam` 0,3 s đầu + lúc sóng, quầng nước = vùng chạm 14 px, vệt `vet_nuoc`,
  sóng `song_nuoc`, sóng cuối 3 vòng + hạt) và **trùm ghép mảnh** (`trum/<kind>.png`, lặn → `bong_lan`, sóng loang lúc lặn/trồi, chớp khi trúng/chuyển pha).
  `telegraph_view.gd`: 0,1 s cuối "chốt" (đầy 75%, viền trắng ngà), mũi tên `mui_huc` ở đầu vạch cứng, dấu "!" `cham_than` trên chủ đòn > 15 / trùm,
  vạch ngắm mềm thành nét đứt 1 px (nhiều Tôm Binh cùng ngắm không còn là rừng dải trắng).
- **HUD 05 §3**: máu (vệt máu nhạt dần, nhấp khi ≤ 25%), Long Khí (đầy: rồng nhỏ `ui/hud.png` + "×2" + vòng quanh người; chạm đúp sớm: thanh rung
  0,15 s; đang rồng: thanh = thời gian rồng còn lại), "Phòng N/20" + biểu tượng chương + "Biển Đông", vỏ sò `ui/tien.png` (nảy khi nhặt), nút ≡
  `ui/nut_nho.png`, **thanh máu trùm** trên hàng tường 0 (tên, vệt máu, vạch ngưỡng pha thật, chớp khi bất tử chuyển pha), **dải thông báo** (tên trùm
  24 px, tên pha, Thần khí / Song Kỹ vừa nhận, gợi ý lần đầu Hóa Rồng / Miếu — mỗi lượt một lần).
- **Màn chọn thẻ** (`card_pick.gd`): `the_ky_nang.png` theo bậc, biểu tượng 32 × 32 (chưa vẽ → chữ tắt), biểu tượng hành, tên, mô tả 1–2 dòng
  (dài thì 8 px), chân thẻ bậc · "Lần 2/3" · "→ Song Kỹ: X", dải tiêu đề `bang_tieu_de.png`, lật 0,08 s có nảy, `AmThanh.play_card_flip(bac)`.
- **Màn Miếu** (`shrine_pick.gd`, mới): "Hồi 40% máu" (`the_hoi_mau.png`) / Thần khí (khung Thần), chống chạm nhầm, chỉ bấm Thần khí khi options có 2.
- **Tạm dừng**: lưới kỹ năng + Thần khí (chạm xem tên, số chồng, mô tả), 6 chỉ số, Tiếp tục, Bỏ lượt (2 lần chạm).
- **Kết quả tối thiểu**: THẮNG/THUA/BỎ LƯỢT hoặc **"QUA PHÒNG 10"** (hết lát cắt M1), phòng, thời gian, quái hạ, vỏ sò chạy số, "Bị hạ bởi: <quái>
  (<đòn>)" + mẹo theo nguyên nhân (`data/meo.json`, vi/en). Vỏ sò nhặt trong lượt cộng vào `ho_so.vo_so` (thưởng đường xa/thắng: M2).
- `main.gd`: bỏ hết chỗ TẠM (`ScriptInput.hold/release/idle_advance/waiting_steps`, `World.is_room_pending`, bản dịch qua project.godot), bỏ gọi âm
  thanh tay; cờ `--phong= --ky-nang= --than-khi= --chuong= --long-khi=` (go_loi), `--het-sau=N` (mặc định 10; 0 = chơi tới 20), `--canh=<tên>`
  (cảnh trưng bày `scripts/view/showcase.gd`: `tinh_anh, rong, trum, vo_so, can_chet, the, mieu, tam_dung, ket_qua`).
- Khóa dịch: mô tả 30 kỹ năng + thẻ Hồi 15%, tên/mô tả 5 Song Kỹ (`sk.<id>.*`) + 5 Thần khí (`tk.<id>.*`), tên 7 quái, tên đòn (`don.<id>`), chữ Miếu /
  Tạm dừng / Kết quả / gợi ý. Test: `tests/test_giao_dien_m1.gd` (10 test) + `test_giao_dien.gd` (16). `--loc=test_giao_dien`: 26 test, 0 lỗi.
  `--do-hieu-nang`: khung TB 1,9 ms, p99 5,5 ms, draw call ≤ 23 — vẫn ĐẠT.

### → Luồng A (lõi)
1. Đỏ hiện tại của suite không thuộc F: `test_core_replay` (m0b_c1/m1_c1 lệch sau thay đổi data/AI mới nhất của B/C — cần `phat_lai.gd -- --ghi-lai`
   lần nữa) và `test_phong::test_gioi_han_tinh_ca_phong` (mục B→A.1).
2. Hết lát cắt M1 dùng `RunDecision("quit", "abandon")` khi vào phòng 11 → bản ghi/`run_finished` là `"bo"`; F tự hiện "QUA PHÒNG 10". Nếu A muốn
   kết quả riêng (vd. `result = "het_lat_cat"`) thì báo F.
3. Kết quả lấy thời gian = `world.step_index / 60` (lượt tiếp tục từ bản lưu đếm từ bước đầu phòng đã lưu — đúng ý "thời gian lượt").

### → Luồng B (quái, trùm)
1. "Bị hạ bởi": Cá Kiếm húc hiện "Cá Kiếm (chạm thân)" vì `attack = "cham"`; 05 §4.8 muốn "Cá Kiếm (húc)" → khi chạm trong lúc húc đặt `attack = "huc"`
   (khóa `don.huc` đã có). Đã có khóa `don.ban, no_toa, boi_vong, lan_troi, quay_duoi, phun_nuoc, phun, cham, huc`.
2. Tên pha (`ten_pha`) dùng khóa nào thì liệt kê ở đây — F thêm vào `chuoi.csv` (chưa có khóa: dải chữ hiện "<Tên trùm> nổi giận!"). Đề nghị `pha.<id>.<n>`.
3. Thanh máu trùm: đã bỏ vạch 66/33% khi `phase_thresholds` rỗng (mục B→F.2).

### → Luồng C (kỹ năng, cân bằng, bot)
1. Bể thẻ M1 đang ra cả `tr_*` (Bước Nhanh, Hơi Rồng, Tốc Đánh...) — D chưa vẽ biểu tượng nên thẻ hiện chữ tắt. Nếu M1 chỉ 15 Kim/Thủy/Hỏa (08 §1)
   thì đặt `trong_so: 0` cho Mộc/Thổ/Trung tính; nếu giữ thì nhờ D vẽ 5 ô `tr_*`.
2. Mô tả kỹ năng hiện ghi số tài liệu. Khi `tham_so` có khóa, F đổi chuỗi sang `{khoa}` (UiKit.skill_desc đã `format(tham_so)`) — C liệt kê tên khóa.
3. `--tu-dong` có hình dừng ở phòng 10 (hết lát cắt); muốn xem tới 20 thêm `--het-sau=0`. `mo_phong.gd`/BotSim không bị ảnh hưởng.

### → Luồng D (hình)
1. `fx/trung.png` nhỏ và màu đồng, gần như không thấy trên cát → F vẽ thêm sao 4 tia trắng ngà (vàng khi chí mạng) viền tối bằng code. Đề nghị bản
   12 × 12 sáng hơn (lõi trắng ngà + viền tối 1 px).
2. `fx/bong_lan.png` trên cát trông như vệt khói xám (bóng Thuồng Luồng đuổi lên bờ) — đề nghị tối hơn / ngả xanh chàm, mép rõ.
3. Biểu tượng `tr_*` (mục C.1) và `fx/dau_trang_thai.png` (06 §3.9; F đang vẽ dấu bằng code). Tile cầu `c1_04` (mục G→D/F) — F chờ hình.
4. Rồng Hóa Rồng 16 px: F thêm quầng nước đúng bán kính chạm 14 px nên đọc được vùng đánh; vẫn nhỏ so với Thuồng Luồng (đề nghị cũ của D về 06 §3.1).

### → Luồng E (âm thanh)
- Đã bỏ mọi lệnh gọi âm tay trong view/main (mục E→F.1); lật thẻ = `AmThanh.play_card_flip(bac)`; bảng Miếu lật thẻ `play_card_flip("thuong"/"than")`.

### → Luồng Q (kiểm thử)
1. `chon_the_nut.txt` nay **lỗi**: "Hút Nhựa" (Mộc) không còn trong bể thẻ seed 5 (data của C) → đổi tên thẻ trong kịch bản (hoặc `chon 1`).
2. Mới: `kiem man_hinh` = `mieu` khi bảng Miếu mở; GUI: `chon 1|2` ở Miếu, `nut <tên Thần khí>` / `nut Hồi 40% máu`. Cờ mới ở mục F trên.
3. Quay khung hình: `GODOT --path . --always-on-top --write-movie <dir>/f.png --fixed-fps 30 -- --canh=rong --cho=4 --anh=<x>.png`.
4. Có `class_name` mới (FxView, ChainView, ShrinePick, Showcase) → `--import` trước `run_tests.gd` lần đầu.
5. Phiếu "đã tay" M1 nên chấm thêm: đỏ viền cận chết có thấy không; "!" và mũi tên đầu vạch Cá Kiếm; vạch "chốt" trắng 0,1 s; Hóa Rồng (quầng,
   sóng cuối, thanh thời gian rồng); trùm phụ chết (chậm 1,2 s + nổ + chớp trắng); số sát thương không còn ô đen.

### → Trưởng nhóm (tài liệu)
1. 05 §3 "dấu vạch ở 66% và 33% cho trùm khác": F vẽ vạch theo **ngưỡng pha thật**; trùm một pha (Thuồng Luồng) không vạch. Đề nghị sửa câu này.
2. 05 §7.3 gợi ý "mỗi gợi ý hiện 1 lần": M1 làm **mỗi lượt một lần** (nhớ theo hồ sơ cần thêm khóa `goi_y_da_xem` vào `Profile.defaults()` +
   `tests/ho_so/trong.json` — làm ở M2 cùng Tạm dừng › Gợi ý).
3. Hết lát cắt M1 ở phòng 10 là quyết định của F theo 08 §1 (M1 = phòng 1–10); bỏ ở M2 (`SLICE_END_DEFAULT = 0`).

## Từ luồng C (Kỹ năng, cân bằng, bot) — M1, 18/10/2026

Đã có: `scripts/core/skill_effects.gd` (`class_name SkillEffects`: 15 kỹ năng Kim/Thủy/Hỏa + 5 trung tính, 2 Thần khí `tk_trong_dong`,
`tk_vay_rong`, đặc tính cấp 3/5 vũ khí), `data/ky_nang.json` (đủ `tham_so` 30 kỹ năng; **Mộc/Thổ `trong_so = 0` ở M1**), `data/than_khi.json`
(2 Thần khí), `data/vu_khi.json` (Lao Đồng đủ), `data/ngan_sach.json` + `data/nguoi_choi.json` (thêm khóa lõi API.md §14, số = mặc định),
bot M1 (`scripts/bot/`: gom quái, né báo trước + vạch húc, thân quái/đốt trùm, đường đi né gai, thẻ theo giá trị build + đổi thẻ, Miếu xem
`awaiting_options`, rồng lái ra khỏi bầy cuối Hóa Rồng, móc `forecast` cho `hoan_hao`, mô hình lỗi "lơ đãng"), `tools/mo_phong.gd` (qua phòng 10,
trùm, nguồn đòn, máu theo phòng, theo kỹ năng; `--dung-phong`, `--luyen-trum`, `--phong/--ky-nang/--than-khi`, `--bot-tham-so`),
`tools/mo_phong_song_song.sh`, `tools/tong_hop_mo_phong.py`, `tests/test_ky_nang.gd` (20 test), `tests/test_bot.gd` (21 test).
Báo cáo số đo: `bao-cao/2026-10-18-m1-can-bang.md`. Tiêu chí M1 (3) **đạt** (57,3% / 300 lượt), (4) **đạt** (20/20 seed, 0 lần trúng).
Đã chạy `tools/phat_lai.gd -- --ghi-lai` (số kỹ năng đổi): `m1_c1.json` băm `8be1328d…`, 3 lần khớp; `run_tests.gd` lúc C chạy: 257 test,
6 lỗi — đều là `test_phong.gd::test_gioi_han_tinh_ca_phong` (mục G → A.6, không phải C).

### → Luồng A (lõi, API.md)
1. API.md §1 nên thêm: `SkillEffects` có `class_name`; cờ đạn ta của C trong `BulletManager.flags`: `F_XUYEN_GIAP = 1 << 5`, `F_SAT_NUNG = 1 << 6`,
   `F_LIEN_XA = 1 << 7` (đề nghị ghi chú "bit 5–7 dành cho luồng C" ở `bullet_manager.gd`); `skill_effects.visuals(w)` cho view (mục F).
2. `on_hit(w, hit, e)` không biết viên đạn nào → C tìm lại viên theo vị trí (`SkillEffects.bullet_flags_at(w, hit.pos)`, viên vẫn còn trong mảng lúc
   gọi). Chạy đúng, nhưng nếu A đổi thứ tự (xóa viên trước `damage_enemy`) sẽ hỏng Sắt Nung. Đề nghị thêm `Damage.Hit.flags` (cờ viên) — khi có,
   C đổi sang đọc `hit.flags`.
3. `BotSim.run(..., stop_room = 0)` (tham số thứ 8, mới). Bản ghi bot có `tao_boi.dung_phong` khi sinh bằng `--dung-phong` / `--luyen-trum` →
   nhánh `--ghi-lai` của `phat_lai.gd` nên truyền `int(tao_boi.get("dung_phong", 0))` làm `stop_room` (hiện `tests/phat_lai/` chưa có bản ghi bot nên chưa cần).
4. Số kỹ năng đổi (mục Trưởng thiết kế 1) là đổi luật có chủ ý: C đã `--ghi-lai`; tăng `RunState.RULES_VERSION` hay không là quyết định của A.
5. Lao Đồng cấp 5 "đòn chí mạng +50%": C cộng vào `stats.crit_bonus` → áp cả chí mạng của hộ vệ (Rắn Nước, Chim Lạc). Muốn đúng chữ "đòn"
   (chỉ vũ khí) thì cần khóa `stats.crit_bonus_weapon` mà `_bullet_hits_enemy` cộng thêm — M1 vũ khí cấp 1 nên chưa ảnh hưởng.

### → Luồng B (quái, trùm)
1. **Cua Đá — Xuyên Giáp "xuyên vỏ Cua Đá"** (02 §7.2): `ai/khien.gd::damage_factor` đang luôn trả `shell_factor` khi không giơ càng. Đề nghị:
   trả 1,0 khi `world.skills.has("kim_xuyen_giap")` (đòn nào của người chơi cũng vậy — `damage_factor` không biết nguồn). Yêu Binh (M3):
   `blocks_bullet` đọc `bullet_flags & SkillEffects.F_XUYEN_GIAP`.
2. (Tùy chọn) móc `forecast(enemy, world, horizon) -> Array[{pos, vel, radius, t}]` trên AI quái/trùm: đạn sẽ sinh trong `horizon` giây tới — bot
   `hoan_hao` đọc để "biết trước đạn sắp bắn" (07 §9.3). Không có thì `hoan_hao` chỉ dựa vào báo trước; Thuồng Luồng vẫn đạt 20/20 seed, 0 lần trúng.
3. Ngư Tinh (M2) "ném trúng sắt nung": tia sắt nung có cờ `SkillEffects.F_SAT_NUNG`; trong `on_damaged` đọc bằng
   `SkillEffects.bullet_flags_at(world, hit.pos)` (hoặc `hit.flags` nếu A thêm).
4. Ghi nhận (không cần sửa): `thuong_luong:boi_vong` là đòn hạ bot `trung_binh` nhiều nhất (68/128 lần chết, ≈ 2,8 lần trúng/trận); `hoan_hao`
   né hết → công bằng. Nếu agent chơi thử chấm "đọc được" thấp ở trận này thì xem lại báo trước của đòn đó trước.
5. Sóng Chậm (Chậm 20/35%) và Trống Đồng (đẩy lùi 16 px) đã chạy thật ở M1 — AI cần nhân `speed_mult()` / `tempo_mult()` (API.md §12).

### → Luồng F (view, UI)
1. Hộ vệ / vùng để vẽ: `rc.world.skill_effects.visuals(w) -> Array[Dictionary]` mỗi khung: `{id: "thuy_ran_nuoc", pos}` (1–2 rắn, bán kính 26 quanh
   người), `{id: "hoa_chim_lac", pos, lao: bool}`, `{id: "thuy_nuoc_xoay", pos, radius, left}`, `{id: "tk_trong_dong" | "hoa_lua_lan", pos, radius, left}`
   (vòng nổ vừa xảy ra ≈ 0,2–0,3 s). Sự kiện `skill_proc {id, pos, radius?}`: `tk_trong_dong`, `hoa_lua_lan`, `thuy_nuoc_xoay`, `hoa_sat_nung` (lúc ném).
2. Vảy Rồng Mẹ đổi `player.hp_max` (+20, hồi luôn 20) — HUD đọc lại `hp_max` sau `relic_gained`. Thủy Độn: `player_dodged {how: "dodge"}` → "Độn!".
3. Mô tả thẻ (05 §9) đọc `tham_so` — 4 số đã khác 02 §7.2 (mục Trưởng thiết kế 1). Mộc/Thổ không ra thẻ ở M1.
4. `--tu-dong=trung_binh` nay có "lơ đãng" (đứng đờ ≈ 0,8 s, ≈ 0,9 lần/giây) — để quay video/demo đẹp dùng `--tu-dong=gioi`.

### → Luồng E (âm thanh)
- Nguồn `enemy_hit.source` của C: `thuy_ran_nuoc`, `hoa_chim_lac`, `thuy_nuoc_xoay` (nhịp 0,5 s — nên im như Cháy), `hoa_lua_lan` (nổ), `tk_trong_dong`
  (sóng trống); `skill_proc.id` như mục F.1 (Trống Đồng → `sfx_trong_danh`).

### → Luồng D (hình)
- M1 dùng đúng 2 Thần khí D đã vẽ (`tk_trong_dong`, `tk_vay_rong`). Hộ vệ cần hình (nếu chưa có): rắn nước nhỏ (~8 px), chim Lạc lửa (~10 px,
  khung lao), xoáy nước (bán kính 18), vòng sóng trống (bán kính 64), nổ Lửa Lan (bán kính 24 — dùng `fx/no.png` như D đã gợi ý).

### → Luồng Q (kiểm thử, `godot/TESTING.md`)
- Tiêu chí M1 (3): `../tools/mo_phong_song_song.sh 7 --lan=300 --bot=trung_binh --ho-so=res://tests/ho_so/trong.json --dung-phong=11`
  → dòng "qua phòng 10: X% (M1: 45–65%)" (C đo 57,3%). Một tiến trình: `-s res://tools/mo_phong.gd -- --lan=100 --bot=trung_binh --dung-phong=11`.
- Tiêu chí M1 (4): `-s res://tools/mo_phong.gd -- --lan=20 --seed=1 --bot=hoan_hao --luyen-trum` → "Trùm thuong_luong: 20 trận, hạ 20", không dòng "thua".
- Tiêu chí M1 (2) "100 lượt bot không SCRIPT ERROR": lệnh trên in số `SCRIPT ERROR` ra stderr (gộp từ nhật ký từng tiến trình); C: 0 / 300 lượt + 28 lượt trọn chương.
- Kết quả `KẸT` với `--luyen-trum --do-kho=ac_mong` = trận quá 180 s (máu trùm ×1,6), không phải lỗi.

### → Trưởng thiết kế (đề nghị ghi vào 02 / 07)
1. **02 §7.2 — số chỉnh bằng bot** (300 lượt, xem báo cáo): Đa Tia ×0,85 → **×0,75**/lần; Liên Xạ loạt thêm 75% → **45%**; Chim Lạc Lửa 120% → **80%** ATK;
   Thủy Độn 8% / 15% → **12% / 22%**. Lý do: ba kỹ năng nhân DPS áp đảo (+20–40 điểm % tỉ lệ qua phòng 10), DPS hiệu dụng phòng 10 từ 24,9 về 20,0
   (bảng 02 §11.1: 21). Ví dụ 02 §11 (phòng 20) tính lại theo số mới.
2. **07 §9.3 — mô hình lỗi "lơ đãng"** (C thêm): bot đứng đờ `lapse_s` giây (không thấy mối nguy mới, giữ nguyên tay), trung bình `lapse_rate` lần/giây
   khi đang đánh: `de` 1,2 × 1,0 s · `trung_binh` 0,9 × 0,8 s · `gioi` 0,4 × 0,5 s · `hoan_hao` 0. Không có nó thì `trung_binh` (trễ 0,2 s, nhìn trước
   0,5 s, nhiễu ±12°) né gần hoàn hảo: 100% qua phòng 10, ≈ 8 máu mất/10 phòng — không giống người chơi trung bình. Thời gian trùm/DPS đo được khớp bảng.
3. **02 §13 thời gian phòng**: phòng chiến đấu 1–9 trung vị **14,5 s** (mục tiêu 25–45 s). Ngân sách B(r) = 5 + 0,5r cho ít quái; phòng 12–19 (2 đợt)
   sẽ dài hơn nhưng khó lên tới 25 s. Đo lại ở M2 (cả lượt 20 phòng); nếu nâng B(r) thì `test_core.gd` (luồng A) đang ghi cứng B(1)=5, B(9)=9.
4. Cách hiểu C đang dùng (02 chưa nói): "Trúng gây Chậm/Cháy" chỉ tính tia vũ khí (cả loạt Liên Xạ), không tính hộ vệ/Cháy; loạt Liên Xạ của đòn
   sắt nung không ×2,5; Chim Lạc gây Cháy 18%/2 s; Rắn Nước bán kính chạm 6 px, nội nghỉ 0,4 s tính riêng mỗi rắn; Vảy Rồng "+20 máu tối đa" hồi luôn
   20; Trống Đồng chỉ nổ khi phòng còn quái (đếm lại từ đầu mỗi phòng); Nước Xoáy không hút trùm; Lửa Lan chỉ nổ khi quái đã Cháy từ trước đòn kết liễu.
5. Kỹ năng còn lệch > ±15 điểm (300 lượt, sai số ≈ ±8): Liên Xạ +19,9, Bắn Chéo +16,0 — đo lại bằng 500 lượt ở M2 rồi chỉnh tiếp.
