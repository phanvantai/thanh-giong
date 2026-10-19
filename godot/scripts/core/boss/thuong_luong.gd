class_name ThuongLuongAI
extends BossBase
## Trùm phụ chương 1 — Thuồng Luồng (docs/03 §3.2, §6; dữ liệu `data/trum/thuong_luong.json`). *Sáng tạo của game*.
## Ghép mảnh (Chain.from_parts `manh`): đầu (chính, ×1, chạm 12) + 7 đốt + đuôi (×0,5, chạm 8). Thân ở trong hồ `~` của `c1_phu`
## (hồ cột 5–10, hàng 8–17): bơi theo **vòng mép hồ** = hình chữ nhật nối tâm các ô `~` sát bờ, lệch ra phía bờ `RING_OUT` (6 px) →
## cách mép nước 2 px (x 82–174, y 130–286, chu vi 496 px), chiều kim đồng hồ. Người chơi chỉ chạm thân khi đứng sát mép (03 §6): tâm người
## chơi cách mép nước ≥ `hb_tuong` 5 → cách vòng ≥ 7 px; chạm cần ≤ hb mảnh + `hb_dan` 4 (đầu 13, đốt 10, đuôi 9) → đứng sát bờ là chạm được
## cả đầu lẫn đốt, lùi ra ≥ 4–7 px là thoát. Không pha (`nguong_pha` rỗng), không gầm, không húc.
## Khi đầu ở trên vòng và không lặn, **mọi mảnh nằm trên ô `~`** (sau đòn B dựng lại chuỗi theo vòng trước khi bật hitbox).
## Vị trí trùm đặt thẳng (`enemy.pos`), không qua `Enemy.move`: ô hồ là `DEEP` chặn quái đi bộ. Lúc lặn đi bằng `Grid.move_circle`
## kiểu bay (đá `#` chặn, nước/bờ không) theo đường tìm được (AIKit.chase_dir) → không kẹt sau 4 tảng đá góc phòng.
##
## Chu kỳ A → B → A → C, nghỉ `nghi_giua_don` (1,0 s) giữa các đòn. Ác Mộng: A → B → D → A → C (`ac_mong_them`).
##   A "boi_vong" — bơi quanh mép hồ `thoi_gian` (3 s) ở `di_chuyen.toc_boi`; đuôi thả 1 viên về phía người chơi mỗi `nhip` (0,5 s),
##     60 px/s, 10. Không báo trước (≤ 15, 02 §5.1).
##   B "lan_troi" — lặn (`targetable = false`, mọi đốt tắt hitbox/chạm, `enemy_action "lan"`); bóng (`enemy.pos`) đuổi **tới chỗ người
##     chơi** trong `bong − bao_truoc` (0,4 s): mỗi bước tốc = quãng còn lại / thời gian còn lại × 1,5, kẹp [`toc_bong` 260,
##     `toc_bong_toi_da` 900] px/s → đứng ở góc phòng xa hồ nhất (~140 px thẳng, ~210 px vòng qua đá góc) bóng vẫn tới dưới chân;
##     rồi **đứng yên** + vòng đỏ bán kính `ban_kinh` (20) `bao_truoc` (0,6 s) → trồi (`enemy_action "troi"`): người chơi trong vòng nhận `st` (20) + vòng `so_vien` (10) viên `toc_dan` (90)
##     `st_vien` (10). Né: thấy vòng thì chạy ra ≥ 25 px (0,35 s ở 72 px/s). Nổi `noi` (0,6 s, cơ hội đánh đầu): chỉ đầu + mảnh còn trên ô
##     `~` bật hitbox/chạm (thân không chạm/không bị ngắm trên bờ). Lặn lại, bóng về điểm mép hồ gần nhất (`di_chuyen.toc_ve`), chuỗi xếp
##     lại dọc vòng sau đầu, trồi ở mép.
##   C "quay_duoi" — lướt theo mép (`toc_luot`, tối đa `luot_toi_da` s) cho **đuôi** tới chỗ mép gần người chơi nhất; quạt đỏ `goc` (90°)
##     bán kính `ban_kinh` (64) từ đuôi hướng về người chơi `bao_truoc` (0,7 s) → quét (`enemy_action "quay_duoi"`) `st` (22).
##   D "phun_nuoc" (Ác Mộng) — `so_tia` (3) vạch đỏ từ đầu, xòe `goc_tia` (20°), `bao_truoc` (0,6 s) → mỗi tia `vien_moi_tia` (5) viên nối
##     nhau (cách `cach_vien` 0,08 s) `toc_dan` 140 px/s, 12 (`enemy_action "phun"`).
## Mọi báo trước không soft; vòng/quạt/vạch hết giờ đúng bước đòn đánh xuống (âm thanh E khớp theo đó).
## id đòn trong `player_hit.attack` / đạn: `ten` của đòn (boi_vong, lan_troi, quay_duoi, phun_nuoc); chạm thân: "cham".

