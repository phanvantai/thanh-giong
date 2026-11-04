class_name GiaoLongAI
extends NgacNguAI
## Trùm chương 4 — Giao Long (docs/10 §4 #6–#7, §5; dữ liệu `assets/data/trum/giao_long.json`). Con vật *tương truyền* (LNCQ › Hồng Bàng
## thị: dân chài bị giao long hại, Hùng Vương bảo lấy mực châm hình rồng lên mình thì hết bị hại); **trận đánh là sáng tạo của game**.
## Đầu (chính) + 8 đốt + đuôi bơi vòng khe nước nửa trên `c4_tru` (`duong_boi`) — bơi / nghỉ / gầm mở đầu / vọt đầu dùng của
## ThuongLuongAI + NgacNguAI. Không RNG (mọi hình học tất định từ vị trí người chơi).
##
## **Lặn / nổi** (`damage_factor`): thường ngày Giao Long lặn, mọi mảnh nhận ×`giap.lan` (0,5); khi người chơi mang **Hình Rồng** nó nổi hẳn
## lên (`surfaced`), nhận ×`giap.noi` (1,5). Hệ số trung bình dự tính ≈ 0,70 (§5 — bot đo lại).
## **Chum mực** (`T` của sơ đồ = `grid.drum_cells`: ô chặn đi, không chặn đạn; do script trùm quản như trống của Mộc Tinh, **không** qua
## props.gd): 3 chum trên bờ, mỗi lúc **chỉ 1 chum sáng**. Chum đầu sáng sau `mo_dau.gam` + `chum.dau` s kể từ lúc hiện. Người chơi (tâm)
## cách tâm ô chum đang sáng ≤ `chum.ban_kinh` (18 px) → chum tắt, **Hình Rồng** `chum.hinh_rong` (7 s; `enemy_action "hinh_rong"`
## {chum, pos, giay, lan} + `Events.HINH_RONG_TAKEN` {uid, kind, chum, pos, seconds, count}); dùng xong thì sau `chum.sang_lai` (12 s; pha 3 `sang_lai_pha_3` 8 s) chum kế tiếp (theo vòng 0 → 1 → 2) sáng
## (`enemy_action "chum_sang"` {chum, pos}). Hết Hình Rồng → `enemy_action "het_hinh_rong"`. Trong Hình Rồng: **bỏ đòn A/E** (đòn A đang
## báo thì hủy), đòn B **thôi nhắm** theo người chơi (bắn thẳng xuống bờ).
##
## Đòn (02 §5.1 trùm chương: st > 15 báo ≥ 0,6 s; mọi báo trước không soft, hết giờ đúng bước đánh xuống):
##   A "rinh_can" (Rình cắn) — vòng đỏ `ban_kinh` (20) dưới chân người chơi (chốt lúc báo) `bao_truoc` 0,8 s → đầu vọt lên bờ cắn: người
##     chơi trong vòng nhận `st` 26; đầu vọt `lao_ra` s tới tâm vòng rồi về `lao_ve` s (tắt chạm thân suốt lúc vọt). E (Ác Mộng pha 3) = A cắn
##     `lan_can` (2) lần, lần hai vòng mới dưới chân người chơi lúc đó.
##   B / B2 "loat_quat" — vạch đỏ cho từng tia của quạt `so_vien` (5) viên xòe `goc` (48°) từ đầu, hướng chốt lúc bắt đầu (nhắm người chơi;
##     Hình Rồng: thẳng xuống), `bao_truoc` 0,6 s (viên 16 > 15) → `so_loat` (3; B2 pha 2–3: 4) loạt dọc đúng các vạch, cách `nhip` 0,3 s,
##     `toc_dan` 120. Vạch sống tới loạt cuối.
##   C "song" (Sóng) — dải đỏ (`Telegraph.band`) rộng `rong` (32) dọc mép nước (sát mép bờ dưới khe nước, ngang hết phòng) `bao_truoc` 0,7 s
##     → sóng vỗ: người chơi trong dải nhận `st` 22.
##   D "truon_bo" (Trườn lên bờ, pha 2+) — vạch đỏ rộng `rong` (24) từ đầu về người chơi tới tường (≤ `dai_toi_da`) `bao_truoc` 0,8 s →
##     thân trườn qua: người chơi trong vạch nhận `st` 28; đầu vọt hết vạch `lao_ra` s rồi về `lao_ve` s.
## Pha 1 A → B → C · pha 2 A → D → B2 → C · pha 3 A → B2 → D → C (Ác Mộng pha 3 E → B2 → D → C). Pha 3: mỗi `goi_ran.chu_ky` (12 s; lần
## đầu `goi_ran.dau` sau khi vào pha) gọi `so_con` (2) Rắn Suối (quái phụ) trên bờ, tối đa `toi_da_song` (3) con sống, cách người chơi ≥
## `cach_nguoi_choi`. Không ra đòn mới khi người chơi đang tuyệt chiêu (`Player.State.DRAGON`) / vừa hết chưa đủ `cho_sau_rong`.
## **Hết máu: lặn sâu bỏ đi** (`enemy_action "lan_sau"` {tu}) — không có cảnh chết (§3, §5: trong tích giao long không bị giết).
## Đọc cho view / HUD / bot: `drum_cells` (ô chum), `drum_until` (> step = đang sáng — cùng tên với trống Mộc Tinh để WorldView.drum_state
## vẽ được ngay), `drum_lit(i, world)`, `drums_ready(world)`, `chum_lit`, `chum_pos(i)`, `chum_wait_left(world)`, `hinh_rong_active(world)`,
## `hinh_rong_left(world)`, `hinh_rong_count`, `surfaced`, `gstage`, `shot_dirs`, `bot_goal`, `forecast`.

