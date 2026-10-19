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
##
## tham_so_ai (data/quai.json, mặc định trong DEFAULTS):
##   khoang_cach [gần, xa] px · ngam s · toc_dan px/s (qua world.enemy_bullet_speed: độ khó + trần) · nghi s · ban_kinh_dan px ·
##   so_vien · cach_vien s · goc_quat độ · loai_dan (0 = A hồng, 1 = B xanh chanh) · tam_ban px (xa hơn thì không ngắm) ·
##   hoi_dau [min, max] s (hồi trước phát đầu, tính từ lúc hiện xong) · di_ngang (tỉ lệ tốc đi ngang khi đã trong khoảng; 0 = đứng yên) ·
##   ra_don s (giữ tư thế ra đòn sau khi bắn, chỉ cho view) · dai_vach_toi_da px · neo_ban, tam, khung (toạ độ khung hình, khớp
##   assets/khung_hinh.json — test_ai_ban_thang kiểm).

enum Mode { MOVE, AIM, FIRE }

const LOS_RECHECK_STEPS := 6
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
		moved = AIKit.move_first_free(enemy, world, [away, (away + side).normalized(), (away - side).normalized(), side, -side], spd)
	elif dist > far or not los:
		# Tiến lại. Không có đường bắn: đi theo đường tìm được quanh đá/hồ (AIKit.chase_dir — trường BFS khi bị chặn), không thì vòng
		# sang ngang để ló ra sau đá.
		var fwd := dir_p
		if not los:
			fwd = AIKit.chase_dir(world.grid, enemy.pos, target, enemy.flying, false, enemy.radius)
			if fwd == Vector2.ZERO:
				fwd = (dir_p + side).normalized()
		moved = AIKit.move_first_free(enemy, world, [fwd, (dir_p + side).normalized(), side, (dir_p - side).normalized(), -side], spd)
	elif strafe_frac > 0.0:
		moved = AIKit.move_first_free(enemy, world, [side], spd * strafe_frac)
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
	var facing_left := target.x < enemy.pos.x
	muzzle = AIKit.muzzle_point(enemy, world, params, facing_left)
	if not world.grid.line_of_sight(muzzle, target):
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
	return [mode, timer, shots_left, aim_dir, muzzle, strafe_sign, fan_side, attack_anim_steps, los, los_steps, tempo_acc]
