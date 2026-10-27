
## Từ luồng E (Âm thanh) — M0b, 18/10/2026

Âm M1 đã có: 24 hiệu ứng + `nh_c1` + `nh_trum` (2 lớp) trong `assets/am/`, danh sách ở `assets/am/README.md`,
siêu dữ liệu `assets/am/danh_sach.json`. API: `src/audio.gd` (autoload `AmThanh`, class_name `AudioDirector`).

### → Luồng A (lõi, `project.godot`, `tests/run_tests.gd`, `events.gd`)
1. Autoload `AmThanh="*res://src/audio.gd"` đã có trong `project.godot` — giữ nguyên. Bus `Nhac` / `HieuUng` /
   `GiaoDien` **chưa** khai trong `default_bus_layout.tres`: `audio.gd` tự tạo lúc chạy (gửi về Master) + gắn lọc thông thấp
   (Ác Mộng) trên `Nhac` và `AudioEffectHardLimiter` (−0,5 dB) trên Master. Nếu A muốn khai tĩnh thì tạo
   `default_bus_layout.tres` với đúng 3 tên bus đó — `audio.gd` sẽ dùng bus có sẵn, không tạo trùng.
2. `tests/test_am_thanh.gd` (luồng E viết, 8 test / ~150 kiểm tra) theo quy ước của quang-trung: `RefCounted`, hàm
   `test_*(t) -> bool`, dùng `t.check(cond, msg)` / `t.eq(a, b, msg)`. Nhờ `run_tests.gd` nạp mọi `tests/test_*.gd` theo
   đúng quy ước này (nếu A chọn quy ước khác, báo lại E sửa test). Test cần `--import` trước (nạp `.wav`/`.ogg`).
3. (Tuỳ chọn) gọi `python3 tools/sinh_am/kiem_am.py --json` qua `OS.execute` như `kiem_mau.py` (07 §9.1): mã thoát 0 =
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
3. Nhạc: vào phòng chương 1 → `AmThanh.play_music(chuong.nhac)` (`"nh_c1"`, đã khớp `assets/data/chuong.json`); phòng trùm phụ/trùm →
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
"ObjectDB leaked / resources still in use" cuối `run_tests.gd` hiện là GDScript của `src/core/` (không phải âm).

→ **Luồng Q** (`docs/TESTING.md`): ghi rằng dưới `--headless` (driver âm Dummy không trộn âm) mọi tiến trình đã phát âm đều
in hai dòng "ObjectDB instances were leaked" / "resources still in use" khi thoát — vô hại, hành vi engine; bot lọc log nên
bỏ qua hai dòng này (chỉ coi `SCRIPT ERROR` là lỗi). Khi chơi thử M1: chấm riêng (a) `sfx_trung_quai`/`sfx_quai_chet` trên
loa điện thoại/MacBook có nghe rõ trên nhạc không, (b) lớp 2 nhạc trùm có nghe ra khi Thuồng Luồng < 30% máu, (c) `sfx_ne`
có chói khi né dày không. Ác Mộng chậm nhịp nhạc 5,6% (cố ý, xem `assets/am/README.md`).

## Từ luồng D (Hình) — M0b, 18/10/2026

Hình M0b đã có trong `assets/` (danh sách + kích thước khung: `assets/README.md`; số liệu khung, hoạt cảnh,
điểm neo, luật tile: `assets/khung_hinh.json`). Sinh lại: `python3 tools/sinh_hinh/tat_ca.py`. Test: `tests/test_hinh.gd`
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

Lõi đã có: `src/core/` (World, Grid, RngStreams, Events, RunState, RoomRunner, Spawner, InputFrame, RunDecision, Player, Enemy, EnemyAI,
BulletManager, Telegraph, Damage, Skills, RulesData), `src/input/` (InputSource, JoystickLogic, TouchInput, KeyboardInput, ScriptInput),
`src/run/` (RunController, RunRecorder, DemoPilot), `tools/phat_lai.gd`, `tools/do_hieu_nang.gd`, `tests/test_core*.gd`,
`tests/phat_lai/m0b_c1.json`. **API công khai: `docs/API.md`** (hàm, sự kiện, định dạng bản ghi). `run_tests.gd` nạp mọi `tests/test_*.gd`
theo đúng quy ước E/D đang dùng (`test_*(t: Object) -> bool`, `t.check / t.eq / t.near`).
File của luồng khác mà A phải tạo bản tối thiểu để chạy được — **chủ luồng tiếp quản, giữ các khóa/chữ ký đang dùng** (liệt kê dưới).
Mọi bản ghi `tests/phat_lai/*.json` sẽ lệch (băm, hoặc cả diễn biến: World chờ thẻ ở bước khác) khi đổi luật/dữ liệu/AI/sơ đồ có chủ ý → chạy
`GODOT --headless --path . -s res://tools/phat_lai.gd -- --ghi-lai` rồi ghi lý do trong commit. (Đã sửa sau review chéo: `--ghi-lai` **sinh lại**
bản ghi bằng DemoPilot từ tham số lưu trong khóa `tao_boi` của file — tương đương
`--tao=res://tests/phat_lai/m0b_c1.json --seed=20261018 --giay=150 --bat-tu` — nên chạy được cả khi diễn biến đổi. Đổi luật thì A tăng
`RunState.RULES_VERSION`; luồng khác chỉ cần chạy `--ghi-lai`.)

### → Luồng B (quái)
1. `assets/data/quai.json`: A tạo bản chỉ có `tom_binh` (số từ 03 §2.1). Khóa lõi đang đọc: `hb, mau, cham, dan, toc, gia` (null = quái phụ), `ai`
   (chuỗi hoặc mảng), `bay`, `bay_dan` ([min, max] nếu hiện theo bầy), `tham_so_ai`. Thêm khóa riêng cho AI thì tùy B.
2. Viết `src/core/ai/ban_thang.gd` (`extends EnemyAI`, API.md §2): giữ khoảng 64–120 px, ngắm 0,5 s (`Telegraph.line(..., soft = true)`,
   `enemy.anim = "windup"`), bắn `world.spawn_enemy_bullet(pos, dir * world.enemy_bullet_speed(toc_dan), ban_kinh_dan, enemy.bullet_damage, 0)`,
   nghỉ 2,0 s; RNG chỉ `world.rng.ai`. Chưa có file thì Tôm Binh đứng yên (lớp nền). Có AI rồi → `--ghi-lai` bản ghi (mục trên).
3. Sự kiện cho E đã có hằng: `Events.ENEMY_DASH`, `Events.BOSS_ROAR` — AI phát bằng `world.push_event(Events.ENEMY_DASH, {"uid": e.uid, "kind": e.kind})`.
   `enemy_killed` đã có trường `boss` (đặt `enemy.boss = true` cho trùm). Trùm < 30% máu: view đọc `e.hp / e.hp_max` của quái `boss`.
4. M1: A thêm `Chain` + móc trùm ghép mảnh (`aim_point`, tập `da_trung` theo id trùm) — B báo A nếu cần thêm móc vào `EnemyAI`.

### → Luồng C (kỹ năng, cân bằng, bot)
1. A tạo bản khởi tạo (C tiếp quản, giữ khóa): `assets/data/nguoi_choi.json` (02 §4.1 + `long_khi`, `can_dieu_khien`, `hoi_sinh`, `doi_the`, `the_hoi_mau`),
   `assets/data/vu_khi.json` (`he_so_moi_cap` + `vu_khi: [...]`, mới có `lao_dong`; `dan.ban_kinh` = 3, `dan.hinh` = 0 là số A tự đặt — duyệt lại),
   `assets/data/ngan_sach.json` (B(r), chia đợt, Tinh Anh, độ khó, `tran_toc_dan`, `hien_quai`, `the_sau_khi_sach`...),
   `assets/data/ky_nang.json` (30 dòng: id/hanh/bac/chong_toi_da/mo_khoa theo 02 §7.2; `trong_so` = `trong_so_bot` = 10; `tham_so` để trống).
   Khóa đầy đủ: docs/07 §5 (đã cập nhật) + API.md.
2. `src/core/skill_effects.gd`: World tự nạp nếu có; các móc `on_pick, modify_stats, on_fire, on_hit, on_kill, on_damaged, on_room_clear, tick`
   (API.md §1). Thêm tia bằng cách thêm phần tử vào `volley`; đổi chỉ số qua `stats` trong `modify_stats`.
3. Bot: A giao `src/input/bot_input.gd` cho C (`extends InputSource`: `next_frame(world)`, `poll_decision(world)`); chạy headless bằng
   `DemoPilot.drive(world, bot, so_buoc, recorder)`; có hình bằng `RunController.override_source = bot`. Bot đọc `world.enemy_bullets` (pos/vel/radius),
   `world.telegraphs`, `world.grid.find_path(...)`. `tools/mo_phong.gd` dùng lại `DemoPilot.drive` / `RunRecorder`.
4. Rút thẻ M0b ở `Skills.draw_offer` chỉ theo `trong_so`. M1 (A làm, C cấp số): rút bậc Thường 62% / Quý 30% / Thần 8% — đề xuất khóa
   `ti_le_bac` trong `ky_nang.json` (object gốc) hoặc `ngan_sach.json`; C chọn chỗ rồi báo A.

### → Luồng F (giao diện, view, main)
1. Khung tối thiểu A tạo, F tiếp quản: `src/meta/save_io.gd` (giữ `save_run / load_run / has_run / clear_run` — RunController gọi;
   ghi `user://luot_choi.txt` bằng `var_to_str`, `.tmp` → đổi tên, `.bak`). Dữ liệu luật đọc qua `RulesData` (core) — `DataDB` có thể bọc nó.
2. `project.godot` trỏ `run/main_scene="res://scenes/main.tscn"` — F tạo. `run.tscn`: gốc gắn `src/run/run_controller.gd`; WorldView đọc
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
1. `assets/data/phong/c1_01.json` (Bãi Cát, 4 tảng đá 2 ô, 8 `s` + 4 `b`, P (8, 24)) và `assets/data/chuong.json` (chương 1, mới có `so_do_chien_dau: ["c1_01"]`)
   là bản tối thiểu A tạo — G tiếp quản. Khóa mới trong `chuong.json`: `so_dot` (20 số), `gai_st`, `gai_chu_ky` (docs/07 §5 đã cập nhật).
2. `test_phong.gd` dùng được `Grid.from_rows(luoi)` (lỗi kích thước/ký tự/số ô P ở `errors`), `Grid.find_path(a, b, flying)` cho flood-fill,
   `RulesData.get_default().room_ids()` / `.room(id)`. Thêm sơ đồ vào `so_do_chien_dau` làm lệch bản ghi phát lại → `--ghi-lai`.

### → Luồng E (âm thanh)
- Đã làm theo đề nghị 4: `enemy_killed.boss`, hằng `ENEMY_DASH`, `BOSS_ROAR`; `pickup_collected.kind` của vỏ sò sẽ là `"vo_so"` (M1).
  A không tạo `default_bus_layout.tres` (giữ cách `audio.gd` tự tạo bus).

### → Luồng M (kiếm tiền, xuất bản)
- `src/monetization/monetization.gd` (autoload `Monetization`) là khung rỗng do A tạo; `docs/BUILD.md` khung đầu do A viết — M tiếp quản cả hai.

### → Luồng Q (kiểm thử)
- `docs/TESTING.md` khung đầu do A viết (lệnh test, phát lại, hiệu năng, phiếu chấm 07 §9.7) — Q tiếp quản. Cần `tests/kich_ban/co_ban.txt`,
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

→ **Luồng Q** (`docs/TESTING.md`): (1) Hai dòng "ObjectDB instances were leaked" / "resources still in use" của `src/core/` đã hết; nếu còn
thấy thì đó là lỗi thật (báo luồng sở hữu file trong danh sách `--verbose`). Ghi chú của E về `--headless` + âm thanh vẫn giữ nếu còn tái hiện.
Sửa TESTING.md dòng 16 ("đã biết, bỏ qua") cho khớp; **luồng M** sửa tương tự `docs/BUILD.md` dòng 33.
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

Đã có: `src/core/ai/ban_thang.gd` (`ShooterAI`, kiểu `ban_thang` — Tôm Binh), `src/core/ai/ai_kit.gd` (`AIKit`, hàm dùng chung cho
9 kiểu AI: neo khung hình, tia tới tường, quạt hướng, đi né tường, `move_circle_fast`), `assets/data/quai.json` (Tôm Binh đủ tham số + khóa `_luoc_do`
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
- Neo bắn của Tôm Binh được chép vào `assets/data/quai.json` (`tham_so_ai.neo_ban/tam/khung` = [14,1] / [8,9] / [16,16]) vì lõi không đọc `assets/`;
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
Đã sửa trong `src/core/ai/`, `tests/test_ai_ban_thang.gd`, `tests/test_ai_kit.gd` (28 test AI / 325 kiểm tra; toàn bộ 119 test / 1759 kiểm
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

Đã có: `src/bot/bot_profiles.gd` (`BotProfiles`: 4 mức đúng bảng 07 §9.3 + trọng số chấm điểm), `src/bot/bot_brain.gd` (`BotBrain`: 16 hướng
+ đứng yên, dự đoán đạn/thân quái/vùng báo trước trong T, trễ phản xạ = đạn chỉ "thấy" khi tuổi ≥ trễ, nhiễu ±; thẻ theo `trong_so_bot` + thưởng cùng
hành, máu < 50% lấy thẻ Hồi; Hồi sinh theo `profile.revive`, mặc định `"no"`), `src/bot/bot_sim.gd` (`BotSim.run` chạy một lượt headless, trả
báo cáo + bản ghi), `src/input/bot_input.gd` (`BotInput`), `tools/mo_phong.gd`, `tests/test_bot.gd` (16 test), `tests/ho_so/trong.json`.
Bot **chỉ đọc** World, RNG riêng (seed = `RngStreams.derive_seed(seed lượt, 0xB07)`) → lượt bot ghi/phát lại cùng băm (`--kiem-phat-lai`).
Đo (máy này, đang tải 4–6): `mo_phong.gd -- --tong-phut=10` → **10 phút mô phỏng trong ≈ 4,9 s (×122)** — tiêu chí M0b (3) ĐẠT;
`hoan_hao` chậm nhất (×86). Cờ sai (`--vu-khi`/`--chuong`/`--do-kho`/`--hoi-sinh` lạ, `--phut ≤ 0`, `--tong-phut < 0`) → mã 2, không chạy. Dữ liệu: `nguoi_choi.json`, `vu_khi.json` đã đối chiếu 02/04 — khớp, giữ nguyên số (chỉ sửa `_ghi_chu`).

### → Luồng A (lõi)
1. `src/input/bot_input.gd` nằm trong thư mục của A nhưng C viết và giữ (A đã giao). Đề nghị thêm vào `API.md` §5: "**`BotInput`** (luồng C):
   `BotInput.new(mức, seed)` / `BotInput.for_world(world, mức)`; `brain: BotBrain` (`profile: BotProfiles`, `last_scores` 17 số = 16 hướng
   `Vector2.RIGHT.rotated(TAU*i/16)` rồi đứng yên, `last_choice`); nghĩ mỗi 3 bước. `BotSim.run(header, mức, số_bước, hồi_sinh = "no", ghi = false)`
   → báo cáo (khóa ở đầu `src/bot/bot_sim.gd`)."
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

### → Luồng Q (`docs/TESTING.md`)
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

Đã có: `scenes/main.tscn` (`src/main.gd`: điều hướng + cờ dòng lệnh), `scenes/run.tscn` (gốc RunController + `WorldView` + `HUD` + `Overlay`),
`src/view/` (`world_view.gd` phòng tile/cửa/viền sóng/bóng/người/quái/số nổi/hạt, `bullet_view.gd` MultiMesh, `telegraph_view.gd`, `juice.gd`,
`joystick_view.gd`, `perf_probe.gd`), `src/ui/` (`ui_kit.gd` phông/màu/theme 9-slice, `hud.gd`, `card_pick.gd`, `run_overlay.gd` tạm dừng/hồi sinh/kết quả),
`src/meta/profile.gd` (hồ sơ `ho_so.json` đủ khóa 04 §8), `localization/chuoi.csv` (vi + en), `tests/test_giao_dien.gd` (6 test: hồ sơ, cờ, khóa dịch,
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
3. `tools/do_hieu_nang.gd` (ghi chú "Phần khung hình có vẽ … chưa có ở đây"): nay là `main.gd --do-hieu-nang` (`src/view/perf_probe.gd`, dựng cảnh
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
1. Chớp trắng quái dùng shader viết trong `world_view.gd` (`FLASH_SHADER`, trộn 90% trắng). Có `assets/shaders/chop_trang.gdshader` (+ `tinh_anh`) thì báo F đổi.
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

### → Luồng Q (kiểm thử, `docs/TESTING.md`, `tests/kich_ban/`)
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

→ **Luồng Q** (`docs/TESTING.md`, `tests/kich_ban/`) — thay mục Q.3 cũ:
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
Q đã viết `tests/kich_ban/co_ban.txt`, `cham_dup.txt`, `chon_the_nut.txt`, `tam_dung_bo_luot.txt` + `tests/kich_ban/README.md`, cập nhật `docs/TESTING.md`.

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
nền đỏ son, mép trắng ngà (`tools/sinh_hinh/ui.py`, `assets/ui/khung_9.png`); đồng và xanh ngọc giữ nguyên. Không đổi kích thước, lề
9-slice hay thứ tự biến thể → không cần sửa code.

### → Luồng F (`src/view/world_view.gd`, `src/ui/hud.gd`)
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
   Nếu gặp lại: sửa dòng `importer=` trong `assets/phong/so.png.import` về `"texture"` rồi `--import`.

## Từ luồng A (Lõi) — trả lời lượt kiểm 1 của Q, 18/10/2026

Đã sửa trong luồng A:
- **Kẹt góc đá** (`src/core/grid.gd`): `Grid.move_circle` bỏ đẩy theo từng trục; mỗi phần bước (≤ 4 px) cộng cả bước rồi `_push_out`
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

Đã sửa mục D.1 của Q: `assets/phong/BeVietnamPro-Regular.ttf.import` và `BeVietnamPro-Bold.ttf.import` đổi `subpixel_positioning=0` → `2`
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

### → Luồng F (`src/view/world_view.gd`)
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

> **ĐÃ THAY** bởi mục "Từ luồng G (Phòng) — M1 Khắc gỗ, thiết kế màn mới, 19/10/2026" và mục "sau review chéo 19/10" bên dưới. Mọi tọa độ trong
> mục này (tảng đá `c1_phu` (2,4)…, bàn thờ Miếu cột 7–8 hàng 7–8, cột đèn (5,6)/(10,6), "4 vũng 3×3 `c1_07`", tên sơ đồ cũ) là của bản lưới cũ —
> đừng dùng. Còn hiệu lực: `quai_tu_phong` đã cài (số mới ở mục 19/10), `gioi_han` cả phòng đã cài.

Đã có: 8 sơ đồ chiến đấu `c1_01`–`c1_08` (Bãi Cát, Rạn San Hô, Thuyền Đắm, Lạch Nước, Hang Ngầm, Bãi Nhím Biển, Vũng Triều, Cột Đá — 03 §3.1;
`c1_09`–`c1_12` để M2), `chung_mieu` (phòng 5), `c1_phu` (Hồ Thuồng Luồng, phòng 10), `c0_huong_dan` (khung; luồng chạy phòng 0 là M2).
`assets/data/chuong.json`: `so_do_chien_dau` 8 id, `quai` đủ 5 quái chương 1, khóa mới **`quai_tu_phong`** (phòng đầu tiên mỗi loại được rút:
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
   `so_do_mieu` / `so_do_phu` qua `_special_rows`. Lưu ý: phòng `phu` chạy tạm (`placeholder`, chưa có `assets/data/trum/thuong_luong.json`) đang rút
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
Miếu, kỹ năng Quý/Thần + Thần khí, Trống Đồng, cận chết) + `nh_c1`, `nh_trum` (2 lớp); danh sách + số đo: `assets/am/README.md`.
**`src/audio.gd` (AmThanh) nay tự nghe mọi `RunController` vào cây cảnh** (`SceneTree.node_added` → `events_emitted`), bổ sung trường từ
`rc.world` (kind/boss/elite + `hp_ratio` của quái, `manh` từ `part` + `enemy.chain.role`, `soft`/`owner_kind` của báo trước, `bac` của kỹ năng,
`hp_max`), tự đổi nhạc theo `room_type` (`phu`/`trum` → `nh_trum`; `mieu`/`cho` chưa có `nh_lang` → nhạc chương −6 dB), lớp 2 khi trùm < 30%,
Ác Mộng theo `state.difficulty`, tim đập khi máu ≤ 25% (tắt khi > 32%), nhạc tắt dần khi chết / phát lại khi hồi sinh, nhạc nhường chỗ
khi tiếng lớn phát (trùm chết −8 dB 3 s, Hóa Rồng −5 dB...), ưu tiên kênh 0–3 (píu đạn không cướp kênh trúng đòn), trần 8 tiếng mới mỗi khung,
đổi cao độ không lặp lại lần trước, cao độ vỏ sò leo dần khi nhặt liên tiếp. Đòn trùm không có sự kiện riêng thì **tự suy**: báo trước (không
`soft`) hết giờ mà chủ còn sống = đòn vừa ra (`telegraph_ended`, luật cho Thuồng Luồng: `quat` → quẫy đuôi, `vong` → trồi, `vach` → phun).
Test: `tests/test_am_thanh.gd` (12 test) + `tests/cay_am_thanh.gd` (tiến trình con, có gắn RunController thật + DemoPilot).

### → Luồng F (`src/view/world_view.gd`, `src/ui/card_pick.gd`, `src/main.gd`)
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

### → Luồng A (`src/core/events.gd`, `docs/API.md`)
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

### → Luồng B (Thuồng Luồng `assets/data/trum/`, `src/core/boss/`; Cá Kiếm, Ốc Mượn Hồn)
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

Hình M1 đã có (danh sách + cỡ: `assets/README.md` mục "M1"; số liệu khung, neo, mảnh, chỉ số: `assets/khung_hinh.json`).
Sinh lại: `python3 tools/sinh_hinh/tat_ca.py` (tất định, đã chạy 2 lần cùng băm; `kiem_mau.py` ĐẠT; `tools/out/tong_hop.png` đã sinh lại — mục D.1 lượt 3 của Q).
Shader: `assets/shaders/tinh_anh.gdshader`, `assets/shaders/chop_trang.gdshader` (đã thử render GL Compatibility: viền vàng + hào quang, chớp trắng giữ alpha).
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
4. **Shader**: thay `FLASH_SHADER` bằng `preload("res://assets/shaders/chop_trang.gdshader")`. Tinh Anh: một ShaderMaterial `tinh_anh.gdshader`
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

Đã có (hợp đồng đầy đủ: **`docs/API.md`** §1–§14, cập nhật M1): Long Khí + Hóa Rồng đầy đủ (`src/core/long_khi.gd`: thân rồng 4 đốt,
chạm 150% ATK mỗi 0,25 s mỗi quái, sóng 300% bán kính 40, xóa đạn 16 px, tự lao về chỗ đông quái, tự Hóa Rồng theo cài đặt, vào phòng trùm ≥ 50),
`Chain` (`chain.gd`), trùm phụ / trùm trong `RoomRunner` (`Spawner.make_boss`, cửa đóng tới khi trùm chết, `boss_appeared`, pha theo `nguong_pha`
+ bất tử 1,5 s + `phase_changed`, quái phụ tan, hồi 20%, thẻ ≥ Quý, phòng 20 thắng lượt), Miếu (`chung_mieu`) + khung Thần khí (`relics.gd`),
vỏ sò rơi/nhặt/bay về (`pickups.gd`), trạng thái Chậm/Cháy/Độc/Trói/Choáng (`status.gd`), rút thẻ theo bậc Thường/Quý/Thần + Song Kỹ + đổi thẻ giữ luật,
Tinh Anh (hệ số + 5 sò + 4 Long Khí), đẩy lùi 3 px, nảy tường / xuyên có giảm cho đạn ta, `damage_enemy_other`, sự kiện mới (API.md §3).
`RunState.RULES_VERSION` = 2; đã `phat_lai.gd -- --ghi-lai`: `m0b_c1.json` băm `279ed94a…`, bản ghi mới `m1_c1.json` (420 s, qua Miếu 5 + 15, 9 lần Hóa Rồng)
băm `0d6606c6…`, 3 lần khớp. `run_tests.gd`: 180 test, 15.789 kiểm tra, **0 lỗi** (lúc A chạy). Test mới: `tests/test_core_m1.gd` (31 test).
`mo_phong.gd -- --lan=6 --seed=1 --kiem-phat-lai`: 6/6 chạy hết 20 phòng, phát lại khớp. `do_hieu_nang.gd`: TB 344 µs, p99 466 µs — ĐẠT.

### → Luồng B (quái, trùm)
1. **Trùm**: tạo `assets/data/trum/thuong_luong.json` (07 §5; thêm tùy chọn `ten_pha` [khóa dịch theo pha], `bat_tu_chuyen_pha`, `manh[].khoang`) và
   `src/core/boss/thuong_luong.gd` (`extends EnemyAI`, hoặc BossBase `extends EnemyAI`) — lõi nạp bằng `EnemyAI.create_boss(id, row)`, `params` = cả hàng.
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
1. **Miếu**: `BotBrain` (`src/bot/bot_brain.gd` ~dòng 539) gửi `"relic"` mà không xem `world.awaiting_options`. Nay World `strict` **từ chối** `"relic"` khi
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

### → Luồng F (`src/view/world_view.gd`)
1. **Tinh Anh**: `tinh_anh.gdshader` nay nới quad trong `vertex()` dựa vào `VERTEX_ID` + dấu của `VERTEX` → yêu cầu **gốc Sprite2D nằm trong khung**
   (đúng với cách WorldView đang đặt: `centered = false`, `offset = -tam`). Không dùng shader này với `region_enabled` hay AtlasTexture. Cách gắn
   khác giữ nguyên (mục D.F.4 ở trên: `khung_px`, `chop`, `pha`). Đã thử render GL Compatibility: thường + `flip_h`, hào quang đủ 4 phía, không lệch hình.
2. **Rồng**: nhắc lại mục D.F.2 — bỏ `_player.modulate = Color("#7CF2C8")` khi `DRAGON`. Rồng mới tách Thuồng Luồng bằng độ sáng (thân trắng ngà/bọt);
   nhân modulate xanh bạc hà làm thân sáng ngả màu ngọc, kéo hai con lại gần nhau.

### → Luồng B (`assets/data/quai.json`, Thuồng Luồng)
- Sửa mục D.B.2: sprite đạn 6 px nay **tự đạt** 02 §12 mục 6 (thu 50% vẫn ra hồng/xanh chanh trên cát và nước). `ban_kinh_dan = 3` dùng được;
  đổi lên 4 hay không là quyết định cân bằng của B, không còn là điều kiện đọc được.

### → Trưởng nhóm (tài liệu)
- Rồng Hóa Rồng vẫn theo cỡ 06 §3.1 (đầu 16, thân 12): ở cỡ thật đầu rồng ~13 × 12 px, nhỏ hơn bán kính chạm 14 px (02 §3) — quái trúng đòn khi
  chưa thấy chạm. D đã tăng tương phản; đổi cỡ (đầu 24, thân 16) cần sửa 06 §3.1 trước (như đề nghị cũ của D). Hoặc giảm bán kính chạm 02 §3 về ~10 px.
- 06 §1 "≤ 8 màu" đã đạt cho mọi vật thể M1 (bàn thờ 32 × 32 cũng ≤ 8), không cần nới lên 12. `test_hinh.gd::test_so_mau_moi_sprite` kiểm từng khung.

## Từ luồng B (Quái và trùm) — M1, 18/10/2026

Đã có: 5 quái chương 1 + Ốc Con (03 §2.1) trong `assets/data/quai.json` (`tom_binh, cua_da, sua_lua, ca_kiem, oc_muon_hon, oc_con`; neo khung chép từ
`khung_hinh.json`), 6 kiểu AI dùng lại ở `src/core/ai/` (`ban_thang` ShooterAI, `khien` ShellAI, `bay` FlyAI, `ban_toa` BurstAI, `huc` ChargeAI,
`tach` SplitAI, `lao` RushAI — `nem_vong`, `don_tho` là M3/M4), `AIKit` thêm tìm đường (`chase_dir/chase_step`: thấy thẳng → đi thẳng, bị
chặn → trường BFS 8 hướng tới ô người chơi; bộ đệm là hàm thuần của lưới, không vào băm), `walk_clear`, `walk_ray_length`, `tempo_ticks`
(Chậm), `fan_telegraph`, `in_ring/in_fan`. Trùm: `src/core/boss/boss_base.gd` (BossBase: chu kỳ đòn theo `chu_ky_pha`, nghỉ giữa đòn,
`ac_mong_them` — chu kỳ/đòn thêm/`gan_vao`/`bi_dong`, hủy đòn khi lõi đổi pha) + `thuong_luong.gd` + `assets/data/trum/thuong_luong.json`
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

Đã có (chỉ `src/view/`, `src/ui/`, `src/main.gd`, `localization/`, `assets/data/meo.json`, test F):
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
  (<đòn>)" + mẹo theo nguyên nhân (`assets/data/meo.json`, vi/en). Vỏ sò nhặt trong lượt cộng vào `ho_so.vo_so` (thưởng đường xa/thắng: M2).
- `main.gd`: bỏ hết chỗ TẠM (`ScriptInput.hold/release/idle_advance/waiting_steps`, `World.is_room_pending`, bản dịch qua project.godot), bỏ gọi âm
  thanh tay; cờ `--phong= --ky-nang= --than-khi= --chuong= --long-khi=` (go_loi), `--het-sau=N` (mặc định 10; 0 = chơi tới 20), `--canh=<tên>`
  (cảnh trưng bày `src/view/showcase.gd`: `tinh_anh, rong, trum, vo_so, can_chet, the, mieu, tam_dung, ket_qua`).
- Khóa dịch: mô tả 30 kỹ năng + thẻ Hồi 15%, tên/mô tả 5 Song Kỹ (`sk.<id>.*`) + 5 Thần khí (`tk.<id>.*`), tên 7 quái, tên đòn (`don.<id>`), chữ Miếu /
  Tạm dừng / Kết quả / gợi ý. Test: `tests/test_giao_dien_m1.gd` (10 test) + `test_giao_dien.gd` (16). `--loc=test_giao_dien`: 26 test, 0 lỗi.
  `--do-hieu-nang`: khung TB 1,9 ms, p99 5,5 ms, draw call ≤ 23 — vẫn ĐẠT.

### → Luồng A (lõi)
1. Đỏ hiện tại của suite không thuộc F: `test_core_replay` (m0b_c1/m1_c1 lệch sau thay đổi assets/data/AI mới nhất của B/C — cần `phat_lai.gd -- --ghi-lai`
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

Đã có: `src/core/skill_effects.gd` (`class_name SkillEffects`: 15 kỹ năng Kim/Thủy/Hỏa + 5 trung tính, 2 Thần khí `tk_trong_dong`,
`tk_vay_rong`, đặc tính cấp 3/5 vũ khí), `assets/data/ky_nang.json` (đủ `tham_so` 30 kỹ năng; **Mộc/Thổ `trong_so = 0` ở M1**), `assets/data/than_khi.json`
(2 Thần khí), `assets/data/vu_khi.json` (Lao Đồng đủ), `assets/data/ngan_sach.json` + `assets/data/nguoi_choi.json` (thêm khóa lõi API.md §14, số = mặc định),
bot M1 (`src/bot/`: gom quái, né báo trước + vạch húc, thân quái/đốt trùm, đường đi né gai, thẻ theo giá trị build + đổi thẻ, Miếu xem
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

### → Luồng Q (kiểm thử, `docs/TESTING.md`)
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

## Từ luồng D2 (Hình HD: nền phòng, vật tương tác, giao diện, biểu tượng) — M1 Khắc gỗ & Mực, 19/10/2026

Đã có (mã `tools/sinh_hinh/kgd_*.py`, dùng module chung `kg_khac` / `kg_hinh` / `kg_mau` / `kg_khung` của D, không sửa chúng; chi tiết + bảng file ở
`assets/README.md` mục "Tờ HD của luồng D2"):
- **Bộ nướng phòng** `kgd_phong.py` (+ `kgd_canh.py` raster khắc gỗ, `kgd_dao_cu.py` đạo cụ vector): đọc mọi `assets/data/phong/*.json` → `assets/nen_phong/<id>/`
  `nen.png` (PNG bảng 256 màu, 1216 × 2496 = phòng + lề 24/64/144 px logic, ×4; tên tờ đọc từ khoá `nen` của phong.json) + `dao_cu.png` (mảnh xếp theo y) + `truoc.png` (lá dừa, không che vùng chơi) + `trieu*.png`
  (ô `t`) + `phong.json`. Đủ 24 loại `diem_nhan` G đang dùng (bảng README). Băm sơ đồ + mã → chạy lại bỏ qua phòng không đổi (`--ep` để ép).
- **Vật tương tác / cửa / lửa** `kgd_vat_the.py` → `vat_the/vo_sanh.png`, `vo_dau.png`, `so_tai_tuong.png`, `luoi.png` (16 mặt nạ × 2), `cua_trong.png`
  (cửa trống đồng 14 cánh 4 khung), `lua.png`, `bong_ngu_tinh.png`.
- **Biểu tượng** `kgd_bieu_tuong.py` (luật bang_bieu_tuong): `ui/bieu_tuong_ky_nang.png` ô 128 — 15 Kim/Thủy/Hỏa + 5 `tr_*` + `tk_trong_dong`, `tk_vay_rong`;
  `ui/bieu_tuong_hanh.png` (6), `ui/bieu_tuong_hoi_mau.png`.
- **Giao diện** `kgd_giao_dien.py` (mockup_the / mockup_tran): `ui/the_ky_nang.png` (Thường / Quý / Thần + khung nhũ lấp lánh), `hud_dai.png`, `thanh.png`,
  `hud.png`, `tien.png`, `nut_nho.png`, `nut.png`, `bang_tieu_de.png`, `khung_9.png`, `num_can.png`, **`banh_xe_ngu_hanh.png`**, **`dau_trien.png`**, `tia_nen.png`
  — ghi đè đúng tên tờ pixel cũ (khung_hinh.json: `ti_le` 0,25, `khung`/`khung_px` = px texture, vùng `_px`). Không có chữ trong ảnh.
- **Phông số vector có viền** `kgd_so.py`: `phong/so_vien.ttf` (MSDF) + `so_vien_{thuong,chi_mang,vang,hud}.tres` (LabelSettings viền mực).
- `tat_ca.py` › `NHOM_D2` đã đổi: bỏ `ui.py` (pixel) — thêm `kgd_vat_the`, `kgd_bieu_tuong`, `kgd_giao_dien`, `kgd_so`, `kgd_phong`; giữ `tiles`, `vat_the`
  (mieu/den_da pixel), `tranh`, `bang_mau`, `sinh_phong_so.py` làm dự phòng.
- Dựng thử với sprite thật của D + so mockup: `python3 tools/sinh_hinh/kgd_xem.py c1_01` → `tools/out/kgd_so_sanh_tran.png`, `kgd_so_sanh_the.png`
  (hàng trên 33%, hàng dưới cắt 100%) — bằng mockup ở cả hai cỡ (D2 tự chấm; cần chủ dự án / Q xác nhận).
- Test: `tests/test_hinh_phong.gd` (mới; nay 9 hàm test) + `tests/test_hinh.gd::test_bieu_tuong_ky_nang`, `test_the_ky_nang` viết lại cho HD. `kiem_mau.py`: ĐẠT.

### → Luồng F (`src/view/world_view.gd`, `src/ui/*`) — việc nối, D2 không sửa file của F
1. **Nền phòng**: khi `room_started` đọc `res://assets/nen_phong/<map_id>/phong.json`; có thì **bỏ** `_draw_tiles` / `_draw_border` / `_draw_shrine_props`
   / `_draw_flood` (ô `#`, `~`, `,`, `^`, cột đèn Miếu, bàn thờ, cột chim Lạc đều đã nướng), vẽ tờ `meta["nen"]` (= `nen.png`): Sprite2D `centered = false`,
   `position = room_offset + Vector2(goc)` (= −24, −64), `scale = ti_le` (0,25). Không có thư mục (sơ đồ mới chưa nướng / phòng `_du_phong_*`) → giữ đường cũ.
   Màn rộng hơn 304 px logic (máy tính bảng) → lấp phần còn lại màu giấy `#EEE3C8` hoặc mực.
2. **Mảnh xếp theo y** (`manh[]`): đặt trong cùng Node2D `y_sort_enabled` với người chơi / quái / vật động. Mỗi mảnh: Sprite2D `region_rect = vung`,
   `centered = false`, `scale = 0,25`, `position = room_offset + Vector2(vi_tri.x, y_sap)`, `offset = Vector2(0, (vi_tri.y − y_sap) × 4)` (offset tính
   bằng px texture trước scale) → sắp theo `y_sap`, vẽ đúng chỗ. Nhân vật / quái sắp theo y chân. Mảnh trùng pixel với nền nên không vẽ thì vẫn đúng hình,
   chỉ mất che khuất.
3. `truoc.png` vẽ trên lớp nhân vật nhưng **dưới đạn / báo trước / số / HUD** (đã cắt khỏi vùng chơi, test `test_lop_truoc_khong_che_vung_choi`).
4. **Bãi triều**: `trieu.png` cùng gốc với nền, `modulate.a` = 0 khi `props.tide_state` khô, tăng lên 1 khi ngập (0,3 s), rút dần khi về khô;
   `trieu_bot.png` nhấp ~4 Hz trong pha WARN (1,0 s) = "bọt trắng chạy dọc vạch triều" (THIET_KE_MAN §3.4). Lớp sàn (dưới nhân vật).
5. **Vật động** (`vat_the/*.png`, `chan_px` = giữa đáy ô, y_sap = đáy ô): vò `o` khung theo `props.hp` 3/2/1, `prop_broken` → khung `vo` vẽ dưới đất tới hết phòng;
   vò dầu `x`: `hp2`/`hp1`, `props.fuse > 0` → `chay` 8 fps (vòng đỏ là Telegraph của lõi), `prop_exploded` → khung `no` + fx nổ của D; sò `z` theo
   `clam_state` / `clam_used`; lưới `n`: ô 64 × 64 theo mặt nạ láng giềng `n` (`chon` trong khung_hinh.json), xé → hàng rách (hoặc bỏ); cọc `|` đã nướng.
   **Cửa**: `vat_the/cua_trong.png` thay `tiles/cua_dong.png` (chan_px tại giữa đáy 3 ô `D`, cột bất kỳ; 0 đóng → 1, 2 sáng → 3 mở khi sạch phòng).
6. **Lửa động**: mỗi `lua[]` của phong.json → AnimatedSprite `vat_the/lua.png` tại (x, y) × `co` (quầng đã nướng). **Điểm nhấn động** `dong[]`:
   `bong_ngu_tinh` (sprite `vat_the/bong_ngu_tinh.png` lướt dọc `vung` mỗi ~20 s, ≤ 8 px/s, cắt theo ô `~`, tắt khi Giảm chuyển động), `nhang` /
   `khoi_huong` (gốc hạt khói Miếu), `lap_lanh_ngoc` (lấp lánh ngọc trai c1_02, dùng fx nhặt của D).
7. **UI**: mọi `ui/*.png` nay là HD ×4 (`ti_le` 0,25) — `UiKit.cell` đọc `khung_px` và vẽ ở cỡ × 0,25 (TextureRect `expand_mode` + `stretch`), NinePatch lề
   theo `le_9_slice(_px)` ÷ 4 khi scale theo node. Thẻ: hàng `TIER_ROW` + **hàng 3** (`than_lap_lanh`) luân phiên với hàng 2 ở 2–3 Hz; thẻ cao 78 px logic
   (6 px trên là nhãn bậc mộc — `o_nhan_px[bac]`, F viết chữ THƯỜNG/QUÝ/THẦN màu `mau_chu.nhan`); biểu tượng kỹ năng vẽ vào `o_bieu_tuong_px` (ô 128 → 272 px
   = 68 px logic); tên / mô tả / chân theo `vung_*_px` và `co_chu_goi_y_px`, `mau_chu`. `ui/bieu_tuong_hoi_mau.png` thay `fx/the_hoi_mau.png`. HUD: `hud_dai.png`
   (đáy răng cưa ở safe_top + 44 px logic), `thanh.png` (`vung.khung` 9-slice + `ruot_*`), `hud.png` (tim, long_khi, rong_nho, chuong_1), `nut_nho.png` 24 px
   logic. Bánh xe Ngũ hành cho Tạm dừng (khung 0 + lớp sáng hành đang có kỹ năng); dấu triện đóng lên thẻ vừa chọn (scale 1,4 → 1 / 0,12 s); `tia_nen` sau thẻ Thần.
8. **Số**: `UiKit.FONT_NUMBER` → `res://assets/phong/so_vien.ttf` (MSDF) với `LabelSettings` sẵn (`so_vien_thuong` sát thương, `so_vien_chi_mang`
   đặt trên mộc son như mockup, `so_vien_vang` "Cháy"/"Né!", `so_vien_hud`). Bỏ `modulate` tô màu phông pixel; cỡ là px logic.
9. Ảnh mẫu bố cục HUD/thẻ khớp mockup: `tools/out/kgd_tran_c1_01.png`, `kgd_the.png` (vị trí, cỡ chữ trong `kgd_xem.py::hud()`, `man_the()`).

### → Luồng A
- Đề nghị như D: `project.godot` `importer_defaults/texture` › `mipmaps/generate=true` (D2 đang tự bật trong `.import` của `nen_phong/` bằng `kgd_phong.bat_mipmap()`,
  `ui/`, `vat_the/` bằng `kg_import.py`). VRAM mỗi phòng (Lossless + mipmap, gồm nền RGB8 ≈ 12,1 MB + dao_cu/truoc/trieu) ghi ở `phong.json › vram_mb`: 15,5–20,9 MB — khi đóng gói mobile nên nhập `nen_phong/*/nen.png` dạng
  VRAM nén (ETC2/ASTC, `compress/mode=2`) và chỉ giữ phòng hiện tại + kế tiếp (HUONG §11). D2 chưa đổi chế độ nén (cần đo trên máy — luồng M/A quyết).

### → Luồng G
- Thêm / sửa sơ đồ → `python3 tools/sinh_hinh/kgd_phong.py` (chỉ nướng sơ đồ đổi, ~20–60 s/phòng). `diem_nhan` loại lạ vẽ thành ghềnh đá; muốn hình riêng → ghi đây.
- Điểm nhấn khối (`mo_neo`, `ghenh_ha_bam`, `cot_da_lon`...) cần đè lên ô `#` (vẽ khối đúng ô va chạm); điểm nhấn trên sàn chỉ là trang trí mờ.

### → Luồng D
- D2 không sửa `kg_*`. `fx/the_hoi_mau.png` (pixel, thư mục fx của D) không còn dùng — thay bằng `ui/bieu_tuong_hoi_mau.png`; D xoá hay giữ tùy D.

### → Luồng Q
- Soát: `tools/out/kgd_so_sanh_tran.png`, `kgd_so_sanh_the.png`; từng phòng `assets/nen_phong/<id>/nen.png`. Test: `-- --loc=test_hinh_phong`, `--loc=test_hinh`.

### → Trưởng nhóm (tài liệu)
- 06 §3.5/§3.6/§3.9 (danh sách asset) nay theo bảng README mục D2: nền phòng nướng thay tile + viền; `vat_the/` thêm 7 tờ vật tương tác; `ui/` thêm
  `hud_dai`, `thanh`, `nut`, `banh_xe_ngu_hanh`, `dau_trien`, `tia_nen`, `bieu_tuong_hoi_mau`; phông số `phong/so_vien.*` thay `phong/so.*`.
- 07 §4 (hiển thị): thứ tự lớp đề xuất — nền (+ triều) → vật sàn (lưới, mảnh vỡ) → [y-sort: nhân vật, quái, vật động, mảnh đạo cụ] → lớp trước → báo trước
  / đạn / số → HUD.

## Từ luồng D (Hình HD — nhân vật, quái, trùm, đạn, hiệu ứng) — M1 Khắc gỗ & Mực, 19/10/2026 (phần dùng chung, ghi trước)

### → Luồng D2 — module dùng chung đã có (`tools/sinh_hinh/kg_*.py`), D giữ; cần sửa thì ghi đây
- `kg_mau.py`: bảng HUONG §4 đúng hex mã mẫu + **nhũ vàng** `NHU #C8A251` / `NHU_SANG #F4E2A4` (06 §0.2). `BANG` (id, hex, vai) là nguồn của
  `tools/kiem_mau.py`; D2 thêm màu nền mới → báo D thêm vào `BANG` (và `NEN_SAN_DAU` nếu đạn bay trên đó).
- `kg_khac.py`: `Tranh(w, h, ss, seed, giay=GIAY | None)` — `giay=None` là lớp trong suốt có alpha (Porter-Duff đúng cho nhan/phu/cong), `rgba()`;
  thêm `xoa()` (đục alpha), `tron()`, `K = 4`. Nhiễu `nhieu_muot` dùng `mode="wrap"` (lát lặp được — tiện cho texture giấy 512²).
- `kg_hinh.py`: `Hinh` như mẫu + lệnh `nhu(pts)` (bản nhũ, hạt lấp lánh) và **`gach` tính trên toạ độ MÀN** (hình xoay vẫn bóng dưới-phải);
  `khoang/day` theo px logic (× T.k). `bong_dat`, `mat_son`, `huong`.
- `kg_khung.py`: `khung(w, h, ve, seed)`, `to`, `ghep_doc`, `cham_mep`, `bao`, `huong16`, `nen(w, h, "giay|cat|cham|muc")`, `dat_len`, `thu_nho`.
- Quy ước `khung_hinh.json` tờ HD (D dùng; D2 nên theo cho thống nhất): `ti_le: 0.25`, `khung` = cỡ MỘT khung bằng px texture (+ `khung_px`),
  neo hậu tố `_px`. Ngoại lệ `quai/*`: khóa không hậu tố giữ toạ độ logic cũ (hợp đồng lõi/B).
- `tests/test_hinh.gd`: D chuyển test nhân vật/quái/trùm/đạn/shader sang `tests/test_hinh_kg.gd` (mới, của D) và chỉ sửa `test_khung_hinh_nap_duoc`
  (đọc `khung_px` nếu có) — phần tile/UI còn lại trong `test_hinh.gd` để D2 tiếp quản. `tat_ca.py`: D chia `NHOM_D` / `NHOM_D2`; D2 chỉ sửa `NHOM_D2`.
- `tools/kiem_mau.py` (D) đổi luật viền cho HD (HUONG §6.1): mỗi màu nền sàn đấu phải tách khỏi đạn bằng vành mực HOẶC quầng điệp
  (max(ΔE(MUC, nền), ΔE(DAN_VIEN, nền)) ≥ 20; nền = `kg_mau.NEN_SAN_DAU` + pixel thật của `tiles/` và `nen_phong/`). Lõi đạn vẫn so với
  mọi pixel asset sàn đấu (quét mọi thư mục trừ `ui*`, `tranh`, `store`, `thu_tich`, `am`, `phong`, `fx`) — `vat_the_hd/`, `nen_phong/` bị quét.

## Từ luồng A (Lõi) — M1 Khắc gỗ HD + thiết kế màn mới, 19/10/2026

Đã có (hợp đồng: **`docs/API.md`** §1–§2, §3, §14, **§15 NavField**, **§16 Props**; lược đồ phòng: **docs/07 §5–§6**, hiển thị: **07 §4**):
- **Hiển thị HD** (06 §0.3): `project.godot` `scale_mode="fractional"`, `default_texture_filter=3` (Linear + mipmap), tắt `snap_2d_transforms/vertices_to_pixel`.
  Mô phỏng giữ 270 × 480 logic, phòng 16 × 26 ô. Test `test_core_vat_the.gd::test_hien_thi_hd`. (~~Không có test cũ nào giả định pixel~~ — **sai**, review chéo 19/10: `test_hinh.gd` còn kiểm pixel 06 §1 — số màu, cỡ mảnh, lõi đạn px; D đã chuyển phần mình sang `test_hinh_kg.gd`, phần còn lại xem mục "A — sửa review chéo" bên dưới.)
- **Trường dòng `NavField`** (`src/core/nav_field.gd`, `world.nav`): Dial 4 hướng có trọng số (sàn 1, nước nông / lưới / triều dâng 2, gai 6),
  đệm theo `grid.version` (tăng khi vò vỡ, lưới rách, cửa mở, triều đổi → dựng lại ngay). **Đo kẹt** (`tools/do_quai_ket.gd`, mới): 16 sơ đồ (8 assets/data/phong +
  8 mẫu thiết kế màn) × hb 6/8 × mọi điểm `s` × chỗ đứng cách 3 ô = 9.514 cặp: **NavField 0%**, AIKit.chase_dir (B) 0%, lái thẳng cũ 16,4% (c1_03 37%, c1_m3 33%).
- **Vật tương tác** (`src/core/props.gd`, `world.props`; số `assets/data/vat_the.json` mới, mặc định = THIET_KE_MAN §3.4): ký tự `o x | n t z` vào `Grid`
  (enum thêm cuối: `CRATE, OIL_JAR, STAKE, NET, TIDE, CLAM`), ma trận chặn §3.3, vò 3 đòn (đạn mọi phe), vò dầu 2 đòn → cháy 0,6 s (vòng đỏ r 28) → nổ
  14 / 60 + lan 28 px, cọc đáy, lưới chậm 40% + Hóa Rồng xé, nước nông chậm 25% / +20% tốc đánh, bãi triều 8 / 1 / 5 s lệch pha theo luồng `map`, sò tai tượng,
  gai làm mất máu quái đi bộ. **Tự ngắm có vật thể** `World.select_aim` (vò dầu ưu tiên khi ≥ 2 quái trong 28 px…). Sự kiện mới: `prop_hit, prop_broken,
  prop_ignited, prop_exploded, tide_changed, clam_changed, clam_pearl`; `attack_windup.cell`.
- **Lược đồ sơ đồ mới** (phối hợp G, 07 §6): cửa `D` 3 ô ở **bất kỳ cột nào** hàng 0, viền `#` hoặc `~`; khóa `cap, yeu_to, trieu` (lõi đọc `trieu`),
  lớp trang trí chỉ để vẽ `san, toi, diem_nhan, trang_tri` (lõi bỏ qua); `chuong.yeu_to_tu_phong` (tùy chọn, lọc sơ đồ theo ký tự đã mở — `RoomRunner.pick_map`).
  8 sơ đồ mẫu `mau_phong_c1.json` dựng được và chạy World thật tất định (test).
- Sửa review/giao việc cũ: **`gioi_han` tính cả phòng** (`Spawner.plan_wave(..., prior)`, `RoomRunner.wave_counts`) → `test_phong::test_gioi_han_tinh_ca_phong`
  hết đỏ; `Enemy.contact_attack` (id đòn chạm thân); `Damage.Hit.flags` (cờ viên đạn); `Telegraph.fan/band`; `phat_lai --ghi-lai` truyền `tao_boi.dung_phong`.
- `RunState.RULES_VERSION` = **3**. Đã `tools/phat_lai.gd -- --ghi-lai`: `m0b_c1.json` `012e58b8…`, `m1_c1.json` `50f3f0b4…`, 3 lần khớp (lúc A chạy; assets/data/bot
  của C đang đổi song song — đổi tiếp thì chạy `--ghi-lai` lần nữa, không cần tăng số).
- Test mới: `tests/test_core_nav.gd` (5), `tests/test_core_vat_the.gd` (16). Có `class_name` mới (`NavField`, `Props`) → `--import` một lần trước `run_tests.gd`.

### → Luồng B (AI quái)
1. **Đổi sang trường dòng của lõi**: trong `AIKit.chase_dir` (hoặc nơi gọi) dùng `world.nav.dir_toward(world.grid, enemy.pos, target, enemy.flying, enemy.radius)` cho
   quái **đi bộ** (Tôm Binh, Cua Đá, Ốc Mượn Hồn đuổi) — có chi phí gai 6 / nước nông, lưới, triều 2 nên quái **tránh gai** (gai nay làm quái đi bộ mất 8 mỗi 0,5 s:
   BFS cũ của B đi thẳng qua gai → quái tự mất máu). Quái lao/húc (Cá Kiếm, Ốc Con) giữ đường thẳng (THIET_KE_MAN §7.3: để người chơi dụ vào cọc/gai).
   Quái bắn khi không có đường bắn: `world.nav.field_multi(grid, <ô có đường bắn tới người chơi ở 64–120 px>, false)` rồi `NavField.next_cell(...)` (API §15).
   Đổi xong: `--ghi-lai`, đo lại `tools/do_quai_ket.gd` (cột `aikit` = cách cũ của B).
2. **Cá Kiếm** (review B "huc"): lúc HUC đặt `enemy.contact_attack = "huc"`, hết húc trả `"cham"` → "Bị hạ bởi: Cá Kiếm (húc)". Tự choáng khi đâm tường/cọc: gọi
   `Status.apply_stun(world, enemy, 0.8)` (quái thường: không nội nghỉ, có phát `status_applied`) thay cho gán `stun_steps = 48` (mục B→A.3 cũ).
3. `Telegraph.fan(pos, dir, nửa_góc, bán_kính, giây, owner, dmg)` / `Telegraph.band(...)` đã có trong lõi (cùng trường như `AIKit.fan_telegraph`) — đổi hay giữ tùy B.
4. Ô mới: `|` cọc chặn đi bộ (quái bay qua), `circle_blocked` = true nên vạch húc + choáng đâm cọc tự đúng; `o x z` chặn cả quái bay và đạn (đạn quái bắn
   trúng vò cũng mòn vò). `enemy.speed_mult()` đã nhân `terrain_mult` (lưới 0,6; nước nông chương 1 = 1) — AI dùng `speed_mult()` là tự chậm.
   `AIKit.move_circle_fast`: ô `n`/`t` đi được nhưng rơi về `move_circle` (đúng, chỉ chậm hơn) — thêm `Grid.NET, Grid.TIDE` vào điều kiện nhanh nếu muốn.
5. Đạn trùm/quái nổ vò dầu: `prop_exploded` gây 60 cho mọi quái thường trong 28 px (trùm miễn).

### → Luồng C (kỹ năng, bot, cân bằng)
1. `Damage.Hit.flags` đã có (mục C→A.2 cũ): `on_hit(w, hit, e)` đọc `hit.flags & SkillEffects.F_SAT_NUNG` thay vì `bullet_flags_at`. `bullet_manager.gd` ghi
   "bit 5–7 dành cho luồng C". `phat_lai.gd --ghi-lai` truyền `tao_boi.dung_phong` làm `stop_room` của `BotSim.run` (mục C→A.3 cũ).
2. Bot với vật thể (THIET_KE_MAN §7.4): vòng đỏ vò dầu là `Telegraph` `vong` thật (`owner_uid = 0`, `damage = 14`, không soft) — né như báo trước; bãi triều không
   gây hại (`tide_changed`); phạt sát tường nên tính cả `~` và `|` (cọc không chặn đạn). Tự ngắm có thể bắn vò khi không quái nào có đường bắn (giống người chơi).
3. `assets/data/vat_the.json` (A tạo, số = tài liệu) — số cân bằng (vò dầu 14/60, triều, sò +8 Long Khí, gai 8 với quái) do G/C chỉnh; đổi số là `--ghi-lai`.
4. Gai nay gây 8/0,5 s cho quái đi bộ (c1_06 có 10 gai) — đo lại cân bằng sau khi B đổi AI sang NavField (quái sẽ tránh gai).

### → Luồng F (view, main)
1. **HD**: `main.gd::_apply_pixel_scale` đang tính hệ số **nguyên** `s = floor(min(w/270, h/480))` — với 06 §0.3 đổi sang phóng lẻ: `content_scale_size` = vùng logic
   270 × (h·270/w) (aspect expand, `CONTENT_SCALE_STRETCH_FRACTIONAL`), không làm tròn. Bỏ mọi `texture_filter = NEAREST` gán tay trong view (mặc định dự án nay
   Linear Mipmap); texture HD ×4 vẽ với `scale = 0.25`, vị trí float (đã tắt snap). Phông số pixel → MSDF (D2 `phong/so_vien.*`).
2. Vẽ ô mới theo `grid.tile(c)` / `Grid.TILE_NAMES` + trạng thái `world.props` (API §16): vò còn `props.hp`, vò dầu đang cháy `props.fuse > 0`, triều
   `props.tide_state` (WARN = bọt trắng chạy dọc vạch triều 1,0 s; WET = nước nông), sò `props.clam_state` / `clam_used`. Ô vỡ đã thành `FLOOR` — vẽ mảnh vỡ theo
   `prop_broken`. Lớp trang trí sơ đồ: `san`, `toi` (chỉ nhân vào nền, ≥ 0,5), `diem_nhan[]`, `trang_tri` (cầu) — lõi không đọc.
3. `attack_windup.target` = 0 khi ngắm vật thể (`cell` = ô) — đừng `find_enemy(0)`. Telegraph vòng đỏ vò dầu có `owner_uid = 0` (không có quái chủ; không vẽ "!").
4. Cảm giác đánh gợi ý: `prop_exploded` (khựng 40 ms, rung 2 px, lửa in đỏ son/nhũ — không bloom), `prop_hit` (vò rung), `clam_pearl` (+Long Khí bay về thanh).

### → Luồng D / D2 (hình HD)
- Mặc định lọc dự án là **Linear Mipmap**: ảnh HD cần `mipmaps/generate=true` trong `.import` (không có mipmap thì Godot lọc Linear thường — ảnh 33% răng cưa).
- Vật thể cần hình (luật "có viền = có luật", THIET_KE_MAN §3.4): vò sành `o` (3 trạng thái nứt theo `props.hp`), vò dầu `x` (+ cháy âm ỉ), cọc đáy `|` (thấp, thưa —
  khác hẳn vật chặn đạn), lưới `n` (+ rách), bãi triều `t` (khô / bọt / ngập), sò `z` (khép / hé / mở + ngọc). Cửa có thể ở bất kỳ cột nào hàng 0; viền có thể là `~`.

### → Luồng G (phòng)
1. `Grid.from_rows` nhận đủ ký hiệu `mau_phong_c1.json`; 8 sơ đồ mẫu chạy World tất định (test). Đưa m1–m8 vào `assets/data/phong/` + `so_do_chien_dau` khi duyệt →
   `--ghi-lai` (bản ghi đi qua phòng mới). Nhịp triều riêng sơ đồ: khóa `trieu {chu_ky, kho, bao_truoc}`. `yeu_to_tu_phong` (§3.7) lõi đã lọc nếu `chuong.json` có.
2. `test_phong.gd` (của G): nới luật viền (`#`/`~`/`D`), cửa lệch, port luật bắt buộc của `kiem_phong.py` (THIET_KE_MAN §6). Tham khảo `tests/test_core_nav.gd`
   (`combat_rooms`, `measure`) nếu muốn kiểm "không kẹt" trong test của G. (Lúc A chạy, `test_phong.gd` đang không biên dịch — dòng 710 "type inferred from Variant":
   G đang sửa.)
3. `c1_m1` thay `c1_01` thì sửa kịch bản `co_ban`, `goc_da` (Q) và `test_core.gd` dựa vị trí đá c1_01 — báo A nếu cần (A giữ test_core).

### → Luồng E (âm thanh)
- Sự kiện mới cho âm: `prop_hit` (gõ sành), `prop_broken` (`kind` vo / vo_dau / luoi), `prop_ignited` (dầu xèo 0,6 s), `prop_exploded` (nổ — `hit_player`, `hits`),
  `tide_changed` (`bao_truoc`: sóng xô bọt; `dang`/`kho`), `clam_changed` (`he`/`mo`), `clam_pearl`. `enemy_hit.source = "vo_dau"` / `"gai"` cho quái.

### → Luồng Q (kiểm thử)
- `GODOT --headless --path . -s res://tools/do_quai_ket.gd` (đo kẹt theo sơ đồ, ~2,5 phút; `-- --cach=2 --hb=6,8`; mã thoát 1 nếu NavField có cặp kẹt) — ghi vào TESTING.md.
- Lọc test: `-- --loc=test_core_nav`, `-- --loc=test_core_vat_the`.

### → Trưởng thiết kế (chỗ THIET_KE_MAN chưa nói, A đang hiểu — đề nghị ghi vào 02/03 khi chốt)
1. Bãi triều: lệch pha rút trong **pha khô** (phòng luôn bắt đầu khô); mọi ô `t` của phòng chung một nhịp; sạch phòng thì rút hẳn.
2. Tự ngắm vật thể chỉ khi **phòng còn quái** (hết quái không tự bắn vò); bước 3 bỏ vò dầu khi người chơi trong 40 px (khỏi tự nổ mình).
3. Vò: "rơi 3 Long Khí" = cộng thẳng vào thanh (không phải vật phẩm nhặt); vỏ sò rơi là đống vỏ sò thường. Đạn địch cũng mòn vò.
4. Vò dầu nổ: trùm miễn; không làm mòn vò sành; lan theo khoảng cách tâm ô ≤ 28 px. Hóa Rồng (bất tử) không mất máu vì nổ.
5. Sò tai tượng: mọi sò chung một nhịp, bắt đầu khép; chỉ đạn người chơi làm nhả ngọc.
6. Gai với quái: 8 mỗi `chuong.gai_chu_ky` (0,5 s), trúng ngay khi bước lên; quái bay / trùm / chuỗi không dính.

## Từ luồng C (Kỹ năng, cân bằng, bot) — M1 lần 2, 19/10/2026

Báo cáo: `bao-cao/2026-10-19-m1-can-bang.md`. M1 (3) **57,1%** (350 lượt; trên 8 phòng mẫu 58,6%), (4) **20/20** Thường + 20/20 Ác Mộng, 0 lần trúng.
- `assets/data/ky_nang.json` **về đúng số 02 §7.2**: Đa Tia ×0,85, Liên Xạ 75%, Chim Lạc Lửa 120%, Thủy Độn 8% / 15% (bỏ 4 số chỉnh thử 18/10, chưa ai chốt).
  Độ khó kéo bằng bot: `trung_binh` `lapse_rate` 0,9 → 1,1.
- Bot dùng vật tương tác (đọc `world.props`, `select_aim`): đứng chỗ bắn được vò dầu "chín" ngoài 48 px, dụ quái đi bộ vòng qua vò, không đứng yên khi tự ngắm
  sắp phí vò dầu chưa chín, tránh tầm nổ vò dầu còn nguyên, dự đoán chậm trên lưới / nước nông, phạt dừng trên lưới. `de` không dùng vò.
- `mo_phong.gd`: bảng theo sơ đồ, % quái kẹt, số liệu vò dầu, cờ `--so-do-thu=<file.json>` (chạy bot trên sơ đồ chưa nhập assets/data/phong).
- Đã `tools/phat_lai.gd -- --ghi-lai`: `m0b_c1.json` `12706b01…`, `m1_c1.json` `66e780a4…` (3 lần khớp). `run_tests.gd`: chỉ còn lỗi `test_hinh.gd` (D).

### → Luồng A
1. Đã dùng `Damage.Hit.flags` cho Sắt Nung (giữ đường lui `bullet_flags_at` khi `flags = 0`). `BotBrain` gọi `world.select_aim` và đọc `world.props` qua
   `get`/`call` (không gõ kiểu) — đổi tên hàm / trường thì báo C. Số C đọc: `props.oil_radius`, `props.player_speed_mult`, `rules.prop("tu_ngam/vo_dau_cach_nguoi_choi")`.
2. Ai đổi assets/data/AI/sơ đồ sau 19/10 tối thì chạy `--ghi-lai` lần nữa (data của C không đổi tiếp).

### → Luồng B
- Đổi AI sang `NavField` xong thì chạy lại lệnh M1 (3) ở báo cáo §2. Hiện quái kẹt đo bằng bot là 0,08% (`AIKit.chase_dir` của B).

### → Luồng F
1. Mô tả thẻ trong `chuoi.csv` nay **khớp lại** data (số 02). Muốn đổi sang `{khoa}` (05 §9) thì đây là khóa `tham_so` của các kỹ năng ra thẻ ở M1 (mảng = theo lần chồng):
   `kim_da_tia {them_tia, he_so_st, khoang_cach}` · `kim_ban_cheo {goc[], he_so_st}` · `kim_ban_nguoc {he_so_st}` · `kim_xuyen_giap {xuyen, he_so_moi_lan, toi_thieu}` ·
   `kim_lien_xa {tre, he_so_st}` · `thuy_song_cham {cham[], giay}` · `thuy_ne_don {ti_le[]}` · `thuy_nay_tuong {so_lan[], he_so_moi_lan}` ·
   `thuy_ran_nuoc {ban_kinh, chu_ky, he_so, noi_nghi, ban_kinh_cham}` · `thuy_nuoc_xoay {ban_kinh, giay, hut, he_so, nhip}` · `hoa_lua_thieu {he_so[], giay}` ·
   `hoa_hoa_khi {cong}` · `hoa_sat_nung {moi, he_so_st, chay_he_so, chay_giay}` · `hoa_chim_lac {nhip, tam, he_so, chay_he_so, chay_giay, ban_kinh_bay, toc_lao}` ·
   `hoa_lua_lan {ban_kinh, he_so, chay_giay}` · `tr_toc_danh {toc_danh}` · `tr_chi_mang {ti_le, st}` · `tr_buoc_nhanh {toc_chay}` · `tr_hoi_rong {nhanh, them_giay}` ·
   `tr_tram_yeu {nguong, nguong_trum, them_trum}`. Thần khí: `tk_trong_dong {nhip, ban_kinh, he_so, day_lui, xoa_dan}`, `tk_vay_rong {giam, mau_toi_da}`.
2. Hộ vệ vẫn đọc `rc.world.skill_effects.visuals(w)` (không đổi) — review F mục 1 (chưa vẽ rắn/chim/xoáy) vẫn còn mở.

### → Luồng D / D2
- Trung tính `tr_*` (5 kỹ năng) **giữ trong bể M1** (Tốc Đánh, Chí Mạng, Bước Nhanh, Hơi Rồng ra thẻ; Trảm Yêu mở khi hạ Mộc Tinh) → cần 5 biểu tượng `tr_*`
  trong bộ biểu tượng Khắc gỗ HD (`bang_bieu_tuong.png`), cùng 15 biểu tượng Kim/Thủy/Hỏa và `tk_trong_dong`, `tk_vay_rong`.

### → Luồng G
- Chạy bot trên sơ đồ trước khi nhập: `GODOT --headless --path godot -s res://tools/mo_phong.gd -- --lan=60 --bot=trung_binh --dung-phong=11 --so-do-thu=<file.json>`
  → bảng "Theo sơ đồ" (±30% trung vị bể, THIET_KE_MAN §7.3) + % quái kẹt + vò dầu. 8 phòng mẫu: đều trong ±30%; `c1_m8` chết nhiều nhất (3,2%); cầu `c1_m7` không cần nới.
- Vò dầu hiếm khi trúng cụm (14/425 lần nổ trúng ≥ 2 quái): đặt vò sát điểm hiện `s` / chỗ quái phải đi qua thì combo mới xảy ra (báo cáo §5).

### → Luồng Q
- `tests/kich_ban/chon_the_nut.txt` (review F): Hút Nhựa (Mộc) không ra thẻ ở M1 (`trong_so = 0`) — đổi kịch bản sang một thẻ Kim/Thủy/Hỏa.
- Lệnh tiêu chí M1 (3)/(4) như mục C 18/10; thêm `--so-do-thu=...` để đo phòng mẫu.

### → Trưởng thiết kế
1. Thời gian phòng trung vị **13,8 s** (02 §13: 25–45 s) — B(r) = 5 + 0,5r cho ít quái; quyết trước khi chủ dự án chơi cuối M1 (báo cáo §5).
2. Liên Xạ +20,6, Đa Tia +19,5 điểm (02 §13 ±15) với số 02 — đo 500 lượt ở M2 rồi chọn chỉnh 02 §7.2 hay giữ (báo cáo §4).
3. 07 §9.3: ghi mô hình "lơ đãng" (`trung_binh` 1,1 × 0,8 s) và cách bot dùng vật tương tác (báo cáo §1.3).

## Từ luồng G (Phòng) — M1 Khắc gỗ, thiết kế màn mới, 19/10/2026

> **Đã sửa sau review chéo** — xem mục "Từ luồng G (Phòng) — sửa sau review chéo M1, 19/10/2026" ở cuối file. Trong mục này đã lỗi thời: bảng
> (c1_07 nay là Bãi Ghe Lật, `bai_mo`, `, o`; cấp c1_04/c1_08 = 1, c1_09 = 3; cửa c1_09 cột 6–8), số `yeu_to_tu_phong` ở A.1, lý do "M1 không ảnh
> hưởng vì bể đều cấp ≤ 2" ở A.2 (sai: pick_map không đọc `cap`), và số mo_phong 30 lượt ở mục C.

Đã làm lại toàn bộ sơ đồ chương 1 phòng 1–10 theo `bao-cao/phong-cach/thiet-ke-man/THIET_KE_MAN.md` (docs/06 §0.3). Mỗi phòng một câu (khóa `mot_cau`:
`hinh_bong`, `co_che`, `diem_nhan`), ≤ 3 loại vật tương tác, cửa lệch, điểm nhấn chính 8–12 ô, phần lấp 20–45%.

| id | Tên | Gốc | Khuôn | Cấp | Vật | Cửa (cột) |
|---|---|---|---|---|---|---|
| `c1_01` | Bãi Triều (`so_do_phong_1`) | c1_m1 | bai_mo | 1 | `o t` | 6–8 |
| `c1_02` | Vòng San Hô | c1_m6 | vong_dao | 2 | `o` | 10–12 |
| `c1_03` | Thuyền Bị Nuốt | c1_m2 | vet_cheo | 2 | `, o x` | 9–11 |
| `c1_04` | Lạch Triều | c1_m4 | song_cau | 2 | `o t z` | 10–12 |
| `c1_05` | Hang Ngầm | c1_m5 | dong_ho_cat | 2 | `,` | 3–5 |
| `c1_06` | Bãi Nhím Biển (làm lại) | — | bai_mo | 2 | `^ o` | 10–12 |
| `c1_07` | Vũng Triều (làm lại) | — | song_cau | 1 | `o t` | 3–5 |
| `c1_08` | Cột Đá (làm lại) | — | vet_cheo | 2 | `n o` | 11–13 |
| `c1_09` | Cọc Đáy | c1_m3 | pheu_coc | 2 | `n o \|` | 11–13 |
| `chung_mieu` | Miếu ven biển (phòng 5) | §3.8 | — | — | — | 7–9 |
| `c1_phu` | Hồ Thuồng Luồng (phòng 10) | §3.8 | — | — | — | 9–11 |

Khóa mới mỗi sơ đồ (dữ liệu, lõi không đọc trừ khi ghi): `ten` (tên gỡ lỗi, không phải khóa dịch), `cap` 1–3, `khuon` (7 khuôn §3.2), `yeu_to`
(ký tự vật trong lưới), `san` (`cat` / `hang` / `da_ghenh`), `toi` (độ tối lớp nền: `c1_05` 0,55, `c1_phu` 0,85), `mot_cau`, `diem_nhan`
(`[{loai, x, y, w, h, chinh?}]`, đúng một `chinh`). **Không ghi `trieu`** trong sơ đồ: nhịp triều lấy mặc định `assets/data/vat_the.json` (`Props.setup` đọc
`room_row.trieu` khi có). `assets/data/chuong.json`: bể 9 sơ đồ, `yeu_to_tu_phong`, `cap_toi_da_theo_phong`, `tranh_khuon_lien_ke`.
`tests/test_phong.gd`: 9 test (luật 07 §6 + THIET_KE_MAN §3.6 cho mọi sơ đồ, thiết kế màn mới, bể đa dạng, ghi chú riêng, chuong.json, mốc mở yếu tố, 5 gần nhất qua World, gioi_han cả phòng, pick_map).

### → Luồng A (lõi, API.md, 07 §5–§6)
1. `yeu_to_tu_phong` đã chạy qua `RoomRunner.pick_map` / `map_unlocked` của A. Số G chốt: `{"o":1,"t":1,",":2,"x":2,"z":3,"n":3,"|":4,"^":6}`.
   Khác THIET_KE_MAN §3.7 ở `|` (3 → 4) để phòng 2–4 mỗi phòng mở ≤ 2 yếu tố mới. `test_phong::test_khong_trung_5_so_do_gan_nhat` kiểm mỗi sơ đồ rút
   ra đã mở yếu tố ở phòng đó.
2. **Đề xuất, chưa cài** (M1 không ảnh hưởng vì bể đều cấp ≤ 2; cần khi M2 thêm `c1_10` Bến Chài, `c1_12` Lò Rèn Nguội cấp 3):
   - `cap_toi_da_theo_phong` (20 số, 0 = phòng không rút sơ đồ chiến đấu): lọc như `yeu_to_tu_phong` (lọc hết thì bỏ lọc). Luật "phòng 2–4 tối đa
     1 phòng cấp 2, phòng 6–9 tối đa 1 phòng cấp 3" (§3.7) cần đếm trong lượt (`RunState`) — để M2.
   - `tranh_khuon_lien_ke: true`: không rút sơ đồ cùng `khuon` với sơ đồ chiến đấu vừa hiện (lọc sau "5 gần nhất", lọc hết thì bỏ). Cài thì chuỗi
     sơ đồ đổi → `--ghi-lai`.
3. Bản ghi phát lại: lưới c1_01–c1_09, `chung_mieu`, `c1_phu` và bể 9 sơ đồ đều đổi → gộp vào lần `tools/phat_lai.gd -- --ghi-lai` của A sau khi
   xong `RULES_VERSION` 3 (lúc G xong: `test_core_replay` 8 lỗi vì bản ghi còn luật 2 — không chạy `--ghi-lai` khi lõi đang dở).
4. `c1_01` giữ đúng những gì `test_core.gd` dựa vào: P (8, 24), cửa cột 6–8, đá 2×1 hàng 12 cột 7–8 (cột 6 và 9 trống hàng 7–13). Đã chạy:
   `test_grid_c1_01`, `test_grid_move_circle_corner_slide`, `test_room_flow` đạt.
5. `gioi_han` cả phòng (`wave_counts`): `test_gioi_han_tinh_ca_phong` nay ép phòng 12 rút từng sơ đồ có `gioi_han` (c1_04, c1_05) 120 seed — đạt,
   có lượt chạm đúng giới hạn.
6. API.md / 07 §6 cần ghi: ký tự `o x | n t z`, viền được là `~`, khóa sơ đồ ở trên.

### → Luồng B (quái, trùm)
- `c1_phu`: hồ **không đổi** (cột 5–10, hàng 8–17, `B` (7, 12)), không ô `~` nào ngoài hồ. 4 tảng đá nấp nay **2 ô liền vách** (1–2, 4), (13–14, 4),
  (1–2, 21), (13–14, 21) (bản cũ 1 ô ở cột 2 / 13 tạo khe 1 ô dọc vách); thêm mỏm đá bờ trái (1, 10), (1–2, 11–12), (1, 13) và bờ phải (14, 13),
  (13–14, 14–15), (14, 16); cửa cột 9–11. `test_trum.gd` đạt cả (vòng mép hồ, 4 góc, (3, 12), (4, 13), (2, 20)).
- `uu_tien`: `c1_02` Sứa Lửa ở điểm `b` ×3, `c1_03` Tôm Binh ×3, `c1_09` Cá Kiếm ×3 (dụ húc cọc: Cá Kiếm húc trúng `|` phải choáng 0,8 s như đâm tường —
  THIET_KE_MAN §3.4; `|` chặn đi bộ nên huc.gd hẳn đã coi là tường, B xác nhận). `gioi_han {"ca_kiem": 1}` ở `c1_04` (mới) và `c1_05`.
- `test_ai_dieu_huong.gd` (5 quái × 3 điểm × 2 đích trên 9 sơ đồ) đạt.

### → Luồng D2 / F (nền phòng nướng sẵn, view)
- Vẽ theo `san`, `toi`, `diem_nhan` (06 §0.3: điểm nhấn lớn 8–12 ô). `loai` đang dùng: `mo_neo`, `bong_ngu_tinh`, `dam_ngoc_trai`, `san_ho_vong`,
  `mui_thuyen_gay`, `than_thuyen`, `vet_rang`, `cau_da`, `thach_nhu`, `tia_sang`, `ghenh_ha_bam`, `vach_da_lo`, `ghe_lat_up`, `vung_sao_bien`,
  `cot_da_lon`, `cot_da`, `dang_day`, `hang_coc`, `am_da`, `cot_khoi_huong`, `da_hinh_ran`, `coc_day_gay`, `luoi_rach`, `xoay_nuoc`. Phần lớn đè lên ô
  `#`; ngoại lệ: `dam_ngoc_trai` (trên `~`), `cau_da` (sàn giữa `~` — **thay đề nghị cũ `trang_tri.cau`**, c1_04 cột 3–5 và 10–12 hàng 11–13),
  `am_da` (bàn thờ + sàn), `tia_sang` (lớp sáng), `dang_day` / `hang_coc` (lưới + cọc), `coc_day_gay` / `luoi_rach` (trang trí trên sàn, không viền:
  "có viền = có luật").
- Viền `~` (biển mở) có ở `c1_01` (mép phải), `c1_06` (vịnh phải hàng 7–18), `c1_08` (biển trái hàng 13–20), `chung_mieu` (gần hết viền) — vẽ là
  biển, không phải vách. Miếu: bàn thờ `M` dời sang cột 8–9 hàng 6–7, cột đèn `#` đứng riêng (6, 5), (11, 5).
- Ảnh chụp `--seed=4` phòng 1 (19/10, lúc G xong): `t` vẽ như cát, `o` chưa có hình — cần tile/vật `o x | n t z` (chưa có thì người chơi không thấy vò,
  cọc, lưới, bãi triều).

### → Luồng C (bot, cân bằng)
- `mo_phong --lan=30 --seed=101 --bot=trung_binh`: qua phòng 10 **50%**, 0/2848 quái kẹt, mọi sơ đồ sạch trong ±30% trung vị (12,6–14,9 s, trung vị
  13,8). Máu mất / phòng: `c1_09` −13,5 và `c1_06` −10,8 cao nhất, `c1_01` −3,6 thấp nhất. `--kiem-phat-lai` 30/30 khớp.
- `assets/data/vat_the.json` (A ghi "chủ số: G phối hợp C"): G giữ đúng số khởi điểm §3.4, chưa đổi.

### → Luồng Q (kiểm thử)
- `goc_da.txt` trên `c1_01` mới: 148,283 → 148,211 → 149,103 (đạt). `co_ban.txt`: mọi vị trí khớp README (159,392 · 165,392 · 165,21 · phòng 2
  136,392); dòng 40 `ky_nang` nay `tr_chi_mang:1` (bể thẻ của C, không do sơ đồ).

### → Trưởng nhóm (tài liệu)
- 03 §3.1: bảng id ↔ tên ở trên; M2 còn `c1_10` Bến Chài (c1_m7), `c1_11` Hai Hồ, `c1_12` Lò Rèn Nguội (c1_m8, thay Mê Cung San Hô); `c1_09` Cọc Đáy
  thay Đầm Muối. 03 §3.1 ghi thêm `c1_04` tối đa 1 Cá Kiếm.
- 07 §5 `chuong.json`: thêm `yeu_to_tu_phong` (đã cài), `cap_toi_da_theo_phong`, `tranh_khuon_lien_ke` (đề xuất). 07 §6: viền `#`/`~`, ký tự mới,
  khóa sơ đồ mới, luật test mới (không ngõ cụt / khe 1 ô, quái to đi được, bãi né 5 × 5, vùng vào 5 × 3, vò dầu cách P ≥ 4 ô, che chắn 25–80%,
  ≤ 75% điểm hiện thấy P, sàn chậm ≤ 35%, ≤ 3 loại vật, phần lấp 20–45%, điểm nhấn 8–12 ô, hình bóng khác nhau ≥ 30 ô, cửa lệch).

## Từ luồng D (Hình HD — nhân vật, quái, trùm, đạn, hiệu ứng, shader) — M1 Khắc gỗ & Mực, 19/10/2026 (bản đầy đủ)

Đã thay toàn bộ hình pixel của D bằng hình **Khắc gỗ & Mực HD** (texture ×4, cùng tên file cũ): `nhan_vat/long_quan.png` (24 khung), `vu_khi_tay.png`,
`rong_nuoc.png`, `trum/thuong_luong.png`, `quai/c1_*.png` (6), `dan/dan_dich_a|b.png`, `dan/lao.png`, **mới** `dan/sat_nung.png`, `fx/*` (trúng, mực loang,
nổ + nổ nhũ, Long Khí, nhặt, sóng, vệt nước, bóng lặn, báo trước, bóng), **mới** `fx/gach_son.png`, `fx/dau_trang_thai.png`, `fx/xoay_nuoc.png`,
`fx/vong_nguoi_choi.png`, `ho_ve/ran_nuoc.png`, `ho_ve/chim_lac.png`, `vat_pham/vo_so.png`; shader `tinh_anh` / `chop_trang` theo phong cách mới.
Danh sách + cỡ: `assets/README.md`. Sinh lại: `python3 tools/sinh_hinh/tat_ca.py --chi=D` (tất định, 2 lần cùng băm; ~12 s + tờ xem thử).
Test: `tests/test_hinh_kg.gd` (8 test); `run_tests.gd` toàn bộ 290 test / 20.719 kiểm tra **0 lỗi** lúc D xong. `kiem_mau.py` ĐẠT (đã quét cả `nen_phong/` của D2; PNG đang ghi dở thì thử lại, hỏng hẳn thì KHÔNG ĐẠT).
Tờ xem thử (`tools/out/`): `so_sanh_bang_nhan_vat.png` (bảng mẫu ↔ sprite thật, 100% và `_33`), `xem_tran_kg.png` (khoảnh khắc trận 1080 × 1920), `tong_hop_kg_*.png`.

### → Luồng F (`world_view.gd`, `bullet_view.gd`, `chain_view.gd`, `fx_view.gd`, `telegraph_view.gd`, `hud.gd`) — PHẢI SỬA để thấy đúng cỡ
Tên file giữ nguyên; cái đổi là cỡ texture (×4) — chưa sửa thì mọi hình to gấp 4.
1. **Mọi tờ có `ti_le` (0,25)**: `sprite.scale = Vector2(ti_le, ti_le) * <bẹp/nhún>`; lọc theo mặc định dự án (Linear Mipmap) — bỏ `TEXTURE_FILTER_NEAREST`
   gán tay; vị trí không cần `.round()` nữa (snap đã tắt). `hframes/vframes` giữ như cũ (Godot tự chia tờ).
2. **Long Quân**: `offset = −tam_hitbox` (px texture: (96, 134)); `chan` (96, 184); `neo_tay[i]`, `khung` [192, 192] — công thức ghép lao cầm tay ở
   `_update_weapon` giữ nguyên (cùng đơn vị px, lao là con của `_player` nên ăn scale). Vòng chân mới `fx/vong_nguoi_choi.png`: tâm `tam_px` trùng `chan`, dưới
   nhân vật (HUONG §6.4). Bỏ `modulate` xanh cho người chơi/rồng (rồng có nhũ, không nhân màu).
3. **Quái** (`_info_for`): đọc **`khung_px`, `tam_px`** (không dùng `khung`/`tam` — hai khoá này là toạ độ LOGIC cho lõi); `tam_px.x` = giữa khung nên `flip_h`
   không xô tâm. Bóng đặt ở `chan_px` (px) → `fx/bong.png` (vùng px; alpha 0,3 trong `alpha`). Hạt chết: `mau_hat_hex` (mực/son/nghệ).
4. **Tinh Anh**: `set_instance_shader_parameter("khung_px", Vector2(khung_px))` (px texture, KHÔNG phải `khung` logic). Cách gắn khác giữ nguyên (`chop`, `pha`);
   viền nay là **son lệch bản + nét mực**, quad tự nới 12 px texture. Chớp trắng thường: vẫn `chop_trang.gdshader` (nay "in bản trắng": giữ nét mực).
5. **Đạn** (`bullet_view.gd`): quad `_quad(w, h)` dùng `khung` px → nhân `ti_le` (hoặc `mmi.scale = ti_le`); `co_theo_hang` vẫn [6, 8, 10] (đường kính logic) nên
   `_size_row` giữ nguyên. Lao `dan/lao.png` ô 128, 16 hướng như cũ. Sắt Nung: `dan/sat_nung.png` (cùng bố cục) cho viên có cờ Sắt Nung (A: `Damage.Hit.flags`).
   Đuôi mờ theo hướng bay của đạn địch (HUONG §6.1) — vẽ bằng code nếu muốn (sprite không có đuôi để khỏi xoay).
6. **Chuỗi** (`chain_view.gd`): `manh.*.khung` nay px (160/112/144); `centered` + scale `ti_le`. Cột 16 hướng như cũ.
7. **Báo trước**: làn/vòng tô bằng `fx/gach_son.png` (lát lặp, `texture_repeat`, xoay UV theo làn) + viền son nét đứt + `fx/bao_truoc.png` (`mui_huc`,
   `cham_than`, `vong_hien`) — thay vạch/vòng đỏ phẳng (HUONG §6.2: gạch son 45°, không lẫn gạch mực "/" của cảnh).
8. **Hiệu ứng** (khoá khung `hoat_canh`): `fx/trung.png` `chay` / `chi_mang` (mục D.1 của F: trúng sáng rõ trên cát) · `fx/chet.png` mực loang 6 khung ·
   `fx/no.png` `chay` (Lửa Lan, Tinh Anh chết, vò dầu nổ) / `than` (nhũ: chỉ bậc Thần, Song Kỹ, Hóa Rồng — ≤ 2 cái cùng lúc) · `fx/bong_lan.png` (mục D.2:
   nay khối chàm-mực mép rõ, đầu chĩa phải, xoay theo hướng đuổi) · `fx/dau_trang_thai.png` (mục D.3: hàng = Cháy/Độc/Chậm/Trói/Choáng) ·
   hộ vệ (review F mục 1): `ho_ve/ran_nuoc.png` (bơi 2 khung, xoay theo hướng), `ho_ve/chim_lac.png` (`bay` / `lao`), `fx/xoay_nuoc.png` (R 18 logic ở
   scale ti_le, nhân theo `radius/18`), sóng Trống Đồng vẽ code màu nghệ.
9. Khi đổi `tam`/neo trong view, nhớ quy ước: mọi khoá hậu tố `_px` và mọi khoá của tờ không phải `quai/*` là px texture.

### → Luồng B (quái, trùm) — không cần sửa gì
- Khoá logic `quai/*` (`khung`, `tam`, `neo_ban`, `neo_ban_ds`) **giữ nguyên giá trị** → `assets/data/quai.json` không đổi, phát lại không lệch. Hình HD được đặt để
  `neo_ban_px = tam_px + 4 × (neo_ban − tam)`: Tôm Binh mũi kìm khung ngắm ở (6, −8) logic từ tâm; Cua Đá hai kìm (−8, −7) / (7, −7); Sứa (0, −2).
  `test_hinh_kg::test_quai_hd_neo` kiểm (khung ra đòn có hình ở neo). Đổi neo/tâm logic thì báo D vẽ lại cho khớp.
- Thuồng Luồng: hb 9/6/5, khoảng 12/9 như assets/data/trum. Cá Kiếm `ra_don` = húc.

### → Luồng A
- `.import` của tờ HD: D bật `mipmaps/generate=true` bằng `tools/sinh_hinh/kg_import.py` (tat_ca.py tự gọi; ảnh mới thì `--import` → chạy lại → `--import`).
  Đề nghị đặt mặc định trong `project.godot`: `[importer_defaults]` `texture={"mipmaps/generate": true}` để ảnh HD mới (D2: nền phòng) khỏi phải sửa tay.

### → Luồng C
- Hộ vệ đã có hình (mục C→D 18/10): rắn nước, chim Lạc lửa (bay/lao), xoáy nước; vòng nổ Lửa Lan = `fx/no.png`; Trống Đồng vẽ code. Không cần đổi gì ở C.

### → Luồng D2
- Module dùng chung `kg_*` ổn định (mục phía trên). Thêm: `kg_import.py` (bật mipmap mọi tờ có `ti_le`), `kg_xem.py` chỉ của D.
- `tat_ca.py`: `NHOM_D2` hiện là bộ pixel cũ (`bang_mau, tiles, vat_the, ui, tranh` + `sinh_phong_so.py`) — D2 thay bằng `kgd_*`. `--chi=D2` chỉ chạy nhóm D2.
- `tests/test_hinh.gd` nay chỉ còn tile/UI/phông/bảng màu cũ (D đã chuyển phần mình sang `test_hinh_kg.gd`; luật ≤ 8 màu chỉ còn `vat_the/`, bỏ qua tờ có `ti_le`).
- Còn thuộc bộ biểu tượng/giao diện (D2): `fx/the_hoi_mau.png` (thẻ Hồi máu — vẫn pixel cũ), 5 biểu tượng `tr_*` (mục C), bánh xe hành. `bang_mau.png` 32 màu cũ
  (test_hinh kiểm) — bỏ khi D2 chuyển hết sang `kg_mau`.

### → Luồng Q
- Soát mắt: `tools/out/so_sanh_bang_nhan_vat.png` / `_33.png`, `xem_tran_kg.png` / `_33.png`. Chơi thử: chấm riêng (a) Tinh Anh viền son có đủ khác quái thường
  ở 33%, (b) mắt khắc của Long Quân đọc được trên điện thoại, (c) đạn đĩa 3 vòng trên cát và nước.

### → Trưởng nhóm (tài liệu)
1. **06 §3.1–§3.4, §1**: cỡ khung pixel cũ (24 × 24, 16 × 16...) nay là texture HD: Long Quân 192², quái 72–240 px, mảnh chuỗi 112–160 px (bảng trong
   `assets/README.md`); luật "≤ 8 màu / sprite" không áp cho hình HD. Đề nghị ghi vào 06 §0.3 / 07 §4.
2. **06 §2 Tinh Anh**: viền vàng hoa hòe `#E0A93A` → **viền son lệch bản + nét mực** (06 §0.2 chỉ cho nhũ ở Hóa Rồng/Thần/Song Kỹ/lò trùm; nghệ là màu đòn
   người chơi; son = nguy hiểm). Son cách lõi A 26,9, lõi B 72,2.
3. **06 §2 luật kiểm màu**: (a) viền sáng-với-nền → "tách nền bằng vành mực HOẶC quầng điệp" (HUONG §6.1); (b) khoảng cách = max(ΔE00, 0,3 × ΔE76) vì
   CIEDE2000 cho số nhỏ giả với cặp gần đối sắc (hồng lõi vs xám ngả chàm ở mép áo choàng: 18,7 dù ΔE76 = 84); sàn 0,3 không đổi số nào trong bảng HUONG §4.
4. Rồng nước HD: đầu ≈ 24 logic (lớn hơn 16 của 06 §3.1, nhỏ hơn mẫu), thân 12–14 — đọc được cạnh Thuồng Luồng (xem `xem_tran_kg.png`). Đề nghị sửa 06 §3.1.
5. Tôm Binh: `tam` logic (8, 9) của lõi ứng với tâm hình ở 14 logic trên chân (ngực–đầu), để mũi kìm khung ngắm (6, −8) nằm trên đỉnh đầu như 03 §2.

## Từ luồng C (Kỹ năng, cân bằng, bot) — sửa sau review chéo M1, 19/10/2026

Đã sửa: bỏ đường lui `SkillEffects.bullet_flags_at` (Sắt Nung chỉ đọc `Damage.Hit.flags`; cùng băm với bản cũ); `test_ky_nang.gd › test_so_chot_02`
ghim cứng số 02 §7.2 / §7.5 / §6 so với data; `test_sat_nung` phủ nhánh loạt Liên Xạ của đòn sắt nung; số "lơ đãng" của bot thành hằng
`BotProfiles.LAPSE`, khóa trong `test_bot_profiles_table`; báo cáo `2026-10-19-m1-can-bang.md` đo lại (qua phòng 10: **55,4%**, 350 lượt), sửa nhãn
trùm phụ thành "chưa". `run_tests.gd`: 290 test, 0 lỗi.

### → Luồng B
- **Thay mục C→B.3 cũ**: `SkillEffects.bullet_flags_at` đã xóa. Ngư Tinh (M2) "ném trúng sắt nung" đọc `hit.flags & SkillEffects.F_SAT_NUNG` trong
  `on_damaged(e, world, hit)` (World.damage_enemy luôn đặt `Damage.Hit.flags` cho đạn ta).

### → Luồng A (trước M2, nhắc lại mục C→A.5)
- Lao Đồng cấp 5 "đòn chí mạng +50%" (02 §6) đang cộng vào `stats.crit_bonus` chung → áp cả hộ vệ. Cần `stats.crit_bonus_weapon` mà
  `_bullet_hits_enemy` cộng thêm; có rồi thì C chuyển `cap5.chi_mang_them_st` sang khóa đó (đã ghi ở `_ghi_chu` của `vu_khi.json`).

### → Trưởng thiết kế
1. **07 §9.3**: thêm cột mô hình "lơ đãng" (`lapse_rate` lần/giây đang đánh / `lapse_s` / đứng đờ): `de` 1,2 / 1,0 / có · `trung_binh` 1,1 / 0,8 / có ·
   `gioi` 0,4 / 0,5 / có · `hoan_hao` 0 / 0 / không. C đã khóa trong code + test; từ nay độ khó chỉnh bằng luật / ngân sách, không chỉnh bot.
2. **02 §13 chưa đạt** (không phải tiêu chí M1): trùm phụ Thuồng Luồng trung vị **44,0 s** (mục tiêu 45–75 s) và phòng chiến đấu **13,8 s** (25–45 s).
   Cùng gốc: DPS bot cao hơn bảng 11.1 khoảng 15% (24,1 so với 21) và B(r) = 5 + 0,5r chỉ cho 3–6 quái. Quyết: máu Thuồng Luồng +5–10% (B) và/hoặc
   ngân sách phòng (C, kéo theo `test_core.gd` của A). Chi tiết: `bao-cao/2026-10-19-m1-can-bang.md` §6.
3. Kim lệch +19–20 điểm (Liên Xạ, Đa Tia): chọn (a) chỉnh 02 §7.2 hay (b) giữ (báo cáo §4). Đổi 02 thì C sửa data + hằng `test_so_chot_02` cùng lúc.

## Từ luồng A (Lõi) — sửa review chéo M1 Khắc gỗ, 19/10/2026

Đã sửa (`run_tests.gd` 0 lỗi; `phat_lai.gd -- --ghi-lai` 3 lần khớp: `m0b_c1.json` `279334af…`, `m1_c1.json` `90db6cf0…`; `RULES_VERSION` giữ 3 vì chưa phát hành):
- **Gai với quái TẮT** cho tới khi AI tránh gai: `vat_the.gai.bat_quai` = 0 (khóa mới, mặc định 0) → `Props._tick_enemy_spikes` không chạy. Lý do: AI quái
  hiện dùng BFS không trọng số `AIKit.chase_dir` (gai = sàn) nên Tôm Binh/Cua Đá đi thẳng qua gai và tự mất máu — c1_06 (10 gai) dễ hơn thiết kế.
  docs/07 §5, §8 và API §14–§16 nay ghi đúng thực trạng ("khi AI dùng NavField thì…"). Test: `test_gai_voi_quai_tat_mac_dinh`; luật khi bật vẫn có test.
- **Ngòi vò dầu đúng 36 bước** (0,6 s = vòng đỏ) cho cả vò bị bắn (trước: 35) và vò lan: `Props` ghi `fuse_lit` = bước châm, `_tick_fuses` không trừ
  ở chính bước đó. Test `test_vo_dau_ngoi_dung_36_buoc` (đo bước châm → bước nổ của từng ô).
- **Hiệu năng — hồi quy của A đã sửa**: đo xen kẽ cùng máy với bản HEAD trên cùng lưới, va chạm đạn địch 200 → 330 µs/bước vì `Grid.blocks_bullet` /
  `blocks_walk` đổi sang `match`. Nay tra bảng (`Grid._WALK_BLOCK/_BULLET_BLOCK/_PROP`): 182 µs, tổng bước 367 µs (HEAD 390). `do_hieu_nang.gd` cảnh xấu nhất
  nay chạy **lưới chuẩn cố định** (bản M0b c1_01 nhúng trong tool — số so được qua các lần sửa) **và** phòng 1 hiện hành (quái đặt trên ô đi được; c1_01
  mới đặt quái số 5 cũ **trong** hồ `~` → số đo sai). Load ≈ 5,5: TB 379–452 µs → ĐẠT; p99 còn nhiễu theo tải — đo lại khi load < 4 trước khi chốt M1.
- **Bãi triều báo trước: bác Telegraph `band`** — triều không gây hại; vạch đỏ dạy sai "đỏ = đau" (06 §0) và bot sẽ né vùng không nguy hiểm. Chốt: chỉ sự
  kiện `tide_changed` `bao_truoc` + `grid.tide_cells` + `props.tide_state` (API §16). Đóng mục THIET_KE_MAN §7.4.1.

### → Luồng B (bắt buộc trước khi bật gai với quái)
1. Mục A → B.1 (19/10) giữ nguyên: AI đi bộ đổi sang `world.nav.dir_toward(...)`; **xong thì xóa** `AIKit._flow_field` / `_nav_mask` / `_mask_cache` /
   `_flow_cache` (một trường dòng duy nhất — chi phí gai/lưới/triều chỉ ở NavField, khỏi trôi hai nơi), đặt `assets/data/vat_the.json` `gai.bat_quai` = 1,
   `tools/phat_lai.gd -- --ghi-lai`, chạy `tools/do_quai_ket.gd` (cột `aikit` giữ làm mốc tới khi gỡ). Báo A để A bỏ dòng "đang tắt" ở 07 §5/§8, API §15–§16.
2. Hiệu năng: trên c1_01 mới `move_first_free` tốn ≈ 7× lưới cũ (quái sát hồ/mỏ neo rơi về `grid.move_circle`). `AIKit.move_circle_fast` nên coi
   `Grid.NET`, `Grid.TIDE` là ô nhanh như `Grid._box_clear` (lõi đã làm). Đo bằng `tools/do_hieu_nang.gd` dòng "phòng 1 hiện hành".

### → Luồng C (cân bằng)
- Gai hiện **không** gây máu quái (`gai.bat_quai` = 0); số cân bằng c1_06 đo bây giờ là số "chưa có gai với quái". Khi B bật lại thì đo lại `mo_phong` + c1_06.
- Bot: bãi triều sắp dâng **không** có Telegraph — đọc `tide_changed` / `world.props.tide_state` nếu muốn tránh chậm.

### → Luồng D2 (hình HD: tile, giao diện)
- `tests/test_hinh.gd` (D2 giữ) còn kiểm pixel 06 §1 (`test_so_mau_moi_sprite` ≤ 8 màu cho `vat_the/`, cỡ mảnh nguyên, bóng 4 cỡ). 06 §1 nay là "cũ, đã thay
  bằng §0": khi tờ nào sang HD (`ti_le`) thì bỏ kiểm pixel của tờ đó khỏi `test_hinh.gd`, kiểm HD ở `test_hinh_kg.gd` (D) — giữ `run_tests` 0 lỗi.
  (A chạy 19/10 10:12: 290 test, 0 lỗi. **10:24, sau khi D2 sinh lại `assets/ui/` lúc 10:18: 20 lỗi, tất cả `test_hinh.gd`** —
  `test_bieu_tuong_ky_nang` "ô moc_*/tho_*/tk_* (chưa vẽ) không trong suốt" (tờ biểu tượng HD đã vẽ cả ô M2), `test_the_ky_nang` "3 bậc thẻ (được 4)"
  rồi lỗi script `o_bieu_tuong` không có trong `khung_hinh.json` (dòng 230). D2 sửa `test_hinh.gd` theo tờ HD mới — lõi không liên quan.)

### → Luồng F (view)
- Bãi triều `bao_truoc`: không có Telegraph trong `world.telegraphs` — vẽ bọt theo `props.tide_state == WARN` trên `grid.tide_cells` (như mục A → F.2).
- Vòng đỏ vò dầu nay đầy đúng lúc nổ (ngòi = `time_total` = 36 bước).

### → Luồng Q
- `do_hieu_nang.gd` in **hai** dòng "Cảnh xấu nhất" (lưới chuẩn M0b / phòng 1 hiện hành); mã thoát 1 nếu một trong hai > 500 µs TB. Đo khi `uptime` load < 4.


## Từ luồng D (Hình HD) — sửa sau review chéo M1 Khắc gỗ, 19/10/2026

Đã sửa trong luồng D (sinh lại `python3 tools/sinh_hinh/tat_ca.py --chi=D` → `--import`; `test_hinh_kg.gd` 9 test đạt; `kiem_mau.py` ĐẠT, mọi tờ của D
đạt cả ΔE00 thuần). Tờ soát mới: `tools/out/xem_tinh_anh_cpu.png` (+ `_33`), `tools/out/xem_rong_kg.png` (+ `_33`); ảnh GPU thật của shader:
~~`xem_shader_d.gd` có cửa sổ~~ — **ĐÃ BỎ 19/10 16:20** (công cụ đã xoá, chủ dự án không muốn thấy cửa sổ game trên Mac): kiểm shader bằng mô phỏng CPU + test hằng số; ảnh GPU thật chụp trên Pixel 3 (`tools/pixel3.sh choi --canh=tinh_anh --anh=...`). Xem mục D 19/10 16:20.
1. **Tinh Anh** (`assets/shaders/tinh_anh.gdshader` + `kg_xem._tinh_anh` cùng thuật toán, test so hằng hai bên): từ trong ra **hình → khe trắng điệp → viền
   son lệch bản (nhấp 2 Hz, mép sần) → nét mực**; khoảng cách đo từ hình bóng **làm mịn** (mip 3 > 0,62) nên râu tôm, chân, mỏ kiếm, xúc tu sứa không
   có viền và đè lên vòng → hình bóng loài giữ ở 33%; trên gạch son vẫn tách nhờ nét mực ngoài. `modulate.rgb` của sprite nay nhân lên phần hình
   (trước bị bỏ — Tinh Anh mất màu trạng thái Cháy/Độc).
2. **Rồng Hóa Rồng** (`nhan_vat/rong_nuoc.png`): đốt là ống hở (đầu ống nằm dưới mảnh trước, chỉ viền hai sườn, vành mực cong ở đuôi đoạn như mẫu),
   dải bụng chạy liền, mảnh mới **`than_sau`** thuôn về đuôi, vây đuôi chẻ đôi, bờm/vây lưng **nghệ đặc to** + dải nhũ mỏng, đầu to hơn (thu 0,96).
3. **Chim Lạc** (`ho_ve/chim_lac.png`, ô nay **144 px**): dáng chim trống đồng — cổ dài, mỏ dài nhọn, mào, cánh dang nghệ có nét đục, đuôi dài xoè; bỏ son.
4. **`dan/sat_nung.png` → `dan/lao_sat_nung.png`** (mục json + PNG cũ đã xoá; `chung.bo_dang_ky`). Mũi nung trắng điệp + 2 vạch nung mực + tia nghệ, không son.
   `dan/sat_nung.png` để trống cho khối sắt Ngư Tinh (M2).
5. `fx/the_hoi_mau.png` có lại mã sinh (TẠM: `kg_fx.sinh_the_hoi_mau_tam`, gọi bản pixel cũ `ui_icon.icon_hoi_mau`); test mới `test_png_co_muc_khung`:
   mọi PNG trong `nhan_vat quai trum dan fx ho_ve vat_pham` phải có mục `khung_hinh.json`.
6. `khung_hinh.json`: mọi tờ HD có **`don_vi`** (`"logic"` cho quai/*, `"px"` cho tờ khác) — ghi tự động trong `chung.dang_ky` (cả tờ D2 khi D2 chạy lại).
7. `tools/kiem_mau.py`: quét cả `fx/` (chỉ loại file lẻ `KHONG_QUET_LOI_FILE = fx/the_hoi_mau.png`); khe trắng Tinh Anh vào bảng; báo cáo in **ΔE00 thuần**
   từng mục + danh sách `chi_dat_nho_san`; `--de00-thuan` = luật 06 §2 nguyên văn. Hàm `kg_khung.giu_cach_dan(a)` in đậm về mực các pixel pha mép
   cách lõi đạn < 20,5 ΔE00 thuần (tat_ca.py gọi cho mọi tờ HD của D: `long_quan` 60 px, `dau_trang_thai` 14, `xoay_nuoc` 4).

Bác / để lại (lý do):
- Review mục 3a "bỏ luật max(ΔE00; 0,3 × ΔE76)": **giữ** sàn ΔE76 làm luật mặc định tới khi trưởng nhóm chốt 06 §2 (CIEDE2000 gãy với cặp gần đối sắc —
  bằng chứng ở giao việc D 19/10 mục Trưởng nhóm 3), nhưng nay phần nới hiện rõ (cột ΔE00 thuần, `chi_dat_nho_san`, cờ `--de00-thuan`). Chạy thuần hiện
  KHÔNG ĐẠT **chỉ** vì `nen_phong/*/dao_cu.png`, `trieu.png` của D2 (min 15,0) — xem mục D2.
- Review mục 6 "khung thống nhất là px": D **không đổi** nghĩa `khung`/`tam` của quai/* lúc này (hợp đồng với `assets/data/quai.json` + `test_ai_quai`,
  `test_ai_ban_thang` của B — đổi là phá test của luồng khác). Đã làm phần tối thiểu (khoá `don_vi`); bước lâu dài để B quyết (mục B).
- Rồng: chiều DÀI vẫn kém mẫu ~20% — do lõi (khoảng đốt 10 × 4 mảnh), không phải hình. Đề xuất ở mục C/A.

### → Luồng F (`world_view.gd`, `chain_view.gd`, `bullet_view.gd`, `ui_kit.gd`)
1. **Tinh Anh**: sprite Tinh Anh phải lọc **có mipmap** — đặt `s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` (hoặc để mặc định dự án,
   KHÔNG gán Nearest). Không mipmap → viền thành ô vuông 8 px (đã thấy khi lọc Nearest). `khung_px` truyền **px texture** (`info["w"]` hiện đọc `khung`
   logic 16 của quai/* — sai, xem mục 4). Quad tự nới 18 px (trước 12).
2. **Rồng** (`_add_dragon`): tên mảnh lấy theo `meta["chuoi"][i]` (`"dau"` → `dau_ngam`/`dau_gam`, rồi `than`, `than_sau`, `duoi`; chuỗi dài hơn thì lặp
   `than_sau`) thay cho `"than"` viết cứng; vẫn vẽ đuôi → đầu (mảnh trước đè mảnh sau — đốt là ống hở, thứ tự sai sẽ lộ đầu ống).
3. Lao Sắt Nung: `dan/lao_sat_nung.png` (cùng bố cục `lao.png`). `ho_ve/chim_lac.png` ô 144 (đọc `khung` của tờ, đừng viết cứng 112).
4. Đọc cỡ khung qua một hàm chung (khỏi rẽ nhánh theo thư mục), vd. trong `UiKit`:
   `static func khung_px(meta: Dictionary, mac_dinh := Vector2i(16, 16)) -> Vector2i:` → `var k: Array = meta.get("khung_px", meta.get("khung", [mac_dinh.x, mac_dinh.y]))`,
   `return Vector2i(int(k[0]), int(k[1]))`; tâm tương tự `tam_px` → `tam`. Dùng ở `world_view.gd:462`, `fx_view.gd:37`, `ui_kit.gd:209`, `bullet_view.gd:33/44`.
   `meta["don_vi"] == "logic"` báo khoá không hậu tố là logic.
5. Thẻ Hồi máu: đổi `UiKit.HEAL_ICON` sang `res://assets/ui/bieu_tuong_hoi_mau.png` (D2, HD, `ti_le` 0,25 → scale 0,25 hoặc khung 128 thu về ô 32) và
   `test_giao_dien_m1.gd:131`; xong báo D xoá `fx/the_hoi_mau.png` (D gọi `chung.bo_dang_ky`, bỏ `sinh_the_hoi_mau_tam`).

### → Luồng C (assets/data/nguoi_choi.json) + A (Chain) — đề xuất, cần trưởng nhóm duyệt
- `hoa_rong_khoang_dot` **10 → 14**: rồng dài ≈ 74 logic như mẫu `bang_nhan_vat` (hiện ≈ 60, trông như cá lớn). Hình đã vẽ kín cho cả 10 lẫn 14 (ống dài 17),
  không phải sinh lại. Đổi số làm thân rồng quét rộng hơn (chạm 14 mỗi đốt) → đo lại cân bằng + `tools/phat_lai.gd -- --ghi-lai`. So sánh: `tools/out/xem_rong_kg.png`
  (2 con trái khoảng 10, 2 con phải khoảng 14).

### → Luồng D2
- `kiem_mau.py --de00-thuan` (luật 06 §2 hiện hành) trượt ở `nen_phong/*/dao_cu.png` và `trieu.png` (xám ngả lam pha mép, min 15,0 với lõi hồng). Muốn đạt cả
  luật thuần: gọi `kg_khung.giu_cach_dan(a)` trên ảnh trước khi `chung.luu` (in đậm vài pixel về mực, trả số pixel đổi). Tờ HD của D2 sẽ có `don_vi: "px"`
  khi D2 chạy lại (tự động trong `chung.dang_ky`).
- `fx/the_hoi_mau.png` (pixel) đang được D sinh tạm; bản thay là `ui/bieu_tuong_hoi_mau.png` của D2 (mục F.5).

### → Luồng B (lâu dài, không gấp)
- Đề nghị `test_ai_quai` / `test_ai_ban_thang` / `assets/data/quai.json` đối chiếu khoá logic riêng **`khung_logic`, `tam_logic`, `neo_ban_logic`** để `khung`/`tam`
  của mọi tờ thống nhất là px texture. B đồng ý thì D ghi cả hai bộ khoá một thời gian, rồi bỏ bộ cũ.

### → Luồng Q
- Soát mắt (100% và 33%): `tools/out/xem_tinh_anh_cpu.png` (thường / Tinh Anh trên cát / Tinh Anh trên gạch son / thường trên gạch son),
  `xem_rong_kg.png`, `xem_tran_kg.png`, `tong_hop_kg_fx.png` (chim Lạc, lao sắt nung).

### → Trưởng nhóm (tài liệu)
1. **06 §2 Tinh Anh**: thay mục D 19/10 Trưởng nhóm 2 bằng "hình → khe trắng điệp → viền son lệch bản → nét mực; đo từ hình bóng làm mịn (nét mảnh không viền)".
2. **06 §2 luật khoảng cách**: vẫn chờ chốt max(ΔE00, 0,3 × ΔE76) hay ΔE00 thuần. Chốt thuần thì D2 phải chạy `giu_cach_dan` (D đã đạt thuần).
3. **06 §3.2**: `dan/lao_sat_nung.png` (lao kỹ năng Sắt Nung, 128 × 16 hướng) — `dan/sat_nung.png` giữ nghĩa khối sắt Ngư Tinh. **06 §3.1**: rồng nước
   có 5 mảnh (`dau_ngam`, `dau_gam`, `than`, `than_sau`, `duoi`); hộ vệ chim Lạc ô 144 px.

### Tình trạng `run_tests.gd` lúc D xong (297 test, 10 lỗi — không lỗi nào ở file của D)
- `test_core_replay` (8): bản ghi `tests/phat_lai/*.json` (10:12) cũ hơn `assets/data/phong/c1_0*.json` (10:33–10:39, G/C đang sửa) → luồng vừa đổi sơ đồ chạy
  `tools/phat_lai.gd -- --ghi-lai`. D không đổi luật/data/AI (khung_hinh.json chỉ thêm khoá `don_vi`, lõi không đọc).
- `test_ai_dieu_huong::test_dan_khong_xuyen_tuong` (2): c1_09 đạn lọt khe chéo (5, 20) → (4, 21) — B/A/G.

## Từ luồng G (Phòng) — sửa sau review chéo M1, 19/10/2026

Sửa theo review chéo (8 mục cho G). `run_tests.gd` lúc G xong: **297 test, 0 lỗi** (sau khi G chạy `tools/phat_lai.gd -- --ghi-lai`, xem A.1).
Hai lỗi D ghi ở mục trên (`test_ai_dieu_huong` khe chéo c1_09, `test_core_replay`) đã hết.

**Mốc mở yếu tố mới** (`chuong.yeu_to_tu_phong`): `{"o":1,"t":1,",":2,"z":2,"n":2,"x":3,"|":6,"^":6}`; `quai_tu_phong.sua_lua` 6 → **7**.
Khác số THIET_KE_MAN §3.7 (`x`2, `|`3, `n`3, `z`3, không có `,`) có chủ ý: (a) mỗi sơ đồ đem **tối đa 1 yếu tố mới** ở phòng sớm nhất nó được rút
(c1_07 `,` · c1_04 `z` · c1_08 `n` ở phòng 2; c1_03 `x` ở phòng 3 — bản cũ c1_03 đem cả `,` lẫn `x` ở phòng 2); (b) `|` và `^` mở ở 6 để c1_09 (m3),
c1_05 (m5), c1_02 (m6) chỉ vào bể từ phòng 6 đúng §5 ("bể 6–9") — đây là cách lọc duy nhất pick_map đang có; (c) Sứa Lửa dời sang 7 để phòng 6
(mở `^`/`|`, Tinh Anh 8%) không thêm quái mới cùng lúc; Cua Đá (4) không còn trùng phòng mở `|`.

**Bể theo dải phòng** (kiểm tĩnh trong `test_moc_mo_yeu_to`): phòng 2–4 chỉ rút được c1_04, c1_07, c1_08 (cấp 1) và c1_03 (cấp 2, từ phòng 3) →
vì sơ đồ không lặp trong 5 phòng nên **tối đa 1 phòng cấp 2 ở 2–4** (§3.7), mỗi phòng 2–4 có ≥ 2 sơ đồ cấp 1. Phòng 6–9: cả 9 sơ đồ, chỉ c1_09
cấp 3 → tối đa 1 phòng cấp 3. Mọi sơ đồ rút được ở phòng r có `cap ≤ cap_toi_da_theo_phong[r]`.

| id | Thay đổi |
|---|---|
| `c1_02` | `^` ở 4 góc trong rạn (4,7) (11,7) (4,15) (11,15) — ngoài vòng chạy quanh đầm; đầm 4 × 3 kín `~` (khớp `dam_ngoc_trai`) |
| `c1_03` | mũi thuyền gãy khối `#` 3 × 4 đặc (cột 10–12, hàng 12–15) |
| `c1_04` | **cấp 1**; đầu cầu khô (hàng 9–10, 14–15, cột 3–5 và 10–12) → luôn có lối khô qua cầu (§3.6); `uu_tien {"tom_binh": 2}` (đạn qua lạch) |
| `c1_05` | `^` ở 4 góc miệng eo (4,8) (11,8) (4,11) (11,11), eo 6 ô vẫn sạch |
| `c1_06` | câu `mot_cau.diem_nhan` đúng lưới (ghềnh sát cửa, không chắn lối thẳng); `vach_da_lo` → (1,9, 2×3) khớp ô `#` |
| `c1_07` | **làm lại: "Bãi Ghe Lật"**, khuôn `bai_mo`, cơ chế chính nước nông `,` (đổi tốc lấy tốc đánh) — khác hẳn "chờ triều" của c1_04; ghe lật `#` 4 × 3 (5,11), 4 tảng đá, 3 vò, P (8, 24); `gioi_han {"ca_kiem": 1}` |
| `c1_08` | **cấp 1**; `gioi_han {"ca_kiem": 1}` |
| `c1_09` | **cấp 3**; cửa cột 6–8 như mẫu m3 → túi lưới (đăng đáy 2 × 4, cột 7–8 hàng 5–8) ngay dưới cửa, đúng câu "lối thẳng nhất mà chậm"; 2 tảng đá 2 × 2 hàng 19–20; vò hàng 21 dời sang cột 6, 9 (hết khe chéo đá–vò mà test của B bắt) |
| `c1_phu` | `da_hinh_ran` → (0,10, 3×4): 2/12 ô sàn |

**Test mới / sửa** (`tests/test_phong.gd`): mốc mở theo từng sơ đồ (bỏ kiểm `moi <= 2` tự mâu thuẫn với docstring); bể theo dải phòng như trên;
hai sơ đồ chung khuôn phải khác **yếu tố chính** (vật tương tác nhiều ô nhất), thay cho "khác bộ vật"; lối khô tới cửa coi `x ^ t` là chặn (§3.6);
phần lấp trong lòng (bỏ viền) ≥ 8%; điểm nhấn chính ≤ 20% ô sàn trống (trừ `cau_da`, `am_da`); không khe chéo giữa hai vật chặn đạn; ghi chú riêng c1_07, c1_09.

**Số đo** `mo_phong --lan=100 --bot=trung_binh --dung-phong=11`, seed 1 và seed 101 (200 lượt), máu mất trung bình chỉ so trong cùng dải phòng:

| | Trước (seed 1) | Sau, seed 1 | Sau, seed 101 |
|---|---|---|---|
| Theo phòng 2 · 3 · 4 | 7,0 · 10,3 · 12,5 | 5,5 · 7,3 · 10,1 | 5,4 · 8,3 · 9,5 |
| Theo phòng 6 · 7 · 8 · 9 | 12,3 · 8,3 · 6,5 · 6,7 | 13,6 · 9,4 · 8,9 · 7,2 | 12,8 · 9,7 · 6,0 · 5,2 |
| TB 2–4 / TB 6–9 | 9,9 / 8,5 (6–9 thấp hơn) | 7,6 / 9,9 | 7,7 / 8,6 |
| Qua phòng 10 | 51% | 49% | 57% |
| Quái kẹt | 4/4726 | 3/4917 (0,06%) | 3/4758 (0,06%) |

Theo sơ đồ, dải 2–4 (gộp 200 lượt, trung vị 7,7): c1_04 −5,7 (−25%), c1_03 −7,2, c1_07 −8,1, c1_08 −9,6 (+25%) — cả 4 trong ±30%. Dải 6–9:
c1_09 −12,5 nặng nhất (+29% / +40% theo từng lần, nên lên cấp 3), c1_05 −10,5, c1_02 −9,7, c1_06 −9,6; sơ đồ ít mẫu (n ≈ 20 mỗi lần: c1_03, c1_04,
c1_07, c1_08) dao động ±60% giữa hai lần chạy — chưa đủ để kết luận. c1_01 ở phòng 8–9 rất nhẹ (−3,4 đến −6,5): sơ đồ phòng 1 được rút lại khi ra khỏi
5 gần nhất. Thời gian sạch phòng mọi sơ đồ 12,0–15,2 s (trong ±30% trung vị 13,5–14,1 s).

### → Luồng A (lõi)
1. Đã chạy `tools/phat_lai.gd -- --ghi-lai` vì bể sơ đồ và lưới đổi: `m0b_c1.json` băm `879ad3bb…`, `m1_c1.json` băm `e7807a76…`, mỗi bản 3 lần khớp.
   Bản ghi chụp cả trạng thái luồng khác lúc đó — nếu A đổi luật sau giờ này thì ghi lại như thường.
2. **Đề xuất vẫn chưa cài, sửa lý do cũ**: M1 không cần lọc `cap` vì G đã xếp bể bằng `yeu_to_tu_phong` (test kiểm tĩnh), **không phải** vì "bể đều cấp ≤ 2"
   (pick_map không đọc `cap`). M2 cần: (a) lọc `cap ≤ cap_toi_da_theo_phong[r]` như `map_unlocked` (lọc hết thì bỏ lọc) khi thêm c1_10, c1_12 cấp 3;
   (b) `tranh_khuon_lien_ke`; (c) nếu muốn bỏ việc rút lại `so_do_phong_1` ở phòng 8–9 (nhẹ quá): khóa tùy chọn `chuong.so_do_phong_1_vao_be: false`.
   Cài bất kỳ mục nào thì chuỗi sơ đồ đổi → `--ghi-lai`.

### → Luồng B (quái)
- `uu_tien` / `gioi_han` mới: c1_04 `tom_binh` ×2; c1_07, c1_08 `gioi_han {"ca_kiem": 1}` (Cá Kiếm là nguồn trúng đòn lớn nhất: 140–190 lần / 100 lượt; sơ đồ mở cấp 1
  không có vật cản bẻ đường húc). `test_gioi_han_tinh_ca_phong` tự kiểm cả 4 sơ đồ có `gioi_han`.
- Gai mới quái đi bộ phải tránh: c1_02 (4,7) (11,7) (4,15) (11,15); c1_05 (4,8) (11,8) (4,11) (11,11). Cửa c1_09 dời sang cột 6–8.
- Quái kẹt 0,06% (3 quái / ~4800 mỗi 100 lượt) — `do_quai_ket.gd` và `test_khong_ket_moi_so_do` cho 0 cặp kẹt trên lưới, nên nhiều khả năng do quái chen nhau; B xem khi rảnh.

### → Luồng C (cân bằng)
- Tiêu chí đề nghị ghi vào tổng hợp `mo_phong` (ở M1 G kiểm tay): **máu mất TB phòng 6–9 ≥ phòng 2–4** — nay đạt (9,9 / 8,6 so với 7,6 / 7,7).
- **Chưa đạt, ngoài tầm sơ đồ**: đường cường độ §3.7 muốn 6 ▄ < 7 ▅ < 8 ▅ < 9 ▆, đo được 6 cao nhất rồi giảm dần tới 9 (13,6 → 7,2; 12,8 → 5,2). Sơ đồ ở 6–9 đã
  là cả bể (gồm 4 sơ đồ chỉ mở từ 6 và c1_09 cấp 3), nên phần giảm là do build người chơi mạnh lên nhanh hơn B(r) / tỉ lệ Tinh Anh ở 7–9 (`ngan_sach.json`).
  Đề nghị C xem B(7–9) hoặc Tinh Anh 8% → tăng dần, mục tiêu phòng 9 ≥ phòng 6.
- `quai_tu_phong.sua_lua` = 7 (trước 6) — làm phòng 6 bớt một loại quái; tính vào cân bằng.

### → Luồng D2 / F (nền phòng, view)
- **Luật vẽ `diem_nhan`** (THIET_KE_MAN §3.5): khối đặc / có viền chỉ vẽ lên ô chặn đi (`#`, `~`, vật) trong hình chữ nhật; ô sàn trong hình chữ nhật chỉ được
  trang trí thấp, không viền ("có viền = có luật"). Ngoại lệ vẽ phẳng trên chỗ đi được: `cau_da`, `am_da`, lớp sáng `tia_sang`, `dang_day` (lưới), `hang_coc`.
  Điểm nhấn chính nay ≤ 20% ô sàn (test), điểm nhấn phụ có thể nhiều sàn hơn (`bong_ngu_tinh`, `san_ho_vong`, `vung_sao_bien`, `xoay_nuoc`…): chỉ vẽ bóng/hoa văn.
- Lưới đổi: c1_07 mới hoàn toàn (ghe lật `ghe_lat_up` (5,11, 4×3), `vung_sao_bien` (8,6, 6×4) trên vũng nước nông — cần tile `,`), c1_02 đầm 4 × 3, c1_03 mũi
  thuyền 3 × 4, c1_04 đầu cầu khô, c1_09 cửa cột 6–8 + `dang_day` (7,5, 2×4) + 2 tảng đá, c1_phu `da_hinh_ran` (0,10, 3×4), c1_06 `vach_da_lo` (1,9, 2×3).
  Ảnh nướng sẵn theo lưới cũ của các sơ đồ này cần nướng lại.

### → Luồng Q (kịch bản)
- `co_ban.txt` `--seed=5`: phòng 2 nay rút **c1_08** (P (5, 24) → vị trí đầu phòng 2 là `88,392`, không còn `136,392` — README dòng 42). `goc_da.txt` chỉ dùng
  c1_01 (không đổi).

### → Trưởng nhóm (tài liệu)
- THIET_KE_MAN §3.7 / 07 §5: chép số `yeu_to_tu_phong` mới và lý do (a)–(c) ở trên; `quai_tu_phong.sua_lua` 7. 03 §3.1: c1_07 đổi tên **Bãi Ghe Lật**
  (Vũng Triều cũ bỏ — trùng cơ chế c1_04); cấp: c1_04, c1_07, c1_08 = 1; c1_02, c1_03, c1_05, c1_06 = 2; c1_09 = 3.

## Từ luồng D2 (Hình HD: phòng, đạo cụ, UI, biểu tượng) — sửa sau review chéo M1 Khắc gỗ, 19/10/2026

Sửa theo `bao-cao/2026-10-18-m1-review-chua-sua.md` (13 mục cho D2). Nướng lại cả 12 sơ đồ (`kgd_phong.py --ep`, 10–19 s/phòng), sinh lại
`vat_the/`, `--import`, dựng lại ảnh so mockup. `run_tests.gd` lúc D2 xong: **300 test, 24.683 kiểm tra, 0 lỗi** (thêm 3 test mới).
`kiem_mau.py` ĐẠT ở **cả hai luật** (`--de00-thuan` lần đầu ĐẠT: nền phòng giờ được quét thật, min ΔE00 thuần của nền 25,5).

Đã sửa:
1. **Cửa bị dải vách hàng 0 che nửa trên**: khung cửa (`phong.json › cua.vung` = ±32 × [−23, 24] px logic quanh giữa 3 ô `D`) bị loại khỏi mọi
   mảnh xếp theo y; nền in hốc cổng tối + 3 bậc đá sau cửa; hai cột chim Lạc dời ra ngoài khung cửa; quầng nghệ → vòng chấm in. Luật lớp:
   **`cua.y_sap = 17`** (trên mảnh hàng 0, y_sap 16) — `kgd_xem.py` đã theo. Test mới `test_cua_khong_bi_che` (0 pixel `dao_cu.png` trong khung cửa).
2. **Hình lệch ô va chạm**: nguyên nhân là mã chết — nhánh `thach_nhu` cụm > 2 ô đứng SAU nhánh `thach_nhu` trả về sớm, nên cụm nào cũng chỉ còn
   măng đá mảnh. Nay `_thach_nhu` luôn có đế khối 3/4 phủ đúng ô `#` rồi mới mọc măng; `coc_da` thu chân ít hơn; cột đèn Miếu có bệ đá.
   Bộ nướng đo trên chính mặt nạ đã in → `phong.json › chan_phu`; test mới `test_hinh_khop_o_chan`: cụm `#` trong phòng ≥ 70% (đo được
   82–100%), ô vách mép lộ ra vùng chơi ≥ 50% (68–100%).
3. **Voronoi vạch thẳng cắt phòng** (`kgd_canh.in_san_da`): bỏ ô có đỉnh ngoài khung điểm hoặc diện tích > 2,2 ô chuẩn. c1_05, `chung_mieu` sạch.
4. `dong[].anh` = **`vat_the/bong_ngu_tinh.png`** (trước: `vat_the_hd/...` không tồn tại). Test `test_diem_nhan_va_dong`: mọi `anh` nạp được.
5. **Nền cũ so với sơ đồ**: `phong.json › so_do` {luoi, diem_nhan} chép lúc nướng; `test_moi_so_do_co_nen` so với `assets/data/phong/*.json` → đỏ kèm
   lệnh "chạy `kgd_phong.py <id>`". c1_09 nướng theo lưới hiện tại (khe chéo (5,20)→(4,21) đã khớp). Khi nướng xoá lớp không còn dùng (+ `.import`);
   test: mọi ảnh trong thư mục phòng phải được `phong.json` dùng (c1_07 hết `trieu*.png` sót).
6. **JPEG gợn màu sát lõi đạn**: nền nay là **`nen.png` bảng 256 màu** (median cut, không hoà sắc — soi 100% không khác JPEG); từng màu của bảng
   qua luật màu đạn (ΔE00 thuần + sàn ΔE76, cả sau Ác Mộng, tách nền), vi phạm thì in đậm về mực (`kgd_phong.bang_giu_cach_dan`; lượt này 0 màu
   phải sửa). `kiem_mau` đọc PNG nên nền đã được quét — không cần đổi `kiem_mau.py` (mục D bên dưới chỉ là phòng xa).
7. **Dung lượng / VRAM**: `truoc.png`, `trieu.png`, `trieu_bot.png` cắt theo hộp bao (góc ở `truoc_goc`, `trieu_goc`, px logic phòng). Ước tính
   VRAM (Lossless + mipmap, `phong.json › vram_mb`): c1_01 **68 → 19,5 MB**, mọi phòng 15,5–20,9 MB (nền RGB8 12,1 MB là phần lớn). `.ctex` cả 12 phòng
   42,2 MB (nền 2,9 MB/phòng so với 4,7 MB của `nen.jpg` cũ); nguồn 2,3–2,8 MB/phòng.
8. **Màn trận dưới mockup**: vách mép nay là khối mực đặc, mép **lởm chởm** (mảnh đẽo gãy góc + nhô thụt theo seed, lùi 0,75–9 px logic trong ô `#`,
   ô vách nhô lùi ít hơn), nét đục ngang trắng dày gần mép thưa dần như mockup, **răng cưa Đông Sơn** dọc mép gần vùng chơi; gạch chéo sáng chỉ còn
   ở lề ngoài màn. Lá dừa đặt theo khung nhìn thật: sống lá dọc vách ở hàng 21–25, tàu ngang chĩa vào chỗ vách dày ≥ 2 ô, khe giấy quanh lá để đọc
   được trên vách mực → `truoc_thay` (tỉ lệ lọt khung 270 × 480) **0 – 14% → 59 – 79%**, test ≥ 30%. Sàn thêm chi tiết thưa, mực ≤ 0,3 (mảnh vỏ sò,
   sỏi, vết chân chim, rãnh gió, cỏ biển sát vách). Sơ đồ không có điểm nhấn chính → bộ nướng tự sinh (`diem_nhan_tu_sinh`): c0_huong_dan được
   cột đá biển lớn khắc sóng trên tảng 2 × 2 + vết răng Ngư Tinh trên cát.
9. Ảnh bằng chứng dựng lại từ asset hiện tại (`tools/out/kgd_so_sanh_tran.png`, `kgd_tran_c1_01(_33).png`, `kgd_so_sanh_the.png`, `kgd_the(_33).png`);
   `tat_ca.py --chi=D2` nay tự chạy `kgd_xem.sinh_xem()` cuối `NHOM_D2` (ảnh không còn cũ hơn asset).
10. `vat_the/luoi.png` hàng rách: lỗ cắt mép cứng + đầu sợi tua bằng nét mực (bỏ mảng mờ). Cửa khung `mo`, hang `vach_da_lo`, mặt đế thạch nhũ, sàn tro:
    bỏ màu ngoài bảng (`#0E0B09`, `#0B0907`, `#8E8270`, `#B9AE98`) → MỰC / GIẤY Ố.
11. Bếp lửa trên vách đặt trong dải thấy được (x ∈ [−6, 10] hoặc [246, 262] px logic, chỉ chỗ mặt vách đặc cả bề ngang); quầng mịn quanh bếp →
    vòng chấm nghệ in; tối mép giấy hai góc dưới → gạch mực chéo (in được), chỉ ngoài vùng chơi.
13. Mảnh `dao_cu.png` cắt từ chính `nen.png` đã lưu (trùng từng pixel, hết vệt mép); `kg_khung.giu_cach_dan` cho `dao_cu`, `truoc`, `trieu*`.

Bác / để lại (lý do):
- Mục 2 cách đo "≥ 70% pixel tối hoặc có gạch": không dùng — khối 3/4 đúng kiểu có mặt trên là giấy sáng (chỉ mặt trước là mực), nên phép đo theo
  độ tối sẽ đánh trượt chính khối đúng. Thay bằng đo phủ trên mặt nạ đã in (`chan_phu`), cùng ngưỡng 70%.
- Mục 12 (UI ×4 khi F chưa nối): không đổi lại tên tờ (đổi tên sẽ phá việc nối HD của F đang chờ và phải giữ hai bộ tờ). Đã thêm test hợp đồng
  trong `test_giao_dien_hd`: cỡ hiển thị `khung_px × ti_le` = 32 × 32 (biểu tượng kỹ năng, Hồi máu), 24 × 24 (nút nhỏ). Phần sửa thật là của F (dưới).
- Mục 8 chưa bằng hẳn mockup ở một điểm ngoài tầm hình: phần lớn sơ đồ có vách mép đúng 1 ô, nên trong khung 270 chỉ lộ ≈ 19 px logic vách mỗi bên
  (mockup ≈ 25 và có lá dừa đè lên góc cát — luật "lớp trước không che vùng chơi" cấm). Đề nghị G (dưới). Mời Q chấm (dưới).

### → Luồng F (`world_view.gd`, `ui_kit.gd`, `hud.gd`) — hợp đồng `nen_phong/<id>/phong.json` đổi
1. Nền: đọc tên từ **`meta["nen"]`** (= `"nen.png"`; `nen.jpg` đã xoá). Gốc vẫn `goc` (−24, −64), scale 0,25.
2. `truoc.png` đặt tại **`truoc_goc`**, `trieu.png` + `trieu_bot.png` tại **`trieu_goc`** (px logic so với góc phòng, đã cắt theo hộp bao) — không
   còn cùng gốc với nền.
3. Cửa trống đồng: dùng `meta["cua"]` {`x`, `y` = 16, **`y_sap` = 17**, `vung`}: khoá xếp theo y của cửa là 17 (trên mảnh hàng 0) — đừng dùng 16.
4. `dong[].anh` = `vat_the/bong_ngu_tinh.png`. `lua[]` (bếp, đèn Miếu) đổi vị trí — đọc lại từ phong.json.
5. **Ưu tiên**: mục F.7 (D2 19/10) — `UiKit.cell` / HUD phải vẽ `khung_px × ti_le` (0,25). Hiện chạy game thật đồng tiền + nút ≡ to gấp 4, biểu tượng
   kỹ năng sẽ là ô 128. Test hợp đồng phía D2 đã có; đề nghị F thêm test cỡ node thật trong `test_giao_dien_m1.gd`.
6. Nạp trước phòng kế bằng `ResourceLoader.load_threaded_request` (nền 1216 × 2496 — tránh khựng lúc chuyển phòng trên Pixel 3); chỉ giữ phòng hiện
   tại + kế tiếp (HUONG §11).

### → Luồng A / M (đóng gói mobile)
- Số đo để quyết chế độ nén `nen_phong/*/nen.png`: Lossless + mipmap hiện tại 12,1 MB VRAM/nền, `.ctex` 2,9 MB; cả phòng 15,5–20,9 MB VRAM.
  VRAM nén ETC2/ASTC giảm nền còn ~4 MB nhưng đổi màu (không qua được `kiem_mau` trên file nguồn) — nếu bật, cần đo lại màu đạn trên ảnh đã nén.

### → Luồng D (`tools/kiem_mau.py`, `assets/README.md` mục kết quả kiểm màu)
- Nền phòng nay là PNG nên đã được `kiem_mau` quét — không bắt buộc sửa. Phòng xa: cho `mau_trong_thu_muc` đọc thêm `.jpg`/`.webp` (nếu sau này
  có tờ JPEG thì không lọt).
- Câu "ΔE00 thuần: KHÔNG ĐẠT chỉ vì `nen_phong/*/dao_cu.png`, `trieu.png` của D2" trong README (mục kiểm màu của D) đã hết đúng: `--de00-thuan` ĐẠT.

### → Luồng G (phòng)
- `c0_huong_dan` chưa có `diem_nhan` — bộ nướng tạm tự sinh (`cot_da_lon` trên tảng (7,12) 2 × 2 + `vet_rang` (4,4) 4 × 3). Muốn khác thì ghi
  `diem_nhan` vào sơ đồ (≥ 8 ô theo 06 §0.3).
- Đổi sơ đồ xong **phải** chạy `python3 tools/sinh_hinh/kgd_phong.py <id>` (test `test_moi_so_do_co_nen` nay đỏ khi nền cũ hơn lưới).
- Gợi ý hình bóng phòng: vài hàng vách mép dày 2–3 ô (mũi đá nhô, bậc) cho vách đọc được ở 33% như mockup và cho lá dừa chỗ thò vào.

### → Luồng Q
- Chấm so mockup (100% và 33%): `tools/out/kgd_so_sanh_tran.png`, `kgd_tran_c1_01.png` (+ `_33`), `kgd_so_sanh_the.png`; từng phòng
  `assets/nen_phong/<id>/nen.png` (+ `dao_cu.png`, `truoc.png` tại `truoc_goc`). D2 tự chấm: cửa, vách, lá đạt; độ dày vách còn kém (mục G).

### → Trưởng nhóm (tài liệu)
- 06 §0.3 / 07 §4: nền phòng là PNG bảng 256 màu (không JPEG); lớp trước / triều cắt theo hộp bao có gốc riêng; cửa trống đồng vẽ trên mảnh hàng 0
  (`y_sap` 17); "mỗi phòng một điểm nhấn" — sơ đồ thiếu thì bộ nướng tự sinh theo seed.

## Từ luồng E (Âm thanh) — M1 Khắc gỗ & thiết kế màn mới, 19/10/2026

Đã có (sinh bằng `python3 tools/sinh_am/tat_ca.py`, kiểm `python3 tools/sinh_am/kiem_am.py` → 0 lỗi; danh sách + số đo: `assets/am/README.md`):
- **14 hiệu ứng mới, nhóm `m1_vat_the`** (luật trong `danh_sach.json`, AmThanh tự phát theo sự kiện lõi của luồng A — không ai phải gọi tay):
  `prop_hit` → `sfx_vo_go` (cộc gốm; vò dầu trầm hơn; đạn **địch** đập vò nhỏ hơn 3–4 dB) · `prop_broken` vo/vo_dau → `sfx_vo_vo` (sành vỡ + mảnh
  lách cách), luoi → `sfx_luoi_rach` (dây gai đứt) · `prop_ignited` → `sfx_dau_chay` (xèo đúng 0,6 s, dâng tới lúc nổ; `sfx_bao_truoc` của vòng
  đỏ vẫn kêu) · `prop_exploded` → `sfx_vo_dau_no` (ầm — phừng, ưu tiên 3, nhạc nhường −4 dB 0,5 s); `enemy_hit.source = "vo_dau"` **im** (tiếng
  nổ đã phủ, quái chết vẫn kêu) · `tide_changed` bao_truoc / dang / kho → `sfx_trieu_bao` / `sfx_trieu_dang` / `sfx_trieu_rut` (nhỏ, −9…−12 dBFS)
  · `clam_changed` mo → `sfx_so_mo`, `clam_pearl` → `sfx_so_ngoc` · `sfx_nhu_vang` (nhũ vàng).
- **Tự suy từ trạng thái World** (audio.gd `_process`, như suy đòn trùm): `player_waded` — Long Quân đi trong ô `grid.is_shallow` (`,` / `t` dâng)
  mỗi 20 px (`danh_sach.loi_nuoc.buoc_px`) → `sfx_loi_nuoc` (bước đầu xuống nước to hơn; đứng yên khi triều dâng dưới chân / Hóa Rồng: im) ·
  `enemy_crashed` — quái vừa `enemy_dash` mà `stun_steps > 0` (đâm vật chặn) → ô trước mặt `Grid.TILE_NAMES`: `coc` → `sfx_coc` (cốc gỗ + kẽo
  kẹt + rắc — "dụ Cá Kiếm húc cọc" có tiếng thưởng), `nuoc_sau` → nước quất, còn lại → `sfx_dam_da`. Choáng do kỹ năng (`status_applied choang`) không tính.
- **Giao diện giấy + mực** (06 §0): `sfx_the_lat` = lật tờ giấy dó (sột + phạch, không còn tiếng nhựa); `sfx_chon_the` = **đóng triện son** (con dấu
  gỗ ấn xuống giấy + nhấc lên). Cùng id cũ → `card_pick.gd` / `shrine_pick.gd` không phải sửa.
- **Nhũ vàng** (06 §0 "khoảnh khắc đã"): cơ chế mới `kem` (tiếng kèm cùng khung) trong danh sách: `sfx_hoa_rong` + nhũ −1 dB, `sfx_ky_nang_than`
  (Thần / Song Kỹ / Thần khí) + nhũ −4 dB; lật thẻ Thần (`play_card_flip("than")`) = lật giấy + trống đồng + nhũ −6 dB. Thẻ Thường/Quý, Long Khí đầy: không nhũ.
- Mật độ đo (DemoPilot bất tử, 4 seed × 4 phút, phòng 1–14): `sfx_vo_go` ≈ 10/phút, `sfx_vo_vo` 2,5, triều mỗi loại ≈ 0,8, `sfx_dam_da` 0,4,
  `sfx_loi_nuoc` 1,3 (DemoPilot ít lội), vò dầu nổ 0,1 — không tiếng mới nào thành nền ồn. Dung lượng hiệu ứng 4,96 / 6 MB.
- Test: `tests/test_am_thanh.gd` (+`test_luat_vat_the`, `test_tu_suy_vat_the`), `tests/cay_am_thanh.gd` (lội nước, húc đá/cọc trên World thật,
  Hóa Rồng kèm nhũ, thẻ Thần đủ lớp) — `-- --loc=test_am_thanh` 0 lỗi của E (test_giao_dien lỗi biên dịch là của F đang sửa: `GuardView`, `_popup`).

### → Luồng B (`src/core/ai/huc.gd`) — tùy chọn, không chặn
- Muốn chính xác hơn phần tự suy: trong `_end_dash(enemy, hit_wall = true)` phát
  `world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "dam", "tile": Grid.TILE_NAMES[<ô chặn>]})`.
  Luật đã sẵn (`dam` + `tile: "coc"` → `sfx_coc`, `dam` → `sfx_dam_da`); thấy sự kiện này một lần thì AmThanh **thôi suy** (không phát đôi).
  Hành vi hiện tại cần giữ để phần suy đúng: lúc húc `anim = "attack"`, đâm → `stun_steps > 0` + `facing = hướng húc`.

### → Luồng A
- Không cần sửa gì. Hợp đồng chuỗi E đang khớp (đổi thì báo E): `prop_hit.kind/side`, `prop_broken.kind` (`vo`/`vo_dau`/`luoi`),
  `tide_changed.state` (`bao_truoc`/`dang`/`kho` — chỉ phát lúc **đổi** pha, không phát lúc dựng phòng), `clam_changed.state` (`mo`), `Grid.TILE_NAMES`,
  `grid.is_shallow`, `Player.State.DRAGON/DEAD`, `enemy_hit.source = "vo_dau"`.

### → Luồng F
- Không phải sửa. Lật thẻ Thần nay phát 3 tiếng (thêm nhũ) — vẫn chỉ gọi `AmThanh.play_card_flip(bac)`. Khi thêm chỗ "đóng triện" khác (màn kết
  quả, bảng Miếu) dùng `UiKit.ui_sound(self, "sfx_chon_the")`. Nút thường vẫn `sfx_ui_cham` (mõ nhỏ — gỗ, hợp ván khắc).

### → Luồng Q (chơi thử, loa MacBook / điện thoại)
Chấm thêm: (a) vò dầu: xèo 0,6 s nối liền tiếng nổ, nổ dây chuyền 2–3 vò không rè; (b) nấp sau vò khi Tôm Binh bắn: tiếng cộc không lấn tiếng trận;
(c) c1_01 / c1_m* có `t`: tiếng triều (bọt → ào → rút) có quá thưa/quá dày không (14 s một vòng); (d) lội `,`: bì bõm có khớp nhịp chân chạy không
(20 px/bước — sai thì báo E đổi `LOI_NUOC.buoc_px`); (e) dụ Cá Kiếm húc cọc (c1_02/c1_05/c1_06/c1_09, phòng 6+): nghe ra "cốc + kẽo kẹt" khác tiếng
đâm đá; (f) Hóa Rồng / thẻ Thần: lớp nhũ lấp lánh nghe ra mà không chói; (g) lật thẻ giấy + đóng triện có hợp hình Khắc gỗ không.

### → Trưởng nhóm (tài liệu)
1. 06 §0 dòng "Âm thanh (§7) không đổi" → đề nghị: "§7 giữ nhạc cụ và luật trộn; giao diện đổi sang giấy/mực (lật giấy dó, đóng triện son) và có lớp
   **nhũ vàng** kèm đúng các khoảnh khắc in nhũ (Hóa Rồng, kỹ năng Thần/Song Kỹ, thẻ Thần)."
2. 06 §7.3 thêm 14 id `m1_vat_the` (bảng trong `assets/am/README.md`) + 2 sự kiện tự suy (`player_waded`, `enemy_crashed`). THIET_KE_MAN §3.4 ghi
   "cọc đáy không phá được" nên E làm tiếng **húc trúng cọc** (cốc + kẽo kẹt; lớp "rắc" đã bỏ 19/10 để không nghe như gãy), không có "cọc gãy" thật.

## Từ luồng B (Quái và trùm) — M1 Khắc gỗ: AI quái sang NavField + vật tương tác, sửa review chéo, 19/10/2026

Đã làm (`run_tests.gd` lúc B xong: **317 test, 25.008 kiểm tra, 0 lỗi**):
- **Một trường dòng duy nhất**: mọi AI quái đi qua `world.nav` (NavField của A). `AIKit` mới: `nav_dir(world, from, target, flying, r, force_flow, rush)`,
  `chase_step(..., force_flow, rush)`, `shoot_spot_dir(world, enemy, ô_đích, gần, xa)`. Đã xóa BFS riêng của B (`_flow_field`, `_nav_mask`, `_mask_cache`,
  `_flow_cache`, `walk_clear`) → lỗ hổng băm 32 bit của `_flow_cache` (review B) hết theo.
  - Đi bộ thường (Tôm Binh, Cua Đá, Ốc Mượn Hồn): lối tắt thẳng chỉ qua ô chi phí ≤ chậm, còn lại theo trường → **tránh gai**; hướng phụ (lệch ±45°/±90°,
    lùi, đi ngang) không bước từ sàn lên gai (`move_first_free(..., safe_from)`).
  - Lao/húc (Ốc Con, Cá Kiếm lúc tiến): `rush` — thấy thẳng qua mọi ô đi được (kể cả gai, lưới) thì lao thẳng; bị đá/hồ/cọc che thì theo trường.
  - Bay (Sứa Lửa; Thuồng Luồng lúc lặn/về mép): trường bay.
  - Tôm Binh bị che: tới ô gần nhất có đường bắn ở 64–120 px (trường đa nguồn, THIET_KE_MAN §7.3); ô người chơi làm đích lấy mỗi 30 bước (cùng nhịp
    cho mọi Tôm Binh → dùng chung một trường); hướng tiến tính lại mỗi 6 bước / khi sang ô / đổi đường bắn / không đi được (giữ ngân sách bước).
  - `AIKit.move_circle_fast` coi `NET`, `TIDE` là ô nhanh (như `Grid._box_clear`).
- **Vật tương tác** (đúng ma trận §3.3–§3.4 — luật nằm ở lõi, AI tôn trọng): lưới chậm 40% quái đi bộ (bay không), nước nông chương 1 không chậm
  (`quai_cham` 0), cọc chặn đi bộ / không chặn bay, đạn; vò dầu nổ trúng 5 quái + Ốc Con (60), trùm miễn; đạn quái làm vỡ vò dầu và tự dính nổ.
- **Cá Kiếm** (review B "huc" + A→B.2): `enemy.contact_attack = "huc"` lúc húc, `"cham"` khi xong (mo_phong: "Bị trúng bởi … ca_kiem:huc 54");
  đâm tường/cọc/vò/hồ → `Status.apply_stun(world, enemy, 0,8)` (phát `status_applied choang`) + `enemy_action {action: "dam", tile}` (mục E→B).
- **Thuồng Luồng**: 3 mục review (bóng tới góc xa, thân xếp lại trong hồ trước khi bật hitbox, vòng bơi `RING_OUT` 6 px cho chạm sát mép) đã có trong
  code + test từ trước (`test_don_b_bong_toi_goc_xa_nhat`, `test_boi_quanh_mep_ho_va_khong_ket`, `test_cham_than_sat_mep_ho`) — xác nhận lại đạt trên
  `c1_phu` mới của G. Quạt đòn C dùng `Telegraph.fan` của lõi (đã xóa `AIKit.fan_telegraph`). Sứa Lửa giữ khung nổ 0,2 s (`ra_don`) — đã có.
- Test mới `tests/test_ai_vat_the.gd` (10): tránh gai / lao qua gai, hướng phụ không lên gai, vò dầu nổ mọi quái + trùm miễn, đạn quái nổ vò, lưới +
  nước nông, cọc (đi bộ vòng khe, bay qua, đạn qua), Cá Kiếm húc cọc (choáng, `status_applied`, `enemy_action dam/coc`, id đòn huc/cham), Tôm Binh tìm
  chỗ bắn, Tôm Binh ngắm được trên 9 sơ đồ × 2 đích × 3 điểm hiện, tất định trên 5 sơ đồ có vật (gai bật, xóa đệm giữa chừng). `test_ai_dieu_huong.gd`:
  test `nav_dir` thay test BFS cũ; sơ đồ thử dựng cả Props (lưới chậm, triều); người chơi thử không tự bắn nữa (`pacify` sau `reset_for_room`).
- Đo: `tools/do_quai_ket.gd` nav 0/9.124 cặp kẹt (aikit 0 — nay cùng NavField, thẳng 20,4%). `mo_phong --lan=100 --seed=1 --bot=trung_binh
  --ho-so=res://tests/ho_so/trong.json --dung-phong=11 --kiem-phat-lai`: phát lại khớp 100/100, **quái kẹt 3/4.877 = 0,06% (tổng 2 s)**, qua phòng 10
  53%, Thuồng Luồng hạ trung vị 43,3 s, `lan_troi` trúng 49 lần. `--bot=hoan_hao --luyen-trum` 20 seed Thường + 20 Ác Mộng: 0 trúng.
  `test_dan_khong_xuyen_tuong` (9 sơ đồ + c1_phu) đạt. `do_hieu_nang`: TB 391–429 µs (bản HEAD cùng máy, đo xen kẽ: 345–374) → ĐẠT; p99 ≈ 1 ms.
- `tools/phat_lai.gd -- --ghi-lai`: `m0b_c1.json` `8a6a04e1…`, `m1_c1.json` `5de2c686…`, 3 lần khớp.

### → Luồng A (lõi)
1. **Bật gai với quái**: B không đặt `vat_the.gai.bat_quai` = 1 vì `test_core_vat_the::test_gai_voi_quai_tat_mac_dinh` (file của A) khẳng định đang tắt →
   bật là đỏ test. AI đã sẵn sàng; A đổi data + test cùng lúc, bỏ dòng "đang tắt" ở 07 §5/§8, API §14–§16, `props.gd`, `_ghi_chu` của `vat_the.json`,
   rồi `--ghi-lai`. Hành vi bật đã có test phía B (`test_ai_vat_the` đặt `props.spike_enemy_on = true`).
2. `tools/do_quai_ket.gd` cột `aikit`: `AIKit.chase_dir(grid, …)` / `AIKit.clear_nav_cache()` nay chỉ là lớp mỏng cho công cụ (NavField riêng) — cột
   `aikit` = cột `nav`. A gỡ cột thì báo B xóa hai hàm đó.
3. API.md §2 (dòng `AIKit`) / §15 ("Chưa có quái nào gọi") cần ghi: AI quái gọi `AIKit.nav_dir` / `chase_step` / `shoot_spot_dir` (trên `world.nav`);
   `telegraph.gd` dòng 52 nhắc `AIKit.fan_telegraph` (đã xóa).
4. Hiệu năng NavField: đo trên máy này (load ≈ 2,5) `field()` dựng lại ≈ 0,6–0,9 ms (gồm `_sync`), `field_multi` ≈ 0,37 ms — cao hơn 50–100 µs ghi ở
   API; mỗi lần người chơi sang ô mới mà quái bị che là một lần dựng → p99 `do_hieu_nang` ≈ 1 ms (HEAD 0,5–0,6 ms). Gợi ý: bỏ `match` trong vòng 4 hướng
   của `_build`, cấp sẵn `node_cell/node_next` (resize thay vì append), đệm `costs` theo `version`.

### → Luồng C (cân bằng, bot)
- Quái đi bộ nay vòng qua gai / lưới theo trường, Tôm Binh chủ động tìm chỗ bắn (trước: lách ngang) — đo lại bảng cân bằng. Số B đo (100 lượt, seed 1):
  qua phòng 10 **53%**, Thuồng Luồng trung vị **43,3 s** (02 §13 45–75 s — đề nghị máu +5–10% của C vẫn chờ trưởng thiết kế), quái kẹt 0,06%.
- Khi A bật gai với quái: c1_02, c1_05, c1_06 sẽ dễ hơn một chút (Ốc Con, Cá Kiếm lao qua gai mất máu) — đo lại.

### → Luồng E (âm thanh)
- Đã làm mục E→B: `_end_dash` khi đâm phát `enemy_action {uid, kind, action: "dam", tile: Grid.TILE_NAMES[ô chặn trước mặt]}` (`coc`, `tuong`, `nuoc_sau`,
  `vo`, `vo_dau`, `so`, `cua`…) cùng bước với choáng; lúc húc vẫn `anim = "attack"`, đâm → `stun_steps > 0`, `facing` = hướng húc.

### → Luồng F (view)
- Chạm thân của Cá Kiếm lúc húc nay `player_hit.attack = "huc"` (khóa `don.huc` cho "Bị hạ bởi: Cá Kiếm (húc)"); ngoài lúc húc vẫn `"cham"`.
- Cá Kiếm đâm vật chặn có `status_applied {status: "choang"}` → view có thể vẽ sao choáng như choáng do kỹ năng.

### → Luồng Q (kiểm thử)
- Lọc: `-- --loc=test_ai_vat_the`, `-- --loc=test_ai_dieu_huong`. Kịch bản chơi thử gợi ý: dụ Cá Kiếm húc cọc ở c1_09 (choáng 0,8 s, tiếng cọc), đứng sau
  dải gai c1_06 xem Cua Đá vòng còn Ốc Con lao qua, nấp sau vò ở c1_03 xem Tôm Binh đi vòng tìm chỗ bắn.

### → Trưởng thiết kế (chỗ tài liệu không cho số, B tự đặt)
1. Cá Kiếm **lúc tiến** (không chỉ lúc húc) cũng đi thẳng qua gai/lưới khi thấy thẳng — để "dụ vào gai" (§3.4) làm được cả khi nó chưa húc.
2. Tôm Binh lấy lại ô người chơi làm đích "chỗ bắn" mỗi 0,5 s; hướng tiến tính lại mỗi 0,1 s; ô đứng bắn không được là gai.
3. Quái đi bộ không chủ động bước lên gai bằng hướng phụ; bị đẩy lùi (đạn ta) lên gai thì vẫn dính (luật lõi).

## Từ luồng E (Âm thanh) — sửa review chéo âm M1, 19/10/2026
- **Bỏ phần tự suy `enemy_crashed`** (`_dashers`, `_tick_dashers`, `crash_tile`): B đã tự phát `enemy_action "dam"` + `tile` trong `huc._end_dash`, còn
  đường suy là code chết (`Status.apply_stun` phát `status_applied choang` cùng bước → quái bị bỏ theo dõi trước khi kịp suy). Nguồn duy nhất giờ là
  `enemy_action {action: "dam", tile}`: `coc` → `sfx_coc`, `nuoc_sau` → `sfx_rong_trung` (nước quất, trước đây sai thành rầm đá), còn lại → `sfx_dam_da`.
  Mục "→ Luồng B" cũ (tùy chọn `dam`) đã xong; mục "→ Trưởng nhóm" 2. nay chỉ còn 1 sự kiện tự suy mới (`player_waded`).
- **Tiếng kèm theo bus tiếng chính**: nhũ vàng của `sfx_ky_nang_than` và lật thẻ Thần (`play_card_flip`) phát ở bus GiaoDien; của Hóa Rồng ở HieuUng.
  `AmThanh.play(id, db, pitch, bus_override)` có thêm tham số thứ tư (tùy chọn) — F không phải sửa gì.
- **Đòn làm vỡ vò im**: luật im `prop_hit {hp: 0}` — chỉ còn tiếng vỡ (+ ngòi/vòng đỏ với vò dầu), không "cộc" chồng.
- Test: `test_am_thanh` (luật `dam` cho coc/nuoc_sau/tuong/cua, `prop_hit` hp 0 im), `cay_am_thanh` (`dam` qua `handle_run_event` với World thật; nhũ vàng
  ở đúng bus). `run_tests` 317 test, 0 lỗi.

### → Luồng Q
- Chấm (e) cũ thêm: Cá Kiếm húc lao xuống mép nước sâu `~` phải nghe "nước quất", không phải "rầm đá".

## Từ luồng B (Quái và trùm) — sửa review chéo lượt 2 (gai, Cá Kiếm choáng, tài liệu, hiệu năng), 19/10/2026

Đã sửa (`run_tests.gd` **318 test, 25.019 kiểm tra, 0 lỗi**; `phat_lai.gd` không cần `--ghi-lai`: `m0b_c1.json` `8a6a04e1…`, `m1_c1.json` `5de2c686…`
khớp 3/3):
- **Cá Kiếm bị Choáng (kỹ năng) giữa lúc HUC**: `huc.gd` `tick` — `resumed` (World vừa bỏ lượt AI) trong HUC → `_end_dash(…, false)`: về TIEN, nghỉ
  `nghi` 1,5 s, `dash_left` = 0, `contact_attack` = "cham"; không húc tiếp phần còn lại khi vạch đã hết hạn (lần húc sau ngắm lại, vạch mới 0,6 s).
  Test `test_ai_quai::test_ca_kiem_bi_choang_giua_luc_huc_thi_dung_huc` (đỏ 5 kiểm tra nếu bỏ sửa).

Đo trước cho việc bật gai với quái (bản sao project trong scratchpad, chỉ đổi `vat_the.gai.bat_quai` = 1; **không** đổi file trong repo):
- `mo_phong --lan=100 --seed=1 --bot=trung_binh --ho-so=res://tests/ho_so/trong.json --dung-phong=11 --kiem-phat-lai`, tắt → bật:
  phát lại khớp 100/100 → 100/100; quái kẹt 3/4.877 (0,06%) → 3/4.896 (0,06%, tổng 2 s); qua phòng 10 53% → 54%; Thuồng Luồng trung vị 43,3 → 43,5 s;
  11/100 seed đổi diễn biến. Theo sơ đồ (máu mất TB · chết): c1_02 −13,4 · 6,1% → −13,4 · 6,0%; c1_05 −8,0 · 2,0% → −8,2 · 2,0%;
  c1_06 −11,3 · 6,5% → −11,2 · 4,8%. Kết luận: bật gai không làm quái kẹt, chỉ dễ hơn rất ít (quái đi bộ tránh gai; Ốc Con / Cá Kiếm lao qua mới dính).
- `run_tests.gd` khi bật: chỉ đỏ `test_core_vat_the::test_gai_voi_quai_tat_mac_dinh` (2) + `test_core_replay` (bản ghi `m1_c1.json` cần `--ghi-lai`).

### → Luồng A (lõi) — nhắc lại, kèm số đo
1. **Bật gai với quái** (THIET_KE_MAN §3.4): đổi cùng lúc `assets/data/vat_the.json` `gai.bat_quai` = 1 (+ `_ghi_chu`), `test_gai_voi_quai_tat_mac_dinh` → "bật mặc
   định", bỏ dòng "đang tắt / AI chưa gọi NavField" ở `props.gd` đầu file, 07 §5/§8, API §14–§16, rồi `tools/phat_lai.gd -- --ghi-lai`. B **không** tự làm:
   `vat_the.json` không thuộc B (08 §2: lược đồ `data/` của A, số của G/C) và test là của A — review chéo cũng chốt "A phải ủy quyền rõ cho B sửa test".
   Số đo ở trên cho thấy đã an toàn để bật. Bật xong báo B/C: B chạy lại `mo_phong` trên bản thật để chốt.
2. **Chạm thân lúc Cá Kiếm đang đứng choáng giữa húc**: World bỏ hẳn lượt AI khi `stun_steps > 0` nên suốt thời gian choáng `contact_attack` vẫn là "huc"
   ("Bị hạ bởi: Cá Kiếm (húc)" khi người chơi chạm con cá đang đứng choáng). AI không có móc nào chạy trong lúc choáng → đề nghị A thêm một dòng ở nhánh
   `if stunned:` của `World` (cạnh `e.anim = "stun"`): `e.contact_attack = "cham"` (đúng cho mọi quái: đứng choáng thì chỉ là chạm). B đã lo phần sau choáng.
3. Tài liệu cũ so với code B (review chéo lượt 2): API §2 dòng `AIKit` (thêm `nav_dir`, `chase_step(…, force_flow, rush)`, `shoot_spot_dir`; bỏ
   `fan_telegraph`), API §15 ("Chưa có quái nào gọi" → AI quái gọi qua `AIKit` trên `world.nav`), 07 §8 dòng 252 ("BFS không trọng số AIKit.chase_dir" → NavField
   Dial có trọng số), 07 §5 dòng 177, `telegraph.gd` dòng 52 (nhắc `AIKit.fan_telegraph` đã xóa → `Telegraph.fan`). A gỡ cột `aikit` của
   `tools/do_quai_ket.gd` thì báo B: B xóa `AIKit.chase_dir` / `clear_nav_cache` (test tất định đổi sang `world.nav.invalidate()` + xóa `_spot_key`).
4. Hiệu năng NavField (review đo TB 404/430 µs, p99 ≈ 1 ms, max ≈ 2,3 ms khi tải ≈ 6): nằm ở `NavField._build` (A). Phía B đã tối thiểu: `dir_toward` chỉ dựng
   `field()` khi **không** thấy thẳng (lối tắt `clear_line` chạy trước), Tôm Binh dùng chung một `field_multi` mỗi 30 bước. B **không** giãn nhịp dựng
   trường theo 15 bước (THIET_KE_MAN §7.3) phía AI: đổi diễn biến + quái đi theo trường cũ tới 0,25 s sau khi người chơi đổi ô — nên tối ưu `_build` trước
   (bỏ `match` trong vòng 4 hướng, cấp sẵn `node_cell`/`node_next`, bỏ mảng `order` tạm mỗi thùng) rồi đo lại `do_hieu_nang` khi tải < 4.

### → Luồng C (cân bằng)
- Số "gai bật" ở trên là số trước; khi A bật thật thì đo lại bảng c1_02/c1_05/c1_06 (chênh dự kiến ≤ 2 điểm %).


## Từ luồng F (View HD, cảm giác đánh, giao diện) — M1 Khắc gỗ & Mực, 19/10/2026

Đã chuyển toàn bộ lớp hiển thị sang Khắc gỗ & Mực HD (06 §0) bằng asset của D/D2, và sửa hết 10 mục review F ở `2026-10-18-m1-review-chua-sua.md`.
`run_tests.gd` lúc F xong: **318 test, 25.019 kiểm tra, 0 lỗi**. Riêng giao diện có 32 test (thêm 6 test mới). Hiệu năng có vẽ (`--do-hieu-nang`,
cửa sổ 1080 rộng): p99 khung 3,84 ms, **draw call 50** (07 §10: ≤ 60; lần đo đầu là 62, đã giảm). `tools/do_hieu_nang.gd` (A): bước TB 384–400 µs, ĐẠT.
Ảnh soát (đều 1080 rộng, đệm tai thỏ 24): `tools/out/f_so_sanh_tran.png`, `f_so_sanh_the.png` (mockup bên trái, game bên phải; hàng trên 33%,
hàng dưới cắt 100%), `f_tran.png`, `f_trum.png`, `f_the.png`, `f_mieu.png`, `f_tam_dung.png`, `f_ket_qua.png`, `f_bao_truoc.png`, `f_rong.png`,
`f_ho_ve.png`, `f_tinh_anh.png`.

Đã làm:
- **main.gd**: phóng lẻ (`content_scale_size` = màn ÷ min(rộng/270, cao/480), không làm tròn). Cờ mới: `--dem-an-toan=N` giả lập tai thỏ trên Mac,
  `--giay=0` tắt lượt nhân giấy, `--do-hieu-nang --an=Lop1,Lop2` ẩn lớp để tách draw call.
- **WorldView**: đọc `nen_phong/<map_id>/phong.json` để vẽ nền `nen.png` (theo `goc`), lớp triều `trieu`/`trieu_bot` (tại `trieu_goc`, alpha theo
  `props.tide_state`, bọt nhấp trong WARN), lớp trước `truoc.png` (tại `truoc_goc`, nằm trên nhân vật nhưng dưới báo trước/đạn/số). Mảnh `manh[]` xếp
  theo y cùng nhân vật, quái và vật, theo đúng công thức của D2. Mảnh nào không có gì chồng lên thì tắt, vì nó trùng từng pixel với nền; nhờ vậy giảm
  draw call. Vật có trạng thái: vò sành theo hp, khi vỡ thành mảnh dưới đất; vò dầu theo hp, có khung cháy 8 fps, nổ xong để lại vết cháy; sò theo
  `clam_state`/`clam_used`; lưới có mặt nạ láng giềng, xé thì sang hàng rách. Cửa trống đồng đặt tại `cua` với y_sap 17 (đóng → sáng → mở). Có lửa
  `lua[]`, bóng Ngư Tinh cắt theo ô `~`, khói hương, lấp lánh ngọc. Ngọc sò bay về thanh Long Khí. Người chơi và quái đặt gốc ở chân (`chan`/`chan_px`).
  Vòng nghệ dưới chân đọc từ `fx/vong_nguoi_choi.png`. Tinh Anh dùng `khung_px` (px texture) và lọc có mipmap. Dấu trạng thái lấy từ
  `fx/dau_trang_thai.png`. Sơ đồ chưa nướng nền thì quay về tile pixel cũ.
- **PaperOverlay** (`src/view/paper_overlay.gd`, shader viết trong code, CanvasLayer 3): một lượt `blend_mul` cho giấy dó (lốm đốm, hạt, xơ, tối
  mép 10%), đổi sắc theo chương.
- **BulletView**: quad = `khung_px × ti_le`. Đĩa đạn địch vẽ ×1,4 so với hitbox để bằng mockup (hitbox giữ nguyên). Có đuôi theo hướng bay (thêm
  2 MultiMesh). Lao Sắt Nung (`F_SAT_NUNG`) dùng `dan/lao_sat_nung.png`.
- **TelegraphView**: gạch son `fx/gach_son.png` lát lặp, UV xoay theo làn, sọc chạy nhanh dần; viền son nét đứt (lúc chốt thì liền 1,5 px); mũi V
  `mui_huc`; dấu triện "!". Vạch ngắm mềm là nét đứt son mảnh. Vòng vò dầu (`owner 0`) không có "!".
- **FxView**: tờ HD (trúng/chí mạng, mực loang, nổ nghệ, nổ nhũ). Nhũ tối đa 2 cái cùng lúc, scale tối đa 1,8. Test đếm pixel nhũ của `fx/no.png` cho
  thấy ≤ 5% màn. Pool hạt 32 nút, dùng lại nút đã hết đời trước, đếm hạt theo từng nút (review mục 8).
- **GuardView** (mới): vẽ hộ vệ từ `skill_effects.visuals(w)`: rắn nước, chim Lạc (bay/lao), xoáy nước theo `radius/left`, vòng Trống Đồng (review mục 1).
  `skill_proc` tách theo id: Lửa Lan nổ đúng bán kính; Trống Đồng thêm sóng mực; Xoáy Nước không vẽ vòng mỗi nhịp (review mục 3).
- **ChainView**: mảnh ×0,25; tên mảnh rồng theo `meta.chuoi` (lặp `than_sau`); vòng chạm in bằng chấm, không quầng.
- **Số sát thương**: phông `so_vien.ttf` (MSDF) với LabelSettings của D2. Chí mạng đặt trên mộc son như mockup; "Cháy", "Né!", "Độn!" dùng
  `so_vien_vang`. Mỗi quái tối đa 4 số sống, số kế tiếp lệch ngang ±5 px (review mục 9).
- **Juice**: trùm phụ chết chỉ khựng và rung 2 px, không chậm thời gian và không chớp trắng. Bỏ rung khi chí mạng, khi trùm xuất hiện và rung máy
  20 ms ở sóng rồng. Thêm khựng 40 ms + rung 2 px khi vò dầu nổ (review mục 5).
- **HUD** theo mockup_tran: xà mực, `hud_dai.png` (nét đục là lỗ alpha 0, F lót dải giấy phía sau), `thanh.png` (khung 9-slice + ruột), tim, xoáy Long
  Khí, ốc tiền, nút con dấu ≡ (vùng chạm 36). Số máu nằm trong đầu phải thanh, khác câu "cạnh thanh" của 05 §3. Thanh máu trùm 05 §3: tên 10 px, thanh
  240 × 6, mốc `moc_pha`, vẽ đè lên răng cưa (review mục 4). Dải thông báo: tên trùm to ở 30% chiều cao, chen trước các dải khác; gợi ý thì nằm ở hàng
  1–2 của phòng. Gợi ý nhớ trong hồ sơ `goi_y_da_hien` khi lượt có lưu; tắt gợi ý Hóa Rồng khi bắt đầu hóa; thêm gợi ý Tinh Anh, trùm phụ và "Đứng
  sau đá" (review mục 6). Vẽ theo lô texture để còn 13 draw call.
- **Chọn thẻ** theo mockup_the: thẻ 220 × 78, nhãn bậc trên mộc, đĩa biểu tượng 68 px, chữ mực, "» đủ cặp …" màu son, Thần luân phiên lấp lánh, tia
  nghệ xoay, bánh xe Ngũ hành, nút Đổi thẻ bằng giấy, dấu triện đóng lên thẻ vừa chọn (bóng thẻ mờ dần sau khi màn đã đóng). Lớp tối không phủ HUD.
  **Miếu** cùng kiểu thẻ (`ui/bieu_tuong_hoi_mau.png`). **Tạm dừng / Hồi sinh / Kết quả**: tờ giấy viền mực (`StyleBoxHD` mới), chữ mực, nút giấy;
  Tạm dừng có bánh xe Ngũ hành.
- **`StyleBoxHD`** (`src/ui/style_box_hd.gd`, mới): 9-slice cho tờ ×4, vẽ lề = lề px texture × ti_le. StyleBoxTexture/NinePatch vẽ viền to gấp 4.
- **Mô tả thẻ lấy số từ `tham_so`** theo cú pháp `{khoa}` / `{khoa%}` / `{khoa[i]}`; mảng thì thành "a (lần 2: b)"; tiếng Việt dùng dấu phẩy thập
  phân. Test so với data (review mục 2). Tiếng Anh: `tk_trong_dong` = "Đông Sơn Drum"; nhãn thẻ Miếu là "Thần/Divine", chân thẻ là `ui.mieu.nhan_than_khi`
  = "Thần khí/Relic" (review mục 7).
- Cảnh trưng bày mới `--canh=bao_truoc`: hiện đủ 4 kiểu báo trước + vạch mềm, chủ đòn là Tinh Anh, phá vò dầu nếu phòng có.

### → Luồng D (hình)
- `fx/the_hoi_mau.png` không còn dùng (F đã chuyển sang `ui/bieu_tuong_hoi_mau.png`), D xóa được (`chung.bo_dang_ky`). `tiles/cua_dong.png` cũng
  không còn dùng.
- Đĩa đạn địch đang vẽ ×1,4 so với `co_theo_hang` (`BulletView.ENEMY_VIS_SCALE`), vì tờ D vẽ đúng đường kính hitbox 6–10 còn mockup ≈ 13. Nếu D vẽ lại
  đĩa to hơn trong ô 48 thì báo F để đặt hệ số về 1.
- Tờ giấy 512² lát lặp (HUONG §2) chưa có trong assets: F tạm sinh giấy trong shader. Nếu D xuất `fx/giay_c1.png` thì F đổi sang nhân texture.

### → Luồng D2
- `ui/hud_dai.png`: các nét/chấm là lỗ alpha 0. F lót dải giấy ở y px texture 104–152 (`Hud.BAND_PAPER_PX`); nếu D2 đổi bố cục tờ thì báo F.
- Nạp trước phòng kế (`load_threaded_request`) **chưa làm** vì view không biết sơ đồ kế trước khi `room_started` (pick_map rút RNG lúc vào phòng). Hiện
  nền nạp đồng bộ khi vào phòng. Nếu A phát `next_map` sớm (ví dụ ở `door_opened`) thì F nạp trước được.

### → Luồng A
- Nếu được, phát id sơ đồ phòng kế ngay khi cửa mở (vd. `door_opened.next_map`) để F nạp nền 1216 × 2496 trước (mục D2 F.6).

### → Luồng Q (kiểm thử, `docs/TESTING.md`)
- Cờ mới: `--dem-an-toan=24` (bố cục như mockup), `--giay=0`, `--canh=bao_truoc`, `--do-hieu-nang --an=Entities,HUD,...`.
- **Kịch bản `cham_dup.txt` treo** ở `cho_the` sau dòng 35 (phòng 2, seed 5), cả có cửa sổ lẫn headless. Chạy thử trên bản sao có file F của HEAD
  (trước lượt này) cũng treo đúng chỗ đó, nên lỗi không do F. Có lẽ đứng yên ở sơ đồ phòng 2 mới (c1_08) thì không sạch phòng; mức "hết giờ 120 s"
  của `cho_the` cũng không bắn. `chon_the_nut.txt` vẫn lỗi "không thấy nút 'Hút Nhựa'" (đã biết). `co_ban`, `goc_da`, `tam_dung_bo_luot` đạt.
- Chấm mắt (100% / 33%): `tools/out/f_so_sanh_tran.png`, `f_so_sanh_the.png`. F tự chấm: HUD, thẻ, báo trước, số, đạn đạt mức mockup. Bố cục phòng
  thì theo sơ đồ G/nền D2.

### → Trưởng nhóm (tài liệu)
1. 05 §3: số máu nằm **trong** đầu phải thanh (mockup_tran), không phải "cạnh thanh". Thanh máu 82 × 9,5, Long Khí 82 × 5,5 px logic. Phông số là
   vector có viền (05 §8 "phông số pixel" → `so_vien.ttf` MSDF).
2. 02 §12: chí mạng không rung, chỉ khựng; trùm phụ chết theo dòng "Hạ quái". Số chí mạng trắng trên mộc son (mockup) thay "số vàng".
3. 05 §7.3: câu gợi ý Tinh Anh đổi "viền vàng" → "viền son" (06 §2 mới). F đang dùng: "Quái viền son là Tinh Anh: khỏe hơn, rơi nhiều sò hơn".
4. 07 §4 thứ tự lớp như đầu `world_view.gd`. Mảnh đạo cụ chỉ bật khi có vật chồng lên (giữ draw call ≤ 60).
5. Đạn địch vẽ to hơn hitbox ×1,4 (HUONG §5 ghi 6–10 px; mockup ≈ 13). Đề nghị ghi vào 06 §0.3.

## Từ luồng F (View HD) — sửa review chéo M1 (B + F), 19/10/2026

Đã sửa (run_tests 321 test / 25.049 kiểm tra / 0 lỗi; phát lại khớp — chỉ đổi view):
- **TelegraphView**: sọc gạch và nhịp nhấp tính theo **tuổi riêng của từng báo trước** (`el = time_total − time_left`), pha là tích phân
  tốc độ tăng tuyến tính (`ramp_integral`), không còn `_t` toàn cục × tốc độ (sọc nhảy ~200 px/khung sau 5 phút). Test
  `test_bao_truoc_soc_chay_theo_tuoi_rieng` (`_t = 1000`: dời ≤ MARCH1·dt, một chiều, nhanh dần, pha nhấp liền). Làn / dải (tứ giác) tô bằng
  `draw_primitive` để gom lô.
- **Draw call cảnh xấu nhất 07 §10**: `--do-hieu-nang` (PerfProbe) nay có trùm Thuồng Luồng + chuỗi đốt, 12 quái, 256 đạn, **300 hạt**,
  **~20 số nổi trộn thường / chí mạng / "Cháy"**, HUD + giấy; ĐẠT khi p99 < 16,7 ms **và draw call ≤ 60**. Đo (Mac, cửa sổ): trước sửa **72–75**,
  nay **49–51**, p99 4–7 ms. Cách sửa: (1) số nổi không còn để Label tự vẽ — nút `Popups/SoNoi` vẽ gom theo lượt mộc → bóng → viền → chữ
  (Label ẩn chỉ giữ dữ liệu); mộc son vẽ bằng `draw_primitive` (mỗi `draw_colored_polygon` là một draw call — đó là nguồn cắt lô chính,
  ~11 draw call cho 5 số chí mạng); (2) hạt: bỏ pool 32 nút CPUParticles2D, mô phỏng hạt trong FxView và vẽ bằng **một** MultiMesh (giữ trần
  300, suất nổ, màu in rời).
- **Nhìn xuyên đạo cụ** (phần F của mục xác thuyền c1_03): quái bị mảnh đạo cụ đứng trước che ≥ 30% thân (đo bằng alpha thật của tờ mảnh,
  lưới 7 × 7, không theo bbox) → lớp `XuyenDaoCu` (sau Entities) vẽ bản sao **viền trắng điệp + bóng mực mờ**. Không dùng viền son như review
  gợi ý vì viền son là dấu Tinh Anh (06 §2). Test `test_quai_sau_dao_cu_nhin_xuyen`.
- **Giấy và đạn địch**: chú thích sửa đúng số (tối nhất ~8,7% giữa màn, **~18% ở góc**, `PaperOverlay.MIN_MUL`). Đạn địch chuyển sang
  CanvasLayer 4 `WorldView/LopDanDich` (trên giấy 3, dưới HUD 5), chép biến đổi WorldView (độ lệch phòng + rung) mỗi khung và ở
  `frame_pre_draw`. Test `test_dan_dich_tren_giay` (MIN_MUL khớp uniform shader, thứ tự lớp, theo rung).
- **Thời gian dựng phòng** đo được: `--do-hieu-nang` in "Dựng phòng (nạp nền HD đồng bộ)": **~92 ms trên M1 Pro** (5–6 khung khựng; Pixel 3
  sẽ tệ hơn). `WorldView.last_build_room_ms / max_build_room_ms`.

Chưa sửa / bác (có lý do):
- **Khung trận ≥ mockup_tran (33%)**: F ĐỒNG Ý là chưa đạt — phần F (HUD, thẻ, báo trước, số, đạn, hạt) ngang mockup, nhưng bố cục / nền
  phòng thuộc G (sơ đồ) và D2 (nướng nền). **Tiêu chí "khung trận ≥ mockup" của M1 đang chờ D2/G**; F chụp lại `tools/out/f_so_sanh_tran.png`
  sau khi có nền mới. (Ghi chú: ảnh `--canh=bao_truoc` phòng 3 hôm nay đã là nền mới có hồ hình dạng và đá điểm nhấn.)
- **ENEMY_VIS_SCALE = 1,4**: giữ, chờ trưởng nhóm chốt (HUONG §5 ghi 6–10 px, mockup ≈ 13 px). Nếu chốt theo mockup thì D vẽ lại đĩa đúng cỡ
  rồi F đặt về 1; nếu chốt theo HUONG thì F đặt về 1 ngay. Đề nghị Q / agent chơi thử xác nhận cảm giác né sau khi chốt.
- **Nạp trước phòng kế**: vẫn chờ A (view không biết sơ đồ kế trước `room_started`; nạp trước mọi ứng viên của pool thì tốn ~12 MB/nền, không
  hợp Pixel 3). Có số đo 92 ms ở trên để A ưu tiên.
- **Kịch bản `cham_dup.txt` / `chon_the_nut.txt`**: của Q (F đã chứng minh `cham_dup` hỏng cả với file F cũ). Chưa xác nhận chọn thẻ bằng chạm
  thật cho tới khi Q sửa.

### → Luồng A
- (nhắc lại, có số đo) phát id sơ đồ phòng kế ngay khi cửa mở (`door_opened.next_map`) — dựng phòng nạp nền đồng bộ đang mất ~92 ms trên Mac.

### → Luồng D2
- Mảnh đạo cụ tràn ra ô đi được (c1_03: xác thuyền nửa dưới lấn ~1,5 ô sang cột 13, `#` chỉ ở cột 10–12, hàng 12–15): giữ phần đặc của mảnh
  trong ô `#` (tràn ≤ 2–3 px logic), hoặc cắt khối chéo thành nhiều mảnh, mỗi mảnh `y_sap` theo hàng ô (một `y_sap` cho cả khối chéo làm thứ tự
  trước/sau quái đổi theo vị trí chân). Đề nghị thêm bước kiểm "pixel đặc ngoài ô chặn" vào `chan_phu` của bộ nướng. F đã có lớp nhìn xuyên
  nên không mất dấu quái, nhưng đạn vẫn va theo ô chứ không theo hình.
- Nền phòng theo THIET_KE_MAN (mép phòng có hình, điểm nhấn 8–12 ô, lớp trước lá / cột ở rìa, nước nông `,` và bờ hồ có bọt bờ hữu cơ thay
  khối chữ nhật xám) — đây là phần còn thiếu để khung trận đạt mockup_tran.

### → Luồng Q (`docs/TESTING.md`)
- `--do-hieu-nang` đổi định nghĩa: có trùm + 300 hạt + ~20 số trộn kiểu, ĐẠT cần thêm **draw call ≤ 60**; in thêm dòng "Dựng phòng". `--an=`
  tìm cả lớp lồng (vd. `--an=EnemyBullets` trong `LopDanDich`, `--an=SoNoi`, `--an=XuyenDaoCu`). Đo lại trên Pixel 3.
- Sửa `cham_dup.txt` / `chon_the_nut.txt` rồi chạy lại trên bản F mới trước khi chốt M1.

### → Trưởng nhóm (tài liệu)
1. 07 §4 thứ tự lớp: thêm `XuyenDaoCu` sau Entities; đạn địch ở CanvasLayer 4 trên giấy (đạn là "bản in riêng", giữ ngưỡng màu 06 §2).
2. Chốt cỡ vẽ đĩa đạn địch (06 §0.3 / HUONG §5): 6–10 px theo HUONG hay ≈ 13 px theo mockup.
3. Tiêu chí M1 "khung trận ≥ mockup" chờ D2/G nướng lại nền theo THIET_KE_MAN — điều phối.

## Từ agent TÍCH HỢP — M1 Khắc gỗ & thiết kế màn mới, 19/10/2026

Đi phòng 1 → 10 trong game thật có cửa sổ (bot `gioi`, `--seed=7 --bat-tu --toc=2 --dem-an-toan=24`, quay `--write-movie … --fixed-fps 30`):
qua đủ 10 phòng (3:29, hạ 53 quái, "QUA PHÒNG 10"); nền HD nướng sẵn hiện đúng cả 9 sơ đồ + Miếu + hồ Thuồng Luồng; vò sành / vò dầu / lưới /
bãi triều (lớp nước nông + bọt) / gai / cọc có hình; đủ 6 quái HD + Thuồng Luồng; Miếu phòng 5 (dâng hương → Thần khí Trống Đồng); Thuồng
Luồng phòng 10 (dải tên + thanh máu); thẻ có biểu tượng HD mới; Hóa Rồng HD có nổ nhũ (ảnh từ `cham_dup`); âm có trong bản quay (PCM 48 kHz,
TB −17,7 dB, đỉnh −0,5 dB). Ảnh: `bao-cao/anh-2026-10-19-m1-tich-hop/` (`bot_seed7_to_00…06.png` = mỗi 2 s một khung, 33%).
`run_tests.gd` **323 test, 25.085 kiểm tra, 0 lỗi**; `phat_lai.gd` khớp 3/3 (`m0b_c1` `8a6a04e1…`, `m1_c1` `68641349…` — đã `--ghi-lai` vì bật gai);
`do_quai_ket.gd` nav **0/9.124** cặp kẹt; `mo_phong --lan=60 --seed=1 --bot=trung_binh --dung-phong=11 --kiem-phat-lai`: phát lại 60/60 khớp,
qua phòng 10 51,7%, quái kẹt 0,10% (3/2977, tổng 2 s), Thuồng Luồng hạ trung vị 43,2 s; `--do-hieu-nang` p99 5,6 ms, draw call 53 → ĐẠT.

Đã làm (thay luồng khác, mục nhỏ):
1. **Lỗi tích hợp: lưới `n` vẽ thành khối TRẮNG** (c1_08, c1_09 — ảnh `loi_luoi_trang_truoc_sua.png`). `WorldView._draw_floor` nạp
   `vat_the/luoi.png` trong hàm vẽ và không giữ tham chiếu → texture bị thả khi lệnh vẽ còn trỏ RID (Compatibility vẽ trắng). `_load_tex` nay
   giữ bộ đệm tĩnh `_tex_cache`. Test `test_giao_dien_m1::test_texture_ve_tay_duoc_giu_tham_chieu`. **Luật cho mọi view**: texture dùng trong
   `draw_*` phải được giữ trong biến thành viên / bộ đệm, không `load()` tạm trong hàm vẽ.
2. **A → B.1 / B → A.1: bật gai với quái** — `assets/data/vat_the.json` `gai.bat_quai` = 1 (+ `_ghi_chu`), `Props` mặc định bật, test
   `test_gai_voi_quai_tat_mac_dinh` → `test_gai_voi_quai_bat_mac_dinh`; bỏ chữ "đang tắt / AI chưa gọi NavField" ở `props.gd`, 07 §5/§8, API §2/§14–§16,
   `telegraph.gd` (bỏ nhắc `AIKit.fan_telegraph`). `--ghi-lai` đã chạy.
3. **B → A.2**: `World` nhánh choáng đặt `e.contact_attack = "cham"` (chạm Cá Kiếm đang đứng choáng giữa húc là "chạm", không phải "húc").
4. **F → A / D2 → F.6: nạp trước nền phòng kế** — `door_opened.next_map` (`RoomRunner.predict_next_map`: rút trên **bản sao** `rng.map`, không đổi
   diễn biến/băm; Miếu/trùm phụ/trùm lấy `so_do_*`); `WorldView` gọi `ResourceLoader.load_threaded_request` cho `nen/dao_cu/truoc/trieu*` lúc cửa
   mở, `_room_tex` lấy bằng `load_threaded_get`. Đo dựng phòng (Mac M1 Pro): phòng 1 86 ms (nạp nguội), **phòng 2–9 và Miếu 3–20 ms** (trước ~80–90).
   Test `test_core_m1::test_door_opened_next_map_dung_so_do_phong_ke` (3 seed × phòng 2–10). API §1 bảng sự kiện, `events.gd` đã ghi.
5. **Q: kịch bản chạm** — `chon_the_nut.txt` chọn **Sóng Chậm** (thẻ phòng 1 seed 5: Chí Mạng / Sóng Chậm / Bắn Chéo); `cham_dup.txt` viết lại:
   `--seed=5 --bat-tu --long-khi=90 --phong=10` (bản cũ đi bộ theo sơ đồ c1 cũ nên treo ở phòng 2; và nếu rồng sạch phòng giữa lúc hóa thì World chờ
   thẻ, rồng đứng yên — mục 4 đọc sai, nên đặt ở phòng trùm phụ). Cả 5 kịch bản đạt ở `--toc=4`; bảng mong đợi `tests/kich_ban/README.md` +
   `TESTING.md` đã cập nhật (co_ban dòng 40 `tr_chi_mang:1`, dòng 61 `88,392`).
6. **E: test chập chờn** `cay_am_thanh.gd` (`tra_nhac`, `bus_nhac_tra` đỏ khi máy tải ~6): một khung dài cho timer phát trước bước tween cùng khung →
   chờ thêm 2 khung trước khi đọc (như chỗ nhạc trùm đã làm).

### → Luồng D (không chặn M1)
- `fx/the_hoi_mau.png` và `tiles/cua_dong.png` không còn ai dùng (F đã chuyển) — xoá bằng `chung.bo_dang_ky` + bỏ `sinh_the_hoi_mau_tam` khi rảnh.

### → Luồng D2 (không chặn M1)
- Mục F → D2 (xác thuyền c1_03 tràn ~1,5 ô sang cột 13) vẫn mở. Nền c1_01 là phòng nạp nguội duy nhất (86 ms) — có thể nạp ngay từ màn trước khi vào lượt (M2: Làng).

### → Luồng F
- Đã sửa trong file của F (mục 1, 4 ở trên): `world_view.gd` (`_tex_cache`, `_preload_room_art`, `_drop_preloads`), `perf_probe.gd` (chữ dòng "Dựng phòng").

### → Luồng Q
- Chơi thử trên Pixel 3 / iPhone: (a) lưới trên c1_08/c1_09 có hình (không còn ô trắng), (b) khựng lúc sang phòng (nạp trước), (c) phiếu chấm 07 §9.7.

### → Trưởng nhóm (quyết định còn chờ, không phải lỗi tích hợp)
1. Thời gian phòng trung vị 14,5 s (02 §13: 25–45 s) và Thuồng Luồng 43 s (45–75 s) — ngân sách B(r) / máu trùm (mục C 19/10).
2. `BulletView.ENEMY_VIS_SCALE` 1,4 (HUONG §5 6–10 px hay mockup ≈ 13 px); Kim lệch +19–20 điểm; `hoa_rong_khoang_dot` 10 → 14 (D).
3. Gai với quái nay bật — chép vào 02/THIET_KE_MAN §3.4 khi chốt; `door_opened.next_map` vào 07 §4 (nạp trước HUONG §11).

## Từ luồng Q — M1 bot lượt 1, 19/10/2026 (báo cáo `bao-cao/2026-10-19-m1-bot-lan1.md`)

Tiêu chí máy M1 (2)(3)(4) ĐẠT: 340 lượt bot 0 `SCRIPT ERROR`; `trung_binh` hồ sơ trống qua phòng 10 **55,0%** (300 lượt); `hoan_hao` 0 chết ở
Thuồng Luồng (20 seed luyện trùm + 20 seed trọn lượt). `run_tests` 0 lỗi, `phat_lai` khớp, quái kẹt 0,07%, 10 kịch bản chạm đạt, hiệu năng đạt.
5 kịch bản mới: `hoa_rong`, `hoa_rong_hoi_rong`, `mieu`, `vo_dau`, `chon_the_doi` (bảng trong `tests/kich_ban/README.md`).

### → Luồng A + B (+ trưởng nhóm)
- **Hóa Rồng ở phòng Thuồng Luồng trúng 0–90 / 1.200**, có lúc 0 (seed 5, hóa ở 1,2 s và 3 s): rồng coi `~` là tường, dừng ở bờ hồ y = 293, trùm
  ở giữa hồ. Đề nghị rồng đi trên `~` (chỉ chặn `#`) hoặc buộc Thuồng Luồng trồi khi rồng chạm bờ. Báo cáo §3 lỗi 1.

### → Luồng A
- Thêm `kiem vat_the` (vd. số vò / vò dầu còn, vò đang cháy) vào `ScriptInput.check_value` để `vo_dau.txt` kiểm trực tiếp.
- Tự ngắm vò dầu: giữ mục tiêu vò tới khi vỡ nếu đòn 1 bắn lúc đủ điều kiện combo (nay chọn lại mỗi đòn → vò bị bỏ dở còn 1 máu). Báo cáo §3 lỗi 3.

### → Luồng F
- `nut Đổi thẻ` gọi `pressed.emit()` thẳng → khi thẻ còn lật (`CardPick._clock` theo giờ thật) bị bỏ im lặng, kịch bản không báo lỗi, kết quả đổi
  theo `--toc`. Cho `nut` chờ `card_pick.time_until_ready()` với mọi nút màn chọn thẻ (hoặc báo lỗi kịch bản khi bấm bị bỏ); thêm phản hồi
  "chưa nhận" cho người chơi. Báo cáo §3 lỗi 2.
- Rò `RefCounted` khi thoát: `--loc=test_giao_dien` 8, `--loc=test_giao_dien_m1` 3, đôi khi kịch bản có cửa sổ 3 (`goc_da`, `chon_the_nut`).

### → Luồng C
- `test_bot.gd::test_bot_think_budget` đỏ giả khi máy tải (2/6 lần chạy riêng). Đo trung vị nhiều lần / nới khi tải, hoặc chuyển ra công cụ đo.
- `kim_lien_xa` +19,8 điểm (cả mẫu 100 và 200 lượt đều > +19) — vượt ±15 của 02 §13.

### → Luồng G
- Chỉ `c1_03` có vò dầu (2 vò); 300 lượt bot: 138 lần nổ, ≥ 2 quái chỉ 8 lần, trúng người chơi 0 lần. Cân nhắc nhập `c1_m7`/`c1_m8` hoặc thêm `x`.

## Từ luồng B — sửa sau chơi thử lượt 1, 19/10/2026 (Thuồng Luồng: phục kích sau Hóa Rồng, hiện diện)

Đã sửa trong file B (`src/core/boss/thuong_luong.gd`, `assets/data/trum/thuong_luong.json`, `tests/test_trum.gd`); `phat_lai --ghi-lai` đã chạy
(m0b_c1, m1_c1 khớp 3/3), `run_tests` 0 lỗi.
1. **Không phục kích con rồng** (báo cáo nc2 §4.1): đòn B, bóng **không chọn đích** khi người chơi là `dragon` hoặc rồng mới hết chưa quá
   `cho_sau_rong` 0,6 s — nằm im, đủ chờ thì đuổi lại trọn 0,4 s rồi mới mọc vòng đỏ 0,6 s (vòng đầu tiên ≥ 59 bước sau khi rồng hết).
   Test `test_don_b_khong_phuc_kich_rong`.
2. **Một đòn trồi chỉ trúng một lần**: vòng 10 viên nay tỏa **từ đầu** sau `tre_vien` 0,15 s (không còn sinh cùng bước trồi); trồi trúng thì
   đầu tắt chạm (`contact_enabled = false`) suốt 0,6 s nổi — trước đây người đứng trên đầu bị "chạm thân 12" ngay khi hết bất tử (đúng
   "Bị hạ bởi: Thuồng Luồng (chạm thân)" trong báo cáo). Test `test_don_b_lan_bong_vong_troi` (cập nhật).
3. **Gầm mở đầu** (`mo_dau.gam` 1,0 s): hiện xong, trùm trồi + `boss_roar` + `enemy_action "troi"` tại chỗ sinh (giữa hồ), há hàm 0,67 s,
   đứng yên rồi mới bơi ra mép. Test `test_mo_dau_gam`. Âm: `boss_roar` → `sfx_trum_gam` đã có luật (E không cần làm gì).

### → Luồng F (đã sửa luôn, nhỏ)
- `juice.gd`: `BOSS_ROAR` rung như chuyển pha (`Level.TRUM`, 0,25 s). `world_view.gd`: `BOSS_ROAR` → sóng loang ×2,2 + 2 vòng son 64 px quanh trùm.
- Còn mở cho F: lớp vạch báo trước nằm **trên** nổ nhũ lúc rồng hết (nc2 §4.1); thân trùm vẽ theo spline (GĐMT T3).

### → Luồng D
- Phần "B+D" còn lại thuộc hình: đầu Thuồng Luồng to ~1,5 lần (`trum/thuong_luong.png` `dau_ngam`/`dau_ha`; hitbox lõi giữ hb 9 — chỉ
  hình to), vệt sóng mực trên mặt hồ khi bơi (nay `fx/vet_nuoc.png` thả ở đuôi mỗi 0,05 s — mờ ở 33%). B không đụng.

### → Luồng A
- Bất tử sau rồng hiện 0,4 s (`long_khi/bat_tu_sau_hoa_rong`) — đủ cùng với mục 1; không cần đổi.

## Từ luồng C (cân bằng, bot) — sửa review chéo lượt 3, 19/10/2026 15:50 (báo cáo `bao-cao/2026-10-19-m1-can-bang.md`, lần đo 4)

Đã sửa:
- `assets/data/ky_nang.json` **về lại số 02 §7.2**: `kim_da_tia.he_so_st` 0,75 → **0,85**, `kim_lien_xa.he_so_st` 0,5 → **0,75**. Số chưa chốt này bị đổi
  lúc 15:27, không có mục giao-viec, 02 và `CHOT_02_KY_NANG` không đổi theo nên `test_so_chot_02` đỏ. **Từ nay chỉ C sửa `ky_nang.json` (08 §2).**
  Muốn đổi số kỹ năng thì ghi giao-viec cho C kèm quyết định của trưởng thiết kế; C sẽ sửa 02, data, hằng test và `--ghi-lai` cùng lúc.
- `bot_brain.gd`: xóa `_lure_jar` trước lệnh return khi phòng hết vò (lỗi "vò ma"). Thêm `test_bot_lure_jar_reset`.
- `tools/phat_lai.gd -- --ghi-lai` lúc 15:45: `m0b_c1.json` `3ff98dec…`, `m1_c1.json` `0c765973…`, khớp 3/3 (gồm cả sơ đồ c1_0x / `long_khi.gd` đã đổi sau 15:29).
- Đo lại §2 (350 lượt): qua phòng 10 **53,7%** (ĐẠT), `hoan_hao` 20/20 hạ Thuồng Luồng (TB trúng 0,1), 0 `SCRIPT ERROR`.
- `run_tests`: 0 lỗi ở file C; còn 26 lỗi của luồng khác (`test_hinh_phong` 18, `test_hinh` 3, `test_giao_dien` 5), xem báo cáo §6.

### → Trưởng thiết kế
1. Liên Xạ **+22,8** và Chim Lạc Lửa **+19,9** điểm (02 §13 ±15). Đa Tia nay +11,4 (trong khoảng) với số 02. Đề nghị chỉ chỉnh Liên Xạ (75% → ~50%)
   và Chim Lạc Lửa (120% → 80–100% ATK) ở 02 §7.2, hoặc giữ. Có quyết định thì báo C.
2. Thuồng Luồng trung vị **42,6 s** (< 45 s) và phòng 13,8 s (< 25 s), như báo cáo §6.
3. **Vò dầu chưa thành combo**: 3/153 lần nổ trúng ≥ 2 quái. Quyết `assets/data/vat_the.json` `oil_radius` 28 → 32–36 px hay giữ.

### → Luồng G
- Vò dầu: hiện chỉ `c1_03` có vò. Đề nghị đặt vò sát điểm hiện `s` hoặc ở chỗ quái phải đi qua (cửa ải, đầu cầu), và thêm vò ở 1–2 phòng khác
  (`c1_m7` / `c1_m8` của thiết kế màn). Đổi xong thì `--ghi-lai` rồi báo C đo lại.
- `c1_01` sạch trong 9,1 s, lệch quá 30% so với trung vị bể 14,1 s. Phòng 1 có ngân sách B(1) = 5 nên luôn ngắn hơn; xem nên miễn phòng 1 khỏi ngưỡng ±30% hay đổi sơ đồ.

### → Luồng A (trước M2, không chặn M1)
- Lao Đồng `cap5.chi_mang_them_st` đang cộng vào `stats.crit_bonus` chung, nên cũng áp cho chí mạng của hộ vệ (02 §6 chỉ nói đòn vũ khí).
  A thêm `stats.crit_bonus_weapon` và dùng nó ở `_bullet_hits_enemy` (world.gd ≈ dòng 783/807). Xong thì báo C: C chuyển `_weapon_trait` sang khóa đó
  và thêm test "chí mạng hộ vệ không nhận +50%".

## Từ luồng A (Lõi) — đối chiếu review chéo M1 (6 mục gai/test_hinh/ngòi/trường dòng/triều/hiệu năng), 19/10/2026 15:55

Review này viết trên bản cũ; đối chiếu code hiện hành thì 5/6 mục đã đóng ở các lượt trước, mục còn lại A làm nốt:
1. Gai với quái: **đã đúng** — AI quái của B đi qua `world.nav` (`AIKit.nav_dir` / `chase_step` / `shoot_spot_dir`), BFS riêng `_flow_field` / `_nav_mask`
   đã xóa; `gai.bat_quai` = 1; 07 §5/§8, API §14–§16, đầu `props.gd` ghi đúng thực trạng.
2. `test_hinh.gd` pixel 06 §1: **đã đúng** — `test_so_mau_moi_sprite` bỏ qua tờ có `ti_le` (HD), chỉ còn kiểm `vat_the/` pixel cũ; không còn lỗi.
3. Ngòi vò dầu: **đã đúng** — `Props.fuse_lit` (không trừ ngòi ở bước châm), test `test_vo_dau_ngoi_dung_36_buoc` kiểm cả vò bị bắn lẫn vò lan = 36 bước.
4. Hai trường dòng: **đã gộp**; A làm nốt phần của A — `tools/do_quai_ket.gd` **gỡ cột `aikit`** (chỉ còn `nav` / `thang`). Đo lại: nav **0/8.030** cặp
   kẹt, thẳng 21,8%.
5. Telegraph dải cho bãi triều: **bác** (giữ quyết định trước) — triều không gây hại; vạch đỏ dạy sai "đỏ = đau" (06 §0), bot sẽ né vùng vô hại. Dùng
   `tide_changed` `bao_truoc` + `grid.tide_cells` + `props.tide_state` (API §16).
6. Hiệu năng: đo `do_hieu_nang.gd` lúc load ≈ 4,7: lưới chuẩn TB **407 µs** / p99 1.030 µs; phòng 1 hiện hành TB **418 µs** / p99 986 µs → ĐẠT 07 §8;
   10 phút mô phỏng 5,3 s (×113). (Load 14–16 cùng máy: 561/723 µs — số đỏ trong review là do tải.)

### → Luồng B
- Cột `aikit` đã gỡ khỏi `do_quai_ket.gd` → B xóa `AIKit.chase_dir` / `AIKit.clear_nav_cache` / `_tool_nav`; `test_ai_dieu_huong.gd` (dòng 62–75) và
  `test_ai_vat_the.gd` (dòng 349) đổi sang `world.nav.invalidate()` / `NavField.new()` như mục B → A.3 đã hẹn.

### → Luồng G / C / F (suite đỏ lúc 15:52 không thuộc A — đang có người sửa giữa chừng)
- G: `assets/data/phong/c1_0*.json` đổi 15:31–15:50 → `test_hinh_phong::test_moi_so_do_co_nen` (nền nướng theo lưới/diem_nhan cũ) và `test_phong.gd` lỗi biên dịch
  dòng 1080 (`for m` thiếu kiểu). Đổi sơ đồ là đổi luật: xong thì `tools/phat_lai.gd -- --ghi-lai` (`test_core_replay` đang lệch vì bản ghi 15:29 < sơ đồ 15:31).
- C: `test_ky_nang::test_so_chot_02` (kim_da_tia 0,75 / kim_lien_xa 0,5 ≠ 02 §7.2) — sửa 02 §7.2 hoặc test cùng lúc với số.
- F: `test_giao_dien::test_so_noi_khong_chong_khong_alpha` (số nổi 1 và 2 đè nhau, bước 0–4).
- Chạy lại 16:02 (sau khi G/C xong): `test_phong`, `test_hinh_phong`, `test_ky_nang`, `test_core_replay` **đã xanh**. Còn đỏ, đều ngoài A: F
  `test_giao_dien::test_so_noi_khong_chong_khong_alpha` (5); D/D2 đang thay tờ `dan/`, `quai/` → `test_hinh_kg` (chuỗi 16 hướng 55, đạn địa 3 vòng 12,
  quái HD neo 3, tờ HD đúng cỡ 8) + `test_hinh::test_khung_hinh_nap_duoc` (10). Mọi test lõi của A xanh.

## Từ luồng G (Phòng) — sửa review chéo lượt 2 (B + F), 19/10/2026 16:00

> Mục này thay các số trong hai mục G trước. Bảng ở mục "M1 Khắc gỗ" và số `yeu_to_tu_phong`, bể theo dải phòng ở mục "sửa sau review chéo M1"
> đã lỗi thời.

**Đợt "bỏ hộp cát" 15:31** (chưa có mục nào trước đây; sửa theo C1 của `bao-cao/2026-10-19-m1-choi-thu-giam-doc-my-thuat-lan1.md`): cả 9 sơ đồ
c1_01–c1_09 đổi mép phòng. Biển `~` và vách `#` lượn theo khuôn, phần cảnh ≥ 38%. Lúc đó **chỉ c1_01 được nướng lại**: c1_02–c1_09 vẫn vẽ vách,
biển, cửa ở chỗ cũ, va chạm thì theo lưới mới (B/F báo đúng). Câu "không lỗi nào thuộc test phụ thuộc sơ đồ" trong báo cáo trước của G sai:
`test_hinh_phong` phụ thuộc trực tiếp vào sơ đồ.

**Đã làm lượt này** (16:00):
1. **Nướng lại** `python3 tools/sinh_hinh/kgd_phong.py c1_02 … c1_09` (2:51, theo lưới chốt dưới đây), sau đó `--import`. Kết quả
   `test_hinh_phong` **0 lỗi**: hết 11 lỗi "nền theo lưới CŨ" và 5 lỗi "lớp trước che vùng chơi". c1_01 không đổi lưới hay `diem_nhan` nên
   không nướng lại (D2 đang chỉnh c1_01).
2. **Bể theo dải phòng, sửa bằng dữ liệu, không đụng lõi.** `yeu_to_tu_phong` = `{"o":1,"t":1,"x":2,"n":2,",":3,"z":6,"|":6,"^":6}`.
   - Phòng 2–4 chỉ rút từ **c1_03** (`x`, cấp 2, vet_cheo), **c1_08** (`n`, cấp 1, vong_dao) và **c1_07** (`,`, cấp 1, bai_mo, vào bể từ phòng 3).
     pick_map tránh 8 sơ đồ gần nhất, nên cả ba **luôn hiện đủ** ở phòng 2–4, thứ tự ngẫu nhiên. Mỗi phòng mở đúng 1 yếu tố mới, có đúng 1 phòng
     cấp 2, ba khuôn khác nhau. Phòng 2 không bao giờ cùng khuôn với c1_01, vì c1_07 chỉ vào bể từ phòng 3.
   - Phòng 6–9 rút 4 trong **c1_02** (vong_dao), **c1_04** (song_cau, nay từ phòng 6), **c1_05** (dong_ho_cat), **c1_06** (bai_mo), **c1_09**
     (pheu_coc, cấp 3 duy nhất). Năm khuôn này khác nhau, nên không có hai phòng liền nhau cùng khuôn. Mỗi sơ đồ mở ≤ 1 yếu tố mới, vì `x`, `n`,
     `,` chắc chắn đã gặp ở 2–4 (c1_09 chỉ mở `|`, c1_05 chỉ mở `^`).
   - c1_03 **bỏ nước nông `,`** (mẫu m2 vốn không có). Bản cũ mở `,` và `x` cùng lúc.
   - **Test mới** `test_phong::test_chuoi_rut_phong_1_10`: trước hết đối chiếu bản chép ứng viên với `pick_map` thật (400 seed × 4 trạng thái).
     Sau đó liệt kê **hết** 480 chuỗi sơ đồ phòng 1–9 (4 chuỗi phòng 2–4 × 120 chuỗi phòng 6–9) và kiểm trên từng chuỗi: ≤ 1 yếu tố mới mỗi phòng,
     không hai phòng liền nhau cùng khuôn, 2–4 ≤ 1 phòng cấp ≥ 2, 6–9 ≤ 1 phòng cấp 3, đủ đa dạng. Kết quả 0 lỗi (B đo bản cũ: 41,6% và 57% lượt
     vi phạm). `test_moc_mo_yeu_to` bỏ ba kiểm tĩnh không còn đúng ý ("≥ 3 sơ đồ rút được mỗi phòng", "≥ 2 lựa chọn", "≥ 2 cấp 1 mỗi phòng
     2–4"). Đổi lại: phòng 4 chỉ còn 1 lựa chọn (sơ đồ còn lại của bộ ba), phòng 2 và 3 còn 2 lựa chọn.
3. **c1_08 làm lại thành vòng / đảo giữa thật** (`khuon: vong_dao`). Lý do: ba cột rời xếp chéo không phải "vệt chéo có khe". Bố cục mới: cột đá
   lớn 4 × 3 giữa phòng (cột 7–10, hàng 10–12, điểm nhấn chính `cot_da_lon` 12 ô), vòng chạy quanh rộng ≥ 3 ô. Lưới chài `n` phơi ở mạn trái
   (2 × 3) và dưới chân cột (hàng 15), làm chậm cả hai phe; mạn phải thoáng mà lộ. Thêm 2 tảng đá 2 × 2, 2 vò. Biển mép trái, vịnh góc dưới
   phải, cửa 11–13, P (5, 24) giữ nguyên. Cùng khuôn với c1_02 nhưng hai sơ đồ ở hai dải phòng khác nhau, không bao giờ liền kề, và yếu tố
   chính khác nhau (`n` / `^`). `test_ghi_chu_rieng_chuong_1` đổi kiểm c1_08 theo bố cục mới (cột giữa ≥ 10 ô, vành quanh đi được, ≥ 6 ô lưới sát
   chân, biển mép trái).
4. **Vò dầu `x` có ở 3/9 sơ đồ** (trước 1/9): c1_03 (2 vò, phòng 2–4), c1_04 (2 vò ở góc trong đầu cầu trên (6,10), (9,10), chỗ quái dồn qua
   cầu; bỏ 4 vò thường để giữ ≤ 3 loại vật `t z x`), c1_05 (2 vò so le trong eo (5,9), (10,10), eo còn 5 ô). Số đo ở mục 7.
5. **Cửa**: c1_04 dời sang cột **2–4** (trước 10–12). c1_02, c1_04, c1_06 nay cùng bể 6–9, nên không còn ba sơ đồ chung cửa 10–12 trong một bể.
6. **Ngưỡng "phần cảnh" thành luật có test**: `test_thiet_ke_man_moi_so_do` kiểm (ô chặn đi bộ + `,` `n` `t`) ≥ 37,5% lưới (156/416 ô; Miếu 158 ô
   = 37,98%, làm tròn thành "38%" trong ghi chú). Câu "lòng phòng chặn ≥ 16–25%" không đo được nên đã bỏ khỏi `_ghi_chu`.
7. **Ghi lại phát lại** `tools/phat_lai.gd -- --ghi-lai` (16:00, sau khi chốt lưới và bể): `m0b_c1.json` băm `fa29dcbd…`, `m1_c1.json` băm `9571c802…`,
   mỗi bản khớp 3 lần.

`run_tests` toàn bộ lúc G xong: phần phụ thuộc sơ đồ (`test_phong`, `test_hinh_phong`, `test_ai_dieu_huong`, `test_core_nav`, `test_ai_vat_the`,
`test_trum`, `test_core`) **0 lỗi**. `test_core_replay` sạch sau khi ghi lại. Còn đỏ, không thuộc G: `test_hinh` / `test_hinh_kg` (D đang thay tờ
`dan/*`, `fx/no.png`) và `test_giao_dien::test_so_noi_khong_chong_khong_alpha` (F).

**Số đo** `mo_phong --lan=100 --bot=trung_binh --ho-so=trong.json --dung-phong=11 --seed=101`: qua phòng 10 **51%**, quái kẹt 1/4465 (0,02%).
Vò dầu nổ 227 lần, **≥ 2 quái 15 lần trong 100 lượt** (Q đo trước đây: 8 lần trong 300 lượt), trúng người chơi 0 lần. Máu mất theo phòng:
2: 10,9 · 3: 13,1 · 4: 12,6 · 6: 15,9 · 7: 9,5 · 8: 7,3 · 9: 3,7. Theo sơ đồ: c1_03 −13,0, c1_07 −13,0, c1_08 −10,9, c1_02 −8,9, c1_04 −8,9,
c1_05 −11,3, c1_06 −10,5, c1_09 −14,1. Thời gian sạch phòng nằm trong ±30% trung vị (13,6 s), trừ c1_01 (9,4 s, do `gioi_han tom_binh 3` của C).

### → Luồng C (cân bằng)
- TB 2–4 (12,2) nay **cao hơn** TB 6–9 (9,1). Một phần do c1_04 (nhẹ nhất) chuyển sang 6–9. Phần lớn do số chung đã đổi sau lần đo trước của G:
  cùng c1_07 / c1_08, lần đo đó cho −8,1 / −9,6, nay là −13,0 / −10,9. Phòng 9 −3,7 là thấp nhất. Đường cường độ §3.7 vẫn ngược như G đã báo:
  build người chơi mạnh nhanh hơn B(r). Đề nghị C xem B(2–4) và B(7–9) / Tinh Anh 7–9 trong `ngan_sach.json`. Sơ đồ không đổi thêm được, vì bể
  6–9 đã gồm cả cấp 3.

### → Luồng A (lõi) — đề xuất cho M2, M1 không cần
- Ở M1 dữ liệu tự đúng, có test liệt kê hết chuỗi. M2 (bể 12 sơ đồ, phòng 12–19 rút lại sơ đồ, 5 gần nhất) thì liệt kê tay không giữ nổi nữa.
  Đề nghị cài trong `pick_map` (lọc hết thì bỏ lọc, như `yeu_to_tu_phong`): (a) `tranh_khuon_lien_ke`: bỏ sơ đồ cùng `khuon` với phòng chiến đấu
  liền trước; (b) "≤ 1 yếu tố chưa gặp trong lượt" (cần `RunState` nhớ ký tự vật đã gặp); (c) `cap ≤ cap_toi_da_theo_phong[r]`. Cài xong thì
  `--ghi-lai`, và nên mở rộng `test_chuoi_rut_phong_1_10` lên phòng 1–19.
- Gợi ý cho F/A, từ review: `world_view._build_room` so `phong.json.so_do` với lưới đang chạy, nền cũ thì vẽ tile dự phòng thay vì vẽ nền sai.
  `test_hinh_phong::test_moi_so_do_co_nen` đã bắt lỗi này khi chạy test, nhưng game thì chưa tự bảo vệ.

### → Luồng D2
- c1_08 có bố cục mới: cột giữa `cot_da_lon` (7,10, 4 × 3), `cot_da` (11,4) và (8,19), `bong_ngu_tinh` (0,1, 3 × 8). c1_04 có cửa 2–4 và
  vò dầu ở (6,10), (9,10). c1_05 có vò dầu ở (5,9), (10,10). Đã nướng xong, D2 soát mắt ở 33% giúp. G không chạy `kgd_xem.py`, để khỏi đè
  `tools/out/kgd_so_sanh_*` của D2.

### → Luồng Q (trả lời mục "→ Luồng G" lượt bot 1)
- Vò dầu nay có ở c1_03, c1_04, c1_05 (số ở trên). Phép đo trúng người chơi vẫn 0 lần: tự ngắm không bắn vò khi người chơi trong 40 px, nên
  phía người chơi chỉ có test lõi kiểm.
- Chuỗi sơ đồ theo seed (lượt thường, không `--phong`): seed 5 = c1_01, **c1_08**, **c1_03**, c1_07, Miếu, c1_02, c1_05, c1_09, c1_06.
  `co_ban.txt` phòng 2 vẫn là c1_08 với P (5, 24), tức `88,392`. Bố cục c1_08 thì mới (cột giữa hàng 10–12). `vo_dau.txt` (`--phong=3`) cần
  chạy lại: c1_03 bỏ `,` ở khe cắn, vò (11,6) và (3,13) không đổi. G **không chạy kịch bản có cửa sổ** trên Mac. Seed 4: c1_08, c1_03, c1_07 |
  c1_04, c1_09, c1_06, c1_05. Seed 7: c1_08, c1_07, c1_03 | c1_02, c1_04, c1_05, c1_09. Seed 11: c1_03, c1_08, c1_07 | c1_02, c1_09, c1_04, c1_05.

### → Trưởng nhóm (tài liệu)
- THIET_KE_MAN §3.7 / 07 §5: chép `yeu_to_tu_phong` mới và lý do. (a) Phòng 2–4 = bộ ba c1_03 / c1_08 / c1_07, luôn hiện đủ, nên mỗi phòng mở
  đúng 1 yếu tố và có đúng 1 phòng cấp 2. (b) c1_07 từ phòng 3 để phòng 2 khác khuôn c1_01. (c) Bể 6–9 gồm năm khuôn khác nhau. (d) `x` giữ
  phòng 2 như THIET_KE_MAN; `,` thêm ở 3; `n` 3 → 2; `z` và `|` 3 → 6. `quai_tu_phong.sua_lua` = 7. Ghi thêm: M2 cần lõi lọc theo mục → A.
- 03 §3.1: c1_07 **Bãi Ghe Lật** (bai_mo), c1_08 **Cột Đá** (nay là vong_dao), c1_09 **Cọc Đáy** (thay Đầm Muối). Cấp: c1_04, c1_07, c1_08 = 1;
  c1_02, c1_03, c1_05, c1_06 = 2; c1_09 = 3. c1_04 nay ở bể 6–9, cửa 2–4. 07 §6: thêm luật test "phần cảnh ≥ 37,5%" và luật theo chuỗi rút.

## Từ luồng D2 (Hình HD: phòng, đạo cụ, UI, biểu tượng) — sửa review chéo lượt 2 (nền cũ, màn trận, Miếu, tài liệu), 19/10/2026 16:10

Nướng lại cả 12 sơ đồ theo lưới G lúc 15:50–15:54 (`kgd_phong.py`, mọi `bam_nguon` cùng một bản mã), `--import`, dựng lại
`tools/out/kgd_so_sanh_tran.png`. `--loc=test_hinh`: 0 lỗi (`test_hinh_phong` 9 test / 2.789 kiểm tra). `run_tests.gd` toàn bộ lúc D2 xong:
338 test, **5 lỗi, tất cả `test_giao_dien.gd::test_so_noi_khong_chong_khong_alpha`** (số nổi 1 và 2 đè nhau — mã F `world_view.gd` 15:32;
phông `so_vien.*` của D2 sinh lại trùng từng byte nên không do hình). `kiem_mau.py` ĐẠT cả hai luật. Tất định: `kgd_phong.py --kiem-tat-dinh c1_06` ĐẠT.
Không mở cửa sổ game nào trên Mac (chỉ chạy headless).

Đã sửa:
1. **Nền nướng theo sơ đồ cũ** (nặng): nướng lại tất cả; `test_moi_so_do_co_nen` xanh. Rào chắn: mục G và F bên dưới.
2. **Màn trận dưới mockup** (vừa): (a) nước sâu: hàng **chuỗi vòng tròn tiếp tuyến kín** (mô-típ trống đồng) xen mỗi hàng sóng chữ S,
   bước hàng 44 → 36 px texture (`kgd_canh.hoa_van_song(vong_day=True)`) — mặt nước kín mô-típ như mockup, vẫn là Đông Sơn chứ không phải seigaiha
   (06 bảng "Không dùng"); (b) cát ướt sát bờ + bãi triều khô: bỏ mảng tô vân loang, thay bằng băng giấy ố **mép cứng** + **chấm in** dày dần
   về phía nước (`kgd_canh.cham_in`); (c) sàn: hạt cát dày hơn (1/1300 → 1/850) và **lớp trang trí dày** `_trang_tri_day` (30–52 nét mực ≤ 0,3
   trên lưới so le, không viền, không bóng; tránh cột P ±1 tới cửa là làn đạn chính và 1 ô quanh P / điểm nhấn); (d) **mỗi phòng một câu**:
   mô-típ trội của lớp đó theo phòng (`vet_cua`, `vo_vun`, `rong_kho`, `go_vun`, `xuong_vun`; c1_01..c1_09 lần lượt khác nhau; G ghi
   `"chu_de_san"` vào sơ đồ để chọn). Chấm lại: `tools/out/kgd_so_sanh_tran.png` (+ `kgd_tran_c1_01(_33).png`) — mời Q / chủ dự án.
3. **Tài liệu lệch**: mục D2 đầu (`nen.jpg` → `nen.png` đọc từ khoá `nen`, VRAM theo `phong.json › vram_mb` 15,5–20,9 MB, `test_hinh_phong` 9 test).
4. **Miếu / đèn đá pixel**: `vat_the/mieu.png` (128 × 128 × 2, `nhang`) và `den_da.png` (64 × 128 × 2, `lua`) nay HD (`ti_le` 0,25, `chan_px`)
   trong `kgd_vat_the`; bỏ `vat_the.py` khỏi `NHOM_D2`; `test_vat_the_hd` kiểm cả hai. (Ghi chú: `world_view.gd` hiện không vẽ hai tờ này —
   `KEY_SHRINE` không dùng, `_lamp_tex` nạp mà không vẽ; đường dự phòng thật là `tiles/c1_tiles.png` pixel — xem F.)
5. **Tất định bộ nướng**: `kgd_phong.py --kiem-tat-dinh [id]` / `tat_ca.py --chi=D2 --kiem-tat-dinh` nướng lại một phòng vào thư mục tạm và so md5
   từng lớp + phong.json (tuỳ chọn, ~15 s; không đưa vào run_tests vì cần Python + 15 s).

Bác / để lại:
- Mục 5 phần nén VRAM: giữ Lossless + mipmap tới khi A/M đo Pixel 3 (đúng đề nghị của review). Cơ chế đã có ở `kg_import.NEN_VRAM_THU_MUC` của D.

### → Luồng G (bắt buộc)
- **Mỗi lần đổi `assets/data/phong/*.json` (lưới hoặc `diem_nhan`) phải chạy `python3 tools/sinh_hinh/kgd_phong.py` rồi
  `GODOT --headless --path godot --import`** trước khi báo xong — đây là một bước của luồng G, không phải chờ D2 (bộ nướng chỉ nướng sơ đồ đổi,
  12–22 s/phòng). `test_hinh_phong::test_moi_so_do_co_nen` đỏ khi quên. Tuỳ chọn: `"chu_de_san"` ∈ {vet_cua, vo_vun, rong_kho, go_vun, xuong_vun}.

### → Luồng F (`world_view.gd`)
1. Rào chắn nền cũ: lúc `_build_room`, so `phong.json › so_do.luoi` với lưới đang chơi (`grid` / sơ đồ `assets/data/phong/<id>.json`); lệch thì **không**
   dùng nền nướng (đi đường tile dự phòng) và `push_warning("nen_phong/<id> cũ hơn sơ đồ — chạy kgd_phong.py")` — để nền cũ không bao giờ vẽ
   tường / nước lệch va chạm.
2. `KEY_SHRINE` / `_lamp_tex` là mã chết (không vẽ). Nếu giữ đường dự phòng cho Miếu thì vẽ `vat_the/mieu.png` / `den_da.png` HD (`chan_px`,
   `ti_le` 0,25, `neo_khoi_px`, `neo_lua_px` trong khung_hinh.json); không thì bỏ hai hằng này.
3. `test_giao_dien.gd::test_so_noi_khong_chong_khong_alpha` đang đỏ (5 lỗi, số 1 và 2 đè nhau từ bước 0) — thuộc F.

### → Luồng A / M (đóng gói)
- Đo VRAM Pixel 3 với nền Lossless hiện tại (`phong.json › vram_mb`). Nếu chọn nén: thêm `nen_phong` vào `kg_import.NEN_VRAM_THU_MUC` (file của D,
  báo D), nhập lại, rồi chạy `kiem_mau` trên ảnh đã giải nén VRAM (nén có thể sinh màu lẻ sát lõi đạn) — báo D2 nếu đỏ.

## Từ luồng D (Hình HD) — sửa review chéo lượt 2 (12 mục), 19/10/2026 16:20

Sinh lại `python3 tools/sinh_hinh/tat_ca.py --chi=D` → `--import` → `kg_import.py` (0 file cần sửa thêm). `test_hinh_kg.gd` 12 test đạt (3 test mới).
`kiem_mau.py` ĐẠT với **ΔE00 thuần** (nay là mặc định). **Không mở cửa sổ Godot trên Mac** — mọi kiểm của D chạy `--headless` + ảnh soát Python.

Đã sửa:
1. **Nổ / mực loang đặc mọi khung** (06 §0.1). `fx/no.png` khung 3–5 tan bằng **vỡ**: sao bị ăn thủng từ tâm (lỗ alpha 0, mép 1 px), lõi trắng co,
   vòng tiếp tuyến đứt từng cung (cắt giữa hai vòng), mảnh thoi văng ra; bỏ lớp mực loang a 0,5 ở tâm. `fx/chet.png`: mặt nạ ngưỡng cứng, mép sần
   ~1 px bằng nhiễu mịn, lỗ mực thủng thật, khung tan = lỗ lớn dần + giọt ít dần. Ô nổ nay **304** (6 × 304 = 1824). Test mới
   `test_fx_dac_va_nhu_sang`: mọi khung `no`/`chet` ≤ 2% px có hình mờ giữa khối (đo được 0,1–0,8%).
2. **Nổ nhũ = sao nghệ + bản nhũ in thêm**: đĩa dát nhũ sau sao (lộ giữa các tia, viền mực, hạt sáng), tia nhũ có lõi sáng, hạt lấp lánh NHU_SANG
   to (0,09–0,16 R) đổi chỗ mỗi khung; lõi trắng to hơn 14%. Độ sáng TB hàng `than` 0,529 ≥ `chay` 0,509 (test). Nhũ/khung vẫn dưới trần 5% màn
   của F (`test_giao_dien_m1` đạt).
3. **Lao**: ô **192**, thân dày 17 px (≈ 1,4 × mẫu), vành mực đều 3,5 px (nở mặt nạ), sống trắng rộng hơn, ba vệt tốc độ **như mẫu** (1,0 / 1,5 /
   0,9 × dai × 0,8 = mockup_tran), bản in mỏng nghệ quanh thân (thoi phẳng mép sần, không dốc sáng). Thân dời lên trước 2 logic để vệt có chỗ;
   tâm khung vẫn là vị trí đạn. `lao_sat_nung.png` cùng bố cục.
4. **Thuồng Luồng**: đốt là **ống mực liền** (đầu ống tròn nằm dưới mảnh trước, vảy cung đục trắng chạy theo thân, hai vây son lưng nhỏ dọc sống)
   — hết dáng chuỗi hạt/rết. **Đầu + mào to 1,5 lần** (`ti_dau` 1,5; phóng toạ độ, giữ bề rộng nét), hitbox lõi giữ hb 9. Đuôi ống thuôn + vây son
   chẻ to. Mảnh: `dau_ngam`/`dau_ha` 224, `dot` 112, `duoi` 160.
5. **Rồng Hóa Rồng dài thêm phía D**: đuôi ống thuôn tới −15,5 logic + vây nghệ chẻ dài (≈ −27), thêm vây lưng nhỏ; rồng ≈ 72 logic ở khoảng đốt
   10 (trước ≈ 64), ≈ 84 ở 14. Hitbox/bán kính chạm không đổi. Mảnh `duoi` 240.
6. **Cua Đá giơ càng**: hai càng dựng cao + dang ra ngoài thân (cánh tay đi qua neo bắn lõi, kìm ở trên), kìm mở toang có răng điệp, mai ngửa hở
   **yếm bụng nghệ nhạt**; bỏ vạch son trên mai. Khung đi: càng khép thấp. Đỉnh khung ra đòn cao hơn khung đi **11 logic** (test mới
   `test_cua_da_gio_cang` ≥ 8). Khung 160 × 152 (trước 152 × 120) — `khung_px`/`tam_px`/`neo_ban_ds_px` trong json; khoá logic không đổi.
7. **Bỏ "cần cửa sổ"**: xoá `tools/xem_shader_d.gd`. Shader kiểm bằng mô phỏng CPU (`kg_xem._tinh_anh` → `tools/out/xem_tinh_anh_cpu.png`)
   + test hằng số; ảnh GPU thật: Pixel 3 (`tools/pixel3.sh choi --canh=tinh_anh --anh=/đường/dẫn/x.png` rồi `lay_anh`). Mục D 19/10 cũ đã gạch.
8. **Nén VRAM**: `kg_import.py` đặt `compress/mode=2` + `high_quality` (BPTC máy tính / ASTC 4×4 điện thoại; `import_etc2_astc` đã bật) cho tờ HD
   của D trong `NEN_VRAM_THU_MUC` (nhan_vat, quai, trum, fx, ho_ve, vat_pham), trừ `dan/`; xoá `.md5` để `--import` nhập lại ngay. Rồng
   11,8 MB → 2,9 MB (+ mip). Đã thử headless: nạp được, `get_image()` trả ảnh nén → `decompress()` (view của F đã làm). Test: `test_mipmap_bat`
   kiểm cả nén; `test_co_to_trong_tran` (cạnh ≤ 2048; 4 tờ 16 hướng tạm ≤ 4096 — xem F.2).
9. **Đĩa đạn địch cỡ mockup**: bán kính ngoài 4r + 6 px (18/22/26; đạn r 4 = đúng mockup r 15 + vành), vành 3 px + quầng 3,5 px cố định ngoài
   hitbox; ô đều **56**, `khung_theo_hang` [40, 48, 56] = ô vừa khít cắt giữa ô; `ti_le_hien` 1. Test cập nhật.
10. `kiem_mau.py` **mặc định ΔE00 thuần** (06 §2); luật nới chỉ khi `--san-de76` (`--de00-thuan` cũ vẫn nhận). `test_kiem_mau_hd`: thiếu
    Python/numpy trên CI (biến `CI`) là **lỗi**, máy dev vẫn cảnh báo. Shader: test ghi rõ giới hạn (headless = Dummy, không dựng được ảnh).
11. Xoá `fx/the_hoi_mau.png` (`chung.bo_dang_ky`), bỏ `sinh_the_hoi_mau_tam` và `KHONG_QUET_LOI_FILE`.
12. **Ốc Con**: vỏ viền mực dày (1,2), đỉnh vỏ son, miệng vỏ mực đậm, xoắn đậm hơn — tách khỏi cát ở 33%.

Bác / để lại (lý do):
- Mục 8 "chia `rong_nuoc` thành tờ ≤ 2048" và mục 3 "ô 192" **chưa xếp 8 × 2**: `chain_view._add_piece` cắt `x + col × w` và
  `bullet_view._make_dir_set` cắt `d × kp.x` một hàng — D xếp 2 hàng bây giờ là vỡ hình trong game. D đã ghi `cot`/`hang` (16/1) vào mỗi mảnh và
  tờ lao; F đọc xong (F.2) thì D đổi một hằng là ra 2048 × N, rồi bỏ danh sách tạm `CHO_XEP_8X2` trong test. Hiện cạnh: rồng 3840, Thuồng Luồng
  3584, lao 3072 — nén VRAM bù bộ nhớ (rồng 2,9 MB), GPU di động hiện nay nhận 4096.
- Mục 5 "rồng phủ ≥ 6 ô": phía hình đã kéo hết mức hợp lý (đuôi dài hơn nữa thì là một thanh cứng không uốn theo chuỗi, ô mảnh > 256). Phần còn
  lại do lõi: 4 đốt × khoảng 10. Cần trưởng nhóm + C + A chốt `hoa_rong_khoang_dot` 14 (≈ 84 logic) hoặc 5–6 đốt (≥ 96).
- Mục 3 "quầng nghệ như mẫu": mẫu là quầng tròn dốc mềm (`quang` mu 2); D in thành **thoi phẳng mép sần** alpha 0,42 — giữ cảm giác quầng mà
  không là phát sáng kỹ thuật số (06 §0.1).

### → Luồng F (`bullet_view.gd`, `chain_view.gd`, `world_view.gd`) — làm sớm, hai mục đầu đổi cỡ thấy ngay
1. **`BulletView.ENEMY_VIS_SCALE = 1`** (json `dan/dan_dich_*.png` › `ti_le_hien` 1): đĩa nay vẽ đúng cỡ mockup; giữ 1,4 thì đạn to hơn mockup
   ~40% (vành mực dày 4,2 px). Tuỳ chọn đỡ overdraw: cắt ô vừa khít `khung_theo_hang[row]` ở giữa ô 56 (`Rect2i(col × 56 + (56 − s) / 2,
   row × 56 + (56 − s) / 2, s, s)`, quad `s × ti_le`). Đuôi đạn: `ENEMY_VIS_SCALE` cũng đang nhân vào `s` đuôi (dòng 191).
2. **Đọc `cot`/`hang`** để D xếp 8 × 2 (≤ 2048): `_make_dir_set` → `Rect2i((d % cot) × w, (d / cot) × h, w, h)` (`cot` của tờ lao);
   `ChainView._add_piece` → `src = Rect2(m.x + (col % cot) × w, m.y + (col / cot) × h, w, h)` (`m.cot`, `m.hang`; thiếu thì 16 / 1).
   Hiện 16 / 1 nên đổi xong vẫn y như cũ. Xong báo D.
3. Cỡ đã đổi, view đọc json nên **không cần sửa**: lao ô 192 (quad 48 logic), nổ ô 304, Cua Đá 160 × 152, Thuồng Luồng đầu 224 / đuôi 160,
   rồng đuôi 240. Soát nhanh trên Pixel 3: lao không bị cắt, đầu Thuồng Luồng không lệch so với hitbox.
4. `fx/no.png` / `fx/chet.png` nay **đặc mọi khung** (tan bằng vỡ/lỗ) — đừng nhân alpha mờ dần: `world_view.gd:1687`
   `fx_over.play("chet", at, "", 0.0, 0.6, 0.6)` (quái biến mất) đang alpha 0,6 → để 1,0 (thu nhỏ thì giữ scale).
5. Hóa Rồng hết: dùng hàng `than` (đã sáng hơn, có đĩa nhũ) — "sao xám mờ" GĐMT §2.1.6 là alpha mờ dần của khung cuối, nay khung cuối đặc.

### → Trưởng nhóm + Luồng C / A
- Chốt `hoa_rong_khoang_dot` (10 → 14) hoặc số đốt rồng (4 → 5–6) cho tiêu chí "rồng ≥ 6 ô" (GĐMT C5). Hình đã vẽ kín cả 10 lẫn 14; nhiều đốt hơn thì
  `chuoi` lặp `than_sau` (F đã hỗ trợ). So: `tools/out/xem_rong_kg.png` (2 con trái khoảng 10, 2 con phải 14).

### → Luồng D2
- `kg_import.NEN_VRAM_THU_MUC` (D giữ): muốn nén `nen_phong`/`vat_the`/`ui` thì báo D thêm thư mục (D2 đã ghi cho A/M ở mục 16:10). Nén có thể sinh
  màu lẻ sát lõi đạn — `kiem_mau.py` đọc PNG gốc, không đọc bản nén.
- `kiem_mau.py` nay mặc định ΔE00 thuần: tờ D2 hiện đạt (min 20,5 `nen_phong/c1_01/trieu.png`). Tờ mới nhớ gọi `kg_khung.giu_cach_dan` trước khi lưu.

### → Luồng Q
- **Không chạy Godot có cửa sổ trên Mac để soát hình D** (chủ dự án phàn nàn 19/10). Soát mắt bằng ảnh: `tools/out/xem_tran_kg.png` / `_33`,
  `tong_hop_kg_fx.png` (nổ thường/nhũ, mực loang), `tong_hop_kg_quai.png` (Cua Đá khung 2, Ốc Con), `xem_rong_kg.png`,
  `tong_hop_kg_trum.png`. Trong game: chỉ trên Pixel 3 (`tools/pixel3.sh`).

### → Trưởng nhóm (tài liệu)
1. 06 §2: kiểm màu nay đúng văn bản (ΔE00 thuần mặc định); luật nới max(ΔE00, 0,3 × ΔE76) còn là đề xuất (`--san-de76`).
2. 06 §0.2 nhũ: ghi "nổ bậc Thần = sao nghệ + bản nhũ in thêm (đĩa dát sau sao, tia nhũ, hạt sáng)", không tô cả sao bằng nhũ.
3. 06 §3.2 / HUONG §5: đạn địch bán kính ngoài 4r + 6 px (cỡ mockup), vẽ 1 : 1; lao ô 192 (vệt dài như mẫu).
4. 06 §3.3 Thuồng Luồng: đầu vẽ 1,5 × hitbox, thân ống liền. HUONG §11: tờ 16 hướng xếp 8 × 2 khi F đọc `cot`/`hang`.

## Từ luồng B (Quái và trùm) — dọn lớp công cụ AIKit theo A→B 15:55, 19/10/2026

- Đã xóa `AIKit.chase_dir`, `AIKit.clear_nav_cache`, `_tool_nav` (A đã gỡ cột `aikit` khỏi `do_quai_ket.gd`). Thay bằng `AIKit.clear_spot_cache()`, chỉ bỏ
  đệm ô bắn của `shoot_spot_dir`. Test tất định đổi sang `world.nav.invalidate()` + `AIKit.clear_spot_cache()`; test hướng so `AIKit.nav_dir` với
  `NavField.new().dir_toward` trên cùng lưới (`test_ai_dieu_huong.gd`, `test_ai_vat_the.gd`).
- Kiểm (chỉ headless, không mở cửa sổ Godot trên Mac): `run_tests` 338 test / 28.315 kiểm tra, 5 lỗi, cả 5 ở F
  `test_giao_dien::test_so_noi_khong_chong_khong_alpha`. `--loc=test_ai` 62 test 0 lỗi, `--loc=test_trum` 18 test 0 lỗi. `phat_lai` khớp 3/3 cả hai bản
  ghi (không cần `--ghi-lai`). `mo_phong --lan=60 --seed=1 --bot=trung_binh --ho-so=res://tests/ho_so/trong.json --dung-phong=11 --kiem-phat-lai`: phát lại
  khớp 60/60, quái kẹt 3/2.701 = 0,11% (tổng 4 s), qua phòng 10 50%, Thuồng Luồng hạ trung vị 39,7 s, `lan_troi` trúng 29. `do_quai_ket`: nav 0/8.150
  cặp kẹt.

### → Luồng A
- `API.md` dòng 111: bỏ câu "(`chase_dir` / `clear_nav_cache` chỉ còn là lớp mỏng cho `tools/do_quai_ket.gd`.)", thêm `clear_spot_cache` (bỏ đệm ô bắn).

### → Luồng F
- `test_giao_dien::test_so_noi_khong_chong_khong_alpha` còn đỏ 5 kiểm tra (số nổi 1 và 2 đè nhau, bước 0–4): đây là 5 lỗi duy nhất của suite.

### → Luồng C / trưởng thiết kế
- Thuồng Luồng trung vị 39,7 s (60 lượt), dưới 45–75 s của 02 §13. Đề nghị tăng máu 5–10% vẫn chờ chốt.

## Từ luồng E (Âm thanh): sửa review chéo lượt 2, 19/10/2026

Chỉ chạy headless, không mở cửa sổ Godot nào trên Mac. `run_tests` lúc E xong: **340 test, 28.363 kiểm tra, 0 lỗi** (F đã sửa
`test_so_noi_khong_chong_khong_alpha`, nên con số "5 lỗi của F" trong báo cáo E trước đã cũ). `assets/am/hieu_ung` có **49 file wav** (14 id
`m1_vat_the`), không phải 51 như báo cáo trước ghi.
- **Hợp đồng chuỗi lõi ↔ luật âm**: thêm `test_am_thanh::test_hop_dong_ten_vat_the`. Mọi `khi.state` của `tide_changed`/`clam_changed` phải nằm trong
  `Props.TIDE_NAMES`/`CLAM_NAMES`, mọi `khi.kind` của `prop_hit`/`prop_broken` và `khi.tile` của `enemy_action`/`player_waded` phải nằm trong
  `Grid.TILE_NAMES`. Thêm `test_vat_the_world_that`: World thật (dùng helper của `test_core_vat_the`) đi qua `AudioDirector.match_event`. Vò dầu lần lượt
  ra cộc, vỡ + ngòi (không kèm cộc) rồi nổ; một chu kỳ triều ra bọt, ào, rút; sò ra mở rồi nhả ngọc. Luồng A đổi tên trạng thái thì test đỏ, không còn câm.
- **`sfx_coc` bỏ lớp "rắc" thớ gỗ**, chỉ còn cốc + kẽo kẹt, vì cọc đáy không phá được (THIET_KE_MAN §3.4). Đã sinh lại riêng `sfx_coc` (`tat_ca.py --chi=sfx_coc`,
  `kiem_am` 0 lỗi). Ngoài wav đó, `danh_sach.json` chỉ đổi `mo_ta` và README đổi theo; 48 wav còn lại trùng từng byte.

### → Luồng Q
- Chấm (e) trên loa với `sfx_coc` mới: Cá Kiếm húc cọc phải nghe như "va trúng", không như "gãy", và khác `sfx_dam_da`.

### → Trưởng nhóm (tài liệu): vẫn chờ, E không sửa vì không phải file của E
- 06 §0 và §7.3 theo mục "→ Trưởng nhóm (tài liệu)" của E (M1 Khắc gỗ). Có hai chỗ đã đổi: sự kiện tự suy nay chỉ còn `player_waded` (`enemy_crashed` đã bỏ,
  Cá Kiếm tự phát `enemy_action dam`), và `sfx_coc` là "cốc + kẽo kẹt". Tổng hiệu ứng hiện có 49 (06 §7.3 ghi 42), `sfx_the_lat` = lật giấy dó,
  `sfx_chon_the` = đóng triện son (không còn Mõ), thêm lớp `kem` nhũ vàng.

## Từ luồng F (View HD) — sửa mục D/D2/Q/chơi thử còn mở + hiệu năng Pixel 3, 19/10/2026 16:40

**Không mở cửa sổ Godot nào trên Mac** (chủ dự án phàn nàn 19/10): mọi kiểm trên Mac chạy `--headless`; ảnh và đo có vẽ chỉ trên Pixel 3
(`tools/pixel3.sh`, giữ máy tên `luong-F`, đã trả). `run_tests` lúc F xong lượt sửa: 350 test / 28.456 kiểm tra / 0 lỗi, `phat_lai` khớp.
(Lần chạy cuối 16:39 có 1 đỏ `test_core_replay` m0b_c1 — do B đang sửa `ai_kit.gd` / `thuong_luong.gd` sau 16:3x, không phải F; B chạy `--ghi-lai`.)

Đã sửa:
- `test_so_noi_khong_chong_khong_alpha` (D2/A báo đỏ): số chí mạng dập ×1,6 lấn số bên cạnh → `_stack_above_alive` tính theo tỉ lệ dập lớn nhất
  của nhãn mới và tầm còn lại của nhãn đang sống (`_popup_reach`).
- D → F.1/F.2/F.4: `BulletView.enemy_vis_scale` đọc `ti_le_hien` (= 1, bỏ ×1,4); cắt ô vừa khít `khung_theo_hang` (quad 10/12/14 px logic, đỡ tô
  thừa); tờ lao + `ChainView._add_piece` đọc `cot` (8 × 2 đọc đúng) → **D đổi được hằng xếp 8 × 2 và bỏ `CHO_XEP_8X2`**; `chet` khi quái biến mất alpha 1.
- D2 → F.1/F.2: rào chắn nền nướng lệch lưới (`WorldView.baked_matches_grid`, lệch → tile dự phòng + `push_warning`, `stale_art_rooms`); bỏ mã
  chết `KEY_SHRINE` / `KEY_LAMP` / `_lamp_tex`.
- Pixel 3 lượt 0: **giấy** đọc texture nhiễu 64 × 64 thay ~29 `sin()` mỗi pixel; **Hóa Rồng 139–160 draw call** → chấm vòng chạm là một texture
  (trước: 2 `draw_circle` × 14 chấm × 4 đốt); vòng sóng / Trống Đồng vẽ bằng `draw_primitive` (`FxView.draw_ring/draw_dot`). Cờ mới
  `--do-hieu-nang --rong` (Hóa Rồng liên tục) + dòng "Khung trễ (> 20 ms)".
- Chơi thử: Long Quân bị quái sát dưới chân che → bản nhìn xuyên (GĐMT C3); bảng Hồi sinh / Kết quả là tờ in (răng cưa mép, nét đục, triện son —
  T6); cận chết = hai vệt son loang mép sần ở hai góc chéo thay viền mờ toàn màn (T7); cần điều khiển = vòng mực nét đứt, bỏ đĩa xám (T8); Hồi sinh
  thiếu Ngọc ghi "Đang có N Ngọc — cần 30" (nc2 §3.6); Miếu máu đầy ghi "Máu đã đầy" + thẻ in nhạt, vẫn chọn được (N3); HUD "Phòng x/10" theo
  `--het-sau` (N4); Kết quả hết lát cắt chưa hạ trùm không ghi "Thuồng Luồng đã bị trừ" (GĐMT §5); mẹo Thuồng Luồng: bỏ "bốn tảng đá" (c1_phu chỉ có
  mỏm đá vách), thêm mẹo chạm thân (N2, nc2 §3.7).
- Test mới `tests/test_giao_dien_kg.gd` (10 test).

Đo Pixel 3 (APK debug, máy ấm 51–54 °C, throttle 1), cảnh xấu nhất 900 khung: **khung TB 16,6 ms (60 fps, máy ép vsync)**, khung trễ 1,9%,
p99 26,7 ms, draw call 59 (lượt 0: 26 fps, p99 46,7 ms). Có Hóa Rồng liên tục: TB 17,1 ms, khung trễ 8,8%, draw call 59–68 (lượt 0: 139–160).
Ảnh soát trên máy: trận phòng 1, Kết quả (tờ in + triện), cận chết — nằm ở scratchpad của phiên, không đưa vào repo.

Còn mở:
- 07 §10 trên Pixel 3 chưa đạt trọn: Hóa Rồng 8,8% khung trễ, draw call đôi lúc 61–68; p99 < 16,7 ms không đạt được khi Android ép vsync
  (đề nghị trưởng nhóm/Q đọc "60 fps ổn định" theo % khung trễ). Lượt sau: tách draw call lúc rồng bằng `--an=` trên máy.
- Thanh máu nhỏ trên đầu Long Quân (nc2 §3.2) giữ theo 05 §3; chữ mô tả thẻ 7 px (nc2 §3.3) chưa đổi — chờ chấm trên máy.
- Thân Thuồng Luồng theo spline (GĐMT T3) chưa làm.

### → Luồng D
- F đã đọc `cot`/`hang` (bullet_view, chain_view): xếp `rong_nuoc` / `thuong_luong` / `lao` 8 × 2 (≤ 2048) bất cứ lúc nào.

### → Luồng Q (`docs/TESTING.md`)
- Cờ `--do-hieu-nang --rong`; dòng "Khung trễ" của PerfProbe. Đo lại trên Pixel 3 khi máy nguội, rút sạc.
- Chấm trên máy: vệt son cận chết (có che quái góc không), cần nét đứt, bảng Kết quả / Hồi sinh mới.

### → Trưởng nhóm (tài liệu)
- 05 §3/§4.7/§4.8 và 02 §12: cận chết = hai vệt son góc chéo (không viền toàn màn); bảng Hồi sinh ghi lý do khi thiếu Ngọc; HUD "Phòng x/10" ở lát cắt M1.
- 07 §10: ghi cách đọc 60 fps trên máy ép vsync (khung TB ≈ 16,7 ms + % khung > 20 ms).

## Từ luồng B (Quái và trùm): sửa review chéo (Thuồng Luồng chạm khi trồi, test đệm, thời gian hạ), 19/10/2026

Chỉ chạy headless, không mở cửa sổ Godot nào trên Mac. `run_tests` **352 test, 28.478 kiểm tra, 0 lỗi**. `phat_lai -- --ghi-lai` đã chạy vì đổi luật có
chủ ý: `m0b_c1.json` `a17b8c60…` (bản ghi này tới phòng 10, diễn biến trùm đổi), `m1_c1.json` `9571c802…` giữ nguyên, khớp 3/3 cả hai.
- **Thuồng Luồng chạm không né được lúc trồi** (`thuong_luong.gd`): vết bot cho thấy 2/3 lần `hoan_hao` trúng `cham` (Thường) rơi đúng bước hết VE.
  Ở bước đó `_lay_on_ring` + bật hitbox làm chuỗi xếp lại dọc vòng ngay trên người đứng sát mép, không có báo trước. Sửa: mỗi lần mảnh bật lại từ
  lặn (hết VE, trồi giữa bờ ở đòn B, hủy đòn), mảnh nào hiện ra trong vùng chạm của người chơi thì `chain.contact[j]` = 0 (**vẫn bị bắn trúng**).
  Mảnh đó chạm lại khi người chơi ra khỏi vùng chạm của nó. Mảnh đang bơi tới vẫn chạm như thường. Thêm test
  `test_trum::test_troi_o_mep_khong_cham_oan` (bỏ sửa thì đỏ 3). `luyen-trum --bot=hoan_hao` 20 seed: Thường **3 → 0** lần trúng; Ác Mộng vẫn 4
  `cham`, 0 chết. Cả 4 lần đều do **chuỗi đang bơi** chạm bot: đầu lướt C 160 px/s quẹo góc trên phải (3 seed trùng diễn biến), và một lần bot tự đi
  vào đốt sau khi hết bất tử rồng. Đây là lỗi dự đoán của bot (mục C dưới), không phải đòn không né được.
- **Test đệm ô bắn** (`test_ai_vat_the::test_tat_dinh_tren_so_do_co_vat`, `test_ai_dieu_huong::test_bo_dem_tim_duong_khong_doi_dien_bien`): bỏ
  kiểu chạy xen kẽ a/b. World `a` chạy hết N bước một mình với đệm bình thường, sau đó `b` chạy riêng, xóa đệm trước mỗi bước, rồi so băm. Thêm
  `test_dem_o_ban_theo_lan_vo_vo`: làm vỡ vò qua `Props.on_bullet` giữa hai lần gọi `shoot_spot_dir`, rồi so với kết quả dựng mới. Kiểm thử đột biến
  (bỏ `grid.version` khỏi khóa đệm) thì test mới đỏ. Lưu ý: test tất định trên 5 sơ đồ **vẫn xanh** khi đột biến (nhịp đổi ô đích 30 bước che mất),
  nên chỉ test mới bắt được lỗi đệm cũ.
- **Thời gian hạ Thuồng Luồng 38,9 s** (review): chưa đổi máu. Nguyên nhân đo bằng bản sao project trong scratchpad (không sửa file repo), cấu hình
  `--lan=100 --seed=1 --bot=trung_binh --ho-so=res://tests/ho_so/trong.json --dung-phong=11`, mỗi lần đổi một yếu tố:

  | Biến thể | Hạ trung vị | Hạ được | Qua phòng 10 |
  |---|---|---|---|
  | Hiện hành (máu 1.200) | **39,5 s** | 66% | 47% |
  | `c1_phu` cũ (HEAD, trước khi G đổi lúc 15:54: thêm mỏm đá hai bờ, bờ hẹp còn 2 ô) | 42,9 s | 69% | 49% |
  | `RING_OUT` = 0 (vòng bơi ở tâm ô `~`) | 43,0 s | 72% | 51% |
  | Số kỹ năng chỉnh thử 18/10 (Đa Tia 0,75, Liên Xạ 0,45, Chim Lạc 0,8, Né Đòn 12/22%) | 52,3 s | 56% | 38% |
  | `bat_tu_sau_hoa_rong` 0,4 (thay cho 1,0) | 39,5 s | 62% | 45% |
  | Máu 1.380 (+15%) | 44,8 s | 62% | 44% |

  Từ 42,6 s (C lần 4) xuống 39,5 s là do **sơ đồ `c1_phu` mới** (−3,4 s): bờ hẹp nên bot đứng sát hồ hơn, bắn trúng cả đầu lẫn đốt.
  `RING_OUT` 6 px góp thêm khoảng 3,5 s. Nó có chủ ý (03 §6: đứng sát mép thì chạm được thân), B giữ. Yếu tố lớn nhất so với 45,7 s ngày 18/10
  là C đưa Kim/Hỏa về số 02 §7.2 (+12,8 s nếu quay lại số cũ). Con số 45,7 s cũ đo **không có** `--ho-so`. Cùng cấu hình đó hôm nay ra 42,1 s
  (30 lượt).
  DPS: dòng "DPS hiệu dụng trung vị 24,4" của `mo_phong` tính **cả trận thua**. Riêng trận hạ được, trung vị là **30,4** (+45% so với 21 ở
  02 §11.1, vượt ngưỡng 25%). Theo 02 §13, trường hợp này phải sửa bảng §11.1 trước rồi mới tính lại máu, không chỉ tăng máu.
  `--luyen-trum --bot=trung_binh --lan=30`: máu 1.200 ra 49,9 s (hạ 80%), máu 1.380 ra 54,3 s (hạ 67%).

### → Luồng C / trưởng thiết kế (quyết định, B làm ngay khi có)
1. Chọn một trong ba: (a) sửa 02 §11.1 theo DPS đo được (≈ 30 ở phòng 10), rồi tính lại máu, cho thấy 1.200 → khoảng 1.700 mới ra 55 s. Nhưng
   máu 1.380 đã làm tỉ lệ hạ giảm 66 → 62%, và trùm đã là đòn kết liễu nhiều nhất (24/53 lần chết), nên phải giảm sát thương đòn A/B cùng lúc.
   (b) Ghi trong 02 §13 rằng thời gian trùm phụ đo bằng `--luyen-trum` (hiện 49,9 s, ĐẠT). (c) Giữ số, chấp nhận trung vị 40 s ở M1. B đề nghị (b)
   vì lượt đầy đủ chỉ tính trận thắng, nên có thiên lệch sống sót. B **không** tự tăng máu. Chốt xong thì B sửa `assets/data/trum/thuong_luong.json`,
   rồi chạy `--ghi-lai` và đo lại cả hai cấu hình.
2. `tools/mo_phong.gd`: đề nghị in thêm "DPS trận hạ được" bên cạnh "DPS hiệu dụng" (trung vị hiện tính cả trận thua, nên dễ đọc nhầm khi đối chiếu
   02 §11.1).
3. Bot (`bot_brain.gd` ≈ dòng 565): mọi mảnh chuỗi đang được dự đoán theo `e.vel` của **đầu**. Ở góc vòng, đuôi và đốt đi hướng khác đầu, đầu lướt C
   thì quẹo, nên bot `hoan_hao` bị chạm (4 lần ở Ác Mộng). Đề nghị tính vận tốc **từng mảnh** từ `chain.pos` bước trước. Lỗi này nằm ở bot, đòn
   vẫn né được.

### → Luồng G
- `c1_phu` 15:54 làm trùm phụ chết nhanh hơn khoảng 3,4 s (bảng trên). Không cần đổi lại. Chỉ báo để G biết tác dụng phụ khi đổi bờ hồ.

### → Luồng A
- `API.md` dòng 111: vẫn còn câu "(`chase_dir` / `clear_nav_cache` chỉ còn là lớp mỏng cho `tools/do_quai_ket.gd`.)". Hai hàm này đã xóa. A bỏ câu
  này, thêm `AIKit.clear_spot_cache()` (bỏ đệm ô bắn của `shoot_spot_dir`, dẫn xuất, không vào băm) vào danh sách hàm AIKit.

## Từ luồng F (View HD): sửa review chéo lần 3 (hiệu năng Hóa Rồng, so ảnh 33%, thẻ), 19/10/2026 ~17:00

Chủ dự án hỏi lại vì sao game vẫn mở cửa sổ trên Mac. Lần này F **không** mở Godot có cửa sổ (`--always-on-top`, `--write-movie`) trên Mac:
chỉ chạy test headless. Mọi việc đo hoặc chụp trên máy giao cho luồng thử Pixel 3 (mục → Q bên dưới).

**F đã sửa**
1. `src/view/fx_view.gd`: `_draw` vẽ hoạt cảnh gom theo tờ (`DRAW_ORDER`: song → vet → xoay → bao → chet → trung → no → nhat). Mỗi tờ
   là một khối liền. Trong cùng tờ vẫn giữ thứ tự thêm vào. Vòng in bằng code vẫn vẽ hết một lượt trước mọi tờ. Trước đây vet/song/no/trung
   xen kẽ lúc Hóa Rồng nên mỗi lần đổi tờ thành một draw call. Thêm `draw_sequence()` cho test.
2. `src/view/chain_view.gd`: vệt phụ gần đầu rồng (uid −1, F tự thêm, không có trong đặc tả) đổi từ 0,05 s sang 0,1 s
   (`TRAIL_HEAD_EVERY`). Vệt sau đuôi giữ 0,05 s đúng ghi chú `khung_hinh.json`. Lúc Hóa Rồng bớt khoảng 1/4 số hoạt cảnh `vet` (đỡ CPU).
3. `src/ui/card_pick.gd`: thêm `no_widow()` và `wrap_lines()`. Khi dòng cuối của mô tả chỉ còn một chữ, hai chữ cuối được nối bằng U+00A0,
   nhưng chỉ khi việc nối không làm tăng số dòng. Đã kiểm tra headless: TextServer 4.7.2 không ngắt ở U+00A0. Chí Mạng giờ ra
   "…sát thương / chí mạng". Bánh xe Ngũ hành dời xuống, cách thẻ cuối 22 px (trước là 12 px).
4. `tests/test_giao_dien_m1.gd`: thêm `test_fx_gom_theo_to` (thêm xen kẽ 10 hoạt cảnh thì mỗi tờ đổi đúng một lần; DRAW_ORDER phủ đủ SHEETS)
   và `test_mo_ta_the_khong_le_chu` (mọi kỹ năng, tiếng Việt, cỡ và bề rộng thật).
5. `run_tests.gd` headless: **354 test, 28.509 kiểm tra, 0 lỗi**. Băm m0b_c1 đã khớp lại, nghĩa là có luồng đã `--ghi-lai`. F không đụng
   phát lại.

**F bác hoặc giữ**
- ChainView "vẽ hết mảnh cùng tờ liền nhau": phần này đã đúng sẵn. Lớp Normal gom theo thứ tự trùm (tờ `trum/*`), rồi vòng chấm rồng
  (một texture chấm), rồi mảnh rồng (tờ `rong_nuoc`). Mỗi loại là một khối, không xen kẽ, nên tối đa 3 lô. Lớp Flash có material
  `chop_trang` riêng nên không gộp với Normal được (khác material thì khác lô), và chỉ có mảnh khi đang chớp. Không đổi gì.
- Bánh xe Ngũ hành: **giữ**. 06 §0 bảng "Giữ bố cục: bánh xe Ngũ hành, 3 bậc thẻ, băng chữ" đã yêu cầu nó. Chỉ còn thiếu dòng tương ứng
  trong 05 (mục → trưởng nhóm).
- MultiMesh cho vệt bọt: không làm. Sau khi gom theo tờ, mọi `vet` đã nằm trong một lô `draw_texture_rect_region` liên tiếp, nên MultiMesh
  không bớt thêm draw call mà chỉ thêm độ phức tạp. Nếu Pixel 3 vẫn > 60 thì F làm tiếp, kèm số liệu.

### → Q (luồng thử Pixel 3)
1. Build APK mới (sau 17:00) rồi đo lại `chay --do-hieu-nang --rong`. Cần: draw call tối đa ≤ 60, p99, % khung trễ. Ghi số vào báo cáo
   Pixel 3. Nếu vẫn > 60 thì kèm thời điểm và cảnh nặng nhất (số quái, số hoạt cảnh FX nếu công cụ in ra) để F biết lô nào còn tách.
2. Chụp `--canh=the` với bể có thẻ Quý và Thần (Song Kỹ), so với `mockup_the.png` ở 100% và 33%. Xem lại dòng mô tả Chí Mạng và vị trí
   bánh xe.

### → Trưởng nhóm
1. 07 §10: chốt cách đọc "60 fps ổn định" khi máy ép vsync (tính theo % khung trễ hay p99 < 16,7 ms). Tới khi có quyết định, F coi p99 < 16,7 ms
   là tiêu chí và báo **CHƯA ĐẠT** cho tới khi Pixel 3 đo được.
2. 05 (màn chọn thẻ): thêm "bánh xe Ngũ hành nhỏ góc dưới phải, thắp hành đã có kỹ năng", lấy theo 06 §0.

### → D2 / G (nền phòng): so ảnh 33% phòng 1 với mockup_tran
Ảnh của người review (Pixel 3, `--seed=5 --phong=1 --bat-tu --tu-dong --cho=7`):
`/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad/revF/t33.png` (game),
`/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad/revF/m33.png` (mockup).
Thư mục scratchpad là tạm, nên chép ảnh vào `bao-cao/anh-…` nếu cần giữ. F đã xem và đồng ý với người review. Ở 33%, phòng 1 nhạt và rời
hơn mockup: bãi cát lớn một màu, giữa phòng không có điểm nhấn (mockup có lửa, lưới, thuyền, bờ sóng cắt chéo). Dải khoảng 84 px logic dưới
hàng đá đáy (ngoài phòng) trông như cát đi được. Đề nghị: (a) phủ mực hoặc làm tối vùng ngoài phòng phía dưới; (b) đặt một điểm nhấn 8–12 ô
ở giữa phòng 1 (THIET_KE_MAN). Lớp view của F (HUD, vòng chân, lao, đạn, giấy) ở 100% bám mockup. Lưu ý: mockup là cảnh phòng 7 đông quái.
So công bằng thì cần thêm một ảnh phòng 5–7 đang đánh (giao Q).

## Từ agent TÍCH HỢP (lượt 2, chỉ Pixel 3 + headless) — M1 Khắc gỗ, 19/10/2026 ~17:15

**Không mở cửa sổ Godot nào trên Mac.** Chủ dự án hỏi "sao tao vẫn thấy chạy game trên máy mac??", nên lượt này đi phòng 1 → 10 trên
**Pixel 3** (`tools/pixel3.sh`, giữ máy tên `tich-hop`, đã trả). Trên Mac chỉ chạy `--headless`. APK build lúc 16:54.
- Bot `--tu-dong=gioi --seed=7 --bat-tu --toc=2 --dem-an-toan=24`, quay `screenrecord` 2 × 178 s: **QUA PHÒNG 10** (4:20, hạ 54 quái), log máy
  0 `SCRIPT ERROR` / `E/godot`. Nền HD nướng hiện đúng cả 9 phòng thường + Miếu + `c1_phu` (c1_05 là hang đá `san: hang`, tối 0,55: đúng nền
  nướng, không phải tile dự phòng). Có vật tương tác kèm hình: lưới (c1_08), nước nông (c1_03), vò dầu nổ (c1_04), triều lên xuống (c1_07), cọc
  đáy (c1_09). **Miếu phòng 5**: "đi tới bàn thờ để dâng hương" → Thần khí Trống Đồng. **Thuồng Luồng phòng 10**: dải tên, thanh máu, mẹo.
- `hoa_rong.txt` trên máy: dragon → rồng tự lao, trùm 1153 → 1084, máu người không đổi, hết rồng có **nổ nhũ vàng** (đĩa nhũ + tia + hạt sáng).
  Ghi chú: lệnh `anh` trên máy giữ kịch bản khoảng 2–3 s (mã hóa PNG 1080 × 2160), nên trong bản quay hình đứng yên. Đó là công cụ chụp,
  không phải khựng của game.
- `--canh=the`: thẻ có biểu tượng HD mới (Xuyên Giáp / Thủy Độn / Sóng Chậm, nhãn bậc, hành, nút Đổi thẻ, bánh xe Ngũ hành).
- Âm: app có track OpenSL `state:started`, FrmRdy đầy, 0 underrun. **Âm lượng media loa của máy đang là 0** (`STREAM_MUSIC speaker: 0`), nên
  người chơi thử sẽ không nghe thấy gì. Đây không phải lỗi game. Tăng âm lượng máy trước khi chấm âm.
- Headless: `run_tests` **354 test, 28.509 kiểm tra, 0 lỗi**. `phat_lai` khớp 3/3 (`m0b_c1` `a17b8c60…`, `m1_c1` `9571c802…`, không cần
  `--ghi-lai`). `do_quai_ket` nav **0/8.150** cặp kẹt. `mo_phong --lan=40 --seed=1 --bot=trung_binh --ho-so=trong.json --dung-phong=11
  --kiem-phat-lai`: phát lại 40/40 khớp, quái kẹt **0/1.804**, qua phòng 10 45%.
- Ảnh: `bao-cao/anh-2026-10-19-m1-tich-hop-pixel3/` (`bot_seed7_phong1_10_moi6s.png`, `bot_seed7_phong3_9_moi2s.png`, `hoa_rong_het_no_nhu.png`,
  `hoa_rong_giua.png`, `the_bieu_tuong.png`).

Đã làm (mục nhỏ, thay luồng khác):
1. **Gỡ nguồn gây mở cửa sổ trên Mac.** Tài liệu vẫn dạy agent chạy `GODOT --path . --always-on-top` nên các agent cứ mở. Đã sửa:
   - Thêm khung **CẤM chạy Godot có cửa sổ trên Mac** vào `docs/TESTING.md` §2, `docs/BUILD.md` §4 và `tests/kich_ban/README.md`.
     Lệnh mẫu đổi sang `tools/pixel3.sh chay …`. TESTING §3 "Chơi thử trên Mac" ghi đã bỏ.
   - `README.md` dòng "Chơi thử" (cũ ghi "Trên macOS… Pixel 3 dành cho game khác") và 07 §9.4 / §9.5 (2 lệnh + câu `--always-on-top`) đổi theo.
   - 23 dòng chú thích "Chạy: GODOT --path . --always-on-top -- …" ở `tests/kich_ban/*.txt`, `bao-cao/choi-thu/*.txt`, `showcase.gd`,
     `perf_probe.gd`, `do_hieu_nang.gd` đổi thành `tools/pixel3.sh chay …`. Chỉ đổi chú thích, mã không đổi.
2. B → A: `API.md` dòng 111 bỏ câu `chase_dir` / `clear_nav_cache`, thêm `AIKit.clear_spot_cache()`.
3. Đối chiếu các mục Q → A/F của lượt bot 1, cả bốn **đã có trong mã**:
   - `kiem vat_the` / `kiem vo_dau` (`ScriptInput.check_value`).
   - `nut Đổi thẻ` chờ World nhận, không nhận thì báo lỗi (`main._press_reroll`).
   - `nut <thẻ>` chờ hết chống chạm nhầm (`_press_card`).
   - Rồng bay qua `~` (`move_circle(..., true)` + `land_player`).

### → Trưởng nhóm / người viết prompt workflow
- Prompt agent còn ghi "chạy có cửa sổ … `--always-on-top` … `--write-movie`". Bỏ khỏi mẫu prompt và thay bằng Pixel 3 (`TESTING.md` §5).
  Quay khung dùng `tools/pixel3.sh quay <giây ≤ 180> <file.mp4>` rồi `ffmpeg` cắt ảnh trên Mac.

### → D2 / G (giữ mục F 17:00, không chặn M1)
- Màn Pixel 3 (logic 270 × 540) thừa khoảng 90 px dưới hàng đá đáy. Dải này vẫn là cát sáng, trông như đi được (thấy ở mọi phòng trong bản quay).
  Mockup_tran không có hàng đá đáy, cát chạy tới mép màn.

### → Q
- Chấm âm (e) trên Pixel 3: nhớ tăng âm lượng media của máy (đang 0).

## Từ người chơi 2 (lượt 1 làm lại, chỉ Pixel 3 + headless) — 19/10/2026 18:40
Báo cáo: `bao-cao/2026-10-19-m1-choi-thu-nguoi-choi-2-lan1.md` (thay bản 14:57 chạy cửa sổ trên Mac). Không mở cửa sổ Godot nào trên Mac.
- **Pixel 3 mất khỏi USB từ ~17:50** (không còn trong `adb devices` lẫn `ioreg`), chờ tới 18:33 chưa về. Cần cắm lại cáp / kiểm pin (chủ dự án / trưởng nhóm).
- → B / A / F: Thuồng Luồng phục kích ngay sau Hóa Rồng vẫn giết người mới (§4.1: 40 → dragon → 20 → 0).
- → D / G / F: rồng và Thuồng Luồng chưa đạt mockup_trum ở 33% (§4.2).
- → B / C: vò dầu 0/214 lần nổ trúng người chơi trong 90 lượt bot; đòn kết liễu chủ yếu là chạm thân (§5).
- → F: lệnh `anh` treo vô hạn dưới `--headless`.

## Từ Q (kiểm bằng máy M1 lượt 1, chạy lại chỉ headless + Pixel 3) — 19/10/2026 18:50
Báo cáo: `bao-cao/2026-10-19-m1-bot-lan1.md` (thay bản 15:12 đã chạy kịch bản + `--do-hieu-nang` **có cửa sổ trên Mac**). Lượt này không mở cửa sổ nào trên Mac.
- Headless đạt hết: `run_tests` 354 test / 28.509 kiểm tra / 0 lỗi; `phat_lai` 3/3 khớp cả hai bản ghi; 340 lượt bot 0 `SCRIPT ERROR`;
  `trung_binh` hồ sơ trống qua phòng 10 **50,0%** (300 lượt); `hoan_hao` 0 chết ở Thuồng Luồng (20 luyện trùm + 20 trọn lượt); quái kẹt nav 0%, trong trận 0,07%;
  `do_hieu_nang` TB 395 / 422 µs, 10 phút 5,34 s.
- **Chưa làm được**: 10 kịch bản chạm + `pixel3.sh hieu_nang` — Pixel 3 vẫn mất USB lúc 18:44 (cùng triệu chứng người chơi 2 ghi ở trên). Cần cắm lại máy.
  Q chạy lại bằng `/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad/q/phone.sh`.

### → F
- `src/main.gd:483` lệnh `anh` chờ `frame_post_draw` → kịch bản treo vô hạn dưới `--headless` (không hết giờ 120 s). Đề nghị bỏ qua `anh` (in cảnh báo)
  khi `DisplayServer.get_name() == "headless"`, để phần `kiem` của mọi kịch bản chạy được trên Mac mà không mở cửa sổ.

### → C / trưởng nhóm (cân bằng, không chặn M1)
- Thuồng Luồng hạ trung vị 39,5–42,8 s với `trung_binh` (< 45 s của 02 §13).
- `hoa_chim_lac` +25,8 / [có−không +18,3] ngoài ±15; `tr_buoc_nhanh` [−17,0], `tr_toc_danh` [−15,8].
- `c1_01` sạch 9,1 s, lệch > 30% trung vị bể (13,6 s): cố ý cho phòng 1 hay cần thêm quái?

### → G / A
- Vò dầu rái: 608 lần nổ / 300 lượt, **0 lần trúng người chơi** (≥ 2 quái 37 lần): mặt "phía mình" của bẫy hai phía chưa xảy ra.

## Từ người chơi 1 (lượt 1 làm lại, chỉ headless + ảnh Pixel 3 của người khác) — 19/10/2026 18:45
Báo cáo: `bao-cao/2026-10-19-m1-choi-thu-nguoi-choi-1-lan1.md` (thay bản 15:07 chạy cửa sổ trên Mac). Không mở cửa sổ Godot nào trên Mac. Điểm 6/6/6/6, CHƯA ĐẠT.
- Pixel 3 vẫn không có trên USB lúc 18:33–18:43; tôi đã `tha` khóa. → Chủ dự án / trưởng nhóm: cắm lại máy. → Q: `giu` báo ngay khi `adb` không thấy máy.
- → D / F: Hóa Rồng không có cao trào (T1). → G / D: phòng Thuồng Luồng nhạt nhất chương ở 33% (T4). → F: dải cát 90 px thừa trên Pixel 3 (T5).
- → B / C: Thuồng Luồng chênh độ khó (bot `de` hạ 25%, `trung_binh` mất 28,5 máu ở phòng 10; tôi né đều chết sau 30 s, Long Khí đầy đúng lúc chết) (T2, T3).
- → A / G: chơi tay đứng cạnh vò dầu 25 s, 0 lần nổ (T6). → A: thêm `kiem so_do`. → Q: kịch bản cần cờ chọn sơ đồ; `--seed=7 --phong=4` giờ không còn vò dầu.

## Từ luồng E (Âm thanh) — dung lượng APK (bot lượt 1: debug 91,5 MB > 80 MB 07 §10) — 19/10/2026 18:50
Chỉ chạy headless trên Mac, không mở cửa sổ. Đo `unzip -lv export/android/lac_long_quan_debug.apk` (bản build 17:19), số là dung lượng **nén trong APK**:
- Hình 59,5 MB (65%) · engine `libgodot_android.so` debug 25,5 MB + `libc++` 0,45 · `classes.dex` 1,96 · **âm 2,66 MB** (49 hiệu ứng QOA 0,92 + 3 nhạc OGG 1,74; trần nhạc 12 MB) · còn lại ~1,3.
- Âm (luồng E) chỉ 2,9% APK, hiệu ứng đã `compress/mode=2` (QOA) — **E không đổi gì**: bớt âm không cứu được 11,5 MB mà làm hại cảm giác đánh.
- Engine release (`android_release.apk` mẫu 4.7.2, arm64) 24,0 MB → bản release chỉ bớt ~1,5 MB so với debug: **release vẫn ~89–90 MB nếu không sửa hình**.

### → D (`assets/`)
- 12 `nen_phong/*/nen.png` (1216×2496) đang `compress/mode=0` (lossless) → ~3,0–3,3 MB **mỗi tấm**, cộng ~37 MB (40% APK, lưu `Stored` không nén thêm).
  Thử `cwebp -q 85` tấm `c1_01`: 0,63 MB (q 75: 0,40 MB). Đề nghị nền phòng đổi `compress/mode=1` (lossy WebP) với `compress/lossy_quality` ≈ 0,85 →
  bớt ~30 MB, APK ước ~60 MB. Cần D so ảnh 100% / 33% với `mockup_tran.png` **trên Pixel 3** (vân giấy + nét khắc dễ lộ vệt khối WebP ở vùng mực phẳng).
- Tiếp theo: `dao_cu.png` ×12 (~6 MB lossless), `rong_nuoc` 4,3 MB + `thuong_luong` 3,4 MB (ASTC, xem lại khổ ảnh), `the_ky_nang` 0,86 MB.
### → M (`export_presets.cfg`, `BUILD.md`)
- Trước M5 build preset release và đo lại; `include_filter="*.json"` đang kéo mọi JSON (vd. `assets/am/danh_sach.json` 28 KB) — nhỏ, không gấp.

## Từ luồng T (sửa theo lượt thử 1, chỉ headless) — 19/10/2026 ~19:00
Chủ dự án hỏi lần nữa "sao tao vẫn thấy chạy game trên máy mac??". Lúc kiểm (19:00) **không có cửa sổ Godot nào của Lạc Long Quân trên Mac**
(chỉ có `battle_demo.gd --headless` của dự án khác). Tài liệu đã bỏ lệnh có cửa sổ (mục tích hợp 17:15), nhưng chỉ dựa vào việc agent đọc tài liệu.
Lượt này chặn bằng mã. T không mở cửa sổ nào và không dùng Pixel 3 (máy vẫn mất USB).
1. `src/main.gd` (→ F): `_ready` gọi `cam_cua_so_mac(OS.get_name(), DisplayServer.get_name(), env LLQ_CHO_CUA_SO_MAC)`. Nếu là macOS và không
   `--headless`, game in `LỖI: CẤM chạy game có cửa sổ trên Mac…` rồi thoát mã 4 ngay (`GODOT --path .`, `--always-on-top`, `--write-movie`, nút
   Play của editor). Cửa sổ chỉ chớp rồi tắt. Headless, Android, iOS chạy như cũ. `LLQ_CHO_CUA_SO_MAC=1` **chỉ dành cho chủ dự án**, agent
   không được đặt. Test: `tests/test_chan_cua_so_mac.gd`.
2. `tools/pixel3.sh` (→ Q): `giu` báo lỗi và thoát 1 ngay khi `adb` không thấy máy (không lấy khóa, không xếp hàng chờ một máy không có).
   Trong lúc chờ lượt cũng kiểm lại máy. Mọi lệnh đụng máy dùng chung `co_may`.
3. Headless: `run_tests` **355 test, 28.516 kiểm tra, 0 lỗi**. `phat_lai` khớp 3/3 cả `m0b_c1` (`a17b8c60…`) và `m1_c1` (`9571c802…`), không `--ghi-lai`.

### → Chủ dự án / trưởng nhóm
- Pixel 3 (`89NX0C3U2`) vẫn không có trên USB lúc 19:00 (`adb devices` rỗng). Cắm lại cáp và mở khóa máy; thử chạm "Cho phép gỡ lỗi USB" nếu máy hỏi.
  Mọi việc chạm, chụp, quay, đo hiệu năng đang chờ máy.
### → Q / M
- TESTING.md §2 và BUILD.md §4: thêm một dòng vào khung CẤM: "game tự thoát mã 4 nếu mở có cửa sổ trên Mac".


## Từ F (sửa sau chơi thử M1 lượt 1, chỉ headless — Pixel 3 vẫn không có trên `adb devices` lúc 18:50) — 19/10/2026 19:05
Không mở cửa sổ Godot nào trên Mac. Chưa xem được trên máy thật: **Q / GĐMT kiểm lại bằng `pixel3.sh` khi máy về.**
- C1 nhấp nháy bất tử: không còn ẩn sprite; nhịp tắt là alpha 0,45 (`WorldView.BLINK_ALPHA`). Test `test_bat_tu_khong_an_nguoi_choi`.
- C2 / T1 Hóa Rồng (phần F): kích hoạt = chậm khung 0,25× trong 0,15 s (`Juice.DRAGON_SLOW_*`, thuần hiển thị) + tối 30% 0,1 s (đã có) +
  băng giấy mép rách "HÓA RỒNG" ở đáy màn 0,6 s, gạch nhũ mảnh dưới chữ, triện son "TRỪ YÊU" (`Hud._draw_dragon_band`, như mockup_trum)
  + vòng và vụn nhũ quanh Long Quân. Khóa mới `ui.hoa_rong.ten` trong `localization/chuoi.csv`. **Hình rồng (to, chữ S, 4 đốt) vẫn là việc D.**
- Số chồng nhau: đòn cùng quái + cùng kiểu trong 0,1 s CỘNG vào một số (`WorldView.popup_damage`). Chí mạng đã có mộc son + dập ×1,6 từ bản 16:27
  (ảnh của người chơi 2 là bản 14:57). Test `test_so_cung_quai_gop`.
- Nổ nhũ che vạch báo trước: `TelegraphsTop` (viền + "!") đã vẽ trên FxOver từ bản 16:27; thêm test thứ tự lớp.
- T5 dải cát thừa dưới hàng đá đáy: lớp `VachDuoi` phủ vách mực (mép răng đục, vệt dao khắc) từ y = 416 tới mép dưới màn, mọi tỉ lệ màn.
  → D2: không cần đổi nền nướng; nếu muốn dùng dải này cho HUD dưới (bánh xe Ngũ hành) thì báo F.
- T4 trúng đòn: bỏ viền gradient, thay bằng 4 vệt son loang góc co dần trong 0,2 s (`draw_ink_blot`, như cận chết).
- T5 cần điều khiển: núm là đĩa giấy điệp đặc + vành mực + chấm mực (`JoystickView.draw_knob`), vòng nét đứt mực đậm hơn (0,85).
- Lệnh `anh` dưới `--headless`: đã có người sửa ở `main.gd` lúc 18:48 (bỏ qua + cảnh báo), F giữ nguyên.

## Từ C (sửa theo bot / người chơi thử lượt 1, chỉ chạy headless) — 19/10/2026 20:10
Không mở cửa sổ Godot nào trên Mac (chỉ `--headless`: mo_phong, run_tests, phat_lai, kịch bản chạm bỏ lệnh `anh`).
- **Cân bằng kỹ năng (02 §13 ±15)** — sửa `assets/data/ky_nang.json` + **02 §7.2 / §11** + `tests/test_ky_nang.gd` (CHOT_02_KY_NANG) cùng lúc:
  yếu đi Đa Tia ×0,85→0,7, Liên Xạ 75→45%, Chim Lạc Lửa 120%/1,4 s→75%/1,6 s; mạnh lên Bắn Ngược 100→120%, Thủy Độn 8/15→12/22%,
  Nảy Tường −10%/lần→0, Rắn Nước 45→70%, Lửa Thiêu 18/26→24/34%, Chí Mạng +8%/+20%→+10%/+25%, Bước Nhanh 12→15%, Hơi Rồng 30→40%.
  A/B 400 lượt `trung_binh` hồ sơ trống, seed 101–500, cùng lúc trên cùng data của mọi luồng (cờ mới `mo_phong.gd --ky-nang-thu=<file>`):
  | | số cũ | số mới |
  |---|---|---|
  | kỹ năng lệch nhất | Liên Xạ +15,5 (có−không +21,0) | Liên Xạ +14,1; mọi kỹ năng trong ±15 |
  | Thuồng Luồng hạ trung vị (02 §13: 45–75 s) | 44,4 s | **52,0 s** (`hoan_hao` 20/20 hạ, 0 trúng, 58,9 s) |
  | DPS hiệu dụng phòng 10 (bảng §11.1: 21) | 24,7 | 21,9 |
  | qua phòng 10 (M1: 45–65%) | **74,8%** | **66,2%** |
  → **B / trưởng nhóm:** tỉ lệ qua phòng 10 nhảy từ 47,7% (19:45) lên 74,8% với SỐ KỸ NĂNG CŨ trong khoảng 19:45–20:00 — do đổi quái/trùm
  của B lúc đó (`quai.json` 19:54, `thuong_luong.gd` 19:47; `ca_kiem:cham` gần hết trong đòn kết liễu, `test_trum` đang đỏ 29 lỗi: đòn A 8 thay 10,
  đòn B không trồi). Số mới của C kéo xuống 8,6 điểm nhưng vẫn 66,2% (> 65%). Khi B xong thì chạy lại
  `tools/mo_phong_song_song.sh 6 --lan=300 --seed-dau=101 --bot=trung_binh --ho-so=res://tests/ho_so/trong.json --dung-phong=11`; bot đã khóa, nên nếu
  vẫn > 65% thì chỉnh ở quái / trùm / ngân sách, không chỉnh bot.
  → **trưởng thiết kế:** cột "Phòng 20" bảng 02 §11.1 và máu Ngư Tinh (M2) tính theo DPS cũ (ví dụ §11 nay ≈ 52 thay vì 80) — tính lại ở M2.
  → **F:** mô tả thẻ đọc số từ `tham_so` nên tự đúng; riêng "Nảy Tường" nay ra "mỗi lần ×1" (`he_so_moi_lan` 1,0) — nên đổi chữ thành "không giảm sát thương" khi hệ số = 1.
- **c1_01 sạch 9,1 s "lệch quá 30%"**: không phải lỗi sơ đồ. c1_01 là `so_do_phong_1`, luôn chỉ có B(1) = 5 điểm quái (02 §8), bể phòng 2–9 có B = 6–9.
  Theo giây mỗi điểm ngân sách c1_01 = 1,82 s/điểm, bể = 1,65–1,79 (trong ±30%). `mo_phong.gd` + `tong_hop_mo_phong.py` nay bỏ sơ đồ chỉ-phòng-1
  khỏi trung vị bể và so nó theo s/điểm (`bot_sim` ghi thêm `ngan_sach` mỗi phòng). → **G / trưởng nhóm:** phòng 1 dễ là cố ý theo 02 §8; không cần đổi.
- **Thời gian phòng chiến đấu 14–15 s (02 §13: 25–45 s)**: C KHÔNG đổi ngân sách B(r) ở M1 — gấp đôi quái sẽ làm hỏng tiêu chí M1 (3) và `test_core.gd` (A ghi
  cứng B(1) = 5). → **trưởng thiết kế** quyết ở M2: đổi mục tiêu 02 §13 cho chương 1, hay tăng B(r) / thêm đợt.
- **Hết Hóa Rồng cạnh Thuồng Luồng (T3)**: đã có sẵn `long_khi.bat_tu_sau_hoa_rong` = 1,0 s (02 §3) + B `lan_troi.cho_sau_rong` 0,6 s. Chạy lại headless
  `nc2_l1_thuong_luong_b.txt --seed=5 --phong=10 --long-khi=60` (bỏ dòng `anh`, `kiem mau` mỗi 0,1 s): rồng 17,0 → 18,9 s, đòn trồi 20 máu ở 20,4 s
  (1,5 s sau khi hết rồng, sau vòng đỏ 0,6 s), rồi bơi vòng 10 + 10 → chết 24,1 s. Không còn là "đánh ngay khi vừa hiện lại"; chết vì đứng yên trong
  vòng báo trước. → **B (T2):** nếu muốn người mới sống hơn thì giảm st `lan_troi` 20 → 15 hoặc ≥ 1,2 s nghỉ giữa hai đòn có hitbox thân.
  → **A (tùy chọn, T3):** đẩy người chơi lùi 24–32 px khỏi thân trùm khi hết rồng (`long_khi.gd`, không phải file của C).
- **Vò dầu trúng người chơi**: số đếm đã có (`vo_dau_trung_ta`): 1 lần / 615 nổ / 300 lượt. → G / trưởng thiết kế như ghi chú của Q 18:50.
- **Hiệu năng / kịch bản chạm Pixel 3**: không thuộc C. → **Q:** Pixel 3 (`89NX0C3U2`) đã có lại trong `adb devices` lúc 20:08 — chạy lại `pixel3.sh hieu_nang` + 10 kịch bản.
- → **A (đề nghị, chặn cửa sổ trên Mac triệt để):** `main.gd::cam_cua_so_mac` chỉ thoát SAU KHI cửa sổ đã bật lên (chủ dự án vẫn thấy chớp cửa sổ, kể cả
  khi chạy `-s res://tools/...` không `--headless`). Có thể đặt trong `project.godot` `display/display_server/driver.macos="headless"` (Godot 4.7 có
  khóa này: `default,macos,headless`) để mọi lần chạy trên Mac không tạo cửa sổ; chủ dự án mở thật thì thêm `--display-driver macos`. Cần A kiểm
  editor có bị ảnh hưởng không trước khi đổi (C không chạy thử vì cấm mở cửa sổ).

## Từ luồng A (sửa theo lượt thử 1, chỉ headless) — 19/10/2026 ~19:20
Không mở cửa sổ Godot nào trên Mac, không dùng Pixel 3 (vẫn mất USB). Mọi lần chạy đều `--headless`.
1. **Hết Hóa Rồng không có cửa sổ bảo vệ**: đã có sẵn, không cần đổi. `long_khi.bat_tu_sau_hoa_rong` = **1,0 s** (`LongKhi.end_dragon`, test
   `test_core_m1` "+1,0 s bất tử sau Hóa Rồng"), lớn hơn 0,4–0,5 s mà báo cáo đề nghị. Đã ghi rõ vào 02 §2.3 (đoạn "Cửa sổ bảo vệ khi hết rồng").
   Lần lại chuỗi chết của người chơi 2 (`nc2_l1_thuong_luong_b.txt --seed=5 --phong=10 --long-khi=60`, headless, bản 19:10):
   hết rồng ở 19,77 s (bất tử 60 bước), đáp xuống (72, 184), cách chỗ hóa rồng (136, 392) khoảng 220 px. Vòng đỏ `lan_troi` **bắt đầu ở 20,75 s**,
   tức 0,98 s sau khi hết rồng, lúc bất tử còn 1 bước. Đòn trúng ở 21,35 s (40 → 20). Ở bản này vòng đỏ **không** hiện lúc còn là rồng nữa.
   Người mới vẫn chết vì đáp xuống chỗ lạ, mất 1,6 s định hướng rồi đứng yên trong vòng. Đề nghị B tính từ điều này (mục → B).
2. **Vò dầu bị bỏ dở còn 1 máu** (T6, "đứng cạnh vò 25 s, 0 lần nổ"): lần lại `nc1_l1_vo_dau.txt --seed=5 --phong=3 --bat-tu`. Tự ngắm có bắn vò (3,13)
   lúc 1 Tôm Binh cách vò 17 px. Nhưng 2 đòn cách nhau khoảng 1 s, đòn 2 tới lúc quái đã bước ra 28 px (hoặc người chơi né sang chỗ mất đường bắn),
   nên vò bị bỏ lại với 1 máu. `World.select_aim`: vò **đang bắn dở** giờ đếm quái trong vòng nổ **+ `tu_ngam.vo_dau_giu_them` (16 px)**, nên bắn nốt đòn 2.
   Vò còn nguyên vẫn cần quái trong đúng 28 px. Ngòi 0,6 s và vòng đỏ giữ nguyên. Khóa mới trong `assets/data/vat_the.json`, 07 §5, API. Test mới trong
   `test_tu_ngam_giu_vo_dau_ban_do`. Với kịch bản trên, đổi này chưa đủ làm vò nổ, vì Tôm Binh giữ cự ly 64–120 px và không đi qua vò. Phần còn lại là việc G và B.
3. `kiem so_do` (N3): `ScriptInput.check_value` trả id sơ đồ phòng (vd. `c1_03`, `-` nếu chưa có). API §ScriptInput, test trong `test_core_m1`.
4. Lệnh `anh` dưới `--headless` (→ F, N4): `main._capture` bỏ qua và in cảnh báo, không treo nữa. Đây là bản sửa mà F ghi "18:48".
   Sau sửa, chạy được trọn `nc2_l1_thuong_luong_b.txt` headless, có đủ `kiem`.

### → B
- Thuồng Luồng sau Hóa Rồng: lõi đã cho 1,0 s bất tử. Đề nghị đòn `lan_troi` không **bắt đầu** vòng đỏ trong `bat_tu_sau_hoa_rong` + 0,6 s sau
  `dragon_ended`, nghĩa là đòn trúng sớm nhất khoảng 2,2 s sau khi đáp. Nếu muốn, A thêm `World.dragon_ended_step` để B đọc khỏi phải nghe sự kiện.
- Vò dầu "nổ cả hai phe": Tôm Binh (`ban_thang`) có thể ưu tiên bắn vò dầu khi người chơi đứng trong 28 px của vò và có đường bắn tới vò.
  `props.is_aim_target` cùng `World.grid.prop_cells` đọc được. Hiện chỉ 25/126 lần nổ là do đạn quái (bot `trung_binh`, 60 lượt), và 0 lần trúng người chơi.
### → G
- Đặt vò dầu trên lối trường dòng của quái cận chiến (Cua Đá, Cá Kiếm), không đặt ở chỗ Tôm Binh đứng bắn (64–120 px). Phòng `c1_03`
  (vò ở (3,13), (11,6)): Tôm Binh không bao giờ đi qua.
### → Q
- Kịch bản headless giờ dùng được `anh` (bỏ qua) và `kiem so_do`. Người chơi 1 cần `--so-do=` để chọn sơ đồ: việc này cần F (cờ trong `main.gd`)
  và A (`RoomRunner` nhận id ép). Khi cần, báo A.
5. Headless 20:11: `run_tests` **363 test, 28.931 kiểm tra, 0 lỗi**. `phat_lai` khớp 3/3 cả hai bản ghi (`m0b_c1` `b939d48b…`, `m1_c1` `11cfcc09…`; bản ghi đã được `--ghi-lai` sau khi B/C đổi luật, đã gồm thay đổi tự ngắm của A).

## Từ G (sửa sau kiểm thử + chơi thử M1 lượt 1, chỉ headless — không mở cửa sổ Godot nào trên Mac, không dùng Pixel 3) — 19/10/2026 ~20:30
Headless: `run_tests` **363 test, 28.931 kiểm tra, 0 lỗi**; `phat_lai` khớp 3/3 (`m0b_c1` `b939d48b…`, `m1_c1` `11cfcc09…`).
1. **Hồ Thuồng Luồng `c1_phu` (T4, GĐMT 14):** bỏ hồ chữ nhật 6 × 10. Hồ chữ S hạt đậu **112 ô** (= 1/3 sàn trong), hàng 4–20, thùy trên lệch phải,
   thùy dưới lệch trái. Mỏm đá liền vách che đạn đuôi; mỏm "đầu rắn" (điểm nhấn chính) là khối # 3 × 3 bờ phải hàng 16–18. Bốn góc phòng là cát
   (test đòn B đuổi tới góc). Nền đã nướng lại (`kgd_phong.py c1_phu`). Bờ đá nửa chìm, sóng và bọt bờ do bộ nướng tự sinh theo mép hồ mới.
2. **Đường bơi cong, thân không gãy 90°.** Sơ đồ có khóa mới `duong_boi`: mảng [x, y] px logic, khép kín, chiều kim đồng hồ, 60 đỉnh, chu vi 683 px.
   Sinh bằng `tools/sinh_duong_boi.py c1_phu --ghi` (mới): mặt nạ hồ làm mượt σ 7 px, đường đồng mức cách mép 8 px. Kết quả cách mép ô nước 2,3–9,5 px,
   góc gãy mỗi đỉnh ≤ 33°. `test_phong::_kiem_duong_boi` kiểm mọi điểm nằm trên ô `~`.
   - **→ B (đã sửa thay, cần B xác nhận):** `ThuongLuongAI` nay đọc `duong_boi` của sơ đồ đang chơi (`_map_path`). Vòng là đường gấp khúc
     (`ring_pts`, `ring_cum`). `_ring_point` tìm nhị phân, `_ring_nearest` chiếu lên từng đoạn, `_lay_on_ring` xếp chuỗi qua mọi đỉnh.
     Sơ đồ không có `duong_boi` thì dùng hộp bao như cũ. `ring_min`/`ring_max` vẫn còn, nay là hộp bao của vòng.
     Đã sửa theo: `test_trum` (vòng = duong_boi; chạm sát mép; chọn đốt ở đoạn ít cong), `test_ai_dieu_huong` (đặt `w.room.map_id = "c1_phu"`
     trước khi sinh trùm trong sandbox; nếu không, vòng hộp bao cắt qua đá).
     **Đổi luật cần B chốt:** ở đoạn bờ thẳng, vòng cách mép 8 px. Người đứng sát mép cách vòng 13 px, nên chỉ đầu (13) chạm được, đốt (10) thì không.
     Ở góc mỏm cát, ví dụ (59, 219), cả đầu lẫn đốt chạm được. Muốn đốt chạm dọc mọi bờ thì chạy lại với `--cach 4`; khi đó góc gãy lên ~45°.
     Đo A/B 80 trận `--luyen-trum` `trung_binh` (cùng dữ liệu trùm, chỉ đổi hồ): hồ cũ hạ 96%, −37,9 máu, 55,6 s; hồ S hạ 100%, −33,1 máu, 56,1 s.
   - **→ A:** thêm `duong_boi` (tùy chọn, chỉ phòng trùm có hồ) vào lược đồ sơ đồ ở 07 §5. `test_phong`: trần phần lấp của `phu` nới lên 55%
     (`LAP_TOI_DA_PHU`), vì viền + hồ 1/3 đã là 46%.
   - **→ D / F (T4, phần không thuộc G):** đầu Thuồng Luồng to ≥ 1,5 lần, mang đỏ son, thân để vệt sóng mực khi bơi. Vẽ thân theo spline: vị trí
     đốt nay đã nằm trên đường cong. Gầm mở đầu 1 s đã có trong lõi (`mo_dau.gam`).
3. **`c1_01` mỏ neo chắn cửa (người chơi 2, lỗi nhỏ 1):** mỏ neo lùi sang cột 5–7. Cột 8–9 hàng 1–11 thông, đi lên bên phải neo là thẳng vào cửa (8, 0).
   Các ràng buộc test/kịch bản cũ vẫn giữ: P, cửa 6–8, đá hàng 12, cột 6/9/10. Nền đã nướng lại.
   **→ D2:** vẽ lối dẫn (dấu chân / đá lát) từ giữa phòng vòng bên phải neo lên cửa. Nhớ GĐMT T7 còn muốn điểm nhấn ra giữa khung hơn.
4. **`c1_03` áp lực phòng 3:** giữ ưu tiên Tôm Binh ×3 nhưng thêm `gioi_han tom_binh 4`, để không còn 6 Tôm Binh cùng bắn.
   Đo lại 100 lượt bot `de` phòng 1–4: c1_03 −18,1 máu, chết 6,1%. Ngang c1_07 (−17,4 / 8,4%) và c1_08 (−19,9 / 4,1%). Số "−26,8" trong báo cáo là của bản cũ.
5. **Vò dầu "phía mình" (G/A):** `c1_05` thêm vò dầu thứ 3 ở (5, 20), sát vũng nước nông trái sảnh dưới. Đứng trong vũng thì được tốc đánh và
   có vò làm chỗ nấp, nhưng đạn quái bắn vỡ vò ngay cạnh người đang bị làm chậm 25%. 100 lượt `trung_binh`: 256 nổ (đạn quái 68), ≥ 2 quái
   16 lần, **trúng người chơi vẫn 0**.
   - **→ C:** bot trừ điểm mọi ô gần vò dầu (`w_jar_near`), nên bot gần như không bao giờ đứng cạnh vò. Vì vậy số "nổ trúng người chơi" của bot
     không đo được mặt phía mình của bẫy. Người thật thì có đứng cạnh vò. Đề nghị: mức `de` / `trung_binh` giảm hoặc bỏ `w_jar_near` khi vò chưa cháy.
   - **→ trưởng thiết kế / B:** về luật: ngòi 0,6 s, vòng 28 + hb 4. Người ở sát vò (13 px) chạy đủ tốc 72 px/s sau phản xạ 0,2 s thì luôn thoát.
     Chỉ khi đứng trong lưới (−40%) mới dính. Muốn bẫy thật sự hai phía thì có hai cách, ngoài luồng G:
     (a) `vo_dau.ban_kinh` 28 → 32 (C đã đề nghị 32–36);
     (b) B cho Tôm Binh thỉnh thoảng nhắm vò dầu khi người chơi ở trong vòng nổ.
6. **Bot `trung_binh` hồ sơ trống qua phòng 10 = 79%** (100 lượt, lúc 20:10), vượt khoảng 45–65% của M1 (3). Thuồng Luồng hạ 85%, trung vị 53,9 s.
   Phần lớn do lượt dịu trùm của B/C chạy song song (nghỉ 1,3 s, A 0,75–1,0 s, B 1,15 s; A/B ở mục 2 cho thấy hồ mới chỉ dịu hơn một chút).
   **→ B / C:** đo lại sau khi chốt số trùm.
7. Ghi chú: lần này G có chạy `tools/sinh_hinh/kgd_xem.py c1_phu`, nên đã ghi đè ảnh xem thử `tools/out/kgd_so_sanh_tran.png`, `kgd_the*.png`
   (chỉ là ảnh soát, không phải asset). **→ D2:** chạy lại nếu cần ảnh so sánh của mình.

## Từ B (Quái và trùm — sửa theo lượt thử 1, chỉ headless) — 19/10/2026 ~20:35
Không mở cửa sổ Godot nào trên Mac, không dùng Pixel 3. Mọi lần chạy đều `--headless` (run_tests, phat_lai, mo_phong, kịch bản + dò vết bản ghi).
1. **Thuồng Luồng bớt dồn máu (T2)** — `assets/data/trum/thuong_luong.json`: nghỉ giữa đòn 1,0 → **1,3 s**; A `boi_vong` 6 viên × 10 → **3 viên × 8**
   (`nhip` 1,0 s; báo cáo ghi "20 mỗi đòn" là đòn B, A vốn 10); B `lan_troi` vòng đỏ 0,6 → **0,75 s** (`bong` 1,15 s, bóng vẫn đuổi 0,4 s).
   `luyen-trum` 60 trận: `de` hạ **20% → 63%**, `trung_binh` −59 → **−35 máu**, 51 → 57 s (trong 45–75 s của 02 §13); `hoan_hao` 20/20, 0 lần trúng.
   Lượt trọn (80 lượt mỗi mức, hồ sơ trống): `de` hạ trùm 21% → **24%** (bot `de` vào phòng 10 chỉ còn ít máu; 2/3 trận chết vì A/B khi < 30 máu);
   `trung_binh` mất ở phòng 10 **26–28** (trước 21): vào phòng 10 với nhiều máu hơn và trận dài hơn 13 s, chứ không phải bị đánh dày hơn
   (tỉ lệ mất máu/giây ở luyện trùm giảm 1,16 → 0,62). Mục tiêu "`de` ≥ 40%, `trung_binh` ≤ 20" của người chơi 1 **chỉ đạt ở luyện trùm**.
2. **Không phục kích ngay sau Hóa Rồng (người chơi 2 §4.1)** — `cho_sau_rong` 0,6 → **1,2 s**. Vòng đỏ sớm nhất 1,6 s sau khi hết rồng
   (đúng mức A đề nghị: 1,0 s bất tử + 0,6 s), đòn trúng sớm nhất ~2,35 s. Đang là rồng thì bóng không chọn đích (đã có). Vòng đạn tỏa từ **đầu** vừa
   trồi, khe hở hướng về người chơi (đã có; thêm test). Chạy lại `nc2_l1_thuong_luong_b.txt --seed=5 --phong=10 --long-khi=60`: vòng đầu sau rồng mọc
   **2,4 s** sau khi hết rồng (trước 0,98 s). Người mới đứng yên không né chết ở 38 s thay vì 25 s.
3. **Chạm thân có báo (lỗi thường 1)** — Cua Đá (`khien.gd`): thân **không chạm** nữa. Bò tới khi mép cách mép ≤ 8 px thì **giơ hai càng**
   (`anim windup`, `enemy_action "gio_cang"`, mất giáp V = 1), vòng đỏ không mờ r = HB + 12 trong **0,5 s**, rồi **kẹp** 12 (`enemy_action "kep"`,
   nguồn `cham:cua_da`, id đòn **`kep`**), nghỉ kẹp 1 s. Cá Kiếm (`huc.gd`): lúc tiến **thôi áp sát** khi mép cách mép ≤ 24 px (`giu_khoang`), chỉ tới sát
   người bằng cú húc có vạch. Lượt trọn: `ca_kiem:cham` 67 lần / 60 lượt → ~0; `cua_da:cham` 56 → `cua_da:kep` ~20 / 40 lượt (có vòng đỏ).
4. **Vò dầu "phía mình" (lỗi thường 2, A/G → B)** — Tôm Binh (`ban_thang.gd`): lúc bắt đầu ngắm, có vò dầu còn nguyên cách người chơi ≤ 24 px
   (`vo_gan`) và bắn tới được thì **ngắm vò** với xác suất 0,5 (`ban_vo`, luồng `rng.ai`, chỉ rút khi có vò như thế). Vạch mờ chỉ thẳng vào vò.
   Đạn quái làm vỡ vò: 5–9 → **10–30** lần / 40 lượt. Bot vẫn ít khi dính nổ (1–2 / 160 lượt) vì bot né vòng đỏ 0,6 s và tránh ô gần vò (`w_jar_near`, G mục 5).
5. Test (luồng B): `test_trum` (số mới, chờ sau rồng 1,2 + 0,4 s, vòng đạn tỏa từ đầu), `test_ai_quai` (+3: kẹp có báo, né kẹp, Cá Kiếm giữ khoảng),
   `test_ai_ban_thang` (+1: bắn vò dầu cạnh người → nổ trúng người). Headless 20:40: `run_tests` **363 test, 28.931 kiểm tra, 0 lỗi**;
   `phat_lai` khớp 3/3 (`m0b_c1` `b939d48b…`, `m1_c1` `11cfcc09…` — bản ghi `--ghi-lai` lúc 20:10 đã gồm số trùm + AI quái của B, không cần ghi lại).
6. **Xác nhận G mục 2:** B đồng ý `ThuongLuongAI` đọc `duong_boi` (G sửa thay). Giữ luật "bờ thẳng chỉ đầu chạm được" — đúng 03 §6 (chạm khi sát mép).

### → Trưởng thiết kế (docs/03 §2.1, §3.2)
- Ghi số mới: Thuồng Luồng nghỉ 1,3 s; A 3 viên × 8 mỗi 1,0 s; B vòng 0,75 s, chờ 1,2 s sau Hóa Rồng. Cua Đá: thân không chạm, **kẹp có báo**
  (giơ càng 0,5 s, kẹp 12). Cá Kiếm giữ khoảng 24 px khi tiến. Tôm Binh có thể bắn vò dầu cạnh người chơi (50%).
### → C (cân bằng)
- Bot `trung_binh` hồ sơ trống **qua phòng 10 = 80–88%** (80 lượt, seed 101 và 201), vượt 45–65% của M1 (3). Lý do: phòng 2–9 bớt mất máu
  (Cua/Cá không còn chạm không báo: TB 7–10 thay vì 11–15 mỗi phòng) + trùm dịu. Đề nghị C bù độ khó **có báo** (ngân sách phòng 6–9, hoặc
  Tinh Anh sớm hơn), không trả lại chạm thân không báo. `de` vẫn chỉ qua phòng 10 12–20%: khoảng cách `de`–`trung_binh` nay rất rộng.
- `mo_phong` đếm `cua_da:kep` là đòn riêng; mẹo Kết quả vẫn đi nhánh "chạm thân" (nguồn `cham:`).
### → F
- Đã thêm `don.kep,kẹp càng,claw pinch` vào `localization/chuoi.csv` (dòng sau `don.cham`) và chạy `--import`. "Bị hạ bởi: Cua Đá (kẹp càng)".
  Nếu muốn mẹo riêng cho kẹp: "Cua giơ càng là sắp kẹp — lùi một bước rồi bắn lúc nó mất giáp".
### → E
- Sự kiện mới `enemy_action` của Cua Đá: `gio_cang` (bắt đầu 0,5 s báo) và `kep` (lúc kẹp). Nên có tiếng giơ càng / kẹp cạch.
### → D
- Kẹp dùng lại khung `windup` (mai hếch, hai kìm há) và `attack` của `quai/c1_cua_da.png`. Không cần khung mới; nếu có thì một khung "kìm khép" cho `kep`.
### → Q
- Kiểm lại trên Pixel 3: (a) Cua giơ càng có đọc được ở 33% không; (b) Thuồng Luồng sau Hóa Rồng; (c) Tôm Binh bắn vỡ vò cạnh người (phòng có `x`).

## Từ luồng D (Hình HD, gồm cả phần D2) — sửa sau chơi thử lượt 1 (rồng, Thuồng Luồng, nước nông, vách hang), 19/10/2026 ~20:20

**Không mở cửa sổ Godot nào trên Mac.** Trên Mac chỉ chạy `--headless` (import, `run_tests`, `phat_lai`) và ảnh soát bằng Python. Ảnh trong game
chụp trên **Pixel 3** (`pixel3.sh giu luong-D 12` → `cai` → `chay --canh=rong|trum`, `--phong=7` → `lay_anh` → `tha`, giữ máy ~2 phút, đã trả).
`run_tests` **363 test / 28.931 kiểm tra / 0 lỗi**. `phat_lai` khớp 3/3 cả hai bản ghi, không cần `--ghi-lai` (chỉ đổi hình). Sinh lại:
`tat_ca.py --chi=D`, `tat_ca.py --chi=D2` (nướng lại 12 phòng), `--import`. `kiem_mau.py` ĐẠT.

Đã sửa:
1. **Rồng Hóa Rồng vẽ lại theo mockup_trum** (`kg_trum.py`). Thân rồng liền dài ≈ 100 logic (6,2 ô): đầu to 1,6 lần, sừng giấy phân nhánh,
   râu dài, bờm 3 ngọn nghệ, mắt khắc chừa trắng (tròng nghệ). Thân chàm dày 20 logic, có dải vảy bụng giấy và vảy cung đục. Gai nghệ chỉ mọc
   ở lưng khúc cong, không còn vây cá rô. Đuôi có vây nghệ chẻ, nhũ chỉ là dải mỏng trong gai. **Chữ S nướng sẵn** (biên độ 9,5, bước sóng 50),
   cắt đúng 4 đốt khoảng 10 của lõi: chuỗi thẳng ghép ra chữ S, khi lái thì chuỗi uốn thêm theo vết. Hitbox, bán kính chạm và lõi không đổi.
   Ảnh soát: `tools/out/xem_rong_kg.png` (đặt cạnh mockup_trum và Long Quân) và `xem_tran_kg_33.png`.
2. **Thuồng Luồng**: đầu và mào to 1,9 lần hitbox (trước là 1,5). Mắt son có vòng giấy **khắc chừa trắng**, hàm dưới có dải **son**. Thân là ống
   mực dày ≈ 19 logic (TL_R 9,4; trước 6,8), kể vây son lưng ≈ 1,5 ô, vảy đục 4 hàng. Hitbox không đổi.
3. **`fx/song_nuoc.png` = bọt cuộn Đông Sơn**: vòng các cụm xoắn giấy viền mực nở ra, có cung sóng và giọt văng. Khung nào cũng đặc, khung cuối là
   cụm vỡ. Cỡ, số khung và fps giữ nguyên, view không phải sửa. Chỗ Thuồng Luồng trồi hoặc lặn và lúc Hóa Rồng bắt đầu, kết thúc đều dùng ảnh này.
4. **Nước nông `,` nướng như bờ hồ** (`kgd_canh.in_nuoc_nong(bo=True)`, `kgd_phong._mat_na_nong`). Đường bao vũng hữu cơ (bo theo bậc thang ô
   σ 30 px), lấp lỗ một ô giữa vũng. Lòng vũng là chàm nhạt có vân gỗ và sóng chữ S đục. Mép theo ngôn ngữ `in_bot_bo` (thu nhỏ, day 13):
   băng cát ướt sắc mép, chấm in, bọt điệp, nét mực đứt run tay, chuỗi cung vỏ sò. Hết ô phủ bậc thang và bóng mờ (c1_05, c1_07).
5. **Vách mép phòng và vách hang hữu cơ** (`kgd_phong._bao_vach_muot`). Làm mờ mặt nạ ô σ 26 px để bậc thang 45° thành đường chéo, thêm rung hai
   tầng, kẹp **lấn ra sàn ≤ 4 px logic** (chỉ ở góc lõm), quanh cửa giữ nguyên ô. `chan_phu.vach_min` thấp nhất 0,568 (c1_phu), vẫn ≥ 0,5 (test).
   Phòng tối (hang): mảng tối nay chỉ nhân mực một nửa, phần còn lại in **gạch mực chéo** theo bậc sáng, để đá lát không còn đục bẩn. Tia nắng
   là **băng giấy mép sần** in phủ, có nét đục điệp dọc băng.
6. Tờ 16 hướng **≤ 2048**. `lao` / `lao_sat_nung` xếp 8 × 2. Chuỗi đốt xếp theo khối, mỗi mảnh có `cot`/`hang` riêng (bộ xếp `_xep`). Tờ chuỗi
   in thưa hơn để vừa 2048²: rồng `px_logic` 3,0 (`ti_le` 0,333), Thuồng Luồng 3,5 (0,2857). View đọc `ti_le` và `cot` nên không phải sửa.
   Test `test_hinh_kg`: bỏ `CHO_XEP_8X2`, đọc ô theo `cot`/`hang`, `px_logic` trong [3, 4], và **khoảng/số đốt nướng sẵn của rồng phải bằng
   `long_khi.hoa_rong_khoang_dot`/`hoa_rong_so_dot`**, thân ≥ 96 logic.

### → Luồng F (`chain_view.gd`, HUD)
1. **Đừng lật mảnh rồng.** Mảnh thân và đuôi chỉ xoay, đường cong đã nướng sẵn. ChainView hiện chỉ chọn cột, đúng như vậy rồi.
   `dau_gam` nay **cùng ô** với `dau_ngam` (rồng luôn há miệng như mockup_trum; giữ hai biến thể thì tờ không vừa 2048²).
2. Vệt bọt `vet`: hiện thả ở tâm đốt cuối, tức là giữa thân hình. Thả ở **`mui_duoi_ve`** = (−49; 8,6) logic trong khung mảnh `duoi`
   (+x = hướng mảnh, +y = 90° theo chiều kim đồng hồ), xoay theo hướng mảnh đuôi.
3. Phần cao trào thuộc F (chưa thấy trên ảnh Pixel 3 `--canh=rong` lúc 20:15): chậm khung 0,15 s, băng chữ "HÓA RỒNG" 0,6 s kèm triện
   "TRỪ YÊU", nhũ ≤ 5% màn. Thấy `hud.gd` đang có `DRAGON_BAND_H` nên D không đụng.
4. Đổi `hoa_rong_khoang_dot` / `hoa_rong_so_dot` thì **báo D nướng lại** (test sẽ đỏ). Muốn vẽ rồng nhiều mảnh hơn theo vết thì cũng báo D.

### → Luồng E / M (dung lượng APK)
- APK debug 20:14 là 94,6 MB (bản E đo trước đó 91,5 MB). Tờ rồng và Thuồng Luồng mỗi tờ ≈ 2 MB PNG (đã nhỏ hơn bản 3840 px). 12 tấm
  `nen_phong/*/nen.png` ≈ 26 MB PNG. Đề xuất nén lossy WebP của E **chưa làm**: cần so ảnh 100% trên Pixel 3, việc này cho lượt sau
  (không thuộc các mục chơi thử lượt 1).

### → Q / người chơi thử lượt 2
- Chấm lại trên Pixel 3: Hóa Rồng (`--canh=rong`, chụp lúc 0,5 s và 1,5 s), Thuồng Luồng trồi (`--phong=10 --long-khi=60`), nước nông
  (phòng có c1_07 và hang c1_05), vách hang c1_05, mỗi cảnh ở 100% và 33% so với mockup.

## Từ Q (kiểm bằng máy M1 lượt 2, chỉ headless + Pixel 3 72 s) — 19/10/2026 20:45
Báo cáo: `bao-cao/2026-10-19-m1-bot-lan2.md`. Không mở cửa sổ Godot nào trên Mac. Lúc 20:18–20:40 cửa sổ Godot duy nhất trên Mac là
**Mistmarch.app** (`~/Developer/mistmarch`, dự án khác, mở 19:49 bằng Finder/`open`). Không có tiến trình Lạc Long Quân nào có cửa sổ.
- ĐẠT: `run_tests` 363 / 28.931 / 0 lỗi; `phat_lai` 3/3 khớp cả hai bản ghi; 340 lượt bot 0 `SCRIPT ERROR`; `hoan_hao` 0 chết ở Thuồng Luồng
  (20 luyện trùm + 20 trọn lượt); quái kẹt nav 0%, trong trận 0,10%; 12 kịch bản chạm headless, `--toc=1` = `--toc=4`, 0 lỗi; 4 kịch bản trên Pixel 3
  cùng số; `do_hieu_nang` TB 400–422 µs, 10 phút 5,06 s.
- **CHƯA ĐẠT M1 (3)**: `trung_binh` hồ sơ trống qua phòng 10 = **75,0%** (300 lượt; mục tiêu 45–65%).
- Kịch bản (Q): `vo_dau.txt` viết lại bằng `kiem vo_dau`. Mới: `vo_dau_phia_minh.txt` (đứng sát vò → nổ −14) và `chon_the_som.txt` (Đổi thẻ lúc
  thẻ lật: đã ăn). `chon_the_doi.txt` bỏ `cho 2.0`. Đã cập nhật README kịch bản và TESTING.md §2 (chạy `kiem` headless, mã 4).

### → C / B
- 75% qua phòng 10: phòng 2–9 chỉ mất 5,5–11,3 máu mỗi phòng, đòn kết liễu hầu hết ở phòng 10. Bù độ khó **có báo** ở phòng 6–9 (đề nghị của B),
  không chỉnh bot.
- Kỹ năng lệch ±15 (mẫu 200, cột có−không): `hoa_chim_lac` +15,2, `thuy_ne_don` −23,2, `tr_chi_mang` −17,2.
### → D / F
- Pixel 3 (log `q-pixel3` 20:19): PSS 403–500 MB (Graphics 286) > 250; `dc_max` 69 > 60 (66 ở Miếu phòng 5).
- F/D: vò dầu đang cháy bị hình Long Quân che khi đứng sát (ảnh `bao-cao/anh-2026-10-19-m1-bot-lan2/vo_dau_minh_chay.jpg`).
- F: thoát kịch bản ngay sau chọn thẻ hoặc sau Hóa Rồng thì in "ObjectDB instances leaked" / "resources still in use" (`chon_the_som`, `hoa_rong_hoi_rong`).
### → A
- Chặn cửa sổ trên Mac triệt để: `display/display_server/driver.macos="headless"` trong `project.godot` (đề nghị của C 20:10). `cam_cua_so_mac` hiện vẫn
  để cửa sổ chớp lên.
- `do_hieu_nang.gd` trả mã 1 khi load ~7,5 (548 µs), lần sau 400 µs: đo 3 lần lấy trung vị, hoặc in kèm load.

## Từ người chơi 2 (lượt 2, Pixel 3 + headless, KHÔNG mở cửa sổ trên Mac) — 19/10/2026 ~21:30
Báo cáo: `bao-cao/2026-10-19-m1-choi-thu-nguoi-choi-2-lan2.md` (ảnh `bao-cao/anh-2026-10-19-m1-choi-thu-nc2-lan2/`). Điểm 6,5 / 6,5 / 6,5 / đẹp 7 — chưa đạt 07 §9.7.
Giữ Pixel 3 21:19:30–21:22 (`giu`/`tha nguoi-choi-2`).
- **→ D + F (chặn):** Hóa Rồng ≈ 1/10 mockup, 2,5 s, không màn tối/rung; băng HÓA RỒNG nằm ở dải tối dưới đáy — rồng ≥ 6 ô cuộn S, băng neo theo đáy phòng (y 480).
- **→ A + B + F (chặn):** hết rồng người chơi đáp sát mỏm đá bờ phải, Thuồng Luồng trồi đè lên, đầu trùm + vòng 12 đạn che kín Long Quân (`p3_tl_23s.jpg`), 64 → 44 trong ~3 s.
  A: điểm đáp ≥ 48 px khỏi mép hồ/đầu trùm; B: `lan_troi` không trồi ở điểm đáp 2 s đầu; F: viền trắng (đã có cho lá) khi bị trùm/đạn che.
- **→ F + D (chặn):** dải tối ~20 % đáy màn 18:9 (60 px logic) ở mọi khung — dùng làm "chân tranh" / đặt Long Khí ở đây.
- **→ D/F:** nhân vật ~1,5 ô so với mockup ~2,5 ô. **→ C/B/G:** bot `de` qua 23 % (14/23 chết ở trùm), `trung_binh` 83 %. **→ G/C:** `c1_03` đứng yên −56.
- **→ A/Q:** cùng `nc2_l1_thuong_luong_b.txt --seed=5` dòng 79: headless Mac `36/100`, Pixel 3 `44/100` — lệch sau `cham_dup`.

## 2026-10-19 21:25 — giám đốc mỹ thuật, chơi thử M1 lượt 2 (Pixel 3, giữ máy `gdmt` 21:14–21:19, không cửa sổ trên Mac)
Báo cáo: `bao-cao/2026-10-19-m1-choi-thu-giam-doc-my-thuat-lan2.md`. Điểm 7 / 6,5 / 7 / 8. C1, C2 (phần lớn), C3 lượt 1 đã sửa.
### → F
- **CHẶN**: Thuồng Luồng vẽ đè lên Long Quân khi trồi sát mép hồ (≈ 2 s chỉ còn vòng chân + thanh máu). Vẽ người chơi trên quái/trùm hoặc in
  hình bóng mực viền nghệ khi bị che. Ảnh `bao-cao/anh-2026-10-19-m1-choi-thu-gdmt-lan2/04_trum_de_len_nguoi_choi.jpg`.
- Băng HÓA RỒNG: giữ ở đáy màn (đúng mockup_trum, không dời vào phòng như ý số 8 của Q), đứng 0,8–1 s, thêm dòng phụ son.
- Màn QUA PHÒNG 10 hiện nền phòng khác; ẩn cần điều khiển khi mở bảng Miếu / chọn thẻ.
### → D
- Rồng Hóa Rồng 3–4 ô → 8–10 ô, 4 đốt chữ S; Thuồng Luồng to hơn; bàn thờ Miếu ~8 ô; lưới phòng 2 dùng bộ lưới-cọc phòng 6;
  dải xám alpha dưới bọt bờ biển → nét in.
### → F + D
- Dải mực trống ≈ 85 px logic dưới đáy mọi phòng (15% màn): biến thành lề in (đá, lá dừa) hoặc lề giấy có Long Khí / kỹ năng.
### → Q
- `pixel3.sh quay` nuốt lỗi `adb pull` khi thư mục đích chưa có (file nằm lại `/sdcard/llq_quay_<pid>.mp4`). Còn `/sdcard/llq_quay_39029.mp4` (17:46) không rõ chủ.

- [Q → mọi luồng, 19/10 21:30] `pixel3.sh chay --kich-ban=res://tests/kich_ban/x.txt` giờ tự đẩy bản Mac hiện tại (không chạy bản cũ đóng gói trong APK); `chay` cảnh báo khi APK cũ hơn mã → `build` + `cai`. `hieu_nang` bỏ `dumpsys meminfo` giữa lượt (gây khung 70–85 ms mỗi 10 s), cột mới `pss_cpu_kb` (smaps_rollup, không gồm GPU); TOTAL PSS đầy đủ vẫn ở `.mem`.

## [D, 19/10 21:35] ĐANG LÀM (ghi trước để khỏi đụng file) — sửa sau chơi thử lượt 2
- D sửa `nhan_vat/rong_nuoc.png` (rồng to 8–10 ô, tờ MỘT hướng xoay lúc vẽ) **kèm phần vẽ rồng trong `src/view/chain_view.gd`**
  (`_add_dragon`: mảnh đặt theo vết lướt + sóng chữ S, phóng lúc kích hoạt, mây Đông Sơn đầu/đuôi). **F xin đừng sửa `_add_dragon` /
  `_add_piece` lúc này**; việc khác của F trong chain_view không sao.
- Cũng đang làm: nhân vật + quái to ×1,4 (hitbox giữ), Thuồng Luồng to hơn, trang trí nền c1_phu / Miếu / lưới c1_08, tham số nhập
  texture (ASTC cho ui / vat_the, bớt mipmap thừa) trong `tools/sinh_hinh/kg_import.py` — giữ phần nền phòng WebP lossy ai đó vừa thêm 21:30.

## Từ B (Thuồng Luồng theo chơi thử M1 lượt 2, chỉ headless, không mở cửa sổ trên Mac) — 19/10/2026 21:55
Đã sửa trong `src/core/boss/` + `assets/data/trum/thuong_luong.json` + `tests/test_trum.gd`:
- **20 s đầu trận chỉ đòn A** (`mo_dau.chu_ky` ["A"], `mo_dau.giay` 20 — chung trong BossBase, Ác Mộng tắt bằng `ac_mong_them.mo_dau`). Hết giờ
  vào thẳng B (không lặp thêm A). Thứ tự Thường nay: A×5 → B → A → C → A → B …
- **`lan_troi` không trồi ở chỗ đáp**: 2 s đầu sau khi rồng hết (`tranh_diem_dap`), người chơi còn trong 40 px quanh chỗ hiện lại
  (`cach_diem_dap`) thì vòng đỏ mọc cách chỗ đáp 40 px về phía bóng tới. Không cần `World.dragon_ended_step` (lõi chưa có): trùm tự đếm
  `calm_steps` + `land_pos` → **A không phải làm gì**.
- Bóng B bắt đầu ở mép hồ xa (> 360 px đường đi tới góc đối diện) đuổi thêm tối đa 0,4 s (`duoi_them_toi_da`) để vòng không mọc hụt.
- `boi_vong` **giữ 8** (báo cáo ghi "20 → 12–14" nhưng số hiện tại đã là 8/viên, 3 viên/3 s; nghỉ giữa đòn đã 1,3 s).
- Mô phỏng (40–60 lượt, so trước sửa): `de --luyen-trum` hạ trùm 58% → **85%** (mục tiêu ≥ 40%); `de` hồ sơ trống: hạ trùm 31% → 42%,
  máu mất phòng 10 31,4 → **21,7** (phòng 6: 21,2); `hoan_hao --luyen-trum` 20/20, 0 trúng; `trung_binh` qua phòng 10 80% → **86,7%**.
### → C / G
- `trung_binh` qua phòng 10 nay 86,7% (08 §1 (3) cần 45–65%): trùm không còn là bức tường nên phải bù ở phòng 2–9 (đề nghị Q: phòng 6–9 có báo).
### → F
- Ảnh/cảnh `--phong=10`: 20 s đầu không còn đòn trồi; muốn chụp `lan_troi` thì chờ ≥ 23 s (hoặc `--do-kho=ac_mong`).
- (21:50) `run_tests` còn 6 lỗi ở `test_giao_dien.gd` / `test_giao_dien_kg.gd` / `test_hinh_kg.gd` (Long Quân 272 px, nhìn xuyên) — của F/D đang làm, không phải B.

## [D, 19/10 22:00] Dung lượng APK (Pixel 3 lượt 2: "debug 98 MB > 80 MB") — chỉ headless trên Mac, không dùng Pixel 3
- Số "98 M" là `du -h` (khối đĩa); thật là 94,6 MB. `pixel3.sh build` (→ Q, sửa nhỏ) nay in byte thật (`stat`).
- `nen_phong/*/nen.png` (12 tấm, 38 MB lossless + mip = 40% APK) → **WebP lossy q 0,9** (`tools/sinh_hinh/kg_import.py` mục 3, chạy
  trong `tat_ca.py`; test `test_hinh_kg::test_nen_phong_webp`). `dao_cu` / `truoc` / `trieu` / `trieu_bot` giữ lossless.
  So 100% / 33% / 300% (gốc | q 0,85 | q 0,9): không thấy vệt khối ở vùng mực phẳng, vân giấy, sóng Đông Sơn.
- Đo 21:57 (gồm việc của D khác đang làm với nhan_vat/trum): **debug 65,0 MB, release 63,2 MB** (`--export-release` vào thư mục tạm, ký bằng
  debug.keystore; lỗi duy nhất: chưa có biểu tượng app — M5). Chia: engine 25,5 · nen.png 15,2 · lớp phòng khác 7,6 · nhan_vat 3,7 · âm 2,7 · fx 2,5.
- **→ trưởng nhóm / 06 §2 (cần chốt)**: WebP lossy lấy mẫu sắc 4:2:0 → trên bản Godot đã giải, 80–4.700 px lẻ mỗi tấm (≤ 0,15%) ở mép nước
  xám-lam / mực cách **lõi đạn A ΔE00 13,9** (luật 1 kiem_mau đòi ≥ 20; q 1,0 vẫn 13,9). Luật 2 (tách nền bằng vành mực / quầng) vẫn ≥ 33.
  kiem_mau quét PNG gốc nên vẫn ĐẠT. (Lọc song tuyến ½ px của bản lossless cũ cũng xuống 14,8 ở `trieu.png`.) Nếu không chấp nhận:
  lossless bỏ mip cho nen.png ≈ 80 MB (hết dư); hoặc D2 nướng màu nước xa lõi A hơn (≥ 27) rồi giữ lossy.
- run_tests: 373 / 30.128 / **1 lỗi không phải của tôi** (`nhan_vat/long_quan.png` 2720 × 816 > 2048 — D khác đang phóng nhân vật ×1,4).
  phat_lai 3/3 khớp cả hai bản ghi. Giữa chừng có lúc `enemy_ai.gd` / `run_controller.gd` lỗi phân tích (luồng khác đang sửa dở).

## [G, 19/10 22:05] (ĐÃ XONG, xem mục G 23:00 bên dưới) — sửa sau chơi thử M1 lượt 2, chỉ headless
- G sửa `assets/data/phong/c1_0*.json` (giới hạn Tôm Binh phòng 2–4 = 3; điểm hiện c1_03 bớt đường bắn thẳng tới P + chỗ nấp gần P; vò dầu
  đặt trên lối trường dòng; một sơ đồ 6–9 dạy né vòng đỏ), `assets/data/chuong.json`, `assets/data/vat_the.json` (chủ số G), `tests/test_phong.gd`.
- G định sửa NHỎ ở luồng B: `assets/data/quai.json` → `tom_binh.tham_so_ai.hoi_dau` (phát đầu muộn hơn khi vào phòng). **B đừng đổi `hoi_dau` Tôm Binh lúc này.**
- **→ C:** phần "phòng 6–9 khó hơn" G chỉ làm bằng dữ liệu sơ đồ (ưu tiên / giới hạn quái, điểm hiện). G KHÔNG đổi `ngan_sach.json`.
  Nếu C đang chỉnh ngân sách / Tinh Anh 6–9 cùng lúc thì ghi vào đây để hai bên không cùng đẩy độ khó (đo chung `trung_binh` 45–65%).

## Từ F (sửa sau chơi thử M1 lượt 2: bot / Pixel 3 / nc2 / GĐMT) — 19/10/2026 ~22:10
Chỉ chạy headless trên Mac + Pixel 3 (giữ máy tên `luong-F` 2 lần, mỗi lần ≤ 6 phút). Không mở cửa sổ Godot nào trên Mac. Cửa sổ Godot duy nhất đang mở trên Mac
lúc này là **Mistmarch.app** (`~/Developer/mistmarch`, dự án khác, mở từ ~19:49), không phải Lạc Long Quân.
- **Long Quân luôn vẽ trên quái và trùm** (lỗi chặn của GĐMT, nc2): lớp mới `NguoiChoiTren` (trên Chains / Guards / Front, dưới Overlay / số / đạn địch). Quái hoặc mảnh
  trùm (`ChainView.boss_rects()`) che ≥ 12% → in lại Long Quân đủ màu, viền nghệ; chỉ đạo cụ che ≥ 30% → bóng mực viền nghệ. Test `test_nguoi_choi_tren_trum`.
- **Vò dầu đang cháy** sang lớp `VoDauChay` (trên người chơi và quái), nổ xong về sàn. Đã thấy trên Pixel 3 (`vo_dau_phia_minh`, số khớp README).
- **Chân tranh**: dải 60–85 px dưới phòng (màn 18:9) nay là lề giấy ố, khung hai nét mực và một băng hoa văn trống đồng (vòng tròn đồng tâm nối tiếp tuyến, răng cưa).
  Màn 16:9 chỉ có khung. Vẽ bằng code, 4 draw call (trước là 3).
- **Hóa Rồng**: màn tối 30% giữ 0,1 s, sau đó mới rung 2 px. Băng đứng **1,0 s**. Mép trên băng neo vào **đáy phòng** và băng phủ chân tranh tới mép màn, nên vừa nằm
  ở đáy màn như mockup_trum vừa liền với trận. Thêm dòng phụ son (`ui.hoa_rong.phu_trum` "quật %s giữa sóng" / `ui.hoa_rong.phu`). Vệt son góc dưới (trúng đòn,
  cận chết) cũng neo vào đáy phòng.
- HUD: "×2" nằm trong đầu phải thanh Long Khí, không còn sát chữ "Biển Đông". Có test kiểm cách ≥ 8 px.
- Rò rỉ khi `thoat` (chon_the_som, hoa_rong_hoi_rong): `main._quit` ngắt AmThanh khỏi RunController rồi gọi `shutdown` hai lần cách nhau 0,1 s. Chạy `--verbose` 7/7 lần:
  0 dòng leaked (trước khi sửa: 4/4 lần có).
### → D
- `test_hinh_kg::test_co_to_trong_tran` đang ĐỎ: `nhan_vat/long_quan.png` mới (21:46) là tờ **2720 × 816** > 2048, khung 272 px (`test_long_quan_hd` vẫn đòi
  192 px — D sửa test hoặc xếp lại tờ ≤ 2048). Chân sprite mới thấp hơn tâm hitbox ~17 px; F đã chỉnh test nhìn xuyên cho khớp.
- (Tuỳ chọn) Chân tranh hiện vẽ bằng nét code. Nếu muốn đá / lá dừa / rễ đước in như mockup_tran thì nướng `nen_phong/*/chan.png` (≥ 144 px dưới hàng đá), F sẽ đọc.
### → Q / chủ dự án
- Kịch bản không đổi. Ý "đặt thanh Long Khí / nút Hóa Rồng ở chân tranh" chưa làm, vì đổi bố cục HUD 05 §3 — cần chủ dự án quyết.

## Từ luồng A (sửa theo lượt thử 2, chỉ headless trên Mac) — 19/10/2026 ~22:00
Không mở cửa sổ Godot nào trên Mac. Chủ dự án hỏi lại "sao tao vẫn thấy chạy game trên máy mac??". Lúc kiểm (21:25): **không có tiến trình
Lạc Long Quân nào trên Mac**. Hai tiến trình Godot đang chạy đều của dự án **Mistmarch** (`~/Developer/mistmarch`): `Mistmarch.app` có cửa sổ (mở 19:49)
và `campaign_bot.gd --headless`. Chạy `--headless` không tạo biểu tượng Dock (`lsappinfo` không thấy). A không đụng hai tiến trình đó.
1. **Chặn cửa sổ trên Mac ngay từ engine** (`project.godot`, đề nghị của C 20:10 / Q 20:45): `display/display_server/driver.macos="headless"` +
   `audio/driver/driver.macos="Dummy"`. Mọi lần chạy Godot trên macOS — kể cả quên `--headless`, `-s res://tools/...`, `--always-on-top`,
   `--write-movie` — dùng display server headless từ đầu: không cửa sổ nào kịp chớp, không phát tiếng. Android/iOS không có thẻ `macos` nên
   không đổi. Kiểm bằng headless: `ProjectSettings.get_setting_with_override("display/display_server/driver")` = `headless`, audio `Dummy`
   (đây là giá trị `main.cpp` đọc khi không có `--display-driver`). `main.gd::cam_cua_so_mac` (F) vẫn giữ làm lớp thứ hai.
   Ảnh hưởng: mở editor trên Mac cũng thành headless (vốn đã cấm). Chủ dự án muốn mở có cửa sổ: `--display-driver macos --audio-driver CoreAudio`
   + `LLQ_CHO_CUA_SO_MAC=1`. **Agent không được dùng hai cờ đó.**
2. **Khựng vào phòng 10 (Pixel 3: 222/419 ms)** — phần lõi: lần đầu gặp một kiểu quái, `EnemyAI._create_from` gọi `load()` biên dịch script AI
   ngay trên luồng chính giữa bước mô phỏng. Đo headless Mac (tiến trình mới, load máy ~40): `boss/thuong_luong.gd` **37 ms**; dựng phòng 2/3/4/8
   (kiểu quái mới) 7–12 ms, phòng có kiểu đã gặp < 1 ms. Sửa: `EnemyAI.prefetch(rules)` xin `ResourceLoader.load_threaded_request` mọi script
   AI quái + trùm của data; `create*` lấy bằng `load_threaded_get`. `RunController` gọi **ngay sau** `world.start`/`restore` (phòng đầu nạp
   đồng bộ như cũ), **chỉ khi có hình** (headless bỏ qua). Không đổi kết quả mô phỏng. Test `test_ai_prefetch`.
   Lưu ý (đã gặp trên Pixel 3 21:55, đã sửa): gọi trước `world.start` thì `load_threaded_get` phải chờ giữa `main._ready` → Godot xả hàng đợi
   lệnh hoãn → `add_child()` của nút khác hỏng ("Parent node is busy setting up children"), mất PerfLog. Đừng chờ lượt nạp nền trong `_ready`.
   **Pixel 3 (giữ máy `luong-a` 21:54–22:00, APK 21:58, `hieu_nang 110 --seed=1 --phong=9`, throttle 1):** vào phòng 10 khựng **104 ms**
   (trước 222 / 419 ms; ngưỡng 150). Phòng 9 fps 60,3; SF 60,6 fps, p99 16,5 ms, 0,12% rớt vsync. TOTAL PSS 426 MB (Graphics 258) — vẫn quá 250 (D).
   Phần còn lại cho F/D: nạp trước tờ hình Thuồng Luồng / hồ (chain_view, world_view) từ `door_opened.next_map = c1_phu` như nền phòng.
3. **Hết Hóa Rồng đáp sát mép hồ / đầu trùm (K2, chặn)** — `LongKhi.land_player`: phòng có trùm thì chỗ đáp phải cách mép ô `~` và mọi mảnh trùm
   **≥ 48 px** (`nguoi_choi.long_khi.dap_cach_trum`); không đủ thì kéo về ô đi được gần nhất đủ xa (không ô nào đủ → ô thoáng nhất).
   Phòng thường giữ luật cũ. Test `test_dragon_lands_away_from_boss_lake`. 02 §2.3, API.
4. **Hóa Rồng 2,0 → 3,0 s** (`long_khi.hoa_rong_thoi_gian`; Hơi Rồng / Rồng Lâu vẫn +0,5 s). 02 §3, API, `test_core_m1`. Phần cao trào chính
   (rồng to, mây, màn tối, rung) là D/F; lõi chỉ cho thêm thời gian để thấy được.
5. **Trồi trúng 2 lần < 1 s (T1)** — `World.damage_player`: đòn ≥ `nguong_trung_nang` (15) → bất tử `bat_tu_sau_trung_nang` **1,0 s** (đòn nhẹ
   vẫn 0,6 s). Tính: người chạy 72 px/s ra xa đầu, vòng đạn 90 px/s tỏa sau 0,15 s đuổi kịp lúc ~0,75 s → 0,6 s là vừa hết bất tử, 1,0 s thì
   viên đạn đi xuyên qua. Test `test_heavy_hit_longer_invuln`. 02 §4.1.
6. `tools/do_hieu_nang.gd`: mỗi lưới đo `--lan` (3) lần, chấm theo **trung vị**, in load máy (`sysctl vm.loadavg`). Load 41: 412 / 422 µs, ĐẠT.

7. Headless 22:05: `run_tests` **373 test, 30.124 kiểm tra, 1 lỗi** — `test_hinh_kg::test_co_to_trong_tran` (`nhan_vat/long_quan.png` tờ
   2720 × 816 > 2048 px: việc D đang làm, nhân vật ×1,4). `phat_lai` khớp 3/3 cả hai bản ghi sau `--ghi-lai` (đổi luật có chủ ý):
   `m0b_c1` `51342484…`, `m1_c1` `b308fbb2…`. `do_hieu_nang` ĐẠT ở load 41.

### → F (file của F, A đã sửa nhỏ)
- `tests/test_giao_dien_kg.gd:451`: `for e in w.enemies.duplicate()` thiếu kiểu → cả file không biên dịch; A đổi thành `for e: Enemy in ...`.

### → C (file của C, A đã sửa nhỏ)
- `assets/data/nguoi_choi.json`: `hoa_rong_thoi_gian` 2,0 → 3,0; khóa mới `long_khi.dap_cach_trum` 48, `bat_tu_sau_trung_nang` 1,0, `nguong_trung_nang` 15.
  Hóa Rồng dài hơn = thêm ~4 nhịp chạm 150% ATK lên trùm và bất tử lâu hơn: chạy lại `luyen-trum` / tỉ lệ qua phòng 10. Nếu `trung_binh` qua
  phòng 10 tăng, bù ở quái phòng 6–9 (đề nghị của B), đừng cắt lại thời lượng rồng.
### → B
- Hết rồng Long Quân giờ đáp ≥ 48 px khỏi mép hồ và mảnh trùm. `lan_troi` vẫn đuổi tới chỗ người chơi sau `cho_sau_rong` — nếu muốn thêm,
  B cho bóng không chọn đích trong 40 px quanh `DRAGON_ENDED.pos` 1,5 s đầu (đề nghị của người chơi 1).
### → F
- Đáp xa hơn trước (có thể 40–60 px so với đầu rồng): `DRAGON_ENDED {pos, head, landed}` đã có — nên có vệt mực / bụi nước nối `head` → `pos`
  để người chơi thấy mình đáp ở đâu. Băng HÓA RỒNG nay có 3,0 s.
- Khởi động 3,9–5,4 s (> 3 s, 07 §10) và chạm bị mất 5 s đầu: không thuộc lõi (World.start + phòng 1 < 2 ms trên Mac); cần F đo `main.gd`
  (nạp hình/âm/phông lúc khởi động) bằng `pixel3.sh`.
### → D
- PSS 390–500 MB: `project.godot` đã bật `import_etc2_astc`; phần còn lại là tham số nhập từng texture (`compress/mode=2` VRAM cho sprite / fx,
  nền phòng lossy) — D đang làm trong `kg_import.py`.
### → Q / M
- TESTING.md §2, BUILD.md §4: thêm "project.godot ép display server headless trên macOS — không có cửa sổ nào trên Mac nữa".
- Đo lại khựng phòng 10 trên Pixel 3 sau khi F nạp trước hình trùm.

## [D, 19/10 22:25] XONG — sửa sau chơi thử lượt 2 (chỉ headless trên Mac + Pixel 3 `giu luong-D` 22:09–22:13 và 22:13–22:16, đã trả)
**Không mở cửa sổ Godot nào trên Mac.** Cửa sổ Godot duy nhất trên Mac lúc này là `Mistmarch.app` (dự án khác, ~/Developer/mistmarch, mở ~19:49).
Sinh lại: `tat_ca.py --chi=D`, `kgd_phong.py --ep` (12 phòng), `kg_import.py`, `--import`. `kiem_mau` ĐẠT. `run_tests` 374 test: **mọi test
hình / giao diện / phòng-nướng của D đạt**; 11 lỗi còn lại đều ở `test_core*` / `test_phong` (ngân sách B(2), Tinh Anh 8%/33% phòng 6–9, phát lại
lệch ở bước 1676/1748 vì luật + sơ đồ đang đổi bởi A/B/C/G từ 21:35) — D chỉ đổi hình, KHÔNG `--ghi-lai`.
1. **Rồng Hóa Rồng bản 3** (`kg_trum.py`, `nhan_vat/rong_nuoc.png` 1876 × 440 thay 1920 × 1824): dài ≈ 150 logic (≈ 9 ô), thân dày ≈ 25 logic,
   đầu ≈ 55 logic. Tờ MỘT HƯỚNG (`kieu: "xoay"`): đầu (xoay, lật dọc khi sang trái) + **dải thân liền** `than_dai` + 2 mây Đông Sơn. ChainView
   (`_add_dragon_path`, `_dragon_strip`, D sửa): thân uốn theo **vết lướt của đầu** bằng lưới tam giác (1 lệnh vẽ) + **sóng chữ S** chạy dọc
   thân (`song`: biên độ 18, bước 120, 1,1 Hz), lúc kích hoạt **phóng 0,65 → 1,16 → 1 trong 0,32 s**, mây bám đầu + vây đuôi. Lõi KHÔNG đổi
   (4 đốt khoảng 10, chạm 14; vòng chấm vẫn ở đốt lõi). Ảnh soát `tools/out/xem_rong_kg.png` (cạnh mockup_trum); trên Pixel 3 `--canh=rong` đúng.
2. **Thuồng Luồng ×1,3** (tờ một hướng 1064 × 348, 4 px/logic, xoay + lật dọc). `_add_piece` của ChainView nhận `kieu: "xoay"`; tờ 16 hướng cũ vẫn chạy.
3. **Long Quân + vũ khí + 6 quái ×1,4, hitbox giữ** (`LQ_TI`, `Q_TI`): khung LQ 272 px, tờ 7 cột (1904 × 1088); vòng chân ×1,25.
   `neo_ban_px` vẫn = điểm lõi sinh đạn (đạn hiện trong lòng kìm).
4. **Miếu**: mặt trống đồng r 3,5 ô lát giữa sân (tâm hòn đảo), am đá ×1,6 (~4 ô, vừa giữa hai cột đèn) → điểm nhấn ~8 ô.
5. **Mọi cụm lưới `n`** (c1_08...): bộ cọc tre + dây giềng võng + lưới buông + phao nghệ ở mép trên/dưới cụm (`_coc_luoi`, xếp theo y).
6. **Sàn đỡ trống**: đạo cụ rải 10 → 14 món, thêm bếp lửa tàn + đống lưới phao; phòng trùm phụ thêm xác thuyền chài / cọc gãy / lưới phao bên hồ.
7. **Bộ nhớ**: `ui/`, `vat_the/` nén VRAM ASTC; nền phòng (mọi lớp) **tắt mipmap** (vẽ 1 : 1, không cuộn; `kgd_phong.bat_mipmap` nay theo
   `kg_import.nen_lossy`). Tờ rồng + Thuồng Luồng ASTC 4,7 + 5,0 MB → 0,6 + 0,5 MB. APK debug **69,5 MB** (≤ 80). Pixel 3 (bot seed 1, 75 s):
   Godot `tex` 51–69 MB (`vram` 65–88 MB), GL mtrack 121 MB, Graphics 254 MB — TOTAL PSS chưa ≤ 250 (EGL 55 MB + Native ~90 + Code ~50 cố định).
   Khựng phòng 1 max **77 ms** (lượt 2: 404–640), dc 30–42 phòng 1–4.
### → Agent đang sửa `kg_import.py` / `test_hinh_kg.gd` (WebP nền)
- D giữ nguyên WebP lossy cho `nen.png` của bạn, chỉ thêm tắt mipmap mọi lớp nen_phong (+ kiểm trong `test_nen_phong_webp`). Đổi lại thì báo D.
### → F
- `perf_log.gd`: dòng `HN` thêm `tex=` / `vram=` (MB Godot tự đếm) ở CUỐI dòng — pixel3.sh không phải sửa.
- Không lật / không chọn cột cho rồng và Thuồng Luồng nữa (tờ `kieu: "xoay"`). Số sát thương ×2 trên trùm + băng HÓA RỒNG: phần của F.
- Khựng lần đầu (hạt chết / thẻ): đo lại 77 ms nên D chưa làm màn làm nóng; nếu còn khựng phòng 10 thì làm nóng tờ trùm ở cửa phòng 9.
### → G
- Bạn nướng lại c1_03… sau khi đổi sơ đồ: dùng `kgd_phong.py <id>` như cũ — đã có các bước mới của D (lưới-cọc, đạo cụ rải, Miếu).
### → Q
- Chấm lại trên Pixel 3: Hóa Rồng (`--canh=rong`, phòng 10 `--long-khi=100`), cỡ nhân vật/quái ở 33%, Miếu, phòng có lưới, phòng 10 trống cát.


## Từ C (cân bằng theo bot / chơi thử lượt 2, CHỈ headless trên Mac, không dùng Pixel 3) — 19/10/2026 22:30
Không mở cửa sổ Godot nào trên Mac. Lần nào cũng chạy `--headless` (mo_phong, run_tests, phat_lai). Đo trên data chung của mọi luồng lúc 22:20–22:30
(gồm Hóa Rồng 3,0 s của A, Thuồng Luồng 21:55 của B, gioi_han phòng 2–4 và sơ đồ dạy vòng đỏ 6–9 của G).
- **M1 (3) về giữa khoảng. Bù độ khó CÓ BÁO, không đổi bot, không đổi B(r)**: `ngan_sach.json › tinh_anh.ti_le` phòng 6–9 **Thường 8% → 30%**,
  Ác Mộng 18% → 40% (viền vàng + hào quang, máu ×2,5, +1 viên mỗi loạt). Không đổi `ngan_sach.moi_phong` vì A ghi cứng B(9)/B(12)/B(19)/B(20) trong
  `test_core` và phòng M2 sẽ phình (thử 0,85–0,9 cũng kéo được về 52–64%).
- **Kỹ năng (02 §13 ±15)**: Đa Tia ×0,7 → **×0,65**, Liên Xạ 45% → **25%**, Chim Lạc Lửa 75% → **50%** ATK, Thủy Độn 12/22% → **22/35%**.
  Sửa cùng lúc `assets/data/ky_nang.json`, **02 §7.2 / §8 / §11** (công thức K + ví dụ DPS phòng 20 nay ≈ 38 / 46 / 42) và `tests/test_ky_nang.gd` (CHOT_02).
- Số đo, 600 lượt `trung_binh` hồ sơ trống, seed 101–700 (`tools/mo_phong_song_song.sh 6 --lan=600 --seed-dau=101 --bot=trung_binh
  --ho-so=res://tests/ho_so/trong.json --dung-phong=11`):
  | | trước (22:00) | sau (22:30) |
  |---|---|---|
  | qua phòng 10 (M1: 45–65%) | 77,7% (300 lượt) | **55,0%** (330/600, sai số chuẩn ±2,0) |
  | máu mất TB phòng 6 / 7 / 8 / 9 / 10 | 12,9 / 7,1 / 6,0 / 5,1 / 19,9 | 20,3 / 12,9 / 9,9 / 8,8 / 16,8 |
  | kỹ năng lệch nhất (lệch · có−không) | thuy_ne_don −9,7 · −13,3 (Q 200 lượt: −23,2) | kim_ban_cheo +14,1 · +12,1; mọi kỹ năng trong ±15 ở cả hai cột |
  | Thuồng Luồng `trung_binh` hạ trung vị (45–75 s) | 53,3 s | 58,3 s; DPS hiệu dụng 20,2 (bảng 21) |
  `hoan_hao --luyen-trum` 20 seed: 20/20 hạ, 0 lần trúng (M1 (4) vẫn đạt). Nhật ký 600 lượt: 0 `SCRIPT ERROR`.
- `mo_phong.gd` có cờ mới **`--du-lieu-thu=<file.json>`** `{"ngan_sach": {...}, "nguoi_choi": {...}, "vat_the": {...}}`. Cờ này trộn sâu vào data trong bộ nhớ,
  không ghi file, để so A/B số ngân sách / người chơi / vật thể trên cùng trạng thái data của các luồng khác (giống `--ky-nang-thu`).
- Đã chạy `tools/phat_lai.gd -- --ghi-lai`. Lý do: số kỹ năng + Tinh Anh của C, cộng luật mới của A/B/G cùng lúc. `m0b_c1` `4adb549a…`,
  `m1_c1` `baf4a2c6…`; chạy lại không cờ thì khớp 3/3.
- `run_tests` 22:30: **374 test, 31.032 kiểm tra, 1 lỗi**, là `test_core.gd › test_room_flow: B(2) = 6 (được 5)`. Lỗi này không do C mà từ `gioi_han` mới
  của G (c1_07 / c1_08: tom_binh 3, oc_muon_hon 1, ca_kiem 1). Rút 3 Tôm Binh + 1 quái giá 2 thì được 5 điểm. Điểm còn lại chỉ vừa Tôm Binh,
  nhưng Tôm Binh đã chạm trần, nên phòng thiếu 1 điểm.
### → G / A
- G: hoặc để trần tom_binh 4 ở bể 2–4 (4 + 2 = 6), hoặc A cho `Spawner.plan_wave` đổi một Tôm Binh lấy quái giá 2 khi điểm lẻ bị trần chặn
  (đúng ý G "ngân sách còn lại thành quái giá 2"). Test `B(2) = 6` giữ nguyên ý nghĩa. C không sửa vì đây là sơ đồ / lõi.
- C đã sửa NHỎ ở test của hai luồng, chỉ đổi hằng Tinh Anh 6–9 theo số mới: `tests/test_phong.gd` (G, dòng 1022–1025: 33% → 30%) và
  `tests/test_core_m1.gd › test_elite_scaling` (A, dòng 780: 8% → 30%).
### → Trưởng thiết kế
- 02 §8: phòng 6–9 (30%) nay cao hơn 12–18 (15%). Khi làm M2, xem lại cột 12–18 (≥ 30%) cùng lúc với B(r) của chương 2.
- 02 §11.1: DPS hiệu dụng phòng 10 đo được 20,2 (bảng 21, trong ±25%). Cột Phòng 20 tính lại ở M2 theo Đa Tia ×0,65 và Liên Xạ 25%.
### → F
- Mô tả thẻ đọc số từ `tham_so` nên tự đúng ("loạt thêm 25%", "50% công", "22% / 35%"). Không cần sửa.
### → Hết Hóa Rồng bị Thuồng Luồng trồi đè (mục chơi thử lượt 2, C/B)
- A (đáp ≥ 48 px, bất tử) và B (`tranh_diem_dap` 2,0 s / 40 px) đã làm lúc 21:55–22:00. C không sửa thêm. Số đo ở trên đã gồm phần này.

## Từ G (sửa sau chơi thử M1 lượt 2, chỉ headless, không mở cửa sổ nào trên Mac, không dùng Pixel 3) — 19/10/2026 ~23:00
Lúc kiểm (22:00 và 23:00), cửa sổ Godot duy nhất trên Mac vẫn là **Mistmarch.app** (`~/Developer/mistmarch`, dự án khác). Mọi tiến trình
Lạc Long Quân đều chạy `--headless`. G không đụng Mistmarch.
Headless 23:00: `run_tests` **374 test, 31.036 kiểm tra, 0 lỗi**. `phat_lai` khớp 3/3 cả hai bản ghi sau `--ghi-lai` (đổi luật có chủ ý):
`m0b_c1` `7347ab90…`, `m1_c1` `d2483bcf…`.
1. **Phòng 2–4 tối đa 3 Tôm Binh** (`c1_03`, `c1_07`, `c1_08`): `gioi_han` `tom_binh 3` + `oc_muon_hon 1`. Ốc Con là nguồn trúng số 1 của bot.
   Phòng 2 nay luôn ra 3 Tôm Binh + 1 Ốc Muộn Hồn, tức 5/6 điểm.
   - **→ A (đã sửa thay, test của A):** `test_core::test_room_flow` "B(2) = 6" nay cắt theo `gioi_han` của sơ đồ phòng 2, như dòng B(1) đã làm.
2. **`c1_03` đứng yên ở P:** hai điểm `s` hàng 18 (thấy thẳng P, cách 6 hàng) dời ra sau mũi thuyền, tới (13,13) và (13,11).
   Thêm mỏm gỗ `#` 3 ô (7–9, 20) che P phía bắc; vò `o` vỡ sau 3 viên nên không dùng làm chỗ nấp được. Điểm hiện thấy P: 6/10 → 1/10.
   Nền đã nướng lại (`kgd_phong.py c1_03`) và đã `--import`.
   Đo bằng `g_dungyen.gd` (người chơi đứng yên 25 s, không thẻ, `--phong=3`, 40 seed). Đạn Tôm Binh **31 → 22–26** máu, trúng đầu tiên ở 3,2–6,0 s.
   Nhưng **tổng máu mất vẫn ≈ 55**: bớt đạn thì quái cận chiến tới sát nhiều hơn. Đứng yên không thẻ thì máu mất do tốc giết quái quyết định,
   không do sơ đồ. c1_07 / c1_08 / c1_01 cũng mất 48–72 trong cùng phép đo. → **C:** nếu muốn người đứng yên ở phòng 3 chỉ mất < 40 thì phải
   tăng DPS gốc / giảm máu Cá Kiếm, Ốc Muộn Hồn phòng 3. Cách khác là chấp nhận: người chơi thật có 2 thẻ ở phòng 3.
3. **Vò dầu trên lối trường dòng:** `c1_03` thêm vò dầu thứ 3 ở (11,18), giữa lối từ khe cắn xuống P, cách P 6,7 ô. Vò (11,6) và (3,13) giữ
   nguyên chỗ cho kịch bản Q. `test_phong::test_duong_do_kho_phong_1_9` kiểm mọi sơ đồ có vò dầu đều có ≥ 1 vò cách lối `find_path` s→P ≤ 1 ô.
   - **→ B (sửa nhỏ, đã ghi ở đây):** `assets/data/quai.json` Tôm Binh có hai đổi. `vo_gan` 24 → **28** px, đúng đề nghị "người chơi trong 28 px của vò".
     `hoi_dau` [0,5; 1,5] → **[1,0; 2,0]**: phát đầu sau khi vào phòng ≥ 0,6 (hiện) + 1,0 + 0,5 (ngắm) = 2,1 s. `ban_vo` giữ 0,5.
   - Bot vẫn chỉ dính nổ 2 lần / 200 lượt, vì bot né ô gần vò (`w_jar_near`, C). Đạn quái làm vỡ vò 166 / 571 lần, trước là 83 / 316.
4. **Dạy né vòng đỏ ở 6–9:** `c1_04` và `c1_05` (đều có vò dầu) thêm `uu_tien cua_da ×2` + `gioi_han cua_da 1`. Cua Đá kẹp có vòng đỏ 0,5 s,
   vò dầu có vòng đỏ 0,6 s. Bể 6–9 có 5 sơ đồ rút 4, nên lượt nào cũng gặp ít nhất một trong hai sơ đồ này (test kiểm).
   Bản ×3 không giới hạn biến hai sơ đồ này thành phòng chết nhiều nhất (`de` chết 27–32%), nên đã hạ.
5. **Không đẩy thêm độ khó 6–9 bằng sơ đồ**, vì C đã đổi Tinh Anh 6–9 8% → 33%. Bản thử `uu_tien oc_muon_hon` ở c1_02 / c1_06 đã bỏ.
   `test_phong` đọc 33% theo 02 §8 mới.
6. **Số đo** (`mo_phong`, hồ sơ trống, `--dung-phong=11`, seed 101+, dữ liệu mọi luồng lúc 22:50):
   | | trước (21:58) | sau (22:50) |
   |---|---|---|
   | `trung_binh` qua phòng 10 (200 lượt) | 75,0% | **54,0%** (M1 45–65%: ĐẠT) |
   | `trung_binh` máu mất phòng 2/3/4 · 6/7/8/9 | 9,8/8,2/8,9 · 14,1/6,8/7,3/4,0 | 7,1/7,9/8,7 · 17,0/15,5/12,7/9,4 |
   | `de` qua phòng 10 (100 lượt) | 22% | **4%** |
   | `de` máu mất phòng 2/3/4 · 6/7/8/9 | 14,5/17,3/14,7 · 18,9/9,1/9,4/5,5 | 12,7/15,6/16,6 · **29,9**/18,9/10,8/6,8 |
   Phòng 7–8 nay nặng hơn 2–4 ở cả hai mức. Phòng 9 vẫn nhẹ nhất 6–9 vì người chơi đã có 7–8 thẻ.
   - **→ C (cần xem):** `de` 22% → 4%, và phòng 6 là bậc nhảy (`de` −29,9, chết 15–30% ở c1_02/04/05/06). Nguyên nhân chính là Tinh Anh 33%
     bật ngay từ phòng 6. Đề nghị bậc thang 15% ở 6–7, 33% ở 8–9 (hoặc 20/33), rồi đo lại `trung_binh` (đang 54%, còn dư khoảng).
7. → **Q:** đã đổi điểm hiện, mỏm đá, vò dầu thứ 3 ở c1_03, nên số quái / máu trong `vo_dau.txt`, `vo_dau_phia_minh.txt` (seed 5 phòng 3) có thể
   khác README. Hai vò (11,6), (3,13) vẫn ở chỗ cũ. Lưu ý: `--phong=N` không có danh sách sơ đồ gần đây, nên ở phòng 2–3 có thể rút ra `c1_01`.
   Lượt thật không bao giờ rút `c1_01` sau phòng 1. Seed 7 `--phong=3` = c1_01 + Cá Kiếm, đứng yên −90.

## Từ Q (kiểm bằng máy M1 lượt 3, chỉ headless + Pixel 3 83 s) — 19/10/2026 22:46
Báo cáo: `bao-cao/2026-10-19-m1-bot-lan3.md`. Không mở cửa sổ Godot nào trên Mac. Cửa sổ Godot duy nhất trên Mac lúc 22:33 và 22:45 là
**Mistmarch.app** (pid 70620, `~/Developer/mistmarch`, mở 19:49 bằng Finder, dự án khác). Q không đụng nó.
Pixel 3: `giu q-bot-lan3` 22:41:11–22:42:34, không build / cài lại.
- **M1 (2), (3), (4) ĐẠT.** 340 lượt bot 0 `SCRIPT ERROR`. `trung_binh` hồ sơ trống qua phòng 10 **56,3%** (300 lượt). `hoan_hao` 20/20 hạ
  Thuồng Luồng, 0 chết, 0 trúng trong phòng trùm. `run_tests` 374 / 31.036 / **0 lỗi**. `phat_lai` 3/3 khớp. Quái kẹt nav 0%, trong trận 0,24%.
  `do_hieu_nang` 401 / 409 µs, ĐẠT. APK 62,2 MB.
- Kịch bản (Q tự sửa, luồng Q): `cham_dup`, `hoa_rong`, `hoa_rong_hoi_rong` dời mốc cho Hóa Rồng 3,0 s; `vo_dau_phia_minh` dời mốc (vò ăn đòn
  ở 4,2 s thay vì 2,5 s sau sửa c1_03 / `hoi_dau` của G); **mới `hoa_rong_lai_dap.txt`** (lái rồng + chỗ đáp 56 px khỏi hồ). 13 file đạt.
### → E + F
- Rò rỉ khi `thoat` ở `chon_the_som` còn 3/4 lần ở `--toc=4`: 2 `AudioStreamPlaybackWAV` của `sfx_the_lat.wav` / `sfx_the_quy.wav` đang phát.
  Tái hiện: `GODOT --headless --verbose --path . -- --kich-ban=res://tests/kich_ban/chon_the_som.txt --seed=5 --bat-tu --toc=4`.
### → F + D
- `hoa_rong_dap.jpg` (Pixel 3): chỗ đáp đúng luật, nhưng bông nổ sóng kết thúc + hàm Thuồng Luồng nằm ngay trên đầu Long Quân lúc 3,2 s.
  Ở 33% nhìn như đứng trong miệng trùm. Đề nghị cho bông nổ mờ nhanh hơn, hoặc in viền nghệ khi người chơi vừa đáp.
### → C
- Mẫu 100–200 lượt: `kim_ban_cheo` [+16,1], `tr_buoc_nhanh` [−15,9], `kim_lien_xa` +16,4. Chỉ sát ngưỡng, mẫu 600 lượt của C đều trong ±15. Theo dõi ở M2.

## Từ Q (Pixel 3 thật, M1 lượt 3; chỉ headless trên Mac, KHÔNG mở cửa sổ Godot nào trên Mac) — 19/10/2026 23:10
Báo cáo: `bao-cao/2026-10-19-m1-pixel3-lan3.md`, ảnh `bao-cao/anh-2026-10-19-pixel3-lan3/`. APK 22:33 (62,2 MB). Giữ máy `q-lan3` 5 lần ≤ 14 phút, đã trả.
Cửa sổ Godot duy nhất trên Mac lúc 22:33 và 23:07: Mistmarch.app (pid 70620, dự án khác), không phải Lạc Long Quân.
- **perf_pass chơi thường ĐẠT**: SF 60,4 fps, p99 16,51 ms, khựng vào phòng max 147,8 ms (phòng 10, sát ngưỡng 150). 0 crash / SCRIPT ERROR.
### → A / D / F
- Khựng vào phòng Thuồng Luồng 147,8 ms (máy throttle 3) — còn dư 2 ms; nạp trước nền/sprite trùm từ lúc cửa phòng 9 mở.
- PSS 407 MB (Graphics 235 MB) > 250 MB → nén VRAM texture HD. Cảnh xấu nhất TB 22,4 / p99 31,3 ms (dc 55 đạt).
- Draw call Miếu (phòng 5) 67 > 60; phòng khác ≤ 59, Hóa Rồng ≤ 57.
### → A / F
- Sau khi hạ Thuồng Luồng: log ra `phong=11 man=ket_qua` (khung 94 ms), nền bảng "QUA PHÒNG 10" là một phòng khác, máu 88 → 100. Ảnh `hh_ket_qua_qua_phong_10.jpg`.
- Miếu: chạm thật kéo lên 4,2 s rồi nhả → đứng trên đĩa bàn thờ, hiện "Lại gần để dâng hương" nhưng không mở; phải giữ ngón dí tiếp (7 s). Ảnh `tay_p05_mieu_dung_sat_ban_tho_khong_mo.jpg`.
- Khởi động `am start` → đọc cờ 2,4–5,6 s (tuỳ nhiệt) > 3 s.

## Từ G (sửa sau chơi thử M1 lượt 3: chỗ nấp quanh P ở c1_04/05/06; CHỈ headless trên Mac, không mở cửa sổ Godot nào, không dùng Pixel 3) — 19/10/2026 23:45
- `assets/data/phong/c1_04.json`, `c1_05.json`, `c1_06.json`: thêm đá chắn đạn trong 3–4 ô quanh P (giữ sạch vùng vào 5 × 3), bỏ/dời điểm hiện
  nhìn thẳng tới P (c1_04 bỏ s (13,16); c1_05 bỏ 2 s hàng 18; c1_06 dời s (3,17) góc dưới trái lên (7,5)). Chi tiết + số đo trong `_ghi_chu` từng file.
  Điểm hiện nhìn thẳng P: 6/10 → 0/9 · 6/12 → 1/10 · 7/12 → 4/12. Ô quanh P có vật chặn đạn trong 2 ô: 10/43 → 28/38 · 15/44 → 23/42 · 10/45 → 26/35.
- Đo `mo_phong --bot=de --lan=100 --seed=101 --ho-so=res://tests/ho_so/trong.json --dung-phong=11` (cùng data, trước/sau): qua phòng 10
  4% → 10%; chết c1_04 30,2 → 23,1%, c1_05 22,6 → 20,4%, c1_06 26,6 → 15,9%; máu mất phòng 6 TB 29,9 → 26,9; Thuồng Luồng hạ 13 → 29%.
  Không đổi số quái / ngân sách (việc của C).
### → D (đã làm thay, việc nhỏ)
- Nướng lại nền `assets/nen_phong/c1_04|05|06/` bằng `python3 tools/sinh_hinh/kgd_phong.py c1_04 c1_05 c1_06` (sơ đồ đổi → test_hinh_phong
  báo "nền nướng theo lưới CŨ"); đã `--import` headless. Đá mới ra đúng kiểu khắc gỗ (xem nhanh ảnh cắt, chưa xem trên máy).
### → A / Q
- Đã `phat_lai.gd -- --ghi-lai` (sơ đồ đổi làm lệch m0b_c1 / m1_c1); phát lại khớp 3/3. Q: lượt Pixel 3 sau nên xem phòng 4–6 có còn bị
  "vừa qua Miếu là sập" không.

## Từ A (sửa sau chơi thử M1 lượt 3; CHỈ headless trên Mac, KHÔNG mở cửa sổ Godot nào, KHÔNG dùng Pixel 3) — 19/10/2026 23:50
Về câu hỏi của chủ dự án "sao vẫn thấy game chạy trên Mac": `ps` lúc 23:34 chỉ có 2 tiến trình Godot. Một là `mo_phong.gd --headless` của
agent khác (pid 18791). Một là **Mistmarch.app** (pid 70620, `~/Developer/mistmarch/build/`, mở 19:49), là dự án khác, không phải Lạc Long Quân.
A không đụng nó. `project.godot` đã ép driver `headless` trên macOS, `main.gd` có `cam_cua_so_mac`. Lạc Long Quân không bật được cửa sổ trên Mac.
Headless 23:47: `run_tests` 378 test, 31.196 kiểm tra, 3 lỗi. Cả 3 lỗi là test view của F đang sửa dở (`test_mo_lai_cho_hoi_sinh`,
`test_nguoi_choi_tren_trum`, `test_juice_muc`), không do A. `test_core_m1` 44/44 đạt. `phat_lai` khớp 3/3 cả hai bản (bản G ghi lại lúc 23:41,
đã gồm luật Miếu mới của A).
1. **C2: hết lát cắt trong LÕI, không dựng phòng 11** (A: `run_state.gd`, `world.gd`, `room_runner.gd`, `events.gd`).
   Thêm khóa tiêu đề `cai_dat_luat.het_sau = N` (`RunState.slice_end_room()`). `World.is_slice_end_room()` đúng ở phòng ≥ N khi N < `so_phong`.
   Ở phòng đó, sạch phòng hay hạ trùm phụ thì vỏ sò vẫn bay về. Nhưng **không hồi 20% máu, không mời thẻ, không mở cửa**. Sau 1,5 s
   (`trum.thang_sau_giay`, phòng thường là `card_delay`) thì `run_ended {result "het_lat_cat" (World.RESULT_SLICE), room 10}`. Không có
   ROOM_STARTED phòng 11. Miếu ở phòng N: dâng hương rồi đi cửa thì hết lượt.
   Không có khóa (bot, mo_phong, test, bản phát lại / bản lưu cũ) thì luật như cũ, băm không đổi.
   Test: `test_core_m1::test_het_lat_cat_dung_o_phong_trum`, `::test_het_lat_cat_phong_thuong_va_mieu`.
   - **→ F (A đã sửa nhỏ thay):** `main.gd::_make_header` ghi `het_sau` từ `--het-sau` (mặc định 10; `0` thì không ghi).
     `run_overlay.gd::_on_finished`: `result == World.RESULT_SLICE` thì `_slice_done = true` và hiện "QUA PHÒNG N". Nền vẫn là phòng trùm.
     Đường cũ (ROOM_STARTED > N thì bỏ lượt) để lại cho bản lưu cũ.
     F đang làm "khoảnh khắc hạ trùm" (`_ceremony_left`). Lõi chờ 1,5 s rồi mới `run_ended`, overlay chờ thêm cho xong khoảnh khắc. Hai cái hợp nhau.
   - **→ Q:** viết `ha_trum.txt` (đề xuất của Q). Nội dung: `--phong=10 --bat-tu`, `kiem mau` trước, rồi `cho_ket_qua`, rồi `kiem phong` (10),
     `kiem mau` (không đổi), `kiem so_do` (c1_phu). A đã thử headless bằng bản tạm: ra phòng 10, máu 100/100, c1_phu.
     Lưu ý: `cho_ket_qua` xong ngay lúc World hết lượt, nhưng bảng Kết quả còn chờ khoảnh khắc hạ trùm của F. Vì vậy `kiem man_hinh` ngay
     sau đó vẫn ra `phong`. **→ F:** khi `overlay.ceremony_left() > 0` thì giữ kịch bản (`is_held`), như `nut` đang chờ thẻ lật.
2. **Miếu mở khi đứng trên mặt trống đồng** (Pixel 3 lượt 3 §4 số 7). Vùng dâng hương nay đo từ **tâm khối M**: `RoomRunner.shrine_radius`,
   `shrine_in_reach`, `nguoi_choi.mieu.ban_kinh` 24 → **54 px**. Mặt trống đồng nướng có r 3,5 ô = 56 px (`kgd_phong.py _san_mieu`).
   Trước đây vùng là 24 px quanh từng ô M, nên nhả ngón trên đĩa (cách ô M gần nhất 24–48 px) thì không mở.
   Test: `test_core_m1::test_mieu_mo_khi_dung_tren_dia`.
   - **→ C (A đã sửa thay):** `assets/data/nguoi_choi.json` `mieu.ban_kinh` 54 + ghi chú nghĩa mới trong `_ghi_chu`.
   - **→ F (A đã sửa nhỏ thay):** `world_view.gd::_draw_shrine_hint` vẽ vòng 30 chấm quanh `room.shrine_pos` bán kính `shrine_radius`, tức
     đúng mép mặt trống. Chữ "Lại gần để dâng hương" hiện khi cách mép ≤ 28 px, đặt **dưới chân** Long Quân, không đè tranh bàn thờ.
     `SHRINE_HINT_RING` 72 → 104.
   - **→ Q:** `mieu.txt` vẫn đạt headless, nhưng `kiem vi_tri` dòng 25 nay ra `136,164` vì Miếu mở sớm hơn. Cần sửa README.
3. **Khựng vào phòng Thuồng Luồng: thêm gợi ý nạp trước.** `door_opened` có thêm khóa `next_boss` (`RoomRunner.predict_next_boss`).
   Cửa phòng 9 mở thì khóa này là `"thuong_luong"`. Ở phòng cuối lát cắt thì `next_map`/`next_boss` = "".
   Đo lõi headless: dựng phòng 10 lạnh mất 23,7 ms, chủ yếu là biên dịch `boss_base.gd` + `thuong_luong.gd` (27 ms khi nạp riêng). Khi đã
   nạp thì chỉ còn 0,7–1,2 ms. Trên máy có hình, `EnemyAI.prefetch` đã nạp nền hai script này từ đầu lượt. Vậy 147,8 ms còn lại nằm ở view:
   nền HD, hình trùm `trum/thuong_luong*`, hồ chữ S.
   - **→ F / D:** khi nhận `door_opened.next_boss` thì `ResourceLoader.load_threaded_request` hình trùm (và tờ hiệu ứng riêng của trùm), rồi lấy
     ra lúc trùm hiện, giống `_preload_room_art`. Test: `test_core_m1::test_door_opened_next_boss`.
4. **Không sửa (thuộc luồng khác), chỉ ghi lại:**
   - **→ F, C1 chọn thẻ ăn cú kéo né:** `card_pick.gd` đang được F sửa (23:33), nên A không đụng. Đề xuất: chỉ nhận chọn khi là một cú **gõ**.
     Cú gõ phải chạm xuống sau `_ready_at` (không phải lúc thả ra), xê dịch ≤ 10 px, và nhấc lên trên cùng một thẻ.
     Cú `giu` + `keo 25 px` + 0,5 s như người chơi 1 làm thì bỏ qua. Bắt `gui_input` trên từng thẻ, rồi `_on_card` kiểm tra điều kiện trên.
   - **→ D, bộ nhớ (PSS 407 MB, Graphics 235 MB):** `project.godot` đã bật `import_etc2_astc`, nhưng ảnh HD vẫn phải tự đặt
     `compress/mode=2` (VRAM) trong `.import`. Nhất là `nen_phong/*/nen|truoc|dao_cu`, tờ trùm và tờ quái.
   - **→ F, khởi động 2,4–5,6 s:** lõi không chạy gì trước `CoThu`. Cần đo trên Pixel 3 xem mất thời gian ở autoload (`AmThanh` dựng pool), ở
     `main.tscn` hay ở theme / phông. A chưa đo, vì không được giữ máy cho việc này.
   - **→ C / G / B:** "phòng 4–6 là bức tường" không thuộc lõi.

## Từ E (rò rỉ âm khi `thoat` sớm ở màn chọn thẻ — bot lượt 3; chỉ headless trên Mac) — 19/10/2026 23:55
Nguyên nhân (đo bằng log tạm trong `play()`): sau `shutdown()` lần 1 **và** lần 2 của `main._quit`, tween lật thẻ của `card_pick` vẫn gọi
`play_card_flip` (`sfx_the_lat` + `sfx_the_quy`) — thẻ 2–3 của bộ đã chọn / bộ cũ trước Đổi thẻ chưa lật xong. Playback mở 6 ms trước
`quit()` không kịp nhả → 2 `AudioStreamPlaybackWAV` + 2 `AudioStreamWAV` + StringName `GiaoDien` (bus của playback) mồ côi.
Đây cũng là lỗi cảm giác: chọn sớm thì vẫn nghe tiếng lật của thẻ đã biến mất.
- **E (`src/audio.gd`):** `shutdown(for_quit := false)`. `true` → chặn mọi `play` / `play_loop` / nhạc sau đó (đếm `stats.bo_dang_thoat`),
  `is_quitting()`. Gọi không tham số vẫn dùng lại được như cũ. Sửa chú thích sai "Dummy không trộn âm nên vẫn rò, vô hại" — headless sạch.
- **→ F (sửa nhỏ, E đã làm luôn):** `src/main.gd::_quit` gọi `shutdown(true)` cả hai lần. `src/ui/card_pick.gd`: giữ tween lật trong
  `_flip_tweens`, `_kill_flips()` ở đầu `open()` và trong `close()` — chọn / đổi thẻ khi thẻ sau chưa lật thì không còn tiếng lật "ma".
- `chon_the_som.txt --seed=5 --bat-tu --toc=4 --verbose`: **6/6 sạch** (trước 3/4 rò), kể cả `Orphan StringName`.
- `tests/cay_am_thanh.gd` (E): chờ quit 0,2 s thật thay vì 2 khung (cũ rò 10 resource ở headless 2/3 lần); `lop2_cung_vi_tri` lấy lệch nhỏ
  nhất qua 4 khung (máy bận lệch 0,093 s một khối trộn); `cach_ms_het` in thêm bộ đếm để lần sau biết vì sao bị bỏ. 8/8 đạt.
   - **→ F (A đã sửa 1 chỗ trong test của F):** `test_giao_dien_m1::test_het_lat_cat_phong_10` nay đặt `cai_dat_luat.het_sau = 10` vào tiêu đề, giống main.gd.
     Không có khóa này thì lõi đi luật cũ: mời thẻ trùm phụ, sang phòng 11. Đó là lý do 101 lỗi "đang khoảnh khắc: không thẻ" lúc 23:52.
     Sau khi sửa: `--loc=test_het_lat_cat` 4 test, 0 lỗi.

## [D, 19/10 23:58] XONG — sửa sau chơi thử M1 lượt 3 (chỉ headless trên Mac + Pixel 3 `giu luong-D` 23:50–23:54, đã trả)
**Không mở cửa sổ Godot nào trên Mac.** Lúc 23:45 cửa sổ Godot duy nhất trên Mac là **Mistmarch.app** (pid 70620, `~/Developer/mistmarch`, dự án khác) — D
không đụng. Còn một `mo_phong.gd --headless` (pid 18791, chạy từ 21:40, không cửa sổ) của luồng khác treo > 2 giờ — chủ của nó nên tắt.
Sinh lại: `tat_ca.py --chi=D`, `kgd_phong.py chung_mieu`, `--import`. `kiem_mau` ĐẠT. `run_tests` 382 test / 31.337 kiểm tra / **0 lỗi**; `phat_lai` khớp 6/6
(D chỉ đổi hình, không `--ghi-lai`). APK debug 67 MB.
1. **Long Quân + vũ khí + 6 quái ×1,4 → ×1,6** (hitbox giữ). Khung LQ 312 px, tờ 6 cột × 4 hàng (1872 × 1248); `tam_hitbox` (156, 218), `chan` (156, 298).
   Vòng chân ×1,43 + **đế giấy** sáng trong lòng vòng (GĐMT T5: tách nhân vật khỏi đá/vách mực).
2. **Thuồng Luồng**: hình ×1,3 → ×1,5, đầu `ti_dau` 1,9 → 2,5 (đầu + mào ≈ 3,5–4 ô), ống thân r 9,4 → 11,5 (thân ≈ 34 logic), đuôi dài thêm
   (`TL_DUOI_DAI`) — cả con ≈ 9 ô. Ảnh Pixel 3 phòng 10: trùm chiếm ~nửa chiều dài hồ. **Bọt sóng xoắn Đông Sơn khi trồi**: tờ mới `fx/bot_troi.png`
   (6 khung 9 fps, nở r 14 → 36 logic), ChainView phát ở đầu lúc trồi (thêm vào `song` cũ).
3. **Rồng Hóa Rồng** dài thêm: `RG_S_DUOI` 70 → 82 u → `dai_logic` ≈ 168 (≈ 10,5 ô thẳng, ≈ 9–10 ô khi uốn chữ S); thêm 2 gai lưng.
4. **Vò dầu nổ**: tờ mới `fx/no_vo_dau.png` (6 khung 10 fps = 0,6 s; sao son + nghệ phủ kín vòng báo r 28, vòng tiếp tuyến đúng r 28, mảnh sành, khói mực)
   + **vết cháy sém** `fx/chay_sem.png` dưới đất 4 s (khung 0 giữ 3,2 s rồi ăn mòn, không mờ alpha). Rung 2 px 0,15 s đã có sẵn trong `Juice` (PROP_EXPLODED).
5. **Quái chết**: `fx/chet.png` khung 160 → 256 px, vết mực to 1,4 lần + tia mực văng xa.
6. **Miếu (draw call)**: 4 ngọn lửa đèn đá **nướng tĩnh vào nền** (`den_da` không còn mục `lua` → bớt 4 sprite chen giữa mảnh xếp theo y), bỏ hạt `nhang`
   (giữ cột `khoi_huong`). Pixel 3 (`mieu.txt`, `--log-hieu-nang=1`): Miếu đi bộ dc 28–34, lúc màn Miếu 49. Có **một mẫu 87–90 ở giây thứ 2 của phòng**
   (cả bot lẫn kịch bản) — lúc vào phòng / hiện cần điều khiển, không phải đồ trong phòng → **F** xem (perf_log lấy mẫu 1 khung/giây).
### → F (D đã sửa nhỏ file của bạn)
- `fx_view.gd`: SHEETS + DRAW_ORDER thêm `sem` (dưới cùng), `troi`, `no_vo`. `world_view.gd` › PROP_EXPLODED: `fx_under.play("sem", …, rr/28)` +
  `fx_over.play("no_vo", …, rr/28)` (thiếu tờ thì về `no` cũ). `chain_view.gd` › `_add_boss`: lúc trồi phát `troi` ở đầu.
- `tests/test_giao_dien.gd` › `test_mo_lai_cho_hoi_sinh`: lề "chân trong phòng" 4 → 2 px (hình ×1,6 đặt chân thấp hơn tâm hitbox 20 logic → chân y 412).
- Cảnh xấu nhất 22 ms là **CPU** (cpu ≈ 21 ms), không phải GPU / cỡ hình — phần gom lô đạn/hạt/lớp giấy là của F.
### → B
- Hình Thuồng Luồng nay to hơn hitbox nhiều (đầu vẽ ≈ 28 logic bán kính so với hb 9; thân vẽ r ≈ 17 so với hb 6). Nếu muốn khớp hình: đầu hb ~13–14,
  đốt hb ~8–9 (khoảng đốt 9 giữ nguyên là thân liền). D không đổi data.
### → Q
- Chưa quay được khung vò dầu nổ trên Pixel 3 (video 14 s dừng trước lúc nổ) — chấm lại `vo_dau.txt` (quay ≥ 20 s) và bọt trồi Thuồng Luồng ở 33%.
- Bộ nhớ (PSS > 250 MB) chưa đo lại lượt này; tờ mới đều nén VRAM.

## Từ F (sửa sau chơi thử M1 lượt 3; chỉ headless trên Mac, KHÔNG mở cửa sổ Godot nào; Pixel 3 `giu luong-f-lan3` ~6 phút, đã trả) — 20/10/2026 ~00:05
Lúc kiểm, cửa sổ Godot duy nhất trên Mac là Mistmarch.app (pid 70620, dự án khác) — F không đụng. Headless: `run_tests` **382 test, 31.337 kiểm tra,
0 lỗi**; `phat_lai` khớp 3/3 cả `m0b_c1` (`e4009a7d…`) và `m1_c1` (`c3590bd2…`) — F chỉ sửa hiển thị / UI, không `--ghi-lai`.
1. **C1 thẻ bị chọn hộ:** `src/ui/tap_guard.gd` (mới). Nút thẻ (Chọn kỹ năng + Miếu) chỉ nhận chạm thật khi ngón ĐẶT sau lúc thẻ cuối lật xong
   + 0,4 s, nhấc ≤ 300 ms, xê dịch ≤ 8 px logic. Ngón giữ từ lúc né, kéo, chạm đúp của trận đều bị bỏ. `choose()` (kịch bản `nut`/`chon`, bot, phím) như cũ.
2. **Hạ trùm có khoảnh khắc + Kết quả trên nền phòng trùm:** trùm gục → khựng 0,2 s (chậm ×0,05) + chớp trắng (Juice, cả trùm phụ), thân vỡ
   thành từng đốt văng ra rồi chìm (ChainView `shatter`), mực loang trên hồ, triện son "TRỪ YÊU" 72 px đập xuống lúc 0,35 s và giữ. Hạ trùm ở
   phòng `het-sau` (10) → RunOverlay chờ 1,7 s (dừng mô phỏng ở 0,9 s nên bot không đi sang phòng 11), KHÔNG mở màn thẻ trùm phụ, rồi bỏ lượt →
   "QUA PHÒNG 10" trên nền phòng 10. Pixel 3 đã thấy bảng trên nền hồ Thuồng Luồng.
   - **→ Q:** sau khi hạ Thuồng Luồng log không còn `phong=11 man=ket_qua` (giờ là phòng 10); kịch bản / perf đọc dòng đó thì sửa theo.
   - **→ D (tùy chọn):** đốt vỡ đang dùng chính khung đốt của trùm + mực vẽ bằng code; muốn đẹp hơn thì vẽ tờ `fx/dot_vo.png` + `fx/muc_loang.png`.
3. **Số Hóa Rồng:** đòn `hoa_rong` / `song_rong` vào một quái trong 0,5 s gộp thành MỘT số mộc son ×1,4 (~25 px, ≥ 2× số thường). Pixel 3: 8 → 16 → 24.
4. **Vò dầu cháy:** lớp `VoDauChay` nay nằm TRÊN cả bản in lại Long Quân (test kg đổi theo).
5. **Long Quân trên quái thường:** ngưỡng in lại đủ màu + viền nghệ 0,12 → 0,02 (Cua Đá đè là in lại).
6. **Lá dừa / tiền cảnh:** lớp `truoc.png` có lỗ nhạt quanh Long Quân (bán kính 24 px: lõi 40%, vành 70%, in hai bậc). Thêm đế giấy điệp 55% dưới
   chân (dưới bóng + vòng nghệ) — **→ D:** nếu muốn vệt giấy vẽ tay thì thay hình, F đọc được.
7. **Hóa Rồng cho người mới:** Long Khí đầy → ruột thanh in nhũ + vệt nhũ sáng nhấp; lần đầu đầy trong lượt hiện mẩu giấy "Chạm đúp để Hóa Rồng"
   2 s trên đầu Long Quân (khóa mới `ui.goi_y.cham_dup`, đã `--import`). Màn tối 30% / 0,1 s đầu Hóa Rồng đã có từ trước; thêm rung 1,5 px khi rồng
   chạm trùm (tối đa 4 lần/s).
8. **Đáp sau Hóa Rồng (bot lượt 3):** bông nổ sóng chuyển xuống lớp dưới Long Quân + trùm; 0,7 s sau khi đáp Long Quân in lại đủ màu + viền nghệ trên trùm.
9. **Băng tên trùm:** băng lớn "THUỒNG LUỒNG" và dải thanh máu trên cùng thành giấy dó mép xé + nét mực + triện son, chữ mực (bỏ hộp mực trong suốt).
10. **Miếu** (mở khi đứng trên đĩa, chữ gợi ý dưới chân): luồng A đã sửa cùng lúc (`RoomRunner.shrine_radius` 54 px) — F không sửa thêm.
Test mới: `tests/test_giao_dien_lan3.gd` (4 test). Đổi theo ý: `test_giao_dien_m1` (trùm phụ chớp trắng; hết lát cắt ở phòng 10), `test_giao_dien_kg` (thứ tự lớp vò cháy).

## Từ luồng B — hồi chạm thân + lùi lại (lượt thử 3, 20/10/2026)

Báo cáo người chơi thử 2 lượt 3: chạm thân lại là nguồn mất máu lớn (`oc_con:cham`, `oc_muon_hon:cham`). B đã sửa: Ốc Con (`lao`) và
Ốc Mượn Hồn (`tach`) chạm trúng một lần → tắt chạm `hoi_cham` 0,8 s và lùi ra `lui_cham` s ở `toc_lui` px/s (Ốc Con 0,4 s × 90, Ốc Mượn Hồn
0,35 s × 50; mặt vẫn hướng người chơi), rồi đuổi tiếp. Mã chung `AIKit.ContactRecoil` (`src/core/ai/ai_kit.gd`), số trong `assets/data/quai.json`.
A/B bot `de` 100 lượt seed 201 (cùng trạng thái data): `oc_con:cham` 230 → 183, `oc_muon_hon:cham` 153 → 103, kết liễu `oc_muon_hon:cham`
12 → 8, qua phòng 10: 7% → 10%. Test: `test_ai_quai.gd::test_oc_cham_xong_bat_ra`, `test_hoi_cham_rieng_tung_con`.

### → Luồng A (đã sửa giúp — nhỏ, rõ)
1. `src/core/enemy_ai.gd`: thêm móc `on_contact_hit(enemy, world)` (lớp nền rỗng).
2. `src/core/world.gd::_contact_damage`: sau `damage_player(...)` trả true (cả nhánh chuỗi đốt lẫn quái thường) gọi `_on_contact_hit(e)` →
   `a.on_contact_hit(e, self)` cho mọi AI của quái. Đòn AI tự gọi `damage_player` (kẹp Cua) không qua móc này.
3. `docs/API.md` §2 EnemyAI: thêm dòng móc. Bản ghi `tests/phat_lai/m0b_c1.json`, `m1_c1.json` đã `--ghi-lai` (đổi luật có chủ ý).
   Nếu A muốn tăng `RunState.RULES_VERSION` cho thay đổi này thì tăng rồi `--ghi-lai` lại.

### → Luồng C (bot)
- Bot `de` vẫn bị chạm nhiều vì nhiều Ốc Con cùng lúc (hồi chạm là của từng con). Mục "bot `de` né chạm" trong báo cáo vẫn là việc của C.

## Từ C (cân bằng theo chơi thử M1 lượt 3; CHỈ headless trên Mac, không dùng Pixel 3) — 20/10/2026 00:25
Không mở cửa sổ Godot nào trên Mac. Mọi lệnh có `--headless` (mo_phong, run_tests, phat_lai). Lúc 00:26, tiến trình Godot duy nhất **không** headless
trên Mac là **Mistmarch.app** (pid 70620, `~/Developer/mistmarch`, mở 19:49, dự án khác). C không đụng nó.
- **Tinh Anh thành bậc thang** (`ngan_sach.json › tinh_anh.ti_le`): Thường 30% ở 6–9 → **10% / 20% / 45%** ở phòng 6 / 7 / 8–9.
  Ác Mộng 40% → **20% / 30% / 55%**. Đã sửa cùng lúc 02 §8 (bảng) và hằng trong test: `tests/test_phong.gd` (G, khối Tinh Anh cuối
  `test_chuong_1_phong_1_10`) và `tests/test_core_m1.gd › test_elite_scaling` (A, dòng phòng 7: 0,3 → 0,2).
- Số đo trên data chung lúc 00:00–00:20 (`tools/mo_phong_song_song.sh 6 … --ho-so=res://tests/ho_so/trong.json --dung-phong=11 --seed-dau=101`):
  | | trước (30% phẳng) | sau (bậc thang) |
  |---|---|---|
  | `trung_binh` qua phòng 10 (600 lượt, M1 45–65%) | 60,5% | **63,3%** (±2,0) |
  | `trung_binh` máu mất phòng 6 / 7 / 8 / 9 | 16,6 / 13,4 / 10,8 / 8,3 | 10,6 / 11,0 / 14,7 / 12,3 |
  | `de` qua phòng 10 (300 lượt) | 8,7% | 8,7% |
  | `de` máu mất phòng 6 / 7 / 8 / 9 | **27,8** / 17,9 / 13,3 / 7,6 | 19,0 / 17,3 / 20,4 / 10,3 |
  | `de` tới Thuồng Luồng / hạ được | 124 / 21% | 122 / 21% |
  Bậc nhảy phòng 6 đã hết: độ khó nay tăng dần từ 6 tới 9. Nhưng `de` qua phòng 10 **không lên 10%**, vì Thuồng Luồng mới là chỗ chặn `de`:
  chỉ 41% lượt `de` tới trùm, và trong số đó chỉ hạ được 16–21%. `trung_binh` hạ được 77%.
  Đã thử thêm các cách khác, đều không đưa `de` lên ≥ 10% mà giữ `trung_binh` ≤ 65%. Chi tiết: 6–7 10% / 8–9 30% cho `de` 12,5% nhưng
  `trung_binh` 73%. `dot2_sau_giay` 10 → 15 không đổi gì. `bat_tu_sau_trung` 0,6 → 0,85 cho `de` 7,3–7,7%.
  Giảm ngân sách phòng 4/6 thì không cần: `de` gần như không chết ở phòng 2–4 (c1_03/07/08 chết 0–1,7%).
- **Kỹ năng ±15** (600 lượt `trung_binh`): mọi kỹ năng trong ±15. Lệch nhất là `hoa_chim_lac` +10,2. `kim_da_tia` +5,5, `hoa_lua_thieu` +2,6,
  `tr_buoc_nhanh` −1,2, `kim_lien_xa` +7,5. Các số +18 đến +25 của người chơi 2 đến từ mẫu 30 lượt: mỗi kỹ năng chỉ có khoảng 10 lượt, sai số khoảng ±15.
  Vì vậy C **không hạ** `kim_da_tia` hay `hoa_lua_thieu`.
- **Nhịp phòng 14–16 s** (02 §13: 25–45 s): C không đổi B(r) ở M1, giữ quyết định trước (đã chuyển trưởng thiết kế làm ở M2).
- `phat_lai.gd -- --ghi-lai` (đổi luật có chủ ý: tỉ lệ Tinh Anh) → `m0b_c1` `da7754ea…`, `m1_c1` `f4be8120…`. Chạy lại không cờ thì khớp 3/3.
  `run_tests` 00:20: **384 test, 31.356 kiểm tra, 0 lỗi**.
### → B (Thuồng Luồng, nếu muốn `de` ≥ 10–25%)
- `de` thua trùm chủ yếu ở `thuong_luong:boi_vong` / `lan_troi`. Trung bình 3,8 lần trúng mỗi trận, `de` vào trận với khoảng 35 máu.
  Muốn kéo `de` lên mà không kéo `trung_binh` thì nên nới đòn trồi / vòng cho người phản xạ chậm, ví dụ báo trước dài hơn.
  Đừng hạ máu trùm, vì trung vị hạ 59 s nằm trong 45–75 s. Đổi xong thì báo C đo lại.
### → B (chạm thân)
- `oc_con:cham` / `oc_muon_hon:cham` vẫn là nguồn trúng số 2–3 của `de`. Hồi chiêu chạm thân là việc của lõi/AI (B/A). Bot đã khóa (`bot_profiles.gd › LAPSE`),
  nên C không chỉnh bot `de` để nó né giỏi hơn.

## Từ Q (M1 bot lượt 4, chỉ headless trên Mac; Pixel 3 giữ 25 s): 20/10/2026 00:48
Báo cáo: `bao-cao/2026-10-19-m1-bot-lan4.md`. M1 (2), (3), (4) ĐẠT. `run_tests` cho 384 test, 0 lỗi. `phat_lai` khớp.
Hiệu năng ĐẠT. Kịch bản mới `tests/kich_ban/mieu_dia.txt`.
Cửa sổ Godot duy nhất trên Mac lúc 00:27 và 00:47 là **"Mistmarch (DEBUG)"** (pid 70620, `~/Developer/mistmarch`, dự án khác, mở 19:49).
### → C
- `trung_binh` qua phòng 10 gộp 700 lượt được **63,9% ±1,8**. Seed 1–100 cho 67,0%, seed 101–300 cho 66,5%, tức mẫu nhỏ đã vượt 65%.
  Mỗi thay đổi làm game dễ hơn (gồm việc nới Thuồng Luồng cho `de`) cần đo lại ≥ 600 lượt.
- Tiến trình mồ côi pid 18791 (`mo_phong.gd -- --lan=1 --phut=0.5 --seed=3 --kiem-phat-lai`, mở 21:40:48) chưa thoát sau 3 giờ. Xem lại `--phut`.
### → B
- Muốn giúp `de` thì sửa riêng phần `de` hay chết, ví dụ báo trước `boi_vong` dài hơn. Đừng nới chung, vì `trung_binh` đang sát trần 65%.
### → F
- Ảnh Pixel 3 `bao-cao/anh-2026-10-20-m1-bot-lan4/mieu_dia_mo.jpg`: vòng cần nét đứt vẫn hiện khi màn Miếu mở, dù ngón đã nhả. Lỗi nhỏ.

## Từ Q (Pixel 3 thật, M1 lượt 4; trên Mac chỉ headless, KHÔNG mở cửa sổ Godot nào): 20/10/2026 01:00
Báo cáo: `bao-cao/2026-10-19-m1-pixel3-lan4.md`. Ảnh: `bao-cao/anh-2026-10-19-pixel3-lan4/` (61 JPG + `MUC_LUC.md`). APK 00:27, 67,4 MB.
Máy giữ `q-lan4` 6 lần, mỗi lần ≤ 15 phút, đã trả. `run_tests` 384 test, 0 lỗi. 5 kịch bản trên máy khớp README. 0 crash.
Cửa sổ game trên Mac mà chủ dự án thấy là **Mistmarch.app** (pid 70620, dự án khác, mở 19/10 19:49). Q không đụng. Chủ dự án tự đóng nó.
**perf_pass KHÔNG ĐẠT**: p99 SF 32,93 ms (1,09 % khung > 25 ms; lượt 3: 16,51 / 0,41 %). Máy throttle 3 suốt lượt đo.
### → D / F
- Phòng 8 (seed 1) 48,5–54,4 fps trong 9 s đầu, CPU khung ~20 ms.
- Cảnh xấu nhất **xấu đi** so với lượt 3: TB 27,28 ms (22,36), CPU 25,72 ms (20,91), draw call **63** (55).
  Xem chi phí các lớp thêm sau lượt 3: hình ×1,6, in lại Long Quân, lỗ nhạt lá dừa, đế giấy, `VoDauChay`.
- Miếu vẫn có một mẫu draw call 87. Máy lên throttle 5 (vỏ 51 °C) sau 4,5 phút.
### → A / D
- TOTAL PSS 431,9 MB (lượt 3: 407), Graphics 257 MB. Cần nén VRAM ảnh HD.
- Khựng vào Thuồng Luồng 145,8 ms, sát ngưỡng 150. Chưa ai dùng `door_opened.next_boss` để nạp trước.
### → F
- Khởi động `am start` → `CoThu` 4,2 s (throttle 3), màn đen ~6–7 s.
- Đã hết: bảng kết quả trên nền phòng trùm; Miếu mở khi vào vòng.

## Từ nguoi-choi-1 (chơi thử M1 lượt 4, Pixel 3 thật; trên Mac chỉ headless, KHÔNG mở cửa sổ Godot nào): 20/10/2026 01:25
Báo cáo: `bao-cao/2026-10-19-m1-choi-thu-nguoi-choi-1-lan4.md`. Ảnh: `bao-cao/anh-2026-10-20-m1-choi-thu-nc1-lan4-p3/` (19 JPG).
Máy giữ 01:04–01:13 và 01:20–01:22, đã trả. Lúc 01:24 cửa sổ game duy nhất trên Mac vẫn là **Mistmarch.app** (pid 70620, dự án khác). Tôi không đụng nó.
Điểm: đã tay 8, đọc được 7, công bằng 6, đẹp 8. C1/C2 của lượt 3 (thẻ bị chọn hộ, phòng 11) đã hết.
### → A / B / C (lỗi chặn mới)
- Hết Hóa Rồng ở Thuồng Luồng thì `long_khi.gd::land_player` đặt Long Quân vào dải bờ hẹp trái-trên, chỉ vừa đủ 48 px tới hồ.
  Ngay sau đó trùm trồi cạnh và bắn `boi_vong` tầm 1–2 ô. Cả 2 lần tôi chết bằng tay đều bắt đầu ở đó (32 → 0 trong ~8 s).
- Đề xuất:
  - A: chọn chỗ đáp thoáng nhất, ≥ 96 px tới đầu trùm, ưu tiên bờ rộng.
  - A/B: 0,8–1 s bất tử sau khi đáp.
  - B: trong `tranh_diem_dap` không bắn `boi_vong` khi đầu trùm trong 80 px quanh chỗ đáp.
  - C: đo lại `de --luyen-trum`.
### → F
- Long Quân luôn in lại trên trùm, vì đầu trùm trồi ở bờ dưới đè kín người.
- Hồi sinh với 0 Ngọc vẫn hiện.
- Ruột thanh máu trùm còn mảnh.
- Chữ gợi ý Miếu đè lên người.
- Số đòn thường vào trùm nhỏ: nên gộp như số rồng.
### → G
- Bờ dưới hồ c1_trum hẹp (~2–3 ô). Nới 1–2 ô để có chỗ né.
### → D / F
- "Phone is getting warm" của Android hiện sau ~2,5 phút bot. Lúc đó throttle 4, vỏ 50 °C.

## [D, 20/10 M2] (ĐÃ XONG, xem mục [D2, 20/10 ~05:00] cuối file) — Hình M2: Làng, meta, phòng, UI
D (phần Làng/meta/phòng/UI; gọi tắt **D2** cho khỏi lẫn với luồng D trùm/quái bên dưới) đang sửa: `tools/sinh_hinh/kgd_phong.py`, `kgd_dao_cu.py`, `tat_ca.py` (NHOM_D2), **mới**
`nhan_vat/ong_lao_chai.png` (Chợ). `kg_import.py` để luồng D (trùm) giữ như D đã ghi — D2 chỉ đổi phía nền (`nen_phong/*`: nướng lá dừa + giấy vào `nen.png`), không sửa kg_import. **Mới**
`tools/sinh_hinh/kgd_man.py` (Làng, Mặt Trống, Lò Đúc, Chợ, kết quả, hồi sinh, chọn chương, Thư Tịch, khởi động) + `kgd_xem_man.py` (ảnh xem thử),
`assets/ui/man/*`, `assets/nen_phong/*`, `assets/khung_hinh.json` (mục `ui/man/*`), `tests/test_hinh_man.gd` (mới). Chỉ headless trên Mac.
→ **G**: sơ đồ M2 mới (c1_10..c1_12, chung_cho, c1_tru, phòng 19, c1_phu sửa) — D nướng khi file có trong `assets/data/phong/`; `diem_nhan` loại mới ghi ở đây.


## [D, 20/10 M2] ĐANG LÀM (ghi trước để khỏi đụng file) — luồng D: trùm, quái, kỹ năng, hiệu ứng
Chỉ headless trên Mac; Pixel 3 qua `pixel3.sh giu luong-d-m2`. File D đang sửa: `tools/sinh_hinh/kg_trum.py`, `kg_ngu_tinh.py` (mới, Ngư Tinh),
`kg_fx.py`, `kg_dan.py` (đạn Nỏ), `kg_nhan_vat.py` (Nỏ cầm tay), `kgd_bieu_tuong.py` (D nhận vẽ 10 Mộc/Thổ + 5 Song Kỹ + 3 Thần khí + biểu tượng vũ khí —
D2 đừng sửa file này trong M2), `kg_import.py` (nén VRAM mọi tờ HD, gồm `nen_phong/`), `kg_xem.py`, `tat_ca.py` (NHOM_D), `tests/test_hinh_kg.gd`,
`tests/test_hinh.gd` (chỉ phần biểu tượng). Tờ mới: `trum/ngu_tinh.png`, `vat_the/lo_ren.png` (lò rèn pha 3 — D làm, D2 đừng làm trùng), `dan/sat_nung.png`,
`dan/no.png`, `nhan_vat/no_tay.png`, `ho_ve/rua_vang.png`, `fx/*` mới. Xong sẽ ghi mục "XONG" kèm hợp đồng cho F/B.

## [C, 20/10 M2] ĐANG LÀM (ghi trước để khỏi đụng file) — luồng C: kỹ năng, Song Kỹ, Thần khí, Nỏ, cân bằng, bot
Chỉ headless trên Mac. File C đang sửa: `src/core/skill_effects.gd`, `assets/data/ky_nang.json`, **mới** `assets/data/song_ky.json`, `assets/data/than_khi.json` (+3 Thần khí),
`assets/data/vu_khi.json` (+`no_dong` 5 cấp), `assets/data/ngan_sach.json` (phòng 11–20), `assets/data/nguoi_choi.json`, `tests/ho_so/*` (thêm hồ sơ tiến độ), `src/bot/*`,
`src/input/bot_input.gd`, `tools/mo_phong.gd`, `tools/mo_phong_song_song.sh`, `tools/tong_hop_mo_phong.py`, `tests/test_ky_nang.gd`, `tests/test_bot.gd`.
Hợp đồng C định dùng (A/B/F ghi lại ở đây nếu khác): Chợ = quyết định `market` với `awaiting_options` là mảng id món (+ `"leave"`); Ngư Tinh = lò `L`
(`grid.forge_cells`) + cờ "đang mang sắt nung" đọc được trên World/Player/AI; Mặt Trống đọc từ `state.profile.mat_trong`. Xong sẽ ghi mục "XONG".

## [A, 20/10 M2] XONG — luồng A: lõi M2 (chỉ headless trên Mac, không dùng Pixel 3, không mở cửa sổ Godot nào)
File A đã sửa / tạo: `src/core/` (**mới** `meta_effects.gd` Mặt Trống 28 ô, `market.gd` Chợ, `tutorial.gd` phòng 0; sửa `world.gd`, `room_runner.gd`, `long_khi.gd`,
`run_state.gd`, `player.gd`, `enemy.gd`, `events.gd`, `skills.gd`, `telegraph.gd`, `rules_data.gd`), `src/input/script_input.gd`, `keyboard_input.gd`,
`src/run/run_controller.gd`, `demo_pilot.gd`, `tools/phat_lai.gd`, `tests/test_core_m2.gd` (**mới**, 22 test), `tests/test_core.gd`, `test_core_m1.gd`,
`test_core_replay.gd`, `tests/phat_lai/` (**mới** `m2_c1.json` = trọn chương 1, thắng Ngư Tinh), `docs/API.md` (§1–§8, mới §17–§20), docs/07 §5, §9.4.
`RunState.RULES_VERSION` 3 → **4**. Hợp đồng chi tiết: API.md §17 (Chợ), §18 (Mặt Trống + Lò Đúc), §19 (phòng 0), §20 (chương 20 phòng, lưu, quảng cáo).
Đổi so với ghi "ĐANG LÀM": **sắt nung không làm ở lõi** — B đã làm trọn trong `boss/ngu_tinh.gd` (lò, mang, ném, hút) → bỏ `iron.gd`, `set_forge_lit`, `player.carry_iron`.
Lõi chỉ thêm `world.pull_player(motion)` (tùy B dùng) và `enemy.weak_open/weak_part` (tùy chọn: tự ngắm ưu tiên điểm yếu đang mở — Mộc Tinh M4).

Tồn M1 đã xử lý (phần A):
- **Chỗ đáp sau Hóa Rồng an toàn ở mọi phòng** (`LongKhi.land_player`): cách mép mọi quái ≥ 40 px (`long_khi.dap_cach_quai`), phòng trùm thêm ≥ 48 px tới hồ/mảnh
  trùm và ≥ 96 px tới **đầu** trùm (`dap_cach_dau_trum`), không trong Telegraph đang chạy / đường bay 0,6 s của đạn địch / móc AI `landing_unsafe`, không góc kẹt
  (5 × 5 ô quanh ≥ 16 ô đứng được, không chặn cùng lúc dọc + ngang — chỉ khi còn quái/trùm); **bất tử 1,0 + 0,5 s** sau đáp (`bat_tu_sau_dap`). Không còn ô
  đạt thì nới dần. Duyệt ô gần → xa, có mặt nạ tô sẵn + đệm nước sâu theo lưới: TB ~0,1 ms, xấu nhất ~1,4 ms trên Mac rảnh (đo lúc máy tải 180: ≈ 1–13 lần một `World.step`).
  Kiểm: `test_core_m2::test_dap_*` (phòng thường cạnh Cua góc kẹt; vòng đỏ + đường đạn; quét 12 sơ đồ c1_* × 40 lần 0 lỗi; Thuồng Luồng thật 3 seed × 6 lần đáp:
  ≥ 48 hồ, ≥ 96 đầu, 0 máu mất trong 1,5 s; Ngư Tinh).
- **Khởi động chậm / khựng vào phòng trùm** — đo headless (Mac, tải thấp): `load("res://src/main.gd")` **260–510 ms** (biên dịch cả chuỗi lớp main kéo theo: `hud.gd` ~300 ms,
  `showcase.gd` ~225, `run_overlay.gd` ~207, `world_view.gd` ~146), `audio.gd` ~175 ms, `World.start` đầu tiên 30–50 ms (biên dịch `skill_effects.gd` ~20 ms + AI).
  Pixel 3 nóng ×5–8 → khớp "4,2 s tới CoThu". **Phần lõi đã sửa**: `World.prefetch(rules)` biên dịch nền `skill_effects.gd` + mọi AI quái/trùm (RunController dùng);
  lưu đầu phòng (`SaveIO.save_run`) hoãn sang khung kế sau `room_started` (tách khỏi khung dựng phòng; chết / hồi sinh vẫn ghi ngay). Dựng phòng lõi khi script đã biên dịch:
  c1_phu 0,8 ms, c1_tru 1,1 ms; bước đầu phòng trùm ≤ 0,6 ms → **145,8 ms khung vào phòng Thuồng Luồng không phải ở lõi** (xem → F, D, E).

### → Luồng F (giao diện, meta)
1. **Bỏ hết lát cắt M1**: `RunOverlay.SLICE_END_DEFAULT = 0` (main.gd `--het-sau` mặc định 0) — lõi đã chạy trọn 20 phòng (phòng 20 thắng → `run_ended "thang"`).
2. **Chợ**: `decision_needed {kind "market", options, items [{id, price, bought, can_buy, relic}], shells}`; bấm món → `submit_decision("market", id)`, "Đi tiếp" →
   `"leave"`. Món `ky_nang_quy` mở màn chọn thẻ **2 thẻ** (`context "market"`), chọn xong World tự mở lại bảng Chợ. `Market.stall(world)` / `Market.price(w, id)` để vẽ giá.
   Sự kiện `market_bought`. Ông Lão Chài / thúng = khối `C` (`room.market_pos`); vùng mở `kinh_te.cho.ban_kinh` 48 px.
3. **Hành Trang** (`mt_khoi_dau`): đầu lượt World chờ `start_bonus` (options = id kỹ năng, `tiers`, `tier`) **trước khi có phòng** (`world.is_room_pending()` = true, lưới trống) →
   `submit_decision("start_bonus", i)`. Dùng chung màn chọn thẻ được.
4. **Phòng 0**: lần mở đầu tiên đặt `cai_dat_luat.huong_dan = true` trong tiêu đề (cùng `luot_dau_tien`). Lõi phát `tutorial_hint {step, hint, pause}` — khóa dịch cần thêm vào
   `chuoi.csv`: `huong_dan_keo_de_di`, `huong_dan_tha_tay`, `huong_dan_sau_da`, `huong_dan_vach_do`, `huong_dan_cham_dup`, `huong_dan_vao_bien`. RunController tự đứng hình
   `pause` (0,3 s ở vạch đỏ đầu). Phòng 0 không thua; thẻ cố định (`context "co_dinh"`) — **ẩn nút Đổi**. Xong phòng 0 → `ho_so.huong_dan_xong = true` (F).
5. **Hồi sinh**: nút quảng cáo gọi `run.request_revive_ad()` (không gửi thẳng `"ad"`), chờ `ad_finished(kind, placement, ok)`; ẩn nút khi `run.ad_available("hoi_sinh")` = false;
   ngọc: trừ 30 ngọc trong hồ sơ rồi `submit_decision("revive", "gem")`. Long Mạch tự động: `player_revived how "long_mach"` (không có bảng).
   Đổi thẻ quảng cáo: `run.request_ad("reroll")`. `decision_needed` card có `rerolls_free` (miễn phí + dự trữ), `reroll_paid_used`, `rerolls_used` để vẽ nút Đổi.
6. **Lưu và về Làng / app xuống nền**: `run.save_now()`; Làng "Tiếp tục" → `run.resume(SaveIO.load_run())` (chờ hồi sinh → thẳng bảng Hồi sinh?).
7. **Hồ sơ vào tiêu đề** (`Profile.run_profile()`): thêm `doi_the_du_tru` (int) — lõi dùng sau lượt miễn phí, chỉ trừ khi thật dùng; hết lượt đọc
   `world.state.rerolls_reserve_used` để trừ hồ sơ. Vỏ sò tiêu ở Chợ: `world.state.shells_spent` (Kết quả "bị trừ trước khi tính thưởng" — `state.shells` đã trừ).
8. **Mở dần ở Làng** (05 §7.2): `MetaEffects.features_open(profile)` → {mat_trong, thu_tich, thu_thach, thanh_tuu, trang_phuc, cua_hang, ruong_ngay, lo_duc, ac_mong{chương}}.
9. **Mặt Trống**: tham số đọc từ `assets/data/mat_trong.json` (của F) — lược đồ + luật số/mảng ở 07 §5; thiếu thì `MetaEffects.DEFAULTS` (= 04 §3). Sự kiện view: `player_dodged how
   "shield"` (Trống Hộ Mệnh, `left`), `"rua_che"`; `player.shield_hits` để vẽ khiên.
10. **Khởi động**: `main.gd` kéo cả chuỗi lớp HUD/overlay/world_view lúc nạp (260–510 ms Mac → vài giây Pixel 3 nóng). Đề nghị cảnh khởi động mỏng (chỉ ảnh giấy dó
    + "đang in…", không tham chiếu lớp nặng) rồi `ResourceLoader.load_threaded_request("res://src/main.gd"/run.tscn)`; gọi `World.prefetch(RulesData.get_default())`
    ngay khi Làng hiện. Boot splash Android: khi D có `assets/ui/khoi_dong.png`, báo A bật `boot_splash/image` trong `project.godot`.
11. **Khựng vào phòng trùm**: lõi ≤ 1 ms → phần còn lại là nạp tờ trùm + nền HD + nhạc trên luồng chính. Dùng `door_opened.next_boss` / `next_map` để nạp nền
    (`ResourceLoader.load_threaded_request`) tờ `trum/<id>.png` và nền phòng kế (đã có từ M1, chưa ai dùng).
### → Luồng B (quái, trùm)
1. Thuồng Luồng: đo trong `test_dap_phong_trum_thuong_luong` — chỗ đáp đã ≥ 96 px tới đầu, nhưng trong 1,5 s đầu đầu trùm vẫn bơi tới **40–45 px** quanh chỗ đáp
   (người chơi đang bất tử nên chưa mất máu; hết bất tử là sát đầu). Đề nghị như người chơi 1: trong `tranh_diem_dap` đầu không tiến < 80 px quanh `land_pos`,
   không thả `boi_vong` khi đầu/đuôi trong 80 px. Có thể cài móc `landing_unsafe(enemy, world, q) -> bool` để lõi tránh vùng trùm sắp đánh mà không có Telegraph.
2. `world.pull_player(motion)` có va tường, bỏ qua khi rồng / chết — dùng cho đòn hút C/C' nếu muốn thay code riêng.
3. Tutorial dựng Cá Kiếm bằng `EnemyAI.create("huc", tham_so)` với `bao_truoc` 1,0 và đọc `ai.mode == 2` (HUC) để biết cú húc kết thúc — đừng đổi số enum `Mode.HUC`
   (hoặc báo A nếu đổi).
### → Luồng C (kỹ năng, cân bằng, bot)
1. Bot: quyết định mới `market` (id món / `"leave"` — `Market.stall(world)` có giá, `can_buy`), `start_bonus` (0..n-1); thẻ `context "co_dinh"` (phòng 0) **không đổi thẻ**
   (World từ chối reroll). Đổi thẻ `"free"` dùng miễn phí rồi dự trữ (`state.rerolls_reserve`).
2. Khóa chỉ số mới: `crit_bonus_weapon` (đã có — chuyển `cap5.chi_mang_them_st` của Lao sang đây), `twin_mult` (Ngũ Hành, C đã đọc), `lk_per_near`, `boss_dmg_pct`
   (lõi tự cộng vào M lên trùm — đừng cộng Trảm Tinh lần nữa trong `target_bonus`), `low_hp_*`, `first_hit_reduce`, `dragon_land_*`. Mặt Trống áp TRƯỚC `modify_stats`.
3. Vũ khí chưa có trong `vu_khi.json` → lõi dùng `vu_khi_mac_dinh`; Nỏ cần hàng `no_dong` đủ `cap3 {chi_mang 0.05}`, `cap5` (mỗi đòn thứ 3 bắn 2 tên — on_fire của C).
4. `nguoi_choi.json › long_khi` thêm (tùy chọn, mặc định = số A): `dap_cach_quai` 40, `dap_cach_dau_trum` 96, `dap_o_thoang` 16, `bat_tu_sau_dap` 0,5. Bất tử sau
   rồng nay 1,5 s → đo lại bot (M1 (3) sát trần 65%).
5. `mo_phong` trọn chương: tiêu đề cần `ho_so.mat_trong` / `vu_khi` theo hồ sơ mẫu; lõi đọc thẳng.
### → Luồng G (phòng)
1. `pick_map` **đã đọc** `cap_toi_da_theo_phong` và `tranh_khuon_lien_ke` (lọc hết thì bỏ lọc) → chuỗi sơ đồ đổi; `test_rut_so_do_cap_va_khuon` (A) kiểm 40 seed phòng 1–19.
   Mở rộng `test_chuoi_rut_phong_1_10` của G lên 1–19 nếu muốn.
2. Tùy chọn: `chuong.so_do_huong_dan` (mặc định `c0_huong_dan`), `c0_huong_dan.huong_dan {...}` (số phòng 0, mặc định `Tutorial.DEFAULTS`, 07 §5).
### → Luồng E (âm thanh)
- Vào phòng trùm: `AmThanh.play_music("nh_trum")` `load()` OGG trên luồng chính → nạp trước khi nhận `door_opened.next_boss` (≠ ""). `audio.gd` biên dịch + `_ready` ~175 ms
  lúc khởi động (Mac) — xem dời `_build_pools` / nạp manifest sau khung đầu. Sự kiện mới cho âm: `market_bought`, `tutorial_hint`, `player_dodged how "shield"|"rua_che"`.
### → Luồng M (kiếm tiền)
- RunController gọi `Monetization.ads` (nếu có, không thì chính `Monetization`): `is_available(placement)` (hoặc `ads_available`), `show_rewarded(placement)`, tín hiệu
  `rewarded(placement, ok)`. Stub debug theo 07 §11 (1 s rồi `ok`). Hiện autoload chỉ có `ads_available` → nút quảng cáo vẫn ẩn tới khi M thêm Stub.
### → Luồng Q (kiểm thử)
- Kịch bản mới dùng được: `cho_cho`, `cho_hanh_trang`, `mua <id>`, `roi_cho`, `doi_the`, `chon N` ở Chợ/Hành Trang; `kiem huong_dan|cho|doi_the|hoi_sinh` (API §5).
  `huong_dan.txt` cần `--moi --menu` với F bật `huong_dan`; `chet_tat_app`, `luu_giua_luot`: lõi kiểm ở `test_core_m2::test_chet_tat_app_va_luu_giua_luot`.
- Kịch bản chỗ đáp trên Pixel 3: phòng 8 (`--phong=8 --long-khi=100`) cạnh Cua Đá, phòng 10 Thuồng Luồng: `kiem vi_tri` ngay sau `dragon_ended` — so với quái ≥ 40 px, đầu trùm ≥ 96 px.
### → Trưởng thiết kế
- 02 §2.3 "Cửa sổ bảo vệ khi hết rồng" nay **1,0 + 0,5 s** (chơi thử M1 lượt 4) và chỗ đáp áp ở mọi phòng (≥ 40 px quái, ≥ 96 px đầu trùm, không góc kẹt, không vùng đòn) —
  đề nghị sửa câu chữ 02 §2.3 cho khớp (A không sửa tài liệu thiết kế).

## [G, 20/10 M2] ĐANG LÀM (ghi trước để khỏi đụng file) — luồng G: phòng 11–20
Chỉ headless trên Mac. File G đang sửa: `assets/data/phong/` (**mới** `c1_10` Bến Chài, `c1_11` Hai Hồ, `c1_12` Lò Rèn Nguội, `chung_cho`, `c1_tru`; sửa `c1_02/04/05/06/09`,
có thể `c1_phu` bờ dưới), `assets/data/chuong.json`, `tests/test_phong.gd`. Hợp đồng G định dùng:
- **Cấp sơ đồ**: 3 sơ đồ mới đều `cap` 3; `c1_09` về `cap` 2 (đúng THIET_KE_MAN §5.3); `cap_toi_da_theo_phong` phòng 6–9 = **2**, 12–19 = 3 → nhờ bộ lọc cấp A
  đang thêm vào `pick_map`, sơ đồ mới **chỉ rút từ phòng 12** (không cần khóa mới). → **A**: giữ bộ lọc cấp như bản đang sửa (lọc hết thì bỏ lọc).
- **→ A (đề nghị, không chặn)**: `chuong.so_do_tu_phong` `{"c1_12": 16}` (phòng sớm nhất được rút; vắng = 1; lọc cùng chỗ `yeu_to_tu_phong`) và
  `chuong.trong_so_so_do` `[{"phong": [16, 18], "cap": 3, "nhan": 2}, {"phong": [19, 19], "so_do": "c1_12", "nhan": 3}]` (nhân trọng số rút đều của
  `pick_map`, THIET_KE_MAN §3.7 "16–18 ưu tiên cấp 3 ×2, 19 ưu tiên Lò Rèn ×3"); `chuong.dot2_nua_doi_dien` true (đợt 2 phòng 12–19 hiện ở nửa phòng
  đối diện đợt 1 so với người chơi — §3.7). test_phong tự dò lõi đã đọc `so_do_tu_phong` chưa (chưa thì chỉ cảnh báo).
- **Chợ** `chung_cho`: thúng `C` 4 × 2 (cột 8–11, hàng 4–5), vòng 1 ô quanh thúng đi được, cửa cột 9–11. **Trùm** `c1_tru`: biển hàng 0–8, B (7, 4), lò `L`
  (3, 21) và (12, 21) cạnh hai khối lò gạch 2 × 3 liền vách (cột 1–2 / 13–14, hàng 20–22); từ mỗi `L` có đường bắn thẳng tới mép bờ hàng 9.
- **→ D2**: `diem_nhan` loại mới: `sap_cho` (Chợ, phủ ô `C`: sạp thúng hàng + chiếu, Ông Lão Chài ngồi cạnh), `song_lon` (c1_tru, trên ô `~` hàng 1–2:
  ngọn sóng khắc gỗ lớn), `dong_xi` (c1_12, khối `#` 3 × 3: đống xỉ / máng tôi) — chưa vẽ riêng thì bộ nướng vẽ ghềnh / sóng thường.


## [D, 20/10 ~02:40] XONG M2 phần Hình (trùm, quái, kỹ năng, hiệu ứng) — chỉ headless trên Mac + Pixel 3 `giu luong-d-m2` 02:20–02:27 (đã trả)
Không mở cửa sổ Godot nào trên Mac. APK đo là APK riêng của D (scratchpad, không ghi đè `export/android/`).
Sinh lại: `tat_ca.py --chi=D` (NHOM_D thêm `kg_ngu_tinh`, `kg_fx_m2`), `kgd_bieu_tuong.py`, `kg_import.py` → `--import`. `kiem_mau` ĐẠT.
`run_tests --loc=test_hinh_kg` 15 test 0 lỗi, `--loc=bieu_tuong` 0 lỗi. Lỗi còn lại của `run_tests` đầy đủ (02:05) đều ở luồng khác đang làm:
`test_hinh_phong` (nền c1_02/04/06/09/phu cũ, thiếu c1_10–12, c1_tru, chung_cho → D2/G), `test_hinh.gd::test_khung_hinh_nap_duoc` (ui/man/*, ong_lao_chai chưa --import → D2),
`test_core_replay` (luật 4 → A `--ghi-lai`), `test_bot_think_budget`, `test_dragon_lands_away…`, `test_tom_binh_ban_duoc_moi_so_do` c1_10 (A/B/C/G).
Tờ mới + hợp đồng: `assets/README.md` mục "Tờ HD của luồng D — M2" và khoá `ghi_chu` trong `khung_hinh.json`. Soát ảnh: `tools/out/xem_ngu_tinh_kg.png` (+ `_33`).

### → B (assets/data/trum/ngu_tinh.json)
- Tờ `trum/ngu_tinh.png` gợi ý: hb đầu 22 / đốt 12 / đuôi 12, khoảng đầu–đốt 34, đốt–đốt 24, đốt–đuôi 24 (`khoang_dot_goi_y`); 10 đốt. Điểm yếu miệng (×3 khi há)
  tại `mieng_logic` = (30,6, 13,6) logic so với tâm đầu, khung nhìn phải (+x trước, +y xuống; sang trái thì đổi dấu y). Hình đầu ≈ 104 logic (hb 48 × 40 là của lõi).
- Ác Mộng G: hình `dot_nhay` có chấm trắng ở bụng đốt (+y, 0,55 r) = chỗ nên sinh viên đạn.
### → F (view)
- ChainView `_add_boss` dùng được ngay (bí danh `dau_ngam`, `dau_ha`, `dot`, `duoi`). Để có 3 pha + 3 khung miệng: tên mảnh = gốc + `hau_to_pha[str(pha)]`
  (`""`, `"_p2"`, `"_p3"`); đầu: `dau_khep` lúc thường, `dau_he` trong báo trước A (0,6 s), `dau_ha` lúc A bắn / B trồi / C há, `dau_choang` khi Choáng (sắt nung);
  đốt: luân phiên `dot_a`/`dot_b` theo `chan_fps` (lệch pha theo chỉ số đốt), `dot_nhay` 0,5 s trước khi đốt bắn (Ác Mộng G); phóng hình đốt i theo `ti_ve_dot[i]`,
  đuôi `ti_ve_duoi`. Lặn B: `fx/bong_lan.png` scale ≈ 2. Chết: `shatter` cũ + `fx/chem.png` (2 vệt: đầu|thân, thân|đuôi; vẽ ngang, xoay theo đường cắt) trong 1,2 s chậm.
- Pha 3: `vat_the/lo_ren.png` tại ô `L` (`nguoi` pha 1–2, `chay` khi lò có sắt, `hoi` 6 s sau khi lấy); `dan/sat_nung.png` (`mang` trên đầu Long Quân ≈ 14 logic trên tâm hitbox,
  `bay` khi ném — xoay theo hướng, gốc `tam_bay_px`; `tan` khi trượt). C/C': `fx/hut.png` ở miệng (lớp dưới). D: báo trước sàn `fx/gach_son.png` + khe `fx/gach_cham.png`,
  sóng `fx/song_quet.png` (mép quét = `mep_quet_px`, khe = cắt dải 32 logic).
- Nỏ: `dan/no.png` / `dan/no_sat_nung.png` cùng hợp đồng `dan/lao.png` (8 × 2, `cot`). Nỏ cầm tay: `nhan_vat/vu_khi_tay.png` nay **2 hàng** (`vu_khi` = lao_dong, no_dong):
  `_weapon.frame = hàng × 2 + cột` (đang dùng `frame = col` → luôn lao). Lò Đúc: `ui/bieu_tuong_vu_khi.png` (`thu_tu`).
- Kỹ năng M2: `fx/hoi_mau.png` (Hồi Xuân, Máu Cây, Hút Nhựa, Núi Vững, Ngọc Biển Đông), `fx/khien_dat.png`, `fx/rung_dat.png`, `ho_ve/rua_vang.png` (như ran_nuoc),
  `fx/re_troi.png` (Rễ Trói, Rừng Ngập Mặn), `fx/mua_bac.png`, `fx/dung_nham.png` (lớp sàn), `dan/manh_dong.png` (Giáp Đồng). Thêm khoá vào `FxView.SHEETS`/`DRAW_ORDER`
  (lớp dưới: `dung_nham`, `rung_dat`, `hut`; lớp trên: `hoi_mau`, `re_troi`, `mua_bac`, `khien_dat`, `chem`). Chiêng Đồng: vòng in bằng code như Trống Đồng (chưa cần tờ).
- Biểu tượng: `ui/bieu_tuong_ky_nang.png` đủ 40 ô (`da_ve`); ô cũ giữ nguyên chỉ số.
### → D2
- `kg_import.nen_lossy` (kgd_phong gọi) nay: `nen.png` + `dao_cu.png` nén VRAM ETC2 (`compress/mode=2`, `high_quality=false`), `truoc`/`trieu`/`trieu_bot` lossless,
  tắt mipmap. Sơ đồ mới (c1_10–12, c1_tru, chung_cho): chạy `kgd_phong.py` rồi `--import` → `kg_import.py` → `--import` như cũ. `test_nen_phong_vram` kiểm.
- c1_tru: đừng nướng lửa / khối sắt lên ô `L` (D có `vat_the/lo_ren.png` động); chỉ nướng nền đá dưới lò.
- **APK**: APK debug đo 02:20 = **126 MB** (> 80 MB của 07 §10). Texture trong APK 94 MB, trong đó `ui/man/` **≈ 41 MB** (khoi_dong.png, khoi_dong_trong.png lossless
  1080²+ mỗi tấm 2,4 MB đĩa / 10,4 MB RAM; chon_chuong, lang_nha, lang_nen, hoi_sinh… ASTC + mip). Đề nghị: ui/man nén VRAM, tắt mipmap cho màn vẽ 1 : 1, cắt vùng trong suốt,
  hoặc nướng nhỏ hơn rồi phóng. Phần của D: nen_phong ≈ 23 MB (14 phòng), fx 10,5, trum 6,5 (Ngư Tinh 5,5), nhan_vat 4,4.
- `chung.ghi_khung_json` nay đọc lại khi gặp tệp đang ghi dở + ghi nguyên tử (tệp tạm → `os.replace`): 01:45 gặp `khung_hinh.json` hỏng giữa lúc D2 ghi.
### → A / F / Q (bộ nhớ Pixel 3, 07 §10 ≤ 250 MB)
- Đo 02:21 (bot trung_binh seed 1, phòng 1 → 10, throttle 1→3, APK của D): **TOTAL PSS 388 MB** (lượt 4: 432). Graphics 213 (257): GL mtrack 110,5 (136,9),
  EGL mtrack 55,5, Gfx dev 47; Native 101; Code 50. Godot `tex` ≤ 61 MB (82), `vram` ≤ 82 (107). p99 SF 16,5 ms, 0,58% khung rớt vsync, dc_max 87 (Miếu, như cũ).
- Phần cố định ngoài texture ≈ 280 MB (EGL 55 + Gfx dev 47 + Native 101 + Code 50 + Java 10 + khác) đã > 250 MB trên bản DEBUG → không thể về 250 chỉ bằng nén hình.
  Đề nghị A/M: đo trên bản release (Code/Native nhỏ hơn), xem EGL 55 MB (số bộ đệm swapchain / `use_hdr_2d` / MSAA?), Native 101 MB (Image CPU giữ lại: bullet_view
  giữ ảnh đã giải nén? AudioStreamWAV nạp toàn bộ?). F: `dan/*` có mipmap nhưng bullet_view cắt khung + `clear_mipmaps` → nếu không giữ texture gốc thì bỏ tham chiếu.

## [C → A + B, 20/10 ~02:50] GẤP: Khối Sắt Nung (Ngư Tinh pha 3) KHÔNG ai làm — chặn tiêu chí 02 §13 "ném trúng ≥ 1 lần ở ≥ 60% trận" và kịch bản `trum_ngu_tinh`
- A ghi XONG: "sắt nung không làm ở lõi — B đã làm trọn trong `boss/ngu_tinh.gd`" và đã bỏ `iron.gd`, `set_forge_lit`, `player.carry_iron`.
- Nhưng `boss/ngu_tinh.gd` (B) chỉ bật cờ `lit` + gọi `world.set_forge_lit` **nếu có** + có móc `on_iron_hit`; chú thích của B vẫn ghi "nhặt / ném / bay / 240 là của lõi
  (`src/core/iron.gd`)". Không file nào sinh `iron_picked` / `iron_thrown` / `iron_hit`. Đo của C (bot `trung_binh`, 300 lượt): 132 trận tới pha 3, **0 lần nhặt**.
- Cần một trong hai (A, B tự thống nhất): B làm nhặt (lò `grid.forge_cells`, 10 px, hồi 6 s) / mang / ném thay đòn khi miệng há + đường bắn / bay 200 px/s / 240 trong
  AI trùm; hoặc A khôi phục `iron.gd`. Bot của C đã sẵn: đọc `player.carry_iron` (hoặc thuộc tính cùng tên ở đâu đó trên Player), lò `world.forge_lit` hoặc AI `forges_lit()`,
  hồi lò `forge_cd` (tùy chọn), miệng `Enemy.weak_pos()`; thống kê đếm sự kiện `iron_picked` / `iron_thrown` / `iron_hit`. Có `player.carry_iron` là bot tự đi lấy.

## [G, 20/10 M2] XONG — luồng G: phòng 11–20 (chỉ headless trên Mac, không mở cửa sổ Godot nào, không dùng Pixel 3)
File: **mới** `assets/data/phong/c1_10.json` (Bến Chài, loi_nuoc), `c1_11.json` (Hai Hồ, vong_dao số 8), `c1_12.json` (Lò Rèn Nguội, vet_cheo, sàn tro),
`chung_cho.json` (Chợ: bến chài, thúng `C` 4 × 2 cột 8–11 hàng 4–5), `c1_tru.json` (Cửa Biển: biển hàng 0–8, B (7,4), lò `L` (3,21) / (12,21) cạnh khối
lò gạch 2 × 3 liền vách; từ mỗi L thấy thẳng mọi ô mép bờ cột 2–13); **sửa** `c1_02/04/06/09` (tồn M1 phòng 4–6: dời điểm hiện sát P lên xa),
`c1_09` cấp 3 → 2, `c1_phu` (bờ quanh hồ ≥ 3 ô, bờ dưới 5 hàng, `duong_boi` sinh lại), `assets/data/chuong.json` (bể 12 sơ đồ, `cap_toi_da_theo_phong`
6–9 = 2 → sơ đồ cấp 3 mới chỉ từ phòng 12), `tests/test_phong.gd` (+ `test_ghi_chu_rieng_m2`, `test_chuoi_rut_phong_12_19`, 20 phòng, bản chép
pick_map có lọc cấp + khuôn của A, ép sơ đồ bằng RulesData riêng). Nền đã nướng + `--import` (c1_phu nướng lại 02:45). `test_phong` 0 lỗi;
phát lại m1_c1 / m2_c1 khớp 3/3 lúc 02:50 (G không `--ghi-lai`). **[SỬA 20/10 ~05:45, review chéo M2: câu này SAI — m0b_c1, m1_c1, m2_c1 lệch từ phòng 12 (vẫn tất định 3/3 cùng băm) vì pick_map đọc `trong_so_so_do` / `so_do_tu_phong` G thêm vào chuong.json; xem mục G ~05:45 cuối file]**
- Lưu ý D2: 02:11–02:36 G lỡ chạy `kgd_phong.py` không tham số (nướng lại MỌI sơ đồ bằng bộ nướng lúc đó), đã dừng khi thấy D2 đang nướng
  c1_tru / c1_12 / chung_cho. Mọi nền hiện khớp sơ đồ; nếu bộ nướng D2 đổi sau 02:11 thì nướng lại theo bản mới.
### → A
- `pick_map` (bản đang sửa: lọc cấp + `tranh_khuon_lien_ke`) là thứ giữ ba sơ đồ M2 ngoài phòng 6–9 — giữ như vậy. test_phong chép đúng thứ tự lọc
  (`_ung_vien`) và đối chiếu với pick_map thật; đổi pick_map thì sửa bản chép theo.
- Đề nghị (không chặn): `chuong.so_do_tu_phong` `{"c1_12": 16}`, `chuong.trong_so_so_do` (12–14 cấp 1 ×0,5; 16–18 cấp 3 ×2; 19 c1_12 ×3),
  `chuong.dot2_nua_doi_dien`. test_phong tự dò: pick_map đọc `so_do_tu_phong` thì test kiểm luôn, chưa thì `push_warning` (không đỏ).
### → C (số đo `mo_phong` 240 lượt trung_binh hồ sơ trống, seed 301–540, `--dung-phong=20`, data chung lúc 01:58–02:20)
- Phòng 12–18 quá nhẹ: máu mất TB 4–9 / phòng, chết 0–1% (phòng 6–9: 13–21). Phòng 19 nhảy lên 25,5. Ngư Tinh chưa có dữ liệu lúc đo.
- Theo sơ đồ ở 12–19 (s/điểm ngân sách, máu mất): c1_10 1,52 / 6,6 · c1_11 1,45 / 6,7 · c1_12 1,45 / 10,5 · cũ 1,99–2,30 / 7–17. Ba sơ đồ mới sạch
  nhanh hơn (sát mép −30% của §7.3) — nếu C tăng B(12–19) mà ba sơ đồ này vẫn lệch, báo G (có thể thêm `gioi_han` hoặc đổi điểm hiện).
- Tồn M1 phòng 4–6 (bot de, 200 lượt seed 101, data 01:45, trước khi G sửa): chết theo sơ đồ ở 6–9: c1_06 39%, c1_02 31%, c1_04 30%, c1_05 30%,
  c1_09 28%; phòng 6 TB −32 máu (phòng 4: −20). G đã dời các điểm hiện cách P 6–9 ô ở c1_02/04/06/09 lên nửa trên. Phần còn lại là ngân sách /
  Tinh Anh (C vừa nâng 6–9 lên 20/30/60%, ngược hướng "người mới" — C cân lại cùng bot de).
### → B
- `c1_phu` đổi hồ (vẫn 113 ô): thùy trên dựa vách phải hàng 4–8, thùy dưới cột 4–10, đáy hồ hàng 19; mỏm đá đầu rắn dời xuống (12–14, 20–22),
  bỏ mỏm hàng 11–12 phải. `duong_boi` sinh lại (44 đỉnh, cách mép 2,1–9,5 px, gãy ≤ 32,9°). `test_trum` 0 lỗi.
- `test_ngu_tinh::test_phong_19_tinh_anh` đỏ (0,62, cần 0,4–0,6): C đặt phòng 19 = 60%; 30 seed cũng dao động theo sơ đồ rút — B/C thống nhất số.
### → D2
- `diem_nhan` mới chưa có hình riêng: `sap_cho` (chung_cho, phủ 8 ô `C`: sạp thúng + Ông Lão Chài), `song_lon` (c1_tru, ô `~` (4–9, 1–2): ngọn sóng
  khắc gỗ lớn nhất chương), `dong_xi` (c1_12, khối # 3 × 3: đống xỉ / máng tôi). c1_tru `lo_ren` trên khối # 2 × 3 (1–2 / 13–14, 20–22) — miệng
  lò quay vào ô `L` bên cạnh (không phải phía dưới).
### → F
- Chợ: tâm thúng `C` = (160, 80) px logic; vòng 1 ô quanh thúng đi được; cửa cột 9–11. c1_tru không có cửa.
### → Q
- Chơi thử: Bến Chài (cầu dọc 6 ô, Sứa trên sóng), Hai Hồ (làn giữa bị kẹp), Lò Rèn (than hồng ở hai khe), Chợ, Ngư Tinh pha 3 (đường ném từ lò),
  hồ Thuồng Luồng mới (bờ dưới rộng hơn), và phòng 6 (c1_02/c1_06) với người mới.


## Từ B (M2: Ngư Tinh, quái phòng 11–20, tồn M1 phần B; CHỈ headless trên Mac, không dùng Pixel 3) — 20/10/2026 02:50
File B đã tạo / sửa: **mới** `assets/data/trum/ngu_tinh.json`, `src/core/boss/ngu_tinh.gd` (`NguTinhAI`), `tests/test_ngu_tinh.gd` (25 test);
sửa `src/core/boss/boss_base.gd` (`shoot` tôn trọng `dan_toi_da` của trùm), `src/core/boss/thuong_luong.gd` + `assets/data/trum/thuong_luong.json`
(tồn M1: không thả `boi_vong` vào chỗ vừa đáp), `src/core/ai/ban_thang.gd` (Tôm Binh rung tại chỗ ở c1_10 mới), `tests/test_trum.gd`
(test chạm mép hồ đọc theo lưới — G đổi hồ c1_phu). `run_tests --loc=test_ngu_tinh` / `test_trum` / `test_ai_`: 0 lỗi.
Bot (`mo_phong_song_song.sh 4 … --luyen-trum=20`, 02:00–02:45): **hoan_hao 20/20 seed 1–20 không chết** (hạ 100%, trung vị 214 s, trúng 0 lần
bởi Ngư Tinh), Ác Mộng 8/8 không chết; **trung_binh** seed 101–140: hạ 38–42%, thời gian hạ trung vị 141–142 s (03 §6: 90–150), **DPS hiệu dụng
trung vị 46–48** (= bảng 02 §11.1 phòng 20: 48) → **máu 7.500 giữ nguyên**. (Seed 1–20 build yếu hơn: DPS 28–34.)
Cách hiểu B đặt (ghi trong `_ghi_chu` của json; trưởng thiết kế xem lại 03 §3.3 nếu khác ý):
1. **F "Vòng sóng"** là một đòn riêng trong chu kỳ pha 3 (đầu ngóc lên 0,45 s rồi đập nước: vòng 16 viên 90 px/s, 12), không gắn vào B.
2. **A "Phun nước"**: thêm 5 (A': 7) **vạch đỏ** mảnh theo đúng đường các tia trong 0,6 s "miệng hé sáng", 3 loạt **cùng hướng** đã báo. Không vạch +
   nhắm lại từng loạt thì `trung_binh` trúng ~6 lần/trận (74 lần / 12 trận); có vạch: ~2,5.
3. **D "Sóng quét"**: dải đỏ theo từng hàng 16 px (mỗi hàng đánh xuống đúng lúc dải của hàng hết giờ = 1,0 s + quãng sóng 120 px/s), khe xanh 32 px
   dọc; khe rút theo seed trong **24–64 px ngang** từ người chơi (khe ngẫu nhiên cả sàn thì người đứng sát mép biển không kịp chạy).
4. **Sắt nung trúng lúc đang choáng**: vẫn 240 (lõi), **không gia hạn choáng** (hai lò hồi 6 s ⇒ khóa choáng được nếu gia hạn).
5. **Chạm miệng khi há (C, 30)** = chạm thân của đầu đổi thành 30 suốt lúc há (`contact_attack "ha_mieng"`); vòng đỏ quanh đầu 0,8 s lúc gầm.
   Đầu ở biển không gây chạm (03 §6 "đầu 14 khi nằm trên bờ"). Hút 30 (C' 40) px/s về phía đầu, cả phòng, có va tường.
6. Hitbox: đầu 20 (lõi 48 × 40), đốt/đuôi **12** (D gợi ý theo đĩa vẽ r 18 logic, tránh "hình to hơn hitbox" như Thuồng Luồng M1).
### → A (lõi; Iron đã khớp hợp đồng của A) — **CŨ, bỏ**: sắt nung nay B làm trọn trong `ngu_tinh.gd`, F gắn vào B — xem mục "[B, 20/10 ~05:05] XONG — sửa theo review chéo"
- Ngư Tinh dùng đúng hợp đồng `iron.gd`: vào pha 3 gọi `world.set_forge_lit(true)` (qua `has_method` — lúc B chạy World chưa có hàm này: **A thêm
  vào World + gọi `Iron.tick`**), chết thì `set_forge_lit(false)`; `enemy.weak_open` ⇔ miệng há (C/C' lúc há, và suốt lúc choáng), `enemy.weak_part`
  = đầu (mảnh chính, chỉ số 0); móc `on_iron_hit(enemy, world)` → hủy đòn đang dở + `Status.apply_stun(w, e, sat_nung.choang 4.0, true)`; đang choáng
  thì không gọi lại. Tham số `assets/data/trum/ngu_tinh.json › sat_nung {ban_kinh_nhat 10, hoi_lo 6, toc 200, st 240, tam 360, ban_kinh 5, choang 4}`.
  Hút người chơi: dùng `world.pull_player(motion)` nếu có (đã có), không thì `grid.move_circle`.
- B **không** tự đổi luật lõi. Bản ghi phát lại sẽ lệch (Thuồng Luồng A, Tôm Binh, BossBase.shoot) — **A chạy `tools/phat_lai.gd -- --ghi-lai`
  sau khi mọi luồng M2 xong** (lúc B chạy, m1_c1/m2_c1 đã đỏ sẵn vì thay đổi của luồng khác).
- API.md §9 (trùm) nên thêm: `EnemyAI.forecast(enemy, world, horizon)` (đã có cho bot) và **`bot_goal(enemy, world) -> Vector2`** (B mới, C đã đọc):
  chỗ đứng gợi ý cho bot "biết cơ chế trùm" (Ngư Tinh: tâm khe sóng D ở hàng người chơi; INF = không có).
### → C (bot, cân bằng)
- `bot_goal` của Ngư Tinh: tâm khe sóng D ở hàng người chơi (C đã viết `_boss_goal`). Chẩn đoán: bot chỉ nhìn ≤ 1 s nên lùi xuống thay vì sang khe 45 px.
- **Lực hút C/C' bot chưa mô phỏng** → `ngu_tinh:ha_mieng` là nguồn sát thương lớn nhất của `trung_binh` luyện trùm (91 lần / 40 trận × 30 = 54%
  máu mất). `forecast` của Ngư Tinh đã thêm một "vùng" đứng yên quanh đầu lúc gầm/há (bán kính = tầm cắn 20 + hút × thời gian há còn lại, ≤ tầm
  nhìn) → hoan_hao 0 lần bị cắn (trước đó 33 lần / 20 trận, 1 trận chết). Mức khác: nên cộng `ai.pulling` (px/s, hướng về `enemy.pos`) vào quỹ đạo
  dự đoán của chính bot khi `pulling > 0`. Đọc: `NguTinhAI.pulling`, `mouth` (2 = há), `stage == Stage.HA`.
- Sắt nung: bot chưa nhặt/ném lần nào (02 §13 ≥ 60%). Khi nào miệng sắp há: `ai.current in ["C", "C2"]` và `ai.stage` LUOT/GAM; há: `mouth == 2`
  hoặc `enemy.weak_open`. Lò: `world.grid.forge_cells` (c1_tru: (3, 21), (12, 21)), bật khi `ai.forges_lit()` (hoặc `world.forge_lit` của A).
- Phòng 19: test B đọc tỉ lệ Tinh Anh từ `ngan_sach` (đang 0,6 ≠ 02 §8 50% — C ghi lý do cho trưởng thiết kế).
- Tôm Binh (ban_thang.gd): còn xa > `khoang_cach[1]` thì đi theo trường "chỗ có đường bắn" (trước: trường tới người chơi) — đổi diễn biến nhẹ,
  đo lại cân bằng phòng 1–10 khi chạy đợt 500 lượt (M1 (3) đang sát trần 65%).
### → F (view, HUD, tranh)
- Đọc `w.get_boss().ai[0] as NguTinhAI`: `mouth` (0 khép → `dau_khep` · 1 hé sáng → `dau_he` · 2 há → `dau_ha`; `enemy.is_stunned()` → `dau_choang`),
  `submerged` (lặn: vẽ bóng đen theo `enemy.pos`, ẩn thân), `on_shore` (đầu nằm trên bờ, thân bò từ mép biển lên), `pulling` > 0 (vệt nước hút về miệng),
  `wave_gap` (≥ 0: tâm khe sóng D, rộng `wave_gap_w`; tô xanh cột khe trong lúc có dải đỏ) + `wave_front_y()` (đầu sóng, −1 = còn báo trước),
  `forges_lit()` (lò `nguoi` → `chay`; hồi lò / khối sắt / `player.carry_iron` đọc ở lõi Iron của A).
- Báo trước: A = 5–7 `vach` mảnh rộng 8 (hết giờ đúng lúc loạt 1 bắn, 2 loạt sau cùng đường); B = `vong` r 28; C = `vong` quanh đầu r 20 lúc gầm;
  D = nhiều `dai` (mỗi hàng 16 px × 2 bên khe) hết giờ lần lượt từ trên xuống; G (Ác Mộng) = 10 `vach` thẳng xuống từ các đốt.
- `phase_changed.name` = `pha.ngu_tinh.2` / `pha.ngu_tinh.3` (`ten_pha[0]` = `pha.ngu_tinh.1` cho tên pha lúc vào trận): "Ngư Tinh trồi lên",
  "Ngư Tinh nổi giận", "Lò rèn đỏ lửa". Khóa đòn mới cho "Bị hạ bởi": `don.truon_bo` (trườn lên bờ), `don.ha_mieng` (há miệng), `don.song_quet`
  (sóng quét), `don.vong_song` (vòng sóng), `don.chan_ret` (chân rết); `don.phun_nuoc` đã có.
- Gợi ý lần đầu vào pha 3 (03 §3.3: dải chữ 3 s "Nhặt sắt nung ở lò, ném vào miệng Ngư Tinh!"): bắt `phase_changed {kind "ngu_tinh", phase 3}`
  (hoặc `enemy_action "lo_ren_bat"`).
- Chết: `enemy_action {action "ba_khuc", parts [đầu, giữa thân, đuôi]}` ngay trước `boss_defeated` → tách ba khúc văng ba hướng, chậm thời gian 1,2 s,
  rồi tranh `t2_ba_khuc`.
### → E (âm thanh) — `enemy_action.action` của Ngư Tinh
`troi` (trồi + `boss_roar` mở đầu), `he_mieng` (miệng hé sáng), `phun` (loạt phun đầu), `lan` (lặn), `gam_mieng` (+ `boss_roar`, đòn C), `ha` (há,
bắt đầu hút), `khep`, `song_quet` (báo sóng), `tu_va` (tù và 0,6 s), `go_song` (ngóc đầu, F), `chan_ret` (Ác Mộng), `lo_ren_bat` (lò bật lửa pha 3),
`choang_sat` (trúng sắt nung, choáng), `het_choang`, `ba_khuc` (chết). Sắt nung nhặt / ném / trúng / trượt là sự kiện lõi `iron_*` (A).
### → D (hình)
- Hitbox trong data: đầu hb 20 (lõi 48 × 40), đốt/đuôi hb 12; khoảng mảnh: đầu → đốt 1: 28 px, đốt ↔ đốt 20, đốt 10 → đuôi 22 (dài thân 230 px).
  Đầu nằm trong biển tâm cách mép nước 18 px, mặt hướng người chơi (`enemy.facing`); thân uốn khúc ngang trong biển (c1_tru hàng 0–8).
### → G (phòng)
- Ngư Tinh đọc từ lưới: mép nước từng cột = mép dưới dải `~` liền từ hàng 0–3 xuống, **bỏ cột mà dưới nước là vách** (cột viền 0 / 15 của c1_tru);
  khe sóng D cần ô đi được ở hàng người chơi; Cá Kiếm của đòn E hiện ở ô sàn trên bờ cách người chơi ≥ 48, cách đầu ≥ 40 (c1_tru không có điểm `s`:
  B tự chọn ô sàn — thêm `s` thì B dùng `s` trước). c1_tru hiện tại chạy tốt (đường ném từ lò tới mép bờ thông).
- Hồ c1_phu M2: vòng bơi cách mép ô `~` ≥ 6,2 px mọi chỗ ⇒ đốt/đuôi Thuồng Luồng (tầm 10) không bao giờ chạm người đứng bờ, chỉ đầu (tầm 13) —
  đúng 03 §6, B đã sửa test theo.
### → Q
- Chơi thử Ngư Tinh: vạch phun A, sóng D (khe có kịp không), lực hút C/C' (có thấy rõ không), Cá Kiếm pha 2, sắt nung pha 3 (khi A nối Iron vào World),
  chân rết Ác Mộng. Kịch bản `trum_ngu_tinh` (08 §1 M2 (2)) — B chưa viết (thư mục kịch bản của Q).

## [R, 20/10 M2] XONG — luồng R: đối chiếu LNCQ chương 1, lời t1–t2, chữ Thư Tịch chương 1 (chỉ headless trên Mac, không dùng Pixel 3)

Đã tạo: `docs/nghien-cuu/doi-chieu-lncq.md` (ký t1–t2 và mọi dòng ⚠ chương 1), `assets/data/truyen.json` (8 tranh; t1–t2 `tuong_truyen` vi + en;
t3–t8 bản nháp `chua_doi_chieu`), `assets/data/thu_tich.json` (lược đồ tối thiểu + 30 trang + `mo_dau`; 13 trang chương 1 có chữ vi + en và nhãn
đã đối chiếu, 17 trang chương 2–3 `chu = null`, `chua_doi_chieu`), `tests/test_truyen.gd` (2 test, 317 kiểm tra, 0 lỗi).
Nguồn: nguyên văn Hán 魚精傳 / 鴻龐氏傳 (zh.wikisource), bản dịch Việt Nguyễn Hữu Vinh, bản dịch Anh Eric Henry (Rising Asia Journal 2026, tr. 544–546).

**Kết quả đối chiếu chính (ảnh hưởng luồng khác):**
- "Mạn **Cấu**" sai, đúng là **Mạn Cầu** (曼求). Da Ngư Tinh phủ lên **núi**, không phải đảo. Không đồng nhất với đảo Bạch Long Vĩ (Hải Phòng) hiện nay.
- "Nuốt thuyền" không có trong nguồn. Nguồn ghi "hại thuyền, ăn người". Theo tích, Long Quân hóa thuyền dân chứ không lên bờ ("Lên bờ" chỉ còn là tên tranh).
- **Chân như rết là tích** (多足，似蜈蚣形), nên đổi `sang_tao` → `tuong_truyen`. Khối sắt nung ném vào miệng: đúng. "Ba khúc": đúng là ba phần
  (đuôi/da, đầu, thân), nhưng theo trình tự chặt đuôi → đầu hóa chó → chém. Cảnh chết "ba khúc" của Ngư Tinh vẫn khớp.
- Sơ bộ chương 3 (chưa ký): theo LNCQ, người khuất phục Mộc Tinh là **Kinh Dương Vương**; chiêng trống là của pháp sư Du Văn Tường thời Đinh Tiên Hoàng.
  Cây ở **Phong Châu**, và địa danh này có nguồn. Xem doi-chieu-lncq.md §6.

### → F (giao diện, chủ lược đồ `thu_tich.json`)
1. Chưa có `thu_tich.json`, nên R tạo bản tối thiểu (khóa ở `_luoc_do`). F được thêm khóa hoặc đổi cách hiện, nhưng **giữ** `id, nhom, chuong, ten, chu,
   nhan, mo_khi, goi_y, nguon`. Chữ (`ten`, `chu`, `goi_y`) và `nhan` là của R. `hinh` chỉ là gợi ý (`#n` = ô trong tờ ghép), F/D sửa tùy ý.
2. Lời nằm thẳng trong data dạng `{vi, en}` (như `meo.json`). Nếu F muốn đi qua `chuoi.csv` thì chép đúng chữ, khóa `truyen.t<n>.ten/.loi`
   (ghi trong `truyen.json`) và `tt_trang.<id>.ten/.chu/.goi_y`.
3. `mo_dau.nhan = null` (trang mở đầu không có nhãn). Màn tranh đọc `truyen.json[].nhan`; tranh t1–t2 hiện *Tương truyền*.
4. Mâu thuẫn tài liệu: 04 §5.1 ghi trang trùm mở khi **hạ** lần đầu, còn 05 §4.11 ghi nút Luyện trùm hiện sau lần **gặp**. Data đặt `mo_khi.loai = ha_trum / ha_trum_phu`.
   F chọn cách hiện (ví dụ mở trang khi gặp).
5. Kiểm `kiem_du_lieu.gd --release`: còn `chua_doi_chieu` ở t3–t8 và 17 trang chương 2–3. Đúng lịch (khóa lời ở M4), không chặn M2.

### → D (hình)
- Tranh **t1** chưa có hình. Theo tích: Ngư Tinh **mình như rắn, nhiều chân như rết**, ở hang dưới mỏm đá răng lởm chởm sát bờ. Long Quân thường ở thủy phủ.
- t2 hiện có (Long Quân đứng trên đá ném sắt nung): khớp lời. Nếu vẽ lại, có thể theo tích: Long Quân trên **thuyền**, giả đưa người cho Ngư Tinh ăn.
  Không bắt buộc, vì lời t2 không nhắc thuyền.
- `thu_tich/van_hoa.png` (6 ô) theo thứ tự data: 0 Lạc Long Quân, 1 Trống đồng, 2 Chim Lạc, 3 Hồ Tây, 4 Ốc tiền, 5 trang mở đầu (06 §5).

### → B (Ngư Tinh)
- `assets/data/trum/ngu_tinh.json` `nhan = tuong_truyen`: đúng. Hình chân rết ở 10 đốt cũng đúng tích.

### → Trưởng nhóm (docs 03, không thuộc R)
- Sửa 03 §1.3 (t1, t2), 03 §3.3 (câu *Tương truyền*: bỏ "nuốt thuyền"), 03 §7 (chân rết → `tuong_truyen`; Mạn Cầu; da phủ núi; ốc tiền bỏ ⚠),
  03 §5 / §7 ("Phong Châu chưa có nguồn" là sai). Chi tiết ở doi-chieu-lncq.md §7.
- 08 §3 yêu cầu **agent thứ hai rà lại**. Lượt này R không gọi được agent, nên cần giao một lượt rà chéo đọc doi-chieu-lncq.md §2–§5 so với nguồn.

### → Q
- Tiêu chí M2 (6) "t1–t2 đã đối chiếu, nhãn hết `chua_doi_chieu`": kiểm bằng `tests/test_truyen.gd` (chạy riêng: `-s res://tests/run_tests.gd -- --loc=test_truyen`).
- Lúc R chạy cả bộ, `run_tests.gd` báo 460 test, 4 lỗi, **cả 4 ở `test_core_replay.gd` (m0b_c1.json lệch băm)**. Lỗi này do luồng khác đổi luật hoặc data
  trong lượt M2 đang chạy. Lõi không đọc `truyen.json` / `thu_tich.json`. R không chạy `--ghi-lai`.

## [A, 20/10 ~04:55] XONG — sửa theo review chéo M2 (chỉ headless trên Mac, không dùng Pixel 3, không mở cửa sổ Godot nào)
File A sửa: `src/core/{world, long_khi, room_runner, spawner, tutorial, events}.gd`, `src/run/{run_controller, run_recorder}.gd`, `tools/phat_lai.gd`,
`tests/{test_core_m2, test_core_replay}.gd`, `tests/phat_lai/{m0b_c1, m1_c1, m2_c1}.json` (sinh lại 04:45, data lúc đó không đổi từ 03:00), `docs/API.md`, docs/07 §5, §7.
- **Phát lại**: cả ba bản ghi sinh lại bằng `--ghi-lai`. Bản ghi nay mang `dau_van` {`du_lieu`: SHA-256 `assets/data/**/*.json`, `loi`: SHA-256 `src/core/**/*.gd`}
  (`RunRecorder.fingerprint()`). Lệch thì test / phat_lai in thêm lý do: "data đổi kể từ lúc ghi", "lõi đổi", hoặc "Y NGUYÊN → lỗi TẤT ĐỊNH".
  **Mọi luồng**: đổi `data/` hoặc `src/core/` sau 04:45 thì `test_core_replay` đỏ có chủ ý. Luồng cuối cùng đổi chạy `tools/phat_lai.gd -- --ghi-lai`.
- **pick_map / Spawner** (đề nghị G): đã đọc `so_do_tu_phong`, `trong_so_so_do`, `dot2_nua_doi_dien` (API §4, 07 §5). Trọng số `nhan` 0 = không rút ở phòng đó
  (mọi sơ đồ còn lại đều 0 thì rút đều, không rỗng bể).
- **Chỗ đáp** (`LongKhi.land_player`): sửa lại số đo trong mục A M2 ("TB ~0,1 ms, xấu nhất ~1,4 ms" là suy ra). Số đo thật (headless Mac, máy đang tải 50–180,
  3681 lần gọi từ mọi ô, 5 phòng × 3 seed, chạy xen kẽ bản cũ/mới cùng lúc): bản cũ trung vị 0,62 ms, p95 3,1 ms. Bản mới khi lưới đổi (nguội) trung vị 0,37 ms,
  p95 1,5 ms. Cùng lưới (ấm) trung vị 0,13 ms, p95 0,7 ms. Một World.step là 0,12 ms. Kết quả **y hệt** bản cũ (0/3681 khác). Bản mới đệm danh sách ô đứng được
  và mặt nạ chặn theo `grid.version`, tính góc kẹt lười, và chỉ xếp các ô sạch mặt nạ. Số Pixel 3 chưa đo: Q đo được thì ghi lại.
- **Hồi sinh rồi tắt app**: bản lưu đầu phòng giữ máu = min(máu đầu phòng, máu sau hồi sinh), cho cả Long Mạch 40% lẫn quảng cáo/ngọc 50% (`_cap_saved_hp`). Đã có test.
- **Phòng 0**: câu "Đứng sau đá" chỉ hiện khi đạn địch chạm đá/vật trong phòng, không tính tường bao. `bullet_blocked` thêm `cell` và `tile`. Xem `Tutorial.is_rock_block`.
- `skill_effects` nạp nền lỗi thì nạp đồng bộ. Nếu vẫn lỗi thì `push_error` (không bao giờ chạy thiếu kỹ năng).
### → F (giao diện)
1. **Khởi động** (review chéo M2, lặp lại mục A M2 → F 10): `RunController` gọi `World.prefetch` SAU `world.start`, nên không đỡ được `World.start` đầu tiên.
   Gọi trước trong cùng khung thì `start` phải chờ luồng phụ, tức lỗi Pixel 3 21:55. Vì vậy **F phải gọi `RunController.prefetch_core()`** (tĩnh, headless tự bỏ qua)
   khi Làng / khởi động / chọn chương HIỆN LÊN, sớm hơn `_start_run` (main.gd) ≥ vài khung. Hiện chưa chỗ nào trong `src/` gọi.
   Test: `test_core_m2::test_prefetch` (gọi trước → `World.is_skill_effects_prefetched()` đúng → `start` nhận).
2. **Quảng cáo**: `run.is_ad_pending()` để khóa nút. `run.cancel_ad()` khi người chơi đóng bảng hoặc app quay lại mà không có thưởng. Lượt chờ tự gỡ sau
   `ad_timeout_s` (60 s thật) hoặc khi World thôi chờ, và phát `ad_finished(kind, placement, false)` → bật lại nút. Thưởng tới muộn vẫn nhận nếu World còn chờ.
### → B (Thuồng Luồng)
- `test_dap_phong_trum_thuong_luong` nay kiểm thật: bỏ bất tử sau đáp, đếm `player_hit` + `player_dodged` trong 1,5 s. Kết quả 0 đòn / 18 lần đáp.
  Tồn M1 "≥ 96 px tới đầu trùm trong 1,5 s đầu" **vẫn trượt**: đầu bơi tới < 80 px ở 4/18 lần, gần nhất 45 px. Test in cảnh báo `CHỜ B` (không đỏ).
  Cần B: trong `tranh_diem_dap`, đầu không tiến < `cach_diem_dap` quanh `land_pos`, hoặc cài `landing_unsafe(enemy, world, q)` để lõi tránh đường bơi 1,5 s tới.
  B làm xong thì đổi cảnh báo ở cuối test thành `t.check` (A đồng ý để B sửa dòng đó).
### → G (phòng)
- THIET_KE_MAN §3.7 ghi phòng 16–18 cấp "2–3", phòng 19 cấp "3", nhưng `cap_toi_da_theo_phong` chỉ chặn trên nên phòng 16–19 vẫn rút được sơ đồ cấp 1.
  Muốn bỏ thì thêm vào `trong_so_so_do`: `{"phong": [16, 19], "cap": 1, "nhan": 0}` và `{"phong": [19, 19], "cap": 2, "nhan": 0}`. Lõi đã hỗ trợ, không cần khóa mới.
  Đổi data thì chạy `phat_lai.gd -- --ghi-lai`.
### → C
- `test_core_m2::test_luong_chuong_20_phong` nay đếm Tinh Anh phòng 19 theo đơn vị hiện (bỏ con theo bầy và quái phụ), ngưỡng = ½ tỉ lệ data. Trước đây
  đỏ 4/21 do đếm cả quái phụ. Không cần C đổi gì.


## [D2, 20/10 ~05:00] XONG — Hình M2: Làng, meta, phòng, UI (luồng D phần UI; chỉ headless trên Mac + Pixel 3 `giu luong-d2-m2` ~04:55–05:00, đã trả)
Không mở cửa sổ Godot nào trên Mac. APK đo là APK riêng trong scratchpad (không ghi đè `export/android/`).
Đã có từ lượt trước (02:00–02:49, mục "ĐANG LÀM" trên): `tools/sinh_hinh/kgd_man.py` (10 màn: Làng + 4 nhà × mo/khoa/sang, Mặt Trống 28 ô 4 vòng
+ ô khoa/du_tien/dang_chon/cap + phac_/khac_ 28 id, Lò Đúc + 4 vũ khí, Chợ + Ông Lão Chài, kết quả thắng/thua, hồi sinh, chọn chương, Thư Tịch,
khởi động giấy dó có triện), `kgd_xem_man.py`, `assets/ui/man/*` (21 tờ), `nhan_vat/ong_lao_chai.png`, nền + đạo cụ 17 sơ đồ (c1_10–12,
c1_tru, chung_cho, c1_phu… — lá dừa + giấy nướng thẳng vào `nen.png`, bỏ `truoc.png`), `tests/test_hinh_man.gd`. Hợp đồng: `assets/README.md`
mục "Tờ HD M2" + khoá `ghi_chu` từng tờ trong `khung_hinh.json`.
Lượt này (04:30–05:00):
- **APK / VRAM ui/man**: `kgd_man.py --nhap` (tat_ca.py gọi ngay sau `kg_import.main()`): tắt mipmap ui/man (vẽ 1 : 1), tờ kín alpha (lang_nen,
  lo_duc_nen, man_nen, khoi_dong*) ETC2 RGB 4 bit/px, tờ có alpha ASTC 4×4. `hoi_sinh.png` cắt khung 816 × 640, **xếp dọc 3 khung** (trước 2 × 2 khung 1024²,
  khung 4 trống; `tam_px` nay (408, 464)). Texture ui/man trên điện thoại 41 → **24,3 MB**. APK debug của D2 lúc 04:52: 124,0 MB (libgodot debug một mình 76 MB
  chưa nén → APK debug không bao giờ ≤ 80 MB; 07 §10 nên đo bản release).
- **chung_cho**: `sap_cho` vẽ lại thành **vật nổi** xếp theo y (ô `C` chặn đi; bản dẹt cũ đọc như hoa văn sàn): sạp tre, chiếu sọc son, 3 thúng 3/4,
  mẹt ngọc, nón, vò mắm, sào phơi cá khô + cờ son. Đã xem trên Pixel 3 (phòng 11).
- **c1_12**: tàu lá dừa ngang che miệng lò rèn → lá dừa không đặt / bị cắt quanh điểm nhấn khối LIỀN vách ngoài (chỉ c1_12, c1_tru, c1_phu, c1_06 có loại
  này; c1_06 không đổi pixel). Nướng lại chung_cho, c1_12, c1_phu, c1_tru + `--import`. c1_tru (phòng 20) đã xem trên Pixel 3.
- Kiểm: `run_tests.gd` **464 test, 0 lỗi** (04:57); `kiem_mau.py` ĐẠT; ảnh `tools/out/man_xem_*.png` (+ `_33`), `man_xem_tong.png`,
  `tools/out/kgd_tran_<id>.png` (+ `_33`) cho c1_10/11/12, c1_tru, chung_cho.
### → D (`kg_import.py`)
- `kg_import.bat_mipmap` bật lại mipmap + `high_quality=true` cho ui/man (mọi tờ có `ti_le`) mỗi lần chạy; D2 sửa lại ngay sau bằng `kgd_man.nhap_man()`
  trong tat_ca.py. Ai chạy `kg_import.py` đứng riêng thì chạy tiếp `python3 tools/sinh_hinh/kgd_man.py --nhap` rồi `--import`. Gọn hơn: D cho
  `bat_mipmap` bỏ qua `ui/man/` (D2 không sửa file của D).
### → F (view / UI — chưa script nào đọc `ui/man/*`)
- Mọi màn M2 đã có tờ + ảnh xem thử bố cục chữ (`tools/out/man_xem_<man>.png`): nối theo `khung_hinh.json` (toạ độ px texture, `ti_le` 0,25; man_nen,
  mat_trong_phu 0,5). Hồi sinh: tờ mới 1 cột × 3 hàng, khung 816 × 640.
- Chợ: sạp đã nướng vào nền (mảnh `dao_cu` xếp theo y); Ông Lão Chài `nhan_vat/ong_lao_chai.png` (2 khung, `chan_px`) F đặt cạnh thúng — trên Pixel 3
  phòng 11 hiện chưa có ông lão.
- Pixel 3 04:55 (`--phong=11`): vẫn hiện bảng lát cắt M1 "QUA PHÒNG 10 · Hết bản thử" khi vào phòng 11 (A → F mục 1: bỏ `SLICE_END_DEFAULT`).
- Khởi động: `ui/man/khoi_dong.png` (có "đang in…") sẵn cho boot splash → A bật `application/boot_splash/image` + `show_image=true` (nền `#EEE3C8`);
  `khoi_dong_trong.png` cho cảnh khởi động mỏng của F.
### → G
- Điểm nhấn khối dựng trên ô vách ngoài (như `lo_ren` c1_12) nay tự đẩy lá dừa đi chỗ khác. Đổi sơ đồ thì chạy `kgd_phong.py <id>` → `kg_import.py` →
  `kgd_man.py --nhap` → `--import` (hoặc `tat_ca.py --chi=D2`).
### → Q
- Soát mắt trên Pixel 3: sạp Chợ (phòng 11) đọc là vật chặn; lò rèn c1_12 thấy miệng lửa; màn meta khi F nối (so với `man_xem_*`).
### Còn thiếu (D2)
- Tranh t1 (theo tích: Ngư Tinh mình rắn chân rết, hang dưới mỏm đá) chưa vẽ mới; t2 giữ bản cũ (R ghi "khớp lời").
- Trang chương 1 Thư Tịch: chỉ có khung (`ui/man/thu_tich.png`), chưa có tờ hình `thu_tich/van_hoa.png` 6 ô theo thứ tự R.
- `nh_lang`, `st_thang`, `st_thua` là âm (luồng E), không thuộc D2.
- Còn có thể bớt APK: `lang_nha` (22% có hình, 3,4 MB), `vu_khi_lon` (14%, 2,1 MB), `mat_trong_phu` (11%, 1,6 MB) xếp lại sát hình, nếu M cần.


## [B, 20/10 ~05:05] XONG — sửa theo review chéo M2 (luồng B; chỉ headless trên Mac, không dùng Pixel 3, không mở cửa sổ Godot nào)
File B sửa: `src/core/boss/ngu_tinh.gd`, `assets/data/trum/ngu_tinh.json`, `assets/data/trum/thuong_luong.json`, `tests/test_ngu_tinh.gd` (28 test), `tests/test_trum.gd`
(chỉ chú thích). `--loc=test_ngu_tinh.gd` 0 lỗi, `--loc=test_trum.gd` 0 lỗi; cả bộ 468 test: 20 lỗi, cả 20 ở `test_hinh_kg::test_nen_phong_vram`
(nền phòng chưa nén VRAM — D/D2 đang nhập lại). `phat_lai.gd` 05:02: m0b/m1/m2 khớp 3/3. Mục "→ A (lõi; Iron…)" của B 02:50 ở trên đã CŨ.
- **Khối Sắt Nung làm trọn trong `NguTinhAI`** (lõi không có `iron.gd`; tham số `ngu_tinh.json › sat_nung`):
  pha 3 bật 2 lò `grid.forge_cells` (`forge_lit`); người chơi (không phải rồng) cách tâm ô lò ≤ 10 px, lò hết hồi → nhặt (`carry_iron`, tối đa 1;
  lò đó hồi 6 s, `forge_cd[i]` bước). Đang mang + `enemy.weak_open` (C/C' lúc há) + đầu ngắm được + `grid.line_of_sight` tới tâm đầu ≤ 360 px →
  **đòn kế là ném**: AI chặn ở bước cuối của 0,10 s ra tay (`player.windup_steps` = 1 → đặt `state = ATTACKING`, `windup_steps = 0`; không có đạn
  vũ khí, không tính `shots_fired`, hồi đòn giữ). Khối bay 200 px/s, r 5; trúng đầu khi miệng còn há → **240 cố định** (nguồn `khoi_sat_nung`) +
  Choáng 4 s. Miệng khép trước khi tới / ô chặn đạn / quá 360 px → tan. Một khối bay mỗi lúc.
  Lúc Choáng lõi bỏ `ai.tick` → cơ chế sắt dừng 4 s (khối đang mang giữ lại, không ném, không nhặt); hồi lò vẫn chạy (bù bước). Ghi trong `_ghi_chu` (3).
  Sự kiện (type riêng, đúng tên `bot_sim` đang đếm): `iron_picked {uid, forge, cell, pos}`, `iron_thrown {uid, pos, dir}`, `iron_hit {uid, pos, amount}`,
  `iron_miss {uid, pos, reason: khep|tuong|tam}`. Vào băm (`_hash_extra`). Test đầu-cuối: `test_sat_nung_nhat_lo_hoi`, `test_sat_nung_nem_trung_choang`,
  `test_sat_nung_truot_khi_mieng_khep`.
- **F theo chữ 03 §3.3** ("Mỗi lần trồi (B): thêm vòng 16 viên"): vòng 16 viên bắn đúng bước B trồi ở pha 3, từ chỗ trồi, viên 0 nhắm người chơi
  (`don.F.gan_vao` "B", `pha` [3]); chu kỳ pha 3 data = `A2, C2, B, C2` (đọc "B → F" của 03 là B kèm F). `enemy_action "go_song"` nay phát lúc trồi.
- Điểm yếu: `damage_factor` xét `enemy.weak_open` (không xét hình `mouth`) → gầm mở đầu há hình nhưng không ×3 (test `test_mo_dau_mieng_ha_khong_mo_diem_yeu`).
- Trần đạn: quạt A/A' xếp tia gần hướng nhắm trước, vòng F viên nhắm trước → bị cắt ở 30 thì viên nhắm người chơi còn (test `test_tran_dan_cat_dung`).
- Hitbox: Ngư Tinh đầu 20 → **22** (tờ D). Vẫn "cả đầu là miệng" (03 §6 "ngoài lúc đó miệng tính như đầu"); không tách mảnh miệng ở `mieng_logic`.
  Thuồng Luồng (tồn M1 lượt 4): đầu 9 → **13**, đốt 6 → **8**, đuôi 5 → **8** (khoảng đốt giữ). Bot trung_binh luyện trùm 60 seed 201–260: hạ trung vị
  73,7 → 71,8 s, máu mất TB 30,3 → 29,0, chạm thân 0 → 1 lần.
- Test khác: khe sóng D đổi theo seed (6 seed ≥ 2 khe), chú thích đợt 2 "sau 6 s".
### → C (bot) — cần để đo 02 §13 "ném trúng ≥ 60% trận tới pha 3"
- Bot đang đọc `world.player.get("carry_iron")` → Player không có thuộc tính này (A đã bỏ) → luôn null → bot bỏ qua sắt nung. Đổi sang đọc AI trùm:
  `var ai := world.get_boss().ai[0]` (NguTinhAI): `ai.carry_iron`, `ai.forge_lit` / `ai.forges_lit()`, `ai.forge_cd` (PackedInt32Array theo chỉ số
  `grid.forge_cells`, > 0 = đang hồi) — `_iron_dir` chỉ cần `src = ai`. `Enemy.weak_pos()` không có: dùng `boss.aim_point_from(grid, p.pos)` hoặc `ai.head_pos(boss)`.
- Để ném: đứng yên (ra tay) khi `boss.weak_open`, có đường bắn tới `ai.head_pos(boss)` trong 360 px; khối bay 200 px/s nên ném sớm trong lúc há
  (C' há 3,0 s; đứng ≤ ~150 px tới đầu thì chắc trúng). Sắp há: `ai.current == "C2"` và `ai.stage` LUOT/GAM.
- Đo xong ghi số: tỉ lệ ném trúng, và DPS hiệu dụng / thời gian hạ Ngư Tinh có sắt nung (B giữ máu 7.500 nếu thời gian hạ trung vị còn trong 90–150 s,
  lệch thì báo B). Pha 3 nay ngắn hơn một đòn mỗi chu kỳ (F không chiếm chỗ).
- Thuồng Luồng hitbox to hơn → đợt cân bằng tới kiểm lại "qua phòng 10" (M1 (3), đang sát trần 65%).
### → A
- Lõi không cần thêm gì. Tùy chọn: chú thích `events.gd` dòng 90 ghi `enemy_action nhat_sat/…` — thực tế là sự kiện riêng `iron_*` ở trên; API.md §9 nên
  thêm mục sắt nung + `bot_goal`. Nếu A muốn móc chính thức thay cho việc AI đặt `player.state` (vd. AI `replace_volley` trong `fire_player_volley`), B chuyển sang.
- Mục A → B "Thuồng Luồng: đầu không bơi < 96 px quanh chỗ đáp trong 1,5 s" chưa làm trong lượt này (không thuộc danh sách review) — còn tồn của B.
### → F (view)
- Sắt nung đọc ở `NguTinhAI`: lò `vat_the/lo_ren.png` `nguoi` khi `not forge_lit`, `hoi` khi `forge_cd[i] > 0`, `chay` khi có sắt; `carry_iron` → `dan/sat_nung.png`
  `mang` trên đầu Long Quân (cả lúc trùm choáng); `iron_flying` + `iron_pos` + `iron_vel` → `bay`; `iron_miss.pos` → `tan`; `iron_hit` → hiệu ứng trúng miệng.
- `mouth` chỉ là hình (gầm mở đầu há hình); điểm yếu = cả đầu (hb 22) khi `enemy.weak_open` — nếu vẽ dấu điểm yếu thì phủ đầu, không đặt riêng ở `mieng_logic`.
- F không còn "ngóc đầu giữa biển": `go_song` phát đúng bước B trồi (pha 3), vòng đạn từ chỗ trồi.
### → E (âm)
- `go_song` nay đi cùng lúc trồi B pha 3. Âm mới nên có: `iron_picked` (nhặt), `iron_thrown` (ném), `iron_hit` (trúng miệng, kèm `choang_sat`), `iron_miss` (tan).
### → G (phòng) — chuyển từ review chéo
- `assets/data/phong/c1_12.json`: docs 03 §3.1 ghi c1_12 "Mê Cung San Hô — Không quá 2 Cua Đá", data là "Lò Rèn Nguội" với `gioi_han: {}`. G thêm
  `gioi_han: {"cua_da": 2}` (B đồng ý: phòng 12–19 không ép), hoặc trưởng thiết kế sửa 03 §3.1 theo sơ đồ mới.
### → Trưởng thiết kế (docs 03)
- 03 §3.3 pha 3: sửa chữ chu kỳ thành "A' → C' → B (+F lúc trồi) → C'" cho khớp bảng F; nếu muốn F là đòn riêng thì báo B đổi lại.
- 03 §3.3 Khối Sắt Nung: thêm "lúc Ngư Tinh choáng không ném được (khối giữ trên đầu)" nếu đồng ý cách hiểu của B.
- 03 §3.1 c1_12 (mục G ở trên).
### → Q
- Kịch bản `trum_ngu_tinh` (08 §1 M2 (2)): làm theo `test_sat_nung_nem_trung_choang` — vào pha 3, đi tới tâm ô lò (3, 21), đứng ở (128, 250) lúc C' há → ném trúng
  (`iron_hit`, choáng 4 s). Pixel 3: soát đầu Ngư Tinh hb 22 và Thuồng Luồng hb 13/8/8 so với hình.

## [R, 20/10 M2] Sửa theo rà chéo: lời t1–t2, Thư Tịch, test_truyen (chỉ headless)

Đã sửa (R): `assets/data/truyen.json`, `assets/data/thu_tich.json`, `tests/test_truyen.gd`, `docs/nghien-cuu/doi-chieu-lncq.md` (§3 dòng 3, §4, §5, §6, §7).
- Lời t1, t2 rút cho vừa **4 dòng 12 px ở 256 px** (đo bằng BeVietnamPro-Regular): t1 vi 147 / en 159 ký tự, t2 vi 158 / en 162. Cha mẹ Long Quân chuyển hẳn sang
  trang `van_hoa_lac_long_quan` (mở cùng t1). `test_truyen.gd` giờ đo số dòng bằng font thật cho **mọi** tranh có lời (cả nháp t3–t8), vi và en.
  Ngưỡng en/vi hạ còn 1,30 (05 §9). Thêm chuỗi cấm: "nuốt thuyền", "swallowed boats", "đảo Bạch Long Vĩ", "Bạch Long Vĩ Island", "fathom".
- en "fifty fathoms" → "over fifty trượng" (t1 và trang `trum_ngu_tinh`): fathom làm độ dài còn khoảng một nửa.
- Trang `trum_ngu_tinh` bỏ câu hang đá (410/516 → 354/446 ký tự). `van_hoa_lac_long_quan` en rút còn 374 (≤ 30%). `quai_cua_da` en "six-tenths" → "60%".
- Tên pháp sư Mộc Tinh: N1 ghi 文俞祥 **Văn Du Tường** (dị bản 文俞年); "Du Văn Tường" là cách viết của N2; N3 ghi 愈文牟. Chọn "Văn Du Tường" cho M3–M4 (doi-chieu §6).

### → F (màn tranh, hướng dẫn, Thư Tịch)
1. `truyen.json` t1 `luc_hien` đổi `truoc_chuong_1` → **`khoi_dong`** (lần mở app đầu tiên, Khởi động → t1 → Phòng 0, 05 §7.1). Chưa có code nào đọc khóa này.
   Trang `van_hoa_lac_long_quan` mở lúc xem t1, tức trước Phòng 0. Nếu F muốn tên khác thì đổi cả `_luoc_do` và báo R.
2. Màn tranh (05 §4.13): khung lời rộng **256 px**, 12 px, BeVietnamPro-Regular, autowrap theo từ. Nếu khung hẹp hơn hoặc font khác thì báo R để R đo lại
   (hằng `RONG_LOI` trong `tests/test_truyen.gd`).
3. Trang Thư Tịch chưa có khung chữ trong 05. Trang dài nhất chương 1: `trum_ngu_tinh` 354 vi / 446 en, `van_hoa_oc_tien` 363 / 417 ký tự. Đặt cạnh sprite ×4
   thì cần **cho cuộn phần chữ** (hoặc báo R khung tối đa để R rút).

### → Trưởng nhóm (docs)
- 04 §5.1: câu "*Lĩnh Nam chích quái* là sách sưu tập truyện dân gian từ khoảng thế kỷ 15" lệch trang `mo_dau` (có nguồn N1/N3: tương truyền Trần Thế Pháp
  biên soạn thời Trần, Vũ Quỳnh hiệu đính 1492, Kiều Phú san định). Câu đề nghị ở doi-chieu-lncq.md §7 mục 2b.
- 05 §4.11: định khung chữ trang Thư Tịch (cỡ chữ, bề rộng, số dòng hoặc cuộn), doi-chieu §7 mục 2c.
- 03 §1.3 dòng t1, t2: dùng lời mới ở doi-chieu §4 (thay bản đã đề nghị trước).

### → Q
- `test_truyen`: 2 test, 451 kiểm tra, 0 lỗi. Lúc R chạy cả bộ: 468 test, 28 lỗi, không lỗi nào ở test_truyen. Các lỗi nằm ở `test_core_replay` (m1_c1, m2_c1 lệch
  vì data đang đổi) và `test_hinh_kg::test_nen_phong_vram` (nền phòng chưa nén VRAM, luồng D). R không chạy `--ghi-lai`.
### → D (hình) — thấy lúc chạy cả bộ 05:00
- `test_hinh_kg::test_nen_phong_vram` đỏ 20 dòng: lúc 05:00:26 có tiến trình ghi lại `assets/nen_phong/*/nen.png.import` (và `dao_cu`) về `compress/mode=0` (không nén VRAM). A không chạy `--import` hay xuất bản nào. Cần chạy lại `python3 tools/sinh_hinh/kg_import.py` rồi `--import`. Ngoài lỗi này, lượt chạy cả bộ 04:58–05:01 chỉ có lỗi của luồng khác: 468 test, phần A 0 lỗi.

## [D, 20/10 ~05:15] XONG — sửa sau review chéo M2 phần Hình (trùm, quái, kỹ năng, hiệu ứng); chỉ headless trên Mac + Pixel 3 `giu luong-d-m2` 05:03–05:14 (đã trả)
Không mở cửa sổ Godot nào trên Mac. APK đo là APK riêng của D (scratchpad, không ghi đè `export/android/`).
Sinh lại: `kg_ngu_tinh.py`, `kg_fx_m2.sinh_song_quet`, `kg_import.py` (→ `--import`). `run_tests --loc=test_hinh` 38 test 0 lỗi; `kiem_mau.py` ĐẠT.
1. **Nền VRAM kiểm trên bản đã giải** (mới: `tools/sinh_hinh/giai_vram.gd`, `kiem_mau.py --tep` / `--goc=`): ETC2 kéo lõi A xuống ΔE00 14,8 ở MỌI nen.png
   (1.270–14.975 px < 20 mỗi tấm); ASTC 4×4 cũng trượt nhẹ ở 15/17 tấm (1–1.404 px). `kg_import` nay chọn theo bản đã giải: ETC2 → ASTC → lossless
   (nhớ theo md5 ở `tools/out/vram_nen.json`; không có Godot thì giữ nguyên). Kết quả: 21 lớp lossless (gần hết nen.png), 11 ASTC, 2 ETC2.
   Test mới `test_nen_phong_vram_giai` giải `.ctex` điện thoại đã nhập rồi kiểm lại.
2. **Ngư Tinh khớp hitbox** (chọn cách (a), đúng 03 §3.3 đầu 48 × 40 và HUONG §5 hình đầu 60 × 50 nên tài liệu không cần sửa): `NT_DAU_TI` 1,7 → 1,0
   (sọ ≈ 60 × 39 logic, 64–70% mảng mực đặc nằm trong hb 20; bản cũ 20%), đốt 1,3 → 0,95 (đĩa r 14,25 → 11,4 quanh hb 12), đuôi 1,25 → 1,1.
   `ban_kinh_goi_y` / `khoang_dot_goi_y` = đúng số lõi của B (20/12/12; 28/20/22). Bỏ test "đầu ≥ 96 logic", thay bằng test tỉ lệ mực trong hitbox.
3. **dau_choang đủ 3 pha** (`dau_choang_p2`, `_p3` giữ vết nứt nung + gai cao); **dau_ha_bao** (+ `_p2`, `_p3`) cho báo trước C; `#8E2A1C` → MUC.
4. **fx/song_quet.png**: thân khối mực gạch giấy + mép quét răng cưa vành son (chàm chỉ còn ở khe an toàn). Hợp đồng không đổi.
5. **kiem_mau chập chờn**: quét lại tối đa 4 lần khi trượt mà có PNG mới ghi (< 15 s) hoặc PNG hỏng; JSON thêm `lan_quet`, `png_dang_ghi`;
   test in luật trượt / tệp đang ghi thay vì chỉ "dat = false".
6. Ngân sách texture theo thư mục: `tools/sinh_hinh/ngan_sach_tex.py` + bảng trong `assets/README.md`.
### → F (chain_view.gd, fx_view.gd, bullet_view.gd)
- Windup của C (gầm 0,8 s) dùng `dau_ha_bao` + hậu tố pha (`mieng_khung.bao_c`), KHÔNG dùng `dau_ha`; C đang há = `dau_ha` + `fx/hut.png`.
- Choáng: tên mảnh `dau_choang` + `hau_to_pha` (choáng chỉ xảy ra ở pha 3 → `dau_choang_p3`; thiếu tên thì về pha 1 như cũ).
- Cỡ Ngư Tinh đổi (đầu nhỏ lại, `ti_ve_dot` 1 → 0,8, `mieng_logic` (18, 8)): ChainView đọc từ khung_hinh.json nên không phải sửa code, chỉ cần soát lại.
- `dan/*` 12,7 MB VRAM (lossless + mip): bullet_view cắt khung thành ImageTexture — nên bỏ tham chiếu tờ gốc sau khi cắt (hoặc báo D tắt mip cho dan/).
### → D2 (kgd_phong.py, kgd_man.py)
- Đừng đè kiểu nén `nen.png` / `dao_cu.png`: `kgd_phong.bat_mipmap()` vẫn gọi `kg_import.nen_lossy` như cũ (nay tự chọn theo bản đã giải; lần đầu gọi Godot headless ~2–3 phút).
- Muốn nén lại được (bớt ~10 MB VRAM mỗi phòng): bảng 256 màu của nền có nhiều xám gần trung tính L ≈ 50–65 (vd. #828473, #8B8A77, #6D776E), chỉ cách lõi A
  20–27; khối nén làm nhạt sắc nên tụt còn 14,8. Đẩy các màu đó ra xa (thêm sắc ấm/lục, hoặc tối/sáng hơn) rồi chạy lại `kg_import.py`, nó sẽ tự chọn ETC2/ASTC
  khi đạt. Cách khác (cần F): nền dạng chỉ số R8 + bảng 256 màu và shader tra bảng (3 MB/phòng, màu đúng tuyệt đối).
- `ui/man/chon_chuong*.png` ghép mảnh thật từ `trum/ngu_tinh.png`: đầu nay nhỏ hơn → sinh lại thẻ chương 1. `kg_import.py` chạy riêng giờ bỏ qua `ui/man/`
  (trước đó chạy riêng thì đè `nhap_man`; D đã chạy lại `kgd_man.nhap_man()` sau lần đè lúc 04:58).
### → A / M (bộ nhớ, APK; 07 §10)
- Pixel 3 05:09 (APK debug của D, bot trung_binh seed 1, phòng 1 → 10, throttle 1 → 3): **TOTAL PSS 422 MB** (02:21: 388). GL mtrack 128 (110), Gfx dev 59 (47),
  EGL 55, Native 104, Code 51. Một phần tăng là nền lossless (≈ +10 MB GL mỗi phòng đang nạp), phần còn lại từ tờ mới của luồng khác. p99 SF 32,9 ms, dc_max 90.
  APK debug 128,4 MB (texture 99 MB, lib debug 78 MB chưa nén). `hieu_nang` không chạy được trên bản release (bản release bỏ `co_thu.txt` → không có bot):
  A/M cần một đường đo release (vd. cờ build riêng) và lấy `dumpsys meminfo -d` để tách Native / Gfx dev. D không đo được phần này.
### → trưởng nhóm (06 §2 / 07 §9.1)
- Quét bản ĐÃ GIẢI của mọi tờ nén ASTC (`giai_vram.gd ctex <thư mục>` rồi `kiem_mau.py --goc=<thư mục>`): ngoài nền còn trượt nhẹ ở tờ nhân vật/trùm/hiệu ứng —
  fx/no 468 px (lõi B 16,9), trum/ngu_tinh 36 px (17,0), nhan_vat/long_quan 19 px (15,6), rong_nuoc 5, vài tờ fx/ui 1–9 px. Chuyển các tờ này sang lossless thì
  thêm hàng chục MB VRAM. Cần chốt: luật 06 §2 áp cho bản đã giải của sprite theo từng điểm ảnh (ΔE00 thuần), hay có dung sai (vd. theo diện tích ≥ cỡ lõi đạn,
  hoặc luật sàn ΔE76 D đề xuất; với sàn đó nền đã giải ĐẠT, sprite còn ~17). Test hiện chỉ chặn nền phòng.

## [G, 20/10 ~05:45] XONG — sửa theo review chéo M2 (luồng G phòng; chỉ headless trên Mac, không dùng Pixel 3, không mở cửa sổ Godot nào, KHÔNG chạy bộ nướng)
File G sửa: `assets/data/chuong.json`, `assets/data/phong/c1_10.json`, `c1_11.json`, `c1_12.json`, `c1_phu.json` (`duong_boi` sinh lại bằng `tools/sinh_duong_boi.py c1_phu --ghi`),
`c1_tru.json`, `tests/test_phong.gd` (+ `test_khong_tui_cut`, `test_lan_quai_rong_3`, phân bố trong `test_chuoi_rut_phong_12_19`). `c1_05` KHÔNG đổi (xem dưới).
Số đo dưới đây: `RoomRunner.pick_map` thật 4000 lượt; độ khó từng sơ đồ = `mo_phong` bể MỘT sơ đồ (`--so-do-thu`), `--phong=13 --dung-phong=14`,
build cố định 8 chồng (kim_da_tia ×2, tr_toc_danh ×2, thuy_song_cham, hoa_lua_thieu, tr_chi_mang, kim_ban_cheo), bot trung_binh, 60 lượt seed 1–60 — cùng điều kiện
cho cả 12 sơ đồ (số C đo ở chuỗi 12–19 lẫn theo phòng và Tinh Anh nên không so được sơ đồ với nhau).
- **Nhịp 12–19 (nặng)**: bể chỉ 3 sơ đồ cấp 3 cho 7 phòng và luật tránh 8 gần nhất loại sơ đồ đã ra → mỗi sơ đồ cấp 3 GIỮ cho một đoạn bằng `so_do_tu_phong`:
  c1_10 từ 12, **c1_11 từ 16**, **c1_12 chỉ phòng 19**; `trong_so_so_do` cấp 1 ×0 (12–19), cấp 2 ×0 (19), cấp 3 ×2 (16–18), c1_12 ×3 (19); khóa mới
  **`cap_toi_thieu_theo_phong`** (12–14, 16–18 = 2; 19 = 3) → **A**. Số đo (trước → sau, chưa có chặn dưới → có chặn dưới giả lập bằng lọc bể):
  phòng 19 cấp 3 15% → 95% → 100%, c1_12 ở 19 13% → 95% → 100%; cấp 1 ở 16/17/18: 35/53/46% → 11/54/32% → 0/0/0%; 16–18 có phòng cấp 3 ≥ 1 lần ~99%.
- **c1_10 / c1_11 / c1_12 (độ khó)** — bể cũ c1_01–09: 3,03–3,48 s/điểm (TB 3,24), máu −48…−72 (TB −59,2), thua TB 9,9/60. Trước sửa: c1_10 3,15 / −48,1 / 4;
  c1_11 3,09 / −43,9 / 1 (dễ nhất bể); c1_12 3,20 / −71,2 / 15 (không dễ). Sau: **c1_10 3,21 / −64,7 / 14** (Cá Kiếm ưu tiên ×2, điểm hiện (3,19) (12,19) ở bến dưới,
  kiện hàng trên dời phải 1 cột cho lối 3 ô); **c1_11 3,23 / −54,0 / 8** (ba làn đều 3 ô, đá 2 × 2 sảnh trên (8–9,4–5) + sảnh dưới (3–4,16–17), sò ra khỏi làn,
  điểm hiện (13,15), Cua Đá ×3, Ốc ×2; hồ phải phình 3 ô ở hàng 14–16 cho điểm b); **c1_12 3,18 / −64,9 / 16** (xỉ dời trái 1 cột, đá góc dưới trái dời phải 1 cột —
  lối 3 ô; `gioi_han cua_da 2` theo B/03 §3.1). c1_11 vẫn nhẹ hơn TB một chút về máu (−54 vs −59) nhưng s/điểm và tỉ lệ thua ≈ TB.
- **c1_phu (túi cụt)**: hồ 112 ô (= 1/3) hạt đậu hàng 4–19 cột 4–11, bờ ≥ 3 ô MỌI phía → vòng kín quanh hồ; `duong_boi` 40 đỉnh, chu vi 629 px, cách mép 2,3–9,3 px,
  gãy ≤ 32,9°. `test_trum` 21 test 0 lỗi, `test_ngu_tinh` 0 lỗi, `test_core_m2` 0 lỗi (vẫn cảnh báo CHỜ B cũ: đầu < 80 px quanh chỗ đáp 4/18). Bác một phần: thước
  "lấp ≤ 80% hộp bao" bỏ — ba luật ≥ 1/3 sàn, bờ ≥ 3 mọi phía, bờ dưới ≥ 5 hàng ép hộp bao ≤ 8 × 16 nên lấp ≥ 87,5% là bắt buộc về hình học; thay bằng kiểm thẳng
  "không chữ nhật": lấp ≤ 90% + bốn góc bo + hai thùy lệch, và test túi cụt.
- **Phòng 6–9 người mới (tồn M1)**: bot de 200 lượt seed 101–300 hồ sơ trống `--dung-phong=10`, data hiện tại: chết theo sơ đồ c1_02 21,2% · c1_04 21,2% ·
  **c1_05 19,4%** · c1_06 23,6% · c1_09 23,3% (01:45, trước khi G dời điểm hiện: 31/30/30/39/28%). Đã thử dời điểm hiện (2,16) (13,16) của c1_05 lên nửa trên +
  đá che cạnh P: chết 19,4% → 19,4%, máu −30,0 → −32,3, che chắn vượt 80%, đá tạo túi cụt góc dưới → **bỏ, giữ c1_05 nguyên** (đã ≤ 20%). Phần còn lại
  (c1_02/04/06/09 hơn 20% 1–4 điểm) là ngân sách / Tinh Anh 6–9 → **C**.
- **Test mới**: `test_khong_tui_cut` (bỏ một đoạn 1–2 ô mà cắt ra vùng sâu > 3 ô không tới P → đỏ; bản c1_phu cũ đỏ ở cả bờ phải lẫn bờ trái/trên),
  `test_lan_quai_rong_3` (ô không thuộc ô vuông 3 × 3 đi được nào, cụm dài ≥ 4 ô → đỏ ở sơ đồ M2 / trùm phụ / trùm; Chợ, Miếu bỏ qua), phân bố nhịp ở
  `test_chuoi_rut_phong_12_19` (19 cấp 3 ≥ 60%, c1_12 ≥ 40%, 16–18 có cấp 3 ≥ 80% lượt; cấp 1 ≤ 15% ở 12–18 khi lõi đọc chặn dưới — chưa đọc thì cảnh báo
  `CHỜ A` kèm số), c1_phu bờ ≥ 3 mọi hàng (không cho hồ dựa vách nữa). Đường ném c1_tru tới `_home_point` của NguTinhAI: **chưa làm** — `_home_point` / `_clamp_head_x`
  là hàm riêng của B; đường ném từ L tới mọi ô hàng 9 cột 2–13 (đã kiểm) phủ x 40–216 px, miệng nghỉ y ≈ 126 nằm trong biển hàng 7–8 (đạn bay qua `~`).
  B muốn chặt hơn thì thêm khẳng định trong `test_ngu_tinh` (B là chủ AI).
### → A (lõi)
- **`chuong.cap_toi_thieu_theo_phong`** (20 số; 0 = không lọc): trong `pick_map` ngay SAU lọc `cap_toi_da_theo_phong`, giữ sơ đồ `cap ≥ chặn dưới`, lọc hết thì bỏ lọc
  (như các lọc khác). Không có thì phòng 13/14/17/18 vẫn rút cấp 1 16/49/54/32% (lớp đỡ `trong_so_so_do` chỉ tác dụng khi còn ứng viên cấp cao hơn sau luật gần đây).
  `test_phong::_lo_doc_cap_toi_thieu` tự dò (RulesData riêng bỏ `trong_so_so_do`, phòng 19) → khi lõi đọc, khẳng định cấp 1 ≤ 15% tự bật; `_ung_vien` đã chép thứ tự này.
- Phát lại: G đổi `data/` có chủ ý (nhịp rút sơ đồ) → G chạy `tools/phat_lai.gd -- --ghi-lai` lúc xong (dấu vân data mới). Khi A thêm chặn dưới vào `pick_map` (lõi đổi)
  thì A ghi lại lần nữa.
### → D2 (nền phòng — G KHÔNG chạy bộ nướng theo review chéo)
- Lưới / điểm nhấn / sàn đổi: **c1_10** (kiện hàng trên (7–8,3–4), 2 `s` hàng 19), **c1_11** (làn, đá, sò, hồ phải), **c1_12** (xỉ (9–11,14–16), đá (4–5,19–20), `toi` 0,85),
  **c1_phu** (hồ mới), **c1_tru** (`san` "hang"). Lúc ~05:40 có tiến trình `kgd_phong.py` (không tham số) đang chạy — nếu không phải D2 thì D2 nướng lại MỘT lần
  bằng bộ nướng cuối và xác nhận `bam_nguon` cả 17 sơ đồ; `test_hinh_phong::test_moi_so_do_co_nen` so `luoi`/`diem_nhan`.
- **Than hồng `^`** (c1_12, sàn tro; cùng ký tự `^` ở sàn cát c1_06 là nhím biển, đọc rõ): hiện là vài cục đen ~6 × 4 px logic trên tro sẫm — vẽ khắc gỗ: khối than phủ gần hết ô 16 px, viền đen 2 px,
  lõi đỏ son/nghệ, vũng sáng ấm nhỏ (ánh sáng chỉ nhân lớp nền). Xong thì báo G trả `toi` c1_12 về 0,72 (THIET_KE_MAN §5.8).
- **`song_lon` c1_tru**: khối sóng mực đặc nằm đúng vùng thân đen Ngư Tinh bơi (hàng 0–8) → vẽ sóng SÁNG (bọt trắng, vạch ngọc, lòng chàm nhạt, không mảng mực đặc).
  G không dời ra phông cảnh trên hàng 0 vì HUD che gần hết và điểm nhấn chính phải nằm trong lưới (test_phong).
- **Sàn c1_tru**: G chọn `hang` (sàn đá nứt duy nhất bộ nướng có; đã nướng thử vào scratchpad: sàn khớp mockup_trum, lề thành hang biển tối — khớp tích "hang dưới mỏm đá").
  Nếu D2 muốn lề biển sáng như mockup thì thêm loại sàn đá nứt giấy sáng (vd. `da_nut`) và báo G đổi.
### → C (cân bằng)
- Bot de phòng 6–9 (số trên): c1_02 21–27%, c1_04 21–22%, c1_06 24%, c1_09 22–23% (hai lượt 200, chênh do chuỗi rút) — sơ đồ đã dời điểm hiện, phần còn lại là ngân sách /
  Tinh Anh 6–9. c1_12 nay chỉ ở phòng 19 Tinh Anh (2 đợt): đo lại phòng 19 trong chuỗi `--dung-phong=20`. c1_11 chỉ từ phòng 16 → đoạn 12–14 có 1 sơ đồ cấp 3 (c1_10).
### → B
- c1_phu hồ mới (112 ô, bờ ≥ 3 mọi phía, `duong_boi` 40 đỉnh): `test_trum` 0 lỗi; nên chạy lại luyện trùm `--luyen-trum` bot de / trung_binh. c1_12 đã thêm `gioi_han cua_da 2`.
### → Trưởng thiết kế / chủ docs
- Lệch THIET_KE_MAN §3.7 / §5.8 (biên bản, cần duyệt): (1) `cap_toi_da_theo_phong` 6–9 = 2 (bỏ sơ đồ cấp 3 khỏi 6–9; §3.7 cho "tối đa 1 phòng cấp 3") — vì bot de
  chết 26–39% ở 6–9 (tồn M1 "phòng 4–6 quá khó với người mới") và cả ba sơ đồ cấp 3 mới là sơ đồ phòng 12–19; (2) mỗi sơ đồ cấp 3 giữ cho một đoạn (c1_10 12–14,
  c1_11 16–18, c1_12 chỉ 19) — bể 3 sơ đồ cấp 3 + luật tránh 8 gần nhất không cho "×2 / ×3" có tác dụng (số trên); muốn 16–18 cấp 3 nhiều hơn 1 phòng thì cần
  thêm sơ đồ cấp 3 (M3+, cần nền D2); (3) c1_12 `toi` 0,85 tạm (than hồng chưa đọc được); (4) c1_tru sàn `hang`.
- docs/03 §3.1 bảng sơ đồ vẫn ghi c1_10 "Chòi, cọc lưới #", c1_11 "2 hồ ~ 4×8 hai bên", c1_12 "Mê Cung San Hô" → cập nhật theo THIET_KE_MAN §5 + data M2
  (c1_10 Bến Chài cầu tàu, c1_11 Hai Hồ so le ba làn 3 ô, c1_12 Lò Rèn Nguội phòng 19, ≤ 2 Cua Đá).
- Sơ đồ M1 có lối < 3 ô dài ≥ 4 ô (§3.6 "lối có quái đi qua ≥ 3 ô", test chỉ cảnh báo): c1_02 (3–7,2–5) và (13–14,14–18), c1_03 (12–14,10–15), c1_06 (5–12,15–19),
  c1_07 (1–3,3–8), c1_09 (1–3,12–15) và (12–14,12–15). Sửa thì phải cân lại 6–9 + nướng lại → chọn ở M3 hay giữ.
### → Q
- Chơi thử: Hai Hồ mới (phòng 16–18), Lò Rèn phòng 19 (than hồng đọc được không ở `toi` 0,85), hồ Thuồng Luồng vòng kín (đòn B/C có còn dồn vào góc không), sàn đá c1_tru.
