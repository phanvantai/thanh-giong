# API lõi mô phỏng — Lạc Long Quân: Trừ Yêu

Hợp đồng công khai của luồng A (docs/08 §2) cho các luồng sau. Kiến trúc: docs/07 §3; số liệu: docs/02. Cập nhật lần cuối: M0b, 18/10/2026.
Đổi chữ ký nào dưới đây thì sửa file này **và** ghi vào `bao-cao/giao-viec.md`.

Quy ước chung
- `scripts/core/` thuần: `RefCounted`, không Node, không `Time`/`OS`/RNG toàn cục. Mọi số cân bằng đọc từ `data/` qua `RulesData`.
- Tọa độ mô phỏng là **px tính từ góc trên trái của phòng** (phòng 16 × 26 ô = 256 × 416 px). View cộng độ lệch đặt phòng trên màn
  (05 §1: phòng giữa ngang, mép trên ở y = 40 trên khung 270 × 480 → lệch (7, 40)).
- `Player.pos` là **tâm hitbox** (cả hitbox đạn r = 4 và va tường r = 5). Sprite 24 × 24 vẽ sao cho điểm (12, 14) của khung trùng `pos` (ghi chú luồng D).
- 1 bước = `World.DT` = 1/60 s. Thời gian trong lõi tính bằng số bước (`World.steps(giây)`) hoặc giây × `World.DT`.

## 1. World (`scripts/core/world.gd`)

| Thành phần | Ý nghĩa |
|---|---|
| `start(header: Dictionary, rules: RulesData = null)` | Lượt mới. `header` = `RunState.to_header()` hoặc tiêu đề bản phát lại (§7) |
| `restore(snapshot: Dictionary, rules = null)` | Tiếp tục từ trạng thái đầu phòng (`room_snapshot`). `cho_hoi_sinh = true` → vào thẳng chờ `revive` (hết quyền → `OVER`) |
| `step(f: InputFrame) -> Array[Dictionary]` | Tiến 1 bước, trả sự kiện (§3). Không làm gì khi `is_awaiting()` / `is_over()` |
| `apply_decision(d: RunDecision) -> bool` | Áp quyết định khi đang chờ; sai thì false + `last_error` (`strict = true` thì `push_error`) |
| `take_events() -> Array[Dictionary]` | Lấy sự kiện đọng (do `start/restore/apply_decision` sinh) |
| `is_awaiting()`, `awaiting_kind`, `awaiting_options` | Đang chờ quyết định: `"card"` (options: `PackedStringArray` id thẻ, có thể có `"tr_hoi_15"`), `"revive"` (options `["ad","gem","no"]`) |
| `is_over()`, `result` | `"thang"` / `"thua"` / `"bo"` |
| `state_hash() -> String` | SHA-256 hex của mọi trạng thái ảnh hưởng luật (dạng chuẩn: khóa Dictionary đã xếp, float nguyên → int) |
| `room_snapshot: Dictionary` | Trạng thái đầu phòng gần nhất (`RunState.to_dict()` + `cho_hoi_sinh`). SaveIO ghi bằng `var_to_str` |
| `step_index`, `room_serial`, `phase` (`World.Phase.PLAYING / AWAITING_DECISION / OVER`) | |
| Dữ liệu đọc cho view/bot | `player: Player`, `enemies: Array[Enemy]`, `player_bullets`, `enemy_bullets: BulletManager`, `telegraphs: Array[Telegraph]`, `grid: Grid`, `room: RoomRunner`, `state: RunState`, `skills: Skills`, `rules: RulesData`, `rng: RngStreams` |

**Hàm cho AI quái / trùm (luồng B) và kỹ năng (luồng C)** — chỉ gọi từ trong `step()` (móc AI, SkillEffects):