enum GStage { NONE, VONG, CAN, LOAT_BAO, LOAT, SONG, TRUON_BAO, TRUON }

const LIT := 1 << 30                       # drum_until của chum đang sáng (sáng tới khi được dùng)
const SUMMON_SPOTS: Array[Vector2] = [Vector2(40, 200), Vector2(216, 200), Vector2(72, 264), Vector2(184, 264), Vector2(128, 312)]

# ---------------------------------------------------------------- tham số (hàm của dữ liệu / sơ đồ — không băm)
var mult_dive: float = 0.5
var mult_up: float = 1.5
var chum_r: float = 18.0
var calm_need: int = 60
var edge_y: float = 144.0                  # y mép bờ dưới khe nước (đáy hàng `~` thấp nhất)
var room_x0: float = 16.0
var room_x1: float = 240.0

# ---------------------------------------------------------------- trạng thái (băm qua _hash_extra)
var gstage: int = GStage.NONE
var drum_cells: Array[Vector2i] = []
var drum_until: PackedInt32Array = PackedInt32Array()
var chum_lit: int = -1                     # chỉ số chum đang sáng (-1 = không)
var chum_last: int = -1                    # chum vừa dùng
var chum_next_at: int = -1                 # bước World chum kế sáng (-1 = không chờ)
var hinh_rong_until: int = 0               # bước World hết Hình Rồng
var hinh_rong_count: int = 0
var surfaced: bool = false
var summon_at: int = -1                    # bước World gọi Rắn Suối kế (pha 3; -1 = chưa)
var volleys_left: int = 0
var shot_dirs: PackedVector2Array = PackedVector2Array()
var ring_at: Vector2 = Vector2.ZERO        # tâm vòng cắn đang báo


func _setup_boss(enemy: Enemy, world: World) -> void:
	super._setup_boss(enemy, world)
	var gp: Dictionary = params.get("giap", {}) if params.get("giap") is Dictionary else {}
	mult_dive = float(gp.get("lan", 0.5))
	mult_up = float(gp.get("noi", 1.5))
	var cm := _chum()
	chum_r = float(cm.get("ban_kinh", 18.0))
	calm_need = World.steps(float(params.get("cho_sau_rong", 1.0)))
	drum_cells = world.grid.drum_cells.duplicate()
	drum_until = PackedInt32Array()
	drum_until.resize(drum_cells.size())
	chum_lit = -1
	chum_last = -1
	var intro: Dictionary = params.get("mo_dau", {}) if params.get("mo_dau") is Dictionary else {}
	chum_next_at = world.step_index + enemy.spawn_steps + World.steps(float(intro.get("gam", 0.0)) + float(cm.get("dau", 2.0))) \
		if not drum_cells.is_empty() else -1
	hinh_rong_until = 0
	hinh_rong_count = 0
	surfaced = false
	summon_at = -1
	gstage = GStage.NONE
	# Mép bờ: đáy hàng thấp nhất có ô `~`.
	var low := -1
	for y in Grid.H:
		for x in Grid.W:
			if world.grid.tile(Vector2i(x, y)) == Grid.DEEP:
				low = maxi(low, y)
	edge_y = float((low + 1) * Grid.TILE) if low >= 0 else 144.0
	room_x0 = float(Grid.TILE)
	room_x1 = float((Grid.W - 1) * Grid.TILE)


