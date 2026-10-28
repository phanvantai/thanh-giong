class_name HoTinhAI
extends CaoChungAI
## Trùm chương 2 — Hồ Tinh chín đuôi (docs/03 §4.3, §6; dữ liệu `assets/data/trum/ho_tinh.json`). *Tương truyền*: cáo chín đuôi nghìn năm
## ở hang đá phía tây thành Long Biên, hóa người bắt dân; Long Quân dâng nước phá hang.
## Sơ đồ `c2_tru` (Hang Hồ Tinh, 4 cột `#`, mép trái/phải ngập ở pha 3, không cửa). Thân 64 × 48 (`than`, hb 20, chạm 14) + 9 đuôi × 3 đốt
## (chạm 0) — phần chung ở CaoChungAI.
##
## **Thanh máu 9 đốt** (`dot_mau`): ranh `seg_bounds[k]` = round(máu tối đa × k / 9), k = 0..9; ranh 6 và 3 lấy đúng số lõi kẹp ở ngưỡng pha
## (`nguong_pha` 6/9, 3/9) nên đổi pha đúng lúc rụng đuôi thứ 3 và thứ 6. `tails_left` = số đốt còn = số đuôi còn. Sát thương không đi quá
## ranh dưới đốt đang có (`Enemy.hp_floor`; đốt cuối không kẹp). Chạm ranh (`on_damaged`) → **rụng một đuôi**: `tails_left` − 1, bất tử
## `dot_mau.bat_tu` (1 s, không rút ngắn bất tử chuyển pha 1,5 s), `enemy_action "rung_duoi"` {duoi: số đuôi còn, pos: chóp đuôi rụng}
## (view rung + đuôi rơi), rơi `so_con` (1) **Cáo Lửa** (`dot_mau.quai` = `cao_lua`, quái phụ — chưa có trong quai.json thì không rơi) ở
## chóp đuôi, tối đa `toi_da_song` (3) Cáo Lửa sống. Ác Mộng G (bị động mọi pha): 2 con mỗi lần, tối đa 4. HUD vạch 8 ranh: `bar_marks()`.
##
## Pha 1 (đuôi 9→7) A → B → A → C · pha 2 (6→4) D → A → E → B · pha 3 (3→1) A → F → C → B.
##   A "lua_cao" — tụ lửa 0,6 s → 3 quả lửa đuổi (như Cáo Ba Đuôi), mỗi quả 16.
##   B "mong_vuot" — giơ vuốt `bao_truoc` 0,5 s + 5 vạch mảnh theo đúng đường viên (hướng chốt lúc giơ) → quạt 5 viên 100 px/s, 15.
##   C "vo" — vạch đỏ 0,6 s dài đúng quãng lao → lao 230 px/s tới tường/cột, chạm thân lúc lao 24 (đòn đã báo); đứng `hoi` 0,6 s.
##   D "ba_bong" — khói `bao_truoc` 0,6 s (`enemy_action "khoi"`) → **hóa người**: 3 bóng người ở 3 chỗ cách nhau ≥ `cach_nhau` (96 px), cách
##     người chơi ≥ `cach_nguoi_choi`, chỗ nào là bản thật theo seed. Bản thật = chính trùm: `human` = true, đuôi ẩn, hb mảnh chính =
##     `nguoi.hb`, chạm 0 (03 §6: bóng người chạm 0), **chỉ bản thật lộ đuôi lửa cáo** (`tail_fire` = true; `fire_points` = sau lưng). Hai
##     bản giả: quái phụ `ho_tinh_gia` máu 1 (chuỗi thân như trùm, đuôi ẩn) (`vars.gia` = true), cùng hb, không chạm. Mỗi bản (thật và giả) bắn quạt 3 viên 90 px/s (14)
##     sau `ban_dau` 1 s rồi mỗi `nhip` 1,5 s. Bản giả trúng đòn: tan, nổ 4 viên lửa cáo loại B chéo 60 px/s (10) **và hồi cho Hồ Tinh
##     `hoi_mau` 2% máu tối đa, không vượt ranh trên đốt đang có** (`enemy_action "hoi_mau"` {amount}). Hết `thoi_gian` (8 s) hoặc bản thật
##     trúng `trung_toi_da` (3) đòn (loạt viên cách nhau < `trung_cach` 0,3 s tính một đòn) → bản giả tan, hiện lại hình cáo (`enemy_action "hien_hinh"`). Tự ngắm chọn bản gần nhất (02 §2.2).
##   E "mua_lua" — 6 vòng đỏ bán kính 14: 1 ngay chỗ người chơi + 5 đều quanh cách `cach` (40 px, góc theo seed), 0,8 s → lửa rơi 20
##     (trúng mấy vòng cũng chỉ một lần).
##   F "bao_lua" — tụ lửa ở tâm thân (vòng đỏ `ban_kinh_tu`) 0,8 s → 2 nhánh xoắn, mỗi `nhip` 0,15 s một viên mỗi nhánh, quay 90°/s,
##     trong 3 s, 90 px/s, 14.
##   **Nước dâng** (pha 3): vào pha → `enemy_action "dang_nuoc"` (HUD dải chữ "Long Quân dâng nước phá hang!") và cột 1 hai mép trái/phải
##     hóa nước nông `,`; mỗi `nuoc.chu_ky` (7 s) thêm một cột mỗi bên tới `cot_toi_da` (3) (`enemy_action "nuoc_dang"` {cot}). Người chơi
##     trong nước nông: lõi (Props) — chậm 25%, +20% tốc đánh. Hồ Tinh trong nước nông chậm 40% (`cham_trum`) và nhận ×1,2 (`he_so_nhan`).
## Chết: `enemy_action "chim_nuoc"` (Hồ Tinh chìm, hang sụp → tranh `t4_dam_xac_cao`, luồng F).
## Không ra đòn khi người chơi đang là rồng / vừa đáp chưa đủ `cho_sau_rong` (CaoChungAI).
## Đọc cho view / bot / ảnh: `human`, `tail_fire`, `fire_points(enemy)`, `real_pos(enemy)`, `decoys`, `copies(world)` (mọi bản: thật
## trước), `tails_left`, `seg_bounds`, `bar_marks()`, `flood_cols`, `rain_rings`, `bot_goal`, `forecast`.

