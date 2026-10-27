class_name ShooterAI
extends EnemyAI
## Kiểu AI `ban_thang` (docs/03 §2, 07 §8): giữ khoảng cách, ngắm có vạch mờ, bắn thẳng, nghỉ.
## M0b: Tôm Binh. Về sau: Hồ Ly Ảo Ảnh (M3) dùng lại với `so_vien = 2`, `cach_vien = 0.15`; bóng giả của Hồ Ly là phần riêng của M3.
##
## Máy trạng thái (mỗi bước khi quái đã hiện xong):
##   MOVE — đi giữ khoảng cách `khoang_cach` [gần, xa] với người chơi, đếm lùi hồi (`timer`). Hết hồi + có đường bắn + trong `tam_ban` → AIM.
##   AIM  — đứng yên `ngam` giây, hướng bắn **khóa lúc bắt đầu ngắm**, vạch mờ (`Telegraph.line`, soft) chỉ đúng đường đạn → FIRE.
##   FIRE — bắn `so_vien` viên: `cach_vien` = 0 → cùng lúc xòe quạt `goc_quat`; > 0 → loạt liên tiếp cùng hướng, cách `cach_vien` giây.
##          Tinh Anh thêm `tinh_anh/them_vien_quat` viên (mặc định 1) vào mỗi phát, xòe quạt (02 §8). Bắn xong → MOVE, hồi = `nghi` giây.
##          Quạt số viên chẵn: một viên **đúng đường ngắm**, viên lệch dồn về bên `fan_side`, đổi bên sau mỗi loạt (AIKit.fan_dirs) —
##          quạt đối xứng chừa khe giữa rộng hơn 2 × (HB người chơi + bán kính đạn) ở 64–120 px, đứng yên lại không trúng.
## Chậm/Trói (02 §4.4, M1): tốc đi × `enemy.speed_mult()`, hồi giữa hai phát đếm theo `enemy.tempo_mult()`; ngắm (vạch) theo bước thật.
## Thời gian tính bằng số bước (World.steps). RNG duy nhất: `world.rng.ai` (hồi lần đầu `hoi_dau`, chiều đi ngang ban đầu; bên
## quạt ban đầu lấy theo chiều đi ngang, không rút thêm).
## Vạch ngắm sống (ngam + ½ bước) giây: World trừ DT ngay trong bước tạo vạch, nên vạch còn tới hết bước ngay trước khi bắn và mất
## đúng ở bước bắn (không phụ thuộc phần dư số thực); `time_left` lệch thời gian thật tới lúc bắn ≤ ½ bước.
## `facing` khi ngắm: cùng bên với mũi kìm (`facing.x < 0` ⇔ lật trái) và |facing.x| ≥ FACING_MIN_X để view chắc chắn lật đúng.
## Đường bắn (để chọn tiến/lùi/đi ngang) kiểm lại mỗi LOS_RECHECK_STEPS bước cho nhẹ; lúc sắp ngắm thì kiểm mỗi bước.
## **Bắn vò dầu cạnh người chơi** (lượt thử 1, 19/10: 214 lần nổ / 90 lượt bot, 0 lần trúng người chơi — luật "vò dầu nổ cả hai phe" không
## bao giờ hiện): lúc bắt đầu ngắm, nếu có vò dầu còn nguyên (`x`) mà tâm vò cách người chơi ≤ `vo_gan` (24 px — đứng yên thì nằm trong
## vòng nổ 28) và có đường bắn tới vò, thì với xác suất `ban_vo` (0,5; luồng `rng.ai`, chỉ rút khi có vò như thế) Tôm Binh **ngắm vò**
## thay vì người: vạch mờ chỉ thẳng vào vò (đọc được: "nó bắn cái vò cạnh mình"). Vò vỡ → vòng đỏ 0,6 s rồi nổ (Props) — chạy ra là thoát.
##
## tham_so_ai (assets/data/quai.json, mặc định trong DEFAULTS):
##   khoang_cach [gần, xa] px · ngam s · toc_dan px/s (qua world.enemy_bullet_speed: độ khó + trần) · nghi s · ban_kinh_dan px ·
##   so_vien · cach_vien s · goc_quat độ · loai_dan (0 = A hồng, 1 = B xanh chanh) · tam_ban px (xa hơn thì không ngắm) ·
##   hoi_dau [min, max] s (hồi trước phát đầu, tính từ lúc hiện xong) · di_ngang (tỉ lệ tốc đi ngang khi đã trong khoảng; 0 = đứng yên) ·
##   ra_don s (giữ tư thế ra đòn sau khi bắn, chỉ cho view) · dai_vach_toi_da px · neo_ban, tam, khung (toạ độ khung hình, khớp
##   assets/khung_hinh.json — test_ai_ban_thang kiểm) · vo_gan px · ban_vo 0..1.

