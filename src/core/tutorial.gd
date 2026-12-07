class_name Tutorial
extends RefCounted
## Phòng 0 "Bãi Biển" — hướng dẫn lần mở đầu tiên (docs/05 §7.1, 02 §14). Lượt có `cai_dat_luat.huong_dan = true` bắt đầu ở phòng 0
## (sơ đồ `chuong.so_do_huong_dan`, mặc định `c0_huong_dan`); RoomRunner giữ một Tutorial và gọi `tick` mỗi bước. Mở dần từng yếu tố:
##
##   `di`        — dải chữ "Kéo ở đâu cũng được để đi"; đi đủ `di_px` (64 px) → bước kế.
##   `ban`       — 3 Binh Khói (số liệu đè: máu 10, đạn 4 — như Tôm Binh của bản gốc; clone `ban_thang`, bắn 1 viên thẳng
##                 có vạch ngắm — fork 07/12 thay Quạ Khói: đạn tỏa 8 viên làm loãng bài học "Đứng sau đá"). "Thả tay ra để tự đánh". Lần đầu một viên đạn địch chạm **đá / vật trong
##                 phòng** (không tính tường bao, `is_rock_block`): một lần "Đứng sau đá để chặn đạn". Hạ hết → chọn thẻ **bộ cố định** `the` (Đa Tia · Tốc Đánh · Máu Cây; không đổi thẻ).
##   `vach_do`   — 1 Lốc Lửa (số liệu đè: máu 20, chạm 4, vạch đỏ 1,0 s — như Cá Kiếm của bản gốc). Vạch đỏ đầu tiên: "Vạch đỏ là đòn sắp tới — chạy khỏi vạch!"
##                 + `pause` 0,3 s (RunController đứng hình thật, mô phỏng không đổi). Lốc Lửa **không chết** (`hp_floor` 1) tới khi người chơi
##                 né thành công 1 cú húc (húc xong mà không trúng); trúng thì cá húc lại, tối đa `ne_toi_da` (3) lần trúng rồi cho qua. Hạ cá → bước kế.
##   `hoa_rong`  — Long Khí đầy, 4 Rơm Cháy. "Chạm nhanh hai lần để Hóa Rồng". Rơm Cháy giữ 1 máu (`hp_floor`) tới khi rồng hiện (story 007:
##                 tự đánh không được bỏ bước). Hóa Rồng xong (hoặc rồng hạ hết) → quái còn lại tan, cửa mở. Duyệt RC 30/10 N2 (máu 100 → 1
##                 trong ~3 s lúc chờ chạm đúp): vào bước này máu hồi đầy và quái KHÔNG gây sát thương suốt bước (`protects_player`).
##   `ra_cua`    — "Vào Biển Đông"; chạm cửa → phòng 1 (World._exit_room: Long Khí về 0 (+ Rồng Thức), máu đầy, kỹ năng mang theo).
## Người chơi không chết ở phòng 0 (máu dừng ở 1). Mọi bước phát `tutorial_hint {step, hint, pause}` (khóa dịch `hint`; `pause` > 0 = RunController
## đứng hình thật `pause` giây). Số liệu: `room_row.huong_dan {...}` (sơ đồ c0_huong_dan, luồng G) — thiếu thì số 05 §7.1 (`DEFAULTS`).

const STEPS: PackedStringArray = ["di", "ban", "vach_do", "hoa_rong", "ra_cua"]
const HINTS := {
	"di": "huong_dan_keo_de_di",
	"ban": "huong_dan_tha_tay",
	"sau_da": "huong_dan_sau_da",
	"vach_do": "huong_dan_vach_do",
	"hoa_rong": "huong_dan_cham_dup",
	"ra_cua": "huong_dan_vao_bien",
}
const DEFAULTS := {
	"di_px": 64.0,
	"binh_khoi": {"so": 3, "mau": 10, "dan": 4},
	"loc_lua": {"mau": 20, "cham": 4, "bao_truoc": 1.0},
	"rom_chay": {"so": 4},
	"ne_toi_da": 3,
	"dung_vach": 0.3,
	"the": ["kim_da_tia", "tr_toc_danh", "moc_mau_cay"],
}
const HUC_MODE := 2   # ChargeAI.Mode.HUC (luồng B, ai/huc.gd)

