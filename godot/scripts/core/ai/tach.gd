class_name SplitAI
extends EnemyAI
## Kiểu AI `tach` (docs/03 §2.1, 07 §8): bò về phía người chơi (tìm đường quanh đá/hồ), chết thì tách thành quái con.
## M1: Ốc Mượn Hồn — bò 24 px/s, chạm 10; chết vỡ vỏ thành 2 **Ốc Con** (`con`, `so_con`): quái phụ (`minion = true`: không Tinh Anh,
## không rơi vỏ sò, tan khi trùm chết), hiện quanh xác cách `cach_con` px (đặt bằng va tường — không kẹt trong đá), có vòng sáng hiện
## như mọi quái (0,6 s không gây sát thương, 02 §5.5). Quái con lấy chỉ số theo phòng hiện tại (Spawner.make_enemy).
## Vươn càng (`anim = "attack"`, khung 2) khi sát người chơi — chỉ cho view.
##
## **Chạm xong thì bật ra** (lượt thử 3, 19/10: `oc_muon_hon:cham` 39 lần, kết liễu 4 lượt ở bot `de`): chạm trúng → tắt chạm
## `hoi_cham` s, lùi `lui_cham` s ở `toc_lui` px/s (AIKit.ContactRecoil), rồi bò tiếp.
##
## tham_so_ai: con (id quái con) · so_con · cach_con px · tam_vuon px (khoảng tới người chơi để vươn càng) ·
##   tran_thuc_the (02 §5.7: tổng quái sống ≤ 16 kể cả quái phụ — đủ thì không tách thêm) · hoi_cham s · lui_cham s · toc_lui px/s.

const STUCK_FLOW_STEPS := 30

const DEFAULTS := {
	"con": "oc_con",
	"so_con": 2,
	"cach_con": 6.0,
	"tam_vuon": 14.0,
	"tran_thuc_the": 16,
	"hoi_cham": 0.8,
	"lui_cham": 0.35,
	"toc_lui": 50.0,
}

var flow_steps: int = 0
var recoil := AIKit.ContactRecoil.new()


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, _world: World) -> void:
	recoil.configure({"hoi_cham": p("hoi_cham"), "lui_cham": p("lui_cham"), "toc_lui": p("toc_lui")})
	enemy.anim = "idle"


func on_contact_hit(enemy: Enemy, world: World) -> void:
	recoil.on_hit(enemy, world)


func tick(enemy: Enemy, world: World) -> void:
	if recoil.tick(enemy, world):
		return
	var target := world.player.pos
	var before := enemy.pos
	var spd := enemy.speed * enemy.speed_mult()
	var moved := AIKit.chase_step(enemy, world, target, enemy.speed, flow_steps > 0)
	if flow_steps > 0:
		flow_steps -= 1
	elif spd > 0.0 and before.distance_to(enemy.pos) < spd * World.DT * 0.25 and before.distance_to(target) > enemy.radius + 6.0:
		flow_steps = STUCK_FLOW_STEPS
	var to_p := target - enemy.pos
	if to_p.length_squared() > 0.0001:
		enemy.facing = to_p.normalized()
	if to_p.length() <= float(p("tam_vuon")) + enemy.radius:
		enemy.anim = "attack"
	else:
		enemy.anim = "walk" if moved != Vector2.ZERO else "idle"


## Vỡ vỏ: `so_con` quái con xếp đều quanh xác (góc đầu theo hướng tới người chơi để tất định mà vẫn tự nhiên).
func on_death(enemy: Enemy, world: World) -> void:
	var kind := str(p("con"))
	if not world.rules.enemies.has(kind):
		return
	var n := int(p("so_con"))
	var gap := float(p("cach_con"))
	var base := (world.player.pos - enemy.pos).orthogonal()
	if base.length_squared() < 0.0001:
		base = Vector2.RIGHT
	base = base.normalized()
	var r := float((world.rules.enemies[kind] as Dictionary).get("hb", 4))
	var flying := bool((world.rules.enemies[kind] as Dictionary).get("bay", false))
	var cap := int(p("tran_thuc_the"))
	for i in n:
		if world.alive_enemy_count(true) >= cap:
			break  # 02 §5.7: tổng thực thể ≤ 16 (con đang chết đã alive = false nên không tính)
		var dirv := base.rotated(TAU * float(i) / float(maxi(1, n)))
		var at := world.grid.move_circle(enemy.pos, dirv * gap, r, flying)
		var child := Spawner.make_enemy(world, kind, at, false, true)
		world.add_enemy(child)


func hash_parts() -> Array:
	return [flow_steps, recoil.hash_parts()]
