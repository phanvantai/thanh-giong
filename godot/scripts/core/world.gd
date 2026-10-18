class_name World
extends RefCounted
## Mô phỏng thuần của một lượt chơi (docs/07 §3.1, §8). Không Node, không Time/OS, không RNG toàn cục.
## `step(InputFrame)` tiến đúng 1 bước = 1/60 s và trả danh sách sự kiện (Events). Khi đang chờ quyết định
## (`is_awaiting()`), `step()` không tiến đồng hồ; đưa quyết định vào bằng `apply_decision(RunDecision)`.
## Tất định: cùng tiêu đề lượt + cùng chuỗi InputFrame + cùng chuỗi RunDecision → cùng `state_hash()`.
##
## Dùng:
##   var w := World.new(); w.start(header)            # header: RunState.to_header() / bản phát lại
##   while ...: var ev := w.step(frame)
##   if w.is_awaiting(): w.apply_decision(RunDecision.new(w.step_index, "card", 0))
##   Lưu đầu phòng: w.room_snapshot (Dictionary, var_to_str) → World.new().restore(snapshot)

const DT: float = 1.0 / 60.0
const STEPS_PER_SECOND: int = 60
const PLAYER_BULLET_CAP: int = 160
const ENEMY_BULLET_CAP: int = 256
const SKILL_EFFECTS_PATH := "res://scripts/core/skill_effects.gd"

enum Phase { PLAYING, AWAITING_DECISION, OVER }

var rules: RulesData
var state: RunState
var rng: RngStreams
var grid: Grid
var player: Player
var skills: Skills
var enemies: Array[Enemy] = []
var player_bullets: BulletManager
var enemy_bullets: BulletManager
var telegraphs: Array[Telegraph] = []
var room: RoomRunner
## Móc hiệu ứng kỹ năng (luồng C, scripts/core/skill_effects.gd). null nếu chưa có. Hàm (đều tùy chọn, tham số đầu là World):
## on_pick(w, id), modify_stats(w, stats: Dictionary), on_fire(w, volley: Array[Dictionary]), on_hit(w, hit: Damage.Hit, enemy),
## on_kill(w, enemy), on_damaged(w, hit) (đặt hit.blocked / hit.dodged), on_room_clear(w), tick(w).
var skill_effects: Object = null

var step_index: int = 0
var phase: int = Phase.PLAYING
var awaiting_kind: String = ""
var awaiting_options: Variant = null
var result: String = ""               # "thang" | "thua" | "bo" khi phase == OVER
var room_serial: int = 0              # tăng mỗi lần vào phòng (kịch bản `cho_phong`)
var enemy_bullet_cap: int = 30        # trần đạn địch của chương (02 §5.4)
var strict: bool = false              # test: quyết định sai thì push_error
var last_error: String = ""
var room_snapshot: Dictionary = {}    # trạng thái đầu phòng gần nhất (SaveIO ghi)

var _events: Array[Dictionary] = []
var _next_uid: int = 1
var _next_telegraph_uid: int = 1
var _pending_room_build: bool = false  # nạp từ lưu khi đang chờ hồi sinh: dựng phòng sau khi hồi sinh


## Đổi giây → số bước (làm tròn).
static func steps(seconds: float) -> int:
	return maxi(0, roundi(seconds * STEPS_PER_SECOND))


# =====================================================================================================
# Khởi tạo
# =====================================================================================================

## Bắt đầu lượt mới từ tiêu đề (RunState.to_header() hoặc tiêu đề bản phát lại).
func start(header: Dictionary, p_rules: RulesData = null) -> void:
	rules = p_rules if p_rules != null else RulesData.get_default()
	state = RunState.from_header(header)
	rng = RngStreams.new(state.seed_value)
	_init_common()
	state.rerolls_free = int(RulesData.num(rules.player, "doi_the/mien_phi_goc", 1.0))
	player.hp_max = int(rules.p("mau_toi_da", 100.0))
	player.hp = player.hp_max
	player.long_khi = 0.0
	step_index = 0
	_enter_room(0)


