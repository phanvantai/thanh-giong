class_name ChargeAI
extends EnemyAI
## Kiểu AI `huc` (docs/03 §2.1, 07 §8): tiến lại, báo trước bằng vạch đỏ, húc thẳng, đâm tường thì choáng.
## M1: Cá Kiếm — chạm 15, tốc 40.
##
## Máy trạng thái:
##   TIEN — đuổi người chơi (`AIKit.chase_step` kiểu lao: thấy thẳng thì đi thẳng **cả qua gai / lưới**, bị đá/hồ/cọc che thì theo
##          trường dòng `world.nav`; `toc` của hàng), đếm hồi (`nghi`; lần đầu `hoi_dau`). Hết hồi + người chơi trong `tam_huc` px +
##          có đường bắn thẳng (đá không che) → NGAM.
##   NGAM — đứng yên `bao_truoc` giây (0,6 s ≥ 0,45 s của 02 §5.1), **hướng khóa lúc bắt đầu**, vạch đỏ (`Telegraph.line`, không soft)
##          dài đúng quãng sẽ húc: tới chỗ thân va tường/hồ hoặc `dai_huc` px, rộng `rong_vach` → HUC.
##   HUC  — phát `Events.ENEMY_DASH` (âm `sfx_huc`), lao `toc_huc` px/s theo hướng đã khóa tới khi đủ `dai_huc` px. Bị chặn trước đó
##          (tường `#`, nước sâu `~`, **cọc đáy `|`**, vò `o`/`x`, sò `z`, cửa đóng — mọi ô `circle_blocked` với quái đi bộ, THIET_KE_MAN
##          §3.4) → **choáng** `choang` giây (`Status.apply_stun`: phát `status_applied`, World bỏ AI, `anim = "stun"`). → TIEN, hồi `nghi`.
##          Húc thẳng không né gai / lưới: qua lưới thì chậm như mọi quái đi bộ (`speed_mult`), qua gai thì dính gai (Props).
##          Bị Choáng do kỹ năng giữa lúc húc (World bỏ lượt AI) → hết choáng thì **dừng húc** (→ TIEN, hồi `nghi`), không húc tiếp
##          phần còn lại khi vạch đã hết hạn; giữa lúc NGAM → ngắm lại từ đầu (vạch mới).
## Sát thương chạm = `cham` của hàng (15 ≤ 15: được chạm cả khi không húc, 02 §5.1). Đâm vào người chơi: lõi tính chạm thân như mọi quái.
## **Giữ khoảng** (lượt thử 1, 19/10: `ca_kiem:cham` — cá bơi sát vào người đang đứng bắn, không báo): lúc TIEN, mép cá cách mép người
## chơi còn ≤ `giu_khoang` (24 px) và thấy thẳng thì **thôi tiến** (đứng chờ hồi húc, mặt vẫn hướng người chơi). Cá Kiếm chỉ tới sát người
## bằng cú húc có vạch đỏ; chạm thân ngoài húc chỉ còn khi người chơi tự đi vào cá (hoặc cá choáng nằm đó).
## Id đòn của chạm thân (`player_hit.attack`, "Bị hạ bởi: Cá Kiếm (húc)" 05 §4.8): `enemy.contact_attack` = "huc" suốt lúc HUC,
## "cham" ngoài lúc đó (lõi đọc trong `World._contact_damage`, API §2).
## Chậm: tốc tiến/húc × speed_mult(); hồi theo tempo_mult(). Thời gian ngắm theo bước thật (khớp vạch).
##
## **Chỉ chạm khi đang húc** (1.1, Rắn Suối chương 4 — docs/10 §6: chạm 16 > 15 nên chỉ được gây chạm trong cú húc đã có vạch 0,6 s):
## `chi_cham_khi_huc` = true → `enemy.contact_enabled` chỉ bật lúc HUC (TIEN / NGAM / choáng: thân không chạm). Mặc định false = như cũ
## (Cá Kiếm chương 1 không đổi gì, không rút thêm RNG — băm bản ghi c1–c3 giữ nguyên).
##
## tham_so_ai: bao_truoc s · toc_huc px/s · dai_huc px · choang s · nghi s · tam_huc px · hoi_dau [min, max] s · rong_vach px ·
##   giu_khoang px · chi_cham_khi_huc bool.

