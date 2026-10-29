# API lõi mô phỏng — Lạc Long Quân: Trừ Yêu

Hợp đồng công khai của luồng A (docs/08 §2) cho các luồng sau. Kiến trúc: docs/07 §3; số liệu: docs/02. Cập nhật lần cuối: **M1**, 18/10/2026
(M1 thêm: §8 Long Khí + Hóa Rồng, §9 Chain + trùm, §10 Miếu + Thần khí, §11 vỏ sò, §12 trạng thái, §13 rút thẻ, §14 số liệu mặc định;
**19/10 — Khắc gỗ HD + thiết kế màn mới:** §15 trường dòng `NavField`, §16 vật tương tác `Props` + tự ngắm vật thể, ký tự lưới mới, sự kiện `prop_*`/`tide_changed`/`clam_*`;
**20/10 — M2:** §17 Chợ, §18 Mặt Trống + Lò Đúc, §19 phòng 0 hướng dẫn, §20 chương 20 phòng + lưu/tiếp tục; §8 chỗ đáp Hóa Rồng an toàn mọi phòng; `RULES_VERSION` 4).
Đổi chữ ký nào dưới đây thì sửa file này **và** ghi vào `bao-cao/giao-viec.md`.

Quy ước chung
- `src/core/` thuần: `RefCounted`, không Node, không `Time`/`OS`/RNG toàn cục. Mọi số cân bằng đọc từ `data/` qua `RulesData`
  (số chưa có trong data thì code dùng **mặc định = số tài liệu**, bảng §14 — chủ file data thêm khóa thì số trong data thắng).
- Tọa độ mô phỏng là **px tính từ góc trên trái của phòng** (phòng 16 × 26 ô = 256 × 416 px). View cộng độ lệch đặt phòng trên màn
  (05 §1: phòng giữa ngang, mép trên ở y = 40 trên khung 270 × 480 → lệch (7, 40)).
- `Player.pos` là **tâm hitbox** (cả hitbox đạn r = 4 và va tường r = 5). Sprite 24 × 24 vẽ sao cho điểm (12, 14) của khung trùng `pos` (ghi chú luồng D).
- 1 bước = `World.DT` = 1/60 s. Thời gian trong lõi tính bằng số bước (`World.steps(giây)`) hoặc giây × `World.DT`.
- `RunState.RULES_VERSION` = **4** (M2: chương 20 phòng, Chợ, Mặt Trống + Lò Đúc, Hành Trang, Long Mạch, chỗ đáp an toàn + 0,5 s bất tử sau đáp, phòng 0,
  lọc `cap`/`khuon`). Đổi luật có chủ ý → tăng số này + `tools/phat_lai.gd -- --ghi-lai` (§7).
- **Hiển thị HD** (06 §0.3, 07 §4): `project.godot` scale `fractional`, lọc Linear + mipmap, tắt snap 2D. Lõi không đổi đơn vị: 270 × 480 logic, phòng 16 × 26 ô;
  view nhân texture ×4 (ô 16 px logic = 64 px texture) bằng `scale`, không đổi tọa độ mô phỏng.

## 1. World (`src/core/world.gd`)

| Thành phần | Ý nghĩa |
|---|---|
| `start(header: Dictionary, rules: RulesData = null)` | Lượt mới. `header` = `RunState.to_header()` hoặc tiêu đề bản phát lại (§7) |
| `restore(snapshot: Dictionary, rules = null)` | Tiếp tục từ trạng thái đầu phòng (`room_snapshot`). `cho_hoi_sinh = true` → vào thẳng chờ `revive` (hết quyền → `OVER`) |
| `step(f: InputFrame) -> Array[Dictionary]` | Tiến 1 bước, trả sự kiện (§3). Không làm gì khi `is_awaiting()` / `is_over()` |
| `apply_decision(d: RunDecision) -> bool` | Áp quyết định khi đang chờ; sai thì false + `last_error` (`strict = true` thì `push_error`) |
| `take_events() -> Array[Dictionary]` | Lấy sự kiện đọng (do `start/restore/apply_decision` sinh) |
| `is_awaiting()`, `awaiting_kind`, `awaiting_options` | Đang chờ quyết định: `"card"` (options: `PackedStringArray` id thẻ — 3, Bốn Phương 4 sau trùm phụ, Chợ 2; có thể có `"tr_hoi_15"`), `"shrine"` (options `["heal"]` hoặc `["heal", <id Thần khí>]`), `"revive"` (options `["ad","gem","no"]`), **M2:** `"market"` (options = id món chưa mua + `"leave"`, §17), `"start_bonus"` (options = id kỹ năng Hành Trang, §18) |
| `is_over()`, `result` | `"thang"` / `"thua"` / `"bo"` |
| `is_room_pending() -> bool` | Chưa dựng phòng (lưới trống): lượt nạp từ bản lưu lúc chờ hồi sinh (view vẽ "nước dâng") **hoặc** đầu lượt đang chọn Hành Trang (M2) |
| **M2:** `World.prefetch(rules, force = false) -> int` (tĩnh), `World.is_skill_effects_prefetched()` | Biên dịch nền `skill_effects.gd` + mọi AI quái/trùm (EnemyAI.prefetch). **Phải gọi TRƯỚC lượt** (Làng / khởi động / chọn chương hiện lên, qua `RunController.prefetch_core()` — có chốt headless), ≥ vài khung trước `start_new` / `resume`: khi đó `World.start` nhận script từ luồng phụ thay vì biên dịch trên luồng chính. RunController gọi lại sau `start` chỉ để nạp nền AI phòng sau. Nạp nền lỗi → `start` nạp đồng bộ (không bao giờ chạy thiếu kỹ năng) |
| **M2:** `pending_events()`, `pull_player(motion)`, `begin_decision_with(kind, options, extra)`, `end_decision()`, `offer_market_cards()`, `offer_fixed_cards(ids)` | Sự kiện đã sinh trong bước (chỉ đọc); đẩy người chơi có va tường (AI trùm hút, không tác dụng khi rồng/chết); mở/đóng chờ quyết định (Market, Tutorial); thẻ Chợ / thẻ cố định phòng 0 |
| `get_boss() -> Enemy`, `boss_uid` | Trùm / trùm phụ của phòng (null / 0 nếu không có) — HUD thanh máu trùm |
| `has_relic(id)`, `gain_relic(id) -> bool` | Thần khí (§10) |
| `state_hash() -> String` | SHA-256 hex của mọi trạng thái ảnh hưởng luật (dạng chuẩn: khóa Dictionary đã xếp, float nguyên → int) |
| `room_snapshot: Dictionary` | Trạng thái đầu phòng gần nhất (`RunState.to_dict()` + `cho_hoi_sinh`). SaveIO ghi bằng `var_to_str` |
| `step_index`, `room_serial`, `phase` (`World.Phase.PLAYING / AWAITING_DECISION / OVER`) | |
| Dữ liệu đọc cho view/bot | `player: Player`, `enemies: Array[Enemy]`, `player_bullets`, `enemy_bullets: BulletManager`, `telegraphs: Array[Telegraph]`, `pickups: Pickups`, `grid: Grid`, `room: RoomRunner`, `state: RunState`, `skills: Skills`, `rules: RulesData`, `rng: RngStreams`, **`props: Props`** (§16), **`nav: NavField`** (§15) |
| `select_aim(from) -> World.Aim` | Tự ngắm **có vật thể** (Player dùng, §16): `Aim {enemy, cell, point, is_prop()}` — vò dầu ưu tiên → quái có đường bắn → vật thể trong 120 px → quái gần nhất; null nếu không có gì. `select_target(from)` giữ nguyên (chỉ quái — bot, DemoPilot) |

**Hàm cho AI quái / trùm (luồng B) và kỹ năng (luồng C)** — chỉ gọi từ trong `step()` (móc AI, SkillEffects):

| Hàm | Ghi chú |
|---|---|
| `spawn_enemy_bullet(pos, vel, r, dmg, kind_id = 0, flags = 0, owner_uid = 0, attack_id = "") -> int` | `dmg` = `enemy.bullet_damage` (quái thường, đã nhân phòng/độ khó/Tinh Anh) hoặc `don.st × Spawner.boss_damage_scale(world)` (trùm). `owner_uid` + `attack_id` → `player_hit.owner_kind/.attack` ("Bị hạ bởi", 05 §4.8). -1 nếu chạm trần đạn chương |
| `enemy_bullet_speed(base, is_boss = false) -> float` | Nhân Ác Mộng + trần 110/140 (Ác Mộng 130/160) |
| `add_telegraph(t: Telegraph) -> Telegraph` | Phát `telegraph_started`; tự xóa khi hết giờ hoặc chủ chết |
| `add_enemy(e: Enemy)` | Thêm quái (gọi `ai.setup`); tạo bằng `Spawner.make_enemy(world, kind, pos, elite, minion)` — quái do trùm gọi: `minion = true` |
| `damage_enemy(e, raw, crit, source, at, part = -1, knock = Vector2.ZERO) -> Damage.Hit` | `raw` đã đủ hệ số. Trừ máu, `enemy_hit`, `ai.on_damaged`, `skill_effects.on_hit`, qua ngưỡng pha → `change_boss_phase`, chết → `kill_enemy`. null nếu quái đang hiện / bất tử (`invuln_steps`) |
| `damage_enemy_other(e, coef, can_crit, source, at, part = -1) -> Damage.Hit` | **Đòn không phải vũ khí** (02 §11 bảng): `ATK × coef × C × T × M × V`. Hộ vệ / Mưa Bạc / sóng Trống Đồng: `can_crit = true`; Hóa Rồng, Cháy, Độc, vùng: false. `source` = id kỹ năng (âm thanh khớp theo chuỗi này) |
| `change_boss_phase(e)` | Sang pha kế: bất tử 1,5 s (`trum.bat_tu_chuyen_pha`), xóa đạn địch + báo trước của trùm, `phase_changed`, `ai.on_phase_changed`. World tự gọi khi máu qua `nguong_pha` |
| `kill_enemy(e)`, `vanish_enemy(e)` | Hạ (rơi vỏ sò, Long Khí Tinh Anh, `on_kill`) / tan không tính hạ (quái phụ khi trùm chết) |
| `damage_player(raw, source, at, owner_uid = 0, attack_id = "") -> bool` | `raw` đã nhân phòng/độ khó/Tinh Anh; `on_damaged` (khiên/né → `player_dodged`), Σ%giảm (trần 60%), bất tử 0,6 s, `player_hit`, chết |
| `heal_player(amount: int)` | |
| `fire_extra_bullets(shots: Array[Dictionary]) -> int` | Bắn thêm đạn ta ngoài đòn chính (Liên Xạ, mảnh Giáp Đồng): khóa như `volley` + `pos` (gốc) |
| `drop_shells(at, base)`, `attract_pickups()`, `shell_mult()` | Vỏ sò (§11) |
| `select_target(from) -> Enemy` | Tự ngắm 02 §2.2 (gần nhất có đường bắn, không thì gần nhất; bỏ quái đang hiện / `targetable = false`; trùm ghép mảnh theo `aim_point_from`) |
| `find_enemy(uid)`, `alive_enemy_count(include_minions)`, `has_live_enemies()`, `clear_enemy_bullets(reason = "")`, `alloc_uid()`, `push_event(type, fields)` | |
| `World.steps(seconds) -> int` (tĩnh) | Giây → số bước (làm tròn) |

**Móc SkillEffects (luồng C)**: World tự nạp `res://src/core/skill_effects.gd` nếu có và gọi các hàm (đều tùy chọn, có thì gọi):

| Móc | Khi nào / làm gì |
|---|---|
| `on_pick(w, id)` | Vừa lấy kỹ năng (cả Song Kỹ, cả `go_loi.ky_nang` lúc bắt đầu) |
| `on_relic(w, id)` | Vừa nhận Thần khí (Miếu, `go_loi.than_khi`) — §10 |
| `modify_stats(w, stats: Dictionary)` | Sửa `player.stats`; gọi lại sau mỗi lần lấy kỹ năng / nhận Thần khí / đầu lượt và khi tải lại. Đọc `w.skills`, `w.state.relics` |
| `on_fire(w, volley: Array[Dictionary])` | Đòn chính: mỗi phần tử `{dir, k, offset, kind?, pierce?, flags?, speed?, radius?, bounce?, bounce_k?, pierce_k?, pierce_min?}` — thêm tia / đổi K / nảy tường (`bounce` lần, ×`bounce_k`) / xuyên có giảm (×`pierce_k` mỗi lần, sàn `pierce_min` × lúc bắn) |
| `on_hit(w, hit: Damage.Hit, enemy)` | Sau mọi lần quái nhận sát thương (`hit.source`, `hit.part`, `hit.crit`) — gây trạng thái bằng `Status.apply_*` |
| `on_kill(w, enemy)` | Quái bị hạ (Nước Xoáy, Lửa Lan, Hút Nhựa) |
| `on_damaged(w, hit)` | Người chơi sắp nhận đòn: đặt `hit.blocked` (khiên) / `hit.dodged` (Thủy Độn) để chặn |
| `on_room_start(w)` | Sau khi dựng phòng + hiện đợt 1 (Chiêng Đồng choáng quái); `w.room.room_type` |
| `on_room_clear(w)` | Sạch phòng (Hồi Xuân, Ngọc Biển Đông); cả phòng trùm phụ — đọc `w.room.room_type` |
| `tick(w)` | Mỗi bước, sau va chạm (hộ vệ, Trống Đồng 6 s, Mưa Bạc 4 s) |
| `target_bonus(w, enemy, source) -> float` | Σ% của **M** (02 §11): Trảm Yêu +0,12, Rừng Ngập Mặn +0,25 (mục tiêu `is_rooted()`), Trảm Tinh... |
| `dot_mult(w, enemy, source) -> float` | **T** cho Cháy/Độc (Đuốc Rừng: 2 khi `burn_steps > 0 and poison_steps > 0`) |
| `hash_parts(w) -> Array` | Trạng thái riêng của SkillEffects (hẹn giờ hộ vệ...) — đưa vào `state_hash` (chỉ giá trị thuần). Trạng thái trong phòng nên đặt lại ở `on_room_start` |

