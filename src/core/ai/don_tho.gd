class_name AmbushAI
extends EnemyAI
## Kiểu AI `don_tho` (docs/03 §2, 07 §8): quái biến mất rồi hiện ra chỗ khác.
## M3 — `kieu = "dich_chuyen"`: **Ma Trơi** (03 §2.2). Đứng yên (`toc` 0), mỗi `chu_ky` (3 s) một vòng:
##   HIEN  — đứng yên, bị đánh được; hết hồi (đếm theo `tempo_mult`) → MO.
##   MO    — **mờ đi** `mo_di` (0,5 s): `anim = "windup"`, vẫn bị đánh / chạm được (đọc được: "nó sắp đi") → AN.
##   AN    — **vòng xanh báo chỗ mới** `bao_truoc` (0,5 s): quái đã dời tới chỗ mới nhưng `targetable = false`, không chạm, `anim = "an"`
##           (view không vẽ thân, chỉ vòng — Telegraph.ring soft, sát thương 0) → hiện ra, **bắn quạt** `so_vien` (3) viên ±`goc_quat` (15°)
##           `toc_dan` (100) px/s về phía người chơi (Tinh Anh +1 viên quạt, 02 §8) → HIEN (hồi = chu_ky − mo_di − bao_truoc).
##   Đạn 12 ≤ 15: báo trước không bắt buộc (02 §5.1); vòng xanh 0,5 s là báo trước của chỗ bắn.
## Chọn chỗ mới (luồng `world.rng.ai`, một `randi_range`): ô sàn trơn (`.`; không gai, nước, vật), thân đứng vừa, cách người chơi trong
## `khoang_cach` [gần, xa] px **và có đường bắn tới người chơi**, cách quái khác ≥ `cach_quai` px, khác ô hiện tại. Không có ô nào →
## nới dần: bỏ dải khoảng cách (giữ ≥ 48 px + đường bắn) → bỏ đường bắn → đứng yên tại chỗ.
## M4 — `kieu = "chui_dat"`: **Rễ Quỷ** (03 §2.3, story 006). Đứng yên (`toc` 0), vòng lặp:
##   HIEN  — đứng trên mặt `tren_mat` (2 s), bị đánh / chạm được; sau `ban_sau` (1 s) bắn **1 viên** `toc_dan` (90) px/s về người chơi
##           (`dan` của hàng, id "ban"; Tinh Anh +1 viên quạt) → MO.
##   MO    — **chui xuống** `chui` (1 s): `anim = "windup"` (view mờ dần), vẫn bị đánh → AN.
##   AN    — ẩn (`targetable = false`, không chạm, `anim = "an"`), dời tới **dưới chân người chơi** (tâm người chơi lúc bắt đầu ẩn; ô không đứng
##           vừa thì ô sàn gần nhất) + **vòng đỏ** bán kính `ban_kinh_troi` (12) px `bao_truoc` (0,7 s ≥ 0,45 s, 02 §5.1; Telegraph không soft,
##           vẽ trên quái) → **trồi lên**: người chơi trong vòng mất `st_troi` (25 × phòng × độ khó, id "troi_len") → HIEN.
##           Cú trồi là MỘT đòn: người chơi còn trong vòng `ban_kinh_troi` lúc trồi thì Rễ Quỷ **không chạm thân** tới khi người chơi ra
##           khỏi vòng (hoặc nó chui lại) — chơi thử B 29/10 lỗi 2: đứng yên tự đánh (tư thế gốc) trên chỗ trồi bị cắn chạm 12 mỗi lần hết
##           bất tử, 7 nhát / 6 s, màn THUA ghi "chạm thân" thay vì "trồi lên".
##   Nhịp chung theo `tempo_mult` ở HIEN (Chậm/Choáng kéo dài); chui / vòng đỏ theo bước thật (khớp vạch).
##
## tham_so_ai: kieu · chu_ky s · mo_di s · bao_truoc s · ban_kinh_bao px · so_vien · goc_quat độ · toc_dan px/s · ban_kinh_dan px ·
##   loai_dan · khoang_cach [gần, xa] px · cach_quai px · hoi_dau [min, max] s · neo_ban, tam, khung.
##   chui_dat: tren_mat s · ban_sau s · chui s · bao_truoc s · ban_kinh_troi px · st_troi · toc_dan · ban_kinh_dan · loai_dan · hoi_dau.

enum Mode { HIEN, MO, AN }

const MIN_PLAYER_GAP := 48.0     # nới lọc: vẫn không hiện sát người chơi (như điểm hiện, 07 §6)