enum Mode { MOVE, AIM, FIRE }

const LOS_RECHECK_STEPS := 6
## Ô người chơi làm đích "chỗ có đường bắn" (AIKit.shoot_spot_dir) lấy lại mỗi ngần ấy bước, ở bước `step_index` chia hết — mọi Tôm Binh
## cùng nhịp nên dùng chung một trường đa nguồn (dựng ≈ 0,3–0,7 ms; không dựng lại mỗi lần người chơi sang ô mới).
const SPOT_RETARGET_STEPS := 30
## Hướng tiến theo trường dòng (nav_dir / shoot_spot_dir ≈ 5–10 µs mỗi lần) tính lại mỗi ngần ấy bước, hoặc ngay khi sang ô mới / đổi
## có-không đường bắn / bước trước không đi được — 12 Tôm Binh mỗi bước gọi trường dòng là +150 µs/bước (do_hieu_nang).
const NAV_RECHECK_STEPS := 6
const FACING_MIN_X := 0.1        # view (world_view.gd) chỉ lật sprite khi |facing.x| > 0.05

const DEFAULTS := {
	"khoang_cach": [64.0, 120.0],
	"ngam": 0.5,
	"toc_dan": 90.0,
	"nghi": 2.0,
	"ban_kinh_dan": 3.0,
	"so_vien": 1,
	"cach_vien": 0.0,
	"goc_quat": 12.0,
	"loai_dan": 0,
	"tam_ban": 200.0,
	"hoi_dau": [0.5, 1.5],
	"di_ngang": 0.4,
	"ra_don": 0.2,
	"dai_vach_toi_da": 240.0,
	"vo_gan": 24.0,
	"ban_vo": 0.5,
}

# Trạng thái (có trong băm qua hash_parts)
var mode: int = Mode.MOVE
var timer: int = 0               # MOVE: bước tới khi được ngắm; AIM: bước ngắm còn lại; FIRE: bước tới phát kế
var shots_left: int = 0          # số phát còn lại trong loạt (FIRE)
var aim_dir: Vector2 = Vector2.DOWN
var muzzle: Vector2 = Vector2.ZERO
var strafe_sign: int = 1         # chiều đi ngang (+1 / −1), đổi khi kẹt
var fan_side: int = 1            # bên dồn viên lệch của quạt chẵn (+1 / −1), đổi sau mỗi loạt
var attack_anim_steps: int = 0
var los: bool = false            # đường bắn tới người chơi (bộ đệm)
var los_steps: int = 0           # bước còn lại tới lần kiểm đường bắn kế
var tempo_acc: float = 0.0       # bộ tích nhịp hồi khi bị Chậm (AIKit.tempo_ticks)
var spot_cell: Vector2i = Vector2i(-1, -1)   # ô người chơi (lấy theo nhịp SPOT_RETARGET_STEPS) — đích tìm chỗ bắn khi bị che
var nav_fwd: Vector2 = Vector2.ZERO          # hướng tiến đã tính (giữ NAV_RECHECK_STEPS bước)
var nav_steps: int = 0                       # bước còn lại trước khi tính lại nav_fwd
var nav_cell: Vector2i = Vector2i(-1, -1)    # ô của quái lúc tính nav_fwd
var nav_los: bool = false                    # `los` lúc tính nav_fwd

