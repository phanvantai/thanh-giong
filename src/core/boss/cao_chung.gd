class_name CaoChungAI
extends BossBase
## Phần chung của hai trùm cáo chương 2 (docs/03 §4.2–4.3): Cáo Ba Đuôi (`cao_ba_duoi.gd`) và Hồ Tinh chín đuôi (`ho_tinh.gd`).
## Không phải trùm riêng (không có `assets/data/trum/cao_chung.json`); hai file trùm `extends CaoChungAI`.
##
## Thân + đuôi (Chain.from_parts `manh`): mảnh chính `than` (hb, chạm thân ≤ 15) + `so_duoi` đuôi × `dot_moi_duoi` đốt (`duoi_<i>_<j>`,
## chạm 0 — 03 §6 "Đuôi 0 (không gây chạm)", ×1 như thân để V_tb = 1,0). `chain.auto_follow = false`: AI tự xếp đuôi mỗi bước thành
## hình quạt sau lưng (ngược hướng mặt), mỗi đuôi `duoi.goc_xoe` chia đều, đốt cách nhau `duoi.khoang`, lắc nhẹ theo bước (tất định).
## Đuôi đã rụng / đang ẩn (Hồ Tinh hóa người) → `enabled = 0` (không vẽ, không trúng). View (luồng F) đọc `tail_fire` (lửa cáo ở chóp
## đuôi: bản thật có, bản giả không — 03 §4.2) và `fire_points(enemy)`.
##
## Dùng chung:
##   - Lửa cáo đuổi (`_launch_fires`): đạn có cờ BulletManager.F_HOMING; AI lái từng viên mỗi bước về phía người chơi tối đa `quay` °/s,
##     giữ tốc; hết `song` giây thì tan. id viên giữ trong `fire_ids` (băm).
##   - Vồ / lao (`_begin_dash` → VACH → LAO): vạch đỏ (`Telegraph.line`) dài đúng quãng sẽ lao (tới chỗ thân chạm tường / cột, tối đa
##     `dai_toi_da`), hướng chốt lúc mọc; lao `toc_lao` px/s; trong lúc lao chạm thân của mảnh chính = `st` của đòn (đòn đã báo — 03 §6),
##     id đòn = `ten`; hết đường → `_on_dash_end` (trùm con: choáng / hồi).
##   - Bản giả (`_spawn_decoy`): một Enemy quái phụ máu 1 (`vars.gia = true`, `vars.chu` = uid trùm), không đánh, không chạm; trúng đòn thì
##     chết → `_on_decoy_killed` (trùm con: nổ lửa cáo, hồi máu...). Hết giờ thì tan (`World.vanish_enemy`, không tính là hạ).
##   - Không ra đòn khi người chơi đang Hóa Rồng hoặc rồng mới hết chưa đủ `cho_sau_rong` giây (story 001: không đòn oan ngay sau khi đáp).
##   - Nghỉ giữa đòn: giữ khoảng `giu_khoang` [gần, xa] px với người chơi (lùi / tiến / đi vòng), mặt hướng người chơi.

enum Stage { NONE, TU_LUA, VACH, LAO, CHOANG, HOI, KHOI, PHAN_THAN, VUOT, NGUOI, MUA, BAO }

## Bản giả: AI rỗng, chỉ báo lại cho trùm khi chết (để nổ/hồi ngay trong bước bị bắn trúng).
class DecoyAI extends EnemyAI:
	var host: CaoChungAI = null
	var host_enemy: Enemy = null
	## Tư thế cho view: như bản thật (bản giả không có lửa ở chóp — view tự bỏ lửa vì `vars.gia`).
	var hinh: String:
		get:
			return host._pose() if host != null else "di"

	func on_death(enemy: Enemy, world: World) -> void:
		if host != null and host_enemy != null and host_enemy.alive:
			host._on_decoy_killed(host_enemy, world, enemy)


