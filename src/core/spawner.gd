class_name Spawner
extends RefCounted
## Rút đợt quái theo ngân sách phòng và đặt quái vào điểm hiện (docs/02 §8, docs/07 §6). Mọi số ở assets/data/ngan_sach.json.
## Chỉ dùng luồng RNG `spawn`. Bầy (`bay_dan`) chung một `group` (rơi vỏ sò một lần ở con cuối). Trùm: `make_boss` (assets/data/trum/<id>.json).


## B(r) = floor(goc + moi_phong × r).
static func budget(rules: RulesData, room: int) -> int:
	return floori(rules.b("ngan_sach/goc", 5.0) + rules.b("ngan_sach/moi_phong", 0.5) * float(room))


## Ngân sách từng đợt của phòng.
## `chapter_row` (hàng chuong.json, tùy chọn): có khóa `chia_dot_theo_phong` thì hàng của chương được xét trước bảng chung (story 007).
static func wave_budgets(rules: RulesData, room: int, room_type: String, waves: int, chapter_row: Dictionary = {}) -> PackedInt32Array:
	var out := PackedInt32Array()
	var total := budget(rules, room)
	if waves <= 1:
		out.append(total)
		return out
	var split: Array = rules.budget.get("chia_dot_tinh_anh" if room_type == "tinh_anh" else "chia_dot", [0.6, 0.4])
	if room_type != "tinh_anh":
		var by_room := room_split(rules, room, waves, chapter_row)
		if not by_room.is_empty():
			split = by_room
	for i in waves:
		var frac := float(split[i]) if i < split.size() else 0.0
		out.append(maxi(1, roundi(total * frac)))
	return out


## Phần ngân sách từng đợt theo phòng (`ngan_sach.json › chia_dot_theo_phong`: hàng [phòng_từ, phòng_tới, [phần đợt 1, đợt 2, …]],
## story 007 nhịp phòng) — chỉ dùng khi số phần đúng bằng `waves` (số đợt của phòng ở `chuong.so_dot`); không có hàng khớp → [] (dùng
## `chia_dot`). Ví dụ: `[[2, 4, [0.6, 0.6]]]` → phòng 3 hai đợt, mỗi đợt 60% B(3).
## Chương có bảng riêng (`chuong.json › chia_dot_theo_phong`, cùng lược đồ) thì hàng khớp của chương thắng hàng chung.
static func room_split(rules: RulesData, room: int, waves: int, chapter_row: Dictionary = {}) -> Array:
	for rows: Variant in [chapter_row.get("chia_dot_theo_phong", []), rules.budget.get("chia_dot_theo_phong", [])]:
		if not (rows is Array):
			continue
		for r: Variant in rows:
			if not (r is Array) or (r as Array).size() < 3 or not ((r as Array)[2] is Array):
				continue
			var a: Array = r
			if room >= int(a[0]) and room <= int(a[1]) and (a[2] as Array).size() == waves:
				return a[2]
	return []


## Luật hiện đợt kế của phòng: [còn tối đa N quái sống, hoặc sau S giây kể từ đợt trước, nghỉ G giây] — `ngan_sach.json ›
## dot_ke_theo_phong` (hàng [phòng_từ, phòng_tới, N, S] hoặc [.., G], story 007), không có hàng khớp thì `dot2_khi_con_toi_da` /
## `dot2_sau_giay` chung, G = 0. G > 0: khi còn ≤ N quái thì chờ thêm G giây (khoảng thở giữa hai đợt) rồi mới hiện; hết S giây thì hiện ngay.
## Ví dụ: `var r := Spawner.next_wave_rule(rules, 6)` → `r.x` = N, `r.y` = S, `r.z` = G.
static func next_wave_rule(rules: RulesData, room: int) -> Vector3:
	var rows: Variant = rules.budget.get("dot_ke_theo_phong", [])
	if rows is Array:
		for r: Variant in rows:
			if r is Array and (r as Array).size() >= 4 and room >= int(r[0]) and room <= int(r[1]):
				return Vector3(float(r[2]), float(r[3]), float(r[4]) if (r as Array).size() >= 5 else 0.0)
	return Vector3(rules.b("dot2_khi_con_toi_da", 2.0), rules.b("dot2_sau_giay", 10.0), 0.0)


