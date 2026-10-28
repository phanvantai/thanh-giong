class_name FlyAI
extends EnemyAI
## Kiểu AI `bay` (docs/03 §2, 07 §8): quái bay — qua nước `~` và gai `^`, không qua tường `#` (`enemy.flying`, hàng `bay: true`).
## M1: Sứa Lửa (`kieu_bay = "troi"`) — trôi chậm (`toc` của hàng, 20 px/s) về phía người chơi, dừng tiến khi còn cách `gan` px
## (lơ lửng), cộng **lượn sin** vuông góc hướng đi: biên độ `bien_do` px, `tan_so` Hz (pha đầu ngẫu nhiên theo `world.rng.ai`).
## Tìm đường quanh tường như quái đi bộ nhưng nước/gai không chặn. Đi kèm `ban_toa` (mảng `ai`): khi kiểu khác đặt
## `enemy.vars["dung"] = true` (đang sáng lên sắp nổ) thì đứng yên — đọc được, không trôi lệch khỏi vòng báo trước.
## M3: Dơi Đêm (`kieu_bay = "ve_phia"`, 03 §2.2) — cùng đường bay (lượn sin biên độ `bien_do` 12 px quanh hướng tới người chơi) nhưng
## `gan` = 0: bay thẳng vào người chơi (chạm 12). **Trúng đòn thì bật lùi** `bat_lui` (16) px ra xa người chơi (đòn bất kỳ trừ Cháy/Độc;
## bay nên chỉ tường `#` / vật cao chặn). Chạm trúng thì hồi chạm + lùi (`hoi_cham`, `lui_cham`, `toc_lui` — AIKit.ContactRecoil, như Ốc).
## Hai cơ chế này chỉ bật khi hàng có khóa (`bat_lui` > 0 / có `hoi_cham`) — Sứa Lửa M1 không đổi gì (bản phát lại chương 1 khớp).
## Khung M4 (Ong `vong_quanh`): chưa làm.
##
## tham_so_ai: kieu_bay (troi | ve_phia) · bien_do px · tan_so Hz · gan px · bat_lui px · hoi_cham s · lui_cham s · toc_lui px/s.

const STUCK_FLOW_STEPS := 30

const DEFAULTS := {
	"kieu_bay": "troi",
	"bien_do": 8.0,
	"tan_so": 0.5,
	"gan": 40.0,
	"bat_lui": 0.0,
	"hoi_cham": 0.8,     # chỉ đọc khi hàng có khóa này (Dơi Đêm)
	"lui_cham": 0.3,
	"toc_lui": 60.0,
}

var t_steps: int = 0             # bước đã trôi (pha lượn)
var phase0: float = 0.0          # pha đầu (rad)
var flow_steps: int = 0

var amplitude: float = 8.0
var omega: float = PI            # rad/s
var hover: float = 40.0
var knock: float = 0.0           # bật lùi khi trúng đòn (Dơi Đêm); 0 = tắt
var use_recoil: bool = false     # hồi chạm + lùi (có khóa `hoi_cham`)
var recoil := AIKit.ContactRecoil.new()
var touch_steps: int = 0         # số bước liền thân chồng lên người chơi (Dơi Đêm: ≥ 2 → bật ra dù chạm không gây được sát thương)


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	amplitude = float(p("bien_do"))
	omega = TAU * float(p("tan_so"))
	hover = float(p("gan"))
	phase0 = world.rng.ai.randf() * TAU
	t_steps = 0
	knock = float(params.get("bat_lui", 0.0))
	use_recoil = params.has("hoi_cham")
	if use_recoil:
		recoil.configure(params)
	enemy.anim = "idle"


func tick(enemy: Enemy, world: World) -> void:
	if bool(enemy.vars.get("dung", false)):
		enemy.vel = Vector2.ZERO
		return
	if use_recoil:
		if recoil.tick(enemy, world):
			touch_steps = 0
			return
		# Chồng thân lên người chơi mà chạm không ăn (người chơi đang bất tử sau trúng / Né / bất tử gỡ lỗi): bước kế cũng bật ra như vừa
		# cắn — không dính chặt vào người chơi (bot / người chơi bị bám thì không đứng bắn được). Bước đầu chồng lên vẫn để lõi tính chạm.
		var hb := float(world.player.stats.get("hb_bullet", 4.0))
		if enemy.contact_enabled and enemy.pos.distance_to(world.player.pos) <= enemy.radius + hb:
			touch_steps += 1
			if touch_steps >= 2:
				touch_steps = 0
				recoil.on_hit(enemy, world)
				return
		else:
			touch_steps = 0
	t_steps += 1
	var target := world.player.pos
	var to_p := target - enemy.pos
	var dist := to_p.length()
	var sm := enemy.speed_mult()
	var base := Vector2.ZERO
	if dist > hover:
		base = AIKit.nav_dir(world, enemy.pos, target, enemy.flying, enemy.radius, flow_steps > 0)
	# Lượn sin vuông góc: vận tốc ngang = A·ω·cos(ωt + φ) → độ lệch ngang dao động ±A.
	var heading := base if base != Vector2.ZERO else (to_p / dist if dist > 0.001 else Vector2.DOWN)
	var side := Vector2(-heading.y, heading.x)
	var lat := amplitude * omega * cos(omega * float(t_steps) * World.DT + phase0)
	var motion := (base * enemy.speed + side * lat) * sm * World.DT
	var old := enemy.pos
	if motion.length_squared() > 0.0:
		enemy.pos = AIKit.move_circle_fast(world.grid, old, motion, enemy.radius, enemy.flying)
	enemy.vel = (enemy.pos - old) / World.DT
	if flow_steps > 0:
		flow_steps -= 1
	elif base != Vector2.ZERO and sm > 0.0 and (enemy.pos - old).dot(base) < enemy.speed * sm * World.DT * 0.25:
		flow_steps = STUCK_FLOW_STEPS
	enemy.anim = "walk"
	if absf(to_p.x) > 0.5:
		enemy.facing = Vector2(signf(to_p.x), 0.0)


func on_contact_hit(enemy: Enemy, world: World) -> void:
	if use_recoil:
		recoil.on_hit(enemy, world)


## Dơi Đêm: trúng đòn (không phải Cháy/Độc) → bật lùi `bat_lui` px ra xa người chơi.
func on_damaged(enemy: Enemy, world: World, hit: Damage.Hit) -> void:
	if knock <= 0.0 or not enemy.alive or Status.is_dot(hit.source):
		return
	var away := enemy.pos - world.player.pos
	if away.length_squared() < 0.0001:
		away = -enemy.facing
	enemy.pos = world.grid.move_circle(enemy.pos, away.normalized() * knock, enemy.radius, enemy.flying)


func hash_parts() -> Array:
	if use_recoil or knock > 0.0:
		return [t_steps, phase0, flow_steps, recoil.hash_parts(), touch_steps]
	return [t_steps, phase0, flow_steps]