## Tiếp tục từ trạng thái đầu phòng đã lưu (`room_snapshot`). Nếu `cho_hoi_sinh` thì vào thẳng chờ quyết định hồi sinh.
func restore(snapshot: Dictionary, p_rules: RulesData = null) -> void:
	rules = p_rules if p_rules != null else RulesData.get_default()
	state = RunState.from_dict(snapshot)
	rng = RngStreams.new(state.seed_value)
	rng.set_state(state.rng_state)
	_init_common()
	skills.from_dict(state.skills)
	player.hp_max = state.hp_max
	player.hp = state.hp
	player.long_khi = state.long_khi
	player.shots_fired = state.shots_fired
	_recompute_stats()
	step_index = state.step_index
	room_snapshot = snapshot.duplicate(true)
	room_serial = 1
	if state.awaiting_revive:
		_pending_room_build = true
		grid = Grid.new()
		player.state = Player.State.DEAD
		player.hp = 0
		if _can_revive():
			_begin_decision(RunDecision.REVIVE, _revive_options())
		else:
			_end_run("thua")
	else:
		_build_room()


func _init_common() -> void:
	grid = Grid.new()
	player = Player.new()
	skills = Skills.new()
	enemies.clear()
	player_bullets = BulletManager.new(PLAYER_BULLET_CAP)
	enemy_bullets = BulletManager.new(ENEMY_BULLET_CAP)
	telegraphs.clear()
	room = RoomRunner.new()
	phase = Phase.PLAYING
	awaiting_kind = ""
	awaiting_options = null
	result = ""
	_events.clear()
	enemy_bullet_cap = int(rules.chapter(state.chapter).get("tran_dan", 30))
	skill_effects = null
	if ResourceLoader.exists(SKILL_EFFECTS_PATH):
		var scr: GDScript = load(SKILL_EFFECTS_PATH) as GDScript
		if scr != null and scr.can_instantiate():
			skill_effects = scr.new()
	_recompute_stats()


## Tính lại chỉ số người chơi từ data + vũ khí (+ kỹ năng qua SkillEffects.modify_stats).
func _recompute_stats() -> void:
	var w: Dictionary = rules.weapons.get(state.weapon_id, {})
	var dan: Dictionary = w.get("dan", {})
	var s := {
		"atk_base": rules.p("cong", 10.0),
		"atk_flat": 0.0,
		"atk_pct": 0.0,
		"weapon_level": state.weapon_level(),
		"level_coef": float(rules.weapon_meta.get("he_so_moi_cap", 0.08)),
		"w_dmg": float(w.get("he_so_st", 1.0)),
		"attack_speed": rules.p("toc_danh", 1.2) * float(w.get("he_so_toc", 1.0)),
		"move_speed": rules.p("toc_chay", 72.0),
		"crit_chance": rules.p("chi_mang", 0.05),
		"crit_mult": rules.p("st_chi_mang", 2.0),
		"crit_bonus": 0.0,
		"reduce_pct": 0.0,
		"reduce_cap": rules.p("tran_giam_st", 0.6),
		"lk_mult": 1.0,
		"hb_bullet": rules.p("hb_dan", 4.0),
		"hb_wall": rules.p("hb_tuong", 5.0),
		"invuln_after_hit": rules.p("bat_tu_sau_trung", 0.6),
		"near_pad": rules.p("dem_ne", 6.0),
		"bullet_speed": float(dan.get("toc", 220)),
		"bullet_radius": float(dan.get("ban_kinh", 3)),
		"bullet_pierce": int(dan.get("xuyen", 0)),
		"bullet_kind": int(dan.get("hinh", 0)),
		# Nhịp điều khiển (02 §2.2, §3) — đệm sẵn ở đây để Player không tra data mỗi bước.
		"accel_time": rules.p("tang_toc", 0.06),
		"stop_time": rules.p("dung", 0.04),
		"stand_steps": steps(rules.p("dung_yen_de_danh", 0.08)),
		"windup_steps": maxi(1, steps(rules.p("ra_tay", 0.10))),
		"lk_max": rules.p("long_khi/toi_da", 100.0),
		"lk_per_s": rules.p("long_khi/moi_giay_danh", 3.0),
		"dragon_steps": steps(rules.p("long_khi/hoa_rong_thoi_gian", 2.0)),
		"dragon_speed": rules.p("long_khi/hoa_rong_toc", 170.0),
		"dragon_invuln_steps": steps(rules.p("long_khi/bat_tu_sau_hoa_rong", 0.4)),
	}
	if skill_effects != null and skill_effects.has_method("modify_stats"):
		skill_effects.call("modify_stats", self, s)
	player.stats = s


# =====================================================================================================
# Phòng
# =====================================================================================================