func _chum() -> Dictionary:
	return params.get("chum", {}) if params.get("chum") is Dictionary else {}


func _goi() -> Dictionary:
	return params.get("goi_ran", {}) if params.get("goi_ran") is Dictionary else {}


func tick(enemy: Enemy, world: World) -> void:
	super.tick(enemy, world)
	_tick_chum(enemy, world)
	_tick_summon(enemy, world)


func _ready_for_next(enemy: Enemy, world: World) -> bool:
	return super._ready_for_next(enemy, world) and world.player.state != Player.State.DRAGON and calm_steps > calm_need


# ---------------------------------------------------------------- chum mực + Hình Rồng

func hinh_rong_active(world: World) -> bool:
	return world.step_index < hinh_rong_until


func hinh_rong_left(world: World) -> float:
	return maxf(0.0, float(hinh_rong_until - world.step_index) * World.DT)


func chum_pos(i: int) -> Vector2:
	return Grid.cell_center(drum_cells[i])


func drum_lit(i: int, world: World) -> bool:
	return i >= 0 and i < drum_until.size() and drum_until[i] > world.step_index


## Luôn true: chum không có lúc "nghỉ" chung như trống Mộc Tinh (chum chưa tới lượt chỉ là tắt) — WorldView.drum_state vẽ tat / sang.
func drums_ready(_world: World) -> bool:
	return true


## Giây tới lúc chum kế sáng (0 nếu đang có chum sáng / không chờ).
func chum_wait_left(world: World) -> float:
	if chum_lit >= 0 or chum_next_at < 0:
		return 0.0
	return maxf(0.0, float(chum_next_at - world.step_index) * World.DT)


func damage_factor(_enemy: Enemy, world: World, _hit_pos: Vector2) -> float:
	return mult_up if hinh_rong_active(world) else mult_dive


func _tick_chum(enemy: Enemy, world: World) -> void:
	if hinh_rong_until > 0 and not hinh_rong_active(world) and surfaced:
		surfaced = false
		action(enemy, world, "het_hinh_rong")
	if drum_cells.is_empty() or not enemy.alive:
		return
	var cm := _chum()
	if chum_lit < 0 and chum_next_at >= 0 and world.step_index >= chum_next_at:
		chum_lit = (chum_last + 1) % drum_cells.size()
		drum_until[chum_lit] = LIT
		chum_next_at = -1
		world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "chum_sang", "chum": chum_lit,
			"pos": chum_pos(chum_lit)})
	if chum_lit < 0 or world.player.state == Player.State.DEAD:
		return
	var at := chum_pos(chum_lit)
	if world.player.pos.distance_squared_to(at) > chum_r * chum_r:
		return
	# Chạm chum đang sáng → Hình Rồng.
	var used := chum_lit
	drum_until[used] = 0
	chum_last = used
	chum_lit = -1
	var again := float(cm.get("sang_lai_pha_3", 8.0)) if enemy.phase >= 3 else float(cm.get("sang_lai", 12.0))
	chum_next_at = world.step_index + World.steps(again)
	hinh_rong_until = world.step_index + World.steps(float(cm.get("hinh_rong", 7.0)))
	hinh_rong_count += 1
	surfaced = true
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "hinh_rong", "chum": used, "pos": at,
		"giay": float(cm.get("hinh_rong", 7.0)), "lan": hinh_rong_count})
	world.push_event(Events.HINH_RONG_TAKEN, {"uid": enemy.uid, "kind": enemy.kind, "chum": used, "pos": at,
		"seconds": float(cm.get("hinh_rong", 7.0)), "count": hinh_rong_count})
	# Đòn A / E đang báo (chưa cắn) thì bỏ: Giao Long khiếp hình rồng, thôi rình.
	if (current == "A" or current == "E") and (gstage == GStage.VONG or gstage == GStage.NONE):
		_abort_attack(enemy, world, current)
		current = ""
		attack_steps = 0
		rest_steps = rest_between


# ---------------------------------------------------------------- pha 3: gọi Rắn Suối

