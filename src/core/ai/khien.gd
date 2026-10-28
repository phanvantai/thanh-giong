class_name ShellAI
extends EnemyAI
## Kiểu AI `khien` (docs/03 §2.1, 07 §8): quái có giáp.
## M1: Cua Đá — bò ngang về phía người chơi (tìm đường), **vỏ cứng**: nhận ×`he_so_vo` (0,6) sát thương (hệ số V, 02 §11) khi không giơ càng.
## Mỗi `chu_ky` (4 s) giơ càng `mo_vo` (1 s): đứng yên, **mất giáp** (V = 1), `anim = "windup"` (khung 2: mai hếch, hai kìm há),
## hai vạch mờ (soft) từ hai mũi kìm ra hai bên; sau `ban_sau` (0,5 s) bắn 2 viên ra hai bên (trái/phải — sprite vẽ nhìn phải, kìm
## `neo_ban_ds` [[2,2],[17,2]] ở hai mép khung) `toc_dan` 80 px/s, rồi giữ càng giơ (`anim = "attack"`) tới hết `mo_vo` — cửa sổ đánh.
## Đạn 10 ≤ 15: báo trước không bắt buộc; có vạch mờ 0,5 s ≥ 0,45 s (02 §5.1). Tinh Anh: mỗi bên thêm `tinh_anh/them_vien_quat` viên
## xòe `goc_quat`, một viên vẫn đúng phương ngang (AIKit.fan_dirs side ≠ 0).
## Chậm: tốc × speed_mult(); hồi giữa hai lần giơ càng theo tempo_mult(). Giơ càng theo bước thật (khớp vạch).
## **Kẹp có báo** (lượt thử 1, 19/10: `cua_da:cham` là đòn kết liễu hàng đầu mà người mới không hiểu): thân Cua **không gây chạm**
## (`contact_enabled = false`). Bò tới khi mép cua cách mép người chơi ≤ `tam_kep` (8 px) và hết hồi kẹp → KEP: đứng yên, **giơ hai càng**
## (`anim = "windup"`, `enemy_action "gio_cang"`, mất giáp V = 1 như lúc giơ càng bắn — dám đứng gần thì được đánh đau), vòng đỏ
## (Telegraph.ring, **không** soft) bán kính `hb + voi_kep` (8 + 12 = 20) quanh cua `bao_kep` giây (0,5 s ≥ 0,45 s của 02 §5.1) → kẹp
## (`enemy_action "kep"`, `anim = "attack"` 0,2 s): người chơi trong vòng nhận `cham` (12 × phòng, nguồn `cham:cua_da`, id đòn `kep`).
## Rồi nghỉ kẹp `nghi_kep` (1,0 s). Người chơi chạy 72 px/s: thấy càng giơ thì lùi 10 px là thoát. Bị Choáng giữa lúc KEP → bỏ kẹp
## (vòng đã hết hạn), về BO. Hồi giơ càng bắn (`chu_ky`) không đếm trong lúc kẹp.
## Khung cho M3 (Yêu Binh Khiên: khiên mặt trước chặn đạn — `blocks_bullet`, đâm giáo): chưa làm (M3), tham số dự kiến ở quai.json `_luoc_do`.
##
## tham_so_ai: he_so_vo · chu_ky s · mo_vo s · ban_sau s · toc_dan px/s · so_vien (mỗi bên) · goc_quat độ · ban_kinh_dan px · loai_dan ·
##   hoi_dau [min, max] s · dai_vach_toi_da px · neo_ban_ds [[x,y] trái, [x,y] phải] · tam_kep px · voi_kep px · bao_kep s · nghi_kep s ·
##   tam · khung.

enum Mode { BO, GIO_CANG, KEP }

const PINCH_ANIM_STEPS := 12

const STUCK_FLOW_STEPS := 30

const DEFAULTS := {
	"he_so_vo": 0.6,
	"chu_ky": 4.0,
	"mo_vo": 1.0,
	"ban_sau": 0.5,
	"toc_dan": 80.0,
	"so_vien": 1,
	"goc_quat": 12.0,
	"ban_kinh_dan": 3.0,
	"loai_dan": 0,
	"hoi_dau": [1.0, 3.0],
	"dai_vach_toi_da": 240.0,
	"neo_ban_ds": null,
	"tam_kep": 8.0,
	"voi_kep": 12.0,
	"bao_kep": 0.5,
	"nghi_kep": 1.0,
}

var mode: int = Mode.BO
var timer: int = 0               # BO: bước tới lần giơ càng; GIO_CANG: bước đã giơ
var tempo_acc: float = 0.0
var fired: bool = false
var flow_steps: int = 0
var fan_side: int = 1
var muzzles: PackedVector2Array = PackedVector2Array()
var pinch_steps: int = 0         # KEP: bước đã giơ càng kẹp (sau khi kẹp: tiếp tục đếm tới hết tư thế kẹp)
var pinch_cd: int = 0            # BO: bước còn lại tới khi được kẹp lại
var pinched: bool = false        # KEP: đã kẹp xuống
var last_step: int = -1          # bước World lần tick trước (bị Choáng giữa lúc kẹp → bỏ kẹp)