## Danh sách loại quái được phép cho sơ đồ: `quai_cho_phep` (rỗng = cả chương), chỉ quái có `gia` (không quái phụ).
## `room` > 0: lọc theo `chuong.quai_tu_phong` ({id: phòng đầu tiên được rút}, vắng = 1) — giới thiệu từng quái một (luồng G).
static func allowed_kinds(rules: RulesData, chapter_row: Dictionary, room_row: Dictionary, room: int = 0) -> PackedStringArray:
	var src: Array = room_row.get("quai_cho_phep", [])
	if src.is_empty():
		src = chapter_row.get("quai", [])
	var from_room: Dictionary = chapter_row.get("quai_tu_phong", {}) if chapter_row.get("quai_tu_phong") is Dictionary else {}
	var out := PackedStringArray()
	for k: Variant in src:
		var id := str(k)
		if not rules.enemies.has(id) or (rules.enemies[id] as Dictionary).get("gia") == null:
			continue
		if room > 0 and int(from_room.get(id, 1)) > room:
			continue
		# Khỉ Ném Quả (03 §2.3, 07 §6): chỉ ở sơ đồ có ≥ `can_diem_h` điểm cao `h` (khóa hàng; quái khác không có khóa → không lọc).
		var need_h := int((rules.enemies[id] as Dictionary).get("can_diem_h", 0))
		if need_h > 0 and high_points(room_row) < need_h:
			continue
		out.append(id)
	if out.is_empty() and room > 0 and not (room_row.get("quai_cho_phep", []) as Array).is_empty():
		# Sơ đồ chỉ cho quái chưa tới lượt giới thiệu → dùng bể chương (đã lọc theo phòng) thay vì phòng trống.
		return allowed_kinds(rules, chapter_row, {}, room)
	return out


## Số điểm cao `h` trong lưới của hàng sơ đồ (`luoi`).
static func high_points(room_row: Dictionary) -> int:
	var n := 0
	for r: Variant in room_row.get("luoi", []):
		n += str(r).count("h")
	return n


## Số quái tính vào trần quái sống (02 §5.7: "tối đa 12, không kể Ong và quái phụ"): quái thường còn sống trừ hàng có `ngoai_tran: true`.
static func capped_count(world: World) -> int:
	var n := 0
	for e in world.enemies:
		if e.alive and not e.minion and not bool(e.row.get("ngoai_tran", false)):
			n += 1
	return n


## Rút danh sách đơn vị hiện cho một đợt (tất định theo `rng`). `prior` = số mỗi loại đã rút ở các đợt trước của **cùng phòng**
## (RoomRunner.wave_counts) — `gioi_han` của sơ đồ là giới hạn cả phòng, mọi đợt (03 §3.1, 07 §6).
static func plan_wave(rules: RulesData, kinds: PackedStringArray, room_row: Dictionary, wave_budget: int, rng: RandomNumberGenerator,
		prior: Dictionary = {}) -> PackedStringArray:
	var base_w := rules.b("trong_so_quai_mac_dinh", 10.0)
	var prio_mult := rules.b("uu_tien_he_so_mac_dinh", 3.0)
	var prio: Dictionary = room_row.get("uu_tien", {})
	var limits: Dictionary = room_row.get("gioi_han", {})
	var counts := prior.duplicate()
	var out := PackedStringArray()
	var remaining := wave_budget
	for _guard in 64:
		var cand := PackedStringArray()
		var weights := PackedFloat32Array()
		for id in kinds:
			var row: Dictionary = rules.enemies[id]
			var cost := int(row.get("gia", 1))
			if cost > remaining:
				continue
			if limits.has(id) and int(counts.get(id, 0)) >= int(limits[id]):
				continue
			var w := base_w
			if prio.has(id):
				var pr: Variant = prio[id]
				w *= float((pr as Dictionary).get("trong_so", prio_mult)) if pr is Dictionary else prio_mult
			cand.append(id)
			weights.append(w)
		if cand.is_empty():
			break
		var total := 0.0
		for w in weights:
			total += w
		var roll := rng.randf() * total
		var acc := 0.0
		var pick := cand.size() - 1
		for i in cand.size():
			acc += weights[i]
			if roll < acc:
				pick = i
				break
		var id := cand[pick]
		out.append(id)
		counts[id] = int(counts.get(id, 0)) + 1
		remaining -= int((rules.enemies[id] as Dictionary).get("gia", 1))
	return out


