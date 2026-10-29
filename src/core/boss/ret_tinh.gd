class_name RetTinhAI
extends BossBase
## Trùm phụ chương 3 — Rết Tinh (docs/03 §5.2, §6; dữ liệu `assets/data/trum/ret_tinh.json`). *Sáng tạo của game*.
## Sơ đồ `c3_phu` (Hang Rết: đất trống, 6 tảng đá). Ghép mảnh (Chain.from_parts `manh`): đầu 24 × 24 (chính, ×1, chạm 14) + 11 đốt
## 14 × 14 có chân (×0,5, chạm 8). Chuỗi bám vết đầu (`chain.auto_follow`, World kéo đầu theo `enemy.pos`). Không pha.
## Chu kỳ A → B → A → C, nghỉ `nghi_giua_don` giữa các đòn. Ác Mộng: chu kỳ không đổi, D gắn vào A (`ac_mong_them.gan_vao`).
##   A "bo_ziczac" — bò tổng `doan` × `so_doan` (130 × 3 = 390 px) ở `toc` (100 px/s) ≈ 3,9 s, từng đoạn thẳng ≤ `doan` (đá / tường
##     cắt ngắn đoạn thì bò thêm đoạn, tối đa 2 × `so_doan` đoạn). Đoạn kế rẽ `goc_re` (75°) xen kẽ hai phía
##     so với đoạn trước; đoạn phải đi trọn (không đâm tường / đá, bán kính `hb_di`) và không đi qua gần người chơi hơn `cach_nguoi_choi`
##     (28 px) — không có thì thử phía kia, quay ngược 105°, đi thẳng, quay lại; vẫn không có thì đoạn dài nhất (≥ 16 px). Mỗi lần rẽ
##     (cuối mỗi đoạn) **3 đốt cuối** (`so_dot_ban`) mỗi đốt bắn 2 viên vuông góc thân (hai bên) `toc_dan` 90 px/s, `st` 14.
##     Báo trước `bao_truoc` (0,5 s) trước lần rẽ: 3 đốt cuối nháy (`flash_parts`, view) + 6 vạch mảnh đúng đường 6 viên (vị trí đốt lúc
##     rẽ biết trước: đoạn ≥ chiều dài thân nên cả 3 đốt cuối nằm trên đoạn đang bò). Đoạn ngắn hơn thân → lần rẽ đó không bắn.
##     Chạm đầu 14 (chạm thân thường của mảnh chính).
##   B "chui_dat" — chui (`submerged`: không bị ngắm, mọi đốt tắt hitbox/chạm, `enemy_action "chui"`); vết nứt (`enemy.pos` dưới đất,
##     bắt đầu ở `crack_from`) chạy về chỗ người chơi trong `bong` (1,2 s; tốc = quãng còn / thời gian còn, trần `toc_toi_da`) → đứng yên,
##     vòng đỏ `ban_kinh` (20) `bao_truoc` (0,7 s) → trồi (`enemy_action "troi"`): người chơi trong vòng nhận `st` (26); thân dựng lại dọc
##     vết nứt sau đầu; nổi `noi` (0,6 s) rồi nghỉ. Mảnh trồi ngay trên người chơi: ân hạn không chạm tới khi người chơi ra khỏi vùng chạm
##     của mảnh đó (như Thuồng Luồng). Người chơi đang Hóa Rồng / rồng mới hết chưa đủ `cho_sau_rong` (1,2 s): vết nứt nằm im, đủ rồi
##     mới chạy lại trọn 1,2 s.
##   C "phun_doc" — ngẩng đầu `bao_truoc` (0,6 s; `head_up`) + 5 vạch mảnh theo đúng đường 5 viên (hướng chốt lúc ngẩng) → quạt
##     `so_vien` (5) viên `goc_quat` (60°) `toc_dan` 100 px/s, `st` 16.
##   D "vet_doc" (Ác Mộng, gắn vào A) — đầu bò mỗi `cach` (10 px) để lại một chấm độc (`poison_pts`, bán kính `ban_kinh` 8, sống `song`
##     1,5 s; view vẽ vệt tím xanh như mây độc của Nấm Độc); người chơi chạm chấm nào (≤ ban_kinh + hb đạn) mất `st` (8) mỗi `nhip` (0,5 s).
## Không ra đòn mới khi người chơi đang là rồng / vừa đáp chưa đủ `cho_sau_rong` (story 001: không đòn oan ngay sau khi đáp); đòn A đang
## bò thì lần rẽ trong lúc đó không mọc vạch, không bắn.
## Đọc cho view / bot: `stage`, `hinh` (bo | chui | ngang | nghi), `flash_parts` (chỉ số đốt đang nháy), `submerged`, `crack_from`,
## `head_up`, `poison_pts` + `poison_born` (bước World lúc sinh) + `poison_life_steps`, `forecast`.
## id đòn trong `player_hit.attack` / đạn: `ten` của đòn (bo_ziczac, chui_dat, phun_doc, vet_doc); chạm thân: "cham".