Khóa `player.stats` (dẫn xuất ở `World._recompute_stats`, SkillEffects sửa): `atk_base, atk_flat, atk_pct, weapon_level, level_coef, w_dmg,
attack_speed, move_speed, crit_chance, crit_mult, crit_bonus, reduce_pct, reduce_cap, lk_mult, hb_bullet, hb_wall, invuln_after_hit, invuln_after_heavy, heavy_hit, near_pad,
bullet_speed, bullet_radius, bullet_pierce, bullet_kind, accel_time, stop_time, stand_steps, windup_steps, lk_max, lk_per_s, dragon_steps,
dragon_speed, dragon_invuln_steps`, **M1:** `dragon_segments, dragon_gap, dragon_radius, dragon_coef, dragon_tick_steps, dragon_wave_radius,
dragon_wave_coef, dragon_clear_radius, dragon_retarget, dragon_cluster_radius, dragon_auto_radius, dragon_auto_count, dragon_land_clear, knockback, shell_pct`,
**M2:** `crit_bonus_weapon` (chỉ đòn vũ khí — Lao Đồng cấp 5; C chuyển `cap5.chi_mang_them_st` sang khóa này), `lk_per_near` (Long Khí mỗi Né!, Nước Lách 3/4),
`dragon_land_clear_enemy` (40), `dragon_land_clear_head` (96), `dragon_land_open` (16), `dragon_land_invuln_steps` (30 = 0,5 s), `boss_dmg_pct` (Trảm Tinh — lõi cộng vào M
khi mục tiêu là trùm), `twin_mult` (Ngũ Hành 1,25 — **luồng C nhân sát thương / thời gian Song Kỹ với số này**), `first_hit_reduce` (Rùa Che), `low_hp_ratio`,
`low_hp_atk_pct`, `low_hp_move_pct` (Long Huyết — Player tự áp). Mặt Trống áp TRƯỚC `SkillEffects.modify_stats` (§18).
**Story 005 (Rìu Xéo, chỉ có khi cầm vũ khí `dan.loai = "riu"`):** `axe_range` (px bay ra: `dan.tam` + `cap3.tam_them` từ cấp 3), `axe_hop`
(cấp 5: bán kính nảy `cap5.nay_ban_kinh`, 0 = tắt), `axe_range_per_bounce_stack` (Nảy Tường → +16 px tầm mỗi chồng), `axe_pierce_bonus` (Xuyên Giáp →
+15% sát thương), `axe_catch` (bán kính bắt rìu về tay), `axe_life` (giây bay tối đa); `bullet_pierce` = 0 (rìu xuyên theo luật riêng). Xem §21.
`World.damage_player`: bất tử sau trúng = `invuln_after_hit` (0,6 s); `hit.amount ≥ heavy_hit` (15) → `invuln_after_heavy` (1,0 s).
Ví dụ: Hơi Rồng `stats.lk_mult += 0.3; stats.dragon_steps += World.steps(0.5)` mỗi lần; Lông Chim Lạc `lk_mult += 0.5, move_speed *= ...`;
Ngọc Biển Đông `shell_pct += 0.2`.

Thứ tự trong một bước: người chơi (di chuyển → tự đánh → Long Khí → Hóa Rồng / tự Hóa Rồng) → AI quái (theo thứ tự mảng; quái đang hiện chỉ đếm lùi;
mỗi quái: bất tử đếm lùi → `Status.tick` (Cháy/Độc) → bỏ AI nếu Choáng → `ai.tick` → kéo `chain` theo `pos`) → tách quái → báo trước →
đạn di chuyển → đạn ta × quái (nảy tường, xuyên) → đạn địch × người chơi (+ "Né!") → chạm thân (cả từng đốt chuỗi) → gai → gỡ quái chết →
vỏ sò (bay / nhặt) → `skill_effects.tick` → phòng (đợt 2, sạch phòng, Miếu, trùm chết, mời thẻ, cửa) → `step_index += 1` → chuyển phòng nếu chạm cửa.

## 2. Người chơi, quái, đạn

- **`Player`**: `pos, vel, facing, state` (`Player.State.STANDING / MOVING / WINDUP / ATTACKING / DRAGON / DEAD`, `state_name()`), **M2:** `shield_hits` (Trống Hộ Mệnh),
  `room_hit_taken` (Rùa Che), `is_low_hp()` (Long Huyết); `hp, hp_max,
  long_khi, invuln_steps` (nhấp nháy khi > 0), `cooldown, windup_steps, target_uid, shots_fired, stats`. `is_vulnerable()`, `attack_value()`,
  `add_long_khi(world, amount)`. Hóa Rồng: `dragon_steps` (còn lại), **`dragon_chain: Chain`** (4 đốt, đốt 0 = đầu = `pos`, null khi không hóa —
  view vẽ thân rồng từ `dragon_chain.pos[i]`), `dragon_hits {uid: bước}`, `dragon_goal / dragon_has_goal` (tự lái). Chi tiết §8.
- **`Enemy`**: `uid, kind, row` (hàng quai.json / trum/<id>.json), `pos, vel, facing, radius, hp, hp_max, contact_damage, bullet_damage, speed,
  flying, elite, minion, boss, sub_boss, alive, spawn_steps` (> 0 = đang hiện vòng sáng), `contact_enabled, targetable` (false = lặn/ẩn: không bị
  chọn, đạn đi xuyên), **`contact_attack`** (id đòn của chạm thân cho "Bị hạ bởi", mặc định `"cham"`; Cá Kiếm đặt `"huc"` lúc húc rồi trả lại),
  **`terrain_mult`** (hệ số tốc theo ô đang đứng — lưới 0,6; World đặt mỗi bước trước AI; `speed_mult()` đã nhân), `anim` (gợi ý view: `idle/walk/windup/attack/stun`), `hit_flash_steps` (chớp trắng; không bật với Cháy/Độc), `vars` (trạng
  thái AI — **chỉ giá trị thuần**; có trong `state_hash`), `ai: Array[EnemyAI]`, `group` (bầy), **trùm:** `phase` (1..), `phase_thresholds`,
  `invuln_steps`, `chain: Chain` (null = một thân tròn), `last_hit_part`; **M2:** `weak_open` / `weak_part` (điểm yếu đang mở: tự ngắm ưu tiên mảnh đó khi có đường
  bắn — 02 §2.2; AI trùm đặt, tùy chọn), `hp_floor` (máu không xuống dưới — phòng 0); **trạng thái** §12. Hàm: `is_active()`, `is_targetable()`,
  `aim_point()` (thân / mảnh chính), `aim_point_from(grid, from)` (02 §2.2), `overlap(p, r) -> int` (-1 / 0 / chỉ số mảnh), `part_pos(i)`,
  `part_factor(i)`, `speed_mult()`, `tempo_mult()`, `is_stunned()`, `is_rooted()`, `move(world, motion)` (có va tường; Trói/Choáng thì không dời),
  `move_toward_point(world, target, px_per_s)`.
- **`EnemyAI`** (`src/core/enemy_ai.gd`) — luồng B viết `src/core/ai/<kiểu>.gd` / `src/core/boss/<id>.gd` `extends EnemyAI` và ghi đè:
  `setup(enemy, world)`, `tick(enemy, world)` (mỗi bước khi đã hiện xong, không Choáng), `on_damaged(enemy, world, hit)`, `on_death(enemy, world)`,
  `on_phase_changed(enemy, world, phase)` (trùm), **M2 tùy chọn:** `landing_unsafe(enemy, world, q: Vector2) -> bool` (trùm: điểm `q` nằm trong vùng đòn sắp tới
  không có Telegraph — chỗ đáp Hóa Rồng tránh, §8), `damage_factor(enemy, world, hit_pos) -> float` (hệ số V; `enemy.last_hit_part` = mảnh vừa trúng),
  `blocks_bullet(enemy, world, pos, vel, flags) -> bool` (khiên), `on_contact_hit(enemy, world)` (chạm thân tự động của `World._contact_damage`
  vừa trúng người chơi — Ốc Mượn Hồn / Ốc Con dùng để tắt chạm 0,8 s + lùi lại, `AIKit.ContactRecoil`), tùy chọn `hash_parts() -> Array`. `params` = `tham_so_ai` của quái (trùm: cả hàng
  `trum/<id>.json`). Nạp: `EnemyAI.create(kiểu, params)` / `EnemyAI.create_boss(id, params)`; chưa có file thì lớp nền (đứng yên).
  `EnemyAI.prefetch(rules) -> int`: xin nạp nền (`ResourceLoader.load_threaded_request`) mọi script AI quái + trùm của data; `create*` lấy kết quả
  (`load_threaded_get`). `RunController` gọi khi có hình (bỏ qua dưới headless) — tránh biên dịch script trên luồng chính lúc vào phòng (Pixel 3: phòng 10).
  `ai` có thể là mảng (`["bay", "ban_toa"]`). RNG duy nhất được dùng: `world.rng.ai`.
  **Story 005 (chương 2):** `AmbushAI` (`ai/don_tho.gd`, Ma Trơi `kieu = "dich_chuyen"`): `mode` (`Mode.HIEN/MO/AN`), `timer`, `is_hidden()`, `pick_spot(enemy, world)`
  — lúc AN đặt `targetable = false`, `contact_enabled = false`, `anim = "an"` (view: không vẽ thân, chỉ vòng xanh `Telegraph.ring` soft sát thương 0 ở chỗ sắp hiện);
  `FlyAI` (`ai/bay.gd`) thêm `kieu_bay = "ve_phia"` (Dơi Đêm): `bat_lui` px bật lùi khi trúng đòn (trừ Cháy/Độc), `hoi_cham` → `AIKit.ContactRecoil` và bật ra sau
  2 bước chồng lên người chơi mà chạm không ăn; `ShooterAI` thêm **bóng giả** (Hồ Ly, bật khi `bong_chu_ky` > 0): `shadow_timer`, bóng là Enemy cùng `kind`
  `vars.bong_gia = true`, `vars.chu = uid` bản thật, `minion`, máu 1, không chạm, không bắn; trúng đòn thì không chết mà tan 0,2 s (`targetable = false`,
  sự kiện `enemy_action "bong_tan"`) + nổ 3 viên lửa cáo; tạo bóng phát `enemy_action "tao_bong"`; `ShellAI` (`ai/khien.gd`) thêm **Yêu Binh** (bật khi
  `cung_khien` > 0): `shield_dir`, `in_shield(enemy, at)`, `shield_lowered()` (giơ giáo + `ha_khien_sau_dam` sau cú đâm; `vars.ha_khien` cho view),
  `blocks_bullet` chặn đạn trúng thân trong cung khiên trừ cờ `F_XUYEN_GIAP | F_AXE | F_HOMING | F_BOUNCE` (sự kiện `enemy_action "chan_khien"`),
  `Mode.DAM` (vạch đỏ hb + `dai_giao`, `spear_hits(enemy, p, hb)`, `enemy_action "gio_giao"` / `"dam_giao"`). Mọi nhánh mới chỉ bật theo khóa dữ liệu
  của quái chương 2 — Tôm Binh / Sứa Lửa / Cua Đá không đổi RNG, trạng thái hay băm (bản phát lại chương 1 khớp).
  `ShooterAI` (`ai/ban_thang.gd`, luồng B): `mode` (`Mode.MOVE/AIM/FIRE`), `timer`, `aim_dir`, `muzzle`; `AIKit` (`ai/ai_kit.gd`) hàm dùng chung — dẫn đường qua `world.nav` (§15): `nav_dir`, `chase_step(…, force_flow, rush)`, `shoot_spot_dir`; `move_circle_fast`, `move_first_free`; `clear_spot_cache()` bỏ đệm ô bắn của `shoot_spot_dir` (dẫn xuất, không vào băm).
- **`BulletManager`**: mảng rời, đạn sống ở `[0, count)`: `pos, vel, radius, damage` (float64), `age, flags, kind, pierce, ids, hit_lists`,
  **M1:** `owner, tag` (đạn địch: uid quái bắn, chỉ số id đòn trong `world.attack_ids`), `bounces, bounce_k, pierce_k, pierce_min, base_damage` (đạn ta).
  View: `for i in bm.count: pos[i], kind[i], radius[i]` → MultiMesh. Đạn địch `kind`: 0 = loại A (hồng), 1 = loại B (xanh chanh).
  Đạn ta `kind` = `dan.hinh` của vũ khí. Cờ: `F_NEAR, F_NEAR_DONE, F_HOMING` (M2+), `F_BOUNCE`; story 005 Rìu: `F_AXE` (bit 4), `F_AXE_BACK`
  (bit 10, đang về), `F_AXE_HOP` (bit 11, đang nảy — uid đích ở `owner`), `F_AXE_HOPPED` (bit 12); bit 5–8 của luồng C. Trần: ta 160, địch 256 (`World.*_BULLET_CAP`).
- **`Telegraph`**: `uid, kind` (`"vong"`, `"vach"`, `"quat"`, `"dai"`), `pos, dir, radius, length, width, angle, time_total, time_left,
  owner_uid, damage, soft`, `progress()`, **M2:** `contains(p, margin = 0) -> bool` (điểm trong vùng báo trước — chỗ đáp, bot). Tạo: `Telegraph.ring(pos, r, giây, owner, dmg)`, `Telegraph.line(pos, dir, dài, rộng, giây, owner, dmg)`,
  **`Telegraph.fan(pos, dir, nửa_góc, bán_kính, giây, owner, dmg)`** (`angle` = nửa góc, `length = radius`; AI quái dùng trực tiếp),
  **`Telegraph.band(tâm, trục, dài, rộng, giây, owner, dmg)`**. Vòng đỏ vò dầu: `ring`, `owner_uid = 0`, `damage = 14`.
  Báo trước của trùm **không** đặt `soft` (soft = vạch ngắm mờ, âm thanh im).
- **`Grid`**: `Grid.TILE = 16, W = 16, H = 26`; loại ô `Grid.FLOOR, WALL, DEEP, SHALLOW, SPIKE, DOOR, FORGE, DRUM, SHRINE, MARKET`, **thêm cuối:
  `CRATE` (`o`), `OIL_JAR` (`x`), `STAKE` (`|`), `NET` (`n`), `TIDE` (`t`), `CLAM` (`z`)**; `TILE_NAMES` (tên theo enum: `vo, vo_dau, coc, luoi, trieu, so`...);
  **`version`** (tăng khi chặn/chi phí ô đổi: `set_tile`, `door_open`, `tide_wet`), **`tide_wet`** (bãi triều đang dâng), **`prop_cells`** (`o x z` lúc dựng),
  **`tide_cells`**, `is_prop(c)`, `is_shallow(c)` (`,` hoặc `t` đang dâng), `walk_cost(c, flying, chậm = 2, gai = 6)` (0 = chặn), `line_of_sight(a, b, ignore_end = false)`
  (`ignore_end`: ngắm chính một ô chặn đạn); ma trận chặn §16;
  `cells: PackedByteArray`, `door_open`, `player_start, spawn_ground, spawn_air, spawn_high, boss_points, door_cells`, **M1:** `shrine_cells`
  (`M`), `market_cells` (`C`), `forge_cells` (`L`), `drum_cells` (`T`), tĩnh `cells_center(list)`; điểm `b`/`B` giữa nước (4 ô kề là `~`/điểm) là
  ô `DEEP`. `tile(c)`, `set_tile(c, t)`, `blocks_walk(c, flying)`, `blocks_bullet(c)`, `line_of_sight(a, b)`, `move_circle(pos, motion, r, flying)`
  (đẩy ra theo pháp tuyến từ điểm gần nhất: trượt dọc tường và quanh góc ô; bước ≤ 4 px qua ô trống → đúng `pos + motion`), `circle_blocked(pos, r, flying)`,
  `find_path(from, to, flying)` (BFS, cho bot), tĩnh `cell_of(p)`, `cell_center(c)`, `from_rows(luoi)` (lỗi ở `errors`).
- **`Damage`** (tĩnh, 02 §11): `attack(atk_goc, phang, pct, cap_vu_khi, he_so_cap)`, `weapon_hit_raw(atk, W, K, C, M_sum, V)`,
  `other_hit_raw(atk, he_so, C, T, M_sum, V)`, `crit_factor(crit, goc, bonus)`, `to_player(st, D, E, giam, tran) -> int`,
  `enemy_hp_at / enemy_damage_at(goc, phong, he_so)`, `finalize(raw) -> int` (làm tròn, ≥ 1), `roll_crit(rng, ti_le)`; lớp `Damage.Hit`
  (`amount, raw, crit, source, target_uid, pos, blocked, dodged, part`, **`flags`** = cờ viên đạn ta gây đòn — `BulletManager.flags`, 0 nếu không phải đạn;
  `World.damage_enemy(..., bullet_flags = 0)` nhận thêm tham số cuối này).
