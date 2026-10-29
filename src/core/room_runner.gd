class_name RoomRunner
extends RefCounted
## Dựng và điều phối một phòng (docs/07 §6, docs/02 §1.1–§1.2): chọn sơ đồ, dựng Grid, đặt người chơi, rồi theo loại phòng:
##
## - `chien_dau` / `tinh_anh`: hiện đợt 1 (đợt 2 khi còn ≤ 2 quái hoặc sau 10 s) → hết quái → **sạch phòng**: xóa đạn địch, mở cửa,
##   +10 vỏ sò (phòng chiến đấu), mọi vỏ sò bay về người (0,6 s) → 1,0 s sau sạch phòng mời chọn thẻ → chạm cửa là sang phòng.
## - `mieu` (phòng 5, 15): không quái, cửa mở sẵn. Đứng trên mặt trống đồng dưới bàn thờ (cách tâm khối `M` ≤ `mieu.ban_kinh` 54 px) — hoặc
##   chạm cửa mà chưa dâng hương — thì World chờ quyết định `shrine` ("heal" 40% máu | "relic" Thần khí chưa có). Không chọn thẻ.
## - `phu` (phòng 10) / `trum` (phòng 20): hiện trùm (`chuong.trum_phu` / `trum`, assets/data/trum/<id>.json) ở điểm `B`, cửa đóng, Long Khí ≥ 50.
##   Trùm chết = sạch phòng (quái phụ tan): trùm phụ → hồi 20% máu, vỏ sò bay về, mời thẻ (cả 3 bậc Quý trở lên), mở cửa;
##   trùm chương → vỏ sò bay về, `thang_sau_giay` (1,5 s) sau thì thắng lượt. Chưa có dữ liệu trùm → chạy tạm như phòng chiến đấu.
## - `cho` (phòng 11, M2 — Market): không quái, cửa mở sẵn. Đứng gần thúng `C` (hoặc chạm cửa khi chưa ghé) thì World chờ `market`.
## - `huong_dan` (phòng 0, M2 — Tutorial): chỉ khi lượt có `cai_dat_luat.huong_dan`; các bước 05 §7.1, cửa mở ở bước cuối.
## - Loại lạ: chạy tạm như phòng chiến đấu (`placeholder = true`). Phòng `trum` thiếu dữ liệu trùm: chạy tạm, sạch phòng là thắng (sơ đồ trùm không có cửa).
## - **Phòng cuối lát cắt** (`World.is_slice_end_room`, `cai_dat_luat.het_sau` — M1 = 10): sạch phòng / hạ trùm phụ thì vỏ sò vẫn bay về,
##   nhưng không hồi máu trùm phụ, không mời thẻ, không mở cửa; sau `trum.thang_sau_giay` (trùm) hoặc `card_delay` (phòng thường) là hết lượt
##   `het_lat_cat` — nền Kết quả là chính phòng này (chơi thử M1 lượt 3, C2: trước đây dựng phòng 11 + hồi máu 88 → 100).
## Sơ đồ đặc biệt (`chuong.so_do_mieu/so_do_phu/so_do_trum`) chưa có trong assets/data/phong/ thì dùng sơ đồ dự phòng trong code (`fallback_rows`).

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
var wave_gap_left: int = -1      # story 007: bước nghỉ còn lại trước đợt kế (-1 = chưa nghỉ; Spawner.next_wave_rule G)
var wave_counts: Dictionary = {} # số quái mỗi loại đã rút trong phòng (mọi đợt) — `gioi_han` tính cho cả phòng (03 §3.1, 07 §6)
var wave1_center: Vector2 = Vector2.INF   # tâm điểm hiện đợt 1 (`chuong.dot2_nua_doi_dien`: đợt sau hiện ở nửa phòng đối diện)
var cleared: bool = false
var card_delay_steps: int = -1   # đếm tới lúc mời chọn thẻ (-1 = không chờ)
var card_taken: bool = false
var card_min_tier: String = ""   # "quy" sau trùm phụ (đổi thẻ rút lại cùng luật)
var placeholder: bool = false    # loại phòng lạ / thiếu dữ liệu trùm: chạy tạm như phòng chiến đấu
var last_kill_pos: Vector2 = Vector2(128, 208)   # chỗ rơi +10 vỏ sò sạch phòng
# Miếu
var shrine_pos: Vector2 = Vector2.INF
var shrine_used: bool = false
# Trùm
var boss_id: String = ""
var boss_uid: int = 0
var end_delay_steps: int = -1    # phòng trùm chương: đếm tới lúc thắng lượt
# Chợ (Market)
var market_pos: Vector2 = Vector2.INF
var market_opened: bool = false  # đã mở bảng Chợ ít nhất một lần
var market_done: bool = false    # đã "Đi tiếp" (rời Chợ)
var market_relic: String = ""    # Thần khí của món Chợ Lớn (rút lần mở đầu tiên)
var market_relic_drawn: bool = false
## Bối cảnh lần chọn thẻ đang chờ: "" (sau phòng), "market" (món kỹ năng Quý ở Chợ — chọn xong quay lại Chợ), "co_dinh" (phòng 0, không đổi thẻ).
var card_context: String = ""
var card_count: int = 3          # số thẻ mỗi lần rút (Bốn Phương: 4 sau trùm phụ; Chợ: 2)
# Phòng 0
var tutorial: Tutorial = null


