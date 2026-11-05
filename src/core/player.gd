class_name Player
extends RefCounted
## Lạc Long Quân trong mô phỏng (docs/02 §2.2, §4.1; docs/07 §8). Đi/dừng có tăng tốc 0,06 s và dừng 0,04 s,
## thả tay 0,08 s thì tự đánh, mỗi đòn 0,10 s ra tay (di chuyển thì hủy, không tốn hồi đòn), hồi đòn chạy cả khi chạy.
## Mọi số lấy từ assets/data/nguoi_choi.json + vu_khi.json qua `World.rules`; chỉ số dẫn xuất ở `stats` (kỹ năng sửa qua SkillEffects).
## Hóa Rồng (02 §3): logic ở `LongKhi` (src/core/long_khi.gd); thân rồng là `dragon_chain` (Chain 4 đốt, view vẽ).
## 1.1 (docs/10 §7): `nhan_vat` = "au_co" → cùng thân này là Âu Cơ: thanh `long_khi` là **Tiên Khí**, trạng thái `DRAGON` là **tuyệt chiêu**
## chung (Hóa Rồng của Long Quân / Áo Lông Tiên của Âu Cơ — `is_ultimate()`), LongKhi rẽ nhánh theo `LongKhi.kieu(p)`.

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
var target_uid: int = 0         # mục tiêu của đòn đang ra tay (quái; 0 khi ngắm vật thể)
var target_cell: Vector2i = Vector2i(-1, -1)  # ô vật thể đang ngắm (vò, vò dầu, sò mở — World.select_aim); (-1, -1) = ngắm quái
var shots_fired: int = 0        # số đòn chính đã bắn trong lượt (Sắt Nung "mỗi đòn thứ 4", M1)
# --- M2 ---
var shield_hits: int = 0        # Trống Hộ Mệnh (Mặt Trống): số đòn khiên còn chặn trong phòng trùm phụ / trùm
var room_hit_taken: bool = false  # đã mất máu trong phòng này chưa (Rùa Che: đòn đầu tiên mỗi phòng giảm 50% / 100%)
# --- 1.1 Âu Cơ / 1.2 Thánh Gióng (World._init_common đặt từ RunState.nhan_vat; chỉ vào băm khi là Âu Cơ — Gióng: RunState.lon_bong) ---
var nhan_vat: String = RunState.LAC_LONG_QUAN
var feather_cd: int = 0         # Áo Lông Tiên: số bước tới loạt lông kế (0 = bắn ở bước này)

# --- Hóa Rồng (LongKhi) ---
var dragon_chain: Chain = null  # thân rồng nước (đốt 0 = đầu = pos); null khi không hóa
var dragon_hits: Dictionary = {}  # uid quái → số bước tới lần chạm kế (150% ATK mỗi 0,25 s mỗi quái)
var dragon_retarget: int = 0    # bước tới lần tính lại "chỗ đông quái nhất" (0,3 s)
var dragon_goal: Vector2 = Vector2.ZERO
var dragon_has_goal: bool = false

## Chỉ số dẫn xuất (tính lại khi đổi kỹ năng/vũ khí). Khóa: atk_base, atk_flat, atk_pct, weapon_level, level_coef,
## w_dmg, attack_speed, move_speed, crit_chance, crit_mult, crit_bonus, reduce_pct, reduce_cap, lk_mult,
## hb_bullet, hb_wall, invuln_after_hit, near_pad, bullet_speed, bullet_radius, bullet_pierce, bullet_kind, knockback,
## shell_pct, Hóa Rồng: dragon_* (xem World._recompute_stats). Danh sách đầy đủ: docs/API.md §1.
var stats: Dictionary = {}


func state_name() -> String:
	return STATE_NAMES[state]


## Lượt này là Âu Cơ (1.1).
func is_au_co() -> bool:
	return nhan_vat == RunState.AU_CO


## Lượt này là Thánh Gióng (1.2, docs/11 §2 #3): tuyệt chiêu Ngựa Sắt = Hóa Rồng (`LongKhi.kieu` = "rong", `is_au_co()` false).
func is_thanh_giong() -> bool:
	return nhan_vat == RunState.THANH_GIONG


## Lớn Bổng (1.2, docs/11 §2 #4 — 兒身驟大, N1): sạch một phòng chiến đấu (`RoomRunner.COMBAT_TYPES`) → +`mau_moi_phong` máu tối đa
## (tới trần `tran` cộng dồn trong lượt, `RunState.lon_bong`) rồi hồi `hoi_moi_phong` (vẫn hồi khi đã chạm trần). World.push_event gọi
## ở `room_cleared`. Trả số máu tối đa vừa thêm. Ví dụ: Gióng 80 máu sạch 8 phòng chiến đấu → 96 máu tối đa ở phòng 10.
func lon_bong(world: World, room_type: String) -> int:
	if not is_thanh_giong() or state == State.DEAD or not RoomRunner.COMBAT_TYPES.has(room_type):
		return 0
	var t := World.char_table(world.rules, nhan_vat)
	var per := maxi(0, int(RulesData.num(t, "lon_bong/mau_moi_phong", 2.0)))
	var cap := maxi(0, int(RulesData.num(t, "lon_bong/tran", 30.0)))
	var add := clampi(cap - world.state.lon_bong, 0, per)
	if add > 0:
		world.state.lon_bong += add
		hp_max += add
	world.heal_player(maxi(0, int(RulesData.num(t, "lon_bong/hoi_moi_phong", 2.0))))
	return add