var closed_steps: int = 180
var open_steps: int = 60
var fire_at: int = 30
var shell_factor: float = 0.6
var bullet_speed: float = 80.0
var bullet_radius: float = 3.0
var fan: int = 1
var fan_spacing: float = 12.0
var bullet_kind: int = 0
var max_line: float = 240.0
var pinch_gap: float = 8.0
var pinch_reach: float = 12.0
var pinch_windup: int = 30
var pinch_rest: int = 60


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	open_steps = maxi(1, World.steps(float(p("mo_vo"))))
	closed_steps = maxi(1, World.steps(float(p("chu_ky"))) - open_steps)
	fire_at = clampi(World.steps(float(p("ban_sau"))), 1, open_steps)
	shell_factor = float(p("he_so_vo"))
	bullet_speed = float(p("toc_dan"))
	bullet_radius = float(p("ban_kinh_dan"))
	fan = maxi(1, int(p("so_vien")))
	fan_spacing = float(p("goc_quat"))
	bullet_kind = int(p("loai_dan"))
	max_line = float(p("dai_vach_toi_da"))
	pinch_gap = float(p("tam_kep"))
	pinch_reach = float(p("voi_kep"))
	pinch_windup = maxi(1, World.steps(float(p("bao_kep"))))
	pinch_rest = World.steps(float(p("nghi_kep")))
	pinch_steps = 0
	pinch_cd = 0
	pinched = false
	last_step = -1
	enemy.contact_enabled = false  # thân không chạm: chỉ đòn kẹp có báo gây sát thương gần (xem đầu file)
	mode = Mode.BO
	timer = AIKit.random_steps(world.rng.ai, p("hoi_dau"), 2.0)
	fan_side = 1 if world.rng.ai.randi_range(0, 1) == 0 else -1
	enemy.anim = "idle"


func is_open() -> bool:
	return mode == Mode.GIO_CANG


func is_pinching() -> bool:
	return mode == Mode.KEP


## Vỏ đóng: ×`he_so_vo`. Xuyên Giáp (`kim_xuyen_giap.tham_so.xuyen_khien`, 02 §7.2 "xuyên vỏ Cua Đá") bỏ hệ số vỏ — mọi đòn của
## người chơi (damage_factor không biết nguồn đòn; đề nghị ở bao-cao/giao-viec.md mục → Luồng B 1).
func damage_factor(_enemy: Enemy, world: World, _hit_pos: Vector2) -> float:
	if mode == Mode.GIO_CANG or mode == Mode.KEP:
		return 1.0
	if world != null and world.skills.has("kim_xuyen_giap") and bool(SkillEffects.params(world, "kim_xuyen_giap").get("xuyen_khien", false)):
		return 1.0
	return shell_factor


func tick(enemy: Enemy, world: World) -> void:
	var resumed := last_step >= 0 and world.step_index - last_step > 1
	last_step = world.step_index
	match mode:
		Mode.BO:
			_tick_walk(enemy, world)
		Mode.GIO_CANG:
			_tick_open(enemy, world)
		Mode.KEP:
			if resumed and not pinched:
				_end_pinch(enemy)  # vừa hết Choáng giữa lúc giơ càng kẹp: vòng đỏ đã hết hạn → bỏ kẹp
				return
			_tick_pinch(enemy, world)


## Bán kính vòng kẹp (tâm cua): HB cua + với càng.
func pinch_radius(enemy: Enemy) -> float:
	return enemy.radius + pinch_reach


func _tick_walk(enemy: Enemy, world: World) -> void:
	var tk := AIKit.tempo_ticks(enemy, tempo_acc)
	tempo_acc = tk[1]
	timer -= int(tk[0])
	if pinch_cd > 0:
		pinch_cd -= int(tk[0])
	if timer <= 0:
		_begin_open(enemy, world)
		return
	var target := world.player.pos
	if pinch_cd <= 0 and enemy.first_attack_steps <= 0 and _player_close(enemy, world):  # kẹp không qua hồi: chặn riêng trễ đòn đầu
		_begin_pinch(enemy, world)
		return
	var before := enemy.pos
	var spd := enemy.speed * enemy.speed_mult()
	var moved := AIKit.chase_step(enemy, world, target, enemy.speed, flow_steps > 0)
	if flow_steps > 0:
		flow_steps -= 1
	elif spd > 0.0 and before.distance_to(enemy.pos) < spd * World.DT * 0.25 and before.distance_to(target) > enemy.radius + 6.0:
		flow_steps = STUCK_FLOW_STEPS
	enemy.anim = "walk" if moved != Vector2.ZERO else "idle"
	# Cua bò ngang: sprite chỉ lật theo bên người chơi (facing.x), không xoay.
	enemy.facing = Vector2(1.0 if target.x >= enemy.pos.x else -1.0, 0.0)


