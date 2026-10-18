class_name Player
extends RefCounted
## Lạc Long Quân trong mô phỏng (docs/02 §2.2, §4.1; docs/07 §8). Đi/dừng có tăng tốc 0,06 s và dừng 0,04 s,
## thả tay 0,08 s thì tự đánh, mỗi đòn 0,10 s ra tay (di chuyển thì hủy, không tốn hồi đòn), hồi đòn chạy cả khi chạy.
## Mọi số lấy từ data/nguoi_choi.json + vu_khi.json qua `World.rules`; chỉ số dẫn xuất ở `stats` (kỹ năng sửa qua SkillEffects, M1).

enum State { STANDING, MOVING, WINDUP, ATTACKING, DRAGON, DEAD }

const STATE_NAMES: PackedStringArray = ["standing", "moving", "windup", "attacking", "dragon", "dead"]

var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.UP
var state: int = State.STANDING
var hp: int = 100
var hp_max: int = 100
var long_khi: float = 0.0

var stand_steps: int = 0        # số bước đứng yên liên tục
var windup_steps: int = 0       # số bước ra tay còn lại
var cooldown: float = 0.0       # giây hồi đòn còn lại
var invuln_steps: int = 0       # bất tử còn lại (sau trúng đòn, hồi sinh, Hóa Rồng)
var dragon_steps: int = 0
var near_miss_cd_steps: int = 0
var spike_steps: int = 0        # số bước đứng liên tục trên gai
var target_uid: int = 0         # mục tiêu của đòn đang ra tay
var shots_fired: int = 0        # số đòn chính đã bắn trong lượt (Sắt Nung "mỗi đòn thứ 4", M1)

## Chỉ số dẫn xuất (tính lại khi đổi kỹ năng/vũ khí). Khóa: atk_base, atk_flat, atk_pct, weapon_level, level_coef,
## w_dmg, attack_speed, move_speed, crit_chance, crit_mult, crit_bonus, reduce_pct, reduce_cap, lk_mult,
## hb_bullet, hb_wall, invuln_after_hit, near_pad, bullet_speed, bullet_radius, bullet_pierce, bullet_kind.
var stats: Dictionary = {}


func state_name() -> String:
	return STATE_NAMES[state]


func is_vulnerable() -> bool:
	return state != State.DRAGON and state != State.DEAD and invuln_steps <= 0


func is_attacking_state() -> bool:
	return state == State.ATTACKING or state == State.WINDUP


## ATK hiện tại (02 §11).
func attack_value() -> float:
	return Damage.attack(stats.get("atk_base", 10.0), stats.get("atk_flat", 0.0), stats.get("atk_pct", 0.0),
		int(stats.get("weapon_level", 1)), stats.get("level_coef", 0.08))


## Một bước của người chơi. Thứ tự: hẹn giờ → di chuyển → tự đánh → Long Khí → Hóa Rồng.
func tick(world: World, f: InputFrame) -> void:
	if invuln_steps > 0:
		invuln_steps -= 1
	if near_miss_cd_steps > 0:
		near_miss_cd_steps -= 1
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - World.DT)
	if state == State.DEAD:
		vel = Vector2.ZERO
		return
	var move := f.move.limit_length(1.0)
	if state == State.DRAGON:
		_tick_dragon(world, move)
	else:
		_tick_move(world, move)
		_tick_attack(world, move)
		if is_attacking_state() and world.has_live_enemies():
			add_long_khi(world, float(stats["lk_per_s"]) * World.DT)
	if f.ultimate:
		_try_ultimate(world)


func _tick_move(world: World, move: Vector2) -> void:
	var speed: float = stats.get("move_speed", 72.0)
	var target := move * speed
	var accel_time: float = stats["accel_time"]
	var stop_time: float = stats["stop_time"]
	if target != Vector2.ZERO:
		vel = vel.move_toward(target, speed / maxf(accel_time, 0.001) * World.DT)
	else:
		vel = vel.move_toward(Vector2.ZERO, speed / maxf(stop_time, 0.001) * World.DT)
	if vel != Vector2.ZERO:
		var old := pos
		pos = world.grid.move_circle(pos, vel * World.DT, stats.get("hb_wall", 5.0), false)
		# Bị tường chặn thì vận tốc theo trục đó về 0 (không "dồn" vào tường).
		var moved := (pos - old) / World.DT
		if absf(moved.x) < absf(vel.x) - 0.01:
			vel.x = moved.x
		if absf(moved.y) < absf(vel.y) - 0.01:
			vel.y = moved.y
	if move != Vector2.ZERO:
		facing = move.normalized()