- **`Spawner`** (tĩnh): `budget(rules, r)`, `wave_budgets`, `allowed_kinds(rules, chuong, so_do, phong = 0)` (lọc `quai_tu_phong` khi phong > 0),
  `plan_wave(rules, kinds, so_do, ngân_sách, rng, prior = {})` (`prior` = số mỗi loại đã rút ở các đợt trước của phòng → `gioi_han` tính **cả phòng**), `elite_rate`, `difficulty_mults`, `make_enemy`, **`make_boss(world, id, pos, is_sub) -> Enemy`** (null nếu chưa có data),
  **`boss_damage_scale(world) -> float`** (độ khó × lượt đầu, không nhân phòng), `pick_point`, `spawn_wave`, `spawn_unit` (bầy: chung `group`).
- **`RoomRunner`**: `room_type` (`chien_dau / tinh_anh / mieu / phu / trum / cho / huong_dan`), `map_id, room_row, waves_total, wave_index, cleared, card_taken,
  card_min_tier, placeholder` (true = loại lạ, hoặc phòng trùm chưa có `assets/data/trum/<id>.json` → chạy như phòng chiến đấu; phòng `trum` tạm: sạch phòng là thắng),
  **M2:** `card_context` (`""` / `"market"` / `"co_dinh"`), `card_count`, Chợ `market_pos, market_opened, market_done, market_relic` (§17), `tutorial: Tutorial` (§19),
  `is_market_room()`, `is_tutorial_room()`, `market_in_reach(w)`, tĩnh `market_radius(w)`, `player_at_door(w)`; `last_kill_pos`, **`wave_counts`**
  (số mỗi loại đã rút trong phòng), Miếu:
  `shrine_pos, shrine_used`; trùm: `boss_id, boss_uid, end_delay_steps`. Hàm: `goal_point(world) -> Vector2` (bàn thờ khi Miếu chưa dâng hương /
  giữa cửa khi cửa mở / `Vector2.INF` khi đang đánh — **bot và DemoPilot đi tới đây**), `is_boss_room()`, `is_shrine_room()`; tĩnh
  `pick_map(rules, state, rng)` (phòng 1 = `so_do_phong_1`, còn lại ưu tiên sơ đồ không có trong 8 sơ đồ chiến đấu gần nhất, không được thì không
  trùng 5 gần nhất, không nữa thì cả bể — `RECENT_LIMIT` 8, `RECENT_TIERS` [8, 5, 0]; chỉ phòng chiến đấu vào `recent_maps`;
  lọc trước theo `chuong.yeu_to_tu_phong` nếu có, **M2:** rồi `cap ≤ chuong.cap_toi_da_theo_phong[r − 1]` (0 = không lọc), rồi khác `khuon` với phòng chiến đấu
  liền trước khi `chuong.tranh_khuon_lien_ke` — mỗi lọc lọc hết thì bỏ; **M2:** `chuong.so_do_tu_phong` {sơ đồ: phòng sớm nhất} lọc cùng chỗ `yeu_to_tu_phong`;
  rút theo trọng số `chuong.trong_so_so_do` [{`phong` [đầu, cuối], `cap`?, `so_do`? (id / mảng), `nhan`}] — luật khớp nhân dồn, mọi trọng số bằng nhau thì
  rút đều như M1 (cùng một `randi_range`), cùng luồng `map` — `map_weights(rules, ch, r, choices)`), `map_unlocked(rules, id, yeu_to_tu_phong, phong)`,
  `room_type_of(rules, state)`, `fallback_rows(kind)` (sơ đồ dự phòng khi thiếu `so_do_mieu/phu/trum`). Luồng phòng: §8–§11.
- **`Skills`**: `stacks {id: n}` (cả Song Kỹ), `add/count/has`; tĩnh `pool(rules, owned, unlocked)` (bỏ `trong_so` ≤ 0),
  `draw_offer(rules, owned, unlocked, rng, n = 3, opts = {})` (**M2** `opts.tier_only` = `"thuong"`/`"quy"`: mọi ô đúng bậc, không rút bậc — Chợ, Hành Trang), `tier_of(rules, id)`, `element_of`, `eligible_twins(rules, owned)`,
  `completes_twin(rules, owned, id) -> String`, `tier_rates(rules, than_bonus)`. Chi tiết §13.
- **`RngStreams`**: luồng `map, spawn, cards, combat, ai, fx`; `get_state()/set_state()`; `derive_seed(seed, salt)`.
- **`RunState`**: tiêu đề + tiến trình lượt; `to_header()` / `from_header()` (bản phát lại, seed chuỗi), `to_dict()` / `from_dict()` (lưu đầu phòng,
  khóa tiếng Việt: `seed, chuong, do_kho, thu_thach, cai_dat_luat, ho_so, vu_khi_chon, go_loi, phong, ky_nang, than_khi, mau, mau_toi_da,
  long_khi, long_khi_bit (bit IEEE-754 int64 của long_khi — `from_dict` ưu tiên khóa này; `RunState.float_bits/bits_float`), vo_so,
  vo_so_phan_nghin (vỏ sò × 1000, giữ phần lẻ hệ số), doi_the_mien_phi, doi_the_tra_phi_da_dung, doi_the_da_dung, hoi_sinh_tra_phi_da_dung,
  hoi_sinh_long_mach_da_dung, cho_da_mua, so_do_gan_day, rng, cho_hoi_sinh, buoc, so_don, phien_ban_luat`; **M2:** `doi_the_du_tru` (lượt dự trữ còn),
  `doi_the_du_tru_da_dung` (hồ sơ trừ khi hết lượt), `vo_so_da_tieu` (Chợ), `hanh_trang_xong`, `huong_dan_xong` — bản lưu cũ thiếu khóa: dự trữ 0, đã xong).
  Trường: `relics` (Thần khí), `shells`, `shells_milli`, `debug` (`go_loi`), **M2:** `rerolls_reserve`, `rerolls_reserve_used`, `shells_spent`, `start_bonus_done`,
  `tutorial_done`, `drum_level(id)`, `has_tutorial()`. Hồ sơ của tiêu đề (`ho_so`) M2 đọc thêm `doi_the_du_tru` (int, rương thứ Năm — F đưa vào `Profile.run_profile()`).
- **`RulesData`**: `get_default()`, `load_dir(dir)`, **M2:** `drum` (id → hàng `mat_trong.json`, tùy chọn), `drum_meta`; `player, weapons, weapon_meta, enemies, skills, skill_order, skill_meta` (ky_nang.json ngoài
  danh sách: `ti_le_bac`), `twins, twin_order` (song_ky.json), `relics, relic_order` (than_khi.json), `economy` (kinh_te.json), `budget, chapters`,
  `chapter(n)`, `room(id)`, `has_room(id)` (không ghi lỗi), `room_ids()`, **`boss(id)`** (assets/data/trum/<id>.json, {} nếu chưa có), `p(path, mặc_định)` /
  `b(path, mặc_định)` / `econ(path, mặc_định)` / **`prop(path, mặc_định)`** (đọc `nguoi_choi` / `ngan_sach` / `kinh_te` / **`vat_the`** theo đường dẫn `"a/b"`),
  `props` (vat_the.json), `errors`. File tùy chọn thiếu (than_khi, song_ky, kinh_te, trum/<id>, vat_the) **không** là lỗi.

## 3. Sự kiện (`src/core/events.gd`)

Mỗi sự kiện: `{"type": <hằng>, ...trường}`. Luồng A giữ danh sách; thêm loại = thêm hằng + dòng ở đây. Bảng đầy đủ trường: chú thích trong `events.gd`.

| Hằng | `type` | Trường | Cảm giác đánh (02 §12) gợi ý cho F/E |
|---|---|---|---|
| `ROOM_STARTED` | `room_started` | `room, map_id, room_type, placeholder` | màn chuyển 0,3 s; nhạc theo `room_type` |
| `WAVE_SPAWNED` | `wave_spawned` | `wave, count` | |
| `ROOM_CLEARED` | `room_cleared` | `room, room_type` | "khoảnh khắc thở": nhạc −6 dB 2 s |
| `DOOR_OPENED` | `door_opened` | `cells`, `next_map` (sơ đồ phòng kế, đoán trên bản sao `rng.map` — không đổi diễn biến; "" = không biết / hết lát cắt), `next_boss` (id trùm / trùm phụ phòng kế, `RoomRunner.predict_next_boss`; "" = không có) | cửa đồng + chiêng; view nạp trước nền HD phòng kế + hình trùm (cửa phòng 9 → `thuong_luong`) |
| `ROOM_EXITED` | `room_exited` | `room` | |
| `RUN_ENDED` | `run_ended` | `result` (`thang/thua/bo/het_lat_cat` — `World.RESULT_SLICE`), `room` | `het_lat_cat`: hết lát cắt ở phòng `cai_dat_luat.het_sau` (UI "QUA PHÒNG N", nền = phòng vừa xong) |
| `DECISION_NEEDED` | `decision_needed` | `kind, options`; card: `tiers, twins, min_tier`; shrine: `heal_amount, relic` | 3 thẻ lật cách 0,08 s; viền theo `tiers` |
| `DECISION_APPLIED` | `decision_applied` | `kind, value` (+ `requested` khi World áp khác giá trị gửi) | Miếu: `"relic"` khi `awaiting_options` chỉ có `["heal"]` → `strict` từ chối; ngoài strict áp hồi máu + `push_warning`, `value = "heal"`, `requested = "relic"` |
| `SKILL_TAKEN` | `skill_taken` | `id, stacks, tier` | |
| `RELIC_GAINED` | `relic_gained` | `id` | |
| `SKILL_PROC` | `skill_proc` | `id, pos` (SkillEffects phát) | |
| `ATTACK_WINDUP` / `ATTACK_CANCELLED` / `ATTACK_FIRED` | `attack_*` | `target, dir, cell` (`target` = 0 và `cell` = ô khi ngắm vật thể) / `reason` (`move`, `no_target`, `dragon`) / `count, dir` | |
| `PLAYER_HIT` | `player_hit` | `amount, source` (`dan`, `cham:<kind>`, `gai`, id đòn), `pos, hp, owner_kind, attack` | rung 3 px 0,2 s, viền đỏ, rung máy 15 ms |
| `PLAYER_DODGED` | `player_dodged` | `source, how` (`dodge`/`block`), `pos` | "Độn!" |
| `PLAYER_HEALED` / `PLAYER_DIED` / `PLAYER_REVIVED` | `player_*` | `amount, hp` / `source` / `how` (RunController ghi lại bản lưu ở cả hai sự kiện) | |
| `NEAR_MISS` | `near_miss` | `pos` | "Né!" xanh ngọc |
| `LONG_KHI_FULL`, `ULTIMATE_DENIED` | | — | thanh nhấp / rung 0,15 s |
| `DRAGON_STARTED` / `DRAGON_ENDED` / `DRAGON_WAVE` | `dragon_*` | `pos, seconds` / `pos, wave, head, landed` / `pos, radius` | màn tối 30% 0,1 s, gầm, vệt nước; rung máy 30 ms |
| `ENEMY_SPAWN_STARTED` / `ENEMY_SPAWNED` | | `uid, kind, pos, elite, boss` / `uid` | |
| `ENEMY_HIT` | `enemy_hit` | `uid, amount, dealt, crit, pos, source, part, boss, knockback` (`amount` = số nổi; `dealt` = máu thật mất sau kẹp ngưỡng pha / không tính phần thừa khi chết — đo DPS trùm dùng `dealt`; cũng có ở `Damage.Hit.dealt`) | chớp trắng 2 khung (`hit_flash_steps`), số nổi; `crit` → số vàng ×1,5 + khựng 40 ms |
| `ENEMY_KILLED` | `enemy_killed` | `uid, kind, pos, elite, boss, sub_boss, minion` | khựng 60 ms (trần 100 ms/s — `RunController.hitstop`), 6–10 hạt; Tinh Anh / trùm phụ rung 2 px 0,15 s |
| `ENEMY_VANISHED` | `enemy_vanished` | `uid, kind, pos` | tan (không số, không hạt chết) |
| `STATUS_APPLIED` | `status_applied` | `uid, status` (`cham/chay/doc/troi/choang`), `seconds` | |
| `BOSS_APPEARED` / `BOSS_DEFEATED` | `boss_*` | `uid, kind, sub_boss, hp_max, thresholds` / `uid, kind, sub_boss, pos` | thanh máu trùm / chậm thời gian 0,25× 1,2 s, rung 4 px, 40 hạt, rung máy 40 ms |
| `ENEMY_DASH`, `ENEMY_ACTION`, `BOSS_ROAR` (AI phát) | | `uid, kind` / `uid, kind, action` / `uid` | |
| `TELEGRAPH_STARTED` | `telegraph_started` | `uid, kind, owner` | |
| `PHASE_CHANGED` | `phase_changed` | `uid, kind, phase, name` (khóa dịch tên pha), `invuln` | trùm chớp, rung 4 px, tên pha giữa màn (kèm `bullets_cleared`) |
| `BULLET_SPAWNED` / `BULLET_BLOCKED` / `BULLETS_CLEARED` | `bullet_*` | `side, count` / `side, pos, bounced?, cell, tile` (**M2** `cell` Vector2i ô chặn, `tile` loại ô `Grid.*`; vắng khi kỹ năng chặn — `by`) / `side, count, reason` | Phòng 0 "Đứng sau đá": chỉ ô trong phòng (không viền lưới) — `Tutorial.is_rock_block(ev)` |
| `PICKUP_SPAWNED` / `PICKUPS_ATTRACTED` / `PICKUP_COLLECTED` | `pickup*` | `id, kind, pos, amount` / `count, seconds` / `kind` (`"vo_so"`), `amount, count, pos, total` | |
| `PROP_HIT` | `prop_hit` | `cell, kind` (`vo`/`vo_dau`), `hp` (đòn còn lại), `side` (`player`/`enemy`) | vò rung, mảnh vụn nhỏ |
| `PROP_BROKEN` | `prop_broken` | `cell, kind` (`vo`/`vo_dau`/`luoi`), `pos, drop` (`vo_so`/`long_khi`/`""`), `amount` | vỡ sành / lưới rách |
| `PROP_IGNITED` | `prop_ignited` | `cell, pos, seconds` (0,6), `radius` (28) — kèm `telegraph_started` vòng đỏ `owner 0` | dầu bốc khói |
| `PROP_EXPLODED` | `prop_exploded` | `cell, pos, radius, hit_player, hits` | nổ lửa (đỏ son / nhũ vàng in, không bloom); rung 2 px |
| `TIDE_CHANGED` | `tide_changed` | `state` (`kho`/`bao_truoc`/`dang`), `seconds` (tới lần đổi kế; −1 = dừng sau sạch phòng) | `bao_truoc`: bọt trắng chạy dọc vạch triều 1,0 s |
| `CLAM_CHANGED` / `CLAM_PEARL` | `clam_*` | `state` (`khep`/`he`/`mo`) / `cell, pos, amount` (Long Khí) | sò hé / nhả ngọc |
| **M2** `MARKET_BOUGHT` | `market_bought` | `id, price, shells` (còn), `relic` (món Thần khí) | tiếng vỏ sò rơi, món mờ đi |
| **M2** `TUTORIAL_HINT` | `tutorial_hint` | `step` (`di/ban/vach_do/hoa_rong/ra_cua`), `hint` (khóa dịch dải chữ), `pause` (> 0: RunController đứng hình thật bấy nhiêu giây) | dải chữ + bàn tay động (05 §7.1) |