var seg_bounds: PackedFloat64Array = PackedFloat64Array()
var seg_invuln: int = 60
var fox_kind: String = "cao_lua"
var human_r: float = 10.0
var water_mult: float = 1.2
var water_slow: float = 0.4

# Trạng thái (băm)
var human: bool = false
var real_hits: int = 0
var last_real_hit: int = -1000000
var volley_steps: int = 0
var rain_rings: PackedVector2Array = PackedVector2Array()
var spiral_a0: float = 0.0
var spiral_shots: int = 0
var bao_fire: bool = false
var flood_on: bool = false
var flood_cols: int = 0
var flood_steps: int = 0
var fan_dirs: Array[Vector2] = []


func _setup_boss(enemy: Enemy, world: World) -> void:
	super._setup_boss(enemy, world)
	var dm: Dictionary = params.get("dot_mau", {}) if params.get("dot_mau") is Dictionary else {}
	var n := maxi(1, int(dm.get("so_dot", 9)))
	seg_invuln = World.steps(float(dm.get("bat_tu", 1.0)))
	fox_kind = str(dm.get("quai", "cao_lua"))
	var ng: Dictionary = params.get("nguoi", {}) if params.get("nguoi") is Dictionary else {}
	human_r = float(ng.get("hb", 10.0))
	var nl: Variant = ng.get("neo_lua")
	if nl is Array and (nl as Array).size() >= 2:
		back_fire = Vector2(float(nl[0]), float(nl[1]))
	var nu: Dictionary = params.get("nuoc", {}) if params.get("nuoc") is Dictionary else {}
	water_mult = float(nu.get("he_so_nhan", 1.2))
	water_slow = float(nu.get("cham_trum", 0.4))
	seg_bounds = PackedFloat64Array()
	for k in n + 1:
		seg_bounds.append(roundf(enemy.hp_max * float(k) / float(n)))
	# Ranh trùng ngưỡng pha: lấy đúng số lõi kẹp (round(ngưỡng × máu tối đa)) để đổi pha và rụng đuôi cùng một bước.
	for th in enemy.phase_thresholds:
		var v := roundf(th * enemy.hp_max)
		for k in range(1, n):
			if absf(seg_bounds[k] - v) <= 2.0:
				seg_bounds[k] = v
	tails_left = mini(n, tail_count)
	enemy.hp_floor = seg_bounds[tails_left - 1] if tails_left > 1 else 0.0
	human = false


