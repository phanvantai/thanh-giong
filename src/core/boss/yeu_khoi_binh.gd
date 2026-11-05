class_name YeuKhoiBinhAI
extends CaoChungAI
## Trùm chương 5 — Yêu Khói Binh (docs/11 §2 #8–#9, 1.2 "Ngựa sắt"; dữ liệu `assets/data/trum/yeu_khoi_binh.json`). *Sáng tạo của game*:
## yêu vật sinh từ khói lửa binh đao (§2 #6 — không phải người; tên không có chữ "Ân"). Sơ đồ `c5_tru` (bố cục c3_tru, nền mới): 4 ô `T`
## = **4 bụi tre** (`grid.drum_cells`: ô chặn đi, không chặn đạn, **không bao giờ bị phá** — do script trùm quản như chum mực của Giao
## Long, không qua props.gd). Thân khói + 3 dải khói × 3 đốt sau lưng (CaoChungAI: đi giữ khoảng, vồ có vạch). Không RNG riêng.
##
## **Giáp khói** (`damage_factor`): pha 1 "Gươm sắt" (劍, N1) **không giáp** (×`giap.pha_1` 1,0). Từ pha 2 khói dày: ×`giap.khoi` (0,5).
## Đang có **Tre Ngà**: ×`giap.tre_nga` (1,5) ở mọi pha. Hệ số trung bình dự tính ≈ 0,8 (bot đo lại).
## **Bụi tre / Tre Ngà** (khuôn chum mực `giao_long.gd`): mỗi lúc **chỉ 1 bụi sáng**. Bụi đầu sáng sau `mo_dau.gam` + `tre.dau` s kể từ
## lúc trùm hiện. Người chơi (tâm) cách tâm ô bụi đang sáng ≤ `tre.ban_kinh` (18 px) → **nhổ tre**: bụi tắt, **Tre Ngà** `tre.tre_nga`
## (7 s; `enemy_action "nho_tre"` {bui, pos, giay, lan} + `Events.TRE_NGA_TAKEN` {uid, kind, bui, pos, seconds, count}); bụi kế (vòng
## 0 → 1 → 2 → 3) sáng sau `tre.sang_lai` (12 s; pha 3 `sang_lai_pha_3` 8 s; `enemy_action "tre_sang"` {bui, pos}). Hết Tre Ngà →
## `enemy_action "het_tre_nga"`. Bụi tre vẫn đứng nguyên (chỉ hết sáng) — luật hình §2 #16: tre không bao giờ là địch, không bị phá.
##
## Đòn (02 §5.1 trùm chương: st > 15 báo ≥ 0,6 s; báo trước không soft):
##   A "vong_khoi" — vòng đỏ `ban_kinh` (20) dưới chân người chơi (chốt lúc báo) `bao_truoc` 0,8 s → khói sập xuống: trong vòng nhận `st`
##     26. E (Ác Mộng pha 3) = A `lan_vong` (2) lần, lần hai vòng mới dưới chân người chơi lúc đó.
##   B / B2 "quat_khoi" — vạch đỏ cho từng tia của quạt `so_vien` (5) viên xòe `goc` (48°) từ thân, hướng chốt lúc bắt đầu, `bao_truoc`
##     0,6 s (viên 16 > 15) → `so_loat` (3; B2: 4) loạt dọc đúng các vạch, cách `nhip` 0,3 s.
##   C "lao_khoi" — vạch đỏ `bao_truoc` 0,8 s dài đúng quãng sẽ lao (tới tường / bụi tre) → lao `toc_lao`; chạm thân lúc lao `st` 28;
##     dừng thì tản khói `tan` (0,6 s) rồi nghỉ.
##   D "song_khoi" (pha 2+) — dải đỏ (`Telegraph.band`) rộng `rong` (28) ngang hết phòng, tâm ở hàng người chơi, `bao_truoc` 0,7 s →
##     trong dải nhận `st` 22.
## Pha 1 A → B → C · pha 2 A → D → B2 → C · pha 3 A → B2 → D → C (Ác Mộng pha 3 E → B2 → D → C). Vào pha 3: câu "Ta là Thiên Tướng!"
## (我是天將, N1 — `ten_pha[2]`, lõi phát PHASE_CHANGED.name); mỗi `goi.chu_ky` (12 s; lần đầu `goi.dau`) gọi `so_con` (2) Lốc Lửa
## (quái phụ) tối đa `toi_da_song` (3) sống, cách người chơi ≥ `cach_nguoi_choi`. Không ra đòn mới khi người chơi đang tuyệt chiêu.
## **Hết máu: tan thành khói** (`enemy_action "tan_khoi"` {tu}) — không có cảnh chết.
## Đọc cho view / HUD / bot: `drum_cells` (ô bụi tre), `drum_until` (> step = đang sáng — cùng tên trường với trống Mộc Tinh / chum mực để
## WorldView.drum_state vẽ được), `drum_lit(i, world)`, `drums_ready(world)`, `tre_lit`, `tre_pos(i)`, `tre_wait_left(world)`,
## `tre_nga_active(world)`, `tre_nga_left(world)`, `tre_nga_count`, `gstage`, `shot_dirs`, `tu_the`, `bot_goal`, `forecast`.