M2 thêm trường: `decision_needed` card `context, rerolls_free, reroll_paid_used, rerolls_used`; market `items [{id, price, bought, can_buy, relic}], shells`;
start_bonus `tiers, tier`. `player_dodged.how` thêm `"shield"` (Trống Hộ Mệnh, `left`) và `"rua_che"`. `player_revived.how` thêm `"long_mach"`.
`bullets_cleared.reason` thêm `"long_mach"`. Sắt nung Ngư Tinh: luồng B báo bằng `enemy_action` (`nhat_sat, nem_sat, sat_trung, sat_truot, lo_ren_bat`), không có sự kiện lõi riêng. Trùm cáo chương 2 (story 005, `src/core/boss/cao_chung.gd`, `cao_ba_duoi.gd`, `ho_tinh.gd`) báo bằng `enemy_action`: Cáo Ba Đuôi `gam, tu_lua, vo, choang, khoi, phan_than, gia_no, gia_tan, vong_lua`; Hồ Tinh `gam, tu_lua, gio_vuot, vuot, vo, khoi, hoa_nguoi {real, bong}, hien_hinh, goi_mua, mua_lua, tu_lua_tam, bao_lua, rung_duoi {duoi, pos}, hoi_mau {amount, pos}, dang_nuoc (HUD dải chữ), nuoc_dang {cot}, chim_nuoc` (lúc chết). Vồ phát thêm `enemy_dash`. Bản giả: quái phụ kind `<id trùm>_gia` (`cao_ba_duoi_gia`, `ho_tinh_gia`), `vars.gia = true`, `vars.chu` = uid trùm, máu 1, có `chain` như trùm. View đọc ở AI trùm: `hinh` (di / vo / tu_lua / choang / gio_vuot / nguoi), `tail_fire`, `fire_points(enemy)`, `tails_left`, `tails_hidden`, `decoys`; Hồ Tinh thêm `human`, `bar_marks()` (HUD vạch 9 đốt), `flood_cols`, `rain_rings`.

## 4. Quyết định (`src/core/run_decision.gd`)

`RunDecision.new(step, kind, value)`; `to_array()` / `from_array()` (`[step, kind, value]`). Hằng: `CARD, REROLL, SHRINE, MARKET, REVIVE, START_BONUS, QUIT`.
M1 nhận: `card` (0..n-1), `reroll` (`free` trước, rồi một lần `ad`/`gem`, tối đa 4/lượt; rút lại cùng luật — sau trùm phụ vẫn ≥ Quý), **`shrine`**
(`heal` | `relic` — chỉ có Thần khí khi `awaiting_options.size() == 2`; hết Thần khí thì `relic` = hồi máu), `revive` (`ad`/`gem`/`no`), `quit` (`abandon`, lúc nào cũng được).
**M2:** `market` (id món trong `awaiting_options` / `"leave"`, §17), `start_bonus` (0..n-1, §18). `reroll` `"free"` dùng lượt miễn phí trước rồi lượt dự trữ;
`ad`/`gem` chỉ khi hết cả hai; phòng 0 (`card_context "co_dinh"`) không đổi thẻ. UI không sửa World trực tiếp — gọi `RunController.submit_decision(kind, value)`
(quảng cáo: `RunController.request_ad(kind)` — §6).

## 5. Nhập liệu (`src/input/`)

- **`InputFrame`** `{move: Vector2 (≤ 1, lượng tử 1/256), ultimate: bool}`; `to_ints()` / `from_ints()`.
- **`InputSource`**: `next_frame(world) -> InputFrame` (đúng 1 lần trước mỗi `world.step`), `poll_decision(world) -> RunDecision`,
  `is_finished()`, tĩnh `merge(a, b)`.
- **`JoystickLogic`** (thuần): `configure(can_dieu_khien)`, `set_radius(r)`, `touch_down/move/up(id, pos, step)`, `cancel()`,
  `move_vector()`, `consume_double_tap()`, `make_frame()`; đọc cho view: `origin`, `knob`, `is_active()`, `radius`. Chạm đúp đúng 02 §2.3
  (gõ ≤ 150 ms + ≤ 6 px, cú hai trong 250 ms, ≤ 24 px, không kéo quá vùng chết giữa hai cú); World bỏ qua khi Long Khí chưa đầy (`ultimate_denied`).
- **`TouchInput`**: `handle_event(ev) -> bool`, `current_step`, `set_safe_top(px)`, `excluded_rects` (ô nút ≡), `joystick`, `is_excluded(p)`,
  `copy_filter_from(other)` (chép dải HUD + đệm + ô loại trừ).
- **`KeyboardInput`**: `handle_event(ev)` (chốt Space, 1/2/3), `next_frame`, `poll_decision` (1/2/3 → `card`; Miếu: 1 → `heal`, 2 → `relic`; M2 Chợ: món thứ N
  của `awaiting_options`; Hành Trang: thẻ N).
  Input map: `move_left/right/up/down`, `ultimate`, `pause` (Esc), `card_1..3`, `screenshot` (F12).
- **`ScriptInput`**: `ScriptInput.from_file(path, cfg)` / `.new(text, cfg)`; chạm đi qua `touch: TouchInput` riêng (lọc dải HUD 40 px + đệm,
  ô loại trừ — `RunController` chép bộ lọc từ `rc.touch` mỗi bước khi `override_source` là ScriptInput; chạm bị bỏ ghi một dòng `log_lines`) rồi vào
  `joystick`; `handle_decisions` (true: `chon N` tự tạo RunDecision — thẻ, hoặc Miếu `chon 1` hồi máu / `chon 2` Thần khí; false: phát
  `host_command`); tín hiệu `host_command(cmd, args, line)` cho `anh, nut, kiem, thoat` (và `chon` khi GUI); lệnh chờ `cho_the`, **`cho_mieu`**,
  `cho_phong`, **`cho_hoi_sinh`**, `cho_ket_qua`, **M2** `cho_vach` (tới khi một vạch báo trước mới hiện), `cho_huong_dan <bước>` (tới khi bước phòng 0 là `<bước>`, `-` = đã rời phòng 0) (hết giờ 120 s đếm cả lần hỏi khi World đứng chờ quyết định; đang chờ thẻ/Miếu/phòng mà người chơi
  chết → lỗi ngay), **`chon_hoi_sinh khong|qc|ngoc`** (revive `no`/`ad`/`gem`); **M2:** `cho_cho` (bảng Chợ), `cho_hanh_trang`, `mua <id>`, `roi_cho`,
  `doi_the` (reroll free), `chon N` ở Chợ (món thứ N của `awaiting_options`, cuối = Đi tiếp) / Hành Trang; `errors`, `log_lines`; **M1:** `hold()` / `release()` / `is_held()` (giữ kịch bản khi chụp ảnh, chờ chống chạm nhầm),
  `waiting_steps(world)`, `idle_advance(world, n)` (World đứng mà đang `cho GIAY` → trôi n bước theo thời gian thật) — **thay cho việc main.gd chạm
  `_wait_until`**; tĩnh `check_value(world, muc)` cho `kiem` (`mau, long_khi, phong, vo_so, ky_nang, vi_tri, so_quai, so_dan, trang_thai,
  than_khi, loai_phong, so_do, trum_mau, trum_pha, vat_pham, vat_the, vo_dau`, **M2** `huong_dan` (bước phòng 0 hoặc `-`), `huong_dan_ca` (bước 3b: `trung:N,qua:co|chua` — số cú húc Cá Kiếm đã trúng, đã được qua; `-` ngoài phòng 0), `cho` (`mo|da_roi|chua_ghe:<món đã mua>`),
  `doi_the` (`mien_phi:N du_tru:N tra_phi:co|chua da_dung:N`), `hoi_sinh` (`tra_phi:co|chua long_mach:co|chua`), **story 004 phần 2** `vu_khi` (`<vũ khí của lượt>:<cấp>`), `sat_nung` (Ngư Tinh: `lo:S/N mang:co|khong bay:co|khong trung:K`, `-` nếu không có trùm mang cơ chế), **story 005** `ho_tinh` (Hồ Tinh: `duoi:N nguoi:co|khong ban:B that:x,y lua:co|khong nuoc:C` — đuôi = đốt máu còn, đang hóa người, số bản (thật + giả), tâm bản thật px logic, bản thật có lửa cáo, số cột nước nông mỗi mép; `-` nếu trùm không phải Hồ Tinh), `trum_gia` (số bản giả đang sống của trùm cáo chương 2 — Cáo Ba Đuôi C / Hồ Tinh D; `-` nếu trùm không có cơ chế), `so_ne`; `so_do` = id sơ đồ phòng (vd. `c1_03`, `-` nếu chưa có); `vat_the` = `"vo:N vo_dau:N chay:N"` (vò còn nguyên / vò dầu còn
  nguyên / vò dầu đang cháy), `vo_dau` = `"cột,hàng:máu"` hoặc `"cột,hàng:chay"` từng vò dầu, `-` nếu không có; `man_hinh, tien` do main.gd trả); `man_hinh` ∈ `phong, chon_the, mieu, cho, hanh_trang, hoi_sinh, tam_dung, ket_qua, kiem_chu`, **story 004** `lang, chon_chuong`; mục giao diện
  story 004 do main.gd trả: `lang` (tính năng đang hiện ở Làng theo `Unlocks.features` + `tiep_tuc` nếu có lượt dở, ngoài Làng `-`), `thong_bao` (dải
  "…: sắp có" của Làng, `-` nếu không), `lua_chon` (`the=<thẻ chương giữa>:<mo|khoa|sap_co>,do_kho=…,vu_khi=…`); **phần 2** `man_hinh` thêm `mat_trong, lo_duc`; `mat_trong`
  (ô đã khắc trong hồ sơ `mt_mau:1,…` / `-`, `MatTrong.summary`), `o_chon` (ô đang chọn ở Mặt Trống `<id>:cap=n/m,gia=<giá|->,trang_thai=<du_tien|thieu_so|khoa|toi_da>`,
  `-` ngoài màn / chưa chọn), `vu_khi_ho_so` (`lao_dong:2,no_dong:1`, `LoDuc.summary`), `vk_chon` (thẻ đang chọn ở Lò Đúc
  `<id>:cap=n/m,gia=…,trang_thai=<nang_duoc|thieu_so|toi_da|mo_duoc|khoa|sap_co>`); **phần 4** `man_hinh` thêm `thu_tich, cua_hang`; `thu_tich`
  (trang Thư Tịch trong hồ sơ `<đã mở>/30,moi:<chưa xem>`, `ThuTich.summary`), `trang_tt` (trang đang mở ở Thư Tịch
  `<id>:mo|khoa,nhan=<nhãn|->`, `-` ở lưới / ngoài màn), `quyen_mua` (quyền không tiêu hao trong hồ sơ, `llq_an_thuy_phu` | `-`), `quang_cao`
  (quảng cáo thưởng đã xem hôm nay `hom_nay:N`, trần 8); `thong_bao` thêm dải thông báo của Cửa hàng; `nut` bấm vào quảng cáo giả lập thì giữ
  kịch bản tới khi hộp "[Quảng cáo giả lập]" đóng; `nut` tìm cả nút trong hộp giả lập của autoload Monetization (`Đồng ý` / `Hủy`)). **M2** `mo_lai` (lệnh giao diện: main.gd
  `_reopen_app` bỏ lượt, `Profile.unload()`, `_start_run(true)` → `resume` từ lượt lưu — như mở app rồi bấm "Tiếp tục"; đang ở Làng / Chọn chương thì
  `_boot_player()`) + `reset_after_reopen()` (bỏ ngón giữ / sự kiện chạm / lệnh chờ). **Story 004** `update_menu(step)`: chạy kịch bản ở màn ngoài
  lượt (Làng, Chọn chương — không có World): chỉ `cho GIAY` (đồng hồ bước của main.gd, thời gian thật × `--toc`) và lệnh giao diện; lệnh cần lượt là lỗi.
- **Thư Tịch, Cửa hàng, Monetization Stub (story 004 phần 4)**: `ThuTich` (`src/meta/thu_tich.gd`, tĩnh, thuần dữ liệu trên hồ sơ +
  `assets/data/thu_tich.json`): `sync(hồ_sơ)` mở trang theo trạng thái hồ sơ (`mo_vu_khi`, `xem_tranh`, `khac_mat_trong`, `chim_lac.vong_mat_trong`),
  `record_events(hồ_sơ, sự_kiện)` theo sự kiện lõi (`gap_quai` ← `enemy_spawn_started.kind`, `ha_trum_phu`/`ha_trum` ← `boss_defeated`,
  `nhat_vo_so` ← `pickup_collected`, `chim_lac.ky_nang` ← `skill_taken`) — trả id trang mới mở, ghi `thu_tich` + `thu_tich_moi`, không ghi đĩa;
  `mark_seen`, `summary`, `label_text(nhan)` (03 §1.2; `chua_doi_chieu` chỉ ở bản dev). RunOverlay gọi `record_events` khi lượt có lưu; Làng và
  Thư Tịch gọi `sync`. `CuaHang` (`src/meta/cua_hang.gd`): `PRODUCTS` (04 §7.2), `grant(hồ_sơ, id)` (sau `purchase_finished(id, true)`),
  `restore(hồ_sơ, ids)`, `visible_for(storefront)`. Autoload `Monetization`: `ads: StubAdsProvider` (`is_available(pl)`, `show_rewarded(pl)` →
  hộp 1 s → `rewarded(pl, ok)` + `finished(pl)`, trần 8/ngày trong `quang_cao_hom_nay`, Ấn Thủy Phủ nhận ngay), `store: StubStoreProvider`
  (`is_available`, `query_products`, `purchase(id)` → hộp "Giả lập mua: Đồng ý / Hủy" → `purchase_finished(id, ok)`, `restore` → `restored(ids)`,
  `owns`, `storefront_country` = ""); cả hai chỉ bật ở bản debug (`OS.is_debug_build()`); `ads_available(pl)` giữ cho mã cũ. Hồi sinh bằng
  quảng cáo và đổi thẻ trả phí bằng quảng cáo đi qua `RunController.request_ad` (07 §7: "ad" chỉ ghi khi quảng cáo trả ok).
- **Làng / Chọn chương (story 004 phần 1)**: `Unlocks` (`src/meta/unlocks.gd`, tĩnh, thuần dữ liệu trên `Profile.data()`): `features(hồ_sơ)` (05 §7.2:
  `chon_chuong` luôn; `mat_trong, thu_tich` sau 1 lượt; `thanh_tuu, trang_phuc, thu_thach` sau 2; `ruong, cua_hang` sau 3; `lo_duc` khi mở Nỏ / vũ khí
  cấp > 1 / vũ khí đủ điều kiện mở / ≥ 600 sò), `chapter_state(hồ_sơ, n)` → `mo | khoa | sap_co` (02 §9: chương n+1 mở khi thắng chương n Thường; `sap_co` = chưa có trong
  `chuong.json`), `nightmare_available`, `best_room`, `weapon_level`, `boot_target(hồ_sơ, có_lượt_dở)` → `luot` (lần mở đầu, 05 §7.1) | `lang`.
  `Village` (`src/ui/village.gd`, `scenes/village.tscn`): tín hiệu `chapter_select_requested, continue_requested, abandon_requested, quit_requested`;
  `has_saved_run`, `saved_run_info {chuong, phong}`, `visible_features()`, `toast_text()`, `toggle_quit_dialog()` (Back Android).
  `ChapterSelect` (`src/ui/chapter_select.gd`, `scenes/chapter_select.tscn`): `choice {chuong, do_kho, vu_khi}` vào, tín hiệu `start_requested(choice)`,
  `back_requested`; `set_index(i)`, `choice_text()`. `RunOverlay.village_requested` (Kết quả › Về Làng, Tạm dừng › Lưu và về Làng sau `rc.save_now()`).
  main.gd: `go_to("lang" | "chon_chuong" | "luot" | "tiep_tuc" | "bo_luot", choice)` đổi màn ở khung sau, giữ kịch bản tới khi màn mới dựng xong;
  `_make_header(choice)` (lựa chọn ở Chọn chương thắng `--chuong/--do-kho/--vu-khi`).