| Hàm | Ghi chú |
|---|---|
| `spawn_enemy_bullet(pos, vel, r, dmg, kind_id = 0, flags = 0) -> int` | `dmg` = `enemy.bullet_damage` (đã nhân phòng/độ khó/Tinh Anh). -1 nếu chạm trần đạn chương (`enemy_bullet_cap`, 02 §5.4) |
| `enemy_bullet_speed(base, is_boss = false) -> float` | Nhân Ác Mộng + trần 110/140 (Ác Mộng 130/160) |
| `add_telegraph(t: Telegraph) -> Telegraph` | Phát `telegraph_started`; tự xóa khi hết giờ hoặc chủ chết |
| `add_enemy(e: Enemy)` | Thêm quái (gọi `ai.setup`); tạo quái bằng `Spawner.make_enemy(world, kind, pos, elite, minion)` |
| `damage_enemy(e, raw, crit, source, at) -> Damage.Hit` | Trừ máu, phát `enemy_hit`, gọi `ai.on_damaged`, `skill_effects.on_hit`, chết thì `kill_enemy` |
| `kill_enemy(e)` | |
| `damage_player(raw, source, at) -> bool` | `raw` đã nhân phòng/độ khó/Tinh Anh; áp Σ%giảm (trần 60%), bất tử 0,6 s, `player_hit`, chết |
| `heal_player(amount: int)` | |
| `select_target(from) -> Enemy` | Tự ngắm 02 §2.2 (gần nhất có đường bắn, không thì gần nhất; bỏ quái đang hiện) |
| `find_enemy(uid)`, `alive_enemy_count(include_minions)`, `has_live_enemies()`, `clear_enemy_bullets()`, `alloc_uid()`, `push_event(type, fields)` | |
| `World.steps(seconds) -> int` (tĩnh) | Giây → số bước (làm tròn) |

**Móc SkillEffects (luồng C)**: World tự nạp `res://scripts/core/skill_effects.gd` nếu có và gọi các hàm (đều tùy chọn, có thì gọi):
`on_pick(w, id)`, `modify_stats(w, stats: Dictionary)` (sửa `player.stats`, gọi lại sau mỗi lần lấy kỹ năng), `on_fire(w, volley: Array[Dictionary])`
(mỗi phần tử `{dir: Vector2, k: float, offset: Vector2, kind?, pierce?, flags?}` — thêm tia/đổi hệ số K), `on_hit(w, hit, enemy)`,
`on_kill(w, enemy)`, `on_damaged(w, hit)` (đặt `hit.blocked` / `hit.dodged` để chặn đòn), `on_room_clear(w)`, `tick(w)`.
Khóa `player.stats`: `atk_base, atk_flat, atk_pct, weapon_level, level_coef, w_dmg, attack_speed, move_speed, crit_chance, crit_mult,
crit_bonus, reduce_pct, reduce_cap, lk_mult, hb_bullet, hb_wall, invuln_after_hit, near_pad, bullet_speed, bullet_radius, bullet_pierce,
bullet_kind, accel_time, stop_time, stand_steps, windup_steps, lk_max, lk_per_s, dragon_steps, dragon_speed, dragon_invuln_steps`.

Thứ tự trong một bước: người chơi (di chuyển → tự đánh → Long Khí → Hóa Rồng) → AI quái (theo thứ tự mảng; quái đang hiện chỉ đếm lùi)
→ tách quái → báo trước → đạn di chuyển → đạn ta × quái → đạn địch × người chơi (+ "Né!") → chạm thân → gai → gỡ quái chết →
`skill_effects.tick` → phòng (đợt 2, sạch phòng, mời thẻ, cửa) → `step_index += 1` → chuyển phòng nếu chạm cửa.

## 2. Người chơi, quái, đạn

- **`Player`**: `pos, vel, facing, state` (`Player.State.STANDING / MOVING / WINDUP / ATTACKING / DRAGON / DEAD`, `state_name()`), `hp, hp_max,
  long_khi, invuln_steps` (nhấp nháy khi > 0), `cooldown, windup_steps, target_uid, shots_fired, stats`. `is_vulnerable()`, `attack_value()`.
  Hóa Rồng M0b chỉ là khung trạng thái (bất tử, chạy 170 px/s, không bắn); thân rồng/sát thương ở M1 (`Chain`).
- **`Enemy`**: `uid, kind, row` (hàng quai.json), `pos, vel, facing, radius, hp, hp_max, contact_damage, bullet_damage, speed, flying, elite,
  minion, boss, alive, spawn_steps` (> 0 = đang hiện vòng sáng), `contact_enabled, anim` (gợi ý view: `idle/walk/windup/attack/stun`),
  `hit_flash_steps` (chớp trắng), `vars` (trạng thái AI — **chỉ giá trị thuần**: số, chuỗi, Vector2, mảng, từ điển; có trong `state_hash`),
  `ai: Array[EnemyAI]`. Hàm: `is_active()`, `is_targetable()`, `aim_point()`,
  `move(world, motion)` (có va tường), `move_toward_point(world, target, px_per_s)`.