var step: int = 0
var walked: float = 0.0
var last_pos: Vector2 = Vector2.INF
var rock_hint: bool = false
var cards_offered: bool = false
var fish_uid: int = 0
var fish_hint: bool = false
var dash_on: bool = false
var dash_hit: bool = false
var hits: int = 0
var dodged: bool = false
var dragon_done: bool = false


func step_name() -> String:
	return STEPS[clampi(step, 0, STEPS.size() - 1)]


static func cfg(world: World, key: String) -> Variant:
	var hd: Variant = world.room.room_row.get("huong_dan", null)
	if hd is Dictionary and (hd as Dictionary).has(key):
		var v: Variant = (hd as Dictionary)[key]
		var d: Variant = DEFAULTS.get(key)
		if v is Dictionary and d is Dictionary:
			var m: Dictionary = (d as Dictionary).duplicate()
			m.merge(v as Dictionary, true)
			return m
		return v
	return DEFAULTS.get(key)


func begin(world: World) -> void:
	step = 0
	last_pos = world.player.pos
	_hint(world, "di")


func _hint(world: World, key: String, pause: float = 0.0) -> void:
	world.push_event(Events.TUTORIAL_HINT, {"step": step_name(), "hint": str(HINTS.get(key, key)), "pause": pause})


func _advance(world: World) -> void:
	step += 1
	match step_name():
		"ban":
			_spawn(world, "binh_khoi", cfg(world, "binh_khoi"))
			_hint(world, "ban")
		"vach_do":
			var ck: Dictionary = cfg(world, "loc_lua")
			var e := _spawn_one(world, "loc_lua", ck, Vector2(Grid.W * Grid.TILE * 0.5, 96.0))
			if e != null:
				fish_uid = e.uid
				e.hp_floor = 1.0
		"hoa_rong":
			var p := world.player
			p.hp = p.hp_max
			p.long_khi = float(p.stats.get("lk_max", 100.0))
			world.push_event(Events.LONG_KHI_FULL)
			_spawn(world, "rom_chay", cfg(world, "rom_chay"))
			for e in world.enemies:
				if e.alive and e.kind == "rom_chay":
					e.hp_floor = 1.0
			_hint(world, "hoa_rong")
		"ra_cua":
			for e in world.enemies:
				if e.alive:
					world.vanish_enemy(e)
			world.room.open_door_after_tutorial(world)
			_hint(world, "ra_cua")


## World.damage_player: true = quái không gây sát thương lúc này (bước `hoa_rong` — người chơi đang học chạm đúp, không bị dồn tới 1 máu).
func protects_player() -> bool:
	return step_name() == "hoa_rong"


## `bullet_blocked` là đạn chạm đá / vật TRONG phòng (05 §7.1 "lần đầu một viên đạn chạm ĐÁ"): ô chặn không nằm trên viền lưới (tường bao,
## cửa) — quái bắn trượt thì đạn chạm tường bao trước, không được hiện câu nhắc lúc đó. Sự kiện không mang `cell` (chặn do kỹ năng) → không.
static func is_rock_block(ev: Dictionary) -> bool:
	var c: Variant = ev.get("cell")
	if not (c is Vector2i):
		return false
	var cell: Vector2i = c
	if cell.x <= 0 or cell.y <= 0 or cell.x >= Grid.W - 1 or cell.y >= Grid.H - 1:
		return false
	var t := int(ev.get("tile", Grid.WALL))
	return t == Grid.WALL or t == Grid.CRATE or t == Grid.OIL_JAR or t == Grid.CLAM


