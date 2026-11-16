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
## M4: **Ong Vò Vẽ** (`kieu_bay = "vong_quanh"`, 03 §2.3; bầy 5): bay vòng quanh người chơi bán kính `ban_kinh_vong` (60) px ở `toc` của hàng
## (80 px/s) trong `vong` (2 s), các con trong bầy cách đều nhau trên vòng; rồi **từng con** (thứ tự theo uid trong bầy, cách `cach_lao`
## 0,3 s) **nháy** `rung` (0,45 s — `anim = "windup"`, vạch Telegraph dài `toc_lao × thoi_gian_lao`) và **lao** `toc_lao` (120) px/s theo hướng
## đã khóa `thoi_gian_lao` (0,8 s), chạm `cham` (10). Lao xong (hoặc đâm tường / vật) thì về vòng. Chạm trúng → hồi chạm + lùi (ContactRecoil).
## **Gỡ kẹt** (chơi thử B 29/10 lỗi 3): đang bay vòng mà mất đường nhìn tới người chơi liền `go_ket` (1 s) — điểm trên vòng nằm sau rễ cái /
## tường chéo, Ong ép vào tường rồi nháy + húc tại chỗ, phòng đứng ~45 s — thì bỏ vòng, theo trường dòng NavField (đường bay) về phía người
## chơi tới khi thấy lại người chơi (tối đa `go_ket` × GO_KET_MAX lần), rồi bay vòng tiếp; trong lúc gỡ kẹt không nháy / lao vào tường.
## Chỉ bật khi hàng có `kieu_bay = "vong_quanh"`.
##
## tham_so_ai: kieu_bay (troi | ve_phia | vong_quanh) · bien_do px · tan_so Hz · gan px · bat_lui px · hoi_cham s · lui_cham s · toc_lui px/s
##   · (vong_quanh) ban_kinh_vong px · vong s · cach_lao s · rung s · toc_lao px/s · thoi_gian_lao s · rong_vach px · go_ket s.

const STUCK_FLOW_STEPS := 30
const GO_KET_MAX := 8            # gỡ kẹt theo trường dòng tới khi thấy người chơi, tối đa go_ket × 8 (đường vòng dài nhất của một phòng
                                 # 16 × 26 ô ở 80 px/s) rồi thử bay vòng lại