# Tham số đã đọc (từ dữ liệu, không đổi sau setup)
var near: float = 64.0
var far: float = 120.0
var aim_steps: int = 30
var rest_steps: int = 120
var bullet_speed: float = 90.0
var bullet_radius: float = 3.0
var burst: int = 1               # số phát mỗi loạt
var burst_gap_steps: int = 0
var fan: int = 1                 # số viên mỗi phát (chưa kể Tinh Anh)
var fan_spacing: float = 12.0
var bullet_kind: int = 0
var max_range: float = 200.0
var strafe_frac: float = 0.4
var attack_anim_len: int = 12
var max_line: float = 240.0
var jar_near: float = 24.0
var jar_chance: float = 0.5


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	var band: Array = p("khoang_cach")
	near = float(band[0])
	far = float(band[1])
	aim_steps = maxi(1, World.steps(float(p("ngam"))))
	rest_steps = World.steps(float(p("nghi")))
	bullet_speed = float(p("toc_dan"))
	bullet_radius = float(p("ban_kinh_dan"))
	var gap := float(p("cach_vien"))
	var count := maxi(1, int(p("so_vien")))
	burst = count if gap > 0.0 else 1
	fan = 1 if gap > 0.0 else count
	burst_gap_steps = maxi(1, World.steps(gap)) if gap > 0.0 else 0
	fan_spacing = float(p("goc_quat"))
	bullet_kind = int(p("loai_dan"))
	max_range = float(p("tam_ban"))
	strafe_frac = float(p("di_ngang"))
	attack_anim_len = World.steps(float(p("ra_don")))
	max_line = float(p("dai_vach_toi_da"))
	jar_near = float(p("vo_gan"))
	jar_chance = float(p("ban_vo"))
	mode = Mode.MOVE
	timer = AIKit.random_steps(world.rng.ai, p("hoi_dau"), 1.0)
	strafe_sign = 1 if world.rng.ai.randi_range(0, 1) == 0 else -1
	fan_side = strafe_sign
	los = false
	los_steps = 0
	enemy.anim = "idle"


func tick(enemy: Enemy, world: World) -> void:
	if attack_anim_steps > 0:
		attack_anim_steps -= 1
	match mode:
		Mode.MOVE:
			_tick_move(enemy, world)
		Mode.AIM:
			_tick_aim(enemy, world)
		Mode.FIRE:
			_tick_fire(enemy, world)


# ---------------------------------------------------------------- MOVE