- **`EnemyAI`** (`scripts/core/enemy_ai.gd`) — luồng B viết `scripts/core/ai/<kiểu>.gd` `extends EnemyAI` và ghi đè:
  `setup(enemy, world)`, `tick(enemy, world)` (mỗi bước khi đã hiện xong), `on_damaged(enemy, world, hit)`, `on_death(enemy, world)`,
  `damage_factor(enemy, world, hit_pos) -> float` (hệ số V, vd. vỏ Cua Đá 0,6), `blocks_bullet(enemy, world, pos, vel, flags) -> bool` (khiên),
  tùy chọn `hash_parts() -> Array` (đưa trạng thái AI vào băm). `params` = `tham_so_ai` của quái. Nạp theo tên: `EnemyAI.create(kiểu, params)`;
  chưa có file thì lớp nền (đứng yên). `ai` của quái có thể là mảng (`["bay", "ban_toa"]`) → mỗi kiểu một đối tượng, chạy lần lượt.
  RNG duy nhất được dùng: `world.rng.ai`.
- **`BulletManager`**: mảng rời, đạn sống ở `[0, count)`: `pos, vel, radius, damage, age, flags, kind, pierce, ids, hit_lists`.
  View: `for i in bm.count: pos[i], kind[i], radius[i]` → MultiMesh. Đạn địch `kind`: 0 = loại A (hồng), 1 = loại B (xanh chanh).
  Đạn ta `kind` = `dan.hinh` của vũ khí. Cờ: `F_NEAR, F_NEAR_DONE, F_HOMING, F_BOUNCE`. Trần: ta 160, địch 256 (`World.*_BULLET_CAP`).
- **`Telegraph`**: `uid, kind` (`"vong"`, `"vach"`, `"quat"`, `"dai"`), `pos, dir, radius, length, width, angle, time_total, time_left,
  owner_uid, damage, soft`, `progress()`. Tạo: `Telegraph.ring(pos, r, giây, owner, dmg)`, `Telegraph.line(pos, dir, dài, rộng, giây, owner, dmg)`.
- **`Grid`**: `Grid.TILE = 16, W = 16, H = 26`; loại ô `Grid.FLOOR, WALL, DEEP, SHALLOW, SPIKE, DOOR, FORGE, DRUM, SHRINE, MARKET`;
  `cells: PackedByteArray`, `door_open`, `player_start, spawn_ground, spawn_air, spawn_high, boss_points, door_cells`; `tile(c)`, `set_tile(c, t)`,
  `blocks_walk(c, flying)`, `blocks_bullet(c)`, `line_of_sight(a, b)`, `move_circle(pos, motion, r, flying)` (đẩy ra theo pháp tuyến từ điểm gần nhất: trượt dọc tường và quanh góc ô; bước ≤ 4 px qua
  ô trống → đúng `pos + motion`), `circle_blocked(pos, r, flying)`,
  `find_path(from, to, flying)` (BFS, cho bot), tĩnh `cell_of(p)`, `cell_center(c)`, `from_rows(luoi)` (lỗi ở `errors`).
- **`Damage`** (tĩnh, 02 §11): `attack(atk_goc, phang, pct, cap_vu_khi, he_so_cap)`, `weapon_hit_raw(atk, W, K, C, M_sum, V)`,
  `other_hit_raw(atk, he_so, C, T, M_sum, V)`, `crit_factor(crit, goc, bonus)`, `to_player(st, D, E, giam, tran) -> int`,
  `enemy_hp_at / enemy_damage_at(goc, phong, he_so)`, `finalize(raw) -> int` (làm tròn, ≥ 1), `roll_crit(rng, ti_le)`; lớp `Damage.Hit`
  (`amount, raw, crit, source, target_uid, pos, blocked, dodged`).
