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
## **M3 — Yêu Binh Khiên** (03 §2.2; bật khi `cung_khien` > 0, nhánh riêng — Cua Đá không đổi gì): khiên mặt trước cung `cung_khien` (120°)
## quanh `shield_dir` **chặn hẳn đạn người chơi** (`blocks_bullet`: viên đạn trúng thân từ phía trước bị xóa, sự kiện `enemy_action "chan_khien"`),
## trừ đạn có cờ Xuyên Giáp (`SkillEffects.F_XUYEN_GIAP`), Rìu Xéo (`BulletManager.F_AXE`), Long Châu (`F_HOMING`) và đạn nảy (`F_BOUNCE`).
## Khiên quay về người chơi tối đa `toc_quay` (90°/s × (1 − Chậm)) — vòng ra sau lưng là đánh được. Đi về phía người chơi (trường dòng)
## tới khi tâm cách người chơi ≤ `tam_dam` (40 px) và hết hồi đâm → DAM: đứng yên, khóa hướng, **vạch đỏ** (Telegraph.line, không soft) dài
## hb + `dai_giao` (32) px rộng `rong_giao` `bao_dam` (0,5 s ≥ 0,45 s, 02 §5.1) → đâm: người chơi trong vạch nhận `st_giao` (20 × phòng × độ
## khó, nguồn `cham:yeu_binh`, id đòn `dam_giao`) → nghỉ `nghi_dam`. Thân chạm 12 (≤ 15, không cần báo) có hồi chạm + lùi (`hoi_cham`).
## **Hạ khiên khi đâm** (suy luận, 03 §2.2 không ghi — cùng ý "giơ càng thì mất giáp" của Cua Đá): từ lúc giơ giáo tới hết `ha_khien_sau_dam`
## (0,6 s) sau cú đâm, khiên không chặn (`anim` windup/attack, `vars.ha_khien = true` cho view). Không có cửa sổ này thì với điều khiển
## "đứng yên mới đánh" khiên quay 90°/s luôn kịp quay về người chơi đang đứng bắn → chỉ Xuyên Giáp / Rìu / nảy mới gây được sát thương
## (mô phỏng 20 lượt bot chương 2: kẹt phòng 8 quá 180 s vì Yêu Binh). Né vạch giáo sang bên rồi đánh trả là lối chơi đọc được.
##
## tham_so_ai: he_so_vo · chu_ky s · mo_vo s · ban_sau s · toc_dan px/s · so_vien (mỗi bên) · goc_quat độ · ban_kinh_dan px · loai_dan ·
##   hoi_dau [min, max] s · dai_vach_toi_da px · neo_ban_ds [[x,y] trái, [x,y] phải] · tam_kep px · voi_kep px · bao_kep s · nghi_kep s ·
##   tam · khung. Yêu Binh: cung_khien độ · toc_quay độ/s · tam_dam px · bao_dam s · dai_giao px · rong_giao px · st_giao · nghi_dam s ·
##   hoi_dau [min, max] s · hoi_cham s · lui_cham s · toc_lui px/s.

enum Mode { BO, GIO_CANG, KEP, DAM }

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
	"cung_khien": 0.0,
	"toc_quay": 90.0,
	"tam_dam": 40.0,
	"bao_dam": 0.5,
	"dai_giao": 32.0,
	"rong_giao": 8.0,
	"st_giao": 20.0,
	"nghi_dam": 1.0,
	"ha_khien_sau_dam": 0.6,
	"hoi_cham": 0.8,     # Yêu Binh: hồi chạm + lùi (AIKit.ContactRecoil)
	"lui_cham": 0.3,
	"toc_lui": 50.0,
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