enum GStage { NONE, VONG, LOAT_BAO, LOAT, LAO, TAN, SONG }

const LIT := 1 << 30                       # drum_until của bụi đang sáng (sáng tới khi được nhổ)
const SUMMON_SPOTS: Array[Vector2] = [Vector2(48, 72), Vector2(208, 72), Vector2(128, 56), Vector2(48, 144), Vector2(208, 144)]

# ---------------------------------------------------------------- tham số (hàm của dữ liệu / sơ đồ — không băm)
var mult_p1: float = 1.0
var mult_smoke: float = 0.5
var mult_tre: float = 1.5
var tre_r: float = 18.0
var room_x0: float = 16.0
var room_x1: float = 240.0

# ---------------------------------------------------------------- trạng thái (băm qua _hash_extra)
var gstage: int = GStage.NONE
var drum_cells: Array[Vector2i] = []
var drum_until: PackedInt32Array = PackedInt32Array()
var tre_lit: int = -1                      # chỉ số bụi đang sáng (-1 = không)
var tre_last: int = -1                     # bụi vừa nhổ
var tre_next_at: int = -1                  # bước World bụi kế sáng (-1 = không chờ)
var tre_nga_until: int = 0                 # bước World hết Tre Ngà
var tre_nga_count: int = 0
var tre_on: bool = false                   # đang có Tre Ngà (để phát het_tre_nga đúng một lần)
var summon_at: int = -1                    # bước World gọi Lốc Lửa kế (pha 3; -1 = chưa)
var volleys_left: int = 0
var rings_left: int = 0
var shot_dirs: PackedVector2Array = PackedVector2Array()
var ring_at: Vector2 = Vector2.ZERO
var apex: Vector2 = Vector2.ZERO
var band_w: float = 28.0


func _setup_boss(enemy: Enemy, world: World) -> void:
	super._setup_boss(enemy, world)
	var gp: Dictionary = params.get("giap", {}) if params.get("giap") is Dictionary else {}
	mult_p1 = float(gp.get("pha_1", 1.0))
	mult_smoke = float(gp.get("khoi", 0.5))
	mult_tre = float(gp.get("tre_nga", 1.5))
	var tr := _tre()
	tre_r = float(tr.get("ban_kinh", 18.0))
	drum_cells = world.grid.drum_cells.duplicate()
	drum_until = PackedInt32Array()
	drum_until.resize(drum_cells.size())
	tre_lit = -1
	tre_last = -1
	var intro: Dictionary = params.get("mo_dau", {}) if params.get("mo_dau") is Dictionary else {}
	tre_next_at = world.step_index + enemy.spawn_steps + World.steps(float(intro.get("gam", 0.0)) + float(tr.get("dau", 2.0))) \
		if not drum_cells.is_empty() else -1
	tre_nga_until = 0
	tre_nga_count = 0
	tre_on = false
	summon_at = -1
	gstage = GStage.NONE
	room_x0 = float(Grid.TILE)
	room_x1 = float((Grid.W - 1) * Grid.TILE)


func _tre() -> Dictionary:
	return params.get("tre", {}) if params.get("tre") is Dictionary else {}


func _goi() -> Dictionary:
	return params.get("goi", {}) if params.get("goi") is Dictionary else {}


func tick(enemy: Enemy, world: World) -> void:
	super.tick(enemy, world)
	_tick_tre(enemy, world)
	_tick_summon(enemy, world)


# ---------------------------------------------------------------- bụi tre + Tre Ngà

func tre_nga_active(world: World) -> bool:
	return world.step_index < tre_nga_until