- **Mặt Trống / Lò Đúc (story 004 phần 2)**: `MatTrong` (`src/meta/mat_trong.gd`, tĩnh trên Dictionary hồ sơ + `assets/data/mat_trong.json`
  `mat_trong[{id, vong, cap_toi_da, gia[]}]`, `mo_vong[{vong, vong_truoc, tong_cap}]`): `ids()`, `ring_ids(n)`, `ring_of(id)`, `max_level(id)`,
  `level(hồ_sơ, id)`, `next_cost` (-1 = tối đa), `ring_total`, `ring_rule`, `ring_open`, `state(hồ_sơ, id)` → `du_tien | thieu_so | khoa | toi_da`,
  `carve(hồ_sơ, id)` (trừ sò + tăng cấp, false nếu không được; không ghi đĩa), `any_affordable`, `complete`, `summary`. `LoDuc`
  (`src/meta/lo_duc.gd`, trên hồ sơ + `vu_khi.json` `gia_nang`, `mo_khoa`): `level`, `max_level`, `next_cost`, `unlock_rule`, `unlock_met`,
  `state` → `nang_duoc | thieu_so | toi_da | mo_duoc | khoa | sap_co`, `upgrade` (trừ sò), `unlock` (miễn phí, cấp 1), `summary`.
  `Profile.record_chapter_win(chương, độ_khó)` (RunOverlay gọi khi `thang`; ghi `chuong_thang` / `ac_mong_thang`). Màn: `DrumTree`
  (`src/ui/drum_tree.gd`, `scenes/drum_tree.tscn`; `select(id)`, `selected_text()`, tín hiệu `back_requested`), `Forge` (`src/ui/forge.gd`,
  `scenes/forge.tscn`; `selected`, `select(id)`, `selected_text()`, `back_requested`); `Village.screen_requested(id)` ("mat_trong" | "lo_duc");
  main.gd `go_to("mat_trong" | "lo_duc")`. Hiệu ứng vào lượt sau: `Profile.run_profile()` → `RunState.profile` → `MetaEffects` / `weapon_level()`.
- **`BotInput`** (luồng C, file nằm ở `src/input/` nhưng C giữ): `BotInput.new(mức, seed)` / `BotInput.for_world(world, mức)`; `brain: BotBrain`
  (`profile: BotProfiles`, `last_scores` 17 số = 16 hướng `Vector2.RIGHT.rotated(TAU*i/16)` rồi đứng yên, `last_choice`); nghĩ mỗi 3 bước.
  `BotSim.run(header, mức, số_bước, hồi_sinh = "no", ghi = false)` → báo cáo (khóa ở đầu `src/bot/bot_sim.gd`).
- **`DemoPilot`** (`src/run/demo_pilot.gd`): người lái tất định đơn giản (sinh bản ghi, đo hiệu năng) — không phải bot cân bằng; đi tới
  `room.goal_point` (bàn thờ, cửa), Miếu: máu < 50% hồi không thì Thần khí, Long Khí đầy thì Hóa Rồng.
  `DemoPilot.drive(world, source, max_steps, recorder = null) -> int` dùng được với mọi InputSource (bot của luồng C cũng vậy);
  `DemoPilot.generate(seed, giây, bat_tu, rules = null, opts = {}) -> Dictionary` sinh bản ghi có `tao_boi` (phat_lai.gd --tao / --ghi-lai); **M2** `opts`
  `ho_so`, `vu_khi`, `go_loi`, `cai_dat_luat`, `hoi_sinh` (cũng lưu vào `tao_boi`). Chợ: mua món rẻ nhất mua được, hết thì `leave`; Hành Trang: thẻ 0;
  `revive_choice`.

## 6. Chạy lượt (`src/run/`)

- **`RunController`** (`Node`, gắn ở gốc `run.tscn`): `start_new(header, rules = null)`, `resume(snapshot, rules = null)`, `advance(delta) -> int`
  (gọi trong `_process`), `submit_decision(kind, value) -> bool`, `hitstop(giây)` (trần 100 ms/giây), `slow_motion(scale, giây)`,
  `set_paused(bool)`, `interpolation_alpha()` (nội suy vẽ), `is_script_held()` (ScriptInput đang `hold()` → **không chạy bước**: kịch bản tất định
  dù khung vẽ đứng), `stall_reports` (chốt chống đứng hình: World PLAYING không tiến bước > 2 s thật → `push_warning` trạng thái đồng hồ, gỡ khựng hình /
  chậm thời gian); thuộc tính `world, recorder, touch, keyboard, override_source` (ScriptInput/BotInput),
  `speed` (`--toc`), `save_enabled`, `record_to_disk`. Tín hiệu: `events_emitted(events)`, `decision_requested(kind, options)` (cả `"shrine"`),
  `run_finished(result, record)`, **M2** `ad_finished(kind, placement, ok)`. **M2:** `save_now() -> bool` ("Lưu và về Làng" / app xuống nền: ghi ngay bản lưu
  đầu phòng); `ad_available(placement)`, `request_ad(kind, placement = "")` / `request_revive_ad()` (gọi `Monetization.ads.show_rewarded(placement)` — hoặc
  `Monetization.show_rewarded` — chờ tín hiệu `rewarded(placement, ok)` **đúng placement** (placement khác bỏ qua); ok → `submit_decision(kind, "ad")`),
  `is_ad_pending()`, `cancel_ad()` (gỡ lượt chờ, phát `ad_finished(…, false)`), `ad_timeout_s` (60 s thật: nhà cung cấp im lặng thì tự gỡ; cũng tự gỡ khi
  World thôi chờ `kind`; thưởng tới muộn sau khi gỡ vẫn nhận nếu World còn chờ đúng quyết định), `ads_provider` (thay autoload — test);
  `tutorial_hint.pause` → đứng hình thật (không tính trần khựng hình). Tự lưu đầu phòng (`room_started` — **M2: ghi ở đầu lần `advance` kế**, tách khỏi khung
  dựng phòng), lúc chết (`player_died`, `cho_hoi_sinh = true`, ghi ngay), sau hồi sinh
  (`player_revived`: `cho_hoi_sinh = false`, `hoi_sinh_tra_phi_da_dung = true`, vẫn trạng thái đầu phòng), xóa khi hết lượt; hết lượt
  ghi `user://phat_lai/<thời điểm>.json` (lượt `resume` có `dau_phong` → phát lại được). Khựng hình / chậm thời gian do view gọi (`Juice`, luồng F)
  theo sự kiện §3 — lõi không tự khựng.
- **AmThanh** (luồng E) tự gắn mọi RunController vào cây cảnh và nghe `events_emitted`; view không chuyển sự kiện cho âm thanh.
- **`RunRecorder`**: `begin(header, start_snapshot = {})`, `record_input(step, frame)` (chỉ ghi khi đổi), `record_decision(d)`, `finish(world) -> Dictionary`,
  tĩnh `save_json(rec, path)`, `load_json(path)`, `header_of(rec)`, `replay(rec, rules = null, max_step = -1) -> {hash, world, errors, ok}`
  (áp mọi quyết định đúng bước, kể cả `quit` lúc đang chơi; `phien_ban_luat` ≠ `RunState.RULES_VERSION` là lỗi; có `dau_phong` thì `World.restore`);
  lớp `RunRecorder.RecordedInput`.
- **`SaveIO`** (khung tối thiểu, chủ: luồng F): `save_run(snapshot)`, `load_run()`, `has_run()`, `clear_run()`, `write_text_safe(path, text)`, `base_dir`.

**Cờ kiểm thử trong tiêu đề** (`go_loi`, nằm trong bản phát lại vì đổi luật — main.gd đặt `RunState.debug`): `bat_tu` (bool), **`phong_dau`** (int,
bắt đầu ở phòng N — `--phong=`), **`ky_nang`** (mảng id hoặc `"a,b"`, lặp id = chồng — `--ky-nang=`), **`than_khi`** (mảng / `"a,b"` — `--than-khi=`),
**`long_khi`** (số), **M2** **`vo_so`** (int, vỏ sò trong lượt lúc bắt đầu — `--vo-so=`), `chet_o_phong` (int, cùng `bat_tu`: đòn đầu tiên ở phòng N vẫn hạ người chơi một lần khi chưa dùng quyền hồi sinh nào —
bản ghi trọn chương phủ bảng Hồi sinh?). Chương: `chuong` của tiêu đề (`--chuong=`). **`cai_dat_luat.huong_dan`** (bool, M2): lượt bắt đầu ở phòng 0 (§19).

## 7. Định dạng bản phát lại (`tests/phat_lai/*.json`, `user://phat_lai/`)

```json
{ "phien_ban_luat": 2, "seed": "20261018", "chuong": 1, "do_kho": "thuong", "thu_thach": null,
  "cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": false},
  "ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1}, "ky_nang_mo": []},
  "vu_khi_chon": "lao_dong", "go_loi": {"bat_tu": true},
  "dau_phong": "<var_to_str trạng thái đầu phòng>",      // chỉ lượt tiếp tục từ bản lưu
  "tao_boi": {"cong_cu": "DemoPilot", "seed": "20261018", "giay": 150.0, "bat_tu": true},  // chỉ bản ghi sinh bằng --tao / bot
  "input": [[step, mx, my, ult], ...],
  "decisions": [[step, "reroll", "free"], [step, "card", 1], [step, "shrine", "relic"], ...],
  "so_buoc": 9000, "bam_cuoi": "<sha256>" }
```
`mx, my` = `move × 256` (số nguyên → JSON không làm sai số). Định dạng đầy đủ: docs/07 §7.
`input`/`decisions` theo **bước tuyệt đối** → đổi luật/AI/dữ liệu/sơ đồ là đổi diễn biến. Sau khi đổi có chủ ý: tăng `RunState.RULES_VERSION` (nếu đổi
luật), rồi `tools/phat_lai.gd -- --ghi-lai` — bản ghi có `tao_boi` được **sinh lại**: `cong_cu = "DemoPilot"` bằng DemoPilot, `"BotInput"` bằng
`BotSim.run` (luồng C) từ đúng tham số đó; bản không có `tao_boi` (lượt thật) chỉ được chép băm mới khi phát lại vẫn không lỗi.
Bản ghi: `m0b_c1.json` (150 s, có Miếu), `m1_c1.json` (DemoPilot 420 s bất tử, qua Miếu, trùm phụ, Chợ, có Hóa Rồng) và **`m2_c1.json`** (M2: **trọn chương 1**
— DemoPilot bất tử, Mặt Trống `mt_mau, mt_doi_the, mt_khoi_dau, mt_cho_them, mt_hoi_phong, mt_rua_che` cấp 1, Lao Đồng cấp 3, `chet_o_phong` 12 + hồi sinh `ad`;
có Hành Trang, đổi thẻ, 2 Miếu, Chợ, hồi sinh, Ngư Tinh; kết quả `thang`). Sinh: `phat_lai.gd -- --tao=... --tuy-chon='<JSON opts>'`.

## 8. Long Khí và Hóa Rồng (`src/core/long_khi.gd`, 02 §3)

- Tích: +3/s khi tự đánh và còn quái; +2 mỗi "Né!" (nội nghỉ 0,5 s); +4 mỗi Tinh Anh bị hạ — mọi nguồn × `stats.lk_mult`. **Không tích khi đang rồng.**
  Vào phòng trùm phụ/trùm (có trùm thật): `long_khi = max(long_khi, 50)`. `LongKhi.is_full(player)`. **M2:** Né! cộng `stats.lk_per_near`; đầu lượt Rồng Thức (§18).
- Kích hoạt: `InputFrame.ultimate` (chạm đúp / Space) khi đầy → Long Khí = 0, `DRAGON_STARTED`; chưa đầy → `ULTIMATE_DENIED`. Cài đặt
  `cai_dat_luat.hoa_rong_tu_dong` (tiêu đề lượt): tự kích hoạt khi đầy và ≥ 3 quái trong 96 px hoặc có trùm (`LongKhi.wants_auto`).
- Rồng: `player.state = DRAGON`, `dragon_chain` 4 đốt (bán kính 14, cách 10 px theo vết), 170 px/s theo cần; cần thả → tự lao về "chỗ đông quái nhất"
  (`LongKhi.densest_point`, tính lại mỗi 0,3 s; trùm ghép mảnh: đầu nếu đang bật, không thì mảnh bật gần nhất); va chạm kiểu **bay**
  (`move_circle(..., true)`: bay trên nước sâu `~` và cọc `|`, tường / vò / sò chặn). **Chỗ đáp (M2, mọi phòng — `LongKhi.land_player`)**: ô **tốt** = (1) đứng được,
  không cửa; (2) cách mép mọi quái ≥ `dragon_land_clear_enemy` (`long_khi.dap_cach_quai` 40 px); (3) phòng có trùm: cách mép `~` + mọi mảnh trùm ≥ `dragon_land_clear`
  (`dap_cach_trum` 48) và cách **đầu** trùm ≥ `dragon_land_clear_head` (`dap_cach_dau_trum` 96); (4) ngoài mọi Telegraph đang chạy (`contains`, nới hitbox + 6), ngoài
  đường bay 0,6 s của mọi đạn địch, ngoài vùng móc AI `landing_unsafe`; (5) không góc kẹt (5 × 5 ô quanh có ≥ `dap_o_thoang` 16 ô đứng được, không bị chặn cùng
  lúc một phía dọc + ngang — chỉ xét khi còn quái/trùm); (6) gai chỉ khi không còn ô nào trong 64 px. Đầu rồng hết ở ô tốt thì giữ nguyên; không thì tâm ô tốt
  gần nhất; không có ô tốt thì nới dần (bỏ 5 → bỏ 4 + đầu trùm → chỉ 1–2, bậc cuối = ô thoáng nhất). Mỗi bước: xóa đạn địch trong 16 px quanh đầu (`bullets_cleared`
  reason `hoa_rong`); quái chạm bất kỳ đốt: `damage_enemy_other(e, 1.5, false, "hoa_rong", ...)` mỗi 0,25 s mỗi quái (trùm ghép mảnh = một quái, V
  theo mảnh chạm). Hết 3,0 s (`stats.dragon_steps`): `DRAGON_WAVE` + 300% ATK (`"song_rong"`) lên quái trong 40 px, bất tử 1,0 s (`long_khi.bat_tu_sau_hoa_rong`)
  **+ 0,5 s sau khi đáp** (`long_khi.bat_tu_sau_dap`, M2 — tổng 1,5 s), `DRAGON_ENDED {pos (chỗ đáp), wave, head (đầu rồng), landed}`.
  Chuyển phòng giữa lúc hóa: kết thúc không có sóng (`wave = false`). Hộ vệ (SkillEffects.tick) vẫn chạy; không tự đánh.
- Đầu rồng chạm trống Mộc Tinh (M4): luồng B đọc `player.dragon_chain.pos[0]` trong AI trùm.

## 9. Chuỗi đốt và trùm (`chain.gd`, `spawner.gd`, `room_runner.gd`)