# Yêu Binh (cung_khien > 0)
var guard: bool = false
var shield_dir: Vector2 = Vector2.DOWN
var shield_cos: float = 0.5      # cos(nửa cung)
var turn_rate: float = PI * 0.5  # rad/s
var thrust_range: float = 40.0
var thrust_windup: int = 30
var thrust_len: float = 32.0
var thrust_width: float = 8.0
var thrust_damage: float = 20.0
var thrust_rest: int = 60
var thrust_dir: Vector2 = Vector2.DOWN
var thrust_cd: int = 0
var guard_down: int = 0          # bước còn lại hạ khiên sau cú đâm
var guard_down_total: int = 36
var recoil := AIKit.ContactRecoil.new()


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	if float(p("cung_khien")) > 0.0:
		_setup_guard(enemy, world)
		return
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
	if guard:
		return 1.0   # Yêu Binh không có vỏ: khiên chặn hẳn (blocks_bullet), không giảm
	if mode == Mode.GIO_CANG or mode == Mode.KEP:
		return 1.0
	if world != null and world.skills.has("kim_xuyen_giap") and bool(SkillEffects.params(world, "kim_xuyen_giap").get("xuyen_khien", false)):
		return 1.0
	return shell_factor


func tick(enemy: Enemy, world: World) -> void:
	if guard:
		_tick_guard(enemy, world)
		return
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
	var tk0 := AIKit.tempo_n(enemy, tempo_acc)
	tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
	timer -= tk0
	if pinch_cd > 0:
		pinch_cd -= tk0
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


# ---------------------------------------------------------------- Yêu Binh Khiên (M3)

func _setup_guard(enemy: Enemy, world: World) -> void:
	guard = true
	shield_cos = cos(deg_to_rad(float(p("cung_khien")) * 0.5))
	turn_rate = deg_to_rad(float(p("toc_quay")))
	thrust_range = float(p("tam_dam"))
	thrust_windup = maxi(1, World.steps(float(p("bao_dam"))))
	thrust_len = float(p("dai_giao"))
	thrust_width = float(p("rong_giao"))
	var row_cham := float(enemy.row.get("cham", 0))
	var scale := enemy.contact_damage / row_cham if row_cham > 0.0 else 1.0
	thrust_damage = float(p("st_giao")) * scale
	thrust_rest = World.steps(float(p("nghi_dam")))
	guard_down_total = World.steps(float(p("ha_khien_sau_dam")))
	recoil.configure(params)
	var to_p := world.player.pos - enemy.pos
	shield_dir = to_p.normalized() if to_p.length_squared() > 0.0001 else Vector2.DOWN
	enemy.facing = shield_dir
	mode = Mode.BO
	timer = 0
	thrust_cd = AIKit.random_steps(world.rng.ai, p("hoi_dau"), 0.8)
	enemy.anim = "idle"


## Đầu giáo xa nhất tính từ tâm (hb + dai_giao).
func spear_length(enemy: Enemy) -> float:
	return enemy.radius + thrust_len


## Đang hạ khiên (giơ giáo, đâm, `ha_khien_sau_dam` sau đó).
func shield_lowered() -> bool:
	return mode == Mode.DAM or guard_down > 0


## Điểm `at` (đạn trúng thân) có nằm trong cung khiên không.
func in_shield(enemy: Enemy, at: Vector2) -> bool:
	var d := at - enemy.pos
	if d.length_squared() < 0.0001:
		return true
	return d.normalized().dot(shield_dir) >= shield_cos


func blocks_bullet(enemy: Enemy, world: World, bullet_pos: Vector2, _bullet_vel: Vector2, bullet_flags: int) -> bool:
	if not guard:
		return false
	if shield_lowered():
		return false
	var pass_mask := SkillEffects.F_XUYEN_GIAP | BulletManager.F_AXE | BulletManager.F_HOMING | BulletManager.F_BOUNCE
	if (bullet_flags & pass_mask) != 0:
		return false
	if not in_shield(enemy, bullet_pos):
		return false
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "chan_khien", "pos": bullet_pos})
	return true


func on_contact_hit(enemy: Enemy, world: World) -> void:
	if guard:
		recoil.on_hit(enemy, world)