## Vào phòng `state.room_index`: chụp trạng thái đầu phòng (để lưu) rồi dựng phòng.
## `next_step` = bước mô phỏng sẽ chạy tiếp theo (bản lưu nạp lại bắt đầu từ đây).
func _enter_room(next_step: int) -> void:
	state.hp = player.hp
	state.hp_max = player.hp_max
	state.long_khi = player.long_khi
	state.shots_fired = player.shots_fired
	state.skills = skills.to_dict()
	state.rng_state = rng.get_state()
	state.step_index = next_step
	state.awaiting_revive = false
	room_snapshot = state.to_dict()
	room_serial += 1
	_build_room()


func _build_room() -> void:
	enemies.clear()
	player_bullets.clear()
	player_bullets.next_id = 1
	enemy_bullets.clear()
	enemy_bullets.next_id = 1
	telegraphs.clear()
	_next_uid = 1
	_next_telegraph_uid = 1
	_pending_room_build = false
	phase = Phase.PLAYING
	awaiting_kind = ""
	awaiting_options = null
	room = RoomRunner.new()
	room.enter(self)


func _exit_room() -> void:
	push_event(Events.ROOM_EXITED, {"room": state.room_index})
	state.room_index += 1
	if state.room_index > int(rules.b("so_phong", 20.0)):
		state.room_index -= 1
		_end_run("thang")
		return
	_enter_room(step_index)


func _end_run(p_result: String) -> void:
	phase = Phase.OVER
	result = p_result
	awaiting_kind = ""
	awaiting_options = null
	push_event(Events.RUN_ENDED, {"result": p_result, "room": state.room_index})


# =====================================================================================================
# Bước mô phỏng
# =====================================================================================================

func is_awaiting() -> bool:
	return phase == Phase.AWAITING_DECISION


func is_over() -> bool:
	return phase == Phase.OVER


## Tiến 1 bước. Đang chờ quyết định hoặc đã hết lượt thì không làm gì (chỉ trả sự kiện còn đọng).
func step(f: InputFrame) -> Array[Dictionary]:
	if phase != Phase.PLAYING:
		return _flush()
	player.tick(self, f)
	_tick_enemies()
	_separate_enemies()
	_tick_telegraphs()
	player_bullets.advance(DT)
	enemy_bullets.advance(DT)
	_collide_player_bullets()
	_collide_enemy_bullets()
	_contact_damage()
	_spikes()
	_remove_dead()
	if skill_effects != null and skill_effects.has_method("tick"):
		skill_effects.call("tick", self)
	var exit := false
	if phase == Phase.PLAYING:
		exit = room.tick(self)
	step_index += 1
	if exit and phase == Phase.PLAYING:
		_exit_room()
	return _flush()


func push_event(type: String, fields: Dictionary = {}) -> void:
	_events.append(Events.make(type, fields))


## Lấy (và xóa) sự kiện đang đọng — sinh bởi start/restore/apply_decision ngoài step().
func take_events() -> Array[Dictionary]:
	return _flush()


func _flush() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


func alloc_uid() -> int:
	var u := _next_uid
	_next_uid += 1
	return u


func add_enemy(e: Enemy) -> void:
	enemies.append(e)
	for a in e.ai:
		a.setup(e, self)
	push_event(Events.ENEMY_SPAWN_STARTED, {"uid": e.uid, "kind": e.kind, "pos": e.pos, "elite": e.elite})


func _tick_enemies() -> void:
	var n := enemies.size()  # quái AI thêm trong bước này bắt đầu từ bước sau
	for i in n:
		var e := enemies[i]
		if not e.alive:
			continue
		if e.hit_flash_steps > 0:
			e.hit_flash_steps -= 1
		if e.spawn_steps > 0:
			e.spawn_steps -= 1
			if e.spawn_steps == 0:
				push_event(Events.ENEMY_SPAWNED, {"uid": e.uid})
			continue
		for a in e.ai:
			a.tick(e, self)


## Quái đẩy nhau nhẹ (tách tâm), không qua tường.
func _separate_enemies() -> void:
	var n := enemies.size()
	for i in n:
		var a := enemies[i]
		if not a.is_active() or a.boss:
			continue
		for j in range(i + 1, n):
			var b := enemies[j]
			if not b.is_active() or b.boss or a.flying != b.flying:
				continue
			var d := b.pos - a.pos
			var min_d := a.radius + b.radius
			var dist2 := d.length_squared()
			if dist2 >= min_d * min_d:
				continue
			var dist := sqrt(dist2)
			var dirv := d / dist if dist > 0.0001 else Vector2.RIGHT
			var push := (min_d - dist) * 0.25
			a.pos = grid.move_circle(a.pos, -dirv * push, a.radius, a.flying)
			b.pos = grid.move_circle(b.pos, dirv * push, b.radius, b.flying)


