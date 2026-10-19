class_name RoomRunner
extends RefCounted
## Dựng và điều phối một phòng (docs/07 §6, docs/02 §1.1–§1.2): chọn sơ đồ, dựng Grid, đặt người chơi, rồi theo loại phòng:
##
## - `chien_dau` / `tinh_anh`: hiện đợt 1 (đợt 2 khi còn ≤ 2 quái hoặc sau 10 s) → hết quái → **sạch phòng**: xóa đạn địch, mở cửa,
##   +10 vỏ sò (phòng chiến đấu), mọi vỏ sò bay về người (0,6 s) → 1,0 s sau sạch phòng mời chọn thẻ → chạm cửa là sang phòng.
## - `mieu` (phòng 5, 15): không quái, cửa mở sẵn. Đứng trên mặt trống đồng dưới bàn thờ (cách tâm khối `M` ≤ `mieu.ban_kinh` 54 px) — hoặc
##   chạm cửa mà chưa dâng hương — thì World chờ quyết định `shrine` ("heal" 40% máu | "relic" Thần khí chưa có). Không chọn thẻ.
## - `phu` (phòng 10) / `trum` (phòng 20): hiện trùm (`chuong.trum_phu` / `trum`, data/trum/<id>.json) ở điểm `B`, cửa đóng, Long Khí ≥ 50.
##   Trùm chết = sạch phòng (quái phụ tan): trùm phụ → hồi 20% máu, vỏ sò bay về, mời thẻ (cả 3 bậc Quý trở lên), mở cửa;
##   trùm chương → vỏ sò bay về, `thang_sau_giay` (1,5 s) sau thì thắng lượt. Chưa có dữ liệu trùm → chạy tạm như phòng chiến đấu.
## - `cho` (phòng 11, M2) và loại lạ: chạy tạm như phòng chiến đấu (`placeholder = true`).
## - **Phòng cuối lát cắt** (`World.is_slice_end_room`, `cai_dat_luat.het_sau` — M1 = 10): sạch phòng / hạ trùm phụ thì vỏ sò vẫn bay về,
##   nhưng không hồi máu trùm phụ, không mời thẻ, không mở cửa; sau `trum.thang_sau_giay` (trùm) hoặc `card_delay` (phòng thường) là hết lượt
##   `het_lat_cat` — nền Kết quả là chính phòng này (chơi thử M1 lượt 3, C2: trước đây dựng phòng 11 + hồi máu 88 → 100).
## Sơ đồ đặc biệt (`chuong.so_do_mieu/so_do_phu/so_do_trum`) chưa có trong data/phong/ thì dùng sơ đồ dự phòng trong code (`fallback_rows`).

## Nhớ 8 sơ đồ chiến đấu gần nhất (= mọi phòng chiến đấu 1–10 của chương): ưu tiên sơ đồ **chưa gặp** trong 8 phòng gần nhất, hết thì
## lùi về luật "không trùng 5 gần nhất" (02 §1.1), hết nữa mới rút cả bể (chơi thử 19/10 T7: phòng 1 và 8 cùng c1_01).
const RECENT_LIMIT := 8
const RECENT_TIERS: Array[int] = [8, 5, 0]
const COMBAT_TYPES: PackedStringArray = ["chien_dau", "tinh_anh"]

var room_type: String = "chien_dau"
var map_id: String = ""
var room_row: Dictionary = {}
var waves_total: int = 1
var wave_index: int = 0          # số đợt đã hiện
var wave_budgets: PackedInt32Array = PackedInt32Array()
var wave_steps: int = 0          # số bước kể từ đợt gần nhất
var wave_counts: Dictionary = {} # số quái mỗi loại đã rút trong phòng (mọi đợt) — `gioi_han` tính cho cả phòng (03 §3.1, 07 §6)
var cleared: bool = false
var card_delay_steps: int = -1   # đếm tới lúc mời chọn thẻ (-1 = không chờ)
var card_taken: bool = false
var card_min_tier: String = ""   # "quy" sau trùm phụ (đổi thẻ rút lại cùng luật)
var placeholder: bool = false    # loại phòng chưa làm (Chợ M2) / thiếu dữ liệu trùm: chạy tạm như phòng chiến đấu
var last_kill_pos: Vector2 = Vector2(128, 208)   # chỗ rơi +10 vỏ sò sạch phòng
# Miếu
var shrine_pos: Vector2 = Vector2.INF
var shrine_used: bool = false
# Trùm
var boss_id: String = ""
var boss_uid: int = 0
var end_delay_steps: int = -1    # phòng trùm chương: đếm tới lúc thắng lượt