## Tỉ lệ Tinh Anh theo phòng và độ khó.
static func elite_rate(rules: RulesData, room: int, difficulty: String) -> float:
	var table: Dictionary = (rules.budget.get("tinh_anh", {}) as Dictionary).get("ti_le", {})
	var rows: Array = table.get(difficulty, table.get("thuong", []))
	for r: Variant in rows:
		var a: Array = r
		if room >= int(a[0]) and room <= int(a[1]):
			return float(a[2])
	return 0.0


## Hệ số độ khó / lượt đầu cho máu và sát thương quái.
static func difficulty_mults(rules: RulesData, state: RunState) -> Dictionary:
	var dk: Dictionary = rules.budget.get("do_kho", {})
	var cur: Dictionary = dk.get(state.difficulty, {})
	var hp_m := float(cur.get("mau", 1.0))
	var dmg_m := float(cur.get("st", 1.0))
	var bullet_m := float(cur.get("toc_dan", 1.0))
	hp_m *= float(state.challenge_mod("mau_quai", 1.0))        # "Bầy đông" (thử thách ngày): quái −30% máu
	bullet_m *= float(state.challenge_mod("toc_dan", 1.0))     # "Sóng dữ"
	if bool(state.rule_settings.get("luot_dau_tien", false)):
		var first: Dictionary = dk.get("luot_dau", {})
		hp_m *= float(first.get("mau", 1.0))
		dmg_m *= float(first.get("st", 1.0))
	return {"hp": hp_m, "dmg": dmg_m, "bullet_speed": bullet_m}


## Tạo một quái với chỉ số đã nhân (phòng r, độ khó, Tinh Anh). Chưa thêm vào World.
static func make_enemy(world: World, kind: String, p: Vector2, elite: bool, minion: bool = false) -> Enemy:
	var rules := world.rules
	var row: Dictionary = rules.enemies.get(kind, {})
	var r := world.state.room_index
	var mults := difficulty_mults(rules, world.state)
	var ta: Dictionary = rules.budget.get("tinh_anh", {})
	var e := Enemy.new()
	e.uid = world.alloc_uid()
	e.kind = kind
	e.row = row
	e.pos = p
	e.radius = float(row.get("hb", 6))
	e.flying = bool(row.get("bay", false))
	e.minion = minion or row.get("gia") == null
	e.elite = elite and not e.minion
	var hp_v := Damage.enemy_hp_at(float(row.get("mau", 10)), r, rules.b("he_so_mau_moi_phong", 0.03)) * float(mults["hp"])
	var dmg_scale := (1.0 + rules.b("he_so_st_moi_phong", 0.015) * float(r - 1)) * float(mults["dmg"])
	var spd := float(row.get("toc", 0))
	if e.elite:
		hp_v *= float(ta.get("mau", 2.5))
		dmg_scale *= float(ta.get("st", 1.3))
		spd *= float(ta.get("toc", 1.1))
	e.hp_max = maxf(1.0, roundf(hp_v))
	e.hp = e.hp_max
	e.contact_damage = float(row.get("cham", 0)) * dmg_scale
	var dan: Variant = row.get("dan", 0)
	e.bullet_damage = float(dan) * dmg_scale if dan != null else 0.0
	e.speed = spd
	e.spawn_steps = World.steps(rules.b("hien_quai/thoi_gian", 0.6))
	# Trễ đòn đầu (đề xuất lượt 3 T5): phòng 1..tre_don_dau_den_phong, quái thường chờ thêm tre_don_dau giây sau vòng sáng mới ra đòn đầu.
	if r >= 1 and r <= int(rules.b("hien_quai/tre_don_dau_den_phong", 0.0)):
		e.first_attack_steps = World.steps(rules.b("hien_quai/tre_don_dau", 0.0))
	var ai_kinds: Array = []
	var ai_v: Variant = row.get("ai", "")
	if ai_v is Array:
		ai_kinds = ai_v
	elif str(ai_v) != "":
		ai_kinds = [str(ai_v)]
	var params: Dictionary = row.get("tham_so_ai", {})
	for k: Variant in ai_kinds:
		e.ai.append(EnemyAI.create(str(k), params))
	return e