## Chọn sơ đồ chiến đấu cho phòng hiện tại: phòng 1 = `so_do_phong_1`; còn lại luồng `map`, ưu tiên sơ đồ không có trong 8 phòng chiến
## đấu gần nhất, không được thì không trùng 5 gần nhất (02 §1.1), không được nữa thì cả bể (`RECENT_TIERS`).
## `chuong.yeu_to_tu_phong` ({ký tự vật thể: phòng đầu tiên}, THIET_KE_MAN §3.7, vắng = không lọc): sơ đồ chỉ được rút khi mọi ký tự vật
## thể trong lưới của nó đã mở ở phòng này (lọc trước luật "5 gần nhất"; lọc hết thì bỏ lọc). M2: `so_do_tu_phong` (phòng sớm nhất của
## từng sơ đồ), `cap_toi_da_theo_phong`, `tranh_khuon_lien_ke`; rồi rút theo trọng số `trong_so_so_do` (`map_weights`).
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
	# M2 (đề nghị G, THIET_KE_MAN §5.8): `chuong.so_do_tu_phong` {sơ đồ: phòng sớm nhất được rút} (vắng = 1), lọc cùng chỗ mốc mở yếu tố.
	var from_room: Variant = ch.get("so_do_tu_phong")
	if from_room is Dictionary and not (from_room as Dictionary).is_empty():
		var early: Array = []
		for m: Variant in pool:
			if int((from_room as Dictionary).get(str(m), 1)) <= state.room_index:
				early.append(m)
		if not early.is_empty():
			pool = early
	# M2 (đề xuất của G, THIET_KE_MAN §3.7): cấp sơ đồ ≤ `cap_toi_da_theo_phong[r − 1]` (0 / thiếu = không lọc), rồi không cùng `khuon`
	# với phòng chiến đấu liền trước (`tranh_khuon_lien_ke`). Mỗi lọc mà lọc hết thì bỏ lọc đó.
	var caps: Variant = ch.get("cap_toi_da_theo_phong")
	if caps is Array and state.room_index - 1 < (caps as Array).size():
		var cap := int((caps as Array)[state.room_index - 1])
		if cap > 0:
			var ok: Array = []
			for m: Variant in pool:
				if int(rules.room(str(m)).get("cap", 1)) <= cap:
					ok.append(m)
			if not ok.is_empty():
				pool = ok
	if bool(ch.get("tranh_khuon_lien_ke", false)) and not state.recent_maps.is_empty():
		var prev_shape := str(rules.room(str(state.recent_maps[state.recent_maps.size() - 1])).get("khuon", ""))
		if prev_shape != "":
			var diff: Array = []
			for m: Variant in pool:
				if str(rules.room(str(m)).get("khuon", "")) != prev_shape:
					diff.append(m)
			if not diff.is_empty():
				pool = diff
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
	# `chuong.trong_so_so_do` (THIET_KE_MAN §3.7): nhân trọng số rút. Mọi trọng số bằng nhau → rút đều như M1 (cùng một lần `randi_range`,
	# giữ nguyên chuỗi rút của các phòng không có luật trọng số); khác nhau → một lần `randf` trên tổng trọng số. Cùng luồng `map`.
	var weights := map_weights(rules, ch, state.room_index, choices)
	var uniform := true
	for wv: float in weights:
		if not is_equal_approx(wv, weights[0]):
			uniform = false
			break
	if uniform:
		return str(choices[rng.randi_range(0, choices.size() - 1)])
	var total := 0.0
	for wv: float in weights:
		total += wv
	var roll := rng.randf() * total
	var last_pos := 0
	for i in choices.size():
		if weights[i] <= 0.0:
			continue   # trọng số 0 (`nhan` 0) = không rút ở phòng này
		last_pos = i
		roll -= weights[i]
		if roll < 0.0:
			return str(choices[i])
	return str(choices[last_pos])   # sai số làm tròn: sơ đồ trọng số dương cuối cùng