## Chọn sơ đồ chiến đấu cho phòng hiện tại: phòng 1 = `so_do_phong_1`; còn lại luồng `map`, ưu tiên sơ đồ không có trong 8 phòng chiến
## đấu gần nhất, không được thì không trùng 5 gần nhất (02 §1.1), không được nữa thì cả bể (`RECENT_TIERS`).
## `chuong.yeu_to_tu_phong` ({ký tự vật thể: phòng đầu tiên}, THIET_KE_MAN §3.7, vắng = không lọc): sơ đồ chỉ được rút khi mọi ký tự vật
## thể trong lưới của nó đã mở ở phòng này (lọc trước luật "5 gần nhất"; lọc hết thì bỏ lọc).
static func pick_map(rules: RulesData, state: RunState, rng: RandomNumberGenerator) -> String:
	var ch := rules.chapter(state.chapter)
	if state.room_index == 1:
		return str(ch.get("so_do_phong_1", ""))
	var pool: Array = ch.get("so_do_chien_dau", [])
	var unlock: Variant = ch.get("yeu_to_tu_phong")
	if unlock is Dictionary and not (unlock as Dictionary).is_empty():
		var open: Array = []
		for m: Variant in pool:
			if map_unlocked(rules, str(m), unlock, state.room_index):
				open.append(m)
		if not open.is_empty():
			pool = open
	var choices: Array = []
	var recent: Array = state.recent_maps
	for lim in RECENT_TIERS:
		var tail := recent.slice(maxi(0, recent.size() - lim)) if lim > 0 else []
		for m: Variant in pool:
			if not tail.has(m):
				choices.append(m)
		if not choices.is_empty():
			break
	if choices.is_empty():
		return str(ch.get("so_do_phong_1", ""))
	return str(choices[rng.randi_range(0, choices.size() - 1)])


## Đoán sơ đồ của phòng kế (để view nạp trước nền HD lúc cửa mở — giao-viec F → A, ~92 ms dựng phòng trên Mac). Không tiêu RNG:
## rút trên bản sao `rng.map` (giữa lúc cửa mở và đầu phòng kế không ai rút `map`), nên kết quả trùng với `pick_map` thật; "" nếu
## không đoán được (hết lát cắt, sơ đồ dự phòng). Chỉ là gợi ý cho view — lõi không đọc lại.
static func predict_next_map(world: World) -> String:
	if world.is_slice_end_room():
		return ""
	var st := world.state
	var rules := world.rules
	st.room_index += 1
	var kind := room_type_of(rules, st)
	var id := ""
	match kind:
		"mieu":
			id = str(rules.chapter(st.chapter).get("so_do_mieu", ""))
		"phu":
			id = str(rules.chapter(st.chapter).get("so_do_phu", ""))
		"trum":
			id = str(rules.chapter(st.chapter).get("so_do_trum", ""))
		_:
			var r := RandomNumberGenerator.new()
			r.seed = world.rng.map.seed
			r.state = world.rng.map.state
			id = pick_map(rules, st, r)
	st.room_index -= 1
	return id if rules.has_room(id) else ""


## Id trùm / trùm phụ của phòng kế (`chuong.trum_phu` / `trum`) nếu phòng kế là `phu` / `trum` — "" nếu không (hoặc hết lát cắt).
## Chỉ là gợi ý cho view nạp trước hình trùm.
static func predict_next_boss(world: World) -> String:
	if world.is_slice_end_room():
		return ""
	var st := world.state
	st.room_index += 1
	var kind := room_type_of(world.rules, st)
	st.room_index -= 1
	var key := {"phu": "trum_phu", "trum": "trum"}.get(kind, "") as String
	return "" if key == "" else str(world.rules.chapter(st.chapter).get(key, ""))


## Mọi ký tự vật thể (khóa của `unlock`) có trong lưới sơ đồ `id` đã mở ở phòng `room` chưa.
static func map_unlocked(rules: RulesData, id: String, unlock: Dictionary, room: int) -> bool:
	var rows: Array = rules.room(id).get("luoi", [])
	for k: Variant in unlock:
		var ch := str(k)
		if int(unlock[k]) <= room:
			continue
		for row: Variant in rows:
			if str(row).contains(ch):
				return false
	return true