func _tick_attack(world: World, move: Vector2) -> void:
	if move != Vector2.ZERO:
		if state == State.WINDUP:
			cooldown = 0.0  # hủy đòn: không tốn thời gian hồi
			world.push_event(Events.ATTACK_CANCELLED, {"reason": "move"})
		state = State.MOVING
		stand_steps = 0
		windup_steps = 0
		return
	stand_steps += 1
	if state == State.MOVING:
		state = State.STANDING
	if state == State.STANDING and stand_steps >= int(stats["stand_steps"]):
		state = State.ATTACKING
	if state == State.ATTACKING:
		if cooldown <= 0.0:
			var t := world.select_target(pos)
			if t != null:
				state = State.WINDUP
				windup_steps = int(stats["windup_steps"])
				# Hồi đòn tính từ lúc bắt đầu ra tay → nhịp đòn đúng 1 / tốc_đánh (02 §11 ví dụ 1,02 đòn/s).
				cooldown = 1.0 / maxf(0.01, float(stats.get("attack_speed", 1.02)))
				target_uid = t.uid
				facing = (t.aim_point() - pos).normalized()
				world.push_event(Events.ATTACK_WINDUP, {"target": t.uid, "dir": facing})
	elif state == State.WINDUP:
		windup_steps -= 1
		if windup_steps <= 0:
			state = State.ATTACKING
			if world.fire_player_volley():
				shots_fired += 1
			else:
				cooldown = 0.0  # mục tiêu chết và hết quái: hủy đòn như khi di chuyển (không tốn hồi đòn, không tính đòn)


## Hóa Rồng (02 §3) — M0b: chỉ khung trạng thái (bất tử, chạy nhanh, không bắn). Thân rồng/sát thương/sóng ở M1 (Chain).
func _tick_dragon(world: World, move: Vector2) -> void:
	var speed: float = stats["dragon_speed"]
	vel = move * speed
	pos = world.grid.move_circle(pos, vel * World.DT, stats.get("hb_wall", 5.0), false)
	if move != Vector2.ZERO:
		facing = move.normalized()
	dragon_steps -= 1
	if dragon_steps <= 0:
		state = State.STANDING
		stand_steps = 0
		invuln_steps = maxi(invuln_steps, int(stats["dragon_invuln_steps"]))
		world.push_event(Events.DRAGON_ENDED)


func _try_ultimate(world: World) -> void:
	if state == State.DRAGON or state == State.DEAD:
		return
	if long_khi < float(stats["lk_max"]):
		world.push_event(Events.ULTIMATE_DENIED)
		return
	long_khi = 0.0
	state = State.DRAGON
	windup_steps = 0
	dragon_steps = int(stats["dragon_steps"])
	world.push_event(Events.DRAGON_STARTED)


## Cộng Long Khí (nhân `(1 + Σ%nhanh)` = stats.lk_mult). Đầy thì báo một lần.
func add_long_khi(world: World, amount: float) -> void:
	var cap: float = stats["lk_max"]
	if long_khi >= cap:
		return
	long_khi = minf(cap, long_khi + amount * float(stats.get("lk_mult", 1.0)))
	if long_khi >= cap:
		world.push_event(Events.LONG_KHI_FULL)


## Đặt lại phần tạm thời khi vào phòng (tất định từ trạng thái đầu phòng).
func reset_for_room(start: Vector2) -> void:
	pos = start
	vel = Vector2.ZERO
	facing = Vector2.UP
	if state != State.DEAD:
		state = State.STANDING
	stand_steps = 0
	windup_steps = 0
	cooldown = 0.0
	invuln_steps = 0
	dragon_steps = 0
	near_miss_cd_steps = 0
	spike_steps = 0
	target_uid = 0


func hash_parts() -> Array:
	return [pos, vel, state, hp, hp_max, long_khi, stand_steps, windup_steps, cooldown, invuln_steps,
		dragon_steps, near_miss_cd_steps, spike_steps, shots_fired]