enum Stage { NONE, LAN, VONG, NOI, VE, LUOT, QUAT, QUET, VACH, PHUN, BOI }

const RING_FALLBACK_HALF := Vector2(40.0, 56.0)
const BONG_DU := 1.5     # hệ số dư tốc bóng đòn B (đường vòng qua đá góc phòng)
const RING_OUT := 6.0   # px: vòng lệch từ tâm ô `~` sát bờ ra phía bờ (= TILE/2 − 2: còn cách mép nước 2 px, vẫn trong ô `~`)

# Hình học (tính trong setup từ lưới — hàm thuần của sơ đồ, không cần băm)
var ring_min: Vector2 = Vector2(82, 130)
var ring_max: Vector2 = Vector2(174, 286)
var perim: float = 496.0
var chain_len: float = 75.0

# Tham số
var swim_speed: float = 80.0
var return_speed: float = 200.0
var return_cap: int = 180

# Trạng thái (băm qua _hash_extra)
var s: float = 0.0                # vị trí trên vòng mép hồ (px theo chu vi, chiều kim đồng hồ từ góc trên trái)
var home: bool = false            # đầu đang ở trên vòng
var submerged: bool = false
var stage: int = Stage.NONE
var stage_steps: int = 0
var stage_len: int = 0
var aim: Vector2 = Vector2.DOWN
var apex: Vector2 = Vector2.ZERO
var target_s: float = 0.0
var shots: int = 0
var jet_dirs: PackedVector2Array = PackedVector2Array()


func _setup_boss(enemy: Enemy, world: World) -> void:
	var mv: Dictionary = params.get("di_chuyen", {}) if params.get("di_chuyen") is Dictionary else {}
	swim_speed = float(mv.get("toc_boi", params.get("toc", 80.0)))
	return_speed = float(mv.get("toc_ve", 200.0))
	return_cap = World.steps(float(mv.get("ve_toi_da", 3.0)))
	enemy.chain = Chain.from_parts(params.get("manh", []), enemy.pos, Vector2.DOWN, Spawner.boss_damage_scale(world))
	chain_len = enemy.chain.total_length()
	_compute_ring(enemy, world.grid)
	s = _ring_nearest(enemy.pos)
	home = enemy.pos.distance_to(_ring_point(s)) < 0.5
	submerged = false
	enemy.anim = "idle"


## Vòng mép hồ = hộp bao tâm các ô DEEP (hồ của c1_phu) nới ra `RING_OUT`. Không có hồ (sơ đồ dự phòng) → hộp quanh điểm hiện, kẹp trong phòng.
func _compute_ring(enemy: Enemy, grid: Grid) -> void:
	var lo := Vector2i(Grid.W, Grid.H)
	var hi := Vector2i(-1, -1)
	for y in Grid.H:
		for x in Grid.W:
			if grid.tile(Vector2i(x, y)) == Grid.DEEP:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	if hi.x >= lo.x + 1 and hi.y >= lo.y + 1:
		ring_min = Grid.cell_center(lo) - Vector2(RING_OUT, RING_OUT)
		ring_max = Grid.cell_center(hi) + Vector2(RING_OUT, RING_OUT)
	else:
		var room_lo := Vector2(Grid.TILE * 1.5, Grid.TILE * 1.5)
		var room_hi := Vector2(Grid.W * Grid.TILE - Grid.TILE * 1.5, Grid.H * Grid.TILE - Grid.TILE * 1.5)
		ring_min = (enemy.pos - RING_FALLBACK_HALF).clamp(room_lo, room_hi)
		ring_max = (enemy.pos + RING_FALLBACK_HALF).clamp(room_lo, room_hi)
	perim = 2.0 * ((ring_max.x - ring_min.x) + (ring_max.y - ring_min.y))


func _ring_point(arc: float) -> Vector2:
	var w := ring_max.x - ring_min.x
	var h := ring_max.y - ring_min.y
	var a := fposmod(arc, perim)
	if a < w:
		return Vector2(ring_min.x + a, ring_min.y)
	a -= w
	if a < h:
		return Vector2(ring_max.x, ring_min.y + a)
	a -= h
	if a < w:
		return Vector2(ring_max.x - a, ring_max.y)
	a -= w
	return Vector2(ring_min.x, ring_max.y - a)


