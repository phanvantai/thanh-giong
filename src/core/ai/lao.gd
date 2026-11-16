class_name RushAI
extends EnemyAI
## Kiểu AI `lao` (docs/03 §2, 07 §8): lao vào người chơi.
## M1: Ốc Con (quái phụ của Ốc Mượn Hồn) — `rung = 0`: đuổi thẳng liên tục ở `toc` của hàng (50 px/s), tìm đường quanh đá/hồ
## (AIKit.chase_step kiểu lao: thấy thẳng thì lao thẳng cả qua gai / lưới — THIET_KE_MAN §3.4 dụ vào gai; bị đá/hồ/cọc che thì theo
## trường dòng `world.nav`), chạm 6. Không báo trước (sát thương chạm thân không cần báo, 02 §5.1).
## M4: Mộc Nhân (`lao` + `ban_toa`, rung 0: đi chậm 22 px/s về người chơi, đứng yên khi `ban_toa` đặt `vars["dung"]` lúc dậm đất), Mầm Gỗ
## (quái phụ Mộc Tinh, rung 0, 30 px/s). Khung cho M3/M4 (Cáo Lửa): `rung > 0` → chu kỳ NGHI (đi chậm `toc_nghi` trong `nghi` giây) → RUNG (đứng rung `rung` giây,
## hướng khóa lúc bắt đầu rung, vạch báo trước dài `toc_lao × thoi_gian_lao`) → LAO (`toc_lao` theo hướng đã khóa `thoi_gian_lao` giây, dừng
## khi va tường) → NGHI. Số liệu Cáo Lửa/Ong là việc của M3/M4 (chưa có hàng dữ liệu).
##
## **Chạm xong thì bật ra** (lượt thử 3, 19/10: `oc_con:cham` 46 lần ở bot `de`): chạm trúng → tắt chạm `hoi_cham` s, lùi `lui_cham` s ở
## `toc_lui` px/s (AIKit.ContactRecoil); đang LAO thì dừng lao, về NGHI.
##
## tham_so_ai: rung s · thoi_gian_lao s · toc_lao px/s · nghi s · toc_nghi px/s · rong_vach px · hoi_dau [min, max] s ·
##   hoi_cham s · lui_cham s · toc_lui px/s.
## Chậm: tốc chạy × `speed_mult()`, đếm hồi NGHI theo `tempo_mult()` (AIKit.tempo_ticks); thời gian RUNG theo bước thật (khớp vạch).

enum Mode { CHASE, REST, WINDUP, DASH }

const STUCK_FLOW_STEPS := 30     # đi thẳng mà không tiến → theo trường BFS ngần ấy bước

const DEFAULTS := {
	"rung": 0.0,
	"thoi_gian_lao": 1.0,
	"toc_lao": 140.0,
	"nghi": 1.2,
	"toc_nghi": 40.0,
	"rong_vach": 8.0,
	"hoi_dau": [0.3, 0.9],
	"hoi_cham": 0.8,
	"lui_cham": 0.4,
	"toc_lui": 90.0,
}

var mode: int = Mode.CHASE
var timer: int = 0
var tempo_acc: float = 0.0
var dash_dir: Vector2 = Vector2.DOWN
var flow_steps: int = 0          # > 0: bỏ lối tắt đi thẳng (vừa kẹt)

var windup_steps: int = 0
var dash_steps: int = 0
var dash_speed: float = 140.0
var rest_steps: int = 72
var rest_speed: float = 40.0
var line_width: float = 8.0
var recoil := AIKit.ContactRecoil.new()


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	windup_steps = World.steps(float(p("rung")))
	dash_steps = maxi(1, World.steps(float(p("thoi_gian_lao"))))
	dash_speed = float(p("toc_lao"))
	rest_steps = World.steps(float(p("nghi")))
	rest_speed = float(p("toc_nghi"))
	line_width = float(p("rong_vach"))
	recoil.configure({"hoi_cham": p("hoi_cham"), "lui_cham": p("lui_cham"), "toc_lui": p("toc_lui")})
	if windup_steps > 0:
		mode = Mode.REST
		timer = AIKit.random_steps(world.rng.ai, p("hoi_dau"), 0.6)
	else:
		mode = Mode.CHASE
		timer = 0
	enemy.anim = "idle"


func tick(enemy: Enemy, world: World) -> void:
	if recoil.tick(enemy, world):
		return
	if bool(enemy.vars.get("dung", false)):
		# Mộc Nhân (M4): kiểu `ban_toa` đi kèm đang phồng dậm đất → đứng yên (chỉ quái có `ban_toa` trong mảng `ai` mới đặt khóa này).
		enemy.vel = Vector2.ZERO
		return
	match mode:
		Mode.CHASE:
			_chase(enemy, world, enemy.speed)
		Mode.REST:
			var tk0 := AIKit.tempo_n(enemy, tempo_acc)
			tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
			timer -= tk0
			_chase(enemy, world, rest_speed)
			if timer <= 0:
				_begin_windup(enemy, world)
		Mode.WINDUP:
			enemy.vel = Vector2.ZERO
			enemy.anim = "windup"
			timer -= 1
			if timer <= 0:
				mode = Mode.DASH
				timer = dash_steps
				enemy.anim = "attack"
				world.push_event(Events.ENEMY_DASH, {"uid": enemy.uid, "kind": enemy.kind})
		Mode.DASH:
			var moved := AIKit.walk(enemy, world, [dash_dir], dash_speed, 0.5)
			enemy.facing = dash_dir
			timer -= 1
			if timer <= 0 or moved == Vector2.ZERO:
				mode = Mode.REST
				timer = rest_steps
				enemy.anim = "walk"


func on_contact_hit(enemy: Enemy, world: World) -> void:
	recoil.on_hit(enemy, world)
	if mode == Mode.DASH:
		mode = Mode.REST
		timer = rest_steps


func _chase(enemy: Enemy, world: World, spd: float) -> void:
	var before := enemy.pos
	var moved := AIKit.chase_step(enemy, world, world.player.pos, spd, flow_steps > 0, true)
	if flow_steps > 0:
		flow_steps -= 1
	elif spd * enemy.speed_mult() > 0.0 and before.distance_to(enemy.pos) < spd * enemy.speed_mult() * World.DT * 0.25 \
			and before.distance_to(world.player.pos) > enemy.radius + 6.0:
		flow_steps = STUCK_FLOW_STEPS
	enemy.anim = "walk" if moved != Vector2.ZERO else "idle"
	var to_p := world.player.pos - enemy.pos
	if to_p.length_squared() > 0.0001:
		enemy.facing = to_p.normalized()


func _begin_windup(enemy: Enemy, world: World) -> void:
	var to_p := world.player.pos - enemy.pos
	dash_dir = to_p.normalized() if to_p.length_squared() > 0.0001 else enemy.facing
	enemy.facing = dash_dir
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	mode = Mode.WINDUP
	timer = maxi(1, windup_steps)
	var length := AIKit.walk_ray_length(world.grid, enemy.pos, dash_dir, dash_speed * float(dash_steps) * World.DT, enemy.radius, enemy.flying)
	world.add_telegraph(Telegraph.line(enemy.pos, dash_dir, length, line_width, (float(timer) + 0.5) * World.DT, enemy.uid, enemy.contact_damage))


func hash_parts() -> Array:
	return [mode, timer, tempo_acc, dash_dir, flow_steps, recoil.hash_parts()]