func _tick_move(enemy: Enemy, world: World) -> void:
	# Chậm (02 §4.4): hồi giữa hai phát đếm theo tempo_mult(); không Chậm → đúng 1 bước mỗi bước (diễn biến như trước).
	var tk := AIKit.tempo_ticks(enemy, tempo_acc)
	tempo_acc = tk[1]
	if timer > 0:
		timer -= int(tk[0])
	var target := world.player.pos
	var to_p := target - enemy.pos
	var dist := to_p.length()
	var dir_p := to_p / dist if dist > 0.001 else Vector2.DOWN
	var side := Vector2(-dir_p.y, dir_p.x) * float(strafe_sign)
	if spot_cell.x < 0 or world.step_index % SPOT_RETARGET_STEPS == 0:
		spot_cell = Grid.cell_of(target)
	los_steps -= 1
	if los_steps <= 0 or timer <= 0:
		los = world.grid.line_of_sight(enemy.pos, target)
		los_steps = LOS_RECHECK_STEPS
	if timer <= 0 and los and dist <= max_range:
		_begin_aim(enemy, world)
		return
	var moved := Vector2.ZERO
	var spd := enemy.speed * enemy.speed_mult()  # Chậm / Trói (02 §4.4)
	if dist < near:
		# Lùi ra; kẹt tường thì lùi chéo / đi ngang.
		var away := -dir_p
		nav_steps = 0
		moved = AIKit.move_first_free(enemy, world, [away, (away + side).normalized(), (away - side).normalized(), side, -side], spd, 0.5, 0)
	elif dist > far or not los:
		# Tiến lại theo trường dòng của lõi (THIET_KE_MAN §7.3). Không có đường bắn: tới ô gần nhất **có đường bắn** tới người chơi ở
		# [gần, xa] px (AIKit.shoot_spot_dir — trường đa nguồn), thay vì chỉ lách ngang; đã ở ô đó / không có ô nào → đuổi theo trường
		# (`nav_dir`: vòng qua đá, hồ, cọc; tránh gai). Kẹt thì lệch ±45° / đi ngang.
		var here := Grid.cell_of(enemy.pos)
		nav_steps -= 1
		if nav_steps <= 0 or here != nav_cell or los != nav_los or nav_fwd == Vector2.ZERO:
			var fwd := Vector2.ZERO
			# Xa quá `far` cũng đi theo trường "chỗ có đường bắn" (không chỉ khi bị che): đường bắn chập chờn ở mép một góc đá (vd. c1_10 M2:
			# đứng ô (5, 2), người chơi ở P) mà mỗi bước đổi qua lại giữa trường ô bắn (xuống trái) và trường tới người chơi (sang phải) thì
			# Tôm Binh đứng rung tại chỗ mãi (test_tom_binh_ban_duoc_moi_so_do). Một đích duy nhất khi còn xa → không rung.
			if not los or dist > far:
				fwd = AIKit.shoot_spot_dir(world, enemy, spot_cell, near, far)
			if fwd == Vector2.ZERO:
				fwd = AIKit.nav_dir(world, enemy.pos, target, enemy.flying, enemy.radius)
			if fwd == Vector2.ZERO:
				fwd = (dir_p + side).normalized()
			nav_fwd = fwd
			nav_steps = NAV_RECHECK_STEPS
			nav_cell = here
			nav_los = los
		var tilt := PI * 0.25 * float(strafe_sign)
		moved = AIKit.move_first_free(enemy, world, [nav_fwd, nav_fwd.rotated(tilt), nav_fwd.rotated(-tilt), side, -side], spd, 0.5, 1)
		if moved.dot(nav_fwd) < 0.999:
			nav_steps = 0   # hướng chính không đi được → bước sau tính lại
	elif strafe_frac > 0.0:
		nav_steps = 0
		moved = AIKit.move_first_free(enemy, world, [side], spd * strafe_frac, 0.5, 0)
	else:
		enemy.vel = Vector2.ZERO
	# Đi ngang mà kẹt (hoặc phải chọn hướng ngang ngược) → đổi chiều lần sau.
	if dist >= near and (moved == Vector2.ZERO or moved.dot(side) < -0.5):
		strafe_sign = -strafe_sign
	if attack_anim_steps <= 0:  # còn giữ tư thế ra đòn (ra_don) thì không ghi đè
		enemy.anim = "walk" if moved != Vector2.ZERO else "idle"
	# Mặt luôn hướng về người chơi (view lật sprite theo facing.x).
	enemy.facing = dir_p


# ---------------------------------------------------------------- AIM

func _begin_aim(enemy: Enemy, world: World) -> void:
	var target := world.player.pos
	var jar := _jar_near_player(enemy, world)
	if jar.x >= 0.0 and world.rng.ai.randf() < jar_chance:
		target = jar
	var facing_left := target.x < enemy.pos.x
	muzzle = AIKit.muzzle_point(enemy, world, params, facing_left)
	if not world.grid.line_of_sight(muzzle, target, target != world.player.pos):
		muzzle = enemy.pos  # tâm có đường bắn (vừa kiểm) mà mũi kìm bị góc đá che → bắn từ tâm
	var d := target - muzzle
	aim_dir = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	enemy.facing = _aim_facing(aim_dir, facing_left)
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	mode = Mode.AIM
	timer = aim_steps
	var secs := (float(aim_steps) + 0.5) * World.DT
	var width := bullet_radius * 2.0
	for dv in AIKit.fan_dirs(aim_dir, _fan_count(enemy, world), fan_spacing, fan_side):
		var length := AIKit.ray_length(world.grid, muzzle, dv, max_line)
		var t := Telegraph.line(muzzle, dv, length, width, secs, enemy.uid, enemy.bullet_damage)
		t.soft = true
		world.add_telegraph(t)