# ---------------------------------------------------------------- tham số
var keep_near: float = 80.0
var keep_far: float = 140.0
var walk_speed: float = 50.0
var calm_need: int = 72
var tail_count: int = 3
var tail_segs: int = 3
var tail_gap: float = 8.0
var tail_spread: float = 70.0
var body_r: float = 13.0
var tail_anchor: Vector2 = Vector2(-9.0, 0.0)   # gốc đuôi (logic so với tâm thân nhìn phải — `duoi.neo`)
var back_fire: Vector2 = Vector2(-3.0, 3.0)      # lửa sau lưng lúc hóa người (`nguoi.neo_lua`)

# ---------------------------------------------------------------- trạng thái (băm qua _hash_extra)
var stage: int = Stage.NONE
var stage_steps: int = 0
var stage_len: int = 0
var aim: Vector2 = Vector2.DOWN
var dash_left: float = 0.0
var dash_blocked: bool = false
var dash_dmg: float = 0.0
var calm_steps: int = 1 << 20     # số bước liền người chơi KHÔNG ở dạng rồng
var land_pos: Vector2 = Vector2.ZERO
var strafe: int = 1
var tails_left: int = 3           # số đuôi còn (Hồ Tinh: = số đốt máu còn)
var tails_hidden: bool = false
var tail_fire: bool = true        # chóp đuôi có lửa cáo (bản thật luôn có; view vẽ)
var fire_ids: PackedInt32Array = PackedInt32Array()
var decoys: PackedInt32Array = PackedInt32Array()   # uid bản giả đang sống
var contact_base: float = 12.0
var intro_steps: int = 0          # gầm mở đầu còn bao nhiêu bước (−1 = chưa bắt đầu)
var params_fire: Array = [PI * 0.5, 4.0]   # [rad/s lái, giây sống] của loạt lửa gần nhất
var stuck_steps: int = 0          # số bước nghỉ liền không rời quá 4 px khỏi `stuck_at` (lùi vào tường / cột chặn cả hai chiều / nhích qua lại ở mép khoảng)
var stuck_at: Vector2 = Vector2.INF
var repos: Vector2 = Vector2.INF  # chỗ đổi vị trí đang đi tới (INF = không) — chơi thử 29/10: Hồ Tinh ngồi yên ở mép nước ~32 s
var repos_steps: int = 0          # bước còn lại để tới `repos` (hết thì bỏ)


func _setup_boss(enemy: Enemy, world: World) -> void:
	var intro: Dictionary = params.get("mo_dau", {}) if params.get("mo_dau") is Dictionary else {}
	intro_steps = -1 if float(intro.get("gam", 0.0)) > 0.0 else 0
	var gk: Array = params.get("giu_khoang", [80, 140]) if params.get("giu_khoang") is Array else [80, 140]
	keep_near = float(gk[0])
	keep_far = float(gk[1]) if gk.size() > 1 else keep_near + 60.0
	walk_speed = float(params.get("toc", 50.0))
	calm_need = World.steps(float(params.get("cho_sau_rong", 1.2)))
	var du: Dictionary = params.get("duoi", {}) if params.get("duoi") is Dictionary else {}
	tail_count = int(du.get("so_duoi", 3))
	tail_segs = int(du.get("dot_moi_duoi", 3))
	tail_gap = float(du.get("khoang", 8.0))
	tail_spread = float(du.get("goc_xoe", 70.0))
	var neo: Variant = du.get("neo")
	if neo is Array and (neo as Array).size() >= 2:
		tail_anchor = Vector2(float(neo[0]), float(neo[1]))
	enemy.chain = Chain.from_parts(params.get("manh", []), enemy.pos, Vector2.UP, Spawner.boss_damage_scale(world))
	enemy.chain.auto_follow = false
	body_r = enemy.chain.radius[enemy.chain.main_index]
	# Bán kính đi lại (va tường / cột khi đi, lao): `hb_di` (nhỏ hơn hb thân — thân 64 × 48 của Hồ Tinh không lọt khe 2 ô giữa các cột
	# c2_tru). Trúng đòn / chạm thân vẫn theo `chain.radius` của mảnh chính.
	enemy.radius = float(params.get("hb_di", body_r))
	contact_base = enemy.chain.contact[enemy.chain.main_index]
	tails_left = tail_count
	tails_hidden = false
	tail_fire = true
	enemy.facing = Vector2.DOWN
	calm_steps = 0 if world.player.state == Player.State.DRAGON else 1 << 20
	_layout_tails(enemy)