- **`Spawner`** (tĩnh): `budget(rules, r)`, `wave_budgets`, `allowed_kinds`, `plan_wave`, `elite_rate`, `difficulty_mults`, `make_enemy`,
  `pick_point`, `spawn_wave`, `spawn_unit` (hỗ trợ bầy qua `bay_dan`).
- **`RoomRunner`**: `room_type, map_id, room_row, waves_total, wave_index, cleared, card_taken, placeholder` (true = loại phòng chưa làm,
  M0b chạy như phòng chiến đấu); tĩnh `pick_map(rules, state, rng)` (phòng 1 = `so_do_phong_1`, còn lại không trùng 5 sơ đồ gần nhất),
  `room_type_of(rules, state)`. **M1–M2 thêm nhánh Miếu/Chợ/trùm phụ/trùm ở `enter()` / `tick()`.**
- **`Skills`**: `stacks {id: n}`, `add/count/has`; tĩnh `pool(rules, owned, unlocked)`, `draw_offer(rules, owned, unlocked, rng, n = 3)`
  (M0b: theo `trong_so`, khác nhau, thiếu thì `"tr_hoi_15"`; **M1 thêm rút bậc Thường/Quý/Thần + Song Kỹ**).
- **`RngStreams`**: luồng `map, spawn, cards, combat, ai, fx`; `get_state()/set_state()`; `derive_seed(seed, salt)`.
- **`RunState`**: tiêu đề + tiến trình lượt; `to_header()` / `from_header()` (bản phát lại, seed chuỗi), `to_dict()` / `from_dict()` (lưu đầu phòng,
  khóa tiếng Việt: `seed, chuong, do_kho, thu_thach, cai_dat_luat, ho_so, vu_khi_chon, go_loi, phong, ky_nang, than_khi, mau, mau_toi_da,
  long_khi, long_khi_bit (bit IEEE-754 int64 của long_khi — `from_dict` ưu tiên khóa này; `RunState.float_bits/bits_float`), vo_so, doi_the_mien_phi, doi_the_tra_phi_da_dung, doi_the_da_dung, hoi_sinh_tra_phi_da_dung, hoi_sinh_long_mach_da_dung,
  cho_da_mua, so_do_gan_day, rng, cho_hoi_sinh, buoc, so_don, phien_ban_luat`).
- **`RulesData`**: `get_default()`, `load_dir(dir)`, `player, weapons, weapon_meta, enemies, skills, skill_order, budget, chapters`,
  `chapter(n)`, `room(id)`, `room_ids()`, `p(path, mặc_định)` / `b(path, mặc_định)` (đọc `nguoi_choi` / `ngan_sach` theo đường dẫn `"a/b"`), `errors`.

## 3. Sự kiện (`scripts/core/events.gd`)

Mỗi sự kiện: `{"type": <hằng>, ...trường}`. Luồng A giữ danh sách; thêm loại = thêm hằng + dòng ở đây.

| Hằng | `type` | Trường |
|---|---|---|
| `ROOM_STARTED` | `room_started` | `room, map_id, room_type` |
| `WAVE_SPAWNED` | `wave_spawned` | `wave, count` |
| `ROOM_CLEARED` | `room_cleared` | `room` |
| `DOOR_OPENED` | `door_opened` | `cells` |
| `ROOM_EXITED` | `room_exited` | `room` |
| `RUN_ENDED` | `run_ended` | `result` (`thang/thua/bo`), `room` |
| `DECISION_NEEDED` | `decision_needed` | `kind, options` |
| `DECISION_APPLIED` | `decision_applied` | `kind, value` |
| `SKILL_TAKEN` | `skill_taken` | `id, stacks` |
| `ATTACK_WINDUP` / `ATTACK_CANCELLED` / `ATTACK_FIRED` | `attack_*` | `target, dir` / `reason` (`move` = di chuyển khi ra tay; `no_target` = mục tiêu chết, hết quái → không bắn, không tốn hồi đòn, không tính `shots_fired`) / `count, dir` |
| `PLAYER_HIT` | `player_hit` | `amount, source` (`dan`, `cham:<kind>`, `gai`, id đòn), `pos, hp` |
| `PLAYER_HEALED` / `PLAYER_DIED` / `PLAYER_REVIVED` | `player_*` | `amount, hp` / `source` / `how` (RunController ghi lại bản lưu ở cả hai sự kiện) |
| `NEAR_MISS` | `near_miss` | `pos` |
| `LONG_KHI_FULL`, `ULTIMATE_DENIED`, `DRAGON_STARTED`, `DRAGON_ENDED` | | — |
| `ENEMY_SPAWN_STARTED` / `ENEMY_SPAWNED` | `enemy_spawn_started` / `enemy_spawned` | `uid, kind, pos, elite` / `uid` |
| `ENEMY_HIT` | `enemy_hit` | `uid, amount, crit, pos, source` |
| `ENEMY_KILLED` | `enemy_killed` | `uid, kind, pos, elite, boss` |
| `ENEMY_DASH`, `BOSS_ROAR` (AI phát, M1) | | `uid, kind` / `uid` |
| `TELEGRAPH_STARTED` | `telegraph_started` | `uid, kind, owner` |
| `PHASE_CHANGED` (M1) | `phase_changed` | `uid, phase` |
| `BULLET_SPAWNED` / `BULLET_BLOCKED` / `BULLETS_CLEARED` | `bullet_*` | `side, count` / `side, pos` / `side, count` |
| `PICKUP_COLLECTED` (M1) | `pickup_collected` | `kind` (`"vo_so"`...), `amount` |