static func room_type_of(rules: RulesData, state: RunState) -> String:
	var order: Array = rules.chapter(state.chapter).get("thu_tu_phong", [])
	var i := state.room_index - 1
	if i >= 0 and i < order.size():
		return str(order[i])
	return "chien_dau"


## Sơ đồ dự phòng (khi luồng G chưa thêm `chung_mieu`, `c1_phu`, `c1_tru`): đúng luật 07 §6 cho từng `loai`.
static func fallback_rows(kind: String) -> Array:
	var rows: Array = []
	for y in 26:
		if y == 0:
			rows.append("######DDD#######" if kind != "trum" else "################")
		elif y == 25:
			rows.append("################")
		elif y == 24:
			rows.append("#.......P......#")
		else:
			rows.append("#..............#")
	match kind:
		"mieu":
			rows[6] = "#......MM......#"
			rows[7] = "#......MM......#"
		"phu":
			for y in range(8, 18):
				rows[y] = "#....~~~~~~....#"
			rows[5] = "#.......B......#"
		"trum":
			for y in range(1, 9):
				rows[y] = "#~~~~~~~~~~~~~~#"
			rows[10] = "#.......B......#"
			rows[23] = "#L............L#"
	return rows


## Dựng phòng vào World (gọi từ World._build_room, sau khi đã chụp trạng thái đầu phòng).
func enter(world: World) -> void:
	room_type = room_type_of(world.rules, world.state)
	match room_type:
		"mieu":
			_enter_shrine(world)
		"phu", "trum":
			if world.rules.boss(_boss_id_for(world, room_type)).is_empty():
				placeholder = true
				_enter_combat(world)
			else:
				_enter_boss(world)
		"chien_dau", "tinh_anh":
			_enter_combat(world)
		_:
			placeholder = true
			_enter_combat(world)


func _boss_id_for(world: World, kind: String) -> String:
	return str(world.rules.chapter(world.state.chapter).get("trum_phu" if kind == "phu" else "trum", ""))


func _setup_grid(world: World, rows: Array) -> void:
	world.grid = Grid.from_rows(rows)
	world.grid.door_open = false
	world.nav.invalidate()
	world.props = Props.new()
	world.props.setup(world, room_row)
	world.player.reset_for_room(Grid.cell_center(world.grid.player_start))


func _started(world: World) -> void:
	world.push_event(Events.ROOM_STARTED, {"room": world.state.room_index, "map_id": map_id, "room_type": room_type,
		"placeholder": placeholder})


func _enter_combat(world: World) -> void:
	var rules := world.rules
	var st := world.state
	map_id = pick_map(rules, st, world.rng.map)
	st.recent_maps.append(map_id)
	while st.recent_maps.size() > RECENT_LIMIT:
		st.recent_maps.remove_at(0)
	room_row = rules.room(map_id)
	_setup_grid(world, room_row.get("luoi", []))
	var waves_cfg: Array = rules.chapter(st.chapter).get("so_dot", [])
	waves_total = 1
	if st.room_index - 1 < waves_cfg.size():
		waves_total = maxi(1, int(waves_cfg[st.room_index - 1]))
	var budget_type := room_type if not placeholder else "chien_dau"
	wave_budgets = Spawner.wave_budgets(rules, st.room_index, budget_type, waves_total)
	wave_index = 0
	wave_steps = 0
	wave_counts = {}
	cleared = false
	card_delay_steps = -1
	card_taken = false
	_started(world)
	_spawn_next_wave(world)


## Sơ đồ đặc biệt của chương (khóa `so_do_mieu` / `so_do_phu` / `so_do_trum`); thiếu thì dự phòng.
func _special_rows(world: World, key: String, kind: String) -> Array:
	var id := str(world.rules.chapter(world.state.chapter).get(key, ""))
	if world.rules.has_room(id):
		map_id = id
		room_row = world.rules.room(id)
		return room_row.get("luoi", [])
	map_id = "_du_phong_" + kind
	room_row = {"id": map_id, "loai": kind}
	return fallback_rows(kind)


func _enter_shrine(world: World) -> void:
	_setup_grid(world, _special_rows(world, "so_do_mieu", "mieu"))
	waves_total = 0
	wave_index = 0
	cleared = true
	card_taken = true
	world.grid.door_open = true
	shrine_pos = Grid.cells_center(world.grid.shrine_cells)
	_started(world)
	push_door_opened(world)