## Cờ chung "đang tuyệt chiêu" (Hóa Rồng hoặc Áo Lông Tiên) — kỹ năng, AI, HUD, view đọc cờ này thay cho tên Hóa Rồng.
func is_ultimate() -> bool:
	return state == State.DRAGON


func is_vulnerable() -> bool:
	return state != State.DRAGON and state != State.DEAD and invuln_steps <= 0


func is_attacking_state() -> bool:
	return state == State.ATTACKING or state == State.WINDUP


## ATK hiện tại (02 §11). Long Huyết (Mặt Trống): dưới `low_hp_ratio` máu thì Σ%công + `low_hp_atk_pct`.
func attack_value() -> float:
	var pct: float = stats.get("atk_pct", 0.0)
	if is_low_hp():
		pct += float(stats.get("low_hp_atk_pct", 0.0))
	return Damage.attack(stats.get("atk_base", 10.0), stats.get("atk_flat", 0.0), pct,
		int(stats.get("weapon_level", 1)), stats.get("level_coef", 0.08))


## Long Huyết: máu dưới ngưỡng (`stats.low_hp_ratio`, 0 = không có ô).
func is_low_hp() -> bool:
	var r: float = stats.get("low_hp_ratio", 0.0)
	return r > 0.0 and float(hp) < float(hp_max) * r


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
	if f.ultimate or LongKhi.wants_auto(world):
		_try_ultimate(world)


func _tick_move(world: World, move: Vector2) -> void:
	var speed: float = stats.get("move_speed", 72.0) * world.props.player_speed_mult(world.grid, pos)
	if is_low_hp():
		speed *= 1.0 + float(stats.get("low_hp_move_pct", 0.0))
	if speed <= 0.0:
		vel = Vector2.ZERO   # bị Trói (bẫy kẹp chương 2 — Props.player_speed_mult = 0): đứng sững
		return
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
		if cooldown <= 0.0 and world.can_fire_weapon():   # Rìu Xéo: chỉ một loạt bay cùng lúc (02 §14)
			var t := world.select_aim(pos)
			if t != null:
				state = State.WINDUP
				windup_steps = int(stats["windup_steps"])
				# Hồi đòn tính từ lúc bắt đầu ra tay → nhịp đòn đúng 1 / tốc_đánh (02 §11 ví dụ 1,02 đòn/s).
				# Nước nông / triều dâng: +20% tốc đánh (THIET_KE_MAN §3.4).
				var aspd := float(stats.get("attack_speed", 1.02)) * world.props.attack_speed_mult(world.grid, pos)
				cooldown = 1.0 / maxf(0.01, aspd)
				target_uid = t.enemy.uid if t.enemy != null else 0
				target_cell = t.cell
				var to := t.point - pos
				if to.length_squared() > 0.0001:
					facing = to.normalized()
				world.push_event(Events.ATTACK_WINDUP, {"target": target_uid, "dir": facing, "cell": target_cell})
	elif state == State.WINDUP:
		windup_steps -= 1
		if windup_steps <= 0:
			state = State.ATTACKING
			if world.fire_player_volley():
				shots_fired += 1
			else:
				cooldown = 0.0  # mục tiêu chết và hết quái: hủy đòn như khi di chuyển (không tốn hồi đòn, không tính đòn)


## Tuyệt chiêu: Hóa Rồng (02 §3 — thân rồng, chạm quái, xóa đạn, sóng nước) hoặc Áo Lông Tiên (docs/10 §7) — LongKhi.tick_ultimate.
func _tick_dragon(world: World, move: Vector2) -> void:
	LongKhi.tick_ultimate(world, self, move)


func _try_ultimate(world: World) -> void:
	if state == State.DRAGON or state == State.DEAD:
		return
	if not LongKhi.is_full(self):
		world.push_event(Events.ULTIMATE_DENIED)
		return
	if state == State.WINDUP:
		world.push_event(Events.ATTACK_CANCELLED, {"reason": "dragon"})
		cooldown = 0.0
	LongKhi.start_ultimate(world, self)


## Cộng Long Khí (nhân `(1 + Σ%nhanh)` = stats.lk_mult). Đầy thì báo một lần. Không tích khi đang Hóa Rồng / đã chết (02 §14).
func add_long_khi(world: World, amount: float) -> void:
	var cap: float = stats["lk_max"]
	if long_khi >= cap or state == State.DRAGON or state == State.DEAD:
		return
	# "Rồng giận" (thử thách ngày): mọi nguồn nạp × `he_so.long_khi`.
	var k := float(world.state.challenge_mod("long_khi", 1.0)) if world != null and world.state != null else 1.0
	long_khi = minf(cap, long_khi + amount * float(stats.get("lk_mult", 1.0)) * k)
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
	target_cell = Vector2i(-1, -1)
	shield_hits = 0
	room_hit_taken = false
	dragon_chain = null
	dragon_hits = {}
	dragon_retarget = 0
	dragon_has_goal = false
	feather_cd = 0


func hash_parts() -> Array:
	var parts: Array = [pos, vel, state, hp, hp_max, long_khi, stand_steps, windup_steps, cooldown, invuln_steps,
		dragon_steps, near_miss_cd_steps, spike_steps, shots_fired, facing, target_uid, target_cell,
		dragon_chain.hash_parts() if dragon_chain != null else null, World.canonical(dragon_hits), dragon_retarget,
		dragon_goal, dragon_has_goal, shield_hits, room_hit_taken]
	if is_au_co():
		parts.append_array([nhan_vat, feather_cd])   # chỉ Âu Cơ: băm Long Quân như 1.0
	return parts