## 4. Quyết định (`scripts/core/run_decision.gd`)

`RunDecision.new(step, kind, value)`; `to_array()` / `from_array()` (`[step, kind, value]`). Hằng: `CARD, REROLL, SHRINE, MARKET, REVIVE, START_BONUS, QUIT`.
M0b nhận: `card` (0..n-1), `reroll` (`free` trước, rồi một lần `ad`/`gem`, tối đa 4/lượt), `revive` (`ad`/`gem`/`no`), `quit` (`abandon`, lúc nào cũng được).
`shrine`, `market`, `start_bonus`: M1–M2 (hiện bị từ chối). UI không sửa World trực tiếp — gọi `RunController.submit_decision(kind, value)`.

## 5. Nhập liệu (`scripts/input/`)

- **`InputFrame`** `{move: Vector2 (≤ 1, lượng tử 1/256), ultimate: bool}`; `to_ints()` / `from_ints()`.
- **`InputSource`**: `next_frame(world) -> InputFrame` (đúng 1 lần trước mỗi `world.step`), `poll_decision(world) -> RunDecision`,
  `is_finished()`, tĩnh `merge(a, b)`.
- **`JoystickLogic`** (thuần): `configure(can_dieu_khien)`, `set_radius(r)`, `touch_down/move/up(id, pos, step)`, `cancel()`,
  `move_vector()`, `consume_double_tap()`, `make_frame()`; đọc cho view: `origin`, `knob`, `is_active()`, `radius`.
- **`TouchInput`**: `handle_event(ev) -> bool`, `current_step`, `set_safe_top(px)`, `excluded_rects` (ô nút ≡), `joystick`, `is_excluded(p)`,
  `copy_filter_from(other)` (chép dải HUD + đệm + ô loại trừ).
- **`KeyboardInput`**: `handle_event(ev)` (chốt Space, 1/2/3), `next_frame`, `poll_decision` (1/2/3 → `card`). Input map: `move_left/right/up/down`,
  `ultimate`, `pause` (Esc), `card_1..3`, `screenshot` (F12).
- **`ScriptInput`**: `ScriptInput.from_file(path, cfg)` / `.new(text, cfg)`; chạm đi qua `touch: TouchInput` riêng (lọc dải HUD 40 px + đệm,
  ô loại trừ — `RunController` chép bộ lọc từ `rc.touch` mỗi bước khi `override_source` là ScriptInput; chạm bị bỏ ghi một dòng `log_lines`) rồi vào
  `joystick`; `handle_decisions` (true: `chon N` tự tạo RunDecision; false: phát
  `host_command`); tín hiệu `host_command(cmd, args, line)` cho `anh, nut, kiem, thoat` (và `chon` khi GUI); `errors`, `log_lines`,
  tĩnh `check_value(world, muc)` cho `kiem` (`mau, long_khi, phong, vo_so, ky_nang, vi_tri, so_quai, so_dan, trang_thai`; `man_hinh, tien,
  trum_pha` do main.gd trả).