func _on_phase(enemy: Enemy, world: World, phase: int) -> void:
	super._on_phase(enemy, world, phase)
	if phase >= 3 and summon_at < 0:
		summon_at = world.step_index + World.steps(float(_goi().get("dau", 2.0)))


func _tick_summon(enemy: Enemy, world: World) -> void:
	if summon_at < 0 or not enemy.alive or world.step_index < summon_at:
		return
	var gr := _goi()
	summon_at = world.step_index + World.steps(float(gr.get("chu_ky", 12.0)))
	var kind := str(gr.get("quai", "ran_suoi"))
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
		action(enemy, world, "goi_ran")


# ---------------------------------------------------------------- đòn

func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.NONE
	nstage = NStage.NONE
	stage_steps = 0
	shots = 0
	lunging = false
	gstage = GStage.NONE
	enemy.vel = Vector2.ZERO
	match id:
		"A", "E":
			if hinh_rong_active(world):
				stage_len = 1   # Hình Rồng: bỏ đòn A (đòn kết thúc ngay bước sau, nghỉ như thường)
				return
			bites_left = maxi(1, int(num(id, "lan_can", 1.0))) - 1
			_begin_ring_bite(enemy, world, id)
		"B", "B2":
			_begin_volleys(enemy, world, id)
		"C":
			gstage = GStage.SONG
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.7))
			enemy.anim = "windup"
			var w := num(id, "rong", 32.0)
			apex = Vector2((room_x0 + room_x1) * 0.5, edge_y + w * 0.5)
			aim = Vector2.RIGHT
			tele_len = room_x1 - room_x0
			tele_w = w
			world.add_telegraph(Telegraph.band(apex, Vector2.RIGHT, tele_len, tele_w, tele_seconds(stage_len), enemy.uid, dmg(world, id)))
			action(enemy, world, "day_song")
		"D":
			gstage = GStage.TRUON_BAO
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
			enemy.anim = "windup"
			apex = enemy.pos
			var d := world.player.pos - apex
			aim = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
			tele_w = num(id, "rong", 24.0)
			tele_len = maxf(16.0, AIKit.ray_length(world.grid, apex, aim, num(id, "dai_toi_da", 320.0)) - tele_w * 0.5)
			enemy.facing = aim
			world.add_telegraph(Telegraph.line(apex, aim, tele_len, tele_w, tele_seconds(stage_len), enemy.uid, dmg(world, id)))
			action(enemy, world, "ngam_truon")
		_:
			stage_len = 1


func _begin_ring_bite(enemy: Enemy, world: World, id: String) -> void:
	gstage = GStage.VONG
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
	ring_at = world.player.pos
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	world.add_telegraph(Telegraph.ring(ring_at, num(id, "ban_kinh", 20.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))
	action(enemy, world, "rinh")


func _begin_volleys(enemy: Enemy, world: World, id: String) -> void:
	gstage = GStage.LOAT_BAO
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	volleys_left = maxi(1, int(num(id, "so_loat", 3.0)))
	var base := Vector2.DOWN
	if not hinh_rong_active(world):
		var d := world.player.pos - enemy.pos
		if d.length_squared() > 0.0001:
			base = d.normalized()
	aim = base
	apex = enemy.pos
	var n := maxi(1, int(num(id, "so_vien", 5.0)))
	shot_dirs = PackedVector2Array(AIKit.fan_dirs(base, n, num(id, "goc", 48.0) / float(maxi(1, n - 1))))
	var gap := maxi(1, steps_of(id, "nhip", 0.3))
	var life := stage_len + gap * (volleys_left - 1)
	var width := num(id, "ban_kinh_dan", 4.0) * 2.0
	for dv in shot_dirs:
		var length := AIKit.ray_length(world.grid, apex, dv, num(id, "dai_vach_toi_da", 200.0))
		world.add_telegraph(Telegraph.line(apex, dv, length, width, tele_seconds(life), enemy.uid, dmg(world, id)))
	enemy.anim = "windup"
	action(enemy, world, "ngam_loat")


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match gstage:
		GStage.NONE:
			return stage_steps >= stage_len
		GStage.VONG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "can")
				enemy.anim = "attack"
				strike_ring(enemy, world, ring_at, num(id, "ban_kinh", 20.0), dmg(world, id), _name(id))
				gstage = GStage.CAN
				stage_steps = 0
				_begin_lunge(enemy, ring_at, steps_of(id, "lao_ra", 0.15), steps_of(id, "lao_ve", 0.4))
			return false
		GStage.CAN:
			if _tick_lunge(enemy, world):
				if bites_left > 0 and not hinh_rong_active(world):
					bites_left -= 1
					_begin_ring_bite(enemy, world, id)
					return false
				return true
			return false
		GStage.LOAT_BAO:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				gstage = GStage.LOAT
				stage_steps = 0
				enemy.anim = "attack"
				action(enemy, world, "phun_loat")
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
		GStage.SONG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "song")
				enemy.anim = "attack"
				var hb := float(world.player.stats.get("hb_bullet", 4.0))
				var probe := Telegraph.band(apex, Vector2.RIGHT, tele_len, tele_w, 0.0, enemy.uid, 0.0)
				if probe.contains(world.player.pos, hb):
					world.damage_player(dmg(world, id), _name(id), world.player.pos, enemy.uid, _name(id))
				return true
			return false
		GStage.TRUON_BAO:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "truon")
				enemy.anim = "attack"
				_strike_line(enemy, world, id)
				gstage = GStage.TRUON
				stage_steps = 0
				_begin_lunge(enemy, apex + aim * tele_len, steps_of(id, "lao_ra", 0.3), steps_of(id, "lao_ve", 0.5))
			return false
		GStage.TRUON:
			return _tick_lunge(enemy, world)
	return true