const DEFAULTS := {
	"kieu": "dich_chuyen",
	"chu_ky": 3.0,
	"mo_di": 0.5,
	"bao_truoc": 0.5,
	"ban_kinh_bao": 10.0,
	"so_vien": 3,
	"goc_quat": 15.0,
	"toc_dan": 100.0,
	"ban_kinh_dan": 3.0,
	"loai_dan": 1,
	"khoang_cach": [64.0, 128.0],
	"cach_quai": 20.0,
	"hoi_dau": [1.0, 2.0],
	"tre_ban_tinh_anh": 0.0,
	# chui_dat (Rễ Quỷ, M4)
	"tren_mat": 2.0,
	"ban_sau": 1.0,
	"chui": 1.0,
	"ban_kinh_troi": 12.0,
	"st_troi": 25.0,
}

var mode: int = Mode.HIEN
var timer: int = 0
var tempo_acc: float = 0.0
var fan_side: int = 1
var dest: Vector2 = Vector2.ZERO
## Story 007 (chơi thử chương 2 lượt 2 A lỗi 5: bot chết 2/2 lượt vì Ma Trơi Tinh Anh bắn quạt ngay lúc vừa hiện): Tinh Anh hiện thân,
## nhắm được, rồi mới bắn sau `tre_ban_tinh_anh` giây (0 = bắn ngay như quái thường). Bước còn chờ (0 = không chờ).
var shot_wait: int = 0

var fade_steps: int = 30
var warn_steps: int = 30
var visible_steps: int = 120
var ring_radius: float = 10.0
var fan: int = 3
var fan_spacing: float = 15.0
var bullet_speed: float = 100.0
var bullet_radius: float = 3.0
var bullet_kind: int = 1
var near: float = 64.0
var far: float = 128.0
var enemy_gap: float = 20.0
# chui_dat (Rễ Quỷ)
var burrow: bool = false
var shot_at: int = 60            # HIEN: bắn khi `timer` còn ngần này bước (tren_mat − ban_sau)
var shot_done: bool = false
var emerge_radius: float = 12.0
var emerge_damage: float = 25.0
var contact_hold: bool = false   # vừa trồi dưới người chơi: tắt chạm thân tới khi người chơi ra khỏi vòng trồi


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	if str(p("kieu")) == "chui_dat":
		_setup_burrow(enemy, world)
		return
	fade_steps = maxi(1, World.steps(float(p("mo_di"))))
	warn_steps = maxi(1, World.steps(float(p("bao_truoc"))))
	visible_steps = maxi(1, World.steps(float(p("chu_ky"))) - fade_steps - warn_steps)
	ring_radius = float(p("ban_kinh_bao"))
	fan = maxi(1, int(p("so_vien")))
	fan_spacing = float(p("goc_quat"))
	bullet_speed = float(p("toc_dan"))
	bullet_radius = float(p("ban_kinh_dan"))
	bullet_kind = int(p("loai_dan"))
	var band: Array = p("khoang_cach")
	near = float(band[0])
	far = float(band[1])
	enemy_gap = float(p("cach_quai"))
	mode = Mode.HIEN
	timer = AIKit.random_steps(world.rng.ai, p("hoi_dau"), 1.5)
	fan_side = 1 if world.rng.ai.randi_range(0, 1) == 0 else -1
	enemy.anim = "idle"


func tick(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	if burrow:
		_tick_burrow(enemy, world)
		return
	match mode:
		Mode.HIEN:
			if shot_wait > 0:
				shot_wait -= 1
				enemy.anim = "attack"
				_face_player(enemy, world)
				if shot_wait == 0:
					_shoot(enemy, world)
				return
			var tk0 := AIKit.tempo_n(enemy, tempo_acc)
			tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
			timer -= tk0
			enemy.anim = "idle"
			_face_player(enemy, world)
			if timer <= 0:
				mode = Mode.MO
				timer = fade_steps
				enemy.anim = "windup"
				world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "mo_di"})
		Mode.MO:
			enemy.anim = "windup"
			timer -= 1
			if timer <= 0:
				_vanish(enemy, world)
		Mode.AN:
			enemy.anim = "an"
			timer -= 1
			if timer <= 0:
				_appear(enemy, world)


## Đang ẩn (không bị chọn, không chạm) — bot / test đọc.
func is_hidden() -> bool:
	return mode == Mode.AN


func _vanish(enemy: Enemy, world: World) -> void:
	mode = Mode.AN
	timer = warn_steps
	dest = pick_spot(enemy, world)
	enemy.pos = dest
	enemy.targetable = false
	enemy.contact_enabled = false
	enemy.anim = "an"
	var t := Telegraph.ring(dest, ring_radius, (float(warn_steps) + 0.5) * World.DT, enemy.uid, 0.0)
	t.soft = true
	world.add_telegraph(t)
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "an", "pos": dest})