func _tick_aim(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	timer -= 1
	if timer > 0:
		return
	mode = Mode.FIRE
	shots_left = burst
	timer = 0
	_tick_fire(enemy, world)


## Tâm vò dầu còn nguyên gần người chơi nhất (≤ `vo_gan`), bắn tới được từ tâm quái (đường bắn bỏ qua chính ô vò) và trong `tam_ban`.
## Không có → (-1, -1). Thuần: chỉ đọc lưới + Props, không rút RNG.
func _jar_near_player(enemy: Enemy, world: World) -> Vector2:
	if jar_chance <= 0.0 or world.props == null:
		return Vector2(-1, -1)
	var g := world.grid
	var pc := Grid.cell_of(world.player.pos)
	var reach := int(ceil(jar_near / float(Grid.TILE))) + 1
	var best := Vector2(-1, -1)
	var best_d := INF
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var c := pc + Vector2i(dx, dy)
			if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H or g.tile(c) != Grid.OIL_JAR:
				continue
			if not world.props.is_aim_target(g, c):
				continue
			var at := Grid.cell_center(c)
			var d := at.distance_to(world.player.pos)
			if d > jar_near or d >= best_d or enemy.pos.distance_to(at) > max_range:
				continue
			if not g.line_of_sight(enemy.pos, at, true):
				continue
			best = at
			best_d = d
	return best


# ---------------------------------------------------------------- FIRE

func _tick_fire(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	if timer > 0:
		timer -= 1
		if timer > 0:
			return
	_fire_once(enemy, world)
	shots_left -= 1
	if shots_left > 0:
		timer = burst_gap_steps
		return
	mode = Mode.MOVE
	timer = rest_steps
	los_steps = 0
	fan_side = -fan_side


func _fire_once(enemy: Enemy, world: World) -> void:
	enemy.anim = "attack"
	attack_anim_steps = attack_anim_len
	var spd := world.enemy_bullet_speed(bullet_speed, enemy.boss)
	for dv in AIKit.fan_dirs(aim_dir, _fan_count(enemy, world), fan_spacing, fan_side):
		world.spawn_enemy_bullet(muzzle, dv * spd, bullet_radius, enemy.bullet_damage, bullet_kind, 0, enemy.uid, "ban")


## Hướng mặt khi ngắm: gần `dir` nhưng x cùng dấu với bên mũi kìm đã chọn. Người chơi gần như thẳng trên/dưới thì hướng từ mũi
## kìm tới người chơi có thể đổi dấu x so với hướng từ tâm — không ép thì sprite lật một bên, vạch và đạn ra bên kia.
static func _aim_facing(dir: Vector2, facing_left: bool) -> Vector2:
	if (dir.x < 0.0) == facing_left and absf(dir.x) >= FACING_MIN_X:
		return dir
	var fx := maxf(absf(dir.x), FACING_MIN_X)
	var fy := sqrt(maxf(0.0, 1.0 - fx * fx)) * (-1.0 if dir.y < 0.0 else 1.0)
	return Vector2(-fx if facing_left else fx, fy)


## Số viên mỗi phát (quạt), kể cả viên thêm của Tinh Anh.
func _fan_count(enemy: Enemy, world: World) -> int:
	return fan + AIKit.elite_extra_fan(enemy, world)


func hash_parts() -> Array:
	return [mode, timer, shots_left, aim_dir, muzzle, strafe_sign, fan_side, attack_anim_steps, los, los_steps, tempo_acc, spot_cell, nav_fwd,
		nav_steps, nav_cell, nav_los]