## Vị trí trên vòng gần điểm p nhất.
func _ring_nearest(p: Vector2) -> float:
	var w := ring_max.x - ring_min.x
	var h := ring_max.y - ring_min.y
	var q := p.clamp(ring_min, ring_max)
	# Điểm trong hộp: chiếu ra cạnh gần nhất.
	var dl := q.x - ring_min.x
	var dr := ring_max.x - q.x
	var dt := q.y - ring_min.y
	var db := ring_max.y - q.y
	var m := minf(minf(dl, dr), minf(dt, db))
	if m == dt:
		return q.x - ring_min.x
	if m == dr:
		return w + (q.y - ring_min.y)
	if m == db:
		return w + h + (ring_max.x - q.x)
	return 2.0 * w + h + (ring_max.y - q.y)


## Bơi một bước theo vòng (chiều kim đồng hồ) quãng `ds` px.
func _swim(enemy: Enemy, ds: float) -> void:
	var old := enemy.pos
	s = fposmod(s + ds, perim)
	enemy.pos = _ring_point(s)
	enemy.vel = (enemy.pos - old) / World.DT
	if (enemy.pos - old).length_squared() > 0.0001:
		enemy.facing = (enemy.pos - old).normalized()


## Đi tới `target` (lặn / vào vòng): đường tìm được kiểu bay (qua nước và bờ, đá chặn). Trả true khi tới.
func _travel(enemy: Enemy, world: World, target: Vector2, px_per_s: float) -> bool:
	var d := target - enemy.pos
	var stepd := px_per_s * enemy.speed_mult() * World.DT
	var old := enemy.pos
	if d.length() <= maxf(stepd, 0.01):
		enemy.pos = target
	elif stepd > 0.0:
		var dirv := AIKit.chase_dir(world.grid, enemy.pos, target, true, false, enemy.radius)
		if dirv == Vector2.ZERO:
			dirv = d.normalized()
		enemy.pos = world.grid.move_circle(enemy.pos, dirv * stepd, enemy.radius, true)
	enemy.vel = (enemy.pos - old) / World.DT
	if (enemy.pos - old).length_squared() > 0.0001:
		enemy.facing = (enemy.pos - old).normalized()
	return enemy.pos.distance_to(target) < 0.5


func _set_submerged(enemy: Enemy, on: bool) -> void:
	submerged = on
	enemy.targetable = not on
	if enemy.chain != null:
		enemy.chain.set_all_enabled(not on)


## Xếp chuỗi dọc vòng mép hồ sau đầu (ngược chiều bơi): vết = các điểm vòng từ `s − (chain_len + 1)` tới `s`, kèm góc hộp ở giữa
## (đi đúng cạnh, không cắt chéo lên bờ). Mọi mảnh rơi vào ô `~`.
func _lay_on_ring(enemy: Enemy) -> void:
	if enemy.chain == null or enemy.chain.size() == 0:
		return
	var a0 := s - (chain_len + 1.0)
	var w := ring_max.x - ring_min.x
	var h := ring_max.y - ring_min.y
	var pts := PackedVector2Array([_ring_point(a0)])
	var base := floorf(a0 / perim) * perim
	for k in 3:
		for c: float in [0.0, w, w + h, 2.0 * w + h]:
			var cu := base + perim * float(k) + c
			if cu > a0 + 0.001 and cu < s - 0.001:
				pts.append(_ring_point(cu))
	pts.append(_ring_point(s))
	enemy.chain.trail = pts
	enemy.chain.move_head(enemy.pos)


## Trồi giữa bờ (đòn B): đầu bật hitbox/chạm; các mảnh khác chỉ bật nếu đang trên ô `~` (03 §6: thân trên bờ không chạm, không bị ngắm).
func _surface_head(enemy: Enemy, world: World) -> void:
	_set_submerged(enemy, false)
	if enemy.chain == null:
		return
	for i in enemy.chain.size():
		var wet := world.grid.tile(Grid.cell_of(enemy.chain.pos[i])) == Grid.DEEP
		enemy.chain.enabled[i] = 1 if (i == enemy.chain.main_index or wet) else 0


func _ready_for_next(_enemy: Enemy, _world: World) -> bool:
	return home and not submerged


