class_name Status
extends RefCounted
## Trạng thái của quái (docs/02 §4.4): Chậm, Cháy, Độc, Trói, Choáng. Hàm tĩnh trên các trường của `Enemy`
## (`slow, slow_steps, burn_coef, burn_steps, burn_tick, poison_coef, poison_steps, poison_tick, root_steps, root_cd_steps, stun_steps`).
## Kỹ năng (luồng C, skill_effects.gd) gọi `Status.apply_*`; World đếm lùi + gây sát thương theo thời gian mỗi bước (`Status.tick`).
## AI (luồng B) đọc `enemy.speed_mult()` / `enemy.tempo_mult()`; quái Choáng thì World không gọi `ai.tick`; Trói/Choáng thì `Enemy.move` không dời.
## Số liệu: `ngan_sach.json › trang_thai {tran_cham, tran_cham_trum, troi_trum_toi_da, troi_noi_nghi, chay_chu_ky, doc_chu_ky}` (mặc định = 02 §4.4).

const SLOW := "cham"
const BURN := "chay"
const POISON := "doc"
const ROOT := "troi"
const STUN := "choang"


## Chậm `pct` (0..1) trong `seconds`: không cộng dồn — lấy giá trị lớn nhất, làm mới thời gian; trần 50% (trùm 25%).
static func apply_slow(world: World, e: Enemy, pct: float, seconds: float) -> void:
	if not e.alive:
		return
	var cap := world.rules.b("trang_thai/tran_cham_trum", 0.25) if e.boss else world.rules.b("trang_thai/tran_cham", 0.5)
	var was := e.slow_steps > 0
	e.slow = clampf(maxf(e.slow if was else 0.0, pct), 0.0, cap)
	e.slow_steps = maxi(e.slow_steps, World.steps(seconds))
	if not was:
		_announce(world, e, SLOW, seconds)


## Cháy: `coef` × ATK mỗi nhịp (0,5 s) trong `seconds`; không cộng lớp — làm mới thời gian, lấy hệ số lớn nhất.
static func apply_burn(world: World, e: Enemy, coef: float, seconds: float) -> void:
	if not e.alive:
		return
	var was := e.burn_steps > 0
	e.burn_coef = maxf(e.burn_coef if was else 0.0, coef)
	e.burn_steps = maxi(e.burn_steps, World.steps(seconds))
	if not was:
		e.burn_tick = maxi(1, World.steps(world.rules.b("trang_thai/chay_chu_ky", 0.5)))
		_announce(world, e, BURN, seconds)


## Độc: `coef` × ATK mỗi nhịp (1 s) trong `seconds`; như Cháy, tồn tại cùng Cháy được.
static func apply_poison(world: World, e: Enemy, coef: float, seconds: float) -> void:
	if not e.alive:
		return
	var was := e.poison_steps > 0
	e.poison_coef = maxf(e.poison_coef if was else 0.0, coef)
	e.poison_steps = maxi(e.poison_steps, World.steps(seconds))
	if not was:
		e.poison_tick = maxi(1, World.steps(world.rules.b("trang_thai/doc_chu_ky", 1.0)))
		_announce(world, e, POISON, seconds)


## Trói (không di chuyển, vẫn bắn): trùm tối đa 0,3 s; mỗi mục tiêu nội nghỉ 3 s (tính từ lúc bị trói). Trả true nếu trói được.
static func apply_root(world: World, e: Enemy, seconds: float) -> bool:
	if not e.alive or e.root_cd_steps > 0:
		return false
	var s := seconds
	if e.boss:
		s = minf(s, world.rules.b("trang_thai/troi_trum_toi_da", 0.3))
	e.root_steps = maxi(e.root_steps, World.steps(s))
	e.root_cd_steps = World.steps(world.rules.b("trang_thai/troi_noi_nghi", 3.0))
	_announce(world, e, ROOT, s)
	return true


## Choáng (không làm gì). Trùm chỉ bị choáng bởi cơ chế trùm (sắt nung, trống): `by_mechanic = true` (luồng B).
static func apply_stun(world: World, e: Enemy, seconds: float, by_mechanic: bool = false) -> bool:
	if not e.alive or (e.boss and not by_mechanic):
		return false
	var was := e.stun_steps > 0
	e.stun_steps = maxi(e.stun_steps, World.steps(seconds))
	if not was:
		_announce(world, e, STUN, seconds)
	return true


static func _announce(world: World, e: Enemy, status: String, seconds: float) -> void:
	world.push_event(Events.STATUS_APPLIED, {"uid": e.uid, "status": status, "seconds": seconds})


## Một bước: đếm lùi, gây sát thương Cháy/Độc (`ATK × hệ_số × T × M × V`, không chí mạng — 02 §11). World gọi trước AI.
static func tick(world: World, e: Enemy) -> void:
	if e.slow_steps > 0:
		e.slow_steps -= 1
		if e.slow_steps == 0:
			e.slow = 0.0
	if e.root_steps > 0:
		e.root_steps -= 1
	if e.root_cd_steps > 0:
		e.root_cd_steps -= 1
	if e.stun_steps > 0:
		e.stun_steps -= 1
	if e.burn_steps > 0:
		e.burn_tick -= 1
		if e.burn_tick <= 0:
			e.burn_tick = maxi(1, World.steps(world.rules.b("trang_thai/chay_chu_ky", 0.5)))
			world.damage_enemy_other(e, e.burn_coef, false, BURN, e.pos)
		e.burn_steps -= 1
		if e.burn_steps <= 0:
			e.burn_coef = 0.0
			e.burn_tick = 0
	if not e.alive:
		return
	if e.poison_steps > 0:
		e.poison_tick -= 1
		if e.poison_tick <= 0:
			e.poison_tick = maxi(1, World.steps(world.rules.b("trang_thai/doc_chu_ky", 1.0)))
			world.damage_enemy_other(e, e.poison_coef, false, POISON, e.pos)
		e.poison_steps -= 1
		if e.poison_steps <= 0:
			e.poison_coef = 0.0
			e.poison_tick = 0


static func is_dot(source: String) -> bool:
	return source == BURN or source == POISON