const DEFAULTS := {
	"kieu_bay": "troi",
	"bien_do": 8.0,
	"tan_so": 0.5,
	"gan": 40.0,
	"bat_lui": 0.0,
	"hoi_cham": 0.8,     # chỉ đọc khi hàng có khóa này (Dơi Đêm)
	"lui_cham": 0.3,
	"toc_lui": 60.0,
	# vong_quanh (Ong Vò Vẽ, M4)
	"ban_kinh_vong": 60.0,
	"vong": 2.0,
	"cach_lao": 0.3,
	"rung": 0.45,
	"toc_lao": 120.0,
	"thoi_gian_lao": 0.8,
	"rong_vach": 6.0,
	"go_ket": 1.0,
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
# vong_quanh (Ong Vò Vẽ, M4)
enum Orbit { VONG, NHAY, LAO }
var orbit: bool = false
var orbit_mode: int = Orbit.VONG
var orbit_timer: int = 0
var orbit_angle: float = 0.0     # góc của con này trên vòng (rad)
var orbit_rank: int = -1         # thứ tự trong bầy (-1 = chưa tính)
var orbit_size: int = 1
var dash_dir: Vector2 = Vector2.DOWN
var orbit_radius: float = 60.0
var orbit_steps: int = 120
var stagger_steps: int = 18
var flash_steps: int = 27
var dash_steps: int = 48
var dash_speed: float = 120.0
var line_width: float = 6.0
var unstick_steps: int = 60      # go_ket: số bước mất đường nhìn liền trước khi gỡ kẹt
var blind_steps: int = 0         # số bước liền (bay vòng) không thấy người chơi


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	if str(p("kieu_bay")) == "vong_quanh":
		_setup_orbit(enemy, world)
		return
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
	if orbit:
		_tick_orbit(enemy, world)
		return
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
	if orbit and orbit_mode == Orbit.LAO:
		_back_to_orbit(enemy)


## Dơi Đêm: trúng đòn (không phải Cháy/Độc) → bật lùi `bat_lui` px ra xa người chơi.
func on_damaged(enemy: Enemy, world: World, hit: Damage.Hit) -> void:
	if knock <= 0.0 or not enemy.alive or Status.is_dot(hit.source):
		return
	var away := enemy.pos - world.player.pos
	if away.length_squared() < 0.0001:
		away = -enemy.facing
	enemy.pos = world.grid.move_circle(enemy.pos, away.normalized() * knock, enemy.radius, enemy.flying)


func hash_parts() -> Array:
	if orbit:
		return [t_steps, flow_steps, recoil.hash_parts(), orbit_mode, orbit_timer, orbit_angle, orbit_rank, orbit_size, dash_dir, tempo_acc_orbit,
			blind_steps]
	if use_recoil or knock > 0.0:
		return [t_steps, phase0, flow_steps, recoil.hash_parts(), touch_steps]
	return [t_steps, phase0, flow_steps]


# ---------------------------------------------------------------- vong_quanh (Ong Vò Vẽ, M4)

func _setup_orbit(enemy: Enemy, _world: World) -> void:
	orbit = true
	orbit_radius = float(params.get("ban_kinh_vong", 60.0))
	orbit_steps = maxi(1, World.steps(float(params.get("vong", 2.0))))
	stagger_steps = World.steps(float(params.get("cach_lao", 0.3)))
	flash_steps = maxi(1, World.steps(float(params.get("rung", 0.45))))
	dash_steps = maxi(1, World.steps(float(params.get("thoi_gian_lao", 0.8))))
	dash_speed = float(params.get("toc_lao", 120.0))
	line_width = float(params.get("rong_vach", 6.0))
	unstick_steps = maxi(1, World.steps(float(p("go_ket"))))
	use_recoil = params.has("hoi_cham")
	if use_recoil:
		recoil.configure(params)
	orbit_mode = Orbit.VONG
	orbit_rank = -1
	orbit_timer = orbit_steps
	enemy.anim = "idle"


## Thứ tự con này trong bầy (uid tăng dần — tất định) và số con còn sống; lần đầu tick (lúc setup bầy chưa gán `group`).
func _rank(enemy: Enemy, world: World) -> void:
	var rank := 0
	var n := 0
	for o in world.enemies:
		if not o.alive or o.kind != enemy.kind or (enemy.group != 0 and o.group != enemy.group) or (enemy.group == 0 and o != enemy):
			continue
		n += 1
		if o.uid < enemy.uid:
			rank += 1
	orbit_rank = rank
	orbit_size = maxi(1, n)
	var to_e := enemy.pos - world.player.pos
	var base := to_e.angle() if to_e.length_squared() > 0.0001 else 0.0
	orbit_angle = base if rank == 0 else _leader_angle(enemy, world) + TAU * float(rank) / float(orbit_size)
	orbit_timer = orbit_steps + stagger_steps * rank


func _leader_angle(enemy: Enemy, world: World) -> float:
	var best: Enemy = null
	for o in world.enemies:
		if o.alive and o.group == enemy.group and o.kind == enemy.kind and (best == null or o.uid < best.uid):
			best = o
	var to_e := (best.pos if best != null else enemy.pos) - world.player.pos
	return to_e.angle() if to_e.length_squared() > 0.0001 else 0.0


func _tick_orbit(enemy: Enemy, world: World) -> void:
	if orbit_rank < 0:
		_rank(enemy, world)
	if use_recoil and recoil.tick(enemy, world):
		return
	var pp := world.player.pos
	match orbit_mode:
		Orbit.VONG:
			var sm := enemy.speed_mult()
			orbit_angle = fposmod(orbit_angle + enemy.speed * sm / maxf(1.0, orbit_radius) * World.DT, TAU)
			var motion := Vector2.ZERO
			if flow_steps > 0:
				# Gỡ kẹt: theo trường dòng về phía người chơi (như kiểu bay khác), thấy người chơi thì về vòng.
				motion = AIKit.nav_dir(world, enemy.pos, pp, enemy.flying, enemy.radius, true) * enemy.speed * sm * World.DT
				flow_steps -= 1
			else:
				var target := pp + Vector2.RIGHT.rotated(orbit_angle) * orbit_radius
				var to_t := target - enemy.pos
				var stepd := enemy.speed * sm * World.DT * 1.5
				motion = to_t if to_t.length() <= stepd else to_t.normalized() * stepd
			var old := enemy.pos
			if motion.length_squared() > 0.0:
				enemy.pos = AIKit.move_circle_fast(world.grid, old, motion, enemy.radius, enemy.flying)
			enemy.vel = (enemy.pos - old) / World.DT
			enemy.anim = "walk"
			var to_p := pp - enemy.pos
			if absf(to_p.x) > 0.5:
				enemy.facing = Vector2(signf(to_p.x), 0.0)
			if world.grid.line_of_sight(enemy.pos, pp):
				blind_steps = 0
				flow_steps = 0
			elif flow_steps == 0:
				blind_steps += 1
				if blind_steps >= unstick_steps:
					blind_steps = 0
					flow_steps = unstick_steps * GO_KET_MAX
			var tk0 := AIKit.tempo_n(enemy, tempo_acc_orbit)
			tempo_acc_orbit = AIKit.tempo_frac(enemy, tempo_acc_orbit)
			orbit_timer -= tk0
			if orbit_timer <= 0 and flow_steps == 0:
				_begin_flash(enemy, world)
		Orbit.NHAY:
			enemy.vel = Vector2.ZERO
			enemy.anim = "windup"
			orbit_timer -= 1
			if orbit_timer <= 0:
				orbit_mode = Orbit.LAO
				orbit_timer = dash_steps
				enemy.anim = "attack"
				world.push_event(Events.ENEMY_DASH, {"uid": enemy.uid, "kind": enemy.kind})
		Orbit.LAO:
			var moved := AIKit.walk(enemy, world, [dash_dir], dash_speed, 0.5)
			enemy.facing = Vector2(signf(dash_dir.x), 0.0) if absf(dash_dir.x) > 0.05 else enemy.facing
			enemy.anim = "attack"
			orbit_timer -= 1
			if orbit_timer <= 0 or moved == Vector2.ZERO:
				_back_to_orbit(enemy)


var tempo_acc_orbit: float = 0.0


func _begin_flash(enemy: Enemy, world: World) -> void:
	var to_p := world.player.pos - enemy.pos
	dash_dir = to_p.normalized() if to_p.length_squared() > 0.0001 else Vector2.DOWN
	orbit_mode = Orbit.NHAY
	orbit_timer = flash_steps
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	var length := AIKit.walk_ray_length(world.grid, enemy.pos, dash_dir, dash_speed * float(dash_steps) * World.DT, enemy.radius, enemy.flying)
	world.add_telegraph(Telegraph.line(enemy.pos, dash_dir, length, line_width, (float(flash_steps) + 0.5) * World.DT, enemy.uid,
		enemy.contact_damage))


## Lao xong: về vòng, chờ lượt kế (cả bầy lao lần lượt, mỗi con chờ `vong` + `cach_lao × thứ tự`).
func _back_to_orbit(enemy: Enemy) -> void:
	orbit_mode = Orbit.VONG
	orbit_timer = orbit_steps + stagger_steps * maxi(0, orbit_rank)
	enemy.anim = "walk"