## Nghỉ giữa đòn: nằm yên trên vòng; chưa ở vòng (lúc vào trận) thì bơi ra mép gần nhất.
func _tick_rest(enemy: Enemy, world: World) -> void:
	if not home:
		var tgt := _ring_point(_ring_nearest(enemy.pos))
		if _travel(enemy, world, tgt, swim_speed):
			s = _ring_nearest(enemy.pos)
			enemy.pos = _ring_point(s)
			home = true
		enemy.anim = "walk"
		return
	enemy.vel = Vector2.ZERO
	enemy.anim = "idle"


func _name(id: String) -> String:
	return str(don(id).get("ten", id))


func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage_steps = 0
	shots = 0
	match id:
		"A":
			stage = Stage.BOI
			stage_len = maxi(1, steps_of(id, "thoi_gian", 3.0))
			enemy.anim = "walk"
		"B":
			_set_submerged(enemy, true)
			home = false
			action(enemy, world, "lan")
			stage = Stage.LAN
			stage_len = maxi(1, steps_of(id, "bong", 1.0) - steps_of(id, "bao_truoc", 0.6))
			enemy.anim = "idle"
		"C":
			stage = Stage.LUOT
			stage_len = maxi(1, steps_of(id, "luot_toi_da", 1.2))
			target_s = fposmod(_ring_nearest(world.player.pos) + chain_len, perim)
			enemy.anim = "walk"
		"D":
			_begin_jets(enemy, world, id)
		_:
			stage = Stage.NONE
			stage_len = 1


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match stage:
		Stage.BOI:
			_swim(enemy, swim_speed * enemy.speed_mult() * World.DT)
			var every := maxi(1, steps_of(id, "nhip", 0.5))
			if stage_steps % every == 0:
				_tail_drop(enemy, world, id)
			return stage_steps >= stage_len
		Stage.LAN:
			# Tốc bóng đủ để tới chỗ người chơi trước lúc vòng đỏ hiện: quãng thẳng còn lại / thời gian còn lại × BONG_DU (đường vòng qua đá
			# dài hơn đường thẳng), kẹp [toc_bong, toc_bong_toi_da]. Tới sớm thì bám theo người chơi (travel chốt khi trong một bước).
			var left := maxi(1, stage_len - stage_steps + 1)
			var need := enemy.pos.distance_to(world.player.pos) / (float(left) * World.DT) * BONG_DU
			_travel(enemy, world, world.player.pos, clampf(need, num(id, "toc_bong", 260.0), num(id, "toc_bong_toi_da", 900.0)))
			if stage_steps >= stage_len:
				_begin_ring(enemy, world, id)
			return false
		Stage.VONG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				_emerge(enemy, world, id)
			return false
		Stage.NOI:
			enemy.vel = Vector2.ZERO
			enemy.anim = "attack" if stage_steps < 12 else "idle"
			if stage_steps >= stage_len:
				_set_submerged(enemy, true)
				action(enemy, world, "lan")
				stage = Stage.VE
				stage_steps = 0
				stage_len = return_cap
			return false
		Stage.VE:
			var tgt := _ring_point(_ring_nearest(enemy.pos))
			var arrived := _travel(enemy, world, tgt, return_speed)
			if not arrived and stage_steps >= stage_len:
				enemy.pos = tgt  # lưới an toàn: không về được trong `ve_toi_da` (không nên xảy ra) → đặt thẳng
				arrived = true
			if arrived:
				s = _ring_nearest(enemy.pos)
				enemy.pos = _ring_point(s)  # khớp đúng vòng (travel coi < 0,5 px là tới)
				home = true
				_lay_on_ring(enemy)  # thân còn vắt trên bờ theo vết lặn về → xếp lại dọc vòng trước khi bật hitbox
				_set_submerged(enemy, false)
				return true
			return false
		Stage.LUOT:
			# Tới chỗ (hoặc hết thời gian lướt) → bước sau mới mở quạt: chuỗi đã kéo theo đầu, đuôi đứng đúng chỗ quạt mọc.
			var remain := fposmod(target_s - s, perim)
			if remain <= 0.001 or stage_steps > stage_len:
				_begin_fan(enemy, world, id)
			else:
				_swim(enemy, minf(remain, num(id, "toc_luot", 160.0) * enemy.speed_mult() * World.DT))
			return false
		Stage.QUAT:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				var half := deg_to_rad(num(id, "goc", 90.0) * 0.5)
				action(enemy, world, "quay_duoi")
				strike_fan(enemy, world, apex, aim, half, num(id, "ban_kinh", 64.0), dmg(world, id), _name(id))
				enemy.anim = "attack"
				stage = Stage.QUET
				stage_steps = 0
				stage_len = 12
			return false
		Stage.QUET:
			return stage_steps >= stage_len
		Stage.VACH:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "phun")
				stage = Stage.PHUN
				stage_steps = 0
				shots = 0
				_fire_jets(enemy, world, id)
			return false
		Stage.PHUN:
			enemy.vel = Vector2.ZERO
			var gap := maxi(1, steps_of(id, "cach_vien", 0.08))
			if stage_steps % gap == 0:
				_fire_jets(enemy, world, id)
			return shots >= int(num(id, "vien_moi_tia", 5.0))
	return true