func _begin_open(enemy: Enemy, world: World) -> void:
	mode = Mode.GIO_CANG
	timer = 0
	fired = false
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	muzzles = _muzzles(enemy, world)
	var secs := (float(fire_at) + 0.5) * World.DT
	for side in 2:
		var base := Vector2.LEFT if side == 0 else Vector2.RIGHT
		for dv in AIKit.fan_dirs(base, _fan_count(enemy, world), fan_spacing, fan_side):
			var length := AIKit.ray_length(world.grid, muzzles[side], dv, max_line)
			var t := Telegraph.line(muzzles[side], dv, length, bullet_radius * 2.0, secs, enemy.uid, enemy.bullet_damage)
			t.soft = true
			world.add_telegraph(t)


func _tick_open(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	timer += 1
	if not fired and timer >= fire_at:
		fired = true
		enemy.anim = "attack"
		var spd := world.enemy_bullet_speed(bullet_speed, enemy.boss)
		for side in 2:
			var base := Vector2.LEFT if side == 0 else Vector2.RIGHT
			for dv in AIKit.fan_dirs(base, _fan_count(enemy, world), fan_spacing, fan_side):
				world.spawn_enemy_bullet(muzzles[side], dv * spd, bullet_radius, enemy.bullet_damage, bullet_kind, 0, enemy.uid, "ban")
		fan_side = -fan_side
	elif not fired:
		enemy.anim = "windup"
	if timer >= open_steps:
		mode = Mode.BO
		timer = closed_steps
		enemy.anim = "idle"


# ---------------------------------------------------------------- KEP (kẹp có báo)

## Mép cua cách mép người chơi ≤ `tam_kep` (người chơi còn sống, không đang Hóa Rồng).
func _player_close(enemy: Enemy, world: World) -> bool:
	var pl := world.player
	if pl.state == Player.State.DRAGON or pl.state == Player.State.DEAD:
		return false
	var hb := float(pl.stats.get("hb_bullet", 4.0))
	return enemy.pos.distance_to(pl.pos) <= enemy.radius + hb + pinch_gap


func _begin_pinch(enemy: Enemy, world: World) -> void:
	mode = Mode.KEP
	pinch_steps = 0
	pinched = false
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	var target := world.player.pos
	enemy.facing = Vector2(1.0 if target.x >= enemy.pos.x else -1.0, 0.0)
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "gio_cang"})
	world.add_telegraph(Telegraph.ring(enemy.pos, pinch_radius(enemy), (float(pinch_windup) + 0.5) * World.DT, enemy.uid,
		enemy.contact_damage))


func _tick_pinch(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	pinch_steps += 1
	if not pinched:
		enemy.anim = "windup"
		if pinch_steps >= pinch_windup:
			pinched = true
			pinch_steps = 0
			enemy.anim = "attack"
			world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "kep"})
			var hb := float(world.player.stats.get("hb_bullet", 4.0))
			if AIKit.in_ring(world.player.pos, hb, enemy.pos, pinch_radius(enemy)):
				world.damage_player(enemy.contact_damage, "cham:" + enemy.kind, enemy.pos, enemy.uid, "kep")
		return
	enemy.anim = "attack"
	if pinch_steps >= PINCH_ANIM_STEPS:
		_end_pinch(enemy)


func _end_pinch(enemy: Enemy) -> void:
	mode = Mode.BO
	pinched = false
	pinch_steps = 0
	pinch_cd = pinch_rest
	enemy.anim = "idle"


## Hai mũi kìm (trái, phải) theo neo khung; neo trong tường / bị che → tâm (AIKit.muzzle_point).
func _muzzles(enemy: Enemy, world: World) -> PackedVector2Array:
	var out := PackedVector2Array([enemy.pos, enemy.pos])
	var ds: Variant = p("neo_ban_ds")
	if not (ds is Array) or (ds as Array).size() < 2:
		return out
	for side in 2:
		var ps := params.duplicate()
		ps["neo_ban"] = ds[side]
		out[side] = AIKit.muzzle_point(enemy, world, ps, false)  # neo hai bên đối xứng: không lật theo hướng
	return out


func _fan_count(enemy: Enemy, world: World) -> int:
	return fan + AIKit.elite_extra_fan(enemy, world)


func hash_parts() -> Array:
	return [mode, timer, tempo_acc, fired, flow_steps, fan_side, muzzles, pinch_steps, pinch_cd, pinched, last_step]