func _tick_telegraphs() -> void:
	var keep: Array[Telegraph] = []
	for t in telegraphs:
		t.time_left -= DT
		if t.time_left <= 0.0:
			continue
		if t.owner_uid != 0:
			var o := find_enemy(t.owner_uid)
			if o == null or not o.alive:
				continue
		keep.append(t)
	telegraphs = keep


func _remove_dead() -> void:
	var any_dead := false
	for e in enemies:
		if not e.alive:
			any_dead = true
			break
	if not any_dead:
		return
	var keep: Array[Enemy] = []
	for e in enemies:
		if e.alive:
			keep.append(e)
	enemies = keep


# =====================================================================================================
# Đánh
# =====================================================================================================

func has_live_enemies() -> bool:
	for e in enemies:
		if e.alive:
			return true
	return false


## Số quái còn sống (kể cả đang hiện). include_minions=false: không tính quái phụ (trần 12, 02 §5.7).
func alive_enemy_count(include_minions: bool) -> int:
	var n := 0
	for e in enemies:
		if e.alive and (include_minions or not e.minion):
			n += 1
	return n


func find_enemy(uid: int) -> Enemy:
	for e in enemies:
		if e.uid == uid:
			return e
	return null


## Mục tiêu tự ngắm (02 §2.2): quái gần nhất có đường bắn thẳng; không có thì quái gần nhất. Không tính quái đang hiện.
func select_target(from: Vector2) -> Enemy:
	var best_los: Enemy = null
	var best_los_d := INF
	var best_any: Enemy = null
	var best_any_d := INF
	for e in enemies:
		if not e.is_targetable():
			continue
		var ap := e.aim_point()
		var d := from.distance_squared_to(ap)
		if d < best_any_d:
			best_any_d = d
			best_any = e
		if d < best_los_d and grid.line_of_sight(from, ap):
			best_los_d = d
			best_los = e
	return best_los if best_los != null else best_any


## Bắn một đòn chính về mục tiêu đang ra tay (Player gọi khi hết 0,10 s ra tay). Mục tiêu chết trong lúc ra tay thì
## chọn lại; không còn quái nào chọn được thì **hủy đòn** (không bắn vào khoảng trống, không tính đòn) và trả false.
func fire_player_volley() -> bool:
	var t := find_enemy(player.target_uid)
	if t == null or not t.is_targetable():
		t = select_target(player.pos)
	if t == null:
		push_event(Events.ATTACK_CANCELLED, {"reason": "no_target"})
		return false
	var dir := player.facing
	var d := t.aim_point() - player.pos
	if d.length_squared() > 0.0001:
		dir = d.normalized()
	player.facing = dir
	var volley: Array[Dictionary] = [{"dir": dir, "k": 1.0, "offset": Vector2.ZERO}]
	if skill_effects != null and skill_effects.has_method("on_fire"):
		skill_effects.call("on_fire", self, volley)
	var s := player.stats
	var spd: float = s["bullet_speed"]
	var n := 0
	for shot in volley:
		var sdir: Vector2 = shot["dir"]
		var off: Vector2 = shot.get("offset", Vector2.ZERO)
		var k: float = shot.get("k", 1.0)
		var i := player_bullets.spawn(player.pos + off, sdir * spd, s["bullet_radius"], float(s["w_dmg"]) * k,
			int(shot.get("kind", s["bullet_kind"])), int(shot.get("pierce", s["bullet_pierce"])), int(shot.get("flags", 0)))
		if i >= 0:
			n += 1
	push_event(Events.ATTACK_FIRED, {"count": n, "dir": dir})
	if n > 0:
		push_event(Events.BULLET_SPAWNED, {"side": "player", "count": n})
	return true