func tick(enemy: Enemy, world: World) -> void:
	super.tick(enemy, world)
	if flood_on and flood_cols < _flood_max():
		flood_steps -= 1
		if flood_steps <= 0:
			_flood(enemy, world)


# ---------------------------------------------------------------- 9 đốt máu

## Vạch chia thanh máu cho HUD (tỉ lệ máu ở 8 ranh trong, giảm dần).
func bar_marks() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if seg_bounds.size() < 2:
		return out
	var top := seg_bounds[seg_bounds.size() - 1]
	for k in range(seg_bounds.size() - 2, 0, -1):
		out.append(float(seg_bounds[k] / top))
	return out


func on_damaged(enemy: Enemy, world: World, hit: Damage.Hit) -> void:
	# "Trúng 3 đòn" = 3 đòn đánh (loạt) của người chơi, không phải 3 viên: các viên trúng cách nhau < `trung_cach` (0,3 s — một loạt Đa
	# Tia / Liên Xạ) tính là một đòn.
	if human and current == "D" and hit.amount > 0 and not Status.is_dot(hit.source) \
			and world.step_index - last_real_hit >= steps_of("D", "trung_cach", 0.3):
		real_hits += 1
		last_real_hit = world.step_index
	if tails_left > 1 and enemy.alive and enemy.hp <= enemy.hp_floor + 0.001:
		_drop_tail(enemy, world)


func _drop_tail(enemy: Enemy, world: World) -> void:
	var tips := fire_points(enemy)
	var at: Vector2 = tips[tips.size() - 1] if not tips.is_empty() and not tails_hidden else enemy.pos
	tails_left -= 1
	enemy.hp_floor = seg_bounds[tails_left - 1] if tails_left > 1 else 0.0
	enemy.invuln_steps = maxi(enemy.invuln_steps, seg_invuln)
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "rung_duoi", "duoi": tails_left, "pos": at})
	_drop_foxes(enemy, world, at)


## Cáo Lửa rơi từ đuôi rụng (quái phụ). Ác Mộng G: số con / trần theo `don.G`.
func _drop_foxes(_enemy: Enemy, world: World, at: Vector2) -> void:
	if fox_kind == "" or not world.rules.enemies.has(fox_kind):
		return
	var dm: Dictionary = params.get("dot_mau", {}) if params.get("dot_mau") is Dictionary else {}
	var n := int(dm.get("so_con", 1))
	var cap := int(dm.get("toi_da_song", 3))
	if passives.has("G"):
		n = int(num("G", "so_con", 2.0))
		cap = int(num("G", "toi_da_song", 4.0))
	var alive := 0
	for e in world.enemies:
		if e.alive and e.minion and e.kind == fox_kind:
			alive += 1
	n = mini(n, cap - alive)
	var away := float(dm.get("cach_nguoi_choi", 48.0))
	for i in n:
		var p := at + Vector2.RIGHT.rotated(TAU * float(i) / float(maxi(1, n))) * (8.0 if n > 1 else 0.0)
		var to_player := p - world.player.pos
		if to_player.length() < away:
			p = world.player.pos + (to_player.normalized() if to_player.length_squared() > 0.01 else Vector2.UP) * away
		p = free_spot(world.grid, p, 6.0)
		world.add_enemy(Spawner.make_enemy(world, fox_kind, p, false, true))