- **`Chain`**: `pos, radius, factor (V), contact, gap, role, part_id, enabled` (mảng song song), `main_index`, `auto_follow`, `trail`; `size()`,
  `add_part(id, role, r, f, c, gap)`, tĩnh `make(n, head, back_dir, gap, r, f = 1, c = 0)`, tĩnh `from_parts(manh, head, back_dir, dmg_scale)`
  (`manh[] = {id, loai, hb, he_so_nhan, cham, khoang?}`; mảnh chính = `loai "chinh"` đầu tiên; `he_so_nhan` mặc định 1 chính / 0,5 khác; `khoang`
  mặc định hb trước + hb này), `lay_straight(head, back_dir)`, `move_head(p)` (ghi vết mỗi ≥ 0,5 px tính từ điểm đã chốt — đầu đi chậm vẫn bám góc rẽ; xếp đốt theo vết), `overlap(p, r) -> int`, `nearest(p)`,
  `any_enabled()`, `set_all_enabled(on)`, `total_length()`, `hash_parts()`.
- Trùm ghép mảnh: AI trùm tạo `enemy.chain` trong `setup` (thường `Chain.from_parts(row["manh"], enemy.pos, hướng, Spawner.boss_damage_scale(world))`)
  rồi chỉ việc đi `enemy.pos` (đầu); World kéo chuỗi theo sau mỗi bước (`auto_follow`). Lặn: `enemy.targetable = false` và/hoặc `chain.enabled[i] = 0`.
  **Một trùm = một mục tiêu**: tự ngắm theo `aim_point_from`; đạn ta trúng mảnh nào cũng thêm uid trùm vào `hit_lists` → mỗi viên tối đa 1 lần/trùm,
  V = `chain.factor[mảnh trúng đầu]` × `ai.damage_factor` (`enemy.last_hit_part`); chạm thân theo từng đốt (`chain.contact[i]`, 0 = không chạm);
  trùm không bị đẩy lùi, không bị tách.
- **Pha**: `assets/data/trum/<id>.json` `nguong_pha: [0.66, 0.33]` → máu qua ngưỡng thì **dừng ở ngưỡng**, `phase += 1`, bất tử 1,5 s (`bat_tu_chuyen_pha`
  trong hàng trùm, mặc định `ngan_sach.trum.bat_tu_chuyen_pha` = 1,5), xóa đạn, `phase_changed {name = ten_pha[phase-1]}` (khóa `ten_pha` tùy chọn:
  mảng khóa dịch theo pha, phần tử 0 bỏ qua), `ai.on_phase_changed`. Không thể hạ trùm trước pha cuối bằng một đòn to.
- **Phòng 10 (`phu`)**: sơ đồ `chuong.so_do_phu` (`c1_phu`), trùm `chuong.trum_phu` hiện ở `B` (vòng sáng 0,6 s), cửa đóng, `boss_appeared`.
  Trùm chết → quái còn lại tan (`enemy_vanished`), xóa đạn, `room_cleared`, vỏ sò bay về (25 gốc), hồi 20% máu tối đa (`nguoi_choi.trum_phu_hoi_mau`),
  mở cửa, 1,0 s sau (hút + 0,4) mời thẻ **cả 3 bậc Quý trở lên** (đổi thẻ giữ luật).
- **Phòng 20 (`trum`)**: như trên với `so_do_trum` / `trum`; trùm chết → vỏ sò (60 gốc) bay về, 1,5 s sau (`ngan_sach.trum.thang_sau_giay`) thắng lượt.
- Chưa có `assets/data/trum/<id>.json` → phòng chạy tạm như phòng chiến đấu (`room.placeholder = true`).
- **Hết lát cắt** (`cai_dat_luat.het_sau = N`, `RunState.slice_end_room()`; main.gd `--het-sau`, mặc định 10 ở M1; `0` / không có khóa = chơi tới `so_phong`; `N ≥ so_phong` bỏ qua):
  `World.is_slice_end_room()` đúng ở phòng ≥ N. Sạch phòng / hạ trùm phụ ở đó: vỏ sò vẫn bay về, **không** hồi máu trùm phụ, **không** mời thẻ, **không** mở cửa;
  sau `trum.thang_sau_giay` (trùm, 1,5 s) hoặc `card_delay` (phòng thường) → `run_ended {result "het_lat_cat", room N}`. Miếu ở phòng N: dâng hương rồi đi cửa → hết lượt.
  Không dựng phòng N+1 (chơi thử M1 lượt 3 C2: trước đây Kết quả có nền phòng 11 và máu 88 → 100).
- HUD thanh máu trùm: `w.get_boss()` → `hp / hp_max`, `phase_thresholds` (vạch 66% / 33%), `kind` (tên), `sub_boss`.

## 10. Miếu và Thần khí (`relics.gd`, `room_runner.gd`, 02 §1.1, §7.5)

- Phòng 5, 15 (`mieu`): sơ đồ `chuong.so_do_mieu` (`chung_mieu`), không quái, **cửa mở sẵn**. Người chơi đứng cách **tâm khối `M`** ≤ 54 px (`nguoi_choi.mieu.ban_kinh`; = mặt trống đồng nướng dưới bàn thờ r 56, `RoomRunner.shrine_radius` / `shrine_in_reach`, WorldView vẽ vòng gợi ý đúng vòng này)
  — hoặc chạm cửa mà chưa dâng hương — thì World chờ `shrine`: options `["heal"]` + id Thần khí rút bằng `Relics.draw` (luồng `cards`, chưa có, `trong_so`).
  `heal` = hồi `World.shrine_heal_amount()` (40% máu tối đa, `nguoi_choi.mieu.hoi_mau`); `relic` = `gain_relic(id)` → `relic_gained`, `skill_effects.on_relic`,
  `modify_stats` gọi lại. Hết Thần khí (options chỉ `["heal"]`): `relic` bị **từ chối** khi `strict`; ngoài strict áp hồi máu + cảnh báo
  (`decision_applied {value "heal", requested "relic"}`) — bên chọn (bot, UI, kịch bản) phải xem `awaiting_options`. Sau quyết định: đi vào cửa là sang phòng. Không chọn thẻ ở Miếu.
- `Relics.pool(rules, owned)`, `Relics.draw(rules, owned, rng) -> String`, `Relics.params(rules, id)` (`tham_so`). Danh sách đang có: `state.relics`
  (lưu đầu phòng, khóa `than_khi`). **Hiệu ứng Thần khí viết ở `skill_effects.gd` (luồng C)** bằng các móc §1 (`on_relic`, `modify_stats` đọc
  `w.has_relic(id)`, `on_room_start`, `tick`, `on_room_clear`).

## 11. Vỏ sò trong lượt (`pickups.gd`, 04 §2.1)

- Rơi (số gốc): quái `gia` ≤ 2 → 1, `gia` ≥ 3 → 2; Tinh Anh +5; quái phụ / do trùm gọi 0; bầy chỉ con cuối rơi; trùm phụ 25, trùm 60; sạch phòng
  chiến đấu +10 (ở chỗ con cuối chết). Mỗi lần rơi là **một** vật phẩm `Pickups` (`kind "vo_so"`, `amount` = số gốc), lệch 4 px tất định.
- Nhặt: người chơi trong 12 px (`kinh_te.vo_so_trong_luot.ban_kinh_nhat`); sạch phòng / hạ trùm → mọi vật phẩm bay về theo đường cong 0,6 s
  (`pickups_attracted`), tới nơi là nhặt. Thẻ lật `hut_giay` + `ngan_sach.the_sau_khi_hut` (mặc định 0,6 + 0,4 = 1,0 s) sau sạch phòng / hạ trùm phụ — 02 §1.2 "0,4 s sau khi hút xong".
- Số cộng = gốc × `chuong.he_so_so` × `do_kho.<độ khó>.vo_so` (Ác Mộng 1,5) × (1 + `stats.shell_pct`) **lúc nhặt**, cộng dồn ở `state.shells_milli`
  (× 1000, số nguyên), HUD đọc `state.shells`. `pickup_collected` gộp mọi vật phẩm nhặt trong một bước.
- View: `w.pickups.count`, `pos[i]`, `kind[i]`, `amount[i]`, `flying(i)`.

## 12. Trạng thái quái (`status.gd`, 02 §4.4)

`Status.apply_slow(w, e, pct, giây)` (lớn nhất, làm mới, trần 50% / trùm 25%), `apply_burn(w, e, hệ_số_mỗi_nhịp, giây)` (nhịp 0,5 s),
`apply_poison(w, e, hệ_số_mỗi_nhịp, giây)` (nhịp 1 s), `apply_root(w, e, giây) -> bool` (trùm ≤ 0,3 s, nội nghỉ 3 s), `apply_stun(w, e, giây,
by_mechanic = false) -> bool` (trùm chỉ khi `by_mechanic`). Trường trên Enemy: `slow, slow_steps, burn_coef, burn_steps, burn_tick, poison_coef,
poison_steps, poison_tick, root_steps, root_cd_steps, stun_steps`. World đếm lùi + gây Cháy/Độc (`source "chay"/"doc"`, không chí mạng, không chớp);
Choáng → bỏ `ai.tick` (`anim = "stun"`). **Luồng B**: nhân tốc chạy với `enemy.speed_mult()`, nhịp hồi/ngắm/bắn với `enemy.tempo_mult()`.

## 13. Rút thẻ (`skills.gd`, 02 §7.1, §7.4, §14)

Mỗi ô: rút bậc (Thường 62% · Quý 30% · Thần 8% — `ky_nang.json › ti_le_bac {thuong, quy, than}`), rồi rút trong bậc theo `trong_so`. Bậc Thần = Song Kỹ
đủ điều kiện (`song_ky.json › song_ky [{id, cap [hanh_a, hanh_b], trong_so?, tham_so}]`, có ≥ 1 kỹ năng mỗi hành), không có → Quý; bậc hết thẻ → Quý →
Thường (Thường → Quý). 3 thẻ khác nhau, bể hết → `tr_hoi_15`. `opts`: `min_tier = "quy"` (trùm phụ), `guarantee_quy` (lượt đầu đời, phòng 2 — World tự đặt
theo `cai_dat_luat.luot_dau_tien`), `than_bonus` (Thiên Cơ, M2). Song Kỹ lấy được thì vào `skills.stacks` như kỹ năng (`skill_taken.tier = "than"`).
Kỹ năng `trong_so ≤ 0` không bao giờ ra (để giới hạn bể M1 về 15 kỹ năng Kim/Thủy/Hỏa nếu luồng C muốn).

## 14. Số liệu lõi M1 đọc từ data (mặc định = tài liệu)

| Đường dẫn | Mặc định | Nguồn |
|---|---|---|
| `nguoi_choi.long_khi.vao_trum_toi_thieu` | 50 | 02 §3 |
| `nguoi_choi.long_khi.hoa_rong_thoi_gian` | 3,0 s (M1 lượt 2: từ 2,0) | 02 §3 |
| `nguoi_choi.long_khi.dap_cach_trum` | 48 px | 02 §2.3 (chỗ đáp ở phòng trùm) |
| `nguoi_choi.bat_tu_sau_trung_nang / nguong_trung_nang` | 1,0 s / 15 | 02 §4.1 |
| `nguoi_choi.long_khi.hoa_rong_so_dot / hoa_rong_khoang_dot / hoa_rong_ban_kinh` | 4 / 10 px / 14 px | 02 §3 (khoảng đốt: A đặt) |
| `nguoi_choi.long_khi.hoa_rong_he_so / hoa_rong_nhip` | 1,5 / 0,25 s | 02 §3 |
| `nguoi_choi.long_khi.song_ban_kinh / song_he_so / xoa_dan_ban_kinh` | 40 / 3,0 / 16 | 02 §3 |
| `nguoi_choi.long_khi.tu_lai_nhip / tu_lai_cum` | 0,3 s / 48 px | 02 §3 ("chỗ đông quái nhất": bán kính cụm A đặt) |
| `nguoi_choi.long_khi.tu_dong_ban_kinh / tu_dong_so_quai` | 96 / 3 | 02 §2.3 |
| `nguoi_choi.day_lui` | 3 px | 02 §12 |
| `nguoi_choi.mieu.hoi_mau / mieu.ban_kinh` | 0,4 / 54 px (từ tâm khối M) | 02 §1.1, 05 §4.6 |
| `nguoi_choi.trum_phu_hoi_mau` | 0,2 | 02 §1.1 |
| `ngan_sach.trang_thai.{tran_cham, tran_cham_trum, troi_trum_toi_da, troi_noi_nghi, chay_chu_ky, doc_chu_ky}` | 0,5 / 0,25 / 0,3 / 3 / 0,5 / 1 | 02 §4.4 |
| `ngan_sach.do_kho.<độ khó>.vo_so` | thuong 1, ac_mong 1,5 | 04 §2.1 |
| `ngan_sach.trum.{bat_tu_chuyen_pha, thang_sau_giay}` | 1,5 s / 1,5 s | 02 §12 / A đặt |
| `ky_nang.ti_le_bac {thuong, quy, than}` (hoặc `ngan_sach.ti_le_bac`) | 0,62 / 0,30 / 0,08 | 02 §7.1 |
| `kinh_te.vo_so_trong_luot.{quai, quai_gia_cao, nguong_gia_cao, tinh_anh_them, sach_phong, trum_phu, trum}` | 1 / 2 / 3 / 5 / 10 / 25 / 60 | 04 §2.1 |
| `kinh_te.vo_so_trong_luot.{ban_kinh_nhat, hut_giay}` | 12 px / 0,6 s | 02 §1.2 (bán kính: A đặt) |
| `trum/<id>.json` `mau, hb?, toc?, bay?, nguong_pha, ten_pha?, bat_tu_chuyen_pha?, manh[]` | — | 07 §5, 03 §6 |
| `vat_the.vo {mau, ti_le_vo_so, vo_so, long_khi}` | 3 / 0,5 / 1 / 3 | THIET_KE_MAN §3.4 |
| `vat_the.vo_dau {mau, chay_giay, ban_kinh, lan_ban_kinh, st_nguoi_choi, st_quai}` | 2 / 0,6 s / 28 / 28 / 14 / 60 | §3.4 |
| `vat_the.luoi.cham`, `vat_the.nuoc_nong {nguoi_choi_cham, toc_danh, quai_cham}` | 0,4 / 0,25 / 0,2 / 0 (chương 1) | §3.4 |
| `vat_the.trieu {chu_ky, kho, bao_truoc}` (sơ đồ ghi đè bằng khóa `trieu`) | 14 / 8 / 1,0 s | §3.4 |
| `vat_the.so_tai_tuong {khep, he, mo, long_khi}` | 5 / 0,3 / 2 s / 8 | §3.4 |
| `vat_the.gai.st_quai` (nhịp = `chuong.gai_chu_ky`), `vat_the.gai.bat_quai` | 8, **1 = bật** (mặc định từ 19/10; 0 = tắt) | §3.4 |
| `vat_the.tu_ngam {vo_dau_so_quai, vo_dau_cach_nguoi_choi, vo_dau_giu_them, vat_the_tam}` | 1 (19/10, trước 2) / 40 px / 16 px / 120 px | §3.4 (40 px cho bước 3: A đặt; `vo_dau_giu_them`: vò dầu bắn dở đếm quái trong vòng nổ + 16 px để bắn nốt đòn 2 — A, chơi thử 19/10 T6) |
| `vat_the.truong_dong {chi_phi_cham, chi_phi_gai}` | 2 / 6 | §7.3 |
| `chuong.yeu_to_tu_phong` | không lọc | §3.7 |
| **M2** `nguoi_choi.long_khi.{dap_cach_quai, dap_cach_dau_trum, dap_o_thoang, bat_tu_sau_dap}` | 40 px / 96 px / 16 ô / 0,5 s | chơi thử M1 lượt 4 (A đặt) |
| **M2** `kinh_te.cho.{ban_kinh, ky_nang_quy.{gia, so_the}, hoi_mau.{gia, ti_le}, doi_the.{gia, so_luot}}` | 48 px / 60, 2 / 40, 0,3 / 30, 1 | 02 §1.3 (bán kính: A đặt) |
| **M2** `mat_trong.json` | `MetaEffects.DEFAULTS` (= 04 §3) | 04 §3 |
| **M2** `phong/c0_huong_dan.huong_dan {...}` | `Tutorial.DEFAULTS` (= 05 §7.1) | 05 §7.1 |
| **M2** `chuong.{so_do_huong_dan, cap_toi_da_theo_phong, tranh_khuon_lien_ke}` | `c0_huong_dan` / không lọc / false | THIET_KE_MAN §3.7 |
| **M2** `chuong.{so_do_tu_phong, trong_so_so_do, dot2_nua_doi_dien}` | không lọc / rút đều / false | THIET_KE_MAN §3.7, §5.8 — `dot2_nua_doi_dien`: đợt 2+ chỉ lấy điểm hiện ở nửa phòng đối diện tâm đợt 1 so với người chơi (đường chia qua người chơi, rồi qua tâm phòng; lọc hết thì bỏ lọc; không tiêu RNG thêm) |