func _collide_player_bullets() -> void:
	var pb := player_bullets
	var i := pb.count - 1
	while i >= 0:
		var p := pb.pos[i]
		if grid.blocks_bullet(Grid.cell_of(p)):
			push_event(Events.BULLET_BLOCKED, {"side": "player", "pos": p})
			pb.remove_at(i)
			i -= 1
			continue
		var r := pb.radius[i]
		for e in enemies:
			if not e.is_targetable() or pb.has_hit(i, e.uid):
				continue
			var rr := r + e.radius
			if p.distance_squared_to(e.pos) > rr * rr:
				continue
			var blocked := false
			for a in e.ai:
				if a.blocks_bullet(e, self, p, pb.vel[i], pb.flags[i]):
					blocked = true
			if blocked:
				pb.remove_at(i)
				break
			_bullet_hits_enemy(e, pb.damage[i], p)
			pb.add_hit(i, e.uid)
			if pb.pierce[i] > 0:
				pb.pierce[i] -= 1
			else:
				pb.remove_at(i)
				break
		i -= 1


## Tia đạn ta trúng quái: ST = ATK × (W×K) × C × M × V.
func _bullet_hits_enemy(e: Enemy, wk: float, at: Vector2) -> void:
	var s := player.stats
	var crit := Damage.roll_crit(rng.combat, float(s["crit_chance"]))
	var c := Damage.crit_factor(crit, float(s["crit_mult"]), float(s["crit_bonus"]))
	var v := 1.0
	for a in e.ai:
		v *= a.damage_factor(e, self, at)
	var raw := Damage.weapon_hit_raw(player.attack_value(), 1.0, wk, c, 0.0, v)
	damage_enemy(e, raw, crit, "dan", at)


## Gây sát thương cho quái (mọi nguồn). Trả Hit (null nếu quái không nhận được).
func damage_enemy(e: Enemy, raw: float, crit: bool, source: String, at: Vector2) -> Damage.Hit:
	if not e.is_active():
		return null
	var hit := Damage.Hit.new()
	hit.raw = raw
	hit.amount = Damage.finalize(raw)
	hit.crit = crit
	hit.source = source
	hit.target_uid = e.uid
	hit.pos = at
	e.hp -= hit.amount
	e.hit_flash_steps = 2
	push_event(Events.ENEMY_HIT, {"uid": e.uid, "amount": hit.amount, "crit": crit, "pos": at, "source": source})
	for a in e.ai:
		a.on_damaged(e, self, hit)
	if skill_effects != null and skill_effects.has_method("on_hit"):
		skill_effects.call("on_hit", self, hit, e)
	if e.hp <= 0.0 and e.alive:
		kill_enemy(e)
	return hit


func kill_enemy(e: Enemy) -> void:
	e.alive = false
	e.hp = 0.0
	for a in e.ai:
		a.on_death(e, self)
	push_event(Events.ENEMY_KILLED, {"uid": e.uid, "kind": e.kind, "pos": e.pos, "elite": e.elite, "boss": e.boss})
	if e.elite:
		player.add_long_khi(self, rules.p("long_khi/moi_tinh_anh", 4.0))
	if skill_effects != null and skill_effects.has_method("on_kill"):
		skill_effects.call("on_kill", self, e)


## AI bắn một viên đạn địch. `dmg` = enemy.bullet_damage (đã nhân phòng/độ khó/Tinh Anh). Trả -1 nếu chạm trần đạn.
func spawn_enemy_bullet(p: Vector2, v: Vector2, r: float, dmg: float, kind_id: int = 0, flag_bits: int = 0) -> int:
	if enemy_bullets.count >= enemy_bullet_cap:
		return -1
	var i := enemy_bullets.spawn(p, v, r, dmg, kind_id, 0, flag_bits)
	if i >= 0:
		push_event(Events.BULLET_SPAWNED, {"side": "enemy", "count": 1})
	return i


## Tốc đạn địch theo độ khó, có trần (02 §5.3, §9).
func enemy_bullet_speed(base: float, is_boss: bool = false) -> float:
	var dk: Dictionary = (rules.budget.get("do_kho", {}) as Dictionary).get(state.difficulty, {})
	var spd := base * float(dk.get("toc_dan", 1.0))
	var caps: Dictionary = rules.budget.get("tran_toc_dan", {})
	var key := "trum" if is_boss else "quai"
	if state.difficulty == "ac_mong":
		key += "_ac_mong"
	if caps.has(key):
		spd = minf(spd, float(caps[key]))
	return spd


func add_telegraph(t: Telegraph) -> Telegraph:
	t.uid = _next_telegraph_uid
	_next_telegraph_uid += 1
	telegraphs.append(t)
	push_event(Events.TELEGRAPH_STARTED, {"uid": t.uid, "kind": t.kind, "owner": t.owner_uid})
	return t