## Hệ số sát thương của trùm (độ khó × lượt đầu; **không** nhân theo phòng — 03 §6). AI trùm nhân `don.st` với số này.
static func boss_damage_scale(world: World) -> float:
	return float(difficulty_mults(world.rules, world.state)["dmg"])


## Tạo trùm phụ / trùm từ `assets/data/trum/<id>.json` (docs/07 §5). Máu = `mau` × độ khó (Ác Mộng ×1,6, lượt đầu ×0,8), không nhân phòng.
## AI: `res://src/core/boss/<id>.gd` (luồng B, `extends EnemyAI` hoặc BossBase), tham số = cả hàng dữ liệu. Thân tròn bán kính
## = `hb` của mảnh chính (hoặc `hb` gốc); trùm ghép mảnh thì AI tự tạo `enemy.chain` trong `setup` (Chain.from_parts). Ngưỡng pha
## `nguong_pha` → `enemy.phase_thresholds` (World đổi pha). Trả null nếu chưa có dữ liệu trùm.
static func make_boss(world: World, id: String, p: Vector2, is_sub: bool) -> Enemy:
	var row := world.rules.boss(id)
	if row.is_empty():
		return null
	var mults := difficulty_mults(world.rules, world.state)
	var e := Enemy.new()
	e.uid = world.alloc_uid()
	e.kind = id
	e.row = row
	e.pos = p
	e.boss = true
	e.sub_boss = is_sub
	var main_part: Dictionary = {}
	for m: Variant in row.get("manh", []):
		if m is Dictionary and str((m as Dictionary).get("loai", "")) == "chinh":
			main_part = m
			break
	e.radius = float(main_part.get("hb", row.get("hb", 12)))
	e.hp_max = maxf(1.0, roundf(float(row.get("mau", 1000)) * float(mults["hp"])))
	e.hp = e.hp_max
	e.contact_damage = float(main_part.get("cham", row.get("cham", 0))) * float(mults["dmg"])
	e.bullet_damage = 0.0
	e.speed = float(row.get("toc", 0))
	e.flying = bool(row.get("bay", false))
	e.spawn_steps = World.steps(world.rules.b("hien_quai/thoi_gian", 0.6))
	var th := PackedFloat32Array()
	for v: Variant in row.get("nguong_pha", []):
		th.append(float(v))
	e.phase_thresholds = th
	e.ai.append(EnemyAI.create_boss(id, row))
	return e


## Chọn điểm hiện cho một quái: đúng loại điểm, cách người chơi ≥ khoảng tối thiểu, chưa dùng trong đợt.
## `away_from` (≠ INF, `chuong.dot2_nua_doi_dien`, THIET_KE_MAN §3.7): chỉ lấy điểm ở nửa phòng đối diện điểm này so với người chơi
## (đường chia đi qua người chơi, vuông góc hướng người chơi → `away_from`); lọc hết thì thử đường chia qua tâm phòng, hết nữa thì bỏ lọc.
## Lọc không tiêu RNG (vẫn đúng một `randi_range`).
static func pick_point(world: World, flying: bool, used: Array[Vector2i], preferred: String, rng: RandomNumberGenerator,
		away_from: Vector2 = Vector2.INF) -> Vector2i:
	var g := world.grid
	var pts: Array[Vector2i] = []
	match preferred:
		"b":
			pts = g.spawn_air
		"h":
			pts = g.spawn_high
		"s":
			pts = g.spawn_ground
		_:
			pts = g.spawn_air if flying and not g.spawn_air.is_empty() else g.spawn_ground
	if pts.is_empty():
		pts = g.spawn_ground
	var min_d := world.rules.b("hien_quai/cach_nguoi_choi_toi_thieu", 48.0)
	var free: Array[Vector2i] = []
	var far: Array[Vector2i] = []
	for c in pts:
		if Grid.cell_center(c).distance_to(world.player.pos) < min_d:
			continue
		far.append(c)
		if not used.has(c):
			free.append(c)
	var choose: Array[Vector2i] = free if not free.is_empty() else far
	if choose.is_empty():
		return Vector2i(-1, -1)
	if away_from != Vector2.INF:
		var room_mid := Vector2(Grid.W * Grid.TILE, Grid.H * Grid.TILE) * 0.5
		for pivot: Vector2 in [world.player.pos, room_mid]:
			var dir := away_from - pivot
			if dir.length_squared() < 1.0:
				continue
			var side: Array[Vector2i] = []
			for c in choose:
				if (Grid.cell_center(c) - pivot).dot(dir) < 0.0:
					side.append(c)
			if not side.is_empty():
				choose = side
				break
	return choose[rng.randi_range(0, choose.size() - 1)]