## 15. Trường dòng (`src/core/nav_field.gd`, THIET_KE_MAN §7.3)

`world.nav: NavField` — một bản mỗi World, **hàm thuần của lưới** (không vào băm), đệm theo `grid.version` (vò vỡ, lưới rách, cửa mở, triều lên/rút → trường dựng
lại ở lần hỏi sau). Khoảng cách có trọng số 4 hướng (Dial): sàn 1, nước nông / lưới / triều dâng `chi_phi_cham` 2, gai `chi_phi_gai` 6, ô chặn không đi; quái bay
mọi ô không chặn bay = 1.

| Hàm | Ghi chú |
|---|---|
| `dir_toward(grid, from, target, flying, r = 6, allow_direct = true) -> Vector2` | Hướng đơn vị cho một bước đuổi: thấy thẳng (dải dày `r`, mọi ô chi phí ≤ 2) → thẳng; không thì sang ô kề (8 hướng) có giá trị nhỏ nhất (chéo chỉ khi hai ô cạnh qua được và không đắt hơn — không cắt góc gai), nhắm tâm ô đó. Đã ở ô đích → thẳng tới `target`; trùng điểm → ZERO; không tới được → thẳng |
| `field(grid, ô_đích, flying) -> PackedInt32Array` | Khoảng cách mọi ô tới ô đích (−1 = không tới được), chỉ số `y * 16 + x`; đệm ≤ 48 trường mỗi phiên bản lưới |
| `field_multi(grid, ô_đích: Array[Vector2i], flying)` | Đa nguồn, không đệm — vd. quái bắn đi tới các ô có đường bắn tới người chơi ở 64–120 px (THIET_KE_MAN §7.3) |
| `costs(grid, flying) -> PackedByteArray`, tĩnh `next_cell(f, cost, c, d0, chậm)`, `clear_line(cost, a, b, r, max_cost)` | Mảnh ghép để AI tự lái |
| `invalidate()`, `builds` | RoomRunner gọi khi dựng phòng; `builds` = số trường đã dựng (đo) |

**AI quái** (luồng B, 19/10) gọi trường này qua `AIKit.nav_dir(world, from, target, flying, r, force_flow, rush)` / `AIKit.chase_step(...)` /
`AIKit.shoot_spot_dir(world, enemy, ô_đích, gần, xa)` (trên `world.nav`): quái **đi bộ** (Tôm Binh, Cua Đá, Ốc Mượn Hồn) theo chi phí gai / nước nông / lưới,
tự cập nhật khi vật cản đổi; quái lao/húc (Cá Kiếm, Ốc Con, `rush`) thấy thẳng thì lao thẳng (dụ vào cọc, gai — THIET_KE_MAN §7.3); bay theo trường bay. Đo kẹt: `GODOT --headless --path . -s res://tools/do_quai_ket.gd` (cột `nav` / `aikit` / `thang`; mã thoát 1 nếu `nav` có
cặp kẹt); test `tests/test_core_nav.gd`. BFS riêng cũ của B đã xóa (một trường dòng duy nhất — chi phí
gai/lưới/triều chỉ ở đây); `vat_the.gai.bat_quai` = 1.

## 16. Vật tương tác (`src/core/props.gd`, THIET_KE_MAN §3.3–§3.4)

Ma trận "chặn gì" (`Grid.blocks_walk` / `blocks_bullet`):

| Ký tự | Loại | Chặn đi bộ | Chặn quái bay | Chặn đạn | Trạng thái động (`world.props`) |
|---|---|---|---|---|---|
| `#` | `WALL` | có | có | có | — |
| `o` | `CRATE` vò sành | có | có | có | `hp[ô]` 3 đòn (đạn mọi phe; xuyên = 1, dừng) → sàn, 50% 1 vỏ sò / 50% +3 Long Khí (RNG `combat`) |
| `x` | `OIL_JAR` vò dầu rái | có | có | có | `hp[ô]` 2 đòn → sàn + `fuse[ô]` 0,6 s (vòng đỏ r 28) → nổ: người chơi −14, quái thường −60 (`source "vo_dau"`, trùm miễn), lan vò dầu trong 28 px |
| `z` | `CLAM` sò tai tượng | có | có | có | `clam_state` (`Props.Clam.CLOSED/AJAR/OPEN`, 5 / 0,3 / 2 s chung cả phòng), `clam_used[ô]`; đạn ta trúng lúc mở: +8 Long Khí, một lần |
| `~` | `DEEP` | có | không | không | — |
| `\|` | `STAKE` cọc đáy | có | không | không | — (Cá Kiếm húc vào: choáng như tường) |
| `n` | `NET` lưới | không (chậm 40%) | không | không | Hóa Rồng xé → sàn (`prop_broken luoi`) |
| `,` | `SHALLOW` | không (người chơi chậm 25%, +20% tốc đánh) | không | không | — |
| `t` | `TIDE` bãi triều | không (dâng = `,`) | không | không | `tide_state` (`Props.Tide.DRY/WARN/WET`), `tide_t`, `tide_on`; `grid.tide_wet` |
| `^` | `SPIKE` | không (người chơi −8 / 0,5 s; quái đi bộ −8 / 0,5 s `gai.bat_quai` = 1, mặc định) | không | không | `enemy_spike {uid: bước}` |

- Đọc cho view: `props.hp[y*16+x]`, `props.fuse[...]` (> 0 = đang cháy), `props.tide_state`, `props.clam_state`, `props.clam_used[...]`, `props.is_aim_target(grid, c)`;
  ô vỡ / lưới rách thì `grid.tile(c)` đã là `FLOOR` (view vẽ mảnh vỡ theo sự kiện).
- Tự ngắm (Player → `World.select_aim`): 1) vò dầu khi ≥ 1 quái đã hiện (không trùm) chạm vòng 28 px (vò đang bắn dở — `player.target_cell`,
  còn 1 đòn — thắng mọi vò khác, bắn tới khi vỡ), người chơi ngoài 40 px, có đường bắn; 2) quái gần nhất có đường
  bắn; 3) không quái nào có đường bắn (phòng còn quái): vật gần nhất trong 120 px có đường bắn (vò, sò đang mở, vò dầu khi người chơi ngoài 40 px);
  4) quái gần nhất. Hết quái thì không tự đánh vật thể. `player.target_cell` = ô đang ngắm ((−1, −1) = quái).
- Địa hình: `props.player_speed_mult(grid, pos)`, `props.attack_speed_mult(grid, pos)`, `props.enemy_speed_mult(grid, enemy)` (→ `enemy.terrain_mult`).
- Bãi triều sắp dâng: **chỉ có sự kiện** `tide_changed` `bao_truoc` (+ `seconds`), **không có Telegraph** — triều không gây hại, vạch đỏ sẽ dạy sai
  "đỏ = đau" (06 §0) và bot coi là vùng phải né. Vùng = `grid.tide_cells`; pha = `props.tide_state` (`WARN` 1,0 s trước khi thành nước nông).
- Ngòi vò dầu: đúng `World.steps(vo_dau.chay_giay)` (36) bước từ bước châm tới bước nổ, = `time_total` của vòng đỏ, cho cả vò bị bắn lẫn vò bắt lửa lan.
- Thứ tự trong bước: … chạm thân → gai người chơi → **`props.tick`** (ngòi vò dầu → triều → sò → gai với quái) → gỡ quái chết → … Đạn chạm ô vật thể (`grid.is_prop`)
  gọi `props.on_bullet(world, ô, phe)` trước khi bị xóa. Sạch phòng: `props.on_room_cleared` (triều rút hẳn); vòng đỏ vò dầu đang cháy **giữ lại** và vẫn nổ.
- Lưới mới: `Grid.from_rows` nhận đủ ký hiệu `mau_phong_c1.json` (`o x | n t z ,`); khóa sơ đồ mới (`cap, yeu_to, trieu, san, toi, diem_nhan, trang_tri`) — docs/07 §6.

## 17. Chợ phiên (`src/core/market.gd`, phòng 11 — 02 §1.3, 04 §3, 05 §4.6)

- `room_type "cho"`: sơ đồ `chuong.so_do_cho` (`chung_cho`; thiếu → dự phòng có `CC`), không quái, cửa mở sẵn. Đứng cách tâm khối `C` ≤ `kinh_te.cho.ban_kinh` (48 px)
  — hoặc chạm cửa khi **chưa** mở Chợ lần nào — thì `Market.open`: World chờ `market`. Sau `"leave"` Chợ đóng (`room.market_done`), đi cửa là sang phòng.
- Món (mỗi món mua tối đa 1 lần — `state.market_bought`): `ky_nang_quy` (World chờ `card` **2 thẻ bậc Quý** — `card_context "market"`, đổi thẻ được, chọn xong quay
  lại `market`), `hoi_mau` (30% máu tối đa), `doi_the` (+1 `rerolls_free`), `than_khi` (chỉ khi có Chợ Lớn: Thần khí rút bằng luồng `cards` lúc mở Chợ lần đầu,
  `room.market_relic`; giá `mat_trong.mt_cho_them.gia` 120).
- Giá thật = `roundi(giá gốc × chuong.he_so_so × do_kho.<độ khó>.vo_so × (1 − Bạn Chài))` — `Market.price(w, id)`, `Market.price_mult(w)`, `Market.stall(w)`
  (danh sách món {id, price, bought, can_buy, relic} — UI vẽ bảng từ đây hoặc từ `decision_needed.items`). Mua: trừ `shells_milli` (× 1000), cộng `shells_spent`,
  `market_bought`, phát `decision_applied` + `market_bought`. Thiếu vỏ sò / món không bày → từ chối (strict: lỗi).
- Bot / DemoPilot: `room.goal_point` = tâm thúng khi Chợ chưa đóng.

## 18. Mặt Trống 28 ô + Lò Đúc (`src/core/meta_effects.gd` — 04 §3, §4)

Cấp ô: `state.profile.mat_trong {id: cấp}` (tiêu đề lượt → bản phát lại tất định); tham số: `assets/data/mat_trong.json` hoặc `MetaEffects.DEFAULTS` (luật đọc ở 07 §5).

| Khi nào | Ô (hàm MetaEffects) |
|---|---|
| Đầu lượt (`World.start`) | Thân Rồng + Núi Thân → `hp_max` (`start_hp_max`); Rồng Thức → Long Khí (`start_long_khi`; lượt có phòng 0 thì áp khi vào phòng 1); Gieo Quẻ → `rerolls_free` (`extra_free_rerolls`); **Hành Trang** → chờ `start_bonus` **trước khi dựng phòng đầu** (`start_bonus_tier` "thuong"/"quy", 3 thẻ `tier_only`; `is_room_pending()`; chọn xong mới chụp đầu phòng 1 nên bản lưu có kỹ năng đó) |
| Chỉ số (`_recompute_stats`, trước SkillEffects) | Mũi Đồng / Lưỡi Rìu (`atk_pct`), Tay Nhanh (`attack_speed` ×), Chân Sóng (`move_speed` ×), Vảy Cứng (`reduce_pct`), Lưới Chài (`shell_pct`), Mắt Rồng (`crit_chance`), Nước Lách (`near_pad` 8/10, `lk_per_near` 3/4), Rồng Lâu (`dragon_steps` +0,5 s), Trảm Tinh (`boss_dmg_pct`), Ngũ Hành (`twin_mult`), Rùa Che (`first_hit_reduce`), Long Huyết (`low_hp_*`) |
| Trong lượt | Hương Khói (`shrine_heal_amount`), Bạn Chài / Chợ Lớn (§17), Nghỉ Chân (hồi khi hạ trùm phụ), Săn Yêu (`shell_base_for` Tinh Anh ×2), Hơi Biển (sạch phòng chiến đấu hồi 2/cấp), Bốn Phương (4 thẻ sau trùm phụ — `card_count`), Thiên Cơ (`than_bonus` +4% Thần), Trống Hộ Mệnh (`player.shield_hits` = 2 khi vào phòng trùm phụ/trùm → `player_dodged how "shield"`), Rùa Che (đòn đầu mỗi phòng −50% / chặn trọn → `how "rua_che"`), Long Mạch (máu về 0 → tự hồi 40%, bất tử 1,5 s, xóa mọi đạn địch, `player_revived how "long_mach"`, 1 lần/lượt, cả thử thách ngày; sau đó mới tới bảng Hồi sinh? — tối đa 2 lần/lượt) |

- **Lò Đúc**: cấp vũ khí = `ho_so.vu_khi[vu_khi_chon]` (`state.weapon_level()`): `level_coef` (`vu_khi.he_so_moi_cap` 0,08 → cấp 5 ×1,32), `cap3` / `cap5` do SkillEffects (C).
  Vũ khí chưa có trong `vu_khi.json` → chỉ số của `nguoi_choi.vu_khi_mac_dinh` (không lỗi).
- `MetaEffects.features_open(profile) -> {mat_trong, thu_tich, thu_thach, thanh_tuu, trang_phuc, cua_hang, ruong_ngay, lo_duc, ac_mong {chương: bool}}` — mở dần ở
  Làng (05 §7.2), hàm thuần cho F dùng.

## 19. Phòng 0 hướng dẫn (`src/core/tutorial.gd` — 05 §7.1, 02 §14)

- Tiêu đề `cai_dat_luat.huong_dan = true` (F đặt ở lần mở đầu tiên) → `state.room_index = 0`, `room_type "huong_dan"`, sơ đồ `chuong.so_do_huong_dan` / `c0_huong_dan`.
  `RoomRunner.tutorial: Tutorial` — `step_name()` ∈ `di, ban, vach_do, hoa_rong, ra_cua`; số liệu `room_row.huong_dan` / `Tutorial.DEFAULTS`.
- Bước: đi 64 px → 3 Tôm Binh (máu 10, đạn 4; lần đầu đạn địch chạm đá: gợi ý `huong_dan_sau_da`) → hạ hết: **thẻ cố định** (`offer_fixed_cards`, không đổi thẻ)
  → 1 Cá Kiếm (máu 20, chạm 4, vạch đỏ 1,0 s; `hp_floor` 1 tới khi né thành công một cú húc hoặc trúng 3 lần; vạch đầu: `tutorial_hint.pause` 0,3) → hạ cá →
  Long Khí đầy + 4 Ốc Con → Hóa Rồng xong (hoặc hạ hết): quái tan, cửa mở → chạm cửa: phòng 1 (Long Khí 0 + Rồng Thức, máu đầy, kỹ năng giữ, `tutorial_done`).