enum Mode { TIEN, NGAM, HUC }

const STUCK_FLOW_STEPS := 30
const LOS_RECHECK_STEPS := 6

const DEFAULTS := {
	"bao_truoc": 0.6,
	"toc_huc": 200.0,
	"dai_huc": 120.0,
	"choang": 0.8,
	"nghi": 1.5,
	"tam_huc": 120.0,
	"hoi_dau": [0.5, 1.5],
	"rong_vach": 12.0,
	"giu_khoang": 24.0,
	"chi_cham_khi_huc": false,
}

var mode: int = Mode.TIEN
var timer: int = 0
var tempo_acc: float = 0.0
var dash_dir: Vector2 = Vector2.RIGHT
var dash_left: float = 0.0       # px còn phải húc
var flow_steps: int = 0
var los: bool = false
var los_steps: int = 0
var last_step: int = -1          # bước World lần tick trước (bị Choáng giữa lúc ngắm → ngắm lại, vạch mới)

var windup_steps: int = 36
var dash_speed: float = 200.0
var dash_len: float = 120.0
var stun_secs: float = 0.8
var rest_steps: int = 90
var trigger_range: float = 120.0
var line_width: float = 12.0
var keep_gap: float = 24.0
var contact_only_dash: bool = false   # `chi_cham_khi_huc` (Rắn Suối, 1.1) — dữ liệu, không vào băm


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	windup_steps = maxi(1, World.steps(float(p("bao_truoc"))))
	dash_speed = float(p("toc_huc"))
	dash_len = float(p("dai_huc"))
	stun_secs = float(p("choang"))
	rest_steps = World.steps(float(p("nghi")))
	trigger_range = float(p("tam_huc"))
	line_width = float(p("rong_vach"))
	keep_gap = float(p("giu_khoang"))
	contact_only_dash = bool(p("chi_cham_khi_huc"))
	mode = Mode.TIEN
	timer = AIKit.random_steps(world.rng.ai, p("hoi_dau"), 1.0)
	enemy.contact_attack = "cham"
	enemy.anim = "idle"
	if contact_only_dash:
		enemy.contact_enabled = false


func tick(enemy: Enemy, world: World) -> void:
	_tick_mode(enemy, world)
	if contact_only_dash:
		enemy.contact_enabled = mode == Mode.HUC


func _tick_mode(enemy: Enemy, world: World) -> void:
	var resumed := last_step >= 0 and world.step_index - last_step > 1
	last_step = world.step_index
	match mode:
		Mode.TIEN:
			_tick_approach(enemy, world)
		Mode.NGAM:
			if resumed:
				# Vừa hết Choáng (kỹ năng) giữa lúc ngắm: vạch cũ đã/sắp hết — ngắm lại từ đầu để húc luôn có vạch đủ 0,6 s.
				_begin_windup(enemy, world)
				return
			enemy.vel = Vector2.ZERO
			enemy.anim = "windup"
			enemy.facing = dash_dir
			timer -= 1
			if timer <= 0:
				mode = Mode.HUC
				dash_left = dash_len
				enemy.contact_attack = "huc"
				enemy.anim = "attack"
				world.push_event(Events.ENEMY_DASH, {"uid": enemy.uid, "kind": enemy.kind})
				_tick_dash(enemy, world)
		Mode.HUC:
			if resumed:
				# Vừa hết Choáng (kỹ năng) giữa lúc húc: vạch báo trước đã hết hạn — không húc tiếp phần còn lại khi không có vạch,
				# dừng húc (về TIEN, nghỉ `nghi`, `contact_attack` = "cham"); lần húc sau ngắm lại với vạch mới đủ 0,6 s.
				_end_dash(enemy, world, false)
				return
			_tick_dash(enemy, world)