## Hồi máu (bản giả pha 2 tan): không vượt ranh trên của đốt đang có. Trả máu thật đã hồi.
func heal_capped(enemy: Enemy, amount: float) -> float:
	var top := seg_bounds[clampi(tails_left, 0, seg_bounds.size() - 1)]
	var before := enemy.hp
	enemy.hp = minf(enemy.hp + amount, maxf(top, enemy.hp))
	return enemy.hp - before


# ---------------------------------------------------------------- nước

func _flood_max() -> int:
	var nu: Dictionary = params.get("nuoc", {}) if params.get("nuoc") is Dictionary else {}
	return int(nu.get("cot_toi_da", 3))


## Cột sắp ngập (bên trái; bên phải = `Grid.W − 1 − cột`) khi còn ≤ `nuoc.bao_truoc` (0,5 s) tới lần dâng kế — view vẽ bọt nhấp báo
## trước (chơi thử 29/10 lỗi 1, THIET_KE_MAN §3.6: đổi địa hình có báo trước). −1 = không có cột nào sắp ngập. Chỉ đọc, không đổi trạng thái.
func flood_warn_col() -> int:
	if not flood_on or flood_cols >= _flood_max():
		return -1
	var nu: Dictionary = params.get("nuoc", {}) if params.get("nuoc") is Dictionary else {}
	return flood_cols + 1 if flood_steps <= World.steps(float(nu.get("bao_truoc", 0.5))) else -1


func _flood(enemy: Enemy, world: World) -> void:
	var nu: Dictionary = params.get("nuoc", {}) if params.get("nuoc") is Dictionary else {}
	flood_cols += 1
	flood_steps = World.steps(float(nu.get("chu_ky", 7.0)))
	var g := world.grid
	for x: int in [flood_cols, Grid.W - 1 - flood_cols]:
		for y in Grid.H:
			var c := Vector2i(x, y)
			if g.tile(c) == Grid.FLOOR:
				g.set_tile(c, Grid.SHALLOW)
	world.props.slow_terrain = true
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "nuoc_dang", "cot": flood_cols})


func _in_water(enemy: Enemy, world: World) -> bool:
	return world.grid.is_shallow(Grid.cell_of(enemy.pos))


## Lúc nghỉ, nước dâng: trùm rời ô nước nông (chơi thử 29/10 lỗi 8 — trước đây ngồi yên ở mép nước).
func _avoid_cell(world: World, c: Vector2i) -> bool:
	return flood_on and world.grid.is_shallow(c)


func _move_mult(enemy: Enemy, world: World) -> float:
	return 1.0 - water_slow if flood_on and _in_water(enemy, world) else 1.0


func damage_factor(enemy: Enemy, world: World, _hit_pos: Vector2) -> float:
	return water_mult if flood_on and _in_water(enemy, world) else 1.0


func _on_phase(enemy: Enemy, world: World, phase: int) -> void:
	if phase >= 3 and not flood_on:
		flood_on = true
		flood_cols = 0
		action(enemy, world, "dang_nuoc")
		_flood(enemy, world)


# ---------------------------------------------------------------- đòn