func _turn_shield(enemy: Enemy, world: World) -> void:
	var to_p := world.player.pos - enemy.pos
	if to_p.length_squared() < 0.0001:
		return
	var want := to_p.normalized()
	var ang := shield_dir.angle_to(want)
	var lim := turn_rate * World.DT * (1.0 - enemy.slow)
	shield_dir = shield_dir.rotated(clampf(ang, -lim, lim)).normalized()


func _tick_guard(enemy: Enemy, world: World) -> void:
	if guard_down > 0:
		guard_down -= 1
	_tick_guard_body(enemy, world)
	enemy.vars["ha_khien"] = shield_lowered()


func _tick_guard_body(enemy: Enemy, world: World) -> void:
	if mode == Mode.DAM:
		_tick_thrust(enemy, world)
		enemy.facing = shield_dir
		return
	if thrust_cd > 0:
		var tk0 := AIKit.tempo_n(enemy, tempo_acc)
		tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
		thrust_cd -= tk0
	_turn_shield(enemy, world)
	if recoil.tick(enemy, world):
		enemy.facing = shield_dir
		return
	var target := world.player.pos
	var dist := enemy.pos.distance_to(target)
	if dist <= thrust_range and thrust_cd <= 0 and enemy.first_attack_steps <= 0 and world.grid.line_of_sight(enemy.pos, target):
		_begin_thrust(enemy, world)
		return
	if dist > thrust_range * 0.6:
		var before := enemy.pos
		var spd := enemy.speed * enemy.speed_mult()
		var moved := AIKit.chase_step(enemy, world, target, enemy.speed, flow_steps > 0)
		if flow_steps > 0:
			flow_steps -= 1
		elif spd > 0.0 and before.distance_to(enemy.pos) < spd * World.DT * 0.25:
			flow_steps = STUCK_FLOW_STEPS
		enemy.anim = "walk" if moved != Vector2.ZERO else "idle"
	else:
		enemy.vel = Vector2.ZERO
		enemy.anim = "idle"
	enemy.facing = shield_dir


func _begin_thrust(enemy: Enemy, world: World) -> void:
	mode = Mode.DAM
	timer = 0
	pinched = false
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	var to_p := world.player.pos - enemy.pos
	thrust_dir = to_p.normalized() if to_p.length_squared() > 0.0001 else shield_dir
	shield_dir = thrust_dir
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "gio_giao"})
	world.add_telegraph(Telegraph.line(enemy.pos, thrust_dir, spear_length(enemy), thrust_width, (float(thrust_windup) + 0.5) * World.DT,
		enemy.uid, thrust_damage))


func _tick_thrust(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	timer += 1
	if not pinched:
		enemy.anim = "windup"
		if timer >= thrust_windup:
			pinched = true
			timer = 0
			enemy.anim = "attack"
			world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "dam_giao"})
			if spear_hits(enemy, world.player.pos, float(world.player.stats.get("hb_bullet", 4.0))):
				world.damage_player(thrust_damage, "cham:" + enemy.kind, enemy.pos + thrust_dir * spear_length(enemy), enemy.uid, "dam_giao")
		return
	enemy.anim = "attack"
	if timer >= PINCH_ANIM_STEPS:
		mode = Mode.BO
		pinched = false
		timer = 0
		thrust_cd = thrust_rest
		guard_down = guard_down_total
		enemy.anim = "idle"


## Người chơi (tâm `pp`, hitbox `hb`) có nằm trong vạch giáo đã khóa không — cùng hình học với vạch báo trước.
func spear_hits(enemy: Enemy, pp: Vector2, hb: float) -> bool:
	var a := enemy.pos
	var b := enemy.pos + thrust_dir * spear_length(enemy)
	var ab := b - a
	var tt := clampf((pp - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
	return pp.distance_to(a + ab * tt) <= thrust_width * 0.5 + hb


func hash_parts() -> Array:
	if guard:
		return [mode, timer, tempo_acc, flow_steps, shield_dir, thrust_dir, thrust_cd, pinched, guard_down, recoil.hash_parts()]
	return [mode, timer, tempo_acc, fired, flow_steps, fan_side, muzzles, pinch_steps, pinch_cd, pinched, last_step]
