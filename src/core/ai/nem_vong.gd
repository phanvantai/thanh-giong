class_name LobAI
extends EnemyAI
## Kiểu AI `nem_vong` (docs/03 §2.3, 07 §8): quái đứng trên điểm cao `h` của sơ đồ ném vật rơi theo vòng — M4 **Khỉ Ném Quả**.
## Chỉ hiện ở sơ đồ có ≥ `can_diem_h` (3) điểm `h` (Spawner.allowed_kinds đọc khóa hàng `can_diem_h`).
##   NHAY — nhảy tới một điểm `h` (lần đầu: điểm gần nhất; sau mỗi `nem_moi_cho` lần ném: điểm khác rút bằng `world.rng.ai`), bay thẳng qua vật
##          cản ở `toc_nhay` px/s (vẫn bị đánh, không gây chạm) → CHO.
##   CHO  — ngồi trên điểm cao, hồi `chu_ky` (2,5 s, đếm theo `tempo_mult`) → NEM.
##   NEM  — **vòng đỏ** bán kính `ban_kinh` (16) px **tại chỗ người chơi** lúc ném, `bao_truoc` (0,9 s ≥ 0,45 s, 02 §5.1; Telegraph không soft,
##          vẽ trên quái); quả bay theo vòng cung (WorldView vẽ quả theo `throw_progress()`); hết giờ quả rơi: người chơi trong vòng mất
##          `dan` của hàng (22 × phòng × độ khó, id đòn "qua_roi"). Tinh Anh: thêm 1 quả, vòng thứ hai lệch `cach_qua_tinh_anh` px theo hướng
##          người chơi đang chạy (đứng yên: lệch ngang). → CHO (hoặc NHAY sau `nem_moi_cho` lần).
## Không có điểm `h` nào (sơ đồ lạ / kiểm thử): đứng tại chỗ ném như trên.
##
## tham_so_ai: chu_ky s · bao_truoc s · ban_kinh px · nem_moi_cho · toc_nhay px/s · hoi_dau [min, max] s · cach_qua_tinh_anh px ·
##   neo_ban, tam, khung.

enum Mode { NHAY, CHO, NEM }

const DEFAULTS := {
	"chu_ky": 2.5,
	"bao_truoc": 0.9,
	"ban_kinh": 16.0,
	"nem_moi_cho": 2,
	"toc_nhay": 100.0,
	"hoi_dau": [0.8, 1.6],
	"cach_qua_tinh_anh": 24.0,
}

var mode: int = Mode.CHO
var timer: int = 0
var tempo_acc: float = 0.0
var throws_here: int = 0
var jump_from: Vector2 = Vector2.ZERO
var jump_to: Vector2 = Vector2.ZERO
var jump_steps: int = 0
var jump_total: int = 1
var perch: Vector2i = Vector2i(-1, -1)
var targets: Array[Vector2] = []     # tâm các vòng quả đang rơi (NEM)
var throw_total: int = 54

var wait_steps: int = 150
var radius: float = 16.0
var per_perch: int = 2
var jump_speed: float = 100.0
var elite_gap: float = 24.0


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	throw_total = maxi(1, World.steps(float(p("bao_truoc"))))
	wait_steps = maxi(1, World.steps(float(p("chu_ky"))) - throw_total)
	radius = float(p("ban_kinh"))
	per_perch = maxi(1, int(p("nem_moi_cho")))
	jump_speed = maxf(1.0, float(p("toc_nhay")))
	elite_gap = float(p("cach_qua_tinh_anh"))
	throws_here = 0
	targets.clear()
	var first := _nearest_perch(enemy, world)
	timer = AIKit.random_steps(world.rng.ai, p("hoi_dau"), 1.2)
	if first.x >= 0 and Grid.cell_center(first).distance_to(enemy.pos) > 1.0:
		_begin_jump(enemy, first)
	else:
		perch = first
		mode = Mode.CHO
	enemy.anim = "idle"