func _abort_attack(enemy: Enemy, _world: World, _id: String) -> void:
	# (Thuồng Luồng không có pha; để đúng hợp đồng BossBase khi dữ liệu thêm pha: nổi lên, về vòng ở lúc nghỉ.)
	if submerged:
		_set_submerged(enemy, false)
	home = enemy.pos.distance_to(_ring_point(_ring_nearest(enemy.pos))) < 0.5
	stage = Stage.NONE
	enemy.anim = "idle"
	enemy.vel = Vector2.ZERO


func _finish_attack(enemy: Enemy, _world: World, _id: String) -> void:
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"


# ---------------------------------------------------------------- A: đuôi thả đạn

func _tail_drop(enemy: Enemy, world: World, id: String) -> void:
	var tail := enemy.chain.pos[enemy.chain.size() - 1] if enemy.chain != null and enemy.chain.size() > 0 else enemy.pos
	var d := world.player.pos - tail
	if d.length_squared() < 0.0001:
		d = Vector2.DOWN
	shoot(enemy, world, tail, d, num(id, "toc_dan", 60.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id), int(num(id, "loai_dan", 1.0)), _name(id))
	shots += 1


# ---------------------------------------------------------------- B: lặn – trồi

func _begin_ring(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.VONG
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	world.add_telegraph(Telegraph.ring(enemy.pos, num(id, "ban_kinh", 20.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))


func _emerge(enemy: Enemy, world: World, id: String) -> void:
	_surface_head(enemy, world)
	action(enemy, world, "troi")
	enemy.anim = "attack"
	strike_ring(enemy, world, enemy.pos, num(id, "ban_kinh", 20.0), dmg(world, id), _name(id))
	var n := maxi(1, int(num(id, "so_vien", 10.0)))
	var a0 := (world.player.pos - enemy.pos).angle() + PI / float(n)  # khe giữa hai viên hướng về người chơi vừa né ra
	for i in n:
		shoot(enemy, world, enemy.pos, Vector2.RIGHT.rotated(a0 + TAU * float(i) / float(n)), num(id, "toc_dan", 90.0),
			num(id, "ban_kinh_dan", 4.0), dmg(world, id, "st_vien"), int(num(id, "loai_dan", 0.0)), _name(id))
	stage = Stage.NOI
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "noi", 0.6))


# ---------------------------------------------------------------- C: quẫy đuôi

func _begin_fan(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.QUAT
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.7))
	apex = enemy.chain.pos[enemy.chain.size() - 1] if enemy.chain != null and enemy.chain.size() > 0 else enemy.pos
	var d := world.player.pos - apex
	aim = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	var half := deg_to_rad(num(id, "goc", 90.0) * 0.5)
	world.add_telegraph(AIKit.fan_telegraph(apex, aim, half, num(id, "ban_kinh", 64.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))


# ---------------------------------------------------------------- D (Ác Mộng): phun 3 tia nước

func _begin_jets(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.VACH
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	var d := world.player.pos - enemy.pos
	var base := d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	jet_dirs = PackedVector2Array(AIKit.fan_dirs(base, maxi(1, int(num(id, "so_tia", 3.0))), num(id, "goc_tia", 20.0)))
	var width := num(id, "ban_kinh_dan", 4.0) * 2.0
	for dv in jet_dirs:
		var length := AIKit.ray_length(world.grid, enemy.pos, dv, num(id, "dai_vach_toi_da", 320.0))
		world.add_telegraph(Telegraph.line(enemy.pos, dv, length, width, tele_seconds(stage_len), enemy.uid, dmg(world, id)))


func _fire_jets(enemy: Enemy, world: World, id: String) -> void:
	enemy.anim = "attack"
	for dv in jet_dirs:
		shoot(enemy, world, enemy.pos, dv, num(id, "toc_dan", 140.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
			int(num(id, "loai_dan", 0.0)), _name(id))
	shots += 1


func _hash_extra() -> Array:
	return [s, home, submerged, stage, stage_steps, stage_len, aim, apex, target_s, shots, jet_dirs]
