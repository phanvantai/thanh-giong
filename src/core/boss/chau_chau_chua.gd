class_name ChauChauChuaAI
extends CaoChungAI
## Trùm phụ chương 5 — Châu Chấu Chúa (docs/11 §2 #7, 1.2 "Ngựa sắt"; dữ liệu `assets/data/trum/chau_chau_chua.json`). *Sáng tạo của game*
## (yêu vật sinh từ khói lửa binh đao, §2 #6 — không phải người, không phải ngựa). Khuôn `cao_ba_duoi.gd`: thân + `duoi` (2 cánh × 2 đốt,
## chạm 0) dùng chung CaoChungAI (đi giữ khoảng, vồ có vạch, choáng khi đâm tường / tảng đá, không ra đòn khi người chơi đang tuyệt chiêu).
## Sơ đồ `c5_phu` (bố cục + nền c3_phu, sáu tảng đá). Một pha, chu kỳ A → C → A → B.
##   A "vo" (Vồ) — vạch đỏ `bao_truoc` (0,8 s) dài đúng quãng sẽ lao → lao `toc_lao` px/s tới khi thân chạm tường / đá; chạm thân lúc lao
##     `st` 26 (đòn đã báo). Đâm tường / đá → **choáng** `choang` (1 s, `enemy_action "choang"`) — cơ hội đánh.
##   B "goi_bay" (Gọi bầy) — rung cánh `bao_truoc` (0,5 s; `enemy_action "rung_canh"`, không gây sát thương) → gọi `so_con` (3) Châu Chấu
##     Lửa (quái phụ `quai`, AI bay vòng quanh của hàng quai.json) quanh thân, tối đa `toi_da_song` (6) con sống, cách người chơi ≥
##     `cach_nguoi_choi` px (`enemy_action "goi_bay"`).
##   C "quat_lua" (Quạt) — tụ lửa `bao_truoc` (0,5 s; `enemy_action "tu_lua"`) → quạt `so_vien` (7) viên xòe `goc` (60°) về người chơi,
##     `toc_dan` px/s, mỗi viên `st` 14 (≤ 15: báo trước không bắt buộc, vẫn có hình tụ lửa ≥ 0,45 s).
##   D "vong_lua" (Ác Mộng, gắn vào A) — đúng lúc dừng vồ: `so_vien` (8) viên tỏa tròn, khe hướng về người chơi.
## Không RNG riêng (vị trí gọi bầy tất định quanh thân). Đọc cho view / bot: `stage`, `hinh` (di | vo | tu_lua | choang | goi_bay),
## `fire_points`, `forecast`. Sự kiện `enemy_action.action`: gam, vo, choang, rung_canh, goi_bay, tu_lua, quat_lua, vong_lua.

## Chỗ gọi bầy quanh thân (px, lệch so với tâm thân) — thử lần lượt, bỏ chỗ bị chặn / quá gần người chơi.
const SWARM_OFFSETS: Array[Vector2] = [Vector2(-24, -16), Vector2(24, -16), Vector2(0, -28), Vector2(-28, 12), Vector2(28, 12),
	Vector2(0, 24)]

var ring_after_dash: bool = false   # Ác Mộng D đang gắn vào lần vồ này
var fan_dirs_cache: PackedVector2Array = PackedVector2Array()


func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage_steps = 0
	enemy.vel = Vector2.ZERO
	match id:
		"A":
			ring_after_dash = false
			_begin_dash(enemy, world, id)
		"B":
			stage = Stage.BAO
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.5))
			enemy.anim = "windup"
			_face(enemy, world.player.pos)
			action(enemy, world, "rung_canh")
		"C":
			stage = Stage.TU_LUA
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.5))
			enemy.anim = "windup"
			_face(enemy, world.player.pos)
			action(enemy, world, "tu_lua")
		_:
			stage = Stage.NONE
			stage_len = 1