func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage_steps = 0
	enemy.vel = Vector2.ZERO
	match id:
		"A":
			stage = Stage.TU_LUA
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
			enemy.anim = "windup"
			_face(enemy, world.player.pos)
			action(enemy, world, "tu_lua")
		"B":
			stage = Stage.VUOT
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.5))
			enemy.anim = "windup"
			_face(enemy, world.player.pos)
			fan_dirs = AIKit.fan_dirs(enemy.facing, maxi(1, int(num(id, "so_vien", 5.0))),
				num(id, "goc_quat", 60.0) / float(maxi(1, int(num(id, "so_vien", 5.0)) - 1)))
			for dv in fan_dirs:
				world.add_telegraph(Telegraph.line(enemy.pos, dv, AIKit.ray_length(world.grid, enemy.pos, dv, num(id, "dai_vach_toi_da", 320.0)),
					num(id, "rong_vach", 6.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))
			action(enemy, world, "gio_vuot")
		"C":
			_begin_dash(enemy, world, id)
		"D":
			stage = Stage.KHOI
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
			enemy.anim = "windup"
			action(enemy, world, "khoi")
		"E":
			_begin_rain(enemy, world, id)
		"F":
			stage = Stage.BAO
			bao_fire = false
			spiral_shots = 0
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
			enemy.anim = "windup"
			var to := world.player.pos - enemy.pos
			spiral_a0 = to.angle() if to.length_squared() > 0.0001 else PI * 0.5
			world.add_telegraph(Telegraph.ring(enemy.pos, num(id, "ban_kinh_tu", 24.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))
			action(enemy, world, "tu_lua_tam")
		_:
			stage = Stage.NONE
			stage_len = 1


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match stage:
		Stage.TU_LUA:
			enemy.vel = Vector2.ZERO
			_face(enemy, world.player.pos)
			if stage_steps >= stage_len:
				enemy.anim = "attack"
				_launch_fires(enemy, world, id)
				return true
			return false
		Stage.VUOT:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				enemy.anim = "attack"
				action(enemy, world, "vuot")
				for dv in fan_dirs:
					shoot(enemy, world, enemy.pos, dv, num(id, "toc_dan", 100.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
						int(num(id, "loai_dan", 1.0)), _name(id))
				return true
			return false
		Stage.VACH, Stage.LAO:
			if _tick_dash(enemy, world, id):
				stage = Stage.HOI
				stage_steps = 0
				stage_len = maxi(1, steps_of(id, "hoi", 0.6))
				enemy.anim = "idle"
			return false
		Stage.HOI:
			enemy.vel = Vector2.ZERO
			return stage_steps >= stage_len
		Stage.KHOI:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				_begin_human(enemy, world, id)
			return false
		Stage.NGUOI:
			return _tick_human(enemy, world, id)
		Stage.MUA:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				enemy.anim = "attack"
				action(enemy, world, "mua_lua")
				for c in rain_rings:
					if strike_ring(enemy, world, c, num(id, "ban_kinh", 14.0), dmg(world, id), _name(id)):
						break
				rain_rings = PackedVector2Array()
				return true
			return false
		Stage.BAO:
			enemy.vel = Vector2.ZERO
			if not bao_fire:
				if stage_steps >= stage_len:
					bao_fire = true
					stage_steps = 0
					stage_len = maxi(1, steps_of(id, "thoi_gian", 3.0))
					enemy.anim = "attack"
					action(enemy, world, "bao_lua")
					_spiral_shot(enemy, world, id)
				return false
			var gap := maxi(1, steps_of(id, "nhip", 0.15))
			if stage_steps % gap == 0 and stage_steps < stage_len:
				_spiral_shot(enemy, world, id)
			return stage_steps >= stage_len
	return true


# ---------------------------------------------------------------- D: ba bóng người

func _begin_human(enemy: Enemy, world: World, id: String) -> void:
	_clear_decoys(world)
	var spots := _pick_spots(enemy, world, id)
	var real_i := world.rng.ai.randi() % spots.size()
	enemy.pos = spots[real_i]
	_face(enemy, world.player.pos)
	human = true
	tails_hidden = true
	real_hits = 0
	last_real_hit = -1000000
	var ch := enemy.chain
	ch.radius[ch.main_index] = human_r
	_set_contact(enemy, 0.0, "cham")
	_layout_tails(enemy)
	var fakes: Array = []
	for i in spots.size():
		if i == real_i:
			continue
		var d := _spawn_decoy(enemy, world, spots[i], enemy.kind + "_gia", human_r, true)
		d.facing = (world.player.pos - d.pos).normalized() if world.player.pos.distance_squared_to(d.pos) > 0.01 else Vector2.DOWN
		fakes.append(spots[i])
	stage = Stage.NGUOI
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "thoi_gian", 8.0))
	volley_steps = maxi(1, steps_of(id, "ban_dau", 1.0))
	enemy.anim = "idle"
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "hoa_nguoi", "real": enemy.pos, "bong": fakes})


