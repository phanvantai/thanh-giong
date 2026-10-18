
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