func _enter_boss(world: World) -> void:
	var is_sub := room_type == "phu"
	boss_id = _boss_id_for(world, room_type)
	_setup_grid(world, _special_rows(world, "so_do_phu" if is_sub else "so_do_trum", room_type))
	waves_total = 0
	wave_index = 0
	cleared = false
	_started(world)
	var g := world.grid
	var at := Grid.cell_center(g.boss_points[0]) if not g.boss_points.is_empty() else Vector2(Grid.W * Grid.TILE * 0.5, 120.0)
	var e := Spawner.make_boss(world, boss_id, at, is_sub)
	world.add_enemy(e)
	boss_uid = e.uid
	world.boss_uid = e.uid
	LongKhi.on_boss_room(world)
	world.push_event(Events.BOSS_APPEARED, {"uid": e.uid, "kind": e.kind, "sub_boss": is_sub, "hp_max": e.hp_max,
		"thresholds": e.phase_thresholds})


func _spawn_next_wave(world: World) -> void:
	if wave_index >= waves_total:
		return
	var rules := world.rules
	var kinds := Spawner.allowed_kinds(rules, rules.chapter(world.state.chapter), room_row, world.state.room_index)
	var units := Spawner.plan_wave(rules, kinds, room_row, wave_budgets[wave_index], world.rng.spawn, wave_counts)
	for id in units:
		wave_counts[id] = int(wave_counts.get(id, 0)) + 1
	var n := Spawner.spawn_wave(world, units, room_row)
	wave_index += 1
	wave_steps = 0
	world.push_event(Events.WAVE_SPAWNED, {"wave": wave_index, "count": n})


func is_boss_room() -> bool:
	return boss_uid != 0


func is_shrine_room() -> bool:
	return room_type == "mieu"


## Chỗ người chơi nên đi tới (bot, DemoPilot, gợi ý): bàn thờ khi Miếu chưa dâng hương; cửa khi cửa đã mở; Vector2.INF nếu đang đánh.
func goal_point(world: World) -> Vector2:
	if is_shrine_room() and not shrine_used and shrine_pos.is_finite():
		return shrine_pos
	if world.grid.door_open and not world.grid.door_cells.is_empty():
		return Grid.cell_center(world.grid.door_cells[int(world.grid.door_cells.size() / 2.0)])
	return Vector2.INF


## Mỗi bước (sau va chạm). Trả true nếu người chơi vừa đi vào cửa (World chuyển phòng).
func tick(world: World) -> bool:
	if is_shrine_room():
		return _tick_shrine(world)
	if not cleared:
		wave_steps += 1
		if is_boss_room():
			var b := world.find_enemy(boss_uid)
			if b == null or not b.alive:
				_on_boss_defeated(world)
			return false
		if wave_index < waves_total:
			var alive := world.alive_enemy_count(false)
			if alive <= int(world.rules.b("dot2_khi_con_toi_da", 2.0)) or wave_steps >= World.steps(world.rules.b("dot2_sau_giay", 10.0)):
				_spawn_next_wave(world)
		elif world.alive_enemy_count(true) == 0:
			_on_cleared(world)
		return false
	if end_delay_steps > 0:
		end_delay_steps -= 1
		if end_delay_steps == 0:
			end_delay_steps = -1
			world.win_run()
		return false
	if card_delay_steps > 0:
		card_delay_steps -= 1
		if card_delay_steps == 0:
			card_delay_steps = -1
			world.offer_cards(card_min_tier)
		return false
	return _at_open_door(world)


func _at_open_door(world: World) -> bool:
	if world.grid.door_open and not world.is_awaiting():
		var c := Grid.cell_of(world.player.pos)
		if world.grid.door_cells.has(c):
			return true
	return false


func _tick_shrine(world: World) -> bool:
	if world.is_awaiting():
		return false
	if not shrine_used:
		if shrine_in_reach(world) or world.grid.door_cells.has(Grid.cell_of(world.player.pos)):
			world.begin_shrine()
		return false
	return _at_open_door(world)


## Bán kính vùng dâng hương quanh tâm khối bàn thờ `M` (`nguoi_choi.mieu.ban_kinh`, 54 px). Vùng = mặt trống đồng nướng dưới bàn thờ
## (kgd_phong.py `_san_mieu`: r 3,5 ô = 56 px): đứng trên đĩa là mở, không phải dí ngón vào bàn thờ (Pixel 3 lượt 3 §4 số 7: nhả ngón
## trên đĩa — cách ô `M` gần nhất 24–48 px — thì không mở). WorldView vẽ vòng gợi ý đúng vòng này.
static func shrine_radius(world: World) -> float:
	return world.rules.p("mieu/ban_kinh", 54.0)