func _begin_attached(_enemy: Enemy, _world: World, id: String, _base: String) -> void:
	if id == "D":
		ring_after_dash = true


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match stage:
		Stage.VACH, Stage.LAO:
			if _tick_dash(enemy, world, id):
				if ring_after_dash:
					ring_after_dash = false
					action(enemy, world, "vong_lua")
					_ring(enemy, world, enemy.pos, int(num("D", "so_vien", 8.0)), num("D", "toc_dan", 90.0), num("D", "ban_kinh_dan", 4.0),
						dmg(world, "D"), int(num("D", "loai_dan", 0.0)), _name("D"))
				stage = Stage.CHOANG
				stage_steps = 0
				stage_len = maxi(1, steps_of(id, "choang", 1.0))
				enemy.anim = "stun"
				action(enemy, world, "choang")
			return false
		Stage.CHOANG:
			enemy.vel = Vector2.ZERO
			enemy.anim = "stun"
			return stage_steps >= stage_len
		Stage.BAO:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				enemy.anim = "attack"
				_summon(enemy, world, id)
				return true
			return false
		Stage.TU_LUA:
			enemy.vel = Vector2.ZERO
			_face(enemy, world.player.pos)
			if stage_steps >= stage_len:
				enemy.anim = "attack"
				_fan(enemy, world, id)
				return true
			return false
	return true


## Hướng quạt C (nhắm người chơi lúc bắn).
func _fan_dirs(enemy: Enemy, world: World, id: String) -> PackedVector2Array:
	var to := world.player.pos - enemy.pos
	var base := to.normalized() if to.length_squared() > 0.0001 else Vector2.DOWN
	var n := maxi(1, int(num(id, "so_vien", 7.0)))
	return PackedVector2Array(AIKit.fan_dirs(base, n, num(id, "goc", 60.0) / float(maxi(1, n - 1))))


func _fan(enemy: Enemy, world: World, id: String) -> void:
	action(enemy, world, "quat_lua")
	fan_dirs_cache = _fan_dirs(enemy, world, id)
	for dv in fan_dirs_cache:
		shoot(enemy, world, enemy.pos, dv, num(id, "toc_dan", 90.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
			int(num(id, "loai_dan", 0.0)), _name(id))


func _summon(enemy: Enemy, world: World, id: String) -> void:
	var kind := str(don(id).get("quai", "chau_chau_lua"))
	if kind == "" or not world.rules.enemies.has(kind):
		return
	var alive := 0
	for e in world.enemies:
		if e.alive and e.minion and e.kind == kind:
			alive += 1
	var n := mini(int(num(id, "so_con", 3.0)), int(num(id, "toi_da_song", 6.0)) - alive)
	var away := num(id, "cach_nguoi_choi", 40.0)
	var r := float((world.rules.enemies[kind] as Dictionary).get("hb", 4))
	var made := 0
	for off in SWARM_OFFSETS:
		if made >= n:
			break
		var q := enemy.pos + off
		if world.grid.circle_blocked(q, r, true) or q.distance_to(world.player.pos) < away:
			continue
		world.add_enemy(Spawner.make_enemy(world, kind, q, false, true))
		made += 1
	action(enemy, world, "goi_bay")


func _abort_attack(enemy: Enemy, _world: World, _id: String) -> void:
	_set_contact(enemy, contact_base, "cham")
	ring_after_dash = false
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"
	enemy.vel = Vector2.ZERO


func _finish_attack(enemy: Enemy, _world: World, _id: String) -> void:
	_set_contact(enemy, contact_base, "cham")
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"


func _pose() -> String:
	if stage == Stage.BAO:
		return "goi_bay"
	return super._pose()


## Đạn sẽ sinh trong `horizon` giây (07 §9.3 `foresee`): quạt C lúc tụ lửa (hướng tính như lúc bắn, người chơi đứng yên).
func forecast(enemy: Enemy, world: World, horizon: float) -> Array:
	var out: Array = []
	if current == "C" and stage == Stage.TU_LUA:
		var t := float(stage_len - stage_steps) * World.DT
		if t <= horizon:
			var spd := world.enemy_bullet_speed(num("C", "toc_dan", 90.0), true)
			for dv in _fan_dirs(enemy, world, "C"):
				out.append({"pos": enemy.pos, "vel": dv * spd, "radius": num("C", "ban_kinh_dan", 4.0), "t": t})
	return out


func _hash_extra() -> Array:
	return _hash_base() + [ring_after_dash]