func _appear(enemy: Enemy, world: World) -> void:
	mode = Mode.HIEN
	timer = visible_steps
	enemy.targetable = true
	enemy.contact_enabled = true
	enemy.anim = "attack"
	_face_player(enemy, world)
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "hien"})
	var wait := World.steps(float(p("tre_ban_tinh_anh"))) if enemy.elite else 0
	if wait > 0:
		shot_wait = wait
		return
	_shoot(enemy, world)


func _shoot(enemy: Enemy, world: World) -> void:
	# 1.2 (docs/11 §3, Mối Đất): hàng có `dan` null → chỉ trồi lên, không bắn (Ma Trơi / Rễ Quỷ đều có `dan` nên băm cũ không đổi).
	if enemy.bullet_damage <= 0.0:
		return
	var facing_left := world.player.pos.x < enemy.pos.x
	var muzzle := AIKit.muzzle_point(enemy, world, params, facing_left)
	var d := world.player.pos - muzzle
	var dir := d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	var spd := world.enemy_bullet_speed(bullet_speed, enemy.boss)
	for dv in AIKit.fan_dirs(dir, fan + AIKit.elite_extra_fan(enemy, world), fan_spacing, fan_side):
		world.spawn_enemy_bullet(muzzle, dv * spd, bullet_radius, enemy.bullet_damage, bullet_kind, 0, enemy.uid, "ban")
	fan_side = -fan_side


func _face_player(enemy: Enemy, world: World) -> void:
	var to_p := world.player.pos - enemy.pos
	if absf(to_p.x) > 0.5:
		enemy.facing = Vector2(signf(to_p.x), 0.0)


## Chỗ hiện ra kế tiếp (xem đầu file). Một lần rút `world.rng.ai` khi có ứng viên; không có thì giữ chỗ cũ (không rút).
func pick_spot(enemy: Enemy, world: World) -> Vector2:
	var g := world.grid
	var pp := world.player.pos
	var here := Grid.cell_of(enemy.pos)
	var tiers: Array[Array] = [[], [], []]
	for y in range(1, Grid.H - 1):
		for x in range(1, Grid.W - 1):
			var c := Vector2i(x, y)
			if c == here or g.tile(c) != Grid.FLOOR:
				continue
			var at := Grid.cell_center(c)
			if g.circle_blocked(at, enemy.radius, false):
				continue
			var dpl := at.distance_to(pp)
			if dpl < MIN_PLAYER_GAP or _crowded(enemy, world, at):
				continue
			var los := g.line_of_sight(at, pp)
			if los and dpl >= near and dpl <= far:
				tiers[0].append(at)
			elif los:
				tiers[1].append(at)
			else:
				tiers[2].append(at)
	for list: Array in tiers:
		if not list.is_empty():
			return list[world.rng.ai.randi_range(0, list.size() - 1)]
	return enemy.pos


func _crowded(enemy: Enemy, world: World, at: Vector2) -> bool:
	for o in world.enemies:
		if o == enemy or not o.alive or o.boss:
			continue
		if o.pos.distance_to(at) < enemy_gap:
			return true
	return false


func hash_parts() -> Array:
	if burrow:
		return [mode, timer, tempo_acc, fan_side, dest, shot_done, contact_hold]
	return [mode, timer, tempo_acc, fan_side, dest, shot_wait]


# ---------------------------------------------------------------- chui_dat (Rễ Quỷ, M4)

func _setup_burrow(enemy: Enemy, world: World) -> void:
	burrow = true
	var dflt := {"tren_mat": 2.0, "ban_sau": 1.0, "chui": 1.0, "bao_truoc": 0.7, "ban_kinh_troi": 12.0, "st_troi": 25.0}
	var up := maxi(2, World.steps(float(params.get("tren_mat", dflt["tren_mat"]))))
	visible_steps = up
	shot_at = clampi(up - World.steps(float(params.get("ban_sau", dflt["ban_sau"]))), 1, up - 1)
	fade_steps = maxi(1, World.steps(float(params.get("chui", dflt["chui"]))))   # view: mờ dần suốt lúc chui (_fade_alpha)
	warn_steps = maxi(1, World.steps(float(params.get("bao_truoc", dflt["bao_truoc"]))))
	emerge_radius = float(params.get("ban_kinh_troi", dflt["ban_kinh_troi"]))
	var row_cham := float(enemy.row.get("cham", 0))
	emerge_damage = float(params.get("st_troi", dflt["st_troi"])) * (enemy.contact_damage / row_cham if row_cham > 0.0 else 1.0)
	fan = 1
	fan_spacing = float(p("goc_quat"))
	bullet_speed = float(params.get("toc_dan", 90.0))
	bullet_radius = float(p("ban_kinh_dan"))
	bullet_kind = int(params.get("loai_dan", 0))
	mode = Mode.HIEN
	# Hiện lần đầu: đứng trên mặt một quãng ngẫu nhiên (`hoi_dau`) rồi mới bắn / chui — nhiều Rễ Quỷ không cùng nhịp.
	timer = mini(up, AIKit.random_steps(world.rng.ai, p("hoi_dau"), 1.0) + shot_at)
	shot_done = false
	fan_side = 1 if world.rng.ai.randi_range(0, 1) == 0 else -1
	enemy.anim = "idle"