func tick(enemy: Enemy, world: World) -> void:
	if world.player.state == Player.State.DRAGON:
		calm_steps = 0
	elif calm_steps < (1 << 20):
		if calm_steps == 0:
			land_pos = world.player.pos
		calm_steps += 1
	super.tick(enemy, world)
	_steer_fires(enemy, world)
	_layout_tails(enemy)


## Không ra đòn mới khi người chơi đang là rồng / vừa đáp chưa đủ `cho_sau_rong` s.
func _ready_for_next(_enemy: Enemy, world: World) -> bool:
	return intro_steps == 0 and world.player.state != Player.State.DRAGON and calm_steps > calm_need


func _tick_rest(enemy: Enemy, world: World) -> void:
	if intro_steps != 0:
		_tick_intro(enemy, world)
		return
	_wander(enemy, world, walk_speed * _move_mult(enemy, world))
	enemy.anim = "walk" if enemy.vel.length_squared() > 1.0 else "idle"


## Gầm mở đầu (`mo_dau.gam` s): bước AI đầu tiên phát `boss_roar` + `enemy_action "gam"`, đứng yên mặt hướng người chơi tới hết giờ.
func _tick_intro(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	if intro_steps < 0:
		intro_steps = maxi(1, World.steps(float((params["mo_dau"] as Dictionary).get("gam", 1.0))))
		action(enemy, world, "gam")
		world.push_event(Events.BOSS_ROAR, {"uid": enemy.uid, "kind": enemy.kind})
	intro_steps -= 1
	enemy.anim = "attack" if intro_steps > World.steps(0.4) else "idle"
	_face(enemy, world.player.pos)


## Hệ số tốc riêng của trùm (Hồ Tinh: trong nước nông ×0,6); lõi không làm chậm trùm theo địa hình.
func _move_mult(_enemy: Enemy, _world: World) -> float:
	return 1.0


func _name(id: String) -> String:
	return str(don(id).get("ten", id))


# ---------------------------------------------------------------- đi lại

## Giữ khoảng [keep_near, keep_far] với người chơi: gần quá thì lùi, xa quá thì tiến, trong khoảng thì đi vòng (đổi chiều khi kẹt).
## **Chống kẹt** (chơi thử 29/10, `bao-cao/2026-10-29-choi-thu-story005-a.md` lỗi 8): lùi vào tường / đi vòng mà cột chặn cả hai chiều
## thì trước đây trùm đứng yên mãi. Nay: lùi bị chặn → trượt ngang; đứng không đi được `doi_cho.ket` (0,4 s) liền, hoặc đang đứng trên ô
## nên tránh (`_avoid_cell` — Hồ Tinh: nước dâng pha 3) → chọn chỗ mới (`_pick_repos`: ô trống cách người chơi trong [gần, xa], cách trùm
## ≥ 32 px, gần trùm nhất; không rút ngẫu nhiên) và đi tới đó tối đa `doi_cho.toi_da` (2,5 s). "Không đi được" = các bước nghỉ liền
## không rời quá 4 px khỏi một chỗ (gồm cả nhích qua lại 1 px ở mép khoảng giữ giữa hai cột) — `doi_cho.ket` (0,6 s).
func _wander(enemy: Enemy, world: World, speed: float) -> void:
	var p := world.player.pos
	var spd := speed * enemy.speed_mult()
	if repos != Vector2.INF:
		repos_steps -= 1
		var gone := AIKit.chase_step(enemy, world, repos, spd)
		if repos_steps <= 0 or enemy.pos.distance_to(repos) <= 6.0 or gone == Vector2.ZERO:
			repos = Vector2.INF
			stuck_steps = 0
			stuck_at = enemy.pos
		_face(enemy, p)
		return
	var d := enemy.pos - p
	var dist := d.length()
	var away := d / dist if dist > 0.001 else Vector2.UP
	var target: Vector2
	if dist < keep_near:
		target = enemy.pos + away * 32.0
	elif dist > keep_far:
		target = p
	else:
		target = enemy.pos + away.orthogonal() * float(strafe) * 24.0
	var moved := AIKit.chase_step(enemy, world, target, spd)
	if moved == Vector2.ZERO:
		if dist < keep_near:
			# lùi vào tường / cột: trượt ngang theo chiều đi vòng (đổi chiều nếu cũng chặn)
			moved = AIKit.chase_step(enemy, world, enemy.pos + away.orthogonal() * float(strafe) * 24.0, spd)
			if moved == Vector2.ZERO:
				strafe = -strafe
		elif dist <= keep_far:
			strafe = -strafe
	if stuck_at == Vector2.INF or enemy.pos.distance_to(stuck_at) > 4.0:
		stuck_at = enemy.pos
		stuck_steps = 0
	else:
		stuck_steps += 1
	if stuck_steps >= World.steps(_repos_num("ket", 0.6)) or _avoid_cell(world, Grid.cell_of(enemy.pos)):
		var q := _pick_repos(enemy, world)
		if q != Vector2.INF:
			repos = q
			repos_steps = World.steps(_repos_num("toi_da", 2.5))
		stuck_steps = 0
		stuck_at = enemy.pos
	_face(enemy, p)


func _repos_num(key: String, fb: float) -> float:
	var dc: Dictionary = params.get("doi_cho", {}) if params.get("doi_cho") is Dictionary else {}
	return float(dc.get(key, fb))


## Ô trùm nên rời khi nghỉ (mặc định: không có). Hồ Tinh: ô nước nông lúc nước dâng (trong nước chậm 40%, nhận ×1,2).
func _avoid_cell(_world: World, _c: Vector2i) -> bool:
	return false


## Chỗ đổi vị trí: tâm ô sàn trống (thân `enemy.radius` lọt), không phải ô nên tránh, cách người chơi trong [keep_near, keep_far], cách
## trùm ≥ 32 px; lấy ô gần trùm nhất (hòa: ô xét trước — duyệt theo hàng). Không có thì nới khoảng người chơi ×0,75 (tối đa 3 lần); vẫn
## không có thì INF.
func _pick_repos(enemy: Enemy, world: World) -> Vector2:
	var g := world.grid
	var p := world.player.pos
	var lo := keep_near
	var hi := keep_far
	for attempt in 4:
		var best := Vector2.INF
		var best_d := INF
		for y in range(1, Grid.H - 1):
			for x in range(1, Grid.W - 1):
				var c := Vector2i(x, y)
				var t := g.tile(c)
				if t != Grid.FLOOR and t != Grid.SHALLOW:
					continue
				if _avoid_cell(world, c):
					continue
				var at := Grid.cell_center(c)
				var dp := at.distance_to(p)
				if dp < lo or dp > hi:
					continue
				var de := at.distance_to(enemy.pos)
				if de < 32.0 or de >= best_d:
					continue
				if g.circle_blocked(at, enemy.radius, false):
					continue
				best = at
				best_d = de
		if best != Vector2.INF:
			return best
		lo *= 0.75
		hi /= 0.75
	return Vector2.INF


func _face(enemy: Enemy, at: Vector2) -> void:
	var d := at - enemy.pos
	if d.length_squared() > 0.0001:
		enemy.facing = d.normalized()


# ---------------------------------------------------------------- đuôi

## Xếp đuôi sau lưng: `tails_left` đuôi xòe đều trong `tail_spread`° quanh hướng ngược mặt, mỗi đuôi `tail_segs` đốt cách `tail_gap`,
## lắc theo `fight_steps` (tất định). Đuôi đã rụng / đang ẩn tắt (`enabled = 0`).
func _layout_tails(enemy: Enemy) -> void:
	_lay_chain(enemy.chain, enemy.pos, enemy.facing, 0 if tails_hidden else tails_left)


## Xếp một chuỗi thân + đuôi (trùm hoặc bản giả): thân không xoay, chỉ lật ngang theo `facing.x` (khung_hinh.json › trum/<id>.png
## `than_khong_xoay`); gốc đuôi ở `duoi.neo` (logic so với tâm thân nhìn phải), đuôi xòe ra sau-lên.
func _lay_chain(ch: Chain, at: Vector2, facing: Vector2, shown: int) -> void:
	if ch == null:
		return
	ch.pos[ch.main_index] = at
	var sx := -1.0 if facing.x < 0.0 else 1.0
	var base := at + Vector2(tail_anchor.x * sx, tail_anchor.y)
	var back := Vector2(-sx, -0.35).normalized()
	var spread := deg_to_rad(tail_spread)
	var t := float(fight_steps) * World.DT
	for i in tail_count:
		var on := i < shown
		var a := 0.0
		if shown > 1:
			a = -spread * 0.5 + spread * float(i) / float(shown - 1)
		for j in tail_segs:
			var k := 1 + i * tail_segs + j
			if k >= ch.size():
				break
			ch.enabled[k] = 1 if on else 0
			var wig := sin(t * 3.0 + float(i) * 1.3) * 0.12 * float(j + 1)
			ch.pos[k] = base + back.rotated(a + wig) * tail_gap * float(j + 1)


## Chóp các đuôi đang hiện (chỗ lửa cáo — view vẽ, `kiem_doc_duoc.py` đọc qua sidecar). Đang ẩn đuôi → [vị trí thân] (lửa sau lưng).
func fire_points(enemy: Enemy) -> PackedVector2Array:
	var out := PackedVector2Array()
	var ch := enemy.chain
	if ch == null:
		return out
	if tails_hidden:
		# Hóa người: lửa cáo sau lưng (khung_hinh.json › trum/ho_tinh.png `nguoi.neo_lua_lung` (−3, 3) logic, lật theo hướng nhìn).
		var sx := -1.0 if enemy.facing.x < 0.0 else 1.0
		out.append(enemy.pos + Vector2(back_fire.x * sx, back_fire.y))
		return out
	for i in mini(tails_left, tail_count):
		var k := (i + 1) * tail_segs
		if k < ch.size():
			out.append(ch.pos[k])
	return out


# ---------------------------------------------------------------- lửa cáo đuổi

## Bắn `so_vien` quả lửa từ chóp đuôi (thiếu thì từ thân), xòe `goc_xoe`° quanh hướng tới người chơi; mỗi quả lái về người chơi.
func _launch_fires(enemy: Enemy, world: World, id: String) -> void:
	var tips := fire_points(enemy)
	var n := maxi(1, int(num(id, "so_vien", 3.0)))
	var to := world.player.pos - enemy.pos
	var base := to.normalized() if to.length_squared() > 0.0001 else Vector2.DOWN
	var dirs := AIKit.fan_dirs(base, n, num(id, "goc_xoe", 40.0) / float(maxi(1, n - 1)))
	for i in n:
		var at: Vector2 = tips[i % tips.size()] if not tips.is_empty() else enemy.pos
		var bi := shoot_flags(enemy, world, at, dirs[i], num(id, "toc_dan", 60.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
			int(num(id, "loai_dan", 0.0)), _name(id), BulletManager.F_HOMING)
		if bi >= 0:
			fire_ids.append(world.enemy_bullets.ids[bi])
	params_fire = [deg_to_rad(num(id, "quay", 90.0)), num(id, "song", 4.0)]


## Lái các quả lửa cáo còn sống về người chơi; quá giây sống thì tan. Viên đã mất (trúng, chạm tường, xóa khi đổi pha) → bỏ khỏi danh sách.
func _steer_fires(_enemy: Enemy, world: World) -> void:
	if fire_ids.is_empty():
		return
	var eb := world.enemy_bullets
	var seen := PackedInt32Array()
	var turn := float(params_fire[0]) * World.DT
	var life := float(params_fire[1])
	var p := world.player.pos
	var i := eb.count - 1
	while i >= 0:
		if fire_ids.has(eb.ids[i]):
			if eb.age[i] >= life:
				eb.remove_at(i)
			else:
				seen.append(eb.ids[i])
				var v := eb.vel[i]
				var cur := v.angle()
				var want := (p - eb.pos[i]).angle()
				var da := clampf(wrapf(want - cur, -PI, PI), -turn, turn)
				eb.vel[i] = Vector2.RIGHT.rotated(cur + da) * v.length()
		i -= 1
	seen.sort()
	fire_ids = seen


## Như BossBase.shoot, thêm cờ đạn (F_HOMING cho lửa cáo).
func shoot_flags(enemy: Enemy, world: World, at: Vector2, dir: Vector2, base_speed: float, radius: float, damage: float, kind_id: int,
		attack_id: String, flag_bits: int) -> int:
	var cap := int(params.get("dan_toi_da", 0))
	if cap > 0 and world.enemy_bullets.count >= cap:
		return -1
	var spd := world.enemy_bullet_speed(base_speed, true)
	return world.spawn_enemy_bullet(at, dir.normalized() * spd, radius, damage, kind_id, flag_bits, enemy.uid, attack_id)


## Vòng `n` viên đều quanh `at`, viên đầu lệch nửa khe khỏi hướng tới người chơi (khe hướng về người chơi).
func _ring(enemy: Enemy, world: World, at: Vector2, n: int, base_speed: float, radius: float, damage: float, kind_id: int, attack_id: String,
		offset: float = 0.5) -> void:
	var a0 := (world.player.pos - at).angle() + TAU * offset / float(maxi(1, n))
	for i in n:
		shoot(enemy, world, at, Vector2.RIGHT.rotated(a0 + TAU * float(i) / float(n)), base_speed, radius, damage, kind_id, attack_id)


# ---------------------------------------------------------------- vồ / lao

func _begin_dash(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.VACH
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	var d := world.player.pos - enemy.pos
	aim = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	enemy.facing = aim
	var max_len := num(id, "dai_toi_da", 480.0)
	dash_left = AIKit.walk_ray_length(world.grid, enemy.pos, aim, max_len, enemy.radius, false)
	dash_blocked = dash_left < max_len - 0.01
	dash_dmg = dmg(world, id)
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	world.add_telegraph(Telegraph.line(enemy.pos, aim, dash_left + enemy.radius, enemy.radius * 2.0, tele_seconds(stage_len), enemy.uid,
		dash_dmg))


## Một bước của VACH / LAO. Trả true khi vừa hết đường lao (bên gọi chuyển giai đoạn qua `_on_dash_end`).
func _tick_dash(enemy: Enemy, world: World, id: String) -> bool:
	if stage == Stage.VACH:
		enemy.vel = Vector2.ZERO
		if stage_steps >= stage_len:
			stage = Stage.LAO
			stage_steps = 0
			_set_contact(enemy, dash_dmg, _name(id))
			enemy.anim = "attack"
			action(enemy, world, "vo")
			world.push_event(Events.ENEMY_DASH, {"uid": enemy.uid, "kind": enemy.kind})
		return false
	var stepd := minf(dash_left, num(id, "toc_lao", 220.0) * enemy.speed_mult() * _move_mult(enemy, world) * World.DT)
	var old := enemy.pos
	var np := world.grid.move_circle(old, aim * stepd, enemy.radius, false)
	var moved := np.distance_to(old)
	enemy.pos = np
	enemy.vel = (np - old) / World.DT
	dash_left -= moved
	if dash_left <= 0.01 or moved < stepd * 0.5 or stepd <= 0.0:
		enemy.vel = Vector2.ZERO
		_set_contact(enemy, contact_base, "cham")
		return true
	return false


func _set_contact(enemy: Enemy, c: float, attack: String) -> void:
	if enemy.chain != null:
		enemy.chain.contact[enemy.chain.main_index] = c
	enemy.contact_attack = attack


# ---------------------------------------------------------------- bản giả

func _spawn_decoy(enemy: Enemy, world: World, at: Vector2, kind: String, r: float, with_chain: bool) -> Enemy:
	var e := Enemy.new()
	e.uid = world.alloc_uid()
	e.kind = kind
	e.row = {}
	e.pos = at
	e.radius = r
	e.hp_max = 1.0
	e.hp = 1.0
	e.minion = true
	e.contact_damage = 0.0
	e.contact_enabled = false
	e.spawn_steps = 1
	e.facing = enemy.facing
	e.vars = {"gia": true, "chu": enemy.uid}
	if with_chain and enemy.chain != null:
		var c := Chain.new()
		var src := enemy.chain
		for k in src.size():
			c.add_part(src.part_id[k], src.role[k], src.radius[k], 1.0, 0.0, src.gap[k])
			c.pos[k] = src.pos[k] - enemy.pos + at
			c.enabled[k] = src.enabled[k]
		c.main_index = src.main_index
		c.auto_follow = false
		e.chain = c
	var dai := DecoyAI.new()
	dai.host = self
	dai.host_enemy = enemy
	e.ai.append(dai)
	world.add_enemy(e)
	decoys.append(e.uid)
	return e


## Bản giả còn sống (theo `decoys`); bỏ uid đã chết khỏi danh sách.
func _live_decoys(world: World) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var keep := PackedInt32Array()
	for u in decoys:
		var e := world.find_enemy(u)
		if e != null and e.alive:
			out.append(e)
			keep.append(u)
	decoys = keep
	return out


## Cho mọi bản giả tan (hết giờ / đòn bị hủy) — không nổ, không hồi.
func _clear_decoys(world: World) -> void:
	for u in decoys:
		var e := world.find_enemy(u)
		if e != null and e.alive:
			world.vanish_enemy(e)
	decoys = PackedInt32Array()


## Bản giả vừa bị hạ (trong bước trúng đòn). Trùm con ghi đè.
func _on_decoy_killed(_enemy: Enemy, _world: World, _decoy: Enemy) -> void:
	pass


## Xếp chuỗi của bản giả có chuỗi theo vị trí / hướng của nó (như `_layout_tails`; đuôi ẩn khi trùm đang ẩn đuôi).
func _layout_decoy(decoy: Enemy) -> void:
	_lay_chain(decoy.chain, decoy.pos, decoy.facing, 0 if tails_hidden else tails_left)


## Tư thế cho view (khung_hinh.json › trum/<id>.png `tu_the`): di / vo / tu_lua / choang / gio_vuot / nguoi.
var hinh: String:
	get:
		return _pose()


func _pose() -> String:
	match stage:
		Stage.TU_LUA, Stage.BAO:
			return "tu_lua"
		Stage.VACH, Stage.LAO:
			return "vo"
		Stage.CHOANG:
			return "choang"
		Stage.VUOT:
			return "gio_vuot"
	return "nguoi" if tails_hidden else "di"


func on_death(enemy: Enemy, world: World) -> void:
	_clear_decoys(world)
	fire_ids = PackedInt32Array()
	_set_contact(enemy, 0.0, "cham")


func _hash_base() -> Array:
	return [stage, stage_steps, stage_len, aim, dash_left, dash_blocked, dash_dmg, calm_steps, land_pos, strafe, tails_left, tails_hidden,
		tail_fire, fire_ids, decoys, contact_base, params_fire, intro_steps, stuck_steps, stuck_at, repos, repos_steps]


## Ô trống gần `p` cho thân bán kính `r` (thử p rồi các điểm quanh theo vòng 8 px, tối đa 48 px); không có thì trả `p`.
static func free_spot(grid: Grid, p: Vector2, r: float) -> Vector2:
	if not grid.circle_blocked(p, r, false):
		return p
	for ring in range(1, 7):
		for k in 8:
			var q := p + Vector2.RIGHT.rotated(TAU * float(k) / 8.0) * 8.0 * float(ring)
			if not grid.circle_blocked(q, r, false):
				return q
	return p
