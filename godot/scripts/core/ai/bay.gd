class_name FlyAI
extends EnemyAI
## Kiểu AI `bay` (docs/03 §2, 07 §8): quái bay — qua nước `~` và gai `^`, không qua tường `#` (`enemy.flying`, hàng `bay: true`).
## M1: Sứa Lửa (`kieu_bay = "troi"`) — trôi chậm (`toc` của hàng, 20 px/s) về phía người chơi, dừng tiến khi còn cách `gan` px
## (lơ lửng), cộng **lượn sin** vuông góc hướng đi: biên độ `bien_do` px, `tan_so` Hz (pha đầu ngẫu nhiên theo `world.rng.ai`).
## Tìm đường quanh tường như quái đi bộ nhưng nước/gai không chặn. Đi kèm `ban_toa` (mảng `ai`): khi kiểu khác đặt
## `enemy.vars["dung"] = true` (đang sáng lên sắp nổ) thì đứng yên — đọc được, không trôi lệch khỏi vòng báo trước.
## Khung cho M3/M4 (Dơi Đêm `ve_phia` + bật lùi khi trúng, Ong `vong_quanh`): chưa làm.
##
## tham_so_ai: kieu_bay (troi) · bien_do px · tan_so Hz · gan px.

const STUCK_FLOW_STEPS := 30

const DEFAULTS := {
	"kieu_bay": "troi",
	"bien_do": 8.0,
	"tan_so": 0.5,
	"gan": 40.0,
}

var t_steps: int = 0             # bước đã trôi (pha lượn)
var phase0: float = 0.0          # pha đầu (rad)
var flow_steps: int = 0

var amplitude: float = 8.0
var omega: float = PI            # rad/s
var hover: float = 40.0


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	amplitude = float(p("bien_do"))
	omega = TAU * float(p("tan_so"))
	hover = float(p("gan"))
	phase0 = world.rng.ai.randf() * TAU
	t_steps = 0
	enemy.anim = "idle"


func tick(enemy: Enemy, world: World) -> void:
	if bool(enemy.vars.get("dung", false)):
		enemy.vel = Vector2.ZERO
		return
	t_steps += 1
	var target := world.player.pos
	var to_p := target - enemy.pos
	var dist := to_p.length()
	var sm := enemy.speed_mult()
	var base := Vector2.ZERO
	if dist > hover:
		base = AIKit.chase_dir(world.grid, enemy.pos, target, enemy.flying, flow_steps > 0, enemy.radius)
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


func hash_parts() -> Array:
	return [t_steps, phase0, flow_steps]