func _tick_burrow(enemy: Enemy, world: World) -> void:
	if contact_hold and not _player_in_emerge_ring(enemy, world):
		contact_hold = false
		enemy.contact_enabled = true
	match mode:
		Mode.HIEN:
			if shot_wait > 0:
				shot_wait -= 1
				enemy.anim = "attack"
				_face_player(enemy, world)
				if shot_wait == 0:
					_shoot(enemy, world)
				return
			var tk0 := AIKit.tempo_n(enemy, tempo_acc)
			tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
			timer -= tk0
			_face_player(enemy, world)
			enemy.anim = "idle"
			if not shot_done and timer <= shot_at:
				shot_done = true
				_burrow_shot(enemy, world)
			if timer <= 0:
				mode = Mode.MO
				timer = fade_steps
				enemy.anim = "windup"
				world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "chui"})
		Mode.MO:
			enemy.anim = "windup"
			timer -= 1
			if timer <= 0:
				_burrow_hide(enemy, world)
		Mode.AN:
			enemy.anim = "an"
			timer -= 1
			if timer <= 0:
				_burrow_emerge(enemy, world)


func _burrow_shot(enemy: Enemy, world: World) -> void:
	if enemy.bullet_damage <= 0.0:   # 1.2 Mối Đất (`dan` null): chỉ trồi lên, không bắn
		return
	enemy.anim = "attack"
	var facing_left := world.player.pos.x < enemy.pos.x
	var muzzle := AIKit.muzzle_point(enemy, world, params, facing_left)
	var d := world.player.pos - muzzle
	var dir := d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	var spd := world.enemy_bullet_speed(bullet_speed, enemy.boss)
	for dv in AIKit.fan_dirs(dir, fan + AIKit.elite_extra_fan(enemy, world), fan_spacing, fan_side):
		world.spawn_enemy_bullet(muzzle, dv * spd, bullet_radius, enemy.bullet_damage, bullet_kind, 0, enemy.uid, "ban")
	fan_side = -fan_side


## Người chơi (vòng trúng đạn `hb_bullet`) còn trong vòng trồi `ban_kinh_troi` quanh Rễ Quỷ.
func _player_in_emerge_ring(enemy: Enemy, world: World) -> bool:
	var pl := world.player
	return AIKit.in_ring(pl.pos, float(pl.stats.get("hb_bullet", 4.0)), enemy.pos, emerge_radius)


## Chỗ trồi: tâm người chơi nếu thân Rễ Quỷ đứng vừa (ô đi bộ được), không thì tâm ô đi bộ được gần nhất trong 2 ô; không có thì chỗ cũ.
func burrow_spot(enemy: Enemy, world: World) -> Vector2:
	var g := world.grid
	var pp := world.player.pos
	if not g.circle_blocked(pp, enemy.radius, false):
		return pp
	var best := enemy.pos
	var best_d := INF
	var pc := Grid.cell_of(pp)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var at := Grid.cell_center(pc + Vector2i(dx, dy))
			if g.circle_blocked(at, enemy.radius, false):
				continue
			var dd := at.distance_squared_to(pp)
			if dd < best_d:
				best_d = dd
				best = at
	return best


func _burrow_hide(enemy: Enemy, world: World) -> void:
	mode = Mode.AN
	timer = warn_steps
	dest = burrow_spot(enemy, world)
	enemy.pos = dest
	enemy.targetable = false
	enemy.contact_enabled = false
	contact_hold = false
	enemy.anim = "an"
	world.add_telegraph(Telegraph.ring(dest, emerge_radius, (float(warn_steps) + 0.5) * World.DT, enemy.uid, emerge_damage))
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "nut_dat", "pos": dest})


func _burrow_emerge(enemy: Enemy, world: World) -> void:
	mode = Mode.HIEN
	timer = visible_steps
	shot_done = false
	enemy.targetable = true
	enemy.anim = "attack"
	_face_player(enemy, world)
	var under := _player_in_emerge_ring(enemy, world)
	contact_hold = under
	enemy.contact_enabled = not under
	if under and world.player.state != Player.State.DEAD:
		world.damage_player(emerge_damage, "cham:" + enemy.kind, enemy.pos, enemy.uid, "troi_len")
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "troi_len", "pos": enemy.pos})