func tre_nga_left(world: World) -> float:
	return maxf(0.0, float(tre_nga_until - world.step_index) * World.DT)


func tre_pos(i: int) -> Vector2:
	return Grid.cell_center(drum_cells[i])


func drum_lit(i: int, world: World) -> bool:
	return i >= 0 and i < drum_until.size() and drum_until[i] > world.step_index


## Luôn true: bụi tre chưa tới lượt chỉ là tắt (không có lúc "nghỉ" chung như trống Mộc Tinh).
func drums_ready(_world: World) -> bool:
	return true


## Giây tới lúc bụi kế sáng (0 nếu đang có bụi sáng / không chờ).
func tre_wait_left(world: World) -> float:
	if tre_lit >= 0 or tre_next_at < 0:
		return 0.0
	return maxf(0.0, float(tre_next_at - world.step_index) * World.DT)


## Pha 1 không giáp; từ pha 2 khói dày ×0,5; Tre Ngà ×1,5 (mọi pha).
func damage_factor(enemy: Enemy, world: World, _hit_pos: Vector2) -> float:
	if tre_nga_active(world):
		return mult_tre
	return mult_p1 if enemy.phase <= 1 else mult_smoke


func _tick_tre(enemy: Enemy, world: World) -> void:
	if tre_on and not tre_nga_active(world):
		tre_on = false
		action(enemy, world, "het_tre_nga")
	if drum_cells.is_empty() or not enemy.alive:
		return
	var tr := _tre()
	if tre_lit < 0 and tre_next_at >= 0 and world.step_index >= tre_next_at:
		tre_lit = (tre_last + 1) % drum_cells.size()
		drum_until[tre_lit] = LIT
		tre_next_at = -1
		world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "tre_sang", "bui": tre_lit,
			"pos": tre_pos(tre_lit)})
	if tre_lit < 0 or world.player.state == Player.State.DEAD:
		return
	var at := tre_pos(tre_lit)
	if world.player.pos.distance_squared_to(at) > tre_r * tre_r:
		return
	# Tới bụi đang sáng → nhổ tre, được Tre Ngà.
	var used := tre_lit
	drum_until[used] = 0
	tre_last = used
	tre_lit = -1
	var again := float(tr.get("sang_lai_pha_3", 8.0)) if enemy.phase >= 3 else float(tr.get("sang_lai", 12.0))
	tre_next_at = world.step_index + World.steps(again)
	var secs := float(tr.get("tre_nga", 7.0))
	tre_nga_until = world.step_index + World.steps(secs)
	tre_nga_count += 1
	tre_on = true
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "nho_tre", "bui": used, "pos": at,
		"giay": secs, "lan": tre_nga_count})
	world.push_event(Events.TRE_NGA_TAKEN, {"uid": enemy.uid, "kind": enemy.kind, "bui": used, "pos": at, "seconds": secs,
		"count": tre_nga_count})


# ---------------------------------------------------------------- pha 3: gọi Lốc Lửa

func _on_phase(enemy: Enemy, world: World, phase: int) -> void:
	super._on_phase(enemy, world, phase)
	if phase >= 3 and summon_at < 0:
		summon_at = world.step_index + World.steps(float(_goi().get("dau", 2.0)))


func _tick_summon(enemy: Enemy, world: World) -> void:
	if summon_at < 0 or not enemy.alive or world.step_index < summon_at:
		return
	var gr := _goi()
	summon_at = world.step_index + World.steps(float(gr.get("chu_ky", 12.0)))
	var kind := str(gr.get("quai", "loc_lua"))
	if kind == "" or not world.rules.enemies.has(kind):
		return
	var alive := 0
	for e in world.enemies:
		if e.alive and e.minion and e.kind == kind:
			alive += 1
	var n := mini(int(gr.get("so_con", 2)), int(gr.get("toi_da_song", 3)) - alive)
	var away := float(gr.get("cach_nguoi_choi", 48.0))
	var r := float((world.rules.enemies[kind] as Dictionary).get("hb", 6))
	var made := 0
	for spot in SUMMON_SPOTS:
		if made >= n:
			break
		var q := CaoChungAI.free_spot(world.grid, spot, r)
		if q.distance_to(world.player.pos) < away or world.grid.circle_blocked(q, r, false):
			continue
		world.add_enemy(Spawner.make_enemy(world, kind, q, false, true))
		made += 1
	if made > 0:
		action(enemy, world, "goi_loc")