## Người chơi đang trong vùng dâng hương của Miếu (cách tâm bàn thờ ≤ `shrine_radius`).
func shrine_in_reach(world: World) -> bool:
	if not shrine_pos.is_finite():
		return false
	var r := shrine_radius(world)
	return shrine_pos.distance_squared_to(world.player.pos) <= r * r


## Cửa mở: báo view sơ đồ + trùm phòng kế (nạp trước nền HD và hình trùm, khỏi khựng lúc vào phòng).
func push_door_opened(world: World) -> void:
	world.push_event(Events.DOOR_OPENED, {"cells": world.grid.door_cells.duplicate(), "next_map": predict_next_map(world),
		"next_boss": predict_next_boss(world)})


## Sạch phòng chiến đấu (02 §1.2 "khoảnh khắc thở").
func _on_cleared(world: World) -> void:
	cleared = true
	world.clear_enemy_bullets("sach_phong")
	_clear_telegraphs(world)
	world.props.on_room_cleared(world)
	var slice_end := world.is_slice_end_room()
	world.grid.door_open = not slice_end
	world.push_event(Events.ROOM_CLEARED, {"room": world.state.room_index, "room_type": room_type})
	if not slice_end:
		push_door_opened(world)
	if world.skill_effects != null and world.skill_effects.has_method("on_room_clear"):
		world.skill_effects.call("on_room_clear", world)
	world.drop_shells(last_kill_pos, int(world.rules.econ("vo_so_trong_luot/sach_phong", 10.0)))
	world.attract_pickups()
	if slice_end:
		end_delay_steps = card_delay(world)   # hết lát cắt: vỏ sò bay về xong thì Kết quả (không thẻ)
	else:
		card_delay_steps = card_delay(world)


## Trùm chết (02 §14: trùm chết là sạch, quái còn lại tan).
func _on_boss_defeated(world: World) -> void:
	cleared = true
	for e in world.enemies:
		if e.alive:
			world.vanish_enemy(e)
	world.clear_enemy_bullets("sach_phong")
	_clear_telegraphs(world)
	world.props.on_room_cleared(world)
	world.push_event(Events.ROOM_CLEARED, {"room": world.state.room_index, "room_type": room_type})
	if world.skill_effects != null and world.skill_effects.has_method("on_room_clear"):
		world.skill_effects.call("on_room_clear", world)
	world.attract_pickups()
	if world.is_slice_end_room():
		end_delay_steps = maxi(1, World.steps(world.rules.b("trum/thang_sau_giay", 1.5)))
	elif room_type == "phu":
		world.heal_player(roundi(float(world.player.hp_max) * world.rules.p("trum_phu_hoi_mau", 0.2)))
		world.grid.door_open = true
		push_door_opened(world)
		card_min_tier = Skills.QUY
		card_delay_steps = card_delay(world)
	else:
		end_delay_steps = maxi(1, World.steps(world.rules.b("trum/thang_sau_giay", 1.5)))


## Sạch phòng xóa báo trước của quái; vòng đỏ của vò dầu đang cháy giữ lại (vò vẫn nổ — Props).
func _clear_telegraphs(world: World) -> void:
	var keep_uids := world.props.telegraph_uids()
	var keep: Array[Telegraph] = []
	for t in world.telegraphs:
		if keep_uids.has(t.uid):
			keep.append(t)
	world.telegraphs = keep


## Độ trễ lật thẻ sau sạch phòng / hạ trùm phụ (02 §1.2): thời gian hút vỏ sò (`kinh_te.vo_so_trong_luot.hut_giay`, 0,6 s)
## + `ngan_sach.the_sau_khi_hut` (0,4 s) — đổi `hut_giay` thì thẻ vẫn lật đúng 0,4 s sau khi hút xong.
static func card_delay(world: World) -> int:
	var attract := World.steps(world.rules.econ("vo_so_trong_luot/hut_giay", 0.6))
	return maxi(1, attract + World.steps(world.rules.b("the_sau_khi_hut", 0.4)))


func hash_parts() -> Array:
	return [room_type, map_id, waves_total, wave_index, wave_steps, cleared, card_delay_steps, card_taken, card_min_tier,
		placeholder, last_kill_pos, shrine_pos, shrine_used, boss_id, boss_uid, end_delay_steps, World.canonical(wave_counts)]