## 3 chỗ (hoặc `so_bong`) trên sàn đi được, cách nhau ≥ `cach_nhau`, cách người chơi ≥ `cach_nguoi_choi`; rút theo `world.rng.ai`.
## Thiếu chỗ thì nới dần khoảng cách (×0,75 mỗi lần).
func _pick_spots(enemy: Enemy, world: World, id: String) -> PackedVector2Array:
	var g := world.grid
	var n := maxi(1, int(num(id, "so_bong", 3.0)))
	var cands := PackedVector2Array()
	for y in range(1, Grid.H - 1):
		for x in range(1, Grid.W - 1):
			var c := Vector2i(x, y)
			var at := Grid.cell_center(c)
			if g.tile(c) == Grid.FLOOR and not g.circle_blocked(at, maxf(human_r, 10.0), false):
				cands.append(at)
	var apart := num(id, "cach_nhau", 96.0)
	var away := num(id, "cach_nguoi_choi", 64.0)
	for attempt in 6:
		var pool := PackedVector2Array()
		for at in cands:
			if at.distance_to(world.player.pos) >= away:
				pool.append(at)
		var out := PackedVector2Array()
		var tries := 0
		while out.size() < n and not pool.is_empty() and tries < 200:
			tries += 1
			var k := world.rng.ai.randi() % pool.size()
			var at := pool[k]
			pool.remove_at(k)
			var ok := true
			for q in out:
				if q.distance_to(at) < apart:
					ok = false
					break
			if ok:
				out.append(at)
		if out.size() >= n:
			return out
		apart *= 0.75
		away *= 0.75
	var fb := PackedVector2Array([enemy.pos])
	return fb


func _tick_human(enemy: Enemy, world: World, id: String) -> bool:
	enemy.vel = Vector2.ZERO
	_face(enemy, world.player.pos)
	var live := _live_decoys(world)
	for d in live:
		var to := world.player.pos - d.pos
		if to.length_squared() > 0.01:
			d.facing = to.normalized()
		_layout_decoy(d)
	volley_steps -= 1
	if volley_steps <= 0:
		volley_steps = maxi(1, steps_of(id, "nhip", 1.5))
		enemy.anim = "attack"
		_human_volley(enemy, world, id, enemy.pos)
		for d in live:
			_human_volley(enemy, world, id, d.pos)
	if stage_steps >= stage_len or real_hits >= int(num(id, "trung_toi_da", 3.0)):
		_end_human(enemy, world)
		return true
	return false


func _human_volley(enemy: Enemy, world: World, id: String, at: Vector2) -> void:
	var to := world.player.pos - at
	var base := to.normalized() if to.length_squared() > 0.0001 else Vector2.DOWN
	var n := maxi(1, int(num(id, "so_vien", 3.0)))
	for dv in AIKit.fan_dirs(base, n, num(id, "goc_quat", 30.0) / float(maxi(1, n - 1))):
		shoot(enemy, world, at, dv, num(id, "toc_dan", 90.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id), int(num(id, "loai_dan", 0.0)),
			_name(id))


func _end_human(enemy: Enemy, world: World) -> void:
	_clear_decoys(world)
	if not human:
		return
	human = false
	tails_hidden = false
	var ch := enemy.chain
	ch.radius[ch.main_index] = body_r
	enemy.pos = free_spot(world.grid, enemy.pos, enemy.radius)   # chỗ bóng người chỉ chắc trống cho hb người
	_set_contact(enemy, contact_base, "cham")
	_layout_tails(enemy)
	enemy.anim = "idle"
	action(enemy, world, "hien_hinh")