# ---------------------------------------------------------------- đòn

func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.NONE
	stage_steps = 0
	gstage = GStage.NONE
	enemy.vel = Vector2.ZERO
	match id:
		"A", "E":
			rings_left = maxi(1, int(num(id, "lan_vong", 1.0))) - 1
			_begin_ring(enemy, world, id)
		"B", "B2":
			_begin_volleys(enemy, world, id)
		"C":
			gstage = GStage.LAO
			_begin_dash(enemy, world, id)
		"D":
			gstage = GStage.SONG
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.7))
			enemy.anim = "windup"
			band_w = num(id, "rong", 28.0)
			apex = Vector2((room_x0 + room_x1) * 0.5, world.player.pos.y)
			world.add_telegraph(Telegraph.band(apex, Vector2.RIGHT, room_x1 - room_x0, band_w, tele_seconds(stage_len), enemy.uid,
				dmg(world, id)))
			action(enemy, world, "day_khoi")
		_:
			stage_len = 1


func _begin_ring(enemy: Enemy, world: World, id: String) -> void:
	gstage = GStage.VONG
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
	ring_at = world.player.pos
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	_face(enemy, ring_at)
	world.add_telegraph(Telegraph.ring(ring_at, num(id, "ban_kinh", 20.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))
	action(enemy, world, "tu_khoi")


func _begin_volleys(enemy: Enemy, world: World, id: String) -> void:
	gstage = GStage.LOAT_BAO
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	volleys_left = maxi(1, int(num(id, "so_loat", 3.0)))
	var base := Vector2.DOWN
	var d := world.player.pos - enemy.pos
	if d.length_squared() > 0.0001:
		base = d.normalized()
	apex = enemy.pos
	_face(enemy, world.player.pos)
	var n := maxi(1, int(num(id, "so_vien", 5.0)))
	shot_dirs = PackedVector2Array(AIKit.fan_dirs(base, n, num(id, "goc", 48.0) / float(maxi(1, n - 1))))
	var gap := maxi(1, steps_of(id, "nhip", 0.3))
	var life := stage_len + gap * (volleys_left - 1)
	var width := num(id, "ban_kinh_dan", 4.0) * 2.0
	for dv in shot_dirs:
		var length := AIKit.ray_length(world.grid, apex, dv, num(id, "dai_vach_toi_da", 200.0))
		world.add_telegraph(Telegraph.line(apex, dv, length, width, tele_seconds(life), enemy.uid, dmg(world, id)))
	enemy.anim = "windup"
	action(enemy, world, "ngam_khoi")


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match gstage:
		GStage.NONE:
			return stage_steps >= stage_len
		GStage.VONG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "khoi_sap")
				enemy.anim = "attack"
				strike_ring(enemy, world, ring_at, num(id, "ban_kinh", 20.0), dmg(world, id), _name(id))
				if rings_left > 0:
					rings_left -= 1
					_begin_ring(enemy, world, id)
					return false
				return true
			return false
		GStage.LOAT_BAO:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				gstage = GStage.LOAT
				stage_steps = 0
				enemy.anim = "attack"
				action(enemy, world, "phun_khoi")
				_fire_volley(enemy, world, id)
			return false
		GStage.LOAT:
			enemy.vel = Vector2.ZERO
			if volleys_left <= 0:
				return stage_steps >= 12
			var gap := maxi(1, steps_of(id, "nhip", 0.3))
			if stage_steps % gap == 0:
				_fire_volley(enemy, world, id)
				if volleys_left <= 0:
					stage_steps = 0
			return false
		GStage.LAO:
			if _tick_dash(enemy, world, id):
				gstage = GStage.TAN
				stage = Stage.CHOANG
				stage_steps = 0
				stage_len = maxi(1, steps_of(id, "tan", 0.6))
				enemy.anim = "stun"
				action(enemy, world, "tan_lao")
			return false
		GStage.TAN:
			enemy.vel = Vector2.ZERO
			enemy.anim = "stun"
			return stage_steps >= stage_len
		GStage.SONG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "song_khoi")
				enemy.anim = "attack"
				var hb := float(world.player.stats.get("hb_bullet", 4.0))
				var probe := Telegraph.band(apex, Vector2.RIGHT, room_x1 - room_x0, band_w, 0.0, enemy.uid, 0.0)
				if probe.contains(world.player.pos, hb):
					world.damage_player(dmg(world, id), _name(id), world.player.pos, enemy.uid, _name(id))
				return true
			return false
	return true