## Tâm các ô đã dùng của một đợt (INF nếu rỗng) — RoomRunner nhớ tâm đợt 1 cho `dot2_nua_doi_dien`.
static func cells_center(cells: Array[Vector2i]) -> Vector2:
	if cells.is_empty():
		return Vector2.INF
	var sum := Vector2.ZERO
	for c in cells:
		sum += Grid.cell_center(c)
	return sum / float(cells.size())


## Tỉ lệ Tinh Anh của đợt đang hiện: theo phòng / độ khó (phòng `tinh_anh` ≥ tỉ lệ phòng 19), × luật "Đêm yêu" của thử thách ngày
## (`he_so.tinh_anh`, trần 100%).
static func wave_elite_rate(world: World) -> float:
	var rate := elite_rate(world.rules, world.state.room_index, world.state.difficulty)
	var room_type := str(world.room.room_type) if world.room != null else "chien_dau"
	if room_type == "tinh_anh":
		rate = maxf(rate, elite_rate(world.rules, 19, world.state.difficulty))
	return minf(1.0, rate * float(world.state.challenge_mod("tinh_anh", 1.0)))


## Hiện cả đợt. Trả số quái đã thêm. `away_from` → `pick_point`; `out_cells` (nếu truyền) nhận các ô điểm hiện đã dùng.
static func spawn_wave(world: World, units: PackedStringArray, room_row: Dictionary, away_from: Vector2 = Vector2.INF,
		out_cells: Array[Vector2i] = []) -> int:
	var rng := world.rng.spawn
	var rate := wave_elite_rate(world)
	var prio: Dictionary = room_row.get("uu_tien", {})
	var used: Array[Vector2i] = []
	var cap := int(world.rules.b("toi_da_quai_song", 12.0))
	var added := 0
	for kind in units:
		if capped_count(world) >= cap:
			break
		var row: Dictionary = world.rules.enemies[kind]
		var preferred := ""
		if prio.has(kind) and prio[kind] is Dictionary:
			preferred = str((prio[kind] as Dictionary).get("diem", ""))
		var c := pick_point(world, bool(row.get("bay", false)), used, preferred, rng, away_from)
		if c.x < 0:
			continue
		used.append(c)
		out_cells.append(c)
		var elite := rng.randf() < rate
		added += spawn_unit(world, kind, Grid.cell_center(c), elite)
	return added


## Một đơn vị hiện (một con, hoặc cả bầy nếu hàng có `bay_dan` [min, max]).
static func spawn_unit(world: World, kind: String, p: Vector2, elite: bool) -> int:
	var row: Dictionary = world.rules.enemies[kind]
	var n := 1
	var swarm: Variant = row.get("bay_dan")
	if swarm is Array and (swarm as Array).size() >= 2:
		n = world.rng.spawn.randi_range(int(swarm[0]), int(swarm[1]))
	var group := 0
	for i in n:
		var offset := Vector2.ZERO
		if n > 1:
			offset = Vector2.RIGHT.rotated(TAU * float(i) / float(n)) * 6.0
		var e := make_enemy(world, kind, p + offset, elite)
		if n > 1:
			if group == 0:
				group = e.uid
			e.group = group
		world.add_enemy(e)
	return n