enum Stage { NONE, BO, CHUI, NUT, VONG, NOI, NGANG }

# ---------------------------------------------------------------- tham số
var calm_need: int = 72
var walk_r: float = 10.0
var tail_need: PackedFloat32Array = PackedFloat32Array()   # quãng vết từ đầu tới từng đốt bắn (3 đốt cuối)
var tail_idx: PackedInt32Array = PackedInt32Array()
var body_len: float = 124.0

# ---------------------------------------------------------------- trạng thái (băm)
var stage: int = Stage.NONE
var stage_steps: int = 0
var stage_len: int = 0
var intro_steps: int = 0
var calm_steps: int = 1 << 20
var submerged: bool = false
var head_up: bool = false
# A: đoạn đang bò
var leg_from: Vector2 = Vector2.ZERO
var leg_dir: Vector2 = Vector2.DOWN
var leg_len: float = 0.0
var leg_done: float = 0.0
var legs_left: int = 0
var crawl_left: float = 0.0              # px còn phải bò (doan × so_doan)
var turn_sign: int = 1
var leg_fire: bool = false
var leg_warned: bool = false
var shot_dirs: Array[Vector2] = []           # hướng 6 viên lần rẽ kế (cặp ±vuông góc từng đốt)
var shot_pos: PackedVector2Array = PackedVector2Array()
var flash_parts: PackedInt32Array = PackedInt32Array()
# B
var crack_from: Vector2 = Vector2.ZERO
var struck: bool = false
var contact_base: PackedFloat32Array = PackedFloat32Array()
var grace: PackedByteArray = PackedByteArray()
# C
var fan_dirs: Array[Vector2] = []
# D (Ác Mộng)
var poison_on: bool = false
var poison_walk: float = 0.0
var poison_pts: PackedVector2Array = PackedVector2Array()
var poison_born: PackedInt32Array = PackedInt32Array()
var poison_life_steps: int = 90
var poison_cd: int = 0


func _setup_boss(enemy: Enemy, world: World) -> void:
	calm_need = World.steps(float(params.get("cho_sau_rong", 1.2)))
	walk_r = float(params.get("hb_di", 10.0))
	enemy.chain = Chain.from_parts(params.get("manh", []), enemy.pos, Vector2.UP, Spawner.boss_damage_scale(world))
	enemy.radius = walk_r
	body_len = enemy.chain.total_length()
	contact_base = enemy.chain.contact.duplicate()
	grace = PackedByteArray()
	grace.resize(enemy.chain.size())
	_compute_tail(enemy)
	enemy.facing = Vector2.DOWN
	var intro: Dictionary = params.get("mo_dau", {}) if params.get("mo_dau") is Dictionary else {}
	intro_steps = -1 if float(intro.get("gam", 0.0)) > 0.0 else 0
	calm_steps = 0 if world.player.state == Player.State.DRAGON else 1 << 20
	poison_life_steps = World.steps(num("D", "song", 1.5))


## Quãng vết từ đầu tới `so_dot_ban` đốt cuối (cộng dồn `gap`).
func _compute_tail(enemy: Enemy) -> void:
	tail_need = PackedFloat32Array()
	tail_idx = PackedInt32Array()
	var ch := enemy.chain
	var n := mini(int(num("A", "so_dot_ban", 3.0)), ch.size() - 1)
	var acc := PackedFloat32Array([0.0])
	for i in range(1, ch.size()):
		acc.append(acc[i - 1] + ch.gap[i])
	for i in range(ch.size() - n, ch.size()):
		tail_idx.append(i)
		tail_need.append(acc[i])