func tick(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	match mode:
		Mode.NHAY:
			jump_steps += 1
			var k := clampf(float(jump_steps) / float(jump_total), 0.0, 1.0)
			var old := enemy.pos
			enemy.pos = jump_from.lerp(jump_to, k)
			enemy.vel = (enemy.pos - old) / World.DT
			enemy.anim = "walk"
			if absf(jump_to.x - jump_from.x) > 0.5:
				enemy.facing = Vector2(signf(jump_to.x - jump_from.x), 0.0)
			if jump_steps >= jump_total:
				mode = Mode.CHO
				enemy.contact_enabled = true
				enemy.flying = bool(enemy.row.get("bay", false))
				enemy.anim = "idle"
		Mode.CHO:
			_face_player(enemy, world)
			enemy.anim = "idle"
			var tk0 := AIKit.tempo_n(enemy, tempo_acc)
			tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
			timer -= tk0
			if timer <= 0:
				_begin_throw(enemy, world)
		Mode.NEM:
			_face_player(enemy, world)
			enemy.anim = "windup" if timer > throw_total - World.steps(0.3) else "attack"
			timer -= 1
			if timer <= 0:
				_land(enemy, world)


## Tiến độ quả đang bay 0..1 (view vẽ quả theo cung từ tay Khỉ tới vòng); -1 khi không ném.
func throw_progress() -> float:
	if mode != Mode.NEM:
		return -1.0
	return clampf(1.0 - float(timer) / float(throw_total), 0.0, 1.0)


func _begin_throw(enemy: Enemy, world: World) -> void:
	mode = Mode.NEM
	timer = throw_total
	targets.clear()
	var pp := world.player.pos
	targets.append(pp)
	if enemy.elite:
		var side := world.player.vel
		var d := side.normalized() if side.length_squared() > 1.0 else Vector2.RIGHT
		targets.append(pp + d * elite_gap)
	for at in targets:
		world.add_telegraph(Telegraph.ring(at, radius, (float(throw_total) + 0.5) * World.DT, enemy.uid, enemy.bullet_damage))
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "nem", "pos": pp})


func _land(enemy: Enemy, world: World) -> void:
	var pl := world.player
	var hb := float(pl.stats.get("hb_bullet", 4.0))
	for at in targets:
		if pl.state != Player.State.DEAD and AIKit.in_ring(pl.pos, hb, at, radius):
			world.damage_player(enemy.bullet_damage, "dan", at, enemy.uid, "qua_roi")
			break
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "qua_roi", "pos": targets[0] if not targets.is_empty() else enemy.pos})
	targets.clear()
	throws_here += 1
	timer = wait_steps
	mode = Mode.CHO
	if throws_here >= per_perch:
		var nxt := _other_perch(enemy, world)
		if nxt.x >= 0:
			_begin_jump(enemy, nxt)


func _begin_jump(enemy: Enemy, c: Vector2i) -> void:
	perch = c
	throws_here = 0
	jump_from = enemy.pos
	jump_to = Grid.cell_center(c)
	jump_steps = 0
	jump_total = maxi(1, World.steps(jump_from.distance_to(jump_to) / jump_speed))
	mode = Mode.NHAY
	enemy.contact_enabled = false
	enemy.flying = true   # nhảy qua vật cản (va tường không áp — pos đặt thẳng theo cung)


func _nearest_perch(enemy: Enemy, world: World) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for c in world.grid.spawn_high:
		var d := Grid.cell_center(c).distance_squared_to(enemy.pos)
		if d < best_d:
			best_d = d
			best = c
	return best


## Điểm cao khác chỗ đang ngồi, không có quái khác ngồi (cách ≥ 12 px); rút đều bằng `world.rng.ai`. Không có → (-1, -1).
func _other_perch(enemy: Enemy, world: World) -> Vector2i:
	var cand: Array[Vector2i] = []
	for c in world.grid.spawn_high:
		if c == perch:
			continue
		var at := Grid.cell_center(c)
		var taken := false
		for o in world.enemies:
			if o != enemy and o.alive and o.pos.distance_to(at) < 12.0:
				taken = true
				break
		if not taken:
			cand.append(c)
	if cand.is_empty():
		return Vector2i(-1, -1)
	return cand[world.rng.ai.randi_range(0, cand.size() - 1)]


func _face_player(enemy: Enemy, world: World) -> void:
	var to_p := world.player.pos - enemy.pos
	if absf(to_p.x) > 0.5:
		enemy.facing = Vector2(signf(to_p.x), 0.0)


func hash_parts() -> Array:
	return [mode, timer, tempo_acc, throws_here, jump_from, jump_to, jump_steps, jump_total, perch, targets]