- **`DemoPilot`** (`scripts/run/demo_pilot.gd`): người lái tất định đơn giản (sinh bản ghi, đo hiệu năng) — không phải bot cân bằng;
  `DemoPilot.drive(world, source, max_steps, recorder = null) -> int` dùng được với mọi InputSource (bot của luồng C cũng vậy);
  `DemoPilot.generate(seed, giây, bat_tu, rules = null) -> Dictionary` sinh bản ghi có `tao_boi` (phat_lai.gd --tao / --ghi-lai).

## 6. Chạy lượt (`scripts/run/`)

- **`RunController`** (`Node`, gắn ở gốc `run.tscn`): `start_new(header, rules = null)`, `resume(snapshot, rules = null)`, `advance(delta) -> int`
  (gọi trong `_process`), `submit_decision(kind, value) -> bool`, `hitstop(giây)` (trần 100 ms/giây), `slow_motion(scale, giây)`,
  `set_paused(bool)`, `interpolation_alpha()` (nội suy vẽ); thuộc tính `world, recorder, touch, keyboard, override_source` (ScriptInput/BotInput),
  `speed` (`--toc`), `save_enabled`, `record_to_disk`. Tín hiệu: `events_emitted(events)`, `decision_requested(kind, options)`,
  `run_finished(result, record)`. Tự lưu đầu phòng (`room_started`), lúc chết (`player_died`, `cho_hoi_sinh = true`), sau hồi sinh
  (`player_revived`: `cho_hoi_sinh = false`, `hoi_sinh_tra_phi_da_dung = true`, vẫn trạng thái đầu phòng), xóa khi hết lượt; hết lượt
  ghi `user://phat_lai/<thời điểm>.json` (lượt `resume` có `dau_phong` → phát lại được).
- **`RunRecorder`**: `begin(header, start_snapshot = {})`, `record_input(step, frame)` (chỉ ghi khi đổi), `record_decision(d)`, `finish(world) -> Dictionary`,
  tĩnh `save_json(rec, path)`, `load_json(path)`, `header_of(rec)`, `replay(rec, rules = null, max_step = -1) -> {hash, world, errors, ok}`
  (áp mọi quyết định đúng bước, kể cả `quit` lúc đang chơi; `phien_ban_luat` ≠ `RunState.RULES_VERSION` là lỗi; có `dau_phong` thì `World.restore`);
  lớp `RunRecorder.RecordedInput`.
- **`SaveIO`** (khung tối thiểu, chủ: luồng F): `save_run(snapshot)`, `load_run()`, `has_run()`, `clear_run()`, `write_text_safe(path, text)`, `base_dir`.

## 7. Định dạng bản phát lại (`tests/phat_lai/*.json`, `user://phat_lai/`)

```json
{ "phien_ban_luat": 1, "seed": "20261018", "chuong": 1, "do_kho": "thuong", "thu_thach": null,
  "cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": false},
  "ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1}, "ky_nang_mo": []},
  "vu_khi_chon": "lao_dong", "go_loi": {"bat_tu": true},
  "dau_phong": "<var_to_str trạng thái đầu phòng>",      // chỉ lượt tiếp tục từ bản lưu
  "tao_boi": {"cong_cu": "DemoPilot", "seed": "20261018", "giay": 150.0, "bat_tu": true},  // chỉ bản ghi sinh bằng --tao
  "input": [[step, mx, my, ult], ...],
  "decisions": [[step, "reroll", "free"], [step, "card", 1], ...],
  "so_buoc": 9000, "bam_cuoi": "<sha256>" }
```
`mx, my` = `move × 256` (số nguyên → JSON không làm sai số). Định dạng đầy đủ: docs/07 §7.
`input`/`decisions` theo **bước tuyệt đối** → đổi luật/AI/dữ liệu/sơ đồ là đổi diễn biến. Sau khi đổi có chủ ý: tăng `RunState.RULES_VERSION` (nếu đổi
luật), rồi `tools/phat_lai.gd -- --ghi-lai` — bản ghi có `tao_boi` được **sinh lại** bằng DemoPilot từ đúng tham số đó; bản không có `tao_boi`
(lượt thật) chỉ được chép băm mới khi phát lại vẫn không lỗi.