func clear_enemy_bullets() -> void:
	if enemy_bullets.count > 0:
		push_event(Events.BULLETS_CLEARED, {"side": "enemy", "count": enemy_bullets.count})
	enemy_bullets.clear()


func _collide_enemy_bullets() -> void:
	var eb := enemy_bullets
	var s := player.stats
	var hb: float = s["hb_bullet"]
	var pad: float = s["near_pad"]
	var i := eb.count - 1
	while i >= 0:
		var p := eb.pos[i]
		var fl := eb.flags[i]
		if grid.blocks_bullet(Grid.cell_of(p)):
			if (fl & BulletManager.F_NEAR) != 0 and (fl & BulletManager.F_NEAR_DONE) == 0:
				_near_miss(i)
			push_event(Events.BULLET_BLOCKED, {"side": "enemy", "pos": p})
			eb.remove_at(i)
			i -= 1
			continue
		var hit_r := hb + eb.radius[i]
		var d2 := p.distance_squared_to(player.pos)
		if d2 <= hit_r * hit_r:
			if player.is_vulnerable() and damage_player(eb.damage[i], "dan", p):
				eb.remove_at(i)
				i -= 1
				continue
			eb.flags[i] = fl | BulletManager.F_NEAR_DONE
		elif d2 <= (hit_r + pad) * (hit_r + pad):
			if (fl & BulletManager.F_NEAR_DONE) == 0:
				eb.flags[i] = fl | BulletManager.F_NEAR
		elif (fl & BulletManager.F_NEAR) != 0 and (fl & BulletManager.F_NEAR_DONE) == 0:
			_near_miss(i)
		i -= 1


## Viên đạn i vừa lướt qua vùng "Né!" mà không trúng (02 §4.3).
func _near_miss(i: int) -> void:
	enemy_bullets.flags[i] = enemy_bullets.flags[i] | BulletManager.F_NEAR_DONE
	if not player.is_vulnerable() or player.near_miss_cd_steps > 0:
		return
	player.near_miss_cd_steps = steps(rules.p("ne_noi_nghi", 0.5))
	push_event(Events.NEAR_MISS, {"pos": enemy_bullets.pos[i]})
	player.add_long_khi(self, rules.p("long_khi/moi_ne", 2.0))


func _contact_damage() -> void:
	if not player.is_vulnerable():
		return
	var hb: float = player.stats["hb_bullet"]
	for e in enemies:
		if not e.is_active() or not e.contact_enabled or e.contact_damage <= 0.0:
			continue
		var rr := e.radius + hb
		if e.pos.distance_squared_to(player.pos) <= rr * rr:
			if damage_player(e.contact_damage, "cham:" + e.kind, e.pos):
				return


## Gai `^` (02 §4.2): bước lên là trúng ngay, rồi mỗi `gai_chu_ky` (0,5 s) một lần. Gai **tôn trọng bất tử 0,6 s sau trúng**
## (một đòn gai cũng cho bất tử như mọi đòn khác, 02 §4.1): nhịp tới hạn lúc còn bất tử thì hoãn tới bước đầu tiên hết bất tử
## (không bỏ hẳn) → đứng yên trên gai thực tế trúng mỗi 0,6 s. Cách hiểu này chờ trưởng thiết kế chốt (bao-cao/giao-viec.md).
## `player.spike_steps` = số bước còn lại tới nhịp gai kế (0 = tới hạn); rời gai thì về 0.
func _spikes() -> void:
	if player.state == Player.State.DRAGON or player.state == Player.State.DEAD:
		return
	if grid.tile(Grid.cell_of(player.pos)) != Grid.SPIKE:
		player.spike_steps = 0
		return
	if player.spike_steps > 0:
		player.spike_steps -= 1
	if player.spike_steps > 0 or not player.is_vulnerable():
		return
	var ch := rules.chapter(state.chapter)
	player.spike_steps = maxi(1, steps(float(ch.get("gai_chu_ky", 0.5))))
	damage_player(float(ch.get("gai_st", 8)), "gai", player.pos)