## Trọng số rút từng sơ đồ trong `choices` ở phòng `r` theo `chuong.trong_so_so_do`: mảng luật `{phong: [đầu, cuối], cap?, so_do?, nhan}`
## (`so_do` là id hoặc mảng id; luật khớp khi phòng trong khoảng và khớp mọi điều kiện có mặt). Các luật khớp nhân dồn; vắng = 1.
## Trọng số ≤ 0 coi như 0 nhưng nếu mọi sơ đồ về 0 thì trả 1 hết (không để rỗng bể).
static func map_weights(rules: RulesData, ch: Dictionary, r: int, choices: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(choices.size())
	out.fill(1.0)
	var spec: Variant = ch.get("trong_so_so_do")
	if not (spec is Array) or (spec as Array).is_empty():
		return out
	var any_pos := false
	for i in choices.size():
		var id := str(choices[i])
		var wv := 1.0
		for e: Variant in spec:
			if not (e is Dictionary):
				continue
			var d: Dictionary = e
			var span: Variant = d.get("phong", [])
			if span is Array and (span as Array).size() >= 2:
				if r < int((span as Array)[0]) or r > int((span as Array)[1]):
					continue
			if d.has("cap") and int(rules.room(id).get("cap", 1)) != int(d["cap"]):
				continue
			if d.has("so_do"):
				var want: Variant = d["so_do"]
				if want is Array:
					if not (want as Array).has(id):
						continue
				elif str(want) != id:
					continue
			wv *= float(d.get("nhan", 1.0))
		out[i] = maxf(wv, 0.0)
		if out[i] > 0.0:
			any_pos = true
	if not any_pos:
		out.fill(1.0)
	return out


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
		"cho":
			id = str(rules.chapter(st.chapter).get("so_do_cho", ""))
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
	if state.room_index == 0:
		return "huong_dan"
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
		"cho":
			rows[6] = "#......CC......#"
			rows[7] = "#......CC......#"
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
		"cho":
			_enter_market(world)
		"huong_dan":
			_enter_tutorial(world)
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
	wave_budgets = Spawner.wave_budgets(rules, st.room_index, budget_type, waves_total, rules.chapter(st.chapter))
	var bk := float(st.challenge_mod("ngan_sach", 1.0))   # "Bầy đông" (thử thách ngày): ngân sách ×1,4
	if bk != 1.0:
		for i in wave_budgets.size():
			wave_budgets[i] = maxi(1, roundi(float(wave_budgets[i]) * bk))
	wave_index = 0
	wave_steps = 0
	wave_gap_left = -1
	wave_counts = {}
	wave1_center = Vector2.INF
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


func _enter_market(world: World) -> void:
	_setup_grid(world, _special_rows(world, "so_do_cho", "cho"))
	waves_total = 0
	wave_index = 0
	cleared = true
	card_taken = true
	world.grid.door_open = true
	market_pos = Grid.cells_center(world.grid.market_cells) if not world.grid.market_cells.is_empty() else Vector2.INF
	_started(world)
	push_door_opened(world)


## Phòng 0 (05 §7.1): sơ đồ `chuong.so_do_huong_dan` (mặc định `c0_huong_dan`), cửa đóng tới bước cuối của Tutorial.
func _enter_tutorial(world: World) -> void:
	var id := str(world.rules.chapter(world.state.chapter).get("so_do_huong_dan", "c0_huong_dan"))
	var rows: Array = []
	if world.rules.has_room(id):
		map_id = id
		room_row = world.rules.room(id)
		rows = room_row.get("luoi", [])
	else:
		map_id = "_du_phong_huong_dan"
		room_row = {"id": map_id, "loai": "huong_dan"}
		rows = fallback_rows("huong_dan")
	_setup_grid(world, rows)
	waves_total = 0
	wave_index = 0
	cleared = false
	card_taken = false
	_started(world)
	tutorial = Tutorial.new()
	tutorial.begin(world)


## Tutorial gọi ở bước cuối: sạch phòng 0 (vỏ sò bay về, cửa mở) — không mời thẻ (thẻ phòng 0 đã chọn ở bước 2).
func open_door_after_tutorial(world: World) -> void:
	cleared = true
	world.clear_enemy_bullets("sach_phong")
	_clear_telegraphs(world)
	world.grid.door_open = true
	world.push_event(Events.ROOM_CLEARED, {"room": world.state.room_index, "room_type": room_type})
	push_door_opened(world)
	world.attract_pickups()


## Người chơi đang đứng ở ô cửa đã mở (và World không chờ quyết định).
func player_at_door(world: World) -> bool:
	return _at_open_door(world)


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
	world.player.shield_hits = MetaEffects.boss_shield_hits(world.rules, world.state)   # Trống Hộ Mệnh (04 §3)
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
	var away := Vector2.INF
	if wave_index > 0 and bool(rules.chapter(world.state.chapter).get("dot2_nua_doi_dien", false)):
		away = wave1_center
	var cells: Array[Vector2i] = []
	var n := Spawner.spawn_wave(world, units, room_row, away, cells)
	if wave_index == 0:
		wave1_center = Spawner.cells_center(cells)
	wave_index += 1
	wave_steps = 0
	wave_gap_left = -1
	world.push_event(Events.WAVE_SPAWNED, {"wave": wave_index, "count": n})


func is_boss_room() -> bool:
	return boss_uid != 0


func is_shrine_room() -> bool:
	return room_type == "mieu"


func is_market_room() -> bool:
	return room_type == "cho"


func is_tutorial_room() -> bool:
	return room_type == "huong_dan"


## Chỗ người chơi nên đi tới (bot, DemoPilot, gợi ý): bàn thờ khi Miếu chưa dâng hương; thúng khi Chợ chưa rời; cửa khi cửa đã mở;
## Vector2.INF nếu đang đánh.
func goal_point(world: World) -> Vector2:
	if is_shrine_room() and not shrine_used and shrine_pos.is_finite():
		return shrine_pos
	if is_market_room() and not market_done and market_pos.is_finite():
		return market_pos
	if world.grid.door_open and not world.grid.door_cells.is_empty():
		return Grid.cell_center(world.grid.door_cells[int(world.grid.door_cells.size() / 2.0)])
	return Vector2.INF


## Mỗi bước (sau va chạm). Trả true nếu người chơi vừa đi vào cửa (World chuyển phòng).
func tick(world: World) -> bool:
	if is_shrine_room():
		return _tick_shrine(world)
	if is_market_room():
		return _tick_market(world)
	if is_tutorial_room() and tutorial != null:
		if world.is_awaiting():
			return false
		return tutorial.tick(world)
	if not cleared:
		wave_steps += 1
		if is_boss_room():
			var b := world.find_enemy(boss_uid)
			if b == null or not b.alive:
				_on_boss_defeated(world)
			return false
		if wave_index < waves_total:
			var alive := world.alive_enemy_count(false)
			var nw := Spawner.next_wave_rule(world.rules, world.state.room_index)
			if wave_steps >= World.steps(nw.y) or wave_gap_left == 0:
				_spawn_next_wave(world)
			elif wave_gap_left > 0:
				wave_gap_left -= 1
			elif alive <= int(nw.x):
				var gap := World.steps(nw.z)
				if gap > 0:
					wave_gap_left = gap
				else:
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
	return world.grid.door_open and not world.is_awaiting() and in_door_reach(world.grid, world.player.pos)


## Vùng chạm cửa (story 007 — chơi thử trọn game 29/10 A lỗi 6 / B lỗi 8: đứng trong khung cửa rồi vẫn phải đẩy thêm): tâm người chơi trong
## ô cửa `D` nới DOOR_REACH_PX px mỗi phía (khung cửa vẽ thấp hơn hàng 0; tường cạnh cửa giữ tâm người chơi cách mép ô cửa `hb_tuong`).
## Ví dụ: cửa ô (10, 0) → (168, 20) trong vùng, (168, 24) ngoài.
const DOOR_REACH_PX := 6.0


static func in_door_reach(g: Grid, pos: Vector2) -> bool:
	for c in g.door_cells:
		var r := Rect2(Vector2(c.x * Grid.TILE, c.y * Grid.TILE), Vector2(Grid.TILE, Grid.TILE)).grow(DOOR_REACH_PX)
		if r.has_point(pos):
			return true
	return false


func _tick_shrine(world: World) -> bool:
	if world.is_awaiting():
		return false
	if not shrine_used:
		if shrine_in_reach(world) or in_door_reach(world.grid, world.player.pos):
			world.begin_shrine()
		return false
	return _at_open_door(world)


func _tick_market(world: World) -> bool:
	if world.is_awaiting():
		return false
	if not market_done:
		var at_door := in_door_reach(world.grid, world.player.pos)
		if market_in_reach(world) or (at_door and not market_opened):
			Market.open(world)
			return false
		if not at_door:
			return false
	return _at_open_door(world)


## Bán kính mở Chợ quanh tâm khối thúng `C` (`kinh_te.cho.ban_kinh`, 48 px).
static func market_radius(world: World) -> float:
	return world.rules.econ("cho/ban_kinh", 48.0)


func market_in_reach(world: World) -> bool:
	if not market_pos.is_finite():
		return false
	var r := market_radius(world)
	return market_pos.distance_squared_to(world.player.pos) <= r * r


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
	if room_type in COMBAT_TYPES:
		var heal := MetaEffects.room_clear_heal(world.rules, world.state)   # Hơi Biển (04 §3)
		if heal > 0:
			world.heal_player(heal)
	if room_type == "trum":
		# Phòng trùm chưa có dữ liệu trùm (placeholder): sơ đồ trùm không có cửa → sạch phòng là thắng (như hạ trùm).
		world.grid.door_open = false
		end_delay_steps = maxi(1, World.steps(world.rules.b("trum/thang_sau_giay", 1.5)))
	elif slice_end:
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
		var pct := MetaEffects.sub_boss_heal_pct(world.rules, world.state, world.rules.p("trum_phu_hoi_mau", 0.2))   # + Nghỉ Chân
		world.heal_player(roundi(float(world.player.hp_max) * pct))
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
	return [room_type, map_id, waves_total, wave_index, wave_steps, wave_gap_left, cleared, card_delay_steps, card_taken, card_min_tier,
		placeholder, last_kill_pos, shrine_pos, shrine_used, boss_id, boss_uid, end_delay_steps, World.canonical(wave_counts), wave1_center,
		market_pos, market_opened, market_done, market_relic, market_relic_drawn, card_context, card_count,
		tutorial.hash_parts() if tutorial != null else null]