func _fire_volley(enemy: Enemy, world: World, id: String) -> void:
	volleys_left -= 1
	for dv in shot_dirs:
		shoot(enemy, world, apex, dv, num(id, "toc_dan", 120.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id), int(num(id, "loai_dan", 0.0)),
			_name(id))


func _abort_attack(enemy: Enemy, world: World, id: String) -> void:
	gstage = GStage.NONE
	volleys_left = 0
	super._abort_attack(enemy, world, id)


func _finish_attack(enemy: Enemy, world: World, id: String) -> void:
	gstage = GStage.NONE
	volleys_left = 0
	super._finish_attack(enemy, world, id)


## Tư thế cho view: lan (lặn) | noi (Hình Rồng) | ngam | can | truon | phun.
var tu_the: String:
	get:
		match gstage:
			GStage.VONG, GStage.LOAT_BAO, GStage.SONG, GStage.TRUON_BAO:
				return "ngam"
			GStage.CAN:
				return "can"
			GStage.TRUON:
				return "truon"
			GStage.LOAT:
				return "phun"
		return "noi" if surfaced else "lan"


# ---------------------------------------------------------------- hết máu: lặn sâu bỏ đi

func on_death(enemy: Enemy, world: World) -> void:
	_drop_own_telegraphs(enemy, world)
	_end_lunge(enemy, world)
	for i in drum_until.size():
		drum_until[i] = 0
	chum_lit = -1
	chum_next_at = -1
	hinh_rong_until = 0
	surfaced = false
	summon_at = -1
	gstage = GStage.NONE
	volleys_left = 0
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "lan_sau", "tu": enemy.pos})


# ---------------------------------------------------------------- bot (07 §9.3)

## Có chum đang sáng và chưa mang Hình Rồng → chỗ đứng cạnh chum (ô đi được kề ô `T`, phía gần người chơi nhất). Không thì INF.
func bot_goal(enemy: Enemy, world: World) -> Vector2:
	if chum_lit < 0 or not enemy.alive or hinh_rong_active(world):
		return Vector2.INF
	var c := drum_cells[chum_lit]
	var best := Vector2.INF
	var best_d := INF
	for dv: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		if world.grid.blocks_walk(c + dv):
			continue
		var spot := chum_pos(chum_lit) + Vector2(dv) * 12.0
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
	var spd := world.enemy_bullet_speed(num(id, "toc_dan", 120.0), true)
	var t := float(stage_len - stage_steps) * World.DT if gstage == GStage.LOAT_BAO else float(gap - stage_steps % gap) * World.DT
	var left := volleys_left
	while left > 0 and t <= horizon:
		for dv in shot_dirs:
			out.append({"pos": apex, "vel": dv * spd, "radius": num(id, "ban_kinh_dan", 4.0), "t": maxf(0.0, t)})
		left -= 1
		t += float(gap) * World.DT
	return out


func _hash_extra() -> Array:
	return super._hash_extra() + [gstage, drum_until, chum_lit, chum_last, chum_next_at, hinh_rong_until, hinh_rong_count, surfaced,
		summon_at, volleys_left, shot_dirs, ring_at]