func _tick_approach(enemy: Enemy, world: World) -> void:
	var tk0 := AIKit.tempo_n(enemy, tempo_acc)
	tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
	if timer > 0:
		timer -= tk0
	var target := world.player.pos
	var dist := enemy.pos.distance_to(target)
	los_steps -= 1
	if los_steps <= 0 or timer <= 0:
		los = world.grid.line_of_sight(enemy.pos, target)
		los_steps = LOS_RECHECK_STEPS
	if timer <= 0 and dist <= trigger_range and los:
		_begin_windup(enemy, world)
		return
	var before := enemy.pos
	var spd := enemy.speed * enemy.speed_mult()
	var moved := Vector2.ZERO
	var hb := float(world.player.stats.get("hb_bullet", 4.0))
	if dist <= enemy.radius + hb + keep_gap and los:
		enemy.vel = Vector2.ZERO  # đủ gần: thôi tiến, chờ hồi húc (chỉ áp sát bằng cú húc có vạch)
	else:
		moved = AIKit.chase_step(enemy, world, target, enemy.speed, flow_steps > 0, true)
		if flow_steps > 0:
			flow_steps -= 1
		elif spd > 0.0 and before.distance_to(enemy.pos) < spd * World.DT * 0.25 and dist > enemy.radius + 6.0:
			flow_steps = STUCK_FLOW_STEPS
	enemy.anim = "walk" if moved != Vector2.ZERO else "idle"
	var to_p := target - enemy.pos
	if to_p.length_squared() > 0.0001:
		enemy.facing = to_p.normalized()


func _begin_windup(enemy: Enemy, world: World) -> void:
	var to_p := world.player.pos - enemy.pos
	dash_dir = to_p.normalized() if to_p.length_squared() > 0.0001 else enemy.facing
	enemy.facing = dash_dir
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	mode = Mode.NGAM
	timer = windup_steps
	var length := AIKit.walk_ray_length(world.grid, enemy.pos, dash_dir, dash_len, enemy.radius, enemy.flying)
	# Vạch tính cả bề rộng thân (đường tâm + HB ở đầu vạch) cho người chơi đọc đúng chỗ thân sẽ tới.
	var t := Telegraph.line(enemy.pos, dash_dir, length + enemy.radius, line_width, (float(timer) + 0.5) * World.DT, enemy.uid,
		enemy.contact_damage)
	world.add_telegraph(t)


func _tick_dash(enemy: Enemy, world: World) -> void:
	var stepd := minf(dash_left, dash_speed * enemy.speed_mult() * World.DT)
	enemy.facing = dash_dir
	enemy.anim = "attack"
	if stepd <= 0.0:
		_end_dash(enemy, world, false)
		return
	var old := enemy.pos
	var np := world.grid.move_circle(old, dash_dir * stepd, enemy.radius, enemy.flying)
	var advanced := (np - old).dot(dash_dir)
	enemy.pos = np
	enemy.vel = (np - old) / World.DT
	dash_left -= maxf(0.0, advanced)
	if advanced < stepd * 0.5:
		_end_dash(enemy, world, true)  # va tường / hồ / cọc / vò / cửa
	elif dash_left <= 0.001:
		_end_dash(enemy, world, false)


func _end_dash(enemy: Enemy, world: World, hit_wall: bool) -> void:
	mode = Mode.TIEN
	timer = rest_steps
	dash_left = 0.0
	enemy.contact_attack = "cham"
	flow_steps = 0
	los_steps = 0
	if hit_wall:
		# Âm E (giao-viec E → B): "dam" + loại ô chặn trước mặt (`coc` → tiếng cọc, `nuoc_sau` → nước quất, còn lại → đá).
		world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "dam",
			"tile": Grid.TILE_NAMES[world.grid.tile(_blocking_cell(enemy, world))]})
	if hit_wall and stun_secs > 0.0 and Status.apply_stun(world, enemy, stun_secs):
		enemy.anim = "stun"
		enemy.vel = Vector2.ZERO
	else:
		enemy.anim = "idle"


## Ô chặn thân ở phía trước theo hướng húc: thẳng trước mặt, không thì theo trục x / y của hướng húc (đâm chéo vào cạnh ô).
func _blocking_cell(enemy: Enemy, world: World) -> Vector2i:
	var reach := enemy.radius + 2.0
	var g := world.grid
	for off: Vector2 in [dash_dir * reach, Vector2(dash_dir.x, 0.0).normalized() * reach, Vector2(0.0, dash_dir.y).normalized() * reach]:
		var c := Grid.cell_of(enemy.pos + off)
		if g.blocks_walk(c, enemy.flying):
			return c
	return Grid.cell_of(enemy.pos + dash_dir * reach)


func hash_parts() -> Array:
	return [mode, timer, tempo_acc, dash_dir, dash_left, flow_steps, los, los_steps, last_step]