func _on_decoy_killed(enemy: Enemy, world: World, decoy: Enemy) -> void:
	var n := maxi(1, int(num("D", "so_vien_no", 4.0)))
	for i in n:
		var dv := Vector2.RIGHT.rotated(PI * 0.25 + TAU * float(i) / float(n))
		shoot(enemy, world, decoy.pos, dv, num("D", "toc_no", 60.0), num("D", "ban_kinh_dan", 4.0), dmg(world, "D", "st_no"),
			int(num("D", "loai_no", 1.0)), _name("D"))
	var healed := heal_capped(enemy, num("D", "hoi_mau", 0.02) * enemy.hp_max)
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "hoi_mau", "amount": healed, "pos": decoy.pos})


## Vị trí bản thật (để kiểm đọc được / bot): chính trùm.
func real_pos(enemy: Enemy) -> Vector2:
	return enemy.pos


## Mọi bản đang có (bản thật trước, rồi các bản giả còn sống).
func copies(enemy: Enemy, world: World) -> Array[Enemy]:
	var out: Array[Enemy] = [enemy]
	for u in decoys:
		var e := world.find_enemy(u)
		if e != null and e.alive:
			out.append(e)
	return out


# ---------------------------------------------------------------- E, F

func _begin_rain(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.MUA
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
	enemy.anim = "windup"
	var p := world.player.pos
	var n := maxi(1, int(num(id, "so_vong", 6.0)))
	var r := num(id, "ban_kinh", 14.0)
	rain_rings = PackedVector2Array([p])
	var a0 := world.rng.ai.randf() * TAU
	for i in n - 1:
		rain_rings.append(p + Vector2.RIGHT.rotated(a0 + TAU * float(i) / float(maxi(1, n - 1))) * num(id, "cach", 40.0))
	for c in rain_rings:
		world.add_telegraph(Telegraph.ring(c, r, tele_seconds(stage_len), enemy.uid, dmg(world, id)))
	action(enemy, world, "goi_mua")


func _spiral_shot(enemy: Enemy, world: World, id: String) -> void:
	var arms := maxi(1, int(num(id, "so_nhanh", 2.0)))
	var t := float(spiral_shots) * float(maxi(1, steps_of(id, "nhip", 0.15))) * World.DT
	var a := spiral_a0 + deg_to_rad(num(id, "quay", 90.0)) * t
	for k in arms:
		shoot(enemy, world, enemy.pos, Vector2.RIGHT.rotated(a + TAU * float(k) / float(arms)), num(id, "toc_dan", 90.0),
			num(id, "ban_kinh_dan", 4.0), dmg(world, id), int(num(id, "loai_dan", 0.0)), _name(id))
	spiral_shots += 1


# ---------------------------------------------------------------- hủy / xong / chết

func _abort_attack(enemy: Enemy, world: World, _id: String) -> void:
	_end_human(enemy, world)
	_set_contact(enemy, contact_base, "cham")
	rain_rings = PackedVector2Array()
	bao_fire = false
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"
	enemy.vel = Vector2.ZERO


func _finish_attack(enemy: Enemy, _world: World, _id: String) -> void:
	_set_contact(enemy, 0.0 if human else contact_base, "cham")
	stage = Stage.NONE
	stage_steps = 0
	bao_fire = false
	enemy.anim = "idle"


func on_death(enemy: Enemy, world: World) -> void:
	super.on_death(enemy, world)
	human = false
	tails_hidden = false
	action(enemy, world, "chim_nuoc")


# ---------------------------------------------------------------- bot (07 §9.3)

## Lúc hóa người: đứng cách bản thật 40 px về phía người chơi (gần bản thật hơn mọi bản giả — tự ngắm chọn bản gần nhất).
func bot_goal(enemy: Enemy, world: World) -> Vector2:
	if not (human and stage == Stage.NGUOI):
		return Vector2.INF
	var to := world.player.pos - enemy.pos
	var dirv := to.normalized() if to.length_squared() > 0.01 else Vector2.DOWN
	return free_spot(world.grid, enemy.pos + dirv * 40.0, 6.0)


## Đạn sẽ sinh trong `horizon` giây: lửa cáo A (thẳng, chưa lái), quạt vuốt B, loạt quạt của các bóng người D, các viên bão lửa F kế tiếp.
func forecast(enemy: Enemy, world: World, horizon: float) -> Array:
	var out: Array = []
	var id := current
	if id == "":
		return out
	match stage:
		Stage.TU_LUA:
			var t := float(stage_len - stage_steps) * World.DT
			if t <= horizon:
				var tips := fire_points(enemy)
				var n := maxi(1, int(num(id, "so_vien", 3.0)))
				var to := world.player.pos - enemy.pos
				var base := to.normalized() if to.length_squared() > 0.0001 else Vector2.DOWN
				var spd := world.enemy_bullet_speed(num(id, "toc_dan", 60.0), true)
				var dirs := AIKit.fan_dirs(base, n, num(id, "goc_xoe", 40.0) / float(maxi(1, n - 1)))
				for i in n:
					var at: Vector2 = tips[i % tips.size()] if not tips.is_empty() else enemy.pos
					out.append({"pos": at, "vel": dirs[i] * spd, "radius": num(id, "ban_kinh_dan", 4.0), "t": t})
		Stage.VUOT:
			var t := float(stage_len - stage_steps) * World.DT
			if t <= horizon:
				var spd := world.enemy_bullet_speed(num(id, "toc_dan", 100.0), true)
				for dv in fan_dirs:
					out.append({"pos": enemy.pos, "vel": dv * spd, "radius": num(id, "ban_kinh_dan", 4.0), "t": t})
		Stage.NGUOI:
			var t := float(volley_steps - 1) * World.DT
			if t <= horizon:
				var spd := world.enemy_bullet_speed(num(id, "toc_dan", 90.0), true)
				var n := maxi(1, int(num(id, "so_vien", 3.0)))
				for c in copies(enemy, world):
					var to := world.player.pos - c.pos
					var base := to.normalized() if to.length_squared() > 0.0001 else Vector2.DOWN
					for dv in AIKit.fan_dirs(base, n, num(id, "goc_quat", 30.0) / float(maxi(1, n - 1))):
						out.append({"pos": c.pos, "vel": dv * spd, "radius": num(id, "ban_kinh_dan", 4.0), "t": maxf(0.0, t)})
		Stage.BAO:
			var gap := maxi(1, steps_of(id, "nhip", 0.15))
			var spd := world.enemy_bullet_speed(num(id, "toc_dan", 90.0), true)
			var arms := maxi(1, int(num(id, "so_nhanh", 2.0)))
			var total := maxi(1, steps_of(id, "thoi_gian", 3.0))
			var shot := spiral_shots
			var t0 := float(stage_len - stage_steps) * World.DT if not bao_fire else float(gap - stage_steps % gap) * World.DT
			var t := t0
			while t <= horizon and shot * gap < total + gap:
				var a := spiral_a0 + deg_to_rad(num(id, "quay", 90.0)) * float(shot * gap) * World.DT
				for k in arms:
					out.append({"pos": enemy.pos, "vel": Vector2.RIGHT.rotated(a + TAU * float(k) / float(arms)) * spd,
						"radius": num(id, "ban_kinh_dan", 4.0), "t": maxf(0.0, t)})
				shot += 1
				t += float(gap) * World.DT
	return out


func _hash_extra() -> Array:
	return _hash_base() + [seg_bounds, human, real_hits, last_real_hit, volley_steps, rain_rings, spiral_a0, spiral_shots, bao_fire, flood_on, flood_cols,
		flood_steps, fan_dirs]