## Người chơi nhận đòn (`raw` đã nhân phòng/độ khó/Tinh Anh). Trả true nếu thật sự mất máu.
func damage_player(raw: float, source: String, at: Vector2) -> bool:
	if not player.is_vulnerable():
		return false
	if bool(state.debug.get("bat_tu", false)):
		return false
	var hit := Damage.Hit.new()
	hit.raw = raw
	hit.source = source
	hit.pos = at
	if skill_effects != null and skill_effects.has_method("on_damaged"):
		skill_effects.call("on_damaged", self, hit)
	if hit.blocked or hit.dodged:
		return false
	var s := player.stats
	hit.amount = Damage.to_player(raw, 1.0, 1.0, float(s["reduce_pct"]), float(s["reduce_cap"]))
	player.hp = maxi(0, player.hp - hit.amount)
	player.invuln_steps = steps(float(s["invuln_after_hit"]))
	push_event(Events.PLAYER_HIT, {"amount": hit.amount, "source": source, "pos": at, "hp": player.hp})
	if player.hp <= 0:
		_on_player_died(source)
	return true


func heal_player(amount: int) -> void:
	var before := player.hp
	player.hp = mini(player.hp_max, player.hp + maxi(0, amount))
	if player.hp != before:
		push_event(Events.PLAYER_HEALED, {"amount": player.hp - before, "hp": player.hp})


func _on_player_died(source: String) -> void:
	player.state = Player.State.DEAD
	player.vel = Vector2.ZERO
	state.awaiting_revive = true
	room_snapshot["cho_hoi_sinh"] = true
	push_event(Events.PLAYER_DIED, {"source": source})
	# Long Mạch Hộ Mệnh (Mặt Trống) tự hồi sinh — M2.
	if _can_revive():
		_begin_decision(RunDecision.REVIVE, _revive_options())
	else:
		_end_run("thua")


func _can_revive() -> bool:
	if state.challenge != null:
		return false
	return not state.revive_paid_used


func _revive_options() -> PackedStringArray:
	return PackedStringArray(["ad", "gem", "no"])


# =====================================================================================================
# Quyết định
# =====================================================================================================

func _begin_decision(kind: String, options: Variant) -> void:
	phase = Phase.AWAITING_DECISION
	awaiting_kind = kind
	awaiting_options = options
	push_event(Events.DECISION_NEEDED, {"kind": kind, "options": options})


## Mời chọn thẻ sau khi sạch phòng (RoomRunner gọi).
func offer_cards() -> void:
	var offer := Skills.draw_offer(rules, skills.stacks, state.unlocked_skills(), rng.cards)
	_begin_decision(RunDecision.CARD, offer)


## Áp một quyết định. Chỉ nhận quyết định hợp lệ với trạng thái chờ hiện tại (sai: trả false, `strict` thì push_error).
func apply_decision(d: RunDecision) -> bool:
	last_error = ""
	if d == null:
		return _reject("quyết định null")
	if d.kind == RunDecision.QUIT:
		if phase == Phase.OVER or str(d.value) != "abandon":
			return _reject("quit không hợp lệ")
		push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
		_end_run("bo")
		return true
	if phase != Phase.AWAITING_DECISION:
		return _reject("không chờ quyết định (%s)" % d.kind)
	if strict and d.step != step_index:
		return _reject("sai bước: quyết định ở %d, World ở %d" % [d.step, step_index])
	match d.kind:
		RunDecision.CARD:
			return _apply_card(d)
		RunDecision.REROLL:
			return _apply_reroll(d)
		RunDecision.REVIVE:
			return _apply_revive(d)
	return _reject("loại quyết định chưa hỗ trợ ở trạng thái '%s': %s" % [awaiting_kind, d.kind])


func _reject(msg: String) -> bool:
	last_error = msg
	if strict:
		push_error("World.apply_decision: " + msg)
	return false


func _apply_card(d: RunDecision) -> bool:
	if awaiting_kind != RunDecision.CARD:
		return _reject("không đang chọn thẻ")
	var offer: PackedStringArray = awaiting_options
	if not (d.value is int) or int(d.value) < 0 or int(d.value) >= offer.size():
		return _reject("chỉ số thẻ sai: %s" % str(d.value))
	var id := offer[int(d.value)]
	push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
	if id == Skills.HEAL_CARD:
		heal_player(roundi(player.hp_max * rules.p("the_hoi_mau", 0.15)))
	else:
		var n := skills.add(id)
		state.skills = skills.to_dict()
		if skill_effects != null and skill_effects.has_method("on_pick"):
			skill_effects.call("on_pick", self, id)
		_recompute_stats()
		push_event(Events.SKILL_TAKEN, {"id": id, "stacks": n})
	room.card_taken = true
	phase = Phase.PLAYING
	awaiting_kind = ""
	awaiting_options = null
	return true