func tick(enemy: Enemy, world: World) -> void:
	if world.player.state == Player.State.DRAGON:
		calm_steps = 0
	elif calm_steps < (1 << 20):
		calm_steps += 1
	super.tick(enemy, world)
	_release_grace(enemy, world)
	_tick_poison(enemy, world)


func _calm() -> bool:
	return calm_steps > calm_need


func _ready_for_next(_enemy: Enemy, world: World) -> bool:
	return intro_steps == 0 and not submerged and world.player.state != Player.State.DRAGON and _calm()


func _tick_rest(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	if intro_steps != 0:
		if intro_steps < 0:
			intro_steps = maxi(1, World.steps(float((params["mo_dau"] as Dictionary).get("gam", 1.0))))
			action(enemy, world, "gam")
			world.push_event(Events.BOSS_ROAR, {"uid": enemy.uid, "kind": enemy.kind})
		intro_steps -= 1
		enemy.anim = "attack" if intro_steps > World.steps(0.4) else "idle"
		return
	enemy.anim = "idle"
	var d := world.player.pos - enemy.pos
	if d.length_squared() > 0.01:
		enemy.facing = d.normalized()


func _name(id: String) -> String:
	return str(don(id).get("ten", id))


## Tư thế cho view (khung_hinh.json › trum/ret_tinh.png `tu_the`, luồng D): bo / chui / ngang / nghi.
var hinh: String:
	get:
		match stage:
			Stage.BO:
				return "bo"
			Stage.CHUI, Stage.NUT, Stage.VONG:
				return "chui"
			Stage.NGANG:
				return "ngang"
		return "nghi"


# ---------------------------------------------------------------- đòn

func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage_steps = 0
	enemy.vel = Vector2.ZERO
	match id:
		"A":
			stage = Stage.BO
			legs_left = maxi(1, int(num(id, "so_doan", 3.0))) * 2   # đoạn bị đá cắt ngắn thì bò thêm đoạn, tối đa gấp đôi
			crawl_left = num(id, "doan", 130.0) * float(maxi(1, int(num(id, "so_doan", 3.0))))
			turn_sign = 1 if world.rng.ai.randi() % 2 == 0 else -1
			var h := enemy.facing if enemy.facing.length_squared() > 0.0001 else Vector2.DOWN
			# Đoạn đầu: rẽ khỏi hướng đang nhìn (nhìn người chơi lúc nghỉ) → không bò thẳng vào người chơi.
			_plan_leg(enemy, world, id, h)
			enemy.anim = "walk"
			action(enemy, world, "bo")
		"B":
			stage = Stage.CHUI
			stage_len = maxi(1, World.steps(0.25))
			_set_submerged(enemy, true)
			crack_from = enemy.pos
			struck = false
			enemy.anim = "windup"
			action(enemy, world, "chui")
		"C":
			stage = Stage.NGANG
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
			head_up = true
			enemy.anim = "windup"
			var to := world.player.pos - enemy.pos
			var base := to.normalized() if to.length_squared() > 0.0001 else Vector2.DOWN
			enemy.facing = base
			var n := maxi(1, int(num(id, "so_vien", 5.0)))
			fan_dirs = AIKit.fan_dirs(base, n, num(id, "goc_quat", 60.0) / float(maxi(1, n - 1)))
			for dv in fan_dirs:
				world.add_telegraph(Telegraph.line(enemy.pos, dv, AIKit.ray_length(world.grid, enemy.pos, dv, num(id, "dai_vach_toi_da", 320.0)),
					num(id, "rong_vach", 6.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))
			action(enemy, world, "ngang_dau")
		_:
			stage = Stage.NONE
			stage_len = 1


func _begin_attached(_enemy: Enemy, _world: World, id: String, _base: String) -> void:
	if id == "D":
		poison_on = true
		poison_walk = 0.0


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match stage:
		Stage.BO:
			return _tick_crawl(enemy, world, id)
		Stage.CHUI:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				stage = Stage.NUT
				stage_steps = 0
				stage_len = maxi(1, steps_of(id, "bong", 1.2))
			return false
		Stage.NUT:
			if not _calm() or world.player.state == Player.State.DRAGON:
				stage_steps = 0   # rồng / vừa đáp: vết nứt nằm im, đủ chờ thì chạy lại trọn `bong`
				enemy.vel = Vector2.ZERO
				return false
			var left := maxi(1, stage_len - stage_steps + 1)
			var goal := world.player.pos
			var d := goal - enemy.pos
			var spd := minf(d.length() / (float(left) * World.DT), num(id, "toc_toi_da", 420.0))
			var old := enemy.pos
			if d.length() <= spd * World.DT:
				enemy.pos = goal
			elif d.length_squared() > 0.0001:
				enemy.pos += d.normalized() * spd * World.DT
			enemy.vel = (enemy.pos - old) / World.DT
			if stage_steps >= stage_len:
				enemy.pos = CaoChungAI.free_spot(world.grid, enemy.pos, walk_r)
				enemy.vel = Vector2.ZERO
				stage = Stage.VONG
				stage_steps = 0
				stage_len = maxi(1, steps_of(id, "bao_truoc", 0.7))
				world.add_telegraph(Telegraph.ring(enemy.pos, num(id, "ban_kinh", 20.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))
			return false
		Stage.VONG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				_emerge(enemy, world, id)
			return false
		Stage.NOI:
			enemy.vel = Vector2.ZERO
			enemy.anim = "attack" if stage_steps < 12 else "idle"
			if stage_steps >= stage_len:
				enemy.contact_enabled = true
				return true
			return false
		Stage.NGANG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				head_up = false
				enemy.anim = "attack"
				action(enemy, world, "phun_doc")
				for dv in fan_dirs:
					shoot(enemy, world, enemy.pos, dv, num(id, "toc_dan", 100.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
						int(num(id, "loai_dan", 0.0)), _name(id))
				return true
			return false
	return true


# ---------------------------------------------------------------- A: bò ziczac

## Chọn đoạn kế từ đầu, rẽ so với `h` (xem đầu file). Đặt leg_* và quyết lần rẽ cuối đoạn có bắn không.
func _plan_leg(enemy: Enemy, world: World, id: String, h: Vector2) -> void:
	var want := minf(num(id, "doan", 130.0), crawl_left)
	var g := deg_to_rad(num(id, "goc_re", 75.0))
	var s := float(turn_sign)
	var cands: Array[Vector2] = [h.rotated(s * g), h.rotated(-s * g), h.rotated(s * (PI - g)), h.rotated(-s * (PI - g)), h, -h]
	var keep := num(id, "cach_nguoi_choi", 28.0)
	var p := world.player.pos
	var best := Vector2.ZERO
	var best_len := -1.0
	var best_rank := 99
	for i in cands.size():
		var dv := cands[i].normalized()
		var l := AIKit.walk_ray_length(world.grid, enemy.pos, dv, want, walk_r, false)
		var full := l >= want - 0.01
		var safe := _seg_dist(p, enemy.pos, enemy.pos + dv * l) >= keep
		var rank := 0 if full and safe else (1 if full else (2 if safe else 3))
		if rank < best_rank or (rank == best_rank and rank >= 2 and l > best_len + 0.01):
			best_rank = rank
			best = dv
			best_len = l
	turn_sign = -turn_sign
	leg_from = enemy.pos
	leg_dir = best if best != Vector2.ZERO else Vector2.DOWN
	leg_len = maxf(0.0, best_len)
	crawl_left -= leg_len
	leg_done = 0.0
	legs_left -= 1
	leg_warned = false
	leg_fire = leg_len >= body_len and not tail_idx.is_empty()
	shot_dirs = []
	shot_pos = PackedVector2Array()
	flash_parts = PackedInt32Array()
	enemy.facing = leg_dir


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 <= 0.000001 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _tick_crawl(enemy: Enemy, world: World, id: String) -> bool:
	var stepd := num(id, "toc", 100.0) * enemy.speed_mult() * World.DT
	if leg_len < 16.0 or stepd <= 0.0:
		_clear_flash(world)
		return legs_left <= 0 or _next_leg(enemy, world, id)
	var remain := leg_len - leg_done
	var steps_left := int(ceil(remain / stepd - 0.0001))
	var warn := steps_of(id, "bao_truoc", 0.5)
	if leg_fire and not leg_warned and steps_left <= warn:
		leg_warned = true
		if _calm() and world.player.state != Player.State.DRAGON:
			_warn_turn(enemy, world, id, steps_left)
		else:
			leg_fire = false
	var old := enemy.pos
	leg_done = minf(leg_len, leg_done + stepd)
	enemy.pos = leg_from + leg_dir * leg_done
	enemy.vel = (enemy.pos - old) / World.DT
	enemy.facing = leg_dir
	if poison_on:
		poison_walk += enemy.pos.distance_to(old)
		var gap := maxf(1.0, num("D", "cach", 10.0))
		while poison_walk >= gap:
			poison_walk -= gap
			poison_pts.append(enemy.pos)
			poison_born.append(world.step_index)
	if leg_done >= leg_len - 0.0001:
		if leg_fire and leg_warned:
			_fire_turn(enemy, world, id)
		_clear_flash(world)
		return _next_leg(enemy, world, id)
	return false


## Hết đoạn: đoạn kế (trả true nếu không còn đoạn đi được → đòn xong).
func _next_leg(enemy: Enemy, world: World, id: String) -> bool:
	if legs_left <= 0 or crawl_left < 16.0:
		return true
	_plan_leg(enemy, world, id, leg_dir)
	if leg_len < 16.0:
		return true
	action(enemy, world, "re")
	return false


## Vị trí 3 đốt cuối lúc rẽ (trên đoạn đang bò) + vạch mảnh cho 6 viên.
func _warn_turn(enemy: Enemy, world: World, id: String, steps_left: int) -> void:
	var end := leg_from + leg_dir * leg_len
	var side := leg_dir.orthogonal()
	shot_pos = PackedVector2Array()
	shot_dirs = []
	flash_parts = tail_idx.duplicate()
	var secs := tele_seconds(maxi(1, steps_left))
	for k in tail_need.size():
		var at := end - leg_dir * tail_need[k]
		for dv: Vector2 in [side, -side]:
			shot_pos.append(at)
			shot_dirs.append(dv)
			world.add_telegraph(Telegraph.line(at, dv, AIKit.ray_length(world.grid, at, dv, num(id, "dai_vach_toi_da", 200.0)),
				num(id, "rong_vach", 4.0), secs, enemy.uid, dmg(world, id)))
	action(enemy, world, "nhay_dot")


func _fire_turn(enemy: Enemy, world: World, id: String) -> void:
	enemy.anim = "attack"
	for i in shot_dirs.size():
		shoot(enemy, world, shot_pos[i], shot_dirs[i], num(id, "toc_dan", 90.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
			int(num(id, "loai_dan", 1.0)), _name(id))


func _clear_flash(_world: World) -> void:
	flash_parts = PackedInt32Array()
	shot_dirs = []
	shot_pos = PackedVector2Array()


# ---------------------------------------------------------------- B: chui đất

func _set_submerged(enemy: Enemy, on: bool) -> void:
	submerged = on
	enemy.targetable = not on
	if enemy.chain != null:
		enemy.chain.set_all_enabled(not on)


func _emerge(enemy: Enemy, world: World, id: String) -> void:
	var back := crack_from - enemy.pos
	if back.length_squared() < 1.0:
		back = Vector2.UP
	enemy.facing = -back.normalized()
	enemy.chain.lay_straight(enemy.pos, back)
	_set_submerged(enemy, false)
	_arm_contact(enemy, world)
	action(enemy, world, "troi")
	enemy.anim = "attack"
	struck = strike_ring(enemy, world, enemy.pos, num(id, "ban_kinh", 20.0), dmg(world, id), _name(id))
	if struck:
		enemy.contact_enabled = false   # đầu dưới chân người vừa trúng: không chạm thêm lúc nổi
	stage = Stage.NOI
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "noi", 0.6))


func _reach(enemy: Enemy, world: World, j: int) -> float:
	return enemy.chain.radius[j] + float(world.player.stats.get("hb_bullet", 4.0))


func _arm_contact(enemy: Enemy, world: World) -> void:
	var ch := enemy.chain
	if ch == null or grace.size() != ch.size():
		return
	for j in ch.size():
		if ch.enabled[j] == 0:
			continue
		var r := _reach(enemy, world, j)
		if ch.pos[j].distance_squared_to(world.player.pos) <= r * r:
			grace[j] = 1
			ch.contact[j] = 0.0


func _release_grace(enemy: Enemy, world: World) -> void:
	var ch := enemy.chain
	if ch == null or grace.size() != ch.size():
		return
	for j in ch.size():
		if grace[j] == 0:
			continue
		var r := _reach(enemy, world, j)
		if ch.enabled[j] == 0 or ch.pos[j].distance_squared_to(world.player.pos) > r * r:
			grace[j] = 0
			ch.contact[j] = contact_base[j]


# ---------------------------------------------------------------- D: vệt độc

func _tick_poison(enemy: Enemy, world: World) -> void:
	if poison_pts.is_empty():
		return
	var keep_p := PackedVector2Array()
	var keep_b := PackedInt32Array()
	for i in poison_pts.size():
		if world.step_index - poison_born[i] < poison_life_steps:
			keep_p.append(poison_pts[i])
			keep_b.append(poison_born[i])
	poison_pts = keep_p
	poison_born = keep_b
	if poison_cd > 0:
		poison_cd -= 1
		return
	if not world.player.is_vulnerable():
		return
	var r := num("D", "ban_kinh", 8.0) + float(world.player.stats.get("hb_bullet", 4.0))
	for pt in poison_pts:
		if pt.distance_squared_to(world.player.pos) <= r * r:
			if world.damage_player(dmg(world, "D"), _name("D"), pt, enemy.uid, _name("D")):
				poison_cd = maxi(1, steps_of("D", "nhip", 0.5))
			return


# ---------------------------------------------------------------- hủy / xong / chết

func _finish_attack(enemy: Enemy, world: World, id: String) -> void:
	if id == "A":
		poison_on = false
		_clear_flash(world)
	head_up = false
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"
	enemy.vel = Vector2.ZERO


func _abort_attack(enemy: Enemy, world: World, id: String) -> void:
	if submerged:
		_set_submerged(enemy, false)
		_arm_contact(enemy, world)
	enemy.contact_enabled = true
	_finish_attack(enemy, world, id)
	poison_on = false


func on_death(enemy: Enemy, world: World) -> void:
	poison_pts = PackedVector2Array()
	poison_born = PackedInt32Array()
	_clear_flash(world)
	action(enemy, world, "rui_chet")


# ---------------------------------------------------------------- bot (07 §9.3)

## Đạn sẽ sinh trong `horizon` giây: 6 viên lần rẽ kế (đã báo), quạt phun độc C.
func forecast(enemy: Enemy, world: World, horizon: float) -> Array:
	var out: Array = []
	if current == "":
		return out
	match stage:
		Stage.BO:
			if leg_fire and leg_warned and not shot_dirs.is_empty():
				var stepd := num("A", "toc", 100.0) * enemy.speed_mult() * World.DT
				var t := maxf(0.0, (leg_len - leg_done) / maxf(stepd, 0.0001)) * World.DT
				if t <= horizon:
					var spd := world.enemy_bullet_speed(num("A", "toc_dan", 90.0), true)
					for i in shot_dirs.size():
						out.append({"pos": shot_pos[i], "vel": shot_dirs[i] * spd, "radius": num("A", "ban_kinh_dan", 4.0), "t": t})
		Stage.NGANG:
			var t := float(stage_len - stage_steps) * World.DT
			if t <= horizon:
				var spd := world.enemy_bullet_speed(num("C", "toc_dan", 100.0), true)
				for dv in fan_dirs:
					out.append({"pos": enemy.pos, "vel": dv * spd, "radius": num("C", "ban_kinh_dan", 4.0), "t": t})
	return out


func _hash_extra() -> Array:
	return [stage, stage_steps, stage_len, intro_steps, calm_steps, submerged, head_up, leg_from, leg_dir, leg_len, leg_done, legs_left,
		turn_sign, crawl_left, leg_fire, leg_warned, shot_dirs, shot_pos, flash_parts, crack_from, struck, grace, fan_dirs, poison_on, poison_walk,
		poison_pts, poison_born, poison_cd]