## Mỗi bước (RoomRunner.tick). Trả true khi người chơi vừa vào cửa (sang phòng 1).
func tick(world: World) -> bool:
	var p := world.player
	if p.hp < 1:
		p.hp = 1
	match step_name():
		"di":
			if last_pos.is_finite():
				walked += p.pos.distance_to(last_pos)
			last_pos = p.pos
			if walked >= float(cfg(world, "di_px")):
				_advance(world)
		"ban":
			if not rock_hint:
				for ev in world.pending_events():
					if ev["type"] == Events.BULLET_BLOCKED and str(ev.get("side", "")) == "enemy" and is_rock_block(ev):
						rock_hint = true
						_hint(world, "sau_da")
						break
			if not cards_offered and world.alive_enemy_count(true) == 0:
				cards_offered = true
				world.offer_fixed_cards(PackedStringArray(cfg(world, "the")))
			elif cards_offered and world.room.card_taken and not world.is_awaiting():
				_advance(world)
		"vach_do":
			_tick_fish(world)
		"hoa_rong":
			for ev in world.pending_events():
				if ev["type"] == Events.DRAGON_STARTED:
					_release_snails(world)
				elif ev["type"] == Events.DRAGON_ENDED:
					dragon_done = true
			# Story 007 (chơi thử trọn game 29/10 lỗi 5): tự đánh hạ hết quái lao trong ~2 s thì bước này bị qua khi người chơi chưa
			# Hóa Rồng — Rơm Cháy giữ 1 máu (`hp_floor`) tới lúc rồng hiện, nên bước chỉ qua khi đã Hóa Rồng.
			if dragon_done or (world.player.state == Player.State.DRAGON and world.alive_enemy_count(true) == 0):
				_advance(world)
		"ra_cua":
			return world.room.player_at_door(world)
	return false


## Rồng đã hiện: Rơm Cháy chết được (bỏ `hp_floor` của bước `hoa_rong`).
func _release_snails(world: World) -> void:
	for e in world.enemies:
		if e.kind == "rom_chay":
			e.hp_floor = 0.0


func _tick_fish(world: World) -> void:
	var fish := world.find_enemy(fish_uid)
	for ev in world.pending_events():
		match str(ev["type"]):
			Events.TELEGRAPH_STARTED:
				if not fish_hint and int(ev.get("owner", 0)) == fish_uid:
					fish_hint = true
					_hint(world, "vach_do", float(cfg(world, "dung_vach")))
			Events.PLAYER_HIT:
				if str(ev.get("owner_kind", "")) == "loc_lua":
					dash_hit = true
	if fish != null and fish.alive:
		var dashing := false
		for a in fish.ai:
			var m: Variant = a.get("mode")
			if m is int and int(m) == HUC_MODE:
				dashing = true
		if dashing and not dash_on:
			dash_on = true
			dash_hit = false
		elif not dashing and dash_on:
			dash_on = false
			if dash_hit:
				hits += 1
			if not dash_hit or hits >= int(cfg(world, "ne_toi_da")):
				dodged = true
				fish.hp_floor = 0.0
	if fish == null or not fish.alive:
		_advance(world)


func _spawn(world: World, kind: String, c: Dictionary) -> void:
	var used: Array[Vector2i] = []
	for i in int(c.get("so", 1)):
		var pt := Spawner.pick_point(world, false, used, "s", world.rng.spawn)
		if pt.x < 0:
			continue
		used.append(pt)
		_spawn_one(world, kind, c, Grid.cell_center(pt))


func _spawn_one(world: World, kind: String, c: Dictionary, at: Vector2) -> Enemy:
	if not world.rules.enemies.has(kind):
		return null
	var e := Spawner.make_enemy(world, kind, at, false)
	if c.has("bao_truoc"):
		# Vạch đỏ dài hơn (05 §7.1 bước 3b): dựng lại AI với tham số đè (chưa gọi setup — add_enemy gọi).
		var tp: Dictionary = (e.row.get("tham_so_ai", {}) as Dictionary).duplicate()
		tp["bao_truoc"] = c["bao_truoc"]
		var kinds: Variant = e.row.get("ai", "")
		e.ai.clear()
		for k: Variant in (kinds if kinds is Array else [kinds]):
			if str(k) != "":
				e.ai.append(EnemyAI.create(str(k), tp))
	if c.has("mau"):
		e.hp_max = float(c["mau"])
		e.hp = e.hp_max
	if c.has("dan"):
		e.bullet_damage = float(c["dan"])
	if c.has("cham"):
		e.contact_damage = float(c["cham"])
	world.add_enemy(e)
	return e


func hash_parts() -> Array:
	return [step, walked, last_pos, rock_hint, cards_offered, fish_uid, fish_hint, dash_on, dash_hit, hits, dodged, dragon_done]