func _fire_volley(enemy: Enemy, world: World, id: String) -> void:
	volleys_left -= 1
	for dv in shot_dirs:
		shoot(enemy, world, apex, dv, num(id, "toc_dan", 110.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id), int(num(id, "loai_dan", 0.0)),
			_name(id))


func _abort_attack(enemy: Enemy, _world: World, _id: String) -> void:
	_set_contact(enemy, contact_base, "cham")
	gstage = GStage.NONE
	volleys_left = 0
	rings_left = 0
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"
	enemy.vel = Vector2.ZERO


func _finish_attack(enemy: Enemy, _world: World, _id: String) -> void:
	_set_contact(enemy, contact_base, "cham")
	gstage = GStage.NONE
	volleys_left = 0
	rings_left = 0
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"


## Tư thế cho view: di | tu_khoi (báo vòng / quạt / sóng) | phun | vo (lao) | choang (tản khói sau lao).
var tu_the: String:
	get:
		match gstage:
			GStage.VONG, GStage.LOAT_BAO, GStage.SONG:
				return "tu_khoi"
			GStage.LOAT:
				return "phun"
			GStage.LAO:
				return "vo"
			GStage.TAN:
				return "choang"
		return "di"


func _pose() -> String:
	match gstage:
		GStage.VONG, GStage.LOAT_BAO, GStage.SONG, GStage.LOAT:
			return "tu_lua"
		GStage.LAO:
			return "vo"
		GStage.TAN:
			return "choang"
	return "di"


# ---------------------------------------------------------------- hết máu: tan thành khói

## Gỡ mọi báo trước của trùm.
func _drop_own_telegraphs(enemy: Enemy, world: World) -> void:
	var keep: Array[Telegraph] = []
	for t in world.telegraphs:
		if t.owner_uid != enemy.uid:
			keep.append(t)
	world.telegraphs = keep


func on_death(enemy: Enemy, world: World) -> void:
	super.on_death(enemy, world)
	_drop_own_telegraphs(enemy, world)
	for i in drum_until.size():
		drum_until[i] = 0
	tre_lit = -1
	tre_next_at = -1
	tre_nga_until = 0
	tre_on = false
	summon_at = -1
	gstage = GStage.NONE
	volleys_left = 0
	rings_left = 0
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "tan_khoi", "tu": enemy.pos})


# ---------------------------------------------------------------- bot (07 §9.3)

## Có bụi đang sáng và chưa có Tre Ngà → chỗ đứng cạnh bụi (ô đi được kề ô `T`, phía gần người chơi nhất). Không thì INF.
func bot_goal(enemy: Enemy, world: World) -> Vector2:
	if tre_lit < 0 or not enemy.alive or tre_nga_active(world):
		return Vector2.INF
	var c := drum_cells[tre_lit]
	var best := Vector2.INF
	var best_d := INF
	for dv: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		if world.grid.blocks_walk(c + dv):
			continue
		var spot := tre_pos(tre_lit) + Vector2(dv) * 12.0
		var d := spot.distance_to(world.player.pos)
		if d < best_d:
			best_d = d
			best = spot
	return best


## Đạn sẽ sinh trong `horizon` giây: các loạt quạt còn lại của B/B2.
func forecast(_enemy: Enemy, world: World, horizon: float) -> Array:
	var out: Array = []
	if (current != "B" and current != "B2") or (gstage != GStage.LOAT_BAO and gstage != GStage.LOAT):
		return out
	var id := current
	var gap := maxi(1, steps_of(id, "nhip", 0.3))
	var spd := world.enemy_bullet_speed(num(id, "toc_dan", 110.0), true)
	var t := float(stage_len - stage_steps) * World.DT if gstage == GStage.LOAT_BAO else float(gap - stage_steps % gap) * World.DT
	var left := volleys_left
	while left > 0 and t <= horizon:
		for dv in shot_dirs:
			out.append({"pos": apex, "vel": dv * spd, "radius": num(id, "ban_kinh_dan", 4.0), "t": maxf(0.0, t)})
		left -= 1
		t += float(gap) * World.DT
	return out


func _hash_extra() -> Array:
	return _hash_base() + [gstage, drum_until, tre_lit, tre_last, tre_next_at, tre_nga_until, tre_nga_count, tre_on, summon_at,
		volleys_left, rings_left, shot_dirs, ring_at, apex, band_w]