func _apply_reroll(d: RunDecision) -> bool:
	if awaiting_kind != RunDecision.CARD:
		return _reject("đổi thẻ chỉ khi đang chọn thẻ")
	var max_total := int(RulesData.num(rules.player, "doi_the/toi_da", 4.0))
	if state.rerolls_used >= max_total:
		return _reject("hết lượt đổi thẻ")
	match str(d.value):
		"free":
			if state.rerolls_free <= 0:
				return _reject("hết lượt đổi miễn phí")
			state.rerolls_free -= 1
		"ad", "gem":
			if state.rerolls_free > 0:
				return _reject("phải dùng lượt miễn phí trước")
			if state.reroll_paid_used:
				return _reject("đã dùng lượt đổi trả phí")
			state.reroll_paid_used = true
		_:
			return _reject("giá trị reroll sai: %s" % str(d.value))
	state.rerolls_used += 1
	push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
	_begin_decision(RunDecision.CARD, Skills.draw_offer(rules, skills.stacks, state.unlocked_skills(), rng.cards))
	return true


func _apply_revive(d: RunDecision) -> bool:
	if awaiting_kind != RunDecision.REVIVE:
		return _reject("không đang chờ hồi sinh")
	var v := str(d.value)
	if v == "no":
		push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
		_end_run("thua")
		return true
	if v != "ad" and v != "gem":
		return _reject("giá trị revive sai: %s" % v)
	if not _can_revive():
		return _reject("hết quyền hồi sinh")
	push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
	state.revive_paid_used = true
	state.awaiting_revive = false
	# Bản lưu vẫn là trạng thái đầu phòng, nhưng phải mang quyền hồi sinh đã dùng (02 §10: 1 lần mỗi lượt) — RunController
	# ghi lại khi nhận PLAYER_REVIVED, nên tắt app sau khi hồi sinh không được hồi sinh trả phí lần nữa.
	room_snapshot["cho_hoi_sinh"] = false
	room_snapshot["hoi_sinh_tra_phi_da_dung"] = true
	var hp_back := maxi(1, roundi(player.hp_max * RulesData.num(rules.player, "hoi_sinh/mau", 0.5)))
	if _pending_room_build:
		# Nạp lại từ bản lưu lúc chết: vào lại đầu phòng với 50% máu (04 §8).
		player.state = Player.State.STANDING
		player.hp = hp_back
		_enter_room(step_index)
	else:
		player.state = Player.State.STANDING
		player.hp = hp_back
		player.invuln_steps = steps(RulesData.num(rules.player, "hoi_sinh/bat_tu", 2.0))
		clear_enemy_bullets()
		phase = Phase.PLAYING
		awaiting_kind = ""
		awaiting_options = null
	push_event(Events.PLAYER_REVIVED, {"how": v})
	return true


# =====================================================================================================
# Băm trạng thái
# =====================================================================================================

## Băm SHA-256 (hex) của mọi trạng thái ảnh hưởng luật. Dùng cho phát lại và test tất định.
func state_hash() -> String:
	var parts: Array = [step_index, phase, awaiting_kind, var_to_str(awaiting_options), result,
		state.to_dict(), skills.stacks, player.hash_parts(), grid.door_open, grid.cells, room.hash_parts(),
		rng.rule_state(), _next_uid, _next_telegraph_uid]
	for e in enemies:
		parts.append(e.hash_parts())
		for a in e.ai:
			if a.has_method("hash_parts"):
				parts.append(a.call("hash_parts"))
	parts.append(player_bullets.hash_parts())
	parts.append(enemy_bullets.hash_parts())
	for t in telegraphs:
		parts.append(t.hash_parts())
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(canonical(parts)))
	return ctx.finish().hex_encode()


## Dạng chuẩn để băm: Dictionary → mảng [khóa, giá trị] xếp theo khóa (thứ tự chèn và JSON/var_to_str không làm đổi băm);
## float có giá trị nguyên → int (JSON đọc mọi số thành float).
static func canonical(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v
		var keys: Array = d.keys()
		keys.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x) < str(y))
		var out: Array = []
		for k: Variant in keys:
			out.append([str(k), canonical(d[k])])
		return out
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(canonical(x))
		return out
	if v is float:
		var f: float = v
		if f == floorf(f) and absf(f) < 9.0e15:
			return int(f)
	return v