- Người chơi không chết ở phòng 0 (máu dừng ở 1). Mỗi bước phát `tutorial_hint {step, hint, pause}`; khóa dịch: `huong_dan_keo_de_di, huong_dan_tha_tay,
  huong_dan_sau_da, huong_dan_vach_do, huong_dan_cham_dup, huong_dan_vao_bien` (F thêm vào `chuoi.csv`). Kịch bản: `kiem huong_dan`.
- **F (story 004):** `main._boot_player` đặt `cai_dat_luat.huong_dan` (+ `luot_dau_tien`) chỉ khi `Unlocks.tutorial_on_boot(hồ sơ, có lượt dở)` — lần mở đầu
  (`boot_target` "luot") và hồ sơ chưa `huong_dan_xong`; cờ kiểm thử khác / bot / `mo_phong` không bao giờ có khóa này (lượt như cũ). `RunController`: phòng 0
  không lưu đầu phòng (`save_now` false, không có "Lưu và về Làng"), `ROOM_EXITED {room 0}` → hồ sơ `huong_dan_xong = true`. HUD: `Hud.tutorial_strip:
  TutorialStrip` (src/ui/tutorial_strip.gd) hiện câu `ui.huong_dan.*` theo `tutorial_hint` (giữ tới bước sau; `huong_dan_sau_da` là dòng phụ 4 s; bàn tay
  động / vòng nhấp thanh Long Khí / mũi tên chỉ cửa), `sync_tutorial()` tắt câu bước cũ khi lõi sang bước chưa báo câu. Điều phòng 0 đã dạy ghi vào
  trí nhớ gợi ý (`Hud.mark_hint_seen`: `phong_1`, `sau_da`, `vach_do`, `hoa_rong`) → mẹo phòng 1 / "Long Khí đầy" không lặp; Tạm dừng › Gợi ý
  (`Hud.seen_hints()`, `HINT_TEXTS`, 05 §7.3). `kiem` giao diện: `dai_huong_dan` (`<khóa dải>[+<khóa dòng phụ>]` / `-`), `dai_thong_bao` (chữ dải thông báo / `-`),
  `goi_y` (id gợi ý đã hiện, theo thứ tự / `-`); `man_hinh` thêm `goi_y`.
  `Unlocks.village_pointer(hồ sơ)` → `"mat_trong"` sau lượt 1 khi chưa khắc ô nào (05 §7.1 bước 6: mũi tên ở Làng, ô `Unlocks.village_pointer_cell()` =
  `mt_mau` nhấp sáng), còn lại `""` — Làng / Mặt Trống đọc để vẽ (chưa nối). Phòng 0 ẩn nút Đổi thẻ (`card_context "co_dinh"`); HUD ghi "Bãi Biển" (`ui.hud.phong_0`).

## 20. Chương 20 phòng, lưu và tiếp tục (M2)

- Thứ tự phòng: `chuong.thu_tu_phong` (02 §1.1) — 11 `cho`, 12–18 hai đợt, 19 `tinh_anh` (2 đợt × B(19), tỉ lệ Tinh Anh ≥ phòng 19), 20 `trum` (Ngư Tinh, `assets/data/trum/ngu_tinh.json`
  + `boss/ngu_tinh.gd` của B; thiếu thì phòng tạm, sạch là thắng). **Hết lát cắt M1 (`het_sau`) bỏ ở M2**: F đặt `RunOverlay.SLICE_END_DEFAULT = 0` (lõi vẫn hỗ trợ khóa).
- Lưu: `room_snapshot` = trạng thái đầu phòng (`RunState.to_dict()` §2). RunController ghi ở khung sau `room_started`, ghi **ngay** khi `player_died` (`cho_hoi_sinh = true`)
  và `player_revived` (quyền hồi sinh đã dùng), xóa khi hết lượt; `save_now()` cho "Lưu và về Làng". Tiếp tục: `RunController.resume(SaveIO.load_run())` →
  `World.restore` (đầu phòng; `cho_hoi_sinh` → thẳng bảng Hồi sinh?, hết quyền → `thua`). Chợ / Miếu / thẻ dở dang trong phòng bị bỏ (vào lại đầu phòng).
  Kịch bản Q: `luu_giua_luot` (về Làng giữa lượt, mở lại, tiếp tục đúng phòng), `chet_tat_app` (`kiem man_hinh` = Hồi sinh? / Kết quả; máu không hồi).
- Hồi sinh quảng cáo: UI gọi `RunController.request_revive_ad()` (không gửi thẳng `"ad"`); ngọc: UI trừ 30 ngọc trong hồ sơ rồi `submit_decision("revive", "gem")`.


## 21. Rìu Xéo (story 005 — 02 §6, §14; 07 §8)

`vu_khi.json › riu_xeo`: `he_so_st` 1,1, `he_so_toc` 0,9, `dan {loai: "riu", toc 150, tam 96, ban_kinh 5, hinh 2, ban_kinh_bat 8, song_toi_da 6}`,
`cap3.tam_them` 24, `cap5.nay_ban_kinh` 48, `nay_tuong_tam_moi_chong` 16, `xuyen_giap_them_st` 0,15, `mo_khoa {thang_chuong: 2, do_kho: "thuong"}`
(`LoDuc.state` → `khoa` / `mo_duoc`; trước story 005 là `sap_co`).

| Thành phần | Ý nghĩa |
|---|---|
| `World.can_fire_weapon() -> bool` | `Player._tick_attack` hỏi trước khi ra tay: Rìu → chỉ khi `axes_in_flight() == 0` (một loạt bay cùng lúc; hồi đòn vẫn tính từ lúc ném). Vũ khí khác: luôn true |
| `World.axes_in_flight() -> int` | Số viên `F_AXE` đang bay |
| `World.axe_range() -> float` | `stats.axe_range` + `skills.count("thuy_nay_tuong")` × `axe_range_per_bounce_stack` |
| `World._steer_axes()` | Mỗi bước trước `player_bullets.advance` (chỉ khi cầm Rìu): lượt đi bay thẳng tới `axe_range` (đo bằng `age × tốc`) thì quay đầu; đang nảy thì lái tới quái đích; lượt về lái thẳng về `player.pos`, tới trong `axe_catch` px (hoặc quá `axe_life` s) thì xóa = về tay |
| `World._collide_axe(...)` | Lượt đi chạm ô chặn đạn → vật nhận 1 đòn (`Props.on_bullet`), rìu lùi 1 bước và quay về ngay; lượt về **xuyên tường** (không kẹt sau góc đá). Xuyên mọi quái; `hit_lists` xóa lúc quay đầu → mỗi quái (trùm ghép mảnh = một uid) tối đa 1 lần mỗi lượt = 2 lần cả đường; `blocks_bullet` vẫn được hỏi (khiên Yêu Binh nhận `F_AXE` nên không chặn) |
| Cấp 5 | Lúc quay đầu: quái `is_targetable()` gần nhất trong `axe_hop` px chưa trúng ở lượt đi → bay tới nó (`F_AXE_HOP`, `owner` = uid), trúng / mất mục tiêu / quá 3 × 48 px thì về tay. Một lần mỗi viên |
| Kỹ năng | Đa Tia / Bắn Chéo / Bắn Ngược: thêm rìu vào cùng loạt (mọi tia của `on_fire` thành rìu). Nảy Tường: bỏ nảy, +16 px tầm mỗi chồng. Xuyên Giáp: bỏ xuyên/giảm, ×1,15 sát thương (cờ `F_XUYEN_GIAP` giữ nguyên). Liên Xạ / mảnh đồng (`fire_extra_bullets`): đạn thẳng không xuyên, hình rìu |


## 22. Chương 3 — Rừng Thiêng (story 006 — 03 §2.3, §5; THIET_KE_MAN §4.1, §4.4)

**Quái** (nhánh AI mới chỉ bật theo khóa riêng của hàng chương 3 — quái chương 1–2 không đổi RNG, trạng thái hay băm):

| Quái | AI | Khóa bật nhánh | Đọc cho view / bot |
|---|---|---|---|
| Nấm Độc `nam_doc` | `BurstAI` (`ai/ban_toa.gd`) | `may_doc` > 0 → `on_death` gọi `props.add_cloud(...)` (20 px, 3 s, 8 × phòng mỗi 0,5 s, chỉ hại người chơi) | Telegraph vòng soft lúc phồng (như Sứa) |
| Rễ Quỷ `re_quy` | `AmbushAI` (`ai/don_tho.gd`) | `kieu = "chui_dat"` → `burrow = true`; HIEN (bắn 1 viên sau `ban_sau`) → MO (chui `chui` s, `anim` "windup") → AN (`targetable` false, ở dưới chân người chơi, Telegraph vòng đỏ `ban_kinh_troi` px `bao_truoc` s) → trồi (`damage_player(..., "troi_len")`) | `mode`, `burrow_spot(enemy, world)`, `enemy_action` `chui / nut_dat / troi_len` |
| Ong Vò Vẽ `ong_vo_ve` | `FlyAI` (`ai/bay.gd`) | `kieu_bay = "vong_quanh"` → `orbit = true`: `Orbit.VONG` (vòng `ban_kinh_vong` px quanh người chơi `vong` s + `cach_lao` × thứ tự trong bầy) → `NHAY` (vạch Telegraph `rung` s) → `LAO` (`toc_lao` px/s, `thoi_gian_lao` s, `enemy_dash`) | `orbit_mode`, `orbit_rank`; hàng `ngoai_tran: true` → `Spawner.capped_count` không tính (02 §5.7) |
| Khỉ Ném Quả `khi_nem` | `LobAI` (`ai/nem_vong.gd`, mới) | — | `mode` (`NHAY/CHO/NEM`), `targets` (tâm vòng quả), `throw_progress()` 0..1 (−1 khi không ném) — WorldView vẽ quả theo cung; đòn `qua_roi`. Hàng `can_diem_h: 3` → `Spawner.allowed_kinds` bỏ sơ đồ có < 3 điểm `h` (`Spawner.high_points(room_row)`) |
| Mộc Nhân `moc_nhan` | `RushAI` + `BurstAI` | `vong_dam` > 0 → vòng đỏ (không soft) lúc phồng, hết thì `damage_player(..., "dam_dat")` + `so_vien` viên; `RushAI` đứng yên khi `vars.dung` | `enemy_action dam_dat {pos, radius}` |
| Mầm Gỗ `mam_go` | `RushAI` (rung 0) | — (quái phụ Mộc Tinh, `gia` null) | — |

**Lưới**: `Grid.GONG` (`G`, chiêng rừng trên giá: chặn đi, không chặn đạn; `grid.gong_cells`) và `Grid.ROOT` (không ký tự: ô `t` chương 3 đang là tường
rễ — chặn đi + đạn). Hai loại thêm cuối enum (băm chương 1–2 không đổi).

**Vật** (`vat_the.json › theo_chuong.3`, `may_doc`, `chieng`; phần băm chương 3 chỉ khi `props.c3_on`):

| Thành phần | Ý nghĩa |
|---|---|
| `props.cloud_mode` | `vo_dau.may_doc` = 1: nấm phấn `x` vỡ → ngòi 0,6 s (vòng đỏ 24 px) → `add_cloud` thay cho nổ; `prop_exploded` kèm `may_doc: true` |
| `props.add_cloud(world, at, r, seconds, dmg_player, dmg_enemy, owner_kind, period_s = -1)` | Thả mây độc: `clouds` += `[x, y, r, bước còn, st người chơi, st quái, uid Telegraph, nhịp]`; Telegraph vòng **soft** có `damage` (bot tránh, TelegraphView không vẽ — WorldView vẽ mây tím xanh); sự kiện `cloud_started`. Nhịp đầu sau một chu kỳ trong mây; đòn `may_doc` (vật, `meo.json › vat.may_doc`) |
| `props.cloud_at(p, hb) -> int` | Chỉ số mây chứa điểm (−1 nếu không) |
| `props.root_walls` | `trieu.re_tuong` = 1: ô `t` theo nhịp `trieu` (khô 5 s → `bao_truoc` 0,8 s → 3 s) nhưng lúc "dâng" thành `Grid.ROOT` (trừ ô có người chơi / quái chồng lên), hết thì về `t`; `props.root_cells`; `tide_changed` kèm `re: true, cells`; `grid.tide_wet` luôn false. Sạch phòng: rễ rút |
| `props.nest_heal` | `so_tai_tuong.hoi_mau` (0,05): `z` tổ ong mật luôn mở — đạn ta trúng → `heal_player(5% máu tối đa)`, `clam_pearl kind "to_ong"`, mỗi tổ một lần |
| `props.strike_gong(world, k) -> int`, `props.gong_ready(k)`, `props.gong_cd` | Chiêng `G` thứ k: người chơi (cả đầu rồng) cách tâm ô ≤ `chieng.tam` (20) px → đánh: mọi quái thường trong `ban_kinh` (48) px bị đẩy `day_lui` (24) px + Choáng `choang` (1) s (`Status.apply_stun(..., true)`); nghỉ `hoi` (12) s; sự kiện `gong_struck {cell, pos, radius, hits, cooldown}` |

**Long Châu** (`vu_khi.json › long_chau`; `LoDuc.state` → `khoa` / `mo_duoc` khi thắng chương 3 Thường): `he_so_st` 0,8, `dan {loai: "long_chau", toc 160,
ban_kinh 4, hinh 3, quay 180, tam_tim 160, cham 0,15, cham_giay 1, song_toi_da 4}`, `cap3.cham` 0,25, `cap5 {nay 2, nay_he_so 0,8, nay_ban_kinh 96}`,
`xuyen_giap_them_st` 0,15. Stats chỉ khi cầm: `pearl_turn` (rad/s), `pearl_slow`, `pearl_slow_s`, `pearl_hops`, `pearl_hop_k`, `pearl_seek`, `pearl_hop_r`,
`pearl_life`, `pearl_pierce_bonus`.

| Thành phần | Ý nghĩa |
|---|---|
| `World._make_pearl(pb, i)` | Viên vừa bắn: cờ `F_HOMING` (khiên Yêu Binh không chặn; BulletView vẽ `dan/long_chau.png`), `owner` = quái đang ngắm, bỏ nảy tường; `pierce` = `pearl_hops`, `pierce_k` = `pearl_hop_k`; Xuyên Giáp ×1,15 |
| `World._steer_pearls()` | Mỗi bước trước `player_bullets.advance`: lái về `owner` (mất / đã trúng → `_pearl_target`: quái gần nhất chưa trúng có đường bắn trong `pearl_seek` px, sau lần trúng đầu trong `pearl_hop_r` px), quay ≤ `pearl_turn` mỗi giây (×3 khi mục tiêu trong vòng quay tối thiểu v/ω — không bay vòng mãi); quá `pearl_life` s thì tan |
| Trúng | `Status.apply_slow(pearl_slow, pearl_slow_s)`; còn `pierce` (cấp 5) → đổi hướng ngay về mục tiêu kế, không có thì tan |

**View**: `WorldView._draw_c3` (lớp `Chuong3`, dưới nhân vật): đất rễ / vạch nứt / tường rễ, mây độc, chiêng (sáng = sẵn sàng, mờ + cung hồi khi nghỉ, sóng
âm 0,4 s), vật chương 3 chưa có tờ `vat_the/c3_goc_muc.png`, `c3_nam_phan.png`, `c3_to_ong.png` (vẽ thay). `WorldView.weapon_row(id)`: hàng tờ cầm tay theo
`khung_hinh.json › vu_khi_tay.vu_khi` (sửa lỗi cũ: mọi vũ khí vẽ như Lao Đồng).
